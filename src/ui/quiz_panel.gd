extends Control
## One multiple-choice question, shown by a character. Emits answered(ok) then closed.
## Read-aloud: when assets/audio/vo/quiz/<id>.mp3 exists (made by tools/gen_quiz_vo.py) a speaker
## button reads the question and the choices; setting "read_aloud" (Settings) plays it automatically.
## Few words at a time: the answers stand in one language (the other one is their hint), and after an answer only the
## right one, the player's own and the first sentence of the explanation are left; "Read more" shows all of it.

signal answered(ok: bool)
signal closed

const SRS := preload("res://src/core/srs.gd")
const Journal := preload("res://src/core/journal.gd")
const Haptics := preload("res://src/core/haptics.gd")
const CL := preload("res://src/core/confidence_logic.gd")
const Pal := preload("res://src/core/palette.gd")
const ShortText := preload("res://src/core/short_text.gd")
const THUMBS := preload("res://src/ui/thumbs.gd")
const VO_DIR := "res://assets/audio/vo/quiz/"
const LETTERS := "ABCDEFGH"
const OWN_UI := "res://src/data/ui/read_aloud.json"
const EDGE := 8.0  # free space kept above and below the panel
const GUARD_MS := 500  # a player still tapping dash must not answer unseen
const MASH_MS := 350  # every accept press while guarded asks for this much quiet first
const SCROLL_STEP := 80
const CHIP := 40.0
const CHIP_ROOM := 52  # what the letter chip adds to the left margin of an answer
const TAIL := Vector2(14, 22)
const TAIL_Y := 28.0
const DIM := 0.72  # deeper than a page's scrim: the battle's plates and toasts must not compete with the question
const PAD_V := 7  # between the sheet's rule and what stands inside it
const MAT_PAD := 10
const WATER_FOOT := 4.0  # room under the water for its line
const STROKE := 2.4  # reads like the 2 wide smooth lines of the engine
const STAR_ROOM := 26  # what the drawn stars add to the top margin of a confidence button

