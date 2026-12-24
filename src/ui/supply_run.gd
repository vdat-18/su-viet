extends Control
## "Hau can" (supply run): plan routes for porters, boats, elephants, carts, bicycles and trucks so that goods reach
## camps before their deadlines. Logic: src/core/supply_logic.gd. Data: src/data/supply_run.json (AI draft).
## Home = level list (8 levels, one after another). Play = map drawn with _draw + side panel.
## Tap a unit (on the map or in the list), then tap a destination: the path is highlighted and the unit goes.
## The day clock runs at 1x / 2x or is paused (plan while paused). A level ends at its last day or when all is delivered.
## Keys: arrows move the map cursor, Enter selects / sends, Q/E previous/next unit, L load, U unload, X stop, Space pause,
## 1 / 2 speed, N one day. Assist (slower clock, smaller hazard losses) is saved as hc_assist.
## Progress (Save): hc_stars {level id: best stars}, hc_best {level id: best score}, hc_runs, hc_assist, hc_seen (help shown).
## Args: back (scene to return to, default "explore"), level (int, open that level directly).

const SL := preload("res://src/core/supply_logic.gd")

const DAY_SEC := 1.3
const DAY_SEC_ASSIST := 2.2
const C_RIVER := Color("3f78b5")
const C_TRAIL := Color("8a6a3b")
const C_ROAD := Color("5d5d5d")
const C_GOLD := Color("d9a12b")
const C_RED := Color("b8321f")
const C_GREEN := Color("3f6b3a")
const C_UNIT := Color("2b3a67")


