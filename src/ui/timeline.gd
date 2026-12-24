extends Control
## The history timeline: one card per episode, in chronological order.

var args: Dictionary = {}
var _detail: PanelContainer
var _detail_box: VBoxContainer
var _selected := ""
const ART_PX := 400    # card pictures are small copies (Fx.tex_thumb): a full 1024 px picture is about 2.8 MB
const ART_BUDGET_MS := 8   # pictures are decoded a few at a time so the first frame is not held up
var _art_jobs: Array = []  # [TextureRect, art name, order]; order -1 = the detail picture (first)
var _cards_made := 0
var _art_live := false     # after the first fill, new pictures (detail panel) are set at once


func _ready() -> void:
	Sfx.music("menu")
	# In classroom mode every "back to timeline" lands on the lesson's own list instead.
	# (Built in place: a nested Fx.goto during a scene swap would be ignored.)
	if Save.in_class() and not bool(args.get("free", false)):
		var cl: Control = load("res://src/ui/classroom.gd").new()
		cl.set("args", {"mode": "class"})
		add_child(cl)
		UI.full(cl)
		return
	var page := UI.page(self, Loc.t("timeline_title"), "menu")
	# Big text makes the page taller and wider than a phone screen: it scrolls and the toolbar wraps,
	# instead of the whole page shrinking (which made every button smaller than a finger).
	var outer := ScrollContainer.new()
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.follow_focus = true
	page.add_child(outer)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	outer.add_child(content)
	# top toolbar
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 10)
	bar.add_theme_constant_override("v_separation", 8)
	content.add_child(bar)
	# Learning tools on the left, then a gap, then shop/settings; merit sits on a plate at the right.
	bar.add_child(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline"}), Vector2(140, 52)))
	bar.add_child(UI.button(Loc.t("btn_tutor"), func(): Fx.goto("tutor", {"back": "timeline"}), Vector2(140, 52)))
	bar.add_child(UI.button(Loc.t("btn_vocab"), func(): Fx.goto("vocab", {"back": "timeline"}), Vector2(140, 52)))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(20, 0)
	bar.add_child(gap)
	bar.add_child(UI.button(Loc.t("btn_shop"), func(): Fx.goto("shop"), Vector2(120, 52)))
	bar.add_child(UI.button(Loc.t("btn_settings"), func(): Fx.goto("settings", {"back": "timeline"}), Vector2(120, 52)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	# weapon and difficulty are global choices, so they live on the toolbar rather than in every episode's panel
	bar.add_child(_options())
	var gap3 := Control.new()
	gap3.custom_minimum_size = Vector2(12, 0)
	bar.add_child(gap3)
	var merit := UI.hud_stat("coin", UI.GOLD, 24)
	(merit.get_meta("value") as Label).text = str(int(Save.get_v("merit", 0)))
	merit.tooltip_text = Loc.t("hud_merit")
	var mp := UI.hud_plate(merit)
	mp.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_child(mp)
	# timeline scroller
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 236)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	sc.add_child(row)
	var last_era := ""
	var focus: Control = null
	var focus_order := 0
	for ep in Data.episodes:
		var era := Loc.pick(ep.get("era", ""))
		if era != last_era:
			last_era = era
			var lbl := UI.label(era, 22, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			lbl.custom_minimum_size = Vector2(40, 230)
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.rotation_degrees = 0
			var pn := PanelContainer.new()
			pn.add_theme_stylebox_override("panel", UI.box(UI.INDIGO, UI.INK, 10, 3, 8))
			pn.add_child(lbl)
			pn.custom_minimum_size = Vector2(150, 232)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.custom_minimum_size = Vector2(130, 0)
			row.add_child(pn)
		var card := _card(ep)
		row.add_child(card)
		if not Save.episode_done(ep["id"]) and Data.is_unlocked(ep) and focus == null:
			focus = card
			focus_order = _cards_made - 1
	# ensure the first unfinished card is scrolled into view
	if focus:
		await get_tree().process_frame
		sc.scroll_horizontal = int(maxf(0.0, focus.position.x - 200.0))
	# detail panel
	_detail = PanelContainer.new()
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 12)
	_detail.add_child(_detail_box)
	if UI.fs(UI.BASE_FONT) != UI.BASE_FONT:  # big text: the play buttons stay on screen, only the upper part scrolls
		_detail.size_flags_vertical = Control.SIZE_FILL
		page.add_child(_detail)
	else:
		content.add_child(_detail)
	var first_ep: Dictionary = {}
	for ep in Data.episodes:
		if Data.is_unlocked(ep) and not Save.episode_done(ep["id"]):
			first_ep = ep
			break
	if first_ep.is_empty() and Data.episodes.size() > 0:
		first_ep = Data.episodes[0]
	if not first_ep.is_empty():
		_select(first_ep)
	# pictures: the detail picture, then the cards nearest the one in view
	var from := focus_order if focus != null else 0
	_art_jobs.sort_custom(func(a: Array, b: Array) -> bool:
		var da := -1 if int(a[2]) < 0 else absi(int(a[2]) - from)
		var db := -1 if int(b[2]) < 0 else absi(int(b[2]) - from)
		return da < db)
	await _fill_art()
	_art_live = true


## Same look as UI.tex_rect, but the picture arrives from _fill_art (a small copy, a few per frame).
func _art_rect(art_name: String, order: int = -1) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if _art_live:
		r.texture = Fx.tex_thumb(art_name, ART_PX)
	else:
		_art_jobs.append([r, art_name, order])
	return r


func _fill_art() -> void:
	var t0 := Time.get_ticks_msec()
	while not _art_jobs.is_empty():
		var job: Array = _art_jobs.pop_front()
		if is_instance_valid(job[0]):
			(job[0] as TextureRect).texture = Fx.tex_thumb(str(job[1]), ART_PX)
		if Time.get_ticks_msec() - t0 >= ART_BUDGET_MS and not _art_jobs.is_empty():
			await get_tree().process_frame
			if not is_inside_tree():
				return
			t0 = Time.get_ticks_msec()


func _card(ep: Dictionary) -> Control:
	var unlocked := Data.is_unlocked(ep)
	var done := Save.episode_done(ep["id"])
	var pn := PanelContainer.new()
	pn.custom_minimum_size = Vector2(250, 232)
	var border := UI.GREEN if done else (UI.RED if unlocked else Color(UI.INK, 0.4))
	pn.add_theme_stylebox_override("panel", UI.box(UI.PAPER if unlocked else Color(UI.PAPER_DARK, 0.7), border, 14, 4, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pn.add_child(vb)
	var art_name := str(ep.get("art", {}).get("card", "title"))
	var img := _art_rect(art_name, _cards_made)
	_cards_made += 1
	img.custom_minimum_size = Vector2(0, 80)
	if not unlocked:
		img.modulate = Color(0.35, 0.35, 0.4)
	vb.add_child(img)
	var seal := seal_text(str(ep["id"]))
	if seal != "":  # laid over the picture so the card keeps its size
		img.add_child(_seal_plate(seal))
	vb.add_child(UI.label(Loc.pick(ep.get("year", "")), 20, UI.RED))
	var t := UI.label(Loc.pick(ep.get("title", "")), 20, UI.INK)
	t.custom_minimum_size = Vector2(220, 46)
	vb.add_child(t)
	var stars := int((Save.get_v("stars") as Dictionary).get(ep["id"], 0))
	if done:
		var row := UI.stars(stars, 22.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vb.add_child(row)
	else:
		vb.add_child(UI.label(Loc.t("new") if unlocked else Loc.t("locked"), 18, UI.RED if unlocked else Color(UI.INK, 0.75)))
	if str(ep.get("status", "draft")) == "draft":
		vb.add_child(UI.label(Loc.t("draft_tag"), 14, Color(UI.INK, 0.75)))
	var b := Button.new()
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	UI.full(b)
	b.pressed.connect(func():
		Sfx.play("click")
		_select(ep))
	pn.add_child(b)
	return pn


## "Hard · Side ✓ · 221 s" from the save key "seals" (written by results.gd); "" when there is nothing to show.
static func seal_text(ep_id: String) -> String:
	var all: Variant = Save.get_v("seals", {})
	var s: Variant = (all as Dictionary).get(ep_id) if all is Dictionary else null
	if not (s is Dictionary):
		return ""
	var parts: PackedStringArray = []
	var diff := str(s.get("best_diff", ""))
	if diff == "hard" or diff == "hero":
		parts.append(Loc.t("goal_seal_" + diff))
	if bool(s.get("side", false)):
		parts.append(Loc.t("goal_seal_side"))
	if int(s.get("best_time", 0)) > 0:
		parts.append(Loc.t("goal_seal_time") % int(s["best_time"]))
	return " · ".join(parts)


func _seal_plate(text: String) -> Control:
	var pn := PanelContainer.new()
	pn.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.94), UI.INK, 6, 1, 3))
	pn.add_child(UI.label(text, 14, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false))
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 3)
	pn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return pn


func _select(ep: Dictionary) -> void:
	_selected = ep["id"]
	for c in _detail_box.get_children():
		c.queue_free()
	var unlocked := Data.is_unlocked(ep)
	# Picture and text scroll when they are too long (English, big text); the play buttons stay pinned below,
	# so they can never end up under the bottom edge of the screen.
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dsc.custom_minimum_size = Vector2(0, 96)
	_detail_box.add_child(dsc)
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 20)
	dsc.add_child(hb)
	var pic := _art_rect(str(ep.get("art", {}).get("card", "title")))
	pic.custom_minimum_size = Vector2(200, 112)
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	hb.add_child(vb)
	vb.add_child(UI.label("%s - %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], 26, UI.RED))
	vb.add_child(UI.rich(Loc.both(ep.get("blurb", "")), 18))
	if str(ep.get("status", "draft")) == "draft":
		vb.add_child(UI.label(Loc.t("draft_notice"), 15, Color(UI.INK, 0.6)))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 20)
	_detail_box.add_child(bar)
	var indent := Control.new()  # lines the buttons up under the text, to the right of the picture
	indent.custom_minimum_size = Vector2(200, 0)
	bar.add_child(indent)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	bar.add_child(btns)
	if unlocked:
		btns.add_child(UI.primary(UI.button(Loc.t("btn_story_play"), func(): Fx.goto("story", {"episode": ep["id"], "beats": "intro", "then": "run"}), Vector2(210, 56))))
		btns.add_child(UI.button(Loc.t("btn_skip_story"), func(): Fx.goto("run", {"episode": ep["id"]}), Vector2(150, 56)))
		btns.add_child(UI.button(Loc.t("btn_watch"), func(): Fx.goto("story", {"episode": ep["id"], "beats": "intro", "then": "watch"}), Vector2(160, 56)))
	else:
		btns.add_child(UI.label(Loc.t("locked_hint"), 20, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_LEFT, false))


func _options() -> HBoxContainer:
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 6)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 52)
	ob.tooltip_text = Loc.t("weapon")
	var unlocks: Array = Save.get_v("unlocks", ["cung"])
	var idx := 0
	var n := 0
	for w in ["cung", "giao", "cheo"]:
		if unlocks.has(w):
			ob.add_item(Loc.t("w_" + w), n)
			ob.set_item_metadata(n, w)
			if w == Save.get_v("weapon"):
				idx = n
			n += 1
	ob.select(idx)
	ob.item_selected.connect(func(i): Save.set_v("weapon", ob.get_item_metadata(i)))
	opts.add_child(ob)
	var hb2 := OptionButton.new()
	hb2.custom_minimum_size = Vector2(0, 52)
	hb2.tooltip_text = Loc.t("heat_tip")
	for h in 4:
		hb2.add_item(Loc.t("heat_%d" % h), h)
	hb2.select(int(Save.get_v("heat", 0)))
	hb2.item_selected.connect(func(i): Save.set_v("heat", i))
	var dl := UI.label(Loc.t("heat_label") + ":", 18, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	dl.tooltip_text = Loc.t("heat_tip")
	dl.mouse_filter = Control.MOUSE_FILTER_PASS
	opts.add_child(dl)
	opts.add_child(hb2)
	return opts
