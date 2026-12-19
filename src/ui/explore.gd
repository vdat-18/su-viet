extends Control
## Hub for everything beyond "play". Eight big cards first; the rest stays folded so a child is not
## faced with a wall of buttons. Worksheets and printable tests live in the teacher area.

var args: Dictionary = {}

const Features := preload("res://src/core/features.gd")
const EL := preload("res://src/core/explore_logic.gd")
const SCHOOL_ROUTES := ["grade", "classroom", "teacher", "classquiz"]

## Remembered while the game runs, so coming back from an extra activity keeps the list open.
static var _open := false

const MAIN := [
	["btn_codex", "codex", "hub_d_codex"], ["btn_review", "review", "hub_d_review"], ["ls_title", "listen", "hub_d_listen"], ["ks_title", "kidstory", "hub_d_kidstory"],
	["explore_games_btn", "minigames", "hub_d_games"], ["hub_album", "album", "hub_d_album"], ["explore_map_btn", "vnmap", "hub_d_map"], ["sl_title", "storyline", "hub_d_story"],
	["gp_btn", "game_picker", "gp_desc"], ["wgs_btn", "word_guess", "wgs_desc"], ["bt_btn", "bedtime", "bt_desc"], ["sc_btn", "share_card", "sc_desc"],
]
const MORE := [
	["hub_learn", [["btn_tutor", "tutor"], ["nb_btn", "notebook"], ["jn_btn", "journal"], ["qs_title", "quests"], ["btn_vocab", "vocab"], ["gl_title", "glossary"], ["dyn_title", "dynasties"], ["tc_title", "tactics_codex"], ["fl_title", "flashcards"], ["pm_btn", "poems"], ["ce_title", "cause_effect"], ["dlife_btn", "daily_life"], ["cc_btn", "can_chi"], ["ncap_btn", "names_capitals"], ["sn_btn", "street_names"], ["tv_title", "two_views"], ["wt_title", "world_time"], ["on_title", "old_names"]]],
	["hub_adults", [["cl_join_btn", "classroom"], ["btn_teacher", "teacher"], ["pv_btn", "privacy_page"]]],
]

## The folded group that is open ("" = none). Saved under hub_open; only the open group has nodes.
static var _group := ""

var _res_box: VBoxContainer
var _browse: VBoxContainer
var _bodies := {}    # group id -> VBoxContainer (empty while folded)
var _heads := {}     # group id -> Button


