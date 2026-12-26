extends SceneTree
## Headless tests for the handscroll story screen (docs/ui/06-truyen.md, T3 and T4): layout and motion.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/story_layout_tests.gd --quit-after 6000

const Wait := preload("res://tests/support/wait.gd")
const PATH := "res://src/ui/story.gd"
const SCREENS := [Vector2(1280, 720), Vector2(1558, 720)]

var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node
var _data: Node
var _ui: GDScript  # loaded late: the autoloads it names do not exist yet when this script compiles


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	var mine: Dictionary = _save.d.duplicate(true)
	await _t_layout()
	await _t_one_red()
	await _t_open()
	await _t_changes()
	await _t_reduced()
	await _t_advance()
	await _t_short()
	_t_source()
	_save.d = mine
	print("---- story layout: %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


## A fresh story page of an exact size, laid out.
func _story(args: Dictionary, screen: Vector2, settings := {}) -> Control:
	_save.d = _save._defaults()
	for k: String in settings:
		_save.d[k] = settings[k]
	var n: Control = (load(PATH) as GDScript).new()
	n.set("args", args)
	n.set_anchors_preset(Control.PRESET_TOP_LEFT)
	n.size = screen
	n.theme = _ui.make_theme()
	root.add_child(n)
	return n


func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _longest() -> Array:
	var best := ["", "", 0]
	var most := 0
	for ep: Dictionary in _data.episodes:
		for part: String in ["intro", "outro"]:
			for i in (ep[part] as Array).size():
				var n: int = str(ep[part][i]["text"]["vi"]).length() + str(ep[part][i]["text"]["en"]).length()
				if n > most:
					most = n
					best = [ep["id"], part, i]
	return best


func _t_layout() -> void:
	var long := _longest()
	var cases := [["ep02_aduongvuong", "intro", 0], ["ep19c_namtien", "intro", 0], ["ep04b_champa", "intro", 7], ["ep04_haibatrung", "outro", 4], long]
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		for both: bool in [false, true]:
			_loc.bilingual = both
			for scale: int in [100, 115, 130]:
				for screen: Vector2 in SCREENS:
					for c: Array in cases:
						var n := _story({"episode": c[0], "beats": c[1], "then": "run"}, screen, {"text_scale": scale})
						n._show(c[2])
						await _frames(5)
						_layout(n, screen, "%s %s bi=%s %d%% %s" % [c, lang, both, scale, screen])
						n.queue_free()
						await process_frame
	_loc.lang = "vi"
	_loc.bilingual = false


func _layout(n: Control, screen: Vector2, where: String) -> void:
	var page := Rect2(Vector2.ZERO, screen)
	var sheet: Rect2 = n._sheet.get_global_rect()
	_check(absf(sheet.end.y - 694.0) < 1.0, where + " sheet bottom " + str(sheet))
	_check(absf(sheet.position.x - 40.0) < 1.0 and absf(sheet.end.x - screen.x + 40.0) < 1.0, where + " sheet sides " + str(sheet))
	_check(page.encloses(sheet.grow(14.0)), where + " rollers off screen " + str(sheet))
	var card: Rect2 = n._card.get_global_rect()
	_check(card.position.y < sheet.position.y and page.encloses(card), where + " portrait " + str(card))
	var a: Rect2 = n._next.get_global_rect()
	var b: Rect2 = n._skip.get_global_rect()
	_check(a.size.y >= 56.0 and b.size.y >= 56.0 and b.position.y - a.end.y >= 12.0, where + " blocks %s %s" % [a, b])
	_check(sheet.encloses(a) and sheet.encloses(b), where + " blocks leave the sheet")
	_check(n._text_box.size.x <= 32.0 * _ui.fs(24) + 0.5 and n._text_box.size.x > 400.0, where + " column %s" % n._text_box.size.x)
	for c: Control in [n._name, n._badges, n._count, n._pips, n._text_box]:
		_check(not c.is_visible_in_tree() or sheet.encloses(c.get_global_rect()), where + " %s outside the sheet" % c.name)
	_check(not n._text_box.get_global_rect().intersects(a) and not card.intersects(n._text_box.get_global_rect()), where + " text overlaps")
	if n._hint.visible:
		_check(absf(n._hint.global_position.y - n._name.global_position.y) < 20.0, where + " hint wrapped")
	if n._ribbon != null and n._ribbon.visible:
		var r: Rect2 = n._ribbon.get_global_rect()
		_check(page.encloses(r) and not r.intersects(sheet.grow(14.0)) and not r.intersects(card), where + " recap " + str(r))


## Exactly one red block: the way to the battle, else "Continue".
func _t_one_red() -> void:
	var red: StyleBox = _ui.primary(Button.new()).get_theme_stylebox("normal")
	for c: Array in [[{"beats": "prologue", "then": "play_next"}, true], [{"beats": "prologue", "then": "timeline"}, false]]:
		var n := _story(c[0], SCREENS[0])
		_check((n._skip.get_theme_stylebox("normal") == red) == c[1], "red skip " + str(c))
		_check((n._next.get_theme_stylebox("normal") == red) != c[1], "red next " + str(c))
		_check(n._next.focus_mode == Control.FOCUS_NONE, "the page is the next target")
		n.queue_free()
		await process_frame


func _t_open() -> void:
	var n := _story({"episode": "ep02_aduongvuong", "beats": "intro", "then": "run"}, SCREENS[0])
	_check(n._sheet.open == 0.0, "starts rolled up")
	await Wait.until(self, func() -> bool: return n._sheet.open == 1.0)
	_check(n._sheet.open == 1.0, "opens by itself")
	n.queue_free()
	n = _story({"episode": "ep02_aduongvuong", "beats": "intro", "then": "run"}, SCREENS[0])
	n._advance()
	_check(n._sheet.open == 1.0 and n._text.visible_characters == n._full_chars and n._i == 0, "first tap opens the scroll and completes the line")
	await _frames(20)
	_check(n._sheet.open == 1.0, "and it stays open")
	n.queue_free()
	await process_frame


func _t_changes() -> void:
	var n := _story({"episode": "ep04_haibatrung", "beats": "outro", "then": "timeline"}, SCREENS[0])
	var last: int = n._beats.size() - 1
	await _frames(3)
	_check(int(n._pips.get_meta("done")) == 1, "one coin on the first beat")
	n._show(last)
	_check(int(n._pips.get_meta("done")) == n._beats.size(), "all coins on the last beat")
	_check(n._card.has_meta("fx_tw"), "a new speaker arrives")
	_check(n._badges.get_child(0).offset_transform_scale.x > 1.0, "a new label lands")
	n._show(last)
	_check(n._badges.get_child(0).offset_transform_scale == Vector2.ONE, "the same label stays put")
	n._advance()
	_check(n._arrow_tw != null, "the arrow nudges when the line is complete")
	await Wait.until(self, func() -> bool: return n._arrow_tw == null)
	_check(n._arrow_tw == null, "and rests")
	await Wait.until(self, func() -> bool: return get_processed_tweens().is_empty(), 5.0)
	_check(get_processed_tweens().is_empty(), "no tween loops for ever")
	n.queue_free()
	await process_frame


func _t_reduced() -> void:
	for key: String in ["reduce_motion", "low_fx"]:
		var n := _story({"episode": "ep02_aduongvuong", "beats": "intro", "then": "run"}, SCREENS[0], {key: true})
		_check(n._text.visible_characters == n._full_chars, key + " whole line at once")
		_check(n._sheet.open == 1.0 and n._weather == null, key + " still")
		var t0 := Time.get_ticks_msec()
		await Wait.until(self, func() -> bool: return get_processed_tweens().is_empty())
		_check(get_processed_tweens().is_empty(), key + " fades end")
		_check(Time.get_ticks_msec() - t0 < 1500, key + " fades are short")
		_check(n._sheet.modulate.a == 1.0 and n._art.modulate.a == 1.0, key + " all shown")
		n._show(1)
		_check(n._text.visible_characters == n._full_chars and n._art.scale == Vector2.ONE, key + " next beat still")
		n.queue_free()
		await process_frame


## On a text taller than the sheet: complete, scroll, then go on.
func _t_advance() -> void:
	var n := _story({"episode": "ep02_aduongvuong", "beats": "intro", "then": "run"}, SCREENS[0])
	n._text.text = (n._text.text + "\n").repeat(5)
	n._full_chars = n._text.get_total_character_count()
	await _frames(6)
	n._advance()
	_check(n._text.visible_characters == n._full_chars and n._i == 0, "1: completes")
	n._advance()
	await process_frame
	_check(n._text_box.scroll_vertical > 0 and n._i == 0, "2: scrolls")
	for k in 12:
		if n._i == 0:
			n._advance()
			await process_frame
	_check(n._at == 1 and n._i == n._order[1], "3: goes on")
	n.queue_free()
	await process_frame


## Stands in for main.gd: remembers where the story went.
class FakeMain extends Node:
	var ui: Control
	var current: Node
	var went: Array = []

	func goto(scene: String, a: Dictionary = {}) -> void:
		went.append([scene, a.duplicate(true)])

	func toast(text: String, _c: Color = Color.WHITE) -> void:
		went.append(["toast", text])


## Before a battle: a few beats, then the choice between the battle and the rest; no card is lost, nothing is announced.
func _t_short() -> void:
	var fx := root.get_node("Fx")
	var was: Variant = fx.main
	var scr: GDScript = load("res://src/ui/story.gd")
	for id: String in scr.KEY_BEATS:
		var beats: Array = root.get_node("Data").episode(id)["intro"]
		var key: Array = scr.KEY_BEATS[id]
		_check(key.size() in [3, 4] and key.max() < beats.size(), id + ": three or four beats that exist")
		_check(key.min() >= 0 and range(1, key.size()).all(func(i: int): return key[i] > key[i - 1]), id + ": in the order of the story")
	for e: Dictionary in root.get_node("Data").episodes:
		_check(scr.KEY_BEATS.has(e["id"]), str(e["id"]) + " has its short telling")
	for more: bool in [false, true]:
		var main := FakeMain.new()
		root.add_child(main)
		fx.main = main
		var n := _story({"episode": "ep17_bachdang1288", "beats": "intro", "then": "run"}, SCREENS[0])
		var cards := {}
		for b: Dictionary in n._beats:
			for c in b.get("unlock", []):
				cards[str(c)] = true
		var told := [n._i]
		for k in 2:
			n._text.visible_characters = n._full_chars
			n._sheet.open = 1.0
			n._show(n._order[n._at + 1])
			told.append(n._i)
		_check(told == scr.KEY_BEATS["ep17_bachdang1288"], "told: %s" % [told])
		_check(n._count.text == "3 / 3" and n._next.text == root.get_node("Loc").t("story_more") and n._skip.text == root.get_node("Loc").t("story_go"), "the fork: %s, %s, %s" % [n._count.text, n._next.text, n._skip.text])
		n._text.visible_characters = n._full_chars
		n._sheet.open = 1.0
		n._text_box.scroll_vertical = 100000
		if more:
			n._next.pressed.emit()
			_check(n._at == 3 and n._count.text == "4 / %d" % n._beats.size() and main.went.is_empty(), "Hear more goes on: %s" % n._count.text)
			var rest := [n._i]
			while n._at + 1 < n._beats.size():
				n._show(n._order[n._at + 1])
				rest.append(n._i)
			var all: Array = told + rest
			all.sort()
			_check(all == range(n._beats.size()), "every beat once: %s" % [all])
			_check(rest == range(n._beats.size()).filter(func(i: int): return not told.has(i)), "the rest in order")
			_check(n._cards.visible and n._new_cards == cards.size(), "%d new cards shown" % n._new_cards)
			n._skip_story()
		else:
			n._advance()
		_check(main.went.size() == 1 and main.went[0][0] == "run", "then the battle: %s" % [main.went])
		_check(cards.size() > 0 and cards.keys().all(func(c: String): return root.get_node("Save").has_codex(c)), "every card is in the album")
		n.queue_free()
		fx.main = was
		main.free()
		await process_frame
	var w := _story({"episode": "ep17_bachdang1288", "beats": "intro", "then": "watch"}, SCREENS[0])
	_check(w._short == 0 and w._order == range(w._beats.size()), "watching tells the whole story")
	w.queue_free()
	await process_frame


func _t_source() -> void:
	var src := FileAccess.get_file_as_string(PATH)
	_check(not "sin(Time.get_ticks_msec" in src, "no endless pulse")
	_check(not "PackedVector2Array([" in src, "weather allocates nothing per leaf")


func _check(ok: bool, msg: String) -> void:
	if ok:
		_pass += 1
		return
	_fail += 1
	if _fail <= 15:
		print("FAIL  " + msg)
