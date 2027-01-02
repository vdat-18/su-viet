extends Node3D
## A turntable for the models (dev only, ?args=--scene=model_room). One model:  --model=big_ship/1  with --act=row and
## --turn=45 (degrees; else it turns by itself). Without --model: every model and variant side by side.
## --model=sheet:soldier_viet.soldier_han : every variant in a row of poses (--act=low looks from lower down).
## --model=row:hut/0.hut/3~gate/2  things side by side on grass, seen from as high as in a battle; right = the next page after ~
## Keys: left / right = other model, up / down = other action, space = stop turning.

const Coords := preload("res://src/view3d/coords.gd")
const Models := preload("res://src/view3d/models.gd")
const Batch := preload("res://src/view3d/batch.gd")
const ACTS := ["idle", "walk", "row", "aim", "strike", "hurt", "fall", "wreck"]

var args: Dictionary = {}
var cam: Camera3D
var info: Label
var keys: Array[String] = []
var at := 0              # which one; -1 = all of them
var act := 0
var spin := true
var turn := 0.5
var _t := 0.0
var _shown: Array = []   # [Batch, Transform3D]


func _ready() -> void:
	for id: String in Models.LIST:
		for v in Models.variants(id):
			keys.append("%s/%d" % [id, v])
	cam = Camera3D.new()
	cam.fov = rad_to_deg(Coords.FOV)
	cam.near = 0.5
	cam.far = 400.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = UI.PAPER
	cam.environment = env
	add_child(cam)
	cam.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var layer := CanvasLayer.new()
	add_child(layer)
	info = UI.label("", 22, UI.INK)
	info.position = Vector2(24, 16)
	info.size = Vector2(1200, 80)
	layer.add_child(info)
	var want := str(args.get("model", ""))
	if want.begins_with("sheet:"):
		turn = deg_to_rad(float(args.get("turn", -35.0)))
		_sheet(want.substr(6).split("."))
		return
	if want.begins_with("row:"):
		_pages = want.substr(4).split("~")
		_page(0)
		return
	if want != "" and not Models.LIST.has(want.get_slice("/", 0)):   # a model of some other battle
		for v in Models.variants(want.get_slice("/", 0)):
			keys.append("%s/%d" % [want.get_slice("/", 0), v])
	at = -1 if want == "" else maxi(0, keys.find(want if want.contains("/") else want + "/0"))
	act = maxi(0, ACTS.find(str(args.get("act", "idle"))))
	if args.has("turn"):
		spin = false
		turn = deg_to_rad(float(args["turn"]))
	_fill()


func _exit_tree() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed():
		return
	if _pages.size() > 0:
		if (e as InputEventKey).keycode == KEY_RIGHT:
			_page((at + 1) % _pages.size())
		return
	if _rows.size() > 0:   # a sheet: right = the next one alone, space = turned by an eighth, up = from above / from low
		match (e as InputEventKey).keycode:
			KEY_RIGHT: at = wrapi(at + 1, -1, _rows.size())
			KEY_SPACE: turn += PI * 0.25
			KEY_UP: args["act"] = "" if str(args.get("act", "")) == "low" else "low"
			_: return
		_sheet(_rows if at < 0 else PackedStringArray([_rows[at]]))
		return
	match (e as InputEventKey).keycode:
		KEY_RIGHT: at = wrapi(at + 1, -1, keys.size())
		KEY_LEFT: at = wrapi(at - 1, -1, keys.size())
		KEY_UP: act = (act + 1) % ACTS.size()
		KEY_DOWN: act = posmod(act - 1, ACTS.size())
		KEY_SPACE: spin = not spin
		_: return
	_fill()


func _fill() -> void:
	for s: Array in _shown:
		s[0].queue_free()
	_shown.clear()
	var focus := Vector3.ZERO
	var size := 10.0
	if at >= 0:
		var b := _add(keys[at], Vector3.ZERO)
		var box := _box(b)
		focus = box.get_center()
		size = maxf(box.size.length(), 1.0)
		info.text = "%s   %s   %d triangles (budget %d)   %.1f x %.1f x %.1f m (w h l)" % [keys[at], ACTS[act], Models.tris(keys[at].get_slice("/", 0), int(keys[at].get_slice("/", 1))),
			Models.file(keys[at].get_slice("/", 0)).TRIS, box.size.x, box.size.y, box.size.z]
	else:   # rows by size: the big ones behind
		var x := 0.0
		var z := 0.0
		var deep := 0.0
		for key in keys:
			var small := 0.4 if key.begins_with("hill") else 1.0   # the hills would hide everything
			var size_: Vector3 = Models.file(key.get_slice("/", 0)).SIZE * small
			var w := maxf(size_.x, size_.z * 0.55) + 1.5
			if x + w > 46.0:
				x = 0.0
				z += deep + 2.0
				deep = 0.0
			_add(key, Vector3(x + w * 0.5, 0, z), small)
			x += w
			deep = maxf(deep, size_.z * 0.9)
		focus = Vector3(23, 2, z * 0.5)
		size = 46.0
		info.text = "%d models, %s" % [keys.size(), ACTS[act]]
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(50.0 if at < 0 else 28.0)), Vector3.ZERO)
	cam.position = focus + cam.basis.z * size * (1.65 if at < 0 else 1.75)


