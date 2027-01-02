extends Node
## Battle HUD moments (docs/ui/09-cam-giac-don-danh.md, T3): danger frame, banner band, boss plate and wave seal.
## Child of run.hud (a CanvasLayer), never of run.ui: the frame may cross the top plate. Pieces that must sit BEHIND
## a run.ui node (band, boss plate, lag bar) are siblings of that node and hidden while unused.
## Wiring: `run.hud.add_child(fx); fx.setup(run)` after _build_hud. All calls are safe before setup and after hide_all.
## Sounds: only the seal plays one. Callers keep "horn", "hurt" and "boss_phase".

const HudSkin := preload("res://src/game/hud_skin.gd")
const Access := preload("res://src/core/access.gd")
const Pal := preload("res://src/core/palette.gd")
const Haptics := preload("res://src/core/haptics.gd")

const W := 1280.0
const H := 720.0
const FRAME := 10.0
const LOW_BRIGHT := 0.85
const LOW_DIM := 0.45
const LOW_STEADY := 0.7
const HURT_GAP_MS := 350      # at most 3 frame flashes a second
const BAND_TOP := 150.0
const PLATE_Y := 612.0
const PLATE_H := 70.0
const NAME_Y := 613.0
const NAME_H := 36.0
const BAR_Y := 649.0   # the caption under it starts at 677 on phones
const BAR_H := 22.0
const INSET := 16.0
const NAME_SIZE := 26
const NAME_MIN := 18
const LAG_WAIT := 0.35
const LAG_RATE := 0.45        # share of max health a second
const SEAL := 148.0
const SEAL_Y := 250.0
const SEAL_HOLD := 0.9
const SEAL_HOLD_STILL := 0.6

var frame: Control            # A
var warn_mark: Control
var band: Control             # B
var title_lbl: Label
var sub_lbl: Label
var seal_box: Control         # C
var plate: Panel              # K
var lag: ProgressBar
var deco: Control
var shield: Control
var chips: Chips

var _run: Object
var _ui: Control
var _heart: Control
var _merit: Control
var _low := false
var _hurt_t := 0.0
var _hurt_ms := -10000
var _frame_tw: Tween
var _band_tw: Tween
var _band_h := 100.0
var _merit_tw: Tween
var _seal_tw: Tween
var _jump_tw: Tween
var _bar: ProgressBar
var _name: Label
var _boss_tw: Tween
var _hit_tw: Tween
var _hiding := false
var _off := 0.0
var _w := W                   # width of the canvas (set_width): wider than W on a wide screen
var _x0 := W * 0.5 - 300.0
var _x1 := W * 0.5 + 300.0
var _lag_wait := 0.0
var _draining := false
var _ticks := PackedFloat32Array()
var _broken := 0
var _fill: StyleBox
var _fill_guard: StyleBox


## Square ink chips flying from one point; one burst at a time, drawn only while it lives.
class Chips extends Control:
	var k := 1.0
	var n := 0
	var reach := 60.0
	var tone := Color.WHITE
	var _tw: Tween

	func fire(at: Vector2, color: Color, count: int, r: float) -> void:
		position = at
		tone = color
		n = count
		reach = r
		visible = true
		if _tw:
			_tw.kill()
		_tw = create_tween()
		_tw.tween_method(_step, 0.0, 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.tween_callback(hide)

	func _step(v: float) -> void:
		k = v
		queue_redraw()

	func _draw() -> void:
		for i in n:
			var a := TAU * (i + 0.35 * (i % 3)) / n
			var p := Vector2.from_angle(a) * reach * (0.35 + 0.65 * k) * (1.0 if i % 2 == 0 else 0.78)
			var s := (7.0 if i % 2 == 0 else 5.0) * (1.0 - k)
			draw_rect(Rect2(p - Vector2(s, s) * 0.5 - Vector2(1.5, 1.5), Vector2(s + 3.0, s + 3.0)), UI.INK)
			draw_rect(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), tone)


