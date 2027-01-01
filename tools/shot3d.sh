#!/bin/bash
# Look at the 3D view: export + serve + screenshots in a hidden Chrome, one command. docs/ui/18-ban-3d.md
#   bash tools/shot3d.sh battle <outprefix> ["steps"] [WxH]          the Bạch Đằng battle in 3D, played by the test bot
#   bash tools/shot3d.sh play   <outprefix> ["steps"] [WxH]          ... waiting for your own steps (keys, mouse)
#   bash tools/shot3d.sh 2d     <outprefix> ["steps"] [WxH]          the same battle in 2D, with the bot, to compare
#   bash tools/shot3d.sh model  <outprefix> [name/variant] [action] [degrees] [WxH]   one model; no name = all of them
#   bash tools/shot3d.sh url    <outprefix> "args or ?query" ["steps"] [WxH]
#   bash tools/shot3d.sh base                                        a fresh full export (new pictures, project settings)
# Steps: see tools/shot3d.mjs. Pictures: <outprefix>_<name>.png. Give every agent its own <outprefix>; ports are free ones.
# The full export (1-3 min) is made once into $SHOT3D_BASE (default build/shot3d) and can be shared by several trees;
# after that only the scripts, shaders and .json files of THIS tree are put into a copy of the pack: about 2 seconds.
set -e
cd "$(dirname "$0")/.."
TREE="$(pwd)"
BASE="${SHOT3D_BASE:-$TREE/build/shot3d}"
mkdir -p "$BASE"
BASE="$(cd "$BASE" && pwd)"
PY=python; command -v $PY >/dev/null 2>&1 || PY=python3

full_export() {
	mkdir -p build; touch build/.gdignore "$BASE/.gdignore"
	local tpl="Godot/export_templates/4.7.2.stable" real
	real="$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")/$tpl"
	mkdir -p "$BASE/appdata/$tpl" "$BASE/web.new"   # its own settings folder: never the player's
	[ -f "$BASE/appdata/$tpl/web_nothreads_release.zip" ] || cp "$real/web_nothreads_release.zip" "$real/version.txt" "$BASE/appdata/$tpl/"
	rm -f "$BASE"/web.new/*
	echo "full web export into $BASE ..."
	APPDATA="$(cygpath -w "$BASE/appdata" 2>/dev/null || echo "$BASE/appdata")" bash tools/godot.sh --headless --path . \
		--export-release "Web" "$(cygpath -m "$BASE/web.new" 2>/dev/null || echo "$BASE/web.new")/index.html" --quit-after 100000 > "$BASE/export.log" 2>&1 || true
	[ -f "$BASE/web.new/index.pck" ] || { echo "export failed, see $BASE/export.log"; exit 1; }
	rm -rf "$BASE/web"; mv "$BASE/web.new" "$BASE/web"
}

WHAT="${1:-}"; OUT="${2:-}"
if [ "$WHAT" = base ]; then full_export; exit 0; fi
[ -n "$WHAT" ] && [ -n "$OUT" ] || { sed -n 2,13p "$0"; exit 1; }
[ -f "$BASE/web/index.pck" ] || full_export
mkdir -p "$(dirname "$OUT")"

BOT="--scene=run,--ep=ep11_bachdang938,--nobrief,--bot"
case "$WHAT" in
	battle) Q="?args=$BOT,--view=3d"; STEPS="${3:-l w9000 s:a w8000 s:b w10000 s:c}"; SIZE="${4:-1280x720}";;
	2d)     Q="?args=$BOT"; STEPS="${3:-l w9000 s:a w8000 s:b w10000 s:c}"; SIZE="${4:-1280x720}";;
	play)   Q="?args=--scene=run,--ep=ep11_bachdang938,--nobrief,--view=3d"; STEPS="${3:-l w4000 s:a}"; SIZE="${4:-1280x720}";;
	model)  Q="?args=--scene=model_room,--model=${3:-},--act=${4:-idle}"; [ -n "${5:-}" ] && Q="$Q,--turn=$5"; STEPS="l w1200 s:$(echo "${3:-all}" | tr '/' '_')_${4:-idle}"; SIZE="${6:-1280x720}";;
	url)    Q="$3"; case "$Q" in \?*) ;; *) Q="?args=$Q";; esac; STEPS="${4:-l w3000 s:a}"; SIZE="${5:-1280x720}";;
	*) echo "what? battle, play, 2d, model, url or base"; exit 1;;
esac

RUN="$(mktemp -d)"
trap 'kill $SRV 2>/dev/null || true; rm -rf "$RUN"' EXIT
$PY tools/shot3d.py pack "$BASE/web/index.pck" "$RUN/index.pck" "$TREE"
$PY tools/shot3d.py serve "$BASE/web" "$RUN" "${SHOT3D_PORT:-0}" & SRV=$!
for i in $(seq 50); do [ -s "$RUN/port" ] && break; sleep 0.1; done
node tools/shot3d.mjs "http://127.0.0.1:$(cat "$RUN/port")/$Q" "$OUT" "$SIZE" "$STEPS"
