"""The calf and lamb stomach's art (the abomasum, for rennet), for build_tileset.py: the item icons (raw, salted and
dried, calf and lamb), the Salting Tub's overlay of stomachs lying in the salt (TP Core's tub and bed of salt, its
tools/salting_tub_tiles.py), and the stomachs hanging on TP Core's Drying Frame (its tools/rack_tiles.py) at each
stage, as the approved mocks drew them (WIP/TPCore/art/stomach_mock.png, 2026-11-28; stomach_drying_mock.png,
2026-11-29).

Usage: imported by build_tileset.py.
"""
import math
import random

from PIL import Image, ImageDraw

import pzart
import rack_tiles as rack
import salting_tub_tiles as tub

ICON, SS = 32, 8

RAW = (214, 168, 160)        # a fresh abomasum: pale pink-grey
RAW_FOLD = (176, 122, 118)   # the lining's folds showing through
TUB_RAW = (200, 140, 134)    # in the salt: a shade deeper, to read against the white
RAW_EDGE = (120, 78, 74)
SALTED = (206, 190, 166)     # salted: paler, duller, a little yellow
SALTED_FOLD = (170, 150, 124)
SALTED_EDGE = (112, 94, 72)
SALT = (238, 236, 228)
SALT_SHADE = (196, 192, 180)

# Item icons: name -> (colours, length, width, flat, salted, seed). The lamb's is the calf's shape, smaller.
ICONS = {
    "CalfStomach": ((RAW, RAW_FOLD, RAW_EDGE), 20, 15, 1.0, False, 2),
    "LambStomach": ((RAW, RAW_FOLD, RAW_EDGE), 16, 11, 1.0, False, 3),
    "SaltedCalfStomach": ((SALTED, SALTED_FOLD, SALTED_EDGE), 19.5, 13.5, 0.85, True, 4),
    "SaltedLambStomach": ((SALTED, SALTED_FOLD, SALTED_EDGE), 15.5, 10, 0.85, True, 5),
}
# Stomachs lying in the tub's salt: x and y from the salt's middle, length, turn (radians).
IN_TUB = ((-10, -3, 16, 0.35), (9, -4, 15, -0.5), (0, 4, 17, 0.1))


def spine(cx, cy, length, curve, t, tilt=0.0):
    """A point on the stomach's spine, t 0 at the fundus to 1 at the pylorus: an arc bowed downward, turned by tilt
    (radians, the pylorus end raised) about the middle."""
    u = -length / 2 + length * t
    v = curve * length * ((t - 0.45) ** 2 - 0.1)
    c, s = math.cos(tilt), math.sin(tilt)
    return cx + u * c + v * s, cy - u * s + v * c


def radius(width, t):
    """Round and full at the fundus, tapering to the narrow pyloric end, which flares a little at its cut."""
    taper = max(0.2, (1 - t) ** 0.75 * math.cos(t * 0.6))
    flare = 0.08 * max(t - 0.9, 0) / 0.1
    return width / 2 * (taper + flare)


def paint_stomach(draw, cx, cy, length, width, colours, flat=1.0, curve=-0.9, scale=1.0, tilt=0.0):
    """The abomasum as round sections along a curved spine, its edge a shade darker, lit from the upper left, the
    lining's folds running along it. flat squashes it (salted)."""
    body, fold, edge = colours
    s = scale
    steps = 60
    for grow, colour in ((0.9, edge), (0.0, body)):
        for i in range(steps + 1):
            t = i / steps
            x, y = spine(cx, cy, length, curve, t, tilt)
            r = radius(width, t) + grow
            draw.ellipse(((x - r) * s, (y - r * flat) * s, (x + r) * s, (y + r * flat) * s), fill=colour[:3] + (255,))
    for i in range(steps + 1):
        t = i / steps * 0.8
        x, y = spine(cx, cy, length, curve, t, tilt)
        r = radius(width, t) * 0.5
        draw.ellipse(((x - r - r * 0.3) * s, (y - r * flat - r * 0.6) * s, (x + r - r * 0.3) * s, (y + r * flat - r * 0.6) * s),
                     fill=pzart.tint(body, 1.07))
    for k in (-0.5, -0.1, 0.3):
        line = []
        for i in range(14):
            t = 0.06 + 0.7 * i / 13
            x, y = spine(cx, cy, length, curve, t, tilt)
            wave = math.sin(t * 16 + k * 7) * 0.5
            line.append((x * s, (y + (k * radius(width, t) * 1.4 + wave) * flat) * s))
        draw.line(line, fill=fold[:3] + (255,), width=max(1, round(0.8 * s)))


