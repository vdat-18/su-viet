extends Control
## "Viet Nam va the gioi" (1945-2025): timeline browser by period, "Which came first?" quiz,
## "Which organisation?" quiz and a term flashcard set.
## Logic: src/core/vn_world.gd. Data: src/data/vn_world.json (AI draft, needs teacher review).
## Static screens, no per-frame work.
## Progress (Save): vw_seen {event id: true}, vw_order_best, vw_order_runs, vw_org_best, vw_org_runs,
##   vw_cards_known {term id: true}.
## Args: back (scene to return to, default "explore"), id (open that event), period (open that period list),
##       mode ("order" / "org" / "cards"), seed (int, fixed rounds for tests).

const VW := preload("res://src/core/vn_world.gd")

const Shell := preload("res://src/ui/game_shell.gd")

const COL_TRUE := "#3f6b3a"
const COL_NOTE := "#a8761a"

var args: Dictionary = {}
var _page: VBoxContainer
var _body: VBoxContainer
var _playing := true
var _score_lbl: Label
var _num_lbl: Label
var _chosen := -1
var _seed := 0
# quiz state (both quizzes share it; _kind is "order" or "org")
var _kind := "order"
var _quiz: Array = []
var _qi := 0
var _qscore := 0
var _answered := false
var _last_right := false
var _feedback := ""
# flashcard state
var _deck: Array = []
var _ci := 0
var _flipped := false


