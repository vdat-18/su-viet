extends Control
## "Nong lich" (a lunar year on the farm): 24 half-month turns named by the tiet khi, one job per turn, abstract levels of
## rice / labour / morale / dike. NORTHERN RED RIVER DELTA only. Logic: src/core/nong_lich.gd. Data: src/data/nong_lich.json.
## Strings: src/data/ui/nong_lich.json (prefix nlc_). AI draft, needs teacher review: docs/research/nong_lich.md.
## Static screen: no _process, no timer, no tween; it is rebuilt only when the player acts (the idle detector lets it rest).
## Header, home card, turn plaque and year-end card: game_shell.gd (no help button: the tests count the buttons of a turn).
## Layout: containers and anchors only (the canvas width varies); the page scrolls, so 844x390 fits.
## Progress (Save): nlc_best / nlc_best_fast (int, best score per mode), nlc_runs (int), nlc_stamps (Array of ids), nlc_codex (Array of ids).
##   Replays cannot farm: only the best score is kept and stamps / cards are earned once.
## Args: back (default "menu"), seed (int, fixed year for tests), fast (bool), mode ("full" / "fast" starts a year at once).

const NL := preload("res://src/core/nong_lich.gd")
const PAL := preload("res://src/core/palette.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _page: VBoxContainer
var _plaque_on := true
var _turn_lbl: Label
var _s: Dictionary = {}
var _seed := 0
var _fast := false
var _stage := "home"
var _steps: Array = []
var _hungry_before := 0
var _lock_until := 0          ## ms: buttons ignore taps for a moment after a page rebuild (double-tap guard)
var _lock_ms := 500
var _saved := false
var _new: Dictionary = {}     ## what the finished year just earned {best, stamps, codex}


func _ready() -> void:
	var content := Shell.open(self, Loc.t("nlc_title"), str(args.get("back", "menu")))
	_page = content
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_fast = bool(args.get("fast", false))
	var m := str(args.get("mode", ""))
	if m == "full" or m == "fast":
		start(m == "fast")
	else:
		show_home()


func platform_idle() -> bool:
	return true


func _locked() -> bool:
	return Time.get_ticks_msec() < _lock_until


func _arm() -> void:
	_lock_until = Time.get_ticks_msec() + _lock_ms


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## The plaque belongs to a round; a list or a card to read has none.
func _readouts(on: bool) -> void:
	if on != _plaque_on:
		_plaque_on = on
		_page.get_meta("shell").on_card(-1 if on else 1)


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _small(vb: Control, text: String, role: String = "") -> void:
	var col := Color(UI.INK, 0.75) if role == "" else PAL.text_color(role)
	vb.add_child(UI.label(text, 18, col))


## One store of the farm: name, coins for the level, and the level in words (never colour alone).
func _meter(name: String, v: int) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	vb.add_child(UI.label(name, UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	row.add_child(UI.pips(v + 1, NL.MAXL + 1, 20))
	row.add_child(UI.label(Loc.t("nlc_lv_" + NL.level_name(v)), UI.T_CAPTION, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	vb.add_child(row)
	var c := UI.card(vb)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _term_name(i: int) -> String:
	var t := NL.term(i)
	return "%s (%s)" % [str(t["vi"]), str(t["en"])]


func _crop_name(c: String) -> String:
	return Loc.t("nlc_crop_" + c)


func _label_text(l: String) -> String:
	return Loc.t("nlc_label_" + l)


# ---- progress ----------------------------------------------------------------------------------------------

func best(fast: bool = false) -> int:
	return int(Save.get_v("nlc_best_fast" if fast else "nlc_best", 0))


func _arr(k: String) -> Array:
	var v: Variant = Save.get_v(k, [])
	return (v as Array).duplicate() if v is Array else []


## Saves a finished year once. Only the best score is kept; stamps and cards are earned once.
func _save_year() -> void:
	if _saved:
		return
	_saved = true
	var sc := NL.score(_s)
	var old := best(_fast)
	var stamps := _arr("nlc_stamps")
	var cards := _arr("nlc_codex")
	var new_stamps: Array = []
	var new_cards: Array = []
	for id in NL.stamps(_s):
		if not stamps.has(id):
			stamps.append(id)
			new_stamps.append(id)
	for id in NL.codex_unlocks(_s):
		if not cards.has(id):
			cards.append(id)
			new_cards.append(id)
	Save.set_v("nlc_best_fast" if _fast else "nlc_best", maxi(old, sc))
	Save.set_v("nlc_runs", int(Save.get_v("nlc_runs", 0)) + 1)
	Save.set_v("nlc_stamps", stamps)
	Save.set_v("nlc_codex", cards)
	Save.save()
	_new = {"best": sc > old, "old": old, "stamps": new_stamps, "codex": new_cards}


# ---- home --------------------------------------------------------------------------------------------------

func show_home() -> void:
	_stage = "home"
	_clear()
	_arm()
	var about := VBoxContainer.new()
	# fixed width: words that wrap by the scrollbar's coming and going would make the card resize for ever
	about.custom_minimum_size.x = 600
	about.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	about.add_theme_constant_override("separation", UI.S2)
	about.add_child(UI.label(Loc.t("nlc_region"), UI.T_BODY, UI.RED))
	_small(about, Loc.t("nlc_abstract"))
	_small(about, Loc.t("nlc_draft"), "warn")
	var ways := VBoxContainer.new()
	ways.custom_minimum_size.x = 350
	ways.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ways.add_theme_constant_override("separation", UI.S3)
	var first := UI.primary(_btn(Loc.t("nlc_mode_full"), func(): _tap_start(false), 84))
	ways.add_child(first)
	ways.add_child(_btn(Loc.t("nlc_mode_fast"), func(): _tap_start(true), 64))
	_small(ways, Loc.t("nlc_mode_d_fast"))
	ways.add_child(_btn(Loc.t("nlc_codex_btn") % [_arr("nlc_codex").size(), NL.codex().size()], _tap_codex))
	ways.add_child(UI.label(Loc.t("nlc_best") % [best(false), NL.SCORE_MAX], UI.T_CAPTION, UI.GOLD_TEXT))
	ways.add_child(UI.label(Loc.t("nlc_best_fast") % [best(true), NL.SCORE_MAX], UI.T_CAPTION, UI.GOLD_TEXT))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("nlc_intro")]), "body": about, "extra": ways, "wide": true,
		"seal": "done" if maxi(best(false), best(true)) > 0 else "", "note": Loc.t("nlc_runs") % int(Save.get_v("nlc_runs", 0))})
	_focus(first)


func _tap_start(fast: bool) -> void:
	if _locked():
		return
	start(fast)


func _tap_codex() -> void:
	if not _locked():
		show_codex()


func _tap_home() -> void:
	if not _locked():
		show_home()


func _tap_again() -> void:
	if not _locked():
		start(_fast)


func start(fast: bool) -> void:
	_fast = fast
	_seed += 1
	_s = NL.new_game(_seed, fast)
	_saved = false
	_new = {}
	_steps = []
	_show_turn()


# ---- codex -------------------------------------------------------------------------------------------------

func show_codex() -> void:
	_stage = "codex"
	_clear()
	_readouts(false)
	_arm()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("nlc_codex_h"), 28, UI.RED))
	var have := _arr("nlc_codex")
	for e in NL.codex():
		if have.has(str(e["id"])):
			vb.add_child(UI.label(Loc.pick(e["title"]), 24, UI.INDIGO))
			vb.add_child(UI.label(_label_text(str(e["label"])), 18, PAL.text_color("warn") if str(e["label"]) != "true" else PAL.text_color("ok")))
			vb.add_child(UI.label(Loc.pick(e["text"]), 20, UI.INK))
			if Loc.bilingual:
				var o := Loc.pick(e["text"], Loc.other())
				if o != "" and o != Loc.pick(e["text"]):
					vb.add_child(UI.label(o, 17, Color(UI.INK, 0.65)))
		else:
			vb.add_child(UI.label("? " + Loc.t("nlc_codex_locked"), 20, Color(UI.INK, 0.6)))
	_small(vb, Loc.t("nlc_ai_review"), "warn")
	var back := _btn(Loc.t("nlc_to_home"), _tap_home, 56)
	vb.add_child(back)
	_focus.call_deferred(back)


