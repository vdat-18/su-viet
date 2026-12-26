extends Control
## "Điều khiển" (route "keymap"): rebind keys and gamepad buttons, presets, touch-control options.
## Works with keyboard and gamepad alone: pick a box (Enter / A), a visible prompt says "press the new key",
## Esc (or gamepad B for a key box) cancels. Esc itself can never be bound; pause always keeps it.
## All the logic lives in src/core/keymap.gd.
## Look: a rail of five tabs and one sheet. Every group is built once and only shown or hidden (_refresh needs all boxes);
## the "press a key" and "already used" prompts are sheets in one modal layer (_scrim).

const Keymap := preload("res://src/core/keymap.gd")
const SR := preload("res://src/ui/setting_row.gd")
const PAD_LISTEN_SECS := 8.0
const GUARD_SECS := 0.2  # ignore input right after listening starts (the press that opened it)
## [tab id, title key, icon]
const TABS := [["preset", "km_sec_preset", "gear"], ["keys", "km_sec_keys", "keys"], ["pad", "km_sec_pad", "pad"],
	["touch", "km_sec_touch", "hand"], ["p2", "cp_keys_title", "people"]]
const MODAL_W := 640.0
const PAD_ICON := "<path d='M7 7H17a5 5 0 0 1 5 5.5C22 16 21 18.5 19 18.5C17 18.5 16.5 15.5 14.5 15.5H9.5C7.5 15.5 7 18.5 5 18.5C3 18.5 2 16 2 12.5A5 5 0 0 1 7 7Z' fill='#ffffff' fill-opacity='0.22'/><path d='M7.5 9.5V13.5M5.5 11.5H9.5M15 12.8V12.9M17.5 10.2V10.3'/>"
const PREVIEW := Vector2(320, 180)  # the 1280x720 battle screen at a quarter
const PREVIEW_K := 0.25

var args: Dictionary = {}
var data: Dictionary = {}
var _btns: Dictionary = {}  # "action:slot" (slot 2 = gamepad) -> Button
var _listen: Dictionary = {}  # {action, slot} while waiting for a key / button
var _conflict: Dictionary = {}  # {action, slot, code, other} while asking swap / cancel
var _guard := 0.0
var _pad_left := 0.0
var _listen_box: PanelContainer
var _listen_label: Label
var _conf_box: PanelContainer
var _conf_label: Label
var _swap_btn: Button
var _cancel_conf_btn: Button
var _cur_label: Label
var _preset_btns: Dictionary = {}
var _tab := ""
var _tab_btns: Dictionary = {}
var _groups: Dictionary = {}
var _sheet_title: Label
var _scroll: ScrollContainer
var _scrim: ColorRect  # full-rect modal layer: takes every tap while a prompt is open
var _box_btn: Button  # the box shown as "being rebound"
var _pips: Control
var _pips_left := -1
var _caps: Dictionary = {}  # preset picture: action -> Label
var _pad_rows: Array = []  # [cap Label, action Label] per line of Keymap.pad_layout_lines
var _size_btns: Dictionary = {}
var _hand_btns: Dictionary = {}
var _touch_view: Control
var _from: Button  # the box to give focus back to


func _ready() -> void:
	data = Keymap.load_saved()
	var content := UI.page(self, Keymap.text("km_title"), str(args.get("back", "settings")))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	content.add_child(body)
	var rail := VBoxContainer.new()
	rail.name = "Rail"
	var fit := func(): rail.custom_minimum_size.x = SR.widths(size.x).x
	fit.call()
	resized.connect(fit)
	rail.add_theme_constant_override("separation", UI.S3)
	body.add_child(rail)
	for t: Array in TABS:
		_tab_btns[t[0]] = _tab_button(t)
		rail.add_child(_tab_btns[t[0]])
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UI.S2)
	var sheet := UI.panel(box)
	sheet.name = "Sheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(sheet)
	var head := SR.title("")
	_sheet_title = head.get_child(0)
	box.add_child(head)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := SR.pull(_scroll)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(list)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(SR.inset(col))
	_build_presets(_section(col, "preset"))
	_build_keys(_section(col, "keys"))
	_build_pad(_section(col, "pad"))
	_build_touch(_section(col, "touch"))
	_build_p2(_section(col, "p2"))  # player 2 keys for co-op battles (src/game/coop.gd, strings coop.json)
	_build_modal()
	_refresh()
	var first := str(args.get("tab", ""))
	_show_tab(first if _groups.has(first) else "preset")
	if _tab != "preset":
		(_tab_btns[_tab] as Button).grab_focus.call_deferred()
	UI.enter(sheet, "rise")


