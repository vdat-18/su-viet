extends Control
## "Ho Chi Minh trong lich su": a three-part biography path (cards), a "Nam nao? O dau?" quiz and a timeline
## ordering game. Logic: src/core/ho_chi_minh.gd. Data: src/data/ho_chi_minh.json (AI draft, needs teacher review).
## Home = three parts with their cards + quiz / order buttons + progress badge. Static screens, no per-frame work.
## Progress (Save): hcm_seen {id: true}, hcm_quiz_best (most correct answers), hcm_quiz_runs,
##   hcm_order_best (fewest mistakes, -1 = none), hcm_order_runs.
## Args: back (scene to return to, default "menu"), id (open that card directly), mode ("quiz" / "order"),
##       seed (int, fixed rounds for tests).

const HCM := preload("res://src/core/ho_chi_minh.gd")
const Shell := preload("res://src/ui/game_shell.gd")

const COL_TRUE := "#3f6b3a"
const COL_DISPUTED := "#a8761a"

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _hud: Label          # header readout: cards read, quiz points or events placed
# quiz state
var _quiz: Array = []
var _qi := 0
var _qscore := 0
var _answered := false
var _last_right := false
# order state
var _order: Dictionary = {}
var _placed := 0
var _owrong := 0


func _ready() -> void:
	_body = Shell.open(self, Loc.t("hcm_title"), str(args.get("back", "menu")),
		{"help": Shell.steps([Loc.t("hcm_intro"), Loc.t("hcm_o_intro")])})
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_hud = Shell.stat(_body, "main")
	if HCM.count() == 0:
		_body.add_child(UI.label(Loc.t("hcm_empty"), 24, UI.RED))
		return
	if args.has("id") and not HCM.find(str(args["id"])).is_empty():
		show_card(str(args["id"]))
	elif str(args.get("mode", "")) == "quiz":
		start_quiz()
	elif str(args.get("mode", "")) == "order":
		start_order()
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


func seen_count() -> int:
	var seen := _map("hcm_seen")
	var n := 0
	for id in HCM.ids():
		if seen.has(id):
			n += 1
	return n


func _mark_seen(id: String) -> void:
	var seen := _map("hcm_seen")
	if seen.has(id):
		return
	seen[id] = true
	Save.set_v("hcm_seen", seen)
	Save.save()


# ---- home: three-part timeline browser -----------------------------------------------------------

