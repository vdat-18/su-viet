extends SceneTree
## Headless tests for src/core/bronze_cast_logic.gd, its data and strings, plus the autoplay numbers.
## The real save is never touched (record() is pure).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/bronze_cast_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/bronze_cast_logic.gd")
	var tests: Array[Callable] = [t_data, t_alloy, t_alloy_levels, t_gauge, t_motifs, t_furnace_rules,
		t_pour_rules, t_tune, t_stars_record, t_determinism, t_autoplay, t_relaxed, t_ui_keys, t_screen_loads]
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


func t_data() -> Array:
	var errs: Array = []
	var d: Dictionary = L.data()
	if d.get("levels", []).size() != L.MAX_LEVEL:
		errs.append("need %d levels" % L.MAX_LEVEL)
	var wsum := 0.0
	for k: String in d["weights"]:
		wsum += float(d["weights"][k])
	if absf(wsum - 1.0) > 1e-6:
		errs.append("weights sum %f" % wsum)
	for m: Dictionary in d["motifs"]:
		if not (m["id"] in L.MOTIFS) or (m["real"] as Array).is_empty():
			errs.append("motif " + str(m["id"]))
	# difficulty tables must tighten monotonically
	var prev: Dictionary = {}
	for n in range(1, L.MAX_LEVEL + 1):
		var lv: Dictionary = L.level(n)
		if not prev.is_empty():
			if float(lv["furnace"]["half"]) >= float(prev["furnace"]["half"]) or float(lv["pour"]["zone"]) >= float(prev["pour"]["zone"]) \
				or float(lv["tune"]["tol"]) >= float(prev["tune"]["tol"]) or float(lv["gauge"]["half"]) >= float(prev["gauge"]["half"]) \
				or int(lv["slots"]) <= int(prev["slots"]) or float(lv["drum_r"]) <= float(prev["drum_r"]):
				errs.append("level %d not harder/bigger than %d" % [n, n - 1])
		prev = lv
	return errs


func t_alloy() -> Array:
	var errs: Array = []
	var a: Dictionary = L.alloy_stats(12, 8)
	if int(a["copper"]) != 80:
		errs.append("copper %s" % str(a["copper"]))
	# more tin = harder; much tin = duller (brittle); more lead = flows better but softer and duller
	if float(L.alloy_stats(15, 8)["hardness"]) <= float(a["hardness"]):
		errs.append("tin should harden")
	if float(L.alloy_stats(20, 8)["ring"]) >= float(a["ring"]):
		errs.append("too much tin should dull the ring")
	if float(L.alloy_stats(12, 15)["flow"]) <= float(a["flow"]) or float(L.alloy_stats(12, 15)["hardness"]) >= float(a["hardness"]):
		errs.append("lead: more flow, softer")
	for t in [0, 25]:
		for l in [0, 25]:
			var s: Dictionary = L.alloy_stats(t, l)
			for k in ["hardness", "ring", "flow"]:
				if float(s[k]) < 0.0 or float(s[k]) > 100.0:
					errs.append("range %s" % k)
	return errs


func t_alloy_levels() -> Array:
	var errs: Array = []
	var prev_good := 9999
	for n in range(1, L.MAX_LEVEL + 1):
		var lv: Dictionary = L.level(n)
		var best: Vector2i = L.best_alloy(lv)
		if L.alloy_score(best.x, best.y, lv) < 0.999:
			errs.append("level %d has no perfect alloy" % n)
		var good := 0   # recipes scoring >= 0.95: the sweet spot must shrink
		for t in L.TIN_MAX + 1:
			for l in L.LEAD_MAX + 1:
				if t + l <= 40 and L.alloy_score(t, l, lv) >= 0.95:
					good += 1
		print("  level %d: perfect alloy tin %d lead %d, recipes >=0.95: %d, default recipe score %.2f" % [n, best.x, best.y, good, L.alloy_score(L.DEFAULT_TIN, L.DEFAULT_LEAD, lv)])
		if good > prev_good:
			errs.append("level %d sweet spot is larger than before" % n)
		prev_good = good
		if L.alloy_score(L.DEFAULT_TIN, L.DEFAULT_LEAD, lv) > 0.8:
			errs.append("the default recipe is too good at level %d" % n)
	return errs


