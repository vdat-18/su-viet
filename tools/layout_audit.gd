extends SceneTree
## Layout audit of every route in src/main.gd SCENES, inside a SubViewport of an exact size
## (a headless root window cannot be resized, a SubViewport can).
## Run: bash tools/godot.sh --headless --path . -s res://tools/layout_audit.gd -- --size=844x390 --cfg=vi [--mode=raw|keep|expand] [--routes=a,b]
##   mode=raw  (default): the UI is laid out at exactly --size (what you get with no stretch).
##   mode=keep: the project's real setting (canvas_items + keep, 1280x720 design): the logical canvas stays 1280x720,
##              it is scaled by min(w/1280, h/720); SMALLTARGET then uses the physical (scaled) button height.
##   mode=expand: what menus and stories really get on a wide phone (UI.fit_canvas): 720 high, as wide as the screen's shape.
## Story cases also check that recap, handscroll and portrait keep apart (TOUCHING).
## Lines: LA|<KIND>|<route>|<detail>   kinds: OFFSCREEN CLIPPED COLLAPSED SMALLTARGET BUTTON_OVERLAP TOUCHING OPENED SUMMARY
const MIN_TARGET := 44.0
const DESIGN := Vector2(1280, 720)

var size := Vector2i(844, 390)
var cfg := "vi"
var mode := "raw"
var only: PackedStringArray = []
var main: Node
var _save: Node
var _loc: Node
var _data: Node
var counts := {}
var logical := Vector2.ZERO
var scale_f := 1.0


func _initialize() -> void:
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--cfg="): cfg = a.substr(6)
		elif a.begins_with("--mode="): mode = a.substr(7)
		elif a.begins_with("--routes="): only = a.substr(9).split(",")
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _apply_cfg() -> void:
	_save.set_v("big_text", cfg == "big")
	_save.set_v("low_fx", cfg == "lowfx")
	_save.set_v("lang", "en" if cfg == "en" else "vi")
	_save.set_v("bilingual", cfg == "bi" or cfg == "big")
	_loc.lang = "en" if cfg == "en" else "vi"
	_loc.bilingual = cfg == "bi" or cfg == "big"
	_save.set_v("music", 0.0)
	_save.set_v("sfx", 0.0)
	_save.set_v("voice", false)


func _cases(scenes: Dictionary) -> Array:
	var eps: Array = _data.episodes
	var ep1: String = str(eps[0]["id"]) if eps.size() > 0 else "ep01_hongbang"
	var b := {"back": "settings"}
	var c: Array = [
		["story", {"episode": ep1, "beats": "intro", "then": "run"}, "intro"],
		["story", {"beats": "prologue", "then": "menu"}, "prologue"],
		["run", {"episode": ep1}, "brief"],
		["results", {"episode": ep1, "win": true, "stars": 2, "kills": 12, "quiz_right": 3, "quiz_total": 4, "merit": 20, "time": 95}, "win"],
		["results", {"episode": ep1, "win": false}, "lose"],
		["teacher", {"ok": true}, "ok"],
		["parent", {"ok": true}, "ok"],
		["classroom", {"mode": "join"}, "join"],
	]
	# story: a fourth item is the beat to jump to
	c.append(["story", {"episode": "ep02_aduongvuong", "beats": "intro", "then": "run"}, "ribbon"])
	c.append(["story", {"episode": "ep04_haibatrung", "beats": "outro", "then": "timeline"}, "badge", -1])  # labelled by the beat
	c.append(["story", {"episode": "ep04_haibatrung", "beats": "outro", "then": "timeline"}, "card_badge", 0])  # by its card
	var long := _longest_beat()
	c.append(["story", {"episode": long[0], "beats": long[1], "then": "run"}, "long", long[2]])
	for k in scenes:
		if not ["story", "run", "results"].has(k):
			c.append([k, b.duplicate(), ""])
	return c


## [episode, "intro" or "outro", beat] with the most text in the two languages together.
func _longest_beat() -> Array:
	var best := ["", "", 0]
	var most := 0
	for ep: Dictionary in _data.episodes:
		for part: String in ["intro", "outro"]:
			var beats: Array = ep.get(part, [])
			for i in beats.size():
				var words: Dictionary = beats[i].get("text", {})
				var n := str(words.get("vi", "")).length() + str(words.get("en", "")).length()
				if n > most:
					most = n
					best = [str(ep["id"]), part, i]
	return best


