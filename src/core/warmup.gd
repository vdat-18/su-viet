extends RefCounted
## Warm-up: compile the scripts of the screens a player opens next before the player asks for them.
##
## Desktop app (threads): Warmup.start(self) on the title screen loads PATHS, one every STEP_SEC, on a loader
## thread. Skipped on weak devices, in automated runs, and where there are no threads.
##
## Web (one thread, so loading blocks the page): two stages, both driven by main.gd.
##   1. Boot: BATTLE, one script per frame, while the loading page is still up (warm_battle). BOOT_MS caps it: a step
##      that would not fit, judged by how fast this device got through the steps before it, waits for stage 2.
##   2. Idle: one script at a time while a still menu is open and nobody has touched anything for a moment (Idle).
## Whatever is still cold when a screen is opened compiles then, behind main.gd's "opening" card (is_cold).
## The scripts stay referenced here, so nothing is compiled twice.

const STEP_SEC := 0.6
const PATHS: Array[String] = [
	"res://src/game/run.gd", "res://src/game/terrain.gd", "res://src/game/army.gd", "res://src/game/unit.gd",
	"res://src/ui/story.gd", "res://src/ui/timeline.gd", "res://src/ui/card_battle.gd", "res://src/ui/codex.gd",
	"res://src/ui/relations.gd", "res://src/ui/comic_maker.gd", "res://src/ui/match_three.gd",
	"res://src/ui/results.gd", "res://src/ui/settings.gd",
	"res://src/ui/card_face.gd", "res://src/ui/upgrade_panel.gd", "res://src/ui/quiz_panel.gd", "res://src/game/boss_art.gd",
]
## Everything run.gd needs to open a battle, dependencies first, with the time of each step in ms (web export, first
## visit, Chrome on the reference laptop, each script on top of the ones before it).
const BATTLE := [
	["res://src/game/eras.gd", 14], ["res://src/game/draw_kit.gd", 14], ["res://src/game/hud_skin.gd", 47],
	["res://src/game/hit_fx.gd", 43], ["res://src/game/battle_hud_fx.gd", 69], ["res://src/core/combat_logic.gd", 4],
	["res://src/game/battle_say.gd", 2],   # estimated, as are drops.gd and zero_in.gd
	["res://src/game/unit.gd", 62], ["res://src/game/run.gd", 770], ["res://src/game/terrain.gd", 112],
	["res://src/game/squads.gd", 42], ["res://src/game/army.gd", 105], ["res://src/game/briefing.gd", 113],
	["res://src/game/flagship_boss.gd", 124], ["res://src/game/hero_ally.gd", 53], ["res://src/game/objectives.gd", 42],
	["res://src/game/coach.gd", 37], ["res://src/game/boons.gd", 24], ["res://src/game/elites.gd", 38],
	["res://src/game/events.gd", 70], ["res://src/game/secrets.gd", 84], ["res://src/game/target_watch.gd", 40],
	["res://src/game/drops.gd", 15], ["res://src/game/zero_in.gd", 8],
]
## A battle with args.view == "3d" compiles these first, one a frame behind the cover (run._build).
const VIEW3D: Array[String] = [
	"res://src/view3d/mesh_kit.gd", "res://src/view3d/models.gd", "res://src/view3d/fx3d.gd", "res://src/view3d/view3d.gd",
]
const VIEW3D_IDLE := [
	["res://src/view3d/mesh_kit.gd", 60], ["res://src/view3d/models.gd", 250], ["res://src/view3d/fx3d.gd", 60], ["res://src/view3d/view3d.gd", 200],
]
## Idle menu time: what a new player opens next, then what opens in the middle of a fight, then the big screens, their larger parts on their own.
const LATER := [
	["res://src/game/first_tide.gd", 60], ["res://src/ui/story.gd", 157],
	["res://src/ui/quiz_panel.gd", 60], ["res://src/ui/card_face.gd", 40], ["res://src/ui/upgrade_panel.gd", 95],
	["res://src/game/boss_art.gd", 25], ["res://src/game/touch_controls.gd", 37],
	["res://src/ui/hub_parts.gd", 166], ["res://src/ui/classroom.gd", 347], ["res://src/ui/result_print.gd", 71],
	["res://src/core/badges.gd", 40], ["res://src/core/playtest.gd", 40], ["res://src/core/mastery_logic.gd", 40],
	["res://src/core/didyouknow.gd", 40], ["res://src/ui/results.gd", 250], ["res://src/ui/certificate.gd", 70],
	["res://src/ui/title_scene.gd", 70], ["res://src/ui/menu.gd", 200], ["res://src/ui/timeline.gd", 201],
	["res://src/ui/journey.gd", 254], ["res://src/core/explore_logic.gd", 80], ["res://src/ui/explore.gd", 120],
	["res://src/core/transfer.gd", 130], ["res://src/ui/settings.gd", 130],
]
## From the end of a battle to the results: run.gd takes one a frame while the fallen are still in view. story.gd plays
## the closing scene after a win.
const RESULTS := [
	"bg_menu_paper", "res://src/ui/classroom.gd", "res://src/ui/result_print.gd", "res://src/core/badges.gd",
	"res://src/core/playtest.gd", "res://src/core/mastery_logic.gd", "res://src/core/didyouknow.gd",
	"res://src/ui/tip_card.gd", "res://src/ui/results.gd", "res://src/ui/story.gd",
]
const BOOT_MS := 3000.0      # the first screen may come this much later, no more
const IDLE_MAX_MS := 600.0   # a longer step is left to the opening card: a still menu must not freeze that long
const QUIET_SEC := 1.2       # no input for this long before a step
const GAP_SEC := 0.35        # between two steps
const Platform := preload("res://src/core/platform.gd")


