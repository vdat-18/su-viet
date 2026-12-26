extends Control
## "Ca nha cung doan": pass-and-play quiz for a child and an adult (or two kids). Logic: src/core/family_quiz.gd.
## Questions: Data.quiz (the lesson question bank). Static screens, no per-frame work.
## Flow: setup (who plays) -> [hand-over screen -> question -> feedback] x 10 -> results.
## Progress (Save): fam_runs (int), fam_best (best team score).
## Args: back (scene to return to, default "explore"), seed (int, fixed round for tests), mode ("adult" / "kids").

const FQ := preload("res://src/core/family_quiz.gd")
const Pal := preload("res://src/core/palette.gd")
const Shell := preload("res://src/ui/game_shell.gd")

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
	_body = Shell.open(self, Loc.t("fam_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("fam_intro"), Loc.t("fam_rules")])})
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
	vb.add_theme_constant_override("separation", 10)
	var sheet := UI.panel(vb)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(sheet)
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
	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S3)
	modes.add_child(UI.heading(Loc.t("fam_mode_h"), UI.T_H3))
	modes.add_child(UI.primary(_btn(Loc.t("fam_mode_adult"), func(): start("adult"), 72)))
	modes.add_child(_btn(Loc.t("fam_mode_kids"), func(): start("kids"), 72))
	var best := int(Save.get_v("fam_best", 0))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("fam_intro"), Loc.t("fam_rules")]), "extra": modes, "wide": true,
		"best": Loc.t("fam_end_best") % best if best > 0 else "", "seal": "done" if best > 0 else "",
		"note": Loc.t("fam_nodiff") + "\n" + Loc.t("fam_draft")})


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
	var where := UI.label(Loc.t("fam_q_num") % [_ti + 1, _round.size()], UI.T_BODY, UI.INDIGO)
	Shell.intro(_body, {"lead": Loc.t("fam_pass") % who, "steps": [Loc.t("fam_pass_sub") % who], "aside": where,
		"best": Loc.t("fam_team") % _score, "start_text": Loc.t("fam_ready"), "start": func(): _show_question("")})


## The header's readouts: the family's points and which question this is.
func _hud() -> void:
	var pts := Shell.stat(_body, "score", "coin")
	pts.text = Loc.t("fam_team") % _score
	Shell.stat(_body, "question").text = Loc.t("fam_q_num") % [_ti + 1, _round.size()]


func _show_question(feedback: String) -> void:
	_clear()
	var turn: Dictionary = _round[_ti]
	var q: Dictionary = turn["q"]
	_hud()
	var vb := _scroll()
	vb.add_child(UI.badge(Loc.t("fam_turn") % player_name(int(turn["player"])), "indigo" if int(turn["player"]) == 0 else "red"))
	vb.add_child(UI.heading(_txt(q["q"]), UI.T_H3, UI.INK))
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
		vb.add_child(_verdict("ok", Loc.t("fam_ok") % FQ.points(true, bool(last["hint"]))))
	else:
		var cd: Variant = q["choices"][q["answer"]]
		vb.add_child(_verdict("bad", Loc.t("fam_no") % _txt(cd)))
	vb.add_child(UI.label(_txt(q["explain"]), 21, UI.INK))
	var is_last := _ti + 1 >= _round.size()
	var nb := UI.primary(_btn(Loc.t("fam_finish") if is_last else Loc.t("fam_next"), func(): next_turn(), 64))
	vb.add_child(nb)
	_focus.call_deferred(nb)


## Tick or cross with its sentence.
func _verdict(kind: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var m := UI.mark(kind)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(m)
	var l := UI.heading(text, UI.T_H3, Pal.color(kind))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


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
	if ok:
		Shell.bump(Shell.stat(_body, "score", "coin"))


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
	var stats: Array = []
	for p in 2:
		stats.append(Loc.t("fam_end_player") % [player_name(p), s["correct"][p], s["asked"][p]])
	var misses: Array = s["misses"]
	if misses.is_empty():
		stats.append(Loc.t("fam_miss_none"))
	var learn: Array = []
	for r in misses:
		var q: Dictionary = {}
		for t in _round:
			if str(t["q"]["id"]) == str(r["qid"]):
				q = t["q"]
		learn.append("%s\n[color=#%s]%s[/color]\n%s" % [_safe(q["q"]), UI.GREEN.to_html(false),
			Loc.t("fam_miss_line") % _safe(q["choices"][q["answer"]]), _safe(q["explain"])])
	var review := VBoxContainer.new()
	review.add_theme_constant_override("separation", UI.S2)
	review.add_child(UI.heading(Loc.t("fam_review_h"), UI.T_H3))
	for i in _results.size():
		var r: Dictionary = _results[i]
		var turn: Dictionary = _round[i]
		var q: Dictionary = turn["q"]
		var ci: int = turn["order"][int(r["picked"])]
		var mark := Loc.t("fam_row_bad")
		if bool(r["ok"]):
			mark = Loc.t("fam_row_hint") if bool(r["hint"]) else Loc.t("fam_row_ok")
		review.add_child(UI.label(Loc.pick(q["q"]), UI.T_CAPTION, UI.INK_SOFT))
		review.add_child(UI.label(Loc.t("fam_row") % [i + 1, player_name(int(r["player"])), Loc.pick(q["choices"][ci]), mark], 20, Pal.color("ok") if bool(r["ok"]) else Pal.color("bad")))
	Shell.finish(_body, {"won": int(s["score"]) > 0, "head": Loc.t("fam_end_title"), "score": int(s["score"]),
		"score_fmt": "%%d / %d" % int(s["max"]), "best": Loc.t("fam_end_best") % best if best > 0 else "",
		"new_best": int(s["score"]) > prev, "stats": stats, "learn_title": Loc.t("fam_miss_h"), "learn": learn,
		"body": UI.card(review), "note": Loc.t("fam_draft"),
		"buttons": [[Loc.t("fam_again"), func(): start(_mode), "primary"]]})


## A text from the question bank, for a line with colour markup.
func _safe(d: Variant) -> String:
	return Loc.pick(d).replace("[i]", "").replace("[/i]", "").replace("[", "[lb]")
