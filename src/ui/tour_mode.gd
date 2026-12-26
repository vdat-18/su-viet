extends Control
## "Tham quan": a guided, no-fail tour of one episode (4-8 stops) and a 3-question retrieval quiz at the end.
## Logic: src/core/tour_mode.gd. Every text comes from existing episode / people / places data. Static screens, no per-frame work.
## Progress (Save): tm_tour_done {episode id: true}, tm_tour_best {episode id: correct answers}.
## Args: back (scene to return to, default "explore"), ep (open that tour directly), stop (first stop index),
##       mode ("quiz" opens the quiz of `ep` directly), seed (int, fixed quiz for tests).

const Shell := preload("res://src/ui/game_shell.gd")
const TM := preload("res://src/core/tour_mode.gd")

## Static route sketch: one dot per stop, the current one larger. Drawn once per change, never per frame.
class Strip extends Control:
	var count := 1
	var at := 0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 28)

	func set_at(i: int, n: int) -> void:
		at = i
		count = maxi(1, n)
		queue_redraw()

	func _draw() -> void:
		var w := size.x - 40.0
		var y := size.y * 0.5
		draw_line(Vector2(20, y), Vector2(20 + w, y), Color(UI.INK, 0.35), 3.0)
		for i in count:
			var x := 20.0 + (w * float(i) / float(maxi(1, count - 1)))
			var col := UI.RED if i == at else (UI.INDIGO if i < at else UI.INK_SOFT)
			draw_circle(Vector2(x, y), 10.0 if i == at else 6.0, col)

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _ep := ""
var _stops: Array = []
var _si := 0
var _view := "home"
var _quiz: Array = []
var _qi := 0
var _qcorrect := 0
var _answered := false
var _last_right := false


func _ready() -> void:
	_body = Shell.open(self, Loc.t("tm_t_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("tm_t_intro")])})
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	var ep := str(args.get("ep", ""))
	if TM.tour_ids().is_empty():
		Shell.intro(_body, {"steps": [Loc.t("tm_t_empty")]})
		return
	if ep != "" and not TM.stops(ep).is_empty():
		if str(args.get("mode", "")) == "quiz":
			start_tour(ep, 0)
			start_quiz()
		else:
			start_tour(ep, int(args.get("stop", 0)))
	else:
		show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## A sheet of paper filling the page, whose middle scrolls.
func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pn := UI.panel(sc)
	pn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", UI.S3)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Primary text, plus the other language underneath when bilingual mode is on.
func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


# ---- progress ------------------------------------------------------------------------------------

func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func done_count() -> int:
	var done := _map("tm_tour_done")
	var n := 0
	for id in TM.tour_ids():
		if done.has(id):
			n += 1
	return n


# ---- home: era / episode picker -------------------------------------------------------------------

func show_home() -> void:
	_view = "home"
	_clear()
	var total := TM.tour_ids().size()
	var done := done_count()
	var done_map := _map("tm_tour_done")
	var first: Button = null
	var list := _list()
	for g in TM.eras():
		list.add_child(UI.heading(Loc.pick(g["era"]), UI.T_H3))
		var grid := _grid(list)
		for id in g["ids"]:
			var eid := str(id)
			var ep: Dictionary = Data.episode(eid)
			var been := done_map.has(eid)
			var txt := "%s  (%s)" % [Loc.pick(ep["title"]), Loc.pick(ep["year"])]
			if been:
				txt += "  " + Loc.t("tm_t_done_mark")
			var b := _pick_button(txt, func(): start_tour(eid, 0), true, false, been)
			grid.add_child(b)
			if first == null:
				first = b
	var level: int = TM.badge_level(done, total)
	Shell.intro(_body, {"lead": Loc.t("tm_t_progress") % [done, total], "steps": Shell.steps([Loc.t("tm_t_intro")]),
		"best": Loc.t("tm_t_badge_line") % Loc.t("tm_t_badge_%d" % level), "extra": _room(list), "wide": true,
		"note": Loc.t("tm_t_note"), "seal": "best" if total > 0 and done >= total else ""})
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


# ---- the tour ------------------------------------------------------------------------------------

func start_tour(ep: String, at: int = 0) -> void:
	var s := TM.stops(ep)
	if s.is_empty():
		show_home()
		return
	_ep = ep
	_stops = s
	show_stop(at)


func show_stop(i: int) -> void:
	_view = "stop"
	_si = clampi(i, 0, _stops.size() - 1)
	var s: Dictionary = _stops[_si]
	_clear()
	var strip := Strip.new()
	strip.set_at(_si, _stops.size())
	_body.add_child(strip)
	var vb := _scroll()
	Shell.stat(_body, "step").text = Loc.t("tm_t_stop_of") % [_si + 1, _stops.size()]
	vb.add_child(UI.label(Loc.t("tm_t_type_" + str(s["type"])), 21, UI.GOLD_TEXT))
	var art := str(s.get("art", ""))
	if art != "":
		var tex: Texture2D = Fx.tex_thumb(art, 640)
		if tex != null:
			var pic := TextureRect.new()
			pic.texture = tex
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size = Vector2(0, 150)
			vb.add_child(pic)
	vb.add_child(UI.label(Loc.pick(s["title"]), 32, UI.RED))
	if str(s["kind"]) != "":
		vb.add_child(UI.rich(UI.kind_badge(str(s["kind"])), 20))
	var extra: Dictionary = s.get("extra", {})
	if str(s["type"]) == "person" and not extra.is_empty():
		vb.add_child(UI.label(Loc.t("tm_t_years") % Loc.pick(extra), 20, UI.INDIGO))
	_bi(vb, s["text"], 22, UI.INK)
	if str(s["type"]) == "place" and not extra.is_empty():
		_bi(vb, extra, 20, UI.INK)
	if str(s["type"]) == "open" and not extra.is_empty():
		vb.add_child(UI.label(Loc.t("tm_t_objective") % Loc.pick(extra), 20, UI.INDIGO))
	if str(s["type"]) == "card" and not extra.is_empty():
		vb.add_child(UI.label(Loc.t("tm_t_vocab") % Loc.pick(extra), 18, UI.INK_SOFT))
	if bool(s.get("uncertain", false)):
		vb.add_child(UI.label(Loc.t("tm_t_uncertain"), 18, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("tm_t_note"), 16, UI.INK_SOFT))
	# navigation stays outside the scroll area, so it is always on screen
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	_body.add_child(nav)
	var prev := _btn(Loc.t("tm_t_prev"), func(): show_stop(_si - 1))
	prev.disabled = _si == 0
	nav.add_child(prev)
	var last := _si >= _stops.size() - 1
	var nxt := UI.primary(_btn(Loc.t("tm_t_to_quiz") if last else Loc.t("tm_t_next"), func(): _forward()))
	nav.add_child(nxt)
	nav.add_child(UI.quiet(_btn(Loc.t("tm_t_to_list"), func(): show_home())))
	nav.move_child(nav.get_child(-1), 0)
	_focus.call_deferred(nxt)


func _forward() -> void:
	if _si >= _stops.size() - 1:
		start_quiz()
	else:
		show_stop(_si + 1)


func _unhandled_input(e: InputEvent) -> void:
	if _view != "stop" or not e.is_pressed():
		return
	if e.is_action_pressed("ui_page_down") and _si < _stops.size() - 1:
		show_stop(_si + 1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_page_up") and _si > 0:
		show_stop(_si - 1)
		get_viewport().set_input_as_handled()


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz() -> void:
	_seed += 1
	_quiz = TM.make_quiz(_ep, _seed, TM.quiz_len())
	_qi = 0
	_qcorrect = 0
	if _quiz.is_empty():
		_finish()
		return
	_render_question("")


func _render_question(feedback: String) -> void:
	_view = "quiz"
	_clear()
	var q: Dictionary = _quiz[_qi]
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("tm_t_q_title"), 28, UI.RED))
	Shell.stat(_body, "step").text = Loc.t("tm_t_q_num") % [_qi + 1, _quiz.size()]
	vb.add_child(UI.label(Loc.t("tm_t_q_" + str(q["kind"])) % Loc.pick(q["prompt"]), 22, UI.INK))
	var first_opt: Button = null
	for i in (q["options"] as Array).size():
		var b := _btn(Loc.pick(q["options"][i]), func(): _answer(i))
		b.disabled = _answered
		vb.add_child(b)
		if first_opt == null:
			first_opt = b
	var focus_btn: Button = first_opt
	if feedback != "":
		vb.add_child(UI.label(feedback, 22, UI.GREEN if _last_right else UI.GOLD_TEXT))
		_bi(vb, q["explain"], 19, UI.INK)
	if _answered:
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t("tm_t_q_finish") if last else Loc.t("tm_t_q_next"), func(): _next_question()))
		vb.add_child(nb)
		focus_btn = nb
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _answer(i: int) -> void:
	if _answered or _quiz.is_empty():
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_last_right = i == int(q["answer"])
	var fb := ""
	if _last_right:
		_qcorrect += 1
		Sfx.play("win")
		fb = Loc.t("tm_t_q_ok")
	else:
		fb = Loc.t("tm_t_q_no") % Loc.pick(q["options"][int(q["answer"])])
	_render_question(fb)


