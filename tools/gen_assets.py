#!/usr/bin/env python3
"""Wildlands: Ember Valley - offline asset generator.

Builds, from scratch and deterministically:
  assets/heightmap.png      1024x1024 terrain height (0..95 m)
  assets/shore_mask.png     lake/river shallow + foam mask for the water shader
  assets/minimap.png        coloured top-down map used by the HUD
  assets/world_pois.json    points of interest (flat pads, landmarks)
  assets/textures/*.png     tileable PBR detail textures (albedo + normal)
  assets/audio/*.wav        synthesized music, ambience and sound effects
"""
import json
import math
import os
import wave

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
TEX = os.path.join(ASSETS, "textures")
AUDIO = os.path.join(ASSETS, "audio")
for d in (ASSETS, TEX, AUDIO):
    os.makedirs(d, exist_ok=True)

N = 1024
HALF = 240.0
WORLD = 480.0
WATER = 6.0
HMAX = 95.0
rng = np.random.default_rng(20261230)

# ---------------------------------------------------------------- POIs -----
# id, display name, x, z, flatten radius, target height
POIS = [
    {"id": "camp", "name": "Camp Aurora", "x": -30.0, "z": 132.0, "r": 24.0, "h": 9.5},
    {"id": "whisper", "name": "Whisperwood Glade", "x": -118.0, "z": 34.0, "r": 13.0, "h": 13.0},
    {"id": "riven", "name": "Riven Bridge", "x": 22.0, "z": 40.0, "r": 10.0, "h": 9.0},
    {"id": "ruins", "name": "Ashen Ruins", "x": -112.0, "z": 84.0, "r": 28.0, "h": 16.5},
    {"id": "frost", "name": "Frostpeak", "x": -148.0, "z": -118.0, "r": 15.0, "h": 72.0},
    {"id": "shrine", "name": "Sunken Shrine", "x": 64.0, "z": 106.0, "r": 15.0, "h": 10.0},
    {"id": "caldera", "name": "Ember Caldera", "x": 128.0, "z": -108.0, "r": 27.0, "h": 18.0},
    {"id": "hollow", "name": "Crystal Hollow", "x": 150.0, "z": 44.0, "r": 15.0, "h": 14.0},
    {"id": "tower", "name": "Old Watchtower", "x": -72.0, "z": -28.0, "r": 10.0, "h": 12.0},
    {"id": "lake", "name": "Mirror Lake", "x": 64.0, "z": 108.0, "r": 46.0, "h": WATER},
]


def lake_center():
    return np.array([64.0, 108.0])


def river_x(z):
    return 34.0 + 20.0 * np.sin(z * 0.028 + 0.4) + 9.0 * np.sin(z * 0.061 + 1.3)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# ------------------------------------------------------------ height ------
