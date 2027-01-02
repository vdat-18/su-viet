extends Control
## The history timeline: one card per episode, in chronological order.

const THUMBS := preload("res://src/ui/thumbs.gd")
const LEARN := preload("res://src/core/learn.gd")
const WORDS := preload("res://src/core/brief_words.gd")

const Warmup := preload("res://src/core/warmup.gd")
const ViewPref := preload("res://src/core/view_pref.gd")
const Scenes := preload("res://src/view3d/scenes.gd")   # `button` in its scene file: a battle that may be tried in 3D
var args: Dictionary = {}
var _detail: PanelContainer
var _top: ScrollContainer   # toolbar and cards
var _content: VBoxContainer
var _selected := ""
var _next_id := ""         # first open lesson not finished yet: carries the "new" seal
var _cards := {}           # episode id -> card
var _faces := {}           # card style boxes, see _face
var _ring: StyleBoxFlat
var _chip: StyleBoxFlat
var _mark_box: StyleBoxFlat
var _era_box: StyleBoxFlat
var _era_line: StyleBoxFlat
var _empty := StyleBoxEmpty.new()
const CARD := Vector2(250, 232)
const HANG := 16           # room above the cards for the string
const STRING_Y := 5.0
const PEG_X := 40.0        # from either side of a card
const STAGGER := 8
const ART_PX := 400    # card pictures are small copies: a full 1024 px picture is about 2.8 MB
const ART_BUDGET_MS := 8   # pictures are decoded a few at a time so the first frame is not held up
var _art_jobs: Array = []  # [TextureRect, art name, order]; order -1 = the detail picture (first)
var _cards_made := 0
var _art_live := false     # after the first fill, new pictures (detail panel) are set at once


func _ready() -> void:
	Sfx.music("menu")
	# In classroom mode every "back to timeline" lands on the lesson's own list instead.
	# (Built in place: a nested Fx.goto during a scene swap would be ignored.)
	if Save.in_class() and not bool(args.get("free", false)):
		var cl: Control = load("res://src/ui/classroom.gd").new()
		cl.set("args", {"mode": "class"})
		add_child(cl)
		UI.full(cl)
		return
	var page := UI.page(self, Loc.t("tl_title"), "menu")
	_build_legend(page.get_parent().get_child(0))
	_build_merit(page.get_parent().get_child(0))
	# Big text makes the page taller and wider than a phone screen: the upper part scrolls and the toolbar wraps,
	# instead of the whole page shrinking (which made every button smaller than a finger). See _fit_top.
	_top = ScrollContainer.new()
	_top.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_top.follow_focus = true
	page.add_child(_top)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	_top.add_child(_content)
	_build_toolbar(_content)
	# timeline scroller: the cards hang on a string, like prints at a Tet market
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(sc)
	var hang := MarginContainer.new()
	hang.add_theme_constant_override("margin_top", HANG)
	hang.add_theme_constant_override("margin_left", 4)  # room for the focus ring
	hang.add_theme_constant_override("margin_right", 8)
	hang.add_theme_constant_override("margin_bottom", 6)  # room for the printed shadow
	sc.add_child(hang)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	hang.add_child(row)
	hang.draw.connect(_draw_string.bind(hang, row))
	row.sort_children.connect(hang.queue_redraw)
	for ep in Data.episodes:
		if Data.is_unlocked(ep) and not Save.episode_done(ep["id"]):
			_next_id = str(ep["id"])
			break
	var last_era := ""
	var focus: Control = null
	var focus_order := 0
	var order: Array[Control] = []
	for ep in Data.episodes:
		var era := Loc.pick(ep.get("era", ""))
		if era != last_era:
			last_era = era
			row.add_child(_era_plate(era))
		var card := _card(ep)
		row.add_child(card)
		order.append(card)
		if str(ep["id"]) == _next_id:
			focus = card
			focus_order = _cards_made - 1
	# The sheet stays pinned to the bottom at every text size, so the play buttons are never under the fold.
	_detail = PanelContainer.new()
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_detail)
	var first_ep: Dictionary = {}
	for ep in Data.episodes:
		if str(ep["id"]) == _next_id:
			first_ep = ep
	if first_ep.is_empty() and Data.episodes.size() > 0:
		first_ep = Data.episodes[0]
	if not first_ep.is_empty():
		_select(first_ep)
	resized.connect(_fit_top)
	_content.minimum_size_changed.connect(_fit_top)
	_detail.minimum_size_changed.connect(_fit_top)
	_fit_top()
	for i in STAGGER:  # only the cards in view rise, and only on the first build
		if focus_order + i < order.size():
			UI.enter(order[focus_order + i], "rise", i * 0.03)
	# ensure the first unfinished card is scrolled into view
	if focus:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		sc.scroll_horizontal = int(maxf(0.0, focus.position.x - 200.0))
	# pictures: the detail picture, then the cards nearest the one in view
	var from := focus_order
	_art_jobs.sort_custom(func(a: Array, b: Array) -> bool:
		var da := -1 if int(a[2]) < 0 else absi(int(a[2]) - from)
		var db := -1 if int(b[2]) < 0 else absi(int(b[2]) - from)
		return da < db)
	await _fill_art()
	_art_live = true


