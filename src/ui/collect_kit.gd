extends RefCounted
## Shared pieces of the four collection screens: album, codex, mastery, vo_duong (docs/ui/12-ban-linh-va-su-ky.md 2.1).
## Use:  const Kit := preload("res://src/ui/collect_kit.gd")
## Everything is static. Caches hold only textures and style boxes (shared: duplicate() before changing one).
## Nothing runs per frame; draw callbacks run on resize. Every node made here lets taps and drags through.

const Thumbs := preload("res://src/ui/thumbs.gd")
const Faces := preload("res://src/ui/card_face.gd")
const THUMB := Vector2(72, 54)
const THUMB_PX := 144
const PRINT_PX := 400     # width of the picture the stamps of one shelf are cut from (thumbs.gd holds it ready)
const PRINT_CUT := 0.7   # share of that picture's width on one stamp
const PRINT_ROWS: Array[float] = [0.25, 0.8, 0.0, 0.5, 1.0]
## Cards about one person whose portrait the stories already use: that face goes on the stamp instead of the scene.
## Only finished pictures are listed; many p_* files are flat placeholders.
const CARD_FACES := {
	"c01_son_tinh": "p_p_thuy_tinh", "c01_ong_su": "p_ong_su", "c01_minh": "p_minh",
	"c02_zhao_tuo": "p_p_trieu_da", "c02_fiction": "p_p_nam_viet_tuong",
	"c03_zhao_tuo_who": "p_p_trieu_da", "c03_fiction": "p_p_nam_viet_tien_phong",
	"c04_sisters": "p_p_trung_nhi", "c04_65": "p_p_trung_trac",
	"c05_who": "p_p_ba_trieu", "c05_lu_yin": "p_p_luc_dan",
	"c06_trieu": "p_trieu_quang_phuc", "c06_trieu_win": "p_duong_san", "c06_fiction_say": "p_say",
	"c06_ly_bi": "p_ly_nam_de", "c07_mai": "p_mai_hac_de", "c07_phung_hung": "p_phung_hung", "c07_fiction": "p_bong",
	"c08_khuc_thua_du": "p_khuc_thua_du", "c08_khuc_hao": "p_khuc_hao", "c08_fiction": "p_mit",
	"c10_duong_dinh_nghe": "p_duong_dinh_nghe", "c10_937": "p_kieu_cong_tien",
	"c938_duong_dinh_nghe": "p_duong_dinh_nghe", "c938_kieu_cong_tien": "p_kieu_cong_tien",
	"c938_ngo_quyen": "p_ngo_quyen", "c938_hoang_thao": "p_hoang_thao", "c938_ha_fiction": "p_ha",
	"c12_dinh_bo_linh": "p_dinh_bo_linh", "c12_fiction": "p_lau",
	"c13_throne": "p_le_hoan", "c13_hau_nhan_bao": "p_hau_nhan_bao", "c13_fiction": "p_tep",
	"c14_ly_cong_uan": "p_ly_cong_uan", "c14_fiction_ti": "p_be_ti",
}
const PIPS_MAX := 14  # above this a shelf says "have/total" instead of drawing coins
const PLANK_GAP := 16
const LOCKED_H := 44.0
const SPINE_W := 10.0
const ROLLER_H := 16.0
const SLIP_MIN := 110.0  # a wrapping label in a row must not collapse to one letter per line
const FILLS := {"true": UI.GREEN, "legend": UI.GOLD, "fiction": UI.INDIGO}
const INKS := {"true": UI.GREEN, "legend": UI.GOLD_TEXT, "fiction": UI.INDIGO}
const WASHES := {"true": UI.WASH_JADE, "legend": UI.GOLD_LIGHT, "fiction": UI.WASH_INDIGO}

## One silhouette per truth label, in a 24 x 24 box.
const KIND_SHAPES := {
	"true": "<circle cx='12' cy='12' r='8.5'/>",
	"legend": "<path d='M12 2.5L21.5 12L12 21.5L2.5 12Z'/>",
	"fiction": "<path d='M12 3.5L21.5 20H2.5Z'/>",
}
## Line drawings, 24 x 24, stroke 2; {c} is the colour.
const WEAPONS := {
	"cung": "<path d='M8 2.5C17.5 5.5 17.5 18.5 8 21.5'/><path d='M8 2.5L4 12L8 21.5' stroke-width='1.4'/><path d='M4 12H21M17.5 8.5L21 12L17.5 15.5'/>",
	"giao": "<path d='M3 21L14.5 9.5'/><path d='M14.5 9.5C13.5 6 16.5 3.5 21.5 2.5C20.5 7.5 18 10.5 14.5 9.5Z' fill='{c}' fill-opacity='0.3'/><path d='M10.5 9.5L14.5 13.5'/>",
	"cheo": "<path d='M20 4L11.5 12.5M18 2.5L21.5 6'/><ellipse cx='7.6' cy='16.4' rx='3.4' ry='5.8' transform='rotate(45 7.6 16.4)' fill='{c}' fill-opacity='0.3'/><path d='M11.5 12.5L7 17'/>",
}