def build_heightmap():
    lin = np.linspace(-HALF, HALF, N)
    X, Z = np.meshgrid(lin, lin)
    # periodic-ish value noise via summed rotated sines + lattice noise
    def lattice(freq, seed):
        r = np.random.default_rng(seed)
        g = r.uniform(-1, 1, (freq + 1, freq + 1))
        u = (X / WORLD + 0.5) * freq
        v = (Z / WORLD + 0.5) * freq
        i = np.floor(u).astype(int)
        j = np.floor(v).astype(int)
        fu = u - i
        fv = v - j
        fu = fu * fu * (3 - 2 * fu)
        fv = fv * fv * (3 - 2 * fv)
        i = np.clip(i, 0, freq - 1)
        j = np.clip(j, 0, freq - 1)
        a = g[j, i]
        b = g[j, i + 1]
        c = g[j + 1, i]
        d = g[j + 1, i + 1]
        return (a * (1 - fu) + b * fu) * (1 - fv) + (c * (1 - fu) + d * fu) * fv

    def fbm(freq, seed, octaves=4):
        out = np.zeros_like(X)
        amp = 1.0
        tot = 0.0
        for o in range(octaves):
            out += amp * lattice(freq * (2 ** o), seed + o * 17)
            tot += amp
            amp *= 0.5
        return out / tot

    H = 9.5 + 4.2 * fbm(6, 101) + 1.1 * fbm(22, 202, 3)

    R = np.sqrt(X * X + Z * Z)
    # rolling foothills growing toward the rim
    H += fbm(5, 303) * (smoothstep(105.0, 195.0, R) * 20.0)
    # mountain rim: tall wall all around the valley
    rim = smoothstep(198.0, 238.0, R)
    H += rim * (46.0 + 24.0 * fbm(7, 404, 3))
    H += smoothstep(232.0, 240.0, R) * 26.0

    # Frostpeak (mountain in the north-west) - gaussian shoulder under the pad
    fpx, fpz = -148.0, -118.0
    d = np.sqrt((X - fpx) ** 2 + (Z - fpz) ** 2)
    shoulder = np.exp(-(d / 46.0) ** 2)
    H = np.maximum(H, 8.0 + 64.0 * shoulder + 6.0 * fbm(14, 505, 3) * shoulder)

    # Riven ridge in the east (caldera sits on a raised shelf)
    d = np.sqrt((X - 128.0) ** 2 + (Z + 108.0) ** 2)
    H = np.maximum(H, 10.0 + 8.0 * np.exp(-(d / 55.0) ** 2))

    # Mirror Lake: gentle bowl then carved basin
    lx, lz = lake_center()
    dl = np.sqrt((X - lx) ** 2 + (Z - lz) ** 2)
    H = H * (1 - smoothstep(74.0, 44.0, dl) * 0.72) + 7.4 * smoothstep(74.0, 44.0, dl) * 0.72
    basin = WATER - 6.2 * (1.0 - np.clip(dl / 47.0, 0, 1) ** 2)
    wl = smoothstep(52.0, 37.0, dl)
    H = np.minimum(H, H * (1 - wl) + basin * wl)

    # River: winds from the north mountains through the valley into the lake
    halfw = 3.6 + 0.9 * np.sin(Z * 0.09 + 0.7)
    rx = river_x(Z)
    dx = np.abs(X - rx)
    in_z = smoothstep(-236.0, -205.0, Z) * smoothstep(96.0, 72.0, Z)
    rbed = WATER - 2.8
    carve = smoothstep(halfw + 6.0, halfw + 0.4, dx) * in_z
    H = np.minimum(H, H * (1 - carve) + rbed * carve)
    # lower banks so the channel sits in a shallow valley
    bank = smoothstep(halfw + 26.0, halfw + 2.0, dx) * in_z
    H = H * (1 - bank * 0.55) + 8.6 * bank * 0.55
    H = np.minimum(H, H * (1 - carve) + rbed * carve)

    # POI pads: flatten to a target height with a soft skirt
    for p in POIS:
        if p["id"] == "lake":
            continue
        d = np.sqrt((X - p["x"]) ** 2 + (Z - p["z"]) ** 2)
        r = p["r"]
        w = 1.0 - smoothstep(r * 0.55, r * 1.75, d)
        H = H * (1 - w) + p["h"] * w

    # sunken shrine island: raised pad inside the lake with a shallow causeway
    sx, sz, sr = 64.0, 106.0, 15.0
    d = np.sqrt((X - sx) ** 2 + (Z - sz) ** 2)
    w = 1.0 - smoothstep(sr * 0.45, sr * 1.6, d)
    H = H * (1 - w) + 10.0 * w
    # shallow causeway from the south-west shore (river mouth) to the island
    a = np.array([sx + 16.0, sz + 30.0])
    b = np.array([sx - 2.0, sz + 10.0])
    ab = b - a
    t = np.clip(((X - a[0]) * ab[0] + (Z - a[1]) * ab[1]) / (ab @ ab), 0, 1)
    dd = np.sqrt((X - (a[0] + ab[0] * t)) ** 2 + (Z - (a[1] + ab[1] * t)) ** 2)
    cw = smoothstep(6.5, 2.2, dd)
    H = np.maximum(H, WATER - 0.55 * cw + (H - (WATER - 0.55)) * (1 - cw))

    # Ember Caldera: ring of jagged rock around the arena with a gap in the south-west
    cx, cz = 128.0, -108.0
    dxc = X - cx
    dzc = Z - cz
    dc = np.sqrt(dxc * dxc + dzc * dzc)
    ent = np.array([-0.62, 0.78])  # direction of the entrance (towards valley centre)
    ent /= np.linalg.norm(ent)
    along = (dxc * ent[0] + dzc * ent[1]) / np.maximum(dc, 0.001)
    gap = smoothstep(0.55, 0.90, along)
    ring = np.exp(-((dc - 36.0) / 8.5) ** 2) * (1.0 - gap)
    jag = 1.0 + 0.35 * fbm(26, 606, 2)
    H += ring * 14.0 * jag
    H = np.where((dc < 30.0) & (dc > 24.0), H * 0.6 + 18.0 * 0.4, H)

    # micro detail
    H += fbm(90, 707, 2) * 0.35
    H = np.clip(H, 0.4, HMAX)
    return X, Z, H, fbm, R


X, Z, H, fbm_fn, R = build_heightmap()


def save_heightmap():
    px = np.clip(np.round(H / HMAX * 255.0), 0, 255).astype(np.uint8)
    Image.fromarray(px, "L").save(os.path.join(ASSETS, "heightmap.png"))
    with open(os.path.join(ASSETS, "heightmap.bin"), "wb") as f:
        f.write(px.tobytes())


def save_shore_mask():
    shallow = np.clip((WATER + 2.2 - H) / 2.2, 0.0, 1.0)
    band = np.clip(1.0 - np.abs(H - (WATER + 0.15)) / 0.75, 0.0, 1.0)
    foam = (band ** 1.5) * 255
    img = np.stack([(shallow * 255).astype(np.uint8), foam.astype(np.uint8),
                    np.zeros_like(foam, dtype=np.uint8)], axis=-1)
    Image.fromarray(img, "RGB").save(os.path.join(ASSETS, "shore_mask.png"))


