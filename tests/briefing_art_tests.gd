extends SceneTree
## Headless tests for the briefing diagrams and map counters (src/game/briefing_art.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/briefing_art_tests.gd --quit-after 3000
## Set BRIEF_ART_DIR=<folder> to save every baked picture as PNG (works headless).

var _fail := 0
var _checks := 0


class Canvas extends Control:
	var art: GDScript
	var drew := 0

	func _draw() -> void:
		for kind: String in art.TOKENS:
			for g: float in [0.0, 0.1, 0.5, 1.0]:
				art.draw_token(self, kind, Vector2(60, 60), Vector2(-1, 1), g)
		art.draw_token(self, "enemy", Vector2(60, 60), Vector2.ZERO)
		art.draw_token(self, "nope", Vector2(60, 60))
		drew += 1


func check(ok: bool, msg: String) -> void:
	_checks += 1
	if not ok:
		_fail += 1
		print("FAIL  ", msg)


func _shot(t: Texture2D, name: String) -> void:
	var dir := OS.get_environment("BRIEF_ART_DIR")
	if dir != "" and t != null:
		t.get_image().save_png(dir.path_join(name + ".png"))


func _initialize() -> void:
	await process_frame
	var Art: GDScript = load("res://src/game/briefing_art.gd")
	var Pal: GDScript = load("res://src/core/palette.gd")
	var save: Node = root.get_node("Save")
	var old_mode: String = Pal.mode()
	save.d["pal_mode"] = "default"  # not saved to disk

	var seen := {}
	for kind: String in ["follow", "line", "ambush"]:
		for light: bool in [false, true]:
			var id := "%s %s" % [kind, "light" if light else "dark"]
			var t: Texture2D = Art.formation_tex(kind, light)
			check(t != null, "baked: " + id)
			if t == null:
				continue
			check(t.get_image().get_size() == Vector2i(96, 96), "96 x 96 pixels: " + id)
			check(t.get_size() == Vector2(48, 48), "lays out at 48 x 48 units: " + id)
			check(Art.formation_tex(kind, light) == t, "the same instance again: " + id)
			check(not seen.has(t), "its own picture: " + id)
			seen[t] = true
			var im := t.get_image()
			for i in 96:
				var clear: bool = im.get_pixel(i, 0).a < 0.1 and im.get_pixel(i, 95).a < 0.1 and im.get_pixel(0, i).a < 0.1 and im.get_pixel(95, i).a < 0.1
				if not clear:
					check(false, "nothing is cut at the edge: " + id)
					break
			_shot(t, "form_%s_%s" % [kind, "light" if light else "dark"])
	check(Art.formation_tex("nope", false) == null, "unknown formation gives null")

	var host := HBoxContainer.new()
	root.add_child(host)
	for kind: String in ["hero", "ally", "enemy", "target", "folk", "hide", "ambush"]:
		check(Art.TOKENS.has(kind), "known counter: " + kind)
		check(Art._token_tex(kind) != null, "counter baked: " + kind)
		_shot(Art._token_tex(kind), "tok_" + kind)
		var s: Control = Art.swatch(kind)
		host.add_child(s)
		check(s.get_combined_minimum_size() == Vector2(24, 24), "swatch is 24 x 24: " + kind)
		check(s.mouse_filter == Control.MOUSE_FILTER_IGNORE and s.focus_mode == Control.FOCUS_NONE, "swatch takes no input: " + kind)
	var c := Canvas.new()
	c.art = Art
	root.add_child(c)
	await process_frame
	await process_frame
	await process_frame
	check(c.drew == 1, "counters draw once, and nothing asks for more")

	# colour-blind palette: allies change on the map and on the tablets together, and change back
	var before: Texture2D = Art._token_tex("ally")
	var tablet: Texture2D = Art.formation_tex("line", false)
	var foe: Texture2D = Art._token_tex("enemy")
	save.d["pal_mode"] = "deuteranopia"
	check(Art._token_tex("ally") != before and Art.formation_tex("line", false) != tablet, "ally follows the palette")
	check(Art._token_tex("enemy") != foe, "enemy follows the palette")
	save.d["pal_mode"] = "default"
	check(Art._token_tex("ally") == before and Art.formation_tex("line", false) == tablet, "default palette comes back from the cache")
	save.d["pal_mode"] = old_mode

	host.queue_free()
	c.queue_free()
	await process_frame
	print("briefing_art_tests: %d checks, %d failed" % [_checks, _fail])
	quit(1 if _fail > 0 else 0)
