extends Control
## "So sanh ba cuoc cai cach": Ho Quy Ly, Le Thanh Tong, Minh Mang side by side. Comparison table (one axis per
## page, three columns), a "Which reform?" quiz, a timeline sorting game and attributed historians' views.
## Logic: src/core/reforms_compare.gd. Data: src/data/reforms_compare.json (AI draft, needs teacher review).
## Static screens, no per-frame work.
## Progress (Save): rf_axes_seen {axis id: true}, rf_views_seen {view id: true}, rf_quiz_best (int), rf_quiz_runs,
##   rf_order_best (fewest mistakes, -1 none), rf_order_runs.
## Args: back (scene to return to, default "explore"), mode ("table" / "quiz" / "order" / "views"),
##       axis (int, first axis page), seed (int, fixed rounds for tests).

const RC := preload("res://src/core/reforms_compare.gd")

const COLS := {"hq": "#7a3b6b", "lt": "#2b3a67", "mm": "#3f6b3a"}
const COL_TRUE := "#3f6b3a"
const COL_DISPUTED := "#a8761a"

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _axis := 0
var _who := "hq"
# quiz state
var _quiz: Array = []
var _qi := 0
var _qscore := 0
var _answered := false
var _last_right := false
# order state
var _round: Dictionary = {}
var _remaining: Array = []
var _placed: Array = []
var _mistakes := 0
var _ofeed := ""


func _ready() -> void:
	var content := UI.page(self, Loc.t("rf_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if RC.axis_count() == 0:
		_body.add_child(UI.label(Loc.t("rf_empty"), 24, UI.RED))
		return
	match str(args.get("mode", "")):
		"table": show_table(int(args.get("axis", 0)))
		"quiz": start_quiz()
		"order": start_order()
		"views": show_views(str(args.get("who", "hq")))
		_: show_home()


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


func _bi(vb: Container, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 14), Color(UI.INK, 0.65)))


func _label_bbcode(label: String) -> String:
	var col := COL_DISPUTED if label == "disputed" else COL_TRUE
	return "[color=%s]%s[/color]" % [col, Loc.t("rf_label_" + label)]


func _rname(id: String) -> String:
	return Loc.pick(RC.reformer(id).get("name", {}))


# ---- progress ------------------------------------------------------------------------------------

func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _count_seen(key: String, ids: Array) -> int:
	var m := _map(key)
	var n := 0
	for id in ids:
		if m.has(str(id)):
			n += 1
	return n


func axes_seen() -> int:
	return _count_seen("rf_axes_seen", RC.axis_ids())


func views_seen() -> int:
	var ids: Array = []
	for v in RC.all_views():
		ids.append(str(v["id"]))
	return _count_seen("rf_views_seen", ids)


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
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rf_intro"), 22, UI.INK))
	var views_total := RC.all_views().size()
	vb.add_child(UI.label(Loc.t("rf_progress") % [axes_seen(), RC.axis_count(), views_seen(), views_total], 21, UI.INDIGO))
	var lvl := RC.badge_level(axes_seen(), RC.axis_count(), views_seen(), views_total)
	vb.add_child(UI.label(Loc.t("rf_badge_line") % Loc.t("rf_badge_%d" % lvl), 20, UI.GOLD_TEXT))
	var ob := int(Save.get_v("rf_order_best", -1))
	vb.add_child(UI.label(Loc.t("rf_best_line") % [int(Save.get_v("rf_quiz_best", 0)), (str(ob) if ob >= 0 else Loc.t("rf_none"))], 19, UI.INK))
	for r in RC.reformers():
		vb.add_child(UI.label("%s  (%s)" % [Loc.pick(r["name"]), Loc.pick(r["years"])], 22, Color(COLS.get(str(r["id"]), "#000000"))))
	var first: Button = _btn(Loc.t("rf_btn_table"), func(): show_table(0))
	vb.add_child(first)
	vb.add_child(_btn(Loc.t("rf_btn_quiz"), func(): start_quiz()))
	vb.add_child(_btn(Loc.t("rf_btn_order"), func(): start_order()))
	vb.add_child(_btn(Loc.t("rf_btn_views"), func(): show_views("hq")))
	vb.add_child(UI.label(Loc.t("rf_note"), 18, Color(UI.INK, 0.7)))
	_focus.call_deferred(first)


# ---- comparison table: one axis per page, three columns -----------------------------------------

