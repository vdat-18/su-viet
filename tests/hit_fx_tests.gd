extends SceneTree
## Headless tests for the hit marks and numbers (src/game/hit_fx.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hit_fx_tests.gd --quit-after 3000

const DT := 1.0 / 60.0

var _fail := 0
var _checks := 0
var Ui: GDScript   # loaded late: the autoloads do not exist yet when this file compiles


class FakeRun extends RefCounted:
	var WW := 1280.0


class Canvas extends Node2D:
	var fx
	var draws := 0
	func _draw() -> void:
		fx.draw(self)
		draws += 1


func check(ok: bool, msg: String) -> void:
	_checks += 1
	if not ok:
		_fail += 1
		print("FAIL  ", msg)


func _mode(save: Node, low: bool, calm: bool) -> void:
	save.set_v("low_fx", low)
	save.set_v("reduce_motion", calm)


func _run_for(fx: Object, sec: float) -> void:
	for i in ceili(sec / DT):
		fx.update(DT)


func _mixed(fx: Object, k: int) -> void:
	var at := Vector2(100 + k % 900, 200 + k % 300)
	match k % 8:
		0: fx.cut(at, Vector2.RIGHT, Ui.GOLD)
		1: fx.chips(at, Vector2.ZERO, Ui.RED, 22)
		2: fx.star(at)
		3: fx.blot(at)
		4: fx.ring(at, 40.0, 78.0)
		5: fx.number(k + 1, at, 36.0, fx.FINISHER)
		6: fx.word(at, "Phản đòn!")
		7: fx.float_text(at, "+3", Ui.GOLD)


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	Ui = load("res://src/ui/ui.gd")
	var Fx: GDScript = load("res://src/game/hit_fx.gd")
	var run := FakeRun.new()
	_mode(save, false, false)
	var fx = Fx.new()
	fx.setup(run)
	check(not fx.active(), "quiet at the start")

	# pools: 500 mixed calls, every pool stays at its size
	for k in 500:
		_mixed(fx, k)
	for p in fx.SIZES.size():
		check(fx._ages(p).size() == fx.SIZES[p], "pool %d keeps its size" % p)
		check(fx.live(p) == (2 if p == fx.WORDS else fx.SIZES[p]), "pool %d is full, not over: %d" % [p, fx.live(p)])
	check(fx._n_text.size() == 24 and fx._h_tone.size() == 96, "side arrays keep their size")
	var c := Canvas.new()
	c.fx = fx
	root.add_child(c)
	await process_frame
	await process_frame
	check(c.draws > 0, "drawn")
	check(fx.quads > 200 and fx.quads <= 300, "quads at full pools: %d" % fx.quads)
	check(fx.strings > 40 and fx.strings <= 60, "strings at full pools: %d" % fx.strings)
	_run_for(fx, 1.0)
	check(not fx.active(), "quiet 1.0 s after the last call")
	for p in fx.SIZES.size():
		check(fx.live(p) == 0, "pool %d is empty again" % p)

	# numbers
	fx.number(7, Vector2(300, 300), 12.0)
	_run_for(fx, 0.2)
	fx.number(7, Vector2(300, 300), 24.0)
	check(fx.live(fx.NUMBERS) == 1, "two hits within 0.25 s are one number")
	check(fx._n_text.has("36"), "with the sum")
	_run_for(fx, 0.2)
	fx.number(7, Vector2(300, 300), 20.0, fx.WEAK)
	check(fx.live(fx.NUMBERS) == 1 and fx._n_text.has("56!"), "a weak hit joins and marks the number")
	_run_for(fx, 0.3)
	fx.number(7, Vector2(300, 300), 5.0)
	check(fx.live(fx.NUMBERS) == 2, "a later hit is a new number")
	fx.number(7, Vector2(300, 300), 3.0, fx.MERIT)
	fx.number(8, Vector2(300, 300), 5.0)
	fx.number(0, Vector2(300, 300), 5.0)
	fx.number(0, Vector2(300, 300), 5.0)
	check(fx.live(fx.NUMBERS) == 6, "merit, another id and id 0 stay apart: %d" % fx.live(fx.NUMBERS))
	fx.clear()
	fx.number(9, Vector2.ZERO, 1500.0, fx.HURT)
	check(fx._n_text.has("-1500"), "above the table")
	fx.clear()

	# forwarding from _float_text
	fx.float_text(Vector2(300, 300), "-12", Ui.RED)
	fx.float_text(Vector2(300, 300), "+7", Ui.GREEN)
	check(fx.live(fx.NUMBERS) == 2 and fx._n_kind[0] == fx.HURT and fx._n_kind[1] == fx.HEAL, "signed numbers find their kind")
	fx.float_text(Vector2(1270, 300), "x", Color.WHITE)
	check(fx.live(fx.WORDS) == 1 and fx._w_at[0].x < 1280.0 - 8.0, "a word, kept inside the field")
	fx.word(Vector2(1270, 270), "y")
	check(absf(fx._w_at[0].y - fx._w_at[1].y) >= 32.0, "two words are 32 apart")
	fx.word(Vector2(600, 270), "z")
	check(fx.live(fx.WORDS) == 2, "at most two words")
	check(fx.tone_for(Ui.GREEN) == Ui.JADE_LIGHT and fx.tone_for(Ui.RED) == Ui.RED_LIGHT and fx.tone_for(Ui.GOLD) == Ui.GOLD, "colours lifted")
	fx.clear()

	# the global random sequence is left alone (seeded runs)
	seed(5)
	var want := randf()
	seed(5)
	fx.cut(Vector2.ZERO, Vector2.ZERO, Ui.GOLD)
	check(randf() == want, "global RNG untouched")
	check(fx.live(fx.CHIPS) == 3, "a cut throws 3 chips")
	fx.clear()

	# low effects and reduced motion
	_mode(save, true, false)
	fx.chips(Vector2.ZERO, Vector2.ZERO, Ui.GOLD, 24)
	check(fx.live(fx.CHIPS) == 8, "low_fx: a third of the chips: %d" % fx.live(fx.CHIPS))
	fx.cut(Vector2.ZERO, Vector2.RIGHT, Ui.GOLD)
	check(fx.live(fx.CHIPS) == 9, "low_fx: one chip per cut")
	for k in 500:
		_mixed(fx, k)
	check(fx.live(fx.CHIPS) <= 32 and fx.live(fx.NUMBERS) <= 12, "low_fx pools")
	c.queue_redraw()
	await process_frame
	await process_frame
	check(fx.strings <= 30, "low_fx: no plates: %d" % fx.strings)
	_run_for(fx, 1.0)
	check(not fx.active(), "low_fx: quiet after 1.0 s")
	_mode(save, false, true)
	fx.cut(Vector2.ZERO, Vector2.RIGHT, Ui.GOLD)
	check(fx.live(fx.CHIPS) == 0 and fx.live(fx.CUTS) == 1, "reduced motion: the slash without chips")
	_mode(save, false, false)

	# cost of a frame with full pools (generous: only guards against something silly)
	for k in 500:
		_mixed(fx, k)
	var t0 := Time.get_ticks_usec()
	for i in 20:
		fx.update(0.001)
	print("update, full pools: %.3f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	c.queue_free()
	print("hit_fx_tests: %d checks, %d failed" % [_checks, _fail])
	quit(1 if _fail else 0)
