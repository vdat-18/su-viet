extends Control
## On-screen controls for phones and tablets: left virtual stick, right buttons (attack, dash, stake, special).
## Look (docs/ui/08-hud-tran.md, 2b): discs and rings come from the HudSkin atlas. This node draws only the stick;
## `faces`, `special` and the two label nodes are redrawn on their own, so a drag or the charging meter never repaints
## the other buttons.

var move_vec := Vector2.ZERO
var attack_down := false:
	set(v):
		if v != attack_down:
			attack_down = v
			_redraw(faces)
var dash_pressed := false
var stake_pressed := false
var special_pressed := false
var special_ready := false:          # run.gd: the meter is full
	set(v):
		if v != special_ready:
			special_ready = v
			_on_ready_changed()
var special_fill := 0.0:             # run.gd: meter / full (0-1); the special node repaints on 24 steps only
	set(v):
		v = clampf(v, 0.0, 1.0)
		var step := int(v * FILL_STEPS) != int(special_fill * FILL_STEPS)
		special_fill = v
		if step:
			_redraw(special)
var show_stake := true:
	set(v):
		show_stake = v
		_redraw_buttons()
var gate := Callable()               # run.gd: false while no battle input is wanted (modal, pause, intro)
var tut_step := -1:                  # run.gd: controls practice (0 move, 1 attack, 2 dash, -1 off); that control is ringed
	set(v):
		if v != tut_step:
			tut_step = v
			_update_ring()
var ring: Ring = null

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _atk_id := -1

var faces: Node2D          # attack, dash, stake
var labels: Node2D         # their words, on z 1 with the other HUD texts
var special: Node2D        # disc, rim and charge arc
var special_label: Node2D
var _star: Node2D          # drum face behind the special's word; only scaled and tinted
var _pulse: Node2D         # one ring that grows when the special becomes ready
var _stake_icon: Control
var _flash := {}           # button name -> Tween of its short press flash
var _star_tw: Tween
var _board: StyleBox       # lacquer name board of the special
var _board_on: StyleBox    # the same with a full gold rim: ready
var _look := []            # what the buttons were last drawn for (layout, language, contrast)

const HudSkin := preload("res://src/game/hud_skin.gd")
const FILL_STEPS := 24.0
const FLASH_SEC := 0.12
const PRESSED := 0.94      # face size while pressed
const STAKE_ICON := 40.0
const Haptics := preload("res://src/core/haptics.gd")
const SafeArea := preload("res://src/core/safe_area.gd")
const Keymap := preload("res://src/core/keymap.gd")
const MIN_PX := 96.0  # smallest button diameter on the real screen, whatever the window size
const MAX_R := 100.0
const STICK_R := 90.0      # the ring; its centre follows a thumb that goes past it
const STICK_DEAD := 10.0
const STICK_FULL := 54.0   # full speed from here on
const NEAR := 40.0         # a tap this far outside a button still counts for the nearest one
const Access := preload("res://src/core/access.gd")


## The practice highlight: drawn once, then only moved and scaled.
class Ring extends Node2D:
	var r := 0.0:
		set(v):
			if not is_equal_approx(v, r):
				r = v
				queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, UI.INK, 13.0, true)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, UI.GOLD_LIGHT, 7.0, true)


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_update_ring()
	# touch drives these actions; stop emulated mouse clicks from also firing them
	for a in ["attack", "stake"]:
		for e in InputMap.action_get_events(a):
			if e is InputEventMouseButton:
				InputMap.action_erase_event(a, e)


