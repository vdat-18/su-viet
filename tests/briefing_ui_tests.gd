extends SceneTree
## Headless tests: the war-council table of the pre-battle briefing (src/game/briefing.gd, docs/ui/07).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/briefing_ui_tests.gd --quit-after 6000
## Uses a scratch save path; the real save is not touched.

const DESK := Vector2(1280, 720)

var Briefing: GDScript
var UIS: GDScript
var Terrain: GDScript
var _fail := 0
var _save: Node
var _loc: Node


class FakeArmy extends RefCounted:
	func alive_count() -> int:
		return 6


class FakeSide extends RefCounted:
	var kind := "rescue"
	var n := 3
	var pct := 60
	var folk: Array = [{"p": Vector2(900, 300)}]
	var many := true

	func offers() -> Array:
		return ["rescue", "dodge", "finisher"] if many else []

	func offer_title(k: String) -> String:
		return "Đưa 3 người dân đến nơi an toàn: đi tới chỗ họ đang vẫy tay." if k == "rescue" else "Né hoàn hảo 3 lần (" + k + ")"

	func title() -> String:
		return offer_title(kind)

	func has_mark(_ep: String, k: String) -> bool:
		return k == "dodge"

	func pick(k: String) -> void:
		kind = k


class FakeRun extends Node:
	var ep := {}
	var army = FakeArmy.new()
	var tide_mode := false
	var terrain = null
	var side = FakeSide.new()
	var target = null
	var land := true
	var line_rule := false
	var player := Node2D.new()
	var WW := 2240.0
	var WH := 1260.0
	var endless := false
	var boss_only := false
	var args := {}
	var diff := "normal"
	var coop = null

	func set_coop(on: bool) -> void:
		coop = self if on else null

	func set_difficulty(d: String) -> void:
		diff = d


func _initialize() -> void:
	await process_frame
	Briefing = load("res://src/game/briefing.gd")
	UIS = load("res://src/ui/ui.gd")
	Terrain = load("res://src/game/terrain.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var lang: String = _loc.lang
	_save.path = "user://_briefing_ui_tests_save.json"
	await _full_form()
	await _choices()
	await _chips()
	await _reduced()
	await _touch()
	await _looks()
	await _no_army()
	await _every_episode()
	await _poster()
	await _poster_goals()
	await _toggle()
	await _keys_reach()
	_loc.lang = lang
	_save.d = saved
	_save.path = saved_path
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL  " + what)


func _reset(lang := "vi", more := {}) -> void:
	_save.d = _save._defaults()
	_save.d["seen"].append("tutorial_controls")
	_save.d.merge(more, true)
	_loc.lang = lang


func _open(run: FakeRun, ep_id := "ep01_hongbang", room := DESK, full := true) -> Control:
	run.ep = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % ep_id))
	run.player.position = Vector2(420, 630)
	var host := Control.new()
	host.size = room
	root.add_child(host)
	host.add_child(run)
	run.add_child(run.player)
	if run.terrain == null:
		var t: Node = Terrain.new()
		run.add_child(t)
		t.setup(run, run.ep, Vector2(run.WW, run.WH))
		run.terrain = t
	var b: Control = Briefing.new()
	host.add_child(b)
	b.open(run)
	b.show_details(full)
	for i in 4:
		await process_frame
	return b


func _close(b: Control) -> void:
	b.get_parent().free()


func _of(n: Node, type: String) -> Array:
	return n.find_children("*", type, true, false)


func _scale(b: Control) -> float:
	return (b._pan as Control).scale.x


