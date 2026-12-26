extends Control
## Sổ nhãn dán (sticker book). Stickers are earned by lessons and mini-games (core/sticker_logic.gd)
## and stuck on a folk-art picture drawn by code. Tap a sticker then tap the picture, or drag it.
## Keyboard / gamepad: pick a sticker, arrows move, Enter sticks / picks up, Delete removes.
## Args: back (default "explore"). Writes Save "stickers_got" and "stickers_placed".

const Shell := preload("res://src/ui/game_shell.gd")
const LOGIC := preload("res://src/core/sticker_logic.gd")
const CELL := 84.0
const COLS := 3
const PER_PAGE := 12
const STICKER_H := 0.17  # sticker diameter as a share of the picture height
const STEP := 0.05
const RATIO := 1.45

var args: Dictionary = {}
var _cat: Array = []  # earned first
var _by_id := {}
var _got: Array = []
var _fresh: Array = []
var _items: Array = []
var _page := 0
var _hand := ""  # sticker picked from the tray, waiting for a place
var _sel := -1  # placed sticker that is selected
var _drag := false
var _carry := false  # keyboard is moving the selected sticker
var _grab := Vector2.ZERO
var _cursor := Vector2(0.5, 0.5)
var _keys := false
var _confirm_clear := false

var _board: Control
var _grid: GridContainer
var _msg: Label
var _l_page: Label
var _prev: Button
var _next: Button
var _remove: Button
var _clear: Button


