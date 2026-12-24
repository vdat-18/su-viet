extends Control
## "Tìm chỗ sai": three statements about one era, exactly one is wrong; tap it. Then the true fact and its
## source are shown at once. Ten rounds, a streak counter, an era filter. Rounds come from
## src/core/factcheck_gen.gd (deterministic swaps of existing true data, never invented history).
## A miss puts the related quiz question(s) on the review list through SRS.record (same call quiz_panel uses);
## nothing else is written to the answer log. Works offline; mouse, touch, and keys 1-3 / Enter.
## Args: back (scene to return to, default "explore"), era (era name in vi to start directly), seed (int).

const FG := preload("res://src/core/factcheck_gen.gd")
const SRS := preload("res://src/core/srs.gd")
const N := 10

var args: Dictionary = {}
var _content: VBoxContainer
var _body: Control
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
	_content = UI.page(self, Loc.t("fc_title"), str(args.get("back", "explore")))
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
	if _body != null:
		_body.queue_free()
		_body = null
	_btns = []
	_next_btn = null


func _center(inner: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.add_child(inner)
	sc.add_child(cc)
	_content.add_child(sc)
	_body = sc
	return sc


# ---------------------------------------------------------------- era picker

func _show_picker() -> void:
	_clear_body()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	var pn := UI.panel(vb)
	pn.custom_minimum_size = Vector2(820, 0)
	vb.add_child(UI.label(Loc.t("fc_pick_era"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var intro := UI.label(Loc.t("fc_intro"), 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	intro.custom_minimum_size = Vector2(760, 0)
	vb.add_child(intro)
	var fl := HFlowContainer.new()
	fl.alignment = FlowContainer.ALIGNMENT_CENTER
	fl.add_theme_constant_override("h_separation", 10)
	fl.add_theme_constant_override("v_separation", 10)
	fl.custom_minimum_size = Vector2(760, 0)
	vb.add_child(fl)
	var group := ButtonGroup.new()
	var choice := {"eps": [], "name": ""}
	var chips: Array = [{"name": {"vi": Loc.t("fc_era_all"), "en": Loc.t("fc_era_all")}, "eps": []}] + FG.eras()
	for i in chips.size():
		var c: Dictionary = chips[i]
		var b := UI.button(Loc.pick(c["name"]) if i > 0 else Loc.t("fc_era_all"), func(): pass, Vector2(0, 50))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		b.pressed.connect(func():
			choice["eps"] = c["eps"]
			choice["name"] = Loc.pick(c["name"]) if (c["eps"] as Array).size() > 0 else "")
		fl.add_child(b)
	var go := UI.primary(UI.button(Loc.t("fc_start"), func():
		_eps = (choice["eps"] as Array).duplicate()
		_era_name = str(choice["name"])
		_start(), Vector2(260, 56)))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(go)
	var note := UI.label(Loc.t("fc_note"), 16, Color(UI.INK, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
	note.custom_minimum_size = Vector2(760, 0)
	vb.add_child(note)
	_center(pn)
	go.grab_focus.call_deferred()


# ---------------------------------------------------------------- play

func _start() -> void:
	_seed = int(args.get("seed", Time.get_ticks_usec() % 2147483647 + Time.get_unix_time_from_system()))
	_rounds = FG.session(_seed, _eps, N)
	_i = 0
	_right = 0
	_streak = 0
	_best = 0
	_review_ids = {}
	if _rounds.is_empty():
		_clear_body()
		var vb := VBoxContainer.new()
		var pn := UI.panel(vb)
		var l := UI.label(Loc.t("fc_empty"), 24, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
		l.custom_minimum_size = Vector2(700, 0)
		vb.add_child(l)
		vb.add_child(UI.button(Loc.t("fc_other_era"), _show_picker, Vector2(260, 54)))
		_center(pn)
		return
	_show_round()


func _show_round() -> void:
	_clear_body()
	_answered = false
	var r: Dictionary = _rounds[_i]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var pn := UI.panel(vb)
	pn.custom_minimum_size = Vector2(900, 0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	vb.add_child(head)
	head.add_child(UI.label(Loc.t("fc_round") % [_i + 1, _rounds.size()], 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	head.add_child(UI.label(Loc.t("fc_score") % _right, 22, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false))
	head.add_child(UI.label(Loc.t("fc_streak") % _streak, 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_LEFT, false))
	if _era_name != "":
		head.add_child(UI.label(Loc.t("fc_era_row") % _era_name, 20, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_LEFT, false))
	var tap := UI.label(Loc.t("fc_tap"), 22, UI.RED)
	tap.custom_minimum_size = Vector2(840, 0)
	vb.add_child(tap)
	var items: Array = r["items"]
	for k in items.size():
		var b := UI.button("%d.  %s" % [k + 1, _txt(items[k])], func(): _pick(k), Vector2(840, 88))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(b)
		_btns.append(b)
	var fb := VBoxContainer.new()
	fb.name = "feedback"
	fb.add_theme_constant_override("separation", 8)
	vb.add_child(fb)
	_center(pn)
	if not _btns.is_empty():
		(_btns[0] as Button).grab_focus.call_deferred()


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
		Sfx.play("lose")
		for q in r["qids"]:
			if Data.quiz.any(func(x): return str(x.get("id", "")) == str(q)):
				_review_ids[str(q)] = true
	var items: Array = r["items"]
	for j in _btns.size():
		var b: Button = _btns[j]
		var base := "%d.  %s" % [j + 1, _txt(items[j])]
		if j == w:
			b.text = Loc.t("fc_mark_wrong") + " " + base
			_tint(b, UI.RED)
		elif j == k:
			b.text = Loc.t("fc_mark_ok") + " " + base
			_tint(b, UI.RED)
		else:
			b.text = Loc.t("fc_mark_ok") + " " + base
			_tint(b, UI.GREEN)
	var fb: VBoxContainer = _find_feedback()
	if fb == null:
		return
	fb.add_child(UI.label(Loc.t("fc_right" if ok else "fc_wrong"), 24, UI.GREEN if ok else UI.RED))
	fb.add_child(UI.label(Loc.t("fc_correct_is"), 20, UI.INDIGO))
	var fact := UI.label(_txt(r["fact"]), 22, UI.INK)
	fact.custom_minimum_size = Vector2(840, 0)
	fb.add_child(fact)
	if str(r["why"].get("vi", "")) != "":
		var why := UI.label(_txt(r["why"]), 19, Color(UI.INK, 0.85))
		why.custom_minimum_size = Vector2(840, 0)
		fb.add_child(why)
	var src := UI.label(Loc.t("fc_source") % Loc.pick(r["src"]), 17, Color(UI.INK, 0.65))
	src.custom_minimum_size = Vector2(840, 0)
	fb.add_child(src)
	var last := _i + 1 >= _rounds.size()
	_next_btn = UI.primary(UI.button(Loc.t("fc_finish" if last else "fc_next"), _advance, Vector2(240, 54)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fb.add_child(_next_btn)
	_next_btn.grab_focus.call_deferred()


func _find_feedback() -> VBoxContainer:
	if _body == null:
		return null
	return _body.find_child("feedback", true, false) as VBoxContainer


func _tint(b: Button, col: Color) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(k, col)


func _advance() -> void:
	_i += 1
	if _i >= _rounds.size():
		_finish()
	else:
		_show_round()


func _unhandled_key_input(e: InputEvent) -> void:
	var ke := e as InputEventKey
	if ke == null or not ke.pressed or ke.echo or _body == null:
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
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var pn := UI.panel(vb)
	pn.custom_minimum_size = Vector2(760, 0)
	vb.add_child(UI.label(Loc.t("fc_done") % [_right, _rounds.size()], 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("fc_best_streak") % _best, 24, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var rv := UI.label(Loc.t("fc_review_added") % added if added > 0 else Loc.t("fc_review_none"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	rv.custom_minimum_size = Vector2(700, 0)
	vb.add_child(rv)
	if _rounds.size() < N:
		vb.add_child(UI.label(Loc.t("fc_short") % _rounds.size(), 18, Color(UI.INK, 0.65), HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("fc_again"), _start, Vector2(200, 54)))
	hb.add_child(again)
	hb.add_child(UI.button(Loc.t("fc_other_era"), _show_picker, Vector2(240, 54)))
	if added > 0:
		hb.add_child(UI.button(Loc.t("fc_review_btn"), func(): Fx.goto("review", {"back": "factcheck"}), Vector2(200, 54)))
	_center(pn)
	again.grab_focus.call_deferred()
