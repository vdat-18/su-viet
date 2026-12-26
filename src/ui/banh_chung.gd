extends Control
## "Goi banh chung" (wrap a banh chung): a gentle cooking game for small children. One cake = pick the right things, lay the
## leaves, fill the layers (stop the meter), tie it (drag the bar), keep the fire (a few real seconds stand for ~10 hours),
## press it. Level 4 is "Many cakes": three customers, each with a request, against the clock.
## The Lang Lieu story is a LEGEND (low historical evidence) and the game says so. Logic: src/core/banh_chung_logic.gd.
## Data: src/data/banh_chung.json (AI draft, needs a teacher's review). Strings: src/data/ui/banh_chung.json (keys bchung_*).
## One drawn board (_draw) redrawn only when something changes; a 10 Hz Timer runs only while a meter, the fire or the
## customers' clock is running. Nothing runs in _process. Header, rules, plaque and end card come from game_shell.gd.
## Save keys: banhchung_stars {"n_l1": 0-3, "e_l1": ...}, banhchung_best {same keys: score}, banhchung_easy (bool).
## Keys: arrows pick a cell / move the bar, Enter or Space do the main action, P pauses, R restarts.
## Args: back (scene to return to, default "explore"), level (int: start that level), easy (bool).

const BC := preload("res://src/core/banh_chung_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const Lists := preload("res://src/ui/detective.gd")  # its static level-list helpers
const TICK := 0.1

const C_LEAF := Color("3f8a3a")
const C_LEAF_D := Color("2c6228")
const C_RICE := Color("f3ead2")
const C_BEAN := Color("c9b04a")
const C_MEAT := Color("e0a090")
const C_BROWN := Color("5a3a1c")
const C_NEARZ := Color(0.85, 0.63, 0.17, 0.4)
const ITEM_COL := {
	"nep": Color("f3ead2"), "dau": Color("c9b04a"), "thit": Color("e0a090"), "la": Color("3f8a3a"), "lat": Color("c8a56a"),
	"gao_te": Color("e6e0cc"), "ot": Color("d63a2a"), "keo": Color("e86fa8"), "ca_rot": Color("e8892a"), "bisc": Color("c99a5a"),
	"bao": Color("b9b9b9"), "khoai": Color("c8a46a"), "sua": Color("f2f2f7"),
}


## The drawn, tappable board.
class Board extends Control:
	signal cell_tapped(i: int)
	signal wrap_moved(v: int)
	signal activated
	var s: Dictionary = {}
	var cursor := 0
	var paused := false
	var msg := ""
	var status := ""
	var _drag := false
	static var _boxes := {}

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(280, 120)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func stage() -> String:
		return "" if s.is_empty() else str(s["stage"])

	# ---- geometry ----------------------------------------------------------------------------------
	## Everything on the board grows with it.
	func _u() -> float:
		return clampf(minf(size.y / 300.0, size.x / 720.0), 0.8, 1.7)

	func _strip() -> float:
		return 32.0 * _u()

	## As few empty places in the last row as the width allows.
	func _pick_cols() -> int:
		var n := (s["pile"] as Array).size()
		var most := clampi(int(size.x / 118.0), 3, 6)
		return most if n <= most else clampi(ceili(n / 2.0), 3, most)

	func _pick_cell(p: Vector2) -> int:
		var n := (s["pile"] as Array).size()
		var cols := _pick_cols()
		var rows := int(ceil(float(n) / cols))
		var top := _strip() + 4.0
		if p.y < top:
			return -1
		var i := int((p.y - top) / ((size.y - top) / rows)) * cols + int(p.x / (size.x / cols))
		return i if i >= 0 and i < n and p.x < size.x else -1

	func _leaf_box() -> Rect2:
		var room := size.y - _strip()
		var q := minf(room - 12.0, size.x * 0.5)
		return Rect2((size.x - q) * 0.5, _strip() + (room - q) * 0.5, q, q)

	func _leaf_cell(p: Vector2) -> int:
		var r := _leaf_box()
		if not r.has_point(p):
			return -1
		return (1 if p.x > r.position.x + r.size.x * 0.5 else 0) + (2 if p.y > r.position.y + r.size.y * 0.5 else 0)

	## The cake (or the pot) on the left.
	func _pic_box() -> Rect2:
		var room := size.y - _strip()
		var q := minf(room - 14.0 * _u(), size.x * 0.34)
		return Rect2(size.x * 0.05, _strip() + (room - q) * 0.5, q, q)

	## Room for words and gauges to the right of it.
	func _side() -> Rect2:
		var x := _pic_box().end.x + 36.0 * _u()
		return Rect2(x, _strip(), size.x - x - 24.0 * _u(), size.y - _strip())

	## The meter to stop or the bar to drag, in the middle of that room.
	func _lane() -> Rect2:
		var u := _u()
		var r := _side()
		return Rect2(r.position.x, r.position.y + maxf(52.0 * u, r.size.y * 0.5 - 14.0 * u), r.size.x, 32.0 * u)

	func _wrap_val(x: float) -> int:
		var r := _lane()
		return clampi(roundi((x - r.position.x) / r.size.x * 100.0), 0, 100)

	# ---- input -------------------------------------------------------------------------------------
	func _gui_input(e: InputEvent) -> void:
		if s.is_empty() or bool(s["finished"]) or paused:
			return
		var st := stage()
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if st == "pick":
					var i := _pick_cell(e.position)
					if i >= 0:
						cursor = i
						cell_tapped.emit(i)
						accept_event()
				elif st == "leaf":
					var q := _leaf_cell(e.position)
					if q >= 0:
						cursor = q
						cell_tapped.emit(q)
						accept_event()
				elif st == "wrap":
					_drag = true
					wrap_moved.emit(_wrap_val(e.position.x))
					accept_event()
			else:
				_drag = false
		elif e is InputEventMouseMotion and _drag and st == "wrap":
			wrap_moved.emit(_wrap_val(e.position.x))
			accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			if e.is_action("ui_accept"):
				if st == "pick" or st == "leaf":
					cell_tapped.emit(cursor)
				else:
					activated.emit()
				accept_event()
			elif st == "pick":
				var n := (s["pile"] as Array).size()
				var cols := _pick_cols()
				var ni := cursor
				if e.is_action("ui_left"):
					ni -= 1
				elif e.is_action("ui_right"):
					ni += 1
				elif e.is_action("ui_up"):
					ni -= cols
				elif e.is_action("ui_down"):
					ni += cols
				if ni != cursor and ni >= 0 and ni < n:
					cursor = ni
					queue_redraw()
					accept_event()
			elif st == "leaf":
				var nl := cursor + (1 if e.is_action("ui_right") else (-1 if e.is_action("ui_left") else 0))
				if nl != cursor and nl >= 0 and nl < 4:
					cursor = nl
					queue_redraw()
					accept_event()
			elif st == "wrap":
				if e.is_action("ui_left"):
					wrap_moved.emit(int(s["wval"]) - 4)
					accept_event()
				elif e.is_action("ui_right"):
					wrap_moved.emit(int(s["wval"]) + 4)
					accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	# ---- drawing helpers ----------------------------------------------------------------------------
	func _t(text: String, x: float, y: float, px: float, col: Color = UI.INK, maxw: float = -1.0, al: int = HORIZONTAL_ALIGNMENT_LEFT, strong := false) -> void:
		var f: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong") if strong else get_theme_default_font()
		var sz := int(px * _u())
		if maxw > 0.0:
			var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			if tw > maxw:
				sz = maxi(11, int(sz * maxw / tw))
		draw_string(f, Vector2(x, y + f.get_ascent(sz)), text, al as HorizontalAlignment, maxw, sz, col)

	static func _box(face: Color, edge: Color, radius: int, bw: int) -> StyleBoxFlat:
		var k := "%s|%s|%d|%d" % [face.to_html(), edge.to_html(), radius, bw]
		if not _boxes.has(k):
			_boxes[k] = UI.box(face, edge, radius, bw, 0)
		return _boxes[k]

	func _plate(r: Rect2, face: Color, edge: Color = UI.INK, radius := 10, bw := 2) -> void:
		draw_style_box(_box(face, edge, radius, bw), r)

	## A block with a misregistered second plate behind it.
	func _raised(r: Rect2, face: Color, edge: Color = UI.INK, radius := 10) -> void:
		_plate(Rect2(r.position + Vector2(3, 4), r.size), Color(UI.INK, 0.28), Color(UI.INK, 0.0), radius, 0)
		_plate(r, face, edge, radius)

	func _check(c: Vector2, r: float, col: Color) -> void:
		draw_polyline(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.3, r * 0.7), c + Vector2(r, -r * 0.8)]), col, maxf(2.5, r * 0.35), true)

	func _cross(c: Vector2, r: float, col: Color) -> void:
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), col, maxf(2.5, r * 0.35), true)
		draw_line(c + Vector2(r, -r), c + Vector2(-r, r), col, maxf(2.5, r * 0.35), true)

	## The red pointer over a bar.
	func _needle(x: float, r: Rect2) -> void:
		var u := _u()
		draw_line(Vector2(x, r.position.y - 5.0 * u), Vector2(x, r.end.y + 5.0 * u), UI.INK, 9.0 * u)
		draw_line(Vector2(x, r.position.y - 3.0 * u), Vector2(x, r.end.y + 3.0 * u), UI.RED, 5.0 * u)
		var tip := PackedVector2Array([Vector2(x - 10.0 * u, r.end.y + 17.0 * u), Vector2(x + 10.0 * u, r.end.y + 17.0 * u), Vector2(x, r.end.y + 4.0 * u)])
		draw_colored_polygon(tip, UI.RED)
		tip.append(tip[0])
		draw_polyline(tip, UI.INK, 2.0, true)

	## The green stretch of a bar, with its name on top.
	func _zone(r: Rect2, from: float, to: float, words: String) -> void:
		var u := _u()
		var z := Rect2(r.position.x + r.size.x * from, r.position.y, r.size.x * (to - from), r.size.y)
		draw_rect(z, UI.JADE)
		draw_rect(z, UI.GREEN_DEEP, false, 3.0)
		if words != "":
			_t(words, z.get_center().x - 70.0 * u, r.position.y - 25.0 * u, 16, UI.GREEN_DEEP, 140.0 * u, HORIZONTAL_ALIGNMENT_CENTER, true)

	func _ends(r: Rect2, lo_t: String, hi_t: String) -> void:
		var y := r.end.y + 19.0 * _u()
		_t(lo_t, r.position.x, y, 16, UI.INK_SOFT)
		_t(hi_t, r.position.x, y, 16, UI.INK_SOFT, r.size.x, HORIZONTAL_ALIGNMENT_RIGHT)

	func _meter(r: Rect2, lo_t: String, hi_t: String, good_t: String) -> void:
		_plate(r, UI.PAPER_LIGHT if bool(s["mon"]) else UI.PAPER_SHADE, UI.INK, 6)
		if bool(s["mon"]):
			var n := float(BC.M + 1)
			var mc := int(s["mc"])
			var hw := int(s["mhw"])
			var n0 := maxi(0, mc - hw - 2)
			var n1 := mini(BC.M, mc + hw + 2)
			draw_rect(Rect2(r.position.x + r.size.x * n0 / n, r.position.y + 2.0, r.size.x * (n1 - n0 + 1) / n, r.size.y - 4.0), C_NEARZ)
			_zone(r, (mc - hw) / n, (mc + hw + 1) / n, good_t)
			_plate(r, Color(UI.INK, 0.0), UI.INK, 6)
			_needle(r.position.x + r.size.x * (int(s["mpos"]) + 0.5) / n, r)
		_ends(r, lo_t, hi_t)

	func _bar(r: Rect2, frac: float, col: Color, band_lo: float = -1.0, band_hi: float = -1.0, band_t: String = "") -> void:
		_plate(r, UI.PAPER_LIGHT, UI.INK, 6)
		if band_lo >= 0.0:
			_zone(r, band_lo, band_hi, band_t)
		draw_rect(Rect2(r.position + Vector2(2, r.size.y * 0.24), Vector2((r.size.x - 4.0) * clampf(frac, 0.0, 1.0), r.size.y * 0.52)), col)
		_plate(r, Color(UI.INK, 0.0), UI.INK, 6)
		var x := r.position.x + r.size.x * clampf(frac, 0.0, 1.0)
		draw_line(Vector2(x, r.position.y - 3.0), Vector2(x, r.end.y + 3.0), UI.INK, 7.0)
		draw_line(Vector2(x, r.position.y - 2.0), Vector2(x, r.end.y + 2.0), UI.RED, 4.0)

	## A dong leaf: pointed at both ends, with a rib and veins.
	func _leaf(c: Vector2, half: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in 13:
			var t := k / 12.0
			pts.append(c + Vector2(-half.x + 2.0 * half.x * t, -half.y * sin(PI * t)))
		for k in range(11, 0, -1):
			var t := k / 12.0
			pts.append(c + Vector2(-half.x + 2.0 * half.x * t, half.y * sin(PI * t)))
		draw_colored_polygon(pts, col)
		var veins := PackedVector2Array([c - Vector2(half.x * 0.96, 0), c + Vector2(half.x * 0.96, 0)])
		for k in 4:
			var x := c.x + half.x * (-0.6 + 0.34 * k)
			for side: float in [-1.0, 1.0]:
				veins.append(Vector2(x, c.y))
				veins.append(Vector2(x + half.x * 0.24, c.y + side * half.y * 0.62))
		draw_multiline(veins, col.darkened(0.32), maxf(1.5, half.y * 0.07))
		pts.append(pts[0])
		draw_polyline(pts, UI.INK, 2.0, true)

	## Small heap of grains in a bowl.
	func _bowl(c: Vector2, r: float, fill: Color) -> void:
		draw_circle(c + Vector2(0, -r * 0.02), r * 0.72, UI.INK, true, -1.0, true)
		draw_circle(c + Vector2(0, -r * 0.02), r * 0.72 - 2.0, fill, true, -1.0, true)
		for g: Vector2 in [Vector2(-0.3, -0.35), Vector2(0.12, -0.5), Vector2(0.38, -0.25), Vector2(-0.05, -0.2)]:
			draw_circle(c + g * r, r * 0.07, fill.darkened(0.3), true, -1.0, true)
		var bowl := PackedVector2Array([c + Vector2(-r, 0)])
		for k in 9:
			bowl.append(c + Vector2.from_angle(PI - PI * k / 8.0) * Vector2(r, r * 0.86))
		draw_colored_polygon(bowl, UI.INDIGO)
		draw_line(c + Vector2(-r * 0.8, r * 0.3), c + Vector2(r * 0.8, r * 0.3), UI.PAPER_LIGHT, maxf(2.0, r * 0.09))
		bowl.append(bowl[0])
		draw_polyline(bowl, UI.INK, 2.0, true)

	func _slab(c: Vector2, half: Vector2, col: Color, radius := 6) -> Rect2:
		var r := Rect2(c - half, half * 2.0)
		_plate(r, col, UI.INK, radius)
		return r

	## One thing from the pile, about `r` around `c`.
	func _item(id: String, c: Vector2, r: float) -> void:
		var col: Color = ITEM_COL.get(id, Color.GRAY)
		var thin := maxf(1.5, r * 0.07)
		match id:
			"nep", "dau":
				_bowl(c, r, col)
			"gao_te":  # a sack, not a bowl
				_slab(c + Vector2(0, r * 0.15), Vector2(r * 0.7, r * 0.75), col, 10)
				draw_line(c + Vector2(-r * 0.45, -r * 0.55), c + Vector2(r * 0.45, -r * 0.55), UI.INK, r * 0.2)
				for g: Vector2 in [Vector2(-0.25, 0.1), Vector2(0.2, 0.2), Vector2(-0.05, 0.45)]:
					draw_line(c + g * r, c + (g + Vector2(0.12, -0.12)) * r, UI.INK_SOFT, thin)
			"thit":
				var m := _slab(c, Vector2(r, r * 0.62), col, 10)
				draw_rect(Rect2(m.position + Vector2(4, m.size.y * 0.24), Vector2(m.size.x - 8.0, m.size.y * 0.16)), Color("fbe9df"))
				draw_rect(Rect2(m.position + Vector2(4, m.size.y * 0.62), Vector2(m.size.x - 8.0, m.size.y * 0.16)), Color("b8574a"))
			"la":
				_leaf(c + Vector2(0, -r * 0.24), Vector2(r * 1.15, r * 0.42), col.darkened(0.12))
				_leaf(c + Vector2(0, r * 0.3), Vector2(r * 1.15, r * 0.42), col)
			"lat":
				for k in 5:
					var y := c.y + r * (-0.6 + 0.3 * k)
					draw_line(Vector2(c.x - r, y), Vector2(c.x + r, y - r * 0.12), UI.INK, r * 0.2)
					draw_line(Vector2(c.x - r + 1.0, y), Vector2(c.x + r - 1.0, y - r * 0.12), col, r * 0.12)
				draw_line(c + Vector2(0, -r * 0.8), c + Vector2(0, r * 0.75), UI.RED, r * 0.16)
			"ot":
				var ch := PackedVector2Array([c + Vector2(-0.75, -0.45) * r, c + Vector2(-0.2, -0.5) * r, c + Vector2(0.45, -0.1) * r, c + Vector2(0.95, 0.65) * r,
					c + Vector2(0.2, 0.4) * r, c + Vector2(-0.5, 0.05) * r])
				_shape(ch, col)
				draw_line(c + Vector2(-0.7, -0.35) * r, c + Vector2(-1.0, -0.75) * r, C_LEAF_D, r * 0.16)
			"keo":
				_shape(PackedVector2Array([c + Vector2(-1.0, -0.45) * r, c + Vector2(-0.4, 0) * r, c + Vector2(-1.0, 0.45) * r]), col.darkened(0.15))
				_shape(PackedVector2Array([c + Vector2(1.0, -0.45) * r, c + Vector2(0.4, 0) * r, c + Vector2(1.0, 0.45) * r]), col.darkened(0.15))
				draw_circle(c, r * 0.56, UI.INK, true, -1.0, true)
				draw_circle(c, r * 0.56 - 2.0, col, true, -1.0, true)
				draw_arc(c, r * 0.3, 0.3, 4.4, 14, UI.PAPER_LIGHT, r * 0.12, true)
			"ca_rot":
				_shape(PackedVector2Array([c + Vector2(-0.42, -0.4) * r, c + Vector2(0.42, -0.4) * r, c + Vector2(0.1, 0.95) * r, c + Vector2(-0.1, 0.95) * r]), col)
				for k in 3:
					draw_line(c + Vector2(0, -r * 0.4), c + Vector2((k - 1) * 0.36, -0.98) * r, C_LEAF, r * 0.15)
				draw_line(c + Vector2(-0.25, 0.05) * r, c + Vector2(0.05, 0.05) * r, UI.INK_SOFT, thin)
				draw_line(c + Vector2(0.0, 0.4) * r, c + Vector2(0.2, 0.4) * r, UI.INK_SOFT, thin)
			"bisc":
				_slab(c, Vector2(r * 0.88, r * 0.62), col, 6)
				for k in 6:
					draw_circle(c + Vector2((k % 3 - 1) * 0.5, -0.24 + 0.48 * (k / 3)) * r, r * 0.08, UI.INK_SOFT, true, -1.0, true)
			"bao":
				var p := _slab(c, Vector2(r * 0.72, r * 0.86), UI.PAPER_LIGHT, 3)
				draw_rect(Rect2(p.position + Vector2(r * 0.18, r * 0.2), Vector2(r * 1.08, r * 0.24)), UI.INK)
				for k in 4:
					var y := p.position.y + r * (0.68 + 0.24 * k)
					draw_line(Vector2(p.position.x + r * 0.18, y), Vector2(p.end.x - r * 0.18, y), UI.INK_SOFT, thin)
			"khoai":
				var ov := PackedVector2Array()
				for k in 16:
					ov.append(c + Vector2.from_angle(TAU * k / 16.0) * Vector2(r * 0.95, r * (0.62 if k % 5 else 0.7)))
				_shape(ov, col)
				for g: Vector2 in [Vector2(-0.4, -0.1), Vector2(0.15, 0.2), Vector2(0.45, -0.2)]:
					draw_circle(c + g * r, r * 0.07, UI.INK_SOFT, true, -1.0, true)
			"sua":
				_shape(PackedVector2Array([c + Vector2(-0.66, -0.5) * r, c + Vector2(0.66, -0.5) * r, c + Vector2(0.46, 0.85) * r, c + Vector2(-0.46, 0.85) * r]), col)
				draw_rect(Rect2(c + Vector2(-0.52, 0.0) * r, Vector2(1.04, 0.34) * r), UI.INDIGO)
				draw_line(c + Vector2(-0.8, -0.56) * r, c + Vector2(0.8, -0.56) * r, UI.INK, r * 0.2)
			_:
				draw_circle(c, r * 0.8, UI.INK, true, -1.0, true)
				draw_circle(c, r * 0.8 - 2.0, col, true, -1.0, true)

	func _shape(pts: PackedVector2Array, col: Color) -> void:
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, UI.INK, 2.0, true)

	func _square(r: Rect2, layers: Array, cur: int) -> void:
		# cake cross-section: layers from the bottom up
		_raised(r, C_LEAF, UI.INK, 8)
		var inner := r.grow(-r.size.x * 0.08)
		draw_rect(inner, C_LEAF_D)
		var lh := inner.size.y / BC.LAYERS.size()
		for i in BC.LAYERS.size():
			var y := inner.end.y - (i + 1) * lh
			var lr := Rect2(inner.position.x, y, inner.size.x, lh)
			if i < layers.size():
				var id := str(BC.LAYERS[i])
				var col := C_RICE if id == "nep" else (C_BEAN if id == "dau" else C_MEAT)
				draw_rect(lr, col)
				var dots := col.darkened(0.16)
				for k in 9:
					draw_circle(lr.position + Vector2(lr.size.x * (0.06 + 0.11 * k), lh * (0.3 if k % 2 == 0 else 0.68)), maxf(1.5, lh * 0.07), dots, true, -1.0, true)
				if int(layers[i]) < 2:   # a wobbly layer
					var wave := PackedVector2Array()
					for k in 13:
						wave.append(lr.position + Vector2(3.0 + (lr.size.x - 6.0) * k / 12.0, lh * (0.5 + (0.12 if k % 2 == 0 else -0.12))))
					draw_polyline(wave, C_BROWN, 2.5, true)
				draw_line(lr.position, lr.position + Vector2(lr.size.x, 0), Color(C_BROWN, 0.6), 2.0)
			elif i == cur:
				draw_rect(lr, Color(UI.PAPER_LIGHT, 0.5))
				draw_rect(lr.grow(-1.5), UI.GOLD, false, 4.0)
		_plate(r, Color(UI.INK, 0.0), UI.INK, 8, 3)

	## The folded parcel, tied so far with `ties` crossed strips.
	func _parcel(r: Rect2, ties: int) -> void:
		var q := r.size.x
		_raised(r, C_LEAF, UI.INK, 8)
		var folds := PackedVector2Array([r.position, r.get_center(), Vector2(r.end.x, r.position.y), r.get_center(), r.end, r.get_center(),
			Vector2(r.position.x, r.end.y), r.get_center()])
		draw_rect(r.grow(-q * 0.13), Color(C_LEAF_D, 0.45))
		draw_multiline(folds, Color(C_LEAF_D, 0.8), 3.0)
		_plate(r, Color(UI.INK, 0.0), UI.INK, 8, 3)
		for k in ties:
			var at := 0.33 + 0.34 * k
			for w: Array in [[UI.INK, q * 0.045 + 3.0], [UI.GOLD_LIGHT, q * 0.045]]:
				draw_line(Vector2(r.position.x, r.position.y + r.size.y * at), Vector2(r.end.x, r.position.y + r.size.y * at), w[0], w[1])
				draw_line(Vector2(r.position.x + q * at, r.position.y), Vector2(r.position.x + q * at, r.end.y), w[0], w[1])

	# ---- main draw ---------------------------------------------------------------------------------
	func _draw() -> void:
		if s.is_empty():
			return
		var w := size.x
		var h := size.y
		var st := stage()
		_plate(Rect2(0, 0, w, h), UI.PAPER, UI.INK, 14, 3)
		_plate(Rect2(3, 3, w - 6.0, _strip()), UI.PAPER_DARK, UI.PAPER_DARK, 11, 0)
		draw_line(Vector2(3, _strip() + 2.0), Vector2(w - 3.0, _strip() + 2.0), Color(UI.RED, 0.55), 2.0)
		match st:
			"pick":
				_draw_pick(w, h)
			"leaf":
				_draw_leaf()
			"fill":
				_draw_fill()
			"wrap":
				_draw_wrap()
			"fire":
				_draw_fire()
			"press":
				_draw_press()
		if st != "pick":
			_t(status, 14, 4.0 * _u(), 18, UI.INK, w - 28.0, HORIZONTAL_ALIGNMENT_CENTER, true)
		if paused:
			_plate(Rect2(3, 3, w - 6.0, h - 6.0), UI.SCRIM, UI.SCRIM, 11, 0)
			_banner(Loc.t("bchung_paused"), Vector2(w * 0.5, h * 0.5), 34)
		elif msg != "":
			_banner(msg, Vector2(w * 0.5, _strip() + 28.0 * _u()), 20)

	func _banner(text: String, center: Vector2, px: float) -> void:
		var f: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var fsz := int(px * _u())
		var wide := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		if wide > size.x - 50.0:
			fsz = maxi(12, int(fsz * (size.x - 50.0) / wide))
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var r := Rect2(center.x - tw.x * 0.5 - 18, center.y - tw.y * 0.5 - 7, tw.x + 36, tw.y + 14)
		_plate(r, UI.LACQUER, UI.GOLD, 12)
		draw_string(f, Vector2(r.position.x + 18, r.position.y + 7 + f.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UI.PAPER_LIGHT)

	func _draw_pick(w: float, h: float) -> void:
		var u := _u()
		var pile: Array = s["pile"]
		var picked: Array = s["picked"]
		# strip: the five things we need, each with a tick box
		var need_ids: Array = []
		for it: Dictionary in BC.items():
			if bool(it["ok"]):
				need_ids.append(str(it["id"]))
		var cw5 := (w - 20.0) / need_ids.size()
		var b := 20.0 * u
		for k in need_ids.size():
			var got := false
			for i in pile.size():
				if bool(picked[i]) and str(BC.pile_item(s, i)["id"]) == need_ids[k]:
					got = true
			var box := Rect2(k * cw5 + 14.0, (_strip() - b) * 0.5 + 2.0, b, b)
			_plate(box, UI.WASH_JADE if got else UI.PAPER_LIGHT, UI.INK, 5)
			if got:
				_check(box.get_center(), b * 0.34, UI.GREEN)
			_t(Loc.pick(BC.item_name(need_ids[k])), box.end.x + 8.0, 5.0 * u, 16, UI.INK if not got else UI.INK_SOFT, cw5 - b - 18.0, HORIZONTAL_ALIGNMENT_LEFT, not got)
		var n := pile.size()
		var cols := _pick_cols()
		var rows := int(ceil(float(n) / cols))
		var top := _strip() + 4.0
		var cw := w / cols
		var ch := (h - top) / rows
		for i in n:
			var r := Rect2((i % cols) * cw + 7.0, top + (i / cols) * ch + 5.0, cw - 14.0, ch - 12.0)
			var it: Dictionary = BC.pile_item(s, i)
			var got2 := bool(picked[i])
			var bad := i == int(s["bad_tap"])
			_raised(r, UI.WASH_JADE if got2 else (UI.WASH_RED if bad else UI.PAPER_LIGHT))
			var words := 25.0 * u
			var rad := minf((r.size.y - words - 8.0) * 0.42, r.size.x * 0.24)
			_item(str(it["id"]), Vector2(r.get_center().x, r.position.y + (r.size.y - words) * 0.5 + 2.0), rad)
			_t(Loc.pick(it["name"]), r.position.x + 6.0, r.end.y - words - 2.0, 17, UI.INK, r.size.x - 12.0, HORIZONTAL_ALIGNMENT_CENTER, true)
			var mk := 11.0 * u
			var at := Vector2(r.end.x - mk - 8.0, r.position.y + mk + 8.0)
			if got2 or bad:
				draw_circle(at, mk + 2.0, UI.INK, true, -1.0, true)
				draw_circle(at, mk, UI.GREEN if got2 else UI.RED, true, -1.0, true)
				if got2:
					_check(at, mk * 0.55, UI.PAPER_LIGHT)
				else:
					_cross(at, mk * 0.42, UI.PAPER_LIGHT)
			if has_focus() and i == cursor:
				_plate(r.grow(3.0), Color(UI.GOLD, 0.0), UI.GOLD, 12, 4)

	func _draw_leaf() -> void:
		var r := _leaf_box()
		var nums: Array = s["leaf_nums"]
		var done: Array = s["leaf_done"]
		_raised(r, UI.PAPER_SHADE, UI.INK, 12)
		for q in 4:
			var qr := Rect2(r.position.x + (q % 2) * r.size.x * 0.5, r.position.y + (q / 2) * r.size.y * 0.5, r.size.x * 0.5, r.size.y * 0.5).grow(-6.0)
			var c := qr.get_center()
			if bool(done[q]):
				_plate(qr, UI.WASH_JADE, C_LEAF_D, 8)
				_leaf(c, qr.size * Vector2(0.47, 0.33), C_LEAF)
				_check(c, qr.size.y * 0.16, UI.PAPER_LIGHT)
			else:
				_plate(qr, UI.PAPER_LIGHT, UI.INK_SOFT, 8)
				_leaf(c, qr.size * Vector2(0.47, 0.33), Color(UI.PAPER_SHADE, 0.55))
				var rad := qr.size.y * 0.2
				draw_circle(c, rad, UI.INK, true, -1.0, true)
				draw_circle(c, rad - 2.5, UI.GOLD, true, -1.0, true)
				var f: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
				var fsz := maxi(14, int(rad * 1.2))
				draw_string(f, Vector2(c.x - rad, c.y + (f.get_ascent(fsz) - f.get_descent(fsz)) * 0.5), str(int(nums[q])), HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, fsz, UI.INK)
			if has_focus() and q == cursor:
				_plate(qr.grow(3.0), Color(UI.GOLD, 0.0), UI.GOLD, 10, 4)

	func _draw_fill() -> void:
		var u := _u()
		_square(_pic_box(), s["fill_q"], int(s["layer"]))
		var lane := _lane()
		var layer := int(s["layer"])
		var need := BC.layer_need(s)
		var head := ""
		if str(s["fphase"]) == "choose":
			head = Loc.t("bchung_fill_choose") % [layer + 1, BC.LAYERS.size(), Loc.pick(BC.item_name(need))]
		else:
			head = Loc.t("bchung_fill_stop") % [Loc.pick(BC.item_name(need))]
		if bool(s["many"]) and need == "thit":
			head += " (" + Loc.t("bchung_ask_" + str(s["ask"])) + ")"
		_t(head, lane.position.x, lane.position.y - 50.0 * u, 18, UI.INK, lane.size.x, HORIZONTAL_ALIGNMENT_LEFT, true)
		_meter(lane, Loc.t("bchung_less"), Loc.t("bchung_more"), Loc.t("bchung_just_right"))
		var above := lane.position.y - 58.0 * u - _strip()
		if above > 70.0:
			_item(need, Vector2(lane.position.x + above * 0.42, _strip() + above * 0.52), above * 0.34)

	func _draw_wrap() -> void:
		var u := _u()
		var done := (s["wq"] as Array).size()
		var tot := int(s["ties_total"])
		_parcel(_pic_box(), done)
		var br := _lane()
		_t(Loc.t("bchung_wrap_count") % [mini(done + 1, tot), tot], br.position.x, br.position.y - 50.0 * u, 18, UI.INK, br.size.x, HORIZONTAL_ALIGNMENT_LEFT, true)
		var wc := float(s["wc"]) / 100.0
		var hw := float(s["whw"]) / 100.0
		_plate(br, UI.PAPER_LIGHT, UI.INK, 6)
		draw_rect(Rect2(br.position.x + br.size.x * maxf(wc - hw * 2.0, 0.0), br.position.y + 2.0, br.size.x * (minf(wc + hw * 2.0, 1.0) - maxf(wc - hw * 2.0, 0.0)), br.size.y - 4.0), C_NEARZ)
		_zone(br, wc - hw, wc + hw, Loc.t("bchung_just_right"))
		_plate(br, Color(UI.INK, 0.0), UI.INK, 6)
		_needle(br.position.x + br.size.x * float(s["wval"]) / 100.0, br)
		_ends(br, Loc.t("bchung_loose"), Loc.t("bchung_tight"))

	func _draw_fire() -> void:
		var u := _u()
		var fire := float(s["fire"]) / BC.FIRE_MAX
		var water := float(s["water"]) / BC.WATER_MAX
		var pic := _pic_box()
		var pw := pic.size.x
		var base := pic.end.y - pw * 0.04
		var pot := Rect2(pic.position.x + pw * 0.08, pic.position.y + pw * 0.14, pw * 0.84, pw * 0.52)
		# logs, then flames that grow with the fire
		for k in 3:
			var ly := base - pw * 0.05 * (1 if k == 1 else 0)
			var lx := pic.position.x + pw * (0.16 + 0.24 * k)
			draw_line(Vector2(lx, ly), Vector2(lx + pw * 0.22, ly - pw * 0.03), UI.INK, pw * 0.085)
			draw_line(Vector2(lx + 2.0, ly), Vector2(lx + pw * 0.22 - 2.0, ly - pw * 0.03), C_BROWN, pw * 0.085 - 5.0)
		if fire > 0.0:
			var fh := pw * (0.12 + 0.34 * fire)
			var sway := 0.0 if UI.ACCESS.reduce_motion() else sin(float(int(s["t"])) * 0.9) * pw * 0.02
			for k in 5:
				var tall := fh * (1.0 if k % 2 == 0 else 0.74)
				var foot := Vector2(pic.position.x + pw * (0.2 + 0.15 * k), base - pw * 0.04)
				_flame(foot, tall, pw * 0.085, sway, Color("e8622a"))
				_flame(foot, tall * 0.55, pw * 0.045, sway * 0.6, Color("f6c445"))
		_raised(pot, Color("3a3a42"), UI.INK, 14)
		var wl := (pot.size.y - 10.0) * water
		_plate(Rect2(pot.position.x + 5.0, pot.end.y - 5.0 - wl, pot.size.x - 10.0, wl), Color("5b8fc4") if water * BC.WATER_MAX >= BC.WATER_MIN else Color("a8b7c4"), Color("5b8fc4"), 9, 0)
		for k in 2:   # the cakes in the water
			var cr := Rect2(pot.position.x + pot.size.x * (0.14 + 0.4 * k), pot.end.y - pot.size.y * 0.62, pot.size.x * 0.32, pot.size.y * 0.5)
			_plate(cr, C_LEAF, UI.INK, 5)
			draw_line(Vector2(cr.get_center().x, cr.position.y + 2.0), Vector2(cr.get_center().x, cr.end.y - 2.0), UI.GOLD_LIGHT, 3.0)
			draw_line(Vector2(cr.position.x + 2.0, cr.get_center().y), Vector2(cr.end.x - 2.0, cr.get_center().y), UI.GOLD_LIGHT, 3.0)
		_plate(Rect2(pot.position.x - pw * 0.04, pot.position.y - pw * 0.05, pot.size.x + pw * 0.08, pw * 0.08), Color("6a6a74"), UI.INK, 6)
		# gauges
		var r := _side()
		var lo := float(s["lo"]) / BC.FIRE_MAX
		var hi := float(s["hi"]) / BC.FIRE_MAX
		var clock := r.size.y > 172.0 * u
		var y := r.position.y + maxf(2.0, (r.size.y - (172.0 if clock else 124.0) * u) * 0.5)
		_t(Loc.t("bchung_gauge_fire"), r.position.x, y, 16, UI.INK, r.size.x, HORIZONTAL_ALIGNMENT_LEFT, true)
		_bar(Rect2(r.position.x, y + 28.0 * u, r.size.x, 28.0 * u), fire, Color("e8622a"), lo, hi, Loc.t("bchung_just_right"))
		_t(Loc.t("bchung_gauge_water"), r.position.x, y + 66.0 * u, 16, UI.INK, r.size.x, HORIZONTAL_ALIGNMENT_LEFT, true)
		_bar(Rect2(r.position.x, y + 92.0 * u, r.size.x, 22.0 * u), water, Color("3a7fd0"), float(BC.WATER_MIN) / BC.WATER_MAX, 1.0, "")
		if clock:
			var cr := Rect2(r.position.x, y + 140.0 * u, r.size.x, 18.0 * u)
			_plate(cr, UI.PAPER_LIGHT, UI.INK, 6)
			_plate(Rect2(cr.position, Vector2(maxf(cr.size.x * clampf(float(int(s["ft"])) / maxi(1, int(s["D"])), 0.0, 1.0), 8.0), cr.size.y)), UI.GOLD, UI.INK, 6)

	func _flame(foot: Vector2, tall: float, half: float, sway: float, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-half * 0.6, 0), foot + Vector2(-half, -tall * 0.3), foot + Vector2(-half * 0.4 + sway * 0.4, -tall * 0.62),
			foot + Vector2(sway, -tall), foot + Vector2(half * 0.55 + sway * 0.4, -tall * 0.55), foot + Vector2(half, -tall * 0.26), foot + Vector2(half * 0.6, 0)]), col)

	func _draw_press() -> void:
		var u := _u()
		var pic := _pic_box()
		var q := pic.size.x
		_parcel(Rect2(pic.position.x + q * 0.06, pic.position.y + q * 0.2, q * 0.88, q * 0.7), 2)
		_raised(Rect2(pic.position.x, pic.position.y + q * 0.08, q, q * 0.13), Color("a8763a"), UI.INK, 5)
		_raised(Rect2(pic.position.x, pic.position.y + q * 0.88, q, q * 0.1), Color("a8763a"), UI.INK, 5)
		var lane := _lane()
		_t(Loc.t("bchung_press_hint"), lane.position.x, lane.position.y - 50.0 * u, 18, UI.INK, lane.size.x, HORIZONTAL_ALIGNMENT_LEFT, true)
		_meter(lane, Loc.t("bchung_soft"), Loc.t("bchung_hard"), Loc.t("bchung_just_right"))


