extends Control
## "Đấu trường thủ lĩnh" (boss arena): fight the boss of any unlocked episode on its own, or chain three random bosses
## with the hero's health carried over. Battle side: run.gd args.boss_only (docs/modules.md). Own best times only
## (Save br_*); the campaign (stars, done, merit) is never touched. Game numbers are game-only, not history.
## Args: back (default "explore"), result (the dict run.gd passes after a duel: shows the result view), episode.

const BR := preload("res://src/core/boss_rush_logic.gd")
const Diff := preload("res://src/core/difficulty.gd")

var args: Dictionary = {}
var open_bosses: Array = []
var _diff_btn: Button
var _chain_btn: Button
var _status: Label


func _ready() -> void:
	Sfx.music("story")
	open_bosses = BR.unlocked_bosses()
	var back := str(args.get("back", "explore"))
	var content := UI.page(self, Loc.t("br_title"), back)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	sc.add_child(body)
	if args.get("result", null) is Dictionary:
		_result_view(body, args["result"])
	body.add_child(UI.label(Loc.t("br_intro"), 22, UI.INK))
	_diff_btn = UI.button("", func(): cycle_difficulty(), Vector2(320, 60))
	body.add_child(_diff_btn)
	_refresh_diff()
	_chain_btn = UI.primary(UI.button(Loc.t("br_chain") % BR.CHAIN_LEN, func(): start_chain(), Vector2(0, 64)))
	_chain_btn.disabled = open_bosses.size() < 2
	body.add_child(_chain_btn)
	body.add_child(UI.label(Loc.t("br_chain_note") % BR.CHAIN_LEN, 18, Color(UI.INK, 0.75)))
	var cb := BR.best("chain")
	if cb > 0.0:
		body.add_child(UI.label(Loc.t("br_best_chain") % BR.fmt_time(cb), 20, UI.GREEN))
	_status = UI.label("", 20, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(_status)
	body.add_child(UI.label(Loc.t("br_list"), 24, UI.INDIGO))
	var open_ids: Array = open_bosses.map(func(b): return str(b["id"]))
	var first: Button = null
	for b in BR.bosses():
		var row := _boss_row(b, open_ids.has(str(b["id"])))
		body.add_child(row[0])
		if first == null and row[1] != null and not (row[1] as Button).disabled:
			first = row[1]
	body.add_child(UI.label(Loc.t("br_note"), 18, Color(UI.INK, 0.7)))
	if first != null:
		first.grab_focus()


func _boss_row(b: Dictionary, open: bool) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.label(Loc.pick(b["name"]), 22, UI.RED if open else Color(UI.INK, 0.5)))
	var info := "%s  -  %s" % [Loc.pick(b["title"]), Loc.t("br_hp") % int(b["hp"])]
	var bt := BR.best(str(b["id"]))
	if bt > 0.0:
		info += "  -  " + Loc.t("br_best") % BR.fmt_time(bt)
	col.add_child(UI.label(info, 17, Color(UI.INK, 0.8)))
	h.add_child(col)
	var id := str(b["id"])
	var btn := UI.button(Loc.t("br_fight") if open else Loc.t("br_locked"), func(): start_solo(id), Vector2(170, 56))
	btn.disabled = not open
	h.add_child(btn)
	return [h, btn]


func _result_view(body: VBoxContainer, r: Dictionary) -> void:
	var win := bool(r.get("win", false))
	var pn := VBoxContainer.new()
	pn.add_theme_constant_override("separation", 6)
	pn.add_child(UI.label(Loc.t("br_win") if win else Loc.t("br_lose"), 32, UI.GREEN if win else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if win:
		pn.add_child(UI.label(Loc.t("br_time") % BR.fmt_time(float(r.get("time", 0.0))), 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		pn.add_child(UI.label(Loc.t("br_new_best") if bool(r.get("new_best", false)) else Loc.t("br_best") % BR.fmt_time(float(r.get("best", 0.0))), 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var key := str(r.get("key", ""))
	var again: Button = UI.button(Loc.t("br_again"), func():
		if key == "chain":
			start_chain()
		else:
			start_solo(str(args.get("episode", key))), Vector2(0, 60))
	pn.add_child(again)
	body.add_child(UI.panel(pn))


func cycle_difficulty() -> void:
	var nxt: String = Diff.IDS[(Diff.IDS.find(Diff.current()) + 1) % Diff.IDS.size()]
	Diff.store(nxt)
	Save.save()
	_refresh_diff()


func _refresh_diff() -> void:
	_diff_btn.text = Diff.text("dfc_chip") % Diff.text("dfc_" + Diff.current())


## Start a single duel (refused with false when that boss is not unlocked).
func start_solo(id: String) -> bool:
	if not BR.boss_id_ok(id):
		return false
	Fx.goto("run", BR.solo_args(id, str(args.get("back", "explore"))))
	return true


## Start the chain of three random unlocked bosses.
func start_chain() -> bool:
	var ids: Array = open_bosses.map(func(b): return str(b["id"]))
	if ids.size() < 2:
		if _status:
			_status.text = Loc.t("br_need_more")
		return false
	var pick := BR.pick_chain(ids, int(Time.get_ticks_usec()))
	Fx.goto("run", BR.chain_args(pick, str(args.get("back", "explore"))))
	return true
