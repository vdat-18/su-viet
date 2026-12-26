extends Control
## "Dap de giu lang" (hold the dike): turn-based puzzle on a small grid. Logic: src/core/dike_logic.gd.
## Home = level list (12 levels, unlocked one after another). Play = the board (drawn with _draw, tap or
## arrow keys + Enter) and a side panel with the forecast, resources, jobs, undo and "end turn".
## After a level: result with stars and a history card (src/data/dike.json "facts", AI draft). Header and cards: game_shell.gd.
## Keys: arrows move the cursor, Enter/Space place, 1-4 pick a job, E ends the turn, U undoes.
## Progress (Save): dk_stars {level id: best stars}, dk_best {level id: best score}, dk_runs (int).
## Args: back (scene to return to, default "explore"), level (int, open that level directly).

const Shell := preload("res://src/ui/game_shell.gd")
const DK := preload("res://src/core/dike_logic.gd")

const C_RIVER := Color("3f78b5")
const C_LAND := Color("c9a66b")
const C_FIELD := Color("8fb25a")
const C_VILLAGE := Color("e0c48a")
const C_WET := Color(0.2, 0.5, 0.95, 0.5)
const C_PREVIEW := Color(0.45, 0.7, 1.0, 0.32)

const FRAME := 6.0             # ink and gold rim around the grid

