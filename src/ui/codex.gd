extends Control
## Sử Ký: the illustrated codex. Every card carries a trust label (true / legend / fiction) and a source.
## Left: a cabinet, one drawer per episode in timeline order; cards not found yet are one quiet line, never a wall of "???".
## Right: the open card, a scroll between two rollers. Browse by episode, filter by trust label, step through found cards.
## Optional args: back (scene to return to), episode (episode id), kind ("true" | "legend" | "fiction"), card (card id).
## Look: docs/ui/12-ban-linh-va-su-ky.md 2.3 and 2.6.

const Kit := preload("res://src/ui/collect_kit.gd")
const HP := preload("res://src/ui/hub_parts.gd")
const KINDS: Array[String] = ["all", "true", "legend", "fiction"]
const WIDE := 1500.0         # canvas width from which the vocabulary sits beside the text (phones)
const PRINT_TITLE_MAX := 40  # longer titles use the body face
const PRINT := Vector2(132, 88)  # picture of the episode beside the title of the open card

var args: Dictionary = {}
var _detail: BoxContainer       # reading column + _side; stacked, or side by side when wide
var _read: VBoxContainer
var _side: BoxContainer
var _list: VBoxContainer
var _filter := "all"            # episode id, or "all" for every episode
var _kind := "all"              # trust-label filter
var _cur := ""                  # card shown in the detail panel
var _order: Array[String] = []  # unlocked cards of the current filtered list, in list order
var _listed := 0                # cards of the current filtered list, found or not
var _card_btns: Dictionary = {} # card id -> list button (found cards only)
var _chips: Dictionary = {}     # kind -> chip button
var _ep_opt: OptionButton
var _foot: HBoxContainer
var _pos: HBoxContainer         # coins + "2/7" between the two arrows
var _cabinet: PanelContainer
var _roller: Control            # the lower one
var _list_scroll: ScrollContainer
var _detail_scroll: ScrollContainer
var _wide := false
var _tw: Tween
var _art_of := {}               # card id -> art name of its episode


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
	for ep: Dictionary in Data.episodes:
		for c: Dictionary in ep.get("codex", []):
			_art_of[str(c["id"])] = str((ep.get("art", {}) as Dictionary).get("card", ""))
	_build_episode_nav(content)
	_build_chips(content)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", UI.S5)  # the roller knobs stick out into the gap
	content.add_child(hb)
	_build_cabinet(hb)
	_build_scroll(hb)
	_layout()
	resized.connect(_layout)
	_refresh()
	# Otherwise the first focus would be the "earlier episode" arrow.
	if _card_btns.has(_cur):
		(_card_btns[_cur] as Button).grab_focus()
	else:
		_ep_opt.grab_focus()


func _build_cabinet(row: HBoxContainer) -> void:
	_cabinet = PanelContainer.new()
	row.add_child(_cabinet)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", UI.S2)
	_cabinet.add_child(lv)
	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", UI.S2)
	var edge := MarginContainer.new()  # room for the focus ring, which the scroll list would cut off
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edge.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["left", "right", "top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, UI.S1)
	edge.add_child(_list)
	_list_scroll.add_child(edge)
	lv.add_child(UI.label("%d/%d  %s" % [(Save.get_v("codex") as Array).size(), Data.codex.size(), Loc.t("codex_hint")], UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	UI.enter(_cabinet)


## The open scroll: a rod, the paper, a rod.
func _build_scroll(row: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -4)  # the paper is tucked under the rods
	row.add_child(col)
	var top := Kit.roller()
	top.z_index = 1
	col.add_child(top)
	var paper := PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_S, 2, 18))
	col.add_child(paper)
	_roller = Kit.roller()
	_roller.z_index = 1
	col.add_child(_roller)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", UI.S2)
	paper.add_child(rv)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(_detail_scroll)
	_detail = BoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", UI.S4)
	_detail_scroll.add_child(_detail)
	_read = VBoxContainer.new()
	_read.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_read.add_theme_constant_override("separation", 10)
	_detail.add_child(_read)
	_side = BoxContainer.new()
	_side.add_theme_constant_override("separation", UI.S4)
	_detail.add_child(_side)
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 10)
	rv.add_child(_foot)
	_foot.add_child(UI.button_icon("back", Loc.pick({"vi": "Thẻ trước", "en": "Previous card"}), func(): _step_card(-1)))
	_pos = HBoxContainer.new()
	_pos.alignment = BoxContainer.ALIGNMENT_CENTER
	_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pos.add_theme_constant_override("separation", 10)
	_foot.add_child(_pos)
	_foot.add_child(_arrow_right(UI.button_icon("next", Loc.pick({"vi": "Thẻ sau", "en": "Next card"}), func(): _step_card(1))))
	UI.enter(col, "rise", 0.03)


