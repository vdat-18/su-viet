extends Control
## "Doc luoc do: huong va chu giai": a static sketch map (drawn once from places.json coordinates), a textbook-style
## legend, three question types (symbol -> legend, compass direction, north / south / nearest the sea) and a
## "build the legend" mode. Logic: src/core/map_legend_reader.gd. Draft, needs teacher review.
## Static: no per-frame redraw, no tweens. Pairing in the legend mode is tap symbol, then tap legend line (works with
## touch, keyboard and gamepad).
## Progress (Save): ldo_best (correct answers of the best round), ldo_runs, ldo_legend_done.
## Args: back (scene, default "explore"), seed (int, fixed rounds for tests), mode ("quiz" / "legend").

const Shell := preload("res://src/ui/game_shell.gd")
const ML := preload("res://src/core/map_legend_reader.gd")
const Palette := preload("res://src/core/palette.gd")

const LAT0 := 8.3
const LAT1 := 23.5
const LON0 := 102.0
const LON1 := 111.5
const SEA := Color("bcd3d6")
const LAND := Color("e9d39a")

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
# quiz state
var _round: Array = []
var _qi := 0
var _score := 0
var _hud: Label
var _missed: Array = []      # explanations of the questions answered wrong
var _answered := false
var _map: MapSketch
var _fb: VBoxContainer
# legend state
var _leg: Dictionary = {}
var _sel_sym := ""
var _matched: Dictionary = {}
var _leg_wrong := 0
var _sym_btns: Dictionary = {}
var _line_btns: Dictionary = {}
var _leg_msg: Label
var _leg_board: Control


class Sym:
	## One legend symbol drawn with shapes (never colour alone): star, crossed circle, triangle, arrow.
	static func draw(ci: CanvasItem, kind: String, c: Vector2, r: float) -> void:
		match kind:
			"capital":
				var pts := PackedVector2Array()
				for i in 10:
					var rr := r if i % 2 == 0 else r * 0.45
					var a := -PI * 0.5 + i * PI / 5.0
					pts.append(c + Vector2(cos(a), sin(a)) * rr)
				ci.draw_colored_polygon(pts, UI.RED)
				pts.append(pts[0])
				ci.draw_polyline(pts, UI.INK, 2.0, true)
			"battle":
				ci.draw_circle(c, r * 0.85, UI.INK)
				ci.draw_line(c + Vector2(-1, -1) * r * 0.5, c + Vector2(1, 1) * r * 0.5, UI.PAPER, 3.0, true)
				ci.draw_line(c + Vector2(1, -1) * r * 0.5, c + Vector2(-1, 1) * r * 0.5, UI.PAPER, 3.0, true)
			"relic":
				var tri := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, r * 0.7), c + Vector2(-r * 0.9, r * 0.7)])
				ci.draw_colored_polygon(tri, UI.INDIGO)
				tri.append(tri[0])
				ci.draw_polyline(tri, UI.INK, 2.0, true)
			"march":
				var a := c + Vector2(-r, r * 0.35)
				var b := c + Vector2(r * 0.55, -r * 0.35)
				ci.draw_line(a, b, UI.INK, 4.0, true)
				var d := (b - a).normalized()
				var n := Vector2(-d.y, d.x)
				ci.draw_colored_polygon(PackedVector2Array([b + d * r * 0.6, b + n * r * 0.45, b - n * r * 0.45]), UI.INK)
			_:
				ci.draw_circle(c, r * 0.6, UI.INK)
				ci.draw_arc(c, r * 0.6, 0.0, TAU, 16, UI.PAPER, 2.0)


