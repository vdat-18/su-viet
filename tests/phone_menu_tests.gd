extends SceneTree
## Phone-size sweep of the menu screens (backlog 8.3).
## Run: bash tools/godot.sh --headless --path . -s res://tests/phone_menu_tests.gd --quit-after 4000
## The canvas is 720 high on every landscape phone (canvas_items + expand): 844x390 is ~1558x720 logical,
## and 1280x720 (16:9) is the narrowest canvas a screen ever gets. Both are walked, with normal and 130% text.
## Every visible button must be on screen or inside a scroll container (and not wider than it), at least
## 56 units in both directions, and must not overlap another button.

const MIN_T := 55.5
const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720)]

var _save: Node
var _fail := 0
var _pass := 0
var _ui: GDScript


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_ui = load("res://src/ui/ui.gd")
	var loc: Node = root.get_node("Loc")
	var data: Node = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_phone_menu_tests_save.json"
	var eps: Array = data.episodes
	var ep1 := str(eps[0]["id"])
	var screens := [["menu", {}], ["explore", {}], ["explore", {"open": "puzzle"}], ["explore", {"open": "hub_learn"}],
		["journey", {"back": "menu"}], ["timeline", {"back": "menu"}], ["mastery", {}], ["mastery", {"tab": "weapons"}],
		["vo_duong", {}], ["vo_duong", {"weapon": "cheo", "topic": "stake"}], ["settings", {"back": "menu"}],
		["settings", {"tab": "text"}], ["settings", {"tab": "sound"}], ["settings", {"tab": "play"}],
		["settings", {"tab": "see"}], ["settings", {"tab": "save"}], ["settings", {"tab": "adult"}],
		["codex", {"back": "menu"}], ["codex", {"back": "menu", "episode": ep1}], ["first_run", {}], ["first_run", {"step": 2}], ["first_run", {"step": 3}]]
	# fresh save, then everything unlocked: the lists and cards differ
	for full: bool in [false, true]:
		for cfg in [["vi", 100, false], ["en", 130, false], ["vi", 130, true]]:
			_save.d = _save._defaults()
			_save.set_v("text_scale", cfg[1])
			_save.set_v("lang", cfg[0])
			_save.set_v("bilingual", cfg[2])
			loc.lang = cfg[0]
			loc.bilingual = cfg[2]
			_save.set_v("voice", false)
			if full:
				for ep in eps:
					_save.d["done"][str(ep["id"])] = true
					_save.d["stars"][str(ep["id"])] = 3
				_save.d["codex"] = (data.codex as Dictionary).keys() if data.codex is Dictionary else (data.codex as Array).map(func(c): return c["id"])
				_save.set_v("runs", 9)
			for size: Vector2i in SIZES:
				for s in screens:
					await _walk(s[0], s[1], size, "%s %s%s %d%% %s%s" % [s[0], str(s[1]), " full" if full else "", cfg[1], cfg[0], " %d" % size.x])
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _walk(route: String, args: Dictionary, size: Vector2i, tag: String) -> void:
	var sv := SubViewport.new()
	sv.size = size
	root.add_child(sv)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(size)
	sv.add_child(holder)
	var scr: GDScript = load("res://src/ui/%s.gd" % route)
	if route == "explore":
		for k: String in ["_group", "_tone", "_fresh"]:  # nothing left over from the case before
			scr.set(k, "")
		scr.set("_open", false)
		_save.set_v("hub_open", "")
	var n: Control = scr.new()
	if "args" in n:
		n.set("args", args.duplicate())
	holder.add_child(n)
	_ui.full(n)
	for i in 8:
		await process_frame
	var errs := _audit(n, Rect2(Vector2.ZERO, Vector2(size)))
	if args.has("open") and not (n.get("_bodies") as Dictionary).values().any(func(c): return c.get_child_count() > 0) \
			and not (n.get("_xbodies") as Dictionary).values().any(func(c): return c.get_child_count() > 0):
		errs.append("no shelf is open")
	if errs.is_empty():
		_pass += 1
	else:
		_fail += 1
		print("FAIL  %s" % tag)
		for e in errs.slice(0, 6):
			print("        " + e)
		if errs.size() > 6:
			print("        (+%d more)" % (errs.size() - 6))
	sv.queue_free()
	await process_frame


func _rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


func _in_scroll(c: Node, stop: Node) -> bool:
	var p := c.get_parent()
	while p != null and p != stop:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _audit(screen: Control, view: Rect2) -> Array:
	var errs: Array = []
	var seen: Array = []  # [button, clipped rect]
	var buttons := screen.find_children("*", "BaseButton", true, false)
	if buttons.is_empty():
		return ["no buttons at all"]
	for b: BaseButton in buttons:
		if not b.is_visible_in_tree():
			continue
		var r := _rect(b)
		var name := "'%s' %s" % [(b as Button).text.replace("\n", " / ").substr(0, 30) if b is Button else b.name, str(Rect2i(r))]
		var clip := r
		var scrolled := false
		var sideways := false  # an inner list already scrolls left-right
		var p: Node = b.get_parent()
		while p != null and p != screen:
			if p is ScrollContainer:
				var sc := p as ScrollContainer
				var sr := _rect(sc)
				scrolled = true
				clip = clip.intersection(sr)
				if not sideways and sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and (r.position.x < sr.position.x - 1.0 or r.end.x > sr.end.x + 1.0):
					errs.append("cut off sideways in a scroll list: " + name)
				sideways = sideways or sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
				if not view.grow(1.0).encloses(sr) and not _in_scroll(sc, screen):
					errs.append("scroll list off screen: %s holding %s" % [str(Rect2i(sr)), name])
			p = p.get_parent()
		if not scrolled and not view.grow(1.0).encloses(r):
			errs.append("off screen: " + name)
		if r.size.x < MIN_T or r.size.y < MIN_T:
			errs.append("target under 56: " + name)
		if clip.has_area():
			for o in seen:
				var ix: Rect2 = clip.intersection(o[1])
				if ix.size.x > 4.0 and ix.size.y > 4.0 and not (o[0] as Node).is_ancestor_of(b):
					errs.append("overlap: %s with '%s'" % [name, (o[0] as Button).text.substr(0, 30) if o[0] is Button else ""])
			seen.append([b, clip])
	for sl: Control in screen.find_children("*", "Slider", true, false):
		if sl.is_visible_in_tree() and _rect(sl).size.y < MIN_T:
			errs.append("slider under 56: %s %s" % [sl.name, str(Rect2i(_rect(sl)))])
	return errs
