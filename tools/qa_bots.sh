#!/bin/bash
# Run the bot on episodes and report script errors / results.  Usage: bash tools/qa_bots.sh [ep_id ...]
# No args = every episode. Env: TS (time scale, default 4), JOBS (parallel runs, default 3).
cd "$(dirname "$0")/.."
OUT=tools/.cache/qa
mkdir -p "$OUT"
export APPDATA="${QA_APPDATA:-$(cygpath -w "${TMPDIR:-/tmp}/qa_appdata" 2>/dev/null || echo /tmp/qa_appdata)}"
eps=("$@")
[ ${#eps[@]} = 0 ] && eps=($(ls src/data/episodes/ep*.json | sed 's|.*/||; s|\.json$||'))
run_one() {
	ep=$1
	timeout 300 bash tools/godot.sh --path . -- --scene=run --ep=$ep --bot --botquit --ts=${TS:-4} > "$OUT/$ep.log" 2>&1
	errs=$(grep -ac "SCRIPT ERROR\|Parse Error" "$OUT/$ep.log")
	echo "$ep errs=$errs $(grep -a 'BOT END' "$OUT/$ep.log" | tail -1)"
}
export -f run_one
export OUT TS
printf '%s\n' "${eps[@]}" | xargs -P ${JOBS:-3} -I{} bash -c 'run_one {}'