func _ready() -> void:
	var content := Shell.open(self, Loc.t("sk_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("sk_intro")])})
	_load()
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var frame := AspectRatioContainer.new()
	frame.ratio = RATIO
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(frame)
	_board = Control.new()
	_board.focus_mode = Control.FOCUS_ALL
	_board.clip_contents = true
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_board_input)
	_board.focus_entered.connect(_board.queue_redraw)
	_board.focus_exited.connect(_on_board_blur)
	_board.set_drag_forwarding(Callable(),
		func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("sticker"),
		func(at: Vector2, data: Variant) -> void: _stick(str(data["sticker"]), at / _board.size))
	frame.add_child(_board)

	var side := PanelContainer.new()
	hb.add_child(side)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	side.add_child(v)
	_msg = UI.label("", 18)
	_msg.custom_minimum_size = Vector2(CELL * COLS + 16, 78)
	v.add_child(_msg)
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.custom_minimum_size = Vector2(0, CELL * 4 + 18)
	v.add_child(_grid)
	var pager := HBoxContainer.new()
	v.add_child(pager)
	_prev = UI.button("<", func(): _turn(-1), Vector2(72, 56))
	_next = UI.button(">", func(): _turn(1), Vector2(72, 56))
	_prev.tooltip_text = Loc.t("sk_prev")
	_next.tooltip_text = Loc.t("sk_next")
	_l_page = UI.label("", 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	_l_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager.add_child(_prev)
	pager.add_child(_l_page)
	pager.add_child(_next)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_remove = UI.button(Loc.t("sk_remove"), _remove_selected, Vector2(0, 56))
	_clear = UI.button(Loc.t("sk_clear"), _on_clear, Vector2(0, 56))
	for b: Button in [_remove, _clear]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

	if _fresh.is_empty():
		_msg.text = Loc.t("sk_intro")
	else:
		_msg.text = Loc.t("sk_new") % _fresh.size()
		Sfx.play("good")
	_fill_tray()
	_refresh()


func _load() -> void:
	var cat := LOGIC.catalog(Data.episodes)
	var e := LOGIC.earned(Save.d, cat)
	_got = e["got"]
	# The three free ones are always there, so they are not announced as new.
	_fresh = (e["fresh"] as Array).filter(func(id): return not _is_free(id, cat))
	if not (e["fresh"] as Array).is_empty():
		Save.set_v(LOGIC.GOT_KEY, _got)
		Save.save()
	for s: Dictionary in cat:
		_by_id[s["id"]] = s
	# new ones first, then the others already earned, then the locked ones
	_cat = cat.filter(func(s): return _fresh.has(s["id"])) \
		+ cat.filter(func(s): return _got.has(s["id"]) and not _fresh.has(s["id"])) \
		+ cat.filter(func(s): return not _got.has(s["id"]))
	_items = LOGIC.parse(Save.get_v(LOGIC.PLACED_KEY, []), cat)


static func _is_free(id: String, cat: Array) -> bool:
	return cat.any(func(s): return s["id"] == id and s["need"] == "free")


func _name_of(id: String) -> String:
	var s: Dictionary = _by_id[id]
	if s["need"] == "ep":
		for ep: Dictionary in Data.episodes:
			if str(ep.get("id", "")) == s["ep"]:
				return Loc.pick(ep.get("title", ""))
	return Loc.t("sk_n_" + id)


func _how(id: String) -> String:
	var s: Dictionary = _by_id[id]
	if s["need"] == "ep":
		return Loc.t("sk_how_ep") % _name_of(id)
	var text := Loc.t("sk_how_" + str(s["need"]))
	return text % int(s["n"]) if "%d" in text else text


# ---- tray

func _pages() -> int:
	return maxi(1, ceili(_cat.size() / float(PER_PAGE)))


func _turn(d: int) -> void:
	_page = clampi(_page + d, 0, _pages() - 1)
	_fill_tray()
	var b := _prev if d < 0 else _next
	if b.disabled:
		(_grid.get_child(0) as Control).grab_focus()


func _fill_tray() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for s: Dictionary in _cat.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE):
		var id: String = s["id"]
		var open := _got.has(id)
		var b := UI.button("", _on_tray.bind(id), Vector2(CELL, CELL))
		b.tooltip_text = _name_of(id) if open else _how(id)
		var pic := Control.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(pic)
		pic.draw.connect(_draw_cell.bind(pic, id))
		b.add_child(pic)
		if open:
			b.set_drag_forwarding(_drag_from_tray.bind(id), Callable(), Callable())
		_grid.add_child(b)
	_prev.disabled = _page == 0
	_next.disabled = _page >= _pages() - 1
	_l_page.text = "%d / %d" % [_page + 1, _pages()]


func _draw_cell(c: Control, id: String) -> void:
	var o := c.size * 0.5
	var d := minf(c.size.x, c.size.y) - 12.0
	var open := _got.has(id)
	draw_sticker(c, _by_id[id], o, d)
	if not open:  # greyed out under a drawn padlock
		c.draw_circle(o, d * 0.5, Color(UI.PAPER_DARK, 0.82))
		c.draw_arc(o + Vector2(0, -d * 0.08), d * 0.13, PI, TAU, 16, UI.INK, 4.0, true)
		c.draw_rect(Rect2(o + Vector2(-d * 0.2, -d * 0.08), Vector2(d * 0.4, d * 0.3)), UI.INK)
	elif _fresh.has(id):
		_poly(c, o + Vector2(d, -d) * 0.36, d * 0.36, _star_points(5, 0.46), UI.RED)
	if id == _hand:
		c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-3), UI.RED, false, 6.0)


func _drag_from_tray(_at: Vector2, id: String) -> Variant:
	var wrap := Control.new()
	var pic := Control.new()
	var d := _diameter()
	pic.draw.connect(func(): draw_sticker(pic, _by_id[id], Vector2.ZERO, d))
	wrap.add_child(pic)
	set_drag_preview(wrap)
	return {"sticker": id}


func _on_tray(id: String) -> void:
	_confirm_clear = false
	if not _got.has(id):
		_hand = ""
		_msg.text = _how(id)
	else:
		_hand = "" if _hand == id else id
		_sel = -1
		_carry = false
		_msg.text = Loc.t("sk_picked") % _name_of(id) if _hand != "" else Loc.t("sk_intro")
		if _hand != "":
			_board.grab_focus()
	_refresh()


# ---- picture

func _diameter() -> float:
	return maxf(56.0, _board.size.y * STICKER_H)


## Keep a whole sticker on the picture (pos is 0..1).
func _inside(pos: Vector2) -> Vector2:
	var m := Vector2.ONE * (_diameter() * 0.5) / _board.size.max(Vector2.ONE)
	return pos.clamp(m, Vector2.ONE - m)


