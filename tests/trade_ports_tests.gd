extends SceneTree
## Headless tests for "Thuong cang" (src/core/trade_logic.gd, src/data/trade_ports.json, src/ui/trade_ports.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/trade_ports_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## Autoplay section: a greedy bot must reach the goal of era 1, a do-nothing player must lose every era, a
## random-walk bot must fail era 4, and the goal must get harder relative to the greedy bot era by era.

var TL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	TL = load("res://src/core/trade_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_trade_ports_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_cards_valid, test_ui_keys, test_wind, test_prices, test_trading,
		test_costs_and_finish, test_risks, test_late_and_steam, test_deterministic, test_autoplay,
		test_screen_play, test_screen_home, test_screen_card_help,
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


func test_counts() -> Array:
	var e: Array = []
	if TL.era_count() != 4:
		e.append("need 4 eras, have %d" % TL.era_count())
	return e


func test_data_valid() -> Array:
	var e: Array = []
	var names: Dictionary = TL.good_names()
	var ids := {}
	for ei in TL.era_count():
		var er: Dictionary = TL.era(ei)
		var id := str(er["id"])
		if ids.has(id):
			e.append("duplicate era id " + id)
		ids[id] = true
		var ports: Array = er["ports"]
		if ports.size() < 4 or ports.size() > 5:
			e.append("%s: %d ports" % [id, ports.size()])
		var goods: Array = er["goods"]
		if goods.size() < 6 or goods.size() > 8:
			e.append("%s: %d goods" % [id, goods.size()])
		var pids := {}
		for p in ports:
			pids[str(p["id"])] = true
			for k in ["vi", "en"]:
				if str(p["name"].get(k, "")).strip_edges() == "":
					e.append("%s port %s: name needs vi and en" % [id, p["id"]])
			if int(p["x"]) < 0 or int(p["x"]) > 100 or int(p["y"]) < 0 or int(p["y"]) > 100:
				e.append("%s port %s outside the map" % [id, p["id"]])
		if pids.size() != ports.size():
			e.append("%s: duplicate port id" % id)
		for gd in goods:
			var g := str(gd["id"])
			if not names.has(g):
				e.append("%s: good %s has no name" % [id, g])
			if (gd["base"] as Array).size() != ports.size():
				e.append("%s good %s: base list does not match the ports" % [id, g])
			for b in gd["base"]:
				if int(b) < 1:
					e.append("%s good %s: price below 1" % [id, g])
			if not [1, 2].has(int(gd.get("support", 0))):
				e.append("%s good %s: support must be 1 or 2" % [id, g])
		# routes connect every port
		var seen := {str(ports[0]["id"]): true}
		var grew := true
		while grew:
			grew = false
			for r in er["routes"]:
				if not pids.has(str(r["a"])) or not pids.has(str(r["b"])):
					e.append("%s: route to a missing port %s-%s" % [id, r["a"], r["b"]])
					continue
				if seen.has(str(r["a"])) != seen.has(str(r["b"])):
					seen[str(r["a"])] = true
					seen[str(r["b"])] = true
					grew = true
		if seen.size() != ports.size():
			e.append("%s: ports are not all connected" % id)
		for r in er["routes"]:
			if int(r["months"]) < 1 or int(r["months"]) > 3:
				e.append("%s: route months" % id)
		for k in ["start_month", "turns", "gold", "cap", "upkeep", "target", "seed", "ins_rate"]:
			if not er.has(k):
				e.append("%s: missing %s" % [id, k])
		if int(er["turns"]) != 12:
			e.append("%s: turns should be 12" % id)
		for ev in er.get("events", []):
			if not ["true", "game"].has(str(ev["label"])):
				e.append("%s: event label" % id)
			if not pids.has(str(ev["port"])):
				e.append("%s: event port %s" % [id, ev["port"]])
			if _good_of(er, str(ev["good"])).is_empty():
				e.append("%s: event good %s not traded in the era" % [id, ev["good"]])
			if str(ev.get("vi", "")) == "" or str(ev.get("en", "")) == "" or not ev.has("context") or (ev.get("sources", []) as Array).is_empty():
				e.append("%s: event needs vi, en, context and sources" % id)
			if int(ev["turn"]) + int(ev["dur"]) > int(er["turns"]) + 1:
				e.append("%s: event runs past the end" % id)
		if not er["steam"] is bool:
			e.append("%s: steam flag" % id)
	if TL.era(3)["steam"] != true or TL.era(0)["steam"] != false:
		e.append("only the last era uses steamships")
	return e


func _good_of(er: Dictionary, g: String) -> Dictionary:
	for gd in er["goods"]:
		if str(gd["id"]) == g:
			return gd
	return {}


func test_cards_valid() -> Array:
	var e: Array = []
	var labels := ["true", "disputed", "game"]
	for ei in TL.era_count():
		var er: Dictionary = TL.era(ei)
		var cards: Array = []
		for p in er["ports"]:
			cards.append([str(p["id"]), p["card"]])
		cards.append([str(er["id"]) + "/story", er["story"]])
		for c in cards:
			var id: String = c[0]
			var card: Dictionary = c[1]
			if not labels.has(str(card.get("label", ""))):
				e.append("%s: bad label" % id)
			if str(card.get("vi", "")).strip_edges() == "" or str(card.get("en", "")).strip_edges() == "":
				e.append("%s: needs vi and en" % id)
			if str(card.get("label")) != "game" and (card.get("sources", []) as Array).is_empty():
				e.append("%s: a documented card needs sources" % id)
			for lang in ["vi", "en"]:
				for ch in str(card[lang]):
					if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
						e.append("%s: unusual character U+%04X" % [id, ch.unicode_at(0)])
						break
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/trade_ports.json"))
	for k in d:
		if not str(k).begins_with("tp_"):
			e.append("key without tp_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/trade_ports.gd")
	var rx := RegEx.new()
	rx.compile("[\"'](tp_[a-z0-9_]+)[\"']")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key) and key != "tp_best" and key != "tp_cleared" and key != "tp_runs" and key != "tp_assist" and key != "tp_runs_era" and key != "tp_help":
			e.append("screen uses missing key %s" % key)
	for code in ["done", "same", "noroute", "wind", "late", "gold"]:
		if not d.has("tp_err_" + code):
			e.append("missing sail error " + code)
	for code in ["done", "q", "goods", "space", "gold"]:
		if not d.has("tp_buy_err_" + code):
			e.append("missing buy error " + code)
	for w in ["ne", "sw", "calm", "steam"]:
		if not d.has("tp_wind_" + w):
			e.append("missing wind text " + w)
	for lb in ["true", "disputed", "game"]:
		if not d.has("tp_label_" + lb):
			e.append("missing label text " + lb)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func test_wind() -> Array:
	var e: Array = []
	var s: Dictionary = TL.new_game(0, 5)       # ports: 0 Oc Eo, 1 Angkor Borei, 2 Malay coast (west), 3 Giao Chi (north)
	s["month"] = 11                             # north-east monsoon: blows toward the south-west
	if TL.wind_of(11) != "ne" or TL.wind_of(7) != "sw" or TL.wind_of(4) != "calm":
		e.append("wind seasons")
	if TL.voyage_months(s, 0, 2) != 2:
		e.append("Oc Eo to the west is with the NE monsoon: 2 months, got %d" % TL.voyage_months(s, 0, 2))
	if TL.voyage_months(s, 0, 3) != 0 or TL.can_sail(s, 3) != "wind":
		e.append("Oc Eo to the north is against the NE monsoon on an open-sea route")
	if TL.voyage_months(s, 0, 1) != 2:
		e.append("coastal/river route against the wind takes one extra month, got %d" % TL.voyage_months(s, 0, 1))
	s["month"] = 7
	if TL.voyage_months(s, 0, 3) != 2 or TL.voyage_months(s, 0, 2) != 0:
		e.append("SW monsoon flips the open routes")
	if TL.voyage_months(s, 0, 1) != 1:
		e.append("with the wind the coastal route takes its base time")
	s["month"] = 4
	if TL.voyage_months(s, 0, 2) != 2 or TL.voyage_months(s, 0, 3) != 2:
		e.append("calm months: every route open")
	if TL.can_sail(s, 0) != "same":
		e.append("sailing to the port you are in")
	var s2: Dictionary = TL.new_game(1, 5)
	s2["at"] = 4
	if TL.can_sail(s2, 1) != "noroute":
		e.append("no direct route Champa -> Thang Long")
	return e