func _arrow_right(b: Button) -> Button:
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b


## Height is the scarce side on a phone: there the vocabulary and the tutor button stand beside the text.
func _layout() -> void:
	_wide = size.x >= WIDE
	_cabinet.custom_minimum_size.x = 480 if _wide else 430
	_detail.vertical = not _wide
	_side.vertical = _wide
	_side.custom_minimum_size.x = 300 if _wide else 0
	_update_card_nav()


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
	var prev := UI.button_icon("back", Loc.pick({"vi": "Tập trước", "en": "Earlier"}), func(): _step_episode(-1))
	prev.tooltip_text = Loc.pick({"vi": "Tập trước trên dòng thời gian", "en": "Previous episode on the timeline"})
	nav.add_child(prev)
	_ep_opt = OptionButton.new()
	_ep_opt.fit_to_longest_item = false
	_ep_opt.clip_text = true
	_ep_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ep_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ep_opt.custom_minimum_size = Vector2(320, UI.MIN_TOUCH)
	_ep_opt.add_theme_font_size_override("font_size", UI.fs(UI.T_BODY))
	_ep_opt.add_theme_icon_override("arrow", UI.icon_tex("down", 28))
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
	pm.add_theme_font_size_override("font_size", UI.fs(20))
	_ep_opt.item_selected.connect(func(i: int):
		Sfx.play("click")
		_set_episode(i - 1))
	nav.add_child(_ep_opt)
	var next := _arrow_right(UI.button_icon("next", Loc.pick({"vi": "Tập sau", "en": "Later"}), func(): _step_episode(1)))
	next.tooltip_text = Loc.pick({"vi": "Tập sau trên dòng thời gian", "en": "Next episode on the timeline"})
	nav.add_child(next)


## Each trust label has its own shape; the words stay ink on every face.
func _build_chips(content: VBoxContainer) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", UI.S2)
	flow.add_theme_constant_override("v_separation", UI.S2)
	content.add_child(flow)
	var grp := ButtonGroup.new()
	for kind in KINDS:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, UI.MIN_TOUCH)
		b.add_theme_font_size_override("font_size", UI.fs(20))
		b.icon = Kit.kind_tex(kind, UI.fs(20))
		b.add_theme_constant_override("h_separation", UI.S2)
		b.pressed.connect(func():
			Sfx.play("click")
			_set_kind(kind))
		flow.add_child(b)
		_chips[kind] = b


func _set_episode(idx: int) -> void:
	idx = clampi(idx, -1, Data.episodes.size() - 1)
	_filter = "all" if idx < 0 else str(Data.episodes[idx]["id"])
	_refresh()


## The arrows go round (… last episode, all episodes, first episode …), so neither is ever a dead button.
func _step_episode(dir: int) -> void:
	_set_episode(posmod(_ep_index() + 1 + dir, Data.episodes.size() + 1) - 1)


func _set_kind(kind: String) -> void:
	_kind = kind
	_refresh()


## Sync the navigation widgets with the current state, then rebuild the list and the detail panel.
func _refresh() -> void:
	_ep_opt.select(_ep_index() + 1)
	for k in KINDS:
		var b: Button = _chips[k]
		var n := _count(k)
		b.text = "%s  %d/%d" % [Loc.pick({"vi": "Tất cả", "en": "All"}) if k == "all" else Loc.t("kind_" + k), n[0], n[1]]
		b.button_pressed = k == _kind
	_fill()
	_list_scroll.scroll_vertical = 0
	if _order.has(_cur):
		_show(_cur)
	elif not _order.is_empty():
		_show(_order[0])
	else:
		_show_empty(_listed == 0 and _kind != "all")


