extends SceneTree
## Headless tests for src/core/platform.gd and the per-platform project settings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/platform_tests.gd --quit-after 3000

var P: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	P = load("res://src/core/platform.gd")
	var tests: Array[Callable] = [t_kind, t_defaults, t_pace, t_idle_routes, t_install, t_hints, t_settings, t_web_fps, t_screen_busy, t_busy_says_and_tail]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func t_kind() -> Array:
	var e: Array = []
	for c: Array in [[["android", "mobile"], true, "mobile"], [["ios", "mobile"], true, "mobile"],
			[["web", "web_android"], true, "mobile"], [["web", "web_ios"], true, "mobile"],
			[["web", "web_macos"], true, "mobile"], [["web", "web_macos"], false, "web"],
			[["web"], false, "web"], [["web"], true, "web"], [[], false, "app"], [[], true, "app"]]:
		if P.classify(c[0], c[1]) != c[2]:
			e.append("%s touch=%s -> %s" % [str(c[0]), c[1], P.classify(c[0], c[1])])
	if not ["mobile", "web", "app"].has(P.kind()):
		e.append("kind() = " + P.kind())
	return e


func t_web_fps() -> Array:
	var e: Array = []
	if P.web_fps(true, true, 60) != 0 or P.web_fps(true, false, 60) != 0:
		e.append("web must drop the frame cap (busy-wait)")
	if P.web_fps(false, true, 30) != 30 or P.web_fps(false, false, 15) != 15:
		e.append("non-web keeps the cap")
	return e


func t_defaults() -> Array:
	var fresh := {"touch": false, "seen": [], "done": {}, "runs": 0}
	if P.defaults_for(fresh, "mobile", true) != {"touch": true, "text_scale": 115, "low_fx": true}:
		return ["new weak phone"]
	if P.defaults_for(fresh, "mobile", false) != {"touch": true, "text_scale": 115}:
		return ["new fast phone"]
	for own: Dictionary in [{"text_scale": 100}, {"text_scale": 130}, {"big_text": true}]:
		if P.defaults_for(fresh.merged(own), "mobile", false).has("text_scale"):
			return ["overrode a chosen text size %s" % own]
	for k in ["web", "app"]:
		if not P.defaults_for(fresh, k, true).is_empty():
			return ["%s must keep the defaults" % k]
	var chose := {"touch": false, "low_fx": false, "seen": ["first_run"], "done": {}, "runs": 0}
	if not P.defaults_for(chose, "mobile", true).is_empty():
		return ["overrode a choice"]
	var old := {"touch": false, "seen": [], "done": {"ep01": true}, "runs": 3}
	if P.defaults_for(old, "mobile", false) != {}:
		return ["changed touch or text size for a returning player"]
	if not P.is_weak(4, 0.0) or not P.is_weak(8, 2.0) or P.is_weak(8, 4.0) or P.is_weak(0, 0.0):
		return ["is_weak wrong"]
	return []


func t_pace() -> Array:
	var e: Array = []
	for s in ["run", "story", "drum", "blitz", "certificate", "listen", ""]:
		var p: Dictionary = P.pace(s, 999.0, true)
		if p != {"low": false, "fps": 60, "awake": true}:
			e.append("%s must run at full rate: %s" % [s, str(p)])
	if P.pace("menu", 1.0, true) != {"low": true, "fps": 60, "awake": false}:
		e.append("menu in use")
	if P.pace("menu", 25.0, true)["fps"] != 30:
		e.append("resting menu")
	if P.pace("run", 0.0, false)["fps"] != 15:
		e.append("background")
	if P.pace("keymap_x", 1.0, true, true)["low"] != true or P.pace("run", 1.0, true, false)["low"] != false:
		e.append("a screen that reports platform_idle() may rest; others may not")
	return e


func t_idle_routes() -> Array:
	var src := FileAccess.get_file_as_string("res://src/main.gd")
	var e: Array = []
	for s: String in P.IDLE_SCREENS:
		if not src.contains("res://src/ui/%s.gd" % s):
			e.append("unknown screen " + s)
	return e


func t_install() -> Array:
	if P.install_choice(false, false, true, true) != "" or P.install_choice(true, true, true, true) != "":
		return ["offered off the web or when installed"]
	if P.install_choice(true, false, true, false) != "prompt" or P.install_choice(true, false, false, true) != "manual":
		return ["prompt / manual"]
	return [] if P.install_choice(true, false, false, false) == "" else ["nothing to offer"]


func t_hints() -> Array:
	if P.hint_for("mobile", 0, false) != "touch" or P.hint_for("mobile", 1, true) != "gamepad":
		return ["mobile"]
	if P.hint_for("app", 0, false) != "keyboard" or P.hint_for("web", 0, true) != "touch":
		return ["desktop"]
	return []


func t_settings() -> Array:
	var e: Array = []
	var cfg := FileAccess.get_file_as_string("res://project.godot")
	for line in ["anti_aliasing/quality/msaa_2d=0",
			"config/quit_on_go_back=false", "PlatformSetup=\"*res://src/core/platform.gd\""]:
		if not cfg.contains(line):
			e.append("project.godot lacks " + line)
	if not root.has_node("PlatformSetup"):
		e.append("autoload not loaded")
	return e


func t_screen_busy() -> Array:
	var e: Array = []
	if P.screen_busy({}):
		e.append("empty description must be idle")
	for k in ["processing", "anim", "particles", "timers", "tweens", "shaders"]:
		if not P.screen_busy({k: 1}):
			e.append(k + " must keep a screen busy")
	if not P.screen_busy({"capped": true}):
		e.append("a capped scan must count as busy")
	if not P.screen_busy({"forced": true, "says": 1}):
		e.append("forced beats platform_idle")
	if P.screen_busy({"says": 1, "processing": 3, "tweens": 2}):
		e.append("platform_idle() true is trusted")
	if not P.screen_busy({"says": 0}):
		e.append("platform_idle() false is busy")
	for s: String in P.ALWAYS_ACTIVE:
		if bool(P.pace(s, 0.0, true, true)["low"]):
			e.append(s + " must never rest")
	return e


func t_busy_says_and_tail() -> Array:
	var e: Array = []
	if P.pace("menu", 1.0, true, true, true)["low"]:
		e.append("a listed screen that says busy must not be low")
	if not P.pace("menu", 1.0, true, true, false)["low"]:
		e.append("a listed screen saying idle stays low")
	if P.busy_tail(true, 0.0, 0.25) != P.BUSY_TAIL:
		e.append("busy refills the tail")
	var t: float = P.busy_tail(false, P.BUSY_TAIL, 0.25)
	if t <= 0.0 or t >= P.BUSY_TAIL:
		e.append("tail counts down: %f" % t)
	if P.busy_tail(false, 0.1, 5.0) != 0.0:
		e.append("tail floors at 0")
	return e
