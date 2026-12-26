extends SceneTree
## Headless tests for the story pictures: every card and story page has a painting, none is a flat stand-in, and the
## pictures of tools/compose_art.py keep the import settings of the others.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/story_art_tests.gd --quit-after 3000

const DIR := "res://assets/art/"
const FLAT := 60 * 1000  # bytes: a drawn stand-in is under 25 KB, a painting over 100 KB
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	var tests: Array[Callable] = [t_every_page_painted, t_opening, t_import_settings, t_modern_flag_only_after_1945]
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


func _episodes() -> Array:
	return root.get_node("Data").episodes


## Pictures of one episode: the card, then every page in order.
func _pictures(ep: Dictionary) -> Array:
	var out: Array = [str((ep.get("art", {}) as Dictionary).get("card", ""))]
	for part: String in ["intro", "outro"]:
		for b: Dictionary in ep.get(part, []):
			if b.has("art"):
				out.append(str(b["art"]))
	return out


func t_every_page_painted() -> Array:
	var errs: Array = []
	for ep: Dictionary in _episodes():
		for a: String in _pictures(ep):
			var f := FileAccess.open(DIR + a + ".webp", FileAccess.READ)
			if f == null:
				errs.append("%s: no picture %s" % [ep["id"], a])
			elif f.get_length() < FLAT:
				errs.append("%s: %s is a flat stand-in (%d bytes)" % [ep["id"], a, f.get_length()])
	return errs if _episodes().size() > 30 else ["episodes not loaded"]


## The first page of every episode names a picture.
func t_opening() -> Array:
	var errs: Array = []
	for ep: Dictionary in _episodes():
		var intro: Array = ep.get("intro", [])
		if intro.is_empty() or str((intro[0] as Dictionary).get("art", "")) == "":
			errs.append("%s opens without a picture" % ep["id"])
	return errs


func t_import_settings() -> Array:
	var errs: Array = []
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("sc") and f.ends_with(".webp.import"):
			var c := ConfigFile.new()
			if c.load(DIR + f) != OK or int(c.get_value("params", "compress/mode", 0)) != 1 or float(c.get_value("params", "compress/lossy_quality", 1.0)) > 0.45:
				errs.append("%s is not imported small (run tools/set_art_import.py 0.4 640)" % f)
	return errs


## The painting with the red flag and yellow star belongs to 1945 and later only.
func t_modern_flag_only_after_1945() -> Array:
	var errs: Array = []
	for ep: Dictionary in _episodes():
		if (_pictures(ep).has("ep06_lynamde_b10") or _pictures(ep).has("sc24_flag")) and not (str(ep["id"]).begins_with("ep25") or str(ep["id"]).begins_with("ep24") or str(ep["id"]).begins_with("ep26")):
			errs.append("%s shows the modern flag" % ep["id"])
	return errs