var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var easy := false
var _body: VBoxContainer
var _board: Board
var _hud: Label                # what this step asks
var _guest: Label              # who it is for (level "Many cakes")
var _time_lbl: Label
var _step_lbl: Label
var _ctl: HBoxContainer
var _timer: Timer
var _paused := false
var _held := false              # paused by the help sheet
var _over := false
var _seed := 0
var _serial := 0
var _hud_text := ""
var _status := ""
var _stage_key := ""
var _stop_btn: Button
var _tie_btn: Button
var _pause_btn: Button
var _ing_btns: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("banhchung_easy", false))
	_body = Shell.open(self, Loc.t("bchung_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("bchung_intro"), Loc.t("bchung_tip")]), "on_help": _on_help})
	_step_lbl = Shell.stat(_body, "step", "scroll", 44)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if BC.level_count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("bchung_empty")]})
		return
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null:
		return
	if k.keycode == KEY_P and not _over and str(s["stage"]) == "fire":
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_R:
		restart()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _board != null and not _over and not _paused and not s.is_empty():
		toggle_pause()   # never lose a boil because the tab or app went to the background


## The fire and the customers wait while the rules are open.
func _on_help(open: bool) -> void:
	if open and _board != null and not _over and not _paused:
		_held = true
		toggle_pause()
	elif not open and _held:
		_held = false
		if _paused:
			toggle_pause()


