extends Control
## "Phu nu trong lich su Viet Nam": a collection of profiles, a "Who is who?" quiz and a match-up game.
## Logic: src/core/women_history.gd. Data: src/data/women_history.json (AI draft, needs teacher review).
## Home = profiles grouped by era + quiz / match buttons + progress badge. Static screens, no per-frame work.
## Progress (Save): wm_seen {id: true}, wm_quiz_best (int), wm_quiz_runs (int), wm_match_best (fewest mistakes), wm_match_runs.
## Args: back (scene to return to, default "explore"), id (open that profile directly), mode ("quiz" / "match"),
##       seed (int, fixed quiz and match rounds for tests).

const WH := preload("res://src/core/women_history.gd")

const Shell := preload("res://src/ui/game_shell.gd")

const COL_TRUE := "#3f6b3a"
const COL_DISPUTED := "#a8761a"
const COL_TRADITION := "#2b3a67"
const COL_LEGEND := "#7a3b6b"

var args: Dictionary = {}
var _page: VBoxContainer
var _body: VBoxContainer
var _playing := true
var _score_lbl: Label
var _num_lbl: Label
var _chosen := -1
var _seed := 0
# quiz state
var _quiz: Array = []
var _qi := 0
var _clues := 1
var _qscore := 0
var _qcorrect := 0
var _answered := false
# match state
var _match: Dictionary = {}
var _matched: Dictionary = {}
var _sel := ""
var _wrong := 0


func _ready() -> void:
	var content := Shell.open(self, Loc.t("wm_title"), str(args.get("back", "explore")),
		{"help": [Loc.t("wm_intro"), Loc.t("wm_q_intro"), Loc.t("wm_m_intro")]})
	_page = content
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if WH.count() == 0:
		_body.add_child(UI.label(Loc.t("wm_empty"), 24, UI.RED))
		return
	if args.has("id") and not WH.find(str(args["id"])).is_empty():
		show_profile(str(args["id"]))
	elif str(args.get("mode", "")) == "quiz":
		start_quiz()
	elif str(args.get("mode", "")) == "match":
		start_match()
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


## Two readouts, shared by the quiz and the match-up.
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
	var seen := _map("wm_seen")
	var n := 0
	for id in WH.ids():
		if seen.has(id):
			n += 1
	return n


func _mark_seen(id: String) -> void:
	var seen := _map("wm_seen")
	if seen.has(id):
		return
	seen[id] = true
	Save.set_v("wm_seen", seen)
	Save.save()


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	_play(false)
	var seen := seen_count()
	var total := WH.count()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 400.0
	list.add_theme_constant_override("separation", UI.S3)
	var seen_map := _map("wm_seen")
	for er in WH.eras():
		var ew := WH.era_women(str(er["id"]))
		if ew.is_empty():
			continue
		list.add_child(UI.heading("%s  (%s)" % [Loc.pick(er["name"]), Loc.pick(er["span"])], UI.T_H3))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", UI.S3)
		grid.add_theme_constant_override("v_separation", UI.S3)
		list.add_child(grid)
		for w in ew:
			var wid := str(w["id"])
			var txt := Loc.pick(w["name"])
			if seen_map.has(wid):
				txt += "  " + Loc.t("wm_seen")
			grid.add_child(_btn(txt, func(): show_profile(wid)))
	var more := VBoxContainer.new()
	more.add_theme_constant_override("separation", UI.S3)
	more.add_child(UI.label(Loc.t("wm_badge_line") % Loc.t("wm_badge_%d" % WH.badge_level(seen, total)), UI.T_CAPTION, UI.GOLD_TEXT))
	more.add_child(UI.tone(_btn(Loc.t("wm_btn_match"), func(): start_match(), 64), "gold"))
	Shell.intro(_body, {"lead": Loc.t("wm_progress") % [seen, total], "steps": Shell.steps([Loc.t("wm_intro")]), "extra": _room(list), "aside": _room(more),
		"wide": true, "note": Loc.t("wm_note"), "seal": "best" if total > 0 and seen >= total else "",
		"start_text": Loc.t("wm_btn_quiz"), "start": func(): start_quiz()})


# ---- profile -------------------------------------------------------------------------------------

func _label_bbcode(label: String) -> String:
	var col := COL_TRUE
	match label:
		"disputed": col = COL_DISPUTED
		"tradition": col = COL_TRADITION
		"legend": col = COL_LEGEND
	return "[color=%s]%s[/color]" % [col, Loc.t("wm_label_" + label)]


func _era_name(id: String) -> String:
	for er in WH.eras():
		if str(er["id"]) == id:
			return Loc.pick(er["name"])
	return ""


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


