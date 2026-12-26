extends Control
## "Nhan - Qua" (cause and effect). History thinking, not memorising: put the events of a chain back in
## order of cause and effect. Three kinds of round (logic in src/core/cause_effect.gd):
##   link     tap a cause, then the effect it led to (also works effect first)
##   missing  one link of the chain is hidden; choose it among 3
##   why      "why did it fail / succeed?": choose the right reason among 3
## After every round a "why it matters" card appears with the label true / historians debate and the
## source episodes. Keys 1-3 choose an answer, Enter or Space goes on. Progress: Save keys ce_done
## ({chain id: true when solved without a mistake}), ce_why ({question id: true}), ce_runs (int).
## Args: back (scene to return to, default "explore"), mode ("chain" | "why" | "" = home), seed (int, tests), n (rounds).

const CE := preload("res://src/core/cause_effect.gd")
const Pal := preload("res://src/core/palette.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var mode := ""
var rounds: Array = []
var idx := 0
var clean := 0               # rounds solved without a mistake
var mistakes := 0            # mistakes in the current round
var total_mistakes := 0
var answered := false
var finished := false
var _page: VBoxContainer       # holds a shell card, or the scroller of the round
var _body: VBoxContainer
var _next_btn: Button
var _opts: Array[Button] = []
var _c_btns: Dictionary = {}   # event idx -> cause button
var _e_btns: Dictionary = {}   # event idx -> effect button
var _sel := {}                 # {"side": "c" | "e", "idx": int}
var _matched := 0
var _status: Label
var _round_lbl: Label
var _miss_lbl: Label


func _ready() -> void:
	Sfx.music("story")
	_page = Shell.open(self, Loc.t("ce_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("ce_intro"), Loc.t("ce_link_help"), Loc.t("ce_missing_help"), Loc.t("ce_why_help")])})
	var m := str(args.get("mode", ""))
	if m == "chain":
		start_chain(int(args.get("seed", Time.get_ticks_usec())), int(args.get("n", 6)))
	elif m == "why":
		start_why(int(args.get("seed", Time.get_ticks_usec())), int(args.get("n", 6)))
	else:
		_show_home()


## Empties the page. A shell card goes straight into `_page`; a round is written into `_body`, see _open_round().
func _clear() -> void:
	_opts.clear()
	_c_btns.clear()
	_e_btns.clear()
	_sel = {}
	_next_btn = null
	_status = null
	_body = null
	for ch in _page.get_children():
		_page.remove_child(ch)
		ch.queue_free()


func _open_round() -> void:
	_clear()
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	_page.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UI.S3)
	sc.add_child(_body)
	_round_lbl = Shell.stat(_page, "round")
	_miss_lbl = Shell.stat(_page, "miss")
	_tally()


func _tally() -> void:
	_round_lbl.text = Loc.t("ce_round") % [idx + 1, rounds.size()]
	_miss_lbl.text = Loc.t("ce_mistakes") % (total_mistakes + (0 if answered else mistakes))


func _done_map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _mark(key: String, id: String) -> void:
	var d: Dictionary = _done_map(key).duplicate()
	d[id] = true
	Save.set_v(key, d)


func _text_btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 80 if get_viewport_rect().size.x >= 1100.0 else 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = ""
	finished = false
	var nc := CE.chains().size()
	var nw := CE.reasons().size()
	if nc == 0:
		Shell.intro(_page, {"steps": [Loc.t("ce_empty")]})
		return
	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S3)
	var b1 := UI.primary(_text_btn(Loc.t("ce_start_chain"), func(): start_chain(Time.get_ticks_usec(), 6)))
	modes.add_child(b1)
	modes.add_child(_text_btn(Loc.t("ce_start_why"), func(): start_why(Time.get_ticks_usec(), 6)))
	var chains := _done_map("ce_done").size()
	var whys := _done_map("ce_why").size()
	Shell.intro(_page, {"steps": Shell.steps([Loc.t("ce_intro")]), "extra": modes, "note": Loc.t("ce_note"),
		"best": Loc.t("ce_progress") % [chains, nc, whys, nw] if chains + whys > 0 else "",
		"seal": "best" if chains >= nc and whys >= nw else ""})
	b1.grab_focus()


# ---- sessions ------------------------------------------------------------------------------------

## Start a chain session (link and missing-link rounds).
func start_chain(seed_value: int, n: int = 6) -> void:
	mode = "chain"
	rounds = CE.session(seed_value, n, _done_map("ce_done"))
	_begin()


## Start a "why did it fail / succeed?" session.
func start_why(seed_value: int, n: int = 6) -> void:
	mode = "why"
	rounds = CE.why_session(seed_value, n, _done_map("ce_why"))
	_begin()


func _begin() -> void:
	idx = 0
	clean = 0
	total_mistakes = 0
	finished = false
	answered = false
	if rounds.is_empty():
		_clear()
		Shell.intro(_page, {"steps": [Loc.t("ce_empty")]})
		return
	_show_round()


func _show_round() -> void:
	answered = false
	mistakes = 0
	_matched = 0
	var r: Dictionary = rounds[idx]
	_open_round()
	match str(r["type"]):
		"link": _build_link(r)
		"missing": _build_missing(r)
		"why": _build_why(r)


# ---- link round ----------------------------------------------------------------------------------

func _build_link(r: Dictionary) -> void:
	var ev: Array = r["chain"]["events"]
	_body.add_child(UI.label(Loc.t("ce_link_help"), 20, UI.INK_SOFT))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)
	left.add_child(UI.label(Loc.t("ce_cause"), 22, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	right.add_child(UI.label(Loc.t("ce_effect"), 22, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	for i in r["causes"]:
		var ci: int = i
		var b := _text_btn(Loc.pick(ev[ci]), func(): pick("c", ci))
		left.add_child(b)
		_c_btns[ci] = b
	for i in r["effects"]:
		var ei: int = i
		var b := _text_btn(Loc.pick(ev[ei]), func(): pick("e", ei))
		right.add_child(b)
		_e_btns[ei] = b
	_status = UI.label(Loc.t("ce_pick_first"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(_status)
	if not _c_btns.is_empty():
		(_c_btns[r["causes"][0]] as Button).grab_focus()


## Player taps a card. side "c" = a cause card (event idx), "e" = an effect card. Returns true when this
## tap completed a correct pair, false otherwise (selection only, wrong pair, or ignored).
func pick(side: String, i: int) -> bool:
	if answered or finished or mode != "chain" or rounds.is_empty() or str(rounds[idx]["type"]) != "link":
		return false
	var btn: Button = _c_btns.get(i) if side == "c" else _e_btns.get(i)
	if btn == null or btn.disabled:
		return false
	if _sel.is_empty() or _sel["side"] == side:
		_clear_sel()
		_sel = {"side": side, "idx": i}
		UI.selected(btn)
		_status.text = Loc.t("ce_pick_effect") if side == "c" else Loc.t("ce_pick_cause")
		return false
	var ci: int = int(_sel["idx"]) if side == "e" else i
	var ei: int = i if side == "e" else int(_sel["idx"])
	_clear_sel()
	if CE.is_pair(ci, ei):
		for b: Button in [_c_btns[ci], _e_btns[ei]]:
			_settle(b, "ok")
		_matched += 1
		Sfx.play("good")
		_status.text = Loc.t("ce_pair_ok")
		if _matched >= (rounds[idx]["causes"] as Array).size():
			_round_done()
		return true
	mistakes += 1
	_tally()
	Shell.bump(_miss_lbl)
	Sfx.play("bad")
	_status.text = Loc.t("ce_pair_no")
	return false


## A decided card keeps its answer on its face: tick or cross, with a green or red edge.
func _settle(b: Button, role: String) -> void:
	b.disabled = true
	if role == "":
		return
	var ok := role == "ok"
	b.text = ("✔  " if ok else "✘  ") + b.text
	b.add_theme_stylebox_override("disabled", UI.box(Pal.pale(role, Color("d9e8c4") if ok else Color("f3cfc2")), Pal.pick(role, UI.GREEN if ok else UI.RED), UI.R_S, 3, 14))
	b.add_theme_color_override("font_disabled_color", UI.INK)


func _clear_sel() -> void:
	for b: Variant in _c_btns.values() + _e_btns.values():
		if is_instance_valid(b) and not (b as Button).disabled:
			UI.selected(b, false)
	_sel = {}


# ---- missing-link round --------------------------------------------------------------------------

func _build_missing(r: Dictionary) -> void:
	var ev: Array = r["chain"]["events"]
	_body.add_child(UI.label(Loc.t("ce_missing_help"), 20, UI.INK_SOFT))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	for i in ev.size():
		var txt := Loc.t("ce_hole") if i == int(r["hole"]) else Loc.pick(ev[i])
		var col := UI.RED if i == int(r["hole"]) else UI.INK
		vb.add_child(UI.label("%d. %s" % [i + 1, txt], 21, col))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	_add_options(r["options"])


func _add_options(options: Array) -> void:
	for i in options.size():
		var o: Dictionary = options[i]
		var b := _text_btn("%d. %s" % [i + 1, Loc.pick(o["text"])], func(): choose(i))
		_body.add_child(b)
		_opts.append(b)
	if not _opts.is_empty():
		_opts[0].grab_focus()


## Player picks option n (0-2) of a "missing" or "why" round. Returns true when correct.
func choose(n: int) -> bool:
	if answered or finished or rounds.is_empty():
		return false
	var r: Dictionary = rounds[idx]
	if not ["missing", "why"].has(str(r["type"])):
		return false
	var opts: Array = r["options"]
	if n < 0 or n >= opts.size():
		return false
	var ok: bool = opts[n]["ok"]
	if not ok:
		mistakes += 1
	Sfx.play("good" if ok else "bad")
	for i in _opts.size():
		_settle(_opts[i], "ok" if opts[i]["ok"] else ("bad" if i == n else ""))
	_round_done()
	return ok


# ---- why round -----------------------------------------------------------------------------------

func _build_why(r: Dictionary) -> void:
	var rs: Dictionary = r["reason"]
	var badge := Loc.t("ce_outcome_" + str(rs["outcome"]))
	_body.add_child(UI.label(badge, 20, UI.GOLD_TEXT))
	var t := UI.label(Loc.pick(rs["event"]), 30, UI.RED)
	_body.add_child(t)
	if Loc.bilingual:
		_body.add_child(UI.label(Loc.pick(rs["event"], Loc.other()), 19, UI.INK_SOFT))
	_body.add_child(UI.label(Loc.t("ce_why_help"), 20, UI.INK_SOFT))
	_add_options(r["options"])


# ---- feedback ------------------------------------------------------------------------------------

func _label_badge(label: String) -> String:
	if label == "disputed":
		return "[color=#a8761a]● " + Loc.t("ce_label_disputed") + "[/color]"
	return UI.kind_badge("true")


func _source_names(ids: Array) -> String:
	var names: Array = []
	for sid in ids:
		var nm := str(sid)
		for ep in Data.episodes:
			if str(ep.get("id", "")) == str(sid):
				nm = Loc.pick(ep.get("title", nm))
		names.append(nm)
	return ", ".join(names)


## A round is solved (all pairs matched / an option chosen): record progress and show the why card.
func _round_done() -> void:
	answered = true
	var r: Dictionary = rounds[idx]
	var ok := mistakes == 0
	if ok:
		clean += 1
	total_mistakes += mistakes
	if str(r["type"]) == "why":
		if ok:
			_mark("ce_why", str(r["reason"]["id"]))
	elif ok:
		_mark("ce_done", str(r["chain"]["id"]))
	_show_card(r, ok)


func _show_card(r: Dictionary, ok: bool) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or finished or idx >= rounds.size() or rounds[idx] != r:
		return
	_open_round()
	var src: Dictionary = r["reason"] if str(r["type"]) == "why" else r["chain"]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("ce_right") if ok else Loc.t("ce_wrong"), 28, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if str(r["type"]) == "why":
		vb.add_child(UI.label(Loc.t("ce_answer") % Loc.pick(src["right"]), 21, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("ce_order_title"), 20, UI.INDIGO))
		var evs: Array = src["events"]
		for i in evs.size():
			vb.add_child(UI.label("%d. %s" % [i + 1, Loc.pick(evs[i])], 20, UI.INK))
	vb.add_child(UI.label(Loc.t("ce_card_title"), 22, UI.INDIGO))
	vb.add_child(UI.rich(_label_badge(str(src["label"])), 20))
	vb.add_child(UI.label(Loc.pick(src["why"]), 21, UI.INK))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(src["why"], Loc.other()), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("ce_sources") % _source_names(src["sources"]), 17, UI.INK_SOFT))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var last := idx >= rounds.size() - 1
	_next_btn = UI.primary(UI.button(Loc.t("ce_finish") if last else Loc.t("ce_next"), advance, Vector2(300, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_next_btn)
	_next_btn.grab_focus()


## Next round, or the results after the last one. Ignored before the round is solved.
func advance() -> void:
	if not answered or finished:
		return
	idx += 1
	if idx >= rounds.size():
		_show_results()
	else:
		_show_round()


func _show_results() -> void:
	finished = true
	answered = false
	Save.set_v("ce_runs", int(Save.get_v("ce_runs", 0)) + 1)
	Save.save()
	_clear()
	var won := clean * 2 >= rounds.size()
	var all := clean == rounds.size()
	Sfx.play("win" if won else "lose")
	Shell.finish(_page, {"won": won, "head": Loc.t("ce_done") % [clean, rounds.size()], "stars": clean, "stars_total": rounds.size(),
		"stats": [Loc.t("ce_all_clean") if all else Loc.t("ce_some_missed")], "learn": [Loc.t("ce_closing")],
		"buttons": [[Loc.t("ce_home"), _show_home, "quiet"], [Loc.t("ce_again"), _restart, "primary", "Again"]]})


func _restart() -> void:
	if mode == "why":
		start_why(Time.get_ticks_usec(), rounds.size())
	else:
		start_chain(Time.get_ticks_usec(), rounds.size())


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if not answered and not finished and not _opts.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_3:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_3:
			n = k - KEY_KP_1
		if n >= 0:
			choose(n)
			get_viewport().set_input_as_handled()
	elif answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()
