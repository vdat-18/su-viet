extends SceneTree
## Timeline cards (docs/ui/05-chon-bai-dong-thoi-gian.md, T3): selection, seal, locked look, sheet and fold.
## Run: bash tools/godot.sh --headless --path . -s res://tests/timeline_cards_tests.gd --quit-after 6000

const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720)]


## Stands in for main.gd: remembers where a button wanted to go.
class FakeMain extends Node:
	var ui: Control
	var current: Node
	var went: Array = []

	func goto(scene: String, a: Dictionary = {}) -> void:
		went.append([scene, a.duplicate(true)])

var _save: Node
var _loc: Node
var _data: Node
var _ui: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	_save.path = "user://_timeline_cards_tests_save.json"
	for t: Callable in [t_selected_card, t_seal_and_locked, t_layout, t_era_words, t_no_motion, t_two_modes, t_layout_just_play, t_few_words]:
		_save.d = _save._defaults()
		_save.set_v("voice", false)
		_loc.lang = "vi"
		var e: Array = await t.call()
		if e.is_empty():
			_pass += 1
			print("PASS  ", t.get_method())
		else:
			_fail += 1
			for m in e.slice(0, 12):
				print("FAIL  %s: %s" % [t.get_method(), m])
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _open(size := Vector2i(1280, 720), frames := 10) -> Control:
	var sv := SubViewport.new()
	sv.size = size
	root.add_child(sv)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(size)
	sv.add_child(holder)
	var t: Control = load("res://src/ui/timeline.gd").new()
	holder.add_child(t)
	_ui.full(t)
	for i in frames:
		await process_frame
	return t


func _close(t: Control) -> void:
	t.get_viewport().queue_free()
	await process_frame


func _face(card: Control) -> StyleBoxFlat:
	return card.get_theme_stylebox("panel") as StyleBoxFlat


func _marked(t: Control) -> Array:
	var out: Array = []
	for id: String in t._cards:
		var s := _face(t._cards[id])
		if s.border_width_left == 4 and s.border_color == _ui.RED:
			out.append(id)
	return out


func t_selected_card() -> Array:
	var e: Array = []
	var eps: Array = _data.episodes
	_save.d["done"] = {eps[0]["id"]: true, eps[1]["id"]: true}
	var t := await _open()
	if _marked(t) != [eps[2]["id"]]:
		e.append("opens on the next lesson, marked: %s" % str(_marked(t)))
	for i in [0, 1, 9, 2]:  # done, done, locked, open
		var before: Vector2 = (t._cards[eps[i]["id"]] as Control).size
		t._select(eps[i])
		await process_frame
		if _marked(t) != [eps[i]["id"]]:
			e.append("after selecting %s, marked: %s" % [eps[i]["id"], str(_marked(t))])
		if (t._cards[eps[i]["id"]] as Control).size != before:
			e.append("the red edge changes the card's size")
	await _close(t)
	return e


func t_seal_and_locked() -> Array:
	var e: Array = []
	var t := await _open()
	var seals := t.find_children("NewSeal", "Control", true, false)
	if seals.size() != 1:
		e.append("%d seals on a fresh save" % seals.size())
	else:
		var pic: Control = (seals[0] as Control).get_parent()
		if not pic.get_global_rect().encloses((seals[0] as Control).get_global_rect()):
			e.append("seal %s outside its picture %s" % [(seals[0] as Control).get_global_rect(), pic.get_global_rect()])
	for i in _data.episodes.size():
		var s := _face(t._cards[_data.episodes[i]["id"]])
		if (s.shadow_size == 0) != (i > 0):
			e.append("card %d: shadow %d" % [i, s.shadow_size])
	await _close(t)
	return e


## Toolbar on one line, cards uncut, coin plate in the title row, play buttons above the fold, title of two lines at most.
func t_layout() -> Array:
	var e: Array = []
	_save.set_v("merit", 12345)
	for scale in [100, 115, 130]:
		_save.set_v("text_scale", scale)
		for lang in ["vi", "en"]:
			_loc.lang = lang
			for size: Vector2i in SIZES:
				var tag := "%s %d%% %d" % [lang, scale, size.x]
				var t := await _open(size)
				var screen := Rect2(Vector2.ZERO, Vector2(size))
				var bar: Control = t._content.get_child(0)
				if scale < 130 and bar.size.y > 60.0:
					e.append("%s: the toolbar wraps (%.0f high)" % [tag, bar.size.y])
				if scale < 130 and t._top.size.y < t._content.size.y - 0.5:
					e.append("%s: cards cut, %.0f of %.0f" % [tag, t._top.size.y, t._content.size.y])
				if not screen.encloses(t._detail.get_global_rect()):
					e.append("%s: sheet %s off screen" % [tag, t._detail.get_global_rect()])
				var coin: Label = null
				for l: Label in t.find_children("*", "Label", true, false):
					if l.text == "12345":
						coin = l
				if coin == null or coin.get_line_count() != 1 or coin.get_global_rect().end.y > 90.0:
					e.append("%s: coin counter is not on the title row" % tag)
				for ep: Dictionary in _data.episodes:
					t._select(ep)
					var h: Label = t._detail.find_child("Heading", true, false)
					for i in 2:
						await process_frame
					if h.get_line_count() > 2:
						e.append("%s: title of %s takes %d lines" % [tag, ep["id"], h.get_line_count()])
				await _close(t)
	return e