func _run() -> void:
	_apply_cfg()
	var sv := SubViewport.new()
	sv.size = size
	if mode == "keep":
		sv.size_2d_override = Vector2i(DESIGN)
		sv.size_2d_override_stretch = true
		logical = DESIGN
		scale_f = minf(size.x / DESIGN.x, size.y / DESIGN.y)
	elif mode == "expand":
		var shape := clampf(float(size.x) / size.y, DESIGN.x / DESIGN.y, 2.4)  # 2.4 = UI.MAX_ASPECT
		logical = Vector2(roundf(DESIGN.y * shape), DESIGN.y)
		sv.size_2d_override = Vector2i(logical)
		sv.size_2d_override_stretch = true
		scale_f = size.y / DESIGN.y
	else:
		logical = Vector2(size)
		scale_f = 1.0
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	main = load("res://src/main.tscn").instantiate()
	sv.add_child(main)
	await _wait(5)
	print("LA|INFO|-|size=%s mode=%s cfg=%s logical=%s scale=%.3f vp_visible=%s" % [str(size), mode, cfg, str(logical), scale_f, str(sv.get_visible_rect().size)])
	var total := {}
	for cs in _cases(main.SCENES):
		var route: String = cs[0]
		var name: String = route if cs[2] == "" else route + "_" + str(cs[2])
		if not only.is_empty() and not (only.has(route) or only.has(name)):
			continue
		_apply_cfg()
		if name == "story_long":
			_loc.bilingual = true
		main._swap(route, (cs[1] as Dictionary).duplicate(true))
		await _wait(25)
		if not is_instance_valid(main.current):
			print("LA|OPENED|%s|MISSING" % name)
			continue
		if cs.size() > 3:
			main.current._show(posmod(int(cs[3]), main.current._beats.size()))
			await _wait(10)
		counts = {}
		_audit(name, main.current)
		if route == "story":
			_audit_story(name, main.current)
		var parts := []
		for k in counts:
			parts.append("%s=%d" % [k, counts[k]])
			total[k] = int(total.get(k, 0)) + int(counts[k])
		print("LA|SUMMARY|%s|%s" % [name, " ".join(parts) if parts.size() > 0 else "ok"])
	print("LA|TOTAL|-|%s" % str(total))
	quit(0)


func _all(n: Node, acc: Array) -> void:
	for c in n.get_children():
		acc.append(c)
		_all(c, acc)


func _text_of(c: Control) -> String:
	if c is Label: return (c as Label).text
	if c is Button: return (c as Button).text
	if c is RichTextLabel: return (c as RichTextLabel).get_parsed_text()
	return ""


func _bump(k: String) -> int:
	counts[k] = int(counts.get(k, 0)) + 1
	return int(counts[k])


func _in_scroll(c: Control, stop: Node) -> bool:
	var p := c.get_parent()
	while p and p != stop:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _under_subviewport(c: Node, stop: Node) -> bool:
	var p := c.get_parent()
	while p and p != stop:
		if p is SubViewport:
			return true
		p = p.get_parent()
	return false


## Rect of a control after the nearest ScrollContainer ancestor clips it (empty size = fully scrolled out of view).
func _visible_rect(c: Control, stop: Node) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p and p != stop:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r


func _audit_story(name: String, scr: Node) -> void:
	var sheet: Rect2 = scr._sheet.get_global_rect()
	if absf(sheet.end.y - (logical.y - 26.0)) > 1.0 and _bump("OFFSCREEN") > 0:
		print("LA|OFFSCREEN|%s|handscroll %s" % [name, str(sheet)])
	var ribbon: Control = scr._ribbon
	if ribbon == null or not ribbon.is_visible_in_tree():
		return
	for other: Rect2 in [sheet.grow(14.0), scr._card.get_global_rect()]:  # 14: the rollers stand out this far
		if ribbon.get_global_rect().intersects(other) and _bump("TOUCHING") > 0:
			print("LA|TOUCHING|%s|recap %s on %s" % [name, str(ribbon.get_global_rect()), str(other)])