func _full_form() -> void:
	for lang: String in ["vi", "en"]:
		_reset(lang)
		var b := await _open(FakeRun.new())
		_ok(is_equal_approx(_scale(b), 1.0), "%s: three side goals fit without shrinking, height %d" % [lang, b._pan.size.y])
		_ok(b._pan.size.x <= DESK.x - 16.0, "%s: sheet width %d" % [lang, b._pan.size.x])
		var red := 0
		for x: Button in _of(b, "Button"):
			_ok(x.size.y >= 56.0, "%s: button '%s' is %d high" % [lang, x.text, x.size.y])
			_ok(x.get_theme_font_size("font_size") >= 18, "%s: button text size" % lang)
			if x.get_theme_stylebox("normal") == UIS._button_boxes("primary")["normal"]:
				red += 1
		_ok(red == 1, "%s: one red button, got %d" % [lang, red])
		for l: Label in _of(b, "Label"):
			_ok(l.get_theme_font_size("font_size") >= 18, "%s: '%s' is too small" % [lang, l.text])
			_ok(l.get_line_count() <= l.get_visible_line_count(), "%s: '%s' is cut" % [lang, l.text])
		await create_timer(0.6).timeout
		for c: Control in _of(b, "Control"):
			_ok(c.modulate == Color.WHITE, "%s: %s is tinted by modulate" % [lang, c.get_class()])
			_ok(not c.is_processing(), "%s: %s runs every frame" % [lang, c.name])
		var go: Rect2 = b._go.get_global_rect()
		_ok(go.end.x > 1200.0 and go.get_center().y > 560.0, "%s: Start is bottom right: %s" % [lang, go])
		_close(b)


func _choices() -> void:
	_reset()
	var run := FakeRun.new()
	var b := await _open(run)
	_ok(b.can_ambush and b.choice == "follow", "a forest near the hero allows an ambush")
	for c: String in ["line", "ambush", "follow"]:
		var at: Vector2 = b._go.global_position
		var light: Texture2D = b.ART.formation_tex(c, true)
		b._select(c)
		await process_frame
		for k: String in b._btns:
			var t: Button = b._btns[k]
			_ok(t.has_theme_stylebox_override("normal") == (k == c), "%s chosen: face of %s" % [c, k])
			_ok((t.icon == light) == (k == c), "%s chosen: picture of %s" % [c, k])
		_ok(b.choice == c and b._desc.text == _loc.t("brief_" + c + "_desc"), "%s is explained" % c)
		_ok(b._map._ring == (c == "ambush"), "%s: ambush ring" % c)
		_ok(b._go.global_position == at, "%s: Start stays under the finger" % c)
	var had: int = b._legend_box.get_child_count()
	var rows: Dictionary = {}
	for k: String in b._goal_btns:
		rows[k] = b._goal_btns[k].size
	b._goal_btns["dodge"].pressed.emit()
	await process_frame
	_ok(run.side.kind == "dodge" and b._legend_box.get_child_count() == had - 1, "villagers leave the key with their goal")
	_ok(b._map._folk.is_empty(), "villagers leave the map with their goal")
	for k: String in b._goal_btns:
		var t: Button = b._goal_btns[k]
		_ok(t.has_theme_stylebox_override("normal") == (k == "dodge"), "goal row %s" % k)
		_ok(t.size == rows[k], "goal row %s keeps its size" % k)
	var got: Array = []
	b.done.connect(func(c: String): got.append(c))
	b._finish()
	_ok(got == ["follow"], "Start reports the choice at once")
	_close(b)


func _chips() -> void:
	_reset()
	var run := FakeRun.new()
	var b := await _open(run)
	var calm: StyleBox = b._chip.get_theme_stylebox("normal")
	while run.diff != "hard":
		b._cycle_difficulty()
	_ok(b._chip.get_theme_stylebox("normal") != calm and b._chip.modulate == Color.WHITE, "a hard battle turns the chip gold")
	if b._coop_chip != null:
		b._toggle_coop()
		_ok(b._coop_chip.has_meta("sel_prev"), "two players on: chosen look")
		b._toggle_coop()
		_ok(not b._coop_chip.has_meta("sel_prev"), "two players off: plain look")
	_close(b)


