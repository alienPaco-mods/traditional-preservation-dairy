#!/usr/bin/env python3
"""Builds the Traditional Preservation (Dairy) art: the tileset (42/media/*.tiles and texturepacks/*.pack), its depth
shapes (common/media/tileGeometry.txt), the item icons, the build and mod icons, and the generated Tiles.lua.
The Stone Hearth began here; it is TP Core's now (TraditionalPreservationCore/tools/build_tileset.py).

Each station is a pair of tiles, south facing then east facing. Both are round pots, standing on the floor with no
stool so they can be carried to a fire and set down by it; the facing shows only in where the incubator's lid lies
when it is off. The base tile is the bare open pot. Every stage, the empty one too, is an overlay that
TraditionalPreservationDairyWorld.lua layers over it, so a stage paints only what it adds: the incubator's lid lying
against the pot (empty and ready), on the pot (cooling), slid half off (too cold for a starter), or under the cloth wrap, and its set yoghurt; kefir's linen
cap over the pot's mouth, the lid against the pot; the crock's linen cap, its wheat and milk, and its culture.
The overlay numbers are in OVERLAYS, keyed by the stage names the World's sprite tables use.

Usage: python3 tools/build_tileset.py [path/to/ProjectZomboid/projectzomboid] [contact-sheet.png]
Needs Pillow and the game (for the vanilla glass jar icon). Deterministic: a rerun with no change gives
byte-identical files.
"""
import math
import os
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(os.environ.get("TPCORE", Path(__file__).resolve().parents[2] / "TraditionalPreservationCore")) / "tools"))
import pzart  # noqa: E402
import cloth_art  # noqa: E402
sys.path.insert(0, str(Path(__file__).resolve().parent))
import cheese_vat_tiles as vat_art  # noqa: E402
import stomach_art  # noqa: E402
import cheese_art  # noqa: E402
import egg_art  # noqa: E402
from pzart import TILE_W, TILE_H, light_at, shrink  # noqa: E402
from pzart import tint as shade  # noqa: E402

MOD = "TraditionalPreservationDairy"
NAME = "traditionalpreservationdairy"
TILESET = NAME + "_01"
COLUMNS, ROWS = 8, 28   # 8 a row: more rows keep every tile's number
PAGE_SIZE = 1024
SS = 4  # supersampling
FOOT_X, FOOT_Y = pzart.FOOT
SQUASH = 0.5

# Facings, S and E, as the entity scripts' faces. Each station and overlay takes len(FACES) tiles from its number.
FACES = ["S", "E"]
INCUBATOR, CROCK, SETTING_PAN, CHURN = 0, 2, 34, 40
OVERLAYS = {
    "incubator": {"Cooling": 4, "Incubating": 6, "Ready": 8, "Empty": 16, "TooCold": 18, "Kefir": 20},
    "crock": {"Cultivating": 10, "Developing": 12, "Ready": 14},
    # The Setting Pan: milk standing (or skimmed milk left in it), and its cream risen.
    "pan": {"Milk": 36, "Cream": 38},
    # The churn: cream in it, or the buttermilk left after churning.
    "churn": {"Cream": 42, "Buttermilk": 44},
}

# The Stone Hearth with the copper cheese vat fitted (tools/cheese_vat_tiles.py): one tile a facing (S, E) for each look,
# out, lit or banked, still or steaming, from VAT_FIRST; then the liquid's overlay.
VAT_FIRST = 46
VAT_LOOKS = {contents + fire: VAT_FIRST + 2 * i for i, (contents, fire) in
             enumerate((c, f) for c in vat_art.CONTENTS for f in vat_art.FIRES)}
VAT_SURFACE = VAT_FIRST + 2 * len(VAT_LOOKS)
# Over TP Core's Salting Tub packed with stomachs (Dairy's stomach batch; tools/stomach_art.py), S and E.
TUB_STOMACH = VAT_SURFACE + len(FACES)
# The stomachs hanging on TP Core's Drying Frame (tools/stomach_art.py on its tools/rack_tiles.py): a tile for each
# spot, by the calf's or lamb's (stomach_art.ANIMALS), its look (the three stages, then rotten: stomach_art.LOOKS) and
# facing, from STOMACH_SPOTS (stomach_spot).
STOMACH_SPOTS = TUB_STOMACH + len(FACES)
FRAME_SPOTS = len(stomach_art.rack.SLOTS)
# The Draining Board (tools/cheese_art.py), after the last stomach spot: the board with its empty bucket, then the
# bundles on it (one overlay a count, 1 to cheese_art.BUNDLES), then the whey in the bucket; S and E each.
BOARD = STOMACH_SPOTS + 2 * stomach_art.LOOKS * FRAME_SPOTS * len(FACES)
BOARD_BUNDLES = BOARD + len(FACES)
BOARD_WHEY = BOARD_BUNDLES + cheese_art.BUNDLES * len(FACES)
# The brined cheese in TP Core's Brine Barrel (tools/cheese_art.py): the curd packed at the rim, then under its brine;
# S and E each, layered over Core's barrel.
BARREL_CHEESE = BOARD_WHEY + len(FACES)
BARREL_CHEESE_BRINE = BARREL_CHEESE + len(FACES)
# The Cheese Press (tools/cheese_art.py): the bench with its empty hoops, then one overlay a count of wheels pressing
# (0 to cheese_art.PRESS_MOST: the stones on the floor or on the hoops), then the whey in its bucket; S and E each.
PRESS = BARREL_CHEESE_BRINE + len(FACES)
PRESS_WHEELS = PRESS + len(FACES)
PRESS_WHEY = PRESS_WHEELS + (cheese_art.PRESS_MOST + 1) * len(FACES)
# Eggs in TP Core's Brine Barrel (tools/egg_art.py): under limewater, under flat limewater, under brine; S and E each.
BARREL_EGGS = PRESS_WHEY + len(FACES)
BARREL_EGGS_FLAT = BARREL_EGGS + len(FACES)
BARREL_EGGS_BRINE = BARREL_EGGS_FLAT + len(FACES)
BARREL_LIMEWATER = BARREL_EGGS_BRINE + len(FACES)   # limewater alone


def stomach_spot(animal, look, slot, face):
    """A frame spot's tile: animal 0 calf, 1 lamb; look 0 to LOOKS - 1; slot 0 to FRAME_SPOTS - 1; face 0 S, 1 E."""
    return STOMACH_SPOTS + ((animal * stomach_art.LOOKS + look) * FRAME_SPOTS + slot) * len(FACES) + face

# Colours.
CLAY = (156, 84, 54)           # fired terracotta
LID_EDGE = (186, 112, 76)      # the lid's lit rim, so it stands apart from the pot where they meet
GAP = (30, 16, 12, 255)        # the dark line where the lid sits on the rim
RAW_CLAY = (138, 122, 108)     # thrown, not yet fired
CROCK_CLAY = (124, 64, 44)     # the crock is an older, darker pot
SLIP = (218, 198, 160)         # the crock's white slip band
INSIDE = (54, 30, 22)
CLOTH = (222, 212, 192)
STRIPE = (164, 50, 42)
LINEN = (196, 182, 152)
TWINE = (168, 142, 96)
SHEET = (232, 230, 220)        # a plain bed sheet, whiter than the incubator's striped cloth
YOGHURT = (240, 236, 222)
MILK = (226, 220, 200)
WHEAT = (196, 160, 92)
CULTURE = (236, 226, 196)
KEFIR_LIVE = (240, 234, 212)   # live kefir grains: creamy white, glossy, like small cauliflower florets
KEFIR_DRIED = (206, 180, 128)  # dried: shrunken, yellowed and matt
PACKET = (214, 196, 160)       # a kraft paper packet
PACKET_LABEL = (78, 104, 140)
GHEE = (226, 168, 58)          # clarified butter: deeper amber than butter, its milk solids gone
SHADOW = (0, 0, 0, 80)
SHADOW_BLUR = 3              # px of feathering round the floor shadow
OUTLINE = (44, 30, 22, 255)
WEATHER = 0.22
OVERLAY_WEATHER = 0.12
FOOT_SHADE = 0.7

# Shapes: a profile is [(z, radius)] in pixels from the bottom up; the body is turned round it.
# Both pots stand straight on the floor, so either can go by the fire.
# The incubator: a wide-bellied pot with a short neck and a flared rim.
POT = [(0, 13), (6, 19), (16, 24), (24, 24), (32, 21), (38, 16.5), (41, 15), (44, 16.5)]
POT_LUGS = 30                  # height of the two lug handles
LID = [(0, 18), (2, 17.5), (5, 13), (7, 7), (7.5, 3), (11, 3), (11.5, 0)]
LID_RIM = 1.6                  # height of the lid's lit edge band
# When it is off, the lid stands on its rim leaning against the pot's belly, dome out: front left facing S, front
# right facing E. A lid lying flat beside the pot reached into the next square, whose floor the game draws over it.
LEAN_AT = (-17, -13)           # the lid's middle from the pot's foot, in pixels, facing S (mirrored facing E)
LEAN_TURN = 68                 # degrees from lying dome up to standing; 90 would be upright
# Too cold for a starter: the lid slid half off the mouth, to the floor lid's side, and tipped down over the rim.
SLID, SLID_DROP, SLID_TILT = 12, 3.5, 15  # sideways and down in pixels, tilt in degrees
# The cloth hangs over the lid and the shoulders to below the belly, tied at the neck.
CLOTH_BODY = [(14, 26.5), (20, 27), (26, 26.5), (33, 23.5), (39, 18), (41, 17), (44, 19.5), (47, 20), (51, 16),
              (54, 9), (55, 0)]
