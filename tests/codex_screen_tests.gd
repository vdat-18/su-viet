extends SceneTree
## Headless tests for the Sử Ký screen (src/ui/codex.gd, docs/ui/12-ban-linh-va-su-ky.md task 3).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/codex_screen_tests.gd --quit-after 3000

var _pass := 0
var _fail := 0
var _save: Node
var _data: Node
var _ui: GDScript


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


func _open(args: Dictionary, width := 1280) -> Control:
	var sv := SubViewport.new()
	sv.size = Vector2i(width, 720)
	root.add_child(sv)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(sv.size)
	sv.add_child(holder)
	var n: Control = load("res://src/ui/codex.gd").new()
	n.args = args
	holder.add_child(n)
	_ui.full(n)
	for i in 5:
		await process_frame
	return n


func _close(n: Control) -> void:
	n.get_viewport().queue_free()
	await process_frame


func _buttons(n: Node) -> Array:
	return n.find_children("*", "BaseButton", true, false)


func _text(n: Node) -> String:
	var out := ""
	for c in n.find_children("*", "Control", true, false):
		if "text" in c:
			out += str(c.get("text")) + "\n"
	return out


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	var loc: Node = root.get_node("Loc")
	var kit: GDScript = load("res://src/ui/collect_kit.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	_save.path = "user://_codex_screen_tests_save.json"
	_save.d = _save._defaults()
	loc.lang = "vi"
	loc.bilingual = false

	# --- fresh save: nothing dead, nothing shouting "???"
	var n := await _open({})
	_check(_buttons(n).filter(func(b): return b.disabled).is_empty(), "fresh: no disabled button")
	_check(not _text(n).contains("???"), "fresh: no ???")
	_check(_text(n._read).contains(loc.t("codex_empty")), "fresh: says how to find cards")
	_check(not n._foot.visible, "fresh: no card arrows")
	var faces := {}
	for k: String in ["true", "legend", "fiction"]:
		var chip: Button = n._chips[k]
		faces[chip.icon] = true
		_check(chip.text.begins_with(loc.t("kind_" + k)), k + ": the chip says the trust label")
		_check(not chip.has_theme_color_override("font_color"), k + ": ink chip label")
		var face := chip.get_theme_stylebox("normal")
		_check(chip.get_theme_color("font_color") == _ui.INK and face != null, k + ": ink on a block")
	_check(faces.size() == 3 and not faces.has(null), "three different chip shapes")
	# the arrows go round through "all episodes"
	n._step_episode(-1)
	_check(n._filter == _data.episodes[-1]["id"], "earlier from all: the last episode")
	n._step_episode(1)
	_check(n._filter == "all" and n._ep_opt.selected == 0, "later from the last: all episodes")
	await _close(n)

	# --- a kind this episode does not have, and one it has but nobody found
	var none := []
	var some := []
	for ep in _data.episodes:
		for k: String in ["true", "legend", "fiction"]:
			var count: int = ep.get("codex", []).filter(func(c): return str(c.get("kind", "true")) == k).size()
			(none if count == 0 else some).append([ep["id"], k])
	_check(not none.is_empty() and not some.is_empty(), "test data: kinds with and without cards")
	if not none.is_empty():
		n = await _open({"episode": none[0][0], "kind": none[0][1]})
		_check(_text(n._read).contains("không có thẻ thuộc loại"), "zero cards: no such kind")
		await _close(n)
	n = await _open({"episode": some[0][0], "kind": some[0][1]})
	_check(_text(n._read).contains(loc.t("codex_empty")), "unfound cards are not 'no such kind'")
	await _close(n)

	# --- a found card, by argument
	var ep: Dictionary = _data.episodes[1]
	var ids: Array = ep["codex"].map(func(c): return c["id"])
	_save.d["codex"] = [ids[0], ids[2], ids[3]]
	for width: int in [1280, 1558]:
		n = await _open({"episode": ep["id"], "card": ids[2]}, width)
		var row: Button = n._card_btns.get(ids[2])
		_check(n._cur == ids[2] and row != null and row.button_pressed, "%d: card argument selects its row" % width)
		_check(row != null and row.has_focus(), "%d: and focuses it" % width)
		_check(row != null and row.icon != null, "%d: row wears its trust mark" % width)
		_check(n._card_btns.size() == 3, "%d: only found cards are rows" % width)
		var c: Dictionary = _data.codex[ids[2]]
		var shown := _text(n._read)
		_check(shown.contains(loc.pick(c["title"])) and shown.contains(loc.pick(c["body"])), "%d: history text word for word" % width)
		_check(shown.contains(loc.t("kind_" + str(c.get("kind", "true")))), "%d: trust label in words" % width)
		_check(not c.has("source") or shown.contains(str(c["source"])), "%d: source" % width)
		_check((n._side.global_position.x > n._read.global_position.x + 200.0) == (width > 1500), "%d: side column only when wide" % width)
		_check(n._detail.size.x <= n._detail_scroll.size.x + 1.0, "%d: the card fits its scroll" % width)
		_check(n._foot.visible and _text(n._pos).contains("2/3"), "%d: position" % width)
		n._step_card(1)
		_check(n._cur == ids[3], "%d: next card" % width)
		n._step_card(1)
		_check(n._cur == ids[0], "%d: goes round" % width)
		await _close(n)
	# locked cards between found ones: one line per run
	n = await _open({"episode": ep["id"]})
	var runs := 0
	var prev_found := true
	for id in ids:
		var got: bool = _save.has_codex(id)
		runs += int(not got and prev_found)
		prev_found = got
	var lines := 0
	for line in _text(n._list).split("\n"):
		for i in range(1, ids.size() + 1):
			lines += int(line == kit.counted("ck_locked_n", i))
	_check(lines == runs, "one quiet line per run of cards not found (%d, %d)" % [lines, runs])
	await _close(n)

	# --- every found card, big English text: nothing sticks out of the scroll
	_save.d["codex"] = (_data.codex as Dictionary).keys()
	_save.set_v("text_scale", 130)
	_save.set_v("lang", "en")
	loc.lang = "en"
	loc.bilingual = true
	n = await _open({})
	var wide := []
	for id in n._order:
		n._show(id)
		if n._detail.get_combined_minimum_size().x > n._detail_scroll.size.x + 1.0:
			wide.append(id)
	_check(n._order.size() == _data.codex.size(), "full save lists every card")
	_check(wide.is_empty(), "too wide: %s" % str(wide.slice(0, 5)))
	await _close(n)

	# --- reduced motion: another card is there at once
	_save.set_v("reduce_motion", true)
	n = await _open({})
	n._step_card(1)
	_check(is_equal_approx(n._detail.modulate.a, 1.0) and n._tw == null, "reduced motion: no fade")
	await _close(n)

	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
