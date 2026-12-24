extends Control
## "No than Co Loa" (the Co Loa crossbow): a quick aiming game. Logic: src/core/crossbow_logic.gd (pure, tested by bots).
## Home = rules + mode (easy / normal) + record. Play = one Field control that draws the whole battle with _draw
## (no node per arrow or enemy). Drag backwards from anywhere on the field and let go to shoot; the dots show the
## first part of the flight. Keys: arrows aim (up/down angle, left/right power), Space/Enter shoot, P/Esc pause.
## The logic runs in _physics_process with an accumulator at 30 Hz; the process is switched off on the home page,
## while paused, between waves (upgrade pick) and after the battle, so a still screen costs nothing.
## After the battle: score, stars, record and two "You just learned" cards (true / legend labelled, AI draft).
## Save keys: crossbow_best {easy, normal: best score}, crossbow_stars {easy, normal: best stars}, crossbow_runs,
## crossbow_wins, crossbow_mode ("easy" | "normal"). Args: back (scene to return to, default "explore").

const CB := preload("res://src/core/crossbow_logic.gd")
const SafeArea := preload("res://src/core/safe_area.gd")
const Haptics := preload("res://src/core/haptics.gd")

const C_SKY := Color("a9cfe0")
const C_HILL := Color("8fae8a")
const C_GROUND := Color("b89d63")
const C_RIVER := Color("4f86b5")
const C_WALL := Color("8c6a47")
const C_WALL_DARK := Color("5e4430")
const C_PLATE := Color(0.11, 0.08, 0.07, 0.78)
const FLOAT_MAX := 10