func t_gauge() -> Array:
	var errs: Array = []
	if absf(L.gauge_pos(0.0, 2.0)) > 1e-6 or absf(L.gauge_pos(1.0, 2.0) - 1.0) > 1e-6 or absf(L.gauge_pos(2.0, 2.0)) > 1e-6:
		errs.append("triangle wave")
	if absf(L.gauge_tap_score(0.5, 2.0, 0.1) - 1.0) > 1e-6:
		errs.append("centre tap should score 1")
	if L.gauge_tap_score(0.0, 2.0, 0.1) != 0.0:
		errs.append("edge tap should score 0")
	var lv: Dictionary = L.level(1)
	if L.smooth_score([], lv) != 0.0:
		errs.append("no taps = 0")
	return errs


func t_motifs() -> Array:
	var errs: Array = []
	var lv: Dictionary = L.level(3)   # 5 slots
	if L.motif_score(["", "", "", "", ""], lv) != 0.0:
		errs.append("empty drum should score 0")
	var full := ["sun", "bird", "boat", "people", "deer"]
	if absf(L.motif_score(full, lv) - 1.0) > 1e-6:
		errs.append("full varied drum = 1")
	var same := ["sun", "bird", "bird", "bird", "bird"]
	if L.motif_score(same, lv) >= L.motif_score(full, lv):
		errs.append("variety should count")
	var nosun := ["bird", "boat", "people", "deer", "circles"]
	if L.motif_score(nosun, lv) >= L.motif_score(full, lv):
		errs.append("a sun in the centre should count")
	if L.motif_score(["junk", "x", "", "", ""], lv) != 0.0:
		errs.append("unknown ids are ignored")
	return errs


func t_furnace_rules() -> Array:
	var errs: Array = []
	var lv: Dictionary = L.level(1)
	# idle: never warms, scores 0
	var f: Object = L.Furnace.new(lv, 1)
	for i in 4000:
		f.tick(L.TICK, false)
	if not f.done or f.score() != 0.0 or f.warmed:
		errs.append("idle furnace should end cold with 0")
	# constant blowing overheats: leaves the window
	f = L.Furnace.new(lv, 1)
	for i in 4000:
		f.tick(L.TICK, true)
	if not f.done or f.score() > 0.5:
		errs.append("full blast should overheat (score %.2f)" % f.score())
	if f.temp < f.hi:
		errs.append("full blast should end above the window")
	# fuel burns, is non-negative, and a tapped bellows burns less than a held one
	var a: Object = L.Furnace.new(lv, 1)
	var b: Object = L.Furnace.new(lv, 1)
	for i in 100:
		a.tick(L.TICK, true)
		b.tick(L.TICK, false)
	if a.fuel >= b.fuel or b.fuel >= 100.0 or a.fuel < 0.0:
		errs.append("fuel use")
	# a held bellows must raise the temperature, a released one lower it
	var c: Object = L.Furnace.new(lv, 1)
	c.temp = 60.0
	for i in 20:
		c.tick(L.TICK, true)
	var up: float = c.temp
	if up <= 60.0:
		errs.append("held bellows should heat")
	for i in 60:
		c.tick(L.TICK, false)
	if c.temp >= up:
		errs.append("released bellows should cool")
	return errs


func t_pour_rules() -> Array:
	var errs: Array = []
	var lv: Dictionary = L.level(1)
	# a perfectly centred stream: no spill and score 1
	var p: Object = L.Pour.new(lv, 55.0, 3)
	var steps := 0
	while not p.done and steps < 4000:
		p.tick(L.TICK, int(signf(-p.tilt)) if absf(p.tilt) > 0.02 else 0)
		steps += 1
	if p.score() < 0.9:
		errs.append("steady hand score %.2f" % p.score())
	# runaway: tilt pinned to a wall spills everything
	p = L.Pour.new(lv, 55.0, 3)
	p.tilt = 1.0
	for i in 400:
		p.tick(L.TICK, 1)
	if p.clean > 0.0 or not p.done:
		errs.append("a stream off the sprue must spill")
	# more fluid metal pours faster
	if L.Pour.new(lv, 80.0, 1).rate <= L.Pour.new(lv, 30.0, 1).rate:
		errs.append("flow should speed the pour")
	return errs


