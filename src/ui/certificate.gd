extends Control
## Giấy khen: a certificate drawn in code (paper, double frame, lozenge corners, red seal),
## shown on screen and saved as a PNG. Args: back (default "notebook"), back_args.
## Strings: src/data/ui/notebook.json (keys cert_*). The rank rule is a copy of menu.gd's.

const W := 1754  # A4 landscape at about 150 dpi
const H := 1240
const SEAL := Color("b8321f")

var args: Dictionary = {}
var _img: Image
var _view: TextureRect
var _status: Label
var _save_btn: Button
var _vp: SubViewport


## Same thresholds as the title screen: the key of the scholar rank for this much progress.
static func rank_key(done_n: int, total_n: int) -> String:
	var key := "rank_0"
	for th in [[total_n, "rank_4"], [15, "rank_3"], [8, "rank_2"], [3, "rank_1"]]:
		if done_n >= int(th[0]):
			key = str(th[1])
			break
	return key


static func _ui_in(key: String, lang: String) -> String:
	return Loc.pick(Loc._ui.get(key, key), lang)


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("cert_title"), str(args.get("back", "notebook")), args.get("back_args", {}))
	_view = TextureRect.new()
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(_view)
	_status = UI.label(Loc.t("cert_making"), 19, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	content.add_child(row)
	_save_btn = UI.primary(UI.button(Loc.t("cert_save"), _save, Vector2(320, 58)))
	_save_btn.disabled = true
	row.add_child(_save_btn)
	if OS.has_feature("web") and not Engine.has_singleton("JavaScriptBridge"):
		_save_btn.visible = false
	_render()


## Draw the certificate on a SubViewport, then keep the result as an Image.
func _render() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_vp.add_child(_build())
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_vp):
		return
	_img = _vp.get_texture().get_image()
	if _img == null or _img.is_empty():
		_status.text = Loc.t("cert_fail")
		return
	_view.texture = ImageTexture.create_from_image(_img)
	_vp.queue_free()
	_vp = null
	_status.text = Loc.t("cert_web_view") if (OS.has_feature("web") and not _save_btn.visible) else Loc.t("cert_hint")
	_save_btn.disabled = false


func _name() -> String:
	var n := str(Save.get_v("nickname", "")).strip_edges()
	if n == "":
		n = str(Save.get_v("class_nick", "")).strip_edges()
	return n if n != "" else Loc.t("cert_default_name")


func _date_text() -> String:
	var d := Time.get_date_dict_from_system()
	return "%02d/%02d/%04d" % [d["day"], d["month"], d["year"]]


func _build() -> Control:
	var done_n := (Save.get_v("done") as Dictionary).size()
	var total_n := Data.episodes.size()
	var cards_n := (Save.get_v("codex", []) as Array).size()
	var rk := rank_key(done_n, total_n)
	var root := Control.new()
	root.theme = UI.make_theme()
	root.custom_minimum_size = Vector2(W, H)
	root.size = Vector2(W, H)
	var bg := UI.tex_rect("bg_menu_paper")
	bg.size = Vector2(W, H)
	root.add_child(bg)
	var tint := ColorRect.new()
	tint.color = Color(UI.PAPER, 0.9)
	tint.size = Vector2(W, H)
	root.add_child(tint)
	var frame := Control.new()
	frame.size = Vector2(W, H)
	frame.draw.connect(_draw_frame.bind(frame))
	root.add_child(frame)
	var col := VBoxContainer.new()
	col.position = Vector2(180, 150)
	col.size = Vector2(W - 360, H - 300)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	root.add_child(col)
	var bi := Loc.bilingual
	col.add_child(_line(Loc.t("cert_head"), 110, SEAL, true))
	if bi:
		col.add_child(_line(_ui_in("cert_head", Loc.other()), 34, UI.INDIGO, false))
	var rule := UI.ornament_rule()
	rule.custom_minimum_size = Vector2(0, 40)
	col.add_child(rule)
	col.add_child(_line(Loc.t("cert_given"), 38, UI.INK, false))
	col.add_child(_line(_name(), 100, UI.INDIGO, true))
	col.add_child(_line(Loc.t("cert_for"), 38, UI.INK, false))
	col.add_child(_line(Loc.t(rk), 76, SEAL, true))
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	col.add_child(info)
	info.add_child(_line("%s: %d/%d     %s: %d/%d" % [Loc.t("cert_eps"), done_n, total_n, Loc.t("cert_cards"), cards_n, Data.codex.size()], 36, UI.INK, false))
	info.add_child(_line("%s: %s" % [Loc.t("cert_date"), _date_text()], 34, UI.INK, false))
	# seal, bottom right
	var seal := Control.new()
	seal.position = Vector2(W - 400, H - 400)
	seal.size = Vector2(190, 190)
	seal.draw.connect(_draw_seal.bind(seal))
	root.add_child(seal)
	return root


func _line(text: String, size: int, color: Color, strong: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", UI.title_font() if strong else UI.FONT_BODY)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _draw_frame(c: Control) -> void:
	c.draw_rect(Rect2(50, 50, W - 100, H - 100), UI.INK, false, 14.0)
	c.draw_rect(Rect2(82, 82, W - 164, H - 164), Color(SEAL, 0.75), false, 4.0)
	c.draw_rect(Rect2(100, 100, W - 200, H - 200), Color(UI.INK, 0.6), false, 2.0)
	for p in [Vector2(82, 82), Vector2(W - 82, 82), Vector2(82, H - 82), Vector2(W - 82, H - 82)]:
		var r := 34.0
		var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
		c.draw_colored_polygon(pts, UI.GOLD)
		c.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), UI.INK, 4.0)


func _draw_seal(c: Control) -> void:
	var rect := Rect2(Vector2(10, 10), c.size - Vector2(20, 20))
	c.draw_rect(rect, SEAL)
	c.draw_rect(rect.grow(-12), Color(UI.PAPER, 0.9), false, 5.0)
	var font: Font = UI.title_font()
	var lines := Loc.t("cert_seal").split("\n")
	var y := 92.0 if lines.size() > 1 else 120.0
	for ln in lines:
		var w := font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
		c.draw_string(font, Vector2((c.size.x - w) * 0.5, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, UI.PAPER)
		y += 70.0


func _file_name() -> String:
	var d := Time.get_date_dict_from_system()
	return "giay-khen-%04d%02d%02d.png" % [d["year"], d["month"], d["day"]]


func _save() -> void:
	if _img == null or _img.is_empty():
		return
	var fname := _file_name()
	if OS.has_feature("web"):
		if Engine.has_singleton("JavaScriptBridge"):
			JavaScriptBridge.download_buffer(_img.save_png_to_buffer(), fname, "image/png")
			_status.text = Loc.t("cert_downloaded") % fname
		else:
			_status.text = Loc.t("cert_fail")
		return
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	var tried: Array = []
	if dir != "":
		tried.append(dir.path_join("SuViet"))
	tried.append(OS.get_user_data_dir())
	for d in tried:
		DirAccess.make_dir_recursive_absolute(d)
		var path: String = (d as String).path_join(fname)
		if _img.save_png(path) == OK:
			_status.text = Loc.t("cert_saved") % path
			return
	_status.text = Loc.t("cert_fail")