func test_prices() -> Array:
	var e: Array = []
	var s: Dictionary = TL.new_game(0, 7)
	var p0: int = TL.price(s, 0, "pearls")
	if p0 < 1 or TL.price(s, 2, "pearls") < 1:
		e.append("price at least 1")
	TL.buy(s, "pearls", 5)
	var p1: int = TL.price(s, 0, "pearls")
	if p1 <= p0:
		e.append("buying should raise the local price")
	TL.sell(s, "pearls", 5)
	if TL.price(s, 0, "pearls") >= p1:
		e.append("selling should lower the local price")
	# seasons
	var gd: Dictionary = {"cheap": [1], "dear": [7]}
	if TL.season_pct(gd, 1) >= 100 or TL.season_pct(gd, 7) <= 100 or TL.season_pct(gd, 4) != 100:
		e.append("season multipliers")
	# an event changes the price while it is active only
	var s2: Dictionary = TL.new_game(0, 7)
	var ev: Dictionary = TL.era(0)["events"][0]       # turn 3, 3 turns, oc_eo beads x0.75
	var before: int = TL.price(s2, 0, "beads")
	for i in int(ev["turn"]):
		TL.wait_month(s2)
	var with_ev: int = TL.event_pct(s2, 0, "beads")
	if with_ev != int(ev["pct"]):
		e.append("event active at its turn: %d" % with_ev)
	for i in int(ev["dur"]):
		TL.wait_month(s2)
	if TL.event_pct(s2, 0, "beads") != 100:
		e.append("event over")
	if before < 1:
		e.append("price")
	return e


