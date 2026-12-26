extends Control
## "Tìm chỗ sai": three statements about one era, exactly one is wrong; tap it. Then the true fact and its
## source are shown at once. Ten rounds, a streak counter, an era filter. Rounds come from
## src/core/factcheck_gen.gd (deterministic swaps of existing true data, never invented history).
## A miss puts the related quiz question(s) on the review list through SRS.record (same call quiz_panel uses);
## nothing else is written to the answer log. Works offline; mouse, touch, and keys 1-3 / Enter.
## Header, help, era card and end card come from game_shell.gd.
## Args: back (scene to return to, default "explore"), era (era name in vi to start directly), seed (int).

const FG := preload("res://src/core/factcheck_gen.gd")
const SRS := preload("res://src/core/srs.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const N := 10
const LEARN_MAX := 3         # missed facts shown again on the end card

var args: Dictionary = {}
var _body: VBoxContainer
var _round_lbl: Label
var _right_lbl: Label
var _streak_lbl: Label
var _scroll: ScrollContainer
var _head: HBoxContainer     # what to do, then the verdict and the way on
var _fb: VBoxContainer       # the true fact, under the statements
var _missed: Array = []      # rounds answered wrong
var _rounds: Array = []
var _i := 0
var _right := 0
var _streak := 0
var _best := 0
var _answered := false
var _eps: Array = []
var _era_name := ""
var _review_ids: Dictionary = {}
var _btns: Array = []
var _next_btn: Button
var _seed := 0


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("fc_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("fc_intro")])})
	var want := str(args.get("era", ""))
	if want != "":
		for e in FG.eras():
			if e["key"] == want:
				_eps = e["eps"]
				_era_name = Loc.pick(e["name"])
		_start()
	else:
		_show_picker()


func _txt(d: Variant) -> String:
	var a := Loc.pick(d)
	if Loc.bilingual and d is Dictionary:
		var b := Loc.pick(d, Loc.other())
		if b != "" and b != a:
			return a + "\n" + b
	return a


func _clear_body() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_btns = []
	_next_btn = null
	_fb = null
	_head = null


# ---------------------------------------------------------------- era picker

func _show_picker() -> void:
	_clear_body()
	var pick := VBoxContainer.new()
	pick.add_theme_constant_override("separation", UI.S3)
	pick.custom_minimum_size.x = minf(600.0, get_viewport_rect().size.x - 170.0)
	pick.add_child(UI.heading(Loc.t("fc_pick_era"), UI.T_H3, UI.INDIGO))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", UI.S3)
	fl.add_theme_constant_override("v_separation", UI.S3)
	var room := MarginContainer.new()  # focus rings
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + str(side), 6)
	room.add_child(fl)
	pick.add_child(room)
	var choice := {"eps": [], "name": ""}
	var chips: Array[Button] = []
	for c: Dictionary in [{"name": Loc.t("fc_era_all"), "eps": []}] + FG.eras():
		var b := UI.button(Loc.pick(c["name"]), func(): pass)
		b.pressed.connect(func():
			for o in chips:
				UI.selected(o, o == b)
			choice["eps"] = c["eps"]
			choice["name"] = Loc.pick(c["name"]) if (c["eps"] as Array).size() > 0 else "")
		fl.add_child(b)
		chips.append(b)
	UI.selected(chips[0])
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("fc_intro")]), "extra": pick, "wide": true, "note": Loc.t("fc_note"),
		"start_text": Loc.t("fc_start"), "start": func():
			_eps = (choice["eps"] as Array).duplicate()
			_era_name = str(choice["name"])
			_start()})


# ---------------------------------------------------------------- play

func _start() -> void:
	_seed = int(args.get("seed", Time.get_ticks_usec() % 2147483647 + Time.get_unix_time_from_system()))
	_rounds = FG.session(_seed, _eps, N)
	_i = 0
	_right = 0
	_streak = 0
	_best = 0
	_review_ids = {}
	_missed.clear()
	if _rounds.is_empty():
		_clear_body()
		Shell.finish(_body, {"won": false, "head": Loc.t("fc_empty"), "buttons": [[Loc.t("fc_other_era"), _show_picker, "primary"]]})
		return
	_round_lbl = Shell.stat(_body, "round", "", 104)
	_right_lbl = Shell.stat(_body, "right", "star")
	_streak_lbl = Shell.stat(_body, "streak")
	_show_round()


func _tally() -> void:
	_round_lbl.text = Loc.t("fc_round") % [_i + 1, _rounds.size()]
	_right_lbl.text = Loc.t("fc_score") % _right
	_streak_lbl.text = Loc.t("fc_streak") % _streak


func _show_round() -> void:
	_clear_body()
	_answered = false
	_tally()
	var r: Dictionary = _rounds[_i]
	var low := get_viewport_rect().size.y < 600.0
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	var pn := UI.panel(vb)
	pn.custom_minimum_size.x = minf(maxf(1080.0, get_viewport_rect().size.x * 0.86), get_viewport_rect().size.x - 96.0)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", UI.S3)
	_head.custom_minimum_size.y = 64.0  # the verdict row with its button takes the same room
	vb.add_child(_head)
	var tap := UI.heading(Loc.t("fc_tap"), UI.T_H3, UI.RED)
	tap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(tap)
	if _era_name != "":
		_head.add_child(UI.badge(Loc.t("fc_era_row") % _era_name, "indigo"))
	var items: Array = r["items"]
	for k in items.size():
		var b := UI.button("%d.  %s" % [k + 1, _txt(items[k])], _pick.bind(k), Vector2(0, 60 if low else 76))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(b)
		_btns.append(b)
		UI.enter(b, "rise", 0.04 * k)
	_fb = VBoxContainer.new()
	_fb.name = "feedback"
	_fb.add_theme_constant_override("separation", UI.S2)
	_fb.visible = false
	vb.add_child(_fb)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(pn)
	var sc := ScrollContainer.new()
	_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(cc)
	_body.add_child(sc)
	if not _btns.is_empty():
		_focus.call_deferred(_btns[0])


