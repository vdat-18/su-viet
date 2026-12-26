extends Control
## "Chien dich tren ban do": step-through animated schematic maps of famous campaigns (logic in
## src/core/campaign_maps.gd, data in src/data/campaign_maps.json). Pick a campaign, watch 5-9 steps
## (Play/Pause, Previous/Next, speed), then answer a 3-question quiz.
## Keys: P play/pause, N next step, B previous step, 1-3 answers, Enter/Space on the focused button.
## Progress: Save keys cm_done ({campaign id: true when the quiz was 3/3}), cm_seen ({id: true once the last
## step was reached}), cm_runs (int, quizzes finished).
## Args: back (scene to return to, default "explore"), id (campaign id to open directly), seed (int, tests).

const Shell := preload("res://src/ui/game_shell.gd")
const CM := preload("res://src/core/campaign_maps.gd")
const ACCESS := preload("res://src/core/access.gd")
const ANIM := 1.6        # seconds a step takes to animate at speed 1
const HOLD := 3.2        # seconds a finished step stays before Play moves on
const SPEEDS: Array[float] = [0.5, 1.0, 2.0]

var args: Dictionary = {}
var mode := "list"       # list | view | quiz | result
var camp: Dictionary = {}
var step := 0
var t := 0.0
var hold := 0.0
var playing := false
var speed_i := 1
var quiz_qs: Array = []
var qi := 0
var score := 0
var answered := false
var finished := false
var _page: VBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _stat: Label
var _canvas: Control
var _step_lbl: Label
var _cap_lbl: Label
var _play_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _speed_btn: Button
var _quiz_btn: Button
var _go_btn: Button
var _opts: Array[Button] = []
var _seed := 0