const MEDAL := Vector2(72, 84)

static var _boxes := {}  # key -> StyleBox
static var _round := PackedVector2Array()  # unit outline of a thumb (0..1 on both axes)


# ---- truth labels --------------------------------------------------------------------------------

## Solid colour of a truth label ("true", "legend", "fiction"). Any other kind is neutral, never a truth claim.
static func kind_fill(kind: String) -> Color:
	return FILLS.get(kind, UI.PAPER_SHADE)


## Text colour on PAPER / PAPER_LIGHT only. On a wash or a block use INK.
static func kind_ink(kind: String) -> Color:
	return INKS.get(kind, UI.INK_SOFT)


static func kind_wash(kind: String) -> Color:
	return WASHES.get(kind, UI.PAPER_DARK)


## The mark of a truth label: circle (true), diamond (legend), triangle (fiction); dull when `on` is false.
## Also fits Button.icon: a thin paper rim keeps it readable on the indigo face of a selected button.
## Null for an unknown kind.
static func kind_tex(kind: String, size := 18, on := true) -> Texture2D:
	if not KIND_SHAPES.has(kind):
		return null
	var shape: String = KIND_SHAPES[kind]
	var w := 2.0 * 24.0 / maxf(size, 1.0)  # two units wide at any size
	var svg := ""
	if on:
		svg += "<g fill='none' stroke='%s' stroke-width='%.2f' stroke-linejoin='round'>%s</g>" % [_hex(UI.PAPER_LIGHT), w * 1.9, shape]
	svg += "<g fill='%s' stroke='%s' stroke-width='%.2f' stroke-linejoin='round'>%s</g>" % [
		_hex(kind_fill(kind) if on else UI.PAPER_SHADE), _hex(UI.INK if on else UI.INK_SOFT), w, shape]
	return UI.SKIN._bake("ck_kind|%s|%d|%d" % [kind, size, int(on)], size, size, svg, true, "-1 -1 26 26")


## Mark + word. `on` false: not found yet. `on_wash`: the word is INK, for stamps and washes. Meta "label" is the word.
static func kind_slip(kind: String, on := true, on_wash := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S2)
	var tex := kind_tex(kind, UI.fs(18), on)
	if tex:
		row.add_child(_picture(tex))
	var col := UI.INK_SOFT
	if on:
		col = UI.INK if on_wash else kind_ink(kind)
	var l := _strong(Loc.t("kind_" + kind) if KIND_SHAPES.has(kind) else "", UI.T_CAPTION, col)
	var font := l.get_theme_font("font")
	var natural := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	l.custom_minimum_size.x = minf(ceilf(natural) + 2.0, SLIP_MIN)
	row.add_child(l)
	row.set_meta("label", l)
	return row


# ---- stamps --------------------------------------------------------------------------------------

## A postage stamp in the wash of its truth label: the sides are bitten every 12 units. For normal, hover and pressed.
static func stamp_box(kind: String) -> StyleBox:
	var key := "stamp|" + (kind if WASHES.has(kind) else "")
	if _boxes.has(key):
		return _boxes[key]
	var wash := kind_wash(kind)
	var svg := "<path d='%s' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>" % [_bitten(), _hex(wash), _hex(UI.INK)]
	var tex: Texture2D = UI.SKIN._bake("ck_" + key, 48, 48, svg, true)
	if tex == null:
		_boxes[key] = UI.box(wash, UI.INK, 4, 2, 10)
		return _boxes[key]
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.set_texture_margin_all(12)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.set_content_margin_all(10)
	_boxes[key] = s
	return s


## The partner of stamp_box: an uncut block, for a card not found yet.
static func blank_box() -> StyleBoxFlat:
	if not _boxes.has("blank"):
		_boxes["blank"] = UI.box(UI.PAPER, UI.INK_SOFT, 8, 2, 10)
	return _boxes["blank"]


