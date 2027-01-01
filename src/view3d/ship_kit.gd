extends RefCounted
## What the three boats share: a hull in two halves (toon.gdshader breaks a beaten ship open at z = 0), and flat patches
## of colour laid on it: planks, tar, wear, windows. A patch is two triangles and has no ink.
## `st` = stations as MeshKit.hull() takes them, bow to stern: [z, half width, top, half width at the keel, keel].
## Nothing solid may cross z = 0 except what hangs on the mast.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const LIFT := 0.035   # how far a patch stands off

var k: MeshKit
var st: Array
var deck := 0.0
var _p := {}   # colour -> [points, triangles]


func _init(kit: MeshKit, stations: Array, deep: float) -> void:
	k = kit
	st = stations
	deck = deep


## Half width, top, half width at the keel and keel at `z`.
func rib(z: float) -> Array:
	for i in range(1, st.size()):
		if z <= st[i][0] or i == st.size() - 1:
			var a: Array = st[i - 1]
			var b: Array = st[i]
			var t: float = (z - a[0]) / (b[0] - a[0])
			return [z, lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t), lerpf(a[4], b[4], t)]
	return st[0]


## The point on the side `s` (-1 left, 1 right) at `z`, `v` = 0 at the keel, 1 at the gunwale. Same bend as MeshKit.hull().
func side(z: float, v: float, s: float) -> Vector3:
	var r := rib(z)
	var bend := lerpf(r[3], r[1], 0.72)
	var mid := lerpf(r[4], r[2], 0.55)
	if v < 0.55:
		return Vector3(s * lerpf(r[3], bend, v / 0.55), lerpf(r[4], mid, v / 0.55), z)
	return Vector3(s * lerpf(bend, r[1], (v - 0.55) / 0.45), lerpf(mid, r[2], (v - 0.55) / 0.45), z)


## Both halves, each closed; `raw` = the fresh wood seen where it breaks.
func hull(tone: Color, raw := Color("c99a5b")) -> void:
	var was := k.line
	for s: float in [-1.0, 1.0]:
		var part := []
		for r: Array in st:
			if r[0] * s > 0.05:
				part.append(r)
		if s < 0.0:
			part.append(rib(-0.02))
		else:
			part.push_front(rib(0.02))
		k.tone = tone
		k.hull(part, deck)
		# the broken end: pale wood just inside the skin, hidden until the halves part
		var e := rib(0.0)
		k.tone = raw
		k.line = 0.0
		k.box(Vector3(e[3] * 1.94, (e[2] - e[4]) * 0.44, 0.03), Vector3(0, lerpf(e[4], e[2], 0.34), 0.0165 * s))
		k.line = was


## Four corners seen from `out`; collected, drawn by flush().
func patch(tone: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, lift := LIFT) -> void:
	if not _p.has(tone):
		_p[tone] = [PackedVector3Array(), PackedInt32Array()]
	var n := (c - a).cross(b - a).normalized()
	var turn := n.dot(out) < 0.0
	if turn:
		n = -n
	n *= lift
	var pts: PackedVector3Array = _p[tone][0]
	var i := pts.size()
	pts.append_array([a + n, b + n, c + n, d + n])
	var t: PackedInt32Array = _p[tone][1]
	t.append_array([i, i + 2, i + 1, i, i + 3, i + 2] if turn else [i, i + 1, i + 2, i, i + 2, i + 3])
	_p[tone] = [pts, t]


func flush() -> void:
	var was := k.line
	k.line = 0.0
	for tone: Color in _p:
		k.tone = tone
		k.solid(_p[tone][0], _p[tone][1])
	_p.clear()
	k.line = was


## A band of colour along both sides of the hull (or one: `only`), from `z0` to `z1`, between the heights v0 and v1.
func strake(tone: Color, v0: float, v1: float, z0: float, z1: float, only := 0.0) -> void:
	for a: Array in pieces(z0, z1):
		for s: float in [-1.0, 1.0]:
			if only == 0.0 or only == s:
				patch(tone, side(a[0], v0, s), side(a[1], v0, s), side(a[1], v1, s), side(a[0], v1, s), Vector3(s, 0, 0))


## Dark joints up the side at each `zs`: the ribs behind the planks. The seam between the two halves hides among them.
func ribs(zs: Array, tone: Color, v0 := 0.45, v1 := 0.97, wide := 0.07) -> void:
	for z: float in zs:
		for s: float in [-1.0, 1.0]:
			for v: Array in [[v0, 0.55], [0.55, v1]]:
				patch(tone, side(z - wide, v[0], s), side(z + wide, v[0], s), side(z + wide, v[1], s), side(z - wide, v[1], s), Vector3(s, 0, 0), 0.045)


## z0..z1 cut at every station and amidships, so that what follows the hull bends with it and breaks with it.
func pieces(z0: float, z1: float) -> Array:
	var cut := [z0]
	for r: Array in st:
		if r[0] > z0 + 0.05 and r[0] < z1 - 0.05:
			cut.append(r[0])
	cut.append(z1)
	var out := []
	for i in cut.size() - 1:
		if cut[i] < -0.05 and cut[i + 1] > 0.05:
			out.append([cut[i], -0.03])
			out.append([0.03, cut[i + 1]])
		else:
			out.append([cut[i] + (0.03 if cut[i] == 0.0 else 0.0), cut[i + 1] - (0.03 if cut[i + 1] == 0.0 else 0.0)])
	return out


