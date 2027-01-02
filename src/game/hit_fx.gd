extends RefCounted
## Hit marks and numbers, "carve, print, stamp" (docs/ui/09-cam-giac-don-danh.md): chisel cuts, chips, the sun star,
## ink blots, rings, damage numbers and short words. Flat ink, an INK keyline under every light shape; marks end by
## shrinking. Preload this file; it has no class_name. Cosmetic only: it never touches the game state or the global RNG.
##   var hitfx := HitFx.new();  hitfx.setup(run);  hitfx.update(delta) each frame;  hitfx.draw(canvas_item) while active()
## Fixed ring buffers (the oldest entry is overwritten); update() and draw() allocate nothing.

const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const Access := preload("res://src/core/access.gd")

enum { HIT, WEAK, FINISHER, MERIT, HURT, HEAL }            # number kinds
enum { CUTS, CHIPS, STARS, BLOTS, RINGS, NUMBERS, WORDS }  # pools

const SIZES := [16, 96, 4, 12, 4, 24, 4]
const LOW_CHIPS := 32
const LOW_NUMBERS := 12
const KEYLINES := 80     # chips that get an ink keyline (the newest): keeps the full pools under 300 quads
const PLATES := 6        # numbers that get the red misprint plate (the newest): keeps them under 60 strings
const WORDS_SHOWN := 2
const WORD_GAP := 32.0
const WORD_TOP := 176.0   # from the top of the view: below the plates, with room for a second word above
const MERGE := 0.25      # seconds between two hits on one id that still add up
const MERGE_AGE := 0.15
const SLOT := 14.0
const STILL := 0.10      # how long a mark stands under reduced motion
const FADE := 0.12       # reduced motion: numbers fade instead of moving
const CUT_HOLD := 0.04
const CUT_LIFE := 0.10
const STAR_LIFE := 0.18
const BLOT_LIFE := 0.35
const RING_LIFE := 0.18
const NUM_LIFE := 0.7
const MERIT_LIFE := 0.8
const WORD_LIFE := 0.9
const SHRINK := 0.10
const RING_INK := 0.72   # inner / outer radius: the ink band under both gold rings, and one gold ring
const RING_TONE := 0.92
const TABLE := 1000

static var _plain := PackedStringArray()   # "0".."999", then the same with a mark
static var _weak := PackedStringArray()
static var _plus := PackedStringArray()
static var _minus := PackedStringArray()

var run: Object
var sink: Object = null           # the 3D view takes cuts, chips, stars, blots and rings (fx3d.gd) ...
var place := Callable()           # ... and says where on the screen a number or a word of battle point `at` goes
var still := false       # no movement
var low := false         # low effects
var quads := 0           # what the last draw() cost
var strings := 0

var _rng := RandomNumberGenerator.new()
var _title: Font
var _left := PackedFloat32Array()   # per pool: seconds until its last entry is gone
var _next := PackedInt32Array()     # per pool: the slot the next entry takes
var _p4 := PackedVector2Array()
var _slot := 0
var _nowords := true

# age < 0 = free
var _c_age := PackedFloat32Array()
var _c_at := PackedVector2Array()
var _c_dir := PackedVector2Array()
var _c_tone := PackedColorArray()

var _h_age := PackedFloat32Array()
var _h_life := PackedFloat32Array()
var _h_at := PackedVector2Array()
var _h_vel := PackedVector2Array()
var _h_axis := PackedVector2Array()   # half a diagonal of the square
var _h_tone := PackedColorArray()

var _s_age := PackedFloat32Array()
var _s_at := PackedVector2Array()
var _s_r := PackedFloat32Array()
var _s_tone := PackedColorArray()

var _b_age := PackedFloat32Array()
var _b_at := PackedVector2Array()
var _b_r := PackedFloat32Array()

var _r_age := PackedFloat32Array()
var _r_at := PackedVector2Array()
var _r_span := PackedVector2Array()
var _r_tone := PackedColorArray()

var _n_age := PackedFloat32Array()
var _n_since := PackedFloat32Array()
var _n_id := PackedInt64Array()
var _n_kind := PackedInt32Array()
var _n_sum := PackedFloat32Array()
var _n_at := PackedVector2Array()
var _n_size := PackedInt32Array()
var _n_big := PackedInt32Array()      # 1 = title face
var _n_wide := PackedFloat32Array()
var _n_tone := PackedColorArray()
var _n_text := PackedStringArray()

