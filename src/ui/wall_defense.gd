extends Control
## "Giữ thành" (hold the wall): lane tower-defence on a 5 x 9 board, 6 famous battles. Logic: src/core/wall_defense_logic.gd
## (fixed 15 Hz steps, no nodes per enemy); the board is one Control that is redrawn once per logic step.
## Flow: home (battle list + difficulty) -> briefing (history, defenders) -> battle -> result (stars, "You just learned").
## Placing: pick a defender below, tap a square. Tap a placed defender twice to take it down (3/4 of supplies back).
## Keys: arrows move the cursor, Enter/Space tap, 1-5 pick a defender, P pauses.
## Data: src/data/wall_defense.json (AI draft, check: true). Save keys: wd_stars, wd_best, wd_mode.
## Args: back (scene to return to, default "explore"), stage (int, open that briefing directly).

const K := preload("res://src/core/wall_defense_logic.gd")

const C_LANE_A := Color("d8c08a")
const C_LANE_B := Color("cdb27a")
const C_WALL := Color("9a9183")
const C_ENEMY := Color("8a2a2a")
const C_ENEMY_DARK := Color("4a1818")
const C_SKIN := Color("e6b88a")
const C_WOOD := Color("7a4b2a")
const C_STEEL := Color("a9b0b8")

