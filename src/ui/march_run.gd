extends Control
## "Hanh quan" (The March): a short roguelite on a node map, 10 stages from A to B. Static UI (no _process):
## every tap runs one logic step and the page is rebuilt. Logic: src/core/march_run_logic.gd (seeded, bot-tested).
## Header, start card, pause card and result card: game_shell.gd.
## Data: src/data/march_run.json (AI draft, check: true; a simulation, not exact history).
## Save keys: march_best, march_stars, march_runs, march_wins, march_xp, march_badges, march_won_routes, march_easy.
## Keys: 1-9 pick the numbered option, P pauses. Args: back (scene to return to, default "explore"),
## route (route id), easy (bool), seed (int, fixed seed for tests), start (true = begin a run at once).

const Shell := preload("res://src/ui/game_shell.gd")
const L := preload("res://src/core/march_run_logic.gd")
## Route -> [picture, top of the strip shown, as a part of its height].
const ROUTE_ART := {"lamson": ["ep18_lamson1418_card", 0.47], "baidang": ["s2_meet", 0.08], "quangtrung": ["ep21_quangtrung1789_card", 0.47]}
const KIND_ICON := {"battle": "drum", "event": "scroll", "rest": "lantern", "market": "people", "boss": "star"}


## The road: one milestone per stage. Finished = coin with a tick, now = large red one, coming = plain stone, last = star.
class Strip extends Control:
	var done := 0
	var total := 10

	func _init() -> void:
		custom_minimum_size = Vector2(0, 52)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _at(i: float) -> Vector2:
		return Vector2(size.x / total * (i + 0.5), size.y * 0.5 + sin(i * PI * 0.5 + 0.6) * 7.0)

	func _draw() -> void:
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var r := minf(size.x / total * 0.32, 16.0)
		var road := PackedVector2Array()
		for i in (total - 1) * 4 + 1:
			road.append(_at(i * 0.25))
		draw_polyline(road, UI.INK, 12.0, true)
		draw_polyline(road, UI.PAPER_SHADE, 8.0, true)
		if done > 0:
			draw_polyline(road.slice(0, mini(done, total - 1) * 4 + 1), UI.GOLD, 8.0, true)
		for i in total:
			var c := _at(i)
			var now := i == done
			var rad := r * 1.3 if now else r
			draw_circle(c, rad, UI.INK, true, -1.0, true)
			draw_circle(c, rad - 2.5, UI.GOLD if i < done else (UI.RED if now else UI.PAPER_LIGHT), true, -1.0, true)
			if i < done:
				draw_polyline(PackedVector2Array([c + Vector2(-0.4, 0.0) * r, c + Vector2(-0.1, 0.35) * r, c + Vector2(0.42, -0.32) * r]), UI.INK, 3.0, true)
				continue
			var ink := UI.PAPER_LIGHT if now else UI.INK
			if i == total - 1:
				var star := UI.icon_tex("star", 24, ink)
				if star != null:
					draw_texture_rect(star, Rect2(c - Vector2.ONE * rad * 0.68, Vector2.ONE * rad * 1.36), false)
					continue
			var px := int(rad * 1.1)
			draw_string(font, Vector2(c.x - rad, c.y + (font.get_ascent(px) - font.get_descent(px)) * 0.5), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, px, ink)


var args: Dictionary = {}
var st: Dictionary = {}
var route_id := "lamson"
var easy := true
var _body: VBoxContainer
var _stats: Array[Label] = []  # header plaque: food, morale, troops
var _stat_was := [0, 0, 0]
var _opt_btns: Array[Button] = []
var _in_run := false
var _recorded := false
var _result: Dictionary = {}
var _fixed_seed := -1
var _runs_started := 0


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("mr_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("mr_intro")]), "keys": Loc.t("mr_keys")})
	_stats = [Shell.stat(content, "food", "coin"), Shell.stat(content, "morale", "heart"), Shell.stat(content, "troops", "shield")]
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UI.S2)
	content.add_child(_body)
	if L.routes().is_empty():
		Shell.intro(_body, {"steps": [Loc.t("mr_empty")]})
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


func _scroll(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	parent.add_child(sc)
	var room := MarginContainer.new()  # for focus rings and the lower edge of blocks
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(m[0]), m[1])
	sc.add_child(room)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	room.add_child(vb)
	return vb


