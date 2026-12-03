#!/usr/bin/env python3
"""Bakes the fine-detail textures of the duel fields' grounds (assets/ground/*.png).

Each is a 1024x1024 tileable grey picture around mid-grey: the ground shader multiplies its painted
colour by it (x2), so mid-grey changes nothing and the texture adds what paint alone cannot: blades
of grass, grit and pores in stone, the grain of wood, grains of sand, the brushing of steel.
Run again only to change the look:  python3 tools/dev/bake_grounds.py
"""
import numpy as np
from PIL import Image
import os

N = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ground")
rng = np.random.default_rng(7)


def fft_noise(beta, aniso=(1.0, 1.0), seed=None):
    """Tileable noise with a 1/f^beta spectrum; aniso stretches it along x or y."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((N, N)))
    fy = np.fft.fftfreq(N)[:, None] * aniso[1]
    fx = np.fft.fftfreq(N)[None, :] * aniso[0]
    k = np.sqrt(fx * fx + fy * fy)
    k[0, 0] = 1.0
    out = np.real(np.fft.ifft2(f / (k ** beta)))
    out -= out.mean()
    return out / (out.std() + 1e-9)


def band(lo, hi, seed=None, aniso=(1.0, 1.0)):
    """Tileable noise holding only features between `lo` and `hi` cycles across the tile."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((N, N)))
    fy = np.fft.fftfreq(N)[:, None] * N * aniso[1]
    fx = np.fft.fftfreq(N)[None, :] * N * aniso[0]
    k = np.sqrt(fx * fx + fy * fy)
    m = np.exp(-((np.log(np.maximum(k, 1e-3)) - np.log(np.sqrt(lo * hi))) ** 2) / (2 * (np.log(hi / lo) / 2.2) ** 2))
    out = np.real(np.fft.ifft2(f * m))
    out -= out.mean()
    return out / (out.std() + 1e-9)


def emboss(h, k=1.0):
    """Light from the upper left on a height picture."""
    return k * ((h - np.roll(h, 1, 0)) * 0.8 + (h - np.roll(h, 1, 1)) * 0.55)


def save(name, g, contrast=1.0):
    g = (g - g.mean()) / (g.std() + 1e-9)
    g = np.clip(0.5 + g * 0.16 * contrast, 0.02, 0.98)
    Image.fromarray((g * 255).astype(np.uint8), "L").save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, round(float(g.mean()), 3), round(float(g.std()), 3))


def grass():
    # Blades: short strokes, mostly pointing "up" the picture, drawn low ones first so the tall
    # ones lie over them; each brighter toward its tip, each its own shade.
    img = np.full((N, N), -1.2)
    n = 90000
    x0 = rng.uniform(0, N, n)
    y0 = rng.uniform(0, N, n)
    ang = rng.normal(-np.pi / 2, 0.55, n)
    ln = rng.uniform(9, 24, n)
    z = rng.uniform(0, 1, n)
    order = np.argsort(z)
    x0, y0, ang, ln, z = x0[order], y0[order], ang[order], ln[order], z[order]
    tint = rng.normal(0, 0.45, n)
    bend = rng.normal(0, 0.03, n)
    for t in range(24):
        live = ln > t
        a = ang[live] + bend[live] * t
        x = (x0[live] + np.cos(ang[live]) * t + 0.5 * np.cos(a) * 0).astype(int) % N
        y = (y0[live] + np.sin(a) * t).astype(int) % N
        v = -0.9 + 1.5 * z[live] + 1.1 * (t / ln[live]) + tint[live]
        img[y, x] = v
        img[y, (x + 1) % N] = v - 0.15
    img += 0.18 * band(3, 9, 11) + 0.22 * band(20, 60, 12)
    save("grass", img, 1.25)


def grit():
    # Stone, concrete, asphalt: fine speckle, soft stains, pores, a few hairline cracks.
    h = 0.9 * band(120, 400, 21) + 0.6 * band(30, 90, 22) + 0.5 * band(4, 14, 23)
    g = emboss(h, 1.6) + 0.55 * band(5, 20, 24) + 0.35 * band(200, 500, 25)
    pores = band(60, 140, 26)
    g -= 1.6 * np.clip(pores - 1.9, 0, None)
    cr = np.zeros((N, N))
    for _ in range(26):
        x, y = rng.uniform(0, N, 2)
        a = rng.uniform(0, 2 * np.pi)
        for _s in range(int(rng.uniform(120, 420))):
            a += rng.normal(0, 0.22)
            x += np.cos(a)
            y += np.sin(a)
            cr[int(y) % N, int(x) % N] = 1.0
    cr = np.maximum(cr, 0.5 * np.roll(cr, 1, 0))
    g -= 3.0 * cr
    save("grit", g, 1.0)


def wood():
    # Grain running along x: long streaks, darker pores, a slow wave so no two boards match.
    g = 1.0 * band(2, 9, 31, aniso=(1.0, 0.06)) + 0.8 * band(60, 260, 32, aniso=(1.0, 0.03)) + 0.35 * band(200, 500, 33, aniso=(1.0, 0.12))
    rings = np.sin((np.arange(N)[:, None] / N * 46.0 + 2.2 * band(1, 4, 34, aniso=(1.0, 0.25))) * 2 * np.pi / 4.0)
    g += 0.45 * rings
    g -= 1.2 * np.clip(band(120, 300, 35, aniso=(1.0, 0.1)) - 1.7, 0, None)
    save("wood", g, 1.05)


def sand():
    # Sand and snow: grains you can almost count, and soft wind ripples under them.
    g = 1.0 * band(250, 512, 41) + 0.5 * band(80, 200, 42) + 0.45 * emboss(band(6, 18, 43, aniso=(0.5, 1.0)), 6.0) + 0.3 * band(3, 8, 44)
    spark = band(300, 512, 45)
    g += 1.5 * np.clip(spark - 2.3, 0, None)
    save("sand", g, 0.9)


def metal():
    # Brushed steel and polished floors: fine streaks one way, a few scratches the other.
    g = 1.0 * band(150, 500, 51, aniso=(1.0, 0.015)) + 0.5 * band(20, 80, 52, aniso=(1.0, 0.05)) + 0.4 * band(3, 9, 53)
    sc = np.zeros((N, N))
    for _ in range(70):
        x, y = rng.uniform(0, N, 2)
        a = rng.uniform(-0.5, 0.5) + (np.pi / 2 if rng.random() < 0.3 else 0.0)
        for s in range(int(rng.uniform(40, 260))):
            sc[int(y + np.sin(a) * s) % N, int(x + np.cos(a) * s) % N] = 1.0
    g += 1.4 * sc
    save("metal", g, 0.85)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    grass(); grit(); wood(); sand(); metal()