class SymBtn extends Button:
	var kind := ""
	var lat := 0.0
	var lon := 0.0
	var selected := false
	var matched := false

	func _init() -> void:
		flat = true
		custom_minimum_size = Vector2(56, 56)
		size = Vector2(56, 56)

	func _draw() -> void:
		var c := size * 0.5
		if selected:
			draw_circle(c, 27.0, Color(UI.GOLD, 0.45))
		Sym.draw(self, kind, c, 17.0)
		if selected:
			draw_arc(c, 27.0, 0.0, TAU, 24, UI.GOLD, 3.0)
		if matched:
			var ok := Palette.color("ok")
			var tick := PackedVector2Array([c + Vector2(-10, 2), c + Vector2(-3, 10), c + Vector2(12, -10)])
			draw_circle(c, 26.0, Color(UI.PAPER, 0.6))
			draw_polyline(tick, ok, 6.0, true)


class MapSketch extends Control:
	## Outline of Vietnam, marks, optional rings, a bearing arrow and a compass box. Redrawn only on demand.
	var marks: Array = []   # {id, lat, lon, kind, label, unc, btn}
	var rings: Array = []   # {id, col}
	var show_bearing := -1.0
	var line_from := ""
	var line_to := ""
	var compass := false

	func _init() -> void:
		custom_minimum_size = Vector2(340, 520)
		resized.connect(_relayout)

	func project(la: float, lo: float) -> Vector2:
		var k := minf(size.y / (LAT1 - LAT0), size.x / ((LON1 - LON0) * 0.96))
		return size * 0.5 + Vector2((lo - (LON0 + LON1) * 0.5) * 0.96, (LAT0 + LAT1) * 0.5 - la) * k

	## One position for the button, the ring and the label: projected, then kept inside the map.
	func pos(la: float, lo: float) -> Vector2:
		return project(la, lo).clamp(Vector2(28, 28), (size - Vector2(28, 28)).max(Vector2(28, 28)))

	func mark_pos(id: String) -> Vector2:
		for m in marks:
			if m["id"] == id:
				return pos(m["lat"], m["lon"])
		return Vector2.ZERO

	func _relayout() -> void:
		for ch in get_children():
			if ch is SymBtn:
				var b := ch as SymBtn
				b.position = pos(b.lat, b.lon) - b.size * 0.5
		queue_redraw()

	func _label(at: Vector2, text: String, gap: float) -> void:
		var fsize := UI.fs(15)
		var w := UI.FONT_STRONG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var x := at.x + gap
		if x + w > size.x - 4.0:
			x = at.x - gap - w
		if x < 4.0 and gap > 30.0:  # no room on either side of the button: under it
			at.y += 44.0 if at.y + 60.0 < size.y else -34.0
			x = at.x - w * 0.5
		x = clampf(x, 4.0, maxf(4.0, size.x - w - 4.0))
		draw_rect(Rect2(Vector2(x - 3, at.y - fsize + 1), Vector2(w + 6, fsize + 6)), Color(UI.PAPER, 0.85))
		draw_string(UI.FONT_STRONG, Vector2(x, at.y + 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, UI.INK)

	func _dashed_ring(c: Vector2, r: float) -> void:
		for i in 12:
			var a0 := i * TAU / 12.0
			draw_arc(c, r, a0, a0 + TAU / 24.0, 4, UI.INK, 2.0)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), SEA)
		var pts := PackedVector2Array()
		for c: Array in preload("res://src/ui/vnmap.gd").MapView.OUTLINE:
			pts.append(project(c[0], c[1]))
		draw_colored_polygon(pts, LAND)
		pts.append(pts[0])
		draw_polyline(pts, UI.INK, 2.0, true)
		if line_from != "" and line_to != "":
			var a := mark_pos(line_from)
			var b := mark_pos(line_to)
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x)
			draw_line(a, b, UI.RED, 3.0, true)
			draw_colored_polygon(PackedVector2Array([b - d * 14.0 + n * 8.0, b - d * 14.0 - n * 8.0, b - d * 22.0 + d * 8.0]), UI.RED)
		for r in rings:
			var rc := mark_pos(str(r["id"]))
			draw_arc(rc, 30.0, 0.0, TAU, 28, r["col"], 5.0)
		for m in marks:
			var at := pos(m["lat"], m["lon"])
			if not bool(m.get("btn", false)):
				Sym.draw(self, str(m.get("kind", "")), at, 11.0)
			if bool(m["unc"]):
				_dashed_ring(at, 22.0)
			var t := str(m["label"])
			if bool(m["unc"]):
				t += " (%s)" % Loc.t("ldo_unsure")
			_label(at, t, 38.0 if bool(m.get("btn", false)) else 20.0)  # clear of the button plate
		if compass:
			_draw_compass(Vector2(size.x - 52.0, size.y - 54.0), 38.0)
		draw_rect(Rect2(Vector2.ZERO, size), UI.INK, false, 3.0)

	func _draw_compass(c: Vector2, r: float) -> void:
		draw_circle(c, r, Color(UI.PAPER, 0.92))
		draw_arc(c, r, 0.0, TAU, 32, UI.INK, 2.0)
		for i in 8:
			var a := i * PI / 4.0
			var v := Vector2(sin(a), -cos(a))
			draw_line(c + v * r * (0.62 if i % 2 == 0 else 0.78), c + v * r * 0.92, UI.INK, 2.0 if i % 2 == 0 else 1.0)
		var fsize := UI.fs(14)
		draw_string(UI.FONT_STRONG, c + Vector2(-5, -r * 0.62 + 3), Loc.t("ldo_dir_n").left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, UI.RED)
		if show_bearing >= 0.0:
			var a2 := deg_to_rad(show_bearing)
			var tip := c + Vector2(sin(a2), -cos(a2)) * r * 0.58
			draw_line(c, tip, UI.RED, 4.0, true)
			draw_circle(tip, 5.0, UI.RED)


