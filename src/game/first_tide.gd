extends Control
## "Con nước đầu tiên" (docs/hoc-tu-49-dem.md, "Lát cắt đầu tiên"): the idea of Bạch Đằng 938 in the hands, before a
## word of the story. About half a minute: arrows bounce off the big ship, its hull glides over the sunken stakes at high
## water, everything goes quiet, the tide falls, the ship is caught and can be broken. Then one page and on.
## The player does it: the ship keeps to its side of the stakes and comes over them only after somebody who rowed
## across, and it breaks only from arrows. Whoever does nothing is left in peace: the ship lies off and the pictures
## (keycaps, a trail of arrows over the stakes) say again what to do, for as long as it takes.
## No way to lose: when the ship rams the boat, the water rises again and the tide falls once more.
## Args:  then       scene to open afterwards (default "run")
##        then_args  its args (default {"episode": "ep11_bachdang938"})
## Leaving, by the page or by Skip, marks "first_tide" as seen; first_tide.gd never checks it, the caller does.
## Everything moves in step(delta), so tests can play it without a clock.

const DrawKit := preload("res://src/game/draw_kit.gd")
const HitFx := preload("res://src/game/hit_fx.gd")
const HudSkin := preload("res://src/game/hud_skin.gd")
const Access := preload("res://src/core/access.gd")
const Haptics := preload("res://src/core/haptics.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Steer := preload("res://src/core/steer.gd")
const Pal := preload("res://src/core/palette.gd")
const Platform := preload("res://src/core/platform.gd")
const SafeArea := preload("res://src/core/safe_area.gd")
const TruthBadge := preload("res://src/ui/truth_badge.gd")

enum { TRY, LURE, RISE, HUSH, LOW, STUCK, BREAK, PAGE }

const EPISODE := "ep11_bachdang938"
const SEEN := "first_tide"
const MUSIC := "lytran"          # sparse: it can fall silent before the tide does
const FIGHT_MUSIC := "resist"    # what the battle plays too, so it carries on
const HIGH := 0.95
const LOW_TIDE := 0.1
const DRAFT := 0.6               # the hull reaches the stakes below this (a heavy ship in the battle: 0.62)
const SHOW := 0.5                # tips break the surface below this
const LOOK_SEC := 9.0            # longest wait for the first shots
const QUIET := 1.4               # nothing but the river
const FALL := 0.16               # tide per second
const HURRY := 46.0              # seconds of rowing and shooting; from here on everything goes faster
const STILL := 1.5               # no input for this long: the ship lies off ...
const CUE := 3.0                 # ... and then the pictures come again
const LIE_OFF := 290.0           # how near it comes to a boat that rests
const LINE := 48.0               # half the width of the belt of stakes
const GRACE := 6.5               # until then a ram only pushes: when the stakes show, the ship often lies right beside the boat
const MAX_AGAIN := 1             # the water rises again at most this often; after that a ram only pushes the boat
const SHIP_HP := 100.0
const ARROW := 8.0
const RATE := 0.27
const ARROW_SPEED := 760.0
const HULL_R := 42.0             # the hull is a capsule: this half width ...
const HULL_L := 62.0             # ... and this much axis fore and aft
const TOP := 128.0               # the plates are above
const STAKES: Array[Vector2] = [Vector2(-34, -188), Vector2(26, -120), Vector2(-40, -52), Vector2(34, 12),
	Vector2(-30, 78), Vector2(38, 142), Vector2(-24, 204), Vector2(30, 258)]   # from the middle of the field
const STAKE_H := 92.0
const CUT_BED := 15.0             # the cross-section: river bed and stakes
const CUT_STAKE := 26.0
## The banks painted in bg_arena: [height, left bank, right bank] in fractions of the picture.
const BANKS: Array[Vector3] = [Vector3(0.0, 0.25, 0.75), Vector3(0.13, 0.24, 0.79), Vector3(0.24, 0.20, 0.86),
	Vector3(0.34, 0.13, 0.87), Vector3(0.44, 0.075, 0.92), Vector3(0.54, 0.075, 0.91), Vector3(0.64, 0.12, 0.87),
	Vector3(0.74, 0.17, 0.82), Vector3(0.84, 0.17, 0.80), Vector3(0.92, 0.21, 0.79), Vector3(1.0, 0.24, 0.78)]
const FOAM := Color(0.97, 0.95, 0.86)
const MUD := Color("8a6238")
const WET := Color("5b3d22")
const BANK := Color("a8663a")     # drying mud next to the bank
const DEEP := Color(0.08, 0.2, 0.36)
const WOOD := Color("9c5a2a")


## A canvas item painted by a function of this file, redrawn when asked.
class Layer extends Node2D:
	func _init(paint: Callable) -> void:
		draw.connect(paint.bind(self))


var args: Dictionary = {}
var phase := TRY
var tide := HIGH
var t := 0.0                     # seconds played
var bounces := 0
var glided := false              # the hull has passed over a sunken stake
var again := 0                   # how often the water had to rise again
var ship: Unit
var player: Unit
var touch: Control = null
var line_key := ""
var page: Control = null

var _pt := 0.0                   # seconds in this phase
var _w := 1280.0
var _h := 720.0
var _bg_rect := Rect2()
var _field := Vector2.ZERO
var _ship_v := 0.0
var _side := 1.0                 # the side of the stakes the boat is on, once it is past them all: -1 left, 1 right
var _chase := false              # the ship is coming over the stakes, after the boat
var _still := 0.0                # seconds since the player last did anything ...
var _awake := 0.0                # ... and how long he has been doing things
var _pins: Array[int] = []       # stakes through the hull
var _lurch := 0.0
var _atk_cd := 0.0
var _shots := 0
var _moved := 0.0
var _idle := 0.0                 # stuck, and nobody shoots
var _steer := Steer.new()
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector2.RIGHT
var _mouse := false
var _fingers := {}               # index -> true while it is on the glass
var _touched := -9999            # when a finger last did anything, ms
var _dev := "keyboard"           # keyboard, mouse, gamepad, touch: what the player used last
var _away := false               # the window is not in front
var _left := false
var _calm := false
var _low := false
var _projs: Array[Proj] = []
var _loose: Array[Dictionary] = []   # arrows that bounced off
var _planks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _wake: Array[Dictionary] = []
var _wake_t := 0.0
var _flow := 0.0
var _flow_v := 14.0
var _over: Array[bool] = []      # stakes under the hull right now
var _out: Array[bool] = []       # stakes whose tip is above water
var _drawn_tide := -1.0
var _slow := 0.0
var _hint := ""                  # what the control hint shows: "", "both", "attack"
var _hitfx: RefCounted
var _world: Node2D
var _bg: Layer
var _shore: Layer
var _river: Layer
var _stakes: Layer
var _tips: Layer
var _shots_layer: Node2D
var _top: Layer
var _keys: Layer
var _trail: Layer                # arrows on the water: this way, over the stakes
var _say_box: PanelContainer
var _say: Label
var _cut: Control                # cross-section of the river: the tide gauge
var _skip: Button
var _go: Button
var _stake_tex: Texture2D
var _ship_tex: Texture2D


func _ready() -> void:
	UI.full(self)
	process_mode = Node.PROCESS_MODE_PAUSABLE  # main keeps running when paused; the play-time reminder must stop this
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calm = Access.reduce_motion()
	_low = bool(Save.get_v("low_fx", false))
	DrawKit.low = _low
	DrawKit.dot()
	_over.resize(STAKES.size())
	_out.resize(STAKES.size())
	_stake_tex = Fx.tex("spr_stake_ghost")
	_ship_tex = Fx.tex("spr_enemy_big")
	Fx.tex("s4_tide")   # now, under the cover of the screen change, not in the middle of the game
	for s: String in ["shoot", "stake", "hit", "crack", "boom", "splash", "hurt", "dash", "windup"]:
		Sfx._load("res://assets/audio/sfx_%s.wav" % s)
	_measure()
	_build_world()
	_build_hud()
	_dev = Platform.input_hint()
	if bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available():
		_add_touch()
	resized.connect(_on_resized)
	Music.prewarm([FIGHT_MUSIC])
	Music.play(MUSIC)
	Sfx.ambience("mist", self)
	_label_skip()
	_tell("look")
	_refresh()


func _exit_tree() -> void:
	Sfx.release_ambience(self)


## The mute button of the menus stays away (it lies under the touch stick); nothing calls this.
func _open_pause() -> void:
	_away = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
		for act in InputMap.get_actions():   # a key let go in another window is never reported (as in run.gd)
			if Input.is_action_pressed(act):
				Input.action_release(act)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false


# ---------------------------------------------------------------- building

func _measure() -> void:
	var sz := size if size.x >= 640.0 else get_viewport_rect().size
	_w = maxf(sz.x, 640.0)
	_h = maxf(sz.y, 480.0)
	var bg := Fx.tex("bg_arena")
	var pic := Vector2(bg.get_size()) if bg != null else Vector2(3, 2)
	var k := maxf(_w / pic.x, _h / pic.y) * 1.02   # a little spare all round for the shake
	_bg_rect = Rect2((Vector2(_w, _h) - pic * k) * 0.5, pic * k)
	_field = Vector2(_w * 0.5, _h * 0.5 + 22.0)


func _on_resized() -> void:
	var old := Vector2(_w, _h)
	_measure()
	var k := Vector2(_w, _h) / old
	for u: Unit in [ship, player]:
		u.position *= k
	_place_hud()
	_drawn_tide = -1.0
	_bg.queue_redraw()


func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	_bg = _layer(_draw_bg)
	_shore = _layer(_draw_shore)
	_river = _layer(_draw_river)
	_stakes = _layer(_draw_stakes)
	ship = Unit.new()
	ship.kind = "heavy"
	ship.tex = _ship_tex
	ship.tex_h = 230.0
	ship.radius = 60.0
	ship.max_hp = SHIP_HP
	ship.hp = SHIP_HP
	ship.heading = PI
	ship.position = Vector2(minf(_field.x + 420.0, _bank(_field.y, 1) - 100.0), _field.y - 40.0)
	_world.add_child(ship)
	player = Unit.new()
	player.team = 0
	player.kind = "player"
	player.tex = Fx.tex("spr_player")
	player.tex_h = 92.0
	player.radius = 22.0
	player.speed = 255.0
	player.position = Vector2(_field.x + 125.0, _field.y + 60.0)   # on the ship's side: one way over the stakes lures it
	_world.add_child(player)
	_tips = _layer(_draw_tips)
	_trail = _layer(_draw_trail)
	ship.bars = Node2D.new()   # the health bar stays level when the ship lies over
	_world.add_child(ship.bars)
	_shots_layer = Node2D.new()
	_world.add_child(_shots_layer)
	_hitfx = HitFx.new()
	_hitfx.setup(self)
	_top = _layer(_draw_top)
	_keys = _layer(_draw_keys)


func _layer(paint: Callable) -> Layer:
	var l := Layer.new(paint)
	_world.add_child(l)
	return l


func _build_hud() -> void:
	var touchy := _touchy()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S3)
	var pic := UI.tex_rect("p_ha")
	pic.custom_minimum_size = Vector2(78, 78)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	_say = UI.label("", 27 if touchy else 25, UI.PAPER_LIGHT)
	_say.add_theme_font_override("font", Access.font(UI.FONT_STRONG, "strong"))
	_say.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_say)
	_say_box = HudSkin.plate(row, "rim")
	add_child(_say_box)
	_cut = Control.new()
	_cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut.clip_contents = true
	_cut.draw.connect(_draw_cut)
	add_child(_cut)
	_skip = UI.button(Loc.t("btn_skip"), leave, Vector2(150, 64 if touchy else UI.MIN_TOUCH))
	_skip.focus_mode = Control.FOCUS_NONE   # Space rows, Enter must not leave by accident: Esc or Start does
	add_child(_skip)
	HudSkin.flush()
	_place_hud()