func show_profile(id: String) -> void:
	var w := WH.find(id)
	if w.is_empty():
		show_home()
		return
	_mark_seen(id)
	_clear()
	_play(false)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.pick(w["name"]), 32, UI.RED))
	vb.add_child(UI.rich(_label_bbcode(str(w["label"])), 21))
	vb.add_child(UI.label(Loc.t("wm_when") % Loc.pick(w["years"]), 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wm_era_line") % _era_name(str(w["era"])), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("wm_who_h"), 22, UI.INDIGO))
	_bi(vb, w["who"], 21, UI.INK)
	vb.add_child(UI.label(Loc.t("wm_why_h"), 22, UI.INDIGO))
	_bi(vb, w["why"], 21, UI.INK)
	if w.has("note"):
		vb.add_child(UI.label(Loc.t("wm_note_h"), 20, UI.GOLD_TEXT))
		_bi(vb, w["note"], 19, UI.INK)
	vb.add_child(UI.label(Loc.t("wm_sources") % "; ".join(PackedStringArray(w["sources"])), 16, UI.INK_SOFT))
	if str(w.get("person", "")) != "":
		vb.add_child(UI.label(Loc.t("wm_related_person") % str(w["person"]).replace("_", " "), 16, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("wm_note"), 16, UI.INK_SOFT))
	var idx := WH.ids().find(id)
	var n := WH.count()
	var focus_btn: Button = null
	if str(w.get("episode", "")) != "":
		var ep := str(w["episode"])
		focus_btn = _btn(Loc.t("wm_see_ep"), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"}))
		vb.add_child(focus_btn)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	var pid: String = WH.ids()[(idx - 1 + n) % n]
	var nid: String = WH.ids()[(idx + 1) % n]
	nav.add_child(_btn(Loc.t("wm_prev"), func(): show_profile(pid)))
	nav.add_child(_btn(Loc.t("wm_next"), func(): show_profile(nid)))
	var back := _btn(Loc.t("wm_to_list"), func(): show_home())
	vb.add_child(back)
	_focus.call_deferred(focus_btn if focus_btn else back)


# ---- quiz: Ai la ai? -----------------------------------------------------------------------------

func start_quiz() -> void:
	_seed += 1
	_quiz = WH.make_quiz(_seed, WH.QUIZ_LEN)
	_qi = 0
	_qscore = 0
	_qcorrect = 0
	_show_question()


func _show_question() -> void:
	_clear()
	_clues = 1
	_answered = false
	_render_question("")


func _render_question(feedback: String) -> void:
	_clear()
	var q: Dictionary = _quiz[_qi]
	var w := WH.find(str(q["id"]))
	_stats(Loc.t("wm_q_score") % _qscore, Loc.t("wm_q_num") % [_qi + 1, _quiz.size()])
	var vb := _sheet()
	vb.add_child(UI.heading(Loc.t("wm_q_title")))
	for i in _clues:
		vb.add_child(UI.label(Loc.t("wm_q_clue") % [i + 1, Loc.pick(w["clues"][i])], 22, UI.INK))
	var first_opt: Button = null
	for i in (q["options"] as Array).size():
		var oid := str(q["options"][i])
		var b := _btn(Loc.pick(WH.find(oid)["name"]), func(): _answer(i))
		b.disabled = _answered
		_verdict(b, i, int(q["answer"]))
		vb.add_child(b)
		if first_opt == null:
			first_opt = b
	var focus_btn: Button = first_opt
	if feedback != "":
		vb.add_child(UI.label(feedback, 22, UI.GREEN if _last_right else UI.RED))
	if not _answered and _clues < WH.CLUES:
		var more := _btn(Loc.t("wm_q_more"), func(): _more_clue(), 56)
		vb.add_child(more)
	if _answered:
		vb.add_child(_btn(Loc.t("wm_q_read") % Loc.pick(w["name"]), func(): show_profile(str(q["id"]))))
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t("wm_q_finish") if last else Loc.t("wm_q_next"), func(): _next_question()))
		vb.add_child(nb)
		focus_btn = nb
	if focus_btn:
		_focus.call_deferred(focus_btn)


var _last_right := false


func _more_clue() -> void:
	if _answered or _clues >= WH.CLUES:
		return
	_clues += 1
	_render_question("")


func _answer(i: int) -> void:
	if _answered:
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_chosen = i
	_last_right = i == int(q["answer"])
	var fb := ""
	if _last_right:
		var pts := WH.clue_points(_clues)
		_qscore += pts
		_qcorrect += 1
		Sfx.play("win")
		fb = Loc.t("wm_q_ok") % pts
	else:
		Sfx.play("lose")
		fb = Loc.t("wm_q_no") % Loc.pick(WH.find(str(q["id"]))["name"])
	_render_question(fb)
	if _last_right:
		Shell.bump(_score_lbl)


func _next_question() -> void:
	_qi += 1
	if _qi >= _quiz.size():
		_quiz_result()
	else:
		_show_question()


func _quiz_result() -> void:
	var prev := int(Save.get_v("wm_quiz_best", 0))
	var best := maxi(prev, _qscore)
	Save.set_v("wm_quiz_best", best)
	Save.set_v("wm_quiz_runs", int(Save.get_v("wm_quiz_runs", 0)) + 1)
	Save.save()
	_clear()
	Shell.finish(_body, {"won": _qcorrect * 2 >= _quiz.size(), "head": Loc.t("wm_q_title"), "score": _qscore,
		"best": Loc.t("wm_q_best") % best if best > 0 else "", "new_best": _qscore > prev,
		"stats": [Loc.t("wm_q_result") % [_qscore, WH.quiz_max(_quiz.size()), _qcorrect, _quiz.size()]],
		"buttons": [[Loc.t("wm_to_list"), show_home, "quiet"], [Loc.t("wm_q_again"), start_quiz, "primary"]]})


# ---- match: woman <-> deed -----------------------------------------------------------------------

func start_match() -> void:
	_seed += 1
	_match = WH.make_match(_seed, WH.MATCH_LEN)
	_matched = {}
	_sel = ""
	_wrong = 0
	_render_match("")


func _render_match(feedback: String) -> void:
	_clear()
	var ids: Array = _match["women"]
	if _matched.size() >= ids.size():
		_match_done()
		return
	_stats(Loc.t("wm_m_progress") % [_matched.size(), ids.size()], Loc.t("wt_mistakes") % _wrong)
	var vb := _sheet()
	vb.add_child(UI.heading(Loc.t("wm_m_title")))
	vb.add_child(UI.label(Loc.t("wm_m_intro"), UI.T_CAPTION, UI.INK_SOFT))
	if _sel != "":
		vb.add_child(UI.label(Loc.t("wm_m_pick") % Loc.pick(WH.find(_sel)["name"]), 20, UI.GOLD_TEXT))
	if feedback != "":
		vb.add_child(UI.label(feedback, 21, UI.GREEN if feedback == Loc.t("wm_m_ok") else UI.RED))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)
	var lc := VBoxContainer.new()
	var rc := VBoxContainer.new()
	for c in [lc, rc]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 8)
		cols.add_child(c)
	lc.add_child(UI.label(Loc.t("wm_m_women"), 21, UI.INDIGO))
	rc.add_child(UI.label(Loc.t("wm_m_deeds"), 21, UI.INDIGO))
	var focus_btn: Button = null
	for id in ids:
		var wid := str(id)
		var done := _matched.has(wid)
		var b := _btn(Loc.pick(WH.find(wid)["name"]), func(): _pick_woman(wid), 64)
		UI.selected(b, _sel == wid)
		b.disabled = done
		lc.add_child(b)
		if focus_btn == null and not done and _sel == "":
			focus_btn = b
	for id in _match["deeds"]:
		var did := str(id)
		var done := _matched.has(did)
		var b := _btn(Loc.pick(WH.find(did)["deed"]), func(): _pick_deed(did), 64)
		b.disabled = done
		rc.add_child(b)
		if _sel != "" and focus_btn == null and not done:
			focus_btn = b
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _pick_woman(id: String) -> void:
	if _matched.has(id):
		return
	_sel = id
	_render_match("")


func _pick_deed(id: String) -> void:
	if _sel == "" or _matched.has(id):
		return
	if WH.match_ok(_sel, id):
		_matched[id] = true
		_sel = ""
		Sfx.play("win")
		_render_match(Loc.t("wm_m_ok"))
		Shell.bump(_score_lbl)
	else:
		_wrong += 1
		Sfx.play("lose")
		_render_match(Loc.t("wm_m_no"))


func _match_done() -> void:
	var prev: int = int(Save.get_v("wm_match_best", -1))
	var best := _wrong if prev < 0 else mini(prev, _wrong)
	Save.set_v("wm_match_best", best)
	Save.set_v("wm_match_runs", int(Save.get_v("wm_match_runs", 0)) + 1)
	Save.save()
	Shell.finish(_body, {"won": true, "head": Loc.t("wm_m_done") % _wrong, "best": Loc.t("wm_m_best") % best,
		"new_best": _wrong == 0 or _wrong < prev,
		"buttons": [[Loc.t("wm_to_list"), show_home, "quiet"], [Loc.t("wm_m_again"), start_match, "primary"]]})
