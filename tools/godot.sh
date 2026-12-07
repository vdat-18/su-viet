#!/bin/bash
# Run Godot console build from git-bash. Usage: tools/godot.sh <args...>
G="/c/Users/Dell/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
cd "$(dirname "$0")/.."
exec "$G" "$@"
