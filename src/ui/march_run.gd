extends Control
## "Hanh quan" (The March): a short roguelite on a node map, 10 stages from A to B. Static UI (no _process):
## every tap runs one logic step and the page is rebuilt. Logic: src/core/march_run_logic.gd (seeded, bot-tested).
## Data: src/data/march_run.json (AI draft, check: true; a simulation, not exact history).
## Save keys: march_best, march_stars, march_runs, march_wins, march_xp, march_badges, march_won_routes, march_easy.
## Keys: 1-9 pick the numbered option, P pauses. Args: back (scene to return to, default "explore"),
## route (route id), easy (bool), seed (int, fixed seed for tests), start (true = begin a run at once).

const L := preload("res://src/core/march_run_logic.gd")
const KIND_MARK := {"battle": "X", "event": "?", "rest": "Z", "market": "$", "boss": "!"}

## Row of 10 stage markers: finished = filled, current = big ring, coming = outline. Drawn once per rebuild.
class Strip extends Control:
	var done := 0
	var total := 10
	var kind_now := ""

	func _init() -> void:
		custom_minimum_size = Vector2(0, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var step := size.x / total
		var r := minf(step * 0.36, 15.0)
		var cy := size.y * 0.5
		draw_line(Vector2(step * 0.5, cy), Vector2(size.x - step * 0.5, cy), Color(UI.INK, 0.4), 3.0)
		for i in total:
			var c := Vector2(step * (i + 0.5), cy)
			if i < done:
				draw_circle(c, r, UI.GREEN)
				draw_string(font, c + Vector2(-r * 0.5, r * 0.4), "v", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.3), UI.PAPER)
			elif i == done:
				draw_circle(c, r * 1.12, UI.GOLD)
				draw_arc(c, r * 1.12, 0.0, TAU, 24, UI.RED, 3.0)
				draw_string(font, c + Vector2(-r * 0.4, r * 0.4), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.2), UI.INK)
			else:
				draw_circle(c, r * 0.8, UI.PAPER)
				draw_arc(c, r * 0.8, 0.0, TAU, 20, Color(UI.INK, 0.7), 2.0)
				draw_string(font, c + Vector2(-r * 0.35, r * 0.35), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.0), Color(UI.INK, 0.7))

var args: Dictionary = {}
var st: Dictionary = {}
var route_id := "lamson"
var easy := true
var _body: VBoxContainer
var _opt_btns: Array[Button] = []
var _in_run := false
var _recorded := false
var _result: Dictionary = {}
var _fixed_seed := -1
var _runs_started := 0


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("mr_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if L.routes().is_empty():
		_body.add_child(UI.label(Loc.t("mr_empty"), 26, UI.RED))
		return
	route_id = str(args.get("route", "lamson"))
	if L.route(route_id).is_empty():
		route_id = "lamson"
	easy = bool(args.get("easy", Save.get_v("march_easy", true)))
	_fixed_seed = int(args.get("seed", -1))
	if bool(args.get("start", false)):
		start_run()
	else:
		show_start()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k: int = e.keycode
	if _in_run and k == KEY_P:
		show_pause()
		get_viewport().set_input_as_handled()
		return
	if k >= KEY_1 and k <= KEY_9:
		var i := k - KEY_1
		if i < _opt_btns.size() and is_instance_valid(_opt_btns[i]) and not _opt_btns[i].disabled:
			_opt_btns[i].pressed.emit()
			get_viewport().set_input_as_handled()


# ---- helpers ---------------------------------------------------------------------------------------

func _clear() -> void:
	_opt_btns.clear()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll(parent: Control, expand_h: bool = true) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if expand_h:
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, parent: Control, numbered: bool = false) -> Button:
	if numbered:
		text = Loc.t("mr_opt_btn") % [_opt_btns.size() + 1, text]
	var b := UI.button(text, cb, Vector2(0, 58))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(b)
	if numbered:
		_opt_btns.append(b)
	return b


func _two_columns() -> Array:
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 14)
	_body.add_child(hb)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = 1.0
	l.add_theme_constant_override("separation", 6)
	hb.add_child(l)
	var r := VBoxContainer.new()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.add_theme_constant_override("separation", 8)
	hb.add_child(r)
	return [l, r]


