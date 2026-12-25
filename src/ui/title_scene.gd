extends Control
## Title screen picture that breathes: the title print, with gold glints, rings round the stakes and three ink birds,
## all changing on one slow beat like a hand-pulled flip book. Preload this file; it has no class_name.
## Design: docs/ui/02-menu-chinh.md sections 2-4. No tween, shader, particle or _process: one Timer that stops by itself.
## Coordinates below are source pixels of assets/art/title.webp.

const ACCESS := preload("res://src/core/access.gd")
const SRC := Vector2(1024, 683)
const PIN_SRC_Y := 400.0  # top of the rower's hat ...
const PIN_Y := 420.0  # ... is held at this canvas height
const TICK := 0.25
const REST_TICKS := 80  # 20 s without input

const KEEP_CLEAR: Array[Rect2] = [Rect2(185, 400, 150, 135), Rect2(480, 285, 420, 250)]

const DASH_W := 1.8
const RING_W := 2.0
const BIRD_W := 2.6
# x, y, length of each dash; every dash is cut like a gouge mark, longest in the middle (see _dashes)
const GLINTS: Array = [
	[Vector3(640, 458, 26), Vector3(742, 462, 18), Vector3(690, 472, 34), Vector3(776, 480, 22), Vector3(655, 492, 16), Vector3(724, 503, 30), Vector3(700, 522, 20)],
	[Vector3(700, 457, 22), Vector3(660, 468, 18), Vector3(760, 470, 26), Vector3(628, 482, 20), Vector3(735, 490, 24), Vector3(680, 508, 28), Vector3(752, 518, 16)],
	[Vector3(668, 460, 30), Vector3(780, 464, 14), Vector3(715, 478, 20), Vector3(648, 486, 24), Vector3(765, 498, 18), Vector3(702, 512, 26), Vector3(668, 526, 18)],
]
# x, y at the waterline and size of the ring (near stakes have wide rings)
const STAKES: Array[Vector3] = [
	Vector3(621, 557, 0.6), Vector3(771, 557, 0.6), Vector3(814, 555, 0.6), Vector3(857, 550, 0.6), Vector3(971, 544, 0.6),
	Vector3(671, 590, 0.9), Vector3(980, 616, 1.5), Vector3(866, 639, 1.6), Vector3(740, 657, 1.6),
]
const RING := [Vector2(17, 4), Vector2(27, 7)]  # half width and depth on plate 0 (closed) and plate 1 (open)
const RING_ARCS := [[Vector2(12, 168)], [Vector2(8, 66), Vector2(114, 172)]]  # front half only, in degrees; it breaks as it opens
const RING_STEPS := 6
const FLOCK: Array[Vector2] = [Vector2(0, 0), Vector2(36, 14), Vector2(68, -7)]
const WING_UP: Array[Vector2] = [Vector2(-15, -5), Vector2(-7.5, -7.5), Vector2(0, 0), Vector2(7.5, -7.5), Vector2(15, -5)]
const WING_DOWN: Array[Vector2] = [Vector2(-15, 5), Vector2(-7.5, -1.2), Vector2(0, 0), Vector2(7.5, -1.2), Vector2(15, 5)]
const BIRD_START := Vector2(1060, 352)
const BIRD_STEP := Vector2(-6, -0.6)
const BIRD_END_X := 300.0
const BIRD_FIRST_TICK := 12
const BIRD_WAIT := 40

var tick := 0
var quiet := 0  # ticks since the last input
var birds_on := false
var bird_at := BIRD_START

var _bird_wait := BIRD_FIRST_TICK
var _k := 1.0
var _off := Vector2.ZERO
var _tex: Texture2D
var _art: Control
var _live: Control
var _timer: Timer
var _glints: Array[PackedVector2Array] = []
var _ripples: Array[PackedVector2Array] = []
var _wings: Array[PackedVector2Array] = []


## Scale and offset that cover the view with the picture and hold the rower's hat below the buttons.
static func fit(view: Vector2) -> Dictionary:
	var k := maxf(view.x / SRC.x, view.y / SRC.y)
	return {"k": k, "off": Vector2((view.x - SRC.x * k) / 2.0, clampf(PIN_Y - PIN_SRC_Y * k, minf(view.y - SRC.y * k, 0.0), 0.0))}


## Canvas areas no button may cover: the rower, and the sun with the fleet and its reflection.
static func keep_clear(view: Vector2) -> Array[Rect2]:
	var f := fit(view)
	var k: float = f["k"]
	var off: Vector2 = f["off"]
	var out: Array[Rect2] = []
	for r in KEEP_CLEAR:
		out.append(Rect2(r.position * k + off, r.size * k))
	return out


