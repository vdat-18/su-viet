extends SceneTree
## Headless tests for src/core/grade_path.gd, grades.json, the gr_ strings and the screen
## (the save is not written).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/grade_tests.gd --quit-after 3000

var G: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	G = load("res://src/core/grade_path.gd")
	var tests: Array[Callable] = [t_data, t_lessons, t_next, t_ui_keys, t_screen]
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


func _ids() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))


func t_data() -> Array:
	var e: Array = []
	var d: Dictionary = G.load_data()
	var all := _ids()
	var school: Dictionary = {}
	for i in range(1, 10):
		var g := str(i)
		var list: Array = d.get(g, {}).get("episodes", [])
		if list.is_empty():
			e.append("grade %s is empty" % g)
		var last := -1
		for id in list:
			if all.find(id) <= last:
				e.append("grade %s: unknown, repeated or out of order: %s" % [g, id])
			last = all.find(id)
			if i >= 6:
				school[id] = true
		var want := "intro" if i <= 3 else ("topics" if i <= 5 else "period")
		if G.kind(d, g) != want:
			e.append("grade %s kind" % g)
	if school.size() != all.size():
		e.append("grades 6-9 cover %d of %d episodes" % [school.size(), all.size()])
	return e


func t_lessons() -> Array:
	var d := {"7": {"kind": "period", "episodes": ["b", "gone", "c"]}}
	if G.lessons(d, "7", ["a", "b", "c"]) != ["b", "c"]:
		return ["unknown ids must be dropped"]
	if G.lessons(d, "all", ["a", "b"]) != ["a", "b"] or G.lessons(d, "12", ["a"]) != []:
		return ["all / unknown grade wrong"]
	return [] if G.valid(d, "all") and G.valid(d, "7") and not G.valid(d, "") else ["valid wrong"]


func t_next() -> Array:
	var ids := ["a", "b", "c"]
	if G.next_id(ids, {}) != "a" or G.next_id(ids, {"a": true, "c": true}) != "b":
		return ["next is the first unfinished"]
	if G.next_id(ids, {"a": true, "b": true, "c": true}) != "":
		return ["all done gives empty"]
	return [] if G.done_count(ids, {"a": true, "z": true}) == 1 else ["done_count wrong"]


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/grade.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/grade.gd")
	var re := RegEx.create_from_string("\"(gr_[a-z_]+)\"")
	for m in re.search_all(src):
		var k := m.get_string(1)
		if not k.ends_with("_") and not d.has(k):
			e.append("missing ui key " + k)
	for kind in ["intro", "topics", "period", "all"]:
		if not d.has("gr_note_" + kind):
			e.append("missing note " + kind)
	for k: String in d:
		if not k.begins_with("gr_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e


## Builds the picker and every grade's page; every button must be at least 56 px high.
func t_screen() -> Array:
	var e: Array = []
	var views: Array = [{"pick": true}, {"grade": "all"}]
	for i in range(1, 10):
		views.append({"grade": str(i)})
	var screen: GDScript = load("res://src/ui/grade.gd")
	if screen == null or not screen.can_instantiate():
		return ["grade.gd does not compile"]
	for a: Dictionary in views:
		var n: Control = screen.new()
		n.set("args", a)
		root.add_child(n)
		var buttons := n.find_children("*", "Button", true, false)
		if buttons.size() < 3:
			e.append("%s: only %d buttons" % [str(a), buttons.size()])
		for b: Button in buttons:
			if b.custom_minimum_size.y < 56.0:
				e.append("%s: small button %s" % [str(a), b.text])
		root.remove_child(n)
		n.free()
	return e
