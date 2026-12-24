extends RefCounted
## Pure logic for the Explore hub: the "Play" section is split into folding groups, plus quick search
## and the "recent" bar. Every entry is [label_key, route]. A route sits in exactly one group.


const RECENT_KEY := "hub_recent"
const OPEN_KEY := "hub_open"
const RECENT_N := 6
## Routes of the Play groups that only exist in school mode.
const SCHOOL_ROUTES := ["grade", "classroom", "teacher", "classquiz"]

## [group id, title key, entries]
const GROUPS := [
	["quiz", "hub_g_quiz", [["snd_btn", "sound_clue"], ["yld_btn", "year_ladder"], ["fam_btn", "family_quiz"], ["chr_btn", "chain_react"], ["tch_btn", "teach_pupil"], ["daily_btn", "daily"], ["pq_title", "picquiz"], ["fc_title", "factcheck"], ["wh_title", "whoami"], ["mm_title", "memory"], ["bz_title", "blitz"], ["duel_title", "duel"], ["cq_title", "classquiz"], ["hub_endless", "endless"], ["py_title", "party"], ["gy_title", "guess_year"], ["an_title", "anachron"], ["mil_btn", "millionaire"], ["wc_btn", "word_chain"], ["mq_title", "mapquiz"]]],
	["puzzle", "hub_g_puzzle", [["hnb_btn", "hai_nua_ban_do"], ["srt__btn", "source_types_lab"], ["tky_btn", "century_clock"], ["tt_btn", "timeline_twist"], ["jg_title", "jigsaw"], ["sd_title", "spotdiff"], ["so_title", "sorter"], ["cw_title", "crossword"], ["btn_order", "order"], ["bpz_title", "battle_puzzle"], ["m3_btn", "match_three"], ["mge_btn", "merge_eras"], ["bb_btn", "block_build"], ["hm_btn", "hero_match"], ["mu_title", "mutators"]]],
	["action", "hub_g_action", [["g2_title", "minigames2"], ["tide_btn", "tide_game"], ["mr_menu_title", "march_run"], ["cb_btn", "crossbow_game"], ["wd_btn", "wall_defense"], ["tg_menu_title", "tactics_grid"], ["cbt_title", "card_battle"], ["tun_title", "tunnels"], ["br_title", "boss_rush"], ["cou_menu", "courier"], ["hc_menu_title", "supply_run"], ["erun_btn", "era_runner"], ["dk_menu_title", "dike"], ["env_title", "envoy_duel"], ["vd_btn", "vo_duong"]]],
	["creative", "hub_g_creative", [["hqs_btn", "ask_the_source"], ["mmu_btn", "mini_museum"], ["sk_title", "stickers"], ["tm_title", "colouring"], ["bw_btn", "brush_write"], ["cmk_btn", "comic_maker"], ["pot_btn", "pottery"], ["qm_title", "quiz_maker"]]],
	["folk", "hub_g_folk", [["nlc_btn", "nong_lich"], ["itd__btn", "in_tranh_dong_ho"], ["oq_btn", "folk_games"], ["hl_title", "festival"], ["bchung_btn", "banh_chung"], ["dr_title", "drum"], ["ins_btn", "instruments"], ["bc_title", "bronze_cast"]]],
	["story", "hub_g_story", [["ohi_btn", "hoi_chuyen_ong_ba"], ["dil_btn", "day_in_life"], ["tm_btn", "tour_mode"], ["wi_btn", "what_if"], ["rf_btn", "reforms_compare"], ["tdn_btn", "court_swipe"], ["det_btn", "detective"], ["rs_btn", "role_story"], ["kq_title", "excavation"], ["cwk_btn", "citadel_walk"], ["tp_title", "trade_ports"], ["cr_title", "crossroads"], ["vl_title", "village"], ["rv_title", "river"]]],
	["lookup", "hub_g_lookup", [["scr__btn", "script_story"], ["ldo_btn", "map_legend_reader"], ["mtr_btn", "map_trail"], ["prh_btn", "proverb_hist"], ["hcm_btn", "ho_chi_minh"], ["hp_btn", "heritage_passport"], ["vw_btn", "vn_world"], ["qe_btn", "home_province"], ["wm_btn", "women_history"], ["eth_btn", "ethnic_groups"], ["sea_btn", "sea_islands"], ["jr_title", "journey"], ["gallery_btn", "gallery"], ["explore_people_btn", "people"], ["yl_title", "yearline"], ["td_title", "today"], ["cmp_title", "compare"], ["st_title", "stats"], ["cert_title", "certificate"], ["hr_menu", "heritage"], ["rl_title", "relations"], ["cm_title", "campaign_maps"], ["ltr_title", "letters"], ["mst_btn", "mastery"], ["btn_timeline", "timeline"]]],
]

## Scene routes that are deliberately NOT a button in the hub (reason in the comment).
const EXCLUDED := {
	"menu": "main menu", "explore": "this hub", "story": "opened from the episode list", "run": "the run itself, started from the menu",
	"results": "end-of-run screen", "settings": "opened from the menu", "shop": "opened from the menu", "parent": "parent area, behind a gate",
	"transfer": "save transfer, inside settings", "wardrobe": "opened from the home strip", "profiles": "opened from the menu",
	"worksheet": "teacher area", "exam": "teacher area", "lesson": "a lesson opened from a grade", "playtest": "developer tool",
	"keymap": "inside settings", "data_saver": "inside settings", "access_panel": "inside settings", "bingo": "opened from the classroom",
	"first_run": "first-start flow", "search": "opened from the menu", "season": "opened from the menu", "surprise": "opened from the menu",
	"grade": "school mode, opened from the classroom",
}


static func group_ids() -> Array:
	var out: Array = []
	for g in GROUPS:
		out.append(g[0])
	return out


static func group_entries(id: String, school: bool = true) -> Array:
	for g in GROUPS:
		if g[0] == id:
			return g[2].filter(func(it: Array) -> bool: return school or not SCHOOL_ROUTES.has(it[1]))
	return []


## Groups that are not empty for this mode.
static func visible_groups(school: bool) -> Array:
	var out: Array = []
	for g in GROUPS:
		if not group_entries(g[0], school).is_empty():
			out.append(g)
	return out


## Group id of a route ("" when none). Each route is in at most one group.
static func group_of(route: String) -> String:
	for g in GROUPS:
		for it in g[2]:
			if it[1] == route:
				return g[0]
	return ""


static func norm(s: String) -> String:
	return (load("res://src/core/search_index.gd") as GDScript).call("normalize", s)


## Entries whose visible label contains the typed text (accent and case insensitive). Empty query: none.
static func filter(entries: Array, q: String, limit: int = 40) -> Array:
	var nq: String = norm(q.strip_edges())
	var out: Array = []
	if nq == "":
		return out
	var seen := {}
	for it in entries:
		if seen.has(it[1]):
			continue
		if norm(Loc.t(it[0])).contains(nq):
			seen[it[1]] = true
			out.append(it)
			if out.size() >= limit:
				break
	return out


## Recent routes (newest first) that still exist in `entries`, at most RECENT_N.
static func recent_entries(saved: Variant, entries: Array) -> Array:
	var out: Array = []
	if not (saved is Array):
		return out
	for i in range(saved.size() - 1, -1, -1):
		if not (saved[i] is String):
			continue
		for it in entries:
			if it[1] == saved[i] and not out.has(it):
				out.append(it)
				break
		if out.size() >= RECENT_N:
			break
	return out


static func push_recent(saved: Variant, route: String) -> Array:
	return (load("res://src/core/picker_logic.gd") as GDScript).push_recent(saved, route, RECENT_N)
