extends Node2D
## Code-drawn boss figures (folk-woodblock style: flat colours, dark outline), chosen by episode. These are game
## illustrations, not portraits: costumes only suggest an era, faces are plain and the same for every army.
## Contract (run.gd): active(ep_id), is_hazard(ep_id), draw_boss(canvas, unit) -> true when it drew the boss.
## Each figure is two meshes (body + one moving part), built once and cached; drawing allocates nothing.

## Land bosses, plus the two water bosses that are not people (Thuy Tinh the water spirit, the 1986 storm).
## Water commanders and the 1858 flagship keep their boat art.
const FIGURES := {
	"ep00_tiensu_dongson": "tiger",
	"ep01_hongbang": "water",
	"ep02_aduongvuong": "north",
	"ep03_trieuda": "north",
	"ep04_haibatrung": "north",
	"ep04b_champa": "bandit",
	"ep04c_phunam_oceo": "bandit",
	"ep05_batrieu": "north",
	"ep07_maithucloan_phunghung": "north",
	"ep08_khuc": "bandit",
	"ep10_duongdinhnghe931": "north",
	"ep12_dinhbolinh": "warlord",
	"ep14_lythaito1010": "bandit",
	"ep16_diephong_mongnguyen": "yuan",
	"ep17b_nhaho1400": "ming",
	"ep18_lamson1418": "ming",
	"ep19_lethanhtong": "bandit",
	"ep19b_trinhnguyen": "bandit",
	"ep19c_namtien": "tiger",
	"ep21_quangtrung1789": "qing",
	"ep21b_nhanguyen1802": "bandit",
	"ep23_yeunuoc_dautranh": "squall",
	"ep23a_yenthe": "colonial",
	"ep23b_1930": "storm",
	"ep24_cachmang1945": "whirlwind",
	"ep24b_khangchien1946": "fort",
	"ep25_dienbienphu1954": "fort",
	"ep25b_1954_1973": "flood",
	"ep26_thongnhat1975": "slide",
	"ep26b_1976_1989": "swarm",
	"ep27_doimoi1986": "storm",
}
const HAZARDS := ["tiger", "water", "storm", "squall", "whirlwind", "fort", "flood", "slide", "swarm"]

