extends MeshInstance3D
## The ground of a battle: banks that the tide climbs, or a flat field (what is on a field: world/field.gd). `scene` (the
## battle's own file) says on which side the sea lies, the light, what grows on the banks. Shape from the numbers of the rules
## (run._bank_top / _bank_bot), so the water's edge on the picture is where a boat really stops.
##   settle(...) takes over what stands there;  step(...) moves the people and the hour of the day, every frame.
##   setup(run) builds it;  height(px) = metres above y = 0 at a battle position;  set_level(y) moves the wet edge.

const Coords := preload("res://src/view3d/coords.gd")
const Batch := preload("res://src/view3d/batch.gd")
const Models := preload("res://src/view3d/models.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Paint := preload("res://src/view3d/paint.gd")
const SHADER := preload("res://src/view3d/shaders/land.gdshader")
const OUT := 620.0        # battle pixels painted past the edges of the map
const SLOPE := 0.08       # metres a bank rises per pixel
const CREST := 3.1        # where the slope turns into the flat top
const BED := -3.6
# rows across one bank, in pixels from the line where the ground is at y = 0 (minus = inland)
const ROWS: Array[float] = [-1100.0, -330.0, -190.0, -110.0, -70.0, -CREST / SLOPE, -26.0, -13.0, 0.0, 13.0, 26.0, -BED / SLOPE]

var tide := false
var flat := false
var size := Vector2(1280, 720)
var mat: ShaderMaterial
var home := true          # Bạch Đằng 938: its own river mouth, camp, village and hours
var sea := 1.0            # the river opens to the east 1, to the west -1, nowhere 0
var open_north := false   # scene.water.open = "north"
var scene := {}
var want_day := Color.WHITE   # the light to go to; a rule may change it at any time (night at Dạ Trạch), it blends slowly


func setup(run) -> void:
	home = str(run.ep.get("id", "")) == "ep11_bachdang938"
	var v := get_parent()
	if v != null and v.get("scene") is Dictionary:
		scene = v.scene
	if not home:
		sea = {"east": 1.0, "west": -1.0}.get(str(scene.get("water", {}).get("sea", "none")), 0.0)
		open_north = str(scene.get("water", {}).get("open", "")) == "north"
		want_day = light_of(str(scene.get("ground", {}).get("day", "#fffaf0")))
		_day = want_day
	tide = run.tide_mode
	flat = run.land
	size = Vector2(run.WW, run.WH)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("brush", Paint.sheet())
	mat.set_shader_parameter("east", size.x * Coords.M + (20.0 if sea > 0.0 else 400.0))
	if not home:
		for key: String in ["grass", "grass2", "earth", "mist", "mud"]:
			if scene.get("ground", {}).has(key):
				mat.set_shader_parameter(key, Paint.mixed(key, Color(str(scene["ground"][key]))))
	if flat:
		mat.set_shader_parameter("turf", -1.0)
	mesh = _sheet(func(p: Vector2) -> Vector3: return Coords.to3(p, height(p)), Callable())
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A light of the hour from a colour in a scene file: full strength, whatever its brightness; dark ones stay dark.
static func light_of(hex: String) -> Color:
	var c := Color(hex)
	return Color(c.r, c.g, c.b) * lerpf(1.0, 1.06, smoothstep(0.6, 1.0, c.v))


func set_level(y: float) -> void:
	if not flat:
		mat.set_shader_parameter("level", y)


## The pixel row where the north / south bank is at y = 0. Same waves as the 2D banks (run._draw_banks).
func north(x: float) -> float:
	if open_north:       # no bank there: the sea goes on to the horizon (ep22)
		return -1400.0
	return (108.0 if tide else 82.0) - _mouth(x) + sin(x * 0.02 + 1.0) * 8.0 + sin(x * 0.05) * 4.0


func south(x: float) -> float:
	return (612.0 if tide else 638.0 + size.y - 720.0) + _mouth(x) - sin(x * 0.021) * 8.0 - sin(x * 0.047 + 2.0) * 4.0


## Past the right end of the map the banks draw apart: there the river meets the sea.
func _mouth(x: float) -> float:
	var past := x - size.x if sea > 0.0 else -x
	return pow(maxf(0.0, past - 260.0), 1.25) * 0.05 * absf(sea)


func height(p: Vector2) -> float:
	if flat:
		return _rise(p)
	var inland := maxf(north(p.x) - p.y, p.y - south(p.x))
	var h := maxf(inland * SLOPE, BED)
	if h > CREST:   # the flat top still rises a little
		h = CREST + (inland * SLOPE - CREST) * 0.05
	return h


## Round a field the land rises out of the picture, so that the battle lies in a hollow: nothing within 9 m of the map, where
## somebody may walk; low on the south side, or it would hide who stands behind it.
func _rise(p: Vector2) -> float:
	var out := Vector2(maxf(-p.x, p.x - size.x), maxf(-p.y, p.y - size.y)).max(Vector2.ZERO).length() * Coords.M - 9.0
	if out <= 0.0:
		return 0.0
	var k := smoothstep(0.0, 46.0, out)
	return k * (5.5 + 2.2 * sin(p.x * 0.011 + 1.0) + 1.4 * sin(p.y * 0.013 + p.x * 0.004)) * (0.3 if p.y > size.y else 1.0)


## A sheet over the whole scene whose rows follow the banks. `at` (pixel -> world point), `under` (pixel -> UV2.x) optional.
## world/water.gd uses it too, so that both have their corners in the same places.
func _sheet(at: Callable, under: Callable) -> ArrayMesh:
	var xs := PackedFloat32Array([-1500.0, -900.0])
	for i in int((size.x + OUT * 2.0) / 40.0) + 1:
		xs.append(-OUT + i * 40.0)
	for far: float in [730.0, 860.0, 1020.0, 1200.0]:   # out to the sea
		xs.append(size.x + far)
	var cols := xs.size()
	var rows := ROWS.size() * 2 if not flat else 46
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	for j in rows:
		for i in cols:
			var x := xs[i]
			var y: float
			if flat:
				y = lerpf(-OUT, 0.0, j / 17.0) if j < 17 else (size.y * (j - 17) / 11.0 if j < 29 else size.y + OUT * (j - 28) / 17.0)
			elif j < ROWS.size():
				y = north(x) + ROWS[j]
			else:
				y = south(x) - ROWS[rows - 1 - j]
			var p := Vector2(x, y)
			v.append(at.call(p))
			if flat:   # its slope, for a round light (land.gdshader)
				w.append(Vector2(_rise(p + Vector2(10, 0)) - _rise(p - Vector2(10, 0)), _rise(p + Vector2(0, 10)) - _rise(p - Vector2(0, 10))) * 0.5)
			if under.is_valid():
				u.append(Vector2(under.call(p), 0.0))
	var t := PackedInt32Array()
	for j in rows - 1:
		for i in cols - 1:
			var a := j * cols + i
			t.append_array([a, a + 1, a + cols + 1, a, a + cols + 1, a + cols])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	if not u.is_empty():
		arr[Mesh.ARRAY_TEX_UV2] = u
	if flat:
		arr[Mesh.ARRAY_TEX_UV] = w
	arr[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ---------------------------------------------------------------- what stands on it

## [[model, variant, world transform, tint, haze 0..1, extra?], ...]. Seeded, the same every time. `extra` ones are left
## out with "lighter effects". Layers from back to front: limestone in the haze on the left (west, as at Tràng Kênh) and
## low woods on the right; command post and village; a belt of mangrove with gaps; on the near bank only low, dark crowns.
## Nothing tall on the south side near the water: it would hide the fight behind it.
func props() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 938
	if flat:
		return out           # world/field.gd plants a field
	if not home:
		return _banks(rng)
	var w := size.x
	# the rocks: a headland with its foot in the water at the left end, then towers that step back and fade
	for q: Array in [[0, -165.0, -6.0, 1.0, 0.5, 0.0], [1, -40.0, 62.0, 1.0, -0.3, 0.06], [0, 120.0, 118.0, 0.95, 2.6, 0.12], [1, 265.0, 140.0, 0.9, 0.2, 0.18],
			[0, -330.0, 90.0, 1.3, 1.2, 0.16], [0, 405.0, 200.0, 0.9, 0.9, 0.3], [1, 620.0, 215.0, 1.0, 0.1, 0.38], [0, 850.0, 245.0, 0.8, 2.2, 0.45]]:
		_add(out, "hill", q[0], Vector2(q[1], north(q[1]) - q[2]), q[3], q[4], 1.0, q[5], q[5] > 0.2)
	# the command post: the drum where everybody hears it, two banners, a shelter
	_add(out, "drum_flag", 0, Vector2(CAMP, north(CAMP) - 46.0), 1.7, 0.0)
	_add(out, "drum_flag", 2, Vector2(CAMP - 58.0, north(CAMP - 58.0) - 44.0), 1.15, 0.12)
	_add(out, "drum_flag", 2, Vector2(CAMP + 62.0, north(CAMP + 62.0) - 50.0), 1.05, -0.1)
	_add(out, "house", 1, Vector2(CAMP - 105.0, north(CAMP - 105.0) - 74.0), 1.15, 0.1)
	_add(out, "house", 1, Vector2(CAMP + 118.0, north(CAMP + 118.0) - 82.0), 1.05, -0.12)
	pile.clear()
	for i in 5:
		var p := Vector2(CAMP - 20.0 + (i % 3) * 9.0 + (i / 3) * 4.0, north(CAMP) - 72.0)
		var x := Transform3D(Basis(Vector3.UP, 1.45 + 0.05 * i) * Basis(Vector3.RIGHT, PI * 0.5), Coords.to3(p, height(p) + 0.4 + 0.7 * (i / 3)))
		pile.append(x)
	# the village
	for q: Array in [[0.0, 84.0, 1.05, 0.18], [92.0, 66.0, 1.15, -0.1], [188.0, 92.0, 1.0, 0.22], [318.0, 74.0, 1.1, -0.2]]:
		var hx: float = VILLAGE + q[0]
		_add(out, "house", 0, Vector2(hx, north(hx) - q[1]), q[2], q[3], 1.0, 0.0, q[0] > 300.0)
	for q: Array in [[-50.0, 72.0, 1.0], [45.0, 108.0, 1.15], [142.0, 62.0, 0.95], [262.0, 84.0, 1.1]]:
		var ax: float = VILLAGE + q[0]
		_add(out, "tree", 1, Vector2(ax, north(ax) - q[1]), q[2], q[0], 1.0, 0.0, q[0] > 200.0)
	for q: Array in [[-88.0, 96.0, 1.0], [235.0, 112.0, 1.1]]:
		var bx: float = VILLAGE + q[0]
		_add(out, "tree", 2, Vector2(bx, north(bx) - q[1]), q[2], q[0], 1.0, 0.0, false)
	# woods behind, closing the gaps; thicker and mistier towards the sea
	var x := -420.0
	while x < w + 480.0:
		var deep := rng.randf_range(112, 190)
		if x > 330.0 or rng.randf() < 0.4:
			_add(out, "tree", 0, Vector2(x, north(x) - deep), rng.randf_range(0.85, 1.25), rng.randf() * TAU, rng.randf_range(0.86, 1.04), clampf((deep - 100.0) / 500.0 + (x - w) * 0.0003, 0.04, 0.3), rng.randf() < 0.45)
		x += rng.randf_range(46, 78)
	for i in 14:   # tree lines in the mist: only the opening sees them
		x = 420.0 + i * 88.0 + rng.randf_range(-30, 30)
		_add(out, "tree", 0, Vector2(x, north(x) - rng.randf_range(280, 480)), rng.randf_range(1.1, 1.7), rng.randf() * TAU, 1.0, rng.randf_range(0.42, 0.6), true)
	# mangrove along the water, in clumps of three to six; open at the command post and at the landing of the village
	x = -90.0
	while x < w + 480.0:
		var open := absf(x - CAMP) < 92.0 or absf(x - VILLAGE - 92.0) < 60.0 or rng.randf() < 0.13
		if not open:
			var off := rng.randf_range(3.0, 30.0)
			_add(out, "mangrove", 0 if rng.randf() < 0.62 else 2, Vector2(x, north(x) - off), rng.randf_range(0.62, 1.12), rng.randf_range(-0.6, 0.6), rng.randf_range(0.86, 1.08), clampf((x - w * 0.8) * 0.0003, 0.0, 0.2), rng.randf() < 0.4)
			if rng.randf() < 0.4:   # a second one behind it, so that the belt is a wood and not a string of beads
				_add(out, "mangrove", 0, Vector2(x + rng.randf_range(8, 24), north(x) - off - rng.randf_range(20, 34)), rng.randf_range(0.8, 1.2), rng.randf_range(-0.6, 0.6), rng.randf_range(0.8, 0.94), 0.0, true)
		elif absf(x - CAMP - 4.0) > 30.0 and rng.randf() < 0.75:
			_add(out, "mangrove", 1, Vector2(x + rng.randf_range(-12, 12), north(x) - rng.randf_range(8, 24)), rng.randf_range(0.8, 1.1), rng.randf() * TAU, 1.0, 0.0, rng.randf() < 0.3)
		x += rng.randf_range(20, 62)
	# inland of the near bank, where only the lowest edge of the picture comes: crowns that it cuts off, a few roofs
	x = -380.0
	while x < w + 480.0:
		var back := rng.randf_range(118, 205)
		var what := rng.randf()
		if absf(x - 820.0) > 130.0:
			_add(out, "tree", 0 if what < 0.72 else 2, Vector2(x, south(x) + back), rng.randf_range(0.75, 1.0), rng.randf() * TAU, rng.randf_range(0.76, 0.88), 0.0, rng.randf() < 0.55)
		x += rng.randf_range(52, 96)
	for q: Array in [[760.0, 150.0, 0, 3.0], [868.0, 132.0, 0, 3.3], [815.0, 92.0, 1, 2.9]]:
		_add(out, "house", q[2], Vector2(q[0], south(q[0]) + q[1]), 1.0, q[3], 0.88, 0.0, q[0] < 800.0)
	# the near bank frames the picture: darker, low, and always behind the line where a boat can lie
	x = -420.0
	while x < w + 480.0:
		if sin(x * 0.011 + 0.6) > -0.45:
			var off := rng.randf_range(26.0, 46.0)
			_add(out, "mangrove", 0 if rng.randf() < 0.6 else 2, Vector2(x, south(x) + off), rng.randf_range(0.56, 0.92), rng.randf_range(-0.6, 0.6), rng.randf_range(0.72, 0.88), 0.0, rng.randf() < 0.45)
			if rng.randf() < 0.35:
				_add(out, "mangrove", 2, Vector2(x + rng.randf_range(8, 24), south(x) + off + rng.randf_range(14, 26)), rng.randf_range(0.6, 0.95), rng.randf_range(-0.6, 0.6), rng.randf_range(0.7, 0.82), 0.0, true)
		elif rng.randf() < 0.8:
			_add(out, "mangrove", 1, Vector2(x, south(x) + rng.randf_range(10, 24)), rng.randf_range(0.7, 0.95), rng.randf() * TAU, 0.9, 0.0, rng.randf() < 0.4)
		x += rng.randf_range(22, 66)
	return out


## Any other river: what scene.border names, thick on the far bank, low on the near one. Landmarks come from scene.props.
func _banks(rng: RandomNumberGenerator) -> Array:
	var out := []
	var border = scene.get("border", {})
	if border is String:
		return out
	rng.seed = hash(str(scene.get("note", "")) + str(size))
	var far: Array = border.get("north", ["tree/0", "tree/2", "tree/0", "mangrove/2"])
	var near: Array = border.get("south", ["mangrove/1", "mangrove/2"])
	var every := float(border.get("every", 58.0))
	for row in 0 if open_north else 3:
		var x := -420.0
		while x < size.x + 420.0:
			var key := str(far[rng.randi() % far.size()])
			var deep := 30.0 + row * 62.0 + rng.randf_range(0, 34)
			if row > 0 or rng.randf() < 0.7:
				_add(out, key.get_slice("/", 0), int(key.get_slice("/", 1)), Vector2(x, north(x) - deep), rng.randf_range(0.8, 1.2), rng.randf() * TAU, rng.randf_range(0.86, 1.04), 0.11 * row, rng.randf() < 0.4)
			x += every * rng.randf_range(0.7, 1.3) * (1.0 + 0.25 * row)
	var x := -400.0
	while x < size.x + 400.0:
		var key := str(near[rng.randi() % near.size()])
		_add(out, key.get_slice("/", 0), int(key.get_slice("/", 1)), Vector2(x, south(x) + rng.randf_range(18, 44)), rng.randf_range(0.6, 0.95), rng.randf() * TAU, rng.randf_range(0.74, 0.9), 0.0, rng.randf() < 0.4)
		x += every * rng.randf_range(0.6, 1.3)
	return out


func _add(out: Array, id: String, variant: int, p: Vector2, s := 1.0, turn := 0.0, tint := 1.0, haze := 0.0, extra := false) -> void:
	var y := -0.4 if id == "hill" and height(p) < 1.0 else height(p)
	# far things get a thinner ink line too (the tint's alpha)
	out.append([id, variant, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), Coords.to3(p, y)), Color(tint, tint, tint, 1.0 - haze), haze, extra])