func _build() -> void:
	_board = HudSkin.box(HudSkin.LACQUER, HudSkin.LACQUER.lerp(HudSkin.HAIR, 0.6), 8, 1, 0)
	_board_on = HudSkin.box(HudSkin.LACQUER, UI.GOLD_LIGHT, 8, 2, 0)
	HudSkin.flush()
	faces = _layer(self, _draw_faces)
	_stake_icon = HudSkin.icon("stake", STAKE_ICON)
	add_child(_stake_icon)
	special = _layer(self, _draw_special)
	_pulse = _layer(special, func() -> void: _ring(_pulse, "ring4", Vector2.ZERO, _btn("special").z, UI.GOLD_LIGHT))
	_pulse.visible = false
	_star = _layer(special, _draw_star)
	labels = _layer(self, _draw_labels)
	labels.z_index = 1
	special_label = _layer(self, _draw_special_label)
	special_label.z_index = 1
	_tint_star()


func _layer(parent: Node, painter: Callable) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(painter)
	parent.add_child(n)
	return n


func _redraw(n: CanvasItem) -> void:
	if n != null:
		n.queue_redraw()


func _redraw_buttons() -> void:
	for n: CanvasItem in [faces, labels, special, special_label, _star, _pulse]:
		_redraw(n)


func _update_ring() -> void:
	set_process(tut_step >= 0)
	if tut_step >= 0 and ring == null:
		ring = Ring.new()
		add_child(ring)
	if ring != null:
		ring.visible = tut_step >= 0
		if tut_step >= 0:
			_process(0.0)


func _process(_delta: float) -> void:
	if tut_step < 0 or ring == null:
		return
	if tut_step == 0:
		ring.position = _stick_origin if _stick_id != -1 else _stick_home()
		ring.r = 102.0
	else:
		var b := _btn("attack" if tut_step == 1 else "dash")
		ring.position = Vector2(b.x, b.y)
		ring.r = b.z + 10.0
	var s := 1.0 if Access.reduce_motion() else 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.007)
	ring.scale = Vector2(s, s)


const CLEAR := 0.4   # how much of a button stays while somebody fights under it; the words keep their strength
var _over := [false, false]   # under attack, dash, stake / under the special


## run.gd: where the hero and the foes that matter stand on the screen (looked at a few times a second).
func fighters_at(points: Array[Vector2]) -> void:
	_over = [false, false]
	if _opaque():
		return
	for n: String in ["attack", "dash", "stake", "special"]:
		if n == "stake" and not show_stake:
			continue
		var b := _btn(n)
		for p in points:
			if p.distance_to(Vector2(b.x, b.y)) < b.z + 20.0:
				_over[1 if n == "special" else 0] = true


func fade(delta: float) -> void:
	for i in 2:
		var node: Node2D = [faces, special][i]
		var want := CLEAR if _over[i] else 1.0
		if node.modulate.a != want:
			node.modulate.a = move_toward(node.modulate.a, want, delta * 4.0)


func _size_v() -> Vector2:
	return get_viewport_rect().size


## Screen pixels per canvas unit (the 1280x720 canvas is stretched with "keep" aspect).
func _k() -> float:
	var w := Vector2(get_window().size)
	var c := _size_v()
	return maxf(0.1, minf(w.x / c.x, w.y / c.y))


func _inset() -> Vector4:
	return SafeArea.insets(_size_v())


## Radius in canvas units: the design size, grown so the button is at least MIN_PX across on screen.
func _r(base: float) -> float:
	return clampf(maxf(base, MIN_PX * 0.5 / _k()), base, maxf(base, MAX_R)) * Keymap.touch_scale()


## Vector3(centre x, centre y, radius). Right-hand cluster clears the notch / home bar.
func _btn(name: String) -> Vector3:
	var s := _size_v()
	var m := _inset()
	var ra := _r(90.0)
	var rd := _r(66.0)
	var rs := _r(66.0)
	var ax := s.x - m.z - ra - 40.0
	var ay := s.y - m.w - ra - 40.0
	var rsp := _r(48.0)
	var v := Vector3.ZERO
	match name:
		"attack": v = Vector3(ax, ay, ra)
		"dash": v = Vector3(ax - ra - rd - 24.0, s.y - m.w - rd - maxf(0.0, 24.0 - (rd - 66.0)), rd)
		"stake": v = Vector3(s.x - m.z - rs - 34.0, ay - ra - rs - 24.0, rs)
		"special": v = Vector3(ax - ra - rd - 24.0, s.y - m.w - rd - maxf(0.0, 24.0 - (rd - 66.0)) - rd - rsp - 24.0, rsp)  # above dash
	if v != Vector3.ZERO and Keymap.touch_left_handed():
		v.x = s.x - v.x
	return v