func _clear() -> void:
	if _timer:
		_timer.stop()
	_board = null
	_hud = null
	_guest = null
	_time_lbl = null
	_ctl = null
	_stop_btn = null
	_tie_btn = null
	_pause_btn = null
	_ing_btns = {}
	_stage_key = ""
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(BC.levels()[i]["id"])


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("banhchung_stars").get(("e_" if mode_easy else "n_") + _lid(i), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("banhchung_best").get(("e_" if mode_easy else "n_") + _lid(i), 0))


## A level opens when the one before it was won (in either mode).
func unlocked(i: int) -> bool:
	return i == 0 or maxi(stars_of(i - 1, false), stars_of(i - 1, true)) >= 1


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	li = -1
	var n := BC.level_count()
	var cleared := 0
	var total := 0
	var cards: Array = []
	var first: Button = null   # the newest open level
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			cleared += 1
		var lv: Dictionary = BC.levels()[i]
		var open := unlocked(i)
		var name := Loc.t("bchung_level_btn") % [i + 1, Loc.pick(lv["name"])] if open else Shell.lock_line(Loc.t("bchung_level_locked") % (i + 1), unlocked(i - 1))
		var played := _map("banhchung_stars").has(("e_" if easy else "n_") + _lid(i))
		var tail := (Loc.t("bchung_level_stars") % [stars_of(i, easy), best_of(i, easy)]) if played else Loc.t("bchung_level_new")
		var goal := Loc.t("bchung_level_goal_many") if str(lv.get("mode", "single")) == "many" else Loc.t("bchung_level_goal")
		var b := Lists.level_card(i + 1, Loc.pick(lv["name"]) if open else name, goal, "%s (%s)\n%s" % [name, tail, goal] if open else name,
			stars_of(i, easy), open, played, open_level.bind(i))
		cards.append(b)
		if open:
			first = b
	var modes := Lists.mode_row([Loc.t("bchung_mode_easy"), Loc.t("bchung_mode_normal")], 0 if easy else 1, func(i: int): _set_mode(i == 0))
	var tale := VBoxContainer.new()
	tale.add_theme_constant_override("separation", UI.S2)
	tale.add_child(UI.badge(Loc.t("kind_legend"), "gold"))
	tale.add_child(UI.label(Loc.t("bchung_legend_note"), UI.T_CAPTION, UI.INK))
	Shell.intro(_body, {"lead": Loc.t("bchung_progress") % [cleared, n, total], "steps": Shell.steps([Loc.t("bchung_intro")]),
		"extra": Lists.level_list(modes, cards), "aside": UI.well(tale), "wide": true, "note": Loc.t("bchung_draft"),
		"seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")})
	if first:
		first.grab_focus()


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("banhchung_easy", easy)
	_show_home()


