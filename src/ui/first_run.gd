extends Control
## One-time first screen, "the three-seal ticket" (docs/ui/03-lan-dau.md): language (one or both), way to play
## (docs/ui/17-hai-che-do.md), device, one question at a time over the title painting. Every confirmed answer stamps a
## seal; Skip leaves at once. On step 2 a tap on a picture card is the answer: "Just play" goes straight to the battle.
## Shown once (Save "seen" has "first_run"). args.step (1-3) opens at that step.

const ACCESS := preload("res://src/core/access.gd")
const SAFE := preload("res://src/core/safe_area.gd")
const Learn := preload("res://src/core/learn.gd")
const STEPS := 3
const SLOT := 56.0
const SHEET_H := 640.0
const EDGE := 40.0
const TITLE := 104  # the size of the name on the title screen
const PICTURE := 124
const INNER := Vector2(10, 10)  # keeps everything off the red rule of the sheet
const GREETING := 58
const NOTE := 20
const NOTE_ART := 18  # under a painting: one line in most cases
const GO_ICON := 30.0
# one short line under the big words, so a newcomer knows what the answer does
const NOTES := {
	"fr_touch": {"vi": "Có nút bấm trên màn hình", "en": "Play with on-screen buttons"},
	"fr_keys": {"vi": "Chơi trên máy tính", "en": "Play on a computer"},
}
const ART := {"learn_play": "s4_tide", "learn_study": "ep01_hongbang_b1"}  # the paintings on the two cards of step 2
const ART_W := 440
const LATER := {"vi": "Sau này đổi được trong Cài đặt.", "en": "You can change this later in Settings."}

var args: Dictionary = {}
var _style_easy := false
var _touch := false
var _mode := -1  # way to play: -1 = not answered (nothing is preselected), 0 = just play, 1 = play and learn
var _both := -1  # -1 = not picked: one language on touch screens, both elsewhere
var _step := 1
var _gone := false
var _root: Control
var _sheet: PanelContainer
var _stamps: HBoxContainer
var _body: VBoxContainer
var _back: Button
var _go_btn: Button
var _go_icon: Texture2D
var _later: Label
var _pairs := {}  # question (see _pick) -> [button for true, button for false], only those on screen


func _ready() -> void:
	_style_easy = bool(Save.get_v("assist", false)) and bool(Save.get_v("auto_attack", false))
	_touch = bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available()
	_step = clampi(int(args.get("step", 1)), 1, STEPS)
	resized.connect(_place)
	_build()


## The parts that stay for all three steps. Runs again only when the language changes.
func _build() -> void:
	var first := _root == null
	var held := ""  # the language card just pressed keeps the focus
	if not first:
		var fo := get_viewport().gui_get_focus_owner()
		if fo and _body.is_ancestor_of(fo):
			held = str(fo.name)
		_root.queue_free()
	_root = Control.new()
	UI.full(_root)
	add_child(_root)
	_add_picture()

	_sheet = UI.panel()
	_sheet.name = "Sheet"
	_root.add_child(_sheet)
	_place()
	var inner := MarginContainer.new()
	for side: String in ["left", "right"]:
		inner.add_theme_constant_override("margin_" + side, int(INNER.x))
	for side: String in ["top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, int(INNER.y))
	_sheet.add_child(inner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UI.S3)
	inner.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_stamps = HBoxContainer.new()
	_stamps.name = "Stamps"
	_stamps.add_theme_constant_override("separation", UI.S3)
	_stamps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_stamps)
	for n in range(1, STEPS + 1):
		var slot := Control.new()
		slot.name = "Slot%d" % n
		slot.custom_minimum_size = Vector2(SLOT, SLOT)
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_stamps.add_child(slot)
	var skip := UI.quiet(UI.button(Loc.t("fr_skip"), func(): _go(false), Vector2(160, 56)))
	skip.name = "Skip"
	top.add_child(skip)

	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UI.S3)
	col.add_child(_body)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	_back = UI.quiet(UI.button_icon("back", Loc.t("btn_back"), _prev, Vector2(170, 56)))
	_back.name = "Back"
	_back.size_flags_vertical = Control.SIZE_SHRINK_END
	foot.add_child(_back)
	_later = UI.label(Loc.pick(LATER), UI.T_CAPTION, UI.INK_SOFT)  # where Back stands on the other steps
	_later.name = "Later"
	_later.custom_minimum_size.x = 200
	_later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_later.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_later)
	var gap := Control.new()
	gap.name = "Gap"
	gap.custom_minimum_size.x = UI.S4
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_stretch_ratio = 0.01
	foot.add_child(gap)
	_go_btn = UI.primary(UI.button(Loc.t("btn_continue"), _next, Vector2(320, 84)))
	_go_btn.draw.connect(_draw_go_icon.bind(_go_btn))  # its own button: after a language change the old one may paint once more
	_go_btn.name = "Go"
	_go_btn.add_theme_font_size_override("font_size", UI.fs(30))
	foot.add_child(_go_btn)

	_fill_step()
	if first:
		UI.enter(_sheet, "rise")
	# before keynav looks: it would pick Skip, the first button in the tree
	var target: Control = _body.find_child(held, true, false) as Control if held != "" else null
	if target:
		target.grab_focus()
	else:
		_first_focus()
	UI.add_keynav(_root)


