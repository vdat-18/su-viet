extends SceneTree
## Headless tests for the Explore hub: folding Play groups, quick find, recent bar (src/core/explore_logic.gd + src/ui/explore.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/explore_tests.gd --quit-after 3000

var EL: GDScript
var SearchIndex: GDScript

var _pass := 0
var _fail := 0
var Loc: Node
var Save: Node


func _initialize() -> void:
	await process_frame
	EL = load("res://src/core/explore_logic.gd")
	SearchIndex = load("res://src/core/search_index.gd")
	Loc = root.get_node("Loc")
	Save = root.get_node("Save")
	var tests: Array[Callable] = [t_each_route_once, t_coverage, t_strings, t_filter, t_recent, t_screens, t_hub_v2, t_tried, t_one_red, t_just_play]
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


func _scenes() -> Dictionary:
	return load("res://src/main.gd").SCENES


func _explore_consts() -> Dictionary:
	return (load("res://src/ui/explore.gd") as GDScript).get_script_constant_map()


func t_each_route_once() -> Array:
	var e: Array = []
	var seen := {}
	for g in EL.get("GROUPS"):
		if g[2].is_empty():
			e.append("empty group " + g[0])
		for it in g[2]:
			if seen.has(it[1]):
				e.append("route in two groups: %s (%s, %s)" % [it[1], seen[it[1]], g[0]])
			seen[it[1]] = g[0]
			if not _scenes().has(it[1]):
				e.append("group route not in SCENES: " + it[1])
	if EL.get("GROUPS").size() != 7:
		e.append("expected 7 groups")
	return e


## Every scene route is either a hub button (main / learn / adults / one group) or listed in EXCLUDED; every catalog route too.
func t_coverage() -> Array:
	var e: Array = []
	var known := {}
	var c := _explore_consts()
	for it in c["MAIN"]:
		known[it[1]] = true
	for sec in c["MORE"]:
		for it in sec[1]:
			known[it[1]] = true
	for g in EL.get("GROUPS"):
		for it in g[2]:
			known[it[1]] = true
	for r in _scenes():
		if not known.has(r) and not EL.get("EXCLUDED").has(r):
			e.append("scene route has no hub button and is not excluded: " + r)
	for r in EL.get("EXCLUDED"):
		if not _scenes().has(r):
			e.append("excluded route not a scene: " + r)
		if known.has(r):
			e.append("excluded but has a button: " + r)
	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/game_catalog.json"))
	for it in cat["items"]:
		if not known.has(it["route"]) and not EL.get("EXCLUDED").has(it["route"]):
			e.append("catalog route unreachable from hub: " + it["route"])
	return e


func t_strings() -> Array:
	var e: Array = []
	var keys: Array = []
	var c := _explore_consts()
	for it in c["MAIN"]:
		keys.append(it[0])
		keys.append(it[2])
	for sec in c["MORE"]:
		keys.append(sec[0])
		for it in sec[1]:
			keys.append(it[0])
	for g in EL.get("GROUPS"):
		keys.append(g[1])
		for it in g[2]:
			keys.append(it[0])
	keys.append_array(["hub_recent", "hub_search_ph", "hub_no_result", "gp_btn", "hub_play"])
	for k in keys:
		var d: Variant = Loc.get("_ui").get(k)
		if not (d is Dictionary) or str(d.get("vi", "")) == "" or str(d.get("en", "")) == "":
			e.append("missing vi/en string: " + str(k))
	return e


func t_filter() -> Array:
	var e: Array = []
	Loc.set("lang", "vi")
	var all: Array = []
	for g in EL.get("GROUPS"):
		all.append_array(g[2])
	if not EL.filter(all, "").is_empty():
		e.append("empty query must return nothing")
	var vi_label: String = Loc.t("jg_title")
	var q: String = vi_label.substr(0, 3).to_upper()
	var r: Array = EL.filter(all, q)
	var ok := false
	for it in r:
		if it[1] == "jigsaw":
			ok = true
	if not ok:
		e.append("search '%s' did not find jigsaw" % q)
	if not EL.filter(all, "zzzqqq").is_empty():
		e.append("nonsense query found something")
	# accent insensitive: strip accents from a Vietnamese label and search for it
	var plain: String = SearchIndex.normalize(Loc.t("cw_title"))
	var found := false
	for it in EL.filter(all, plain):
		if it[1] == "crossword":
			found = true
	if not found:
		e.append("accent-free label '%s' did not find crossword" % plain)
	return e


