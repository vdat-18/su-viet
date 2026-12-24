#!/bin/bash
# Performance / leak regression guard. Opens every route of src/main.gd SCENES PASSES times (default 3) on a scratch
# APPDATA (the real save is never touched), headless, and prints one compact table row per route:
#   route  nodes  open ms (min / first)  d-objects  d-orphans  d-nodes   (d = growth per open/close cycle, last pass)
# Exit 1 when a route:  leaks (orphan nodes grow in any pass, or object count / node count grows in the last pass
# by more than OBJ_TOL / 0), opens slower than SLOW_MS (min over passes), has more than MAX_NODES nodes, fails to open,
# or the log has script errors. Routes are read from main.gd, so new screens are included automatically.
# Also runs tests/battle_budget_tests.gd (crowd frame-time budget) and prints its BUDGET lines.
# Usage: bash tools/perf_check.sh        env: PASSES=3 ROUTES=a,b FRESH=1 (clean save instead of a progressed one)
# Object growth up to OBJ_TOL (16) per open is allowed: screens that pick random pictures fill the bounded Fx texture cache (LRU, 160 MB). Orphan and node growth must stay 0.
#        SLOW_MS=1500 MAX_NODES=1500 OBJ_TOL=0 TIMEOUT=1500
cd "$(dirname "$0")/.."
PASSES=${PASSES:-6}; SLOW_MS=${SLOW_MS:-1500}; MAX_NODES=${MAX_NODES:-1500}; OBJ_TOL=${OBJ_TOL:-16}
OUT=tools/.cache/perf_check; mkdir -p "$OUT"
export APPDATA="${PERF_APPDATA:-$(cygpath -w "${TMPDIR:-/tmp}/perf_check_appdata" 2>/dev/null || echo /tmp/perf_check_appdata)}"
rm -rf "$APPDATA"; mkdir -p "$APPDATA"
extra=""; [ -n "$ROUTES" ] && extra="--routes=$ROUTES"; [ "$FRESH" = "1" ] && extra="$extra --fresh"
log="$OUT/perf.log"
timeout "${TIMEOUT:-1500}" bash tools/godot.sh --headless --path . --quit-after 200000 -s res://tools/perf_driver.gd -- --passes=$PASSES $extra > "$log" 2>&1
budget=$(timeout "${TIMEOUT:-1500}" bash tools/godot.sh --headless --path . --quit-after 3000 -s res://tests/battle_budget_tests.gd 2>&1); budget_rc=$?
grep -E "^(BUDGET|FAIL)|SCRIPT ERROR" <<<"$budget"
grep -q "battle budget: 0 failed" <<<"$budget" || budget_rc=1
PYTHONIOENCODING=utf-8 python - "$log" "$SLOW_MS" "$MAX_NODES" "$OBJ_TOL" <<'PY'
import re, sys
log, slow, maxn, tol = sys.argv[1], float(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
txt = open(log, encoding="utf-8", errors="replace").read().splitlines()
rows, bad, done = [], [], False
for l in txt:
    if l.startswith("PERF_DONE"): done = True
    if not l.startswith("PERF|"): continue
    p = l.split("|")
    if len(p) >= 3 and p[2] == "FAILED_TO_OPEN":
        bad.append((p[1], "did not open")); continue
    f = {k: v for k, v in (x.split("=") for x in p[2:])}
    ints = lambda s: [int(float(x)) for x in s.split("/")]
    ms = [float(x) for x in f["open_ms"].split("/")]
    o, r, n = ints(f["dObj"]), ints(f["dOrph"]), ints(f["dNodes"])
    why = []
    if any(x > 0 for x in r): why.append("orphans +%d" % max(r))
    if o[-1] > tol: why.append("objects +%d" % o[-1])
    if n[-1] > 0: why.append("nodes +%d" % n[-1])
    if min(ms) > slow: why.append("slow %.0f ms" % min(ms))
    if int(f["nodes"]) > maxn: why.append("%s nodes" % f["nodes"])
    rows.append((p[1], int(f["nodes"]), min(ms), ms[0], o[-1], max(r), n[-1], ", ".join(why)))
    if why: bad.append((p[1], ", ".join(why)))
errs = [l for l in txt if ("SCRIPT ERROR" in l or "Parse Error" in l or "Failed loading" in l or l.startswith("ERROR:")) and "RID alloc" not in l and "resources still in use at exit" not in l]
print("%-22s %6s %9s %9s %5s %5s %6s" % ("route", "nodes", "min ms", "first ms", "dObj", "dOrph", "dNodes"))
for r in rows:
    print("%-22s %6d %9.1f %9.1f %5d %5d %6d  %s" % (r[0], r[1], r[2], r[3], r[4], r[5], r[6], ("<-- " + r[7]) if r[7] else ""))
if rows:
    print("routes %d, max nodes %d, slowest min-open %.0f ms" % (len(rows), max(r[1] for r in rows), max(r[2] for r in rows)))
for e in sorted(set(errs))[:15]: print("ENGINE:", e)
ok = bool(rows) and done and not bad and not errs
if not done: print("driver did not finish (see %s)" % log)
print("PERF_CHECK %s (%d problem routes, %d engine errors)" % ("PASS" if ok else "FAIL", len(bad), len(errs)))
sys.exit(0 if ok else 1)
PY
rc=$?
[ $budget_rc -eq 0 ] || { echo "BATTLE_BUDGET FAIL"; rc=1; }
exit $rc
