"""Story pictures built from the project's OWN paintings (no image model, no download).
Cuts skies, rivers, hills, trees, boats and buildings out of the painted scenes in assets/art, puts them together
with a few ink-and-colour objects drawn by code (ships, bridge, trucks ...), then gives all of it one light, one paper grain.

Usage: python tools/compose_art.py [--out DIR] [--list] [name ...]     (no name = every scene in SCENES)
Sources: tools/.cache/orig/*.png (1536x1024) when that folder exists, else the 1024 px pictures in assets/art.
The pictures it writes are never used as sources. The same input always gives the same picture (fixed seeds)."""
import math
import random
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
ORIG = ROOT / "tools" / ".cache" / "orig"
W, H = 1536, 1024          # working size; coordinates of every source are in this frame too
OUT_W, OUT_H = 1024, 683
INK = (30, 26, 28)
PAPER = (246, 226, 184)
RED = (196, 52, 40)
GOLD = (232, 172, 60)


# ---------------------------------------------------------------- sources and cutting

@lru_cache(maxsize=24)
def src(name):
    p = ORIG / (name + ".png")
    if not p.exists():
        p = ART / (name + ".webp")
    im = Image.open(p).convert("RGB")
    return im if im.size == (W, H) else im.resize((W, H), Image.LANCZOS)


def flood(free, start):
    """Grow `start` through `free` (4 neighbours, done as row and column sweeps)."""
    cur = start & free
    while True:
        old = int(cur.sum())
        for ax in (0, 1):
            for back in (False, True):
                f = free if ax == 0 else free.T
                c = cur if ax == 0 else cur.T
                if back:
                    f, c = f[::-1], c[::-1]
                c = c.copy()
                for i in range(1, c.shape[0]):
                    c[i] |= c[i - 1] & f[i]
                if back:
                    c = c[::-1]
                cur = c if ax == 0 else c.T
        if int(cur.sum()) == old:
            return cur