func _pick(k: int) -> void:
	if _answered or _i >= _rounds.size():
		return
	_answered = true
	var r: Dictionary = _rounds[_i]
	var w := int(r["wrong"])
	var ok := k == w
	if ok:
		_right += 1
		_streak += 1
		_best = maxi(_best, _streak)
		Sfx.play("win")
	else:
		_streak = 0
		_missed.append(r)
		Sfx.play("lose")
		for q in r["qids"]:
			if Data.quiz.any(func(x): return str(x.get("id", "")) == str(q)):
				_review_ids[str(q)] = true
	_tally()
	if ok:
		Shell.bump(_right_lbl)
	var items: Array = r["items"]
	for j in _btns.size():
		var b: Button = _btns[j]
		var word := Loc.t("fc_mark_wrong" if j == w else "fc_mark_ok").lstrip("[").rstrip("]")
		b.text = "%s %s   %d.  %s" % ["✘" if j == w else "✔", word, j + 1, _txt(items[j])]
		b.custom_minimum_size.y = 60.0
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.tone(b, "red" if j == w else "jade")
	if _fb == null:
		return
	for c in _head.get_children():
		_head.remove_child(c)
		c.queue_free()
	var m := UI.mark("ok" if ok else "bad", 32.0)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(m)
	var verdict := UI.heading(Loc.t("fc_right" if ok else "fc_wrong"), UI.T_H3, UI.GREEN if ok else UI.RED)
	verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(verdict)
	var last := _i + 1 >= _rounds.size()
	_next_btn = UI.primary(UI.button(Loc.t("fc_finish" if last else "fc_next"), _advance, Vector2(220, 64)))
	_head.add_child(_next_btn)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	vb.add_child(UI.label(Loc.t("fc_correct_is"), UI.T_CAPTION, UI.RED))
	vb.add_child(UI.label(_txt(r["fact"]), UI.T_BODY_L, UI.INDIGO))
	if str(r["why"].get("vi", "")) != "":
		vb.add_child(UI.label(_txt(r["why"]), UI.T_BODY, UI.INK))
	vb.add_child(UI.label(Loc.t("fc_source") % Loc.pick(r["src"]), UI.T_CAPTION, UI.INK_SOFT))
	_fb.add_child(UI.card(vb))
	_fb.visible = true
	UI.enter(_head, "fade")
	UI.enter(_fb)
	_fb.get_parent().add_theme_constant_override("separation", UI.S2)  # verdict, statements and fact on one screen
	_focus.call_deferred(_next_btn)
	_scroll.set_deferred("scroll_vertical", 0)


## Later in the frame, unless the screen has moved on by then.
func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.focus_mode != Control.FOCUS_NONE:
		b.grab_focus()


func _advance() -> void:
	_i += 1
	if _i >= _rounds.size():
		_finish()
	else:
		_show_round()


func _unhandled_key_input(e: InputEvent) -> void:
	var ke := e as InputEventKey
	if ke == null or not ke.pressed or ke.echo or _btns.is_empty():
		return
	var n := ke.keycode - KEY_1
	if ke.keycode >= KEY_KP_1 and ke.keycode <= KEY_KP_9:
		n = ke.keycode - KEY_KP_1
	if n >= 0 and n < _btns.size() and not _answered:
		_pick(n)
		get_viewport().set_input_as_handled()
	elif _answered and _next_btn != null and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE) \
			and get_viewport().gui_get_focus_owner() != _next_btn:
		_advance()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- result

func _finish() -> void:
	_clear_body()
	var added := 0
	for q in _review_ids:
		SRS.record(str(q), false)
		added += 1
	if added > 0:
		Save.save()
	Sfx.play("win" if _right * 2 >= _rounds.size() else "lose")
	var stats: Array = [Loc.t("fc_best_streak") % _best, Loc.t("fc_review_added") % added if added > 0 else Loc.t("fc_review_none")]
	if _rounds.size() < N:
		stats.append(Loc.t("fc_short") % _rounds.size())
	var buttons: Array = [[Loc.t("fc_other_era"), _show_picker, "quiet"]]
	if added > 0:
		buttons.append([Loc.t("fc_review_btn"), func(): Fx.goto("review", {"back": "factcheck"}), ""])
	buttons.append([Loc.t("fc_again"), _start, "primary", "Again"])
	Shell.finish(_body, {"won": _right * 2 >= _rounds.size(), "head": Loc.t("fc_done") % [_right, _rounds.size()],
		"stars": _right, "stars_total": _rounds.size(), "stats": stats,
		"learn": _missed.slice(0, LEARN_MAX).map(func(r): return r["fact"]), "buttons": buttons})