## True when every visible button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

func open_level(i: int) -> void:
	if i < 0 or i >= BC.level_count():
		_show_home()
		return
	li = i
	_seed = _rng.randi()
	_build_play()
	_new_game()


func restart() -> void:
	if li < 0:
		return
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _build_play() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_body.add_child(top)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	top.add_child(words)
	var many := str(BC.levels()[li].get("mode", "single")) == "many"
	_hud = UI.heading("", UI.T_BODY if many else UI.T_H3)
	words.add_child(_hud)
	if many:
		_guest = UI.label("", UI.T_CAPTION, UI.INK)
		words.add_child(_guest)
		_time_lbl = UI.label("", UI.T_BODY, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		_time_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_time_lbl.custom_minimum_size.x = 130
		var plate := UI.lacquer(_time_lbl)
		plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(plate)
	top.add_child(UI.quiet(UI.button(Loc.t("bchung_exit"), _show_home, Vector2(120, 56))))
	_board = Board.new()
	_board.cell_tapped.connect(_on_cell)
	_board.wrap_moved.connect(func(v: int): wrap_to(v))
	_board.activated.connect(_on_activate)
	_body.add_child(_board)
	_ctl = HBoxContainer.new()
	_ctl.add_theme_constant_override("separation", 10)
	_body.add_child(_ctl)


func _new_game() -> void:
	s = BC.new_game(li, easy, _seed)
	_over = false
	_paused = false
	_held = false
	_hud_text = ""
	_status = ""
	_stage_key = ""
	_board.paused = false
	_board.msg = ""
	_board.s = s
	_board.cursor = 0
	_after()


func _on_cell(i: int) -> void:
	if str(s["stage"]) == "pick":
		pick_item(i)
	elif str(s["stage"]) == "leaf":
		leaf(i)


func _on_activate() -> void:
	match str(s["stage"]):
		"fill", "press":
			stop()
		"wrap":
			tie()
		"fire":
			wood()


## The buttons under the board: lower on a very low canvas.
func _ctl_h() -> float:
	return 56.0 if get_viewport_rect().size.y < 600.0 else 68.0


## Rebuild the control row when the stage (or the cake) changes.
func _build_controls() -> void:
	for ch in _ctl.get_children():
		_ctl.remove_child(ch)
		ch.queue_free()
	_ing_btns = {}
	_stop_btn = null
	_tie_btn = null
	_pause_btn = null
	match str(s["stage"]):
		"fill":
			for id in ["nep", "dau", "thit"]:
				var ing: String = id
				var b := UI.tone(UI.button(Loc.pick(BC.item_name(ing)), choose.bind(ing), Vector2(0, _ctl_h())), {"nep": "", "dau": "gold", "thit": "red"}[ing])
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_ctl.add_child(b)
				_ing_btns[ing] = b
			_stop_btn = UI.primary(UI.button(Loc.t("bchung_pour"), stop, Vector2(0, _ctl_h())))
			_stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_stop_btn)
		"wrap":
			_tie_btn = UI.primary(UI.button(Loc.t("bchung_tie"), tie, Vector2(0, _ctl_h())))
			_tie_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_tie_btn)
		"fire":
			var wb := UI.primary(UI.button(Loc.t("bchung_wood"), wood, Vector2(0, _ctl_h())))
			wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(wb)
			var wa := UI.tone(UI.button(Loc.t("bchung_water"), water, Vector2(0, _ctl_h())), "indigo")
			wa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(wa)
			_pause_btn = UI.quiet(UI.button(Loc.t("bchung_pause"), toggle_pause, Vector2(0, _ctl_h())))
			_pause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_pause_btn)
		"press":
			_stop_btn = UI.primary(UI.button(Loc.t("bchung_press"), stop, Vector2(0, _ctl_h())))
			_stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_stop_btn)
	_ctl.visible = _ctl.get_child_count() > 0
	if _ing_btns.has("nep"):
		(_ing_btns["nep"] as Button).grab_focus()
	elif _stop_btn:
		_stop_btn.grab_focus()
	elif _tie_btn:
		_tie_btn.grab_focus()
	else:
		_board.grab_focus()


