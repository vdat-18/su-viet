extends Control
## "Bay binh" (Battle Formation): a small turn-based tactics puzzle on a 7x5 grid, 8 historic battles.
## Logic: src/core/tactics_grid_logic.gd. Data: src/data/tactics_grid.json (AI draft, needs a teacher's review).
## Flow: battle list (+ Easy/Normal) -> briefing -> play (tap a unit, tap a blue cell to move, tap a red cell
## to attack; the enemy answers) -> result with stars, score, and a short "You just learned" card.
## The board is one Control drawn with _draw only when something changes (no timers, no _process).
## Keys: arrows move the cursor, Enter/Space tap, E end turn, U undo, H hint, R replay.
## Save: tg_stars {level id: best stars; id + "_e" for Easy}, tg_best {same keys: best score}, tg_easy (last
## difficulty), tg_runs.
## Args: back (scene to return to, default "explore"), level (int, open that battle), easy (bool).

const TG := preload("res://src/core/tactics_grid_logic.gd")

const C_PLAIN := Color("dcc89a")
const C_FOREST := Color("78a24f")
const C_HILL := Color("c4a468")
const C_SWAMP := Color("8d9a6e")
const C_WATER := Color("4f8bbd")
const C_WALL := Color("8a8478")
const C_MINE := Color("2b3a67")
const C_FOE := Color("b8321f")
const C_INK := Color("3a2a14")
const MAX_UNDO := 3


