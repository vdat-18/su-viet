extends Control
## "Thi Hương" review: 10 questions from episodes the player has reached.
## Questions due today (src/core/srs.gd) come first, then other misses; every answer shows an explanation.

const Shell := preload("res://src/ui/game_shell.gd")
const SRS := preload("res://src/core/srs.gd")
const Journal := preload("res://src/core/journal.gd")
const Daily := preload("res://src/ui/daily.gd")

var args: Dictionary = {}
var _qs: Array = []
var _i := 0
var _right := 0
var _content: VBoxContainer
var _status: Label
var _right_lbl: Label
var _scope_lbl: Label
var _scope: Array = []      # episode ids to review; empty = every reached episode
var _picker: Control
var _tally: Dictionary = {}  # episode id -> [right, asked]

const N := 10


func _ready() -> void:
	Daily.ensure_strings()
	Sfx.music("story")
	_content = Shell.open(self, Loc.t("review_title"), str(args.get("back", "menu")))
	_scope = _scope_from_args()
	if _scope.is_empty() and not _reached_episodes().is_empty():
		_show_picker()
		return
	_start()


## Episode ids from args "episode" / "episodes"; empty = all reached episodes (the default).
func _scope_from_args() -> Array:
	var out: Array = []
	if args.has("episodes"):
		for id in args["episodes"]:
			if Data.episode_by_id.has(str(id)):
				out.append(str(id))
	elif args.has("episode") and Data.episode_by_id.has(str(args["episode"])):
		out.append(str(args["episode"]))
	return out


func _start() -> void:
	if _picker != null:
		_content.remove_child(_picker)
		_picker.queue_free()
		_picker = null
	if not _scope.is_empty():
		var names: Array = []
		for id in _scope:
			names.append(Loc.pick(Data.episode(id).get("title", id)))
		var txt: String = names[0] if names.size() == 1 else Loc.t("rv2_scope_many") % names.size()
		if args.has("era_name"):
			txt = str(args["era_name"])
		_scope_lbl = UI.label(Loc.t("rv2_scope") % txt, 20, UI.INDIGO)
		_content.add_child(_scope_lbl)
	_qs = _pick_questions()
	if _qs.is_empty():
		var spec := {"steps": [Loc.t("review_empty" if _scope.is_empty() else "rv2_empty_scope")], "best": Loc.t("daily_due") % SRS.due_count()}
		if args.get("back", "") == "notebook":
			spec["start_text"] = Loc.t("rv2_notebook")
			spec["start"] = func(): Fx.goto("notebook", {})
		Shell.intro(_content, spec)
		return
	# made here, not in _ready: the era picker has no score to show
	_status = Shell.stat(_content, "question")
	_right_lbl = Shell.stat(_content, "right", "star")
	_next()