def save_minimap():
    m = 512
    step = N // m
    h = H.reshape(m, step, m, step).mean(axis=(1, 3))
    # slope from gradient
    gy, gx = np.gradient(h * (HMAX / WORLD))
    slope = np.sqrt(gx * gx + gy * gy)
    col = np.zeros((m, m, 3), dtype=np.float32)
    # grass base varying with height/noise
    n1 = fbm_fn(18, 811, 3).reshape(m, step, m, step).mean(axis=(1, 3))
    g = np.stack([0.26 + 0.05 * n1, 0.40 + 0.06 * n1, 0.17 + 0.03 * n1], axis=-1)
    rock = np.stack([0.42 + 0.0 * n1, 0.40 + 0.0 * n1, 0.37 + 0.0 * n1], axis=-1)
    snow = np.stack([0.90 + 0.0 * n1, 0.92 + 0.0 * n1, 0.96 + 0.0 * n1], axis=-1)
    sand = np.stack([0.70 + 0.0 * n1, 0.63 + 0.0 * n1, 0.45 + 0.0 * n1], axis=-1)
    water = np.stack([0.10 + 0.0 * n1, 0.30 + 0.06 * n1, 0.46 + 0.06 * n1], axis=-1)
    deep = np.stack([0.05 + 0.0 * n1, 0.16 + 0.0 * n1, 0.30 + 0.0 * n1], axis=-1)
    col = g
    rk = smoothstep(0.42, 0.75, slope)
    col = col * (1 - rk[..., None]) + rock * rk[..., None]
    sn = smoothstep(50.0, 62.0, h)
    col = col * (1 - sn[..., None]) + snow * sn[..., None]
    sa = smoothstep(WATER + 1.6, WATER + 0.3, h) * (1 - smoothstep(WATER, WATER - 0.1, h))
    col = col * (1 - sa[..., None]) + sand * sa[..., None]
    wt = smoothstep(WATER + 0.05, WATER - 0.4, h)
    col = col * (1 - wt[..., None]) + water * wt[..., None]
    dp = smoothstep(WATER - 1.0, WATER - 5.0, h)
    col = col * (1 - dp[..., None]) + deep * dp[..., None]
    # hillshade
    shade = np.clip(0.82 + (-gx * 0.7 + gy * 0.7) * 0.35, 0.45, 1.25)
    col = np.clip(col * shade[..., None], 0, 1)
    Image.fromarray((col * 255).astype(np.uint8), "RGB").save(os.path.join(ASSETS, "minimap.png"))


def save_pois():
    out = []
    for p in POIS:
        out.append(p)
    # river and extra references
    meta = {
        "half": HALF,
        "world": WORLD,
        "water": WATER,
        "hmax": HMAX,
        "river_at_40": float(river_x(40.0)),
        "pois": out,
    }
    with open(os.path.join(ASSETS, "world_pois.json"), "w") as f:
        json.dump(meta, f, indent=1)


# --------------------------------------------------------- textures -------
def tile_noise(size, cells, seed):
    """Tileable value noise, bilinear with smooth interpolation."""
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


def save_tex(name, arr):
    Image.fromarray(arr).save(os.path.join(TEX, name))


