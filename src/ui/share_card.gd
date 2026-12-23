extends Control
## "The khoe thanh tich": a card with the pupil's learning numbers (3 styles) to save as a PNG, share or show.
## The card is drawn once on the CPU (src/core/share_card_logic.gd) when the screen opens or the style changes;
## the screen has no _process and nothing is redrawn per frame.
## Logic + drawing: src/core/share_card_logic.gd. Strings: src/data/ui/share_card.json (sc_*).
## Save keys: sc_style (last style), sc_hide_name (bool). Nothing leaves the device unless the pupil taps Share.
## Args: back (scene to return to, default "explore"), style ("achieve" | "journey" | "today").

const SC := preload("res://src/core/share_card_logic.gd")

var args: Dictionary = {}
var style := "achieve"
var st: Dictionary = {}
var img: Image = null
var _view: TextureRect
var _status: Label
var _style_btns: Dictionary = {}
var _name_btn: Button
var _caption := ""


func _ready() -> void:
	Sfx.music("story")
	style = str(args.get("style", Save.get_v("sc_style", "achieve")))
	if not SC.STYLES.has(style):
		style = "achieve"
	var content := UI.page(self, Loc.t("sc_title"), str(args.get("back", "explore")), args.get("back_args", {}))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	content.add_child(row)
	_view = TextureRect.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.custom_minimum_size = Vector2(160, 200)
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_view)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(380, 0)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 0.9
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("sc_intro"), 19, UI.INK))
	vb.add_child(UI.label(Loc.t("sc_pick"), 22, UI.INDIGO))
	for s: String in SC.STYLES:
		var key := s
		var b := UI.button(SC.style_name(s), func(): set_style(key), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		_style_btns[s] = b
	_name_btn = UI.button("", toggle_name, Vector2(0, 56))
	_name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_name_btn)
	_status = UI.label(Loc.t("sc_making"), 18, UI.INDIGO)
	vb.add_child(_status)
	var save_b := UI.primary(UI.button(Loc.t("sc_save"), do_save, Vector2(0, 56)))
	save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(save_b)
	var share_b := UI.button(Loc.t("sc_share"), do_share, Vector2(0, 56))
	share_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(share_b)
	var copy_b := UI.button(Loc.t("sc_copy"), do_copy, Vector2(0, 56))
	copy_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(copy_b)
	vb.add_child(UI.label(Loc.t("sc_privacy"), 16, Color(UI.INK, 0.8)))
	var pb := UI.button(Loc.t("sc_privacy_link"), func(): Fx.goto("privacy_page", {"back": "share_card"}), Vector2(0, 56))
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(pb)
	vb.add_child(UI.label(Loc.t("sc_draft"), 15, Color(UI.INK, 0.65)))
	rebuild()
	save_b.grab_focus()


## Redraw the card for the current style and name setting (CPU, once).
func rebuild() -> void:
	st = SC.collect(SC.hide_name())
	_caption = SC.caption(st)
	img = SC.render(SC.build(st, style))
	if (img == null or img.is_empty()) and style != "achieve":
		# A style that cannot be drawn must not trap the screen: fall back to the default one and forget it.
		style = "achieve"
		Save.set_v("sc_style", style)
		img = SC.render(SC.build(st, style))
	if img == null or img.is_empty():
		_status.text = Loc.t("sc_fail")
		return
	var small := img.duplicate() as Image
	small.resize(SC.W / 2, SC.H / 2, Image.INTERPOLATE_BILINEAR)
	_view.texture = ImageTexture.create_from_image(small)
	_status.text = Loc.t("sc_ready")
	for s: String in _style_btns:
		var b: Button = _style_btns[s]
		var on := s == style
		b.modulate = Color(1.0, 0.88, 0.45) if on else Color.WHITE
		b.text = ("[x] " if on else "[ ] ") + SC.style_name(s)
	var has_nick := SC.clean_name(str(Save.get_v("nickname", ""))) != ""
	if not has_nick:
		_name_btn.text = Loc.t("sc_name_none")
		_name_btn.disabled = true
	else:
		_name_btn.disabled = false
		_name_btn.text = Loc.t("sc_name_hide" if SC.hide_name() else "sc_name_show")


func set_style(s: String) -> void:
	if not SC.STYLES.has(s):
		return
	style = s
	Save.set_v("sc_style", s)
	rebuild()


func toggle_name() -> void:
	Save.set_v("sc_hide_name", not SC.hide_name())
	rebuild()


func _ensure() -> bool:
	if img == null or img.is_empty():
		rebuild()
	return img != null and not img.is_empty()


## Save the picture: a browser download on the web, else a file (Documents/SuViet, or the game's data folder).
## Returns the path or file name, "" on failure.
func do_save() -> String:
	if not _ensure():
		return ""
	if OS.has_feature("web"):
		if SC.web_download(img):
			_status.text = Loc.t("sc_downloaded") % SC.FILE_NAME
			return SC.FILE_NAME
		_status.text = Loc.t("sc_save_fail")
		return ""
	var p := _save_native()
	_status.text = (Loc.t("sc_saved") % p) if p != "" else Loc.t("sc_save_fail")
	return p


func _save_native() -> String:
	var dirs: Array = []
	if str(args.get("out_dir", "")) != "":  # tests write to a scratch folder
		dirs.append(str(args["out_dir"]))
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs != "":
		dirs.append(docs.path_join("SuViet"))
	dirs.append("user://share_cards")
	if str(args.get("out_dir", "")) != "":
		dirs = [str(args["out_dir"])]
	for d in dirs:
		var p := SC.save_png(img, str(d))
		if p != "":
			return ProjectSettings.globalize_path(p) if p.begins_with("user://") else p
	return ""


## Share: the system share sheet with the picture when the browser supports files; otherwise download
## the picture and copy the link. Off the web: save the picture and copy the caption.
func do_share() -> String:
	if not _ensure():
		return ""
	if OS.has_feature("web"):
		if SC.web_share_file(img, _caption) == "file":
			_status.text = Loc.t("sc_shared")
			return "shared"
		var ok := SC.web_download(img)
		SC.copy(SC.link())
		_status.text = Loc.t("sc_share_fallback") if ok else Loc.t("sc_save_fail")
		return "fallback" if ok else ""
	var p := _save_native()
	SC.copy(_caption + " " + SC.link())
	_status.text = (Loc.t("sc_share_saved") % p) if p != "" else Loc.t("sc_save_fail")
	return "saved" if p != "" else ""


func do_copy() -> bool:
	var l := SC.link()
	var ok := SC.copy(l)
	_status.text = Loc.t("sc_copied") if ok else (Loc.t("sc_copy_fail") % l)
	return ok


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true
