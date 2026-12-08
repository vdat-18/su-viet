"""Rewrite assets/art/*.import to lossy WebP (usage: python tools/set_art_import.py [quality]).
Sources stay untouched; Godot regenerates .ctex on next import. Original = compress/mode=0 (lossless)."""
import glob, re, sys
q = sys.argv[1] if len(sys.argv) > 1 else "0.85"
only_webp = True
n = 0
for f in glob.glob("assets/art/*.webp.import"):
    s = open(f, encoding="utf-8").read()
    t = re.sub(r"compress/mode=\d+", "compress/mode=1", s)
    t = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + q, t)
    if t != s:
        open(f, "w", encoding="utf-8", newline="\n").write(t); n += 1
print("updated", n)
