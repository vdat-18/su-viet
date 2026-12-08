extends Control
## Hồ sơ học sinh: pick, add, rename and delete local pupil profiles (up to 8). Each has its own save.
## Args: back (scene to return to, default "menu"), back_args (dictionary for it).

const Profiles = preload("res://src/core/profiles.gd")

var args: Dictionary = {}
var _rows: VBoxContainer
var _msg: Label
var _edit_slot := 0     # slot being renamed, -1 while adding a new profile, 0 = none
var _del_slot := 0      # slot waiting for the delete confirmation
var _name: LineEdit
var _content: VBoxContainer


func _ready() -> void:
	var back: String = str(args.get("back", "menu"))
	var ba: Variant = args.get("back_args", {})
	_content = UI.page(self, Loc.t("pf_title"), back, ba if ba is Dictionary else {})
	_content.add_theme_constant_override("separation", 8)
	_content.add_child(UI.label(Loc.t("pf_intro"), 20, Color(UI.INK, 0.8)))
	_msg = UI.label("", 20, UI.RED)
	_content.add_child(_msg)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(sc)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 8)
	sc.add_child(_rows)
	_refresh()


func _stats_of(slot: int) -> String:
	var p: Dictionary = {}
	if slot == Profiles.active_slot():
		p = Save.d
	elif FileAccess.file_exists(Profiles.path_of(slot)):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(Profiles.path_of(slot)))
		if v is Dictionary:
			p = v
	var stars := 0
	var st: Variant = p.get("stars", {})
	if st is Dictionary:
		for k in st:
			stars += int(st[k])
	var done: Variant = p.get("done", {})
	var codex: Variant = p.get("codex", [])
	return Loc.t("pf_stats") % [(done as Dictionary).size() if done is Dictionary else 0, stars, (codex as Array).size() if codex is Array else 0]


func _refresh() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for e: Dictionary in Profiles.list():
		_rows.add_child(_row(e))
	if _del_slot != 0:
		_rows.add_child(_confirm_box())
	if _edit_slot != 0:
		_rows.add_child(_editor())
	elif Profiles.can_add():
		_rows.add_child(UI.primary(UI.button(Loc.t("pf_add"), func(): _begin_edit(-1, ""), Vector2(0, 56))))
	else:
		_rows.add_child(UI.label(Loc.t("pf_full"), 19, Color(UI.INK, 0.7)))


func _row(e: Dictionary) -> Control:
	var slot := int(e["slot"])
	var pc := PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pc.add_child(hb)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(col)
	var title := str(e["name"])
	if e["active"]:
		title += "  (" + Loc.t("pf_playing") + ")"
	col.add_child(UI.label(title, 26, UI.RED if e["active"] else UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	col.add_child(UI.label(_stats_of(slot), 17, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_LEFT, false))
	if not e["active"]:
		hb.add_child(UI.primary(UI.button(Loc.t("pf_play"), func(): _pick(slot), Vector2(110, 52))))
	hb.add_child(UI.button(Loc.t("pf_rename"), func(): _begin_edit(slot, str(e["raw"])), Vector2(130, 52)))
	hb.add_child(UI.button(Loc.t("pf_delete"), func(): _ask_delete(slot), Vector2(100, 52)))
	return pc


func _pick(slot: int) -> void:
	Profiles.switch_to(slot)
	_clear_state()
	_refresh()
	_msg.text = Loc.t("pf_switched") % Profiles.active_name()


func _clear_state() -> void:
	_edit_slot = 0
	_del_slot = 0


func _begin_edit(slot: int, raw: String) -> void:
	_del_slot = 0
	_edit_slot = slot
	_refresh()
	_msg.text = ""
	_name.text = raw
	_name.grab_focus.call_deferred()


func _editor() -> Control:
	var pc := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)
	_name = LineEdit.new()
	_name.max_length = Profiles.NAME_MAX
	_name.placeholder_text = Loc.t("pf_name_ph")
	_name.custom_minimum_size = Vector2(0, 58)
	_name.add_theme_font_size_override("font_size", UI.fs(28))
	_name.add_theme_color_override("font_placeholder_color", Color(UI.INK, 0.55))
	_name.virtual_keyboard_enabled = true
	_name.text_submitted.connect(func(_t: String): _commit())
	vb.add_child(_name)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	hb.add_child(UI.primary(UI.button(Loc.t("pf_save"), _commit, Vector2(140, 52))))
	hb.add_child(UI.button(Loc.t("pf_cancel"), func():
		_clear_state()
		_refresh(), Vector2(140, 52)))
	return pc


func _commit() -> void:
	var nick := Profiles.clean_name(_name.text)
	var note := ""
	if _edit_slot == -1:
		var s := Profiles.add(nick)
		if s != 0:
			Profiles.switch_to(s)
			note = Loc.t("pf_switched") % Profiles.active_name()
	else:
		Profiles.rename(_edit_slot, nick)
	_clear_state()
	_refresh()
	_msg.text = note


func _ask_delete(slot: int) -> void:
	_edit_slot = 0
	if Profiles.count() <= 1:
		_refresh()
		_msg.text = Loc.t("pf_last")
		return
	_del_slot = slot
	_refresh()
	_msg.text = ""


func _confirm_box() -> Control:
	var pc := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)
	vb.add_child(UI.label(Loc.t("pf_confirm") % Profiles.display_name(_del_slot), 22, UI.RED))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	hb.add_child(UI.button(Loc.t("pf_confirm_no"), func():
		_clear_state()
		_refresh(), Vector2(200, 52)))
	hb.add_child(UI.button(Loc.t("pf_confirm_yes"), func():
		var s := _del_slot
		_clear_state()
		var ok := Profiles.remove(s)
		_refresh()
		_msg.text = "" if ok else Loc.t("pf_last"), Vector2(200, 52)))
	return pc
