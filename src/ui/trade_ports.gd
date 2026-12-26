extends Control
## "Thuong cang" (trading ports): turn-based trading game on a stylised sea map. Logic: src/core/trade_logic.gd.
## Home = four eras (unlocked one after another by reaching the era's profit target). Play = map (drawn with
## _draw; tap a port or use the Previous / Next buttons to pick a destination), market table, risks, sail.
## After a run: result with the era story card (src/data/trade_ports.json, AI draft).
## Keys: left/right on the map choose the destination, Enter on the map selects, S sails, W waits, F finishes.
## Progress (Save): tp_best {era id: best profit}, tp_cleared {era id: true}, tp_runs (int), tp_assist (bool),
## tp_runs_era {era id: int}. First-play help is remembered with Save.mark_seen("tp_help").
## Args: back (scene to return to, default "explore"), era (int, open that era directly), seed (int).

const Platform := preload("res://src/core/platform.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const TL := preload("res://src/core/trade_logic.gd")

const C_SEA := Color("9cc4d8")
const C_SEA_DEEP := Color("86b3cb")
const C_LAND := Color("d8c08a")
const C_ROUTE_SEA := Color("2b3a67")
const C_ROUTE_RIVER := Color("3f78b5")
const C_BLOCKED := Color("b8321f")
const C_PORT := Color("b8321f")
const C_SEL := Color("d9a12b")

## The drawn chart. Emits port_chosen(index) on tap / Enter.
class Chart extends Control:
	signal port_chosen(i: int)
	var st: Dictionary = {}
	var sel := -1
	var short: Array = []   # port label per index

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(300, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _pos(i: int) -> Vector2:
		var e: Dictionary = TL.era(int(st["era"]))
		var p: Dictionary = (e["ports"] as Array)[i]
		var m := 34.0
		return Vector2(m + (size.x - 2 * m) * float(p["x"]) / 100.0, m * 0.8 + (size.y - 2 * m) * float(p["y"]) / 100.0)

	func port_at(p: Vector2) -> int:
		if st.is_empty():
			return -1
		var best := -1
		var bd := 42.0
		for i in (TL.era(int(st["era"]))["ports"] as Array).size():
			var d := _pos(i).distance_to(p)
			if d < bd:
				bd = d
				best = i
		return best

	func _gui_input(e: InputEvent) -> void:
		if st.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := port_at(e.position)
			if i >= 0:
				sel = i
				queue_redraw()
				port_chosen.emit(i)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var n := (TL.era(int(st["era"]))["ports"] as Array).size()
			if e.is_action("ui_left") or e.is_action("ui_up"):
				sel = posmod(sel - 1, n)
			elif e.is_action("ui_right") or e.is_action("ui_down"):
				sel = posmod(sel + 1, n)
			elif e.is_action("ui_accept"):
				port_chosen.emit(sel)
				accept_event()
				return
			else:
				return
			queue_redraw()
			port_chosen.emit(sel)
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), C_SEA)
		# soft wave bands and a stylised coast (decoration only)
		for j in 5:
			var yy := size.y * (0.12 + 0.2 * j)
			draw_line(Vector2(size.x * 0.05, yy), Vector2(size.x * 0.95, yy), C_SEA_DEEP, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.34, 0), Vector2(size.x * 0.22, size.y * 0.2),
			Vector2(size.x * 0.3, size.y * 0.5), Vector2(size.x * 0.16, size.y * 0.8), Vector2(0, size.y)]), Color(C_LAND, 0.55))
		if st.is_empty():
			return
		var e: Dictionary = TL.era(int(st["era"]))
		var ports: Array = e["ports"]
		var font := ThemeDB.fallback_font
		var fsz := int(clampf(size.y * 0.055, 12.0, 20.0))
		var at := int(st["at"])
		# routes
		for r in e["routes"]:
			var a := TL.port_index(e, str(r["a"]))
			var b := TL.port_index(e, str(r["b"]))
			var col := C_ROUTE_SEA if bool(r.get("sea", false)) else C_ROUTE_RIVER
			var w := 2.0
			if a == at or b == at:
				var other := b if a == at else a
				w = 4.0
				if TL.voyage_months(st, at, other) == 0:
					col = C_BLOCKED
				if other == sel:
					w = 6.0
			if bool(r.get("sea", false)):
				draw_line(_pos(a), _pos(b), col, w)
			else:
				draw_dashed_line(_pos(a), _pos(b), col, w, 10.0)
		# ports
		for i in ports.size():
			var c := _pos(i)
			var rad := 13.0 if i != sel else 17.0
			draw_circle(c, rad + 3.0, Color(1, 1, 1, 0.85))
			draw_circle(c, rad, C_PORT if i != at else Color("3f6b3a"))
			if i == sel:
				draw_arc(c, rad + 7.0, 0.0, TAU, 28, C_SEL, 4.0 if has_focus() else 2.5)
			var nm: String = short[i] if i < short.size() else ""
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var tp := c + Vector2(-tw / 2.0, rad + fsz + 4.0)
			tp.x = clampf(tp.x, 2.0, maxf(2.0, size.x - tw - 2.0))
			tp.y = minf(tp.y, size.y - 4.0)
			draw_string(font, tp + Vector2(1, 1), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1, 1, 1, 0.9))
			draw_string(font, tp, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.12, 0.08, 0.04))
		# the ship: a small hull and sail at the current port
		var sp := _pos(at) + Vector2(0, -26)
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-12, 4), sp + Vector2(12, 4), sp + Vector2(7, 11), sp + Vector2(-7, 11)]), Color("5e3d17"))
		draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -14), sp + Vector2(10, 2), sp + Vector2(-1, 2)]), Color("f4efe0"))
		# wind arrow
		var w := TL.wind_of(int(st["month"]))
		var wc := Vector2(size.x - 44.0, 34.0)
		if w != "calm" and not bool(e.get("steam", false)):
			var dir := Vector2(-1, 1).normalized() if w == "ne" else Vector2(1, -1).normalized()
			draw_line(wc - dir * 20.0, wc + dir * 20.0, Color("2b3a67"), 5.0)
			draw_colored_polygon(PackedVector2Array([wc + dir * 28.0, wc + dir * 12.0 + dir.orthogonal() * 9.0, wc + dir * 12.0 - dir.orthogonal() * 9.0]), Color("2b3a67"))
		else:
			draw_arc(wc, 14.0, 0.0, TAU, 20, Color("2b3a67"), 3.0)
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), C_SEL, false, 3.0)


