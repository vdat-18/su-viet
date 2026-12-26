extends Control
## "Vo duong / How to fight": each weapon's attack, finisher, dash strike, dodge, special, enemy warnings, boon
## families and the boss stake tactic, each with a short played scene. Numbers come from the game's own rules
## (combat_logic.gd, run.gd WEAPONS, boss_moves.gd, boons.json) so they cannot drift. Strings: data/ui/vo_duong.json.
## Args: back (default "explore"), weapon ("cung"/"giao"/"cheo"), topic (one of TOPICS).

const CL := preload("res://src/core/combat_logic.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Pal := preload("res://src/core/palette.gd")
const Platform := preload("res://src/core/platform.gd")
const Kit := preload("res://src/ui/collect_kit.gd")
const Faces := preload("res://src/ui/card_face.gd")
const RUN_PATH := "res://src/game/run.gd"
const MOVES_PATH := "res://src/core/boss_moves.gd"
const BOONS_PATH := "res://src/data/boons.json"
const DASH_T := 0.2   # dash length, mirrors run.gd "dash_t = 0.2" (checked by tests/vo_duong_tests.gd)
const WEAPON_IDS := ["cung", "giao", "cheo"]
const TOPICS := ["attack", "finisher", "strike", "dodge", "special", "telegraph", "boons", "stake"]
const FAMILIES := ["lua", "song", "trong", "bong"]
const WIDE := 1500.0  # phone canvas: height is scarce, so the demo stands beside its text
const DEMO_LOW := Vector2(0, 204)
const DEMO_TALL := Vector2(460, 0)
const WELLS := {"key": "keys", "history": "book", "note": "lantern"}  # line role -> icon of the well it goes into


## The scroll area takes focus; up / down scroll it and only leave it at the top / bottom.
class TextScroll extends ScrollContainer:
	func _gui_input(e: InputEvent) -> void:
		var down := e.is_action_pressed("ui_down", true)
		if not down and not e.is_action_pressed("ui_up", true):
			return
		var before := scroll_vertical
		scroll_vertical += 60 if down else -60
		if scroll_vertical != before:
			accept_event()

	func _draw() -> void:
		if has_focus():  # the kit's gold ring; it reaches 2 outside its box and this control clips
			draw_style_box(UI._ring(false), Rect2(Vector2.ZERO, size).grow(-2.0))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()


## Printed scene of one move, played with the battle's own figures. Runs LOOPS times, then rests on the frame that
## explains the move best and emits `rested`. Reduced motion: that frame at once, nothing runs.
## _draw allocates nothing: shapes, words, colours and textures are made in setup() and _layout().
class Demo extends Control:
	signal rested

	const INK := UI.INK
	const GOLD := UI.GOLD
	const PERIOD := 2.4
	const LOOPS := 2
	const FLY := 0.62  # part of one attack that is flight or swing; the rest is the hit
	const EMBLEMS: Array[String] = ["flame", "wave", "drum", "shadow"]  # same order as FAMILIES
	const HERO_PX := 192

	static var _sky: StyleBoxFlat
	static var _edge: StyleBoxFlat
	static var _ground: StyleBoxFlat
	static var _tip := PackedVector2Array([Vector2(4, 0), Vector2(-15, -8), Vector2(-10, 0), Vector2(-15, 8)])
	static var _hull := PackedVector2Array([Vector2(-84, -26), Vector2(-60, -11), Vector2(60, -11), Vector2(84, -28), Vector2(62, 18), Vector2(-54, 18), Vector2(-84, -26)])
	static var _sail := PackedVector2Array([Vector2(-32, -70), Vector2(40, -64), Vector2(35, -20), Vector2(-28, -20), Vector2(-32, -70)])

	var weapon := "cung"
	var topic := "attack"
	var t := 0.0
	var reserve := 0.0  # width kept free at the right for the replay button on a low card
	var _left := 0.0  # seconds still to play
	var _every := 1
	var _reach := 1.0
	var _mult := ""
	var _ally := UI.INDIGO
	var _enemy := UI.RED
	var _plain := false
	var _font: Font
	var _loud: Font
	var _names := PackedStringArray()
	var _name_at := PackedVector2Array()
	var _name_px := 22
	var _inks := PackedColorArray()
	var _tex_hero: Texture2D
	var _tex_foe: Texture2D
	var _tex_archer: Texture2D
	var _tex_heavy: Texture2D
	var _tex_stake: Texture2D
	var _tex_weapon: Texture2D
	# the stage, set by _layout()
	var _w := 0.0
	var _fig := 100.0
	var _floor := 0.0
	var _hero := Vector2.ZERO  # feet
	var _foe := Vector2.ZERO
	var _sun := Vector3.ZERO  # x, y, radius
	var _far := PackedVector2Array()
	var _hills := PackedVector2Array()
	var _grass := PackedVector2Array()
	var _clouds := PackedVector2Array()  # left end of each cloud
	var _bank := PackedVector2Array()
	var _wave := PackedVector2Array()

	func setup(w: String, tp: String, mult := "") -> void:
		weapon = w
		topic = tp
		_mult = mult
		_every = int(CL.FINISH[w]["every"])
		_reach = float(CL.FINISH[w].get("radius", 1.0))
		_ally = Pal.pick("ally", UI.INDIGO)
		_enemy = Pal.pick("enemy", UI.RED)
		_plain = UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()
		_font = UI.FONT_STRONG
		_loud = UI.title_font()
		_tex_weapon = Kit.weapon_tex(w, 28)
		if _tex_hero == null:
			_tex_hero = Fx.tex_thumb("spr_hero_land", HERO_PX)
			_tex_foe = Fx.tex_thumb("spr_land_light", HERO_PX)
			_tex_archer = Fx.tex_thumb("spr_land_archer", HERO_PX)
			_tex_heavy = Fx.tex_thumb("spr_land_heavy", HERO_PX)
			_tex_stake = Fx.tex_thumb("spr_stake_ghost", 64)
		if _sky == null:
			_sky = UI.box(UI.PAPER_LIGHT, INK, UI.R_M, 0, 0)
			_edge = UI.box(Color.TRANSPARENT, INK, UI.R_M, 3, 0)
			_edge.draw_center = false
			_ground = UI.box(UI.PAPER_DARK, INK, 0, 0, 0)
			_ground.border_width_top = 2
			_ground.corner_radius_bottom_left = UI.R_M - 2
			_ground.corner_radius_bottom_right = UI.R_M - 2
		_names.clear()
		_inks.clear()
		for fam: String in FAMILIES:
			_names.append(Loc.t("boon_tag_" + fam))
			_inks.append(Faces.tag_ink(fam))
		_layout()
		play()

	func play() -> void:
		if UI.ACCESS.reduce_motion():
			_left = 0.0
			t = key_frame() * PERIOD
			set_process(false)
		else:
			_left = PERIOD * LOOPS
			t = 0.0
			set_process(true)
		queue_redraw()

	## Where in the loop (0..1) the picture rests.
	func key_frame() -> float:
		match topic:
			"attack": return (1.0 + 0.74) / 3.0
			"finisher": return (_every - 1 + 0.74) / _every
			"strike": return 0.62
			"dodge": return 0.56
			"special": return 0.68
			"telegraph": return 0.66
			"stake": return 0.9
		return 0.0

	func _process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			t = key_frame() * PERIOD
			set_process(false)
			rested.emit()
		else:
			t = fmod(t + delta, PERIOD)
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_layout()

	func _layout() -> void:
		var low := size.y < 300.0
		_w = maxf(size.x - (reserve if low else 0.0), 1.0)
		_fig = clampf(minf(size.y * 0.56, _w * (0.24 if low else 0.27)), 40.0, 150.0)
		_floor = minf(size.y * 0.8, size.y * 0.5 + _fig * 0.5) if low else size.y * 0.68
		var feet := _floor + minf((size.y - _floor) * 0.5, 26.0 if low else 44.0)
		_hero = Vector2(maxf(_w * 0.16, _fig * 0.6 + 58.0), feet)
		_foe = Vector2(minf(size.x * 0.76, _w - _fig * 0.6), feet)
		_sun = Vector3(_w * 0.5, _floor - _fig * 0.42, _fig * 0.4) if low else Vector3(_w * 0.5, _floor - _fig * 1.55, _fig * 0.5)
		_far = PackedVector2Array()
		_hills = PackedVector2Array()
		for i in 25:
			var x := i / 24.0
			_far.append(Vector2(3.0 + x * (size.x - 6.0), _floor - _fig * ((0.5 if low else 0.8) + 0.2 * sin(x * 7.0 + 2.4) + 0.08 * sin(x * 17.0))))
			_hills.append(Vector2(3.0 + x * (size.x - 6.0), _floor - _fig * (0.24 + 0.14 * sin(x * 9.0 + 0.6) + 0.07 * sin(x * 21.0))))
		_far.append(Vector2(size.x - 3.0, _floor + 1.0))
		_far.append(Vector2(3.0, _floor + 1.0))
		_grass = PackedVector2Array()
		var deep := size.y - _floor
		for i in 14:
			var at := Vector2(size.x * (0.03 + 0.94 * fposmod(i * 0.618, 1.0)), _floor + deep * (0.24 + 0.62 * fposmod(i * 0.382 + 0.1, 1.0)))
			for tilt: float in [-5.0, 0.0, 5.0]:
				_grass.append(at + Vector2(tilt * 0.4, 0))
				_grass.append(at + Vector2(tilt, -8.0))
		_clouds = PackedVector2Array([Vector2(size.x * 0.30, size.y * 0.13), Vector2(size.x * 0.83, size.y * 0.20)]) if low else \
			PackedVector2Array([Vector2(size.x * 0.07, size.y * 0.24), Vector2(size.x * 0.68, size.y * 0.15)])
		_hills.append(Vector2(size.x - 3.0, _floor + 1.0))
		_hills.append(Vector2(3.0, _floor + 1.0))
		var u := _fig / 106.0
		var edge := _hero.x + _fig * 0.1
		var top := _floor - 58.0 * u
		_bank = PackedVector2Array([Vector2(3, top), Vector2(edge, top), Vector2(edge + 14.0 * u, top + 12.0 * u),
			Vector2(edge + 44.0 * u, _floor + 28.0 * u), Vector2(3, _floor + 28.0 * u)])
		_wave = PackedVector2Array()
		var x := -48.0
		while x < size.x + 60.0:
			_wave.append(Vector2(x, sin(x * TAU / 48.0) * 3.0))
			x += 6.0
		# family names shrink together until the longest fits its quarter
		_name_at.resize(_names.size())
		if _font != null and not _names.is_empty():
			var cell := _w / _across()
			_name_px = UI.fs(22)
			var widest := 1.0
			for n in _names:
				widest = maxf(widest, _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px).x)
			_name_px = clampi(int(_name_px * minf(1.0, (cell - 8.0) / widest)), 12, 40)
			for i in _names.size():
				_name_at[i].x = cell * (i % _across() + 0.5) - _font.get_string_size(_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px).x * 0.5

	# ---- pieces

	## A fighter standing on `feet`, with the ring that says whose side it is on.
	func _figure(tex: Texture2D, feet: Vector2, h: float, side: Color, mirror := false, tint := Color.WHITE) -> void:
		var r := h * 0.44
		if tint.a >= 1.0:
			draw_set_transform(feet - Vector2(0, h * 0.05), 0.0, Vector2(1.0, 0.34))
			draw_circle(Vector2.ZERO, r, Color(side, 0.28))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, side, 5.0, true)
		if tex == null:
			draw_set_transform(feet)
			draw_circle(Vector2(0, -h * 0.4), h * 0.3, Color(side, tint.a))
		else:
			draw_set_transform(feet, 0.0, Vector2(-1.0 if mirror else 1.0, 1.0))
			var w := h * tex.get_width() / tex.get_height()
			draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, tint)
		draw_set_transform(Vector2.ZERO)

	## The hero with a coin showing the weapon in use (the figure itself always carries a sword).
	func _me(feet: Vector2) -> void:
		_figure(_tex_hero, feet, _fig, _ally, true)
		var c := feet - Vector2(_fig * 0.6 + 18.0, _fig * 0.62)
		draw_circle(c, 22.0, UI.PAPER_LIGHT)
		draw_arc(c, 22.0, 0.0, TAU, 32, INK, 2.0, true)
		if _tex_weapon != null:
			draw_texture(_tex_weapon, c - Vector2(14, 14))

	func _body(feet: Vector2) -> Vector2:
		return feet - Vector2(0, _fig * 0.42)

	## Arrow (or thrown spear) with its point at `p`.
	func _shot(p: Vector2, angle: float, long: float, col: Color, big := false) -> void:
		var k := 1.5 if big else 1.0
		draw_set_transform(p, angle, Vector2(k, k))
		draw_line(Vector2(-long, 0), Vector2(-9, 0), INK, 5.0)
		draw_line(Vector2(-long + 1.0, 0), Vector2(-9, 0), col, 2.0)
		draw_colored_polygon(_tip, INK)
		if long < 60.0:  # feathers
			for i in 2:
				draw_line(Vector2(-long + 4.0 + i * 7.0, 0), Vector2(-long - 4.0 + i * 7.0, -7), INK, 2.0)
				draw_line(Vector2(-long + 4.0 + i * 7.0, 0), Vector2(-long - 4.0 + i * 7.0, 7), INK, 2.0)
		draw_set_transform(Vector2.ZERO)

	func _my_shot(p: Vector2, big := false) -> void:
		_shot(p, 0.0, 44.0 if weapon != "giao" else 78.0, GOLD if big else UI.PAPER_LIGHT, big)

	## Sweep of the oar round `c`: `k` 0..1 of the way through an arc of +-`half`.
	func _swing(c: Vector2, r: float, half: float, k: float, col: Color) -> void:
		var end := -half + 2.0 * half * clampf(k, 0.05, 1.0)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, r, -half, end, 40, INK, 17.0, true)
		draw_arc(Vector2.ZERO, r, -half, end, 40, col, 11.0, true)
		draw_arc(Vector2.ZERO, r - 14.0, -half, end, 40, Color(col, 0.45), 8.0, true)
		draw_set_transform(Vector2.ZERO)

	## Woodblock rays of a hit; `k` 0..1 opens them. Drawn before the figure, so they stand round it and hide no face.
	func _burst(p: Vector2, r: float, k: float, col := GOLD) -> void:
		var near := r * (0.5 + 0.2 * k)
		var far := r * (0.9 + 0.3 * k)
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12.0 + 0.13)
			draw_line(p + d * (near - 2.0), p + d * (far + 2.0), INK, 9.0)
			draw_line(p + d * near, p + d * far, col, 5.0)

	## The damage factor over the head of whoever stands on `feet`.
	func _shout(feet: Vector2) -> void:
		if _mult == "":
			return
		var p := Vector2(feet.x - 26.0, maxf(feet.y - _fig - 18.0, 36.0))
		draw_string_outline(_loud, p, _mult, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, UI.PAPER_LIGHT)
		draw_string(_loud, p, _mult, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UI.RED)

	func _draw() -> void:
		if _sky == null or size.y < 2.0:
			return
		draw_style_box(_sky, Rect2(Vector2.ZERO, size))
		if not _plain:
			if topic != "boons" and topic != "stake":
				draw_circle(Vector2(_sun.x, _sun.y), _sun.z, UI.GOLD_LIGHT)
			for c in _clouds:
				_cloud(c)
			draw_colored_polygon(_far, UI.WASH_INDIGO)
			draw_colored_polygon(_hills, UI.WASH_JADE)
		draw_style_box(_ground, Rect2(3.0, _floor, size.x - 6.0, size.y - 3.0 - _floor))
		if not _plain and topic != "boons" and topic != "stake":
			draw_multiline(_grass, UI.PAPER_SHADE, 3.0)
		var k := t / PERIOD
		match topic:
			"attack": _draw_attack(fmod(k * 3.0, 1.0), false)
			"finisher": _draw_finisher(k)
			"strike": _draw_strike(k)
			"dodge": _draw_dodge(k)
			"special": _draw_special(k)
			"telegraph": _draw_telegraph(k)
			"boons": _draw_boons(k)
			"stake": _draw_stake(k)
		draw_style_box(_edge, Rect2(Vector2.ZERO, size))

	## Two flat bars with round ends, as clouds are cut on the folk prints.
	func _cloud(at: Vector2) -> void:
		var w := _fig * 0.8
		for row in 2:
			var p := at + Vector2(w * 0.28 * row, 11.0 * row)
			draw_rect(Rect2(p, Vector2(w * 0.7, 12.0)), UI.WASH_INDIGO)
			draw_circle(p + Vector2(0, 6), 6.0, UI.WASH_INDIGO)
			draw_circle(p + Vector2(w * 0.7, 6), 6.0, UI.WASH_INDIGO)
		draw_circle(at + Vector2(w * 0.42, 2), 13.0, UI.WASH_INDIGO)

	func _draw_attack(a: float, last: bool) -> void:
		var hit := clampf((a - FLY) / (1.0 - FLY), 0.0, 1.0)
		var go := clampf(a / FLY, 0.0, 1.0)
		var foe := _foe
		if weapon == "cheo":
			foe.x = _hero.x + _fig * 1.25
		foe.x += _fig * (0.3 if last else 0.06) * hit
		if hit > 0.0:
			_burst(_body(foe), _fig * (0.8 if last else 0.62), hit, GOLD if last else UI.GOLD_LIGHT)
		_figure(_tex_foe, foe, _fig, _enemy)
		if weapon == "cheo":
			var r := _fig * 0.8 * (_reach if last else 1.0)
			_swing(_body(_hero), r, PI if last else deg_to_rad(80.0), go, GOLD if last else UI.PAPER_LIGHT)
		_me(_hero)
		if weapon != "cheo" and hit <= 0.0:
			_my_shot(Vector2(lerpf(_hero.x + _fig * 0.7, foe.x - _fig * 0.2, go), _body(_hero).y), last)
		if last and hit > 0.0:
			_shout(foe)

	func _draw_finisher(k: float) -> void:
		var i := mini(int(k * _every), _every - 1)
		var a := fmod(k * _every, 1.0)
		var last := i == _every - 1
		_draw_attack(a, last)
		for n in _every:
			var p := Vector2(28.0 + n * 30.0, 26.0)
			var on := n <= i
			draw_circle(p, 13.0 if n == _every - 1 else 10.0, (GOLD if n == _every - 1 else _ally) if on else UI.PAPER_SHADE)
			draw_arc(p, 13.0 if n == _every - 1 else 10.0, 0.0, TAU, 24, INK, 2.0, true)

	func _draw_strike(k: float) -> void:
		var stop := _hero.lerp(_foe, 0.42)
		if weapon == "cheo":
			stop.x = _foe.x - _fig * 1.2
		var p := _hero.lerp(stop, clampf(k / 0.3, 0.0, 1.0))
		var a := clampf((k - 0.32) / 0.45, 0.0, 1.0)
		var hit := clampf((a - FLY) / (1.0 - FLY), 0.0, 1.0)
		if k < 0.8:
			for n in 3:
				var g := p - Vector2(_fig * 0.36 * (3 - n), 0)
				if g.x > _hero.x - _fig * 0.4:
					_figure(_tex_hero, g, _fig, _ally, true, Color(1, 1, 1, 0.14 + 0.1 * n))
		if hit > 0.0 and k < 0.95:
			_burst(_body(_foe), _fig * 0.78, hit)
			_shout(_foe)
		_figure(_tex_foe, _foe + Vector2(_fig * 0.12 * hit, 0), _fig, _enemy)
		if k > 0.32 and k < 0.9 and weapon == "cheo":
			_swing(_body(p), _fig * 0.85, deg_to_rad(80.0), a / FLY, GOLD)
		_me(p)
		if k > 0.32 and hit <= 0.0 and weapon != "cheo":
			_my_shot(Vector2(lerpf(p.x + _fig * 0.7, _foe.x - _fig * 0.2, a / FLY), _body(p).y), true)

	func _draw_dodge(k: float) -> void:
		var step := clampf((k - 0.36) / 0.1, 0.0, 1.0)
		var p := _hero + Vector2(_fig * 0.55, -_fig * 0.3) * step
		if k > 0.88:
			_burst(_body(_foe), _fig * 0.78, (k - 0.88) / 0.12)
			_shout(_foe)
		_figure(_tex_foe, _foe, _fig, _enemy, true)
		if step > 0.0 and k < 0.72:
			_figure(_tex_hero, _hero, _fig, _ally, true, Color(1, 1, 1, 0.25))
		_me(p)
		if k < 0.64:
			_shot(Vector2(lerpf(_foe.x - _fig * 0.5, -10.0, k / 0.64), _hero.y - _fig * 0.16), PI, 44.0, _enemy)
		if k > 0.42 and k < 0.72:
			draw_arc(_body(p), _fig * 0.62, 0.0, TAU, 48, INK, 9.0, true)
			draw_arc(_body(p), _fig * 0.62, 0.0, TAU, 48, GOLD, 5.0, true)
		if k >= 0.7:
			var a := (k - 0.7) / 0.18
			if a < 1.0:
				_my_shot(Vector2(lerpf(p.x + _fig * 0.7, _foe.x - _fig * 0.2, a), _body(_foe).y), true)

	func _draw_special(k: float) -> void:
		var a := clampf((k - 0.45) / 0.4, 0.0, 1.0)
		var fill := clampf(k / 0.42, 0.0, 1.0) if k < 0.45 else 1.0 - a
		var foe := _foe
		if weapon == "cheo":
			foe.x = minf(_foe.x, _hero.x + _fig * 1.9)
		if weapon == "giao" and k >= 0.45:
			var p := _hero.lerp(Vector2(_foe.x + _fig * 0.3, _hero.y), a)
			draw_line(_body(_hero), _body(p), INK, _fig * 0.34 + 6.0)
			draw_line(_body(_hero), _body(p), UI.GOLD_LIGHT, _fig * 0.34)
			draw_line(_body(_hero), _body(p), GOLD, _fig * 0.14)
			if p.x > foe.x - _fig * 1.5:
				_burst(_body(foe), _fig * 0.8, a)
			_figure(_tex_foe, foe, _fig, _enemy)
			_me(p)
		else:
			if weapon == "cheo" and k >= 0.45:
				draw_set_transform(_hero - Vector2(0, _fig * 0.06), 0.0, Vector2(1.0, 0.36))
				for n in 3:
					var r := _fig * (0.6 + 2.4 * a) - n * _fig * 0.34
					if r > _fig * 0.4:
						draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, INK, 17.0 - n * 3.0, true)
						draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, GOLD if n == 0 else UI.JADE, 11.0 - n * 3.0, true)
				draw_set_transform(Vector2.ZERO)
				foe.x += _fig * 0.4 * clampf(a * 2.0 - 0.8, 0.0, 1.0)
			_figure(_tex_foe, foe, _fig, _enemy)
			_me(_hero)
			if weapon == "cung" and k >= 0.45:
				var arc := deg_to_rad(CL.ARROW_ARC_DEG)
				var slant := clampf(size.y * 0.75 / size.x, 0.18, 0.42)  # the field is seen from the side; keeps the fan on the card
				for i in CL.ARROWS:
					var d := Vector2.from_angle(-arc * 0.5 + arc * i / float(CL.ARROWS - 1))
					d.y *= slant
					_shot(_body(_hero) + d * (_fig * 0.95 + a * size.x * 0.6), d.angle(), 30.0, GOLD)
		# the special meter: fills, then is spent
		draw_rect(Rect2(16, 14, 204, 20), INK)
		draw_rect(Rect2(19, 17, 198, 14), UI.PAPER_SHADE)
		draw_rect(Rect2(19, 17, 198.0 * fill, 14), GOLD)

	func _draw_telegraph(k: float) -> void:
		var full := _fig
		if size.y >= 300.0:  # three fighters on a narrow card
			_fig *= 0.8
		var a := clampf(k / 0.7, 0.0, 1.0)
		var after := clampf((k - 0.7) / 0.2, 0.0, 1.0)
		var me := Vector2(_fig * 0.55 + 12.0, _hero.y)
		var heavy := _foe - Vector2(_fig * 0.28, 0)
		var archer := Vector2(lerpf(me.x, heavy.x, 0.5), _hero.y)
		draw_set_transform(heavy - Vector2(0, _fig * 0.06), 0.0, Vector2(1.0, 0.36))
		var r := _fig * 0.8
		if k < 0.9:
			draw_circle(Vector2.ZERO, r * a, Color(UI.RED, 0.45))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, UI.RED, 6.0, true)
		draw_set_transform(Vector2.ZERO)
		_figure(_tex_hero, me, _fig, _ally, true)
		if after > 0.4 and k < 0.98:
			_burst(_body(heavy), _fig * 0.8, after, UI.RED)
		_figure(_tex_heavy, heavy - Vector2(0, _fig * 0.14 * sin(minf(after, 1.0) * PI)), _fig * 1.05, _enemy)
		var from := _body(archer) - Vector2(_fig * 0.4, 0)
		var to := _body(me) + Vector2(_fig * 0.2, 0)
		if k < 0.7:
			var locked := (1.0 - a) * CL.ARCHER_WIND <= CL.AIM_LOCK
			if locked:
				draw_line(from, to, INK, 9.0)
			draw_line(from, to, UI.RED, 6.0 if locked else 2.0)
		elif after < 1.0:
			_shot(from.lerp(to, after), PI, 36.0, _enemy)
		_figure(_tex_archer, archer, _fig, _enemy, true)
		_fig = full

	## Boon families in a row: all four, or two on a tall card.
	func _across() -> int:
		return 4 if size.y < 300.0 else 2

	func _draw_boons(k: float) -> void:
		var cur := int(k * 4.0) % 4 if is_processing() else -1
		var across := _across()
		var cell := _w / across
		var y := size.y * 0.5 - _name_px * 0.7 if across == 4 else size.y * 0.19
		var r := minf(cell * 0.36, size.y * (0.24 if across == 4 else 0.105))
		for i in _names.size():
			var c := Vector2(cell * (i % across + 0.5), y + (i / across) * size.y * 0.36)
			var rr := r * (1.12 if i == cur else 1.0)
			draw_circle(c, rr + 5.0, INK)
			draw_circle(c, rr + 3.0, GOLD if cur < 0 or i == cur else UI.PAPER_SHADE)
			draw_circle(c, rr - 2.0, INK)
			draw_circle(c, rr - 4.0, _inks[i])
			var e := rr * 1.1
			Faces.draw_emblem(self, EMBLEMS[i], Rect2(c - Vector2(e, e) * 0.5, Vector2(e, e)), Faces.motif_ink(_inks[i]), INK)
			var at := Vector2(_name_at[i].x, c.y + r * 1.12 + 10.0 + _name_px)
			draw_string_outline(_font, at, _names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px, 8, UI.PAPER_LIGHT)
			draw_string(_font, at, _names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px, INK)

	## Side view: the tide falls, the stakes come out and hold the hull.
	func _draw_stake(k: float) -> void:
		var u := _fig / 106.0
		var tide := 1.0 - smoothstep(0.25, 0.7, k)
		var water := _floor - lerpf(8.0, 58.0, tide) * u
		var hold := _floor - 48.0 * u  # the hull rests on the tips here
		var bed := _floor + 28.0 * u
		var x := _w * 0.58
		draw_rect(Rect2(3, bed, size.x - 6.0, maxf(0.0, size.y - 14.0 - bed)), UI.PAPER_SHADE)
		for i in 3:
			var at := Vector2(x + (i - 1) * 30.0 * u, bed + 4.0)
			var h := (62.0 if i == 1 else 56.0) * u
			if _tex_stake != null:
				draw_texture_rect(_tex_stake, Rect2(at.x - 8.0 * u, at.y - h, 16.0 * u, h), false)
			else:
				draw_line(at, at - Vector2(0, h), INK, 8.0 * u)
		var stuck := water > hold and k > 0.55
		var ship := Vector2(lerpf(_w - 70.0 * u, x, smoothstep(0.0, 0.58, k)), minf(water, hold))
		if stuck:
			_burst(Vector2(x, hold - 4.0 * u), 72.0 * u, clampf((k - 0.6) / 0.2, 0.0, 1.0))
		draw_set_transform(ship, deg_to_rad(-5.0) * smoothstep(0.55, 0.66, k), Vector2(u, u))
		draw_line(Vector2(4, -88), Vector2(4, -8), INK, 6.0)
		draw_colored_polygon(_sail, UI.PAPER)
		for i in 3:
			draw_line(Vector2(-31.0 + i, -58.0 + i * 13.0), Vector2(39.0 - i, -54.0 + i * 12.0), INK, 2.0)
		draw_polyline(_sail, INK, 3.0)
		draw_colored_polygon(_hull, _enemy)
		draw_polyline(_hull, INK, 3.0)
		draw_line(Vector2(-58, -1), Vector2(66, -1), GOLD, 4.0)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(3, water, size.x - 6.0, bed - water), Color(UI.INDIGO, 0.34))
		draw_set_transform(Vector2(fmod(t * 20.0, 48.0), water))
		draw_polyline(_wave, UI.INDIGO, 3.0)
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(_bank, UI.PAPER_DARK)
		draw_polyline(_bank, INK, 2.0)
		_figure(_tex_hero, Vector2(_hero.x - _fig * 0.35, _floor - 54.0 * u), _fig * 0.6, _ally, true)