func _reduced() -> void:
	_reset("vi", {"reduce_motion": true})
	var b := await _open(FakeRun.new())
	b._select("line")
	_ok(b._map._tween == null and b._map._k == 1.0, "reduced motion: allies jump to their posts")
	_ok(b._desc.modulate == Color.WHITE and b._pan.modulate == Color.WHITE, "reduced motion: no fades")
	_close(b)


func _touch() -> void:
	# a phone plays battles on the 1280 x 720 canvas; 1558 is 844 x 390 with the whole screen
	for room: Vector2 in [DESK, Vector2(1558, 720)]:
		for lang: String in ["vi", "en"]:
			_reset(lang, {"touch": true, "text_scale": 115})
			var b := await _open(FakeRun.new(), "ep01_hongbang", room)
			var all := ""
			for x: Node in _of(b, "Button") + _of(b, "Label"):
				all += str(x.text) + "\n"
			_ok(not all.contains("Enter") and not all.contains("1, 2, 3") and b._keys == null, "%s: no key names on touch" % lang)
			_ok(not str(b._btns["follow"].text).contains("1"), "%s: no key number on touch" % lang)
			_ok(_scale(b) >= 0.90, "%s %d: scale %.3f, sheet %s" % [lang, room.x, _scale(b), b._pan.size])
			var r: Rect2 = Rect2(b._pan.global_position, b._pan.size * b._pan.scale)
			_ok(Rect2(Vector2.ZERO, room).encloses(r), "%s %d: sheet on screen %s" % [lang, room.x, r])
			if room.x > 1500.0:
				_ok(r.position.x >= 44.0, "clear of a notch")
			_close(b)


## Largest text, high contrast and easy-read fonts still leave everything on the screen.
func _looks() -> void:
	for look: Dictionary in [{"text_scale": 130}, {"high_contrast": true}, {"dyslexia": true}, {"text_scale": 130, "dyslexia": true, "touch": true}]:
		for lang: String in ["vi", "en"]:
			_reset(lang, look)
			var b := await _open(FakeRun.new())
			_ok(Rect2(Vector2.ZERO, DESK).encloses(Rect2(b._pan.global_position, b._pan.size * b._pan.scale)), "%s %s: sheet on screen" % [lang, look])
			# shrinking to fit must not undo the larger text: captions stay at 16 units or more on screen
			_ok(UIS.fs(18) * _scale(b) >= 16.0, "%s %s: scale %.3f, sheet %s" % [lang, look, _scale(b), b._pan.size])
			_close(b)


func _no_army() -> void:
	for tide: bool in [false, true]:
		_reset()
		var run := FakeRun.new()
		run.tide_mode = tide
		if not tide:
			run.army = null
		run.side.many = false
		var b := await _open(run)
		_ok(b._btns.is_empty() and b._desc == null, "no tablets without troops")
		var want: String = _loc.t("brief_tide" if tide else "brief_no_army")
		_ok(_of(b, "Label").any(func(l: Label): return l.text == want), "it says why there are no troops")
		_ok(is_equal_approx(_scale(b), 1.0), "fits without troops")
		_close(b)


## History text is shown whole for every battle, both languages.
func _every_episode() -> void:
	for f: String in DirAccess.get_files_at("res://src/data/episodes"):
		if not f.begins_with("ep") or not f.ends_with(".json"):
			continue
		for lang: String in ["vi", "en"]:
			_reset(lang)
			var b := await _open(FakeRun.new(), f.get_basename())
			var words: Array = _of(b, "Label").map(func(l: Label): return l.text)
			for key: String in ["title", "year", "objective"]:
				_ok(words.has(_loc.pick(b.run.ep[key])), "%s %s: %s shown whole" % [f, lang, key])
			_ok(_scale(b) >= 0.93, "%s %s: scale %.3f, sheet %s" % [f, lang, _scale(b), b._pan.size])
			_ok(b._pan.size.x <= DESK.x - 16.0, "%s %s: sheet width %d" % [f, lang, b._pan.size.x])
			_close(b)