## At every text size the longest word of an era name fits its plate.
func t_era_words() -> Array:
	var e: Array = []
	for scale in [100, 115, 130]:
		_save.set_v("text_scale", scale)
		for lang in ["vi", "en"]:
			_loc.lang = lang
			var t := await _open()
			var row: Control = (t._cards.values()[0] as Control).get_parent()
			for c: Control in row.get_children():
				if t._cards.values().has(c):
					continue
				var l: Label = c.get_child(0)
				var font := l.get_theme_font("font")
				for word in l.text.split(" "):
					var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
					if w > l.size.x:
						e.append("%s %d%%: '%s' is %.0f wide in %.0f" % [lang, scale, word, w, l.size.x])
			await _close(t)
	return e


## The red button follows the mode; in just play the story is one quiet button away.
func t_two_modes() -> Array:
	var e: Array = []
	var fx := root.get_node("Fx")
	var was: Variant = fx.main
	var main := FakeMain.new()
	root.add_child(main)
	fx.main = main
	var id := str(_data.episodes[0]["id"])
	var story := ["story", {"episode": id, "beats": "intro", "then": "run"}]
	for learn: bool in [true, false]:
		_save.set_v("learn", learn)
		var t := await _open()
		main.went = []
		var texts := {}
		for b: Button in t._detail.find_children("*", "Button", true, false):
			texts[b.text] = b
		texts.erase(_loc.t("v3_in_2d"))   # on the picture, where the battle has a 3D view (view3d_tests.gd)
		var play: Button = texts.get(_loc.t("btn_story_play" if learn else "jr_play"))
		var hear := t._detail.find_child("HearStory", true, false) as Button
		if texts.size() != 4 or play == null or not texts.has(_loc.t("btn_watch")):
			e.append("learn %s: buttons %s" % [learn, texts.keys()])
		if (hear == null) != learn or texts.has(_loc.t("btn_skip_story")) != learn:
			e.append("learn %s: wrong story buttons %s" % [learn, texts.keys()])
		if play != null:
			play.pressed.emit()
			var to: Array = story if learn else ["run", {"episode": id}]
			if main.went != [to]:
				e.append("learn %s: Play went to %s" % [learn, main.went])
		if hear != null:
			main.went = []
			hear.pressed.emit()
			if main.went != [story]:
				e.append("Hear the story went to %s" % [main.went])
		await _close(t)
	fx.main = was
	main.free()
	return e


## A lock instead of "locked", one line about the drafts instead of a tag per card, one sentence until "Read more".
func t_few_words() -> Array:
	var e: Array = []
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		var t := await _open()
		var words: Array = t.find_children("*", "Label", true, false).map(func(l: Label): return l.text)
		if words.has(_loc.t("locked")):
			e.append("a card says it is locked")
		if words.count(_loc.t("tl_draft")) != 1 or not (t.find_child("DraftLegend", true, false) as Control).is_visible_in_tree():
			e.append("the line about the drafts")
		var draft: int = _data.episodes.filter(func(ep: Dictionary): return str(ep.get("status", "draft")) == "draft").size()
		if words.count("AI") != draft + 1:
			e.append("%d marks for %d drafts" % [words.count("AI"), draft])
		for i: int in [0, 5]:
			var ep: Dictionary = _data.episodes[i]
			t._select(ep)
			await process_frame
			var short := t._detail.find_child("Short", true, false) as RichTextLabel
			if not short.visible or t._detail.find_child("Full", true, false) != null:
				e.append("the whole text is open at once")
			if not short.get_parsed_text().begins_with(load("res://src/core/brief_words.gd").context(ep)):
				e.append("not the context sentence")
			var more := t._detail.find_child("ReadMore", true, false) as Button
			more.pressed.emit()
			var full := t._detail.find_child("Full", true, false) as Control
			var text: String = (full.get_child(0) as RichTextLabel).get_parsed_text()
			if not full.visible or short.visible or not text.begins_with(_loc.pick(ep["blurb"])) or (full.get_child(1) as Label).text != _loc.t("draft_notice"):
				e.append("Read more does not show the whole text and the notice")
			more.pressed.emit()
			if full.visible or not short.visible:
				e.append("it does not fold again")
		await _close(t)
	return e


func t_layout_just_play() -> Array:
	_save.set_v("learn", false)
	return await t_layout()


func t_no_motion() -> Array:
	var e: Array = []
	_save.set_v("reduce_motion", true)
	var t := await _open(Vector2i(1280, 720), 2)
	t._select(_data.episodes[3])
	for c: Control in t._cards.values():
		if c.modulate.a < 1.0 or c.offset_transform_position != Vector2.ZERO or c.has_meta("fx_tw"):
			e.append("a card moves under reduced motion")
	if (t.find_child("NewSeal", true, false) as Control).modulate.a < 1.0:
		e.append("the seal is not there at once")
	await _close(t)
	return e