## The drawn, tappable grid. Emits cell_chosen(index) on tap / Enter.
class Board extends Control:
	signal cell_chosen(i: int)
	var g: RefCounted = null          # the logic object (terrain)
	var st: Dictionary = {}
	var max_hp: Array = []
	var cursor := 17
	var sel := -1
	var moves: PackedInt32Array = PackedInt32Array()   # cells the selected unit can walk to
	var targets: Array[int] = []                       # cells of enemies it can hit now
	var hits: Dictionary = {}                          # cell -> damage text shown this round
	var trails: Array = []                             # [from cell, to cell] of enemy moves this round
	var hint: Dictionary = {}                          # {"unit": cell, "to": cell, "target": cell}

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(300, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func geom() -> Dictionary:
		var cs := minf(size.x / TG.W, size.y / TG.H)
		return {"cs": cs, "org": Vector2((size.x - cs * TG.W) / 2.0, (size.y - cs * TG.H) / 2.0)}

	func cell_at(p: Vector2) -> int:
		var gm := geom()
		var rel: Vector2 = (p - (gm["org"] as Vector2)) / float(gm["cs"])
		var x := int(floor(rel.x))
		var y := int(floor(rel.y))
		if rel.x < 0 or rel.y < 0 or x >= TG.W or y >= TG.H:
			return -1
		return y * TG.W + x

	func _gui_input(e: InputEvent) -> void:
		if g == null:
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := cell_at(e.position)
			if i >= 0:
				cursor = i
				queue_redraw()
				cell_chosen.emit(i)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var nx := cursor % TG.W
			var ny := cursor / TG.W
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
			if nx >= 0 and ny >= 0 and nx < TG.W and ny < TG.H:
				cursor = ny * TG.W + nx
				queue_redraw()
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _terrain(r: Rect2, cs: float, k: String, high_tide: bool) -> void:
		var col := C_PLAIN
		match k:
			"F": col = C_FOREST
			"H": col = C_HILL
			"S": col = C_SWAMP
			"W", "P", "D": col = C_WATER
			"X": col = C_WALL
		draw_rect(r, col)
		var p := r.position
		match k:
			"F":
				for j in 2:
					var cx := p.x + cs * (0.32 + 0.38 * j)
					draw_colored_polygon(PackedVector2Array([Vector2(cx - cs * 0.2, p.y + cs * 0.62), Vector2(cx + cs * 0.2, p.y + cs * 0.62), Vector2(cx, p.y + cs * 0.2)]), Color("3d6b2a"))
					draw_line(Vector2(cx, p.y + cs * 0.62), Vector2(cx, p.y + cs * 0.78), Color("5a3b1e"), 3.0)
			"H":
				draw_colored_polygon(PackedVector2Array([Vector2(p.x + cs * 0.12, p.y + cs * 0.8), Vector2(p.x + cs * 0.5, p.y + cs * 0.3), Vector2(p.x + cs * 0.88, p.y + cs * 0.8)]), Color("9c7c45"))
				draw_line(Vector2(p.x + cs * 0.12, p.y + cs * 0.8), Vector2(p.x + cs * 0.88, p.y + cs * 0.8), Color("6e5328"), 2.0)
			"S":
				for j in 3:
					var yy := p.y + cs * (0.3 + 0.2 * j)
					draw_line(Vector2(p.x + cs * 0.15, yy), Vector2(p.x + cs * 0.45, yy), Color("56633f"), 2.0)
					draw_line(Vector2(p.x + cs * 0.55, yy + cs * 0.08), Vector2(p.x + cs * 0.85, yy + cs * 0.08), Color("56633f"), 2.0)
				draw_circle(p + Vector2(cs * 0.75, cs * 0.25), cs * 0.05, Color("56633f"))
			"W", "P", "D":
				for j in 2:
					var yy := p.y + cs * (0.3 + 0.35 * j)
					draw_line(Vector2(p.x + cs * 0.15, yy), Vector2(p.x + cs * 0.4, yy - cs * 0.06), Color(1, 1, 1, 0.5), 2.0)
					draw_line(Vector2(p.x + cs * 0.4, yy - cs * 0.06), Vector2(p.x + cs * 0.65, yy), Color(1, 1, 1, 0.5), 2.0)
				if k == "P":
					var a := 0.4 if high_tide else 1.0
					for j in 3:
						var xx := p.x + cs * (0.25 + 0.25 * j)
						draw_line(Vector2(xx, p.y + cs * 0.3), Vector2(xx, p.y + cs * 0.85), Color(0.28, 0.17, 0.08, a), 4.0)
						draw_colored_polygon(PackedVector2Array([Vector2(xx - 3, p.y + cs * 0.3), Vector2(xx + 3, p.y + cs * 0.3), Vector2(xx, p.y + cs * 0.2)]), Color(0.28, 0.17, 0.08, a))
				elif k == "D":
					for j in 3:
						draw_circle(p + Vector2(cs * (0.25 + 0.25 * j), cs * 0.5), cs * 0.07, Color("d8cfa8"))
			"X":
				draw_line(p + Vector2(0, cs * 0.5), p + Vector2(cs, cs * 0.5), Color("5d584e"), 2.0)
				draw_line(p + Vector2(cs * 0.5, 0), p + Vector2(cs * 0.5, cs * 0.5), Color("5d584e"), 2.0)
				draw_line(p + Vector2(cs * 0.25, cs * 0.5), p + Vector2(cs * 0.25, cs), Color("5d584e"), 2.0)
				draw_line(p + Vector2(cs * 0.75, cs * 0.5), p + Vector2(cs * 0.75, cs), Color("5d584e"), 2.0)

	func _unit(u: PackedInt32Array, r: Rect2, cs: float, font: Font, hp0: int) -> void:
		var c := r.get_center()
		var mine := u[TG.TEAM] == 0
		var dim := mine and u[TG.ACTED] == 1
		var col := C_MINE if mine else C_FOE
		if dim:
			col = Color(col, 0.55)
		var rad := cs * 0.33
		if mine:
			draw_circle(c, rad + 2.0, Color(1, 1, 1, 0.9))
			draw_circle(c, rad, col)
		else:
			var sq := Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0)
			draw_rect(sq.grow(2.0), Color(1, 1, 1, 0.9))
			draw_rect(sq, col)
		var fsz := int(clampf(cs * 0.34, 12.0, 30.0))
		var tch := str(Loc.t("tg_l_" + TG.TYPES[u[TG.TYPE]]))
		draw_string(font, Vector2(r.position.x, c.y + fsz * 0.36), tch, HORIZONTAL_ALIGNMENT_CENTER, cs, fsz, Color.WHITE)
		if u[TG.GEN] == 1:   # crown
			var cy := r.position.y + cs * 0.06
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - cs * 0.16, cy + cs * 0.15), Vector2(c.x - cs * 0.16, cy + cs * 0.02), Vector2(c.x - cs * 0.08, cy + cs * 0.1), Vector2(c.x, cy), Vector2(c.x + cs * 0.08, cy + cs * 0.1), Vector2(c.x + cs * 0.16, cy + cs * 0.02), Vector2(c.x + cs * 0.16, cy + cs * 0.15)]), Color("e0a91c"))
		# health pips
		var n := maxi(hp0, u[TG.HP])
		var pw := cs * 0.1
		var x0 := c.x - (n * pw * 1.3) / 2.0
		var py := r.end.y - cs * 0.14
		for k in n:
			var pr := Rect2(Vector2(x0 + k * pw * 1.3, py), Vector2(pw, pw))
			if k < u[TG.HP]:
				draw_rect(pr, Color("e8d34a"))
			draw_rect(pr, C_INK, false, 1.0)
		if u[TG.SLEEP] == 1:
			draw_string(font, r.position + Vector2(cs * 0.62, cs * 0.28), "Zz", HORIZONTAL_ALIGNMENT_LEFT, -1, int(clampf(cs * 0.24, 10.0, 20.0)), C_INK)
		if u[TG.STUCK] == 1:
			draw_string(font, r.position + Vector2(cs * 0.04, cs * 0.3), "~~", HORIZONTAL_ALIGNMENT_LEFT, -1, int(clampf(cs * 0.24, 10.0, 20.0)), C_INK)
		if dim:
			draw_line(r.position + Vector2(cs * 0.7, cs * 0.2), r.position + Vector2(cs * 0.78, cs * 0.28), Color("2f6b2f"), 3.0)
			draw_line(r.position + Vector2(cs * 0.78, cs * 0.28), r.position + Vector2(cs * 0.92, cs * 0.1), Color("2f6b2f"), 3.0)

	func _star(c: Vector2, rad: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var ang := -PI / 2.0 + k * PI / 5.0
			var rr := rad if k % 2 == 0 else rad * 0.45
			pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		if g == null or st.is_empty():
			return
		var gm := geom()
		var cs: float = gm["cs"]
		var org: Vector2 = gm["org"]
		var font := ThemeDB.fallback_font
		var high: bool = g.tide_at(int(st["turn"])) == "H"
		for i in TG.N:
			var r := Rect2(org + Vector2(i % TG.W, i / TG.W) * cs, Vector2(cs, cs))
			_terrain(r, cs, g.tc(i), high)
			draw_rect(r, Color(0.2, 0.12, 0.05, 0.35), false, 1.0)
			if g.goals.has(i):
				draw_line(r.position + Vector2(cs * 0.3, cs * 0.18), r.position + Vector2(cs * 0.3, cs * 0.85), C_INK, 3.0)
				draw_colored_polygon(PackedVector2Array([r.position + Vector2(cs * 0.3, cs * 0.18), r.position + Vector2(cs * 0.82, cs * 0.34), r.position + Vector2(cs * 0.3, cs * 0.5)]), Color("d63b2a"))
			if g.camps.has(i):
				draw_colored_polygon(PackedVector2Array([r.position + Vector2(cs * 0.15, cs * 0.82), r.position + Vector2(cs * 0.5, cs * 0.2), r.position + Vector2(cs * 0.85, cs * 0.82)]), Color("f1e3b8"))
				draw_polyline(PackedVector2Array([r.position + Vector2(cs * 0.15, cs * 0.82), r.position + Vector2(cs * 0.5, cs * 0.2), r.position + Vector2(cs * 0.85, cs * 0.82), r.position + Vector2(cs * 0.15, cs * 0.82)]), C_INK, 2.0)
		# move / attack highlights
		for i in TG.N:
			if i < moves.size() and moves[i] < TG.INF and i != _cell_of(sel):
				var r := Rect2(org + Vector2(i % TG.W, i / TG.W) * cs, Vector2(cs, cs))
				draw_rect(r.grow(-1.0), Color(0.15, 0.45, 0.95, 0.28))
				draw_circle(r.get_center(), cs * 0.09, Color(0.1, 0.3, 0.8))
		for i in trails:
			var a: Vector2 = org + (Vector2(int(i[0]) % TG.W, int(i[0]) / TG.W) + Vector2(0.5, 0.5)) * cs
			var b: Vector2 = org + (Vector2(int(i[1]) % TG.W, int(i[1]) / TG.W) + Vector2(0.5, 0.5)) * cs
			draw_line(a, b, Color(C_FOE, 0.5), 3.0)
			draw_circle(a, cs * 0.07, Color(C_FOE, 0.5))
		for k in (st["u"] as Array).size():
			var u: PackedInt32Array = st["u"][k]
			if u[TG.HP] > 0:
				var r := Rect2(org + Vector2(u[TG.X], u[TG.Y]) * cs, Vector2(cs, cs))
				_unit(u, r, cs, font, int(max_hp[k]) if k < max_hp.size() else u[TG.HP])
		for t in targets:
			var u: PackedInt32Array = st["u"][t]
			var r := Rect2(org + Vector2(u[TG.X], u[TG.Y]) * cs, Vector2(cs, cs))
			draw_rect(r.grow(-1.0), Color(0.9, 0.1, 0.1, 0.18))
			draw_rect(r.grow(-3.0), Color(0.85, 0.05, 0.05), false, 3.0)
			var c := r.get_center()
			draw_line(c + Vector2(-cs * 0.38, 0), c + Vector2(-cs * 0.2, 0), Color(0.85, 0.05, 0.05), 3.0)
			draw_line(c + Vector2(cs * 0.2, 0), c + Vector2(cs * 0.38, 0), Color(0.85, 0.05, 0.05), 3.0)
			draw_line(c + Vector2(0, -cs * 0.38), c + Vector2(0, -cs * 0.2), Color(0.85, 0.05, 0.05), 3.0)
			draw_line(c + Vector2(0, cs * 0.2), c + Vector2(0, cs * 0.38), Color(0.85, 0.05, 0.05), 3.0)
		if sel >= 0:
			var su: PackedInt32Array = st["u"][sel]
			var sr := Rect2(org + Vector2(su[TG.X], su[TG.Y]) * cs, Vector2(cs, cs))
			draw_rect(sr.grow(-1.0), Color("e0a91c"), false, 4.0)
		if not hint.is_empty():
			var gc := Color("1f8a3b")
			var from_c: int = hint["unit"]
			var to_c: int = hint["to"]
			var fr := Rect2(org + Vector2(from_c % TG.W, from_c / TG.W) * cs, Vector2(cs, cs))
			draw_rect(fr.grow(-2.0), gc, false, 3.0)
			if to_c != from_c:
				draw_line(fr.get_center(), org + (Vector2(to_c % TG.W, to_c / TG.W) + Vector2(0.5, 0.5)) * cs, Color(gc, 0.8), 3.0)
			_star(org + (Vector2(to_c % TG.W, to_c / TG.W) + Vector2(0.5, 0.5)) * cs + Vector2(0, -cs * 0.28), cs * 0.17, Color("f0b81c"))
			if int(hint.get("target", -1)) >= 0:
				var tc_c: int = hint["target"]
				var tr := Rect2(org + Vector2(tc_c % TG.W, tc_c / TG.W) * cs, Vector2(cs, cs))
				draw_line(tr.position + tr.size * 0.2, tr.end - tr.size * 0.2, gc, 4.0)
				draw_line(Vector2(tr.end.x - tr.size.x * 0.2, tr.position.y + tr.size.y * 0.2), Vector2(tr.position.x + tr.size.x * 0.2, tr.end.y - tr.size.y * 0.2), gc, 4.0)
		for k: int in hits:
			var r := Rect2(org + Vector2(k % TG.W, k / TG.W) * cs, Vector2(cs, cs))
			var fs := int(clampf(cs * 0.36, 14.0, 32.0))
			draw_string_outline(font, r.position + Vector2(cs * 0.08, cs * 0.9), str(hits[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color.WHITE)
			draw_string(font, r.position + Vector2(cs * 0.08, cs * 0.9), str(hits[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("c01010"))
		var cr := Rect2(org + Vector2(cursor % TG.W, cursor / TG.W) * cs, Vector2(cs, cs))
		draw_rect(cr.grow(-1.5), Color("d9a12b") if has_focus() else Color(0.85, 0.65, 0.17, 0.5), false, 3.0 if has_focus() else 1.5)

	func _cell_of(u_i: int) -> int:
		if u_i < 0 or st.is_empty():
			return -1
		var u: PackedInt32Array = st["u"][u_i]
		return TG.idx(u[TG.X], u[TG.Y])



var args: Dictionary = {}
var g: RefCounted = null
var s: Dictionary = {}
var li := -1
var easy := false
var sel := -1
var hist: Array = []              # state at the start of each of the player's turns (last = current turn)
var undo_left := MAX_UNDO
var hp0: Array = []
var last_result: Dictionary = {}
var _body: VBoxContainer
var _board: Board
var _status: Label
var _info: Label
var _goal: Label
var _tide: Label
var _undo_btn: Button
var _end_btn: Button
var _in_play := false
var _result_shown := false


func _ready() -> void:
	Sfx.music("story")
	easy = bool(args.get("easy", Save.get_v("tg_easy", false)))
	var content := UI.page(self, Loc.t("tg_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	if args.has("level"):
		start_level(int(args["level"]), easy)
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
	return str(TG.levels()[i]["id"])


func _key(i: int, e: bool) -> String:
	return _lid(i) + ("_e" if e else "")


func stars_of(i: int, e: bool = false) -> int:
	return int(_map("tg_stars").get(_key(i, e), 0))


func unlocked(i: int) -> bool:
	return i == 0 or maxi(stars_of(i - 1, false), stars_of(i - 1, true)) >= 1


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
	vb.add_child(UI.label(Loc.t("tg_intro"), 21, UI.INK))
	var n: int = TG.level_count()
	if n == 0:
		vb.add_child(UI.label(Loc.t("tg_empty"), 24, UI.RED))
		return
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 10)
	vb.add_child(mh)
	var ml := UI.label(Loc.t("tg_mode"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	ml.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(ml)
	var be := UI.button(Loc.t("tg_easy"), func(): _set_easy(true), Vector2(130, 56))
	var bn := UI.button(Loc.t("tg_normal"), func(): _set_easy(false), Vector2(130, 56))
	UI.primary(be if easy else bn)
	mh.add_child(be)
	mh.add_child(bn)
	vb.add_child(UI.label(Loc.t("tg_mode_easy_note") if easy else Loc.t("tg_mode_normal_note"), 17, Color(UI.INK, 0.75)))
	var cleared := 0
	var total := 0
	for i in n:
		var best := maxi(stars_of(i, false), stars_of(i, true))
		total += best
		if best >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("tg_progress") % [cleared, n, total], 20, UI.INDIGO))
	if cleared == n:
		vb.add_child(UI.label(Loc.t("tg_all_done"), 21, UI.GREEN))
	var first: Button = null
	for i in n:
		var lv: Dictionary = TG.levels()[i]
		var txt: String
		if unlocked(i):
			var key := _key(i, easy)
			var tail := Loc.t("tg_level_stars") % stars_of(i, easy) if _map("tg_stars").has(key) else Loc.t("tg_level_new")
			txt = "%s  (%s)" % [Loc.t("tg_level_btn") % [i + 1, Loc.pick(lv["name"])], tail]
		else:
			txt = Loc.t("tg_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_level(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if unlocked(i) and (first == null or not unlocked(i + 1) or i == n - 1):
			first = b
	vb.add_child(UI.label(Loc.t("tg_note"), 17, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


func _set_easy(e: bool) -> void:
	easy = e
	Save.set_v("tg_easy", e)
	Save.save()
	_show_home()


# ---- briefing -------------------------------------------------------------------------------------

func open_level(i: int) -> void:
	if i < 0 or i >= TG.level_count():
		_show_home()
		return
	_clear()
	var lv: Dictionary = TG.levels()[i]
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label("%s · %s" % [Loc.pick(lv["year"]), Loc.pick(lv["name"])], 30, UI.RED))
	vb.add_child(UI.label(Loc.pick(lv["intro"]), 21, UI.INK))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(lv["intro"], Loc.other()), 17, Color(UI.INK, 0.65)))
	var tb := VBoxContainer.new()
	tb.add_theme_constant_override("separation", 6)
	tb.add_child(UI.label(Loc.t("tg_tip_title"), 21, UI.INDIGO))
	tb.add_child(UI.label(Loc.pick(lv["tip"]), 20, UI.INK))
	tb.add_child(UI.label(Loc.t("tg_goal_" + str(lv["objective"])), 20, UI.GREEN))
	vb.add_child(UI.panel(tb))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var go := UI.primary(UI.button(Loc.t("tg_start"), func(): start_level(i, easy), Vector2(220, 60)))
	hb.add_child(go)
	hb.add_child(UI.button(Loc.t("tg_levels"), func(): _show_home(), Vector2(220, 60)))
	go.grab_focus()


# ---- play -----------------------------------------------------------------------------------------

func start_level(i: int, easy_mode: bool) -> void:
	if i < 0 or i >= TG.level_count():
		_show_home()
		return
	li = i
	easy = easy_mode
	g = TG.new(TG.levels()[i], easy)
	s = g.new_state()
	hp0 = []
	for u: PackedInt32Array in s["u"]:
		hp0.append(u[TG.HP])
	hist = [s.duplicate(true)]
	undo_left = MAX_UNDO
	sel = -1
	_result_shown = false
	last_result = {}
	_build_play()
	_status.text = Loc.t("tg_status_start")
	_refresh()


func _build_play() -> void:
	_clear()
	_in_play = true
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_board = Board.new()
	_board.g = g
	_board.cell_chosen.connect(func(c: int): tap_cell(c))
	row.add_child(_board)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	sc.add_child(side)
	_info = UI.label("", 22, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true)
	side.add_child(_info)
	_goal = UI.label("", 18, UI.INDIGO)
	side.add_child(_goal)
	_tide = UI.label("", 18, Color("1f5f8f"))
	side.add_child(_tide)
	_status = UI.label("", 19, UI.INK)
	side.add_child(_status)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	side.add_child(grid)
	_end_btn = UI.primary(UI.button(Loc.t("tg_end"), func(): end_turn_ui(), Vector2(0, 56)))
	_undo_btn = UI.button("", func(): undo(), Vector2(0, 56))
	var hint_btn := UI.button(Loc.t("tg_hint"), func(): show_hint(), Vector2(0, 56))
	var re_btn := UI.button(Loc.t("tg_restart"), func(): start_level(li, easy), Vector2(0, 56))
	for b: Button in [_end_btn, _undo_btn, hint_btn, re_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(b)
	side.add_child(UI.label(Loc.t("tg_legend"), 15, Color(UI.INK, 0.75)))
	side.add_child(UI.label(Loc.t("tg_help_title") + ": " + Loc.t("tg_help"), 15, Color(UI.INK, 0.75)))
	side.add_child(UI.label(Loc.t("tg_keys"), 15, Color(UI.INK, 0.6)))
	_board.grab_focus()


func _unit_name(u: PackedInt32Array) -> String:
	return Loc.t("tg_u_" + TG.TYPES[u[TG.TYPE]])


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var lv: Dictionary = TG.levels()[li]
	_info.text = "%s\n%s" % [Loc.pick(lv["name"]), Loc.t("tg_turn") % [mini(int(s["turn"]), g.limit), g.limit]]
	_goal.text = Loc.t("tg_goal_" + g.objective)
	if g.tide != "":
		var now: String = g.tide_at(int(s["turn"]))
		var nxt: String = g.tide_at(int(s["turn"]) + 1)
		var tx: String = Loc.t("tg_tide_" + now)
		if now == "H" and nxt == "L":
			tx += " " + Loc.t("tg_tide_next_L")
		_tide.text = tx
		_tide.visible = true
	else:
		_tide.visible = false
	_undo_btn.text = Loc.t("tg_undo") % undo_left
	_undo_btn.disabled = undo_left <= 0 or hist.size() <= 1 and g.signature(s) == g.signature(hist[0])
	_board.st = s
	_board.max_hp = hp0
	_board.sel = sel
	if sel >= 0:
		var u: PackedInt32Array = s["u"][sel]
		_board.moves = g.reach(s, sel) if u[TG.MOVED] == 0 else PackedInt32Array()
		var tg: Array[int] = g.targets_from(s, sel, TG.idx(u[TG.X], u[TG.Y]))
		_board.targets = []
		for t in tg:
			_board.targets.append(t)
	else:
		_board.moves = PackedInt32Array()
		_board.targets = []
	_board.queue_redraw()


## Handle a tap on cell c. Returns a short code (used by tests): "select", "move", "attack", "wait", ...
func tap_cell(c: int) -> String:
	if s.is_empty() or _result_shown or not _in_play:
		return "over"
	_board.hint = {}
	_board.hits = {}
	_board.trails = []
	var x := c % TG.W
	var y := c / TG.W
	var at: int = g.at(s, x, y)
	if sel >= 0:
		var su: PackedInt32Array = s["u"][sel]
		if at == sel:
			g.do_finish(s, sel)
			sel = -1
			_status.text = Loc.t("tg_status_wait")
			Sfx.play("click")
			_after_action()
			return "wait"
		if at >= 0 and (s["u"][at] as PackedInt32Array)[TG.TEAM] == 1:
			if not g.targets_from(s, sel, TG.idx(su[TG.X], su[TG.Y])).has(at):
				_status.text = Loc.t("tg_status_far")
				Sfx.play("bad")
				return "far"
			return _attack(sel, at)
		if at >= 0:
			var ou: PackedInt32Array = s["u"][at]
			if ou[TG.ACTED] == 0:
				sel = at
				Sfx.play("click")
				_status.text = Loc.t("tg_status_pick")
				_refresh()
				return "select"
			_status.text = Loc.t("tg_status_done")
			return "done"
		var why: String = g.do_move(s, sel, x, y)
		if why != "":
			_status.text = Loc.t("tg_status_far")
			Sfx.play("bad")
			return why
		Sfx.play("dash")
		var tg: Array[int] = g.targets_from(s, sel, c)
		if tg.is_empty() or s["over"] != "":
			g.do_finish(s, sel)
			sel = -1
			_status.text = Loc.t("tg_status_wait")
		else:
			_status.text = Loc.t("tg_status_moved")
		_after_action()
		return "move"
	if at >= 0:
		var u: PackedInt32Array = s["u"][at]
		if u[TG.TEAM] == 0:
			if u[TG.ACTED] == 1:
				_status.text = Loc.t("tg_status_done")
				return "done"
			sel = at
			Sfx.play("click")
			_status.text = Loc.t("tg_status_pick")
			_refresh()
			return "select"
		_status.text = _describe(at)
		_refresh()
		return "info"
	return "none"


func _attack(i: int, j: int) -> String:
	var v: PackedInt32Array = s["u"][j]
	var before := v[TG.HP]
	var attacker: PackedInt32Array = s["u"][i]
	var shoot: bool = g.range_at(attacker[TG.TYPE], TG.idx(attacker[TG.X], attacker[TG.Y])) > 1
	g.do_attack(s, i, j)
	var dealt := before - v[TG.HP]
	_board.hits = {TG.idx(v[TG.X], v[TG.Y]): "-%d" % dealt}
	_board.trails = []
	Sfx.play("shoot" if shoot else "hit")
	_status.text = Loc.t("tg_status_kill") if v[TG.HP] <= 0 else Loc.t("tg_status_hit") % dealt
	sel = -1
	_after_action()
	return "attack"


func _describe(i: int) -> String:
	var u: PackedInt32Array = s["u"][i]
	var t := u[TG.TYPE]
	var side := Loc.t("tg_mine") if u[TG.TEAM] == 0 else Loc.t("tg_foe")
	var txt := Loc.t("tg_unit_info") % [_unit_name(u), side, u[TG.HP], maxi(u[TG.HP], int(hp0[i])), TG.T_MV[t], TG.T_RNG[t], TG.T_ATK[t]]
	if u[TG.SLEEP] == 1:
		txt += Loc.t("tg_asleep")
	if u[TG.STUCK] == 1:
		txt += Loc.t("tg_stuck")
	return txt


func _after_action() -> void:
	if s["over"] != "":
		_finish()
		return
	if g.ready_units(s).is_empty():
		end_turn_ui()
		return
	_refresh()


## The enemy moves, the tide turns, the next turn starts (or the battle ends).
func end_turn_ui() -> void:
	if s.is_empty() or _result_shown or not _in_play:
		return
	sel = -1
	var before: Array = []
	for u: PackedInt32Array in s["u"]:
		before.append(u.duplicate())
	g.end_turn(s)
	var lost_mine := 0
	var lost_foe := 0
	var hits := {}
	var trails: Array = []
	for k in before.size():
		var a: PackedInt32Array = before[k]
		var b: PackedInt32Array = s["u"][k]
		var d := a[TG.HP] - b[TG.HP]
		if d > 0:
			if a[TG.TEAM] == 0:
				lost_mine += d
			else:
				lost_foe += d
			hits[TG.idx(b[TG.X], b[TG.Y])] = "-%d" % d
		if a[TG.TEAM] == 1 and a[TG.HP] > 0 and (a[TG.X] != b[TG.X] or a[TG.Y] != b[TG.Y]):
			trails.append([TG.idx(a[TG.X], a[TG.Y]), TG.idx(b[TG.X], b[TG.Y])])
	_board.hits = hits
	_board.trails = trails
	_board.hint = {}
	_status.text = (Loc.t("tg_report") % [lost_mine, lost_foe]) if lost_mine + lost_foe > 0 else Loc.t("tg_report_quiet")
	Sfx.play("bad" if lost_mine > 0 else "swing")
	if s["over"] != "":
		_finish()
		return
	hist.append(s.duplicate(true))
	_refresh()


## Take back the last turn (at most 3 times per battle).
func undo() -> bool:
	if s.is_empty() or _result_shown and s["over"] == "win":
		return false
	if undo_left <= 0:
		if _status:
			_status.text = Loc.t("tg_undo_none")
		return false
	var cur: Dictionary = hist.back()
	if s["over"] == "" and g.signature(s) == g.signature(cur):
		if hist.size() <= 1:
			return false
		hist.pop_back()
		cur = hist.back()
	elif s["over"] != "":
		cur = hist.back()
	s = cur.duplicate(true)
	undo_left -= 1
	sel = -1
	if _result_shown:
		_result_shown = false
		_build_play()
	_board.hits = {}
	_board.trails = []
	_board.hint = {}
	_status.text = Loc.t("tg_undone")
	_refresh()
	return true


func show_hint() -> Array:
	if s.is_empty() or _result_shown:
		return []
	var lv: Dictionary = TG.levels()[li]
	var plan: Array = (lv.get("plan", {}) as Dictionary).get("easy" if easy else "norm", [])
	var m: Array = []
	# a unit already moved this turn: the plan does not describe half-done turns, use the greedy hint
	var mid := false
	for u: PackedInt32Array in s["u"]:
		if u[TG.TEAM] == 0 and u[TG.HP] > 0 and u[TG.MOVED] == 1 and u[TG.ACTED] == 0:
			mid = true
	if not mid and not plan.is_empty():
		m = g.plan_hint(s, plan)
	if m.is_empty():
		m = g.greedy_hint(s)
	if m.is_empty() or int(m[0]) < 0:
		_status.text = Loc.t("tg_hint_end")
		_board.hint = {}
		_board.queue_redraw()
		return []
	var u: PackedInt32Array = s["u"][int(m[0])]
	var to: int = TG.idx(int(m[1]), int(m[2]))
	var tgt := -1
	if int(m[3]) >= 0:
		var v: PackedInt32Array = s["u"][int(m[3])]
		tgt = TG.idx(v[TG.X], v[TG.Y])
	_board.hint = {"unit": TG.idx(u[TG.X], u[TG.Y]), "to": to, "target": tgt}
	var txt: String = (Loc.t("tg_hint_move") if to != TG.idx(u[TG.X], u[TG.Y]) else Loc.t("tg_hint_stay")) % _unit_name(u)
	if tgt >= 0:
		txt += " " + Loc.t("tg_hint_attack")
	_status.text = txt
	Sfx.play("click")
	_board.queue_redraw()
	return m


func score_of(state: Dictionary) -> int:
	var st: int = g.stars(state)
	if st <= 0:
		return 0
	return st * 100 + maxi(0, g.limit - int(state["turn"])) * 10 - int(state["lost"]) * 5


func _finish() -> void:
	_result_shown = true
	var win: bool = s["over"] == "win"
	var st: int = g.stars(s)
	var sc := score_of(s)
	var key := _key(li, easy)
	var prev_best := int(_map("tg_best").get(key, 0))
	var new_best := false
	if win:
		var stars_d := _map("tg_stars").duplicate()
		var best_d := _map("tg_best").duplicate()
		if int(stars_d.get(key, 0)) < st:
			stars_d[key] = st
		if sc > prev_best:
			best_d[key] = sc
			new_best = true
		Save.set_v("tg_stars", stars_d)
		Save.set_v("tg_best", best_d)
	Save.set_v("tg_runs", int(Save.get_v("tg_runs", 0)) + 1)
	Save.save()
	last_result = {"win": win, "stars": st, "score": sc, "best": maxi(prev_best, sc), "new_best": new_best}
	_show_result()


func _show_result() -> void:
	_in_play = false
	_clear()
	var lv: Dictionary = TG.levels()[li]
	var win: bool = last_result["win"]
	var sv := ScrollContainer.new()
	sv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sv)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sv.add_child(vb)
	Sfx.play("win" if win else "lose")
	vb.add_child(UI.label(Loc.t("tg_result_win") if win else Loc.t("tg_result_lose"), 32, UI.GREEN if win else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if win:
		vb.add_child(UI.label(Loc.t("tg_result_stars") % int(last_result["stars"]), 28, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(UI.label(Loc.t("tg_result_score") % [int(last_result["score"]), int(last_result["best"])] + ("  " + Loc.t("tg_new_best") if last_result["new_best"] else ""), 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var why := "tg_why_turns"
		var mg: int = g.general_of(s, 0)
		if mg >= 0 and (s["u"][mg] as PackedInt32Array)[TG.HP] <= 0:
			why = "tg_why_general"
		elif g.objective == "hold":
			why = "tg_why_camp"
		vb.add_child(UI.label(Loc.t(why), 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("tg_result_stats") % [mini(int(s["turn"]), g.limit), g.limit, int(s["lost"])], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("tg_star_rule") % [g.par, g.par], 16, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	var f: Dictionary = lv["fact"]
	var fb := VBoxContainer.new()
	fb.add_theme_constant_override("separation", 6)
	fb.add_child(UI.label(Loc.t("tg_learn_title"), 22, UI.INDIGO))
	fb.add_child(UI.label("● " + Loc.t("tg_label_" + str(f["label"])), 18, Color("3f6b3a")))
	fb.add_child(UI.label(Loc.pick(f), 20, UI.INK))
	if Loc.bilingual:
		fb.add_child(UI.label(Loc.pick(f, Loc.other()), 16, Color(UI.INK, 0.65)))
	fb.add_child(UI.label(Loc.t("tg_sources") % "; ".join(PackedStringArray(lv["sources"])), 14, Color(UI.INK, 0.7)))
	var pn := UI.panel(fb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(pn)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var focus_btn: Button = null
	if win and li + 1 < TG.level_count():
		var nb := UI.primary(UI.button(Loc.t("tg_next"), func(): open_level(li + 1), Vector2(200, 60)))
		hb.add_child(nb)
		focus_btn = nb
	if not win and undo_left > 0 and hist.size() > 0:
		var ub := UI.button(Loc.t("tg_undo") % undo_left, func(): undo(), Vector2(200, 60))
		hb.add_child(ub)
	var rb := UI.button(Loc.t("tg_restart"), func(): start_level(li, easy), Vector2(200, 60))
	hb.add_child(rb)
	hb.add_child(UI.button(Loc.t("tg_levels"), func(): _show_home(), Vector2(200, 60)))
	(focus_btn if focus_btn else rb).grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty():
		return
	var k := (e as InputEventKey).keycode
	if k == KEY_E:
		end_turn_ui()
	elif k == KEY_U:
		undo()
	elif k == KEY_H:
		show_hint()
	elif k == KEY_R:
		start_level(li, easy)
	else:
		return
	get_viewport().set_input_as_handled()
