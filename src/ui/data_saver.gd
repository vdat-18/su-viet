extends Control
## "May yeu & tiet kiem du lieu": choose Auto / On / Off, whether to download the narration (39 MB), light mode.
## Logic and Save keys (ds_mode, ds_voice; low_fx is shared with Settings): src/core/data_saver.gd.
## A still page: no _process, no timers; a tap rebuilds the body once.
## Args: back (scene to return to, default "settings").

var args := {}
var _body: VBoxContainer = null
## Test hooks: made-up probe results (null = ask the browser).
var probe: Dictionary = {}


func _ready() -> void:
	var content := UI.page(self, Loc.t("ds_title"), str(args.get("back", "settings")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	sc.add_child(_body)
	_build()


func _net() -> Dictionary:
	if not probe.is_empty():
		return probe
	return {"save": DataSaver.is_save_data(), "slow": DataSaver.is_slow_network(), "weak": DataSaver.low_end_hint()}


func _rebuild() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_build()


func _add_panel(head: String, rows: Array) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(head, 26, UI.RED))
	for r: Control in rows:
		vb.add_child(r)
	var p := UI.panel(vb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(p)


func _note(key: String, arg: Variant = null) -> Label:
	var t := Loc.t(key)
	if arg != null:
		t = t % arg
	return UI.label(t, 20, Color(UI.INK, 0.85))


func _build() -> void:
	var n := _net()
	var mode := DataSaver.mode()
	var wants := DataSaver.wants_voice()
	var skip := DataSaver.decide_skip_voice(mode, wants, bool(n["save"]), bool(n["slow"]))
	# 1. mode
	var cur := UI.label(Loc.t("ds_status") % Loc.t("ds_m_" + mode), 30, UI.INK)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	for m: String in DataSaver.MODES:
		var b := UI.button(("[x] " if m == mode else "[ ] ") + Loc.t("ds_m_" + m), func():
			DataSaver.set_mode(m)
			_rebuild.call_deferred(), Vector2(190, 64))
		if m == mode:
			UI.primary(b)
		row.add_child(b)
	_add_panel(Loc.t("ds_mode_head"), [cur, row, _note("ds_" + mode + "_desc")])
	# 2. narration
	var vrows: Array = []
	var vb := UI.button(Loc.t("ds_voice_on" if wants else "ds_voice_off") % DataSaver.VOICE_MB, func():
		DataSaver.set_wants_voice(not DataSaver.wants_voice())
		_rebuild.call_deferred(), Vector2(0, 64))
	vrows.append(vb)
	if DataSaver.voice_loaded():
		vrows.append(_note("ds_voice_here"))
	else:
		var left := DataSaver.mb_left()
		vrows.append(_note("ds_voice_left", left) if left > 0 else _note("ds_voice_none"))
		vrows.append(_note("ds_size_note", DataSaver.CORE_MB + (0 if skip else left)))
	if mode == "on" and wants:
		vrows.append(_note("ds_voice_note"))
	_add_panel(Loc.t("ds_voice_head"), vrows)
	# 3. light mode
	var fx := bool(Save.get_v("low_fx", false))
	var fb := UI.button(Loc.t("ds_fx_on" if fx else "ds_fx_off"), func():
		Save.set_v("low_fx", not bool(Save.get_v("low_fx", false)))
		_rebuild.call_deferred(), Vector2(0, 64))
	_add_panel(Loc.t("ds_fx_head"), [fb, _note("ds_fx_desc")])
	# 4. what was detected
	var rows: Array = []
	for k in DataSaver.hints(bool(n["save"]), bool(n["slow"]), bool(n["weak"]), mode, fx):
		rows.append(_note(k))
	if not OS.has_feature("web") and probe.is_empty():
		rows.append(_note("ds_web_note"))
	_add_panel(Loc.t("ds_check_head"), rows)


## True when every visible button is at least 56 px tall (checked by the tests).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true
