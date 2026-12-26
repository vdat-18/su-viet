extends Control
## "Ghep ba Su Viet" (history match-three). A 7 x 7 board of six historic tiles drawn with simple shapes
## (each has its own shape AND colour). Swap two neighbours (tap-tap, drag, or keys) to line up 3+; 4 makes an
## arrow tile, 5 a rainbow tile. Every few moves a history card (true/false, from the quiz data) can win 2 moves.
## Home = mode (easy / normal) + 12 levels. Play = goals on the left, one drawn board (_draw, redrawn only while a
## tween runs or after input; no _process), Hint and Back on the right; moves and score in the header plaque. After a
## game: stars, score, best and the "You just learned" facts. Header and cards (home, history card, result): game_shell.gd.
## Logic: src/core/match_logic.gd. Data: src/data/match_three.json (AI draft, needs a teacher's review).
## Save keys: m3_stars {"n_l1": 0-3, "e_l1": ...}, m3_best {same keys: score}, m3_easy (bool).
## Keys: arrows move the cursor (or swap the selected tile), Enter / Space select, H hint, R restart.
## Args: back (scene to return to, default "explore"), level (int: start that level), easy (bool).

const Shell := preload("res://src/ui/game_shell.gd")
const MT := preload("res://src/core/match_logic.gd")

const COLS: Array[Color] = [Color("c58b1e"), Color("2b7bbf"), Color("3c9a52"), Color("7f8a98"), Color("c04b2d"), Color("8b57b8")]
const C_DARK := Color(0.16, 0.1, 0.05)
const C_GOLD := Color("d9a12b")
const C_TILE := Color("f4ead3")
const FRAME := 8.0             # lacquer rim around the tiles