def make_textures():
    S = 256
    # ---- grass
    n = tile_fbm(S, 6, 11, 4)
    n2 = tile_fbm(S, 24, 12, 3)
    c = np.zeros((S, S, 3))
    c[..., 0] = 0.20 + 0.16 * n + 0.05 * n2
    c[..., 1] = 0.34 + 0.20 * n + 0.09 * n2
    c[..., 2] = 0.10 + 0.07 * n
    dry = tile_fbm(S, 4, 13, 2)
    drym = np.clip((dry - 0.55) * 3.0, 0, 1)[..., None]
    c = c * (1 - drym * 0.55) + np.array([0.52, 0.47, 0.22]) * drym * 0.55
    save_tex("grass_albedo.png", (np.clip(c, 0, 1) * 255).astype(np.uint8))
    save_tex("grass_normal.png", normal_from_height(n * 0.6 + n2 * 0.4, 7.0))

    # ---- rock
    r1 = tile_fbm(S, 5, 21, 5)
    r2 = tile_fbm(S, 18, 22, 4)
    cracks = np.abs(r1 - 0.5) * 2.0
    cr = np.clip(1.0 - cracks * 5.0, 0, 1)
    base = 0.34 + 0.24 * r1 + 0.10 * r2 - 0.22 * cr
    c = np.stack([base * 1.02, base * 0.98, base * 0.93], axis=-1)
    moss = np.clip((tile_fbm(S, 4, 23, 2) - 0.58) * 4.0, 0, 1)[..., None] * 0.35
    c = c * (1 - moss) + np.array([0.22, 0.34, 0.14]) * moss
    save_tex("rock_albedo.png", (np.clip(c, 0, 1) * 255).astype(np.uint8))
    save_tex("rock_normal.png", normal_from_height(r1 * 0.7 + r2 * 0.3 - cr * 0.5, 9.0))

    # ---- sand
    s1 = tile_fbm(S, 8, 31, 3)
    s2 = tile_noise(S, 96, 32)
    ripple = 0.5 + 0.5 * np.sin(np.linspace(0, 2 * math.pi * 10, S))[None, :] * 0.5
    c = np.stack([0.66 + 0.08 * s1 + 0.05 * (s2 - 0.5),
                  0.58 + 0.07 * s1 + 0.05 * (s2 - 0.5),
                  0.42 + 0.05 * s1], axis=-1)
    save_tex("sand_albedo.png", (np.clip(c, 0, 1) * 255).astype(np.uint8))
    save_tex("sand_normal.png", normal_from_height(s1 * 0.5 + ripple * 0.25, 4.0))

    # ---- snow
    w1 = tile_fbm(S, 7, 41, 4)
    c = np.stack([0.82 + 0.12 * w1, 0.86 + 0.11 * w1, 0.92 + 0.07 * w1], axis=-1)
    save_tex("snow_albedo.png", (np.clip(c, 0, 1) * 255).astype(np.uint8))

    # ---- water normal map (tileable)
    yy, xx = np.meshgrid(np.linspace(0, 2 * math.pi, S, endpoint=False),
                         np.linspace(0, 2 * math.pi, S, endpoint=False), indexing="ij")
    wh = np.zeros((S, S))
    rr = np.random.default_rng(51)
    for k in range(1, 9):
        ang = rr.uniform(0, 2 * math.pi)
        fr = rr.integers(1, 6)
        ph = rr.uniform(0, 2 * math.pi)
        wh += np.sin((xx * np.cos(ang) + yy * np.sin(ang)) * fr + ph) / k
    wh += tile_fbm(S, 8, 52, 3) * 2.0
    save_tex("water_normal.png", normal_from_height(wh, 6.0))

    # ---- bark
    b1 = tile_fbm(S, 6, 61, 4)
    stripes = 0.5 + 0.5 * np.sin(np.linspace(0, 2 * math.pi * 14, S))[None, :] + 0.6 * (b1 - 0.5)
    c = np.stack([0.24 + 0.10 * stripes, 0.17 + 0.07 * stripes, 0.11 + 0.04 * stripes], axis=-1)
    save_tex("bark_albedo.png", (np.clip(c, 0, 1) * 255).astype(np.uint8))
    save_tex("bark_normal.png", normal_from_height(stripes * 0.6 + b1 * 0.4, 8.0))

    # ---- leaf / foliage detail
    l1 = tile_fbm(S, 12, 71, 3)
    c = np.stack([0.12 + 0.14 * l1, 0.30 + 0.24 * l1, 0.08 + 0.08 * l1], axis=-1)
    save_tex("leaf_albedo.png", (np.clip(c, 0, 1) * 255).astype(np.uint8))

    # ---- grass blade card (RGBA)
    G = 128
    img = np.zeros((G, G, 4), dtype=np.uint8)
    rr = np.random.default_rng(81)
    for b in range(26):
        x0 = rr.uniform(8, G - 8)
        lean = rr.uniform(-26, 26)
        hgt = rr.uniform(55, 120)
        wdt = rr.uniform(2.2, 4.6)
        shade = rr.uniform(0.75, 1.15)
        for y in range(int(G - hgt), G):
            t = (y - (G - hgt)) / hgt  # 0 tip -> 1 base
            x = x0 + lean * (1 - t) ** 2
            w = wdt * (0.25 + 0.75 * t)
            x_a = int(max(0, x - w))
            x_b = int(min(G, x + w + 1))
            col = np.array([0.30 * shade * (0.6 + 0.4 * t), 0.48 * shade * (0.55 + 0.45 * t), 0.13 * shade])
            img[y, x_a:x_b, :3] = np.clip(col * 255, 0, 255).astype(np.uint8)
            img[y, x_a:x_b, 3] = 255
    Image.fromarray(img, "RGBA").save(os.path.join(TEX, "grass_blade.png"))

    # ---- particle sprites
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

    Image.fromarray(radial(64, 2.2), "RGBA").save(os.path.join(TEX, "glow.png"))
    Image.fromarray(radial(64, 1.2), "RGBA").save(os.path.join(TEX, "spark.png"))
    sm = radial(96, 1.4)
    nsm = tile_fbm(96, 5, 91, 3)
    sm[..., 3] = (sm[..., 3].astype(np.float32) * (0.6 + 0.4 * nsm)).astype(np.uint8)
    Image.fromarray(sm, "RGBA").save(os.path.join(TEX, "smoke.png"))
    # flame sprite: teardrop
    y, x = np.mgrid[0:64, 0:64]
    fx = (x - 31.5) / 32.0
    fy = (y - 12.0) / 52.0  # 0 top -> 1 bottom
    width = np.clip(fy, 0.02, 1.0) ** 0.7 * 0.62 * np.sqrt(np.clip(1.15 - fy, 0, 1))
    a = np.clip(1.0 - np.abs(fx) / (width + 1e-4), 0, 1)
    a *= np.clip(1.2 - fy, 0, 1)
    im = np.zeros((64, 64, 4), dtype=np.uint8)
    im[..., 0] = 255
    im[..., 1] = np.clip(120 + 130 * fy, 0, 255).astype(np.uint8)
    im[..., 2] = np.clip(40 + 90 * fy * fy, 0, 255).astype(np.uint8)
    im[..., 3] = (np.clip(a * 1.6, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(im, "RGBA").save(os.path.join(TEX, "flame.png"))

    # ---- cloud / noise texture for sky & decals (tileable RGBA noise)
    cn = tile_fbm(256, 4, 95, 4)
    im = np.stack([(cn * 255).astype(np.uint8)] * 3, axis=-1)
    Image.fromarray(im, "RGB").save(os.path.join(TEX, "cloud_noise.png"))


# ----------------------------------------------------------- audio --------
SR = 22050


def write_wav(name, data, sr=SR):
    data = np.asarray(data, dtype=np.float64)
    peak = np.max(np.abs(data)) + 1e-9
    if peak > 0.98:
        data = data / peak * 0.98
    pcm = (data * 32767.0).astype("<i2")
    with wave.open(os.path.join(AUDIO, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())
    print("  wav", name, f"{len(pcm) / sr:.1f}s")


def env_adsr(n, a, d, s, r, sr=SR):
    a_n, d_n, r_n = int(a * sr), int(d * sr), int(r * sr)
    s_n = max(0, n - a_n - d_n - r_n)
    e = np.concatenate([np.linspace(0, 1, max(a_n, 1)),
                        np.linspace(1, s, max(d_n, 1)),
                        np.full(s_n, s),
                        np.linspace(s, 0, max(r_n, 1))])
    if len(e) < n:
        e = np.pad(e, (0, n - len(e)))
    return e[:n]


def osc(freq, dur, wave_="sine", phase=0.0, vib=0.0, vib_rate=5.0, sr=SR):
    n = int(dur * sr)
    t = np.arange(n) / sr
    f = freq * (1.0 + vib * np.sin(2 * math.pi * vib_rate * t))
    ph = 2 * math.pi * np.cumsum(f) / sr + phase
    if wave_ == "sine":
        return np.sin(ph)
    if wave_ == "tri":
        return 2 / math.pi * np.arcsin(np.sin(ph))
    if wave_ == "saw":
        return 2 / math.pi * (np.arange(n) * 0 + np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.33 * np.sin(3 * ph) + 0.25 * np.sin(4 * ph))
    if wave_ == "square":
        return np.sign(np.sin(ph)) * 0.6 + 0.4 * np.sin(ph)
    return np.sin(ph)


def lowpass(x, cutoff, sr=SR):
    a = math.exp(-2 * math.pi * cutoff / sr)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = a * acc + (1 - a) * x[i]
        y[i] = acc
    return y


def noise(n, seed=0, sr=SR):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def place(buf, sig, t0, gain=1.0, sr=SR):
    i0 = int(t0 * sr)
    if i0 >= len(buf):
        return
    n = min(len(sig), len(buf) - i0)
    buf[i0:i0 + n] += sig[:n] * gain


def mxs(*parts):
    parts = [np.asarray(p_) for p_ in parts]
    n = max(len(p_) for p_ in parts)
    out = np.zeros(n)
    for p_ in parts:
        out[:len(p_)] += p_
    return out


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12.0)


def make_music(name, seconds, chord_roots, scale, bpm, mode="day", seed=0):
    sr = SR
    n = int(seconds * sr)
    buf = np.zeros(n)
    beat = 60.0 / bpm
    bar = beat * 4
    rr = np.random.default_rng(seed)
    # pad chords
    nb = int(seconds / bar) + 1
    for b in range(nb):
        root = chord_roots[b % len(chord_roots)]
        t0 = b * bar
        for iv, g in ((0, 0.16), (7, 0.10), (12, 0.08), (3 if mode in ("night", "boss") else 4, 0.07)):
            f = midi(root + iv - 12)
            dur = bar + 1.6
            sig = osc(f, dur, "saw", phase=rr.uniform(0, 6), vib=0.004, vib_rate=0.3) * 0.5
            sig += osc(f * 1.005, dur, "sine", phase=rr.uniform(0, 6)) * 0.7
            sig *= env_adsr(len(sig), 1.2, 1.0, 0.8, 2.2)
            sig = lowpass(sig, 620 + 200 * math.sin(b), sr)
            place(buf, sig, t0, g)
    # melody: sparse plucked notes from the scale
    if mode in ("day", "title", "night"):
        step = beat * (1.0 if mode != "night" else 2.0)
        t = 0.4
        prev = 0
        while t < seconds - 0.6:
            if rr.random() < (0.72 if mode != "night" else 0.45):
                deg = int(np.clip(prev + rr.integers(-3, 4), 0, len(scale) - 1))
                prev = deg
                f = midi(scale[deg] + 12)
                dur = 0.9
                sig = (osc(f, dur, "tri") * 0.7 + osc(f * 2, dur, "sine") * 0.18) * env_adsr(int(dur * sr), 0.006, 0.25, 0.25, 0.6)
                sig = lowpass(sig, 2800, sr)
                gain = 0.13 if mode == "day" else (0.11 if mode == "night" else 0.10)
                place(buf, sig, t, gain)
                place(buf, lowpass(sig, 1400, sr), t + 0.33, gain * 0.35)
                place(buf, lowpass(sig, 900, sr), t + 0.66, gain * 0.18)
            t += step * (1.0 if rr.random() < 0.75 else 2.0)
    # pulse / drums for battle modes
    if mode in ("battle", "boss"):
        for b in range(int(seconds / beat) + 1):
            t0 = b * beat
            if b % 4 in (0, 2):
                k = np.sin(2 * math.pi * np.cumsum(np.linspace(95, 42, int(0.22 * sr))) / sr) * env_adsr(int(0.22 * sr), 0.004, 0.1, 0.3, 0.1)
                place(buf, k, t0, 0.5)
            if mode == "boss" or b % 8 == 4:
                nz = noise(int(0.14 * sr), 1000 + b) * env_adsr(int(0.14 * sr), 0.002, 0.05, 0.1, 0.08)
                place(buf, lowpass(nz, 3200, sr), t0 + beat * 0.5, 0.22)
        # ostinato
        for b in range(int(seconds / (beat * 0.5))):
            root = chord_roots[(b // 8) % len(chord_roots)]
            deg = [0, 0, 3, 0, 5, 0, 7, 5][b % 8]
            f = midi(root + deg)
            dur = 0.3
            sig = osc(f, dur, "saw") * env_adsr(int(dur * sr), 0.005, 0.08, 0.35, 0.15)
            place(buf, lowpass(sig, 1500, sr), b * beat * 0.5, 0.10)
    # soft master
    buf = lowpass(buf, 5200, sr)
    fi, fo = int(0.04 * sr), int(0.06 * sr)
    buf[:fi] *= np.linspace(0, 1, fi)
    buf[-fo:] *= np.linspace(1, 0, fo)
    write_wav(name, buf * 0.9)


def make_ambience():
    sr = SR
    # wind
    n = 12 * sr
    t = np.arange(n) / sr
    w = noise(n, 1)
    w = lowpass(w, 420, sr) - lowpass(w, 140, sr)
    w *= 0.55 + 0.25 * np.sin(2 * math.pi * 0.08 * t) + 0.15 * np.sin(2 * math.pi * 0.21 * t + 1.0)
    write_wav("amb_wind.wav", w * 0.6)
    # rain
    n = 10 * sr
    r = noise(n, 2)
    r = lowpass(r, 5200, sr) - lowpass(r, 900, sr) * 0.7
    r += (noise(n, 3) > 0.985) * 0.5
    write_wav("amb_rain.wav", r * 0.45)
    # campfire crackle
    n = 8 * sr
    rr = np.random.default_rng(4)
    f = lowpass(noise(n, 5), 180, sr) * 1.4
    for _ in range(130):
        p = rr.integers(0, n - 400)
        ln = rr.integers(60, 380)
        f[p:p + ln] += noise(ln, int(rr.integers(0, 9999))) * np.linspace(1, 0, ln) ** 2 * rr.uniform(0.3, 1.2)
    write_wav("amb_fire.wav", f * 0.5)
    # rushing water
    n = 10 * sr
    a = noise(n, 6)
    a = lowpass(a, 1800, sr) - lowpass(a, 350, sr) * 0.8
    t = np.arange(n) / sr
    a *= 0.75 + 0.25 * np.sin(2 * math.pi * 0.35 * t)
    a += lowpass(noise(n, 7), 260, sr) * 0.7
    write_wav("amb_water.wav", a * 0.55)
    # night crickets
    n = 16 * sr
    t = np.arange(n) / sr
    c = np.zeros(n)
    for k in range(4):
        rate = 3.0 + k * 0.37
        gate = (np.sin(2 * math.pi * rate * t + k) > 0.55).astype(float)
        gate = lowpass(gate, 40, sr)
        tone = np.sin(2 * math.pi * (4300 + k * 260) * t) * (0.6 + 0.4 * np.sin(2 * math.pi * (28 + k * 3) * t))
        c += gate * tone * 0.09
    c += lowpass(noise(n, 8), 200, sr) * 0.5
    write_wav("amb_night.wav", c * 0.8)


def make_sfx():
    sr = SR
    rr = np.random.default_rng(77)

    def tone(f, dur, w="sine", a=0.005, d=0.05, s=0.4, r=0.06, vib=0.0, gain=1.0):
        x = osc(f, dur, w, vib=vib) * env_adsr(int(dur * sr), a, d, s, r)
        return x * gain

    def sweep(f0, f1, dur, w="sine", gain=1.0, a=0.005, r=0.05):
        n = int(dur * sr)
        fr = np.linspace(f0, f1, n)
        ph = 2 * math.pi * np.cumsum(fr) / sr
        return np.sin(ph) * env_adsr(n, a, 0.02, 0.7, r) * gain

    def burst(dur, cutoff, gain=1.0, seed=0, decay=2.0):
        n = int(dur * sr)
        x = noise(n, seed)
        x = lowpass(x, cutoff, sr)
        return x * (np.linspace(1, 0, n) ** decay) * gain

    # footsteps (grass, dirt)
    for i in range(3):
        n = int(0.16 * sr)
        x = burst(0.16, 900 + i * 250, 0.8, 20 + i, 2.5)
        x = x + np.sin(2 * math.pi * np.cumsum(np.linspace(110, 60, n)) / sr) * np.linspace(1, 0, n) ** 3 * 0.5
        write_wav(f"sfx_step{i + 1}.wav", x * 0.7)
    write_wav("sfx_jump.wav", mxs(sweep(260, 520, 0.22, gain=0.5, a=0.01, r=0.08), burst(0.1, 1400, 0.25, 31)))
    write_wav("sfx_land.wav", mxs(sweep(140, 50, 0.22, gain=0.9, a=0.003, r=0.1), burst(0.18, 700, 0.6, 32)))
    write_wav("sfx_roll.wav", burst(0.3, 1200, 0.5, 33, 1.2) * (0.6 + 0.4 * np.sin(np.linspace(0, 20, int(0.3 * sr)))))
    # sword swings: filtered noise whoosh
    for i in range(2):
        n = int(0.26 * sr)
        t = np.linspace(0, 1, n)
        x = noise(n, 40 + i)
        x = lowpass(x, 3800 - i * 900, sr) - lowpass(x, 500, sr) * 0.7
        x *= np.sin(math.pi * t) ** 1.6
        write_wav(f"sfx_swing{i + 1}.wav", x * 0.75)
    # hits
    def hit(seed, low, gain=1.0):
        n = int(0.24 * sr)
        t = np.linspace(0, 1, n)
        x = np.sin(2 * math.pi * np.cumsum(np.linspace(low, low * 0.35, n)) / sr) * (1 - t) ** 3
        bb = burst(0.18, 2600, 0.7, seed, 3.0)
        x[:len(bb)] += bb * 0.6
        return x * gain
    write_wav("sfx_hit.wav", hit(50, 190, 0.9))
    write_wav("sfx_hit_heavy.wav", mxs(hit(51, 110, 1.2), burst(0.25, 500, 0.8, 52)))
    write_wav("sfx_player_hurt.wav", mxs(hit(53, 150, 0.9), sweep(330, 150, 0.25, "saw", 0.35)))
    write_wav("sfx_dummy_hit.wav", mxs(hit(54, 240, 0.8), burst(0.12, 1800, 0.5, 55)))
    # enemy growl / howl / death
    n = int(0.55 * sr)
    g = osc(95, 0.55, "saw", vib=0.08, vib_rate=22) * env_adsr(n, 0.05, 0.15, 0.6, 0.3)
    g += osc(142, 0.55, "square", vib=0.12, vib_rate=17) * 0.4 * env_adsr(n, 0.05, 0.15, 0.5, 0.3)
    g = lowpass(g, 700, sr)
    bb = burst(0.5, 1500, 0.25, 60, 1.5)
    g[:len(bb)] += bb
    write_wav("sfx_growl.wav", g * 0.55)
    write_wav("sfx_enemy_die.wav", mxs(sweep(420, 70, 0.55, "saw", 0.55, 0.01, 0.25), burst(0.5, 1200, 0.5, 61, 1.5)))
    n = int(1.6 * sr)
    howl = osc(330, 1.6, "tri", vib=0.05, vib_rate=4.5) * env_adsr(n, 0.25, 0.3, 0.75, 0.6)
    howl += osc(660, 1.6, "sine", vib=0.05, vib_rate=4.5) * 0.25 * env_adsr(n, 0.25, 0.3, 0.75, 0.6)
    howl *= np.linspace(0.9, 1.0, n) * (1.0 + 0.25 * np.sin(np.linspace(0, 5, n)))
    write_wav("sfx_howl.wav", lowpass(howl, 1500, sr) * 0.4)
    write_wav("sfx_wolf_bite.wav", mxs(burst(0.16, 2400, 0.8, 62, 2.0), hit(63, 160, 0.7)[:int(0.16 * sr)]))
    # coins / crystal / chest / quest / levelup
    write_wav("sfx_coin.wav", mxs(tone(1320, 0.09, "square", 0.002, 0.04, 0.2, 0.04, gain=0.35), np.pad(tone(1760, 0.22, "square", 0.002, 0.08, 0.2, 0.12, gain=0.35), (int(0.07 * sr), 0))))
    seq = [0, 4, 7, 12, 16]
    buf = np.zeros(int(1.1 * sr))
    for i, d in enumerate(seq):
        place(buf, tone(midi(76 + d), 0.5, "tri", 0.004, 0.2, 0.25, 0.3, gain=0.5), i * 0.075)
    write_wav("sfx_crystal.wav", lowpass(buf, 5000, sr) + np.pad(0.0 * buf, (0, 0)))
    buf = np.zeros(int(1.0 * sr))
    for i, d in enumerate([0, 7, 12]):
        place(buf, tone(midi(64 + d), 0.45, "tri", 0.004, 0.15, 0.3, 0.25, gain=0.5), i * 0.08)
    place(buf, burst(0.25, 900, 0.5, 64, 1.5), 0.0)
    write_wav("sfx_chest.wav", buf)
    buf = np.zeros(int(2.2 * sr))
    for i, (nt, dt, g) in enumerate([(57, 0.0, 0.4), (64, 0.14, 0.4), (69, 0.28, 0.45), (76, 0.44, 0.5), (72, 0.62, 0.35), (76, 0.78, 0.45)]):
        place(buf, tone(midi(nt), 0.9, "tri", 0.01, 0.3, 0.45, 0.4, gain=g), dt)
        place(buf, tone(midi(nt - 12), 0.9, "sine", 0.01, 0.3, 0.4, 0.4, gain=g * 0.5), dt)
    write_wav("sfx_quest.wav", lowpass(buf, 4500, sr))
    buf = np.zeros(int(1.4 * sr))
    for i, d in enumerate([0, 4, 7, 12]):
        place(buf, tone(midi(72 + d * 2), 0.5, "tri", 0.004, 0.2, 0.3, 0.25, gain=0.4), i * 0.06)
    write_wav("sfx_levelup.wav", buf)
    write_wav("sfx_ui_click.wav", tone(880, 0.06, "tri", 0.002, 0.02, 0.3, 0.03, gain=0.4))
    write_wav("sfx_ui_open.wav", sweep(440, 880, 0.16, "tri", 0.35, 0.01, 0.06))
    write_wav("sfx_interact.wav", mxs(tone(660, 0.1, "tri", 0.003, 0.04, 0.3, 0.04, gain=0.4), np.pad(tone(990, 0.14, "tri", 0.003, 0.05, 0.2, 0.06, gain=0.3), (int(0.06 * sr), 0))))
    # heal: rising shimmer
    buf = np.zeros(int(0.9 * sr))
    for i, d in enumerate([0, 5, 9, 12]):
        place(buf, tone(midi(69 + d), 0.5, "sine", 0.05, 0.2, 0.5, 0.3, gain=0.4), i * 0.09)
    write_wav("sfx_heal.wav", buf)
    # bolt: magic launch + explosion
    write_wav("sfx_bolt.wav", mxs(sweep(900, 240, 0.35, "saw", 0.4, 0.01, 0.15), burst(0.35, 3000, 0.4, 65, 1.4)))
    n = int(0.8 * sr)
    ex = mxs(sweep(120, 35, 0.6, "sine", 1.0, 0.002, 0.3), burst(0.7, 1400, 0.9, 66, 1.8))
    ex = lowpass(ex, 2500, sr)
    write_wav("sfx_explode.wav", ex)
    write_wav("sfx_nova.wav", mxs(np.pad(sweep(300, 60, 0.7, "saw", 0.6, 0.01, 0.35), (0, int(0.3 * sr))), np.pad(burst(0.8, 2400, 0.8, 67, 1.5), (int(0.1 * sr), 0))))
    # thunder
    for i in range(2):
        n = int(2.6 * sr)
        t = np.arange(n) / sr
        x = noise(n, 70 + i)
        x = lowpass(x, 240, sr) * 3.0
        env = (1 - np.exp(-t * 30)) * np.exp(-t * (0.9 + i * 0.2))
        cracks = np.zeros(n)
        for _ in range(5):
            p = int(rr.uniform(0.02, 0.5) * sr)
            ln = int(0.12 * sr)
            cracks[p:p + ln] += noise(ln, int(rr.integers(0, 999))) * np.linspace(1, 0, ln) ** 3
        x = x * env * 2.2 + lowpass(cracks, 2400, sr) * 0.8
        write_wav(f"sfx_thunder{i + 1}.wav", x)
    # beacon ignite: big whoosh + rising chord
    buf = np.zeros(int(3.2 * sr))
    place(buf, burst(1.2, 1800, 0.8, 80, 1.2), 0.0)
    place(buf, sweep(80, 180, 1.0, "saw", 0.3, 0.3, 0.4), 0.0)
    for i, nt in enumerate([45, 57, 64, 69, 76]):
        place(buf, tone(midi(nt), 2.6, "tri", 0.4, 0.5, 0.7, 1.2, gain=0.26), 0.25 + i * 0.05)
    write_wav("sfx_beacon.wav", lowpass(buf, 4000, sr))
    # gate stone
    n = int(1.8 * sr)
    env = np.linspace(1, 0, n) ** 1.3
    gt = lowpass(noise(n, 81), 260, sr) * 3.0 * env + np.sin(2 * math.pi * 46 * np.arange(n) / sr) * env * 0.5
    write_wav("sfx_gate.wav", gt)
    # sentinel slam + boss roar + boss death
    write_wav("sfx_slam.wav", mxs(np.sin(2 * math.pi * np.cumsum(np.linspace(85, 30, int(0.7 * sr))) / sr) * np.linspace(1, 0, int(0.7 * sr)) ** 2, np.pad(burst(0.5, 800, 0.9, 82, 1.8), (0, int(0.2 * sr)))))
    n = int(1.9 * sr)
    roar = osc(58, 1.9, "saw", vib=0.1, vib_rate=9) * env_adsr(n, 0.15, 0.4, 0.8, 0.7)
    roar += osc(87, 1.9, "square", vib=0.14, vib_rate=13) * 0.45 * env_adsr(n, 0.15, 0.4, 0.7, 0.7)
    roar = lowpass(roar, 520, sr) + lowpass(noise(n, 83), 1100, sr) * 0.5 * env_adsr(n, 0.1, 0.3, 0.6, 0.8)
    write_wav("sfx_boss_roar.wav", roar * 0.8)
    n = int(3.2 * sr)
    dead = osc(70, 3.2, "saw", vib=0.15, vib_rate=6) * env_adsr(n, 0.05, 0.6, 0.5, 1.8) + lowpass(noise(n, 84), 900, sr) * 0.9 * env_adsr(n, 0.05, 0.5, 0.5, 1.8)
    write_wav("sfx_boss_die.wav", dead * 0.6)
    # rain drop / misc: raven call for ambience flavour
    n = int(0.5 * sr)
    caw = osc(620, 0.5, "saw", vib=0.12, vib_rate=40) * env_adsr(n, 0.02, 0.1, 0.4, 0.2)
    write_wav("sfx_caw.wav", lowpass(caw, 1900, sr) * 0.3)


if __name__ == "__main__":
    print("heightmap...")
    save_heightmap()
    save_shore_mask()
    save_minimap()
    save_pois()
    print("textures...")
    make_textures()
    print("audio...")
    if not os.path.exists(os.path.join(AUDIO, "music_title.wav")):
        make_music("music_title.wav", 32.0, [57, 53, 48, 55], [57, 60, 62, 64, 67, 69, 72, 74, 76], 76, "title", 1)
        make_music("music_day.wav", 48.0, [57, 53, 48, 55], [57, 60, 62, 64, 67, 69, 72, 74, 76], 84, "day", 2)
        make_music("music_night.wav", 40.0, [45, 41, 48, 43], [57, 60, 63, 64, 67, 70, 72, 75], 60, "night", 3)
        make_music("music_battle.wav", 24.0, [40, 40, 43, 41], [52, 55, 57, 59, 62, 64], 132, "battle", 4)
        make_music("music_boss.wav", 28.0, [40, 41, 40, 43], [52, 55, 58, 59, 62, 64], 144, "boss", 5)
        make_ambience()
    make_sfx()
    print("done")
