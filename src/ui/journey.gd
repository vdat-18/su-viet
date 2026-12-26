extends Control
## "Hành trình": every episode on one winding road, left to right, grouped by era. The road behind you is inked in
## gold and each finished lesson is a round print with a red seal (docs/ui/05-chon-bai-dong-thoi-gian.md, 2a and 6).
## States are told by a drawn icon plus words (never colour alone, and no emoji font on web).
## args: back, free (skip the classroom redirect), celebrate (id of the episode just finished).

const ACCESS := preload("res://src/core/access.gd")
const HUB := preload("res://src/ui/hub_parts.gd")  # rounded prints in an ink frame
const THUMBS := preload("res://src/ui/thumbs.gd")
const LEARN := preload("res://src/core/learn.gd")

const STEP := 216.0  # horizontal distance between nodes
const EDGE := 130.0  # first / last node centre from the road's ends
const NODE := 120.0
const MID_Y := 220.0
const WAVE := 36.0
const ROAD_H := 396.0
const BANNER_H := 60.0
const CARD_H := 184.0
const PIC := Vector2(240, 150)
const RAIL_Y := 30.0  # the plates hang on this line; the printed map starts under it
const BAND := 7.0      # side of a carved disc, ink edge included
const PIC_R := 49.0    # radius of the round picture
const PIC_CROP := 0.46 # half the shown share of the picture's height: leaves printed borders out
const SEAL := 44.0
const SEAL_TILT := -4.0
const PULSE_SEC := 1.4
const PULSE_AWAKE_SEC := 5.6  # the ring pulses this long after opening / the last touch, then rests (no redraws)
const ART_PX := 160           # width of the small copies shown in the medallions
const ART_BUDGET_MS := 8

const POINTER: PackedVector2Array = [Vector2(-12, -NODE * 0.5 - 14), Vector2(12, -NODE * 0.5 - 14), Vector2(0, -NODE * 0.5 + 1)]
const PLAY: PackedVector2Array = [Vector2(46, 34), Vector2(88, 60), Vector2(46, 86)]
const TICK: PackedVector2Array = [Vector2(12, 23), Vector2(19, 30), Vector2(32, 14)]
const BOOK_L: PackedVector2Array = [Vector2(60, 43), Vector2(32, 36), Vector2(32, 77), Vector2(60, 84), Vector2(60, 43)]
const BOOK_R: PackedVector2Array = [Vector2(60, 43), Vector2(88, 36), Vector2(88, 77), Vector2(60, 84), Vector2(60, 43)]

static var _known_done := -1  # lessons finished when the map was last open in this session; -1 = not opened yet
static var _known_ids := {}
static var _round_pics := {}  # art name -> small ImageTexture (at most one per episode, 70 KB each)
static var _known_path := ""  # the pupil profile those belong to

var args: Dictionary = {}
var _scroll: ScrollContainer
var _road: Control
var _walked: Control   # clips the gold copy of the road: only its width changes
var _card: PanelContainer
var _nodes: Array[Button] = []
var _icons: Array[Control] = []
var _seals: Array[Control] = []  # null where the lesson is not finished
var _tags: Array[Label] = []
var _looks: Array[String] = []   # what a node shows; differs from its state only during the success sequence
var _pics: Array[Texture2D] = []
var _uvs: Array[PackedVector2Array] = []
var _next := -1  # index of the episode to do next, -1 when everything is finished
var _selected := -1
var _pulse: Control
var _flag: Control
var _time := 0.0
var _since_draw := 0.0
var _awake_left := PULSE_AWAKE_SEC
var _settled := false
var _art_jobs: Array = []        # node indexes still waiting for their picture, nearest first
var _pts := PackedVector2Array()   # the road
var _dash := PackedVector2Array()  # its centre dashes, as line pairs
var _dashes: Strokes               # the same as one mesh, inked twice: plain, and over the gold
var _posters: Array[Array] = []  # per node the parts still hidden because it was never near the view
var _eras: Array[Label] = []  # names on the plates; meta "ink" = printed width
var _hill_i := PackedInt32Array()  # two ranges of hills behind the road, as one mesh
var _hill_p := PackedVector2Array()
var _hill_c := PackedColorArray()
var _ridges: Array[PackedVector2Array] = []
var _posts: Array[PackedVector2Array] = []  # lozenge of each era post
var _disc := PackedVector2Array()
var _fx: Tween          # the success sequence while it runs
var _celebrated := -1   # episode it was (or is) played for
var _tag_on: StyleBoxFlat
var _tag_off: StyleBoxEmpty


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
	var head := content.get_parent().get_child(0)
	head.add_child(_star_chip())
	# the full list (weapon, difficulty, shop, skip the story) stays one tap away, in the title row
	head.add_child(UI.button(Loc.t("jr_list"), func(): Fx.goto("timeline"), Vector2(240, 56)))
	var nx := Data.next_episode()
	if not Save.episode_done(str(nx["id"])):
		_next = Data.episodes.find(nx)
	var won := _fresh_win()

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
	_build_road()
	_build_hills()
	_road.draw.connect(_draw_road)
	_scroll.add_child(_road)
	_add_walked()

	_add_banners()
	if _next >= 0:
		_add_marker()
	_build_node_parts()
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
	_show_near(maxf(0.0, _centre(start).x - get_viewport_rect().size.x * 0.5), get_viewport_rect().size.x)
	_select(start)
	if won >= 0:
		_hold(won)
	else:
		_entrance(start)
	# wait for layout (and for keynav's own first focus) before scrolling and focusing
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_nodes[start].grab_focus()
	var mid := _centre(start).x
	if won >= 0 and absi(start - won) <= 1:
		mid = (mid + _centre(won).x) * 0.5
	_scroll.get_h_scroll_bar().value_changed.connect(_slide_names)
	_scroll.resized.connect(func(): _slide_names(_scroll.scroll_horizontal))
	_scroll.scroll_horizontal = _scroll_for(mid)
	_slide_names(_scroll.scroll_horizontal)
	if won >= 0:
		_celebrate(won)
	_art_jobs.sort_custom(func(a: int, b: int) -> bool: return absi(a - start) < absi(b - start))
	await _fill_art()
	for d in _nodes.size():  # then the lessons far from the view, two a frame, so that scrolling never waits for them
		if not is_inside_tree():
			return
		_show_node(start - d)
		_show_node(start + d)
		await get_tree().process_frame


