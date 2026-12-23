#!/bin/bash
# Opens every route of src/main.gd SCENES in vi, en, bi (bilingual), big (big_text) and lowfx (low_fx),
# screenshots each, audits layout / focus / back buttons / raw keys, greps the logs for script errors.
# Usage: bash tools/smoke_ui.sh [cfgs...]        e.g. bash tools/smoke_ui.sh vi en
#   env SIZE=844x390 -> narrow phone-landscape window;  SHOTS=0 -> no screenshots;  ROUTES=a,b -> subset
# Output: tools/.cache/smoke_ui/<SIZE>/  (PNGs, <cfg>.log, report.txt). The real save is never touched:
# APPDATA is pointed at a scratch dir.
cd "$(dirname "$0")/.."
SIZE=${SIZE:-1280x720}
OUT=tools/.cache/smoke_ui/$SIZE
mkdir -p "$OUT"
export APPDATA="${SMOKE_APPDATA:-$(cygpath -w "${TMPDIR:-/tmp}/smoke_ui_appdata" 2>/dev/null || echo /tmp/smoke_ui_appdata)}"
mkdir -p "$APPDATA"
cfgs=("$@"); [ ${#cfgs[@]} = 0 ] && cfgs=(vi en bi big lowfx)
extra=""; [ "$SHOTS" = "0" ] && extra="--noshots"
[ -n "$ROUTES" ] && extra="$extra --routes=$ROUTES"
fail=0
: > "$OUT/report.txt"
for cfg in "${cfgs[@]}"; do
  log="$OUT/$cfg.log"
  timeout 900 bash tools/godot.sh --path . --resolution "$SIZE" --quit-after 20000 -s res://tools/smoke_ui_driver.gd -- --cfg=$cfg --out="$(pwd)/$OUT" $extra > "$log" 2>&1
  errs=$(grep -E "SCRIPT ERROR|Parse Error|Failed loading|ERROR:" "$log" | grep -vcE "RID alloc|resources still in use at exit")
  opened=$(grep -c "^UIW|OPENED" "$log")
  echo "== $cfg: opened=$opened engine_errors=$errs" | tee -a "$OUT/report.txt"
  grep -E "SCRIPT ERROR|Parse Error|Failed loading|ERROR:" "$log" | grep -vE "RID alloc|resources still in use at exit" | sort | uniq -c | head -20 | tee -a "$OUT/report.txt"
  grep -E "^UIW\|(OFFSCREEN|CLIPPED|RAWKEY|BBCODE|NOFOCUS|UNREACHABLE|NOKEYS|MOUSEONLY|BACK|VIETTEXT)\|" "$log" | sort -u | tee -a "$OUT/report.txt"
  grep -E "^UIW\|SMALLTARGET" "$log" | sort -u > "$OUT/$cfg.smalltargets.txt"
  echo "   small targets (<56px): $(wc -l < "$OUT/$cfg.smalltargets.txt")  -> $OUT/$cfg.smalltargets.txt" | tee -a "$OUT/report.txt"
  [ "$errs" != "0" ] && fail=1
  [ "$opened" = "0" ] && fail=1
done
echo "SMOKE_UI $([ $fail = 0 ] && echo PASS || echo FAIL) (report: $OUT/report.txt)"