func _ready() -> void:
	set_process(false)
	_build_frame()
	chips = Chips.new()
	chips.visible = false
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chips)
	HudSkin.flush()


## `run` is the battle; every member is optional, so a stub or a bare Node works too.
func setup(run: Object) -> void:
	_run = run
	_ui = _ctl("ui")
	_merit = _ctl("hud_merit")
	var hp_text := _ctl("hud_hp_text")
	if hp_text != null and hp_text.get_parent() != null and warn_mark == null:
		var row := hp_text.get_parent()
		_heart = _ctl("hud_heart") if _ctl("hud_heart") != null else row.get_child(0) as Control
		warn_mark = UI.mark("warn", 24.0)  # low health is never told by colour alone
		warn_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		warn_mark.visible = _low
		var slot := _ctl("hud_warn_slot")   # the empty cell under the number: the plate keeps its width
		if slot != null:
			warn_mark.position = Vector2(slot.custom_minimum_size.x - 24.0, 0.0)
			slot.add_child(warn_mark)
		else:
			row.add_child(warn_mark)
			row.move_child(warn_mark, hp_text.get_index())


func _ctl(member: String) -> Control:
	var v: Variant = _run.get(member) if is_instance_valid(_run) else null
	return v as Control if is_instance_valid(v) else null


func _still() -> bool:
	return Access.reduce_motion()


func _plates_off() -> bool:
	return bool(Save.get_v("low_fx", false))


func _process(delta: float) -> void:
	var busy := false
	if _hurt_t > 0.0:
		_hurt_t -= delta
		busy = true
		if _hurt_t <= 0.0 and not _low:
			_leave_frame()
	if _low:
		busy = true
	_paint_frame()
	if _bar != null and is_instance_valid(_bar) and lag.visible and lag.value > _bar.value:
		busy = true
		if _lag_wait > 0.0:
			_lag_wait -= delta
		else:
			_draining = true
			lag.value = maxf(_bar.value, lag.value - lag.max_value * LAG_RATE * delta)
	else:
		_draining = false
	if not busy:
		set_process(false)


## The canvas has another width: frame, band and seal follow (the boss plate is placed by run.gd).
func set_width(w: float) -> void:
	if is_equal_approx(w, _w):
		return
	_x0 += (w - _w) * 0.5
	_x1 += (w - _w) * 0.5
	_w = w
	if frame != null:
		frame.size.x = _w
		for p: Control in frame.get_children():
			p.size.x = _w - p.position.x * 2.0
	if band != null and band.visible:
		band.size.x = _w
		_band_text(0.0)
	if seal_box != null:
		seal_box.position.x = _w * 0.5


# ---------------------------------------------------------------- A: danger frame
func _build_frame() -> void:
	frame = Control.new()
	frame.name = "DangerFrame"
	frame.size = Vector2(_w, H)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = -1  # under the HUD plates, over the battle (another canvas)
	frame.visible = false
	add_child(frame)
	var red: Color = Pal.pick("bad", UI.RED)
	# the outer box hangs 4 over the view, so its rounded corners never show the field behind
	for spec: Array in [[-4.0, HudSkin.box(Color(red, 0.0), red, 14, int(FRAME) + 4, 0)], [FRAME, HudSkin.box(Color(UI.INK, 0.0), UI.INK, 4, 2, 0)]]:
		var p := Panel.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.position = Vector2(spec[0], spec[0])
		p.size = Vector2(_w, H) - Vector2(spec[0], spec[0]) * 2.0
		p.add_theme_stylebox_override("panel", spec[1])
		frame.add_child(p)


## The hero lost health: the frame at full strength for a moment.
func hurt() -> void:
	var now := Time.get_ticks_msec()
	if now - _hurt_ms < HURT_GAP_MS:
		return
	_hurt_ms = now
	_hurt_t = 0.3 if _still() else 0.15
	_show_frame()


