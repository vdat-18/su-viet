extends Control
## Album Sử Ký: codex cards as collectible stamps on shelves, one era at a time, plus knowledge badges.
## Look: docs/ui/12-ban-linh-va-su-ky.md 2.2; shared pieces in collect_kit.gd.
## Optional args: back (scene to return to, default "menu"), tab ("stamps" | "badges"), era (index).
## Cards found since the last visit get a red "New" seal, once: SEEN_KEY counts the ids of Save.d["codex"] shown so far.

const Badges := preload("res://src/core/badges.gd")
const Kit := preload("res://src/ui/collect_kit.gd")
const HP := preload("res://src/ui/hub_parts.gd")
const SEEN_KEY := "album_seen"
const OLD_ALBUM := 12     # a save older than SEEN_KEY with more cards than this: they were seen in the old album
const STAMP := Vector2(184, 192)
const PRINT_H := 92.0     # picture on a found stamp; its title panel hangs under it
const TITLE_H := 80.0
const LOCK_PX := 24
const PAD := 10.0
const SLIP_PAD := 6.0     # the truth label may use more of the width than the picture
const GAP := UI.S2
const EDGE := 8           # room for focus rings and seals inside the scroll clip
const WIDE := 1500.0
const SEALS := 3          # seals on one page of the album
const SEAL_WAIT := 0.25
const SEAL_STEP := 0.12
const MODAL_W := 760.0
const SHEET_PIC := Vector2(228, 152)  # episode print beside the text of an open card
const HINT_PIC := Vector2(132, 88)
const LONG_TITLE := 40    # above this many letters a card title is set in body type
const KEY_SCROLL := 90
const MEDALS := {         # badge -> icon on its medal; others wear a star
	"first_card": "scroll", "cards25": "book", "cards100": "book", "cards_all": "home", "true50": "search",
	"legend10": "drum", "fiction5": "kite", "full_episode": "map", "full_era": "map", "quiz10": "check", "quiz50": "check",
	"comeback": "replay", "curious": "hand", "festival": "lantern", "festival3": "lantern",
}

var args: Dictionary = {}
var _eras: Array = []     # {name, episodes}
var _era_of := {}         # card id -> era index
var _new: Array[String] = []  # cards not shown before, oldest first; a sealed page takes its own out
var _era := 0
var _tab := ""
var _tabs: Dictionary = {}
var _nav: HBoxContainer
var _prev: Button
var _next: Button
var _era_name: Label
var _era_count: Label
var _scroll: ScrollContainer
var _col: VBoxContainer   # what the sheet holds; rebuilt for every era and tab
var _grid: GridContainer
var _stamp_h := STAMP.y
var _lock_h := 104.0      # a card not found yet is a low block: the page belongs to the found ones
var _print_h := PRINT_H   # 0 in low effects
var _title_h := TITLE_H
var _title_lines := 3      # one more in larger text, and on a page whose longest title needs it
var _title_box: StyleBoxFlat
var _overlay: Control
var _overlay_scroll: ScrollContainer
var _opener: Button
var _opener_ring := false


func _ready() -> void:
	Badges.ensure_strings()
	var last := ""
	for ep in Data.episodes:
		var key := Loc.pick(ep.get("era", ""), "vi")  # the English era names are not uniform
		if key != last:
			last = key
			_eras.append({"name": ep.get("era", ""), "episodes": []})
		(_eras.back()["episodes"] as Array).append(ep)
		for c in ep.get("codex", []):
			_era_of[str(c["id"])] = _eras.size() - 1
	_take_new()
	_era = clampi(int(args.get("era", _first_era())), 0, maxi(0, _eras.size() - 1))

	var content := UI.page(self, Loc.t("album_title"), str(args.get("back", "menu")))
	content.add_theme_constant_override("separation", UI.S3)
	content.add_child(_tab_row())
	_nav = _era_row()
	content.add_child(_nav)
	var sheet := _sheet()
	content.add_child(sheet)
	resized.connect(_fit_badges)
	var start := "badges" if str(args.get("tab", "")) == "badges" else "stamps"
	_tabs[start].button_pressed = true
	_show_tab(start)
	_tabs[start].grab_focus()
	UI.enter(sheet)