## The picture on a found stamp: a detail of the episode print, another one for every card of the shelf.
## `face`: a portrait instead (meta "face"). Empty plate until show_print().
static func stamp_print(index: int, face := "") -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("at", Vector2(fposmod(0.5 + index * 0.382, 1.0), PRINT_ROWS[index % PRINT_ROWS.size()]))
	if face != "":
		c.set_meta("face", face)
	if not _boxes.has("print"):
		_boxes["print"] = UI.box(UI.PAPER_SHADE, UI.INK, 4, 2, 0)
		var edge: StyleBoxFlat = _boxes["print"].duplicate()
		edge.draw_center = false
		_boxes["print_edge"] = edge
	c.draw.connect(_paint_print.bind(c))
	return c


## The print the stamps of one shelf share; null when there is no such picture. Not cached: the stamps hold it.
static func print_tex(art: String) -> Texture2D:
	if ArtPack.away(art):
		return ArtPack.stand_in(art, PRINT_PX)
	var img := Thumbs.image(art, PRINT_PX)
	return ImageTexture.create_from_image(Thumbs.shrink(img, PRINT_PX)) if img else null


static func show_print(c: Control, tex: Texture2D) -> void:
	c.set_meta("tex", tex)
	c.queue_redraw()


static func _paint_print(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_style_box(_boxes["print"], r)
	var tex: Texture2D = c.get_meta("tex") if c.has_meta("tex") else null
	if tex != null and r.size.x > 4.0 and r.size.y > 4.0:
		var aspect := r.size.x / r.size.y
		var ts := tex.get_size()
		var cut := Rect2(0.0, ts.y * 0.05, ts.x, ts.x / aspect) if c.has_meta("face") else print_cut(ts, aspect, c.get_meta("at"))
		c.draw_texture_rect_region(tex, r.grow(-1.5), cut)
	c.draw_style_box(_boxes["print_edge"], r)


## The detail at `at` (0..1 on both axes), inside the picture and clear of its printed border.
static func print_cut(ts: Vector2, aspect: float, at: Vector2) -> Rect2:
	var room := Rect2(Vector2.ZERO, ts).grow(-ts.x * 0.035)
	var cut := Vector2(ts.x * PRINT_CUT, ts.x * PRINT_CUT / aspect)
	cut *= minf(1.0, minf(room.size.x / cut.x, room.size.y / cut.y))
	return Rect2(room.position + (room.size - cut) * at, cut)


## Outline of the 2..46 square, clockwise, with an inward half circle (r 3) at 12, 24 and 36 on each side:
## whole corners, and the 24-unit middle repeats without a seam.
static func _bitten() -> String:
	var d := "M2 2"
	for at: int in [12, 24, 36]:
		d += "H%dA3 3 0 0 0 %d 2" % [at - 3, at + 3]
	d += "H46"
	for at: int in [12, 24, 36]:
		d += "V%dA3 3 0 0 0 46 %d" % [at - 3, at + 3]
	d += "V46"
	for at: int in [36, 24, 12]:
		d += "H%dA3 3 0 0 0 %d 46" % [at + 3, at - 3]
	d += "H2"
	for at: int in [36, 24, 12]:
		d += "V%dA3 3 0 0 0 2 %d" % [at + 3, at - 3]
	return d + "Z"


# ---- shelves -------------------------------------------------------------------------------------

## Head of one shelf: [picture] title, then coins (up to PIPS_MAX) or "have/total".
## `art` is an art name for Fx.tex_thumb; "" or low effects: no picture. `load_now` false keeps the frame empty until
## load_thumb(head), so a screen can load one picture per frame.
static func shelf_head(text: String, have: int, total: int, art := "", load_now := true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size.y = THUMB.y
	row.add_theme_constant_override("separation", UI.S3)
	if art != "" and not Save.get_v("low_fx", false):
		var th := _thumb(art)
		row.add_child(th)
		row.set_meta("thumb", th)
		if load_now:
			load_thumb(row)
	var l := _strong(text, UI.T_H3, UI.INK)
	row.add_child(l)
	if total > PIPS_MAX:
		var n := UI.label("%d/%d" % [have, total], UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT, false)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
	elif total > 0:
		var p := UI.pips(have, total)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(p)
	return row


## Fills the picture frame of a shelf_head. Safe to call twice, and on a head without a picture.
static func load_thumb(head: Control) -> void:
	if not head.has_meta("thumb"):
		return
	var th: Control = head.get_meta("thumb")
	if th.has_meta("tex"):
		return
	var tex: Texture2D = Thumbs.texture(str(th.get_meta("art")), THUMB_PX)
	if tex:
		th.set_meta("tex", tex)
		th.queue_redraw()


## Rounded picture with an ink edge. The corners are cut by the polygon itself: clip_children would cost a screen copy.
static func _thumb(art: String) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = THUMB
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.set_meta("art", art)
	if not _boxes.has("thumb"):
		var back := UI.box(UI.PAPER_SHADE, UI.INK, 8, 2, 0)
		_boxes["thumb"] = back
		var edge: StyleBoxFlat = back.duplicate()
		edge.draw_center = false
		_boxes["thumb_edge"] = edge
	c.draw.connect(_paint_thumb.bind(c))
	return c


static func _paint_thumb(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_style_box(_boxes["thumb"], r)
	var tex: Texture2D = c.get_meta("tex") if c.has_meta("tex") else null  # get_meta with a null default logs an error
	if tex == null or r.size.x < 4.0 or r.size.y < 4.0:
		return
	if _round.is_empty():
		_round = _round_unit()
	# cover: the longer side of the picture is cropped evenly
	var ts := tex.get_size()
	var k := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var part := r.size / (ts * k)
	var from := (Vector2.ONE - part) * 0.5
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for u in _round:
		pts.append(u * r.size)
		uvs.append(from + u * part)
	c.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
	c.draw_style_box(_boxes["thumb_edge"], r)


static func _round_unit() -> PackedVector2Array:
	var out := PackedVector2Array()
	var rad := 7.0
	var mid: Array[Vector2] = [Vector2(THUMB.x - 1.0 - rad, 1.0 + rad), THUMB - Vector2.ONE * (1.0 + rad), Vector2(1.0 + rad, THUMB.y - 1.0 - rad), Vector2.ONE * (1.0 + rad)]
	for i in 4:
		for j in 5:
			out.append((mid[i] + Vector2.from_angle(-PI * 0.5 + (i + j / 4.0) * PI * 0.5) * rad) / THUMB)
	return out


## Puts a board under every row of a flow container (and sets its row gap). No boards in low effects, high contrast or
## easy-read. The last board hangs 11 units below the flow: leave that much room.
static func plank(flow: FlowContainer) -> void:
	flow.add_theme_constant_override("v_separation", PLANK_GAP)
	if flow.has_meta("plank") or Save.get_v("low_fx", false) or _plain():
		return
	flow.set_meta("plank", true)
	if not _boxes.has("plank"):
		var s := UI.box(UI.PAPER_SHADE, UI.INK, 2, 2, 0)
		s.shadow_color = Color(UI.INK, 0.25)
		s.shadow_size = 1
		s.shadow_offset = Vector2(1, 2)
		_boxes["plank"] = s
	flow.sort_children.connect(flow.queue_redraw)  # new rows without a new size must repaint too
	flow.draw.connect(_paint_planks.bind(flow))


static func _paint_planks(flow: FlowContainer) -> void:
	var board: StyleBox = _boxes["plank"]
	for bottom in plank_rows(flow):
		flow.draw_style_box(board, Rect2(0.0, bottom + 3.0, flow.size.x, 6.0))


## Bottom edge of each row of visible children.
static func plank_rows(flow: Container) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for n in flow.get_children():
		var c := n as Control
		if c == null or not c.visible or c.top_level:
			continue
		var bottom := c.position.y + c.size.y
		if out.is_empty() or c.position.y >= out[-1]:
			out.append(bottom)
		else:
			out[-1] = maxf(out[-1], bottom)
	return out


## One quiet line for a run of cards not found yet.
static func locked_row(n: int) -> PanelContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S2)
	var tex := UI.icon_tex("lock", 24, UI.INK_SOFT)
	if tex:
		row.add_child(_picture(tex))
	var l := UI.label(counted("ck_locked_n", n), UI.T_CAPTION, UI.INK_SOFT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var w := UI.well(row)
	w.custom_minimum_size.y = LOCKED_H
	w.mouse_filter = Control.MOUSE_FILTER_PASS
	return w


## Text of a ck_ string with a number in it, in the singular when n is 1.
static func counted(key: String, n: int) -> String:
	return Loc.t(key + "_1" if n == 1 else key) % n


# ---- cards and scrolls ---------------------------------------------------------------------------

## Colour spine inside the left edge of a UI.card. Call once per card.
static func spine(card: PanelContainer, kind: String) -> void:
	if card.has_meta("spine"):
		return
	card.set_meta("spine", kind)
	var box := card.get_theme_stylebox("panel").duplicate() as StyleBox
	box.content_margin_left = maxf(box.content_margin_left, 0.0) + SPINE_W
	card.add_theme_stylebox_override("panel", box)
	var key := "spine|" + (kind if FILLS.has(kind) else "")
	if not _boxes.has(key):
		var s := UI.box(kind_fill(kind), UI.INK, 0, 0, 0)
		s.border_width_right = 2
		s.corner_radius_top_left = 10
		s.corner_radius_bottom_left = 10
		_boxes[key] = s
	card.draw.connect(_paint_spine.bind(card, key))


static func _paint_spine(card: Control, key: String) -> void:
	card.draw_style_box(_boxes[key], Rect2(2.0, 2.0, SPINE_W, card.size.y - 4.0))


## Wooden rod with a gold knob at each end: the top or bottom of an open scroll. Knobs stick out 8 units on both sides.
## Hidden, so taking no room, in high-contrast and easy-read modes.
static func roller() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _plain():
		c.visible = false
		return c
	c.custom_minimum_size.y = ROLLER_H
	if not _boxes.has("rod"):
		_boxes["rod"] = UI.box(UI.PAPER_SHADE, UI.INK, 3, 2, 0)
	c.draw.connect(_paint_roller.bind(c))
	return c


static func _paint_roller(c: Control) -> void:
	c.draw_style_box(_boxes["rod"], Rect2(-4.0, 3.0, c.size.x + 8.0, 10.0))
	for x: float in [0.0, c.size.x]:
		c.draw_circle(Vector2(x, 8.0), 8.0, UI.INK, true, -1.0, true)
		c.draw_circle(Vector2(x, 8.0), 6.0, UI.GOLD, true, -1.0, true)


# ---- weapons -------------------------------------------------------------------------------------

## Line drawing of a weapon: "cung" bow, "giao" spear, "cheo" oar. Null for another id.
static func weapon_tex(id: String, size := 40, color := UI.INK) -> Texture2D:
	if not WEAPONS.has(id):
		return null
	var c := _hex(color)
	var svg := "<g fill='none' stroke='%s' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>%s</g>" % [c, str(WEAPONS[id]).replace("{c}", c)]
	return UI.SKIN._bake("ck_weapon|%s|%d|%s" % [id, size, c], size, size, svg, true, "0 0 24 24")


## Weapon picture on a button, in the colour of its label in every state (ink on paper, paper on the selected indigo).
static func weapon_icon(b: Button, id: String, size := 28) -> Button:
	b.icon = weapon_tex(id, size, Color.WHITE)
	if b.icon:
		UI.PARTS._track_icon(b)
	return b


## A flat ink plate with printed rays: the ground of a big weapon or shop picture.
static func plate(ink: Color, size_min: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size_min
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_style_box(Faces._solid(ink), r)
		Faces._draw_rays(c, PackedColorArray([ink]))
		c.draw_style_box(Faces._outline(UI.INK, 2), r))
	return c


## A weapon cut in flat colours into the square `r`, from inside a `draw` callback. For plates; weapon_tex is the line drawing.
static func draw_weapon(c: Control, id: String, r: Rect2, fill: Color, line := UI.INK) -> void:
	match id:
		"cung":
			var limb := PackedVector2Array()
			for i in 25:
				var a := lerpf(-1.18, 1.18, i / 24.0)
				limb.append(Vector2(0.10 + 0.46 * cos(a), 0.5 + 0.54 * sin(a)))
			var ends: Array = [limb[0], Vector2(0.13, 0.5), limb[-1]]
			_stroke(c, r, 40.0, ends, 0.05, 0.016, UI.PAPER_LIGHT, line)
			_stroke(c, r, 40.0, limb, 0.13, 0.08, UI.GOLD, line)
			_cut(c, r, 40.0, [Vector2(0.12, 0.475), Vector2(0.92, 0.475), Vector2(0.92, 0.525), Vector2(0.12, 0.525)], fill, line)
			_cut(c, r, 40.0, [Vector2(0.88, 0.40), Vector2(1.10, 0.50), Vector2(0.88, 0.60)], fill, line)
			_cut(c, r, 40.0, [Vector2(0.06, 0.41), Vector2(0.24, 0.41), Vector2(0.30, 0.475), Vector2(0.12, 0.475)], UI.RED, line)
			_cut(c, r, 40.0, [Vector2(0.06, 0.59), Vector2(0.24, 0.59), Vector2(0.30, 0.525), Vector2(0.12, 0.525)], UI.RED, line)
		"giao":
			_cut(c, r, 40.0, [Vector2(0.46, 0.30), Vector2(0.54, 0.30), Vector2(0.54, 1.08), Vector2(0.46, 1.08)], UI.GOLD, line)
			_cut(c, r, 40.0, [Vector2(0.50, -0.10), Vector2(0.62, 0.14), Vector2(0.55, 0.32), Vector2(0.45, 0.32), Vector2(0.38, 0.14)], fill, line)
			_cut(c, r, 40.0, [Vector2(0.40, 0.32), Vector2(0.60, 0.32), Vector2(0.60, 0.39), Vector2(0.40, 0.39)], UI.RED, line)
		"cheo":
			_cut(c, r, -40.0, [Vector2(0.46, -0.06), Vector2(0.54, -0.06), Vector2(0.54, 0.62), Vector2(0.46, 0.62)], UI.GOLD, line)
			_cut(c, r, -40.0, [Vector2(0.38, -0.10), Vector2(0.62, -0.10), Vector2(0.62, -0.02), Vector2(0.38, -0.02)], UI.GOLD, line)
			_cut(c, r, -40.0, [Vector2(0.44, 0.56), Vector2(0.56, 0.56), Vector2(0.64, 0.72), Vector2(0.63, 1.02), Vector2(0.56, 1.08),
				Vector2(0.44, 1.08), Vector2(0.37, 1.02), Vector2(0.36, 0.72)], fill, line)


static func _turned(r: Rect2, degrees: float, unit: Variant) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p: Vector2 in unit:
		pts.append(r.get_center() + (p - Vector2(0.5, 0.5)).rotated(deg_to_rad(degrees)) * r.size.x)
	return pts


## One convex piece in the unit square, turned about its middle.
static func _cut(c: Control, r: Rect2, degrees: float, unit: Array, fill: Color, line: Color) -> void:
	var pts := _turned(r, degrees, unit)
	c.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	c.draw_polyline(pts, line, 2.0, true)


## A bent rod: `wide` and `thin` are the widths of its keyline and its body, as shares of the square.
static func _stroke(c: Control, r: Rect2, degrees: float, unit: Variant, wide: float, thin: float, fill: Color, line: Color) -> void:
	var pts := _turned(r, degrees, unit)
	c.draw_polyline(pts, line, maxf(wide * r.size.x, 3.0), true)
	c.draw_polyline(pts, fill, maxf(thin * r.size.x, 1.5), true)


# ---- medals --------------------------------------------------------------------------------------

## A knowledge badge: gold medal on a red ribbon when earned, else an uncut wooden blank. `kind`: an icon of UI.icon_tex.
static func medal(kind: String, on: bool) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = MEDAL
	c.set_meta("earned", on)
	var face := _picture(_medal_tex(on))
	face.size = MEDAL
	c.add_child(face)
	var mark := _picture(UI.icon_tex(kind, 32, UI.INK if on else UI.INK_SOFT))
	mark.position = Vector2(20, 20)
	mark.size = Vector2(32, 32)
	c.add_child(mark)
	return c


static func _medal_tex(on: bool) -> Texture2D:
	var line := _hex(UI.INK if on else UI.INK_SOFT)
	var svg := ""
	if on:
		svg += "<path d='M20 54L11 81L22 77L29 83L36 62L43 83L50 77L61 81L52 54Z' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>" % [_hex(UI.RED), line]
	var rim := ""
	for i in 96:
		var a := TAU * i / 96.0
		var p := Vector2(36, 36) + Vector2.from_angle(a) * (32.0 + 2.0 * cos(a * 16.0))
		rim += "%s%.2f %.2f" % ["M" if i == 0 else "L", p.x, p.y]
	svg += "<path d='%sZ' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>" % [rim, _hex(UI.GOLD if on else UI.PAPER_SHADE), line]
	svg += "<circle cx='36' cy='36' r='24' fill='%s' stroke='%s' stroke-width='2'/>" % [_hex(UI.GOLD_LIGHT if on else UI.PAPER), line]
	return UI.SKIN._bake("ck_medal|%d" % int(on), int(MEDAL.x), int(MEDAL.y), svg, true, "0 0 72 84")


# ---- helpers -------------------------------------------------------------------------------------

static func _plain() -> bool:
	return UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


static func _picture(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## SemiBold label that wraps and takes the free width of its row.
static func _strong(text: String, size: int, color: Color) -> Label:
	var l := UI.label(text, size, color)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