# ---- screen --------------------------------------------------------------------------------------

func _ready() -> void:
	var content := Shell.open(self, Loc.t("ldo_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("ldo_intro"), Loc.t("ldo_leg_how")])})
	_hud = Shell.stat(content, "score", "star")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if ML.places().is_empty():
		_body.add_child(UI.label(Loc.t("ldo_empty"), 24, UI.RED))
		return
	match str(args.get("mode", "")):
		"quiz": start_quiz()
		"legend": start_legend()
		_: show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Wrap a control in a vertical ScrollContainer so the last button stays reachable on small windows or big fonts.
func _scrolled(inner: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(inner)
	return sc


func _pname(id: String) -> String:
	var n := Loc.pick(ML.find(id).get("name", id))
	var cut := n.find(" (")
	return n if cut < 0 else n.substr(0, cut)


func _sym_text(kind: String) -> String:
	return Loc.t("ldo_sym_" + kind)


func best() -> int:
	return maxi(0, int(Save.get_v("ldo_best", 0)))


func _legend_box(kinds: Array) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.9), UI.INK, 8, 2, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	vb.add_child(UI.label(Loc.t("ldo_legend_h"), 22, UI.RED))
	for k in kinds:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := SymIcon.new()
		icon.kind = str(k)
		row.add_child(icon)
		var l := UI.label(_sym_text(str(k)), 21, UI.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		vb.add_child(row)
	return panel


class SymIcon extends Control:
	var kind := ""

	func _init() -> void:
		custom_minimum_size = Vector2(40, 40)

	func _draw() -> void:
		Sym.draw(self, kind, size * 0.5, 15.0)


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	var n := ML.ROUND_LEN
	var level := ML.badge_level(best(), n)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", UI.S3)
	side.add_child(UI.label(Loc.t("ldo_badge_line") % Loc.t("ldo_badge_%d" % level), UI.T_BODY, UI.GOLD_TEXT))
	side.add_child(_legend_box(ML.LEGEND_KINDS))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("ldo_intro")]), "aside": side, "wide": true, "seal": _seal_of(level),
		"best": Loc.t("ldo_best") % [mini(best(), n), n] if best() > 0 else "",
		"extra": _btn(Loc.t("ldo_btn_legend"), func(): start_legend(), 64),
		"start_text": Loc.t("ldo_btn_quiz"), "start": start_quiz, "note": Loc.t("ldo_note")})


