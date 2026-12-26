extends Control
## "Day ban Nhi" (teach the little pupil). Logic: src/core/teach_logic.gd. Strings: src/data/ui/teach_pupil.json (tch_).
## Home = one lesson per era. Teach = pick a person, then tap fact cards (what they did, where, when) to teach the
## pupil; the links are drawn on a small static concept map. "Ask" = the pupil answers a 5-question quiz using ONLY
## what was taught; each wrong answer traces back to the missing or wrong link, then the child fixes it and retries.
## Reward: the pupil's grade (personal best only, no hearts, nothing is lost) and an era badge at 5/5.
## Progress (Save): tch_best {lesson id: best score}.
## Args: back (scene to return to, default "explore"), lesson (lesson id, open that lesson directly).
## Draws only on change (map and face), no per-frame work.

const Shell := preload("res://src/ui/game_shell.gd")
const TL := preload("res://src/core/teach_logic.gd")

const C_CARD := Color("fff6dc")
const C_LINE := Color("8a5a2b")
const C_SEL := Color("d9a12b")

## Small cartoon pupil (nón lá, two eyes, a mouth). mood: 0 puzzled, 1 content, 2 delighted.
class Face extends Control:
	var mood := 0:
		set(v):
			mood = v
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(88, 88)

	func _draw() -> void:
		var c := Vector2(44, 52)
		draw_circle(c, 30.0, Color("f1c99b"))
		draw_arc(c, 30.0, 0.0, TAU, 32, Color("3b2416"), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(4, 34), Vector2(44, 2), Vector2(84, 34)]), Color("e3c47a"))
		draw_line(Vector2(4, 34), Vector2(84, 34), Color("3b2416"), 2.0)
		draw_circle(Vector2(33, 50), 3.5, Color("3b2416"))
		draw_circle(Vector2(55, 50), 3.5, Color("3b2416"))
		if mood == 0:
			draw_line(Vector2(36, 68), Vector2(52, 68), Color("3b2416"), 2.5)
		elif mood == 1:
			draw_arc(Vector2(44, 62), 10.0, 0.3, PI - 0.3, 12, Color("3b2416"), 2.5)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(32, 62), Vector2(56, 62), Vector2(44, 76)]), Color("b8321f"))
			draw_circle(Vector2(26, 60), 4.0, Color(0.9, 0.4, 0.35, 0.5))
			draw_circle(Vector2(62, 60), 4.0, Color(0.9, 0.4, 0.35, 0.5))


## The concept map: persons on the left, the cards taught to them on the right, joined by lines. Static.
class MapView extends Control:
	var lesson: Dictionary = {}
	var graph: Dictionary = {}
	var selected := ""
	var lang := "vi"
	const ROW := 76.0

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func set_state(l: Dictionary, g: Dictionary, sel: String, lg: String) -> void:
		lesson = l
		graph = g
		selected = sel
		lang = lg
		custom_minimum_size = Vector2(300, ROW * (l.get("people", []) as Array).size() + 6.0)
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if lesson.is_empty():
			return
		var font := get_theme_default_font()
		var fsz := 15
		var pw := clampf(size.x * 0.2, 90.0, 190.0)
		var gap := 8.0
		var cw := (size.x - pw - gap * 4.0) / 3.0
		var people: Array = lesson["people"]
		for i in people.size():
			var p: Dictionary = people[i]
			var y := 3.0 + ROW * i
			var pr := Rect2(0, y, pw, ROW - 8.0)
			draw_rect(pr, Color("e7d3a6"))
			draw_rect(pr, C_SEL if str(p["id"]) == selected else Color("3b2416"), false, 4.0 if str(p["id"]) == selected else 2.0)
			draw_multiline_string(font, pr.position + Vector2(8, 22), str(p["name"][lang]), HORIZONTAL_ALIGNMENT_LEFT, pw - 14.0, fsz, 3, Color("3b2416"))
			for k in TL.SLOTS.size():
				var kind: String = TL.SLOTS[k]
				var x := pw + gap + (cw + gap) * k
				var r := Rect2(x, y, cw, ROW - 8.0)
				var cid := TL.taught(graph, str(p["id"]), kind)
				if cid == "":
					if (p["cards"] as Dictionary).has(kind):
						draw_rect(r, Color(0.23, 0.14, 0.09, 0.35), false, 1.5)
					continue
				draw_line(Vector2(pr.end.x, pr.get_center().y), Vector2(r.position.x, r.get_center().y), C_LINE, 3.0)
				draw_rect(r, C_CARD)
				draw_rect(r, C_LINE, false, 2.0)
				draw_multiline_string(font, r.position + Vector2(6, 19), str(lesson["cards"][cid]["text"][lang]), HORIZONTAL_ALIGNMENT_LEFT, cw - 12.0, fsz - 1, 3, Color("3b2416"))


