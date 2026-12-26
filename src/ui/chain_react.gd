extends Control
## "Vi sao... roi sao?": for each chain pick what came BEFORE the middle event and what came AFTER it, 3 options
## each, every wrong option explains itself. Logic: src/core/chain_react.gd. Data: src/data/chain_react.json
## (AI draft, needs teacher review). Static screens: nothing redraws or animates while idle.
## Progress (Save): chr_done {chain id: true when both steps were right}, chr_best (int), chr_runs (int).
## Args: back (scene to return to, default "explore"), id (practise that chain only), seed (int, tests), n (chains).

const CR := preload("res://src/core/chain_react.gd")
const Palette := preload("res://src/core/palette.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const LEARN_MAX := 3         ## chains missed in this session that the end card reads aloud again

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _session: Array = []
var _ri := 0
var _step := 0            ## 0 = "before", 1 = "after"
var _answered := false
var _picked := -1         ## position of the pressed option
var _before_ok := false
var _after_ok := false
var _score := 0
var _perfect := 0
var _missed: Array = []   ## chains with a wrong step in this session
var _score_lbl: Label
var _round_lbl: Label
var _step_lbl: Label


func _ready() -> void:
	var content := Shell.open(self, Loc.t("chr_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("chr_intro")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if CR.count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("chr_empty")]})
		return
	if args.has("id") and not CR.find(str(args["id"])).is_empty():
		start_one(str(args["id"]))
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


func _btn(text: String, cb: Callable, h: float = 64.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Text of a {vi, en} entry; with both languages on, the other language follows on a second line.
func _txt(d: Variant) -> String:
	var s := Loc.pick(d)
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != s:
			s += "\n" + o
	return s


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


# ---- progress ------------------------------------------------------------------------------------

func _done_map() -> Dictionary:
	var d: Variant = Save.get_v("chr_done", {})
	return d if d is Dictionary else {}


func done_count() -> int:
	var m := _done_map()
	var n := 0
	for id in CR.ids():
		if m.has(id):
			n += 1
	return n


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600
	list.add_child(UI.heading(Loc.t("chr_practice_h"), UI.T_H3))
	var done := _done_map()
	for c in CR.chains():
		var cid := str(c["id"])
		var t := Loc.pick(c["pivot"])
		var b := _btn(t + ("  " + Loc.t("chr_mark_ok") if done.has(cid) else ""), func(): start_one(cid), 60)
		if done.has(cid):
			UI.tone(b, "jade")
		list.add_child(b)
	var room := MarginContainer.new()   # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	var links := VBoxContainer.new()
	links.add_theme_constant_override("separation", UI.S1)
	links.add_child(UI.label(Loc.t("chr_progress") % [done_count(), CR.count()], UI.T_BODY, UI.INDIGO))
	links.add_child(UI.heading(Loc.t("chr_links_h"), UI.T_H3))
	for k in CR.LINKS:
		links.add_child(UI.label(Loc.t("chr_link_%s_note" % k), UI.T_CAPTION, UI.INK))
	var best := int(Save.get_v("chr_best", 0))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("chr_intro")]), "extra": room, "aside": links, "wide": true, "note": Loc.t("chr_note"),
		"best": Loc.t("chr_best") % best if best > 0 else "", "seal": "best" if done_count() >= CR.count() else "",
		"start_text": Loc.t("chr_btn_start") % mini(CR.SESSION_LEN, CR.count()), "start": start_session})


# ---- session -------------------------------------------------------------------------------------

func start_session() -> void:
	_seed += 1
	_begin(CR.make_session(_seed, int(args.get("n", CR.SESSION_LEN))))


func start_one(id: String) -> void:
	_seed += 1
	_begin(CR.make_single(id, _seed))


func _begin(session: Array) -> void:
	_session = session
	_ri = 0
	_score = 0
	_perfect = 0
	_missed.clear()
	_start_round()


