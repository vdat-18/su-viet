extends Control
## "Trống đồng": call-and-response drum game. The drum plays a short pattern, the player taps it back.
## No game over: a wrong tap replays the pattern (slower after two misses). Every beat flashes its pad
## and the drum, so it is fully playable muted. Drum sounds are synthesised in code (AudioStreamWAV).
## Args: back (scene to return to, default "minigames"). Writes Save "drum_best" (highest level cleared).

const Shell := preload("res://src/ui/game_shell.gd")
const Platform := preload("res://src/core/platform.gd")
const Logic = preload("res://src/core/drum_logic.gd")
const Access = preload("res://src/core/access.gd")
const Haptics = preload("res://src/core/haptics.gd")

const SAVE_KEY := "drum_best"
const FACT_CARD := "c01_trong_dong"  # the fact is quoted from this codex card, never written here
const SR := 22050
const BEAT := 0.62       # seconds between beats of the call
const SLOW_BEAT := 0.85
const FLASH := 0.34
const LEAD_IN := 0.8
const PAUSE_AFTER := 1.3
const STAGE := 600.0
const PAD := Vector2(168, 152)
## pad order = keys 1..4 = up, right, down, left
const COLORS: Array[Color] = [Color("b8321f"), Color("2b3a67"), Color("3f6b3a"), Color("d9a12b")]
const SHAPES: Array[String] = ["circle", "square", "triangle", "diamond"]
const ACTIONS: Array[String] = ["ui_up", "ui_right", "ui_down", "ui_left"]
const FREQ: Array[float] = [82.0, 330.0, 196.0, 131.0]
const BRONZE := Color("9a6a2c")
const BRONZE_DARK := Color("5e3d17")
const BRONZE_LIGHT := Color("d9a95a")

enum State { IDLE, CALL, ANSWER, WAIT }

var args: Dictionary = {}
var _state := State.IDLE
var _rng := RandomNumberGenerator.new()
var _level := 1
var _pattern: Array = []
var _input_seq: Array = []
var _misses := 0
var _clock := 0.0
var _step := 0
var _paused := false     # the help sheet is open: the drum waits
var _next_new := false   # after WAIT: build the next level (true) or replay (false)
var _lit := -1
var _lit_left := 0.0
var _ripple := 1.0
var _stick_held: Array[bool] = [false, false, false, false]

var _stage: Control
var _pads: Array[Button] = []
var _players: Array[AudioStreamPlayer] = []
var _level_label: Label
var _best_label: Label
var _best_box: Control
var _beats: HBoxContainer  # one mark per beat of the pattern
var _lit_boxes := {}
var _msg: Label
var _start_btn: Button
var _restart_btn: Button
var _replay_btn: Button