## Optional era chips; "All" is selected by default, so just pressing start keeps the old behaviour.
func _show_picker() -> void:
	var reached := _reached_episodes()
	var eras: Array = []
	var by_key := {}
	for e in Data.episodes:
		if not reached.has(str(e["id"])):
			continue
		var key := Loc.pick(e.get("era", ""), "vi")
		if not by_key.has(key):
			by_key[key] = {"name": Loc.pick(e.get("era", "")), "ids": []}
			eras.append(by_key[key])
		by_key[key]["ids"].append(str(e["id"]))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 10)
	fl.add_theme_constant_override("v_separation", 10)
	fl.custom_minimum_size = Vector2(600, 0)
	var choice := {"ids": [], "name": ""}
	var chips: Array = [{"name": Loc.t("rv2_all"), "ids": []}] + eras
	var buttons: Array[Button] = []
	for i in chips.size():
		var c: Dictionary = chips[i]
		var b := UI.button(str(c["name"]), func(): pass, Vector2(0, 56))
		b.pressed.connect(func():
			choice["ids"] = c["ids"]
			choice["name"] = c["name"] if not (c["ids"] as Array).is_empty() else ""
			for o in buttons:
				UI.selected(o, o == b))
		buttons.append(b)
		fl.add_child(b)
	UI.selected(buttons[0])
	var start := func():
		_scope = (choice["ids"] as Array).duplicate()
		if not _scope.is_empty():
			args = args.duplicate()
			args["episodes"] = _scope
			args["era_name"] = choice["name"]
		_start()
	_picker = Shell.intro(_content, {"lead": Loc.t("rv2_pick_title"), "steps": [Loc.t("rv2_pick_hint")],
		"best": Loc.t("daily_due") % SRS.due_count(), "extra": fl, "start_text": Loc.t("rv2_start"), "start": start}).get_parent()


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
	var eps := _reached_episodes() if _scope.is_empty() else _scope
	# history only: the English-vocabulary questions have their own practice screen
	var pool: Array = Data.quiz.filter(func(q): return eps.has(str(q.get("topic", q.get("episode", "")))) and not SRS.is_vocab(q))
	# due questions first, even from an episode that no longer counts as reached
	var due: Array = SRS.due_questions()
	if not _scope.is_empty():
		due = due.filter(func(q): return _scope.has(str(q.get("episode", ""))))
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
	_status.text = "%s %d/%d" % [Loc.t("review_q"), _i + 1, _qs.size()]
	_right_lbl.text = str(_right)
	var q: Dictionary = _qs[_i]
	var panel: Control = load("res://src/ui/quiz_panel.gd").new()
	panel.set("question", q)
	panel.set("title_key", "review_title")
	panel.connect("answered", func(ok: bool):
		Save.record_quiz(str(q.get("topic", "")), str(q["id"]), ok)
		var ek := str(q.get("episode", ""))
		var t: Array = _tally.get(ek, [0, 0])
		t[0] += 1 if ok else 0
		t[1] += 1
		_tally[ek] = t
		if ok:
			_right += 1)
	panel.connect("closed", func():
		panel.queue_free()
		_i += 1
		_next())
	add_child(panel)


func _finish() -> void:
	Journal.touch("review")
	var merit := _right * 2
	Save.add_merit(merit)
	Save.save()
	var won := _right * 2 >= _qs.size()
	Sfx.play("win" if won else "lose")
	var msg := "review_great" if _right >= _qs.size() * 0.8 else ("review_ok" if _right >= _qs.size() * 0.5 else "review_try")
	var stats: Array = ["+%d %s" % [merit, Loc.t("hud_merit")], Loc.t(msg), Loc.t("rv2_encourage")]
	# episodes that need more: under 70% right in this round, weakest first
	var weak: Array = []
	for id in _tally:
		var t: Array = _tally[id]
		if t[0] < t[1] and float(t[0]) / float(t[1]) < 0.7:
			weak.append(id)
	weak.sort_custom(func(a, b): return float(_tally[a][0]) / _tally[a][1] < float(_tally[b][0]) / _tally[b][1])
	if weak.is_empty():
		stats.append(Loc.t("rv2_all_solid"))
	stats.append(Loc.t("daily_due") % SRS.due_count())
	var more: Array = []
	for id in weak.slice(0, 4):
		var ttl := Loc.pick(Data.episode(id).get("title", id))
		more.append(Loc.t("rv2_need_row") % [ttl, _tally[id][0], _tally[id][1]])
	var note := ""
	if _scope_lbl != null:
		note = _scope_lbl.text
		_scope_lbl.queue_free()
		_scope_lbl = null
	var buttons: Array = [[Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "menu"}), "quiet"],
		[Loc.t("rv2_notebook"), func(): Fx.goto("notebook", {}), "quiet"],
		[Loc.t("review_again"), func(): Fx.goto("review", args), ""]]
	if not weak.is_empty():
		var wa := args.duplicate()
		wa["episodes"] = weak
		wa.erase("episode")
		wa.erase("era_name")
		buttons.append([Loc.t("rv2_retry"), func(): Fx.goto("review", wa), "primary"])
	Shell.finish(_content, {"won": won, "head": Loc.t("review_done") % [_right, _qs.size()],
		"score": _right, "score_fmt": "%d/" + str(_qs.size()), "seal": "best" if _right == _qs.size() else "done",
		"stats": stats, "learn_title": Loc.t("rv2_need_more"), "learn": more, "note": note, "buttons": buttons})
