extends SceneTree
## Shrinks the episode cards and the portraits of the two quiz teachers into assets/art/thumbs/thumbs.res (read by src/ui/thumbs.gd).
## Run it again after one of those pictures has changed:
##   bash tools/godot.sh --headless --path . -s res://tools/bake_thumbs.gd --quit-after 6000
## Add  -- --check  to only compare: exit code 1 when a picture is missing from the file or has changed since.

const QUALITY := 0.36
const MAX_BYTES := 1100 * 1000  # painted cards need about 27 KB each; the flat placeholders needed 5


func _initialize() -> void:
	await process_frame
	var thumbs: GDScript = load("res://src/ui/thumbs.gd")
	var file: String = thumbs.FILE
	var check := OS.get_cmdline_user_args().has("--check")
	var old: Resource = load(file) if ResourceLoader.exists(file) else Resource.new()
	var pics := {}
	var from := {}  # name -> md5 of the original file
	var bad := 0
	var total := 0
	for n: String in _names():
		var path := "res://assets/art/%s.webp" % n
		var bytes := FileAccess.get_file_as_bytes(path)
		var img := Image.new()
		if bytes.is_empty() or img.load_webp_from_buffer(bytes) != OK:
			print("no picture: ", path)
			bad += 1
			continue
		from[n] = FileAccess.get_md5(path)
		if check:
			if (old.get_meta("from", {}) as Dictionary).get(n, "") != from[n]:
				print("out of date: ", n)
				bad += 1
			continue
		if img.detect_alpha() == Image.ALPHA_NONE:
			img.convert(Image.FORMAT_RGB8)
		var w: int = thumbs.TEACHER_W if n.begins_with("p_") else thumbs.CARD_W
		if img.get_width() > w:
			img.resize(w, roundi(float(img.get_height()) * w / img.get_width()), Image.INTERPOLATE_LANCZOS)
		pics[n] = img.save_webp_to_buffer(true, QUALITY)
		total += (pics[n] as PackedByteArray).size()
	if not check and bad == 0:
		if total > MAX_BYTES:
			print("%d bytes, the cap is %d" % [total, MAX_BYTES])
			bad += 1
		else:
			var r := Resource.new()
			r.set_meta("pics", pics)
			r.set_meta("from", from)
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file.get_base_dir()))
			bad += 0 if ResourceSaver.save(r, file) == OK else 1
	print("%d pictures, %d KB, %d failed" % [from.size(), total / 1024, bad])
	quit(0 if bad == 0 else 1)


func _names() -> Array:
	var out := {"p_ong_su": true, "p_ong_thay": true}
	for ep: Dictionary in root.get_node("Data").episodes:
		out[str(ep.get("art", {}).get("card", "title"))] = true
	return out.keys()