func _ready() -> void:
	_rng.randomize()
	var content := Shell.open(self, Loc.t("dr_title"), str(args.get("back", "minigames")), {
		"help": Shell.steps([Loc.t("dr_intro")]), "keys": Loc.t("dr_keys"), "on_help": func(open: bool): _paused = open})
	_level_label = Shell.stat(content, "level", "drum")
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 20)
	content.add_child(hb)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(STAGE, 540)
	_stage.draw.connect(_draw_drum)
	hb.add_child(_stage)
	for i in Logic.PADS:
		_pads.append(_make_pad(i))
		_stage.add_child(_pads[i])
		var p := AudioStreamPlayer.new()
		p.stream = make_sound(i)
		add_child(p)
		_players.append(p)
	_stage.resized.connect(_layout_pads)
	_layout_pads()

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UI.S4)
	var side := UI.panel(col)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(side)
	_msg = UI.heading(Loc.t("dr_ready"), UI.T_H2, UI.INDIGO)
	_msg.custom_minimum_size = Vector2(300, 76)
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(_msg)
	_beats = HBoxContainer.new()
	_beats.custom_minimum_size.y = 24
	col.add_child(_beats)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	col.add_child(row)
	_start_btn = UI.primary(UI.button_icon("play", Loc.t("dr_start"), start_game, Vector2(150, 64)))
	_restart_btn = UI.quiet(UI.button(Loc.t("dr_restart"), start_game, Vector2(150, 64)))
	_restart_btn.visible = false
	_replay_btn = UI.button_icon("sound_on", Loc.t("dr_replay"), replay, Vector2(150, 64))
	_replay_btn.disabled = true
	for b: Button in [_start_btn, _replay_btn, _restart_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_best_box = UI.badge("", "gold")
	_best_label = _best_box.get_child(0)
	col.add_child(_best_box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", UI.S3)
	scroll.add_child(vb)
	vb.add_child(UI.label(Loc.t("dr_intro"), UI.T_BODY))
	if Platform.show_keys():
		vb.add_child(UI.well(UI.label(Loc.t("dr_keys"), UI.T_CAPTION)))
	_add_fact(vb)
	vb.add_child(UI.label(Loc.t("dr_note"), UI.T_MICRO, UI.INK_SOFT))
	_update_labels()
	_start_btn.grab_focus.call_deferred()  # after keynav, so Enter starts instead of hitting a pad


## One short sentence from the game's own codex card, with its trust label. Nothing if the card is gone.
func _add_fact(vb: VBoxContainer) -> void:
	var card: Dictionary = Data.codex.get(FACT_CARD, {})
	var body: Variant = card.get("body")
	if not body is Dictionary:
		return
	var first := {}
	for lang: String in body:
		first[lang] = str(body[lang]).get_slice(". ", 0).trim_suffix(".") + "."
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UI.S1)
	box.add_child(UI.heading(Loc.t("dr_fact"), UI.T_H3, UI.RED_DEEP))
	box.add_child(UI.rich(Loc.both(first), UI.T_BODY))
	box.add_child(UI.rich(UI.kind_badge(str(card.get("kind", ""))), UI.T_CAPTION))
	for c: Control in box.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE  # a finger on the words scrolls them
	var room := MarginContainer.new()  # the second plate of the card
	room.add_theme_constant_override("margin_right", UI.S1)
	room.add_theme_constant_override("margin_bottom", UI.S1)
	room.add_child(UI.card(box, "gold"))
	vb.add_child(room)


# ---------------------------------------------------------------- drawing

func _layout_pads() -> void:
	var c := _stage.size * 0.5
	var rx := (_stage.size.x - PAD.x) * 0.5
	var ry := (_stage.size.y - PAD.y) * 0.5
	var at: Array[Vector2] = [Vector2(0, -ry), Vector2(rx, 0), Vector2(0, ry), Vector2(-rx, 0)]
	for i in _pads.size():
		_pads[i].position = c + at[i] - PAD * 0.5
		_pads[i].size = PAD
	_stage.queue_redraw()


func _make_pad(i: int) -> Button:
	var b := Button.new()  # not UI.button: the pad has its own sound, no UI click
	b.custom_minimum_size = PAD
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.tooltip_text = "%d  %s" % [i + 1, Loc.t("dr_pad_%d" % i)]
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var face: StyleBox = UI.SKIN.block(UI.GOLD_LIGHT if st == "hover" else UI.PAPER_LIGHT, COLORS[i])  # the side shows the pad's colour
		b.add_theme_stylebox_override(st, face if face != null else UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_L, 3, 8))
	_lit_boxes[i] = UI.box(COLORS[i], UI.INK, UI.R_L, 8, 8)
	b.pressed.connect(tap.bind(i))
	b.draw.connect(_draw_pad.bind(b, i))
	return b


## Lit pad: filled with its colour, thick ink edge and rays (readable without colour or sound).
func _draw_pad(b: Button, i: int) -> void:
	var lit := _lit == i
	var col := COLORS[i]
	var c := Vector2(b.size.x * 0.5, 62.0)
	if lit:
		b.draw_style_box(_lit_boxes[i], Rect2(Vector2.ZERO, b.size))
	var fill := UI.PAPER if lit else col
	var r := 40.0 if lit and not Access.reduce_motion() else 34.0
	var pts := PackedVector2Array()
	match SHAPES[i]:
		"circle":
			for k in 32:
				pts.append(c + Vector2.from_angle(TAU * k / 32.0) * r)
		"square":
			for k in 4:
				pts.append(c + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * r * 1.2)
		"triangle":
			for k in 3:
				pts.append(c + Vector2.from_angle(-PI * 0.5 + k * TAU / 3.0) * r * 1.2)
		_:
			for k in 4:
				pts.append(c + Vector2(0, -r * 1.2).rotated(k * PI * 0.5) * (Vector2(0.75, 1.0) if k % 2 == 1 else Vector2.ONE))
	b.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	b.draw_polyline(pts, UI.INK, 3.0, true)
	if lit:
		for k in 8:
			var d := Vector2.from_angle(PI / 8.0 + k * PI * 0.25)
			if d.y > 0.7:
				continue  # keep the label clear
			b.draw_line(c + d * 50.0, c + d * 62.0, UI.PAPER, 4.0, true)
	var ink := UI.PAPER if lit and i != 3 else UI.INK
	b.draw_string(UI.FONT_STRONG, Vector2(0, b.size.y - 18), "%d  %s" % [i + 1, Loc.t("dr_pad_%d" % i)],
		HORIZONTAL_ALIGNMENT_CENTER, b.size.x, UI.fs(24), ink)


