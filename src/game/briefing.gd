extends Control
## Pre-battle briefing: episode title, objective, side objective, a small map of the
## battlefield (terrain, hero start, place to defend, where the enemy comes from) and a
## formation choice for the allied troops, laid out as a war-council table (docs/ui/07).
## run.gd adds it to its HUD layer while run.state == "intro" (nothing moves), and starts the
## battle when done() fires.
##
## It opens as a poster: painting, map, one short order, the side goal as a picture with a number, Start; play and learn
## also has the three formations. Everything else (the whole goal, the story so far, the key of the map, difficulty, two
## players, the choice of side goals) is one tap away behind "i", see show_details(). While the controls practice is
## still ahead there is only the poster without side goal and "i". The hotkeys of hidden buttons do nothing.
## Keys: 1 / 2 / 3 pick a formation, I turns the details on and off, Enter or Space starts. Buttons are big for touch.
## Arrows, Tab, the D-pad and the stick move between all buttons; Enter or gamepad A presses the one with the ring.
## The order (follow, line, ambush) matches the in-battle order keys 1 Follow / 2 Hold, so a
## key means the same thing before and during the battle.
## Dev: --brief=<ambush|line|follow> picks that formation by itself after a moment.

signal done(choice: String)

const StoryBridge := preload("res://src/core/story_bridge.gd")
const Diff := preload("res://src/core/difficulty.gd")
const CoopLogic := preload("res://src/core/coop_logic.gd")
const Platform := preload("res://src/core/platform.gd")
const ACCESS := preload("res://src/core/access.gd")
const SKIN := preload("res://src/ui/ui_skin.gd")
const ART := preload("res://src/game/briefing_art.gd")
const BriefingMap := preload("res://src/game/briefing_map.gd")
const CHOICES := ["follow", "line", "ambush"]
const Learn := preload("res://src/core/learn.gd")
const Words := preload("res://src/core/brief_words.gd")
const TruthBadge := preload("res://src/ui/truth_badge.gd")
## Picture of a side goal on the poster; "flag" and "star" are for people and moves without a picture of their own.
const GOAL_ICONS := {"rescue": "people", "officers": "flag", "keep_allies": "shield", "no_hurt_target": "home",
	"scrolls": "scroll", "snag": "stake", "dodge": "star", "finisher": "star"}
const SIDE_MERIT := 15             # what run.gd gives for the side goal
## must match army.gd: it looks for a hiding place in rings up to this far from the hero
const AMBUSH_SEARCH := 720.0
const SHEET_PAD := 36.0  # left + right margin of the paper sheet
const GAP := 24.0        # between the orders and the map
const POSTER_MAP := 372.0
const ORDER_SIZE := 38
const DIP := 0.12        # the description fades in after a change

var run
var choice := "follow"
var has_army := false
var simple := false                 # first battle: controls practice still ahead
var details := false                # the long form is open; the poster otherwise
var can_ambush := false
var hide_spot := Vector2.INF       # nearest hidden spot (forest / reeds / tall grass), same search as army.gd
var face := Vector2.RIGHT          # where the enemy comes from, seen from the hero's start
var _go: Button = null
var _more: Button = null           # "i"; null in the first battle
var _btns: Dictionary = {}         # choice -> Button
var _desc: Label                   # what the chosen formation does
var _keys: Label                   # in-battle order keys; null without a keyboard
var _map: Control                  # briefing_map.gd
var _pan: Control
var _closed := false
var _goal_btns: Dictionary = {}    # offered goal kind ("dodge", ... or the episode goal) -> Button
var _legend_box: Container = null
var _legend_wraps := false         # a narrow key beside the map: long names go on a second line
var _pictured := false             # the episode's picture is on the sheet already
var _content := 0.0                # width inside the sheet