func _place_hud() -> void:
	var m := SafeArea.insets(Vector2(_w, _h))
	var right := _w - m.z - 16.0
	_skip.reset_size()
	_skip.position = Vector2(right - _skip.size.x, 14.0 + m.y)
	var cut_w := 300.0
	_cut.size = Vector2(cut_w, 104)
	_cut.position = Vector2(minf(_w * 0.5 + 40.0, _skip.position.x - cut_w - 16.0), 12.0 + m.y)
	_say_box.position = Vector2(m.x + 16.0, 12.0 + m.y)
	_say_box.custom_minimum_size = Vector2(_cut.position.x - 16.0 - _say_box.position.x, 100)
	_say_box.size = _say_box.custom_minimum_size


func _touchy() -> bool:
	return touch != null or bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available()


## Skip says which key does it, for players without a pointer.
func _label_skip() -> void:
	var by: String = {"keyboard": "Esc", "mouse": "Esc", "gamepad": Keymap.pad_name(JOY_BUTTON_START)}.get(_dev, "")
	var text := Loc.t("btn_skip") + (" (%s)" % by if by != "" else "")
	if _skip.text != text:
		_skip.text = text
		_place_hud()


func _add_touch() -> void:
	if touch != null:
		return
	touch = load("res://src/game/touch_controls.gd").new()
	touch.set("show_stake", false)
	touch.set("gate", func() -> bool: return phase != PAGE and not _left)
	add_child(touch)
	for n: String in ["special", "special_label"]:   # the battle special has no place here
		(touch.get(n) as CanvasItem).visible = false
	_dev = "touch"


# ---------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	_away = false
	_note(e)
	_label_skip()