## An answer the player can pick; numbered from 1, the same number is its key.
func _btn(text: String, cb: Callable, parent: Control, icon := "") -> Button:
	var b := UI.button_icon(icon, Loc.t("mr_opt_btn") % [_opt_btns.size() + 1, text], cb, Vector2(0, 76))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(b)
	_opt_btns.append(b)
	return b


## Dark disc with the picture of what is happening here.
func _emblem(kind: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(72, 72)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := UI.icon_tex(str(KIND_ICON.get(kind, "map")), 44, UI.GOLD_LIGHT)
	c.draw.connect(func():
		c.draw_circle(Vector2(36, 36), 36.0, UI.INK, true, -1.0, true)
		c.draw_circle(Vector2(36, 36), 33.0, UI.GOLD, true, -1.0, true)
		c.draw_circle(Vector2(36, 36), 30.0, UI.RED_DEEP if kind == "boss" else UI.LACQUER, true, -1.0, true)
		if pic != null:
			c.draw_texture_rect(pic, Rect2(14, 14, 44, 44), false))
	return c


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
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 600
	list.add_theme_constant_override("separation", UI.S3)
	list.add_child(UI.heading(Loc.t("mr_routes_head"), UI.T_H3))
	var open := L.unlocked_routes(Save)
	if not open.has(route_id):
		route_id = "lamson"
	for r: Dictionary in L.routes():
		var id := str(r["id"])
		var label := Loc.t("mr_route_btn") % [Loc.pick(r["name"]), Loc.pick(r["years"])]
		var here := open.has(id)
		var b := UI.button_icon("map" if here else "lock", label if here else "%s\n%s" % [label, Loc.t("mr_route_locked") % int(r.get("need_wins", 0))],
			_pick_route.bind(id), Vector2(0, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not here
		list.add_child(b)
		if here:
			UI.selected(b, id == route_id)
			if id == route_id:
				list.add_child(UI.well(UI.label(Loc.pick(L.route(id).get("blurb", {})), UI.T_CAPTION, UI.INK)))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S3)
	list.add_child(modes)
	for m: bool in [true, false]:
		var mb := UI.button(Loc.t("mr_mode_easy" if m else "mr_mode_normal"), _set_easy.bind(m), Vector2(200, 64))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		modes.add_child(UI.selected(mb, easy == m))
	var room := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	var runs := int(Save.get_v("march_runs", 0))
	var stars := int(Save.get_v("march_stars", 0))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("mr_intro")]), "extra": room, "aside": _record(runs), "wide": true,
		"note": Loc.t("mr_note"), "seal": Shell.tier(int(Save.get_v("march_wins", 0)) > 0, false, stars, 3),
		"start_text": Loc.t("mr_start"), "start": start_run})