var args: Dictionary = {}
var lesson: Dictionary = {}
var graph: Dictionary = {}
var quiz: Array = []
var seed_n := 1
var sel_pid := ""
var last: Dictionary = {}        # last grade result
var _body: VBoxContainer
var _map: MapView
var _face: Face
var _status: Label
var _person_btns: Dictionary = {}
var _card_btns: Dictionary = {}


func _ready() -> void:
	_body = Shell.open(self, Loc.t("tch_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("tch_intro")])})
	if args.has("lesson") and not TL.lesson_by_id(str(args["lesson"])).is_empty():
		open_lesson(str(args["lesson"]))
	else:
		_show_home()


func _clear() -> void:
	_map = null
	_face = null
	_status = null
	_person_btns.clear()
	_card_btns.clear()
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


func _best_map() -> Dictionary:
	var d: Variant = Save.get_v("tch_best", {})
	return d if d is Dictionary else {}


func best_of(id: String) -> int:
	return int(_best_map().get(id, -1))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	lesson = {}
	var ls := TL.lessons()
	if ls.is_empty():
		Shell.intro(_body, {"steps": [Loc.t("tch_empty")]})
		return
	var best := _best_map()
	var list := _list()
	var grid := _grid(list)
	var first: Button = null
	for l in ls:
		var id := str(l["id"])
		var b_ := best_of(id)
		var tail := Loc.t("tch_best_new")
		if b_ >= 0:
			tail = Loc.t("tch_best_n") % [b_, TL.QUIZ_N]
		if TL.mastered(best, id):
			tail += " · " + Loc.t("tch_badge")
		var b := _pick_button("%s\n%s" % [Loc.pick(l["era"]), tail], func(): open_lesson(id), true, b_ < 0, TL.mastered(best, id))
		grid.add_child(b)
		if first == null:
			first = b
	var got := TL.mastered_count(best)
	Shell.intro(_body, {"lead": Loc.t("tch_progress") % [got, ls.size()], "steps": Shell.steps([Loc.t("tch_intro")]), "extra": _room(list),
		"wide": true, "note": Loc.t("tch_note"), "seal": "best" if got == ls.size() else ""})
	if first:
		first.grab_focus()


## Room for the focus ring and the lower edge of the buttons inside the card's scroller.
func _room(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		m.add_theme_constant_override("margin_" + str(side[0]), side[1])
	m.add_child(c)
	return m


func _grid(into: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", UI.S3)
	g.add_theme_constant_override("v_separation", UI.S3)
	into.add_child(g)
	return g


## One entry of the list: a lock while closed, gold while new, a star once won.
func _pick_button(text: String, cb: Callable, open: bool, fresh: bool, won: bool) -> Button:
	var b := UI.button_icon("lock", text, cb, Vector2(280, 76)) if not open else (UI.button_icon("star", text, cb, Vector2(280, 76)) if won
		else UI.button(text, cb, Vector2(280, 76)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = not open
	if open and fresh:
		UI.tone(b, "gold")
	return b


func _list() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600  # wide enough for the broad column of the card
	return list


# ---- teach ---------------------------------------------------------------------------------------

## Start a lesson with an empty pupil.
func open_lesson(id: String) -> void:
	lesson = TL.lesson_by_id(id)
	if lesson.is_empty():
		_show_home()
		return
	graph = TL.new_graph()
	seed_n = 1
	sel_pid = ""
	last = {}
	_show_teach()


func _slot_name(kind: String) -> String:
	return Loc.t("tch_slot_" + kind)


func _show_teach() -> void:
	_clear()
	var vb := _scroll()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	vb.add_child(head)
	_face = Face.new()
	_face.mood = 0
	head.add_child(_face)
	var hl := UI.label(Loc.t("tch_teach_head") % Loc.pick(lesson["era"]), 22, UI.RED)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	_map = MapView.new()
	vb.add_child(_map)
	vb.add_child(UI.label(Loc.t("tch_pick_person"), 21, UI.INDIGO))
	var prow := HFlowContainer.new()
	prow.add_theme_constant_override("h_separation", 8)
	prow.add_theme_constant_override("v_separation", 8)
	vb.add_child(prow)
	for p in lesson["people"]:
		var pid := str(p["id"])
		var txt := Loc.pick(p["name"])
		if bool(p["uncertain"]):
			txt += " " + Loc.t("tch_disputed")
		var b := UI.button(txt, func(): select_person(pid), Vector2(170, 56))
		b.toggle_mode = true
		prow.add_child(b)
		_person_btns[pid] = b
	vb.add_child(UI.label(Loc.t("tch_pick_card"), 21, UI.INDIGO))
	for kind in TL.SLOTS:
		vb.add_child(UI.label(Loc.t("tch_kind_" + kind), 19, UI.GOLD_TEXT))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		vb.add_child(flow)
		for cid in lesson["order"]:
			var c: Dictionary = lesson["cards"][cid]
			if str(c["kind"]) != kind:
				continue
			var id: String = cid
			var b := UI.button(Loc.pick(c["text"]) + (" " + Loc.t("tch_disputed") if bool(c["uncertain"]) else ""), func(): tap_card(id), Vector2(190, 56))
			b.toggle_mode = true
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			flow.add_child(b)
			_card_btns[id] = b
	_status = UI.label(Loc.t("tch_status_start"), 20, UI.GREEN)
	vb.add_child(_status)
	var ask := UI.button(Loc.t("tch_ask"), ask_pupil, Vector2(0, 64))
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.primary(ask)
	vb.add_child(ask)
	var other := UI.button(Loc.t("tch_other"), _show_home, Vector2(0, 56))
	other.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(other)
	vb.add_child(UI.label(Loc.t("tch_note"), 18, UI.INK_SOFT))
	_refresh()
	if sel_pid == "":
		(_person_btns[str(lesson["people"][0]["id"])] as Button).grab_focus()


func select_person(pid: String) -> void:
	if TL.person(lesson, pid).is_empty():
		return
	sel_pid = pid
	_status.text = Loc.t("tch_status_pick") % Loc.pick(TL.person(lesson, pid)["name"])
	_refresh()


## Tap a card: teach it to the chosen person, or take it back when it is already linked.
func tap_card(cid: String) -> void:
	if sel_pid == "":
		_status.text = Loc.t("tch_err_person")
		_refresh()
		return
	var kind := str(lesson["cards"][cid]["kind"])
	var pname := Loc.pick(TL.person(lesson, sel_pid)["name"])
	if TL.taught(graph, sel_pid, kind) == cid:
		TL.unteach(graph, sel_pid, kind)
		_status.text = Loc.t("tch_untaught") % [_slot_name(kind), pname]
	elif TL.teach(graph, lesson, sel_pid, cid):
		_status.text = Loc.t("tch_taught") % [pname, _slot_name(kind), Loc.pick(lesson["cards"][cid]["text"])]
		Sfx.play("good")
	else:
		_status.text = Loc.t("tch_err_slot") % pname
	_refresh()


func _refresh() -> void:
	if _map == null:
		return
	_map.set_state(lesson, graph, sel_pid, Loc.lang)
	for pid in _person_btns:
		(_person_btns[pid] as Button).set_pressed_no_signal(pid == sel_pid)
	var sel: Dictionary = TL.person(lesson, sel_pid)
	for cid in _card_btns:
		var b: Button = _card_btns[cid]
		var c: Dictionary = lesson["cards"][cid]
		var kind := str(c["kind"])
		var linked: bool = sel_pid != "" and TL.taught(graph, sel_pid, kind) == cid
		b.set_pressed_no_signal(linked)
		b.disabled = not sel.is_empty() and not (sel["cards"] as Dictionary).has(kind)
		var base := Loc.pick(c["text"]) + (" " + Loc.t("tch_disputed") if bool(c["uncertain"]) else "")
		b.text = (Loc.t("tch_taught_mark") + " " + base) if linked else base


# ---- ask -----------------------------------------------------------------------------------------

## The pupil takes the quiz from what it was taught. Saves the personal best.
func ask_pupil() -> Dictionary:
	quiz = TL.make_quiz(lesson, seed_n)
	last = TL.grade(graph, lesson, quiz)
	var best := _best_map().duplicate()
	var is_new := TL.record(best, str(lesson["id"]), int(last["score"]))
	if best != _best_map():
		Save.set_v("tch_best", best)
		Save.save()
	last["new_best"] = is_new
	_show_result()
	return last


func _opt_text(q: Dictionary, id: String) -> String:
	for o in q["options"]:
		if str(o["id"]) == id:
			return Loc.pick(o["text"])
	return ""


func _q_text(q: Dictionary) -> String:
	if bool(q["rev"]):
		return Loc.t("tch_q_who") % Loc.pick(lesson["cards"][str(q["fact"])]["text"])
	return Loc.t("tch_q_" + str(q["slot"])) % Loc.pick(TL.person(lesson, str(q["pid"]))["name"])


## "Ban Nhi chua biet vi chua duoc day ..." for one wrong answer.
func trace_text(q: Dictionary, tr: Dictionary) -> String:
	var pname := Loc.pick(TL.person(lesson, str(tr["pid"]))["name"])
	var slot := _slot_name(str(tr["slot"]))
	match str(tr["type"]):
		"wrong":
			return Loc.t("tch_trace_wrong") % [slot, pname, Loc.pick(lesson["cards"][str(tr["given"])]["text"]), Loc.pick(lesson["cards"][str(tr["fact"])]["text"])]
		"crossed":
			return Loc.t("tch_trace_cross") % [Loc.pick(lesson["cards"][str(tr["fact"])]["text"]), _opt_text(q, str(tr["other"])), pname]
	return Loc.t("tch_trace_missing") % [slot, pname]


func _show_result() -> void:
	_clear()
	var score := int(last["score"])
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", UI.S3)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S3)
	body.add_child(head)
	_face = Face.new()
	_face.mood = 2 if score == TL.QUIZ_N else (1 if score >= 3 else 0)
	head.add_child(_face)
	var said := UI.label(Loc.t("tch_comment_" + ("full" if score == TL.QUIZ_N else ("good" if score >= 3 else "low"))), UI.T_BODY, UI.INK)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(said)
	for i in quiz.size():
		var q: Dictionary = quiz[i]
		var r: Dictionary = last["results"][i]
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", UI.S1)
		inner.add_child(UI.label("%d. %s" % [i + 1, _q_text(q)], UI.T_BODY, UI.INK))
		var given := str(r["given"])
		var ans := Loc.t("tch_ans") % _opt_text(q, given) if given != "" else Loc.t("tch_ans_blank")
		inner.add_child(UI.label(ans + " - " + Loc.t("tch_right" if bool(r["ok"]) else "tch_wrong"), 20, UI.GREEN if bool(r["ok"]) else UI.RED))
		if not bool(r["ok"]):
			inner.add_child(UI.label(trace_text(q, r["trace"]), 20, UI.INDIGO))
		body.add_child(UI.well(inner))
	var is_new := bool(last.get("new_best", false))
	var line := Loc.t("tch_best_n") % [best_of(str(lesson["id"])), TL.QUIZ_N]
	if is_new:
		line += " · " + Loc.t("tch_new_best")
	var stats: Array = []
	if TL.mastered(_best_map(), str(lesson["id"])):
		stats.append(Loc.t("tch_badge_earned") % Loc.pick(lesson["era"]))
	var full := score == TL.QUIZ_N
	Shell.finish(_body, {"won": score >= 3, "head": Loc.t("tch_grade") % [score, quiz.size()], "stars": score, "stars_total": quiz.size(),
		"new_best": is_new, "best": line, "stats": stats, "body": body, "note": Loc.t("tch_note"),
		"buttons": [[Loc.t("tch_other"), _show_home, "quiet"], [Loc.t("tch_new_quiz"), new_quiz, "primary" if full else ""],
			[Loc.t("tch_retry"), _show_teach, "" if full else "primary"]]})


## A different 5 questions about the same lesson, graded at once from what the pupil already knows.
func new_quiz() -> void:
	seed_n += 1
	ask_pupil()