func _sync_controls() -> void:
	if _stop_btn and str(s["stage"]) == "fill":
		_stop_btn.disabled = str(s["fphase"]) != "meter"
		for ing: String in _ing_btns:
			(_ing_btns[ing] as Button).disabled = str(s["fphase"]) == "meter"


## Called after every action and tick: stage change, texts, timer, redraw, end of game.
func _after() -> void:
	if s.is_empty() or _board == null:
		return
	var key := "%s:%d" % [str(s["stage"]), int(s["cake"])]
	if not bool(s["finished"]) and key != _stage_key:
		_stage_key = key
		_build_controls()
		_say("")
	_sync_controls()
	_refresh()
	if bool(s["finished"]):
		_finish()
	else:
		_sync_timer()


func _sync_timer() -> void:
	var need := false
	if not _over and not _paused:
		var st := str(s["stage"])
		need = bool(s["many"]) or st == "fire" or ((st == "fill" or st == "press") and bool(s["mon"]))
	if need and _timer.is_stopped():
		_timer.start()
	elif not need and not _timer.is_stopped():
		_timer.stop()


func toggle_pause() -> void:
	if s.is_empty() or _over or _board == null:
		return
	_paused = not _paused
	_board.paused = _paused
	if _pause_btn:
		_pause_btn.text = Loc.t("bchung_resume" if _paused else "bchung_pause")
	_sync_timer()
	_board.queue_redraw()