func open(run_node) -> void:
	run = run_node
	has_army = run.army != null and not run.tide_mode and int(run.army.alive_count()) > 0
	# the same condition run.gd uses to start the practice
	simple = run.has_method("_update_tutorial") and not bool(Save.get_v("tutorial_off", false)) \
			and not (Save.d["seen"] as Array).has("tutorial_controls")
	_find_hide_spot()
	face = _enemy_face()
	choice = "follow"
	UI.full(self)
	theme = UI.make_theme()  # the HUD CanvasLayer does not inherit the main UI theme
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_paint_choice()
	_map.refresh(true)  # arrows grow, allies walk out to their posts
	# load the battle music here, one loop per frame, while this still screen is up (10-50 ms a loop on the web, which
	# would show as a stutter in the fight); win and lose wait for the first panel (run.gd)
	Music.prewarm([Music.mood_for_episode(str(run.ep.get("id", ""))), "boss"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--brief="):
			get_tree().create_timer(1.2).timeout.connect(_auto_pick.bind(a.substr(8)))


## Dev (--brief=<choice>): pick a formation and start, for screenshot runs.
func _auto_pick(want: String) -> void:
	if has_army and CHOICES.has(want) and (want != "ambush" or can_ambush):
		_select(want)
	_finish()


# ---------------------------------------------------------------- layout
## Orders on the left, map with the formation tablets on the right, what the choice means and Start below.
## Tree order is focus order: chips, side goals, formations, Start.
func _build() -> void:
	var dim := ColorRect.new()
	dim.color = UI.SCRIM
	UI.full(dim)
	add_child(dim)
	UI.enter(dim, "fade")
	resized.connect(_fit)
	_pad_keys(true)
	_build_sheet()


## Gamepad A presses buttons here. main.gd takes that away for a battle, where A is the dash.
func _pad_keys(on: bool) -> void:
	if Fx.main != null and Fx.main.has_method("_pad_menu_keys"):
		Fx.main._pad_menu_keys(on)


## "i" pressed. A keyboard or gamepad player stays on it, to close the details the same way.
func _toggle_details() -> void:
	var stay := not _last_pointer and _more.has_focus()
	show_details(not details)
	if stay:
		_more.grab_focus.call_deferred()   # after the new sheet has given it to Start
	else:
		_after_click()


## The side goal on the poster pressed: on to the list of goals.
func _open_goals() -> void:
	show_details(true)
	var row: Button = _goal_btns.get(str(run.side.get("kind")))
	if row != null and not _last_pointer:
		row.grab_focus.call_deferred()


## Poster or long form. The choices made so far stay; only the sheet is laid out again.
func show_details(on: bool) -> void:
	if simple or on == details or _closed:
		return
	details = on
	if _dip != null:
		_dip.kill()
	remove_child(_pan)
	_pan.queue_free()
	_btns = {}
	_goal_btns = {}
	_desc = null
	_keys = null
	_legend_box = null
	_legend_wraps = false
	_pictured = false
	_chip = null
	_coop_chip = null
	_build_sheet()
	_paint_choice()
	_map.refresh(false)


func _build_sheet() -> void:
	# Phones play battles on the same 1280 x 720 canvas; the wide sheet is for hosts that give the whole screen.
	var wide := _room().x >= 1500.0
	var sheet := 1440.0 if wide else 1240.0
	_content = sheet - SHEET_PAD
	var plain_type := UI.fs(UI.T_CAPTION) <= UI.T_CAPTION and not ACCESS.dyslexia()  # larger words need wider goal rows
	var left_w := 660.0 if wide else (500.0 if plain_type else 540.0)
	var right_w := _content - GAP - left_w

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", UI.S2)
	var pan := UI.panel(root)
	pan.custom_minimum_size = Vector2(sheet, 0)
	add_child(pan)
	pan.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pan.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pan.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pan = pan
	# with "large text" or a long objective the panel can be taller than the screen
	pan.resized.connect(_fit)

	_build_head(root)
	var fret := UI.band("fret", UI.RED, 16)
	if fret.texture != null:  # whole tiles only: a cut one looks like a mistake
		fret.custom_minimum_size.x = floorf(_content / fret.texture.get_width()) * fret.texture.get_width()
		fret.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(fret)
	var plain := not Learn.on(run.args)
	if not details:
		root.add_theme_constant_override("separation", UI.S4)
		_build_poster(root, left_w, right_w)
		UI.enter(pan, "rise")
		return
	if plain:
		_build_context(root)
	var before := "" if plain else StoryBridge.previous(str(run.ep.get("id", "")))
	if before != "":
		root.add_child(UI.label(Loc.t("sl_previous") + ": " + before, UI.T_CAPTION, UI.INDIGO))

	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", int(GAP))
	root.add_child(mid)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(left_w, 0)
	left.add_theme_constant_override("separation", UI.S3)
	mid.add_child(left)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(right_w, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", UI.S2)
	mid.add_child(right)
	_build_map(right, right_w)
	_build_orders(left, left_w - UI.PARTS.CARD_PAD * 2.0)
	if has_army:
		_build_formations(right)
	_build_foot(root, wide)
	UI.enter(pan, "rise")


## The painting and the map side by side, one order in large type, Start.
func _build_poster(root: VBoxContainer, left_w: float, right_w: float) -> void:
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", int(GAP))
	root.add_child(mid)
	var pic := _picture(Vector2(left_w, 300))
	if pic != null:
		mid.add_child(pic)
	_map = BriefingMap.new()
	_map.b = self
	var w := right_w if pic != null else _content
	var plate := BriefingMap.PLATE
	_map.custom_minimum_size = Vector2(w, clampf((w - plate) * float(run.WH) / float(run.WW), 240.0, POSTER_MAP) + plate)
	mid.add_child(_map)

	var side := _side_chip()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(GAP))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", UI.S1)
	row.add_child(words)
	var kind := Words.order_kind(run.ep)
	if kind != "":
		var chip := TruthBadge.make(kind, _t("brief_kind_" + kind))
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if side == null else Control.SIZE_SHRINK_BEGIN
		words.add_child(chip)
	var text := UI.heading(Words.order(run.ep), UI.T_H2, UI.INK)
	text.name = "Order"
	text.add_theme_font_size_override("font_size", ORDER_SIZE)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if side == null else HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(text)
	if side != null:
		row.add_child(side)
	root.add_child(UI.card(row))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(GAP))
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	var air := MarginContainer.new()  # the gold ring around Start keeps clear of the sheet's red rule
	air.add_theme_constant_override("margin_bottom", UI.S3)
	air.add_child(foot)
	root.add_child(air)
	if has_army and not simple and Learn.on(run.args):
		foot.add_child(_formation_row())
		_add_go(foot, 340.0)
	else:
		_add_go(foot, 440.0)
	# one column for up / down: "i", the side goal if there is one, the bottom row
	var above: Button = side if side != null else _more
	if above == null:
		return
	if side != null:
		_link(_more, side)
	for b: Button in _btns.values() + [_go]:
		b.focus_neighbor_top = b.get_path_to(above)
	_link(above, _go)


static func _link(upper: Button, lower: Button) -> void:
	upper.focus_neighbor_bottom = upper.get_path_to(lower)
	lower.focus_neighbor_top = lower.get_path_to(upper)


## The side goal on the poster: its picture, how many, and the merit it is worth. A tap opens the details, where it is
## written out and can be changed. null when this battle has none.
func _side_chip() -> Button:
	if simple or run.side == null or str(run.side.get("kind")) == "":
		return null
	var kind := str(run.side.get("kind"))
	var b := UI.quiet(UI.button("", _open_goals, Vector2(0, 64)))
	b.name = "SideGoal"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("tip", str(run.side.title()) if run.side.has_method("title") else "")
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S2)
	row.add_child(_goal_icon(str(GOAL_ICONS.get(kind, "star")), 34.0))
	var want := ">%d%%" % _side_num("pct") if kind == "no_hurt_target" else "×%d" % _side_num("n")
	for it: Array in [[want, null], ["+%d" % SIDE_MERIT, "coin"]]:
		if it[1] != null:
			var gap := Control.new()
			gap.custom_minimum_size.x = UI.S2
			row.add_child(gap)
			row.add_child(_goal_icon(it[1], 28.0))
		var l := UI.label(it[0], UI.T_H3, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		l.add_theme_font_override("font", ACCESS.font(UI.FONT_STRONG, "strong"))
		row.add_child(l)
	b.add_child(row)
	UI.full(row)
	b.custom_minimum_size.x = row.get_combined_minimum_size().x + 40.0
	row.minimum_size_changed.connect(func(): b.custom_minimum_size.x = row.get_combined_minimum_size().x + 40.0)
	return b


func _side_num(key: String) -> int:
	var v: Variant = run.side.get(key)
	return int(v) if v != null else 0


static func _goal_icon(kind: String, px: float) -> Control:
	if kind == "flag":
		var c := Control.new()
		c.custom_minimum_size = Vector2(px, px)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.draw.connect(func():
			var cloth := PackedVector2Array([Vector2(0.24, 0.08) * px, Vector2(0.92, 0.30) * px, Vector2(0.24, 0.54) * px])
			c.draw_colored_polygon(cloth, UI.RED)
			cloth.append(cloth[0])
			c.draw_polyline(cloth, UI.INK, 2.0, true)
			c.draw_line(Vector2(0.24, 0.04) * px, Vector2(0.24, 0.96) * px, UI.INK, 3.0, true))
		return c
	if kind in ["shield", "stake", "coin"]:
		var c := UI.icon(kind, px)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return c
	var t := TextureRect.new()
	t.texture = UI.icon_tex(kind, int(px), UI.INK)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## The episode's painting as a print in the same frame as the map, or null when there is none.
func _picture(least: Vector2) -> Control:
	var art: Variant = run.ep.get("art", {})
	var tex: Texture2D = Fx.tex_thumb(str(art.get("card", "")), 640) if art is Dictionary else null
	if tex == null:
		return null
	_pictured = true
	return ART.print_of(tex, least)


## Just play: what this battle is about, and the way to the whole story for who wants it.
func _build_context(root: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	root.add_child(row)
	var line := UI.label(Words.context(run.ep), UI.T_BODY, UI.INK)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.resized.connect(_even_lines.bind(line))
	row.add_child(line)
	if run.args.has("mutators"):  # the story would drop the challenge
		return
	if str(run.args.get("difficulty", Diff.current())) != Diff.current():  # one battle on another difficulty: the story would drop that
		return
	var to := Learn.story_route(str(run.ep.get("id", "")))
	var hear := UI.quiet(UI.button_icon("book", _t("learn_hear"), func(): Fx.goto(to[0], to[1]), Vector2(0, 56)))
	hear.name = "HearStory"
	hear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hear)


## A sentence a little too long for one line breaks near its middle, not before the last word.
func _even_lines(l: Label) -> void:
	var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	if l.text.contains("\n") or w <= l.size.x or w > l.size.x * 1.5:
		return
	var at := l.text.find(" ", l.text.length() / 2)
	if at > 0:
		l.text = l.text.substr(0, at) + "\n" + l.text.substr(at + 1)


## Size of the place we are shown in, also before the first layout.
func _room() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


## Title and year, chips on the right. The title gives way in steps (smaller, year below, two lines), never cut.
func _build_head(root: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S4)
	root.add_child(head)
	var title := Loc.pick(run.ep.get("title", ""))
	var when := Loc.pick(run.ep.get("year", "")) if details or Learn.on(run.args) else ""
	var yr := UI.label(when, UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
	var chips := HBoxContainer.new()
	head.add_child(chips)  # in the tree first: widths are only true with the theme's fonts
	chips.add_theme_constant_override("separation", UI.S3)
	if details:
		_build_chips(chips)
	if not simple:
		_more = UI.button("i", _toggle_details, Vector2(56, 56))
		_more.name = "Details"
		_more.add_theme_font_override("font", ACCESS.font(UI.FONT_STRONG, "strong"))  # the title face would make it a Roman one
		_more.add_theme_font_size_override("font_size", UI.fs(UI.T_H2))
		_more.set_meta("tip", _t("brief_details"))
		UI.selected(_more, details)
		chips.add_child(_more)
	var free := _content
	if chips.get_child_count() > 0:
		free -= chips.get_combined_minimum_size().x + UI.S4
	var h1 := UI.heading(title, UI.T_H1)
	var big_w := _text_w(h1, h1.get_theme_font("font"))
	var side := _text_w(yr, ACCESS.font(UI.FONT_BODY, "body")) + UI.S4
	var name_l := h1
	if big_w + side > free:
		name_l = UI.heading(title, UI.T_H2)
		h1.free()
	var name_w := _text_w(name_l, name_l.get_theme_font("font"))
	if name_w > free:
		name_l.add_theme_font_size_override("font_size", UI.T_H3)
		name_w = _text_w(name_l, name_l.get_theme_font("font"))
	var one_row := name_w + side <= free
	UI.misprint(name_l)
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF if name_w <= free else TextServer.AUTOWRAP_WORD_SMART
	var names: BoxContainer = HBoxContainer.new() if one_row else VBoxContainer.new()
	names.add_theme_constant_override("separation", UI.S4 if one_row else 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_BEGIN if one_row else BoxContainer.ALIGNMENT_CENTER
	names.add_child(name_l)
	names.add_child(yr)
	if one_row:
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		yr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	head.move_child(names, 0)
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER


static func _text_w(l: Label, font: Font) -> float:
	return font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


## Heading in the first of these sizes that needs no more than `lines` lines in width `w`; the last one may wrap on.
static func _heading(text: String, sizes: Array, color: Color, w: float, lines: int) -> Label:
	var font := ACCESS.font(UI.FONT_STRONG, "strong")
	for token: int in sizes:
		var fs := UI.fs(token)
		var h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w - 2.0, fs).y
		if token == sizes[-1] or h < font.get_height(fs) * (lines + 0.5):
			return UI.heading(text, token, color)
	return null


func _build_orders(left: VBoxContainer, w: float) -> void:
	var offered: Array = run.side.offers() if run.side != null and run.side.has_method("offers") else []
	var goal := VBoxContainer.new()
	goal.add_theme_constant_override("separation", UI.S1)
	goal.alignment = BoxContainer.ALIGNMENT_CENTER
	if offered.is_empty() and not _pictured and UI.fs(UI.T_CAPTION) <= 21:  # with no list of goals there is room for a picture
		var pic := _picture(Vector2(0, 104))
		if pic != null:
			pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
			goal.add_child(pic)
	goal.add_child(UI.heading(_t("brief_goal"), UI.T_BODY))
	goal.add_child(_heading(Loc.pick(run.ep.get("objective", "")), [UI.T_H3, UI.T_BODY], UI.INK, w, 2))
	var goal_card := UI.card(goal)
	goal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL  # the two columns end on one line
	left.add_child(goal_card)
	var side_t := str(run.side.title()) if run.side != null and run.side.has_method("title") else ""
	if offered.is_empty() and side_t == "":
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UI.S2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(UI.card(box))
	if not offered.is_empty():
		_build_goals(box, offered, w)
		return
	box.add_child(UI.heading(_t("brief_side"), UI.T_BODY))
	box.add_child(UI.label(side_t, UI.T_BODY, UI.GREEN))
	box.add_child(UI.label(_t("brief_side_note"), UI.T_CAPTION, UI.INK_SOFT))


func _build_map(right: VBoxContainer, w: float) -> void:
	var m: Control = BriefingMap.new()
	m.b = self
	_map = m
	var plate := BriefingMap.PLATE
	var shape: float = float(run.WW) / float(run.WH)
	var narrowest := 6.5 * UI.fs(UI.T_CAPTION) + ART.SWATCH + 6.0
	for tall: float in [288.0, 264.0]:  # the key beside the map leaves the map more height
		var side_w := w - tall * shape - plate - UI.S4
		if side_w < narrowest or not has_army:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S4)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right.add_child(row)
		m.custom_minimum_size = Vector2(roundf(tall * shape), tall) + Vector2(plate, plate)
		m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(m)
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", UI.S3)
		row.add_child(side)
		var pic: Control = _picture(Vector2(0, 120)) if side_w >= 320.0 else null  # a tall, thin battlefield
		if pic != null:
			pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
			side.add_child(pic)
		_legend_wraps = side_w < 320.0
		_add_legend(side)
		return
	# nothing under the map: it may use that room
	var most := 264.0 if has_army else 330.0
	m.custom_minimum_size = Vector2(w, clampf((w - plate) / shape, 180.0, most) + plate)
	right.add_child(m)
	_add_legend(right)


func _add_legend(to: VBoxContainer) -> void:
	if _legend_wraps:
		_legend_box = VBoxContainer.new()
		_legend_box.add_theme_constant_override("separation", 6)
	else:
		_legend_box = HFlowContainer.new()
		_legend_box.add_theme_constant_override("h_separation", 20)
		_legend_box.add_theme_constant_override("v_separation", UI.S1)
	to.add_child(_legend_box)
	_refresh_legend()


func _build_formations(right: VBoxContainer) -> void:
	right.add_child(UI.heading(_t("brief_pick" if Platform.show_keys() else "brief_pick_touch") % int(run.army.alive_count()), UI.T_BODY))
	right.add_child(_formation_row())


func _formation_row() -> HBoxContainer:
	var keys := Platform.show_keys()
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S3)
	for i in CHOICES.size():
		var c: String = CHOICES[i]
		var words := _t("brief_" + c)
		var b := UI.button("%d %s" % [i + 1, words] if keys else words, func(): _select(c); _after_click(), Vector2(0, 72))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_constant_override("h_separation", 6)
		b.icon = ART.formation_tex(c, false)
		b.disabled = c == "ambush" and not can_ambush
		row.add_child(b)
		_btns[c] = b
	return row


