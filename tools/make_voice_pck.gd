extends SceneTree
## Pack the imported narration into a separate file for the web build (see src/core/voicepack.gd).
## Usage: godot --headless --path . -s res://tools/make_voice_pck.gd -- <out.pck>

const VO := "res://assets/audio/vo"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var packer := PCKPacker.new()
	if args.is_empty() or packer.pck_start(args[0]) != OK:
		printerr("usage: -- <out.pck>")
		quit(1)
		return
	var n := 0
	var dirs := [VO]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".mp3.import"):
				continue
			var cfg := ConfigFile.new()
			var imp := dir.path_join(f)
			if cfg.load(imp) != OK:
				continue
			var data: String = cfg.get_value("remap", "path", "")
			if packer.add_file(imp, imp) != OK or packer.add_file(data, data) != OK:
				printerr("cannot add " + imp)
				quit(1)
				return
			n += 1
	packer.flush()
	print("voice pack: %d recordings -> %s" % [n, args[0]])
	quit(0 if n > 0 else 1)