## Tile shapes, shared by the board and the legend on the home screen.
class Tiles extends RefCounted:
	static func draw_tile(ci: CanvasItem, c: Vector2, r: float, ty: int, spk: int, a: float = 1.0) -> void:
		if ty < 0:
			return
		var col: Color = Color.WHITE if ty >= 6 else COLS[ty]
		col.a = a
		var dk := Color(C_DARK, a)
		var lt := Color(1, 1, 1, a)
		match ty:
			0:   # bronze drum: round face, rings, star in the middle
				ci.draw_circle(c, r, col)
				ci.draw_arc(c, r * 0.68, 0, TAU, 24, dk, maxf(1.5, r * 0.08))
				ci.draw_arc(c, r * 0.38, 0, TAU, 20, dk, maxf(1.5, r * 0.08))
				var star := PackedVector2Array()
				for k in 8:
					star.append(c + Vector2.from_angle(k * PI / 4.0) * (r * 0.3 if k % 2 == 0 else r * 0.14))
				ci.draw_colored_polygon(star, dk)
				ci.draw_arc(c, r, 0, TAU, 28, dk, maxf(1.5, r * 0.08))
			1:   # boat: curved hull and a sail
				var hull := PackedVector2Array([c + Vector2(-r, -0.05 * r), c + Vector2(r, -0.05 * r), c + Vector2(0.6 * r, 0.6 * r), c + Vector2(-0.6 * r, 0.6 * r)])
				ci.draw_colored_polygon(hull, col)
				ci.draw_line(c + Vector2(0, -0.05 * r), c + Vector2(0, -0.95 * r), dk, maxf(2.0, r * 0.1))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.06 * r, -0.9 * r), c + Vector2(0.06 * r, -0.2 * r), c + Vector2(0.75 * r, -0.2 * r)]), lt)
				ci.draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[0]]), dk, maxf(1.5, r * 0.08))
			2:   # crossbow: bow limbs, string, stock and an arrow head
				var limb := PackedVector2Array([c + Vector2(-0.35 * r, -r), c + Vector2(0.45 * r, -0.2 * r), c + Vector2(0.45 * r, 0.2 * r), c + Vector2(-0.35 * r, r)])
				ci.draw_polyline(limb, col, maxf(3.0, r * 0.2))
				ci.draw_line(limb[0], limb[3], dk, maxf(1.5, r * 0.07))
				ci.draw_line(c + Vector2(-r, 0), c + Vector2(0.75 * r, 0), dk, maxf(2.0, r * 0.12))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.65 * r, -0.2 * r), c + Vector2(r, 0), c + Vector2(0.65 * r, 0.2 * r)]), col)
			3:   # elephant: body, head, trunk, legs
				ci.draw_circle(c + Vector2(0.18 * r, 0.0), r * 0.62, col)
				ci.draw_circle(c + Vector2(-0.5 * r, -0.2 * r), r * 0.42, col)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-0.78 * r, -0.05 * r), c + Vector2(-0.9 * r, 0.45 * r), c + Vector2(-0.7 * r, 0.8 * r)]), col, maxf(3.0, r * 0.26))
				ci.draw_rect(Rect2(c + Vector2(-0.1 * r, 0.3 * r), Vector2(0.28 * r, 0.62 * r)), col)
				ci.draw_rect(Rect2(c + Vector2(0.38 * r, 0.3 * r), Vector2(0.28 * r, 0.62 * r)), col)
				ci.draw_circle(c + Vector2(-0.5 * r, -0.3 * r), maxf(1.5, r * 0.07), dk)
				ci.draw_arc(c + Vector2(0.18 * r, 0.0), r * 0.62, 0, TAU, 20, dk, maxf(1.5, r * 0.07))
			4:   # stake: tall pointed triangle with an iron tip
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.55 * r, 0.9 * r), c + Vector2(0.55 * r, 0.9 * r), c + Vector2(0, -r)]), col)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.2 * r, -0.45 * r), c + Vector2(0.2 * r, -0.45 * r), c + Vector2(0, -r)]), lt)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-0.55 * r, 0.9 * r), c + Vector2(0, -r), c + Vector2(0.55 * r, 0.9 * r), c + Vector2(-0.55 * r, 0.9 * r)]), dk, maxf(1.5, r * 0.08))
			5:   # scroll: paper with two rolls and lines of writing
				ci.draw_rect(Rect2(c + Vector2(-0.7 * r, -0.65 * r), Vector2(1.4 * r, 1.3 * r)), col)
				ci.draw_circle(c + Vector2(-0.7 * r, 0), r * 0.3, col.darkened(0.25))
				ci.draw_circle(c + Vector2(0.7 * r, 0), r * 0.3, col.darkened(0.25))
				for k in 3:
					var yy := (-0.3 + 0.3 * k) * r
					ci.draw_line(c + Vector2(-0.45 * r, yy), c + Vector2(0.45 * r, yy), lt, maxf(1.5, r * 0.09))
			_:   # rainbow tile: six coloured wedges and a white ring
				for k in 6:
					var pts := PackedVector2Array([c])
					for j in 5:
						pts.append(c + Vector2.from_angle((k + j / 4.0) * TAU / 6.0) * r)
					var wc: Color = COLS[k]
					wc.a = a
					ci.draw_colored_polygon(pts, wc)
				ci.draw_arc(c, r * 0.99, 0, TAU, 28, dk, maxf(1.5, r * 0.08))
				ci.draw_circle(c, r * 0.28, lt)
		if spk == MT.LINE_H or spk == MT.LINE_V:
			var d := Vector2(1, 0) if spk == MT.LINE_H else Vector2(0, 1)
			var p := Vector2(d.y, d.x)
			var w := maxf(3.0, r * 0.2)
			ci.draw_line(c - d * r * 1.05, c + d * r * 1.05, dk, w + 3.0)
			ci.draw_line(c - d * r * 1.0, c + d * r * 1.0, lt, w)
			for sgn in [-1.0, 1.0]:
				var tip: Vector2 = c + d * r * 1.12 * sgn
				var head := PackedVector2Array([tip, tip - d * r * 0.5 * sgn + p * r * 0.38, tip - d * r * 0.5 * sgn - p * r * 0.38])
				ci.draw_colored_polygon(head, dk)
				var head2 := PackedVector2Array([c + d * r * 1.0 * sgn, c + d * r * 0.58 * sgn + p * r * 0.26, c + d * r * 0.58 * sgn - p * r * 0.26])
				ci.draw_colored_polygon(head2, lt)
		if spk != 0:
			ci.draw_arc(c, r * 1.12, 0, TAU, 28, Color(C_GOLD, a), maxf(2.0, r * 0.12))


## The six tiles with their names, for the home screen: two rows of three.
class Legend extends Control:
	const ROW := 82.0

	func _init() -> void:
		custom_minimum_size = Vector2(280, ROW * 2.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var font: Font = UI.ACCESS.font(UI.FONT_BODY, "body")
		var cw := size.x / 3.0
		for i in 6:
			var at := Vector2((i % 3 + 0.5) * cw, (i / 3) * ROW)
			Tiles.draw_tile(self, at + Vector2(0, 26), 22.0, i, 0)
			var name := Loc.t("m3_tile_" + str(i))
			var fs := UI.fs(UI.T_CAPTION)
			while fs > UI.T_MICRO and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > cw - 4.0:
				fs -= 1
			var tw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, at + Vector2(-tw * 0.5, 72), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)