## What the formation does (or why there is none), then the one button that matters: big, red, bottom right.
func _build_foot(root: VBoxContainer, wide: bool) -> void:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(GAP))
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(foot)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	var well := UI.well(words)
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(well)
	if has_army:
		_desc = UI.label("", UI.T_BODY)
		words.add_child(_desc)
		_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# always room for two lines, so Start does not move under the finger
		var line := _desc.get_theme_font("font").get_height(_desc.get_theme_font_size("font_size"))
		_desc.custom_minimum_size.y = ceilf(line * 2.0 + _desc.get_theme_constant("line_spacing"))
		if Platform.show_keys():
			_keys = UI.label(_t("brief_keys_note"), UI.T_CAPTION, UI.INK_SOFT)
			words.add_child(_keys)
	else:
		var note := HBoxContainer.new()
		note.add_theme_constant_override("separation", UI.S3)
		var pic := TextureRect.new()
		pic.texture = UI.icon_tex("people", 32, UI.INK_SOFT)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		note.add_child(pic)
		var why := UI.label(_t("brief_tide" if run.tide_mode else "brief_no_army"), UI.T_CAPTION, UI.INK_SOFT)
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		note.add_child(why)
		words.add_child(note)
	_add_go(foot, 400.0 if wide else 360.0)


