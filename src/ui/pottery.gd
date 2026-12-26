extends Control
## "Nan gom" (pottery wheel): shape a vase on a wheel to match a faint pattern, pick a glaze and a design, fire the kiln.
## Home = mode (easy / normal) + 5 orders + the pottery shelf. Steps: shape -> glaze + pattern -> kiln (stop the heat bar in the
## green zone) -> result with the "You just learned" facts. Finished vases (>= 1 star) go on the shelf (up to 12).
## One drawn Control per step (_draw only, redrawn on input / on the 20 Hz kiln Timer); no _process.
## Header, plaque, order card and result card: game_shell.gd.
## Logic: src/core/pottery_logic.gd. Data: src/data/pottery.json (AI draft, needs a teacher's review).
## Save keys: pot_stars {"n_t1": 0-3, "e_t1": ...}, pot_best {same keys: score}, pot_easy (bool), pot_shelf [ {tpl, pts[12], glaze, pat, score, stars} ].
## Args: back (scene to return to, default "explore"), order (int: open that order directly), easy (bool).

const PL := preload("res://src/core/pottery_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const TICK := 0.05
const CLAY := Color("c98f62")
const C_PAPER := Color(0.96, 0.9, 0.78)
const C_WOOD := Color("7a5230")
const C_INK := Color("3b2416")
const C_GOLD := Color("d9a12b")


## Drawing helpers shared by the wheel and the shelf.
class Paint extends RefCounted:
	static func geom(area: Rect2, wheel: bool) -> Dictionary:
		var pad := 22.0 if wheel else 4.0
		var sc := maxf(0.2, minf(area.size.x / 210.0, (area.size.y - pad - 4.0) / 205.0))
		return {"sc": sc, "cx": area.position.x + area.size.x * 0.5, "by": area.end.y - pad}

	static func side(g: Dictionary, pts: Array, sgn: float) -> PackedVector2Array:
		var pr := PL.profile(pts)
		var n := pr.size()
		var out := PackedVector2Array()
		var sc: float = g["sc"]
		for i in n:
			out.append(Vector2(float(g["cx"]) + sgn * pr[i] * sc, float(g["by"]) - 200.0 * sc * i / (n - 1)))
		return out

	static func ghost(ci: CanvasItem, g: Dictionary, pts: Array, a: float) -> void:
		var col := Color(0.15, 0.25, 0.6, a)
		var l := side(g, pts, -1.0)
		var r := side(g, pts, 1.0)
		ci.draw_polyline(l, col, 3.0)
		ci.draw_polyline(r, col, 3.0)
		ci.draw_line(l[l.size() - 1], r[r.size() - 1], col, 3.0)

	static func vessel(ci: CanvasItem, area: Rect2, pts: Array, col: Color, ink: Color, pat: String, wheel: bool, shine: bool = true) -> void:
		var g := geom(area, wheel)
		var sc: float = g["sc"]
		var cx: float = g["cx"]
		var by: float = g["by"]
		if wheel:
			var ell := PackedVector2Array()
			for k in 28:
				var an := TAU * k / 28.0
				ell.append(Vector2(cx + cos(an) * 112.0 * sc, by + 8.0 + sin(an) * 9.0))
			ci.draw_colored_polygon(ell, C_WOOD)
			ci.draw_rect(Rect2(cx - 112.0 * sc, by + 8.0, 224.0 * sc, 6.0), C_WOOD.darkened(0.3))
		var l := side(g, pts, -1.0)
		var r := side(g, pts, 1.0)
		var poly := PackedVector2Array()
		poly.append_array(l)
		for i in range(r.size() - 1, -1, -1):
			poly.append(r[i])
		ci.draw_colored_polygon(poly, col)
		if shine:
			var hl := PackedVector2Array()
			for i in l.size():
				hl.append(Vector2(lerpf(cx, l[i].x, 0.62), l[i].y))
			ci.draw_polyline(hl, col.lightened(0.3), 3.0)
		var outl := poly.duplicate()
		outl.append(poly[0])
		ci.draw_polyline(outl, C_INK, 2.0)
		# the mouth: a flat ellipse on top
		var top_r: float = (r[r.size() - 1].x - l[l.size() - 1].x) * 0.5
		var ty: float = l[l.size() - 1].y
		var mouth := PackedVector2Array()
		for k in 20:
			var an2 := TAU * k / 20.0
			mouth.append(Vector2(cx + cos(an2) * top_r, ty + sin(an2) * maxf(top_r * 0.22, 2.5)))
		ci.draw_colored_polygon(mouth, col.darkened(0.35))
		mouth.append(mouth[0])
		ci.draw_polyline(mouth, C_INK, 1.5)
		if pat != "":
			_pattern(ci, g, pts, ink, pat)

	static func _pattern(ci: CanvasItem, g: Dictionary, pts: Array, ink: Color, pat: String) -> void:
		var sc: float = g["sc"]
		var cx: float = g["cx"]
		var by: float = g["by"]
		var pr := PL.profile(pts)
		var n := pr.size()
		var ic := 8
		for i in range(8, n - 8):
			if pr[i] > pr[ic]:
				ic = i
		var hh := 14.0 * sc
		var k := int(ceil(hh / (200.0 * sc) * (n - 1))) + 1
		var mn := 999.0
		for i in range(maxi(ic - k, 0), mini(ic + k, n - 1) + 1):
			mn = minf(mn, pr[i])
		var hw := mn * sc * 0.78
		var yc := by - 200.0 * sc * ic / (n - 1)
		match pat:
			"wave":
				for row in 2:
					var pl := PackedVector2Array()
					var y0 := yc + (row - 0.5) * hh * 1.1
					for j in 25:
						var x := -hw + 2.0 * hw * j / 24.0
						pl.append(Vector2(cx + x, y0 + sin(x / hw * PI * 3.0) * hh * 0.4))
					ci.draw_polyline(pl, ink, 3.0)
			"lotus":
				var base := Vector2(cx, yc + hh * 0.9)
				for ang in [-56.0, -28.0, 0.0, 28.0, 56.0]:
					var a: float = deg_to_rad(ang)
					var ln := hh * (1.9 if absf(ang) < 30.0 else 1.5)
					var d := Vector2(sin(a), -cos(a))
					var pe := Vector2(-d.y, d.x)
					ci.draw_colored_polygon(PackedVector2Array([base, base + d * ln * 0.5 + pe * ln * 0.24, base + d * ln, base + d * ln * 0.5 - pe * ln * 0.24]), ink)
			"dragon":
				var pl2 := PackedVector2Array()
				for j in 21:
					var x2 := -hw + 1.7 * hw * j / 20.0
					pl2.append(Vector2(cx + x2, yc + sin(x2 / hw * PI * 2.0) * hh * 0.75))
				ci.draw_polyline(pl2, ink, 4.0)
				var head := pl2[pl2.size() - 1]
				ci.draw_circle(head, hh * 0.38, ink)
				ci.draw_line(head + Vector2(-2, -hh * 0.3), head + Vector2(-hh * 0.4, -hh * 0.8), ink, 2.0)
				ci.draw_line(head + Vector2(2, -hh * 0.3), head + Vector2(hh * 0.3, -hh * 0.85), ink, 2.0)
				for j in 4:
					ci.draw_circle(Vector2(cx - hw * 0.8 + j * hw * 0.42, yc + hh * (0.9 if j % 2 == 0 else -0.9)), maxf(hh * 0.12, 1.5), ink)
			"drum":
				var c := Vector2(cx, yc)
				var rr := minf(hh * 1.3, hw * 0.9)
				var star := PackedVector2Array()
				for j in 16:
					var an3 := TAU * j / 16.0 - PI * 0.5
					star.append(c + Vector2(cos(an3), sin(an3)) * rr * (1.0 if j % 2 == 0 else 0.45))
				ci.draw_colored_polygon(star, ink)
				ci.draw_arc(c, rr * 1.12, 0.0, TAU, 28, ink, 2.0)
				ci.draw_arc(c, rr * 1.35, 0.0, TAU, 32, ink, 1.5)
			"chrys":
				var zz := PackedVector2Array()
				for j in 11:
					zz.append(Vector2(cx - hw + 2.0 * hw * j / 10.0, yc + (hh * 0.5 if j % 2 == 0 else -hh * 0.5)))
				ci.draw_polyline(zz, ink, 2.0)
				for j in 5:
					var fc := Vector2(cx - hw * 0.8 + j * hw * 0.4, yc)
					for p in 6:
						var an4 := TAU * p / 6.0
						ci.draw_circle(fc + Vector2(cos(an4), sin(an4)) * hh * 0.4, maxf(hh * 0.22, 1.8), ink)
					ci.draw_circle(fc, maxf(hh * 0.2, 1.8), C_GOLD)


## The wheel: draws the vase (and the faint pattern); a drag edits the outline; in the kiln step it also draws the heat bar.
class Stage extends Control:
	signal edited(idx: int, r: int)
	signal pressed_down()
	var pts: Array = []
	var target: Array = []
	var ghost_a := 0.4
	var editable := false
	var sel := 5
	var body := CLAY
	var ink := Color.TRANSPARENT
	var pat := ""
	var glow := 1.0
	var fire: Dictionary = {}
	var _drag := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(220, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _area() -> Rect2:
		return Rect2(6, 6, size.x - 12 - (84.0 if not fire.is_empty() else 0.0), size.y - 12)

	func _pointer(p: Vector2) -> void:
		var g := Paint.geom(_area(), true)
		var sc: float = g["sc"]
		var f := (float(g["by"]) - p.y) / (200.0 * sc)
		var idx := PL.idx_for_frac(f)
		edited.emit(idx, roundi(absf(p.x - float(g["cx"])) / sc))

	func _gui_input(e: InputEvent) -> void:
		if not editable:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				grab_focus()
				pressed_down.emit()
				_pointer(e.position)
			accept_event()
		elif e is InputEventMouseMotion and _drag:
			_pointer(e.position)
			accept_event()
		elif e is InputEventKey and e.pressed:
			if e.is_action("ui_up"):
				sel = mini(sel + 1, PL.N - 1)
			elif e.is_action("ui_down"):
				sel = maxi(sel - 1, 0)
			elif e.is_action("ui_left") or e.is_action("ui_right"):
				pressed_down.emit()
				var d := (-2 if e.is_action("ui_left") else 2) * (1 if not e.echo else 2)
				edited.emit(sel, int(pts[sel]) + d)
			else:
				return
			queue_redraw()
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), C_PAPER)
		var area := _area()
		var g := Paint.geom(area, true)
		if not target.is_empty():
			Paint.ghost(self, g, target, ghost_a)
		if pts.size() == PL.N:
			Paint.vessel(self, area, pts, CLAY.lerp(body, glow), ink if glow > 0.6 else Color.TRANSPARENT, pat if glow > 0.6 else "", true)
		if editable and pts.size() == PL.N:
			var sc: float = g["sc"]
			for i in PL.N:
				var y: float = float(g["by"]) - 200.0 * sc * i / (PL.N - 1)
				var x: float = float(g["cx"]) + float(pts[i]) * sc
				if i == sel:
					draw_line(Vector2(float(g["cx"]) - float(pts[i]) * sc, y), Vector2(x, y), Color(C_GOLD, 0.8), 2.0)
					draw_circle(Vector2(x, y), 11.0, C_GOLD)
				draw_circle(Vector2(x, y), 7.0, Color.WHITE)
				draw_arc(Vector2(x, y), 7.0, 0.0, TAU, 14, C_INK, 2.0)
		if not fire.is_empty():
			_draw_heat()
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), C_GOLD, false, 4.0)

	func _draw_heat() -> void:
		var f := get_theme_default_font()
		var x0 := size.x - 40.0
		var top := 28.0
		var bot := size.y - 28.0
		var hgt := bot - top
		draw_rect(Rect2(x0, top, 26, hgt), Color(0.85, 0.82, 0.74))
		var y_lo := bot - hgt * float(fire["lo"]) / 100.0
		var y_hi := bot - hgt * float(fire["hi"]) / 100.0
		draw_rect(Rect2(x0, y_hi, 26, y_lo - y_hi), Color(0.42, 0.7, 0.35))
		var y_c0 := bot - hgt * float(int(fire["c"]) + int(fire["pw"])) / 100.0
		var y_c1 := bot - hgt * float(int(fire["c"]) - int(fire["pw"])) / 100.0
		draw_rect(Rect2(x0, y_c0, 26, y_c1 - y_c0), Color(0.2, 0.5, 0.25))
		draw_rect(Rect2(x0, y_hi, 26, y_lo - y_hi), C_INK, false, 3.0)
		draw_rect(Rect2(x0, top, 26, hgt), C_INK, false, 2.0)
		# a check sign beside the good zone: the zone is not marked by colour alone
		var yc := (y_lo + y_hi) * 0.5
		draw_polyline(PackedVector2Array([Vector2(x0 - 22, yc), Vector2(x0 - 15, yc + 7), Vector2(x0 - 4, yc - 8)]), Color(0.15, 0.4, 0.15), 3.0)
		var hy := bot - hgt * float(fire["heat"]) / 100.0
		draw_line(Vector2(x0 - 8, hy), Vector2(x0 + 34, hy), Color(0.75, 0.1, 0.1), 4.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - 22, hy - 8), Vector2(x0 - 22, hy + 8), Vector2(x0 - 8, hy)]), Color(0.75, 0.1, 0.1))
		draw_string(f, Vector2(x0 - 30, top - 8), str(fire.get("hot", "")), HORIZONTAL_ALIGNMENT_LEFT, 70, 16, C_INK)
		draw_string(f, Vector2(x0 - 30, bot + 20), str(fire.get("cold", "")), HORIZONTAL_ALIGNMENT_LEFT, 70, 16, C_INK)


