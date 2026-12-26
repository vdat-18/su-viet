extends Control
## "Đấu trường thủ lĩnh" (boss arena): fight the boss of any unlocked episode on its own, or chain three random bosses
## with the hero's health carried over. Battle side: run.gd args.boss_only (docs/modules.md). Own best times only
## (Save br_*); the campaign (stars, done, merit) is never touched. Game numbers are game-only, not history.
## Args: back (default "explore"), result (the dict run.gd passes after a duel: shows the result view), episode.

const Shell := preload("res://src/ui/game_shell.gd")
const BR := preload("res://src/core/boss_rush_logic.gd")
const Diff := preload("res://src/core/difficulty.gd")

var args: Dictionary = {}
var open_bosses: Array = []
var _diff_btn: Button
var _chain_btn: Button
var _status: Label
var _body: VBoxContainer


func _ready() -> void:
	Sfx.music("story")
	open_bosses = BR.unlocked_bosses()
	_body = Shell.open(self, Loc.t("br_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("br_intro"), Loc.t("br_chain_note") % BR.CHAIN_LEN])})
	if args.get("result", null) is Dictionary:
		_result_view(args["result"])
	else:
		_show_list()


func _clear() -> void:
	_status = null
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _show_list() -> void:
	_clear()
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", UI.S2)
	_diff_btn = UI.button("", cycle_difficulty, Vector2(320, 60))
	side.add_child(_diff_btn)
	_refresh_diff()
	_chain_btn = UI.primary(UI.button(Loc.t("br_chain") % BR.CHAIN_LEN, start_chain, Vector2(320, 64)))
	_chain_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chain_btn.disabled = open_bosses.size() < 2
	side.add_child(_chain_btn)
	side.add_child(UI.label(Loc.t("br_chain_note") % BR.CHAIN_LEN, UI.T_CAPTION, UI.INK_SOFT))
	_status = UI.label(Loc.t("br_need_more") if _chain_btn.disabled else "", UI.T_CAPTION, UI.RED)
	_status.visible = _status.text != ""
	side.add_child(_status)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size = Vector2(460, 0)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", UI.S2)
	rows.add_child(UI.heading(Loc.t("br_list"), UI.T_H3, UI.INDIGO))
	var open_ids: Array = open_bosses.map(func(b): return str(b["id"]))
	var first: Button = null
	for b in BR.bosses():
		var row := _boss_row(b, open_ids.has(str(b["id"])))
		rows.add_child(row[0])
		if first == null and not (row[1] as Button).disabled:
			first = row[1]
	var cb := BR.best("chain")
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("br_intro")]), "best": Loc.t("br_best_chain") % BR.fmt_time(cb) if cb > 0.0 else "",
		"extra": rows, "aside": side, "wide": true, "note": Loc.t("br_note")})
	if first != null:
		first.grab_focus()


func _boss_row(b: Dictionary, open: bool) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.label(Loc.pick(b["name"]), 22, UI.RED if open else UI.INK_SOFT))
	var info := "%s  -  %s" % [Loc.pick(b["title"]), Loc.t("br_hp") % int(b["hp"])]
	var bt := BR.best(str(b["id"]))
	if bt > 0.0:
		info += "  -  " + Loc.t("br_best") % BR.fmt_time(bt)
	col.add_child(UI.label(info, UI.T_CAPTION, UI.INK_SOFT))
	h.add_child(col)
	var id := str(b["id"])
	var btn := UI.button(Loc.t("br_fight") if open else Loc.t("br_locked"), func(): start_solo(id), Vector2(170, 56))
	btn.disabled = not open
	h.add_child(btn)
	return [UI.card(h) if open else UI.well(h), btn]


func _result_view(r: Dictionary) -> void:
	_clear()
	var win := bool(r.get("win", false))
	var record := bool(r.get("new_best", false))
	var key := str(r.get("key", ""))
	var again := func():
		if key == "chain":
			start_chain()
		else:
			start_solo(str(args.get("episode", key)))
	var spec := {"won": win, "head": Loc.t("br_win") if win else Loc.t("br_lose"), "new_best": record, "note": Loc.t("br_note"),
		"buttons": [[Loc.t("br_list"), _show_list, "quiet"], [Loc.t("br_again"), again, "primary"]]}
	if win:
		var best := Loc.t("br_new_best") if record else Loc.t("br_best") % BR.fmt_time(float(r.get("best", 0.0)))
		spec["best"] = best.left(1).to_upper() + best.substr(1)
		spec["stats"] = [Loc.t("br_time") % BR.fmt_time(float(r.get("time", 0.0)))]
	Shell.finish(_body, spec)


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
			_status.show()
		return false
	var pick := BR.pick_chain(ids, int(Time.get_ticks_usec()))
	Fx.goto("run", BR.chain_args(pick, str(args.get("back", "explore"))))
	return true