## The drawn, tappable battlefield.
class Board extends Control:
	signal tapped(lane: int, col: int)
	signal picked(index: int)
	signal pause_key
	var g: RefCounted = null
	var cursor := Vector2i(3, 2)    # x = col, y = lane
	var ask := Vector2i(-1, -1)     # cell waiting for the second tap (remove)
	var paused := false
	var pause_text := ""
	var ask_text := ""
	var note := ""
	var note_t := 0.0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(300, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = true

	func _wall_w() -> float:
		return clampf(size.x * 0.045, 16.0, 44.0)

	func _cell_at(p: Vector2) -> Vector2i:
		var ww := _wall_w()
		var cw := (size.x - ww) / 9.0
		var ch := size.y / 5.0
		var col := int(floor((p.x - ww) / cw))
		var lane := int(floor(p.y / ch))
		if p.x < ww or col < 0 or col > 8 or lane < 0 or lane > 4:
			return Vector2i(-1, -1)
		return Vector2i(col, lane)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var c := _cell_at(e.position)
			if c.x >= 0:
				cursor = c
				queue_redraw()
				tapped.emit(c.y, c.x)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var nx := cursor.x
			var ny := cursor.y
			if e.is_action("ui_left"):
				nx -= 1
			elif e.is_action("ui_right"):
				nx += 1
			elif e.is_action("ui_up"):
				ny -= 1
			elif e.is_action("ui_down"):
				ny += 1
			elif e.is_action("ui_accept"):
				tapped.emit(cursor.y, cursor.x)
				accept_event()
				return
			elif e.keycode >= KEY_1 and e.keycode <= KEY_5:
				picked.emit(e.keycode - KEY_1)
				accept_event()
				return
			elif e.keycode == KEY_P:
				pause_key.emit()
				accept_event()
				return
			else:
				return
			if nx >= 0 and nx < 9 and ny >= 0 and ny < 5:
				cursor = Vector2i(nx, ny)
				queue_redraw()
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if g == null:
			return
		var ww := _wall_w()
		var cw := (size.x - ww) / 9.0
		var ch := size.y / 5.0
		var r := minf(cw, ch) * 0.42
		# lanes
		for l in 5:
			draw_rect(Rect2(ww, l * ch, cw * 9.0, ch), C_LANE_A if l % 2 == 0 else C_LANE_B)
		var grid := PackedVector2Array()
		for c in 10:
			grid.append(Vector2(ww + c * cw, 0.0))
			grid.append(Vector2(ww + c * cw, size.y))
		for l in 6:
			grid.append(Vector2(ww, l * ch))
			grid.append(Vector2(size.x, l * ch))
		draw_multiline(grid, Color(0.23, 0.14, 0.09, 0.28), 1.0)
		# the wall: darker and more cracked as health drops
		var lost: int = 10 - int(g.wall)
		draw_rect(Rect2(0, 0, ww, size.y), C_WALL.darkened(0.04 * lost))
		var crenel := PackedVector2Array()
		for l in 5:
			draw_rect(Rect2(ww - ww * 0.28, l * ch + ch * 0.12, ww * 0.28, ch * 0.3), C_WALL.lightened(0.15))
			draw_rect(Rect2(ww - ww * 0.28, l * ch + ch * 0.58, ww * 0.28, ch * 0.3), C_WALL.lightened(0.15))
		for i in lost:
			var y := size.y * (float(i) + 0.5) / 10.0
			crenel.append(Vector2(ww * 0.1, y))
			crenel.append(Vector2(ww * 0.6, y + ch * 0.2))
		if lost > 0:
			draw_multiline(crenel, Color(0.15, 0.1, 0.08, 0.9), 2.0)
		draw_line(Vector2(ww, 0), Vector2(ww, size.y), Color("3b2416"), 3.0)
		# defenders
		for l in 5:
			for c in 9:
				var i: int = l * 9 + c
				var t: String = g.u_type[i]
				if t == "":
					continue
				var ctr := Vector2(ww + (c + 0.5) * cw, (l + 0.5) * ch)
				_unit(t, ctr, r)
				var maxhp := float(g.UNITS[t]["hp"])
				var f := float(g.u_hp[i]) / maxhp
				if f < 0.999:
					_bar(Vector2(ctr.x - r, ctr.y + r * 1.05), r * 2.0, f, Color("3f6b3a"))
		# enemies
		for e: Dictionary in g.enemies:
			var ex: float = e["x"]
			var ctr := Vector2(ww + ex * cw - cw * 0.3, (int(e["lane"]) + 0.5) * ch)
			ctr.x = maxf(ctr.x, ww + r * 0.6)
			_enemy(str(e["type"]), ctr, r)
			var f := float(e["hp"]) / float(e["max"])
			if f < 0.999:
				_bar(Vector2(ctr.x - r, ctr.y - r * 1.25), r * 2.0, f, Color("b8321f"))
		# shots
		var shots := PackedVector2Array()
		for s: Array in g.fx:
			shots.append(Vector2(ww + float(s[1]) * cw, (int(s[0]) + 0.5) * ch - 4.0))
			shots.append(Vector2(ww + float(s[2]) * cw, (int(s[0]) + 0.5) * ch - 4.0))
		if shots.size() > 0:
			draw_multiline(shots, Color("f4e6c8"), 3.0)
		# cursor / removal prompt
		var cr := Rect2(ww + cursor.x * cw, cursor.y * ch, cw, ch)
		if has_focus():
			draw_rect(cr.grow(-2.0), Color("d9a12b"), false, 3.0)
		if ask.x >= 0:
			var ar := Rect2(ww + ask.x * cw, ask.y * ch, cw, ch).grow(-2.0)
			draw_rect(ar, Color(0.72, 0.2, 0.12, 0.25))
			draw_rect(ar, Color("b8321f"), false, 4.0)
			var f2 := UI.FONT_STRONG
			var sz := int(clampf(ch * 0.3, 14.0, 26.0))
			draw_string_outline(f2, Vector2(ar.position.x, ar.position.y + ar.size.y * 0.5 + sz * 0.35), ask_text, HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, sz, 5, Color("f4e6c8"))
			draw_string(f2, Vector2(ar.position.x, ar.position.y + ar.size.y * 0.5 + sz * 0.35), ask_text, HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, sz, Color("b8321f"))
		if note_t > 0.0 and note != "":
			var sz2 := int(clampf(size.y * 0.09, 16.0, 28.0))
			draw_string_outline(UI.FONT_STRONG, Vector2(ww, 8.0 + sz2), note, HORIZONTAL_ALIGNMENT_CENTER, size.x - ww, sz2, 6, Color("f4e6c8"))
			draw_string(UI.FONT_STRONG, Vector2(ww, 8.0 + sz2), note, HORIZONTAL_ALIGNMENT_CENTER, size.x - ww, sz2, Color("b8321f"))
		if paused:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.07, 0.05, 0.55))
			var sz3 := int(clampf(size.y * 0.16, 24.0, 56.0))
			draw_string(UI.FONT_STRONG, Vector2(0.0, size.y * 0.5 + sz3 * 0.3), pause_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, sz3, Color("f4e6c8"))

	func _bar(p: Vector2, w: float, f: float, col: Color) -> void:
		draw_rect(Rect2(p, Vector2(w, 5.0)), Color(0.15, 0.1, 0.08, 0.7))
		draw_rect(Rect2(p, Vector2(w * clampf(f, 0.0, 1.0), 5.0)), col)

	func _unit(t: String, c: Vector2, r: float) -> void:
		match t:
			"spear":
				draw_circle(c + Vector2(0, r * 0.3), r * 0.5, Color("2b3a67"))
				draw_circle(c + Vector2(0, -r * 0.4), r * 0.3, C_SKIN)
				draw_line(c + Vector2(r * 0.65, r * 0.95), c + Vector2(r * 0.65, -r * 0.7), C_WOOD, 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.52, -r * 0.7), c + Vector2(r * 0.78, -r * 0.7), c + Vector2(r * 0.65, -r * 1.1)]), C_STEEL)
			"archer":
				draw_circle(c + Vector2(-r * 0.2, r * 0.3), r * 0.48, Color("3f6b3a"))
				draw_circle(c + Vector2(-r * 0.2, -r * 0.4), r * 0.3, C_SKIN)
				draw_arc(c + Vector2(r * 0.1, 0), r * 0.8, -1.1, 1.1, 10, C_WOOD, 3.0)
				draw_line(c + Vector2(r * 0.1 + cos(-1.1) * r * 0.8, sin(-1.1) * r * 0.8), c + Vector2(r * 0.1 + cos(1.1) * r * 0.8, sin(1.1) * r * 0.8), Color("f4e6c8"), 1.5)
				draw_line(c + Vector2(-r * 0.1, 0), c + Vector2(r * 0.9, 0), C_WOOD, 2.0)
			"crossbow":
				draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.12), Vector2(r * 1.7, r * 0.26)), C_WOOD)
				draw_polyline(PackedVector2Array([c + Vector2(r * 0.35, -r * 0.85), c + Vector2(r * 0.85, 0), c + Vector2(r * 0.35, r * 0.85)]), Color("d9a12b"), 4.0)
				draw_line(c + Vector2(-r * 0.3, 0), c + Vector2(r * 1.0, 0), C_STEEL, 2.0)
				draw_circle(c + Vector2(-r * 0.7, r * 0.45), r * 0.3, C_SKIN)
				draw_rect(Rect2(c + Vector2(-r * 0.95, r * 0.55), Vector2(r * 0.5, r * 0.4)), Color("2b3a67"))
			"elephant":
				draw_rect(Rect2(c + Vector2(-r * 1.0, -r * 0.55), Vector2(r * 1.6, r * 1.0)), Color("7d7a76"))
				draw_rect(Rect2(c + Vector2(-r * 0.85, r * 0.4), Vector2(r * 0.3, r * 0.55)), Color("6a6763"))
				draw_rect(Rect2(c + Vector2(r * 0.15, r * 0.4), Vector2(r * 0.3, r * 0.55)), Color("6a6763"))
				draw_circle(c + Vector2(r * 0.75, -r * 0.2), r * 0.5, Color("8b8883"))
				draw_circle(c + Vector2(r * 0.4, -r * 0.25), r * 0.3, Color("6a6763"))
				draw_polyline(PackedVector2Array([c + Vector2(r * 1.05, -r * 0.05), c + Vector2(r * 1.2, r * 0.45), c + Vector2(r * 1.05, r * 0.8)]), Color("6a6763"), 5.0)
				draw_line(c + Vector2(r * 0.95, r * 0.1), c + Vector2(r * 1.25, r * 0.2), Color("f4e6c8"), 3.0)
				draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.95), Vector2(r * 0.9, r * 0.4)), Color("b8321f"))
				draw_circle(c + Vector2(-r * 0.1, -r * 0.8), r * 0.25, C_SKIN)
			"stake":
				for k in 3:
					var bx := c.x + (k - 1) * r * 0.62
					draw_colored_polygon(PackedVector2Array([Vector2(bx - r * 0.28, c.y + r * 0.8), Vector2(bx + r * 0.28, c.y + r * 0.8), Vector2(bx, c.y - r * 0.5 - (k % 2) * r * 0.3)]), Color("a9743a"))

	func _enemy(t: String, c: Vector2, r: float) -> void:
		match t:
			"foot":
				draw_circle(c + Vector2(0, r * 0.3), r * 0.5, C_ENEMY)
				draw_circle(c + Vector2(0, -r * 0.4), r * 0.3, C_SKIN)
				draw_line(c + Vector2(-r * 0.5, r * 0.1), c + Vector2(-r * 1.0, -r * 0.6), C_STEEL, 3.0)
			"shield":
				draw_circle(c + Vector2(r * 0.1, r * 0.3), r * 0.5, C_ENEMY)
				draw_circle(c + Vector2(r * 0.1, -r * 0.4), r * 0.3, C_SKIN)
				draw_rect(Rect2(c + Vector2(-r * 0.95, -r * 0.7), Vector2(r * 0.5, r * 1.5)), C_ENEMY_DARK)
				draw_rect(Rect2(c + Vector2(-r * 0.95, -r * 0.7), Vector2(r * 0.5, r * 1.5)), Color("d9a12b"), false, 2.0)
			"cav":
				draw_rect(Rect2(c + Vector2(-r * 1.0, -r * 0.05), Vector2(r * 1.9, r * 0.6)), Color("6a4a32"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.0, -r * 0.05), c + Vector2(-r * 1.4, -r * 0.5), c + Vector2(-r * 0.7, -r * 0.2)]), Color("6a4a32"))
				draw_line(c + Vector2(-r * 0.8, r * 0.5), c + Vector2(-r * 0.9, r * 0.95), Color("6a4a32"), 3.0)
				draw_line(c + Vector2(r * 0.7, r * 0.5), c + Vector2(r * 0.8, r * 0.95), Color("6a4a32"), 3.0)
				draw_circle(c + Vector2(r * 0.1, -r * 0.35), r * 0.38, C_ENEMY)
				draw_line(c + Vector2(-r * 0.2, -r * 0.5), c + Vector2(-r * 1.1, -r * 1.0), C_STEEL, 3.0)
			"siege":
				draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.3), Vector2(r * 1.5, r * 0.75)), C_WOOD)
				draw_rect(Rect2(c + Vector2(-r * 1.4, -r * 0.05), Vector2(r * 0.9, r * 0.25)), C_STEEL)
				draw_circle(c + Vector2(-r * 0.4, r * 0.55), r * 0.28, C_ENEMY_DARK)
				draw_circle(c + Vector2(r * 0.5, r * 0.55), r * 0.28, C_ENEMY_DARK)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.3), c + Vector2(r * 0.8, -r * 0.3), c + Vector2(r * 0.1, -r * 0.95)]), C_ENEMY)
			"boss":
				var b := r * 1.15
				draw_circle(c + Vector2(0, b * 0.3), b * 0.55, C_ENEMY_DARK)
				draw_circle(c + Vector2(0, -b * 0.4), b * 0.32, C_SKIN)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-b * 0.3, -b * 0.6), c + Vector2(b * 0.3, -b * 0.6), c + Vector2(0, -b * 1.05)]), Color("d9a12b"))
				draw_line(c + Vector2(b * 0.7, b * 0.8), c + Vector2(b * 0.7, -b * 0.9), C_WOOD, 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(b * 0.7, -b * 0.9), c + Vector2(b * 1.2, -b * 0.7), c + Vector2(b * 0.7, -b * 0.5)]), Color("b8321f"))
				draw_line(c + Vector2(-b * 0.55, b * 0.1), c + Vector2(-b * 1.1, -b * 0.6), C_STEEL, 4.0)


