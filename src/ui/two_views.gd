extends Control
## "Hai goc nhin" (two views): a small history detective game about how historians weigh sources.
## Logic and data live in src/core/two_views.gd and src/data/two_views.json (AI draft, needs expert review).
## Home: a primer ("how to read a source": 4 cards + a quick quiz), a random 5-case session, or any single case.
## One case = the accounts (2-3, each with source, author, when written, how long after the event) and 3 questions:
##   1. which account was written closest to the event?   2. why might they differ?   3. what does the evidence
##   NOT let us conclude?  Then a conclusion card (label, how this game presents it, sources, review note).
## Keys 1-3 choose an answer, Enter or Space goes on. Progress: Save keys tv_done ({case id: best points 0-3}),
## tv_primer (best primer quiz score), tv_runs (finished sessions).
## Args: back (scene to return to, default "explore"), case (case id, tests), mode ("session" | "primer" | ""), seed, n.

const Shell := preload("res://src/ui/game_shell.gd")
const TV := preload("res://src/core/two_views.gd")

var args: Dictionary = {}
var mode := ""                  # "" home, "primer", "case"
var cases: Array = []
var ci := 0                     # current case index
var cur: Dictionary = {}        # current topic
var steps: Array = []
var si := 0                     # current step index
var phase := ""                 # "q" answering, "fb" feedback shown, "reveal" conclusion shown
var case_points := 0
var step_mistake := false
var session_points := 0
var finished := false
var _seed := 0
var _page: VBoxContainer
var _scroller: ScrollContainer
var _body: VBoxContainer
var _step_l: Label              # readouts of the header
var _points_l: Label
var _step_box: VBoxContainer
var _opts: Array[Button] = []
var _next_btn: Button
# primer
var _pcard := 0
var _pq := 0
var _pscore := 0
var _pquiz_ready := false
var _pdone := false
var _pq_opts: Array = []


func _ready() -> void:
	Sfx.music("story")
	_page = Shell.open(self, Loc.t("tv_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("tv_intro")])})
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(sc)
	_scroller = sc
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL   # a card gets the whole page
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	_seed = int(args.get("seed", Time.get_ticks_usec()))
	var cid := str(args.get("case", ""))
	var m := str(args.get("mode", ""))
	if cid != "":
		start_cases([TV.topic(cid)])
	elif m == "session":
		start_session(_seed, int(args.get("n", 5)))
	elif m == "primer":
		show_primer()
	else:
		_show_home()


func _clear() -> void:
	_opts.clear()
	_pq_opts.clear()
	_next_btn = null
	_step_box = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_scroller.scroll_vertical = 0


func _readout(step: String, points: int) -> void:
	_step_l = Shell.stat(_page, "step")
	_points_l = Shell.stat(_page, "points", "star", 28)
	_step_l.text = step
	_set_points(points)


func _set_points(points: int) -> void:
	var rose := _points_l.text != "" and points > int(_points_l.text)
	_points_l.text = str(points)
	if rose:
		Shell.bump(_points_l)


func _done_map() -> Dictionary:
	var d: Variant = Save.get_v("tv_done", {})
	return d if d is Dictionary else {}


func _text_btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _year_text(y: int) -> String:
	return Loc.t("tv_year_bc") % absi(y) if y < 0 else Loc.t("tv_year_ad") % y


func _bi(parent: Control, d: Dictionary, size: int, col: Color) -> void:
	parent.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		parent.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 3, 16), UI.INK_SOFT))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = ""
	finished = false
	if TV.topics().is_empty():
		Shell.intro(_body, {"steps": [Loc.t("tv_empty")]})
		return
	var done := _done_map()
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600   # wide enough for the broad column of the card
	var primer := UI.button_icon("book", Loc.t("tv_primer_btn"), func(): show_primer(), Vector2(0, 64))
	primer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(primer)
	list.add_child(UI.heading(Loc.t("tv_cases_head"), UI.T_H3))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	list.add_child(grid)
	for t in TV.topics():
		var tid := str(t["id"])
		var pts := clampi(int(done.get(tid, 0)), 0, TV.POINTS_PER_CASE)
		var b := _text_btn(Loc.t("tv_case_btn") % [Loc.pick(t["title"]), pts], func(): start_cases([TV.topic(tid)]))
		b.custom_minimum_size = Vector2(280, 76)
		grid.add_child(b if done.has(tid) else UI.tone(b, "gold"))
	var room := MarginContainer.new()   # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	Shell.intro(_body, {"lead": Loc.t("tv_progress") % [TV.points_total(done), TV.points_max(), Loc.t("tv_rank_%d" % TV.rank_index(done))],
		"steps": Shell.steps([Loc.t("tv_intro")]), "extra": room, "wide": true, "note": Loc.t("tv_note"),
		"seal": "best" if TV.points_total(done) >= TV.points_max() else "",
		"start_text": Loc.t("tv_session_btn"), "start": func(): start_session(Time.get_ticks_usec(), 5)})


