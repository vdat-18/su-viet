extends Control
## Từ điển Sử Việt: Han-Viet and period terms from the episodes. Searchable (diacritics ignored),
## alphabetical, with a plain definition in vi and en and the sentences where the term appears.
## Args: back (scene to return to, default "menu"), term (glossary id to open), q (text to search for).
## Definitions in src/data/glossary.json are AI drafts (check: true) until a teacher reviews them.

const Glossary = preload("res://src/core/glossary.gd")
const CAT_ORDER: Array[String] = ["", "title", "name", "doc", "history", "war", "geo"]
const MAX_EPISODES := 4

var args: Dictionary = {}
var _search: LineEdit
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _detail_scroll: ScrollContainer
var _detail: VBoxContainer
var _count: Label
var _prev: Button
var _next: Button
var _pos: Label
var _chips: Dictionary = {}     # category id ("" = all) -> chip button
var _btns: Dictionary = {}      # term id -> list button
var _order: Array[String] = []  # term ids of the current list, in list order
var _cat := ""
var _cur := ""


func _ready() -> void:
	var back: String = str(args.get("back", "menu"))
	var content := UI.page(self, Loc.t("gl_title"), back)
	content.add_theme_constant_override("separation", 8)
	_build_search(content)
	_build_chips(content)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(400, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_list_scroll.add_child(_list)
	_count = UI.label("", 17, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(_count)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rp.add_child(rv)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(_detail_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	_detail_scroll.add_child(_detail)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	rv.add_child(foot)
	_prev = UI.button("< " + Loc.t("gl_prev"), func(): _step(-1), Vector2(0, 44))
	foot.add_child(_prev)
	_pos = UI.label("", 19, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER, false)
	_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_pos)
	_next = UI.button(Loc.t("gl_next") + " >", func(): _step(1), Vector2(0, 44))
	foot.add_child(_next)
	_cur = str(args.get("term", ""))
	if not Glossary.get_term(_cur).is_empty():
		_cat = ""
	else:
		_cur = ""
	_search.text = str(args.get("q", ""))
	_refresh()
	if not OS.has_feature("mobile"):
		_search.grab_focus.call_deferred()  # a phone would pop its keyboard up at once


func _build_search(content: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	_search = LineEdit.new()
	_search.placeholder_text = Loc.t("gl_search_ph")
	_search.custom_minimum_size = Vector2(0, 58)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_font_size_override("font_size", UI.fs(28))
	_search.add_theme_color_override("font_placeholder_color", Color(UI.INK, 0.55))
	_search.clear_button_enabled = true
	_search.virtual_keyboard_enabled = true
	_search.text_changed.connect(func(_t: String): _refresh())
	row.add_child(_search)
	row.add_child(UI.button(Loc.t("gl_clear"), func():
		_search.text = ""
		_refresh()
		_search.grab_focus(), Vector2(130, 58)))


func _build_chips(content: VBoxContainer) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	content.add_child(flow)
	var grp := ButtonGroup.new()
	var cats := Glossary.categories()
	for k in CAT_ORDER:
		var cat: String = k
		if cat != "" and not cats.has(cat):
			continue
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", UI.fs(19))
		b.text = Loc.t("gl_all") if cat == "" else Loc.pick(cats[cat])
		b.pressed.connect(func():
			Sfx.play("click")
			_cat = cat
			_refresh())
		flow.add_child(b)
		_chips[cat] = b


## Rebuild the list for the current search text and category, keep the open term if it is still listed.
func _refresh() -> void:
	for cat in _chips:
		(_chips[cat] as Button).button_pressed = cat == _cat
	var found := Glossary.search(_search.text, _cat)
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	_btns.clear()
	_order.clear()
	var searching := _search.text.strip_edges() != ""
	var grp := ButtonGroup.new()
	var font_px := UI.fs(22)
	var letter := ""
	for e in found:
		var id := str(e["id"])
		if not searching:
			var ini := Glossary.initial(str(e["vi"]))
			if ini != letter:
				letter = ini
				_list.add_child(UI.label(letter, 24, UI.INDIGO))
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = str(e["vi"])
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", font_px)
		b.pressed.connect(func():
			Sfx.play("click")
			_show(id))
		_list.add_child(b)
		_btns[id] = b
		_order.append(id)
	_count.text = Loc.t("gl_count") % _order.size()
	if _order.is_empty():
		_list.add_child(UI.label(Loc.t("gl_none"), 20, Color(UI.INK, 0.7)))
	_list_scroll.scroll_vertical = 0
	if _order.has(_cur):
		_show(_cur)
	elif not _order.is_empty():
		_show(_order[0])
	else:
		_show_empty()


func _clear_detail() -> void:
	for ch in _detail.get_children():
		_detail.remove_child(ch)
		ch.queue_free()
	_detail_scroll.scroll_vertical = 0


func _update_nav() -> void:
	var i := _order.find(_cur)
	_prev.disabled = i <= 0
	_next.disabled = i < 0 or i >= _order.size() - 1
	_pos.text = "" if i < 0 else "%d/%d" % [i + 1, _order.size()]


func _step(dir: int) -> void:
	var i := _order.find(_cur) + dir
	if i >= 0 and i < _order.size():
		_show(_order[i])


func _show_empty() -> void:
	_clear_detail()
	_cur = ""
	_detail.add_child(UI.label(Loc.t("gl_pick"), 24, Color(UI.INK, 0.7)))
	_update_nav()


func _show(id: String) -> void:
	_clear_detail()
	_cur = id
	var e := Glossary.get_term(id)
	_detail.add_child(UI.label(str(e["vi"]), 36, UI.RED))
	if Loc.lang == "en" or Loc.bilingual:
		_detail.add_child(UI.label(str(e.get("en", "")), 24, Color(UI.INK, 0.75)))
	var cats := Glossary.categories()
	if cats.has(e.get("cat", "")):
		_detail.add_child(UI.label("● " + Loc.pick(cats[e["cat"]]), 18, UI.INDIGO))
	var body := UI.rich(Loc.both(e["def"]), 25)
	body.custom_minimum_size = Vector2(520, 0)
	_detail.add_child(body)
	var occ := Glossary.occurrences(id)
	if not occ.is_empty():
		_detail.add_child(UI.label(Loc.t("gl_where"), 22, UI.INDIGO))
		for i in mini(occ.size(), MAX_EPISODES):
			_add_occurrence(occ[i], id)
		if occ.size() > MAX_EPISODES:
			var names: Array[String] = []
			for i in range(MAX_EPISODES, occ.size()):
				names.append(_ep_label(str(occ[i]["episode"])))
			_detail.add_child(UI.label(Loc.t("gl_more") % [occ.size() - MAX_EPISODES, "; ".join(names)], 18, Color(UI.INK, 0.7)))
	_detail.add_child(UI.button(Loc.t("gl_ask"), func(): Fx.goto("tutor", {"back": "glossary", "ask": str(e["vi"])}), Vector2(300, 50)))
	if e.get("check", false):
		_detail.add_child(UI.label(Loc.t("gl_draft"), 16, Color(UI.INK, 0.6)))
	_update_nav()
	var b: Button = _btns.get(id)
	if b:
		b.button_pressed = true
		_reveal(b)


func _ep_label(ep_id: String) -> String:
	var ep: Dictionary = Data.episode(ep_id)
	return "%s – %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))]


func _add_occurrence(o: Dictionary, id: String) -> void:
	_detail.add_child(UI.label(_ep_label(str(o["episode"])), 19, UI.GREEN))
	var primary: String = str(o["vi"]) if Loc.lang == "vi" else str(o["en"])
	if primary == "":
		primary = str(o["vi"])
	var bb := "[i]“" + (Glossary.highlight(primary, id) if Loc.lang == "vi" or primary == str(o["vi"]) else _plain(primary)) + "”[/i]"
	_detail.add_child(UI.rich(bb, 21))
	if Loc.bilingual:
		var other: String = str(o["en"]) if Loc.lang == "vi" else str(o["vi"])
		if other != "" and other != primary:
			var shown := _plain(other) if Loc.lang == "vi" else Glossary.highlight(other, id)
			var l := UI.rich("[color=#6b5a4a]" + shown + "[/color]", 18)
			_detail.add_child(l)


func _plain(s: String) -> String:
	return s.replace("[", "[lb]")


## Scroll the list so the selected term stays in view (after the containers have been laid out).
func _reveal(b: Button) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(b) and b.is_inside_tree():
		_list_scroll.ensure_control_visible(b)