var args: Dictionary = {}
var s: Dictionary = {}          # game state (TL.new_game)
var ei := -1                    # current era index
var sel := -1                   # chosen destination
var _body: VBoxContainer
var _chart: Chart
var _info: Label
var _gold: Label
var _turn: Label
var _wind_l: Label
var _hold_l: Label
var _news: VBoxContainer
var _status: Label
var _dest_l: Label
var _rows: Dictionary = {}      # good id -> {label, buy1, buymax, sell1, sellall}
var _ins_btn: Button
var _esc_btn: Button
var _sail_btn: Button
var _in_play := false
var _result_shown := false


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("tp_title"), str(args.get("back", "explore")), {"help": _help_steps()})
	if args.has("era"):
		open_era(int(args["era"]), int(args.get("seed", -1)))
	else:
		_show_home()


func _clear() -> void:
	_in_play = false
	_chart = null
	_rows.clear()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _eid(i: int) -> String:
	return str(TL.era(i)["id"])


func cleared(i: int) -> bool:
	return bool(_map("tp_cleared").get(_eid(i), false))


func unlocked(i: int) -> bool:
	return i == 0 or cleared(i - 1)


func assist_on() -> bool:
	return bool(Save.get_v("tp_assist", false))


func _port_name(e: Dictionary, i: int) -> String:
	return Loc.pick(e["ports"][i]["name"])


