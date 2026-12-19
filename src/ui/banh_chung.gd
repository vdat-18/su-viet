extends Control
## "Goi banh chung" (wrap a banh chung): a gentle cooking game for small children. One cake = pick the right things, lay the
## leaves, fill the layers (stop the meter), tie it (drag the bar), keep the fire (a few real seconds stand for ~10 hours),
## press it. Level 4 is "Many cakes": three customers, each with a request, against the clock.
## The Lang Lieu story is a LEGEND (low historical evidence) and the game says so. Logic: src/core/banh_chung_logic.gd.
## Data: src/data/banh_chung.json (AI draft, needs a teacher's review). Strings: src/data/ui/banh_chung.json (keys bchung_*).
## One drawn board (_draw) redrawn only when something changes; a 10 Hz Timer runs only while a meter, the fire or the
## customers' clock is running. Nothing runs in _process.
## Save keys: banhchung_stars {"n_l1": 0-3, "e_l1": ...}, banhchung_best {same keys: score}, banhchung_easy (bool).
## Keys: arrows pick a cell / move the bar, Enter or Space do the main action, P pauses, R restarts.
## Args: back (scene to return to, default "explore"), level (int: start that level), easy (bool).

const BC := preload("res://src/core/banh_chung_logic.gd")
const TICK := 0.1
const STRIP := 30.0

