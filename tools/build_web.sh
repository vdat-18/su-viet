#!/bin/bash
# Build the public website:
#   build/web/         Godot web export + narration packs (voice_<episode>.pck, voice_manifest.json) + picture packs (art_<episode>.<hash>.pck) (single-threaded, works on GitHub Pages without COOP/COEP headers)
#   build/site/        landing page, teacher guide, printable worksheets, privacy, credits
#   build/site/play/   copy of build/web/ (the game itself)
# Usage: bash tools/build_web.sh [--site-only]
#   --site-only  skip the Godot export and only regenerate the static pages (play/ is copied if build/web exists)
set -e
cd "$(dirname "$0")/.."

VERSION="4.7.2.stable"
# Godot looks for export templates in %APPDATA%\Godot\export_templates\<version>\ on Windows,
# ~/.local/share/godot/export_templates/<version>/ on Linux.
if [ -n "$APPDATA" ]; then
	TPL_DIR="$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")/Godot/export_templates/$VERSION"
else
	TPL_DIR="$HOME/.local/share/godot/export_templates/$VERSION"
fi
TPL="$TPL_DIR/web_nothreads_release.zip"

PY="python"
command -v "$PY" >/dev/null 2>&1 || PY="python3"

if [ "$1" != "--site-only" ]; then
	if [ ! -f "$TPL" ]; then
		echo "ERROR: Godot web export template not found:"
		echo "  $TPL"
		echo "Install the export templates for Godot $VERSION (Editor > Manage Export Templates,"
		echo "or unpack the official .tpz into the folder above). The single-threaded web build needs"
		echo "web_nothreads_release.zip. Nothing was exported."
		exit 1
	fi
	rm -rf build/web
	mkdir -p build/web
	touch build/.gdignore  # keep Godot from importing the export and the site as project resources
	# --quit-after is only a safety net: the export quits by itself when it is done.
	bash tools/godot.sh --headless --path . --export-release "Web" build/web/index.html --quit-after 100000 2>&1 \
		| grep -v -E "RID leaked|^ *at: |Storing File|\[ *[0-9]+% \]" || true
	if [ ! -f build/web/index.html ] || [ ! -f build/web/index.pck ]; then
		echo "ERROR: web export failed (build/web/index.html or index.pck missing). See the Godot output above."
		exit 1
	fi
	# Strip the indentation of the data .json files inside the pack (no value changes).
	"$PY" tools/size_report.py --slim build/web || { echo "ERROR: could not slim index.pck."; exit 1; }
	# Pictures: most go to art_<episode>.<hash>.pck, fetched when needed (src/core/artpack.gd); the data files are compressed.
	"$PY" tools/split_art.py build/web || { echo "ERROR: could not split the pictures out of index.pck."; exit 1; }
	# Start page: shader warm-up files, and proof that the per-frame WebGL query is answered by the page itself.
	"$PY" tools/web_page.py warm build/web || { echo "ERROR: could not add the shader warm-up."; exit 1; }
	"$PY" tools/web_page.py check build/web || { echo "ERROR: bad start page. See site/web_shell.html."; exit 1; }
	for f in index.manifest.json index.service.worker.js index.offline.html; do
		if [ ! -f "build/web/$f" ]; then
			echo "ERROR: PWA file build/web/$f missing. Check progressive_web_app/* in export_presets.cfg."
			exit 1
		fi
	done
	# Narration: VOICE_PACKS=groups (default) one voice_<episode>.pck per episode + voice_manifest.json, fetched on demand;
	# legacy = the old single voice.pck; both = both (the game prefers the manifest; see src/core/voicepack.gd).
	VOICE_PACKS="${VOICE_PACKS:-groups}"
	if [ "$VOICE_PACKS" = "groups" ] || [ "$VOICE_PACKS" = "both" ]; then
		"$PY" tools/split_voice.py check || exit 1
		"$PY" tools/split_voice.py plan build/voice_plan.json
		bash tools/godot.sh --headless --path . -s res://tools/make_voice_packs.gd -- "$(pwd -W 2>/dev/null || pwd)/build/voice_plan.json" "$(pwd -W 2>/dev/null || pwd)/build/web"
		"$PY" tools/split_voice.py manifest build/web || { echo "ERROR: voice packs missing."; exit 1; }
	fi
	if [ "$VOICE_PACKS" = "legacy" ] || [ "$VOICE_PACKS" = "both" ]; then
		bash tools/godot.sh --headless --path . -s res://tools/make_voice_pck.gd -- "$(pwd -W 2>/dev/null || pwd)/build/web/voice.pck"
		[ -s build/web/voice.pck ] || { echo "ERROR: build/web/voice.pck (narration) missing."; exit 1; }
	fi
	echo "Web export OK: $(du -sh build/web | cut -f1) in build/web/"
	# GitHub Pages refuses files over 100 MB; the whole download should also stay small for school networks.
	PCK_MB=$(( $(wc -c < build/web/index.pck) / 1048576 ))
	if [ "$PCK_MB" -ge 100 ]; then
		echo "WARNING: index.pck is ${PCK_MB} MB. GitHub Pages rejects files over 100 MB."
		echo "  Import art as lossy textures (compress/mode=1 in assets/art/*.import) and reimport."
	elif [ "$PCK_MB" -ge 14 ]; then
		echo "Note: index.pck is ${PCK_MB} MB (target is under 14 MB, the size_report budget, for school networks and phones)."
	fi
fi

"$PY" tools/make_site.py

if [ -f build/site/play/index.pck ]; then
	"$PY" tools/web_page.py check build/site/play || { echo "ERROR: the published start page lacks the WebGL shim (rebuild without --site-only)."; exit 1; }
fi

# Size report (size + gzip per file) and budgets; fails when over (wasm gzip 12 MiB, index.pck 14 MiB, art pack 2.5 MiB, shell 20 KiB).
if [ -f build/site/play/index.pck ]; then
	PYTHONIOENCODING=utf-8 "$PY" tools/size_report.py build/site/play --json build/size_report.json || {
		echo "ERROR: web build is over a size budget (see tools/size_report.py)."; exit 1; }
fi
echo "Done. Test locally with:  $PY -m http.server 8000 --directory build/site   then open http://localhost:8000/"