func _tab_button(t: Array) -> Button:
	var b := UI.button_icon(str(t[2]), Keymap.text(str(t[1])), _show_tab.bind(str(t[0])), Vector2(0, 56))
	b.name = "Tab_" + str(t[0])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if t[2] == "pad":  # the kit has no gamepad icon
		var tex := UI.SKIN._bake("icon|keymap_pad", 28, 28, "<g fill='none' stroke='#ffffff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>%s</g>" % PAD_ICON, true, "0 0 24 24")
		if tex:
			b.icon = tex
			b.add_theme_constant_override("h_separation", UI.S2)
			UI.PARTS._track_icon(b)
	return b


func _show_tab(id: String) -> void:
	if id == _tab or not _groups.has(id):
		return
	var first := _tab == ""
	_tab = id
	args["tab"] = id
	for k: String in _groups:
		(_groups[k] as Control).visible = k == id
		UI.selected(_tab_btns[k], k == id)
	for t: Array in TABS:
		if t[0] == id:
			_sheet_title.text = Keymap.text(str(t[1]))
	_scroll.scroll_vertical = 0
	if not first:
		UI.enter(_groups[id], "fade")


## A hidden group of the sheet; _show_tab shows one at a time.
func _section(parent: Control, id: String) -> VBoxContainer:
	var g := VBoxContainer.new()
	g.name = "Group_" + id
	g.visible = false
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("separation", UI.S3)
	parent.add_child(g)
	_groups[id] = g
	return g


## A picture of a key: a flat card, so it does not look like a button. Returns the plate; its only child is the Label.
func _cap(text: String, wide := 64.0, gold := false) -> PanelContainer:
	var l := UI.label(text, UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pn := UI.card(l, "gold" if gold else "indigo")
	pn.custom_minimum_size = Vector2(wide, 52)
	pn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pn


## Thin rules between the rows of a grid, one draw for all of them.
func _rule_rows(g: GridContainer) -> void:
	g.sort_children.connect(g.queue_redraw)
	g.draw.connect(func():
		var gap := g.get_theme_constant("v_separation") * 0.5
		for i in range(g.columns, g.get_child_count(), g.columns):
			var top := INF
			for j in g.columns:
				if i + j < g.get_child_count():
					top = minf(top, (g.get_child(i + j) as Control).position.y)
			g.draw_line(Vector2(0, top - gap), Vector2(g.size.x, top - gap), Color(UI.INK, 0.25), 2.0))


func _action_label(text: String) -> Label:
	var l := SR.name_label(text)
	l.custom_minimum_size.x = 170.0
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _caption(text: String) -> Label:
	return UI.label(text, UI.T_CAPTION, UI.INK_SOFT)


# ---- prompts

func _build_modal() -> void:
	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.color = UI.SCRIM
	_scrim.visible = false
	UI.full(_scrim)
	add_child(_scrim)
	_scrim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _guard <= 0.0:
			if _conflict.is_empty():
				_cancel_listen()
			else:
				_cancel_conflict())
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(mid)
	_scrim.add_child(mid)
	_listen_box = _prompt_box(mid)
	_listen_label = _listen_box.get_meta("text")
	_pips = UI.pips(0, int(PAD_LISTEN_SECS), 24)
	(_listen_box.get_meta("extra") as Control).add_child(_pips)
	var stop: Button = (_listen_box.get_meta("buttons") as Array)[0]
	stop.pressed.connect(_cancel_listen)
	_trap([stop])
	_conf_box = _prompt_box(mid, true)
	_conf_label = _conf_box.get_meta("text")
	_cancel_conf_btn = (_conf_box.get_meta("buttons") as Array)[0]
	_swap_btn = (_conf_box.get_meta("buttons") as Array)[1]
	_swap_btn.pressed.connect(_do_swap)
	_cancel_conf_btn.pressed.connect(_cancel_conflict)
	_trap([_cancel_conf_btn, _swap_btn])