## The map drawing surface. Everything is procedural; coordinates are the 1000 x 560 schematic canvas.
class MapCanvas extends Control:
	const CMC := preload("res://src/core/campaign_maps.gd")
	var camp: Dictionary = {}
	var step := 0
	var t := 1.0
	var calm := false
	var k := 1.0
	var off := Vector2.ZERO

	func _p(v: Vector2) -> Vector2:
		return off + v * k

	func _unit_col(side: String) -> Color:
		match side:
			"viet": return Color("b8321f")
			"foe": return Color("46607a")
		return Color("c58f1a")

	func _draw() -> void:
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color("cdb98a"))
		if camp.is_empty():
			return
		k = minf(sz.x / CMC.W, sz.y / CMC.H)
		off = (sz - Vector2(CMC.W, CMC.H) * k) / 2.0
		draw_rect(Rect2(off, Vector2(CMC.W, CMC.H) * k), Color("efe2bd"))
		var font := get_theme_default_font()
		var fsz := clampi(int(19.0 * k), 14, 24)
		for poly in camp.get("seas", []):
			var pts := _poly(poly)
			draw_colored_polygon(pts, Color(0.55, 0.72, 0.85, 0.55))
			draw_polyline(_closed(pts), Color(0.30, 0.50, 0.68), 2.0)
			var c := _center(pts)
			draw_string(font, c - Vector2(24, 0), "~ ~ ~", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.25, 0.42, 0.6))
		for poly in camp.get("hills", []):
			var pts := _poly(poly)
			draw_colored_polygon(pts, Color(0.62, 0.52, 0.34, 0.30))
			draw_polyline(_closed(pts), Color(0.5, 0.4, 0.25), 2.0)
		for r in camp.get("rivers", []):
			var pts := _poly(r["pts"])
			draw_polyline(pts, Color(0.30, 0.52, 0.76), maxf(4.0, 9.0 * k))
			_text(font, Vector2(float(r.get("lx", 0)), float(r.get("ly", 0))), _name(r), fsz, Color(0.18, 0.36, 0.6), false)
		for b in camp.get("borders", []):
			var pts := _poly(b["pts"])
			for i in pts.size() - 1:
				_dashed(pts[i], pts[i + 1], Color(0.45, 0.35, 0.25), 2.5)
			_text(font, Vector2(float(b.get("lx", 0)), float(b.get("ly", 0))), _name(b), fsz, Color(0.4, 0.3, 0.2), false)
		for p in camp.get("places", []):
			var pp := _p(Vector2(float(p["x"]), float(p["y"])))
			var r := maxf(5.0, 8.0 * k)
			if str(p.get("kind", "")) == "fort":
				draw_rect(Rect2(pp - Vector2(r, r), Vector2(r, r) * 2.0), Color("3b2416"))
			else:
				draw_circle(pp, r, Color("3b2416"))
				draw_circle(pp, r * 0.5, Color("efe2bd"))
			_text(font, Vector2(float(p["x"]) + 12.0, float(p["y"]) - 10.0), _name(p), fsz, Color("3b2416"), true)
		var fr: Dictionary = CMC.frame(camp, step, t)
		# movement arrows
		for id in fr:
			var u: Dictionary = fr[id]
			if not u["vis"] or u["alpha"] < 0.99 or (u["from"] as Vector2).distance_to(u["to"]) < 2.0:
				continue
			var col := _unit_col(_side(str(id)))
			col.a = 0.55
			var a := _p(u["from"])
			var b := _p(u["to"])
			draw_line(a, b, col, maxf(3.0, 5.0 * k))
			_head(_p(u["pos"]), (b - a).normalized(), col, maxf(10.0, 18.0 * k))
		# marks of this step
		var pulse := 1.0 if calm else 1.0 + 0.12 * sin(Time.get_ticks_msec() / 160.0)
		if t >= 0.5 or calm:
			for m in CMC.marks_at(camp, step):
				_mark(m, pulse)
		# units
		for id in fr:
			var u: Dictionary = fr[id]
			if not u["vis"]:
				continue
			var side := _side(str(id))
			var col := _unit_col(side)
			col.a = u["alpha"]
			var pp := _p(u["pos"])
			var r := maxf(9.0, 15.0 * k)
			if side == "foe":
				draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -r * 1.2), pp + Vector2(r * 1.2, 0), pp + Vector2(0, r * 1.2), pp + Vector2(-r * 1.2, 0)]), col)
			else:
				draw_circle(pp, r, col)
			draw_arc(pp, r * 1.25, 0.0, TAU, 20, Color(1, 1, 1, u["alpha"]), 2.0)
			if u["alpha"] > 0.6:
				var nm := _unit_name(str(id))
				_text(font, (u["pos"] as Vector2) + Vector2(0, 24.0 + 12.0 * k), nm, fsz, col, true, true)

	func _side(id: String) -> String:
		for u in camp.get("units", []):
			if str(u["id"]) == id:
				return str(u["side"])
		return "other"

	func _unit_name(id: String) -> String:
		for u in camp.get("units", []):
			if str(u["id"]) == id:
				return _name(u)
		return id

	func _name(d: Dictionary) -> String:
		return str(Loc.pick(d.get("name", {})))

	func _poly(a: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for pt in a:
			out.append(_p(Vector2(float(pt[0]), float(pt[1]))))
		return out

	func _closed(p: PackedVector2Array) -> PackedVector2Array:
		var o := p.duplicate()
		o.append(p[0])
		return o

	func _center(p: PackedVector2Array) -> Vector2:
		var s := Vector2.ZERO
		for v in p:
			s += v
		return s / maxf(1.0, float(p.size()))

	func _dashed(a: Vector2, b: Vector2, col: Color, w: float) -> void:
		var d := b - a
		var n := int(d.length() / 18.0)
		for i in range(0, n, 2):
			draw_line(a + d * (float(i) / n), a + d * (float(i + 1) / n), col, w)

	func _head(at: Vector2, dir: Vector2, col: Color, size_px: float) -> void:
		var n := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([at + dir * size_px, at - dir * size_px * 0.5 + n * size_px * 0.6, at - dir * size_px * 0.5 - n * size_px * 0.6]), col)

	## Text at a canvas position (virtual coordinates), kept inside the drawing; optional paper plate behind it.
	func _text(font: Font, vpos: Vector2, s: String, fsz: int, col: Color, plate: bool, centered: bool = false) -> void:
		if s == "":
			return
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var pos := _p(vpos)
		if centered:
			pos.x -= w / 2.0
		pos.x = clampf(pos.x, 4.0, maxf(4.0, size.x - w - 4.0))
		pos.y = clampf(pos.y, float(fsz) + 2.0, size.y - 6.0)
		if plate:
			draw_rect(Rect2(pos + Vector2(-3, -fsz), Vector2(w + 6, fsz + 8)), Color(0.94, 0.88, 0.74, 0.85))
		draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	func _mark(m: Dictionary, pulse: float) -> void:
		var c := _p(Vector2(float(m["x"]), float(m["y"])))
		match str(m["kind"]):
			"clash":
				var pts := PackedVector2Array()
				var r1 := maxf(12.0, 24.0 * k) * pulse
				for i in 16:
					var rr := r1 if i % 2 == 0 else r1 * 0.5
					pts.append(c + Vector2(cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * rr)
				draw_colored_polygon(pts, Color(0.95, 0.65, 0.15, 0.9))
				draw_polyline(_closed(pts), Color(0.7, 0.2, 0.1), 2.0)
			"flag":
				var h := maxf(24.0, 46.0 * k)
				draw_line(c, c + Vector2(0, -h), Color("3b2416"), 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h), c + Vector2(h * 0.7, -h * 0.78), c + Vector2(0, -h * 0.55)]), Color("b8321f"))
			"stake":
				var s := maxf(8.0, 14.0 * k)
				for i in 3:
					var b := c + Vector2((i - 1) * s * 0.9, 0)
					draw_line(b, b + Vector2(s * 0.25, -s * 1.6), Color("3b2416"), 3.0)


