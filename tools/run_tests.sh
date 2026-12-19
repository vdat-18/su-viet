#!/bin/bash
# Run every headless test script in tests/. Usage: tools/run_tests.sh
# Set GODOT=/path/to/godot-binary to use another binary (CI does); default is tools/godot.sh.
# Fails when any suite exits non-zero, prints a script error, or ends without reporting (not only the last one).
# tests expect Vietnamese; a fresh save picks its language from the OS locale (Linux reads LANG)
export LANG=vi_VN.UTF-8
# a leftover save in the test profile may hold lang=en (tests that switch language); tests expect Vietnamese
if [ -n "$APPDATA" ]; then find "$APPDATA" -name save.json -exec sed -i 's/"lang": *"en"/"lang": "vi"/' {} + 2>/dev/null; fi
cd "$(dirname "$0")/.."
failed=()
for t in tests/*.gd; do
	echo "== $t"
	if [ -n "$GODOT" ]; then
		out=$("$GODOT" --headless --path . -s "res://$t" --quit-after 3000 2>&1)
	else
		out=$(bash tools/godot.sh --headless --path . -s "res://$t" --quit-after 3000 2>&1)
	fi
	rc=$?
	echo "$out"
	if [ $rc -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error" <<<"$out" || ! grep -qE "(^|[^0-9])0 fail" <<<"$out"; then
		failed+=("$t (exit $rc)")
	fi
done
if [ ${#failed[@]} -gt 0 ]; then
	printf 'SUITE FAILED: %s\n' "${failed[@]}"
	exit 1
fi
echo "ALL SUITES PASSED"