## Merit sits at the right end of the title row, where it always has room (on the toolbar it wrapped to a line of its own).
func _build_merit(title_row: Node) -> void:
	var merit := UI.hud_stat("coin", UI.GOLD, 24)
	(merit.get_meta("value") as Label).text = str(int(Save.get_v("merit", 0)))
	var plate := UI.lacquer(merit)
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
	plate.tooltip_text = Loc.t("hud_merit")
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(plate)


## What the small "AI" mark on the cards means, said once for the whole screen.
func _build_legend(title_row: Node) -> void:
	if not Data.episodes.any(func(ep: Dictionary) -> bool: return str(ep.get("status", "draft")) == "draft"):
		return
	var hb := HBoxContainer.new()
	hb.name = "DraftLegend"
	hb.add_theme_constant_override("separation", 8)
	hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(_draft_mark())
	var l := UI.label(Loc.t("tl_draft"), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(l)
	title_row.add_child(hb)


func _draft_mark() -> Control:
	var l := UI.label("AI", UI.T_MICRO, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	var pn := PanelContainer.new()
	if _mark_box == null:
		_mark_box = UI.box(UI.PAPER_LIGHT, UI.INK_SOFT, 5, 2, 0)
		_mark_box.content_margin_left = 6.0
		_mark_box.content_margin_right = 6.0
	pn.add_theme_stylebox_override("panel", _mark_box)
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pn.add_child(l)
	return pn


## Learning tools on the left, then shop and settings; weapon and difficulty are global choices, so they live here
## rather than in every episode's sheet. Buttons are as wide as their words: one line at 1280 up to 115% text.
func _build_toolbar(to: Control) -> void:
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 10)
	bar.add_theme_constant_override("v_separation", 10)
	to.add_child(bar)
	bar.add_child(UI.tone(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline"}), Vector2(104, 56)), "jade"))
	if LEARN.on(args):  # in just play they stay under Explore
		bar.add_child(UI.tone(UI.button(Loc.t("btn_tutor"), func(): Fx.goto("tutor", {"back": "timeline"}), Vector2(104, 56)), "jade"))
		bar.add_child(UI.tone(UI.button(Loc.t("btn_vocab"), func(): Fx.goto("vocab", {"back": "timeline"}), Vector2(104, 56)), "jade"))
	bar.add_child(UI.button(Loc.t("btn_shop"), func(): Fx.goto("shop"), Vector2(104, 56)))
	bar.add_child(UI.button(Loc.t("btn_settings"), func(): Fx.goto("settings", {"back": "timeline"}), Vector2(104, 56)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(sp)
	bar.add_child(_options())


## The upper part is as tall as its content, unless that would push the sheet off the screen: then it scrolls.
func _fit_top() -> void:
	var m := _top.get_parent().get_parent().get_parent() as Control  # the page's margin container
	var others := m.get_combined_minimum_size().y - _top.get_combined_minimum_size().y
	var h := floorf(minf(_content.get_combined_minimum_size().y, maxf(size.y - others, 120.0)))
	if not is_equal_approx(_top.custom_minimum_size.y, h):
		_top.custom_minimum_size.y = h


## One slack ink line from peg to peg.
func _draw_string(hang: Control, row: Control) -> void:
	var pts := PackedVector2Array([Vector2(0, STRING_Y)])
	for c: Control in row.get_children():
		var x := row.position.x + c.position.x
		for at in [x + PEG_X, x + c.size.x - PEG_X]:
			var from := pts[pts.size() - 1]
			for k in [0.25, 0.5, 0.75]:
				pts.append(Vector2(lerpf(from.x, at, k), STRING_Y + sin(k * PI) * minf((at - from.x) * 0.03, 5.0)))
			pts.append(Vector2(at, STRING_Y))
	pts.append(Vector2(hang.size.x, STRING_Y + 2.0))
	hang.draw_polyline(pts, UI.INK, 2.0, true)


## Two wooden pegs over the top edge of a print, drawn on the card itself (after its own face).
func _draw_pegs(c: Control) -> void:
	for x in [PEG_X, c.size.x - PEG_X]:
		var r := Rect2(x - 4.0, STRING_Y - HANG - 4.0, 8.0, 18.0)
		c.draw_rect(r, UI.INK)
		c.draw_rect(r.grow(-1.5), UI.INK_SOFT)
		c.draw_line(Vector2(x - 2.5, STRING_Y - HANG), Vector2(x + 2.5, STRING_Y - HANG), UI.GOLD, 2.0)


## Era sign between the prints. It widens for its longest word and then sets smaller type, so no word breaks in the middle.
func _era_plate(era: String) -> Control:
	var pn := PanelContainer.new()
	pn.name = "Era"
	if _era_box == null:
		_era_box = UI.box(UI.INDIGO, UI.INK, 10, 3, 14)
		_era_box.shadow_color = Color(UI.RED, 0.30)
		_era_box.shadow_size = 0 if UI.ACCESS.high_contrast() else 1
		_era_box.shadow_offset = Vector2(3, 3)
		_era_line = UI.box(Color(0, 0, 0, 0), UI.GOLD, 6, 2, 0)
		_era_line.draw_center = false
	pn.add_theme_stylebox_override("panel", _era_box)
	var lbl := UI.label(era, 22, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	lbl.add_theme_font_override("font", font)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var px := UI.fs(22)
	var w := 0.0
	while true:
		w = 0.0
		for word in era.split(" ", false):
			w = maxf(w, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		var h := font.get_multiline_string_size(era, HORIZONTAL_ALIGNMENT_CENTER, clampf(ceilf(w) + 2.0, 122.0, 172.0), px).y
		if px <= UI.T_MICRO or (w <= 170.0 and h <= 196.0):
			break
		px -= 1
	lbl.add_theme_font_size_override("font_size", px)
	lbl.custom_minimum_size = Vector2(maxf(122.0, ceilf(w) + 2.0), 0)
	pn.custom_minimum_size = Vector2(150, CARD.y)
	pn.add_child(lbl)
	pn.draw.connect(func():
		pn.draw_style_box(_era_line, Rect2(Vector2.ZERO, pn.size).grow(-7.0))
		_draw_pegs(pn))
	return pn


## Same look as UI.tex_rect, but the picture arrives from _fill_art (a small copy, a few per frame).
func _art_rect(art_name: String, order: int = -1) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if _art_live:
		r.texture = THUMBS.texture(art_name, ART_PX)
	elif order < 0:  # the sheet's picture goes first, also when a card is chosen while the others still load
		_art_jobs.push_front([r, art_name, order])
	else:
		_art_jobs.append([r, art_name, order])
	return r


func _fill_art() -> void:
	var t0 := Time.get_ticks_msec()
	while not _art_jobs.is_empty():
		var job: Array = _art_jobs.pop_front()
		if is_instance_valid(job[0]):
			(job[0] as TextureRect).texture = THUMBS.texture(str(job[1]), ART_PX)
		if Time.get_ticks_msec() - t0 >= ART_BUDGET_MS and not _art_jobs.is_empty():
			await get_tree().process_frame
			if not is_inside_tree():
				return
			t0 = Time.get_ticks_msec()


func _card(ep: Dictionary) -> Control:
	var id := str(ep["id"])
	var unlocked := Data.is_unlocked(ep)
	var done := Save.episode_done(id)
	var pn := PanelContainer.new()
	pn.custom_minimum_size = CARD
	pn.set_meta("tone", "" if unlocked else "locked")
	pn.add_theme_stylebox_override("panel", _face(pn, false))
	pn.offset_transform_enabled = true
	pn.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	pn.draw.connect(_draw_pegs.bind(pn))
	_cards[id] = pn
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pn.add_child(vb)
	var img := _art_rect(str(ep.get("art", {}).get("card", "title")), _cards_made)
	_cards_made += 1
	img.custom_minimum_size = Vector2(0, 108 if UI.ACCESS.text_scale() <= 115 else 84)
	img.draw.connect(_draw_print.bind(img, not unlocked))
	vb.add_child(img)
	var seal := seal_text(id)
	if seal != "":  # laid over the picture so the card keeps its size
		img.add_child(_seal_plate(seal))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 6)
	vb.add_child(line)
	var draft := str(ep.get("status", "draft")) == "draft"
	var year := UI.label(Loc.pick(ep.get("year", "")), 20, UI.RED if unlocked else UI.INK_SOFT)
	year.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	year.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	_clamp_lines(year, 1)
	_shrink_to(year, 1, 40.0 if draft else 0.0)
	line.add_child(year)
	if draft:
		line.add_child(_draft_mark())
	var t := UI.label(Loc.pick(ep.get("title", "")), 20, UI.INK if unlocked else UI.INK_SOFT)
	_clamp_lines(t, 2)
	_shrink_to(t, 2)
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(t)
	# the state is told on the picture: stars, the "new" seal, or the padlock of _draw_print
	if done:
		var row := UI.lacquer(UI.stars(int((Save.get_v("stars") as Dictionary).get(id, 0)), 22.0))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.add_child(row)
		row.position = Vector2(6, 6)
	elif unlocked and id == _next_id:
		_new_seal(img)
	elif unlocked:
		var tag := UI.badge(Loc.t("new"), "red")
		img.add_child(tag)
		tag.position = Vector2(6, 6)
	var b := Button.new()
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_stylebox_override("focus", _focus_ring())
	for k: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, _empty)
	b.pressed.connect(func():
		Sfx.play("click", 1.0, 1.0 if unlocked else 0.7)
		_select(ep))
	b.mouse_entered.connect(func(): _scale_card(pn, 1.0 if DisplayServer.is_touchscreen_available() else UI.HOVER_SCALE))
	b.mouse_exited.connect(_scale_card.bind(pn, 1.0))
	b.button_down.connect(_scale_card.bind(pn, UI.PRESS_SCALE))
	b.button_up.connect(_scale_card.bind(pn, 1.0))
	pn.add_child(b)
	return pn


## Card faces come from the kit's shared cache; only the red edge of a chosen locked card is made here.
func _face(pn: Control, on: bool) -> StyleBox:
	var tone := str(pn.get_meta("tone", ""))
	var key := tone + ("|on" if on else "")
	if not _faces.has(key):
		var probe := UI.card(null, "selected" if on and tone == "" else tone)
		var sb: StyleBoxFlat = probe.get_theme_stylebox("panel")
		probe.free()
		if on and tone != "":
			sb = sb.duplicate()
			sb.border_color = UI.RED
			sb.set_border_width_all(4)
		_faces[key] = sb
	return _faces[key]


## Gold and ink around the whole card (the button itself only covers the area inside the card's padding).
func _focus_ring() -> StyleBox:
	if _ring == null:
		_ring = UI.box(Color(0, 0, 0, 0), UI.GOLD, 15, 4, 0)
		_ring.draw_center = false
		_ring.expand_margin_left = 18.0
		_ring.expand_margin_right = 18.0
		_ring.expand_margin_top = 12.0
		_ring.expand_margin_bottom = 12.0
	return _ring


## Black key line round a print; before the picture arrives plain paper, on a locked one a brown veil and a padlock.
func _draw_print(img: TextureRect, locked: bool) -> void:
	var r := Rect2(Vector2.ZERO, img.size)
	if img.texture == null:
		img.draw_rect(r, UI.PAPER_SHADE)
	if locked:
		img.draw_rect(r, Color(UI.INK, 0.36))  # still a picture to look forward to
		img.draw_circle(r.size * 0.5, 28.0, UI.INK, true, -1.0, true)
		var tex := UI.icon_tex("lock", 40, UI.PAPER_LIGHT)
		if tex:
			img.draw_texture(tex, ((r.size - tex.get_size()) * 0.5).floor())
	img.draw_rect(r.grow(-1.0), UI.INK_SOFT if locked else UI.INK, false, 2.0)


## "New" on the lesson to play next: the one seal of this screen, stamped once when the screen opens.
func _new_seal(img: Control) -> void:
	var seal := UI.seal(Loc.t("new"), 56, UI.RED)
	seal.name = "NewSeal"
	img.add_child(seal)
	var px := seal.custom_minimum_size
	seal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	seal.offset_left = -px.x - 6.0
	seal.offset_right = -6.0
	seal.offset_top = 6.0
	seal.offset_bottom = 6.0 + px.y
	if UI.ACCESS.reduce_motion():
		UI.stamp(seal)
		return
	seal.modulate.a = 0.0
	seal.tree_entered.connect(func():
		seal.create_tween().tween_callback(func():
			seal.modulate.a = 1.0
			UI.stamp(seal)).set_delay(0.30), CONNECT_ONE_SHOT)


func _clamp_lines(l: Label, n: int) -> void:
	l.max_lines_visible = n
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if n == 1:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true


## Smaller type (never under T_MICRO) for card text a little too long for `n` lines; what still does not fit ends in "…".
func _shrink_to(l: Label, n: int, taken := 0.0) -> void:
	# not in the tree yet, so no theme: name the body face, which is wider in easy-read mode
	var font: Font = l.get_theme_font("font") if l.has_theme_font_override("font") else UI.ACCESS.font(UI.FONT_BODY, "body")
	var px := l.get_theme_font_size("font_size")
	while px > UI.T_MICRO and font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, CARD.x - 30.0 - taken - 8.0 * (n - 1), px).y > font.get_height(px) * (n + 0.5):
		px -= 1
	l.add_theme_font_size_override("font_size", px)


func _scale_card(pn: Control, k: float) -> void:
	if UI.ACCESS.reduce_motion() or not pn.is_inside_tree() or pn.has_meta("fx_tw"):
		return
	if pn.has_meta("press_tw"):
		(pn.get_meta("press_tw") as Tween).kill()
	pn.offset_transform_enabled = true
	var tw := pn.create_tween()
	tw.tween_property(pn, "offset_transform_scale", Vector2(k, k), UI.T_FAST).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pn.set_meta("press_tw", tw)


## "Hard · Side ✓ · 221 s" from the save key "seals" (written by results.gd); "" when there is nothing to show.
static func seal_text(ep_id: String) -> String:
	var all: Variant = Save.get_v("seals", {})
	var s: Variant = (all as Dictionary).get(ep_id) if all is Dictionary else null
	if not (s is Dictionary):
		return ""
	var parts: PackedStringArray = []
	var diff := str(s.get("best_diff", ""))
	if diff == "hard" or diff == "hero":
		parts.append(Loc.t("goal_seal_" + diff))
	if bool(s.get("side", false)):
		parts.append(Loc.t("goal_seal_side"))
	if int(s.get("best_time", 0)) > 0:
		parts.append(Loc.t("goal_seal_time") % int(s["best_time"]))
	return " · ".join(parts)


## Record chip along the foot of the picture; a long one ends in "…" instead of leaving the card.
func _seal_plate(text: String) -> Control:
	var l := UI.label(text, UI.T_MICRO, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var pn := UI.lacquer(l)
	if _chip == null:
		_chip = pn.get_theme_stylebox("panel").duplicate()
		_chip.set_corner_radius_all(6)
		_chip.set_border_width_all(1)
		_chip.set_content_margin_all(3)
	pn.add_theme_stylebox_override("panel", _chip)
	pn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 3)
	pn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return pn


func _select(ep: Dictionary) -> void:
	var first := _selected == ""
	if _cards.has(_selected):
		var old: Control = _cards[_selected]
		old.add_theme_stylebox_override("panel", _face(old, false))
	_selected = str(ep["id"])
	if _cards.has(_selected):
		var now: Control = _cards[_selected]
		now.add_theme_stylebox_override("panel", _face(now, true))
	for c in _detail.get_children():  # out of the layout at once: old and new together would stretch the sheet for a frame
		_detail.remove_child(c)
		c.queue_free()
	var unlocked := Data.is_unlocked(ep)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	var room := MarginContainer.new()  # keeps the picture and the buttons' rings off the sheet's red rule
	room.add_theme_constant_override("margin_top", 3)
	room.add_theme_constant_override("margin_bottom", 4)
	room.add_child(hb)
	_detail.add_child(room)
	var pic := _art_rect(str(ep.get("art", {}).get("card", "title")))
	pic.custom_minimum_size = Vector2(300 if UI.fs(UI.BASE_FONT) == UI.BASE_FONT else 200, 112)
	pic.draw.connect(_draw_print.bind(pic, not unlocked))
	hb.add_child(pic)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	hb.add_child(side)
	# The words scroll when they are too long (English, big text); the play buttons stay pinned below them.
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dsc.custom_minimum_size = Vector2(0, 96)
	side.add_child(dsc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	dsc.add_child(vb)
	var when := Loc.pick(ep.get("year", ""))
	var title := UI.heading(Loc.pick(ep.get("title", "")), UI.T_H2)
	title.name = "Heading"
	var strong: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	var need := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x \
		+ strong.get_string_size(when, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(20)).x
	if need + 60.0 < get_viewport_rect().size.x - 80.0 - 36.0 - pic.custom_minimum_size.x - 20.0:
		# name and year on one line: the words below get the height
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 14)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		UI.misprint(title)
		top.add_child(title)
		var pill := UI.badge(when, "indigo")
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(pill)
		vb.add_child(top)
	else:
		var year := UI.label(when, 20, UI.INDIGO)
		year.add_theme_font_override("font", strong)
		vb.add_child(year)
		vb.add_child(title)
	# one sentence; the whole text and the full draft notice open with "Read more"
	var short := UI.rich(Loc.both({"vi": WORDS.context(ep, "vi"), "en": WORDS.context(ep, "en")}), 20)
	short.name = "Short"
	vb.add_child(short)
	var more := UI.quiet(UI.button(Loc.t("tl_more"), func(): _read_more(ep, vb), Vector2(0, 56)))
	more.name = "ReadMore"
	if unlocked:
		var btns := HFlowContainer.new()
		btns.add_theme_constant_override("h_separation", 8)
		btns.add_theme_constant_override("v_separation", 10)
		side.add_child(btns)
		var learn := LEARN.on(args)
		var play := UI.primary(UI.button_icon("play", Loc.t("btn_story_play" if learn else "jr_play"), func(): LEARN.start(str(ep["id"]), args), Vector2(210, 56)))
		btns.add_child(play)
		if first:  # Enter or gamepad A starts the lesson straight away
			play.grab_focus()
		if learn:
			btns.add_child(UI.button(Loc.t("btn_skip_story"), func(): LEARN.battle(str(ep["id"]), args), Vector2(150, 56)))
		else:  # Play goes straight to battle; the story stays one quiet button away
			var to := LEARN.story_route(str(ep["id"]))
			var hear := UI.quiet(UI.button(Loc.t("learn_hear"), func(): Fx.goto(to[0], to[1]), Vector2(150, 56)))
			hear.name = "HearStory"
			btns.add_child(hear)
		btns.add_child(more)
		btns.add_child(UI.quiet(UI.button(Loc.t("btn_watch"), func(): Fx.goto("story", {"episode": ep["id"], "beats": "intro", "then": "watch"}), Vector2(150, 56))))
		if Scenes.ready(str(ep["id"])):
			var deep := _other_view(ep)   # on the picture: a fifth button in the row would push the words away
			pic.add_child(deep)
			deep.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	else:
		var why := HBoxContainer.new()
		why.add_theme_constant_override("separation", 10)
		var ic := TextureRect.new()
		ic.texture = UI.icon_tex("lock", 28, UI.INK)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		why.add_child(ic)
		var hint := UI.label(Loc.t("locked_hint"), 22, UI.INK)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.add_child(hint)
		why.add_child(more)
		if Scenes.ready(str(ep["id"])):   # a trial anyone may look at, before the battles leading up to it
			why.add_child(_try_it(ep))
		side.add_child(UI.well(why))
	if not first:
		UI.enter(hb, "fade")


## This battle once in the picture that is not the usual one (core/view_pref.gd).
func _other_view(ep: Dictionary) -> Button:
	var to := "2d" if ViewPref.on() else "3d"
	var b: Button = UI.button(Loc.t("v3_in_" + to), func(): Fx.goto("run", {"episode": ep["id"], "view": to}), Vector2(110, 56))
	b.name = "OtherView"
	if to == "3d":
		Warmup.want_3d(Fx.main)
	return b


## A look at a battle that is still locked.
func _try_it(ep: Dictionary) -> Button:
	var b: Button = UI.button(Loc.t("v3_try"), func(): Fx.goto("run", {"episode": ep["id"], "trial": true}), Vector2(150, 56))
	b.name = "TryIt"
	return b


## The sentence gives way to the whole text; a second press folds it again.
func _read_more(ep: Dictionary, vb: VBoxContainer) -> void:
	var short := vb.get_node("Short") as Control
	var full := vb.get_node_or_null("Full")
	if full == null:
		full = VBoxContainer.new()
		full.name = "Full"
		full.add_child(UI.rich(Loc.both(ep.get("blurb", "")), 18))
		if str(ep.get("status", "draft")) == "draft":
			full.add_child(UI.label(Loc.t("draft_notice"), UI.T_MICRO, UI.INK_SOFT))
		vb.add_child(full)
		full.hide()
	full.visible = not full.visible
	short.visible = not full.visible
	UI.selected(_detail.find_child("ReadMore", true, false), full.visible)


func _options() -> HBoxContainer:
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 6)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 56)
	ob.tooltip_text = Loc.t("weapon")
	var unlocks: Array = Save.get_v("unlocks", ["cung"])
	var idx := 0
	var n := 0
	for w in ["cung", "giao", "cheo"]:
		if unlocks.has(w):
			ob.add_item(Loc.t("w_" + w), n)
			ob.set_item_metadata(n, w)
			if w == Save.get_v("weapon"):
				idx = n
			n += 1
	if n > 0:  # an old or damaged save may list no weapon
		ob.select(idx)
	ob.item_selected.connect(func(i): Save.set_v("weapon", ob.get_item_metadata(i)))
	opts.add_child(ob)
	var hb2 := OptionButton.new()
	hb2.custom_minimum_size = Vector2(0, 56)
	hb2.tooltip_text = Loc.t("heat_tip")
	for h in 4:
		hb2.add_item(Loc.t("heat_%d" % h), h)
	hb2.select(clampi(int(Save.get_v("heat", 0)), 0, 3))
	hb2.item_selected.connect(func(i): Save.set_v("heat", i))
	var dl := UI.label(Loc.t("heat_label") + ":", 18, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	dl.tooltip_text = Loc.t("heat_tip")
	dl.mouse_filter = Control.MOUSE_FILTER_PASS
	opts.add_child(dl)
	opts.add_child(hb2)
	return opts