# ---- what is new ---------------------------------------------------------------------------------

func _take_new() -> void:
	var ids: Array = Save.d["codex"]
	var saved: Variant = Save.get_v(SEEN_KEY)
	var seen := 0 if ids.size() <= OLD_ALBUM else ids.size()
	if saved is int or saved is float:
		seen = clampi(int(saved), 0, ids.size())
	for id in ids.slice(seen):
		if _era_of.has(str(id)):
			_new.append(str(id))
	if not saved is int or int(saved) != ids.size():
		Save.set_v(SEEN_KEY, ids.size())


## The era of the card found last.
func _first_era() -> int:
	var ids: Array = Save.d["codex"]
	for i in range(ids.size() - 1, -1, -1):
		if _era_of.has(str(ids[i])):
			return _era_of[str(ids[i])]
	return 0


# ---- the page ------------------------------------------------------------------------------------

func _tab_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", PAD)
	var have := 0
	for id in Data.codex:
		if Save.has_codex(id):
			have += 1
	var badges := Badges.all()
	var got := badges.filter(func(x): return x["earned"]).size()
	var grp := ButtonGroup.new()
	for tab: Array in [["stamps", have, Data.codex.size()], ["badges", got, badges.size()]]:
		var b := UI.button("%s  %d/%d" % [Loc.t("album_tab_" + tab[0]), tab[1], tab[2]], _show_tab.bind(tab[0]), Vector2(330, 56))
		b.toggle_mode = true
		b.button_group = grp
		row.add_child(b)
		_tabs[tab[0]] = b
	if not _new.is_empty():
		var gap := Control.new()
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		var l := UI.label(Kit.counted("ck_new_n", _new.size()), UI.T_BODY, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		var chip := UI.lacquer(l)
		chip.name = "NewChip"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chip)
	return row


## Indigo name plate of the era between two arrows. Kept while the pages turn, so the arrows keep the focus.
func _era_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", PAD)
	_prev = UI.button_icon("back", Loc.t("album_prev"), func(): _set_era(_era - 1), Vector2(210, 56))
	_prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_prev)
	var face := UI.box(UI.INDIGO, UI.INK, UI.R_M, 3, 16)
	face.content_margin_top = 4
	face.content_margin_bottom = 4
	face.shadow_color = Color(UI.INDIGO, 0.30)
	face.shadow_size = 1
	face.shadow_offset = Vector2(3, 3)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", face)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.custom_minimum_size.y = 56
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(plate)
	var in_plate := HBoxContainer.new()
	in_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	in_plate.add_theme_constant_override("separation", UI.S4)
	plate.add_child(in_plate)
	_era_name = UI.heading("", UI.T_H2, UI.GOLD_LIGHT)
	_era_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_era_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_era_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	in_plate.add_child(_era_name)
	_era_count = UI.label("", UI.T_CAPTION, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_era_count.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	in_plate.add_child(_era_count)
	_next = UI.button_icon("next", Loc.t("album_next"), func(): _set_era(_era + 1), Vector2(210, 56))
	_next.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_next)
	return row


## The album page: the only ornate sheet. Its side margins are split between the sheet and the scrolled column, so
## focus rings and seals at the edge are not cut.
func _sheet() -> PanelContainer:
	var sheet := PanelContainer.new()
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var face := UI.frame().duplicate() as StyleBox
	face.content_margin_left -= EDGE
	face.content_margin_right -= EDGE
	sheet.add_theme_stylebox_override("panel", face)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right"]:
		pad.add_theme_constant_override("margin_" + side, EDGE)
	pad.add_theme_constant_override("margin_bottom", UI.S4)  # the last board hangs 11 below its row
	_scroll.add_child(pad)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_PASS
	_col.add_theme_constant_override("separation", UI.S5)
	pad.add_child(_col)
	return sheet


