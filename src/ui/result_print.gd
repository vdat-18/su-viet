extends PanelContainer
## The award print on the results screen: portrait plate, printed stars, red seal, ledger (docs/ui/11-ket-qua.md).
## Reads no save data and no run args; results.gd prepares every string:
##   {win, stars, rows: [[label, value, icon_kind]], extras: [[text, color, size]], who, who_name, wide}
## The rows stand as tiles, two abreast: picture, big number, one or two words. who_name "" = the portrait alone.
## icon_kind: a CardFace emblem ("blade", "flame", "stake", "coin"), a kit icon ("book") or "clock".
## A win prints its stars colour block first, key block second, then the seal lands, while the numbers count up. One tween, about a second;
## any press finishes it at once and still reaches the button under it. A loss shows no stars and no seal.

const ACCESS := preload("res://src/core/access.gd")
const STAR := 64.0
const STAR_PITCH := 74.0
const STAR_ROW := 84.0
const STAR_T0 := 0.12  # first colour block
const STAR_STEP := 0.20
const FILL_T := 0.08
const KEY_T := 0.14
const SEAL_T0 := 0.18
const SEAL_T := 0.22
const DIP_T := 0.10
const DIP := 3.0
const SHEET_H := 600.0  # height the results screen has for the sheet
const ART_EDGE := 0.03  # share of a portrait taken by its printed border
const TILE_ICON := 38.0
const T_NUMBER := 34
const TEXT_MIN := 18  # smallest label when a very full sheet has to give way

static var _star := PackedVector2Array()  # closed star outline, unit radius

var _stars := 0
var _win := false
var _fills: Array[Control] = []  # earned stars only
var _keys: Array[Control] = []
var _seal: Control
var _counts: Array = []  # [label, final text, prefix, number]: numbers that count up on a win
var _tween: Tween
var _burst: CPUParticles2D
var _tight := false  # fullest sheets: captions share a line, smaller gaps and seal
var _pct := 100  # text size in percent; below the player's choice only when the sheet would not fit
var _beat := 0  # sounds already played: one per star, then the seal


static func make(d: Dictionary) -> Control:
	var p := new()
	p._build(d)
	return p


## True when nothing on the sheet moves any more (or nothing ever did).
func is_done() -> bool:
	return _tween == null and _burst == null


## Jump to the final picture.
func finish() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_pose(_end())
	_drop_burst()
	set_process_input(false)


func _ready() -> void:
	set_process_input(false)
	if not _win or ACCESS.reduce_motion():
		return
	offset_transform_enabled = true
	for c: Control in _keys + [_seal]:
		c.offset_transform_enabled = true
		c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_pose(0.0)
	set_process_input(true)
	_tween = create_tween()
	_tween.tween_method(_play, 0.0, _end(), _end())
	_tween.tween_callback(_on_played)


func _input(e: InputEvent) -> void:
	# never marked as handled: the same press must still work on the button under it
	if e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventJoypadButton):
		finish()


# ---- motion: the whole sequence is a function of time

func _seal_start() -> float:
	return SEAL_T0 + STAR_STEP * _stars


func _end() -> float:
	return _seal_start() + SEAL_T + DIP_T


func _play(t: float) -> void:
	_pose(t)
	if _beat < _stars:
		if t >= STAR_T0 + STAR_STEP * _beat + FILL_T:
			Sfx.play("good", 0.7, 1.0 + 0.13 * _beat)
			_beat += 1
	elif _beat == _stars and t >= _seal_start() + SEAL_T:
		_beat += 1
		Sfx.play("stake", 0.6, 1.2)
		if _stars == 3:
			_make_burst()


func _on_played() -> void:
	_tween = null
	if _burst == null:
		set_process_input(false)


func _pose(t: float) -> void:
	for i in _fills.size():
		var at := STAR_T0 + STAR_STEP * i
		_fills[i].modulate.a = clampf((t - at) / FILL_T, 0.0, 1.0)
		var k := (t - at - FILL_T) / KEY_T
		_keys[i].modulate.a = 1.0 if k >= 0.0 else 0.0
		_keys[i].offset_transform_scale = Vector2.ONE * _back(1.25, 1.0, k)
	for c: Array in _counts:
		var k := clampf(t / _seal_start(), 0.0, 1.0)
		(c[0] as Label).text = c[1] if k >= 1.0 else str(c[2]) + str(roundi(float(c[3]) * k))
	if _seal == null:
		return
	var s := (t - _seal_start()) / SEAL_T
	_seal.modulate.a = 1.0 if s >= 0.0 else 0.0
	_seal.offset_transform_scale = Vector2.ONE * _back(1.6, 1.0, s)
	_seal.offset_transform_rotation = deg_to_rad(_back(-8.0, 0.0, s))  # on top of the kit's own -4 degrees
	var dip := clampf((t - _seal_start() - SEAL_T) / DIP_T, 0.0, 1.0)
	offset_transform_position = Vector2(0, DIP * (1.0 - absf(dip * 2.0 - 1.0)))