func _note(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		_touched = Time.get_ticks_msec()
	elif e is InputEventScreenTouch:
		_dev = "touch"
		_touched = Time.get_ticks_msec()
		if e.pressed:
			_fingers[e.index] = true
		else:
			_fingers.erase(e.index)
		if phase != PAGE:
			_add_touch()
	elif e is InputEventMouse:
		# browsers report a finger as a moving mouse too
		if e.device == InputEvent.DEVICE_ID_EMULATION or not _fingers.is_empty() or Time.get_ticks_msec() - _touched < 800:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_mouse = e.pressed and not (get_viewport().gui_get_hovered_control() is Button)
			_dev = "mouse"
		elif e is InputEventMouseMotion and e.relative.length() > 2.0:
			_dev = "mouse"
	elif e is InputEventKey:
		if _dev != "mouse":   # WASD with a mouse in the other hand: the mouse still aims
			_dev = "keyboard"
		if e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or e.physical_keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			leave()
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		_dev = "gamepad"
		if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
			get_viewport().set_input_as_handled()
			leave()


func _move_input() -> Vector2:
	var v := _steer.read()
	if touch != null and (touch.get("move_vec") as Vector2).length() > 0.05:
		v = touch.get("move_vec")
	return v


## The player's own finger on the trigger, not the auto-attack setting.
func _pressing() -> bool:
	if _mouse or (touch != null and bool(touch.get("attack_down"))):
		return true
	return Input.is_action_pressed("attack") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _wants_attack() -> bool:
	return _pressing() or bool(Save.get_v("auto_attack", false)) and player.position.distance_to(ship.position) < 460.0


## The mouse aims when it shoots; everybody else is aimed at the one ship there is.
func _aim() -> Vector2:
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy.length() > 0.4:
		return joy.normalized()
	var to := ship.position - player.position
	if _dev == "mouse" and _mouse:
		var m := _world.get_local_mouse_position() - player.position
		if m.length() > 4.0:
			to = m
	return to.normalized()


# ---------------------------------------------------------------- the play

func _process(delta: float) -> void:
	if _mouse and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):   # let go while the window was away
		_mouse = false
	if not _away and not _left:
		step(minf(delta, 0.05 * maxf(1.0, Fx.base_ts)))


func step(delta: float) -> void:
	if phase == PAGE:
		return
	t += delta
	_pt += delta
	_step_player(delta)
	_step_ship(delta)
	_step_shots(delta)
	_step_phase(delta)
	_step_water(delta)
	_hitfx.update(delta)
	_refresh(delta)


func _set_phase(p: int) -> void:
	phase = p
	_pt = 0.0


func _hurry() -> bool:
	return _awake > HURRY


func _step_phase(delta: float) -> void:
	match phase:
		TRY:
			if bounces >= 3 or _pt > LOOK_SEC or _hurry():
				_set_phase(LURE)
				_tell("bounce" if bounces > 0 else "lure")
			elif glided:
				_set_phase(LURE)
		LURE:
			if glided and line_key != "glide" and not _over.has(true):
				_tell("glide")
				_pt = 0.0
			elif line_key == "glide" and _pt > 2.0:
				_quiet()
		RISE:
			tide = move_toward(tide, HIGH, delta * 0.7)
			if tide >= HIGH and _pt > 2.6:
				_quiet()
		HUSH:
			if _pt > QUIET:
				if _pt - delta <= QUIET:
					Sfx.cue("flute")
				tide = move_toward(tide, LOW_TIDE, delta * FALL * (2.5 if _hurry() else 1.0))
			if tide < SHOW - 0.1:
				_set_phase(LOW)
				_tell("low")
		LOW:
			tide = move_toward(tide, LOW_TIDE, delta * FALL)
		STUCK:
			tide = move_toward(tide, LOW_TIDE, delta * FALL)
			_idle += delta
		BREAK:
			tide = move_toward(tide, LOW_TIDE, delta * FALL)
			if _pt > 2.5:
				_open_page()


## The sound goes first, then the water.
func _quiet() -> void:
	_set_phase(HUSH)
	_tell("hush")
	Music.stop()


func _side_of(p: Vector2) -> float:
	return -1.0 if p.x < _field.x else 1.0


## The ship lies between the boat and the stakes, not after it: it has to let the boat by.
func _in_the_way() -> bool:
	return not _chase and _side == _side_of(ship.position) \
			and absf(ship.position.x - _field.x) < absf(player.position.x - _field.x) + 60.0


## The next thing to do is to row over the stakes with the ship behind.
func _should_cross() -> bool:
	return (phase == LURE and not glided or phase == LOW) and not _chase and _side == _side_of(ship.position)


func _step_player(delta: float) -> void:
	player.immune_t = maxf(0.0, player.immune_t - delta)
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	var mv := _move_input()
	var push := touch != null and bool(touch.get("dash_pressed"))
	if mv.length() > 0.05 or push or _pressing():
		_still = 0.0
		_awake += delta
	else:
		_still += delta
	if touch != null:
		touch.set("dash_pressed", false)
	if (push or Input.is_action_just_pressed("dash")) and _dash_cd <= 0.0:
		_dash_dir = mv.normalized() if mv.length() > 0.2 else Vector2.from_angle(player.heading)
		_dash_t = 0.2
		_dash_cd = 1.1
		Sfx.play("dash")
	if _dash_t > 0.0:
		_dash_t -= delta
		player.vel = _dash_dir * 720.0
	elif player.immune_t > 1.1:   # just rammed: the blow carries the boat
		player.vel = player.vel.move_toward(Vector2.ZERO, 900.0 * delta)
	else:
		player.vel = Steer.velocity(player.vel, mv * player.speed if mv.length() > 0.05 else Vector2.ZERO, player.speed, true, delta)
	player.position += player.vel * delta
	_moved += player.vel.length() * delta
	if player.vel.length() > 20.0:
		player.heading = lerp_angle(player.heading, player.vel.angle(), 1.0 - exp(-20.0 * delta))
	if phase < BREAK and _wants_attack():
		_idle = 0.0
		if _atk_cd <= 0.0:
			_shoot(_aim())
	_meet_hull()
	var at := player.position
	at.y = clampf(at.y, TOP + 40.0, _h - 46.0)
	at.x = clampf(at.x, _bank(at.y, 0) + 30.0, _bank(at.y, 1) - 30.0)
	player.position = at
	if absf(at.x - _field.x) > LINE:
		_side = _side_of(at)
	player.fog_alpha = 0.55 if player.immune_t > 0.0 and (_calm or fmod(player.immune_t, 0.24) < 0.12) else 1.0


## The hull is solid, and it hurts when it comes under way.
func _meet_hull() -> void:
	if phase >= BREAK:
		return
	var near := _axis_point(player.position)
	var off := player.position - near
	var room := HULL_R + 16.0
	if off.length() >= room:
		return
	var away := off.normalized() if off.length() > 1.0 else Vector2.from_angle(ship.heading + PI * 0.5)
	player.position = near + away * room
	if phase != STUCK and _in_the_way():   # it is rowing off: nobody gets hurt or pinned to the bank
		ship.position -= away * (room - off.length()) * 0.5
		return
	if phase == STUCK or phase == HUSH or player.immune_t > 0.0 or _ship_v < 14.0:
		return
	player.immune_t = 1.6
	player.flash = 1.0
	_dash_t = 0.0
	player.vel = away * 460.0
	_ship_v *= 0.3
	Sfx.play("hurt")
	Fx.shake(5.0)
	Haptics.bad()
	_ripple(player.position, 70.0)
	if phase == LOW and _pt > GRACE and again < MAX_AGAIN and _awake < HURRY - 14.0:
		again += 1
		_set_phase(RISE)
		_tell("again")
		Sfx.play("splash", 0.7, 0.7)
	elif phase == TRY or phase == LURE and not glided:
		_tell("bump")


