extends SceneTree
## Headless tests for src/core/guess_year.gd, its data (src/data/guess_year.json) and strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/guess_year_tests.gd --quit-after 3000
## Fails when a bank entry has no source episode / codex card, or its date is not written in that card.

var G: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	G = load("res://src/core/guess_year.gd")
	var tests: Array[Callable] = [t_bank_sources, t_bank_size, t_scale, t_parse, t_score, t_disputed, t_miss,
		t_daily, t_share, t_bands, t_strings, t_screen]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _ev(year: int, label: String = "true", year_to: int = -99999) -> Dictionary:
	return {"id": "x", "year": year, "year_to": year if year_to == -99999 else year_to, "label": label}


func t_bank_sources() -> Array:
	return G.problems()


func t_bank_size() -> Array:
	var n: int = G.bank().size()
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(G.PATH))
	var errs: Array = []
	if n < 80:
		errs.append("only %d events (need 80+)" % n)
	if raw is Dictionary and (raw as Dictionary).get("events", []).size() != n:
		errs.append("some entries were skipped as invalid")
	return errs


func t_scale() -> Array:
	var errs: Array = []
	if G.year_at(0.0) != G.YEAR_MIN or G.year_at(1.0) != G.YEAR_MAX:
		errs.append("ends")
	for y in [-2879, -258, -179, 0, 40, 938, 1010, 1288, 1428, 1789, 1945, 2025]:
		var back: int = G.year_at(G.pos_of(y))
		if absi(back - y) > 1:
			errs.append("round trip %d -> %d" % [y, back])
	var prev := -1.0
	for y in range(G.YEAR_MIN, G.YEAR_MAX + 1, 7):
		var p: float = G.pos_of(y)
		if p < prev:
			errs.append("pos_of is not increasing at %d" % y)
			break
		prev = p
	# modern centuries must not be squashed: the last 100 years get more room than the first 1000 years
	if G.pos_of(2025) - G.pos_of(1925) <= G.pos_of(-1879) - G.pos_of(-2879):
		errs.append("modern century is squashed")
	return errs


func t_parse() -> Array:
	var errs: Array = []
	var cases := {"938": 938, " 1288 ": 1288, "-207": -207, "207 TCN": -207, "207 bce": -207, "40": 40, "9999999": G.NO_YEAR,
		"": G.NO_YEAR, "abc": G.NO_YEAR, "5000": G.YEAR_MAX, "-5000": G.YEAR_MIN}
	for k in cases:
		var got: int = G.parse_year(k)
		if got != cases[k]:
			errs.append("parse '%s' = %d (want %d)" % [k, got, cases[k]])
	return errs


func t_score() -> Array:
	var errs: Array = []
	var ev := _ev(1288)
	if G.score(ev, 1288) != 1000:
		errs.append("exact must be 1000")
	if not (G.score(ev, 1289) < 1000 and G.score(ev, 1289) > G.score(ev, 1295)):
		errs.append("closer must score higher")
	if G.score(ev, 1288 + G.tolerance(ev)) != 0 or G.score(ev, 1288 - 5000) != 0:
		errs.append("far guess must score 0")
	# the same miss costs less in an older, longer era
	if G.score(_ev(300), 330) <= G.score(_ev(1990), 2020):
		errs.append("older era must be more forgiving")
	for y in range(G.YEAR_MIN, G.YEAR_MAX, 53):
		var s: int = G.score(ev, y)
		if s < 0 or s > 1000:
			errs.append("score out of range at %d" % y)
			break
	return errs


func t_disputed() -> Array:
	var errs: Array = []
	var rng := _ev(713, "disputed", 722)
	for y in [713, 718, 722]:
		if G.score(rng, y) != 1000 or G.distance(rng, y) != 0:
			errs.append("inside the range must be 1000 (%d)" % y)
	if G.score(rng, 730) >= 1000 or G.score(rng, 730) <= 0:
		errs.append("just outside the range must lose a little")
	# lenient: the same miss costs less than for a certain date
	if G.score(_ev(1010, "disputed"), 1100) <= G.score(_ev(1010), 1100):
		errs.append("disputed must be more lenient")
	var soft := _ev(1483, "disputed")
	if G.score(soft, 1500) != 1000:
		errs.append("a disputed single year has a small slack")
	if G.fmt_answer(rng).find("713") < 0 or G.fmt_answer(rng).find("722") < 0:
		errs.append("a range must show both ends")
	if G.fmt_answer(soft) == G.fmt_answer(_ev(1483)):
		errs.append("a disputed single year must say 'about'")
	return errs