func _ready() -> void:
	if args.has("back"):
		_open = bool(args.get("more", false))  # a fresh visit starts folded
	var saved: Variant = Save.get_v(EL.OPEN_KEY, "")
	_group = str(saved) if saved is String and EL.group_ids().has(saved) else ""
	var body := UI.page(self, Loc.t("hub_title"), str(args.get("back", "menu")))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 18)
	scroll.add_child(col)
	# quick find + recent
	var find := LineEdit.new()
	find.placeholder_text = Loc.t("hub_search_ph")
	find.custom_minimum_size = Vector2(0, 60)
	find.clear_button_enabled = true
	find.add_theme_font_size_override("font_size", UI.fs(22))
	find.text_changed.connect(_on_find)
	col.add_child(find)
	var rec: Array = EL.recent_entries(Save.get_v(EL.RECENT_KEY, []), _all_entries())
	if not rec.is_empty():
		col.add_child(UI.label(Loc.t("hub_recent"), 22, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
		var rg := _grid(col, 3, 12, 10)
		for it in rec:
			rg.add_child(_go(it[0], it[1], 60))
	_res_box = VBoxContainer.new()
	_res_box.visible = false
	_res_box.add_theme_constant_override("separation", 10)
	col.add_child(_res_box)
	_browse = VBoxContainer.new()
	_browse.add_theme_constant_override("separation", 18)
	col.add_child(_browse)
	var main := _grid(_browse, 4, 18, 22)
	for it in MAIN:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 8)
		var b := _go(it[0], it[1], 128)
		b.add_theme_font_size_override("font_size", UI.fs(25))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(b)
		cell.add_child(UI.label(Loc.t(it[2]), 18, UI.INK))
		main.add_child(cell)
	var more := VBoxContainer.new()
	more.add_theme_constant_override("separation", 8)
	_section(more, MORE[0])
	_play_section(more)
	_section(more, MORE[1])
	var toggle := UI.button("", func(): pass, Vector2(320, 60))
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var refresh := func():
		more.visible = _open
		toggle.text = Loc.t("hub_less" if _open else "hub_more")
	toggle.pressed.connect(func():
		_open = not _open
		refresh.call())
	refresh.call()
	_browse.add_child(toggle)
	_browse.add_child(more)


func _section(parent: Control, sec: Array) -> void:
	var items: Array = sec[1].filter(func(it: Array) -> bool: return Features.SCHOOL or not SCHOOL_ROUTES.has(it[1]))
	if items.is_empty():
		return
	parent.add_child(UI.label(Loc.t(sec[0]), 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var grid := _grid(parent, 4, 12, 10)
	for it in items:
		grid.add_child(_go(it[0], it[1], 60))


func _play_section(parent: Control) -> void:
	parent.add_child(UI.label(Loc.t("hub_play"), 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var pick := UI.primary(_go("gp_btn", "game_picker", 72))
	pick.add_theme_font_size_override("font_size", UI.fs(26))
	parent.add_child(pick)
	for g in EL.visible_groups(Features.SCHOOL):
		var id: String = g[0]
		var head := UI.button("", func(): _toggle_group(id), Vector2(0, 64))
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		parent.add_child(head)
		_heads[id] = head
		var box := VBoxContainer.new()
		parent.add_child(box)
		_bodies[id] = box
		_sync_group(id)


func _toggle_group(id: String) -> void:
	var was := _group == id
	_group = "" if was else id
	Save.set_v(EL.OPEN_KEY, _group)
	for g in _bodies:
		_sync_group(g)


## Build the buttons of a group only while it is open; free them when it folds.
func _sync_group(id: String) -> void:
	var opened := _group == id
	var n := EL.group_entries(id, Features.SCHOOL).size()
	var title := ""
	for g in EL.GROUPS:
		if g[0] == id:
			title = Loc.t(g[1])
	_heads[id].text = "%s %s (%d)" % ["▾" if opened else "▸", title, n]
	var box: VBoxContainer = _bodies[id]
	if opened and box.get_child_count() == 0:
		var grid := _grid(box, 4, 12, 10)
		for it in EL.group_entries(id, Features.SCHOOL):
			grid.add_child(_go(it[0], it[1], 60))
	elif not opened:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()


func _all_entries() -> Array:
	var out: Array = []
	for it in MAIN:
		out.append([it[0], it[1]])
	for sec in MORE:
		out.append_array(sec[1])
	for g in EL.GROUPS:
		out.append_array(g[2])
	return out.filter(func(it: Array) -> bool: return Features.SCHOOL or not SCHOOL_ROUTES.has(it[1]))


func _on_find(q: String) -> void:
	for c in _res_box.get_children():
		_res_box.remove_child(c)
		c.queue_free()
	var typing := q.strip_edges() != ""
	_res_box.visible = typing
	_browse.visible = not typing
	if not typing:
		return
	var hits: Array = EL.filter(_all_entries(), q)
	if hits.is_empty():
		_res_box.add_child(UI.label(Loc.t("hub_no_result"), 22, UI.INK))
		return
	var grid := _grid(_res_box, 4, 12, 10)
	for it in hits:
		grid.add_child(_go(it[0], it[1], 60))


func _grid(parent: Control, columns: int, h: int, v: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", h)
	g.add_theme_constant_override("v_separation", v)
	parent.add_child(g)
	return g


func _go(label_key: String, route: String, height: float) -> Button:
	var b := UI.button(Loc.t(label_key), func():
		Save.set_v(EL.RECENT_KEY, EL.push_recent(Save.get_v(EL.RECENT_KEY, []), route))
		var a := {"back": "explore"}
		if route == "classroom":
			a["mode"] = "class" if Save.in_class() else "join"
		Fx.goto(route, a), Vector2(0, height))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b