CLOTH_HEM, HEM_WAVE = 14, 2.5
CLOTH_STRIPES = [(17, 19), (21, 22)]
CLOTH_TIE = 40.5
SHEET_HEM = 3                  # the Wrapped Yoghurt Pot's sheet hangs nearly to the floor
# The crock: smaller, taller in proportion, with a slip band of zig-zags round the belly.
CROCK_BODY = [(0, 10), (4, 14), (12, 17), (19, 16), (25, 12.5), (28, 10.5), (31, 11.5)]
CROCK_BAND = (9, 17)
# On a counter the crock stands back from the front edge, towards the far corner of the tile (screen up), and casts a
# tighter shadow than the pot does on the floor; a centred crock's shadow hung over the counter's edge.
CROCK_BACK = 6                 # pixels up from the tile's middle
CAP = [(26, 14.5), (29, 14.5), (31.5, 13.5), (33.5, 10), (34.5, 0)]
CAP_TIE = 29
# Kefir in the incubator: the same linen cap at the pot's size, over its flared rim, tied under it.
POT_CAP = [(39, 18.5), (42.5, 18.5), (45, 17.5), (47.5, 13), (48.5, 0)]
POT_CAP_TIE = 42
STRIPS = 72                    # slices round a body
LEVELS_PER_PX = 1.5            # bands up a body

# The Setting Pan (butter balance): wide and shallow, about 1:4 as a real milk pan, a flat foot, the wall flaring out
# to a rolled rim, glazed honey-brown inside. Small enough for a counter, as the crock is, and set back from its edge.
# The icon stands it a little taller (PAN_ICON_LIFT), as vanilla's bowl is drawn from low down. Mock:
# WIP/TPCore/art/setting_pan_mock.png (approved 2026-11-27).
PAN = [(0, 16), (1.6, 18.4), (6.4, 22.4), (10, 24), (11.2, 24.4)]
PAN_ICON_LIFT = 1.25
PAN_BACK = 4                   # pixels up from the tile's middle
GLAZE = (120, 74, 40)
PAN_MILK = (238, 234, 222)
PAN_CREAM = (240, 222, 168)    # the risen cream: yellower, a little wrinkled

# The churn (ROADMAP section 4): a standing dash churn of about 20 L, a cooper's piece in the Brine Barrel's wood and
# iron (TP Core), tall and narrowing to the top, three hoops, open with the dasher's handle standing in it
# so the fill shows. Mock: WIP/TPCore/art/churn_mock.png (approved 2026-11-28).
CHURN_H, CHURN_BASE_RX, CHURN_RIM_RX = 58, 17.0, 12.5
CHURN_TOP = FOOT_Y - CHURN_H
CHURN_INNER = CHURN_RIM_RX - 2
CHURN_STAVES = 7
CHURN_HOOPS = [(0.1, 2.2), (0.52, 1.8), (0.9, 2.0)]  # height as a fraction of the churn, half the band's width
STAVE = (130, 84, 50)
INSIDE_WOOD = (110, 74, 46)
SEAM = (38, 22, 14, 255)
IRON, IRON_LIT, RUST = (70, 71, 75), (104, 105, 110), (84, 60, 44)
RUST_CHANCE = 0.07
CHURN_SHADOW = (0, 0, 0, 110)
CHURN_WEATHER = 0.2
DASHER = (176, 140, 96)
CHURN_CREAM, CHURN_CREAM_FLECK = (240, 222, 168), (226, 200, 140)
BUTTERMILK, BUTTER_GRAIN = (206, 220, 232), (232, 214, 150)  # bluer than milk, with butter grains (user, 2026-11-28)

# Item icons: name -> how it is painted.
ICON_SIZE = 32
ITEM_ICONS = ["YoghurtPotUnfired", "YoghurtPot", "JarOfYoghurt", "ActiveYoghurtStarter", "EmptyYoghurtContainer",
              "WrappedYoghurtPot", "KefirGrains", "DriedKefirGrains", "KefirGrainsPacket", "SettingPanUnfired",
              "SettingPan"]

TILE_PROPS = {}
for base, group, custom in ((INCUBATOR, "Yoghurt", "Incubator"), (CROCK, "Starter Culture", "Crock"),
                            (SETTING_PAN, "Setting", "Pan"), (CHURN, "Butter", "Churn"), (BOARD, "Draining", "Board"),
                            (PRESS, "Cheese", "Press")):
    for offset, facing in enumerate(FACES):
        # The engine only links the facings of tiles with a GroupName, and that link lets a moved station rotate.
        # Not solidtrans: the pot and the crock are small enough to walk past, and a solidtrans tile fades when the
        # player stands behind it, and the click picker skips faded objects.
        TILE_PROPS[base + offset] = [("BlocksPlacement", ""), ("CustomName", custom), ("Facing", facing),
                                     ("GroupName", group), ("IsMoveAble", ""), ("PickUpWeight", "100")]
        # The crock is small enough for a counter, as a microwave is. IsTableTop: put down on a table or counter (or,
        # with BlocksPlacement, the floor). IsStackable: the build cursor builds it there too, raised to the top, and
        # on a solid square checks that it is a table.
        # IgnoreSurfaceSnap: put down, it goes on top of the square's list, not right after the first counter piece
        # (vanilla's table-top rule), so a counter of two pieces neither hides it from the click nor draws over it.
        if base in (CROCK, SETTING_PAN):
            TILE_PROPS[base + offset][5:5] = [("IgnoreSurfaceSnap", ""), ("IsStackable", ""), ("IsTableTop", "")]
        # The Setting Pan is furniture straight out of the kiln: its item places the tile (WorldObjectSprite) and
        # picking it up gives the same item back, its fluid container moved with it (vanilla's CustomItem).
        if base == SETTING_PAN:
            TILE_PROPS[base + offset].append(("CustomItem", "TraditionalPreservationDairy.SettingPan"))
# Fireplaces, as TP Core's Stone Hearth (Cauldron) tiles, the slab a crafting surface as theirs: the fire box stays open under the vat, as on the bare Stone
# Hearth (capacity 15, TP Core's StoneHearth.FIREBOX_CAPACITY). No GroupName: only the bare Stone Hearth's plain tile
# carries it.
for base in VAT_LOOKS.values():
    for offset, facing in enumerate(FACES):
        TILE_PROPS[base + offset] = sorted([("BlocksPlacement", ""), ("ContainerCapacity", "15"), ("ContainerPosition", "Low"),
                                            ("CustomName", "HearthCopperVat"), ("Facing", facing),
                                            ("GenericCraftingSurface", "true"), ("IsMoveAble", ""),
                                            ("IsoType", "IsoFireplace"), ("PickUpWeight", "100"), ("container", "woodstove"),
                                            ("solidtrans", "")])
for offset, facing in enumerate(FACES):
    TILE_PROPS[TUB_STOMACH + offset] = [("Facing", facing)]
    TILE_PROPS[BARREL_CHEESE + offset] = [("Facing", facing)]
    TILE_PROPS[BARREL_CHEESE_BRINE + offset] = [("Facing", facing)]
    for count in range(cheese_art.PRESS_MOST + 1):
        TILE_PROPS[PRESS_WHEELS + count * len(FACES) + offset] = [("Facing", facing)]
    TILE_PROPS[PRESS_WHEY + offset] = [("Facing", facing)]
    for eggs in (BARREL_EGGS, BARREL_EGGS_FLAT, BARREL_EGGS_BRINE, BARREL_LIMEWATER):
        TILE_PROPS[eggs + offset] = [("Facing", facing)]

# --- Drawing ----------------------------------------------------------------------------------------------------

def new_layer():
    return pzart.new_layer(SS)


