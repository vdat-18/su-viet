extends Control
## "Chèo thuyền qua dòng sử": a boat on three lanes dodges rocks and, at each gate, steers into the
## lane with the right answer. About 75-85 seconds, no way to lose. Rules: core/river_logic.gd.
## Every shape is drawn once on its own node; during play only node transforms change.
## Args: back (default "minigames"). Writes Save "river_best".

const Logic = preload("res://src/core/river_logic.gd")
const Access = preload("res://src/core/access.gd")
const Haptics = preload("res://src/core/haptics.gd")

const SAVE_KEY := "river_best"
const BOAT_X := 150.0        # boat centre
const NOSE := 80.0           # half the boat length: where a gate is met
const SIGN_W := 430.0
const ROCK_BOX := Vector2(120, 120)
const BANK := 16.0
const SWIPE := 40.0
const GLIDE := 12.0
const RIPPLE := 240.0        # ripple pattern repeats every this many pixels
const FLOW := 150.0
const WATER := Color("5f93a8")
const WATER_DARK := Color("4d7f95")
const FOAM := Color(0.96, 0.93, 0.84, 0.5)
const WOOD := Color("8a5a2c")
const STONE := Color("6d675e")

enum State { READY, PLAY, PAUSED, OVER }

var args: Dictionary = {}
var logic: Logic
var _state := State.READY
var _questions: Array = []
var _next_q := 0
var _q: Dictionary = {}
var _gate: Dictionary = {}