func t_recent() -> Array:
	var e: Array = []
	var all: Array = []
	for g in EL.get("GROUPS"):
		all.append_array(g[2])
	var list: Array = []
	for r in ["jigsaw", "drum", "memory", "blitz", "duel", "party", "order", "nope", "jigsaw"]:
		list = EL.push_recent(list, r)
	if list.size() > EL.get("RECENT_N"):
		e.append("recent list too long")
	var rec: Array = EL.recent_entries(list, all)
	if rec.is_empty() or rec[0][1] != "jigsaw":
		e.append("newest must come first: " + str(rec))
	if rec.size() > EL.get("RECENT_N"):
		e.append("too many recent")
	if not EL.recent_entries("junk", all).is_empty():
		e.append("junk save must give none")
	return e


func _buttons(n: Node, out: Array) -> void:
	if n is Button:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)


func t_screens() -> Array:
	var e: Array = []
	var scr: GDScript = load("res://src/ui/explore.gd")
	if scr == null or not scr.can_instantiate():
		return ["explore.gd does not compile"]
	for lang in ["vi", "en"]:
		Loc.set("lang", lang)
		for sz in [Vector2i(844, 390), Vector2i(1280, 720)]:
			root.size = sz
			Save.set_v(EL.get("OPEN_KEY"), "")
			Save.set_v(EL.get("RECENT_KEY"), ["drum", "jigsaw"])
			var node: Control = scr.new()
			node.set("args", {"back": "menu", "more": true})
			root.add_child(node)
			node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			for i in 3:
				await process_frame
			var tag: String = "%s %s" % [lang, str(sz)]
			var bodies: Dictionary = node.get("_bodies")
			var heads: Dictionary = node.get("_heads")
			if bodies.size() != 7:
				e.append("%s: %d group bodies" % [tag, bodies.size()])
			for id in bodies:
				if bodies[id].get_child_count() != 0:
					e.append("%s: folded group %s has nodes" % [tag, id])
			# open a group
			heads["puzzle"].pressed.emit()
			await process_frame
			if bodies["puzzle"].get_child_count() == 0:
				e.append(tag + ": open did not build")
			heads["quiz"].pressed.emit()
			await process_frame
			if bodies["puzzle"].get_child_count() != 0 or bodies["quiz"].get_child_count() == 0:
				e.append(tag + ": opening a group must fold the other")
			if Save.get_v(EL.get("OPEN_KEY"), "") != "quiz":
				e.append(tag + ": hub_open not saved")
			heads["quiz"].pressed.emit()
			await process_frame
			if bodies["quiz"].get_child_count() != 0 or Save.get_v(EL.get("OPEN_KEY"), "x") != "":
				e.append(tag + ": closing failed")
			heads["folk"].pressed.emit()
			await process_frame
			var btns: Array = []
			_buttons(node, btns)
			for b: Button in btns:
				if b.custom_minimum_size.y < 56.0:
					e.append("%s: small button '%s'" % [tag, b.text])
					break
			# search
			var line: LineEdit = null
			for c in node.find_children("*", "LineEdit", true, false):
				line = c
			if line == null:
				e.append(tag + ": no search box")
			else:
				line.text = "tr"
				line.text_changed.emit("tr")
				await process_frame
				await process_frame
				var res: VBoxContainer = node.get("_res_box")
				if not res.visible or node.get("_browse").visible or res.get_child_count() == 0:
					e.append(tag + ": search results not shown")
				line.text = ""
				line.text_changed.emit("")
				await process_frame
				if res.visible or not node.get("_browse").visible:
					e.append(tag + ": clearing search did not restore")
			node.queue_free()
			await process_frame
	Save.set_v(EL.get("OPEN_KEY"), "")
	Loc.set("lang", "vi")
	return e


# ---- the print stall (docs/ui/04-hub-kham-pha.md) ----

func _open_hub(args: Dictionary, size := Vector2i(1280, 720)) -> Control:
	root.size = size
	var node: Control = load("res://src/ui/explore.gd").new()
	node.set("args", args)
	root.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 4:
		await process_frame
	return node