## Pure: should the warm-up run on this device? (`threads`: the engine can load on another thread.)
static func allowed(automated: bool, threads: bool, cores: int, save_data: bool) -> bool:
	return not automated and threads and not save_data and not Platform.is_weak(cores, 0.0)


static func _can_thread() -> bool:
	return not OS.has_feature("web") or OS.has_feature("threads")


## Starts the chain as a Timer under `owner`; returns it (null when skipped). `force` is for tests.
static func start(owner: Node, force: bool = false, paths: Array = []) -> Timer:
	var save_data: bool = str(Save.get_v("ds_mode", "auto")) == "on"  # the player asked for light data use
	if not force and not allowed(Platform.automated(), _can_thread(), OS.get_processor_count(), save_data):
		return null
	var list: Array = paths if not paths.is_empty() else PATHS
	var t := Timer.new()
	t.wait_time = STEP_SEC
	t.one_shot = false
	var i := [0]
	t.timeout.connect(func():
		if i[0] >= list.size():
			t.stop()
			return
		var p: String = list[i[0]]
		i[0] += 1
		if ResourceLoader.exists(p) and ResourceLoader.has_cached(p) == false:
			ResourceLoader.load_threaded_request(p, "", false))
	owner.add_child(t)
	t.start()
	return t


# ---- web ------------------------------------------------------------------------------------------

static var _kept := {}       # path -> Script
static var _spent := 0.0     # ms used by the steps so far, and what BATTLE / LATER say they should take
static var _planned := 0.0


## Pure: should the web stages run? A page opened with ?args=--scene=... (a speed test) wants that screen alone.
static func staged(web: bool, threads: bool, automated: bool, forced: bool) -> bool:
	return web and not threads and not automated and not forced


static func staged_here(forced: bool) -> bool:
	return staged(OS.has_feature("web"), OS.has_feature("threads"), Platform.automated(), forced)


## Pure: does a step planned at `ms` fit in `left` ms on a device that runs at `pace` times the reference?
static func fits(ms: float, pace: float, left: float) -> bool:
	return ms * pace <= left


## How slow this device is against the planned times (1.0 until enough has run to tell).
static func pace() -> float:
	return clampf(_spent / _planned, 0.25, 20.0) if _planned >= 60.0 else 1.0


static func is_warm(path: String) -> bool:
	return _kept.has(path) or ResourceLoader.has_cached(path)


## Would opening this screen compile scripts first? For the battle that means any of its parts.
static func is_cold(path: String) -> bool:
	if not is_warm(path):
		return ResourceLoader.exists(path)
	if path == "res://src/game/run.gd":
		for st: Array in BATTLE:
			if not is_warm(st[0]) and ResourceLoader.exists(st[0]):
				return true
	return false


## Load one script and keep it. A missing or broken file is only skipped: the screen that needs it will say so.
static func take(path: String, planned_ms: float = 0.0) -> void:
	if _kept.has(path) or not ResourceLoader.exists(path):
		return
	var known := ResourceLoader.has_cached(path)
	var t0 := Time.get_ticks_usec()
	var r: Resource = load(path)
	if r == null:
		return
	_kept[path] = r
	if not known and planned_ms > 0.0:
		_spent += (Time.get_ticks_usec() - t0) / 1000.0
		_planned += planned_ms