func _step_ship(delta: float) -> void:
	_lurch = move_toward(_lurch, 0.0, delta * 0.5)
	if phase >= STUCK:
		return
	var fast := 1.7 if _hurry() else 1.0
	var speed: float = {TRY: 46.0, LURE: 112.0, RISE: 60.0, HUSH: 0.0, LOW: 100.0}[phase] * fast
	var goal := player.position
	var here := _side_of(ship.position)
	var clear := absf(ship.position.x - _field.x) >= _reach()
	if _side != here:
		_chase = true
	elif clear:
		_chase = false
	if player.immune_t > 0.0:
		speed *= 0.4   # it lets the boat get clear
	elif _in_the_way():   # round behind the boat, the far way from it
		goal = Vector2(_field.x + here * 400.0, _field.y + (-150.0 if player.position.y > ship.position.y else 150.0))
	elif not _chase and (_still > STILL or _awake < 0.5) and ship.position.distance_to(player.position) < LIE_OFF:
		speed = 0.0
	var want := (goal - ship.position).angle() if phase != HUSH else ship.heading   # they rest on their oars and listen
	ship.heading = rotate_toward(ship.heading, want, delta * 0.95 * fast)
	var ahead := cos(angle_difference(ship.heading, want))
	# slow to gather way and slow to lose it: that is its weight
	_ship_v = move_toward(_ship_v, speed * clampf(ahead, 0.3, 1.0), delta * (55.0 if _ship_v < speed else 38.0) * fast)
	var at := ship.position + Vector2.from_angle(ship.heading) * _ship_v * delta
	if not _chase and (at.x - _field.x) * here < _reach():   # it does not come near the stakes for nothing
		at.x = move_toward(ship.position.x, _field.x + here * _reach(), delta * 70.0)
	var along := absf(cos(ship.heading))
	var across := absf(sin(ship.heading))
	var tall := across * 104.0 + along * 46.0
	at.y = clampf(at.y, TOP + tall, _h - 10.0 - tall)
	var room := 14.0 + along * 100.0 + across * 46.0 + (HIGH - tide) * 44.0   # clear of the mud
	at.x = clampf(at.x, _bank(at.y, 0) + room, _bank(at.y, 1) - room)
	ship.position = at
	for i in STAKES.size():
		var s := _field + STAKES[i]
		var under := _axis_point(s).distance_to(s) < HULL_R
		# caught once a stake is well inside the bow, not when it first touches
		if _chase and tide < DRAFT and phase != RISE and (under and _axis_point(s, 32.0).distance_to(s) < 36.0 or _amidships(s)):
			_impale()
			return
		if under and not _over[i]:
			_ripple(s, 34.0)
			if tide >= DRAFT:
				glided = true
				Sfx.play("splash", 0.25, 1.5)
		_over[i] = under


## How far from the middle of the stakes the hull lies clear of them, as it is turned now.
func _reach() -> float:
	return LINE + HULL_R + absf(cos(ship.heading)) * HULL_L


## Beside the middle of the hull, up to the oars: at low water no slanting course may slip between two stakes.
func _amidships(s: Vector2) -> bool:
	var d := s - ship.position
	var ax := Vector2.from_angle(ship.heading)
	return absf(d.dot(ax)) < 34.0 and absf(d.cross(ax)) < HULL_R + 10.0


func _impale() -> void:
	_set_phase(STUCK)
	for i in STAKES.size():
		var s := _field + STAKES[i]
		if _axis_point(s).distance_to(s) < HULL_R + 11.0:
			_pins.append(i)
			_planks_at(s, 4)
			_ripple(s, 90.0)
			_hitfx.chips(s, Vector2.ZERO, WOOD, 7)
	_ship_v = 0.0
	_lurch = 0.16 if randf() < 0.5 else -0.16
	ship.flash = 1.0
	_idle = 0.0
	Sfx.play("crack", 1.0, 0.65)
	Sfx.play("boom", 0.55, 0.8)
	Fx.shake(11.0)
	Fx.hitstop(0.09)
	Haptics.hit()
	Music.play(FIGHT_MUSIC)
	Sfx.cue("drum")
	_tell("stuck")


func _wound(amount: float) -> void:
	var before := ship.hp
	ship.hp = maxf(0.0, ship.hp - amount)
	for mark: float in [75.0, 50.0, 25.0]:
		if before > mark and ship.hp <= mark:   # the hull gives a little more
			Sfx.play("crack", 0.8, 0.9)
			_planks_at(ship.position + Vector2.from_angle(randf() * TAU) * 30.0, 3)
			_lurch = -signf(_lurch) * 0.09 if _lurch != 0.0 else 0.09
	if ship.hp <= 0.0 and phase == STUCK:
		_break()


func _break() -> void:
	_set_phase(BREAK)
	ship.visible = false
	Sfx.play("crack", 1.0, 0.5)
	Sfx.play("boom", 0.8, 0.7)
	Sfx.play("splash", 0.9, 0.7)
	Fx.shake(13.0)
	Fx.hitstop(0.12)
	Haptics.good()
	_planks_at(ship.position, 9)
	_hitfx.chips(ship.position, Vector2.ZERO, WOOD, 16)
	_hitfx.star(ship.position, 90.0)
	for k in [-70.0, 0.0, 70.0]:
		_ripple(ship.position + Vector2.from_angle(ship.heading) * k, 120.0)
	_tell("broke")


func _shoot(dir: Vector2) -> void:
	_atk_cd = RATE
	_shots += 1
	player.heading = lerp_angle(player.heading, dir.angle(), 0.5)
	var p := Proj.new()
	p.set_process(false)   # moved in _step_shots, with everything else
	p.position = player.position + dir * 26.0
	p.vel = dir * ARROW_SPEED
	p.rotation = dir.angle()
	p.life = 0.95
	_shots_layer.add_child(p)
	_projs.append(p)
	Sfx.play("shoot", 0.7)


func _step_shots(delta: float) -> void:
	for i in range(_projs.size() - 1, -1, -1):
		var p := _projs[i]
		p.prev = p.position
		p.position += p.vel * delta
		p.life -= delta
		var at := _hull_hit(p.prev, p.position)
		if at != Vector2.INF and phase < BREAK:
			if phase == STUCK:
				_bite(at, p.vel)
			else:
				_bounce(at, p.vel)
			p.life = 0.0
		elif p.life <= 0.0:
			_ripple(p.position, 16.0)
		if p.life <= 0.0 or not Rect2(-60, -60, _w + 120.0, _h + 120.0).has_point(p.position):
			_projs.remove_at(i)
			p.queue_free()
	for i in range(_loose.size() - 1, -1, -1):
		var a := _loose[i]
		a["age"] += delta
		a["p"] += a["v"] * delta
		a["v"] *= pow(0.12, delta)
		a["rot"] += a["spin"] * delta
		if a["age"] > 0.75:
			_ripple(a["p"], 18.0)
			_loose.remove_at(i)


func _bounce(at: Vector2, vel: Vector2) -> void:
	bounces += 1
	var out := (at - _axis_point(at)).normalized()
	_loose.append({"p": at + out * 8.0, "v": vel.bounce(out) * 0.34 + out * 90.0, "rot": vel.angle(),
		"spin": 0.0 if _calm else (17.0 if bounces % 2 == 0 else -17.0), "age": 0.0})
	_hitfx.cut(at, out, UI.PAPER_LIGHT, 2)
	Sfx.play("stake", 0.6, 1.9)
	if bounces == 1:
		Haptics.tap()


