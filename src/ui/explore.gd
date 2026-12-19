extends Control
## Hub for everything beyond "play". Eight big cards first; the rest stays folded so a child is not
## faced with a wall of buttons. Worksheets and printable tests live in the teacher area.

var args: Dictionary = {}

const Features := preload("res://src/core/features.gd")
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
	["hub_play", [["daily_btn", "daily"], ["jg_title", "jigsaw"], ["sd_title", "spotdiff"], ["dr_title", "drum"], ["sk_title", "stickers"], ["tm_title", "colouring"], ["g2_title", "minigames2"], ["btn_order", "order"], ["pq_title", "picquiz"], ["fc_title", "factcheck"], ["so_title", "sorter"], ["cw_title", "crossword"], ["wh_title", "whoami"], ["mm_title", "memory"], ["bz_title", "blitz"], ["cr_title", "crossroads"], ["duel_title", "duel"], ["cq_title", "classquiz"], ["hub_endless", "endless"], ["bpz_title", "battle_puzzle"], ["py_title", "party"], ["gy_title", "guess_year"], ["an_title", "anachron"], ["mu_title", "mutators"], ["dk_menu_title", "dike"], ["qm_title", "quiz_maker"], ["hm_btn", "hero_match"], ["ins_btn", "instruments"], ["tide_btn", "tide_game"], ["mr_menu_title", "march_run"], ["cb_btn", "crossbow_game"], ["wd_btn", "wall_defense"], ["tg_menu_title", "tactics_grid"], ["oq_btn", "folk_games"], ["tp_title", "trade_ports"], ["cbt_title", "card_battle"], ["bc_title", "bronze_cast"], ["tun_title", "tunnels"], ["br_title", "boss_rush"], ["cou_menu", "courier"], ["kq_title", "excavation"], ["env_title", "envoy_duel"], ["hl_title", "festival"], ["hc_menu_title", "supply_run"], ["bchung_btn", "banh_chung"], ["det_btn", "detective"], ["rs_btn", "role_story"], ["erun_btn", "era_runner"], ["cwk_btn", "citadel_walk"], ["bw_btn", "brush_write"]]],
	["hub_discover", [["jr_title", "journey"], ["gallery_btn", "gallery"], ["explore_people_btn", "people"], ["yl_title", "yearline"], ["td_title", "today"], ["cmp_title", "compare"], ["st_title", "stats"], ["cert_title", "certificate"], ["hr_menu", "heritage"], ["rl_title", "relations"], ["cm_title", "campaign_maps"], ["ltr_title", "letters"]]],
	["hub_adults", [["cl_join_btn", "classroom"], ["btn_teacher", "teacher"], ["pv_btn", "privacy_page"]]],
]


func _ready() -> void:
	if args.has("back"):
		_open = bool(args.get("more", false))  # a fresh visit starts folded
	var body := UI.page(self, Loc.t("hub_title"), str(args.get("back", "menu")))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 18)
	scroll.add_child(col)
	var main := _grid(col, 4, 18, 22)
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
	for sec in MORE:
		var items: Array = sec[1].filter(func(it: Array) -> bool: return Features.SCHOOL or not SCHOOL_ROUTES.has(it[1]))
		if items.is_empty():
			continue
		more.add_child(UI.label(Loc.t(sec[0]), 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
		var grid := _grid(more, 4, 12, 10)
		for it in items:
			grid.add_child(_go(it[0], it[1], 60))
	var toggle := UI.button("", func(): pass, Vector2(320, 60))
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var refresh := func():
		more.visible = _open
		toggle.text = Loc.t("hub_less" if _open else "hub_more")
	toggle.pressed.connect(func():
		_open = not _open
		refresh.call())
	refresh.call()
	col.add_child(toggle)
	col.add_child(more)


func _grid(parent: Control, columns: int, h: int, v: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", h)
	g.add_theme_constant_override("v_separation", v)
	parent.add_child(g)
	return g


func _go(label_key: String, route: String, height: float) -> Button:
	var b := UI.button(Loc.t(label_key), func():
		var a := {"back": "explore"}
		if route == "classroom":
			a["mode"] = "class" if Save.in_class() else "join"
		Fx.goto(route, a), Vector2(0, height))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b
