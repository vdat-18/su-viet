extends Control
## Hub for everything beyond "play", laid out as a print stall (docs/ui/04-hub-kham-pha.md): today's pick and the recent
## activities, twelve favourites in three colour columns, then eight picture shelves that open in place.
## Learn = jade, play = red, discover = indigo everywhere; "Chơi thôi" puts play first and learn last. The parts are built in hub_parts.gd.
## Args: back, more (bool: come back to the shelf that was open), open (shelf id), find (search text to start with).

var args: Dictionary = {}

const Features := preload("res://src/core/features.gd")
const EL := preload("res://src/core/explore_logic.gd")
const HP := preload("res://src/ui/hub_parts.gd")
const Learn := preload("res://src/core/learn.gd")
const SCHOOL_ROUTES := ["grade", "classroom", "teacher", "classquiz"]
const WIDE := 1500.0  # canvas width from which phones get bigger pictures and two recent columns
const EDGE := 6       # room for focus rings inside the scroll clip
const COLUMNS := [["jade", "hub_learn"], ["red", "hub_play"], ["indigo", "hub_discover"]]
const PULSE_AFTER := 6.0

## The favourites, four per colour (EL.MAIN_TONES). [label key, route, caption key]
const MAIN := [
	["btn_codex", "codex", "hub_d_codex"], ["btn_review", "review", "hub_d_review"], ["ls_title", "listen", "hub_d_listen"], ["ks_title", "kidstory", "hub_d_kidstory"],
	["gp_btn", "game_picker", "gp_desc"], ["explore_games_btn", "minigames", "hub_d_games"], ["wgs_btn", "word_guess", "wgs_desc"], ["sc_btn", "share_card", "sc_desc"],
	["hub_album", "album", "hub_d_album"], ["explore_map_btn", "vnmap", "hub_d_map"], ["sl_title", "storyline", "hub_d_story"], ["bt_btn", "bedtime", "bt_desc"],
]
const MORE := [
	["hub_learn", [["btn_tutor", "tutor"], ["nb_btn", "notebook"], ["jn_btn", "journal"], ["qs_title", "quests"], ["btn_vocab", "vocab"], ["gl_title", "glossary"], ["dyn_title", "dynasties"], ["tc_title", "tactics_codex"], ["fl_title", "flashcards"], ["pm_btn", "poems"], ["ce_title", "cause_effect"], ["dlife_btn", "daily_life"], ["cc_btn", "can_chi"], ["ncap_btn", "names_capitals"], ["sn_btn", "street_names"], ["tv_title", "two_views"], ["wt_title", "world_time"], ["on_title", "old_names"]]],
	["hub_adults", [["cl_join_btn", "classroom"], ["btn_teacher", "teacher"], ["pv_btn", "privacy_page"]]],
]

## Remembered while the game runs: the player left from an open shelf, so coming back scrolls to it.
static var _open := false
## The shelf that is open ("" = none). Saved under hub_open; only the open shelf has a tray.
static var _group := ""
static var _tone := ""         # current filter chip, "" = all
static var _fresh := ""        # route just opened from here for the first time: it gets a seal on the way back
static var _greeted := false   # the staggered entrance has been shown in this run

var _res_box: VBoxContainer
var _browse: VBoxContainer
var _bodies := {}    # group id -> VBoxContainer (empty while folded)
var _heads := {}     # group id -> Button
var _xbodies := {}   # the same two for the Learn shelf, which is not one of EL.GROUPS
var _xheads := {}

var _scroll: ScrollContainer
var _col: VBoxContainer
var _find: LineEdit
var _chips := {}     # tone -> Button
var _entries: Array = []
var _tones := {}     # route -> tone
var _tried: Array = []
var _wide := false
var _learn := true   # the mode (learn.gd): order of colours and shelves, and where today's pick comes from
var _cols: Array = COLUMNS
var _stamp := ""     # route that gets the seal in this build
var _seal: Control
var _total_label: Label
var _total_bar: ProgressBar
var _frames: Array = []
var _cta: Button
var _idle: Timer


