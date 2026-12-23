#!/usr/bin/env python3
"""Size report of the web build: size and gzip size (level 6) of every file in a play folder, plus budgets.

Usage:  python tools/size_report.py [folder] [--json out.json] [--no-fail] [--all]
  folder    default build/site/play, else build/web
  --json    also write {wasm, pck, voice, ...} sizes (bytes) for docs and for tests/web_shell_check.py
  --no-fail print budget misses as warnings and exit 0
  --all     also gzip the .pck files (slow, they hardly shrink; skipped by default)
Budgets (audit r17): wasm gzip under 12 MiB, index.pck under 45 MiB, page shell (index.html) under 20 KiB,
each narration pack voice_<episode>.pck under 4 MiB (they are fetched on demand, not on the first visit).
Exit code 1 when a budget is missed."""
import json
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MIB = 1048576
BUDGETS = (  # (label, file name, which size, limit in bytes)
    ("index.wasm gzip", "index.wasm", "gzip", 12 * MIB),
    ("index.pck", "index.pck", "raw", 45 * MIB),
    ("index.html (page shell)", "index.html", "raw", 20 * 1024),
)


VOICE_PACK_BUDGET = 4 * MIB


def is_voice_pack(name):
    """voice_<episode>.pck (per-episode narration), not the legacy single voice.pck."""
    return name.startswith("voice_") and name.endswith(".pck")


def gzip_size(path):
    c = zlib.compressobj(6, zlib.DEFLATED, 31)
    n = 0
    with open(path, "rb") as f:
        while True:
            chunk = f.read(1 << 20)
            if not chunk:
                break
            n += len(c.compress(chunk))
    return n + len(c.flush())


def measure(folder, gzip_pck=False):
    """{name: {"raw": bytes, "gzip": bytes or None}} for the files of a folder (not recursive)."""
    out = {}
    for f in sorted(Path(folder).iterdir()):
        if not f.is_file():
            continue
        skip = f.suffix == ".pck" and not gzip_pck
        out[f.name] = {"raw": f.stat().st_size, "gzip": None if skip else gzip_size(f)}
    return out


def summary(files):
    """The numbers the docs and the game constants are compared with."""
    def raw(n):
        return files.get(n, {}).get("raw", 0)
    packs = [v["raw"] for n, v in files.items() if is_voice_pack(n)]
    legacy = raw("voice.pck")
    has_manifest = "voice_manifest.json" in files
    # first visit: wasm + index.pck; the narration only if the game has no manifest and falls back to voice.pck
    first_voice = legacy if (legacy and not (has_manifest and packs)) else 0
    return {"voice_packs": len(packs), "voice_packs_total": sum(packs), "voice_pack_max": max(packs, default=0),
            "voice_legacy": legacy, "first_visit": raw("index.wasm") + raw("index.pck") + first_voice,
            "manifest": raw("voice_manifest.json"),
            "wasm": raw("index.wasm"), "wasm_gzip": files.get("index.wasm", {}).get("gzip") or 0,
            "pck": raw("index.pck"), "voice": legacy or sum(packs), "shell": raw("index.html"),
            "total": sum(v["raw"] for v in files.values())}


def check_budgets(files):
    """List of human-readable budget misses (empty = fine). A missing file is skipped, not a miss."""
    bad = []
    for label, name, kind, limit in BUDGETS:
        v = files.get(name, {}).get(kind)
        if v is not None and v > limit:
            bad.append("%s is %.1f MiB (budget %.1f MiB)" % (label, v / MIB, limit / MIB) if limit >= MIB
                       else "%s is %.1f KiB (budget %.1f KiB)" % (label, v / 1024, limit / 1024))
    for n, v in files.items():
        if is_voice_pack(n) and v["raw"] > VOICE_PACK_BUDGET:
            bad.append("%s is %.1f MiB (budget %.1f MiB per narration pack)" % (n, v["raw"] / MIB, VOICE_PACK_BUDGET / MIB))
    return bad


def fmt(n):
    return "-" if n is None else ("%.2f MiB" % (n / MIB) if n >= MIB else "%.1f KiB" % (n / 1024))


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    jpath = None
    if "--json" in argv:
        i = argv.index("--json")
        jpath = argv[i + 1]
        args = [a for a in args if a != jpath]
    folder = Path(args[0]) if args else None
    if folder is None:
        folder = next((p for p in (ROOT / "build/site/play", ROOT / "build/web") if (p / "index.html").exists()), None)
    if folder is None or not folder.is_dir():
        print("size_report: no build found (run tools/build_web.sh first)")
        return 1
    files = measure(folder, "--all" in argv)
    print("Size report of %s" % folder)
    print("  %-34s %12s %12s" % ("file", "size", "gzip -6"))
    for name, v in files.items():
        print("  %-34s %12s %12s" % (name, fmt(v["raw"]), fmt(v["gzip"])))
    s = summary(files)
    print("  total %s; first visit moves wasm + index.pck%s = %s (wasm gzip: %s)" % (
        fmt(s["total"]), " (+ voice.pck)" if s["first_visit"] > s["wasm"] + s["pck"] else "", fmt(s["first_visit"]),
        fmt(s["wasm"] and s["wasm_gzip"])))
    if s["voice_packs"]:
        print("  narration: %d packs fetched on demand, %s in all, largest %s" % (
            s["voice_packs"], fmt(s["voice_packs_total"]), fmt(s["voice_pack_max"])))
    if jpath:
        Path(jpath).write_text(json.dumps(s, indent=1), encoding="utf-8")
    bad = check_budgets(files)
    for b in bad:
        print("  OVER BUDGET: " + b)
    if not bad:
        print("  budgets OK")
    return 0 if (not bad or "--no-fail" in argv) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
