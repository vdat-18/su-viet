extends Control
## Truyện tranh cho bé: pick a lesson by its picture, read a few big pages, answer one picture question.
## For grades 1-2: one short sentence a page, huge arrows, no timer, no score, no way to fail.
## Every story is open and nothing is written to the save.
## Read aloud: the device's own voice reads the sentence when it has one for the language; otherwise the
## narrator's recording of the story beat the page comes from (Vietnamese only, longer than the sentence).
## Args: back (default "explore"), episode (optional id: open that story).

const KID := preload("res://src/core/kid_story.gd")
const QuizPanel := preload("res://src/ui/quiz_panel.gd")

var args: Dictionary = {}
var _stories: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _back := "explore"
var _id := ""
var _pages: Array = []
var _at := 0            # page index; _pages.size() is the question
var _q: Dictionary = {}
var _solved := false
var _speaker: Button


func _ready() -> void:
	add_to_group("voice_listeners")
	_rng.randomize()
	_stories = KID.load_all()
	_back = str(args.get("back", "explore"))
	Sfx.music("story")
	var want := str(args.get("episode", ""))
	if _stories.has(want):
		open_story(want)
	else:
		show_picker()


func _exit_tree() -> void:
	_hush()


## Web: voice.pck arrived while this screen was open (see core/voicepack.gd).
func voice_ready() -> void:
	if is_instance_valid(_speaker):
		_refresh_speaker()


# ---- screens -------------------------------------------------------------------------------------

