extends Control
## Album Sử Ký: codex cards as collectible stamps, one era at a time, plus knowledge badges.
## Optional args: back (scene to return to, default "menu"), tab ("stamps" | "badges"), era (index).

const Badges := preload("res://src/core/badges.gd")
const STAMP := Vector2(184, 172)
const KIND_COLORS := {"true": Color("3f6b3a"), "legend": Color("a8761a"), "fiction": Color("2b3a67")}

var args: Dictionary = {}
var _eras: Array = []  # {name, episodes}
var _era := 0
var _body: VBoxContainer
var _tabs: Dictionary = {}
var _overlay: Control


func _ready() -> void:
	Badges.ensure_strings()
	var content := UI.page(self, Loc.t("album_title"), str(args.get("back", "menu")))
	content.add_theme_constant_override("separation", 8)
	var last := ""
	for ep in Data.episodes:
		var key := Loc.pick(ep.get("era", ""), "vi")  # the English era names are not uniform
		if key != last:
			last = key
			_eras.append({"name": ep.get("era", ""), "episodes": []})
		(_eras.back()["episodes"] as Array).append(ep)
	_era = clampi(int(args.get("era", _first_era())), 0, maxi(0, _eras.size() - 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	var grp := ButtonGroup.new()
	for tab: String in ["stamps", "badges"]:
		var b := UI.button("", _show_tab.bind(tab), Vector2(330, 56))
		b.toggle_mode = true
		b.button_group = grp
		row.add_child(b)
		_tabs[tab] = b
	var have := 0
	for id in Data.codex:
		if Save.has_codex(id):
			have += 1
	var badges := Badges.all()
	var got := badges.filter(func(x): return x["earned"]).size()
	_tabs["stamps"].text = "%s  %d/%d" % [Loc.t("album_tab_stamps"), have, Data.codex.size()]
	_tabs["badges"].text = "%s  %d/%d" % [Loc.t("album_tab_badges"), got, badges.size()]
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	var start := "badges" if str(args.get("tab", "")) == "badges" else "stamps"
	_tabs[start].button_pressed = true
	_show_tab(start)


## Open on the latest era that already has a stamp.
func _first_era() -> int:
	var best := 0
	for i in _eras.size():
		for ep in _eras[i]["episodes"]:
			for c in ep.get("codex", []):
				if Save.has_codex(c["id"]):
					best = i
	return best


func _show_tab(tab: String) -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	if tab == "badges":
		_build_badges()
	else:
		_build_stamps()


func _scroll_box() -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	return v


func _build_stamps() -> void:
	if _eras.is_empty():
		return
	var era: Dictionary = _eras[_era]
	var have := 0
	var total := 0
	for ep in era["episodes"]:
		for c in ep.get("codex", []):
			total += 1
			if Save.has_codex(c["id"]):
				have += 1
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	_body.add_child(nav)
	var prev := UI.button("< " + Loc.t("album_prev"), _set_era.bind(_era - 1), Vector2(210, 56))
	prev.disabled = _era <= 0
	nav.add_child(prev)
	var name_l := UI.label("%s   %d/%d" % [Loc.pick(era["name"]), have, total], 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(name_l)
	var next := UI.button(Loc.t("album_next") + " >", _set_era.bind(_era + 1), Vector2(210, 56))
	next.disabled = _era >= _eras.size() - 1
	nav.add_child(next)
	var v := _scroll_box()
	for ep in era["episodes"]:
		var cards: Array = ep.get("codex", [])
		var n := cards.filter(func(c): return Save.has_codex(c["id"])).size()
		v.add_child(UI.label("%s - %s   %d/%d" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", "")), n, cards.size()], 21, UI.RED))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		v.add_child(flow)
		for c in cards:
			flow.add_child(_stamp(c, ep))


func _set_era(i: int) -> void:
	_era = clampi(i, 0, _eras.size() - 1)
	_show_tab("stamps")


## Unlocked: solid frame and title. Locked: dim, dashed frame, "?" and the word "Locked".
## The trust label is always written out, with its own shape (circle, diamond, triangle).
func _stamp(c: Dictionary, ep: Dictionary) -> Button:
	var have := Save.has_codex(c["id"])
	var kind := str(c.get("kind", "true"))
	var col: Color = KIND_COLORS.get(kind, UI.INK)
	var b := UI.button("", _open.bind(c, ep), STAMP)
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # let a finger drag scroll the page
	var face := UI.box(Color("fbf1da") if have else Color(UI.PAPER_DARK, 0.45), col if have else Color(0, 0, 0, 0), 4, 4 if have else 0)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, face)
	if not have:
		b.draw.connect(func():
			var r := Rect2(Vector2(4, 4), b.size - Vector2(8, 8))
			var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			for i in 4:
				b.draw_dashed_line(pts[i], pts[(i + 1) % 4], Color(UI.INK, 0.55), 2.0, 9.0))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(v)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -8
	v.clip_contents = true
	b.add_child(v)
	var title := UI.label(Loc.pick(c["title"]) if have else "?", 17 if have else 40, UI.INK if have else Color(UI.INK, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.max_lines_visible = 3
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(title)
	if not have:
		v.add_child(UI.label(Loc.t("album_locked"), 15, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	var tag := HBoxContainer.new()
	tag.alignment = BoxContainer.ALIGNMENT_CENTER
	tag.add_theme_constant_override("separation", 5)
	v.add_child(tag)
	tag.add_child(_mark(kind, col))
	var text := Loc.t("kind_" + kind)
	var long := text.length() > 18  # only long labels wrap; short ones sit next to their shape
	var kl := UI.label(text, 13, col if have else Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER, long)
	if long:
		kl.custom_minimum_size = Vector2(140, 0)
	tag.add_child(kl)
	for n in tag.get_children():
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _mark(kind: String, col: Color) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(14, 14)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.draw.connect(_draw_mark.bind(m, kind, col))
	return m


func _draw_mark(m: Control, kind: String, col: Color) -> void:
	match kind:
		"legend":
			m.draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(14, 7), Vector2(7, 14), Vector2(0, 7)]), col)
		"fiction":
			m.draw_colored_polygon(PackedVector2Array([Vector2(7, 1), Vector2(14, 13), Vector2(0, 13)]), col)
		_:
			m.draw_circle(Vector2(7, 7), 6.5, col)


## Card (or locked hint) in a sheet over the album, so the place in the album is kept.
func _open(c: Dictionary, ep: Dictionary) -> void:
	_close()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.1, 0.05, 0.02, 0.6)
	UI.full(_overlay)
	add_child(_overlay)
	var center := CenterContainer.new()
	UI.full(center)
	_overlay.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(820, 560)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 10)
	sc.add_child(t)
	var have := Save.has_codex(c["id"])
	t.add_child(UI.label(Loc.pick(c["title"]) if have else Loc.t("album_locked"), 32, UI.RED))
	t.add_child(UI.rich(UI.kind_badge(str(c.get("kind", "true"))), 20))
	if have:
		t.add_child(UI.rich(Loc.both(c["body"]), 22))
		if c.has("source"):
			t.add_child(UI.label(Loc.t("source") + ": " + str(c["source"]), 17, Color(UI.INK, 0.7)))
	else:
		t.add_child(UI.label(Loc.t("album_locked_hint"), 24))
		t.add_child(UI.label(Loc.pick(ep.get("year", "")) + " - " + Loc.pick(ep.get("title", "")), 24, UI.INDIGO))
	v.add_child(UI.button(Loc.t("album_close"), _close, Vector2(0, 60)))


func _close() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_overlay):
		_close()
		get_viewport().set_input_as_handled()


func _build_badges() -> void:
	var list := Badges.all()
	var got := list.filter(func(x): return x["earned"]).size()
	_body.add_child(UI.label("%s: %d/%d" % [Loc.t("album_badges_count"), got, list.size()], 26, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var v := _scroll_box()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for x in list:
		var earned: bool = x["earned"]
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color("fbf1da") if earned else Color(UI.PAPER_DARK, 0.45), UI.GOLD if earned else Color(UI.INK, 0.35), 12, 4 if earned else 2))
		grid.add_child(p)
		var b := VBoxContainer.new()
		p.add_child(b)
		b.add_child(UI.stars(1 if earned else 0, 34.0, 1))  # filled star = earned
		b.add_child(UI.label(Loc.t("badge_" + x["id"]), 22, UI.RED if earned else UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(UI.label(Loc.t("badge_%s_d" % x["id"]), 17, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		var state := "✓ " + Loc.t("album_earned") if earned else "%s  %d/%d" % [Loc.t("album_not_yet"), x["have"], x["goal"]]
		b.add_child(UI.label(state, 17, UI.GREEN if earned else Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