## The title painting in full colour, the game's name and its subtitle. Plain paper in high contrast / easy-read mode.
func _add_picture() -> void:
	var plain: bool = ACCESS.high_contrast() or ACCESS.dyslexia()
	var bg: Control
	if plain:
		var paper := ColorRect.new()
		paper.color = UI.PAPER
		bg = paper
	else:
		bg = UI.tex_rect("title")
	bg.name = "Bg"
	UI.full(bg)
	_root.add_child(bg)

	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", UI.S3)
	names.position = Vector2(60.0 + _insets().x, EDGE)
	_root.add_child(names)
	var title := UI.label(Loc.t("game_title"), TITLE, UI.RED if plain else UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	title.name = "Title"
	if not plain:
		title.add_theme_color_override("font_outline_color", UI.INK)
		title.add_theme_constant_override("outline_size", 22)
		UI.misprint(title, UI.RED)
		if title.has_theme_constant_override("shadow_offset_x"):
			# as wide as the ink outline, else the red plate would hide under it
			title.add_theme_constant_override("shadow_outline_size", 22)
	names.add_child(title)
	var sub := UI.lacquer(UI.label(Loc.t("game_subtitle"), UI.T_H2, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false))
	sub.name = "Sub"
	sub.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	names.add_child(sub)


func _insets() -> Vector4:
	return SAFE.insets(get_viewport_rect().size)


func _sheet_w() -> float:
	return clampf(get_viewport_rect().size.x * 0.5, 640.0, 760.0)


## Right-hand sheet: half the canvas, within limits.
func _place() -> void:
	if _sheet == null:
		return
	var right := EDGE + _insets().z
	_sheet.anchor_left = 1.0
	_sheet.anchor_right = 1.0
	_sheet.anchor_top = 0.5
	_sheet.anchor_bottom = 0.5
	_sheet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	_sheet.offset_right = -right
	_sheet.offset_left = -right - _sheet_w()
	_sheet.offset_top = -SHEET_H * 0.5
	_sheet.offset_bottom = SHEET_H * 0.5


## Question, choices, seals and footer of the current step.
func _fill_step() -> void:
	_pairs.clear()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	for n in range(1, STEPS + 1):
		_fill_slot(n)
	# the seal above already carries the number
	var q := UI.heading(Loc.t(["fr_q_lang", "learn_q", "fr_q_device"][_step - 1]).trim_prefix("%d. " % _step), 32)
	q.name = "Question"
	q.custom_minimum_size.y = 50
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(q)
	var band := UI.band("fret", UI.RED, 16)
	band.name = "Band"
	_body.add_child(band)
	match _step:
		1:
			var vi := str(Loc.lang) == "vi"
			_row("Choices", [
				_choice("ChoiceA", "fr_lang_vi", vi, func(): _set_lang("vi")),
				_choice("ChoiceB", "fr_lang_en", not vi, func(): _set_lang("en"))])
			var both := _show_both()
			var one := _choice("PairOne", "fr_lang_one", not both, func(): _pick(2, false))
			var two := _choice("PairBoth", "fr_lang_two", both, func(): _pick(2, true))
			_pairs[2] = [two, one]
			_row("Pair", [one, two])
		2:
			var play := _choice("ChoiceA", "learn_play", _mode == 0, func(): _choose(false))
			var study := _choice("ChoiceB", "learn_study", _mode == 1, func(): _choose(true))
			_pairs[3] = [study, play]
			_row("Choices", [play, study])
			var easy := _choice("PairEasy", "fr_easy", _style_easy, func(): _pick(0, true))
			var normal := _choice("PairNormal", "fr_normal", not _style_easy, func(): _pick(0, false))
			_pairs[0] = [easy, normal]
			_row("Pair", [easy, normal])
		3:
			var hand := _choice("ChoiceA", "fr_touch", _touch, func(): _pick(1, true), "hand")
			var keys := _choice("ChoiceB", "fr_keys", not _touch, func(): _pick(1, false), "keys")
			_pairs[1] = [hand, keys]
			_row("Choices", [hand, keys])
	_back.visible = _step > 1
	_go_btn.visible = _step != 2 or _mode >= 0  # step 2: the cards themselves are the way on until one is picked
	(_go_btn.get_parent().get_node("Gap") as Control).visible = _go_btn.visible
	_later.visible = _step == 1 or not _go_btn.visible
	_later.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _step == 1 else HORIZONTAL_ALIGNMENT_RIGHT
	# across the gap the arrow keys would miss it
	_go_btn.focus_neighbor_left = _go_btn.get_path_to(_back) if _step > 1 else NodePath()
	var last := _step == STEPS
	_go_btn.text = Loc.t("fr_start" if last else "btn_continue")
	_go_icon = UI.icon_tex("play" if last else "next", int(GO_ICON), Color.WHITE)
	_go_btn.queue_redraw()


## Continue. While the cards of step 2 wait for an answer it is the ticked button of the small pair: a second press of
## the same key changes nothing there, and no card looks chosen.
func _first_focus() -> void:
	if _go_btn.visible:
		_go_btn.grab_focus()
	else:
		(_pairs[0][0 if _style_easy else 1] as Button).grab_focus()


## Right beside the words (before "play", after "continue"); the button's own icon would stand at the far edge.
func _draw_go_icon(b: Button) -> void:
	var font := b.get_theme_font("font")
	var words := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
	var from := words * 0.5 + 10.0
	var at := b.size * 0.5 + Vector2(-from - GO_ICON if _step == STEPS else from, -GO_ICON * 0.5)
	if b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]:
		at.y += 4.0
	if _go_icon:
		b.draw_texture_rect(_go_icon, Rect2(at, Vector2(GO_ICON, GO_ICON)), false, UI.PAPER_LIGHT)


