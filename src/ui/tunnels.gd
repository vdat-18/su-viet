extends Control
## "Dia dao" (the tunnels): turn-based fog-of-war maze, 12 levels in 3 sectors (Cu Chi, Cu Chi deeper, Vinh Moc).
## Logic: src/core/tunnels_logic.gd; data: src/data/tunnels.json (AI draft, needs teacher review).
## Home = level list (unlocked one after another) + easy mode + unlocked learning cards. Play = the board (drawn
## with _draw; tap a cell next to you, arrows / WASD, d-pad buttons) and a side panel. After a win: stars (turns
## against par) and the level's "Did you know?" card with a true / legend / debated label.
## Keys: arrows or WASD move, Space waits, Z undoes, R restarts.
## Progress (Save): tun_stars {level id: best stars}, tun_best {level id: fewest turns}, tun_runs (int),
## tun_assist (bool, easy mode), tun_help (bool, help already shown).
## Args: back (scene to return to, default "explore"), level (int, open that level directly).

const TN := preload("res://src/core/tunnels_logic.gd")

const C_ROCK := Color("3b2a20")
const C_FLOOR := Color("c29a62")
const C_STALE := Color("8a6a55")
const C_GOAL := Color("e6b93a")
const C_WATER := Color("3f78b5")
const C_UNSEEN := Color("0d0a09")


