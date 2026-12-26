extends Control
## "Khai quat" (excavation): a deduction puzzle about how archaeologists work. Logic: src/core/excavation_logic.gd.
## Home = level list (8 sites, unlocked one after another), field notebook, assist switch. Play = the grid (drawn
## with _draw; tap, or arrows + Enter) and a side panel with big tool buttons. After a level: the story card.
## Keys: arrows move, Enter/Space use the tool, 1-4 pick a tool (trowel, brush, sieve, mark), F finishes, H help.
## Gamepad: D-pad moves, A uses the tool, LB/RB change the tool (the tool buttons are also focusable).
## Progress (Save): kq_stars {level id: best stars}, kq_best {level id: best score}, kq_runs (int),
##   kq_notebook {find id: true} (the field notebook), kq_assist (bool), kq_seen_help (bool).
## Args: back (scene to return to, default "explore"), level (int, open that level directly).

const KQ := preload("res://src/core/excavation_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")

const C_FLAG := Color("b8321f")
const C_FOUND := Color("d9a12b")

## The drawn, tappable grid. Emits cell_chosen(index) on tap / Enter and tool_cycle(+1/-1) on LB/RB.
class Board extends Control:
	signal cell_chosen(i: int)
	signal tool_cycle(dir: int)
	var st: Dictionary = {}
	var cursor := 0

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
		elif e is InputEventJoypadButton and e.pressed:
			if e.button_index == JOY_BUTTON_LEFT_SHOULDER:
				tool_cycle.emit(-1)
				accept_event()
			elif e.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				tool_cycle.emit(1)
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

	func _soil(layer: int, nl: int, opened: bool) -> Color:
		var t := 0.0 if nl <= 1 else float(layer - 1) / float(nl - 1)
		var c := Color("d8b980").lerp(Color("8a5a34"), t)
		return c.lerp(Color("f1e4c3"), 0.55) if opened else c

	func _draw() -> void:
		if st.is_empty():
			return
		var g := geom()
		var cs: float = g["cs"]
		var org: Vector2 = g["org"]
		var w: int = g["w"]
		var font := ThemeDB.fallback_font
		var fsz := int(clampf(cs * 0.5, 12.0, 34.0))
		var small := int(clampf(cs * 0.28, 9.0, 18.0))
		var n := (st["state"] as PackedInt32Array).size()
		var nl := int(st["lv"].get("layers", 1))
		var KQs := preload("res://src/core/excavation_logic.gd")
		for i in n:
			var x := i % w
			var y := i / w
			var r := Rect2(org + Vector2(x, y) * cs, Vector2(cs, cs))
			var layer := KQs.layer_of(st, i)
			var sv := int(st["state"][i])
			draw_rect(r, _soil(layer, nl, sv != KQs.COVERED))
			if sv == KQs.COVERED:
				var hsh := (i * 7919) % 97
				draw_circle(r.position + Vector2(cs * (0.2 + 0.006 * (hsh % 40)), cs * 0.3), maxf(1.5, cs * 0.04), Color(0.3, 0.18, 0.08, 0.35))
				draw_circle(r.position + Vector2(cs * 0.7, cs * (0.55 + 0.004 * (hsh % 40))), maxf(1.5, cs * 0.05), Color(0.3, 0.18, 0.08, 0.3))
				if int(st["mark"][i]) == 1:
					var p0 := r.position + Vector2(cs * 0.3, cs * 0.85)
					draw_line(p0, p0 - Vector2(0, cs * 0.7), Color("3b2416"), 3.0)
					draw_colored_polygon(PackedVector2Array([p0 - Vector2(0, cs * 0.7), p0 - Vector2(0, cs * 0.35) + Vector2(cs * 0.4, 0), p0 - Vector2(0, cs * 0.35)]), C_FLAG)
				var sk := int(st["sieve"][i])
				if sk == 1:
					draw_arc(r.get_center(), cs * 0.22, 0, TAU, 20, Color("3f6b3a"), 3.0)
				elif sk == 2:
					draw_arc(r.get_center(), cs * 0.26, 0, TAU, 20, C_FOUND, 4.0)
					draw_string(font, r.get_center() + Vector2(-fsz * 0.25, fsz * 0.35), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("3b2416"))
			elif sv == KQs.OPEN:
				var cl := KQs.clue(st, i)
				if cl > 0:
					var fr := KQs.fclue(st, i)
					var col := Color("2b3a67") if fr == 0 else Color("c0541a")
					draw_string(font, r.position + Vector2(cs * 0.5 - fsz * 0.28, cs * 0.5 + fsz * 0.35), str(cl), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
					if fr > 0:
						draw_string(font, r.position + Vector2(cs * 0.72, cs * 0.3), "!" if fr == 1 else str(fr) + "!", HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color("c0541a"))
			elif sv == KQs.FOUND:
				draw_circle(r.get_center(), cs * 0.32, C_FOUND)
				draw_circle(r.get_center(), cs * 0.32, Color("7a4b0a"), false, 2.0)
				draw_rect(Rect2(r.get_center() + Vector2(-cs * 0.12, -cs * 0.12), Vector2(cs * 0.24, cs * 0.24)), Color("fff1c4"))
			elif sv == KQs.BROKEN:
				draw_line(r.position + Vector2(cs * 0.15, cs * 0.15), r.end - Vector2(cs * 0.15, cs * 0.15), C_FLAG, 4.0)
				draw_line(Vector2(r.end.x - cs * 0.15, r.position.y + cs * 0.15), Vector2(r.position.x + cs * 0.15, r.end.y - cs * 0.15), C_FLAG, 4.0)
			draw_rect(r, Color(0.2, 0.12, 0.05, 0.35), false, 1.0)
			# layer number at the first square of each band
			if x == 0 and (y == 0 or KQs.layer_of(st, i - w) != layer):
				draw_string(font, r.position + Vector2(3, small + 1), "L%d" % layer, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(0.15, 0.08, 0.04, 0.85))
		var cr := Rect2(org + Vector2(cursor % w, cursor / w) * cs, Vector2(cs, cs))
		draw_rect(cr.grow(-1.5), Color("2b3a67") if has_focus() else Color(0.17, 0.23, 0.4, 0.6), false, 4.0 if has_focus() else 2.0)


var args: Dictionary = {}
var s: Dictionary = {}          # game state (KQ.new_game)
var li := -1                    # current level index
var tool := "trowel"
var _body: VBoxContainer
var _board: Board
var _status: Label
var _info: Label
var _left: Label
var _score_l: Label
var _time_l: Label      # in the header: time left, finds left, points
var _finds_l: Label
var _points_l: Label
var _tool_btns: Dictionary = {}
var _in_play := false
var _result_shown := false
var _new_notes := 0


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("kq_title"), str(args.get("back", "explore")), {"help": _rules(), "keys": Loc.t("kq_keys")})
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


