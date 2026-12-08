extends Control
## Sử Ký: the illustrated codex. Every card carries a trust label (true / legend / fiction) and a source.
## Browse by episode (timeline order), filter by trust label, and step through unlocked cards.
## Optional args: back (scene to return to), episode (episode id), kind ("true" | "legend" | "fiction"), card (card id).

const KINDS: Array[String] = ["all", "true", "legend", "fiction"]
const KIND_COLORS := {"true": Color("3f6b3a"), "legend": Color("a8761a"), "fiction": Color("2b3a67")}

var args: Dictionary = {}
var _detail: VBoxContainer
var _list: VBoxContainer
var _filter := "all"            # episode id, or "all" for every episode
var _kind := "all"              # trust-label filter
var _cur := ""                  # card shown in the detail panel
var _order: Array[String] = []  # unlocked cards of the current filtered list, in list order
var _card_btns: Dictionary = {} # card id -> list button
var _chips: Dictionary = {}     # kind -> chip button
var _ep_opt: OptionButton
var _ep_prev: Button
var _ep_next: Button
var _card_prev: Button
var _card_next: Button
var _card_pos: Label
var _list_scroll: ScrollContainer
var _detail_scroll: ScrollContainer


func _ready() -> void:
	var back: String = str(args.get("back", "timeline"))
	var content := UI.page(self, Loc.t("codex_title"), back)
	content.add_theme_constant_override("separation", 8)
	_filter = str(args.get("episode", "all"))
	if not Data.episode_by_id.has(_filter):
		_filter = "all"
	_kind = str(args.get("kind", "all"))
	if not KINDS.has(_kind):
		_kind = "all"
	_cur = str(args.get("card", ""))
	_build_episode_nav(content)
	_build_chips(content)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(430, 0)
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
	# Total progress sits inside the list panel, clear of the page title and the background art.
	var info := UI.label("%d/%d  %s" % [(Save.get_v("codex") as Array).size(), Data.codex.size(), Loc.t("codex_hint")], 17, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(info)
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
	_card_prev = UI.button("< " + Loc.pick({"vi": "Thẻ trước", "en": "Previous card"}), func(): _step_card(-1), Vector2(0, 44))
	foot.add_child(_card_prev)
	_card_pos = UI.label("", 19, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER, false)
	_card_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_card_pos)
	_card_next = UI.button(Loc.pick({"vi": "Thẻ sau", "en": "Next card"}) + " >", func(): _step_card(1), Vector2(0, 44))
	foot.add_child(_card_next)
	_refresh()


## Scaled font size: goes through UI.label so the "large text" option is honoured.
func _fs(size: int) -> int:
	var l := UI.label("", size)
	var s := l.get_theme_font_size("font_size")
	l.free()
	return s


func _ep_index() -> int:
	for i in Data.episodes.size():
		if Data.episodes[i]["id"] == _filter:
			return i
	return -1


## Cards of one episode that match the trust-label filter.
func _cards_of(ep: Dictionary, kind: String) -> Array:
	return (ep.get("codex", []) as Array).filter(func(c): return kind == "all" or str(c.get("kind", "true")) == kind)


## [unlocked, total] for the current episode selection and one trust label.
func _count(kind: String) -> Array[int]:
	var have := 0
	var total := 0
	for ep in Data.episodes:
		if _filter != "all" and ep["id"] != _filter:
			continue
		for c in _cards_of(ep, kind):
			total += 1
			if Save.has_codex(c["id"]):
				have += 1
	return [have, total]


func _build_episode_nav(content: VBoxContainer) -> void:
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	content.add_child(nav)
	_ep_prev = UI.button("< " + Loc.pick({"vi": "Tập trước", "en": "Earlier"}), func(): _set_episode(_ep_index() - 1), Vector2(0, 46))
	_ep_prev.tooltip_text = Loc.pick({"vi": "Tập trước trên dòng thời gian", "en": "Previous episode on the timeline"})
	nav.add_child(_ep_prev)
	_ep_opt = OptionButton.new()
	_ep_opt.fit_to_longest_item = false
	_ep_opt.clip_text = true
	_ep_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ep_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ep_opt.custom_minimum_size = Vector2(320, 46)
	_ep_opt.add_theme_font_size_override("font_size", _fs(21))
	var all_have := 0
	for id in Data.codex:
		if Save.has_codex(id):
			all_have += 1
	_ep_opt.add_item("%s   %d/%d" % [Loc.pick({"vi": "Tất cả các tập", "en": "All episodes"}), all_have, Data.codex.size()])
	for ep in Data.episodes:
		var cards: Array = ep.get("codex", [])
		var have: int = cards.filter(func(c): return Save.has_codex(c["id"])).size()
		_ep_opt.add_item("%s – %s   %d/%d" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", "")), have, cards.size()])
	var pm := _ep_opt.get_popup()
	pm.max_size = Vector2i(1100, 470)
	pm.add_theme_font_size_override("font_size", _fs(20))
	pm.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.INK, 10, 3, 10))
	pm.add_theme_stylebox_override("hover", UI.box(Color("f0d890"), UI.RED, 8, 2, 8))
	pm.add_theme_color_override("font_color", UI.INK)
	pm.add_theme_color_override("font_hover_color", UI.RED)
	_ep_opt.item_selected.connect(func(i: int):
		Sfx.play("click")
		_set_episode(i - 1))
	nav.add_child(_ep_opt)
	_ep_next = UI.button(Loc.pick({"vi": "Tập sau", "en": "Later"}) + " >", func(): _set_episode(_ep_index() + 1), Vector2(0, 46))
	_ep_next.tooltip_text = Loc.pick({"vi": "Tập sau trên dòng thời gian", "en": "Next episode on the timeline"})
	nav.add_child(_ep_next)