def box(cx, cy, rx, ry):
    return [(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS]


def poly(draw, points, colour):
    draw.polygon([(x * SS, y * SS) for x, y in points], fill=colour)


def line(draw, start, end, colour, width):
    draw.line([start[0] * SS, start[1] * SS, end[0] * SS, end[1] * SS], fill=colour, width=max(1, int(width * SS)))


def radius_at(profile, z):
    for (z0, r0), (z1, r1) in zip(profile, profile[1:]):
        if z0 <= z <= z1:
            t = (z - z0) / (z1 - z0) if z1 > z0 else 0
            t = t * t * (3 - 2 * t)  # smooth, so the curve has no corners
            return r0 + (r1 - r0) * t
    return profile[-1][1] if z > profile[-1][0] else profile[0][1]


def upward(profile, z):
    """How much the surface faces up at z: 1 flat on top, 0 upright, negative facing the floor."""
    step = 0.5
    slope = (radius_at(profile, z - step) - radius_at(profile, z + step)) / (2 * step)
    return slope / math.sqrt(1 + slope * slope)


def surface_point(base, profile, z, angle, r=None):
    r = radius_at(profile, z) if r is None else r
    return (base[0] + r * math.cos(angle), base[1] - z + r * SQUASH * math.sin(angle))


def paint_body(layer, base, profile, colour, hem=None):
    """Turns profile round a vertical axis standing on base (tile pixels). colour(angle, z) gives each patch's colour
    before the light; hem(angle) is where the body starts at each angle (a cloth's uneven edge). The far side goes
    down first, so the near side covers it and only its top shows."""
    draw = ImageDraw.Draw(layer)
    low, high = profile[0][0], profile[-1][0]
    bands = max(2, int((high - low) * LEVELS_PER_PX))
    angles = [2 * math.pi * i / STRIPS for i in range(STRIPS)]
    for first in sorted(angles, key=lambda a: math.sin(a + math.pi / STRIPS)):
        second = first + 2 * math.pi / STRIPS
        middle = (first + second) / 2
        start = hem(middle) if hem else low
        side = light_at(middle) if math.sin(middle) >= 0 else 0.72 + 0.2 * max(0.0, math.cos(middle - 2.2))
        for band in range(bands):
            z0 = low + (high - low) * band / bands
            z1 = low + (high - low) * (band + 1) / bands
            if z1 <= start:
                continue
            z0 = max(z0, start)
            up = upward(profile, (z0 + z1) / 2)
            tone = side * (1 - abs(up)) + (1.12 if up > 0 else 0.6) * abs(up)
            points = [surface_point(base, profile, z0, first), surface_point(base, profile, z0, second),
                      surface_point(base, profile, z1, second), surface_point(base, profile, z1, first)]
            poly(draw, points, shade(colour(middle, (z0 + z1) / 2), tone))


def paint_mouth(layer, base, profile, inner_gap, depth):
    """The rim's flat top and the dark inside of the mouth, deeper at the back."""
    draw = ImageDraw.Draw(layer)
    top, r = profile[-1]
    cx, cy = base[0], base[1] - top
    ri = r - inner_gap
    draw.ellipse(box(cx, cy, ri, ri * SQUASH), fill=shade(INSIDE, 1.0))
    for step in range(8):
        k = 1 - step / 8
        draw.ellipse(box(cx + ri * (1 - k) * 0.2, cy + ri * SQUASH * (1 - k) * 0.5, ri * k, ri * SQUASH * k * min(1, depth / ri)),
                     fill=shade(INSIDE, 1.0 - 0.06 * step))


def paint_surface(layer, base, z, r, colour, rng, specks=None):
    """A level surface inside a mouth: shade at the back rim, light in front, and specks floating in it."""
    draw = ImageDraw.Draw(layer)
    cx, cy = base[0], base[1] - z
    draw.ellipse(box(cx, cy, r, r * SQUASH), fill=shade(colour, 0.78))
    draw.ellipse(box(cx - 0.5, cy + 0.6, r - 1.2, (r - 1.2) * SQUASH), fill=shade(colour, 1.0))
    draw.ellipse(box(cx - r * 0.3, cy + 0.2, r * 0.35, r * 0.35 * SQUASH), fill=shade(colour, 1.05))
    for colour_speck, count in (specks or []):
        for _ in range(count):
            angle, reach = rng.uniform(0, 2 * math.pi), rng.uniform(0, 0.85) ** 0.5
            x, y = cx + math.cos(angle) * reach * r, cy + math.sin(angle) * reach * r * SQUASH
            draw.ellipse(box(x, y, 0.9, 0.5), fill=shade(colour_speck, rng.uniform(0.8, 1.15)))


def paint_shadow(layer, radius, base=(FOOT_X, FOOT_Y)):
    """The soft shadow a pot casts on the floor (or the hearth) it stands on. Blurred to nothing at its edge: vanilla
    thins the grass round a player standing on the tile, and a hard-edged ellipse showed there as a ring."""
    shadow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse(box(base[0] + 1.5, base[1] + 1, radius + 2, (radius + 2) * SQUASH), fill=SHADOW)
    layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(SHADOW_BLUR)))


def finish(layer, seed, depth):
    return pzart.weather(shrink(layer), random.Random(seed), depth)


hard_edges = pzart.hard_edges


# --- The incubator ----------------------------------------------------------------------------------------------

def pot_base():
    return (FOOT_X, FOOT_Y)


def paint_pot(layer, base, profile, clay, lugs=None, band=None):
    """A thrown pot: wheel ridges, the two lug handles, and a slip band of zig-zags if band is (low, high)."""
    rng = random.Random(sum(clay))
    ridges = {round(z) for z in [rng.uniform(4, profile[-1][0] - 4) for _ in range(5)]}

    def colour(angle, z):
        if band and band[0] <= z <= band[1]:
            middle, half = (band[0] + band[1]) / 2, (band[1] - band[0]) / 2
            zig = middle + (half - 1.6) * (2 * abs((angle * 10 / math.pi) % 2 - 1) - 1)
            if abs(z - zig) < 0.9 or abs(z - band[0]) < 0.6 or abs(z - band[1]) < 0.6:
                return SLIP
        return shade(clay, 0.93 if round(z) in ridges else 1.0)[:3]

    paint_body(layer, base, profile, colour)
    if lugs:
        draw = ImageDraw.Draw(layer)
        r = radius_at(profile, lugs)
        for side in (-1, 1):
            x, y = base[0] + side * (r + 1), base[1] - lugs
            draw.ellipse(box(x, y, 2.6, 1.8), fill=shade(clay, 0.66 if side > 0 else 0.92))
            draw.ellipse(box(x + side * 0.6, y - 0.4, 1.2, 0.8), fill=shade(clay, 0.5 if side > 0 else 0.7))


# A table-top station (the crock, the Setting Pan) casts no see-through shadow: on a square where the game draws it
# before the counter under it, every see-through pixel it writes depth for lets the wall behind show through the
# counter (user's screenshot, 2026-11-28). It sits on a fully opaque dark rim at its foot instead, part of its art.
FOOT_RIM = (52, 34, 24, 255)
FOOT_RIM_MARGIN = 1.5          # px past the foot's radius


def on_foot_rim(layer, base, foot_radius, seed, depth):
    """The art over its opaque foot rim, weathered and hard-edged as one."""
    rim = new_layer()
    radius = foot_radius + FOOT_RIM_MARGIN
    ImageDraw.Draw(rim).ellipse(box(base[0] + 1, base[1] + 0.8, radius, radius * SQUASH), fill=FOOT_RIM)
    rim.alpha_composite(layer)
    return hard_edges(finish(rim, seed, depth))


def soft_under_hard(shadow, layer, seed, depth):
    """A soft shadow layer with the hard-edged art over it, as the crock is drawn: a soft edge on the art itself
    left a ring in game."""
    tile = shrink(shadow)
    tile.alpha_composite(hard_edges(finish(layer, seed, depth)))
    return tile


def paint_incubator(face):
    layer = new_layer()
    paint_pot(layer, pot_base(), POT, CLAY, lugs=POT_LUGS)
    layer = pzart.darken_down(layer, FOOT_Y - POT[-1][0] * 0.6, FOOT_Y, FOOT_SHADE, SS)
    paint_mouth(layer, pot_base(), POT, 2.2, 10)
    shadow = new_layer()
    paint_shadow(shadow, POT[3][1])
    return soft_under_hard(shadow, layer, 10 + face, WEATHER)


def paint_lid(layer, base, clay, edge, under=GAP):
    """The lid: a dark line under it (the gap on the rim, or its shadow on the floor), a lit band round its edge, and
    the dome and knob in the pot's own clay."""
    draw = ImageDraw.Draw(layer)
    r = LID[0][1]
    draw.ellipse(box(base[0], base[1] + 0.8, r + 0.6, (r + 0.6) * SQUASH), fill=under)
    paint_body(layer, base, LID, lambda angle, z: edge if z < LID_RIM else clay)


def lid_layer():
    layer = new_layer()
    top = POT[-1][0]
    paint_lid(layer, (FOOT_X, FOOT_Y - top + 1), CLAY, LID_EDGE)
    return layer


def slid_lid_layer(face):
    """The lid pushed half off: shifted to the floor lid's side so the milk shows behind it, and tipped down
    where it overhangs the rim. A warning that the milk has cooled past the point a starter takes."""
    side = -1 if FACES[face] == "S" else 1
    layer = new_layer()
    top = POT[-1][0]
    cx, cy = FOOT_X + side * SLID, FOOT_Y - top + 1 + SLID_DROP
    paint_lid(layer, (cx, cy), CLAY, LID_EDGE)
    # Tip it about the far edge, which still rests on the rim; PIL turns positive angles anticlockwise.
    pivot = ((cx - side * LID[0][1]) * SS, cy * SS)
    return layer.rotate(-side * SLID_TILT, resample=Image.BICUBIC, center=pivot)


