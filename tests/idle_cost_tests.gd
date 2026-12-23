extends SceneTree
## Guards the idle-cost rules (the web build spins the CPU in any frame cap or low-processor sleep).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/idle_cost_tests.gd --quit-after 3000

func _initialize() -> void:
	await process_frame
	var P: GDScript = load("res://src/core/platform.gd")
	var fail := 0
	for fps: int in [15, 30, 60]:
		if P.web_fps(true, true, fps) != 0 or P.web_fps(true, false, fps) != 0:
			fail += 1
			print("FAIL  web must not use a frame cap (%d)" % fps)
		if P.web_fps(false, true, fps) != fps:
			fail += 1
			print("FAIL  native keeps the cap (%d)" % fps)
	if not bool(P.pace("menu", 0.0, true)["low"]) or bool(P.pace("run", 0.0, true)["low"]):
		fail += 1
		print("FAIL  pace low flag")
	print("---- idle_cost: %d failed" % fail)
	quit(0 if fail == 0 else 1)
