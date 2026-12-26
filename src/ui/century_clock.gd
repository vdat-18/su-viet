extends Control
## "Dong ho the ky" (century clock): three round types on a Roman-numeral century bar (CE row on top, BCE row below, counted back):
## which century, how many years ago / between, and under or over 100 years apart.
## Logic: src/core/century_clock.gd. Dates: src/data/guess_year.json + today.json (read only). Draft, needs teacher review.
## Static screens: the bar is rebuilt only when a cell is chosen. No penalty, no timer.
## Progress (Save): tky_best {type or type + "_legend": best score}, tky_runs (int).
## Args: back (scene to return to, default "menu"), mode ("century" / "ago" / "span"), seed (int, fixed round for tests),
##       legend (bool, adds the disputed dates), now (int, the "years ago" target year; default the system year).

const CC := preload("res://src/core/century_clock.gd")
const PAL := preload("res://src/core/palette.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _legend := false
var _type := "century"
var _round: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _picked: Variant = null    ## century cell key "n|bce" or option / group index
var _last_right := false
var _now := CC.NOW
var _score_lbl: Label
var _q_lbl: Label
var _fb: Label = null          ## feedback line of the answered question


## A wrong device clock must not skew the "years ago" questions: clamp to [2025, 2100].
static func sane_year(y: int) -> int:
	return clampi(y, 2025, 2100)


func _ready() -> void:
	var content := Shell.open(self, Loc.t("tky_title"), str(args.get("back", "menu")), {
		"help": Shell.steps([Loc.t("tky_intro"), Loc.t("tky_rules"), Loc.t("tky_trap")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_legend = bool(args.get("legend", false))
	_now = int(args.get("now", sane_year(int(Time.get_date_dict_from_system()["year"]))))
	if not CC.playable(false):
		Shell.intro(_body, {"steps": [Loc.t("tky_empty")]})
		return
	var m := str(args.get("mode", ""))
	if CC.TYPES.has(m):
		start(m)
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
	sc.follow_focus = true   # the deferred focus on the Next button must scroll it into view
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


func _tint(b: Button, role: String) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = PAL.color(role)
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(2)
		sb.border_color = PAL.INK
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, PAL.symbol_color(role))   # dark text on the yellow warn colour


# ---- text helpers -----------------------------------------------------------------------------------

func _ystr(y: int) -> String:
	return Loc.t("tky_y_bce") % absi(y) if y < 0 else Loc.t("tky_y_ce") % y


func _cent(n: int, bce: bool) -> String:
	return (Loc.t("tky_cent_bce") if bce else Loc.t("tky_cent_ce")) % CC.roman(n)


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


# ---- progress ---------------------------------------------------------------------------------------

func _key() -> String:
	return _type + ("_legend" if _legend else "")


func best_score() -> int:
	var d: Variant = Save.get_v("tky_best", {})
	if d is Dictionary:
		return int((d as Dictionary).get(_key(), 0))
	return 0


func _save_result() -> int:
	var d: Variant = Save.get_v("tky_best", {})
	var m: Dictionary = d if d is Dictionary else {}
	var best := maxi(int(m.get(_key(), 0)), _score)
	m[_key()] = best
	Save.set_v("tky_best", m)
	Save.set_v("tky_runs", int(Save.get_v("tky_runs", 0)) + 1)
	Save.save()
	return best


# ---- home -------------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S2)
	modes.custom_minimum_size.x = 600
	var first: Button = null
	for t in CC.TYPES:
		var tt: String = t
		var b := _btn(Loc.t("tky_h_" + tt), func(): start(tt))
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H3))
		if first == null:
			first = UI.primary(b)
		modes.add_child(b)
		modes.add_child(UI.label(Loc.t("tky_d_" + tt), UI.T_CAPTION, UI.INK_SOFT))
	var lg := UI.selected(_btn(Loc.t("tky_legend_on") if _legend else Loc.t("tky_legend_off"), func(): _toggle_legend(), 56), _legend)
	lg.name = "Legend"
	modes.add_child(lg)
	modes.add_child(UI.label(Loc.t("tky_legend_note"), UI.T_CAPTION, UI.INK_SOFT))
	if not _legend:
		modes.add_child(UI.label(Loc.t("tky_bce_limit") % CC.roman(int(CC.bar_sizes(false)["bce"])), UI.T_CAPTION, PAL.text_color("warn")))
	var room := MarginContainer.new()   # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(modes)
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("tky_intro"), Loc.t("tky_rules")]), "extra": room, "wide": true, "note": Loc.t("tky_note")})
	first.grab_focus()