func _say(text: String, secs: float = 1.8) -> void:
	_serial += 1
	if _board:
		_board.msg = text
		_board.queue_redraw()
	if text != "" and is_inside_tree():
		var mine := _serial
		get_tree().create_timer(secs).timeout.connect(func():
			if mine == _serial and _board != null:
				_board.msg = ""
				_board.queue_redraw())


# ---- player actions (also used by the tests) -------------------------------------------------------

func _guard() -> String:
	if s.is_empty() or _board == null or bool(s["finished"]):
		return "done"
	if _paused:
		_say(Loc.t("bchung_err_paused"))
		return "paused"
	return ""


func pick_item(i: int) -> String:
	var g := _guard()
	if g != "":
		return g
	var why := BC.pick(s, i)
	match why:
		"":
			Sfx.play("stake")
			_say(Loc.t("bchung_ok_pick"), 1.2)
		"wrong":
			Sfx.play("bad")
			_say(Loc.t("bchung_err_wrong"))
		"dup":
			_say(Loc.t("bchung_err_dup"), 1.2)
	_after()
	return why


func leaf(slot: int) -> String:
	var g := _guard()
	if g != "":
		return g
	var why := BC.leaf_tap(s, slot)
	if why == "":
		Sfx.play("stake")
		_say(Loc.t("bchung_ok_leaf"), 1.0)
	elif why == "order":
		Sfx.play("bad")
		_say(Loc.t("bchung_err_leaf") % int(s["leaf_next"]))
	_after()
	return why


