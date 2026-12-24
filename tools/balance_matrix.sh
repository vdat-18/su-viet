#!/bin/bash
# Balance matrix: bot-play every campaign episode and tabulate win rate, battle time and damage taken.
# Usage: bash tools/balance_matrix.sh [ep_id ...]          (no args = every episode of index.json)
# Env: REF=<commit>  measure that commit (exported to a temp dir) instead of the working tree
#      RUNS=3        runs per episode and difficulty (seeds 1..RUNS)
#      DIFFS="easy normal"   HARD_EPS="..." (also run on hard)   JOBS=8   TS=4
#      OUT=tools/.cache/balance   results: runs.csv (one line per run) and table.md (summary, also printed)
# Every run gets its own scratch APPDATA, so the real save is never read or written. Headless only.
# A bot is not a player: see docs/research/balance.md. Edits no game file.
cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"
RUNS=${RUNS:-3}; DIFFS=${DIFFS:-"easy normal"}; JOBS=${JOBS:-8}; TS=${TS:-4}
HARD_EPS=${HARD_EPS-"ep11_bachdang938 ep16_diephong_mongnguyen ep17_bachdang1288 ep18_lamson1418 ep21_quangtrung1789"}
OUT=${OUT:-tools/.cache/balance}; mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

PROJ="$ROOT"; STATE="working tree on $(git rev-parse --short HEAD)"
if [ -n "$REF" ]; then
	PROJ="$TMP/proj"; mkdir -p "$PROJ"
	git archive "$REF" | tar -x -C "$PROJ" || exit 1
	cp -r .godot "$PROJ/.godot"  # import cache, so assets need no re-import
	STATE="commit $(git rev-parse --short "$REF")"
fi

mkdir -p "$PROJ/tools/.cache"
cat > "$PROJ/tools/.cache/balance_probe.gd" <<'GD'
extends SceneTree
## Written by tools/balance_matrix.sh. Starts the game with the bot and sums the hero's health losses.
var main: Node
var dmg := 0.0
var prev := -1.0
var run_seed := 0
var seeded := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			run_seed = int(a.substr(7))
			seed(run_seed)
	_go.call_deferred()


func _go() -> void:
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_tick)


func _tick() -> void:
	var r: Variant = main.current
	if not is_instance_valid(r) or r.get("player") == null:
		return
	if not seeded:  # these two modules call randomize(): seed them again, before their first draw
		seeded = true
		for m: Variant in [r.boons, r.bossctl]:
			if m != null and m.get("rng") != null:
				m.rng.seed = run_seed
	var hp: float = r.player.hp
	if prev >= 0.0 and hp < prev:
		dmg += prev - hp
	prev = hp
	if str(r.state) == "end":
		var place := -1.0
		if r.target != null:
			place = clampf(r.target.hp / maxf(r.target.max_hp, 1.0), 0.0, 1.0)
		var win: bool = hp > 0.0 and str(r._lose_cause()) in ["", "rule"] and (r.target == null or r.target.hp > 0.0)
		print("PROBE dmg=%.0f maxhp=%.0f hp=%.0f t=%.0f place=%.2f boss=%.2f cycle=%d" % [dmg, r.player.max_hp, maxf(hp, 0.0), r.time_total, place, r._boss_hp_frac(), int(r.cycle)])
		process_frame.disconnect(_tick)
		quit()
GD