func _blocks(node: Control, kind: String) -> Array:
	return node.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.is_visible_in_tree() and b.has_meta("hub") and str(b.get_meta("hub").kind).begins_with(kind))


func _tones_of(list: Array) -> Array:
	var out: Array = []
	for b: Button in list:
		if not out.has(b.get_meta("hub").tone):
			out.append(b.get_meta("hub").tone)
	return out


func _reset_hub() -> void:
	var scr: GDScript = load("res://src/ui/explore.gd")
	scr.set("_tone", "")
	scr.set("_fresh", "")
	scr.set("_open", false)
	for k: String in ["OPEN_KEY", "RECENT_KEY", "TRIED_KEY"]:
		Save.set_v(EL.get(k), "" if k == "OPEN_KEY" else [])


func t_hub_v2() -> Array:
	var e: Array = []
	_reset_hub()
	var node: Control = await _open_hub({"back": "menu"})
	if _blocks(node, "tile").size() != 12 or _blocks(node, "shelf").size() != 8:
		e.append("expected 12 tiles and 8 shelves, got %d and %d" % [_blocks(node, "tile").size(), _blocks(node, "shelf").size()])
	var cta: Button = node.get("_cta")
	if cta == null or cta.has_meta("hub") or root.gui_get_focus_owner() != cta:
		e.append("the featured button must exist and hold the first focus")
	for i in 14:
		await process_frame
	for f in node.get("_frames"):
		if f.tex == null:
			e.append("no picture in a frame: " + f.art)
	# the Learn shelf folds the other groups and is folded by them
	var learn: Button = node.get("_xheads")["hub_learn"]
	learn.pressed.emit()
	if node.get("_xbodies")["hub_learn"].get_child_count() == 0 or Save.get_v(EL.get("OPEN_KEY"), "") != "hub_learn":
		e.append("the Learn shelf did not open")
	node.get("_heads")["lookup"].pressed.emit()
	await process_frame
	if node.get("_xbodies")["hub_learn"].get_child_count() != 0 or node.get("_bodies")["lookup"].get_child_count() == 0:
		e.append("opening a group must fold the Learn shelf")
	var n := node.find_children("*", "Control", true, false).size()
	if n > 230:
		e.append("%d controls with the largest shelf open" % n)
	# filter
	node.get("_chips")["red"].pressed.emit()
	await process_frame
	var tones := _tones_of(_blocks(node, "tile") + _blocks(node, "shelf"))
	if tones != ["red"]:
		e.append("filter Play shows " + str(tones))
	if _blocks(node, "tile").size() != 4 or _blocks(node, "shelf").size() != 5:
		e.append("filter Play: tiles or shelves missing")
	node.get("_find").text_changed.emit(Loc.t("cw_title"))
	if node.get("_browse").visible or _blocks(node, "entry").is_empty():
		e.append("search under a filter")
	node.get("_find").text_changed.emit("zzzqqq")
	if node.get("_res_box").get_child_count() != 1:
		e.append("no message for an empty search")
	node.get("_find").text_changed.emit("")
	node.get("_chips")[""].pressed.emit()
	await process_frame
	if _tones_of(_blocks(node, "tile")).size() != 3 or node.get("_bodies").size() != 7:
		e.append("chip All did not bring everything back")
	node.free()
	# arguments
	node = await _open_hub({"back": "menu", "open": "puzzle"}, Vector2i(1558, 720))
	for i in 4:
		await process_frame
	var head: Button = node.get("_heads")["puzzle"]
	var view: Rect2 = node.get("_scroll").get_global_rect()
	if node.get("_bodies")["puzzle"].get_child_count() == 0 or not view.intersects(head.get_global_rect()):
		e.append("open: the shelf is not open in view")
	node.free()
	node = await _open_hub({"back": "menu", "find": "tr"})
	if node.get("_browse").visible or _blocks(node, "entry").is_empty():
		e.append("find: no results")
	node.free()
	_reset_hub()
	return e