def leaning_lid(layer, shadow, face):
    """The lid off the pot, stood on its rim against the belly, dome out, with a little shadow at its foot. The
    shadows go on their own layer, which stays soft."""
    side = -1 if FACES[face] == "S" else 1
    x, y = FOOT_X + side * -LEAN_AT[0], FOOT_Y + LEAN_AT[1]
    r = LID[0][1]
    lid = new_layer()
    paint_lid(lid, (x, y), CLAY, LID_EDGE, under=SHADOW)
    under = new_layer()
    ImageDraw.Draw(under).ellipse(box(x, y + 0.8, r + 0.6, (r + 0.6) * SQUASH), fill=SHADOW)
    # PIL turns positive angles anticlockwise: the dome, which points up, swings out to the lid's own side.
    lid = lid.rotate(-side * LEAN_TURN, resample=Image.BICUBIC, center=(x * SS, y * SS))
    under = under.rotate(-side * LEAN_TURN, resample=Image.BICUBIC, center=(x * SS, y * SS))
    foot = r * math.sin(math.radians(LEAN_TURN))
    ImageDraw.Draw(shadow).ellipse(box(x + side * 2, y + foot - 1, 8, 3), fill=SHADOW)
    shadow.alpha_composite(under)
    layer.alpha_composite(lid)


def cloth_layer(cloth=CLOTH, stripes=CLOTH_STRIPES, hem=CLOTH_HEM):
    """The cloth over the lidded pot: cream with red stripes near the hem, folds, tied with twine at the neck."""
    layer = new_layer()
    base = pot_base()

    def colour(angle, z):
        fold = 0.93 + 0.07 * math.sin(angle * 9) + 0.03 * math.sin(angle * 23)
        for low, high in stripes:
            if low <= z - HEM_WAVE * math.sin(angle * 5) * 0.4 <= high:
                return shade(STRIPE, fold)[:3]
        return shade(cloth, fold)[:3]

    paint_body(layer, base, CLOTH_BODY, colour, hem=lambda angle: hem + HEM_WAVE * math.sin(angle * 5))
    draw = ImageDraw.Draw(layer)
    r = radius_at(CLOTH_BODY, CLOTH_TIE)
    for step in range(32):
        a0, a1 = math.pi * step / 32, math.pi * (step + 1) / 32
        line(draw, surface_point(base, CLOTH_BODY, CLOTH_TIE, a0, r + 0.4), surface_point(base, CLOTH_BODY, CLOTH_TIE, a1, r + 0.4),
             shade(TWINE, light_at((a0 + a1) / 2)), 1.1)
    # The knot and its two loose ends, on the front left.
    kx, ky = surface_point(base, CLOTH_BODY, CLOTH_TIE, 2.1, r + 0.6)
    draw.ellipse(box(kx, ky, 1.4, 1.1), fill=shade(TWINE, 0.9))
    line(draw, (kx, ky), (kx - 2, ky + 6), shade(TWINE, 0.8), 0.7)
    line(draw, (kx, ky), (kx + 1, ky + 5), shade(TWINE, 0.7), 0.7)
    return layer


def incubator_overlay(stage, face):
    shadow = new_layer()
    if stage == "Cooling":
        layer = lid_layer()
    elif stage == "TooCold":
        # The milk shows in the gap the lid leaves.
        layer = new_layer()
        top, r = POT[-1]
        paint_surface(layer, pot_base(), top - 3, r - 3.2, MILK, random.Random(face))
        layer.alpha_composite(slid_lid_layer(face))
    elif stage == "Incubating":
        layer = cloth_layer()
    elif stage == "Kefir":
        # Kefir is capped, not lidded: the lid leans against the pot.
        layer = new_layer()
        leaning_lid(layer, shadow, face)
        layer.alpha_composite(cap_layer(pot_base(), POT_CAP, POT_CAP_TIE))
    else:
        layer = new_layer()
        if stage == "Ready":
            top, r = POT[-1]
            paint_surface(layer, pot_base(), top - 3, r - 3.2, YOGHURT, random.Random(face))
        leaning_lid(layer, shadow, face)
    return soft_under_hard(shadow, layer, 20 + face, OVERLAY_WEATHER)


# --- The crock --------------------------------------------------------------------------------------------------

def crock_base():
    return (FOOT_X, FOOT_Y - CROCK_BACK)


def paint_crock(face):
    layer = new_layer()
    base = crock_base()
    paint_pot(layer, base, CROCK_BODY, CROCK_CLAY, band=CROCK_BAND)
    layer = pzart.darken_down(layer, base[1] - CROCK_BODY[-1][0] * 0.6, base[1], FOOT_SHADE, SS)
    paint_mouth(layer, base, CROCK_BODY, 1.6, 7)
    return on_foot_rim(layer, base, CROCK_BODY[0][1], 30 + face, WEATHER)


def cap_layer(base=None, cap=CAP, tie=CAP_TIE):
    """A linen cap over a pot's mouth (the crock's unless said), tied round under the rim."""
    layer = new_layer()
    base = base or crock_base()
    paint_body(layer, base, cap, lambda angle, z: shade(LINEN, 0.95 + 0.05 * math.sin(angle * 11))[:3],
               hem=lambda angle: cap[0][0] + 1.2 * math.sin(angle * 7))
    draw = ImageDraw.Draw(layer)
    r = radius_at(cap, tie)
    for step in range(24):
        a0, a1 = math.pi * step / 24, math.pi * (step + 1) / 24
        line(draw, surface_point(base, cap, tie, a0, r + 0.3), surface_point(base, cap, tie, a1, r + 0.3),
             shade(TWINE, light_at((a0 + a1) / 2)), 0.9)
    return layer


def crock_overlay(stage, face):
    rng = random.Random(40 + face)
    if stage == "Cultivating":
        layer = cap_layer()
    else:
        layer = new_layer()
        top, r = CROCK_BODY[-1]
        specks = [(WHEAT, 40)] if stage == "Developing" else [(WHEAT, 3)]
        paint_surface(layer, crock_base(), top - 2.5, r - 2.4, MILK if stage == "Developing" else CULTURE, rng, specks)
    return hard_edges(finish(layer, 50 + face, OVERLAY_WEATHER))


# --- The Setting Pan ---------------------------------------------------------------------------------------------

def pan_base():
    return (FOOT_X, FOOT_Y - PAN_BACK)


def pan_layer(clay, base, lift=1.0, fill=None):
    """The pan, empty or with fill's surface in it: its wall, the rolled rim's lit top, the glazed inside (bare clay
    unfired) with the far wall in shade, and the floor of it."""
    profile = [(z * lift, r) for z, r in PAN]
    top, r = profile[-1]
    layer = new_layer()
    paint_pot(layer, base, profile, clay, lugs=top * 0.75)
    draw = ImageDraw.Draw(layer)
    cx, cy = base[0], base[1] - top
    inside = GLAZE if clay != RAW_CLAY else clay
    draw.ellipse(box(cx, cy, r, r * SQUASH), fill=shade(clay, 1.18))
    draw.ellipse(box(cx, cy, r - 1.3, (r - 1.3) * SQUASH), fill=shade(inside, 0.62))
    floor_r = PAN[0][1] - 1
    draw.ellipse(box(cx, cy + 2 * lift, floor_r + 2.4, (floor_r + 2.4) * SQUASH), fill=shade(inside, 0.85))
    if fill:
        rng = random.Random(7)
        specks = [(shade(PAN_CREAM, 0.88)[:3], 30)] if fill == PAN_CREAM else None
        paint_surface(layer, base, top - 1.8, r - 1.9, fill, rng, specks)
    else:
        draw.ellipse(box(cx - 5.6, cy + 1.8 * lift, 5.6, 5.6 * SQUASH), fill=shade(inside, 1.12))
    return layer


def paint_setting_pan(face):
    base = pan_base()
    layer = pan_layer(CLAY, base)
    return on_foot_rim(layer, base, PAN[0][1], 60 + face, WEATHER)


def pan_overlay(stage, face):
    """The milk or the cream inside the rim, lightly weathered, as the crock's milk is."""
    layer = new_layer()
    top, r = PAN[-1]
    fill = PAN_CREAM if stage == "Cream" else PAN_MILK
    specks = [(shade(PAN_CREAM, 0.88)[:3], 30)] if stage == "Cream" else None
    paint_surface(layer, pan_base(), top - 1.8, r - 1.9, fill, random.Random(70 + face), specks)
    return hard_edges(finish(layer, 70 + face, OVERLAY_WEATHER))


def pan_icon(clay):
    return outlined(shrink(pan_layer(clay, (FOOT_X, FOOT_Y), PAN_ICON_LIFT)))


# --- The churn ---------------------------------------------------------------------------------------------------

def churn_point(level, angle, out=0.0):
    """A point on the churn's side, level being its height as a fraction of the churn's; out pushes it outward."""
    rx = CHURN_BASE_RX + (CHURN_RIM_RX - CHURN_BASE_RX) * level + out
    return (FOOT_X + rx * math.cos(angle), FOOT_Y - CHURN_H * level + rx * SQUASH * math.sin(angle))