## The drawn, tappable map. Emits node_tapped(i) / unit_tapped(uid).
class MapView extends Control:
	signal node_tapped(i: int)
	signal unit_tapped(uid: int)
	var s: Dictionary = {}
	var names: Array = []
	var sel := -1
	var cursor := 0
	var frac := 0.0
	var letters: Dictionary = {}     # unit type -> letter
	var goods_i: Dictionary = {}     # good -> initial
	var preview: Array = []          # edge indices of a path preview
	var offs: Array = []             # per edge: perpendicular offset in px for parallel edges
	var cover_txt := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(300, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func setup(state: Dictionary) -> void:
		s = state
		var groups := {}
		offs = []
		for e in (s["edges"] as Array).size():
			var ed: Dictionary = s["edges"][e]
			var key := "%d_%d" % [mini(int(ed["a"]), int(ed["b"])), maxi(int(ed["a"]), int(ed["b"]))]
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(e)
			offs.append(0.0)
		for key in groups:
			var g: Array = groups[key]
			for j in g.size():
				offs[g[j]] = (float(j) - float(g.size() - 1) / 2.0) * 1.0
		queue_redraw()

	func k_scale() -> float:
		return maxf(4.0, minf(size.x / 108.0, size.y / 68.0))

	func org() -> Vector2:
		var k := k_scale()
		return Vector2((size.x - 100.0 * k) / 2.0, (size.y - 60.0 * k) / 2.0 + 4.0)

	func npos(i: int) -> Vector2:
		var nd: Dictionary = s["nodes"][i]
		return org() + Vector2(float(nd["x"]), float(nd["y"])) * k_scale()

	func nrad() -> float:
		return clampf(k_scale() * 2.4, 11.0, 20.0)

	func edge_pts(e: int) -> Array:
		var ed: Dictionary = s["edges"][e]
		var a := npos(int(ed["a"]))
		var b := npos(int(ed["b"]))
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x) * float(offs[e]) * 11.0
		return [a + perp, b + perp]

	## Where a unit is drawn (chip centre).
	func chip_pos(u: Dictionary) -> Vector2:
		if int(u["edge"]) >= 0:
			var e: int = u["edge"]
			var ed: Dictionary = s["edges"][e]
			var pts := edge_pts(e)
			var from_a := int(ed["a"]) == int(u["to"])
			var p0: Vector2 = pts[1] if from_a else pts[0]
			var p1: Vector2 = pts[0] if from_a else pts[1]
			var sp := SL.speed_of(str(u["type"]), str(ed["kind"]), SL.is_rain(s, int(s["day"]) + 1))
			var t := clampf((float(u["prog"]) + frac * float(sp)) / maxf(1.0, float(u["total"])), 0.0, 1.0)
			return p0.lerp(p1, t)
		var here := int(u["node"])
		var k := 0
		var cnt := 0
		for v: Dictionary in s["units"]:
			if int(v["edge"]) < 0 and int(v["node"]) == here:
				if int(v["id"]) == int(u["id"]):
					k = cnt
				cnt += 1
		var w := 30.0
		return npos(here) + Vector2((float(k) - float(cnt - 1) / 2.0) * w, -nrad() - 22.0)

	func node_at(p: Vector2) -> int:
		var best := -1
		var bd := 44.0
		for i in (s["nodes"] as Array).size():
			var d := npos(i).distance_to(p)
			if d < bd:
				bd = d
				best = i
		return best

	func unit_at(p: Vector2) -> int:
		var best := -1
		var bd := 20.0
		for u: Dictionary in s["units"]:
			var d := chip_pos(u).distance_to(p)
			if d < bd:
				bd = d
				best = int(u["id"])
		return best

	func _gui_input(e: InputEvent) -> void:
		if s.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			var uid := unit_at(e.position)
			if uid >= 0:
				unit_tapped.emit(uid)
				accept_event()
				return
			var i := node_at(e.position)
			if i >= 0:
				cursor = i
				queue_redraw()
				node_tapped.emit(i)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var dir := Vector2.ZERO
			if e.is_action("ui_left"):
				dir = Vector2.LEFT
			elif e.is_action("ui_right"):
				dir = Vector2.RIGHT
			elif e.is_action("ui_up"):
				dir = Vector2.UP
			elif e.is_action("ui_down"):
				dir = Vector2.DOWN
			elif e.is_action("ui_accept"):
				node_tapped.emit(cursor)
				accept_event()
				return
			else:
				return
			var best := -1
			var bs := 1.0e9
			var here := npos(cursor)
			for i in (s["nodes"] as Array).size():
				if i == cursor:
					continue
				var d := npos(i) - here
				var along := d.dot(dir)
				if along <= 4.0:
					continue
				var across := absf(d.dot(Vector2(-dir.y, dir.x)))
				var sc := d.length() + across * 1.5
				if sc < bs:
					bs = sc
					best = i
			if best >= 0:
				cursor = best
				queue_redraw()
				node_tapped.emit(-1 - best)      # a cursor move only (negative index): the screen shows a path preview
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _txt(font: Font, p: Vector2, t: String, sz: int, col: Color, centred: bool = true) -> void:
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var q := p - Vector2(w / 2.0 if centred else 0.0, 0.0)
		draw_string_outline(font, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(1, 0.97, 0.9, 0.92))
		draw_string(font, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

	func _draw() -> void:
		if s.is_empty():
			return
		var font := ThemeDB.fallback_font
		var fsz := int(clampf(k_scale() * 1.7, 12.0, 19.0))
		var raining := SL.is_rain(s, int(s["day"]))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.84, 0.9, 0.55) if raining else Color(0.93, 0.89, 0.78, 0.55))
		var tom := SL.forecast(s, int(s["day"]) + 1)
		var selu: Dictionary = (s["units"][sel] as Dictionary) if sel >= 0 and sel < (s["units"] as Array).size() else {}
		# edges
		for e in (s["edges"] as Array).size():
			var ed: Dictionary = s["edges"][e]
			var pts := edge_pts(e)
			var a: Vector2 = pts[0]
			var b: Vector2 = pts[1]
			var kind := str(ed["kind"])
			var col := C_ROAD
			var wd := 6.0
			if kind == "river":
				col = C_RIVER
				wd = 7.0
			elif kind == "trail":
				col = C_TRAIL
				wd = 3.5
			if kind == "trail":
				var n := int(a.distance_to(b) / 12.0)
				for j in n:
					var t0 := float(j) / float(maxi(1, n))
					var t1 := (float(j) + 0.55) / float(maxi(1, n))
					draw_line(a.lerp(b, t0), a.lerp(b, t1), col, wd)
			else:
				draw_line(a, b, col, wd)
				if kind == "river":
					draw_line(a, b, Color(1, 1, 1, 0.35), 2.0)
				else:
					draw_line(a, b, Color(1, 1, 1, 0.45), 1.5)
			var mid := a.lerp(b, 0.5)
			if (tom["haz"] as Array).has(e):
				draw_line(a, b, Color(C_RED, 0.55), wd + 5.0)
			_txt(font, mid + Vector2(0, -8), str(int(ed["days"])), fsz, Color("2b1a0a"))
			if int(ed["risk"]) > 0:
				_txt(font, mid + Vector2(14, 5), "!".repeat(int(ed["risk"])), fsz, C_RED)
			if bool(ed["cover"]):
				draw_circle(mid + Vector2(-14, 2), 5.0, C_GREEN)
		# previews and the selected unit's path
		for e: int in preview:
			var pp := edge_pts(e)
			draw_line(pp[0], pp[1], Color(C_GOLD, 0.55), 10.0)
		if not selu.is_empty():
			for e: int in selu["path"]:
				var pp2 := edge_pts(e)
				draw_line(pp2[0], pp2[1], Color(C_GOLD, 0.9), 9.0)
		# nodes
		var r := nrad()
		for i in (s["nodes"] as Array).size():
			var nd: Dictionary = s["nodes"][i]
			var p := npos(i)
			var kind := str(nd["kind"])
			var col := Color("9a9a9a")
			if kind == "depot":
				col = Color("e0b94a")
			elif kind == "camp":
				col = Color("c0503c")
			elif kind == "village":
				col = Color("8fb25a")
			draw_circle(p, r, col)
			draw_arc(p, r, 0.0, TAU, 28, Color("3a2208"), 2.5)
			if bool(nd["rest"]):
				draw_arc(p, r + 4.0, 0.0, TAU, 28, Color("3f6b3a"), 2.0)
			if kind == "depot" or kind == "village":
				draw_rect(Rect2(p - Vector2(r * 0.4, r * 0.4), Vector2(r * 0.8, r * 0.8)), Color("5a3a12"))
			elif kind == "camp":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.5, r * 0.4), p + Vector2(0, -r * 0.5), p + Vector2(r * 0.5, r * 0.4)]), Color("fff3d6"))
			_txt(font, p + Vector2(0, r + fsz + 1), str(names[i]), fsz, Color("2b1a0a"))
			var line2 := ""
			for g in SL.GOODS:
				var n2 := int((nd["stock"] as Dictionary).get(g, 0))
				if n2 > 0:
					line2 += "%s%d " % [str(goods_i.get(g, "?")), n2]
			var yy := p.y + r + fsz * 2 + 2
			if line2 != "":
				_txt(font, Vector2(p.x, yy), line2.strip_edges(), fsz - 1, Color("5a3a12"))
				yy += fsz
			var line3 := ""
			for d: Dictionary in s["dem"]:
				if int(d["node"]) == i:
					line3 += "%s %d/%d (%d)  " % [str(goods_i.get(str(d["good"]), "?")), int(d["got"]), int(d["n"]), int(d["by"])]
			if line3 != "":
				_txt(font, Vector2(p.x, yy), line3.strip_edges(), fsz - 1, C_RED)
				yy += fsz
			if int(nd["seize"]) > 0 and int(nd["seize"]) >= int(s["day"]):
				_txt(font, Vector2(p.x, yy), "x %d" % int(nd["seize"]), fsz, C_RED)
		# units
		for u: Dictionary in s["units"]:
			var cp := chip_pos(u)
			var rc := Rect2(cp - Vector2(13, 13), Vector2(26, 26))
			draw_rect(rc, C_UNIT)
			var selected := int(u["id"]) == sel
			draw_rect(rc.grow(2.0), C_GOLD if selected else Color("f5efe0"), false, 4.0 if selected else 2.0)
			var tl := str(letters.get(str(u["type"]), "?"))
			draw_string(font, cp + Vector2(-5, 5), tl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
			var ct := SL.cargo_total(u)
			if ct > 0:
				draw_circle(cp + Vector2(11, -11), 8.0, C_GOLD)
				draw_string(font, cp + Vector2(7, -6), str(ct), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)
			if int(u["edge"]) < 0 and str(u["wait"]) == "tired":
				draw_line(cp + Vector2(-13, 17), cp + Vector2(13, 17), Color("7a4b2a"), 3.0)
		# cursor
		if not s.is_empty():
			var cc := npos(cursor)
			draw_arc(cc, r + 7.0, 0.0, TAU, 28, C_GOLD if has_focus() else Color(C_GOLD, 0.5), 4.0 if has_focus() else 2.0)


var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var sel := -1
var running := false
var speed := 1
var acc := 0.0
var assist := false
var safe_route := false
var log_lines: Array = []
var _body: VBoxContainer
var _map: MapView
var _hud: Label
var _dem: Label
var _fc: Label
var _uinfo: Label
var _status: Label
var _log: Label
var _play_btn: Button
var _speed_btns: Dictionary = {}
var _load_btns: Dictionary = {}
var _unload_btn: Button
var _stop_btn: Button
var _safe_btn: Button
var _unit_btns: Array = []
var _in_play := false
var _result_shown := false
var _help: Control = null


func _ready() -> void:
	Sfx.music("story")
	assist = bool(Save.get_v("hc_assist", false))
	var content := UI.page(self, Loc.t("hc_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


func _clear() -> void:
	_in_play = false
	running = false
	_map = null
	_load_btns.clear()
	_speed_btns.clear()
	_unit_btns.clear()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map_d(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(SL.levels()[i]["id"])


func stars_of(i: int) -> int:
	return int(_map_d("hc_stars").get(_lid(i), 0))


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
	vb.add_child(UI.label(Loc.t("hc_intro"), 22, UI.INK))
	var n := SL.level_count()
	if n == 0:
		vb.add_child(UI.label(Loc.t("hc_empty"), 24, UI.RED))
		return
	var cleared := 0
	var total := 0
	for i in n:
		var st := stars_of(i)
		total += st
		if st >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("hc_progress") % [cleared, n, total], 20, UI.INDIGO))
	if cleared == n:
		vb.add_child(UI.label(Loc.t("hc_all_done"), 22, UI.GREEN))
	var ab := CheckButton.new()
	ab.text = Loc.t("hc_assist")
	ab.button_pressed = assist
	ab.custom_minimum_size = Vector2(0, 56)
	ab.toggled.connect(func(on: bool):
		assist = on
		Save.set_v("hc_assist", on)
		Save.save())
	vb.add_child(ab)
	var first: Button = null
	for i in n:
		var lv: Dictionary = SL.levels()[i]
		var txt: String
		if unlocked(i):
			var st := stars_of(i)
			var tail := Loc.t("hc_level_stars") % st if _map_d("hc_stars").has(_lid(i)) else Loc.t("hc_level_new")
			txt = "%s  (%s)" % [Loc.t("hc_level_btn") % [i + 1, Loc.pick(lv["name"])], tail]
		else:
			txt = Loc.t("hc_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_level(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if first == null and not b.disabled:
			first = b
		if unlocked(i) and (i == n - 1 or not unlocked(i + 1)):
			first = b
	vb.add_child(UI.label(Loc.t("hc_note"), 18, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


# ---- play ----------------------------------------------------------------------------------------

func open_level(i: int) -> void:
	if i < 0 or i >= SL.level_count():
		_show_home()
		return
	li = i
	s = SL.new_game(i)
	s["assist"] = assist
	sel = -1
	acc = 0.0
	speed = 1
	safe_route = false
	log_lines = []
	_result_shown = false
	_build_play()
	if not bool(Save.get_v("hc_seen", false)):
		_show_help()


func _names() -> Array:
	var out: Array = []
	for nd: Dictionary in SL.levels()[li]["nodes"]:
		out.append(Loc.pick(nd))
	return out


func _btn(text: String, cb: Callable, h: float = 56.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _build_play() -> void:
	_clear()
	_in_play = true
	var lv: Dictionary = SL.levels()[li]
	_hud = UI.label("", 22, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_body.add_child(_hud)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_map = MapView.new()
	_map.names = _names()
	for t in SL.UNIT_TYPES:
		_map.letters[t] = Loc.t("hc_ui_" + str(t))
	for g in SL.GOODS:
		_map.goods_i[g] = Loc.t("hc_gi_" + g)
	_map.setup(s)
	_map.node_tapped.connect(func(i: int): _on_node_signal(i))
	_map.unit_tapped.connect(func(uid: int): select_unit(uid))
	row.add_child(_map)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(330, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	sc.add_child(side)
	var clock := HBoxContainer.new()
	clock.add_theme_constant_override("separation", 6)
	side.add_child(clock)
	_play_btn = UI.primary(_btn(Loc.t("hc_play"), func(): toggle_run()))
	clock.add_child(_play_btn)
	for sp in [1, 2]:
		var spv: int = sp
		var sb := _btn("%dx" % spv, func(): set_speed(spv))
		sb.custom_minimum_size = Vector2(64, 56)
		sb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		clock.add_child(sb)
		_speed_btns[spv] = sb
	var stp := _btn(Loc.t("hc_step"), func(): tick())
	stp.custom_minimum_size = Vector2(84, 56)
	stp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clock.add_child(stp)
	_dem = UI.label("", 17, UI.INK)
	side.add_child(_dem)
	_fc = UI.label("", 17, UI.INDIGO)
	side.add_child(_fc)
	_uinfo = UI.label("", 18, UI.GOLD_TEXT)
	side.add_child(_uinfo)
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 6)
	gr.add_theme_constant_override("v_separation", 6)
	side.add_child(gr)
	for g in SL.GOODS:
		var gg: String = g
		var lb := _btn(Loc.t("hc_load") % Loc.t("hc_g_" + gg), func(): do_load(gg))
		gr.add_child(lb)
		_load_btns[gg] = lb
	_unload_btn = _btn(Loc.t("hc_unload"), func(): do_unload())
	gr.add_child(_unload_btn)
	_stop_btn = _btn(Loc.t("hc_stop"), func(): do_stop())
	gr.add_child(_stop_btn)
	_safe_btn = _btn("", func(): toggle_safe())
	side.add_child(_safe_btn)
	_status = UI.label(str(lv["hint"][Loc.lang]), 17, UI.INK)
	side.add_child(_status)
	_log = UI.label("", 16, Color(UI.INK, 0.8))
	side.add_child(_log)
	var ul := UI.label(Loc.t("hc_units_title"), 18, UI.INDIGO)
	side.add_child(ul)
	for u: Dictionary in s["units"]:
		var uid: int = u["id"]
		var ub := _btn("", func(): select_unit(uid), 56.0)
		side.add_child(ub)
		_unit_btns.append(ub)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	side.add_child(hb)
	hb.add_child(_btn(Loc.t("hc_help"), func(): _show_help()))
	var ab := CheckButton.new()
	ab.text = Loc.t("hc_assist")
	ab.button_pressed = assist
	ab.custom_minimum_size = Vector2(0, 56)
	ab.toggled.connect(func(on: bool):
		assist = on
		s["assist"] = on
		Save.set_v("hc_assist", on)
		Save.save())
	hb.add_child(ab)
	side.add_child(UI.label(Loc.t("hc_legend"), 15, Color(UI.INK, 0.7)))
	side.add_child(UI.label(Loc.t("hc_keys"), 15, Color(UI.INK, 0.7)))
	side.add_child(UI.label(Loc.t("hc_game_only"), 15, Color(UI.INK, 0.7)))
	_refresh()
	_map.grab_focus()


func _show_help() -> void:
	if _help != null:
		return
	running = false
	var ov := Control.new()
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(560, 0)
	vb.add_theme_constant_override("separation", 8)
	var pn := UI.panel(vb)
	cc.add_child(pn)
	vb.add_child(UI.label(Loc.t("hc_help_title"), 26, UI.RED))
	var lv: Dictionary = SL.levels()[li] if li >= 0 else {}
	if not lv.is_empty():
		vb.add_child(UI.label(Loc.pick(lv["brief"]), 18, UI.INK))
	vb.add_child(UI.label(Loc.t("hc_help_body"), 18, UI.INK))
	var close_help := func() -> void:
		Save.set_v("hc_seen", true)
		Save.save()
		ov.queue_free()
		_help = null
		if _map:
			_map.grab_focus()
	var ok := UI.primary(UI.button(Loc.t("hc_help_ok"), close_help, Vector2(0, 60)))
	vb.add_child(ok)
	add_child(ov)
	_help = ov
	ok.grab_focus()


# ---- helpers for text -------------------------------------------------------------------------------

func _nm(i: int) -> String:
	return str(_map.names[i]) if _map and i >= 0 and i < _map.names.size() else ""


func unit_label(u: Dictionary) -> String:
	var same := 0
	var rank := 0
	for v: Dictionary in s["units"]:
		if str(v["type"]) == str(u["type"]):
			same += 1
			if int(v["id"]) <= int(u["id"]):
				rank += 1
	return "%s %d" % [Loc.t("hc_u_" + str(u["type"])), rank] if same > 1 else Loc.t("hc_u_" + str(u["type"]))


func cargo_text(u: Dictionary) -> String:
	var parts: Array = []
	for g in SL.GOODS:
		var n := int((u["cargo"] as Dictionary).get(g, 0))
		if n > 0:
			parts.append("%s %d" % [Loc.t("hc_g_" + g), n])
	return ", ".join(parts) if not parts.is_empty() else Loc.t("hc_empty_cargo")


func _unit_line(u: Dictionary) -> String:
	var where := ""
	if int(u["edge"]) >= 0:
		where = Loc.t("hc_to") % _nm(int(u["to"]))
	else:
		where = Loc.t("hc_at") % _nm(int(u["node"]))
		if not (u["path"] as Array).is_empty():
			var e: int = (u["path"] as Array)[0]
			where += " > " + _nm(SL.other_end(s, e, int(u["node"])))
		if str(u["wait"]) != "":
			where += " (" + Loc.t("hc_wait_" + str(u["wait"])) + ")"
	var stam := "" if SL.unit_stam_max(u) > 50 else "  " + Loc.t("hc_stam") % [int(u["stam"]), SL.unit_stam_max(u)]
	return "%s | %s | %s%s" % [unit_label(u), cargo_text(u), where, stam]


func next_deadline() -> int:
	var best := -1
	for d: Dictionary in s["dem"]:
		if int(d["got"]) < int(d["n"]) and int(d["by"]) >= int(s["day"]) and (best < 0 or int(d["by"]) < best):
			best = int(d["by"])
	return best


func _refresh() -> void:
	if s.is_empty() or _map == null:
		return
	var lv: Dictionary = SL.levels()[li]
	var day := int(s["day"])
	var weather := Loc.t("hc_rain") if SL.is_rain(s, day) else Loc.t("hc_clear")
	var nd := next_deadline()
	var dl := (Loc.t("hc_deadline") % [nd, nd - day]) if nd >= 0 else Loc.t("hc_no_deadline")
	_hud.text = "%s - %s | %s | %s" % [Loc.pick(lv["name"]), Loc.t("hc_day") % [day, int(s["limit"])], weather, dl]
	var dl_lines: Array = []
	for d: Dictionary in s["dem"]:
		dl_lines.append(Loc.t("hc_dem_line") % [_nm(int(d["node"])), Loc.t("hc_g_" + str(d["good"])), int(d["got"]), int(d["n"]), int(d["by"])])
	_dem.text = Loc.t("hc_score_now") % [SL.score(s), SL.max_points(s), SL.star_need(s, 0)] + "\n" + "\n".join(PackedStringArray(dl_lines))
	var fc := SL.forecast(s, day + 1)
	var parts: Array = [Loc.t("hc_fc_rain") if bool(fc["rain"]) else Loc.t("hc_fc_clear")]
	for e: int in fc["haz"]:
		var ed: Dictionary = s["edges"][e]
		parts.append(Loc.t("hc_fc_haz") % [_nm(int(ed["a"])), _nm(int(ed["b"]))])
	_fc.text = Loc.t("hc_fc") + " " + "; ".join(PackedStringArray(parts))
	_map.s = s
	_map.sel = sel
	_map.frac = 0.0 if not running else clampf(acc / _day_sec(), 0.0, 1.0)
	var here_stock := {}
	if sel >= 0:
		var u: Dictionary = s["units"][sel]
		_uinfo.text = Loc.t("hc_selected") % _unit_line(u)
		if int(u["edge"]) < 0:
			here_stock = (s["nodes"][int(u["node"])] as Dictionary)["stock"]
	else:
		_uinfo.text = Loc.t("hc_select_none")
	var can_edit := sel >= 0 and int((s["units"][sel] as Dictionary)["edge"]) < 0 and not bool(s["finished"])
	for g in SL.GOODS:
		(_load_btns[g] as Button).disabled = not (can_edit and int(here_stock.get(g, 0)) > 0)
		(_load_btns[g] as Button).visible = true
	_unload_btn.disabled = not (can_edit and SL.cargo_total(s["units"][sel]) > 0)
	_stop_btn.disabled = sel < 0 or (s["units"][sel] as Dictionary)["path"].is_empty()
	_safe_btn.text = Loc.t("hc_safe_on") if safe_route else Loc.t("hc_safe_off")
	_play_btn.text = Loc.t("hc_pause") if running else Loc.t("hc_play")
	for sp in _speed_btns:
		(_speed_btns[sp] as Button).modulate = Color(1.0, 0.85, 0.35) if sp == speed else Color.WHITE
	for k in _unit_btns.size():
		var ub: Button = _unit_btns[k]
		ub.text = _unit_line(s["units"][k])
		ub.modulate = Color(1.0, 0.85, 0.35) if k == sel else Color.WHITE
	_log.text = "\n".join(PackedStringArray(log_lines.slice(maxi(0, log_lines.size() - 3))))
	_map.preview = []
	_map.queue_redraw()


func _day_sec() -> float:
	return DAY_SEC_ASSIST if assist else DAY_SEC


func _say(t: String) -> void:
	if _status:
		_status.text = t


# ---- actions (also called by tests) ------------------------------------------------------------------

func select_unit(uid: int) -> bool:
	if s.is_empty() or uid < 0 or uid >= (s["units"] as Array).size():
		return false
	sel = uid if sel != uid else -1
	Sfx.play("click")
	_refresh()
	return sel == uid


func _units_at(node: int) -> Array:
	var out: Array = []
	for u: Dictionary in s["units"]:
		if int(u["edge"]) < 0 and int(u["node"]) == node:
			out.append(int(u["id"]))
	return out


func _on_node_signal(i: int) -> void:
	if i < 0:
		_cursor_preview(-1 - i)
	else:
		tap_node(i)


## Keyboard / gamepad cursor moved: preview the path of the selected unit to that node.
func _cursor_preview(i: int) -> void:
	if sel < 0 or s.is_empty():
		return
	var u: Dictionary = s["units"][sel]
	_map.preview = SL.path_for(s, u, i, safe_route)
	_map.queue_redraw()


## Tap on a node: with no unit selected pick a unit standing there; with one selected send it there.
## Returns "" or a refusal code.
func tap_node(i: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	if sel < 0:
		var here := _units_at(i)
		if here.is_empty():
			_say(Loc.t("hc_err_nounit"))
			return "nounit"
		select_unit(int(here[0]))
		return ""
	var u: Dictionary = s["units"][sel]
	if int(u["edge"]) < 0 and int(u["node"]) == i:
		var here2 := _units_at(i)
		var at := here2.find(sel)
		if here2.size() > 1:
			sel = int(here2[(at + 1) % here2.size()])
			_refresh()
			return ""
		return "here"
	var why := SL.go(s, sel, i, safe_route)
	if why != "":
		_say(Loc.t("hc_err_" + why))
		Sfx.play("bad")
		return why
	Sfx.play("click")
	_say(Loc.t("hc_ok_go") % [unit_label(u), _nm(i)])
	_map.preview = (u["path"] as Array).duplicate()
	_refresh()
	return ""


func do_load(good: String) -> String:
	if sel < 0:
		return "unit"
	var why := SL.load_cargo(s, sel, good)
	if why != "":
		_say(Loc.t("hc_err_" + why))
		Sfx.play("bad")
	else:
		Sfx.play("good")
		_say(Loc.t("hc_ok_load") % cargo_text(s["units"][sel]))
	_refresh()
	return why


func do_unload() -> String:
	if sel < 0:
		return "unit"
	var why := SL.unload(s, sel)
	if why != "":
		_say(Loc.t("hc_err_" + why))
		Sfx.play("bad")
	else:
		Sfx.play("good")
		_say(Loc.t("hc_ok_unload"))
	_refresh()
	return why


func do_stop() -> void:
	if sel >= 0 and not s.is_empty():
		SL.stop(s, sel)
		_say(Loc.t("hc_ok_stop"))
		_refresh()


func toggle_safe() -> void:
	safe_route = not safe_route
	_refresh()


func toggle_run() -> void:
	if s.is_empty() or _result_shown or bool(s["finished"]):
		return
	running = not running
	acc = 0.0
	_refresh()


func set_speed(v: int) -> void:
	speed = v
	_refresh()


func _process(delta: float) -> void:
	if not running or s.is_empty() or _result_shown or not _in_play:
		return
	acc += delta * float(speed)
	var ds := _day_sec()
	if acc >= ds:
		acc -= ds
		tick()
	elif _map:
		_map.frac = acc / ds
		_map.queue_redraw()


## One day passes (the clock calls this; the "+1 day" button too).
func tick() -> Dictionary:
	if s.is_empty() or _result_shown or bool(s["finished"]):
		return {}
	var rep := SL.step(s)
	for ev: Array in rep["events"]:
		match str(ev[0]):
			"arrive":
				if int(ev[2]) > 0:
					log_lines.append(Loc.t("hc_ev_deliver") % [unit_label(s["units"][int(ev[1])]), int(ev[2])])
					Sfx.play("good")
			"hazard":
				log_lines.append(Loc.t("hc_ev_hazard") % [unit_label(s["units"][int(ev[1])]), int(ev[2])])
				Sfx.play("bad")
			"seized":
				log_lines.append(Loc.t("hc_ev_seized") % [_nm(int(ev[1])), int(ev[2])])
				Sfx.play("bad")
			"drop":
				log_lines.append(Loc.t("hc_ev_drop") % [_nm(int(ev[1])), Loc.t("hc_g_" + str(ev[2]))])
	acc = 0.0 if not running else acc
	if bool(s["finished"]):
		running = false
		_finish()
		return rep
	_refresh()
	return rep


func _finish() -> void:
	var sc := SL.score(s)
	var st := SL.stars(s)
	var id := _lid(li)
	var stars_d: Dictionary = _map_d("hc_stars").duplicate()
	var best_d: Dictionary = _map_d("hc_best").duplicate()
	if int(stars_d.get(id, -1)) < st:
		stars_d[id] = st
	if int(best_d.get(id, -1)) < sc:
		best_d[id] = sc
	Save.set_v("hc_stars", stars_d)
	Save.set_v("hc_best", best_d)
	Save.set_v("hc_runs", int(Save.get_v("hc_runs", 0)) + 1)
	Save.save()
	_show_result(sc, st)


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("hc_label_true") + "[/color]"
		"legend": return "[color=#2b3a67]" + Loc.t("hc_label_legend") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("hc_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("hc_label_game") + "[/color]"


func _show_result(sc: int, st: int) -> void:
	_result_shown = true
	_clear()
	var lv: Dictionary = SL.levels()[li]
	var sv := ScrollContainer.new()
	sv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sv)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sv.add_child(vb)
	Sfx.play("win" if st >= 1 else "lose")
	vb.add_child(UI.label(Loc.t("hc_result_win") if st >= 1 else Loc.t("hc_result_lose"), 32, UI.GREEN if st >= 1 else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("hc_result_stars") % st, 28, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("hc_result_score") % [sc, SL.max_points(s), SL.star_need(s, 0), SL.star_need(s, 1), SL.star_need(s, 2), int(s["lost"])], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var facts := SL.facts()
	var fi := int(lv.get("fact", li))
	if fi < facts.size():
		var f: Dictionary = facts[fi]
		var fb := VBoxContainer.new()
		fb.add_theme_constant_override("separation", 6)
		fb.add_child(UI.label(Loc.t("hc_fact_title"), 22, UI.INDIGO))
		fb.add_child(UI.rich(_label_text(str(f["label"])), 20))
		fb.add_child(UI.label(Loc.pick(f), 20, UI.INK))
		if Loc.bilingual:
			fb.add_child(UI.label(Loc.pick(f, Loc.other()), 17, Color(UI.INK, 0.65)))
		fb.add_child(UI.label(Loc.t("hc_sources") % "; ".join(PackedStringArray(f["sources"])), 15, Color(UI.INK, 0.7)))
		var pn := UI.panel(fb)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(pn)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var focus_btn: Button = null
	if st >= 1 and li + 1 < SL.level_count():
		var nb := UI.primary(UI.button(Loc.t("hc_next"), func(): open_level(li + 1), Vector2(220, 60)))
		hb.add_child(nb)
		focus_btn = nb
	var rb := UI.button(Loc.t("hc_retry"), func(): open_level(li), Vector2(220, 60))
	hb.add_child(rb)
	hb.add_child(UI.button(Loc.t("hc_levels"), func(): _show_home(), Vector2(220, 60)))
	vb.add_child(UI.label(Loc.t("hc_game_only"), 15, Color(UI.INK, 0.7)))
	(focus_btn if focus_btn else rb).grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty() or _help != null:
		return
	var k := (e as InputEventKey).keycode
	var used := true
	if k == KEY_SPACE:
		toggle_run()
	elif k == KEY_1 or k == KEY_KP_1:
		set_speed(1)
	elif k == KEY_2 or k == KEY_KP_2:
		set_speed(2)
	elif k == KEY_N:
		tick()
	elif k == KEY_E or k == KEY_Q:
		var n: int = (s["units"] as Array).size()
		var step := 1 if k == KEY_E else -1
		sel = (sel + step + n) % n if sel >= 0 else 0
		_refresh()
	elif k == KEY_L:
		for g in SL.GOODS:
			if sel >= 0 and not (_load_btns[g] as Button).disabled:
				do_load(g)
				break
	elif k == KEY_U:
		do_unload()
	elif k == KEY_X:
		do_stop()
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


## Platform: nothing animates unless the days are running (see Platform.screen_busy).
func platform_idle() -> bool:
	return not running or s.is_empty() or _result_shown or not _in_play