func _show_tab(tab: String) -> void:
	if tab == _tab:
		return
	_tab = tab
	_nav.visible = tab == "stamps"
	_rebuild()


func _set_era(i: int) -> void:
	i = clampi(i, 0, maxi(0, _eras.size() - 1))
	if i == _era:
		return
	_era = i
	_rebuild()
	# the arrow that was pressed may just have reached the end
	if _prev.disabled and _prev.has_focus():
		_next.grab_focus(not _prev.has_focus(true))
	elif _next.disabled and _next.has_focus():
		_prev.grab_focus(not _next.has_focus(true))


func _rebuild() -> void:
	for ch in _col.get_children():
		_col.remove_child(ch)
		ch.queue_free()
	_grid = null
	_scroll.scroll_vertical = 0
	if _tab == "badges":
		_build_badges()
	else:
		_build_stamps()
	UI.enter(_col, "fade")


# ---- stamps --------------------------------------------------------------------------------------

## Block heights for the open page and the current text size: every line of a title and the longest truth label must fit.
func _measure() -> void:
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	var px: int = UI.fs(UI.T_CAPTION)
	var line := font.get_height(px) + 4.0
	_print_h = 0.0 if Save.get_v("low_fx", false) else PRINT_H
	_title_lines = 3 if px <= UI.T_CAPTION else 4
	var inside := STAMP.x - PAD * 2.0 - 12.0  # the title box has 6 on each side
	var wrap := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE  # as the label breaks
	for ep: Dictionary in _eras[_era]["episodes"]:
		for c: Dictionary in ep.get("codex", []):
			if Save.has_codex(c["id"]):
				var tall_title := font.get_multiline_string_size(Loc.pick(c["title"]), HORIZONTAL_ALIGNMENT_LEFT, inside, px, -1, wrap).y
				_title_lines = maxi(_title_lines, roundi(tall_title / font.get_height(px)))
	_title_h = maxf(TITLE_H, ceilf(line * _title_lines) + 8.0)
	var width := STAMP.x - SLIP_PAD * 2.0 - px - UI.S2
	var slip := 0.0
	for kind: String in Kit.FILLS:
		var tall := font.get_multiline_string_size(Loc.t("kind_" + kind), HORIZONTAL_ALIGNMENT_LEFT, width, px).y
		slip = maxf(slip, tall + 4.0 * roundf(tall / line))
	_stamp_h = maxf(STAMP.y, PAD + _print_h + _title_h + 6.0 + ceilf(slip) + PAD)
	_lock_h = PAD + maxf(ceilf(line), LOCK_PX) + UI.S1 + ceilf(slip) + PAD
	_title_box = UI.box(UI.PAPER_LIGHT, UI.INK, 4, 2, 6)
	_title_box.content_margin_top = 4
	_title_box.content_margin_bottom = 4
	if _print_h > 0.0:
		_title_box.corner_radius_top_left = 0
		_title_box.corner_radius_top_right = 0