func choose(ing: String) -> String:
	var g := _guard()
	if g != "":
		return g
	var why := BC.fill_choose(s, ing)
	if why == "order":
		Sfx.play("bad")
		_say(Loc.t("bchung_err_layer") % Loc.pick(BC.item_name(BC.layer_need(s))))
	elif why == "":
		Sfx.play("click")
	_after()
	if why == "" and _stop_btn and not _stop_btn.disabled:
		_stop_btn.grab_focus()
	return why


func stop() -> int:
	var g := _guard()
	if g != "":
		return -1
	var q := BC.meter_stop(s)
	if q >= 0:
		Sfx.play("stake" if q > 0 else "bad")
		_say(Loc.t("bchung_q_" + str(q)), 1.2)
	_after()
	if q >= 0 and str(s["stage"]) == "fill" and _ing_btns.has("nep"):
		(_ing_btns["nep"] as Button).grab_focus()
	return q


func wrap_to(v: int) -> void:
	if s.is_empty() or _board == null or bool(s["finished"]) or _paused:
		return
	BC.wrap_set(s, v)
	_board.queue_redraw()


func tie() -> String:
	var g := _guard()
	if g != "":
		return g
	var why := BC.wrap_tie(s)
	if why == "":
		Sfx.play("stake")
		_say(Loc.t("bchung_ok_tie"), 1.2)
	elif why == "loose" or why == "tight":
		Sfx.play("bad")
		_say(Loc.t("bchung_err_" + why))
	_after()
	return why


