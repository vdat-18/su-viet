extends Control
## "Xep khoi xay thanh" (Block Builder): an 8x8 block puzzle. Pick one of 3 blocks (tap it or drag it), put it on the
## grid, full rows / columns are cleared. The score builds a small citadel and opens heritage cards (Co Loa, Thang Long,
## Ho citadel, Hue). Modes: Normal, Easy (small blocks, 3 undos), Daily challenge (same seed for the whole day).
## One drawn Control (grid, tray, citadel): no node per cell, no _process (it only redraws on input / a short tween).
## Logic: src/core/block_logic.gd. Data: src/data/block_build.json (AI draft, needs a teacher's review).
## Save keys: bb_best {"n"|"e"|"d": score}, bb_daily {"YYYYMMDD": score}, bb_cards [card ids], bb_mode (String).
## Keys: arrows move the cursor, 1/2/3 pick a block, Enter / Space place it, Z undoes, R restarts.
## Args: back (scene to return to, default "explore"), mode ("n" | "e" | "d"), play (bool: start at once).

const BL := preload("res://src/core/block_logic.gd")

const TILE_COL := [Color("b5532f"), Color("8f9690"), Color("c9a24a")]
const TILE_DARK := Color(0.16, 0.1, 0.05)
const C_BOARD := Color("e9dcc0")
const C_LINE := Color("b8a581")


