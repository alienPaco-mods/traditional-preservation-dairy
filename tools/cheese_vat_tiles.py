"""The copper cheese vat's art, for build_tileset.py: the Stone Hearth with Dairy's vat fitted (ROADMAP section 4, "After
the churn"; mock approved session 83, WIP/TPCore/art/cheese_vat_mock.py, shape B2 on legs). TP Core's Stone Hearth body,
door, slab, glow and steam are drawn by Core's own tools/build_tileset.py, imported here, so the stone matches the
cauldron's.

An open copper bell holding 60 L, wide and shallow, bare copper inside as the Alpine cheese kettles are, sooted below the
belly outside, standing over the hole on four quarter bars riveted to its side (forged on, Forge Copper Vat), their
feet in a bead of mortar on the slab: no chain or hook. Whole-hearth tiles, each a fireplace, by the fire (out, lit, banked: the glow
baked in) and whether it steams. What the vat holds is the overlay, a pale surface the game tints with the fluid's
colour, as the cauldron's.
"""
import math
import os
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(os.environ.get("TPCORE", Path(__file__).resolve().parents[2] / "TraditionalPreservationCore")) / "tools"))
import build_tileset as B  # noqa: E402  TP Core's
import pzart  # noqa: E402
from pzart import shrink, tint as shade  # noqa: E402

SS = B.SS
COPPER = (176, 98, 58)          # the outside above the soot
COPPER_IN = (150, 82, 48)       # the bowl
COPPER_LIT = (206, 124, 78)     # its lit far wall
COPPER_SHEEN = (240, 182, 130)  # the rim's warm sheen
COPPER_SOOT = (30, 24, 22)
HAMMER_CU = (128, 70, 42)       # planishing marks inside
GREEN = (78, 96, 70)            # a fleck or two of verdigris at the rim
LEG = (70, 68, 66)              # the quarter bars, sooted iron
SURFACE = (222, 222, 222)       # the overlay, greys the game tints
SURFACE_LIGHT = (244, 244, 244)
SURFACE_SHADE = (176, 176, 176)

VAT_R = 0.31                    # the bell's widest, in tiles (the slab reaches 0.50)
VAT_H = 24                      # px from bottom to lip
LEG_LIFT = 9                    # px the vat stands above the slab on its legs
LEG_T = 0.3                     # how far up its side the legs are riveted on, 0 bottom to 1 lip
# The bell, bottom to lip: (height share, radius share).
PROFILE = [(0.0, 0.46), (0.1, 0.74), (0.24, 0.88), (0.42, 0.94), (0.62, 0.97), (0.82, 1.0), (0.94, 1.03), (1.0, 1.07)]

# Whole-hearth looks: Empty (still, or anything under the overlay) or Steam, and the fire. The Lua reads the tile
# numbers from Tiles.lua.
CONTENTS = ("Empty", "Steam")
FIRES = ("", "Lit", "Banked")


def shape():
    """Core's kettle drawing with the vat's size, profile and copper."""
    bottom = B.TOP + B.CAP + LEG_LIFT
    return B.shape({"KETTLE_R": VAT_R, "KETTLE_H": VAT_H, "PROFILE": PROFILE, "KETTLE_BOTTOM": bottom,
                    "KETTLE_TOP": bottom + VAT_H, "KETTLE": COPPER, "KETTLE_SOOT": COPPER_SOOT, "METAL": COPPER_IN,
                    "METAL_LIT": COPPER_LIT, "SPECULAR": COPPER_SHEEN, "HAMMER": HAMMER_CU, "VERDIGRIS": GREEN})


def leg_points():
    """The four legs, on the diagonals: two either side and one front and back, whichever the facing."""
    r = B.kettle_radius(LEG_T) * 0.98
    return [(r * math.cos(a), r * math.sin(a)) for a in (math.pi * k / 2 + math.pi / 4 for k in range(4))]


def paint_leg(draw, x, y, light):
    """A quarter bar from the slab up to where it is riveted on the vat's side, splayed out a little at the foot,
    sooted; a bead of mortar where it stands."""
    foot = 1.12
    bx, by = pzart.project(x * foot, y * foot, B.TOP + B.CAP)
    tx, ty = pzart.project(x, y, B.KETTLE_BOTTOM + B.KETTLE_H * LEG_T)
    draw.ellipse(B.box(bx, by + 0.3, 1.8, 0.9), fill=shade(B.MORTAR, 0.7))
    draw.line([(bx * SS, by * SS), (tx * SS, ty * SS)], fill=shade(LEG, 0.7 * light), width=int(2.2 * SS))
    draw.line([((bx - 0.5) * SS, by * SS), ((tx - 0.5) * SS, ty * SS)], fill=shade(LEG, 1.3 * light), width=int(0.8 * SS))
    draw.ellipse(B.box(tx, ty, 0.9, 0.9), fill=shade(LEG, 1.1 * light))


