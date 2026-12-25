extends Node
## One game, three versions: "mobile" (Android / iOS and phone or tablet browsers), "web" (desktop browser)
## and "app" (desktop program). Autoloaded as PlatformSetup; screens preload this file for the static helpers:
##   const Platform := preload("res://src/core/platform.gd")
##   Platform.kind()  Platform.can_fullscreen()  Platform.can_quit()  Platform.install_mode()  Platform.show_keys()
## Inert in headless, bot, screenshot and smoke-test runs.

const FPS_ACTIVE := 60
const FPS_RESTING := 30      # a still menu nobody has touched for a while
const FPS_BACKGROUND := 15   # window or tab not focused
const REST_AFTER := 20.0
## Screens with no timer, rhythm or await on a drawn frame: only these may skip redraws and let the screen sleep.
## Anything not listed (battle, story, timed games, certificate) always runs at full rate.
const IDLE_SCREENS := ["menu", "settings", "explore", "journey", "timeline", "codex", "shop", "album",
	"minigames", "minigames2", "people", "notebook", "glossary", "dynasties", "stats", "profiles", "parent",
	"search", "gallery", "wardrobe", "journal", "today", "season", "tactics_codex", "vocab", "first_run",
	# round 17: every other screen that has no _process, no Timer and no tween, measured 0 redraws at idle
	"results", "teacher", "review", "order_game", "classroom", "daily", "vnmap", "endless", "transfer",
	"yearline", "picquiz", "worksheet", "factcheck", "exam", "lesson", "playtest", "sorter", "compare",
	"crossword", "whoami", "flashcards", "poems", "heritage", "daily_life", "can_chi", "names_capitals",
	"street_names", "hero_match", "instruments", "march_run", "tactics_grid", "anachron", "two_views",
	"mutators", "dike", "letters", "quiz_maker", "trade_ports", "card_battle", "tunnels", "boss_rush",
	"excavation", "envoy_duel", "detective", "role_story", "data_saver", "game_picker", "word_guess",
	"share_card", "privacy_page", "bingo", "mapquiz", "spotdiff", "surprise", "stickers", "colouring",
	"village", "quests", "grade", "kidstory", "tutor_screen", "relations", "world_time", "old_names",
	"cause_effect", "guess_year", "crossroads", "storyline", "access_panel"]
## Screens forced to full rate whatever the detector says (script file name). Reason: real-time play or audio sync that
## the node scan cannot see (story/listen: voice and subtitles timed by the audio clock; run: the whole game loop;
## certificate: animated seal and confetti). Everything else (drum, blitz, river ...) is decided by the scan.
const BUSY_TAIL := 1.5  # s a scanned screen stays busy after the scan last saw activity
const ALWAYS_ACTIVE := ["run", "story", "listen", "certificate"]
const SCAN_CAP := 2000       # nodes visited per scan; more than that counts as busy
const ROOT_SCREENS := ["menu", "first_run"]  # Android back leaves the app from these

const POLL_SEC := 0.25
const PHONE_TEXT_SCALE := 115  # one of AccessLogic's text levels
var _last_ms := 0
var _screen := ""
var _quiet := 0.0
var _tail := 0.0  # busy_tail() state
var _focused := true


# ---------------------------------------------------------------- what are we running on
## Pure: `features` are the OS feature tags that are present.
static func classify(features: Array, touchscreen: bool) -> String:
	for f in ["android", "ios", "mobile", "web_android", "web_ios"]:
		if features.has(f):
			return "mobile"
	if features.has("web"):
		# iPad Safari calls itself a Mac
		return "mobile" if features.has("web_macos") and touchscreen else "web"
	return "app"


static func features() -> Array:
	return ["android", "ios", "mobile", "web", "web_android", "web_ios", "web_macos"].filter(
		func(f: String) -> bool: return OS.has_feature(f))


static func kind() -> String:
	return classify(features(), DisplayServer.is_touchscreen_available())


static func _js(code: String) -> Variant:
	return JavaScriptBridge.eval(code, true) if OS.has_feature("web") else null


## A slow phone: four cores or fewer, or 2 GB of memory or less. Zero means "not reported".
static func is_weak(cores: int, memory_gb: float) -> bool:
	return (cores > 0 and cores <= 4) or (memory_gb > 0.0 and memory_gb <= 2.0)


static func _weak_device() -> bool:
	var cores := OS.get_processor_count()
	var mem := 0.0
	if OS.has_feature("web"):
		var c: Variant = _js("navigator.hardwareConcurrency || 0")
		var m: Variant = _js("navigator.deviceMemory || 0")
		cores = int(c) if c != null else 0
		mem = float(m) if m != null else 0.0
	return is_weak(cores, mem)