## The badge level (0 to 3) as a seal.
func _seal_of(level: int) -> String:
	return ["", "done", "good", "best"][clampi(level, 0, 3)]


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz() -> void:
	_round = ML.make_round(_seed, ML.ROUND_LEN)
	_seed += 1
	_qi = 0
	_score = 0
	_missed.clear()
	_hud.text = "0/%d" % _round.size()
	if _round.is_empty():
		show_home()
		return
	_show_question()


func _new_map() -> MapSketch:
	var m := MapSketch.new()
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return m


func _add_mark(m: MapSketch, id: String, kind: String, btn: bool = false) -> void:
	m.marks.append({"id": id, "lat": ML.lat(id), "lon": ML.lon(id), "kind": kind, "label": _pname(id),
		"unc": ML.uncertain(id), "btn": btn})


func _show_question() -> void:
	_clear()
	_answered = false
	var q: Dictionary = _round[_qi]
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	_body.add_child(hb)
	_map = _new_map()
	hb.add_child(_map)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	hb.add_child(_scrolled(col))
	col.add_child(UI.label(Loc.t("ldo_q_num") % [_qi + 1, _round.size()], 20, UI.INDIGO))
	var first: Control = null
	match str(q["type"]):
		"symbol":
			col.add_child(UI.label(Loc.t("ldo_q_symbol") % _sym_text(str(q["kind"])), 26, UI.RED))
			col.add_child(_legend_box(ML.KINDS))
			for mk in q["marks"]:
				var id := str(mk["id"])
				_add_mark(_map, id, str(mk["kind"]), true)
				var b := SymBtn.new()
				b.kind = str(mk["kind"])
				b.lat = ML.lat(id)
				b.lon = ML.lon(id)
				b.pressed.connect(func(): _answer(id))
				_map.add_child(b)
				if first == null:
					first = b
		"direction":
			var a := str(q["from"])
			var t := str(q["to"])
			col.add_child(UI.label(Loc.t("ldo_q_dir") % [_pname(a), _pname(t)], 26, UI.RED))
			_add_mark(_map, a, "")
			_add_mark(_map, t, "")
			_map.compass = true
			col.add_child(_compass_grid())
			first = col.get_child(col.get_child_count() - 1).get_child(0)
		_:
			col.add_child(UI.label(Loc.t("ldo_q_" + str(q["what"])), 26, UI.RED))
			var ids: Array = q["ids"]
			for i in ids.size():
				_add_mark(_map, str(ids[i]), "")
				var idx := i
				var b2 := _btn(_pname(str(ids[i])), func(): _answer(idx), 64)
				col.add_child(b2)
				if first == null:
					first = b2
	_fb = VBoxContainer.new()
	_fb.add_theme_constant_override("separation", 8)
	col.add_child(_fb)
	_map.call_deferred("_relayout")
	if first:
		_focus.call_deferred(first)


