extends RefCounted
## Every model of the 3D view by name: models/<name>.gd builds it, this file keeps the finished mesh. Loaded by file name
## the first time somebody asks, so a battle compiles only its own.
## A model file has SIZE (metres), TRIS (its budget), VARIANTS and  static func build(k: MeshKit, variant := 0).
## A model (or a variant) that does not exist yet is a grey block of about the right size, and is named in `missing`: never
## the soldier of another age.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const DIR := "res://src/view3d/models/"
## What Bạch Đằng 938 needs: the model room starts with these. All the others: all().
const LIST: Array[String] = ["big_ship", "small_ship", "light_boat", "soldier_viet", "soldier_han", "officer_han", "hero", "boss", "stake",
	"drum_flag", "tree", "mangrove", "hill", "sky", "egret", "house", "projectile", "drop"]
const GREY := Color("9a9a9a")
const BLOCKS := {   # sizes of what may still be missing; everybody else counts as a person
	"sampan": Vector3(1.6, 1.0, 7.0), "raft": Vector3(4.0, 1.2, 8.0), "junk": Vector3(5.0, 8.0, 18.0), "trade_ship": Vector3(5.0, 7.0, 16.0),
	"siam_boat": Vector3(2.4, 2.2, 11.0), "steam_ship": Vector3(6.0, 10.0, 26.0), "small_ship": Vector3(2.6, 4.2, 7.6), "big_ship": Vector3(5.2, 9.0, 15.5),
	"light_boat": Vector3(2.3, 1.6, 8.6), "jetty": Vector3(4.0, 1.0, 8.0), "bridge": Vector3(4.0, 1.5, 10.0), "wall": Vector3(4.0, 2.4, 1.0),
	"gate": Vector3(8.0, 6.0, 3.0), "hut": Vector3(5.0, 3.6, 4.0), "tent": Vector3(4.0, 2.6, 3.0), "tower": Vector3(2.4, 6.0, 2.4), "granary": Vector3(4.0, 3.4, 3.0),
	"hall": Vector3(10.0, 6.0, 6.0), "fort": Vector3(9.0, 4.0, 6.0), "trench": Vector3(4.0, 0.6, 1.6), "rock": Vector3(1.0, 0.8, 1.0), "tree": Vector3(3.0, 6.0, 3.0),
	"tree_light": Vector3(2.4, 5.0, 2.4), "reeds": Vector3(1.0, 1.4, 1.0), "stake": Vector3(0.4, 4.0, 0.4), "tiger": Vector3(1.0, 1.2, 2.6), "beast": Vector3(0.7, 1.0, 1.6),
	"elephant": Vector3(2.0, 3.0, 4.4), "horse": Vector3(0.7, 1.7, 2.4),
}

static var _src := {}     # name -> script, null when there is none
static var _mesh := {}    # "name/variant" -> ArrayMesh
static var _tris := {}    # ... -> triangles, without the ink line
static var missing: Array[String] = []    # asked for and not there


## The script of a model, null if there is none.
static func file(id: String) -> GDScript:
	if not _src.has(id):
		var f: GDScript = load(DIR + id + ".gd") if id != "" and ResourceLoader.exists(DIR + id + ".gd") else null
		_src[id] = f if f != null and f.can_instantiate() else null   # one that does not compile counts as missing
	return _src[id]


static func has(id: String, variant := 0) -> bool:
	return file(id) != null and variant >= 0 and variant < int(file(id).VARIANTS)


static func mesh(id: String, variant := 0) -> ArrayMesh:
	var key := "%s/%d" % [id, variant]
	if not _mesh.has(key):
		var k := MeshKit.new()
		if has(id, variant):
			file(id).build(k, variant)
		else:
			if not missing.has(key):
				missing.append(key)
				push_warning("3D: no model %s, a grey block stands there" % key)
			var s: Vector3 = BLOCKS.get(id, Vector3(0.7, 1.7, 0.5))
			k.tone = GREY
			k.box(s, Vector3(0, s.y * 0.5, 0))
		_mesh[key] = k.commit()
		_tris[key] = k.tris
	return _mesh[key]


static func tris(id: String, variant := 0) -> int:
	mesh(id, variant)
	return _tris["%s/%d" % [id, variant]]


static func variants(id: String) -> int:
	return int(file(id).VARIANTS) if file(id) != null else 0


## A constant of the model file (HERO_AT, SIZE ...), or what you say instead.
static func trait_of(id: String, name: String, or_else: Variant) -> Variant:
	var f := file(id)
	return f.get_script_constant_map().get(name, or_else) if f != null else or_else


## Every model there is, by name (the model room, tests).
static func all() -> Array[String]:
	var out: Array[String] = []
	for f: String in ResourceLoader.list_directory(DIR):
		if f.ends_with(".gd"):
			out.append(f.get_basename())
	out.sort()
	return out


## Another battle: forget the meshes it does not use, or a whole journey would keep those of 38 battles.
static func keep(keys: Array) -> void:
	for key: String in _mesh.keys():
		if not keys.has(key) and not LIST.has(key.get_slice("/", 0)):
			_mesh.erase(key)
			_tris.erase(key)


## Forget every mesh (tests, and the model room after a script was changed).
static func clear() -> void:
	_mesh.clear()
	_tris.clear()
	_src.clear()
	missing.clear()
