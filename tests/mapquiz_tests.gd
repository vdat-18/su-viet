extends SceneTree
## Headless unit tests for the place-the-pin game (src/core/mapquiz_gen.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/mapquiz_tests.gd --quit-after 3000
## Exit code is non-zero when anything fails. Reads game data only; nothing is saved.

var MG: GDScript = null
var _pass := 0
var _fail := 0
var _data: Node


func _initialize() -> void:
	await process_frame
	MG = load("res://src/core/mapquiz_gen.gd")
	_data = root.get_node("Data")
	var tests: Array[Callable] = [
		test_km, test_projection_roundtrip, test_stars, test_points, test_pool, test_session,
		test_eras, test_uncertain_generous, test_pin_km, test_ui_keys,
	]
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


func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


func test_km() -> Array:
	var e: Array = []
	_chk(e, MG.km(21.0, 105.8, 21.0, 105.8) == 0.0, "same point is 0 km")
	# 1 degree of latitude is about 111 km
	_chk(e, absf(MG.km(20.0, 105.0, 21.0, 105.0) - 111.2) < 1.0, "1 deg lat ~ 111 km")
	# Hanoi (21.03, 105.85) to Saigon (10.77, 106.7): roughly 1,150 km
	var d: float = MG.km(21.03, 105.85, 10.77, 106.7)
	_chk(e, d > 1100.0 and d < 1200.0, "Hanoi-Saigon %f" % d)
	return e


func test_projection_roundtrip() -> Array:
	var e: Array = []
	for size in [Vector2(430, 430), Vector2(800, 500), Vector2(300, 700)]:
		for ll in [[21.03, 105.85], [10.77, 106.7], [16.47, 107.58], [8.0, 102.0]]:
			var px: Vector2 = MG.project(ll[0], ll[1], size)
			var back: Array = MG.unproject(px, size)
			_chk(e, absf(back[0] - ll[0]) < 0.001 and absf(back[1] - ll[1]) < 0.001, "round trip %s %s" % [str(size), str(ll)])
	var c: Array = MG.unproject(Vector2(215, 215), Vector2(430, 430))
	_chk(e, absf(c[0] - 15.65) < 0.01 and absf(c[1] - 109.0) < 0.01, "map centre is the middle of the view")
	return e


func test_stars() -> Array:
	var e: Array = []
	_chk(e, MG.stars(0.0) == 3, "0 km = 3 stars")
	_chk(e, MG.stars(60.0) == 3, "60 km = 3 stars")
	_chk(e, MG.stars(61.0) == 2, "61 km = 2 stars")
	_chk(e, MG.stars(140.0) == 2, "140 km = 2 stars")
	_chk(e, MG.stars(141.0) == 1, "141 km = 1 star")
	_chk(e, MG.stars(280.0) == 1, "280 km = 1 star")
	_chk(e, MG.stars(281.0) == 0, "281 km = 0 stars")
	_chk(e, MG.stars(1000.0) == 0, "1000 km = 0 stars")
	return e


func test_points() -> Array:
	var e: Array = []
	_chk(e, MG.points(0.0) == 100 and MG.points(60.0) == 100, "full marks inside the first radius")
	_chk(e, MG.points(700.0) == 0 and MG.points(5000.0) == 0, "no marks far away")
	var prev := 101
	for k in range(0, 800, 20):
		var p: int = MG.points(float(k))
		_chk(e, p <= prev and p >= 0 and p <= 100, "points fall steadily at %d km (%d)" % [k, p])
		prev = p
	_chk(e, MG.points(280.0) > 0, "a 1-star answer still earns something")
	return e