func _toggle_legend() -> void:
	_legend = not _legend
	show_home()
	_focus(_body.find_child("Legend", true, false))


# ---- round ------------------------------------------------------------------------------------------

func start(type: String) -> void:
	_type = type
	_seed += 1
	_round = CC.make_round(type, _seed, CC.ROUND_LEN, _legend, _now)
	_qi = 0
	_score = 0
	if _round.is_empty():
		show_home()
		return
	_render()


func _render(keep_state: bool = false) -> void:
	_clear()
	if not keep_state:
		_answered = false
		_picked = null
	var q: Dictionary = _round[_qi]
	var vb := _scroll()
	vb.add_child(UI.heading(Loc.t("tky_h_" + _type)))
	_score_lbl = Shell.stat(_body.get_parent(), "score", "coin")
	_score_lbl.text = Loc.t("tky_score") % _score
	_q_lbl = Shell.stat(_body.get_parent(), "question")
	_q_lbl.text = Loc.t("tky_q_num") % [_qi + 1, _round.size()]
	match _type:
		"century": _draw_century(vb, q)
		"ago": _draw_ago(vb, q)
		_: _draw_span(vb, q)


func _event(vb: VBoxContainer, id: String, show_year: bool, head: String = "") -> void:
	var ev := CC.event(id)
	if head != "":
		vb.add_child(UI.label(head, 21, UI.INDIGO))
	_bi(vb, ev["text"], 22, UI.INK)
	if show_year:
		var yl := _ystr(int(ev["year"]))
		if CC.has_range(id):
			yl = Loc.t("tky_year_range") % [yl, _ystr(int(ev["year_to"]))]
		vb.add_child(UI.label(Loc.t("tky_year_line") % yl, 30, UI.RED))
	if str(ev["src"]) == "today":
		vb.add_child(UI.label(Loc.t("tky_label_draft"), 18, PAL.text_color("warn")))
	elif str(ev["label"]) == "true":
		vb.add_child(UI.label(Loc.t("tky_label_true"), 18, PAL.text_color("ok")))
	else:
		vb.add_child(UI.label(Loc.t("tky_label_disputed"), 18, PAL.text_color("warn")))
		vb.add_child(UI.label(Loc.t("tky_disputed_note"), 18, PAL.text_color("warn")))
		if ev["why"] is Dictionary and not (ev["why"] as Dictionary).is_empty():
			_bi(vb, ev["why"], 18, UI.INK_SOFT)


# -- century bar --

## Century bar: CE cells counted forward (top row), BCE cells counted back (bottom row; stops at the highest BCE century in the data).
## marks: {"n|bce": [text, role]} colours and labels cells after an answer.
func _bar(vb: VBoxContainer, pick: Callable, marks: Dictionary, locked: bool) -> Button:
	var sizes := CC.bar_sizes(_legend)
	var first: Button = null
	var blocks := [[false, int(sizes["ce"]), 11, Loc.t("tky_bar_ce")], [true, int(sizes["bce"]), 10, Loc.t("tky_bar_bce")]]
	for blk in blocks:
		var bce: bool = blk[0]
		vb.add_child(UI.label(str(blk[3]), 19, UI.INDIGO))
		var grid := GridContainer.new()
		grid.columns = int(blk[2])
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		vb.add_child(grid)
		var nums: Array = range(1, int(blk[1]) + 1)
		if bce:
			nums.reverse()
		for n in nums:
			var key := "%d|%s" % [n, bce]
			var txt := CC.roman(int(n))
			var role := ""
			if marks.has(key):
				var mk := str(marks[key][0])
				role = str(marks[key][1])
				if mk == "" and role == "ok":
					mk = "✓"   # a non-colour cue for colour-blind players
				elif mk == "" and role == "bad":
					mk = "✗"
				txt = txt if mk == "" else "%s %s" % [mk, txt]
			var nn: int = n
			var b := UI.button(txt, func(): pick.call(nn, bce), Vector2(0, 56))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = locked
			if role != "":
				_tint(b, role)
			grid.add_child(b)
			if first == null:
				first = b
	return first