var question: Dictionary = {}
var title_key := "quiz_title"
var npc := "ong_su"
var _done := false
var _buttons: Array = []
var _order: Array = []
var _fb: RichTextLabel
var _fb_card: PanelContainer  # paper card round _fb, coloured by right / wrong
var _more: Button  # "Read more" under a cut explanation
var _portrait: PanelContainer
var _mat: PanelContainer  # indigo plate behind the portrait, as tall as the sheet
var _next: Button
var _foot: MarginContainer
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
static var _speakers: Dictionary = {}  # px -> ImageTexture
static var _boxes: Dictionary = {}  # key -> StyleBox, shared by every panel (read-only)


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
	if _speakers.has(px):
		return _speakers[px]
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
	_speakers[px] = ImageTexture.create_from_image(img)
	return _speakers[px]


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
	dim.color = Color(UI.SCRIM, DIM)
	UI.full(dim)
	add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	add_child(c)
	var pn := UI.panel()
	_panel = pn
	pn.custom_minimum_size = Vector2(1232 if compact else 1060, 0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)  # the scrolled part brings its own left margin
	pn.add_child(_backing())
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_top", PAD_V)
	inset.add_theme_constant_override("margin_bottom", PAD_V)
	inset.add_child(hb)
	pn.add_child(inset)
	_portrait = _portrait_card(148.0 if compact else 212.0)
	var side_col := VBoxContainer.new()
	side_col.add_theme_constant_override("separation", UI.S3)
	side_col.add_child(_portrait)
	_mat = _make_mat(side_col)
	hb.add_child(_mat)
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
	# the scroll clips: this margin keeps room for the prompt's tail, focus rings and block edges
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 20], ["right", 10], ["top", 4], ["bottom", 8]]:
		pad.add_theme_constant_override("margin_" + str(side[0]), side[1])
	pad.add_child(vb)
	_scroll.add_child(pad)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.add_child(UI.heading(Loc.t(title_key), _fs(UI.T_H2)))
	if not compact and not bool(Save.get_v("low_fx", false)):
		head.add_child(UI.band("fret", UI.RED, 16))
	vb.add_child(head)
	# question text, with the speaker button beside it when the recording exists
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 12)
	var prompt := UI.card(qrow, "indigo")
	prompt.draw.connect(_draw_tail.bind(prompt))
	vb.add_child(prompt)
	var q := UI.rich(Loc.both(question.get("q", "")), _fs(UI.T_H3))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(q)
	if has_vo(question):
		_speaker = UI.button("", read_aloud, Vector2(64, 56))
		_speaker.icon = speaker_icon(UI.fs(_fs(26)))
		_speaker.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_speaker.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_speaker.accessibility_name = text("read_aloud_btn")
		_speaker.set_meta("tip", text("read_aloud_tip"))
		qrow.add_child(_speaker)
	var choices: Array = question.get("choices", [])
	# same order (and letters) as the recording, see choice_order()
	_order = choice_order(str(question.get("id", "")), choices.size())
	for slot in _order.size():
		var i: int = _order[slot]
		var label := Loc.pick(choices[i])
		var b := UI.button(label, func(): _pick(i), Vector2(0, 64))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var other := Loc.pick(choices[i], Loc.other())
		if Loc.bilingual and other != label:
			b.set_meta("tip", other)
		_enlarge(b)
		_widen(b, "answer", SIDE_LEFT, CHIP_ROOM)
		b.add_child(_make_chip(LETTERS[slot]))
		vb.add_child(b)
		_buttons.append([i, b])
	# stuck? one hint removes a wrong answer (no penalty, nobody is left staring at the screen)
	if _buttons.size() > 2:
		_hint = UI.button_icon("lantern", Loc.t("q_hint"), _use_hint, Vector2(0, 56))
		_enlarge(_hint)
		side_col.add_child(_hint)  # it is his help, so it stands under his picture
	if CL.enabled() and _buttons.size() > 0:
		_build_confidence(vb, prompt)
	_fb = UI.rich("", _fs(UI.T_BODY))
	_fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb_card = PanelContainer.new()
	_fb_card.visible = false
	var fb_row := HBoxContainer.new()
	fb_row.add_theme_constant_override("separation", 12)
	fb_row.add_child(_fb)
	_fb_card.add_child(fb_row)
	vb.add_child(_fb_card)
	_next = UI.primary(UI.button(Loc.t("btn_continue"), func(): closed.emit(), Vector2(240, 56)))
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.visible = false
	_enlarge(_next)
	_foot = MarginContainer.new()  # lines the button up with the answers, its focus ring clear of the sheet's rule
	_foot.add_theme_constant_override("margin_right", 10)
	_foot.add_theme_constant_override("margin_bottom", 4)
	_foot.visible = false
	_foot.add_child(_next)
	column.add_child(_foot)  # outside the scroll: always on screen
	UI.enter(pn, "rise")
	c.add_child(pn)
	_pass_drags(vb)
	if _conf_box == null:
		_enter_options()
	vb.minimum_size_changed.connect(_fit)
	_next.visibility_changed.connect(_fit)
	resized.connect(_fit)
	_fit.call_deferred()
	_guard_until = Time.get_ticks_msec() + GUARD_MS  # again: building the panel must not eat into the guard
	if _hint != null:  # down from the last answer still finds it
		(_buttons[-1][1] as Button).focus_neighbor_bottom = (_buttons[-1][1] as Button).get_path_to(_hint)
		_hint.focus_neighbor_right = _hint.get_path_to(_buttons[0][1])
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


## Portrait in an ink keyline with an indigo plate a hair out of register.
func _portrait_card(side: float) -> PanelContainer:
	var hc: bool = UI.ACCESS.high_contrast()
	var key := "portrait|%s" % hc
	if not _boxes.has(key):
		var s := UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_M, 2, 6)
		if not hc:
			s.shadow_color = Color(UI.INDIGO, 0.30)
			s.shadow_size = 1
			s.shadow_offset = Vector2(3, 3)
		_boxes[key] = s
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _boxes[key])
	card.custom_minimum_size = Vector2(side, side)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pic := UI.tex_rect("p_" + npc)
	var small: Texture2D = THUMBS.texture("p_" + npc, 256 if side < 200.0 else 448)  # the 640 original breaks up when it is drawn this small
	if small != null:
		pic.texture = small
	card.add_child(pic)
	return card


