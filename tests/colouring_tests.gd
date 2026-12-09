extends SceneTree
## Headless tests for src/core/colour_logic.gd and the tm_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/colouring_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/colour_logic.gd")
	var tests: Array[Callable] = [t_shapes, t_tappable, t_hit, t_paint_undo_clear, t_arrows, t_ui_keys]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func t_shapes() -> Array:
	var e: Array = []
	for id: String in L.PICTURES:
		var r: Array = L.regions(id)
		if r.size() < 10:
			e.append(id + ": too few parts")
		for i in r.size():
			if Geometry2D.triangulate_polygon(r[i]["poly"]).is_empty():
				e.append("%s part %d cannot be filled" % [id, i])
	return e


## Every part shows, with room for a finger around its best point.
func t_tappable() -> Array:
	var e: Array = []
	for id: String in L.PICTURES:
		var points: Array = L.anchors(L.regions(id))
		for i in points.size():
			if float(points[i]["room"]) < 20.0:
				e.append("%s part %d is too small (%.0f)" % [id, i, points[i]["room"]])
	return e


func t_hit() -> Array:
	var r: Array = L.regions("drum")
	if L.region_at(r, Vector2(-5, -5)) != -1 or L.region_at(r, Vector2(5, 5)) != 0:
		return ["outside / background wrong"]
	if L.region_at(r, Vector2(450, 300)) <= L.region_at(r, Vector2(450, 592)):
		return ["the topmost part must win"]
	return []


func t_paint_undo_clear() -> Array:
	var s: Array = L.blank_state(3)
	var h: Array = []
	if L.paint(s, h, -1, 0) or L.paint(s, h, 3, 0) or L.paint(s, h, 0, 99) or L.undo(s, h) or L.clear(s, h):
		return ["invalid action accepted"]
	if not L.paint(s, h, 0, 2) or L.paint(s, h, 0, 2) or h.size() != 1:
		return ["repainting the same colour must not add an undo step"]
	L.paint(s, h, 1, 4)
	if not L.clear(s, h) or s != [-1, -1, -1]:
		return ["clear failed"]
	L.undo(s, h)
	if s != [2, 4, -1]:
		return ["undo after clear: %s" % str(s)]
	L.undo(s, h)
	L.undo(s, h)
	return [] if s == [-1, -1, -1] and h.is_empty() else ["undo to the start: %s" % str(s)]


## Arrow keys alone can reach every part from the middle.
func t_arrows() -> Array:
	var e: Array = []
	for id: String in L.PICTURES:
		var r: Array = L.regions(id)
		var points: Array = L.anchors(r)
		var seen := {L.region_at(r, L.SIZE * 0.5): true}
		var todo: Array = seen.keys()
		while not todo.is_empty():
			var at: int = todo.pop_back()
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var to: int = L.neighbour(points, at, d)
				if to >= 0 and not seen.has(to):
					seen[to] = true
					todo.append(to)
		for i in r.size():
			if not seen.has(i):
				e.append("%s part %d not reachable" % [id, i])
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/colouring.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/colouring.gd") + FileAccess.get_file_as_string("res://src/core/colour_logic.gd")
	var re := RegEx.create_from_string("\"(tm_[a-z_]+)\"")
	var wanted: Array = []
	for m in re.search_all(src):
		if not m.get_string(1).ends_with("_"):
			wanted.append(m.get_string(1))
	for id: String in L.PICTURES:
		wanted.append_array(["tm_p_" + id, "tm_a_" + id])
	for k: String in wanted:
		if not d.has(k):
			e.append("missing ui key " + k)
	for k: String in d:
		if not k.begins_with("tm_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e