func test_trading() -> Array:
	var e: Array = []
	var s: Dictionary = TL.new_game(0, 3)
	var g0 := int(s["gold"])
	if TL.buy(s, "rice", 0) or TL.can_buy(s, "rice", 0) != "q":
		e.append("zero quantity refused")
	if TL.can_buy(s, "rice", TL.capacity(s) + 1) != "space":
		e.append("capacity enforced")
	if TL.can_buy(s, "nothing", 1) != "goods":
		e.append("unknown good")
	var pr: int = TL.price(s, 0, "rice")
	if not TL.buy(s, "rice", 4):
		e.append("buy 4 rice refused")
	if int(s["gold"]) != g0 - pr * 4 or int(s["cargo"]["rice"]) != 4:
		e.append("gold or cargo wrong after buying")
	var richest: int = TL.max_buy(s, "gold")
	if richest > TL.free_space(s):
		e.append("max_buy over free space")
	if TL.can_sell(s, "rice", 5) != "hold":
		e.append("cannot sell more than held")
	var got: int = TL.sale_value(s, 0, "rice", 4)
	if got != TL.price(s, 0, "rice") * 4 * (100 - TL.tax_of(s, 0)) / 100:
		e.append("sale value includes the port tax")
	var gold_b := int(s["gold"])
	TL.sell(s, "rice", 4)
	if int(s["gold"]) != gold_b + got or int(s["cargo"]["rice"]) != 0 or int(s["paid"]["rice"]) != 0:
		e.append("sell bookkeeping")
	# money limit
	var poor: Dictionary = TL.new_game(0, 3)
	poor["gold"] = 10
	if TL.can_buy(poor, "gold", 1) != "gold":
		e.append("cannot buy what you cannot afford")
	return e


