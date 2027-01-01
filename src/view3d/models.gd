extends RefCounted
## Every model of the 3D view by name: models/<name>.gd builds it, this file keeps the finished mesh.
## A model file has SIZE (metres), TRIS (its budget), VARIANTS and  static func build(k: MeshKit, variant := 0).

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const LIST := {
	"big_ship": preload("res://src/view3d/models/big_ship.gd"),
	"small_ship": preload("res://src/view3d/models/small_ship.gd"),
	"light_boat": preload("res://src/view3d/models/light_boat.gd"),
	"soldier_viet": preload("res://src/view3d/models/soldier_viet.gd"),
	"soldier_han": preload("res://src/view3d/models/soldier_han.gd"),
	"officer_han": preload("res://src/view3d/models/officer_han.gd"),
	"hero": preload("res://src/view3d/models/hero.gd"),
	"boss": preload("res://src/view3d/models/boss.gd"),
	"stake": preload("res://src/view3d/models/stake.gd"),
	"drum_flag": preload("res://src/view3d/models/drum_flag.gd"),
	"tree": preload("res://src/view3d/models/tree.gd"),
	"mangrove": preload("res://src/view3d/models/mangrove.gd"),
	"hill": preload("res://src/view3d/models/hill.gd"),
	"sky": preload("res://src/view3d/models/sky.gd"),
	"egret": preload("res://src/view3d/models/egret.gd"),
	"house": preload("res://src/view3d/models/house.gd"),
	"projectile": preload("res://src/view3d/models/projectile.gd"),
	"drop": preload("res://src/view3d/models/drop.gd"),
}

static var _mesh := {}    # "name/variant" -> ArrayMesh
static var _tris := {}    # ... -> triangles, without the ink line


## The script of a model; those outside LIST are loaded by file name the first time somebody asks.
static func file(id: String) -> GDScript:
	return LIST[id] if LIST.has(id) else load("res://src/view3d/models/%s.gd" % id)


static func mesh(id: String, variant := 0) -> ArrayMesh:
	var key := "%s/%d" % [id, variant]
	if not _mesh.has(key):
		var k := MeshKit.new()
		file(id).build(k, variant)
		_mesh[key] = k.commit()
		_tris[key] = k.tris
	return _mesh[key]


static func tris(id: String, variant := 0) -> int:
	mesh(id, variant)
	return _tris["%s/%d" % [id, variant]]


static func variants(id: String) -> int:
	return file(id).VARIANTS


## Forget every mesh (tests, and the model room after a script was changed).
static func clear() -> void:
	_mesh.clear()
	_tris.clear()
