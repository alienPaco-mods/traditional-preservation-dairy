"""The fresh cheese's art, for build_tileset.py: Fresh Cheese (Draining), the curd tied up in its cloth with whey
darkening the cloth's foot and a drop falling, and Fresh Cheese, a soft white round with the cloth's weave pressed into
its top (mock WIP/TPCore/art/fresh_cheese_mock.png, session 86); Ricotta, a grainy white heap (art/ricotta_mock.png, B);
Firm Curd, a squared slab, and Brined Cheese, a round (art/brined_cheese_mock.png; the round, session 89); the pressed
hard cheese's bundle, wheels and piece, and the Cheese Press (art/cheese_press_mock.png, session 91).

Usage: imported by build_tileset.py.
"""
import math
import random

from PIL import Image, ImageDraw

import pzart
from stomach_art import outlined

ICON, SS = 32, 8

CLOTH = (226, 218, 198)        # undyed cotton, a little grey
CLOTH_SHADE = (190, 180, 158)
CLOTH_EDGE = (110, 100, 84)
WET = (200, 202, 158)          # the whey soaking the cloth's foot: greener, darker
WHEY_DROP = (214, 220, 168)
TIE = (150, 120, 84)           # the string
CHEESE = (246, 243, 232)       # fresh curd: white, a little cream
CHEESE_SIDE = (222, 216, 196)
CHEESE_EDGE = (128, 120, 100)
WEAVE = (226, 220, 202)


def ellipse(draw, cx, cy, rx, ry, colour):
    draw.ellipse(((cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS), fill=colour + (255,))


def draining_icon():
    """The bundle: a round sack of cloth gathered at the top into a twist with its string, wet at the foot."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # The sack: shade first, then the lit side, then the wet foot clipped to it.
    ellipse(draw, 16, 19, 10.5, 9, CLOTH_SHADE)
    ellipse(draw, 15, 18, 9, 8, CLOTH)
    mask = layer.split()[3]
    wet = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    ImageDraw.Draw(wet).ellipse((5 * SS, 21 * SS, 27 * SS, 33 * SS), fill=WET + (255,))
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(wet, (0, 0), mask)
    layer.alpha_composite(clipped)
    # Folds running up to the gather.
    for angle in (-0.6, -0.2, 0.25, 0.65):
        x0, y0 = 16 + math.sin(angle) * 9, 17 + math.cos(angle) * 4
        draw.line((x0 * SS, y0 * SS, 16 * SS, 9.5 * SS), fill=CLOTH_SHADE + (255,), width=SS)
    # The gathered neck and its twisted ends above the string.
    draw.polygon([(13 * SS, 11 * SS), (19 * SS, 11 * SS), (17.5 * SS, 8 * SS), (14.5 * SS, 8 * SS)], fill=CLOTH + (255,))
    draw.polygon([(14.5 * SS, 8 * SS), (12 * SS, 3 * SS), (15.5 * SS, 4 * SS), (16 * SS, 8 * SS)], fill=CLOTH_SHADE + (255,))
    draw.polygon([(16 * SS, 8 * SS), (17 * SS, 2.5 * SS), (20 * SS, 4.5 * SS), (17.5 * SS, 8 * SS)], fill=CLOTH + (255,))
    draw.rectangle((13.5 * SS, 9 * SS, 18.5 * SS, 10.4 * SS), fill=TIE + (255,))
    art = outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), CLOTH_EDGE)
    # A drop of whey under it, after the outline so it stays a single bright pixel pair.
    art.putpixel((16, 29), WHEY_DROP + (255,))
    art.putpixel((16, 30), pzart.tint(WHEY_DROP, 0.8))
    return art


def cheese_icon():
    """A squat round seen from above at a slant: its side, then its top with the cloth's weave pressed in."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, top, rx, ry, height = 16, 14, 12, 6.5, 7
    draw.rectangle(((cx - rx) * SS, top * SS, (cx + rx) * SS, (top + height) * SS), fill=CHEESE_SIDE + (255,))
    ellipse(draw, cx, top + height, rx, ry, CHEESE_SIDE)
    ellipse(draw, cx, top, rx, ry, CHEESE)
    # The weave: faint crossing lines on the top only.
    weave = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    weave_draw = ImageDraw.Draw(weave)
    for step in range(-14, 16, 2):
        weave_draw.line(((cx + step - 8) * SS, (top - 8) * SS, (cx + step + 8) * SS, (top + 8) * SS), fill=WEAVE + (255,), width=SS // 2)
    top_mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(top_mask).ellipse(((cx - rx + 1.5) * SS, (top - ry + 1.2) * SS, (cx + rx - 1.5) * SS, (top + ry - 1.2) * SS), fill=255)
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(weave, (0, 0), top_mask)
    layer.alpha_composite(clipped)
    # A little whey bead at the foot: it is fresh.
    rng = random.Random(7)
    for _ in range(3):
        x = rng.uniform(cx - rx + 3, cx + rx - 3)
        ellipse(draw, x, top + height + ry - 1.2, 0.7, 0.5, WHEY_DROP)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), CHEESE_EDGE)


RICOTTA = (250, 249, 243)       # whiter than the fresh cheese: whey proteins, little fat
RICOTTA_SHADE = (222, 220, 208)
RICOTTA_EDGE = (124, 120, 106)
GRAIN_LIT = (255, 255, 252)
GRAIN_DARK = (214, 211, 198)