# ---- primer --------------------------------------------------------------------------------------

func show_primer() -> void:
	mode = "primer"
	phase = ""
	_pcard = 0
	_pq = 0
	_pscore = 0
	_pquiz_ready = false
	_pdone = false
	_primer_card()


func _primer_card() -> void:
	_clear()
	var cards: Array = TV.primer_cards()
	if cards.is_empty():
		_body.add_child(UI.label(Loc.t("tv_empty"), 24, UI.RED))
		return
	var c: Dictionary = cards[_pcard]
	_readout("%d/%d" % [_pcard + 1, cards.size()], 0)
	_body.add_child(UI.label(Loc.t("tv_primer_title") % [_pcard + 1, cards.size()], 22, UI.INDIGO))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.pick(c["title"]), 28, UI.RED))
	_bi(vb, c["body"], 22, UI.INK)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var last := _pcard >= cards.size() - 1
	_next_btn = UI.primary(_text_btn(Loc.t("tv_primer_quiz") if last else Loc.t("tv_primer_next"), primer_next))
	_body.add_child(_next_btn)
	_next_btn.grab_focus()


## Primer: next card, or the quiz after the last card.
func primer_next() -> void:
	if mode != "primer" or _pquiz_ready:
		return
	if _pcard < TV.primer_cards().size() - 1:
		_pcard += 1
		_primer_card()
	else:
		_pquiz_ready = true
		_pq = 0
		_primer_quiz()


func _primer_quiz() -> void:
	_clear()
	var quiz: Array = TV.primer_quiz()
	var q: Dictionary = quiz[_pq]
	_readout(Loc.t("tv_primer_q") % [_pq + 1, quiz.size()], _pscore)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_bi(vb, q["q"], 26, UI.RED)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	_pq_opts = TV.quiz_options(q, _seed + _pq)
	_step_box = VBoxContainer.new()
	_step_box.add_theme_constant_override("separation", 10)
	_body.add_child(_step_box)
	for i in _pq_opts.size():
		var b := _text_btn("%d. %s" % [i + 1, Loc.pick(_pq_opts[i]["text"])], func(): primer_choose(i))
		_step_box.add_child(b)
		_opts.append(b)
	phase = "q"
	_opts[0].grab_focus()


## Primer quiz: choose option n. Returns true when right.
func primer_choose(n: int) -> bool:
	if mode != "primer" or not _pquiz_ready or phase != "q" or n < 0 or n >= _pq_opts.size():
		return false
	var ok: bool = _pq_opts[n]["ok"]
	if ok:
		_pscore += 1
		_set_points(_pscore)
	Sfx.play("good" if ok else "bad")
	_mark_opts(_pq_opts, n)
	phase = "fb"
	var q: Dictionary = TV.primer_quiz()[_pq]
	_step_box.add_child(UI.label(Loc.t("tv_right") if ok else Loc.t("tv_wrong"), 26, UI.GREEN if ok else UI.RED))
	_bi(_step_box, q["why"], 21, UI.INK)
	var last := _pq >= TV.primer_quiz().size() - 1
	_next_btn = UI.primary(_text_btn(Loc.t("tv_finish") if last else Loc.t("tv_next_q"), primer_advance))
	_step_box.add_child(_next_btn)
	_next_btn.grab_focus()
	return ok


func primer_advance() -> void:
	if mode != "primer" or phase != "fb":
		return
	_pq += 1
	if _pq >= TV.primer_quiz().size():
		_primer_done()
	else:
		_primer_quiz()


func _primer_done() -> void:
	_pdone = true
	phase = ""
	var total: int = TV.primer_quiz().size()
	if _pscore > int(Save.get_v("tv_primer", 0)):
		Save.set_v("tv_primer", _pscore)
	Save.save()
	_clear()
	Sfx.play("win" if _pscore * 2 >= total else "lose")
	Shell.finish(_body, {"won": _pscore * 2 >= total, "head": Loc.t("tv_primer_done") % [_pscore, total], "stars": _pscore, "stars_total": total,
		"stats": [Loc.t("tv_closing")],
		"buttons": [[Loc.t("tv_home"), func(): _show_home(), "quiet"],
			[Loc.t("tv_session_btn"), func(): start_session(Time.get_ticks_usec(), 5), "primary"]]})