## The drawn, tappable grid. Emits cell_chosen(index) on tap / Enter.
class Board extends Control:
	signal cell_chosen(i: int)
	var st: Dictionary = {}
	var cursor := 0
	var wet: Array = []        # cells flooded by the last turn (strong overlay)
	var preview: PackedInt32Array = PackedInt32Array()

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(300, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func geom() -> Dictionary:
		var w := int(st.get("w", 1))
		var h := int(st.get("h", 1))
		var cs := minf((size.x - 2.0 * FRAME) / w, (size.y - 2.0 * FRAME) / h)
		var org := Vector2((size.x - cs * w) / 2.0, (size.y - cs * h) / 2.0)
		return {"cs": cs, "org": org, "w": w, "h": h}

	func cell_at(p: Vector2) -> int:
		if st.is_empty():
			return -1
		var g := geom()
		var rel: Vector2 = (p - (g["org"] as Vector2)) / float(g["cs"])
		var x := int(floor(rel.x))
		var y := int(floor(rel.y))
		if rel.x < 0 or rel.y < 0 or x >= int(g["w"]) or y >= int(g["h"]):
			return -1
		return y * int(g["w"]) + x

	func _gui_input(e: InputEvent) -> void:
		if st.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := cell_at(e.position)
			if i >= 0:
				cursor = i
				queue_redraw()
				cell_chosen.emit(i)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var w := int(st["w"])
			var h := int(st["h"])
			var cx := cursor % w
			var cy := cursor / w
			var nx := cx
			var ny := cy
			if e.is_action("ui_left"):
				nx -= 1
			elif e.is_action("ui_right"):
				nx += 1
			elif e.is_action("ui_up"):
				ny -= 1
			elif e.is_action("ui_down"):
				ny += 1
			elif e.is_action("ui_accept"):
				cell_chosen.emit(cursor)
				accept_event()
				return
			else:
				return
			if nx >= 0 and ny >= 0 and nx < w and ny < h:
				cursor = ny * w + nx
				queue_redraw()
				accept_event()   # at an edge the key is left alone so focus can leave the board

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if st.is_empty():
			return
		var g := geom()
		var cs: float = g["cs"]
		var org: Vector2 = g["org"]
		var w: int = g["w"]
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var fsz := int(clampf(cs * 0.24, 13.0, 24.0))
		var n := (st["kind"] as PackedInt32Array).size()
		var grid := Rect2(org, Vector2(cs * w, cs * int(g["h"])))
		draw_rect(grid.grow(FRAME), UI.INK)
		draw_rect(grid.grow(FRAME - 2.0), UI.GOLD)
		draw_rect(grid.grow(2.0), UI.INK)
		var thin := maxf(1.5, cs * 0.03)
		for i in n:
			var x := i % w
			var y := i / w
			var at := org + Vector2(x, y) * cs
			var r := Rect2(at, Vector2(cs, cs))
			var k := int(st["kind"][i])
			var col := C_LAND
			if k == DK.RIVER:
				col = C_RIVER
			elif k == DK.FIELD:
				col = C_FIELD
			elif k == DK.VILLAGE:
				col = C_VILLAGE
			draw_rect(r, col if (x + y) % 2 == 0 else col.darkened(0.05))
			if k == DK.RIVER:
				_waves(at, cs, Color(1, 1, 1, 0.75), thin, 3)
			elif k == DK.FIELD:   # tufts of rice
				var rice := PackedVector2Array()
				for j in 9:
					var foot := at + Vector2(0.24 + 0.26 * (j % 3), 0.42 + 0.24 * (j / 3)) * cs
					for lean: float in [-0.06, 0.0, 0.06]:
						rice.append(foot)
						rice.append(foot + Vector2(lean, -0.14 if lean == 0.0 else -0.1) * cs)
				draw_multiline(rice, UI.GREEN_DEEP, thin)
			elif k == DK.VILLAGE:   # house with a tiled roof
				var body := Rect2(at + Vector2(0.24, 0.5) * cs, Vector2(0.52, 0.32) * cs)
				draw_rect(body, UI.PAPER_LIGHT)
				draw_rect(Rect2(at + Vector2(0.44, 0.6) * cs, Vector2(0.13, 0.22) * cs), UI.INK)
				draw_rect(body, UI.INK, false, thin)
				var roof := PackedVector2Array([at + Vector2(0.12, 0.52) * cs, at + Vector2(0.3, 0.24) * cs, at + Vector2(0.7, 0.24) * cs, at + Vector2(0.88, 0.52) * cs])
				draw_colored_polygon(roof, UI.RED)
				roof.append(roof[0])
				draw_polyline(roof, UI.INK, thin)
			# dike: one course of earth for every step of its height, grass on top
			var dk := int(st["dike"][i])
			if dk > 0 and k == DK.LAND:
				for j in dk:
					var inset := 0.06 + 0.05 * j
					var course := Rect2(at + Vector2(inset, 0.78 - 0.17 * j) * cs, Vector2(1.0 - 2.0 * inset, 0.17) * cs)
					draw_rect(course, Color("7a5530") if j % 2 == 0 else Color("8a6338"))
					draw_rect(course, UI.INK, false, thin)
				var crown := at + Vector2(0.06 + 0.05 * (dk - 1), 0.95 - 0.17 * dk) * cs
				draw_line(crown, Vector2(at.x + at.x + cs - crown.x, crown.y), UI.GREEN, thin * 2.5)
			if int(st["sink"][i]) == 1 and k != DK.RIVER:   # canal
				var ditch := r.grow(-cs * 0.1)
				draw_rect(ditch, C_RIVER)
				draw_rect(ditch, UI.INK, false, thin)
				_waves(at, cs, Color.WHITE, thin, 2)
			if int(st["evac"][i]) == 1:   # flag: the villagers have left
				var pole := at + Vector2(0.84, 0.44) * cs
				draw_line(pole, pole - Vector2(0, 0.38) * cs, UI.INK, thin * 1.5)
				var cloth := PackedVector2Array([pole - Vector2(0, 0.38) * cs, pole - Vector2(0.28, 0.28) * cs, pole - Vector2(0, 0.18) * cs])
				draw_colored_polygon(cloth, UI.INDIGO)
			# water: hatched where it will come, solid with waves where it stands
			if preview.size() == n and preview[i] == 1 and k != DK.RIVER:
				draw_rect(r, C_PREVIEW)
				var hatch := PackedVector2Array()
				for j in 3:
					var d := cs * (0.35 + 0.3 * j)
					hatch.append(at + Vector2(maxf(0.0, d - cs), minf(d, cs)))
					hatch.append(at + Vector2(minf(d, cs), maxf(0.0, d - cs)))
				draw_multiline(hatch, Color(UI.INDIGO, 0.5), thin)
			if wet.has(i):
				draw_rect(r, C_WET)
				_waves(at, cs, Color.WHITE, thin * 1.5, 2)
			# height on a paper tag
			if k != DK.RIVER:
				var t := str(DK.height(st, i))
				var tag := Vector2(maxf(fsz * 1.25, font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 8.0), fsz * 1.25)
				var box := Rect2(at + Vector2(3, 3), tag)
				draw_rect(box, UI.PAPER_LIGHT)
				draw_rect(box, UI.INK, false, 1.5)
				draw_string(font, Vector2(box.position.x, box.get_center().y + (font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5), t, HORIZONTAL_ALIGNMENT_CENTER, tag.x, fsz, UI.INK)
			# losses
			if int(st["lost"][i]) == 1:
				for pass_i in 2:
					var ink := UI.INK if pass_i == 0 else UI.RED
					var wide := maxf(4.0, cs * 0.08) + (4.0 if pass_i == 0 else 0.0)
					draw_line(at + Vector2(0.2, 0.2) * cs, at + Vector2(0.8, 0.8) * cs, ink, wide)
					draw_line(at + Vector2(0.8, 0.2) * cs, at + Vector2(0.2, 0.8) * cs, ink, wide)
			draw_rect(r, Color(UI.INK, 0.35), false, 1.0)
		var cr := Rect2(org + Vector2(cursor % w, cursor / w) * cs, Vector2(cs, cs)).grow(-2.0)
		draw_rect(cr, UI.INK, false, 7.0 if has_focus() else 4.0)
		draw_rect(cr, UI.GOLD_LIGHT, false, 4.0 if has_focus() else 2.0)

	func _waves(at: Vector2, cs: float, ink: Color, wide: float, rows: int) -> void:
		for j in rows:
			var line := PackedVector2Array()
			for k in 9:
				line.append(at + Vector2(0.14 + 0.09 * k, float(j + 1) / (rows + 1) + sin(k * PI * 0.5) * 0.035) * cs)
			draw_polyline(line, ink, wide)


## The whole flood season: one column of water per turn, its height in thuoc on top, this turn in gold.
class Gauge extends Control:
	var levels: Array = []
	var now := 0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 84)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if levels.is_empty():
			return
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var step := size.x / levels.size()
		var bw := minf(step - 8.0, 44.0)
		var most := maxf(float(levels.max()), 1.0)
		var base := size.y - 2.0
		for i in levels.size():
			var v := int(levels[i])
			var hgt := maxf(3.0, (base - 26.0) * v / most)
			var r := Rect2((i + 0.5) * step - bw * 0.5, base - hgt, bw, hgt)
			var past := i < now
			draw_rect(r, UI.PAPER_SHADE if past else C_RIVER)
			draw_rect(r, UI.INK_SOFT if past else UI.INK, false, 2.0)
			if i == now:
				draw_rect(r.grow(2.0), UI.INK, false, 5.0)
				draw_rect(r.grow(2.0), UI.GOLD, false, 3.0)
			draw_string(font, Vector2(r.position.x - 10.0, r.position.y - 6.0), str(v), HORIZONTAL_ALIGNMENT_CENTER, bw + 20.0, 18, UI.INK_SOFT if past else UI.INK)
		draw_line(Vector2(0, base), Vector2(size.x, base), UI.INK, 2.0)


var args: Dictionary = {}
var s: Dictionary = {}          # game state (DK.new_game)
var li := -1                    # current level index
var tool := "dike"
var undo_stack: Array = []
var last_report: Dictionary = {}
var _body: VBoxContainer
var _board: Board
var _status: Label
var _info: Label
var _labour: Label             # header plaque: labourers, material, points still safe
var _stock: Label
var _kept: Label
var _gauge: Gauge
var _fore: Label
var _after: Label
var _tool_btns: Dictionary = {}
var _end_btn: Button
var _undo_btn: Button
var _in_play := false
var _result_shown := false


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("dk_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("dk_intro"), Loc.t("dk_legend")]), "keys": Loc.t("dk_keys")})
	_labour = Shell.stat(content, "labour")
	_stock = Shell.stat(content, "stock", "stake")
	_kept = Shell.stat(content, "kept", "shield")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


func _clear() -> void:
	_in_play = false
	_board = null
	_tool_btns.clear()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(DK.levels()[i]["id"])


func stars_of(i: int) -> int:
	return int(_map("dk_stars").get(_lid(i), 0))


func unlocked(i: int) -> bool:
	return i == 0 or stars_of(i - 1) >= 1


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var n := DK.level_count()
	if n == 0:
		Shell.intro(_body, {"steps": [Loc.t("dk_empty")]})
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.custom_minimum_size.x = 600
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	var cleared := 0
	var total := 0
	var newest: Button = null
	for i in n:
		var st := stars_of(i)
		total += st
		if st >= 1:
			cleared += 1
		var b := _level_button(i)
		grid.add_child(b)
		if unlocked(i):
			newest = b
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(grid)
	var spec := {"lead": Loc.t("dk_progress") % [cleared, n, total], "steps": Shell.steps([Loc.t("dk_intro")]),
		"extra": room, "wide": true, "note": Loc.t("dk_note"),
		"seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")}
	if cleared == n:
		spec["aside"] = UI.card(UI.label(Loc.t("dk_all_done"), UI.T_BODY, UI.INK), "gold")
	Shell.intro(_body, spec)
	if newest:
		newest.grab_focus()


## One level: number coin, name, stars won.
func _level_button(i: int) -> Button:
	var open := unlocked(i)
	var b := UI.button("", func(): open_level(i), Vector2(260, 76))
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
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	if open:
		var name := Loc.pick(DK.levels()[i]["name"])
		var played := _map("dk_stars").has(_lid(i))
		var title := UI.label(name, UI.T_CAPTION, UI.INK)
		title.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		words.add_child(title)
		var won := UI.stars(stars_of(i), 20.0)
		won.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		words.add_child(won)
		b.set_meta("tip", "%s (%s)" % [Loc.t("dk_level_btn") % [i + 1, name], Loc.t("dk_level_stars") % stars_of(i) if played else Loc.t("dk_level_new")])
		if not played:
			UI.tone(b, "gold")
	else:
		words.add_child(UI.label(Shell.lock_line(Loc.t("dk_level_locked") % (i + 1), unlocked(i - 1)), UI.T_CAPTION, UI.INK_SOFT))
	var box := MarginContainer.new()
	UI.full(box)
	for side: Array in [["left", 14], ["right", 14], ["top", 8], ["bottom", 12]]:
		box.add_theme_constant_override("margin_" + str(side[0]), side[1])
	box.add_child(row)
	b.add_child(box)
	_let_through(box)
	box.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(76.0, box.get_combined_minimum_size().y))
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


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) level i.
func open_level(i: int) -> void:
	if i < 0 or i >= DK.level_count():
		_show_home()
		return
	li = i
	s = DK.new_game(i)
	undo_stack.clear()
	last_report = {}
	tool = "dike"
	_result_shown = false
	_build_play()
	_status.text = str(DK.levels()[i]["hint"][Loc.lang])


