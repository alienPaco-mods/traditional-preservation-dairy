"""Eggs in TP Core's Brine Barrel (mock WIP/TPCore/art/egg_barrel_mock.png; user, session 98: looks good): eggs lying
in the barrel's mouth, back to front, under a pale surface of their liquid, their tops showing through. Three looks,
each S and E: under limewater, under flat limewater (grey), and under brine (the salted eggs); and the limewater alone
(paint_limewater). Layered over Core's
barrel; the shape is Core's tools/brine_barrel_tiles.py. And the Salted Egg's icon (salted_icon, the mock's C).

Usage: imported by build_tileset.py.
"""
import random

from PIL import Image, ImageDraw

import pzart
import brine_barrel_tiles as barrel

EGG = (232, 220, 196)
EGG_EDGE = (176, 160, 132)
LOOKS = {"limewater": ((220, 230, 226), 120, 5), "flat": ((158, 158, 148), 150, 5), "brine": ((143, 188, 139), 110, 8)}
COUNT = 26


def paint_limewater(face):
    """The barrel holding limewater only: its pale surface at the rim."""
    layer = pzart.new_layer(barrel.SS)
    ImageDraw.Draw(layer).ellipse(barrel.box(barrel.FOOT_X, barrel.TOP + 3, barrel.INNER, barrel.INNER * barrel.SQUASH),
                                  fill=LOOKS["limewater"][0] + (255,))
    tile = pzart.shrink(layer)
    return tile.transpose(Image.FLIP_LEFT_RIGHT) if face else tile


def paint_eggs(look, face):
    liquid, alpha, seed = LOOKS[look]
    ss, inner, squash, foot_x = barrel.SS, barrel.INNER, barrel.SQUASH, barrel.FOOT_X
    rng = random.Random(seed)
    layer = pzart.new_layer(ss)
    draw = ImageDraw.Draw(layer)
    y = barrel.TOP + 2.5
    draw.ellipse(barrel.box(foot_x, y, inner, inner * squash), fill=pzart.tint(liquid, 0.55))
    spots = []
    for _ in range(COUNT * 4):
        px, py = rng.uniform(-inner + 4, inner - 4), rng.uniform(-inner + 4, inner - 4)
        if (px / (inner - 3)) ** 2 + (py / (inner - 3)) ** 2 < 1 and all(abs(px - a) > 4.2 or abs(py - b) > 3.0 for a, b in spots):
            spots.append((px, py))
        if len(spots) >= COUNT:
            break
    spots.sort(key=lambda p: p[1])
    for px, py in spots:
        cx, cy = foot_x + px, y + py * squash
        rx, ry = (2.3, 1.3) if rng.choice((0, 1)) else (1.7, 1.2)
        draw.ellipse(barrel.box(cx, cy + 0.4, rx, ry), fill=EGG_EDGE)
        draw.ellipse(barrel.box(cx, cy, rx, ry), fill=pzart.tint(EGG, rng.uniform(0.9, 1.04)))
    sheen = pzart.new_layer(ss)
    ImageDraw.Draw(sheen).ellipse(barrel.box(foot_x, y - 0.4, inner, inner * squash), fill=liquid + (alpha,))
    layer.alpha_composite(sheen)
    tile = pzart.weather(pzart.shrink(layer), random.Random(seed + 1), barrel.OVERLAY_WEATHER)
    return tile.transpose(Image.FLIP_LEFT_RIGHT) if face else tile


def salted_icon(egg):
    """The Salted Egg (mock C; user, session 98): vanilla's egg icon (egg, Item_Egg) gone a deeper grey-green in the
    brine, darker at its lower end, a light rim of dried salt on top."""
    art = egg.convert("RGBA").resize((32, 32), Image.LANCZOS)
    px = art.load()
    top, bottom = art.getbbox()[1], art.getbbox()[3]
    for yy in range(32):
        for xx in range(32):
            r, g, b, a = px[xx, yy]
            if a:
                light = (r + g + b) / 3 / 255
                shade = 0.95 - 0.25 * (yy - top) / max(bottom - top, 1)
                px[xx, yy] = (int(150 * light * shade), int(168 * light * shade), int(146 * light * shade), a)
    rng = random.Random(4)
    draw = ImageDraw.Draw(art)
    for _ in range(14):
        x, y = rng.randint(10, 22), rng.randint(top + 1, top + 9)
        if px[x, y][3]:
            draw.point((x, y), fill=(236, 238, 230, 255))
    return art