func _row(node_name: String, buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override("separation", UI.S4)
	if node_name == "Choices":
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	for i in buttons.size():
		row.add_child(buttons[i])
		if node_name == "Choices":
			UI.enter(buttons[i], "rise", 0.03 * i)


## One answer: a big card (with a picture on steps 2 and 3) or a button of the small language pair.
func _choice(node_name: String, key: String, on: bool, cb: Callable, icon := "") -> Button:
	var card := node_name.begins_with("Choice")
	var size_min := Vector2(0, 200 if card else 64)
	var b := UI.button("", cb, size_min) if icon == "" else UI.button_icon(icon, "", cb, size_min)
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if card:
		var faces: Dictionary = UI._button_boxes("default", UI.fs(UI.BASE_FONT) != UI.BASE_FONT)
		for k: String in faces:
			b.add_theme_stylebox_override(k, faces[k])
		UI.tone(b, "jade" if (node_name == "ChoiceA") != ART.has(key) else "red")  # games are red, learning is jade
		_second_line(b, key)
	if ART.has(key):
		b.set_meta("picture", painting(str(ART[key])))
		b.expand_icon = true  # as large as the card leaves room for
		b.add_theme_font_override("font", UI.title_font())
	elif icon != "":
		b.set_meta("picture", UI.icon_tex(icon, PICTURE, Color.WHITE))
	if b.has_meta("picture"):
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H2))
	elif card:
		b.add_theme_font_override("font", UI.title_font())
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H1))
	b.set_meta("key", key)
	_mark(b, on)
	return b