func t_miss() -> Array:
	var ev := _ev(1010)
	var errs: Array = []
	if G.is_miss(ev, 1110) or not G.is_miss(ev, 1111):
		errs.append("miss means more than 100 years")
	if G.is_miss(_ev(713, "disputed", 722), 800):
		errs.append("distance is measured to the edge of a range")
	return errs


func t_daily() -> Array:
	var errs: Array = []
	var a: Array = G.daily_pick(20800)
	var b: Array = G.daily_pick(20800)
	var c: Array = G.daily_pick(20801)
	if a.size() != G.ROUNDS:
		errs.append("daily set size %d" % a.size())
	var ia: Array = a.map(func(e: Dictionary) -> String: return str(e["id"]))
	var ib: Array = b.map(func(e: Dictionary) -> String: return str(e["id"]))
	var ic: Array = c.map(func(e: Dictionary) -> String: return str(e["id"]))
	if ia != ib:
		errs.append("the same date must give the same set")
	var differs := false
	for d in range(20801, 20830):
		var other: Array = G.daily_pick(d).map(func(e: Dictionary) -> String: return str(e["id"]))
		if other != ia:
			differs = true
	if not differs or ic == []:
		errs.append("different dates must give different sets")
	var seen := {}
	for i in ia:
		seen[i] = true
	if seen.size() != ia.size():
		errs.append("duplicate in daily set")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r: Array = G.random_pick(5, rng)
	if r.size() != 5:
		errs.append("random_pick size")
	return errs


func t_share() -> Array:
	var errs: Array = []
	var txt: String = G.share_text(20800, [1000, 640, 0, 205, 880])
	for ch in txt:
		if ch.unicode_at(0) > 126:
			errs.append("share text must be plain ASCII (found U+%04X)" % ch.unicode_at(0))
			break
	if txt.find("2725/5000") < 0:
		errs.append("total line missing: " + txt)
	if G.bar(1000) != "[#####]" or G.bar(0) != "[.....]":
		errs.append("bar")
	return errs


func t_bands() -> Array:
	var errs: Array = []
	var f: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/dynasties.json"))
	var ids := {}
	for p in (f as Dictionary).get("periods", []):
		ids[str(p["id"])] = true
	var last: int = G.YEAR_MIN - 1
	for b: Dictionary in G.BANDS:
		if not ids.has(str(b["id"])):
			errs.append("band %s is not a period of dynasties.json" % b["id"])
		if int(b["from"]) > last + 2 or int(b["from"]) <= last:
			errs.append("band %s leaves a gap or overlaps" % b["id"])
		last = int(b["to"])
	if last != G.YEAR_MAX:
		errs.append("bands must reach %d" % G.YEAR_MAX)
	return errs


func t_strings() -> Array:
	var errs: Array = []
	var f: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/guess_year.json"))
	if not (f is Dictionary):
		return ["strings file does not parse"]
	for k in f:
		if not str(k).begins_with("gy_"):
			errs.append("key without gy_ prefix: " + str(k))
		var v: Dictionary = f[k]
		if str(v.get("vi", "")) == "" or str(v.get("en", "")) == "":
			errs.append("missing language: " + str(k))
	for b: Dictionary in G.BANDS:
		if not (f as Dictionary).has("gy_era_" + str(b["id"])):
			errs.append("no era name for " + str(b["id"]))
	# merged into Loc
	if root.get_node("Loc").t("gy_title") == "gy_title":
		errs.append("Loc did not merge the strings")
	return errs


## The screen builds and plays a whole 5-round game with no script error.
func t_screen() -> Array:
	var errs: Array = []
	var s: Control = load("res://src/ui/guess_year.gd").new()
	s.set("no_save", true)
	root.add_child(s)
	await process_frame
	s.call("_start", "5")
	for i in 5:
		await process_frame
		s.call("_nudge", 10)
		s.call("_on_text", "938")
		s.call("_lock")
		await process_frame
		if i < 4:
			s.call("_advance")
		else:
			s.call("_end")
	await process_frame
	s.call("_start", "daily")
	await process_frame
	s.call("_lock")
	await process_frame
	s.call("_start", "endless")
	await process_frame
	s.call("_lock")
	await process_frame
	s.queue_free()
	await process_frame
	return errs
