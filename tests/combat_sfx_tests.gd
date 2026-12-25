extends SceneTree
## Every combat feedback sound exists, plays, is rate-limited and follows the sound volume (src/core/sfx.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/combat_sfx_tests.gd --quit-after 600

const IDS := ["finisher", "special_ready", "arrow_rain", "spear_charge", "oar_sweep", "perfect_dodge", "windup",
	"boss_phase", "mastery"]

var _fail := 0


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL ", what)


func _initialize() -> void:
	await process_frame
	var sfx: Node = root.get_node("Sfx")
	var sv: Node = root.get_node("Save")
	sv.d["sfx"] = 0.5
	for id: String in IDS:
		var pool: Array = sfx.get("_pool")
		for p: AudioStreamPlayer in pool:
			p.stop()
		_ok(sfx.play(id), "plays: " + id)
		var on: Array = pool.filter(func(p): return p.playing)
		_ok(on.size() == 1, "one player started: " + id)
		if on.size() == 1:
			_ok(on[0].stream.resource_path == "res://assets/audio/sfx_%s.wav" % id, "right file: " + id)
			_ok(is_equal_approx(on[0].volume_db, linear_to_db(0.5)), "follows volume: " + id)
			_ok(on[0].stream.get_length() <= 1.3, "short: " + id)
		_ok(not sfx.play(id), "rate-limited: " + id)
	_ok(sfx.play("upgrade") and sfx.play("upgrade"), "older sounds are not limited")
	_ok(not sfx.play("no_such_sound"), "missing file is skipped")
	for p: AudioStreamPlayer in sfx.get("_pool"):
		p.stop()
	print("combat_sfx_tests: %d failed" % _fail)
	quit(1 if _fail > 0 else 0)