func _bite(at: Vector2, vel: Vector2) -> void:
	ship.flash = 1.0
	_hitfx.cut(at, vel, UI.GOLD, 5)
	_hitfx.chips(at, -vel, WOOD, 4)
	Sfx.play("hit", 0.8, 0.85)
	Fx.shake(3.0)
	_wound(ARROW)


# ---------------------------------------------------------------- geometry

func _axis(half := HULL_L) -> Vector2:
	return Vector2.from_angle(ship.heading) * half


func _axis_point(p: Vector2, half := HULL_L) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p, ship.position - _axis(half), ship.position + _axis(half))


## Where the path a -> b meets the planks (Vector2.INF: nowhere).
func _hull_hit(a: Vector2, b: Vector2) -> Vector2:
	var q := Geometry2D.get_closest_points_between_segments(a, b, ship.position - _axis(), ship.position + _axis())
	if q[0].distance_to(q[1]) > HULL_R + 4.0:
		return Vector2.INF
	var out := (a - q[1]).normalized()
	return q[1] + out * HULL_R


## x of the painted bank at height y; side 0 = left, 1 = right.
func _bank(y: float, side: int) -> float:
	var v := clampf((y - _bg_rect.position.y) / _bg_rect.size.y, 0.0, 1.0)
	var i := 1
	while i < BANKS.size() - 1 and BANKS[i].x < v:
		i += 1
	var a := BANKS[i - 1]
	var b := BANKS[i]
	var k := smoothstep(0.0, 1.0, (v - a.x) / (b.x - a.x))
	return _bg_rect.position.x + _bg_rect.size.x * lerpf(a[side + 1], b[side + 1], k)


## How much of a stake stands above the water, 0..1.
func _bare() -> float:
	return clampf((SHOW - tide) / (SHOW - LOW_TIDE), 0.0, 1.0) * 0.78


# ---------------------------------------------------------------- water and small things

func _step_water(delta: float) -> void:
	var pull := 14.0
	if phase == HUSH:
		pull = 0.0 if _pt <= QUIET else 120.0   # dead calm, then it runs out to sea
	elif phase == RISE:
		pull = -170.0
	elif phase >= LOW and tide > LOW_TIDE + 0.01:
		pull = 100.0
	_flow_v = lerpf(_flow_v, pull, clampf(delta * 2.5, 0.0, 1.0))
	_flow += _flow_v * delta * (0.35 if _calm else 1.0)
	for i in STAKES.size():
		var up := tide < SHOW - 0.02 * i
		if up and not _out[i]:
			_ripple(_field + STAKES[i], 30.0)
			Sfx.play("splash", 0.18, 1.7)
		_out[i] = up
	for r in _rings:
		r["age"] += delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r["age"] < 0.9)
	for q in _planks:
		q["age"] += delta
		q["p"] += q["v"] * delta
		q["v"] = (q["v"] as Vector2) * pow(0.25, delta) + Vector2(_flow_v * delta * 0.5, 0)
		q["rot"] += q["spin"] * delta
		q["spin"] *= pow(0.3, delta)
	_wake_t += delta
	if _wake_t >= 0.1:
		_wake_t = 0.0
		if phase < STUCK and _ship_v > 12.0:
			_wake.append({"p": ship.position - _axis() * 1.5, "d": Vector2.from_angle(ship.heading + PI * 0.5), "age": 0.0, "w": 24.0, "a": _ship_v / 110.0, "of": 0})
		if player.vel.length() > 60.0:
			_wake.append({"p": player.position - player.vel.normalized() * 34.0, "d": player.vel.normalized().orthogonal(), "age": 0.0, "w": 7.0, "a": 0.6, "of": 1})
	for k in _wake:
		k["age"] += delta
	while not _wake.is_empty() and (_wake[0]["age"] > 1.5 or _wake.size() > (16 if _low else 40)):
		_wake.pop_front()


func _ripple(at: Vector2, r: float) -> void:
	if _rings.size() < 14:
		_rings.append({"p": at, "r": r, "age": 0.0})


func _planks_at(at: Vector2, n: int) -> void:
	for i in (ceili(n * 0.4) if _low else n):
		if _planks.size() >= 26:
			return
		var way := Vector2.from_angle(randf() * TAU)
		_planks.append({"p": at + way * 12.0, "v": way * randf_range(60.0, 190.0) * (0.4 if _calm else 1.0), "rot": randf() * TAU,
			"spin": 0.0 if _calm else randf_range(-7.0, 7.0), "age": 0.0, "len": randf_range(14.0, 34.0)})


func _tell(key: String) -> void:
	if line_key == key:
		return
	line_key = key
	_say.text = Loc.t("ft_" + key)
	if not _calm:
		_say.modulate.a = 0.0
		_say.create_tween().tween_property(_say, "modulate:a", 1.0, 0.18)


## Asks for the redraws: what moves every frame, the rest when it has changed.
func _refresh(delta := 0.0) -> void:
	var shake := Vector2.ZERO
	if Fx.shake_amount > 0.0 and not _calm:
		shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * Fx.shake_amount
	_world.position = shake
	if _lurch != 0.0 or phase == STUCK:   # it lies over on the stakes
		ship.rotation = 0.0 if _calm else sin(t * 9.0) * _lurch * 0.6 + 0.05
	_slow += delta
	if absf(tide - _drawn_tide) > 0.004 and (_slow >= 0.05 or _drawn_tide < 0.0):
		_drawn_tide = tide
		_slow = 0.0
		_shore.queue_redraw()
		_stakes.queue_redraw()
		_tips.queue_redraw()
	elif phase == STUCK and _pt < 0.1:
		_tips.queue_redraw()
	_river.queue_redraw()
	_top.queue_redraw()
	_cut.queue_redraw()
	var want := ""
	if phase < BREAK and _dev != "touch":
		if phase == STUCK:
			want = "attack" if _idle > 1.0 else ""
		elif _moved < 120.0 and (t < 14.0 or _still > CUE):
			want = "both" if _shots == 0 and phase == TRY else "move"
		elif _should_cross() and _still > CUE:
			want = "move"
		elif phase == TRY and (_shots == 0 or _still > CUE):
			want = "attack"
	var key := want + _dev if want != "" else ""
	if key != _hint:
		_hint = key
		_keys.queue_redraw()
	if want != "":
		_keys.position = player.position
	if touch != null:
		var ring := -1
		if phase == STUCK:
			ring = 1 if _idle > 1.0 else -1
		elif phase < STUCK and (_moved < 120.0 or _should_cross() and _still > CUE):
			ring = 0
		elif phase == TRY and (_shots == 0 or _still > CUE):
			ring = 1
		touch.set("tut_step", ring)
	var way := _should_cross()
	if way or _trail.visible:
		_trail.visible = way
		_trail.queue_redraw()


# ---------------------------------------------------------------- painting

func _draw_bg(c: Node2D) -> void:
	var bg := Fx.tex("bg_arena")
	if bg != null:
		c.draw_texture_rect(bg, _bg_rect, false)
	else:
		c.draw_rect(_bg_rect, Color("6fa8b5"))


