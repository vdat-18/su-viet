extends Control
## "Trieu dinh" (royal court): a Reigns-style one-thumb decision game in four settings (Ngo-Dinh-Tien Le, Ly, Tran, early Le).
## A card = a situation; swipe it left/right (or the two big buttons, or the left/right arrow keys). Four meters (Dan, Quan, Kho, Uy):
## any at 0 or full ends the reign with an epilogue + "what was real" list. Survive 40 cards to win and unlock the lessons screen.
## Static drawing: the meters are redrawn only when a card is answered; a tween runs only while a card is flying off / snapping back.
## Logic: src/core/court_logic.gd. Data: src/data/court_swipe.json (AI draft, needs a teacher's review).
## Save keys: tdn_best {set: cards}, tdn_wins {set: n}, tdn_endings {ending id: 1}.
## Args: back (scene to return to, default "explore"), set (set id: start that reign directly), seed (int).

const Shell := preload("res://src/ui/game_shell.gd")
const CT := preload("res://src/core/court_logic.gd")
const SWIPE_FRAC := 0.28
const C_PAPER := Color(0.97, 0.92, 0.8)


## The four meters, with the "impact size" dots of the last choice under them.
class Meters extends Control:
	var m: Array = [50, 50, 50, 50]
	var fx: Array = [0, 0, 0, 0]
	var names: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(0, 52)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var w := size.x / 4.0
		for i in 4:
			var x := i * w
			var r := Rect2(x + 6.0, 24.0, w - 12.0, 14.0)
			var v := int(m[i])
			var danger := v <= CT.DANGER_LO or v >= CT.DANGER_HI
			draw_rect(r, Color(UI.INK, 0.15))
			var fill := clampf(float(v) / 100.0, 0.0, 1.0)
			draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), UI.RED if danger else UI.GREEN)
			draw_rect(r, UI.INK, false, 2.0)
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.position.x + r.size.x * 0.5, r.end.y), UI.INK_SOFT, 1.0)
			var nm := str(names[i]) if i < names.size() else ""
			draw_string(UI.FONT_STRONG, Vector2(x + 6.0, 18.0), nm + (" !" if danger else ""), HORIZONTAL_ALIGNMENT_LEFT, w - 12.0, 18, UI.RED if danger else UI.INK)
			var n := absi(int(fx[i]))
			for k in n:
				draw_circle(Vector2(x + w * 0.5 + (k - (n - 1) * 0.5) * 14.0, 47.0), 4.5, UI.INK)


var args: Dictionary = {}
var s: Dictionary = {}
var set_id := ""
var mode := "home"
var _body: VBoxContainer
var _meters: Meters
var _stage: Control
var _card: PanelContainer
var _tag: Label
var _who: Label
var _txt: Label
var _hint: Label
var _content: VBoxContainer
var _turn: Label          # in the score plaque
var _btn_l: Button
var _btn_r: Button
var _dx := 0.0
var _drag := false
var _busy := false


func _ready() -> void:
	Sfx.music("story")
	_content = Shell.open(self, Loc.t("tdn_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("tdn_intro"), Loc.t("tdn_intro2")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	_content.add_child(_body)
	if CT.settings().is_empty():
		_body.add_child(UI.label(Loc.t("tdn_empty"), 26, UI.RED))
		return
	if args.has("set"):
		start_reign(str(args["set"]), int(args.get("seed", 0)))
	else:
		_show_home()


func _clear() -> void:
	_meters = null
	_stage = null
	_card = null
	_btn_l = null
	_btn_r = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(k: String) -> Dictionary:
	return CT.sanitize_map(Save.get_v(k, {}))


## True when every visible button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


func _button_column(min_w: float) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size.x = min_w
	vb.add_theme_constant_override("separation", UI.S3)
	return vb


## Room for the focus ring and the lower edge of buttons inside a card.
func _ring_room(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		m.add_theme_constant_override("margin_" + str(side[0]), side[1])
	m.add_child(c)
	return m


# ---- home ------------------------------------------------------------------------------------------

func _show_home() -> void:
	mode = "home"
	_clear()
	var list := _button_column(420.0)
	list.add_child(UI.heading(Loc.t("tdn_pick"), UI.T_H3, UI.INDIGO))
	var best := _map("tdn_best")
	var wins := _map("tdn_wins")
	var won_all := true
	for sd: Dictionary in CT.settings():
		var id := str(sd["id"])
		won_all = won_all and int(wins.get(id, 0)) > 0
		var txt: String = Loc.t("tdn_set_line") % [Loc.pick(sd["name"]), str(sd["period"]), int(best.get(id, 0)), CT.TARGET, int(wins.get(id, 0))]
		var b := UI.button(txt + "\n" + Loc.pick(sd["intro"]), func(): start_reign(id, int(Time.get_ticks_msec())), Vector2(0, 80))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
	var more := _button_column(0.0)
	var found := _map("tdn_endings").size()
	var gb := UI.button(Loc.t("tdn_gallery_btn") % [found, CT.endings().size()], _show_gallery, Vector2(0, 60))
	var open := CT.lesson_unlocked(wins)
	var lb := UI.button(Loc.t("tdn_lesson_btn" if open else "tdn_lesson_locked"), _show_lesson, Vector2(0, 60))
	lb.disabled = not open
	for b: Button in [gb, lb]:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		more.add_child(b)
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("tdn_intro"), Loc.t("tdn_intro2")]), "extra": _ring_room(list), "aside": _ring_room(more),
		"wide": true, "note": Loc.t("tdn_draft"), "seal": "best" if won_all else ("done" if open else "")})