def outlined(art, edge):
    """Vanilla's icons carry a dark one-pixel outline: every clear pixel touching the art takes it."""
    result = art.copy()

    def solid(x, y):
        return 0 <= x < art.width and 0 <= y < art.height and art.getpixel((x, y))[3] > 100

    dark = pzart.tint(edge, 0.55)
    for x in range(art.width):
        for y in range(art.height):
            if not solid(x, y) and any(solid(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                result.putpixel((x, y), dark)
    return result


def icon(name):
    """An item icon (ICONS): the stomach lying on the diagonal, the salted one crusted with salt."""
    colours, length, width, flat, salted, seed = ICONS[name]
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    paint_stomach(draw, 17, 15, length, width, colours, flat=flat, scale=SS, tilt=0.45)
    if salted:
        mask = layer.split()[3]
        crust = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        crust_draw = ImageDraw.Draw(crust)
        for _ in range(int(length * width * 0.9)):
            x, y = rng.uniform(0, ICON) * SS, rng.uniform(0, ICON) * SS
            r = rng.uniform(0.35, 0.8) * SS
            crust_draw.ellipse((x - r, y - r, x + r, y + r), fill=rng.choice([SALT, SALT, SALT_SHADE]) + (255,))
        clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        clipped.paste(crust, (0, 0), mask)
        layer.alpha_composite(clipped)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), colours[2])


def tub_overlay(face_index):
    """The overlay over TP Core's tub packed with stomachs (Dairy's look for its stomach batch): its bed of salt with
    three calf stomachs lying in it."""
    def contents(draw, rng, cy):
        layer = draw._image
        for x, y, length, angle in IN_TUB:
            sub = Image.new("RGBA", (40 * tub.SS, 30 * tub.SS), (0, 0, 0, 0))
            paint_stomach(ImageDraw.Draw(sub), 20, 15, length, length * 0.7, (TUB_RAW, RAW_FOLD, RAW_EDGE), flat=0.6,
                          scale=tub.SS)
            sub = sub.rotate(math.degrees(angle), resample=Image.BICUBIC)
            layer.alpha_composite(sub, (round((pzart.FOOT[0] + x - 20) * tub.SS), round((cy + y - 15) * tub.SS)))
    return tub.weather(tub.shrink(tub.salt_layer(70 + face_index, contents)), 80 + face_index, tub.SALT_WEATHER)


# --- Drying on the frame (stomach_drying_mock.py) -----------------------------------------------------------------
# The stages a hanging stomach shows: (body, fold, edge), how much it has shrunk, salt crust left. Salted, drying,
# dried; then rotten (a dark, mouldy drying stomach).
STAGES = [
    ((SALTED, SALTED_FOLD, SALTED_EDGE), 1.0, 0.9),
    (((190, 160, 112), (150, 120, 80), (100, 76, 50)), 0.88, 0.35),
    (((168, 128, 80), (128, 94, 58), (84, 60, 38)), 0.76, 0.0),
]
ROTTEN = ((96, 92, 64), (70, 66, 44), (46, 42, 28))
MOULD = (150, 160, 120)
LOOKS = len(STAGES) + 1          # the three stages and rotten, a look each
ANIMALS = ["calf", "lamb"]       # a spot's group: each its own size
DRIED_ICONS = {"DriedCalfStomach": (19, 12.5), "DriedLambStomach": (15, 9)}


