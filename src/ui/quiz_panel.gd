extends Control
## One multiple-choice question, shown by a character. Emits answered(ok) then closed.
## Read-aloud: when assets/audio/vo/quiz/<id>.mp3 exists (made by tools/gen_quiz_vo.py) a speaker
## button reads the question and the choices; setting "read_aloud" plays it automatically.

signal answered(ok: bool)
signal closed

const SRS := preload("res://src/core/srs.gd")
const Journal := preload("res://src/core/journal.gd")
const Haptics := preload("res://src/core/haptics.gd")
const CL := preload("res://src/core/confidence_logic.gd")
const Pal := preload("res://src/core/palette.gd")
const VO_DIR := "res://assets/audio/vo/quiz/"
const LETTERS := "ABCDEFGH"
const OWN_UI := "res://src/data/ui/read_aloud.json"
const EDGE := 8.0  # free space kept above and below the panel
const GUARD_MS := 500  # a player still tapping dash must not answer unseen
const SCROLL_STEP := 80

var question: Dictionary = {}
var title_key := "quiz_title"
var npc := "ong_su"
var _done := false
var _buttons: Array = []
var _order: Array = []
var _fb: RichTextLabel
var _next: Button
var _speaker: Button
var _conf_box: Control  # the optional "how sure are you?" pre-step (setting cfw_on); null when off / done
var _stars := 0  # 1-3 chosen in the pre-step, 0 = not rated
var _big := 1.0  # font factor on phones and small windows, as in upgrade_panel
var _panel: PanelContainer
var _scroll: ScrollContainer  # everything but Continue
var _body: VBoxContainer
var _scroll_wait := 0  # frames left before scrolling to the feedback (the layout has to settle)
var _cancel_down := false
var _guard_until := 0  # 0 once Enter / Space / gamepad may press the focused button

static var _own_ui: Dictionary = {}


## Fixed per-question rotation of the choices. MUST match choice_order() in tools/gen_quiz_vo.py,
## so the letters read aloud match the letters on the buttons. The right answer is the first
## choice in ~40% of the data; rotating by a hash of the id spreads it evenly over A-D.
static func choice_order(qid: String, n: int) -> Array:
	var k := 0
	for i in qid.length():
		k += qid.unicode_at(i)
	k = k % n if n > 0 else 0
	var out: Array = []
	for i in n:
		out.append((k + i) % n)
	return out


static func vo_path(q: Dictionary) -> String:
	return VO_DIR + str(q.get("id", "")) + ".mp3"


## True when the read-aloud mp3 for this question is in the game. ResourceLoader.exists also
## finds imported mp3s in exported (web) builds, where the raw .mp3 file is not packed.
static func has_vo(q: Dictionary) -> bool:
	return str(q.get("id", "")) != "" and ResourceLoader.exists(vo_path(q))