## True when the picture may move.
static func live_allowed() -> bool:
	return live_drawn() and not ACCESS.reduce_motion()


## False for high contrast and the easy-reading font: the plain picture, no marks on top.
static func live_drawn() -> bool:
	return not ACCESS.high_contrast() and not ACCESS.dyslexia()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex = Fx.tex("title")
	for plate: Array in GLINTS:
		_glints.append(_dashes(plate))
	for plate in RING.size():
		_ripples.append(_rings(RING[plate], RING_ARCS[plate]))
	for phase in 2:
		var wings := PackedVector2Array()
		for i in FLOCK.size():
			var w := WING_UP if (phase + i) % 2 == 0 else WING_DOWN
			for j in w.size() - 1:
				wings.append(FLOCK[i] + w[j])
				wings.append(FLOCK[i] + w[j + 1])
		_wings.append(wings)
	_art = _layer("Art", _draw_art)
	_live = _layer("Live", _draw_live)
	_refit()
	resized.connect(_refit)
	if live_allowed():
		_timer = Timer.new()
		_timer.name = "Beat"
		_timer.wait_time = TICK
		_timer.timeout.connect(step)
		add_child(_timer)
		if DisplayServer.get_name() != "headless":
			wake()
	set_process_input(_timer != null)


## One beat of the picture.
func step() -> void:
	if not live_allowed():  # switched off while this screen is open: back to the still first plate
		rest()
		tick = 0
		birds_on = false
		_bird_wait = BIRD_FIRST_TICK
		_live.queue_redraw()
		return
	tick += 1
	quiet += 1
	if birds_on:
		bird_at += BIRD_STEP
		if bird_at.x < BIRD_END_X:
			birds_on = false
			_bird_wait = BIRD_WAIT
	else:
		_bird_wait -= 1
		if _bird_wait <= 0:
			birds_on = true
			bird_at = BIRD_START
	if quiet >= REST_TICKS:
		rest()
	_live.queue_redraw()


## Starts the beat again, or keeps it going, for another 20 s.
func wake() -> void:
	quiet = 0
	if _timer != null and _timer.is_stopped() and is_visible_in_tree() and live_allowed():
		_timer.start()


## Holds the picture on its present plate.
func rest() -> void:
	if _timer != null:
		_timer.stop()


func _input(_e: InputEvent) -> void:
	wake()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			rest()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				rest()


func _layer(node_name: String, painter: Callable) -> Control:
	var c := Control.new()
	c.name = node_name
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(painter)
	add_child(c)
	return c


func _refit() -> void:
	var f := fit(size)
	_k = f["k"]
	_off = f["off"]
	_art.queue_redraw()
	_live.queue_redraw()


func _dashes(plate: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for d: Vector3 in plate:
		for cut: Vector3 in [Vector3(0.22, -1.4, 0.4), Vector3(0.0, 0.0, 1.0), Vector3(0.3, 1.4, 0.5)]:
			var from := Vector2(d.x + d.z * cut.x, d.y + cut.y)
			out.append(from)
			out.append(from + Vector2(d.z * cut.z, 0))
	return out


func _rings(radius: Vector2, arcs: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in STAKES:
		for arc: Vector2 in arcs:
			for i in RING_STEPS:
				for n: int in [i, i + 1]:
					var a := deg_to_rad(lerpf(arc.x, arc.y, float(n) / RING_STEPS))
					out.append(Vector2(s.x, s.y) + Vector2(cos(a) * radius.x, sin(a) * radius.y) * s.z)
	return out


func _draw_art() -> void:
	if _tex == null or _k <= 0.0:
		_art.draw_rect(Rect2(Vector2.ZERO, size), UI.PAPER_DARK)
		return
	var px := _tex.get_size() / SRC  # the file may be shipped smaller than the coordinates
	_art.draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, size), Rect2(-_off / _k * px, size / _k * px))


func _draw_live() -> void:
	if not live_drawn():
		return
	_live.draw_set_transform(_off, 0.0, Vector2(_k, _k))
	_live.draw_multiline(_glints[(tick / 2) % _glints.size()], UI.GOLD_LIGHT, DASH_W, true)
	_live.draw_multiline(_ripples[((tick + 1) / 2) % _ripples.size()], UI.PAPER, RING_W, true)
	if birds_on:
		_live.draw_set_transform(_off + bird_at * _k, 0.0, Vector2(_k, _k))
		_live.draw_multiline(_wings[tick % _wings.size()], UI.INK, BIRD_W, true)