func _add_go(foot: HBoxContainer, go_w: float) -> void:
	var go := UI.primary(UI.button(_t("brief_start" if Platform.show_keys() else "brief_start_touch"), func(): _finish(), Vector2(go_w, 76)))
	go.add_theme_font_size_override("font_size", UI.fs(30))
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(go)
	_go = go
	_focus_go.call_deferred()  # keyboard / gamepad: Enter or A starts at once


func _focus_go() -> void:
	if _go != null and _go.is_inside_tree():
		_go.grab_focus()


func _build_chips(head: HBoxContainer) -> void:
	# one-tap difficulty chip (key T; D moves right), saved like the settings selector
	_chip = UI.button_icon("gear", "", func(): _cycle_difficulty(); _after_click(), Vector2(240, 56))
	head.add_child(_chip)
	_refresh_chip()
	if run.has_method("set_coop") and not run.endless and not run.boss_only and not run.args.has("mutators") \
			and not CoopLogic.here_touch_only():
		# two-player battle chip (key P); hidden on phones / tablets (src/game/coop.gd, strings coop.json)
		_coop_chip = UI.tone(UI.button_icon("people", "", func(): _toggle_coop(); _after_click(), Vector2(240, 56)), "indigo")
		head.add_child(_coop_chip)
		_refresh_coop_chip()