func _stick(id: String, pos: Vector2) -> void:
	if not LOGIC.place(_items, id, _inside(pos)):
		_msg.text = Loc.t("sk_full")
		return
	_hand = ""
	_sel = _items.size() - 1
	_carry = false
	_confirm_clear = false
	_msg.text = Loc.t("sk_placed")
	Sfx.play("good")
	_store()


func _store() -> void:
	Save.set_v(LOGIC.PLACED_KEY, LOGIC.serialize(_items))
	Save.save()
	_refresh()


func _refresh() -> void:
	_remove.disabled = _sel < 0
	_clear.disabled = _items.is_empty()
	_clear.text = Loc.t("sk_clear_sure" if _confirm_clear else "sk_clear")
	_board.queue_redraw()
	for b in _grid.get_children():
		(b.get_child(0) as Control).queue_redraw()


func _remove_selected() -> void:
	if _sel < 0 or _sel >= _items.size():
		return
	_items.remove_at(_sel)
	_sel = -1
	_carry = false
	_drag = false
	_msg.text = Loc.t("sk_removed")
	_board.grab_focus()
	_store()


func _on_clear() -> void:
	if not _confirm_clear:  # second press does it: no accidental wipe
		_confirm_clear = true
		_msg.text = Loc.t("sk_clear_ask")
	else:
		_confirm_clear = false
		_items.clear()
		_sel = -1
		_msg.text = Loc.t("sk_intro")
	_store()


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventJoypadButton:
		_keys = true
	elif e is InputEventMouseButton:
		_keys = false


func _on_board_blur() -> void:
	if _carry:
		_carry = false
		_store()
	_board.queue_redraw()


func _select(i: int) -> void:
	_sel = i
	_confirm_clear = false
	if i >= 0:
		_msg.text = Loc.t("sk_selected") % _name_of(_items[i]["id"])
	_refresh()


func _board_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_board.grab_focus()
			_carry = false
			if _hand != "":
				_stick(_hand, e.position / _board.size)
			else:
				var i := LOGIC.hit(_items, e.position, _board.size, _diameter() * 0.5)
				if i >= 0:
					_grab = (_items[i]["pos"] as Vector2) * _board.size - e.position
					i = LOGIC.move(_items, i, _items[i]["pos"])
					_drag = true
				_select(i)
		elif _drag:
			_drag = false
			_store()
		_board.accept_event()
	elif e is InputEventMouseMotion and _drag and _sel >= 0:
		_items[_sel]["pos"] = _inside((e.position + _grab) / _board.size)
		_board.queue_redraw()
		_board.accept_event()
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		_board_keys(e)


func _board_keys(e: InputEvent) -> void:
	var dir := Vector2.ZERO
	for pair: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if e.is_action_pressed(pair[0], true):
			dir = pair[1]
	if dir != Vector2.ZERO:
		var to := _inside(_cursor + dir * STEP)
		# At the edge with empty hands, let the focus leave the picture.
		if to.is_equal_approx(_cursor) and _hand == "" and not _carry:
			return
		_cursor = to
		if _carry and _sel >= 0:
			_items[_sel]["pos"] = to
		_board.queue_redraw()
	elif e.is_action_pressed("ui_accept"):
		if _hand != "":
			_stick(_hand, _cursor)
		elif _carry:
			_carry = false
			_msg.text = Loc.t("sk_placed")
			_store()
		else:
			var i := LOGIC.hit(_items, _cursor * _board.size, _board.size, _diameter() * 0.5)
			if i >= 0:
				i = LOGIC.move(_items, i, _items[i]["pos"])
				_cursor = _items[i]["pos"]
				_carry = true
			_select(i)
	elif e is InputEventKey and e.pressed and e.keycode in [KEY_DELETE, KEY_BACKSPACE]:
		if _sel < 0:
			_sel = LOGIC.hit(_items, _cursor * _board.size, _board.size, _diameter() * 0.5)
		_remove_selected()
	elif e.is_action_pressed("ui_cancel") and (_hand != "" or _carry):
		_hand = ""
		if _carry:
			_carry = false
			_store()
		_msg.text = Loc.t("sk_intro")
		_refresh()
	else:
		return
	_board.accept_event()