var _field: Control
var _water: Control
var _ripples: Control
var _boat: Control
var _rocks: Array[Control] = []
var _gate_box: Control
var _signs: Array[PanelContainer] = []
var _sign_labels: Array[Label] = []
var _head: Label
var _sub: Label
var _score: Label
var _clock: Label
var _pause_btn: Button
var _card: PanelContainer
var _card_title: Label
var _card_text: Label
var _go: Button
var _shown_score := -1
var _shown_time := -1
var _boat_y := 0.0
var _flow := 0.0
var _drag_from := Vector2.INF
var _stick_dir := 0


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("rv_title"), str(args.get("back", "minigames")))
	content.add_theme_constant_override("separation", 8)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	content.add_child(top)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var banner := UI.panel(words)
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.custom_minimum_size = Vector2(0, 132)
	top.add_child(banner)
	_head = UI.label("", 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_sub = UI.label("", 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.max_lines_visible = 2
	words.add_child(_head)
	words.add_child(_sub)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(190, 0)
	top.add_child(side)
	_score = UI.label("", 24, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
	_clock = UI.label("", 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	_pause_btn = UI.button(Loc.t("rv_pause"), pause, Vector2(190, 56))
	_pause_btn.focus_mode = Control.FOCUS_NONE  # the arrows steer
	side.add_child(_score)
	side.add_child(_clock)
	side.add_child(_pause_btn)

	_field = Control.new()
	_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_field.clip_contents = true
	_field.gui_input.connect(_on_field_input)
	content.add_child(_field)
	_water = _sprite(_field)
	_water.draw.connect(_draw_water)
	_ripples = _sprite(_field)
	_ripples.draw.connect(_draw_ripples)
	_gate_box = _sprite(_field)
	_gate_box.draw.connect(_draw_gate)
	for i in Logic.LANES:
		var l := UI.label("", 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(SIGN_W - 40.0, 0)  # without a width, wrapped text asks for a huge height
		var p := UI.panel(l)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gate_box.add_child(p)
		_signs.append(p)
		_sign_labels.append(l)
	for i in Logic.POOL:
		var rock := _sprite(_field)
		rock.draw.connect(_draw_rock.bind(rock))
		rock.visible = false
		_rocks.append(rock)
	_boat = _sprite(_field)
	_boat.draw.connect(_draw_boat)
	_build_card()
	_field.resized.connect(_layout)
	reset()
	_show_card("rv_title", Loc.t("rv_intro"), "rv_start")


func _sprite(parent: Control) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _build_card() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_card = UI.panel(v)
	_card_title = UI.label("", 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	_card_text = UI.label("", 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_card_text.custom_minimum_size = Vector2(600, 0)
	_go = UI.primary(UI.button("", _on_go, Vector2(260, 60)))
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_card_title)
	v.add_child(_card_text)
	v.add_child(_go)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(center)
	center.add_child(_card)
	_field.add_child(center)


func _show_card(title_key: String, text: String, button_key: String) -> void:
	_card_title.text = Loc.t(title_key)
	_card_text.text = text
	_go.text = Loc.t(button_key)
	_card.visible = true
	_pause_btn.disabled = true
	_go.grab_focus.call_deferred()


# ---------------------------------------------------------------- game

## A fresh river, waiting for Start.
func reset() -> void:
	logic = Logic.new()
	var reached := {}
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		if Save.episode_done(id) or (ep.get("codex", []) as Array).any(func(c): return Save.has_codex(c["id"])):
			reached[id] = true
	_questions = Logic.question_order(Data.quiz, reached, logic.rng)
	_next_q = 0
	_state = State.READY
	_shown_score = -1
	_shown_time = -1
	_gate_box.visible = false
	for r in _rocks:
		r.visible = false
	_say(Loc.t("rv_go"), Loc.t("rv_keys"))
	_update_hud()
	_layout()


func start() -> void:
	if _state == State.READY:
		_say(Loc.t("rv_rocks"), "")
	_state = State.PLAY
	_card.visible = false
	_pause_btn.disabled = false
	_go.release_focus()


func pause() -> void:
	if _state != State.PLAY:
		return
	_state = State.PAUSED
	_drag_from = Vector2.INF
	_show_card("rv_paused", Loc.t("rv_paused_text"), "rv_resume")


func _on_go() -> void:
	if _state == State.OVER:
		reset()
	start()


func _say(head: String, sub: String, color: Color = UI.INDIGO) -> void:
	_head.text = head
	_sub.text = sub
	_sub.visible = sub != ""
	_head.add_theme_color_override("font_color", color)


func _process(delta: float) -> void:
	if _state == State.PLAY:
		advance(minf(delta, 0.05))  # a hitch never teleports a rock into the boat


func advance(dt: float) -> void:
	var ev := logic.step(dt)
	if ev & Logic.EV_GATE:
		_open_gate()
	if ev & Logic.EV_HIT:
		Sfx.play("bad")
		Haptics.tap()
	if ev & (Logic.EV_RIGHT | Logic.EV_WRONG):
		_close_gate(ev & Logic.EV_RIGHT != 0)
	if ev & Logic.EV_ROCKS:
		_gate_box.visible = false
		_say(Loc.t("rv_rocks"), "")
	if not Access.reduce_motion():
		_flow = fmod(_flow + FLOW * dt, RIPPLE)
	_boat_y = lerpf(_boat_y, _lane_y(logic.lane), minf(1.0, GLIDE * dt))
	_place()
	_update_hud()
	if ev & Logic.EV_END:
		_finish()


func _open_gate() -> void:
	if _questions.is_empty():
		return
	_q = _questions[_next_q % _questions.size()]
	_next_q += 1
	_gate = Logic.gate_choices(_q, logic.rng)
	var chars := Loc.pick(_q["q"]).length()
	for i in Logic.LANES:
		var s := Loc.pick(_gate["choices"][i])
		chars += s.length()
		_sign_labels[i].text = s
		_signs[i].modulate = Color.WHITE
	logic.open_gate(int(_gate["answer"]), chars)
	_say(Loc.pick(_q["q"]), Loc.pick(_q["q"], Loc.other()) if Loc.bilingual else "")
	_gate_box.visible = true
	_layout_signs()


func _close_gate(ok: bool) -> void:
	if _gate.is_empty():
		return
	for i in Logic.LANES:
		_signs[i].modulate = Color.WHITE if i == logic.gate_answer else Color(1, 1, 1, 0.25)
	var correct := Loc.pick(_gate["choices"][logic.gate_answer])
	_say(Loc.t("rv_right" if ok else "rv_wrong") % correct, Loc.pick(_q.get("explain", "")), UI.GREEN if ok else UI.INDIGO)
	if ok:
		Sfx.play("good")
		Haptics.good()


func _finish() -> void:
	_state = State.OVER
	var best := int(Save.get_v(SAVE_KEY, 0))
	var improved := logic.score > best
	if improved:
		best = logic.score
		Save.set_v(SAVE_KEY, best)
		Save.save()
	Sfx.play("win")
	logic.safe = 0.0  # the boat comes to rest upright
	_place()
	var text := "%s\n%s\n%s" % [Loc.t("rv_score") % logic.score, Loc.t("rv_gates") % [logic.right, logic.gates],
		Loc.t("rv_new_best") if improved else Loc.t("rv_best") % best]
	_say(Loc.t("rv_done"), "")
	_show_card("rv_done", text, "rv_again")


func _update_hud() -> void:
	if logic.score != _shown_score:
		_shown_score = logic.score
		_score.text = Loc.t("rv_score") % _shown_score
	var left := maxi(0, ceili(Logic.RUN_TIME - logic.time))
	if left != _shown_time:
		_shown_time = left
		_clock.text = Loc.t("rv_left") % left if left > 0 else Loc.t("rv_last")


# ---------------------------------------------------------------- input

## Arrows, W/S, d-pad and stick. Taken before focus navigation, only while the boat is moving.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	var pad_start: bool = event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START
	if (pad_start or (event is InputEventKey and event.keycode == KEY_P)) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _state == State.PLAY:
			pause()
		else:
			_on_go()
		return
	if _state != State.PLAY:
		return
	var dir := 0
	if event.is_action("ui_up") or (event is InputEventKey and event.keycode == KEY_W):
		dir = -1
	elif event.is_action("ui_down") or (event is InputEventKey and event.keycode == KEY_S):
		dir = 1
	else:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion:  # one push of the stick = one lane
		var now := dir if absf((event as InputEventJoypadMotion).axis_value) > 0.5 else 0
		if now != 0 and now != _stick_dir:
			logic.move(now)
		_stick_dir = now
	elif event.is_pressed() and not event.is_echo():
		logic.move(dir)


## Tap a lane, or swipe up / down (touch arrives as emulated mouse events).
func _on_field_input(event: InputEvent) -> void:
	if _state != State.PLAY:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = event.position
		elif _drag_from != Vector2.INF:  # not a swipe: a tap
			logic.set_lane(int((_drag_from.y - BANK) / _lane_h()))
			_drag_from = Vector2.INF
	elif event is InputEventMouseMotion and _drag_from != Vector2.INF:
		var dy: float = event.position.y - _drag_from.y
		if absf(dy) >= SWIPE:
			logic.move(1 if dy > 0.0 else -1)
			_drag_from = Vector2.INF


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		pause()


# ---------------------------------------------------------------- layout and drawing

func _lane_h() -> float:
	return maxf(1.0, (_field.size.y - BANK * 2.0) / Logic.LANES)


func _lane_y(l: int) -> float:
	return BANK + _lane_h() * (l + 0.5)


func _layout() -> void:
	_boat_y = _lane_y(logic.lane)
	_water.size = _field.size
	var k := minf(1.0, _lane_h() / 110.0)
	_boat.scale = Vector2(k, k)
	for c: Control in [_water, _ripples, _gate_box, _boat]:
		c.queue_redraw()
	# a Control is culled by its own rectangle, so the moving nodes must cover what they draw
	_ripples.size = _field.size + Vector2(RIPPLE * 2.0, 0)
	for r in _rocks:
		r.size = ROCK_BOX
		r.queue_redraw()
	_layout_signs()
	_place()


func _layout_signs() -> void:
	var h := _lane_h()
	for i in _signs.size():
		var p := _signs[i]
		p.custom_minimum_size = Vector2(SIGN_W, h - 14.0)
		p.size = p.custom_minimum_size
		p.position = Vector2(0, _lane_y(i) - p.size.y * 0.5)


func _place() -> void:
	var span := _field.size.x - BOAT_X
	var calm := Access.reduce_motion()
	_boat.position = Vector2(BOAT_X, _boat_y + (0.0 if calm else sin(logic.time * 3.0) * 3.0))
	# a bumped boat rocks from side to side
	_boat.rotation = 0.0 if calm else sin(logic.safe * 22.0) * 0.18 * logic.safe
	_boat.modulate.a = 0.6 if logic.safe > 0.0 else 1.0
	_ripples.position.x = -_flow
	for i in Logic.POOL:
		var l := logic.rock_lane[i]
		var r := _rocks[i]
		r.visible = l >= 0
		if l >= 0:
			r.position = Vector2(BOAT_X + logic.rock_u[i] * span, _lane_y(l)) - ROCK_BOX * 0.5
	if _gate_box.visible:  # u = 1: signs fully on screen; u = 0: they reach the bow
		_gate_box.position.x = lerpf(BOAT_X + NOSE, _field.size.x - SIGN_W - 8.0, logic.gate_u)


func _draw_water() -> void:
	var s := _water.size
	_water.draw_rect(Rect2(Vector2.ZERO, s), WATER)
	_water.draw_rect(Rect2(0, BANK + _lane_h(), s.x, _lane_h()), WATER_DARK)
	for y: float in [0.0, s.y - BANK]:
		_water.draw_rect(Rect2(0, y, s.x, BANK), UI.GREEN)
	_water.draw_rect(Rect2(Vector2.ZERO, s), UI.INK, false, 3.0)


## One batched call for the lane marks and one for the little waves.
func _draw_ripples() -> void:
	var lines := PackedVector2Array()
	var waves := PackedVector2Array()
	var h := _lane_h()
	var x := 0.0
	while x < _field.size.x + RIPPLE:
		for k in [1, 2]:
			var y: float = BANK + h * k
			for d: float in [0.0, 80.0, 160.0]:
				lines.append_array(PackedVector2Array([Vector2(x + d, y), Vector2(x + d + 40.0, y)]))
		for k in Logic.LANES:
			var at := Vector2(x + 70.0 * k + 20.0, _lane_y(k) + h * (0.28 if k != 1 else -0.28))
			waves.append_array(PackedVector2Array([at, at + Vector2(16, -7), at + Vector2(16, -7), at + Vector2(32, 0)]))
		x += RIPPLE
	_ripples.draw_multiline(lines, FOAM, 4.0)
	_ripples.draw_multiline(waves, FOAM, 3.0)


## The line of the gate with a post between the lanes.
func _draw_gate() -> void:
	var h := _lane_h()
	_gate_box.draw_rect(Rect2(-10, BANK, 8, h * Logic.LANES), WOOD)
	for k in Logic.LANES + 1:
		_gate_box.draw_circle(Vector2(-6, BANK + h * k), 11.0, UI.RED)


func _draw_rock(c: Control) -> void:
	var r := minf(46.0, _lane_h() * 0.34)
	c.draw_set_transform(ROCK_BOX * 0.5)
	c.draw_arc(Vector2(0, r * 0.35), r * 1.15, 0.1, PI - 0.1, 16, FOAM, 4.0)
	var pts := PackedVector2Array([Vector2(-1.1, 0.45), Vector2(-0.75, -0.35), Vector2(-0.2, -0.85),
		Vector2(0.45, -0.6), Vector2(1.05, 0.05), Vector2(0.9, 0.55), Vector2(-0.2, 0.7)])
	for i in pts.size():
		pts[i] *= r
	c.draw_colored_polygon(pts, STONE)
	pts.append(pts[0])
	c.draw_polyline(pts, UI.INK, 3.0)


## A wooden boat seen from above, pointing right, with a rower in a conical hat.
func _draw_boat() -> void:
	var hull := PackedVector2Array([Vector2(NOSE, 0), Vector2(44, -26), Vector2(-48, -28), Vector2(-NOSE, -8),
		Vector2(-NOSE, 8), Vector2(-48, 28), Vector2(44, 26)])
	_boat.draw_line(Vector2(-8, -50), Vector2(8, 50), UI.INK, 7.0)
	_boat.draw_colored_polygon(hull, WOOD)
	hull.append(hull[0])
	_boat.draw_polyline(hull, UI.INK, 4.0)
	_boat.draw_line(Vector2(34, -22), Vector2(34, 22), UI.INK, 4.0)
	_boat.draw_circle(Vector2(-6, 0), 22.0, UI.PAPER_DARK)
	_boat.draw_arc(Vector2(-6, 0), 22.0, 0.0, TAU, 24, UI.INK, 3.0)
	_boat.draw_circle(Vector2(-6, 0), 6.0, UI.GOLD)
	_boat.draw_rect(Rect2(-68, -9, 22, 18), UI.RED)