func show_home() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("hcm_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("hcm_names_note"), 19, UI.INK_SOFT))
	var seen := seen_count()
	var total := HCM.count()
	_hud.text = Loc.t("hcm_progress") % [seen, total]
	vb.add_child(UI.label(Loc.t("hcm_badge_line") % Loc.t("hcm_badge_%d" % HCM.badge_level(seen, total)), 20, UI.GOLD_TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	var first: Button = UI.primary(_btn(Loc.t("hcm_btn_quiz"), func(): start_quiz()))
	row.add_child(first)
	row.add_child(_btn(Loc.t("hcm_btn_order"), func(): start_order()))
	var seen_map := _map("hcm_seen")
	for p in HCM.parts():
		vb.add_child(UI.label(Loc.t("hcm_part_line") % [int(p["id"]), Loc.pick(p["name"])], 25, UI.RED))
		for c in HCM.part_cards(int(p["id"])):
			var cid := str(c["id"])
			var txt := "%s  %s" % [_short_year(c), Loc.pick(c["title"])]
			if seen_map.has(cid):
				txt += "  " + Loc.t("hcm_seen")
			vb.add_child(_btn(txt, func(): show_card(cid), 64))
	vb.add_child(UI.label(Loc.t("hcm_note"), 18, UI.INK_SOFT))
	_focus.call_deferred(first)


func _short_year(c: Dictionary) -> String:
	return str(int(c["year"]))


# ---- card ----------------------------------------------------------------------------------------

func _label_bbcode(label: String) -> String:
	var col := COL_TRUE if label == "true" else COL_DISPUTED
	return "[color=%s]%s[/color]" % [col, Loc.t("hcm_label_" + label)]


func show_card(id: String) -> void:
	var c := HCM.find(id)
	if c.is_empty():
		show_home()
		return
	_mark_seen(id)
	_hud.text = Loc.t("hcm_progress") % [seen_count(), HCM.count()]
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.pick(c["title"]), 30, UI.RED))
	vb.add_child(UI.rich(_label_bbcode(str(c["label"])), 21))
	vb.add_child(UI.label(Loc.t("hcm_year_line") % Loc.pick(c["year_label"]), 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hcm_place_line") % Loc.pick(c["place"]), 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hcm_name_line") % Loc.pick(c["name_used"]), 19, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("hcm_what_h"), 22, UI.INDIGO))
	_bi(vb, c["what"], 21, UI.INK)
	if c.has("quote"):
		vb.add_child(UI.label(Loc.t("hcm_quote_h"), 20, UI.GOLD_TEXT))
		_bi(vb, c["quote"], 20, UI.INK)
	vb.add_child(UI.label(Loc.t("hcm_why_h"), 22, UI.INDIGO))
	_bi(vb, c["why"], 21, UI.INK)
	if c.has("note"):
		vb.add_child(UI.label(Loc.t("hcm_note_h"), 20, UI.GOLD_TEXT))
		_bi(vb, c["note"], 19, UI.INK)
	vb.add_child(UI.label(Loc.t("hcm_sources") % "; ".join(PackedStringArray(c["sources"])), 16, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("hcm_note"), 16, UI.INK_SOFT))
	var idx := HCM.ids().find(id)
	var n := HCM.count()
	var focus_btn: Button = null
	if str(c.get("episode", "")) != "":
		var ep := str(c["episode"])
		focus_btn = _btn(Loc.t("hcm_see_ep"), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"}))
		vb.add_child(focus_btn)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	var pid: String = HCM.ids()[(idx - 1 + n) % n]
	var nid: String = HCM.ids()[(idx + 1) % n]
	nav.add_child(_btn(Loc.t("hcm_prev"), func(): show_card(pid)))
	nav.add_child(_btn(Loc.t("hcm_next"), func(): show_card(nid)))
	var back := _btn(Loc.t("hcm_to_list"), func(): show_home())
	vb.add_child(back)
	_focus.call_deferred(focus_btn if focus_btn else back)


# ---- quiz: Nam nao? O dau? -----------------------------------------------------------------------

func start_quiz() -> void:
	_seed += 1
	_quiz = HCM.make_quiz(_seed, HCM.QUIZ_LEN)
	_qi = 0
	_qscore = 0
	_answered = false
	_render_question("")


func _option_text(q: Dictionary, opt: Variant) -> String:
	if str(q["kind"]) == "year":
		return str(opt)
	return Loc.pick(HCM.find(str(opt))["place_short"])


func _render_question(feedback: String) -> void:
	_clear()
	var q: Dictionary = _quiz[_qi]
	var c := HCM.find(str(q["id"]))
	var vb := _scroll()
	_hud.text = Loc.t("hcm_q_score") % _qscore
	vb.add_child(UI.badge(Loc.t("hcm_q_num") % [_qi + 1, _quiz.size()]))
	var qt: Variant = c["qtitle"] if c.has("qtitle") else c["title"]
	vb.add_child(UI.heading(Loc.pick(qt), UI.T_H3, UI.INK))
	vb.add_child(UI.label(Loc.t("hcm_q_" + str(q["kind"])), 21, UI.INDIGO))
	var first_opt: Button = null
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	vb.add_child(grid)
	for i in (q["options"] as Array).size():
		var b := _btn(_option_text(q, q["options"][i]), func(): _answer(i))
		b.disabled = _answered
		grid.add_child(b)
		if first_opt == null:
			first_opt = b
	var focus_btn: Button = first_opt
	if feedback != "":
		vb.add_child(_verdict(_last_right, feedback))
	if _answered:
		vb.add_child(_btn(Loc.t("hcm_q_read"), func(): show_card(str(q["id"]))))
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t("hcm_q_finish") if last else Loc.t("hcm_q_next"), func(): _next_question()))
		vb.add_child(nb)
		focus_btn = nb
	if focus_btn:
		_focus.call_deferred(focus_btn)