## The drawn, tappable board. Emits swap_asked(a, b).
class Board extends Control:
	signal swap_asked(a: int, b: int)
	var s: Dictionary = {}
	var use_anim := false          # draw gt / gsp instead of the logic board
	var gt: Array = []
	var gsp: Array = []
	var clearing: Dictionary = {}
	var from_rows: Array = []
	var sel := -1
	var cursor := 24
	var hint: Array = []
	var msg := ""
	var sw_a := -1
	var sw_b := -1
	var ct := 0.0:
		set(v):
			ct = v
			queue_redraw()
	var ft := 1.0:
		set(v):
			ft = v
			queue_redraw()
	var swt := 0.0:
		set(v):
			swt = v
			queue_redraw()
	static var _tray: StyleBoxFlat
	var _press := -1
	var _press_pos := Vector2.ZERO
	var _dragged := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(250, 250)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func geom() -> Dictionary:
		var cell := maxf(floorf(minf((size.x - 2.0 * FRAME) / MT.W, (size.y - 2.0 * FRAME) / MT.H)), 8.0)
		return {"cell": cell, "ox": floorf((size.x - cell * MT.W) * 0.5), "oy": floorf((size.y - cell * MT.H) * 0.5)}

	## Outline of one cell in two inks, so it reads on every tile.
	func _ring(at: Vector2, side: float, col: Color, w: float) -> void:
		var r := Rect2(at, Vector2(side, side)).grow(-3.0)
		draw_rect(r, C_DARK, false, w + 4.0)
		draw_rect(r, col, false, w)

	func cell_at(p: Vector2) -> int:
		var g := geom()
		var cell: float = g["cell"]
		var x := int(floorf((p.x - float(g["ox"])) / cell))
		var y := int(floorf((p.y - float(g["oy"])) / cell))
		if p.x < float(g["ox"]) or p.y < float(g["oy"]) or x < 0 or x >= MT.W or y < 0 or y >= MT.H:
			return -1
		return y * MT.W + x

	func _gui_input(e: InputEvent) -> void:
		if s.is_empty():
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				var c := cell_at(e.position)
				_press = c
				_press_pos = e.position
				_dragged = false
				if c >= 0:
					cursor = c
					_pick(c)
					accept_event()
			else:
				_press = -1
		elif e is InputEventMouseMotion and _press >= 0 and not _dragged and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var d: Vector2 = e.position - _press_pos
			var cell: float = geom()["cell"]
			if d.length() > cell * 0.45:
				var nb := _press
				if absf(d.x) > absf(d.y):
					nb += 1 if d.x > 0 else -1
					if nb / MT.W != _press / MT.W:
						nb = -1
				else:
					nb += MT.W if d.y > 0 else -MT.W
				_dragged = true
				if nb >= 0 and nb < MT.W * MT.H:
					sel = -1
					swap_asked.emit(_press, nb)
					queue_redraw()
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var dir := 0
			if e.is_action("ui_left"):
				dir = -1
			elif e.is_action("ui_right"):
				dir = 1
			elif e.is_action("ui_up"):
				dir = -MT.W
			elif e.is_action("ui_down"):
				dir = MT.W
			elif e.is_action("ui_accept"):
				_pick(cursor)
				accept_event()
				return
			else:
				return
			var nc := cursor + dir
			var ok := nc >= 0 and nc < MT.W * MT.H and not (absi(dir) == 1 and nc / MT.W != cursor / MT.W)
			if not ok:
				return   # at an edge the key is left alone so focus can leave the board
			if sel >= 0:
				var a := sel
				sel = -1
				swap_asked.emit(a, nc)
				cursor = nc
			else:
				cursor = nc
			queue_redraw()
			accept_event()

	func _pick(c: int) -> void:
		if sel < 0:
			sel = c
		elif sel == c:
			sel = -1
		elif MT.adjacent(sel, c):
			var a := sel
			sel = -1
			swap_asked.emit(a, c)
		else:
			sel = c
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	# ---- drawing ----------------------------------------------------------------------------------

	func _draw() -> void:
		if s.is_empty():
			return
		var font := get_theme_default_font()
		var g := geom()
		var cell: float = g["cell"]
		var ox: float = g["ox"]
		var oy: float = g["oy"]
		var t: Array = gt if use_anim else s["t"]
		var sp: Array = gsp if use_anim else s["sp"]
		# --- lacquer tray and tiles
		if _tray == null:
			_tray = UI.box(UI.LACQUER, UI.GOLD, UI.R_L, 2, 0)
		draw_style_box(_tray, Rect2(ox, oy, cell * MT.W, cell * MT.H).grow(FRAME))
		for i in MT.W * MT.H:
			var x := i % MT.W
			var y := i / MT.W
			var bg := Rect2(ox + x * cell + 1, oy + y * cell + 1, cell - 2, cell - 2)
			draw_rect(bg, C_TILE if (x + y) % 2 == 0 else C_TILE.darkened(0.06))
		for i in MT.W * MT.H:
			var ty: int = t[i]
			if ty < 0:
				continue
			var x := i % MT.W
			var y := i / MT.W
			var yy := float(y)
			if use_anim and from_rows.size() == t.size() and ft < 1.0:
				yy = lerpf(float(from_rows[i]), float(y), 1.0 - (1.0 - ft) * (1.0 - ft))
			var c := Vector2(ox + (x + 0.5) * cell, oy + (yy + 0.5) * cell)
			if swt > 0.0 and (i == sw_a or i == sw_b):
				var other := sw_b if i == sw_a else sw_a
				var oc := Vector2(ox + (other % MT.W + 0.5) * cell, oy + (other / MT.W + 0.5) * cell)
				c = c.lerp(oc, swt)
			var r := cell * 0.4
			var al := 1.0
			if use_anim and clearing.has(i):
				r *= maxf(0.05, 1.0 - ct)
				al = 1.0 - ct * 0.7
			Tiles.draw_tile(self, c, r, ty, sp[i], al)
		# --- selection, hint, keyboard cursor
		if not hint.is_empty():
			for hi: int in hint:
				_ring(Vector2(ox + (hi % MT.W) * cell, oy + (hi / MT.W) * cell), cell, C_GOLD, 4.0)
			var h0 := Vector2(ox + (int(hint[0]) % MT.W + 0.5) * cell, oy + (int(hint[0]) / MT.W + 0.5) * cell)
			var h1 := Vector2(ox + (int(hint[1]) % MT.W + 0.5) * cell, oy + (int(hint[1]) / MT.W + 0.5) * cell)
			draw_line(h0, h1, C_DARK, 9.0)
			draw_line(h0, h1, C_GOLD, 5.0)
		if sel >= 0:
			_ring(Vector2(ox + (sel % MT.W) * cell, oy + (sel / MT.W) * cell), cell, UI.RED, 5.0)
		if has_focus():
			draw_rect(Rect2(ox + (cursor % MT.W) * cell + 3, oy + (cursor / MT.W) * cell + 3, cell - 6, cell - 6), UI.INDIGO, false, 3.0)
		if msg != "":
			var fsz := UI.fs(UI.T_BODY)
			font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
			var tw2 := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			var rr := Rect2(size.x * 0.5 - tw2.x * 0.5 - 14, oy + cell * MT.H * 0.45 - tw2.y * 0.5 - 6, tw2.x + 28, tw2.y + 12)
			draw_style_box(_tray, rr)
			draw_string(font, Vector2(rr.position.x + 14, rr.position.y + 6 + font.get_ascent(fsz)), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UI.PAPER_LIGHT)


