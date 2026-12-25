extends SceneTree
## Headless tests for the truth badges (src/ui/truth_badge.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/truth_badge_tests.gd --quit-after 3000

const KINDS := ["true", "legend", "fiction"]
var _pass := 0
var _fail := 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


func _initialize() -> void:
	await process_frame
	var badge: GDScript = load("res://src/ui/truth_badge.gd")
	var palette: GDScript = load("res://src/core/palette.gd")
	var loc: Node = root.get_node("Loc")
	var old_lang: String = loc.lang
	var fills := {}
	for lang: String in ["vi", "en"]:
		loc.lang = lang
		var row := HBoxContainer.new()
		root.add_child(row)
		for kind: String in KINDS:
			var word: String = loc.t("kind_" + kind)
			for text: String in [word, loc.t("story_card_badge") + ": " + word]:
				var at := "%s %s '%s'" % [lang, kind, text]
				var n: Variant = badge.make(kind, text)
				_check(n is Label, at + ": is a Label")
				var l: Label = n
				row.add_child(l)
				_check(l.text == text and not text.contains("kind_"), at + ": text unchanged")
				_check(l.get_combined_minimum_size().y >= 28.0, at + ": at least 28 high")
				_check(l.mouse_filter == Control.MOUSE_FILTER_PASS, at + ": lets taps through")
				_check(l.draw.get_connections().size() == 1, at + ": has a glyph")
				var box: StyleBoxFlat = l.get_theme_stylebox("normal")
				var twin: Label = badge.make(kind, "x")
				_check(box == twin.get_theme_stylebox("normal"), at + ": stylebox shared")
				twin.free()
				var ratio: float = palette.contrast_ratio(box.bg_color, l.get_theme_color("font_color"))
				_check(ratio >= 4.5, "%s: contrast %.2f" % [at, ratio])
				fills[box.bg_color] = true
		await process_frame
		await process_frame  # paints every glyph once
		row.queue_free()
	_check(loc.lang == "en" and loc.t("kind_legend") != "", "English pass ran in English")
	_check(fills.size() == 3, "three different fills")
	var odd: Label = badge.make("nope", "?")
	_check(odd.draw.get_connections().is_empty(), "unknown kind makes no truth claim")
	odd.free()
	loc.lang = old_lang
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