const C_PAPER := Color(0.98, 0.94, 0.84)
const C_LEAF := Color("3f8a3a")
const C_LEAF_D := Color("2c6228")
const C_RICE := Color("f3ead2")
const C_BEAN := Color("c9b04a")
const C_MEAT := Color("e0a090")
const C_GOLD := Color("d9a12b")
const C_BROWN := Color("5a3a1c")
const C_RED := Color("b0302a")
const C_OKZ := Color(0.30, 0.65, 0.30, 0.55)
const C_NEARZ := Color(0.85, 0.75, 0.30, 0.35)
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

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(280, 120)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func stage() -> String:
		return "" if s.is_empty() else str(s["stage"])

	# ---- geometry ----------------------------------------------------------------------------------
	func _pick_cols() -> int:
		return clampi(int(size.x / 118.0), 3, 6)

	func _pick_cell(p: Vector2) -> int:
		var n := (s["pile"] as Array).size()
		var cols := _pick_cols()
		var rows := int(ceil(float(n) / cols))
		var top := STRIP + 4.0
		if p.y < top:
			return -1
		var i := int((p.y - top) / ((size.y - top) / rows)) * cols + int(p.x / (size.x / cols))
		return i if i >= 0 and i < n and p.x < size.x else -1

	func _leaf_box() -> Rect2:
		var q := minf(size.y - STRIP - 8.0, size.x * 0.5)
		return Rect2((size.x - q) * 0.5, STRIP + 4.0, q, q)

	func _leaf_cell(p: Vector2) -> int:
		var r := _leaf_box()
		if not r.has_point(p):
			return -1
		return (1 if p.x > r.position.x + r.size.x * 0.5 else 0) + (2 if p.y > r.position.y + r.size.y * 0.5 else 0)

	func _wrap_bar() -> Rect2:
		return Rect2(size.x * 0.46, STRIP + 44.0, size.x * 0.5, 26.0)

	func _wrap_val(x: float) -> int:
		var r := _wrap_bar()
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
	func _t(text: String, x: float, y: float, sz: int, col: Color = Color("2b1d10"), maxw: float = -1.0, al: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
		var f := get_theme_default_font()
		draw_string(f, Vector2(x, y + f.get_ascent(sz)), text, al as HorizontalAlignment, maxw, sz, col)

	func _check(c: Vector2, r: float, col: Color) -> void:
		draw_polyline(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.3, r * 0.7), c + Vector2(r, -r * 0.8)]), col, maxf(2.5, r * 0.35))

	func _cross(c: Vector2, r: float, col: Color) -> void:
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), col, maxf(2.5, r * 0.35))
		draw_line(c + Vector2(r, -r), c + Vector2(-r, r), col, maxf(2.5, r * 0.35))

	func _meter(r: Rect2, lo_t: String, hi_t: String, good_t: String) -> void:
		draw_rect(r, Color(1, 1, 1, 0.85))
		var cw := r.size.x / (BC.M + 1)
		var mc := int(s["mc"])
		var hw := int(s["mhw"])
		if bool(s["mon"]):
			var n0 := maxi(0, mc - hw - 2)
			var n1 := mini(BC.M, mc + hw + 2)
			draw_rect(Rect2(r.position.x + n0 * cw, r.position.y, (n1 - n0 + 1) * cw, r.size.y), C_NEARZ)
			var z := Rect2(r.position.x + (mc - hw) * cw, r.position.y, (hw * 2 + 1) * cw, r.size.y)
			draw_rect(z, C_OKZ)
			draw_rect(z, Color("2c6228"), false, 2.0)
			_t(good_t, z.position.x - 30, r.position.y - 19, 16, Color("2c6228"), z.size.x + 60, HORIZONTAL_ALIGNMENT_CENTER)
			var mx := r.position.x + (int(s["mpos"]) + 0.5) * cw
			draw_line(Vector2(mx, r.position.y - 3), Vector2(mx, r.end.y + 3), C_RED, 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(mx - 8, r.end.y + 12), Vector2(mx + 8, r.end.y + 12), Vector2(mx, r.end.y + 2)]), C_RED)
		else:
			draw_rect(r, Color(0.5, 0.5, 0.5, 0.18))
		draw_rect(r, C_BROWN, false, 2.0)
		_t(lo_t, r.position.x, r.end.y + 6, 15, Color(C_BROWN, 0.9))
		_t(hi_t, r.position.x, r.end.y + 6, 15, Color(C_BROWN, 0.9), r.size.x, HORIZONTAL_ALIGNMENT_RIGHT)

	func _bar(r: Rect2, frac: float, col: Color, band_lo: float = -1.0, band_hi: float = -1.0, band_t: String = "") -> void:
		draw_rect(r, Color(1, 1, 1, 0.85))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), Color(col, 0.55))
		if band_lo >= 0.0:
			var br := Rect2(r.position.x + r.size.x * band_lo, r.position.y, r.size.x * (band_hi - band_lo), r.size.y)
			draw_rect(br, Color(0.3, 0.65, 0.3, 0.30))
			draw_rect(br, Color("2c6228"), false, 2.0)
			if band_t != "":
				_t(band_t, br.position.x - 30, r.position.y - 17, 15, Color("2c6228"), br.size.x + 60, HORIZONTAL_ALIGNMENT_CENTER)
		var mx := r.position.x + r.size.x * clampf(frac, 0.0, 1.0)
		draw_line(Vector2(mx, r.position.y - 3), Vector2(mx, r.end.y + 3), C_RED, 4.0)
		draw_rect(r, C_BROWN, false, 2.0)

	func _square(r: Rect2, layers: Array, cur: int) -> void:
		# cake cross-section: layers from the bottom up
		draw_rect(r, C_LEAF)
		var inner := r.grow(-r.size.x * 0.08)
		var lh := inner.size.y / BC.LAYERS.size()
		for i in BC.LAYERS.size():
			var y := inner.end.y - (i + 1) * lh
			var lr := Rect2(inner.position.x, y, inner.size.x, lh)
			if i < layers.size():
				var id := str(BC.LAYERS[i])
				draw_rect(lr, C_RICE if id == "nep" else (C_BEAN if id == "dau" else C_MEAT))
				var q := int(layers[i])
				if q < 2:
					draw_line(lr.position + Vector2(3, lh * 0.5), lr.end - Vector2(3, lh * 0.5), Color(C_BROWN, 0.6), 2.0)   # a wobbly layer
				draw_rect(lr, Color(C_BROWN, 0.5), false, 1.0)
			elif i == cur:
				draw_rect(lr, Color(1, 1, 1, 0.35))
				draw_rect(lr, C_GOLD, false, 3.0)
			else:
				draw_rect(lr, Color(0, 0, 0, 0.12))
		draw_rect(r, C_LEAF_D, false, 3.0)

	# ---- main draw ---------------------------------------------------------------------------------
	func _draw() -> void:
		if s.is_empty():
			return
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), C_PAPER)
		draw_rect(Rect2(0, 0, w, STRIP), Color(0.93, 0.87, 0.70))
		var st := stage()
		match st:
			"pick":
				_draw_pick(w, h)
			"leaf":
				_draw_leaf(w, h)
			"fill":
				_draw_fill(w, h)
			"wrap":
				_draw_wrap(w, h)
			"fire":
				_draw_fire(w, h)
			"press":
				_draw_press(w, h)
		if st != "pick":
			_t(status, 10, 3, 18, Color("2b1d10"), w - 20)
		draw_rect(Rect2(0, 0, w, h), C_BROWN, false, 2.0)
		if paused:
			draw_rect(Rect2(0, STRIP, w, h - STRIP), Color(0.1, 0.1, 0.15, 0.55))
			_banner(Loc.t("bchung_paused"), Vector2(w * 0.5, h * 0.5), 34)
		elif msg != "":
			_banner(msg, Vector2(w * 0.5, STRIP + 24.0), 20)

	func _banner(text: String, center: Vector2, fsz: int) -> void:
		var f := get_theme_default_font()
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var r := Rect2(center.x - tw.x * 0.5 - 14, center.y - tw.y * 0.5 - 6, tw.x + 28, tw.y + 12)
		draw_rect(r, Color(0.12, 0.08, 0.04, 0.9))
		draw_rect(r, C_GOLD, false, 2.0)
		draw_string(f, Vector2(r.position.x + 14, r.position.y + 6 + f.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)

	func _draw_pick(w: float, h: float) -> void:
		var pile: Array = s["pile"]
		var picked: Array = s["picked"]
		# strip: the five things we need, each with a tick box
		var need_ids: Array = []
		for it: Dictionary in BC.items():
			if bool(it["ok"]):
				need_ids.append(str(it["id"]))
		var cw5 := w / need_ids.size()
		for k in need_ids.size():
			var got := false
			for i in pile.size():
				if bool(picked[i]) and str(BC.pile_item(s, i)["id"]) == need_ids[k]:
					got = true
			var bx := k * cw5 + 6.0
			draw_rect(Rect2(bx, 6, 18, 18), Color.WHITE)
			draw_rect(Rect2(bx, 6, 18, 18), C_BROWN, false, 2.0)
			if got:
				_check(Vector2(bx + 9, 15), 7.0, C_LEAF_D)
			_t(Loc.pick(BC.item_name(need_ids[k])), bx + 24, 4, 16, Color("2b1d10") if not got else Color(C_BROWN, 0.55), cw5 - 30)
		var n := pile.size()
		var cols := _pick_cols()
		var rows := int(ceil(float(n) / cols))
		var top := STRIP + 4.0
		var cw := w / cols
		var ch := (h - top) / rows
		for i in n:
			var r := Rect2((i % cols) * cw + 3, top + (i / cols) * ch + 3, cw - 6, ch - 6)
			var it: Dictionary = BC.pile_item(s, i)
			var got2 := bool(picked[i])
			draw_rect(r, Color(0.85, 0.92, 0.80) if got2 else Color(1, 1, 1, 0.92))
			draw_rect(r, C_BROWN, false, 2.0)
			var rad := minf(ch * 0.22, 15.0)
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + rad + 5), rad, ITEM_COL.get(str(it["id"]), Color.GRAY))
			draw_arc(Vector2(r.position.x + r.size.x * 0.5, r.position.y + rad + 5), rad, 0, TAU, 20, C_BROWN, 1.5)
			_t(Loc.pick(it["name"]), r.position.x + 2, r.position.y + rad * 2 + 8, 17, Color("2b1d10"), r.size.x - 4, HORIZONTAL_ALIGNMENT_CENTER)
			if got2:
				_check(Vector2(r.end.x - 16, r.position.y + 16), 9.0, C_LEAF_D)
			if i == int(s["bad_tap"]):
				draw_rect(r, Color(C_RED, 0.22))
				_cross(Vector2(r.end.x - 16, r.position.y + 16), 8.0, C_RED)
			if has_focus() and i == cursor:
				draw_rect(r.grow(-1), C_GOLD, false, 4.0)

	func _draw_leaf(w: float, h: float) -> void:
		var r := _leaf_box()
		var nums: Array = s["leaf_nums"]
		var done: Array = s["leaf_done"]
		draw_rect(r, Color(0.88, 0.80, 0.62))
		for q in 4:
			var qr := Rect2(r.position.x + (q % 2) * r.size.x * 0.5, r.position.y + (q / 2) * r.size.y * 0.5, r.size.x * 0.5, r.size.y * 0.5)
			var d := bool(done[q])
			draw_rect(qr.grow(-3), C_LEAF if d else Color(1, 1, 1, 0.55))
			draw_rect(qr.grow(-3), C_LEAF_D if d else C_BROWN, false, 2.0)
			if d:
				draw_line(qr.position + Vector2(8, qr.size.y * 0.5), qr.end - Vector2(8, qr.size.y * 0.5), C_LEAF_D, 2.0)
				_check(qr.get_center(), minf(qr.size.x, qr.size.y) * 0.2, Color.WHITE)
			else:
				_t(str(int(nums[q])), qr.position.x, qr.get_center().y - 16, 32, C_BROWN, qr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			if has_focus() and q == cursor:
				draw_rect(qr.grow(-1), C_GOLD, false, 4.0)
		draw_rect(r, C_BROWN, false, 3.0)

	func _draw_fill(w: float, h: float) -> void:
		var q := minf(h - STRIP - 10.0, w * 0.34)
		var sq := Rect2(w * 0.04, STRIP + 6.0, q, q)
		_square(sq, s["fill_q"], int(s["layer"]))
		var mx := sq.end.x + 24.0
		var mr := Rect2(mx, STRIP + 46.0, w - mx - 16.0, 24.0)
		var layer := int(s["layer"])
		var head := ""
		if str(s["fphase"]) == "choose":
			head = Loc.t("bchung_fill_choose") % [layer + 1, BC.LAYERS.size(), Loc.pick(BC.item_name(BC.layer_need(s)))]
		else:
			head = Loc.t("bchung_fill_stop") % [Loc.pick(BC.item_name(BC.layer_need(s)))]
		if bool(s["many"]) and BC.layer_need(s) == "thit":
			head += " (" + Loc.t("bchung_ask_" + str(s["ask"])) + ")"
		_t(head, mx, STRIP + 8, 18, C_BROWN, w - mx - 8)
		_meter(mr, Loc.t("bchung_less"), Loc.t("bchung_more"), Loc.t("bchung_just_right"))

	func _draw_wrap(w: float, h: float) -> void:
		var q := minf(h - STRIP - 10.0, w * 0.34)
		var sq := Rect2(w * 0.05, STRIP + 6.0, q, q)
		draw_rect(sq, C_LEAF)
		draw_rect(sq.grow(-q * 0.12), Color(C_LEAF_D, 0.8))
		draw_rect(sq, C_LEAF_D, false, 3.0)
		var done := (s["wq"] as Array).size()
		var tot := int(s["ties_total"])
		for k in done:
			var pos := 0.33 + 0.34 * k
			draw_line(Vector2(sq.position.x, sq.position.y + q * pos), Vector2(sq.end.x, sq.position.y + q * pos), C_GOLD, 5.0)
			draw_line(Vector2(sq.position.x + q * pos, sq.position.y), Vector2(sq.position.x + q * pos, sq.end.y), C_GOLD, 5.0)
		_t(Loc.t("bchung_wrap_count") % [mini(done + 1, tot), tot], w * 0.46, STRIP + 8, 19, C_BROWN, w * 0.5)
		var br := _wrap_bar()
		var wc := float(s["wc"]) / 100.0
		var hw := float(s["whw"]) / 100.0
		draw_rect(br, Color(1, 1, 1, 0.85))
		draw_rect(Rect2(br.position.x + br.size.x * (wc - hw * 2.0), br.position.y, br.size.x * hw * 4.0, br.size.y), C_NEARZ)
		var zr := Rect2(br.position.x + br.size.x * (wc - hw), br.position.y, br.size.x * hw * 2.0, br.size.y)
		draw_rect(zr, C_OKZ)
		draw_rect(zr, Color("2c6228"), false, 2.0)
		_t(Loc.t("bchung_just_right"), zr.position.x - 30, br.position.y - 18, 15, Color("2c6228"), zr.size.x + 60, HORIZONTAL_ALIGNMENT_CENTER)
		var vx := br.position.x + br.size.x * float(s["wval"]) / 100.0
		draw_line(Vector2(vx, br.position.y - 4), Vector2(vx, br.end.y + 4), C_RED, 5.0)
		draw_colored_polygon(PackedVector2Array([Vector2(vx - 9, br.end.y + 14), Vector2(vx + 9, br.end.y + 14), Vector2(vx, br.end.y + 3)]), C_RED)
		draw_rect(br, C_BROWN, false, 2.0)
		_t(Loc.t("bchung_loose"), br.position.x, br.end.y + 18, 15, Color(C_BROWN, 0.9))
		_t(Loc.t("bchung_tight"), br.position.x, br.end.y + 18, 15, Color(C_BROWN, 0.9), br.size.x, HORIZONTAL_ALIGNMENT_RIGHT)

	func _draw_fire(w: float, h: float) -> void:
		var fire := int(s["fire"])
		var water := int(s["water"])
		# the pot
		var pw := minf(w * 0.28, h - STRIP - 14.0)
		var px := w * 0.05
		var py := STRIP + 8.0
		var pot := Rect2(px, py + pw * 0.1, pw, pw * 0.55)
		draw_rect(pot, Color("3a3a42"))
		var wl := pot.size.y * float(water) / BC.WATER_MAX
		draw_rect(Rect2(pot.position.x + 3, pot.end.y - wl, pot.size.x - 6, wl), Color(0.3, 0.55, 0.9, 0.55))
		draw_rect(Rect2(pot.position.x - 4, pot.position.y - 5, pot.size.x + 8, 8), Color("55555d"))
		draw_rect(Rect2(pot.position.x + 6, pot.position.y + pot.size.y * 0.15, pot.size.x - 12, pot.size.y * 0.22), Color(C_LEAF, 0.0))
		# flames grow with the fire
		var fh := (pw * 0.34) * float(fire) / BC.FIRE_MAX
		for k in 3:
			var fx := pot.position.x + pot.size.x * (0.2 + 0.3 * k)
			draw_colored_polygon(PackedVector2Array([Vector2(fx - 9, pot.end.y + pw * 0.3), Vector2(fx + 9, pot.end.y + pw * 0.3), Vector2(fx, pot.end.y + pw * 0.3 - maxf(4.0, fh))]), Color("e8622a") if fire > 0 else Color(0.5, 0.5, 0.5, 0.4))
		draw_rect(Rect2(pot.position.x, pot.end.y + pw * 0.3, pot.size.x, 6), C_BROWN)
		# gauges
		var gx := px + pw + 28.0
		var gw := w - gx - 16.0
		var lo := float(s["lo"]) / BC.FIRE_MAX
		var hi := float(s["hi"]) / BC.FIRE_MAX
		_t(Loc.t("bchung_gauge_fire"), gx, STRIP + 4, 16, C_BROWN, gw)
		_bar(Rect2(gx, STRIP + 36.0, gw, 22.0), float(fire) / BC.FIRE_MAX, Color("e8622a"), lo, hi, Loc.t("bchung_just_right"))
		_t(Loc.t("bchung_gauge_water"), gx, STRIP + 62, 16, C_BROWN, gw)
		_bar(Rect2(gx, STRIP + 82.0, gw, 14.0), float(water) / BC.WATER_MAX, Color("3a7fd0"), float(BC.WATER_MIN) / BC.WATER_MAX, 1.0, "")
		if h > STRIP + 150.0:
			_bar(Rect2(gx, STRIP + 112.0, gw, 12.0), float(int(s["ft"])) / maxi(1, int(s["D"])), C_LEAF)

	func _draw_press(w: float, h: float) -> void:
		var q := minf(h - STRIP - 10.0, w * 0.34)
		var sq := Rect2(w * 0.05, STRIP + 6.0 + q * 0.12, q, q * 0.88)
		draw_rect(sq, C_LEAF)
		draw_rect(sq.grow(-q * 0.1), Color(C_LEAF_D, 0.8))
		draw_rect(sq, C_LEAF_D, false, 3.0)
		draw_rect(Rect2(sq.position.x - 6, sq.position.y - q * 0.1, sq.size.x + 12, q * 0.1), C_BROWN)
		var mx := sq.end.x + 24.0
		_t(Loc.t("bchung_press_hint"), mx, STRIP + 8, 19, C_BROWN, w - mx - 8)
		_meter(Rect2(mx, STRIP + 46.0, w - mx - 16.0, 24.0), Loc.t("bchung_soft"), Loc.t("bchung_hard"), Loc.t("bchung_just_right"))


var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var easy := false
var _body: VBoxContainer
var _board: Board
var _hud: Label
var _ctl: HBoxContainer
var _timer: Timer
var _paused := false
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
	var content := UI.page(self, Loc.t("bchung_title"), str(args.get("back", "explore")))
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
	if BC.level_count() == 0:
		_body.add_child(UI.label(Loc.t("bchung_empty"), 26, UI.RED))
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


func _clear() -> void:
	if _timer:
		_timer.stop()
	_board = null
	_hud = null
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
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("bchung_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("bchung_legend_note"), 19, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("bchung_mode"), 22, UI.INDIGO))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	vb.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var sel := easy == mode_easy
		var mb := UI.button(("[x] " if sel else "[ ] ") + Loc.t("bchung_mode_easy" if mode_easy else "bchung_mode_normal"), func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		mrow.add_child(mb)
	var n := BC.level_count()
	var cleared := 0
	var total := 0
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("bchung_progress") % [cleared, n, total], 20, UI.INDIGO))
	var first: Button = null
	for i in n:
		var lv: Dictionary = BC.levels()[i]
		var txt: String
		if unlocked(i):
			var key := ("e_" if easy else "n_") + _lid(i)
			var tail := (Loc.t("bchung_level_stars") % [stars_of(i, easy), best_of(i, easy)]) if _map("banhchung_stars").has(key) else Loc.t("bchung_level_new")
			var goal := Loc.t("bchung_level_goal_many") if str(lv.get("mode", "single")) == "many" else Loc.t("bchung_level_goal")
			txt = "%s  (%s)\n%s" % [Loc.t("bchung_level_btn") % [i + 1, Loc.pick(lv["name"])], tail, goal]
		else:
			txt = Loc.t("bchung_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_level(i), Vector2(0, 72))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if unlocked(i) and (i + 1 >= n or not unlocked(i + 1)):
			first = b   # focus the newest open level
	vb.add_child(UI.label(Loc.t("bchung_draft"), 16, Color(UI.INK, 0.7)))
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
	_hud = UI.label("", 19, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true)
	_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_hud)
	top.add_child(UI.button(Loc.t("bchung_exit"), _show_home, Vector2(110, 56)))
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
				var b := UI.button(Loc.pick(BC.item_name(ing)), func(): choose(ing), Vector2(0, 56))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_ctl.add_child(b)
				_ing_btns[ing] = b
			_stop_btn = UI.primary(UI.button(Loc.t("bchung_pour"), stop, Vector2(0, 56)))
			_stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_stop_btn)
		"wrap":
			_tie_btn = UI.primary(UI.button(Loc.t("bchung_tie"), tie, Vector2(0, 56)))
			_tie_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_tie_btn)
		"fire":
			var wb := UI.primary(UI.button(Loc.t("bchung_wood"), wood, Vector2(0, 56)))
			wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(wb)
			var wa := UI.button(Loc.t("bchung_water"), water, Vector2(0, 56))
			wa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(wa)
			_pause_btn = UI.button(Loc.t("bchung_pause"), toggle_pause, Vector2(0, 56))
			_pause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ctl.add_child(_pause_btn)
		"press":
			_stop_btn = UI.primary(UI.button(Loc.t("bchung_press"), stop, Vector2(0, 56)))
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
	var st := str(s["stage"])
	var plan: Array = s["plan"]
	var t := Loc.t("bchung_step") % [int(s["pi"]) + 1, plan.size(), Loc.t("bchung_st_" + st)]
	if bool(s["many"]):
		var c := BC.customer(str((s["orders"] as Array)[mini(int(s["cake"]), int(s["cakes_total"]) - 1)]))
		t = Loc.t("bchung_customer") % [int(s["cake"]) + 1, int(s["cakes_total"]), Loc.pick(c.get("who", {})), Loc.pick(c.get("line", {}))] + "\n" + t
	return t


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
	if bool(s["many"]):
		t = (Loc.t("bchung_time") % BC.seconds_left(s)) + ((" · " + t) if t != "" else "")
	return t


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var ht := _hud_string()
	if ht != _hud_text:
		_hud_text = ht
		_hud.text = ht
	var stt := _status_string()
	_board.status = stt
	_board.queue_redraw()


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
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_board = null
	_hud = null
	_ctl = null
	var won := bool(s["won"])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("bchung_win" if won else "bchung_lose"), 34, UI.GREEN if won else UI.RED))
	if not won and str(s["why"]) != "":
		vb.add_child(UI.label(Loc.t("bchung_lose_" + str(s["why"])), 22, UI.INK))
	var star_row := UI.stars(BC.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var best := _map("banhchung_best")
	var line := Loc.t("bchung_score") % BC.score(s)
	line += " · " + Loc.t("bchung_best_line") % int(best.get(BC.key(s), 0))
	if new_best:
		line += " · " + Loc.t("bchung_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("bchung_square") % int(s["sq"]), 22, UI.INK))
	if bool(s["many"]):
		var parts: Array = []
		var orders: Array = s["orders"]
		for i in (s["cake_scores"] as Array).size():
			parts.append("%s: %d" % [Loc.pick(BC.customer(str(orders[i])).get("who", {})), int(s["cake_scores"][i])])
		vb.add_child(UI.label(Loc.t("bchung_served") % [(s["cake_scores"] as Array).size(), int(s["cakes_total"])] + (" (" + ", ".join(parts) + ")" if parts.size() > 0 else ""), 20, Color(UI.INK, 0.85)))
	else:
		var p := BC.parts(s)
		var mx: Dictionary = p["max"]
		vb.add_child(UI.label(Loc.t("bchung_parts") % [int(p["ingr"]), int(mx["ingr"]), int(p["leaf"]), int(mx["leaf"]), int(p["fill"]), int(mx["fill"]), int(p["wrap"]), int(mx["wrap"]), int(p["fire"]), int(mx["fire"]), int(p["press"]), int(mx["press"])], 19, Color(UI.INK, 0.85)))
	if not won:
		vb.add_child(UI.label(Loc.t("bchung_tip"), 20, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("bchung_learned"), 24, UI.RED))
	for f: Dictionary in BC.facts(li):
		learn.add_child(UI.label(Loc.pick(f), 22, UI.INK))
	learn.add_child(UI.label(Loc.t("bchung_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	# buttons stay outside the scroll area: they are always on screen
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.button(Loc.t("bchung_restart"), restart, Vector2(0, 56))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	if won and li + 1 < BC.level_count():
		var nx := UI.primary(UI.button(Loc.t("bchung_next"), func(): open_level(li + 1), Vector2(0, 56)))
		nx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nx)
		nx.grab_focus()
	else:
		again.grab_focus()
	var ex := UI.button(Loc.t("bchung_exit"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)
