extends SceneTree
## Layout of the battle HUD: one top row of plates, bars, wave coins, goals, orders: pictures and numbers, few words.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hud_layout_tests.gd --quit-after 6000
## The real save is never touched (a scratch save path is used).

const TIDE := "ep11_bachdang938"
const LAND := "ep25_dienbienphu1954"

var _fail := 0
var _save: Node
var _kit: GDScript   # ui.gd, loaded late: it needs the autoloads
var _done := 0       # sections that ran to their end


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_kit = load("res://src/ui/ui.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hud_layout_tests_save.json"
	root.size = Vector2i(1280, 720)
	for t in [test_row, test_big_text, test_side_goal, test_orders, test_motion, test_reduced, test_tide, test_two_players]:
		var before := _fail
		_save.d = _save._defaults()
		root.get_node("Loc").lang = "vi"
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	root.get_node("Loc").lang = "vi"
	_save.d = saved
	_save.path = saved_path
	_check(_done == 8, "only %d of 8 sections finished" % _done)
	print("---- hud layout: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _make(episode: String, more := {}) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	var args := {"episode": episode, "no_brief": true, "helper_asked": true, "difficulty": "normal"}
	args.merge(more)
	r.set("args", args)
	root.add_child(r)
	for i in 3:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await process_frame
	await process_frame


func _refresh(r: Node, n := 3) -> void:
	for i in n:
		r._hud_text_ms = -1000
		r._update_hud()
		await process_frame


func _rect(c: Control) -> Rect2:
	return Rect2(c.position, c.size)


## Everything that must hold whatever the level, the language and the input.
func _common(r: Node, tag: String) -> void:
	for c: Control in [r.hud_top, r.hud_tb, r.hud_info, r.hud_pause]:
		_check(is_equal_approx(c.position.y, 8.0), "%s: %s starts at y %.0f" % [tag, c, c.position.y])
	_check(absf(_rect(r.hud_tb).get_center().x - 640.0) < 0.6, "%s: phase plate centre %s" % [tag, _rect(r.hud_tb)])
	_check(r.hud_pause.size.x >= 56.0 and r.hud_pause.size.y >= 56.0, tag + ": pause is a full target")
	var boxes: Array = [r.hud_top, r.hud_tb, r.hud_info, r.hud_pause]
	if not r.hud_cmd.is_empty():
		boxes.append(r.hud_cmd[0].get_parent())
	if r.hud_map != null:
		boxes.append(r.hud_map)
	if r.ready_btn != null:
		boxes.append(r.ready_btn)
	boxes = boxes.filter(func(c): return c.visible)
	for i in boxes.size():
		var a := _rect(boxes[i])
		_check(Rect2(0, 0, 1280, 720).encloses(a), "%s: off screen %s %s" % [tag, boxes[i], a])
		for j in range(i + 1, boxes.size()):
			_check(not a.intersects(_rect(boxes[j])), "%s: %s %s over %s %s" % [tag, boxes[i], a, boxes[j], _rect(boxes[j])])
	for l: Label in r.ui.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text != "":
			var least := 16 if l == r.hud_ready else 18
			_check(l.get_theme_font_size("font_size") >= least, "%s: '%s' at %d" % [tag, l.text, l.get_theme_font_size("font_size")])
	r._title_at -= r.TITLE_TIME + 0.1
	r._hud_text_ms = -1000
	r._update_hud()
	_check(_words(r) <= 12, "%s: %d words on the HUD" % [tag, _words(r)])
	var phase: Label = r.hud_phase
	_check(phase.get_line_count() == 1 and phase.get_combined_minimum_size().x <= 440.0, "%s: phase title '%s' fits" % [tag, phase.text])


## Words a player can see on the plates of a fight that goes on (the wave title has gone back to its coins).
func _words(r: Node) -> int:
	var n := 0
	for l: Label in r.ui.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and not l.has_meta("test_long") and l != r.banner and l != r.hudfx.sub_lbl:
			n += load("res://src/game/battle_say.gd").words(l.text)
	return n


func test_row() -> void:
	for ep in [TIDE, LAND]:
		for touch in [false, true]:
			for lang in ["vi", "en"]:
				_save.d["touch"] = touch
				root.get_node("Loc").lang = lang
				var r: Node = await _make(ep)
				r.meter = 100.0
				await _refresh(r)
				var tag := "%s touch=%s %s" % [ep, touch, lang]
				_common(r, tag)
				_check(_rect(r.hud_top).end.y <= 108.0, "%s: hero plate ends at %.0f" % [tag, _rect(r.hud_top).end.y])
				_check(r.hud_pips.total == r.cycles and r.hud_pips.visible == (r.cycles > 1 and r.cycles <= 6), tag + ": one coin per wave")
				await _free(r)
	_done += 1


func test_big_text() -> void:
	for scale in [115, 130]:
		_save.d["text_scale"] = scale
		for ep in [TIDE, LAND]:
			for touch in [false, true]:
				_save.d["touch"] = touch
				for lang in ["vi", "en"]:
					root.get_node("Loc").lang = lang
					var r: Node = await _make(ep)
					r.meter = 100.0
					var phases: Array = ["prep", "rise", "high", "ebb"] if ep == TIDE else ["rise"]
					for p: String in phases:
						r.phase = p
						await _refresh(r)
						_common(r, "%d%% %s touch=%s %s %s" % [scale, ep, touch, lang, p])
					if scale == 115:
						_check(_rect(r.hud_top).end.y <= 108.0, "115%%: hero plate ends at %.0f" % _rect(r.hud_top).end.y)
					await _free(r)
	_done += 1


class Goal extends Node:
	var ok := false
	var line := "Phụ: đội trưởng 0/3"
	var pic := ""

	func hud_icon() -> String:
		return pic

	func hud_text() -> String:
		return line

	func done() -> bool:
		return ok


func test_side_goal() -> void:
	var r: Node = await _make(LAND)
	var real: Variant = r.side
	var g := Goal.new()
	r.side = g
	await _refresh(r)
	_check(r.hud_side.is_visible_in_tree() and r.hud_side.text == g.line, "a goal without a picture keeps its words")
	_check(not r.hud_rule.text.contains(g.line), "and is not glued to the rule")
	_check(r.hud_side.get_theme_color("font_color") == _kit.PAPER, "open goal in paper")
	var right: float = _rect(r.hud_info).end.x
	_check(is_equal_approx(right, 1204.0), "goal plate ends at %.0f" % right)
	g.ok = true
	g.line = "Phụ: đội trưởng 3/3 - xong! " + "Một dòng thật dài để xuống hàng. ".repeat(3)
	await _refresh(r)
	_check(r.hud_side.get_theme_color("font_color") == _kit.JADE_LIGHT and r.hud_side_pip.is_visible_in_tree(), "done goal in jade, with its tick")
	_check(r.hud_side.get_line_count() > 1, "long goal wraps")
	r.hud_side.set_meta("test_long", true)
	_common(r, "long goal")
	_check(r.hud_info.size.x <= 304.5, "goal plate is %.0f wide" % r.hud_info.size.x)
	r._side_at -= r.DONE_TIME + 0.1
	await _refresh(r)
	_check(not r.hud_side.is_visible_in_tree(), "a goal that was reached leaves after its tick")
	g.ok = false
	g.pic = "person"
	g.line = "Phụ: cứu dân 1/3"
	await _refresh(r)
	_check(r.hud_side.is_visible_in_tree() and r.hud_side_pic.visible, "the picture stands before the goal")
	g.line = "Cứu dân: 1/3"
	await _refresh(r)
	_check(r.hud_side.text == "1/3" and r.hud_info.tooltip_text.contains(g.line), "with a picture only the count; the words are in the tooltip")
	g.line = "Giữ đền: 40%"
	await _refresh(r)
	_check(not r.hud_side.visible and r._goal_bars[r.hud_side].is_visible_in_tree(), "a share is a bar")
	var run: GDScript = r.get_script()
	for c in [["Lúa: 100% · 40% · 0%", "", 3], ["Nỏ: 12/16", "12/16", 0], ["Khí thế: 40/100", "", 1], ["Nơi giữ: 80% (cần 50%)", "", 1],
			["Voi (truyền thuyết): bấm lướt!", "", -1], ["Hết tên! Tới kho!", "", -1], ["Nước rút sau 12s", "", -1], ["Súng: 3/4 · Lòng dân: 60%", "", -1]]:
		var part: Dictionary = run.goal_part(c[0], true)
		_check(part["say"] == (c[0] if c[2] < 0 else c[1]) and part["bars"].size() == maxi(c[2], 0), "%s is shown as %s" % [c[0], part])
		_check(run.goal_part(c[0], false)["say"] == c[0], "%s: no picture, all its words" % c[0])
	g.line = ""
	await _refresh(r)
	_check(not r.hud_side.is_visible_in_tree() and not r.hud_side_pip.is_visible_in_tree(), "no goal, no pip")
	r.side = real
	g.free()
	await _free(r)
	_done += 1


func test_orders() -> void:
	for touch in [false, true]:
		_save.d["touch"] = touch
		var r: Node = await _make(LAND)
		await _refresh(r)
		_check(r.hud_cmd.size() == 3, "three orders")
		for cmd in ["hold", "charge", "charge", "follow"]:
			for b: Button in r.hud_cmd:
				if b.get_meta("cmd") == cmd:
					b.button_pressed = not b.button_pressed  # what a click does to a toggle
					b.pressed.emit()
			_one_order(r, cmd)
		r.army.mode = "hold"  # the army changes it by itself
		await _refresh(r)
		_one_order(r, "hold")
		await _free(r)
	_done += 1


func _one_order(r: Node, cmd: String) -> void:
	var on: Array = r.hud_cmd.filter(func(b): return b.button_pressed)
	_check(on.size() == 1 and on[0].get_meta("cmd") == cmd, "%s is the one pressed order: %s" % [cmd, on.map(func(b): return b.tooltip_text)])
	for b: Button in r.hud_cmd:
		_check(not b.disabled and b.modulate == Color.WHITE and b.size.y >= 56.0 and b.size.x == b.size.y, "order %s: a full square target" % b.tooltip_text)
		_check(b.text == "" and b.tooltip_text != "" and b.accessibility_name != "", "order %s: a picture, its name on hover and for screen readers" % b.get_meta("cmd"))


func test_motion() -> void:
	var r: Node = await _make(LAND)
	await create_timer(0.5).timeout
	for c: Control in [r.hud_top, r.hud_tb, r.hud_info, r.hud_pause]:
		_check(is_equal_approx(c.modulate.a, 1.0) and c.offset_transform_position == Vector2.ZERO, "%s has arrived" % c)
	await _refresh(r)
	_check(is_equal_approx(r.hud_ghost.value, r.player.hp), "ghost level with the health")
	var full: float = r.player.hp
	r.player.hp = full * 0.5
	r._update_hud()
	_check(is_equal_approx(r.hud_ghost.value, full), "ghost keeps the lost part")
	await create_timer(0.8).timeout
	_check(absf(r.hud_ghost.value - r.player.hp) < 0.1, "ghost ran out: %.1f" % r.hud_ghost.value)
	r.player.hp = full
	r._update_hud()
	_check(is_equal_approx(r.hud_ghost.value, full), "a heal snaps the ghost")
	r.meter = 100.0
	r._update_hud()
	_check(r.hud_star.offset_transform_scale.x > 1.2, "star stamps when the special is ready")
	r.cycle += 1
	r._update_hud()
	_check(r.hud_pips.now == r.cycle and r.hud_pips.pop > 1.2, "won wave stamps its coin")
	await create_timer(0.4).timeout
	_check(is_equal_approx(r.hud_star.offset_transform_scale.x, 1.0) and is_equal_approx(r.hud_pips.pop, 1.0), "stamps settle")
	await _free(r)
	_done += 1


func test_reduced() -> void:
	for k in ["reduce_motion", "low_fx"]:
		_save.d["reduce_motion"] = k == "reduce_motion"
		_save.d["low_fx"] = k == "low_fx"
		var r: Node = await _make(LAND)
		_check(r.hud_top.offset_transform_position == Vector2.ZERO, k + ": plates do not move")
		await _refresh(r)
		r.player.hp *= 0.5
		r.meter = 100.0
		r.cycle += 1
		r._update_hud()
		_check(is_equal_approx(r.hud_ghost.value, r.player.hp), k + ": no ghost")
		_check(r.hud_star.offset_transform_scale == Vector2.ONE and r.hud_phase.offset_transform_scale == Vector2.ONE and is_equal_approx(r.hud_pips.pop, 1.0), k + ": no stamps")
		_check(r.banner.has_theme_color_override("font_shadow_color") != (k == "low_fx"), k + ": banner misprint")
		await _free(r)
	_done += 1


func test_tide() -> void:
	var r: Node = await _make(TIDE)
	_check(r.hud_pips.boss == (r.mode as Dictionary).has("boss"), "lozenge for the commander")
	for p in [["prep", 0.1, false], ["rise", 0.3, true], ["high", 0.95, false], ["ebb", 0.6, true]]:
		r.phase = p[0]
		r.tide = p[1]
		await _refresh(r)
		_check(r.hud_crest.visible == p[2], "crest in " + p[0])
		if p[2]:
			_check(absf(r.hud_crest.position.x + 7.0 - r.hud_tide.size.x * p[1]) < 4.0, "crest rides the edge in %s: %.0f of %.0f" % [p[0], r.hud_crest.position.x, r.hud_tide.size.x])
	await _free(r)
	r = await _make(LAND, {"short": true})
	await _refresh(r)
	_check(not r.hud_pips.visible, "one wave: no coins")
	await _free(r)
	r = await _make(LAND, {"endless": true})
	await _refresh(r)
	_check(not r.hud_pips.visible, "endless: no coins")
	await _free(r)
	_done += 1


func test_two_players() -> void:
	var r: Node = await _make(LAND, {"coop": true})
	if r.coop == null:
		_check(false, "no second player")
	else:
		r.coop.hp_label.text = "Người chơi 2: 100/100"
		await _refresh(r)
		_check(r.hud_top.is_ancestor_of(r.coop.hp_label), "player 2 sits in the health plate")
		r.coop.hp_label.set_meta("test_long", true)   # its own words are not counted
		_common(r, "two players")
	await _free(r)
	_done += 1