# ---------------------------------------------------------------- what lives on it

const CAMP := 365.0       # where the drum stands, pixels along the north bank
const VILLAGE := 690.0
const PEOPLE := 1.6       # as large as the crews of the boats, or nobody would see them
const MORNING := Color(1.03, 0.985, 0.90)
const NOON := Color(1.0, 1.0, 1.0)
const GOLD := Color(1.10, 0.955, 0.74)

var still: Array = []    # the batches of what stands there
var pile: Array[Transform3D] = []   # stakes that wait for their turn by the drum: view3d draws them with the planted ones
var _folk: Batch          # people on the bank
var _drummer: Batch
var _birds: Batch
var _sky: Batch           # the sea and the sun: only the opening looks that far
var _lit: Array = []      # materials that take the light of the hour
var _day := MORNING
var _clock := 0.0


## `batches` = what view3d planted from props(), the essentials first in each (Batch.least).
func settle(batches: Array, water: ShaderMaterial) -> void:
	still = batches
	_lit = [mat, MeshKit.material()]
	if water != null:
		_lit.append(water)
	_shine(_day)
	if not home:
		return
	_sky = Batch.new(Models.mesh("sky"), 1)
	add_child(_sky)
	_sky.add(Transform3D(Basis(), Coords.to3(Vector2(size.x, size.y * 0.5))))
	_sky.flush()
	_folk = Batch.new(Models.mesh("soldier_viet", 1))
	_birds = Batch.new(Models.mesh("egret", 0))
	_drummer = Batch.new(Models.mesh("soldier_viet", mini(3, Models.variants("soldier_viet") - 1)), 1)
	add_child(_folk)
	add_child(_drummer)
	add_child(_birds)
	_shine(_day)


