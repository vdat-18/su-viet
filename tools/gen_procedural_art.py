"""Offline, free placeholder art: folk-print style scenes and portraits drawn with code (no AI/API).
Fills every image name listed in tools/.cache/missing_art.txt (or given as args) that does not exist yet.
These are placeholders: gen_assets.py skips existing files, so delete a file to let AI art replace it later.
Usage: python tools/gen_procedural_art.py [name ...]"""
import hashlib
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
EPS = ROOT / "src" / "data" / "episodes"
S = 2  # supersample
W, H = 1280, 853
PAPER = (240, 226, 190)
INK = (46, 34, 28)
RED = (178, 44, 38)
GOLD = (222, 168, 62)


def hexc(s, default=(120, 80, 60)):
    try:
        s = s.lstrip("#")
        return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
    except Exception:
        return default


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def rng_for(name):
    return random.Random(int(hashlib.md5(name.encode()).hexdigest()[:8], 16))


def episode_of(name):
    ep = name.split("_b")[0] if "_b" in name else name.rsplit("_", 1)[0]
    f = EPS / f"{ep}.json"
    return json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}


def grain(img, r):
    px = img.load()
    for _ in range(img.width * img.height // 40):
        x, y = r.randrange(img.width), r.randrange(img.height)
        c = px[x, y]
        d = r.randint(-14, 8)
        px[x, y] = tuple(max(0, min(255, v + d)) for v in c)
    return img


def banner(d, x, y, h, col, s=S):
    d.line([(x, y), (x, y - h)], fill=INK, width=4 * s)
    d.polygon([(x, y - h), (x + 70 * s, y - h + 14 * s), (x, y - h + 40 * s)], fill=col, outline=INK)


def soldier(d, x, y, sc, col, r, spear=True):
    s = S * sc
    d.ellipse([x - 9 * s, y - 62 * s, x + 9 * s, y - 44 * s], fill=INK)
    d.polygon([(x - 13 * s, y - 44 * s), (x + 13 * s, y - 44 * s), (x + 17 * s, y), (x - 17 * s, y)], fill=col, outline=INK)
    d.pieslice([x - 14 * s, y - 70 * s, x + 14 * s, y - 48 * s], 180, 360, fill=col, outline=INK)
    if spear:
        d.line([(x + 18 * s, y + 6 * s), (x + 22 * s, y - 100 * s)], fill=INK, width=int(3 * s))
        d.polygon([(x + 22 * s, y - 112 * s), (x + 17 * s, y - 98 * s), (x + 27 * s, y - 98 * s)], fill=INK)


def boat(d, x, y, sc, col):
    s = S * sc
    d.polygon([(x - 80 * s, y - 14 * s), (x + 80 * s, y - 14 * s), (x + 56 * s, y + 14 * s), (x - 56 * s, y + 14 * s)], fill=col, outline=INK)
    d.line([(x, y - 14 * s), (x, y - 90 * s)], fill=INK, width=int(4 * s))
    d.polygon([(x, y - 88 * s), (x + 52 * s, y - 58 * s), (x, y - 32 * s)], fill=(236, 220, 180), outline=INK)


def seal(d, x, y, s=S):
    d.rectangle([x, y, x + 54 * s, y + 54 * s], fill=RED)
    d.line([(x + 12 * s, y + 14 * s), (x + 42 * s, y + 14 * s)], fill=PAPER, width=int(5 * s))
    d.line([(x + 27 * s, y + 14 * s), (x + 27 * s, y + 44 * s)], fill=PAPER, width=int(5 * s))
    d.line([(x + 12 * s, y + 32 * s), (x + 42 * s, y + 32 * s)], fill=PAPER, width=int(4 * s))


def scene(name, kind):
    r = rng_for(name)
    ep = episode_of(name)
    mode = ep.get("mode", {})
    accent = hexc(mode.get("faction_color", "#7a4a2a"))
    water = mode.get("terrain", "water") != "land"
    idx = 0
    if "_b" in name and name.rsplit("_b", 1)[1].isdigit():
        idx = int(name.rsplit("_b", 1)[1])
    fog = mode.get("modifier") == "fog"
    # time of day by beat index: dawn, day, dusk, night cycle
    tod = [(250, 214, 150), (236, 226, 190), (240, 170, 110), (60, 66, 96)][idx % 4 if kind == "beat" else 1]
    night = (idx % 4 == 3) and kind == "beat"
    w, h = W * S, H * S
    img = Image.new("RGB", (w, h), tod)
    d = ImageDraw.Draw(img)
    for y in range(h):  # sky gradient
        t = y / h
        d.line([(0, y), (w, y)], fill=mix(tod, mix(PAPER, (255, 245, 220), 0.3) if not night else (24, 28, 52), t * 0.8))
    # sun / moon
    sx, sy = r.randint(w // 5, 4 * w // 5), r.randint(h // 10, h // 4)
    d.ellipse([sx - 70 * S, sy - 70 * S, sx + 70 * S, sy + 70 * S], fill=(246, 244, 226) if night else RED)
    # layered mountains
    base = int(h * 0.55)
    for layer in range(3):
        col = mix(accent, (60, 80, 70), layer / 2)
        col = mix(col, tod, 0.35 + 0.15 * (2 - layer))
        pts = [(0, h)]
        y0 = base - (2 - layer) * 70 * S
        x = 0
        while x <= w + 120 * S:
            pts.append((x, y0 - r.randint(30, 150) * S * (1 + layer * 0.2)))
            x += r.randint(140, 260) * S
        pts += [(w, h)]
        d.polygon(pts, fill=col)
    ground = int(h * 0.64)
    if water:
        d.rectangle([0, ground, w, h], fill=mix((40, 98, 120), tod, 0.15))
        for _ in range(70):  # wave arcs
            x, y = r.randint(0, w), r.randint(ground + 20 * S, h - 10)
            wd = r.randint(30, 90) * S
            d.arc([x, y, x + wd, y + 22 * S], 200, 340, fill=(220, 236, 232), width=3 * S)
        boats = r.randint(1, 3 + (1 if kind != "card" else 0))
        for i in range(boats):
            boat(d, r.randint(200, w - 200) , r.randint(ground + 60 * S, h - 120 * S), r.uniform(0.9, 1.5), mix(accent, INK, 0.3))
    else:
        d.rectangle([0, ground, w, h], fill=mix((118, 132, 78), tod, 0.2))
        for _ in range(40):  # grass ticks
            x, y = r.randint(0, w), r.randint(ground, h)
            d.line([(x, y), (x + r.randint(-6, 6) * S, y - r.randint(8, 22) * S)], fill=(84, 104, 56), width=2 * S)
        d.polygon([(0, h), (w * 0.35, ground + 10 * S), (w * 0.5, ground + 10 * S), (w * 0.2, h)], fill=mix((190, 160, 110), tod, 0.2))  # road
    if water:  # sandy bank in the foreground so figures do not stand on the river
        pts = [(0, h)]
        for x in range(0, w + 80 * S, 80 * S):
            pts.append((x, int(h * 0.86) + r.randint(-14, 14) * S))
        pts.append((w, h))
        d.polygon(pts, fill=mix((196, 170, 118), tod, 0.2))
    # figures
    n = r.randint(3, 6) if kind != "card" else r.randint(4, 7)
    for i in range(n):
        x = r.randint(120, w - 120)
        y = r.randint(int(h * 0.74), h - 40 * S) if not water else r.randint(int(h * 0.93), h - 24 * S)
        sc = 1.0 + (y / h - 0.7) * 2.6
        soldier(d, x, y, sc, accent if i % 3 else mix(accent, RED, 0.6), r)
    for i in range(r.randint(1, 3)):
        banner(d, r.randint(100, w - 160), int(h * 0.9), r.randint(220, 380) * S // S, RED if i % 2 == 0 else GOLD)
    if fog:
        fogl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        fd = ImageDraw.Draw(fogl)
        for _ in range(26):
            x, y = r.randint(-100, w), r.randint(int(h * 0.45), h)
            fd.ellipse([x, y, x + r.randint(300, 700) * S, y + r.randint(60, 140) * S], fill=(240, 240, 235, 70))
        img = Image.alpha_composite(img.convert("RGBA"), fogl.filter(ImageFilter.GaussianBlur(26 * S))).convert("RGB")
        d = ImageDraw.Draw(img)
    # folk-print border + seal
    d.rectangle([14 * S, 14 * S, w - 14 * S, h - 14 * S], outline=INK, width=5 * S)
    d.rectangle([26 * S, 26 * S, w - 26 * S, h - 26 * S], outline=GOLD, width=2 * S)
    seal(d, w - 100 * S, h - 100 * S)
    img = img.resize((W, H), Image.LANCZOS)
    return grain(img, r)


PORTRAIT_COL = {
    "p_be_lua": (120, 160, 90), "p_be_mo": (170, 120, 80), "p_be_say": (140, 110, 160),
    "p_co_be_cheo_do": (200, 120, 90), "p_linh_tre_lam_son": (90, 130, 100), "p_ly_thuong_kiet": (190, 60, 50),
    "p_o_ma_nhi": (80, 80, 120), "p_quach_quy": (150, 90, 60), "p_thu_sinh": (100, 120, 150),
    "p_toa_do": (160, 140, 80), "p_tran_hung_dao": (170, 40, 40), "p_tran_khanh_du": (120, 90, 70),
    "p_tran_thu_do": (90, 100, 140),
}


def portrait(name):
    r = rng_for(name)
    base = PORTRAIT_COL.get(name, (130, 100, 80))
    n = 1254
    w = n * S
    img = Image.new("RGB", (w, w), PAPER)
    d = ImageDraw.Draw(img)
    for y in range(w):
        d.line([(0, y), (w, y)], fill=mix(mix(base, PAPER, 0.7), PAPER, y / w))
    cx, cy = w // 2, int(w * 0.5)
    d.ellipse([cx - 480 * S, cy - 480 * S, cx + 480 * S, cy + 480 * S], fill=mix(base, PAPER, 0.45), outline=INK, width=6 * S)
    # shoulders / robe
    d.pieslice([cx - 420 * S, int(w * 0.62), cx + 420 * S, int(w * 1.35)], 180, 360, fill=base, outline=INK, width=6 * S)
    d.polygon([(cx - 70 * S, int(w * 0.66)), (cx, int(w * 0.84)), (cx + 70 * S, int(w * 0.66))], fill=RED, outline=INK)
    # neck, head
    skin = (232, 196, 154)
    d.rectangle([cx - 46 * S, int(w * 0.55), cx + 46 * S, int(w * 0.68)], fill=skin, outline=INK, width=4 * S)
    d.ellipse([cx - 150 * S, cy - 250 * S, cx + 150 * S, cy + 90 * S], fill=skin, outline=INK, width=6 * S)
    # eyes, brows, mouth
    for sgn in (-1, 1):
        ex = cx + sgn * 62 * S
        d.ellipse([ex - 14 * S, cy - 90 * S, ex + 14 * S, cy - 70 * S], fill=INK)
        d.line([(ex - 34 * S, cy - 118 * S + sgn * 4 * S), (ex + 30 * S, cy - 122 * S - sgn * 4 * S)], fill=INK, width=7 * S)
    d.arc([cx - 44 * S, cy - 10 * S, cx + 44 * S, cy + 40 * S], 20, 160, fill=RED, width=6 * S)
    # headwear by hash: hat, topknot or cap
    k = r.randint(0, 2)
    if k == 0:  # conical hat
        d.polygon([(cx - 260 * S, cy - 190 * S), (cx + 260 * S, cy - 190 * S), (cx, cy - 480 * S)], fill=mix(GOLD, PAPER, 0.3), outline=INK)
    elif k == 1:  # topknot + cloth
        d.ellipse([cx - 52 * S, cy - 360 * S, cx + 52 * S, cy - 250 * S], fill=INK)
        d.rectangle([cx - 150 * S, cy - 262 * S, cx + 150 * S, cy - 222 * S], fill=RED, outline=INK)
    else:  # official cap
        d.rectangle([cx - 170 * S, cy - 330 * S, cx + 170 * S, cy - 230 * S], fill=INK)
        d.rectangle([cx - 120 * S, cy - 400 * S, cx + 120 * S, cy - 330 * S], fill=INK)
    if r.random() < 0.4:  # beard
        d.polygon([(cx - 70 * S, cy + 30 * S), (cx + 70 * S, cy + 30 * S), (cx, cy + 190 * S)], fill=(210, 205, 200), outline=INK)
    d.rectangle([20 * S, 20 * S, w - 20 * S, w - 20 * S], outline=INK, width=6 * S)
    seal(d, w - 110 * S, w - 110 * S)
    img = img.resize((n, n), Image.LANCZOS)
    return grain(img, r)


def main():
    names = sys.argv[1:]
    if not names:
        mf = ROOT / "tools" / ".cache" / "missing_art.txt"
        names = mf.read_text().split() if mf.exists() else []
    done = 0
    for name in names:
        out = ART / f"{name}.webp"
        if out.exists() or (ART / f"{name}.png").exists():
            continue
        if name.startswith("p_"):
            im = portrait(name)
        else:
            kind = "bg" if name.endswith("_bg") else "card" if name.endswith("_card") else "beat"
            im = scene(name, kind)
        im.save(out, quality=84, method=6)
        done += 1
        print("made", name)
    print("done", done)


if __name__ == "__main__":
    main()
