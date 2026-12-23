extends Control
## Parent area: daily play-time limit, learning summary, parent PIN, delete all data. Everything stays on this device.
## Gate: the parent PIN if one is set, otherwise a sum for grown-ups. A light gate, not real security.

const Playtime := preload("res://src/core/playtime.gd")
const Profiles := preload("res://src/core/profiles.gd")
const LIMITS := [0, 15, 30, 45, 60, 90, 120]

var args: Dictionary = {}


func _ready() -> void:
	var content := UI.page(self, Playtime.text("pa_title"), "settings")
	# the dev flag only works in debug runs, so a public build can never skip the gate
	if bool(args.get("ok", false)) or (OS.is_debug_build() and OS.get_cmdline_user_args().has("--parent-test")):
		_dashboard(content)
	else:
		_gate(content)


func _gate(content: VBoxContainer) -> void:
	var c := CenterContainer.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(460, 0)
	c.add_child(UI.panel(vb))
	var pin := str(Save.get_v("parent_pin", ""))
	var sum := [0, 0]
	var question := UI.label("", 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(question)
	var le := LineEdit.new()
	le.secret = pin != ""
	le.max_length = 8
	le.custom_minimum_size = Vector2(0, 52)
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var ask := func():
		if pin != "":
			question.text = Playtime.text("pa_gate_pin")
			return
		sum[0] = randi_range(13, 29)
		sum[1] = randi_range(6, 9)
		question.text = "%s\n%d × %d = ?" % [Playtime.text("pa_gate_math"), sum[0], sum[1]]
	ask.call()
	vb.add_child(le)
	var msg := UI.label("", 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(msg)
	var go := func():
		if le.text.strip_edges() == (pin if pin != "" else str(sum[0] * sum[1])):
			Fx.goto("parent", {"ok": true})
			return
		msg.text = Playtime.text("pa_wrong")
		le.text = ""
		ask.call()
	le.text_submitted.connect(func(_t): go.call())
	vb.add_child(UI.button(Playtime.text("pa_open"), go))


func _dashboard(content: VBoxContainer) -> void:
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
	_time_section(vb)
	_progress_section(vb)
	_pin_section(vb)
	_data_section(vb)


func _head(vb: VBoxContainer, key: String) -> void:
	vb.add_child(UI.label(Playtime.text(key), 26, UI.INDIGO))


func _time_section(vb: VBoxContainer) -> void:
	_head(vb, "pa_time_head")
	vb.add_child(UI.label("%s: %d %s" % [Playtime.text("pa_today"), int(Playtime.today_seconds() / 60.0), Playtime.text("pa_minutes")], 20))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	hb.add_child(UI.label(Playtime.text("pa_limit"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(240, 48)
	for m in LIMITS:
		ob.add_item(Playtime.text("pa_limit_off") if m == 0 else "%d %s" % [m, Playtime.text("pa_minutes")])
	ob.selected = maxi(LIMITS.find(int(Save.get_v("pt_limit", 0))), 0)
	ob.item_selected.connect(func(i):
		Save.set_v("pt_limit", LIMITS[i])
		Save.save())
	hb.add_child(ob)
	vb.add_child(UI.label(Playtime.text("pa_limit_note"), 17, Color(UI.INK, 0.7)))


func _progress_section(vb: VBoxContainer) -> void:
	_head(vb, "pa_progress_head")
	var quiz: Dictionary = Save.get_v("quiz", {})
	var right := 0
	var total := 0
	var weak := PackedStringArray()
	for ep in Data.episodes:
		var q: Dictionary = quiz.get(ep["id"], {"right": 0, "wrong": 0})
		var n := int(q["right"]) + int(q["wrong"])
		if n >= 2 and float(q["right"]) / float(n) < 0.6:
			weak.append(Loc.pick(ep.get("title", "")))
	for k in quiz:
		right += int(quiz[k]["right"])
		total += int(quiz[k]["right"]) + int(quiz[k]["wrong"])
	var stars := 0
	for v in (Save.get_v("stars", {}) as Dictionary).values():
		stars += int(v)
	for row in [
		["pa_episodes", "%d / %d" % [(Save.get_v("done", {}) as Dictionary).size(), Data.episodes.size()]],
		["pa_stars", str(stars)],
		["pa_codex", "%d / %d" % [(Save.get_v("codex", []) as Array).size(), Data.codex.size()]],
		["pa_quiz", "%d / %d (%d%%)" % [right, total, roundi(100.0 * right / total)] if total > 0 else "-"],
		["pa_battle_time", "%d %s" % [int(float(Save.get_v("play_seconds", 0.0)) / 60.0), Playtime.text("pa_minutes")]],
	]:
		vb.add_child(UI.label("%s: %s" % [Playtime.text(row[0]), row[1]], 20))
	if not weak.is_empty():
		vb.add_child(UI.label("%s: %s" % [Playtime.text("pa_practise"), ", ".join(weak)], 20, UI.RED))


func _pin_section(vb: VBoxContainer) -> void:
	_head(vb, "pa_pin_head")
	vb.add_child(UI.label(Playtime.text("pa_pin_note"), 17, Color(UI.INK, 0.7)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var le := LineEdit.new()
	le.secret = true
	le.max_length = 8
	le.custom_minimum_size = Vector2(200, 48)
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	hb.add_child(le)
	var msg := UI.label("", 18, UI.GREEN)
	var store := func(pin: String, key: String):
		Save.set_v("parent_pin", pin)
		Save.save()
		le.text = ""
		msg.text = Playtime.text(key)
		msg.add_theme_color_override("font_color", UI.GREEN)
	var set_pin := func():
		var p := le.text.strip_edges()
		if p.length() < 4 or not p.is_valid_int() or p[0] == "-" or p[0] == "+":
			msg.text = Playtime.text("pa_pin_bad")
			msg.add_theme_color_override("font_color", UI.RED)
			return
		store.call(p, "pa_pin_saved")
	le.text_submitted.connect(func(_t): set_pin.call())
	hb.add_child(UI.button(Playtime.text("pa_pin_set"), set_pin, Vector2(160, 48)))
	hb.add_child(UI.button(Playtime.text("pa_pin_remove"), func(): store.call("", "pa_pin_removed"), Vector2(160, 48)))
	vb.add_child(msg)


# ---- delete all data: first button only reveals the warning, the second one deletes

func _data_section(vb: VBoxContainer) -> void:
	_head(vb, "pa_data_head")
	vb.add_child(UI.label(Playtime.text("pa_data_note"), 18))
	var confirm := VBoxContainer.new()
	confirm.add_theme_constant_override("separation", 10)
	confirm.visible = false
	var ask := UI.button(Playtime.text("pa_delete"), func(): confirm.visible = true, Vector2(320, 48))
	ask.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(ask)
	vb.add_child(confirm)
	confirm.add_child(UI.label(Playtime.text("pa_delete_warn"), 20, UI.RED))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	confirm.add_child(hb)
	hb.add_child(UI.button(Playtime.text("pa_delete_no"), func(): confirm.visible = false, Vector2(200, 48)))
	hb.add_child(UI.primary(UI.button(Playtime.text("pa_delete_yes"), _delete_all, Vector2(320, 48))))
	if Profiles.count() > 1:  # the default action only touches the pupil playing now; "all" needs its own two steps
		confirm.add_child(UI.label(Loc.t("ss_delete_mine"), 18))
		var all_confirm := VBoxContainer.new()
		all_confirm.add_theme_constant_override("separation", 10)
		all_confirm.visible = false
		var all_ask := UI.button(Loc.t("ss_delete_all_pupils"), func(): all_confirm.visible = true, Vector2(420, 56))
		all_ask.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		confirm.add_child(all_ask)
		confirm.add_child(all_confirm)
		all_confirm.add_child(UI.label(Loc.t("ss_delete_all_warn"), 20, UI.RED))
		all_confirm.add_child(UI.button(Loc.t("ss_delete_all_yes"), _delete_all_pupils, Vector2(420, 56)))


## Removes the save of the pupil playing now and the reports the game wrote. Other pupils keep their data.
func _delete_all() -> void:
	if Profiles.count() > 1:
		Profiles.delete_active_data()
	else:
		Profiles.delete_everything()  # a single pupil: same as before, everything in user://
	_after_delete()


## Several pupils: a separate action that removes everyone, and Save is left on a valid new file.
func _delete_all_pupils() -> void:
	Profiles.delete_everything()
	_after_delete()


func _after_delete() -> void:
	Loc.bilingual = bool(Save.get_v("bilingual", true))
	Loc.set_language(str(Save.get_v("lang", "vi")))
	Sfx.refresh_volume()
	Fx.main.toast(Playtime.text("pa_deleted"))
	Fx.goto("menu")