one() { # ep diff seed
	local ep=$1 diff=$2 s=$3 try log ad p w
	log="$OUT/logs/$ep.$diff.$s.log"
	for try in 1 2; do
		ad="$TMP/ad/$ep.$diff.$s.$try"
		mkdir -p "$ad/Godot/app_userdata/Sử Việt- Bạch Đằng 938"
		# "runs" also seeds the mid-battle event, so each seed can draw a different one
		printf '{"lang":"vi","runs":%d}' "$s" > "$ad/Godot/app_userdata/Sử Việt- Bạch Đằng 938/save.json"
		APPDATA="$(cygpath -w "$ad" 2>/dev/null || echo "$ad")" timeout 420 bash "$PROJ/tools/godot.sh" --headless --path . --fixed-fps 60 --quit-after 14000 \
			-s res://tools/.cache/balance_probe.gd -- --scene=run --ep=$ep --difficulty=$diff --bot --ts=$TS --seed=$s > "$log" 2>&1
		rm -rf "$ad"
		grep -aqE "^PROBE|BOT END" "$log" && break
	done
	p=$(grep -a "^PROBE" "$log" | tail -1 | sed 's/^PROBE //; s/[a-z]*=//g; s/ /,/g' | tr -d '\r')
	w=$(grep -ao "BOT END win=[a-z]*" "$log" | tail -1 | sed 's/.*=//')
	case "$w" in true) w=1 ;; false) w=0 ;; *) w=none ;; esac
	[ -n "$p" ] || p=",,,,,,"
	echo "$ep,$diff,$s,$w,$p,$(grep -acE "SCRIPT ERROR|Parse Error" "$log")" >> "$OUT/runs.csv"
}
export -f one; export OUT TMP PROJ TS

EPS=("$@")
[ ${#EPS[@]} = 0 ] && EPS=($(python -c "import json,sys;print(' '.join(json.load(open(sys.argv[1],encoding='utf-8'))))" src/data/episodes/index.json | tr -d '\r'))
rm -rf "$OUT/logs"; mkdir -p "$OUT/logs"
echo "episode,diff,seed,win,dmg,maxhp,hp,t,place,boss,cycle,errors" > "$OUT/runs.csv"
for ep in "${EPS[@]}"; do
	for s in $(seq "$RUNS"); do
		for d in $DIFFS; do echo "$ep $d $s"; done
		[[ " $HARD_EPS " == *" $ep "* ]] && echo "$ep hard $s"
	done
done | xargs -P "$JOBS" -n 3 bash -c 'one "$@"' _

PYTHONIOENCODING=utf-8 python - "$OUT/runs.csv" "$STATE, $RUNS runs, ts=$TS" <<'PY' | tee "$OUT/table.md"
import csv, sys, statistics as st
rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8")))
print("Measured: " + sys.argv[2] + "\n")
print("Cell: wins/finished, median battle seconds, median damage taken as % of max health.\n")
print("| Episode | Easy | Normal | Hard |")
print("|---|---|---|---|")
tot = {}
for ep in sorted({r["episode"] for r in rows}):
    cells = []
    for d in ("easy", "normal", "hard"):
        all_ = [r for r in rows if r["episode"] == ep and r["diff"] == d]
        g = [r for r in all_ if r["win"] != "none" and r["dmg"]]
        if not all_:
            cells.append("-"); continue
        if not g:
            cells.append("no result"); continue
        wins = sum(int(r["win"]) for r in g)
        t = st.median(float(r["t"]) for r in g)
        dm = st.median(100 * float(r["dmg"]) / float(r["maxhp"]) for r in g)
        tot.setdefault(d, []).append((wins, len(g), t, dm))
        extra = "" if len(g) == len(all_) else " (+%d no result)" % (len(all_) - len(g))
        cells.append("%d/%d, %.0f s, %.0f%%%s" % (wins, len(g), t, dm, extra))
    print("| %s | %s |" % (ep, " | ".join(cells)))
print()
for d, v in tot.items():
    print("- %s: %d/%d won, median of episode medians %.0f s, %.0f%% damage" % (d, sum(x[0] for x in v), sum(x[1] for x in v), st.median(x[2] for x in v), st.median(x[3] for x in v)))
print("- runs with script errors: %d; runs without a result: %d" % (sum(int(r["errors"] or 0) > 0 for r in rows), sum(r["win"] == "none" for r in rows)))
PY
