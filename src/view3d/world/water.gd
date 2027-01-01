extends MeshInstance3D
## The river. Level = the tide of the rules: y = 0 is run.STAKE_LINE, where the tips of the stakes go under.
##   setup(run, land), then each frame step(run, delta);  level = height of the surface now.

const SHADER := preload("res://src/view3d/shaders/water.gdshader")
const Access := preload("res://src/core/access.gd")
const RANGE := 4.0        # metres between tide 0 and tide 1 (the slope of the banks in world/land.gd fits this)

var level := 0.0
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
	mesh = land._sheet(func(p: Vector2) -> Vector3: return Vector3(p.x * 0.1, 0.0, p.y * 0.1), func(p: Vector2) -> float: return land.height(p))
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_was = run.tide


func step(run, delta: float) -> void:
	if run.land:
		return
	level = height_of(run.tide, run.STAKE_LINE) if run.tide_mode else 0.0
	var calm := Access.reduce_motion()
	if not calm:
		_clock += delta
	# the tide runs up the river (west) while it rises and out to sea while it falls; else a slow drift
	var turn := clampf((run.tide - _was) / maxf(delta, 0.001) * 25.0, -1.0, 1.0) if delta > 0.0 else 0.0
	_was = run.tide
	if not calm:
		_flow = fposmod(_flow + delta * (0.5 - 2.5 * turn), 7.0 * 5.2 * 10.0)
	position.y = level
	mat.set_shader_parameter("clock", _clock)
	mat.set_shader_parameter("flow", _flow)