func _feedback(vb: VBoxContainer, right: bool, answer_text: String) -> void:
	if right:
		_fb = UI.label(Loc.t("tky_ok"), 24, PAL.text_color("ok"))
	else:
		_fb = UI.label(Loc.t("tky_no") % answer_text, 24, PAL.text_color("bad"))
	vb.add_child(_fb)


func _next_button(vb: VBoxContainer) -> void:
	var last := _qi + 1 >= _round.size()
	var nb := UI.primary(_btn(Loc.t("tky_finish") if last else Loc.t("tky_next"), func(): _next()))
	vb.add_child(nb)
	_settle.call_deferred(nb, _fb)


## After an answer the screen is rebuilt (scroll back at the top): focus the Next button, then keep the feedback in view.
func _settle(nb: Control, fb: Control) -> void:
	_focus(nb)
	if is_instance_valid(fb) and fb.is_inside_tree():
		var sc := fb.get_parent().get_parent()
		if sc is ScrollContainer:
			(sc as ScrollContainer).ensure_control_visible(fb)


func _steps(vb: VBoxContainer, lines: Array) -> void:
	vb.add_child(UI.label(Loc.t("tky_step_h"), 22, UI.INDIGO))
	for l in lines:
		vb.add_child(UI.label(str(l), 21, UI.INK))


func _draw_century(vb: VBoxContainer, q: Dictionary) -> void:
	var id := str(q["ev"])
	_event(vb, id, true)
	vb.add_child(UI.label(Loc.t("tky_c_ask"), 21, UI.INK))
	var marks := {}
	var key := "%d|%s" % [q["answer"], q["bce"]]
	if _answered:
		marks[key] = ["", "ok"]
		if not _last_right and _picked != null:
			marks[str(_picked)] = ["", "bad"]
	var first := _bar(vb, func(n: int, bce: bool): answer_century(n, bce), marks, _answered)
	if _answered:
		_feedback(vb, _last_right, _cent(int(q["answer"]), bool(q["bce"])))
		var p: Dictionary = q["parts"]
		var ys := _ystr(int(q["year"]))
		var lines: Array = []
		if bool(p["edge"]):
			lines.append(Loc.t("tky_step_c_edge") % [ys, p["q"], p["q"], _cent(int(q["answer"]), bool(q["bce"]))])
		else:
			lines.append(Loc.t("tky_step_c_plain") % [ys, p["q"], p["r"], p["r"], p["q"], int(p["q"]) + 1, _cent(int(q["answer"]), bool(q["bce"]))])
		if bool(q["bce"]):
			lines.append(Loc.t("tky_step_c_bce"))
		_steps(vb, lines)
		_next_button(vb)
	else:
		_focus.call_deferred(first)


func answer_century(n: int, bce: bool) -> void:
	if _answered or _type != "century":
		return
	var q: Dictionary = _round[_qi]
	_answered = true
	_picked = "%d|%s" % [n, bce]
	_last_right = n == int(q["answer"]) and bce == bool(q["bce"])
	_after_answer()


# -- ago --

func _draw_ago(vb: VBoxContainer, q: Dictionary) -> void:
	var between := str(q["form"]) == "between"
	if between:
		_event(vb, str(q["a"]), true, Loc.t("tky_ev_a"))
		_event(vb, str(q["b"]), true, Loc.t("tky_ev_b"))
		vb.add_child(UI.label(Loc.t("tky_a_ask_between"), 22, UI.INK))
	else:
		_event(vb, str(q["ev"]), true)
		vb.add_child(UI.label(Loc.t("tky_a_ask_now") % int(q["now"]), 22, UI.INK))
	var first: Button = null
	for i in (q["options"] as Array).size():
		var b := _btn(Loc.t("tky_opt") % int(q["options"][i]), func(): answer_option(i))
		b.disabled = _answered
		if _answered:
			if i == int(q["answer"]):
				_tint(b, "ok")
			elif i == int(_picked if _picked != null else -1):
				_tint(b, "bad")
		vb.add_child(b)
		if first == null:
			first = b
	if _answered:
		_feedback(vb, _last_right, Loc.t("tky_opt") % int(q["value"]))
		_steps(vb, [_span_step(q, between)])
		_next_button(vb)
	else:
		_focus.call_deferred(first)


