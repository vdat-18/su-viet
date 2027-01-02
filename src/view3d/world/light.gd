extends Node
## The light of a battle. Nothing here is an engine light: the sun is a direction and two colours that the shaders toon, land
## and water share, and the shadow of all that stands still (trees, houses, rocks, walls, flags) is one picture, taken from
## where the sun stands while the cover is still up. A point lies in shade where that picture shows something on the line from
## it to the sun. The casters are the same batches in the same program (toon.gdshader): no shader, no draw call in the fight.
## People and boats are not in it: their long shadows are quads of flat.gdshader (view3d._on_foot), laid along `lean`.
##   setup(view)   step(v, delta, calm)
## scene.light = {"from": 257 (degrees the light comes from, 0 = north, 90 = east), "high": 43 (degrees above the horizon),
##   "sun": "#fff0d0", "shade": "#8f9fd0" (what each does to a colour), "clouds": 0..1}; every key may be missing.

const Coords := preload("res://src/view3d/coords.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const STILL := 2                      # render layer of the casters
const ROUND := Vector2(40.0, 26.0)    # metres past the edges of the map that the picture takes in
const SIDE := 2048                    # its longer side, pixels (no more than FINE of them for a metre)
const FINE := 8.0
## Too flat, too far or too big to throw one.
const NO_SHADE: Array[String] = ["projectile", "drop", "gust", "storm", "dragon_cloud", "flood", "sky", "lamp", "stake", "meadow", "field",
	"hill", "headland", "harvest", "survey", "crater", "trench", "egret"]
const DAY := {"sun": Color(1.14, 1.08, 0.91), "shade": Color(0.50, 0.57, 0.78)}
const NIGHT := {"sun": Color(1.20, 1.24, 1.22), "shade": Color(0.45, 0.50, 0.70)}   # a clear moon: pools of silver, deep blue beside them
const KEYS: Array[String] = ["sun", "sun_tone", "shade_tone", "still_u", "still_v", "still_map"]

var sun := Vector3(-0.70, 0.66, 0.16)
var lean := Vector2(1.06, -0.24)   # where a shadow runs, metres for each metre of height
var still: SubViewport
var mats: Array = []               # of land, toon and water
var _basis := Basis()
var _turn := 0
var _drift := 0.0
var _clouds := 0.5
var _paint := 4                    # frames the picture is still painted in: the first ones may come before its things are there


func setup(v) -> void:
	var w: Dictionary = v.scene.get("light", {})
	var dark: bool = v.land_._day.g < 0.8
	var from := deg_to_rad(float(w.get("from", 257.0)))
	var high := deg_to_rad(float(w.get("high", 43.0)))
	sun = Vector3(sin(from) * cos(high), sin(high), -cos(from) * cos(high)).normalized()
	lean = (-Vector2(sun.x, sun.z) / sun.y).limit_length(1.35)
	var x := (Vector3.RIGHT - sun * sun.x).normalized()
	_basis = Basis(x, sun.cross(x), sun)
	_clouds = float(w.get("clouds", 0.8 if not dark else 0.6))
	mats = [v.land_.mat, MeshKit.material()]
	if v.water.mat != null:
		mats.append(v.water.mat)
	var base: Dictionary = NIGHT if dark else DAY
	_tell("sun", sun)
	_tell("sun_tone", _tone(w, "sun", base))
	_tell("shade_tone", _tone(w, "shade", base))
	still = _port()
	# the whole map, lying as the sun sees it
	var s: Vector2 = Vector2(v.run.WW, v.run.WH) * Coords.M
	var box := Rect2(_flat(Vector3(-ROUND.x, 0, -ROUND.y)), Vector2.ZERO)
	for c: Vector2 in [Vector2(s.x + ROUND.x, -ROUND.y), Vector2(-ROUND.x, s.y + ROUND.y), s + ROUND]:
		box = box.expand(_flat(Vector3(c.x, 0, c.y)))
	still.size = Vector2i(box.size * minf(SIDE / maxf(box.size.x, box.size.y), FINE))
	var mid := box.get_center()
	var cam: Camera3D = still.get_child(0)
	cam.size = box.size.y
	cam.transform = Transform3D(_basis, _basis.x * mid.x + _basis.y * mid.y + _basis.z * 220.0)
	_tell("still_u", Vector4(_basis.x.x, _basis.x.y, _basis.x.z, 0.5 * box.size.x - mid.x) / box.size.x)
	_tell("still_v", Vector4(-_basis.y.x, -_basis.y.y, -_basis.y.z, 0.5 * box.size.y + mid.y) / box.size.y)
	for m: ShaderMaterial in mats:
		if m != MeshKit.material():
			m.set_shader_parameter("still_map", still.get_texture())
	still.render_target_update_mode = SubViewport.UPDATE_ONCE


static func _tone(w: Dictionary, key: String, base: Dictionary) -> Vector3:
	var c: Color = Color(str(w[key])) if w.has(key) else base[key]
	if w.has(key) and key == "sun":
		c *= 1.18
	return Vector3(c.r, c.g, c.b)


func _tell(key: String, what: Variant) -> void:
	for m: ShaderMaterial in mats:
		m.set_shader_parameter(key, what)


func _port() -> SubViewport:
	var p := SubViewport.new()
	p.transparent_bg = true
	p.gui_disable_input = true
	p.positional_shadow_atlas_size = 0
	p.render_target_update_mode = SubViewport.UPDATE_DISABLED
	p.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.near = 1.0
	c.far = 460.0
	c.cull_mask = STILL
	p.add_child(c)
	add_child(p)
	c.make_current()
	return p


## Where a point lies for somebody who looks from the sun.
func _flat(p: Vector3) -> Vector2:
	return Vector2(p.dot(_basis.x), p.dot(_basis.y))


static func casts(key: String) -> bool:
	return not NO_SHADE.has(key.get_slice("/", 0))


func step(v, delta: float, calm: bool) -> void:
	if v.water.mat != null and mats.size() < 3:   # a flood that a rule let in just now
		for key: String in KEYS:
			v.water.mat.set_shader_parameter(key, (mats[0] as ShaderMaterial).get_shader_parameter(key))
		mats.append(v.water.mat)
	if not calm:
		_drift = fposmod(_drift + delta * 0.011, 512.0)
	_turn = (_turn + 1) % 6
	if _turn == 0 or _paint > 0:
		_tell("clouds", Vector2(_drift, _clouds))
	if _paint > 0:
		_paint -= 1
		if _paint > 0:
			still.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:   # only now: a picture that is being painted must not be read by what paints it
			MeshKit.material().set_shader_parameter("still_map", still.get_texture())


## The material of the models is shared with whatever comes next.
func _exit_tree() -> void:
	for key: String in KEYS + ["clouds"] as Array[String]:
		MeshKit.material().set_shader_parameter(key, null)
