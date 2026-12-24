extends Control
## "Dap de giu lang" (hold the dike): turn-based puzzle on a small grid. Logic: src/core/dike_logic.gd.
## Home = level list (12 levels, unlocked one after another). Play = the board (drawn with _draw, tap or
## arrow keys + Enter) and a side panel with the forecast, resources, jobs, undo and "end turn".
## After a level: result with stars and a history card (src/data/dike.json "facts", AI draft).
## Keys: arrows move the cursor, Enter/Space place, 1-4 pick a job, E ends the turn, U undoes.
## Progress (Save): dk_stars {level id: best stars}, dk_best {level id: best score}, dk_runs (int).
## Args: back (scene to return to, default "explore"), level (int, open that level directly).

const DK := preload("res://src/core/dike_logic.gd")

const C_RIVER := Color("3f78b5")
const C_LAND := Color("c9a66b")
const C_FIELD := Color("8fb25a")
const C_VILLAGE := Color("e0c48a")
const C_WET := Color(0.2, 0.5, 0.95, 0.5)
const C_PREVIEW := Color(0.45, 0.7, 1.0, 0.32)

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
		var cs := minf(size.x / w, size.y / h)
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
		var font := ThemeDB.fallback_font
		var fsz := int(clampf(cs * 0.34, 11.0, 28.0))
		var n := (st["kind"] as PackedInt32Array).size()
		for i in n:
			var x := i % w
			var y := i / w
			var r := Rect2(org + Vector2(x, y) * cs, Vector2(cs, cs))
			var k := int(st["kind"][i])
			var lost := int(st["lost"][i])
			var col := C_LAND
			if k == DK.RIVER:
				col = C_RIVER
			elif k == DK.FIELD:
				col = C_FIELD
			elif k == DK.VILLAGE:
				col = C_VILLAGE
			draw_rect(r, col)
			if k == DK.RIVER:
				for j in 3:
					var yy := r.position.y + cs * (0.25 + 0.25 * j)
					draw_line(Vector2(r.position.x + cs * 0.15, yy), Vector2(r.end.x - cs * 0.15, yy), Color(1, 1, 1, 0.45), 2.0)
			elif k == DK.FIELD:
				for j in 3:
					var xx := r.position.x + cs * (0.25 + 0.25 * j)
					draw_line(Vector2(xx, r.position.y + cs * 0.12), Vector2(xx, r.end.y - cs * 0.12), Color(0.2, 0.4, 0.15, 0.7), 2.0)
			elif k == DK.VILLAGE:
				var body := Rect2(r.position + Vector2(cs * 0.22, cs * 0.45), Vector2(cs * 0.56, cs * 0.35))
				draw_rect(body, Color("7a4b2a"))
				draw_colored_polygon(PackedVector2Array([
					r.position + Vector2(cs * 0.14, cs * 0.47), r.position + Vector2(cs * 0.5, cs * 0.14), r.position + Vector2(cs * 0.86, cs * 0.47)]), Color("b8321f"))
			# dike block: a darker bar whose thickness grows with its height
			var dk := int(st["dike"][i])
			if dk > 0 and k == DK.LAND:
				draw_rect(Rect2(r.position + Vector2(cs * 0.08, cs * (0.86 - 0.17 * dk)), Vector2(cs * 0.84, cs * 0.17 * dk)), Color("6b4a2b"))
			if int(st["sink"][i]) == 1 and k != DK.RIVER:
				draw_rect(r.grow(-cs * 0.08), Color(0.25, 0.55, 0.85, 0.9))
				for j in 2:
					var yy := r.position.y + cs * (0.38 + 0.24 * j)
					draw_line(Vector2(r.position.x + cs * 0.2, yy), Vector2(r.end.x - cs * 0.2, yy), Color.WHITE, 2.0)
			if int(st["evac"][i]) == 1:
				draw_rect(Rect2(r.position + Vector2(cs * 0.62, cs * 0.04), Vector2(cs * 0.3, cs * 0.2)), Color("2b3a67"))
			# water overlays
			if preview.size() == n and preview[i] == 1 and k != DK.RIVER:
				draw_rect(r, C_PREVIEW)
			if wet.has(i):
				draw_rect(r, C_WET)
			# height number
			if k != DK.RIVER:
				var hv := DK.height(st, i)
				draw_string(font, r.position + Vector2(cs * 0.06, cs * 0.3), str(hv), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.15, 0.08, 0.04))
			# losses
			if lost == 1:
				draw_line(r.position + Vector2(cs * 0.12, cs * 0.12), r.end - Vector2(cs * 0.12, cs * 0.12), Color("b8321f"), 4.0)
				draw_line(Vector2(r.end.x - cs * 0.12, r.position.y + cs * 0.12), Vector2(r.position.x + cs * 0.12, r.end.y - cs * 0.12), Color("b8321f"), 4.0)
			draw_rect(r, Color(0.2, 0.12, 0.05, 0.35), false, 1.0)
		var cr := Rect2(org + Vector2(cursor % w, cursor / w) * cs, Vector2(cs, cs))
		draw_rect(cr.grow(-1.5), Color("d9a12b") if has_focus() else Color(0.85, 0.65, 0.17, 0.6), false, 4.0 if has_focus() else 2.0)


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
var _res: Label
var _fore: Label
var _after: Label
var _score_l: Label
var _tool_btns: Dictionary = {}
var _end_btn: Button
var _undo_btn: Button
var _in_play := false
var _result_shown := false


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("dk_title"), str(args.get("back", "explore")))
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
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("dk_intro"), 22, UI.INK))
	var n := DK.level_count()
	if n == 0:
		vb.add_child(UI.label(Loc.t("dk_empty"), 24, UI.RED))
		return
	var cleared := 0
	var total := 0
	for i in n:
		var st := stars_of(i)
		total += st
		if st >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("dk_progress") % [cleared, n, total], 20, UI.INDIGO))
	if cleared == n:
		vb.add_child(UI.label(Loc.t("dk_all_done"), 22, UI.GREEN))
	var first: Button = null
	for i in n:
		var lv: Dictionary = DK.levels()[i]
		var txt: String
		if unlocked(i):
			var st := stars_of(i)
			var tail := Loc.t("dk_level_stars") % st if _map("dk_stars").has(_lid(i)) else Loc.t("dk_level_new")
			txt = "%s  (%s)" % [Loc.t("dk_level_btn") % [i + 1, Loc.pick(lv["name"])], tail]
		else:
			txt = Loc.t("dk_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_level(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if first == null and not b.disabled:
			first = b
		if unlocked(i) and (i == n - 1 or not unlocked(i + 1)):
			first = b   # focus the newest open level
	vb.add_child(UI.label(Loc.t("dk_note"), 18, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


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
	var lv: Dictionary = DK.levels()[li]
	_info = UI.label("", 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_body.add_child(_info)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	_board = Board.new()
	_board.cell_chosen.connect(func(c: int): act(c))
	row.add_child(_board)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(340, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	sc.add_child(side)
	_fore = UI.label("", 22, UI.INDIGO)
	side.add_child(_fore)
	_after = UI.label("", 18, Color(UI.INK, 0.8))
	side.add_child(_after)
	_res = UI.label("", 21, UI.GOLD_TEXT)
	side.add_child(_res)
	_score_l = UI.label("", 18, UI.GREEN)
	side.add_child(_score_l)
	for t in DK.TYPES:
		if not _tool_available(t):
			continue
		var tt: String = t
		var b := UI.button(Loc.t("dk_tool_" + tt), func(): select_tool(tt), Vector2(0, 58))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		side.add_child(b)
		_tool_btns[tt] = b
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	side.add_child(hb)
	_undo_btn = UI.button(Loc.t("dk_undo"), func(): undo(), Vector2(0, 58))
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_undo_btn)
	_end_btn = UI.primary(UI.button(Loc.t("dk_end"), func(): end_turn_ui(), Vector2(0, 58)))
	_end_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(_end_btn)
	_status = UI.label(Loc.t("dk_status_start"), 19, UI.INK)
	side.add_child(_status)
	side.add_child(UI.label(Loc.t("dk_legend"), 16, Color(UI.INK, 0.7)))
	side.add_child(UI.label(Loc.t("dk_keys"), 16, Color(UI.INK, 0.7)))
	select_tool("dike")
	_refresh()
	_board.grab_focus()


func select_tool(t: String) -> void:
	if not _tool_available(t):
		return
	tool = t
	for k in _tool_btns:
		(_tool_btns[k] as Button).modulate = Color(1.0, 0.85, 0.35) if k == tool else Color.WHITE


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
			parts.append(str(v))
		_after.text = (Loc.t("dk_after") % ", ".join(parts)) if not parts.is_empty() else Loc.t("dk_after_none")
		_board.preview = DK.flood_map(s, eff)
	_res.text = Loc.t("dk_res") % [int(s["labour"]), int(s["stock"])]
	_score_l.text = Loc.t("dk_score_now") % [DK.score(s), DK.max_score(s)]
	_board.st = s
	_board.queue_redraw()
	_undo_btn.disabled = undo_stack.is_empty()


## Place the chosen job on cell i. Returns "" on success, else the refusal code (also shown).
func act(i: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var why := DK.can_do(s, tool, i)
	if why != "":
		_status.text = Loc.t("dk_err_" + why)
		Sfx.play("bad")
		return why
	undo_stack.append(s.duplicate(true))
	DK.do_action(s, tool, i)
	_board.wet = []
	Sfx.play("good")
	if tool == "dike":
		_status.text = Loc.t("dk_ok_dike") % DK.height(s, i)
	else:
		_status.text = Loc.t("dk_ok_" + tool)
	_refresh()
	return ""


## Tap by grid coordinates (used by tests and plans).
func tap(x: int, y: int) -> String:
	return act(DK.idx(s, x, y))


func undo() -> bool:
	if undo_stack.is_empty() or _result_shown:
		if _status:
			_status.text = Loc.t("dk_nothing_undo")
		return false
	s = undo_stack.pop_back()
	_board.wet = []
	_status.text = Loc.t("dk_undone")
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
	_status.text = Loc.t("dk_report") % [int(rep["turn"]) + 1, int(rep["level"]), int(rep["lost_villages"]), int(rep["saved_villages"]), int(rep["lost_fields"])]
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
		"true": return "[color=#3f6b3a]" + Loc.t("dk_label_true") + "[/color]"
		"legend": return "[color=#2b3a67]" + Loc.t("dk_label_legend") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("dk_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("dk_label_game") + "[/color]"


func _show_result(sc: int, st: int, rep: Dictionary) -> void:
	_result_shown = true
	_in_play = false
	_clear()
	var lv: Dictionary = DK.levels()[li]
	var star_t: Array = lv["stars"]
	var sv := ScrollContainer.new()
	sv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sv)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sv.add_child(vb)
	Sfx.play("win" if st >= 1 else "lose")
	vb.add_child(UI.label(Loc.t("dk_result_win") if st >= 1 else Loc.t("dk_result_lose"), 32, UI.GREEN if st >= 1 else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("dk_result_stars") % st, 28, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("dk_result_score") % [sc, DK.max_score(s), int(star_t[0]), int(star_t[1]), int(star_t[2])], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var facts := DK.facts()
	if li < facts.size():
		var f: Dictionary = facts[li]
		var fb := VBoxContainer.new()
		fb.add_theme_constant_override("separation", 6)
		fb.add_child(UI.label(Loc.t("dk_fact_title"), 22, UI.INDIGO))
		fb.add_child(UI.rich(_label_text(str(f["label"])), 20))
		fb.add_child(UI.label(Loc.pick(f), 20, UI.INK))
		if Loc.bilingual:
			fb.add_child(UI.label(Loc.pick(f, Loc.other()), 17, Color(UI.INK, 0.65)))
		fb.add_child(UI.label(Loc.t("dk_sources") % "; ".join(PackedStringArray(f["sources"])), 15, Color(UI.INK, 0.7)))
		var pn := UI.panel(fb)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(pn)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var focus_btn: Button = null
	if st >= 1 and li + 1 < DK.level_count():
		var nb := UI.primary(UI.button(Loc.t("dk_next"), func(): open_level(li + 1), Vector2(220, 60)))
		hb.add_child(nb)
		focus_btn = nb
	var rb := UI.button(Loc.t("dk_retry"), func(): open_level(li), Vector2(220, 60))
	hb.add_child(rb)
	hb.add_child(UI.button(Loc.t("dk_levels"), func(): _show_home(), Vector2(220, 60)))
	(focus_btn if focus_btn else rb).grab_focus()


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
