"""Contact sheets of smoke_ui screenshots. Usage: python tools/smoke_ui_sheet.py <dir> <cfg> [cols=3] [rows=3]"""
import sys, glob, os
from PIL import Image, ImageDraw
d, cfg = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 3
rows = int(sys.argv[4]) if len(sys.argv) > 4 else 3
files = sorted(glob.glob(f"{d}/{cfg}_*.png"))
w = 1680 // cols
for s in range(0, len(files), cols * rows):
    chunk = files[s:s + cols * rows]
    im0 = Image.open(chunk[0]); h = int(w * im0.height / im0.width)
    sheet = Image.new("RGB", (w * cols, h * rows), "white")
    for i, f in enumerate(chunk):
        im = Image.open(f).convert("RGB").resize((w, h))
        ImageDraw.Draw(im).text((6, 4), os.path.basename(f)[len(cfg) + 1:-4], fill=(255, 0, 255))
        sheet.paste(im, ((i % cols) * w, (i // cols) * h))
    out = f"{d}/sheet_{cfg}_{s // (cols * rows)}.png"
    sheet.save(out); print(out)
