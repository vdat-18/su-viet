extends Control
## Xây làng Việt (build your village). Pick a thing, tap an empty plot to build it with rice; tap a
## built thing to read about it or take it away. Everything is drawn in code as one triangle batch per
## control, and only when something changes.
## Args: back (default "minigames"). Writes only Save "village" and "village_merit_peak".

const LOGIC := preload("res://src/core/village_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const SIDE_W := 400.0

var args: Dictionary = {}
var _village: Dictionary = {}
var _pick := ""  # thing chosen in the shop
var _shown := -1  # plot whose building the card is describing
var _board: Board
var _rice: Label
var _title: Label
var _fact: Label
var _remove: Button
var _shop: Dictionary = {}  # id -> {button, cost label}


## Collects triangles so a whole picture is one draw call.
class Brush:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var o := Vector2.ZERO
	var s := 1.0  # the pictures are drawn on a 100 x 100 plot

	func poly(p: Array, c: Color) -> void:
		var local := PackedVector2Array(p)
		var tri := Geometry2D.triangulate_polygon(local)
		var base := pts.size()
		for v in local:
			pts.append(o + v * s)
			cols.append(c)
		for i in tri:
			idx.append(base + i)

	func rect(x: float, y: float, w: float, h: float, c: Color) -> void:
		poly([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], c)

	func oval(x: float, y: float, rx: float, ry: float, c: Color, n: int = 14) -> void:
		var p: Array = []
		for i in n:
			var a := TAU * i / n
			p.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
		poly(p, c)

	func line(x1: float, y1: float, x2: float, y2: float, w: float, c: Color) -> void:
		var a := Vector2(x1, y1)
		var b := Vector2(x2, y2)
		var n := (b - a).orthogonal().normalized() * w * 0.5
		poly([a + n, b + n, b - n, a - n], c)

	func flush(item: CanvasItem) -> void:
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), idx, pts, cols)


## A curved-eaves tiled roof, shared by the gate, pagoda and communal house.
static func _roof(b: Brush, x: float, y: float, w: float, h: float, c: Color) -> void:
	b.poly([Vector2(x - 8, y - 5), Vector2(x + 6, y), Vector2(x + w * 0.22, y - h),
		Vector2(x + w * 0.78, y - h), Vector2(x + w - 6, y), Vector2(x + w + 8, y - 5),
		Vector2(x + w - 2, y + 7), Vector2(x + 2, y + 7)], c)
	b.line(x + w * 0.2, y - h, x + w * 0.8, y - h, 4, UI.INK)


static func _water(b: Brush) -> void:
	b.oval(50, 56, 47, 38, Color("5f93a8"), 20)
	for y: float in [38.0, 76.0]:
		b.line(26, y, 40, y, 2, Color("cfe6ea"))
		b.line(60, y + 5, 74, y + 5, 2, Color("cfe6ea"))


