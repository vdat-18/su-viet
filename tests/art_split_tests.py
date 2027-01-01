#!/usr/bin/env python3
"""Tests of tools/split_art.py: the plan on the project's own pictures, and the split of a small made-up pack.
Usage: python tests/art_split_tests.py [build/web]   (with a folder: also checks that built pack against its packs)"""
import io
import json
import re
import struct
import sys
import tempfile
import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import size_report  # noqa: E402
import split_art as S  # noqa: E402

ok = fail = 0


def check(cond, what):
    global ok, fail
    ok, fail = ok + bool(cond), fail + (not cond)
    if not cond:
        print("FAIL " + what)


def ctex(size, colour):
    b = io.BytesIO()
    Image.new("RGB", size, colour).save(b, "WEBP")
    webp = b.getvalue()
    return b"GST2" + bytes(48) + struct.pack("<I", len(webp)) + webp


# ---- the plan
names = {f.name.split(".")[0] for f in (ROOT / "assets" / "art").glob("*.import")}
by_ep = S.episode_pictures()
core, packs = S.plan(names, by_ep)
away = set().union(*map(set, packs.values()))
check(core | away == names and not core & away, "every picture is in the core or in a pack, never both")
check({"title", "bg_arena", "s4_tide", "p_ong_su", "ep01_hongbang_b1", "sc00_forest", "p_ba_lai", "p_be_ti"} <= core, "the opening pictures stay")
check(all(n in core for n in names if n.startswith("spr_")), "battle sprites stay")
check(all(n in packs["people"] for n in away if n.startswith("p_")), "every portrait that left is in the portraits' pack")
for f in sorted((ROOT / "src/data/episodes").glob("ep*.json")):
    d, code = json.loads(f.read_text(encoding="utf-8")), f.stem.split("_")[0]
    need = {d.get("art", {}).get(k) for k in ("card", "bg")}
    for b in d.get("intro", []) + d.get("outro", []):
        need |= {b.get("art"), "p_" + b.get("who", "ong_su")}
    check((need & names) <= core | set(packs.get(code, [])), "%s: one pack has all it shows" % code)
code = "\n".join(f.read_text(encoding="utf-8") for f in (ROOT / "src").rglob("*.gd"))
data = "\n".join(f.read_text(encoding="utf-8") for f in (ROOT / "src/data").glob("**/*.json") if "_drafts" not in str(f))
said = set(re.findall(r'"(\w+)"', code + data))
check(not [n for n in packs.get("more", []) if n in said], "nothing the game names is in the 'more' pack")

# ---- the 3D view is a pack of its own on the web: nobody outside may need it at compile time
for f in (ROOT / "src").rglob("*.gd"):
    if "view3d" not in f.relative_to(ROOT).parts:
        early = [p for p in re.findall(r'preload\("(res://src/view3d/[^"]+)', f.read_text(encoding="utf-8")) if p != "res://" + S.VIEW3D_STAYS]
        check(not early, "%s preloads %s, which is not in index.pck" % (f.name, early))

# ---- a small pack
with tempfile.TemporaryDirectory() as d:
    d = Path(d)
    header = bytearray(112)
    header[:4] = b"GDPC"
    struct.pack_into("<5I", header, 4, 3, 4, 7, 2, 2)
    struct.pack_into("<Q", header, 24, 112)
    doc = '{"vi":"Sử Việt"}'.encode()
    files = [[b"src/data/a.json\0", doc, 0], [b"src/b.gdc\0\0\0", b"code", 0],
             [b"src/view3d/view3d.gdc\0\0\0", b"3d", 0], [b"src/view3d/scenes.gdc\0\0\0", b"who", 0]]
    for n in ("title", "ep13_lehoan981_b1", "p_le_hoan"):
        files.append([("assets/art/%s.webp.import" % n).encode(), n.encode(), 0])
        files.append([(".godot/imported/%s.webp-%s.ctex" % (n, "0" * 32)).encode(), ctex((102, 68), "red"), 0])
    pck = d / "index.pck"
    size_report.write_pck(pck, bytes(header), 3, files)
    (d / "index.html").write_text('{"index.pck":%d}' % pck.stat().st_size)
    S.split(d)
    got = {S.path_of(e): e[1] for e in size_report.read_pck(pck)[2]}
    index = json.loads(got["art_packs.json"])
    check("assets/art/title.webp.import" in got and "assets/art/p_le_hoan.webp.import" not in got, "the core keeps only its pictures")
    check("src/view3d/view3d.gdc" not in got and "src/view3d/scenes.gdc" in got, "the 3D view leaves, its list of battles stays")
    there = {S.path_of(e) for e in size_report.read_pck(d / index["packs"]["view3d"]["name"])[2]}
    check(there == {"src/view3d/view3d.gdc"}, "the 3D view is a pack of its own")
    check("src/data/a.json" not in got and zipfile.ZipFile(io.BytesIO(got["data.zip"])).read("src/data/a.json") == doc, "data files are in data.zip")
    check(index["pics"]["p_le_hoan"][4][0] == "people" and "ep13" in index["pics"]["p_le_hoan"][4], "a speaker's portrait lies in both packs")
    w, h, at, n, codes = index["pics"]["ep13_lehoan981_b1"]
    check((w, h) == (102, 68) and codes == ["ep13"], "size and pack in the index")
    check(Image.open(io.BytesIO(got["art_tiny.bin"][at:at + n])).width == S.TINY_W, "tiny copy")
    p = index["packs"]["ep13"]
    check(re.fullmatch(r"art_ep13\.[0-9a-f]{8}\.pck", p["name"]) and (d / p["name"]).stat().st_size == p["bytes"], "pack on disk")
    part = {S.path_of(e): e[1] for e in size_report.read_pck(d / p["name"])[2]}
    want = {S.path_of(e): e[1] for e in files}
    check(len(part) == 4 and all(want[k] == v for k, v in part.items()), "the pack holds the files unchanged")
    check(str(pck.stat().st_size) in (d / "index.html").read_text(), "page size updated")
    try:
        S.split(d)
        check(False, "a second split is refused")
    except SystemExit:
        check(True, "")

# ---- a real build
if len(sys.argv) > 1:
    web = Path(sys.argv[1])
    got = {S.path_of(e): e[1] for e in size_report.read_pck(web / "index.pck")[2]}
    index = json.loads(got["art_packs.json"])
    check({v["name"] for v in index["packs"].values()} == {f.name for f in web.glob("art_*.pck")}, "packs on disk = packs in the index")
    held = {}
    for c, v in index["packs"].items():
        check((web / v["name"]).stat().st_size == v["bytes"], c + ": size")
        held[c] = {S.path_of(e) for e in size_report.read_pck(web / v["name"])[2]}
    inside = {m.group(1) for m in map(S.IMPORT.match, got) if m}
    check(inside | set(index["pics"]) == names, "no picture lost: %s" % sorted(names - inside - set(index["pics"]))[:5])
    for n, v in index["pics"].items():
        check(all(any("/%s." % n in p for p in held[c]) for c in v[4]), n + " is in its packs")

print("%d ok, %d fail" % (ok, fail))
sys.exit(1 if fail else 0)
