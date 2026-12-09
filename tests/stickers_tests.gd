extends SceneTree
## Headless tests for src/core/sticker_logic.gd and the sk_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/stickers_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0
const EPS := [{"id": "ep01", "art": {"card": "ep01_hongbang_card"}}, {"id": "ep02", "art": {}}]


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/sticker_logic.gd")
	var tests: Array[Callable] = [t_catalog, t_new_player, t_earned, t_kept, t_roundtrip, t_junk, t_edit, t_hit, t_ui_keys]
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


func t_catalog() -> Array:
	var ids := {}
	for s: Dictionary in L.catalog(EPS):
		if ids.has(s["id"]) or "@" in s["id"]:
			return ["bad id " + s["id"]]
		ids[s["id"]] = true
		if s["art"] != "" and not ResourceLoader.exists("res://assets/art/%s.webp" % s["art"]) \
				and not ResourceLoader.exists("res://assets/art/%s.png" % s["art"]):
			return ["missing art " + s["art"]]
		if s["art"] == "" and s["shape"] == "":
			return ["nothing to draw: " + s["id"]]
	return [] if ids.has("ep_ep01") and not ids.has("ep_ep02") else ["episode stickers wrong"]


func t_new_player() -> Array:
	var got: Array = L.earned({}, L.catalog(EPS))["got"]
	return [] if got == ["lotus", "cloud", "fish"] else ["starters: %s" % str(got)]


func t_earned() -> Array:
	var save := {"done": {"ep01": true}, "stars": {"ep01": 3.0}, "drum_best": 5.0, "jigsaw_best": {"3x2": 4},
		"daily_streak": 3, "seasons_done": ["a", "b", "c"]}
	var got: Array = L.earned(save, L.catalog(EPS))["got"]
	var e: Array = []
	for id: String in ["ep_ep01", "flag", "star", "medal", "drum", "kite", "puzzle", "sun", "bamboo", "lantern", "blossom"]:
		if not got.has(id):
			e.append("not earned " + id)
	if got.has("boat") or got.has("hero"):
		e.append("earned too early")
	var junk: Array = L.earned({"done": 3, "stars": [], "drum_best": "x", "seasons_done": 1}, L.catalog(EPS))["got"]
	if junk.size() != 3:
		e.append("junk save earns %s" % str(junk))
	return e


func t_kept() -> Array:
	var r: Dictionary = L.earned({"stickers_got": ["bamboo", "lotus"], "daily_streak": 0}, L.catalog(EPS))
	if not r["got"].has("bamboo") or r["got"].count("lotus") != 1 or r["fresh"] != ["cloud", "fish"]:
		return ["stored stickers: %s" % str(r)]
	return []


func t_roundtrip() -> Array:
	var cat: Array = L.catalog(EPS)
	var items: Array = []
	L.place(items, "lotus", Vector2(0.25, 0.5))
	L.place(items, "ep_ep01", Vector2(-1, 2))
	var s: Array = L.serialize(items)
	if s != ["lotus@250@500", "ep_ep01@0@1000"]:
		return ["serialize: %s" % str(s)]
	var back: Array = L.parse(JSON.parse_string(JSON.stringify(s)), cat)
	if L.serialize(back) != s:
		return ["parse: %s" % str(back)]
	var T: GDScript = load("res://src/core/transfer.gd")
	for e: String in s:
		if not T._is_id(e):
			return ["transfer code would refuse " + e]
	return []


func t_junk() -> Array:
	var cat: Array = L.catalog(EPS)
	for bad: Variant in [null, 3, "x", {}, [3, "lotus", "nope@1@1", "lotus@a@1", "lotus@1@2@3"]]:
		if not L.parse(bad, cat).is_empty():
			return ["accepted %s" % str(bad)]
	var many: Array = []
	many.resize(200)
	many.fill("lotus@1@1")
	return [] if L.parse(many, cat).size() == L.MAX_PLACED else ["no cap"]


func t_edit() -> Array:
	var items: Array = []
	for i in L.MAX_PLACED:
		L.place(items, "lotus", Vector2.ZERO)
	if L.place(items, "fish", Vector2.ZERO):
		return ["placed past the cap"]
	items = []
	L.place(items, "lotus", Vector2.ZERO)
	L.place(items, "fish", Vector2.ONE)
	if L.move(items, 0, Vector2(0.5, 0.5)) != 1 or items[1]["id"] != "lotus" or items.size() != 2:
		return ["move should bring to the top: %s" % str(items)]
	return [] if L.move(items, 5, Vector2.ZERO) == -1 else ["bad index"]


func t_hit() -> Array:
	var items: Array = [L.item("lotus", Vector2(0.5, 0.5)), L.item("fish", Vector2(0.5, 0.5))]
	var size := Vector2(800, 600)
	if L.hit(items, Vector2(410, 300), size, 50) != 1:
		return ["topmost wins"]
	return [] if L.hit(items, Vector2(10, 10), size, 50) == -1 else ["empty spot"]


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/stickers.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/stickers.gd")
	var re := RegEx.create_from_string("\"(sk_[a-z_]+)\"")
	for m in re.search_all(src):
		var k := m.get_string(1)
		if not k.ends_with("_") and not d.has(k):
			e.append("missing ui key " + k)
	for s: Dictionary in L.catalog():
		for k: String in ["sk_n_" + s["id"], "sk_how_" + s["need"]]:
			if not d.has(k):
				e.append("missing ui key " + k)
	for k: String in d:
		if not k.begins_with("sk_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e