const Access := preload("res://src/core/access.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const RECOIL := 5.0

const INK := Color(0.13, 0.08, 0.05)
const PAPER := Color(0.95, 0.89, 0.74)
const SKIN := Color(0.87, 0.68, 0.48)
const RED := Color(0.72, 0.2, 0.14)
const GOLD := Color(0.87, 0.65, 0.2)
const WOOD := Color(0.45, 0.28, 0.14)
const STEEL := Color(0.72, 0.74, 0.76)
const INDIGO := Color(0.2, 0.3, 0.48)
const GREEN := Color(0.25, 0.45, 0.28)
const WATER := Color(0.18, 0.46, 0.6)
const MUD := Color(0.55, 0.4, 0.22)
const EARTH := Color(0.6, 0.45, 0.26)
const CLOUD := Color(0.45, 0.5, 0.6)

static var _cache := {}       # figure -> {"body": ArrayMesh, "part": ArrayMesh, "pivot": Vector2}
static var _v := PackedVector2Array()
static var _c := PackedColorArray()

var run = null


func active(ep_id: String) -> bool:
	return FIGURES.has(ep_id)


func is_hazard(ep_id: String) -> bool:
	return HAZARDS.has(FIGURES.get(ep_id, ""))


func _process(_delta: float) -> void:
	# a standing unit is not redrawn (unit.gd), so keep the boss's idle motion going at 30 Hz (15 under low effects)
	if run == null or (Engine.get_process_frames() & (3 if DrawKit.low else 1)) != 0:
		return
	var b = run.boss
	if b != null and is_instance_valid(b) and active(str(run.ep.get("id", ""))):
		b.queue_redraw()


## Draws around the unit's origin, about unit.tex_h tall (feet at +0.45 tex_h, where the ground shadow is).
## Sets its own transform (facing, squash) and leaves the identity transform behind.
func draw_boss(canvas: CanvasItem, unit) -> bool:
	if run == null:
		return false
	var fig: String = FIGURES.get(str(run.ep.get("id", "")), "")
	if fig == "":
		return false
	var m := figure(fig)
	var t := Time.get_ticks_msec() * 0.001
	var a: float = unit.fog_alpha
	var calm: bool = (unit.flash > 0.0 or unit.squash_t > 0.0) and Access.reduce_motion()
	var hurt: bool = unit.squash_t > 0.0 and not calm
	var light := DrawKit.flash_light(unit.flash, calm)
	var col := Color(light, light, light, a)
	var hazard := HAZARDS.has(fig)
	if absf(cos(unit.heading)) > 0.15:
		unit.face = -1.0 if cos(unit.heading) < 0.0 else 1.0
	var face: float = 1.0 if fig == "fort" else unit.face
	var s: float = unit.tex_h / 240.0
	var breathe := 0.0 if fig == "fort" else sin(t * 2.2) * 0.015
	var sq := Vector2(1.12, 0.9) if hurt else Vector2.ONE
	var size := Vector2(face * s * sq.x, s * sq.y * (1.0 + breathe))
	var at: Vector2 = Vector2.ZERO if canvas == unit else unit.position
	if hurt and fig != "fort":  # knocked back a little, away from the hero
		var hero: Variant = run.get("player")
		if hero is Node2D and is_instance_valid(hero):
			at += ((unit.position as Vector2) - (hero as Node2D).position).normalized() * RECOIL
	at.y += 110.0 * s * (1.0 - size.y / s)  # squash and breathing keep the feet on the ground
	var body := Transform2D(Vector2(size.x, 0), Vector2(0, size.y), at)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_mesh(m["body"], null, body, col)
	# the moving part: an arm and weapon, a paw, a bolt, a flag...
	var k := attack_amount(unit)
	var pivot: Vector2 = m["pivot"]
	var turn := 0.0
	var move := Vector2.ZERO
	if not hazard:
		turn = sin(t * 1.7) * 0.05 + k * 0.85
	elif fig == "tiger":
		turn = sin(t * 2.4) * 0.05 - k * 0.7
	elif fig == "fort":
		turn = sin(t * 4.0) * 0.07
	elif fig == "swarm" or fig == "whirlwind":
		move = Vector2(sin(t * 3.1) * 12.0, cos(t * 4.3) * 7.0) * (1.0 + absf(k))
	elif fig == "slide":
		turn = t * (1.5 + absf(k) * 3.0)
	else:
		move = Vector2(sin(t * 2.0) * 8.0, sin(t * 3.0) * 4.0 + maxf(k, 0.0) * 18.0)
	var local := Transform2D(turn, pivot + move) * Transform2D(0.0, -pivot)
	canvas.draw_mesh(m["part"], null, body * local, col)
	return true


## A figure without a unit (a commander running off the field after the fight). False when there is none.
func draw_still(canvas: CanvasItem, at: Vector2, tex_h: float, alpha: float) -> bool:
	var fig: String = FIGURES.get(str(run.ep.get("id", "")), "") if run != null else ""
	if fig == "":
		return false
	var m := figure(fig)
	var s := tex_h / 240.0
	var body := Transform2D(Vector2(s, 0), Vector2(0, s), at)
	var col := Color(1, 1, 1, alpha)
	canvas.draw_mesh(m["body"], null, body, col)
	canvas.draw_mesh(m["part"], null, body, col)
	return true


## -1 = drawing back for a blow, 1 = striking, 0 = idle. Read from the unit, so no state is kept here.
static func attack_amount(unit) -> float:
	if unit.charge_t > 0.0:
		return 1.0
	if unit.wind_t > 0.0:
		return -1.0
	if unit.shoot_rate <= 0.0:
		return 0.0
	var since: float = unit.shoot_rate - unit.shoot_cd
	if since >= 0.0 and since < 0.3:
		return 1.0 - since / 0.3
	if unit.shoot_cd > 0.0 and unit.shoot_cd < 0.4:
		return unit.shoot_cd / 0.4 - 1.0
	return 0.0


# ---- meshes ----

static func figure(fig: String) -> Dictionary:
	if _cache.has(fig):
		return _cache[fig]
	var pivot := Vector2.ZERO
	_begin()
	match fig:
		"tiger": _tiger_body()
		"water": _wave(WATER, PAPER)
		"flood": _flood_body()
		"storm": _cloud_body(CLOUD)
		"squall": _squall_body()
		"whirlwind": _whirl_body()
		"fort": _fort_body()
		"slide": _slide_body()
		"swarm": _swarm(0)
		_: _man_body(fig)
	var body := _end()
	_begin()
	match fig:
		"tiger":
			pivot = Vector2(40, 40)
			_paw()
		"water":
			pivot = Vector2(0, -60)
			_drops(Color(0.6, 0.82, 0.9))
		"flood":
			pivot = Vector2(0, 30)
			_logs()
		"storm", "squall":
			pivot = Vector2(0, 10)
			_bolt()
		"whirlwind":
			pivot = Vector2(0, 0)
			_debris()
		"fort":
			pivot = Vector2(28, -92)
			_flag()
		"slide":
			pivot = Vector2(62, 72)
			_boulder(pivot, 30.0)
		"swarm":
			_swarm(1)
		_:
			pivot = Vector2(34, -28)
			_man_arm(fig)
	var part := _end()
	_cache[fig] = {"body": body, "part": part, "pivot": pivot}
	return _cache[fig]


static func _begin() -> void:
	_v = PackedVector2Array()
	_c = PackedColorArray()


static func _end() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_COLOR] = _c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_v.push_back(a)
	_v.push_back(b)
	_v.push_back(c)
	for i in 3:
		_c.push_back(col)