## Opening an activity marks it tried; the way back shows one seal, once, where the player left.
func t_tried() -> Array:
	var e: Array = []
	var scr: GDScript = load("res://src/ui/explore.gd")
	for from_shelf: bool in [false, true]:
		for calm: bool in [false, true]:
			var tag := "shelf %s calm %s: " % [from_shelf, calm]
			_reset_hub()
			Save.set_v("reduce_motion", calm)
			Save.set_v(EL.get("OPEN_KEY"), "puzzle")
			var node: Control = scr.new()
			node.call("_go", "crossword", from_shelf)
			node.free()
			if Save.get_v(EL.get("TRIED_KEY"), []) != ["crossword"] or scr.get("_fresh") != "crossword":
				e.append(tag + "not marked as tried")
			node = await _open_hub({})
			var seals := node.find_children("tried_seal", "", true, false)
			if seals.size() != 1:
				e.append(tag + "%d seals" % seals.size())
			elif node.get("_bodies")["puzzle"].is_ancestor_of(seals[0]) != from_shelf:
				e.append(tag + "the seal is in the wrong place")
			await create_timer(0.8).timeout
			var bar: ProgressBar = node.get("_heads")["puzzle"].get_meta("bar")
			if not is_equal_approx(bar.value, 1.0) or not is_equal_approx(node.get("_total_bar").value, 1.0):
				e.append(tag + "bars stand at %s and %s" % [bar.value, node.get("_total_bar").value])
			if seals.size() == 1 and seals[0].modulate.a < 1.0:
				e.append(tag + "the seal is not shown")
			node.free()
			node = await _open_hub({})
			if not node.find_children("tried_seal", "", true, false).is_empty():
				e.append(tag + "the seal came twice")
			node.free()
	Save.set_v("reduce_motion", false)
	_reset_hub()
	return e


## One red button and at most two seals, also right after a first try and with a shelf open; "Play" hides the other tones.
func t_one_red() -> Array:
	var e: Array = []
	var kit: GDScript = load("res://src/ui/ui.gd")
	var red: StyleBox = kit._button_boxes("primary")["normal"]
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1558, 720)]:
		for args: Dictionary in [{}, {"open": "puzzle"}, {"open": "hub_learn"}]:
			_reset_hub()
			var scr: GDScript = load("res://src/ui/explore.gd")
			scr.set("_fresh", "crossword")
			Save.set_v(EL.get("RECENT_KEY"), ["crossword"])
			Save.set_v(EL.get("TRIED_KEY"), ["crossword"])
			var node: Control = await _open_hub(args, size)
			var tag := "%s %s: " % [size, args]
			var n := node.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
				return b.is_visible_in_tree() and b.get_theme_stylebox("normal") == red).size()
			if n != 1:
				e.append(tag + "%d red buttons" % n)
			var words: Array = [Loc.t("hub_seal_new"), Loc.t("hub_seal_tried").replace(" ", "\n")]
			var seals := node.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
				return l.is_visible_in_tree() and words.has(l.text)).size()
			if seals < 1 or seals > 2:
				e.append(tag + "%d seals" % seals)
			node.free()
	_reset_hub()
	return e


## "Chơi thôi": the same places in another order, battles and games first, nothing lost.
func t_just_play() -> Array:
	var e: Array = []
	var a: Array = EL.shelf_ids(true)
	var b: Array = EL.shelf_ids(false)
	if b[0] != "action" or b[-1] != "hub_learn" or b.size() != a.size() or not a.all(func(id: String) -> bool: return b.has(id)):
		e.append("shelves %s" % [b])
	for it in EL.play_pool(EL.all_group_entries()):
		if EL.TONES[EL.group_of(it[1])] != "red":
			e.append("not a game: " + it[1])
		if it[1] == "era_runner":
			e.append("a game with question gates")
	_reset_hub()
	Save.set_v("learn", false)
	var node: Control = await _open_hub({"back": "menu"})
	if _tones_of(_blocks(node, "tile")) != ["red", "indigo", "jade"]:
		e.append("columns %s" % [_tones_of(_blocks(node, "tile"))])
	if _blocks(node, "tile").size() != 12 or _blocks(node, "shelf").size() != 8 or node.get("_chips").keys() != ["", "red", "indigo", "jade"]:
		e.append("something is missing from the hub")
	node.get("_chips")["jade"].pressed.emit()
	await process_frame
	if node.get("_cta") == null or _tones_of(_blocks(node, "tile")) != ["jade"]:
		e.append("the Learn filter is empty")
	node.free()
	Save.set_v("learn", true)
	_reset_hub()
	return e
