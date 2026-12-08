extends Control
## Phiếu bài tập: the teacher / parent picks episodes and sections, the game writes a print-friendly
## A4 HTML worksheet (+ a .txt fallback). Generation lives in src/core/worksheet_gen.gd.
## Args: back (scene to return to, default "menu").

const WG := preload("res://src/core/worksheet_gen.gd")

var args: Dictionary = {}
var _checks: Dictionary = {}    # episode id -> CheckBox
var _secs: Dictionary = {}      # section id -> CheckBox
var _nq: SpinBox
var _lang := "vi"
var _lang_btns: Dictionary = {}
var _status: Label


func _ready() -> void:
	var content := UI.page(self, Loc.t("ws_title"), str(args.get("back", "menu")), args.get("back_args", {}))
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
	var cmd := OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
	if cmd.has("--worksheet-test"):
		_selftest()


func _check(text: String, on: bool) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = on
	cb.add_theme_font_size_override("font_size", UI.fs(19))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		cb.add_theme_color_override(k, UI.INK)
	cb.add_theme_stylebox_override("normal", UI.box(UI.PAPER, Color(UI.INK, 0.35), 10, 2, 10))
	cb.add_theme_stylebox_override("hover", UI.box(Color("f7e7b5"), UI.RED, 10, 2, 10))
	cb.add_theme_stylebox_override("pressed", UI.box(Color("f3d27a"), UI.INK, 10, 3, 10))
	cb.add_theme_stylebox_override("hover_pressed", UI.box(Color("f3d27a"), UI.RED, 10, 3, 10))
	return cb


func _build(vb: VBoxContainer) -> void:
	# options first, the long episode list below
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vb.add_child(top)
	top.add_child(UI.button(Loc.t("ws_make"), _make, Vector2(280, 58)))
	_status = UI.label("", 18, UI.GREEN)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_status)

	vb.add_child(UI.label(Loc.t("ws_sections"), 24, UI.INDIGO))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 6)
	vb.add_child(row)
	for s in WG.SECTIONS:
		var cb := _check(Loc.t("ws_sec_" + s), true)
		_secs[s] = cb
		row.add_child(cb)

	var opt := HBoxContainer.new()
	opt.add_theme_constant_override("separation", 12)
	vb.add_child(opt)
	var nql := UI.label(Loc.t("ws_nq"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	nql.custom_minimum_size = Vector2(150, 0)
	opt.add_child(nql)
	_nq = SpinBox.new()
	_nq.min_value = 1
	_nq.max_value = 20
	_nq.value = 8
	opt.add_child(_nq)
	var lgl := UI.label(Loc.t("ws_lang"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	lgl.custom_minimum_size = Vector2(110, 0)
	opt.add_child(lgl)
	for l in ["vi", "en", "both"]:
		var b := UI.button(Loc.t("ws_lang_" + l), _set_lang.bind(l), Vector2(150, 44))
		_lang_btns[l] = b
		opt.add_child(b)
	_set_lang(_lang)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	var t := UI.label(Loc.t("ws_pick_eps"), 24, UI.INDIGO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UI.button(Loc.t("ws_all"), func(): _set_all(true), Vector2(150, 44)))
	head.add_child(UI.button(Loc.t("ws_none"), func(): _set_all(false), Vector2(150, 44)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	for ep in Data.episodes:
		var cb := _check("%s  -  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], false)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_checks[str(ep["id"])] = cb
		grid.add_child(cb)


func _set_lang(l: String) -> void:
	_lang = l
	for k in _lang_btns:
		(_lang_btns[k] as Button).disabled = k == l


func _set_all(on: bool) -> void:
	for id in _checks:
		(_checks[id] as CheckBox).button_pressed = on


func _opts() -> Dictionary:
	var secs: Array = []
	for s in WG.SECTIONS:
		if (_secs[s] as CheckBox).button_pressed:
			secs.append(s)
	return {"lang": _lang, "nq": int(_nq.value), "secs": secs}


func _ids() -> Array:
	var ids: Array = []
	for id in _checks:
		if (_checks[id] as CheckBox).button_pressed:
			ids.append(id)
	return ids


func _make() -> void:
	var ids := _ids()
	if ids.is_empty():
		_status.text = Loc.t("ws_need_ep")
		_status.add_theme_color_override("font_color", UI.RED)
		return
	var o := _opts()
	var msg := WG.deliver("worksheet.html", WG.html(ids, o), "text/html")
	msg += "\n" + WG.deliver("worksheet.txt", WG.text(ids, o), "text/plain")
	_status.text = Loc.t("ws_done") + "\n" + msg
	_status.add_theme_color_override("font_color", UI.GREEN)


## dev: generate for two episodes and check the output (run with --worksheet-test after --)
func _selftest() -> void:
	var ids: Array = [str(Data.episodes[0]["id"]), str(Data.episodes[1]["id"])]
	var bad := PackedStringArray()
	for lang in ["vi", "en", "both"]:
		var h := WG.html(ids, {"lang": lang, "nq": 4})
		var t := WG.text(ids, {"lang": lang, "nq": 4})
		for need in ["id=\"summary\"", "id=\"people\"", "id=\"terms\"", "id=\"quiz\"", "id=\"order\"", "id=\"key\"", "@media print", "charset=\"utf-8\"", "<footer>", "CC BY 4.0"]:
			if not h.contains(need):
				bad.append("%s html missing %s" % [lang, need])
		if h.contains("http://") or h.contains("https://"):
			bad.append(lang + " html has external url")
		if h.count("<div class=\"q\">") != 4:
			bad.append(lang + " quiz count " + str(h.count("<div class=\"q\">")))
		if not t.contains("====="):
			bad.append(lang + " txt has no key")
	var eps := WG._episodes(ids)
	var items := WG.order_items(eps)
	var ans := WG.order_answer(items, eps)
	if items.size() != 2 or ans.split(", ").size() != 2:
		bad.append("order answer " + ans)
	var h2 := WG.html(ids, {"secs": ["quiz"]})
	if h2.contains("id=\"key\"") or h2.contains("id=\"summary\""):
		bad.append("section filter")
	print("WORKSHEET TEST ", "OK  len=%d order=%s terms=%d" % [WG.html(ids).length(), ans, WG.pick_terms(eps).size()] if bad.is_empty() else "FAIL " + "; ".join(bad))
	print(_deliver_test(ids))


func _deliver_test(ids: Array) -> String:
	return WG.deliver("worksheet.html", WG.html(ids, {"lang": "both"}), "text/html")
