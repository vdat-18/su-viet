extends Control
## "Tap viet chu xua" (write old characters): watch the strokes of a simple Han character, write it with a finger or
## mouse, or guess a character from its meaning. Each character comes with a short, careful story from history.
## Characters are drawn from stroke data (no font needed, so the web build never lacks a glyph).
## Home = mode (easy / normal) + list of characters + guess quiz. After a game: stars, accuracy, best, "You just learned".
## Logic: src/core/brush_logic.gd. Data: src/data/brush_write.json (AI draft, a person must check stroke order).
## Save keys: brush_stars {char id: 0-3}, brush_best {char id: accuracy %}, brush_guess_stars (0-3),
## brush_guess_best (right answers), brush_easy (bool).
## Args: back (scene to return to, default "explore"), watch (char index), write (char index), guess (bool), easy (bool).
## Nothing runs per frame: one Timer ticks only while a stroke animation plays.

const BW := preload("res://src/core/brush_logic.gd")
const TICK := 0.05

const C_PAPER := Color("f6ecd2")
const C_INK := Color("2b1a10")
const C_GUIDE := Color("8a5a3a")
const C_LIVE := Color("c0392b")


## One drawn character (and, when interactive, the writing surface). Emits stroke_drawn(points in the 0..100 box).
class Glyph extends Control:
	signal stroke_drawn(pts: PackedVector2Array)
	var strokes: Array = []
	var shown := 0              # strokes completely inked
	var part := 0.0             # watch mode: fraction of stroke `shown` inked so far
	var ghost := false          # trace mode: show faint model strokes + start dot
	var grid := false
	var arrows := false         # easy: arrow head showing the direction of the current stroke
	var numbers := false
	var interactive := false
	var hint_part := -1.0       # trace mode: >= 0 while the hint animation plays
	var live := PackedVector2Array()
	var _drag := false

	func _init() -> void:
		custom_minimum_size = Vector2(80, 80)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_interactive(v: bool) -> void:
		interactive = v
		mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE

	func box() -> Rect2:
		var side := maxf(minf(size.x, size.y) - 4.0, 1.0)
		return Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))

	func to_unit(p: Vector2) -> Vector2:
		var b := box()
		return ((p - b.position) / b.size.x * 100.0).clamp(Vector2(-10, -10), Vector2(110, 110))

	func _px(pts: PackedVector2Array, b: Rect2) -> PackedVector2Array:
		var o := PackedVector2Array()
		for p in pts:
			o.append(b.position + p * (b.size.x / 100.0))
		return o

	static func partial(pts: PackedVector2Array, f: float) -> PackedVector2Array:
		var total := 0.0
		for k in range(1, pts.size()):
			total += pts[k - 1].distance_to(pts[k])
		var want := total * clampf(f, 0.0, 1.0)
		var o := PackedVector2Array([pts[0]])
		var acc := 0.0
		for k in range(1, pts.size()):
			var sl := pts[k - 1].distance_to(pts[k])
			if acc + sl >= want:
				var t := 0.0 if sl < 0.0001 else (want - acc) / sl
				o.append(pts[k - 1].lerp(pts[k], t))
				return o
			acc += sl
			o.append(pts[k])
		return o

	func _ink(pts: PackedVector2Array, b: Rect2, col: Color, w: float) -> void:
		if pts.size() < 2:
			return
		var px := _px(pts, b)
		draw_polyline(px, col, w, true)
		draw_circle(px[0], w * 0.5, col)
		draw_circle(px[px.size() - 1], w * 0.5, col)

	func _gui_input(e: InputEvent) -> void:
		if not interactive:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_drag = true
				live = PackedVector2Array([to_unit(e.position)])
			elif _drag:
				_drag = false
				var out := live
				live = PackedVector2Array()
				queue_redraw()
				if out.size() >= 2:
					stroke_drawn.emit(BW.reduce(out))
			accept_event()
		elif e is InputEventMouseMotion and _drag:
			var u := to_unit(e.position)
			if live.is_empty() or live[live.size() - 1].distance_to(u) >= 1.2:
				if live.size() < 300:
					live.append(u)
				queue_redraw()
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var b := box()
		var side := b.size.x
		draw_rect(b, C_PAPER)
		if grid:
			var gc := Color(0.55, 0.3, 0.2, 0.35)
			draw_line(b.position + Vector2(side * 0.5, 0), b.position + Vector2(side * 0.5, side), gc, 1.0)
			draw_line(b.position + Vector2(0, side * 0.5), b.position + Vector2(side, side * 0.5), gc, 1.0)
			draw_line(b.position, b.position + Vector2(side, side), Color(gc, 0.18), 1.0)
			draw_line(b.position + Vector2(side, 0), b.position + Vector2(0, side), Color(gc, 0.18), 1.0)
		draw_rect(b, Color(0.55, 0.3, 0.2, 0.9), false, 2.0)
		var w := maxf(side * 0.07, 2.5)
		var font := get_theme_default_font()
		var fsz := clampi(int(side * 0.08), 12, 22)
		for i in strokes.size():
			var st: PackedVector2Array = strokes[i]
			if i < shown:
				_ink(st, b, C_INK, w)
			elif i == shown and part > 0.0:
				_ink(Glyph.partial(st, part), b, C_INK, w)
			elif ghost:
				var cur := i == shown
				_ink(st, b, Color(C_GUIDE, 0.42 if cur else 0.12), w * (0.8 if cur else 0.7))
		if ghost and shown < strokes.size():
			var cs: PackedVector2Array = strokes[shown]
			var sp := b.position + cs[0] * (side / 100.0)
			draw_circle(sp, maxf(side * 0.045, 5.0), C_LIVE)
			draw_circle(sp, maxf(side * 0.02, 2.0), Color.WHITE)
			if arrows and cs.size() >= 2:
				var ep := b.position + cs[cs.size() - 1] * (side / 100.0)
				var dir := (ep - (b.position + cs[cs.size() - 2] * (side / 100.0))).normalized()
				var perp := Vector2(-dir.y, dir.x)
				var hl := maxf(side * 0.07, 8.0)
				draw_polyline(PackedVector2Array([ep - dir * hl + perp * hl * 0.6, ep, ep - dir * hl - perp * hl * 0.6]), C_LIVE, 3.0, true)
			if hint_part >= 0.0:
				_ink(Glyph.partial(cs, hint_part), b, C_LIVE, w * 0.9)
		if numbers:
			for i in mini(strokes.size(), shown + (1 if ghost else 0)):
				var st2: PackedVector2Array = strokes[i]
				var np := b.position + st2[0] * (side / 100.0) + Vector2(-fsz * 0.9, -fsz * 0.2)
				np = np.clamp(b.position + Vector2(2, fsz), b.position + Vector2(side - fsz, side - 2))
				draw_string(font, np, str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, C_LIVE)
		if live.size() >= 2:
			_ink(live, b, C_LIVE, w * 0.85)