var _w_age := PackedFloat32Array()
var _w_at := PackedVector2Array()
var _w_wide := PackedFloat32Array()
var _w_tone := PackedColorArray()
var _w_text := PackedStringArray()


func _init() -> void:
	_left.resize(SIZES.size())
	_next.resize(SIZES.size())
	_p4.resize(4)
	for a in [_c_at, _c_dir, _c_tone]:
		a.resize(SIZES[CUTS])
	for a in [_h_life, _h_at, _h_vel, _h_axis, _h_tone]:
		a.resize(SIZES[CHIPS])
	for a in [_s_at, _s_r, _s_tone]:
		a.resize(SIZES[STARS])
	for a in [_b_at, _b_r]:
		a.resize(SIZES[BLOTS])
	for a in [_r_at, _r_span, _r_tone]:
		a.resize(SIZES[RINGS])
	for a in [_n_since, _n_id, _n_kind, _n_sum, _n_at, _n_size, _n_big, _n_wide, _n_tone, _n_text]:
		a.resize(SIZES[NUMBERS])
	for a in [_w_at, _w_wide, _w_tone, _w_text]:
		a.resize(SIZES[WORDS])
	for i in SIZES.size():
		_ages(i).resize(SIZES[i])
	clear()


func setup(r: Object) -> void:
	run = r
	_title = UI.title_font()
	if _plain.is_empty():
		for i in TABLE:
			var s := str(i)
			_plain.append(s)
			_weak.append(s + "!")
			_plus.append("+" + s)
			_minus.append("-" + s)
	DrawKit.dot()   # built now, not on the first blow
	DrawKit.ring_tex(RING_INK)
	DrawKit.ring_tex(RING_TONE)
	clear()
	_flags()


func clear() -> void:
	for i in SIZES.size():
		_ages(i).fill(-1.0)
	_left.fill(0.0)
	_next.fill(0)


func active() -> bool:
	for t in _left:
		if t > 0.0:
			return true
	return false


## How many entries of a pool are on screen (tests, tuning).
func live(pool: int) -> int:
	var n := 0
	for a in _ages(pool):
		if a >= 0.0:
			n += 1
	return n


func capacity(pool: int) -> int:
	if low and pool == CHIPS:
		return LOW_CHIPS
	if low and pool == NUMBERS:
		return LOW_NUMBERS
	return SIZES[pool]


# ---------------------------------------------------------------- events

## A chisel cut across `at` along the blow, with chips flying the same way.
func cut(at: Vector2, dir: Vector2, tone: Color, n := 3) -> void:
	_flags()
	if sink != null:
		sink.cut(at, dir, tone, n)
		return
	var d := _unit(dir)
	var i := _take(CUTS, STILL if still else CUT_LIFE)
	_c_age[i] = 0.0
	_c_at[i] = at
	_c_dir[i] = d.rotated(_rng.randf_range(-0.5, 0.5))
	_c_tone[i] = UI.PAPER_LIGHT
	_spray(at, d, tone, n, true)


## Square chips along `dir` (a 70 degree cone), or all round when dir is ZERO.
func chips(at: Vector2, dir: Vector2, tone: Color, n: int) -> void:
	_flags()
	if sink != null:
		sink.chips(at, dir, tone, n)
		return
	_spray(at, dir, tone, n, false)


## The twelve-ray sun of the bronze drum: a finisher or a long combo. Never on a fallen figure.
func star(at: Vector2, r := 54.0, tone := UI.GOLD) -> void:
	_flags()
	if sink != null:
		sink.star(at, r, tone)
		return
	var i := _take(STARS, STILL if still else STAR_LIFE)
	_s_age[i] = 0.0
	_s_at[i] = at
	_s_r[i] = r
	_s_tone[i] = tone


func blot(at: Vector2, r := 22.0) -> void:
	_flags()
	if sink != null:
		sink.blot(at, r)
		return
	var i := _take(BLOTS, BLOT_LIFE)
	_b_age[i] = 0.0
	_b_at[i] = at
	_b_r[i] = r


## A double ring growing from r0 to r1.
func ring(at: Vector2, r0: float, r1: float, tone := UI.GOLD) -> void:
	_flags()
	if sink != null:
		sink.ring(at, r0, r1, tone)
		return
	var i := _take(RINGS, RING_LIFE)
	_r_age[i] = 0.0
	_r_at[i] = at
	_r_span[i] = Vector2(r0, r1)
	_r_tone[i] = tone