func _draw_board() -> void:
	draw_scene(_board, _board.size)
	var d := _diameter()
	for i in _items.size():
		var at: Vector2 = (_items[i]["pos"] as Vector2) * _board.size
		draw_sticker(_board, _by_id[_items[i]["id"]], at, d)
		if i == _sel:
			_board.draw_arc(at, d * 0.5 + 5.0, 0.0, TAU, 48, UI.INK, 7.0, true)
			_board.draw_arc(at, d * 0.5 + 5.0, 0.0, TAU, 48, UI.GOLD, 3.0, true)
	if _board.has_focus() and _keys:
		var c := _cursor * _board.size
		if _hand != "":
			draw_sticker(_board, _by_id[_hand], c, d)
		for w: Array in [[7.0, UI.PAPER], [3.0, UI.INK]]:
			_board.draw_line(c - Vector2(18, 0), c + Vector2(18, 0), w[1], w[0])
			_board.draw_line(c - Vector2(0, 18), c + Vector2(0, 18), w[1], w[0])
	_board.draw_rect(Rect2(Vector2.ZERO, _board.size).grow(-3), UI.INK, false, 6.0)
	if _board.has_focus():
		_board.draw_rect(Rect2(Vector2.ZERO, _board.size).grow(-9), UI.GOLD, false, 4.0)


# ---- drawing (all by code or from existing art)

## The folk-art picture: sky, sun, mountains, river, rice field and a village house.
static func draw_scene(c: CanvasItem, s: Vector2) -> void:
	var p := func(pts: Array, col: Color) -> void:
		var a := PackedVector2Array()
		for v: Vector2 in pts:
			a.append(v * s)
		c.draw_colored_polygon(a, col)
		a.append(a[0])
		c.draw_polyline(a, UI.INK, 2.0, true)
	c.draw_rect(Rect2(Vector2.ZERO, s), Color("f4e6c8"))
	c.draw_circle(s * Vector2(0.83, 0.16), s.y * 0.09, Color("d8402a"))
	c.draw_arc(s * Vector2(0.83, 0.16), s.y * 0.09, 0.0, TAU, 40, UI.INK, 2.0, true)
	p.call([Vector2(0, 0.52), Vector2(0.17, 0.22), Vector2(0.3, 0.44), Vector2(0.43, 0.28), Vector2(0.62, 0.52)], Color("8fa88c"))
	p.call([Vector2(0.4, 0.52), Vector2(0.66, 0.31), Vector2(0.78, 0.43), Vector2(0.88, 0.35), Vector2(1, 0.52)], Color("6f8f78"))
	p.call([Vector2(0, 0.52), Vector2(1, 0.52), Vector2(1, 0.76), Vector2(0, 0.76)], Color("7fa6b8"))
	for i in 10:  # waves
		var at := s * Vector2(0.06 + i * 0.097, 0.58 + 0.07 * (i % 2))
		c.draw_arc(at, s.y * 0.03, PI * 0.15, PI * 0.85, 12, Color("f4e6c8"), 3.0, true)
	p.call([Vector2(0, 0.72), Vector2(0.35, 0.69), Vector2(0.7, 0.74), Vector2(1, 0.7), Vector2(1, 1), Vector2(0, 1)], Color("b9b45a"))
	for row in 3:  # rice
		for i in 17:
			var at := s * Vector2(0.03 + i * 0.058 + 0.02 * (row % 2), 0.81 + row * 0.07)
			for lean in [-0.012, 0.0, 0.012]:
				c.draw_line(at, at + Vector2(lean * s.x, -0.03 * s.y), Color("3f6b3a"), 2.0, true)
	p.call([Vector2(0.09, 0.6), Vector2(0.21, 0.6), Vector2(0.21, 0.72), Vector2(0.09, 0.72)], Color("e6d2a5"))
	p.call([Vector2(0.05, 0.62), Vector2(0.1, 0.51), Vector2(0.2, 0.51), Vector2(0.25, 0.62)], Color("b8321f"))
	p.call([Vector2(0.13, 0.65), Vector2(0.17, 0.65), Vector2(0.17, 0.72), Vector2(0.13, 0.72)], Color("3b2416"))