## A hidden modal sheet: action name, fret band, "old key > new key", the question, then one button (listening) or two
## (conflict). Its parts are metas: title, from, to, text, extra, buttons.
func _prompt_box(parent: Control, conflict: bool = false) -> PanelContainer:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size.x = MODAL_W - 40.0
	vb.add_theme_constant_override("separation", UI.S3)
	var pn := UI.panel(vb)
	pn.visible = false
	parent.add_child(pn)
	var title := UI.heading("")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(title)
	vb.add_child(SR.band())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S4)
	vb.add_child(row)
	var from := _cap("", 120.0)
	row.add_child(from)
	var arrow := TextureRect.new()
	arrow.texture = UI.icon_tex("next", 28)
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(arrow)
	var to := _cap("", 120.0, true)
	row.add_child(to)
	var l := UI.label("", UI.T_BODY_L)
	vb.add_child(l)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.S3)
	vb.add_child(foot)
	var extra := HBoxContainer.new()
	extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(extra)
	var btns: Array = [UI.quiet(UI.button(Keymap.text("km_cancel"), func(): pass, Vector2(150, 56)))]
	if conflict:
		btns.append(UI.primary(UI.button(Keymap.text("km_swap"), func(): pass, Vector2(170, 56))))
	for b: Button in btns:
		foot.add_child(b)
	pn.set_meta("title", title)
	pn.set_meta("from", from.get_child(0))
	pn.set_meta("to", to.get_child(0))
	pn.set_meta("text", l)
	pn.set_meta("extra", extra)
	pn.set_meta("buttons", btns)
	return pn


## Arrows, Tab and the stick stay inside the modal.
func _trap(btns: Array) -> void:
	for i in btns.size():
		var b: Button = btns[i]
		var prev := b.get_path_to(btns[maxi(i - 1, 0)])
		var next := b.get_path_to(btns[mini(i + 1, btns.size() - 1)])
		b.focus_neighbor_left = prev
		b.focus_neighbor_right = next
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")
		b.focus_next = b.get_path_to(btns[(i + 1) % btns.size()])
		b.focus_previous = b.get_path_to(btns[(i - 1 + btns.size()) % btns.size()])


## Shows the modal layer while a prompt is open; when none is, the box being rebound goes back to a plain key.
func _sync_modal() -> void:
	var open := _listen_box.visible or _conf_box.visible
	if open and not _scrim.visible:
		UI.enter(_scrim, "fade")
	_scrim.visible = open
	if not open:
		_mark_box(null)


func _mark_box(b: Button) -> void:
	if _box_btn == b:
		return
	if _box_btn != null:
		UI.selected(_box_btn, false)
		_box_btn.set_pressed_no_signal(false)
		_box_btn.toggle_mode = false
	_box_btn = b
	if b != null:
		b.toggle_mode = true
		b.set_pressed_no_signal(true)
		UI.selected(b)


func _fill_prompt(box: PanelContainer, action: String, slot: int, to: String) -> void:
	(box.get_meta("title") as Label).text = Keymap.act_label(action)
	(box.get_meta("from") as Label).text = _slot_name(action, slot)
	(box.get_meta("to") as Label).text = to


func _slot_name(action: String, slot: int) -> String:
	return Keymap.key_name(Keymap.key_of(data, action, slot)) if slot < 2 else Keymap.pad_name(Keymap.pad_of(data, action))


# ---- groups

