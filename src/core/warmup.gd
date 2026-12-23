extends RefCounted
## Idle-time warm-up: after the title screen is up, ask the ResourceLoader to load the heavy scripts of the
## screens a player is most likely to open next (the battle, the timeline, a few big mini-games), one every
## STEP_SEC, on a loader thread. The first visit then skips most of the script load / compile freeze.
## Skipped where it cannot help or could hurt: no thread support (the web build loads on the main thread, so
## it would just move the freeze to the title screen), weak devices, automated runs (tests, bots, smoke).
##   const Warmup := preload("res://src/core/warmup.gd")
##   Warmup.start(self)   # self = the title screen; the warm-up stops when it leaves the tree

const STEP_SEC := 0.6
const PATHS: Array[String] = [
	"res://src/game/run.gd", "res://src/game/terrain.gd", "res://src/game/army.gd", "res://src/game/unit.gd",
	"res://src/ui/story.gd", "res://src/ui/timeline.gd", "res://src/ui/card_battle.gd", "res://src/ui/codex.gd",
	"res://src/ui/relations.gd", "res://src/ui/comic_maker.gd", "res://src/ui/match_three.gd",
	"res://src/ui/results.gd", "res://src/ui/settings.gd",
]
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
