#!/usr/bin/env python3
"""Checks the UI string tables (src/data/ui.json + src/data/ui/*.json, merged by Loc at start-up).

  * every entry has non-empty "vi" and "en"; "en" does not contain Vietnamese letters; same % placeholders
  * keys defined twice with different text (later file wins, in Loc's order: ui.json, then ui/*.json sorted)
  * keys used in code with a string literal (Loc.t("k"), Map.s("k"), Playtime.text("k"), X.text("k"), ...) that no table defines
  * dynamic keys ("prefix_" + x): at least one key must start with the prefix
  * inline {"vi": ..., "en": ...} dictionaries in .gd files that lack "en"
  * (--data) {vi,en} dictionaries inside src/data/**/*.json that lack "en"

Exit code 1 when a hard problem is found (missing key / missing en / empty). Usage: python tools/check_ui_strings.py [--data] [-v]
"""
import glob
import io
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VIET = re.compile(r"[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]", re.I)
PH = re.compile(r"%[-+0-9.]*[sdif]")
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")
verbose = "-v" in sys.argv
problems = 0
warnings = 0


def err(msg):
    global problems
    problems += 1
    print("ERROR  " + msg)


def warn(msg):
    global warnings
    warnings += 1
    if verbose or warnings <= 60:
        print("warn   " + msg)


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


# ---------------------------------------------------------------- tables
files = [os.path.join(ROOT, "src/data/ui.json")] + sorted(glob.glob(os.path.join(ROOT, "src/data/ui/*.json")))
table = {}
origin = {}
for fp in files:
    rel = os.path.relpath(fp, ROOT).replace("\\", "/")
    try:
        d = load(fp)
    except Exception as e:  # noqa: BLE001
        err(f"{rel}: invalid JSON ({e})")
        continue
    for k, v in d.items():
        if k in table and table[k] != v:
            warn(f"key '{k}' defined in {origin[k]} and again in {rel} with different text (the later one wins)")
        table[k] = v
        origin[k] = rel
        if not isinstance(v, dict):
            err(f"{rel}: '{k}' is not a {{vi, en}} dictionary")
            continue
        if "vi" not in v and "en" not in v:
            warn(f"{rel}: '{k}' is structured data, not a {{vi, en}} string (skipped)")
            continue
        vi, en = v.get("vi"), v.get("en")
        if not vi:
            err(f"{rel}: '{k}' has no/empty vi")
        if en is None or en == "":
            err(f"{rel}: '{k}' has no/empty en  (vi: {str(vi)[:40]!r})")
            continue
        if VIET.search(re.sub(r"Ông Sử|Sử Việt|Việt Nam|Lý|Trần|Lê|Hồ", "", en)):
            warn(f"{rel}: '{k}' en contains Vietnamese letters: {en[:50]!r}")
        if vi and sorted(PH.findall(vi)) != sorted(PH.findall(en)):
            err(f"{rel}: '{k}' placeholders differ  vi={PH.findall(vi)} en={PH.findall(en)}")
        if vi and vi == en and len(vi) > 14 and not VIET.search(vi):
            warn(f"{rel}: '{k}' en is identical to vi (untranslated?): {en[:40]!r}")

print(f"{len(table)} keys in {len(files)} files")

# ---------------------------------------------------------------- code usage
CALL = re.compile(r'(?:\bLoc\.t|\bMap\.s|\bPlaytime\.text|\bTransfer\.text|\bQuizPanel\.text|\bBadges\.text|\bCoach\.text|\b[A-Z]\w*\.(?:text|s|tr))\(\s*"([A-Za-z0-9_]+)"\s*(\+)?')
DYN = re.compile(r'(?:Loc\.t|Map\.s|\.text)\(\s*"([A-Za-z0-9_]+_)"\s*\+')
gd = [p for p in glob.glob(os.path.join(ROOT, "src/**/*.gd"), recursive=True)]
used = {}
for fp in gd:
    src = open(fp, encoding="utf-8").read()
    rel = os.path.relpath(fp, ROOT).replace("\\", "/")
    for m in CALL.finditer(src):
        key, dyn = m.group(1), m.group(2)
        line = src.count("\n", 0, m.start()) + 1
        if dyn:
            if not any(k.startswith(key) for k in table):
                err(f"{rel}:{line}: dynamic key prefix '{key}' matches no key")
        else:
            used.setdefault(key, []).append(f"{rel}:{line}")
    # {"vi": "...", "en": "..."} literals without en
    for m in re.finditer(r'\{\s*"vi"\s*:', src):
        depth, i = 0, m.start()
        while i < len(src):
            if src[i] == "{":
                depth += 1
            elif src[i] == "}":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        chunk = src[m.start():i + 1]
        if '"en"' not in chunk:
            warn(f"{rel}:{src.count(chr(10), 0, m.start()) + 1}: inline dict has vi but no en: {chunk[:60]!r}")
for key, where in sorted(used.items()):
    if key not in table:
        err(f"key '{key}' used at {where[0]}{' (+%d more)' % (len(where) - 1) if len(where) > 1 else ''} but defined in no table")

# keys never used anywhere (info only)
alltext = "\n".join(open(p, encoding="utf-8").read() for p in gd)
unused = [k for k in table if '"%s"' % k not in alltext and not any(k.startswith(m) for m in set(re.findall(r'"([A-Za-z0-9_]+_)"\s*\+', alltext)))]
if verbose:
    for k in unused:
        print(f"info   '{k}' ({origin[k]}) not referenced as a literal")
else:
    print(f"info   {len(unused)} keys not referenced as a literal in code (use -v to list)")

# ---------------------------------------------------------------- data files
if "--data" in sys.argv:
    miss = {}

    def walk(o, path, rel):
        if isinstance(o, dict):
            if "vi" in o and isinstance(o.get("vi"), str) and o["vi"].strip() and not str(o.get("en", "")).strip():
                miss.setdefault(rel, []).append(path)
            for k, v in o.items():
                walk(v, path + "/" + str(k), rel)
        elif isinstance(o, list):
            for i, v in enumerate(o):
                walk(v, path + "/" + str(i), rel)

    for fp in glob.glob(os.path.join(ROOT, "src/data/**/*.json"), recursive=True):
        rel = os.path.relpath(fp, ROOT).replace("\\", "/")
        if rel.startswith("src/data/ui"):
            continue
        try:
            walk(load(fp), "", rel)
        except Exception as e:  # noqa: BLE001
            warn(f"{rel}: cannot parse ({e})")
    for rel, paths in sorted(miss.items()):
        warn(f"{rel}: {len(paths)} {{vi}} entries without en, e.g. {paths[0]}")

print(f"\n{problems} error(s), {warnings} warning(s)")
sys.exit(1 if problems else 0)
