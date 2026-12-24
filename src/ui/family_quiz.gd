extends Control
## "Ca nha cung doan": pass-and-play quiz for a child and an adult (or two kids). Logic: src/core/family_quiz.gd.
## Questions: Data.quiz (the lesson question bank). Static screens, no per-frame work.
## Flow: setup (who plays) -> [hand-over screen -> question -> feedback] x 10 -> results.
## Progress (Save): fam_runs (int), fam_best (best team score).
## Args: back (scene to return to, default "explore"), seed (int, fixed round for tests), mode ("adult" / "kids").

const FQ := preload("res://src/core/family_quiz.gd")
const Pal := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _mode := "adult"
var _round: Array = []
var _ti := 0
var _results: Array = []
var _hint_used := false
var _answered := false
var _score := 0
var _lock_until := 0   # ticks (ms) before which answer taps are ignored: a double tap on "Ready" must not answer
const LOCK_SEC := 0.5


func _ready() -> void:
	var content := UI.page(self, Loc.t("fam_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if FQ.pick_questions(Data.quiz, 1, 2).is_empty():
		_body.add_child(UI.label(Loc.t("fam_empty"), 24, Pal.color("bad")))
		return
	if str(args.get("mode", "")) in ["adult", "kids"]:
		start(str(args["mode"]))
	else:
		show_setup()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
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


func _txt(d: Variant) -> String:
	return Loc.both(d).replace("[i]", "").replace("[/i]", "")


func player_name(p: int) -> String:
	if _mode == "kids":
		return Loc.t("fam_name_k1") if p == 0 else Loc.t("fam_name_k2")
	return Loc.t("fam_name_child") if p == 0 else Loc.t("fam_name_adult")


# ---- setup ---------------------------------------------------------------------------------------

func show_setup() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("fam_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("fam_rules"), 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("fam_nodiff"), 19, Color(UI.INK, 0.75)))
	vb.add_child(UI.label(Loc.t("fam_mode_h"), 26, UI.RED))
	var first: Button = UI.primary(_btn(Loc.t("fam_mode_adult"), func(): start("adult")))
	vb.add_child(first)
	vb.add_child(_btn(Loc.t("fam_mode_kids"), func(): start("kids")))
	var best := int(Save.get_v("fam_best", 0))
	if best > 0:
		vb.add_child(UI.label(Loc.t("fam_end_best") % best, 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("fam_draft"), 16, Color(UI.INK, 0.7)))
	_focus.call_deferred(first)


func start(mode: String) -> void:
	_mode = mode
	_seed += 1
	_round = FQ.make_round(Data.quiz, _seed, FQ.LEN)
	_ti = 0
	_results = []
	_score = 0
	_show_handover()


# ---- a turn --------------------------------------------------------------------------------------

func _show_handover() -> void:
	_clear()
	_hint_used = false
	_answered = false
	var who := player_name(int(_round[_ti]["player"]))
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("fam_q_num") % [_ti + 1, _round.size()], 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("fam_team") % _score, 22, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("fam_pass") % who, 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("fam_pass_sub") % who, 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var go := UI.primary(_btn(Loc.t("fam_ready"), func(): _show_question(""), 72))
	vb.add_child(go)
	_focus.call_deferred(go)


func _show_question(feedback: String) -> void:
	_clear()
	var turn: Dictionary = _round[_ti]
	var q: Dictionary = turn["q"]
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("fam_q_num") % [_ti + 1, _round.size()], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("fam_turn") % player_name(int(turn["player"])), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("fam_team") % _score, 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(_txt(q["q"]), 26, UI.INK))
	var right := FQ.right_slot(turn)
	var picked := -1
	if _answered:
		picked = int(_results[_results.size() - 1]["picked"])
	var first: Button = null
	var lock := not _answered and not _hint_used
	var btns: Array = []
	for slot in (turn["order"] as Array).size():
		var ci: int = turn["order"][slot]
		var b := _btn("%s.  %s" % ["ABCDEFGH"[slot], _txt(q["choices"][ci])], func(): _tap(slot), 60)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = _answered or lock
		btns.append(b)
		if _answered and slot == right:
			b.add_theme_color_override("font_disabled_color", Pal.color("ok"))
		elif _answered and slot == picked:
			b.add_theme_color_override("font_disabled_color", Pal.color("bad"))
		vb.add_child(b)
		if first == null:
			first = b
	if lock:
		_lock_until = Time.get_ticks_msec() + int(LOCK_SEC * 1000.0)
		get_tree().create_timer(LOCK_SEC).timeout.connect(func() -> void:
			for bt in btns:
				if is_instance_valid(bt) and not _answered:
					bt.disabled = false)
	if not _answered:
		if _hint_used:
			vb.add_child(UI.label(Loc.t("fam_hint_head"), 19, UI.INDIGO))
			vb.add_child(UI.label(FQ.hint_for(q, Loc.lang), 22, UI.INK))
		else:
			vb.add_child(_btn(Loc.t("fam_hint_btn"), func(): show_hint(), 56))
		_focus.call_deferred(first)
		return
	var last: Dictionary = _results[_results.size() - 1]
	if bool(last["ok"]):
		vb.add_child(UI.label(Loc.t("fam_ok") % FQ.points(true, bool(last["hint"])), 24, Pal.color("ok")))
	else:
		var cd: Variant = q["choices"][q["answer"]]
		vb.add_child(UI.label(Loc.t("fam_no") % _txt(cd), 24, Pal.color("bad")))
	vb.add_child(UI.label(_txt(q["explain"]), 21, UI.INK))
	var is_last := _ti + 1 >= _round.size()
	var nb := UI.primary(_btn(Loc.t("fam_finish") if is_last else Loc.t("fam_next"), func(): next_turn(), 64))
	vb.add_child(nb)
	_focus.call_deferred(nb)


func show_hint() -> void:
	if _answered or _hint_used:
		return
	_hint_used = true
	_show_question("")


## A tap on an answer button; ignored while the question screen is still locked.
func _tap(slot: int) -> void:
	if Time.get_ticks_msec() < _lock_until:
		return
	answer(slot)


func answer(slot: int) -> void:
	if _answered:
		return
	var turn: Dictionary = _round[_ti]
	var ok := slot == FQ.right_slot(turn)
	_answered = true
	_results.append({"qid": str(turn["q"]["id"]), "player": int(turn["player"]), "picked": slot, "ok": ok, "hint": _hint_used})
	_score += FQ.points(ok, _hint_used)
	Sfx.play("win" if ok else "lose")
	_show_question("")


func next_turn() -> void:
	if not _answered:
		return
	_ti += 1
	if _ti >= _round.size():
		_show_results()
	else:
		_show_handover()


# ---- results -------------------------------------------------------------------------------------

func _show_results() -> void:
	_clear()
	var s := FQ.summary(_results, 2)
	var prev := int(Save.get_v("fam_best", 0))
	var best := maxi(prev, int(s["score"]))
	Save.set_v("fam_best", best)
	Save.set_v("fam_runs", int(Save.get_v("fam_runs", 0)) + 1)
	Save.save()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("fam_end_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("fam_end_team") % [s["score"], s["max"]], 28, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("fam_end_best") % best, 21, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	for p in 2:
		vb.add_child(UI.label(Loc.t("fam_end_player") % [player_name(p), s["correct"][p], s["asked"][p]], 23, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("fam_review_h"), 26, UI.RED))
	for i in _results.size():
		var r: Dictionary = _results[i]
		var turn: Dictionary = _round[i]
		var q: Dictionary = turn["q"]
		var ci: int = turn["order"][int(r["picked"])]
		var mark := Loc.t("fam_row_bad")
		if bool(r["ok"]):
			mark = Loc.t("fam_row_hint") if bool(r["hint"]) else Loc.t("fam_row_ok")
		vb.add_child(UI.label(Loc.pick(q["q"]), 18, Color(UI.INK, 0.75)))
		vb.add_child(UI.label(Loc.t("fam_row") % [i + 1, player_name(int(r["player"])), Loc.pick(q["choices"][ci]), mark], 20, Pal.color("ok") if bool(r["ok"]) else Pal.color("bad")))
	vb.add_child(UI.label(Loc.t("fam_miss_h"), 26, UI.RED))
	var misses: Array = s["misses"]
	if misses.is_empty():
		vb.add_child(UI.label(Loc.t("fam_miss_none"), 22, Pal.color("ok")))
	for r in misses:
		var q: Dictionary = {}
		for t in _round:
			if str(t["q"]["id"]) == str(r["qid"]):
				q = t["q"]
		vb.add_child(UI.label(Loc.pick(q["q"]), 20, UI.INK))
		vb.add_child(UI.label(Loc.t("fam_miss_line") % Loc.pick(q["choices"][q["answer"]]), 20, Pal.color("ok")))
		vb.add_child(UI.label(Loc.pick(q["explain"]), 19, UI.INK))
	vb.add_child(UI.label(Loc.t("fam_draft"), 16, Color(UI.INK, 0.7)))
	var again := UI.primary(_btn(Loc.t("fam_again"), func(): start(_mode)))
	vb.add_child(again)
	_focus.call_deferred(again)