def cut(name, poly, ink=95, holes=(), hug=True, soft=1.0, dense=0.0):
    """Cut a shape out. `poly` is a loose lasso; with hug the edge then shrinks to the black outline inside it.
    holes = points of background seen through the shape; dense = drop bits that stand alone (0..1)."""
    im = src(name)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255)
    box = m.getbbox()
    im, m = im.crop(box), m.crop(box)
    inside = np.asarray(m) > 0
    if hug:
        lum = np.asarray(im.convert("L").filter(ImageFilter.GaussianBlur(1.0))).astype(int)
        free = (lum > ink) & inside
        pad = np.pad(inside, 1)
        rim = inside & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
        for hx, hy in holes:
            rim[hy - box[1] - 2:hy - box[1] + 3, hx - box[0] - 2:hx - box[0] + 3] = True
        # a shape that runs off the edge of its painting is not eaten from that side
        if box[0] == 0:
            rim[:, 0] = False
        if box[1] == 0:
            rim[0] = False
        if box[2] == W:
            rim[:, -1] = False
        if box[3] == H:
            rim[-1] = False
        inside &= ~flood(free, rim)
        inside &= np.asarray(m.filter(ImageFilter.MinFilter(11))) > 0      # specks caught by the lasso itself
        if dense:
            near = Image.fromarray((inside * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(16))
            inside &= np.asarray(near) > dense * 255
    a = Image.fromarray((inside * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    if soft:
        a = a.filter(ImageFilter.GaussianBlur(soft))
    im.putalpha(a)
    return im


def piece(name, box):
    """A rectangle of a painting."""
    return src(name).crop(box).convert("RGBA")


def flip(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def size(im, w=None, k=None):
    k = k if k else w / im.width
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)


def put(cv, im, x, y):
    cv.alpha_composite(im.convert("RGBA"), (max(0, round(x)), max(0, round(y))),
                       (max(0, -round(x)), max(0, -round(y)))) if x < W and y < H else None
    return cv


def fade(im, top=0, bottom=0, left=0, right=0):
    """Soft edges, in pixels, for pieces that melt into the picture behind them."""
    a = np.asarray(im.getchannel("A")).astype(float)
    h, w = a.shape
    y, x = np.arange(h)[:, None], np.arange(w)[None, :]
    for n, d in ((top, y), (bottom, h - 1 - y), (left, x), (right, w - 1 - x)):
        if n:
            a = a * np.clip(d / n, 0, 1)
    out = im.copy()
    out.putalpha(Image.fromarray(a.astype(np.uint8)))
    return out


# ---------------------------------------------------------------- light and colour

def tint(im, mul=(1, 1, 1), add=(0, 0, 0), sat=1.0, gamma=1.0):
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    c = a[..., :3] / 255.0
    g = c @ np.array([0.3, 0.59, 0.11], np.float32)
    c = g[..., None] + (c - g[..., None]) * sat
    c = np.clip(c, 0, 1) ** gamma * np.array(mul, np.float32) + np.array(add, np.float32) / 255.0
    a[..., :3] = np.clip(c, 0, 1) * 255
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def wash(im, stops, mode="mul", k=1.0):
    """Vertical colour wash. stops = [(y share, (r,g,b)), ...]"""
    a = np.asarray(im.convert("RGB")).astype(np.float32) / 255
    ys = np.linspace(0, 1, im.height)
    col = np.stack([np.interp(ys, [s[0] for s in stops], [s[1][i] / 255 for s in stops]) for i in range(3)], 1)[:, None, :]
    b = a * col if mode == "mul" else 1 - (1 - a) * (1 - col)
    return Image.fromarray((np.clip(a + (b - a) * k, 0, 1) * 255).astype(np.uint8)).convert("RGBA")


def night(im, k=1.0):
    """Moonlight: blue and dark, but warm yellow lights stay lit."""
    a = np.asarray(im.convert("RGB")).astype(np.float32) / 255
    g = (a @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
    n = (g + (a - g) * 0.6) * np.array([0.38, 0.47, 0.72], np.float32) + np.array([0.0, 0.01, 0.05], np.float32)
    return Image.fromarray((np.clip(a + (n - a) * k, 0, 1) * 255).astype(np.uint8)).convert("RGBA")


def glow(cv, x, y, r, col=(255, 190, 80), k=0.8):
    a = np.asarray(cv.convert("RGB")).astype(np.float32) / 255
    yy, xx = np.mgrid[0:cv.height, 0:cv.width]
    m = np.clip(1 - np.hypot(xx - x, yy - y) / r, 0, 1)[..., None] ** 1.6 * k
    c = np.array(col, np.float32) / 255
    return Image.fromarray(((1 - (1 - a) * (1 - c * m)) * 255).astype(np.uint8)).convert("RGBA")


def noise(w, h, cell, seed):
    r = np.random.default_rng(seed).random((max(2, h // cell + 2), max(2, w // cell + 2)))
    return np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255


def finish(cv, seed, warm=0.10):
    """Same paper, same grain, same ink for all the pieces; then the size used by the game."""
    im = cv.convert("RGB").resize((OUT_W, OUT_H), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) / 255
    weave = noise(OUT_W, OUT_H, 2, seed) * 0.5 + np.repeat(np.random.default_rng(seed).random((OUT_H // 2 + 1, 1)), 2, 0)[:OUT_H] * 0.2 \
        + np.repeat(np.random.default_rng(seed + 9).random((1, OUT_W // 2 + 1)), 2, 1)[:, :OUT_W] * 0.2
    a = a * (0.965 + 0.07 * weave[..., None])
    paper = np.array(PAPER, np.float32) / 255
    a = a * (1 - warm) + a * paper * warm * 1.06
    a = np.clip((a - 0.02) * 1.02, 0, 1)
    return Image.fromarray((a * 255).astype(np.uint8))


# ---------------------------------------------------------------- things no painting has: drawn in the same way

class Sketch:
    """Flat colour under a slightly shaky black line, like a wood block print. Coordinates in final pixels."""
    S = 3

    def __init__(self, w, h, line=4, seed=1):
        self.w, self.h, self.line, self.r = w, h, line, random.Random(seed)
        self.fill = Image.new("RGBA", (w * self.S, h * self.S), (0, 0, 0, 0))
        self.ink = Image.new("RGBA", self.fill.size, (0, 0, 0, 0))
        self.df, self.di = ImageDraw.Draw(self.fill), ImageDraw.Draw(self.ink)

    def _pts(self, pts, close):
        out = []
        seq = list(pts) + ([pts[0]] if close else [])
        for (ax, ay), (bx, by) in zip(seq, seq[1:]):
            n = max(1, int(math.hypot(bx - ax, by - ay) / 14))
            for i in range(n):
                t = i / n
                out.append(((ax + (bx - ax) * t + self.r.uniform(-.5, .5)) * self.S, (ay + (by - ay) * t + self.r.uniform(-.5, .5)) * self.S))
        out.append((seq[-1][0] * self.S, seq[-1][1] * self.S))
        return out

    def flush(self):
        """Later shapes cover the lines of earlier ones."""
        self.fill.alpha_composite(self.ink)
        self.ink = Image.new("RGBA", self.fill.size, (0, 0, 0, 0))
        self.df, self.di = ImageDraw.Draw(self.fill), ImageDraw.Draw(self.ink)

    def poly(self, pts, col, line=None):
        self.flush()
        p = self._pts(pts, True)
        self.df.polygon(p, fill=tuple(col) + (255,))
        lw = self.line if line is None else line
        if lw:
            self.di.line(p + p[:2], fill=INK + (255,), width=round(lw * self.S), joint="curve")
        return self

    def rect(self, x0, y0, x1, y1, col, line=None):
        return self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], col, line)

    def oval(self, x0, y0, x1, y1, col, line=None):
        n = 28
        return self.poly([((x0 + x1) / 2 + (x1 - x0) / 2 * math.cos(i * math.tau / n),
                           (y0 + y1) / 2 + (y1 - y0) / 2 * math.sin(i * math.tau / n)) for i in range(n)], col, line)

    def stroke(self, pts, w=None, col=INK):
        self.di.line(self._pts(pts, False), fill=tuple(col) + (255,), width=round((w or self.line) * self.S), joint="curve")
        return self

    def done(self, seed=3, wear=0.16):
        self.flush()
        im = self.fill.resize((self.w, self.h), Image.LANCZOS)
        a = np.asarray(im).astype(np.float32)
        n = noise(self.w, self.h, 3, seed) * 0.6 + noise(self.w, self.h, 9, seed + 1) * 0.4
        a[..., :3] = np.clip(a[..., :3] * (1 - wear / 2 + wear * n[..., None]) + (n[..., None] > 0.78) * 14, 0, 255)
        return Image.fromarray(a.astype(np.uint8), "RGBA")


BRICK, BRICK_D, CREAM, NAVY, OLIVE, WOOD = (186, 82, 48), (140, 52, 36), (240, 218, 172), (44, 66, 108), (104, 120, 56), (140, 82, 44)


def cham_tower(h=420, seed=1):
    """A Cham brick tower (kalan): square body with pilasters and a blind arch, stepped storeys, a pointed top."""
    w = round(h * 0.56)
    k, cx = h / 420, w / 2
    s = Sketch(w, h, 4, seed)
    X = lambda v: cx + v * k
    Y = lambda v: h - v * k
    s.rect(X(-108), Y(24), X(108), Y(3), BRICK_D)
    s.rect(X(-98), Y(40), X(98), Y(24), BRICK)
    s.rect(X(-84), Y(178), X(84), Y(40), BRICK)
    for v in (-84, -54, 38, 68):
        s.rect(X(v), Y(176), X(v + 16), Y(42), (204, 104, 60), 3)
    s.rect(X(-32), Y(136), X(32), Y(40), (204, 104, 60), 4)                       # porch
    s.poly([(X(-42), Y(134)), (X(-26), Y(160)), (X(0), Y(192)), (X(26), Y(160)), (X(42), Y(134))], BRICK_D)
    s.poly([(X(-15), Y(40)), (X(-15), Y(104)), (X(0), Y(124)), (X(15), Y(104)), (X(15), Y(40))], (52, 30, 30))
    y, half = 178, 84
    for step in (58, 48, 38):
        s.rect(X(-half - 10), Y(y + 12), X(half + 10), Y(y), (212, 122, 72))
        half -= 18
        s.rect(X(-half), Y(y + step), X(half), Y(y + 12), BRICK)
        s.poly([(X(-11), Y(y + 14)), (X(-11), Y(y + step - 18)), (X(0), Y(y + step - 6)), (X(11), Y(y + step - 18)), (X(11), Y(y + 14))], BRICK_D, 3)
        for v in (-half - 12, half + 12):                                       # small corner towers
            s.poly([(X(v - 9), Y(y + 12)), (X(v - 7), Y(y + 26)), (X(v), Y(y + 42)), (X(v + 7), Y(y + 26)), (X(v + 9), Y(y + 12))], BRICK_D, 3)
        y += step
    s.rect(X(-half - 8), Y(y + 10), X(half + 8), Y(y), (212, 122, 72))
    s.poly([(X(-half + 4), Y(y + 10)), (X(-half + 12), Y(y + 34)), (X(0), Y(y + 74)), (X(half - 12), Y(y + 34)), (X(half - 4), Y(y + 10))], BRICK)
    for v in range(56, 170, 16):                                                # brick courses
        s.stroke([(X(-64), Y(v)), (X(-40), Y(v))], 1.5, BRICK_D)
        s.stroke([(X(56), Y(v + 6)), (X(66), Y(v + 6))], 1.5, BRICK_D)
    s.poly([(X(46), Y(178)), (X(84), Y(178)), (X(84), Y(40)), (X(66), Y(40)), (X(66), Y(150))], BRICK_D, 0)
    return s.done(seed)


def warship(w=420, col=(34, 34, 48), funnel=True, seed=2):
    """A European steam-and-sail warship of the 1850s, sails furled, as a dark shape on the horizon."""
    h = round(w * 0.72)
    k = w / 420
    s = Sketch(w, h, 3 * k, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    s.poly(P((40, 6), (350, 6), (372, 24), (382, 52), (300, 46), (90, 46), (28, 56), (30, 26)), col)
    s.poly(P((34, 30), (376, 30), (377, 37), (33, 37)), CREAM, 0)
    for x in range(60, 350, 22):
        s.poly(P((x, 30), (x + 8, 30), (x + 8, 37), (x, 37)), col, 0)
    s.stroke(P((372, 46), (416, 76)), 5 * k, col)                                  # bowsprit
    for x, t in ((98, 226), (206, 262), (300, 240)):
        s.stroke(P((x, 44), (x, t)), 6 * k, col)
        for y, half in ((t - 150, 52), (t - 98, 42), (t - 52, 30)):
            s.stroke(P((x - half, y), (x + half, y)), 5 * k, col)
            s.stroke(P((x - half + 6, y + 5), (x + half - 6, y + 5)), 6 * k, (196, 176, 140))
        s.stroke(P((x - 40, 46), (x, t - 10), (x + 40, 46)), 1.6 * k, col)
    s.stroke(P((416, 76), (300, 232)), 1.6 * k, col).stroke(P((98, 220), (206, 256), (300, 234)), 1.4 * k, col)
    if funnel:
        s.poly(P((244, 46), (244, 104), (264, 104), (264, 46)), col)
    return s.done(seed, 0.1)


def steamer(w=560, seed=3):
    """A passenger-cargo steamer of about 1911."""
    h = round(w * 0.46)
    k = w / 560
    s = Sketch(w, h, 4, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    s.poly(P((40, 4), (510, 4), (540, 72), (470, 62), (90, 62), (14, 74), (26, 24)), (36, 40, 56))
    s.poly(P((32, 6), (512, 6), (516, 18), (28, 18)), (166, 48, 38), 0)
    s.poly(P((130, 62), (430, 62), (430, 88), (130, 88)), CREAM)
    s.poly(P((190, 88), (380, 88), (380, 110), (190, 110)), CREAM)
    for x in range(144, 424, 22):
        s.poly(P((x, 70), (x + 9, 70), (x + 9, 80), (x, 80)), NAVY, 0)
    s.poly(P((336, 110), (372, 110), (372, 128), (336, 128)), CREAM)
    s.poly(P((254, 110), (292, 110), (288, 178), (250, 178)), (44, 40, 46))
    s.poly(P((251, 150), (290, 150), (289, 164), (250, 164)), (196, 60, 44), 0)
    for x, t in ((92, 214), (456, 214)):
        s.stroke(P((x, 60), (x - 6, t)), 5 * k)
        s.stroke(P((x - 3, 130), (x + 34, 176)), 3 * k)
    s.stroke(P((14, 78), (86, 212), (450, 212), (538, 76)), 1.6 * k)
    return s.done(seed)


def smoke(w, h, seed=4, col=(96, 84, 84)):
    """A slow trail of smoke, densest at the lower right."""
    r = random.Random(seed)
    lay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for i in range(26):
        t = i / 25
        x, y, q = w * (1 - t) - 14, h * (0.86 - 0.62 * t ** 0.8), 8 + (h * 0.24) * t
        d.ellipse([x - q * 1.5, y - q * .7 + r.uniform(-6, 6), x + q * 1.5, y + q * .7], fill=col + (round(200 * (1 - t * 0.8)),))
    return lay.filter(ImageFilter.GaussianBlur(2.5))


def truss_bridge(w=1100, spans=5, h=190, col=(58, 56, 66), pier=90, seed=5):
    """A steel truss railway bridge on stone piers (Long Bien type)."""
    s = Sketch(w, h + pier, 3, seed)
    n, sp = spans, w / spans
    for i in range(n + 1):
        x = min(max(i * sp, 16), w - 16)
        s.poly([(x - 15, h), (x + 15, h), (x + 22, h + pier - 3), (x - 22, h + pier - 3)], (176, 150, 116))
    for i in range(n):
        a, b = i * sp + 4, (i + 1) * sp - 4
        top = [(a, 78), (a + sp * .16, 30), (a + sp * .5, 12), (b - sp * .16, 30), (b, 78)]
        s.stroke(top, 9, col)
        m = 8
        xs = [a + (b - a) * j / m for j in range(m + 1)]
        ty = [np.interp(x, [p[0] for p in top], [p[1] for p in top]) for x in xs]
        for j in range(m + 1):
            s.stroke([(xs[j], ty[j]), (xs[j], h - 10)], 4, col)
        for j in range(m):
            s.stroke([(xs[j], ty[j]), (xs[j + 1], h - 12)] if j < m / 2 else [(xs[j], h - 12), (xs[j + 1], ty[j + 1])], 3.4, col)
        s.stroke([(a - 4, 78), (a - 4, h)], 10, col).stroke([(b + 4, 78), (b + 4, h)], 10, col)
    s.flush()
    s.rect(0, h - 14, w, h + 4, (96, 70, 58))
    return s.done(seed)


def train(w=620, seed=6):
    """A steam engine and carriages, side view."""
    k = w / 620
    h = round(120 * k)
    s = Sketch(w, h, 3, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    for x in (4, 142, 280):
        s.poly(P((x, 20), (x + 130, 20), (x + 130, 74), (x + 122, 82), (x + 8, 82), (x, 74)), (70, 104, 66))
        s.poly(P((x + 2, 24), (x + 128, 24), (x + 128, 32), (x + 2, 32)), GOLD, 0)
        for q in range(4):
            s.poly(P((x + 12 + q * 28, 44), (x + 32 + q * 28, 44), (x + 32 + q * 28, 66), (x + 12 + q * 28, 66)), CREAM, 2)
        for q in (24, 106):
            s.oval((x + q - 11) * k, h - 24 * k, (x + q + 11) * k, h - 2 * k, INK, 0)
    s.poly(P((420, 20), (472, 20), (472, 60), (420, 60)), (44, 46, 56))
    s.poly(P((478, 20), (516, 20), (516, 88), (478, 88)), (44, 46, 56))
    s.poly(P((472, 86), (522, 86), (518, 96), (476, 96)), RED)
    s.poly(P((486, 60), (508, 60), (508, 80), (486, 80)), CREAM, 2)
    s.poly(P((516, 26), (600, 26), (606, 44), (600, 66), (516, 66)), (44, 46, 56))
    s.poly(P((578, 66), (594, 66), (598, 92), (574, 92)), (44, 46, 56))
    s.poly(P((540, 66), (556, 66), (552, 78), (544, 78)), GOLD, 2)
    s.poly(P((602, 14), (618, 6), (604, 30)), RED, 2)
    for q, rad in ((434, 10), (460, 10), (498, 15), (532, 15), (566, 15), (594, 9)):
        s.oval((q - rad) * k, h - (rad * 2 + 1) * k, (q + rad) * k, h - k, (150, 44, 34), 3)
    return s.done(seed)


def truck(w=230, seed=7, col=(92, 104, 58)):
    """A canvas-covered army lorry with branches on the roof."""
    k = w / 230
    h = round(126 * k)
    s = Sketch(w, h, 4 * max(k, .7), seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    s.poly(P((6, 34), (146, 34), (146, 58), (6, 58)), (118, 84, 48))
    s.poly(P((8, 58), (10, 96), (24, 108), (128, 108), (142, 96), (144, 58)), col)
    for x in (42, 76, 110):
        s.stroke(P((x, 60), (x, 106)), 2.5 * k)
    s.poly(P((150, 30), (150, 92), (186, 92), (196, 62), (220, 58), (224, 30)), (112, 124, 70))
    s.poly(P((160, 64), (160, 84), (181, 84), (188, 64)), CREAM, 2.5 * k)
    s.poly(P((214, 40), (224, 40), (224, 52), (214, 52)), GOLD, 2 * k)
    r = random.Random(seed)
    for i in range(24):
        x, y = r.uniform(14, 180), 0
        y = 106 if x < 140 else 92
        a = r.uniform(.5, 2.6)
        q = r.uniform(14, 24)
        s.poly(P((x, y), (x + q * .5 * math.cos(a) - 4, y + q * .5 * math.sin(a)), (x + q * math.cos(a), y + q * math.sin(a)),
                 (x + q * .5 * math.cos(a) + 5, y + q * .5 * math.sin(a))), (58, 110, 52), 1.6 * k)
    for x in (38, 72, 194):
        s.oval((x - 17) * k, h - 36 * k, (x + 17) * k, h - 2 * k, (40, 38, 40))
        s.oval((x - 7) * k, h - 26 * k, (x + 7) * k, h - 12 * k, (170, 150, 110), 2 * k)
    return s.done(seed)


def bike_porter(w=230, seed=8, shirt=(150, 92, 52)):
    """A civilian porter pushing a loaded bicycle uphill, 1954: conical hat, brown clothes, sacks on both sides."""
    k = w / 230
    h = round(190 * k)
    s = Sketch(w, h, 3.6 * k, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    for x in (96, 190):
        s.stroke([((x + 30 * math.cos(t * math.tau / 24)) * k, h - (32 + 30 * math.sin(t * math.tau / 24)) * k) for t in range(25)], 5 * k)
        for t in range(4):
            c, q = 28 * math.cos(t * math.pi / 4), 28 * math.sin(t * math.pi / 4)
            s.stroke(P((x - c, 32 - q), (x + c, 32 + q)), 1.4 * k)
    s.stroke(P((96, 32), (128, 74), (176, 76), (190, 32)), 5 * k).stroke(P((128, 74), (142, 34), (176, 76)), 4 * k)
    s.stroke(P((176, 76), (172, 106), (186, 110)), 5 * k)
    s.poly(P((112, 40), (176, 40), (182, 70), (172, 98), (118, 98), (106, 70)), (206, 172, 112))
    s.poly(P((120, 98), (170, 98), (166, 124), (126, 124)), (186, 146, 88))
    s.stroke(P((144, 42), (146, 96)), 2.6 * k).stroke(P((108, 68), (180, 70)), 2.6 * k)
    s.stroke(P((122, 118), (92, 150)), 5 * k, (120, 84, 44))
    s.poly(P((40, 4), (52, 4), (66, 46), (74, 78), (52, 82), (46, 44)), (46, 52, 72))                 # back leg
    s.poly(P((14, 14), (28, 6), (48, 50), (70, 76), (48, 84), (34, 52)), (56, 64, 88))
    s.poly(P((46, 80), (74, 76), (90, 128), (74, 142), (58, 134)), shirt)
    s.poly(P((72, 132), (84, 126), (112, 110), (170, 102), (170, 110), (114, 122), (84, 142)), shirt)
    s.oval(74 * k, h - 164 * k, 98 * k, h - 138 * k, (232, 186, 134))
    s.poly(P((58, 150), (92, 180), (116, 152), (88, 148)), (236, 206, 140))
    s.stroke(P((92, 178), (88, 150)), 1.6 * k)
    return s.done(seed)


def cargo_ship(w=700, seed=9):
    """A modern general cargo ship with its own cranes, about 1989."""
    k = w / 700
    h = round(250 * k)
    s = Sketch(w, h, 4, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    s.poly(P((30, 4), (640, 4), (690, 88), (560, 74), (170, 74), (12, 82), (14, 30)), (40, 66, 104))
    s.poly(P((22, 6), (642, 6), (650, 22), (17, 22)), (176, 52, 40), 0)
    s.poly(P((40, 76), (150, 76), (150, 160), (40, 160)), CREAM)
    s.poly(P((30, 160), (160, 160), (154, 182), (36, 182)), CREAM)
    for y in (98, 122, 146):
        for x in range(50, 144, 18):
            s.poly(P((x, y), (x + 9, y), (x + 9, y + 9), (x, y + 9)), NAVY, 0)
    s.poly(P((66, 182), (104, 182), (100, 222), (70, 222)), (196, 60, 44))
    s.poly(P((68, 198), (102, 198), (101, 208), (69, 208)), GOLD, 0)
    for x in (250, 400, 540):
        s.poly(P((x - 62, 74), (x + 62, 74), (x + 62, 86), (x - 62, 86)), WOOD)
        s.poly(P((x - 6, 80), (x + 6, 80), (x + 5, 196), (x - 5, 196)), GOLD)
        s.stroke(P((x, 98), (x + 74, 178)), 6 * k, (170, 96, 40)).stroke(P((x, 194), (x + 74, 178)), 2 * k)
        s.stroke(P((x + 74, 178), (x + 74, 126)), 2 * k)
        s.poly(P((x + 58, 104), (x + 90, 104), (x + 86, 126), (x + 62, 126)), (230, 200, 130), 3)
    s.stroke(P((640, 80), (640, 130)), 5 * k)
    return s.done(seed)


def port_crane(h=420, seed=10, col=(206, 92, 44)):
    k = h / 420
    w = round(420 * k)
    s = Sketch(w, h, 4, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    for a, b in (((120, 4), (150, 210)), ((250, 4), (220, 210))):
        s.stroke(P(a, b), 13 * k, col)
    s.stroke(P((132, 90), (238, 90)), 9 * k, col).stroke(P((132, 90), (222, 200)), 5 * k, col).stroke(P((238, 90), (148, 200)), 5 * k, col)
    s.poly(P((140, 208), (232, 208), (232, 262), (140, 262)), CREAM)
    s.poly(P((196, 222), (222, 222), (222, 248), (196, 248)), NAVY, 3)
    s.stroke(P((180, 262), (190, 372), (232, 258)), 7 * k, col)
    s.stroke(P((214, 250), (404, 402)), 10 * k, col).stroke(P((190, 372), (404, 402)), 3 * k)
    s.stroke(P((404, 402), (404, 210)), 2.6 * k)
    s.poly(P((376, 160), (412, 160), (418, 196), (404, 212), (376, 196)), (230, 200, 130), 3)
    return s.done(seed)


def factory(w=420, seed=11):
    """Brick factory sheds and chimneys, about 1930."""
    k = w / 420
    h = round(300 * k)
    s = Sketch(w, h, 3.4, seed)
    P = lambda *v: [(x * k, h - y * k) for x, y in v]
    for x, t in ((90, 268), (300, 236)):
        s.poly(P((x - 14, 60), (x + 14, 60), (x + 9, t), (x - 9, t)), BRICK)
        s.poly(P((x - 12, t - 4), (x + 12, t - 4), (x + 12, t + 8), (x - 12, t + 8)), BRICK_D)
    s.poly(P((10, 2), (410, 2), (410, 74), (10, 74)), (206, 160, 104))
    for x in range(10, 400, 80):
        s.poly(P((x, 74), (x + 80, 74), (x + 80, 112)), BRICK_D)
        s.poly(P((x + 18, 16), (x + 34, 16), (x + 34, 52), (x + 18, 52)), NAVY, 2.4)
        s.poly(P((x + 46, 16), (x + 62, 16), (x + 62, 52), (x + 46, 52)), NAVY, 2.4)
    return s.done(seed)


# ---------------------------------------------------------------- scenes

SCENES = {}


def scene(fn):
    SCENES[fn.__name__] = fn
    return fn


def canvas(base=None):
    return base.convert("RGBA").resize((W, H), Image.LANCZOS) if base else Image.new("RGBA", (W, H), PAPER + (255,))


def land(pts, tex=("ep07_maithucloan_phunghung_bg", (330, 240, 840, 690)), dark=1.0, line=5, seed=5):
    """A piece of ground: a shape filled with painted grass, with an ink edge."""
    t = piece(*tex)
    row = Image.new("RGBA", (t.width * 2, t.height * 2))
    row.paste(t, (0, 0))
    row.paste(flip(t), (t.width, 0))
    row.paste(row.crop((0, 0, t.width * 2, t.height)).transpose(Image.FLIP_TOP_BOTTOM), (0, t.height))
    fill = Image.new("RGBA", (W, H))
    top = int(max(0, min(p[1] for p in pts)))
    for y in range(top, H, row.height):
        for x in range(0, W, row.width):
            fill.paste(row, (x, y))
    s = Sketch(W, H, line, seed)
    s.poly(pts, (0, 0, 0), line)
    s.fill.alpha_composite(s.ink)
    shape = s.fill.resize((W, H), Image.LANCZOS)
    m = Image.new("L", (W * 2, H * 2), 0)
    ImageDraw.Draw(m).polygon([(x * 2, y * 2) for x, y in pts], fill=255)
    fill.putalpha(m.resize((W, H), Image.LANCZOS).filter(ImageFilter.MinFilter(3)))
    edge = np.asarray(shape).copy()
    ink = np.asarray(s.ink.resize((W, H), Image.LANCZOS))
    out = Image.fromarray(edge)
    out.alpha_composite(tint(fill, (dark, dark, dark)))
    out.alpha_composite(Image.fromarray(ink))
    return out


def rice_edge(w=900):
    """Ripe rice with its own outline as the upper edge."""
    return size(cut("ep08_khuc_b1", [(800, 1024), (790, 930), (830, 880), (960, 860), (1100, 850), (1300, 850), (1420, 800), (1536, 790), (1536, 1024)], ink=110, dense=.36), w=w)


def reeds(w=460):
    return size(cut("ep14_lythaito1010_b5", [(1080, 1024), (1140, 860), (1200, 780), (1270, 690), (1400, 640), (1536, 640), (1536, 1024)], ink=78, dense=.2), w=w)


def stele():
    return cut("ep15_lythuongkiet1077_b9", [(10, 860), (45, 730), (140, 690), (140, 260), (210, 215), (300, 190), (400, 190), (480, 215), (565, 270), (565, 680), (640, 715), (650, 800), (610, 840), (615, 945), (10, 945)], ink=100)


def lamp():
    return cut("ep03_trieuda_b9", [(725, 330), (760, 299), (856, 299), (880, 340), (882, 480), (892, 540), (885, 662), (728, 662), (725, 540), (735, 480)], ink=112, dense=.3)


def flame(w=300):
    """A torch flame turned upright; only its warm colours are kept."""
    im = cut("ep15_lythuongkiet1077_b8", [(540, 150), (820, 160), (860, 230), (845, 300), (770, 314), (660, 310), (540, 280)], hug=False)
    a = np.asarray(im).astype(int).copy()
    warm = Image.fromarray((np.clip((a[..., 0] - a[..., 2] - 50) * 5, 0, 255)).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    a[..., 3] = np.minimum(a[..., 3], np.asarray(warm))
    im = Image.fromarray(a.astype(np.uint8), "RGBA").rotate(-70, Image.BICUBIC, expand=True)
    return size(im.crop(im.getbbox()), w=w)


def delta(sky, y):
    """Boats, stilt houses and rice fields under a sky of its own."""
    cv = canvas()
    put(cv, sky, 0, y)
    ground = size(piece("ep06_lynamde_b10", (600, 345, 1536, 960)), w=W)
    put(cv, fade(ground, top=60), 0, 324)
    return put(cv, flip(rice_edge(1330)), -150, 612)


def near(cv, x, y, w, mirror=False):
    """A closer look at a finished picture: another page of the same episode."""
    im = canvas(cv.crop((x, y, x + w, y + round(w * H / W))))
    return flip(im) if mirror else im


def view(name, x, y, w, mirror=False):
    """A 3:2 window of a painting that fills the picture."""
    im = canvas(piece(name, (x, y, x + w, y + round(w * H / W))))
    return flip(im) if mirror else im


def forest_river():
    """Hills, forest and river (the elephant in its clouds is painted over with plain sky and other clouds)."""
    cv = canvas(src("ep05_batrieu_card"))
    sky = size(piece("ep04_haibatrung_b3", (820, 0, 1536, 210)), w=760)
    put(cv, fade(sky, left=60, right=40, bottom=60), 700, 0)
    return cv


@scene
def sc17_stakes():
    """Bach Dang 1288: stakes at low water, far junks before a red sun."""
    cv = canvas()
    sky = size(piece("title", (446, 0, 1536, 669)), w=W)
    put(cv, sky, 0, 404 - sky.height)
    sea = size(piece("ep13_lehoan981_b10", (500, 566, 1536, 984)), w=W)
    return put(cv, fade(sea, top=8), 0, 402)


@scene
def sc17_trap():
    """Bach Dang 1288: the big ships among the stakes, light boats in the reeds, evening."""
    return tint(view("ep13_lehoan981_b6", 60, 20, 1440, True), (1.0, .93, .9), sat=1.05)


@scene
def sc00_forest():
    """Prehistory: hills, forest and a river, nobody in sight."""
    return forest_river()


@scene
def sc00_drum():
    """A Dong Son drum on the bank of a forest river."""
    cv = canvas(piece("ep05_batrieu_card", (330, 300, 1416, 1024)))
    d = cut("ep01_hongbang_b8", [(770, 700), (770, 520), (880, 490), (1100, 480), (1330, 495), (1450, 560), (1450, 800), (1420, 940), (1340, 985), (1100, 1000), (860, 975), (780, 920)], ink=105)
    return put(cv, size(d, w=880), 330, 330)


@scene
def sc10_dai_la():
    """Dai La under Southern Han, 930-931: the red citadel across the river."""
    return tint(view("ep08_khuc_b1", 430, 90, 1106, True), (1, .95, .88), sat=1.1)


@scene
def sc10_dusk():
    """Dai La at nightfall, lamps on the gate."""
    return view("ep02_aduongvuong_card", 470, 0, 960)


@scene
def sc16_thang_long():
    """Thang Long on the river at sunset, 13th century."""
    return view("ep15_lythuongkiet1077_card", 60, 0, 1400, True)


@scene
def sc19_capital():
    """The capital in the 15th century: city gate, market and boats."""
    return canvas(flip(src("ep14_lythaito1010_b9")))


@scene
def sc18_mountains():
    """Lam Son: a mountain above the mist at dawn."""
    cv = flip(canvas(src("ep05_batrieu_b7")))
    return tint(cv, (1.02, .98, .86), sat=.92)


@scene
def sc18_pass():
    """Chi Lang, 1427: men waiting above a mountain pass."""
    return view("ep13_lehoan981_b8", 0, 0, 1536, True)


@scene
def sc19b_rampart():
    """A long earth rampart with a bamboo fence beside the river (Luy Thay, 1630s)."""
    return tint(view("ep15_lythuongkiet1077_b5", 120, 0, 1416, True), (1, .97, .9))


@scene
def sc19b_port():
    """A trading port with junks, 17th century."""
    return view("ep03_trieuda_card", 560, 60, 976, True)


@scene
def sc20_night():
    """Rach Gam 1785: small boats with torches waiting on the river at night."""
    return view("ep15_lythuongkiet1077_b8", 40, 30, 1450, True)


@scene
def sc21_march():
    """Spring 1789: the march north, a wooden fort on the hill."""
    return flip(canvas(src("ep12_dinhbolinh_b6")))


@scene
def sc21b_capital():
    """The walled capital by the river, early 19th century."""
    return view("ep03_trieuda_b1", 640, 0, 896)


@scene
def sc21b_lotus():
    """Brick walls and a lotus pond."""
    return view("ep08_khuc_b4", 690, 0, 846)


@scene
def sc04b_towers():
    """Champa: brick towers on a hill above the sea, trading junks far out."""
    cv = canvas()
    sky = size(piece("title", (446, 0, 1536, 669)), w=W + 60)
    put(cv, sky, -60, 600 - sky.height)
    sea = flip(size(piece("ep04_haibatrung_b8", (560, 555, 1536, 1024)), w=W))
    put(cv, fade(sea, top=8), 0, 596)
    put(cv, land([(560, 1040), (640, 930), (740, 820), (850, 730), (960, 672), (1080, 640), (1230, 622), (1400, 616), (1560, 624), (1560, 1040)]), 0, 0)
    for h, x, y in ((330, 1330, 650), (480, 1030, 690), (300, 850, 760)):
        put(cv, cham_tower(h, seed=h), x, y - h)
    g = size(cut("ep05_batrieu_b7", [(985, 1024), (1000, 960), (1090, 905), (1170, 890), (1150, 850), (1230, 770), (1400, 680), (1536, 730), (1536, 1024)], ink=100), k=.95)
    return put(cv, g, W - g.width, H - g.height)


@scene
def sc22_warships():
    """Da Nang, 1858: foreign warships on the horizon at sunset."""
    cv = canvas(src("ep04_haibatrung_b8"))
    for x, w, y in ((300, 230, 556), (560, 250, 560), (760, 400, 580)):
        sh = warship(w, col=(26, 24, 40), seed=x)
        put(cv, sh, x, y - sh.height)
    return cv


@scene
def sc23_steamer():
    """Saigon, 5 June 1911: a steamer going down the river."""
    cv = flip(canvas(piece("ep14_lythaito1010_b10", (620, 330, 1400, 850))))
    put(cv, flip(smoke(420, 200)), 800, 330)
    return put(cv, steamer(600), 520, 450)


@scene
def sc24b_bridge():
    """Hanoi, winter 1946: the iron bridge over the Red River under a red sky."""
    cv = canvas()
    sky = size(piece("ep15_lythuongkiet1077_card", (640, 0, 1536, 440)), w=W)
    put(cv, sky, 0, 640 - sky.height)
    sea = size(piece("ep04_haibatrung_b8", (850, 555, 1536, 960)), w=W)
    put(cv, fade(sea, top=8), 0, 596)
    return put(cv, truss_bridge(1700, 5, 250, pier=110), -80, 290)


@scene
def sc25b_trucks():
    """Truong Son, 1960s: lorries under the trees."""
    cv = flip(forest_river())
    for x, y, w in ((840, 640, 230), (560, 610, 170)):
        put(cv, truck(w, seed=x), x, y)
    return cv


@scene
def sc26_train():
    """1976: a train crosses the mended bridge at sunrise."""
    cv = canvas(piece("ep04_haibatrung_card", (836, 0, 1536, 467)))
    s = Sketch(W, 260, 4, 4)
    for x in range(110, W, 330):
        s.poly([(x - 26, 30), (x + 26, 30), (x + 36, 250), (x - 36, 250)], (182, 156, 122))
    s.rect(-10, 20, W + 10, 52, (112, 74, 56))
    for x in range(0, W, 48):
        s.stroke([(x, 20), (x, 0)], 4)
    s.stroke([(0, 2), (W, 2)], 5)
    put(cv, s.done(4), 0, 600)
    t = train(1020)
    return put(cv, t, 330, 622 - t.height)


@scene
def sc27_port():
    """About 1989: rice goes abroad on a cargo ship."""
    cv = canvas()
    sky = size(piece("ep14_lythaito1010_b10", (620, 170, 1400, 560)), w=W)
    put(cv, sky, 0, 560 - sky.height)
    sea = size(piece("ep04_haibatrung_b8", (850, 555, 1536, 960)), w=W)
    put(cv, fade(sea, top=8), 0, 540)
    put(cv, cargo_ship(960), 60, 370)
    s = Sketch(620, 180, 5, 3)
    s.poly([(20, 176), (60, 20), (630, 20), (630, 176)], (196, 160, 112)).stroke([(56, 40), (620, 40)], 3)
    put(cv, s.done(3), 960, 640)
    put(cv, flip(port_crane(560)), 930, 110)
    return put(cv, rice_edge(1560), -10, 690)


@scene
def sc04c_delta():
    """Oc Eo: stilt houses, boats and rice in the low delta."""
    return delta(size(piece("ep15_lythuongkiet1077_card", (640, 0, 1536, 330)), w=W), -170)


@scene
def sc23_lamp():
    """A lamp and books on the table of a night class, dark village outside."""
    cv = night(canvas(piece("ep04_haibatrung_b8", (440, 60, 1536, 791))), .75)
    cv = glow(cv, 900, 560, 760, k=.7)
    pts = [(-9, 1040), (-9, 805), (70, 792), (310, 862), (365, 925), (410, 925), (480, 882), (745, 892), (745, 925), (1225, 925), (1240, 880), (1350, 825), (1536, 862), (1545, 1040)]
    put(cv, cut("ep03_trieuda_b9", pts, hug=False), 0, 792)
    edge = Sketch(W, 40, 5)
    for a, b in ((355, 415), (745, 1230)):
        edge.stroke([(a, 20), (b, 20)])
    put(cv, edge.done(), 0, 905)
    l = size(lamp(), k=1.75)
    return put(cv, l, 830, 985 - l.height)


@scene
def sc19_steles():
    """Stone steles on stone turtles beside the water, scroll and brush: names of the scholars."""
    return flip(canvas(src("ep15_lythuongkiet1077_b9")))


@scene
def sc19c_settlers():
    """Settlers going south by boat."""
    return view("ep15_lythuongkiet1077_card", 680, 420, 856)


@scene
def sc17b_stone():
    """A stone citadel with a great arched gate (Tay Do, 1397)."""
    cv = view("ep07_maithucloan_phunghung_b6", 776, 0, 760, True)
    put(cv, flip(rice_edge(1600)), -30, 735)
    return put(cv, rice_edge(620), W - 610, 850)


@scene
def sc20_marsh():
    """War boats hidden among the reeds of the Tien River, 1785."""
    return view("ep06_lynamde_b6", 636, 200, 900, True)


@scene
def sc24b_mountains():
    """Viet Bac: forest hills in the mist, thatched huts."""
    cv = canvas(src("ep03_trieuda_b5"))
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon([(215, 520), (380, 420), (380, 290), (780, 300), (1100, 420), (1300, 540), (1250, 700), (700, 730), (260, 720), (185, 640)], fill=255)
    fog = np.repeat((noise(W, H, 60, 3) * 16 - 8)[..., None], 3, 2) + np.array((240, 219, 178), np.float32)
    fog = Image.fromarray(np.clip(fog, 0, 255).astype(np.uint8)).convert("RGBA")
    fog.putalpha(m.filter(ImageFilter.GaussianBlur(16)))
    cv.alpha_composite(fog)
    hut = size(piece("ep14_lythaito1010_b5", (890, 130, 1536, 500)), w=1100)
    return put(cv, fade(hut, top=70, bottom=60, left=160, right=60), 260, 280)


@scene
def sc23b_factory():
    """Vinh - Ben Thuy, 1930: factory chimneys behind the rice fields."""
    cv = canvas()
    sky = size(piece("ep14_lythaito1010_b10", (620, 170, 1400, 560)), w=W)
    put(cv, sky, 0, 560 - sky.height)
    put(cv, size(piece("ep04_haibatrung_card", (860, 224, 1536, 330)), w=W), 0, 540)
    put(cv, size(piece("ep04_haibatrung_card", (860, 224, 1536, 330)), w=W), 0, 780)
    f = factory(640)
    put(cv, smoke(600, 260, col=(96, 84, 84)), 20, -30)
    put(cv, f, 470, 600 - f.height)
    return put(cv, rice_edge(1560), -10, 640)


@scene
def sc23b_fire():
    """A village fire by the river at night."""
    cv = night(canvas(src("ep04_haibatrung_b8")), .85)
    cv = glow(cv, 1000, 820, 620, (255, 160, 60), .8)
    put(cv, land([(560, 1040), (640, 985), (800, 945), (1000, 930), (1250, 936), (1560, 960), (1560, 1040)], dark=.6), 0, 0)
    s = Sketch(300, 90, 5, 7)
    for a, b in (((20, 70), (240, 30)), ((60, 26), (280, 74)), ((20, 48), (270, 56))):
        s.poly([(a[0], a[1] - 11), (b[0], b[1] - 11), (b[0], b[1] + 11), (a[0], a[1] + 11)], WOOD)
    put(cv, s.done(7), 850, 890)
    f = flame(230)
    return put(cv, f, 885, 940 - f.height)


@scene
def sc25_porters():
    """1954: civilian porters push loaded bicycles over the mountains."""
    cv = canvas(src("ep05_batrieu_b7"))
    put(cv, land([(-20, 1040), (-20, 900), (300, 868), (700, 800), (1100, 742), (1560, 690), (1560, 1040)]), 0, 0)
    for x, y, c in ((90, 905, (150, 92, 52)), (420, 862, (64, 82, 118)), (760, 806, (150, 92, 52)), (1090, 758, (96, 112, 70))):
        b = bike_porter(300, seed=x, shirt=c).rotate(8, Image.BICUBIC, expand=True)
        put(cv, b, x, y - b.height + 30)
    return cv


@scene
def sc26b_fields():
    """Tiled houses and ripe fields after the war."""
    cv = view("ep14_lythaito1010_b2", 0, 60, 640)
    return put(cv, rice_edge(1560), -10, 640)


@scene
def sc06_banner():
    """Van Xuan: the same painting as before with a plain red banner (its modern star is painted over)."""
    cv = canvas(src("ep06_lynamde_b10"))
    box = (676, 82, 884, 282)
    a = np.asarray(cv.crop(box).convert("RGB")).astype(np.float32)
    m = Image.fromarray(((a[..., 1] > 78) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MaxFilter(17))
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(3))).astype(np.float32)[..., None] / 255
    red = a[60:140][m[60:140, :, 0] < .02].mean(0)
    m[:14, 176:] = 0                                                           # the sky beyond the edge of the cloth
    cloth = np.repeat(noise(208, 200, 3, 5)[..., None], 3, 2) * 22 - 11 + red
    return put(cv, Image.fromarray(np.clip(a * (1 - m) + cloth * m, 0, 255).astype(np.uint8)), box[0], box[1])


@scene
def sc21_fire():
    """A fort on fire at night by the river, 1789."""
    return view("ep06_lynamde_b7", 790, 0, 746, True)


@scene
def sc23a_hills():
    """Yen The: wooded hills and a hamlet."""
    cv = canvas(forest_river().crop((330, 120, 1536, 924)))
    h = cut("ep04_haibatrung_b8", [(1050, 556), (1060, 500), (1110, 440), (1140, 390), (1260, 370), (1330, 300), (1536, 290), (1536, 560)], ink=95)
    return tint(put(cv, size(flip(h), k=1.1), -10, 390), (1, .97, .88))


@scene
def sc25_valley():
    """The Dien Bien valley among its mountains."""
    cv = canvas(forest_river().crop((420, 60, 1536, 804)))
    for y in (780, 560):
        put(cv, size(piece("ep04_haibatrung_card", (860, 232, 1536, 330)), w=W), 0, y)
    return put(cv, rice_edge(1560), -10, 660)


@scene
def sc25b_river():
    """The Ben Hai River, quiet, on the 17th parallel."""
    return tint(canvas(piece("ep14_lythaito1010_b10", (640, 330, 1400, 837))), (.86, .95, 1.0), (0, 4, 10), sat=.8)


@scene
def sc27_delta():
    """Harvest time in the delta."""
    return flip(delta(size(piece("ep04_haibatrung_card", (860, 0, 1536, 170)), w=W), 0))


@scene
def sc16_river():
    """1285: boats on the river, big ships behind."""
    return view("ep13_lehoan981_b5", 0, 0, 1536, True)


@scene
def sc17b_dusk():
    """The stone citadel under a burning sky, 1407."""
    return wash(tint(flip(sc17b_stone()), sat=.85), [(0, (255, 120, 80)), (.45, (255, 168, 110)), (1, (150, 120, 140))])


@scene
def sc04b_harbour():
    """A Cham harbour: trading ships come in, a tower on the shore."""
    cv = canvas()
    sky = size(piece("title", (640, 230, 1400, 669)), w=W)
    put(cv, sky, 0, 560 - sky.height)
    sea = flip(piece("ep04_haibatrung_b8", (560, 555, 1536, 722)).resize((W, 480), Image.LANCZOS))
    put(cv, fade(sea, top=8), 0, 556)
    put(cv, land([(-20, 690), (150, 690), (320, 716), (470, 780), (600, 880), (680, 1040), (-20, 1040)]), 0, 0)
    t = cham_tower(620, seed=11)
    put(cv, t, 20, 780 - t.height)
    g = flip(size(cut("ep05_batrieu_b7", [(985, 1024), (1000, 960), (1090, 905), (1170, 890), (1150, 850), (1230, 770), (1400, 680), (1536, 730), (1536, 1024)], ink=100), k=.8))
    return put(cv, g, 0, H - g.height)


@scene
def sc04c_stilts():
    """Houses and reeds in the morning mist of the low land."""
    cv = view("ep14_lythaito1010_b5", 890, 100, 646)
    r = reeds(620)
    put(cv, r, W - r.width, H - r.height)
    return put(cv, flip(r), -120, H - r.height + 60)


@scene
def sc22_ship():
    """A steam-and-sail warship off Da Nang, 1858."""
    cv = canvas()
    sky = size(piece("ep15_lythuongkiet1077_card", (640, 0, 1536, 440)), w=W)
    put(cv, sky, 0, 700 - sky.height)
    sea = size(piece("ep04_haibatrung_b8", (850, 555, 1536, 960)), w=W)
    put(cv, fade(sea, top=8), 0, 640)
    sh = warship(980, col=(38, 36, 52), seed=22)
    put(cv, sh, 330, 830 - sh.height)
    s2 = warship(330, col=(38, 36, 52), seed=23)
    return put(cv, s2, 40, 690 - s2.height)


@scene
def sc24_hanoi():
    """Hanoi, August 1945: the iron bridge and the Red River at sunrise."""
    cv = canvas(piece("ep04_haibatrung_card", (836, 0, 1536, 467)))
    return put(cv, truss_bridge(1700, 5, 250, pier=120), -80, 330)


@scene
def sc26b_sea():
    """A small boat alone on a wide sea at dusk."""
    cv = canvas(piece("ep04_haibatrung_b8", (560, 210, 1536, 861)))
    b = size(cut("ep03_trieuda_b1", [(925, 700), (980, 700), (985, 600), (1040, 560), (1095, 590), (1105, 690), (1150, 700), (1130, 790), (950, 790)], ink=105), w=230)
    return put(cv, b, 640, 640)


@scene
def sc04b_tower():
    """A Cham brick tower seen from near, evening."""
    return wash(near(sc04b_towers(), 700, 150, 836, True), [(0, (255, 206, 170)), (.6, (255, 226, 196)), (1, (226, 206, 206))])


@scene
def sc04c_port():
    """Oc Eo: loaded boats coming in."""
    return near(sc04c_delta(), 330, 210, 1100, True)


@scene
def sc17_ships():
    """Bach Dang 1288: the last ships before the red sun, stakes in the water."""
    return near(sc17_stakes(), 380, 40, 900, True)


@scene
def sc19_scroll():
    """Paper, brush and ink: exams and laws of the Hong Duc years."""
    return near(sc19_steles(), 0, 400, 890)


@scene
def sc20_far():
    """Torches far out on the river at night, 1785."""
    return near(sc20_night(), 0, 20, 860, True)


@scene
def sc21b_river():
    """The walled capital seen from the river."""
    return tint(near(sc21b_capital(), 120, 130, 1180, True), (1, .94, .84))


@scene
def sc23_ship():
    """A steamer sets out, early 20th century."""
    return near(sc23_steamer(), 420, 230, 860, True)


@scene
def sc24_flag():
    """The red flag with a yellow star over the river and the fields."""
    return view("ep06_lynamde_b10", 505, 0, 890)


@scene
def sc27_ship():
    """A cargo ship ready to sail."""
    return near(sc27_port(), 20, 250, 960, True)


@scene
def sc17b_gate():
    """The gate of the stone citadel, near."""
    return near(sc17b_stone(), 330, 230, 880, True)


# ---------------------------------------------------------------- run

def main():
    args = sys.argv[1:]
    out = ART
    if "--out" in args:
        i = args.index("--out")
        out = Path(args[i + 1])
        del args[i:i + 2]
    if "--list" in args:
        for n, f in SCENES.items():
            print(n, "-", (f.__doc__ or "").strip())
        return
    out.mkdir(parents=True, exist_ok=True)
    for n in args or SCENES:
        random.seed(n)
        im = finish(SCENES[n](), sum(map(ord, n)))
        im.save(out / (n + ".webp"), quality=88, method=6)
        print(n, (out / (n + ".webp")).stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