func set_low(low: bool) -> void:
	for b: Batch in still:
		var n: int = b.least if low else b.count
		if b.multimesh.visible_instance_count != n:
			b.multimesh.visible_instance_count = n
			b.visible = n > 0


## The hour and the people. Morning while the stakes go in, white light at high water, gold when the tide falls.
func step(run, delta: float, low: bool, calm: bool, opening := false) -> void:
	if not home:
		if not _day.is_equal_approx(want_day):
			_day = _day.lerp(want_day, 1.0 - exp(-1.2 * delta))
			_shine(_day)
		return
	if _folk == null:
		return
	_clock += delta
	_sky.visible = opening
	if tide:
		var want: Color = {"high": NOON, "ebb": GOLD}.get(run.phase, MORNING)
		_day = _day.lerp(want, 1.0 - exp(-0.7 * delta))
		_shine(_day)
	_folk.begin()
	var hot: bool = run.phase == "ebb"
	# the drummer, with his back to us for once: he faces the skin of the drum
	_drummer.begin()
	_drummer.add(_stand(Vector2(CAMP + 3.0, north(CAMP) - 30.0), 0.0), Color.WHITE, Color(0.1, 4.0 + 0.98 * fposmod(_clock * 1.7, 1.0) if hot and not calm else 0.0, 0.0, 0.1))
	_drummer.flush()
	for q: Array in ([[-30.0, 52.0], [30.0, 50.0]] if low else [[-34.0, 50.0], [33.0, 48.0], [86.0, 46.0], [-84.0, 50.0], [-98.0, 47.0], [VILLAGE + 88.0 - CAMP, 40.0], [VILLAGE + 104.0 - CAMP, 44.0], [VILLAGE + 30.0 - CAMP, 52.0]]):
		var x: float = CAMP + q[0]
		var cheer := 3.0 + 0.16 + 0.16 * sin(_clock * 7.0 + x) if hot and not calm else 0.0   # arms and spears go up
		_man(Vector2(x, north(x) - q[1]), PI + 0.3 * sin(x), cheer, fposmod(x * 0.37, 1.0))
	if not low:   # two men who walk the bank between the post and the village
		for i in 2:
			var t := fposmod((0.0 if calm else _clock * 0.035) + i * 0.47, 1.0)
			var there := t < 0.5
			var x := lerpf(CAMP + 130.0, VILLAGE - 20.0, t * 2.0 if there else 2.0 - t * 2.0)
			_man(Vector2(x, north(x) - 58.0 - 8.0 * i), -PI * 0.5 if there else PI * 0.5, 0.0 if calm else 1.0, fposmod(_clock * 0.9 + i * 0.5, 1.0))
	_folk.flush()
	_birds.begin()
	if not low and not calm:   # a flight of egrets along the far bank, now and then
		var t := fposmod(_clock / 34.0 + 0.04, 1.0) * 2.0   # the first one while the battle opens
		if t < 1.0:
			for i in 5:
				var side := (i + 1) / 2 * (1 if i % 2 == 0 else -1)
				var p := Vector3(lerpf(size.x + 420.0, -420.0, t) * 0.1 + absf(side) * 2.3, 7.0 + 15.0 * maxf(0.0, 1.0 - 3.0 * t) + 0.5 * sin(_clock * 0.9 + i), 9.0 + side * 1.9 - 3.0 * t)
				_birds.add(Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.08).scaled(Vector3.ONE * 1.1), p), Color.WHITE, Color(0, 0, 0, i * 0.21))
	_birds.flush()


func _man(p: Vector2, turn: float, act: float, beat: float) -> void:
	_folk.add(_stand(p, turn), Color.WHITE, Color(beat, act, 0.0, beat))


func _stand(p: Vector2, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * PEOPLE), Coords.to3(p, height(p)))


func _shine(c: Color) -> void:
	for m: ShaderMaterial in _lit:
		m.set_shader_parameter("day", Vector3(c.r, c.g, c.b))


## The material of the models is shared with everything else that draws them (the model room, the next battle).
func _exit_tree() -> void:
	_shine(NOON)