func _int_map_arr(key: String) -> Array:
	var v: Variant = Save.get_v(key, [])
	return v as Array if v is Array else []


func relic_name(id: String) -> String:
	return Loc.pick(L.relic(id).get("name", {}))


func fx_text(fx: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k: String in ["food", "morale", "troops"]:
		if fx.has(k) and int(fx[k]) != 0:
			parts.append(Loc.t("mr_fx_" + k) % int(fx[k]))
	if fx.has("edge") and int(fx["edge"]) != 0:
		parts.append(Loc.t("mr_fx_edge") % int(fx["edge"]))
	if fx.has("relic"):
		var rv: Variant = fx["relic"]
		if rv is String and not L.relic(str(rv)).is_empty():
			parts.append(Loc.t("mr_fx_relic") % relic_name(str(rv)))
		else:
			parts.append(Loc.t("mr_fx_relic_any"))
	return ", ".join(parts) if not parts.is_empty() else Loc.t("mr_fx_none")


func route_name() -> String:
	return Loc.pick(L.route(route_id).get("name", {}))


func place_name(layer: int) -> String:
	var nodes: Array = L.route(str(st.get("route", route_id))).get("nodes", [])
	return Loc.pick(nodes[clampi(layer, 0, nodes.size() - 1)]) if not nodes.is_empty() else ""


# ---- start screen ----------------------------------------------------------------------------------

func show_start() -> void:
	_in_run = false
	_clear()
	var cols := _two_columns()
	var lv := _scroll(cols[0])
	lv.add_child(UI.label(Loc.t("mr_intro"), 20, UI.INK))
	lv.add_child(UI.label(Loc.t("mr_note"), 16, Color(UI.INK, 0.75)))
	var runs := int(Save.get_v("march_runs", 0))
	if runs > 0:
		lv.add_child(UI.label(Loc.t("mr_best") % [int(Save.get_v("march_best", 0)), int(Save.get_v("march_stars", 0)), int(Save.get_v("march_wins", 0))], 20, UI.INDIGO))
		lv.add_child(UI.label(Loc.t("mr_xp_total") % int(Save.get_v("march_xp", 0)), 18, UI.INDIGO))
	else:
		lv.add_child(UI.label(Loc.t("mr_best_none"), 20, UI.INDIGO))
	var have := _int_map_arr("march_badges")
	lv.add_child(UI.label(Loc.t("mr_badges_head") % [have.size(), L.BADGES.size()], 22, UI.RED))
	for b: String in L.BADGES:
		var on := have.has(b)
		lv.add_child(UI.label(Loc.t("mr_badge_line_on" if on else "mr_badge_line_off") % [Loc.t("mr_badge_" + b), Loc.t("mr_badge_%s_d" % b)], 16, UI.INK if on else Color(UI.INK, 0.7)))
	var rv := _scroll(cols[1])
	rv.add_child(UI.label(Loc.t("mr_routes_head"), 22, UI.RED))
	var open := L.unlocked_routes(Save)
	if not open.has(route_id):
		route_id = "lamson"
	for r: Dictionary in L.routes():
		var id := str(r["id"])
		var label := Loc.t("mr_route_btn") % [Loc.pick(r["name"]), Loc.pick(r["years"])]
		var b: Button
		if open.has(id):
			b = _btn(("> " if id == route_id else "") + label, _pick_route.bind(id), rv)
			if id == route_id:
				UI.primary(b)
		else:
			b = _btn("%s\n%s" % [label, Loc.t("mr_route_locked") % int(r.get("need_wins", 0))], Callable(), rv)
			b.disabled = true
	var blurb := Loc.pick(L.route(route_id).get("blurb", {}))
	rv.add_child(UI.label(blurb, 17, Color(UI.INK, 0.85)))
	_btn(Loc.t("mr_mode_easy" if easy else "mr_mode_normal"), _toggle_easy, rv)
	var go := _btn(Loc.t("mr_start"), start_run, rv)
	UI.primary(go)


func _pick_route(id: String) -> void:
	route_id = id
	show_start()


func _toggle_easy() -> void:
	easy = not easy
	Save.set_v("march_easy", easy)
	show_start()


# ---- a run -----------------------------------------------------------------------------------------

func start_run() -> void:
	var sd := _fixed_seed if _fixed_seed >= 0 else int(Time.get_ticks_usec() % 2147483647) + _runs_started * 7919
	_runs_started += 1
	st = L.new_run(sd, route_id, easy)
	_recorded = false
	_result = {}
	_in_run = true
	show_run()


func restart() -> void:
	start_run()


func quit_game() -> void:
	Fx.goto(str(args.get("back", "explore")), {})


func _head_buttons(parent: Control) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)
	for pair: Array in [[Loc.t("mr_pause"), show_pause], [Loc.t("mr_restart"), restart]]:
		var b := UI.button(pair[0], pair[1], Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)