## One sticker: white die-cut disc with the art or the drawn shape inside.
static func draw_sticker(c: CanvasItem, s: Dictionary, o: Vector2, d: float) -> void:
	var r := d * 0.5
	c.draw_circle(o + Vector2(0, d * 0.04), r, Color(UI.INK, 0.3))
	c.draw_circle(o, r, Color.WHITE)
	var tex: Texture2D = Fx.tex(s["art"]) if str(s["art"]) != "" else null
	if tex != null and s["need"] == "ep":  # round cut of the episode picture
		var ts := tex.get_size()
		var uv_r := Vector2.ONE * minf(ts.x, ts.y) * 0.5 / ts
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 40:
			var dir := Vector2.from_angle(TAU * i / 40.0)
			pts.append(o + dir * r * 0.88)
			uvs.append(Vector2(0.5, 0.5) + dir * uv_r)
		c.draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
	elif tex != null:
		var k := d * 0.8 / maxf(tex.get_width(), tex.get_height())
		c.draw_texture_rect(tex, Rect2(o - tex.get_size() * k * 0.5, tex.get_size() * k), false)
	else:
		_draw_shape(c, str(s["shape"]), o, d * 0.76)
	c.draw_arc(o, r, 0.0, TAU, 48, UI.INK, 2.0, true)


## Outlined polygon; points are relative to `o` in units of `d`.
static func _poly(c: CanvasItem, o: Vector2, d: float, pts: Array, col: Color) -> void:
	var a := PackedVector2Array()
	for v: Vector2 in pts:
		a.append(o + v * d)
	c.draw_colored_polygon(a, col)
	a.append(a[0])
	c.draw_polyline(a, UI.INK, 1.5, true)


static func _disc(c: CanvasItem, o: Vector2, r: float, col: Color) -> void:
	c.draw_circle(o, r, col)
	c.draw_arc(o, r, 0.0, TAU, 32, UI.INK, 1.5, true)


static func _star_points(n: int, inner: float) -> Array:
	var out: Array = []
	for k in n * 2:
		out.append(Vector2.from_angle(-PI * 0.5 + k * PI / n) * (0.5 if k % 2 == 0 else 0.5 * inner))
	return out


static func _petals(c: CanvasItem, o: Vector2, d: float, angles: Array, length: float, col: Color) -> void:
	for a: float in angles:
		var u := Vector2.from_angle(a)
		var w := u.orthogonal() * 0.13
		_poly(c, o, d, [Vector2.ZERO, u * length * 0.55 + w, u * length, u * length * 0.55 - w], col)