## A number over `at`. Hits on one id within 0.25 s add up in one growing number; id 0 never merges.
func number(id: int, at: Vector2, amount: float, kind := HIT) -> void:
	_flags()
	var i := _find(id, kind)
	if i >= 0:
		_n_sum[i] += amount
		_n_kind[i] = maxi(_n_kind[i], kind)   # one weak or finishing blow marks the whole number
		_n_age[i] = MERGE_AGE
		_n_at[i] = Vector2(_n_at[i].x, at.y)
		_left[NUMBERS] = maxf(_left[NUMBERS], _num_life(_n_kind[i]) - MERGE_AGE)
	else:
		i = _take(NUMBERS, _num_life(kind))
		_n_sum[i] = amount
		_n_kind[i] = kind
		_n_age[i] = 0.0
		_n_at[i] = at
		if kind <= FINISHER:
			_slot = (_slot + 1) % 3
			_n_at[i].x += (_slot - 1) * SLOT
	_n_id[i] = id
	_n_since[i] = 0.0
	_style(i)


## A short word centred on `at`; at most two stand at once, one line apart.
func word(at: Vector2, text: String, tone := UI.GOLD_LIGHT) -> void:
	_flags()
	_place_word(at, text, tone, _wide(true, text, 30))


## What run._float_text forwards to: bare numbers become number() entries, the rest words. `pos` keeps its old meaning
## (words start 20 left of it), so no caller has to move.
func float_text(pos: Vector2, text: String, color: Color, big := false) -> void:
	if not big and text.is_valid_int():
		var kind := HIT
		if text.begins_with("-"):
			kind = HURT
		elif text.begins_with("+"):
			kind = HEAL if tone_for(color) == UI.JADE_LIGHT else MERIT
		elif color == UI.GOLD:
			kind = WEAK
		number(0, pos, absf(float(text)), kind)
		return
	_flags()
	var w := _wide(true, text, 30)
	_place_word(pos + Vector2(w * 0.5 - 20.0, -30.0), text, tone_for(color), w)


## A caller's colour, lifted until it reads over battle art.
static func tone_for(c: Color) -> Color:
	var solid := Color(c, 1.0)
	if solid == UI.GREEN:
		return UI.JADE_LIGHT
	if solid == UI.RED:
		return UI.RED_LIGHT
	if solid == UI.PAPER:
		return UI.PAPER_LIGHT
	if solid == UI.INDIGO:   # dark ink on an ink outline would be unreadable
		return UI.WASH_INDIGO
	return solid


# ---------------------------------------------------------------- frame

func update(delta: float) -> void:
	for pool in _left.size():
		if _left[pool] <= 0.0:
			continue
		_left[pool] -= delta
		if _left[pool] <= 0.0:
			_left[pool] = 0.0
			_ages(pool).fill(-1.0)
			continue
		match pool:
			CUTS: _age(_c_age, delta, STILL if still else CUT_LIFE)
			CHIPS: _move_chips(delta)
			STARS: _age(_s_age, delta, STILL if still else STAR_LIFE)
			BLOTS: _age(_b_age, delta, BLOT_LIFE)
			RINGS: _age(_r_age, delta, RING_LIFE)
			NUMBERS:
				for i in _n_age.size():
					if _n_age[i] >= 0.0:
						_n_age[i] += delta
						_n_since[i] += delta
						if _n_age[i] >= _num_life(_n_kind[i]):
							_n_age[i] = -1.0
			WORDS: _age(_w_age, delta, WORD_LIFE)


func draw(o: CanvasItem) -> void:
	quads = 0
	strings = 0
	if _left[BLOTS] > 0.0:
		_draw_blots(o)
	if _left[CUTS] > 0.0:
		_draw_cuts(o)
	if _left[STARS] > 0.0:
		_draw_stars(o)
	if _left[CHIPS] > 0.0:
		_draw_chips(o)
	if _left[RINGS] > 0.0:
		_draw_rings(o)
	_nowords = _left[WORDS] <= 0.0
	if _left[NUMBERS] > 0.0 or not _nowords:
		# all outlines, then all plates, then all faces: glyphs of one atlas batch together
		for layer in 3:
			_draw_numbers(o, layer)
			if not _nowords:
				_draw_words(o, layer)
		o.draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- inside

func _ages(pool: int) -> PackedFloat32Array:
	match pool:
		CUTS: return _c_age
		CHIPS: return _h_age
		STARS: return _s_age
		BLOTS: return _b_age
		RINGS: return _r_age
		NUMBERS: return _n_age
	return _w_age