func _draw_drum() -> void:
	var c := _stage.size * 0.5
	var r := minf(_stage.size.x, _stage.size.y) * 0.34
	var s := _stage
	s.draw_circle(c + Vector2(6, 10), r + 8.0, Color(UI.INK, 0.25), true, -1.0, true)
	s.draw_circle(c, r + 8.0, UI.INK, true, -1.0, true)
	s.draw_circle(c, r, BRONZE_DARK, true, -1.0, true)
	for k in 6:  # light from the upper left, step by step like layers of a print
		var q := k / 6.0
		s.draw_circle(c - Vector2(r, r) * 0.05 * q, r * (0.98 - 0.13 * k), BRONZE.lerp(BRONZE_LIGHT, q * 0.45), true, -1.0, true)
	if _lit >= 0:
		s.draw_circle(c, r, Color(COLORS[_lit], 0.30))
	# concentric rings with simple tooth and dot bands (a drawing, not a copy of any real drum)
	for k: float in [0.97, 0.88, 0.76, 0.70, 0.54, 0.50]:
		s.draw_arc(c, r * k, 0.0, TAU, 96, BRONZE_DARK, 3.0, true)
	for k in 56:
		var a := TAU * k / 56.0
		s.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a - 0.035) * r * 0.88,
			c + Vector2.from_angle(a) * r * 0.96, c + Vector2.from_angle(a + 0.035) * r * 0.88]), BRONZE_DARK)
	for k in 36:
		s.draw_circle(c + Vector2.from_angle(TAU * k / 36.0) * r * 0.73, r * 0.016, BRONZE_LIGHT)
	for k in 12:  # flying-bird chevrons
		var a := TAU * k / 12.0
		var tip := c + Vector2.from_angle(a + 0.10) * r * 0.62
		s.draw_polyline(PackedVector2Array([c + Vector2.from_angle(a - 0.08) * r * 0.67, tip,
			c + Vector2.from_angle(a - 0.08) * r * 0.57]), BRONZE_LIGHT, 3.0, true)
	var star := PackedVector2Array()
	for k in 28:  # 14-point star
		star.append(c + Vector2.from_angle(-PI * 0.5 + TAU * k / 28.0) * r * (0.47 if k % 2 == 0 else 0.20))
	s.draw_colored_polygon(star, UI.PAPER if _lit >= 0 else BRONZE_LIGHT)
	star.append(star[0])
	s.draw_polyline(star, UI.INK, 2.5, true)
	s.draw_circle(c, r * 0.09, BRONZE_DARK)
	if _ripple < 1.0:
		s.draw_arc(c, r * (0.2 + 0.85 * _ripple), 0.0, TAU, 96, Color(UI.PAPER, 1.0 - _ripple), 8.0, true)


# ---------------------------------------------------------------- game

func start_game() -> void:
	_level = 1
	_pattern = Logic.make_pattern(_level, _rng)
	_misses = 0
	if _start_btn.visible:
		_start_btn.visible = false
		_restart_btn.visible = true
	replay()
	_replay_btn.grab_focus()  # Enter hears it again; it must not start over


func replay() -> void:
	if _pattern.is_empty():
		return
	_state = State.CALL
	_input_seq.clear()
	_step = 0
	_clock = LEAD_IN
	_replay_btn.disabled = true
	_say(Loc.t("dr_listen"))
	_show_beats(0)
	Shell.cheer(self, null, "")
	_update_labels()


func tap(i: int) -> void:
	if _paused or _state == State.CALL or _state == State.WAIT:
		return  # the drum is still talking
	_beat(i)
	Haptics.tap()
	if _state != State.ANSWER:
		return  # before Start the pads are free to try
	_input_seq.append(i)
	_show_beats(_input_seq.size())
	match Logic.judge(_pattern, _input_seq):
		Logic.MORE:
			_msg.text = Loc.t("dr_turn") % [_input_seq.size(), _pattern.size()]
		Logic.DONE:
			_cleared()
		Logic.WRONG:
			_misses += 1
			_wait(false, "dr_again")


func _cleared() -> void:
	var record := _level > int(Save.get_v(SAVE_KEY, 0))
	if record:
		Save.set_v(SAVE_KEY, _level)
		Save.save()
	Haptics.good()
	_wait(true, "dr_good" if _pattern.size() < Logic.MAX_LEN else "dr_good_more")
	_say(_msg.text, UI.GREEN)
	Shell.bump(_level_label)
	if record:  # a level never cleared before
		Shell.cheer(self, _stage, "good")
	_update_labels()


func _wait(next_level: bool, key: String) -> void:
	_state = State.WAIT
	_next_new = next_level
	_clock = PAUSE_AFTER
	_replay_btn.disabled = true
	_say(Loc.t(key))


func _say(text: String, ink := UI.INDIGO) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", ink)