## A small copy of a painting with an ink edge, as printed on the card.
static func painting(art: String) -> Texture2D:
	var t: Texture2D = Fx.tex_thumb(art, ART_W)
	var img := t.get_image() if t else null
	if img == null or img.is_compressed():
		return t
	img = img.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	for edge: Rect2i in [Rect2i(0, 0, w, 5), Rect2i(0, h - 5, w, 5), Rect2i(0, 0, 5, h), Rect2i(w - 5, 0, 5, h)]:
		img.fill_rect(edge, UI.INK)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Shows one answer as chosen or not, in place.
func _mark(b: Button, on: bool) -> void:
	UI.selected(b, on)
	b.text = ("✔ " if on else "") + Loc.t(str(b.get_meta("key")))
	b.icon = b.get_meta("picture") if b.has_meta("picture") else null  # the tick is in the text, not a second one as icon
	if b.has_meta("room"):
		pad_faces(b)


## Language cards say hello above their name; the others explain themselves below.
func _second_line(b: Button, key: String) -> void:
	var hello: String = {"fr_lang_vi": "Xin chào!", "fr_lang_en": "Hello!"}.get(key, "")
	var l: Label
	if hello != "":
		l = UI.label(hello, GREETING, UI.RED_DEEP, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.add_theme_font_override("font", UI.title_font())
		var h := ceilf(UI.title_font().get_height(GREETING))
		l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = 44.0
		l.offset_bottom = 44.0 + h
		b.set_meta("room", Vector2(44.0 + h - 16.0, 24.0))
	else:
		var art := ART.has(key)
		var px := NOTE_ART if art else NOTE
		var side := 6.0 if art else 16.0
		var foot := 8.0 if art else 16.0
		l = UI.label(Loc.t(key + "_d") if art else Loc.pick(NOTES[key]), px, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		var f := l.get_theme_font("font")
		var lines := 2.0
		var note_w := (_sheet_w() - 74.0) * 0.5 - 2.0 * side - 6.0  # one of two cards on the sheet
		if art and ART.keys().all(func(k: String) -> bool:
				return f.get_string_size(Loc.t(k + "_d"), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(px)).x < note_w):
			lines = 1.0  # both notes, so the two cards stay alike; the room goes to the paintings
		var h := ceilf(f.get_height(UI.fs(px))) * lines + 8.0
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_left = side
		l.offset_right = -side
		l.offset_top = -h - foot
		l.offset_bottom = -foot
		b.set_meta("room", Vector2(3.0 if art else 12.0, h))
	l.name = "Second"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.offset_transform_enabled = true
	b.add_child(l)
	b.draw.connect(follow.bind(b, l, l.get_theme_color("font_color"), UI.GOLD_LIGHT if hello != "" else UI.PAPER_LIGHT))


## The second line sinks and turns light together with the face.
static func follow(b: Button, l: Label, ink: Color, light: Color) -> void:
	var down := b.has_meta("sel_prev") or b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
	if l.has_meta("down") and l.get_meta("down") == down:
		return
	l.set_meta("down", down)
	l.add_theme_color_override("font_color", light if down else ink)
	l.offset_transform_position = Vector2(0, 4.0 if down else 0.0)


## Room above and below for the second line and the picture. Works on copies: the kit's boxes are shared.
static func pad_faces(b: Button) -> void:
	var room: Vector2 = b.get_meta("room")
	for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		if not b.has_theme_stylebox_override(k):
			continue
		var sb := b.get_theme_stylebox(k)
		if sb.has_meta("padded"):
			continue
		sb = sb.duplicate()
		sb.set_meta("padded", true)
		sb.content_margin_top += room.x
		sb.content_margin_bottom += room.y
		b.add_theme_stylebox_override(k, sb)


## A numbered slot; answered steps carry their seal.
func _fill_slot(n: int) -> void:
	var slot := _stamps.get_node("Slot%d" % n) as Control
	for c in slot.get_children():
		slot.remove_child(c)
		c.queue_free()
	var mark: Control
	if n < _step:
		mark = _seal(n)
	else:
		var here := n == _step
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(UI.GOLD if here else UI.PAPER,
			UI.INK if here else UI.INK_SOFT, UI.R_S, 3 if here else 2, 0))
		p.add_child(UI.label(str(n), UI.T_H2, UI.INK if here else UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, false))
		mark = p
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(mark)
	slot.add_child(mark)


func _seal(n: int) -> Control:
	var s := UI.seal(str(n), int(SLOT), UI.RED)
	s.name = "Seal"
	for l: Label in s.find_children("*", "Label", true, false):
		l.add_theme_font_size_override("font_size", UI.T_H2)  # one digit has the room
	return s


func _stamp(n: int) -> void:
	var slot := _stamps.get_node("Slot%d" % n) as Control
	if not slot.has_node("Seal"):
		for c in slot.get_children():
			slot.remove_child(c)
			c.queue_free()
		var s := _seal(n)
		UI.full(s)
		slot.add_child(s)
	UI.stamp(slot.get_node("Seal") as Control)


func _next() -> void:
	if _gone:
		return
	if _step == 1:
		_both = int(_show_both())  # confirmed: the device answer must not change it later
	if _step == STEPS:
		_stamp(STEPS)
		_go(true)
		return
	_step += 1
	_fill_step()
	_stamp(_step - 1)
	_first_focus()


func _prev() -> void:
	if _gone or _step <= 1:
		return
	_step -= 1
	_fill_step()
	_first_focus()


## Esc / pad B: the step before. On step 1 nothing, so Android back still leaves the app.
func _unhandled_input(e: InputEvent) -> void:
	if _step > 1 and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_prev()


func _set_lang(l: String) -> void:
	Loc.set_language(l)
	Save.set_v("lang", l)
	_build.call_deferred()


## A card of step 2. "Just play" is in the battle at once (the device is the one detected); the other goes on to step 3.
func _choose(learn: bool) -> void:
	if _gone:
		return
	_mode = int(learn)
	if learn:
		_next()
		return
	_mark(_pairs[3][0], false)
	_mark(_pairs[3][1], true)
	_stamp(2)
	_stamp(3)
	_go(true)


## which: 0 = easy play, 1 = touch, 2 = both languages.
func _pick(which: int, v: bool) -> void:
	if which == 0:
		_style_easy = v
	elif which == 1:
		_touch = v
	else:
		_both = int(v)
	if _pairs.has(which):
		_mark(_pairs[which][0], v)
		_mark(_pairs[which][1], not v)


func _show_both() -> bool:
	return not _touch if _both < 0 else _both == 1


## chosen = apply the answers; otherwise defaults (normal play, device as detected).
func _go(chosen: bool) -> void:
	if _gone:
		return  # a double tap must not skip the prologue
	_gone = true
	if not chosen:
		_style_easy = false
		_touch = DisplayServer.is_touchscreen_available()
		_both = -1
	Loc.bilingual = _show_both()
	Save.set_v("bilingual", Loc.bilingual)
	Save.set_v("assist", _style_easy)
	Save.set_v("auto_attack", _style_easy)
	Save.set_v("touch", _touch)
	Save.mark_seen("first_run")
	if _mode >= 0:
		Learn.set_on(_mode == 1)
	Save.save()
	Learn.play_next(args)
