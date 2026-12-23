#!/usr/bin/env python3
"""Split the narration (assets/audio/vo) into per-episode packs for the web build.

Group = episode code: ep04b_xxx_intro0.mp3 -> "ep04b"; guide_prologue0.mp3 -> "guide";
quiz/q04b_03.mp3 -> "ep04b" (the read-aloud of the questions of the episode whose json holds that id;
q938_* -> ep11). Every file lands in exactly one group.

  python tools/split_voice.py plan <plan.json>           write {group: [res:// mp3 paths]} for tools/make_voice_packs.gd
  python tools/split_voice.py manifest <packs_dir>       check the packs against the plan, write voice_manifest.json
  python tools/split_voice.py check                      only check the grouping (exit 1 on a problem)

voice_manifest.json: {"version": 1, "groups": {"ep01": {"name": "voice_ep01.pck", "bytes": N, "files": N}, ...}}
(files = recordings in the pack). Read by src/core/voicepack.gd. Never touches game data."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VO = ROOT / "assets" / "audio" / "vo"
EP_RE = re.compile(r"^(ep\d+[a-z]*)_[^/]*\.mp3$")
QUIZ_RE = re.compile(r"^q(\d+[a-z]*)_\d+\.mp3$")


_QUIZ_OWNER = None


def quiz_owner():
    """{quiz id: episode code} read from the episode files (the data is the truth: q938_* belongs to ep11)."""
    global _QUIZ_OWNER
    if _QUIZ_OWNER is None:
        _QUIZ_OWNER = {}
        for f in sorted((ROOT / "src" / "data" / "episodes").glob("ep*.json")):
            code = f.stem.split("_")[0]
            for qid in set(re.findall(r'"(q\d+[a-z]*_\d+)"', f.read_text(encoding="utf-8"))):
                _QUIZ_OWNER.setdefault(qid, set()).add(code)
    return _QUIZ_OWNER


def group_of(rel):
    """Group code of a path relative to the vo folder (forward slashes), or None if it fits no rule."""
    parts = rel.split("/")
    name = parts[-1]
    if len(parts) == 1:
        if name.startswith("guide_") and name.endswith(".mp3"):
            return "guide"
        m = EP_RE.match(name)
        return m.group(1) if m else None
    if len(parts) == 2 and parts[0] == "quiz":
        m = QUIZ_RE.match(name)
        if not m:
            return None
        owners = quiz_owner().get(name[:-4])
        if owners and len(owners) == 1:
            return next(iter(owners))
        return None if owners else "ep" + m.group(1)  # unknown id: by its number; two owners: refuse
    return None


def scan(vo=VO):
    """({group: sorted [relative mp3 paths]}, [paths no rule matched])"""
    groups, bad = {}, []
    for f in sorted(Path(vo).rglob("*.mp3")):
        rel = f.relative_to(vo).as_posix()
        g = group_of(rel)
        if g is None:
            bad.append(rel)
        else:
            groups.setdefault(g, []).append(rel)
    return groups, bad


def pack_name(group):
    return "voice_%s.pck" % group


def check(vo=VO):
    groups, bad = scan(vo)
    problems = ["no group for " + b for b in bad]
    seen = {}
    for g, fs in groups.items():
        for f in fs:
            if f in seen:
                problems.append("%s in two groups (%s, %s)" % (f, seen[f], g))
            seen[f] = g
    total = sum(1 for _ in Path(vo).rglob("*.mp3"))
    if total != len(seen):
        problems.append("%d mp3 files but %d grouped" % (total, len(seen)))
    return groups, problems


def build_manifest(groups, packs_dir):
    out = {}
    for g, fs in sorted(groups.items()):
        p = Path(packs_dir) / pack_name(g)
        if not p.exists() or p.stat().st_size <= 0:
            raise SystemExit("ERROR: pack missing or empty: %s" % p)
        out[g] = {"name": pack_name(g), "bytes": p.stat().st_size, "files": len(fs)}
    return {"version": 1, "groups": out}


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    groups, problems = check()
    for p in problems:
        print("ERROR: " + p)
    if problems:
        return 1
    if argv[0] == "check":
        print("voice groups OK: %d groups, %d files" % (len(groups), sum(len(v) for v in groups.values())))
    elif argv[0] == "plan" and len(argv) > 1:
        plan = {g: ["res://assets/audio/vo/" + f for f in fs] for g, fs in sorted(groups.items())}
        Path(argv[1]).write_text(json.dumps(plan, indent=1), encoding="utf-8", newline="\n")
    elif argv[0] == "manifest" and len(argv) > 1:
        m = build_manifest(groups, argv[1])
        (Path(argv[1]) / "voice_manifest.json").write_text(json.dumps(m, indent=1), encoding="utf-8", newline="\n")
        sizes = [v["bytes"] for v in m["groups"].values()]
        print("voice manifest: %d packs, total %.2f MiB, largest %.2f MiB" % (len(sizes), sum(sizes) / 1048576, max(sizes) / 1048576))
    else:
        print(__doc__)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