# ---- a turn --------------------------------------------------------------------------------------------------

func _status(vb: Control, after_result: bool = false) -> void:
	var t := int(_s["turn"])
	if not (after_result and NL.is_done(_s)):   ## after the last turn there is no "next turn" to name
		var term := NL.term(t)
		var total := NL.TURNS / 2 if bool(_s["fast"]) else NL.TURNS
		var num := mini(t / 2 + 1, total) if bool(_s["fast"]) else mini(t + 1, total)
		if after_result:
			vb.add_child(UI.label(Loc.t("nlc_next_h") + " " + Loc.t("nlc_turn") % [num, total], 20, UI.INDIGO))
		else:
			_turn_lbl = Shell.stat(_page, "turn")
			_turn_lbl.text = Loc.t("nlc_turn") % [num, total]
			_readouts(true)
		vb.add_child(UI.label(Loc.t("nlc_term_line") % [str(term["vi"]), str(term["en"]), int(term["day"]), int(term["month"])], 26, UI.RED))
	var fl := HFlowContainer.new()
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.add_theme_constant_override("h_separation", UI.S2)
	fl.add_theme_constant_override("v_separation", UI.S2)
	vb.add_child(fl)
	for r in [["rice", "nlc_res_rice"], ["labour", "nlc_res_labour"], ["morale", "nlc_res_morale"], ["dike", "nlc_res_dike"]]:
		fl.add_child(_meter(Loc.t(str(r[1])), int(_s[r[0]])))
	for c in NL.CROPS:
		var cr: Dictionary = NL.crop(_s, c)
		var st := Loc.t("nlc_st_%d" % int(cr["stage"]))
		if int(cr["stage"]) in [1, 2, 3]:
			if int(cr["weeded"]) == 1:
				st += ", " + Loc.t("nlc_weeded")
			if int(cr["dmg"]) > 0:
				st += ", " + Loc.t("nlc_damaged") + " " + "!".repeat(int(cr["dmg"]))
		_small(vb, Loc.t("nlc_crop_line") % [_crop_name(c), st])