func _start_round() -> void:
	_step = 0
	_answered = false
	_picked = -1
	_before_ok = false
	_after_ok = false
	_render()


func _slot_name() -> String:
	return CR.SLOTS[_step]


func _render() -> void:
	_clear()
	var r: Dictionary = _session[_ri]
	var c := CR.find(str(r["id"]))
	var slot := _slot_name()
	var sl: Dictionary = r[slot]
	var vb := _scroll()
	_score_lbl = Shell.stat(_body.get_parent(), "score", "coin")
	_score_lbl.text = Loc.t("chr_score") % _score
	_round_lbl = Shell.stat(_body.get_parent(), "round")
	_round_lbl.text = Loc.t("chr_round") % [_ri + 1, _session.size()]
	_step_lbl = Shell.stat(_body.get_parent(), "step")
	_step_lbl.text = Loc.t("chr_step") % (_step + 1)
	vb.add_child(UI.label(Loc.t("chr_pivot_h"), 22, UI.GOLD_TEXT))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	_bi(pv, c["pivot"], 26, UI.INK)
	vb.add_child(UI.card(pv, "gold"))
	vb.add_child(UI.label(Loc.t("chr_q_before") if _step == 0 else Loc.t("chr_q_after"), 23, UI.RED))
	var first: Button = null
	var order: Array = sl["order"]
	for pos in order.size():
		var o := CR.option(c, slot, int(order[pos]))
		var text := _txt(o)
		var is_right := int(order[pos]) == 0
		if _answered:
			text += "  " + (Loc.t("chr_mark_ok") if is_right else Loc.t("chr_mark_bad"))
		var b := _btn(text, func(): answer(pos), 84.0 if get_viewport_rect().size.x >= 1100.0 else 64.0)
		if _answered:
			b.disabled = true
			if is_right:
				_mark(b, "ok")
			elif pos == _picked:
				_mark(b, "bad")
		vb.add_child(b)
		if first == null:
			first = b
	var focus_btn: Button = first
	if _answered:
		_feedback(vb, c, sl)
		var last_step := _step == 1
		var last_round := _ri + 1 >= _session.size()
		var label := Loc.t("chr_next_step")
		if last_step:
			label = Loc.t("chr_finish") if last_round else Loc.t("chr_next_round")
		var nb := UI.primary(_btn(label, func(): next()))
		vb.add_child(nb)
		focus_btn = nb
	vb.add_child(UI.label(Loc.t("chr_note"), 16, UI.INK_SOFT))
	if focus_btn:
		_focus.call_deferred(focus_btn)


## The right option, or the wrong one that was picked: pale face with a green or red edge (the words say it too).
func _mark(b: Button, role: String) -> void:
	var ok := role == "ok"
	b.add_theme_stylebox_override("disabled", UI.box(Palette.pale(role, Color("d9e8c4") if ok else Color("f3cfc2")), Palette.pick(role, UI.GREEN if ok else UI.RED), UI.R_S, 3, 14))
	b.add_theme_color_override("font_disabled_color", UI.INK)