func _tool_available(t: String) -> bool:
	var lv: Dictionary = DK.levels()[li]
	match t:
		"canal": return bool(lv.get("canal_ok", false))
		"spill": return bool(lv.get("spill_ok", false))
		"evac": return bool(lv.get("evac_ok", true))
	return true


func _build_play() -> void:
	_clear()
	_in_play = true
	var low := get_viewport_rect().size.y < 600.0
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(row)
	var field := VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation", UI.S1 if low else UI.S3)
	row.add_child(field)
	# room for two lines at once: the board must not move under the finger when the words change
	_status = UI.heading("", UI.T_CAPTION, UI.INK)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.y = 2.0 * _status.get_theme_font("font").get_height(UI.fs(UI.T_CAPTION)) + 4.0
	field.add_child(_status if low else UI.well(_status))
	_board = Board.new()
	_board.cell_chosen.connect(func(c: int): act(c))
	field.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(340 if low else 390, 0)
	side.add_theme_constant_override("separation", UI.S2)
	row.add_child(side)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	side.add_child(sc)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(m[0]), m[1])
	sc.add_child(room)
	var jobs := VBoxContainer.new()
	jobs.add_theme_constant_override("separation", UI.S2)
	room.add_child(jobs)
	var news := VBoxContainer.new()
	news.add_theme_constant_override("separation", UI.S1)
	_info = UI.heading("", UI.T_H3)
	news.add_child(_info)
	_gauge = Gauge.new()
	_gauge.levels = (s["flood"] as Array).duplicate()
	news.add_child(_gauge)
	_fore = UI.heading("", UI.T_BODY, UI.INDIGO)
	news.add_child(_fore)
	_after = UI.label("", UI.T_CAPTION, UI.INK_SOFT)
	news.add_child(_after)
	jobs.add_child(UI.card(news))
	for t in DK.TYPES:
		if not _tool_available(t):
			continue
		var tt: String = t
		var b := UI.button(Loc.t("dk_tool_" + tt), func(): select_tool(tt), Vector2(0, 58))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
		jobs.add_child(b)
		_tool_btns[tt] = b
	# these two never scroll away
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S3)
	side.add_child(hb)
	_undo_btn = UI.button_icon("replay", Loc.t("dk_undo"), func(): undo(), Vector2(0, 60))
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_undo_btn.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	hb.add_child(_undo_btn)
	_end_btn = UI.primary(UI.button(Loc.t("dk_end"), func(): end_turn_ui(), Vector2(0, 60)))
	_end_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_btn.size_flags_stretch_ratio = 1.4
	_end_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_btn.add_theme_font_size_override("font_size", UI.fs(20))
	hb.add_child(_end_btn)
	_say(Loc.t("dk_status_start"))
	select_tool("dike")
	_refresh()
	_board.grab_focus()


