extends RefCounted
## Row kit for Settings, Accessibility, Controls and Pause (docs/ui/13-cai-dat-va-tam-dung.md, section 4).
## Preload it, there is no class_name:  const SR := preload("res://src/ui/setting_row.gd")
## Rows are flat: transparent, one thin ink rule below. Put them in a VBoxContainer with separation ROW_GAP, and that
## in inset(): words, blocks and switches then share one left and one right edge, and focus rings are not cut.
## Style boxes are cached and shared between rows. Nothing here runs per frame; every tween is one-shot.

const HAPTICS := preload("res://src/core/haptics.gd")
const ROW_GAP := 14
const RULE_AT := 6.0  # from the lower edge of a row to its rule, which so lies in the middle of the gap
const INSET := 8  # room beside the rows for the hover wash and the focus ring, which a scrolling list would cut
const WASH := 6.0
const ROW_H := 64
const LABEL_W := 220.0
const SLIDER_W := 220.0
const SLIDER_W_TIGHT := 140.0  # when the caller asks for a narrower label (pause)
const CHOICE_W := 96.0
const SAMPLE_WAIT := 0.25  # after the last keyboard step
const SAVED_GAP_MS := 600
const SEAL := 72
const PLATE := Vector2(3, 3)
const PLATE_OFF := Vector2(8, 8)
const RULE_A := 0.25
const SAMPLE_FILE := "res://src/data/ui/access.json"
const PICTURE := "s4_tide"  # the victory the sample card is about
const PICTURE_MIN := 56.0  # less room than this: no picture, the fret band instead

static var _boxes := {}
static var _sample: Variant = null  # {vi, en} of acc_sample


# ---- rows ----------------------------------------------------------------------------------------

## On / off. cb(on: bool). The click sound comes from the hook in ui.gd.
static func switch(text: String, on: bool, cb: Callable, min_h := ROW_H) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.alignment = HORIZONTAL_ALIGNMENT_LEFT
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size = Vector2(SLIDER_W, maxf(min_h, UI.MIN_TOUCH))
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.set_pressed_no_signal(on)
	c.add_theme_font_size_override("font_size", UI.fs(UI.T_BODY))
	c.add_theme_color_override("font_hover_pressed_color", UI.RED_DEEP)
	_row_faces(c, true)
	c.add_theme_stylebox_override("focus", _row_ring())
	c.toggled.connect(func(v: bool):
		HAPTICS.tap()
		if cb.is_valid():
			cb.call(v))
	return c


## `rule` false: a note follows, and the rule comes after that (see noted()).
static func _row_faces(c: CheckButton, rule: bool) -> void:
	# "pressed" is also the resting face of a switch that is on, so it stays as clear as "normal"
	for k: String in ["normal", "pressed", "disabled"]:
		c.add_theme_stylebox_override(k, _row_box(false, rule))
	for k: String in ["hover", "hover_pressed"]:
		c.add_theme_stylebox_override(k, _row_box(true, rule))


static func _row_box(hover: bool, rule: bool) -> StyleBoxFlat:
	var key := "row|%s|%s|%s" % [hover, rule, UI.ACCESS.high_contrast()]
	if not _boxes.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = UI.GOLD_LIGHT if hover else Color(UI.GOLD_LIGHT, 0.0)
		s.border_color = _rule_color()
		s.border_width_bottom = 2 if rule else 0
		if hover:
			s.corner_radius_top_left = UI.R_S
			s.corner_radius_top_right = UI.R_S
		s.content_margin_left = 0
		s.content_margin_right = 0
		s.content_margin_top = UI.S1
		s.content_margin_bottom = UI.S1
		s.expand_margin_left = WASH
		s.expand_margin_right = WASH
		s.expand_margin_top = ROW_GAP - RULE_AT - 2.0  # up to the rule of the row above
		s.expand_margin_bottom = RULE_AT + 2.0 if rule else 0.0
		_boxes[key] = s
	return _boxes[key]