func _build_stamps() -> void:
	if _eras.is_empty():
		return
	_measure()
	var era: Dictionary = _eras[_era]
	var have := 0
	var total := 0
	var heads: Array[Control] = []
	var fresh := {}  # id -> stamp
	for ep in era["episodes"]:
		var cards: Array = ep.get("codex", [])
		var n := cards.filter(func(c): return Save.has_codex(c["id"])).size()
		have += n
		total += cards.size()
		var shelf := VBoxContainer.new()
		shelf.mouse_filter = Control.MOUSE_FILTER_PASS
		shelf.add_theme_constant_override("separation", PAD)
		_col.add_child(shelf)
		var head := Kit.shelf_head("%s - %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], n, cards.size(),
			str((ep.get("art", {}) as Dictionary).get("card", "")), false)
		if head.has_meta("thumb"):
			heads.append(head)
		shelf.add_child(head)
		if n > 0:  # the finds stand on boards, in story order
			var flow := _flow(shelf)
			Kit.plank(flow)
			var prints: Array[Control] = []
			for i in cards.size():
				var c: Dictionary = cards[i]
				if not Save.has_codex(c["id"]):
					continue
				var b := _stamp(c, ep, i)
				flow.add_child(b)
				if b.has_meta("print"):
					prints.append(b.get_meta("print"))
				if _new.has(str(c["id"])):
					fresh[str(c["id"])] = b
			head.set_meta("prints", prints)
		if n < cards.size():  # what is still to be found waits under them in low blocks
			if n > 0:  # the last board hangs 11 below its row
				shelf.add_child(_gap(UI.S1))
			var rest := _flow(shelf)
			rest.add_theme_constant_override("v_separation", GAP)
			for c: Dictionary in cards:
				if not Save.has_codex(c["id"]):
					rest.add_child(_blank(c, ep))
	_era_name.text = Loc.pick(era["name"])
	_era_count.text = "%d/%d · %s" % [have, total, Loc.t("ck_era_pos") % [_era + 1, _eras.size()]]
	_prev.disabled = _era <= 0
	_next.disabled = _era >= _eras.size() - 1
	_load_thumbs(heads)
	_seal_new(fresh)


func _flow(shelf: Control) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_PASS
	flow.add_theme_constant_override("h_separation", GAP)
	shelf.add_child(flow)
	flow.resized.connect(_fit_stamps.bind(flow))
	return flow


func _gap(h: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size.y = h
	return c


## Whole stamps per row, a little wider where that fills the shelf.
func _fit_stamps(flow: HFlowContainer) -> void:
	var cols := maxi(1, floori((flow.size.x + GAP) / (STAMP.x + GAP)))
	var w := maxf(STAMP.x, floorf((flow.size.x - GAP * (cols - 1)) / cols))
	for b: Control in flow.get_children():
		b.custom_minimum_size.x = w


## One shelf picture per frame; stops when the page has been turned.
func _load_thumbs(heads: Array[Control]) -> void:
	for i in heads.size():
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(heads[i]) or not heads[i].is_inside_tree():
			return
		var th: Control = heads[i].get_meta("thumb")
		Kit.load_thumb(heads[i])
		var prints: Array = heads[i].get_meta("prints", [])
		var scene: Texture2D = null
		for p: Control in prints:
			if p.has_meta("face"):
				await get_tree().process_frame
				if not is_inside_tree() or not is_instance_valid(p) or not p.is_inside_tree():
					return
				Kit.show_print(p, Kit.print_tex(str(p.get_meta("face"))))
				continue
			if scene == null:
				scene = Kit.print_tex(str(th.get_meta("art")))
			Kit.show_print(p, scene)


## A found card: a bitten stamp in the wash of its truth label, with a detail of the episode print over its title.
## The truth label is always written out next to its own shape.
func _stamp(c: Dictionary, ep: Dictionary, index: int) -> Button:
	var kind := str(c.get("kind", "true"))
	var b := _block(c, ep, _stamp_h, Kit.stamp_box(kind), Loc.pick(c["title"]))
	var title := _words(Loc.pick(c["title"]), UI.INK)
	title.max_lines_visible = _title_lines
	title.add_theme_stylebox_override("normal", _title_box)
	b.add_child(title)
	_place(title, PAD + maxf(_print_h - 2.0, 0.0), PAD + _print_h + _title_h)
	if _print_h > 0.0:
		var pic := Kit.stamp_print(index, Kit.CARD_FACES.get(str(c["id"]), ""))
		b.add_child(pic)
		b.set_meta("print", pic)
		_place(pic, PAD, PAD + _print_h)
	_add_slip(b, kind, true, PAD + _print_h + _title_h + 6.0, _stamp_h - PAD)
	return b


## A card not found yet: a plain uncut block with a lock.
func _blank(c: Dictionary, ep: Dictionary) -> Button:
	var b := _block(c, ep, _lock_h, Kit.blank_box(), Loc.t("album_locked"))
	b.set_meta("sfx_pitch", 0.7)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S1)
	var lock := TextureRect.new()
	lock.texture = UI.icon_tex("lock", LOCK_PX, UI.INK_SOFT)
	lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lock)
	var word := _words(Loc.t("album_locked"), UI.INK_SOFT)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.max_lines_visible = 1
	word.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	row.add_child(word)
	b.add_child(row)
	var slip_h := _lock_h - PAD * 2.0 - UI.S1 - maxf(row.get_combined_minimum_size().y, LOCK_PX)
	_place(row, PAD, _lock_h - PAD - UI.S1 - slip_h)
	_add_slip(b, str(c.get("kind", "true")), false, _lock_h - PAD - slip_h, _lock_h - PAD)
	return b


