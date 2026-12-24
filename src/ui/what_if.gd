extends Control
## "Neu nhu..." (What if...): turning points of Vietnamese history. Each shows the REAL documented event first,
## then labelled conjectural branches (tap to reveal the reasoning), a historian's note, and a quiz on what
## REALLY happened. Logic: src/core/what_if.gd. Data: src/data/what_if.json (AI draft, needs teacher review).
## Static screens, no per-frame work.
## Progress (Save): wi_seen {id: true}, wi_ok {id: true} (quiz answered right), wi_quiz_best, wi_quiz_runs.
## Args: back (scene to return to, default "explore"), id (open that turning point), mode ("quiz"),
##       seed (int, fixed quiz for tests).

const WI := preload("res://src/core/what_if.gd")

const COL_TRUE := "#3f6b3a"
const COL_DISPUTED := "#a8761a"
const COL_TRADITION := "#2b3a67"
const COL_LEGEND := "#7a3b6b"
const COL_HYP := "#7a3b6b"

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _open: Dictionary = {}      ## branch ids revealed on the current turning point
var _cur := ""                  ## turning point being shown
var _quiz: Array = []
var _qi := 0
var _qscore := 0
var _answered := false
var _last_right := false
var _single := ""               ## non-empty: quiz about this one point only


func _ready() -> void:
	var content := UI.page(self, Loc.t("wi_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if WI.count() == 0:
		_body.add_child(UI.label(Loc.t("wi_empty"), 24, UI.RED))
		return
	if args.has("id") and not WI.find(str(args["id"])).is_empty():
		show_point(str(args["id"]))
	elif str(args.get("mode", "")) == "quiz":
		start_quiz()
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
			vb.add_child(UI.label(o, maxi(size - 3, 15), Color(UI.INK, 0.65)))


# ---- progress ------------------------------------------------------------------------------------

func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _count_known(key: String) -> int:
	var m := _map(key)
	var n := 0
	for id in WI.ids():
		if m.has(id):
			n += 1
	return n


func seen_count() -> int:
	return _count_known("wi_seen")


func ok_count() -> int:
	return _count_known("wi_ok")


func _mark(key: String, id: String) -> void:
	var m := _map(key)
	if m.has(id):
		return
	m[id] = true
	Save.set_v(key, m)
	Save.save()


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	_cur = ""
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("wi_intro"), 22, UI.INK))
	var seen := seen_count()
	var total := WI.count()
	vb.add_child(UI.label(Loc.t("wi_progress") % [seen, total], 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wi_ok_line") % [ok_count(), total], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wi_badge_line") % Loc.t("wi_badge_%d" % WI.badge_level(seen, total)), 20, UI.GOLD_TEXT))
	var first: Button = UI.primary(_btn(Loc.t("wi_btn_quiz"), func(): start_quiz()))
	vb.add_child(first)
	var seen_map := _map("wi_seen")
	for er in WI.eras():
		var ep := WI.era_points(str(er["id"]))
		if ep.is_empty():
			continue
		vb.add_child(UI.label("%s  (%s)" % [Loc.pick(er["name"]), Loc.pick(er["span"])], 25, UI.RED))
		for p in ep:
			var pid := str(p["id"])
			var txt := "%s: %s" % [Loc.pick(p["years"]), Loc.pick(p["title"])]
			if seen_map.has(pid):
				txt += "  " + Loc.t("wi_seen")
			vb.add_child(_btn(txt, func(): show_point(pid), 64))
	vb.add_child(UI.label(Loc.t("wi_note"), 18, Color(UI.INK, 0.7)))
	_focus.call_deferred(first)


# ---- one turning point ---------------------------------------------------------------------------

func _label_bbcode(label: String) -> String:
	var col := COL_TRUE
	match label:
		"disputed": col = COL_DISPUTED
		"tradition": col = COL_TRADITION
		"legend": col = COL_LEGEND
	return "[color=%s]%s[/color]" % [col, Loc.t("wi_label_" + label)]