## Fresh paper page with a big back button and a title. Returns the content box.
func _screen(title: String, back: Callable) -> VBoxContainer:
	_hush()
	_speaker = null
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg := UI.tex_rect("bg_menu_paper")
	UI.full(bg)
	add_child(bg)
	var tint := ColorRect.new()
	tint.color = Color(UI.PAPER, 0.85)
	UI.full(tint)
	add_child(tint)
	var m := MarginContainer.new()
	UI.full(m)
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 28)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	vb.add_child(head)
	head.add_child(UI.button("< " + Loc.t("ks_back"), back, Vector2(160, 80)))
	var t := UI.label(title, 30, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	head.add_child(t)
	UI.add_keynav(self)
	return vb


func show_picker() -> void:
	_id = ""
	_pages = []
	var box := _screen(Loc.t("ks_title"), func(): Fx.goto(_back))
	box.add_child(UI.label(Loc.t("ks_pick"), 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	sc.add_child(grid)
	for ep: Dictionary in Data.episodes:
		var id := str(ep.get("id", ""))
		if not _stories.has(id):
			continue
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card := str((ep.get("art", {}) as Dictionary).get("card", ""))
		cell.add_child(_picture(card, open_story.bind(id), Vector2(0, 220)))
		cell.add_child(UI.label(Loc.pick(ep.get("title", id)), 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		grid.add_child(cell)


## A button that is a picture. PASS lets a finger drag scroll the list it sits in.
func _picture(art: String, cb: Callable, min_size: Vector2) -> Button:
	var b := UI.button("", cb, min_size)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var img := UI.tex_rect(art)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(img)
	img.offset_left = 8
	img.offset_top = 8
	img.offset_right = -8
	img.offset_bottom = -8
	b.add_child(img)
	return b


func open_story(id: String) -> void:
	_id = id
	_pages = KID.pages(_stories, Data.episode(id))
	_solved = false
	_q = {}
	show_page(0)


func show_page(i: int) -> void:
	_at = clampi(i, 0, _pages.size())
	if _at == _pages.size():
		_show_question()
		return
	var p: Dictionary = _pages[_at]
	var box := _screen(Loc.pick(Data.episode(_id).get("title", "")), show_picker)
	var pic := UI.tex_rect(str(p["art"]), TextureRect.EXPAND_IGNORE_SIZE, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(pic)
	if p["legend"]:
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", UI.box(UI.GOLD, UI.INK, 10, 3, 14))
		tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tag.add_child(UI.label(Loc.t("ks_legend"), 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false))
		box.add_child(tag)
	var row := _bottom_row(box)
	row.add_child(_arrow(-1, show_page.bind(_at - 1) if _at > 0 else show_picker))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(mid)
	mid.add_child(UI.label(Loc.pick(p["text"]), 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if Loc.bilingual:
		mid.add_child(UI.label(Loc.pick(p["text"], Loc.other()), 22, Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	var tools := HBoxContainer.new()
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation", 20)
	mid.add_child(tools)
	_speaker = UI.button("", read_page, Vector2(220, 80))
	_speaker.icon = QuizPanel.speaker_icon(32)
	tools.add_child(_speaker)
	tools.add_child(_dots())
	_refresh_speaker()
	row.add_child(_arrow(1, show_page.bind(_at + 1)))
	if bool(Save.get_v("voice", true)):
		read_page()


func _bottom_row(box: VBoxContainer) -> HBoxContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 64)  # the mute button lives bottom-left
	box.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	m.add_child(row)
	return row


## Huge arrow button; the arrow is drawn, not typed.
func _arrow(dir: int, cb: Callable) -> Button:
	var b := UI.primary(UI.button("", cb, Vector2(150, 130)))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.name = "Next" if dir > 0 else "Prev"
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(c)
	c.draw.connect(func():
		var mid := c.size * 0.5
		var pts := PackedVector2Array()
		for v: Vector2 in [Vector2(46, 0), Vector2(2, -44), Vector2(2, -18), Vector2(-44, -18),
				Vector2(-44, 18), Vector2(2, 18), Vector2(2, 44)]:
			pts.append(mid + Vector2(v.x * dir, v.y))
		c.draw_colored_polygon(pts, UI.PAPER))
	b.add_child(c)
	return b


## One dot per page and one more for the question; the filled one is where we are.
func _dots() -> Control:
	var c := Control.new()
	var n := _pages.size() + 1
	c.custom_minimum_size = Vector2(30 * n, 30)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		for i in n:
			var at := Vector2(15 + 30 * i, 15)
			c.draw_circle(at, 9.0, UI.RED if i == _at else UI.PAPER_DARK)
			c.draw_arc(at, 9.0, 0.0, TAU, 20, UI.INK, 2.0))
	return c


func _show_question() -> void:
	if _q.is_empty():
		_q = KID.question(_stories, Data.episodes, _id, _rng)
	var box := _screen(Loc.pick(Data.episode(_id).get("title", "")), show_picker)
	box.add_child(UI.label(Loc.t("ks_question"), 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 22)
	choices.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(choices)
	var say := UI.label("", 32, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	say.custom_minimum_size = Vector2(0, 50)
	box.add_child(say)
	var row := _bottom_row(box)
	row.add_child(_arrow(-1, show_page.bind(_pages.size() - 1)))
	var end := HBoxContainer.new()
	end.custom_minimum_size = Vector2(0, 130)
	end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end.alignment = BoxContainer.ALIGNMENT_CENTER
	end.add_theme_constant_override("separation", 24)
	row.add_child(end)
	var buttons: Array = []
	for i in (_q["options"] as Array).size():
		var b := _picture(_q["options"][i], _answer.bind(i, buttons, say, end), Vector2(0, 260))
		b.name = "Choice%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choices.add_child(b)
		buttons.append(b)
	if _solved:
		_celebrate(buttons, say, end)


func _answer(i: int, buttons: Array, say: Label, end: HBoxContainer) -> void:
	if _solved:
		return
	if i != int(_q["answer"]):
		var b: Button = buttons[i]
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.35)
		say.text = Loc.t("ks_again")
		return
	_solved = true
	Sfx.play("win")
	_celebrate(buttons, say, end)


func _celebrate(buttons: Array, say: Label, end: HBoxContainer) -> void:
	for i in buttons.size():
		var b: Button = buttons[i]
		b.disabled = true
		b.modulate = Color.WHITE if i == int(_q["answer"]) else Color(1, 1, 1, 0.25)
	say.text = Loc.t("ks_yes")
	end.add_child(UI.stars(3, 40.0))
	end.add_child(UI.button(Loc.t("ks_replay"), open_story.bind(_id), Vector2(220, 90)))
	end.add_child(UI.primary(UI.button(Loc.t("ks_more"), show_picker, Vector2(260, 90))))


# ---- reading aloud -------------------------------------------------------------------------------

## A device voice for the current language, or "". Needs project setting audio/general/text_to_speech.
func _tts_voice() -> String:
	if not bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)) \
			or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices := DisplayServer.tts_get_voices_for_language(Loc.lang)
	return "" if voices.is_empty() else voices[0]


func _recording() -> String:
	if Loc.lang != "vi" or _at >= _pages.size():
		return ""
	var path := str(_pages[_at]["vo"])
	return path if ResourceLoader.exists(path) else ""


func _refresh_speaker() -> void:
	var tts := _tts_voice() != ""
	_speaker.visible = tts or _recording() != ""
	_speaker.text = Loc.t("ks_listen") if tts else Loc.t("ks_teller")


func read_page() -> void:
	_hush()
	if _at >= _pages.size() or bool(Save.get_v("muted", false)):  # the system voice ignores the mute bus
		return
	var voice := _tts_voice()
	if voice != "":
		DisplayServer.tts_speak(Loc.pick(_pages[_at]["text"]), voice, 50, 1.0, 0.85)
	elif _recording() != "":
		if not bool(Save.get_v("voice", true)):
			if Fx.main:
				Fx.main.toast(QuizPanel.text("read_aloud_voice_off"))
			return
		Sfx.speak(_recording())


func _hush() -> void:
	Sfx.stop_voice()
	if _tts_voice() != "":
		DisplayServer.tts_stop()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			if _id == "":
				Fx.goto(_back)
			else:
				show_picker()
		KEY_LEFT:
			if _id == "":
				return
			show_page(_at - 1)
		KEY_RIGHT:
			if _id == "" or _at >= _pages.size():
				return
			show_page(_at + 1)
		_:
			return
	get_viewport().set_input_as_handled()