## The pottery shelf: up to 12 vases on 3 planks of 4. Emits picked(i).
class Shelf extends Control:
	signal picked(i: int)
	var items: Array = []
	var sel := -1

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(260, 160)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _cell(i: int) -> Rect2:
		var cw := size.x / 4.0
		var ch := size.y / 3.0
		return Rect2((i % 4) * cw, (i / 4) * ch, cw, ch)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			for i in items.size():
				if _cell(i).has_point(e.position):
					sel = i
					picked.emit(i)
					queue_redraw()
					grab_focus()
					accept_event()
					return
		elif e is InputEventKey and e.pressed and not items.is_empty():
			var ns := maxi(sel, 0)
			if e.is_action("ui_left"):
				ns -= 1
			elif e.is_action("ui_right"):
				ns += 1
			elif e.is_action("ui_up"):
				ns -= 4
			elif e.is_action("ui_down"):
				ns += 4
			else:
				return
			ns = clampi(ns, 0, items.size() - 1)
			sel = ns
			picked.emit(ns)
			queue_redraw()
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), C_PAPER)
		for row in 3:
			draw_rect(Rect2(0, (row + 1) * size.y / 3.0 - 8, size.x, 8), C_WOOD)
		for i in items.size():
			var it: Dictionary = items[i]
			var g := PL.glaze(str(it["glaze"]))
			var r := _cell(i)
			Paint.vessel(self, Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, r.size.y - 14), it["pts"], Color(str(g["body"])), Color(str(g["ink"])), str(it["pat"]), false, false)
			if i == sel:
				draw_rect(r.grow(-2), C_GOLD, false, 4.0)
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), C_GOLD, false, 3.0)