func _flags() -> void:
	still = Access.reduce_motion()
	low = bool(Save.get_v("low_fx", false))


func _take(pool: int, life: float) -> int:
	var i := _next[pool] % capacity(pool)
	_next[pool] = i + 1
	_left[pool] = maxf(_left[pool], life)
	return i


func _unit(d: Vector2) -> Vector2:
	return d.normalized() if d.length_squared() > 0.0001 else Vector2.from_angle(_rng.randf() * TAU)


func _age(a: PackedFloat32Array, delta: float, life: float) -> void:
	for i in a.size():
		if a[i] >= 0.0:
			a[i] += delta
			if a[i] >= life:
				a[i] = -1.0


## Low effects keep a third of the chips; the reduced-motion switch keeps none.
func _spray(at: Vector2, dir: Vector2, tone: Color, n: int, mixed: bool) -> void:
	if low:
		n = ceili(n / 3.0)
	elif still:
		return
	var solid := Color(tone, 1.0)
	var around := dir.is_zero_approx()
	var d := dir.normalized()
	for k in mini(n, capacity(CHIPS)):
		var life := _rng.randf_range(0.22, 0.35)
		var i := _take(CHIPS, life)
		var way := Vector2.from_angle(_rng.randf() * TAU) if around else d.rotated(_rng.randf_range(-0.61, 0.61))
		_h_age[i] = 0.0
		_h_life[i] = life
		_h_at[i] = at
		_h_vel[i] = way * _rng.randf_range(160.0, 320.0)
		_h_axis[i] = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.5, 5.0)   # sides 5 to 7
		_h_tone[i] = UI.PAPER_LIGHT if mixed and k % 3 != 0 else solid


func _move_chips(delta: float) -> void:
	var drag := pow(0.90, delta * 60.0)
	for i in _h_age.size():
		if _h_age[i] >= 0.0:
			_h_age[i] += delta
			if _h_age[i] >= _h_life[i]:
				_h_age[i] = -1.0
				continue
			_h_at[i] += _h_vel[i] * delta
			_h_vel[i] *= drag


func _find(id: int, kind: int) -> int:
	if id == 0:
		return -1
	for i in _n_age.size():
		if _n_age[i] >= 0.0 and _n_id[i] == id and _n_since[i] <= MERGE \
				and (_n_kind[i] == kind or (kind <= FINISHER and _n_kind[i] <= FINISHER)):
			return i
	return -1


func _num_life(kind: int) -> float:
	return MERIT_LIFE if kind == MERIT else NUM_LIFE


## Text, face, size and colour of a number from its sum and kind.
func _style(i: int) -> void:
	var v := int(_n_sum[i])
	var kind := _n_kind[i]
	var size := 24
	var title := true   # numbers are cut from the same block as the titles
	var tone := UI.PAPER_LIGHT
	var table := _plain
	match kind:
		HIT, WEAK:
			size = 34 if v >= 50 else (28 if v >= 20 else 24)
			if kind == WEAK:
				size += 4
				tone = UI.GOLD_LIGHT
				table = _weak
		FINISHER:
			title = true
			size = 34
		MERIT:
			tone = UI.GOLD
			table = _plus
		HURT:
			size = 28
			tone = Pal.pick("bad", UI.RED_LIGHT)
			table = _minus
		HEAL:
			tone = UI.JADE_LIGHT
			table = _plus
	if v >= 0 and v < table.size():
		_n_text[i] = table[v]
	else:
		_n_text[i] = ("+" if kind == MERIT or kind == HEAL else ("-" if kind == HURT else "")) + str(v) + ("!" if kind == WEAK else "")
	_n_size[i] = size
	_n_big[i] = int(title)
	_n_tone[i] = tone
	_n_wide[i] = _wide(title, _n_text[i], size)


func _font(title: bool) -> Font:
	return _title if title else UI.FONT_STRONG


func _wide(title: bool, text: String, size: int) -> float:
	return _font(title).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Words are news: they stay on the screen, below the top plates and left of the order buttons.
func _in_view(at: Vector2, w: float) -> Vector2:
	if place.is_valid():   # kept on the screen when it is drawn
		return at
	var centre := Vector2(640.0, 360.0)
	var cam: Variant = run.get("cam") if run != null else null
	if cam is Camera2D and (cam as Camera2D).is_inside_tree():
		centre = (cam as Camera2D).get_screen_center_position()
	var orders: Variant = run.get("hud_cmd") if run != null else null
	var wide: Variant = run.get("VW") if run != null else null   # the canvas is wider than 1280 on some screens
	var half := maxf(1280.0, float(wide) if wide != null else 0.0) * 0.5 - 8.0
	var right := half - (200.0 if orders is Array and not (orders as Array).is_empty() else 0.0)
	return Vector2(clampf(at.x, centre.x - half + w * 0.5, centre.x + right - w * 0.5), maxf(at.y, centre.y - 360.0 + WORD_TOP))