# ---------------------------------------------------------------- defaults
## Pure: the save values to set for a player who never chose them. `save` is Save.d.
static func defaults_for(save: Dictionary, platform: String, weak: bool) -> Dictionary:
	var out := {}
	if platform != "mobile":
		return out
	# "touch" always exists in a save, so only a brand-new player counts as not having chosen
	var fresh: bool = not (save.get("seen", []) as Array).has("first_run") \
		and (save.get("done", {}) as Dictionary).is_empty() and int(save.get("runs", 0)) == 0
	if fresh and not bool(save.get("touch", false)):
		out["touch"] = true
	# 22 units is under 12 css px on a phone, so a new player starts one text step up (still theirs to change)
	if fresh and not save.has("text_scale") and not bool(save.get("big_text", false)):
		out["text_scale"] = PHONE_TEXT_SCALE
	if weak and not save.has("low_fx"):
		out["low_fx"] = true
	return out


# ---------------------------------------------------------------- what to offer
static func can_fullscreen() -> bool:
	if OS.has_feature("web"):  # iPhone Safari has no page fullscreen
		return bool(_js("!!(document.fullscreenEnabled || document.webkitFullscreenEnabled)"))
	return kind() == "app"


static func can_quit() -> bool:
	return kind() == "app" and not OS.has_feature("web")


## Pure: "prompt" = the browser offers an install dialog, "manual" = Share > Add to Home Screen, "" = nothing.
static func install_choice(web: bool, standalone: bool, has_prompt: bool, ios: bool) -> String:
	if not web or standalone:
		return ""
	if has_prompt:
		return "prompt"
	return "manual" if ios else ""


static func install_mode() -> String:
	if not OS.has_feature("web"):
		return ""
	var standalone := bool(_js("!!(matchMedia('(display-mode: standalone)').matches || matchMedia('(display-mode: fullscreen)').matches && !document.fullscreenElement || navigator.standalone)"))
	var ios := OS.has_feature("web_ios") or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available())
	return install_choice(true, standalone, bool(_js("!!window.__installEv")), ios)


## Pure: which controls the on-screen hints should describe.
static func hint_for(platform: String, pads: int, touch_chosen: bool) -> String:
	if pads > 0:
		return "gamepad"
	return "touch" if platform == "mobile" or touch_chosen else "keyboard"


static func input_hint() -> String:
	return hint_for(kind(), Input.get_connected_joypads().size(), bool(Save.get_v("touch", false)))


## True when "press space / arrow keys" lines make sense.
static func show_keys() -> bool:
	return input_hint() != "touch"


# ---------------------------------------------------------------- running
## Pure: {low: redraw only on change, fps: frame cap, awake: keep the screen on}.
static func pace(screen: String, quiet_seconds: float, focused: bool, screen_idle: bool = false, screen_busy_says: bool = false) -> Dictionary:
	var idle := (IDLE_SCREENS.has(screen) or screen_idle) and not screen_busy_says and not ALWAYS_ACTIVE.has(screen)  # a screen saying busy beats the list  # screen_idle: the screen itself says nothing animates right now
	var fps := FPS_ACTIVE
	if not focused:
		fps = FPS_BACKGROUND
	elif idle and quiet_seconds >= REST_AFTER:
		fps = FPS_RESTING
	return {"low": idle, "fps": fps, "awake": not idle}


## Pure: does a screen, described by `d`, need full-rate rendering? Keys (all optional, default 0 / false):
## forced (script in ALWAYS_ACTIVE), says (-1 screen has no platform_idle(), 0 it says busy, 1 it says idle),
## processing, anim (playing AnimationPlayer / AnimatedSprite2D / video), particles (emitting), timers (fast running
## Timers), tweens (running Tweens), shaders (TIME-driven shaders), capped (the scan hit SCAN_CAP).
static func screen_busy(d: Dictionary) -> bool:
	if bool(d.get("forced", false)):
		return true
	var says := int(d.get("says", -1))
	if says >= 0:
		return says == 0  # the screen knows best, both ways
	if bool(d.get("capped", false)):
		return true
	for k in ["processing", "anim", "particles", "timers", "tweens", "shaders"]:
		if int(d.get(k, 0)) > 0:
			return true
	return false


## Pure: scan hysteresis. Returns the seconds of "still busy" left: refilled to BUSY_TAIL while the scan sees activity
## (a one-shot particle burst keeps animating after `emitting` went false), otherwise counting down by delta.
static func busy_tail(busy: bool, tail: float, delta: float) -> float:
	return BUSY_TAIL if busy else maxf(0.0, tail - delta)


static var _shader_time := {}  # Shader -> bool, whether its code uses TIME


