extends SceneTree
## Guards the idle-cost rules (the web build spins the CPU in any frame cap or low-processor sleep) and the automatic
## per-screen idle detector (Platform.scan + Platform.screen_busy) on fabricated node trees.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/idle_cost_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + what)


class Ticker extends Control:
	func _process(_d: float) -> void:
		pass


func _busy(P: GDScript, n: Node) -> bool:
	return P.screen_busy(P.scan(n))


func _initialize() -> void:
	await process_frame
	var P: GDScript = load("res://src/core/platform.gd")
	for fps: int in [15, 30, 60]:
		_check(P.web_fps(true, true, fps) == 0 and P.web_fps(true, false, fps) == 0, "web must not use a frame cap (%d)" % fps)
		_check(P.web_fps(false, true, fps) == fps, "native keeps the cap (%d)" % fps)
	_check(bool(P.pace("menu", 0.0, true)["low"]) and not bool(P.pace("run", 0.0, true)["low"]), "pace low flag")

	# a static screen: labels, buttons, a slow one-shot timer, a stopped timer
	var scr := Control.new()
	root.add_child(scr)
	scr.add_child(Label.new())
	scr.add_child(Button.new())
	var slow := Timer.new()
	slow.one_shot = true
	slow.wait_time = 5.0
	scr.add_child(slow)
	slow.start()
	scr.add_child(Timer.new())  # never started
	await process_frame
	var d: Dictionary = P.scan(scr)
	_check(not _busy(P, scr), "static labels / buttons / slow timers are idle: " + str(d))
	_check(int(d["nodes"]) == 5, "scan counted %d nodes" % int(d["nodes"]))

	# set_process(true) on any descendant
	var c := Control.new()
	scr.add_child(c)
	c.set_process(true)
	_check(_busy(P, scr), "set_process(true) is busy")
	c.set_process(false)
	_check(not _busy(P, scr), "set_process(false) is idle again")
	c.set_physics_process(true)
	_check(_busy(P, scr), "physics process is busy")
	c.set_physics_process(false)
	var tk := Ticker.new()
	scr.add_child(tk)
	_check(_busy(P, scr), "a node with _process is busy")
	tk.free()

	# running Tween, then finished
	var tw := scr.create_tween()
	tw.tween_property(c, "modulate:a", 0.0, 0.3)
	_check(_busy(P, scr), "running Tween is busy")
	tw.kill()
	_check(not _busy(P, scr), "killed Tween is idle")
	var tw2 := scr.create_tween()
	tw2.tween_property(c, "modulate:a", 0.0, 0.05)
	for i in 12:
		await process_frame
	await create_timer(0.2).timeout
	_check(not _busy(P, scr), "finished Tween is idle")

	# fast running Timer
	var fast := Timer.new()
	fast.wait_time = 0.2
	scr.add_child(fast)
	fast.start()
	_check(_busy(P, scr), "a fast running Timer is busy")
	fast.stop()
	_check(not _busy(P, scr), "stopped Timer is idle")
	var rep := Timer.new()
	rep.wait_time = 5.0  # repeating slow timer: still ticks
	scr.add_child(rep)
	rep.start()
	_check(_busy(P, scr), "a repeating timer is busy even when slow")
	rep.free()

	# particles and animation
	var pa := CPUParticles2D.new()
	pa.emitting = true
	scr.add_child(pa)
	_check(_busy(P, scr), "emitting particles are busy")
	pa.emitting = false
	_check(not _busy(P, scr), "stopped particles are idle")
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	var an := Animation.new()
	an.length = 1.0
	lib.add_animation("x", an)
	ap.add_animation_library("", lib)
	scr.add_child(ap)
	ap.play("x")
	_check(_busy(P, scr), "playing AnimationPlayer is busy")
	ap.stop()
	_check(not _busy(P, scr), "stopped AnimationPlayer is idle")

	# a TIME shader
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ COLOR = vec4(sin(TIME)); }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var sr := ColorRect.new()
	sr.material = mat
	scr.add_child(sr)
	_check(_busy(P, scr), "a TIME shader is busy")
	sr.material = null
	_check(not _busy(P, scr), "no shader is idle")

	# the cap: a huge screen counts as busy
	var big := Control.new()
	root.add_child(big)
	for i in 30:
		big.add_child(Control.new())
	_check(bool(P.scan(big, 10)["capped"]) and P.screen_busy(P.scan(big, 10)), "scan cap counts as busy")
	_check(not bool(P.scan(big)["capped"]), "30 nodes fit the cap")
	_check(not _busy(P, null), "null screen is idle")

	scr.queue_free()
	big.queue_free()
	print("---- idle_cost: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)