var args: Dictionary = {}
var easy := false
var li := -1
var pts: Array = []
var glaze_id := ""
var pat_id := ""
var res: Dictionary = {}
var _undo: Array = []
var _body: VBoxContainer
var _page: VBoxContainer
var _plaque_on := true
var _match_lbl: Label
var _stars_lbl: Label
var _shape_stars := 0
var _stage: Stage
var _timer: Timer
var _hud: Label
var _hud_text := ""
var _fire_btn: Button
var _fire_on := false
var _ft := 0
var _glaze_btns: Dictionary = {}
var _pat_btns: Dictionary = {}
var _shelf_ctl: Shelf
var _shelf_info: Label
var _shelf_del: Button
var _step := "home"


func _ready() -> void:
	Sfx.music("story")
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("pot_easy", false))
	var content := Shell.open(self, Loc.t("pot_title"), str(args.get("back", "explore")), {
		"help": [Loc.t("pot_intro"), Loc.t("pot_intro2"), Loc.t("pot_fire_hint")], "on_help": _on_help})
	_page = content
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if PL.count() == 0:
		_body.add_child(UI.label(Loc.t("pot_empty"), 26, UI.RED))
		return
	if args.has("order"):
		open_order(int(args["order"]))
	else:
		_show_home()


func _clear() -> void:
	_timer.stop()
	_fire_on = false
	_stage = null
	_hud = null
	_fire_btn = null
	_shelf_ctl = null
	_shelf_info = null
	_shelf_del = null
	_glaze_btns = {}
	_pat_btns = {}
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## The plaque belongs to a round; a list or a card to read has none.
func _readouts(on: bool) -> void:
	if on != _plaque_on:
		_plaque_on = on
		_page.get_meta("shell").on_card(-1 if on else 1)