## The line above the board.
func _say(text: String, ink: Color = UI.INK) -> void:
	if _status:
		_status.text = text
		_status.add_theme_color_override("font_color", ink)


func select_tool(t: String) -> void:
	if not _tool_available(t):
		return
	tool = t
	for k in _tool_btns:
		UI.selected(_tool_btns[k], k == tool)


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var lv: Dictionary = DK.levels()[li]
	var t := int(s["turn"])
	var nt := DK.turns(s)
	_info.text = "%s · %s" % [Loc.pick(lv["name"]), Loc.t("dk_turn") % [mini(t + 1, nt), nt]]
	if not bool(s["finished"]):
		var raw := int((s["flood"] as Array)[t])
		var eff := DK.level_for(s, t)
		_fore.text = (Loc.t("dk_forecast_spill") % [raw, eff]) if eff != raw else (Loc.t("dk_forecast") % raw)
		var rest := DK.forecast(s, t + 1)
		var parts: Array = []
		for v in rest:
			parts.append(str(int(v)))
		_after.text = (Loc.t("dk_after") % ", ".join(parts)) if not parts.is_empty() else Loc.t("dk_after_none")
		_gauge.now = t
		_gauge.queue_redraw()
		_board.preview = DK.flood_map(s, eff)
	var res := (Loc.t("dk_res") % [int(s["labour"]), int(s["stock"])]).split(" · ")
	_labour.text = res[0]
	_stock.text = res[1]
	_kept.text = "%d/%d" % [DK.score(s), DK.max_score(s)]
	_kept.tooltip_text = Loc.t("dk_score_now") % [DK.score(s), DK.max_score(s)]
	_board.st = s
	_board.queue_redraw()
	_undo_btn.disabled = undo_stack.is_empty()