## What the pupil sees once a choice is locked: right or wrong (with the "wrong because" line), and after
## step 2 the whole chain read aloud with its linking words, the explanation and the sources.
func _feedback(vb: VBoxContainer, c: Dictionary, sl: Dictionary) -> void:
	var slot := _slot_name()
	var ok := _before_ok if _step == 0 else _after_ok
	var order: Array = sl["order"]
	if ok:
		vb.add_child(UI.label(Loc.t("chr_ok"), 24, Palette.color("ok")))
	else:
		vb.add_child(UI.label(Loc.t("chr_no"), 24, Palette.color("bad")))
		var picked := CR.option(c, slot, int(order[_picked]))
		vb.add_child(UI.label(Loc.t("chr_you_picked") % Loc.pick(picked), 20, UI.INK))
		vb.add_child(UI.label(Loc.t("chr_wrong_because") % Loc.pick(picked["why"]), 21, Palette.color("bad")))
		if Loc.bilingual:
			vb.add_child(UI.label(Loc.pick(picked["why"], Loc.other()), 17, UI.INK_SOFT))
		vb.add_child(UI.label(Loc.t("chr_right_is") % Loc.pick(CR.right(c, slot)), 20, Palette.color("ok")))
	if _step == 1:
		vb.add_child(UI.label(Loc.t("chr_sentence_h"), 22, UI.RED))
		vb.add_child(UI.label(sentence(c, "before"), 21, UI.INK))
		vb.add_child(UI.label(sentence(c, "after"), 21, UI.INK))
		vb.add_child(UI.label(Loc.t("chr_why_h"), 22, UI.RED))
		_bi(vb, c["explain"], 20, UI.INK)
		vb.add_child(UI.label("%s.  %s" % [Loc.t("chr_label_" + str(c["label"])), Loc.t("chr_conf") % Loc.t("chr_conf_" + str(c.get("confidence", "medium")))], 18, UI.GOLD_TEXT))
		vb.add_child(UI.label(Loc.t("chr_sources") % sources_text(c), 15, UI.INK_SOFT))


## "<cause> helped lead to <pivot>" or "<pivot> and then came <result>", worded from the link kind of the data.
func sentence(c: Dictionary, slot: String) -> String:
	var r := CR.right(c, slot)
	var link := Loc.t("chr_link_" + CR.link_of(c, slot))
	var ev := Loc.pick(r)
	var pv := Loc.pick(c["pivot"])
	if slot == "before":
		return "%s  [%s]  %s" % [ev, link, pv]
	return "%s  [%s]  %s" % [pv, link, ev]


func sources_text(c: Dictionary) -> String:
	var out: Array = []
	for s in c["sources"]:
		out.append("%s: %s" % [str(s["doc"]), str(s["ref"])])
	return "; ".join(PackedStringArray(out))


func answer(pos: int) -> void:
	if _answered or _session.is_empty():
		return
	var r: Dictionary = _session[_ri]
	var order: Array = r[_slot_name()]["order"]
	if pos < 0 or pos >= order.size():
		return
	_answered = true
	_picked = pos
	var ok := int(order[pos]) == 0
	if _step == 0:
		_before_ok = ok
	else:
		_after_ok = ok
	_score += 1 if ok else 0
	Sfx.play("win" if ok else "lose")
	_render()
	if ok:
		Shell.bump(_score_lbl)


func next() -> void:
	if not _answered:
		return
	if _step == 0:
		_step = 1
		_answered = false
		_picked = -1
		_render()
		return
	if _before_ok and _after_ok:
		_perfect += 1
		var done := _done_map()
		done[str(_session[_ri]["id"])] = true
		Save.set_v("chr_done", done)
	else:
		_missed.append(CR.find(str(_session[_ri]["id"])))
	_ri += 1
	if _ri >= _session.size():
		_result()
	else:
		_start_round()


func _result() -> void:
	var before := int(Save.get_v("chr_best", 0))
	var best := maxi(before, _score)
	Save.set_v("chr_best", best)
	Save.set_v("chr_runs", int(Save.get_v("chr_runs", 0)) + 1)
	Save.save()
	_clear()
	var most := CR.session_max(_session.size())
	var learn: Array = []
	for c: Dictionary in _missed.slice(0, LEARN_MAX):
		learn.append("%s\n%s\n%s" % [sentence(c, "before"), sentence(c, "after"), Loc.t("chr_label_" + str(c["label"]))])
	Shell.finish(_body, {"won": _score * 2 >= most, "head": Loc.t("chr_title"), "score": _score, "new_best": _score > before,
		"best": Loc.t("chr_best") % best, "stats": [Loc.t("chr_result") % [_score, most, _perfect, _session.size()]], "learn": learn,
		"buttons": [[Loc.t("chr_to_home"), show_home, "quiet"], [Loc.t("chr_again"), start_session, "primary", "Again"]]})
