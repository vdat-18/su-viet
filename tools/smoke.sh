#!/bin/bash
# Bot-plays every episode headless and reports script errors and results. Usage: bash tools/smoke.sh
cd "$(dirname "$0")/.."
fail=0
for f in src/data/episodes/ep*.json; do
  e=$(basename "$f" .json)
  out=$(bash tools/godot.sh --headless --path . --quit-after 9000 -- --scene=run --ep=$e --bot --ts=8 2>&1)
  errs=$(echo "$out" | grep -cE "SCRIPT ERROR|Parse Error|Failed loading")
  res=$(echo "$out" | grep "BOT END" | tail -n 1)
  echo "$e errors=$errs ${res:-NO RESULT}"
  [ "$errs" != "0" ] && fail=1
  [ -z "$res" ] && fail=1
done
echo "SMOKE $([ $fail = 0 ] && echo PASS || echo FAIL)"