## The drawn, tappable board. Emits placed(slot, row, col) and picked(slot).
class Board extends Control:
	signal placed(slot: int, row: int, col: int)
	signal picked(slot: int)
	var s: Dictionary = {}
	var sel := -1
	var cursor := Vector2i(3, 3)
	var msg := ""
	var flash_cells: Array = []
	var flash := 0.0:
		set(v):
			flash = v
			queue_redraw()
	var _drag := false
	var _pt := Vector2.ZERO
	var _hover := Vector2i(-1, -1)

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(320, 200)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	# ---- layout ----
	func lay() -> Dictionary:
		var w := size.x
		var h := size.y
		var gap := 10.0
		var tray_w := clampf(w * 0.2, 90.0, 200.0)
		var cit_w := clampf(w * 0.27, 120.0, 300.0)
		var g := maxf(minf(h, w - tray_w - cit_w - 2.0 * gap), 120.0)
		var cell := floorf(g / BL.N)
		g = cell * BL.N
		var gr := Rect2(0, 0, g, g)
		var tray := Rect2(g + gap, 0, tray_w, h)
		var cit := Rect2(tray.end.x + gap, 0, maxf(w - tray.end.x - gap, 60.0), h)
		return {"grid": gr, "cell": cell, "tray": tray, "cit": cit}

	func slot_rect(k: int, tray: Rect2) -> Rect2:
		var sh := (tray.size.y - 2.0 * 6.0) / 3.0
		return Rect2(tray.position.x, tray.position.y + k * (sh + 6.0), tray.size.x, sh)

	func slot_at(p: Vector2) -> int:
		var L := lay()
		for k in 3:
			if slot_rect(k, L["tray"]).has_point(p):
				return k
		return -1

	func cell_at(p: Vector2) -> Vector2i:
		var L := lay()
		var gr: Rect2 = L["grid"]
		if not gr.has_point(p):
			return Vector2i(-1, -1)
		var cs: float = L["cell"]
		return Vector2i(int((p.y - gr.position.y) / cs), int((p.x - gr.position.x) / cs))

	## Top-left cell of the piece when its box is centred on cell (r, c).
	func centred(piece: int, r: int, c: int) -> Vector2i:
		var d := BL.dims(piece)
		return Vector2i(r - (d.y - 1) / 2, c - (d.x - 1) / 2)

	## Top-left cell for a dragged piece whose finger is at p (the piece floats above the finger).
	func anchor_drag(piece: int, p: Vector2) -> Vector2i:
		var L := lay()
		var cs: float = L["cell"]
		var gr: Rect2 = L["grid"]
		var d := BL.dims(piece)
		var tl := Vector2(p.x - d.x * cs * 0.5, p.y - cs * 1.6 - d.y * cs * 0.5)
		return Vector2i(roundi((tl.y - gr.position.y) / cs), roundi((tl.x - gr.position.x) / cs))

	# ---- input ----
	func _gui_input(e: InputEvent) -> void:
		if s.is_empty():
			return
		var mb := e as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				grab_focus()
				var k := slot_at(mb.position)
				if k >= 0:
					if int((s["hand"] as Array)[k]) >= 0:
						sel = k
						_drag = true
						_pt = mb.position
						picked.emit(k)
						queue_redraw()
					accept_event()
					return
				var cl := cell_at(mb.position)
				if cl.x >= 0:
					if sel >= 0 and int((s["hand"] as Array)[sel]) >= 0:
						var a := centred(int((s["hand"] as Array)[sel]), cl.x, cl.y)
						placed.emit(sel, a.x, a.y)
					else:
						placed.emit(-1, cl.x, cl.y)
					accept_event()
			else:
				if _drag:
					_drag = false
					var piece := int((s["hand"] as Array)[sel]) if sel >= 0 else -1
					if piece >= 0 and slot_at(mb.position) < 0:
						var a2 := anchor_drag(piece, mb.position)
						if BL.can_place(s["grid"], piece, a2.x, a2.y):
							placed.emit(sel, a2.x, a2.y)
					queue_redraw()
				accept_event()
			return
		var mm := e as InputEventMouseMotion
		if mm != null:
			if _drag:
				_pt = mm.position
				queue_redraw()
			elif sel >= 0:
				var h := cell_at(mm.position)
				if h != _hover:
					_hover = h
					queue_redraw()
			return
		var k2 := e as InputEventKey
		if k2 != null and k2.pressed and not k2.echo:
			_key(k2)

	func _key(k: InputEventKey) -> void:
		match k.keycode:
			KEY_LEFT:
				cursor.y = maxi(0, cursor.y - 1)
			KEY_RIGHT:
				cursor.y = mini(BL.N - 1, cursor.y + 1)
			KEY_UP:
				cursor.x = maxi(0, cursor.x - 1)
			KEY_DOWN:
				cursor.x = mini(BL.N - 1, cursor.x + 1)
			KEY_1, KEY_2, KEY_3:
				var slot: int = k.keycode - KEY_1
				if int((s["hand"] as Array)[slot]) >= 0:
					sel = slot
					picked.emit(slot)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if sel >= 0 and int((s["hand"] as Array)[sel]) >= 0:
					var a := centred(int((s["hand"] as Array)[sel]), cursor.x, cursor.y)
					placed.emit(sel, a.x, a.y)
				else:
					placed.emit(-1, cursor.x, cursor.y)
			_:
				return
		accept_event()
		queue_redraw()

	# ---- drawing ----
	func _tile(r: Rect2, v: int, a: float = 1.0) -> void:
		var rr := r.grow(-1.0)
		var base: Color = TILE_COL[clampi(v, 1, 3) - 1]
		draw_rect(rr, Color(base, a))
		var ln := Color(TILE_DARK, 0.55 * a)
		match v:
			1:   # brick
				draw_line(rr.position + Vector2(0, rr.size.y * 0.5), rr.position + Vector2(rr.size.x, rr.size.y * 0.5), ln, 1.0)
				draw_line(rr.position + Vector2(rr.size.x * 0.3, 0), rr.position + Vector2(rr.size.x * 0.3, rr.size.y * 0.5), ln, 1.0)
				draw_line(rr.position + Vector2(rr.size.x * 0.7, rr.size.y * 0.5), rr.position + Vector2(rr.size.x * 0.7, rr.size.y), ln, 1.0)
			2:   # stone: diagonal crack
				draw_line(rr.position + Vector2(rr.size.x * 0.15, rr.size.y * 0.85), rr.position + Vector2(rr.size.x * 0.85, rr.size.y * 0.15), ln, 1.5)
			_:   # sand block: cross
				var c := rr.get_center()
				draw_line(c - Vector2(rr.size.x * 0.22, 0), c + Vector2(rr.size.x * 0.22, 0), ln, 1.5)
				draw_line(c - Vector2(0, rr.size.y * 0.22), c + Vector2(0, rr.size.y * 0.22), ln, 1.5)
		draw_rect(rr, Color(TILE_DARK, 0.8 * a), false, 1.0)

	func _piece(piece: int, origin: Vector2, cs: float, a: float) -> void:
		var v := BL.tile_of(piece)
		for cell in BL.shape(piece):
			_tile(Rect2(origin + Vector2(int(cell[1]), int(cell[0])) * cs, Vector2(cs, cs)), v, a)

	func _ghost(piece: int, a: Vector2i, gr: Rect2, cs: float, ok: bool) -> void:
		var col := Color("2f8f3f") if ok else Color("c0392b")
		for cell in BL.shape(piece):
			var rr: int = a.x + int(cell[0])
			var cc: int = a.y + int(cell[1])
			if rr < 0 or rr >= BL.N or cc < 0 or cc >= BL.N:
				continue
			var r := Rect2(gr.position + Vector2(cc, rr) * cs, Vector2(cs, cs)).grow(-2.0)
			draw_rect(r, Color(col, 0.38))
			draw_rect(r, col, false, 2.0)
			if ok:   # a tick mark, so right / wrong is not only a colour
				var c := r.get_center()
				draw_polyline(PackedVector2Array([c + Vector2(-cs * 0.18, 0), c + Vector2(-cs * 0.04, cs * 0.14), c + Vector2(cs * 0.2, -cs * 0.14)]), col, 2.0)
			else:
				var c2 := r.get_center()
				var q := cs * 0.16
				draw_line(c2 + Vector2(-q, -q), c2 + Vector2(q, q), col, 2.0)
				draw_line(c2 + Vector2(q, -q), c2 + Vector2(-q, q), col, 2.0)

	func _draw() -> void:
		if s.is_empty():
			return
		var L := lay()
		var gr: Rect2 = L["grid"]
		var cs: float = L["cell"]
		var font := get_theme_default_font()
		var grid: Array = s["grid"]
		var hand: Array = s["hand"]
		# --- grid
		draw_rect(gr, C_BOARD)
		for i in range(BL.N + 1):
			draw_line(gr.position + Vector2(i * cs, 0), gr.position + Vector2(i * cs, gr.size.y), C_LINE, 1.0)
			draw_line(gr.position + Vector2(0, i * cs), gr.position + Vector2(gr.size.x, i * cs), C_LINE, 1.0)
		for r in BL.N:
			for c in BL.N:
				var v := int(grid[r * BL.N + c])
				if v != 0:
					_tile(Rect2(gr.position + Vector2(c, r) * cs, Vector2(cs, cs)), v)
		draw_rect(gr, TILE_DARK, false, 3.0)
		if flash > 0.01:
			for idx in flash_cells:
				var i2 := int(idx)
				draw_rect(Rect2(gr.position + Vector2(i2 % BL.N, i2 / BL.N) * cs, Vector2(cs, cs)), Color(1, 1, 0.7, flash))
		# --- ghost on the grid
		var piece_sel := int(hand[sel]) if sel >= 0 else -1
		if piece_sel >= 0 and not bool(s["over"]):
			if _drag:
				var ad := anchor_drag(piece_sel, _pt)
				_ghost(piece_sel, ad, gr, cs, BL.can_place(grid, piece_sel, ad.x, ad.y))
			elif _hover.x >= 0:
				var ah := centred(piece_sel, _hover.x, _hover.y)
				_ghost(piece_sel, ah, gr, cs, BL.can_place(grid, piece_sel, ah.x, ah.y))
		if has_focus() and not bool(s["over"]):
			draw_rect(Rect2(gr.position + Vector2(cursor.y, cursor.x) * cs, Vector2(cs, cs)).grow(-1.0), Color("d9a12b"), false, 3.0)
		# --- tray
		var tray: Rect2 = L["tray"]
		for k in 3:
			var sr := slot_rect(k, tray)
			var p := int(hand[k])
			var fits := p >= 0 and BL.fits_anywhere(grid, p)
			draw_rect(sr, Color(0.93, 0.89, 0.78) if p >= 0 else Color(0.85, 0.82, 0.74, 0.5))
			draw_rect(sr, Color("d9a12b") if k == sel and p >= 0 else C_LINE, false, 4.0 if k == sel and p >= 0 else 1.5)
			draw_string(font, sr.position + Vector2(6, 16), str(k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(TILE_DARK, 0.7))
			if p < 0:
				continue
			var d := BL.dims(p)
			var tc := minf(cs * 0.9, minf((sr.size.x - 14.0) / d.x, (sr.size.y - 14.0) / d.y))
			var org := sr.get_center() - Vector2(d.x, d.y) * tc * 0.5
			if _drag and k == sel:
				_piece(p, org, tc, 0.3)
			else:
				_piece(p, org, tc, 1.0 if fits else 0.4)
			if not fits:   # cannot be placed anywhere: a cross over the piece
				var cx := sr.get_center()
				draw_line(cx + Vector2(-12, -12), cx + Vector2(12, 12), Color("c0392b"), 3.0)
				draw_line(cx + Vector2(12, -12), cx + Vector2(-12, 12), Color("c0392b"), 3.0)
		# --- dragged piece floating above the finger
		if _drag and piece_sel >= 0:
			var dd := BL.dims(piece_sel)
			_piece(piece_sel, Vector2(_pt.x - dd.x * cs * 0.5, _pt.y - cs * 1.6 - dd.y * cs * 0.5), cs, 0.85)
		# --- citadel panel
		_draw_citadel(L["cit"], font)
		# --- banner / hint
		if msg != "":
			_banner(font, msg, Vector2(gr.size.x * 0.5, gr.size.y * 0.5), 24)

	func _banner(font: Font, text: String, center: Vector2, fsz: int) -> void:
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var r := Rect2(center.x - tw.x * 0.5 - 12, center.y - tw.y * 0.5 - 6, tw.x + 24, tw.y + 12)
		draw_rect(r, Color(0.12, 0.08, 0.04, 0.9))
		draw_rect(r, Color("d9a12b"), false, 2.0)
		draw_string(font, Vector2(r.position.x + 12, r.position.y + 6 + font.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)

	# ---- the citadel that grows with the score ----
	var _o := Vector2.ZERO
	var _u := 1.0

	func _p(x: float, y: float) -> Vector2:
		return _o + Vector2(x, y) * _u

	func _r(x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
		draw_rect(Rect2(_p(x0, y0), Vector2(x1 - x0, y1 - y0) * _u), col)

	func _poly(pts: Array, col: Color) -> void:
		var out := PackedVector2Array()
		for q in pts:
			out.append(_p(float(q[0]), float(q[1])))
		draw_colored_polygon(out, col)

	func _half_ellipse(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
		var pts: Array = []
		for i in 21:
			var a := PI * i / 20.0
			pts.append([cx - cos(a) * rx, cy - sin(a) * ry])
		_poly(pts, col)

	func _blocks(x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
		_r(x0, y0, x1, y1, col)
		var ln := Color(TILE_DARK, 0.5)
		var row := 0
		var y := y0
		while y < y1:
			draw_line(_p(x0, y), _p(x1, y), ln, 1.0)
			var x := x0 + (4.0 if row % 2 == 1 else 0.0)
			while x < x1:
				draw_line(_p(x, y), _p(x, minf(y + 4.0, y1)), ln, 1.0)
				x += 8.0
			y += 4.0
			row += 1

	func _roof(x0: float, x1: float, y: float, h: float, col: Color) -> void:
		_poly([[x0 - 3, y], [x1 + 3, y], [x1 - 1, y - h], [x0 + 1, y - h]], col)
		draw_line(_p(x0 - 3, y), _p(x1 + 3, y), Color(TILE_DARK, 0.7), 1.5)

	func _draw_citadel(cr: Rect2, font: Font) -> void:
		var score := int(s["score"])
		var open := BL.cards_open(score)
		var cards: Array = BL.milestones()
		# text lines
		draw_string(font, cr.position + Vector2(0, 26), Loc.t("bb_score") % score, HORIZONTAL_ALIGNMENT_LEFT, cr.size.x, 26, Color("2b2b6b"))
		draw_string(font, cr.position + Vector2(0, 46), Loc.t("bb_best_short") % maxi(best, score), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x, 16, Color(TILE_DARK, 0.8))
		var pic := Rect2(cr.position.x, cr.position.y + 54.0, cr.size.x, maxf(cr.size.y - 54.0 - 62.0, 50.0))
		_u = minf(pic.size.x / 100.0, pic.size.y / 60.0)
		_o = pic.position + (pic.size - Vector2(100, 60) * _u) * 0.5
		draw_rect(pic, Color("d7ebf2"))
		_r(0, 48, 100, 60, Color("7aa05a"))
		match open:
			0:
				_r(36, 40, 48, 48, TILE_COL[0])
				_r(50, 40, 62, 48, TILE_COL[0])
				_r(43, 32, 55, 40, TILE_COL[0])
			1:
				_half_ellipse(50, 48, 46, 9, Color("8a6a3c"))
				_half_ellipse(50, 48, 34, 16, Color("a07e49"))
				_half_ellipse(50, 48, 22, 22, Color("b99660"))
				_r(46, 26, 54, 31, Color("6b4a2a"))
				_poly([[44, 26], [56, 26], [50, 19]], Color("8e1f17"))
			2:
				_r(6, 38, 94, 48, Color("b99660"))
				_r(36, 24, 64, 48, Color("a8472c"))
				_r(46, 34, 54, 48, TILE_DARK)
				_roof(34, 66, 24, 7, Color("7a1f14"))
				_roof(40, 60, 17, 6, Color("8e1f17"))
			3:
				_blocks(6, 28, 94, 48, Color("9aa097"))
				for x in [6, 80]:
					_blocks(x, 20, x + 14, 28, Color("9aa097"))
				_r(42, 36, 58, 48, TILE_DARK)
				_half_ellipse(50, 36, 8, 8, TILE_DARK)
				_roof(38, 62, 28, 6, Color("5d6660"))
			_:
				_r(0, 50, 100, 56, Color("4a8fc6"))
				_blocks(8, 30, 92, 48, Color("b4a58d"))
				for x2 in [2, 84]:
					_blocks(x2, 22, x2 + 14, 48, Color("b4a58d"))
					_roof(x2 + 1, x2 + 13, 22, 5, Color("c9a24a"))
				_blocks(34, 18, 66, 48, Color("b4a58d"))
				_r(45, 36, 55, 48, TILE_DARK)
				_roof(34, 66, 18, 6, Color("c9a24a"))
				_roof(41, 59, 12, 5, Color("b8892f"))
				draw_line(_p(50, 1), _p(50, 7), TILE_DARK, 1.5)
				_poly([[50, 1], [58, 3], [50, 5]], Color("c92d2d"))
		draw_rect(pic, TILE_DARK, false, 2.0)
		# name of the newest card + progress to the next milestone
		var nm := Loc.t("bb_stage_0") if open == 0 else Loc.pick((cards[open - 1] as Dictionary)["name"])
		draw_string(font, Vector2(cr.position.x, pic.end.y + 20.0), nm, HORIZONTAL_ALIGNMENT_LEFT, cr.size.x, 16, Color(TILE_DARK, 0.95))
		var goal := BL.next_goal(score)
		var prev := 0 if open == 0 else int((cards[open - 1] as Dictionary)["score"])
		var bar := Rect2(cr.position.x, pic.end.y + 28.0, cr.size.x, 12.0)
		draw_rect(bar, Color(0.85, 0.82, 0.74))
		var frac := 1.0 if goal == 0 else clampf(float(score - prev) / float(goal - prev), 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("2f8f3f"))
		draw_rect(bar, TILE_DARK, false, 1.5)
		var gt := Loc.t("bb_goal_done") if goal == 0 else Loc.t("bb_goal") % goal
		draw_string(font, Vector2(cr.position.x, bar.end.y + 16.0), gt, HORIZONTAL_ALIGNMENT_LEFT, cr.size.x, 14, Color(TILE_DARK, 0.85))

	var best := 0


var args: Dictionary = {}
var s: Dictionary = {}
var mode := "n"
var _body: VBoxContainer
var _board: Board
var _undo_btn: Button
var _over := false
var _seed := 0
var _opened_before := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	mode = str(args["mode"]) if args.has("mode") else str(Save.get_v("bb_mode", "n"))
	if not ["n", "e", "d"].has(mode):
		mode = "n"
	var content := UI.page(self, Loc.t("bb_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if BL.milestones().is_empty():
		_body.add_child(UI.label(Loc.t("bb_empty"), 26, UI.RED))
		return
	if bool(args.get("play", false)):
		start(mode)
	else:
		_show_home()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null:
		return
	if k.keycode == KEY_Z:
		undo()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_R:
		restart()
		get_viewport().set_input_as_handled()


func _clear() -> void:
	_board = null
	_undo_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func best_of(m: String) -> int:
	return int(_map("bb_best").get(m, 0))


func today_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d%02d%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func daily_best() -> int:
	return int(_map("bb_daily").get(today_key(), 0))


func owned() -> Array:
	var a: Variant = Save.get_v("bb_cards", [])
	return a if a is Array else []


## Writes the best score and the opened cards of the running game to the save.
func _commit() -> void:
	if s.is_empty():
		return
	var sc := int(s["score"])
	var m := str(s["mode"])
	var best := _map("bb_best").duplicate()
	if sc > int(best.get(m, 0)):
		best[m] = sc
		Save.set_v("bb_best", best)
	if m == "d":
		var dm := _map("bb_daily").duplicate()
		if sc > int(dm.get(today_key(), 0)):
			dm[today_key()] = sc
			Save.set_v("bb_daily", dm)
	var have: Array = owned().duplicate()
	var cards: Array = BL.milestones()
	var changed := false
	for i in BL.cards_open(sc):
		var id := str((cards[i] as Dictionary)["id"])
		if not have.has(id):
			have.append(id)
			changed = true
	if changed:
		Save.set_v("bb_cards", have)


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	if not s.is_empty() and not _over:
		_commit()
	s = {}
	_clear()
	_over = false
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("bb_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("bb_intro2"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("bb_mode"), 22, UI.INDIGO))
	var mrow := VBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	vb.add_child(mrow)
	for m in ["n", "e", "d"]:
		var md: String = m
		var sel := mode == md
		var txt := Loc.t("bb_mode_" + md)
		var best_txt := (Loc.t("bb_best_daily") % daily_best()) if md == "d" else (Loc.t("bb_best_line") % best_of(md))
		var mb := UI.button(("[x] " if sel else "[ ] ") + txt + "  (" + best_txt + ")", func(): _set_mode(md), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		mrow.add_child(mb)
	var play := UI.primary(UI.button(Loc.t("bb_play"), func(): start(mode), Vector2(0, 64)))
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(play)
	var cards: Array = BL.milestones()
	var have := owned()
	var cnt := 0
	for c: Dictionary in cards:
		if have.has(str(c["id"])):
			cnt += 1
	vb.add_child(UI.label(Loc.t("bb_cards_h") % [cnt, cards.size()], 22, UI.INDIGO))
	for c2: Dictionary in cards:
		var got := have.has(str(c2["id"]))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		var head := "%s · %s" % [Loc.pick(c2["name"]), Loc.pick(c2["when"])] if got else "? " + Loc.t("bb_card_locked") % int(c2["score"])
		box.add_child(UI.label(("[v] " if got else "[ ] ") + head, 22, UI.GREEN if got else Color(UI.INK, 0.7)))
		if got:
			for f: Dictionary in c2["facts"]:
				box.add_child(UI.label(Loc.pick(f), 19, UI.INK))
		vb.add_child(UI.panel(box))
	vb.add_child(UI.label(Loc.t("bb_keys"), 16, Color(UI.INK, 0.65)))
	vb.add_child(UI.label(Loc.t("bb_draft"), 16, Color(UI.INK, 0.7)))
	play.grab_focus()


func _set_mode(m: String) -> void:
	mode = m
	Save.set_v("bb_mode", m)
	_show_home()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

## Starts a game in mode m ("n", "e", "d").
func start(m: String) -> void:
	mode = m
	if m == "d":
		var d := Time.get_date_dict_from_system()
		_seed = BL.daily_seed(int(d["year"]), int(d["month"]), int(d["day"]))
	else:
		_seed = _rng.randi()
	_build_play()
	_new_game()


func restart() -> void:
	if mode == "":
		return
	if not s.is_empty():
		_commit()
	if mode != "d":
		_seed = _rng.randi()
	_build_play()
	_new_game()


func _new_game() -> void:
	s = BL.new_game(mode, _seed)
	_over = false
	_opened_before = 0
	_board.s = s
	_board.best = best_of(mode)
	_board.sel = -1
	_board.msg = ""
	_refresh_buttons()
	_board.queue_redraw()


func _build_play() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_board = Board.new()
	_board.placed.connect(func(slot: int, r: int, c: int): place(slot, r, c))
	_board.picked.connect(func(_k: int): _say(""))
	row.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(150, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	if mode == "e":
		_undo_btn = UI.button(Loc.t("bb_undo") % BL.UNDOS_EASY, undo, Vector2(0, 56))
		side.add_child(_undo_btn)
	side.add_child(UI.button(Loc.t("bb_restart"), restart, Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("bb_menu"), _show_home, Vector2(0, 56)))
	_board.grab_focus()


func _refresh_buttons() -> void:
	if _undo_btn != null and not s.is_empty():
		_undo_btn.text = Loc.t("bb_undo") % int(s["undos"])
		_undo_btn.disabled = not BL.can_undo(s)


func _say(text: String, seconds: float = 1.4) -> void:
	if _board == null:
		return
	_board.msg = text
	_board.queue_redraw()
	if text != "" and is_inside_tree():
		var tw := create_tween()
		tw.tween_interval(seconds)
		tw.tween_callback(func():
			if _board != null and _board.msg == text:
				_board.msg = ""
				_board.queue_redraw())


## Selects hand slot k (no-op when it is empty).
func select(k: int) -> void:
	if s.is_empty() or _board == null or k < 0 or k > 2 or int((s["hand"] as Array)[k]) < 0:
		return
	_board.sel = k
	_board.queue_redraw()


## Places hand slot `slot` with its box's top-left at (r, c). slot -1 = a cell was tapped with nothing chosen.
## Returns "" on success, else the refusal code.
func place(slot: int, r: int, c: int) -> String:
	if s.is_empty() or _over:
		return "over"
	if slot < 0:
		_say(Loc.t("bb_err_slot"))
		return "slot"
	var before := BL.cards_open(int(s["score"]))
	var why := BL.place(s, slot, r, c)
	if why != "":
		_say(Loc.t("bb_err_" + why))
		Sfx.play("bad")
		return why
	var last: Dictionary = s["last"]
	_board.sel = -1
	# pick the next piece automatically when only one is left, so a single tap finishes the turn
	var left: Array = []
	for k in 3:
		if int((s["hand"] as Array)[k]) >= 0:
			left.append(k)
	if left.size() == 1:
		_board.sel = int(left[0])
	var n := int(last["n"])
	if n > 0:
		Sfx.play("crack")
		var t := Loc.t("bb_clear") % [n, int(last["gain"])]
		if int(last["combo"]) > 1:
			t += "  " + Loc.t("bb_combo") % int(last["combo"])
		_say(t)
		_board.flash_cells = last["cleared"]
		if is_inside_tree():
			_board.flash = 0.85
			var tw := create_tween()
			tw.tween_property(_board, "flash", 0.0, 0.4)
	else:
		Sfx.play("stake")
	var now := BL.cards_open(int(s["score"]))
	if now > before:
		Sfx.play("good")
		_commit()
		_say(Loc.t("bb_card_new") % Loc.pick((BL.milestones()[now - 1] as Dictionary)["name"]), 2.4)
	_refresh_buttons()
	_board.queue_redraw()
	if bool(s["over"]):
		_finish()
	return ""


func undo() -> void:
	if s.is_empty() or _over or not BL.can_undo(s):
		return
	BL.undo(s)
	_board.sel = -1
	_refresh_buttons()
	_board.queue_redraw()


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	var prev := best_of(mode)
	_commit()
	var sc := int(s["score"])
	Sfx.play("win" if BL.stars(sc) >= 1 else "lose")
	# show the full board for a moment? No timer needed: the result screen opens at once.
	_show_result(sc > prev and sc > 0)


func _show_result(new_best: bool) -> void:
	var sc := int(s["score"])
	var cards: Array = BL.milestones()
	var open := BL.cards_open(sc)
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_board = null
	_undo_btn = null
	var scr := ScrollContainer.new()
	scr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scr)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scr.add_child(vb)
	vb.add_child(UI.label(Loc.t("bb_over"), 34, UI.RED))
	var star_row := UI.stars(BL.stars(sc), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var line := Loc.t("bb_score_line") % sc + " · " + Loc.t("bb_best_line") % best_of(mode)
	if new_best:
		line += " · " + Loc.t("bb_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("bb_stats") % [int(s["moves"]), int(s["lines"])], 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("bb_cards_h") % [open, cards.size()], 20, UI.INDIGO))
	if open == 0:
		vb.add_child(UI.label(Loc.t("bb_tip"), 20, UI.INK))
		vb.add_child(UI.label(Loc.t("bb_card_locked") % int((cards[0] as Dictionary)["score"]), 20, UI.INK))
	else:
		var learn := VBoxContainer.new()
		learn.add_theme_constant_override("separation", 6)
		learn.add_child(UI.label(Loc.t("bb_learned"), 24, UI.RED))
		var card: Dictionary = cards[open - 1]
		learn.add_child(UI.label("%s · %s" % [Loc.pick(card["name"]), Loc.pick(card["when"])], 22, UI.INDIGO))
		for f: Dictionary in card["facts"]:
			learn.add_child(UI.label(Loc.pick(f), 21, UI.INK))
		learn.add_child(UI.label(Loc.t("bb_draft"), 15, Color(UI.INK, 0.65)))
		vb.add_child(UI.panel(learn))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("bb_restart"), restart, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	var ex := UI.button(Loc.t("bb_menu"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)
	again.grab_focus()