func _ready() -> void:
	var content := Shell.open(self, Loc.t("vw_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("vw_intro")])})
	_page = content
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if VW.count() == 0:
		_body.add_child(UI.label(Loc.t("vw_empty"), 24, UI.RED))
		return
	if args.has("id") and not VW.find(str(args["id"])).is_empty():
		show_event(str(args["id"]))
	elif args.has("period") and VW.period_events(str(args["period"])).size() > 0:
		show_period(str(args["period"]))
	elif str(args.get("mode", "")) == "order":
		start_quiz("order")
	elif str(args.get("mode", "")) == "org":
		start_quiz("org")
	elif str(args.get("mode", "")) == "cards":
		start_cards()
	else:
		show_home()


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


## The score plaque belongs to the games, not to the reading pages.
func _play(on: bool) -> void:
	if on == _playing:
		return
	_playing = on
	_page.get_meta("shell").on_card(-1 if on else 1)


## Sheet for one question, in the middle of the page; scrolls when it is taller than the screen.
func _sheet() -> VBoxContainer:
	var out := _scroll()
	out.size_flags_vertical = Control.SIZE_EXPAND_FILL
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	var room := MarginContainer.new()
	for side: Array in [["left", 12], ["right", 12], ["top", 6], ["bottom", 6]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(vb)
	var sheet := UI.panel(room)
	sheet.mouse_filter = Control.MOUSE_FILTER_PASS
	sheet.custom_minimum_size.x = minf(980.0, get_viewport_rect().size.x - 100.0)
	sheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	out.add_child(sheet)
	UI.enter(sheet, "fade")
	return vb


## Room for the focus ring and the lower edge of buttons in a scrolling column.
func _room(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		m.add_theme_constant_override("margin_" + str(side[0]), side[1])
	m.add_child(c)
	return m


## After the answer: the right option turns jade, a wrong choice red.
func _verdict(b: Button, i: int, right: int) -> void:
	if not _answered or (i != right and i != _chosen):
		return
	UI.tone(b, "jade" if i == right else "red")
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.add_theme_color_override("font_disabled_color", UI.INK)


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


## Two readouts, shared by the quizzes and the flashcards.
func _stats(first: String, second: String) -> void:
	if _score_lbl == null:
		_score_lbl = Shell.stat(_page, "score", "star")
		_num_lbl = Shell.stat(_page, "num")
	_play(true)
	_score_lbl.text = first
	_num_lbl.text = second


# ---- progress ------------------------------------------------------------------------------------

func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func seen_count() -> int:
	var seen := _map("vw_seen")
	var n := 0
	for id in VW.ids():
		if seen.has(id):
			n += 1
	return n


func known_count() -> int:
	var known := _map("vw_cards_known")
	var n := 0
	for id in VW.term_ids():
		if known.has(id):
			n += 1
	return n


func _mark_seen(id: String) -> void:
	var seen := _map("vw_seen")
	if seen.has(id):
		return
	seen[id] = true
	Save.set_v("vw_seen", seen)
	Save.save()


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	_play(false)
	var seen := seen_count()
	var total := VW.count()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 400.0
	list.add_theme_constant_override("separation", UI.S3)
	var seen_map := _map("vw_seen")
	var first: Button = null
	for p in VW.periods():
		var pid := str(p["id"])
		var evs := VW.period_events(pid)
		if evs.is_empty():
			continue
		var read := 0
		for ev in evs:
			if seen_map.has(str(ev["id"])):
				read += 1
		var txt := Loc.t("vw_period_btn") % [Loc.pick(p["name"]), Loc.pick(p["span"])]
		txt += "  %d/%d" % [read, evs.size()]
		var b := _btn(txt, func(): show_period(pid), 72)
		list.add_child(b)
		if first == null:
			first = b
	var games := VBoxContainer.new()
	games.add_theme_constant_override("separation", UI.S3)
	games.add_child(UI.label(Loc.t("vw_badge_line") % Loc.t("vw_badge_%d" % VW.badge_level(seen, total)), UI.T_CAPTION, UI.GOLD_TEXT))
	games.add_child(UI.tone(_btn(Loc.t("vw_btn_quiz_order"), func(): start_quiz("order"), 64), "gold"))
	games.add_child(UI.tone(_btn(Loc.t("vw_btn_quiz_org"), func(): start_quiz("org"), 64), "gold"))
	games.add_child(UI.tone(_btn(Loc.t("vw_btn_cards"), func(): start_cards(), 64), "gold"))
	Shell.intro(_body, {"lead": Loc.t("vw_progress") % [seen, total], "extra": _room(list), "aside": _room(games),
		"wide": true, "note": Loc.t("vw_note"), "seal": "best" if total > 0 and seen >= total else ""})
	if first:
		first.grab_focus()


# ---- timeline: one period ------------------------------------------------------------------------

func _period_name(id: String) -> String:
	for p in VW.periods():
		if str(p["id"]) == id:
			return "%s (%s)" % [Loc.pick(p["name"]), Loc.pick(p["span"])]
	return ""


func show_period(pid: String) -> void:
	_clear()
	_play(false)
	var vb := _scroll()
	vb.add_child(UI.label(_period_name(pid), 26, UI.RED))
	var seen_map := _map("vw_seen")
	var first: Button = null
	for ev in VW.period_events(pid):
		var eid := str(ev["id"])
		vb.add_child(UI.label(Loc.pick(ev["date"]), 20, UI.INDIGO))
		var txt := Loc.pick(ev["title"])
		if seen_map.has(eid):
			txt += "  " + Loc.t("vw_seen")
		var b := _btn(txt, func(): show_event(eid), 64)
		vb.add_child(b)
		if first == null:
			first = b
	var back := _btn(Loc.t("vw_to_list"), func(): show_home())
	vb.add_child(back)
	vb.add_child(UI.label(Loc.t("vw_note"), 16, UI.INK_SOFT))
	_focus.call_deferred(first if first else back)


# ---- one event card ------------------------------------------------------------------------------

func _label_bbcode(label: String) -> String:
	var col := COL_TRUE if label == "true" else COL_NOTE
	return "[color=%s]%s[/color]" % [col, Loc.t("vw_label_" + label)]


func show_event(id: String) -> void:
	var ev := VW.find(id)
	if ev.is_empty():
		show_home()
		return
	_mark_seen(id)
	_clear()
	_play(false)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.pick(ev["title"]), 30, UI.RED))
	vb.add_child(UI.rich(_label_bbcode(str(ev["label"])), 21))
	vb.add_child(UI.label(Loc.t("vw_when") % Loc.pick(ev["date"]), 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("vw_period_line") % _period_name(str(ev["period"])), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("vw_what_h"), 22, UI.INDIGO))
	_bi(vb, ev["what"], 21, UI.INK)
	vb.add_child(UI.label(Loc.t("vw_why_h"), 22, UI.INDIGO))
	_bi(vb, ev["why"], 21, UI.INK)
	if ev.has("note"):
		vb.add_child(UI.label(Loc.t("vw_note_h"), 20, UI.GOLD_TEXT))
		_bi(vb, ev["note"], 19, UI.INK)
	vb.add_child(UI.label(Loc.t("vw_sources") % "; ".join(PackedStringArray(ev["sources"])), 16, UI.INK_SOFT))
	if str(ev.get("person", "")) != "":
		vb.add_child(UI.label(Loc.t("vw_related_person") % str(ev["person"]).replace("_", " "), 16, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("vw_note"), 16, UI.INK_SOFT))
	var all := VW.ids()
	var idx := all.find(id)
	var n := all.size()
	var focus_btn: Button = null
	if str(ev.get("episode", "")) != "":
		var ep := str(ev["episode"])
		focus_btn = _btn(Loc.t("vw_see_ep"), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"}))
		vb.add_child(focus_btn)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	var pid: String = all[(idx - 1 + n) % n]
	var nid: String = all[(idx + 1) % n]
	nav.add_child(_btn(Loc.t("vw_prev"), func(): show_event(pid)))
	nav.add_child(_btn(Loc.t("vw_next"), func(): show_event(nid)))
	var period := str(ev["period"])
	var back := _btn(Loc.t("vw_to_list"), func(): show_period(period))
	vb.add_child(back)
	_focus.call_deferred(focus_btn if focus_btn else back)


# ---- quizzes -------------------------------------------------------------------------------------

func start_quiz(kind: String) -> void:
	_kind = kind
	_seed += 1
	_quiz = VW.make_order_quiz(_seed, VW.QUIZ_LEN) if kind == "order" else VW.make_org_quiz(_seed, VW.QUIZ_LEN)
	_qi = 0
	_qscore = 0
	_answered = false
	_feedback = ""
	_render_question()


func _p() -> String:
	return "vw_o_" if _kind == "order" else "vw_g_"


func _option_text(oid: String) -> String:
	if _kind == "order":
		return Loc.pick(VW.find(oid)["title"])
	return Loc.pick(VW.find_org(oid)["name"])


func _render_question() -> void:
	_clear()
	var q: Dictionary = _quiz[_qi]
	_stats(Loc.t(_p() + "score") % _qscore, Loc.t(_p() + "num") % [_qi + 1, _quiz.size()])
	var vb := _sheet()
	vb.add_child(UI.heading(Loc.t(_p() + "title")))
	if _kind == "order":
		vb.add_child(UI.label(Loc.t("vw_o_intro"), 21, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("vw_g_clue") % Loc.pick(VW.find_org(str(q["id"]))["clue"]), 22, UI.INK))
	var first_opt: Button = null
	for i in (q["options"] as Array).size():
		var oid := str(q["options"][i])
		var b := _btn(_option_text(oid), func(): _answer(i))
		b.disabled = _answered
		_verdict(b, i, int(q["answer"]))
		vb.add_child(b)
		if first_opt == null:
			first_opt = b
	var focus_btn: Button = first_opt
	if _answered:
		vb.add_child(UI.label(_feedback, 22, UI.GREEN if _last_right else UI.RED))
		if _kind == "order":
			vb.add_child(UI.label(Loc.t("vw_o_order_h"), 20, UI.INDIGO))
			for oid in VW.in_time_order(q["options"]):
				var ev := VW.find(str(oid))
				vb.add_child(UI.label("%s: %s" % [Loc.pick(ev["date"]), Loc.pick(ev["title"])], 19, UI.INK))
			vb.add_child(_btn(Loc.t("vw_o_read") % Loc.pick(VW.find(str(q["id"]))["title"]), func(): show_event(str(q["id"]))))
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t(_p() + ("finish" if last else "next")), func(): _next_question()))
		vb.add_child(nb)
		focus_btn = nb
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _answer(i: int) -> void:
	if _answered:
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_chosen = i
	_last_right = i == int(q["answer"])
	if _last_right:
		_qscore += 1
		Sfx.play("win")
		_feedback = Loc.t(_p() + "ok")
	else:
		Sfx.play("lose")
		_feedback = Loc.t(_p() + "no") % _option_text(str(q["id"]))
	_render_question()
	if _last_right:
		Shell.bump(_score_lbl)


func _next_question() -> void:
	_qi += 1
	_answered = false
	_feedback = ""
	if _qi >= _quiz.size():
		_quiz_result()
	else:
		_render_question()


func _quiz_result() -> void:
	var bk := "vw_order_best" if _kind == "order" else "vw_org_best"
	var rk := "vw_order_runs" if _kind == "order" else "vw_org_runs"
	var prev := int(Save.get_v(bk, 0))
	var best := maxi(prev, _qscore)
	Save.set_v(bk, best)
	Save.set_v(rk, int(Save.get_v(rk, 0)) + 1)
	Save.save()
	_clear()
	var kind := _kind
	Shell.finish(_body, {"won": _qscore * 2 >= _quiz.size(), "head": Loc.t(_p() + "result") % [_qscore, _quiz.size()],
		"score": _qscore, "score_fmt": "%%d/%d" % _quiz.size(), "best": Loc.t(_p() + "best") % best if best > 0 else "",
		"new_best": _qscore > prev,
		"buttons": [[Loc.t("vw_to_list"), show_home, "quiet"], [Loc.t(_p() + "again"), start_quiz.bind(kind), "primary"]]})


# ---- flashcards ----------------------------------------------------------------------------------

func start_cards() -> void:
	_seed += 1
	_deck = VW.card_order(_seed)
	_ci = 0
	_flipped = false
	_render_card()


func _render_card() -> void:
	_clear()
	var known := Loc.t("vw_c_known") % [known_count(), VW.terms().size()]
	if _ci >= _deck.size():
		Shell.finish(_body, {"won": true, "head": Loc.t("vw_c_done"), "stats": [known],
			"seal": "best" if known_count() >= VW.terms().size() else "done",
			"buttons": [[Loc.t("vw_to_list"), show_home, "quiet"], [Loc.t("vw_c_reset"), _reset_cards, ""],
				[Loc.t("vw_c_restart"), start_cards, "primary"]]})
		return
	_stats(known, Loc.t("vw_c_num") % [_ci + 1, _deck.size()])
	var vb := _sheet()
	vb.add_child(UI.heading(Loc.t("vw_c_title")))
	var t := VW.find_term(str(_deck[_ci]))
	if not _flipped:
		vb.add_child(UI.label(Loc.t("vw_c_intro"), 19, UI.INK_SOFT))
	vb.add_child(UI.misprint(UI.label(Loc.pick(t["term"]), UI.T_H1, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)))
	var focus_btn: Button = null
	if not _flipped:
		focus_btn = UI.primary(_btn(Loc.t("vw_c_flip"), func(): _flip()))
		vb.add_child(focus_btn)
	else:
		vb.add_child(UI.label(Loc.t("vw_c_def_h"), 21, UI.INDIGO))
		_bi(vb, t["def"], 22, UI.INK)
		vb.add_child(UI.label(Loc.t("vw_sources") % "; ".join(PackedStringArray(t["sources"])), 16, UI.INK_SOFT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)
		focus_btn = UI.primary(_btn(Loc.t("vw_c_got"), func(): _rate(true)))
		row.add_child(focus_btn)
		row.add_child(_btn(Loc.t("vw_c_again"), func(): _rate(false)))
	vb.add_child(_btn(Loc.t("vw_to_list"), func(): show_home()))
	vb.add_child(UI.label(Loc.t("vw_note"), 16, UI.INK_SOFT))
	_focus.call_deferred(focus_btn)


func _flip() -> void:
	_flipped = true
	_render_card()


func _rate(known: bool) -> void:
	if _ci >= _deck.size():
		return
	var id := str(_deck[_ci])
	var km := _map("vw_cards_known")
	if known:
		km[id] = true
	else:
		km.erase(id)
		_deck.append(id)   # comes back at the end of the deck
	Save.set_v("vw_cards_known", km)
	Save.save()
	_ci += 1
	_flipped = false
	_render_card()


func _reset_cards() -> void:
	Save.set_v("vw_cards_known", {})
	Save.save()
	start_cards()