# ---- facts ---------------------------------------------------------------------------------------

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


## Index of a lesson finished since the map was last open (or named by args.celebrate), else -1.
func _fresh_win() -> int:
	var seen := _known_done >= 0 and _known_path == Save.path
	var asked := str(args.get("celebrate", ""))
	var ids := {}
	var hit := -1
	for i in Data.episodes.size():
		var id := str(Data.episodes[i]["id"])
		if not Save.episode_done(id):
			continue
		ids[id] = true
		if (seen or id == asked) and not (seen and _known_ids.has(id)):
			hit = i
	_known_done = ids.size()
	_known_ids = ids
	_known_path = Save.path
	return hit


func _scroll_for(x: float) -> int:
	return int(maxf(0.0, x - _scroll.size.x * 0.5))


func _strong() -> Font:
	return ACCESS.font(UI.FONT_STRONG, "strong")


func _body() -> Font:
	return ACCESS.font(UI.FONT_BODY, "body")


# ---- road ----------------------------------------------------------------------------------------

func _build_road() -> void:
	var n := Data.episodes.size()
	# the road runs a little past both ends; between nodes it is eased so it winds smoothly
	var stops: Array[Vector2] = [Vector2(0.0, MID_Y)]
	for i in n:
		stops.append(_centre(i))
	stops.append(Vector2(_road.custom_minimum_size.x, _centre(n - 1).y))
	for s in stops.size() - 1:
		for k in 12:
			var t := k / 12.0
			_pts.append(Vector2(lerpf(stops[s].x, stops[s + 1].x, t), lerpf(stops[s].y, stops[s + 1].y, smoothstep(0.0, 1.0, t))))
	_pts.append(stops[stops.size() - 1])
	# dashes of 10, gaps of 10, measured along the road
	var left := 10.0
	var on := true
	for i in _pts.size() - 1:
		var a := _pts[i]
		var b := _pts[i + 1]
		var dist := a.distance_to(b)
		var at := 0.0
		while dist - at > 0.001:
			var go := minf(left, dist - at)
			if on:
				_dash.append(a.lerp(b, at / dist))
				_dash.append(a.lerp(b, (at + go) / dist))
			at += go
			left -= go
			if left <= 0.001:
				left = 10.0
				on = not on
	_dashes = Strokes.new()
	for i in range(0, _dash.size(), 2):
		_dashes.line(_dash[i], _dash[i + 1], 3.0)


## Many smooth lines as one mesh with the same soft edge. The engine keeps a mesh on the graphics card, but sends
## each of its own smooth lines again in every drawn frame: 3 MB a frame for the dashes of this road.
class Strokes:
	const SOFT := 1.25  # how far the engine lets a smooth edge fade out
	var idx := PackedInt32Array()
	var pts := PackedVector2Array()

	func line(a: Vector2, b: Vector2, width: float) -> void:
		var k := pts.size()
		var along := a.direction_to(b)
		var side := along.orthogonal() * width * 0.5
		var s2 := side.normalized() * SOFT
		var a2 := along * SOFT
		pts.append_array([a + side, b + side, b - side, a - side,
			a + side + s2 - a2, b + side + s2 + a2, b - side - s2 + a2, a - side - s2 - a2])
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3,
			k, k + 4, k + 5, k, k + 5, k + 1, k + 1, k + 5, k + 6, k + 1, k + 6, k + 2,
			k + 2, k + 6, k + 7, k + 2, k + 7, k + 3, k + 3, k + 7, k + 4, k + 3, k + 4, k])

	func draw(on: CanvasItem, ink: Color) -> void:
		var clear := Color(ink, 0.0)
		var one := PackedColorArray([ink, ink, ink, ink, clear, clear, clear, clear])
		var cols := PackedColorArray()
		for n in pts.size() / 8:
			cols.append_array(one)
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, cols)