def paint_tile(contents, fire, face):
    """A whole-hearth tile: the stone with its hole, the legs behind, the vat, the legs in front, its fire's glow,
    steam over it."""
    with shape():
        light = 1.0 if B.FACES[face] == "S" else 0.85
        layer = B.body(face, True)
        legs = leg_points()
        for x, y in legs:
            if x + y < 0.001:
                paint_leg(ImageDraw.Draw(layer), x, y, light)
        vat, _ = B.paint_kettle("Empty", face)
        layer.alpha_composite(vat)
        draw = ImageDraw.Draw(layer)
        for x, y in legs:
            if x + y >= 0.001:
                paint_leg(draw, x, y, light)
        tile = pzart.hard_edges(pzart.weather(shrink(layer), random.Random(190 + face), B.WEATHER).convert("RGBA"))
        if fire:
            tile.alpha_composite(B.paint_glow(fire, face))
        if contents == "Steam":
            tile.alpha_composite(shrink(B.steam()))
    return tile


def paint_surface(face):
    """The overlay: what the vat holds, a pale surface in its mouth with a lighter middle and a shadowed far rim, the
    game tints it. Nothing passes in front of the mouth, so nothing is cut out of it."""
    with shape():
        layer = pzart.new_layer(SS)
        draw = ImageDraw.Draw(layer)
        cx, cy = pzart.project(0, 0, B.KETTLE_TOP)
        rx, ry = B.ellipse_r(B.kettle_radius(1.0) * 0.97)
        irx, iry, sy = rx - 2.6, ry - 1.9, cy + 2.0
        draw.ellipse(B.box(cx, sy, irx, iry), fill=SURFACE + (255,))
        draw.ellipse(B.box(cx - 2, sy - 0.6, irx - 3.8, iry - 2), fill=SURFACE_LIGHT + (255,))
        draw.arc(B.box(cx, sy, irx, iry), 190, 350, fill=SURFACE_SHADE + (255,), width=SS)
    return pzart.hard_edges(shrink(layer).convert("RGBA"))


def paint_icon(full, size=B.MENU_ICON):
    """The vat from the side, for the item and its menu rows: the copper bell sooted below, its rolled lip lit from the
    left, standing on four short legs; full, a pale surface in its mouth."""
    s = B.ICON_SS
    n = size * s
    icon = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    draw = ImageDraw.Draw(icon)
    cx, legs_bottom = n / 2, 30 * s
    bottom, height, widest = 25 * s, 13 * s, 12.5 * s
    for side, depth in ((-1, 0.62), (1, 0.62), (-1, 0.25), (1, 0.25)):
        x = cx + side * widest * depth
        draw.line([(x, bottom - 3 * s), (x + side * 1.2 * s, legs_bottom)], fill=shade(LEG, 1.2 if side < 0 else 0.8),
                  width=int(1.4 * s))
    top = bottom - height
    for row in range(int(height) + 1):
        t = row / height
        with shape():
            half = widest * B.kettle_radius(t) / VAT_R
        y = bottom - row
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x - cx) / half
            light = 0.55 + 0.8 * max(0.0, math.cos((u + 0.45) * 1.6)) ** 1.5
            sooted = B.soot_share(t, math.pi / 2 - u, 1.3)
            colour = tuple(int(c0 * (1 - sooted) + c1 * sooted)
                           for c0, c1 in zip(shade(COPPER, light)[:3], shade(COPPER_SOOT, 0.6 + 0.5 * light)[:3]))
            draw.point((x, y), fill=colour + (255,))
    lip_half, ry = widest * PROFILE[-1][1], 3.6 * s
    draw.ellipse(B.icon_box(cx, top, lip_half, ry), fill=shade(COPPER, 0.4))
    draw.ellipse(B.icon_box(cx, top + 0.2 * s, lip_half - 1.6 * s, ry - 0.9 * s),
                 fill=B.MILK + (255,) if full else shade(COPPER_IN, 0.55))
    for i in range(160):
        a = 2 * math.pi * i / 160
        light = 0.7 + 0.8 * max(0.0, math.cos(a - 2.4)) ** 2
        draw.ellipse(B.icon_box(cx + (lip_half - 0.5 * s) * math.cos(a), top + (ry - 0.3 * s) * math.sin(a), 1.3 * s, 0.9 * s),
                     fill=shade(COPPER, light))
    for i in range(30):
        a = 2.3 + 0.9 * i / 29
        draw.ellipse(B.icon_box(cx + (lip_half - 0.5 * s) * math.cos(a), top + (ry - 0.3 * s) * math.sin(a) - 0.4 * s,
                                0.7 * s, 0.35 * s), fill=COPPER_SHEEN + (255,))
    return B.outlined(icon.resize((size, size), Image.LANCZOS), (24, 16, 12))