func test_costs_and_finish() -> Array:
	var e: Array = []
	var s: Dictionary = TL.new_game(0, 3)
	var g0 := int(s["gold"])
	TL.wait_month(s)
	if int(s["gold"]) != g0 - int(TL.era(0)["upkeep"]) or int(s["turn"]) != 1 or int(s["month"]) != 12:
		e.append("a month costs the crew upkeep and advances the calendar")
	TL.wait_month(s)
	if int(s["month"]) != 1:
		e.append("month wraps December -> January")
	# arrival pays the port fee
	var s2: Dictionary = TL.new_game(0, 3)
	s2["month"] = 7
	var rep: Dictionary = TL.sail(s2, 3)
	if not rep["ok"] or int(rep["fee"]) != int(TL.era(0)["ports"][3]["fee"]) or int(s2["at"]) != 3 or int(s2["turn"]) != 2:
		e.append("sail result: %s" % str(rep))
	if int(s2["gold"]) != g0 - int(rep["fee"]) - 2 * int(TL.era(0)["upkeep"]):
		e.append("sail cost: upkeep per month plus the fee, got %d" % int(s2["gold"]))
	# finishing sells the cargo and decides the win
	var s3: Dictionary = TL.new_game(0, 3)
	TL.buy(s3, "rice", 4)
	var p: int = TL.finish(s3)
	if not bool(s3["finished"]) or TL.cargo_count(s3) != 0:
		e.append("finish must sell the cargo")
	if TL.can_buy(s3, "rice", 1) != "done" or TL.can_sail(s3, 1) != "done":
		e.append("nothing after finish")
	if bool(s3["won"]) != (p >= TL.target(s3)):
		e.append("won flag")
	# upkeep never makes gold negative
	var s4: Dictionary = TL.new_game(0, 3)
	s4["gold"] = 3
	TL.wait_month(s4)
	if int(s4["gold"]) != 0:
		e.append("gold floors at 0")
	return e


func test_risks() -> Array:
	var e: Array = []
	var found_storm := false
	var found_pirate := false
	var esc_ok := false
	var ins_ok := false
	for sd in range(1, 400):
		var a: Dictionary = TL.new_game(0, sd)
		a["month"] = 7
		TL.buy(a, "rice", 8)
		var b: Dictionary = a.duplicate(true)
		var c: Dictionary = a.duplicate(true)
		var r1: Dictionary = TL.sail(a, 3)
		for ev in r1["events"]:
			if str(ev["type"]) == "pirates" and not found_pirate:
				found_pirate = true
				# same seed with an escort: no pirate loss
				TL.set_escort(b, true)
				var r2: Dictionary = TL.sail(b, 3)
				var still := false
				for ev2 in r2["events"]:
					if str(ev2["type"]) == "pirates":
						still = true
				if still:
					e.append("an escort must stop the pirates")
				else:
					esc_ok = true
			if str(ev["type"]) == "storm" and not found_storm and int(r1["lost_paid"]) > 0:
				found_storm = true
				TL.set_insure(c, true)
				var r3: Dictionary = TL.sail(c, 3)
				if int(r3["refund"]) <= 0 or int(r3["refund"]) > int(r3["lost_paid"]):
					e.append("insurance refund %d for a loss of %d" % [r3["refund"], r3["lost_paid"]])
				elif int(r3["refund"]) != int(r3["lost_paid"]) * TL.INSURED_REFUND / 100:
					e.append("refund is 70% of the lost cost")
				else:
					ins_ok = true
				if TL.sail_cost(c, 3) != 0 and bool(c["insured"]):
					e.append("insurance flag resets after sailing")
		if found_storm and found_pirate:
			break
	if not found_storm or not found_pirate:
		e.append("no storm or pirates in 400 seeds (risk tables too low?)")
	if not esc_ok or not ins_ok:
		e.append("escort/insurance not exercised")
	# assist mode halves the risk
	var n: Dictionary = TL.new_game(0, 1, false)
	var h: Dictionary = TL.new_game(0, 1, true)
	n["month"] = 7
	h["month"] = 7
	if TL.risk_pirate(h, 0, 3) != TL.risk_pirate(n, 0, 3) / 2 or TL.risk_storm(h, 0, 3) != TL.risk_storm(n, 0, 3) / 2:
		e.append("assist halves risks")
	# storm months double the storm chance
	var m: Dictionary = TL.new_game(0, 1)
	m["month"] = 3
	var calm: int = TL.risk_storm(m, 0, 3)
	m["month"] = 8
	if TL.risk_storm(m, 0, 3) != calm * 2:
		e.append("storm months double the storm chance")
	return e


