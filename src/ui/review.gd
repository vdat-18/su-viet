extends Control
## "Thi Hương" review: 10 questions from episodes the player has reached.
## Questions due today (src/core/srs.gd) come first, then other misses; every answer shows an explanation.

const SRS := preload("res://src/core/srs.gd")
const Daily := preload("res://src/ui/daily.gd")

var args: Dictionary = {}
var _qs: Array = []
var _i := 0
var _right := 0
var _content: VBoxContainer
var _status: Label

const N := 10


func _ready() -> void:
	Daily.ensure_strings()
	Sfx.music("story")
	_content = UI.page(self, Loc.t("review_title"), str(args.get("back", "menu")))
	_content.add_child(UI.label(Loc.t("daily_due") % SRS.due_count(), 22, UI.RED))
	_qs = _pick_questions()
	_status = UI.label("", 22, UI.INDIGO)
	_content.add_child(_status)
	if _qs.is_empty():
		_status.text = Loc.t("review_empty")
		return
	_next()


func _reached_episodes() -> Array:
	var out: Array = []
	for e in Data.episodes:
		var id := str(e["id"])
		var any_card := false
		for c in e.get("codex", []):
			if Save.has_codex(str(c["id"])):
				any_card = true
				break
		if Save.episode_done(id) or any_card:
			out.append(id)
	return out


func _pick_questions() -> Array:
	var eps := _reached_episodes()
	# history only: the English-vocabulary questions have their own practice screen
	var pool: Array = Data.quiz.filter(func(q): return eps.has(str(q.get("topic", ""))) and not SRS.is_vocab(q))
	# due questions first, even from an episode that no longer counts as reached
	var due: Array = SRS.due_questions()
	pool = pool.filter(func(q): return not due.has(q))
	# last result per question id
	var last: Dictionary = {}
	for r in Save.d["qlog"]:
		last[str(r["q"])] = bool(r["ok"])
	var missed: Array = pool.filter(func(q): return last.has(str(q["id"])) and not last[str(q["id"])])
	var unseen: Array = pool.filter(func(q): return not last.has(str(q["id"])))
	var known: Array = pool.filter(func(q): return last.has(str(q["id"])) and last[str(q["id"])])
	missed.shuffle()
	unseen.shuffle()
	known.shuffle()
	var out: Array = []
	for group in [due, missed, unseen, known]:
		for q in group:
			if out.size() >= N:
				break
			out.append(q)
	return out


func _next() -> void:
	if _i >= _qs.size():
		_finish()
		return
	_status.text = "%s %d/%d   •   %s: %d" % [Loc.t("review_q"), _i + 1, _qs.size(), Loc.t("quiz_right"), _right]
	var q: Dictionary = _qs[_i]
	var panel: Control = load("res://src/ui/quiz_panel.gd").new()
	panel.set("question", q)
	panel.set("title_key", "review_title")
	panel.connect("answered", func(ok: bool):
		Save.record_quiz(str(q.get("topic", "")), str(q["id"]), ok)
		if ok:
			_right += 1)
	panel.connect("closed", func():
		panel.queue_free()
		_i += 1
		_next())
	add_child(panel)


func _finish() -> void:
	var merit := _right * 2
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win" if _right * 2 >= _qs.size() else "lose")
	_status.text = ""
	var pn := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pn.add_child(vb)
	vb.add_child(UI.label(Loc.t("review_done") % [_right, _qs.size()], 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label("+%d %s" % [merit, Loc.t("hud_merit")], 26, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var msg := "review_great" if _right >= _qs.size() * 0.8 else ("review_ok" if _right >= _qs.size() * 0.5 else "review_try")
	vb.add_child(UI.label(Loc.t(msg), 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	hb.add_child(UI.button(Loc.t("review_again"), func(): Fx.goto("review", args), Vector2(220, 54)))
	hb.add_child(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "menu"}), Vector2(180, 54)))
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(pn)
	_content.add_child(cc)