## The depth of the water and the mud it leaves bare along the banks and round the stakes.
func _draw_shore(c: Node2D) -> void:
	c.draw_rect(Rect2(-20, -20, _w + 40.0, _h + 40.0), Color(DEEP, 0.05 + tide * 0.38))
	var out := (HIGH - tide) / (HIGH - LOW_TIDE)
	if out <= 0.01:
		return
	# shallows, then bars of mud that run together: all the foam first, then all the wet edges, then the mud
	var k := smoothstep(0.15, 1.0, out)
	for q: Array in [[1.0, 0.07], [0.84, 0.08], [0.68, 0.09]]:
		DrawKit.oval(c, _field + Vector2(2, 14), 185.0 * k * q[0], 310.0 * k * q[0], Color(0.90, 0.84, 0.62, q[1]))
	var bar := smoothstep(0.45, 1.0, out)
	if bar > 0.0:
		for q: Array in [[7.0, Color(FOAM, 0.55)], [2.0, WET], [-4.0, MUD], [-11.0, MUD.lightened(0.08)]]:
			for i in STAKES.size():
				var p := _field + STAKES[i] + Vector2(0, 18)
				for j in 3:
					var h := i * 31 + j * 17
					var off := Vector2((h * 13) % 64 - 32, (h * 7) % 34 - 17) * bar
					DrawKit.oval(c, p + off, maxf(0.0, (30.0 + h % 24) * bar + q[0]), maxf(0.0, (13.0 + h % 11) * bar + q[0] * 0.7), q[1])
	var step_y := 24.0
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		var y := -20.0
		while y < _h + 20.0:
			var y2 := y + step_y
			var a := _bank(y, side)
			var b := _bank(y2, side)
			var wa := (34.0 + sin(y * 0.031 + side * 2.0) * 12.0) * out * s
			var wb := (34.0 + sin(y2 * 0.031 + side * 2.0) * 12.0) * out * s
			var foam := 5.0 * s
			DrawKit.poly_q(c, PackedVector2Array([Vector2(a + wa, y), Vector2(a + wa + foam, y), Vector2(b + wb + foam, y2), Vector2(b + wb, y2)]), Color(FOAM, 0.6 * out))
			DrawKit.poly_q(c, PackedVector2Array([Vector2(a - 6.0 * s, y), Vector2(a + wa, y), Vector2(b + wb, y2), Vector2(b - 6.0 * s, y2)]), Color(MUD, 0.92))
			DrawKit.poly_q(c, PackedVector2Array([Vector2(a - 6.0 * s, y), Vector2(a + wa * 0.45, y), Vector2(b + wb * 0.45, y2), Vector2(b - 6.0 * s, y2)]), BANK)
			DrawKit.line_q(c, Vector2(a + wa, y), Vector2(b + wb, y2), 4.0, WET)
			y = y2


## Streaks that drift with the current, wakes, rings and the shadow of the hull.
func _draw_river(c: Node2D) -> void:
	var n := 12 if _low else 26
	var strength := clampf(absf(_flow_v) / 120.0, 0.0, 1.0)
	for i in n:
		var y := TOP + 24.0 + fmod(i * 211.0, _h - TOP - 60.0)
		var left := _bank(y, 0) + 60.0
		var span := _bank(y, 1) - 60.0 - left
		var len_s := 26.0 + (i % 4) * 12.0 + 60.0 * strength
		var u := fposmod(i * 0.377 * span + _flow * (0.7 + (i % 3) * 0.25), span)
		var fade := clampf(minf(u, span - u) / 70.0, 0.0, 1.0)
		var at := Vector2(left + u, y + (0.0 if _calm else sin(t * 1.3 + i) * 3.0))
		DrawKit.line_q(c, at, at + Vector2(len_s, 0), 3.0, Color(FOAM, (0.10 + 0.38 * strength) * fade))
	var last: Array[Dictionary] = [{}, {}]   # the ship's ribbon and the boat's
	for w in _wake:
		var of: int = w["of"]
		var was := last[of]
		last[of] = w
		if was.is_empty() or (was["p"] as Vector2).distance_to(w["p"]) > 90.0:
			continue
		var age: float = w["age"]
		var tone := Color(FOAM, 0.5 * (1.0 - age / 1.5) * clampf(w["a"], 0.0, 1.0))
		var d0: Vector2 = was["d"] * (float(was["w"]) + float(was["age"]) * 26.0)
		var d1: Vector2 = w["d"] * (float(w["w"]) + age * 26.0)
		DrawKit.line_q(c, was["p"] + d0, w["p"] + d1, 5.0 + age * 5.0, tone)
		DrawKit.line_q(c, was["p"] - d0, w["p"] - d1, 5.0 + age * 5.0, tone)
	for r in _rings:
		var k: float = r["age"] / 0.9
		var rad: float = float(r["r"]) * (0.8 if _calm else 0.3 + 0.7 * sqrt(k))
		DrawKit.ring(c, r["p"], rad, rad * 0.7, 0.86, Color(FOAM, 0.75 * (1.0 - k)))
	if phase < BREAK:
		var ax := Vector2.from_angle(ship.heading)
		for k in [-66.0, -22.0, 22.0, 66.0]:
			DrawKit.disc(c, ship.position + ax * k + Vector2(10, 16), 46.0, Color(0.03, 0.08, 0.14, 0.13))
		if phase < STUCK and _ship_v > 10.0:   # the water it pushes ahead
			var bow := ship.position + ax * 108.0
			var a := clampf(_ship_v / 100.0, 0.0, 1.0)
			for s: float in [-1.0, 1.0]:
				var side := ax.orthogonal() * s
				DrawKit.line_q(c, bow + ax * 8.0, bow - ax * 46.0 + side * 44.0, 7.0, Color(FOAM, 0.6 * a))
				DrawKit.line_q(c, bow + ax * 2.0 + side * 12.0, bow - ax * 72.0 + side * 62.0, 4.0, Color(FOAM, 0.34 * a))


func _stake_box(i: int) -> Rect2:
	var w := STAKE_H * _stake_tex.get_width() / float(_stake_tex.get_height())
	return Rect2(_field + STAKES[i] + Vector2(-w * 0.5, -STAKE_H * 0.62), Vector2(w, STAKE_H))


## A stake shows from the tip down to the water; the rest is a shadow under it.
func _draw_stakes(c: Node2D) -> void:
	if _stake_tex == null:
		return
	var bare := _bare()
	var src := _stake_tex.get_size()
	for i in STAKES.size():
		var r := _stake_box(i)
		var cut := r.size.y * bare
		if bare < 1.0:
			c.draw_texture_rect_region(_stake_tex, Rect2(r.position + Vector2(0, cut), Vector2(r.size.x, r.size.y - cut)),
				Rect2(0, src.y * bare, src.x, src.y * (1.0 - bare)), Color(0.08, 0.18, 0.25, 0.46 - 0.06 * bare))
	if bare <= 0.0:
		return
	for i in STAKES.size():
		var r := _stake_box(i)
		var cut := r.size.y * bare
		DrawKit.oval(c, r.position + Vector2(r.size.x * 0.5, cut), r.size.x * 0.75, 6.0, Color(FOAM, 0.8))
		c.draw_texture_rect_region(_stake_tex, Rect2(r.position, Vector2(r.size.x, cut)), Rect2(0, 0, src.x, src.y * bare))