## The sheet lets 3% through; over a battle that is enough for a bright toast to ghost under the question.
func _backing() -> Control:
	var c := Control.new()
	c.name = "Backing"
	c.show_behind_parent = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): c.draw_rect(Rect2(Vector2(-12, -5), c.size + Vector2(24, 10)), UI.PAPER_LIGHT))
	return c


## Indigo plate the whole height of the sheet: portrait, hint, and a printed drum sun over water where room is left.
func _make_mat(column: VBoxContainer) -> PanelContainer:
	if not _boxes.has("mat"):
		var s := UI.box(UI.INDIGO, UI.INK, UI.R_M, 2, MAT_PAD)
		s.set_content_margin_all(MAT_PAD)
		_boxes["mat"] = s
	var mat := PanelContainer.new()
	mat.name = "Mat"
	mat.add_theme_stylebox_override("panel", _boxes["mat"])
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.add_child(column)
	if not (UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()):
		mat.draw.connect(_draw_mat.bind(mat, column))
		column.sort_children.connect(mat.queue_redraw)
	return mat


func _draw_mat(mat: Control, column: Control) -> void:
	var top := 0.0
	for c: Control in column.get_children():
		if c.visible:
			top = maxf(top, column.position.y + c.position.y + c.size.y)
	var free := mat.size.y - top - 5.0  # clear of the plate's round corners
	var across := mat.size.x - 12.0
	var step := across / maxf(roundf(across / 36.0), 1.0)
	var rows := maxi(mini(3, floori((free - 14.0) / 16.0)), 0)
	if rows > 0:
		var water := _water(roundi(mat.size.x), rows)
		if water != null:
			mat.draw_texture_rect(water, Rect2(Vector2(0, mat.size.y - 5.0 + WATER_FOOT - water.get_height()), water.get_size()), false)
	var sky := free - 16.0 * rows - step * 0.5
	var sun := minf(sky - 28.0, mat.size.x * 0.5)
	if sun >= 44.0:
		var art := _sun(roundi(sun / 16.0) * 16)
		if art != null:
			var at := Vector2(mat.size.x * 0.5, top + sky * 0.5)
			var px := art.get_size() * sun / (roundi(sun / 16.0) * 16)
			mat.draw_texture_rect(art, Rect2(at - px * 0.5, px), false)


## The motifs of the plate are baked: drawn live they were some 90 smooth shapes, made anew in every pass of the
## layout, which held up each quiz and each answer for a tenth of a second in a browser.
## Sóng nước: scales of water, the near row over the far one. Its lowest row stands WATER_FOOT above the foot.
static func _water(w: int, rows: int) -> Texture2D:
	var across := w - 12.0
	var n := maxi(roundi(across / 36.0), 1)
	var step := across / n
	var h := ceili(step * 0.5 + 16.0 * (rows - 1) + WATER_FOOT * 2.0)
	var body := ""
	for r in rows:
		var base := h - WATER_FOOT - 16.0 * (rows - 1 - r)
		var shift := step * 0.5 if r % 2 == 1 else 0.0
		for i in n + (1 if shift > 0.0 else 0):
			var mid := Vector2(6.0 + step * (i + 0.5) - shift, base)
			for ring: float in [0.5, 0.29]:
				var pts := PackedVector2Array()
				for k in 13:
					var p := mid + Vector2.from_angle(PI + PI * k / 12.0) * step * ring
					pts.append(Vector2(clampf(p.x, 6.0, w - 6.0), p.y))
				body += _svg_path(pts, UI.INDIGO if ring == 0.5 else Color.TRANSPARENT, Color(UI.WASH_INDIGO, 0.5))
	return UI.SKIN._bake("quiz_water|%d|%d" % [w, rows], w, h, body, true)


## Printed drum sun `side` units across, in a thin gold ring.
static func _sun(side: int) -> Texture2D:
	var full := side + 20
	var mid := Vector2(full, full) * 0.5
	var body := "<circle cx='%f' cy='%f' r='%f' fill='none' stroke='#%s' stroke-opacity='0.6' stroke-width='%f'/>" % [mid.x, mid.y, side * 0.5 + 7.0, UI.GOLD.to_html(false), STROKE]
	for part: Array in CardFace.unit_parts("drum"):
		var pts := PackedVector2Array()
		for p: Vector2 in part[0]:
			pts.append(mid + (p - Vector2(0.5, 0.5)) * side)
		pts.append(pts[0])
		body += _svg_path(pts, UI.GOLD, UI.INK) if part[1] == CardFace.FILL else _svg_path(pts, UI.INDIGO, Color.TRANSPARENT)
	return UI.SKIN._bake("quiz_sun|%d" % side, full, full, body, true)