func _proverb_box(vb: Control, id: String) -> void:
	vb.add_child(UI.label(Loc.t("nlc_hint_h"), 20, UI.INDIGO))
	if id == "":
		_small(vb, Loc.t("nlc_hint_none"))
		return
	var p := NL.proverb(id)
	vb.add_child(UI.label("\"%s\"" % str(p["vi"]), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("nlc_proverb_attr") % [Loc.pick(p["attribution"]), _label_text(str(p["label"]))], 18, PAL.text_color("warn")))
	if Loc.lang != "vi" or Loc.bilingual:
		_small(vb, Loc.t("nlc_proverb_en") % str(p["en"]))
	_small(vb, Loc.t("nlc_proverb_src"))
	_small(vb, Loc.t("nlc_hint_note"))


func _show_turn() -> void:
	_stage = "turn"
	_clear()
	_arm()
	var vb := _scroll()
	var wide := get_viewport_rect().size.x >= 800.0   ## landscape: info on the left, the actions beside it
	var info: VBoxContainer = vb
	var side: VBoxContainer = vb
	if wide:
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 16)
		vb.add_child(hb)
		info = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_stretch_ratio = 1.2
		info.add_theme_constant_override("separation", 8)
		hb.add_child(info)
		side = VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", 8)
		hb.add_child(side)
	_status(info)
	var t := int(_s["turn"])
	_proverb_box(info, NL.hint_at(_s, t))
	if bool(_s["fast"]) and t + 1 < NL.TURNS:
		## fast mode: the second half-month passes by itself, so its sign is shown now, while the player can still act
		info.add_child(UI.label(Loc.t("nlc_hint_next_h"), 20, UI.INDIGO))
		var nh := NL.hint_at(_s, t + 1)
		if nh == "":
			_small(info, Loc.t("nlc_hint_none"))
		else:
			var p := NL.proverb(nh)
			info.add_child(UI.label("\"%s\"" % str(p["vi"]), 22, UI.INK))
			if Loc.lang != "vi" or Loc.bilingual:
				_small(info, Loc.t("nlc_proverb_en") % str(p["en"]))
	side.add_child(UI.label(Loc.t("nlc_pick_h"), 20, UI.INDIGO))
	var grid := GridContainer.new()
	grid.columns = 1 if wide else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	side.add_child(grid)
	var first: Button = null
	for a in NL.ACTIONS:
		var act: String = a
		var b := _btn(Loc.t("nlc_btn_" + act), choose.bind(act), 58)
		grid.add_child(b)
		if first == null:
			first = b
	_focus.call_deferred(first)


## Public so tests can play without clicking. Ignored while the page is still settling (double-tap guard).
func choose(action: String) -> void:
	if _stage != "turn" or _locked() or NL.is_done(_s):
		return
	_hungry_before = int(_s["hungry"])
	_steps = NL.play(_s, action)
	_show_result()


