#!/bin/bash
# Run Godot console build from git-bash. Usage: tools/godot.sh <args...>
G="/c/Users/Dell/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
cd "$(dirname "$0")/.."
# Quiet mode: while tools/.cache/headless-only exists, no game window may appear on the desktop.
if [ -e tools/.cache/headless-only ] && [[ " $* " != *" --headless "* ]]; then
	set -- --headless "$@"
fi
exec "$G" "$@"
