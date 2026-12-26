#!/bin/bash
# Run every headless test script in tests/. Usage: tools/run_tests.sh
# Set GODOT=/path/to/godot-binary to use another binary (CI does); default is tools/godot.sh.
# SHARD=k/n runs only every n-th suite, starting at the k-th (0 <= k < n); CI spreads the suites that way.
# Files named tests/_*.gd are scratch scripts and are skipped. SUITE_TIMEOUT (seconds, default 600) stops a hung suite.
# Fails when any suite exits non-zero, prints a script error, or ends without reporting (not only the last one).
# tests expect Vietnamese; a fresh save picks its language from the OS locale (Linux reads LANG)
export LANG=vi_VN.UTF-8
# (LANG does not change the locale Godot sees on Windows, so a fresh profile also gets a vi save below)
# a leftover save in the test profile may hold lang=en (tests that switch language); tests expect Vietnamese
# only THIS project's user folder, top level: never other apps' or other Godot projects' save.json files
DATA="${APPDATA:+$APPDATA/Godot}"
# Linux (CI) has no APPDATA; only a CI machine's save is reset there, never a developer's own
if [ -z "$DATA" ] && [ -n "$CI" ]; then DATA="${XDG_DATA_HOME:-$HOME/.local/share}/godot"; fi
USERDIR="$DATA/app_userdata/Sử Việt- Bạch Đằng 938"
if [ -n "$DATA" ]; then
	if [ ! -e "$USERDIR/save.json" ]; then
		mkdir -p "$USERDIR" && printf '{"lang":"vi"}' > "$USERDIR/save.json"
	else
		sed -i 's/"lang": *"en"/"lang": "vi"/' "$USERDIR/save.json" 2>/dev/null
	fi
fi
# every suite starts from the same save, and the one found here is put back at the end: a suite that autosaves
# test settings (low effects, left hand) must not change the next one
SAVE0=""
if [ -n "$DATA" ]; then SAVE0=$(mktemp) && cp "$USERDIR/save.json" "$SAVE0"; fi
restore_save() { if [ -n "$SAVE0" ]; then cp "$SAVE0" "$USERDIR/save.json"; fi; }
trap restore_save EXIT
limit=()
if command -v timeout >/dev/null; then limit=(timeout -k 10 "${SUITE_TIMEOUT:-600}"); fi
cd "$(dirname "$0")/.."
failed=()
n=0; ran=0
for t in tests/*.gd; do
	case "${t##*/}" in _*) continue ;; esac
	if [ -n "$SHARD" ]; then n=$((n + 1)); [ $(((n - 1) % ${SHARD#*/})) -eq "${SHARD%/*}" ] || continue; fi
	ran=$((ran + 1))
	echo "== $t"
	restore_save
	if [ -n "$GODOT" ]; then
		out=$("${limit[@]}" "$GODOT" --headless --path . -s "res://$t" --quit-after 3000 2>&1)
	else
		out=$("${limit[@]}" bash tools/godot.sh --headless --path . -s "res://$t" --quit-after 3000 2>&1)
	fi
	rc=$?
	echo "$out"
	if [ $rc -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error" <<<"$out" || ! grep -qE "(^|[^0-9])0 fail" <<<"$out"; then
		failed+=("$t (exit $rc)")
	fi
done
# scratch saves the suites leave behind (their own _*_save.json paths, never save.json / save_N.json)
if [ -n "$DATA" ] && [ -d "$USERDIR" ]; then find "$USERDIR" -maxdepth 1 -name '_*_save.json*' -delete 2>/dev/null; fi
if [ ${#failed[@]} -gt 0 ]; then
	printf 'SUITE FAILED: %s\n' "${failed[@]}"
	exit 1
fi
if [ $ran -eq 0 ]; then echo "NO SUITE RAN"; exit 1; fi
echo "ALL SUITES PASSED ($ran)"
