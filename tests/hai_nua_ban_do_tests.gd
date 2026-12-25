extends SceneTree
## Headless tests for "Hai nua ban do" (src/core/hai_nua_ban_do.gd, src/ui/hai_nua_ban_do.gd, src/data/hai_nua_ban_do.json,
## src/data/ui/hai_nua_ban_do.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hai_nua_ban_do_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

const Wait := preload("res://tests/support/wait.gd")

var HB: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	HB = load("res://src/core/hai_nua_ban_do.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hnb_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_cards_valid, test_regions_valid, test_card_centre_in_region, test_places_agree, test_ui_keys,
		test_hit_boundaries, test_radius_override, test_neighbour_and_miss, test_scoring_never_exact,
		test_round_no_duplicates, test_session_no_repeat, test_review_fixes, test_screen_labels_and_pad, test_recycle_rounds, test_chart_unlocks, test_seat_swap_solo,
		test_phases, test_projection, test_screen_pass_and_play, test_screen_solo, test_screen_layout,
		test_screen_guard_and_idle, test_save_stars,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


func test_cards_valid() -> Array:
	var e: Array = []
	var n: int = HB.card_ids().size()
	if n < 18 or n > 30:
		e.append("card count %d, want about 20" % n)
	var seen := {}
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		if seen.has(id):
			e.append("duplicate id %s" % id)
		seen[id] = true
		if HB.region(str(c.get("region", ""))).is_empty():
			e.append("%s: unknown region" % id)
		var lat := float(c.get("lat", -1000))
		var lon := float(c.get("lon", -1000))
		if lat < HB.LAT_MIN or lat > HB.LAT_MAX or lon < HB.LON_MIN or lon > HB.LON_MAX:
			e.append("%s: coordinates out of range" % id)
		for k in ["name", "clue", "fact", "source"]:
			if not _bi_ok(c.get(k)):
				e.append("%s: %s needs vi and en" % [id, k])
		if not HB.LABELS.has(str(c.get("label", ""))):
			e.append("%s: bad label" % id)
		if float(c.get("radius_km", 0)) < 30.0 or float(c.get("radius_km", 0)) > 120.0:
			e.append("%s: radius_km %s not generous but sane (30..120)" % [id, c.get("radius_km")])
		if c.get("draft") != true:
			e.append("%s: AI-draft flag missing" % id)
		if str(c.get("modern", "")) == "":
			e.append("%s: present-day aid missing" % id)
		# the clue names the place, the fact is one sentence
		if str(c["fact"]["en"]).count(". ") > 0:
			e.append("%s: fact should be one sentence" % id)
	if not (HB.LABELS.has("true") and HB.LABELS.has("legend-disputed") and HB.LABELS.has("unverified")):
		e.append("label set")
	var legend: Array = HB.card_ids().filter(func(i): return str(HB.card(i)["label"]) == "legend-disputed")
	if legend.is_empty():
		e.append("the legend-disputed card (Hung Kings) must be labelled, not hidden")
	return e


func test_regions_valid() -> Array:
	var e: Array = []
	var ids: Array = HB.region_ids()
	if ids.size() != 8:
		e.append("want 8 regions, got %d" % ids.size())
	for id in ids:
		var r: Dictionary = HB.region(id)
		if not _bi_ok(r.get("name")):
			e.append("%s: name" % id)
		var c: Array = r.get("centre", [])
		if c.size() != 2 or float(c[0]) < HB.LAT_MIN or float(c[0]) > HB.LAT_MAX or float(c[1]) < HB.LON_MIN or float(c[1]) > HB.LON_MAX:
			e.append("%s: centre" % id)
		for nb in r.get("neighbours", []):
			if HB.region(str(nb)).is_empty():
				e.append("%s: unknown neighbour %s" % [id, nb])
			elif not HB.are_neighbours(str(nb), id):
				e.append("neighbour not symmetric: %s / %s" % [id, nb])
		if (r.get("neighbours", []) as Array).has(id):
			e.append("%s neighbours itself" % id)
	var starters: Array = HB.unlocked(0)
	if HB.pool(0).size() < 2 * HB.PINS_PER_ROUND:
		e.append("the starter regions %s hold too few cards (%d)" % [starters, HB.pool(0).size()])
	# every region reachable: some card in each region, except none needed; thresholds ascend
	for r in HB.chart(0):
		if int(r["need"]) < 0:
			e.append("negative need")
	return e


## The declared region of every card is the region its own centre falls in (the hit test and the data agree).
func test_card_centre_in_region() -> Array:
	var e: Array = []
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		var got: String = HB.region_at(float(c["lat"]), float(c["lon"]))
		if got != str(c["region"]):
			e.append("%s: declared %s but its centre is in %s" % [id, c["region"], got])
	return e


## Where a card is backed by src/data/places.json, the two coordinate sets stay within 0.2 degrees.
func test_places_agree() -> Array:
	var e: Array = []
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/places.json"))
	var by := {}
	for pl in (p as Dictionary)["places"]:
		by[str(pl["id"])] = pl
	var shared := 0
	for id in HB.card_ids():
		if by.has(id):
			shared += 1
			var c: Dictionary = HB.card(id)
			if absf(float(c["lat"]) - float(by[id]["lat"])) > 0.2 or absf(float(c["lon"]) - float(by[id]["lon"])) > 0.2:
				e.append("%s differs from places.json" % id)
	if shared < 10:
		e.append("only %d cards trace to places.json" % shared)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/hai_nua_ban_do.json"))
	for k in d:
		if not str(k).begins_with("hnb_"):
			e.append("key without hnb_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	for need in ["hnb_btn", "hnb_title", "hnb_menu_title"]:
		if not d.has(need):
			e.append("missing %s" % need)
	var src := FileAccess.get_file_as_string("res://src/ui/hai_nua_ban_do.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(hnb_[a-z_0-9]+)\"[)]")
	for m in rx.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("used but undefined: %s" % m.get_string(1))
	for suffix in ["a", "b"]:
		if not d.has("hnb_seat_" + suffix):
			e.append("seat key")
	for r in HB.RESULTS:
		if not d.has("hnb_res_" + r):
			e.append("result key " + r)
	return e


## Pin positions on both sides of a region border and the card's own region.
func test_hit_boundaries() -> Array:
	var e: Array = []
	# every region centre belongs to itself
	for id in HB.region_ids():
		var c: Array = HB.region(id)["centre"]
		if HB.region_at(float(c[0]), float(c[1])) != id:
			e.append("centre of %s not in %s" % [id, id])
	# the border between two neighbouring centres: just either side of the midpoint
	var a: Array = HB.region("red_river")["centre"]
	var b: Array = HB.region("north_central")["centre"]
	var t0 := 0.49
	var t1 := 0.51
	var p0 := Vector2(lerpf(float(a[0]), float(b[0]), t0), lerpf(float(a[1]), float(b[1]), t0))
	var p1 := Vector2(lerpf(float(a[0]), float(b[0]), t1), lerpf(float(a[1]), float(b[1]), t1))
	if HB.region_at(p0.x, p0.y) != "red_river" or HB.region_at(p1.x, p1.y) != "north_central":
		e.append("border between red_river and north_central: %s / %s" % [HB.region_at(p0.x, p0.y), HB.region_at(p1.x, p1.y)])
	# far corners still resolve to a region
	for ll in [[8.0, 102.0], [23.6, 109.6], [8.0, 109.6], [23.6, 102.0]]:
		if HB.region_at(ll[0], ll[1]) == "":
			e.append("no region at a corner")
	# a pin on the card gets full marks
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		if HB.score_pin(id, float(c["lat"]), float(c["lon"]))["result"] != "in_region":
			e.append("%s: pin on the spot is not in_region" % id)
	if not HB.score_pin("nope", 10.0, 106.0).is_empty():
		e.append("unknown card must give an empty result")
	return e


func _offset(lat: float, lon: float, km: float, ang: float) -> Vector2:
	var nlat: float = lat + km * sin(ang) / HB.KM_LAT
	var nlon: float = lon + km * cos(ang) / (HB.KM_LON * cos(deg_to_rad(lat)))
	return Vector2(nlat, nlon)


## Inside the radius counts even across a region border; outside it a foreign non-neighbour region is not in_region.
func test_radius_override() -> Array:
	var e: Array = []
	var crossed := 0
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		var rad := float(c["radius_km"])
		for k in 8:
			var ang := TAU * k / 8.0
			var inside := _offset(float(c["lat"]), float(c["lon"]), rad * 0.9, ang)
			if HB.score_pin(id, inside.x, inside.y)["result"] != "in_region":
				e.append("%s: 90%% of the radius at angle %d is not in_region" % [id, k])
			if HB.region_at(inside.x, inside.y) != str(c["region"]):
				crossed += 1
			var outside := _offset(float(c["lat"]), float(c["lon"]), rad * 1.1, ang)
			var s: Dictionary = HB.score_pin(id, outside.x, outside.y)
			if HB.region_at(outside.x, outside.y) != str(c["region"]) and s["result"] == "in_region":
				e.append("%s: outside the radius and region but in_region" % id)
	if crossed == 0:
		e.append("no card tested the radius across a border")
	return e


func test_neighbour_and_miss() -> Array:
	var e: Array = []
	# Chi Lang pass (north-east mountains): Bach Dang is the neighbouring coast, Saigon is far away.
	var bd: Dictionary = HB.card("bach_dang")
	var s: Dictionary = HB.score_pin("chi_lang", float(bd["lat"]), float(bd["lon"]))
	if s["result"] != "neighbour" or int(s["points"]) != 1:
		e.append("Chi Lang pinned at Bach Dang: %s" % s)
	var sg: Dictionary = HB.card("sai_gon")
	s = HB.score_pin("chi_lang", float(sg["lat"]), float(sg["lon"]))
	if s["result"] != "miss" or int(s["points"]) != 0:
		e.append("Chi Lang pinned at Saigon: %s" % s)
	# every non-neighbour, non-self region is a miss for a pin at its own centre (radius does not reach)
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		for rid in HB.region_ids():
			var ctr: Array = HB.region(rid)["centre"]
			var r: Dictionary = HB.score_pin(id, float(ctr[0]), float(ctr[1]))
			var d: float = HB.dist_km(float(ctr[0]), float(ctr[1]), float(c["lat"]), float(c["lon"]))
			var want := "miss"
			if rid == str(c["region"]) or d <= float(c["radius_km"]):
				want = "in_region"
			elif HB.are_neighbours(rid, str(c["region"])) and d <= HB.neighbour_reach_km(c):
				want = "neighbour"
			if r["result"] != want:
				e.append("%s with a pin at the centre of %s: %s, want %s" % [id, rid, r["result"], want])
	return e


## Scoring depends on the region and radius only: a small nudge of a pin never changes a result far from a border.
func test_scoring_never_exact() -> Array:
	var e: Array = []
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		var a: Dictionary = HB.score_pin(id, float(c["lat"]) + 0.05, float(c["lon"]) - 0.05)
		if a["result"] != "in_region":
			e.append("%s: a 7 km error is not forgiven" % id)
	if HB.POINTS["in_region"] != 2 or HB.POINTS["neighbour"] != 1 or HB.POINTS["miss"] != 0:
		e.append("points table")
	if HB.round_points(["in_region", "neighbour", "miss"]) != 3 or HB.max_points() != 6:
		e.append("round points")
	return e


func test_round_no_duplicates() -> Array:
	var e: Array = []
	for stars in [0, 6, 12, 18, 26, 34, 999]:
		for seed in 40:
			var r: Array = HB.make_round(seed, stars, [])
			if r.size() != HB.PINS_PER_ROUND:
				e.append("round size %d (stars %d)" % [r.size(), stars])
			var seen := {}
			for id in r:
				if seen.has(id):
					e.append("duplicate %s in a round" % id)
				seen[id] = true
				if not HB.unlocked(stars).has(str(HB.card(id)["region"])):
					e.append("%s is from a locked region at %d stars" % [id, stars])
	if HB.make_round(7, 999, []) != HB.make_round(7, 999, []):
		e.append("not deterministic")
	return e


## Across a session no card repeats until the pool runs out; recycling still never repeats inside a round.
func test_session_no_repeat() -> Array:
	var e: Array = []
	var used: Array = []
	var pool_n: int = HB.pool(0).size()
	var rounds: int = pool_n / HB.PINS_PER_ROUND
	for i in rounds:
		var r: Array = HB.make_round(100 + i, 0, used)
		for id in r:
			if used.has(id):
				e.append("card %s repeated in round %d before the pool ran out" % [id, i])
		used.append_array(r)
	var r2: Array = HB.make_round(5, 0, used)
	if r2.size() != HB.PINS_PER_ROUND:
		e.append("recycled round size %d" % r2.size())
	return e


## Review fixes: no unsourced "true" shown as verified, no dev paths, Co Loa relabelled, 2025 province names, no blind farming.
func test_review_fixes() -> Array:
	var e: Array = []
	for id in HB.card_ids():
		var c: Dictionary = HB.card(id)
		for l in ["vi", "en"]:
			if str(c["source"][l]).contains("src/") or str(c["source"][l]).contains(".json"):
				e.append("%s: developer path in the source line" % id)
	if str(HB.card("co_loa")["label"]) != "legend-disputed":
		e.append("co_loa mixes documented and legend: must be legend-disputed")
	for id in ["tay_son", "hoi_an", "my_son", "con_dao", "rach_gam"]:
		var m: Variant = HB.card(id)["modern"]
		if not (m is Dictionary and _bi_ok(m)):
			e.append("%s: province merged in 2025, modern must be {vi,en} with the old name" % id)
		elif not str(m["vi"]).contains("2025"):
			e.append("%s: modern should say 'before 2025'" % id)
	# neighbour credit needs a pin near the spot: a blind tap at the centre of an open region cannot farm half marks
	var far := 0
	for id in HB.pool(0):
		var c2: Dictionary = HB.card(id)
		var ctr: Array = HB.region("red_river")["centre"]
		var r: Dictionary = HB.score_pin(id, float(ctr[0]), float(ctr[1]))
		if r["result"] == "neighbour" and float(r["km"]) > HB.neighbour_reach_km(c2) + 0.01:
			e.append("%s: neighbour credit beyond the reach" % id)
		if r["result"] == "neighbour":
			far += 1
	if far > 3:
		e.append("blind tap farms neighbour marks on %d of 8 starter cards" % far)
	if HB.score_pin("dien_bien", 20.9, 105.8)["result"] == "in_region":
		e.append("sanity")
	return e


func test_chart_unlocks() -> Array:
	var e: Array = []
	var prev := -1
	for r in HB.chart(0):
		if int(r["need"]) < prev:
			e.append("chart not sorted")
		prev = int(r["need"])
	var open0: int = HB.unlocked(0).size()
	var open_all: int = HB.unlocked(10000).size()
	if open0 < 3 or open_all != 8:
		e.append("unlocked: %d at 0 stars, %d at the top" % [open0, open_all])
	var fresh: Array = HB.newly_unlocked(5, 6)
	if fresh != ["north_central"]:
		e.append("5 -> 6 stars should open north_central, got %s" % [fresh])
	if not HB.newly_unlocked(6, 6).is_empty():
		e.append("no new region without new stars")
	if not HB.next_goal(10000).is_empty():
		e.append("next_goal at the top")
	if str(HB.next_goal(0).get("id", "")) != "north_central":
		e.append("first goal")
	# the cards of each region need some star level that the player can reach: highest threshold is affordable
	var top := 0
	for r in HB.chart(0):
		top = maxi(top, int(r["need"]))
	if top > 60:
		e.append("top unlock %d stars is too far away" % top)
	return e


func test_seat_swap_solo() -> Array:
	var e: Array = []
	var seq: Array = []
	for r in 6:
		var s: Dictionary = HB.seats(r)
		if s["placer"] == s["describer"]:
			e.append("one seat holds both roles in round %d" % r)
		seq.append(str(s["placer"]))
	if seq != ["A", "B", "A", "B", "A", "B"]:
		e.append("placer sequence %s" % [seq])
	var solo_seq: Array = HB.round_sequence(true)
	var want: Array = []
	for pin in HB.PINS_PER_ROUND:
		for ph in ["describe", "place", "reveal"]:
			want.append([ph, pin])
	if solo_seq != want:
		e.append("solo sequence %s" % [solo_seq])
	for st in solo_seq:
		if str(st[0]).begins_with("cover_"):
			e.append("a solo round has no cover page")
	return e


func test_phases() -> Array:
	var e: Array = []
	if HB.phases(false) != ["cover_describer", "describe", "cover_placer", "place", "reveal"]:
		e.append("pass-and-play phases")
	if HB.next_phase("reveal", false) != "" or HB.next_phase("reveal", true) != "":
		e.append("reveal ends a pin")
	if HB.next_phase("describe", false) != "cover_placer" or HB.next_phase("describe", true) != "place":
		e.append("describe -> next")
	if HB.next_phase("cover_describer", true) != "":
		e.append("unknown phase in solo")
	if HB.round_sequence(false).size() != 5 * HB.PINS_PER_ROUND:
		e.append("pass-and-play sequence length")
	return e


func test_projection() -> Array:
	var e: Array = []
	for size in [Vector2(300, 300), Vector2(500, 400), Vector2(900, 600), Vector2(320, 700)]:
		for id in HB.card_ids():
			var c: Dictionary = HB.card(id)
			var px: Vector2 = HB.to_px(float(c["lat"]), float(c["lon"]), size)
			if px.x < 0 or px.y < 0 or px.x > size.x or px.y > size.y:
				e.append("%s off the pad at %s" % [id, size])
			var back: Vector2 = HB.to_ll(px, size)
			if absf(back.x - float(c["lat"])) > 0.01 or absf(back.y - float(c["lon"])) > 0.01:
				e.append("%s round trip %s" % [id, back])
	# north is up
	if HB.to_px(22.0, 105.0, Vector2(400, 400)).y >= HB.to_px(10.0, 105.0, Vector2(400, 400)).y:
		e.append("north is not up")
	if absf(HB.km_to_px(HB.KM_LAT, Vector2(400, 400)) - HB.scale(Vector2(400, 400))) > 0.001:
		e.append("km_to_px")
	return e


# ---- screens -------------------------------------------------------------------------------------

func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/hai_nua_ban_do.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _texts(n: Node) -> Array:
	var out: Array = []
	if n is Label:
		out.append((n as Label).text)
	elif n is Button:
		out.append((n as Button).text)
	for c in n.get_children():
		out.append_array(_texts(c))
	return out


func _has_text(n: Node, part: String) -> bool:
	for t in _texts(n):
		if str(t).contains(part):
			return true
	return false


func _buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button and not load("res://src/ui/ui.gd").is_back(c):
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _find_pad(n: Node) -> Control:
	if n.get_script() != null and str(n.get_script().resource_path).ends_with("hai_nua_ban_do.gd") and n.get("_pad") != null:
		return n.get("_pad")
	return null


## Until the screen's double-tap guard is over.
func _wait_guard(n: Control) -> void:
	await Wait.until(self, func() -> bool: return not n._guarded())


func test_screen_pass_and_play() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3, "stars": 0})
	n.show_home()
	await process_frame
	await _wait_guard(n)
	n._start_mode(false)
	await process_frame
	if n.phase != "cover_describer":
		e.append("pass-and-play starts on a cover page, got %s" % n.phase)
	var first_card := str(n.ids[0])
	var name_vi := str(n.current_card()["name"]["vi"])
	if _has_text(n, name_vi):
		e.append("the cover page shows the place name")
	var phases_seen: Array = []
	var total_pts := 0
	for pin in HB.PINS_PER_ROUND:
		for _k in 6:
			phases_seen.append(n.phase)
			if n.phase == "place":
				break
			await _wait_guard(n)
			n._step()
			await process_frame
		# the placer's panel never shows the answer
		if n.phase != "place":
			e.append("did not reach place in pin %d (%s)" % [pin, n.phase])
			break
		var c: Dictionary = n.current_card()
		if _has_text(n, str(c["name"]["vi"])) or _has_text(n, str(c["fact"]["vi"])):
			e.append("the place phase shows the answer")
		if _find_pad(n) == null:
			e.append("no map pad in the place phase")
		var conf: Button = n._confirm
		if conf == null or not conf.disabled:
			e.append("confirm must start disabled until a pin is placed")
		n.confirm_pin()   # no pin yet: ignored
		if n.phase != "place":
			e.append("confirmed without a pin")
		n.place_pin(float(c["lat"]), float(c["lon"]))
		await process_frame
		if n._confirm.disabled:
			e.append("confirm stays disabled after a pin")
		await _wait_guard(n)
		n.confirm_pin()
		await process_frame
		if n.phase != "reveal":
			e.append("no reveal after confirm")
			break
		if not _has_text(n, str(c["name"]["vi"])) or not _has_text(n, str(c["fact"]["vi"])) or not _has_text(n, _loc.t("hnb_modern_note")):
			e.append("reveal lacks name, fact or the modern-aid note")
		if not _has_text(n, _loc.pick(c["source"])):
			e.append("reveal lacks the source")
		total_pts += 2
		await _wait_guard(n)
		n._step()
		await process_frame
	if not phases_seen.has("cover_placer") or not phases_seen.has("describe"):
		e.append("phases seen %s" % [phases_seen])
	if n.phase != "round_end":
		e.append("round did not end: %s" % n.phase)
	if int(_save.get_v("hnb_stars", 0)) != total_pts:
		e.append("stars saved %d, want %d" % [int(_save.get_v("hnb_stars", 0)), total_pts])
	if str(n.ids[0]) != first_card:
		e.append("round changed")
	# next round swaps seats
	await _wait_guard(n)
	n._next_round()
	await process_frame
	if n.round_idx != 1 or str(HB.seats(n.round_idx)["placer"]) != "B":
		e.append("seat B should place in round 2")
	await _close(n)
	return e


