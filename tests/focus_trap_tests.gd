extends SceneTree
## Keyboard / gamepad focus traps on menu screens (text fields, drop-down, menu card strip).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/focus_trap_tests.gd --quit-after 3000

var _fail := 0
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _key(k: Key) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		root.push_input(e)
	await _wait(2)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fail += 1


func _find(n: Node, cls: String, out: Array) -> Array:
	for c in n.get_children():
		if c.is_class(cls):
			out.append(c)
		_find(c, cls, out)
	return out


func _open(route: String) -> void:
	main._busy = false
	main._swap(route, {"back": "menu"})
	await _wait(30)


## Press `k` from `from` up to `limit` times; true once focus has left it.
func _leaves(from: Control, k: Key, limit: int) -> bool:
	from.grab_focus()
	await _wait(2)
	for i in limit:
		await _key(k)
		if root.gui_get_focus_owner() != from:
			return true
	return false


func _run() -> void:
	var save := root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var saved_path: String = str(save.path)
	save.path = "user://_focus_trap_tests_save.json"
	save.d = save._defaults()
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await _wait(5)

	await _open("transfer")
	for t: TextEdit in _find(main.current, "TextEdit", []):
		_check(await _leaves(t, KEY_TAB, 1), "transfer: Tab leaves a code box")
		_check(await _leaves(t, KEY_DOWN, 12), "transfer: Down leaves a code box")
		_check(await _leaves(t, KEY_UP, 12), "transfer: Up leaves a code box")

	await _open("glossary")
	var search: LineEdit = _find(main.current, "LineEdit", [])[0]
	_check(await _leaves(search, KEY_DOWN, 1), "glossary: Down leaves the search field")

	await _open("compare")
	var pick: OptionButton = _find(main.current, "OptionButton", [])[0]
	_check(await _leaves(pick, KEY_DOWN, 1), "compare: Down leaves the episode drop-down")

	await _open("menu")
	main.current._show_more(true)  # the cards wait behind "More"
	await _wait(2)
	var strip: Array = _find(main.current, "ScrollContainer", []).filter(func(n: Node): return n.name == "HomeStrip")
	_check(strip.size() == 1, "menu: card strip built")
	if strip.size() == 1:
		var cards: Array = strip[0].get_child(0).get_children()
		(cards[0] as Control).grab_focus()
		await _wait(2)
		for i in range(1, cards.size()):
			await _key(KEY_RIGHT)
			_check(root.gui_get_focus_owner() == cards[i], "menu: Right reaches card %d" % (i + 1))

	save.d = saved
	save.path = saved_path
	print("---- focus_trap_tests: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)