## One thing on a 100 x 100 plot.
static func paint(b: Brush, id: String) -> void:
	var wood := Color("7a4a26")
	var leaf := Color("3f6b3a")
	var light := Color("79a54a")
	var wall := Color("e9cf9a")
	var tile := Color("a8452c")
	match id:
		"ruong":
			b.rect(8, 22, 84, 66, Color("8a6a3c"))
			b.rect(12, 26, 76, 58, Color("a9c4a0"))
			for r in 4:
				for c in 6:
					var x := 18.0 + c * 12.5
					var y := 40.0 + r * 13.0
					b.poly([Vector2(x - 5, y - 9), Vector2(x, y - 3), Vector2(x + 5, y - 9), Vector2(x + 1, y + 1), Vector2(x - 1, y + 1)], leaf)
		"tre":
			for i in 5:
				var x := 14.0 + i * 18.0
				var top := 14.0 + (i % 2) * 9.0
				b.line(x, 90, x + 3, top, 5, Color("8a9a35"))
				for y: float in [72.0, 52.0, 34.0]:
					b.line(x - 2, y, x + 5, y, 3, UI.INK)
				for y: float in [top + 4.0, top + 24.0]:
					b.poly([Vector2(x + 3, y), Vector2(x + 18, y - 7), Vector2(x + 9, y + 4)], leaf)
					b.poly([Vector2(x + 2, y + 8), Vector2(x - 13, y + 3), Vector2(x - 4, y + 13)], light)
		"cau":
			for t: Array in [[36.0, 18.0], [64.0, 32.0]]:
				var x: float = t[0]
				var y: float = t[1]
				b.line(x, 90, x, y, 6, Color("a89272"))
				for d: Vector2 in [Vector2(-24, 8), Vector2(-17, -10), Vector2(0, -16), Vector2(17, -10), Vector2(24, 8)]:
					b.poly([Vector2(x, y - 3), Vector2(x, y) + d, Vector2(x, y + 5)], leaf)
				b.oval(x - 5, y + 11, 4, 5, Color("e08a2a"))
				b.oval(x + 5, y + 12, 4, 5, Color("e08a2a"))
		"ao":
			_water(b)
			for p: Vector2 in [Vector2(30, 52), Vector2(68, 64), Vector2(56, 36)]:
				b.oval(p.x, p.y, 13, 8, leaf)
			for p: Vector2 in [Vector2(34, 48), Vector2(66, 60)]:
				b.poly([p + Vector2(-8, 0), p + Vector2(-7, -9), p + Vector2(-2, -4), p + Vector2(0, -13),
					p + Vector2(2, -4), p + Vector2(7, -9), p + Vector2(8, 0)], Color("e58aa0"))
		"cauxk":  # monkey bridge: one trunk to walk on, one rail to hold
			_water(b)
			for x: float in [24.0, 50.0, 76.0]:
				var y := 52.0 if x == 50.0 else 60.0
				b.line(x - 9, 88, x + 4, y - 4, 4, wood)
				b.line(x + 9, 88, x - 4, y - 4, 4, wood)
				b.line(x, y, x, y - 26, 3, wood)
			b.line(6, 70, 50, 50, 7, Color("b58a4a"))
			b.line(50, 50, 94, 70, 7, Color("b58a4a"))
			b.line(12, 40, 50, 27, 3, wood)
			b.line(50, 27, 88, 40, 3, wood)
		"nha":
			b.rect(16, 52, 68, 34, wall)
			for x: float in [22.0, 43.0, 64.0]:
				b.rect(x, 62, 14, 24, wood)
			b.poly([Vector2(6, 56), Vector2(24, 24), Vector2(76, 24), Vector2(94, 56)], Color("b8904a"))
			for x: float in [30.0, 43.0, 57.0, 70.0]:
				b.line(x, 28, x + (x - 50) * 0.4, 52, 2, wood)
			b.rect(10, 86, 80, 5, Color("9a7a56"))
		"gieng":
			b.oval(50, 62, 36, 26, Color("8d8577"), 20)
			b.oval(50, 58, 36, 24, Color("c3bba9"), 20)
			b.oval(50, 58, 26, 16, Color("2f5d73"), 20)
			b.line(38, 56, 52, 56, 2, Color("cfe6ea"))
			b.rect(74, 70, 15, 16, wood)
			b.line(74, 70, 81, 60, 2, UI.INK)
			b.line(81, 60, 89, 70, 2, UI.INK)
		"trau":
			var skin := Color("55565e")
			for x: float in [30.0, 42.0, 62.0, 72.0]:
				b.rect(x, 62, 7, 24, skin.darkened(0.2))
			b.oval(52, 56, 29, 18, skin, 18)
			b.line(79, 52, 90, 70, 3, skin)
			b.oval(24, 48, 13, 12, skin)
			b.poly([Vector2(22, 40), Vector2(6, 34), Vector2(2, 22), Vector2(11, 30), Vector2(26, 34)], Color("e5dcc4"))
			b.poly([Vector2(28, 38), Vector2(40, 28), Vector2(52, 30), Vector2(40, 34), Vector2(32, 44)], Color("e5dcc4"))
			b.oval(20, 46, 2, 2, UI.INK, 8)
			b.oval(17, 55, 8, 5, Color("8b8088"))
		"thuyen":
			_water(b)
			b.poly([Vector2(6, 52), Vector2(24, 62), Vector2(76, 62), Vector2(94, 52), Vector2(78, 76), Vector2(22, 76)], wood)
			b.poly([Vector2(34, 62), Vector2(38, 46), Vector2(50, 40), Vector2(62, 46), Vector2(66, 62)], Color("c9a45c"))
			b.line(43, 45, 43, 62, 2, wood)
			b.line(57, 45, 57, 62, 2, wood)
			b.line(76, 40, 92, 84, 3, Color("d9b98a"))
		"da":  # banyan: broad crown, aerial roots
			b.poly([Vector2(38, 90), Vector2(44, 66), Vector2(40, 48), Vector2(60, 48), Vector2(56, 66), Vector2(64, 90)], wood)
			for x: float in [18.0, 27.0, 73.0, 83.0]:
				b.line(x, 44, x, 86, 2.5, Color("9a7a56"))
			for p: Vector2 in [Vector2(25, 40), Vector2(75, 40), Vector2(50, 25)]:
				b.oval(p.x, p.y, 24, 20, leaf, 18)
			b.oval(50, 42, 28, 16, leaf, 18)
			for p: Vector2 in [Vector2(22, 34), Vector2(50, 18), Vector2(70, 34), Vector2(44, 40)]:
				b.oval(p.x, p.y, 9, 6, light)
		"cong":
			for x: float in [12.0, 66.0]:
				b.rect(x, 38, 22, 52, wall)
				b.rect(x + 5, 48, 12, 30, tile)
				_roof(b, x, 36, 22, 12, tile.darkened(0.15))
			b.rect(34, 40, 32, 16, wall.darkened(0.08))
			b.rect(40, 44, 20, 8, tile)
			_roof(b, 32, 36, 36, 16, tile)
		"cho":
			for x: float in [14.0, 82.0]:
				b.rect(x, 38, 4, 50, wood)
			b.poly([Vector2(6, 42), Vector2(50, 14), Vector2(94, 42)], Color("b8904a"))
			b.rect(20, 66, 60, 8, wood)
			for x: float in [30.0, 50.0, 70.0]:
				b.poly([Vector2(x - 9, 56), Vector2(x + 9, 56), Vector2(x + 6, 66), Vector2(x - 6, 66)], Color("c9a45c"))
				b.oval(x, 55, 8, 4, Color("e08a2a") if x == 50.0 else light)
			b.poly([Vector2(36, 86), Vector2(50, 76), Vector2(64, 86)], Color("e5d3a0"))  # conical hat
		"chua":
			b.rect(14, 88, 72, 5, Color("8d8577"))
			b.rect(22, 62, 56, 26, wall)
			b.rect(43, 68, 14, 20, wood)
			_roof(b, 12, 58, 76, 16, tile)
			b.rect(34, 32, 32, 14, wall)
			b.oval(50, 39, 5, 5, wood)
			_roof(b, 26, 30, 48, 14, tile)
			b.line(50, 16, 50, 6, 3, UI.GOLD)
			b.oval(50, 8, 4, 4, UI.GOLD)
		"dinh":  # communal house: a very wide roof on wooden columns over a raised floor
			b.rect(8, 84, 84, 8, Color("8d8577"))
			b.rect(16, 56, 68, 28, Color("5a3519"))
			for x: float in [18.0, 32.0, 47.0, 62.0, 76.0]:
				b.rect(x, 56, 6, 28, tile)
			_roof(b, 8, 52, 84, 30, Color("8f3a26"))
			b.oval(50, 17, 5, 5, UI.GOLD)
			for x: float in [26.0, 74.0]:
				b.poly([Vector2(x - 5, 20), Vector2(x, 8), Vector2(x + 5, 20)], UI.GOLD)


