extends SceneTree
## Headless tests: the quiz panel on a phone (bigger text, scrolling content, Continue always on screen).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/quiz_phone_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

const CANVAS := Vector2(1280, 720)

var _fail := 0
var _checks := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var both: bool = _loc.bilingual
	_save.path = "user://_quiz_phone_tests_save.json"
	_save.d = _save._defaults()
	_loc.bilingual = true
	root.size = Vector2i(CANVAS)
	var q := _longest()
	for touch in [true, false]:
		for scale in [100, 130]:
			for conf in [false, true]:
				await _case(q, touch, scale, conf)
	_loc.bilingual = both
	_save.d = saved
	_save.path = saved_path
	print("---- %d checks, %d failed" % [_checks, _fail])
	quit(0 if _fail == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fail += 1
		print("FAIL  " + what)


func _longest() -> Dictionary:
	var best: Dictionary = {}
	var most := 0
	for q: Dictionary in root.get_node("Data").quiz:
		var n: int = str(_loc.both(q.get("q", ""))).length() + str(_loc.both(q.get("explain", ""))).length()
		for c in q.get("choices", []):
			n += str(_loc.both(c)).length()
		if n > most:
			most = n
			best = q
	return best


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _inside(c: Control) -> bool:
	return Rect2(Vector2.ZERO, CANVAS).grow(0.5).encloses(c.get_global_rect())


func _case(q: Dictionary, touch: bool, scale: int, conf: bool) -> void:
	var tag := "[touch=%s scale=%d conf=%s]" % [touch, scale, conf]
	_save.set_v("touch", touch)
	_save.set_v("text_scale", scale)
	_save.set_v("cfw_on", false)
	if conf:
		load("res://src/core/confidence_logic.gd").set_enabled(true)
	var p: Control = load("res://src/ui/quiz_panel.gd").new()
	p.set("question", q)
	root.add_child(p)
	await _frames(5)
	var pn: Control = p.get("_panel")
	var scroll: ScrollContainer = p.get("_scroll")
	var next: Button = p.get("_next")
	_ok(p.size == CANVAS, "%s canvas is %s" % [tag, p.size])
	_ok(_inside(pn), "%s panel before answer %s" % [tag, pn.get_global_rect()])
	_ok(float(p.get("_big")) == (maxf(1.0, 130.0 / scale) if touch else 1.0), "%s font factor" % tag)
	if conf:
		_ok(p.get("_conf_box") != null, "%s pre-step shown" % tag)
		p.call("_rate", 3)
		await _frames(5)
	for pair in p.get("_buttons"):
		var b: Button = pair[1]
		_ok(b.size.y >= 56.0, "%s choice height %s" % [tag, b.size.y])
		_ok(b.mouse_filter == Control.MOUSE_FILTER_PASS, "%s choice lets a drag through" % tag)
	p.call("_pick", (int(q["answer"]) + 1) % (q["choices"] as Array).size())
	await _frames(8)
	_ok(_inside(pn), "%s panel after answer %s" % [tag, pn.get_global_rect()])
	_ok(next.is_visible_in_tree() and _inside(next) and next.size.y >= 56.0, "%s Continue %s" % [tag, next.get_global_rect()])
	var fb: Control = p.get("_fb")
	var view := scroll.get_global_rect()
	var top := fb.global_position.y
	_ok(top >= view.position.y - 1.0 and top < view.end.y - 40.0, "%s feedback top %.0f in view %s" % [tag, top, view])
	var overflow: float = (p.get("_body") as Control).size.y - scroll.size.y
	print("%s panel %s, scrolls %.0f" % [tag, pn.size, maxf(overflow, 0.0)])
	p.queue_free()
	await _frames(2)