## Best run and the badges won so far.
func _record(runs: int) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	if runs > 0:
		vb.add_child(UI.label(Loc.t("mr_best") % [int(Save.get_v("march_best", 0)), int(Save.get_v("march_stars", 0)), int(Save.get_v("march_wins", 0))], UI.T_BODY, UI.INDIGO))
		vb.add_child(UI.label(Loc.t("mr_xp_total") % int(Save.get_v("march_xp", 0)), UI.T_CAPTION, UI.INK_SOFT))
	else:
		vb.add_child(UI.label(Loc.t("mr_best_none"), UI.T_CAPTION, UI.INDIGO))
	var have := _int_map_arr("march_badges")
	vb.add_child(UI.heading(Loc.t("mr_badges_head") % [have.size(), L.BADGES.size()], UI.T_BODY, UI.INK))
	for id: String in L.BADGES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S2)
		var star := UI.stars(1 if have.has(id) else 0, 22.0, 1)
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(star)
		var words := UI.label("%s: %s" % [Loc.t("mr_badge_" + id), Loc.t("mr_badge_%s_d" % id)], UI.T_CAPTION, UI.INK if have.has(id) else UI.INK_SOFT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		vb.add_child(row)
	return UI.card(vb)


func _pick_route(id: String) -> void:
	route_id = id
	show_start()


func _toggle_easy() -> void:
	_set_easy(not easy)


func _set_easy(on: bool) -> void:
	easy = on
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
	_stat_was = [int(st["food"]), int(st["morale"]), int(st["troops"])]
	show_run()


func restart() -> void:
	start_run()


func quit_game() -> void:
	Fx.goto(str(args.get("back", "explore")), {})


func _show_stats() -> void:
	var now := [int(st["food"]), int(st["morale"]), int(st["troops"])]
	var words := (Loc.t("mr_stats") % now).split(" · ")
	for i in 3:
		_stats[i].text = words[i]
		if int(now[i]) > int(_stat_was[i]):
			Shell.bump(_stats[i])
	_stat_was = now


func show_run() -> void:
	_clear()
	_show_stats()
	if bool(st["finished"]) and (st["report"] as Dictionary).is_empty():
		show_result()
		return
	var strip := Strip.new()
	strip.done = mini(int(st["layer"]), L.LAYERS)
	strip.total = L.LAYERS
	_body.add_child(strip)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", UI.S4)
	_body.add_child(hb)
	var cols: Array[VBoxContainer] = []
	for i in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", UI.S2)
		hb.add_child(col)
		cols.append(col)
	var lt := VBoxContainer.new()
	lt.add_theme_constant_override("separation", UI.S3)
	var inset := MarginContainer.new()
	for m: Array in [["left", 12], ["right", 12], ["top", 6], ["bottom", 6]]:
		inset.add_theme_constant_override("margin_" + str(m[0]), m[1])
	inset.add_child(lt)
	_scroll(cols[0]).add_child(UI.panel(inset))
	var ro := _scroll(cols[1])
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.S3)
	cols[1].add_child(foot)
	for pair: Array in [[Loc.t("mr_pause"), show_pause], [Loc.t("mr_restart"), restart]]:
		var b := UI.quiet(UI.button(pair[0], pair[1], Vector2(0, 56)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)
	if not (st["report"] as Dictionary).is_empty() and str(st["report"]["kind"]) != "buy":
		_show_report(lt, ro)
		return
	_picture(lt)
	var phase := str(st["phase"])
	var layer := int(st["layer"])
	var stage := Loc.t("mr_stage") % [mini(layer + 1, L.LAYERS), L.LAYERS, place_name(layer)]
	var opts := L.options(st)
	match phase:
		"map":
			_scene(lt, "map", stage, Loc.t("mr_pick_node"))
			for i in opts.size():
				var o: Dictionary = opts[i]
				var k := str(o["kind"])
				var txt := Loc.t("mr_node_" + k)
				if k == "battle":
					txt = Loc.t("mr_node_battle") % Loc.t("mr_stance_%d" % int(o["stance"]))
				elif k == "boss":
					txt = Loc.t("mr_node_boss") % Loc.pick(L.route(str(st["route"]))["boss"])
				_btn(txt, _act.bind(i), ro, str(KIND_ICON.get(k, "")))
		"battle":
			var cur: Dictionary = st["cur"]
			var boss := str(cur["kind"]) == "boss"
			_scene(lt, "boss" if boss else "battle", stage, Loc.t("mr_battle_head") % _foe(boss),
				Loc.t("mr_battle_hint") % Loc.t("mr_stance_%d" % int(cur["stance"])))
			for i in opts.size():
				var p: float = opts[i]["chance"]
				var word := L.chance_word(p)
				var b := _btn("%s\n%s" % [Loc.t("mr_tac_%d" % i), Loc.t("mr_chance") % [Loc.t("mr_chance_" + word), int(round(p * 100.0))]], _act.bind(i), ro)
				UI.tone(b, {"high": "jade", "mid": "gold"}.get(word, "red"))
		"event":
			var ev := L.event(str((st["cur"] as Dictionary)["event"]))
			_scene(lt, "event", stage, Loc.pick(ev["title"]), Loc.pick(ev["text"]))
			for i in opts.size():
				var o: Dictionary = opts[i]
				var sub: String
				if o.has("risk"):
					var rk: Dictionary = o["risk"]
					sub = Loc.t("mr_risk") % [int(rk["p"]), fx_text(rk["ok"]), fx_text(rk["bad"])]
				else:
					sub = fx_text(o.get("fx", {}))
				_btn("%s\n%s" % [Loc.pick(o), sub], _act.bind(i), ro)
		"rest":
			_scene(lt, "rest", stage, Loc.t("mr_kind_rest"), Loc.t("mr_rest_text"))
			_btn(Loc.t("mr_rest_rest"), _act.bind(0), ro, "lantern")
			_btn(Loc.t("mr_rest_drill"), _act.bind(1), ro, "drum")
		"market":
			_scene(lt, "market", stage, Loc.t("mr_kind_market"), Loc.t("mr_market_text") % int(st["food"]))
			var rep: Dictionary = st["report"]
			if str(rep.get("kind", "")) == "buy":
				lt.add_child(UI.label(Loc.t("mr_bought") % fx_text(rep.get("fx", {})), UI.T_BODY, UI.GREEN))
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
				var short := o.has("ok") and not bool(o["ok"])
				if short:
					txt += Loc.t("mr_cannot")
				_btn(txt, _act.bind(i), ro).disabled = short
	if phase != "map" and bool((st["travel"] as Dictionary).get("hunger", false)):
		_warn(lt, Loc.t("mr_hunger"))
	_baggage(lt)
	for b in _opt_btns:
		if not b.disabled:
			b.grab_focus.call_deferred()
			break


## The country the army marches through; left out where the window is low.
func _picture(parent: Control) -> void:
	var art: Array = ROUTE_ART.get(str(st["route"]), [])
	if art.is_empty() or get_viewport_rect().size.y < 600.0:
		return
	var tex := Fx.tex(art[0])
	if tex == null:
		return
	var pic := TextureRect.new()
	var part := AtlasTexture.new()  # without the frame painted round the picture
	part.atlas = tex
	part.region = Rect2(Vector2(tex.get_size()) * Vector2(0.03, float(art[1])), Vector2(tex.get_size()) * Vector2(0.94, 0.47))
	pic.texture = part
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size.y = 190
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func(): pic.draw_rect(Rect2(Vector2.ZERO, pic.size), UI.INK, false, 3.0))
	parent.add_child(pic)