## One line of working for the distance of a question (ago "now", ago "between" or span).
func _span_step(q: Dictionary, two_events: bool) -> String:
	var v := int(q["value"] if q.has("value") else q["span"])
	if not two_events:
		var y := int(q["year"])
		if y < 0:
			return Loc.t("tky_step_now_bce") % [absi(y), int(q["now"]), v]
		return Loc.t("tky_step_now_ce") % [int(q["now"]), y, v]
	var ya := int(q["ya"])
	var yb := int(q["yb"])
	if bool(q["cross"]):
		return Loc.t("tky_step_btw_cross") % [absi(ya), yb, v]
	if ya < 0:
		return Loc.t("tky_step_btw_bce") % [absi(ya), absi(yb), v]
	return Loc.t("tky_step_btw_ce") % [yb, ya, v]


func answer_option(i: int) -> void:
	if _answered or _type != "ago":
		return
	var q: Dictionary = _round[_qi]
	_answered = true
	_picked = i
	_last_right = i == int(q["answer"])
	_after_answer()


# -- span --

func _draw_span(vb: VBoxContainer, q: Dictionary) -> void:
	_event(vb, str(q["a"]), true, Loc.t("tky_ev_a"))
	_event(vb, str(q["b"]), true, Loc.t("tky_ev_b"))
	vb.add_child(UI.label(Loc.t("tky_s_ask"), 22, UI.INK))
	var first: Button = null
	for i in 2:
		var b := _btn(Loc.t("tky_s_ge") if i == 1 else Loc.t("tky_s_lt"), func(): answer_group(i))
		b.disabled = _answered
		if _answered:
			if i == int(q["answer"]):
				_tint(b, "ok")
			elif i == int(_picked if _picked != null else -1):
				_tint(b, "bad")
		vb.add_child(b)
		if first == null:
			first = b
	if _answered:
		var grp := Loc.t("tky_s_ge") if int(q["answer"]) == 1 else Loc.t("tky_s_lt")
		_feedback(vb, _last_right, grp)
		var marks := {}
		for pair in [["a", "A"], ["b", "B"]]:
			var c := CC.century_of(int(q["y" + str(pair[0])]))
			var mkey := "%d|%s" % [c["n"], c["bce"]]
			if marks.has(mkey):   # both events in one century: show A+B on the same cell
				marks[mkey] = ["%s+%s" % [marks[mkey][0], pair[1]], "warn"]
			else:
				marks[mkey] = [str(pair[1]), "warn"]
		_bar(vb, func(_n: int, _b: bool): pass, marks, true)
		_steps(vb, [_span_step(q, true), Loc.t("tky_s_result") % [int(q["span"]), grp]])
		_next_button(vb)
	else:
		_focus.call_deferred(first)


func answer_group(i: int) -> void:
	if _answered or _type != "span":
		return
	var q: Dictionary = _round[_qi]
	_answered = true
	_picked = i
	_last_right = i == int(q["answer"])
	_after_answer()


# -- shared --

func _after_answer() -> void:
	if _last_right:
		_score += 1
		Sfx.play("win")
	else:
		Sfx.play("lose")
	_render(true)
	if _last_right:
		Shell.bump(_score_lbl)


func _next() -> void:
	_qi += 1
	if _qi >= _round.size():
		_result()
	else:
		_render()


func _result() -> void:
	var before := best_score()
	var best := _save_result()
	_clear()
	Shell.finish(_body, {"won": _score * 2 >= _round.size(), "head": Loc.t("tky_h_" + _type), "score": _score, "new_best": _score > before,
		"best": Loc.t("tky_best") % [best, _round.size()], "stats": [Loc.t("tky_result") % [_score, _round.size()]],
		"buttons": [[Loc.t("tky_to_menu"), show_home, "quiet"], [Loc.t("tky_again"), start.bind(_type), "primary", "Again"]]})