## Folk-print hills between the rail and the road: far ones indigo, near ones green.
func _build_hills() -> void:
	if ACCESS.high_contrast() or ACCESS.dyslexia():
		return
	for far: bool in [true, false]:
		var ridge := PackedVector2Array()
		var from := _hill_p.size()
		for p in _pts:
			var top := 156.0 - 50.0 * absf(sin(p.x * PI / 330.0)) if far else 196.0 - 42.0 * absf(sin(p.x * PI / 230.0 + 0.9))
			var at := Vector2(p.x, minf(top, p.y))
			ridge.append(at)
			_hill_p.append(at)
			_hill_p.append(p)
			for k in 2:
				_hill_c.append(UI.WASH_INDIGO if far else UI.WASH_JADE)
		for i in _pts.size() - 1:
			var a := from + i * 2
			_hill_i.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
		_ridges.append(ridge)


func _road_y(x: float) -> float:
	for i in _pts.size() - 1:
		if _pts[i + 1].x >= x:
			return lerpf(_pts[i].y, _pts[i + 1].y, clampf((x - _pts[i].x) / maxf(_pts[i + 1].x - _pts[i].x, 0.01), 0.0, 1.0))
	return _pts[_pts.size() - 1].y


func _draw_road() -> void:
	var w := _road.custom_minimum_size.x
	var foot := _road.custom_minimum_size.y - 2.0
	_road.draw_rect(Rect2(0, RAIL_Y, w, foot - RAIL_Y), UI.PAPER_LIGHT)  # clean paper: names read well over it
	if not _hill_i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_road.get_canvas_item(), _hill_i, _hill_p, _hill_c)
		for r in _ridges:
			_road.draw_polyline(r, UI.INK_SOFT, 2.0, true)
	_road.draw_line(Vector2(0, RAIL_Y), Vector2(w, RAIL_Y), UI.INK, 3.0)
	_road.draw_line(Vector2(0, foot), Vector2(w, foot), UI.INK, 3.0)
	_road.draw_polyline(_pts, UI.INK, 30.0, true)
	_road.draw_polyline(_pts, UI.PAPER_SHADE, 24.0, true)
	_dashes.draw(_road, UI.INK_SOFT)


## Gold over the plain road, up to the lesson that comes next. The copy is painted once; the clip does the rest.
func _add_walked() -> void:
	_walked = Control.new()
	_walked.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_walked.clip_contents = true
	_walked.size = Vector2(_walked_to(), _road.custom_minimum_size.y)
	var ink := Control.new()
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.size = _road.custom_minimum_size
	ink.draw.connect(func():
		ink.draw_polyline(_pts, UI.INK, 30.0, true)
		ink.draw_polyline(_pts, UI.GOLD, 24.0, true)
		_dashes.draw(ink, UI.INK))
	_walked.add_child(ink)
	_road.add_child(_walked)


func _walked_to() -> float:
	return _centre(_next).x if _next >= 0 else _road.custom_minimum_size.x


