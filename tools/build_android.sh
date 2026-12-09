#!/bin/bash
# Build the Android APK. Downloads nothing; it stops and lists what is missing.
# Usage: bash tools/build_android.sh [debug|release]      (default debug)
# Release signing: set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD (never commit them).
# The Java and Android SDK paths must also be set in Editor Settings > Export > Android.
set -e
cd "$(dirname "$0")/.."
MODE="${1:-debug}"
case "$MODE" in debug|release) ;; *) echo "Usage: bash tools/build_android.sh [debug|release]"; exit 2 ;; esac
if [ -n "$APPDATA" ]; then
	TPL_DIR="$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")/Godot/export_templates/4.7.2.stable"
else
	TPL_DIR="$HOME/.local/share/godot/export_templates/4.7.2.stable"
fi
missing=()
[ -f "$TPL_DIR/android_$MODE.apk" ] || missing+=("export template $TPL_DIR/android_$MODE.apk")
command -v java >/dev/null 2>&1 || [ -n "$JAVA_HOME" ] || missing+=("OpenJDK 17 (java on PATH or JAVA_HOME)")
SDK="${ANDROID_HOME:-$ANDROID_SDK_ROOT}"
{ [ -n "$SDK" ] && [ -d "$SDK" ]; } || missing+=("Android SDK (set ANDROID_HOME)")
if [ "$MODE" = release ] && [ -z "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]; then
	missing+=("release keystore (GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER, _PASSWORD)")
fi
if [ ${#missing[@]} -gt 0 ]; then
	echo "ERROR: cannot build the APK. Missing:"
	printf '  - %s\n' "${missing[@]}"
	echo "See docs/release-mobile.md. Nothing was exported."
	exit 1
fi
mkdir -p build/android
touch build/.gdignore
rm -f build/android/SuViet.apk
bash tools/godot.sh --headless --path . "--export-$MODE" "Android" build/android/SuViet.apk --quit-after 100000 2>&1 \
	| grep -v -E "RID leaked|^ *at: |Storing File|\[ *[0-9]+% \]" || true
[ -s build/android/SuViet.apk ] || { echo "ERROR: export failed (build/android/SuViet.apk missing)."; exit 1; }
echo "Android $MODE export OK: $(du -sh build/android/SuViet.apk | cut -f1) build/android/SuViet.apk"