## UI text from src/data/ui/read_aloud.json. Uses Loc first; reads the file itself in case
## Loc does not merge src/data/ui/*.json yet.
static func text(key: String) -> String:
	var s := Loc.t(key)
	if s != key:
		return s
	if _own_ui.is_empty():
		var f := FileAccess.open(OWN_UI, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_own_ui = parsed
	return Loc.pick(_own_ui.get(key, key))


## Small speaker drawn in code: emoji are missing from the web build's font.
static func speaker_icon(px: int) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var ink := UI.INK
	var c := Vector2(px * 0.3, px * 0.5)
	for y in px:
		for x in px:
			var fx := float(x) + 0.5
			var fy := float(y) + 0.5
			var on := false
			# box + cone
			if fx >= px * 0.1 and fx <= px * 0.3 and absf(fy - px * 0.5) <= px * 0.13:
				on = true
			elif fx > px * 0.3 and fx <= px * 0.52 and absf(fy - px * 0.5) <= px * 0.13 + (fx - px * 0.3) * 1.2:
				on = true
			else:
				# two sound waves (arcs right of the cone)
				var d := Vector2(fx, fy).distance_to(c)
				var ang := absf(atan2(fy - c.y, fx - c.x))
				if ang < 0.8 and (absf(d - px * 0.42) < px * 0.05 or absf(d - px * 0.6) < px * 0.05):
					on = true
			if on:
				img.set_pixel(x, y, ink)
	return ImageTexture.create_from_image(img)


func _ready() -> void:
	_guard_until = Time.get_ticks_msec() + GUARD_MS
	var old := get_viewport().gui_get_focus_owner()
	if old != null:  # a button behind the panel must not take Enter
		old.release_focus()
	# phones show the 1280x720 canvas at about half size
	var compact: bool = bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available() or get_window().size.y < 500
	if compact:
		_big = maxf(1.0, 130.0 / UI.ACCESS.text_scale())  # a large text setting already counts
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.01, 0.7)
	UI.full(dim)
	add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	add_child(c)
	var pn := UI.panel()
	_panel = pn
	pn.custom_minimum_size = Vector2(1200 if compact else 980, 0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	pn.add_child(hb)
	var pic := UI.tex_rect("p_" + npc)
	pic.custom_minimum_size = Vector2(110, 110) if compact else Vector2(190, 190)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(pic)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(column)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.scroll_deadzone = 12  # a shaky tap is still a tap
	column.add_child(_scroll)
	var vb := VBoxContainer.new()
	_body = vb
	vb.add_theme_constant_override("separation", 10)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(vb)
	vb.add_child(UI.label(Loc.t(title_key), _fs(28), UI.RED))
	# question text, with the speaker button beside it when the recording exists
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 12)
	vb.add_child(qrow)
	var q := UI.rich(Loc.both(question.get("q", "")), _fs(24))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(q)
	if has_vo(question):
		_speaker = UI.button(text("read_aloud_btn"), read_aloud, Vector2(0, 52))
		_enlarge(_speaker)
		_speaker.icon = speaker_icon(UI.fs(_fs(26)))
		_speaker.tooltip_text = text("read_aloud_tip")
		var side := VBoxContainer.new()
		side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		side.add_child(_speaker)
		# the auto-read switch sits right here (also in Settings) so a teacher finds it easily
		var auto := CheckBox.new()
		auto.text = text("read_aloud_auto")
		auto.button_pressed = bool(Save.get_v("read_aloud", false))
		auto.add_theme_font_size_override("font_size", UI.fs(_fs(18)))
		auto.add_theme_color_override("font_color", UI.INK)
		auto.custom_minimum_size = Vector2(0, 44)  # big enough to tap on a classroom tablet
		auto.toggled.connect(func(v: bool):
			Save.set_v("read_aloud", v)
			if v and not _done:
				read_aloud())
		side.add_child(auto)
		qrow.add_child(side)
	var choices: Array = question.get("choices", [])
	# same order (and letters) as the recording, see choice_order()
	_order = choice_order(str(question.get("id", "")), choices.size())
	for slot in _order.size():
		var i: int = _order[slot]
		var label := "%s.  %s" % [LETTERS[slot], Loc.both(choices[i]).replace("[i]", "").replace("[/i]", "")]
		var b := UI.button(label, func(): _pick(i), Vector2(0, 56))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_enlarge(b)
		vb.add_child(b)
		_buttons.append([i, b])
	# stuck? one hint removes a wrong answer (no penalty, nobody is left staring at the screen)
	if _buttons.size() > 2:
		_hint = UI.button(Loc.t("q_hint"), _use_hint, Vector2(160, 46))
		_hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_enlarge(_hint)
		vb.add_child(_hint)
	if CL.enabled() and _buttons.size() > 0:
		_build_confidence(vb, qrow)
	_fb = UI.rich("", _fs(21))
	_fb.visible = false
	vb.add_child(_fb)
	_next = UI.button(Loc.t("btn_continue"), func(): closed.emit(), Vector2(240, 52))
	_next.visible = false
	_enlarge(_next)
	column.add_child(_next)  # outside the scroll: always on screen
	c.add_child(pn)
	_pass_drags(vb)
	vb.minimum_size_changed.connect(_fit)
	_next.visibility_changed.connect(_fit)
	resized.connect(_fit)
	_fit.call_deferred()
	set_process(true)
	if _speaker:
		# stop reading as soon as the question closes (closed may also be emitted by run.gd's bot).
		# Only panels with a recording do this, so other narration is not cut off.
		closed.connect(Sfx.stop_voice)
	if _speaker and bool(Save.get_v("read_aloud", false)) and bool(Save.get_v("voice", true)):
		read_aloud.call_deferred()


var _hint: Button


func _fs(size: int) -> int:
	return roundi(size * _big)


func _enlarge(b: Button) -> void:
	if _big > 1.0:
		b.add_theme_font_size_override("font_size", UI.fs(_fs(UI.BASE_FONT)))


## A finger dragged over a button or a text must still scroll the panel.
func _pass_drags(n: Node) -> void:
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for child in n.get_children():
		_pass_drags(child)