func show_point(id: String) -> void:
	var p := WI.find(id)
	if p.is_empty():
		show_home()
		return
	if _cur != id:
		_open = {}
	_cur = id
	_mark("wi_seen", id)
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.pick(p["title"]), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("wi_when") % Loc.pick(p["years"]), 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wi_real_h"), 23, UI.INDIGO))
	vb.add_child(UI.rich(_label_bbcode(str(p["label"])), 20))
	_bi(vb, p["real"], 21, UI.INK)
	vb.add_child(UI.label(Loc.t("wi_branches_h"), 23, Color(COL_HYP)))
	vb.add_child(UI.label(Loc.t("wi_branches_hint"), 18, Color(UI.INK, 0.75)))
	var first_branch: Button = null
	for b in p["branches"]:
		var bid := str(b["id"])
		var opened := _open.has(bid)
		var head := "%s %s" % [Loc.t("wi_hyp_tag"), Loc.pick(b["text"])]
		var bt := _btn(("[-] " if opened else "[+] ") + head, func(): _toggle(bid), 64)
		vb.add_child(bt)
		if first_branch == null:
			first_branch = bt
		if opened:
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 6)
			vb.add_child(box)
			box.add_child(UI.label(Loc.t("wi_more_h"), 19, UI.GREEN))
			_bi(box, b["more"], 19, UI.INK)
			box.add_child(UI.label(Loc.t("wi_less_h"), 19, UI.RED))
			_bi(box, b["less"], 19, UI.INK)
			box.add_child(UI.label(Loc.t("wi_not_fact"), 17, Color(COL_HYP)))
	vb.add_child(UI.label(Loc.t("wi_hist_h"), 22, UI.GOLD_TEXT))
	_bi(vb, p["historian"], 19, UI.INK)
	vb.add_child(UI.label(Loc.t("wi_sources") % "; ".join(PackedStringArray(p["sources"])), 16, Color(UI.INK, 0.7)))
	vb.add_child(UI.label(Loc.t("wi_note"), 16, Color(UI.INK, 0.7)))
	var quiz_btn := UI.primary(_btn(Loc.t("wi_btn_quiz_one"), func(): start_quiz(id)))
	vb.add_child(quiz_btn)
	if str(p.get("episode", "")) != "":
		var ep := str(p["episode"])
		vb.add_child(_btn(Loc.t("wi_see_ep"), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"})))
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	var all := WI.ids()
	var idx := all.find(id)
	var n := all.size()
	var pid: String = all[(idx - 1 + n) % n]
	var nid: String = all[(idx + 1) % n]
	nav.add_child(_btn(Loc.t("wi_prev"), func(): show_point(pid)))
	nav.add_child(_btn(Loc.t("wi_next"), func(): show_point(nid)))
	vb.add_child(_btn(Loc.t("wi_to_list"), func(): show_home()))
	_focus.call_deferred(first_branch if first_branch else quiz_btn)


func _toggle(bid: String) -> void:
	if _open.has(bid):
		_open.erase(bid)
	else:
		_open[bid] = true
	show_point(_cur)


# ---- quiz: What REALLY happened? -----------------------------------------------------------------

func start_quiz(only: String = "") -> void:
	_seed += 1
	_single = only
	if only != "":
		_quiz = [WI.make_question(only, _seed)]
	else:
		_quiz = WI.make_quiz(_seed, WI.QUIZ_LEN)
	_qi = 0
	_qscore = 0
	_answered = false
	_render_question("")


func _render_question(feedback: String) -> void:
	_clear()
	var q: Dictionary = _quiz[_qi]
	var p := WI.find(str(q["id"]))
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("wi_q_title"), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("wi_q_num") % [_qi + 1, _quiz.size()], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wi_q_about") % [Loc.pick(p["years"]), Loc.pick(p["title"])], 22, UI.INK))
	var first_opt: Button = null
	for i in (q["options"] as Array).size():
		var b := _btn(Loc.pick(WI.option_text(str(q["options"][i]))), func(): _answer(i), 64)
		b.disabled = _answered
		vb.add_child(b)
		if first_opt == null:
			first_opt = b
	var focus_btn: Button = first_opt
	if feedback != "":
		vb.add_child(UI.label(feedback, 22, UI.GREEN if _last_right else UI.RED))
	if _answered:
		_bi(vb, p["real"], 19, UI.INK)
		vb.add_child(_btn(Loc.t("wi_q_read"), func(): show_point(str(q["id"]))))
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t("wi_q_finish") if last else Loc.t("wi_q_next"), func(): _next_question()))
		vb.add_child(nb)
		focus_btn = nb
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _answer(i: int) -> void:
	if _answered:
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_last_right = i == int(q["answer"])
	var fb := ""
	if _last_right:
		_qscore += 1
		_mark("wi_ok", str(q["id"]))
		Sfx.play("win")
		fb = Loc.t("wi_q_ok")
	else:
		Sfx.play("lose")
		fb = Loc.t("wi_q_no")
	_render_question(fb)


func _next_question() -> void:
	_qi += 1
	_answered = false
	if _qi >= _quiz.size():
		_quiz_result()
	else:
		_render_question("")


func _quiz_result() -> void:
	var best := int(Save.get_v("wi_quiz_best", 0))
	if _single == "":
		best = maxi(best, _qscore)
		Save.set_v("wi_quiz_best", best)
		Save.set_v("wi_quiz_runs", int(Save.get_v("wi_quiz_runs", 0)) + 1)
		Save.save()
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("wi_q_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("wi_q_result") % [_qscore, _quiz.size()], 26, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	if _single == "":
		vb.add_child(UI.label(Loc.t("wi_q_best") % best, 21, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var again := UI.primary(_btn(Loc.t("wi_q_again"), func(): start_quiz(_single)))
	vb.add_child(again)
	if _single != "":
		vb.add_child(_btn(Loc.t("wi_q_read"), func(): show_point(_single)))
	vb.add_child(_btn(Loc.t("wi_to_list"), func(): show_home()))
	_focus.call_deferred(again)
