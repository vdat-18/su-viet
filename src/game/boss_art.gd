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
	# a standing unit is not redrawn (unit.gd), so keep the boss's idle motion going at 30 Hz
	if run == null or (Engine.get_process_frames() & 1) != 0:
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
	var light: float = 1.0 + maf(unit.flash)
	var col := Color(light, light, light, a)
	var hazard := HAZARDS.has(fig)
	if absf(cos(unit.heading)) > 0.15:
		unit.face = -1.0 if cos(unit.heading) < 0.0 else 1.0
	var face: float = 1.0 if fig == "fort" else unit.face
	var s: float = unit.tex_h / 240.0
	var breathe := 0.0 if fig == "fort" else sin(t * 2.2) * 0.015
	var sq := Vector2(1.12, 0.9) if unit.squash_t > 0.0 else Vector2.ONE
	var size := Vector2(face * s * sq.x, s * sq.y * (1.0 + breathe))
	var at: Vector2 = Vector2.ZERO if canvas == unit else unit.position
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


static func maf(flash: float) -> float:
	return clampf(flash, 0.0, 1.0) * 0.9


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

static func _robe(fig: String) -> Color:
	match fig:
		"north": return Color(0.55, 0.2, 0.16)
		"yuan": return Color(0.25, 0.4, 0.52)
		"ming": return Color(0.66, 0.2, 0.15)
		"qing": return INDIGO
		"colonial": return Color(0.22, 0.28, 0.45)
		"warlord": return GREEN
		_: return Color(0.36, 0.3, 0.24)


static func _man_body(fig: String) -> void:
	var robe := _robe(fig)
	# legs and boots
	_poly([-30, 50, -8, 50, -12, 104, -32, 104], INK.lightened(0.18))
	_poly([8, 50, 30, 50, 34, 104, 14, 104], INK.lightened(0.18))
	_poly([-36, 96, -8, 96, -4, 110, -38, 110], WOOD)
	_poly([12, 96, 36, 96, 46, 110, 12, 110], WOOD)
	# back arm, torso, skirt
	_poly([-34, -34, -52, 10, -40, 18, -24, -18], robe.darkened(0.25))
	_oval(-46, 16, 9, 9, SKIN)
	_poly([-36, -40, 36, -40, 30, 22, -30, 22], robe)
	var hem := 80.0 if fig == "qing" or fig == "yuan" else 66.0
	_poly([-30, 22, 30, 22, 44, hem, -44, hem], robe.darkened(0.12))
	_poly([-31, 16, 31, 16, 30, 30, -30, 30], GOLD if fig != "bandit" else RED)
	match fig:
		"north", "warlord":  # rows of lamellar armour
			for y in [-28.0, -14.0, 0.0]:
				_line(Vector2(-27, y), Vector2(27, y), 4.0, GOLD)
			_oval(-34, -34, 16, 11, STEEL.darkened(0.2))
			_oval(34, -34, 16, 11, STEEL.darkened(0.2))
		"yuan":  # crossed coat collar
			_line(Vector2(-18, -38), Vector2(20, 14), 7.0, PAPER)
		"ming":  # studded coat
			for y in [-26.0, -6.0, 46.0]:
				for x in [-18.0, 0.0, 18.0]:
					_oval(x, y, 4, 4, GOLD, 0.0)
		"qing":  # chest badge
			_poly([-14, -26, 14, -26, 14, 2, -14, 2], GOLD)
			_oval(0, -12, 7, 7, RED, 2.0)
		"colonial":  # buttons and cross belt
			_line(Vector2(-30, -36), Vector2(24, 18), 6.0, PAPER)
			for y in [-24.0, -8.0, 6.0]:
				_oval(8, y, 3.5, 3.5, GOLD, 0.0)
		"bandit":
			_line(Vector2(-22, -38), Vector2(18, 16), 5.0, WOOD)
	# head
	_oval(2, -62, 22, 23, SKIN)
	_oval(8, -64, 2.5, 3.0, INK, 0.0)
	_oval(18, -64, 2.5, 3.0, INK, 0.0)
	_line(Vector2(6, -52), Vector2(17, -52), 2.5, INK)
	_hat(fig)


static func _hat(fig: String) -> void:
	match fig:
		"north", "warlord":
			_poly([-24, -72, -18, -92, 2, -100, 22, -92, 28, -72], STEEL.darkened(0.25))
			_poly([-26, -72, -18, -72, -20, -46, -30, -48], STEEL.darkened(0.25))
			_poly([0, -100, -20, -122, -2, -116, 8, -100], RED)
		"yuan":
			_poly([-22, -76, -12, -94, 2, -104, 16, -94, 26, -76], STEEL.darkened(0.15))
			_poly([-28, -82, 30, -82, 30, -70, -28, -70], WOOD.darkened(0.2))
			_poly([-28, -70, -16, -70, -20, -42, -32, -46], WOOD)
		"ming":
			_poly([-28, -74, -16, -94, 2, -100, 20, -94, 32, -74], STEEL)
			_line(Vector2(2, -100), Vector2(2, -118), 4.0, INK)
			_oval(2, -112, 6, 6, RED)
		"qing":
			_poly([-36, -76, 2, -108, 40, -76], Color(0.16, 0.14, 0.14))
			_poly([-10, -98, -24, -84, -4, -94, 8, -84, 14, -98], RED)
			_oval(2, -110, 5, 6, GOLD)
		"colonial":
			_poly([-22, -74, -18, -94, 2, -102, 22, -94, 26, -74], PAPER)
			_poly([-34, -76, 38, -76, 44, -68, -38, -68], PAPER.darkened(0.12))
		_:  # bandit: head cloth with a tail
			_poly([-24, -68, -18, -86, 2, -90, 22, -84, 26, -70], RED)
			_poly([-22, -74, -44, -60, -36, -54, -20, -64], RED)


static func _man_arm(fig: String) -> void:
	var robe := _robe(fig)
	match fig:
		"north", "warlord":  # long-handled blade
			_line(Vector2(62, 92), Vector2(62, -86), 8.0, WOOD)
			_poly([56, -82, 62, -122, 84, -106, 80, -88, 68, -80], STEEL)
			_oval(62, -78, 8, 6, RED)
		"colonial":  # officer's sabre
			_line(Vector2(56, 4), Vector2(86, -84), 7.0, STEEL)
			_line(Vector2(48, -4), Vector2(68, 6), 6.0, GOLD)
		"bandit":
			_line(Vector2(52, 14), Vector2(62, -8), 9.0, WOOD)
			_poly([56, -10, 68, -74, 86, -68, 70, -6], STEEL)
		_:  # curved sabre
			_line(Vector2(52, 14), Vector2(62, -8), 9.0, WOOD)
			_poly([58, -10, 66, -54, 80, -86, 94, -98, 84, -62, 70, -6], STEEL)
			_line(Vector2(50, -12), Vector2(74, -2), 6.0, GOLD)
	_poly([26, -38, 46, -34, 62, -4, 50, 6], robe.lightened(0.08))
	_oval(58, 2, 10, 10, SKIN)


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
