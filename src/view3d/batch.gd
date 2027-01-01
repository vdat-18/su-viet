extends MultiMeshInstance3D
## All the copies of one mesh in one draw call. Every frame: begin(), add(...) for each copy, flush(). The list is written
## once per frame and only as long as it was (an idle batch costs nothing). See docs/ui/18-ban-3d.md.

const STRIDE := 20   # floats of one copy: 12 transform, 4 colour, 4 custom

var count := 0
var _buf := PackedFloat32Array()
var _room := 0
var _shown := 0


func _init(m: Mesh = null, room := 16) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.custom_aabb = AABB(Vector3(-600, -60, -600), Vector3(1800, 200, 1800))   # never culled as a whole: it is always near
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grow(room)


func _grow(room: int) -> void:
	_room = room
	_buf.resize(room * STRIDE)
	multimesh.instance_count = 0
	multimesh.instance_count = room
	multimesh.visible_instance_count = 0
	_shown = 0


func begin() -> void:
	count = 0


## `custom` is what toon.gdshader / flat.gdshader read as INSTANCE_CUSTOM.
func add(x: Transform3D, color := Color.WHITE, custom := Color(0, 0, 0, 0)) -> void:
	if count >= _room:
		_grow(_room * 2)
	var i := count * STRIDE
	count += 1
	var b := x.basis
	_buf[i] = b.x.x
	_buf[i + 1] = b.y.x
	_buf[i + 2] = b.z.x
	_buf[i + 3] = x.origin.x
	_buf[i + 4] = b.x.y
	_buf[i + 5] = b.y.y
	_buf[i + 6] = b.z.y
	_buf[i + 7] = x.origin.y
	_buf[i + 8] = b.x.z
	_buf[i + 9] = b.y.z
	_buf[i + 10] = b.z.z
	_buf[i + 11] = x.origin.z
	_buf[i + 12] = color.r
	_buf[i + 13] = color.g
	_buf[i + 14] = color.b
	_buf[i + 15] = color.a
	_buf[i + 16] = custom.r
	_buf[i + 17] = custom.g
	_buf[i + 18] = custom.b
	_buf[i + 19] = custom.a


## One quad of flat.gdshader, half sizes `wide` and `long` in metres, turned by `yaw`; `shape` and `inner` as there.
func lay(x: float, y: float, z: float, wide: float, long: float, yaw: float, color: Color, shape: float, inner: float) -> void:
	if count >= _room:
		_grow(_room * 2)
	var i := count * STRIDE
	count += 1
	var c := cos(yaw)
	var s := sin(yaw)
	_buf[i] = c * wide
	_buf[i + 1] = 0.0
	_buf[i + 2] = s * long
	_buf[i + 3] = x
	_buf[i + 4] = 0.0
	_buf[i + 5] = 1.0
	_buf[i + 6] = 0.0
	_buf[i + 7] = y
	_buf[i + 8] = -s * wide
	_buf[i + 9] = 0.0
	_buf[i + 10] = c * long
	_buf[i + 11] = z
	_buf[i + 12] = color.r
	_buf[i + 13] = color.g
	_buf[i + 14] = color.b
	_buf[i + 15] = color.a
	_buf[i + 16] = shape
	_buf[i + 17] = inner
	_buf[i + 18] = 0.0
	_buf[i + 19] = 0.0


func flush() -> void:
	if count > 0:
		multimesh.buffer = _buf
	if count != _shown:
		_shown = count
		multimesh.visible_instance_count = count
		visible = count > 0