static func _back(from: float, to: float, k: float) -> float:
	return float(Tween.interpolate_value(from, to - from, clampf(k, 0.0, 1.0), 1.0, Tween.TRANS_BACK, Tween.EASE_OUT))


## Scraps of the five inks thrown from the seal; three-star wins only.
func _make_burst() -> void:
	var b := CPUParticles2D.new()
	b.emitting = false
	b.one_shot = true
	b.explosiveness = 1.0
	b.amount = 24
	b.lifetime = 1.2
	b.direction = Vector2(0, -1)
	b.spread = 180.0
	b.initial_velocity_min = 90.0
	b.initial_velocity_max = 260.0
	b.gravity = Vector2(0, 420)
	b.angle_max = 90.0
	b.scale_amount_min = 6.0
	b.scale_amount_max = 6.0
	var inks := Gradient.new()
	inks.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	inks.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	inks.colors = PackedColorArray([UI.RED, UI.INDIGO, UI.GOLD, UI.JADE, UI.GREEN])
	b.color_initial_ramp = inks
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	b.color_ramp = fade
	b.z_index = 2  # over the reading sheet, which is drawn after this one
	b.finished.connect(_burst_over)
	add_child(b)
	b.global_position = _seal.get_global_rect().get_center()
	_burst = b
	b.emitting = true


func _burst_over() -> void:
	_drop_burst()
	if _tween == null:
		set_process_input(false)


func _drop_burst() -> void:
	if _burst != null:
		_burst.queue_free()
		_burst = null


# ---- the sheet, built in its final state

func _build(d: Dictionary) -> void:
	name = "PrintSheet"
	_win = bool(d.get("win", false))
	_stars = clampi(int(d.get("stars", 0)), 0, 3) if _win else 0
	var wide := bool(d.get("wide", false))
	custom_minimum_size = Vector2(400 if wide else 380, 0)
	_pct = ACCESS.text_scale()
	_tight = _need(d) > SHEET_H
	while _tight and roundi(UI.T_CAPTION * _pct / 100.0) > TEXT_MIN and _need(d) > SHEET_H:
		_pct -= 5
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", _gap())
	add_child(v)
	v.add_child(_plate(str(d.get("who", "")), _seal_side(wide)))
	var cap: RichTextLabel = null
	if str(d.get("who_name", "")) != "":
		cap = UI.rich("[b]%s[/b]  %s" % [str(d["who_name"]), UI.kind_badge("fiction")], UI.T_CAPTION)
		cap.name = "Caption"
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in ["normal_font_size", "bold_font_size"]:
			cap.add_theme_font_size_override(k, _px(UI.T_CAPTION))
	if cap != null:
		v.add_child(cap)
	if _win:
		v.add_child(_star_row())
	var rows: Array = d.get("rows", [])
	if not rows.is_empty():
		v.add_child(_ledger(rows))
	for x: Array in d.get("extras", []):
		v.add_child(_text(str(x[0]), int(x[2]), x[1]))


func _gap() -> int:
	return 2 if _tight else 4


func _seal_side(wide: bool) -> int:
	return 112 if wide and not _tight else 96


func _stars_text() -> String:
	return Loc.t("res_stars_of") % _stars


func _px(size: int) -> int:
	return maxi(mini(TEXT_MIN, UI.fs(size)), roundi(size * _pct / 100.0))


func _text(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := true) -> Label:
	var l := UI.label(text, size, color, align, wrap)
	l.add_theme_font_size_override("font_size", _px(size))
	return l