# ---- sessions ------------------------------------------------------------------------------------

func start_session(seed_value: int, n: int = 5) -> void:
	_seed = seed_value
	start_cases(TV.session(seed_value, n, _done_map()))


## Start a list of cases (a random session or a single chosen case).
func start_cases(list: Array) -> void:
	mode = "case"
	cases = list.filter(func(t): return t is Dictionary and not (t as Dictionary).is_empty())
	ci = 0
	session_points = 0
	finished = false
	if cases.is_empty():
		_clear()
		_body.add_child(UI.label(Loc.t("tv_empty"), 26, UI.INK))
		return
	_open_case()


func _open_case() -> void:
	cur = cases[ci]
	steps = TV.steps(cur, _seed + ci * 31)
	si = 0
	case_points = 0
	step_mistake = false
	_clear()
	_readout(Loc.t("tv_case_head") % [ci + 1, cases.size()], session_points)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S1)
	head.add_child(UI.label(Loc.pick(cur["era"]), 20, UI.GOLD_TEXT))
	head.add_child(UI.heading(Loc.pick(cur["title"])))
	if Loc.bilingual:
		head.add_child(UI.label(Loc.pick(cur["title"], Loc.other()), 20, UI.INK_SOFT))
	_bi(head, cur["question"], 21, UI.INK)
	_body.add_child(UI.card(head, "gold"))
	for a in cur["accounts"]:
		_body.add_child(_account_panel(a))
	_step_box = VBoxContainer.new()
	_step_box.add_theme_constant_override("separation", 10)
	_body.add_child(_step_box)
	_show_step()


func _account_panel(a: Dictionary) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var letter := str(a["id"]).to_upper()
	vb.add_child(UI.label("%s. %s" % [letter, Loc.pick(a["source"])], 23, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("tv_kind_" + str(a["kind"])), 18, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("tv_acc_by") % Loc.pick(a["author"]), 18, UI.INK_SOFT))
	var y := int(a.get("year", 0))
	if y == 0:
		vb.add_child(UI.label(Loc.t("tv_acc_undated"), 18, UI.INK_SOFT))
	else:
		var line := Loc.t("tv_acc_written") % _year_text(y)
		var g := TV.gap(cur, a)
		if g >= 0:
			line += " · " + Loc.t("tv_acc_gap") % g + " (" + Loc.t("tv_gap_" + TV.gap_band(g)) + ")"
		vb.add_child(UI.label(line, 18, UI.INK_SOFT))
	_bi(vb, a["says"], 21, UI.INK)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pn


func _show_step() -> void:
	for ch in _step_box.get_children():
		_step_box.remove_child(ch)
		ch.queue_free()
	_opts.clear()
	_next_btn = null
	phase = "q"
	step_mistake = false
	var s: Dictionary = steps[si]
	_step_box.add_child(UI.label(Loc.t("tv_q_" + str(s["type"])), 24, UI.RED))
	var opts: Array = s["options"]
	for i in opts.size():
		var o: Dictionary = opts[i]
		var txt := ""
		if str(s["type"]) == "earliest":
			var acc: Dictionary = _account(str(o["id"]))
			txt = "%s. %s" % [str(o["id"]).to_upper(), Loc.pick(acc["source"])]
		else:
			txt = "%d. %s" % [i + 1, Loc.pick(o["text"])]
		var b := _text_btn(txt, func(): choose(i))
		_step_box.add_child(b)
		_opts.append(b)
	if not _opts.is_empty():
		_opts[0].grab_focus()


func _account(id: String) -> Dictionary:
	for a in cur["accounts"]:
		if str(a["id"]) == id:
			return a
	return {}


func _mark_opts(options: Array, picked: int) -> void:
	for i in _opts.size():
		_opts[i].disabled = true
		if options[i]["ok"]:
			_opts[i].modulate = Color(0.55, 0.9, 0.55)
		elif i == picked:
			_opts[i].modulate = Color(1.0, 0.6, 0.55)


