extends Control
## Giáo án 45 phút: the teacher picks an episode (and a grade band), the game writes a printable A4 HTML
## lesson plan (+ a .txt copy). Generation lives in src/core/lesson_gen.gd. Never touches save / SRS / quiz log.
## Args: back (scene to return to, default "explore"), ep (episode id to preselect).

const LG := preload("res://src/core/lesson_gen.gd")

var args: Dictionary = {}
var _ep: OptionButton
var _lang := "vi"
var _grade := ""
var _lang_btns: Dictionary = {}
var _grade_btns: Dictionary = {}
var _status: Label
var _preview: Label


func _ready() -> void:
	var content := UI.page(self, Loc.t("lsn_title"), str(args.get("back", "explore")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pn)
	_lang = Loc.lang if Loc.lang in ["vi", "en"] else "vi"
	_build(vb)
	_update_preview()


func _row(vb: VBoxContainer, title_key: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 6)
	var l := UI.label(Loc.t(title_key), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.custom_minimum_size = Vector2(150, 44)
	row.add_child(l)
	vb.add_child(row)
	return row


func _build(vb: VBoxContainer) -> void:
	var intro := UI.label(Loc.t("lsn_intro"), 20, UI.INK)
	intro.custom_minimum_size = Vector2(700, 0)
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(intro)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vb.add_child(top)
	top.add_child(UI.button(Loc.t("lsn_make"), _make, Vector2(280, 58)))
	_status = UI.label("", 18, UI.GREEN)
	_status.custom_minimum_size = Vector2(400, 0)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_status)

	var r1 := _row(vb, "lsn_pick_ep")
	_ep = OptionButton.new()
	_ep.custom_minimum_size = Vector2(560, 48)
	_ep.add_theme_font_size_override("font_size", UI.fs(19))
	var sel := 0
	for i in Data.episodes.size():
		var ep: Dictionary = Data.episodes[i]
		_ep.add_item("%s  -  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], i)
		if str(ep["id"]) == str(args.get("ep", "")):
			sel = i
	_ep.select(sel)
	_ep.item_selected.connect(func(_i): _update_preview())
	r1.add_child(_ep)

	var r2 := _row(vb, "lsn_grade")
	for g in LG.GRADES:
		var b := UI.button(Loc.t(LG.grade_label_key(g)), _set_grade.bind(g), Vector2(150, 44))
		_grade_btns[g] = b
		r2.add_child(b)
	_set_grade(_grade)

	var r3 := _row(vb, "lsn_lang")
	for l in ["vi", "en", "both"]:
		var b := UI.button(Loc.t("lsn_lang_" + l), _set_lang.bind(l), Vector2(150, 44))
		_lang_btns[l] = b
		r3.add_child(b)
	_set_lang(_lang)

	vb.add_child(UI.label(Loc.t("lsn_preview"), 22, UI.INDIGO))
	_preview = UI.label("", 19, UI.INK)
	_preview.custom_minimum_size = Vector2(700, 0)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(_preview)


func _set_lang(l: String) -> void:
	_lang = l
	for k in _lang_btns:
		(_lang_btns[k] as Button).disabled = k == l


func _set_grade(g: String) -> void:
	_grade = g
	for k in _grade_btns:
		(_grade_btns[k] as Button).disabled = k == g
	if _preview != null:
		_update_preview()


func _ep_id() -> String:
	var i := _ep.get_selected_id() if _ep != null else 0
	return str(Data.episodes[clampi(i, 0, Data.episodes.size() - 1)]["id"]) if not Data.episodes.is_empty() else ""


func _update_preview() -> void:
	if _preview == null:
		return
	var p := LG.plan(_ep_id(), _grade)
	if p.is_empty():
		_preview.text = ""
		return
	var lines := PackedStringArray()
	for sec in ["warm", "story", "game", "discuss", "exit"]:
		lines.append("%d %s - %s" % [int(LG.MINUTES[sec]), Loc.t("lsn_minutes"), Loc.t("lsn_h_" + sec)])
	for st in p["steps"]:
		lines.append("   %s: %s" % [Loc.t("lsn_route"), str(st["route"])])
	_preview.text = "\n".join(lines)


func _make() -> void:
	var id := _ep_id()
	if id == "":
		_status.text = Loc.t("lsn_need_ep")
		_status.add_theme_color_override("font_color", UI.RED)
		return
	var o := {"lang": _lang, "grade": _grade}
	var msg := LG.deliver("lesson_plan.html", LG.html(id, o), "text/html")
	msg += "\n" + LG.deliver("lesson_plan.txt", LG.text(id, o), "text/plain")
	_status.text = Loc.t("lsn_done") + "\n" + msg
	_status.add_theme_color_override("font_color", UI.GREEN)