## The drawn, tappable map with fog of war. Emits move_chosen(dir) and wait_chosen().
class Board extends Control:
	signal move_chosen(dir: int)
	signal wait_chosen()
	var st: Dictionary = {}
	var seen: PackedByteArray = PackedByteArray()
	var lit: PackedByteArray = PackedByteArray()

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

	## Direction (0..3) from the player towards a point, or -1 when the point is the player's own cell.
	func dir_towards(p: Vector2) -> int:
		if st.is_empty():
			return -1
		var g := geom()
		var cs: float = g["cs"]
		var w: int = g["w"]
		var pp := int(st["pos"])
		var centre: Vector2 = (g["org"] as Vector2) + Vector2((pp % w) + 0.5, (pp / w) + 0.5) * cs
		var d := p - centre
		if absf(d.x) < cs * 0.5 and absf(d.y) < cs * 0.5:
			return -1
		if absf(d.x) >= absf(d.y):
			return 1 if d.x > 0 else 3
		return 2 if d.y > 0 else 0

	func _gui_input(e: InputEvent) -> void:
		if st.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var d := dir_towards(e.position)
			if d >= 0:
				move_chosen.emit(d)
			else:
				wait_chosen.emit()
			accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var d := -1
			if e.is_action("ui_left") or e.keycode == KEY_A:
				d = 3
			elif e.is_action("ui_right") or e.keycode == KEY_D:
				d = 1
			elif e.is_action("ui_up") or e.keycode == KEY_W:
				d = 0
			elif e.is_action("ui_down") or e.keycode == KEY_S:
				d = 2
			elif e.is_action("ui_accept"):
				wait_chosen.emit()
				accept_event()
				return
			if d >= 0:
				move_chosen.emit(d)
				accept_event()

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
		var n := (st["tiles"] as PackedByteArray).size()
		var font := ThemeDB.fallback_font
		var fsz := int(clampf(cs * 0.4, 10.0, 26.0))
		for i in n:
			var r := Rect2(org + Vector2(i % w, i / w) * cs, Vector2(cs, cs))
			if seen.size() != n or seen[i] == 0:
				draw_rect(r, C_UNSEEN)
				continue
			var k := int(st["tiles"][i])
			var stale := int(st["stale"][i]) == 1
			_draw_tile(r, k, stale, cs, font, fsz)
			if lit.size() == n and lit[i] == 0:
				draw_rect(r, Color(0, 0, 0, 0.5))   # remembered, not lit now
		# the player: a small figure with a lantern glow
		var pp := int(st["pos"])
		var pc := org + Vector2((pp % w) + 0.5, (pp / w) + 0.5) * cs
		draw_circle(pc, cs * 0.46, Color(1.0, 0.85, 0.35, 0.22 if int(st["oil"]) > 0 else 0.0))
		draw_circle(pc + Vector2(0, -cs * 0.12), cs * 0.13, Color("f1d3b0"))
		draw_rect(Rect2(pc + Vector2(-cs * 0.14, -cs * 0.02), Vector2(cs * 0.28, cs * 0.26)), Color("2b3a67"))
		draw_circle(pc + Vector2(cs * 0.2, cs * 0.12), cs * 0.07, Color("ffd24a") if int(st["oil"]) > 0 else Color("777777"))
		if has_focus():
			draw_rect(Rect2(org, Vector2(cs * w, cs * int(g["h"]))), Color("d9a12b"), false, 3.0)

	func _draw_tile(r: Rect2, k: int, stale: bool, cs: float, font: Font, fsz: int) -> void:
		var p := r.position
		if k == 0:
			draw_rect(r, C_ROCK)
			draw_line(p + Vector2(cs * 0.15, cs * 0.35), p + Vector2(cs * 0.5, cs * 0.3), Color(0, 0, 0, 0.3), 2.0)
			draw_line(p + Vector2(cs * 0.4, cs * 0.7), p + Vector2(cs * 0.85, cs * 0.62), Color(0, 0, 0, 0.3), 2.0)
			return
		draw_rect(r, C_STALE if stale else C_FLOOR)
		if stale:
			for j in 3:
				draw_circle(p + Vector2(cs * (0.25 + 0.25 * j), cs * (0.3 + 0.2 * j)), cs * 0.04, Color(0.2, 0.12, 0.1, 0.6))
		draw_rect(r, Color(0.2, 0.12, 0.05, 0.25), false, 1.0)
		var c := p + Vector2(cs, cs) * 0.5
		match k:
			3:   # goal room: gold floor with a doorway
				draw_rect(r.grow(-cs * 0.06), C_GOAL)
				draw_rect(Rect2(p + Vector2(cs * 0.3, cs * 0.3), Vector2(cs * 0.4, cs * 0.5)), Color("6b4a2b"))
				draw_string(font, p + Vector2(cs * 0.08, cs * 0.28), "G", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.2, 0.1, 0.02))
			2:   # air shaft: ring with a light centre
				draw_arc(c, cs * 0.3, 0, TAU, 20, Color("e8f4ff"), 3.0)
				draw_circle(c, cs * 0.12, Color("bcd8f0"))
				draw_string(font, p + Vector2(cs * 0.08, cs * 0.28), "V", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("1c3a5a"))
			4:   # closed trapdoor: planks
				draw_rect(r.grow(-cs * 0.08), Color("6b4a2b"))
				for j in 3:
					var yy := p.y + cs * (0.3 + 0.2 * j)
					draw_line(Vector2(p.x + cs * 0.1, yy), Vector2(r.end.x - cs * 0.1, yy), Color("3a2412"), 2.0)
				draw_string(font, p + Vector2(cs * 0.08, cs * 0.28), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("f2e0c0"))
			5:   # lever
				draw_line(c + Vector2(-cs * 0.2, cs * 0.25), c + Vector2(cs * 0.15, -cs * 0.25), Color("333333"), 4.0)
				draw_circle(c + Vector2(cs * 0.15, -cs * 0.25), cs * 0.09, Color("c23b22"))
				draw_string(font, p + Vector2(cs * 0.08, cs * 0.28), "L", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.15, 0.08, 0.04))
			6:   # collapse: rubble
				for j in 5:
					var q := p + Vector2(cs * (0.2 + 0.15 * (j % 3) + 0.1 * (j / 3)), cs * (0.3 + 0.2 * (j % 2) + 0.15 * (j / 3)))
					draw_circle(q, cs * (0.13 + 0.02 * j), Color("5d5750"))
				draw_string(font, p + Vector2(cs * 0.08, cs * 0.28), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("f2e0c0"))
			7:   # flooded
				draw_rect(r.grow(-cs * 0.04), C_WATER)
				for j in 3:
					var yy := p.y + cs * (0.3 + 0.2 * j)
					draw_line(Vector2(p.x + cs * 0.15, yy), Vector2(r.end.x - cs * 0.15, yy), Color(1, 1, 1, 0.6), 2.0)
			8:   # water: a drop
				draw_circle(c + Vector2(0, cs * 0.06), cs * 0.2, Color("2f86d6"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -cs * 0.3), c + Vector2(-cs * 0.17, cs * 0.0), c + Vector2(cs * 0.17, cs * 0.0)]), Color("2f86d6"))
			9:   # food: a bowl
				draw_arc(c + Vector2(0, -cs * 0.04), cs * 0.26, 0, PI, 12, Color("a8481e"), cs * 0.1)
				draw_circle(c + Vector2(0, -cs * 0.08), cs * 0.14, Color("f4efe0"))
			10:  # medicine: white box with a green plus
				draw_rect(Rect2(c - Vector2(cs * 0.22, cs * 0.22), Vector2(cs * 0.44, cs * 0.44)), Color("f7f7f2"))
				draw_rect(Rect2(c - Vector2(cs * 0.04, cs * 0.16), Vector2(cs * 0.08, cs * 0.32)), Color("2e8b57"))
				draw_rect(Rect2(c - Vector2(cs * 0.16, cs * 0.04), Vector2(cs * 0.32, cs * 0.08)), Color("2e8b57"))
			11:  # message: an envelope
				draw_rect(Rect2(c - Vector2(cs * 0.26, cs * 0.17), Vector2(cs * 0.52, cs * 0.34)), Color("f2ead2"))
				draw_line(c - Vector2(cs * 0.26, cs * 0.17), c + Vector2(0, cs * 0.05), Color("8a6a40"), 2.0)
				draw_line(c + Vector2(cs * 0.26, -cs * 0.17), c + Vector2(0, cs * 0.05), Color("8a6a40"), 2.0)
			12:  # bucket
				draw_colored_polygon(PackedVector2Array([c + Vector2(-cs * 0.2, -cs * 0.16), c + Vector2(cs * 0.2, -cs * 0.16), c + Vector2(cs * 0.14, cs * 0.22), c + Vector2(-cs * 0.14, cs * 0.22)]), Color("7d8a94"))
				draw_arc(c + Vector2(0, -cs * 0.16), cs * 0.2, PI, TAU, 10, Color("4a545c"), 2.0)
			13:  # oil jar with a flame
				draw_rect(Rect2(c + Vector2(-cs * 0.15, -cs * 0.02), Vector2(cs * 0.3, cs * 0.24)), Color("8a5a2b"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -cs * 0.28), c + Vector2(-cs * 0.1, -cs * 0.05), c + Vector2(cs * 0.1, -cs * 0.05)]), Color("ff9a1f"))