## The grid of plots. Tap or click a plot; with the keyboard the arrows move and Enter chooses.
class Board:
	extends Control
	signal chosen(cell: int)
	signal removed(cell: int)

	var village: Dictionary
	var painter: Callable  # (brush, id)
	var cursor := 0
	var picking := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		resized.connect(queue_redraw)

	func cell_size() -> float:
		return floorf(minf((size.x - 10.0) / LOGIC.COLS, (size.y - 10.0) / LOGIC.ROWS))

	func origin() -> Vector2:
		return ((size - Vector2(LOGIC.COLS, LOGIC.ROWS) * cell_size()) * 0.5).floor()

	func cell_at(p: Vector2) -> int:
		var q := ((p - origin()) / cell_size()).floor()
		if q.x < 0 or q.y < 0 or q.x >= LOGIC.COLS or q.y >= LOGIC.ROWS:
			return -1
		return int(q.y) * LOGIC.COLS + int(q.x)

	func _corner(cell: int) -> Vector2:
		return origin() + Vector2(cell % LOGIC.COLS, floori(cell / float(LOGIC.COLS))) * cell_size()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			var c := cell_at(mb.position)
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and c >= 0:
				cursor = c
				grab_focus()
				chosen.emit(c)
				accept_event()
			return
		for d: Array in [["ui_left", Vector2i.LEFT], ["ui_right", Vector2i.RIGHT], ["ui_up", Vector2i.UP], ["ui_down", Vector2i.DOWN]]:
			if e.is_action_pressed(d[0], true):
				var n := LOGIC.step(cursor, d[1])
				if n >= 0:  # at the edge the arrow leaves the board as usual
					cursor = n
					queue_redraw()
					accept_event()
				return
		if e.is_action_pressed("ui_accept"):
			chosen.emit(cursor)
			accept_event()
		elif e is InputEventKey and e.pressed and (e as InputEventKey).keycode in [KEY_DELETE, KEY_BACKSPACE]:
			removed.emit(cursor)
			accept_event()

	func _draw() -> void:
		var b := Brush.new()
		var cs := cell_size()
		var at := origin()
		var all := Vector2(LOGIC.COLS, LOGIC.ROWS) * cs
		b.rect(at.x - 5, at.y - 5, all.x + 10, all.y + 10, UI.INK)
		b.s = cs / 100.0
		for i in LOGIC.COLS * LOGIC.ROWS:
			b.o = _corner(i)
			var odd := (i % LOGIC.COLS + floori(i / float(LOGIC.COLS))) % 2 == 1
			b.rect(0, 0, 100, 100, Color("bfcd83") if odd else Color("c9d58f"))
			if village.has(i):
				painter.call(b, village[i])
			elif picking:  # a plus on every free plot: "you can build here"
				b.rect(40, 48, 20, 4, Color(UI.INK, 0.4))
				b.rect(48, 40, 4, 20, Color(UI.INK, 0.4))
		if has_focus():
			b.o = _corner(cursor)
			for r: Rect2 in [Rect2(1, 1, 98, 6), Rect2(1, 93, 98, 6), Rect2(1, 7, 6, 86), Rect2(93, 7, 6, 86)]:
				b.rect(r.position.x, r.position.y, r.size.x, r.size.y, UI.RED)
		b.flush(self)