## The scrolled part is as tall as its content, but never so tall that the panel leaves the screen.
func _fit() -> void:
	var room: float = size.y - EDGE * 2.0 - _panel.get_theme_stylebox("panel").get_minimum_size().y
	if _next.visible:
		room -= _next.get_combined_minimum_size().y + 10.0
	_scroll.custom_minimum_size.y = minf(_body.get_combined_minimum_size().y, maxf(room, 0.0))


func _process(_delta: float) -> void:
	if _guard_until > 0 and Time.get_ticks_msec() >= _guard_until and not _held():
		_guard_until = 0
		_focus_default()
	if _scroll_wait > 0:
		_scroll_wait -= 1
		if _scroll_wait == 0:
			_scroll.scroll_vertical = int(_fb.position.y)
	if _guard_until == 0 and _scroll_wait <= 0:
		set_process(false)


func _held() -> bool:
	return Input.is_action_pressed("ui_accept") or (InputMap.has_action("dash") and Input.is_action_pressed("dash"))


## Keyboard / gamepad focus on what comes next, unless a control of the panel already has it.
func _focus_default() -> void:
	var fo := get_viewport().gui_get_focus_owner()
	if fo != null and is_ancestor_of(fo) and fo.is_visible_in_tree() and not (fo is Button and (fo as Button).disabled):
		return
	if _done:
		_next.grab_focus()
	elif _conf_box != null:
		(_conf_box.find_children("*", "Button", true, false)[0] as Button).grab_focus()
	else:
		for p in _buttons:
			if not (p[1] as Button).disabled:
				(p[1] as Button).grab_focus()
				return


## Guard against a held dash, and up / down reads a long explanation (Continue keeps the focus).
func _input(event: InputEvent) -> void:
	if not _done:
		if _guard_until > 0 and event.is_action("ui_accept"):
			get_viewport().set_input_as_handled()
		return
	var step := 0
	if event.is_action_pressed("ui_down", true):
		step = SCROLL_STEP
	elif event.is_action_pressed("ui_up", true):
		step = -SCROLL_STEP
	if step == 0:
		return
	var was := _scroll.scroll_vertical
	_scroll.scroll_vertical = was + step
	if _scroll.scroll_vertical != was:
		_scroll_wait = 0
		get_viewport().set_input_as_handled()


## Gamepad B / Esc leaves an answered question, on release: Esc is also "pause", which must see the panel
## on the frame it goes down.
func _unhandled_input(event: InputEvent) -> void:
	if not _done:
		return
	if event.is_action_pressed("ui_cancel"):
		_cancel_down = true
	elif _cancel_down and event.is_action_released("ui_cancel"):
		_cancel_down = false
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