## Words of letters on the sheet; the "Em" on the map counts, icons with numbers do not.
func _words(b: Control) -> int:
	var n := 0
	for x: Control in _of(b, "Label") + _of(b, "Button"):
		if x.is_visible_in_tree():
			for w: String in str(x.text).replace("\n", " ").split(" ", false):
				n += int(w.to_upper() != w.to_lower())
	return n


## The poster every battle opens with: title, order with its truth label, side goal as a picture, one red button.
func _poster() -> void:
	var most := {}
	for f: String in DirAccess.get_files_at("res://src/data/episodes"):
		if not f.begins_with("ep") or not f.ends_with(".json"):
			continue
		for lang: String in ["vi", "en"]:
			for learn: bool in [false, true]:
				_reset(lang, {"learn": learn})
				var run := FakeRun.new()
				var b := await _open(run, f.get_basename(), DESK, false)
				var tag := "%s %s learn %s: " % [f, lang, learn]
				var order: Dictionary = run.ep.get("order", {})
				var text: String = str(order.get(lang, ""))
				_ok(text != "" and text.split(" ", false).size() <= 8, tag + "an order of at most eight words: '%s'" % text)
				var words: Array = _of(b, "Label").map(func(l: Label): return l.text)
				_ok(words.has(text), tag + "the order is shown")
				var kind := str(order.get("kind", ""))
				_ok(kind in ["", "legend", "fiction"], tag + "kind " + kind)
				for k: String in ["legend", "fiction"]:
					_ok(words.has(_loc.t("brief_kind_" + k)) == (k == kind), tag + "label " + k)
				_ok(words.has(_loc.pick(run.ep["year"])) == learn, tag + "the year")
				_ok(b._btns.size() == (3 if learn else 0) and b._desc == null, tag + "formations")
				var n := _words(b)
				most[[lang, learn]] = maxi(n, int(most.get([lang, learn], 0)))
				if not learn:
					_ok(n <= 20, tag + "%d words" % n)
				_ok(_scale(b) >= 0.93 and Rect2(Vector2.ZERO, DESK).encloses(Rect2(b._pan.global_position, b._pan.size * b._pan.scale)), tag + "scale %.3f" % _scale(b))
				for l: Label in _of(b, "Label"):
					_ok(l.get_line_count() <= l.get_visible_line_count(), tag + "'%s' is cut" % l.text)
				_close(b)
	print("      most words on the poster: ", most)


func _poster_goals() -> void:
	for kind: String in ["rescue", "officers", "keep_allies", "no_hurt_target", "scrolls", "snag", "dodge", "finisher"]:
		_reset()
		var run := FakeRun.new()
		run.side.kind = kind
		var b := await _open(run, "ep01_hongbang", DESK, false)
		var chip := b.find_child("SideGoal", true, false) as Button
		var words: Array = _of(chip, "Label").map(func(l: Label): return l.text)
		_ok(words == [">60%" if kind == "no_hurt_target" else "×3", "+15"], "%s: %s" % [kind, words])
		_ok(chip.get_meta("tip") == run.side.offer_title(kind) and chip.size.y >= 56.0, kind + ": the whole sentence is its tip")
		chip.pressed.emit()
		await process_frame
		_ok(b.details and b._goal_btns.size() == 3, kind + ": a tap opens the choice of goals")
		_close(b)


## "i" opens and closes the long form; what was chosen stays.
func _toggle() -> void:
	_reset("vi", {"learn": false})
	var run := FakeRun.new()
	var b := await _open(run, "ep01_hongbang", DESK, false)
	_ok(b._chip == null and b._coop_chip == null and b._goal_btns.is_empty(), "the poster has no settings")
	for k in [KEY_T, KEY_P, KEY_1, KEY_2, KEY_3]:
		_press(b, k)
	_ok(run.diff == "normal" and run.coop == null and b.choice == "follow", "their keys do nothing there")
	_press(b, KEY_I)
	await process_frame
	_ok(b.details and b._chip != null and b._btns.size() == 3, "I opens the details")
	_press(b, KEY_2)
	_press(b, KEY_T)
	_ok(b.choice != "follow" and run.diff != "normal", "now they work")
	var was := str(b.choice)
	(b._more as Button).pressed.emit()
	await process_frame
	await process_frame
	_ok(not b.details and b.choice == was, "the choice stays")
	_ok(root.gui_get_focus_owner() == b._go, "Start has the focus")
	var got: Array = []
	b.done.connect(func(c: String): got.append(c))
	_press(b, KEY_ENTER)
	_ok(got == [was], "Enter starts from the poster: %s" % [got])
	_close(b)