## A filled polygon with a woodblock outline. p = flat [x, y, x, y, ...].
static func _poly(p: Array, col: Color, line := 3.0) -> void:
	var pts := PackedVector2Array()
	for i in range(0, p.size(), 2):
		pts.push_back(Vector2(p[i], p[i + 1]))
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		_tri(pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], col)
	if line > 0.0:
		for i in pts.size():
			_line(pts[i], pts[(i + 1) % pts.size()], line, INK)
		if line >= 4.0:  # round the joins of the bold outline
			for q in pts:
				for i in 8:
					_tri(q, q + Vector2.from_angle(TAU * i / 8.0) * line * 0.5, q + Vector2.from_angle(TAU * (i + 1) / 8.0) * line * 0.5, INK)


static func _line(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var d := (b - a).normalized() * w * 0.5
	var n := d.orthogonal()
	_tri(a - d + n, b + d + n, b + d - n, col)
	_tri(a - d + n, b + d - n, a - d - n, col)


static func _oval(x: float, y: float, rx: float, ry: float, col: Color, line := 3.0) -> void:
	var p := []
	for i in 16:
		var an := TAU * i / 16.0
		p.append(x + cos(an) * rx)
		p.append(y + sin(an) * ry)
	_poly(p, col, line)


# ---- commanders ----
# Rounded silhouettes under a thick ink line. The face is the same calm face for every army.

const BOLD := 4.5


static func _robe(fig: String) -> Color:
	match fig:
		"north": return Color(0.66, 0.2, 0.14)
		"yuan": return Color(0.2, 0.42, 0.55)
		"ming": return Color(0.73, 0.22, 0.14)
		"qing": return Color(0.18, 0.29, 0.52)
		"colonial": return Color(0.2, 0.27, 0.47)
		"warlord": return Color(0.2, 0.46, 0.29)
		_: return Color(0.46, 0.33, 0.22)


## A smooth closed shape through the control points (Catmull-Rom). p = flat [x, y, ...].
static func _blob(p: Array, col: Color, line := BOLD) -> void:
	var n := p.size() / 2
	var out := []
	for i in n:
		var a := _pt(p, (i + n - 1) % n)
		var b := _pt(p, i)
		var c := _pt(p, (i + 1) % n)
		var d := _pt(p, (i + 2) % n)
		for k in 4:
			var q := b.cubic_interpolate(c, a, d, k / 4.0)
			out.append(q.x)
			out.append(q.y)
	_poly(out, col, line)


static func _pt(p: Array, i: int) -> Vector2:
	return Vector2(p[i * 2], p[i * 2 + 1])


## An open ink or trim stroke with rounded ends.
static func _stroke(p: Array, w: float, col: Color) -> void:
	for i in p.size() / 2 - 1:
		_line(_pt(p, i), _pt(p, i + 1), w, col)


## A rod with an ink rim (shafts, straps).
static func _rod(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	_line(a, b, w + 5.0, INK)
	_line(a, b, w, col)


static func _man_body(fig: String) -> void:
	var robe := _robe(fig)
	var dark := robe.darkened(0.28)
	var trim := RED if fig == "bandit" else GOLD
	var armour := fig == "north" or fig == "warlord" or fig == "yuan" or fig == "ming"
	# cape behind the armoured commanders
	if armour:
		_blob([-30, -36, 0, -44, 30, -36, 44, 10, 56, 62, 62, 84, 34, 76, 0, 84, -36, 76, -70, 88, -60, 54, -46, 8], RED.darkened(0.12) if fig != "ming" and fig != "north" else INDIGO)
		_stroke([-42, 10, -54, 70], 3.0, INK)
	# legs: loose trousers, boots with turned-up toes
	for x in [-19.0, 19.0]:
		_blob([x - 13, 48, x + 13, 48, x + 15, 76, x + 8, 94, x - 8, 94, x - 15, 76], INK.lightened(0.2))
		_blob([x - 10, 88, x + 10, 88, x + 11, 100, x + 21, 103, x + 22, 110, x, 111, x - 11, 109], INK.lightened(0.07))
		_stroke([x - 9, 92, x + 10, 92], 4.0, trim)
	# back arm
	_blob([-26, -38, -44, -30, -55, -6, -54, 12, -40, 16, -34, -2, -24, -18], dark)
	_stroke([-55, 8, -39, 12], 6.0, trim)
	_oval(-47, 21, 9, 10, SKIN, 3.5)
	# long robe, hem band and folds
	var hem := 84.0 if fig == "qing" or fig == "yuan" or fig == "colonial" else 74.0
	if fig == "colonial":
		hem = 64.0
	_blob([-28, 12, 0, 10, 28, 12, 38, 44, 48, hem, 24, hem + 5, 0, hem + 2, -24, hem + 5, -48, hem, -38, 44], robe)
	_stroke([-43, hem - 5, -22, hem - 1, 0, hem - 4, 22, hem - 1, 43, hem - 5], 5.0, trim)
	_stroke([-22, 34, -30, hem - 8], 3.0, dark)
	_stroke([22, 34, 30, hem - 8], 3.0, dark)
	# torso
	_blob([-20, -44, 0, -40, 20, -44, 38, -32, 33, -4, 28, 22, 0, 26, -28, 22, -33, -4, -38, -32], robe)
	match fig:
		"north", "warlord", "ming", "yuan":
			var plate := STEEL.darkened(0.42)
			if fig == "warlord":
				plate = WOOD
			elif fig == "yuan":
				plate = WOOD.darkened(0.15)
			# cuirass, rows of rounded scales, shoulder guards
			_blob([-25, -32, 0, -28, 25, -32, 29, -4, 25, 18, 0, 22, -25, 18, -29, -4], plate, 3.5)
			for row in 3:
				var y := -18.0 + row * 13.0
				for i in 4 + row % 2:
					var x := -18.0 + i * 12.0 - (row % 2) * 6.0
					_stroke([x - 5, y - 2, x - 3, y + 3, x, y + 4.5, x + 3, y + 3, x + 5, y - 2], 2.0, GOLD)
			if fig == "ming":  # round mirror plate
				_oval(0, -10, 10, 10, STEEL, 3.0)
				_oval(0, -10, 3.5, 3.5, GOLD, 1.5)
			elif fig == "yuan":  # crossed coat collar
				_stroke([-20, -36, 0, -18, 16, 2], 8.0, PAPER)
			for s in [-1.0, 1.0]:
				_blob([s * 20, -42, s * 37, -44, s * 49, -30, s * 50, -16, s * 38, -20, s * 24, -26], plate.lightened(0.1))
				_stroke([s * 47, -24, s * 37, -30, s * 25, -34], 4.0, GOLD)
			# hanging skirt guards
			for s in [-1.0, 1.0]:
				_blob([s * 12, 28, s * 30, 28, s * 37, 52, s * 30, 62, s * 16, 56], plate, 3.5)
				_stroke([s * 16, 42, s * 33, 42], 2.5, GOLD)
				_stroke([s * 18, 51, s * 34, 51], 2.5, GOLD)
		"qing":  # surcoat over the long gown, round chest badge, court beads
			_blob([-26, -38, 0, -34, 26, -38, 32, -4, 34, 36, 0, 40, -34, 36, -32, -4], INK.lerp(robe, 0.45), 3.5)
			_oval(0, -8, 14, 14, GOLD, 3.0)
			_oval(0, -8, 7, 7, RED, 2.0)
			for i in 9:
				var an := PI * (i + 0.5) / 9.0
				_oval(cos(an) * 18.0, -34.0 + sin(an) * 24.0, 3.0, 3.0, WOOD.lightened(0.15), 1.5)
			_stroke([-28, 32, 0, 35, 28, 32], 4.0, GOLD)
		"colonial":  # buttoned tunic, epaulettes, cross belt
			_stroke([0, -34, 0, 20], 2.5, INK)
			_rod(Vector2(-26, -34), Vector2(24, 14), 6.0, PAPER)
			for y in [-26.0, -12.0, 2.0]:
				_oval(10, y, 3.5, 3.5, GOLD, 1.5)
			for s in [-1.0, 1.0]:
				_blob([s * 22, -42, s * 38, -40, s * 43, -30, s * 30, -31], GOLD, 3.0)
		_:  # cloth tunic with an open hide vest
			for s in [-1.0, 1.0]:
				_blob([s * 12, -40, s * 32, -33, s * 30, -4, s * 27, 20, s * 14, 22, s * 6, -8], WOOD.darkened(0.12), 3.5)
			_stroke([-14, -38, 2, -18, 14, -38], 5.0, PAPER.darkened(0.12))
	# sash, clasp and the front panel over the robe
	_blob([-31, 14, 0, 19, 31, 14, 32, 27, 0, 33, -32, 27], trim, 3.5)
	_blob([-9, 30, 9, 30, 12, 58, 0, 66, -12, 58], RED if fig != "bandit" else WOOD, 3.5)
	_stroke([-7, 52, 0, 57, 7, 52], 3.0, GOLD)
	_oval(0, 24, 9, 9, GOLD, 3.0)
	_oval(0, 24, 3.5, 3.5, RED, 1.5)
	# collar, then the head
	_blob([-17, -42, 0, -36, 17, -42, 14, -30, 0, -25, -14, -30], PAPER if fig != "bandit" else SKIN.darkened(0.12), 3.0)
	_face()
	_hat(fig)


static func _face() -> void:
	_blob([-22, -76, 2, -84, 26, -76, 28, -56, 18, -40, 4, -35, -10, -40, -22, -54], SKIN)
	_oval(-21, -58, 5, 7, SKIN, 3.0)
	for x in [-5.0, 15.0]:
		_blob([x - 6, -61, x, -65, x + 6, -61, x, -58], PAPER, 1.5)
		_oval(x + 1.0, -61, 2.8, 3.0, INK, 0.0)
		_stroke([x - 8, -68, x - 1, -71, x + 7, -69], 3.0, INK)
	_stroke([7, -60, 9, -52, 5, -51], 2.0, INK)
	_stroke([-4, -44, 1, -48, 7, -47, 13, -48, 18, -44], 3.0, INK)
	_stroke([3, -42, 11, -42], 2.5, RED.darkened(0.15))
	_blob([2, -39, 7, -38, 12, -39, 7, -29], INK.lightened(0.1), 1.5)


static func _hat(fig: String) -> void:
	match fig:
		"north", "warlord":  # round helmet, ear guards, flowing tassel
			var metal := STEEL.darkened(0.3) if fig == "north" else WOOD.darkened(0.1)
			_blob([1, -108, -14, -124, -36, -118, -46, -100, -28, -108, -14, -104, -2, -100], RED)
			_blob([-22, -74, -31, -66, -31, -46, -20, -40, -17, -58], metal)
			_blob([-26, -73, -23, -91, -9, -101, 3, -104, 17, -100, 29, -89, 31, -73, 3, -78], metal)
			_stroke([-24, -76, -10, -80, 4, -81, 18, -80, 30, -76], 6.0, GOLD)
			_rod(Vector2(3, -102), Vector2(3, -112), 4.0, GOLD)
			_oval(3, -86, 5, 6, RED, 2.0)
		"yuan":  # pointed cap, fur brim, fur flaps
			_blob([-23, -70, -35, -58, -34, -42, -24, -38, -17, -54], WOOD)
			_blob([-23, -80, -18, -94, -4, -101, 3, -116, 10, -101, 23, -94, 28, -80, 3, -84], STEEL.darkened(0.2))
			_blob([-31, -80, -14, -88, 4, -89, 22, -88, 36, -80, 34, -70, 4, -76, -28, -70], WOOD.darkened(0.2))
			for x in [-22.0, -9.0, 4.0, 17.0, 28.0]:
				_stroke([x, -83, x + 2, -76], 2.5, INK)
			_oval(3, -116, 4.5, 4.5, RED, 2.0)
		"ming":  # ridged helmet with a tall red-tasselled spike
			_blob([-22, -74, -34, -60, -34, -46, -22, -44, -17, -60], STEEL.darkened(0.15))
			_blob([-27, -74, -21, -93, -6, -101, 3, -104, 13, -101, 27, -93, 32, -74, 3, -80], STEEL)
			_stroke([3, -102, 3, -80], 3.0, INK)
			_stroke([-26, -77, -10, -82, 4, -83, 19, -82, 31, -77], 6.0, GOLD)
			_rod(Vector2(3, -102), Vector2(3, -124), 3.5, GOLD)
			_blob([3, -119, 12, -108, 15, -99, 3, -105, -9, -99, -6, -108], RED, 3.0)
		"qing":  # official's hat: upturned brim, red fringe, finial
			_blob([-26, -80, -16, -96, 3, -103, 22, -96, 32, -80, 3, -86], RED)
			for x in [-14.0, -5.0, 11.0, 20.0]:
				_stroke([3, -101, x, -85], 2.0, RED.darkened(0.35))
			_blob([-38, -90, -18, -83, 3, -85, 24, -83, 44, -90, 36, -73, 18, -70, 3, -74, -12, -70, -30, -73], INK.lightened(0.08))
			_rod(Vector2(3, -102), Vector2(3, -108), 5.0, GOLD)
			_oval(3, -113, 6, 7, GOLD, 3.0)
		"colonial":  # sun helmet
			_blob([-25, -76, -21, -93, -8, -101, 3, -103, 15, -101, 27, -93, 31, -76, 3, -80], PAPER)
			_blob([-40, -68, -24, -79, 3, -82, 30, -79, 48, -68, 26, -71, 3, -74, -20, -71], PAPER.darkened(0.14))
			_stroke([-24, -81, -8, -84, 3, -85, 14, -84, 30, -81], 5.0, WOOD)
			_oval(3, -105, 4, 3, GOLD, 2.0)
		_:  # bandit: knotted head cloth with two tails
			_blob([-22, -76, -40, -74, -52, -58, -38, -60, -22, -66], RED)
			_blob([-22, -72, -36, -58, -38, -42, -28, -52, -18, -62], RED.darkened(0.2))
			_blob([-25, -70, -24, -86, -10, -96, 6, -97, 21, -91, 30, -72, 18, -76, 4, -78, -12, -75], RED)
			_stroke([-22, -79, -6, -85, 10, -85, 27, -77], 3.0, RED.darkened(0.4))
			_oval(-24, -71, 7, 7, RED, 3.0)


static func _man_arm(fig: String) -> void:
	var robe := _robe(fig)
	match fig:
		"north", "warlord":  # long-handled blade with a tassel
			_rod(Vector2(62, 96), Vector2(62, -84), 7.0, WOOD)
			_blob([56, -86, 57, -106, 66, -124, 72, -112, 88, -108, 86, -92, 72, -82], STEEL)
			_stroke([63, -90, 63, -106, 66, -115], 2.5, PAPER)
			_blob([62, -82, 74, -68, 72, -56, 62, -66, 52, -56, 50, -68], RED, 3.0)
			_oval(62, -82, 8, 6, GOLD, 3.0)
		"colonial":  # officer's sabre
			_blob([58, -8, 66, -46, 76, -72, 90, -94, 82, -64, 68, -6], STEEL, 3.5)
			_rod(Vector2(56, 12), Vector2(62, -8), 6.0, INK.lightened(0.2))
			_stroke([50, -12, 72, -3, 72, 8, 60, 15], 4.0, GOLD)
		_:  # broad curved sabre with a ringed pommel
			_blob([57, -12, 62, -44, 72, -72, 86, -92, 100, -102, 94, -80, 90, -60, 82, -38, 72, -8], STEEL)
			_stroke([64, -18, 70, -46, 80, -72, 92, -90], 2.5, PAPER)
			_rod(Vector2(54, 16), Vector2(64, -8), 8.0, RED)
			_rod(Vector2(52, -13), Vector2(76, -5), 5.0, GOLD)
			_oval(52, 21, 6, 6, GOLD, 3.0)
	_blob([24, -40, 40, -38, 52, -22, 64, -8, 58, 8, 44, 6, 36, -10, 24, -22], robe.lightened(0.1))
	_stroke([64, -7, 49, 4], 7.0, RED if fig == "bandit" else GOLD)
	_oval(59, 3, 10, 10, SKIN, 3.5)
	for y in [-1.0, 4.0]:
		_stroke([57, y, 67, y - 2], 2.0, INK)


# ---- hazards ----

static func _tiger_body() -> void:
	var fur := Color(0.9, 0.55, 0.16)
	_poly([-70, 4, -100, -22, -96, -66, -82, -70, -84, -30, -62, -14], fur)  # tail
	for x in [-62.0, -36.0, 18.0]:
		_poly([x, 40, x + 22, 40, x + 20, 100, x + 28, 110, x - 2, 110], fur.darkened(0.15))
	_poly([-76, -6, -44, -26, 30, -22, 56, 6, 50, 52, 10, 60, -56, 54, -78, 30], fur)
	_poly([-48, 40, 30, 44, 8, 58, -40, 54], PAPER, 0.0)
	for x in [-52.0, -28.0, -4.0, 20.0]:
		_poly([x, -22, x + 12, -23, x + 4, 14], INK, 0.0)
	_oval(54, -20, 40, 36, fur)
	_poly([22, -44, 24, -68, 44, -52], fur)
	_poly([66, -54, 86, -68, 86, -40], fur)
	_oval(64, -4, 24, 16, PAPER)
	_oval(44, -28, 6, 5, GOLD, 2.0)
	_oval(72, -28, 6, 5, GOLD, 2.0)
	_oval(44, -28, 2, 4, INK, 0.0)
	_oval(72, -28, 2, 4, INK, 0.0)
	_poly([58, -14, 72, -14, 65, -6], INK, 0.0)
	_line(Vector2(65, -8), Vector2(56, 4), 3.0, INK)
	_line(Vector2(65, -8), Vector2(76, 4), 3.0, INK)
	for y in [-50.0, -42.0]:
		_line(Vector2(48, y), Vector2(66, y), 4.0, INK)


static func _paw() -> void:
	var fur := Color(0.9, 0.55, 0.16)
	_poly([28, 30, 54, 34, 60, 96, 76, 106, 72, 112, 40, 112, 38, 90], fur)
	for x in [52.0, 60.0, 68.0]:
		_line(Vector2(x, 104), Vector2(x + 2, 112), 3.0, INK)
	_line(Vector2(36, 58), Vector2(52, 62), 5.0, INK)
	_line(Vector2(40, 76), Vector2(54, 80), 5.0, INK)


## A rearing wave with curled foam crests, in the manner of woodblock water.
static func _wave(water: Color, foam: Color) -> void:
	_poly([-104, 108, -92, 40, -70, -20, -30, -74, 20, -92, 62, -76, 82, -44, 58, -52, 40, -38, 54, -8, 92, 4, 106, 108], water)
	for i in 3:
		var y := 30.0 + i * 26.0
		for x in [-70.0, -20.0, 30.0]:
			var dx: float = x + i * 9.0
			_line(Vector2(dx, y), Vector2(dx + 18, y - 12), 4.0, foam)
			_line(Vector2(dx + 18, y - 12), Vector2(dx + 36, y), 4.0, foam)
	for p in [Vector2(20, -90), Vector2(48, -82), Vector2(70, -66), Vector2(-10, -84), Vector2(-40, -62)]:
		_oval(p.x, p.y, 13, 11, foam)
		_oval(p.x + 3, p.y + 2, 5, 4, water, 0.0)


static func _drops(col: Color) -> void:
	for p in [Vector2(82, -90), Vector2(100, -56), Vector2(-62, -92), Vector2(-88, -52), Vector2(8, -116)]:
		_poly([p.x, p.y - 13, p.x + 8, p.y + 3, p.x, p.y + 9, p.x - 8, p.y + 3], col)


static func _flood_body() -> void:
	for x in [-84.0, 60.0]:  # trees behind the water
		_line(Vector2(x, 40), Vector2(x, -40), 9.0, WOOD)
		_poly([x - 30, -30, x, -96, x + 30, -30], GREEN)
	_wave(MUD, Color(0.85, 0.74, 0.52))


static func _logs() -> void:
	for p in [Vector2(-52, 34), Vector2(44, 62), Vector2(-10, 90)]:
		_poly([p.x - 34, p.y - 8, p.x + 30, p.y - 14, p.x + 34, p.y + 4, p.x - 30, p.y + 10], WOOD)
		_oval(p.x + 32, p.y - 5, 6, 9, EARTH)


static func _cloud_body(col: Color) -> void:
	_oval(-52, -34, 44, 34, col)
	_oval(48, -36, 46, 34, col)
	_oval(-8, -62, 50, 44, col.lightened(0.08))
	_oval(0, -24, 72, 34, col)
	# wind scrolls and brows: the storm as a force, drawn the folk way
	_line(Vector2(-36, -48), Vector2(-10, -38), 6.0, INK)
	_line(Vector2(38, -48), Vector2(12, -38), 6.0, INK)
	_oval(-20, -30, 6, 6, PAPER)
	_oval(22, -30, 6, 6, PAPER)
	for y in [34.0, 62.0, 90.0]:
		for x in [-76.0, -48.0, 46.0, 74.0]:
			_line(Vector2(x + (y - 62.0) * -0.2, y), Vector2(x - 8 + (y - 62.0) * -0.2, y + 18), 4.0, WATER.lightened(0.2))


static func _squall_body() -> void:
	_poly([66, -118, 88, -112, 98, -92, 92, -72, 86, -90, 78, -102], GOLD)  # night moon
	_cloud_body(CLOUD.darkened(0.35))


static func _bolt() -> void:
	_poly([-4, 2, 26, 2, 8, 42, 30, 42, -18, 110, -2, 60, -22, 60], GOLD)


static func _whirl_body() -> void:
	for i in 7:
		var w := 96.0 - i * 12.0
		var y := -80.0 + i * 30.0
		_oval(sin(i * 1.7) * 12.0, y, w, 17, CLOUD.lightened(0.06 * (i % 3)))
		_line(Vector2(sin(i * 1.7) * 12.0 - w * 0.6, y + 2), Vector2(sin(i * 1.7) * 12.0 + w * 0.3, y + 6), 3.0, PAPER)


static func _debris() -> void:
	for p in [Vector2(-96, -40), Vector2(88, -10), Vector2(-64, 42), Vector2(60, 66), Vector2(20, -108)]:
		_poly([p.x - 9, p.y, p.x, p.y - 6, p.x + 10, p.y + 1, p.x, p.y + 6], GREEN)


static func _fort_body() -> void:
	_poly([-112, 110, -82, 56, -40, 32, 46, 30, 88, 58, 114, 110], EARTH)  # hill
	_poly([-58, 36, -52, -16, 56, -16, 62, 36], STEEL.darkened(0.3))        # blockhouse
	_poly([-66, -16, -44, -40, 50, -40, 70, -16], STEEL.darkened(0.45))
	for x in [-36.0, 14.0]:
		_poly([x, 2, x + 24, 2, x + 24, 13, x, 13], INK)
	for i in 8:
		_oval(-77.0 + i * 22.0, 44, 13, 9, PAPER.darkened(0.25))
	for i in 7:
		_oval(-66.0 + i * 22.0, 30, 12, 8, PAPER.darkened(0.18))
	for x in [-100.0, -76.0, 76.0, 100.0]:  # wire posts
		_line(Vector2(x, 108), Vector2(x, 80), 5.0, WOOD)
	_line(Vector2(-104, 86), Vector2(-70, 96), 2.0, INK)
	_line(Vector2(70, 96), Vector2(104, 86), 2.0, INK)
	_line(Vector2(28, -40), Vector2(28, -114), 5.0, WOOD)


## A plain war pennant: deliberately no national emblem.
static func _flag() -> void:
	_poly([30, -112, 80, -102, 68, -92, 80, -80, 30, -74], Color(0.3, 0.32, 0.36))


static func _slide_body() -> void:
	_poly([-112, 110, -84, -10, -40, -92, -14, -70, 6, -106, 40, -52, 30, -30, 60, 20, 112, 110], EARTH)
	_poly([-40, -80, -10, -30, -28, 0, 12, 46, -6, 110, 52, 110, 34, 40, 4, 6, 18, -34, -12, -62], MUD.darkened(0.2))
	for p in [Vector2(-56, 78), Vector2(-26, 92), Vector2(20, 22), Vector2(-8, -20)]:
		_boulder(p, 17.0)
	for x in [-74.0, 58.0]:
		_line(Vector2(x, 20), Vector2(x + 24, -14), 7.0, WOOD)
		_oval(x + 28, -20, 14, 12, GREEN)


static func _boulder(p: Vector2, r: float) -> void:
	_poly([p.x - r, p.y, p.x - r * 0.6, p.y - r * 0.8, p.x + r * 0.4, p.y - r, p.x + r, p.y - r * 0.1, p.x + r * 0.6, p.y + r * 0.8, p.x - r * 0.5, p.y + r * 0.9], STEEL.darkened(0.25))
	_line(p + Vector2(-r * 0.4, -r * 0.2), p + Vector2(r * 0.3, r * 0.2), 3.0, INK)


## Half of a cloud of crop pests; the two halves move against each other.
static func _swarm(half: int) -> void:
	for i in range(half, 22, 2):
		var an := i * 2.39996  # golden angle: an even, fixed scatter
		var d := 18.0 + 82.0 * sqrt(i / 22.0)
		var p := Vector2(cos(an) * d, sin(an) * d * 0.85)
		_oval(p.x - 9, p.y - 9, 10, 6, PAPER, 2.0)
		_oval(p.x + 7, p.y - 11, 10, 6, PAPER, 2.0)
		_oval(p.x, p.y, 15, 9, GREEN.darkened(0.15) if i % 4 < 2 else MUD, 2.5)
		_oval(p.x + 12, p.y - 1, 6, 6, INK, 0.0)
		for k in 3:
			_line(Vector2(p.x - 8 + k * 7, p.y + 7), Vector2(p.x - 11 + k * 7, p.y + 15), 2.0, INK)