## The drawn, touch-driven battlefield. Emits released(angle_deg, power) when a drag ends with enough pull.
class Field extends Control:
	signal released(angle: float, power: float)
	var g = null
	var active := false
	var aiming := false
	var a0 := Vector2.ZERO
	var a1 := Vector2.ZERO
	var kb_angle := 28.0
	var kb_power := 0.7
	var kb_show := false
	var shake := 0.0
	var calm := false            # reduce motion: no shake
	var hint_on := true
	var sc := 1.0
	var off := Vector2.ZERO
	var fl_txt: Array[String] = []
	var fl_pos := PackedVector2Array()
	var fl_t := PackedFloat32Array()
	var fl_col: Array[Color] = []
	var s_wave := ""
	var s_hint := ""
	var s_wall := ""
	var s_score := ""
	var s_ready := ""
	var s_string := ""
	var s_aim := ""
	var s_tap := ""
	var s_info := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		for i in FLOAT_MAX:
			fl_txt.append("")
			fl_pos.append(Vector2.ZERO)
			fl_t.append(0.0)
			fl_col.append(Color.WHITE)

	func max_pull() -> float:
		return clampf(size.x * 0.18, 110.0, 240.0)

	## Angle (deg) and power from the current drag.
	func drag_aim() -> Vector2:
		var pull := a0 - a1
		var power := clampf(pull.length() / max_pull(), 0.0, 1.0)
		var ang := rad_to_deg(atan2(pull.y, maxf(pull.x, 0.001)))
		return Vector2(clampf(ang, CB.ANGLE_MIN, CB.ANGLE_MAX), power)

	func _gui_input(e: InputEvent) -> void:
		if not active:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				aiming = true
				a0 = e.position
				a1 = e.position
				hint_on = false
				accept_event()
				queue_redraw()
			elif aiming:
				aiming = false
				var d := drag_aim()
				accept_event()
				if d.y >= CB.MIN_POWER:
					kb_angle = d.x
					kb_power = d.y
					released.emit(d.x, d.y)
				queue_redraw()
		elif e is InputEventMouseMotion and aiming:
			a1 = e.position
			accept_event()
			queue_redraw()

	func pop_text(text: String, wx: float, wy: float, col: Color) -> void:
		var k := 0
		var low := 99.0
		for i in FLOAT_MAX:
			if fl_t[i] <= 0.0:
				k = i
				break
			if fl_t[i] < low:
				low = fl_t[i]
				k = i
		fl_txt[k] = text
		fl_pos[k] = Vector2(wx, wy)
		fl_t[k] = 1.0
		fl_col[k] = col

	func tick(dt: float) -> void:
		for i in FLOAT_MAX:
			if fl_t[i] > 0.0:
				fl_t[i] -= dt
				fl_pos[i].y -= 38.0 * dt
		shake = maxf(0.0, shake - dt)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func P(x: float, y: float) -> Vector2:
		return off + Vector2(x, y) * sc

	func _txt(font: Font, text: String, p: Vector2, fsz: int, col: Color, outline: bool = false, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
		if outline:
			draw_string_outline(font, p, text, align, width, fsz, 5, Color(0.1, 0.06, 0.04, 0.9))
		draw_string(font, p, text, align, width, fsz, col)

	func _draw() -> void:
		if g == null:
			return
		sc = minf(size.x / CB.W, size.y / CB.H)
		off = Vector2((size.x - CB.W * sc) * 0.5, size.y - CB.H * sc)
		if shake > 0.0 and not calm:
			off += Vector2(sin(shake * 97.0), cos(shake * 71.0)) * 7.0 * shake * 4.0
		var font: Font = UI.FONT_STRONG
		# sky, hills, ground, river
		draw_rect(Rect2(Vector2.ZERO, size), C_SKY)
		var hills := PackedVector2Array([P(0, 404), P(0, 330), P(180, 300), P(380, 345), P(560, 290), P(780, 340), P(1000, 305), P(1000, 404)])
		draw_colored_polygon(hills, C_HILL)
		draw_rect(Rect2(P(-400, CB.GROUND_Y - 6), Vector2(1800.0 * sc, 400.0 * sc)), C_GROUND)
		draw_rect(Rect2(P(-400, 430), Vector2(1800.0 * sc, 400.0 * sc)), C_RIVER)
		for i in 5:
			var wy := 440.0 + i * 12.0
			draw_line(P(220 + i * 150, wy), P(260 + i * 150, wy), Color(1, 1, 1, 0.5), 2.0)
		# wall and archer
		draw_rect(Rect2(P(-400, 322), Vector2((400.0 + CB.WALL_X) * sc, 300.0 * sc)), C_WALL)
		for i in 4:
			draw_rect(Rect2(P(14 + i * 40, 306), Vector2(26.0 * sc, 18.0 * sc)), C_WALL)
		draw_rect(Rect2(P(CB.WALL_X - 14, 322), Vector2(14.0 * sc, 200.0 * sc)), C_WALL_DARK)
		for j in 4:
			draw_line(P(0, 360 + j * 36), P(CB.WALL_X - 14, 360 + j * 36), C_WALL_DARK, 2.0)
		var ang := kb_angle
		if aiming:
			ang = drag_aim().x
		var op := P(CB.ORIGIN.x, CB.ORIGIN.y)
		draw_rect(Rect2(op + Vector2(-9, -2) * sc, Vector2(18, 34) * sc), Color("2b3a67"))
		draw_circle(op + Vector2(0, -12) * sc, 10.0 * sc, Color("d9a679"))
		var dir := Vector2.from_angle(-deg_to_rad(ang))
		draw_line(op + Vector2(0, 8) * sc, op + dir * 36.0 * sc, Color("3b2416"), 5.0 * sc)
		draw_line(op + dir * 24.0 * sc + dir.orthogonal() * 16.0 * sc, op + dir * 24.0 * sc - dir.orthogonal() * 16.0 * sc, Color("3b2416"), 4.0 * sc)
		# enemies
		for e: Dictionary in g.en:
			if e["on"]:
				_enemy(e)
		# rocks and arrows
		for r in g.nr:
			draw_circle(P(g.rx[r], g.ry[r]), 13.0 * sc, Color("6f6a64"))
			draw_arc(P(g.rx[r], g.ry[r]), 13.0 * sc, 0.0, TAU, 14, Color("2e2a27"), 2.0)
		for i in g.na:
			var v := Vector2(g.avx[i], g.avy[i]).normalized()
			var tip := P(g.ax[i], g.ay[i])
			draw_line(tip - v * 15.0 * sc, tip, Color("3b2416"), maxf(2.0, 2.6 * sc))
			draw_circle(tip, maxf(2.0, 2.4 * sc), Color("c58a2b"))
		# aiming
		var rdy: bool = g.cd <= 0.0
		if aiming or kb_show:
			var d := drag_aim() if aiming else Vector2(kb_angle, kb_power)
			if d.y >= CB.MIN_POWER:
				var pts: PackedVector2Array = g.preview(d.x, d.y)
				for i in pts.size():
					var a := 0.95 - 0.55 * float(i) / pts.size()
					var col := Color(1, 1, 1, a) if rdy else Color(1, 1, 1, a * 0.45)
					draw_circle(P(pts[i].x, pts[i].y), (5.0 if rdy else 3.5) * sc * 1.2, col)
					if rdy:
						draw_arc(P(pts[i].x, pts[i].y), 5.5 * sc * 1.2, 0.0, TAU, 10, Color(0.15, 0.1, 0.05, 0.8), 1.5)
				_txt(font, s_info % [roundi(d.x), roundi(d.y * 100.0)], P(CB.ORIGIN.x - 60, 292), 22, Color.WHITE, true)
		if aiming:
			draw_line(a0, a1, Color(0.2, 0.1, 0.05, 0.85), 5.0)
			draw_circle(a0, 11.0, Color(1, 1, 1, 0.6))
			draw_arc(a0, 11.0, 0.0, TAU, 16, Color(0.2, 0.1, 0.05), 3.0)
			draw_circle(a1, 7.0, Color("d9a12b"))
		# crossbow cooldown ring + text
		var cl: float = g.cd_left()
		var rc := op + Vector2(0, 6) * sc
		draw_arc(rc, 36.0 * sc, 0.0, TAU, 28, Color(0, 0, 0, 0.25), 5.0)
		if rdy:
			draw_arc(rc, 36.0 * sc, 0.0, TAU, 28, Color("e8c24a"), 5.0)
		else:
			draw_arc(rc, 36.0 * sc, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cl), 28, Color("e8c24a"), 5.0)
		# floating texts
		for i in FLOAT_MAX:
			if fl_t[i] > 0.0:
				var c: Color = fl_col[i]
				c.a = minf(1.0, fl_t[i] * 2.0)
				_txt(font, fl_txt[i], P(fl_pos[i].x, fl_pos[i].y), 26, c, true, HORIZONTAL_ALIGNMENT_CENTER, 220.0 * sc)
		# HUD (screen space, not shaken)
		var pad := 12.0
		var hx := pad
		draw_rect(Rect2(Vector2(hx, pad), Vector2(300, 108)), C_PLATE)
		draw_rect(Rect2(Vector2(hx, pad), Vector2(300, 108)), Color("d9a12b"), false, 2.0)
		_txt(font, s_wave, Vector2(hx + 14, pad + 30), 24, Color("f4e6c8"))
		_txt(font, s_score, Vector2(hx + 150, pad + 30), 24, Color("f4e6c8"))
		var ratio := clampf(float(g.wall_hp) / maxf(float(g.wall_max), 1.0), 0.0, 1.0)
		draw_rect(Rect2(Vector2(hx + 14, pad + 42), Vector2(272, 22)), Color(1, 1, 1, 0.18))
		var wc := Color("5fae5a") if ratio > 0.5 else (Color("e0a82e") if ratio > 0.25 else Color("e0583a"))
		draw_rect(Rect2(Vector2(hx + 14, pad + 42), Vector2(272.0 * ratio, 22)), wc)
		draw_rect(Rect2(Vector2(hx + 14, pad + 42), Vector2(272, 22)), Color("f4e6c8"), false, 2.0)
		_txt(font, s_wall, Vector2(hx + 14, pad + 90), 22, Color("f4e6c8"))
		_txt(font, s_ready if rdy else s_string, Vector2(hx + 150, pad + 90), 20, Color("e8c24a") if rdy else Color("f4e6c8"))
		# banner and hint
		if g.phase == "banner":
			var cx := size.x * 0.5
			var by := size.y * 0.36
			draw_rect(Rect2(Vector2(cx - 380, by - 52), Vector2(760, 116)), C_PLATE)
			_txt(font, s_wave, Vector2(cx - 380, by), 44, Color("f4e6c8"), false, HORIZONTAL_ALIGNMENT_CENTER, 760.0)
			_txt(font, s_hint, Vector2(cx - 370, by + 44), 22, Color("e8c24a"), false, HORIZONTAL_ALIGNMENT_CENTER, 740.0)
		elif hint_on and g.shots == 0 and g.phase == "fight":
			var cx2 := size.x * 0.5
			var by2 := size.y - 28.0
			draw_rect(Rect2(Vector2(cx2 - 380, by2 - 34), Vector2(760, 46)), C_PLATE)
			_txt(font, s_aim, Vector2(cx2 - 380, by2), 24, Color("f4e6c8"), false, HORIZONTAL_ALIGNMENT_CENTER, 760.0)

	func _enemy(e: Dictionary) -> void:
		var t: String = e["t"]
		var w: float = e["w"] * sc
		var h: float = e["h"] * sc
		var p := P(e["x"], e["fy"])
		var flash: bool = e["fl"] > 0.0
		var skin := Color("e8b78a")
		var dark := Color("3b2416")
		var body := Color("8a3a2a")
		var hr := h * 0.14
		match t:
			"foot":
				body = Color("a4472f")
			"cav":
				body = Color("7b3d96")
			"boat":
				body = Color("2f6e86")
			"ladder":
				body = Color("c27a2c")
			"captain":
				body = Color("c23b5a")
			"tower":
				body = Color("77706a")
			"general":
				body = Color("1f2f6b")
		if flash:
			body = Color.WHITE
			skin = Color.WHITE
		match t:
			"foot", "captain", "general":
				draw_rect(Rect2(p + Vector2(-w * 0.28, -h * 0.64), Vector2(w * 0.56, h * 0.64)), body)
				draw_line(p + Vector2(-w * 0.1, 0), p + Vector2(-w * 0.1, -h * 0.3), dark, 3.0 * sc)
				draw_line(p + Vector2(w * 0.1, 0), p + Vector2(w * 0.1, -h * 0.3), dark, 3.0 * sc)
				draw_circle(p + Vector2(0, -h + hr), hr, skin)
				draw_arc(p + Vector2(0, -h + hr), hr, PI, TAU, 8, dark, 3.0 * sc)
				draw_line(p + Vector2(w * 0.42, 0), p + Vector2(w * 0.42, -h * 0.95), dark, 2.5 * sc)
				if t == "captain":
					draw_line(p + Vector2(-w * 0.5, 0), p + Vector2(-w * 0.5, -h * 1.15), dark, 2.5 * sc)
					draw_rect(Rect2(p + Vector2(-w * 0.5, -h * 1.15), Vector2(w * 0.7, h * 0.28)), Color("e0a82e"))
				elif t == "general":
					draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.1, -h - hr * 0.6), p + Vector2(w * 0.1, -h - hr * 0.6), p + Vector2(w * 0.0, -h - hr * 3.0)]), Color("d23a2a"))
					draw_line(p + Vector2(-w * 0.42, -h * 0.5), p + Vector2(-w * 0.5, 0), dark, 3.0 * sc)
			"cav":
				draw_rect(Rect2(p + Vector2(-w * 0.5, -h * 0.55), Vector2(w, h * 0.28)), Color("5e3b22") if not flash else Color.WHITE)
				for lx in [-0.42, -0.2, 0.2, 0.42]:
					draw_line(p + Vector2(w * lx, -h * 0.27), p + Vector2(w * lx, 0), dark, 3.0 * sc)
				draw_colored_polygon(PackedVector2Array([p + Vector2(w * 0.4, -h * 0.55), p + Vector2(w * 0.55, -h * 0.72), p + Vector2(w * 0.6, -h * 0.5)]), Color("5e3b22"))
				draw_rect(Rect2(p + Vector2(-w * 0.12, -h * 0.82), Vector2(w * 0.24, h * 0.3)), body)
				draw_circle(p + Vector2(-w * 0.0, -h + hr), hr, skin)
				draw_arc(p + Vector2(0, -h + hr), hr, PI, TAU, 8, dark, 3.0 * sc)
			"boat":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.5, -h * 0.4), p + Vector2(w * 0.5, -h * 0.4), p + Vector2(w * 0.34, 0), p + Vector2(-w * 0.34, 0)]), body)
				draw_line(p + Vector2(-w * 0.1, -h * 0.4), p + Vector2(-w * 0.1, -h * 0.95), dark, 3.0 * sc)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.1, -h * 0.95), p + Vector2(-w * 0.1, -h * 0.45), p + Vector2(-w * 0.42, -h * 0.5)]), Color("efe3c0"))
				draw_rect(Rect2(p + Vector2(w * 0.12, -h * 0.72), Vector2(w * 0.16, h * 0.34)), Color("a4472f"))
				draw_circle(p + Vector2(w * 0.2, -h + hr), hr, skin)
				draw_arc(p + Vector2(w * 0.2, -h + hr), hr, PI, TAU, 8, dark, 3.0 * sc)
			"ladder":
				draw_line(p + Vector2(-w * 0.3, 0), p + Vector2(-w * 0.3, -h * 0.82), body, 4.0 * sc)
				draw_line(p + Vector2(w * 0.3, 0), p + Vector2(w * 0.3, -h * 0.82), body, 4.0 * sc)
				for r in 4:
					draw_line(p + Vector2(-w * 0.3, -h * (0.15 + 0.2 * r)), p + Vector2(w * 0.3, -h * (0.15 + 0.2 * r)), body, 3.0 * sc)
				draw_rect(Rect2(p + Vector2(-w * 0.2, -h * 0.82), Vector2(w * 0.4, h * 0.1)), Color("a4472f"))
				draw_circle(p + Vector2(0, -h + hr), hr, skin)
				draw_arc(p + Vector2(0, -h + hr), hr, PI, TAU, 8, dark, 3.0 * sc)
			"tower":
				draw_line(p + Vector2(-w * 0.4, 0), p + Vector2(-w * 0.3, -h * 0.7), dark, 4.0 * sc)
				draw_line(p + Vector2(w * 0.4, 0), p + Vector2(w * 0.3, -h * 0.7), dark, 4.0 * sc)
				draw_rect(Rect2(p + Vector2(-w * 0.5, -h * 0.8), Vector2(w, h * 0.12)), body)
				draw_rect(Rect2(p + Vector2(-w * 0.45, -h * 0.9), Vector2(w * 0.22, h * 0.1)), body)
				draw_rect(Rect2(p + Vector2(w * 0.23, -h * 0.9), Vector2(w * 0.22, h * 0.1)), body)
				draw_circle(p + Vector2(0, -h + hr * 1.1), hr * 1.1, skin)
				draw_arc(p + Vector2(0, -h + hr * 1.1), hr * 1.1, PI, TAU, 8, dark, 3.0 * sc)
		if int(e["hpmax"]) > 1:
			var bw := maxf(w, 30.0 * sc)
			var top := p + Vector2(-bw * 0.5, -h - 14.0 * sc)
			draw_rect(Rect2(top, Vector2(bw, 6.0 * sc)), Color(0, 0, 0, 0.55))
			draw_rect(Rect2(top, Vector2(bw * float(e["hp"]) / float(e["hpmax"]), 6.0 * sc)), Color("e0583a"))


