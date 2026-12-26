extends Control
## Ask Ông Sử. Answers come only from the approved Codex; unknown questions get an honest "I don't know".

var args: Dictionary = {}
var _log: VBoxContainer
var _scroll: ScrollContainer
var _input: LineEdit
var _send: Button
var _status: Label
var _thinking: RichTextLabel


func _ready() -> void:
	var content := UI.page(self, Loc.t("tutor_title"), str(args.get("back", "menu")))
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 18)
	content.add_child(hb)
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	hb.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	var pic := UI.tex_rect("p_ong_su")
	pic.custom_minimum_size = Vector2(260, 260)
	lv.add_child(pic)
	lv.add_child(UI.label(Loc.t("tutor_name"), 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	_status = UI.label("", 17, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(_status)
	lv.add_child(UI.label(Loc.t("tutor_rules"), 16, Color(UI.INK, 0.65)))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	hb.add_child(right)
	var cp := PanelContainer.new()
	cp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(cp)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cp.add_child(_scroll)
	_log = VBoxContainer.new()
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.add_theme_constant_override("separation", 10)
	_scroll.add_child(_log)
	_say(Loc.t("tutor_hello"), false)
	# suggestions
	var chips := HFlowContainer.new()  # long English titles take a second line
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	right.add_child(chips)
	var ids: Array = []
	for id in Data.codex:
		if Save.has_codex(id):
			ids.append(id)
	ids.shuffle()
	for id in ids.slice(0, 3):
		var title := Loc.pick(Data.codex[id]["title"])
		chips.add_child(UI.button(title, func(): _ask(Loc.t("tutor_what_is") + " " + title + "?"), Vector2(0, 42)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	right.add_child(row)
	_input = LineEdit.new()
	_input.placeholder_text = Loc.t("tutor_placeholder")
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.custom_minimum_size = Vector2(0, 52)
	_input.max_length = 200
	_input.text_submitted.connect(func(t): _ask(t))
	row.add_child(_input)
	_send = UI.button(Loc.t("btn_send"), func(): _ask(_input.text), Vector2(140, 52))
	row.add_child(_send)
	Tutor.answer_ready.connect(_on_answer)
	Tutor.check()
	_update_status()
	var pre := str(args.get("ask", ""))
	if pre != "":
		_ask(Loc.t("tutor_what_is") + " " + pre + "?")


func _exit_tree() -> void:
	if Tutor.answer_ready.is_connected(_on_answer):
		Tutor.answer_ready.disconnect(_on_answer)


func _update_status() -> void:
	_status.text = Loc.t("tutor_online") if Tutor.online else Loc.t("tutor_offline")


func _say(text: String, mine: bool) -> RichTextLabel:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("fbe9b8") if not mine else Color("dbe4f5"), UI.INK, 12, 2, 12))
	var r := UI.rich(("[b]%s[/b]  " % (Loc.t("you") if mine else Loc.t("tutor_name"))) + text, 21)
	r.custom_minimum_size = Vector2(620, 0)
	p.add_child(r)
	_log.add_child(p)
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
	return r


func _ask(q: String) -> void:
	q = q.strip_edges()
	if q == "" or Tutor.busy:
		return
	_input.text = ""
	_say(q, true)
	_thinking = await _say(Loc.t("tutor_thinking"), false)
	Tutor.ask(q)


func _on_answer(res: Dictionary) -> void:
	if _thinking and is_instance_valid(_thinking):
		_thinking.get_parent().queue_free()
	var txt := str(res.get("answer", res.get("text", "")))
	var mode_tag := "AI" if res.get("mode", "offline") == "ai" else Loc.t("tutor_offline_tag")
	var src_txt := ""
	var srcs: Array = res.get("sources", [])
	if not srcs.is_empty():
		var names: Array = []
		for s in srcs:
			if Data.codex.has(s):
				names.append(Loc.pick(Data.codex[s]["title"]))
		if not names.is_empty():
			src_txt = "\n[i]" + Loc.t("source") + ": " + ", ".join(names) + "[/i]"
	_say(txt + src_txt + "\n[color=#888888][font_size=14](" + mode_tag + ")[/font_size][/color]", false)
	_update_status()
