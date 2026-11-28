"""Builds the Copper Vat's ground model (42/media/Models_X/CopperVat.glb) and its texture.

The vat as the hearth tiles draw it (tools/cheese_vat_tiles.py): an open copper bell holding 60 L, wide and shallow, its
side flaring to a rolled lip, sooted black below the belly outside, bare copper inside, standing on four quarter bars
riveted to its side. Units are metres, Y up, base on the ground; its in-game size is the `scale` of the CopperVatGround
model in 42/media/scripts/TraditionalPreservationDairy_CopperVat.txt, the Forged Cauldron's, so the two sit together at
their true sizes. The mesh, glb writer and preview are TP Core's (TraditionalPreservationCore/tools/build_model.py),
on the cauldron's texture layout.

Usage: python3 tools/copper_vat_model.py [preview.png]
Needs Pillow and numpy. Rerun after editing the tables below.
"""
import math
import os
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(os.environ.get("TPCORE", Path(__file__).resolve().parents[2] / "TraditionalPreservationCore")) / "tools"))
import build_model as M  # noqa: E402  TP Core's
import pzart  # noqa: E402
sys.path.insert(0, str(Path(__file__).resolve().parent))
import cheese_vat_tiles as T  # noqa: E402

VAT_R = 0.34        # the bell's widest radius, m (the tiles' 0.31 of a tile, at the cauldron model's scale)
VAT_H = 0.34        # bottom to lip, m: taller than true, as the camera squashes a model's height
LIFT = 0.13         # the legs: how far the bottom stands off the ground
WALL = 0.005
LIP_TUBE = 0.016
LEG_TUBE = 0.011
RINGS = 16
SOOT_LINE = 0.55    # how far up the side the soot reaches, as the tiles


def side_radius(t):
    """The bell from bottom (t 0) to lip (t 1), by the tiles' PROFILE."""
    for (t0, r0), (t1, r1) in zip(T.PROFILE, T.PROFILE[1:]):
        if t <= t1:
            u = (t - t0) / (t1 - t0)
            u = u * u * (3 - 2 * u)
            return VAT_R * (r0 + (r1 - r0) * u) / T.PROFILE[-1][1] * 1.0
    return VAT_R


def build_mesh():
    mesh = M.Mesh()
    outer = [(LIFT + VAT_H * k / RINGS, side_radius(k / RINGS), k / RINGS) for k in range(RINGS + 1)]
    M.lathe(mesh, outer, M.OUT_U)
    inner = [(LIFT + 0.008 + (VAT_H - 0.008) * k / RINGS, side_radius(k / RINGS) - WALL, k / RINGS) for k in range(RINGS + 1)]
    M.lathe(mesh, inner, M.IN_U, inward=True)
    M.disc(mesh, LIFT + 0.001, side_radius(0), False, (M.OUT_U[0] + 0.01, 0.99))
    M.disc(mesh, inner[0][0], inner[0][1], True, ((M.IN_U[0] + M.IN_U[1]) / 2, 0.9))
    lip = side_radius(1)
    ring = [(lip * math.cos(a), LIFT + VAT_H, lip * math.sin(a)) for a in np.linspace(0, 2 * math.pi, M.SIDES + 1)]
    for i, (p0, p1) in enumerate(zip(ring, ring[1:])):
        M.tube(mesh, [p0, p1], LIP_TUBE, (M.LIP_U[0] + (M.LIP_U[1] - M.LIP_U[0]) * (i + 0.5) / M.SIDES, 0.5))
    # The legs, on the diagonals: from where they are riveted on, splayed a little to the ground.
    iron = ((M.IRON_U[0] + M.IRON_U[1]) / 2, 0.5)
    top_y = LIFT + VAT_H * T.LEG_T
    top_r = side_radius(T.LEG_T) + LEG_TUBE
    for k in range(4):
        a = math.pi * k / 2 + math.pi / 4
        top = (top_r * math.cos(a), top_y, top_r * math.sin(a))
        foot = (top_r * 1.15 * math.cos(a), 0.0, top_r * 1.15 * math.sin(a))
        M.tube(mesh, [foot, top], LEG_TUBE, iron)
    return mesh


def paint_texture():
    """Copper: the outside sooted black to SOOT_LINE with a wavy edge, bare copper above; the lip bright copper with a
    few soot blotches; the inside a darker copper; the legs sooted iron."""
    size = M.TEXTURE_SIZE
    rng = random.Random("coppervat")
    cloud = Image.blend(pzart.soft_noise(rng, (size, size), 10, 10), pzart.soft_noise(rng, (size, size), 4, 4), 0.4).load()
    image = Image.new("RGBA", (size, size))
    pixels = image.load()

    def tone(colour, x, y, gain=1.0):
        k = gain * (0.85 + 0.3 * cloud[x, y] / 255)
        return tuple(max(0, min(255, int(c * k))) for c in colour) + (255,)

    def mix(a, b, share):
        return tuple(c0 * (1 - share) + c1 * share for c0, c1 in zip(a, b))

    x0, x1 = int(M.OUT_U[0] * size), int(M.OUT_U[1] * size)
    lx0, lx1 = int(M.LIP_U[0] * size), int(M.LIP_U[1] * size)
    ix0 = int(M.IRON_U[0] * size)
    for x in range(size):
        a = 2 * math.pi * (x - x0) / max(1, x1 - x0)
        la = 2 * math.pi * (x - lx0) / max(1, lx1 - lx0)
        for y in range(size):
            if x < x1:
                t = 1 - y / (size - 1)
                line = SOOT_LINE + 0.1 * math.sin(a * 7) + 0.04 * math.sin(a * 17 + 1.3)
                sooted = max(0.0, min(1.0, (line - t) / 0.12 + 0.5))
                pixels[x, y] = tone(mix(T.COPPER, T.COPPER_SOOT, sooted), x, y)
            elif lx0 <= x < lx1:
                sooted = max(0.0, min(1.0, 0.1 + 0.3 * math.sin(la * 3 + 0.7) * math.sin(la * 7 + 0.2)))
                pixels[x, y] = tone(mix(T.COPPER_LIT, T.COPPER_SOOT, sooted), x, y)
            elif x >= ix0:
                pixels[x, y] = tone(T.LEG, x, y)
            else:
                pixels[x, y] = tone(T.COPPER_IN, x, y, 0.8)
    return image.resize((M.SAVED_TEXTURE_SIZE, M.SAVED_TEXTURE_SIZE), Image.BOX)


def main():
    media = Path(__file__).resolve().parent.parent / "42" / "media"
    (media / "Models_X").mkdir(parents=True, exist_ok=True)
    mesh = build_mesh()
    texture = paint_texture()
    M.write_glb(media / "Models_X" / "CopperVat.glb", mesh)
    texture.save(media / "textures" / "CopperVatModel.png")
    if len(sys.argv) > 1:
        M.preview(mesh, texture, sys.argv[1])
    print(f"wrote the copper vat's model ({len(mesh.indices) // 3} triangles, {len(mesh.positions)} vertices) and texture to {media}")


if __name__ == "__main__":
    main()