func _ready() -> void:
	Sfx.music("story")
	_seed = int(args.get("seed", Time.get_ticks_usec()))
	_page = Shell.open(self, Loc.t("cm_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("cm_intro")]),
		"keys": Loc.t("cm_keys"), "on_help": func(open: bool): set_process(not open)})
	_stat = Shell.stat(_page, "step")
	var sc := ScrollContainer.new()
	_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	sc.add_child(_body)
	var id := str(args.get("id", ""))
	if id != "" and not CM.get_campaign(id).is_empty():
		open(id)
	else:
		_show_list()


func _process(delta: float) -> void:
	tick(delta)


func _clear() -> void:
	_opts.clear()
	_canvas = null
	_step_lbl = null
	_cap_lbl = null
	_play_btn = null
	_prev_btn = null
	_next_btn = null
	_speed_btn = null
	_quiz_btn = null
	_go_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	for ch in _page.get_children():  # a shell card stands in for the scroller
		if ch != _scroll:
			_page.remove_child(ch)
			ch.queue_free()
	_scroll.show()
	_scroll.scroll_vertical = 0


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _mark(key: String, id: String) -> void:
	var d: Dictionary = _map(key).duplicate()
	d[id] = true
	Save.set_v(key, d)
	Save.save()


func _btn(text: String, cb: Callable, h: int = 64) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


# ---- list ----------------------------------------------------------------------------------------

func _show_list() -> void:
	_clear()
	mode = "list"
	playing = false
	finished = false
	var cs := CM.campaigns()
	if cs.is_empty():
		_body.add_child(UI.label(Loc.t("cm_empty"), 24, UI.RED))
		return
	var done := _map("cm_done")
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(460, 0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", UI.S2)
	var first: Button = null
	for c in cs:
		var cid := str(c["id"])
		var won := bool(done.get(cid, false))
		var b := _btn("%s  (%s)" % [Loc.pick(c["title"]), Loc.pick(c["year"])] + ("  " + Loc.t("cm_perfect") if won else ""), func(): open(cid))
		list.add_child(b)
		if first == null and not won:
			first = b
	if first == null:
		first = list.get_child(0)
	_scroll.hide()
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side_px: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side_px[0]), side_px[1])
	room.add_child(list)
	Shell.intro(_page, {"steps": Shell.steps([Loc.t("cm_intro")]), "best": Loc.t("cm_progress") % [done.size(), cs.size()],
		"extra": room, "wide": true, "note": Loc.t("cm_note"), "seal": "best" if done.size() >= cs.size() else ""})
	first.grab_focus()


# ---- viewer --------------------------------------------------------------------------------------

