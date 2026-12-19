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
	var tests: Array[Callable] = [t_each_route_once, t_coverage, t_strings, t_filter, t_recent, t_screens]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d fail" % [_pass, _fail])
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