func _place_word(at: Vector2, text: String, tone: Color, w: float) -> void:
	var ww: Variant = run.get("WW") if run != null else null
	if ww != null and float(ww) > w + 16.0:
		at.x = clampf(at.x, w * 0.5 + 8.0, float(ww) - w * 0.5 - 8.0)
	at = _in_view(at, w)
	var i := _take(WORDS, WORD_LIFE)
	_w_age[i] = -1.0
	var shown := 0
	for back in range(1, SIZES[WORDS]):   # newest first
		var j := (i - back + SIZES[WORDS]) % int(SIZES[WORDS])
		if _w_age[j] < 0.0:
			continue
		shown += 1
		if shown >= WORDS_SHOWN:
			_w_age[j] = -1.0
		elif absf(_w_at[j].x - at.x) < (_w_wide[j] + w) * 0.5 and absf(_w_at[j].y - at.y) < WORD_GAP:
			at.y = _w_at[j].y - WORD_GAP
	_w_age[i] = 0.0
	_w_at[i] = at
	_w_text[i] = text
	_w_tone[i] = tone
	_w_wide[i] = w


# ---------------------------------------------------------------- drawing

func _draw_blots(o: CanvasItem) -> void:
	var c := Color(UI.INK, 0.5)
	for i in _b_age.size():
		if _b_age[i] >= 0.0:
			var k := 1.0 if still else 1.0 - pow(_b_age[i] / BLOT_LIFE, 2.0)
			DrawKit.oval_q(o, _b_at[i], _b_r[i] * k, _b_r[i] * k, c)
			quads += 1


func _draw_cuts(o: CanvasItem) -> void:
	for i in _c_age.size():
		if _c_age[i] < 0.0:
			continue
		var k := 1.0 if still else 1.0 - clampf((_c_age[i] - CUT_HOLD) / (CUT_LIFE - CUT_HOLD), 0.0, 1.0)
		var d := _c_dir[i]
		var head := _c_at[i] + d * 22.0
		_blade(o, head + d * 5.0, d, 54.0 * k, 7.0, UI.INK)
		_blade(o, head, d, 44.0 * k, 4.0, _c_tone[i])


## A chisel stroke: a long point at the tail, widest near the head.
func _blade(o: CanvasItem, head: Vector2, d: Vector2, length: float, half: float, c: Color) -> void:
	var n := d.orthogonal() * half
	var belly := head - d * length * 0.3
	_p4[0] = head
	_p4[1] = belly + n
	_p4[2] = head - d * length
	_p4[3] = belly - n
	DrawKit.poly_q(o, _p4, c)
	quads += 1


func _draw_stars(o: CanvasItem) -> void:
	for i in _s_age.size():
		if _s_age[i] < 0.0:
			continue
		var t := _s_age[i]
		var grow := 1.0
		var fold := 1.0
		if not still:
			grow = lerpf(0.6, 1.0, clampf(t / 0.08, 0.0, 1.0))
			fold = 1.0 - clampf((t - 0.14) / 0.04, 0.0, 1.0)
		var r := _s_r[i] * grow
		var core := r * 0.38 * lerpf(0.5, 1.0, fold)
		var tip := lerpf(core, r, fold)
		_sun(o, _s_at[i], tip + 6.0, core + 5.0, r * 0.19 + 4.0, UI.INK)
		_sun(o, _s_at[i], tip, core, r * 0.19, _s_tone[i])
		DrawKit.oval_q(o, _s_at[i], core * 0.62, core * 0.62, UI.INK)   # the boss of the drum
		DrawKit.oval_q(o, _s_at[i], core * 0.44, core * 0.44, UI.PAPER_LIGHT)
		quads += 2


## Twelve rays as six long lozenges through the centre, and the disc over them.
func _sun(o: CanvasItem, at: Vector2, tip: float, core: float, half: float, c: Color) -> void:
	for k in 6:
		var d := Vector2.from_angle(k * PI / 6.0)
		var n := d.orthogonal() * half
		_p4[0] = at + d * tip
		_p4[1] = at + n
		_p4[2] = at - d * tip
		_p4[3] = at - n
		DrawKit.poly_q(o, _p4, c)
	DrawKit.oval_q(o, at, core, core, c)
	quads += 7