func _ready() -> void:
	if args.has("back"):
		_open = bool(args.get("more", false))  # a fresh visit starts at the top
	var saved: Variant = Save.get_v(EL.OPEN_KEY, "")
	_group = str(saved) if saved is String and EL.shelf_ids().has(saved) else ""
	if EL.shelf_ids().has(args.get("open", "")):
		_group = args["open"]
		_open = true
	_wide = get_viewport_rect().size.x >= WIDE
	_learn = Learn.on(args)
	_cols = EL.columns(COLUMNS, _learn)
	_entries = _all_entries()
	_tones = EL.tone_map(MAIN, MORE)
	_tried = EL.mark_tried(Save.get_v(EL.TRIED_KEY, []), "")
	_stamp = _fresh
	_fresh = ""
	if _tone != "" and _open and EL.TONES.get(_group, "") != _tone:
		_tone = ""

	var body := UI.page(self, Loc.t("hub_title"), str(args.get("back", "menu")))
	body.add_child(_pinned_row())
	var rim := MarginContainer.new()  # the list is a little wider than the page, so rings at its edges are not cut
	rim.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rim.add_theme_constant_override("margin_left", -EDGE)
	rim.add_theme_constant_override("margin_right", -EDGE)
	body.add_child(rim)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rim.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, EDGE)
	_scroll.add_child(pad)
	_col = _vbox(pad, UI.S5)
	_res_box = _vbox(_col, UI.S3)
	_res_box.visible = false
	_browse = _vbox(_col, 20)
	_idle = Timer.new()
	_idle.one_shot = true
	_idle.timeout.connect(_pulse)
	add_child(_idle)

	_build()
	if not _greeted:
		_greeted = true
		_greet()
	var asked := str(args.get("find", ""))
	if asked != "":
		_find.text = asked
		_find.caret_column = asked.length()
		_on_find(asked)
		_find.grab_focus()
	elif _open and _group != "":
		_head(_group).grab_focus()
		_show_shelf(_group, false)
	elif _cta != null:
		_cta.grab_focus()
	if _stamp != "":
		_reward(_stamp)
	_stamp = ""
	if not UI.ACCESS.reduce_motion():
		_idle.start(PULSE_AFTER)


# ---- the page ----------------------------------------------------------------------------------

