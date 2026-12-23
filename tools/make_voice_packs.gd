extends SceneTree
## Pack the imported narration into one pack per episode for the web build (see tools/split_voice.py, src/core/voicepack.gd).
## Usage: godot --headless --path . -s res://tools/make_voice_packs.gd -- <plan.json> <out_dir>
## plan.json: {group: [res://assets/audio/vo/....mp3, ...]}; writes <out_dir>/voice_<group>.pck.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("usage: -- <plan.json> <out_dir>")
		quit(1)
		return
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not (plan is Dictionary) or (plan as Dictionary).is_empty():
		printerr("bad plan " + args[0])
		quit(1)
		return
	var total := 0
	for group in plan:
		var packer := PCKPacker.new()
		var out := "%s/voice_%s.pck" % [args[1], group]
		if packer.pck_start(out) != OK:
			printerr("cannot start " + out)
			quit(1)
			return
		for mp3: String in plan[group]:
			var imp := mp3 + ".import"
			var cfg := ConfigFile.new()
			if cfg.load(imp) != OK:
				printerr("no import file for " + mp3)
				quit(1)
				return
			var data: String = cfg.get_value("remap", "path", "")
			if data == "" or packer.add_file(imp, imp) != OK or packer.add_file(data, data) != OK:
				printerr("cannot add " + mp3)
				quit(1)
				return
			total += 1
		packer.flush()
	print("voice packs: %d groups, %d recordings -> %s" % [(plan as Dictionary).size(), total, args[1]])
	quit(0)