func _fill() -> void:
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	_card_btns.clear()
	_order.clear()
	_listed = 0
	var grp := ButtonGroup.new()
	var font_px := UI.fs(UI.T_BODY)
	var face := UI.box(UI.WASH_INDIGO, UI.INK, UI.R_S, 2, 10)
	for ep in Data.episodes:
		if _filter != "all" and ep["id"] != _filter:
			continue
		var cards := _cards_of(ep, _kind)
		if cards.is_empty():
			continue
		_listed += cards.size()
		var found := cards.filter(func(c): return Save.has_codex(c["id"])).size()
		_list.add_child(_drawer(Loc.pick(ep.get("title", "")), Loc.pick(ep.get("year", "")), found, cards.size(), face))
		var waiting := 0
		for c in cards:
			var cid: String = c["id"]
			if not Save.has_codex(cid):
				waiting += 1
				continue
			if waiting > 0:
				_list.add_child(Kit.locked_row(waiting))
				waiting = 0
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.text = Loc.pick(c["title"])
			b.icon = Kit.kind_tex(str(c.get("kind", "true")))
			b.toggle_mode = true
			b.button_group = grp
			b.custom_minimum_size = Vector2(0, UI.MIN_TOUCH)
			b.add_theme_font_size_override("font_size", font_px)
			b.add_theme_constant_override("h_separation", 10)
			b.pressed.connect(func():
				Sfx.play("click")
				_show(cid))
			_list.add_child(b)
			_card_btns[cid] = b
			_order.append(cid)
		if waiting > 0:
			_list.add_child(Kit.locked_row(waiting))
	if _listed == 0:
		_list.add_child(UI.label(Loc.pick({"vi": "Không có thẻ loại này.", "en": "No cards of this kind."}), UI.T_BODY, UI.INK_SOFT))


## Front of one drawer: the episode and how many of its cards were found. Not a button.
func _drawer(title: String, year: String, have: int, total: int, face: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", face)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S2)
	p.add_child(row)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var name_l := UI.label(title, 20)
	name_l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	words.add_child(name_l)
	words.add_child(UI.label(year, UI.T_CAPTION, UI.INK_SOFT))
	var count := UI.label("%d/%d" % [have, total], UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
	count.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	row.add_child(count)
	return p


func _clear_detail() -> void:
	for box: Node in [_read, _side]:
		for ch in box.get_children():
			box.remove_child(ch)
			ch.queue_free()
	_side.hide()
	_detail_scroll.scroll_vertical = 0


func _update_card_nav() -> void:
	for ch in _pos.get_children():
		_pos.remove_child(ch)
		ch.queue_free()
	var i := _order.find(_cur)
	var n := _order.size()
	_foot.visible = i >= 0 and n > 1
	if not _foot.visible:
		return
	# the coins must fit between the two buttons
	var room := 12 if _wide else (8 if UI.fs(UI.BASE_FONT) == UI.BASE_FONT else 4)
	if n <= room:
		var coins := UI.pips(i + 1, n)
		coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pos.add_child(coins)
	_pos.add_child(UI.label("%d/%d" % [i + 1, n], UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, false))


## Goes round at both ends, like the episode arrows.
func _step_card(dir: int) -> void:
	var i := _order.find(_cur)
	if i >= 0:
		_show(_order[posmod(i + dir, _order.size())])


func _show_empty(no_such_kind: bool) -> void:
	_clear_detail()
	_cur = ""
	var msg := Loc.pick({"vi": "Tập này không có thẻ thuộc loại đã chọn.", "en": "This episode has no cards of the selected kind."}) if no_such_kind else Loc.t("codex_empty")
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S3)
	var lock := TextureRect.new()
	lock.texture = UI.icon_tex("lock", 40, UI.INK_SOFT)
	lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lock)
	var l := UI.label(msg, UI.T_BODY)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	_read.add_child(UI.well(row))
	if not no_such_kind:
		_invite()
	_update_card_nav()