## Height the sheet asks for at the current _tight / _pct, measured before any node exists.
func _need(d: Dictionary) -> float:
	var wide := bool(d.get("wide", false))
	var width := (400.0 if wide else 380.0) - 36.0
	var h := 22.0 + 6.0 + _plate_min(_seal_side(wide))  # sheet margins, a little slack for symbol fonts
	var cap := str(d.get("who_name", ""))
	if cap != "":
		h += _high_of(cap + "  ● " + Loc.t("kind_fiction"), UI.T_CAPTION, width) + _gap()
	if _win:
		h += STAR_ROW + _gap()
	var rows: Array = d.get("rows", [])
	for i in range(0, rows.size(), 2):
		var row := 0.0
		for r: Array in rows.slice(i, i + 2):
			row = maxf(row, _number_h() + _high_of(str(r[0]), UI.T_CAPTION, _tile_text_w(width)))
		h += row + (UI.S2 if i > 0 else _gap())
	for x: Array in d.get("extras", []):
		h += _high_of(str(x[0]), int(x[2]), width) + _gap()
	return h


func _tile_text_w(width: float) -> float:
	return (width - UI.S2) * 0.5 - TILE_ICON - UI.S2


func _number_h() -> float:
	return ACCESS.font(UI.FONT_STRONG, "strong").get_height(_number_px())


func _number_px() -> int:
	return roundi(T_NUMBER * minf(_pct, 115) / 100.0)


func _high_of(text: String, size: int, width: float) -> float:
	var font := ACCESS.font(UI.FONT_BODY, "body")
	var high := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, _px(size)).y
	return high + 3.0 * (roundi(high / font.get_height(_px(size))) - 1)


func _plate_min(side: int) -> float:
	return maxf(110.0, side + 20.0) if _win else 110.0


## Portrait in an ink keyline; takes all the height the rows leave free.
func _plate(who: String, side: int) -> Control:
	var plate := Control.new()
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.custom_minimum_size = Vector2(0, _plate_min(side))
	var art: Texture2D = Fx.tex("p_" + who) if who != "" else null
	if art == null:
		art = Fx.tex("p_ong_su")
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = UI.INK
	line.set_border_width_all(2)
	line.set_corner_radius_all(UI.R_S)
	plate.draw.connect(func():
		var r := Rect2(Vector2.ZERO, plate.size)
		if art != null and r.has_area():
			plate.draw_texture_rect_region(art, r, _cover(art.get_size(), r.size))
			for c in 4:  # paper over the square corners, so the art follows the rounded keyline
				plate.draw_colored_polygon(_corner(r.size, c), UI.PAPER_LIGHT)
		plate.draw_style_box(line, r))
	if _win:
		_seal = UI.seal("", side, UI.RED)  # the title already says it is won: the seal carries the drum star
		var star := Control.new()
		star.name = "SealStar"
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(star)
		star.draw.connect(func(): CardFace.draw_emblem(star, "drum", Rect2(star.size * 0.18, star.size * 0.64), UI.PAPER_LIGHT, UI.RED_DEEP, UI.RED))
		_seal.add_child(star)
		_seal.accessibility_name = Loc.t("res_seal")
		_seal.name = "Seal"
		_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(_seal)
		_seal.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)  # where a print is signed: clear of the face
		_seal.offset_left = -side - 10.0
		_seal.offset_right = -10.0
		_seal.offset_top = -side - 10.0
		_seal.offset_bottom = -10.0
	return plate


## Source rectangle that covers `to`, without the art's own printed border (the plate has a keyline). Spare height comes off the bottom: faces sit in the upper half of the portraits.
static func _cover(art: Vector2, to: Vector2) -> Rect2:
	var inner := art * (1.0 - 2.0 * ART_EDGE)
	var part := to / maxf(to.x / inner.x, to.y / inner.y)
	return Rect2(art * ART_EDGE + (inner - part) * Vector2(0.5, 0.1), part)


static func _corner(size: Vector2, which: int) -> PackedVector2Array:
	var right := which % 2 == 1
	var low := which > 1
	var tip := Vector2(size.x if right else 0.0, size.y if low else 0.0)
	var dir := Vector2(-1.0 if right else 1.0, -1.0 if low else 1.0)
	var pts := PackedVector2Array([tip])
	for i in 5:
		var a := PI * 0.5 * i / 4.0
		pts.append(tip + dir * UI.R_S * Vector2(1.0 - sin(a), 1.0 - cos(a)))
	return pts


func _star_row() -> Control:
	var row := Control.new()
	row.name = "Stars"
	row.accessibility_name = _stars_text()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size = Vector2(STAR_PITCH * 2.0 + STAR, STAR_ROW)
	for i in 3:
		var got := i < _stars
		var fill := _star_part(row, i, _draw_fill if got else _draw_empty)
		if got:
			_fills.append(fill)
			_keys.append(_star_part(row, i, _draw_key))
	return row