## Health under 30%: cheap to call every frame.
func set_low(on: bool) -> void:
	if on == _low:
		return
	_low = on
	if warn_mark != null:
		warn_mark.visible = on
	if on:
		_show_frame()
	else:
		if _heart != null:
			_heart.scale = Vector2.ONE
		if _hurt_t <= 0.0:
			_leave_frame()


func _show_frame() -> void:
	if _frame_tw:
		_frame_tw.kill()
		_frame_tw = null
	frame.visible = true
	_paint_frame()
	set_process(true)


func _leave_frame() -> void:
	if _frame_tw:
		_frame_tw.kill()
	_frame_tw = create_tween()
	_frame_tw.tween_property(frame, "modulate:a", 0.0, 0.12)
	_frame_tw.tween_callback(frame.hide)


## Two hard steps, one swap each half second: a compare, not a looping tween.
func _paint_frame() -> void:
	if not _low and _hurt_t <= 0.0:
		return
	var ms := Time.get_ticks_msec()
	var a := LOW_STEADY
	if not _still():
		a = 1.0 if _hurt_t > 0.0 else (LOW_BRIGHT if (ms / 500) % 2 == 0 else LOW_DIM)
	if not is_equal_approx(frame.modulate.a, a):
		frame.modulate.a = a
	if _low and _heart != null and is_instance_valid(_heart):
		var s := 1.2 if ms % 1000 < 120 and not _still() else 1.0
		if not is_equal_approx(_heart.scale.x, s):
			_heart.pivot_offset = _heart.size * 0.5
			_heart.scale = Vector2(s, s)


## The merit number gives a little jump when it grows.
func bump_merit() -> void:
	if _merit == null or not is_instance_valid(_merit) or _still():
		return
	if _merit_tw:
		_merit_tw.kill()
	_merit.pivot_offset = _merit.size * 0.5
	_merit.scale = Vector2(1.2, 1.2)
	_merit_tw = create_tween()
	_merit_tw.tween_property(_merit, "scale", Vector2.ONE, 0.1)