## The five rules without their own numbers: the shell counts them.
func _rules() -> Array:
	var out: Array = []
	for k: String in ["kq_help_1", "kq_help_2", "kq_help_3", "kq_help_4", "kq_help_5"]:
		var t := Loc.t(k)
		out.append(t.substr(t.find(" ") + 1))
	return out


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
	return str(KQ.level(i)["id"])


func stars_of(i: int) -> int:
	return int(_map("kq_stars").get(_lid(i), 0))


func unlocked(i: int) -> bool:
	return i == 0 or stars_of(i - 1) >= 1


func assist_on() -> bool:
	return bool(Save.get_v("kq_assist", false))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var n := KQ.level_count()
	var cleared := 0
	var total := 0
	var grid := GridContainer.new()
	grid.columns = 2
	grid.custom_minimum_size.x = 600
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	var first: Button = null
	for i in n:
		var st := stars_of(i)
		total += st
		if st >= 1:
			cleared += 1
		var b := _level_button(i)
		grid.add_child(b)
		if unlocked(i):
			first = b
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(grid)
	var aside := VBoxContainer.new()
	aside.add_theme_constant_override("separation", UI.S3)
	if cleared == n:
		aside.add_child(UI.label(Loc.t("kq_all_done"), UI.T_BODY, UI.GREEN))
	var nb := UI.button(Loc.t("kq_notebook"), func(): _show_notebook(), Vector2(0, 60))
	aside.add_child(nb)
	var ck := CheckButton.new()
	ck.text = Loc.t("kq_assist")
	ck.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ck.button_pressed = assist_on()
	ck.custom_minimum_size = Vector2(0, 56)
	ck.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	ck.toggled.connect(func(v: bool): Save.set_v("kq_assist", v); Save.save())
	aside.add_child(ck)
	Shell.intro(_body, {"lead": Loc.t("kq_progress") % [cleared, n, total], "steps": Shell.steps([Loc.t("kq_intro")]),
		"extra": room, "aside": aside, "wide": true, "note": Loc.t("kq_note"),
		"seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")})
	if first:
		first.grab_focus()