func _foe(boss: bool) -> String:
	return Loc.pick(L.route(str(st["route"]))["boss" if boss else "foe"])


## Where the army is and what happens there.
func _scene(parent: Control, kind: String, stage: String, head: String, text := "", ink: Color = UI.RED) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	parent.add_child(row)
	row.add_child(_emblem(kind))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	words.add_child(UI.label(stage, UI.T_CAPTION, UI.INK_SOFT))
	words.add_child(UI.heading(head, UI.T_H3, ink))
	if text != "":
		parent.add_child(UI.label(text, UI.T_BODY, UI.INK))


func _warn(parent: Control, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	var m := UI.mark("warn")
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(m)
	var l := UI.label(text, UI.T_CAPTION, UI.RED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	parent.add_child(row)


## Treasures carried, and extra force for the next battle.
func _baggage(parent: Control) -> void:
	var lines: PackedStringArray = []
	var names: PackedStringArray = []
	for id: String in st["relics"]:
		names.append(relic_name(id))
	if not names.is_empty():
		lines.append(Loc.t("mr_relics_short") % ", ".join(names))
	if int(st["edge"]) > 0:
		lines.append((Loc.t("mr_edge") % int(st["edge"])).trim_prefix(" · "))
	if not lines.is_empty():
		parent.add_child(UI.well(UI.label("\n".join(lines), UI.T_CAPTION, UI.INK)))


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
	var stage := Loc.t("mr_stage") % [mini(int(st["layer"]) + 1, L.LAYERS), L.LAYERS, place_name(int(st["layer"]))]
	match kind:
		"battle", "boss":
			var win: bool = rep["win"]
			var d: Array = rep["dice"]
			_scene(lt, kind, Loc.t("mr_battle_head") % _foe(kind == "boss"),
				Loc.t("mr_rep_win" if win else "mr_rep_lose") % [float(rep["me"]) - d[0], float(rep["foe"]) - d[1], d[0], d[1]], "", UI.GREEN if win else UI.RED)
			var most := maxf(maxf(float(rep["me"]), float(rep["foe"])), 1.0)
			for side: Array in [[Loc.t("mr_troops"), rep["me"], "jade"], [_foe(kind == "boss"), rep["foe"], "bad"]]:
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", UI.S3)
				var who := UI.label(side[0], UI.T_CAPTION, UI.INK)
				who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(who)
				var bar := UI.bar(side[2], 20)
				bar.max_value = most
				bar.step = 0.1
				bar.value = float(side[1])
				bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bar.size_flags_stretch_ratio = 1.6
				row.add_child(bar)
				lt.add_child(row)
			var good := bool(rep["match"])
			lt.add_child(UI.label(Loc.t("mr_tac_%d" % int(rep["tactic"])).split(" (")[0] + ": " + Loc.t("mr_rep_match" if good else "mr_rep_nomatch"), UI.T_BODY, UI.INK))
		"event":
			var ev := L.event(str(rep["event"]))
			_scene(lt, "event", stage, Loc.pick(ev["title"]))
			if bool(rep["risk"]):
				lt.add_child(UI.heading(Loc.t("mr_ev_ok" if bool(rep["ok"]) else "mr_ev_bad"), UI.T_H3, UI.GREEN if bool(rep["ok"]) else UI.RED))
		"rest":
			_scene(lt, "rest", stage, Loc.t("mr_kind_rest"))
	lt.add_child(UI.card(UI.label(Loc.t("mr_result_line") % fx_text(rep.get("fx", {})), UI.T_BODY, UI.INK), "gold"))
	if bool((st["travel"] as Dictionary).get("hunger", false)):
		_warn(lt, Loc.t("mr_hunger"))
	var b := UI.primary(_btn(Loc.t("mr_continue"), _continue, ro))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.grab_focus.call_deferred()


func _continue() -> void:
	st["report"] = {}
	show_run()


# ---- pause -----------------------------------------------------------------------------------------

func show_pause() -> void:
	_clear()
	var lines: Array = []
	for id: String in st.get("relics", []):
		var r := L.relic(id)
		lines.append(Loc.t("mr_relic_line") % [Loc.pick(r["name"]), Loc.pick(r["desc"])])
	if lines.is_empty():
		lines.append(Loc.t("mr_relics_none"))
	Shell.finish(_body, {"won": false, "head": Loc.t("mr_pause_head"),
		"stats": Shell.steps([Loc.t("mr_intro")]), "learn_title": Loc.t("mr_relics_head"), "learn": lines,
		"buttons": [[Loc.t("mr_quit"), quit_game, "quiet"], [Loc.t("mr_restart"), restart, ""], [Loc.t("mr_resume"), show_run, "primary"]]})


# ---- result ----------------------------------------------------------------------------------------

func show_result() -> void:
	_in_run = false
	_clear()
	if not _recorded:
		_recorded = true
		_result = L.record(Save, st)
		Save.save()
		Sfx.play("win" if bool(st["won"]) else "lose")
	var won := bool(st["won"])
	var head: String = {"win": "mr_end_win", "beaten": "mr_end_beaten", "dispersed": "mr_end_dispersed"}.get(str(st["end"]), "mr_end_beaten")
	var stats: Array = [Loc.t("mr_xp_gain") % int(_result["xp"])]
	for b: String in _result["badges"]:
		stats.append(Loc.t("mr_new_badge") % Loc.t("mr_badge_" + b))
	for r: String in _result["routes"]:
		stats.append(Loc.t("mr_new_route") % Loc.pick(L.route(r)["name"]))
	if not won:
		stats.append(Loc.t("mr_end_lose_hint"))
	var learn: Array = [L.route(str(st["route"]))["history"]]
	var rs: Array = st["relics"]
	if not rs.is_empty():
		var r := L.relic(str(rs[0]))
		learn.append("%s: %s" % [Loc.pick(r["name"]), Loc.pick(r["fact"])])
	var new_best := bool(_result["new_best"])
	Shell.finish(_body, {"won": won, "head": Loc.t(head), "score": int(_result["score"]), "new_best": new_best,
		"best": Loc.t("mr_new_best") if new_best else "", "stars": int(_result["stars"]), "stats": stats,
		"learn_title": Loc.t("mr_learn_head"), "learn": learn, "note": Loc.t("mr_learn_note"),
		"buttons": [[Loc.t("mr_quit"), quit_game, "quiet"], [Loc.t("mr_to_routes"), show_start, ""], [Loc.t("mr_restart"), restart, "primary"]]})
