"""The fresh cheese's art, for build_tileset.py: Fresh Cheese (Draining), the curd tied up in its cloth with whey
darkening the cloth's foot and a drop falling, and Fresh Cheese, a soft white round with the cloth's weave pressed into
its top (mock WIP/TPCore/art/fresh_cheese_mock.png, session 86).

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


ICONS = {"FreshCheeseDraining": draining_icon, "FreshCheese": cheese_icon}


def icon(name):
    return ICONS[name]()


# --- The Draining Board (mock WIP/TPCore/art/draining_board_mock.png, user's go session 86) ----------------------
# 1 Plank, 1 Long Stick (its legs), 1 Bucket. The plank runs along x, its high end on longer legs at BOARD_X0, its low
# end over the bucket's rim at BOARD_X1, a notched spout past it; the bucket stands at BUCKET_X. Bundles sit along it
# (bundle overlays, one tile a count), the whey in the bucket is its own overlay.
TILE_SS = 4
WOOD, WOOD_DARK, WOOD_EDGE = (176, 134, 88), (128, 94, 60), (84, 60, 38)
STICK = (120, 92, 60)
GROOVE = (110, 80, 52)
BUCKET, BUCKET_DARK, RIM = (150, 156, 160), (104, 110, 116), (196, 200, 204)
BUCKET_INSIDE = (60, 64, 66)
WHEY_SURFACE = (206, 210, 150)
BOARD_X0, BOARD_X1, BOARD_Z0, BOARD_Z1, BOARD_W = -0.4, 0.22, 22, 14, 0.13
BUCKET_X, BUCKET_R, BUCKET_H = 0.38, 0.12, 22
BUNDLES = 4
OCTAGON = ((1, 0), (0.7, 0.7), (0, 1), (-0.7, 0.7), (-1, 0), (-0.7, -0.7), (0, -1), (0.7, -0.7))


def _p(x, y, z, face):
    if face:
        x, y = y, x
    px, py = pzart.project(x, y, z)
    return px * TILE_SS, py * TILE_SS


def _poly(draw, points, colour):
    draw.polygon(points, fill=colour + (255,))


def _ring(r, z, face):
    return [_p(BUCKET_X + r * c, r * s, z, face) for c, s in OCTAGON]


def _done(layer):
    return pzart.hard_edges(layer.resize((pzart.TILE_W, pzart.TILE_H), Image.LANCZOS))


def paint_board(face):
    """The board and its empty bucket: the station's tile."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    w = BOARD_W
    for x, z in ((BOARD_X0 + 0.05, BOARD_Z0), (BOARD_X1 - 0.06, BOARD_Z1)):
        for y in (-w + 0.03, w - 0.03):
            draw.line([_p(x, y, 0, face), _p(x, y, z, face)], fill=STICK + (255,), width=3 * TILE_SS)
    top, foot = _ring(BUCKET_R, BUCKET_H, face), _ring(BUCKET_R * 0.85, 0, face)
    _poly(draw, [foot[1], foot[2], foot[3], top[3], top[2], top[1]], BUCKET)
    _poly(draw, [foot[3], foot[4], top[4], top[3]], BUCKET_DARK)
    _poly(draw, [foot[0], foot[1], top[1], top[0]], BUCKET_DARK)
    _poly(draw, top, RIM)
    _poly(draw, _ring(BUCKET_R * 0.8, BUCKET_H - 1, face), BUCKET_INSIDE)
    x0, x1, z0, z1 = BOARD_X0, BOARD_X1, BOARD_Z0, BOARD_Z1
    tl, tr, br, bl = _p(x0, -w, z0, face), _p(x1, -w, z1, face), _p(x1, w, z1, face), _p(x0, w, z0, face)
    _poly(draw, [bl, br, _p(x1, w, z1 - 3, face), _p(x0, w, z0 - 3, face)], WOOD_DARK)
    _poly(draw, [br, tr, _p(x1, -w, z1 - 3, face), _p(x1, w, z1 - 3, face)], WOOD_DARK)
    _poly(draw, [tl, tr, br, bl], WOOD)
    for y in (-0.06, 0.0, 0.06):
        draw.line([_p(x0 + 0.03, y, z0, face), _p(x1, 0, z1, face)], fill=GROOVE + (255,), width=TILE_SS)
    _poly(draw, [_p(x1, -0.03, z1, face), _p(x1 + 0.12, -0.02, z1 - 1, face), _p(x1 + 0.12, 0.02, z1 - 1, face),
                 _p(x1, 0.03, z1, face)], WOOD_DARK)
    return _done(layer)


def paint_whey(face):
    """Whey in the bucket and a thread of it running off the spout."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    _poly(draw, _ring(BUCKET_R * 0.8, BUCKET_H - 1, face), WHEY_SURFACE)
    draw.line([_p(BOARD_X1 + 0.12, 0, BOARD_Z1 - 1, face), _p(BOARD_X1 + 0.13, 0, BUCKET_H, face)],
              fill=WHEY_SURFACE + (255,), width=TILE_SS)
    return _done(layer)


def paint_bundles(count, face):
    """count bundles along the plank, wet under them."""
    layer = pzart.new_layer(TILE_SS)
    draw = ImageDraw.Draw(layer)
    for index in range(count):
        x = BOARD_X0 + 0.1 + index * 0.15
        z = BOARD_Z0 + (BOARD_Z1 - BOARD_Z0) * (x - BOARD_X0) / (BOARD_X1 - BOARD_X0)
        cx, cy = _p(x, 0, z + 6, face)
        r = 6.5 * TILE_SS
        draw.ellipse([cx - r, cy - r * 0.85, cx + r, cy + r * 0.95], fill=CLOTH_SHADE + (255,))
        draw.ellipse([cx - r * 0.85, cy - r * 0.85, cx + r * 0.7, cy + r * 0.6], fill=CLOTH + (255,))
        draw.ellipse([cx - r * 0.9, cy + r * 0.2, cx + r * 0.9, cy + r * 0.95], fill=WET + (255,))
        draw.polygon([(cx - 1.5 * TILE_SS, cy - r * 0.8), (cx - 3 * TILE_SS, cy - r * 1.5), (cx + 2 * TILE_SS, cy - r * 1.4),
                      (cx + 1.5 * TILE_SS, cy - r * 0.8)], fill=CLOTH_SHADE + (255,))
    return _done(layer)