static func _draw_shape(c: CanvasItem, shape: String, o: Vector2, d: float) -> void:
	var v := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * d
	match shape:
		"lotus":
			_poly(c, o, d, [Vector2(-0.45, 0.2), Vector2(0.45, 0.2), Vector2(0.2, 0.4), Vector2(-0.2, 0.4)], UI.GREEN)
			_petals(c, v.call(0.0, 0.24), d, [-PI * 0.92, -PI * 0.08, -PI * 0.74, -PI * 0.26], 0.5, Color("e58a9a"))
			_petals(c, v.call(0.0, 0.24), d, [-PI * 0.5], 0.66, Color("f0a8b4"))
		"cloud":
			for p: Array in [[-0.24, 0.08, 0.2], [0.24, 0.08, 0.2], [0.0, -0.08, 0.27]]:
				_disc(c, v.call(p[0], p[1]), p[2] * d, Color("a9c6d8"))
			c.draw_arc(v.call(0.0, 0.0), d * 0.13, 0.0, PI * 1.5, 20, UI.INDIGO, 3.0, true)
		"fish":
			_poly(c, o, d, [Vector2(0.18, 0), Vector2(0.45, -0.26), Vector2(0.45, 0.26)], UI.RED)
			_poly(c, o, d, [Vector2(-0.45, 0), Vector2(-0.22, -0.24), Vector2(0.08, -0.2), Vector2(0.28, 0), Vector2(0.08, 0.2), Vector2(-0.22, 0.24)], Color("e8872f"))
			c.draw_circle(v.call(-0.24, -0.05), d * 0.05, UI.INK)
		"flag":
			c.draw_line(v.call(-0.28, -0.45), v.call(-0.28, 0.45), UI.INK, maxf(3.0, d * 0.06))
			_poly(c, o, d, [Vector2(-0.28, -0.42), Vector2(0.4, -0.22), Vector2(-0.28, 0.08)], UI.RED)
			_poly(c, v.call(-0.07, -0.19), d * 0.26, _star_points(5, 0.46), UI.GOLD)
		"star":
			_poly(c, o, d, _star_points(5, 0.46), UI.GOLD)
		"medal":
			_poly(c, o, d, [Vector2(-0.3, -0.45), Vector2(-0.06, -0.45), Vector2(0.1, -0.05), Vector2(-0.12, 0)], UI.RED)
			_poly(c, o, d, [Vector2(0.3, -0.45), Vector2(0.06, -0.45), Vector2(-0.1, -0.05), Vector2(0.12, 0)], UI.INDIGO)
			_disc(c, v.call(0.0, 0.15), d * 0.3, UI.GOLD)
			for i in 3:
				_poly(c, v.call((i - 1) * 0.16, 0.15), d * 0.17, _star_points(5, 0.46), Color.WHITE)
		"drum":  # bronze drum face
			for p: Array in [[0.47, Color("a9762f")], [0.34, Color("c99a45")], [0.22, Color("a9762f")]]:
				_disc(c, o, p[0] * d, p[1])
			_poly(c, o, d * 0.38, _star_points(12, 0.4), UI.GOLD)
		"kite":
			_poly(c, o, d, [Vector2(0, -0.46), Vector2(0.3, -0.12), Vector2(0, 0.24), Vector2(-0.3, -0.12)], UI.INDIGO)
			_poly(c, o, d, [Vector2(0, -0.46), Vector2(0.3, -0.12), Vector2(0, -0.12)], UI.GOLD)
			c.draw_polyline(PackedVector2Array([v.call(0.0, 0.24), v.call(0.1, 0.34), v.call(-0.08, 0.4), v.call(0.04, 0.48)]), UI.INK, 2.0, true)
		"puzzle":
			_disc(c, v.call(0.0, -0.26), d * 0.14, UI.GREEN)
			_disc(c, v.call(0.28, 0.08), d * 0.14, UI.GREEN)
			c.draw_rect(Rect2(v.call(-0.32, -0.22), Vector2(0.58, 0.58) * d), UI.GREEN)
			c.draw_circle(v.call(0.0, -0.2), d * 0.1, UI.GREEN)
			c.draw_circle(v.call(0.23, 0.08), d * 0.1, UI.GREEN)
		"sun":
			_poly(c, o, d, _star_points(12, 0.68), Color("e8872f"))
			_disc(c, o, d * 0.25, UI.GOLD)
		"bamboo":
			for p: Array in [[-0.2, -0.3], [0.08, -0.46]]:
				var y: float = p[1]
				while y < 0.4:
					var h := minf(0.24, 0.44 - y)
					_poly(c, o, d, [Vector2(p[0], y), Vector2(p[0] + 0.12, y), Vector2(p[0] + 0.12, y + h), Vector2(p[0], y + h)], Color("6f9a44"))
					y += 0.24
			_petals(c, v.call(0.2, -0.22), d, [-0.5, 0.35], 0.3, UI.GREEN)
			_petals(c, v.call(-0.2, 0.0), d, [PI + 0.5, PI - 0.2], 0.28, UI.GREEN)
		"lantern":
			c.draw_line(v.call(0.0, -0.5), v.call(0.0, 0.48), UI.INK, 2.0)
			var body := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				body.append(v.call(cos(a) * 0.36, sin(a) * 0.28))
			c.draw_colored_polygon(body, UI.RED)
			for x in [-0.18, 0.0, 0.18]:
				c.draw_line(v.call(x, -0.24), v.call(x, 0.24), UI.GOLD, 2.0)
			for y in [-0.3, 0.3]:
				c.draw_rect(Rect2(v.call(-0.16, y - 0.05), Vector2(0.32, 0.1) * d), UI.GOLD)
		"blossom":  # peach / apricot flower of the new year
			for i in 5:
				_disc(c, o + Vector2.from_angle(-PI * 0.5 + TAU * i / 5.0) * d * 0.25, d * 0.2, Color("f2c230"))
			_disc(c, o, d * 0.13, Color("d8402a"))
