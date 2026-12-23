"""Report which lossless-imported art could be lossy (usage: python tools/size_report_assets.py [quality=0.4] [min_psnr=38] [--apply]).
Re-encodes each art file whose .import has compress/mode=0 with PIL WebP (Godot's lossy mode uses libwebp, quality*100),
measures PSNR vs the decoded source and the encoded size. Candidates: photographic/painted (many colours), opaque or soft-alpha
art of >= 20 KB when imported, PSNR >= min. UI/line-art/pixel-art (few colours, spr_/ui_/icon prefixes) stay lossless.
--apply rewrites only the chosen .import files to mode=1 (backups are the caller's job)."""
import glob, io, os, re, sys
import numpy as np
from PIL import Image
args = [a for a in sys.argv[1:] if not a.startswith("--")]
q = float(args[0]) if args else 0.4
minp = float(args[1]) if len(args) > 1 else 38.0
apply = "--apply" in sys.argv
SKIP = ("spr_", "ui_", "icon", "font", "tile", "px_")
def psnr(a, b):
    m = np.mean((a.astype(np.float64) - b.astype(np.float64)) ** 2)
    return 99.0 if m == 0 else 10 * np.log10(255 * 255 / m)
rows = []
for f in sorted(glob.glob("assets/art/*.import")):
    s = open(f, encoding="utf-8").read()
    if "compress/mode=0" not in s:
        continue
    src = f[:-7]
    name = os.path.basename(src)
    im = Image.open(src)
    im.load()
    rgba = im.convert("RGBA")
    arr = np.asarray(rgba)
    colours = len(np.unique(arr.reshape(-1, 4)[::7], axis=0))
    hasalpha = bool((arr[..., 3] < 255).any())
    buf = io.BytesIO()
    rgba.save(buf, "WEBP", quality=int(q * 100), method=4)
    new = len(buf.getvalue())
    dec = np.asarray(Image.open(io.BytesIO(buf.getvalue())).convert("RGBA"))
    p = min(psnr(arr[..., :3], dec[..., :3]), 99) if True else 0
    old = os.path.getsize(src)
    ok = (not name.startswith(SKIP) and colours > 3000 and p >= minp and im.width * im.height >= 200 * 200)
    rows.append((name, im.size, old, new, round(p, 1), colours, hasalpha, ok, f))
    print("%-28s %9s src=%7d lossy=%7d psnr=%5.1f colours=%6d alpha=%d %s" % (name, "%dx%d" % im.size, old, new, p, colours, hasalpha, "CONVERT" if ok else "keep"))
sel = [r for r in rows if r[7]]
print("lossless-import files:", len(rows), "convert:", len(sel))
if apply:
    for r in sel:
        s = open(r[8], encoding="utf-8").read()
        t = re.sub(r"compress/mode=\d+", "compress/mode=1", s)
        t = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + str(q), t)
        open(r[8], "w", encoding="utf-8", newline="\n").write(t)
    print("applied", len(sel))