func t_tune() -> Array:
	var errs: Array = []
	var beats := [1.0, 2.0, 3.0]
	if absf(L.tune_score(beats, [1.0, 2.0, 3.0], 0.3) - 1.0) > 1e-6:
		errs.append("exact taps = 1")
	if L.tune_score(beats, [], 0.3) != 0.0:
		errs.append("no taps = 0")
	if L.tune_score(beats, [1.5, 2.5, 3.5], 0.3) != 0.0:
		errs.append("taps off by more than tol = 0")
	# one tap cannot count for two beats
	if L.tune_score([1.0, 1.1], [1.05], 0.3) > 0.5:
		errs.append("a tap is used once")
	if L.tune_beats(L.level(5)).size() != int(L.level(5)["tune"]["beats"]):
		errs.append("beat count")
	return errs


func t_stars_record() -> Array:
	var errs: Array = []
	if L.stars(0.2) != 0 or L.stars(0.46) != 1 or L.stars(0.75) != 2 or L.stars(0.95) != 3:
		errs.append("star thresholds")
	if L.stars(0.0, true) != 1:
		errs.append("relaxed mode never fails")
	var r: Dictionary = L.record({}, 2, 2, ["sun", "bird", "junk"], false)
	if int(r["bc_stars"]["2"]) != 2 or r["bc_gallery"].size() != 1 or r["bc_gallery"][0]["motifs"] != ["sun", "bird", ""] or int(r["bc_runs"]) != 1:
		errs.append("record: " + str(r))
	var r2: Dictionary = L.record({"bc_stars": r["bc_stars"], "bc_gallery": r["bc_gallery"], "bc_runs": 1}, 2, 1, ["sun"], false)
	if int(r2["bc_stars"]["2"]) != 2:
		errs.append("best stars must not drop")
	var r3: Dictionary = L.record({}, 1, 1, ["sun"], true)
	if not r3.has("bc_easy") or r3.has("bc_stars"):
		errs.append("relaxed results use their own key")
	var g: Dictionary = {}
	for i in 20:
		g = L.record(g, 1, 3, ["sun"], false)
		g = {"bc_stars": g["bc_stars"], "bc_gallery": g["bc_gallery"], "bc_runs": g["bc_runs"]}
	if g["bc_gallery"].size() != L.GALLERY_MAX:
		errs.append("gallery cap")
	var r4: Dictionary = L.record({}, 1, 0, ["sun"], false)
	if r4["bc_gallery"].size() != 0:
		errs.append("a failed drum is not kept")
	return errs


func t_determinism() -> Array:
	var a: Dictionary = L.autoplay(3, 11, "human")
	var b: Dictionary = L.autoplay(3, 11, "human")
	return [] if str(a) == str(b) else ["same seed should give the same run"]