def churn_body(rng):
    """The shadow, the staves darkening to the ground, then the three iron hoops."""
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    draw.ellipse(box(FOOT_X + 1, FOOT_Y + 1, CHURN_BASE_RX + 2, (CHURN_BASE_RX + 2) * SQUASH), fill=CHURN_SHADOW)
    edges = pzart.stave_edges(rng, CHURN_STAVES, 0.8, 1.2)
    for first, second in zip(edges, edges[1:]):
        tone = light_at((first + second) / 2) * rng.uniform(0.95, 1.05)
        left = [churn_point(level, first) for level in (0.0, 1.0)]
        right = [churn_point(level, second) for level in (0.0, 1.0)]
        poly(draw, left + right[::-1], shade(STAVE, tone))
        for _ in range(4):
            across = first + (second - first) * rng.random()
            start = rng.random()
            end = min(1.0, start + rng.uniform(0.1, 0.3))
            line(draw, churn_point(start, across), churn_point(end, across), shade(STAVE, tone * rng.uniform(0.88, 1.05)), 0.4)
        draw.line([(x * SS, y * SS) for x, y in left], fill=SEAM, width=max(1, SS * 3 // 4))
    layer = pzart.darken_down(layer, CHURN_TOP, FOOT_Y, FOOT_SHADE, SS)
    draw = ImageDraw.Draw(layer)
    for level, half_height in CHURN_HOOPS:
        for first, second, colour, tone in pzart.hoop_bands(rng, RUST_CHANCE, IRON, RUST):
            low, high = CHURN_H * level - half_height, CHURN_H * level + half_height
            points = []
            for z, angle in ((high, first), (high, second), (low, second), (low, first)):
                x, y = churn_point(level, angle, 0.7)
                points.append((x, y + CHURN_H * level - z))
            poly(draw, points, shade(colour, tone))
            line(draw, points[0], points[1], shade(IRON_LIT, tone), 0.5)
            line(draw, points[2], points[3], shade(IRON, tone * 0.45), 1)
    return layer


def churn_inside(rng):
    """The rim, then the far wall's staves running down into the dark."""
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    draw.ellipse(box(FOOT_X, CHURN_TOP, CHURN_RIM_RX, CHURN_RIM_RX * SQUASH), fill=shade(STAVE, 1.1))
    inside = new_layer()
    idraw = ImageDraw.Draw(inside)
    depth, floor_rx = 22.0, CHURN_INNER * 0.9

    def ring(cy, radius, angle):
        return (FOOT_X + radius * math.cos(angle), cy + radius * SQUASH * math.sin(angle))

    idraw.ellipse(box(FOOT_X, CHURN_TOP, CHURN_INNER, CHURN_INNER * SQUASH), fill=shade(INSIDE_WOOD, 0.6))
    edges = pzart.stave_edges(rng, CHURN_STAVES, 0.85, 1.15, start=math.pi)
    for first, second in zip(edges, edges[1:]):
        tone = pzart.inside_light((first + second) / 2) * rng.uniform(0.95, 1.05)
        poly(idraw, [ring(CHURN_TOP, CHURN_INNER, first), ring(CHURN_TOP, CHURN_INNER, second),
                     ring(CHURN_TOP + depth, floor_rx, second), ring(CHURN_TOP + depth, floor_rx, first)], shade(INSIDE_WOOD, tone))
        line(idraw, ring(CHURN_TOP, CHURN_INNER, second), ring(CHURN_TOP + depth, floor_rx, second), SEAM, 0.6)
    idraw.ellipse(box(FOOT_X, CHURN_TOP + depth, floor_rx, floor_rx * SQUASH), fill=shade(INSIDE_WOOD, 0.4))
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).ellipse(box(FOOT_X, CHURN_TOP, CHURN_INNER, CHURN_INNER * SQUASH), fill=255)
    inside.putalpha(ImageChops.multiply(inside.getchannel("A"), mask))
    layer.alpha_composite(inside)
    return layer


def churn_dasher():
    """The dasher's handle standing up out of the churn, lit on the left."""
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    low, high = CHURN_TOP + 3, CHURN_TOP - 34
    poly(draw, [(FOOT_X - 1.4, low), (FOOT_X + 1.4, low), (FOOT_X + 1.2, high), (FOOT_X - 1.2, high)], shade(DASHER, 0.8))
    line(draw, (FOOT_X - 0.7, low), (FOOT_X - 0.6, high), shade(DASHER, 1.1), 0.8)
    draw.ellipse(box(FOOT_X, high, 1.25, 0.6), fill=shade(DASHER, 1.15))
    return layer


def paint_churn(face):
    """The churn, empty, with its dasher: a fill overlay goes between the inside and the dasher, so the dasher is
    painted on the station tile and again on each overlay."""
    rng = random.Random(3 + face)
    layer = churn_body(rng)
    layer.alpha_composite(churn_inside(rng))
    layer.alpha_composite(churn_dasher())
    return hard_edges(pzart.weather(shrink(layer), random.Random(11 + face), CHURN_WEATHER, streaks=True))


def churn_overlay(stage, face):
    """The fluid a little below the rim, flecked: the cream wrinkled, the buttermilk with butter grains; the dasher
    over it."""
    colour, flecks = (CHURN_CREAM, CHURN_CREAM_FLECK) if stage == "Cream" else (BUTTERMILK, BUTTER_GRAIN)
    rng = random.Random((5 if stage == "Cream" else 7) + 10 * face)
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    y, rx = CHURN_TOP + 2.5, CHURN_INNER - 0.5
    draw.ellipse(box(FOOT_X, y, rx, rx * SQUASH), fill=shade(colour, 0.95))
    draw.ellipse(box(FOOT_X + 1, y + 0.4, rx - 2, (rx - 2) * SQUASH), fill=shade(colour, 1.03))
    for _ in range(40):
        angle = rng.uniform(0, 2 * math.pi)
        reach = math.sqrt(rng.random()) * (rx - 1.5)
        x, cy = FOOT_X + reach * math.cos(angle), y + reach * SQUASH * math.sin(angle)
        draw.ellipse(box(x, cy, 0.6, 0.35), fill=shade(flecks, rng.uniform(0.85, 1.05)))
    layer.alpha_composite(churn_dasher())
    return hard_edges(finish(layer, 80 + face, OVERLAY_WEATHER))


# --- Item icons -------------------------------------------------------------------------------------------------

def outlined(art):
    """Scales art down into an icon and rings it with a dark line, as vanilla's icons are."""
    art = art.crop(art.getbbox())
    size = ICON_SIZE - 4
    scale = size / max(art.size)
    art = art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))), Image.LANCZOS)
    icon = Image.new("RGBA", (ICON_SIZE, ICON_SIZE), (0, 0, 0, 0))
    icon.alpha_composite(art, ((ICON_SIZE - art.width) // 2, (ICON_SIZE - art.height) // 2))
    alpha = icon.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    solid = icon.copy()
    solid.putalpha(alpha)
    result = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    pixels, mask = result.load(), alpha.load()
    for y in range(ICON_SIZE):
        for x in range(ICON_SIZE):
            if mask[x, y] == 0 and any(0 <= x + dx < ICON_SIZE and 0 <= y + dy < ICON_SIZE and mask[x + dx, y + dy]
                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                pixels[x, y] = OUTLINE
    result.alpha_composite(solid)
    return result


def pot_icon(clay, lidded):
    layer = new_layer()
    base = (FOOT_X, FOOT_Y)
    paint_pot(layer, base, POT, clay, lugs=POT_LUGS)
    if lidded:
        paint_lid(layer, (FOOT_X, FOOT_Y - POT[-1][0] + 1), clay, shade(clay, 1.2)[:3])
    else:
        paint_mouth(layer, base, POT, 2.2, 10)
    return outlined(shrink(layer))


def wrapped_pot_icon():
    """The Yoghurt Pot bundled in towels, as every wrapped container is: it carries hot milk."""
    return towel_wrap(pot_icon(CLAY, lidded=True))


# --- Wrapped containers: the item's own icon bundled in towels -----------------------------------------------------
# Vanilla's icon for each wrapped look (Lua's M.WRAPPED_LOOKS: the two glass jars share one, as do the two metal
# buckets), and the pack each is in.
WRAPPED_VANILLA = {"Pot": "Item_Pot", "PotForged": "Item_Pot_Forged", "Jar": "Item_GlassJar",
                   "ClayJar": "Item_ClayJar_Fired", "Bucket": "Item_MetalBucket", "BucketCarved": "Item_Bucket_Crude"}
VANILLA_ICON_PACKS = ("UI.pack", "UI2.pack")
TOWEL = (228, 220, 202)
TOWEL_STRIPE = (168, 60, 52)
TOWEL_STRIPES = [(0.50, 0.56), (0.62, 0.66)]  # shares of the way down the bundle's body
BODY_SHARE = 0.8  # the container is drawn this tall, so the knot fits above it
SHOULDER = 0.3  # the body's top corners are rounded this far, as a share of its width
NECK = (0.12, 2)  # the gathered neck under the tie: half width as a share of the body's width, rows
KNOT = (0.27, 5)  # the ends above it: half width at their fullest, rows
THIN = 2  # pixels: parts thinner than about twice this (a bucket's bail, a pot's ear) aren't wrapped, and show


def grow(mask, steps, size):
    for _ in range(steps):
        mask = mask | {(x + dx, y + dy) for x, y in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                       if 0 <= x + dx < size and 0 <= y + dy < size}
    return mask


def wear(mask, steps):
    for _ in range(steps):
        mask = {(x, y) for x, y in mask
                if all((x + dx, y + dy) in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    return mask


def towel_wrap(icon):
    """icon (a 32 px item icon) bundled in towels: the container drawn a little smaller, its body covered and
    rounded at the shoulders, gathered at a twine neck with the ends puffed above it. Thin parts stay as drawn."""
    size = icon.width
    small = icon.resize((size, round(size * BODY_SHARE)), Image.LANCZOS)
    base = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    base.alpha_composite(small, (0, size - small.height))
    alpha = base.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    base.putalpha(alpha)
    alpha = alpha.load()
    solid = {(x, y) for x in range(size) for y in range(size) if alpha[x, y] > 0}
    towel = grow(grow(wear(solid, THIN), THIN, size), 1, size)
    top, bottom = min(y for _, y in towel), max(y for _, y in towel)
    left, right = min(x for x, _ in towel), max(x for x, _ in towel)
    width = right - left + 1
    radius = SHOULDER * width
    shaped = set()
    for x, y in towel:
        rise = y - top
        inset = radius - math.sqrt(max(0.0, radius ** 2 - (radius - rise) ** 2)) if rise < radius else 0
        row = [xx for xx, yy in towel if yy == y]
        if min(row) + inset <= x <= max(row) - inset:
            shaped.add((x, y))
    top = min(y for _, y in shaped)
    row = [x for x, y in shaped if y == top]
    centre = (min(row) + max(row)) / 2
    neck_half, neck_rows = max(1.5, NECK[0] * width), NECK[1]
    knot_half, knot_rows = KNOT[0] * width, KNOT[1]
    neck = {(x, y) for y in range(top - neck_rows, top) for x in range(size) if abs(x - centre) <= neck_half}
    knot = set()
    for step in range(knot_rows):
        y = top - neck_rows - 1 - step
        share = (step + 0.5) / knot_rows
        half = neck_half + (knot_half - neck_half) * math.sin(math.pi * min(share * 1.15, 1))
        for x in range(size):
            off = abs(x - centre)
            # Two ears: the top row is split in the middle.
            if off <= half and not (step == knot_rows - 1 and off < 1):
                knot.add((x, y))
    towel = {(x, y) for x, y in shaped | neck | knot if y >= 0}
    result = base.copy()
    pixels = result.load()
    spans = {}
    for x, y in towel:
        low, high = spans.get(y, (x, x))
        spans[y] = (min(low, x), max(high, x))
    for x, y in towel:
        low, high = spans[y]
        across = (x - low) / max(1, high - low)
        light = 1.12 - 0.32 * across
        light *= 1 - 0.06 * max(0.0, math.sin((x + 0.5 * y) * 0.9)) ** 6  # the folds, slanting
        colour = TOWEL
        down = (y - top) / max(1, bottom - top)
        if (x, y) in shaped and any(low_share <= down <= high_share for low_share, high_share in TOWEL_STRIPES):
            colour = TOWEL_STRIPE
        if (x, y) in neck:
            colour, light = TWINE, 1.0 - 0.3 * across
        elif (x, y) in knot:
            light *= 0.97
        pixels[x, y] = shade(colour, light)[:3] + (255,)
    shape = towel | solid
    for x, y in towel:
        if any(not (0 <= x + dx < size and 0 <= y + dy < size) or (x + dx, y + dy) not in shape
               for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            pixels[x, y] = OUTLINE
    return result


def vanilla_icons(game, names):
    found = {}
    for pack in VANILLA_ICON_PACKS:
        wanted = set(names) - found.keys()
        path = game / "media/texturepacks" / pack
        present = {name for name in wanted if name.encode() in path.read_bytes()}
        if present:
            found.update(pzart.extract_sprites(path, present))
    missing = set(names) - found.keys()
    if missing:
        raise SystemExit(f"vanilla icons not found: {sorted(missing)}")
    return found


def jar_icon(jar, mask, contents, cap):
    """The vanilla glass jar filled with contents, lighter at the top; with a linen cap tied on if cap is set."""
    icon = jar.copy()
    pixels = icon.load()
    fluid = [(x, y) for y in range(mask.height) for x in range(mask.width) if mask.getpixel((x, y))[3] > 0]
    top = min(y for _, y in fluid) + 3
    bottom = max(y for _, y in fluid)
    for x, y in fluid:
        if y >= top:
            depth = (y - top) / max(1, bottom - top)
            colour = shade(contents, 1.04 - 0.16 * depth) if y > top else shade(contents, 1.12)
            pixels[x, y] = colour[:3] + (255,)
    if cap:
        draw = ImageDraw.Draw(icon)
        left = min(x for x, y in fluid if y == min(yy for _, yy in fluid))
        right = max(x for x, y in fluid if y == min(yy for _, yy in fluid))
        lid_top = min(y for x in range(icon.width) for y in range(icon.height) if icon.getpixel((x, y))[3] > 0)
        draw.rectangle([left - 2, lid_top - 1, right + 2, lid_top + 4], fill=shade(LINEN, 1.0), outline=OUTLINE)
        draw.line([left - 3, lid_top + 6, left - 1, lid_top + 4], fill=shade(LINEN, 0.85))
        draw.line([right + 3, lid_top + 6, right + 1, lid_top + 4], fill=shade(LINEN, 0.8))
        draw.line([left - 1, lid_top + 3, right + 1, lid_top + 3], fill=shade(TWINE, 0.85))
    return icon


def clay_jar_icon(jar):
    """A vanilla clay jar with set yoghurt filling its mouth: the dark inside of the mouth turned white."""
    icon = jar.copy()
    pixels = icon.load()
    for y in range(3, 12):
        for x in range(19, 29):
            r, g, b, a = pixels[x, y]
            if a > 128 and 120 <= r + g + b < 260:
                pixels[x, y] = shade(YOGHURT, 1.0 - 0.025 * (y - 3) - 0.01 * (x - 19))[:3] + (255,)
    return icon


def cup_icon():
    """An empty yoghurt cup, open, with the foil gone: a square white tub, narrower at the foot, with a purple band,
    as vanilla's cups are square."""
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    cx, foot, height = FOOT_X, FOOT_Y, 26

    def corners(half, y):
        """A square seen from above at 2:1, as left, front, right, back."""
        return [(cx - half, y), (cx, y + half * SQUASH), (cx + half, y), (cx, y - half * SQUASH)]

    def side(bottom, top, i, j, low=0.0, high=1.0):
        """The quad between the bottom and top squares on edge i-j, from low to high up the side."""
        def at(k, t):
            return (bottom[k][0] + (top[k][0] - bottom[k][0]) * t, bottom[k][1] + (top[k][1] - bottom[k][1]) * t)
        return [at(i, low), at(j, low), at(j, high), at(i, high)]

    bottom, top = corners(10, foot), corners(13, foot - height)
    white, band = (234, 232, 228), (126, 70, 132)
    for (i, j), light in (((0, 1), 1.0), ((1, 2), 0.8)):
        poly(draw, side(bottom, top, i, j), shade(white, light))
        poly(draw, side(bottom, top, i, j, 0.3, 0.62), shade(band, light))
    # The open top: the rim, then the inside walls, lit on the far side and in shadow on the near.
    poly(draw, top, shade(white, 1.05))
    inner = corners(11.5, foot - height + 1)
    poly(draw, inner, shade(white, 0.72))
    floor = corners(9, foot - height + 9)
    poly(draw, [inner[0], inner[3], inner[2], floor[2], floor[3], floor[0]], shade(white, 0.9))
    return outlined(shrink(layer))


def grains_icon(colour, gloss, shrunk):
    """A small heap of kefir grains: lumpy florets, each a few overlapping knobs, lit from the top left. Dried ones are
    smaller and matt."""
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    rng = random.Random(41 if gloss else 43)
    size = 0.75 if shrunk else 1.0
    florets = [(-7, 3, 5.5), (5, 4, 5), (-1, -4, 6), (8, -4, 4), (-9, -5, 4), (1, 7, 4.5)]
    for fx, fy, fr in florets:
        fx, fy, fr = FOOT_X + fx * size, FOOT_Y - 20 + fy * size, fr * size
        for _ in range(5):
            kx, ky = fx + rng.uniform(-fr * 0.6, fr * 0.6), fy + rng.uniform(-fr * 0.5, fr * 0.5)
            kr = fr * rng.uniform(0.45, 0.7)
            draw.ellipse(box(kx, ky, kr, kr * 0.9), fill=shade(colour, 0.78))
            draw.ellipse(box(kx - kr * 0.15, ky - kr * 0.15, kr * 0.8, kr * 0.72), fill=shade(colour, 0.95))
            if gloss:
                draw.ellipse(box(kx - kr * 0.35, ky - kr * 0.35, kr * 0.25, kr * 0.2), fill=shade(colour, 1.12))
    return outlined(shrink(layer))


def packet_icon():
    """A paper seed-style packet, folded over at the top, with a blue label and a few dried grains printed on it."""
    layer = new_layer()
    draw = ImageDraw.Draw(layer)
    left, right, top, bottom = FOOT_X - 11, FOOT_X + 11, FOOT_Y - 40, FOOT_Y - 6
    poly(draw, [(left, top), (right, top), (right, bottom), (left, bottom)], shade(PACKET, 1.0))
    poly(draw, [(left, top), (right, top), (right, top + 5), (left, top + 5)], shade(PACKET, 0.82))
    poly(draw, [(left + 3, top + 9), (right - 3, top + 9), (right - 3, top + 15), (left + 3, top + 15)], PACKET_LABEL)
    for gx, gy, gr in ((-4, 23, 3), (2, 22, 2.6), (-1, 27, 2.8), (5, 27, 2.2)):
        draw.ellipse(box(FOOT_X + gx, top + gy, gr, gr * 0.9), fill=shade(KEFIR_DRIED, 0.9))
    return outlined(shrink(layer))


def recoloured(icon, colour):
    """A vanilla icon in another colour: each body pixel takes colour at the pixel's own lightness against the
    icon's lightest, so the shading stays; the dark outline is kept."""
    icon = icon.convert("RGBA")
    pixels = icon.load()
    lightness = [sum(pixels[x, y][:3]) for y in range(icon.height) for x in range(icon.width) if pixels[x, y][3] > 128]
    top = max(lightness)
    for y in range(icon.height):
        for x in range(icon.width):
            r, g, b, a = pixels[x, y]
            if a > 0 and r + g + b > 200:
                pixels[x, y] = shade(colour, (r + g + b) / top)[:3] + (a,)
    return icon


def write_icons(folder, game):
    folder.mkdir(parents=True, exist_ok=True)
    jars = pzart.extract_sprites(game / "media/texturepacks/UI2.pack", {"Item_GlassJar", "Item_GlassJar_Mask",
                                 "Item_ClayJar_Fired", "Item_ClayJar_Glazed_Fired"})
    jar, mask = jars["Item_GlassJar"], jars["Item_GlassJar_Mask"]
    icons = {
        "YoghurtPotUnfired": pot_icon(RAW_CLAY, lidded=True),
        "YoghurtPot": pot_icon(CLAY, lidded=True),
        "JarOfYoghurt": jar_icon(jar, mask, YOGHURT, cap=False),
        "ActiveYoghurtStarter": jar_icon(jar, mask, CULTURE, cap=True),
        "EmptyYoghurtContainer": cup_icon(),
        "WrappedYoghurtPot": wrapped_pot_icon(),
        "KefirGrains": grains_icon(KEFIR_LIVE, gloss=True, shrunk=False),
        "DriedKefirGrains": grains_icon(KEFIR_DRIED, gloss=False, shrunk=True),
        "KefirGrainsPacket": packet_icon(),
        "SettingPanUnfired": pan_icon(RAW_CLAY),
        "SettingPan": pan_icon(CLAY),
    }
    assert list(icons) == ITEM_ICONS
    # The same Jar of Yoghurt item, as it looks in a clay jar: World sets it by the jar it was collected in.
    icons["JarOfYoghurt_Clay"] = clay_jar_icon(jars["Item_ClayJar_Fired"])
    icons["JarOfYoghurt_Glazed"] = clay_jar_icon(jars["Item_ClayJar_Glazed_Fired"])
    vanilla = vanilla_icons(game, [*WRAPPED_VANILLA.values(), "Item_Butter", "Item_Egg"])
    # Clarified Butter: vanilla's butter block in ghee's amber.
    icons["ClarifiedButter"] = recoloured(vanilla["Item_Butter"], GHEE)
    for look, name in WRAPPED_VANILLA.items():
        icons["Wrapped" + look] = towel_wrap(vanilla[name])
    # The calf and lamb stomach, raw and salted (tools/stomach_art.py).
    for name in stomach_art.ICONS:
        icons[name] = stomach_art.icon(name)
    for name in stomach_art.DRIED_ICONS:
        icons[name] = stomach_art.dried_icon(name)
    # The fresh cheese, draining and drained (tools/cheese_art.py).
    for name in cheese_art.ICONS:
        icons[name] = cheese_art.icon(name)
    # The Salted Egg (tools/egg_art.py).
    icons["SaltedEgg"] = egg_art.salted_icon(vanilla["Item_Egg"])
    for name, icon in icons.items():
        icon.save(folder / f"Item_{name}.png")


# --- Depth --------------------------------------------------------------------------------------------------------
# B42 draws each tile against a depth shape from tileGeometry.txt. A tile with none gets a flat default that hid
# whatever we paint on the floor in front of the pot: its shadow and the lid. Each station gets a thin slab over its
# whole floor and a cross of two boxes round its pot. Units are vanilla's: 10000 across a tile; up, about 129 a
# pixel (measured on vanilla's fridge, appliances_refrigeration_01_0, against its sprite).
GEOMETRY_UNIT = 10000
HEIGHT_PER_PX = 129
SLAB = 100


def geometry_boxes(profile):
    radius = max(r for _, r in profile) / (pzart.DIAMOND_HALF_W * math.sqrt(2)) * GEOMETRY_UNIT
    wide, narrow = round(radius * 0.92), round(radius * 0.6)
    height = round(profile[-1][0] * HEIGHT_PER_PX)
    half = GEOMETRY_UNIT // 2
    return [((-half, 0, -half), (half, SLAB, half)),
            ((-wide, 0, -narrow), (wide, height, narrow)),
            ((-narrow, 0, -wide), (narrow, height, wide))]


def write_geometry(path):
    """tileGeometry.txt for the stations and every overlay: the game reads it from common/media only."""
    shapes = {INCUBATOR: geometry_boxes(POT), CROCK: geometry_boxes(CROCK_BODY), SETTING_PAN: geometry_boxes(PAN),
              CHURN: geometry_boxes([(0, CHURN_BASE_RX), (CHURN_H, CHURN_RIM_RX)]),
              BOARD: geometry_boxes([(0, 26), (cheese_art.BOARD_Z0 + 4, 26)]),
              PRESS: geometry_boxes([(0, 26), (cheese_art.PRESS_Z + cheese_art.HOOP_H + 12, 26)])}
    owners = {**{index: INCUBATOR for index in OVERLAYS["incubator"].values()},
              **{index: CROCK for index in OVERLAYS["crock"].values()},
              **{index: SETTING_PAN for index in OVERLAYS["pan"].values()},
              **{index: CHURN for index in OVERLAYS["churn"].values()},
              **{BOARD_BUNDLES + i * len(FACES): BOARD for i in range(cheese_art.BUNDLES)}, BOARD_WHEY: BOARD,
              **{PRESS_WHEELS + i * len(FACES): PRESS for i in range(cheese_art.PRESS_MOST + 1)}, PRESS_WHEY: PRESS,
              INCUBATOR: INCUBATOR, CROCK: CROCK, SETTING_PAN: SETTING_PAN, CHURN: CHURN, BOARD: BOARD, PRESS: PRESS}
    lines = ["tileGeometry", "{", "    VERSION = 2,", "", "    tileset", "    {", f"        name = {TILESET},", ""]
    for first in sorted(owners):
        for index in range(first, first + len(FACES)):
            lines += [f"        /* {TILESET}_{index} */", "        tile", "        {",
                      f"            xy = {index % COLUMNS}x{index // COLUMNS},", ""]
            for low, high in shapes[owners[first]]:
                lines += ["            box", "            {", "                translate = 0x0x0,",
                          "                rotate = 0x0x0,", "                min = {}x{}x{},".format(*low),
                          "                max = {}x{}x{},".format(*high), "            }", ""]
            lines += ["        }", ""]
    lines += ["    }", "}", ""]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines), encoding="utf8")


# --- Output -----------------------------------------------------------------------------------------------------

# Kefir grains on TP Core's Drying Cloth: a small heap of knobbly grains on each of its five lots, wet (glossy white) or
# dry (smaller, yellowed). The same on either face of the cloth: its lots are a die's five.
GRAINS = 24
GRAIN_STATES = ["wet", "dry"]
GRAIN_COLOURS = {
    "wet": dict(body=(246, 244, 236), shade=(212, 208, 196), shine=(255, 255, 255)),
    "dry": dict(body=(226, 210, 160), shade=(188, 168, 118), shine=(240, 228, 190)),
}


def grain_index(lot, state):
    return GRAINS + GRAIN_STATES.index(state) * len(cloth_art.LOTS) + lot


def paint_grains(lot, state):
    rng = random.Random(lot * 7 + 1)
    layer = pzart.new_layer(SS)
    d = ImageDraw.Draw(layer)
    colours = GRAIN_COLOURS[state]
    lx, ly = cloth_art.lot_spot(lot)
    size = 1.0 if state == "wet" else 0.8
    blobs = sorted([(rng.uniform(-0.07, 0.07), rng.uniform(-0.07, 0.07), rng.uniform(1.6, 2.6)) for _ in range(12)],
                   key=lambda b: b[0] + b[1])
    for x, y, r in blobs:
        cx, cy = (v * SS for v in pzart.project(lx + x * size, ly + y * size, 1.0 + r))
        r = r * SS * size
        d.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r * 0.8], fill=colours["shade"] + (255,))
        d.ellipse([cx - r * 0.85, cy - r * 0.85, cx + r * 0.7, cy + r * 0.55], fill=colours["body"] + (255,))
        if state == "wet":
            d.ellipse([cx - r * 0.5, cy - r * 0.6, cx - r * 0.1, cy - r * 0.25], fill=colours["shine"] + (255,))
    return pzart.shrink(layer)


def lua_tiles():
    prefix = TILESET + "_"
    return {
        "PREFIX": prefix,
        "SHEETS": [{"prefix": prefix, "tiles": COLUMNS * ROWS}],
        "FACE_COUNT": len(FACES),
        "STATIONS": [prefix + str(base + offset) for base in (INCUBATOR, CROCK, SETTING_PAN, CHURN, BOARD, PRESS) for offset in range(len(FACES))],
        "INCUBATOR": INCUBATOR,
        "CROCK": CROCK,
        "SETTING_PAN": SETTING_PAN,
        "CHURN": CHURN,
        "OVERLAYS": OVERLAYS,
        "GRAINS": GRAINS,
        "GRAIN_STATES": {name: index for index, name in enumerate(GRAIN_STATES)},
        "VAT_LOOKS": VAT_LOOKS,
        "VAT_SPRITES": [prefix + str(base + offset) for base in VAT_LOOKS.values() for offset in range(len(FACES))],
        "VAT_SURFACE": VAT_SURFACE,
        "TUB_STOMACH": TUB_STOMACH,
        "STOMACH_SPOTS": STOMACH_SPOTS,
        "STOMACH_LOOKS": stomach_art.LOOKS,
        "STOMACH_ANIMALS": stomach_art.ANIMALS,
        "FRAME_SPOTS": FRAME_SPOTS,
        "BOARD": BOARD,
        "BOARD_BUNDLES": BOARD_BUNDLES,
        "BOARD_WHEY": BOARD_WHEY,
        "BOARD_MOST": cheese_art.BUNDLES,
        "BARREL_CHEESE": BARREL_CHEESE,
        "BARREL_CHEESE_BRINE": BARREL_CHEESE_BRINE,
        "PRESS": PRESS,
        "PRESS_WHEELS": PRESS_WHEELS,
        "PRESS_MOST": cheese_art.PRESS_MOST,
        "PRESS_WHEY": PRESS_WHEY,
        "BARREL_EGGS": BARREL_EGGS,
        "BARREL_EGGS_FLAT": BARREL_EGGS_FLAT,
        "BARREL_EGGS_BRINE": BARREL_EGGS_BRINE,
        "BARREL_LIMEWATER": BARREL_LIMEWATER,
    }


def contact_sheet(tiles, path):
    """Every stage over its station, for checking the art by eye; kept out of the mod."""
    rows = [(INCUBATOR, OVERLAYS["incubator"]), (CROCK, OVERLAYS["crock"]), (SETTING_PAN, OVERLAYS["pan"]), (CHURN, OVERLAYS["churn"])]
    sheet = Image.new("RGBA", (TILE_W * (1 + max(len(stages) for _, stages in rows)), TILE_H * len(rows)), (96, 110, 88, 255))
    for y, (base, stages) in enumerate(rows):
        for x, index in enumerate([None] + list(stages.values())):
            cell = tiles[base].copy()
            if index is not None:
                cell.alpha_composite(tiles[index])
            sheet.alpha_composite(cell, (x * TILE_W, y * TILE_H))
    sheet.save(path)


def main():
    default_game = Path.home() / ".local/share/Steam/steamapps/common/ProjectZomboid/projectzomboid"
    game = Path(sys.argv[1]) if len(sys.argv) > 1 else default_game
    media = Path(__file__).resolve().parent.parent / "42" / "media"
    pzart.write_lua_tiles(media, MOD, lua_tiles(), "tools/build_tileset.py")
    write_icons(media / "textures", game)
    tiles = {}
    for face in range(len(FACES)):
        tiles[INCUBATOR + face] = paint_incubator(face)
        tiles[CROCK + face] = paint_crock(face)
        for stage, index in OVERLAYS["incubator"].items():
            tiles[index + face] = incubator_overlay(stage, face)
        for stage, index in OVERLAYS["crock"].items():
            tiles[index + face] = crock_overlay(stage, face)
        tiles[SETTING_PAN + face] = paint_setting_pan(face)
        for stage, index in OVERLAYS["pan"].items():
            tiles[index + face] = pan_overlay(stage, face)
        tiles[CHURN + face] = paint_churn(face)
        for stage, index in OVERLAYS["churn"].items():
            tiles[index + face] = churn_overlay(stage, face)
    for state in GRAIN_STATES:
        for lot in range(len(cloth_art.LOTS)):
            tiles[grain_index(lot, state)] = paint_grains(lot, state)
    for face in range(len(FACES)):
        for contents in vat_art.CONTENTS:
            for fire in vat_art.FIRES:
                tiles[VAT_LOOKS[contents + fire] + face] = vat_art.paint_tile(contents, fire, face)
        tiles[VAT_SURFACE + face] = vat_art.paint_surface(face)
        tiles[TUB_STOMACH + face] = stomach_art.tub_overlay(face)
        for animal, name in enumerate(stomach_art.ANIMALS):
            for look in range(stomach_art.LOOKS):
                for slot in range(FRAME_SPOTS):
                    tiles[stomach_spot(animal, look, slot, face)] = stomach_art.spot_overlay(face, slot, look, name)
        tiles[BOARD + face] = cheese_art.paint_board(face)
        for count in range(1, cheese_art.BUNDLES + 1):
            tiles[BOARD_BUNDLES + (count - 1) * len(FACES) + face] = cheese_art.paint_bundles(count, face)
        tiles[BOARD_WHEY + face] = cheese_art.paint_whey(face)
        tiles[BARREL_CHEESE + face] = cheese_art.paint_barrel_cheese(face, False)
        tiles[BARREL_CHEESE_BRINE + face] = cheese_art.paint_barrel_cheese(face, True)
        tiles[PRESS + face] = cheese_art.paint_press(face)
        for count in range(cheese_art.PRESS_MOST + 1):
            tiles[PRESS_WHEELS + count * len(FACES) + face] = cheese_art.paint_press_wheels(count, face)
        tiles[PRESS_WHEY + face] = cheese_art.paint_press_whey(face)
        for look, index in (("limewater", BARREL_EGGS), ("flat", BARREL_EGGS_FLAT), ("brine", BARREL_EGGS_BRINE)):
            tiles[index + face] = egg_art.paint_eggs(look, face)
        tiles[BARREL_LIMEWATER + face] = egg_art.paint_limewater(face)
    assert max(tiles) < COLUMNS * ROWS, "the tileset is full"
    pzart.write_pack(media / "texturepacks" / f"{NAME}.pack", tiles, NAME, TILESET, PAGE_SIZE)
    pzart.write_tiles(media / f"{NAME}.tiles", [(TILESET, COLUMNS, ROWS)], TILE_PROPS)
    write_geometry(media.parent.parent / "common" / "media" / "tileGeometry.txt")
    # The grains lie on TP Core's Drying Cloth: its rug depth, so a character standing there is drawn over them too.
    pzart.write_depth_assignments(media.parent.parent / "common" / "media" / "tileDepthTextureAssignments.txt",
                                  {f"{TILESET}_{grain_index(lot, state)}": pzart.RUG_DEPTH
                                   for state in GRAIN_STATES for lot in range(len(cloth_art.LOTS))})
    empty = tiles[INCUBATOR].copy()
    empty.alpha_composite(tiles[OVERLAYS["incubator"]["Empty"]])
    pzart.write_build_icon(empty, media / "textures" / "Item_YoghurtIncubator.png")
    pzart.write_build_icon(tiles[CROCK], media / "textures" / "Item_StarterCultureCrock.png")
    pzart.write_build_icon(tiles[SETTING_PAN], media / "textures" / "Item_SettingPanStation.png")
    pzart.write_build_icon(tiles[CHURN], media / "textures" / "Item_Churn.png")
    pzart.write_build_icon(tiles[BOARD], media / "textures" / "Item_DrainingBoard.png")
    press = tiles[PRESS].copy()
    press.alpha_composite(tiles[PRESS_WHEELS])
    pzart.write_build_icon(press, media / "textures" / "Item_CheesePress.png")
    # The copper vat: the item, its menu rows and Fit / Remove (empty, holding), and the Stone Hearth (Copper Vat) out,
    # lit and banked (its Info, Bank, Stoke).
    vat_art.paint_icon(False).save(media / "textures" / "Item_TPCopperVat.png")
    vat_art.paint_icon(True).save(media / "textures" / "Item_TPCopperVatFull.png")
    pzart.write_build_icon(tiles[VAT_LOOKS["Empty"]], media / "textures" / "Item_TPStoneHearthCopperVat.png")
    for fire in ("Lit", "Banked"):
        pzart.write_build_icon(tiles[VAT_LOOKS["Empty" + fire]], media / "textures" / f"Item_TPStoneHearthCopperVat{fire}.png",
                               vat_art.B.MENU_ICON)
    # The mod list shows the pot wrapped in its cloth, the incubator's most telling stage.
    wrapped = tiles[INCUBATOR].copy()
    wrapped.alpha_composite(tiles[OVERLAYS["incubator"]["Incubating"]])
    pzart.write_mod_icon(wrapped, media.parent / "icon.png")
    if len(sys.argv) > 2:
        contact_sheet(tiles, sys.argv[2])
    print(f"wrote {NAME}.pack and {NAME}.tiles to {media}")


if __name__ == "__main__":
    main()
