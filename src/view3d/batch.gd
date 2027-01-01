extends MultiMeshInstance3D
## All the copies of one mesh in one draw call. Every frame: begin(), add(...) for each copy, flush(). The list is written
## once per frame and only as long as it was (an idle batch costs nothing, and one whose copies did not change is not sent
## to the graphics card again). See docs/ui/18-ban-3d.md.
## The list is kept as colours, four numbers a write: the longest loops of the 3D view end here.

const ROWS := 5      # of one copy: three rows of the transform, the colour, the custom data

var count := 0
var least := 0       # of things that stand still: how many stay with lighter effects (view3d._plant)
var _buf := PackedColorArray()
var _sent := PackedFloat32Array()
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
	_buf.resize(room * ROWS)
	_sent = PackedFloat32Array()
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
	var i := count * ROWS
	count += 1
	var b := x.basis
	var p := x.origin
	var u := b.x
	var v := b.y
	var w := b.z
	_buf[i] = Color(u.x, v.x, w.x, p.x)
	_buf[i + 1] = Color(u.y, v.y, w.y, p.y)
	_buf[i + 2] = Color(u.z, v.z, w.z, p.z)
	_buf[i + 3] = color
	_buf[i + 4] = custom


## The same for a thing that stands upright, `size` times as large and turned by `yaw`.
func stand(x: float, y: float, z: float, yaw: float, size: float, color: Color, custom: Color) -> void:
	if count >= _room:
		_grow(_room * 2)
	var i := count * ROWS
	count += 1
	var c := cos(yaw) * size
	var s := sin(yaw) * size
	_buf[i] = Color(c, 0.0, s, x)
	_buf[i + 1] = Color(0.0, size, 0.0, y)
	_buf[i + 2] = Color(-s, 0.0, c, z)
	_buf[i + 3] = color
	_buf[i + 4] = custom


## One quad of flat.gdshader, half sizes `wide` and `long` in metres, turned by `yaw`; `shape` and `inner` as there.
func lay(x: float, y: float, z: float, wide: float, long: float, yaw: float, color: Color, shape: float, inner: float) -> void:
	if count >= _room:
		_grow(_room * 2)
	var i := count * ROWS
	count += 1
	var c := 1.0
	var s := 0.0
	if yaw != 0.0:
		c = cos(yaw)
		s = sin(yaw)
	_buf[i] = Color(c * wide, 0.0, s * long, x)
	_buf[i + 1] = Color(0.0, 1.0, 0.0, y)
	_buf[i + 2] = Color(-s * wide, 0.0, c * long, z)
	_buf[i + 3] = color
	_buf[i + 4] = Color(shape, inner, 0.0, 0.0)


## For a long loop that writes its copies itself (world/air.gd): the list with room for `n` more; give() it back with how
## many were added. `count` is where the first one goes.
func lend(n: int) -> PackedColorArray:
	while count + n > _room:
		_grow(_room * 2)
	var out := _buf
	_buf = PackedColorArray()
	return out


func give(list: PackedColorArray, n: int) -> void:
	_buf = list
	count += n


func flush() -> void:
	if count > 0:
		var now := _buf.to_byte_array().to_float32_array()
		if now != _sent:
			_sent = now
			multimesh.buffer = now
	if count != _shown:
		_shown = count
		multimesh.visible_instance_count = count
		visible = count > 0


## Things that never move: sent once, kept only on the graphics card, and left out where the camera does not look.
func settle(margin := 3.0) -> void:
	var box := AABB()
	var one: AABB = multimesh.mesh.get_aabb()
	for i in count:
		var r := i * ROWS
		var a := _buf[r]
		var b := _buf[r + 1]
		var c := _buf[r + 2]
		var x := Transform3D(Basis(Vector3(a.r, b.r, c.r), Vector3(a.g, b.g, c.g), Vector3(a.b, b.b, c.b)), Vector3(a.a, b.a, c.a))
		box = x * one if i == 0 else box.merge(x * one)
	multimesh.instance_count = 0
	multimesh.instance_count = count
	_room = count
	multimesh.buffer = _buf.slice(0, count * ROWS).to_byte_array().to_float32_array()
	multimesh.custom_aabb = box.grow(margin)
	_shown = count
	visible = count > 0
	_buf = PackedColorArray()
	_sent = PackedFloat32Array()
