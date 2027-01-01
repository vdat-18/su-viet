#!/usr/bin/env python3
"""Take most pictures out of the web build's index.pck, so that a first visit downloads much less.

  python tools/split_art.py build/web     rewrite index.pck and write art_<code>.<hash>.pck next to it

Runs on the exported pack (tools/build_web.sh), so the project and the Windows / Android builds are not touched. In
index.pck stay the pictures every player meets at once (core_names: battle sprites, title, menu and Explore pictures, the
opening episodes FIRST), plus three new files read by src/core/artpack.gd:
  art_packs.json  {"version": 1, "packs": {code: {name, bytes}}, "pics": {picture: [w, h, offset, length, [codes]]}}
  art_tiny.bin    a 64 px WebP copy of the pictures that left (offset and length above), shown while its pack comes
  data.zip        the src/data .json files, compressed (a .pck is sent as it is, not gzipped)
The 3D view of the battles (src/view3d, its scripts and shaders) leaves too, as the pack "view3d": ArtPack.fetch_view3d().
Packs: one per episode with all the pictures it shows (one that two episodes show lies in both), "people" with every
portrait, "more" with what no episode names. The hash of the content is in the file name: two builds never mix."""
import collections
import hashlib
import io
import json
import re
import sys
import zipfile
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from size_report import read_pck, write_pck  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
VIEW3D, VIEW3D_STAYS = "src/view3d/", "src/view3d/scenes.gd"   # the timeline asks scenes.gd which battles have a 3D button
FIRST = ("ep00", "ep11")  # the first lesson, and the battle the First Tide opens
TINY_W = 64
CTEX = re.compile(r"^\.godot/imported/(.+)\.(?:webp|png)-[0-9a-f]{32}\.ctex$")
IMPORT = re.compile(r"^assets/art/([^/]+)\.(?:webp|png)\.import$")


def path_of(entry):
    return entry[0].rstrip(b"\0").decode("utf-8")


def episode_pictures(folder=ROOT / "src" / "data" / "episodes"):
    """{code: set of names an episode's data can mean: every id-like string, and p_<it> for the speakers}"""
    out = {}

    def walk(v, found):
        if isinstance(v, dict):
            for x in v.values():
                walk(x, found)
        elif isinstance(v, list):
            for x in v:
                walk(x, found)
        elif isinstance(v, str) and re.fullmatch(r"\w+", v):
            found.update((v, "p_" + v))
    for f in sorted(folder.glob("ep*.json")):
        d = json.loads(f.read_text(encoding="utf-8"))
        found = {f.stem + "_card", f.stem + "_bg"}
        walk(d, found)
        out[f.stem.split("_")[0]] = found
    return out


def core_names(names, by_episode):
    first = (ROOT / "src" / "ui" / "first_run.gd").read_text(encoding="utf-8")
    shown = re.search(r"^const ART := \{(.*?)\}", first, re.M)
    if not shown:
        raise SystemExit("ERROR: split_art: the pictures of first_run.gd (const ART) were not found")
    keep = set(re.findall(r': "(\w+)"', shown.group(1))) | {"title", "p_ong_su", "p_ong_thay"}
    hub = (ROOT / "src" / "ui" / "hub_parts.gd").read_text(encoding="utf-8")
    shelves = re.findall(r"^const (?:TONE_)?ART := \{(.*?)\}", hub, re.M | re.S)
    if len(shelves) != 2:
        raise SystemExit("ERROR: split_art: the pictures of hub_parts.gd (const ART, TONE_ART) were not found")
    keep |= set(re.findall(r'\["(\w+)"', "".join(shelves)))
    for code in FIRST:
        keep |= by_episode[code]
    return {n for n in names if n in keep or n.startswith(("spr_", "bg_"))}


def plan(names, by_episode=None):
    """(names that stay, {code: sorted names}) for the picture names in the game."""
    by_episode = by_episode or episode_pictures()
    core = core_names(names, by_episode)
    away = set(names) - core
    packs = {c: sorted(away & found) for c, found in by_episode.items()}
    packs["people"] = sorted(n for n in away if n.startswith("p_"))
    placed = set().union(*packs.values())
    packs["more"] = sorted(away - placed)
    return core, {c: v for c, v in packs.items() if v}


def webp_of(ctex):
    """The WebP inside an imported picture (see ArtPack.picture)."""
    n = int.from_bytes(ctex[52:56], "little")
    if ctex[:4] != b"GST2" or ctex[56:60] != b"RIFF" or 56 + n > len(ctex):
        raise SystemExit("ERROR: split_art: an imported picture has an unknown format")
    return ctex[56:56 + n]


