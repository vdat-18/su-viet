extends SceneTree
## Headless tests for the boss hooks of src/game/run.gd: the true / legend / fiction badge and the wall-leap watchdog.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/run_boss_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _initialize() -> void:
	await process_frame
	var R: GDScript = load("res://src/game/run.gd")
	var U: GDScript = load("res://src/game/unit.gd")
	var want := {"ep00_tiensu_dongson": "fiction", "ep01_hongbang": "legend", "ep11_bachdang938": "true",
		"ep21_quangtrung1789": "true", "ep27_doimoi1986": "", "ep25_dienbienphu1954": ""}
	for id: String in want:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % id))
		_check(R.boss_kind(d) == want[id], "badge %s: got '%s'" % [id, R.boss_kind(d)])
	_check(R.boss_kind({}) == "", "badge: no data shows nothing")
	var run: Node = R.new()
	var e: Node = U.new()
	var t := 0.0
	var leapt := false
	while t < 8.0 and not leapt:  # pushing at a wall: the distance never drops
		leapt = run._boss_leap(e, 0.1, 500.0, Vector2(80, 0))
		t += 0.1
	_check(leapt and t > 5.0, "a stalled boss leaps after 5 s (t=%.1f)" % t)
	e.free()
	e = U.new()
	var d := 900.0
	for i in 100:
		d -= 8.0
		_check(not run._boss_leap(e, 0.1, d, Vector2(80, 0)), "a boss that gets closer never leaps")
	e.free()
	run.free()
	print("---- %s, %d failed" % ["done", _fail])
	quit(0 if _fail == 0 else 1)
