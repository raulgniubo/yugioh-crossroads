#!/usr/bin/env python3
"""Bakes what is painted on the ground of each duel field: the markings that make it a place
(a street's crossing and arrows, a pier's stencils and wet boards, a hall's crest...).

For every field two pictures go to assets/places:
  <key>.jpg     the colours
  <key>_k.jpg   red: water (the shader makes it move), green: light (it glows and breathes),
                blue: how much of the colour covers the ground under it
and the same two at half size (<key>_m.jpg, <key>_m_k.jpg) for phones and the lower presets.

The picture covers 16 x 10 of the board's own units, centred on the field: x runs right, z runs
toward the near player (down the picture). The shader that reads it: FieldThemes.GROUND_GLSL,
ground_art().

  python3 tools/dev/bake_places.py [key ...]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

UW, UH = 16.0, 10.0
PPU = 160
SS = 2
W, H = int(UW * PPU), int(UH * PPU)
BW, BH = W * SS, H * SS
K = PPU * SS
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "places")
FONT = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")

# Where the zones lie (for art that has to go round them or point at them).
COLS = [-2.6, -1.3, 0.0, 1.3, 2.6]
SIDE = 4.15
OUTER = 5.07
ROW_M, ROW_S = 1.05, 2.35


def c8(c):
    return tuple(int(max(0.0, min(1.0, v)) * 255 + 0.5) for v in c)


class Place:
    def __init__(self, key, seed=1):
        self.key = key
        self.rng = random.Random(seed)
        self.np = np.random.RandomState(seed)
        self.art = Image.new("RGB", (BW, BH), (0, 0, 0))
        self.cov = Image.new("L", (BW, BH), 0)
        self.water = Image.new("L", (BW, BH), 0)
        self.glow = Image.new("L", (BW, BH), 0)
        self._noise = {}
        self._m = None
        self._d = None

    # ---- coordinates
    def px(self, x, z):
        return ((x + UW / 2) * K, (z + UH / 2) * K)

    # ---- noise: a full-size grey picture, lumps `scale` units across
    def noise(self, scale, seed=0):
        key = (scale, seed)
        if key not in self._noise:
            rs = np.random.RandomState(1000 + seed * 77 + int(scale * 1000))
            acc = np.zeros((BH, BW), np.float32)
            amp, tot, sc = 1.0, 0.0, scale
            for _ in range(3):
                gw = max(2, int(UW / sc) + 2)
                gh = max(2, int(UH / sc) + 2)
                small = Image.fromarray((rs.rand(gh, gw) * 255).astype(np.uint8), "L")
                acc += amp * np.asarray(small.resize((BW, BH), Image.BICUBIC), np.float32) / 255.0
                tot += amp
                amp *= 0.5
                sc *= 0.45
            self._noise[key] = acc / tot
        return self._noise[key]

    def wear_mask(self, amount, scale=0.5, seed=0, fine=0.35, left=0.3):
        """Paint that has worn away: gone from `amount` of the area in patches `scale` wide, and
        chipped finely all over by `fine`."""
        n = self.noise(scale, seed)
        m = left + (1.0 - left) * np.clip((n - np.quantile(n[::8, ::8], amount)) / 0.1, 0.0, 1.0)      # (a ghost of the paint stays where it wore off)
        if fine > 0:
            f = self.noise(0.05, seed + 5)
            m *= np.clip((f - np.quantile(f[::8, ::8], fine * 0.5)) / 0.08, 0.0, 1.0) * 0.35 + 0.65
        return Image.fromarray((m * 255).astype(np.uint8), "L")

    # ---- shapes: begin(), draw any number, end(paint)
    def begin(self):
        self._m = Image.new("L", (BW, BH), 0)
        self._d = ImageDraw.Draw(self._m)
        return self

    def rect(self, x0, z0, x1, z1, a=255):
        p0, p1 = self.px(min(x0, x1), min(z0, z1)), self.px(max(x0, x1), max(z0, z1))
        self._d.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=a)

    def rrect(self, x0, z0, x1, z1, r, a=255):
        p0, p1 = self.px(min(x0, x1), min(z0, z1)), self.px(max(x0, x1), max(z0, z1))
        self._d.rounded_rectangle([p0[0], p0[1], p1[0], p1[1]], radius=r * K, fill=a)

    def circle(self, x, z, r, a=255):
        c = self.px(x, z)
        self._d.ellipse([c[0] - r * K, c[1] - r * K, c[0] + r * K, c[1] + r * K], fill=a)

    def ellipse(self, x, z, rx, rz, a=255):
        c = self.px(x, z)
        self._d.ellipse([c[0] - rx * K, c[1] - rz * K, c[0] + rx * K, c[1] + rz * K], fill=a)

    def ring(self, x, z, r, w, a=255):
        c = self.px(x, z)
        ro = (r + w / 2) * K
        self._d.ellipse([c[0] - ro, c[1] - ro, c[0] + ro, c[1] + ro], outline=a, width=max(1, int(w * K)))

    def arc(self, x, z, r, a0, a1, w, a=255):
        c = self.px(x, z)
        ro = (r + w / 2) * K
        self._d.arc([c[0] - ro, c[1] - ro, c[0] + ro, c[1] + ro], a0, a1, fill=a, width=max(1, int(w * K)))

    def poly(self, pts, a=255):
        self._d.polygon([self.px(x, z) for x, z in pts], fill=a)

    def line(self, pts, w, a=255, round_ends=True):
        pp = [self.px(x, z) for x, z in pts]
        self._d.line(pp, fill=a, width=max(1, int(w * K)), joint="curve")
        if round_ends:
            r = w * K / 2
            for q in (pp[0], pp[-1]):
                self._d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=a)

    def text(self, s, x, z, h, stretch=1.0, rot=0.0, a=255, font=FONT, spacing=0.0):
        f = ImageFont.truetype(font, int(h * K))
        tmp = Image.new("L", (int(h * K * (len(s) * 0.8 + 1) + spacing * K * len(s)), int(h * K * 1.5)), 0)
        d = ImageDraw.Draw(tmp)
        if spacing > 0:
            cx = h * K * 0.3
            for ch in s:
                d.text((cx, h * K * 0.1), ch, fill=a, font=f)
                cx += d.textlength(ch, font=f) + spacing * K
        else:
            d.text((h * K * 0.3, h * K * 0.1), s, fill=a, font=f)
        box = tmp.getbbox()
        if not box:
            return
        tmp = tmp.crop(box)
        if stretch != 1.0:
            tmp = tmp.resize((tmp.width, int(tmp.height * stretch)), Image.LANCZOS)
        if rot != 0.0:
            tmp = tmp.rotate(rot, expand=True, resample=Image.BICUBIC)
        c = self.px(x, z)
        at = (int(c[0] - tmp.width / 2), int(c[1] - tmp.height / 2))
        self._m.paste(ImageChops.lighter(self._m.crop((at[0], at[1], at[0] + tmp.width, at[1] + tmp.height)), tmp), at)

    def blob(self, x, z, rx, rz, seed=0, rough=0.9, a=255, lump=0.6):
        """A puddle, a stain: a round patch with a ragged outline."""
        x0, z0 = self.px(x - rx * 1.5, z - rz * 1.5)
        x1, z1 = self.px(x + rx * 1.5, z + rz * 1.5)
        x0, z0, x1, z1 = max(0, int(x0)), max(0, int(z0)), min(BW, int(x1)), min(BH, int(z1))
        if x1 <= x0 or z1 <= z0:
            return
        n = self.noise(lump, 20 + seed)[z0:z1, x0:x1]
        c = self.px(x, z)
        yy, xx = np.mgrid[z0:z1, x0:x1].astype(np.float32)
        d = np.sqrt(((xx - c[0]) / (rx * K)) ** 2 + ((yy - c[1]) / (rz * K)) ** 2)
        v = np.clip(((1.0 - d) + (n - 0.5) * rough) / 0.05, 0.0, 1.0) * (a / 255.0)
        cur = np.asarray(self._m.crop((x0, z0, x1, z1)), np.float32) / 255.0
        self._m.paste(Image.fromarray((np.maximum(cur, v) * 255).astype(np.uint8), "L"), (x0, z0))

    def end(self, col, cov=1.0, water=0.0, glow=0.0, wear=None, soft=0.0, strength=1.0):
        m = self._m
        if soft > 0:
            m = m.filter(ImageFilter.GaussianBlur(soft * K))
        if wear is not None:
            m = ImageChops.multiply(m, wear)
        if strength != 1.0:
            m = m.point(lambda v: int(v * strength))
        self.art = Image.composite(Image.new("RGB", (BW, BH), c8(col)), self.art, m)
        for name, val in (("cov", cov), ("water", water), ("glow", glow)):
            if val is None:
                continue
            layer = getattr(self, name)
            setattr(self, name, Image.composite(Image.new("L", (BW, BH), int(val * 255)), layer, m))
        self._m = None
        self._d = None

    def save(self):
        os.makedirs(OUT, exist_ok=True)
        art = self.art.resize((W, H), Image.LANCZOS)
        k = Image.merge("RGB", (self.water, self.glow, self.cov)).resize((W, H), Image.LANCZOS)
        art.save(os.path.join(OUT, self.key + ".jpg"), quality=90)
        k.save(os.path.join(OUT, self.key + "_k.jpg"), quality=92)
        art.resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(OUT, self.key + "_m.jpg"), quality=88)
        k.resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(OUT, self.key + "_m_k.jpg"), quality=90)
        print("PLACE", self.key)


# ---------------------------------------------------------------- pieces more than one place uses

def arrow(p, x, z, length, width, up=True):
    """A lane arrow lying along z, its head toward the far side when `up`."""
    s = -1.0 if up else 1.0
    tip = z + s * length / 2
    neck = tip - s * length * 0.42
    tail = z - s * length / 2
    p.poly([(x, tip), (x + width / 2, neck), (x + width * 0.17, neck), (x + width * 0.17, tail), (x - width * 0.17, tail),
            (x - width * 0.17, neck), (x - width / 2, neck)])


def anchor(p, x, z, r):
    """An anchor, r from its middle to the tips of its arms."""
    w = r * 0.19
    p.ring(x, z - r * 0.78, r * 0.17, w * 0.8)
    p.line([(x, z - r * 0.6), (x, z + r * 0.78)], w, round_ends=False)
    p.line([(x - r * 0.42, z - r * 0.36), (x + r * 0.42, z - r * 0.36)], w)
    p.arc(x, z + r * 0.1, r * 0.68, 20, 160, w)
    for sx in (-1, 1):
        ax = x + sx * r * 0.68 * math.cos(math.radians(20))
        az = z + r * 0.1 + r * 0.68 * math.sin(math.radians(20))
        p.poly([(ax - sx * r * 0.2, az + r * 0.06), (ax + sx * r * 0.18, az + r * 0.02), (ax + sx * r * 0.05, az - r * 0.34)])


def cracks(p, n, length, seed, w=0.012):
    rng = random.Random(seed)
    for _ in range(n):
        x, z = rng.uniform(-7.5, 7.5), rng.uniform(-4.8, 4.8)
        a = rng.uniform(0, math.tau)
        pts = [(x, z)]
        for _ in range(int(length / 0.12)):
            a += rng.uniform(-0.55, 0.55)
            x += math.cos(a) * 0.12
            z += math.sin(a) * 0.12
            pts.append((x, z))
        p.line(pts, w, round_ends=False)


# ---------------------------------------------------------------- the places

def pier(p):
    """Domino Pier: a jetty at dusk. Painted safety edges, a worn centre line with an anchor,
    berth numbers, iron plates where the posts stand, damp boards and a few puddles of evening sky."""
    white = (0.86, 0.82, 0.72)
    # damp, darker boards: along the edges and in a few patches
    p.begin()
    for sx in (-1, 1):
        p.rect(sx * 5.55, -5.0, sx * 6.4, 5.0)
    p.end((0.1, 0.08, 0.07), cov=0.34, soft=0.3)
    p.begin()
    for i, (x, z, rx, rz) in enumerate([(-3.4, 0.2, 1.3, 0.5), (4.6, -3.2, 1.1, 0.7), (1.2, 3.3, 1.6, 0.45), (-5.0, 3.0, 0.9, 0.8), (3.0, -0.1, 0.9, 0.35)]):
        p.blob(x, z, rx, rz, seed=i)
    p.end((0.12, 0.1, 0.09), cov=0.3, soft=0.08)
    # the painted edge of the jetty: yellow, mostly worn off
    p.begin()
    for sx in (-1, 1):
        p.rect(sx * 5.98, -5.0, sx * 6.14, 5.0)
    p.end((0.84, 0.62, 0.16), cov=0.85, wear=p.wear_mask(0.3, 0.35, 1))
    # the line between the two sides, and the berth's anchor in a ring where it would cross
    p.begin()
    p.rect(-4.5, -0.035, -0.62, 0.035)
    p.rect(0.62, -0.035, 4.5, 0.035)
    anchor(p, 0, 0, 0.42)
    p.text("07", -5.1, 0.0, 0.5)
    p.text("07", 5.1, 0.0, 0.5)
    p.end(white, cov=0.86, wear=p.wear_mask(0.1, 0.25, 2, left=0.45))
    # iron plates bolted down where the mooring posts stand
    p.begin()
    for sx in (-1, 1):
        for z in (-3.6, -1.2, 1.2, 3.6):
            p.rrect(sx * 5.86 - 0.13, z - 0.2, sx * 5.86 + 0.13, z + 0.2, 0.03)
    p.end((0.16, 0.15, 0.15), cov=0.92)
    p.begin()
    for sx in (-1, 1):
        for z in (-3.6, -1.2, 1.2, 3.6):
            for bx in (-0.08, 0.08):
                for bz in (-0.14, 0.14):
                    p.circle(sx * 5.86 + bx, z + bz, 0.022)
    p.end((0.42, 0.4, 0.38), cov=0.95)
    # puddles holding the evening sky
    p.begin()
    for i, (x, z, rx, rz) in enumerate([(4.7, -3.3, 0.36, 0.18), (-5.0, 3.1, 0.28, 0.2)]):
        p.blob(x, z, rx, rz, seed=10 + i, rough=0.7, lump=0.3)
    p.end((0.3, 0.2, 0.15), cov=0.0, water=0.55, soft=0.03)


def battlecity(p):
    """Battle City: a street crossing at night. Zebra bars across the middle, edge lines, a lane
    arrow, a speed mark, a manhole, patched tar, drains at the kerb, puddles with the neon in them."""
    white = (0.6, 0.6, 0.57)
    yellow = (0.66, 0.5, 0.1)
    # repairs: squares of newer, darker tar, and older paler ones
    rng = random.Random(4)
    p.begin()
    for (x, z, w, h) in [(-3.3, -3.3, 1.9, 0.9), (2.2, 3.2, 2.6, 0.8), (5.0, 0.9, 1.0, 1.5), (-0.6, 0.0, 1.5, 0.7)]:
        p.rrect(x - w / 2, z - h / 2, x + w / 2, z + h / 2, 0.04)
    p.end((0.05, 0.05, 0.058), cov=0.6)
    p.begin()
    for (x, z, w, h) in [(3.4, -3.4, 1.4, 1.1), (-4.6, 3.1, 1.3, 1.0)]:
        p.rrect(x - w / 2, z - h / 2, x + w / 2, z + h / 2, 0.04)
    p.end((0.2, 0.2, 0.21), cov=0.4)
    p.begin()
    cracks(p, 16, 2.0, 5)
    p.end((0.02, 0.02, 0.025), cov=0.75)
    # light spilling from the shop windows and the lamps along both kerbs, warm; the signs' colours further in
    for (x, z, rx, rz, col, g) in [(-6.6, -3.0, 2.6, 1.8, (1.0, 0.74, 0.42), 0.34), (6.6, 3.0, 2.6, 1.8, (1.0, 0.74, 0.42), 0.34),
                                   (6.8, -1.6, 2.4, 1.5, (1.0, 0.25, 0.6), 0.3), (-6.8, 1.4, 2.4, 1.5, (0.2, 0.8, 1.0), 0.3)]:
        p.begin()
        p.ellipse(x, z, rx, rz)
        p.end(col, cov=0.0, glow=g, soft=0.7, strength=1.0)
    # the crossing: bars across the road, on the line between the two sides
    wear = p.wear_mask(0.07, 0.7, 3, fine=0.5, left=0.6)
    p.begin()
    x = -5.67
    while x < 5.7:
        p.rect(x - 0.2, -0.4, x + 0.2, 0.4)
        x += 0.81
    p.end(white, cov=0.86, wear=wear)
    # edge lines along both kerbs, broken at the crossing
    p.begin()
    for sx in (-1, 1):
        p.rect(sx * 5.86, -5.0, sx * 5.93, -0.62)
        p.rect(sx * 5.86, 0.62, sx * 5.93, 5.0)
    p.end(white, cov=0.8, wear=p.wear_mask(0.15, 0.3, 4))
    # no-waiting paint on the kerb side
    p.begin()
    for sx in (-1, 1):
        z = -4.9
        while z < 4.9:
            p.rect(sx * 6.1, z, sx * 6.22, z + 0.5)
            z += 0.9
    p.end(yellow, cov=0.8, wear=p.wear_mask(0.24, 0.3, 6))
    # a lane arrow (near left), a speed mark (far left)
    p.begin()
    arrow(p, -5.07, 1.72, 1.7, 0.5, up=True)
    p.text("30", -5.07, -2.38, 0.5, stretch=1.8)
    p.end(white, cov=0.86, wear=p.wear_mask(0.08, 0.25, 7, left=0.5))
    # drains in the gutter
    for (x, z) in [(5.72, 3.2), (-5.72, -3.2)]:
        p.begin()
        p.rrect(x - 0.13, z - 0.3, x + 0.13, z + 0.3, 0.02)
        p.end((0.03, 0.03, 0.035), cov=0.95)
        p.begin()
        for i in range(6):
            zz = z - 0.25 + i * 0.1
            p.rect(x - 0.1, zz - 0.016, x + 0.1, zz + 0.016)
        p.end((0.2, 0.2, 0.22), cov=0.95)
    # the manhole (near right): an iron lid with a ring and a grid of studs
    mx, mz = 5.07, 2.38
    p.begin()
    p.circle(mx, mz, 0.4)
    p.end((0.04, 0.04, 0.045), cov=0.95)
    p.begin()
    p.circle(mx, mz, 0.36)
    p.end((0.17, 0.16, 0.16), cov=0.97)
    p.begin()
    p.ring(mx, mz, 0.3, 0.025)
    p.ring(mx, mz, 0.12, 0.02)
    for i in range(12):
        a = i * math.tau / 12
        p.line([(mx + math.cos(a) * 0.14, mz + math.sin(a) * 0.14), (mx + math.cos(a) * 0.28, mz + math.sin(a) * 0.28)], 0.02, round_ends=False)
    p.end((0.3, 0.29, 0.28), cov=0.97)
    # puddles in the gutters and one on the crossing, each with a streak of the signs in it
    spots = [(-5.35, -0.35, 0.6, 0.34, (1.0, 0.25, 0.6)), (5.3, 3.55, 0.55, 0.22, (0.2, 0.8, 1.0)), (1.9, 0.1, 0.5, 0.22, (1.0, 0.7, 0.3)),
             (-5.5, 3.5, 0.45, 0.25, (0.2, 0.8, 1.0)), (5.45, -3.3, 0.5, 0.3, (1.0, 0.25, 0.6))]
    for i, (x, z, rx, rz, neon) in enumerate(spots):
        p.begin()
        p.blob(x, z, rx, rz, seed=30 + i, rough=0.8, lump=0.3)
        mask = p._m.copy()
        p.end((0.06, 0.065, 0.1), cov=0.0, water=0.9, soft=0.01)
        # the sign's light lying in it: a soft streak, only where the water is
        p.begin()
        p.ellipse(x + rx * 0.1, z, rx * 0.5, rz * 0.55)
        p._m = ImageChops.multiply(p._m.filter(ImageFilter.GaussianBlur(0.1 * K)), mask)
        p.end(neon, cov=None, water=None, glow=0.22, strength=0.7)


PLACES = {"pier": pier, "battlecity": battlecity}

if __name__ == "__main__":
    keys = sys.argv[1:] or list(PLACES.keys())
    for i, key in enumerate(keys):
        pl = Place(key, seed=11 + i)
        PLACES[key](pl)
        pl.save()