func _short(e: Dictionary, i: int) -> String:
	var n := _port_name(e, i)
	var k := n.find(" (")
	return n.substr(0, k) if k > 0 else n


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("tp_label_true") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("tp_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("tp_label_game") + "[/color]"


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var n := TL.era_count()
	var done := 0
	var first: Button = null
	var list := _list()
	var grid := _grid(list)
	for i in n:
		if cleared(i):
			done += 1
		var e: Dictionary = TL.era(i)
		var txt := Shell.lock_line(Loc.t("tp_era_locked") % (i + 1), i == 0 or unlocked(i - 1))
		var best: Variant = _map("tp_best").get(_eid(i), null)
		if unlocked(i):
			txt = "%s\n(%s)\n%s - %s" % [Loc.t("tp_era_btn") % [i + 1, Loc.pick(e["name"])], Loc.pick(e["years"]), Loc.t("tp_goal") % int(e["target"]),
				(Loc.t("tp_era_best") % int(best)) if best != null else Loc.t("tp_era_new")]
		var b := _pick_button(txt, func(): open_era(i), unlocked(i), best == null, cleared(i))
		grid.add_child(b)
		if unlocked(i) and (i == n - 1 or not unlocked(i + 1)):
			first = b
	var ab := UI.button(Loc.t("tp_assist_on") if assist_on() else Loc.t("tp_assist_off"), func(): _toggle_assist(), Vector2(0, 60))
	ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(UI.selected(ab, assist_on()))
	list.add_child(UI.label(Loc.t("tp_assist_note"), UI.T_CAPTION, UI.INK_SOFT))
	Shell.intro(_body, {"lead": Loc.t("tp_progress") % [done, n], "steps": Shell.steps([Loc.t("tp_intro")]), "extra": _room(list), "wide": true,
		"note": Loc.t("tp_note"), "seal": "best" if done == n else ""})
	if first:
		first.grab_focus()


## Room for the focus ring and the lower edge of the buttons inside the card's scroller.
func _room(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		m.add_theme_constant_override("margin_" + str(side[0]), side[1])
	m.add_child(c)
	return m


func _grid(into: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", UI.S3)
	g.add_theme_constant_override("v_separation", UI.S3)
	into.add_child(g)
	return g


## One entry of the list: a lock while closed, gold while new, a star once won.
func _pick_button(text: String, cb: Callable, open: bool, fresh: bool, won: bool) -> Button:
	var b := UI.button_icon("lock", text, cb, Vector2(280, 76)) if not open else (UI.button_icon("star", text, cb, Vector2(280, 76)) if won
		else UI.button(text, cb, Vector2(280, 76)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = not open
	if open and fresh:
		UI.tone(b, "gold")
	return b


func _list() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600  # wide enough for the broad column of the card
	return list


func _toggle_assist() -> void:
	Save.set_v("tp_assist", not assist_on())
	Save.save()
	_show_home()


## The help texts carry their own numbers; the card numbers its steps itself.
func _help_steps() -> Array:
	var out: Array = []
	for i in range(1, 6):
		out.append(Loc.t("tp_help_%d" % i).trim_prefix("%d. " % i))
	return out


func _show_help(to_play: bool) -> void:
	var was_play := to_play and not s.is_empty() and not _result_shown
	_clear()
	Shell.intro(_body, {"lead": Loc.t("tp_help_title"), "steps": _help_steps(), "start_text": Loc.t("tp_help_close"),
		"start": func(): (_build_play() if was_play else _show_home())})


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) era i. seed < 0 = the era seed plus how many times it was played (varies the market).
func open_era(i: int, seed_v: int = -1) -> void:
	if i < 0 or i >= TL.era_count():
		_show_home()
		return
	ei = i
	var sd := seed_v
	if sd < 0:
		sd = int(TL.era(i).get("seed", 1)) + int(_map("tp_runs_era").get(_eid(i), 0))
	s = TL.new_game(i, sd, assist_on())
	sel = _default_dest()
	_result_shown = false
	if Save.mark_seen("tp_help"):
		Save.save()
		_show_help(true)
		return
	_build_play()
	_status.text = Loc.t("tp_status_start")


func _default_dest() -> int:
	var here := int(s["at"])
	for to in (TL.era(ei)["ports"] as Array).size():
		if to != here and not TL.route(s, here, to).is_empty():
			return to
	return -1


func _build_play() -> void:
	_clear()
	_in_play = true
	var e: Dictionary = TL.era(ei)
	_gold = Shell.stat(_body, "gold", "coin")
	_turn = Shell.stat(_body, "turn", "clock")
	_info = UI.heading("", UI.T_H3)
	_body.add_child(_info)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	_chart = Chart.new()
	var sh: Array = []
	for i in (e["ports"] as Array).size():
		sh.append(_short(e, i))
	_chart.short = sh
	_chart.sel = sel
	_chart.port_chosen.connect(func(i: int): choose_dest(i))
	left.add_child(_chart)
	_wind_l = UI.label("", 18, UI.INDIGO)
	left.add_child(_wind_l)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(380, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(UI.panel(sc))
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	sc.add_child(side)
	_status = UI.label("", 19, UI.INK)
	side.add_child(_status)
	_hold_l = UI.label("", 20, UI.GOLD_TEXT)
	side.add_child(_hold_l)
	# destination chooser + sail
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	side.add_child(hb)
	var pb := UI.button("<", func(): _step_dest(-1), Vector2(64, 58))
	hb.add_child(pb)
	_dest_l = UI.label("", 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_dest_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_dest_l)
	var nb := UI.button(">", func(): _step_dest(1), Vector2(64, 58))
	hb.add_child(nb)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 8)
	side.add_child(hb2)
	_ins_btn = UI.button("", func(): toggle_insure(), Vector2(0, 58))
	_ins_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ins_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb2.add_child(_ins_btn)
	_esc_btn = UI.button("", func(): toggle_escort(), Vector2(0, 58))
	_esc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_esc_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb2.add_child(_esc_btn)
	var hb3 := HBoxContainer.new()
	hb3.add_theme_constant_override("separation", 8)
	side.add_child(hb3)
	_sail_btn = UI.primary(UI.button(Loc.t("tp_sail"), func(): sail_ui(), Vector2(0, 60)))
	_sail_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sail_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb3.add_child(_sail_btn)
	var wb := UI.button(Loc.t("tp_wait"), func(): wait_ui(), Vector2(0, 60))
	wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb3.add_child(wb)
	# market
	side.add_child(UI.label(Loc.t("tp_market"), 22, UI.INDIGO))
	for gd in e["goods"]:
		var g := str(gd["id"])
		var lab := UI.label("", 18, UI.INK)
		side.add_child(lab)
		var bh := HBoxContainer.new()
		bh.add_theme_constant_override("separation", 6)
		side.add_child(bh)
		var b1 := UI.button(Loc.t("tp_buy1"), func(): buy_ui(g, 1), Vector2(0, 56))
		var bm := UI.button(Loc.t("tp_buymax"), func(): buy_ui(g, -1), Vector2(0, 56))
		var s1 := UI.button(Loc.t("tp_sell1"), func(): sell_ui(g, 1), Vector2(0, 56))
		var sa := UI.button(Loc.t("tp_sellall"), func(): sell_ui(g, -1), Vector2(0, 56))
		for b in [b1, bm, s1, sa]:
			(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(b as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bh.add_child(b)
		_rows[g] = {"label": lab, "buy1": b1, "buymax": bm, "sell1": s1, "sellall": sa}
	side.add_child(UI.label(Loc.t("tp_support_note"), 16, UI.INK_SOFT))
	side.add_child(UI.label(Loc.t("tp_news"), 22, UI.INDIGO))
	_news = VBoxContainer.new()
	_news.add_theme_constant_override("separation", 6)
	side.add_child(_news)
	var hb4 := HBoxContainer.new()
	hb4.add_theme_constant_override("separation", 8)
	side.add_child(hb4)
	for pair in [["tp_card_btn", "card"], ["tp_hint_btn", "hint"], ["tp_finish", "finish"]]:
		var act: String = pair[1]
		var b := UI.button(Loc.t(pair[0]), func(): _side_action(act), Vector2(0, 58))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hb4.add_child(b)
	if Platform.show_keys():
		side.add_child(UI.label(Loc.t("tp_keys"), UI.T_MICRO, UI.INK_SOFT))
	side.add_child(UI.label(Loc.t("tp_game_numbers"), 16, UI.INK_SOFT))
	_refresh()
	_chart.grab_focus()


func _side_action(act: String) -> void:
	match act:
		"card": _show_card(int(s["at"]) if sel < 0 else sel)
		"hint": show_hint()
		"finish": finish_ui()


func _step_dest(d: int) -> void:
	var n := (TL.era(ei)["ports"] as Array).size()
	var cur := sel
	for k in n:
		cur = posmod(cur + d, n)
		if cur != int(s["at"]):
			break
	choose_dest(cur)


func choose_dest(i: int) -> void:
	if s.is_empty() or i < 0 or i == int(s["at"]):
		return
	sel = i
	if _chart:
		_chart.sel = i
	_refresh()


func _month_name(m: int) -> String:
	return Loc.t("tp_month") % m


func _refresh() -> void:
	if s.is_empty() or _chart == null:
		return
	var e: Dictionary = TL.era(ei)
	var here := int(s["at"])
	_info.text = "%s  -  %s" % [Loc.pick(e["name"]), _month_name(int(s["month"]))]
	_turn.text = Loc.t("tp_turn") % [mini(int(s["turn"]) + 1, int(e["turns"])), int(e["turns"])]
	var had := int(_gold.text) if _gold.text != "" else int(s["gold"])
	_gold.text = str(int(s["gold"]))
	if int(s["gold"]) > had:
		Shell.bump(_gold)
	var w := TL.wind_of(int(s["month"]))
	_wind_l.text = Loc.t("tp_wind_steam") if bool(e.get("steam", false)) else Loc.t("tp_wind_" + w)
	_hold_l.text = Loc.t("tp_hold") % [int(s["gold"]), TL.profit(s), TL.target(s), TL.cargo_count(s), TL.capacity(s), _port_name(e, here)]
	_chart.st = s
	_chart.sel = sel
	_chart.queue_redraw()
	# destination line
	if sel >= 0:
		var why := TL.can_sail(s, sel)
		var m := TL.voyage_months(s, here, sel)
		var r := TL.route(s, here, sel)
		var line := _port_name(e, sel)
		if m > 0:
			line += "\n" + Loc.t("tp_route_info") % [m, TL.risk_storm(s, here, sel), TL.risk_pirate(s, here, sel), int(e["ports"][sel]["fee"])]
		else:
			line += "\n" + Loc.t("tp_err_" + (why if why != "" else "noroute"))
		if m > 0 and why != "":
			line += "\n" + Loc.t("tp_err_" + why)
		_dest_l.text = line
		_sail_btn.disabled = why != ""
		_ins_btn.text = Loc.t("tp_insure_on" if bool(s["insured"]) else "tp_insure_off") % TL.premium(s)
		_esc_btn.text = Loc.t("tp_escort_on" if bool(s["escort"]) else "tp_escort_off") % int(r.get("escort_fee", 0))
		_esc_btn.disabled = r.is_empty()
	else:
		_dest_l.text = Loc.t("tp_err_noroute")
		_sail_btn.disabled = true
	_ins_btn.disabled = TL.cargo_count(s) == 0 and not bool(s["insured"])
	# market rows
	for gd in e["goods"]:
		var g := str(gd["id"])
		var rw: Dictionary = _rows[g]
		var pr := TL.price(s, here, g)
		var txt := "%s%s: %s %d | %s %d" % [Loc.pick(TL.good_names()[g]), " *" if int(gd.get("support", 2)) < 2 else "", Loc.t("tp_price"), pr, Loc.t("tp_have"), int(s["cargo"][g])]
		if sel >= 0:
			txt += " | %s %d" % [Loc.t("tp_there"), int(s["seen"][sel][g])]
		(rw["label"] as Label).text = txt
		(rw["buy1"] as Button).disabled = TL.can_buy(s, g, 1) != ""
		(rw["buymax"] as Button).disabled = TL.max_buy(s, g) <= 0
		(rw["sell1"] as Button).disabled = TL.can_sell(s, g, 1) != ""
		(rw["sellall"] as Button).disabled = TL.can_sell(s, g, 1) != ""
	_rebuild_news()


func _rebuild_news() -> void:
	for ch in _news.get_children():
		_news.remove_child(ch)
		ch.queue_free()
	var e: Dictionary = TL.era(ei)
	var t := int(s["turn"])
	var any := false
	for ev in e.get("events", []):
		if t >= int(ev["turn"]) and t < int(ev["turn"]) + int(ev["dur"]):
			any = true
			_news.add_child(UI.rich(_label_text(str(ev["label"])), 17))
			_news.add_child(UI.label(Loc.pick(ev), 18, UI.INK))
			_news.add_child(UI.label(Loc.pick(ev["context"]), 16, UI.INK_SOFT))
	if not any:
		_news.add_child(UI.label(Loc.t("tp_news_none"), 17, UI.INK_SOFT))


## Actions return "" on success, else the refusal code (also shown).
func buy_ui(g: String, q: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var n := TL.max_buy(s, g) if q < 0 else q
	var why := TL.can_buy(s, g, n)
	if why != "":
		_say(Loc.t("tp_buy_err_" + why), false)
		return why
	TL.buy(s, g, n)
	_say(Loc.t("tp_bought") % [n, Loc.pick(TL.good_names()[g])], true)
	_refresh()
	return ""


func sell_ui(g: String, q: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	var n := int(s["cargo"].get(g, 0)) if q < 0 else q
	var why := TL.can_sell(s, g, n)
	if why != "":
		_say(Loc.t("tp_sell_err"), false)
		return why
	var before := int(s["gold"])
	TL.sell(s, g, n)
	_say(Loc.t("tp_sold") % [n, Loc.pick(TL.good_names()[g]), int(s["gold"]) - before], true)
	_refresh()
	return ""


func toggle_insure() -> void:
	TL.set_insure(s, not bool(s["insured"]))
	_refresh()


func toggle_escort() -> void:
	TL.set_escort(s, not bool(s["escort"]))
	_refresh()


func _say(t: String, good: bool) -> void:
	if _status:
		_status.text = t
	Sfx.play("good" if good else "bad")


func sail_ui() -> Dictionary:
	if s.is_empty() or _result_shown:
		return {}
	var rep := TL.sail(s, sel)
	if not bool(rep["ok"]):
		_say(Loc.t("tp_err_" + str(rep["reason"])), false)
		return rep
	var parts: Array = [Loc.t("tp_arrived") % [_port_name(TL.era(ei), sel), int(rep["months"]), int(rep["fee"])]]
	var bad := false
	for ev in rep["events"]:
		match str(ev["type"]):
			"storm":
				parts.append(Loc.t("tp_ev_storm") % int(ev["pct"]))
				bad = true
			"pirates":
				parts.append(Loc.t("tp_ev_pirates") % int(ev["pct"]))
				bad = true
			"escort":
				parts.append(Loc.t("tp_ev_escort"))
	if int(rep["refund"]) > 0:
		parts.append(Loc.t("tp_ev_refund") % int(rep["refund"]))
	_status.text = "\n".join(PackedStringArray(parts))
	Sfx.play("bad" if bad else "splash")
	if TL.turns_left(s) <= 0:
		finish_ui()
		return rep
	sel = _default_dest() if sel == int(s["at"]) else sel
	_refresh()
	return rep


func wait_ui() -> bool:
	if s.is_empty() or _result_shown:
		return false
	var ok := TL.wait_month(s)
	if ok:
		_status.text = Loc.t("tp_waited")
		Sfx.play("click")
		if TL.turns_left(s) <= 0:
			finish_ui()
			return true
		_refresh()
	return ok


func show_hint() -> void:
	var sold := TL.cargo_count(s) > 0
	var mv := TL.plan_move(s)
	if sold:
		_status.text = Loc.t("tp_hint_sell_first")
	elif mv.is_empty():
		_status.text = Loc.t("tp_hint_none")
	else:
		_status.text = Loc.t("tp_hint") % [Loc.pick(TL.good_names()[str(mv["good"])]), _port_name(TL.era(ei), int(mv["to"])), int(mv["est"])]
		choose_dest(int(mv["to"]))


func finish_ui() -> int:
	if s.is_empty() or _result_shown:
		return 0
	var p := TL.finish(s)
	var id := _eid(ei)
	var best_d: Dictionary = _map("tp_best").duplicate()
	var clr_d: Dictionary = _map("tp_cleared").duplicate()
	var runs_d: Dictionary = _map("tp_runs_era").duplicate()
	var new_best := not best_d.has(id) or int(best_d[id]) < p
	if new_best:
		best_d[id] = p
	if bool(s["won"]):
		clr_d[id] = true
	runs_d[id] = int(runs_d.get(id, 0)) + 1
	Save.set_v("tp_best", best_d)
	Save.set_v("tp_cleared", clr_d)
	Save.set_v("tp_runs_era", runs_d)
	Save.set_v("tp_runs", int(Save.get_v("tp_runs", 0)) + 1)
	Save.save()
	_show_result(p, new_best)
	return p


# ---- port card and result ---------------------------------------------------------------------------

func _show_card(pi: int) -> void:
	var e: Dictionary = TL.era(ei)
	var back_play := not s.is_empty() and not _result_shown
	_clear()
	var port: Dictionary = e["ports"][pi]
	var card: Dictionary = port["card"]
	var srcs: Array = card.get("sources", [])
	var n := (e["ports"] as Array).size()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S3)
	for d: int in [-1, 1]:
		var b := UI.button("<" if d < 0 else ">", func(): _show_card(posmod(pi + d, n)), Vector2(70, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	Shell.intro(_body, {"lead": Loc.t("tp_card_title") % _port_name(e, pi), "steps": [_label_text(str(card["label"])) + "\n" + _plain(card)],
		"note": Loc.t("tp_sources") % ("; ".join(PackedStringArray(srcs)) if not srcs.is_empty() else Loc.t("tp_no_sources")), "extra": hb, "wide": true,
		"start_text": Loc.t("tp_card_close"), "start": func(): (_build_play() if back_play else _show_home())})


## History text for a line with BBCode; the other language goes under it in bilingual mode.
func _plain(d: Dictionary) -> String:
	var out := Loc.pick(d).replace("[", "[lb]")
	if Loc.bilingual:
		out += "\n[i]" + Loc.pick(d, Loc.other()).replace("[", "[lb]") + "[/i]"
	return out


func _show_result(p: int, new_best := false) -> void:
	_result_shown = true
	_in_play = false
	_clear()
	var e: Dictionary = TL.era(ei)
	var won := bool(s["won"])
	Sfx.play("win" if won else "lose")
	var best: Variant = _map("tp_best").get(_eid(ei), p)
	var st: Dictionary = e["story"]
	var buttons: Array = [[Loc.t("tp_eras"), func(): _show_home(), "quiet"], [Loc.t("tp_retry"), func(): open_era(ei), ""]]
	if won and ei + 1 < TL.era_count():
		buttons.append([Loc.t("tp_next"), func(): open_era(ei + 1), "primary"])
	Shell.finish(_body, {"won": won, "head": Loc.t("tp_result_win") if won else Loc.t("tp_result_lose"), "score": p if p > 0 else -1, "new_best": new_best,
		"best": Loc.t("tp_result_best") % int(best),
		"stats": [Loc.t("tp_result_profit") % [p, int(e["target"])], Loc.t("tp_result_lost") % int(s["lost_total"])],
		"learn_title": Loc.t("tp_story_title"), "learn": [_label_text(str(st["label"])), st],
		"note": Loc.t("tp_sources") % "; ".join(PackedStringArray(st["sources"])) + "\n" + Loc.t("tp_game_numbers"), "buttons": buttons})


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty():
		return
	match (e as InputEventKey).keycode:
		KEY_S:
			sail_ui()
		KEY_W:
			wait_ui()
		KEY_F:
			finish_ui()
		KEY_I:
			toggle_insure()
		KEY_E:
			toggle_escort()
		_:
			return
	get_viewport().set_input_as_handled()