## One site: its number, its name and the stars won there.
func _level_button(i: int) -> Button:
	var open := unlocked(i)
	var b := UI.button("", func(): open_level(i), Vector2(260, 84))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not open
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", UI.S1)
	if open:
		var played := _map("kq_stars").has(_lid(i))
		var name := UI.label(Loc.t("kq_level_btn") % [i + 1, Loc.pick(KQ.level(i)["name"])], UI.T_CAPTION, UI.INK)
		name.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		words.add_child(name)
		if played:
			var won := UI.stars(stars_of(i), 22.0)
			won.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			words.add_child(won)
		else:
			words.add_child(UI.label(Loc.t("kq_level_new"), UI.T_CAPTION, UI.INK))
			UI.tone(b, "gold")
	else:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", UI.S3)
		var lock := TextureRect.new()
		lock.texture = UI.icon_tex("lock", 28, UI.INK_SOFT)
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(lock)
		var name := UI.label(Shell.lock_line(Loc.t("kq_level_locked") % (i + 1), unlocked(i - 1)), UI.T_CAPTION, UI.INK_SOFT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(name)
		words.add_child(line)
	var box := MarginContainer.new()
	UI.full(box)
	for side: Array in [["left", 16], ["right", 14], ["top", 8], ["bottom", 12]]:
		box.add_theme_constant_override("margin_" + str(side[0]), side[1])
	box.add_child(words)
	b.add_child(box)
	for c: Control in [box, words] + words.get_children():  # the button under the words takes the press
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(84.0, box.get_combined_minimum_size().y))
	return b


func _show_help(back: Callable) -> void:
	_clear()
	Shell.intro(_body, {"lead": Loc.t("kq_help_title"), "steps": _rules(), "keys": Loc.t("kq_keys"),
		"start_text": Loc.t("kq_help_ok"), "start": func():
			Save.set_v("kq_seen_help", true)
			Save.save()
			back.call()})


func _show_notebook() -> void:
	_clear()
	var nbk := _map("kq_notebook")
	var got := 0
	var all := 0
	var pages := VBoxContainer.new()
	pages.add_theme_constant_override("separation", UI.S3)
	for i in KQ.level_count():
		var lv: Dictionary = KQ.level(i)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", UI.S1)
		box.add_child(UI.heading(Loc.pick(lv["name"]), UI.T_H3, UI.INDIGO))
		for f in lv["finds"]:
			all += 1
			if nbk.has(str(f["id"])):
				got += 1
				box.add_child(UI.label("- %s (%s)" % [Loc.pick(f["name"]), Loc.pick(f["date"])], UI.T_CAPTION, UI.INK))
			else:
				box.add_child(UI.label("- ???", UI.T_CAPTION, UI.INK_SOFT))
		pages.add_child(UI.card(box))
	Shell.intro(_body, {"lead": Loc.t("kq_notebook"), "steps": [Loc.t("kq_notebook_intro")], "body": pages,
		"best": Loc.t("kq_notebook_count") % [got, all], "start_text": Loc.t("kq_levels"), "start": _show_home})


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) level i.
func open_level(i: int) -> void:
	if i < 0 or i >= KQ.level_count():
		_show_home()
		return
	li = i
	s = KQ.new_game(i, assist_on())
	tool = "trowel"
	_result_shown = false
	_new_notes = 0
	if not bool(Save.get_v("kq_seen_help", false)):
		_show_help(func(): _build_play())
	else:
		_build_play()


