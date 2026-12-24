extends Control

const QuizPanel := preload("res://src/ui/quiz_panel.gd")
const Playtime := preload("res://src/core/playtime.gd")
const Transfer := preload("res://src/core/transfer.gd")
const Access := preload("res://src/core/access.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Diff := preload("res://src/core/difficulty.gd")
const CoopLogic := preload("res://src/core/coop_logic.gd")

var args: Dictionary = {}


func _ready() -> void:
	var content := UI.page(self, Loc.t("settings_title"), str(args.get("back", "menu")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 16)
	sc.add_child(col)
	# one titled card per topic, so the page reads as six small groups instead of one long list
	var vb := _section(col, "set_sec_lang")
	var lr := HBoxContainer.new()
	lr.add_theme_constant_override("separation", 10)
	var ll := UI.label(Loc.t("set_language"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	ll.custom_minimum_size = Vector2(220, 0)
	lr.add_child(ll)
	for l in ["vi", "en"]:
		var b := UI.button(l.to_upper(), func():
			Loc.set_language(l)
			Save.set_v("lang", l)
			Fx.goto("settings", args), Vector2(80, 56))
		b.disabled = Loc.lang == l
		lr.add_child(b)
	vb.add_child(lr)
	vb.add_child(_check(Loc.t("set_bilingual"), "bilingual", func(v): Loc.bilingual = v))
	vb.add_child(_check(Loc.pick({"vi": "Chữ lớn (dễ đọc hơn)", "en": "Large text (easier to read)"}), "big_text",
		func(_v): Fx.goto("settings", args)))
	vb = _section(col, "set_sec_sound")
	vb.add_child(_slider(Loc.t("set_music"), "music", func(): Sfx.refresh_volume()))
	vb.add_child(_slider(Loc.t("set_sfx"), "sfx", func(): pass))
	vb.add_child(_check(Loc.t("set_voice"), "voice"))
	vb.add_child(_check(Loc.t("cfw_set"), "cfw_on"))
	# read quiz questions aloud for children who do not read fast yet (text in src/data/ui/read_aloud.json)
	vb.add_child(_check(QuizPanel.text("set_read_aloud"), "read_aloud"))
	vb = _section(col, "set_sec_play")
	_difficulty_row(vb)  # replaces the old "assist" tick: easy = assist (src/core/difficulty.gd)
	vb.add_child(_check(Loc.t("set_auto_attack"), "auto_attack"))
	vb.add_child(_check(Loc.t("set_touch"), "touch"))
	vb.add_child(UI.button(Keymap.text("km_menu"), func(): Fx.goto("keymap", {"back": "settings"}), Vector2(260, 56)))
	# two-player battle (src/game/coop.gd): needs a keyboard or gamepads, so phones and tablets only get the reason
	if CoopLogic.here_touch_only():
		vb.add_child(UI.label(Loc.t("cp_touch_note"), 18, Color(UI.INK, 0.75)))
	else:
		vb.add_child(_check(Loc.t("cp_set_label"), "coop"))
		vb.add_child(UI.label(Loc.t("cp_set_desc"), 16, Color(UI.INK, 0.7)))
	vb = _section(col, "set_sec_fx")
	vb.add_child(_check(Loc.t("set_shake"), "shake"))
	# low-effects mode: fewer particles, no shake, no ambience (files read it: see docs; strings in transfer.json)
	vb.add_child(_check(Transfer.text("set_low_fx"), "low_fx"))
	vb.add_child(_check(Playtime.text("set_motion"), "motion", Callable(), true))
	vb.add_child(UI.button(Loc.t("ds_btn"), func(): Fx.goto("data_saver", {"back": "settings"}), Vector2(260, 56)))
	# backup first and always visible: losing progress is the one thing a player can't undo
	var bk := _section(col, "set_sec_backup")
	var br := HFlowContainer.new()
	br.add_theme_constant_override("h_separation", 12)
	br.add_theme_constant_override("v_separation", 10)
	bk.add_child(br)
	# progress backup / move by text code (route "transfer")
	br.add_child(UI.button(Transfer.text("set_transfer"), func(): Fx.goto("transfer", {"back": "settings"}), Vector2(260, 56)))
	br.add_child(UI.button(Loc.t("pf_switch_btn"), func(): Fx.goto("profiles", {"back": "settings"}), Vector2(260, 56)))
	# accessibility: text size, dyslexia-friendly text, colour-blind marks, reduce motion
	var acc := VBoxContainer.new()
	var apn := UI.panel(acc)
	apn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(apn)
	Access.build_section(acc)
	acc.add_child(UI.button(Loc.t("ac_btn"), func(): Fx.goto("access_panel", {"back": "settings"}), Vector2(260, 56)))
	# everything below is for adults and tinkerers: folded away so a child sees a short page
	var adv := VBoxContainer.new()
	adv.add_theme_constant_override("separation", 16)
	adv.visible = false
	var adv_btn := UI.button(Loc.t("set_adv_show"), func(): pass, Vector2(0, 56))
	adv_btn.pressed.connect(func():
		adv.visible = not adv.visible
		adv_btn.text = Loc.t("set_adv_hide" if adv.visible else "set_adv_show"))
	col.add_child(adv_btn)
	col.add_child(adv)
	vb = _section(adv, "set_sec_ai")
	vb.add_child(_check(Loc.t("set_ai"), "ai_enabled", func(_v): Tutor.check()))
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 10)
	pr.add_child(UI.label(Loc.t("set_proxy"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var le := LineEdit.new()
	le.text = str(Save.get_v("proxy_url"))
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.text_changed.connect(func(t): Save.set_v("proxy_url", t.strip_edges()))
	pr.add_child(le)
	pr.add_child(UI.button(Loc.t("btn_test"), func():
		Tutor.check()
		await get_tree().create_timer(1.2).timeout
		Fx.main.toast(Loc.t("tutor_online") if Tutor.online else Loc.t("tutor_offline")), Vector2(120, 56)))
	vb.add_child(pr)
	vb = _section(adv, "set_sec_me")
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 10)
	nr.add_child(UI.label(Loc.t("set_nick"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var ne := LineEdit.new()
	ne.text = str(Save.get_v("nickname"))
	ne.placeholder_text = Loc.t("set_nick_hint")
	ne.max_length = 20
	ne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ne.text_changed.connect(func(t): Save.set_v("nickname", t.strip_edges()))
	nr.add_child(ne)
	nr.add_child(UI.label(Loc.t("set_class"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var ce := LineEdit.new()
	ce.text = str(Save.get_v("class_code"))
	ce.placeholder_text = "A1-2026"
	ce.max_length = 12
	ce.custom_minimum_size = Vector2(160, 0)
	ce.text_changed.connect(func(t): Save.set_v("class_code", t.strip_edges()))
	nr.add_child(ce)
	vb.add_child(nr)
	vb.add_child(UI.label(Loc.t("privacy_note"), 16, Color(UI.INK, 0.65)))
	# deleting data lives behind the parent gate, so a child cannot wipe progress (or the time limit) by one tap
	vb.add_child(UI.button(Playtime.text("set_parent"), func(): Fx.goto("parent"), Vector2(260, 56)))
	vb.add_child(UI.button(Loc.t("pv_btn"), func(): Fx.goto("privacy_page", {"back": "settings"}), Vector2(260, 56)))
	# about: version and the content notice, out of the way of the menu
	var ab := _section(col, "set_sec_about")
	ab.add_child(UI.label("Sử Việt  v0.2", 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	ab.add_child(UI.label(Loc.t("draft_notice"), 18, Color(UI.INK, 0.85)))
	if Loc.t("wg_report_url").begins_with("http"):  # set the URL in webguard.json to show it
		ab.add_child(UI.button(Loc.t("wg_report"), func(): OS.shell_open(Loc.t("wg_report_url")), Vector2(260, 56)))


## A titled card; returns the box to put the rows in.
func _section(parent: Control, title_key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var pn := UI.panel(box)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(pn)
	box.add_child(UI.label(Loc.t(title_key), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	return box


func _check(text: String, key: String, extra: Callable = Callable(), def: bool = false) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = bool(Save.get_v(key, def))
	c.add_theme_font_size_override("font_size", UI.fs(22))
	c.toggled.connect(func(v):
		Save.set_v(key, v)
		if extra.is_valid():
			extra.call(v))
	return c


## The 4-way difficulty selector (easy / normal / hard / hero) with a one-line description of the picked one.
func _difficulty_row(box: VBoxContainer) -> void:
	box.add_child(UI.label(Diff.text("dfc_label"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	box.add_child(row)
	var desc := UI.label("", 18, Color(UI.INK, 0.85))
	var btns := {}
	var refresh := func():
		var cur := Diff.current()
		for id in btns:
			(btns[id] as Button).modulate = Color(1.0, 0.9, 0.55) if id == cur else Color.WHITE
		desc.text = Diff.text("dfc_d_" + cur)
	for id in Diff.IDS:
		var did: String = id
		var b := UI.button(Diff.text("dfc_" + did), func():
			Diff.store(did)
			refresh.call(), Vector2(150, 56))
		btns[did] = b
		row.add_child(b)
	box.add_child(desc)
	box.add_child(UI.label(Diff.text("dfc_merit_note"), 16, Color(UI.INK, 0.65)))
	refresh.call()


func _slider(text: String, key: String, extra: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UI.label(text, 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Save.get_v(key, 0.5))
	s.custom_minimum_size = Vector2(320, 56)  # a finger-sized grab area
	s.value_changed.connect(func(v):
		Save.set_v(key, v)
		extra.call())
	h.add_child(s)
	return h