func _ready() -> void:
	var content := Shell.open(self, Loc.t("vl_title"), str(args.get("back", "minigames")),
		{"help": Shell.steps([Loc.t("vl_start")])})
	_rice = Shell.stat(content, "rice")
	_village = LOGIC.parse(Save.get_v(LOGIC.KEY))
	var peak := LOGIC.peak(Save.d)
	if peak != int(Save.get_v(LOGIC.PEAK_KEY, 0)):
		Save.set_v(LOGIC.PEAK_KEY, peak)

	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	hb.add_child(left)
	_board = Board.new()
	_board.village = _village
	_board.painter = paint
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.chosen.connect(_on_cell)
	_board.removed.connect(_take_away)
	left.add_child(_board)
	_build_card(left)
	_build_shop(hb)
	_say("vl_title_start", Loc.t("vl_start"))
	_refresh()


## Strip under the board: what was just built or tapped. Indented clear of the floating mute button.
func _build_card(left: VBoxContainer) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 52)
	left.add_child(m)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 116)
	m.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	_title = UI.label("", UI.T_BODY, UI.RED)
	v.add_child(_title)
	_fact = UI.label("", UI.T_CAPTION)
	v.add_child(_fact)
	_remove = UI.button(Loc.t("vl_remove"), func(): _take_away(_shown), Vector2(150, 72))
	_remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_remove)