var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var easy := false
var fast := false              # tests: no animation
var _body: VBoxContainer
var _row: HBoxContainer
var _board: Board
var _moves_lbl: Label
var _score_lbl: Label
var _next_lbl: Label
var _goal_rows: Array = []      # {goal, bar, count, tick}
var _hint_btn: Button
var _card_panel: Control
var _card: Dictionary = {}
var _card_right := 0
var _card_total := 0
var _busy := false
var _over := false
var _seed := 0
var _seen := [0, 0]             # moves and score last shown
var _msg_token := 0
var _pool: Array = []
var _used: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	_pool = MT.card_pool(Data.quiz)
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("m3_easy", false))
	fast = bool(args.get("fast", false))
	var content := Shell.open(self, Loc.t("m3_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("m3_intro"), Loc.t("m3_intro2")])})
	_moves_lbl = Shell.stat(content, "moves")
	_score_lbl = Shell.stat(content, "score", "coin")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if MT.level_count() == 0:
		_body.add_child(UI.label(Loc.t("m3_empty"), 26, UI.RED))
		return
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null:
		return
	if k.keycode == KEY_H and not _busy and not _over:
		show_hint()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_R:
		restart()
		get_viewport().set_input_as_handled()


func _clear() -> void:
	_board = null
	_goal_rows.clear()
	_next_lbl = null
	_hint_btn = null
	_card_panel = null
	_row = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(MT.levels()[i]["id"])


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("m3_stars").get(("e_" if mode_easy else "n_") + _lid(i), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("m3_best").get(("e_" if mode_easy else "n_") + _lid(i), 0))


## A level opens when the one before it was won (in either mode).
func unlocked(i: int) -> bool:
	return i == 0 or maxi(stars_of(i - 1, false), stars_of(i - 1, true)) >= 1


func _goal_text(g: Dictionary) -> String:
	if str(g["kind"]) == "score":
		return Loc.t("m3_goal_score") % int(g["n"])
	return Loc.t("m3_goal_collect") % [int(g["n"]), Loc.t("m3_tile_" + str(int(g["t"]))).to_lower()]


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", UI.S3)
	list.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var mb := UI.button(Loc.t("m3_mode_easy" if mode_easy else "m3_mode_normal"), func(): _set_mode(mode_easy), Vector2(200, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mrow.add_child(UI.selected(mb, easy == mode_easy))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	list.add_child(grid)
	var n := MT.level_count()
	var cleared := 0
	var total := 0
	var first: Button = null   # the newest open level
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			cleared += 1
		var b := _level_button(i)
		grid.add_child(b)
		if unlocked(i):
			first = b
	var pictures := VBoxContainer.new()
	pictures.add_theme_constant_override("separation", UI.S1)
	pictures.add_child(UI.label(Loc.t("m3_legend"), UI.T_CAPTION, UI.INK_SOFT))
	pictures.add_child(Legend.new())
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	Shell.intro(_body, {"lead": Loc.t("m3_progress") % [cleared, n, total], "steps": Shell.steps([Loc.t("m3_intro")]),
		"extra": room, "aside": pictures, "wide": true, "note": Loc.t("m3_draft"),
		"seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")})
	if first:
		first.grab_focus()


## One level: number coin, name, what to collect, stars won. All the numbers in words are in its tooltip.
func _level_button(i: int) -> Button:
	var lv: Dictionary = MT.levels()[i]
	var open := unlocked(i)
	var key := ("e_" if easy else "n_") + _lid(i)
	var played := _map("m3_stars").has(key)
	var b := UI.button("", func(): open_level(i), Vector2(260, 84))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not open
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var coin := Control.new()
	coin.custom_minimum_size = Vector2(40, 40)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.draw.connect(_draw_coin.bind(coin, i + 1, open))
	row.add_child(coin)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", UI.S1)
	row.add_child(words)
	if open:
		var g := MT.new_game(i, easy, 1)
		var name := UI.label(Loc.pick(lv["name"]), UI.T_CAPTION, UI.INK)
		name.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		words.add_child(name)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", UI.S1)
		words.add_child(line)
		var goals: Array = []
		for gl: Dictionary in g["goals"]:
			goals.append(_goal_text(gl))
			line.add_child(_goal_pic(gl, 24.0))
			var need := UI.label(str(int(gl["n"])), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
			line.add_child(need)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(gap)
		var won := UI.stars(stars_of(i, easy), 20.0)
		won.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(won)
		var tail := (Loc.t("m3_level_stars") % [stars_of(i, easy), best_of(i, easy)]) if played else Loc.t("m3_level_new")
		b.set_meta("tip", "%s (%s)\n%s · %s" % [Loc.t("m3_level_btn") % [i + 1, Loc.pick(lv["name"])], tail, " + ".join(goals),
			Loc.t("m3_level_moves") % int(g["moves_total"])])
		if not played:
			UI.tone(b, "gold")
	else:
		words.add_child(UI.label(Loc.t("m3_level_locked") % (i + 1), UI.T_CAPTION, UI.INK_SOFT))
	var box := MarginContainer.new()
	UI.full(box)
	for side: Array in [["left", 14], ["right", 14], ["top", 8], ["bottom", 12]]:
		box.add_theme_constant_override("margin_" + str(side[0]), side[1])
	box.add_child(row)
	b.add_child(box)
	_let_through(box)
	box.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(84.0, box.get_combined_minimum_size().y))
	return b


## The button under the words takes the press.
func _let_through(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_let_through(c)


func _draw_coin(c: Control, n: int, open: bool) -> void:
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	c.draw_circle(Vector2(20, 20), 20.0, UI.INK if open else UI.INK_SOFT, true, -1.0, true)
	c.draw_circle(Vector2(20, 20), 17.5, UI.GOLD if open else UI.PAPER_SHADE, true, -1.0, true)
	if not open:
		var lock := UI.icon_tex("lock", 24, UI.INK)
		if lock:
			c.draw_texture_rect(lock, Rect2(8, 8, 24, 24), false)
		return
	c.draw_arc(Vector2(20, 20), 14.5, 0.0, TAU, 28, Color(UI.INK, 0.45), 1.0, true)
	c.draw_string(font, Vector2(0, 20.0 + (font.get_ascent(20) - font.get_descent(20)) * 0.5), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, UI.INK)


## What a goal asks for: the tile itself, or a star for points.
func _goal_pic(g: Dictionary, px: float) -> Control:
	var c: Control
	if str(g["kind"]) == "score":
		c = UI.stars(1, px, 1)
	else:
		c = Control.new()
		c.custom_minimum_size = Vector2(px, px)
		c.draw.connect(func(): Tiles.draw_tile(c, Vector2(px, px) * 0.5, px * 0.44, int(g["t"]), 0))
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("m3_easy", easy)
	_show_home()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

func open_level(i: int) -> void:
	if i < 0 or i >= MT.level_count():
		_show_home()
		return
	li = i
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _new_game() -> void:
	s = MT.new_game(li, easy, _seed)
	_over = false
	_busy = false
	_card_right = 0
	_card_total = 0
	_used.clear()
	_msg_token += 1
	_board.s = s
	_board.use_anim = false
	_board.hint = []
	_board.sel = -1
	_board.msg = ""
	_board.cursor = 24
	_refresh()


func restart() -> void:
	if li < 0:
		return
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _build_play() -> void:
	_clear()
	var low := get_viewport_rect().size.y < 600.0
	_row = HBoxContainer.new()
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(_row)
	_row.add_child(_goal_card(low))
	_board = Board.new()
	_board.swap_asked.connect(func(a: int, b: int): try_swap(a, b))
	_row.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(180 if low else 230, 0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", UI.S3)
	_row.add_child(side)
	_hint_btn = UI.button_icon("search", Loc.t("m3_hint"), show_hint, Vector2(0, 64))
	side.add_child(_hint_btn)
	side.add_child(UI.quiet(UI.button(Loc.t("m3_exit"), _show_home, Vector2(0, 56))))
	_board.grab_focus()


## Level name, one bar per goal, and how long until the next history card.
func _goal_card(low: bool) -> Control:
	var g := MT.new_game(li, easy, 1)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1 if low else UI.S3)
	if not low:
		vb.add_child(UI.heading(Loc.t("m3_level_btn") % [li + 1, Loc.pick(MT.levels()[li]["name"])], UI.T_H3))
	for gl: Dictionary in g["goals"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		row.add_child(_goal_pic(gl, 28.0 if low else 44.0))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", UI.S1)
		row.add_child(words)
		if not low:
			words.add_child(UI.label(_goal_text(gl), UI.T_CAPTION, UI.INK))
		var bar := UI.bar("jade", 16)
		bar.max_value = int(gl["n"])
		words.add_child(bar)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", UI.S2)
		words.add_child(line)
		var count := UI.heading("", UI.T_CAPTION, UI.INK)
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_child(count)
		var tick := UI.mark("ok", 22.0)
		tick.visible = false
		line.add_child(tick)
		vb.add_child(row)
		_goal_rows.append({"goal": gl, "bar": bar, "count": count, "tick": tick})
	var next := HBoxContainer.new()
	next.add_theme_constant_override("separation", UI.S2)
	var pic := TextureRect.new()
	pic.texture = UI.icon_tex("scroll", 24, UI.INDIGO)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	next.add_child(pic)
	_next_lbl = UI.label("", UI.T_MICRO if low else UI.T_CAPTION, UI.INDIGO)
	_next_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.add_child(_next_lbl)
	vb.add_child(UI.well(next))
	var card := UI.card(vb)
	card.custom_minimum_size.x = 200 if low else 260
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return card


func _say(text: String, secs: float = 1.4) -> void:
	if _board == null:
		return
	_board.msg = text
	_board.queue_redraw()
	_msg_token += 1
	if fast or not is_inside_tree():
		return
	var tok := _msg_token
	get_tree().create_timer(secs).timeout.connect(func():
		if tok == _msg_token and _board != null:
			_board.msg = ""
			_board.queue_redraw())


func show_hint() -> void:
	if s.is_empty() or _busy or _over or _board == null or bool(s["card_due"]):
		return
	var mv := MT.best_move(s)
	if mv.is_empty():
		return
	_board.hint = mv
	_board.sel = -1
	_say(Loc.t("m3_hint_msg"), 2.5)
	_board.queue_redraw()


## Swap a and b. Returns "" on success, else the refusal code ("busy", "adjacent", "nomatch").
func try_swap(a: int, b: int) -> String:
	if s.is_empty() or _over or _board == null:
		return "busy"
	if _busy or bool(s["card_due"]):
		_say(Loc.t("m3_err_busy"))
		return "busy"
	var res := MT.swap(s, a, b)
	if not bool(res["ok"]):
		var why := str(res["reason"])
		if why == "nomatch":
			Sfx.play("bad")
			_say(Loc.t("m3_err_nomatch"))
			if not fast and is_inside_tree():
				_bounce(a, b)
		return why
	_board.hint = []
	_busy = true
	if fast or not is_inside_tree():
		_board.use_anim = false
		_after_anim()
	else:
		_animate(res)
	return ""


func _bounce(a: int, b: int) -> void:
	_busy = true
	_board.sw_a = a
	_board.sw_b = b
	var tw := create_tween()
	tw.tween_property(_board, "swt", 0.5, 0.1)
	tw.tween_property(_board, "swt", 0.0, 0.1)
	await tw.finished
	_busy = false


## Play the phases of a swap result as short tweens (no per-frame code).
func _animate(res: Dictionary) -> void:
	var phases: Array = res["phases"]
	var a := int(res["a"])
	var b := int(res["b"])
	if phases.is_empty() or not phases[0].has("pre_t"):
		_after_anim()
		return
	var first: Dictionary = phases[0]
	var pre: Array = (first["pre_t"] as Array).duplicate()
	var pre_sp: Array = (first["pre_sp"] as Array).duplicate()
	var tmp: int = pre[a]
	pre[a] = pre[b]
	pre[b] = tmp
	tmp = pre_sp[a]
	pre_sp[a] = pre_sp[b]
	pre_sp[b] = tmp
	_board.gt = pre
	_board.gsp = pre_sp
	_board.use_anim = true
	_board.from_rows = []
	_board.clearing = {}
	_board.ct = 0.0
	_board.ft = 1.0
	_board.sw_a = a
	_board.sw_b = b
	_board.swt = 0.0
	var tw := create_tween()
	tw.tween_property(_board, "swt", 1.0, 0.12)
	await tw.finished
	if not is_inside_tree() or _board == null:
		return
	for ph: Dictionary in phases:
		if bool(ph.get("shuffle", false)):
			_board.gt = ph["t"]
			_board.gsp = ph["sp"]
			_board.from_rows = []
			_board.clearing = {}
			_say(Loc.t("m3_shuffle"), 1.4)
			_board.queue_redraw()
			await get_tree().create_timer(0.45).timeout
			continue
		_board.swt = 0.0
		_board.gt = ph["pre_t"]
		_board.gsp = ph["pre_sp"]
		_board.from_rows = []
		var cl := {}
		for i: int in ph["clear"]:
			cl[i] = true
		_board.clearing = cl
		_board.ct = 0.0
		Sfx.play("stake" if (ph["clear"] as Array).size() < 5 else "crack")
		if int(ph["chain"]) >= 2:
			_say(Loc.t("m3_chain") % int(ph["chain"]), 1.0)
		var t1 := create_tween()
		t1.tween_property(_board, "ct", 1.0, 0.15)
		await t1.finished
		if not is_inside_tree() or _board == null:
			return
		_board.clearing = {}
		_board.gt = ph["t"]
		_board.gsp = ph["sp"]
		_board.from_rows = ph["from"]
		_board.ft = 0.0
		var t2 := create_tween()
		t2.tween_property(_board, "ft", 1.0, 0.2)
		await t2.finished
		if not is_inside_tree() or _board == null:
			return
	_board.use_anim = false
	_after_anim()


func _after_anim() -> void:
	_busy = false
	if _board == null:
		return
	_board.use_anim = false
	_board.clearing = {}
	_board.swt = 0.0
	_board.ft = 1.0
	_refresh()
	if bool(s["finished"]):
		_finish()
	elif bool(s["card_due"]):
		_show_card()


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var now := [int(s["moves_left"]), int(s["score"])]
	_moves_lbl.text = Loc.t("m3_level_moves") % now[0]
	_score_lbl.text = Loc.t("m3_score") % now[1]
	if int(s["moves_used"]) > 0:
		if now[0] > _seen[0]:
			Shell.bump(_moves_lbl)
		if now[1] > _seen[1]:
			Shell.bump(_score_lbl)
	_seen = now
	for r: Dictionary in _goal_rows:
		var need := int(r["goal"]["n"])
		var have := mini(MT.progress(s, r["goal"]), need)
		(r["bar"] as ProgressBar).value = have
		(r["count"] as Label).text = "%d/%d" % [have, need]
		(r["tick"] as Control).visible = have >= need
	var ev := int(s["card_every"])
	if ev > 0 and not bool(s["finished"]):
		_next_lbl.text = Loc.t("m3_card_next") % (ev - int(s["moves_used"]) % ev)
	else:
		_next_lbl.text = ""
	_board.queue_redraw()


# ---- history cards -------------------------------------------------------------------------------

func _show_card() -> void:
	if _pool.is_empty():
		MT.card_done(s, true)
		_after_anim()
		return
	var q: Dictionary = {}
	for tries in 12:
		q = _pool[_rng.randi() % _pool.size()]
		if not _used.has(str(q.get("id", ""))):
			break
	_used[str(q.get("id", ""))] = true
	_card = MT.make_card(q, _rng.randi() % 2 == 0, _rng.randi())
	_card_total += 1
	_board.visible = false
	_row.visible = false
	var ask := VBoxContainer.new()
	ask.add_theme_constant_override("separation", UI.S3)
	ask.add_child(UI.well(UI.heading(Loc.t("m3_card_claim") % Loc.pick(_card["claim"]), UI.T_H3, UI.INDIGO)))
	ask.add_child(UI.label(Loc.t("m3_card_ask"), UI.T_BODY, UI.INK))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S3)
	for v: Array in [["check", "m3_card_true", true, "jade"], ["cross", "m3_card_false", false, "red"]]:
		var yes: bool = v[2]
		var b := UI.tone(UI.button_icon(v[0], Loc.t(v[1]), func(): answer_card(yes), Vector2(120, 72)), v[3])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	_card_panel = Shell.intro(_body, {"lead": Loc.t("m3_card_title"), "steps": [_card["q"]],
		"body": ask, "best": Loc.t("m3_card_rescue" if bool(s["rescue"]) else "m3_card_bonus"), "extra": hb})


func _drop_card() -> void:
	if _card_panel != null:
		var box := _card_panel.get_parent()
		_body.remove_child(box)
		box.queue_free()
		_card_panel = null


## The player says the card's answer is right (true) or wrong (false). Returns whether that was correct.
func answer_card(says_true: bool) -> bool:
	if _card.is_empty() or not bool(s.get("card_due", false)):
		return false
	var correct := says_true == bool(_card["truth"])
	MT.card_done(s, correct)
	if correct:
		_card_right += 1
		Sfx.play("win")
	else:
		Sfx.play("bad")
	if _card_panel != null:
		_drop_card()
		_card_panel = Shell.finish(_body, {"won": correct, "seal": "",
			"head": Loc.t("m3_card_good") if correct else Loc.t("m3_card_bad") % Loc.pick(_card["right"]),
			"learn_title": Loc.t("m3_card_title"), "learn": [_card["explain"]],
			"buttons": [[Loc.t("m3_card_go"), close_card, "primary"]]})
	_card = {}
	return correct


func close_card() -> void:
	_drop_card()
	if _board != null:
		_row.visible = true
		_board.visible = true
		_board.grab_focus()
	_refresh()
	if bool(s["finished"]):
		_finish()


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	var st := MT.stars(s)
	var sc := MT.final_score(s)
	var k := MT.key(s)
	var stars := _map("m3_stars").duplicate()
	var best := _map("m3_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	if int(stars.get(k, 0)) < st or not stars.has(k):
		stars[k] = maxi(int(stars.get(k, 0)), st)
	if new_best or not best.has(k):
		best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("m3_stars", stars)
	Save.set_v("m3_best", best)
	Sfx.play("win" if bool(s["won"]) else "lose")
	_show_result(new_best and bool(s["won"]))


func _show_result(new_best: bool) -> void:
	_clear()
	var won := bool(s["won"])
	var best := int(_map("m3_best").get(MT.key(s), 0))
	var stats: Array = [Loc.t("m3_stats") % [_card_right, _card_total, int(s["best_chain"])]]
	if not won:
		stats = [Loc.t("m3_lose_moves"), stats[0], Loc.t("m3_tip")]
	var buttons: Array = [[Loc.t("m3_exit"), _show_home, "quiet"], [Loc.t("m3_restart"), restart, ""]]
	if won and li + 1 < MT.level_count():
		buttons.append([Loc.t("m3_next"), func(): open_level(li + 1), "primary"])
	Shell.finish(_body, {"won": won, "head": Loc.t("m3_win" if won else "m3_lose"), "score": MT.final_score(s),
		"best": Loc.t("m3_new_best") if new_best else (Loc.t("m3_best_line") % best if best > 0 else ""), "new_best": new_best, "stars": MT.stars(s),
		"stats": stats, "learn_title": Loc.t("m3_learned"), "learn": MT.facts(li), "note": Loc.t("m3_draft"), "buttons": buttons})