## Centre of the idle stick ring.
func _stick_home() -> Vector2:
	var s := _size_v()
	var m := _inset()
	if Keymap.touch_left_handed():
		return Vector2(s.x - m.z - 150.0, s.y - m.w - 150.0)
	return Vector2(m.x + 150.0, s.y - m.w - 150.0)


## The button under a tap, or the nearest one when the thumb landed a little beside it; "" = none.
func _button_at(p: Vector2) -> String:
	var best := ""
	var least := NEAR
	for n: String in ["attack", "dash", "stake", "special"]:
		if n == "stake" and not show_stake or n == "special" and not special.visible:
			continue
		var b := _btn(n)
		var off := p.distance_to(Vector2(b.x, b.y)) - b.z
		if off < least:
			least = off
			best = n
	return best


func _on_stick_side(p: Vector2) -> bool:
	return (p.x < _size_v().x * 0.5) != Keymap.touch_left_handed()


## The way and strength of the thumb: nothing inside the dead zone, full from STICK_FULL on.
func _steer(p: Vector2) -> void:
	_stick_pos = p
	var d := p - _stick_origin
	var l := d.length()
	if l > STICK_R:
		_stick_origin = p - d * (STICK_R / l)
	move_vec = d / maxf(l, 0.001) * clampf((l - STICK_DEAD) / (STICK_FULL - STICK_DEAD), 0.0, 1.0)


## Drop presses nobody has consumed yet, so they cannot fire in the next wave.
func clear_presses() -> void:
	dash_pressed = false
	stake_pressed = false
	special_pressed = false


## Fingers that are lifted while the app is away are never reported.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_stick_id = -1
		_atk_id = -1
		move_vec = Vector2.ZERO
		attack_down = false
		clear_presses()
		queue_redraw()


func _open() -> bool:
	return not gate.is_valid() or bool(gate.call())


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if not _open():
				return  # this tap belongs to a card, quiz or pause button (releases below still count)
			var hit := "" if _on_stick_side(p) else _button_at(p)
			if hit == "attack":
				Haptics.tap()
				attack_down = true
				_atk_id = event.index
			elif hit == "dash":
				Haptics.tap()
				dash_pressed = true
				_press("dash")
			elif hit == "stake":
				Haptics.tap()
				stake_pressed = true
				_press("stake")
			elif hit == "special":
				if special_ready:
					Haptics.tap()
					special_pressed = true
					_press("special")
			elif _stick_id == -1 and _on_stick_side(p):
				_stick_id = event.index
				_stick_origin = p
				_stick_pos = p
		else:
			if event.index == _stick_id:
				_stick_id = -1
				move_vec = Vector2.ZERO
			if event.index == _atk_id:
				_atk_id = -1
				attack_down = false
		queue_redraw()
	elif event is InputEventScreenDrag:
		# a thumb put down while a card was still open steers as soon as it moves
		if _stick_id == -1 and event.index != _atk_id and _on_stick_side(event.position) and _open():
			_stick_id = event.index
			_stick_origin = event.position - event.relative
		if event.index == _stick_id:
			_steer(event.position)
			queue_redraw()


# ---------------------------------------------------------------- press and ready moments

func _is_down(name: String) -> bool:
	return attack_down if name == "attack" else _flash.has(name)


## A tap is over at once, so its pressed face stays for a moment.
func _press(name: String) -> void:
	if _flash.has(name):
		(_flash[name] as Tween).kill()
	var tw := create_tween()
	_flash[name] = tw
	tw.tween_interval(FLASH_SEC)
	tw.tween_callback(_unpress.bind(name))
	_redraw(special if name == "special" else faces)


