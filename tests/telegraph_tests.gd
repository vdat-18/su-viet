extends SceneTree
## Headless tests for the battle marks (src/game/draw_kit.gd, unit.gd, elites.gd, flagship_boss.gd): every helper draws
## in every state, the hit flash is two hard steps, the health bar remembers the lost chunk, the fate card gets its seal.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/telegraph_tests.gd --quit-after 3000

const DrawKit := preload("res://src/game/draw_kit.gd")

var _fail := 0
var _draws := {}


class Marks extends Node2D:
	func _draw() -> void:
		for locked: bool in [false, true]:
			for k: float in [0.0, 0.5, 1.0]:
				for r: float in [30.0, 85.0, 180.0]:
					DrawKit.warn_ring(self, Vector2(200, 200), r, k, Color.RED, locked)
				DrawKit.warn_arc(self, Vector2(200, 200), 132.0, 0.5, 5.7, k, Color.RED, locked)
				for length: float in [0.0, 10.0, 520.0]:
					DrawKit.warn_lane(self, Vector2.ZERO, Vector2.RIGHT, length, 22.0, k, Color.RED, locked)
			DrawKit.warn_lane(self, Vector2.ZERO, Vector2.ZERO, 100.0, 22.0, 0.5, Color.RED, locked)
			DrawKit.aim_line(self, Vector2.ZERO, Vector2.ZERO, Color.RED, locked)
			DrawKit.aim_line(self, Vector2.ZERO, Vector2(5, 0), Color.RED, locked)
			DrawKit.aim_line(self, Vector2.ZERO, Vector2(900, 300), Color.RED, locked)
		DrawKit.good_ring(self, Vector2(200, 200), 60.0, Color.GOLD)
		DrawKit.inked_ring(self, Vector2(200, 200), 60.0, Color.WHITE)
		DrawKit.inked_line(self, Vector2.ZERO, Vector2(9, 9), 4.0, Color.WHITE)
		DrawKit.lozenge_q(self, Vector2.ZERO, 7.0, Color.WHITE)
		set_meta("done", true)   # reached only without a script error on the way


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _count(n: CanvasItem) -> void:
	_draws[n] = 0
	n.draw.connect(func(): _draws[n] = int(_draws[n]) + 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	await process_frame
	var m := Marks.new()
	root.add_child(m)
	_count(m)
	await _frames(2)
	_check(int(_draws[m]) == 1 and m.has_meta("done"), "every mark draws to the end")
	m.queue_free()
	_check(DrawKit.flash_light(1.0, false) == 1.9 and DrawKit.flash_light(0.6, false) == 1.35 and DrawKit.flash_light(0.4, false) == 1.0, "flash: two hard steps")
	_check(DrawKit.flash_light(1.0, true) == 1.35 and DrawKit.flash_light(0.5, true) == 1.0, "calm flash: one soft step")
	await _unit()
	await _seal()
	print("---- telegraph: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _unit() -> void:
	var u: Node2D = load("res://src/game/unit.gd").new()
	u.tex = DrawKit.dot()
	u.hp = 100.0
	u.max_hp = 100.0
	root.add_child(u)
	await _frames(2)
	u.hp = 60.0
	u.flash = 1.0
	u._process(0.01)
	_check(u.bar_from == 100.0, "the bar remembers the health before the blow (%.0f)" % u.bar_from)
	u._process(1.0)
	u._process(0.01)
	_check(u.bar_from == 60.0, "the lost chunk ends with the flash (%.0f)" % u.bar_from)
	u.set_meta("champion", "swift")
	u.wind_max = 1.0
	u.aim_at = Vector2(300, 40)
	_count(u)
	for kind: String in ["archer", "charge", "heavy", "hazard"]:
		for left: float in [0.8, 0.1]:
			u.wind_kind = kind
			u.wind_t = left
			var was := int(_draws[u])
			await _frames(2)
			_check(int(_draws[u]) > was, "%s warning is drawn at %.1f" % [kind, left])
	u.wind_t = 0.0
	await _frames(3)
	var still := int(_draws[u])
	await _frames(6)
	_check(int(_draws[u]) == still, "a standing unit is not redrawn")
	u.queue_free()


class StubRun extends Node:
	const W := 1280.0
	var ui := Control.new()


func _seal() -> void:
	var run := StubRun.new()
	root.add_child(run)
	run.add_child(run.ui)
	var mod: Node = load("res://src/game/flagship_boss.gd").new()
	mod.run = run
	mod.cfg = {"fate": "captured", "sub": "bm_skip"}
	mod._card = VBoxContainer.new()
	run.ui.add_child(mod._card)
	mod._seal_x = 900.0
	mod._go = func(): pass
	mod._hold = 0.0
	root.add_child(mod)
	mod.set_process(false)
	mod._process(0.1)
	_check(mod._seal == null, "no seal before its beat")
	for i in 6:
		mod._process(0.1)
	_check(mod._seal != null and run.ui.get_child_count() == 2, "one seal lands on the fate card")
	mod._finish_hold()
	mod.queue_free()
	run.queue_free()
	await _frames(1)