## Open a campaign in the viewer (step 1 starts animating; paused until Play).
func open(id: String) -> void:
	camp = CM.get_campaign(id)
	if camp.is_empty():
		return
	_clear()
	mode = "view"
	finished = false
	playing = false
	step = 0
	t = 0.0
	hold = 0.0
	_body.add_child(UI.label(Loc.pick(camp["title"]), 28, UI.RED))
	var badge := "[color=#3f6b3a]" + Loc.t("cm_label_true") + "[/color]" if str(camp["label"]) == "true" else "[color=#a8761a]" + Loc.t("cm_label_disputed") + "[/color]"
	_body.add_child(UI.rich(badge, 20))
	_body.add_child(UI.label(Loc.pick(camp["label_note"]), 17, Color(UI.INK, 0.75)))
	var cv := MapCanvas.new()
	cv.camp = camp
	cv.calm = ACCESS.reduce_motion()
	cv.custom_minimum_size = Vector2(0, 300)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas = cv
	var side := _body
	var map := _body
	var roomy := get_viewport_rect().size.x >= 1100.0
	if roomy:
		var cols := HBoxContainer.new()
		cols.add_theme_constant_override("separation", UI.S5)
		_body.add_child(cols)
		map = VBoxContainer.new()
		map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map.size_flags_stretch_ratio = 1.75
		map.add_theme_constant_override("separation", UI.S2)
		cols.add_child(map)
		side = VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", UI.S3)
		cols.add_child(side)
		cv.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 330.0, 300.0, 420.0)
	map.add_child(cv)
	map.add_child(UI.label(Loc.t("cm_schematic"), 18, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	_step_lbl = UI.label("", 24, UI.INDIGO)
	side.add_child(_step_lbl)
	_cap_lbl = UI.label("", 24, UI.INK)
	var pn := UI.panel(_cap_lbl)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(pn)
	var row := GridContainer.new()
	row.columns = 2 if roomy else 4
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	side.add_child(row)
	_prev_btn = _btn(Loc.t("cm_prev"), prev_step)
	_play_btn = _btn(Loc.t("cm_play"), toggle_play)
	_next_btn = _btn(Loc.t("cm_next"), next_step)
	_speed_btn = _btn("", cycle_speed)
	for b in ([_prev_btn, _next_btn, _play_btn, _speed_btn] if roomy else [_prev_btn, _play_btn, _next_btn, _speed_btn]):
		row.add_child(b)
	_quiz_btn = UI.primary(_btn(Loc.t("cm_quiz"), start_quiz))
	side.add_child(_quiz_btn)
	_body.add_child(UI.label(Loc.t("cm_legend"), 17, Color(UI.INK, 0.75)))
	_body.add_child(_btn(Loc.t("cm_list"), _show_list))
	_refresh()
	_play_btn.grab_focus()


func steps_count() -> int:
	return (camp.get("steps", []) as Array).size()


func _go(i: int) -> void:
	step = clampi(i, 0, maxi(0, steps_count() - 1))
	t = 1.0 if ACCESS.reduce_motion() else 0.0
	hold = 0.0
	if step >= steps_count() - 1:
		_mark("cm_seen", str(camp["id"]))
	_refresh()


func next_step() -> void:
	if mode != "view" or step >= steps_count() - 1:
		return
	_go(step + 1)
	if step >= steps_count() - 1 and _quiz_btn:
		_quiz_btn.grab_focus.call_deferred()


func prev_step() -> void:
	if mode != "view" or step <= 0:
		return
	_go(step - 1)


func toggle_play() -> void:
	if mode != "view":
		return
	if not playing and step >= steps_count() - 1 and t >= 1.0:
		_go(0)  # replay from the start
	playing = not playing
	hold = 0.0
	_refresh()


func cycle_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()
	_refresh()


func speed() -> float:
	return SPEEDS[speed_i]


## Advance the animation by dt seconds (called every frame; tests call it directly).
func tick(dt: float) -> void:
	if mode != "view" or _canvas == null:
		return
	if t >= 1.0 and not playing:
		if _pulsing():
			_canvas.queue_redraw()  # the marks pulse by clock: keep redrawing while any is on screen
		return  # nothing else moves: _go/_refresh redraw on every change
	if t < 1.0:
		t = minf(1.0, t + dt * speed() / ANIM)
	elif playing:
		hold += dt * speed()
		if hold >= HOLD:
			if step < steps_count() - 1:
				_go(step + 1)
			else:
				playing = false
				_refresh()
				if _quiz_btn:
					_quiz_btn.grab_focus()
	_canvas.set("t", t)
	_canvas.set("step", step)
	_canvas.queue_redraw()


func _refresh() -> void:
	if mode != "view" or _canvas == null:
		return
	var s: Dictionary = camp["steps"][step]
	_stat.text = Loc.t("cm_step") % [step + 1, steps_count()]
	_step_lbl.text = Loc.pick(s["date"])
	var cap := Loc.pick(s["caption"])
	if Loc.bilingual:
		cap += "\n" + Loc.pick(s["caption"], Loc.other())
	_cap_lbl.text = cap
	_play_btn.text = Loc.t("cm_pause") if playing else Loc.t("cm_play")
	_prev_btn.disabled = step <= 0
	_next_btn.disabled = step >= steps_count() - 1
	_speed_btn.text = Loc.t("cm_speed") % ("%.1f" % speed()).trim_suffix(".0")
	_quiz_btn.visible = step >= steps_count() - 1
	_canvas.set("t", t)
	_canvas.set("step", step)
	_canvas.queue_redraw()


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz() -> void:
	if camp.is_empty():
		return
	mode = "quiz"
	playing = false
	quiz_qs = CM.quiz(camp, _seed)
	qi = 0
	score = 0
	finished = false
	_show_question()


func _show_question() -> void:
	_clear()
	answered = false
	var q: Dictionary = quiz_qs[qi]
	_body.add_child(UI.label(Loc.pick(camp["title"]), 22, UI.INDIGO))
	_stat.text = Loc.t("cm_q") % [qi + 1, quiz_qs.size()]
	_body.add_child(UI.label(Loc.pick(q["q"]), 28, UI.RED))
	if Loc.bilingual:
		_body.add_child(UI.label(Loc.pick(q["q"], Loc.other()), 19, Color(UI.INK, 0.65)))
	var opts: Array = q["options"]
	for i in opts.size():
		var b := _btn("%d. %s" % [i + 1, Loc.pick(opts[i]["text"])], func(): answer(i))
		_body.add_child(b)
		_opts.append(b)
	_opts[0].grab_focus()


## Player picks option n (0-2) of the current question. Returns true when correct; ignored once answered.
func answer(n: int) -> bool:
	if mode != "quiz" or answered or finished:
		return false
	var q: Dictionary = quiz_qs[qi]
	var opts: Array = q["options"]
	if n < 0 or n >= opts.size():
		return false
	answered = true
	var ok: bool = opts[n]["ok"]
	if ok:
		score += 1
	Sfx.play("good" if ok else "bad")
	for i in _opts.size():
		_opts[i].disabled = true
		if opts[i]["ok"] or i == n:
			var m := UI.mark("ok" if opts[i]["ok"] else "bad", 32.0)
			m.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
			m.offset_left = -48.0
			m.offset_right = -16.0
			m.offset_top = -16.0
			m.offset_bottom = 16.0
			_opts[i].add_child(m)
	_body.add_child(UI.label(Loc.t("cm_right") if ok else Loc.t("cm_wrong"), 26, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var why := Loc.pick(q["why"])
	if Loc.bilingual:
		why += "\n" + Loc.pick(q["why"], Loc.other())
	var pn := UI.panel(UI.label(why, 21, UI.INK))
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var last := qi >= quiz_qs.size() - 1
	_go_btn = UI.primary(_btn(Loc.t("cm_finish") if last else Loc.t("cm_continue"), advance))
	_body.add_child(_go_btn)
	_go_btn.grab_focus()
	return ok


func advance() -> void:
	if mode != "quiz" or not answered or finished:
		return
	qi += 1
	if qi >= quiz_qs.size():
		_show_result()
	else:
		_show_question()


func _show_result() -> void:
	finished = true
	mode = "result"
	Save.set_v("cm_runs", int(Save.get_v("cm_runs", 0)) + 1)
	if score >= quiz_qs.size():
		_mark("cm_done", str(camp["id"]))
	Save.save()
	_clear()
	Sfx.play("win" if score * 2 >= quiz_qs.size() else "lose")
	var all := score == quiz_qs.size()
	_scroll.hide()
	Shell.finish(_page, {"won": score * 2 >= quiz_qs.size(), "head": Loc.t("cm_result") % [score, quiz_qs.size()],
		"seal": "best" if all else "done", "stats": [Loc.t("cm_all") if all else Loc.t("cm_some")],
		"learn": quiz_qs.map(func(q: Dictionary) -> Variant: return q["why"]), "note": Loc.t("cm_note"),
		"buttons": [[Loc.t("cm_list"), _show_list, "quiet"], [Loc.t("cm_replay"), func(): open(str(camp["id"])), "primary"]]})


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if mode == "view":
		if k == KEY_P:
			toggle_play()
		elif k == KEY_N or k == KEY_PAGEDOWN:
			next_step()
		elif k == KEY_B or k == KEY_PAGEUP:
			prev_step()
		else:
			return
		get_viewport().set_input_as_handled()
	elif mode == "quiz" and not answered:
		var n := -1
		if k >= KEY_1 and k <= KEY_3:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_3:
			n = k - KEY_KP_1
		if n >= 0:
			answer(n)
			get_viewport().set_input_as_handled()
	elif mode == "quiz" and answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	if mode != "view":
		return true
	return t >= 1.0 and not playing and not _pulsing()


## True while pulsing marks are on screen (their size follows the clock, so the canvas must keep redrawing).
func _pulsing() -> bool:
	if mode != "view" or _canvas == null or camp.is_empty() or ACCESS.reduce_motion():
		return false
	return t >= 0.5 and not (load("res://src/core/campaign_maps.gd") as GDScript).call("marks_at", camp, step).is_empty()
