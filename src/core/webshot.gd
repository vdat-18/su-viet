extends RefCounted
## Save a screenshot of the current frame as a PNG download (web only). Preload; no class_name.


## Returns true when a download was triggered. Always false off the web.
static func save_png_web() -> bool:
	if not OS.has_feature("web"):
		return false
	var vp := Engine.get_main_loop() as SceneTree
	if vp == null:
		return false
	var img: Image = vp.root.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return false
	var buf: PackedByteArray = img.save_png_to_buffer()
	if buf.is_empty():
		return false
	JavaScriptBridge.download_buffer(buf, "su-viet.png", "image/png")
	return true