func test_pool() -> Array:
	var e: Array = []
	var pool: Array = MG.pool()
	_chk(e, pool.size() >= 25, "pool has %d places" % pool.size())
	var seen := {}
	for r: Dictionary in pool:
		_chk(e, not seen.has(r["id"]), "duplicate id %s" % r["id"])
		seen[r["id"]] = true
		_chk(e, r["lat"] > 7.0 and r["lat"] < 24.0 and r["lon"] > 101.0 and r["lon"] < 117.0, "%s coordinates inside the map" % r["id"])
		for k in ["name", "clue", "era_name"]:
			_chk(e, str(r[k]["vi"]) != "" and str(r[k]["en"]) != "", "%s has vi and en %s" % [r["id"], k])
		_chk(e, _data.episode_by_id.has(r["ep"]), "%s episode exists" % r["id"])
		var p: Vector2 = MG.project(r["lat"], r["lon"], Vector2(430, 430))
		_chk(e, p.x >= 0 and p.y >= 0 and p.x <= 430 and p.y <= 430, "%s projects inside the map" % r["id"])
		for q in r["qids"]:
			_chk(e, _data.quiz.any(func(x): return x["id"] == q), "%s quiz id %s exists" % [r["id"], q])
	return e


func test_session() -> Array:
	var e: Array = []
	var a: Array = MG.session(5, 10)
	var b: Array = MG.session(5, 10)
	var c: Array = MG.session(6, 10)
	_chk(e, a.size() == 10, "10 rounds")
	var same := true
	var ids := {}
	for i in a.size():
		if a[i]["id"] != b[i]["id"]:
			same = false
		ids[a[i]["id"]] = true
	_chk(e, same, "same seed, same session")
	_chk(e, ids.size() == 10, "no repeated place")
	var diff := false
	for i in a.size():
		if a[i]["id"] != c[i]["id"]:
			diff = true
	_chk(e, diff, "another seed changes the session")
	_chk(e, MG.session(1, 10, "no such era").is_empty(), "unknown era gives no rounds")
	_chk(e, MG.session(1, 0).is_empty(), "n = 0 gives no rounds")
	return e


func test_eras() -> Array:
	var e: Array = []
	var eras: Array = MG.eras()
	_chk(e, eras.size() >= 5, "%d eras" % eras.size())
	var sum := 0
	for era: Dictionary in eras:
		sum += int(era["count"])
		_chk(e, MG.pool(era["id"]).size() == era["count"], "era %s count matches its pool" % era["id"])
		_chk(e, str(era["name"]["vi"]) != "" and str(era["name"]["en"]) != "", "era has both names")
	_chk(e, sum == MG.pool().size(), "eras cover every place exactly once")
	return e


func test_uncertain_generous() -> Array:
	var e: Array = []
	_chk(e, MG.stars(90.0, false) == 2 and MG.stars(90.0, true) == 3, "uncertain places get wider stars")
	_chk(e, MG.points(200.0, true) > MG.points(200.0, false), "uncertain places get more points at the same distance")
	return e


func test_pin_km() -> Array:
	var e: Array = []
	var size := Vector2(430, 430)
	var place := {"lat": 21.03, "lon": 105.85}
	var on: Vector2 = MG.project(21.03, 105.85, size)
	_chk(e, MG.pin_km(on, size, place) < 0.5, "pin on the place is 0 km")
	var off: Vector2 = on + Vector2(0, 20)
	var d: float = MG.pin_km(off, size, place)
	_chk(e, absf(d - 20.0 / MG.px_per_km(size)) < 2.0, "20 px south = %f km" % d)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/mapquiz.json"))
	_chk(e, j is Dictionary, "mapquiz.json parses")
	if j is Dictionary:
		for k in j:
			_chk(e, str(k).begins_with("mq_"), "%s has the mq_ prefix" % k)
			_chk(e, str(j[k].get("vi", "")) != "" and str(j[k].get("en", "")) != "", "%s has vi and en" % k)
			_chk(e, loc.t(k) != k, "%s is loaded by Loc" % k)
		var src := FileAccess.get_file_as_string("res://src/ui/mapquiz.gd")
		var re := RegEx.new()
		re.compile("\"(mq_[a-z_]+)\"")
		for m in re.search_all(src):
			_chk(e, j.has(m.get_string(1)), "key %s used by the screen exists" % m.get_string(1))
	return e
