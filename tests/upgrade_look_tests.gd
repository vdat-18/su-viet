extends SceneTree
## Headless tests for the look of the upgrade cards and Steady / Bold (src/ui/upgrade_panel.gd,
## docs/ui/10-the-nang-cap-va-cau-do.md task 2).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/upgrade_look_tests.gd --quit-after 6000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

const PATH := "res://src/ui/upgrade_panel.gd"

var UIK: GDScript
var _fail := 0
var _save: Node
var _loc: Node
var _cards: Array = []


func _initialize() -> void:
	await process_frame
	UIK = load("res://src/ui/ui.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_upgrade_look_tests_save.json"
	_save.d = _save._defaults()
	_loc.set_language("vi")
	_cards = root.get_node("Data").upgrades
	for c in JSON.parse_string(FileAccess.get_file_as_string("res://src/data/boons.json"))["boons"]:
		if not _cards.any(func(x): return x["id"] == c["id"]):
			_cards = _cards + [c]
	for t: Callable in [test_fit, test_anatomy, test_motion, test_one_lit, test_farewell, test_tap, test_risk, test_no_literals]:
		var before := _fail
		await t.call()
		if _fail == before:
			print("PASS  %s" % t.get_method())
	_loc.bilingual = false
	_loc.set_language("vi")
	_save.path = saved_path
	_save.d = saved
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _bad(what: String) -> void:
	_fail += 1
	print("FAIL  " + what)


func _panel(choices: Array, touch := false) -> Control:
	var n: Control = load(PATH).new()
	n.theme = UIK.make_theme()
	n.choices = choices
	n.touchy = touch
	n.owned_tags = {"lua": true, "song": true, "trong": true, "bong": true}
	n.rerolls = 2
	n.reroll_cb = func(): return []
	n.bold_merit = 12
	root.add_child(n)
	return n


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _drop(n: Node) -> void:
	n.queue_free()
	for g in _ghosts():
		g.queue_free()
	await _frames(2)


func _ghosts() -> Array:
	return root.get_children().filter(func(c): return str(c.name).begins_with("Farewell") and not c.is_queued_for_deletion())


func _by(id: String) -> Dictionary:
	return _cards.filter(func(c): return c["id"] == id)[0]


func _unguard(n: Control) -> void:
	n._guard_until = 1
	await _frames(2)


## Every card, in groups of three, in one and in two languages, at both sizes; then the second step.
func test_fit() -> void:
	for bi in [false, true]:
		_loc.bilingual = bi
		for lang in ["vi", "en"]:
			_loc.set_language(lang)
			for size in [Vector2i(1280, 720), Vector2i(844, 390)]:
				root.size = size
				for sc in [100, 115, 130]:
					_save.d["text_scale"] = sc
					var worst := Vector2.ZERO
					var who := ""
					var open: Array = []  # all groups at once: one after another takes more frames than run_tests.sh allows
					for i in range(0, _cards.size(), 3):
						var at := mini(i, _cards.size() - 3)
						open.append([_panel(_cards.slice(at, at + 3), size.y < 500), _cards[at]["id"]])
					await _frames(3)
					for o: Array in open:
						var body: Control = o[0].find_child("Body", true, false)
						if body.size.y > worst.y:
							who = o[1]
						worst = worst.max(body.size)
					var n: Control = open[0][0]
					n.ask_risk = true
					n._take(n.choices[0])
					await _frames(3)
					worst = worst.max((n.find_child("Body", true, false) as Control).size)
					for b: Button in n._risk.get_children():
						if b.size.y < b.get_minimum_size().y:
							_bad("risk text cut")
					for o: Array in open:
						o[0].queue_free()
					for g in _ghosts():
						g.queue_free()
					await _frames(2)
					if worst.x > 1280.0 or worst.y > 720.0:
						_bad("bi=%s %s %s %d: needs %s (%s)" % [bi, lang, size, sc, worst, who])
	_save.d["text_scale"] = 100
	_loc.bilingual = false
	_loc.set_language("vi")
	root.size = Vector2i(1280, 720)


func test_anatomy() -> void:
	var n := _panel([_by("lua_finisher"), _by("lua_special"), _by("duo_lua_song")])
	await _frames(3)
	var texts: Array = []
	for card: Control in n._cards.get_children():
		if card.find_children("*", "Button", true, false).size() != 1:
			_bad("one button per card")
		if card.find_child("Crown", true, false) == null:
			_bad("no crown")
		if card.find_children("*", "", true, false).size() > 12:
			_bad("too many nodes in a card")
		if not is_equal_approx(card.size.x, 340.0) or card.size.y < 380.0:
			_bad("card size %s" % card.size)
		texts.append(" ".join(card.find_children("*", "Label", true, false).map(func(l): return l.text)))
	if texts[0].contains("Hiếm") or not texts[1].contains("Lửa · Hiếm") or not texts[2].contains("Lửa + Sóng · Kết hợp"):
		_bad("rarity in words: %s" % str(texts))
	await _drop(n)
	n = _panel([{"id": "x", "name": {"vi": "a", "en": "b"}, "desc": {"vi": "c", "en": "d"}}])  # a bare card
	await _frames(2)
	n._take(n.choices[0])
	await _drop(n)


func test_motion() -> void:
	_save.d["reduce_motion"] = true
	var n := _panel(_cards.slice(0, 3))
	await _frames(2)
	n._on_hover(n._cards.get_child(1), true)
	for card: Control in n._cards.get_children():
		if card.modulate.a != 1.0 or card.offset_transform_scale != Vector2.ONE or card.offset_transform_position != Vector2.ZERO:
			_bad("reduced motion: a card is not at rest")
	await _drop(n)
	_save.d["reduce_motion"] = false
	n = _panel(_cards.slice(0, 3))
	n._on_hover(n._cards.get_child(1), true)  # while it is still being dealt
	await create_timer(0.6, true, false, true).timeout
	for card: Control in n._cards.get_children():
		if card.modulate.a < 1.0 or not card.offset_transform_scale.is_equal_approx(Vector2.ONE):
			_bad("dealt cards come to rest")
	if not is_equal_approx(n._cards.get_child(1).offset_transform_position.y, -n.LIFT):
		_bad("lit card is not lifted")
	await _drop(n)


func test_one_lit() -> void:
	var n := _panel(_cards.slice(0, 3))
	await _unguard(n)
	var a: Control = n._cards.get_child(0)
	var c: Control = n._cards.get_child(2)
	var lit := func() -> Array: return n._cards.get_children().filter(func(x): return x.has_meta("lit"))
	if lit.call() != [a]:
		_bad("the focused card is lit")
	var was := a.size
	n._on_hover(c, true)
	if lit.call() != [c]:
		_bad("the mouse wins")
	n._on_hover(c, false)
	await _frames(2)
	if lit.call() != [a] or a.size != was:
		_bad("back to the focused card, same size")
	n._fill()
	await _frames(2)
	if n._hover != null or n._focus != null:
		_bad("new cards start unlit")
	await _drop(n)


func test_farewell() -> void:
	for calm in [false, true]:
		_save.d["reduce_motion"] = calm
		for risk in [false, true]:
			var n := _panel(_cards.slice(0, 3))
			n.ask_risk = risk
			var got: Array = []
			n.picked.connect(func(u): got.append(u))
			await _unguard(n)
			var card: Control = n._cards.get_child(1)
			var at := card.get_global_rect()
			(card.find_child("Take", true, false) as Button).pressed.emit()
			n._take(n.choices[0])  # one pick only
			var g := _ghosts()
			if g.size() != 1 or got.size() != (0 if risk else 1):
				_bad("one ghost, picked at once: %d %s" % [g.size(), str(got)])
				await _drop(n)
				continue
			if not card.get_global_rect().is_equal_approx(at) or g[0].z_index != n.z_index:
				_bad("the ghost keeps its place: %s %s" % [at, card.get_global_rect()])
			for c: Control in [g[0]] + g[0].find_children("*", "Control", true, false):
				if c.mouse_filter != Control.MOUSE_FILTER_IGNORE or c.focus_mode != Control.FOCUS_NONE:
					_bad("the ghost takes input: %s" % c)
			if not risk:
				n.queue_free()  # as run.gd does
			await create_timer(1.0, true, false, true).timeout
			await _frames(2)
			if not _ghosts().is_empty():
				_bad("the ghost stays")
			if is_instance_valid(n):
				await _drop(n)
	_save.d["reduce_motion"] = false
	var bot := _panel(_cards.slice(0, 3))
	bot.picked.emit(bot.choices[0])
	if not _ghosts().is_empty():
		_bad("a bot's pick needs no ghost")
	await _drop(bot)


func _click(at: Vector2, to: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at if down else to
		e.global_position = e.position
		root.push_input(e, true)
	await _frames(1)


func test_tap() -> void:
	var n := _panel(_cards.slice(0, 3))
	var got: Array = []
	n.picked.connect(func(u): got.append(u["id"]))
	await _frames(3)
	for part in ["Crown", ""]:
		var card: Control = n._cards.get_child(2)
		var spot: Control = card.find_child(part, true, false) if part != "" else card.find_children("*", "RichTextLabel", true, false)[0]
		await _click(spot.get_global_rect().get_center(), spot.get_global_rect().get_center())
		if not got.is_empty():
			_bad("tap during the guard")
	await _unguard(n)
	var mid: Vector2 = n._cards.get_child(2).find_child("Crown", true, false).get_global_rect().get_center()
	await _click(mid, mid + Vector2(0, 90))
	if not got.is_empty():
		_bad("a drag is not a tap")
	await _click(mid, mid)
	if got != [_cards[2]["id"]]:
		_bad("tap on the card: %s" % str(got))
	await _drop(n)


func test_risk() -> void:
	var sizes := []
	for i in 2:
		var n := _panel(_cards.slice(0, 3))
		n.ask_risk = true
		n._take(n.choices[0])
		await _frames(3)
		if n._cards.is_visible_in_tree() or n._reroll_btn.is_visible_in_tree() or n._title.text != _loc.t("risk_title"):
			_bad("the cards make room for the question")
		var faces := []
		for b: Button in n._risk.get_children():
			faces.append(b.get_theme_stylebox("normal"))
			if b.get_theme_stylebox("normal").get_margin(SIDE_TOP) < 58.0 or b.size.y < 190.0:
				_bad("no room for the emblem")
		if faces[0] == faces[1]:
			_bad("steady and bold look alike")
		sizes.append(n._tall.size())
		await _drop(n)
	if sizes[0] != sizes[1]:
		_bad("style boxes pile up: %s" % str(sizes))


func test_no_literals() -> void:
	if FileAccess.get_file_as_string(PATH).contains("Color(\""):
		_bad("colour literal")