func _block(c: Dictionary, ep: Dictionary, h: float, face: StyleBox, spoken: String) -> Button:
	var b := UI.button("", func(): pass, Vector2(STAMP.x, h))
	b.pressed.connect(_open.bind(c, ep, b))
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # let a finger drag scroll the page
	b.set_meta("card", str(c["id"]))
	b.accessibility_name = spoken
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, face)
	b.add_theme_stylebox_override("focus", UI._ring(false))  # no side band to go round
	return b


func _words(text: String, ink: Color) -> Label:
	var l := UI.label(text, UI.T_CAPTION, ink, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _add_slip(b: Button, kind: String, have: bool, top: float, bottom: float) -> void:
	var slip := Kit.kind_slip(kind, have, true)
	slip.alignment = BoxContainer.ALIGNMENT_CENTER
	var word: Label = slip.get_meta("label")
	var px := word.get_theme_font_size("font_size")
	var room := STAMP.x - SLIP_PAD * 2.0 - px - UI.S2
	# the label is as wide as its longest line, so mark and words stand together in the middle of the stamp
	word.custom_minimum_size.x = minf(room, ceilf(word.get_theme_font("font").get_multiline_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, room, px).x) + 2.0)
	word.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_child(slip)
	_place(slip, top, bottom, SLIP_PAD)


func _place(c: Control, top: float, bottom: float, side := PAD) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_left = side
	c.offset_right = -side
	c.offset_top = top
	c.offset_bottom = bottom


## The newest finds on this page get a red seal, pressed on one after the other. Each only once.
func _seal_new(fresh: Dictionary) -> void:
	if fresh.is_empty():
		return
	var picks: Array[Button] = []
	for i in range(_new.size() - 1, -1, -1):
		if fresh.has(_new[i]) and picks.size() < SEALS:
			picks.push_front(fresh[_new[i]])
	_new = _new.filter(func(id: String) -> bool: return not fresh.has(id))
	var still := UI.ACCESS.reduce_motion()
	for i in picks.size():
		var b := picks[i]
		var seal := UI.seal(Loc.t("ck_new"), 56)
		seal.name = "NewSeal"
		b.add_child(seal)
		var px := seal.custom_minimum_size.x
		seal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		seal.offset_right = EDGE
		seal.offset_left = seal.offset_right - px
		seal.offset_top = -16
		seal.offset_bottom = seal.offset_top + px
		seal.z_index = 1  # over the next stamp
		if still:
			if i == 0:
				UI.stamp(seal)  # one thud, nothing moves
			continue
		seal.hide()
		var tw := seal.create_tween()
		tw.tween_interval(SEAL_WAIT + SEAL_STEP * i)
		tw.tween_callback(func():
			seal.show()
			UI.stamp(seal)
			UI._scale_to(b, UI.PRESS_SCALE))
		tw.tween_interval(UI.T_FAST)
		tw.tween_callback(func(): UI._scale_to(b, UI._rest_scale(b, b.is_hovered())))
	_reveal(picks[0])