func test_screen_solo() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 9, "solo": true, "stars": 0})
	await _wait_guard(n)
	n._start_mode(true)
	await process_frame
	if n.phase != "describe":
		e.append("solo starts on the card, got %s" % n.phase)
	var seen: Array = []
	for pin in HB.PINS_PER_ROUND:
		await _wait_guard(n)
		n._step()   # hide card
		await process_frame
		if n.phase != "place":
			e.append("solo: describe -> place, got %s" % n.phase)
			break
		# a far-away pin is a miss, no stars
		var c: Dictionary = n.current_card()
		n.place_pin(8.5 if float(c["lat"]) > 15.0 else 22.5, 106.0)
		await _wait_guard(n)
		n.confirm_pin()
		await process_frame
		seen.append(str(n.results[n.results.size() - 1]))
		await _wait_guard(n)
		n._step()
		await process_frame
	if n.phase != "round_end":
		e.append("solo round did not end: %s" % n.phase)
	if seen.size() != 3:
		e.append("results %s" % [seen])
	# solo seat swap over two rounds
	var placers: Array = [str(HB.seats(n.round_idx)["placer"])]
	await _wait_guard(n)
	n._next_round()
	await process_frame
	placers.append(str(HB.seats(n.round_idx)["placer"]))
	if placers != ["A", "B"]:
		e.append("solo seats %s" % [placers])
	if n.phase != "describe":
		e.append("round 2 of solo starts on the card, got %s" % n.phase)
	# cards in round 2 are not those of round 1
	var r1 := (n.used as Array).slice(0, 3)
	var r2 := (n.ids as Array)
	for id in r2:
		if r1.has(id):
			e.append("card %s repeated in the next round" % id)
	await _close(n)
	return e