## Tick or cross with its sentence.
func _verdict(good: bool, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var m := UI.mark("ok" if good else "bad")
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(m)
	var l := UI.heading(text, UI.T_H3, UI.GREEN if good else UI.RED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func _answer(i: int) -> void:
	if _answered:
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_last_right = HCM.quiz_correct(q, i)
	var fb := ""
	if _last_right:
		_qscore += 1
		Sfx.play("win")
		fb = Loc.t("hcm_q_ok")
	else:
		Sfx.play("lose")
		fb = Loc.t("hcm_q_no") % _option_text(q, q["options"][int(q["answer"])])
	_render_question(fb)
	if _last_right:
		Shell.bump(_hud)


func _next_question() -> void:
	_qi += 1
	_answered = false
	if _qi >= _quiz.size():
		_quiz_result()
	else:
		_render_question("")


func _quiz_result() -> void:
	var prev := int(Save.get_v("hcm_quiz_best", 0))
	var best := maxi(prev, _qscore)
	Save.set_v("hcm_quiz_best", best)
	Save.set_v("hcm_quiz_runs", int(Save.get_v("hcm_quiz_runs", 0)) + 1)
	Save.save()
	_clear()
	Shell.finish(_body, {"won": _qscore > 0, "head": Loc.t("hcm_q_title"), "score": _qscore, "score_fmt": "%%d / %d" % _quiz.size(),
		"best": Loc.t("hcm_q_best") % best if best > 0 else "", "new_best": _qscore > prev,
		"buttons": [[Loc.t("hcm_to_list"), show_home, "quiet"], [Loc.t("hcm_q_again"), start_quiz, "primary"]]})


# ---- ordering game -------------------------------------------------------------------------------

func start_order() -> void:
	_seed += 1
	_order = HCM.make_order(_seed, HCM.ORDER_LEN)
	_placed = 0
	_owrong = 0
	_render_order("")


func _render_order(feedback: String) -> void:
	_clear()
	var total: int = (_order["sorted"] as Array).size()
	_hud.text = Loc.t("hcm_o_progress") % [_placed, total]
	if _placed >= total:
		_order_done()
		return
	var vb := _scroll()
	vb.add_child(UI.heading(Loc.t("hcm_o_title")))
	vb.add_child(UI.label(Loc.t("hcm_o_intro"), 20, UI.INK))
	for k in _placed:
		var pc := HCM.find(str(_order["sorted"][k]))
		vb.add_child(UI.label(Loc.t("hcm_o_placed") % [str(int(pc["year"])), Loc.pick(pc["title"])], 19, UI.GREEN))
	if feedback != "":
		vb.add_child(_verdict(feedback == Loc.t("hcm_o_ok"), feedback))
	var focus_btn: Button = null
	for id in _order["ids"]:
		var cid := str(id)
		var done := (_order["sorted"] as Array).find(cid) < _placed
		if done:
			continue
		var b := _btn(Loc.pick(HCM.find(cid)["title"]), func(): _pick_order(cid), 64)
		vb.add_child(b)
		if focus_btn == null:
			focus_btn = b
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _pick_order(id: String) -> void:
	if _placed >= (_order["sorted"] as Array).size():
		return
	if HCM.order_ok(_order["sorted"], _placed, id):
		_placed += 1
		Sfx.play("win")
		_render_order(Loc.t("hcm_o_ok"))
		Shell.bump(_hud)
	else:
		_owrong += 1
		Sfx.play("lose")
		_render_order(Loc.t("hcm_o_no"))


func _order_done() -> void:
	var prev: int = int(Save.get_v("hcm_order_best", -1))
	var best := _owrong if prev < 0 else mini(prev, _owrong)
	Save.set_v("hcm_order_best", best)
	Save.set_v("hcm_order_runs", int(Save.get_v("hcm_order_runs", 0)) + 1)
	Save.save()
	var line: Array = []
	for id in _order["sorted"]:
		var c := HCM.find(str(id))
		line.append(Loc.t("hcm_o_placed") % [_short_year(c), Loc.pick(c["title"])])
	Shell.finish(_body, {"won": true, "head": Loc.t("hcm_o_done") % _owrong, "best": Loc.t("hcm_o_best") % best,
		"new_best": _owrong == 0 or (prev >= 0 and _owrong < prev), "learn_title": Loc.t("hcm_o_title"), "learn": line,
		"buttons": [[Loc.t("hcm_to_list"), show_home, "quiet"], [Loc.t("hcm_o_again"), start_order, "primary"]]})
