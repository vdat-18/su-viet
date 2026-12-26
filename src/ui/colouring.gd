extends Control
## Tô màu (colouring). Pick a big named colour, tap a part of the drawing to fill it.
## Mouse / touch: tap. Keyboard / gamepad: arrows move over the parts, accept fills, 1-9 and 0 pick a
## colour, Ctrl+Z undoes. Colouring is kept per picture while the game runs; nothing is saved.
## Args: back (default "minigames"), picture (id from colour_logic PICTURES).

const LOGIC := preload("res://src/core/colour_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const SIDE_W := 372.0
const HELP := [
	{"vi": "Chọn một màu ở bên phải.", "en": "Pick a colour on the right."},
	{"vi": "Chạm vào một phần của bức tranh để tô.", "en": "Tap a part of the picture to fill it."},
	{"vi": "Tô nhầm thì bấm Hoàn tác.", "en": "Made a mistake? Press Undo."},
]
const KEYS := {"vi": "Phím: mũi tên để chọn phần tranh, Enter để tô, 1-9 và 0 để chọn màu, Ctrl+Z để hoàn tác.",
	"en": "Keys: arrows choose a part, Enter fills it, 1-9 and 0 pick a colour, Ctrl+Z undoes."}

## picture id -> {state, history}
static var _kept: Dictionary = {}
## picture id -> LOGIC.anchors(regions): the pictures never change, so the grid scan runs once per picture
static var _anchors: Dictionary = {}


class Canvas:
	extends Control
	signal tapped(region: int)
	var regions: Array = []
	var points: Array = []   # LOGIC.anchors
	var state: Array = []
	var cursor := -1         # keyboard / gamepad aim

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		clip_contents = true
		resized.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(func():
			cursor = -1
			queue_redraw())

	## Where the drawing sits inside the control (aspect kept).
	func area() -> Rect2:
		var k := minf(size.x / LOGIC.SIZE.x, size.y / LOGIC.SIZE.y)
		return Rect2((size - LOGIC.SIZE * k) * 0.5, LOGIC.SIZE * k)

	func _gui_input(ev: InputEvent) -> void:  # touch arrives as an emulated mouse click
		var m := ev as InputEventMouseButton
		if m:
			if m.pressed and m.button_index == MOUSE_BUTTON_LEFT and area().has_point(m.position):
				accept_event()
				var id := LOGIC.region_at(regions, (m.position - area().position) * (LOGIC.SIZE.x / area().size.x))
				cursor = -1
				if id >= 0:
					tapped.emit(id)
			return
		var dir := Vector2.ZERO
		for a: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if ev.is_action_pressed(a[0], true):
				dir = a[1]
		var accept := ev.is_action_pressed("ui_accept")
		if dir == Vector2.ZERO and not accept:
			return
		if cursor < 0:
			cursor = LOGIC.region_at(regions, LOGIC.SIZE * 0.5)
		elif accept:
			tapped.emit(cursor)
		else:
			var to := LOGIC.neighbour(points, cursor, dir)
			if to < 0:
				return  # at the edge: let focus move on to the colours
			cursor = to
		accept_event()
		queue_redraw()

	func _draw() -> void:
		var a := area()
		var k := a.size.x / LOGIC.SIZE.x
		draw_set_transform(a.position, 0.0, Vector2(k, k))
		for i in regions.size():
			var poly: PackedVector2Array = regions[i]["poly"]
			draw_colored_polygon(poly, Color.WHITE if state[i] == LOGIC.BLANK else LOGIC.PALETTE[state[i]][1])
			var edge := poly.duplicate()
			edge.append(poly[0])
			draw_polyline(edge, UI.INK, 4.0, true)
			for line: PackedVector2Array in regions[i]["lines"]:
				draw_polyline(line, UI.INK, 3.0, true)
		draw_rect(Rect2(Vector2.ZERO, LOGIC.SIZE), UI.INK, false, 6.0)
		if has_focus() and cursor >= 0:
			var p: Vector2 = points[cursor]["pos"]
			for pass_: Array in [[UI.INK, 11.0], [Color.WHITE, 5.0]]:
				draw_arc(p, 22.0, 0.0, TAU, 32, pass_[0], pass_[1], true)
				for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					draw_line(p + d * 14.0, p + d * 36.0, pass_[0], pass_[1])


var args: Dictionary = {}
var _picture := 0
var _colour := 0
var _state: Array = []
var _history: Array = []
var _canvas: Canvas
var _swatches: Array[Button] = []
var _chosen: Label
var _name: Label
var _about: Label
var _undo: Button
var _clear: Button


func _ready() -> void:
	var content := Shell.open(self, Loc.t("tm_title"), str(args.get("back", "minigames")), {"help": HELP, "keys": Loc.pick(KEYS)})
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 18)
	content.add_child(hb)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	hb.add_child(left)
	_canvas = Canvas.new()
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.tapped.connect(fill)
	left.add_child(_canvas)
	_name = UI.label("", 24, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	left.add_child(_name)
	_about = UI.label("", 17, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_about.custom_minimum_size = Vector2(0, 48)
	left.add_child(_about)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	side.add_theme_constant_override("separation", 10)
	hb.add_child(side)
	_chosen = UI.label("", 21)
	side.add_child(_chosen)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	side.add_child(grid)
	for i in LOGIC.PALETTE.size():
		grid.add_child(_swatch(i))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	side.add_child(row)
	_undo = UI.button(Loc.t("tm_undo"), func(): undo(), Vector2(0, 60))
	_clear = UI.button(Loc.t("tm_clear"), func(): clear(), Vector2(0, 60))
	for b: Button in [_undo, _clear]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	side.add_child(UI.primary(UI.button(Loc.t("tm_next"), func(): show_picture(_picture + 1), Vector2(0, 64))))
	pick(0)
	show_picture(maxi(LOGIC.PICTURES.find(str(args.get("picture", ""))), 0))


## A paint block with its name written on it, so colour is never the only clue.
func _swatch(i: int) -> Button:
	var colour: Color = LOGIC.PALETTE[i][1]
	var b := UI.button(Loc.t(LOGIC.PALETTE[i][0]), func(): pick(i), Vector2(0, 62))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggle_mode = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_override("font", UI.FONT_STRONG)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_constant_override("line_spacing", -4)
	var text := UI.INK if colour.get_luminance() > 0.42 else Color.WHITE
	for k: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, text)
	var plain := UI.box(colour, UI.INK, 16, 2, 6)
	var chosen := UI.box(colour, UI.INK, 2, 8, 6)  # thick square frame: the choice shows by shape
	for s: StyleBoxFlat in [plain, chosen]:
		s.content_margin_top = 2.0
		s.content_margin_bottom = 2.0
	for st: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(st, plain)
	for st: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, chosen)
	_swatches.append(b)
	return b