func test_screen_layout() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 5, "stars": 0})
	n.show_home()
	await process_frame
	for b in _buttons(n):
		if (b as Button).custom_minimum_size.y < 56.0:
			e.append("small touch target on the home screen: %s" % (b as Button).text)
	await _wait_guard(n)
	n._start_mode(true)
	await process_frame
	var panels: BoxContainer = n._panels
	if panels == null or panels.get_child_count() != 2:
		e.append("two panels expected")
	else:
		n.size = Vector2(1500, 720)
		panels.resized.emit()
		if panels.vertical:
			e.append("wide: panels should sit side by side")
		n.size = Vector2(700, 900)
		n._set_orientation()
		if not panels.vertical:
			e.append("narrow: panels should stack")
	for b in _buttons(n):
		if (b as Button).custom_minimum_size.y < 56.0:
			e.append("small touch target in the round: %s" % (b as Button).text)
	# no hard-coded 1280 in the screen
	var src := FileAccess.get_file_as_string("res://src/ui/hai_nua_ban_do.gd")
	if src.contains("1280"):
		e.append("hard-coded 1280 in the UI script")
	await _close(n)
	return e


func test_screen_labels_and_pad() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3, "stars": 0})
	var starts := 0
	while n.ids.is_empty() and starts < 6:  # _start_mode is ignored while the tap guard runs
		starts += 1
		await _wait_guard(n)
		n._start_mode(true)
		await process_frame
	# a draft "true" card never shows the tick; the unsure note shows on the reveal
	var c: Dictionary = {"label": "true", "draft": true}
	if n._label_text(c).begins_with("✓"):
		e.append("draft card shows the verified tick")
	if not n._label_text({"label": "true"}).begins_with("✓"):
		e.append("signed-off card lost its tick")
	# bring the screen to the "place" phase of the first card (solo has no cover page)
	var tries := 0
	while n.phase != "place" and tries < 5:
		tries += 1
		await _wait_guard(n)
		n._step()
		await process_frame
	var card: Dictionary = n.current_card()
	if card.is_empty():
		e.append("no current card in the place phase: phase=%s pin_i=%d ids=%s tries=%d" % [str(n.phase), int(n.pin_i), str(n.ids), tries])
		return e
	n.place_pin(float(card["lat"]), float(card["lon"]))
	await _wait_guard(n)
	n.confirm_pin()
	await process_frame
	if str(card["label"]) == "true" and not _has_text(n, _loc.t("hnb_unsure_note")):
		e.append("draft card without the unsure note")
	for t in _texts(n):
		if str(t).contains("places.json"):
			e.append("developer path on screen")
	await _wait_guard(n)
	n._step()
	await process_frame
	await _wait_guard(n)
	# Confirm sits before the pad in the place panel
	var pad := _find_pad(n)
	var conf: Button = n._confirm
	if pad != null and conf != null and conf.get_index() > pad.get_index():
		e.append("Confirm must be above the pad")
	var src := FileAccess.get_file_as_string("res://src/ui/hai_nua_ban_do.gd")
	for k in ["ISLANDS", "HOANG_SA", "TRUONG_SA", "follow_focus", "has_focus()"]:
		if not src.contains(k):
			e.append("UI lacks %s" % k)
	await _close(n)
	return e