func _star_part(row: Control, i: int, paint: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var y := 6.0 if i == 1 else 14.0
	c.offset_left = (i - 1) * STAR_PITCH - STAR * 0.5
	c.offset_right = c.offset_left + STAR
	c.offset_top = y
	c.offset_bottom = y + STAR
	c.draw.connect(paint.bind(c))
	row.add_child(c)
	return c


static func _star_points(scale: float, at := Vector2.ONE * STAR * 0.5) -> PackedVector2Array:
	if _star.is_empty():
		for k in 11:
			_star.append(Vector2.from_angle(-PI * 0.5 + (k % 10) * PI / 5.0) * (1.0 if k % 2 == 0 else 0.5))
	return Transform2D(0.0, Vector2.ONE * STAR * 0.5 * scale, 0.0, at) * _star


## A closed outline's last point repeats the first, which the polygon triangulator rejects.
static func _area(pts: PackedVector2Array) -> PackedVector2Array:
	return pts.slice(0, pts.size() - 1)


## Colour block: the red plate a hair out of register, gold over it, one paper glint.
static func _draw_fill(c: Control) -> void:
	if not bool(Save.get_v("low_fx", false)):
		c.draw_colored_polygon(_area(_star_points(1.0, Vector2.ONE * (STAR * 0.5 + 3.0))), Color(UI.RED, 0.30))
	c.draw_colored_polygon(_area(_star_points(1.0)), UI.GOLD)
	var glint := _star_points(0.68)
	c.draw_polyline(PackedVector2Array([glint[8], glint[9], glint[0]]), UI.GOLD_LIGHT, 3.0, true)


static func _draw_key(c: Control) -> void:
	c.draw_polyline(_star_points(1.0), UI.INK, 3.0, true)


static func _draw_empty(c: Control) -> void:
	c.draw_colored_polygon(_area(_star_points(0.86)), UI.PAPER_SHADE)
	c.draw_polyline(_star_points(0.86), UI.INK_SOFT, 2.0, true)


func _ledger(rows: Array) -> Control:
	var g := GridContainer.new()
	g.name = "Ledger"
	g.columns = 2
	g.add_theme_constant_override("h_separation", UI.S2)
	g.add_theme_constant_override("v_separation", UI.S2)
	for r: Array in rows:
		var tile := HBoxContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_constant_override("separation", UI.S2)
		var pic := Control.new()
		pic.custom_minimum_size = Vector2(TILE_ICON, TILE_ICON)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.draw.connect(_draw_icon.bind(pic, str(r[2]) if r.size() > 2 else ""))
		tile.add_child(pic)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		tile.add_child(words)
		var val := UI.label(str(r[1]), T_NUMBER, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		val.add_theme_font_override("font", ACCESS.font(UI.FONT_STRONG, "strong"))
		val.add_theme_font_size_override("font_size", _number_px())
		words.add_child(val)
		words.add_child(_text(str(r[0]), UI.T_CAPTION, UI.INK_SOFT))
		g.add_child(tile)
		var digits := str(r[1]).trim_prefix("+")
		if _win and digits.is_valid_int():
			_counts.append([val, str(r[1]), "+" if str(r[1]).begins_with("+") else "", int(digits)])
	return g


static func _draw_icon(c: Control, kind: String) -> void:
	var box := Rect2(Vector2.ZERO, c.size).grow(-2)
	if kind == "clock":
		var mid := box.get_center()
		var rad := box.size.x * 0.5
		c.draw_circle(mid, rad, UI.INK, true, -1.0, true)
		c.draw_circle(mid, rad - 3.0, UI.PAPER_LIGHT, true, -1.0, true)
		c.draw_polyline(PackedVector2Array([mid - Vector2(0, rad * 0.6), mid, mid + Vector2(rad * 0.45, rad * 0.2)]), UI.INDIGO, 3.0, true)
		return
	var ink: Color = {"blade": UI.INDIGO, "flame": UI.RED, "coin": UI.GOLD, "stake": UI.PAPER_SHADE}.get(kind, Color.TRANSPARENT)
	if ink.a > 0.0:
		CardFace.draw_emblem(c, kind, box, ink, UI.INK, UI.PAPER_LIGHT)
		return
	var tex := UI.icon_tex(kind, int(box.size.x), UI.GREEN_DEEP)
	if tex != null:
		c.draw_texture_rect(tex, box, false)
