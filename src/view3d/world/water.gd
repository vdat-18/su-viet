extends MeshInstance3D
## The river. Level = the tide of the rules: y = 0 is run.STAKE_LINE, where the tips of the stakes go under.
##   setup(run, land), then each frame step(run, delta);  level = height of the surface now.
##   race = how hard the tide runs (-1 out to sea in the east .. 1 up the river);  wet = height to which things are wet.
## One mesh, one draw call: the surface, and a skin on the banks for the wet mud (shaders/water.gdshader).

const SHADER := preload("res://src/view3d/shaders/water.gdshader")
const Access := preload("res://src/core/access.gd")
const RANGE := 4.0        # metres between tide 0 and tide 1 (the slope of the banks in world/land.gd fits this)
const DRY := 0.045        # metres a second that the wet mark sinks: after a whole low tide it is still to be seen
const TURN := 364.0       # flow starts again here: a whole number of every cell of the shader

var level := 0.0
var race := 0.0
var wet := 0.0
var mat: ShaderMaterial
var _flow := 0.0
var _clock := 0.0
var _was := 0.0


static func height_of(tide: float, line: float) -> float:
	return (tide - line) * RANGE


func setup(run, land) -> void:
	visible = not run.land
	if run.land:
		return
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mesh = _two_sheets(land._sheet(func(p: Vector2) -> Vector3: return Vector3(p.x * 0.1, 0.0, p.y * 0.1), func(p: Vector2) -> float: return land.height(p)))
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_was = run.tide
	wet = height_of(0.95, run.STAKE_LINE) - 0.5 if run.tide_mode else 0.4   # the tide before this battle was high too


## The surface, and once more the part of it that lies over the slopes of the banks: the shader lays that on the ground.
static func _two_sheets(one: ArrayMesh) -> ArrayMesh:
	var a := one.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := v.size()
	var skin := PackedInt32Array()
	for i in range(0, t.size(), 3):
		var lo := minf(u[t[i]].x, minf(u[t[i + 1]].x, u[t[i + 2]].x))
		var hi := maxf(u[t[i]].x, maxf(u[t[i + 1]].x, u[t[i + 2]].x))
		if hi > -1.4 and lo < 2.8:
			skin.append_array([t[i] + n, t[i + 1] + n, t[i + 2] + n])
	v.append_array(v.duplicate())
	for i in n:
		u.append(Vector2(u[i].x, 1.0))
	skin.append_array(t)   # the skin first: the water is painted over it
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV2] = u
	a[Mesh.ARRAY_INDEX] = skin
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(900, 40, 900))
	return m


func set_low(low: bool) -> void:
	if mat != null:
		mat.set_shader_parameter("rich", 0.0 if low else 1.0)


func step(run, delta: float) -> void:
	if run.land:
		return
	level = height_of(run.tide, run.STAKE_LINE) if run.tide_mode else 0.0
	wet = maxf(level, wet - DRY * delta)
	# the tide runs up the river (west) while it rises and out to sea while it falls; else a slow drift
	if delta > 0.0:
		race = lerpf(race, clampf((run.tide - _was) / maxf(delta, 0.001) * 25.0, -1.0, 1.0), 1.0 - exp(-2.5 * delta))
		_was = run.tide
	if not Access.reduce_motion():
		_clock += delta
		_flow = fposmod(_flow + delta * (0.5 - 3.0 * race), TURN)
	position.y = level
	mat.set_shader_parameter("clock", _clock)
	mat.set_shader_parameter("flow", _flow)
	mat.set_shader_parameter("race", absf(race))
	mat.set_shader_parameter("wet", wet)