## Opt-in pre-step: three star buttons, answers stay hidden until one is tapped or the step is skipped.
func _build_confidence(vb: VBoxContainer, qrow: Control) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(UI.label(text_cfw("cfw_ask"), _fs(24), UI.INK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var first: Button = null
	for n in range(1, CL.MAX_STARS + 1):
		var b := UI.button(text_cfw("cfw_star%d" % n), func(): _rate(n), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		if first == null:
			first = b
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	box.add_child(row2)
	row2.add_child(UI.button(text_cfw("cfw_skip"), func(): _rate(0), Vector2(160, 56)))
	row2.add_child(UI.button(text_cfw("cfw_off"), func():
		CL.set_enabled(false)
		_rate(0), Vector2(200, 56)))
	for button: Button in box.find_children("*", "Button", true, false):
		_enlarge(button)
	_pass_drags(box)
	vb.add_child(box)
	vb.move_child(box, qrow.get_index() + 1)
	_conf_box = box
	for p in _buttons:
		(p[1] as Button).visible = false
	if _hint:
		_hint.visible = false


static func text_cfw(key: String) -> String:
	return Loc.t(key)


## End of the pre-step (0 = skipped): show the answers.
func _rate(n: int) -> void:
	if _conf_box == null:
		return
	_stars = n
	_conf_box.hide()  # takes the star's focus with it
	_conf_box.queue_free()
	_conf_box = null
	for p in _buttons:
		(p[1] as Button).visible = true
	if _hint:
		_hint.visible = true
	_guard_until = 0
	_focus_default()


func _use_hint() -> void:
	if _done:
		return
	var wrong: Array = _buttons.filter(func(p): return p[0] != int(question.get("answer", 0)) and not (p[1] as Button).disabled)
	if wrong.size() > 1:  # always leave at least one wrong choice so it is still a question
		var b: Button = (wrong[randi() % wrong.size()] as Array)[1]
		b.disabled = true
		b.modulate.a = 0.45
	_hint.disabled = true
	if _guard_until == 0:
		_focus_default()


## Keys 1-4 / A-D answer, Enter or Space continues.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if _conf_box != null and not _done:  # pre-step: 1-3 stars, S skips
		if k.keycode >= KEY_1 and k.keycode <= KEY_3:
			get_viewport().set_input_as_handled()
			_rate(k.keycode - KEY_1 + 1)
		elif k.keycode == KEY_S:
			get_viewport().set_input_as_handled()
			_rate(0)
		return
	if _done:
		var fo := get_viewport().gui_get_focus_owner()
		if fo != null and is_ancestor_of(fo):  # the focused button takes Enter / Space itself
			return
		if _next and _next.visible and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_SPACE):
			get_viewport().set_input_as_handled()
			closed.emit()
		return
	var slot := -1
	if k.keycode >= KEY_1 and k.keycode <= KEY_4:
		slot = k.keycode - KEY_1
	elif k.keycode >= KEY_A and k.keycode <= KEY_D:
		slot = k.keycode - KEY_A
	if slot >= 0 and slot < _order.size():
		var idx: int = _order[slot]
		for p in _buttons:
			if p[0] == idx and not (p[1] as Button).disabled:
				get_viewport().set_input_as_handled()
				_pick(idx)


func _exit_tree() -> void:
	# Only when leaving unanswered (e.g. the run is quit mid-question): after an answer the voice is
	# already stopped, and the review screen frees this panel at the end of the frame in which the
	# NEXT panel has started its auto-read, which an unconditional stop here would cut off.
	if _speaker and not _done:
		Sfx.stop_voice()


func read_aloud() -> void:
	if not has_vo(question):
		return
	if not bool(Save.get_v("voice", true)):
		# Sfx.speak is silent while the voice setting is off; tell the child why nothing plays
		if Fx.main and Fx.main.has_method("toast"):
			Fx.main.toast(text("read_aloud_voice_off"))
		return
	Sfx.speak(vo_path(question))


func _pick(i: int) -> void:
	if _done:
		return
	_done = true
	if _conf_box != null:  # answered without the pre-step (bot, tests): not rated
		_conf_box.queue_free()
		_conf_box = null
	if _hint:
		_hint.visible = false
	if _speaker:
		Sfx.stop_voice()  # the child has answered; let them read the explanation in peace
		_speaker.disabled = true
	var ok: bool = i == int(question.get("answer", 0))
	for pair in _buttons:
		var b: Button = pair[1]
		b.disabled = true
		if pair[0] == int(question.get("answer", 0)):
			b.add_theme_stylebox_override("disabled", UI.box(Pal.pale("ok", Color("bfe0a8")), Pal.pick("ok", UI.GREEN), 14, 4, 16))
			b.text = "✔ " + b.text  # mark by symbol too, not colour alone
		elif pair[0] == i:
			b.add_theme_stylebox_override("disabled", UI.box(Pal.pale("bad", Color("f0b4a8")), Pal.pick("bad", UI.RED), 14, 4, 16))
			b.text = "✘ " + b.text
	_fb.visible = true
	var head := "[b][color=#" + Pal.pick("ok", Color("3f6b3a")).to_html(false) + "]" + Loc.t("quiz_right") + "[/color][/b]" if ok else "[b][color=#" + Pal.pick("bad", Color("b8321f")).to_html(false) + "]" + Loc.t("quiz_wrong") + "[/color][/b]"
	_fb.text = head + "  " + Loc.both(question.get("explain", ""))
	if _stars > 0:  # only with the confidence setting on and a rating given
		if CL.is_surprise(ok, _stars):
			_fb.text = head + "  [b]" + Loc.t("cfw_surprise") + "[/b] " + Loc.both(question.get("explain", "")) + "\n" + Loc.t("cfw_review_later")
		elif CL.bonus(ok, _stars) > 0:
			_fb.text += "\n[color=#3f6b3a]" + Loc.t("cfw_bonus") + "[/color]"
		CL.record(ok, _stars)
	_next.visible = true
	_guard_until = 0
	if is_inside_tree():
		_next.grab_focus()
	_scroll_wait = 3
	set_process(true)
	Sfx.play("good" if ok else "bad")
	# every quiz (battle, review, daily) passes here, so the schedule needs no other hook
	SRS.record(str(question.get("id", "")), ok, -1, _stars)
	Journal.touch("quiz")
	if ok:
		Haptics.good()
	else:
		Haptics.bad()
	answered.emit(ok)