## The fire waits while the rules are open.
func _on_help(open: bool) -> void:
	if open:
		_timer.stop()
	elif _fire_on:
		_timer.start()


func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _shelf() -> Array:
	return PL.sanitize_shelf(Save.get_v("pot_shelf", []))


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("pot_stars").get(PL.key(i, mode_easy), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("pot_best").get(PL.key(i, mode_easy), 0))


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_step = "home"
	var list := VBoxContainer.new()
	# fixed width: words that wrap by the scrollbar's coming and going would make the card resize for ever
	list.custom_minimum_size.x = 612
	list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	list.add_theme_constant_override("separation", UI.S3)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", UI.S3)
	list.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var mb := UI.button(Loc.t("pot_mode_easy" if mode_easy else "pot_mode_normal"), func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.size_flags_stretch_ratio = 2.2 if mode_easy else 1.0
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mrow.add_child(UI.selected(mb, easy == mode_easy))
	var n := PL.count()
	var done := 0
	var total := 0
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	list.add_child(grid)
	var first: Button = null
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			done += 1
		var b := _order_button(i)
		grid.add_child(b)
		if first == null:
			first = b
	var sb := UI.button(Loc.t("pot_shelf_btn") % [_shelf().size(), PL.SHELF_MAX], _show_shelf, Vector2(0, 60))
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(grid if n % 2 == 1 else list).add_child(UI.tone(sb, "gold"))
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	Shell.intro(_body, {"lead": Loc.t("pot_progress") % [done, n, total], "steps": Shell.steps([Loc.t("pot_intro")]), "extra": room,
		"wide": true, "note": Loc.t("pot_draft"), "seal": "best" if total >= n * 3 else ("good" if done >= n else "")})
	if first:
		first.grab_focus()


## One order: the vase to make, its name, what the customer wants, stars won.
func _order_button(i: int) -> Button:
	var t: Dictionary = PL.templates()[i]
	var played := _map("pot_stars").has(PL.key(i, easy))
	var tail := (Loc.t("pot_order_stars") % [stars_of(i, easy), best_of(i, easy)]) if played else Loc.t("pot_order_new")
	var b := UI.button("", func(): open_order(i), Vector2(260, 112))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("tip", "%s (%s)\n%s" % [Loc.t("pot_order_btn") % [i + 1, Loc.pick(t["name"])], tail, Loc.pick(t["wish"])])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(72, 84)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.draw.connect(func(): Paint.vessel(pic, Rect2(Vector2.ZERO, pic.size), PL.tpl_pts(i), CLAY, C_INK, "", false))
	row.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", UI.S1)
	row.add_child(words)
	words.add_child(UI.heading(Loc.pick(t["name"]), UI.T_BODY, UI.INK))
	words.add_child(UI.label(Loc.pick(t["wish"]), UI.T_MICRO, UI.INK_SOFT))
	var won := UI.stars(stars_of(i, easy), 20.0)
	won.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(won)
	var box := MarginContainer.new()
	UI.full(box)
	for side: Array in [["left", 14], ["right", 14], ["top", 8], ["bottom", 12]]:
		box.add_theme_constant_override("margin_" + str(side[0]), side[1])
	box.add_child(row)
	b.add_child(box)
	_let_through(box)
	box.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(112.0, box.get_combined_minimum_size().y))
	return b


