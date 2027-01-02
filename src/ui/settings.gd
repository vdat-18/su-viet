extends Control
## Settings: a rail of six tabs, one sheet, and the proof print that follows every change
## (docs/ui/13-cai-dat-va-tam-dung.md, section 2a). Rows come from setting_row.gd. Static screen: no _process.
## Args: back (route, default "menu"), tab (one of TABS, default "text"; kept up to date, so a rebuild stays on it),
## _saved (set by this page before a rebuild: the new page shows the seal instead of the entrance).

const ViewPref := preload("res://src/core/view_pref.gd")
const SR := preload("res://src/ui/setting_row.gd")
const QuizPanel := preload("res://src/ui/quiz_panel.gd")
const Playtime := preload("res://src/core/playtime.gd")
const Transfer := preload("res://src/core/transfer.gd")
const Access := preload("res://src/core/access.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Diff := preload("res://src/core/difficulty.gd")
const Learn := preload("res://src/core/learn.gd")
const CoopLogic := preload("res://src/core/coop_logic.gd")

const TABS := [["text", "set_sec_lang", "book"], ["sound", "set_sec_sound", "sound_on"], ["play", "set_sec_play", "play"],
	["see", "acc_title", "lantern"], ["save", "set_sec_backup", "scroll"], ["adult", "set_tab_adult", "gear"]]
const STAGGER := 0.03
const SEAL_WAIT := 0.16  # after a rebuild: let the cover lift before the seal comes down

static var _return := {}  # args to come back to: the pages opened from here return with none

var args: Dictionary = {}
var _tab := ""
var _rail: Control
var _title: Label
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _list: Control  # the rows in their margins, the only child of _scroll
var _proof: PanelContainer
var _rows_tw: Tween


func _ready() -> void:
	args = args.duplicate() if not args.is_empty() else _return
	_return = {}
	var again := bool(args.get("_saved", false))
	args.erase("_saved")
	var tab := str(args.get("tab", ""))
	if not TABS.any(func(t: Array) -> bool: return t[0] == tab):
		tab = TABS[0][0]

	var content := UI.page(self, Loc.t("settings_title"), str(args.get("back", "menu")))
	var body := HBoxContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	content.add_child(body)
	_rail = _build_rail(tab)
	body.add_child(_rail)
	var sheet := _build_sheet()
	body.add_child(sheet)
	_fit()
	resized.connect(_fit)
	_show_tab(tab)

	var btn := find_child("Tab_" + tab, true, false) as Button
	btn.grab_focus.call_deferred()
	if again:
		var tw := create_tween()
		tw.tween_interval(SEAL_WAIT)
		tw.tween_callback(_saved)
	else:
		UI.enter(sheet, "rise")
		for i in mini(8, _rows.get_child_count()):
			UI.enter(_rows.get_child(i), "rise", STAGGER * i)


## Nothing here moves on its own (platform.gd).
func platform_idle() -> bool:
	return true


func _fit() -> void:
	var w := SR.widths(size.x)
	_rail.custom_minimum_size.x = w.x
	_proof.custom_minimum_size.x = w.y


# ---- frame ---------------------------------------------------------------------------------------

func _build_rail(tab: String) -> Control:
	var side := VBoxContainer.new()
	side.name = "Rail"
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", UI.S4)
	var rail := SR.rail(TABS.map(func(t: Array) -> Array: return [t[0], Loc.t(t[1]), t[2]]), tab, _show_tab)
	for b in rail.get_children():
		b.set_meta("tip", "")  # "How to play" is also a help button elsewhere; its hint would be wrong here
	side.add_child(rail)
	if Access.text_scale() < 130:  # largest text: the tabs need the height, the seal says the same
		side.add_child(UI.card(UI.label(Loc.t("ac_saved"), UI.T_CAPTION, UI.INK_SOFT)))  # solid: it lies on the page picture
	return side


func _build_sheet() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.S2)
	var sheet := UI.panel(v)
	sheet.name = "Sheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := SR.title("")
	_title = head.get_child(0)
	v.add_child(head)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", UI.S4)
	v.add_child(h)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	h.add_child(SR.pull(_scroll))
	_proof = SR.proof()
	h.add_child(_proof)
	return sheet


## Only the rows are rebuilt; the rail, the sheet and the proof stay.
func _show_tab(id: String) -> void:
	args["tab"] = id
	if _rows_tw:
		_rows_tw.kill()
	if _list:
		_scroll.remove_child(_list)
		_list.queue_free()
	var first := _tab == ""
	_tab = id
	for t: Array in TABS:
		if t[0] == id:
			_title.text = Loc.t(t[1])
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", SR.ROW_GAP)
	call("_tab_" + id)
	_scroll.scroll_vertical = 0
	_list = SR.inset(_rows)
	_scroll.add_child(_list)
	if not first and not Access.reduce_motion():
		_rows.modulate.a = 0.0
		_rows_tw = _rows.create_tween()
		_rows_tw.tween_property(_rows, "modulate:a", 1.0, 0.12)