# ---------------------------------------------------------------- B: banner band
## `run.banner` becomes the title line, so hiding it (as the flagship fate card does) hides the whole band.
func _build_band() -> void:
	title_lbl = _ctl("banner") as Label
	var host: Node = self
	if title_lbl == null:
		title_lbl = UI.label("", 44, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		add_child(title_lbl)
	else:
		host = title_lbl.get_parent()
	title_lbl.visible = false
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.custom_minimum_size = Vector2.ZERO
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.add_theme_font_override("font", UI.title_font())
	title_lbl.add_theme_color_override("font_color", UI.PAPER_LIGHT)
	title_lbl.add_theme_constant_override("outline_size", 0)  # lacquer behind it is contrast enough
	band = Control.new()
	band.name = "BannerBand"
	band.visible = false
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(func():
		_band_strip(Rect2(Vector2.ZERO, band.size), HudSkin.LACQUER, 1.0 if Access.high_contrast() else HudSkin.LACQUER_A)
		for y: float in [3.0, band.size.y - 4.5]:
			_band_strip(Rect2(0, y, band.size.x, 1.5), HudSkin.HAIR, 1.0)
			HudSkin.draw_sprite(band, "loz", Rect2(band.size.x * 0.5 - 7.0, y - 6.0, 14, 14), HudSkin.HAIR))
	host.add_child(band)
	host.move_child(band, title_lbl.get_index())
	sub_lbl = UI.label("", 24, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	sub_lbl.add_theme_font_override("font", UI.FONT_STRONG)
	sub_lbl.max_lines_visible = 2
	sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_lbl.visible = false
	host.add_child(sub_lbl)
	host.move_child(sub_lbl, title_lbl.get_index() + 1)
	title_lbl.visibility_changed.connect(func():
		if not title_lbl.visible:
			_band_off())


## A strip that runs out at both ends, like lacquer from a dry brush: the field beside the words stays in sight.
func _band_strip(r: Rect2, c: Color, a: float) -> void:
	var x := [r.position.x, r.position.x + r.size.x * 0.17, r.end.x - r.size.x * 0.17, r.end.x]
	var full := Color(c, a)
	var none := Color(c, 0.0)
	for i in 3:
		var left: Color = none if i == 0 else full
		var right: Color = none if i == 2 else full
		band.draw_primitive(PackedVector2Array([Vector2(x[i], r.position.y), Vector2(x[i + 1], r.position.y), Vector2(x[i + 1], r.end.y), Vector2(x[i], r.end.y)]),
			PackedColorArray([left, right, right, left]), PackedVector2Array())


## Title and one short line over the upper field, clear of the hero.
func banner(title: String, sub: String = "") -> void:
	if band == null or not is_instance_valid(band):
		_build_band()
	if _band_tw:
		_band_tw.kill()
	var top := _band_top()
	var room := _band_room()
	var sub_room := minf(room, 1080.0)
	var ts := _fit(UI.title_font(), title, 44, 30, room)
	var ss := mini(UI.fs(24), 26)
	var th := UI.title_font().get_height(ts)
	var sh := 0.0
	if sub != "":
		sh = minf(UI.FONT_STRONG.get_multiline_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, sub_room, ss).y, UI.FONT_STRONG.get_height(ss) * 2.0 + 4.0)
	_band_h = th + sh + 24.0
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", ts)
	_misprint(title_lbl, Vector2(4, 5))
	title_lbl.size = Vector2(room, th)
	sub_lbl.text = sub
	sub_lbl.add_theme_font_size_override("font_size", ss)
	sub_lbl.size = Vector2(sub_room, sh)
	band.position = Vector2(0, top)
	band.modulate.a = 1.0
	band.visible = true
	title_lbl.visible = true
	sub_lbl.visible = sub != ""
	_band_tw = create_tween()
	if _still():
		_band_text(0.0)
		band.size = Vector2(_w, _band_h)
		_band_alpha(0.0)
		_band_tw.tween_method(_band_alpha, 0.0, 1.0, 0.12)
	else:
		_band_wipe(0.0)
		_band_tw.tween_method(_band_wipe, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_band_tw.tween_interval(1.6)
	_band_tw.tween_method(_band_alpha, 1.0, 0.0, 0.12 if _still() else 0.13)
	_band_tw.tween_callback(title_lbl.hide)


## Below whatever plate hangs at the top centre (practice, tide gauge).
func _band_top() -> float:
	var top := BAND_TOP
	for m: String in ["tut_box", "hud_tb"]:
		var c := _ctl(m)
		if c != null and c.is_visible_in_tree() and c.position.y < H * 0.4:
			top = maxf(top, c.position.y + c.size.y + 10.0)
	return top


## Text width: between the minimap and the order buttons where a battle has them.
func _band_room() -> float:
	var orders: Variant = _run.get("hud_cmd") if is_instance_valid(_run) else null
	if _ctl("hud_map") != null or (orders is Array and not (orders as Array).is_empty()):
		return 776.0
	return 1180.0


func _band_wipe(k: float) -> void:
	band.size = Vector2(maxf(_w * k, 1.0), _band_h)
	title_lbl.modulate.a = k
	sub_lbl.modulate.a = k
	_band_text(12.0 * (1.0 - k))


func _band_text(dy: float) -> void:
	title_lbl.position = Vector2((_w - title_lbl.size.x) * 0.5, band.position.y + 11.0 + dy)
	sub_lbl.position = Vector2((_w - sub_lbl.size.x) * 0.5, band.position.y + 13.0 + title_lbl.size.y + dy)


func _band_alpha(a: float) -> void:
	band.modulate.a = a
	title_lbl.modulate.a = a
	sub_lbl.modulate.a = a


func _band_off() -> void:
	if _band_tw:
		_band_tw.kill()
	band.visible = false
	sub_lbl.visible = false


## A second impression in red, off register; plain under low effects.
func _misprint(l: Label, off: Vector2) -> void:
	if _plates_off():
		l.remove_theme_color_override("font_shadow_color")
		return
	l.add_theme_color_override("font_shadow_color", UI.RED)
	l.add_theme_constant_override("shadow_offset_x", int(off.x))
	l.add_theme_constant_override("shadow_offset_y", int(off.y))
	l.add_theme_constant_override("shadow_outline_size", 0)


static func _fit(font: Font, text: String, size: int, least: int, width: float) -> int:
	while size > least and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


# ---------------------------------------------------------------- C: wave seal
## Stamps a cleared wave. Returns how long the battle should wait before the next panel; `seal_off()` skips it.
func seal(top: String, bottom: String = "") -> float:
	seal_clear()
	var still := _still()
	seal_box = Control.new()
	seal_box.name = "WaveSeal"
	seal_box.position = Vector2(_w * 0.5, SEAL_Y)
	seal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(seal_box)
	move_child(chips, -1)
	var ghost: Panel = null
	if not _plates_off():
		ghost = _seal_face(HudSkin.box(UI.RED, UI.RED, 16, 0, 0), SEAL)
		ghost.modulate.a = 0.3
		ghost.rotation_degrees = -4.0
		seal_box.add_child(ghost)
	var face := _seal_face(HudSkin.box(UI.RED, UI.RED_DEEP, 16, 3, 0), SEAL)
	seal_box.add_child(face)
	var rim := _seal_face(HudSkin.box(Color(UI.PAPER_LIGHT, 0.0), UI.PAPER_LIGHT, 10, 3, 0), SEAL - 18.0)
	rim.position = Vector2(9, 9)
	face.add_child(rim)
	HudSkin.flush()
	var lines: Array[String] = [top]
	if bottom != "":
		lines.append(bottom)
	var fs := 46
	for s in lines:
		fs = _fit(UI.title_font(), s, fs, 30, SEAL * 0.78)
	var lh := minf(UI.title_font().get_height(fs), 56.0)
	for i in lines.size():
		var l := UI.label(lines[i], fs, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.name = "Line%d" % i
		l.add_theme_font_override("font", UI.title_font())
		l.add_theme_font_size_override("font_size", fs)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(l)
		l.size = Vector2(SEAL, lh)
		l.position = Vector2(0, (SEAL - lh * lines.size()) * 0.5 + lh * i)
	var hold := SEAL_HOLD_STILL if still else SEAL_HOLD
	_seal_tw = create_tween()
	if still:
		face.rotation_degrees = -4.0
		if ghost != null:
			ghost.position += Vector2(4, 4)
		_seal_land(true)
		_seal_tw.tween_interval(hold)
	else:
		face.scale = Vector2(1.6, 1.6)
		face.rotation_degrees = -12.0
		var at := ghost.position if ghost != null else Vector2.ZERO
		_seal_tw.set_parallel(true)
		_seal_tw.tween_property(face, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_seal_tw.tween_property(face, "rotation_degrees", -4.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if ghost != null:
			ghost.position = at + Vector2(8, 8)
			_seal_tw.tween_property(ghost, "position", at + Vector2(4, 4), 0.22)
		_seal_tw.chain().tween_callback(_seal_land.bind(false))
		_seal_tw.chain().tween_interval(hold - 0.22)
	_seal_tw.chain().tween_property(seal_box, "modulate:a", 0.0, 0.12)
	_seal_tw.chain().tween_callback(seal_clear)
	return hold


func _seal_face(sb: StyleBox, side: float) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(side, side)
	p.position = Vector2(-side, -side) * 0.5
	p.pivot_offset = Vector2(side, side) * 0.5
	return p


func _seal_land(still: bool) -> void:
	Sfx.play("stake", 0.6, 1.2)
	Haptics.good()
	if still:
		return
	Fx.shake(3.0)
	chips.fire(Vector2(_w * 0.5, SEAL_Y), UI.RED, 12, 130.0)
	if _ui != null and is_instance_valid(_ui):  # the plates feel the blow
		if _jump_tw:
			_jump_tw.kill()
		_ui.position.y = 4.0
		_jump_tw = create_tween()
		_jump_tw.tween_property(_ui, "position:y", 0.0, 0.1)


## The player skipped the beat: leave quickly.
func seal_off() -> void:
	if seal_box == null or not is_instance_valid(seal_box):
		return
	if _seal_tw:
		_seal_tw.kill()
	_seal_tw = create_tween()
	_seal_tw.tween_property(seal_box, "modulate:a", 0.0, 0.12)
	_seal_tw.tween_callback(seal_clear)


func seal_clear() -> void:
	if _seal_tw:
		_seal_tw.kill()
		_seal_tw = null
	if seal_box != null and is_instance_valid(seal_box):
		seal_box.visible = false
		seal_box.queue_free()
	seal_box = null


# ---------------------------------------------------------------- K: boss plate
func _build_boss(bar: ProgressBar, name_lbl: Label) -> void:
	_bar = bar
	_name = name_lbl
	var host := bar.get_parent()
	plate = Panel.new()
	plate.name = "BossPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", HudSkin.board(0))
	# the track moves to the lag bar underneath, so the lost chunk shows between track and fill
	lag = ProgressBar.new()
	lag.name = "BossLag"
	lag.show_percentage = false
	lag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lag.add_theme_stylebox_override("background", HudSkin.bar_track())
	lag.add_theme_stylebox_override("fill", HudSkin.bar_fill(UI.GOLD_LIGHT))
	_fill = HudSkin.bar_fill(Pal.pick("bad", UI.RED), UI.RED_LIGHT if Pal.pick("bad", UI.RED) == UI.RED else Color.TRANSPARENT)
	_fill_guard = HudSkin.bar_fill(UI.PAPER_SHADE)
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("fill", _fill)
	bar.add_theme_font_size_override("font_size", 1)
	host.add_child(plate)
	host.move_child(plate, mini(bar.get_index(), name_lbl.get_index()))
	host.add_child(lag)
	host.move_child(lag, plate.get_index() + 1)
	deco = Control.new()
	deco.name = "BossDeco"
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(_draw_deco)
	host.add_child(deco)
	host.move_child(deco, maxi(bar.get_index(), name_lbl.get_index()) + 1)
	shield = HudSkin.icon("shield", 24.0)
	shield.visible = false
	deco.add_child(shield)
	HudSkin.flush()
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", UI.title_font())
	name_lbl.add_theme_color_override("font_outline_color", UI.INK)   # ink between letter and red print: crisp on a phone
	name_lbl.add_theme_constant_override("outline_size", 4)
	bar.value_changed.connect(func(_v: float): _bar_moved())
	bar.changed.connect(_bar_moved)
	bar.visibility_changed.connect(func():
		if not _bar.visible:
			_boss_clear())


## Raises the plate. `bar` and `name_lbl` are run.hud_boss and run.hud_boss_name (text already set).
func boss_show(bar: ProgressBar, name_lbl: Label) -> void:
	if _bar != bar or plate == null or not is_instance_valid(plate):
		_build_boss(bar, name_lbl)
	_kill_boss_tweens()
	_hiding = false
	_broken = 0
	_misprint(name_lbl, Vector2(3, 3))
	name_lbl.add_theme_constant_override("shadow_outline_size", 4)
	bar.visible = true
	name_lbl.visible = true
	for c: Control in [plate, lag, deco]:
		c.visible = true
	lag.max_value = bar.max_value
	lag.value = bar.value
	_lag_wait = 0.0
	boss_guard(false)
	boss_place(_x0, _x1)
	boss_fit.call_deferred()  # the kind chip is usually added right after this call
	if _still():
		_boss_pose(0.0, 1.0)
		return
	_boss_pose(16.0, 0.0)
	bar.scale.x = 0.02  # scales the fill only: the track belongs to the lag bar
	lag.value = 0.0
	_boss_tw = create_tween().set_parallel(true)
	_boss_tw.tween_method(func(k: float): _boss_pose(16.0 * (1.0 - k), k), 0.0, 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_boss_tw.tween_property(bar, "scale:x", 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_boss_tw.chain().tween_callback(func(): lag.value = _bar.value)


## Left and right limits of the bar. Full width: the plate grows 16 around it. Clamped by the thumb buttons: the
## plate keeps to the limits and the bar moves 16 in.
func boss_place(x0: float, x1: float) -> void:
	_x0 = x0
	_x1 = x1
	if _bar == null or not is_instance_valid(_bar):
		return
	var pad := INSET if x1 - x0 < 599.0 else 0.0
	var a := x0 + pad
	var w := maxf(x1 - x0 - pad * 2.0, 60.0)
	plate.size = Vector2(w + INSET * 2.0, PLATE_H)
	plate.position.x = a - INSET
	for c: Control in [_bar, lag, deco]:
		c.custom_minimum_size = Vector2(w, BAR_H)
		c.size = Vector2(w, BAR_H)
		c.position.x = a
	_name.custom_minimum_size = Vector2(w, NAME_H)
	_name.size = Vector2(w, NAME_H)
	_name.position.x = a
	_boss_y()
	boss_fit()
	deco.queue_redraw()


## Name and kind chip as one centred group; the name shrinks before it is ever cut.
func boss_fit() -> void:
	if _name == null or not is_instance_valid(_name):
		return
	var chip := _name.get_node_or_null("Kind") as Control
	var w := _name.custom_minimum_size.x
	var cw := chip.size.x + 12.0 if chip != null and chip.visible else 0.0
	var font := UI.title_font()
	var fs := _fit(font, _name.text, NAME_SIZE, NAME_MIN, w - cw - 14.0)
	var tw := minf(font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, w - cw)
	var x := (w - cw - tw) * 0.5
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = x
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT  # a centred label ignores its margins and slid under the chip
	_name.add_theme_stylebox_override("normal", pad)
	_name.add_theme_font_size_override("font_size", fs)
	if cw > 0.0:
		chip.position = Vector2(x + tw + 12.0, (NAME_H - chip.size.y) * 0.5)
	shield.position = Vector2(x - 30.0, NAME_Y - BAR_Y + (NAME_H - 24.0) * 0.5)


## Where the next phases begin, as shares of full health, highest first (0.66, 0.33). Empty for a plain boss.
func boss_ticks(shares: PackedFloat32Array) -> void:
	_ticks = shares
	_broken = 0
	if _bar != null and is_instance_valid(_bar):
		for c in _bar.get_children():   # the plain marks of flagship_boss: the lozenges say it, and the marks ran into the caption
			if c is ColorRect:
				c.visible = false
	if deco != null and is_instance_valid(deco):
		deco.queue_redraw()


func _draw_deco() -> void:
	for i in _ticks.size():
		var c := Vector2(deco.size.x * _ticks[i], BAR_H * 0.5)
		var gone := i < _broken
		_lozenge(c, 9.0, UI.GOLD_LIGHT if gone else UI.INK)
		_lozenge(c, 7.0, UI.INK if gone else UI.GOLD)


func _lozenge(c: Vector2, r: float, col: Color) -> void:
	deco.draw_primitive(PackedVector2Array([c - Vector2(0, r), c + Vector2(r, 0), c + Vector2(0, r), c - Vector2(r, 0)]),
		PackedColorArray([col, col, col, col]), PackedVector2Array())


## The boss cannot be hurt just now: shield beside the name, fill gone pale.
func boss_guard(on: bool) -> void:
	if shield == null or not is_instance_valid(shield) or shield.visible == on:
		return
	shield.visible = on
	_bar.add_theme_stylebox_override("fill", _fill_guard if on else _fill)


func _bar_moved() -> void:
	if lag == null or not is_instance_valid(lag) or not lag.visible:
		return
	lag.max_value = _bar.max_value
	if _still() or _bar.value >= lag.value:
		if _bar.scale.x >= 1.0:  # not while the bar is still filling in
			lag.value = _bar.value
		return
	if _lag_wait <= 0.0 and not _draining:   # only the first blow holds it: steady blows would never let it run out
		_lag_wait = LAG_WAIT
	set_process(true)


## A blow landed: the fill lights up for a blink (the lag chunk follows the bar's value by itself).
func boss_hit() -> void:
	if _bar == null or not is_instance_valid(_bar) or not _bar.visible or _still():
		return
	if _hit_tw and _hit_tw.is_running():
		return
	_bar.self_modulate = Color(1.6, 1.6, 1.6)
	_hit_tw = create_tween()
	_hit_tw.tween_interval(0.05)
	_hit_tw.tween_callback(func(): _bar.self_modulate = Color.WHITE)
	_hit_tw.tween_interval(0.29)  # at most 3 flashes a second


## Phase `n` (2, 3) begins: the lozenge before it goes hollow.
func boss_phase(n: int) -> void:
	if deco == null or not is_instance_valid(deco) or not deco.visible or _hiding:
		return
	_broken = clampi(n - 1, 0, _ticks.size())
	deco.queue_redraw()
	if _still():
		return
	if _broken > 0:
		chips.fire(deco.position + Vector2(deco.size.x * _ticks[_broken - 1], BAR_H * 0.5), UI.GOLD, 6, 54.0)
	if _boss_tw and _boss_tw.is_running():
		return
	_boss_tw = create_tween()
	_boss_tw.tween_method(func(k: float): _boss_pose(6.0 * (1.0 - k), 1.0), 0.0, 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The boss is gone: the plate drops away, then bar and name are hidden too.
func boss_hide() -> void:
	if _bar == null or not is_instance_valid(_bar) or not _bar.visible or _hiding:
		return
	_kill_boss_tweens()
	_hiding = true
	var drop := 0.0 if _still() else 16.0
	_boss_tw = create_tween()
	_boss_tw.tween_method(func(k: float): _boss_pose(drop * k, 1.0 - k), 0.0, 1.0, 0.12)
	_boss_tw.tween_callback(func():
		_name.visible = false
		_bar.visible = false)


func _boss_pose(off: float, a: float) -> void:
	_off = off
	_boss_y()
	for c: Control in [plate, lag, deco, _bar, _name]:
		c.modulate.a = a


func _boss_y() -> void:
	plate.position.y = PLATE_Y + _off
	_name.position.y = NAME_Y + _off
	for c: Control in [_bar, lag, deco]:
		c.position.y = BAR_Y + _off


## At the bottom of a big map hero and boss fight behind the plate: only its lacquer thins, the outlined bar and name stay.
func boss_see_through(hero: Vector2, foe: Vector2) -> void:
	if plate == null or not is_instance_valid(plate) or not plate.visible:
		return
	var area := Rect2(plate.position, plate.size).grow(40.0)
	var hidden := area.has_point(hero) or area.has_point(foe)
	plate.self_modulate.a = move_toward(plate.self_modulate.a, 0.3 if hidden else 1.0, 0.1)


func _kill_boss_tweens() -> void:
	for t: Tween in [_boss_tw, _hit_tw]:
		if t:
			t.kill()
	_bar.scale.x = 1.0
	_bar.self_modulate = Color.WHITE


func _boss_clear() -> void:
	if plate == null or not is_instance_valid(plate):
		return
	_kill_boss_tweens()
	_hiding = false
	_boss_pose(0.0, 1.0)
	plate.self_modulate.a = 1.0
	for c: Control in [plate, lag, deco]:
		c.visible = false


## The battle ended: nothing of this layer stays on screen.
func hide_all() -> void:
	set_low(false)
	_hurt_t = 0.0
	if _frame_tw:
		_frame_tw.kill()
	frame.visible = false
	seal_clear()
	chips.visible = false
	if _jump_tw:
		_jump_tw.kill()
	if _ui != null and is_instance_valid(_ui):
		_ui.position.y = 0.0
	if band != null and is_instance_valid(band):
		title_lbl.visible = false
		_band_off()
	if _bar != null and is_instance_valid(_bar):
		_name.visible = false
		_bar.visible = false
		_boss_clear()
	set_process(false)