func _show_result() -> void:
	_stage = "result"
	_clear()
	_arm()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("nlc_result_h"), 28, UI.RED))
	var tun := NL.tuning()
	for st in _steps:
		var tn := int(st["turn"])
		vb.add_child(UI.label(_term_name(tn), 21, UI.INDIGO))
		var eff := str(st["effect"])
		var bad := eff in ["sow_off_season", "tired", "celebrate_empty"]
		var mark := "x " if bad else ("+ " if eff.ends_with("_ok") else "")
		vb.add_child(UI.label(mark + Loc.t("nlc_fx_" + eff), 22, PAL.text_color("bad") if bad else UI.INK))
		var ev := str(st["event"])
		if ev != "":
			vb.add_child(UI.label(Loc.t("nlc_event_line") % Loc.t("nlc_evn_" + ev), 20, UI.INDIGO))
			var ee := str(st["event_effect"])
			var harm := ee.ends_with("_hurt") or ee.ends_with("_lost") or ee == "festival_missed"
			vb.add_child(UI.label(("! " if harm else "") + Loc.t("nlc_ev_" + ee), 21, PAL.text_color("bad") if harm else PAL.text_color("ok")))
			if event_is_fest(ev):
				_small(vb, Loc.t("nlc_event_fest_note"))
		if str(st["hint"]) != "":
			_small(vb, Loc.t("nlc_hint_true") if _hint_ok(st) else Loc.t("nlc_hint_false"))
		if NL._has_turn(tun["eat_turns"], tn):
			_small(vb, Loc.t("nlc_hungry_note") if int(_s["hungry"]) > _hungry_before else Loc.t("nlc_eat_note"),
				"bad" if int(_s["hungry"]) > _hungry_before else "")
	_status(vb, true)
	var last := NL.is_done(_s)
	if last:
		_save_year()   ## saved as soon as the year ends, so leaving here keeps the stamps and cards
	var nb := UI.primary(_btn(Loc.t("nlc_finish") if last else Loc.t("nlc_next"), func(): _next()))
	vb.add_child(nb)
	_focus.call_deferred(nb)


func event_is_fest(id: String) -> bool:
	return str(NL.event_def(id).get("kind", "")) == "festival"


func _hint_ok(st: Dictionary) -> bool:
	var e := NL.event_def(str(st["event"]))
	var p := NL.proverb(str(st["hint"]))
	return not e.is_empty() and str(e.get("hint", "")) == str(p.get("sign", "?"))


func _next() -> void:
	if _locked():
		return
	if NL.is_done(_s):
		_save_year()
		_show_report()
	else:
		_show_turn()


# ---- report --------------------------------------------------------------------------------------------------

func _show_report() -> void:
	_stage = "report"
	_clear()
	_arm()
	var sc := NL.score(_s)
	var st := NL.stars(sc)
	var fresh_best := bool(_new.get("best", false))
	var why: Array = []
	for ln in NL.report(_s):
		why.append(report_text(ln))
	var won: Array = []
	for id in NL.stamps(_s):
		var nm := Loc.t("nlc_stamp_" + str(id))
		won.append(Loc.t("nlc_stamp_new") % nm if (_new.get("stamps", []) as Array).has(id) else nm + " (" + Loc.t("nlc_stamp_have") + ")")
	if not won.is_empty():
		won.push_front(Loc.t("nlc_stamps_h") + ":")
	for id in (_new.get("codex", []) as Array):
		for e in NL.codex():
			if str(e["id"]) == str(id):
				won.append(Loc.t("nlc_codex_new") % Loc.pick(e["title"]))
	Shell.finish(_body, {"won": st > 0, "head": Loc.t("nlc_rep_h"), "score": sc, "score_fmt": "%d/" + str(NL.SCORE_MAX), "stars": st,
		"new_best": fresh_best, "best": Loc.t("nlc_new_best") if fresh_best else Loc.t("nlc_not_best") % best(_fast),
		"stats": won, "learn_title": Loc.t("nlc_rep_sub"), "learn": why, "note": Loc.t("nlc_ai_review"),
		"buttons": [[Loc.t("nlc_to_home"), _tap_home, "quiet"], [Loc.t("nlc_again"), _tap_again, "primary"]]})


## The text of one report line (see NL.report): crop name first, then the tiet khi name.
func report_text(ln: Dictionary) -> String:
	var a: Array = []
	if str(ln["crop"]) != "":
		a.append(_crop_name(str(ln["crop"])))
	if int(ln["turn"]) >= 0:
		a.append(_term_name(int(ln["turn"])))
	var txt := Loc.t(str(ln["key"]))
	return txt % a if not a.is_empty() else txt