func test_late_and_steam() -> Array:
	var e: Array = []
	var s: Dictionary = TL.new_game(0, 4)
	s["month"] = 7
	s["turn"] = 11
	if TL.can_sail(s, 3) != "late":
		e.append("a 2-month voyage with 1 turn left is too late, got '%s'" % TL.can_sail(s, 3))
	TL.wait_month(s)
	if TL.wait_month(s):
		e.append("no waiting beyond the last turn")
	# steamships ignore the wind and burn fuel
	var st: Dictionary = TL.new_game(3, 4)
	for m in [1, 4, 7, 11]:
		st["month"] = m
		if TL.voyage_months(st, 0, 2) != 2:
			e.append("steam era: month %d should be open, got %d" % [m, TL.voyage_months(st, 0, 2)])
	var fuel := int(TL.route(st, 0, 2)["fuel"])
	if TL.sail_cost(st, 2) != fuel:
		e.append("steam sail cost is the fuel fee")
	var g0 := int(st["gold"])
	TL.sail(st, 2)
	if int(st["gold"]) > g0 - fuel:
		e.append("fuel not charged")
	return e


func test_deterministic() -> Array:
	var e: Array = []
	for ei in TL.era_count():
		var a: Dictionary = TL.run_greedy(ei, 3)
		var b: Dictionary = TL.run_greedy(ei, 3)
		if TL.profit(a) != TL.profit(b) or str(a["log"]) != str(b["log"]):
			e.append("era %d: greedy replay differs" % ei)
		var r1: Dictionary = TL.run_random(ei, 3, 9)
		var r2: Dictionary = TL.run_random(ei, 3, 9)
		if TL.profit(r1) != TL.profit(r2):
			e.append("era %d: random bot replay differs" % ei)
	var x: Dictionary = TL.new_game(0, 11)
	var y: Dictionary = TL.new_game(0, 12)
	TL.wait_month(x)
	TL.wait_month(y)
	if str(x["drift"]) == str(y["drift"]):
		e.append("different seeds should give different markets")
	return e


func _median(a: Array) -> int:
	var b := a.duplicate()
	b.sort()
	return int(b[b.size() / 2])


