extends Control
## Title screen: the opening print. The picture is the screen; the controls keep to an L (the empty sky on top, a low
## tray bottom left) so the sun, the fleet and the rower stay in view. One red block. Design: docs/ui/02-menu-chinh.md.
## Few words at first sight: the scholar's title, the day's cards and the window tools wait behind "More".

const Features := preload("res://src/core/features.gd")
const Platform := preload("res://src/core/platform.gd")
const SafeArea := preload("res://src/core/safe_area.gd")
const WebShare := preload("res://src/core/webshare.gd")
const Warmup := preload("res://src/core/warmup.gd")
const Certificate := preload("res://src/ui/certificate.gd")
const TitleScene := preload("res://src/ui/title_scene.gd")
const Learn := preload("res://src/core/learn.gd")

const SIDE := 60.0
const TOP := 22.0
const BOTTOM := 4.0  # the cards end level with the mute button
const TRAY_INDENT := 36.0  # the global mute button owns the corner
const LOGO_SIZE := 104
const PLAY := Vector2(460, 100)  # as wide as the row of entries under it, from this up to PLAY_WIDEST
const PLAY_WIDEST := 640.0
const PLAY_TALL := 112.0  # with the next lesson as a second line
const PLAY_ICON := 42
const PLAY_SIZE := 44
const PASS := 0.18  # seconds between two printing passes
const PULSE_WAIT := 6.0
const RIGHT_MIN := 420.0
const MODE_CARD := Vector2(340, 300)
const NOTICE_WAIT := 1.0  # the one-time notice comes after the opening, never over a quick press on Play
const NOTICE_GUARD := 350  # ms: a press meant for the screen under it does not answer it

static var _printed := false  # the three-pass opening plays once per launch
static var _more := false  # "More" is open; kept while the game runs, so a visit elsewhere does not close it
static var _last_rank := []  # [save file, rank key] of the last visit

var args: Dictionary = {}

var _rank_key := "rank_0"
var _logo: Label
var _seal: Control
var _play_btn: Button
var _mode_btn: Button
var _more_btn: Button
var _extras: Array[Control] = []  # what "More" shows
var _sheet: Control
var _pulse: Timer
var _pulse_tw: Tween


func _ready() -> void:
	Sfx.music("menu")
	_build_scene()
	var ins := SafeArea.insets()
	var m := MarginContainer.new()
	UI.full(m)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", int(SIDE + ins.x))
	m.add_theme_constant_override("margin_top", int(TOP + ins.y))
	m.add_theme_constant_override("margin_right", int(SIDE + ins.z))
	m.add_theme_constant_override("margin_bottom", int(BOTTOM + ins.w))
	add_child(m)
	var root := _column(m)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 0)
	root.add_child(top)
	var left := _column(top)
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var right := _column(top)
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_rank_key = Certificate.rank_key((Save.get_v("done") as Dictionary).size(), Data.episodes.size())
	var room := get_viewport_rect().size.x - 2.0 * SIDE - ins.x - ins.z
	_build_logo(left)
	_build_mode(left)
	var nav := _build_nav(left)
	_build_play(left, clampf(ceilf(nav.get_combined_minimum_size().x), PLAY.x, PLAY_WIDEST))
	left.move_child(nav, -1)
	var right_w := clampf(room - left.get_combined_minimum_size().x - UI.S5, RIGHT_MIN, 560.0)
	right.custom_minimum_size.x = right_w
	_build_utilities(right)
	_build_rank(right, right_w)
	_build_today(root, 860.0 if room >= 1380.0 else 730.0)
	_show_more(_more)
	_play_btn.grab_focus.call_deferred()  # keyboard / gamepad start on the one obvious button
	_enter()
	if Learn.notice_due():
		get_tree().create_timer(NOTICE_WAIT).timeout.connect(_open_notice)
	Warmup.start(self)  # idle time: pre-load the battle and a few big screens on a loader thread


# ---- layout --------------------------------------------------------------------------------------

func _build_scene() -> void:
	var scene := TitleScene.new()
	scene.name = "Scene"
	add_child(scene)


