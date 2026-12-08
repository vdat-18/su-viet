#!/bin/bash
# Bot win-rate measurement. Usage: tools/botstat.sh <runs> <out_file> [episode ids...]
# Runs the --bot at --ts=8 in parallel (JOBS, default 6) and writes "ep win hp t" lines to <out_file>.
# A bot is not a human: use this only to spot episodes that are broken or wildly off.
RUNS=${1:-3}; OUT=${2:-/tmp/botstat.txt}; shift 2
IDS=("$@")
if [ ${#IDS[@]} -eq 0 ]; then
  IDS=($(python -c "import json;print(' '.join(json.load(open('src/data/episodes/index.json',encoding='utf-8'))))"))
fi
cd "$(dirname "$0")/.."
: > "$OUT"
one() {
  r=$(timeout 300 bash tools/godot.sh --headless --path . --fixed-fps 60 --quit-after 9000 -- --scene=run --ep=$1 --bot --ts=8 2>&1)
  echo "$r" | grep -q "BOT END" || r=$(timeout 300 bash tools/godot.sh --headless --path . --fixed-fps 60 --quit-after 9000 -- --scene=run --ep=$1 --bot --ts=8 2>&1)  # one retry: parallel runs sometimes fail to start
  w=$(echo "$r" | grep -o "BOT END win=[a-z]*" | head -1 | sed 's/BOT END win=//')
  h=$(echo "$r" | grep -o "BOT hp=[0-9-]*" | head -1 | sed 's/BOT hp=//')
  t=$(echo "$r" | grep -o "BOT END win=.* t=[0-9]*" | head -1 | sed 's/.* t=//')
  e=$(echo "$r" | grep -c "SCRIPT ERROR")
  echo "$1 ${w:-none} hp=${h:-?} t=${t:-?} errs=$e" >> "$OUT"
}
export -f one; export OUT
for id in "${IDS[@]}"; do for i in $(seq $RUNS); do echo $id; done; done | xargs -P ${JOBS:-6} -I{} bash -c 'one {}'
sort "$OUT" -o "$OUT"