def ricotta_icon(rx=13.5, height=10, seed=5):
    """Ricotta: a soft low heap (look B of art/ricotta_mock.png, user's go session 88), a shaded dome on a wider foot,
    fine grains over it, a bead of scotta at its foot. Ricotta (Draining) is the fresh cheese's bundle."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, foot = 16, 23
    ellipse(draw, cx + 0.8, foot, rx + 1, 4.5, RICOTTA_SHADE)
    draw.chord(((cx - rx) * SS, (foot - height) * SS, (cx + rx) * SS, (foot + height) * SS), 180, 360,
               fill=RICOTTA_SHADE + (255,))
    draw.chord(((cx - rx) * SS, (foot - height) * SS, (cx + rx - 2) * SS, (foot + height - 3) * SS), 180, 360,
               fill=RICOTTA + (255,))
    ellipse(draw, cx - 0.5, foot - 0.3, rx - 0.3, 3.6, RICOTTA)
    mask = layer.split()[3]
    grain = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    grain_draw = ImageDraw.Draw(grain)
    rng = random.Random(seed)
    for _ in range(70):
        x, y = rng.uniform(cx - rx, cx + rx), rng.uniform(foot - height, foot + 4)
        colour = GRAIN_DARK if rng.random() < 0.55 else GRAIN_LIT
        grain_draw.ellipse(((x - 0.6) * SS, (y - 0.5) * SS, (x + 0.6) * SS, (y + 0.5) * SS), fill=colour + (255,))
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(grain, (0, 0), mask)
    layer.alpha_composite(clipped)
    art = outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), RICOTTA_EDGE)
    art.putpixel((cx + int(rx) - 2, foot + 4), WHEY_DROP + (255,))
    return art


# The brined cheese's (mock WIP/TPCore/art/brined_cheese_mock.png, user's go session 89, icon B): Firm Curd, a squared
# slab, creamy, the cloth's weave pressed into its top; Brined Cheese, a whole round (user, session 89), whiter, with the
# small slits of a white brined cheese and a bead of brine at its foot.
CURD = (244, 238, 220)
CURD_SIDE = (220, 210, 184)
BRINED = (248, 246, 238)
BRINED_SIDE = (224, 220, 204)
BRINED_EDGE = (120, 116, 100)
BRINE = (226, 222, 196)


def slab(top_colour, side_colour, cracked=False):
    """A squared slab seen at a slant: front and side faces, a lit top. Returns the layer, its draw and its top."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    top = [(5, 12), (19, 8), (28, 12), (14, 16.5)]
    front = [(5, 12), (14, 16.5), (14, 25), (5, 20.5)]
    side = [(14, 16.5), (28, 12), (28, 20.5), (14, 25)]
    if cracked:
        top = [(5, 12), (19, 8), (28, 12), (24, 13.4), (22.5, 12.6), (20, 14.4), (14, 16.5)]
        side = [(14, 16.5), (20, 14.4), (22.5, 12.6), (24, 13.4), (28, 12), (28, 20.5), (14, 25)]
    draw.polygon([(x * SS, y * SS) for x, y in front], fill=side_colour + (255,))
    draw.polygon([(x * SS, y * SS) for x, y in side], fill=pzart.tint(side_colour, 0.86))
    draw.polygon([(x * SS, y * SS) for x, y in top], fill=top_colour + (255,))
    return layer, draw, top


def firm_curd_icon():
    layer, _, top = slab(CURD, CURD_SIDE)
    weave = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    weave_draw = ImageDraw.Draw(weave)
    for step in range(-16, 18, 2):
        weave_draw.line(((16 + step - 8) * SS, 2 * SS, (16 + step + 8) * SS, 22 * SS), fill=WEAVE + (255,), width=SS // 2)
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).polygon([(x * SS, y * SS) for x, y in top], fill=255)
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(weave, (0, 0), mask)
    layer.alpha_composite(clipped)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), CHEESE_EDGE)


