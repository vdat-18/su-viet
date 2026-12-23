extends SceneTree
## Performance / leak regression driver for tools/perf_check.sh. Opens every route of src/main.gd SCENES
## (read at run time, so new routes are covered automatically) PASSES times, returning to the menu between opens.
## Run: godot --headless -s tools/perf_driver.gd -- [--passes=3] [--routes=a,b] [--fresh] [--out=FILE]
## Output lines parsed by perf_check.sh:
##   PERF|<route>|nodes=N|open_ms=a/b/c|dObj=x/y/z|dOrph=x/y/z|dNodes=x/y/z|ORDER
## dX of a pass = count after leaving the route (and settling) minus the count before opening it.
## Pass 1 warms caches (scripts, JSON, fonts), so the leak verdict uses passes 2 and later; orphans use all passes.
## The save is never touched: perf_check.sh points APPDATA at a scratch directory.

var passes := 3
var only: PackedStringArray = []
var fresh := false
var main: Node
var _save: Node
var _data: Node
const SETTLE := 4  # frames to let queue_free() and tweens finish


func _initialize() -> void:
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--passes="): passes = maxi(2, int(a.substr(9)))
		elif a.begins_with("--routes="): only = a.substr(9).split(",")
		elif a == "--fresh": fresh = true
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _count(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		c += _count(k)
	return c


func _args_for(route: String) -> Dictionary:
	var eps: Array = _data.episodes
	var ep1: String = str(eps[0]["id"]) if eps.size() > 0 else "ep01_hongbang"
	match route:
		"story":
			return {"episode": ep1, "beats": "intro", "then": "timeline"}
		"run":
			return {"episode": ep1}
		"results":
			return {"episode": ep1, "win": true, "stars": 2, "kills": 12, "quiz_right": 3, "quiz_total": 4, "merit": 20, "time": 95}
	return {"back": "settings"}


func _run() -> void:
	_save.set_v("lang", "vi")
	_save.set_v("music", 0.0)
	_save.set_v("sfx", 0.0)
	_save.set_v("voice", false)
	root.get_node("Loc").lang = "vi"
	if not fresh:
		# progressed save: some leaks only show once episodes are done (era pickers, review, album ...)
		var ids: Array = []
		for ep in _data.episodes:
			ids.append(str(ep["id"]))
		for i in ids.size():
			_save.mark_done(ids[i], 1 + i % 3)
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await _wait(5)
	var routes: Array = main.SCENES.keys()
	var lines: Array = []
	for route: String in routes:
		if not only.is_empty() and not only.has(route):
			continue
		var ms: Array = []
		var d_obj: Array = []
		var d_orph: Array = []
		var d_node: Array = []
		var nodes := 0
		var failed := false
		for p in passes:
			main._swap("menu", {})
			await _wait(SETTLE)
			var o0 := int(Performance.get_monitor(Performance.OBJECT_COUNT))
			var r0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			var n0 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var t0 := Time.get_ticks_usec()
			main._swap(route, _args_for(route).duplicate(true))
			await _wait(2)
			ms.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1))
			if not is_instance_valid(main.current):
				failed = true
				break
			nodes = _count(main.current)
			await _wait(3)
			main._swap("menu", {})
			await _wait(SETTLE)
			d_obj.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)) - o0)
			d_orph.append(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - r0)
			d_node.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - n0)
		if failed:
			print("PERF|%s|FAILED_TO_OPEN" % route)
			continue
		print("PERF|%s|nodes=%d|open_ms=%s|dObj=%s|dOrph=%s|dNodes=%s" % [route, nodes, "/".join(ms.map(func(x): return str(x))), "/".join(d_obj.map(func(x): return str(x))), "/".join(d_orph.map(func(x): return str(x))), "/".join(d_node.map(func(x): return str(x)))])
	print("PERF_DONE|routes=%d" % routes.size())
	quit(0)
