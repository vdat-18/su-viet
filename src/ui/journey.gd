extends Control
## "Hành trình": every episode on one winding road, left to right, grouped by era.
## States are told by a drawn icon plus words (never colour alone, and no emoji font on web).

const ACCESS := preload("res://src/core/access.gd")

const STEP := 196.0  # horizontal distance between nodes
const EDGE := 130.0  # first / last node centre from the road's ends
const NODE := 128.0
const MID_Y := 214.0
const WAVE := 54.0
const ROAD_H := 396.0
const BANNER_H := 52.0
const CARD_H := 184.0
const PULSE_SEC := 1.4
const PULSE_AWAKE_SEC := 10.0  # the ring pulses this long after opening / the last touch, then rests (no redraws)

var args: Dictionary = {}
var _scroll: ScrollContainer
var _road: Control
var _card: PanelContainer
var _nodes: Array[Button] = []
var _next := -1  # index of the episode to do next, -1 when everything is finished
var _selected := -1
var _pulse: Control
var _time := 0.0
var _since_draw := 0.0
var _awake_left := PULSE_AWAKE_SEC
var _settled := false


func _ready() -> void:
	set_process(false)
	Sfx.music("menu")
	# Classroom mode keeps pupils on the lesson's own list (same rule as the timeline).
	if Save.in_class() and not bool(args.get("free", false)):
		var cl: Control = load("res://src/ui/classroom.gd").new()
		cl.set("args", {"mode": "class"})
		add_child(cl)
		UI.full(cl)
		return
	var content := UI.page(self, Loc.t("jr_title"), str(args.get("back", "menu")))
	if Data.episodes.is_empty():
		return
	# the full list (weapon, difficulty, shop, skip the story) stays one tap away, in the title row
	content.get_parent().get_child(0).add_child(UI.button(Loc.t("jr_list"), func(): Fx.goto("timeline"), Vector2(240, 56)))
	var nx := Data.next_episode()
	if not Save.episode_done(str(nx["id"])):
		_next = Data.episodes.find(nx)

	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0, ROAD_H)
	_scroll.follow_focus = true
	_scroll.scroll_deadzone = 16  # a slightly shaky tap is still a tap, a swipe scrolls
	content.add_child(_scroll)

	_road = Control.new()
	_road.custom_minimum_size = Vector2(EDGE * 2.0 + STEP * (Data.episodes.size() - 1), ROAD_H - 12.0)
	_road.mouse_filter = Control.MOUSE_FILTER_PASS
	_road.draw.connect(_draw_road)
	_scroll.add_child(_road)

	_add_banners()
	if _next >= 0:
		_add_marker()
	for i in Data.episodes.size():
		_add_node(i)
	for i in _nodes.size():
		var b := _nodes[i]
		b.focus_neighbor_left = b.get_path_to(_nodes[maxi(i - 1, 0)])
		b.focus_neighbor_right = b.get_path_to(_nodes[mini(i + 1, _nodes.size() - 1)])

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(0, CARD_H)
	content.add_child(_card)

	var start := _next if _next >= 0 else _nodes.size() - 1
	_select(start)
	# wait for layout (and for keynav's own first focus) before scrolling and focusing
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_nodes[start].grab_focus()
	_scroll.scroll_horizontal = int(maxf(0.0, _centre(start).x - _scroll.size.x * 0.5))


func _centre(i: int) -> Vector2:
	return Vector2(EDGE + STEP * i, MID_Y + WAVE * sin(i * PI * 0.5))


func _state(i: int) -> String:
	var ep: Dictionary = Data.episodes[i]
	if Save.episode_done(str(ep["id"])):
		return "done"
	if not Data.is_unlocked(ep):
		return "locked"
	return "next" if i == _next else "open"


func _stars(i: int) -> int:
	return int((Save.get_v("stars", {}) as Dictionary).get(Data.episodes[i]["id"], 0))