func show_table(axis_i: int) -> void:
	_axis = clampi(axis_i, 0, RC.axis_count() - 1)
	var ax := RC.axis(_axis)
	_mark("rf_axes_seen", str(ax["id"]))
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rf_t_axis") % [_axis + 1, RC.axis_count(), Loc.pick(ax["name"])], 26, UI.RED))
	var wide := get_viewport_rect().size.x >= 640.0
	var holder: Container = HBoxContainer.new() if wide else VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_theme_constant_override("separation", 10)
	vb.add_child(holder)
	for r in RC.reformers():
		var rid := str(r["id"])
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		col.add_theme_constant_override("separation", 6)
		holder.add_child(col)
		col.add_child(UI.label(Loc.pick(r["name"]), 24, Color(COLS.get(rid, "#000000"))))
		var cl := RC.cell(rid, str(ax["id"]))
		if cl.is_empty():
			continue
		col.add_child(UI.rich(_label_bbcode(str(cl["label"])), 18))
		col.add_child(UI.label(Loc.t("rf_t_when") % Loc.pick(cl["year"]), 17, UI.INDIGO))
		_bi(col, cl["text"], 19, UI.INK)
		if cl.has("note"):
			col.add_child(UI.label(Loc.t("rf_t_note") + " " + Loc.pick(cl["note"]), 16, UI.GOLD_TEXT))
		col.add_child(UI.label(Loc.t("rf_t_sources") % "; ".join(PackedStringArray(cl["sources"])), 14, Color(UI.INK, 0.7)))
	var jump := Loc.t("rf_t_jump")
	vb.add_child(UI.label(jump, 18, Color(UI.INK, 0.8)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	var cur: Button = null
	for i in RC.axis_count():
		var idx := i
		var b := UI.button(str(i + 1), func(): show_table(idx), Vector2(56, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = i == _axis
		row.add_child(b)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	var prev := _btn(Loc.t("rf_t_prev"), func(): show_table(_axis - 1), 56)
	prev.disabled = _axis == 0
	nav.add_child(prev)
	var nxt := UI.primary(_btn(Loc.t("rf_t_next"), func(): show_table(_axis + 1), 56))
	nxt.disabled = _axis >= RC.axis_count() - 1
	nav.add_child(nxt)
	vb.add_child(UI.label(Loc.t("rf_note"), 16, Color(UI.INK, 0.7)))
	var home := _btn(Loc.t("rf_to_home"), func(): show_home(), 56)
	vb.add_child(home)
	cur = nxt if not nxt.disabled else (prev if not prev.disabled else home)
	_focus.call_deferred(cur)


# ---- quiz: Cai cach nao? ------------------------------------------------------------------------

func start_quiz() -> void:
	_seed += 1
	_quiz = RC.make_quiz(_seed, RC.QUIZ_LEN)
	_qi = 0
	_qscore = 0
	_answered = false
	_render_question("")


func _render_question(feedback: String) -> void:
	_clear()
	var q: Dictionary = _quiz[_qi]
	var cl := RC.cell_by_id(str(q["id"]))
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rf_q_title"), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("rf_q_num") % [_qi + 1, _quiz.size()], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("rf_q_score") % _qscore, 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("rf_q_intro"), 20, Color(UI.INK, 0.8)))
	_bi(vb, cl["text"], 22, UI.INK)
	var first_opt: Button = null
	for i in (q["options"] as Array).size():
		var oid := str(q["options"][i])
		var b := _btn(_rname(oid), func(): _answer(i))
		b.disabled = _answered
		vb.add_child(b)
		if first_opt == null:
			first_opt = b
	var focus_btn: Button = first_opt
	if feedback != "":
		vb.add_child(UI.label(feedback, 22, UI.GREEN if _last_right else UI.RED))
		vb.add_child(UI.label(Loc.t("rf_q_axis") % [Loc.pick(_axis_of(str(cl["axis"]))), Loc.pick(cl["year"])], 18, UI.INDIGO))
		if cl.has("note"):
			vb.add_child(UI.label(Loc.t("rf_t_note") + " " + Loc.pick(cl["note"]), 16, UI.GOLD_TEXT))
	if _answered:
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t("rf_q_finish") if last else Loc.t("rf_q_next"), func(): _next_question()))
		vb.add_child(nb)
		focus_btn = nb
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _axis_of(id: String) -> Dictionary:
	for a in RC.axes():
		if str(a["id"]) == id:
			return a["name"]
	return {}


func _answer(i: int) -> void:
	if _answered:
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_last_right = i == int(q["answer"])
	var fb := ""
	if _last_right:
		_qscore += 1
		Sfx.play("win")
		fb = Loc.t("rf_q_ok")
	else:
		Sfx.play("lose")
		fb = Loc.t("rf_q_no") % _rname(str(q["options"][int(q["answer"])]))
	_render_question(fb)


func _next_question() -> void:
	_qi += 1
	_answered = false
	if _qi >= _quiz.size():
		_quiz_result()
	else:
		_render_question("")


func _quiz_result() -> void:
	var best := maxi(int(Save.get_v("rf_quiz_best", 0)), _qscore)
	Save.set_v("rf_quiz_best", best)
	Save.set_v("rf_quiz_runs", int(Save.get_v("rf_quiz_runs", 0)) + 1)
	Save.save()
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rf_q_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("rf_q_result") % [_qscore, _quiz.size()], 26, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("rf_q_best") % best, 21, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var again := UI.primary(_btn(Loc.t("rf_q_again"), func(): start_quiz()))
	vb.add_child(again)
	vb.add_child(_btn(Loc.t("rf_to_home"), func(): show_home()))
	_focus.call_deferred(again)


# ---- timeline game ------------------------------------------------------------------------------

func start_order() -> void:
	_seed += 1
	_round = RC.make_order(_seed, RC.ORDER_LEN)
	_remaining = (_round["ids"] as Array).duplicate()
	_placed = []
	_mistakes = 0
	_ofeed = ""
	_render_order()


func _render_order() -> void:
	_clear()
	var total: int = (_round["ids"] as Array).size()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rf_o_title"), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("rf_o_intro"), 20, UI.INK))
	vb.add_child(UI.label(Loc.t("rf_o_progress") % [_placed.size(), total, _mistakes], 20, UI.INDIGO))
	if _ofeed != "":
		vb.add_child(UI.label(_ofeed, 21, UI.GREEN if _ofeed == Loc.t("rf_o_ok") else UI.RED))
	if not _placed.is_empty():
		vb.add_child(UI.label(Loc.t("rf_o_placed"), 21, UI.INDIGO))
		for id in _placed:
			var ev := RC.event(str(id))
			vb.add_child(UI.label("%s: %s (%s)" % [Loc.pick(ev["year"]), Loc.pick(_ev_text(ev)), _rname(str(ev["who"]))], 19, UI.INK))
	if _remaining.is_empty():
		_order_done(vb)
		return
	vb.add_child(UI.label(Loc.t("rf_o_left"), 21, UI.INDIGO))
	var focus_btn: Button = null
	for id in _remaining:
		var eid := str(id)
		var b := _btn(Loc.pick(_ev_text(RC.event(eid))), func(): _pick_event(eid), 64)
		vb.add_child(b)
		if focus_btn == null:
			focus_btn = b
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _ev_text(ev: Dictionary) -> Dictionary:
	return {"vi": ev["vi"], "en": ev["en"]}


func _pick_event(id: String) -> void:
	if not _remaining.has(id):
		return
	if RC.order_ok(id, _remaining):
		_remaining.erase(id)
		_placed.append(id)
		_ofeed = Loc.t("rf_o_ok")
		Sfx.play("win")
	else:
		_mistakes += 1
		_ofeed = Loc.t("rf_o_no")
		Sfx.play("lose")
	_render_order()


func _order_done(vb: VBoxContainer) -> void:
	var prev := int(Save.get_v("rf_order_best", -1))
	var best := _mistakes if prev < 0 else mini(prev, _mistakes)
	Save.set_v("rf_order_best", best)
	Save.set_v("rf_order_runs", int(Save.get_v("rf_order_runs", 0)) + 1)
	Save.save()
	vb.add_child(UI.label(Loc.t("rf_o_done") % _mistakes, 26, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("rf_o_best") % best, 21, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var again := UI.primary(_btn(Loc.t("rf_o_again"), func(): start_order()))
	vb.add_child(again)
	vb.add_child(_btn(Loc.t("rf_to_home"), func(): show_home()))
	_focus.call_deferred(again)


# ---- historians' views ---------------------------------------------------------------------------

func show_views(who: String) -> void:
	if RC.reformer(who).is_empty():
		who = "hq"
	_who = who
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rf_v_title"), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("rf_v_note"), 18, Color(UI.INK, 0.8)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var cur: Button = null
	for r in RC.reformers():
		var rid := str(r["id"])
		var b := _btn(Loc.pick(r["name"]), func(): show_views(rid), 56)
		b.disabled = rid == _who
		row.add_child(b)
	for v in RC.views(_who):
		_mark("rf_views_seen", str(v["id"]))
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 3)
		vb.add_child(card)
		card.add_child(UI.label(Loc.t("rf_v_by") % [str(v["by"]), str(v["work"])], 19, Color(COLS.get(_who, "#000000"))))
		_bi(card, {"vi": v["vi"], "en": v["en"]}, 20, UI.INK)
		card.add_child(UI.label(Loc.t("rf_v_src") % "; ".join(PackedStringArray(v["src"])), 14, Color(UI.INK, 0.7)))
	var r := RC.reformer(_who)
	var see: Button = null
	if str(r.get("episode", "")) != "":
		var ep := str(r["episode"])
		see = _btn(Loc.t("rf_t_ep") % Loc.pick(r["name"]), func(): Fx.goto("story", {"episode": ep, "beats": "intro", "then": "watch"}), 56)
		vb.add_child(see)
	vb.add_child(UI.label(Loc.t("rf_note"), 16, Color(UI.INK, 0.7)))
	var home := _btn(Loc.t("rf_to_home"), func(): show_home(), 56)
	vb.add_child(home)
	for ch in row.get_children():
		if ch is Button and not (ch as Button).disabled:
			cur = ch
			break
	_focus.call_deferred(cur if cur else home)