func _audit(name: String, scr: Node) -> void:
	var nodes: Array = []
	_all(scr, nodes)
	var buttons: Array = []
	for n in nodes:
		if not (n is Control):
			continue
		var c := n as Control
		if not c.is_visible_in_tree() or _under_subviewport(c, scr.get_parent()):
			continue
		var r := c.get_global_rect()
		var txt := _text_of(c).replace("\n", " / ")
		var interesting := c is Label or c is BaseButton or c is RichTextLabel or c is LineEdit
		if interesting and r.size.x > 0 and not _in_scroll(c, scr.get_parent()):
			if r.position.x < -2 or r.position.y < -2 or r.end.x > logical.x + 2 or r.end.y > logical.y + 2:
				if _bump("OFFSCREEN") <= 5:
					print("LA|OFFSCREEN|%s|%s%s '%s' rect=%s %s" % [name, c.name, "[BTN]" if c is BaseButton else "", txt.substr(0, 32), str(r), "MAIN" if (c is BaseButton and not (c as BaseButton).disabled) else ""])
		if c is Label:
			var lb := c as Label
			if lb.autowrap_mode != TextServer.AUTOWRAP_OFF and r.size.x < 70 and txt.length() > 6 and lb.get_line_count() >= 3:
				if _bump("COLLAPSED") <= 4:
					print("LA|COLLAPSED|%s|label %dpx wide, %d lines: %s" % [name, r.size.x, lb.get_line_count(), txt.substr(0, 30)])
			if lb.autowrap_mode != TextServer.AUTOWRAP_OFF and lb.get_visible_line_count() > 0 and lb.get_line_count() > lb.get_visible_line_count():
				if _bump("CLIPPED") <= 4:
					print("LA|CLIPPED|%s|Label hides lines %d/%d: %s" % [name, lb.get_visible_line_count(), lb.get_line_count(), txt.substr(0, 40)])
		if c is Button and txt != "":
			var bt := c as Button
			var f: Font = bt.get_theme_font("font")
			var fsz := bt.get_theme_font_size("font_size")
			var w := f.get_string_size(_text_of(bt), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var avail := r.size.x - bt.get_theme_stylebox("normal").get_minimum_size().x
			var ellipsis := bt.clip_text and bt.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
			if bt.autowrap_mode == TextServer.AUTOWRAP_OFF and w > avail + 2 and r.size.x > 0 and not ("\n" in bt.text) and not ellipsis:
				if _bump("CLIPPED") <= 6:
					print("LA|CLIPPED|%s|Button text %dpx > %dpx: %s" % [name, w, avail, txt.substr(0, 36)])
		if c is BaseButton and not (c as BaseButton).disabled:
			if r.size.x < 8 or r.size.y < 8:
				if _bump("COLLAPSED") <= 4:
					print("LA|COLLAPSED|%s|button %s %s '%s'" % [name, c.name, str(r.size), txt.substr(0, 24)])
			elif r.size.y * scale_f < MIN_TARGET:
				if _bump("SMALLTARGET") <= 3:
					print("LA|SMALLTARGET|%s|%s '%s' %dx%d logical -> %.0fpx physical" % [name, c.name, txt.substr(0, 24), r.size.x, r.size.y, r.size.y * scale_f])
			if r.size.x >= 8 and r.size.y >= 8 and _visible_rect(c, scr.get_parent()).size.x > 0 and _visible_rect(c, scr.get_parent()).size.y > 0:
				buttons.append(c)
	var shown := 0
	for i in buttons.size():
		var a: Control = buttons[i]
		var ra := _visible_rect(a, scr.get_parent())
		for j in range(i + 1, buttons.size()):
			var b: Control = buttons[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var ix := ra.intersection(_visible_rect(b, scr.get_parent()))
			if ix.size.x > 6 and ix.size.y > 6:
				if _bump("BUTTON_OVERLAP") <= 4:
					print("LA|BUTTON_OVERLAP|%s|'%s' x '%s' overlap %dx%d" % [name, _text_of(a).substr(0, 20), _text_of(b).substr(0, 20), ix.size.x, ix.size.y])
