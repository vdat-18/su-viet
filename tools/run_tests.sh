#!/bin/bash
# tests expect Vietnamese; a fresh save picks its language from the OS locale (Linux reads LANG)
export LANG=vi_VN.UTF-8
# Run the headless unit tests. Usage: tools/run_tests.sh
# Set GODOT=/path/to/godot-binary to use another binary (CI does); default is tools/godot.sh.
cd "$(dirname "$0")/.."
if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/run_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/run_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/exam_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/exam_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/journal_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/journal_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/lesson_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/lesson_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/mapquiz_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/mapquiz_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/classquiz_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/classquiz_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/suggest_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/suggest_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/search_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/search_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/seasons_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/seasons_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/jigsaw_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/jigsaw_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/spotdiff_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/spotdiff_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/drum_tests.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/drum_tests.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/sorter_check.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/sorter_check.gd --quit-after 3000
fi

if [ -n "$GODOT" ]; then
	"$GODOT" --headless --path . -s res://tests/compare_check.gd --quit-after 3000
else
	bash tools/godot.sh --headless --path . -s res://tests/compare_check.gd --quit-after 3000
fi