## Stage 1. One step per frame, so the page stays alive; ends when the list or the time is used up.
static func warm_battle(tree: SceneTree, steps: Array = BATTLE, budget_ms: float = BOOT_MS) -> void:
	var t0 := Time.get_ticks_msec()
	for st: Array in steps:
		if fits(float(st[1]), pace(), budget_ms - float(Time.get_ticks_msec() - t0)):
			take(st[0], float(st[1]))
			await tree.process_frame


## The card with the button of the 3D battle is open: its scripts compile while the player reads, and the page compiles its
## shaders on threads of the browser (site/warm/warm_shaders.js; only Chrome on Windows needs it and has it).
static func want_3d(main: Node) -> void:
	if main == null or _wanted_3d or not staged_here(false):
		return
	_wanted_3d = true
	JavaScriptBridge.eval("window.__warm3D && void window.__warm3D()", true)
	_wanted_3d = not ArtPack._saving() and await ArtPack.fetch_view3d()   # data saver: fetched when the button is pressed
	if _wanted_3d and is_instance_valid(main):
		main.add_child(Idle.new(BATTLE + VIEW3D_IDLE))


static var _wanted_3d := false


## Drop the references (tests).
static func forget() -> void:
	_kept.clear()
	_spent = 0.0
	_planned = 0.0


## Stage 2, a child of main.gd's node.
class Idle extends Node:
	var queue: Array = []
	var quiet := 0.0
	var gap := 0.0
	var _screen: Node = null
	var _warm: GDScript = load("res://src/core/warmup.gd")  # an inner class cannot call the static functions above by name

	func _init(steps: Array = []) -> void:
		queue = steps.duplicate()
		name = "WarmupIdle"
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _input(_e: InputEvent) -> void:
		quiet = 0.0

	func _process(delta: float) -> void:
		var main: Node = get_parent()
		var cur: Node = main.get("current")
		if cur != _screen:  # a new screen plays its entrance first
			_screen = cur
			quiet = 0.0
		var dt := minf(delta, 0.1)  # the long frame after a step is not rest
		quiet += dt
		gap += dt
		if quiet < QUIET_SEC or gap < GAP_SEC or bool(main.get("_busy")) or not may_run(cur):
			return
		gap = 0.0
		step()

	## Only on screens that stand still: never in a battle, a story or a game.
	static func may_run(cur: Node) -> bool:
		if cur == null or not is_instance_valid(cur) or cur.get_script() == null:
			return false
		return Platform.IDLE_SCREENS.has((cur.get_script() as Script).resource_path.get_file().get_basename())

	## The next script that is not loaded yet and short enough; the node goes away after the last one.
	func step() -> void:
		while not queue.is_empty():
			var st: Array = queue.pop_front()
			if _warm.is_warm(st[0]):
				_warm.take(st[0])  # only holds on to it
			elif _warm.fits(float(st[1]), _warm.pace(), IDLE_MAX_MS):
				_warm.take(st[0], float(st[1]))
				break
		if queue.is_empty():
			queue_free()


## One tiny picture of each kind the battle draws. A canvas program is compiled the first time a kind is drawn (0.4 s
## for USE_PRIMITIVE on Windows Chrome), so main.gd draws this behind its cover once and frees it.
class Primer extends Node2D:
	func _draw() -> void:
		var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		var quad := PackedVector2Array([Vector2(2, 2), Vector2(8, 2), Vector2(8, 8), Vector2(2, 8)])
		draw_rect(Rect2(2, 2, 6, 6), Color.WHITE)
		draw_primitive(quad, white, PackedVector2Array())
		draw_line(Vector2(2, 2), Vector2(8, 8), Color.WHITE, 2.0)
		draw_multiline(quad, Color.WHITE, 2.0)
		draw_polyline(quad, Color.WHITE, 2.0, true)
		draw_colored_polygon(quad, Color.WHITE)
		draw_circle(Vector2(5, 5), 3.0, Color.WHITE)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(2, 10), "a", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.WHITE)
		draw_string(font, Vector2(2, 10), "a", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		var m := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = quad.slice(0, 3)
		a[Mesh.ARRAY_COLOR] = white.slice(0, 3)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		draw_mesh(m, null)
		set_meta("mesh", m)  # draw_mesh keeps no reference