## One side goal per battle: the episode goal (already chosen) or one of two skill goals. A star marks a
## skill goal already won in this episode.
func _build_goals(box: VBoxContainer, offered: Array, w := 512.0) -> void:
	box.add_child(_heading(_t("skg_pick"), [UI.T_BODY, 20, UI.T_CAPTION], UI.RED, w, 1))
	for k: String in offered:
		var text := str(run.side.offer_title(k))
		if run.side.has_mark(str(run.ep.get("id", "")), k):
			text = "★ " + text
		var btn := UI.button(text, func(): _pick_goal(k); _after_click(), Vector2(0, 56))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_constant_override("h_separation", UI.S3)
		btn.icon = SKIN.check_box(false, 24)  # as wide as the tick, so choosing never re-wraps the row
		box.add_child(btn)
		_goal_btns[k] = btn
	box.add_child(UI.label(_t("skg_note"), UI.T_CAPTION, UI.INK_SOFT))
	_paint_goals(str(run.side.kind))


func _pick_goal(k: String) -> void:
	run.side.pick(k)
	_paint_goals(k)
	if _map != null:  # the villagers leave the map with the rescue goal
		_map.refresh(false)
	_refresh_legend()


func _paint_goals(sel: String) -> void:
	for k: String in _goal_btns:
		_mark(_goal_btns[k], k == sel, SKIN.check_box(true, 24))