var args: Dictionary = {}
var g: RefCounted = null
var _vb: VBoxContainer
var _header: Control
var _margin: MarginContainer
var _body: VBoxContainer
var _stage := 0
var _mode := "easy"
var _sel := "spear"
var _paused := false
var _acc := 0.0
var _rng := RandomNumberGenerator.new()
var _board: Board
var _pal: Dictionary = {}       # unit id -> Button
var _pal_dim: Dictionary = {}
var _pause_btn: Button
var _wall_l: Label
var _luong_l: Label
var _wave_l: Label
var _last_wave := 0
var _mode_btns: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	Sfx.music("story")
	var content := UI.page(self, Loc.t("wd_title"), str(args.get("back", "explore")))
	_vb = content.get_parent() as VBoxContainer
	_header = _vb.get_child(0) as Control
	_margin = _vb.get_parent() as MarginContainer
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_mode = K.get_mode(Save)
	set_process(false)
	if K.stage_count() == 0:
		_body.add_child(UI.label("?", 26, UI.RED))
		return
	if args.has("stage") and int(args["stage"]) >= 0 and int(args["stage"]) < K.stage_count():
		show_briefing(int(args["stage"]))
	else:
		show_home()


func _clear() -> void:
	set_process(false)
	_board = null
	_pal.clear()
	_pal_dim.clear()
	_mode_btns.clear()
	_pause_btn = null
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _chrome(play: bool) -> void:
	_header.visible = not play
	_margin.add_theme_constant_override("margin_top", 8 if play else 28)
	_margin.add_theme_constant_override("margin_bottom", 8 if play else 24)
	_margin.add_theme_constant_override("margin_left", 14 if play else 40)
	_margin.add_theme_constant_override("margin_right", 14 if play else 40)