static func _svg_path(pts: PackedVector2Array, fill: Color, line: Color) -> String:
	var d := ""
	for p in pts:
		d += "%s%.2f %.2f" % ["M" if d == "" else "L", p.x, p.y]
	var s := "<path d='%s' fill='%s'" % [d, "none" if fill.a == 0.0 else "#" + fill.to_html(false)]
	if line.a > 0.0:
		s += " stroke='#%s' stroke-opacity='%.2f' stroke-width='%.2f'" % [line.to_html(false), line.a, STROKE]
	return s + "/>"


## Speech tail of the prompt card, pointing at the portrait.
func _draw_tail(card: PanelContainer) -> void:
	var sb := card.get_theme_stylebox("panel") as StyleBoxFlat
	var y := minf(TAIL_Y, (card.size.y - TAIL.y) * 0.5)  # a one-line question is a low card
	var tip := Vector2(-TAIL.x, y + TAIL.y * 0.5)
	var top := Vector2(2, y)
	var low := Vector2(2, y + TAIL.y)
	card.draw_colored_polygon(PackedVector2Array([top, tip, low]), sb.bg_color)
	card.draw_polyline(PackedVector2Array([top - Vector2(1, 0), tip, low - Vector2(1, 0)]), UI.INK, 2.0, true)


## Button faces with more room on one side; one set per kind, shared by all buttons of that kind.
func _widen(b: Button, kind: String, side: Side, by: int) -> void:
	var big := UI.fs(UI.BASE_FONT) != UI.BASE_FONT
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var key := "%s|%s|%s|%s" % [kind, state, big, UI.ACCESS.high_contrast()]
		if not _boxes.has(key):
			var from: StyleBox = UI._button_boxes("default", big)[state]
			var s: StyleBox = from.duplicate()
			s.set_content_margin(side, from.get_margin(side) + by)
			_boxes[key] = s
		b.add_theme_stylebox_override(state, _boxes[key])


## Round letter at the left of an answer. Meta "off": the hint has struck this answer out; "role": ok / bad once marked.
func _make_chip(letter: String) -> Control:
	var chip := Control.new()
	chip.name = "Chip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	chip.offset_left = 12.0
	chip.offset_right = 12.0 + CHIP
	chip.offset_top = -CHIP * 0.5
	chip.offset_bottom = CHIP * 0.5
	chip.set_meta("letter", letter)
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	var px := mini(UI.fs(_fs(22)), 28)
	chip.draw.connect(func():
		var off := bool(chip.get_meta("off", false))
		var mid := chip.size * 0.5
		chip.draw_circle(mid, CHIP * 0.5, UI.INK_SOFT if off else UI.INK, true, -1.0, true)
		var face: Color = UI.PAPER if off else UI.GOLD_LIGHT
		var ink: Color = UI.INK_SOFT if off else UI.INK
		if chip.has_meta("role"):
			var role := str(chip.get_meta("role"))
			face = Pal.pick(role, UI.GREEN if role == "ok" else UI.RED)
			ink = UI.PAPER_LIGHT if Pal.contrast_ratio(UI.PAPER_LIGHT, face) >= Pal.contrast_ratio(UI.INK, face) else UI.INK
		chip.draw_circle(mid, CHIP * 0.5 - 2.0, face, true, -1.0, true)
		var base := mid.y + (font.get_ascent(px) - font.get_descent(px)) * 0.5
		chip.draw_string(font, Vector2(0, base), letter, HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, px, ink))
	return chip


func _enter_options() -> void:
	for n in _buttons.size():
		UI.enter(_buttons[n][1], "rise", n * 0.03)


## The right letter jumps once, so the eye lands on the answer; the portrait nods when it was found.
func _celebrate(right: Button, ok: bool) -> void:
	if UI.ACCESS.reduce_motion() or not is_inside_tree():
		return
	UI.enter(_fb_card, "rise")
	var chip := right.get_node("Chip") as Control
	_from(chip, "offset_transform_scale", Vector2(1.4, 1.4), Vector2.ONE)
	if ok:
		_from(_portrait, "offset_transform_rotation", deg_to_rad(-3.0), 0.0)