## Planks across the deck in two colours, every `step` metres; every third one is worn pale.
func planks(z0: float, z1: float, step: float, tone: Color, worn: Color) -> void:
	var i := 0
	var z := z0
	while z < z1 - 0.01:
		var e := minf(z + step, z1)
		if not (z < 0.0 and e > 0.0) and i % 2 == 0:
			var a := rib(z + 0.04)
			var b := rib(e - 0.04)
			patch(worn if i % 6 == 0 else tone, Vector3(-a[1] + 0.13, a[2] - deck, a[0]), Vector3(a[1] - 0.13, a[2] - deck, a[0]),
				Vector3(b[1] - 0.13, b[2] - deck, b[0]), Vector3(-b[1] + 0.13, b[2] - deck, b[0]), Vector3.UP, 0.02)
		z = e
		i += 1


## A rail or wall on both gunwales, `h` high and `w` thick, its middle `up` above the gunwale.
func rail(z0: float, z1: float, w: float, h: float, up: float, inset := 0.05) -> void:
	for a: Array in pieces(z0, z1):
		for s: float in [-1.0, 1.0]:
			k.beam(gun(a[0], s, up, inset), gun(a[1], s, up, inset), w, h)


## On the gunwale at `z`, `up` above it.
func gun(z: float, s: float, up := 0.0, inset := 0.05) -> Vector3:
	var r := rib(z)
	return Vector3(s * (r[1] - inset), r[2] + up, z)


## The turn of the gunwale there, for a box that stands on it.
func turn(z: float, s: float) -> float:
	var d := gun(z + 0.3, s) - gun(z - 0.3, s)
	return atan2(d.x, d.z)


## The sail of woven matting: one sheet with an ink line and a weave of two straws on both faces. `mid` = the middle of its
## upper edge, `across` = half the yard, `down` its height. Call inside part(P_SAIL, masthead).
func mat(mid: Vector3, across: Vector3, down: float, belly: float, base: Color, weave: Color, band: Color, sway := 0.1, nx := 4, ny := 6, bands: Array = []) -> void:
	var out := across.cross(Vector3.DOWN).normalized()
	if out.z > 0.0:
		out = -out   # the wind is astern: it bellies towards the bow
	var at := func(u: float, v: float) -> Vector3:
		return mid + across * (u * 2.0 - 1.0) * (1.0 + 0.05 * v) + Vector3.DOWN * down * v + out * belly * sin(u * PI) * (0.35 + 0.65 * sin(v * PI))
	var w := nx + 1
	for face in 3:   # 0 the sheet itself, 1 and 2 the weave before and behind
		for paint in (1 if face == 0 else 2):
			var pts := PackedVector3Array()
			var far := PackedFloat32Array()
			var t := PackedInt32Array()
			var put := func(u: float, v: float, off: float) -> int:
				pts.append(at.call(u, v) + out * off)
				far.append(sin(u * PI) * sin(v * PI) * sway)
				return pts.size() - 1
			if face == 0:
				for j in ny + 1:
					for i in w:
						put.call(float(i) / nx, float(j) / ny, 0.0)
				var n := pts.size()
				for j in ny + 1:
					for i in w:
						put.call(float(i) / nx, float(j) / ny, -0.08)
				for j in ny:
					for i in nx:
						var a := j * w + i
						t.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w, n + a, n + a + w + 1, n + a + 1, n + a, n + a + w, n + a + w + 1])
				for i in nx:
					var b := ny * w + i
					t.append_array([i + 1, i, n + i, i + 1, n + i, n + i + 1, b, b + 1, n + b + 1, b, n + b + 1, n + b])
				for j in ny:
					var a := j * w
					var b := a + nx
					t.append_array([a, a + w, n + a + w, a, n + a + w, n + a, b + w, b, n + b, b + w, n + b, n + b + w])
				MeshKit._outward(pts, t)
				k.tone = base
				k.solid(pts, t, far)
				continue
			var off := 0.04 if face == 1 else -0.12
			for j in ny:
				var dyed := j in bands
				if dyed != (paint == 1):
					continue
				for i in nx:
					if not dyed and (i + j) % 2 == 1:
						continue
					var a: int = put.call(float(i) / nx, float(j) / ny, off)
					put.call(float(i + 1) / nx, float(j) / ny, off)
					put.call(float(i + 1) / nx, float(j + 1) / ny, off)
					put.call(float(i) / nx, float(j + 1) / ny, off)
					var front := (pts[a + 2] - pts[a]).cross(pts[a + 1] - pts[a]).dot(out) > 0.0
					t.append_array([a, a + 1, a + 2, a, a + 2, a + 3] if front == (face == 1) else [a, a + 2, a + 1, a, a + 3, a + 2])
			if pts.is_empty():
				continue
			var was := k.line
			k.line = 0.0
			k.tone = band if paint == 1 else weave
			k.solid(pts, t, far)
			k.line = was


## The same point of the sail's sheet as mat() uses, for battens and ropes.
static func on_mat(mid: Vector3, across: Vector3, down: float, belly: float, u: float, v: float) -> Vector3:
	var out := across.cross(Vector3.DOWN).normalized()
	if out.z > 0.0:
		out = -out
	return mid + across * (u * 2.0 - 1.0) * (1.0 + 0.05 * v) + Vector3.DOWN * down * v + out * belly * sin(u * PI) * (0.35 + 0.65 * sin(v * PI))


## A round shield hung on a wall: rim, face and boss.
func shield(at: Vector3, out: Vector3, r: float, rim: Color, face: Color) -> void:
	var lean := Basis(Quaternion(Vector3.UP, out.normalized()))
	k.tone = rim
	k.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.9, 0.12)]), 7, at, lean)
	var c := at + out.normalized() * 0.12
	var p := PackedVector3Array()
	for i in 6:
		p.append(c + lean * Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * r * 0.55)
	patch(face, p[0], p[1], p[2], p[3], out, 0.03)
	patch(face, p[3], p[4], p[5], p[0], out, 0.03)