## Place the chosen job on cell i. Returns "" on success, else the refusal code (also shown).
func act(i: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var why := DK.can_do(s, tool, i)
	if why != "":
		_say(Loc.t("dk_err_" + why), UI.RED_DEEP)
		Sfx.play("bad")
		return why
	undo_stack.append(s.duplicate(true))
	DK.do_action(s, tool, i)
	_board.wet = []
	Sfx.play("good")
	if tool == "dike":
		_say(Loc.t("dk_ok_dike") % DK.height(s, i), UI.GREEN_DEEP)
	else:
		_say(Loc.t("dk_ok_" + tool), UI.GREEN_DEEP)
	_refresh()
	return ""


## Tap by grid coordinates (used by tests and plans).
func tap(x: int, y: int) -> String:
	return act(DK.idx(s, x, y))


func undo() -> bool:
	if undo_stack.is_empty() or _result_shown:
		if _in_play:
			_say(Loc.t("dk_nothing_undo"))
		return false
	s = undo_stack.pop_back()
	_board.wet = []
	_say(Loc.t("dk_undone"))
	_refresh()
	return true


## The flood of this turn arrives. After the last turn the result card is shown.
func end_turn_ui() -> Dictionary:
	if s.is_empty() or bool(s["finished"]) or _result_shown:
		return {}
	undo_stack.clear()
	var rep := DK.end_turn(s)
	last_report = rep
	var bad := int(rep["lost_villages"]) + int(rep["lost_fields"]) > 0
	Sfx.play("bad" if bad else "good")
	if bool(s["finished"]):
		_finish()
		return rep
	_board.wet = rep["wet"]
	_say(Loc.t("dk_report") % [int(rep["turn"]) + 1, int(rep["level"]), int(rep["lost_villages"]), int(rep["saved_villages"]), int(rep["lost_fields"])], UI.RED_DEEP if bad else UI.GREEN_DEEP)
	_refresh()
	return rep


func _finish() -> void:
	var sc := DK.score(s)
	var st := DK.stars(s)
	var id := _lid(li)
	var stars_d: Dictionary = _map("dk_stars").duplicate()
	var best_d: Dictionary = _map("dk_best").duplicate()
	if int(stars_d.get(id, -1)) < st:
		stars_d[id] = st
	if int(best_d.get(id, -1)) < sc:
		best_d[id] = sc
	Save.set_v("dk_stars", stars_d)
	Save.set_v("dk_best", best_d)
	Save.set_v("dk_runs", int(Save.get_v("dk_runs", 0)) + 1)
	Save.save()
	_show_result(sc, st, last_report)


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#2f5a2e]" + Loc.t("dk_label_true") + "[/color]"
		"legend": return "[color=#2b3a67]" + Loc.t("dk_label_legend") + "[/color]"
		"disputed": return "[color=#705314]" + Loc.t("dk_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("dk_label_game") + "[/color]"


func _show_result(sc: int, st: int, _rep: Dictionary) -> void:
	_result_shown = true
	_clear()
	var star_t: Array = DK.levels()[li]["stars"]
	Sfx.play("win" if st >= 1 else "lose")
	var spec := {"won": st >= 1, "head": Loc.t("dk_result_win" if st >= 1 else "dk_result_lose"), "score": sc,
		"score_fmt": "%d/" + str(DK.max_score(s)), "stars": st,
		"stats": [Loc.t("dk_result_score") % [sc, DK.max_score(s), int(star_t[0]), int(star_t[1]), int(star_t[2])]]}
	var facts := DK.facts()
	if li < facts.size():
		var f: Dictionary = facts[li]
		spec["learn_title"] = Loc.t("dk_fact_title")
		spec["learn"] = ["[b]%s[/b]" % _label_text(str(f["label"])), {"vi": f["vi"], "en": f["en"]}]
		spec["note"] = Loc.t("dk_sources") % "; ".join(PackedStringArray(f["sources"]))
	var buttons: Array = [[Loc.t("dk_levels"), _show_home, "quiet"], [Loc.t("dk_retry"), func(): open_level(li), ""]]
	if st >= 1 and li + 1 < DK.level_count():
		buttons.append([Loc.t("dk_next"), func(): open_level(li + 1), "primary"])
	spec["buttons"] = buttons
	Shell.finish(_body, spec)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty():
		return
	var k := (e as InputEventKey).keycode
	var tools := ["dike", "canal", "spill", "evac"]
	var n := -1
	if k >= KEY_1 and k <= KEY_4:
		n = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_4:
		n = k - KEY_KP_1
	if n >= 0:
		select_tool(tools[n])
		get_viewport().set_input_as_handled()
	elif k == KEY_E:
		end_turn_ui()
		get_viewport().set_input_as_handled()
	elif k == KEY_U:
		undo()
		get_viewport().set_input_as_handled()
