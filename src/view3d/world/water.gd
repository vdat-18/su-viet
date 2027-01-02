extends MeshInstance3D
## The river. Level = the tide of the rules: y = 0 is run.STAKE_LINE, where the tips of the stakes go under.
##   setup(run, land), then each frame step(run, delta);  level = height of the surface now.
##   race = how hard the tide runs (-1 out to sea in the east .. 1 up the river);  wet = height to which things are wet.
## One mesh, one draw call: the surface, and a skin on the banks for the wet mud (shaders/water.gdshader).

const Paint := preload("res://src/view3d/paint.gd")
const SHADER := preload("res://src/view3d/shaders/water.gdshader")
const Access := preload("res://src/core/access.gd")
const RANGE := 4.0        # metres between tide 0 and tide 1 (the slope of the banks in world/land.gd fits this)
const DRY := 0.045        # metres a second that the wet mark sinks: after a whole low tide it is still to be seen
# Bạch Đằng 938: the river carries silt (docs/research/938-3d.md, B12); [clear at high water, brown when it has run out]
const DEEP := [Color("17506f"), Color("2a6270")]
const MID := [Color("2b7884"), Color("4f8c8a")]
const SHALLOW := [Color("7fb09a"), Color("b4ae80")]
const TURN := 3640.0      # flow starts again here, after an hour or more: a whole number of every cell of the shader

var level := 0.0
var race := 0.0
var wet := 0.0
var mat: ShaderMaterial
var _flow := 0.0
var _clock := 0.0
var _was := 0.0
var _still := 0.0         # 1 = a pond: nothing drifts
var _silty := false
var _land


static func height_of(tide: float, line: float) -> float:
	return (tide - line) * RANGE


func setup(run, land) -> void:
	visible = not run.land
	_land = land
	if run.land:
		return           # dry; a rule may still flood it (_flood)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("brush", Paint.sheet())
	mesh = _two_sheets(land._sheet(func(p: Vector2) -> Vector3: return Vector3(p.x * 0.1, 0.0, p.y * 0.1), func(p: Vector2) -> float: return land.height(p)))
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_was = run.tide
	wet = height_of(0.95, run.STAKE_LINE) - 0.5 if run.tide_mode else 0.4   # the tide before this battle was high too
	_silty = land.home
	_colour(land.scene.get("water", {}) if not land.home else {})


## scene.water: "tone" the usual water, "deep" where it is deep; the shallows and the silt follow from them
## unless it says "shallow"; "still" 1 = a pond, "swell" 0..1 = how high it runs (a river 0.25, the open sea 1).
func _colour(w: Dictionary) -> void:
	if w.has("tone"):
		var tone := Color(str(w["tone"]))
		mat.set_shader_parameter("mid", tone)
		mat.set_shader_parameter("shallow", tone.lerp(Color("c9c398"), 0.4))
		mat.set_shader_parameter("deep", tone.darkened(0.3))
		mat.set_shader_parameter("ink", tone.darkened(0.62))
	if w.has("deep"):
		mat.set_shader_parameter("deep", Color(str(w["deep"])))
	if w.has("shallow"):
		mat.set_shader_parameter("shallow", Color(str(w["shallow"])))
	var rain := float((_land.scene.get("fx", {}) as Dictionary).get("rain", 0.0)) if not _land.home else 0.0
	mat.set_shader_parameter("gleam", clampf(1.0 - 1.8 * rain, 0.0, 1.0))
	_still = clampf(float(w.get("still", 0.0)), 0.0, 1.0)
	mat.set_shader_parameter("swell", clampf(float(w.get("swell", 0.25 * (1.0 - _still))), 0.0, 1.0))


## High water over a field: a sheet whose ground is a little uneven, so that it comes up in the hollows first and runs
## together (ep04c, ep01). Built the first time a rule asks.
func _make_flood() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("brush", Paint.sheet())
	_colour(_land.scene.get("water", {}))
	mat.set_shader_parameter("flood", 1.0)
	mesh = _two_sheets(_land._sheet(func(p: Vector2) -> Vector3: return Vector3(p.x * 0.1, 0.0, p.y * 0.1), func(_p: Vector2) -> float: return -0.4), false)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land._lit.append(mat)
	_land._shine(_land._day)


## The surface, and once more the part of it that lies over the slopes of the banks: the shader lays that on the ground.
static func _two_sheets(one: ArrayMesh, banks := true) -> ArrayMesh:
	var a := one.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := v.size()
	var skin := PackedInt32Array()
	for i in range(0, t.size() if banks else 0, 3):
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
	a[Mesh.ARRAY_TEX_UV] = null    # the slope of a field (world/land.gd): water has none
	a[Mesh.ARRAY_INDEX] = skin
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(900, 40, 900))
	return m


func set_low(low: bool) -> void:
	if mat != null:
		mat.set_shader_parameter("rich", 0.0 if low else 1.0)


func step(run, delta: float) -> void:
	var v := get_parent()
	var told: float = v.water_level if v != null and v.get("water_level") is float else NAN   # a rule's own water
	if run.land:
		visible = not is_nan(told) and told > 0.0
		if not visible:
			level = 0.0
			return
		if mat == null:
			_make_flood()
	level = height_of(run.tide, run.STAKE_LINE) if run.tide_mode else (0.0 if is_nan(told) else told)
	wet = maxf(level, wet - DRY * delta)
	# the tide runs up the river (west) while it rises and out to sea while it falls; else a slow drift
	if delta > 0.0:
		race = lerpf(race, clampf((run.tide - _was) / maxf(delta, 0.001) * 25.0, -1.0, 1.0), 1.0 - exp(-2.5 * delta))
		_was = run.tide
	if _silty:
		var low := 1.0 - smoothstep(-0.2, 1.9, level)
		mat.set_shader_parameter("deep", (DEEP[0] as Color).lerp(DEEP[1], low))
		mat.set_shader_parameter("mid", (MID[0] as Color).lerp(MID[1], low))
		mat.set_shader_parameter("shallow", (SHALLOW[0] as Color).lerp(SHALLOW[1], low))
	if not Access.reduce_motion():
		_clock += delta
		_flow = fposmod(_flow + delta * (0.5 * (1.0 - _still) - 3.0 * race), TURN)
	position.y = level
	mat.set_shader_parameter("clock", _clock)
	mat.set_shader_parameter("flow", _flow)
	mat.set_shader_parameter("race", absf(race))
	mat.set_shader_parameter("wet", wet)