## Turn the page to the shelf of a stamp, once the rows have their places.
func _reveal(b: Button) -> void:
	for i in 2:
		await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(b) or not b.is_inside_tree():
		return
	var shelf := b.get_parent().get_parent() as Control
	if shelf.get_index() > 0:
		_scroll.scroll_vertical = int(shelf.position.y)
	_scroll.ensure_control_visible(b)


# ---- one card ------------------------------------------------------------------------------------

## Card (or where to find it) in a sheet over the album, so the place in the album is kept.
func _open(c: Dictionary, ep: Dictionary, from: Button = null) -> void:
	_close()
	_opener = from
	_opener_ring = from != null and from.has_focus(true)
	var have := Save.has_codex(c["id"])
	var room := size - Vector2(48, 48)
	_overlay = ColorRect.new()
	_overlay.name = "Overlay"
	(_overlay as ColorRect).color = UI.SCRIM
	UI.full(_overlay)
	_overlay.gui_input.connect(_on_scrim)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(center)
	_overlay.add_child(center)
	var leaf := VBoxContainer.new()  # an open scroll: rod, paper, rod
	leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.add_theme_constant_override("separation", -3)
	center.add_child(leaf)
	leaf.add_child(Kit.roller())
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(minf(MODAL_W, room.x), minf(560.0 if have else 400.0, room.y - Kit.ROLLER_H * 2.0))
	var back := PanelContainer.new()  # the sheet itself lets the page shine through
	back.add_theme_stylebox_override("panel", UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_L, 0, 0))
	back.add_child(p)
	leaf.add_child(back)
	leaf.add_child(Kit.roller())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.S3)
	p.add_child(v)
	var title := Loc.pick(c["title"]) if have else Loc.t("album_locked")
	v.add_child(UI.heading(title, UI.T_H2 if title.length() <= LONG_TITLE else UI.T_H3))
	v.add_child(UI.band("fret"))
	_overlay_scroll = ScrollContainer.new()
	_overlay_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_overlay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_overlay_scroll)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", UI.S3)
	_overlay_scroll.add_child(t)
	t.add_child(Kit.kind_slip(str(c.get("kind", "true"))))
	if have:
		var body := UI.rich(Loc.both(c["body"]), UI.T_BODY_L)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(_with_print(body, ep, SHEET_PIC, true, Kit.CARD_FACES.get(str(c["id"]), "")))
		if c.has("source"):
			var src := UI.well(UI.label(Loc.t("source") + ": " + str(c["source"]), UI.T_CAPTION, UI.INK_SOFT))
			src.mouse_filter = Control.MOUSE_FILTER_PASS
			t.add_child(src)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S4)
		t.add_child(row)
		var lock := TextureRect.new()
		lock.texture = UI.icon_tex("lock", 56, UI.INK_SOFT)
		lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(lock)
		var hint := UI.label(Loc.t("album_locked_hint"), UI.T_BODY_L)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(hint)
		var where := UI.heading(Loc.pick(ep.get("year", "")) + " - " + Loc.pick(ep.get("title", "")), UI.T_H3, UI.INDIGO)
		where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		where.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_child(_with_print(where, ep, HINT_PIC, false))
	var close := UI.primary(UI.button(Loc.t("album_close"), _close, Vector2(200, 56)))
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(close)
	for side in 4:  # the page behind stays out of reach
		close.set_focus_neighbor(side, NodePath("."))
	close.focus_next = NodePath(".")
	close.focus_previous = NodePath(".")
	close.grab_focus(from != null and not _opener_ring)
	UI.enter(_overlay, "fade")
	UI.enter(leaf, "pop")