func t_autoplay() -> Array:
	var errs: Array = []
	var human_totals: Array[float] = []
	for n in range(1, L.MAX_LEVEL + 1):
		var pro_sum := 0.0
		var hum_sum := 0.0
		var min_pro := 9.0
		var idle_max := 0.0
		var idle_fail := true
		var hum_wins := 0
		var runs := 20
		for s in runs:
			var pro: Dictionary = L.autoplay(n, s, "pro")
			var hum: Dictionary = L.autoplay(n, s, "human")
			var idl: Dictionary = L.autoplay(n, s, "idle")
			pro_sum += float(pro["total"])
			hum_sum += float(hum["total"])
			min_pro = minf(min_pro, float(pro["total"]))
			idle_max = maxf(idle_max, float(idl["total"]))
			idle_fail = idle_fail and bool(idl["failed"])
			if int(hum["stars"]) >= 1:
				hum_wins += 1
		human_totals.append(hum_sum / runs)
		print("  level %d: pro avg %.3f (min %.3f), human avg %.3f (>=1 star %d/%d), idle max %.3f, idle always fails: %s" % [n, pro_sum / runs, min_pro, hum_sum / runs, hum_wins, runs, idle_max, str(idle_fail)])
		if not idle_fail:
			errs.append("idle should fail level %d" % n)
		if n == 1 and min_pro < 0.9:
			errs.append("pro bot must get 3 stars on level 1 every time (min %.3f)" % min_pro)
		if n == 1 and hum_wins < runs:
			errs.append("a human-like bot should always pass level 1")
		if pro_sum / runs < 0.75:
			errs.append("level %d should be winnable by a perfect player (%.3f)" % [n, pro_sum / runs])
	for i in range(1, human_totals.size()):
		if human_totals[i] >= human_totals[i - 1]:
			errs.append("difficulty should rise: human avg level %d %.3f >= level %d %.3f" % [i + 1, human_totals[i], i, human_totals[i - 1]])
	var one: Dictionary = L.autoplay(1, 5, "pro")
	print("  level 1 pro run: %s" % str(one))
	return errs


func t_relaxed() -> Array:
	var errs: Array = []
	for n in range(1, L.MAX_LEVEL + 1):
		var norm := 0.0
		var easy := 0.0
		for s in 20:
			norm += float(L.autoplay(n, s, "human", false)["total"])
			easy += float(L.autoplay(n, s, "human", true)["total"])
		print("  level %d human avg: normal %.3f, relaxed %.3f" % [n, norm / 20.0, easy / 20.0])
		if easy < norm - 1e-9:
			errs.append("relaxed mode should not be harder (level %d)" % n)
		var idle: Dictionary = L.autoplay(n, 1, "idle", true)
		if int(idle["stars"]) < 1:
			errs.append("relaxed mode never fails")
	return errs


func t_ui_keys() -> Array:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/bronze_cast.json"))
	if not table is Dictionary:
		return ["bronze_cast.json (ui) does not parse"]
	var errs: Array = []
	var re := RegEx.create_from_string("\"(bc_[a-z_0-9]+)\"")
	for m in re.search_all(FileAccess.get_file_as_string("res://src/ui/bronze_cast.gd")):
		var k := m.get_string(1)
		if k.ends_with("_") or k in ["bc_stars", "bc_easy", "bc_gallery", "bc_help", "bc_runs", "bc_relaxed"]:
			continue  # prefixes and save keys
		if not table.has(k):
			errs.append("missing key " + k)
	for k: String in table:
		if not k.begins_with("bc_") or str(table[k].get("vi", "")) == "" or str(table[k].get("en", "")) == "":
			errs.append("bad entry " + k)
	for m: String in L.MOTIFS:
		for pre in ["bc_m_", "bc_mh_"]:
			if not table.has(pre + m):
				errs.append("missing " + pre + m)
	for c: String in L.data()["cards"]:
		for part in ["_t", "_b"]:
			if not table.has("bc_" + c + part):
				errs.append("missing card text bc_" + c + part)
	for st in ["s1", "s2", "s3", "s4", "s5", "furnace_help", "pour_help", "tune_help"]:
		if not table.has("bc_" + st):
			errs.append("missing bc_" + st)
	for sc in ["alloy", "mould", "furnace", "pour", "tune"]:
		if not table.has("bc_sc_" + sc):
			errs.append("missing bc_sc_" + sc)
	for n in range(1, L.MAX_LEVEL + 1):
		if not table.has("bc_size_%d" % n):
			errs.append("missing size %d" % n)
	return errs


func t_screen_loads() -> Array:
	var s: GDScript = load("res://src/ui/bronze_cast.gd")
	if s == null or not s.can_instantiate():
		return ["bronze_cast.gd does not compile"]
	return []