# ---- playing ---------------------------------------------------------------------------------------

func start_reign(id: String, seed_v: int = 0) -> void:
	set_id = id
	s = CT.new_reign(id, seed_v)
	mode = "play"
	_busy = false
	_build_play()
	_show_card()


func _build_play() -> void:
	_clear()
	_meters = Meters.new()
	_meters.names = CT.data()["meters"].map(func(d): return Loc.pick(d))
	_body.add_child(_meters)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	_btn_l = UI.button("", func(): choose("L"), Vector2(150, 56))
	_btn_r = UI.primary(UI.button("", func(): choose("R"), Vector2(150, 56)))
	for b in [_btn_l, _btn_r]:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(136, 80)
	row.add_child(_btn_l)
	_stage = Control.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(200, 120)
	_stage.clip_contents = true
	_stage.resized.connect(_layout)
	row.add_child(_stage)
	row.add_child(_btn_r)
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.gui_input.connect(_card_input)
	_card.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)   # texts wrap only once they have a width
	_stage.add_child(_card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(vb)
	_tag = UI.label("", UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_who = UI.heading("", UI.T_H3)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_txt = UI.label("", UI.T_BODY_L, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hint = UI.label(" ", UI.T_BODY, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	for l in [_tag, _who, _txt, _hint]:
		(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l)
	_turn = Shell.stat(_content, "turn", "coin")
	_layout()


func _layout() -> void:
	if _card == null or _stage == null:
		return
	var w := minf(_stage.size.x, 760.0)
	_card.size = Vector2(w, _stage.size.y)
	_card.position = Vector2((_stage.size.x - w) * 0.5 + _dx, 0.0)
	_card.rotation = clampf(_dx / maxf(_stage.size.x, 1.0), -0.3, 0.3) * 0.25
	_card.pivot_offset = Vector2(w * 0.5, _stage.size.y)


func _show_card() -> void:
	var c := CT.card(str(s["cur"]))
	if c.is_empty():
		return
	_dx = 0.0
	_hint.text = " "
	_hint.modulate.a = 1.0
	_who.text = Loc.pick(c["who"])
	_tag.text = Loc.t("tdn_illus_tag" if bool(c.get("illus", false)) else "tdn_real_tag")
	_txt.text = Loc.pick(c["text"])
	_btn_l.text = Loc.pick(c["L"]["t"])
	_btn_r.text = Loc.pick(c["R"]["t"])
	_turn.text = Loc.t("tdn_turn") % [int(s["turn"]) + 1, CT.TARGET]
	_meters.m = (s["m"] as Array).duplicate()
	_meters.fx = (s["last_fx"] as Array).duplicate()
	_meters.queue_redraw()
	_layout()


## Answer the current card ("L" = decline / left, "R" = accept / right).
func choose(side: String) -> void:
	if mode != "play" or bool(s.get("over", true)) or _busy:
		return
	var res := CT.choose(s, side)
	if res.is_empty():
		return
	_dx = 0.0
	if bool(res["dead"]) or bool(res["win"]):
		_finish()
	else:
		Sfx.play("click")
		_show_card()
		Shell.bump(_turn)


func _card_input(e: InputEvent) -> void:
	if mode != "play" or _busy:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
		if not e.pressed:
			_release()
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_dx += (e as InputEventMouseMotion).relative.x
		_layout()
		var side := "R" if _dx > 0.0 else "L"
		var c := CT.card(str(s["cur"]))
		_hint.text = Loc.pick(c[side]["t"])
		_hint.modulate.a = clampf(absf(_dx) / (_stage.size.x * SWIPE_FRAC), 0.15, 1.0)
		accept_event()


func _set_dx(v: float) -> void:
	_dx = v
	_layout()


func _release() -> void:
	if _stage == null:
		return
	var lim := _stage.size.x * SWIPE_FRAC
	if absf(_dx) >= lim:
		var side := "R" if _dx > 0.0 else "L"
		_busy = true
		var tw := create_tween()
		tw.tween_method(_set_dx, _dx, signf(_dx) * _stage.size.x, 0.15)
		tw.finished.connect(func():
			_busy = false
			choose(side))
	else:
		_busy = true
		var tw2 := create_tween()
		tw2.tween_method(_set_dx, _dx, 0.0, 0.12)
		tw2.finished.connect(func():
			_busy = false
			_hint.text = " ")


func _input(e: InputEvent) -> void:
	if mode != "play" or _busy or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.is_action("ui_left"):
		choose("L")
		get_viewport().set_input_as_handled()
	elif e.is_action("ui_right"):
		choose("R")
		get_viewport().set_input_as_handled()


# ---- result ----------------------------------------------------------------------------------------

func _finish() -> void:
	var r := CT.record(Save.get_v("tdn_best", {}), Save.get_v("tdn_wins", {}), Save.get_v("tdn_endings", {}), s)
	Save.set_v("tdn_best", r["best"])
	Save.set_v("tdn_wins", r["wins"])
	Save.set_v("tdn_endings", r["endings"])
	Save.save()
	_show_result(bool(r["new_best"]), bool(r["new_end"]))


func _show_result(new_best: bool, new_end: bool) -> void:
	mode = "result"
	_clear()
	var sd := CT.setting(set_id)
	var win := bool(s["win"])
	var turns := int(s["turn"])
	var best := int(_map("tdn_best").get(set_id, 0))
	var lines: Array = [Loc.pick(sd["name"]) + ": " + Loc.t("tdn_result_line") % [turns, CT.TARGET, best]]
	if win:
		lines.append(Loc.t("tdn_win_text"))
	else:
		var en := CT.ending(str(s["end_id"]))
		var mname := Loc.pick(CT.data()["meters"][int(en.get("meter", 0))])
		lines.append(Loc.t("tdn_dir_hi" if str(en.get("dir", "lo")) == "hi" else "tdn_dir_lo") % mname)
		lines.append(Loc.t("tdn_epi_game") + ": " + Loc.pick(en))
	lines.append(Loc.t("tdn_epi_real") + ": " + Loc.pick(sd["end_real"]))
	if new_end:
		lines.append(Loc.t("tdn_new_end"))
	var real: Array = []
	var made_up := VBoxContainer.new()   # what the game imagined stays apart from what happened
	made_up.add_theme_constant_override("separation", UI.S2)
	made_up.add_child(UI.heading(Loc.t("tdn_facts_ill"), UI.T_H3, UI.INDIGO))
	for f: Dictionary in CT.facts_sorted(CT.reign_facts(s)):
		if bool(f["illus"]):
			made_up.add_child(UI.label(Loc.pick(f["fact"]), UI.T_CAPTION, UI.INK_SOFT))
		else:
			real.append(f["fact"])
	var spec := {"won": win, "head": Loc.t("tdn_win" if win else "tdn_lose"), "score": turns, "score_fmt": "%d/" + str(CT.TARGET),
		"new_best": new_best, "best": Loc.t("tdn_new_best") if new_best else "", "stats": lines,
		"learn_title": Loc.t("tdn_facts"), "learn": real, "note": Loc.t("tdn_draft"),
		"buttons": [[Loc.t("tdn_home"), _show_home, "quiet"],
			[Loc.t("tdn_again"), func(): start_reign(set_id, int(Time.get_ticks_msec())), "primary", "Again"]]}
	if made_up.get_child_count() > 1:
		spec["body"] = UI.card(made_up)
	else:
		made_up.free()
	Shell.finish(_body, spec)


# ---- gallery of endings, lessons --------------------------------------------------------------------

func _show_gallery() -> void:
	mode = "gallery"
	_clear()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(UI.label(Loc.t("tdn_gallery_hint"), UI.T_CAPTION, UI.INK_SOFT))
	var found := _map("tdn_endings")
	for sd: Dictionary in CT.settings():
		vb.add_child(UI.heading(Loc.pick(sd["name"]), UI.T_H3, UI.INDIGO))
		for k in 8:
			var id := CT.ending_id(str(sd["id"]), k / 2, k % 2 == 1)
			var mname := Loc.pick(CT.data()["meters"][k / 2])
			var head: String = Loc.t("tdn_dir_hi" if k % 2 == 1 else "tdn_dir_lo") % mname
			if found.has(id):
				vb.add_child(UI.label(head + ": " + Loc.pick(CT.ending(id)), UI.T_CAPTION, UI.INK))
			else:
				vb.add_child(UI.label(head + ": " + Loc.t("tdn_unknown"), UI.T_CAPTION, UI.INK_SOFT))
	_reading_card(Loc.t("tdn_gallery_title"), vb, "")


func _reading_card(head: String, page: Control, note: String) -> void:
	Shell.finish(_body, {"head": head, "body": page, "note": note, "buttons": [[Loc.t("tdn_home"), _show_home, "primary"]]})


func _show_lesson() -> void:
	mode = "lesson"
	_clear()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(UI.label(Loc.t("tdn_lesson_intro"), UI.T_BODY, UI.INK))
	for sd: Dictionary in CT.settings():
		vb.add_child(UI.heading(Loc.pick(sd["name"]) + " (" + str(sd["period"]) + ")", UI.T_H3, UI.INDIGO))
		vb.add_child(UI.label(Loc.t("tdn_lesson_end") + ": " + Loc.pick(sd["end_real"]), UI.T_BODY, UI.INK))
		for f in sd["facts"]:
			vb.add_child(UI.label("- " + Loc.pick(f), UI.T_CAPTION, UI.INK))
	_reading_card(Loc.t("tdn_lesson_title"), vb, Loc.t("tdn_draft"))