func _build_shop(hb: HBoxContainer) -> void:
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	side.add_theme_constant_override("separation", 8)
	hb.add_child(side)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	side.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for it: Array in LOGIC.ITEMS:
		grid.add_child(_tile(it[0]))


func _tile(id: String) -> Button:
	var b := UI.button("", func(): _choose(id), Vector2(0, 108))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggle_mode = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger drag over a tile still scrolls the list
	b.tooltip_text = Loc.t("vl_n_" + id)
	b.add_theme_stylebox_override("pressed", UI.box(Color("f0d890"), UI.RED, 14, 6))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	UI.full(row)
	row.offset_left = 8
	row.offset_right = -6
	b.add_child(row)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(68, 68)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func():
		var br := Brush.new()
		br.s = 0.68
		paint(br, id)
		br.flush(pic))
	row.add_child(pic)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	row.add_child(v)
	v.add_child(UI.label(Loc.t("vl_n_" + id), 19))
	var cost := UI.label("", UI.T_CAPTION, UI.INDIGO)
	v.add_child(cost)
	_shop[id] = {"button": b, "cost": cost}
	return b


func _say(title: String, fact: String, plot: int = -1) -> void:
	_title.text = Loc.t(title)
	_fact.text = fact
	_shown = plot


func _rice_left() -> int:
	return LOGIC.balance(Save.d, _village)


func _choose(id: String) -> void:
	_pick = "" if _pick == id else id
	if _pick == "":
		_say("vl_title_start", Loc.t("vl_start"))
	else:
		var short := LOGIC.price(id) - _rice_left()
		_say("vl_n_" + id, Loc.t("vl_need") % short if short > 0 else Loc.t("vl_tap_plot"))
	_refresh()


func _on_cell(cell: int) -> void:
	if _village.has(cell):
		var there: String = _village[cell]
		_say("vl_n_" + there, Loc.t("vl_f_" + there), cell)
	elif _pick == "":
		_say("vl_title_start", Loc.t("vl_pick_first"))
	else:
		var err := LOGIC.place(_village, cell, _pick, _rice_left())
		if err == "rice":
			_say("vl_n_" + _pick, Loc.t("vl_need") % (LOGIC.price(_pick) - _rice_left()))
			Sfx.play("bad")
		elif err == "":
			_say("vl_n_" + _pick, Loc.t("vl_f_" + _pick), cell)
			Sfx.play("good")
			_store()
	_refresh()


func _take_away(cell: int) -> void:
	if not _village.has(cell):
		return
	var id: String = _village[cell]
	LOGIC.remove(_village, cell)
	_store()
	_say("vl_n_" + id, Loc.t("vl_removed") % LOGIC.price(id))
	_board.grab_focus()
	_refresh()


func _store() -> void:
	Save.set_v(LOGIC.KEY, LOGIC.serialize(_village))
	Save.save()


func _refresh() -> void:
	var rice := _rice_left()
	_rice.text = Loc.t("vl_rice") % rice
	for id: String in _shop:
		var on := id == _pick
		(_shop[id]["button"] as Button).set_pressed_no_signal(on)
		var cost: Label = _shop[id]["cost"]
		cost.text = Loc.t("vl_chosen" if on else "vl_cost") % LOGIC.price(id)
		cost.add_theme_color_override("font_color", UI.INDIGO if rice >= LOGIC.price(id) else UI.RED)
	_board.picking = _pick != ""
	_board.queue_redraw()
	_remove.visible = _shown >= 0