## One plate per run of episodes sharing an era, standing on a post at the roadside.
func _add_banners() -> void:
	var plain := ACCESS.high_contrast()
	var plate := UI.box(UI.INDIGO, UI.INK, 10, 3, 8)
	plate.content_margin_top = 3.0
	plate.content_margin_bottom = 3.0
	if not plain:
		_shade(plate, UI.RED)
	var first := 0
	var n := Data.episodes.size()
	for i in range(1, n + 1):
		var era := Loc.pick(Data.episodes[first].get("era", ""))
		if i < n and Loc.pick(Data.episodes[i].get("era", "")) == era:
			continue
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", plate)
		var l := UI.label(era, 18, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_font_override("font", _strong())
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.max_lines_visible = 2
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.add_theme_constant_override("line_spacing", 0)
		l.custom_minimum_size = Vector2(0, BANNER_H - 6.0)
		l.clip_text = true
		p.add_child(l)
		p.position = Vector2(_centre(first).x - STEP * 0.5 + 4.0, 0.0)
		p.size = Vector2(STEP * (i - first) - 8.0, BANNER_H)
		_fit(l, mini(UI.fs(18), 21), 16, p.size.x - 16.0, BANNER_H - 6.0)
		l.set_meta("ink", minf(l.get_theme_font("font").get_string_size(era, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x, p.size.x - 16.0))
		l.offset_transform_enabled = true
		_eras.append(l)
		var x := p.position.x + 16.0
		var post := ColorRect.new()
		post.mouse_filter = Control.MOUSE_FILTER_IGNORE
		post.color = UI.INK
		post.position = Vector2(x - 1.0, BANNER_H - 2.0)
		post.size = Vector2(2.0, _road_y(x) - BANNER_H + 2.0)
		_road.add_child(post)
		var at := Vector2(x, _road_y(x))
		_posts.append(PackedVector2Array([at + Vector2(0, -8), at + Vector2(8, 0), at + Vector2(0, 8), at + Vector2(-8, 0)]))
		_road.add_child(p)
		first = i
	var gems := Control.new()  # over both roads, whatever the gold has reached
	gems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gems.size = _road.custom_minimum_size  # the engine skips a control whose own rect is off screen
	var rims := Strokes.new()
	for g in _posts:
		for k in 4:
			rims.line(g[k], g[(k + 1) % 4], 2.5)
	gems.draw.connect(func():
		for g in _posts:
			gems.draw_colored_polygon(g, UI.GOLD)
		rims.draw(gems, UI.INK))
	_road.add_child(gems)


## The name of a long era keeps to the part of its plate that is on screen.
func _slide_names(at: float) -> void:
	_show_near(at, _scroll.size.x)
	for l in _eras:
		var p: Control = l.get_parent()
		var mid := p.position.x + p.size.x * 0.5
		var seen := (maxf(p.position.x, at) + minf(p.position.x + p.size.x, at + _scroll.size.x)) * 0.5
		var room := maxf(0.0, (p.size.x - 24.0 - float(l.get_meta("ink"))) * 0.5)
		l.offset_transform_position.x = clampf(seen - mid, -room, room)


## A lesson is painted when it first comes near the view: a finished map has some forty of them. The buttons are there
## from the start, so the keyboard walks the whole road.
func _show_near(at: float, w: float) -> void:
	for i in _posters.size():
		var x := _centre(i).x
		if x > at - STEP and x < at + w + STEP:
			_show_node(i)


func _show_node(i: int) -> void:
	if i < 0 or i >= _posters.size():
		return
	for c: Control in _posters[i]:
		c.show()
	_posters[i] = []


## Misregistered second plate, low-right.
static func _shade(s: StyleBoxFlat, col: Color) -> void:
	s.shadow_color = Color(col, 0.30)
	s.shadow_size = 1
	s.shadow_offset = Vector2(3, 3)


## Largest type between `px` and `least` at which the text fits w x h without breaking a word.
func _fit(l: Label, px: int, least: int, w: float, h: float) -> void:
	var f := l.get_theme_font("font") if l.has_theme_font_override("font") else _body()  # not in the tree yet: no theme
	while px > least:
		var ok := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, w, px).y <= h
		for word in l.text.split(" "):
			ok = ok and f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w
		if ok:
			break
		px -= 1
	l.add_theme_font_size_override("font_size", px)
	l.size.x = w  # wrapped at its real width from the start: no moment where the text is one word wide and very tall


## Collected stars out of all there are.
func _star_chip() -> PanelContainer:
	var got := 0
	for i in Data.episodes.size():
		got += clampi(_stars(i), 0, 3)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	var star := UI.stars(1, 24.0, 1)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(star)
	var l := UI.label(Loc.t("jr_stars") % [got, Data.episodes.size() * 3], 22, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.add_theme_font_override("font", _strong())
	hb.add_child(l)
	var chip := UI.lacquer(hb)
	chip.custom_minimum_size = Vector2(150, 44)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip


# ---- nodes ---------------------------------------------------------------------------------------

## "Tiếp theo" flag above the next node, with a ring that breathes unless motion is reduced.
func _add_marker() -> void:
	var c := _centre(_next)
	_pulse = Control.new()
	_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse.size = Vector2(NODE, NODE)
	_pulse.position = c - _pulse.size * 0.5
	_pulse.draw.connect(func():
		var k := fmod(_time, PULSE_SEC) / PULSE_SEC
		var still := _settled or ACCESS.reduce_motion()
		var r := NODE * 0.5 + (8.0 if still else 4.0 + 18.0 * k)
		_pulse.draw_set_transform(_pulse.size * 0.5)
		_pulse.draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(UI.RED, 1.0 if still else 1.0 - k), 6.0, true)
		_pulse.draw_colored_polygon(POINTER, UI.RED))  # from the flag down to the node
	_road.add_child(_pulse)
	var flag := PanelContainer.new()
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := UI.box(UI.RED, UI.INK, 10, 2, 8)
	if not ACCESS.high_contrast():
		_shade(face, UI.INK)
	flag.add_theme_stylebox_override("panel", face)
	var l := UI.label(Loc.t("jr_next"), 20, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.add_theme_font_override("font", _strong())
	flag.add_child(l)
	_road.add_child(flag)
	flag.reset_size()
	flag.position = Vector2(c.x - flag.size.x * 0.5, c.y - NODE * 0.5 - 12.0 - flag.size.y)
	_flag = flag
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


## Any press or key wakes the pulse again for another PULSE_AWAKE_SEC, and ends the success sequence at once.
func _input(e: InputEvent) -> void:
	if not ((e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed()):
		return
	if _fx != null:
		_finish()
	if _pulse == null or ACCESS.reduce_motion():
		return
	_awake_left = PULSE_AWAKE_SEC
	if _settled:
		_settled = false
		set_process(true)


## Shapes and boxes every node shares.
func _build_node_parts() -> void:
	for k in 32:
		_disc.append(Vector2(NODE, NODE) * 0.5 + Vector2.from_angle(TAU * k / 32.0) * PIC_R)
	_tag_on = UI.box(UI.INDIGO, UI.INK, 14, 2, 12)
	_tag_on.content_margin_top = 0.0
	_tag_on.content_margin_bottom = 0.0
	_tag_off = StyleBoxEmpty.new()
	_tag_off.content_margin_left = 12.0
	_tag_off.content_margin_right = 12.0


func _add_node(i: int) -> void:
	var ep: Dictionary = Data.episodes[i]
	var state := _state(i)
	var b := Button.new()
	b.size = Vector2(NODE, NODE)
	b.position = _centre(i) - b.size * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # lets a swipe that starts on a node scroll the road
	b.set_meta("tip", "%s - %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))])
	# the icon layer paints the whole disc, so the button itself shows only its focus ring
	for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", _focus_ring())
	UI._animate(b)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(icon)
	icon.draw.connect(_draw_node.bind(icon, i))
	b.add_child(icon)
	b.draw.connect(icon.queue_redraw)  # follows every change of state, also a press that a swipe called off
	b.pressed.connect(func():
		Sfx.play("click", 1.0, 0.7 if state == "locked" else 1.0)
		_select(i, true))
	_road.add_child(b)
	_nodes.append(b)
	_icons.append(icon)
	_looks.append(state)
	_pics.append(null)
	_uvs.append(PackedVector2Array())
	_seals.append(null)
	if state == "done":
		_seals[i] = _tick_seal()
		b.add_child(_seals[i])
		_art_jobs.append(i)

	var top := _centre(i) + Vector2(0, NODE * 0.5 + 8.0)
	var tag := UI.label(Loc.t("jr_lesson") % (i + 1), 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_override("font", _strong())
	tag.add_theme_color_override("font_outline_color", UI.PAPER_LIGHT)
	tag.custom_minimum_size.y = 28.0
	_dress_tag(tag, false)
	_road.add_child(tag)
	tag.reset_size()
	tag.position = top - Vector2(tag.size.x * 0.5, 0)
	_tags.append(tag)
	_posters.append([icon, tag])
	icon.hide()
	tag.hide()

	if state == "next":  # its flag already says so
		return
	var under: Control
	if state == "done":
		under = UI.stars(_stars(i), 20.0)
		under.size = Vector2(STEP, 20)
		under.position = top + Vector2(-STEP * 0.5, tag.size.y + 4.0)
	else:
		var l := UI.label(Loc.t("jr_" + state), 18, UI.INK_SOFT if state == "locked" else UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.add_theme_font_override("font", _strong())
		l.add_theme_color_override("font_outline_color", UI.PAPER_LIGHT)
		l.add_theme_constant_override("outline_size", 8)
		under = l
		under.size = Vector2(STEP, 0)
		under.position = top + Vector2(-STEP * 0.5, tag.size.y)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_road.add_child(under)
	_posters[i].append(under)
	under.hide()


## Gold ring with ink on both sides, round the disc and its side band.
class Ring extends StyleBox:
	static var pts := PackedVector2Array()

	func _draw(ci: RID, rect: Rect2) -> void:
		if pts.is_empty():
			var mid := rect.get_center() + Vector2(0, BAND * 0.5)
			for k in 65:
				pts.append(mid + Vector2.from_angle(TAU * k / 64.0) * (NODE * 0.5 + 8.0))
		RenderingServer.canvas_item_add_polyline(ci, pts, [UI.INK], 9.0, true)
		RenderingServer.canvas_item_add_polyline(ci, pts, [UI.GOLD], 5.0, true)


static var _ring_box: Ring


static func _focus_ring() -> StyleBox:
	if _ring_box == null:
		_ring_box = Ring.new()
	return _ring_box


func _dress_tag(l: Label, on: bool) -> void:
	l.add_theme_stylebox_override("normal", _tag_on if on else _tag_off)
	l.add_theme_color_override("font_color", UI.PAPER_LIGHT if on else UI.INK)
	l.add_theme_constant_override("outline_size", 0 if on else 8)


## Red seal with a tick, pressed on the rim of a finished lesson.
func _tick_seal() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(SEAL, SEAL)
	c.pivot_offset = c.size * 0.5
	c.position = Vector2(NODE, NODE) * 0.5 + Vector2.from_angle(PI * 0.25) * (NODE * 0.5 - 6.0) - c.size * 0.5
	c.rotation_degrees = SEAL_TILT
	var tex: Texture2D = UI.SKIN.seal(int(SEAL), UI.RED, ACCESS.high_contrast() or ACCESS.dyslexia())
	var under := UI.box(UI.PAPER_LIGHT, UI.PAPER_LIGHT, 8, 0, 0)
	c.draw.connect(func():
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_style_box(under, r.grow(1.5))
		if tex != null:
			c.draw_texture_rect(tex, r, false)
		else:
			c.draw_rect(r, UI.RED)
		c.draw_polyline(TICK, UI.PAPER_LIGHT, 6.0, true))
	return c


## A carved round block: finished = its own picture in a gold ring, next = red with a play sign, open = a book.
## A locked one is still uncarved, so it lies flat: plain paper and a padlock.
func _draw_node(c: Control, i: int) -> void:
	var b := _nodes[i]
	var look := _looks[i]
	var mid := Vector2(NODE, NODE) * 0.5
	var r := NODE * 0.5
	var mode := b.get_draw_mode()
	var down := mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED
	var hover := b.is_hovered() and not DisplayServer.is_touchscreen_available()
	if look == "locked":
		if down:
			c.draw_set_transform(Vector2(0, 2))
		c.draw_circle(mid, r, UI.INK_SOFT, true, -1.0, true)
		c.draw_circle(mid, r - 3.0, UI.GOLD_LIGHT if hover else UI.PAPER, true, -1.0, true)
		c.draw_arc(mid, r - 9.0, 0.0, TAU, 48, UI.PAPER_SHADE, 2.0, true)
		c.draw_arc(mid + Vector2(0, -8), 15.0, PI, TAU, 20, UI.INK_SOFT, 7.0, true)
		c.draw_rect(Rect2(mid + Vector2(-23, -8), Vector2(46, 34)), UI.INK_SOFT)
		c.draw_circle(mid + Vector2(0, 7), 5.0, UI.PAPER, true, -1.0, true)
		c.draw_rect(Rect2(mid + Vector2(-2, 7), Vector2(4, 11)), UI.PAPER)
		return
	if down:
		c.draw_set_transform(Vector2(0, 4))  # pushed in: the side is gone
	else:
		c.draw_circle(mid + Vector2(0, BAND), r, UI.INK, true, -1.0, true)
		c.draw_circle(mid + Vector2(0, BAND - 1.0), r - 3.0, UI.RED_DEEP if look == "next" else UI.PAPER_SHADE, true, -1.0, true)
	c.draw_circle(mid, r, UI.INK, true, -1.0, true)
	match look:
		"done", "won":
			c.draw_circle(mid, r - 5.0, UI.RED_DEEP if hover else UI.GOLD, true, -1.0, true)
			if look == "done" and _pics[i] != null:
				c.draw_colored_polygon(_disc, Color.WHITE, _uvs[i], _pics[i])
			else:
				c.draw_circle(mid, PIC_R, UI.GOLD_LIGHT, true, -1.0, true)
			c.draw_arc(mid, PIC_R, 0.0, TAU, 48, UI.INK, 2.0, true)  # keyline, also hides the polygon's edge
		"next":
			c.draw_circle(mid, r - 5.0, UI.RED, true, -1.0, true)
			c.draw_arc(mid, r - 10.0, 0.0, TAU, 48, UI.GOLD_LIGHT if hover else UI.GOLD, 2.5, true)
			c.draw_colored_polygon(PLAY, UI.PAPER_LIGHT)
			c.draw_polyline(PLAY, UI.PAPER_LIGHT, 4.0, true)
		_:
			c.draw_circle(mid, r - 5.0, UI.PAPER_LIGHT if hover else UI.GOLD_LIGHT, true, -1.0, true)
			c.draw_polyline(BOOK_L, UI.INK, 5.0, true)
			c.draw_polyline(BOOK_R, UI.INK, 5.0, true)


## Pictures of finished lessons arrive one after another, never more than ART_BUDGET_MS of work in a frame.
func _fill_art() -> void:
	var t0 := Time.get_ticks_msec()
	while not _art_jobs.is_empty():
		var i: int = _art_jobs.pop_front()
		var tex := _small(str(Data.episodes[i].get("art", {}).get("card", "title")))
		if tex != null:
			var wide := PIC_CROP * tex.get_height() / maxf(tex.get_width(), 1.0)
			for p in _disc:
				var d := (p - Vector2(NODE, NODE) * 0.5) / PIC_R
				_uvs[i].append(Vector2(0.5 + d.x * wide, 0.5 + d.y * PIC_CROP))
			_pics[i] = tex
			_icons[i].queue_redraw()
		if Time.get_ticks_msec() - t0 >= ART_BUDGET_MS and not _art_jobs.is_empty():
			await get_tree().process_frame
			if not is_inside_tree():
				return
			t0 = Time.get_ticks_msec()


## A small copy made in halving steps: one big bilinear jump leaves speckles.
static func _small(art: String) -> Texture2D:
	if _round_pics.has(art):
		return _round_pics[art]
	var img: Image = THUMBS.image(art, ART_PX * 2)
	if img == null:
		return null
	img.convert(Image.FORMAT_RGB8)
	while img.get_width() >= ART_PX * 2:
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	if img.get_width() > ART_PX:
		img.resize(ART_PX, roundi(float(img.get_height()) * ART_PX / img.get_width()), Image.INTERPOLATE_BILINEAR)
	var t := ImageTexture.create_from_image(img)
	_round_pics[art] = t
	return t


# ---- motion --------------------------------------------------------------------------------------

## First build only: the nodes around the start rise one after another.
func _entrance(start: int) -> void:
	if ACCESS.reduce_motion():
		return
	UI.enter(_card)
	var from := clampi(start - 3, 0, maxi(0, _nodes.size() - 8))
	for k in mini(8, _nodes.size()):
		UI.enter(_nodes[from + k], "rise", k * 0.03)


func _next_after(won: int) -> bool:
	return _next == won + 1 or (_next < 0 and won == _nodes.size() - 1)


## Start pose of the success sequence, set before the first frame is drawn.
func _hold(won: int) -> void:
	if ACCESS.reduce_motion():
		return
	_looks[won] = "won"
	_seals[won].visible = false
	if not _next_after(won):
		return
	_walked.size.x = _centre(won).x
	if _next >= 0:
		_looks[_next] = "locked"
		_pulse.visible = false
		_flag.visible = false


## The seal lands on the finished lesson, gold ink runs along the road, the next lesson rises. 0.95 s; any input ends it.
func _celebrate(won: int) -> void:
	_celebrated = won
	if ACCESS.reduce_motion():
		Sfx.play("upgrade", 0.6)
		return
	_fx = create_tween()
	_fx.tween_interval(0.14)  # the page fade is still lifting
	_fx.tween_callback(func():
		_looks[won] = "done"
		_icons[won].queue_redraw()
		_seals[won].visible = true
		UI.stamp(_seals[won]))
	_fx.tween_interval(0.18)
	if _next_after(won):
		_fx.tween_property(_walked, "size:x", _walked_to(), 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_fx.tween_callback(func(): Sfx.play("upgrade", 0.6))
		if _next >= 0:
			var b := _nodes[_next]
			_fx.tween_callback(func():
				_show_next()
				b.offset_transform_scale = Vector2(0.92, 0.92)
				_flag.offset_transform_enabled = true
				_flag.offset_transform_position = Vector2(0, -12))
			_fx.tween_property(b, "offset_transform_scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_fx.parallel().tween_property(_flag, "offset_transform_position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fx.tween_callback(_finish)


func _show_next() -> void:
	_looks[_next] = "next"
	_icons[_next].queue_redraw()
	_pulse.visible = true
	_flag.visible = true


## End state of the sequence, reached by itself or by the first input.
func _finish() -> void:
	if _fx != null:
		_fx.kill()
		_fx = null
	_looks[_celebrated] = "done"
	_icons[_celebrated].queue_redraw()
	_seals[_celebrated].visible = true
	_walked.size.x = _walked_to()
	if _next >= 0:
		_show_next()
		_nodes[_next].offset_transform_scale = Vector2.ONE
		_flag.offset_transform_position = Vector2.ZERO


# ---- sheet ---------------------------------------------------------------------------------------

func _goto_next() -> void:
	_select(_next, true)
	var to := _scroll_for(_centre(_next).x)
	if ACCESS.reduce_motion():
		_scroll.scroll_horizontal = to
	else:
		create_tween().tween_property(_scroll, "scroll_horizontal", to, UI.T_SLOW).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _select(i: int, from_press: bool = false) -> void:
	if _selected >= 0:
		_dress_tag(_tags[_selected], false)
		_nodes[_selected].focus_neighbor_bottom = NodePath("")
	_selected = i
	_dress_tag(_tags[i], true)
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	var ep: Dictionary = Data.episodes[i]
	var state := _state(i)
	var wide := get_viewport_rect().size.x
	var cta := Vector2(260 if wide > 1400.0 else 220, 84)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	_card.add_child(hb)
	hb.add_child(_picture(ep, state == "locked"))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	hb.add_child(col)
	var acts: Array[Button] = []
	if state != "locked":
		var play := UI.primary(UI.button_icon("play", Loc.t("jr_replay" if state == "done" else "jr_play"), func():
			LEARN.start(str(ep["id"]), args), cta))
		play.add_theme_font_size_override("font_size", 30)
		acts.append(play)
		if not LEARN.on(args):  # Play goes straight to battle; the story stays one quiet button away
			var to := LEARN.story_route(str(ep["id"]))
			var hear := UI.quiet(UI.button(Loc.t("learn_hear"), func(): Fx.goto(to[0], to[1]), Vector2(0, 56)))
			hear.name = "HearStory"
			acts.append(hear)
	if _next >= 0 and i != _next:
		acts.append(UI.button(Loc.t("jr_goto_next") % (_next + 1), _goto_next, Vector2(cta.x, 56)))
	if acts.size() > 2:  # three do not fit above each other: the two small ones share a line
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 10)
		for a: Button in acts.slice(1):
			a.custom_minimum_size.x = 0.0
			a.add_theme_font_size_override("font_size", mini(UI.fs(UI.T_CAPTION), 20))
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pair.add_child(a)
		col.add_child(acts[0])
		col.add_child(pair)
	else:
		for a in acts:
			col.add_child(a)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)
	hb.move_child(vb, 1)
	var text_w := wide - 80.0 - 36.0 - PIC.x - 40.0 - col.get_combined_minimum_size().x
	var title_h := 60.0 if acts.size() > 2 and text_w < 480.0 else 76.0  # wide buttons leave narrow text: the caption takes two lines
	vb.add_child(_title(Loc.pick(ep.get("title", "")), text_w, 44.0 if state == "locked" else title_h))
	if state == "locked":
		vb.add_child(_locked_reason(i, text_w))
	else:
		vb.add_child(_caption(i, text_w))
		if state == "done":
			vb.add_child(_result(i))
		var about := _about(ep, text_w, PIC.y - vb.get_combined_minimum_size().y - 4.0)
		if about != null:
			vb.add_child(about)

	var node := _nodes[i]
	if not acts.is_empty():
		acts[0].focus_neighbor_top = acts[0].get_path_to(node)
		node.focus_neighbor_bottom = node.get_path_to(acts[0])
	if from_press:
		if not acts.is_empty() and state != "locked":
			acts[0].grab_focus()
		UI.enter(hb, "fade")


## The episode's print; dimmed under a padlock while it is locked.
func _picture(ep: Dictionary, locked: bool) -> Control:
	var pic := HUB.art_frame(PIC, [str(ep.get("art", {}).get("card", "title")), HUB.WHOLE])
	HUB.load_art(pic)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if locked:
		pic.self_modulate = Color(0.4, 0.4, 0.45)
		var lock := TextureRect.new()
		lock.texture = UI.icon_tex("lock", 56, UI.PAPER_LIGHT)
		lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(lock)
		pic.add_child(lock)
	return pic


## Display type for a short title, SemiBold for a long one; at most two lines.
func _title(text: String, w: float, h: float) -> Label:
	var short := text.length() <= 40
	var l := UI.heading(text, UI.T_H2 if short else UI.T_H3)
	if short:
		UI.misprint(l)
	l.add_theme_constant_override("line_spacing", 0)
	l.max_lines_visible = 2
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fit(l, mini(l.get_theme_font_size("font_size"), UI.T_H2), 20, w, h)
	return l


## "Bài 3 · năm · thời": the era in indigo, like its plate on the road. Goes on a second line when one is too narrow.
func _caption(i: int, w: float) -> Control:
	var ep: Dictionary = Data.episodes[i]
	var when := "%s · %s" % [Loc.t("jr_lesson") % (i + 1), Loc.pick(ep.get("year", ""))]
	var era := Loc.pick(ep.get("era", ""))
	var wide := func(px: int) -> Vector2:
		return Vector2(_body().get_string_size(when + " · ", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, _strong().get_string_size(era, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var px := UI.fs(UI.T_BODY)
	while px > UI.T_BODY and wide.call(px).x + wide.call(px).y > w:
		px -= 1
	var one: bool = wide.call(px).x + wide.call(px).y <= w
	if not one:
		px = mini(UI.fs(UI.T_BODY), 25)
	while px > UI.T_CAPTION and maxf(wide.call(px).x, wide.call(px).y) > w:
		px -= 1
	var box := BoxContainer.new()
	box.vertical = not one
	box.add_theme_constant_override("separation", 0 if one else -2)
	var a := UI.label(when + (" · " if one else ""), UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	var b := UI.label(era, UI.T_BODY, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	b.add_theme_font_override("font", _strong())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for l: Label in [a, b]:
		l.add_theme_font_size_override("font_size", px)
		if l == b or not one:
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(l)
	return box


## What the lesson is about: its short text, or as many whole first sentences as the sheet has room for.
func _about(ep: Dictionary, w: float, room: float) -> Label:
	var text := Loc.pick(ep.get("blurb", "")).strip_edges()
	if text == "" or text.contains("["):
		return null
	var px := UI.fs(UI.T_CAPTION)
	while _body().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, px).y > room:
		var cut := text.rfind(". ", text.length() - 2)
		if cut < 40:  # too little left to be a sentence of its own
			return null
		text = text.left(cut + 1)
	var l := UI.label(text, UI.T_CAPTION, UI.INK)
	l.add_theme_constant_override("line_spacing", 0)
	l.size.x = w
	return l


## Stars, "done" in green, and the best run (difficulty, side goal, time) when there is one.
func _result(i: int) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var st := UI.stars(_stars(i), 24.0)
	st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(st)
	var done := UI.label(Loc.t("jr_done") % _stars(i), UI.T_CAPTION, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false)
	done.add_theme_font_override("font", _strong())
	hb.add_child(done)
	var best: String = load("res://src/ui/timeline.gd").seal_text(str(Data.episodes[i]["id"]))
	if best != "":
		var l := UI.label(best, UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hb.add_child(l)
	return hb


func _locked_reason(i: int, w: float) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var ic := TextureRect.new()
	ic.texture = UI.icon_tex("lock", 28)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	hb.add_child(ic)
	var l := UI.label(Loc.t("jr_need") % [i, Loc.pick(Data.episodes[i - 1].get("title", ""))], UI.T_BODY)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", 0)
	_fit(l, UI.fs(UI.T_BODY), 18, w - 64.0, 90.0)
	hb.add_child(l)
	return UI.well(hb)