func _draw_road() -> void:
	var n := Data.episodes.size()
	var pts := PackedVector2Array()
	var walked := PackedVector2Array()
	var reached := _next if _next >= 0 else n - 1
	# the road runs a little past both ends; between nodes it is eased so it winds smoothly
	var stops: Array[Vector2] = [Vector2(0.0, MID_Y)]
	for i in n:
		stops.append(_centre(i))
	stops.append(Vector2(_road.custom_minimum_size.x, _centre(n - 1).y))
	for s in stops.size() - 1:
		for k in 12:
			var t := k / 12.0
			var p := Vector2(lerpf(stops[s].x, stops[s + 1].x, t), lerpf(stops[s].y, stops[s + 1].y, smoothstep(0.0, 1.0, t)))
			pts.append(p)
			if s <= reached:
				walked.append(p)
	pts.append(stops[stops.size() - 1])
	walked.append(stops[mini(reached + 1, stops.size() - 1)])
	_road.draw_polyline(pts, UI.INK, 46.0, true)
	_road.draw_polyline(pts, UI.PAPER_DARK, 38.0, true)
	if walked.size() > 1:
		_road.draw_polyline(walked, UI.GOLD, 38.0, true)
	for i in range(0, pts.size() - 1, 2):
		_road.draw_line(pts[i], pts[i + 1], Color(UI.INK, 0.55), 4.0, true)


## One banner per run of episodes sharing an era.
func _add_banners() -> void:
	var first := 0
	var n := Data.episodes.size()
	for i in range(1, n + 1):
		var era := Loc.pick(Data.episodes[first].get("era", ""))
		if i < n and Loc.pick(Data.episodes[i].get("era", "")) == era:
			continue
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UI.box(UI.INDIGO, UI.INK, 10, 3, 6))
		var l := UI.label(era, 15, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.max_lines_visible = 2
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.add_theme_constant_override("line_spacing", -4)
		l.custom_minimum_size = Vector2(0, BANNER_H - 8.0)
		l.clip_text = true
		p.add_child(l)
		p.position = Vector2(_centre(first).x - STEP * 0.5 + 4.0, 0.0)
		p.size = Vector2(STEP * (i - first) - 8.0, BANNER_H)
		_road.add_child(p)
		first = i


## "Tiếp theo" flag above the next node, with a ring that breathes unless motion is reduced.
func _add_marker() -> void:
	var c := _centre(_next)
	_pulse = Control.new()
	_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse.position = c
	_pulse.draw.connect(func():
		var k := fmod(_time, PULSE_SEC) / PULSE_SEC
		var still := _settled or ACCESS.reduce_motion()
		var r := NODE * 0.5 + (8.0 if still else 4.0 + 18.0 * k)
		_pulse.draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(UI.RED, 1.0 if still else 1.0 - k), 6.0, true)
		# pointer from the flag down to the node
		_pulse.draw_colored_polygon(PackedVector2Array([Vector2(-12, -NODE * 0.5 - 14), Vector2(12, -NODE * 0.5 - 14), Vector2(0, -NODE * 0.5 + 1)]), UI.RED))
	_road.add_child(_pulse)
	var flag := PanelContainer.new()
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flag.add_theme_stylebox_override("panel", UI.box(UI.RED, UI.INK, 10, 2, 8))
	flag.add_child(UI.label(Loc.t("jr_next"), 20, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, false))
	_road.add_child(flag)
	flag.reset_size()
	flag.position = Vector2(c.x - flag.size.x * 0.5, c.y - NODE * 0.5 - 12.0 - flag.size.y)
	set_process(not ACCESS.reduce_motion())


func _process(delta: float) -> void:
	_time += delta
	_since_draw += delta
	_awake_left -= delta
	if _awake_left <= 0.0:  # nobody is touching the page: draw the still ring once and stop (saves battery)
		_settled = true
		set_process(false)
		_pulse.queue_redraw()
		return
	if _since_draw >= 0.05:  # 20 redraws a second is plenty for a slow ring
		_since_draw = 0.0
		_pulse.queue_redraw()


