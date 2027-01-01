extends RefCounted
## What lies at the end of the river when the opening looks out to sea: the sun just up, low islands, banks of mist and
## flat printed clouds. The fight itself looks too steeply down to see it. Origin = the middle of the river at the right
## end of the map, +X = out to sea.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(240.0, 120.0, 480.0)
const TRIS := 1420
const VARIANTS := 1


static func build(k: MeshKit, _variant := 0) -> void:
	k.line = 0.0
	# the sky itself: paper, with two bands of light over the sea and a darker one at the top, wiped on as on a print
	_band(k, 255.0, -2.0, 13.0, Color("eed6a4"))
	_band(k, 256.0, 13.0, 30.0, Color("e3cda2"))
	_band(k, 256.0, 74.0, 120.0, Color("d3b786"))
	# far islands and the woods of the other shore, each row paler than the one in front
	for q: Array in [[121.0, -74.0, 26.0, 9.0, "b9bda0"], [121.5, -48.0, 15.0, 5.5, "b4b99c"], [122.0, -24.0, 9.0, 3.4, "c0c2a4"], [121.0, 22.0, 20.0, 4.6, "b4b99c"], [121.5, 52.0, 24.0, 7.0, "b9bda0"]]:
		_lump(k, Vector3(q[0], 0.0, q[1]), q[2], q[3], Color(q[4]))
	# the sun with a ring of light
	_disc(k, Vector3(128.0, 3.4, -36.0), 15.0, Color("efbf7c"))
	_disc(k, Vector3(126.5, 3.4, -36.0), 11.5, Color("d9542c"))
	# clouds: two or three pills on top of each other, as the block cutters do them
	for q: Array in [[6.2, -62.0, 11.0], [8.6, -16.0, 9.0], [5.2, 8.0, 12.0], [9.8, -88.0, 10.0]]:
		for i in 3:
			_pill(k, Vector3(119.0 - i * 0.3, q[0] + [0.0, 0.95, -0.9][i], q[1] + [0.0, 2.6, -3.4][i]), q[2] * [1.0, 0.6, 0.7][i], 0.62, Color("efe6d2") if i != 2 else Color("e0cca4"))
	for q: Array in [[38.0, -104.0, 1.05], [60.0, -52.0, 0.75], [47.0, 22.0, 1.15], [26.0, 74.0, 0.85], [66.0, 88.0, 0.95]]:
		_cloud(k, Vector3(119.0, q[0], q[1]), q[2], q[1] > 0.0)
	# mist on the water, over its far edge
	for i in 9:
		var z := -104.0 + i * 24.0
		_pill(k, Vector3(115.0 + 2.0 * (i % 2), 0.8 + 0.5 * (i % 3), z), 17.0, 1.7, Color("e8dcc0") if i % 2 else Color("e4d0aa"))
	# flat colours: every face takes the full light
	for i in k._n.size():
		k._n[i] = Vector3(-0.42, 0.78, 0.46)


## One flat face that looks up the river: nobody ever sees the other side.
static func _face(k: MeshKit, p: PackedVector3Array) -> void:
	var t := PackedInt32Array()
	var back := (p[2] - p[0]).cross(p[1] - p[0]).x > 0.0
	for i in range(1, p.size() - 1):
		t.append_array([0, i + 1, i] if back else [0, i, i + 1])
	k.solid(p, t)


static func _disc(k: MeshKit, at: Vector3, r: float, tone: Color) -> void:
	k.tone = tone
	var p := PackedVector3Array()
	for i in 32:
		var a := TAU * i / 32.0
		p.append(at + Vector3(-0.33 * cos(a), sin(a), cos(a)) * r)
	_face(k, p)


## A wall of flat colour round the spot from which the opening looks (100 m up the river from the origin).
static func _band(k: MeshKit, r: float, low: float, high: float, tone: Color) -> void:
	k.tone = tone
	var ribs := []
	for i in 19:
		var a := deg_to_rad(lerpf(-40.0, 134.0, i / 18.0))
		var out := Vector3(sin(a), 0, -cos(a))
		var at := Vector3(-100.0, 0, 12.0) + out * r
		ribs.append(PackedVector3Array([at + Vector3(0, low, 0), at + out * 0.5 + Vector3(0, low, 0), at + out * 0.5 + Vector3(0, high, 0), at + Vector3(0, high, 0)]))
	k.loft(ribs)


## A scroll cloud: round heads on a flat tail, printed twice, the darker block a little lower.
static func _cloud(k: MeshKit, at: Vector3, s: float, flip: bool) -> void:
	var way := -1.0 if flip else 1.0
	for lay in 2:
		k.tone = Color("d9bf92") if lay == 0 else Color("f0e8d8")
		var o := at + Vector3(0.0 if lay == 1 else 0.8, 0.0 if lay == 1 else -1.5 * s, 0.0)
		_pill(k, o + Vector3(0, 0, 7.0 * way) * s, 24.0 * s, 2.0 * s, k.tone)
		_pill(k, o + Vector3(0, -3.0, -8.0 * way) * s, 15.0 * s, 1.6 * s, k.tone)
		for q: Array in [[-9.0, 3.0, 5.4], [0.0, 5.0, 6.6], [8.5, 2.6, 4.6]]:
			_pill(k, o + Vector3(-0.1, q[1], q[0] * way) * s, q[2] * s, q[2] * s, k.tone, 16)


static func _pill(k: MeshKit, at: Vector3, half: float, r: float, tone: Color, sides := 12) -> void:
	k.tone = tone
	var p := PackedVector3Array()
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		p.append(at + Vector3(0, sin(a) * r, cos(a) * r + (half - r) * signf(cos(a))))
	_face(k, p)


## A low island: flat at the water, so the fan may start in the middle of its foot.
static func _lump(k: MeshKit, at: Vector3, half: float, h: float, tone: Color) -> void:
	k.tone = tone
	var p := PackedVector3Array([at + Vector3(0, -1.0, 0), at + Vector3(0, -1.0, -half)])
	for i in 13:
		var u := i / 12.0
		p.append(at + Vector3(0, maxf(0.0, sin(u * PI) * h * (0.72 + 0.28 * sin(i * 2.3 + half))), (u * 2.0 - 1.0) * half))
	p.append(at + Vector3(0, -1.0, half))
	_face(k, p)