## The button under the words takes the press.
func _let_through(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_let_through(c)


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("pot_easy", easy)
	_show_home()


# ---- step 1: shape -------------------------------------------------------------------------------

func open_order(i: int) -> void:
	if i < 0 or i >= PL.count():
		_show_home()
		return
	li = i
	pts = PL.start_pts()
	_undo = []
	glaze_id = str(PL.glazes()[0]["id"])
	pat_id = str(PL.patterns()[0]["id"])
	_build_shape()


func _side() -> VBoxContainer:
	var row: HBoxContainer = _body.get_node("Row")
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(220, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func _frame(head_key: String) -> void:
	_clear()
	_readouts(true)
	_hud = UI.heading(Loc.t(head_key), UI.T_H3)
	_hud_text = ""
	_body.add_child(_hud)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_stage = Stage.new()
	row.add_child(_stage)


func _build_shape() -> void:
	_step = "shape"
	_match_lbl = Shell.stat(_page, "match")
	_stars_lbl = Shell.stat(_page, "stars", "star", 36)
	_shape_stars = 3   # only a rise from here on is cheered
	_frame("pot_shape_head")
	_stage.pts = pts
	_stage.target = PL.tpl_pts(li)
	_stage.ghost_a = 0.6 if easy else 0.4
	_stage.editable = true
	_stage.glow = 0.0
	_stage.edited.connect(edit)
	_stage.pressed_down.connect(_push_undo)
	var side := _side()
	side.add_child(UI.label(Loc.pick(PL.templates()[li]["name"]), 22, UI.INDIGO))
	side.add_child(UI.label(Loc.t("pot_shape_tip"), 17, Color(UI.INK, 0.85)))
	side.add_child(UI.button(Loc.t("pot_btn_smooth"), smooth, Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("pot_btn_undo"), undo_last, Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("pot_btn_reset"), reset_shape, Vector2(0, 56)))
	side.add_child(UI.primary(UI.button(Loc.t("pot_btn_next"), to_deco, Vector2(0, 56))))
	side.add_child(UI.button(Loc.t("pot_home"), _show_home, Vector2(0, 56)))
	_refresh_hud()
	_stage.grab_focus()


func _push_undo() -> void:
	_undo.append(pts.duplicate())
	if _undo.size() > 30:
		_undo.remove_at(0)


## The pointer / keys set point idx to radius r (the logic clamps and, in easy mode, snaps).
func edit(idx: int, r: int) -> void:
	if _step != "shape":
		return
	pts = PL.set_point(pts, idx, r, easy, PL.tpl_pts(li))
	if _stage:
		_stage.pts = pts
		_stage.sel = clampi(idx, 0, PL.N - 1)
		_stage.queue_redraw()
	_refresh_hud()


func smooth() -> void:
	_push_undo()
	pts = PL.smooth(pts)
	_sync_shape()


func undo_last() -> void:
	if _undo.is_empty():
		return
	pts = _undo.pop_back()
	_sync_shape()


func reset_shape() -> void:
	_push_undo()
	pts = PL.start_pts()
	_sync_shape()


func _sync_shape() -> void:
	if _stage:
		_stage.pts = pts
		_stage.queue_redraw()
	_refresh_hud()


func current_match() -> float:
	return PL.match_pct(pts, PL.tpl_pts(li))


func _refresh_hud() -> void:
	if _hud == null or _step != "shape":
		return
	var m := current_match()
	var st: int = PL.shape_stars(m)
	var t := "%d %d" % [roundi(m), st]
	if t != _hud_text:
		_hud_text = t
		_match_lbl.text = Loc.t("pot_match_line") % roundi(m)
		_stars_lbl.text = "%d/3" % st
		if st > _shape_stars:
			Shell.bump(_stars_lbl)
		_shape_stars = st


# ---- step 2: glaze and pattern -------------------------------------------------------------------

func to_deco() -> void:
	if li < 0:
		return
	_step = "deco"
	_frame("pot_deco_head")
	_stage.pts = pts
	_stage.glow = 1.0
	_stage.editable = false
	var side := _side()
	side.add_child(UI.label(Loc.pick(PL.templates()[li]["wish"]), 18, UI.INDIGO))
	side.add_child(UI.label(Loc.t("pot_glaze"), 20, UI.RED))
	for g: Dictionary in PL.glazes():
		var gid := str(g["id"])
		var b := UI.button(Loc.pick(g["name"]), func(): pick_glaze(gid), Vector2(0, 56))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_glaze_btns[gid] = b
		side.add_child(b)
	side.add_child(UI.label(Loc.t("pot_pattern"), 20, UI.RED))
	for p: Dictionary in PL.patterns():
		var pid := str(p["id"])
		var b2 := UI.button(Loc.pick(p["name"]), func(): pick_pattern(pid), Vector2(0, 56))
		b2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pat_btns[pid] = b2
		side.add_child(b2)
	side.add_child(UI.primary(UI.button(Loc.t("pot_btn_fire"), to_fire, Vector2(0, 60))))
	side.add_child(UI.button(Loc.t("pot_home"), _show_home, Vector2(0, 56)))
	_apply_deco()


func pick_glaze(id: String) -> void:
	if PL.glaze(id).is_empty():
		return
	glaze_id = id
	_apply_deco()


func pick_pattern(id: String) -> void:
	if PL.pattern(id).is_empty():
		return
	pat_id = id
	_apply_deco()


func _apply_deco() -> void:
	var g := PL.glaze(glaze_id)
	var p := PL.pattern(pat_id)
	if _stage:
		_stage.body = Color(str(g["body"]))
		_stage.ink = Color(str(g["ink"]))
		_stage.pat = pat_id
		_stage.queue_redraw()
	for k in _glaze_btns:
		UI.selected(_glaze_btns[k], k == glaze_id)
	for k in _pat_btns:
		UI.selected(_pat_btns[k], k == pat_id)
	if _hud:
		_hud.text = Loc.t("pot_deco_head") + " · " + Loc.pick(p["note"])


# ---- step 3: kiln --------------------------------------------------------------------------------

func to_fire() -> void:
	if li < 0:
		return
	_step = "fire"
	_frame("pot_fire_head")
	_stage.pts = pts
	_stage.glow = 0.0
	_stage.body = Color(str(PL.glaze(glaze_id)["body"]))
	_stage.ink = Color(str(PL.glaze(glaze_id)["ink"]))
	_stage.pat = pat_id
	_ft = 0
	_fire_on = false
	var z := PL.fire_zone(glaze_id, easy)
	_stage.fire = {"lo": z["lo"], "hi": z["hi"], "c": z["c"], "pw": z["pw"], "heat": 0, "hot": Loc.t("pot_fire_hot"), "cold": Loc.t("pot_fire_cold")}
	var side := _side()
	side.add_child(UI.label(Loc.t("pot_fire_hint"), 18, UI.INK))
	side.add_child(UI.label(Loc.t("pot_fire_zone") + ": " + Loc.pick(PL.glaze(glaze_id)["name"]), 18, UI.INDIGO))
	_fire_btn = UI.primary(UI.button(Loc.t("pot_fire_go"), _fire_pressed, Vector2(0, 76)))
	side.add_child(_fire_btn)
	_fire_btn.grab_focus()


func _fire_pressed() -> void:
	if _fire_on:
		stop_fire()
	else:
		light_kiln()


func light_kiln() -> void:
	if _step != "fire" or _fire_on:
		return
	_fire_on = true
	_ft = 0
	if _fire_btn:
		_fire_btn.text = Loc.t("pot_fire_stop")
	_timer.start()


func _heat() -> int:
	return PL.heat_at(_ft, PL.speed_for(easy))


func _tick() -> void:
	if _step != "fire" or not _fire_on:
		return
	_ft += 1
	var h := _heat()
	if _stage:
		_stage.fire["heat"] = h
		_stage.glow = clampf(float(h) / 70.0, 0.0, 1.0) * 0.8
		_stage.queue_redraw()
	if _ft >= PL.FIRE_MAX_TICKS:
		stop_fire()


func stop_fire() -> void:
	if _step != "fire" or not _fire_on:
		return
	_fire_on = false
	_timer.stop()
	_finish(_heat())


## Finish with the kiln stopped at `heat` (the tests call this directly too).
func _finish(heat: int) -> void:
	res = PL.finish(li, pts, glaze_id, pat_id, heat, easy)
	var k := PL.key(li, easy)
	var stars := _map("pot_stars").duplicate()
	var best := _map("pot_best").duplicate()
	var st := int(res["stars"])
	var sc := int(res["score"])
	var new_best := sc > int(best.get(k, 0))
	if not stars.has(k) or int(stars[k]) < st:
		stars[k] = maxi(int(stars.get(k, 0)), st)
	if new_best or not best.has(k):
		best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("pot_stars", stars)
	Save.set_v("pot_best", best)
	var saved := false
	if st >= 1:
		Save.set_v("pot_shelf", PL.shelf_add(_shelf(), PL.make_entry(li, pts, glaze_id, pat_id, res)))
		saved = true
	Sfx.play("win" if st >= 1 else "lose")
	_show_result(new_best and st >= 1, saved)


# ---- result --------------------------------------------------------------------------------------

func _show_result(new_best: bool, saved: bool) -> void:
	_clear()
	_step = "result"
	_stage = Stage.new()
	_stage.focus_mode = Control.FOCUS_NONE
	_stage.pts = pts
	_stage.glow = 1.0
	var g := PL.glaze(glaze_id)
	_stage.body = Color(str(g["body"]))
	_stage.ink = Color(str(g["ink"]))
	_stage.pat = pat_id
	var place: Control = _body
	var beside := get_viewport_rect().size.x >= 1180.0   # the vase stands next to the card, or inside it when narrow
	if beside:
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", UI.S5)
		_body.add_child(row)
		_stage.custom_minimum_size = Vector2(260, 200)
		row.add_child(_stage)
		place = VBoxContainer.new()
		place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		place.size_flags_stretch_ratio = 2.6
		row.add_child(place)
	else:
		_stage.custom_minimum_size = Vector2(200, 180)
	var st := int(res["stars"])
	var learn: Array = []
	for f: Dictionary in PL.facts(li):
		learn.append(Loc.pick(f))
	learn.append(Loc.pick(PL.pattern(pat_id).get("note", "")))
	Shell.finish(place, {"won": st >= 1, "head": Loc.t("pot_res_%d" % st), "score": int(res["score"]), "stars": st, "new_best": new_best,
		"best": Loc.t("pot_new_best") if new_best else Loc.t("pot_best_line") % best_of(li, easy),
		"stats": [Loc.t("pot_match_line") % roundi(float(res["match"])), Loc.t("pot_q_" + str(res["quality"])),
			Loc.t("pot_wish_glaze_ok" if bool(res["wish_glaze"]) else "pot_wish_glaze_no"),
			Loc.t("pot_wish_pat_ok" if bool(res["wish_pattern"]) else "pot_wish_pat_no"),
			Loc.t("pot_saved" if saved else "pot_not_saved")],
		"learn_title": Loc.t("pot_learned"), "learn": learn, "body": null if beside else _stage, "note": Loc.t("pot_draft"),
		"buttons": [[Loc.t("pot_home"), _show_home, "quiet"], [Loc.t("pot_shelf_open"), _show_shelf, ""],
			[Loc.t("pot_again"), func(): open_order(li), "primary"]]})


# ---- shelf ---------------------------------------------------------------------------------------

func _show_shelf() -> void:
	_clear()
	_step = "shelf"
	_readouts(false)
	var items := _shelf()
	_body.add_child(UI.label(Loc.t("pot_shelf_title"), 26, UI.RED))
	if items.is_empty():
		_body.add_child(UI.label(Loc.t("pot_shelf_empty"), 22, UI.INK))
	_shelf_ctl = Shelf.new()
	_shelf_ctl.items = items
	_shelf_ctl.picked.connect(_pick_shelf)
	_body.add_child(_shelf_ctl)
	_shelf_info = UI.label(Loc.t("pot_shelf_pick"), 18, UI.INDIGO)
	_body.add_child(_shelf_info)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	_shelf_del = UI.button(Loc.t("pot_shelf_remove"), remove_selected, Vector2(0, 56))
	_shelf_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shelf_del.disabled = true
	hb.add_child(_shelf_del)
	var bk := UI.primary(UI.button(Loc.t("pot_back_shelf"), _show_home, Vector2(0, 56)))
	bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(bk)
	_body.add_child(UI.label(Loc.t("pot_shelf_note") % PL.SHELF_MAX, 15, Color(UI.INK, 0.65)))
	bk.grab_focus()


func _pick_shelf(i: int) -> void:
	var items := _shelf()
	if i < 0 or i >= items.size() or _shelf_info == null:
		return
	var it: Dictionary = items[i]
	var nm := Loc.t("pot_unknown")
	for t: Dictionary in PL.templates():
		if str(t["id"]) == str(it["tpl"]):
			nm = Loc.pick(t["name"])
	_shelf_info.text = Loc.t("pot_shelf_info") % [nm, Loc.pick(PL.glaze(str(it["glaze"]))["name"]), Loc.pick(PL.pattern(str(it["pat"]))["name"]), int(it["stars"]), int(it["score"])]
	if _shelf_del:
		_shelf_del.disabled = false


func remove_selected() -> void:
	if _shelf_ctl == null or _shelf_ctl.sel < 0:
		return
	var items := _shelf()
	if _shelf_ctl.sel < items.size():
		items.remove_at(_shelf_ctl.sel)
		Save.set_v("pot_shelf", items)
	_show_shelf()