## Nothing found here yet: the picture of the episode and the way to it, instead of a blank sheet.
func _invite() -> void:
	var ep: Dictionary = Data.episodes[maxi(_ep_index(), 0)]
	var tex: Texture2D = null
	if not Save.get_v("low_fx", false):
		tex = Fx.tex(str(ep.get("art", {}).get("card", "")))
	if tex:
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", UI.box(UI.PAPER_SHADE, UI.INK, 4, 2, 2))
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(roundf(260.0 * tex.get_width() / tex.get_height()), 260)  # whole: the art has a border of its own
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(pic)
		_read.add_child(frame)
	var go := UI.primary(UI.button_icon("map", Loc.t("btn_timeline"), func(): Fx.goto("timeline"), Vector2(280, 60)))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_read.add_child(go)


func _show(id: String) -> void:
	var turned := _cur != id and _read.get_child_count() > 0
	_clear_detail()
	_cur = id
	var c: Dictionary = Data.codex[id]
	var title := Loc.pick(c["title"])
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", UI.S4)
	_read.add_child(head)
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", UI.S2)
	head.add_child(names)
	if title.length() <= PRINT_TITLE_MAX:
		names.add_child(UI.misprint(UI.label(title, 34, UI.RED)))
	else:
		names.add_child(UI.heading(title, UI.T_H3))
	if Loc.bilingual:
		names.add_child(UI.label(Loc.pick(c["title"], Loc.other()), UI.T_BODY, UI.INK_SOFT))
	names.add_child(Kit.kind_slip(str(c.get("kind", "true"))))
	if not Save.get_v("low_fx", false):
		var pic := HP.art_frame(PRINT, [Kit.CARD_FACES[id], HP.PORTRAIT] if Kit.CARD_FACES.has(id) else [_art_of.get(id, ""), HP.WHOLE])
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		head.add_child(pic)
		HP.load_art(pic)
	var body := UI.rich(Loc.both(c["body"]), UI.T_BODY_L)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE  # a drag on the text scrolls the page
	_read.add_child(body)
	if c.has("source"):
		_read.add_child(UI.well(UI.label(Loc.t("source") + ": " + str(c["source"]), UI.T_CAPTION, UI.INK_SOFT)))
	var vocab: Array = c.get("vocab", [])
	if not vocab.is_empty():
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_constant_override("separation", 6)
		words.add_child(UI.heading(Loc.t("vocab_title"), UI.T_H3, UI.INDIGO))
		for v in vocab:
			words.add_child(UI.label("%s  =  %s" % [str(v["en"]), str(v["vi"])], UI.T_BODY))
		var vc := UI.card(words)
		vc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side.add_child(vc)
	var ask := UI.tone(UI.button(Loc.t("btn_ask_tutor"), func(): Fx.goto("tutor", {"back": "codex", "ask": Loc.pick(c["title"])}), Vector2(280, 56)), "jade")
	ask.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_side.add_child(ask)
	_side.show()
	_update_card_nav()
	if turned:
		_unroll()
	var b: Button = _card_btns.get(id)
	if b:
		b.button_pressed = true
		_reveal(b)


## Another card: its text fades in while the lower rod settles.
func _unroll() -> void:
	if _tw:
		_tw.kill()
		_tw = null
	if UI.ACCESS.reduce_motion():
		return
	_detail.modulate.a = 0.0
	_roller.offset_transform_enabled = true
	_roller.offset_transform_position = Vector2(0, -16)
	_tw = create_tween().set_parallel()
	_tw.tween_property(_detail, "modulate:a", 1.0, 0.12)
	_tw.tween_property(_roller, "offset_transform_position", Vector2.ZERO, UI.T_BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Scroll the list so the selected card stays in view (after the containers have been laid out).
func _reveal(b: Button) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(b) and b.is_inside_tree():
		_list_scroll.ensure_control_visible(b)
