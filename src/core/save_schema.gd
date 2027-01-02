extends RefCounted
## Types of the per-feature save keys (the core keys are typed by Save._defaults()).
## A value of the wrong type is dropped, so the screen falls back to its own default instead of crashing on
## int() / bool() / a typed variable. Keys that are not listed are left alone; their readers check the type.

const NUMBERS := [
	"an_best_random", "an_best_streak", "an_runs", "bc_runs", "br_runs", "br_wins", "brush_guess_best",
	"brush_guess_stars", "bt_timer", "bz_best", "cbt_runs", "ce_runs", "chr_best", "chr_runs", "cm_runs",
	"crossbow_runs", "crossbow_wins", "daily_last", "daily_streak", "daily_total", "dil_runs", "dk_runs",
	"drum_best", "duel_day", "duel_merit_today", "env_runs", "fam_best", "fam_runs", "gy_best5",
	"gy_best_endless", "gy_daily_day", "hc_runs", "hcm_order_best", "hcm_order_runs", "hcm_quiz_best",
	"hcm_quiz_runs", "hl_rounds", "hl_tour_best", "hl_tours", "hnb_rounds", "hnb_stars", "hr_best", "hr_runs",
	"itd_runs", "kq_runs", "ldo_best", "ldo_legend_done", "ldo_runs", "march_best", "march_runs",
	"march_stars", "march_wins", "march_xp", "mil_games", "mtr_runs", "mu_runs", "mu_wins", "nlc_best",
	"nlc_best_fast", "nlc_runs", "on_runs", "oq_best_streak", "oq_games", "oq_local_games", "oq_wins",
	"pt_limit", "pt_seconds", "py_best", "py_games", "qm_best", "qm_runs", "rf_order_best", "rf_order_runs",
	"rf_quiz_best", "rf_quiz_runs", "river_best", "rl_runs", "scr_best", "sea_best", "sea_runs", "snd_best",
	"snd_runs", "srt_best", "srt_runs", "text_scale", "tg_runs", "tp_runs", "tun_runs", "tv_primer", "tv_runs",
	"village_merit_peak", "vw_order_best", "vw_order_runs", "vw_org_best", "vw_org_runs", "wc_mode",
	"wg_last_day", "wg_streak", "wi_quiz_best", "wi_quiz_runs", "wm_match_best", "wm_match_runs",
	"wm_quiz_best", "wm_quiz_runs", "wt_order_best", "wt_runs", "yld_runs", "yld_summits", "yld_top",
]
const BOOLS := [
	"ac_labels", "auto_attack", "battle_3d", "banhchung_easy", "bc_relaxed", "bch_easy", "big_text", "brush_easy",
	"cb_marks", "cbt_assist", "cbt_seen_help", "cfw_on", "coop", "cou_easy", "cou_help_seen", "cwk_easy",
	"det_easy", "ds_voice", "dyslexia", "env_assist", "env_seen_help", "erun_easy", "erun_short", "haptics",
	"hc_assist", "hc_seen", "high_contrast", "hl_light", "hl_seen", "itd_slow", "kq_assist", "kq_seen_help",
	"learn", "learn_seen", "low_fx", "ltr_all", "m3_easy", "march_easy", "mge_easy", "mil_easy", "motion", "mute", "muted", "ohi_save",
	"oq_assist", "oq_seen_help", "pot_easy", "read_aloud", "reduce_motion", "sc_hide_name", "tg_easy",
	"tide_easy", "tp_assist", "tun_assist", "tutorial_off",
]
const STRINGS := ["difficulty", "ds_mode", "hl_ai", "km_touch_hand", "km_touch_size", "pal_mode", "parent_pin", "pt_day"]
const ARRAYS := ["badges", "bc_gallery", "gy_daily_scores", "hr_seen", "seasons_done", "secrets"]
const DICTS := [
	"acc_prev", "adapt", "bc_easy", "bc_stars", "cosmetic", "endless_best", "hl_best", "hl_best_light",
	"hl_h2h", "hl_vs", "mastery", "pm_fill", "skill_marks",
]


static func repair(dd: Dictionary) -> void:
	for k in NUMBERS:
		var v: Variant = dd.get(k)
		if dd.has(k) and not ((v is int or v is float) and is_finite(float(v))):
			dd.erase(k)
	for group in [[BOOLS, TYPE_BOOL], [STRINGS, TYPE_STRING], [ARRAYS, TYPE_ARRAY], [DICTS, TYPE_DICTIONARY]]:
		for k in group[0]:
			if dd.has(k) and typeof(dd[k]) != group[1]:
				dd.erase(k)
	# one level down where a number is read straight out of the dictionary
	var eb: Variant = dd.get("endless_best")
	if eb is Dictionary:
		for k in (eb as Dictionary).keys():
			if not (eb[k] is int or eb[k] is float):
				eb.erase(k)