func wood() -> String:
	var g := _guard()
	if g != "":
		return g
	var why := BC.add_wood(s)
	if why == "":
		Sfx.play("stake")
	_after()
	return why


func water() -> String:
	var g := _guard()
	if g != "":
		return g
	var why := BC.add_water(s)
	if why == "":
		Sfx.play("click")
	_after()
	return why


## One logic step (10 per second, from the Timer).
func _tick() -> void:
	if s.is_empty() or _over or _paused or _board == null:
		return
	var ev := BC.step(s)
	for e: String in ev:
		if e == "lit":
			Sfx.play("horn")
			_say(Loc.t("bchung_ev_lit"), 1.5)
		elif e == "gust":
			_say(Loc.t("bchung_ev_gust"), 1.5)
		elif e == "stage":
			Sfx.play("win")
	_after()


# ---- texts ------------------------------------------------------------------------------------------

func _hud_string() -> String:
	return Loc.t("bchung_st_" + str(s["stage"]))


func _guest_string() -> String:
	var c := BC.customer(str((s["orders"] as Array)[mini(int(s["cake"]), int(s["cakes_total"]) - 1)]))
	return Loc.t("bchung_customer") % [int(s["cake"]) + 1, int(s["cakes_total"]), Loc.pick(c.get("who", {})), Loc.pick(c.get("line", {}))]


func _status_string() -> String:
	var st := str(s["stage"])
	var t := ""
	match st:
		"pick":
			t = ""
		"fire":
			t = Loc.t("bchung_fs_" + BC.fire_state(s))
			if bool(s["lit"]):
				t += " · " + Loc.t("bchung_clock") % [BC.boil_hours(s), 10]
		"fill":
			t = Loc.t("bchung_layers") % [mini(int(s["layer"]) + 1, BC.LAYERS.size()), BC.LAYERS.size()]
		"wrap":
			t = Loc.t("bchung_wrap_hint")
		"leaf":
			t = (Loc.t("bchung_leaf_next") % int(s["leaf_next"])) if int(s["leaf_next"]) <= 4 else ""
		"press":
			t = Loc.t("bchung_squash")
	return t


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var ht := _hud_string()
	if ht != _hud_text:
		_hud_text = ht
		_hud.text = ht
	_set_text(_step_lbl, "%d/%d" % [mini(int(s["pi"]) + 1, (s["plan"] as Array).size()), (s["plan"] as Array).size()])
	if _guest:
		_set_text(_guest, _guest_string())
		_set_text(_time_lbl, Loc.t("bchung_time") % BC.seconds_left(s))
	var stt := _status_string()
	_board.status = stt
	_board.queue_redraw()


## Runs ten times a second: a text is only set when it changes.
func _set_text(l: Label, words: String) -> void:
	if l.text != words:
		l.text = words


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	if _over:
		return
	_over = true
	_timer.stop()
	var st := BC.stars(s)
	var sc := BC.score(s)
	var k := BC.key(s)
	var stars := _map("banhchung_stars").duplicate()
	var best := _map("banhchung_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	if not stars.has(k) or int(stars.get(k, 0)) < st:
		stars[k] = maxi(int(stars.get(k, 0)), st)
	if new_best or not best.has(k):
		best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("banhchung_stars", stars)
	Save.set_v("banhchung_best", best)
	Sfx.play("win" if bool(s["won"]) else "lose")
	_show_result(new_best and bool(s["won"]))


func _show_result(new_best: bool) -> void:
	_clear()
	var won := bool(s["won"])
	var best := int(_map("banhchung_best").get(BC.key(s), 0))
	var stats: Array = []
	if not won and str(s["why"]) != "":
		stats.append(Loc.t("bchung_lose_" + str(s["why"])))
	stats.append(Loc.t("bchung_square") % int(s["sq"]))
	if bool(s["many"]):
		var served: Array = s["cake_scores"]
		var parts: Array = []
		for i in served.size():
			parts.append("%s: %d" % [Loc.pick(BC.customer(str((s["orders"] as Array)[i])).get("who", {})), int(served[i])])
		stats.append(Loc.t("bchung_served") % [served.size(), int(s["cakes_total"])] + (" (" + ", ".join(parts) + ")" if parts.size() > 0 else ""))
	else:
		var p := BC.parts(s)
		var mx: Dictionary = p["max"]
		stats.append(Loc.t("bchung_parts") % [int(p["ingr"]), int(mx["ingr"]), int(p["leaf"]), int(mx["leaf"]), int(p["fill"]), int(mx["fill"]), int(p["wrap"]), int(mx["wrap"]), int(p["fire"]), int(mx["fire"]), int(p["press"]), int(mx["press"])])
	if not won:
		stats.append(Loc.t("bchung_tip"))
	var buttons: Array = [[Loc.t("bchung_exit"), _show_home, "quiet"], [Loc.t("bchung_restart"), restart, ""]]
	if won and li + 1 < BC.level_count():
		buttons.append([Loc.t("bchung_next"), open_level.bind(li + 1), "primary"])
	Shell.finish(_body, {"won": won, "head": Loc.t("bchung_win" if won else "bchung_lose"), "score": BC.score(s), "stars": BC.stars(s),
		"best": Loc.t("bchung_new_best") if new_best else (Loc.t("bchung_best_line") % best if best > 0 else ""), "new_best": new_best,
		"stats": stats, "learn_title": Loc.t("bchung_learned"), "learn": BC.facts(li), "note": Loc.t("bchung_draft"), "buttons": buttons})