func show_run() -> void:
	_clear()
	if bool(st["finished"]) and (st["report"] as Dictionary).is_empty():
		show_result()
		return
	var cols := _two_columns()
	var left: VBoxContainer = cols[0]
	var right: VBoxContainer = cols[1]
	var stats := Loc.t("mr_stats") % [int(st["food"]), int(st["morale"]), int(st["troops"])]
	if int(st["edge"]) > 0:
		stats += Loc.t("mr_edge") % int(st["edge"])
	left.add_child(UI.label(stats, 20, UI.INDIGO))
	var strip := Strip.new()
	strip.done = mini(int(st["layer"]), L.LAYERS)
	strip.total = L.LAYERS
	left.add_child(strip)
	_head_buttons(right)
	var lt := _scroll(left)
	var ro := _scroll(right)
	if not (st["report"] as Dictionary).is_empty() and str(st["report"]["kind"]) != "buy":
		_show_report(lt, ro)
		return
	var phase := str(st["phase"])
	var layer := int(st["layer"])
	lt.add_child(UI.label(Loc.t("mr_stage") % [mini(layer + 1, L.LAYERS), L.LAYERS, place_name(layer)], 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var hungry: bool = bool((st["travel"] as Dictionary).get("hunger", false)) and phase != "map"
	if hungry:
		lt.add_child(UI.label(Loc.t("mr_hunger"), 18, UI.RED))
	var opts := L.options(st)
	match phase:
		"map":
			lt.add_child(UI.label(Loc.t("mr_pick_node"), 20, UI.INK))
			_relic_line(lt)
			for i in opts.size():
				var o: Dictionary = opts[i]
				var k := str(o["kind"])
				var txt := Loc.t("mr_node_" + k)
				if k == "battle":
					txt = Loc.t("mr_node_battle") % Loc.t("mr_stance_%d" % int(o["stance"]))
				elif k == "boss":
					txt = Loc.t("mr_node_boss") % Loc.pick(L.route(str(st["route"]))["boss"])
				_btn("[%s] %s" % [KIND_MARK[k], txt], _act.bind(i), ro, true)
		"battle":
			var cur: Dictionary = st["cur"]
			var boss := str(cur["kind"]) == "boss"
			var foe := Loc.pick(L.route(str(st["route"]))["boss"]) if boss else Loc.pick(L.route(str(st["route"]))["foe"])
			lt.add_child(UI.label(Loc.t("mr_battle_head") % foe, 22, UI.INK))
			lt.add_child(UI.label(Loc.t("mr_battle_hint") % Loc.t("mr_stance_%d" % int(cur["stance"])), 20, UI.INK))
			_relic_line(lt)
			for i in opts.size():
				var p: float = opts[i]["chance"]
				var txt := "%s\n%s" % [Loc.t("mr_tac_%d" % i), Loc.t("mr_chance") % [Loc.t("mr_chance_" + L.chance_word(p)), int(round(p * 100.0))]]
				_btn(txt, _act.bind(i), ro, true)
		"event":
			var ev := L.event(str((st["cur"] as Dictionary)["event"]))
			lt.add_child(UI.label(Loc.pick(ev["title"]), 22, UI.INK))
			lt.add_child(UI.label(Loc.pick(ev["text"]), 20, UI.INK))
			_relic_line(lt)
			for i in opts.size():
				var o: Dictionary = opts[i]
				var sub: String
				if o.has("risk"):
					var rk: Dictionary = o["risk"]
					sub = Loc.t("mr_risk") % [int(rk["p"]), fx_text(rk["ok"]), fx_text(rk["bad"])]
				else:
					sub = fx_text(o.get("fx", {}))
				_btn("%s\n%s" % [Loc.pick(o), sub], _act.bind(i), ro, true)
		"rest":
			lt.add_child(UI.label(Loc.t("mr_kind_rest"), 22, UI.INK))
			lt.add_child(UI.label(Loc.t("mr_rest_text"), 20, UI.INK))
			_relic_line(lt)
			_btn(Loc.t("mr_rest_rest"), _act.bind(0), ro, true)
			_btn(Loc.t("mr_rest_drill"), _act.bind(1), ro, true)
		"market":
			lt.add_child(UI.label(Loc.t("mr_kind_market"), 22, UI.INK))
			lt.add_child(UI.label(Loc.t("mr_market_text") % int(st["food"]), 20, UI.INK))
			var rep: Dictionary = st["report"]
			if str(rep.get("kind", "")) == "buy":
				var what := fx_text(rep.get("fx", {}))
				lt.add_child(UI.label(Loc.t("mr_bought") % what, 18, UI.GREEN))
			_relic_line(lt)
			for i in opts.size():
				var o: Dictionary = opts[i]
				var txt: String
				match str(o["type"]):
					"relic":
						var r := L.relic(str(o["id"]))
						txt = Loc.t("mr_buy") % [Loc.pick(r["name"]), int(o["price"]), Loc.pick(r["desc"])]
						if bool(r.get("legend", false)):
							txt += " " + Loc.t("mr_legend")
					"recruit":
						txt = Loc.t("mr_recruit") % [int(o["troops"]), int(o["price"])]
					_:
						txt = Loc.t("mr_leave")
				if opts[i].has("ok") and not bool(o["ok"]):
					txt += Loc.t("mr_cannot")
				var b := _btn(txt, _act.bind(i), ro, true)
				if o.has("ok") and not bool(o["ok"]):
					b.disabled = true
	if not _opt_btns.is_empty():
		_opt_btns[0].grab_focus.call_deferred()


func _relic_line(parent: Control) -> void:
	var rs: Array = st["relics"]
	if rs.is_empty():
		return
	var names: PackedStringArray = []
	for id: String in rs:
		names.append(relic_name(id))
	parent.add_child(UI.label(Loc.t("mr_relics_short") % ", ".join(names), 16, Color(UI.INK, 0.85)))


func _act(i: int) -> void:
	var before_relics := (st["relics"] as Array).size()
	if not L.act(st, i):
		return
	var rep: Dictionary = st["report"]
	var kind := str(rep.get("kind", ""))
	if kind == "market":
		st["report"] = {}
	if kind == "battle" or kind == "boss":
		Sfx.play("good" if bool(rep["win"]) else "bad")
	elif kind == "event":
		Sfx.play("good" if bool(rep["ok"]) else "bad")
	elif kind == "buy" or (st["relics"] as Array).size() > before_relics:
		Sfx.play("upgrade")
	show_run()


func _show_report(lt: VBoxContainer, ro: VBoxContainer) -> void:
	var rep: Dictionary = st["report"]
	var kind := str(rep["kind"])
	var fx: Dictionary = rep.get("fx", {})
	match kind:
		"battle", "boss":
			var win: bool = rep["win"]
			var d: Array = rep["dice"]
			lt.add_child(UI.label(Loc.t("mr_rep_win" if win else "mr_rep_lose") % [float(rep["me"]) - d[0], float(rep["foe"]) - d[1], d[0], d[1]], 22, UI.GREEN if win else UI.RED))
			lt.add_child(UI.label(Loc.t("mr_tac_%d" % int(rep["tactic"])).split(" (")[0], 20, UI.INK))
			lt.add_child(UI.label(Loc.t("mr_rep_match" if bool(rep["match"]) else "mr_rep_nomatch"), 20, UI.INK))
		"event":
			var ev := L.event(str(rep["event"]))
			lt.add_child(UI.label(Loc.pick(ev["title"]), 22, UI.INK))
			if bool(rep["risk"]):
				lt.add_child(UI.label(Loc.t("mr_ev_ok" if bool(rep["ok"]) else "mr_ev_bad"), 22, UI.GREEN if bool(rep["ok"]) else UI.RED))
		"rest":
			lt.add_child(UI.label(Loc.t("mr_kind_rest"), 22, UI.INK))
	lt.add_child(UI.label(Loc.t("mr_result_line") % fx_text(fx), 20, UI.INDIGO))
	if bool((st["travel"] as Dictionary).get("hunger", false)):
		lt.add_child(UI.label(Loc.t("mr_hunger"), 18, UI.RED))
	var b := _btn(Loc.t("mr_continue"), _continue, ro, true)
	UI.primary(b)
	b.grab_focus.call_deferred()


func _continue() -> void:
	st["report"] = {}
	show_run()


# ---- pause -----------------------------------------------------------------------------------------

func show_pause() -> void:
	_clear()
	var cols := _two_columns()
	var lv := _scroll(cols[0])
	lv.add_child(UI.label(Loc.t("mr_pause_head"), 28, UI.RED))
	lv.add_child(UI.label(Loc.t("mr_intro"), 18, UI.INK))
	lv.add_child(UI.label(Loc.t("mr_keys"), 16, Color(UI.INK, 0.75)))
	var rv := _scroll(cols[1])
	var go := _btn(Loc.t("mr_resume"), show_run, rv)
	UI.primary(go)
	_btn(Loc.t("mr_restart"), restart, rv)
	_btn(Loc.t("mr_quit"), quit_game, rv)
	rv.add_child(UI.label(Loc.t("mr_relics_head"), 22, UI.RED))
	var rs: Array = st.get("relics", [])
	if rs.is_empty():
		rv.add_child(UI.label(Loc.t("mr_relics_none"), 18, UI.INK))
	for id: String in rs:
		var r := L.relic(id)
		rv.add_child(UI.label(Loc.t("mr_relic_line") % [Loc.pick(r["name"]), Loc.pick(r["desc"])], 17, UI.INK))
	go.grab_focus.call_deferred()


# ---- result ----------------------------------------------------------------------------------------

func show_result() -> void:
	_in_run = false
	_clear()
	if not _recorded:
		_recorded = true
		_result = L.record(Save, st)
		Save.save()
		Sfx.play("win" if bool(st["won"]) else "lose")
	var cols := _two_columns()
	var lv := _scroll(cols[0])
	var won := bool(st["won"])
	var head: String = {"win": "mr_end_win", "beaten": "mr_end_beaten", "dispersed": "mr_end_dispersed"}.get(str(st["end"]), "mr_end_beaten")
	lv.add_child(UI.label(Loc.t(head), 30, UI.GREEN if won else UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true))
	lv.add_child(UI.stars(int(_result["stars"])))
	lv.add_child(UI.label(Loc.t("mr_score") % int(_result["score"]), 24, UI.INK))
	if bool(_result["new_best"]):
		lv.add_child(UI.label(Loc.t("mr_new_best"), 22, UI.RED))
	lv.add_child(UI.label(Loc.t("mr_xp_gain") % int(_result["xp"]), 20, UI.INDIGO))
	for b: String in _result["badges"]:
		lv.add_child(UI.label(Loc.t("mr_new_badge") % Loc.t("mr_badge_" + b), 20, UI.RED))
	for r: String in _result["routes"]:
		lv.add_child(UI.label(Loc.t("mr_new_route") % Loc.pick(L.route(r)["name"]), 20, UI.RED))
	if not won:
		lv.add_child(UI.label(Loc.t("mr_end_lose_hint"), 18, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("mr_learn_head"), 22, UI.RED))
	learn.add_child(UI.label(Loc.pick(L.route(str(st["route"]))["history"]), 18, UI.INK))
	var rs: Array = st["relics"]
	if not rs.is_empty():
		var r := L.relic(str(rs[0]))
		var f := Loc.pick(r["fact"])
		learn.add_child(UI.label("%s: %s" % [Loc.pick(r["name"]), f], 17, UI.INK))
	learn.add_child(UI.label(Loc.t("mr_learn_note"), 15, Color(UI.INK, 0.7)))
	lv.add_child(UI.panel(learn))
	var rv := _scroll(cols[1])
	var again := _btn(Loc.t("mr_restart"), restart, rv)
	UI.primary(again)
	_btn(Loc.t("mr_to_routes"), show_start, rv)
	_btn(Loc.t("mr_quit"), quit_game, rv)
	again.grab_focus.call_deferred()
