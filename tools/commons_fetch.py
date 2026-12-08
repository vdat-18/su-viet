"""Download chosen Wikimedia Commons files (license pre-checked) and append credits. Usage: python tools/commons_fetch.py"""
import re, io, requests
from PIL import Image
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
API = "https://commons.wikimedia.org/w/api.php"
UA = {"User-Agent": "history-game-asset-research/0.1 (educational project)"}
JOBS = [  # (commons title, output name, crop top fraction)
    ("File:Tuong Ly Thuong Kiet, DNQT.jpg", "p_ly_thuong_kiet", 0.0),
]
credits = []
for title, out, top in JOBS:
    r = requests.get(API, headers=UA, timeout=30, params={"action": "query", "format": "json", "titles": title,
        "prop": "imageinfo", "iiprop": "url|extmetadata", "iiurlwidth": 1400}).json()
    p = next(iter(r["query"]["pages"].values()))["imageinfo"][0]
    md = p["extmetadata"]
    lic = md["LicenseShortName"]["value"]
    art = re.sub("<[^>]+>", "", md.get("Artist", {}).get("value", "unknown")).strip()
    import time
    for attempt in range(4):
        resp = requests.get(p["thumburl"], headers=UA, timeout=60)
        if resp.status_code == 200 and resp.headers.get("content-type", "").startswith("image"):
            break
        print("retry", resp.status_code, resp.headers.get("content-type"))
        time.sleep(5 * (attempt + 1))
    data = resp.content
    im = Image.open(io.BytesIO(data)).convert("RGB")
    s = min(im.size)
    y0 = int((im.height - s) * top)
    im = im.crop((0, y0, im.width if im.width == s else s, y0 + s)) if im.width <= im.height else im.crop(((im.width - s) // 2, 0, (im.width - s) // 2 + s, s))
    im = im.resize((1254, 1254), Image.LANCZOS)
    im.save(ROOT / "assets" / "art" / f"{out}.webp", quality=86, method=6)
    credits.append(f"- `{out}.webp` — {title} — {lic} — {art} — https://commons.wikimedia.org/wiki/{title.replace(' ', '_')}")
    print("saved", out, lic)
c = ROOT / "docs" / "credits.md"
head = "" if c.exists() else "# Credits\n\nImages from Wikimedia Commons (license verified at download time; cropped/resized).\n\n"
with open(c, "a", encoding="utf-8") as f:
    f.write(head + "\n".join(credits) + "\n")