## Search and filter chips, always in reach above the scroll.
func _pinned_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	_find = LineEdit.new()
	_find.placeholder_text = Loc.t("hub_search_ph")
	_find.custom_minimum_size = Vector2(0, 60)
	_find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_find.clear_button_enabled = true
	_find.add_theme_font_size_override("font_size", UI.fs(UI.T_BODY))
	var inset: StyleBox = UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_S, 2, 10)
	inset.content_margin_left = 50
	_find.add_theme_stylebox_override("normal", inset)
	var glass := TextureRect.new()
	glass.texture = UI.icon_tex("search", 28, UI.INK_SOFT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	glass.offset_left = 14
	glass.offset_top = -14
	_find.add_child(glass)
	_find.text_changed.connect(_on_find)
	row.add_child(_find)
	for c: Array in [["", "hub_f_all"]] + _cols:
		var tone: String = c[0]
		var chip: Button = HP.chip(HP.TONE_ICONS.get(tone, ""), Loc.t(c[1]), tone, _set_tone.bind(tone), tone == _tone)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_chips[tone] = chip
		row.add_child(chip)
	return row


## Everything under the chips, for the current filter.
func _build() -> void:
	for c in _browse.get_children():
		_browse.remove_child(c)
		c.queue_free()
	_frames.clear()
	_cta = null
	for d: Dictionary in [_bodies, _heads, _xbodies, _xheads]:
		d.clear()
	_today_row()
	_favourites()
	_shelves()
	_adults_row()
	HP.bake_all(get_tree(), _frames.duplicate())


## Today's pick with the newest activities beside it.
func _today_row() -> void:
	var from := _entries.filter(_in_tone)
	if not _learn and _tone in ["", "red"]:
		from = EL.play_pool(from)
	var item: Dictionary = EL.featured(from, load("res://src/core/picker_logic.gd").catalog(),
		load("res://src/core/srs.gd").day_number(), _tried)
	var rec: Array = EL.recent_entries(Save.get_v(EL.RECENT_KEY, []), _entries)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	if not item.is_empty():
		var route: String = item["route"]
		var tone := str(_tones.get(route, "indigo"))
		var card: PanelContainer = HP.featured_card(item, _shelf_of(route), tone, _go.bind(route), not EL.is_tried(_tried, route), _wide, rec.is_empty())
		_cta = card.get_meta("cta")
		_frames.append(HP.art_of(card))
		row.add_child(card)
	if not rec.is_empty():
		var side := _vbox(row, UI.S2)
		side.custom_minimum_size.x = 600 if _wide else 392
		side.size_flags_horizontal = Control.SIZE_FILL if _cta != null else Control.SIZE_EXPAND_FILL
		var cap := UI.label(Loc.t("hub_recent"), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
		cap.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		side.add_child(cap)
		var grid := _grid(side, 2 if _wide and rec.size() > 1 else 1, UI.S2, UI.S2)
		for it: Array in rec.slice(0, 6 if _wide else 3):
			var b := UI.button_icon("replay", Loc.t(it[0]), _go.bind(it[1]), Vector2(0, 56))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(_sealed(b) if it[1] == _stamp and not _stamp_in_tray() else b)
	if row.get_child_count() == 0:
		row.free()
	else:
		_browse.add_child(row)


## Three colour columns of four tiles; a filter leaves one colour in two columns.
func _favourites() -> void:
	var cols := _cols.filter(func(c: Array) -> bool: return _tone == "" or c[0] == _tone)
	var grid: GridContainer
	if cols.size() == 1:
		_browse.add_child(HP.column_head(Loc.t(cols[0][1]), _tone))
		grid = _grid(_browse, 2, UI.S4, UI.S3)
	else:
		grid = _grid(_browse, cols.size(), UI.S4, UI.S3)
		for c: Array in cols:
			grid.add_child(HP.column_head(Loc.t(c[1]), c[0]))
	var lists := cols.map(func(c: Array) -> Array: return MAIN.filter(func(it: Array) -> bool: return _tones.get(it[1], "") == c[0]))
	var rows: Array = []
	for i in 4:
		var level: Array = []
		rows.append(level)
		for j in cols.size():
			var it: Array = lists[j][i]
			var t: Button = HP.tile(Loc.t(it[0]), Loc.t(it[2]), it[1], cols[j][0], _go.bind(it[1]), EL.is_tried(_tried, it[1]))
			level.append(t)
			grid.add_child(t)
			if _cta == null and i == 0 and j == 0:
				_cta = t
	if cols.size() == 1:  # one colour: four tiles in two columns
		rows = [rows[0] + rows[1], rows[2] + rows[3]]
	grid.resized.connect(func():
		var w := (grid.size.x - UI.S4 * (grid.columns - 1)) / grid.columns
		for r: Array in rows:
			HP.level(r, w))


## Eight picture cards in pairs; the tray of an open one sits right under its pair.
func _shelves() -> void:
	var ids: Array = EL.shelf_ids(_learn).filter(func(id: String) -> bool:
		return (_tone == "" or EL.TONES[id] == _tone) and not _shelf_entries(id).is_empty())
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S3)
	var h := UI.heading(Loc.t("hub_shelves"), UI.T_H2)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	_total_label = UI.label("", UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_total_label.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	head.add_child(_total_label)
	_total_bar = UI.bar("gold", 20)
	_total_bar.show_percentage = false
	_total_bar.custom_minimum_size.x = 220
	_total_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_total_bar)
	_browse.add_child(head)
	_set_total(_without_stamp())
	var list := _vbox(_browse, UI.S3)
	for i in range(0, ids.size(), 2):
		var unit := _vbox(list, 0)
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", UI.S4)
		unit.add_child(pair)
		for id: String in ids.slice(i, i + 2):
			pair.add_child(_shelf(id))
			var box := _vbox(unit, 0)
			(_bodies if _heads.has(id) else _xbodies)[id] = box
			_sync_group(id)


func _shelf(id: String) -> Button:
	var items := _shelf_entries(id)
	var names := ", ".join(EL.teaser(items).map(func(k: String) -> String: return Loc.t(k)))
	var p := EL.progress(items, _without_stamp())
	var b: Button = HP.shelf_card(id, _shelf_title(id), names + ("…" if items.size() > 3 else ""), EL.TONES[id], _toggle_group.bind(id), p.x, p.y, _wide)
	b.set_meta("tip", names)
	_frames.append(HP.art_of(b))
	(_heads if EL.group_ids().has(id) else _xheads)[id] = b
	return b


func _adults_row() -> void:
	var items: Array = _for_mode(MORE[1][1])
	if items.is_empty():
		return
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_END
	row.add_theme_constant_override("h_separation", UI.S3)
	row.add_theme_constant_override("v_separation", UI.S2)
	var l := UI.label(Loc.t(MORE[1][0]), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.custom_minimum_size.y = 56
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	for it: Array in items:
		row.add_child(UI.quiet(UI.button(Loc.t(it[0]), _go.bind(it[1]), Vector2(56, 56))))
	_browse.add_child(row)


# ---- shelves -----------------------------------------------------------------------------------

func _head(id: String) -> Button:
	return _heads.get(id, _xheads.get(id))


func _shelf_entries(id: String) -> Array:
	return _for_mode(MORE[0][1]) if id == MORE[0][0] else EL.group_entries(id, Features.SCHOOL)


func _shelf_title(id: String) -> String:
	for g: Array in EL.GROUPS:
		if g[0] == id:
			return Loc.t(g[1])
	return Loc.t(id)


## Shelf id of a route, "" for a favourite.
func _shelf_of(route: String) -> String:
	if MORE[0][1].any(func(it: Array) -> bool: return it[1] == route):
		return MORE[0][0]
	return EL.group_of(route)


func _toggle_group(id: String) -> void:
	_group = "" if _group == id else id
	_open = _group != ""
	Save.set_v(EL.OPEN_KEY, _group)
	for g: String in _heads.keys() + _xheads.keys():
		_sync_group(g)
	if _group != "":
		_show_shelf(id, true)


## The tray of a shelf exists only while the shelf is open; it is freed when the shelf folds.
func _sync_group(id: String) -> void:
	var opened := _group == id
	HP.set_open(_head(id), opened)
	var box: VBoxContainer = _bodies.get(id, _xbodies.get(id))
	if opened and box.get_child_count() == 0:
		var gap := MarginContainer.new()
		gap.add_theme_constant_override("margin_top", 10)
		gap.add_child(_tray(_shelf_entries(id)))
		box.add_child(gap)
		UI.enter(gap)
	elif not opened:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()


## One sheet with the entries in four columns, each in the colour of its kind. Coming back returns to this shelf.
func _tray(items: Array) -> PanelContainer:
	var grid := _grid(null, 4, UI.S3, 10)
	for it: Array in items:
		var b: Button = HP.entry(Loc.t(it[0]), str(_tones.get(it[1], "")), _go.bind(it[1], true), EL.is_tried(_tried, it[1]) and it[1] != _stamp)
		grid.add_child(_sealed(b) if it[1] == _stamp and _stamp_in_tray() else b)
	return _sheet(grid)


## Results: a head count, then every find with the place it lives in.
func _found(items: Array) -> void:
	var n := UI.label(Loc.pick({"vi": "Tìm thấy %d mục", "en": "%d found"}) % items.size(), UI.T_H3, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	n.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	_res_box.add_child(n)
	var grid := _grid(null, 3, UI.S3, UI.S3)
	for it: Array in items:
		grid.add_child(HP.entry(Loc.t(it[0]), str(_tones.get(it[1], "")), _go.bind(it[1], false), EL.is_tried(_tried, it[1]), _place_of(it[1])))
	_res_box.add_child(_sheet(grid))


## Name of an entry's shelf; a favourite says what it is instead.
func _place_of(route: String) -> String:
	for it: Array in MAIN:
		if it[1] == route:
			return Loc.t(it[2])
	var id := _shelf_of(route)
	return _shelf_title(id) if id != "" else Loc.t(MORE[1][0])


## The blocks' side bands keep off the sheet's red rule.
func _sheet(grid: Control) -> PanelContainer:
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", 4)
	room.add_theme_constant_override("margin_bottom", 8)
	room.add_child(grid)
	var sheet := UI.panel(room)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sheet


## Bring a shelf's card to the top of the view, once the trays above it have settled.
func _show_shelf(id: String, glide: bool) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or _group != id or _head(id) == null or not _browse.visible:
		return
	var y := (_col.get_global_transform().affine_inverse() * _head(id).global_position).y
	var to := maxi(0, int(y) + EDGE - 8)
	if glide and not UI.ACCESS.reduce_motion():
		_scroll.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(_scroll, "scroll_vertical", to, UI.T_BASE)
	else:
		_scroll.scroll_vertical = to


# ---- progress and the seal ---------------------------------------------------------------------

## What was tried before the activity the player is coming back from: the bars run up from there.
func _without_stamp() -> Array:
	return _tried.filter(func(r: String) -> bool: return r != _stamp)


func _set_total(tried: Array, count_up := false) -> void:
	var p := EL.progress(_entries, tried)
	_total_label.text = HP.tried_text(p.x, p.y)
	_total_bar.max_value = maxi(p.y, 1)
	_total_bar.step = 0.01
	if count_up and not UI.ACCESS.reduce_motion():
		_total_bar.create_tween().tween_property(_total_bar, "value", float(p.x), UI.T_SLOW)
	else:
		_total_bar.value = p.x


## A player who comes back to an open shelf looks at its tray, not at the recent list: the seal lands there.
func _stamp_in_tray() -> bool:
	return _open and _group != "" and _group == _shelf_of(_stamp)


## The button with room for its seal beside it.
func _sealed(b: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S1)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	_seal = UI.seal(Loc.t("hub_seal_tried").replace(" ", "\n"), 56, UI.RED)
	_seal.name = "tried_seal"
	_seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_seal)
	return row


## Back from a first try: the seal lands on the activity and the bars count it.
func _reward(route: String) -> void:
	var id := _shelf_of(route)
	if _seal != null and not UI.ACCESS.reduce_motion():
		_seal.modulate.a = 0.0
		await get_tree().create_timer(0.3).timeout
		if not is_inside_tree():
			return
	if is_instance_valid(_seal):
		_seal.modulate.a = 1.0
		UI.stamp(_seal)
	_set_total(_tried, true)
	if _head(id) != null:
		var p := EL.progress(_shelf_entries(id), _tried)
		HP.set_progress(_head(id), p.x, p.y, true)


# ---- filter and search -------------------------------------------------------------------------

func _in_tone(it: Array) -> bool:
	return _tone == "" or _tones.get(it[1], "") == _tone


func _set_tone(tone: String) -> void:
	if tone == _tone:
		return
	_tone = tone
	for t: String in _chips:
		UI.selected(_chips[t], t == tone)
	_build()
	_scroll.scroll_vertical = 0
	_on_find(_find.text)
	UI.enter(_browse, "fade")


func _on_find(q: String) -> void:
	for c in _res_box.get_children():
		_res_box.remove_child(c)
		c.queue_free()
	var typing := q.strip_edges() != ""
	_res_box.visible = typing
	_browse.visible = not typing
	if not typing:
		return
	_scroll.scroll_vertical = 0
	var hits: Array = EL.filter(_entries.filter(_in_tone), q)
	if hits.is_empty():
		hits = EL.filter(_entries, q)  # better a find of another colour than a dead end
	if not hits.is_empty():
		_found(hits)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var glass := TextureRect.new()
	glass.texture = UI.icon_tex("search", 40, UI.INK_SOFT)
	glass.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(glass)
	var l := UI.label(Loc.t("hub_no_result"), UI.T_BODY)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	_res_box.add_child(UI.well(row))


# ---- helpers -----------------------------------------------------------------------------------

func _for_mode(items: Array) -> Array:
	return items.filter(func(it: Array) -> bool: return Features.SCHOOL or not SCHOOL_ROUTES.has(it[1]))


func _all_entries() -> Array:
	var out: Array = []
	for it: Array in MAIN:
		out.append([it[0], it[1]])
	for sec: Array in MORE:
		out.append_array(sec[1])
	for g: Array in EL.GROUPS:
		out.append_array(g[2])
	return _for_mode(out)


func _vbox(parent: Control, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", gap)
	parent.add_child(v)
	return v


func _grid(parent: Control, columns: int, h: int, v: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", h)
	g.add_theme_constant_override("v_separation", v)
	if parent != null:
		parent.add_child(g)
	return g


## Open an activity and remember it. From a shelf, coming back scrolls to that shelf; from elsewhere, to the top.
func _go(route: String, from_shelf := false) -> void:
	_open = from_shelf
	Save.set_v(EL.RECENT_KEY, EL.push_recent(Save.get_v(EL.RECENT_KEY, []), route))
	if not EL.is_tried(Save.get_v(EL.TRIED_KEY, []), route):
		Save.set_v(EL.TRIED_KEY, EL.mark_tried(Save.get_v(EL.TRIED_KEY, []), route))
		_fresh = route
	var a := {"back": "explore"}
	if route == "classroom":
		a["mode"] = "class" if Save.in_class() else "join"
	Fx.goto(route, a)


# ---- motion ------------------------------------------------------------------------------------

## First visit of a run: today's row, then the first six tiles come in one after the other.
func _greet() -> void:
	var list: Array = _browse.get_child(0).get_children() if _browse.get_child(0) is HBoxContainer else []
	var tiles := _browse.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.has_meta("hub") and b.get_meta("hub").kind == "tile")
	list.append_array(tiles.slice(0, 6))
	for i in list.size():
		UI.enter(list[i], "rise", i * 0.03)


## Six quiet seconds: the play button breathes twice, once per visit.
func _pulse() -> void:
	if not is_instance_valid(_cta) or not _cta.is_visible_in_tree() or UI.ACCESS.reduce_motion():
		return
	_cta.offset_transform_enabled = true
	_cta.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tw := _cta.create_tween().set_loops(2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cta, "offset_transform_scale", Vector2(1.04, 1.04), 0.25)
	tw.tween_property(_cta, "offset_transform_scale", Vector2.ONE, 0.25)


func _input(e: InputEvent) -> void:
	if _idle != null and not _idle.is_stopped() and not e is InputEventMouseMotion:
		_idle.start(PULSE_AFTER)
