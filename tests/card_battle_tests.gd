extends SceneTree
## Headless tests for "Binh thu bai" (src/core/card_battle_logic.gd, src/data/card_battle.json, src/ui/card_battle.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/card_battle_tests.gd --quit-after 3000
## Scratch save path is used; the real save is not touched. Prints autoplay numbers (smart bot / random bot / idle).

var CB: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	CB = load("res://src/core/card_battle_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_cb_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_cards_valid, test_battles_valid, test_ui_keys, test_deck_rules, test_unit_rules,
		test_effects, test_terrain, test_ai_deterministic, test_offers, test_plans_win, test_idle_loses,
		test_random_games, test_assist, test_screens,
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


## A battle with a fixed hand (ids) and Luong, no foe units, for rule tests.
func _lab(hand: Array, lu: int = 9, bi: int = 0) -> Dictionary:
	var s: Dictionary = CB.new_battle(bi, CB.starter_deck(), 1)
	s["hand"][0] = hand.duplicate()
	s["lu"][0] = lu
	s["u"][1] = [null, null, null]
	return s


func test_counts() -> Array:
	var e: Array = []
	var col: Array = CB.collectible()
	if col.size() != 48:
		e.append("need 48 collectible cards, have %d" % col.size())
	if CB.battle_count() != 6:
		e.append("need 6 battles")
	# every collectible card is either in the starting collection or in exactly one battle pool
	var seen: Dictionary = {}
	for id in CB.start_owned():
		seen[id] = int(seen.get(id, 0)) + 1
	for b in CB.battles():
		if (b["pool"] as Array).size() != 6:
			e.append("pool of %s must have 6 cards" % b["id"])
		for id in b["pool"]:
			seen[id] = int(seen.get(id, 0)) + 1
	for id in col:
		if int(seen.get(id, 0)) != 1:
			e.append("card %s is obtainable %d times" % [id, int(seen.get(id, 0))])
	return e


func test_cards_valid() -> Array:
	var e: Array = []
	var codex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tactics_codex.json"))
	var cx: Dictionary = {}
	for it in codex["items"]:
		cx[str(it["id"])] = it
	var ppl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/people.json"))
	var pid: Dictionary = {}
	for p in ppl["people"]:
		pid[str(p["id"])] = true
	var types := {"tuong": 0, "quan": 0, "ke": 0, "dia": 0}
	var ids: Dictionary = {}
	for c in CB.cards():
		var id := str(c["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		var foe := bool(c.get("foe", false))
		if not foe:
			types[str(c["type"])] = int(types[str(c["type"])]) + 1
			if not ["true", "disputed"].has(str(c["label"])):
				e.append("%s: collectible card needs label true/disputed" % id)
			if (c["src"] as Array).is_empty():
				e.append("%s: needs a source" % id)
		for k in ["name", "note"]:
			if str(c[k].get("vi", "")).strip_edges() == "" or str(c[k].get("en", "")).strip_edges() == "":
				e.append("%s: %s needs vi and en" % [id, k])
		for lang in ["vi", "en"]:
			for ch in str(c["note"][lang]) + str(c["name"][lang]):
				if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
					e.append("%s: unusual char U+%04X" % [id, ch.unicode_at(0)])
					break
		if c.has("codex") and not cx.has(str(c["codex"])):
			e.append("%s: unknown codex item %s" % [id, c["codex"]])
		if c.has("person") and not pid.has(str(c["person"])):
			e.append("%s: unknown person %s" % [id, c["person"]])
		if CB.is_unit(c):
			if int(c["hp"]) < 1 or int(c["atk"]) < 0 or int(c["cost"]) < 1 or int(c["cost"]) > 5:
				e.append("%s: bad stats" % id)
			if not ["bo", "cung", "voi", "thuyen", "ky", "tuong"].has(str(c["kind"])):
				e.append("%s: bad kind" % id)
		if str(c["type"]) == "dia" and not CB.TERRAINS.has(str(c["terr"])):
			e.append("%s: bad terrain" % id)
		if str(c["type"]) == "ke" and not ["none", "lane", "mine", "foe"].has(str(c.get("tg", ""))):
			e.append("%s: Ke needs a valid tg" % id)
		for fx in c.get("fx", []):
			if not ["dmg_unit", "dmg_base", "heal_base", "atk_all", "hp_all", "draw", "lu", "starve", "weak_all", "stake", "haste", "ambush", "strike", "feint", "persuade", "truce", "terrain"].has(str(fx[0])):
				e.append("%s: unknown effect %s" % [id, fx[0]])
	if types["tuong"] < 8 or types["quan"] < 12 or types["ke"] < 10 or types["dia"] < 5:
		e.append("type counts too small: %s" % str(types))
	# meanings that must stay accurate
	if str(CB.card("k_coc_ngam")["codex"]) != "coc_ngam" or str(CB.card("k_vuon_khong")["codex"]) != "vuon_khong":
		e.append("codex links changed")
	return e


func test_battles_valid() -> Array:
	var e: Array = []
	var prev := {}
	for bi in CB.battle_count():
		var b: Dictionary = CB.battles()[bi]
		for k in ["name", "intro", "tip", "foe_tip"]:
			if str(b[k]["vi"]) == "" or str(b[k]["en"]) == "":
				e.append("%s: %s needs vi and en" % [b["id"], k])
		var d: Dictionary = b["debrief"]
		if not ["true", "disputed"].has(str(d["label"])) or (d["sources"] as Array).is_empty() or str(d["vi"]) == "" or str(d["en"]) == "" or str(d["caveat"]["vi"]) == "":
			e.append("%s: bad debrief" % b["id"])
		for id in b["foe"]["queue"]:
			if CB.card(str(id)).is_empty():
				e.append("%s: unknown foe card %s" % [b["id"], id])
		for rule in b["foe"]["ai"]:
			if not ["rush", "block", "fill"].has(str(rule)):
				e.append("%s: unknown ai rule" % b["id"])
		for pr in b["start_foe"]:
			if CB.card(str(pr[1])).is_empty():
				e.append("%s: unknown start foe" % b["id"])
		if int(b["limit"]) < 8 or int(b["limit"]) > 16:
			e.append("%s: odd turn limit" % b["id"])
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/card_battle.json"))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if not str(k).begins_with("cbt_"):
			e.append("key without cbt_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/card_battle.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(cbt_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for t in ["tuong", "quan", "ke", "dia"]:
		if not d.has("cbt_type_" + t) or not d.has("cbt_types_" + t):
			e.append("missing type text " + t)
	for t in CB.TERRAINS:
		if not d.has("cbt_terr_" + t) or not d.has("cbt_terr_desc_" + t):
			e.append("missing terrain text " + t)
	for c in CB.cards():
		for fx in c.get("fx", []):
			if not d.has("cbt_fx_" + str(fx[0])):
				e.append("missing effect text " + str(fx[0]))
	for code in ["over", "turn", "hand", "lu", "taken", "same", "lane", "no_mine", "no_foe"]:
		if not d.has("cbt_err_" + code):
			e.append("missing error text " + code)
	for i in range(1, 9):
		if not d.has("cbt_help_%d" % i):
			e.append("missing help line %d" % i)
	if str(d["cbt_game_numbers"]["vi"]).find("không phải lịch sử") < 0:
		e.append("game-numbers notice must say 'không phải lịch sử'")
	return e


func test_deck_rules() -> Array:
	var e: Array = []
	var owned: Dictionary = CB.start_owned()
	if not CB.deck_errors(CB.starter_deck(), owned).is_empty():
		e.append("starter deck must be legal")
	var small: Array = CB.starter_deck().slice(0, 5)
	if not CB.deck_errors(small, owned).has("size_low"):
		e.append("size_low")
	var big: Array = CB.starter_deck() + CB.starter_deck()
	var er: Array = CB.deck_errors(big, owned)
	if not er.has("size_high") or not er.has("copies"):
		e.append("size_high/copies: %s" % str(er))
	if not CB.deck_errors(CB.starter_deck() + ["t_quang_trung"], owned).has("owned"):
		e.append("not owned card must be refused")
	if not CB.deck_errors(CB.starter_deck() + ["f_han_bo"], owned).has("unknown"):
		e.append("enemy-only cards are not allowed")
	var o2: Dictionary = owned.duplicate()
	o2["t_quang_trung"] = 2
	if not CB.deck_errors(CB.starter_deck() + ["t_quang_trung", "t_quang_trung"], o2).has("copies"):
		e.append("a General has max 1 copy")
	var fixed: Array = CB.fix_deck(big + ["zzz"], owned)
	if not CB.deck_errors(fixed, owned).is_empty():
		e.append("fix_deck must give a legal deck: %s" % str(CB.deck_errors(fixed, owned)))
	if not CB.deck_errors(CB.fix_deck([], owned), owned).is_empty():
		e.append("fix_deck of an empty deck must give a legal deck")
	for bi in CB.battle_count():
		var pd: Array = CB.battles()[bi]["plan_deck"]
		var ow: Dictionary = CB.start_owned()
		# plan deck may use at most ONE card of each earlier battle's first triple
		for j in bi:
			var pool: Array = CB.battles()[j]["pool"]
			var used := 0
			for k in 3:
				used += pd.count(pool[k])
				ow[pool[k]] = 0
			if used > 1:
				e.append("battle %d plan deck uses %d cards of the battle-%d offer" % [bi + 1, used, j + 1])
			var pick := ""
			for k in 3:
				if pd.has(pool[k]):
					pick = str(pool[k])
			if pick != "":
				ow[pick] = 1
		for id in pd:
			if not CB.start_owned().has(id):
				var in_earlier := false
				for j in bi:
					if (CB.battles()[j]["pool"] as Array).slice(0, 3).has(id):
						in_earlier = true
				if not in_earlier:
					e.append("battle %d plan deck uses %s that the player cannot have yet" % [bi + 1, id])
		if not CB.deck_errors(pd, _owned_for(pd)).is_empty():
			e.append("battle %d plan deck is not legal" % [bi + 1])
	return e


func _owned_for(deck: Array) -> Dictionary:
	var o: Dictionary = CB.start_owned()
	for id in deck:
		if int(o.get(id, 0)) < deck.count(id):
			o[id] = deck.count(id)
	return o


func _picks(deck: Array) -> Dictionary:
	return {}


func test_unit_rules() -> Array:
	var e: Array = []
	var s := _lab(["q_giao", "q_ky_binh", "q_cung", "q_giao"], 9)
	if CB.play(s, 0, 0)["ok"] != true:
		e.append("unit into empty lane")
	if CB.can_play(s, 0, 0, 0) != "":
		pass
	var r: Variant = CB.play(s, 0, 0)
	if r["ok"] or r["why"] != "taken":
		e.append("one unit per lane: %s" % str(r))
	if int(s["lu"][0]) != 8:
		e.append("cost not paid: %d" % int(s["lu"][0]))
	# a new unit does not attack at the end of the turn it came; the charging cavalry does
	var hp0 := int(s["hp"][1])
	CB.play(s, 0, 1)   # ky binh (xung) into lane 1
	var s2 := s.duplicate(true)
	s2["u"][1] = [null, null, null]
	s2["hand"][1] = []
	s2["deck"][1] = []
	CB.end_turn(s)
	if hp0 - int(s["hp"][1]) != 3:
		e.append("only the cavalry should have hit the base for 3, base lost %d" % (hp0 - int(s["hp"][1])))
	# ranged takes no counter-hit
	var t := _lab(["q_cung"], 9)
	t["u"][1][0] = CB.make_unit("f_han_thuyen")
	(t["u"][1][0] as Dictionary)["new"] = true
	CB.play(t, 0, 0)
	(t["u"][0][0] as Dictionary)["new"] = false
	var foe_before := int(t["u"][1][0]["hp"])
	CB._attack(t, 0, 0, 1, true)
	if int(t["u"][0][0]["hp"]) != 1 or int(t["u"][1][0]["hp"]) != foe_before - 2:
		e.append("archer: no counter-hit expected")
	# melee takes the counter-hit
	var m := _lab(["q_khien"], 9)
	m["u"][1][1] = CB.make_unit("f_han_bo")
	CB.play(m, 0, 1)
	(m["u"][0][1] as Dictionary)["new"] = false
	CB._attack(m, 0, 1, 1, true)
	if int(m["u"][0][1]["hp"]) != 2 or m["u"][1][1] != null:
		e.append("melee counter-hit rule")
	# win / lose
	var w := _lab([], 9)
	w["hp"][1] = 1
	w["u"][0][0] = CB.make_unit("q_giao")
	(w["u"][0][0] as Dictionary)["new"] = false
	CB.end_turn(w)
	if not w["over"] or not w["won"]:
		e.append("empty lane hit must win when the enemy base reaches 0")
	# turn limit
	var tl: Dictionary = CB.new_battle(1, CB.starter_deck(), 3)
	tl["hp"][0] = 999
	tl["max"][0] = 999
	var n := 0
	while not tl["over"] and n < 100:
		CB.end_turn(tl)
		n += 1
	if not tl["over"] or tl["won"]:
		e.append("time must run out as a loss")
	return e


func test_effects() -> Array:
	var e: Array = []
	# persuade removes a weak enemy only
	var s := _lab(["k_du_hang", "k_du_hang"], 9)
	s["u"][1][0] = CB.make_unit("f_han_bo")
	s["u"][1][1] = CB.make_unit("f_han_thuyen_lon")
	CB.play(s, 0, 0)
	if s["u"][1][0] != null:
		e.append("weak enemy should surrender")
	CB.play(s, 0, 1)
	if s["u"][1][1] == null:
		e.append("strong enemy must not surrender")
	# targets
	var t := _lab(["k_phuc_kich", "k_cat_tiep_te"], 9)
	if CB.play(t, 0, 0)["why"] != "no_mine" or CB.play(t, 1, 0)["why"] != "no_foe":
		e.append("target checks")
	# ambush: double damage, no counter
	var a := _lab(["q_nghia_quan", "k_phuc_kich"], 9)
	a["u"][1][0] = CB.make_unit("f_minh_bo")
	CB.play(a, 0, 0)
	CB.play(a, 0, 0)
	if int(a["u"][0][0]["hp"]) != 3 or a["u"][1][0] != null:
		e.append("ambush: 6 damage kills a 3-health unit with no counter")
	# stakes hurt the first attacker only once
	var k := _lab(["k_coc_ngam"], 9)
	CB.play(k, 0, 0)
	k["u"][1][0] = CB.make_unit("f_han_thuyen")
	(k["u"][1][0] as Dictionary)["new"] = false
	CB._attack(k, 1, 0, 1, true)
	if k["u"][1][0] != null or int(k["trap"][0][0]) != 0:
		e.append("stakes (4) must kill a 3-health boat and be used up")
	# starve lowers the enemy Luong next turn
	var v := _lab(["k_vuon_khong"], 9, 2)
	CB.play(v, 0, -1)
	if (v["starve"][1] as Array).size() != 2:
		e.append("starve for 2 turns")
	# truce
	var tr := _lab(["k_tam_hoa"], 9)
	tr["u"][1][0] = CB.make_unit("f_han_thuyen")
	(tr["u"][1][0] as Dictionary)["new"] = false
	CB.play(tr, 0, -1)
	var h := int(tr["hp"][0])
	CB._attack_phase(tr, 1)
	if int(tr["hp"][0]) != h:
		e.append("truce: no enemy attack")
	# feint: dodge
	var f := _lab(["q_giao", "k_gia_thua"], 9)
	f["u"][1][0] = CB.make_unit("f_han_thuyen")
	(f["u"][1][0] as Dictionary)["new"] = false
	CB.play(f, 0, 0)
	CB.play(f, 0, 0)
	CB._attack(f, 1, 0, 1, true)
	if int(f["u"][0][0]["hp"]) != 2:
		e.append("feint: unit must not be hurt")
	# general effects
	var g := _lab(["t_tran_hung_dao", "q_giao"], 9)
	CB.play(g, 1, 1)
	CB.play(g, 0, 0)
	if int(g["u"][0][1]["atk"]) != 3:
		e.append("atk_all +1")
	return e


func test_terrain() -> Array:
	var e: Array = []
	var s := _lab(["d_dam_lay"], 9)
	s["u"][1][0] = CB.make_unit("f_minh_ky")
	CB.play(s, 0, 0)
	if CB.eff_atk(s, 1, 0) != 0:
		e.append("marsh: cavalry 3 - 3 = 0, got %d" % CB.eff_atk(s, 1, 0))
	s["u"][1][1] = CB.make_unit("f_minh_bo")
	s["terr"][0][1] = "marsh"
	if CB.eff_atk(s, 1, 1) != 2:
		e.append("marsh: infantry -1")
	var t := _lab([], 9)
	t["u"][1][0] = CB.make_unit("f_nguyen_thuyen")
	t["terr"][0][0] = "tide"
	CB._attack_phase(t, 0)
	if int(t["u"][1][0]["hp"]) != 1:
		e.append("tide: boat takes 3 (4 -> 1)")
	var w := _lab([], 9)
	w["terr"][0][2] = "wall"
	w["u"][1][2] = CB.make_unit("f_han_bo")
	(w["u"][1][2] as Dictionary)["new"] = false
	var h := int(w["hp"][0])
	CB._attack(w, 1, 2, 1, true)
	if int(w["hp"][0]) != h:
		e.append("wall blocks base damage")
	var l := _lab([], 9)
	l["terr"][1][0] = "line"
	l["u"][0][0] = CB.make_unit("q_nghia_quan")
	(l["u"][0][0] as Dictionary)["new"] = false
	l["u"][1][0] = CB.make_unit("f_han_bo")
	CB._attack(l, 0, 0, 1, true)
	if l["u"][1][0] != null:
		e.append("line: 3 - 1 = 2 kills a 2-health unit")
	var f := _lab([], 9)
	f["terr"][0][0] = "forest"
	f["u"][0][0] = CB.make_unit("q_giao")
	(f["u"][0][0] as Dictionary)["hp"] = 1
	CB._start_turn(f, 0)
	if int(f["u"][0][0]["hp"]) != 2:
		e.append("forest heals 1")
	return e


func test_ai_deterministic() -> Array:
	var e: Array = []
	for bi in CB.battle_count():
		var a: Dictionary = CB.run(bi, CB.battles()[bi]["plan_deck"], 5, "smart")
		var b: Dictionary = CB.run(bi, CB.battles()[bi]["plan_deck"], 5, "smart")
		if str(a["state"]["u"]) != str(b["state"]["u"]) or a["turns"] != b["turns"] or a["hp"] != b["hp"]:
			e.append("battle %d: same seed gave different games" % (bi + 1))
	# the enemy does not depend on the seed: its first plays are identical with different shuffles
	var s1: Dictionary = CB.new_battle(2, CB.starter_deck(), 1)
	var s2: Dictionary = CB.new_battle(2, CB.starter_deck(), 99)
	CB.end_turn(s1)
	CB.end_turn(s2)
	if str(s1["u"][1]) != str(s2["u"][1]):
		e.append("enemy first turn must not depend on the seed")
	# rush: Mongol cavalry takes an empty lane
	var r: Dictionary = CB.new_battle(2, CB.starter_deck(), 1)
	CB.end_turn(r)
	var cav := false
	for u in r["u"][1]:
		if u != null and (CB.card(str(u["id"])).get("tr", []) as Array).has("xung"):
			cav = true
	if not cav:
		e.append("rush rule: cavalry expected on turn 1 of the Mongol battle")
	return e


func test_offers() -> Array:
	var e: Array = []
	var o: Dictionary = CB.start_owned()
	var of0: Array = CB.offers_for(0, 0, o)
	if of0 != (CB.battles()[0]["pool"] as Array).slice(0, 3):
		e.append("first offer is the first triple")
	var of1: Array = CB.offers_for(0, 1, o)
	if of1 != (CB.battles()[0]["pool"] as Array).slice(3, 6):
		e.append("second win offers the second triple")
	for id in (CB.battles()[0]["pool"] as Array):
		o[id] = CB.max_copies(str(id))
	if not CB.offers_for(0, 0, o).is_empty():
		e.append("nothing to offer when all owned")
	return e


func test_plans_win() -> Array:
	var e: Array = []
	var lines: Array = []
	for bi in CB.battle_count():
		var deck: Array = CB.battles()[bi]["plan_deck"]
		var wins := 0
		var turns := 0
		var hp := 0
		var n := 40
		for sd in n:
			var r: Dictionary = CB.run(bi, deck, sd + 1, "smart")
			if not r["over"]:
				e.append("battle %d seed %d did not finish" % [bi + 1, sd + 1])
			if r["won"]:
				wins += 1
				turns += int(r["turns"])
				hp += int(r["hp"])
				if int(r["turns"]) > int(CB.battles()[bi]["limit"]):
					e.append("won after the limit")
		if wins * 100 < n * 75:
			e.append("battle %d: scripted bot wins only %d/%d" % [bi + 1, wins, n])
		if not CB.run(bi, deck, 1, "smart")["won"]:
			e.append("battle %d: scripted bot loses with seed 1" % (bi + 1))
		lines.append("AUTOPLAY B%d smart %d/%d  avg turns %.1f  avg base hp left %.1f" % [bi + 1, wins, n, float(turns) / maxf(wins, 1), float(hp) / maxf(wins, 1)])
	for l in lines:
		print(l)
	return e


func test_idle_loses() -> Array:
	var e: Array = []
	for bi in CB.battle_count():
		var deck: Array = CB.battles()[bi]["plan_deck"]
		for sd in 5:
			var r: Dictionary = CB.run(bi, deck, sd + 1, "idle")
			if r["won"] or not r["over"]:
				e.append("battle %d: passing every turn must lose" % (bi + 1))
	print("AUTOPLAY idle player loses every battle (checked 5 seeds each)")
	return e


func test_random_games() -> Array:
	var e: Array = []
	var total := 0
	var line := "AUTOPLAY random bot win rate per battle:"
	for bi in CB.battle_count():
		var deck: Array = CB.battles()[bi]["plan_deck"]
		var w := 0
		var n := 170 if bi < 4 else 165
		for sd in n:
			var r: Dictionary = CB.run(bi, deck, sd + 1000, "random")
			total += 1
			if not r["over"]:
				e.append("random game hung: battle %d seed %d" % [bi + 1, sd])
			if r["won"]:
				w += 1
		line += "  B%d %.0f%%" % [bi + 1, 100.0 * w / n]
	print(line)
	if total < 1000:
		e.append("need 1000 games, ran %d" % total)
	# also random decks (legal) never crash
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var all: Array = CB.collectible()
	for g in 60:
		var d: Array = []
		while d.size() < 14:
			var id: String = all[rng.randi_range(0, all.size() - 1)]
			if d.count(id) < CB.max_copies(id):
				d.append(id)
		var r2: Dictionary = CB.run(g % 6, d, g, "random")
		if not r2["over"]:
			e.append("random deck game hung")
	return e


func test_assist() -> Array:
	var e: Array = []
	var w0 := 0
	var w1 := 0
	for bi in [3, 4, 5]:
		for sd in 60:
			if CB.run(bi, CB.battles()[bi]["plan_deck"], sd + 1, "random")["won"]:
				w0 += 1
			if CB.run(bi, CB.battles()[bi]["plan_deck"], sd + 1, "random", {"assist": true})["won"]:
				w1 += 1
	print("AUTOPLAY assist (random bot, B4-B6, 180 games): off %d wins, on %d wins" % [w0, w1])
	if w1 < w0:
		e.append("assist mode must not make the game harder")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/card_battle.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screens() -> Array:
	var e: Array = []
	_save.set_v("cbt_seen_help", true)
	var n: Control = await _open({})
	if str(_save.get_v("cbt_deck", []).size()) == "0":
		e.append("deck not initialised")
	if not n.unlocked(0) or n.unlocked(1):
		e.append("only battle 1 is open at the start")
	n.start_battle(0)
	await process_frame
	await process_frame
	if n.s.is_empty() or n._arena == null or n._arena.size.x < 150 or n._arena.size.y < 120:
		e.append("arena has no room: %s" % str(n._arena.size if n._arena else Vector2.ZERO))
	# play with the UI API: hint, then do what the bot does
	var guard := 0
	while not bool(n.s["over"]) and guard < 60:
		guard += 1
		var hint: Dictionary = n.show_hint()
		if hint.is_empty():
			n.end_turn_ui()
			continue
		n.on_hand(int(hint["hi"]))
		var l := int(hint["lane"])
		if l >= 0:
			n.on_lane(l)
		else:
			n.on_hand(int(hint["hi"]))
		await process_frame
	await process_frame
	if not bool(n.s["over"]):
		e.append("UI game did not finish")
	if bool(n.s["won"]):
		var w: Variant = _save.get_v("cbt_wins", {})
		if not (w is Dictionary) or int((w as Dictionary).get("b938", 0)) != 1:
			e.append("win not saved: %s" % str(w))
		if not n.unlocked(1):
			e.append("winning must open battle 2")
		var before := int((_save.get_v("cbt_owned", {}) as Dictionary).size())
		var offers: Array = CB.offers_for(0, 0, n.owned())
		n.pick_reward(str(CB.battles()[0]["pool"][0]))
		if not (_save.get_v("cbt_owned", {}) as Dictionary).has(str(CB.battles()[0]["pool"][0])) or (_save.get_v("cbt_owned", {}) as Dictionary).size() != before + 1:
			e.append("reward not added to the collection")
		if not CB.deck_errors(_save.get_v("cbt_deck", []), n.owned()).is_empty():
			e.append("deck illegal after reward")
	# refused plays
	n.start_battle(1)
	await process_frame
	n.on_hand(-1)
	var hand: Array = n.s["hand"][0]
	if hand.is_empty():
		e.append("empty hand")
	for scr in ["_show_home", "_show_map", "_show_collection", "_show_deck", "_show_result"]:
		if scr == "_show_result":
			n.last_result = {"won": true, "why": "win", "turns": 5, "hp": 10}
			n._show_result(["q_no"])
		elif scr == "_show_deck":
			n._show_deck()
		else:
			n.call(scr)
		await process_frame
	n._show_help(false)
	n._show_brief(2)
	await process_frame
	n.queue_free()
	await process_frame
	return e