## Every change ends here.
func _saved() -> void:
	if is_instance_valid(_proof) and _proof.is_inside_tree():
		SR.proof_saved(_proof)


## For changes that need a new page (language, letter size and spacing, contrast).
func _again(rebuild: Callable) -> void:
	args["_saved"] = true
	rebuild.call()


# ---- tabs ----------------------------------------------------------------------------------------

func _tab_text() -> void:
	_rows.add_child(SR.choice(Loc.t("set_language"), [["vi", "VI"], ["en", "EN"]], Loc.lang, func(l: String):
		Loc.set_language(l)
		Save.set_v("lang", l)
		_again(func(): Fx.goto("settings", args)), "Language"))
	_play_mode()
	_switch(Loc.t("set_bilingual"), "bilingual", false, func(v: bool): Loc.bilingual = v)
	var cur := Access.text_scale()
	_rows.add_child(SR.choice(Loc.t("acc_text_size"), Access.SCALES.map(func(s: int) -> Array: return [s, Loc.t("acc_size_%d" % s)]),
		115 if cur == Access.LEGACY_BIG else cur, func(s: int):
			Save.set_v("text_scale", s)
			Save.set_v("big_text", false)
			_again(Access.apply), "TextSize"))
	_switch(Loc.t("acc_dyslexia"), "dyslexia", false, func(_v: bool): _again(Access.apply))


## Just play, or play and learn (src/core/learn.gd). In a class it is fixed: the row says so and has no choices.
func _play_mode() -> void:
	if Learn.locked(args):
		var fixed := UI.label("%s: %s" % [Loc.t("learn_set"), Loc.t("learn_study")], UI.T_BODY)
		fixed.name = "PlayModeFixed"
		_rows.add_child(fixed)
		_rows.add_child(SR.note(Loc.t("learn_locked")))
		return
	var words := func(on: bool) -> String:
		return "%s.\n%s" % [Loc.t("learn_study_d" if on else "learn_play_d"), Loc.t("learn_set_note")]
	var about := SR.note(words.call(Learn.on(args)))
	about.name = "PlayModeAbout"
	_rows.add_child(SR.choice(Loc.t("learn_set"), [[false, Loc.t("learn_play")], [true, Loc.t("learn_study")]], Learn.on(args), func(on: bool):
		Learn.set_on(on)
		about.text = words.call(on)
		_saved(), "PlayMode"))
	_rows.add_child(about)


func _tab_sound() -> void:
	_rows.add_child(SR.slider(Loc.t("set_music"), "music", func():
		Sfx.refresh_volume()
		SR.proof_refresh(_proof)))
	_rows.add_child(SR.slider(Loc.t("set_sfx"), "sfx", func(): SR.proof_refresh(_proof), "good"))
	for r in _rows.get_children():
		_seal_on_release(r.get_meta("slider"))
	_switch(Loc.t("set_voice"), "voice")
	# for children who do not read fast yet (text in src/data/ui/read_aloud.json)
	_switch(QuizPanel.text("set_read_aloud"), "read_aloud")


## The bars follow a drag live; the seal waits until the player lets go. Key steps are saved one by one.
func _seal_on_release(s: HSlider) -> void:
	var st := {"drag": false}
	s.drag_started.connect(func(): st.drag = true)
	s.drag_ended.connect(func(changed: bool):
		st.drag = false
		if changed:
			_saved())
	s.value_changed.connect(func(_v: float):
		if not st.drag:
			_saved())


func _tab_play() -> void:
	var about := SR.note(Diff.text("dfc_d_" + Diff.current()))
	about.add_theme_color_override("font_color", UI.INK)
	about.name = "DifficultyAbout"
	var level := SR.choice(Diff.text("dfc_label"), Diff.IDS.map(func(id: String) -> Array: return [id, Diff.text("dfc_" + id)]),
		Diff.current(), func(id: String):
			Diff.store(id)  # easy also sets the old "assist" flag (src/core/difficulty.gd)
			about.text = Diff.text("dfc_d_" + id)
			_saved(), "Difficulty")
	_rows.add_child(SR.noted(level, [about, SR.note(Diff.text("dfc_merit_note"))]))
	_switch(Loc.t("set_auto_attack"), "auto_attack")
	_switch(Loc.t("set_touch"), "touch")
	_switch(Loc.t("cfw_set"), "cfw_on")
	_link(Keymap.text("km_menu"), "keymap")
	# last, because its text is long. Two-player battle (src/game/coop.gd): needs a keyboard or gamepads, so phones and tablets only get the reason
	if CoopLogic.here_touch_only():
		_rows.add_child(UI.well(UI.label(Loc.t("cp_touch_note"), UI.T_CAPTION, UI.INK_SOFT)))
	else:
		var two := _switch(Loc.t("cp_set_label"), "coop")
		_rows.remove_child(two)
		_rows.add_child(SR.noted(two, [SR.note(Loc.t("cp_set_desc"))]))