func pick(i: int) -> void:
	_colour = i
	for k in _swatches.size():
		_swatches[k].set_pressed_no_signal(k == i)
	_chosen.text = Loc.t("tm_chosen") % Loc.t(LOGIC.PALETTE[i][0])


func show_picture(i: int) -> void:
	_picture = posmod(i, LOGIC.PICTURES.size())
	var id: String = LOGIC.PICTURES[_picture]
	var list := LOGIC.regions(id)
	if not _kept.has(id):
		_kept[id] = {"state": LOGIC.blank_state(list.size()), "history": []}
	_state = _kept[id]["state"]
	_history = _kept[id]["history"]
	_canvas.regions = list
	if not _anchors.has(id):
		_anchors[id] = LOGIC.anchors(list)
	_canvas.points = _anchors[id]
	_canvas.state = _state
	_canvas.cursor = -1
	_name.text = Loc.t("tm_p_" + id)
	_refresh()


func fill(region: int) -> void:
	if LOGIC.paint(_state, _history, region, _colour):
		if _state.count(LOGIC.BLANK) == 0:
			Sfx.play("good")
		else:
			Sfx.play("click")
		_refresh()


func undo() -> void:
	LOGIC.undo(_state, _history)
	_refresh()


func clear() -> void:
	LOGIC.clear(_state, _history)  # one Undo brings it all back
	_refresh()


func _refresh() -> void:
	var done := _state.count(LOGIC.BLANK) == 0
	_about.text = Loc.t("tm_done") if done else Loc.t("tm_a_" + str(LOGIC.PICTURES[_picture]))
	var empty := _state.count(LOGIC.BLANK) == _state.size()
	var lost_focus := (_undo.has_focus() and _history.is_empty()) or (_clear.has_focus() and empty)
	_undo.disabled = _history.is_empty()
	_clear.disabled = empty
	if lost_focus:
		_swatches[_colour].grab_focus()
	_canvas.queue_redraw()


func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_Z and k.is_command_or_control_pressed():
		undo()
	elif k.keycode >= KEY_0 and k.keycode <= KEY_9 and not k.is_command_or_control_pressed():
		pick(posmod(k.keycode - KEY_1, 10))
	else:
		return
	get_viewport().set_input_as_handled()
