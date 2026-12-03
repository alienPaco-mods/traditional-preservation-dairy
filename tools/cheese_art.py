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