## Player picks option n (0-based) of the current question. One try only. Returns true when right.
func choose(n: int) -> bool:
	if mode != "case" or phase != "q" or finished or steps.is_empty():
		return false
	var s: Dictionary = steps[si]
	var opts: Array = s["options"]
	if n < 0 or n >= opts.size():
		return false
	var ok: bool = opts[n]["ok"]
	if ok:
		case_points += 1
		_set_points(session_points + case_points)
	Sfx.play("good" if ok else "bad")
	_mark_opts(opts, n)
	phase = "fb"
	_step_box.add_child(UI.label(Loc.t("tv_right") if ok else Loc.t("tv_wrong"), 26, UI.GREEN if ok else UI.RED))
	var why: Dictionary = cur["earliest_why"] if str(s["type"]) == "earliest" else cur[str(s["type"])]["why"]
	_bi(_step_box, why, 21, UI.INK)
	var last := si >= steps.size() - 1
	_next_btn = UI.primary(_text_btn(Loc.t("tv_reveal_title") if last else Loc.t("tv_next_q"), advance))
	_step_box.add_child(_next_btn)
	_next_btn.grab_focus()
	if last:
		_record_case()
	return ok


func _record_case() -> void:
	session_points += case_points
	var d: Dictionary = _done_map().duplicate()
	var id := str(cur["id"])
	d[id] = maxi(int(d.get(id, 0)), case_points)
	Save.set_v("tv_done", d)
	Save.save()


## Next question, then the conclusion card, then the next case (or the results). Ignored while answering.
func advance() -> void:
	if finished:
		return
	if phase == "fb":
		if si < steps.size() - 1:
			si += 1
			_show_step()
		else:
			_show_reveal()
	elif phase == "reveal":
		ci += 1
		if ci >= cases.size():
			_show_results()
		else:
			_open_case()


func _label_badge(label: String) -> String:
	var col := "#3f6b3a"
	if label == "disputed":
		col = "#a8761a"
	elif label == "legend":
		col = "#2b3a67"
	return "[color=%s]- %s[/color]" % [col, Loc.t("tv_label_" + label)]


func _show_reveal() -> void:
	phase = "reveal"
	_clear()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.pick(cur["title"]), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("tv_reveal_title"), 22, UI.INDIGO))
	vb.add_child(UI.rich(_label_badge(str(cur["label"])), 20))
	vb.add_child(UI.label(Loc.t("tv_game_title"), 20, UI.INDIGO))
	_bi(vb, cur["game"], 21, UI.INK)
	var names: Array = []
	for s in cur["sources"]:
		names.append(str(s))
	vb.add_child(UI.label(Loc.t("tv_sources") % ", ".join(names), 17, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("tv_review") % Loc.pick(cur["review"]), 17, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("tv_points") % case_points, 22, UI.GOLD_TEXT))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var last := ci >= cases.size() - 1
	_next_btn = UI.primary(UI.button(Loc.t("tv_finish") if last else Loc.t("tv_next_case"), advance, Vector2(300, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_next_btn)
	_next_btn.grab_focus()


func _show_results() -> void:
	finished = true
	phase = ""
	Save.set_v("tv_runs", int(Save.get_v("tv_runs", 0)) + 1)
	Save.save()
	_clear()
	var mx := cases.size() * TV.POINTS_PER_CASE
	Sfx.play("win" if session_points * 2 >= mx else "lose")
	var perfect := session_points == mx
	var done := _done_map()
	var learn: Array = []
	for t: Dictionary in cases:   # how each case is judged, with its truth label
		learn.append("%s\n%s" % [Loc.pick(t["title"]).replace("[", "[lb]"), _label_badge(str(t["label"]))])
	Shell.finish(_body, {"won": session_points * 2 >= mx, "head": Loc.t("tv_result") % [session_points, mx],
		"stars": session_points if cases.size() == 1 else -1, "stars_total": TV.POINTS_PER_CASE,
		"score": -1 if cases.size() == 1 else session_points, "seal": Shell.tier(session_points * 2 >= mx, false, session_points, mx),
		"stats": [Loc.t("tv_all_clean") if perfect else Loc.t("tv_some_missed"),
			Loc.t("tv_progress") % [TV.points_total(done), TV.points_max(), Loc.t("tv_rank_%d" % TV.rank_index(done))], Loc.t("tv_closing")],
		"learn": learn, "buttons": [[Loc.t("tv_home"), func(): _show_home(), "quiet"],
			[Loc.t("tv_again"), func(): start_session(Time.get_ticks_usec(), 5), "primary"]]})


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if phase == "q" and not _opts.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_3:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_3:
			n = k - KEY_KP_1
		if n >= 0:
			if mode == "primer":
				primer_choose(n)
			else:
				choose(n)
			get_viewport().set_input_as_handled()
	elif (phase == "fb" or phase == "reveal") and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		if mode == "primer":
			primer_advance()
		else:
			advance()
		get_viewport().set_input_as_handled()
