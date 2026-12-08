"""Rewrite assets/art/*.import to lossy WebP (usage: python tools/set_art_import.py [quality] [portrait_max_px]).
Portraits (p_*.webp) are only ever shown small, so they are capped to portrait_max_px (default 0 = no cap).
Sources stay untouched; Godot regenerates .ctex on next import. Original = compress/mode=0 (lossless)."""
import glob, os, re, sys
q = sys.argv[1] if len(sys.argv) > 1 else "0.85"
pmax = sys.argv[2] if len(sys.argv) > 2 else "0"
n = 0
for f in glob.glob("assets/art/*.webp.import"):
    s = open(f, encoding="utf-8").read()
    t = re.sub(r"compress/mode=\d+", "compress/mode=1", s)
    t = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + q, t)
    if os.path.basename(f).startswith("p_"):
        t = re.sub(r"process/size_limit=[0-9]+", "process/size_limit=" + pmax, t)
    if t != s:
        open(f, "w", encoding="utf-8", newline="\n").write(t); n += 1
print("updated", n)