func _unpress(name: String) -> void:
	_flash.erase(name)
	_redraw(special if name == "special" else faces)


func _on_ready_changed() -> void:
	if special == null:
		return
	_redraw(special)
	_redraw(special_label)
	_tint_star()
	if _star_tw != null:
		_star_tw.kill()
	_star.scale = Vector2.ONE
	_pulse.visible = false
	if not special_ready or Access.reduce_motion():
		return
	var r := _btn("special").z
	_star.scale = Vector2.ONE * 1.6
	_pulse.scale = Vector2.ONE
	_pulse.modulate.a = 1.0
	_pulse.visible = true
	_star_tw = create_tween().set_parallel()
	_star_tw.tween_property(_star, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_star_tw.tween_property(_pulse, "scale", Vector2.ONE * ((r + 16.0) / r), UI.T_SLOW).set_ease(Tween.EASE_OUT)
	_star_tw.tween_property(_pulse, "modulate:a", 0.0, UI.T_SLOW)
	_star_tw.chain().tween_callback(_pulse.hide)


func _tint_star() -> void:
	_star.modulate = UI.GOLD if special_ready else Color(UI.GOLD, 0.4)


# ---------------------------------------------------------------- painting

func _opaque() -> bool:
	return Access.high_contrast() or Access.dyslexia()


## See-through at rest, because boats pass under the buttons, but dense enough to keep the ink colours.
func _face(col: Color, down: bool, rest: float = 0.74) -> Color:
	return Color(col, 1.0 if down or _opaque() else rest)


func _disc(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	if not HudSkin.draw_round(ci, "disc", p, r, col):
		ci.draw_circle(p, r, col)


## "ring4" / "ring2": a line of about 4 or 2 units whose outer edge is at `r`.
func _ring(ci: CanvasItem, key: String, p: Vector2, r: float, col: Color) -> void:
	if not HudSkin.draw_round(ci, key, p, r, col):
		var w := 4.0 if key == "ring4" else 2.0
		ci.draw_arc(p, r - w * 0.5, 0.0, TAU, 40, col, w)


func _draw() -> void:
	var look := [_btn("attack"), _btn("special"), _btn("stake"), Loc.lang, _opaque()]
	if look != _look:   # window, hand, size or language changed since the buttons were painted
		_look = look
		_redraw_buttons()
	if _stick_id != -1:
		_disc(self, _stick_origin, STICK_R, Color(UI.PAPER_LIGHT, 0.22))
		_ring(self, "ring4", _stick_origin, STICK_R, UI.INK)
		var knob := _stick_pos
		_disc(self, knob, 39.0, UI.INK)
		_disc(self, knob, 36.0, Color(UI.RED, 0.9))
		_ring(self, "ring4", knob, 30.0, UI.PAPER_LIGHT)
		return
	var c := _stick_home()
	_disc(self, c, STICK_R, Color(UI.PAPER_LIGHT, 0.14))
	_ring(self, "ring2", c, STICK_R, Color(UI.INK, 0.6))
	_ring(self, "ring2", c, STICK_R - 2.0, Color(UI.PAPER_LIGHT, 0.6))
	_disc(self, c, 36.0, Color(UI.PAPER_LIGHT, 0.26))
	_ring(self, "ring2", c, 36.0, Color(UI.INK, 0.6))
	if not _opaque():
		for d: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			HudSkin.draw_sprite(self, "loz", Rect2(c + d * 88.0 - Vector2(7, 7), Vector2(14, 14)), UI.GOLD)


const PIC := {"attack": "i_sword", "dash": "i_dash"}   # what the button does, over its word
const WORD_DOWN := 0.34   # the word, as a share of the radius under the middle


func _draw_faces() -> void:
	for n: String in ["attack", "dash", "stake"]:
		if n == "stake" and not show_stake:
			continue
		var b := _btn(n)
		var c := Vector2(b.x, b.y)
		var down := _is_down(n)
		var r := b.z * (PRESSED if down else 1.0)
		var col: Color = {"attack": UI.RED, "dash": UI.INDIGO, "stake": UI.GOLD}[n]
		var rule := UI.INK if n == "stake" else UI.PAPER_LIGHT
		if down:
			rule = UI.PAPER_LIGHT if n == "stake" else UI.GOLD   # gold on the gold disc would vanish
		_disc(faces, c, r, _face(col, down))
		if not _opaque():   # the drum's face pressed into the lacquer, quiet enough to read over
			var h := r * 0.86
			HudSkin.draw_sprite(faces, "drum", Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), Color(rule, 0.2))
		_ring(faces, "ring2", c, r, UI.INK)
		_ring(faces, "ring2", c, r - 2.0, UI.INK)
		_ring(faces, "ring2", c, r - 6.0, HudSkin.HAIR if not down and n != "stake" else rule)
		if PIC.has(n):
			var w := b.z * 0.72 * (PRESSED if down else 1.0)
			HudSkin.draw_sprite(faces, PIC[n], Rect2(c + Vector2(-w * 0.5, -w * 0.98), Vector2(w, w)))
	var s := _btn("stake")
	_stake_icon.visible = show_stake
	_stake_icon.position = Vector2(s.x - STAKE_ICON * 0.5, s.y - STAKE_ICON - 2.0)


func _draw_special() -> void:
	var b := _btn("special")
	special.position = Vector2(b.x, b.y)
	var down := _is_down("special")
	var r := b.z * (PRESSED if down else 1.0)
	_disc(special, Vector2.ZERO, r, _face(HudSkin.LACQUER, down, 0.72))
	_ring(special, "ring2", Vector2.ZERO, r, UI.INK)
	_ring(special, "ring2", Vector2.ZERO, r - 2.0, HudSkin.HAIR)
	if special_ready:
		_ring(special, "ring4", Vector2.ZERO, r - 4.0, UI.GOLD_LIGHT if down else UI.GOLD)
		return
	var k := floorf(special_fill * FILL_STEPS) / FILL_STEPS
	if k > 0.0:   # from 12 o'clock, clockwise
		special.draw_arc(Vector2.ZERO, r - 6.0, -PI * 0.5, -PI * 0.5 + TAU * k, maxi(3, int(48.0 * k)), UI.GOLD, 6.0, true)


func _draw_star() -> void:
	var h := _btn("special").z * 0.7
	HudSkin.draw_sprite(_star, "drum", Rect2(-h, -h, h * 2.0, h * 2.0))


func _draw_labels() -> void:
	_word(labels, "attack", 28, UI.PAPER_LIGHT, 6, _btn("attack").z * WORD_DOWN)
	_word(labels, "dash", 26, UI.PAPER_LIGHT, 6, _btn("dash").z * WORD_DOWN)
	if show_stake:
		_word(labels, "stake", 24, UI.INK, 0, 14.0)


func _draw_special_label() -> void:
	_word(special_label, "special", 22, UI.GOLD_LIGHT if special_ready else UI.PAPER, 0, 0.0, true)


## The button's word, centred `dy` below its middle; made smaller when it would touch the inner rule.
## `board`: on a small lacquer name board, for a word that lies across an ornament.
func _word(ci: CanvasItem, name: String, size: int, col: Color, outline: int, dy: float = 0.0, board: bool = false) -> void:
	var b := _btn(name)
	var f: Font = UI.FONT_STRONG
	var text := Loc.t("tc_" + name)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var room := (b.z - (22.0 if board else 10.0)) * 2.0
	if w > room:
		size = int(size * room / w)
		w = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(b.x - w * 0.5, b.y + dy + size * 0.36)
	if board:
		var plate := Rect2(b.x - w * 0.5 - 12.0, b.y + dy - size * 0.78, w + 24.0, size * 1.56)
		ci.draw_style_box(_board_on if special_ready else _board, plate)
	if outline > 0:
		ci.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, UI.INK)
	ci.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
