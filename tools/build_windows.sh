#!/bin/bash
# Build the Windows program: build/windows/SuViet.exe (data embedded, narration included).
# Usage: bash tools/build_windows.sh
set -e
cd "$(dirname "$0")/.."
TPL="$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe"
if [ ! -f "$TPL" ]; then
	echo "ERROR: Windows export template not found: $TPL"
	echo "Install the export templates for Godot 4.7.2 (Editor > Manage Export Templates). Nothing was exported."
	exit 1
fi
mkdir -p build/windows
touch build/.gdignore
rm -f build/windows/SuViet.exe
bash tools/godot.sh --headless --path . --export-release "Windows Desktop" build/windows/SuViet.exe --quit-after 100000 2>&1 \
	| grep -v -E "RID leaked|^ *at: |Storing File|\[ *[0-9]+% \]" || true
[ -s build/windows/SuViet.exe ] || { echo "ERROR: export failed (build/windows/SuViet.exe missing)."; exit 1; }
echo "Windows export OK: $(du -sh build/windows/SuViet.exe | cut -f1) build/windows/SuViet.exe"