def stage_stomach(stage, length, width, tilt, scale, seed):
    """A stomach at a stage, drawn at scale (supersampled) and brought down with hard edges and its outline."""
    colours, shrink, salt = STAGES[stage]
    size = 32
    layer = Image.new("RGBA", (size * scale, size * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    paint_stomach(draw, size / 2, size / 2, length * shrink, width * shrink, colours, flat=0.85 - 0.15 * stage,
                  scale=scale, tilt=tilt)
    if salt:
        rng = random.Random(seed)
        mask = layer.split()[3]
        crust = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        crust_draw = ImageDraw.Draw(crust)
        for _ in range(int(length * width * salt)):
            x, y = rng.uniform(0, size) * scale, rng.uniform(0, size) * scale
            r = rng.uniform(0.35, 0.8) * scale
            crust_draw.ellipse((x - r, y - r, x + r, y + r), fill=rng.choice([SALT, SALT, SALT_SHADE]) + (255,))
        clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        clipped.paste(crust, (0, 0), mask)
        layer.alpha_composite(clipped)
    small = pzart.hard_edges(layer.resize((size, size), Image.LANCZOS))
    small = outlined(small, colours[2])
    return small.crop(small.getbbox())


def hanging(stage, slot, calf=True):
    """A stomach hanging pylorus up (tilt about a quarter turn), turned a little each spot."""
    length, width = (17, 12) if calf else (13, 9)
    tilt = 1.35 + random.Random(slot).uniform(-0.15, 0.15)
    return stage_stomach(stage, length, width, tilt, 8, slot * 7 + stage)


def rotten_hanging(slot, calf=True):
    """A stomach that rotted on the frame: the drying one's shape, dark, with mould on it."""
    piece = hanging(1, slot, calf)
    shades = sorted({piece.getpixel((x, y))[:3] for x in range(piece.width) for y in range(piece.height)
                     if piece.getpixel((x, y))[3] > 200}, key=sum)
    rng = random.Random(f"rot{slot}{calf}")
    result = piece.copy()
    for x in range(piece.width):
        for y in range(piece.height):
            pixel = piece.getpixel((x, y))
            if pixel[3] > 200:
                rank = shades.index(pixel[:3]) / max(len(shades) - 1, 1)
                result.putpixel((x, y), ROTTEN[0 if rank > 0.6 else 1 if rank > 0.25 else 2] + (255,))
    solid = [(x, y) for x in range(result.width) for y in range(result.height) if result.getpixel((x, y))[3] > 200]
    for x, y in rng.sample(solid, max(2, len(solid) // 25)):
        result.putpixel((x, y), MOULD + (255,))
    return result


def spot_point(face, slot):
    """Where the twine of a frame's spot (0 to 7) hangs from: TP Core's frame geometry."""
    rail_z, t = rack.SLOTS[slot]
    along = -rack.FRAME_HALF_LENGTH + 2 * rack.FRAME_HALF_LENGTH * t
    return rack.rail_point(face, along, 0.0, rail_z)


def spot_overlay(face_index, slot, look, animal):
    """The overlay of one frame spot: the twine down from the rail and the stomach tied by its top, at a look (a
    stage, or LOOKS - 1 for rotten), a calf's or a lamb's. Drawn as the mock hangs it, so a frame with its spots over
    it reads as the mock's."""
    face = rack.FACES[face_index]
    calf = animal == "calf"
    piece = rotten_hanging(slot, calf) if look == LOOKS - 1 else hanging(look, slot, calf)
    x, y = spot_point(face, slot)
    tile = Image.new("RGBA", (pzart.TILE_W, pzart.TILE_H), (0, 0, 0, 0))
    layer = rack.new_layer()
    ImageDraw.Draw(layer).line(rack.scaled([(x, y), (x, y + rack.TWINE_DROP)]), fill=rack.TWINE + (255,),
                               width=rack.SS // 2 + 1)
    tile.alpha_composite(pzart.shrink(layer))
    tile.alpha_composite(piece, (round(x - piece.width / 2), round(y + rack.TWINE_DROP - 2)))
    return tile


def dried_icon(name):
    """A Dried Calf or Lamb Stomach's icon: the dried stage lying on the diagonal, flatter, no salt."""
    length, width = DRIED_ICONS[name]
    colours = STAGES[2][0]
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    paint_stomach(ImageDraw.Draw(layer), 17, 15, length, width, colours, flat=0.6, scale=SS, tilt=0.45)
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), colours[2])
