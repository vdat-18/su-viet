extends Control
## "Thi Hương" review: 10 questions from episodes the player has reached.
## Questions due today (src/core/srs.gd) come first, then other misses; every answer shows an explanation.

const SRS := preload("res://src/core/srs.gd")
const Journal := preload("res://src/core/journal.gd")
const Daily := preload("res://src/ui/daily.gd")

var args: Dictionary = {}
var _qs: Array = []
var _i := 0
var _right := 0
var _content: VBoxContainer
var _status: Label
var _scope: Array = []      # episode ids to review; empty = every reached episode
var _picker: Control
var _tally: Dictionary = {}  # episode id -> [right, asked]

const N := 10


func _ready() -> void:
	Daily.ensure_strings()
	Sfx.music("story")
	_content = UI.page(self, Loc.t("review_title"), str(args.get("back", "menu")))
	_content.add_child(UI.label(Loc.t("daily_due") % SRS.due_count(), 22, UI.RED))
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
		_picker.queue_free()
		_picker = null
	if not _scope.is_empty():
		var names: Array = []
		for id in _scope:
			names.append(Loc.pick(Data.episode(id).get("title", id)))
		var txt: String = names[0] if names.size() == 1 else Loc.t("rv2_scope_many") % names.size()
		if args.has("era_name"):
			txt = str(args["era_name"])
		_content.add_child(UI.label(Loc.t("rv2_scope") % txt, 20, UI.INDIGO))
	_qs = _pick_questions()
	_status = UI.label("", 22, UI.INDIGO)  # made here, not in _ready: the era picker never shows it (it would leak)
	_content.add_child(_status)
	if _qs.is_empty():
		_status.text = Loc.t("review_empty" if _scope.is_empty() else "rv2_empty_scope")
		if args.get("back", "") == "notebook":
			_content.add_child(UI.button(Loc.t("rv2_notebook"), func(): Fx.goto("notebook", {}), Vector2(260, 54)))
		return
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
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var pn := UI.panel(vb)
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(pn)
	_picker = cc
	_content.add_child(cc)
	vb.add_child(UI.label(Loc.t("rv2_pick_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("rv2_pick_hint"), 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var fl := HFlowContainer.new()
	fl.alignment = FlowContainer.ALIGNMENT_CENTER
	fl.add_theme_constant_override("h_separation", 10)
	fl.add_theme_constant_override("v_separation", 10)
	fl.custom_minimum_size = Vector2(760, 0)
	vb.add_child(fl)
	var group := ButtonGroup.new()
	var choice := {"ids": [], "name": ""}
	var chips: Array = [{"name": Loc.t("rv2_all"), "ids": []}] + eras
	for i in chips.size():
		var c: Dictionary = chips[i]
		var b := UI.button(str(c["name"]), func(): pass, Vector2(0, 50))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		b.pressed.connect(func():
			choice["ids"] = c["ids"]
			choice["name"] = c["name"] if not (c["ids"] as Array).is_empty() else "")
		fl.add_child(b)
	var go := UI.primary(UI.button(Loc.t("rv2_start"), func():
		_scope = (choice["ids"] as Array).duplicate()
		if not _scope.is_empty():
			args = args.duplicate()
			args["episodes"] = _scope
			args["era_name"] = choice["name"]
		_start(), Vector2(260, 56)))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(go)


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
	_status.text = "%s %d/%d   •   %s: %d" % [Loc.t("review_q"), _i + 1, _qs.size(), Loc.t("quiz_right"), _right]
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
	Sfx.play("win" if _right * 2 >= _qs.size() else "lose")
	_status.text = ""
	var pn := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pn.add_child(vb)
	vb.add_child(UI.label(Loc.t("review_done") % [_right, _qs.size()], 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label("+%d %s" % [merit, Loc.t("hud_merit")], 26, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var msg := "review_great" if _right >= _qs.size() * 0.8 else ("review_ok" if _right >= _qs.size() * 0.5 else "review_try")
	vb.add_child(UI.label(Loc.t(msg), 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("rv2_encourage"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	# episodes that need more: under 70% right in this round, weakest first
	var weak: Array = []
	for id in _tally:
		var t: Array = _tally[id]
		if t[0] < t[1] and float(t[0]) / float(t[1]) < 0.7:
			weak.append(id)
	weak.sort_custom(func(a, b): return float(_tally[a][0]) / _tally[a][1] < float(_tally[b][0]) / _tally[b][1])
	if weak.is_empty():
		vb.add_child(UI.label(Loc.t("rv2_all_solid"), 20, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(UI.label(Loc.t("rv2_need_more"), 20, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
		for id in weak.slice(0, 4):
			var ttl := Loc.pick(Data.episode(id).get("title", id))
			vb.add_child(UI.label(Loc.t("rv2_need_row") % [ttl, _tally[id][0], _tally[id][1]], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	if not weak.is_empty():
		var wa := args.duplicate()
		wa["episodes"] = weak
		wa.erase("episode")
		wa.erase("era_name")
		hb.add_child(UI.primary(UI.button(Loc.t("rv2_retry"), func(): Fx.goto("review", wa), Vector2(240, 54))))
	hb.add_child(UI.button(Loc.t("review_again"), func(): Fx.goto("review", args), Vector2(220, 54)))
	hb.add_child(UI.button(Loc.t("rv2_notebook"), func(): Fx.goto("notebook", {}), Vector2(220, 54)))
	hb.add_child(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "menu"}), Vector2(180, 54)))
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(pn)
	_content.add_child(cc)