var args: Dictionary = {}
var weapon := "cung"
var topic := "attack"
var _weapon_btns: Dictionary = {}
var _topic_btns: Dictionary = {}
var _demo: Demo
var _replay: Button  # null under reduced motion
var _pair: BoxContainer  # demo + text: stacked, or side by side on a phone
var _scroll: TextScroll
var _lines: VBoxContainer
var _weapons: Dictionary = {}


func _ready() -> void:
	_weapons = (load(RUN_PATH) as GDScript).get_script_constant_map()["WEAPONS"]
	weapon = str(args.get("weapon", Save.get_v("weapon", "cung")))
	if not WEAPON_IDS.has(weapon):
		weapon = "cung"
	topic = str(args.get("topic", "attack"))
	if not TOPICS.has(topic):
		topic = "attack"
	var content := UI.page(self, Loc.t("vd_title"), str(args.get("back", "explore")))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	content.add_child(top)
	var group := ButtonGroup.new()
	for id in WEAPON_IDS:
		var b := UI.button(Loc.t("w_" + id), set_weapon.bind(id), Vector2(180, 60))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == weapon
		Kit.weapon_icon(b, id)
		b.add_theme_constant_override("h_separation", UI.S2)
		top.add_child(b)
		_weapon_btns[id] = b
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	content.add_child(body)
	var side := ScrollContainer.new()
	side.custom_minimum_size = Vector2(336, 0)
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.follow_focus = true
	body.add_child(side)
	var rim := _rim(8, 6)  # focus rings and side bands are not cut by the list
	side.add_child(rim)
	var menu := VBoxContainer.new()
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_theme_constant_override("separation", UI.S2)
	rim.add_child(menu)
	var tg := ButtonGroup.new()
	for id in TOPICS:
		var b := UI.button(Loc.t("vd_t_" + id), show_topic.bind(id), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.toggle_mode = true
		b.button_group = tg
		menu.add_child(b)
		_topic_btns[id] = b
	_pair = BoxContainer.new()
	_pair.add_theme_constant_override("separation", 10)
	var sheet := UI.panel(_pair)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(sheet)
	_demo = Demo.new()
	_demo.clip_contents = true
	_demo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pair.add_child(_demo)
	if not UI.ACCESS.reduce_motion():
		_replay = UI.button_icon("replay", Loc.t("ck_replay"), _play_again)
		_demo.add_child(_replay)
		_replay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
		_replay.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_replay.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_replay.hide()
		_demo.reserve = _replay.get_combined_minimum_size().x + 24.0
		_demo.rested.connect(_replay.show)
	_scroll = TextScroll.new()
	_scroll.focus_mode = Control.FOCUS_ALL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pair.add_child(_scroll)
	var inset := _rim(10, 8)
	_scroll.add_child(inset)
	_lines = VBoxContainer.new()
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines.add_theme_constant_override("separation", UI.S2)
	inset.add_child(_lines)
	_arrange()
	resized.connect(_arrange)
	_fill(topic)
	UI.enter(sheet, "rise")
	(_topic_btns[topic] as Button).grab_focus.call_deferred()


static func _rim(x: int, y: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", x)
	m.add_theme_constant_override("margin_right", x)
	m.add_theme_constant_override("margin_top", y)
	m.add_theme_constant_override("margin_bottom", y)
	return m


func _arrange() -> void:
	var wide := size.x >= WIDE
	_pair.vertical = not wide
	_demo.custom_minimum_size = DEMO_TALL if wide else DEMO_LOW


## Asked by Platform: the screen only needs frames while a demo plays.
func platform_idle() -> bool:
	return not _demo.is_processing()


func _play_again() -> void:
	if _replay.has_focus():  # it hides while the scene plays; do not leave the keyboard nowhere
		(_topic_btns[topic] as Button).grab_focus()
	_replay.hide()
	_demo.play()


func set_weapon(id: String) -> void:
	weapon = id
	show_topic(topic)


func show_topic(id: String) -> void:
	_fill(id)
	UI.enter(_lines, "fade")


func _fill(id: String) -> void:
	topic = id
	(_topic_btns[id] as Button).set_pressed_no_signal(true)
	for ch in _lines.get_children():
		_lines.remove_child(ch)
		ch.queue_free()
	var well_role := ""
	var well_box: VBoxContainer
	for line: Array in lines_for(id, weapon):
		var role := str(line[3])
		var l := UI.label(str(line[0]), int(line[1]), line[2])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if role == "key_now":
			l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
			role = "key"
		if role.begins_with("fam_"):
			_lines.add_child(_family_row(l, role.trim_prefix("fam_")))
			continue
		if not WELLS.has(role):
			_lines.add_child(l)
			continue
		if role != well_role:
			well_role = role
			well_box = _well(WELLS[role])
		well_box.add_child(l)
	_scroll.scroll_vertical = 0
	if _replay:
		_replay.hide()
	_demo.setup(weapon, id, _multiplier(id))


## One sunken strip with a line icon; returns the box its lines go into.
func _well(icon: String) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S3)
	row.add_child(_mark(UI.icon_tex(icon, 28, UI.INK_SOFT)))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	_lines.add_child(UI.well(row))
	return box


static func _mark(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Boon family line behind a chip in the family's own colour, the one its cards and the demo wear.
func _family_row(l: Label, fam: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S3)
	var chip := Panel.new()
	chip.custom_minimum_size = Vector2(12, 0)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", UI.box(Faces.tag_ink(fam), UI.INK, 6, 2, 0))
	row.add_child(chip)
	row.add_child(l)
	return row


## The damage factor a demo shouts on its hit, from the rules.
func _multiplier(id: String) -> String:
	match id:
		"finisher": return "x" + num(CL.FINISH[weapon]["dmg"])
		"strike": return "x" + num(CL.DASH_MUL)
		"dodge": return "x" + num(CL.COUNTER_MUL)
	return ""


static func num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else String.num(v, 2)


## [[text, size, colour, role], ...] for a string key; bilingual mode adds the other language underneath.
## Roles: rule, other (the second language), special, key_now / key (controls, the input in use first), history, note,
## fam_<boon family>. WELLS says which of them go into a sunken strip.
func _say(out: Array, key: String, a: Array = [], role := "rule") -> void:
	var main := Loc.t(key)
	var note := role == "note"
	out.append([main % a if not a.is_empty() else main, UI.T_CAPTION if note else UI.T_BODY, UI.RED if role == "special" else (UI.INK_SOFT if note else UI.INK), role])
	if Loc.bilingual:
		var o := Loc.pick(Loc.get("_ui").get(key, {}), Loc.other())
		if o != "":
			out.append([o % a if not a.is_empty() else o, UI.T_CAPTION, UI.INK_SOFT, role if WELLS.has(role) else "other"])


func _key_text(data: Dictionary, action: String, extra: String = "") -> String:
	var names: PackedStringArray = []
	for slot in 2:
		var c := Keymap.key_of(data, action, slot)
		if c != 0:
			names.append(Keymap.key_name(c))
	if extra != "":
		names.append(extra)
	return " / ".join(names)


func _pad_text(data: Dictionary, action: String) -> String:
	var b := Keymap.pad_of(data, action)
	if action == "special":
		return "RT" if b < 0 else "RT / " + Keymap.pad_name(b)
	return Keymap.pad_name(b)


## Keyboard, gamepad and touch lines for the actions a topic uses.
func _controls(out: Array, actions: Array) -> void:
	var data := Keymap.load_saved()
	var keys: PackedStringArray = []
	var pads: PackedStringArray = []
	var touch: PackedStringArray = []
	for a in actions:
		var mouse := ""
		if a == "attack":
			mouse = Loc.t("vd_mouse_l")
		elif a == "stake":
			mouse = Loc.t("vd_mouse_r")
		elif a == "special":
			mouse = Loc.t("vd_mouse_r_nostake")
		keys.append(_key_text(data, a, mouse))
		pads.append(_pad_text(data, a))
		touch.append(Loc.t("tc_" + a))
	var two := actions.size() > 1
	var rows := {
		"keyboard": Loc.t("vd_keys") % (Loc.t("vd_dash_then") % [keys[0], keys[1]] if two else keys[0]),
		"gamepad": Loc.t("vd_pad") % (Loc.t("vd_dash_then") % [pads[0], pads[1]] if two else pads[0]),
		"touch": Loc.t("vd_touch") % (Loc.t("vd_t_dash_then") % [touch[0], touch[1]] if two else Loc.t("vd_t_btn") % touch[0]),
	}
	var now: String = Platform.input_hint()
	out.append([rows[now], UI.T_BODY, UI.INK, "key_now"])
	for k: String in rows:
		if k != now:
			out.append([rows[k], UI.T_BODY, UI.INK, "key"])


func lines_for(id: String, w: String) -> Array:
	var out: Array = []
	var f: Dictionary = CL.FINISH[w]
	var wd: Dictionary = _weapons[w]
	match id:
		"attack":
			if bool(wd["melee"]):
				_say(out, "vd_attack_melee", [int(wd["dmg"]), num(wd["rate"])])
			elif int(wd["pierce"]) == 0:
				_say(out, "vd_attack_ranged_one", [int(wd["dmg"]), num(wd["rate"])])
			else:
				_say(out, "vd_attack_ranged", [int(wd["dmg"]), num(wd["rate"]), int(wd["pierce"])])
			_say(out, "vd_attack_auto")
			_controls(out, ["attack"])
		"finisher":
			_say(out, "vd_finisher", [int(f["every"]), num(f["dmg"])])
			if w == "cheo":
				_say(out, "vd_finisher_knock", [num(f["radius"])])
			else:
				_say(out, "vd_finisher_pierce", [int(f["pierce"])])
			_say(out, "vd_chain", [num(CL.CHAIN_RESET)])
			_controls(out, ["attack"])
		"strike":
			_say(out, "vd_strike", [num(CL.DASH_WINDOW), num(CL.DASH_MUL)])
			if w == "cheo":
				_say(out, "vd_strike_lunge")
			_controls(out, ["dash", "attack"])
		"dodge":
			_say(out, "vd_dodge", [num(DASH_T - CL.DODGE_MIN_DASH_T)])
			_say(out, "vd_counter", [num(CL.COUNTER_TIME), num(CL.COUNTER_MUL)])
			_controls(out, ["dash"])
		"special":
			match w:
				"cung":
					_say(out, "vd_sp_cung", [CL.ARROWS, int(CL.ARROW_ARC_DEG), int(CL.ARROW_DMG)], "special")
				"giao":
					_say(out, "vd_sp_giao", [int(CL.LUNGE_DIST), int(CL.LUNGE_DMG)], "special")
				"cheo":
					_say(out, "vd_sp_cheo", [int(CL.SWEEP_R), int(CL.SWEEP_DMG), int(CL.SWEEP_ERASE_R)], "special")
			_say(out, "vd_meter", [int(CL.METER_MAX), int(CL.GAIN["hit"]), int(CL.GAIN["finisher"]), int(CL.GAIN["kill"]), int(CL.GAIN["dodge"])])
			_say(out, "vd_sp_auto")
			_controls(out, ["special"])
		"telegraph":
			_say(out, "vd_tg_archer", [num(CL.ARCHER_WIND), num(CL.AIM_LOCK)])
			_say(out, "vd_tg_heavy", [num(CL.HEAVY_WIND), int(CL.SLAM_R), int(CL.SLAM_DMG), num(CL.SLAM_RECOVER)])
			_say(out, "vd_tg_tokens", [CL.tokens("easy"), CL.tokens("normal"), CL.tokens("hard")])
		"boons":
			_say(out, "vd_boon_intro")
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BOONS_PATH))
			var cards: Array = (parsed as Dictionary).get("boons", []) if parsed is Dictionary else []
			for fam in FAMILIES:
				var names: PackedStringArray = []
				for c: Dictionary in cards:
					if str(c.get("rarity", "")) != "duo" and (c["tags"] as Array).has(fam):
						names.append(Loc.pick(c["name"]))
				out.append([Loc.t("vd_boon_family") % [Loc.t("boon_tag_" + fam), names.size(), ", ".join(names)], UI.T_BODY, UI.INK, "fam_" + fam])
		"stake":
			var moves: GDScript = load(MOVES_PATH)
			_say(out, "vd_stake_plant")
			_say(out, "vd_stake_lure")
			_say(out, "vd_stake_stuck", [num(moves.call("stuck_seconds", 1)), num(moves.call("stuck_seconds", 3))])
			_say(out, "vd_stake_drum", [int(moves.get_script_constant_map()["DRUM_INTERRUPT"])])
			_say(out, "vd_stake_history", [], "history")
			_controls(out, ["stake"])
	if id != "stake":
		_say(out, "vd_note", [], "note")
	return out