func _build_chips(content: VBoxContainer) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	content.add_child(flow)
	var grp := ButtonGroup.new()
	for k in KINDS:
		var kind: String = k
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", _fs(19))
		if KIND_COLORS.has(kind):
			b.add_theme_color_override("font_color", KIND_COLORS[kind])
		b.pressed.connect(func():
			Sfx.play("click")
			_set_kind(kind))
		flow.add_child(b)
		_chips[kind] = b


func _set_episode(idx: int) -> void:
	idx = clampi(idx, -1, Data.episodes.size() - 1)
	_filter = "all" if idx < 0 else str(Data.episodes[idx]["id"])
	_refresh()


func _set_kind(kind: String) -> void:
	_kind = kind
	_refresh()


## Sync the navigation widgets with the current state, then rebuild the list and the detail panel.
func _refresh() -> void:
	var idx := _ep_index()
	_ep_opt.select(idx + 1)
	_ep_prev.disabled = idx < 0
	_ep_next.disabled = idx >= Data.episodes.size() - 1
	for k in KINDS:
		var b: Button = _chips[k]
		var n := _count(k)
		var txt := Loc.pick({"vi": "Tất cả", "en": "All"}) if k == "all" else "● " + Loc.t("kind_" + k)
		b.text = "%s  %d/%d" % [txt, n[0], n[1]]
		b.button_pressed = k == _kind
	_fill()
	_list_scroll.scroll_vertical = 0
	if _order.has(_cur):
		_show(_cur)
	elif not _order.is_empty():
		_show(_order[0])
	else:
		_show_empty(_card_btns.is_empty() and _kind != "all")


func _fill() -> void:
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	_card_btns.clear()
	_order.clear()
	var grp := ButtonGroup.new()
	var font_px := _fs(22)
	for ep in Data.episodes:
		if _filter != "all" and ep["id"] != _filter:
			continue
		var cards := _cards_of(ep, _kind)
		if cards.is_empty():
			continue
		_list.add_child(UI.label(Loc.pick(ep.get("year", "")) + " - " + Loc.pick(ep.get("title", "")), 18, UI.INDIGO))
		for c in cards:
			var have := Save.has_codex(c["id"])
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.text = Loc.pick(c["title"]) if have else "???"
			b.disabled = not have
			b.toggle_mode = true
			b.button_group = grp
			b.custom_minimum_size = Vector2(0, 44)
			b.add_theme_font_size_override("font_size", font_px)
			var cid: String = c["id"]
			b.pressed.connect(func():
				Sfx.play("click")
				_show(cid))
			_list.add_child(b)
			_card_btns[cid] = b
			if have:
				_order.append(cid)
	if _card_btns.is_empty():
		_list.add_child(UI.label(Loc.pick({"vi": "Không có thẻ loại này.", "en": "No cards of this kind."}), 20, Color(UI.INK, 0.7)))


func _clear_detail() -> void:
	for ch in _detail.get_children():
		_detail.remove_child(ch)
		ch.queue_free()
	_detail_scroll.scroll_vertical = 0


func _update_card_nav() -> void:
	var i := _order.find(_cur)
	_card_prev.disabled = i <= 0
	_card_next.disabled = i < 0 or i >= _order.size() - 1
	_card_pos.text = "" if i < 0 else "%d/%d" % [i + 1, _order.size()]


func _step_card(dir: int) -> void:
	var i := _order.find(_cur) + dir
	if i >= 0 and i < _order.size():
		_show(_order[i])


func _show_empty(no_such_kind: bool) -> void:
	_clear_detail()
	_cur = ""
	var msg := Loc.pick({"vi": "Tập này không có thẻ thuộc loại đã chọn.", "en": "This episode has no cards of the selected kind."}) if no_such_kind else Loc.t("codex_empty")
	_detail.add_child(UI.label(msg, 24, Color(UI.INK, 0.7)))
	_update_card_nav()


func _show(id: String) -> void:
	_clear_detail()
	_cur = id
	var c: Dictionary = Data.codex[id]
	_detail.add_child(UI.label(Loc.pick(c["title"]), 34, UI.RED))
	if Loc.bilingual:
		_detail.add_child(UI.label(Loc.pick(c["title"], Loc.other()), 22, Color(UI.INK, 0.65)))
	var badge := UI.rich(UI.kind_badge(str(c.get("kind", "true"))), 20)
	_detail.add_child(badge)
	var body := UI.rich(Loc.both(c["body"]), 23)
	body.custom_minimum_size = Vector2(560, 0)
	_detail.add_child(body)
	if c.has("source"):
		_detail.add_child(UI.label(Loc.t("source") + ": " + str(c["source"]), 17, Color(UI.INK, 0.65)))
	var vocab: Array = c.get("vocab", [])
	if not vocab.is_empty():
		_detail.add_child(UI.label(Loc.t("vocab_title"), 24, UI.INDIGO))
		for v in vocab:
			_detail.add_child(UI.label("%s  =  %s" % [str(v["en"]), str(v["vi"])], 21))
	_detail.add_child(UI.button(Loc.t("btn_ask_tutor"), func(): Fx.goto("tutor", {"back": "codex", "ask": Loc.pick(c["title"])}), Vector2(280, 50)))
	_update_card_nav()
	var b: Button = _card_btns.get(id)
	if b:
		b.button_pressed = true
		_reveal(b)


## Scroll the list so the selected card stays in view (after the containers have been laid out).
func _reveal(b: Button) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(b) and b.is_inside_tree():
		_list_scroll.ensure_control_visible(b)