## The stakes that went through the hull stand out of its deck, in a ring of broken planks.
func _draw_tips(c: Node2D) -> void:
	if phase != STUCK or _stake_tex == null:
		return
	var src := _stake_tex.get_size()
	for i in _pins:
		var r := _stake_box(i)
		var foot := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.62)
		for k in 7:
			var way := Vector2.from_angle(k * TAU / 7.0 + i)
			DrawKit.tri(c, foot + way.orthogonal() * 7.0, foot - way.orthogonal() * 7.0, foot + way * (22.0 + (k * 5) % 9), UI.INK)
			DrawKit.tri(c, foot + way.orthogonal() * 4.0, foot - way.orthogonal() * 4.0, foot + way * (17.0 + (k * 5) % 9), WOOD.lightened(0.25))
		DrawKit.oval(c, foot, 14.0, 9.0, Color("1b0f08"))
		c.draw_texture_rect_region(_stake_tex, Rect2(r.position, Vector2(r.size.x, r.size.y * 0.64)), Rect2(0, 0, src.x, src.y * 0.64))


func _draw_top(c: Node2D) -> void:
	for q in _planks:
		var way := Vector2.from_angle(q["rot"]) * float(q["len"]) * 0.5
		var a := clampf(6.0 - float(q["age"]), 0.0, 1.0)
		DrawKit.line_q(c, q["p"] - way * 1.1, q["p"] + way * 1.1, 10.0, Color(UI.INK, a))
		DrawKit.line_q(c, q["p"] - way, q["p"] + way, 6.0, Color(WOOD.lightened(0.15), a))
	if phase == STUCK:
		_draw_cracks(c)
		DrawKit.inked_ring(c, ship.position, 124.0, Pal.pick("bad", UI.RED))
	elif phase == BREAK:
		_draw_halves(c)
	for a in _loose:
		var way := Vector2.from_angle(a["rot"]) * 17.0
		var p: Vector2 = a["p"]
		var fade := clampf((0.75 - float(a["age"])) * 4.0, 0.0, 1.0)
		DrawKit.line_q(c, p - way, p + way, 4.0, Color(UI.INK, fade))
		DrawKit.tri_q(c, p + way * 1.5, p + way * 0.8 + way.orthogonal() * 0.3, p + way * 0.8 - way.orthogonal() * 0.3, Color(0.85, 0.85, 0.85, fade))
		DrawKit.line_q(c, p - way, p - way * 1.4 + way.orthogonal() * 0.25, 3.0, Color(UI.RED, fade))
	if _hitfx.active():
		_hitfx.draw(c)


## Splits that run across the deck, more of them as the hull gives way.
func _draw_cracks(c: Node2D) -> void:
	var n := 2 + int((SHIP_HP - ship.hp) / 14.0)
	var ax := Vector2.from_angle(ship.heading)
	var side := ax.orthogonal()
	for i in n:
		var from := ship.position + ax * (fmod(i * 47.0, 130.0) - 65.0) + side * (30.0 if i % 2 == 0 else -30.0)
		for k in 4:
			var to := from + side * (-13.0 if i % 2 == 0 else 13.0) + ax * (9.0 if (k + i) % 2 == 0 else -7.0)
			DrawKit.line_q(c, from, to, 5.0 - k, Color("1b0f08"))
			from = to


func _draw_halves(c: Node2D) -> void:
	if _ship_tex == null or _pt > 2.4:
		return
	var k := _pt / 2.4
	var src := _ship_tex.get_size()
	var sc := ship.tex_h / src.y
	var ax := Vector2.from_angle(ship.heading)
	var sink := Color.WHITE.lerp(Color(0.25, 0.42, 0.52), smoothstep(0.1, 0.8, k))
	sink.a = 1.0 - smoothstep(0.45, 1.0, k)
	var part := 1.0 - pow(1.0 - k, 2.0)
	for f: float in [1.0, -1.0]:
		var at := ship.position + ax * f * (ship.tex_h * 0.25 + 46.0 * part) + Vector2(0, 14.0 * k)
		c.draw_set_transform(at, ship.heading + PI * 0.5 + (0.0 if _calm else f * 0.5 * part), Vector2.ONE * (1.0 - 0.12 * k))
		var half := Vector2(src.x * sc, src.y * sc * 0.5)
		c.draw_texture_rect_region(_ship_tex, Rect2(-half * 0.5, half), Rect2(0, 0.0 if f > 0.0 else src.y * 0.5, src.x, src.y * 0.5), sink)
	c.draw_set_transform(Vector2.ZERO)


# ---- the river seen from the side: water, stakes and the hull over or on them

func _draw_cut() -> void:
	var c := _cut
	var sz := c.size
	var box := Rect2(Vector2.ZERO, sz)
	DrawKit.rect_q(c, box, UI.INK)
	DrawKit.rect_q(c, box.grow(-3), UI.PAPER)
	var bed := sz.y - CUT_BED
	var deep := 10.0 + 44.0 * tide   # at DRAFT the keel is just as high as the tips
	var level := bed - deep
	var mid := sz.x * 0.5
	var stake_h := CUT_STAKE
	var hx := mid + clampf((ship.position.x - _field.x) / 430.0, -1.0, 1.0) * (mid - 46.0)
	var face := 1.0 if cos(ship.heading) >= 0.0 else -1.0
	if phase < BREAK:
		_draw_side_ship(c, Vector2(hx, level), face)
	DrawKit.rect_q(c, Rect2(3, level, sz.x - 6.0, deep), Color(0.23, 0.44, 0.60, 0.72))
	DrawKit.rect_q(c, Rect2(3, level - 1.5, sz.x - 6.0, 3.0), Color(FOAM, 0.95))
	for x: float in [-26.0, 0.0, 26.0]:
		var foot := Vector2(mid + x, bed)
		DrawKit.line_q(c, foot, foot - Vector2(0, stake_h - 9.0), 9.0, UI.INK)
		DrawKit.line_q(c, foot, foot - Vector2(0, stake_h - 9.0), 5.0, WOOD)
		DrawKit.tri_q(c, foot + Vector2(-7, 9.0 - stake_h), foot + Vector2(7, 9.0 - stake_h), foot - Vector2(0, stake_h), UI.INK)
	DrawKit.rect_q(c, Rect2(3, bed, sz.x - 6.0, CUT_BED - 3.0), WET)
	if phase == STUCK:
		DrawKit.lozenge_q(c, Vector2(hx, bed - stake_h + 2.0), 9.0, UI.INK)
		DrawKit.lozenge_q(c, Vector2(hx, bed - stake_h + 2.0), 6.0, UI.GOLD)


func _draw_side_ship(c: Control, at: Vector2, face: float) -> void:
	var tip := 0.0
	if phase == STUCK:   # held up by the stakes while the water goes on falling
		at.y = minf(at.y, _cut.size.y - CUT_BED - CUT_STAKE - 6.0)
		tip = 5.0
	for q: Array in [[3.0, UI.INK], [0.0, UI.RED_DEEP]]:
		var g: float = q[0]
		DrawKit.poly_q(c, PackedVector2Array([at + Vector2(-38.0 * face - g * face, -12.0 - g - tip), at + Vector2(44.0 * face + g * face, -16.0 - g + tip),
			at + Vector2(26.0 * face + g * face, 10.0 + g), at + Vector2(-26.0 * face - g * face, 10.0 + g)]), q[1])
	DrawKit.line_q(c, at + Vector2(-2, -13), at + Vector2(-2, -34), 3.0, UI.INK)
	DrawKit.poly_q(c, PackedVector2Array([at + Vector2(-14, -34), at + Vector2(12, -34), at + Vector2(16, -17), at + Vector2(-18, -17)]), UI.GOLD)