func _press(b: Control, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	b._input(ev)


## Real D-pad and arrow presses reach every button of both forms; A or Enter on "i" opens and closes the details.
func _keys_reach() -> void:
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)   # it owns what gamepad A does
	for i in 5:
		await process_frame
	var kinds: Array = ["rescue", ""]
	for pad: bool in [false, true]:
		for learn: bool in [false, true]:
			for kind: String in kinds:
				var tag := "%s, learn %s, side goal '%s': " % ["gamepad" if pad else "keyboard", learn, kind]
				_reset("vi", {"learn": learn})
				main._pad_menu_keys(false)   # as in a battle
				var run := FakeRun.new()
				run.side.kind = kind
				run.side.many = kind != ""
				var b := await _open(run, "ep01_hongbang", DESK, false)
				await _reach_all(b, tag + "poster")
				b._go.grab_focus()
				for i in 1 if kind == "" else 2:
					await _tap(pad, KEY_UP, JOY_BUTTON_DPAD_UP)
				_ok(b._more.has_focus(), tag + "up from Start reaches i")
				_ok(b._more.get_theme_stylebox("focus").get_minimum_size() != Vector2.ZERO, tag + "i has a ring")
				await _tap(pad, KEY_ENTER, JOY_BUTTON_A)
				_ok(b.details and b._more.has_focus(), tag + "i opens the details and keeps the ring")
				_ok(not b._more.get_theme_stylebox("focus") is StyleBoxEmpty, tag + "i has a ring while it is on")
				await _reach_all(b, tag + "details")
				await _tap(pad, KEY_ENTER, JOY_BUTTON_A)
				_ok(not b.details and b._more.has_focus(), tag + "i closes them")
				if kind != "":
					await _tap(pad, KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
					await _tap(pad, KEY_ENTER, JOY_BUTTON_A)
					_ok(b.details and (b._goal_btns[kind] as Button).has_focus(), tag + "the side goal leads to its row")
				var got: Array = []
				b.done.connect(func(c: String): got.append(c))
				b._go.grab_focus()
				await _tap(pad, KEY_ENTER, JOY_BUTTON_A)
				_ok(got.size() == 1, tag + "Start starts")
				var a := InputEventJoypadButton.new()
				a.button_index = JOY_BUTTON_A
				_ok(not a.is_action("ui_accept"), tag + "in the battle A is only the dash again")
				run.get_parent().free()
	main.free()


func _tap(pad: bool, code: Key, button: JoyButton) -> void:
	for down: bool in [true, false]:
		if pad:
			var j := InputEventJoypadButton.new()
			j.button_index = button
			j.pressed = down
			Input.parse_input_event(j)
		else:
			var k := InputEventKey.new()
			k.keycode = code
			k.physical_keycode = code
			k.pressed = down
			Input.parse_input_event(k)
		for i in 3:
			await process_frame


func _reach_all(b: Control, what: String) -> void:
	await process_frame
	var vis := {b._go: true}
	var todo: Array = [b._go]
	while not todo.is_empty():
		var c: Control = todo.pop_back()
		for side in 4:
			var n := c.find_valid_focus_neighbor(side)
			if n != null and b.is_ancestor_of(n) and not vis.has(n):
				vis[n] = true
				todo.append(n)
	for x: Button in _of(b, "Button"):
		if x.is_visible_in_tree() and not x.disabled:
			_ok(vis.has(x), what + ": '%s' is out of reach" % x.text)