## Sunken indigo face on or off; `lit` is the picture for the dark face, the plain one comes back by itself.
static func _mark(b: Button, on: bool, lit: Texture2D) -> void:
	UI.selected(b, on)
	if on and lit != null:
		b.icon = lit


## Shrink the whole panel (around its centre) when it does not fit on the screen.
## Scaling keeps touch working: Godot maps input through the scale.
func _fit() -> void:
	if _pan == null:
		return
	var avail := _room()
	var need := _pan.size
	var k := 1.0
	if need.x > 0.0 and need.y > 0.0:
		k = minf(1.0, minf((avail.x - 16.0) / need.x, (avail.y - 16.0) / need.y))
	_pan.pivot_offset = need * 0.5
	_pan.scale = Vector2(k, k)


## The key of the map: only what is on it now.
func _refresh_legend() -> void:
	if _legend_box == null:
		return
	for c in _legend_box.get_children():
		c.free()
	var kinds: Array[String] = ["hero", "enemy"]
	if run.target != null:
		kinds.append("target")
	if not simple:
		if has_army:
			kinds.append("ally")
		if run.side != null and str(run.side.get("kind")) == "rescue":
			kinds.append("folk")
		if has_army:
			kinds.append("hide")
	for k in kinds:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		var pic: Control = ART.swatch(k)
		item.add_child(pic)
		var words := UI.label(_t("brief_lg_" + {"ally": "allies"}.get(k, k)), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, _legend_wraps)
		item.add_child(words)
		if _legend_wraps:
			pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # beside the first line
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			words.add_theme_constant_override("line_spacing", 0)
		_legend_box.add_child(item)