## The game's name and the scholar's seal.
func _build_logo(left: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.name = "LogoRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	left.add_child(row)
	_gap(left, 14)  # the dot under the last word stays clear of the tag
	var plain: bool = UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()
	_logo = UI.label(Loc.t("game_title"), LOGO_SIZE, UI.INK if plain else UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	_logo.name = "Logo"
	if plain:
		row.add_child(UI.card(_logo))
	else:
		_logo.add_theme_color_override("font_outline_color", UI.INK)
		_logo.add_theme_constant_override("outline_size", 22)
		if not bool(Save.get_v("low_fx", false)):  # the red plate, printed a little out of register
			_logo.add_theme_color_override("font_shadow_color", UI.RED)
			_logo.add_theme_constant_override("shadow_offset_x", 6)
			_logo.add_theme_constant_override("shadow_offset_y", 7)
			_logo.add_theme_constant_override("shadow_outline_size", 22)
		row.add_child(_logo)
	_seal = UI.seal(Loc.t("mn_seal_" + _rank_key.trim_prefix("rank_")), 92, UI.RED)
	_seal.name = "Seal"
	_seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_seal)


## The way to play, as a small tag right above Play.
func _build_mode(left: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.name = "ModeRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	left.add_child(row)
	_gap(left, 10)
	var word := Loc.t("learn_study" if Learn.on(args) else "learn_play")
	_mode_btn = UI.button_icon("down", word, _open_modes)
	_mode_btn.name = "ModeTag"
	_mode_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_mode_btn.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	_mode_btn.set_meta("tip", Loc.t("learn_set_note"))
	row.add_child(_mode_btn)


## One obvious thing to press; the rest is quieter. Teacher / class tools live under Explore > For adults.
## With progress the same block names the next lesson on a second line.
func _build_play(left: VBoxContainer, width: float) -> void:
	var has_progress := _has_progress()
	var word := Loc.t("btn_continue") if has_progress else Loc.t("btn_play")
	var h := PLAY_TALL if has_progress else PLAY.y
	_play_btn = UI.button_icon("play", word, _play, Vector2(width, h))
	UI.primary(_play_btn)
	_play_btn.name = "Play"
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_play_btn.icon = UI.icon_tex("play", PLAY_ICON, Color.WHITE)
	_play_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var strong: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	var px := UI.fs(PLAY_SIZE)
	_play_btn.add_theme_font_override("font", strong)
	_play_btn.add_theme_font_size_override("font_size", px)
	_play_btn.add_theme_constant_override("h_separation", UI.S3)
	# icon and word stand in the middle as one group
	var side := maxf(16.0, floorf((width - PLAY_ICON - UI.S3 - strong.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) / 2.0) - 4.0)
	var line := ceilf(strong.get_height(UI.fs(20)))
	for k: String in ["normal", "hover", "pressed"]:
		var sb := _play_btn.get_theme_stylebox(k).duplicate() as StyleBox
		sb.content_margin_left = side
		sb.content_margin_right = 16.0
		if has_progress:
			sb.content_margin_bottom += line
		_play_btn.add_theme_stylebox_override(k, sb)
	left.add_child(_play_btn)
	if has_progress:
		var next := UI.label(Loc.pick(Data.next_episode().get("title", "")), 20, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		next.name = "NextLesson"
		next.mouse_filter = Control.MOUSE_FILTER_IGNORE
		next.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var body: Font = UI.ACCESS.font(UI.FONT_BODY, "body")
		var small := UI.fs(20)
		while small > UI.T_CAPTION and body.get_string_size(next.text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > width - 34.0:
			small -= 1  # large text: a long title a little smaller rather than cut short
		next.add_theme_font_size_override("font_size", small)
		next.offset_transform_enabled = true
		_play_btn.add_child(next)
		next.set_anchors_preset(Control.PRESET_FULL_RECT)
		next.offset_left = 16.0
		next.offset_right = -16.0
		next.offset_top = h - line - 14.0
		next.offset_bottom = -14.0
		_play_btn.draw.connect(func():  # the line goes down with the face
			var down := _play_btn.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
			next.offset_transform_position = Vector2(0, 4.0 if down else 0.0))
	_gap(left, 12)


func _build_nav(left: VBoxContainer) -> Control:
	var nav := HBoxContainer.new()
	nav.name = "Nav"
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_theme_constant_override("separation", 12)
	left.add_child(nav)
	for it: Array in [["map", "red", "mn_map", "journey"], ["drum", "indigo", "hub_btn", "explore"], ["gear", "", "btn_settings", "settings"]]:
		var route: String = it[3]
		var b := UI.button_icon(it[0], Loc.t(it[2]), func(): Fx.goto(route, {"back": "menu"}), Vector2(0, 60))
		if it[1] != "":
			UI.tone(b, it[1])
		b.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		b.add_theme_font_size_override("font_size", UI.fs(20))
		nav.add_child(b)
	return nav


## The scholar's title, the day's cards and the window tools.
func _show_more(on: bool) -> void:
	_more = on
	for c in _extras:
		c.visible = on
	UI.selected(_more_btn, on)
	_link_focus()


## Language and search on the first line, the quieter window tools on a line of their own.
func _build_utilities(right: VBoxContainer) -> void:
	var row := _tool_row("Utilities")
	right.add_child(row)
	for l: String in ["vi", "en"]:
		var b := UI.button(l.to_upper(), _set_language.bind(l), Vector2(70, 56))
		row.add_child(b)
		UI.selected(b, Loc.lang == l)
	var search := UI.button_icon("search", "", func(): Fx.goto("search", {"back": "menu"}), Vector2(64, 56))
	search.name = "Search"
	search.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	search.set_meta("tip", Loc.t("sr_btn"))
	row.add_child(search)
	_more_btn = UI.button_icon("down", Loc.t("mn_more"), func(): _show_more(not _more), Vector2(0, 56))
	_more_btn.name = "MoreTools"
	_more_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more_btn.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	_more_btn.set_meta("tip", Loc.t("mn_more_tip"))
	row.add_child(_more_btn)
	var system := _tool_row("System")
	if DisplayServer.get_name() != "headless":
		if Platform.can_fullscreen():
			system.add_child(_small_tool(Loc.t("menu_full"), _fullscreen))
		if Platform.install_mode() != "":
			system.add_child(_small_tool(Loc.t("menu_install"), func():
				if not WebShare.install():
					Fx.main.toast(Loc.t("menu_install_na"))))
		if Platform.can_quit():
			system.add_child(_small_tool(Loc.t("mn_quit"), func():
				Save.save()
				get_tree().quit()))
	if system.get_child_count() > 0:
		_gap(right, 12)
		right.add_child(system)
		_extras.append(system)
	else:
		system.free()
	if Features.SCHOOL and Save.in_class():  # a pupil who joined a lesson still gets a way back to it
		_gap(right, 12)
		var b := UI.button_icon("people", "%s: %s" % [Loc.t("cl_class_btn"), Save.get_v("class_lesson", "")], func(): Fx.goto("classroom", {"mode": "class"}))
		UI.tone(b, "jade")
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		right.add_child(b)


func _tool_row(node_name: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = node_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = FlowContainer.ALIGNMENT_END
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	return row


func _small_tool(text: String, cb: Callable) -> Button:
	var b := UI.quiet(UI.button(text, cb))
	b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	return b


## Scholar rank from progress (real titles of the old examination system). The counts wait until there is something to count.
func _build_rank(right: VBoxContainer, width: float) -> void:
	_gap(right, 12)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	var lines: Array = [["%s: %s" % [Loc.t("rank_label"), Loc.t(_rank_key)], UI.GOLD_LIGHT, UI.FONT_STRONG, "strong"]]
	if _has_progress():
		lines.append(["%d/%d %s   •   %d/%d %s" % [(Save.get_v("done") as Dictionary).size(), Data.episodes.size(), Loc.t("rank_eps"), (Save.d["codex"] as Array).size(), Data.codex.size(), Loc.t("rank_cards")], UI.PAPER, UI.FONT_BODY, "body"])
	for it: Array in lines:
		var font: Font = UI.ACCESS.font(it[2], it[3])
		var l := UI.label(it[0], UI.T_CAPTION, it[1], HORIZONTAL_ALIGNMENT_RIGHT, false)
		l.add_theme_font_override("font", font)
		if font.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(UI.T_CAPTION)).x > width - 36.0:  # large text
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = width - 36.0
		vb.add_child(l)
	var chip := UI.lacquer(vb)
	chip.name = "RankChip"
	_pad(chip, 16, 7)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(chip)
	_extras.append(chip)


## The tray: a lacquer tab and as many whole cards as fit; a lacquer cap at the end turns to the next ones.
func _build_today(root: VBoxContainer, widest: float) -> void:
	var push := Control.new()
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(push)
	var shift := MarginContainer.new()
	shift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shift.add_theme_constant_override("margin_left", int(TRAY_INDENT))
	root.add_child(shift)
	_extras.append(shift)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 4)
	shift.add_child(line)
	var tray := _column(line)
	tray.name = "Today"
	tray.add_theme_constant_override("separation", -4)  # the cards stand on the foot of the tab
	tray.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var word := UI.label(Loc.t("mn_today"), UI.T_CAPTION, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false)
	word.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	var tab := UI.lacquer(word)
	tab.name = "TodayTab"
	var sb := _pad(tab, 16, 3)
	sb.content_margin_bottom = 6.0
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.border_width_bottom = 0
	var tab_row := MarginContainer.new()
	tab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_row.add_theme_constant_override("margin_left", 14)
	tab_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tab_row.add_child(tab)
	tray.add_child(tab_row)
	load("res://src/ui/home_strip.gd").build(tray, true)  # build() adds the strip to its parent itself
	var strip := tray.get_node("HomeStrip") as ScrollContainer
	var cap := _more_cap(strip)
	var fit := _tray_width(strip.get_child(0), widest, cap.get_combined_minimum_size().x + 4.0)
	tray.custom_minimum_size.x = fit.x
	if fit.y > 0.0:
		line.add_child(cap)
	else:
		cap.free()


## x: width of the whole cards that fit in `widest`; y: 1 when cards are left over and the cap needs its room.
func _tray_width(row: Control, widest: float, cap: float) -> Vector2:
	var x := 6.0  # the strip keeps this much on both sides for the focus ring
	var best := 0.0
	for c: Control in row.get_children():
		x += c.get_combined_minimum_size().x
		if x + 6.0 + cap <= widest or best == 0.0:
			best = x + 6.0
		x += 10.0
	return Vector2(x - 4.0, 0) if x - 4.0 <= widest else Vector2(best, 1)


## "More" for a mouse or a tap. Not a focus stop: the arrow keys already walk through every card.
func _more_cap(strip: ScrollContainer) -> Control:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	var arrow := TextureRect.new()
	arrow.texture = UI.icon_tex("next", 28, UI.GOLD)
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(arrow)
	var word := UI.label(Loc.pick({"vi": "Thêm", "en": "More"}), UI.T_CAPTION, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	word.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	vb.add_child(word)
	var plate := UI.lacquer(vb)
	_pad(plate, 10, 6)
	plate.custom_minimum_size = Vector2(68, 116)  # a card with its side band
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			plate.accept_event()
			Sfx.play("click")
			_turn_tray(strip))
	var cap := MarginContainer.new()
	cap.name = "More"
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_vertical = Control.SIZE_SHRINK_END
	cap.add_theme_constant_override("margin_bottom", 4)
	cap.add_child(plate)
	return cap


## Brings the first card that is not fully in view to the left edge; after the last one, back to the start.
func _turn_tray(strip: ScrollContainer) -> void:
	var seen := strip.scroll_horizontal + strip.size.x - 12.0
	var to := 0
	for c: Control in strip.get_child(0).get_children():
		if c.position.x + c.size.x > seen + 1.0 and int(c.position.x) > strip.scroll_horizontal:
			to = int(c.position.x)
			break
	if UI.ACCESS.reduce_motion():
		strip.scroll_horizontal = to
	else:
		strip.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(strip, "scroll_horizontal", to, UI.T_BASE)


func _column(parent: Control) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 0)
	parent.add_child(vb)
	return vb


func _gap(vb: VBoxContainer, h: float) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size.y = h
	vb.add_child(c)


## Own copy of a kit plate's box, with other margins.
func _pad(p: PanelContainer, h: float, v: float) -> StyleBoxFlat:
	var sb := p.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.content_margin_left = h
	sb.content_margin_right = h
	sb.content_margin_top = v
	sb.content_margin_bottom = v
	p.add_theme_stylebox_override("panel", sb)
	return sb


## Arrow keys: mode tag < Play > entries > tray, and Play > tools on the right. The strip chains its own cards.
func _link_focus() -> void:
	var nav := find_child("Nav", true, false).get_children()
	var tools := find_child("Utilities", true, false).get_children()
	var cards: Array = find_child("HomeStrip", true, false).get_child(0).get_children() if _more else []
	_play_btn.focus_neighbor_bottom = _play_btn.get_path_to(nav[0])
	_play_btn.focus_neighbor_right = _play_btn.get_path_to(tools[0])
	_play_btn.focus_neighbor_top = _play_btn.get_path_to(_mode_btn)
	_mode_btn.focus_neighbor_bottom = _mode_btn.get_path_to(_play_btn)
	_mode_btn.focus_neighbor_right = _mode_btn.get_path_to(tools[0])
	tools[0].focus_neighbor_left = tools[0].get_path_to(_play_btn)
	for b: Control in nav:
		b.focus_neighbor_top = b.get_path_to(_play_btn)
		b.focus_neighbor_bottom = b.get_path_to(cards[0]) if not cards.is_empty() else NodePath("")
	for c: Control in cards:
		c.focus_neighbor_top = c.get_path_to(nav[0])


# ---- motion --------------------------------------------------------------------------------------

## First visit per launch: the name is printed in three passes and the controls rise. Input is live from the first frame.
func _enter() -> void:
	var still: bool = UI.ACCESS.reduce_motion()
	var was := _last_rank
	_last_rank = [str(Save.path), _rank_key]
	if not _printed and not still:
		if _logo.has_theme_color_override("font_shadow_color"):
			_logo.add_theme_color_override("font_color", Color(UI.PAPER, 0.0))
			_logo.add_theme_color_override("font_outline_color", Color(UI.INK, 0.0))
			var tw := create_tween()
			tw.tween_interval(PASS)
			tw.tween_callback(_logo.add_theme_color_override.bind("font_color", UI.PAPER))
			tw.tween_interval(PASS)
			tw.tween_callback(_logo.add_theme_color_override.bind("font_outline_color", UI.INK))
		var seal_at := create_tween()
		_seal.modulate.a = 0.0
		seal_at.tween_interval(PASS * 3.0)
		seal_at.tween_callback(func():
			_seal.modulate.a = 1.0
			UI.stamp(_seal))
		var delay := 0.12
		for n: String in ["ModeRow", "Play", "Nav", "Utilities", "System", "RankChip", "Today", "More"]:
			var c := find_child(n, true, false) as Control
			if c != null and c.is_visible_in_tree():
				UI.enter(c, "rise", delay)
				delay += 0.03
	elif was.size() == 2 and was[0] == _last_rank[0] and str(was[1]) < _rank_key:  # a new title since the last visit
		Sfx.play("mastery")
		UI.stamp(_seal)
	_printed = true
	set_process_input(false)
	if not still and DisplayServer.get_name() != "headless":
		_pulse = Timer.new()
		_pulse.name = "Pulse"
		_pulse.one_shot = true
		_pulse.wait_time = PULSE_WAIT
		_pulse.timeout.connect(_pulse_play)
		add_child(_pulse)
		_pulse.start()
		set_process_input(true)


## Two slow breaths of the red block, once per visit; any input ends the wait or the breath.
func _pulse_play() -> void:
	_pulse_tw = _play_btn.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_btn.set_meta("tw", _pulse_tw)  # the button's own hover / press motion takes over from here
	for i in 2:
		_pulse_tw.tween_property(_play_btn, "offset_transform_scale", Vector2(1.04, 1.04), 0.25)
		_pulse_tw.tween_property(_play_btn, "offset_transform_scale", Vector2.ONE, 0.25)
	_pulse_tw.tween_callback(set_process_input.bind(false))


func _input(_e: InputEvent) -> void:
	set_process_input(false)
	_pulse.stop()
	if _pulse_tw != null and _pulse_tw.is_running():
		_pulse_tw.kill()
		_play_btn.offset_transform_scale = Vector2.ONE


# ---- actions -------------------------------------------------------------------------------------

func _has_progress() -> bool:
	return (Save.get_v("done") as Dictionary).size() > 0 or int(Save.get_v("runs", 0)) > 0


func _set_language(l: String) -> void:
	if Loc.lang == l:
		return
	Loc.set_language(l)
	Save.set_v("lang", l)
	Fx.goto("menu")


func _fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


## One press = into the next lesson, the way the player likes to play (learn.gd): with its story, or straight to the battle.
func _play() -> void:
	Learn.play_next(args)


# ---- the two ways to play ------------------------------------------------------------------------

## The choice: two equal cards, the current one marked. In a class it only says why the mode stays.
func _open_modes() -> void:
	if Learn.locked(args):
		var ok := UI.button(Loc.t("gallery_close"), _close_sheet, Vector2(180, 56))
		_open_sheet(Loc.t("learn_set"), Loc.t("learn_locked"), [ok], _close_sheet)
		return
	var on := Learn.on(args)
	var list := [_mode_card(false, not on), _mode_card(true, on)]
	_open_sheet(Loc.t("learn_q"), Loc.t("learn_set_note"), list, _keep_mode, list[1 if on else 0])


## The same picture card as on the first-run ticket (first_run.gd); the current way is ticked.
func _mode_card(study: bool, current: bool) -> Button:
	var key := "learn_study" if study else "learn_play"
	var first_run: GDScript = load("res://src/ui/first_run.gd")
	var b := UI.button("", _choose.bind(study), MODE_CARD)
	b.name = "Study" if study else "JustPlay"
	var faces: Dictionary = UI._button_boxes()
	for k: String in faces:
		b.add_theme_stylebox_override(k, faces[k])
	UI.tone(b, "jade" if study else "red")
	UI.selected(b, current)
	b.text = ("✔ " if current else "") + Loc.t(key)
	b.icon = first_run.painting(str(first_run.ART[key]))
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_font_override("font", UI.title_font())
	b.add_theme_font_size_override("font_size", UI.fs(UI.T_H2))
	var note := UI.label(Loc.t(key + "_d"), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	note.name = "Sub"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.offset_transform_enabled = true
	var px := UI.fs(UI.T_CAPTION)
	var h := ceilf(note.get_theme_font("font").get_multiline_string_size(note.text, HORIZONTAL_ALIGNMENT_CENTER, MODE_CARD.x - 24.0, px).y) + 6.0
	b.set_meta("room", Vector2(4, h))
	first_run.pad_faces(b)
	b.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	note.offset_left = 12.0
	note.offset_right = -12.0
	note.offset_top = -h - 12.0
	note.offset_bottom = -12.0
	b.draw.connect(first_run.follow.bind(b, note, UI.INK, UI.PAPER_LIGHT))
	return b


## Shown once to a player who knew the game before there was a choice.
func _open_notice() -> void:
	if _sheet != null or not is_inside_tree() or not Learn.notice_due():
		return
	var keep := UI.button(Loc.t("learn_notice_keep"), _keep_mode, Vector2(220, 56))
	var try := UI.button(Loc.t("learn_notice_try"), _choose.bind(false), Vector2(220, 56))
	keep.name = "Keep"
	try.name = "Try"
	_open_sheet(Loc.t("learn_notice_title"), Loc.t("learn_notice"), [keep, try], _keep_mode)
	_sheet.set_meta("from", Time.get_ticks_msec() + NOTICE_GUARD)


func _open_sheet(title: String, text: String, btns: Array, cancel: Callable, first: Button = null) -> void:
	if _sheet != null:
		return
	var sheet := Sheet.new()
	sheet.name = "ModeSheet"
	sheet.color = UI.SCRIM
	sheet.cancel = cancel
	_sheet = sheet
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(mid)
	UI.full(mid)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S4)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, UI.S4 if side != "top" else UI.S1)
	pad.add_child(vb)
	mid.add_child(UI.panel(pad))
	vb.add_child(UI.heading(title))
	var row := HBoxContainer.new()
	row.name = "Choices"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S4)
	for b: Button in btns:
		row.add_child(b)
	var note := UI.label(text, UI.T_BODY)
	note.custom_minimum_size.x = maxf(560.0, row.get_combined_minimum_size().x)
	vb.add_child(note)
	vb.add_child(row)
	add_child(sheet)
	UI.full(sheet)
	if _pulse != null:
		_pulse.stop()
	for i in btns.size():  # arrows, Tab and the stick stay in the sheet
		var b: Button = btns[i]
		b.focus_neighbor_left = b.get_path_to(btns[maxi(i - 1, 0)])
		b.focus_neighbor_right = b.get_path_to(btns[mini(i + 1, btns.size() - 1)])
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")
		b.focus_next = b.get_path_to(btns[(i + 1) % btns.size()])
		b.focus_previous = b.get_path_to(btns[(i - 1 + btns.size()) % btns.size()])
	(first if first != null else btns[0] as Button).grab_focus()
	UI.enter(sheet, "fade")


func _too_early() -> bool:
	return _sheet != null and Time.get_ticks_msec() < int(_sheet.get_meta("from", 0))


func _close_sheet() -> void:
	if _sheet == null:
		return
	_sheet.queue_free()
	_sheet = null
	_mode_btn.grab_focus()


## Closed without a change. The notice, if it was still to come, is not needed any more.
func _keep_mode() -> void:
	if _too_early():
		return
	if Learn.notice_due():
		Learn.notice_done()
	_close_sheet()


## The screen is built again for the other way to play: tag, Play and the tray.
func _choose(study: bool) -> void:
	if _too_early():
		return
	var same := Learn.on(args) == study
	Learn.set_on(study)
	_close_sheet()
	if not same:
		Fx.goto("menu")


## The dark layer under a sheet. A tap beside the sheet, Esc or B closes it.
class Sheet extends ColorRect:
	var cancel: Callable

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			cancel.call()

	func _input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			cancel.call()
