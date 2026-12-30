#!/usr/bin/env python3
"""Generate the extra v1.1.0 textures: micro detail maps, contact shadow, wildflower."""
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(ROOT, "assets", "textures")


def tile_noise(size, cells, seed):
    r = np.random.default_rng(seed)
    g = r.uniform(0, 1, (cells, cells))
    v = np.linspace(0, cells, size, endpoint=False)
    i = np.floor(v).astype(int)
    f = v - i
    f = f * f * (3 - 2 * f)
    i0 = i % cells
    i1 = (i + 1) % cells
    a = g[np.ix_(i0, i0)]
    b = g[np.ix_(i0, i1)]
    c = g[np.ix_(i1, i0)]
    d = g[np.ix_(i1, i1)]
    fx = f[None, :]
    fy = f[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def tile_fbm(size, cells, seed, octaves=4):
    out = np.zeros((size, size))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += amp * tile_noise(size, cells * (2 ** o), seed + o * 31)
        tot += amp
        amp *= 0.5
    return out / tot


def normal_from_height(h, strength=2.0):
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nx, ny, nz = -dx, -dy, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / ln, ny / ln, nz / ln], axis=-1)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def radial(size, power, inner=0.0, color=(1, 1, 1)):
    y, x = np.mgrid[0:size, 0:size]
    c = (size - 1) / 2.0
    d = np.sqrt((x - c) ** 2 + (y - c) ** 2) / c
    a = np.clip(1.0 - d, 0, 1) ** power
    a = np.clip((a - inner) / (1 - inner + 1e-6), 0, 1)
    im = np.zeros((size, size, 4), dtype=np.uint8)
    im[..., 0], im[..., 1], im[..., 2] = [int(v * 255) for v in color]
    im[..., 3] = (a * 255).astype(np.uint8)
    return im


def make_extra_textures():
    os.makedirs(TEX, exist_ok=True)
    S = 256
    d1 = tile_fbm(S, 10, 101, 5)
    d2 = tile_fbm(S, 44, 102, 3)
    dh = d1 * 0.55 + d2 * 0.45
    Image.fromarray(normal_from_height(dh, 5.0)).save(os.path.join(TEX, "detail_normal.png"))
    dr = np.zeros((S, S, 3))
    dr[..., 0] = np.clip(0.60 + 0.40 * tile_fbm(S, 14, 103, 4), 0, 1)
    dr[..., 1] = np.clip(0.55 + 0.55 * tile_fbm(S, 7, 104, 3), 0, 1)
    dr[..., 2] = np.clip(0.50 + 0.90 * (d2 - 0.5), 0, 1)
    Image.fromarray((np.clip(dr, 0, 1) * 255).astype(np.uint8)).save(os.path.join(TEX, "detail_rough.png"))
    Image.fromarray(radial(64, 1.9, 0.0, (0.0, 0.0, 0.0)), "RGBA").save(os.path.join(TEX, "blob_shadow.png"))
    G = 128
    fimg = np.zeros((G, G, 4), dtype=np.uint8)
    rf = np.random.default_rng(83)
    petals = [(0.96, 0.94, 0.86), (0.98, 0.80, 0.24), (0.74, 0.56, 0.96), (0.92, 0.44, 0.38), (0.90, 0.93, 1.0)]
    yy, xx = np.mgrid[0:G, 0:G]
    for b in range(7):
        x0 = rf.uniform(16, G - 16)
        lean = rf.uniform(-16, 16)
        hgt = rf.uniform(52, 106)
        topy = int(G - hgt)
        ct = petals[b % len(petals)]
        for y in range(topy, G):
            t = (y - topy) / hgt
            x = x0 + lean * (1 - t) ** 2
            xi = int(x)
            if 1 <= xi < G - 1:
                fimg[y, xi - 1:xi + 2, :3] = np.array([52, 96, 40], dtype=np.uint8)
                fimg[y, xi - 1:xi + 2, 3] = 255
        r = np.sqrt((xx - (x0 + lean)) ** 2 + (yy - topy) ** 2)
        head = r < rf.uniform(7.0, 10.5)
        fimg[head, :3] = np.clip(np.array(ct) * 255, 0, 255).astype(np.uint8)
        fimg[head, 3] = 255
        core = r < 3.0
        fimg[core, :3] = np.array([222, 186, 62], dtype=np.uint8)
        fimg[core, 3] = 255
    Image.fromarray(fimg, "RGBA").save(os.path.join(TEX, "flower.png"))


if __name__ == "__main__":
    make_extra_textures()
    print("extra textures done")