var args: Dictionary = {}
var g = null
var easy := true
var persist := true
var _field: Field = null
var _over: Control = null
var _hud: Control = null
var _state := "home"
var _acc := 0.0
var _seed := 0
var _up_buttons: Array[Button] = []
var _best_new := false
var _mode_btns: Array[Button] = []
var _mode_desc: Label = null


func _ready() -> void:
	Sfx.music("story")
	_show_home()


func _back() -> String:
	return str(args.get("back", "explore"))


func _clear() -> void:
	set_physics_process(false)
	_field = null
	_over = null
	_hud = null
	_up_buttons.clear()
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_state = "home"
	g = null
	Sfx.music("story")
	var content := UI.page(self, Loc.t("cb_title"), _back())
	var last: Variant = Save.get_v("crossbow_mode", "")
	if str(last) == "easy" or str(last) == "normal":
		easy = str(last) == "easy"
	else:
		easy = true   # a first game starts on easy
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 22)
	sc.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	left.add_child(UI.label(Loc.t("cb_intro"), 22, UI.INK))
	var rules := VBoxContainer.new()
	rules.add_theme_constant_override("separation", 6)
	for k in ["cb_rule1", "cb_rule2", "cb_rule3"]:
		rules.add_child(UI.label(Loc.t(k), 20, UI.INK))
	left.add_child(UI.panel(rules))
	left.add_child(UI.label(Loc.t("cb_keys"), 17, Color(UI.INK, 0.75)))
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(380, 0)
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	right.add_child(UI.label(Loc.t("cb_mode"), 22, UI.INDIGO))
	_mode_desc = UI.label("", 19, UI.INK)
	_mode_btns.clear()
	var mb := HBoxContainer.new()
	mb.add_theme_constant_override("separation", 10)
	for m in [true, false]:
		var want: bool = m
		var b := UI.button("", func(): _set_mode(want), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.add_child(b)
		_mode_btns.append(b)
	right.add_child(mb)
	right.add_child(_mode_desc)
	_set_mode(easy)
	var best: Dictionary = _map("crossbow_best")
	var stars: Dictionary = _map("crossbow_stars")
	if best.is_empty():
		right.add_child(UI.label(Loc.t("cb_best_none"), 20, UI.INDIGO))
	else:
		for m in ["easy", "normal"]:
			if best.has(m):
				right.add_child(UI.label("%s: %s" % [Loc.t("cb_mode_" + m), Loc.t("cb_best") % [int(best[m]), int(stars.get(m, 0))]], 20, UI.INDIGO))
	var go := UI.primary(UI.button(Loc.t("cb_start"), func(): start_game(int(Time.get_ticks_usec() % 1000000007), easy), Vector2(0, 72)))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(go)
	right.add_child(UI.label(Loc.t("cb_fiction"), 17, Color(UI.INK, 0.75)))
	right.add_child(UI.label(Loc.t("cb_draft"), 17, Color(UI.INK, 0.75)))
	go.grab_focus()


func _set_mode(is_easy: bool) -> void:
	easy = is_easy
	if _mode_btns.size() < 2:
		return
	var names := [Loc.t("cb_mode_easy"), Loc.t("cb_mode_normal")]
	for i in 2:
		var on: bool = (i == 0) == easy
		_mode_btns[i].text = names[i] + ("  " + Loc.t("cb_picked") if on else "")
		_mode_btns[i].modulate = Color(1.0, 0.85, 0.35) if on else Color.WHITE
	_mode_desc.text = Loc.t("cb_mode_easy_d") if easy else Loc.t("cb_mode_normal_d")


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) a battle with this seed. Used by the home button, "Play again" and the tests.
func start_game(seed_: int, easy_: bool) -> void:
	_clear()
	easy = easy_
	_seed = seed_
	_acc = 0.0
	_best_new = false
	g = CB.new()
	g.setup(seed_, easy_)
	_field = Field.new()
	UI.full(_field)
	_field.g = g
	_field.calm = UI.ACCESS.reduce_motion() or bool(Save.get_v("low_fx", false))
	_field.s_aim = Loc.t("cb_aim_hint")
	_field.s_ready = Loc.t("cb_ready")
	_field.s_string = Loc.t("cb_string")
	_field.s_info = Loc.t("cb_aim_info")
	_field.released.connect(_on_release)
	add_child(_field)
	_over = Control.new()
	UI.full(_over)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	_build_hud()
	Sfx.music("battle")
	g.start()
	_state = "play"
	_field.active = true
	_labels()
	_field.queue_redraw()
	_field.grab_focus()
	set_physics_process(true)