## The `used` list stays free of duplicates and a recycled round avoids the one just played.
func test_recycle_rounds() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 8, "stars": 0})
	await _wait_guard(n)
	n._start_mode(true)
	await process_frame
	var prev: Array = []
	for i in 6:
		prev = n.ids.duplicate()
		var seen := {}
		for id in n.used:
			if seen.has(id):
				e.append("duplicate in used")
			seen[id] = true
		n.start_round()
		if i > 2:
			for id in n.ids:
				if prev.has(id):
					e.append("round %d repeats a card of the previous round" % i)
	await _close(n)
	return e


func test_screen_guard_and_idle() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 11, "stars": 0})
	await _wait_guard(n)
	n._start_mode(false)
	await process_frame
	# a second tap right after a rebuild is ignored
	n._step()
	if n.phase != "cover_describer":
		e.append("double tap moved past the cover page (%s)" % n.phase)
	if not n.platform_idle():
		e.append("platform_idle must be true")
	var src := FileAccess.get_file_as_string("res://src/ui/hai_nua_ban_do.gd")
	if src.contains("func _process"):
		e.append("a static screen must not define _process")
	# the pad ignores taps outside the place phase
	n.place_pin(21.0, 105.8)
	if n.pin != Vector2.INF:
		e.append("a pin was placed outside the place phase")
	await _close(n)
	return e


func test_save_stars() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var n: Control = await _open({"seed": 21})
	await _wait_guard(n)
	n._start_mode(true)
	await process_frame
	for pin in HB.PINS_PER_ROUND:
		await _wait_guard(n)
		n._step()
		await process_frame
		var c: Dictionary = n.current_card()
		n.place_pin(float(c["lat"]), float(c["lon"]))
		await _wait_guard(n)
		n.confirm_pin()
		await process_frame
		await _wait_guard(n)
		n._step()
		await process_frame
	if int(_save.get_v("hnb_stars", 0)) != 6:
		e.append("stars %s, want 6" % _save.get_v("hnb_stars", 0))
	if int(_save.get_v("hnb_rounds", 0)) != 1:
		e.append("rounds")
	var rs: Dictionary = _save.get_v("hnb_region_stars", {})
	var sum := 0
	for k in rs:
		sum += int(rs[k])
	if sum != 6:
		e.append("region stars sum %d" % sum)
	# 6 stars opened north_central: the end-of-round page says so
	if not _has_text(n, _loc.pick(HB.region("north_central")["name"])):
		e.append("round end does not announce the new region")
	await _close(n)
	_save.d = _save._defaults()
	return e
