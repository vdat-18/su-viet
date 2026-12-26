extends Control
## "Ten xua, ten nay" (old names, new names). Logic in src/core/old_names.gd, data in src/data/old_names.json.
##   browse  list of names, filtered by era; tap a name to open its card (what, when, who, where today)
##   quiz    "where is this old name today?" with 4 choices (keys 1-4), then the card
##   match   pair old names with today's places (tap one, then the other)
##   pin     tap the place on the sketch map (reuses places.json coordinates and the mapquiz scoring)
## Header, plaque, home card and end cards: game_shell.gd.
## "Today" is the structure in force since 1 July 2025; cards show the pre-2025 province where it is still common.
## Progress: Save keys on_known ({item id: true, answered right first time}), on_pin ({item id: true}),
## on_runs (int). Args: back (scene, default "explore"), mode ("browse"|"quiz"|"match"|"pin"|"" = home),
## era (era id, "" = all), seed (int, tests), n (rounds).

const ON := preload("res://src/core/old_names.gd")
const MG := preload("res://src/core/mapquiz_gen.gd")
const VN := preload("res://src/ui/vnmap.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const STEP := 6.0

var args: Dictionary = {}
var mode := ""
var era := ""
var rounds: Array = []
var idx := 0
var clean := 0
var mistakes := 0
var total_mistakes := 0
var answered := false
var finished := false
var total_points := 0
var close_count := 0
var pin := Vector2(-1, -1)
var mset: Dictionary = {}
var _body: VBoxContainer
var _page: VBoxContainer
var _list: ScrollContainer
var _end: Control            # a shell card, in the place of the list
var _plaque_on := true
var _score_lbl: Label
var _round_lbl: Label
var _missed: Array = []      # names answered wrong in this round
var _opts: Array[Button] = []
var _next_btn: Button
var _l_btns: Dictionary = {}
var _r_btns: Dictionary = {}
var _sel := {}
var _matched := 0
var _status: Label
var _map: VN.MapView
var _layer: Control
var _side: VBoxContainer
var _hint: Label
var _confirm: Button
var _era_btns: Dictionary = {}


func _ready() -> void:
	Sfx.music("story")
	era = str(args.get("era", ""))
	var content := Shell.open(self, Loc.t("on_title"), str(args.get("back", "explore")), {
		"help": [Loc.t("on_btn_quiz"), Loc.t("on_match_help"), Loc.t("on_pin_tap"), Loc.t("on_asof")]})
	_page = content
	var sc := ScrollContainer.new()
	_list = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	var seed_value := int(args.get("seed", Time.get_ticks_usec()))
	match str(args.get("mode", "")):
		"browse": show_browse()
		"quiz": start_quiz(seed_value, int(args.get("n", 8)))
		"match": start_match(seed_value, int(args.get("n", 5)))
		"pin": start_pin(seed_value, int(args.get("n", 6)))
		_: _show_home()


func _clear() -> void:
	if _end != null:
		_page.remove_child(_end)
		_end.queue_free()
		_end = null
	_list.visible = true
	_list.scroll_vertical = 0
	_opts.clear()
	_l_btns.clear()
	_r_btns.clear()
	_era_btns.clear()
	_sel = {}
	_next_btn = null
	_status = null
	_map = null
	_layer = null
	_side = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## The plaque belongs to a round; a list or a card to read has none.
func _readouts(on: bool) -> void:
	if on != _plaque_on:
		_plaque_on = on
		_page.get_meta("shell").on_card(-1 if on else 1)


## Score and place in the round, in the header.
func _tally(score: String, place: String) -> void:
	_score_lbl = Shell.stat(_page, "score", "star", 28)
	_round_lbl = Shell.stat(_page, "round")
	_score_lbl.text = score
	_round_lbl.text = place
	_readouts(true)


func _finish(spec: Dictionary) -> void:
	_clear()
	_list.visible = false
	spec["buttons"] = [[Loc.t("on_back_home"), _show_home, "quiet"], [Loc.t("on_again"), _restart, "primary"]]
	_end = Shell.finish(_page, spec).get_parent()


## "old name / where it is today", for the end cards.
func _pair(it: Dictionary) -> String:
	return "%s\n[color=#%s]%s[/color]" % [Loc.pick(it["old"]), UI.GREEN.to_html(false), _now_label(it)]


func _map_of(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _mark(key: String, id: String) -> void:
	var d: Dictionary = _map_of(key).duplicate()
	d[id] = true
	Save.set_v(key, d)


func _text_btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _era_name(id: String) -> String:
	for e: Dictionary in ON.eras():
		if str(e["id"]) == id:
			return Loc.pick(e)
	return Loc.t("on_era_all")


func _wrap(text: String, size: int, col: Color = UI.INK) -> Label:
	var l := UI.label(text, size, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = ""
	finished = false
	var n_all: int = ON.items().size()
	if n_all == 0:
		_body.add_child(UI.label(Loc.t("on_empty"), 24, UI.RED))
		return
	_list.visible = false
	var about := VBoxContainer.new()
	# fixed width: words that wrap by the scrollbar's coming and going would make the card resize for ever
	about.custom_minimum_size.x = 600
	about.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	about.add_theme_constant_override("separation", UI.S3)
	about.add_child(_wrap(Loc.t("on_progress") % [_map_of("on_known").size(), ON.quizzable().size()], UI.T_BODY, UI.INDIGO))
	about.add_child(UI.heading(Loc.t("on_era_pick"), UI.T_H3))
	_add_era_buttons(about, false)
	var ways := VBoxContainer.new()
	ways.custom_minimum_size.x = 350
	ways.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ways.add_theme_constant_override("separation", UI.S3)
	var seed_value := Time.get_ticks_usec()
	var b1 := UI.primary(_text_btn(Loc.t("on_btn_browse") % ON.of_era(era).size(), show_browse))
	ways.add_child(b1)
	ways.add_child(_text_btn(Loc.t("on_btn_quiz"), func(): start_quiz(seed_value, 8)))
	ways.add_child(_text_btn(Loc.t("on_btn_match"), func(): start_match(seed_value, 5)))
	var pins := ON.pin_pool().size()
	if pins > 0:
		ways.add_child(_text_btn(Loc.t("on_btn_pin") % pins, func(): start_pin(seed_value, 6)))
	_end = Shell.intro(_page, {"lead": Loc.t("on_title"), "steps": [Loc.t("on_intro") + " " + Loc.t("on_asof")], "body": about,
		"extra": ways, "wide": true, "note": Loc.t("on_note")}).get_parent()
	b1.grab_focus()


## A row of era buttons ("" = all). `relist` re-draws the browse list instead of the home screen.
func _add_era_buttons(into: Control, relist: bool) -> void:
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	into.add_child(fl)
	var ids: Array = [""]
	for e: Dictionary in ON.eras():
		ids.append(str(e["id"]))
	for id: String in ids:
		var e_id: String = id
		var b := UI.button(_era_name(e_id), func(): set_era(e_id, relist), Vector2(0, 56))
		if e_id == era:
			UI.selected(b)
		fl.add_child(b)
		_era_btns[e_id] = b


## Choose an era filter; re-draws the home or browse screen.
func set_era(id: String, relist: bool = false) -> void:
	era = id
	if relist:
		show_browse()
	else:
		_show_home()


# ---- browse --------------------------------------------------------------------------------------

func show_browse() -> void:
	_clear()
	mode = "browse"
	_readouts(false)
	var list := ON.of_era(era)
	_body.add_child(_wrap(Loc.t("on_asof"), 18, UI.INDIGO))
	_add_era_buttons(_body, true)
	_body.add_child(UI.label(Loc.t("on_count") % list.size(), 20, UI.INDIGO))
	var first: Button = null
	for it: Dictionary in list:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		_body.add_child(box)
		var head := "%s  >  %s" % [Loc.pick(it["old"]), _now_label(it)]
		var detail := _card(it)
		detail.visible = false
		var b := _text_btn(head, func(): detail.visible = not detail.visible)
		box.add_child(b)
		box.add_child(detail)
		if first == null:
			first = b
	_body.add_child(UI.button(Loc.t("on_back_home"), func(): _show_home(), Vector2(0, 56)))
	if first:
		first.grab_focus()


func _now_label(it: Dictionary) -> String:
	if str(it.get("kind", "")) == "country":
		return Loc.t("on_nation")
	return ON.now_text(it, Loc.lang)


## The card of one name: what it was, when, who named it, where it is today, label, notes.
func _card(it: Dictionary) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(_wrap(Loc.t("on_what") + " " + Loc.pick(it["what"]), 20))
	vb.add_child(_wrap(Loc.t("on_when") + " " + Loc.pick(it["when"]), 20))
	vb.add_child(_wrap(Loc.t("on_who") + " " + Loc.pick(it["who"]), 20))
	if str(it.get("kind", "")) != "country":
		vb.add_child(_wrap(Loc.t("on_answer") % ON.now_text(it, Loc.lang), 22, UI.GREEN))
	if it.has("was"):
		vb.add_child(_wrap(Loc.t("on_was") % Loc.pick(it["was"]), 18, UI.INDIGO))
		vb.add_child(_wrap(Loc.t("on_exposed"), 17, Color(UI.INK, 0.7)))
	if it.has("note"):
		vb.add_child(_wrap(Loc.pick(it["note"]), 17, Color(UI.INK, 0.75)))
	vb.add_child(UI.rich(_label_badge(str(it["label"])), 19))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pn


func _label_badge(label: String) -> String:
	if label == "legend":
		return "[color=#a8761a]● " + Loc.t("on_label_legend") + "[/color]"
	return UI.kind_badge("true")


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz(seed_value: int, n: int = 8) -> void:
	mode = "quiz"
	rounds = ON.quiz_session(seed_value, n, era, _map_of("on_known"))
	_begin()


func _begin() -> void:
	idx = 0
	clean = 0
	total_mistakes = 0
	total_points = 0
	close_count = 0
	finished = false
	answered = false
	_missed.clear()
	if rounds.is_empty():
		_clear()
		_readouts(false)
		_body.add_child(UI.label(Loc.t("on_empty"), 26, UI.INK))
		_body.add_child(UI.button(Loc.t("on_back_home"), func(): _show_home(), Vector2(0, 56)))
		return
	_show_round()


func _show_round() -> void:
	_clear()
	answered = false
	mistakes = 0
	var r: Dictionary = rounds[idx]
	_tally(str(clean), Loc.t("on_round") % [idx + 1, rounds.size()])
	var it: Dictionary = r["item"]
	_body.add_child(UI.label(Loc.t("on_q"), 20, Color(UI.INK, 0.85)))
	_body.add_child(UI.label(Loc.pick(it["old"]), 38, UI.RED))
	if Loc.bilingual:
		_body.add_child(UI.label(Loc.pick(it["old"], Loc.other()), 19, Color(UI.INK, 0.65)))
	_body.add_child(UI.label(Loc.t("on_q_era") % _era_name(str(it["era"])), 18, Color(UI.INK, 0.7)))
	var opts: Array = r["options"]
	for i in opts.size():
		var b := _text_btn("%d. %s" % [i + 1, Loc.pick(opts[i]["text"])], func(): choose(i))
		_body.add_child(b)
		_opts.append(b)
	if not _opts.is_empty():
		_opts[0].grab_focus()


## Player picks option n (0-3). Returns true when correct.
func choose(n: int) -> bool:
	if answered or finished or mode != "quiz" or rounds.is_empty():
		return false
	var r: Dictionary = rounds[idx]
	var opts: Array = r["options"]
	if n < 0 or n >= opts.size():
		return false
	var ok: bool = opts[n]["ok"]
	if not ok:
		mistakes += 1
	Sfx.play("good" if ok else "bad")
	for i in _opts.size():
		_opts[i].disabled = true
		if opts[i]["ok"]:
			_opts[i].modulate = Color(0.55, 0.9, 0.55)
		elif i == n:
			_opts[i].modulate = Color(1.0, 0.6, 0.55)
	answered = true
	if ok:
		clean += 1
		_mark("on_known", str(r["item"]["id"]))
		_score_lbl.text = str(clean)
		Shell.bump(_score_lbl)
	else:
		_missed.append(r["item"])
	total_mistakes += mistakes
	_show_card(r["item"], ok)
	return ok


func _show_card(it: Dictionary, ok: bool) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or finished or idx >= rounds.size() or rounds[idx].get("item", {}) != it:
		return
	_clear()
	_tally(str(clean), Loc.t("on_round") % [idx + 1, rounds.size()])
	var said := HBoxContainer.new()
	said.alignment = BoxContainer.ALIGNMENT_CENTER
	said.add_theme_constant_override("separation", UI.S3)
	said.add_child(UI.mark("ok" if ok else "bad", 32.0))
	said.add_child(UI.label(Loc.t("on_right") if ok else Loc.t("on_wrong"), 28, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false))
	_body.add_child(said)
	_body.add_child(UI.label(Loc.pick(it["old"]), 32, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_card(it))
	_add_next(idx >= rounds.size() - 1, advance)


func _add_next(last: bool, cb: Callable) -> void:
	_next_btn = UI.primary(UI.button(Loc.t("on_finish") if last else Loc.t("on_next"), cb, Vector2(300, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_next_btn)
	_next_btn.grab_focus()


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
	Save.set_v("on_runs", int(Save.get_v("on_runs", 0)) + 1)
	Save.save()
	var n := rounds.size()
	var won := clean * 2 >= n
	Sfx.play("win" if won else "lose")
	_finish({"won": won, "head": Loc.t("on_done") % [clean, n], "score": clean, "score_fmt": "%d/" + str(n),
		"seal": Shell.tier(won, false, clean, n), "stats": [Loc.t("on_all_clean") if clean == n else Loc.t("on_some_missed")],
		"learn": _missed.map(_pair)})


func _restart() -> void:
	var seed_value := Time.get_ticks_usec()
	match mode:
		"match": start_match(seed_value, 5)
		"pin": start_pin(seed_value, 6)
		_: start_quiz(seed_value, 8)


# ---- matching ------------------------------------------------------------------------------------

func start_match(seed_value: int, n: int = 5) -> void:
	mode = "match"
	mset = ON.match_session(seed_value, n, era, _map_of("on_known"))
	if (mset["items"] as Array).size() < 2:
		rounds = []
		_begin()
		return
	rounds = [mset]
	idx = 0
	finished = false
	answered = false
	mistakes = 0
	_matched = 0
	_clear()
	_tally("0/%d" % (mset["items"] as Array).size(), Loc.t("on_mistakes") % 0)
	_body.add_child(UI.label(Loc.t("on_match_help"), 20, Color(UI.INK, 0.85)))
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
	left.add_child(UI.label(Loc.t("on_match_left"), 22, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	right.add_child(UI.label(Loc.t("on_match_right"), 22, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	var its: Array = mset["items"]
	for i in mset["left"]:
		var li: int = i
		var b := _text_btn(Loc.pick(its[li]["old"]), func(): pick("l", li))
		left.add_child(b)
		_l_btns[li] = b
	for i in mset["right"]:
		var ri: int = i
		var b := _text_btn(ON.now_text(its[ri], Loc.lang), func(): pick("r", ri))
		right.add_child(b)
		_r_btns[ri] = b
	_status = UI.label(Loc.t("on_match_pick"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(_status)
	(_l_btns[mset["left"][0]] as Button).grab_focus()


## Tap a card. side "l" = old name, "r" = today's place (item idx). True when this tap completed a right pair.
func pick(side: String, i: int) -> bool:
	if finished or mode != "match" or mset.is_empty():
		return false
	var btn: Button = _l_btns.get(i) if side == "l" else _r_btns.get(i)
	if btn == null or btn.disabled:
		return false
	if _sel.is_empty() or _sel["side"] == side:
		_clear_sel()
		_sel = {"side": side, "idx": i}
		UI.selected(btn)
		_status.text = Loc.t("on_match_pick")
		return false
	var li: int = int(_sel["idx"]) if side == "r" else i
	var ri: int = i if side == "r" else int(_sel["idx"])
	_clear_sel()
	if ON.is_pair(li, ri):
		for b: Button in [_l_btns[li], _r_btns[ri]]:
			b.disabled = true
			b.modulate = Color(0.55, 0.9, 0.55)
		_matched += 1
		_score_lbl.text = "%d/%d" % [_matched, (mset["items"] as Array).size()]
		Shell.bump(_score_lbl)
		Sfx.play("good")
		_status.text = Loc.t("on_match_ok")
		if _matched >= (mset["items"] as Array).size():
			_match_done()
		return true
	mistakes += 1
	_round_lbl.text = Loc.t("on_mistakes") % mistakes
	Sfx.play("bad")
	_status.text = Loc.t("on_match_no")
	return false


func _clear_sel() -> void:
	for b: Variant in _l_btns.values() + _r_btns.values():
		if is_instance_valid(b) and not (b as Button).disabled:
			UI.selected(b, false)
	_sel = {}


func _match_done() -> void:
	finished = true
	if mistakes == 0:
		for it: Dictionary in mset["items"]:
			_mark("on_known", str(it["id"]))
	Save.set_v("on_runs", int(Save.get_v("on_runs", 0)) + 1)
	Save.save()
	Sfx.play("win" if mistakes <= 2 else "lose")
	var its: Array = mset["items"]
	_finish({"won": mistakes <= 2, "head": Loc.t("on_match_done") % mistakes,
		"seal": Shell.tier(mistakes <= 2, false, maxi(its.size() - mistakes, 0), its.size()), "learn": its.map(_pair)})


# ---- map pins ------------------------------------------------------------------------------------

func start_pin(seed_value: int, n: int = 6) -> void:
	mode = "pin"
	rounds = ON.pin_session(seed_value, n, _map_of("on_pin"))
	_begin_pin()


func _begin_pin() -> void:
	idx = 0
	total_points = 0
	close_count = 0
	finished = false
	answered = false
	if rounds.is_empty():
		_clear()
		_readouts(false)
		_body.add_child(UI.label(Loc.t("on_pin_none"), 26, UI.INK))
		_body.add_child(UI.button(Loc.t("on_back_home"), func(): _show_home(), Vector2(0, 56)))
		return
	_show_pin_round()


func _show_pin_round() -> void:
	_clear()
	answered = false
	pin = Vector2(-1, -1)
	var r: Dictionary = rounds[idx]
	_tally(Loc.t("on_pin_score") % total_points, Loc.t("on_pin_round") % [idx + 1, rounds.size()])
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	_map = VN.MapView.new()
	_map.view = "all"
	_map.custom_minimum_size = Vector2(430, 430)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_map)
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.focus_mode = Control.FOCUS_ALL
	_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_layer.draw.connect(_draw_layer)
	_layer.gui_input.connect(_layer_input)
	_layer.focus_entered.connect(_layer.queue_redraw)
	_layer.focus_exited.connect(_layer.queue_redraw)
	_map.add_child(_layer)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(380, 0)
	_side.add_theme_constant_override("separation", 10)
	row.add_child(_side)
	var sp := PanelContainer.new()
	_side.add_child(sp)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	sp.add_child(sv)
	var nl := UI.label(Loc.t("on_pin_find") % Loc.pick(r["name"]), 30, UI.RED)
	nl.custom_minimum_size = Vector2(340, 0)
	sv.add_child(nl)
	_hint = UI.label(Loc.t("on_pin_tap"), 19, Color(UI.INK, 0.75))
	_hint.custom_minimum_size = Vector2(340, 0)
	_side.add_child(_hint)
	_confirm = UI.primary(UI.button(Loc.t("on_pin_confirm"), confirm, Vector2(0, 56)))
	_confirm.disabled = true
	_side.add_child(_confirm)
	_focus.call_deferred(_layer)


func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		c.grab_focus()


## Put the pin at a pixel of the map layer (clamped). False when no round is open for answers.
func place_pin(px: Vector2) -> bool:
	if answered or finished or _layer == null or mode != "pin":
		return false
	var sz := _layer.size
	pin = Vector2(clampf(px.x, 0.0, sz.x), clampf(px.y, 0.0, sz.y))
	_confirm.disabled = false
	_hint.text = Loc.t("on_pin_placed")
	_layer.queue_redraw()
	return true


func nudge(delta: Vector2) -> bool:
	if answered or finished or _layer == null:
		return false
	var at := pin if pin.x >= 0.0 else _layer.size * 0.5
	return place_pin(at + delta)


func _layer_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if place_pin(e.position):
			_layer.accept_event()
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not answered:
		place_pin(e.position)
	elif e is InputEventKey and e.pressed:
		var mul := 4.0 if e.shift_pressed else 1.0
		var d := Vector2.ZERO
		if e.is_action("ui_left"):
			d = Vector2.LEFT
		elif e.is_action("ui_right"):
			d = Vector2.RIGHT
		elif e.is_action("ui_up"):
			d = Vector2.UP
		elif e.is_action("ui_down"):
			d = Vector2.DOWN
		if d != Vector2.ZERO:
			nudge(d * STEP * mul)
			_layer.accept_event()
		elif e.is_action("ui_accept"):
			if answered:
				next_pin()
			else:
				confirm()
			_layer.accept_event()


## Score the pin. Returns {id, km, stars, points} or {} when there is nothing to score.
func confirm() -> Dictionary:
	if answered or finished or mode != "pin" or pin.x < 0.0 or idx >= rounds.size():
		return {}
	answered = true
	var r: Dictionary = rounds[idx]
	var dist := MG.pin_km(pin, _layer.size, r)
	var st := MG.stars(dist, r["uncertain"])
	var pts := MG.points(dist, r["uncertain"])
	total_points += pts
	_score_lbl.text = Loc.t("on_pin_score") % total_points
	if pts > 0:
		Shell.bump(_score_lbl)
	if st > 0:
		close_count += 1
		_mark("on_pin", str(r["id"]))
		Sfx.play("good")
	else:
		Sfx.play("bad")
	_show_pin_feedback(r, dist, st)
	return {"id": r["id"], "km": dist, "stars": st, "points": pts}


func _show_pin_feedback(r: Dictionary, dist: float, st: int) -> void:
	_layer.queue_redraw()
	_confirm.visible = false
	_hint.visible = false
	var panel := PanelContainer.new()
	_side.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(UI.stars(st, 30))
	var key := "on_pin_great" if st == 3 else ("on_pin_good" if st == 2 else ("on_pin_ok" if st == 1 else "on_pin_miss"))
	var msg := UI.label(Loc.t(key) % int(round(dist)), 22, UI.GREEN if st > 0 else UI.RED)
	msg.custom_minimum_size = Vector2(340, 0)
	v.add_child(msg)
	var where := UI.label(Loc.t("on_pin_clue") % ON.now_text(r["item"], Loc.lang), 19)
	where.custom_minimum_size = Vector2(340, 0)
	v.add_child(where)
	var last := idx + 1 >= rounds.size()
	_next_btn = UI.primary(UI.button(Loc.t("on_finish") if last else Loc.t("on_pin_next"), next_pin, Vector2(0, 56)))
	_side.add_child(_next_btn)
	_focus.call_deferred(_layer)


func next_pin() -> bool:
	if not answered or finished:
		return false
	idx += 1
	if idx >= rounds.size():
		_show_pin_result()
	else:
		_show_pin_round()
	return true


func _show_pin_result() -> void:
	finished = true
	Save.set_v("on_runs", int(Save.get_v("on_runs", 0)) + 1)
	Save.save()
	var n := rounds.size()
	var won := close_count * 2 >= n
	_finish({"won": won, "head": Loc.t("on_pin_score") % total_points, "score": total_points, "score_fmt": "%d/" + str(n * 100),
		"seal": Shell.tier(won, false, close_count, n), "stats": [Loc.t("on_pin_total") % [total_points, n * 100, close_count, n]],
		"learn": rounds.map(func(r: Dictionary) -> String: return _pair(r["item"]))})


func _draw_layer() -> void:
	if _layer == null or idx >= rounds.size() or mode != "pin":
		return
	var sz := _layer.size
	if _layer.has_focus():
		_layer.draw_rect(Rect2(Vector2.ZERO, sz).grow(-3), UI.GOLD, false, 3.0)
	var r: Dictionary = rounds[idx]
	if answered:
		var at := MG.project(r["lat"], r["lon"], sz)
		var mul := MG.UNCERTAIN_MUL if r["uncertain"] else 1.0
		var rad := MG.TOL[0] * mul * MG.px_per_km(sz)
		_layer.draw_circle(at, rad, Color(UI.GREEN, 0.25))
		_layer.draw_arc(at, rad, 0.0, TAU, 48, UI.GREEN, 2.0, true)
		if pin.x >= 0.0:
			_layer.draw_line(pin, at, UI.INK, 2.0, true)
		_layer.draw_circle(at, 8.0, UI.RED)
		_layer.draw_arc(at, 8.0, 0.0, TAU, 20, UI.INK, 2.0, true)
	if pin.x >= 0.0:
		_layer.draw_circle(pin + Vector2(2, 2), 10.0, Color(0, 0, 0, 0.25))
		_layer.draw_circle(pin, 10.0, UI.INDIGO)
		_layer.draw_arc(pin, 10.0, 0.0, TAU, 20, UI.PAPER, 2.5, true)
		_layer.draw_line(pin - Vector2(16, 0), pin + Vector2(16, 0), UI.INK, 1.5)
		_layer.draw_line(pin - Vector2(0, 16), pin + Vector2(0, 16), UI.INK, 1.5)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if mode == "quiz" and not answered and not finished and not _opts.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_4:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_4:
			n = k - KEY_KP_1
		if n >= 0:
			choose(n)
			get_viewport().set_input_as_handled()
	elif mode == "quiz" and answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()