func _scroll_box() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


## Text in the chosen language, and the other beneath it in bilingual mode.
func _add_text(into: Control, d: Dictionary, size: int, col: Color = UI.INK) -> void:
	into.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and Loc.pick(d, Loc.other()) != "":
		into.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 3, 15), Color(UI.INK, 0.7)))


# ---- difficulty row ----------------------------------------------------------------------------------

func _mode_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := UI.label(Loc.t("wd_mode_label"), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	for m: String in K.MODES:
		var b := UI.button(Loc.t("wd_mode_" + m), set_mode.bind(m), Vector2(120, 56))
		b.toggle_mode = true
		b.button_pressed = m == _mode
		b.name = "Mode_" + m
		row.add_child(b)
		_mode_btns[m] = b
	return row


func set_mode(m: String) -> void:
	if not K.MODES.has(m):
		return
	_mode = m
	K.set_mode(Save, m)
	for k: String in _mode_btns:
		(_mode_btns[k] as Button).set_pressed_no_signal(k == m)


# ---- home ---------------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	_chrome(false)
	_paused = false
	_body.add_child(UI.label(Loc.t("wd_intro"), 20, UI.INK))
	_body.add_child(_mode_row())
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("wd_progress") % [K.total_stars(Save), K.stage_count() * 3], 19, UI.INDIGO))
	var first: Button = null
	for i in K.stage_count():
		var s := K.stage(i)
		var id := K.stage_id(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var open := K.unlocked(Save, i)
		var txt: String
		if open:
			var tail := Loc.t("wd_stage_best") % K.best_of(Save, id) if K.has_best(Save, id) else Loc.t("wd_stage_new")
			txt = "%s\n%s - %s" % [Loc.t("wd_stage_btn") % [i + 1, Loc.pick(s["name"])], Loc.pick(s["year"]), tail]
		else:
			txt = Loc.t("wd_stage_locked") % (i + 1)
		var b := UI.button(txt, show_briefing.bind(i), Vector2(0, 68))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not open
		b.name = "Stage%d" % i
		row.add_child(b)
		row.add_child(UI.stars(K.stars_of(Save, id), 26.0))
		if open and (first == null or K.stars_of(Save, id) == 0 or i == 0):
			if first == null or K.stars_of(Save, K.stage_id(i - 1)) >= 1:
				first = b
	vb.add_child(UI.label(Loc.t("wd_draft"), 16, Color(UI.INK, 0.65)))
	if first:
		first.grab_focus()


# ---- briefing -----------------------------------------------------------------------------------------

func show_briefing(i: int) -> void:
	if i < 0 or i >= K.stage_count():
		show_home()
		return
	_clear()
	_chrome(false)
	_stage = i
	_mode = K.get_mode(Save)
	var s := K.stage(i)
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("wd_stage_btn") % [i + 1, Loc.pick(s["name"])], 30, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	vb.add_child(UI.label(Loc.pick(s["year"]), 20, UI.INDIGO))
	_add_text(vb, s["brief"], 21)
	vb.add_child(UI.label(Loc.t("wd_enemy") % Loc.pick(s["who"]), 20, UI.RED))
	vb.add_child(UI.label(Loc.t("wd_units_head"), 22, UI.INDIGO))
	for u in s["units"]:
		vb.add_child(UI.label(Loc.t("wd_unit_line") % [Loc.t("wd_u_" + str(u)), K.cost(str(u)), Loc.t("wd_u_%s_d" % u)], 18, UI.INK))
	vb.add_child(UI.label(Loc.t("wd_howto"), 18, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.t("wd_draft"), 15, Color(UI.INK, 0.65)))
	_body.add_child(UI.label(Loc.t("wd_mode_" + _mode + "_d"), 17, Color(UI.INK, 0.8)) if false else Control.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var mr := _mode_row()
	row.add_child(mr)
	var go := UI.primary(UI.button(Loc.t("wd_start"), func(): start_battle(_stage, _mode, _rng.randi()), Vector2(0, 56)))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.name = "Start"
	row.add_child(go)
	var back := UI.button(Loc.t("wd_to_list"), show_home, Vector2(0, 56))
	row.add_child(back)
	go.grab_focus()


# ---- battle -------------------------------------------------------------------------------------------

func start_battle(i: int, mode: String, seed_v: int) -> void:
	_stage = i
	_mode = mode
	g = K.new()
	g.setup(i, mode, seed_v)
	_paused = false
	_acc = 0.0
	_last_wave = 0
	_sel = "spear" if g.avail.has("spear") else str(g.avail[0])
	_build_battle()


func restart() -> void:
	start_battle(_stage, _mode, _rng.randi())


func _build_battle() -> void:
	_clear()
	_chrome(true)
	_body.add_theme_constant_override("separation", 6)
	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 8)
	_body.add_child(hud)
	_pause_btn = UI.button(Loc.t("wd_pause"), toggle_pause, Vector2(0, 56))
	_pause_btn.name = "Pause"
	hud.add_child(_pause_btn)
	var rb := UI.button(Loc.t("wd_restart"), restart, Vector2(0, 56))
	rb.name = "Restart"
	hud.add_child(rb)
	var qb := UI.button(Loc.t("wd_quit"), _quit, Vector2(0, 56))
	qb.name = "Quit"
	hud.add_child(qb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(sp)
	_wall_l = UI.label("", 22, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_luong_l = UI.label("", 22, Color("8a5a10"), HORIZONTAL_ALIGNMENT_LEFT, false)
	_wave_l = UI.label("", 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	for l: Label in [_wall_l, _luong_l, _wave_l]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hud.add_child(l)
	_board = Board.new()
	_board.g = g
	_board.pause_text = Loc.t("wd_paused")
	_board.ask_text = Loc.t("wd_remove_ask")
	_board.tapped.connect(tap_cell)
	_board.picked.connect(func(n: int): if n < g.avail.size(): pick_unit(str(g.avail[n])))
	_board.pause_key.connect(toggle_pause)
	_body.add_child(_board)
	var pal := HBoxContainer.new()
	pal.add_theme_constant_override("separation", 6)
	_body.add_child(pal)
	var n := 0
	for u: String in g.avail:
		n += 1
		var b := UI.button("%d %s\n%d" % [n, Loc.t("wd_u_" + u), K.cost(u)], pick_unit.bind(u), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.name = "Unit_" + u
		pal.add_child(b)
		_pal[u] = b
	_refresh_hud()
	_board.grab_focus()
	set_process(true)


func _quit() -> void:
	show_home()


func pick_unit(t: String) -> void:
	if g == null or not g.avail.has(t):
		return
	_sel = t
	_refresh_hud()


func toggle_pause() -> void:
	if g == null or g.finished() or _board == null:
		return
	_paused = not _paused
	_board.paused = _paused
	_board.ask = Vector2i(-1, -1)
	_pause_btn.text = Loc.t("wd_resume") if _paused else Loc.t("wd_pause")
	if _paused:
		UI.primary(_pause_btn)
	else:
		for k: String in ["normal", "hover", "pressed"]:
			_pause_btn.remove_theme_stylebox_override(k)
		for k: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			_pause_btn.remove_theme_color_override(k)
	_board.queue_redraw()


func tap_cell(lane: int, col: int) -> void:
	if g == null or _paused or g.finished() or _board == null:
		return
	if g.unit_at(lane, col) != "":
		if _board.ask == Vector2i(col, lane):
			g.remove(lane, col)
			_board.ask = Vector2i(-1, -1)
			Sfx.play("upgrade", 0.5, 0.7)
		else:
			_board.ask = Vector2i(col, lane)
		_refresh_hud()
		_board.queue_redraw()
		return
	_board.ask = Vector2i(-1, -1)
	var why: String = g.can_place(_sel, lane, col)
	if why == "":
		g.place(_sel, lane, col)
		Sfx.play("upgrade", 0.6)
	elif why == "cost":
		_note(Loc.t("wd_no_luong"))
		Sfx.play("bad", 0.5)
	_refresh_hud()
	_board.queue_redraw()


func _note(s: String) -> void:
	_board.note = s
	_board.note_t = 1.4


func _process(delta: float) -> void:
	advance(delta)


## Advance the battle by real time `dt`: fixed logic steps, one redraw per call that stepped.
func advance(dt: float) -> void:
	if g == null or _paused or g.finished() or _board == null:
		return
	_acc += minf(dt, 0.25)
	var n := 0
	var snd := {}
	while _acc >= K.DT and n < 5:
		g.step()
		_acc -= K.DT
		n += 1
		for e: String in g.events:
			snd[e] = true
		g.events.clear()
		if g.finished():
			break
	if n == 0:
		return
	_board.note_t = maxf(_board.note_t - n * K.DT, 0.0)
	_play_sounds(snd)
	_refresh_hud()
	_board.queue_redraw()
	if g.finished():
		_finish()


func _play_sounds(snd: Dictionary) -> void:
	if g.wave_now() > _last_wave:
		_last_wave = g.wave_now()
		Sfx.play("horn", 0.5)
	if snd.has("win"):
		Sfx.play("win")
	elif snd.has("lose"):
		Sfx.play("lose")
	elif snd.has("breach"):
		Sfx.play("hurt", 0.9)
	elif snd.has("fall"):
		Sfx.play("crack", 0.6)
	elif snd.has("kill"):
		Sfx.play("hit", 0.45)
	elif snd.has("shoot"):
		Sfx.play("shoot", 0.25)
	elif snd.has("stake"):
		Sfx.play("stake", 0.5)
	elif snd.has("hit"):
		Sfx.play("swing", 0.3)


func _refresh_hud() -> void:
	if _wall_l == null:
		return
	_wall_l.text = Loc.t("wd_wall") % [g.wall, K.WALL_MAX]
	_luong_l.text = Loc.t("wd_luong") % int(floor(g.luong))
	_wave_l.text = Loc.t("wd_wave") % [maxi(g.wave_now(), 1), g.waves]
	for u: String in _pal:
		var b: Button = _pal[u]
		b.set_pressed_no_signal(u == _sel)
		var ok: bool = g.luong >= K.cost(u)
		if _pal_dim.get(u, true) != ok:
			_pal_dim[u] = ok
			b.modulate = Color(1, 1, 1, 1.0 if ok else 0.6)


# ---- result -------------------------------------------------------------------------------------------

func _finish() -> void:
	var won: bool = g.state == "won"
	var id := K.stage_id(_stage)
	var fresh := false
	if won:
		fresh = K.record(Save, id, g.score(), g.stars())
	_show_result(won, fresh)


func _show_result(won: bool, fresh: bool) -> void:
	var s := K.stage(_stage)
	_clear()
	_chrome(false)
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("wd_win") if won else Loc.t("wd_lose"), 32, UI.GREEN if won else UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	row.add_child(UI.stars(g.stars(), 36.0))
	var st := UI.label(Loc.t("wd_stars") % g.stars(), 24, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(st)
	vb.add_child(UI.label(Loc.t("wd_score") % [g.score(), g.wall, g.kills], 20, UI.INK))
	if fresh:
		vb.add_child(UI.label(Loc.t("wd_record"), 24, UI.GREEN))
	vb.add_child(UI.label(Loc.t("wd_best_line") % K.best_of(Save, K.stage_id(_stage)), 18, Color(UI.INK, 0.8)))
	if not won:
		vb.add_child(UI.label(Loc.t("wd_tip_lose"), 20, UI.INDIGO))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), UI.INDIGO, 12, 3, 12))
	vb.add_child(box)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	box.add_child(lv)
	lv.add_child(UI.label(Loc.t("wd_learned"), 24, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	_add_text(lv, s["learn"], 20)
	lv.add_child(UI.label(Loc.t("wd_draft"), 15, Color(UI.INK, 0.65)))
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 10)
	_body.add_child(br)
	var again := UI.primary(UI.button(Loc.t("wd_restart"), restart, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.name = "Again"
	br.add_child(again)
	if won and _stage + 1 < K.stage_count():
		var nx := UI.button(Loc.t("wd_next"), show_briefing.bind(_stage + 1), Vector2(0, 56))
		nx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nx.name = "Next"
		br.add_child(nx)
	var lb := UI.button(Loc.t("wd_to_list"), show_home, Vector2(0, 56))
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	br.add_child(lb)
	again.grab_focus()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return _paused or not is_processing()