## Beats heard or tapped so far, out of the pattern's length.
func _show_beats(done: int) -> void:
	for ch in _beats.get_children():
		_beats.remove_child(ch)
		ch.queue_free()
	if not _pattern.is_empty():
		_beats.add_child(UI.pips(done, _pattern.size(), 22))


func _beat(i: int) -> void:
	_lit = i
	_lit_left = FLASH
	_ripple = 1.0 if Access.reduce_motion() else 0.0
	var vol := 0.0 if bool(Save.get_v("mute", false)) else clampf(float(Save.get_v("sfx", 0.8)), 0.0, 1.0)
	if vol > 0.0 and _players[i].is_inside_tree():
		_players[i].volume_db = linear_to_db(vol)
		_players[i].play()
	_redraw()


func _process(delta: float) -> void:
	if _ripple < 1.0:
		_ripple = minf(1.0, _ripple + delta * 2.6)
		_stage.queue_redraw()
	if _lit >= 0:
		_lit_left -= delta
		if _lit_left <= 0.0:
			_lit = -1
			_redraw()
	if _paused or (_state != State.CALL and _state != State.WAIT):
		return
	_clock -= delta
	if _clock > 0.0:
		return
	if _state == State.WAIT:
		if _next_new:
			_level += 1
			_misses = 0
			_pattern = Logic.make_pattern(_level, _rng, _pattern)
		replay()
	elif _step < _pattern.size():
		var i: int = _pattern[_step]
		_step += 1
		_msg.text = Loc.t("dr_beat") % [_step, _pattern.size(), Loc.t("dr_pad_%d" % i)]
		_show_beats(_step)
		_beat(i)
		_clock = SLOW_BEAT if _misses >= 2 else BEAT
	else:
		_state = State.ANSWER
		_replay_btn.disabled = false
		_show_beats(0)
		_msg.text = Loc.t("dr_turn") % [0, _pattern.size()]


## Keys 1-4 (also numpad) and arrows. Handled before focus navigation; before Start the arrows
## still move focus as on every other page.
func _input(event: InputEvent) -> void:
	# an analog stick sends a stream of "pressed" events while held: one push must be one beat
	if event is InputEventJoypadMotion:
		var fresh := -1
		for i in ACTIONS.size():
			if event.is_action(ACTIONS[i]):
				var down := event.is_action_pressed(ACTIONS[i])
				if down and not _stick_held[i]:
					fresh = i
				_stick_held[i] = down
		if _state != State.IDLE and event.is_pressed():
			get_viewport().set_input_as_handled()
			if fresh >= 0:
				tap(fresh)
		return
	if not event.is_pressed():
		return
	# R / gamepad Y = hear it again (the arrows belong to the pads once a game is on)
	var again: bool = (event is InputEventKey and event.keycode == KEY_R and not event.echo) 		or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y)
	if again and not _replay_btn.disabled:
		get_viewport().set_input_as_handled()
		replay()
		return
	var pad := -1
	if event is InputEventKey:
		var code := (event as InputEventKey).keycode
		if code >= KEY_1 and code <= KEY_4:
			pad = code - KEY_1
		elif code >= KEY_KP_1 and code <= KEY_KP_4:
			pad = code - KEY_KP_1
	if pad < 0 and _state != State.IDLE:
		for i in ACTIONS.size():
			if event.is_action_pressed(ACTIONS[i], true):
				pad = i
	if pad < 0:
		return
	get_viewport().set_input_as_handled()
	if not event.is_echo():
		tap(pad)


func _redraw() -> void:
	_stage.queue_redraw()
	for b in _pads:
		b.queue_redraw()


func _update_labels() -> void:
	_level_label.text = Loc.t("dr_level") % _level
	var best := int(Save.get_v(SAVE_KEY, 0))
	_best_box.visible = best > 0
	_best_label.text = Loc.t("dr_best") % best


# ---------------------------------------------------------------- sound

## One drum hit per pad: a pitch-dropping body, an inharmonic partial and a short noise "stick".
static func make_sound(i: int) -> AudioStreamWAV:
	var f := FREQ[i]
	var dur := 0.45
	var n := int(SR * dur)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + i
	var phase := 0.0
	var stick := 0.8 if i == 1 else 0.25
	for k in n:
		var t := float(k) / SR
		phase += TAU * f * (1.0 + 0.6 * exp(-t * 30.0)) / SR
		var v := sin(phase) * exp(-t * 8.0) + 0.4 * sin(phase * 1.59) * exp(-t * 18.0) \
			+ 0.25 * sin(phase * 2.92) * exp(-t * 12.0) + stick * (rng.randf() - 0.5) * exp(-t * 90.0)
		v *= minf(1.0, k / 40.0) * minf(1.0, (n - k) / 400.0)
		bytes.encode_s16(k * 2, int(clampf(v * 0.6, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.data = bytes
	return w