# ---------------------------------------------------------------- choice
## `sound`: for the hotkeys; a tapped tablet already clicks.
func _select(c: String, sound := false) -> void:
	if not has_army or not _btns.has(c) or (_btns[c] as Button).disabled:
		return
	if sound:
		Sfx.play("click")
	if c == choice:
		return
	choice = c
	_paint_choice()
	_map.refresh(true)
	if _desc != null and not ACCESS.reduce_motion():
		if _dip != null:
			_dip.kill()
		_desc.modulate.a = 0.0
		_dip = create_tween()
		_dip.tween_property(_desc, "modulate:a", 1.0, DIP)


var _dip: Tween = null


func _paint_choice() -> void:
	for k: String in _btns:
		_mark(_btns[k], k == choice, ART.formation_tex(k, true))
	if _desc != null:
		_desc.text = _t("brief_" + choice + "_desc")


## A mouse / touch click leaves focus on the clicked chip; hand it back to Start so Enter / Space starts
## the battle. Keyboard (Tab + Enter) and gamepad activations keep their focus.
var _last_pointer := false


func _after_click() -> void:
	if _last_pointer and not _closed and is_instance_valid(_go):
		_go.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_last_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_last_pointer = false
	if _closed or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	match k:
		KEY_1, KEY_KP_1:
			_select(CHOICES[0], true)
		KEY_2, KEY_KP_2:
			_select(CHOICES[1], true)
		KEY_3, KEY_KP_3:
			_select(CHOICES[2], true)
		KEY_I when not simple:
			show_details(not details)
		KEY_T when _chip != null:  # not a movement key: a player still holding WASD on a retry must not change the difficulty
			_cycle_difficulty()
		KEY_P:
			if _coop_chip == null:
				return
			_toggle_coop()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			# a focused chip / formation button takes its own Enter or Space (keyboard users)
			var fo := get_viewport().gui_get_focus_owner()
			if fo is BaseButton and fo != _go and is_ancestor_of(fo):
				return
			_finish()
		_:
			return
	get_viewport().set_input_as_handled()


var _chip: Button = null


func _refresh_chip() -> void:
	_chip.text = Diff.text("dfc_chip") % Diff.text("dfc_" + str(run.diff))
	UI.tone(_chip, "gold" if Diff.is_hard(str(run.diff)) else "indigo")


var _coop_chip: Button = null


func _refresh_coop_chip() -> void:
	_coop_chip.text = Loc.t("cp_chip") % Loc.t("cp_on" if run.coop != null else "cp_off")
	UI.selected(_coop_chip, run.coop != null)


func _toggle_coop() -> void:
	var on: bool = run.coop == null
	run.set_coop(on)
	if (run.coop != null) != on:
		return  # the battle refused (not a two-player mode): keep the saved choice
	Save.set_v("coop", on)
	_refresh_coop_chip()
	if on and Fx.main != null:
		Fx.main.toast(Loc.t("cp_briefing_note"), UI.GREEN)


func _cycle_difficulty() -> void:
	var nxt: String = Diff.IDS[(Diff.IDS.find(str(run.diff)) + 1) % Diff.IDS.size()]
	Diff.store(nxt)
	run.set_difficulty(nxt)
	_refresh_chip()


func _finish() -> void:
	if _closed:
		return
	_closed = true
	_pad_keys(false)
	done.emit(choice if has_army else "follow")
	queue_free()