func _build_presets(vb: VBoxContainer) -> void:
	var fl := HBoxContainer.new()
	fl.add_theme_constant_override("separation", UI.S3)
	vb.add_child(fl)
	for p in Keymap.PRESETS:
		var b := UI.button(Keymap.text("km_preset_" + p), func(): _use_preset(p), Vector2(200, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_preset_btns[p] = b
		fl.add_child(b)
	_cur_label = UI.label("", UI.T_BODY)
	vb.add_child(_cur_label)
	# the keys of player 1 as they are now: arrows of the hand on the left, the fighting keys on the right
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 72)
	row.add_theme_constant_override("v_separation", UI.S4)
	vb.add_child(_roomy_well(row))
	var pad := GridContainer.new()
	pad.columns = 3
	pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pad.add_theme_constant_override("h_separation", UI.S3)
	pad.add_theme_constant_override("v_separation", UI.S3)
	row.add_child(pad)
	for a: String in ["", "move_up", "", "move_left", "move_down", "move_right"]:
		pad.add_child(_picture_cap(a, 84.0) if a != "" else Control.new())
	var fight := GridContainer.new()
	fight.columns = 2
	fight.add_theme_constant_override("h_separation", UI.S4)
	fight.add_theme_constant_override("v_separation", UI.S3)
	row.add_child(fight)
	for a: String in ["attack", "dash", "stake", "special"]:
		fight.add_child(_picture_cap(a, 124.0))
		var l := UI.label(Keymap.act_label(a), UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fight.add_child(l)
	var rb := UI.quiet(UI.button_icon("replay", Keymap.text("km_reset"), _reset, Vector2(240, 56)))
	rb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(rb)


func _roomy_well(child: Control) -> PanelContainer:
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_top", "margin_bottom", "margin_left", "margin_right"]:
		room.add_theme_constant_override(side, UI.S3)
	room.add_child(child)
	return UI.well(room)


func _picture_cap(action: String, wide: float) -> PanelContainer:
	var c := _cap("", wide, not action.begins_with("move_"))
	c.custom_minimum_size.y = 60.0
	_caps[action] = c.get_child(0)
	return c


func _build_keys(vb: VBoxContainer) -> void:
	vb.add_child(_caption(Keymap.text("km_hint")))
	var g := _grid(vb, 4)
	for k: String in ["km_col_action", "km_col_key1", "km_col_key2", "km_col_pad"]:
		var h := UI.label(Keymap.text(k), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT if k == "km_col_action" else HORIZONTAL_ALIGNMENT_CENTER, false)
		h.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		g.add_child(h)
	for a in Keymap.ACTIONS:
		g.add_child(_action_label(Keymap.text("km_act_" + a)))
		for slot in 3:
			if slot == 2 and not (a in Keymap.PAD_ACTIONS):
				var sp := Control.new()
				g.add_child(sp)
				continue
			g.add_child(_key_box(a, slot))
	vb.add_child(_caption(Keymap.text("km_locked")))
	vb.add_child(_caption(Keymap.text("km_special_note")))


func _grid(vb: VBoxContainer, cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 14)
	vb.add_child(g)
	_rule_rows(g)
	return g


func _key_box(action: String, slot: int) -> Button:
	var act := func(): _begin(action, slot)
	var b := UI.button_icon("lock", "", act, Vector2(170, 56)) if Keymap.is_locked(action, slot) else UI.button("", act, Vector2(170, 56))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_btns["%s:%d" % [action, slot]] = b
	return b


## Player 2 (co-op): keys only, two slots per action; a short note explains the fixed gamepad and the right Shift / Ctrl.
func _build_p2(vb: VBoxContainer) -> void:
	vb.add_child(_caption(Loc.t("cp_keys_note")))
	var g := _grid(vb, 3)
	for a in Keymap.ACTIONS_P2:
		g.add_child(_action_label(Keymap.act_label(a)))
		for slot in 2:
			g.add_child(_key_box(a, slot))


## The gamepad as it is now, one key picture per line of Keymap.pad_layout_lines ("X: Attack").
func _build_pad(vb: VBoxContainer) -> void:
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", UI.S4)
	g.add_theme_constant_override("v_separation", UI.S3)
	vb.add_child(_roomy_well(g))
	for line in Keymap.pad_layout_lines(data):
		var c := _cap("", 130.0, true)
		var l := UI.label("", UI.T_BODY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(c)
		g.add_child(l)
		_pad_rows.append([c.get_child(0), l])
	vb.add_child(_caption(Keymap.text("km_special_note")))


func _build_touch(vb: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S5)
	vb.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", UI.S3)
	row.add_child(left)
	left.add_child(SR.name_label(Keymap.text("km_touch_size")))
	var fl := HBoxContainer.new()
	fl.add_theme_constant_override("separation", UI.S3)
	left.add_child(fl)
	for s: String in Keymap.TOUCH_SIZES:
		var b := UI.button(Keymap.text("km_size_" + s), func():
			Keymap.set_touch_size(s)
			_refresh_touch(), Vector2(130, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_size_btns[s] = b
		fl.add_child(b)
	left.add_child(SR.name_label(Keymap.text("km_touch_hand")))
	for side: String in ["right", "left"]:
		var b := UI.button(Keymap.text("km_hand_" + side), func():
			Keymap.set_touch_left_handed(side == "left")
			_refresh_touch(), Vector2(0, 56))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hand_btns[side] = b
		left.add_child(b)
	left.add_child(_caption(Keymap.text("km_touch_note")))
	_touch_view = _touch_preview()
	var w := UI.well(_touch_view)
	w.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(w)
	_refresh_touch()


func _refresh_touch() -> void:
	for s: String in _size_btns:
		UI.selected(_size_btns[s], s == Keymap.touch_size())
	for side: String in _hand_btns:
		UI.selected(_hand_btns[side], (side == "left") == Keymap.touch_left_handed())
	_touch_view.queue_redraw()


## Where the stick and the buttons will be, over the river of the battle, laid out like src/game/touch_controls.gd: the
## stick keeps its size, the buttons grow with the chosen size. Drawn once per change.
func _touch_preview() -> Control:
	var c := Control.new()
	c.name = "TouchPreview"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.clip_contents = true
	var fit := func(): c.custom_minimum_size = (PREVIEW * lerpf(1.2, 1.6, clampf((size.x - 1280.0) / 278.0, 0.0, 1.0))).round()
	fit.call()
	resized.connect(fit)
	c.draw.connect(func():
		var k := c.size.x / PREVIEW.x
		var river: Texture2D = null if UI.ACCESS.high_contrast() else Fx.tex("bg_arena")
		if river:
			var whole := river.get_size()
			var part := Vector2(whole.x, whole.x * PREVIEW.y / PREVIEW.x)
			c.draw_texture_rect_region(river, Rect2(Vector2.ZERO, c.size), Rect2((whole - part) * 0.5, part))
		else:
			c.draw_rect(Rect2(Vector2.ZERO, c.size), UI.WASH_INDIGO)
		c.draw_rect(Rect2(Vector2.ONE, c.size - Vector2(2, 2)), UI.INK, false, 2.0)
		for d: Array in touch_marks():
			var at: Vector2 = d[1] * k
			var r: float = d[2] * k
			c.draw_circle(at, r, d[3], true, -1.0, true)
			c.draw_arc(at, r, 0.0, TAU, 40, UI.INK, 2.0, true)
			if d[0] == "stick":
				c.draw_circle(at, r * 0.42, UI.INK_SOFT, true, -1.0, true))
	return c


## [name, centre, radius, fill] in preview units, mirrored for the left-handed layout.
func touch_marks() -> Array:
	var k := Keymap.touch_scale()
	var ra := 90.0 * k
	var rb := 66.0 * k
	var ax := 1280.0 - ra - 40.0
	var ay := 720.0 - ra - 40.0
	var out: Array = [["stick", Vector2(150, 570), 100.0, UI.PAPER_SHADE],
		["attack", Vector2(ax, ay), ra, UI.WASH_RED],
		["dash", Vector2(ax - ra - rb - 24.0, 720.0 - rb - maxf(0.0, 24.0 - (rb - 66.0))), rb, UI.PAPER_SHADE],
		["stake", Vector2(1280.0 - rb - 34.0, ay - ra - rb - 24.0), rb, UI.PAPER_SHADE]]
	for d: Array in out:
		if Keymap.touch_left_handed():
			d[1].x = 1280.0 - d[1].x
		d[1] *= PREVIEW_K
		d[2] *= PREVIEW_K
	return out


# ---- display

func _refresh() -> void:
	_mark_box(null)  # first: a box wearing the "selected" look would put its old colours back later
	for a in Keymap.ACTIONS:
		for slot in 2:
			var b: Button = _btns["%s:%d" % [a, slot]]
			_show_name(b, _slot_name(a, slot))
			b.disabled = Keymap.is_locked(a, slot)
		if a in Keymap.PAD_ACTIONS:
			_show_name(_btns["%s:2" % a], _slot_name(a, 2))
	for a in Keymap.ACTIONS_P2:
		for slot in 2:
			_show_name(_btns["%s:%d" % [a, slot]], _slot_name(a, slot))
	var cur := Keymap.detect_preset(data)
	_cur_label.text = Keymap.text("km_current").replace("{0}", Keymap.text("km_preset_" + cur))
	_cur_label.visible = not _preset_btns.has(cur)  # otherwise the marked block says it
	for p: String in _preset_btns:
		UI.selected(_preset_btns[p], p == cur)
	for a: String in _caps:
		var code := Keymap.key_of(data, a, 0)
		(_caps[a] as Label).text = Keymap.key_name(code if code != 0 else Keymap.key_of(data, a, 1))
	var lines := Keymap.pad_layout_lines(data)
	for i in _pad_rows.size():
		var part := str(lines[i]).split(": ", true, 1)
		(_pad_rows[i][0] as Label).text = part[0]
		(_pad_rows[i][1] as Label).text = part[1] if part.size() > 1 else ""


## An empty box is a quiet dash.
func _show_name(b: Button, nm: String) -> void:
	b.text = nm
	if nm == "-":
		b.add_theme_color_override("font_color", UI.INK_SOFT)
	else:
		b.remove_theme_color_override("font_color")


## A new key lands in its box: 1.12 to 1, one shot. It is the button's own tween (meta "tw"), so hover and press take over.
func _pop(action: String, slot: int) -> void:
	var b: Button = _btns["%s:%d" % [action, slot]]
	if UI.ACCESS.reduce_motion() or not b.is_visible_in_tree():
		return
	if b.has_meta("tw"):
		(b.get_meta("tw") as Tween).kill()
	b.offset_transform_scale = Vector2(1.12, 1.12)
	var tw := b.create_tween()
	tw.tween_property(b, "offset_transform_scale", Vector2.ONE, UI.PARTS.STAMP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.set_meta("tw", tw)


func _commit() -> void:
	Keymap.save_data(data)
	Keymap.apply(data)
	_refresh()


func _use_preset(p: String) -> void:
	var p2: Dictionary = {}
	for a in Keymap.ACTIONS_P2:
		p2[a] = (data["keys"] as Dictionary).get(a, Keymap.p2_defaults()[a])  # a preset is for player 1: keep player 2's keys
	data = Keymap.preset_data(p)
	(data["keys"] as Dictionary).merge(p2, true)
	_commit()
	Fx.main.toast(Keymap.text("km_preset_" + p))


func _reset() -> void:
	data = Keymap.default_data()
	_commit()
	Fx.main.toast(Keymap.text("km_reset_done"))


# ---- listening

func _begin(action: String, slot: int) -> void:
	if slot < 2 and Keymap.is_locked(action, slot):
		Fx.main.toast(Keymap.text("km_locked_toast"))
		return
	_cancel_conflict(false)
	_listen = {"action": action, "slot": slot}
	_from = _btns["%s:%d" % [action, slot]]
	_guard = GUARD_SECS
	_pad_left = PAD_LISTEN_SECS
	_fill_prompt(_listen_box, action, slot, "?")
	_listen_box.visible = true
	_update_prompt()
	_mark_box(_from)
	_sync_modal()
	((_listen_box.get_meta("buttons") as Array)[0] as Button).grab_focus()


func _update_prompt() -> void:
	if _listen.is_empty():
		return
	var act_name := Keymap.act_label(str(_listen["action"]))
	_pips.visible = int(_listen["slot"]) == 2
	_pips_left = ceili(_pad_left)
	_pips.set_meta("done", _pips_left)
	_pips.queue_redraw()
	if int(_listen["slot"]) < 2:
		_listen_label.text = Keymap.text("km_listen_key").replace("{0}", act_name)
	else:
		_listen_label.text = Keymap.text("km_listen_pad").replace("{0}", act_name).replace("{1}", str(_pips_left))


func _cancel_listen() -> void:
	_listen = {}
	_listen_box.visible = false
	_sync_modal()
	_back_focus()


func _cancel_conflict(refocus: bool = true) -> void:
	_conflict = {}
	_conf_box.visible = false
	_sync_modal()
	if refocus:
		_back_focus()


func _back_focus() -> void:
	if is_instance_valid(_from) and _from.is_visible_in_tree():
		_from.grab_focus()


func _process(delta: float) -> void:
	if _listen.is_empty():
		return
	_guard = maxf(0.0, _guard - delta)
	if int(_listen["slot"]) == 2:
		_pad_left -= delta
		if _pad_left <= 0.0:
			_cancel_listen()
			return
		if ceili(_pad_left) != _pips_left:
			_update_prompt()


func _input(e: InputEvent) -> void:
	var is_key := e is InputEventKey
	var is_joy := e is InputEventJoypadButton
	if not (is_key or is_joy) or not e.is_pressed() or (is_key and (e as InputEventKey).echo):
		return
	var code := 0
	if is_key:
		var ke := e as InputEventKey
		code = ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode
	var joy := (e as InputEventJoypadButton).button_index if is_joy else -1
	if not _conflict.is_empty():  # swap / cancel: Esc or B cancels, the rest drives the two buttons
		if code == KEY_ESCAPE or joy == JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			_cancel_conflict()
		return
	if _listen.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _guard > 0.0:
		return
	var slot := int(_listen["slot"])
	if code == KEY_ESCAPE:
		_cancel_listen()
	elif slot < 2:
		if joy == JOY_BUTTON_B:
			_cancel_listen()
		elif is_key:
			_bind_key(code)
	else:
		if code == KEY_DELETE or code == KEY_BACKSPACE:
			_bind_pad(-1)
		elif is_joy:
			_bind_pad(joy)


func _bind_key(code: int) -> void:
	var a := str(_listen["action"])
	var slot := int(_listen["slot"])
	if code == KEY_DELETE or code == KEY_BACKSPACE:
		_result(Keymap.set_key(data, a, slot, 0), a, 0)
		return
	var r := Keymap.set_key(data, a, slot, code)
	if r == "conflict":
		var other := Keymap.key_conflict(data, a, slot, code)
		_ask({"action": a, "slot": slot, "code": code, "other": other}, Keymap.key_name(code))
		return
	_result(r, a, code)


func _bind_pad(btn: int) -> void:
	var a := str(_listen["action"])
	var r := Keymap.set_pad(data, a, btn)
	if r == "conflict":
		var other := Keymap.pad_conflict(data, a, btn)
		_ask({"action": a, "slot": 2, "code": btn, "other": other}, Keymap.pad_name(btn))
		return
	_result(r, a, btn)


func _result(r: String, action: String, code: int) -> void:
	match r:
		"ok":
			_commit()
			var slot := int(_listen["slot"])
			_pop(action, slot)
			if code < 0 or (slot < 2 and code == 0):
				Fx.main.toast(Keymap.text("km_cleared"))
			else:
				var nm := Keymap.key_name(code) if slot < 2 else Keymap.pad_name(code)
				Fx.main.toast(Keymap.text("km_bound").replace("{0}", nm).replace("{1}", Keymap.act_label(action)))
			_cancel_listen()
		"same":
			_cancel_listen()
		"blocked":
			Fx.main.toast(Keymap.text("km_blocked"))  # stay in the listening state so another key can be tried
		"last":
			Fx.main.toast(Keymap.text("km_last"))
			_cancel_listen()
		"locked":
			Fx.main.toast(Keymap.text("km_locked_toast"))
			_cancel_listen()


func _ask(c: Dictionary, keyname: String) -> void:
	_conflict = c
	_listen_box.visible = false
	_conf_label.text = Keymap.text("km_conflict").replace("{0}", keyname).replace("{1}", Keymap.act_label(str(c["other"])))
	_fill_prompt(_conf_box, str(c["action"]), int(c["slot"]), keyname)
	_conf_box.visible = true
	_listen = {}
	_sync_modal()
	_cancel_conf_btn.grab_focus()


func _do_swap() -> void:
	if _conflict.is_empty():
		return
	var a := str(_conflict["action"])
	var slot := int(_conflict["slot"])
	var code := int(_conflict["code"])
	var r := Keymap.set_pad(data, a, code, true) if slot == 2 else Keymap.set_key(data, a, slot, code, true)
	_conf_box.visible = false
	_conflict = {}
	_sync_modal()
	if r == "ok":
		_commit()
		_pop(a, slot)
	elif r == "last":
		Fx.main.toast(Keymap.text("km_last"))
	_back_focus()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return true