func _draw_chips(o: CanvasItem) -> void:
	var cap := _h_age.size()
	for pass_i in 2:
		for i in cap:
			if _h_age[i] < 0.0:
				continue
			if pass_i == 0 and posmod(_next[CHIPS] - 1 - i, cap) >= KEYLINES:
				continue
			var t := _h_age[i] / _h_life[i]
			var a := _h_axis[i] * (1.0 - t * t)
			if pass_i == 0:
				a += _h_axis[i].normalized() * 2.8 * (1.0 - t * t)
			var b := a.orthogonal()
			_p4[0] = _h_at[i] + a
			_p4[1] = _h_at[i] + b
			_p4[2] = _h_at[i] - a
			_p4[3] = _h_at[i] - b
			DrawKit.poly_q(o, _p4, UI.INK if pass_i == 0 else _h_tone[i])
			quads += 1


## Ring textures have fixed proportions, so a growing ring never builds a new texture.
func _draw_rings(o: CanvasItem) -> void:
	for pass_i in 2:
		for i in _r_age.size():
			if _r_age[i] < 0.0:
				continue
			var t := 1.0 if still else 1.0 - pow(1.0 - _r_age[i] / RING_LIFE, 2.0)
			var r := lerpf(_r_span[i].x, _r_span[i].y, t)
			if pass_i == 0:
				DrawKit.ring(o, _r_at[i], r + 3.0, r + 3.0, RING_INK, UI.INK)
				quads += 1
			else:
				DrawKit.ring(o, _r_at[i], r, r, RING_TONE, _r_tone[i])
				DrawKit.ring(o, _r_at[i], r * 0.84, r * 0.84, RING_TONE, _r_tone[i])
				quads += 2


func _draw_numbers(o: CanvasItem, layer: int) -> void:
	var plates := 0
	var cap := _n_age.size()
	for k in cap:
		var i := posmod(_next[NUMBERS] - 1 - k, cap)   # newest first, for the plates
		var t := _n_age[i]
		if t < 0.0:
			continue
		var kind := _n_kind[i]
		if layer == 1:
			if low or kind != FINISHER or plates >= PLATES:
				continue
			plates += 1
		var life := _num_life(kind)
		var at: Vector2 = (place.call(_n_at[i], 0.0) if place.is_valid() else _n_at[i]) + Vector2(0.0, -28.0)
		if not still:
			var out := 1.0 - pow(1.0 - minf(t / (life if kind == MERIT else 0.45), 1.0), 3.0)
			at.y += out * (18.0 if kind == HURT else (-34.0 if kind == MERIT else -26.0))
		_text(o, layer, at, _font(_n_big[i] == 1), _n_text[i], _n_wide[i], _n_size[i],
			8 if kind == FINISHER or kind == HURT else 6, _n_tone[i], t, life, kind == FINISHER)


func _draw_words(o: CanvasItem, layer: int) -> void:
	for i in _w_age.size():
		if _w_age[i] < 0.0 or (layer == 1 and (low or _w_tone[i] == UI.RED_LIGHT)):   # red on red would blur
			continue
		_text(o, layer, place.call(_w_at[i], _w_wide[i]) if place.is_valid() else _w_at[i], _title, _w_text[i], _w_wide[i], 30, 8, _w_tone[i], _w_age[i], WORD_LIFE, true)


## One layer (0 ink outline, 1 red plate, 2 face) of a string centred on `at`. The pop and the shrink scale the canvas,
## not the font size, so no new glyphs are rasterised.
func _text(o: CanvasItem, layer: int, at: Vector2, f: Font, s: String, w: float, size: int, ink: int, tone: Color, t: float, life: float, pop: bool) -> void:
	var k := 1.0
	var a := 1.0
	if still:
		a = clampf((life - t) / FADE, 0.0, 1.0)
	elif pop and t < 0.10:
		k = lerpf(1.3, 1.0, t / 0.10)
	else:
		k = clampf((life - t) / SHRINK, 0.05, 1.0)
	o.draw_set_transform(at, 0.0, Vector2(k, k))
	var p := Vector2(-w * 0.5, size * 0.35)
	match layer:
		0: o.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, Color(UI.INK, a))
		1: o.draw_string(f, p + Vector2(2, 3), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(UI.RED, a))
		2: o.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(tone, a))
	strings += 1
