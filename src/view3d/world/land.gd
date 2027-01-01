extends MeshInstance3D
## The ground of a battle: banks that the tide climbs, or a flat field. Shape from the same numbers as the rules
## (run._bank_top / _bank_bot), so the water's edge on the picture is where a boat really stops.
##   setup(run) builds it;  height(px) = metres above y = 0 at a battle position;  set_level(y) moves the wet edge.

const Coords := preload("res://src/view3d/coords.gd")
const SHADER := preload("res://src/view3d/shaders/land.gdshader")
const OUT := 620.0        # battle pixels painted past the edges of the map
const SLOPE := 0.08       # metres a bank rises per pixel
const CREST := 3.1        # where the slope turns into the flat top
const BED := -3.6
# rows across one bank, in pixels from the line where the ground is at y = 0 (minus = inland)
const ROWS: Array[float] = [-OUT, -330.0, -190.0, -110.0, -70.0, -CREST / SLOPE, -26.0, -13.0, 0.0, 13.0, 26.0, -BED / SLOPE]

var tide := false
var flat := false
var size := Vector2(1280, 720)
var mat: ShaderMaterial


func setup(run) -> void:
	tide = run.tide_mode
	flat = run.land
	size = Vector2(run.WW, run.WH)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	if flat:
		mat.set_shader_parameter("turf", -1.0)
	mesh = _sheet(func(p: Vector2) -> Vector3: return Coords.to3(p, height(p)), Callable())
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_level(y: float) -> void:
	if not flat:
		mat.set_shader_parameter("level", y)


## The pixel row where the north / south bank is at y = 0. Same waves as the 2D banks (run._draw_banks).
func north(x: float) -> float:
	return (108.0 if tide else 82.0) + sin(x * 0.02 + 1.0) * 8.0 + sin(x * 0.05) * 4.0


func south(x: float) -> float:
	return (612.0 if tide else 638.0 + size.y - 720.0) - sin(x * 0.021) * 8.0 - sin(x * 0.047 + 2.0) * 4.0


func height(p: Vector2) -> float:
	if flat:
		return 0.0
	var inland := maxf(north(p.x) - p.y, p.y - south(p.x))
	var h := maxf(inland * SLOPE, BED)
	if h > CREST:   # the flat top still rises a little
		h = CREST + (inland * SLOPE - CREST) * 0.05
	return h


## A sheet over the whole scene whose rows follow the banks. `at` (pixel -> world point), `under` (pixel -> UV2.x) optional.
## world/water.gd uses it too, so that both have their corners in the same places.
func _sheet(at: Callable, under: Callable) -> ArrayMesh:
	var step := 40.0
	var cols := int((size.x + OUT * 2.0) / step) + 1
	var rows := ROWS.size() * 2
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	for j in rows:
		for i in cols:
			var x := -OUT + i * step
			var y: float
			if flat:
				y = lerpf(-OUT, size.y + OUT, float(j) / (rows - 1))
			elif j < ROWS.size():
				y = north(x) + ROWS[j]
			else:
				y = south(x) - ROWS[rows - 1 - j]
			var p := Vector2(x, y)
			v.append(at.call(p))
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
	arr[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## What stands on the ground: [[model, variant, world transform], ...]. Seeded by position, the same every time.
## Nothing tall on the south side near the water: it would hide the fight behind it.
func props() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 938
	var add := func(id: String, variant: int, p: Vector2, s := 1.0, turn := INF) -> void:
		var yaw: float = rng.randf() * TAU if turn == INF else turn
		out.append([id, variant, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Coords.to3(p, height(p)))])
	if flat:
		for i in 26:   # a belt of trees round the field
			var x := -300.0 + (size.x + 600.0) * i / 25.0
			add.call("tree", [0, 2, 0, 1][i % 4], Vector2(x + rng.randf_range(-30, 30), -60.0 - rng.randf_range(0, 120)), rng.randf_range(0.8, 1.2))
		return out
	var x := -460.0
	while x < size.x + 460.0:
		add.call("tree", [0, 1, 2, 0, 1][rng.randi() % 5], Vector2(x, north(x) - rng.randf_range(75, 150)), rng.randf_range(0.75, 1.1))
		if rng.randf() < 0.6:
			add.call("mangrove", 0, Vector2(x + 30.0, north(x + 30.0) - rng.randf_range(4, 30)), rng.randf_range(0.5, 0.8))
		if rng.randf() < 0.5:
			add.call("mangrove", 0, Vector2(x + 10.0, south(x + 10.0) + rng.randf_range(30, 60)), rng.randf_range(0.45, 0.65))
		x += rng.randf_range(48, 86)
	for i in 5:
		var hx := size.x * (0.08 + 0.21 * i) + rng.randf_range(-30, 30)
		add.call("house", 0, Vector2(hx, north(hx) - 92.0 - 14.0 * (i % 2)), 0.95, rng.randf_range(-0.25, 0.25))
	for i in 9:
		var gx := -520.0 + (size.x + 1040.0) * i / 8.0
		add.call("hill", i % 2, Vector2(gx, north(gx) - 330.0 - 70.0 * (i % 3)), rng.randf_range(0.8, 1.15), rng.randf_range(-0.4, 0.4))
	add.call("drum_flag", 2, Vector2(size.x * 0.13, north(size.x * 0.13) - 52.0), 1.0, 0.0)
	return out