var args: Dictionary = {}
var s: Dictionary = {}          # game state (TN.new_game)
var li := -1                    # current level index
var undo_stack: Array = []
var _seen: PackedByteArray = PackedByteArray()
var _body: VBoxContainer
var _board: Board
var _status: Label
var _info: Label
var _hud: Label
var _turn_l: Label
var _undo_btn: Button
var _in_play := false
var _result_shown := false


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("tun_title"), str(args.get("back", "explore")))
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
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(TN.levels()[i]["id"])


func stars_of(i: int) -> int:
	return int(_map("tun_stars").get(_lid(i), 0))


func unlocked(i: int) -> bool:
	return i == 0 or stars_of(i - 1) >= 1


func assist_on() -> bool:
	return bool(Save.get_v("tun_assist", false))


func _scroll_vbox() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var vb := _scroll_vbox()
	vb.add_child(UI.label(Loc.t("tun_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("tun_fiction"), 18, UI.INDIGO))
	var n := TN.level_count()
	if n == 0:
		return
	var cleared := 0
	var total := 0
	for i in n:
		var st := stars_of(i)
		total += st
		if st >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("tun_progress") % [cleared, n, total], 20, UI.INDIGO))
	if cleared == n:
		vb.add_child(UI.label(Loc.t("tun_all_done"), 22, UI.GREEN))
	var ab := UI.button(Loc.t("tun_assist_on") if assist_on() else Loc.t("tun_assist_off"), func(): toggle_assist(), Vector2(0, 60))
	ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(ab)
	var first: Button = null
	var last_sector := -1
	for i in n:
		var lv: Dictionary = TN.levels()[i]
		var sec := int(lv.get("sector", 0))
		if sec != last_sector:
			last_sector = sec
			var sd: Variant = TN.sectors()[sec] if sec < TN.sectors().size() else {}
			vb.add_child(UI.label(Loc.t("tun_sector") % [sec + 1, Loc.pick(sd)], 22, UI.RED))
		var txt: String
		if unlocked(i):
			var st := stars_of(i)
			var tail := Loc.t("tun_level_stars") % st if _map("tun_stars").has(_lid(i)) else Loc.t("tun_level_new")
			txt = "%s  (%s)" % [Loc.t("tun_level_btn") % [i + 1, Loc.pick(lv["name"])], tail]
		else:
			txt = Loc.t("tun_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_level(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if first == null and not b.disabled:
			first = b
		if unlocked(i) and (i == n - 1 or not unlocked(i + 1)):
			first = b   # focus the newest open level
	var cb := UI.button(Loc.t("tun_cards_btn") % [cleared, n], func(): _show_cards(), Vector2(0, 60))
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(cb)
	vb.add_child(UI.label(Loc.t("tun_note"), 18, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


func toggle_assist() -> void:
	Save.set_v("tun_assist", not assist_on())
	Save.save()
	_show_home()


func _show_cards() -> void:
	_clear()
	var vb := _scroll_vbox()
	vb.add_child(UI.label(Loc.t("tun_cards_title"), 28, UI.INDIGO))
	var any := false
	for i in TN.level_count():
		if stars_of(i) >= 1:
			any = true
			vb.add_child(_fact_panel(TN.levels()[i]["fact"]))
	if not any:
		vb.add_child(UI.label(Loc.t("tun_cards_none"), 22, UI.INK))
	var back := UI.primary(UI.button(Loc.t("tun_back_home"), func(): _show_home(), Vector2(260, 60)))
	vb.add_child(back)
	back.grab_focus()


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) level i. The first time ever, the 20-second help is shown first.
func open_level(i: int) -> void:
	if i < 0 or i >= TN.level_count():
		_show_home()
		return
	li = i
	if not bool(Save.get_v("tun_help", false)):
		_show_help(true)
		return
	_start()


func _start() -> void:
	s = TN.new_game(li, assist_on())
	undo_stack.clear()
	_result_shown = false
	_seen = PackedByteArray()
	_seen.resize(int(s["w"]) * int(s["h"]))
	_build_play()
	_reveal()
	_status.text = str(TN.levels()[li]["hint"][Loc.lang])
	_refresh()


func _show_help(then_start: bool) -> void:
	_clear()
	var vb := _scroll_vbox()
	vb.add_child(UI.label(Loc.t("tun_help_title"), 28, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("tun_help_body"), 21, UI.INK))
	vb.add_child(UI.label(Loc.t("tun_legend"), 18, Color(UI.INK, 0.75)))
	var ok := UI.primary(UI.button(Loc.t("tun_help_ok"), func(): _help_done(then_start), Vector2(300, 64)))
	vb.add_child(ok)
	ok.grab_focus()


func _help_done(then_start: bool) -> void:
	Save.set_v("tun_help", true)
	Save.save()
	if then_start:
		_start()
	elif not s.is_empty() and not _result_shown:
		_build_play()
		_refresh()
	else:
		_show_home()


func _build_play() -> void:
	_clear()
	_in_play = true
	_info = UI.label("", 22, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_body.add_child(_info)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	_board = Board.new()
	_board.move_chosen.connect(func(d: int): act(d))
	_board.wait_chosen.connect(func(): rest())
	row.add_child(_board)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	sc.add_child(side)
	_hud = UI.label("", 20, UI.INDIGO)
	side.add_child(_hud)
	_turn_l = UI.label("", 17, UI.GOLD_TEXT)
	side.add_child(_turn_l)
	side.add_child(_dpad())
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	side.add_child(hb)
	_undo_btn = UI.button(Loc.t("tun_undo"), func(): undo(), Vector2(0, 58))
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_undo_btn)
	var rb := UI.button(Loc.t("tun_restart"), func(): _start(), Vector2(0, 58))
	rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(rb)
	var hp := UI.button(Loc.t("tun_help_btn"), func(): _show_help(false), Vector2(0, 58))
	side.add_child(hp)
	_status = UI.label(Loc.t("tun_status_start"), 19, UI.INK)
	side.add_child(_status)
	side.add_child(UI.label(Loc.t("tun_legend"), 16, Color(UI.INK, 0.7)))
	side.add_child(UI.label(Loc.t("tun_keys"), 16, Color(UI.INK, 0.7)))
	side.add_child(UI.label(Loc.t("tun_note"), 16, Color(UI.INK, 0.7)))
	_board.grab_focus()


## Four big direction buttons around a Wait button (each at least 60 x 58).
func _dpad() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var names := [["", "tun_up", ""], ["tun_left", "tun_wait", "tun_right"], ["", "tun_down", ""]]
	var dirs := [[-1, 0, -1], [3, -2, 1], [-1, 2, -1]]
	for r in 3:
		for c in 3:
			var key: String = names[r][c]
			if key == "":
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(60, 58)
				g.add_child(gap)
				continue
			var d: int = dirs[r][c]
			var b := UI.button(Loc.t(key), func(): (rest() if d == -2 else act(d)), Vector2(96, 58))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(b)
	return g


func _reveal() -> void:
	var l := TN.lit(s)
	for i in l.size():
		if l[i] == 1:
			_seen[i] = 1


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var lv: Dictionary = TN.levels()[li]
	_info.text = "%s · %s" % [Loc.t("tun_level_btn") % [li + 1, Loc.pick(lv["name"])], Loc.pick(TN.sectors()[int(lv.get("sector", 0))])]
	var air := int(s["air"])
	var txt := Loc.t("tun_hud_air") % [maxi(0, air), int(s["air_max"])]
	txt += "\n" + Loc.t("tun_hud_oil") % int(s["oil"])
	if int(s["oil"]) <= 0:
		txt += "\n" + Loc.t("tun_hud_dark")
	txt += "\n" + Loc.t("tun_hud_carry") % [int(s["need_total"]) - int(s["need_left"]), int(s["need_total"]), int(s["bucket"])]
	_hud.text = txt
	_hud.add_theme_color_override("font_color", UI.RED if air <= 2 or int(s["oil"]) <= 0 else UI.INDIGO)
	var par := int(lv.get("par", 0))
	_turn_l.text = Loc.t("tun_hud_turn") % [int(s["steps"]), TN.three_star_limit(par), int(s["limit"])]
	_board.st = s
	_board.seen = _seen
	_board.lit = TN.lit(s)
	_board.queue_redraw()
	_undo_btn.disabled = undo_stack.is_empty()


## One step (dir 0..3 = up, right, down, left). Returns "" on success, else the refusal code (also shown).
func act(dir: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var snap := TN.clone(s)
	var r := TN.move(s, dir)
	var ev := str(r["event"])
	if not bool(r["ok"]):
		_status.text = Loc.t("tun_err_" + ev)
		Sfx.play("bad")
		return ev
	undo_stack.append(snap)
	_after(ev)
	return ""


## Wait one turn.
func rest() -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var snap := TN.clone(s)
	var r := TN.wait(s)
	if not bool(r["ok"]):
		return str(r["event"])
	undo_stack.append(snap)
	_after("wait")
	return ""


func _after(ev: String) -> void:
	match ev:
		"dig": Sfx.play("crack")
		"bail": Sfx.play("splash")
		"lever": Sfx.play("upgrade")
		"item_water", "item_food", "item_med", "item_note", "item_bucket", "item_oil", "vent": Sfx.play("good")
		"step", "wait", "goal", "goal_need": Sfx.play("click", 0.5)
	if ev == "step" or ev == "goal":
		_status.text = ""
	elif Loc.t("tun_ev_" + ev) != "tun_ev_" + ev:
		_status.text = Loc.t("tun_ev_" + ev)
	_reveal()
	_refresh()
	if TN.finished(s):
		_finish()


func undo() -> bool:
	if undo_stack.is_empty() or _result_shown:
		if _status:
			_status.text = Loc.t("tun_nothing_undo")
		return false
	s = undo_stack.pop_back()
	_status.text = Loc.t("tun_undone")
	_refresh()
	return true


func _finish() -> void:
	var st := TN.stars(s)
	var id := _lid(li)
	if TN.won(s):
		var stars_d: Dictionary = _map("tun_stars").duplicate()
		var best_d: Dictionary = _map("tun_best").duplicate()
		if int(stars_d.get(id, -1)) < st:
			stars_d[id] = st
		if not best_d.has(id) or int(best_d[id]) > int(s["steps"]):
			best_d[id] = int(s["steps"])
		Save.set_v("tun_stars", stars_d)
		Save.set_v("tun_best", best_d)
	Save.set_v("tun_runs", int(Save.get_v("tun_runs", 0)) + 1)
	Save.save()
	_show_result(st)


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("tun_label_true") + "[/color]"
		"legend": return "[color=#2b3a67]" + Loc.t("tun_label_legend") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("tun_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("tun_label_game") + "[/color]"


func _fact_panel(f: Dictionary) -> PanelContainer:
	var fb := VBoxContainer.new()
	fb.add_theme_constant_override("separation", 6)
	fb.add_child(UI.label(Loc.t("tun_fact_title"), 22, UI.INDIGO))
	fb.add_child(UI.rich(_label_text(str(f["label"])), 20))
	fb.add_child(UI.label(Loc.pick(f), 20, UI.INK))
	if Loc.bilingual:
		fb.add_child(UI.label(Loc.pick(f, Loc.other()), 17, Color(UI.INK, 0.65)))
	fb.add_child(UI.label(Loc.t("tun_sources") % "; ".join(PackedStringArray(f["sources"])), 15, Color(UI.INK, 0.7)))
	var pn := UI.panel(fb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pn


func _show_result(st: int) -> void:
	_result_shown = true
	_in_play = false
	_clear()
	var lv: Dictionary = TN.levels()[li]
	var vb := _scroll_vbox()
	var win := TN.won(s)
	Sfx.play("win" if win else "lose")
	vb.add_child(UI.label(Loc.t("tun_result_win") if win else Loc.t("tun_result_lose"), 32, UI.GREEN if win else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if win:
		var par := int(lv.get("par", 0))
		vb.add_child(UI.label(Loc.t("tun_result_stars") % st, 28, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(UI.label(Loc.t("tun_result_steps") % [int(s["steps"]), par, TN.three_star_limit(par)], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(_fact_panel(lv["fact"]))
	else:
		var why := "tun_lose_air" if str(s["status"]) == "lost_air" else "tun_lose_time"
		vb.add_child(UI.label(Loc.t(why), 21, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var focus_btn: Button = null
	if win and li + 1 < TN.level_count():
		var nb := UI.primary(UI.button(Loc.t("tun_next"), func(): open_level(li + 1), Vector2(220, 60)))
		hb.add_child(nb)
		focus_btn = nb
	var rb := UI.button(Loc.t("tun_retry"), func(): open_level(li), Vector2(220, 60))
	hb.add_child(rb)
	hb.add_child(UI.button(Loc.t("tun_levels"), func(): _show_home(), Vector2(220, 60)))
	(focus_btn if focus_btn else rb).grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty():
		return
	var k := (e as InputEventKey).keycode
	if k == KEY_Z or k == KEY_U:
		undo()
		get_viewport().set_input_as_handled()
	elif k == KEY_R:
		_start()
		get_viewport().set_input_as_handled()
	elif k == KEY_SPACE:
		rest()
		get_viewport().set_input_as_handled()