func _build_play() -> void:
	_clear()
	_in_play = true
	_time_l = Shell.stat(_body, "time", "clock", 40)
	_finds_l = Shell.stat(_body, "finds", "search", 40)
	_points_l = Shell.stat(_body, "score", "coin", 40)
	_info = UI.label("", 22, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_body.add_child(_info)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	_board = Board.new()
	_board.cell_chosen.connect(func(c: int): act(c))
	_board.tool_cycle.connect(func(d: int): cycle_tool(d))
	row.add_child(_board)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(340, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(UI.panel(sc))
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	sc.add_child(side)
	_left = UI.label("", 20, UI.INDIGO)
	side.add_child(_left)
	_score_l = UI.label("", 18, UI.GREEN)
	side.add_child(_score_l)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(grid)
	for t in KQ.TYPES:
		var tt: String = t
		var b := UI.button(Loc.t("kq_tool_" + tt), func(): select_tool(tt), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(b)
		_tool_btns[tt] = b
	var fin := UI.primary(UI.button(Loc.t("kq_finish"), func(): finish_ui(), Vector2(0, 58)))
	fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(fin)
	_status = UI.label(str(KQ.level(li)["hint"][Loc.lang]), 19, UI.INK)
	side.add_child(_status)
	side.add_child(UI.label(Loc.t("kq_legend"), 16, UI.INK_SOFT))
	side.add_child(UI.label(Loc.t("kq_keys"), 16, UI.INK_SOFT))
	select_tool("trowel")
	_refresh()
	_board.grab_focus()


func select_tool(t: String) -> void:
	if not KQ.COST.has(t):
		return
	tool = t
	for k in _tool_btns:
		UI.selected(_tool_btns[k], k == tool)


func cycle_tool(d: int) -> void:
	var k := KQ.TYPES.find(tool)
	select_tool(KQ.TYPES[posmod(k + d, KQ.TYPES.size())])


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var lv: Dictionary = KQ.level(li)
	_info.text = "%s · %s" % [Loc.pick(lv["name"]), Loc.pick(lv["period"])]
	_left.text = Loc.t("kq_left") % [int(s["time"]), KQ.remaining_finds(s), int(s["sieve_left"])]
	_score_l.text = Loc.t("kq_score_now") % [KQ.score(s), int((lv["stars"] as Array)[0]), int((lv["stars"] as Array)[1]), int((lv["stars"] as Array)[2])]
	_time_l.text = str(int(s["time"]))
	_finds_l.text = str(KQ.remaining_finds(s))
	var pts := str(KQ.score(s))
	var rose := pts.to_int() > _points_l.text.to_int()
	_points_l.text = pts
	if rose:
		Shell.bump(_points_l)
	_board.st = s
	_board.queue_redraw()


## Use the chosen tool on square i. Returns "" on success, else the refusal code (also shown).
func act(i: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var why := KQ.can_do(s, tool, i)
	if why != "":
		_status.text = Loc.t("kq_err_" + why)
		Sfx.play("bad")
		return why
	var r := KQ.do_action(s, tool, i)
	var res := str(r["res"])
	match res:
		"found":
			Sfx.play("good")
			var fd := KQ.find_def(s, i)
			_record(str(fd["id"]))
			_status.text = Loc.t("kq_ok_found") % Loc.pick(fd["name"])
		"broken":
			Sfx.play("crack")
			_status.text = Loc.t("kq_ok_broken") % Loc.pick(KQ.find_def(s, i)["name"])
		"empty":
			Sfx.play("click")
			_status.text = Loc.t("kq_ok_empty") % [KQ.clue(s, i), KQ.fclue(s, i)]
		"sieve_find":
			Sfx.play("good")
			_status.text = Loc.t("kq_ok_sieve_find")
		"sieve_clear":
			Sfx.play("click")
			_status.text = Loc.t("kq_ok_sieve_clear")
		_:
			Sfx.play("click")
			_status.text = Loc.t("kq_ok_" + res)
	_refresh()
	if bool(s["finished"]):
		_finish()
	return ""


## Tap by grid coordinates (used by tests).
func tap(x: int, y: int) -> String:
	return act(KQ.idx(s, x, y))


func _record(fid: String) -> void:
	var nb := _map("kq_notebook").duplicate()
	if not nb.has(fid):
		nb[fid] = true
		_new_notes += 1
		Save.set_v("kq_notebook", nb)


func finish_ui() -> void:
	if s.is_empty() or _result_shown:
		return
	KQ.finish(s)
	_finish()


func _finish() -> void:
	if _result_shown:
		return
	var sc := KQ.score(s)
	var st := KQ.stars(s)
	var id := _lid(li)
	var stars_d: Dictionary = _map("kq_stars").duplicate()
	var best_d: Dictionary = _map("kq_best").duplicate()
	var improved := best_d.has(id) and int(best_d[id]) < sc
	if int(stars_d.get(id, -1)) < st:
		stars_d[id] = st
	if int(best_d.get(id, -1)) < sc:
		best_d[id] = sc
	Save.set_v("kq_stars", stars_d)
	Save.set_v("kq_best", best_d)
	Save.set_v("kq_runs", int(Save.get_v("kq_runs", 0)) + 1)
	Save.save()
	_show_result(sc, st, improved)


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("kq_label_true") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("kq_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("kq_label_illus") + "[/color]"


func _show_result(sc: int, st: int, improved := false) -> void:
	_result_shown = true
	_in_play = false
	_clear()
	var lv: Dictionary = KQ.level(li)
	var star_t: Array = lv["stars"]
	Sfx.play("win" if st >= 1 else "lose")
	# the story card: oldest (deepest) first
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", UI.S2)
	card.add_child(UI.heading(Loc.t("kq_card_title") % Loc.pick(lv["name"]), UI.T_H3, UI.INDIGO))
	card.add_child(UI.rich(_label_text(str(lv["label"])), 19))
	card.add_child(UI.label(Loc.pick(lv["story"]), 20, UI.INK))
	card.add_child(UI.label(Loc.t("kq_card_order"), UI.T_CAPTION, UI.INK_SOFT))
	for e in KQ.story(s):
		var d: Dictionary = e["def"]
		var line: String
		match str(e["status"]):
			"found":
				line = "L%d  %s (%s): %s" % [int(e["layer"]), Loc.pick(d["name"]), Loc.pick(d["date"]), Loc.pick(d["story"])]
			"broken":
				line = "L%d  %s" % [int(e["layer"]), Loc.t("kq_gap_broken") % Loc.pick(d["name"])]
			_:
				line = "L%d  %s" % [int(e["layer"]), Loc.t("kq_gap_missing")]
		card.add_child(UI.label(line, UI.T_CAPTION, UI.INK if str(e["status"]) == "found" else UI.RED))
	var buttons: Array = [[Loc.t("kq_levels"), _show_home, "quiet"], [Loc.t("kq_retry"), func(): open_level(li), ""]]
	if st >= 1 and li + 1 < KQ.level_count():
		buttons.append([Loc.t("kq_next"), func(): open_level(li + 1), "primary"])
	Shell.finish(_body, {"won": st >= 1, "head": Loc.t("kq_result_win") if st >= 1 else Loc.t("kq_result_lose"),
		"score": sc, "stars": st, "new_best": improved,
		"stats": [Loc.t("kq_result_counts") % [int(s["rec"]), int(s["broken"]), KQ.remaining_finds(s), _new_notes],
			Loc.t("kq_result_score") % [sc, int(star_t[0]), int(star_t[1]), int(star_t[2])]],
		"learn_title": Loc.t("kq_lesson_title"), "learn": [Loc.pick(lv["concept"])], "body": UI.card(card),
		"note": Loc.t("kq_sources") % "; ".join(PackedStringArray(lv["sources"])) + "\n" + Loc.t("kq_note"),
		"buttons": buttons})


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty():
		return
	var k := (e as InputEventKey).keycode
	var n := -1
	if k >= KEY_1 and k <= KEY_4:
		n = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_4:
		n = k - KEY_KP_1
	if n >= 0:
		select_tool(KQ.TYPES[n])
		get_viewport().set_input_as_handled()
	elif k == KEY_F:
		finish_ui()
		get_viewport().set_input_as_handled()
	elif k == KEY_H:
		_show_help(func(): _build_play())
		get_viewport().set_input_as_handled()