func restart() -> void:
	start_game(int(Time.get_ticks_usec() % 1000000007), easy)


func _build_hud() -> void:
	var ins := SafeArea.insets()
	var m := MarginContainer.new()
	UI.full(m)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 12 + int(ins.x))
	m.add_theme_constant_override("margin_right", 12 + int(ins.z))
	m.add_theme_constant_override("margin_top", 10 + int(ins.y))
	m.add_theme_constant_override("margin_bottom", 10)
	add_child(m)
	_hud = m
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.size_flags_horizontal = Control.SIZE_SHRINK_END
	hb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	m.add_child(hb)
	for spec in [["cb_pause", _pause], ["cb_restart", restart], ["cb_quit", _quit]]:
		var b := UI.button(Loc.t(spec[0]), spec[1], Vector2(0, 56))
		b.focus_mode = Control.FOCUS_NONE
		hb.add_child(b)


func _quit() -> void:
	set_physics_process(false)
	Fx.goto(_back())


func _labels() -> void:
	if g == null or _field == null:
		return
	var w: int = clampi(g.wave, 1, CB.WAVES)
	_field.s_wave = Loc.t("cb_wave") % [w, CB.WAVES]
	_field.s_hint = Loc.t("cb_wave_hint_" + str(w))
	_field.s_wall = Loc.t("cb_wall") % [g.wall_hp, g.wall_max]
	_field.s_score = Loc.t("cb_score") % g.score