var args: Dictionary = {}
var easy := false
var mode := "home"
var _body: VBoxContainer
var _timer: Timer
var _glyph: Glyph = null
var _status: Label = null
var _msg: Label = null
var _tr: Dictionary = {}
var _gs: Dictionary = {}
var _ci := -1
var _answered := false
var _opt_btns: Array = []
var _fb_row: Control = null
var _watch_label: Label = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("brush_easy", false))
	var content := UI.page(self, Loc.t("bw_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if BW.count() == 0:
		_body.add_child(UI.label(Loc.t("bw_empty"), 26, UI.RED))
		return
	if args.has("watch"):
		open_watch(int(args["watch"]))
	elif args.has("write"):
		open_trace(int(args["write"]))
	elif bool(args.get("guess", false)):
		open_guess()
	else:
		_show_home()


func _clear() -> void:
	_timer.stop()
	_glyph = null
	_status = null
	_msg = null
	_fb_row = null
	_watch_label = null
	_opt_btns = []
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _cid(i: int) -> String:
	return str(BW.char_at(i).get("id", ""))


func stars_of(i: int) -> int:
	return int(_map("brush_stars").get(_cid(i), 0))


func best_of(i: int) -> int:
	return int(_map("brush_best").get(_cid(i), 0))


## True when every visible button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


func _scroll_box() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func _mk_glyph(ci: int, shown_all: bool) -> Glyph:
	var g := Glyph.new()
	g.strokes = BW.strokes(ci)
	g.shown = g.strokes.size() if shown_all else 0
	return g


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = "home"
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("bw_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("bw_intro2"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("bw_mode"), 22, UI.INDIGO))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	vb.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var sel := easy == mode_easy
		var mb := UI.button(("[x] " if sel else "[ ] ") + Loc.t("bw_mode_easy" if mode_easy else "bw_mode_normal"), func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		mrow.add_child(mb)
	var n := BW.count()
	var done := 0
	var total := 0
	for i in n:
		total += stars_of(i)
		if stars_of(i) >= 1:
			done += 1
	vb.add_child(UI.label(Loc.t("bw_progress") % [done, n, total], 20, UI.INDIGO))
	# guess quiz
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 10)
	vb.add_child(grow)
	var gb := UI.primary(UI.button(Loc.t("bw_guess"), open_guess, Vector2(150, 60)))
	grow.add_child(gb)
	var gl := Loc.t("bw_guess_new")
	if int(Save.get_v("brush_guess_best", 0)) > 0 or int(Save.get_v("brush_guess_stars", 0)) > 0:
		gl = Loc.t("bw_guess_row") % [int(Save.get_v("brush_guess_stars", 0)), int(Save.get_v("brush_guess_best", 0)), mini(BW.GUESS_Q, n)]
	var gtxt := UI.label(gl, 20, UI.INK)
	gtxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.add_child(gtxt)
	var first: Button = null
	for i in n:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var ic := _mk_glyph(i, true)
		ic.custom_minimum_size = Vector2(64, 64)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var ch: Dictionary = BW.char_at(i)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		info.add_child(UI.label(Loc.t("bw_row_info") % [str(ch["hv"]), Loc.pick(ch["meaning"])], 22, UI.INK))
		var st := stars_of(i)
		var tail := (Loc.t("bw_row_stars") % [st, best_of(i)]) if _map("brush_stars").has(_cid(i)) else Loc.t("bw_row_new")
		info.add_child(UI.label(tail, 18, Color(UI.INK, 0.8)))
		var wb := UI.button(Loc.t("bw_watch"), func(): open_watch(i), Vector2(110, 56))
		row.add_child(wb)
		var tb := UI.button(Loc.t("bw_write"), func(): open_trace(i), Vector2(110, 56))
		row.add_child(tb)
		if first == null and not _map("brush_stars").has(_cid(i)):
			first = tb
	vb.add_child(UI.label(Loc.t("bw_draft"), 16, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("brush_easy", easy)
	_show_home()


# ---- animation -----------------------------------------------------------------------------------

func _tick() -> void:
	if _glyph == null:
		_timer.stop()
		return
	if mode == "watch":
		_glyph.part += 0.12
		if _glyph.part >= 1.25:
			_glyph.shown += 1
			_glyph.part = 0.0
			if _glyph.shown >= _glyph.strokes.size():
				_timer.stop()
				if _watch_label:
					_watch_label.text = Loc.t("bw_watch_done") % _glyph.strokes.size()
			elif _watch_label:
				_watch_label.text = Loc.t("bw_watching") % [_glyph.shown + 1, _glyph.strokes.size()]
		_glyph.queue_redraw()
	elif mode == "trace":
		_glyph.hint_part += 0.1
		if _glyph.hint_part >= 1.3:
			_glyph.hint_part = -1.0
			_timer.stop()
		_glyph.queue_redraw()


# ---- watch ---------------------------------------------------------------------------------------

func _info_block(parent: Control, ci: int) -> void:
	var ch: Dictionary = BW.char_at(ci)
	parent.add_child(UI.label(Loc.t("bw_hv_line") % str(ch["hv"]), 24, UI.RED))
	parent.add_child(UI.label(Loc.t("bw_meaning_line") % Loc.pick(ch["meaning"]), 22, UI.INK))


func _story_block(parent: Control, ci: int) -> void:
	for f: Dictionary in BW.facts(ci):
		var tag := Loc.t("bw_kind_" + str(f.get("kind", "history")))
		parent.add_child(UI.label("[%s] %s" % [tag, Loc.pick(f)], 20, UI.INK))


func _side_column(row: HBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 0)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 1.2
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func open_watch(ci: int) -> void:
	if ci < 0 or ci >= BW.count():
		_show_home()
		return
	_clear()
	mode = "watch"
	_ci = ci
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	_glyph = _mk_glyph(ci, false)
	_glyph.custom_minimum_size = Vector2(200, 200)
	_glyph.grid = true
	row.add_child(_glyph)
	var side := _side_column(row)
	_info_block(side, ci)
	_watch_label = UI.label(Loc.t("bw_watching") % [1, _glyph.strokes.size()], 20, UI.INDIGO)
	side.add_child(_watch_label)
	side.add_child(UI.button(Loc.t("bw_replay"), func(): open_watch(ci), Vector2(0, 56)))
	var pb := UI.primary(UI.button(Loc.t("bw_practice"), func(): open_trace(ci), Vector2(0, 56)))
	side.add_child(pb)
	side.add_child(UI.button(Loc.t("bw_home"), _show_home, Vector2(0, 56)))
	_story_block(side, ci)
	side.add_child(UI.label(Loc.t("bw_draft"), 15, Color(UI.INK, 0.65)))
	_glyph.numbers = true
	_timer.start()


# ---- write ---------------------------------------------------------------------------------------

func open_trace(ci: int) -> void:
	if ci < 0 or ci >= BW.count():
		_show_home()
		return
	_clear()
	mode = "trace"
	_ci = ci
	_tr = BW.new_trace(ci, easy)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	_glyph = _mk_glyph(ci, false)
	_glyph.custom_minimum_size = Vector2(220, 220)
	_glyph.grid = true
	_glyph.ghost = true
	_glyph.arrows = easy
	_glyph.numbers = true
	_glyph.set_interactive(true)
	_glyph.stroke_drawn.connect(func(p: PackedVector2Array): stroke(p))
	row.add_child(_glyph)
	var side := _side_column(row)
	var ch: Dictionary = BW.char_at(ci)
	side.add_child(UI.label("%s: %s" % [str(ch["hv"]), Loc.pick(ch["meaning"])], 24, UI.RED))
	_status = UI.label("", 20, UI.INDIGO)
	side.add_child(_status)
	_msg = UI.label(Loc.t("bw_trace_help"), 20, UI.INK)
	side.add_child(_msg)
	side.add_child(UI.button(Loc.t("bw_hint"), show_hint, Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("bw_watch"), func(): open_watch(ci), Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("bw_exit"), _show_home, Vector2(0, 56)))
	_update_status()


func _update_status() -> void:
	if _status and not _tr.is_empty():
		_status.text = Loc.t("bw_stroke_of") % [mini(int(_tr["i"]) + 1, int(_tr["n"])), int(_tr["n"])]


func show_hint() -> void:
	if mode != "trace" or _glyph == null or bool(_tr.get("done", true)):
		return
	_glyph.hint_part = 0.0
	_timer.start()


## Hand a drawn stroke to the judge and show the outcome. Returns the judge result.
func stroke(pts: PackedVector2Array) -> Dictionary:
	if mode != "trace" or _tr.is_empty() or bool(_tr["done"]):
		return {"ok": false, "reason": "done"}
	var r := BW.submit(_tr, pts)
	var text := ""
	if bool(r["ok"]):
		text = Loc.t("bw_ok_auto" if bool(r["auto"]) else "bw_ok")
		Sfx.play("click" if bool(r["auto"]) else "good")
		if _glyph:
			_glyph.shown = int(_tr["i"])
			_glyph.hint_part = -1.0
			_glyph.queue_redraw()
	else:
		var why := str(r["reason"])
		text = (Loc.t("bw_err_order") % (int(_tr["i"]) + 1)) if why == "order" else Loc.t("bw_err_" + why)
		Sfx.play("bad")
	if _msg:
		_msg.text = text
	_update_status()
	if bool(_tr["done"]):
		_save_trace()
		get_tree().create_timer(0.8).timeout.connect(_after_trace_done)
	return r


func _after_trace_done() -> void:
	if mode == "trace" and bool(_tr.get("done", false)):
		show_trace_result()


func _save_trace() -> void:
	var id := _cid(_ci)
	var st := BW.trace_stars(_tr)
	var pc := BW.trace_percent(_tr)
	var stars := _map("brush_stars").duplicate()
	var best := _map("brush_best").duplicate()
	_tr["new_best"] = pc > int(best.get(id, 0))
	stars[id] = maxi(int(stars.get(id, 0)), st)
	best[id] = maxi(int(best.get(id, 0)), pc)
	Save.set_v("brush_stars", stars)
	Save.set_v("brush_best", best)
	Sfx.play("win")


func show_trace_result() -> void:
	_clear()
	mode = "result"
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("bw_done_title"), 34, UI.GREEN))
	var star_row := UI.stars(BW.trace_stars(_tr), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var line := Loc.t("bw_acc") % BW.trace_percent(_tr)
	line += " · " + Loc.t("bw_best_line") % best_of(_ci)
	if bool(_tr.get("new_best", false)):
		line += " · " + Loc.t("bw_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("bw_wrong_strokes") % int(_tr["wrong"]), 20, Color(UI.INK, 0.85)))
	if BW.trace_stars(_tr) < 3:
		vb.add_child(UI.label(Loc.t("bw_tip"), 20, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("bw_learned"), 24, UI.RED))
	_info_block(learn, _ci)
	_story_block(learn, _ci)
	learn.add_child(UI.label(Loc.t("bw_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.button(Loc.t("bw_again"), func(): open_trace(_ci), Vector2(0, 56))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	if _ci + 1 < BW.count():
		var nx := UI.primary(UI.button(Loc.t("bw_next_char"), func(): open_trace(_ci + 1), Vector2(0, 56)))
		nx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nx)
		nx.grab_focus()
	else:
		again.grab_focus()
	var ex := UI.button(Loc.t("bw_home"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)


# ---- guess ---------------------------------------------------------------------------------------

func open_guess() -> void:
	_gs = BW.new_guess(_rng.randi(), easy)
	mode = "guess"
	_show_question()


func _show_question() -> void:
	_clear()
	mode = "guess"
	_answered = false
	var q: Dictionary = (_gs["qs"] as Array)[int(_gs["i"])]
	var ans: Dictionary = BW.char_at(int(q["ans"]))
	_body.add_child(UI.label(Loc.t("bw_q_progress") % [int(_gs["i"]) + 1, int(_gs["n"]), int(_gs["right"])], 20, UI.INDIGO))
	var qt: String = (Loc.t("bw_q_meaning") % Loc.pick(ans["meaning"])) if int(q["kind"]) == 0 else (Loc.t("bw_q_reading") % str(ans["hv"]))
	_body.add_child(UI.label(qt, 26, UI.INK))
	if bool(_gs["easy"]) and int(q["kind"]) == 0:
		_body.add_child(UI.label(Loc.t("bw_q_easy_note") % str(ans["hv"]), 20, Color(UI.INK, 0.85)))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	for slot in 4:
		var s := slot
		var b := UI.button(str(slot + 1), func(): answer(s), Vector2(0, 96))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var g := _mk_glyph(int(q["opts"][slot]), true)
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		g.offset_left = 26.0
		b.add_child(g)
		row.add_child(b)
		_opt_btns.append(b)
	var fb := HBoxContainer.new()
	fb.add_theme_constant_override("separation", 10)
	_body.add_child(fb)
	_fb_row = fb
	_msg = UI.label("", 22, UI.INK)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fb.add_child(_msg)
	var nb := UI.primary(UI.button(Loc.t("bw_next"), _next_question, Vector2(150, 56)))
	nb.visible = false
	fb.add_child(nb)
	fb.set_meta("next", nb)
	var ex := UI.button(Loc.t("bw_exit"), _show_home, Vector2(110, 56))
	fb.add_child(ex)


## Answer the current question with option box `slot` (0-3). Returns true when right.
func answer(slot: int) -> bool:
	if mode != "guess" or _answered or _gs.is_empty():
		return false
	_answered = true
	var q: Dictionary = (_gs["qs"] as Array)[int(_gs["i"])]
	var correct_slot := (q["opts"] as Array).find(int(q["ans"]))
	var ok := BW.answer(_gs, slot)
	Sfx.play("good" if ok else "bad")
	if _msg:
		_msg.text = Loc.t("bw_right") if ok else Loc.t("bw_wrong") % (correct_slot + 1)
	for k in _opt_btns.size():
		var b: Button = _opt_btns[k]
		if k == correct_slot or (k == slot and not ok):
			var m := UI.mark("ok" if k == correct_slot else "bad", 28.0)
			m.position = Vector2(4, 4)
			b.add_child(m)
			b.text = (str(k + 1) + (" OK" if k == correct_slot else " X"))
	if _fb_row:
		var nb: Button = _fb_row.get_meta("next")
		nb.text = Loc.t("bw_see_result" if bool(_gs["done"]) else "bw_next")
		nb.visible = true
		nb.grab_focus()
	return ok


func _next_question() -> void:
	if bool(_gs.get("done", false)):
		_finish_guess()
	else:
		_show_question()


func _finish_guess() -> void:
	var st := BW.guess_stars(_gs)
	var right := int(_gs["right"])
	var old_best := int(Save.get_v("brush_guess_best", 0))
	var old_stars := int(Save.get_v("brush_guess_stars", 0))
	_gs["new_best"] = right > old_best
	Save.set_v("brush_guess_stars", maxi(st, old_stars))
	Save.set_v("brush_guess_best", maxi(right, old_best))
	Sfx.play("win" if st >= 1 else "lose")
	show_guess_result()


func show_guess_result() -> void:
	_clear()
	mode = "result"
	var st := BW.guess_stars(_gs)
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("bw_guess_win" if st >= 1 else "bw_guess_lose"), 34, UI.GREEN if st >= 1 else UI.RED))
	var star_row := UI.stars(st, 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var line := Loc.t("bw_guess_score") % [int(_gs["right"]), int(_gs["n"])]
	line += " · " + Loc.t("bw_guess_best") % int(Save.get_v("brush_guess_best", 0))
	if bool(_gs.get("new_best", false)):
		line += " · " + Loc.t("bw_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	if st < 1:
		vb.add_child(UI.label(Loc.t("bw_tip"), 20, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("bw_learned"), 24, UI.RED))
	for c: int in BW.guess_learned(_gs):
		var lr := HBoxContainer.new()
		lr.add_theme_constant_override("separation", 10)
		var ic := _mk_glyph(c, true)
		ic.custom_minimum_size = Vector2(72, 72)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lr.add_child(ic)
		var tb := VBoxContainer.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lr.add_child(tb)
		_info_block(tb, c)
		var fs: Array = BW.facts(c)
		if not fs.is_empty():
			var f: Dictionary = fs[0]
			tb.add_child(UI.label("[%s] %s" % [Loc.t("bw_kind_" + str(f.get("kind", "history"))), Loc.pick(f)], 20, UI.INK))
		learn.add_child(lr)
	learn.add_child(UI.label(Loc.t("bw_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("bw_play_again"), open_guess, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	again.grab_focus()
	var ex := UI.button(Loc.t("bw_home"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)