func _from(node: Control, prop: String, start: Variant, rest: Variant) -> void:
	node.offset_transform_enabled = true
	node.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	node.set(prop, start)
	node.create_tween().tween_property(node, prop, rest, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shared box for the marked answers ("mark") and the feedback card ("card"). role: ok / bad.
static func _role_box(use: String, role: String) -> StyleBoxFlat:
	var key := "%s|%s|%s|%d" % [use, role, Pal.mode(), UI.fs(UI.BASE_FONT)]
	if not _boxes.has(key):
		var edge: Color = Pal.pick(role, UI.GREEN if role == "ok" else UI.RED)
		var s: StyleBoxFlat
		if use == "card":
			s = UI.box(UI.PAPER_LIGHT, edge, UI.R_M, 3, 14)
		else:
			s = UI.box(Pal.pale(role, Color("bfe0a8") if role == "ok" else Color("f0b4a8")), edge, 14, 4, 16)
			s.content_margin_left = 16.0 + CHIP_ROOM
			# as tall as the block face, so the rows do not jump when they are marked
			s.content_margin_top = 9.6 if UI.fs(UI.BASE_FONT) == UI.BASE_FONT else 6.0
			s.content_margin_bottom = s.content_margin_top
		_boxes[key] = s
	return _boxes[key]


## A finger dragged over a button or a text must still scroll the panel.
func _pass_drags(n: Node) -> void:
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for child in n.get_children():
		_pass_drags(child)


## The scrolled part is as tall as its content, but never so tall that the panel leaves the screen.
func _fit() -> void:
	var room: float = size.y - EDGE * 2.0 - PAD_V * 2.0 - _panel.get_theme_stylebox("panel").get_minimum_size().y
	if _next.visible:
		room -= _foot.get_combined_minimum_size().y + 10.0
	_scroll.custom_minimum_size.y = minf((_scroll.get_child(0) as Control).get_combined_minimum_size().y, maxf(room, 0.0))


func _process(_delta: float) -> void:
	if _guard_until > 0 and Time.get_ticks_msec() >= _guard_until and not _held():
		_guard_until = 0
		_focus_default()
	if _scroll_wait > 0:
		_scroll_wait -= 1
		if _scroll_wait == 0:
			_scroll.scroll_vertical = int(_body.position.y + _fb_card.position.y) - 4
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
			if event.is_action_pressed("ui_accept"):  # still hammering the attack or dash button
				_guard_until = maxi(_guard_until, Time.get_ticks_msec() + MASH_MS)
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
func _build_confidence(vb: VBoxContainer, prompt: Control) -> void:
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
		_widen(b, "stars", SIDE_TOP, STAR_ROOM)
		var drawn := UI.stars(n, 20)
		drawn.set_anchors_preset(Control.PRESET_TOP_WIDE)
		drawn.offset_top = 11.0
		drawn.offset_bottom = 31.0
		b.add_child(drawn)
		row.add_child(b)
		if first == null:
			first = b
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	box.add_child(row2)
	row2.add_child(UI.quiet(UI.button(text_cfw("cfw_skip"), func(): _rate(0), Vector2(160, 56))))
	row2.add_child(UI.quiet(UI.button(text_cfw("cfw_off"), func():
		CL.set_enabled(false)
		_rate(0), Vector2(200, 56))))
	for button: Button in box.find_children("*", "Button", true, false):
		_enlarge(button)
	_pass_drags(box)
	vb.add_child(box)
	vb.move_child(box, prompt.get_index() + 1)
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
	_enter_options()
	_guard_until = 0
	_focus_default()


func _use_hint() -> void:
	if _done:
		return
	var wrong: Array = _buttons.filter(func(p): return p[0] != int(question.get("answer", 0)) and not (p[1] as Button).disabled)
	if wrong.size() > 1:  # always leave at least one wrong choice so it is still a question
		var b: Button = (wrong[randi() % wrong.size()] as Array)[1]
		b.disabled = true
		var chip := b.get_node("Chip") as Control
		chip.set_meta("off", true)
		chip.queue_redraw()
	_hint.disabled = true
	if _guard_until == 0:
		_focus_default()


## Keys 1-4 answer, Enter or Space continues. A and D are movement keys in the fight (and 1-3 are commands), so the
## letters only move the focus to that answer and no key counts while the opening guard is up.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if _guard_until > 0 and not _done:
		return
	if _conf_box != null and not _done:  # pre-step: 1-3 stars, 0 skips (S is "move down")
		if k.keycode >= KEY_1 and k.keycode <= KEY_3:
			get_viewport().set_input_as_handled()
			_rate(k.keycode - KEY_1 + 1)
		elif k.keycode == KEY_0:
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
	var answers := true
	if k.keycode >= KEY_1 and k.keycode <= KEY_4:
		slot = k.keycode - KEY_1
	elif k.keycode >= KEY_A and k.keycode <= KEY_D:
		slot = k.keycode - KEY_A
		answers = false
	if slot >= 0 and slot < _order.size():
		var idx: int = _order[slot]
		for p in _buttons:
			if p[0] == idx and not (p[1] as Button).disabled:
				get_viewport().set_input_as_handled()
				if answers:
					_pick(idx)
				else:
					(p[1] as Button).grab_focus()
				return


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


## "Read more": the whole explanation, in both languages when the player reads both.
func _add_more(whole: String) -> void:
	_more = UI.quiet(UI.button(Loc.t("learn_read_more"), func():
		_fb.text = whole
		_more.visible = false
		_next.grab_focus(), Vector2(0, 56)))
	_more.name = "ReadMore"
	_more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_more.mouse_filter = Control.MOUSE_FILTER_PASS
	_enlarge(_more)
	_fb.get_parent().add_child(_more)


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
	var right: Button = null
	for pair in _buttons:
		var b: Button = pair[1]
		b.disabled = true
		if pair[0] == int(question.get("answer", 0)) or pair[0] == i:
			b.get_node("Chip").set_meta("role", "ok" if pair[0] == int(question.get("answer", 0)) else "bad")
			(b.get_node("Chip") as Control).queue_redraw()
		if pair[0] == int(question.get("answer", 0)):
			b.add_theme_stylebox_override("disabled", _role_box("mark", "ok"))
			b.add_theme_color_override("font_disabled_color", UI.INK)
			right = b
			b.text = "✔ " + b.text  # mark by symbol too, not colour alone
		elif pair[0] == i:
			b.add_theme_stylebox_override("disabled", _role_box("mark", "bad"))
			b.add_theme_color_override("font_disabled_color", UI.INK)
			b.text = "✘ " + b.text
		else:
			b.visible = false  # done with: the eye goes to the right answer and why
	var role := "ok" if ok else "bad"
	_fb_card.add_theme_stylebox_override("panel", _role_box("card", role))
	var mark := UI.mark(role, 32)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_fb.get_parent().add_child(mark)
	_fb.get_parent().move_child(mark, 0)
	_fb_card.visible = true
	var head := "[b][color=#" + Pal.pick("ok", UI.GREEN).to_html(false) + "]" + Loc.t("quiz_right") + "[/color][/b]" if ok else "[b][color=#" + Pal.pick("bad", UI.RED).to_html(false) + "]" + Loc.t("quiz_wrong") + "[/color][/b]"
	var whole := Loc.both(question.get("explain", ""))
	var short := ShortText.opening(Loc.pick(question.get("explain", "")))
	var tail := ""
	head += "  "
	if _stars > 0:  # only with the confidence setting on and a rating given
		if CL.is_surprise(ok, _stars):
			head += "[b]" + Loc.t("cfw_surprise") + "[/b] "
			tail = "\n" + Loc.t("cfw_review_later")
		elif CL.bonus(ok, _stars) > 0:
			tail = "\n[color=#" + UI.GREEN.to_html(false) + "]" + Loc.t("cfw_bonus") + "[/color]"
		CL.record(ok, _stars)
	_fb.text = head + short + tail
	if short != whole:
		_add_more(head + whole + tail)
	_foot.visible = true
	_next.visible = true
	_guard_until = 0
	if is_inside_tree():
		_next.grab_focus()
	if right != null:
		_celebrate(right, ok)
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