# ---- control hints: keycaps, not words

## Big arrows on the water from the boat over the stakes to the other side, lit one after the other.
func _draw_trail(c: Node2D) -> void:
	var way := -_side
	var from := player.position + Vector2(way * 64.0, 0)
	var to := _field.x + way * 210.0
	var n := clampi(ceili((to - from.x) * way / 58.0), 2, 9)
	for i in n:
		var at := from + Vector2(way * 58.0 * i, 0)
		var lit := 0.75 if _calm else 0.3 + 0.7 * maxf(0.0, 1.0 - absf(fposmod(t * 1.1, 1.3) * n - i) / 2.2)
		for q: Array in [[13.0, Color(UI.INK, 0.8 * lit)], [7.0, Color(UI.GOLD_LIGHT, lit)]]:
			for s: float in [-1.0, 1.0]:
				DrawKit.line_q(c, at + Vector2(way * 13.0, 0), at + Vector2(way * -9.0, s * 21.0), q[0], q[1])


func _draw_keys(c: Node2D) -> void:
	if _hint == "":
		return
	var both := _hint.begins_with("both")
	var move := both or _hint.begins_with("move")
	var attack := both or _hint.begins_with("attack")
	var y := 86.0
	if _dev == "gamepad":
		if move:
			var at := Vector2(-52 if both else 0, y)
			_disc_key(c, at, 26.0, UI.PAPER_LIGHT)
			DrawKit.disc(c, at + Vector2(9, 0), 14.0, UI.RED)
		if attack:
			var at := Vector2(52 if both else 0, y)
			_disc_key(c, at, 24.0, UI.RED)
			_letter(c, at, Keymap.pad_name(Keymap.pad_of(Keymap.load_saved(), "attack")), UI.PAPER_LIGHT, 40.0)
		return
	var data := Keymap.load_saved()
	if move:
		var at := Vector2(-66 if both else 0, y)
		for q: Array in [["move_up", Vector2(0, -21)], ["move_left", Vector2(-42, 21)], ["move_down", Vector2(0, 21)], ["move_right", Vector2(42, 21)]]:
			_cap(c, at + q[1], Keymap.key_name(Keymap.key_of(data, q[0], 0)))
	if attack:
		var at := Vector2(74 if both else 0, y)
		if _shots == 0 or _dev == "mouse":   # a mouse with its left button lit
			DrawKit.rect_q(c, Rect2(at - Vector2(20, 30), Vector2(40, 60)), UI.INK)
			DrawKit.rect_q(c, Rect2(at - Vector2(17, 27), Vector2(34, 54)), UI.PAPER_LIGHT)
			DrawKit.rect_q(c, Rect2(at - Vector2(17, 27), Vector2(16, 24)), UI.RED)
			DrawKit.rect_q(c, Rect2(at + Vector2(-17, -3), Vector2(34, 3)), UI.INK)
			at.x += 46.0
		_cap(c, at, Keymap.key_name(Keymap.key_of(data, "attack", 0)))


func _cap(c: Node2D, at: Vector2, text: String) -> void:
	DrawKit.rect_q(c, Rect2(at - Vector2(20, 20), Vector2(40, 42)), UI.INK)
	DrawKit.rect_q(c, Rect2(at - Vector2(17, 17), Vector2(34, 32)), UI.PAPER_LIGHT)
	_letter(c, at - Vector2(0, 1), text, UI.INK, 32.0)


func _disc_key(c: Node2D, at: Vector2, r: float, col: Color) -> void:
	DrawKit.disc(c, at, r + 3.0, UI.INK)
	DrawKit.disc(c, at, r, col)


func _letter(c: Node2D, at: Vector2, text: String, col: Color, room: float) -> void:
	var px := 22
	var w := UI.FONT_STRONG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > room:
		px = maxi(9, int(px * room / w))
		w = UI.FONT_STRONG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(UI.FONT_STRONG, at + Vector2(-w * 0.5, px * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


# ---------------------------------------------------------------- the page

func _open_page() -> void:
	_set_phase(PAGE)
	for n: CanvasItem in [_say_box, _cut, _skip, _keys]:
		n.visible = false
	if touch != null:
		touch.visible = false
		touch.set("tut_step", -1)
	var shade := ColorRect.new()
	shade.color = UI.SCRIM
	UI.full(shade)
	add_child(shade)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", UI.S3)
	col.add_child(UI.misprint(UI.label(Loc.t("ft_page_title"), UI.T_H1, UI.RED)))
	for q: Array in [["true", "ft_page_true", UI.T_BODY_L], ["fiction", "ft_page_fiction", UI.T_BODY]]:
		var badge: Label = TruthBadge.make(q[0], Loc.t("kind_" + q[0]))
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(badge)
		col.add_child(UI.label(Loc.t(q[1]), q[2]))
	var ask := HBoxContainer.new()
	ask.add_theme_constant_override("separation", UI.S3)
	var pic := UI.tex_rect("p_ha")
	pic.custom_minimum_size = Vector2(84, 84)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ask.add_child(pic)
	var words := UI.label(Loc.t("ft_page_ask"), UI.T_BODY_L)
	words.add_theme_font_override("font", Access.font(UI.FONT_STRONG, "strong"))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ask.add_child(words)
	col.add_child(ask)
	_go = UI.primary(UI.button(Loc.t("ft_fight") if _next_scene() == "run" else Loc.t("btn_continue"), leave, Vector2(260, 68)))
	_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_go.disabled = true   # a click or key still going from the fight must not turn the page
	col.add_child(_go)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S5)
	var art := UI.tex_rect("s4_tide")
	art.custom_minimum_size = Vector2(500, 334)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	row.add_child(col)
	var sheet := UI.panel(row)
	sheet.custom_minimum_size = Vector2(minf(_w - 40.0, 1120.0), 0)
	var mid := CenterContainer.new()
	UI.full(mid)
	mid.add_child(sheet)
	add_child(mid)
	page = sheet
	if not _calm:
		UI.enter(sheet, "rise")
	get_tree().create_timer(0.7, false).timeout.connect(_ready_to_go)


func _ready_to_go() -> void:
	if is_instance_valid(_go) and not _left:
		_go.disabled = false
		_go.grab_focus()


func _next_scene() -> String:
	return str(args.get("then", "run"))


## Skip and the button of the page end here.
func leave() -> void:
	if _left:
		return
	if Fx.main != null and Fx.main.get("_busy") == true:  # still coming in: main would drop the change and we would be stuck
		return
	_left = true
	if Save.mark_seen(SEEN):
		Save.save()
	var to: Variant = args.get("then_args", {"episode": EPISODE} if _next_scene() == "run" else {})
	Fx.goto(_next_scene(), to if to is Dictionary else {})