def brined_cheese_icon():
    """A whole round (user, session 89: the piece's icon a round, as in the barrel): the fresh cheese's squat round,
    whiter and firmer, the small slits of a white brined cheese on its top, a bead of brine at its foot."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, top, rx, ry, height = 16, 14, 12, 6.5, 7
    draw.rectangle(((cx - rx) * SS, top * SS, (cx + rx) * SS, (top + height) * SS), fill=BRINED_SIDE + (255,))
    ellipse(draw, cx, top + height, rx, ry, BRINED_SIDE)
    ellipse(draw, cx, top, rx, ry, BRINED)
    rng = random.Random(9)
    for _ in range(7):
        x, y = rng.uniform(cx - rx + 3, cx + rx - 4), rng.uniform(top - ry + 2, top + ry - 2)
        draw.line((x * SS, y * SS, (x + 1.4) * SS, (y - 0.3) * SS), fill=BRINED_SIDE + (255,), width=SS // 2 + 1)
    art = outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), BRINED_EDGE)
    art.putpixel((21, 28), BRINE + (255,))
    art.putpixel((22, 28), pzart.tint(BRINE, 0.85))
    return art


# --- The pressed hard cheese (mock WIP/TPCore/art/cheese_press_mock.png, user's go session 91) ---------------------
# Cheese (Pressing): the curd in its cloth, folds over the top, wet at the foot; the Green Cheese Wheel pale cream; the
# Cheese Wheel a cellar rind with the cloth's print; the cut wheel a wedge gone, the paste showing; Hard Cheese a wedge.
GREEN, GREEN_SIDE, GREEN_EDGE = (240, 232, 196), (214, 204, 164), (150, 140, 110)
RIND, RIND_SIDE, RIND_DARK = (214, 170, 92), (184, 138, 70), (120, 86, 40)
PASTE = (246, 222, 150)


def _wheel(draw, top, side, edge, cut=False, height=9, rx=13, ry=6.5, cx=16, cy=13):
    """A low drum seen from above at a slant; cut: a wedge gone from the front right, its faces the paste."""
    def box(y0):
        return [(cx - rx) * SS, (y0 - ry) * SS, (cx + rx) * SS, (y0 + ry) * SS]
    draw.ellipse(box(cy + height), fill=edge + (255,))
    draw.rectangle([(cx - rx) * SS, cy * SS, (cx + rx) * SS, (cy + height) * SS], fill=side + (255,))
    draw.ellipse(box(cy + height - 0.6), fill=side + (255,))
    draw.ellipse(box(cy), fill=top + (255,))
    if not cut:
        return
    a0, a1 = math.radians(10), math.radians(70)
    rim = [((cx + rx * math.cos(a)) * SS, (cy + ry * math.sin(a)) * SS) for a in [a0 + (a1 - a0) * t / 8 for t in range(9)]]
    centre = (cx * SS, cy * SS)
    bottom = [(x, y + height * SS) for x, y in rim][::-1]
    draw.polygon(rim + bottom, fill=(0, 0, 0, 0))
    draw.polygon([centre] + rim, fill=(0, 0, 0, 0))
    for end, shade in ((rim[0], 1.0), (rim[-1], 0.88)):
        draw.polygon([centre, end, (end[0], end[1] + height * SS), (centre[0], centre[1] + height * SS)],
                     fill=pzart.tint(PASTE, shade))


def _icon(paint, edge):
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    paint(ImageDraw.Draw(layer))
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), edge)


def pressing_icon():
    def paint(draw):
        _wheel(draw, CLOTH, CLOTH_SHADE, CLOTH_EDGE)
        for k in (-6, 0, 6):
            draw.line(((16 + k) * SS, 8 * SS, (16 + k * 0.4) * SS, 13 * SS), fill=CLOTH_SHADE + (255,), width=SS)
        draw.ellipse((8 * SS, 20 * SS, 24 * SS, 24 * SS), fill=WET + (200,))
    return _icon(paint, CLOTH_EDGE)


def green_wheel_icon():
    return _icon(lambda draw: _wheel(draw, GREEN, GREEN_SIDE, GREEN_EDGE), GREEN_EDGE)


def cheese_wheel_icon():
    def paint(draw):
        _wheel(draw, RIND, RIND_SIDE, RIND_DARK)
        draw.ellipse((9 * SS, 9 * SS, 23 * SS, 17 * SS), outline=RIND_SIDE + (255,), width=SS)
    return _icon(paint, RIND_DARK)


def cut_wheel_icon():
    return _icon(lambda draw: _wheel(draw, RIND, RIND_SIDE, RIND_DARK, cut=True), RIND_DARK)


def hard_cheese_icon():
    def paint(draw):
        draw.polygon([(x * SS, y * SS) for x, y in ((6, 14), (24, 15), (24, 23), (6, 22))], fill=pzart.tint(PASTE, 0.88))
        draw.polygon([(x * SS, y * SS) for x, y in ((24, 15), (26, 9), (26, 17), (24, 23))], fill=RIND_SIDE + (255,))
        draw.polygon([(x * SS, y * SS) for x, y in ((6, 14), (26, 9), (24, 15))], fill=PASTE + (255,))
        for hx, hy in ((11, 18), (17, 20), (14, 16.5)):
            draw.ellipse(((hx - 0.8) * SS, (hy - 0.6) * SS, (hx + 0.8) * SS, (hy + 0.6) * SS), fill=(220, 190, 110, 255))
    return _icon(paint, RIND_DARK)


# The acid curd's (mock WIP/TPCore/art/acid_curd_mock.png, user's go 2026-12-16: Tvorog B, Paneer A): Tvorog, a
# rounded mound shaped by its bag, the cloth's folds pressed in; Tvorog (Dry), a low heap of drier, yellower crumbs;
# Paneer, a pressed block with the weave on its top.
TVOROG = (250, 247, 236)
TVOROG_SHADE = (226, 220, 200)
TVOROG_EDGE = (126, 118, 98)
TVOROG_DRY = (240, 228, 190)
TVOROG_DRY_SHADE = (212, 196, 152)
PANEER = (248, 246, 238)
PANEER_SIDE = (224, 220, 204)
PANEER_EDGE = (120, 116, 100)
FOLD = (230, 226, 210)


def _crumbs(layer, colours, count, box, size, seed):
    """Lumps of curd over what the layer holds: small blobs clipped to it."""
    grain = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(grain)
    rng = random.Random(seed)
    x0, y0, x1, y1 = box
    for _ in range(count):
        x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
        r = rng.uniform(size * 0.7, size * 1.3)
        draw.ellipse(((x - r) * SS, (y - r * 0.8) * SS, (x + r) * SS, (y + r * 0.8) * SS), fill=rng.choice(colours) + (255,))
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(grain, (0, 0), layer.split()[3])
    layer.alpha_composite(clipped)


def tvorog_icon():
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.polygon([(x * SS, y * SS) for x, y in [(6, 24), (9, 12), (14, 7), (19, 7), (24, 12), (27, 24)]], fill=TVOROG_SHADE + (255,))
    draw.polygon([(x * SS, y * SS) for x, y in [(7, 23), (10, 12), (14, 8), (18, 8), (21, 12), (22, 23)]], fill=TVOROG + (255,))
    ellipse(draw, 16.5, 24, 10.5, 3, TVOROG_SHADE)
    for x0 in (11, 15, 19):
        draw.line((x0 * SS, 10 * SS, (x0 - 1) * SS, 22 * SS), fill=FOLD + (255,), width=SS // 2)
    _crumbs(layer, [TVOROG_SHADE, (255, 253, 246)], 25, (7, 8, 26, 24), 0.9, 3)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), TVOROG_EDGE)


def tvorog_dry_icon(rx=13, height=9):
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, foot = 16, 23
    ellipse(draw, cx + 0.6, foot, rx + 1, 4.5, TVOROG_DRY_SHADE)
    draw.chord(((cx - rx) * SS, (foot - height) * SS, (cx + rx) * SS, (foot + height) * SS), 180, 360, fill=TVOROG_DRY_SHADE + (255,))
    draw.chord(((cx - rx) * SS, (foot - height) * SS, (cx + rx - 2) * SS, (foot + height - 3) * SS), 180, 360, fill=TVOROG_DRY + (255,))
    ellipse(draw, cx - 0.5, foot - 0.3, rx - 0.3, 3.6, TVOROG_DRY)
    _crumbs(layer, [TVOROG_DRY_SHADE, (250, 240, 210)], 45, (cx - rx, foot - height, cx + rx, foot + 4), 1.3, 17)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), (130, 116, 82))


def paneer_icon():
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    top = [(5, 13), (17, 8), (28, 13), (16, 18)]
    for poly, colour in (([(5, 13), (16, 18), (16, 26), (5, 21)], PANEER_SIDE),
                         ([(16, 18), (28, 13), (28, 21), (16, 26)], (210, 205, 188)), (top, PANEER)):
        draw.polygon([(x * SS, y * SS) for x, y in poly], fill=colour + (255,))
    weave = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    weave_draw = ImageDraw.Draw(weave)
    for step in range(-12, 14, 2):
        weave_draw.line(((16 + step - 6) * SS, 8 * SS, (16 + step + 6) * SS, 18 * SS), fill=FOLD + (255,), width=SS // 2)
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).polygon([(x * SS, y * SS) for x, y in top], fill=255)
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(weave, (0, 0), mask)
    layer.alpha_composite(clipped)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), PANEER_EDGE)


ICONS = {"FreshCheeseDraining": draining_icon, "FreshCheese": cheese_icon, "Ricotta": ricotta_icon,
         "FirmCurd": firm_curd_icon, "BrinedCheese": brined_cheese_icon, "CheesePressing": pressing_icon,
         "GreenCheeseWheel": green_wheel_icon, "CheeseWheel": cheese_wheel_icon, "CheeseWheelCut": cut_wheel_icon,
         "HardCheese": hard_cheese_icon, "Tvorog": tvorog_icon, "TvorogDry": tvorog_dry_icon, "Paneer": paneer_icon}


def icon(name):
    return ICONS[name]()


# --- The Draining Board (mock WIP/TPCore/art/draining_board_mock.png, user's go session 86; repainted the same
# session to the malting floor's wood and a vanilla-looking metal bucket) ---------------------------------------------
# 1 Plank, 1 Long Stick (its legs), 1 Bucket. The plank (two boards' width, as the malting floor's staves) runs along x,
# its high end on longer legs at BOARD_X0, its low end over the bucket at BOARD_X1, a notched spout past it; the bucket
# stands at BUCKET_X. Bundles sit along it (bundle overlays, one tile a count), the whey in the bucket is its own
# overlay.
TILE_SS = 4
STAVE = (130, 84, 50)          # Vinegar's malting floor and Core's chamber wood
SEAM = (38, 22, 14)
STICK = (96, 70, 46)           # the long stick's legs, bark on
SHADOW = (0, 0, 0, 90)
# Dark galvanised steel, mottled (user, session 87, look A of art/draining_board_bucket_mock.png).
METAL, METAL_LIT, METAL_DARK = (104, 108, 110), (140, 144, 146), (62, 66, 68)
RIM, RIM_DARK = (150, 154, 156), (90, 94, 96)
HANDLE = (60, 62, 66)
BUCKET_INSIDE = (34, 36, 38)
WHEY_SURFACE = (206, 210, 150)
BUCKET_ROUGH = 0.6             # 0 smooth; up to 1: mottled, scuffed galvanised steel (paint_bucket)
WOOD_WEATHER = 0.15
BOARD_X0, BOARD_X1, BOARD_Z0, BOARD_Z1, BOARD_W, BOARD_T = -0.42, 0.2, 24, 15, 0.15, 4
BUCKET_X, BUCKET_R, BUCKET_FOOT_R, BUCKET_H = 0.40, 0.135, 0.095, 21
BUNDLES = 4
SEGMENTS = 24


def _p(x, y, z, face):
    if face:
        x, y = y, x
    px, py = pzart.project(x, y, z)
    return px * TILE_SS, py * TILE_SS


def _shade(colour, k):
    return pzart.tint(colour, k)


def _done(layer, seed, weather=True):
    tile = pzart.hard_edges(layer.resize((pzart.TILE_W, pzart.TILE_H), Image.LANCZOS))
    if not weather:
        return tile
    return pzart.weather(tile, random.Random(seed * 31 + 7), WOOD_WEATHER, True)


def _circle(r, z, face, cx=None):
    cx = BUCKET_X if cx is None else cx
    return [_p(cx + r * math.cos(a), r * math.sin(a), z, face) for a in (i * 2 * math.pi / SEGMENTS for i in range(SEGMENTS))]


def _ellipse_box(r, z, face):
    """The screen box of a level circle of radius r (tiles) at height z round the bucket's middle."""
    pts = _circle(r, z, face)
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def _roughen(body, rng, rough):
    """Galvanised steel's mottle over the body: blocks a few pixels across lighter or darker at random, then a few
    dull scuffs and dents, stronger with rough (0 to 1)."""
    px = body.load()
    w, h = body.size
    block = 3 * TILE_SS
    shades = {}
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            key = (x // block, y // block)
            if key not in shades:
                shades[key] = 1 + rough * rng.uniform(-0.16, 0.12)
            k = shades[key] * (1 + rough * rng.uniform(-0.05, 0.05))
            px[x, y] = (min(int(r * k), 255), min(int(g * k), 255), min(int(b * k), 255), a)
    over = Image.new("RGBA", body.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    for _ in range(int(10 * rough)):
        cx, cy = rng.uniform(0, w), rng.uniform(0, h)
        rx, ry = rng.uniform(1.5, 4) * TILE_SS, rng.uniform(1, 2.5) * TILE_SS
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(30, 32, 30, int(70 * rough)))
    body.alpha_composite(over)


def paint_bucket(face):
    """A metal bucket as vanilla's, on its own layer, its steel mottled (BUCKET_ROUGH): the body one shape, shaded across
    in a soft gradient with a fine brushed streak (lit left of middle, dark at the edges), tapering to its foot, a rolled
    rim, the dark inside, a wire bail hanging down across its front."""
    layer = pzart.new_layer(TILE_SS)
    foot, top = _ellipse_box(BUCKET_FOOT_R, 0, face), _ellipse_box(BUCKET_R, BUCKET_H, face)
    mask = Image.new("L", layer.size, 0)
    m = ImageDraw.Draw(mask)
    m.ellipse(foot, fill=255)
    m.polygon([(foot[0], (foot[1] + foot[3]) / 2), (top[0], (top[1] + top[3]) / 2),
               (top[2], (top[1] + top[3]) / 2), (foot[2], (foot[1] + foot[3]) / 2)], fill=255)
    m.ellipse(top, fill=255)
    left, right = top[0], top[2]
    body = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    b = ImageDraw.Draw(body)
    grain = random.Random(57 + face)
    streak = 1.0
    for x in range(int(left) - 2, int(right) + 3):
        t = (x - left) / max(right - left, 1)
        # Lit a little left of middle, rolling off to both edges; a fine brushed streak across, as vanilla's steel.
        if x % 2 == 0:
            streak = grain.uniform(0.96, 1.04)
        light = (0.66 + 0.42 * math.exp(-((t - 0.36) / 0.26) ** 2) - 0.16 * t) * streak
        b.line([(x, 0), (x, layer.height)], fill=_shade(METAL, light))
    if BUCKET_ROUGH > 0:
        _roughen(body, grain, BUCKET_ROUGH)
    layer.paste(body, (0, 0), mask)
    draw = ImageDraw.Draw(layer)
    rim_w = 1.4 * TILE_SS
    draw.ellipse(top, fill=RIM + (255,))
    draw.ellipse((top[0] + rim_w, top[1] + rim_w * 0.6, top[2] - rim_w, top[3] - rim_w * 0.6), fill=BUCKET_INSIDE + (255,))
    # The bail hangs down: from a lug at each side just under the rim, sagging across the front of the body.
    cy = (top[1] + top[3]) / 2
    lug_l, lug_r = (top[0] + 0.6 * TILE_SS, cy + 2.5 * TILE_SS), (top[2] - 0.6 * TILE_SS, cy + 2.5 * TILE_SS)
    sag = ((lug_l[0] + lug_r[0]) / 2, top[3] + 22 * TILE_SS)    # a quadratic sags halfway: about 9 px under the rim's front
    arc = []
    for i in range(25):
        t = i / 24
        arc.append(((1 - t) ** 2 * lug_l[0] + 2 * (1 - t) * t * sag[0] + t * t * lug_r[0],
                    (1 - t) ** 2 * lug_l[1] + 2 * (1 - t) * t * sag[1] + t * t * lug_r[1]))
    draw.line(arc, fill=HANDLE + (255,), width=int(TILE_SS * 1.5), joint="curve")
    for lug in (lug_l, lug_r):
        draw.ellipse([lug[0] - 1.2 * TILE_SS, lug[1] - 1.2 * TILE_SS, lug[0] + 1.2 * TILE_SS, lug[1] + 1.2 * TILE_SS],
                     fill=_shade(METAL_DARK, 1))
    return pzart.hard_edges(layer.resize((pzart.TILE_W, pzart.TILE_H), Image.LANCZOS))


def _plank_quad(x0, x1, y0, y1, face, z0=BOARD_Z0, z1=BOARD_Z1):
    def z(x):
        return z0 + (z1 - z0) * (x - BOARD_X0) / (BOARD_X1 - BOARD_X0)
    return [_p(x0, y0, z(x0), face), _p(x1, y0, z(x1), face), _p(x1, y1, z(x1), face), _p(x0, y1, z(x0), face)]


def paint_board(face):
    """The board and its empty bucket: the station's tile."""
    rng = random.Random(41 + face)
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    w, t = BOARD_W, BOARD_T
    # Its shadow on the ground, then the bucket behind the spout.
    draw.polygon([_p(BOARD_X0 - 0.03, -w - 0.03, 0, face), _p(BUCKET_X + 0.18, -w - 0.03, 0, face),
                  _p(BUCKET_X + 0.18, w + 0.05, 0, face), _p(BOARD_X0 - 0.03, w + 0.05, 0, face)], fill=SHADOW)
    # Legs: two posts of the long stick under each end, lit on one side.
    for x, z in ((BOARD_X0 + 0.06, BOARD_Z0 - t), (BOARD_X1 - 0.07, BOARD_Z1 - t)):
        for y in (-w + 0.035, w - 0.035):
            a, b = _p(x, y, 0, face), _p(x, y, z, face)
            draw.line([a, b], fill=_shade(STICK, 0.8), width=4 * TILE_SS)
            draw.line([(a[0] - TILE_SS, a[1]), (b[0] - TILE_SS, b[1])], fill=_shade(STICK, 1.05), width=TILE_SS)
    # The plank's thickness: its near long edge lit, its low end in shade.
    x0, x1 = BOARD_X0, BOARD_X1
    near = [_p(x0, w, BOARD_Z0, face), _p(x1, w, BOARD_Z1, face), _p(x1, w, BOARD_Z1 - t, face), _p(x0, w, BOARD_Z0 - t, face)]
    end = [_p(x1, -w, BOARD_Z1, face), _p(x1, w, BOARD_Z1, face), _p(x1, w, BOARD_Z1 - t, face), _p(x1, -w, BOARD_Z1 - t, face)]
    draw.polygon(near, fill=_shade(STAVE, 0.92 if not face else 0.72))
    draw.polygon(end, fill=_shade(STAVE, 0.72 if not face else 0.92))
    # The top: two boards, each a tone, grain along them, a dark seam between, two grooves in each to the spout.
    for y0, y1 in ((-w, 0.0), (0.0, w)):
        tone = rng.uniform(0.92, 1.08)
        draw.polygon(_plank_quad(x0, x1, y0, y1, face), fill=_shade(STAVE, tone))
        for _ in range(14):
            gy = rng.uniform(y0 + 0.01, y1 - 0.01)
            gx = rng.uniform(x0, x1 - 0.1)
            seg = _plank_quad(gx, min(gx + rng.uniform(0.08, 0.25), x1), gy, gy + 0.004, face)
            draw.line([seg[0], seg[1]], fill=_shade(STAVE, tone * rng.uniform(0.78, 0.9)), width=TILE_SS // 2)
        for gy in (y0 + (y1 - y0) * 0.33, y0 + (y1 - y0) * 0.66):
            g = _plank_quad(x0 + 0.03, x1, gy, gy + 0.008, face)
            draw.line([g[0], g[1]], fill=_shade(STAVE, 0.62), width=TILE_SS)
    seam = _plank_quad(x0, x1, -0.004, 0.004, face)
    draw.line([seam[0], seam[1]], fill=SEAM + (255,), width=TILE_SS)
    # The spout: a short trough past the low end, over the bucket.
    zs = BOARD_Z1 - 1
    draw.polygon([_p(x1, -0.035, BOARD_Z1, face), _p(x1 + 0.15, -0.03, zs, face), _p(x1 + 0.15, 0.03, zs, face),
                  _p(x1, 0.035, BOARD_Z1, face)], fill=_shade(STAVE, 0.8))
    draw.line([_p(x1, 0, BOARD_Z1, face), _p(x1 + 0.15, 0, zs, face)], fill=_shade(STAVE, 0.55), width=TILE_SS)
    layer = pzart.darken_down(layer, pzart.FOOT[1] - BOARD_Z0, pzart.FOOT[1] + 20, 0.85, TILE_SS)
    # The wood weathered, then the bucket over it, smooth, then the spout's lip again over the bucket's rim.
    tile = paint_bucket(face)
    tile.alpha_composite(_done(layer, 41 + face))
    return tile


def paint_whey(face):
    """Whey in the bucket and a thread of it running off the spout."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    draw.polygon(_circle(BUCKET_R * 0.8, BUCKET_H - 2, face), fill=WHEY_SURFACE + (255,))
    draw.line([_p(BOARD_X1 + 0.15, 0, BOARD_Z1 - 1, face), _p(BOARD_X1 + 0.17, 0, BUCKET_H - 2, face)],
              fill=WHEY_SURFACE + (255,), width=TILE_SS)
    return _done(layer, 0, weather=False)


def paint_bundles(count, face):
    """count bundles along the plank, wet under them."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    for index in range(count):
        x = BOARD_X0 + 0.1 + index * 0.14
        z = BOARD_Z0 + (BOARD_Z1 - BOARD_Z0) * (x - BOARD_X0) / (BOARD_X1 - BOARD_X0)
        cx, cy = _p(x, 0, z + 6, face)
        r = 6.5 * TILE_SS
        draw.ellipse([cx - r, cy - r * 0.85, cx + r, cy + r * 0.95], fill=CLOTH_SHADE + (255,))
        draw.ellipse([cx - r * 0.85, cy - r * 0.85, cx + r * 0.7, cy + r * 0.6], fill=CLOTH + (255,))
        draw.ellipse([cx - r * 0.9, cy + r * 0.2, cx + r * 0.9, cy + r * 0.95], fill=WET + (255,))
        draw.polygon([(cx - 1.5 * TILE_SS, cy - r * 0.8), (cx - 3 * TILE_SS, cy - r * 1.5), (cx + 2 * TILE_SS, cy - r * 1.4),
                      (cx + 1.5 * TILE_SS, cy - r * 0.8)], fill=CLOTH_SHADE + (255,))
    return _done(layer, 0, weather=False)


# --- The brined cheese in TP Core's Brine Barrel (mock WIP/TPCore/art/brined_cheese_rounds_mock.png, look B, user's go
# session 89): two big rounds, one laid half over the other and tilted a little; while packing at the rim, under its
# brine a pale surface over them, their tops showing. Drawn to Core's barrel (tools/brine_barrel_tiles.py), the E facing
# mirrored. ------------------------------------------------------------------------------------------------------------
BARREL_BRINE = (226, 222, 196, 110)
ROUND_SIDE, ROUND_EDGE = (214, 208, 188), (150, 142, 120)


def _round(draw, cx, cy, r, h, squash, tilt=0.0):
    """A cheese round seen from the barrel's angle: its side band, then its lit top, a faint rind ring."""
    def ell(x, y, rx, ry, fill):
        draw.ellipse(((x - rx) * TILE_SS, (y - ry) * TILE_SS, (x + rx) * TILE_SS, (y + ry) * TILE_SS), fill=fill)
    ry = r * squash * (1 + tilt)
    draw.rectangle(((cx - r) * TILE_SS, cy * TILE_SS, (cx + r) * TILE_SS, (cy + h) * TILE_SS), fill=ROUND_SIDE)
    ell(cx, cy + h, r, ry, pzart.tint(ROUND_SIDE, 0.85))
    ell(cx, cy, r, ry, ROUND_EDGE)
    ell(cx, cy - 0.3, r - 0.6, ry - 0.4, CHEESE)
    ell(cx - r * 0.2, cy - ry * 0.25, r * 0.45, ry * 0.35, pzart.tint(CHEESE, 1.03))


def paint_barrel_cheese(face, brine):
    """The two rounds in the barrel (brine False: packing) or under its brine (True), facing face (0 S, 1 E)."""
    import brine_barrel_tiles as barrel
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    y, inner, squash = barrel.TOP + 1.5, barrel.INNER, barrel.SQUASH

    def box(cx, cy, rx, ry):
        return ((cx - rx) * TILE_SS, (cy - ry) * TILE_SS, (cx + rx) * TILE_SS, (cy + ry) * TILE_SS)

    # The barrel's dark inside at the rim, the rounds sitting in it.
    draw.ellipse(box(barrel.FOOT_X, y, inner, inner * squash), fill=(70, 52, 36))
    sink = 1.6 if brine else 0
    _round(draw, barrel.FOOT_X - 6, y + sink, 11.5, 4, squash)
    _round(draw, barrel.FOOT_X + 6, y - 1 + sink, 10.5, 4, squash, tilt=0.15)
    if brine:
        sheen = pzart.new_layer(TILE_SS)
        ImageDraw.Draw(sheen).ellipse(box(barrel.FOOT_X, y + 0.8, inner, inner * squash), fill=BARREL_BRINE)
        layer.alpha_composite(sheen)
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).ellipse(((barrel.FOOT_X - inner) * TILE_SS, (y - inner * squash - 6) * TILE_SS,
                                  (barrel.FOOT_X + inner) * TILE_SS, (y + inner * squash) * TILE_SS), fill=255)
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(layer, (0, 0), mask)
    tile = pzart.weather(pzart.shrink(clipped), random.Random(32 + face), barrel.OVERLAY_WEATHER)
    return tile.transpose(Image.FLIP_LEFT_RIGHT) if face else tile


# --- The Cheese Press (mock WIP/TPCore/art/cheese_press_mock.png, user's go session 91; its bucket
# art/cheese_press_whey_mock.png, go the same session) ---------------------------------------------------------------
# A low bench of three planks on four legs with two wooden hoops on it, its whey running off a spout into the Draining
# Board's bucket (paint_bucket, at BUCKET_X). The station's tile is the bench, the empty hoops and the bucket; one
# overlay a count of wheels (0 to PRESS_MOST) puts the cloth, the follower board and a Stone Block on each full hoop,
# and the stones not in use on the floor in front; the whey in the bucket is its own overlay.
PRESS_MOST = 2
PRESS_X0, PRESS_X1, PRESS_W, PRESS_Z = -0.46, 0.22, 0.2, 14
HOOP_XS, HOOP_R, HOOP_H = (-0.31, 0.04), 0.13, 9
PRESS_WOOD, PRESS_WOOD_DARK, PRESS_WOOD_EDGE = (176, 134, 88), (128, 94, 60), (84, 60, 38)
HOOP, HOOP_INSIDE, HOOP_FLOOR = (150, 108, 66), (52, 38, 26), (70, 52, 34)
STONE, STONE_SIDE, STONE_DARK = (168, 166, 158), (130, 128, 122), (100, 98, 94)
PRESS_SPOUT_X = PRESS_X1 + 0.12


def _poly(draw, points, colour):
    draw.polygon(points, fill=tuple(colour[:3]) + (255,))


def _box(draw, x0, x1, y0, y1, z0, z1, top, side, front, face):
    _poly(draw, [_p(x0, y1, z0, face), _p(x1, y1, z0, face), _p(x1, y1, z1, face), _p(x0, y1, z1, face)], front)
    _poly(draw, [_p(x1, y0, z0, face), _p(x1, y1, z0, face), _p(x1, y1, z1, face), _p(x1, y0, z1, face)], side)
    _poly(draw, [_p(x0, y0, z1, face), _p(x1, y0, z1, face), _p(x1, y1, z1, face), _p(x0, y1, z1, face)], top)


def _drum(draw, cx, r, z0, z1, top, side, face, steps=32):
    ring = [(math.cos(2 * math.pi * i / steps), math.sin(2 * math.pi * i / steps)) for i in range(steps)]
    low = [_p(cx + r * c, r * s, z0, face) for c, s in ring]
    high = [_p(cx + r * c, r * s, z1, face) for c, s in ring]
    for i in range(steps):
        j = (i + 1) % steps
        _poly(draw, [low[i], low[j], high[j], high[i]], side)
    _poly(draw, high, top)


def paint_press(face):
    """The bench, its two empty hoops and the bucket under its spout: the station's tile."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    for x in (PRESS_X0 + 0.05, PRESS_X1 - 0.05):
        for y in (-PRESS_W + 0.04, PRESS_W - 0.04):
            draw.line([_p(x, y, 0, face), _p(x, y, PRESS_Z, face)], fill=PRESS_WOOD_EDGE + (255,), width=3 * TILE_SS)
    _box(draw, PRESS_X0, PRESS_X1, -PRESS_W, PRESS_W, PRESS_Z - 3, PRESS_Z, PRESS_WOOD, PRESS_WOOD_DARK,
         pzart.tint(PRESS_WOOD_DARK, 0.9), face)
    for y in (-0.07, 0.07):
        draw.line([_p(PRESS_X0, y, PRESS_Z, face), _p(PRESS_X1, y, PRESS_Z, face)], fill=PRESS_WOOD_EDGE + (255,), width=TILE_SS)
    draw.line([_p(PRESS_X1 - 0.02, 0, PRESS_Z, face), _p(PRESS_SPOUT_X, 0, PRESS_Z - 1, face)],
              fill=PRESS_WOOD_EDGE + (255,), width=2 * TILE_SS)
    for hx in HOOP_XS:
        _drum(draw, hx, HOOP_R, PRESS_Z, PRESS_Z + HOOP_H, HOOP_INSIDE, HOOP, face)
        _drum(draw, hx, HOOP_R - 0.02, PRESS_Z + 1, PRESS_Z + 2, HOOP_FLOOR, pzart.tint(HOOP, 0.7), face)
    tile = paint_bucket(face)
    tile.alpha_composite(_done(layer, 61 + face))
    return tile


def paint_press_wheels(count, face):
    """count wheels pressing (from the back hoop): cloth at the rim, the follower, a Stone Block; the stones not in
    use on the floor in front of the bench."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    for hx in HOOP_XS[:count]:
        z = PRESS_Z + HOOP_H
        _drum(draw, hx, HOOP_R - 0.005, z, z + 1, CLOTH, CLOTH_SHADE, face)
        _drum(draw, hx, HOOP_R - 0.02, z + 1, z + 3, PRESS_WOOD, PRESS_WOOD_DARK, face)
        _box(draw, hx - 0.07, hx + 0.07, -0.06, 0.06, z + 3, z + 12, STONE, STONE_SIDE, STONE_DARK, face)
    for k in range(PRESS_MOST - count):
        sx, sy = -0.3 + k * 0.18, 0.34
        _box(draw, sx - 0.06, sx + 0.06, sy - 0.06, sy + 0.06, 0, 9, STONE, STONE_SIDE, STONE_DARK, face)
    return _done(layer, 71 + count * 2 + face, weather=False)


def paint_press_whey(face):
    """Whey in the press's bucket and a thread of it running off the spout."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    draw.polygon(_circle(BUCKET_R * 0.8, BUCKET_H - 2, face), fill=WHEY_SURFACE + (255,))
    draw.line([_p(PRESS_SPOUT_X, 0, PRESS_Z - 1, face), _p(PRESS_SPOUT_X + 0.02, 0, BUCKET_H - 2, face)],
              fill=WHEY_SURFACE + (255,), width=TILE_SS)
    return _done(layer, 0, weather=False)