def tiny(ctex):
    im = Image.open(io.BytesIO(webp_of(ctex)))
    size = im.size
    out = io.BytesIO()
    im.convert("RGB").resize((TINY_W, max(1, round(TINY_W * im.height / im.width))), Image.LANCZOS).save(
        out, "WEBP", quality=40, method=6)
    return size, out.getvalue()


def zipped(entries):
    out = io.BytesIO()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for e in entries:
            info = zipfile.ZipInfo(path_of(e), (2000, 1, 1, 0, 0, 0))  # the same files give the same bytes
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, e[1])
    return out.getvalue()


def pack_of(folder, code, header, version, entries):
    tmp = folder / "art.tmp"
    write_pck(tmp, header, version, entries)
    blob = tmp.read_bytes()
    name = "art_%s.%s.pck" % (code, hashlib.sha256(blob).hexdigest()[:8])
    tmp.replace(folder / name)
    return {"name": name, "bytes": len(blob)}


def split(folder):
    folder = Path(folder)
    pck, page = folder / "index.pck", folder / "index.html"
    before = pck.stat().st_size
    header, version, files = read_pck(pck)
    if any(path_of(e) == "art_packs.json" for e in files):
        raise SystemExit("ERROR: split_art: %s is already split" % pck)
    parts, tex = collections.defaultdict(list), {}  # picture -> its entries; -> its .ctex
    for e in files:
        p = path_of(e)
        m = IMPORT.match(p)
        if m:
            parts[m.group(1)].append(e)
    for e in files:
        m = CTEX.match(path_of(e))
        if m and m.group(1) in parts:
            parts[m.group(1)].append(e)
            tex[m.group(1)] = e[1]
    odd = [n for n, es in parts.items() if len(es) != 2 or n not in tex]
    if odd or not parts:
        raise SystemExit("ERROR: split_art: pictures without exactly one .import and one .ctex: %s" % (odd or "none found"))
    core, packs = plan(set(parts))
    for old in folder.glob("art_*.pck"):
        old.unlink()
    index = {}
    for code, names in packs.items():
        index[code] = pack_of(folder, code, header, version, [e for n in names for e in parts[n]])
    view = [e for e in files if path_of(e).startswith(VIEW3D) and not path_of(e).startswith(VIEW3D_STAYS)]
    if view:
        index["view3d"] = pack_of(folder, "view3d", header, version, view)
    pics, small = {}, bytearray()
    where = collections.defaultdict(list)
    for code, names in packs.items():
        for n in names:
            where[n].append(code)
    for n in sorted(where):
        size, blob = tiny(tex[n])
        if where[n] == ["more"]:
            blob = b""  # no screen shows it: no copy to carry (ArtPack.tiny gives a plain one)
        # the first pack is the one asked for when no episode is open: a portrait's is "people", else its own episode's
        own = "people" if n.startswith("p_") else n.split("_")[0]
        pics[n] = [size[0], size[1], len(small), len(blob), sorted(where[n], key=lambda c: (c != own, index[c]["bytes"]))]
        small += blob
    gone = {id(e) for n in where for e in parts[n]}
    data = [e for e in files if path_of(e).startswith("src/data/") and path_of(e).endswith(".json")]
    gone |= {id(e) for e in data + view}
    text = json.dumps({"version": 1, "packs": index, "pics": pics}, separators=(",", ":")).encode("utf-8")
    stay = [e for e in files if id(e) not in gone]
    stay += [[n, b, 0] for n, b in ((b"art_packs.json", text), (b"art_tiny.bin", bytes(small)), (b"data.zip", zipped(data)))]
    for e in stay[-3:]:
        e[0] += bytes(-len(e[0]) % 4)  # paths are padded to 4 bytes
    write_pck(pck, header, version, stay)
    after = pck.stat().st_size
    if page.exists():  # the loading bar reads the pack size from the page
        page.write_bytes(page.read_bytes().replace(b'"index.pck":%d' % before, b'"index.pck":%d' % after))
    total = sum(v["bytes"] for v in index.values())
    big = max(index, key=lambda c: index[c]["bytes"])
    print("art split: index.pck %.2f -> %.2f MB; %d pictures stay, %d in %d packs (%.1f MB, largest %s %.2f MB); 1 MB = 10^6 bytes" % (
        before / 1e6, after / 1e6, len(core), len(where), len(index), total / 1e6, big, index[big]["bytes"] / 1e6))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    split(sys.argv[1])
