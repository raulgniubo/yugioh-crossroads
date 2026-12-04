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
        # (three noise pictures serve every blob: each reads its own window of one of them)
        full = self.noise(lump, 20 + seed % 3)
        rows = (np.arange(z0, z1) + seed * 613) % BH
        cols = (np.arange(x0, x1) + seed * 977) % BW
        n = full[np.ix_(rows, cols)]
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


def star(p, x, z, r_out, r_in, n, rot=0.0, sx=1.0, sz=1.0):
    pts = []
    for i in range(n * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + i * math.pi / n
        pts.append((x + math.sin(a) * r * sx, z - math.cos(a) * r * sz))
    p.poly(pts)


def frame(p, hx, hz, w):
    p.rect(-hx - w / 2, -hz - w / 2, hx + w / 2, -hz + w / 2)
    p.rect(-hx - w / 2, hz - w / 2, hx + w / 2, hz + w / 2)
    p.rect(-hx - w / 2, -hz, -hx + w / 2, hz)
    p.rect(hx - w / 2, -hz, hx + w / 2, hz)


def chevron(p, x, z, size, w, direction=1.0):
    """A '>' (direction 1) or '<' (-1) lying along x."""
    d = direction
    p.line([(x - d * size * 0.5, z - size), (x + d * size * 0.5, z), (x - d * size * 0.5, z + size)], w, round_ends=False)


# Gaps between the zones, where lines can run without a card ever lying on them.
GAP_X = [0.65, 1.95, 3.44]      # between the columns (and their mirror images)
GAP_Z = 1.7                     # between the monster row and the Spell & Trap row


def kaibacorp(p):
    """Kaiba Corp's arena: a steel deck threaded with lines of light. One conduit runs between
    the two sides to a projector ring in the middle and branches through every gap between the
    zones; hazard paint down both edges, vents, floor lamps, the company's name underfoot."""
    cyan = (0.35, 0.85, 1.0)
    # plates: a darker runway down the middle, bolted panels at the ends
    p.begin()
    p.rect(-6.0, -0.5, 6.0, 0.5)
    for sx in (-1, 1):
        p.rrect(sx * 4.72, -3.5, sx * 5.5, 3.5, 0.03)
    p.end((0.03, 0.05, 0.11), cov=0.55)
    p.begin()
    for sx in (-1, 1):
        for z in (-3.38, -1.7, 0.0, 1.7, 3.38):
            for dx in (4.8, 5.42):
                p.circle(sx * dx, z + 0.36, 0.022)
                p.circle(sx * dx, z - 0.36, 0.022)
    p.end((0.3, 0.4, 0.55), cov=0.9)
    # the light under the floor, soft and wide, where the conduits run
    p.begin()
    p.rect(-5.6, -0.16, 5.6, 0.16)
    for gx in GAP_X:
        for sx in (-1, 1):
            p.rect(sx * gx - 0.1, -3.2, sx * gx + 0.1, 3.2)
    for sz in (-1, 1):
        p.rect(-3.44, sz * GAP_Z - 0.1, 3.44, sz * GAP_Z + 0.1)
    p.end(cyan, cov=0.0, glow=0.3, soft=0.09)
    # the conduits themselves
    p.begin()
    p.rect(-5.6, -0.028, -0.5, 0.028)
    p.rect(0.5, -0.028, 5.6, 0.028)
    for gx in GAP_X:
        for sx in (-1, 1):
            p.rect(sx * gx - 0.016, -3.2, sx * gx + 0.016, 3.2)
    for sz in (-1, 1):
        p.rect(-3.44, sz * GAP_Z - 0.016, 3.44, sz * GAP_Z + 0.016)
    p.end(cyan, cov=0.9, glow=0.95)
    p.begin()
    for gx in GAP_X:
        for sx in (-1, 1):
            for z in (-3.2, -GAP_Z, 0.0, GAP_Z, 3.2):
                p.circle(sx * gx, z, 0.055)
    p.end((0.8, 0.97, 1.0), cov=1.0, glow=1.0)
    # the projector ring in the middle
    p.begin()
    p.circle(0, 0, 0.46)
    p.end((0.02, 0.04, 0.09), cov=0.9)
    p.begin()
    p.ring(0, 0, 0.42, 0.035)
    for i in range(8):
        a0 = i * 45 + 6
        p.arc(0, 0, 0.3, a0, a0 + 33, 0.05)
    p.circle(0, 0, 0.12)
    p.end(cyan, cov=1.0, glow=1.0)
    p.begin()
    p.circle(0, 0, 0.06)
    p.end((1.0, 1.0, 1.0), cov=1.0, glow=1.0)
    # hazard paint down both edges
    p.begin()
    for sx in (-1, 1):
        p.rect(sx * 5.62, -3.7, sx * 5.96, 3.7)
    p.end((0.04, 0.04, 0.05), cov=0.92)
    p.begin()
    for sx in (-1, 1):
        z = -3.9
        while z < 3.9:
            p.poly([(sx * 5.62, z), (sx * 5.96, z + 0.3), (sx * 5.96, z + 0.52), (sx * 5.62, z + 0.22)])
            z += 0.46
    p.end((0.9, 0.7, 0.1), cov=0.9, wear=p.wear_mask(0.12, 0.3, 3, left=0.5))
    # vents, floor lamps
    for (x, z) in [(5.07, 2.35), (-5.07, -2.35)]:
        p.begin()
        p.rrect(x - 0.3, z - 0.36, x + 0.3, z + 0.36, 0.04)
        p.end((0.015, 0.02, 0.04), cov=0.96)
        p.begin()
        for i in range(7):
            zz = z - 0.3 + i * 0.1
            p.rect(x - 0.24, zz - 0.018, x + 0.24, zz + 0.018)
        p.end((0.2, 0.28, 0.42), cov=0.96)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.begin()
            p.rrect(sx * 5.2 - 0.2, sz * 3.56 - 0.07, sx * 5.2 + 0.2, sz * 3.56 + 0.07, 0.03)
            p.end((0.85, 0.95, 1.0), cov=1.0, glow=0.9)
            p.begin()
            p.ellipse(sx * 5.2, sz * 3.56, 0.8, 0.5)
            p.end((0.5, 0.8, 1.0), cov=None, glow=0.22, soft=0.2, strength=0.6)
    # lettering
    p.begin()
    p.text("KAIBA CORP", 0, 3.4, 0.4, spacing=0.14)
    p.text("SOLID VISION SYSTEM", 0, -3.38, 0.2, spacing=0.1)
    p.text("01", -5.1, 1.7, 0.6)
    p.text("02", 5.1, -1.7, 0.6)
    p.end((0.55, 0.75, 1.0), cov=0.85, wear=p.wear_mask(0.06, 0.4, 5, left=0.6))


def crossroads(p):
    """Crossroads: where the four roads meet. Each quarter of the field is paved the way one of
    the four cities paves (sandstone, red brick, asphalt, lit tiles); the roads between them are
    lines of light that run out to the four edges from a compass in the middle."""
    gold, red, ice, pink = (1.0, 0.78, 0.3), (1.0, 0.36, 0.3), (0.45, 0.9, 1.0), (1.0, 0.45, 0.85)
    # NW sandstone blocks
    p.begin()
    p.rect(-6.0, -3.8, 0.0, 0.0)
    p.end((0.36, 0.3, 0.2), cov=0.5)
    p.begin()
    for r in range(8):
        z = -3.8 + r * 0.5
        p.rect(-6.0, z - 0.012, 0.0, z + 0.012)
        x = -6.0 + (0.5 if r % 2 else 0.0)
        while x < 0.0:
            p.rect(x - 0.012, z, x + 0.012, z + 0.5)
            x += 1.0
    p.end((0.14, 0.11, 0.07), cov=0.7)
    # NE red brick
    p.begin()
    p.rect(0.0, -3.8, 6.0, 0.0)
    p.end((0.33, 0.13, 0.11), cov=0.52)
    p.begin()
    for r in range(16):
        z = -3.8 + r * 0.25
        p.rect(0.0, z - 0.01, 6.0, z + 0.01)
        x = (0.25 if r % 2 else 0.0)
        while x < 6.0:
            p.rect(x - 0.01, z, x + 0.01, z + 0.25)
            x += 0.5
    p.end((0.12, 0.05, 0.05), cov=0.7)
    # SW asphalt with a worn lane dash
    p.begin()
    p.rect(-6.0, 0.0, 0.0, 3.8)
    p.end((0.07, 0.075, 0.09), cov=0.6)
    p.begin()
    x = -5.6
    while x < -0.6:
        p.rect(x, GAP_Z - 0.04, x + 0.6, GAP_Z + 0.04)
        x += 1.3
    p.end((0.6, 0.6, 0.56), cov=0.7, wear=p.wear_mask(0.15, 0.3, 2, left=0.4))
    # SE lit tiles
    p.begin()
    p.rect(0.0, 0.0, 6.0, 3.8)
    p.end((0.1, 0.07, 0.17), cov=0.6)
    p.begin()
    k = 0
    for i in range(1, 9):
        x = i * 0.65
        p.rect(x - 0.012, 0.0, x + 0.012, 3.8)
    for i in range(1, 6):
        z = i * 0.65
        p.rect(0.0, z - 0.012, 6.0, z + 0.012)
    p.end(pink, cov=0.8, glow=0.5)
    # the four roads: light running out from the middle, each its own colour, arrowheads along it
    for (col, pts, dirs) in [(gold, [(-5.9, 0.0), (-0.55, 0.0)], (-1, 0)), (red, [(0.55, 0.0), (5.9, 0.0)], (1, 0)),
                             (ice, [(0.0, -3.75), (0.0, -0.5)], (0, -1)), (pink, [(0.0, 0.5), (0.0, 3.75)], (0, 1))]:
        p.begin()
        p.line(pts, 0.22, round_ends=False)
        p.end(col, cov=0.0, glow=0.28, soft=0.1)
        p.begin()
        p.line(pts, 0.05, round_ends=False)
        p.end(col, cov=0.95, glow=0.95)
    p.begin()
    for x in (-4.6, -3.4, -2.2, -1.2):
        chevron(p, x, 0.0, 0.2, 0.05, -1.0)
    p.end(gold, cov=0.95, glow=0.9)
    p.begin()
    for x in (1.2, 2.2, 3.4, 4.6):
        chevron(p, x, 0.0, 0.2, 0.05, 1.0)
    p.end(red, cov=0.95, glow=0.9)
    # the compass where they meet
    p.begin()
    p.circle(0, 0, 0.5)
    p.end((0.03, 0.04, 0.07), cov=0.92)
    p.begin()
    p.ring(0, 0, 0.45, 0.03)
    star(p, 0, 0, 0.43, 0.1, 4)
    p.end((0.9, 0.95, 1.0), cov=1.0, glow=0.8)
    p.begin()
    star(p, 0, 0, 0.24, 0.07, 4, rot=math.pi / 4)
    p.end((0.5, 0.65, 0.8), cov=1.0, glow=0.4)
    for (col, a0) in [(ice, 225), (red, 315), (pink, 45), (gold, 135)]:
        p.begin()
        p.arc(0, 0, 0.36, a0 + 8, a0 + 82, 0.04)
        p.end(col, cov=1.0, glow=0.9)


def academy(p):
    """Duel Academy's arena: a varnished court. White lines, a wide centre circle, the school's
    shield in its three dorm colours where the two sides meet, its name along both ends."""
    white = (0.93, 0.9, 0.82)
    redc, yel, blu = (0.78, 0.13, 0.12), (0.93, 0.72, 0.14), (0.14, 0.33, 0.8)
    # scuffs from years of shoes
    p.begin()
    rng = random.Random(8)
    for _ in range(26):
        x, z = rng.uniform(-5.6, 5.6), rng.uniform(-3.6, 3.6)
        a = rng.uniform(-0.5, 0.5)
        l = rng.uniform(0.3, 0.9)
        p.line([(x, z), (x + math.cos(a) * l, z + math.sin(a) * l)], 0.035)
    p.end((0.2, 0.12, 0.06), cov=0.22, soft=0.02)
    # the key at each end, tinted like a court's
    p.begin()
    for sx in (-1, 1):
        p.rect(sx * 4.66, -3.62, sx * 5.82, 3.62)
    p.end((0.5, 0.2, 0.1), cov=0.3)
    wear = p.wear_mask(0.04, 0.6, 4, fine=0.2, left=0.8)
    p.begin()
    frame(p, 5.82, 3.62, 0.06)
    p.rect(-5.82, -0.03, -0.6, 0.03)
    p.rect(0.6, -0.03, 5.82, 0.03)
    p.ring(0, 0, 1.95, 0.06)
    for sx in (-1, 1):
        p.rect(sx * 4.66 - 0.03, -3.62, sx * 4.66 + 0.03, 3.62)
    p.end(white, cov=0.9, wear=wear)
    # dorm colours: three stripes inside each side line
    for i, col in enumerate((redc, yel, blu)):
        p.begin()
        for sx in (-1, 1):
            x = sx * (5.96 + i * 0.1)
            p.rect(x - 0.045, -3.7, x + 0.045, 3.7)
        p.end(col, cov=0.9, wear=wear)
    # the shield
    def shield(r):
        return [(-r * 0.8, -r), (r * 0.8, -r), (r * 0.8, r * 0.1), (0.0, r), (-r * 0.8, r * 0.1)]
    p.begin()
    p.poly(shield(0.5))
    p.end(white, cov=1.0)
    r = 0.43
    p.begin()
    p.poly([(-r * 0.8, -r), (-r * 0.27, -r), (-r * 0.27, r * 0.7), (-r * 0.8, r * 0.1)])
    p.end(redc, cov=1.0)
    p.begin()
    p.poly([(-r * 0.27, -r), (r * 0.27, -r), (r * 0.27, r * 0.7), (0.0, r), (-r * 0.27, r * 0.7)])
    p.end(yel, cov=1.0)
    p.begin()
    p.poly([(r * 0.27, -r), (r * 0.8, -r), (r * 0.8, r * 0.1), (r * 0.27, r * 0.7)])
    p.end(blu, cov=1.0)
    p.begin()
    star(p, 0, -0.05, 0.17, 0.07, 5)
    p.end(white, cov=1.0)
    # the name along both ends
    p.begin()
    p.text("DUEL ACADEMY", 0, 3.28, 0.5, spacing=0.16)
    p.text("DUEL ACADEMY", 0, -3.28, 0.5, spacing=0.16)
    p.end((0.36, 0.07, 0.05), cov=0.92, wear=wear)


def bluehall(p):
    """The Blue Dorm's hall: marble with gold let into it. A royal blue runner between the two
    sides, a gold rosette on it, a gold frame round the field, the chandelier's light over all."""
    gold = (0.82, 0.62, 0.24)
    gold_hi = (1.0, 0.86, 0.5)
    blue = (0.05, 0.1, 0.36)
    # the chandelier's pool of light
    p.begin()
    p.ellipse(0, 0, 4.6, 2.9)
    p.end((1.0, 0.86, 0.6), cov=0.0, glow=0.16, soft=1.0)
    # gold frame, a thinner line inside it, a diamond at each corner and midway along each side
    p.begin()
    frame(p, 5.84, 3.62, 0.07)
    frame(p, 5.68, 3.46, 0.02)
    for sx in (-1, 1):
        for sz in (-1, 1):
            star(p, sx * 5.84, sz * 3.62, 0.22, 0.22, 2)
        star(p, sx * 5.84, 0.0, 0.2, 0.2, 2)
    p.end(gold, cov=0.97)
    # between the two sides: no carpet laid over the floor, the floor itself. A band of blue stone
    # let into the marble from wall to wall, pale veins in it, a gold line down each edge.
    p.begin()
    p.rect(-8.0, -0.3, 8.0, 0.3)
    p.end((0.2, 0.34, 0.66), cov=0.88)
    rng = random.Random(7)
    p.begin()
    for _ in range(46):
        x, z = rng.uniform(-8.0, 8.0), rng.uniform(-0.26, 0.26)
        a = rng.uniform(-0.5, 0.5)
        pts = [(x, z)]
        for _ in range(rng.randint(4, 10)):
            a += rng.uniform(-0.5, 0.5)
            x += math.cos(a) * 0.12
            z = max(-0.27, min(0.27, z + math.sin(a) * 0.05))
            pts.append((x, z))
        p.line(pts, 0.012, round_ends=False)
    p.end((0.6, 0.72, 0.92), cov=0.5, soft=0.006)
    p.begin()
    for z in (-0.3, 0.3):
        p.rect(-8.0, z - 0.022, 8.0, z + 0.022)
    p.end(gold, cov=0.97)
    # the rosette where they meet: gold and blue stone, the size of a card
    p.begin()
    p.circle(0, 0, 0.5)
    p.end(gold, cov=1.0)
    p.begin()
    p.circle(0, 0, 0.455)
    p.end((0.93, 0.94, 0.97), cov=1.0)
    p.begin()
    p.circle(0, 0, 0.4)
    p.end((0.12, 0.22, 0.52), cov=1.0)
    p.begin()
    star(p, 0, 0, 0.38, 0.15, 8)
    p.end(gold_hi, cov=1.0, glow=0.1)
    p.begin()
    p.circle(0, 0, 0.09)
    p.end((0.93, 0.94, 0.97), cov=1.0)
    # gold stars let into the marble in the corners no card goes
    p.begin()
    for (x, z) in [(5.07, 2.35), (5.07, -1.7), (-5.07, -2.35), (-5.07, 1.7)]:
        star(p, x, z, 0.34, 0.13, 8)
        p.ring(x, z, 0.42, 0.025)
    p.end(gold, cov=0.95)


def arrow_x(p, x, z, length, width, right=True):
    """A lane arrow lying along x."""
    s = 1.0 if right else -1.0
    tip = x + s * length / 2
    neck = tip - s * length * 0.42
    tail = x - s * length / 2
    p.poly([(tip, z), (neck, z + width / 2), (neck, z + width * 0.17), (tail, z + width * 0.17), (tail, z - width * 0.17),
            (neck, z - width * 0.17), (neck, z - width / 2)])


def heart(p, x, z, r):
    pts = []
    for i in range(48):
        t = i * math.tau / 48
        hx = 16 * math.sin(t) ** 3
        hz = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((x + hx / 17.0 * r, z + (hz - 1.5) / 17.0 * r))
    p.poly(pts)


def satellite(p):
    """Satellite: a scrap yard laid over an old rail yard. A disused track runs between the two
    sides, rusted plates patch the ground, tyre tracks cross it, oil stands in the hollows with
    the drum fires in it, and a fence throws its shadow across one corner."""
    rust = (0.3, 0.15, 0.08)
    # the fires' light from the four drums, reaching in from the sides
    for (x, z) in [(-8.0, -3.2), (8.0, 3.0), (-8.0, 3.8), (8.0, -3.9)]:
        p.begin()
        p.ellipse(x, z, 2.0, 1.5)
        p.end((1.0, 0.5, 0.15), cov=0.0, glow=0.16, soft=0.7)
    # tyre tracks: two pairs of ruts swinging across
    for (off, seed) in [(0.0, 1), (0.55, 1), (0.0, 2), (0.5, 2)]:
        rng = random.Random(seed)
        pts = []
        if seed == 1:
            for i in range(40):
                t = i / 39.0
                pts.append((-8.0 + 16.0 * t, -3.4 + off + 2.4 * math.sin(t * 2.6) + t * 4.8))
        else:
            for i in range(40):
                t = i / 39.0
                pts.append((7.6 - off - 3.6 * math.sin(t * 3.0), -5.0 + 10.0 * t))
        p.begin()
        p.line(pts, 0.16, round_ends=False)
        p.end((0.03, 0.025, 0.02), cov=0.45, soft=0.015, wear=p.wear_mask(0.2, 0.3, 4 + seed, left=0.4))
    # steel plates welded over holes
    for i, (x, z, w, h, rot) in enumerate([(-5.07, 1.7, 0.86, 1.5, 0.0), (5.05, 2.3, 0.86, 1.0, 0.0), (2.4, -3.42, 2.2, 0.6, 0.0), (-2.0, 3.42, 2.6, 0.6, 0.0)]):
        p.begin()
        p.rrect(x - w / 2 - 0.03, z - h / 2 - 0.03, x + w / 2 + 0.03, z + h / 2 + 0.03, 0.03)
        p.end((0.03, 0.02, 0.02), cov=0.9)
        p.begin()
        p.rrect(x - w / 2, z - h / 2, x + w / 2, z + h / 2, 0.02)
        p.end(rust if i % 2 == 0 else (0.2, 0.2, 0.21), cov=0.92)
        p.begin()
        nx, nz = max(2, int(w / 0.3)), max(2, int(h / 0.3))
        for ix in range(nx + 1):
            for iz in range(nz + 1):
                if ix in (0, nx) or iz in (0, nz):
                    p.circle(x - w / 2 + 0.07 + ix * (w - 0.14) / nx, z - h / 2 + 0.07 + iz * (h - 0.14) / nz, 0.022)
        p.end((0.45, 0.36, 0.3), cov=0.95)
    # the old track between the two sides: sleepers, two rails, weeds and rust between
    p.begin()
    p.rect(-8.0, -0.46, 8.0, 0.46)
    p.end((0.1, 0.085, 0.07), cov=0.5, soft=0.04)
    p.begin()
    x = -7.9
    while x < 8.0:
        p.rrect(x - 0.09, -0.42, x + 0.09, 0.42, 0.015)
        x += 0.46
    p.end((0.3, 0.2, 0.12), cov=0.94, wear=p.wear_mask(0.1, 0.3, 8, left=0.6))
    p.begin()
    for z in (-0.24, 0.24):
        p.rect(-8.0, z - 0.04, 8.0, z + 0.04)
    p.end((0.2, 0.1, 0.06), cov=0.97)
    p.begin()
    for z in (-0.24, 0.24):
        p.rect(-8.0, z - 0.014, 8.0, z + 0.014)
    p.end((0.6, 0.56, 0.52), cov=0.97)
    # sprayed on the ground
    p.begin()
    p.text("SECTOR 9", 0, 3.42, 0.34, spacing=0.12)
    arrow(p, 5.07, -1.9, 1.3, 0.46, up=False)
    p.end((0.9, 0.42, 0.1), cov=0.8, soft=0.012, wear=p.wear_mask(0.12, 0.3, 9, left=0.45))
    # oil standing in the hollows, the fires in it
    for i, (x, z, rx, rz) in enumerate([(-5.4, 3.2, 0.55, 0.3), (3.5, -0.05, 0.5, 0.2), (5.5, -3.3, 0.5, 0.28), (-3.2, -3.5, 0.6, 0.2)]):
        p.begin()
        p.blob(x, z, rx, rz, seed=40 + i, rough=0.8, lump=0.3)
        mask = p._m.copy()
        p.end((0.03, 0.03, 0.05), cov=0.0, water=0.92, soft=0.01)
        p.begin()
        p.ellipse(x, z, rx * 0.5, rz * 0.5)
        p._m = ImageChops.multiply(p._m.filter(ImageFilter.GaussianBlur(0.1 * K)), mask)
        p.end((1.0, 0.5, 0.15), cov=None, water=None, glow=0.25, strength=0.7)
    # the fence's shadow across the near left corner
    p.begin()
    for i in range(46):
        o = -9.0 + i * 0.22
        p.line([(o, 5.0), (o + 3.4, 1.6)], 0.022, round_ends=False)
        p.line([(o + 3.4, 5.0), (o, 1.6)], 0.022, round_ends=False)
    clip = Image.new("L", (BW, BH), 0)
    ImageDraw.Draw(clip).polygon([p.px(-8.0, 1.2), p.px(-4.4, 5.0), p.px(-8.0, 5.0)], fill=255)
    p._m = ImageChops.multiply(p._m, clip)
    p.end((0.0, 0.0, 0.0), cov=0.4, soft=0.01)


def highway(p):
    """The night highway: the road runs from left to right. A double yellow line with studs
    between the two sides, lane dashes between the rows, arrows, a speed mark, the lane's name,
    skid marks, the lamps' pools of light."""
    white = (0.62, 0.62, 0.58)
    yellow = (0.72, 0.54, 0.1)
    for x in (-7.0, 0.0, 7.0):
        p.begin()
        p.ellipse(x, -4.6, 3.0, 1.6)
        p.ellipse(x + 3.5, 4.8, 3.0, 1.6)
        p.end((1.0, 0.78, 0.48), cov=0.0, glow=0.1, soft=0.8)
    # skid marks
    for (x0, z0, seed) in [(-6.5, -2.9, 1), (-6.3, -2.55, 1), (1.0, 2.9, 2), (1.2, 3.25, 2)]:
        pts = [(x0 + i * 0.25, z0 + 0.5 * math.sin(i * 0.11 + seed) + i * 0.02 * (1 if seed == 1 else -1)) for i in range(22)]
        p.begin()
        p.line(pts, 0.09)
        p.end((0.01, 0.01, 0.012), cov=0.6, soft=0.02, wear=p.wear_mask(0.3, 0.2, seed, left=0.3))
    # expansion joints across the deck
    p.begin()
    for x in (-6.35, 6.35):
        p.rect(x - 0.05, -5.0, x + 0.05, 5.0)
    p.end((0.02, 0.02, 0.025), cov=0.9)
    p.begin()
    for x in (-6.35, 6.35):
        p.rect(x - 0.012, -5.0, x + 0.012, 5.0)
    p.end((0.3, 0.3, 0.32), cov=0.9)
    # the double yellow line between the two sides, studs along it
    p.begin()
    for z in (-0.09, 0.09):
        p.rect(-8.0, z - 0.035, 8.0, z + 0.035)
    p.end(yellow, cov=0.9, wear=p.wear_mask(0.06, 0.5, 3, left=0.6))
    p.begin()
    x = -7.6
    while x < 7.7:
        p.rrect(x - 0.06, -0.035, x + 0.06, 0.035, 0.015)
        x += 0.8
    p.end((1.0, 0.55, 0.12), cov=1.0, glow=0.9)
    # lane dashes between the rows and outside them
    p.begin()
    for z in (-GAP_Z, GAP_Z):
        x = -7.8
        while x < 7.8:
            p.rect(x, z - 0.04, x + 0.75, z + 0.04)
            x += 1.5
    for z in (-3.3, 3.3):
        p.rect(-8.0, z - 0.04, 8.0, z + 0.04)
    p.end(white, cov=0.88, wear=p.wear_mask(0.08, 0.4, 4, left=0.55))
    # arrows the way each carriageway runs, a speed mark, the lane's name
    p.begin()
    arrow_x(p, 5.07, -1.7, 0.8, 0.9, right=False)
    arrow_x(p, -5.07, 1.7, 0.8, 0.9, right=True)
    p.text("80", -5.07, -2.38, 0.5, stretch=1.7)
    p.text("DUEL LANE", 0, 3.72, 0.4, spacing=0.2)
    p.end(white, cov=0.88, wear=p.wear_mask(0.07, 0.3, 5, left=0.55))
    # chevrons where the lane was closed off, at both ends
    p.begin()
    for sx in (-1, 1):
        for i in range(3):
            chevron(p, sx * (6.75 + i * 0.36), 0.0, 0.5, 0.12, -sx)
    p.end((0.95, 0.45, 0.08), cov=0.9, glow=0.25, wear=p.wear_mask(0.08, 0.3, 6, left=0.6))


def heartland(p):
    """Heartland: the plaza under the tower. Rings of light round a heart in the middle, spokes
    running out between the tiles, a band of glass between the two sides, the city's name."""
    pink, gold, ice = (1.0, 0.42, 0.72), (1.0, 0.82, 0.3), (0.5, 0.9, 1.0)
    # confetti of pale tiles
    rng = random.Random(3)
    for col in ((1.0, 0.75, 0.85), (1.0, 0.92, 0.6), (0.75, 0.92, 1.0)):
        p.begin()
        for _ in range(26):
            x, z = rng.uniform(-7.6, 7.6), rng.uniform(-4.8, 4.8)
            star(p, x, z, rng.uniform(0.1, 0.2), rng.uniform(0.1, 0.2), 3, rot=rng.uniform(0, 3))
        p.end(col, cov=0.55)
    # spokes from the middle
    p.begin()
    for i in range(24):
        a = i * math.tau / 24 + math.tau / 48
        p.line([(math.cos(a) * 0.7, math.sin(a) * 0.7), (math.cos(a) * 9.0, math.sin(a) * 9.0)], 0.022, round_ends=False)
    p.end((0.9, 0.62, 0.12), cov=0.8, glow=0.2)
    # rings
    for (r, col) in [(2.02, (0.95, 0.25, 0.58)), (3.4, (0.92, 0.62, 0.08)), (4.75, (0.95, 0.25, 0.58)), (6.2, (0.15, 0.62, 0.85))]:
        p.begin()
        p.ring(0, 0, r, 0.2)
        p.end(col, cov=0.35, soft=0.05)
        p.begin()
        p.ring(0, 0, r, 0.07)
        p.end(col, cov=0.97, glow=0.3)
    # the glass band between the two sides
    p.begin()
    p.rect(-6.2, -0.4, 6.2, 0.4)
    p.end((0.96, 0.9, 0.95), cov=0.8)
    p.begin()
    p.rect(-6.2, -0.4, 6.2, -0.36)
    p.rect(-6.2, 0.36, 6.2, 0.4)
    x = -5.6
    while x < 5.7:
        if abs(x) > 0.8:
            heart(p, x, 0.0, 0.13)
        x += 0.8
    p.end(pink, cov=0.95, glow=0.5)
    # the heart
    p.begin()
    p.circle(0, 0, 0.5)
    p.end((1.0, 0.97, 0.98), cov=1.0)
    p.begin()
    p.ring(0, 0, 0.46, 0.04)
    p.end(gold, cov=1.0, glow=0.6)
    p.begin()
    heart(p, 0, 0.0, 0.34)
    p.end((1.0, 0.25, 0.55), cov=1.0, glow=0.75)
    # the name
    p.begin()
    p.text("HEARTLAND", 0, 3.42, 0.42, spacing=0.2)
    p.end((0.95, 0.3, 0.6), cov=0.95, glow=0.35)


def reddorm(p):
    """The Red Dorm's yard: a duel field the students marked out themselves. Lime lines none
    too straight, a path worn bare between the two sides, the dorm's name brushed on in red,
    petals off the cherry trees, the ash of last night's fire."""
    lime = (0.92, 0.9, 0.82)
    # the worn path between the two sides, running off both ways
    p.begin()
    for i in range(34):
        x = -8.2 + i * 0.5
        p.blob(x, 0.06 * math.sin(i * 1.3), 0.5, 0.36, seed=i, rough=0.5, lump=0.4)
    p.end((0.4, 0.29, 0.17), cov=0.82, soft=0.03)
    p.begin()
    for i in range(30):
        p.blob(-7.4 + i * 0.5 + 0.2 * math.sin(i), 0.1 * math.cos(i * 2.1), 0.28, 0.14, seed=60 + i, rough=0.6, lump=0.25)
    p.end((0.5, 0.38, 0.24), cov=0.7, soft=0.02)
    # lime lines, hand drawn
    rng = random.Random(5)
    def wobbly(a, b, n=24):
        pts = []
        for i in range(n + 1):
            t = i / n
            pts.append((a[0] + (b[0] - a[0]) * t + rng.uniform(-0.02, 0.02), a[1] + (b[1] - a[1]) * t + rng.uniform(-0.02, 0.02)))
        return pts
    p.begin()
    c = [(-5.85, -3.62), (5.85, -3.62), (5.85, 3.62), (-5.85, 3.62)]
    for i in range(4):
        p.line(wobbly(c[i], c[(i + 1) % 4]), 0.075)
    p.line(wobbly((-5.85, 0.0), (-0.55, 0.0)), 0.075)
    p.line(wobbly((0.55, 0.0), (5.85, 0.0)), 0.075)
    pts = [(math.cos(i * math.tau / 40) * 0.46, math.sin(i * math.tau / 40) * 0.46) for i in range(41)]
    p.line(pts, 0.07)
    p.end(lime, cov=0.85, soft=0.008, wear=p.wear_mask(0.14, 0.35, 2, left=0.35))
    # the dorm's mark in the ring: a red flame-like drop... no, plain: a red disc with a white R
    p.begin()
    p.circle(0, 0, 0.34)
    p.end((0.72, 0.12, 0.1), cov=0.9, wear=p.wear_mask(0.06, 0.3, 3, left=0.6))
    p.begin()
    p.text("R", 0.0, 0.0, 0.42)
    p.end(lime, cov=0.95)
    p.begin()
    p.text("RED DORM", 0, 3.28, 0.42, spacing=0.14)
    p.end(lime, cov=0.9, soft=0.008, wear=p.wear_mask(0.08, 0.3, 4, left=0.5))
    # petals
    for col in ((1.0, 0.72, 0.8), (1.0, 0.86, 0.9)):
        p.begin()
        for _ in range(240):
            x, z = rng.gauss(-4.5, 2.6), rng.gauss(-2.0, 2.2)
            if rng.random() < 0.35:
                x, z = rng.gauss(5.5, 1.8), rng.gauss(2.6, 1.6)
            p.ellipse(x, z, 0.035, 0.022)
        p.end(col, cov=0.9)
    # the fire's place by the near left corner: ash, a few embers
    fx, fz = -6.9, 2.3
    p.begin()
    p.blob(fx, fz, 0.6, 0.6, seed=90, rough=0.5, lump=0.3)
    p.end((0.1, 0.09, 0.085), cov=0.85, soft=0.04)
    p.begin()
    p.ellipse(fx, fz, 1.1, 0.95)
    p.end((1.0, 0.5, 0.15), cov=None, glow=0.2, soft=0.4, strength=0.8)


def path(p, seed, x0=-8.2, x1=8.2, col=(0.4, 0.29, 0.17), col2=(0.5, 0.38, 0.24)):
    """A footpath worn bare between the two sides."""
    n = int((x1 - x0) / 0.5) + 1
    p.begin()
    for i in range(n):
        p.blob(x0 + i * 0.5, 0.06 * math.sin(i * 1.3 + seed), 0.5, 0.36, seed=seed + i, rough=0.5, lump=0.4)
    p.end(col, cov=0.82, soft=0.03)
    p.begin()
    for i in range(n - 3):
        p.blob(x0 + 0.8 + i * 0.5 + 0.2 * math.sin(i), 0.1 * math.cos(i * 2.1), 0.28, 0.14, seed=seed + 60 + i, rough=0.6, lump=0.25)
    p.end(col2, cov=0.7, soft=0.02)


def flowers(p, rng, cols, n, where, r=0.04):
    for col in cols:
        p.begin()
        for _ in range(n):
            x, z = where(rng)
            p.circle(x, z, r * rng.uniform(0.7, 1.3))
        p.end(col, cov=0.95)


def campus(p):
    """The Academy's grounds: a paved walk between the two sides with the three dorms' colours
    set in a round stone where it meets the middle, chalk lines for the field, beds of flowers
    in red, yellow and blue down both sides."""
    stone, joint = (0.66, 0.63, 0.57), (0.36, 0.34, 0.3)
    redc, yel, blu = (0.8, 0.14, 0.12), (0.95, 0.75, 0.15), (0.16, 0.36, 0.85)
    chalk = (0.95, 0.94, 0.88)
    # the walk
    p.begin()
    p.rect(-8.0, -0.47, 8.0, 0.47)
    p.end(joint, cov=0.95)
    p.begin()
    x = -8.0
    row = 0
    while x < 8.0:
        for (z0, z1) in ((-0.43, -0.02), (0.02, 0.43)):
            p.rrect(x + 0.02 + (0.3 if z0 > 0 else 0.0), z0, x + 0.58 + (0.3 if z0 > 0 else 0.0), z1, 0.02)
        x += 0.6
    p.end(stone, cov=0.97)
    # chalk lines
    p.begin()
    frame(p, 5.84, 3.62, 0.06)
    p.end(chalk, cov=0.85, wear=p.wear_mask(0.1, 0.35, 2, left=0.45))
    # the round stone with the three colours
    p.begin()
    p.circle(0, 0, 0.5)
    p.end(joint, cov=1.0)
    p.begin()
    p.circle(0, 0, 0.46)
    p.end(stone, cov=1.0)
    for i, col in enumerate((redc, yel, blu)):
        a0 = -90 + i * 120
        p.begin()
        pts = [(0.0, 0.0)] + [(math.cos(math.radians(a0 + k * 10)) * 0.4, math.sin(math.radians(a0 + k * 10)) * 0.4) for k in range(13)]
        p.poly(pts)
        p.end(col, cov=1.0)
    p.begin()
    for i in range(3):
        a = math.radians(-90 + i * 120)
        p.line([(0, 0), (math.cos(a) * 0.41, math.sin(a) * 0.41)], 0.03, round_ends=False)
    p.ring(0, 0, 0.4, 0.03)
    star(p, 0, 0, 0.15, 0.065, 5)
    p.end(chalk, cov=1.0)
    # flower beds down both sides: soil, then flowers by dorm
    rng = random.Random(3)
    for sx in (-1, 1):
        p.begin()
        for (z0, z1) in ((-4.6, -0.75), (0.75, 4.6)):
            p.rrect(sx * 6.35, z0, sx * 7.05, z1, 0.12)
        p.end((0.2, 0.13, 0.08), cov=0.95)
        for i, col in enumerate((redc, yel, blu)):
            for half in (-1, 1):
                z0 = half * (0.85 + i * 1.25) if half > 0 else -(0.85 + (i + 1) * 1.25)
                flowers(p, rng, [col, tuple(min(1.0, c + 0.25) for c in col)], 34, lambda r, sx=sx, z0=z0: (sx * r.uniform(6.42, 6.98), r.uniform(z0 + 0.05, z0 + 1.2)), r=0.05)
        flowers(p, rng, [(0.2, 0.42, 0.14)], 60, lambda r, sx=sx: (sx * r.uniform(6.4, 7.0), r.choice((-1, 1)) * r.uniform(0.85, 4.5)), r=0.035)


def meadow(p):
    """The meadow: a clearing in the wood. A brook runs down the left with pebbles on its banks
    and a plank over it, a path is worn between the two sides to a ring of stones with clover in
    it, and flowers and toadstools grow where no one treads."""
    rng = random.Random(9)
    path(p, 3, x0=-5.9)
    # the brook
    def bx(z):
        return -7.05 + 0.32 * math.sin(z * 0.9) + 0.12 * math.sin(z * 2.3 + 1.0)
    pts = [(bx(-5.2 + i * 0.2), -5.2 + i * 0.2) for i in range(53)]
    p.begin()
    p.line(pts, 1.35)
    p.end((0.2, 0.15, 0.09), cov=0.9, soft=0.05)
    p.begin()
    p.line(pts, 1.0)
    p.end((0.3, 0.6, 0.7), cov=0.0, water=0.97, soft=0.04)
    p.begin()
    p.line(pts, 0.5)
    p.end((0.18, 0.42, 0.58), cov=None, water=None, soft=0.1, strength=0.8)
    for col in ((0.62, 0.6, 0.55), (0.45, 0.43, 0.4), (0.75, 0.72, 0.66)):
        p.begin()
        for _ in range(70):
            z = rng.uniform(-5.0, 5.0)
            x = bx(z) + rng.choice((-1, 1)) * rng.uniform(0.5, 0.72)
            p.ellipse(x, z, rng.uniform(0.03, 0.07), rng.uniform(0.025, 0.05))
        p.end(col, cov=0.97)
    # the plank over it, where the path meets the brook
    p.begin()
    for i in range(4):
        p.rrect(-7.95, -0.3 + i * 0.16, -6.15, -0.3 + i * 0.16 + 0.13, 0.02)
    p.end((0.45, 0.3, 0.17), cov=0.98)
    p.begin()
    for i in range(4):
        for x in (-7.82, -6.27):
            p.circle(x, -0.235 + i * 0.16, 0.018)
    p.end((0.15, 0.12, 0.1), cov=0.98)
    # the ring of stones, clover inside it
    p.begin()
    p.circle(0, 0, 0.5)
    p.end((0.28, 0.4, 0.14), cov=0.9, soft=0.04)
    for i in range(11):
        a = i * math.tau / 11
        g = 0.5 + 0.2 * ((i * 7) % 3) / 2.0
        p.begin()
        p.ellipse(math.cos(a) * 0.43, math.sin(a) * 0.43, 0.085, 0.07)
        p.end((g, g * 0.97, g * 0.9), cov=1.0)
    p.begin()
    for i in range(4):
        a = i * math.tau / 4 + math.pi / 4
        heart(p, math.cos(a) * 0.12, math.sin(a) * 0.12 - 0.01, 0.17)
    p.end((0.36, 0.62, 0.2), cov=1.0)
    p.begin()
    p.circle(0, 0, 0.035)
    p.end((0.2, 0.4, 0.12), cov=1.0)
    # flowers round the edges, toadstools in two corners
    def edge(r):
        if r.random() < 0.5:
            return (r.choice((-1, 1)) * r.uniform(5.6, 7.9), r.uniform(-4.9, 4.9))
        return (r.uniform(-6.0, 7.9), r.choice((-1, 1)) * r.uniform(3.6, 4.9))
    flowers(p, rng, [(0.98, 0.97, 0.9), (1.0, 0.85, 0.25), (0.7, 0.5, 0.95), (1.0, 0.6, 0.7)], 120, edge, r=0.04)
    flowers(p, rng, [(1.0, 0.8, 0.2)], 80, edge, r=0.017)


def volcano(p):
    """The caldera: a river of lava runs between the two sides with a crust of rock breaking up
    on it, pools of it stand at the edges, and something has clawed the rock."""
    lava, hot = (1.0, 0.42, 0.06), (1.0, 0.82, 0.3)
    # heat on the rock beside the river and round the pools
    p.begin()
    p.rect(-8.0, -0.8, 8.0, 0.8)
    for (x, z) in [(-7.0, -2.6), (7.1, 2.4), (-7.2, 3.3), (7.0, -3.4)]:
        p.ellipse(x, z, 1.6, 1.3)
    p.end((1.0, 0.35, 0.05), cov=0.0, glow=0.22, soft=0.35)
    # the river
    p.begin()
    for i in range(66):
        x = -8.2 + i * 0.25
        p.ellipse(x, 0.05 * math.sin(i * 0.9), 0.3, 0.34 + 0.05 * math.sin(i * 1.7))
    p.end((0.06, 0.04, 0.04), cov=0.95, soft=0.02)
    p.begin()
    for i in range(66):
        x = -8.2 + i * 0.25
        p.ellipse(x, 0.05 * math.sin(i * 0.9), 0.3, 0.26 + 0.05 * math.sin(i * 1.7))
    p.end(lava, cov=1.0, water=0.85, glow=0.75, soft=0.015)
    p.begin()
    for i in range(66):
        x = -8.2 + i * 0.25
        p.ellipse(x, 0.05 * math.sin(i * 0.9) + 0.03 * math.sin(i * 0.5), 0.3, 0.09)
    p.end(hot, cov=None, water=None, glow=0.95, soft=0.05, strength=0.85)
    # crust drifting on it
    rng = random.Random(2)
    p.begin()
    for i in range(22):
        x = -7.8 + i * 0.72 + rng.uniform(-0.2, 0.2)
        if abs(x) < 0.55:
            continue
        p.blob(x, rng.uniform(-0.14, 0.14), rng.uniform(0.12, 0.24), rng.uniform(0.07, 0.13), seed=i, rough=0.8, lump=0.15)
    p.end((0.07, 0.05, 0.05), cov=1.0, water=0.0, glow=0.0)
    # a stepping stone in the middle, a crack of fire across it
    p.begin()
    p.blob(0, 0, 0.5, 0.44, seed=77, rough=0.35, lump=0.3)
    p.end((0.11, 0.09, 0.09), cov=1.0, water=0.0, glow=0.0)
    p.begin()
    star(p, 0, 0, 0.36, 0.09, 4, rot=0.3)
    p.end(lava, cov=1.0, glow=0.9)
    p.begin()
    star(p, 0, 0, 0.2, 0.05, 4, rot=0.3)
    p.end(hot, cov=1.0, glow=1.0)
    # pools at the edges
    for i, (x, z, rx, rz) in enumerate([(-7.0, -2.6, 0.7, 0.55), (7.1, 2.4, 0.7, 0.5), (-7.2, 3.3, 0.5, 0.45), (7.0, -3.4, 0.6, 0.4)]):
        p.begin()
        p.blob(x, z, rx + 0.1, rz + 0.1, seed=50 + i, rough=0.6, lump=0.3)
        p.end((0.06, 0.04, 0.04), cov=0.95)
        p.begin()
        p.blob(x, z, rx, rz, seed=50 + i, rough=0.6, lump=0.3)
        p.end(lava, cov=1.0, water=0.85, glow=0.75, soft=0.015)
    # claw marks
    for (cx, cz, s) in [(5.07, -1.7, 1.0), (-5.07, 1.7, -1.0)]:
        p.begin()
        for k in (-1, 0, 1):
            pts = [(cx + k * 0.2 + 0.12 * s * math.sin(t * 2.4), cz - 0.6 + t * 1.2) for t in [i / 10 for i in range(11)]]
            p.line(pts, 0.085)
        p.end((0.03, 0.02, 0.02), cov=0.95)
        p.begin()
        for k in (-1, 0, 1):
            pts = [(cx + k * 0.2 + 0.12 * s * math.sin(t * 2.4), cz - 0.5 + t * 1.0) for t in [i / 10 for i in range(11)]]
            p.line(pts, 0.03)
        p.end(lava, cov=1.0, glow=0.8)


def snowflake(p, x, z, r, w):
    for i in range(6):
        a = i * math.tau / 6
        dx, dz = math.sin(a), -math.cos(a)
        p.line([(x, z), (x + dx * r, z + dz * r)], w)
        for t in (0.45, 0.72):
            bx, bz = x + dx * r * t, z + dz * r * t
            for sgn in (-1, 1):
                b = a + sgn * math.pi / 3.2
                p.line([(bx, bz), (bx + math.sin(b) * r * 0.26, bz - math.cos(b) * r * 0.26)], w * 0.8)


def peak(p):
    """The summit: a frozen tarn. A stream frozen solid between the two sides, cracks running
    out over the ice, drifts blown over the edges, a climber's tracks, a snowflake cut where the
    two sides meet."""
    snow, ice, deep = (0.95, 0.97, 1.0), (0.62, 0.82, 0.95), (0.16, 0.36, 0.56)
    # the frozen stream
    p.begin()
    for i in range(66):
        x = -8.2 + i * 0.25
        p.ellipse(x, 0.07 * math.sin(i * 0.7), 0.3, 0.4)
    p.end(deep, cov=0.92, soft=0.03)
    p.begin()
    for i in range(66):
        x = -8.2 + i * 0.25
        p.ellipse(x, 0.07 * math.sin(i * 0.7) + 0.05, 0.3, 0.16)
    p.end((0.3, 0.55, 0.75), cov=0.9, soft=0.07)
    # cracks over the ice
    rng = random.Random(6)
    p.begin()
    for (cx, cz) in [(-2.0, 0.1), (3.1, -0.1), (0.4, 2.0), (-3.6, -2.2), (4.4, 2.6)]:
        for _ in range(7):
            a = rng.uniform(0, math.tau)
            x, z = cx, cz
            pts = [(x, z)]
            for _ in range(rng.randint(8, 22)):
                a += rng.uniform(-0.45, 0.45)
                x += math.cos(a) * 0.15
                z += math.sin(a) * 0.15
                pts.append((x, z))
            p.line(pts, 0.014, round_ends=False)
    p.end((0.9, 0.97, 1.0), cov=0.75)
    # drifts over the edges and here and there on the ice
    p.begin()
    for i in range(30):
        x = -8.0 + i * 0.55
        p.blob(x, -4.1 + 0.3 * math.sin(i * 1.1), 0.6, 0.5, seed=i, rough=0.6, lump=0.4)
        p.blob(x, 4.2 + 0.3 * math.cos(i * 0.9), 0.6, 0.5, seed=40 + i, rough=0.6, lump=0.4)
    for i in range(20):
        z = -5.0 + i * 0.52
        p.blob(-6.5 + 0.3 * math.sin(i * 1.3), z, 0.55, 0.5, seed=80 + i, rough=0.6, lump=0.4)
        p.blob(6.5 + 0.3 * math.cos(i * 1.2), z, 0.55, 0.5, seed=110 + i, rough=0.6, lump=0.4)
    for i, (x, z) in enumerate([(-3.3, 3.3), (2.2, -3.4), (5.0, 0.2), (-5.0, -0.1)]):
        p.blob(x, z, 0.7, 0.24, seed=140 + i, rough=0.7, lump=0.3)
    p.end(snow, cov=0.96, soft=0.05)
    # tracks: someone walked in from the near left and up to the middle
    p.begin()
    for i in range(15):
        t = i / 14.0
        x = -7.6 + t * 2.3
        z = 4.6 - t * 3.9 + 0.2 * math.sin(t * 5.0)
        p.ellipse(x + (0.09 if i % 2 else -0.09), z, 0.055, 0.09)
    p.end((0.55, 0.68, 0.85), cov=0.9, soft=0.012)
    # the snowflake
    p.begin()
    p.circle(0, 0, 0.5)
    p.end(deep, cov=0.95, soft=0.02)
    p.begin()
    p.ring(0, 0, 0.47, 0.025)
    snowflake(p, 0, 0, 0.4, 0.04)
    p.end((0.92, 0.98, 1.0), cov=1.0, glow=0.3)


def glyph(p, x, z, s, k):
    """One of a handful of plain carved signs, picked by k."""
    k = k % 7
    if k == 0:
        p.ring(x, z, s * 0.3, s * 0.12)
    elif k == 1:
        p.line([(x - s * 0.35, z + s * 0.3), (x, z - s * 0.35), (x + s * 0.35, z + s * 0.3)], s * 0.12, round_ends=False)
    elif k == 2:
        for i in (-1, 0, 1):
            p.rect(x - s * 0.35, z + i * s * 0.28 - s * 0.06, x + s * 0.35, z + i * s * 0.28 + s * 0.06)
    elif k == 3:
        p.line([(x - s * 0.38, z - s * 0.2), (x - s * 0.13, z + s * 0.2), (x + s * 0.13, z - s * 0.2), (x + s * 0.38, z + s * 0.2)], s * 0.11, round_ends=False)
    elif k == 4:
        p.rect(x - s * 0.06, z - s * 0.38, x + s * 0.06, z + s * 0.38)
        p.circle(x, z - s * 0.2, s * 0.17)
    elif k == 5:
        p.poly([(x, z - s * 0.36), (x + s * 0.34, z + s * 0.3), (x - s * 0.34, z + s * 0.3)])
    else:
        p.arc(x, z + s * 0.1, s * 0.3, 180, 360, s * 0.12)
        p.circle(x, z + s * 0.2, s * 0.08)


def ruins(p):
    """The sunken ruins: a temple court the desert and the water have both come into. A carved
    band of signs between the two sides with a sun disc in the middle, water standing in the
    old channels down both sides, sand blown across the flags."""
    cut, gold, teal = (0.26, 0.18, 0.1), (0.88, 0.66, 0.2), (0.12, 0.5, 0.5)
    # the channels
    for sx in (-1, 1):
        p.begin()
        p.rect(sx * 6.2, -5.0, sx * 7.15, 5.0)
        p.end((0.4, 0.33, 0.22), cov=0.97)
        p.begin()
        p.rect(sx * 6.33, -5.0, sx * 7.02, 5.0)
        p.end(teal, cov=1.0, water=0.95)
        p.begin()
        z = -5.0
        while z < 5.0:
            p.rect(sx * 6.2, z - 0.012, sx * 6.33, z + 0.012)
            p.rect(sx * 7.02, z - 0.012, sx * 7.15, z + 0.012)
            z += 0.6
        p.end(cut, cov=0.8)
    rng = random.Random(4)
    p.begin()
    for _ in range(11):
        sx = rng.choice((-1, 1))
        p.circle(sx * rng.uniform(6.45, 6.9), rng.uniform(-4.6, 4.6), rng.uniform(0.07, 0.12))
    p.end((0.25, 0.5, 0.2), cov=1.0, water=0.0)
    # the carved band
    p.begin()
    p.rect(-6.0, -0.46, 6.0, 0.46)
    p.end((0.6, 0.5, 0.34), cov=0.6)
    p.begin()
    p.rect(-6.0, -0.46, 6.0, -0.41)
    p.rect(-6.0, 0.41, 6.0, 0.46)
    k = 0
    x = -5.6
    while x < 5.7:
        if abs(x) > 0.85:
            glyph(p, x, 0.0, 0.5, k * 3 + 1)
            p.rect(x + 0.33, -0.3, x + 0.36, 0.3)
        k += 1
        x += 0.7
    p.end(cut, cov=0.78, wear=p.wear_mask(0.08, 0.4, 3, left=0.5))
    # inlay left in a few of the signs
    p.begin()
    for x in (-4.9, -2.1, 2.1, 4.2):
        p.circle(x, 0.0, 0.05)
    p.end(teal, cov=1.0, glow=0.15)
    # the sun disc
    p.begin()
    p.circle(0, 0, 0.5)
    p.end(cut, cov=0.9)
    p.begin()
    star(p, 0, 0, 0.47, 0.3, 14)
    p.end(gold, cov=0.95, wear=p.wear_mask(0.1, 0.3, 5, left=0.6))
    p.begin()
    p.circle(0, 0, 0.26)
    p.end(cut, cov=0.95)
    p.begin()
    p.circle(0, 0, 0.21)
    p.end((1.0, 0.8, 0.3), cov=1.0, glow=0.15)
    # cartouches cut in the corners no card goes
    for i, (x, z) in enumerate([(5.07, 2.35), (5.07, -1.7), (-5.07, -2.35), (-5.07, 1.7)]):
        p.begin()
        p.rrect(x - 0.3, z - 0.52, x + 0.3, z + 0.52, 0.28)
        p.end(cut, cov=0.75)
        p.begin()
        p.rrect(x - 0.24, z - 0.46, x + 0.24, z + 0.46, 0.22)
        p.end((0.66, 0.56, 0.38), cov=0.9)
        p.begin()
        for j in range(3):
            glyph(p, x, z - 0.28 + j * 0.28, 0.26, i * 2 + j)
        p.end(cut, cov=0.85)
    # sand blown in
    p.begin()
    for i, (x, z, rx, rz) in enumerate([(-4.0, -3.7, 2.2, 0.7), (3.5, 3.9, 2.6, 0.7), (-5.6, 3.6, 1.2, 0.9), (5.4, -3.8, 1.3, 0.7), (1.5, -0.3, 0.9, 0.2), (-2.8, 0.3, 0.8, 0.18)]):
        p.blob(x, z, rx, rz, seed=60 + i, rough=0.7, lump=0.5)
    p.end((0.84, 0.72, 0.5), cov=0.85, soft=0.08)


def tide(p):
    """The shallows: a sandbar between the two sides with the foam's line round it, floats on a
    rope marking the field out, starfish and shells on the bottom, coral showing under the water."""
    sand = (0.86, 0.78, 0.6)
    rng = random.Random(12)
    # coral under the water along the edges
    for col in ((0.95, 0.45, 0.5), (1.0, 0.62, 0.3), (0.65, 0.4, 0.85)):
        p.begin()
        for i in range(9):
            if rng.random() < 0.5:
                x, z = rng.choice((-1, 1)) * rng.uniform(6.4, 7.8), rng.uniform(-4.8, 4.8)
            else:
                x, z = rng.uniform(-7.5, 7.5), rng.choice((-1, 1)) * rng.uniform(4.0, 4.9)
            p.blob(x, z, rng.uniform(0.25, 0.5), rng.uniform(0.2, 0.4), seed=rng.randint(0, 99), rough=1.1, lump=0.18)
        p.end(col, cov=0.6, soft=0.03)
    # deeper water down the left
    p.begin()
    p.line([(-7.6 + 0.3 * math.sin(i * 0.5), -5.2 + i * 0.4) for i in range(27)], 0.9)
    p.end((0.05, 0.3, 0.45), cov=0.5, soft=0.3)
    # the sandbar and its foam
    p.begin()
    for i in range(50):
        x = -6.1 + i * 0.25
        p.blob(x, 0.05 * math.sin(i * 0.8), 0.34, 0.46 + 0.05 * math.sin(i * 1.9), seed=i, rough=0.35, lump=0.4)
    bar = p._m.copy()
    p.end((1.0, 1.0, 1.0), cov=0.85, soft=0.02)
    p.begin()
    p._m = bar.filter(ImageFilter.MinFilter(int(0.05 * K) | 1))
    p.end(sand, cov=0.95, soft=0.03)
    p.begin()
    for _ in range(260):
        x, z = rng.uniform(-6.0, 6.0), rng.uniform(-0.3, 0.3)
        p.circle(x, z, 0.012)
    p.end((0.62, 0.54, 0.4), cov=0.8)
    # floats on a rope round the field
    p.begin()
    frame(p, 5.85, 3.62, 0.022)
    p.end((0.9, 0.86, 0.7), cov=0.9)
    pts = []
    x = -5.85
    while x <= 5.86:
        pts += [(x, -3.62), (x, 3.62)]
        x += 0.39
    z = -3.62 + 0.4
    while z < 3.62:
        pts += [(-5.85, z), (5.85, z)]
        z += 0.4
    for j, col in enumerate(((0.95, 0.25, 0.2), (0.97, 0.97, 0.95))):
        p.begin()
        for i, (x, z) in enumerate(pts):
            if (i // 2) % 2 == j:
                p.circle(x, z, 0.075)
        p.end(col, cov=1.0)
    # starfish and shells
    for (x, z, r, col, rot) in [(0.0, 0.0, 0.44, (0.98, 0.5, 0.2), 0.2), (5.1, 2.3, 0.3, (0.9, 0.3, 0.3), 0.9), (-5.1, -2.3, 0.28, (0.95, 0.6, 0.25), 0.4), (-5.0, 1.5, 0.2, (0.8, 0.35, 0.6), 1.3)]:
        p.begin()
        star(p, x, z, r, r * 0.42, 5, rot=rot)
        p.end(tuple(c * 0.6 for c in col), cov=1.0, soft=0.012)
        p.begin()
        star(p, x, z, r * 0.9, r * 0.34, 5, rot=rot)
        p.end(col, cov=1.0, soft=0.02)
        p.begin()
        for i in range(5):
            a = rot + i * math.tau / 5
            for t in (0.25, 0.45, 0.65):
                p.circle(x + math.sin(a) * r * t, z - math.cos(a) * r * t, r * 0.035)
        p.end((1.0, 0.9, 0.75), cov=1.0)
    for (x, z, r) in [(5.0, -1.4, 0.13), (5.25, -2.0, 0.1), (-5.2, 2.5, 0.12), (4.8, -2.5, 0.08)]:
        p.begin()
        p.ellipse(x, z, r, r * 0.8)
        p.end((0.98, 0.9, 0.85), cov=1.0)
        p.begin()
        for i in range(5):
            p.line([(x, z + r * 0.7), (x + (i - 2) * r * 0.4, z - r * 0.6)], r * 0.1, round_ends=False)
        p.end((0.85, 0.6, 0.6), cov=1.0)


def shadow(p):
    """The Shadow Realm: a circle drawn for a rite. Two rings with signs between them, two
    squares crossed inside, cracks of violet light, a black sun where the two sides meet."""
    vio, pale = (0.72, 0.3, 1.0), (0.9, 0.75, 1.0)
    # mist
    rng = random.Random(13)
    p.begin()
    for i in range(12):
        p.blob(rng.uniform(-7, 7), rng.uniform(-4.5, 4.5), rng.uniform(1.0, 2.0), rng.uniform(0.5, 0.9), seed=i, rough=1.0, lump=0.6)
    p.end((0.5, 0.3, 0.8), cov=0.0, glow=0.12, soft=0.3)
    # cracks
    for (w, g) in ((0.1, 0.25), (0.022, 0.9)):
        r2 = random.Random(21)
        p.begin()
        for i in range(9):
            a = i * math.tau / 9 + 0.3
            x, z = math.cos(a) * 0.6, math.sin(a) * 0.5
            pts = [(x, z)]
            for _ in range(r2.randint(14, 30)):
                a += r2.uniform(-0.4, 0.4)
                x += math.cos(a) * 0.2
                z += math.sin(a) * 0.2
                pts.append((x, z))
            p.line(pts, w, round_ends=False)
        p.end(vio, cov=0.0 if w > 0.05 else 0.9, glow=g, soft=0.05 if w > 0.05 else 0.0)
    # the circle
    for (r, w) in [(3.42, 0.05), (2.95, 0.035), (1.95, 0.025)]:
        p.begin()
        p.ring(0, 0, r, w * 4)
        p.end(vio, cov=0.0, glow=0.25, soft=0.06)
        p.begin()
        p.ring(0, 0, r, w)
        p.end(pale, cov=1.0, glow=0.95)
    p.begin()
    for k in range(2):
        pts = [(math.cos(k * math.pi / 4 + i * math.pi / 2) * 2.95, math.sin(k * math.pi / 4 + i * math.pi / 2) * 2.95) for i in range(5)]
        p.line(pts, 0.03, round_ends=False)
    p.end(vio, cov=1.0, glow=0.85)
    p.begin()
    for i in range(24):
        a = i * math.tau / 24 + math.tau / 48
        glyph(p, math.cos(a) * 3.18, math.sin(a) * 3.18, 0.34, i * 5 + 2)
    p.end(pale, cov=1.0, glow=0.8)
    # the black sun
    p.begin()
    star(p, 0, 0, 0.5, 0.3, 12)
    p.end(vio, cov=1.0, glow=0.9)
    p.begin()
    p.circle(0, 0, 0.3)
    p.end((0.01, 0.0, 0.02), cov=1.0, glow=0.0)
    p.begin()
    p.ring(0, 0, 0.3, 0.025)
    p.end(pale, cov=1.0, glow=1.0)


PLACES = {"pier": pier, "battlecity": battlecity, "kaibacorp": kaibacorp, "crossroads": crossroads, "academy": academy, "bluehall": bluehall,
          "satellite": satellite, "highway": highway, "heartland": heartland, "reddorm": reddorm,
          "campus": campus, "meadow": meadow, "volcano": volcano, "peak": peak, "ruins": ruins, "tide": tide, "shadow": shadow}

if __name__ == "__main__":
    keys = sys.argv[1:] or list(PLACES.keys())
    for i, key in enumerate(keys):
        pl = Place(key, seed=11 + i)
        PLACES[key](pl)
        pl.save()