# ---------------------------------------------------------------- map helpers
## [[tip, direction]] for each way the enemy enters, in world coordinates.
func enemy_dirs() -> Array:
	var out: Array = []
	var mid := Vector2(run.WW, run.WH) * 0.5
	var pts: Array = run.terrain.entry_points() if run.terrain != null else []
	if run.land and not pts.is_empty():
		for p in pts:
			var d: Vector2 = (mid - p).normalized()
			out.append([(p as Vector2) + d * 40.0, d])
	elif run.land:
		# run.gd spawns from the right, top and bottom edges when the map has no entry points
		out.append([Vector2(run.WW - 40.0, run.WH * 0.5), Vector2.LEFT])
		out.append([Vector2(run.WW * 0.7, 60.0), Vector2.DOWN])
		out.append([Vector2(run.WW * 0.7, run.WH - 60.0), Vector2.UP])
	elif run.line_rule:
		out.append([Vector2(run.WW * 0.5, 150.0), Vector2.DOWN])  # from the north bank
	else:
		out.append([Vector2(run.WW - 50.0, run.WH * 0.5), Vector2.LEFT])
	return out


## Same choice as army.gd _main_entry(): the nearest entry point that is not right next to
## the hero, or the right edge when the map has none.
func _main_entry() -> Vector2:
	var pl: Vector2 = run.player.position
	var best := Vector2.INF
	var bd := 1e18
	if run.terrain != null:
		for q in run.terrain.entry_points():
			var d := (q as Vector2).distance_to(pl)
			var cost := d if d > 650.0 else d + 5000.0
			if cost < bd:
				bd = cost
				best = q
	return best if best != Vector2.INF else Vector2(run.WW + 40.0, pl.y)


func _enemy_face() -> Vector2:
	var sum := Vector2.ZERO
	for e in enemy_dirs():
		sum += (e[0] as Vector2) - run.player.position
	return sum.normalized() if sum.length() > 1.0 else Vector2.RIGHT


func _find_hide_spot() -> void:
	can_ambush = false
	hide_spot = Vector2.INF
	var ter = run.terrain
	if ter == null or not has_army or not ter.has_method("is_hidden"):
		return
	# the same search army.gd does when the battle starts (rings of 24 points, 80 px apart
	# growing by 40), so a greyed-out button really means "no hiding place near you"
	var start: Vector2 = run.player.position
	var r := 80.0
	while r <= AMBUSH_SEARCH and hide_spot == Vector2.INF:
		for k in 24:
			var q: Vector2 = start + Vector2.from_angle(TAU * k / 24.0) * r
			if q.x < 0.0 or q.y < 0.0 or q.x > run.WW or q.y > run.WH:
				continue
			if ter.is_hidden(q) and not (ter.has_method("blocks") and ter.blocks(q)):
				hide_spot = q
				break
		r += 40.0
	can_ambush = hide_spot != Vector2.INF


## Where the allies will stand for the chosen formation (preview only; army.gd places them).
func preview_spots() -> Array:
	var out: Array = []
	if not has_army or simple:
		return out
	var cnt := int(run.army.alive_count())
	var pl: Vector2 = run.player.position
	var s := face.orthogonal()
	match choice:
		"ambush":
			for i in cnt:
				var a := TAU * i / float(cnt)
				out.append(hide_spot + Vector2(cos(a), sin(a)) * 40.0)
		"line":
			# army.gd: a banner 130-260 px toward the main enemy entry, a row of 6 in front of it
			var to := _main_entry() - pl
			var f := to.normalized() if to.length() > 1.0 else face
			var ban := pl + f * clampf(to.length() * 0.3, 130.0, 260.0)
			var fs := f.orthogonal()
			for i in cnt:
				var row := i / 6
				var in_row := mini(6, cnt - row * 6)
				out.append(ban + f * (45.0 - row * 55.0) + fs * ((i % 6) - (in_row - 1) * 0.5) * 58.0)
		_:
			for i in cnt:
				var side := -1.0 if i % 2 == 0 else 1.0
				var k := i / 2
				out.append(pl + s * side * (78.0 + k * 56.0) - face * (10.0 + k * 34.0))
	return out


## UI string: Loc first; falls back to our own strings file in case Loc does not merge
## src/data/ui/*.json in this build yet.
static var _own: Dictionary = {}

static func _t(key: String) -> String:
	var s := Loc.t(key)
	if s != key:
		return s
	if _own.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tactics.json"))
		_own = parsed if parsed is Dictionary else {"_": {}}
	var e: Variant = _own.get(key)
	if e is Dictionary:
		return str(e.get(Loc.lang, e.get("vi", key)))
	return key