func _physics_process(delta: float) -> void:
	if g == null or _state != "play":
		return
	_acc += delta
	var n := 0
	while _acc >= CB.STEP and n < 3:
		_acc -= CB.STEP
		g.step(CB.STEP)
		n += 1
		if g.phase == "upgrade" or g.finished():
			break
	if _acc > CB.STEP * 3.0:
		_acc = 0.0
	if n == 0:
		return
	_field.tick(n * CB.STEP)
	_handle_events()
	_labels()
	_field.queue_redraw()


func _handle_events() -> void:
	var evs: Array = g.events.duplicate()
	g.events.clear()
	var end := ""
	for ev: Array in evs:
		var x: float = ev[1]
		var y: float = ev[2]
		var v: int = ev[3]
		match str(ev[0]):
			"shoot":
				Sfx.play("shoot", 0.8)
			"hit":
				Sfx.play("hit", 0.55)
			"head":
				Sfx.play("hit", 0.9, 1.35)
				_field.pop_text(Loc.t("cb_pop_head") % v, x, y - 16.0, Color("ffd24a"))
			"kill":
				if v >= 25:
					_field.pop_text(Loc.t("cb_pop_kill") % v, x, y - 24.0, Color.WHITE)
			"boss":
				Sfx.play("horn", 0.9)
				_field.pop_text(Loc.t("cb_pop_boss") % v, x, y - 34.0, Color("ffd24a"))
			"rout":
				Sfx.play("horn", 1.0, 0.8)
				_field.pop_text(Loc.t("cb_pop_rout"), 560.0, 200.0, Color("ffd24a"))
			"wall":
				Sfx.play("hurt", 0.9)
				Haptics.hit()
				_field.shake = 0.25
				_field.pop_text(Loc.t("cb_pop_wall") % v, minf(x, 330.0) + 40.0, 300.0, Color("ff7a5a"))
			"boom":
				Sfx.play("boom", 0.8)
			"throw":
				Sfx.play("swing", 0.7)
			"crack":
				Sfx.play("crack", 0.9)
				_field.pop_text(Loc.t("cb_pop_rock") % v, x, y - 10.0, Color("ffd24a"))
			"splash":
				Sfx.play("splash", 0.7)
				_field.pop_text(Loc.t("cb_pop_splash"), x, 440.0, Color.WHITE)
			"strung":
				Sfx.play("click", 0.35, 1.5)
			"wave":
				if v > 1:
					Sfx.play("horn", 0.7)
			"clear":
				end = "upgrade"
			"win":
				end = "won"
			"lose":
				end = "lost"
	if end == "upgrade":
		_show_upgrade()
	elif end == "won" or end == "lost":
		_finish()