## People side by side, frozen in poses: what a battle shows at a glance, and whether a movement reads.
const POSES := [[0, 0.2, 0.0], [1, 0.25, 0.0], [1, 0.5, 0.0], [2, 0.25, 0.0], [2, 0.75, 0.0], [3, 0.2, 0.98], [4, 0.2, 0.34], [4, 0.2, 0.5], [5, 0.2, 0.2], [6, 0.2, 0.45], [6, 0.2, 0.95]]
var _rows := PackedStringArray()

func _sheet(ids: PackedStringArray) -> void:
	set_process(false)
	for s: Array in _shown:
		s[0].queue_free()
	_shown.clear()
	var list := PackedStringArray()
	for id in ids:
		if id.contains("/"):
			list.append(id)
		else:
			for v in Models.variants(id):
				list.append("%s/%d" % [id, v])
	if _rows.is_empty():
		_rows = list
	for r in list.size():
		var b := _add(list[r], Vector3.ZERO)
		b.begin()
		for i in POSES.size():
			b.add(Transform3D(Basis(Vector3.UP, turn), Vector3(i * 2.6, 0, r * 3.3)), Color.WHITE, Color(POSES[i][1], POSES[i][0] + POSES[i][2], 0, 0.3))
		b.flush()
	var low := str(args.get("act", "")) == "low"
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(18.0 if low else 50.0)), Vector3.ZERO)
	cam.position = Vector3(13.0, 0.9, (list.size() - 1) * 1.65) + cam.basis.z * (maxf(28.0, list.size() * 5.6))


var _pages := PackedStringArray()

## Buildings as a battle shows them: its tilt, its lens, a soldier for the size.
func _page(n: int) -> void:
	set_process(false)
	at = n
	for s: Array in _shown:
		s[0].queue_free()
	_shown.clear()
	var x := 0.0
	var z := 0.0
	var deep := 0.0
	var wide := 0.0
	var spots := []
	for id in _pages[n].split("."):
		var v := id.get_slice("/", 1).to_int()
		var s: Vector3 = Models.trait_of(id.get_slice("/", 0), "SIZES", [])[v] if (Models.trait_of(id.get_slice("/", 0), "SIZES", []) as Array).size() > v else Models.trait_of(id.get_slice("/", 0), "SIZE", Vector3.ONE * 6)
		if x + s.x > 46.0:
			x = 0.0
			z += deep + 5.0
			deep = 0.0
		spots.append([id, Vector3(x + s.x * 0.5, 0, z)])
		info.text += "%s %d   " % [id, Models.tris(id.get_slice("/", 0), v)]
		x += s.x + 2.5
		wide = maxf(wide, x)
		deep = maxf(deep, s.z)
	info.text = ", ".join(_pages[n].split("."))
	for q: Array in spots:
		_add(q[0], q[1])
	_add("soldier_viet", Vector3(-2.0, 0, 3.0), 2.7)
	var k := Models.MeshKit.new()
	k.tone = Color("93a860")
	k.line = 0.0
	k.box(Vector3(300, 0.1, 300), Vector3(0, -0.05, 0))
	var g := Batch.new(k.commit(), 1)
	add_child(g)
	_shown.append([g, Transform3D()])
	for s: Array in _shown:
		s[0].begin()
		s[0].add(Transform3D((s[1] as Transform3D).basis * Basis(Vector3.UP, deg_to_rad(float(args.get("turn", 12)))), s[1].origin), Color.WHITE, Color(0, 0, 0, 0.3))
		s[0].flush()
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -Coords.TILT), Vector3.ZERO)
	cam.position = Vector3(wide * 0.5 - 2.0, 2.0, z * 0.5) + cam.basis.z * clampf(maxf(wide * 0.95, z * 1.6 + 22.0), 14.0, 90.0)


func _box(b: Batch) -> AABB:
	return b.multimesh.mesh.get_aabb()


func _add(key: String, p: Vector3, size := 1.0) -> Batch:
	var b := Batch.new(Models.mesh(key.get_slice("/", 0), int(key.get_slice("/", 1))), 1)
	add_child(b)
	_shown.append([b, Transform3D(Basis.from_scale(Vector3.ONE * size), p)])
	return b


func _process(delta: float) -> void:
	_t += delta
	if spin:
		turn += delta * 0.7
	var beat := fposmod(_t * (1.0 if act == 1 or act == 2 else 0.25), 1.0)
	var k := 0.0 if act < 3 else (float(args["at"]) if args.has("at") else minf(fposmod(_t * 0.8, 1.3), 0.98))   # --at=0.4 holds the action there
	for s: Array in _shown:
		var x: Transform3D = s[1]
		s[0].begin()
		s[0].add(Transform3D(Basis(Vector3.UP, turn) * x.basis, x.origin), Color.WHITE, Color(beat, act + k, 0.0, 0.3 + float(args.get("hung", 0))))
		s[0].flush()