func _compass_grid() -> Control:
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	# rows: NW N NE / W . E / SW S SE  (indices into ML.DIRS)
	for i in [7, 0, 1, 6, -1, 2, 5, 4, 3]:
		if i < 0:
			var c := UI.label(Loc.t("ldo_compass"), 20, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(c)
		else:
			var idx: int = i
			g.add_child(_btn(Loc.t("ldo_dir_" + ML.DIRS[idx]), func(): _answer(idx), 60))
	return g


func _fix_ok(q: Dictionary, picked: Variant) -> bool:
	return picked == q["answer"] if str(q["type"]) == "symbol" else int(picked) == int(q["answer"])


func _answer(picked: Variant) -> void:
	if _answered or _qi >= _round.size():
		return
	_answered = true
	var q: Dictionary = _round[_qi]
	var ok := _fix_ok(q, picked)
	if ok:
		_score += 1
		_hud.text = "%d/%d" % [_score, _round.size()]
		Shell.bump(_hud)
	else:
		_missed.append(" ".join(PackedStringArray(explain(q))))
	var good := Palette.color("ok")
	var bad := Palette.color("bad")
	var ans_id := ""
	match str(q["type"]):
		"symbol": ans_id = str(q["answer"])
		"direction": ans_id = str(q["to"])
		_: ans_id = str((q["ids"] as Array)[int(q["answer"])])
	_map.rings.append({"id": ans_id, "col": good})
	if not ok:
		var wid := ""
		match str(q["type"]):
			"symbol": wid = str(picked)
			"extreme": wid = str((q["ids"] as Array)[int(picked)])
		if wid != "":
			_map.rings.append({"id": wid, "col": bad})
	if str(q["type"]) == "direction":
		_map.line_from = str(q["from"])
		_map.line_to = str(q["to"])
		_map.show_bearing = float(q["bearing"])
	_map.queue_redraw()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(UI.mark("ok" if ok else "bad", 30.0))
	head.add_child(UI.label(Loc.t("ldo_right" if ok else "ldo_wrong"), 26, good if ok else bad))
	_fb.add_child(head)
	for line in explain(q):
		_fb.add_child(UI.label(line, 21, UI.INK))
	var ep := _episode_of(ans_id)
	if ep != "":
		_fb.add_child(_btn(Loc.t("ldo_see_ep"), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"}), 56))
	var last := _qi == _round.size() - 1
	var nx := _btn(Loc.t("ldo_finish" if last else "ldo_next"), func(): _next(), 60)
	_fb.add_child(nx)
	_focus.call_deferred(nx)


func _episode_of(id: String) -> String:
	var eps: Array = ML.find(id).get("episodes", [])
	return str(eps[0]) if not eps.is_empty() else ""


## Explanation lines for a question (also used by the tests).
func explain(q: Dictionary) -> Array:
	var out: Array = []
	match str(q["type"]):
		"symbol":
			var id := str(q["answer"])
			out.append(Loc.t("ldo_why_symbol") % [_pname(id), _sym_text(str(q["kind"]))])
		"direction":
			var a := _pname(str(q["from"]))
			var b := _pname(str(q["to"]))
			var w := ML.why_parts(str(q["from"]), str(q["to"]))
			match str(w["lat"]):
				"low": out.append(Loc.t("ldo_why_lat_low") % [b, a, b])
				"high": out.append(Loc.t("ldo_why_lat_high") % [b, a, b])
			match str(w["lon"]):
				"east": out.append(Loc.t("ldo_why_lon_east") % [b, a, b])
				"west": out.append(Loc.t("ldo_why_lon_west") % [b, a, b])
			out.append(Loc.t("ldo_why_bearing") % [Loc.t("ldo_dir_" + ML.DIRS[int(q["answer"])]), roundi(float(q["bearing"]))])
		_:
			var id2 := str((q["ids"] as Array)[int(q["answer"])])
			match str(q["what"]):
				"north": out.append(Loc.t("ldo_why_north") % [_pname(id2), ML.lat(id2)])
				"south": out.append(Loc.t("ldo_why_south") % [_pname(id2), ML.lat(id2)])
				_: out.append(Loc.t("ldo_why_sea") % [_pname(id2), roundi(ML.coast_km(id2))])
	return out


func _next() -> void:
	if not _answered:
		return
	if _qi + 1 >= _round.size():
		_finish()
		return
	_qi += 1
	_show_question()


func _finish() -> void:
	var total := _round.size()
	var fresh := _score > best()
	if fresh:
		Save.set_v("ldo_best", _score)
	Save.set_v("ldo_runs", int(Save.get_v("ldo_runs", 0)) + 1)
	Save.save()
	_clear()
	var level := ML.badge_level(_score, total)
	Shell.finish(_body, {"won": level > 0, "head": Loc.t("ldo_result") % [_score, total], "score": _score, "score_fmt": "%d/" + str(total),
		"best": Loc.t("ldo_best") % [mini(best(), total), total] if best() > 0 else "", "new_best": fresh, "seal": _seal_of(level),
		"stats": [Loc.t("ldo_badge_line") % Loc.t("ldo_badge_%d" % level)], "learn": _missed.slice(0, 3), "note": Loc.t("ldo_note"),
		"buttons": [[Loc.t("ldo_home"), show_home, "quiet"], [Loc.t("ldo_again"), start_quiz, "primary"]]})


# ---- build the legend ----------------------------------------------------------------------------

func start_legend() -> void:
	_leg = ML.make_legend(_seed)
	_seed += 1
	_sel_sym = ""
	_matched = {}
	_leg_wrong = 0
	_sym_btns = {}
	_line_btns = {}
	_clear()
	_hud.text = "0/%d" % ML.LEGEND_KINDS.size()
	_body.add_child(UI.label(Loc.t("ldo_leg_how"), 22, UI.INK))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	_leg_board = _scrolled(hb)
	_body.add_child(_leg_board)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	hb.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)
	for k in _leg["symbols"]:
		var kind := str(k)
		var b := SymBtn.new()
		b.kind = kind
		b.custom_minimum_size = Vector2(72, 72)
		b.size = Vector2(72, 72)
		b.pressed.connect(func(): pick_symbol(kind))
		left.add_child(b)
		_sym_btns[kind] = b
	for k in _leg["lines"]:
		var kind2 := str(k)
		var lb := _btn(_sym_text(kind2), func(): pick_line(kind2), 72)
		right.add_child(lb)
		_line_btns[kind2] = lb
	_leg_msg = UI.label("", 22, UI.INDIGO)
	_body.add_child(_leg_msg)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	row.add_child(_btn(Loc.t("ldo_again"), func(): start_legend(), 56))
	row.add_child(_btn(Loc.t("ldo_home"), func(): show_home(), 56))
	_focus.call_deferred(_sym_btns[_leg["symbols"][0]])


func pick_symbol(kind: String) -> void:
	if _matched.has(kind):
		return
	_sel_sym = kind
	for k in _sym_btns:
		var b: SymBtn = _sym_btns[k]
		b.selected = (k == kind)
		b.queue_redraw()


func pick_line(kind: String) -> void:
	if _sel_sym == "" or _matched.has(kind):
		return
	if kind == _sel_sym:
		_matched[kind] = true
		_hud.text = "%d/%d" % [_matched.size(), ML.LEGEND_KINDS.size()]
		Shell.bump(_hud)
		(_line_btns[kind] as Button).disabled = true
		(_line_btns[kind] as Button).text = "%s  -  %s" % [_sym_text(kind), Loc.t("ldo_leg_ok")]
		var done_btn: SymBtn = _sym_btns[kind]
		done_btn.disabled = true
		done_btn.matched = true
		done_btn.modulate = Color(1, 1, 1, 0.75)
		done_btn.queue_redraw()
		_sel_sym = ""
		_leg_msg.add_theme_color_override("font_color", Palette.color("ok"))
		_leg_msg.text = Loc.t("ldo_leg_ok")
		if _matched.size() == ML.LEGEND_KINDS.size():
			Save.set_v("ldo_legend_done", int(Save.get_v("ldo_legend_done", 0)) + 1)
			Save.save()
			_leg_msg.text = Loc.t("ldo_leg_done") % _leg_wrong
			Shell.cheer(self, _leg_board, Shell.tier(true, _leg_wrong == 0, -1, 0))
	else:
		_leg_wrong += 1
		_leg_msg.add_theme_color_override("font_color", Palette.color("bad"))
		_leg_msg.text = Loc.t("ldo_leg_bad")
	for k in _sym_btns:
		var sb: SymBtn = _sym_btns[k]
		sb.selected = (k == _sel_sym)
		sb.queue_redraw()