func _next_question() -> void:
	if not _answered:
		return
	_answered = false
	_qi += 1
	if _qi >= _quiz.size():
		_finish()
	else:
		_render_question("")


# ---- result and badge ----------------------------------------------------------------------------

func _finish() -> void:
	_view = "result"
	var done := _map("tm_tour_done")
	done[_ep] = true
	Save.set_v("tm_tour_done", done)
	var best := _map("tm_tour_best")
	best[_ep] = maxi(int(best.get(_ep, 0)), _qcorrect)
	Save.set_v("tm_tour_best", best)
	Save.save()
	_clear()
	var total := TM.tour_ids().size()
	var stats: Array = []
	var learn: Array = []
	if _quiz.is_empty():
		stats.append(Loc.t("tm_t_q_none"))
	else:
		stats.append(Loc.t("tm_t_r_score") % [_qcorrect, _quiz.size()])
		stats.append(Loc.t("tm_t_r_t%d" % TM.tier(_qcorrect, _quiz.size())))
	for q: Dictionary in _quiz:
		if Loc.pick(q["explain"]) != "":
			learn.append(q["explain"])
	stats.append(Loc.t("tm_t_badge_line") % Loc.t("tm_t_badge_%d" % TM.badge_level(done_count(), total)))
	var ep := _ep
	Shell.finish(_body, {"won": true, "head": Loc.t("tm_t_r_title"), "stars": -1 if _quiz.is_empty() else _qcorrect, "stars_total": _quiz.size(),
		"best": "" if _quiz.is_empty() else Loc.t("tm_t_r_best") % int(best[_ep]), "stats": stats, "learn": learn, "note": Loc.t("tm_t_note"),
		"buttons": [[Loc.t("tm_t_to_list"), func(): show_home(), "quiet"],
			[Loc.t("tm_t_r_story"), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"}), ""],
			[Loc.t("tm_t_r_again"), func(): start_tour(ep, 0), "primary"]]})