## Words with the framed print of their episode beside them; words alone in low effects.
func _with_print(words: Control, ep: Dictionary, frame: Vector2, after: bool, face := "") -> Control:
	var art := face if face != "" else str((ep.get("art", {}) as Dictionary).get("card", ""))
	if art == "" or Save.get_v("low_fx", false):
		return words
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S4)
	var pic := HP.art_frame(Vector2(minf(frame.x, 200.0), 200.0) if face != "" else frame, [art, HP.PORTRAIT if face != "" else HP.WHOLE])
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(words)
	row.add_child(pic)
	if not after:
		row.move_child(pic, 0)
	HP.load_art(pic)
	return row


func _on_scrim(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		_overlay.accept_event()
		_close()


func _close() -> void:
	if is_instance_valid(_overlay):
		_overlay.hide()
		_overlay.queue_free()
		if is_instance_valid(_opener) and _opener.is_inside_tree():
			_opener.grab_focus(not _opener_ring)
	_overlay = null
	_overlay_scroll = null
	_opener = null


# ---- keys ----------------------------------------------------------------------------------------

## Before the page's own Esc and arrow keys: a card closes first, and text without buttons scrolls.
func _input(event: InputEvent) -> void:
	var open := is_instance_valid(_overlay)
	if open and event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
		return
	var sc := _overlay_scroll if open else (_scroll if _tab == "badges" else null)
	if sc == null:
		return
	var step := 0
	if event.is_action_pressed("ui_down", true):
		step = KEY_SCROLL
	elif event.is_action_pressed("ui_up", true):
		step = -KEY_SCROLL
	if step == 0:
		return
	var before := sc.scroll_vertical
	sc.scroll_vertical += step
	if open or sc.scroll_vertical != before:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _tab != "stamps" or is_instance_valid(_overlay):
		return
	var turn := int(event.is_action_pressed("ui_page_down")) - int(event.is_action_pressed("ui_page_up"))
	if turn != 0:
		_set_era(_era + turn)
		get_viewport().set_input_as_handled()


# ---- badges --------------------------------------------------------------------------------------

func _build_badges() -> void:
	_grid = GridContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", UI.S3)
	_grid.add_theme_constant_override("v_separation", UI.S3)
	_col.add_child(_grid)
	_fit_badges()
	for x in Badges.all():
		var earned: bool = x["earned"]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", UI.S3)
		var medal := Kit.medal(MEDALS.get(x["id"], "star"), earned)
		medal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(medal)
		var text := VBoxContainer.new()
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", UI.S1)
		row.add_child(text)
		var card := UI.card(row, "" if earned else "locked")
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_FILL
		_grid.add_child(card)
		text.add_child(UI.heading(Loc.t("badge_" + x["id"]), UI.T_H3, UI.RED if earned else UI.INK))
		text.add_child(UI.label(Loc.t("badge_%s_d" % x["id"]), UI.T_CAPTION, UI.INK))
		var foot := VBoxContainer.new()  # the state stands on the same line in every card of a row
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		foot.add_theme_constant_override("separation", UI.S1)
		text.add_child(foot)
		if earned:
			var done := UI.label("✓ " + Loc.t("album_earned"), UI.T_CAPTION, UI.GREEN)
			done.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
			foot.add_child(done)
			continue
		if x["goal"] > 1:  # one step to go needs no gauge
			var steps: Control
			if x["goal"] <= 10:
				steps = UI.pips(x["have"], x["goal"])
				steps.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			else:
				var bar := UI.bar("gold", 12)
				bar.max_value = x["goal"]
				bar.value = x["have"]
				steps = bar
			foot.add_child(steps)
		foot.add_child(UI.label("%s  %d/%d" % [Loc.t("album_not_yet"), x["have"], x["goal"]], UI.T_CAPTION, UI.INK_SOFT))


func _fit_badges() -> void:
	if is_instance_valid(_grid):
		_grid.columns = 4 if size.x >= WIDE else 3