func _tab_see() -> void:
	_switch(Loc.t("acc_contrast"), "high_contrast", false, func(_v: bool): _again(Access.apply))
	_switch(Loc.t("acc_marks"), "cb_marks", true)  # the proof beside it is the legend
	var calm := SR.switch(Loc.t("acc_reduce_motion"), bool(Save.get_v("reduce_motion", false)), Callable())
	calm.name = "Set_reduce_motion"
	_rows.add_child(calm)
	var shake := _switch(Loc.t("set_shake"), "shake")
	# fewer particles, no shake, no ambience (strings in transfer.json)
	var deep := SR.switch(Loc.t("set_battle_3d"), ViewPref.on(), func(v: bool):
		Save.set_v(ViewPref.KEY, v)
		_saved())
	deep.name = "Set_" + ViewPref.KEY
	_rows.add_child(deep)
	var light := _switch(Transfer.text("set_low_fx"), "low_fx")
	light.toggled.connect(func(_v: bool): deep.set_pressed_no_signal(ViewPref.on()))  # light mode alone means 2D
	var motion := _switch(Playtime.text("set_motion"), "motion", true)
	calm.toggled.connect(func(v: bool):
		Access.set_reduce_motion(v)  # also switches these two, or gives the player's own choice back
		shake.set_pressed_no_signal(bool(Save.get_v("shake", true)))
		motion.set_pressed_no_signal(bool(Save.get_v("motion", true)))
		_saved())
	_link(Loc.t("ac_btn"), "access_panel")
	_link(Loc.t("ds_btn"), "data_saver")


func _tab_save() -> void:
	_link(Transfer.text("set_transfer"), "transfer")
	_link(Loc.t("pf_switch_btn"), "profiles")
	# deleting data lives behind the parent gate, so a child cannot wipe progress (or the time limit) by one tap
	_link(Playtime.text("set_parent"), "parent")
	_link(Loc.t("pv_btn"), "privacy_page")
	var ab := VBoxContainer.new()
	ab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ab.add_theme_constant_override("separation", UI.S2)
	ab.add_child(UI.label("Sử Việt  v0.2", UI.T_BODY))
	ab.add_child(UI.label(Loc.t("draft_notice"), UI.T_CAPTION))
	if Loc.t("wg_report_url").begins_with("http"):  # set the URL in webguard.json to show it
		ab.add_child(SR.link(Loc.t("wg_report"), func(): OS.shell_open(Loc.t("wg_report_url"))))
	_rows.add_child(UI.well(ab))


func _tab_adult() -> void:
	_switch(Loc.t("set_ai"), "ai_enabled", false, func(_v: bool): Tutor.check())
	var proxy := _field(Loc.t("set_proxy"), "proxy_url")
	var test := UI.button(Loc.t("btn_test"), func():
		Tutor.check()
		await get_tree().create_timer(1.2).timeout
		Fx.main.toast(Loc.t("tutor_online") if Tutor.online else Loc.t("tutor_offline")), Vector2(96, 56))
	test.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	proxy.add_child(test)
	var address: LineEdit = proxy.get_node("Field_proxy_url")  # the arrows would jump past it to the button
	test.focus_neighbor_left = test.get_path_to(address)
	address.focus_neighbor_right = address.get_path_to(test)
	_field(Loc.t("set_nick"), "nickname", Loc.t("set_nick_hint"), 20)
	_field(Loc.t("set_class"), "class_code", "A1-2026", 12)
	_rows.add_child(SR.note(Loc.t("privacy_note")))


# ---- rows ----------------------------------------------------------------------------------------

## A saved on / off setting. `extra` runs after saving.
func _switch(text: String, key: String, def := false, extra := Callable()) -> CheckButton:
	var c := SR.switch(text, bool(Save.get_v(key, def)), func(v: bool):
		Save.set_v(key, v)
		if extra.is_valid():
			extra.call(v)
		_saved())
	c.name = "Set_" + key
	_rows.add_child(c)
	return c


## Opens another page; its Back button returns to this tab.
func _link(text: String, route: String) -> void:
	var b := SR.link(text, func():
		_return = args.duplicate()
		Fx.goto(route, {"back": "settings"}))
	b.name = "Link_" + route
	_rows.add_child(b)


## Label and text field. Saved while typing; the seal comes when the player is done.
func _field(text: String, key: String, hint := "", max_len := 0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size.y = SR.ROW_H
	h.add_theme_constant_override("separation", UI.S3)
	var l := SR.name_label(text)
	l.custom_minimum_size.x = 160
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var e := LineEdit.new()
	e.name = "Field_" + key
	e.text = str(Save.get_v(key))
	e.placeholder_text = hint
	e.max_length = max_len
	e.custom_minimum_size.y = UI.MIN_TOUCH
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(e)
	var st := {"changed": false}
	var done := func():
		if st.changed:
			st.changed = false
			_saved()
	e.text_changed.connect(func(t: String):
		Save.set_v(key, t.strip_edges())
		st.changed = true)
	e.text_submitted.connect(func(_t: String): done.call())
	e.focus_exited.connect(done)
	_rows.add_child(h)
	return h