func _on_release(angle: float, power: float) -> void:
	if _state != "play" or g == null:
		return
	if g.fire(angle, power) == 0:
		if g.cd > 0.0:
			_field.pop_text(Loc.t("cb_wait"), 140.0, 270.0, Color("e8c24a"))
			Sfx.play("bad", 0.4)
		return
	Haptics.tap()


## For tests: shoot without a drag.
func debug_shoot(angle: float, power: float) -> int:
	return g.fire(angle, power) if g != null else 0


## For tests: end the battle as won / lost and show the result.
func debug_finish(won: bool) -> void:
	if g == null:
		return
	persist = false
	g.phase = "won" if won else "lost"
	_finish()


# ---- pause ---------------------------------------------------------------------------------------

func _pause() -> void:
	if _state != "play":
		return
	_state = "pause"
	set_physics_process(false)
	_field.active = false
	_field.aiming = false
	var vb := _overlay(false)
	vb.add_child(UI.label(Loc.t("cb_paused"), 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("cb_keys"), 18, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	var res := UI.primary(UI.button(Loc.t("cb_resume"), _resume, Vector2(0, 64)))
	vb.add_child(res)
	vb.add_child(UI.button(Loc.t("cb_restart"), restart, Vector2(0, 60)))
	vb.add_child(UI.button(Loc.t("cb_quit"), _quit, Vector2(0, 60)))
	res.grab_focus()


func _resume() -> void:
	if _state != "pause":
		return
	_close_overlay()
	_state = "play"
	_acc = 0.0
	_field.active = true
	_field.grab_focus()
	set_physics_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _state == "play":
		_pause()


func _close_overlay() -> void:
	if _over == null:
		return
	for ch in _over.get_children():
		_over.remove_child(ch)
		ch.queue_free()
	_up_buttons.clear()


## Dim the field and return the VBox of a centred panel. Leaves the top bar (pause / restart / exit) free.
func _overlay(wide: bool) -> VBoxContainer:
	_close_overlay()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	UI.full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_over.add_child(dim)
	var m := MarginContainer.new()
	UI.full(m)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_top", 76)
	m.add_theme_constant_override("margin_bottom", 14)
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	_over.add_child(m)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(c)
	var pn := UI.panel()
	pn.custom_minimum_size = Vector2(900 if wide else 520, 0)
	c.add_child(pn)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pn.add_child(vb)
	return vb


# ---- upgrade between waves -----------------------------------------------------------------------

func _show_upgrade() -> void:
	_state = "upgrade"
	set_physics_process(false)
	_field.active = false
	_field.aiming = false
	_field.queue_redraw()
	Sfx.play("good")
	var vb := _overlay(true)
	vb.add_child(UI.label(Loc.t("cb_up_title"), 32, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("cb_up_sub") % g.wave, 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	var i := 0
	for id: String in g.offers:
		var uid := id
		var b := UI.button("%d. %s\n%s" % [i + 1, Loc.t("cb_up_" + id), Loc.t("cb_up_" + id + "_d")], func(): _pick(uid), Vector2(0, 150))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		_up_buttons.append(b)
		i += 1
	vb.add_child(UI.label(Loc.t("cb_up_now") % [g.volley, g.pierce, g.cd_len, g.wall_hp, g.wall_max], 18, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	if not _up_buttons.is_empty():
		_up_buttons[0].grab_focus()


func _pick(id: String) -> void:
	if _state != "upgrade" or g == null:
		return
	if not g.choose_upgrade(id):
		return
	Sfx.play("upgrade")
	_close_overlay()
	_state = "play"
	_acc = 0.0
	_field.active = true
	_field.grab_focus()
	_labels()
	_field.queue_redraw()
	set_physics_process(true)


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_state = "result"
	set_physics_process(false)
	_field.active = false
	_field.aiming = false
	var res: Dictionary = g.result()
	var key := "easy" if easy else "normal"
	_best_new = false
	if persist:
		var best := _map("crossbow_best").duplicate()
		var stars := _map("crossbow_stars").duplicate()
		if int(res["score"]) > int(best.get(key, 0)):
			best[key] = int(res["score"])
			_best_new = true
		if int(res["stars"]) > int(stars.get(key, 0)):
			stars[key] = int(res["stars"])
		Save.set_v("crossbow_best", best)
		Save.set_v("crossbow_stars", stars)
		Save.set_v("crossbow_mode", key)
		Save.set_v("crossbow_runs", int(Save.get_v("crossbow_runs", 0)) + 1)
		if bool(res["won"]):
			Save.set_v("crossbow_wins", int(Save.get_v("crossbow_wins", 0)) + 1)
		Save.save()
	_labels()
	_field.queue_redraw()
	Sfx.play("win" if res["won"] else "lose")
	var vb := _overlay(true)
	vb.add_child(UI.label(Loc.t("cb_win") if res["won"] else Loc.t("cb_lose"), 36, UI.GREEN if res["won"] else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("cb_win_sub") if res["won"] else Loc.t("cb_lose_sub") % int(res["wave"]), 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var sr := HBoxContainer.new()
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_theme_constant_override("separation", 14)
	sr.add_child(UI.stars(int(res["stars"]), 34.0))
	sr.add_child(UI.label(Loc.t("cb_stars") % int(res["stars"]), 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER, false))
	sr.add_child(UI.label(Loc.t("cb_result_score") % int(res["score"]) + ("  " + Loc.t("cb_new_best") if _best_new else ""), 24, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER, false))
	vb.add_child(sr)
	var acc := roundi(100.0 * float(res["hits"]) / maxf(float(res["arrows"]), 1.0))
	vb.add_child(UI.label(Loc.t("cb_stats") % [int(res["kills"]), int(res["heads"]), acc, int(res["wall"]), int(res["wall_max"])], 17, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	var sv := ScrollContainer.new()
	sv.custom_minimum_size = Vector2(0, 190)
	sv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sv)
	var fb := VBoxContainer.new()
	fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fb.add_theme_constant_override("separation", 8)
	sv.add_child(fb)
	fb.add_child(UI.label(Loc.t("cb_learned"), 22, UI.INDIGO))
	for f: Dictionary in _facts_for(bool(res["won"])):
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 4)
		card.add_child(UI.label(Loc.t("cb_kind_" + str(f["kind"])), 19, UI.INDIGO if str(f["kind"]) == "legend" else UI.GREEN))
		card.add_child(UI.label(Loc.pick(f), 20, UI.INK))
		if Loc.bilingual:
			card.add_child(UI.label(Loc.pick(f, Loc.other()), 16, Color(UI.INK, 0.65)))
		card.add_child(UI.label(Loc.t("cb_sources") % str(f.get("source", "")), 14, Color(UI.INK, 0.65)))
		fb.add_child(UI.panel(card))
	fb.add_child(UI.label(Loc.t("cb_draft"), 15, Color(UI.INK, 0.65)))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("cb_restart"), restart, Vector2(220, 64)))
	hb.add_child(again)
	hb.add_child(UI.button(Loc.t("cb_menu"), func(): _show_home(), Vector2(220, 64)))
	hb.add_child(UI.button(Loc.t("cb_quit"), _quit, Vector2(180, 64)))
	again.grab_focus()


## Two cards: one archaeological fact picked with the seed, then a legend (or the disputed history note).
func _facts_for(won: bool) -> Array:
	var all: Array = CB.facts()
	var trues: Array = []
	var by_id := {}
	for f: Dictionary in all:
		by_id[str(f.get("id", ""))] = f
		if str(f.get("kind", "")) == "true":
			trues.append(f)
	var out: Array = []
	if not trues.is_empty():
		out.append(trues[_seed % trues.size()])
	var second := "kimquy" if won else "mychau"
	if won and _seed % 2 == 1:
		second = "trieuda"
	if by_id.has(second):
		out.append(by_id[second])
	return out


# ---- keyboard ------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed:
		return
	var k := (e as InputEventKey).keycode
	if _state == "upgrade" and not e.echo:
		var n := -1
		if k >= KEY_1 and k <= KEY_3:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_3:
			n = k - KEY_KP_1
		if n >= 0 and n < g.offers.size():
			_pick(str(g.offers[n]))
			get_viewport().set_input_as_handled()
		return
	if k == KEY_ESCAPE or k == KEY_P:
		if e.echo:
			return
		if _state == "play":
			_pause()
			get_viewport().set_input_as_handled()
		elif _state == "pause":
			_resume()
			get_viewport().set_input_as_handled()
		return
	if _state != "play" or _field == null:
		return
	var used := true
	match k:
		KEY_UP, KEY_W:
			_field.kb_angle = minf(CB.ANGLE_MAX, _field.kb_angle + 2.0)
		KEY_DOWN, KEY_S:
			_field.kb_angle = maxf(CB.ANGLE_MIN, _field.kb_angle - 2.0)
		KEY_RIGHT, KEY_D:
			_field.kb_power = minf(1.0, _field.kb_power + 0.05)
		KEY_LEFT, KEY_A:
			_field.kb_power = maxf(CB.MIN_POWER, _field.kb_power - 0.05)
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if not e.echo:
				_on_release(_field.kb_angle, _field.kb_power)
		_:
			used = false
	if used:
		_field.kb_show = true
		_field.hint_on = false
		_field.queue_redraw()
		get_viewport().set_input_as_handled()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return _state != "play"