## Any press or key wakes the pulse again for another PULSE_AWAKE_SEC.
func _input(e: InputEvent) -> void:
	if _pulse == null or ACCESS.reduce_motion():
		return
	if (e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed():
		_awake_left = PULSE_AWAKE_SEC
		if _settled:
			_settled = false
			set_process(true)


func _add_node(i: int) -> void:
	var ep: Dictionary = Data.episodes[i]
	var state := _state(i)
	var fill: Color = {"done": UI.GREEN, "next": UI.RED, "open": UI.PAPER, "locked": Color("b7a98c")}[state]
	var b := Button.new()
	b.size = Vector2(NODE, NODE)
	b.position = _centre(i) - b.size * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # lets a swipe that starts on a node scroll the road
	b.set_meta("tip", "%s - %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))])
	var round_box := func(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
		var s := UI.box(bg, border, int(NODE * 0.5), bw, 0)
		s.corner_detail = 16
		return s
	b.add_theme_stylebox_override("normal", round_box.call(fill, UI.INK, 5))
	b.add_theme_stylebox_override("hover", round_box.call(fill.lightened(0.1), UI.GOLD, 7))
	b.add_theme_stylebox_override("pressed", round_box.call(fill.darkened(0.15), UI.INK, 5))
	var ring: StyleBoxFlat = round_box.call(Color(0, 0, 0, 0), UI.GOLD, 10)
	ring.set_expand_margin_all(6.0)
	ring.set_corner_radius_all(int(NODE * 0.5) + 6)
	b.add_theme_stylebox_override("focus", ring)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(icon)
	icon.draw.connect(_draw_icon.bind(icon, state))
	b.add_child(icon)
	b.pressed.connect(func():
		Sfx.play("click")
		_select(i, true))
	_road.add_child(b)
	_nodes.append(b)

	var under := VBoxContainer.new()
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_theme_constant_override("separation", -2)
	under.position = _centre(i) + Vector2(-STEP * 0.5, NODE * 0.5 + 6.0)
	under.size = Vector2(STEP, 0)
	var text: String = Loc.t("jr_done") % _stars(i) if state == "done" else Loc.t("jr_" + state)
	for line: String in [Loc.t("jr_lesson") % (i + 1), text]:
		var l := UI.label(line, 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.add_theme_font_override("font", UI.FONT_STRONG)
		l.add_theme_color_override("font_outline_color", UI.PAPER)
		l.add_theme_constant_override("outline_size", 8)
		under.add_child(l)
	if state == "done":
		under.add_child(UI.stars(_stars(i), 18.0))
	_road.add_child(under)


## Tick (done), padlock (locked), play triangle (next), open book (open).
func _draw_icon(c: Control, state: String) -> void:
	var s := c.size.x
	var at := func(x: float, y: float) -> Vector2: return Vector2(x, y) * s
	match state:
		"done":
			c.draw_polyline(PackedVector2Array([at.call(0.27, 0.52), at.call(0.43, 0.68), at.call(0.74, 0.34)]), UI.PAPER, s * 0.11, true)
		"next":
			c.draw_colored_polygon(PackedVector2Array([at.call(0.37, 0.27), at.call(0.75, 0.5), at.call(0.37, 0.73)]), UI.PAPER)
		"locked":
			c.draw_arc(at.call(0.5, 0.43), s * 0.14, PI, TAU, 20, UI.INK, s * 0.07, true)
			c.draw_rect(Rect2(at.call(0.29, 0.43), at.call(0.42, 0.31)), UI.INK)
			c.draw_circle(at.call(0.5, 0.57), s * 0.045, UI.PAPER)
		_:
			for side: float in [-1.0, 1.0]:
				c.draw_polyline(PackedVector2Array([at.call(0.5, 0.36), at.call(0.5 + side * 0.25, 0.3), at.call(0.5 + side * 0.25, 0.64), at.call(0.5, 0.7), at.call(0.5, 0.36)]), UI.INK, s * 0.045, true)


func _select(i: int, from_press: bool = false) -> void:
	_selected = i
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	var ep: Dictionary = Data.episodes[i]
	var locked := _state(i) == "locked"
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	_card.add_child(hb)
	var pic := UI.tex_rect(str(ep.get("art", {}).get("card", "title")))
	pic.custom_minimum_size = Vector2(240, 150)
	if locked:
		pic.modulate = Color(0.4, 0.4, 0.45)
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	hb.add_child(vb)
	vb.add_child(UI.label(Loc.pick(ep.get("title", "")), 28, UI.RED))
	vb.add_child(UI.label("%s · %s" % [Loc.t("jr_lesson") % (i + 1), Loc.pick(ep.get("year", ""))], 22))
	var node := _nodes[i]
	if locked:
		var prev: Dictionary = Data.episodes[i - 1]
		var why := Loc.t("jr_need") % [i, Loc.pick(prev.get("title", ""))]
		if _next >= 0 and _next != i - 1:
			why += " " + Loc.t("jr_now") % [_next + 1, Loc.pick(Data.episodes[_next].get("title", ""))]
		vb.add_child(UI.label(why, 22))
		node.focus_neighbor_bottom = NodePath("")
		return
	var play := UI.primary(UI.button(Loc.t("jr_play"), func():
		Fx.goto("story", {"episode": ep["id"], "beats": "intro", "then": "run"}), Vector2(220, 80)))
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play.add_theme_font_size_override("font_size", 30)
	hb.add_child(play)
	play.focus_neighbor_top = play.get_path_to(node)
	node.focus_neighbor_bottom = node.get_path_to(play)
	if from_press:
		play.grab_focus()