## The focus ring of a switch keeps clear of the words, which start right at the edge of the row: gold inside the
## INSET, with a thin ink line around it.
static func _row_ring() -> StyleBox:
	if not _boxes.has("ring"):
		var s := UI.box(Color(0, 0, 0, 0), UI.GOLD, UI.R_S + 2, 3, 4)
		s.draw_center = false
		s.shadow_color = UI.INK
		s.shadow_size = 1
		s.set_expand_margin_all(INSET - 1.0)
		s.expand_margin_top = 2.0
		s.expand_margin_bottom = 2.0
		_boxes["ring"] = s
	return _boxes["ring"]


static func _rule_color() -> Color:
	return UI.INK if UI.ACCESS.high_contrast() else Color(UI.INK, RULE_A)


## Volume from 0 to 1, stored under the save key `key`. on_change() takes no arguments and runs on every step.
## `sample`: sound played once when the player lets go (or stops stepping with the keys).
## A `label_w` under 220 drops the icon and lets the slider shrink to 140, for narrow columns.
## The percent Label is meta "value", the HSlider meta "slider".
static func slider(text: String, key: String, on_change: Callable = Callable(), sample := "", label_w := LABEL_W) -> HBoxContainer:
	var wide := label_w >= LABEL_W
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size = Vector2(0, ROW_H if wide else int(UI.MIN_TOUCH))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S2)
	var icon: TextureRect = null
	if wide:
		icon = TextureRect.new()
		icon.custom_minimum_size = Vector2(28 + UI.S2, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		label_w -= icon.custom_minimum_size.x + UI.S2
	var l := name_label(text)
	l.custom_minimum_size.x = label_w
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)

	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Save.get_v(key, 0.5))
	s.scrollable = false  # the wheel scrolls the page, it does not change the volume on the way
	s.custom_minimum_size = Vector2(SLIDER_W if wide else SLIDER_W_TIGHT, UI.MIN_TOUCH)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)

	var pct := UI.label("", UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
	pct.add_theme_font_override("font", _strong())
	var pct_w := maxf(64.0, ceilf(_text_w("100%")) + 2.0)
	pct.custom_minimum_size.x = pct_w
	l.custom_minimum_size.x -= pct_w - 64.0  # larger text: the number borrows from the words, the row keeps its width
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(pct)
	row.set_meta("value", pct)
	row.set_meta("slider", s)
	if wide:
		_rule_below(row)

	var show_value := func():
		pct.text = "%d%%" % roundi(s.value * 100.0)
		if icon:
			icon.texture = UI.icon_tex("sound_off" if s.value <= 0.0 else "sound_on", 28)
	show_value.call()

	var st := {"drag": false, "changed": false}
	var wait: Timer = null
	if sample != "":
		wait = Timer.new()
		wait.one_shot = true
		wait.wait_time = SAMPLE_WAIT
		row.add_child(wait)
		var play := func():
			wait.stop()
			if st.changed:
				st.changed = false
				Sfx.play(sample, 0.7)
		wait.timeout.connect(play)
		s.drag_started.connect(func():
			st.drag = true
			wait.stop())
		s.drag_ended.connect(func(_changed: bool):
			st.drag = false
			play.call())
	s.value_changed.connect(func(v: float):
		Save.set_v(key, v)
		show_value.call()
		if wait:
			st.changed = true
			if not st.drag and wait.is_inside_tree():
				wait.start()
		if on_change.is_valid():
			on_change.call())
	return row


## One of a few. options: [[id, label, min width (optional)]]; cb(id) runs only when the choice changes.
## The words sit left and the blocks right; when they do not fit on one line the words take a line of their own.
## With text "" the returned box holds nothing but the buttons.
static func choice(text: String, options: Array, current: Variant, cb: Callable, flow_name := "") -> HFlowContainer:
	var flow := HFlowContainer.new()
	if flow_name != "":
		flow.name = flow_name
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", UI.S3)
	flow.add_theme_constant_override("v_separation", UI.S3)
	var l: Label = null
	if text != "":
		l = name_label(text)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		flow.add_child(l)
		_rule_below(flow, RULE_AT + 3.0)  # the blocks have a side band below their edge
	var btns := {}
	for o: Array in options:
		var b := UI.button(str(o[1]), func(): pass)
		# room for the tick, so nothing moves when the choice does
		var w := _text_w(b.text) + 2.0 * UI.S4 + 24.0 + UI.S2
		b.custom_minimum_size = Vector2(ceilf(maxf(w, maxf(CHOICE_W, float(o[2]) if o.size() > 2 else 0.0))), UI.MIN_TOUCH)
		b.add_theme_constant_override("h_separation", UI.S2)
		b.set_meta("own_w", b.custom_minimum_size.x)
		btns[o[0]] = b
		flow.add_child(b)
	_one_of(btns, current, cb)
	flow.ready.connect(_side_by_side.bind(btns.values()), CONNECT_ONE_SHOT)
	if l:
		flow.resized.connect(_fit_choice.bind(flow, l, _text_w(text)))
	return flow


## Left and right walk along the options; by distance alone the arrows can jump to another row instead.
static func _side_by_side(row: Array) -> void:
	for i in range(1, row.size()):
		var a: Button = row[i - 1]
		var b: Button = row[i]
		a.focus_neighbor_right = a.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(a)


static func _fit_choice(flow: HFlowContainer, l: Label, text_w: float) -> void:
	var blocks := flow.get_children().filter(func(c: Node) -> bool: return c is Button)
	var need := 0.0
	for b: Button in blocks:
		need += float(b.get_meta("own_w")) + UI.S3
	var own := minf(LABEL_W, ceilf(text_w) + 2.0)
	var fits := own + need <= flow.size.x
	# Four blocks that need two lines stand two by two; three and a straggler look like a mistake.
	var pair := floorf((flow.size.x - UI.S3) * 0.5)
	var square: bool = blocks.size() == 4 and not fits and need - UI.S3 > flow.size.x \
		and blocks.all(func(b: Button) -> bool: return float(b.get_meta("own_w")) <= pair)
	for b: Button in blocks:
		b.custom_minimum_size.x = pair if square else float(b.get_meta("own_w"))
	# Too wide: just enough that the first block no longer fits beside the words. Less than the full width, so the
	# box can still shrink with the window.
	var first: float = (blocks[0] as Button).custom_minimum_size.x
	l.custom_minimum_size = Vector2(own if fits else maxf(own, flow.size.x - first - UI.S3 + 1.0), UI.MIN_TOUCH if fits else 0.0)


## Wires buttons as one group. Exactly one is pressed and none is disabled (as long as `current` is one of the ids).
static func _one_of(btns: Dictionary, current: Variant, cb: Callable) -> void:
	var group := ButtonGroup.new()
	var st := {"cur": current}
	for id: Variant in btns:
		var b: Button = btns[id]
		b.toggle_mode = true
		b.button_group = group
		b.set_pressed_no_signal(id == current)
		UI.selected(b, id == current)
		b.pressed.connect(func():
			b.button_pressed = true
			for k: Variant in btns:
				UI.selected(btns[k], k == id)
			if st.cur != id:
				st.cur = id
				if cb.is_valid():
					cb.call(id))


## Opens another page.
static func link(text: String, cb: Callable) -> Button:
	var b := UI.button_icon("next", text, cb, Vector2(360, 56))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## The name of a row.
static func name_label(text: String) -> Label:
	var l := UI.label(text, UI.T_BODY)
	l.add_theme_font_override("font", _strong())
	return l


## A row and the captions that explain it, close together, with one rule after the last.
static func noted(row: Control, notes: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", UI.S1 if row is CheckButton else UI.S3)
	if row is CheckButton:
		_row_faces(row, false)
	else:
		row.set_meta("no_rule", true)
	v.add_child(row)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", UI.S1)
	for n: Control in notes:
		box.add_child(n)
	v.add_child(box)
	_rule_below(v)
	return v


## Margins for a list inside a ScrollContainer. Give that container pull() as its parent and the words line up with
## the title of the sheet.
static func inset(list: Control) -> MarginContainer:
	return _margins(list, INSET, UI.S1, INSET, UI.S3)


static func pull(scroll: ScrollContainer) -> MarginContainer:
	return _margins(scroll, -INSET, 0, 0, 0)


static func _margins(child: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.add_child(child)
	return m


## A fret band that always ends on a whole key: the strip is set to a full number of tiles and stretched by a hair.
static func band() -> Control:
	var strip := UI.band("fret")
	var c := Control.new()
	c.custom_minimum_size = strip.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = strip.visible
	c.add_child(strip)
	c.resized.connect(func():
		if strip.texture and c.size.x > 0.0:
			var w := strip.texture.get_width() * maxf(1.0, roundf(c.size.x / strip.texture.get_width()))
			strip.size = Vector2(w, c.size.y)
			strip.scale.x = c.size.x / w)
	return c


## Title of the sheet with one fret band under it.
static func title(text: String) -> Control:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", UI.S1)
	v.add_child(UI.heading(text, UI.T_H2))
	v.add_child(band())
	return v


## Caption that belongs to the row above it.
static func note(text: String) -> Label:
	var l := UI.label(text, UI.T_CAPTION, UI.INK_SOFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# ---- page parts ----------------------------------------------------------------------------------

## Tabs down the left side. items: [[id, label, icon kind (optional)]]; cb(id) runs only when the tab changes.
## Buttons are named Tab_<id>. The caller sets the width (see widths()).
static func rail(items: Array, current: Variant, cb: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", UI.S3)
	var btns := {}
	for it: Array in items:
		var b := UI.button_icon(str(it[2]) if it.size() > 2 else "", str(it[1]), func(): pass)
		b.name = "Tab_%s" % it[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_constant_override("h_separation", UI.S2)
		btns[it[0]] = b
		v.add_child(b)
	_one_of(btns, current, cb)
	return v


## (rail width, proof width) for a page `size_x` wide.
static func widths(size_x: float) -> Vector2:
	var t := clampf((size_x - 1280.0) / 278.0, 0.0, 1.0)
	return Vector2(lerpf(264.0, 300.0, t), lerpf(320.0, 400.0, t)).round()


## The proof print: a small real sample of the game that follows every setting. Build it once per visit, call
## proof_refresh() after a change that is not saved yet and proof_saved() after one that is. The caller sets the width;
## extra rows go into the child named Preview. Text size and contrast need a new card (those pages rebuild anyway).
static func proof() -> PanelContainer:
	var v := VBoxContainer.new()
	v.name = "Preview"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tight: bool = UI.ACCESS.text_scale() >= 130  # largest text: only the sample itself, so the card still fits the sheet
	v.add_theme_constant_override("separation", UI.S1 if tight else UI.S2)
	var card := UI.card(v)
	card.name = "Proof"
	card.custom_minimum_size.x = widths(0.0).y
	var box: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()  # its red plate moves, so it is not shared
	if box.shadow_size > 0:
		box.shadow_color = Color(UI.RED, 0.30)
		box.shadow_offset = PLATE
	card.add_theme_stylebox_override("panel", box)
	card.set_meta("box", box)

	var parts := {}
	parts.cap = _add(v, UI.label("", UI.T_CAPTION, UI.INK_SOFT))
	(parts.cap as Label).visible = not tight
	parts.band = _add(v, band())
	parts.picture = _add(v, _picture())
	parts.title = _add(v, UI.misprint(UI.heading("", UI.T_H2)))
	parts.text = _add(v, UI.label("", UI.T_BODY))
	parts.other = _add(v, UI.label("", UI.T_CAPTION, UI.INK_SOFT))
	var marks := HFlowContainer.new()
	marks.name = "Marks"
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.add_theme_constant_override("h_separation", UI.S4)
	marks.add_theme_constant_override("v_separation", UI.S1)
	parts.marks = _add(v, marks)

	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", UI.S4)
	v.add_child(foot)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", UI.S2)
	grid.add_theme_constant_override("v_separation", 0)
	foot.add_child(grid)
	for k: String in ["music", "sfx"]:
		parts[k + "_l"] = _add(grid, UI.label("", UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
		var bar := UI.bar("gold", 12)
		bar.max_value = 1.0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts[k] = _add(grid, bar)
	foot.add_child(_saved_seal())
	card.set_meta("parts", parts)
	proof_refresh(card)
	card.resized.connect(_break_title.bind(card))
	card.set_meta("tight", tight)
	var fit := _fit_picture.bind(card)
	fit.call()
	card.resized.connect(fit)
	v.minimum_size_changed.connect(fit)
	return card


## The print on the sample card takes the height the words leave over.
static func _picture() -> Control:
	var art: TextureRect = UI.tex_rect(PICTURE)
	art.name = "ProofPicture"
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	art.visible = false
	art.draw.connect(func(): art.draw_rect(Rect2(Vector2.ONE, art.size - Vector2(2, 2)), UI.INK, false, 2.0))
	return art


## A title of two lines breaks at the colon and not before its last word, when the second half fits on a line.
static func _break_title(card: Control) -> void:
	var l: Label = (card.get_meta("parts") as Dictionary).title
	var text := Loc.t("ac_pv_title")
	var room: float = maxf(card.size.x, card.custom_minimum_size.x) - card.get_theme_stylebox("panel").get_minimum_size().x
	var wide := func(t: String) -> bool:
		return l.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > room
	var at := text.find(": ")
	if at > 0 and wide.call(text) and not wide.call(text.substr(at + 2)):
		text = text.substr(0, at + 1) + "\n" + text.substr(at + 2)
	l.text = text


static func _fit_picture(card: Control) -> void:
	var p: Dictionary = card.get_meta("parts")
	var v := card.find_child("Preview", false, false) as VBoxContainer
	var room: float = card.size.y - card.get_theme_stylebox("panel").get_minimum_size().y
	for c: Control in v.get_children():
		if c.visible and c != p.band and c != p.picture:
			room -= c.get_combined_minimum_size().y + v.get_theme_constant("separation")
	var show: bool = room >= PICTURE_MIN and (p.picture as TextureRect).texture != null
	(p.picture as Control).visible = show
	(p.band as Control).visible = not show and not UI.PARTS._plain() and not bool(card.get_meta("tight"))


## Reads the settings again; no motion.
static func proof_refresh(card: Control) -> void:
	var p: Dictionary = card.get_meta("parts")
	(p.cap as Label).text = Loc.t("ac_preview")
	_break_title(card)
	var entry := _sample_entry()
	(p.text as Label).text = Loc.pick(entry)
	var other: Label = p.other
	other.text = Loc.pick(entry, Loc.other())
	other.visible = Loc.bilingual
	for k: String in ["music", "sfx"]:
		(p[k + "_l"] as Label).text = Loc.t("set_" + k)
		(p[k] as ProgressBar).value = float(Save.get_v(k, 0.5))
	# The marks: the words stay when the shapes are switched off.
	var marks: Control = p.marks
	var look := "%s|%s" % [UI.ACCESS.marks_on(), Loc.lang]
	if marks.get_meta("look", "") != look:
		marks.set_meta("look", look)
		for c in marks.get_children():
			marks.remove_child(c)
			c.queue_free()
		for kind: String in ["ok", "bad", "warn"]:
			var h := HBoxContainer.new()
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_theme_constant_override("separation", 6)
			var m := UI.mark(kind, 28.0)
			m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(m)
			h.add_child(UI.label(Loc.t("acc_mark_" + kind), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
			marks.add_child(h)
	else:
		for h in marks.get_children():
			(h.get_child(0) as Control).queue_redraw()  # the palette may have changed


## A change was saved: the red plate slides into register and the seal comes down. Silent, at most once per 0.6 s.
## Reduced motion: the seal only fades in.
static func proof_saved(card: Control) -> void:
	proof_refresh(card)
	var now := Time.get_ticks_msec()
	if now - int(card.get_meta("saved_at", -SAVED_GAP_MS)) < SAVED_GAP_MS:
		return
	card.set_meta("saved_at", now)
	var seal := card.find_child("ProofSeal", true, false) as Control
	var inner: Control = seal.get_meta("inner")
	var box: StyleBoxFlat = card.get_meta("box")
	if card.has_meta("saved_tw"):
		(card.get_meta("saved_tw") as Tween).kill()
		card.remove_meta("saved_tw")
	box.shadow_offset = PLATE
	_seal_rest(inner)
	if not card.is_inside_tree():
		inner.modulate.a = 1.0
		return
	if UI.ACCESS.reduce_motion():
		if inner.modulate.a < 1.0:
			var fade := card.create_tween()
			card.set_meta("saved_tw", fade)
			fade.tween_property(inner, "modulate:a", 1.0, 0.12)
		return
	inner.modulate.a = 1.0
	inner.offset_transform_enabled = true
	inner.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	inner.offset_transform_scale = Vector2(1.6, 1.6)
	inner.offset_transform_rotation = deg_to_rad(-8.0)  # on top of the seal's own -4
	var tw := card.create_tween().set_parallel()
	card.set_meta("saved_tw", tw)
	if box.shadow_size > 0:
		box.shadow_offset = PLATE_OFF
		tw.tween_property(box, "shadow_offset", PLATE, UI.T_BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(inner, "offset_transform_scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(inner, "offset_transform_rotation", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(_seal_rest.bind(inner))


static func _seal_rest(inner: Control) -> void:
	inner.offset_transform_scale = Vector2.ONE
	inner.offset_transform_rotation = 0.0
	inner.offset_transform_enabled = false


## The seal, not pressed yet: a faint outline shows where it will land.
static func _saved_seal() -> Control:
	var seal := UI.seal(Loc.pick({"vi": "ĐÃ\nLƯU", "en": "SAVED"}), SEAL)
	seal.name = "ProofSeal"
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inner: Control = seal.get_meta("inner")
	inner.modulate.a = 0.0
	seal.draw.connect(func():
		var px := seal.custom_minimum_size
		seal.draw_set_transform(seal.size * 0.5, inner.rotation)
		seal.draw_rect(Rect2(px * -0.5, px).grow(-4.0), Color(UI.INK, 0.25), false, 2.0)
		var tick := UI.icon_tex("check", 28)
		if tick and inner.modulate.a == 0.0:
			seal.draw_texture(tick, tick.get_size() * -0.5, Color(1, 1, 1, 0.3)))
	return seal


# ---- helpers -------------------------------------------------------------------------------------

static func _add(parent: Control, c: Control) -> Control:
	parent.add_child(c)
	return c


static func _sample_entry() -> Dictionary:
	if _sample == null:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAMPLE_FILE))
		_sample = (d as Dictionary).get("acc_sample", {}) if d is Dictionary else {}
	return _sample


## The thin rule under a row, `dy` from its lower edge, as wide as the hover wash of a switch.
static func _rule_below(c: Control, dy := RULE_AT) -> void:
	c.draw.connect(func():
		if not c.has_meta("no_rule"):
			c.draw_rect(Rect2(-WASH, c.size.y + dy, c.size.x + 2.0 * WASH, 2), _rule_color()))


static func _strong() -> Font:
	return UI.ACCESS.font(UI.FONT_STRONG, "strong")


static func _text_w(text: String, base: Font = UI.FONT_STRONG, key := "strong") -> float:
	return UI.ACCESS.font(base, key).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(UI.T_BODY)).x