## The subtree walk behind screen_busy(): counts what keeps a screen animating. `tweens` is the running Tween count
## (SceneTree-wide: a toast or fade owned by an autoload needs frames too).
static func scan(root: Node, cap: int = SCAN_CAP) -> Dictionary:
	var d := {"processing": 0, "anim": 0, "particles": 0, "timers": 0, "tweens": 0, "shaders": 0, "capped": false, "nodes": 0}
	if root == null or not is_instance_valid(root):
		return d
	var stack: Array[Node] = [root]
	var n := 0
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		n += 1
		if n > cap:
			d["capped"] = true
			break
		if nd.is_processing() or nd.is_physics_processing():
			d["processing"] += 1
			if not d.has("who"):
				d["who"] = "%s:%s" % [nd.get_class(), (nd.get_script() as Script).resource_path.get_file() if nd.get_script() != null else nd.name]
		if nd is AnimationPlayer:
			if (nd as AnimationPlayer).is_playing():
				d["anim"] += 1
		elif nd is AnimatedSprite2D:
			if (nd as AnimatedSprite2D).is_playing():
				d["anim"] += 1
		elif nd is VideoStreamPlayer:
			if (nd as VideoStreamPlayer).is_playing():
				d["anim"] += 1
		elif nd is CPUParticles2D:
			if (nd as CPUParticles2D).emitting:
				d["particles"] += 1
		elif nd is GPUParticles2D:
			if (nd as GPUParticles2D).emitting:
				d["particles"] += 1
		elif nd is Timer:
			var t := nd as Timer
			if not t.is_stopped() and not (t.one_shot and t.wait_time > 1.0):
				d["timers"] += 1
		if nd is CanvasItem:
			var m: Material = (nd as CanvasItem).material
			if m is ShaderMaterial and _uses_time((m as ShaderMaterial).shader):
				d["shaders"] += 1
		stack.append_array(nd.get_children())
	d["nodes"] = n
	var tree := root.get_tree()
	if tree != null:
		for tw: Tween in tree.get_processed_tweens():
			if tw.is_valid() and tw.is_running():
				d["tweens"] += 1
	return d


static func _uses_time(sh: Shader) -> bool:
	if sh == null:
		return false
	if not _shader_time.has(sh):
		_shader_time[sh] = sh.code.contains("TIME")
	return bool(_shader_time[sh])


static func automated() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	for a in OS.get_cmdline_user_args():
		for p in ["--bot", "--shots", "--scene", "--cfg", "--ts"]:
			if a.begins_with(p):
				return true
	return false


## One-time settings for this device. Safe to call again (e.g. after switching pupil profile).
static func apply() -> void:
	var changes := defaults_for(Save.d, kind(), _weak_device())
	for k: String in changes:
		Save.set_v(k, changes[k])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if automated():
		set_process_input(false)
		return
	apply()
	if OS.has_feature("web"):
		OS.low_processor_usage_mode_sleep_usec = 0  # the default 6.9 ms "sleep" is a spin loop in wasm
	_last_ms = Time.get_ticks_msec()
	var t := Timer.new()  # polling 4 times a second is enough: pace() only reacts to seconds-long idleness
	t.wait_time = POLL_SEC
	t.autostart = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.timeout.connect(_poll)
	add_child(t)


func _poll() -> void:
	var now := Time.get_ticks_msec()
	_tick(minf(float(now - _last_ms) / 1000.0, 5.0))  # real elapsed time: ticks stretch while the engine rests
	_last_ms = now


func _tick(delta: float) -> void:
	var main: Node = Fx.main
	var cur: Node = main.get("current") if main != null else null
	var screen := ""
	if cur != null and is_instance_valid(cur) and cur.get_script() != null:
		screen = (cur.get_script() as Script).resource_path.get_file().get_basename()
	if screen != _screen:
		_screen = screen
		_quiet = 0.0
		_tail = 0.0
	_quiet += delta
	var screen_idle := false
	var says_busy := false
	if cur != null and is_instance_valid(cur) and screen != "":
		var d := {"forced": ALWAYS_ACTIVE.has(screen), "says": -1}
		if cur.has_method("platform_idle"):
			d["says"] = 1 if bool(cur.call("platform_idle")) else 0
		if not IDLE_SCREENS.has(screen) and int(d["says"]) < 0 and not bool(d["forced"]):
			d.merge(scan(cur))
			_tail = busy_tail(screen_busy(d), _tail, delta)
			screen_idle = _tail <= 0.0
		else:
			screen_idle = not screen_busy(d)
			says_busy = int(d["says"]) == 0
	var p := pace(_screen, _quiet, _focused, screen_idle, says_busy)
	if OS.low_processor_usage_mode != p["low"]:
		OS.low_processor_usage_mode = p["low"]
		if kind() == "mobile":
			DisplayServer.screen_set_keep_on(p["awake"])
	var fps := web_fps(OS.has_feature("web"), bool(p["low"]), int(p["fps"]))
	if Engine.max_fps != fps:
		Engine.max_fps = fps


## Pure. In the browser the engine has no way to sleep: the frame cap (and the low-processor sleep) are busy-wait
## loops, so a still screen kept the one main thread ~100% busy. requestAnimationFrame already paces at the screen
## rate, so in the browser the cap is dropped (0 = none). Elsewhere the cap is kept.
static func web_fps(web: bool, _low: bool, fps: int) -> int:
	return 0 if web else fps


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < 0.3:
		return  # a drifting stick is not a player
	_quiet = 0.0
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11 and can_quit():
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_focused = true
		_quiet = 0.0
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


## Android back: leave from the title screen, otherwise act like Esc (back a page, or pause a battle).
## project.godot turns off quit_on_go_back so this decides.
func _go_back() -> void:
	if ROOT_SCREENS.has(_screen):
		Save.save()
		get_tree().quit()
		return
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)