func test_autoplay() -> Array:
	var e: Array = []
	var seeds := range(1, 17)
	var ratios: Array = []
	for ei in TL.era_count():
		var tg := int(TL.era(ei)["target"])
		var gp: Array = []
		var wins := 0
		for sd in seeds:
			var s: Dictionary = TL.run_greedy(ei, sd)
			gp.append(TL.profit(s))
			if bool(s["won"]):
				wins += 1
		var rp: Array = []
		var rwins := 0
		for k in range(1, 41):
			var r: Dictionary = TL.run_random(ei, 1 + k % 8, k)
			rp.append(TL.profit(r))
			if bool(r["won"]):
				rwins += 1
		# do nothing: wait every month
		var idle: Dictionary = TL.new_game(ei, 3)
		while TL.turns_left(idle) > 0:
			TL.wait_month(idle)
		TL.finish(idle)
		var med := _median(gp)
		ratios.append(float(tg) / float(maxi(med, 1)))
		print("AUTOPLAY era %d goal %d | greedy wins %d/16 median %d | random wins %d/40 median %d | idle %d" % [ei + 1, tg, wins, med, rwins, _median(rp), TL.profit(idle)])
		if bool(idle["won"]) or TL.profit(idle) >= 0:
			e.append("era %d: doing nothing must lose money (profit %d)" % [ei + 1, TL.profit(idle)])
		if rwins > 0 and ei == 3:
			e.append("era 4: the random-walk bot reached the goal %d times" % rwins)
		if ei == 0 and wins < 12:
			e.append("era 1: the greedy bot should win on most seeds, won %d/16" % wins)
		if ei == 0:
			for sd in [2, 3, 6, 7, 8]:
				if not bool(TL.run_greedy(0, sd)["won"]):
					e.append("era 1 seed %d: greedy bot must reach the goal" % sd)
		if med < 1:
			e.append("era %d: greedy bot cannot make money at all" % [ei + 1])
	for i in range(1, ratios.size()):
		if ratios[i] <= ratios[i - 1]:
			e.append("difficulty must rise: goal/greedy ratio era %d %.2f <= era %d %.2f" % [i + 1, ratios[i], i, ratios[i - 1]])
	print("AUTOPLAY ratios goal/greedy-median: %s" % str(ratios))
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/trade_ports.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_play() -> Array:
	var e: Array = []
	_save.mark_seen("tp_help")
	var n: Control = await _open({"era": 0, "seed": 2})
	if n.s.is_empty() or n._chart == null:
		e.append("era did not start")
		return e
	await process_frame
	var ch: Control = n._chart
	if ch.size.x < 150 or ch.size.y < 120:
		e.append("chart has no room: %s" % str(ch.size))
	if n.buy_ui("gold", 1000) != "space":
		e.append("buying over capacity must be refused")
	if n.sell_ui("rice", 1) != "hold":
		e.append("selling nothing must be refused")
	if n.buy_ui("rice", 2) != "":
		e.append("buy refused")
	n.sell_ui("rice", -1)
	# the chart finds ports by position
	var p1: Vector2 = ch._pos(1)
	if ch.port_at(p1) != 1:
		e.append("port_at should find a port at its own position")
	# drive the whole era with the greedy plan through the screen
	var guard := 0
	while not n._result_shown and guard < 80:
		guard += 1
		for g in TL.goods_ids(TL.era(0)):
			if int(n.s["cargo"][g]) > 0:
				n.sell_ui(g, -1)
		var mv: Dictionary = TL.plan_move(n.s)
		if mv.is_empty():
			n.wait_ui()
			continue
		n.choose_dest(int(mv["to"]))
		n.buy_ui(str(mv["good"]), -1)
		var rep: Dictionary = n.sail_ui()
		if not bool(rep.get("ok", false)):
			n.wait_ui()
		await process_frame
	if not n._result_shown:
		e.append("run never ended")
	var best: Variant = _save.get_v("tp_best", {})
	if not (best is Dictionary) or not (best as Dictionary).has("oceo"):
		e.append("best profit not saved: %s" % str(best))
	if bool(n.s["won"]):
		var cl: Variant = _save.get_v("tp_cleared", {})
		if not (cl is Dictionary) or not bool((cl as Dictionary).get("oceo", false)):
			e.append("a won era must be saved as cleared")
	else:
		e.append("greedy bot on seed 2 should have won era 1 through the screen")
	if int(_save.get_v("tp_runs", 0)) != 1:
		e.append("tp_runs not counted")
	if n.buy_ui("rice", 1) != "done":
		e.append("no action after the result")
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("tp_cleared", {})
	var n: Control = await _open({})
	if not n.unlocked(0) or n.unlocked(1):
		e.append("only era 1 is open at the start")
	_save.set_v("tp_cleared", {"oceo": true})
	if not n.unlocked(1) or n.unlocked(2):
		e.append("reaching a goal opens the next era")
	_save.set_v("tp_assist", false)
	n._toggle_assist()
	if not n.assist_on():
		e.append("assist toggle")
	n.open_era(0, 1)
	if not bool(n.s["assist"]):
		e.append("assist must reach the game state")
	n.queue_free()
	await process_frame
	_save.set_v("tp_assist", false)
	return e


func test_screen_card_help() -> Array:
	var e: Array = []
	_save.d["seen"] = []
	var n: Control = await _open({"era": 1, "seed": 1})
	if n._chart != null or n.s.is_empty():
		e.append("first play should show the help before the board")
	n._show_help(true)
	n._build_play()
	await process_frame
	if n._chart == null:
		e.append("play view should come back from the help")
	n._show_card(2)
	await process_frame
	if n._chart != null:
		e.append("card view replaces the board")
	n._build_play()
	await process_frame
	if n._chart == null or int(n.s["turn"]) != 0:
		e.append("closing the card must keep the run")
	n.show_hint()
	n.queue_free()
	await process_frame
	return e
