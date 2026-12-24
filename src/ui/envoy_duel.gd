extends Control
## "Doi dap su than" (envoy duel): dialogue duel at foreign courts. Logic: src/core/envoy_duel_logic.gd.
## Home = scenario list (8, unlocked one after another) + help + easy-mode toggle + couplet card.
## Play = briefing, one information source, then 4-5 rounds with 3 replies; face and prestige bars.
## After a scenario: result with stars and the debrief card "Dieu co that" (documented vs traditional, sources).
## Keys: 1, 2, 3 pick a reply (or a source); Enter continues.
## Progress (Save): env_stars {id: best stars}, env_best {id: best prestige}, env_runs (int),
## env_assist (bool), env_seen_help (bool).
## Args: back (scene to return to, default "explore"), scenario (int, open that scenario directly).

const EV := preload("res://src/core/envoy_duel_logic.gd")

## Two bars: face (pips) and prestige (progress).
class Bar extends Control:
	var face := 0
	var face_max := 1
	var pres := 0
	var pres_max := 1

	func _init() -> void:
		custom_minimum_size = Vector2(300, 64)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var n := maxi(face_max, 1)
		var w := size.x
		var pw := minf(34.0, (w - 8.0) / n)
		for i in n:
			var r := Rect2(Vector2(4 + i * pw, 4), Vector2(pw - 4, 26))
			draw_rect(r, Color("b8321f") if i < face else Color(0.4, 0.3, 0.2, 0.25))
			draw_rect(r, Color(0.2, 0.12, 0.05, 0.6), false, 1.5)
		var bg := Rect2(Vector2(4, 38), Vector2(w - 8, 18))
		draw_rect(bg, Color(0.4, 0.3, 0.2, 0.25))
		var f := clampf(float(pres) / float(maxi(pres_max, 1)), 0.0, 1.0)
		draw_rect(Rect2(bg.position, Vector2(bg.size.x * f, bg.size.y)), Color("d9a12b"))
		draw_rect(bg, Color(0.2, 0.12, 0.05, 0.6), false, 1.5)

var args: Dictionary = {}
var s: Dictionary = {}
var si := -1
var _body: VBoxContainer
var _bar: Bar
var _face_l: Label
var _pres_l: Label
var _dossier_box: Control
var _dossier_btn: Button
var _reply_btns: Array = []
var _src_btns: Array = []
var _next_btn: Button
var _feedback: Control
var _stage := ""            # "home" | "brief" | "gather" | "round" | "feedback" | "result" | "couplet"
var _result_shown := false


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("env_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	if args.has("scenario"):
		open_scenario(int(args["scenario"]))
	else:
		_show_home()


func _clear() -> void:
	_stage = ""
	_bar = null
	_reply_btns.clear()
	_src_btns.clear()
	_next_btn = null
	_feedback = null
	_dossier_box = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _sid(i: int) -> String:
	return str(EV.scenario(i)["id"])


func stars_of(i: int) -> int:
	return int(_map("env_stars").get(_sid(i), 0))


func unlocked(i: int) -> bool:
	return i == 0 or stars_of(i - 1) >= 1


func assist_on() -> bool:
	return bool(Save.get_v("env_assist", false))


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("env_label_true") + "[/color]"
		"anecdote": return "[color=#a8761a]" + Loc.t("env_label_anecdote") + "[/color]"
		"legend": return "[color=#2b3a67]" + Loc.t("env_label_legend") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("env_label_disputed") + "[/color]"
	return label


func _bi(vb: Control, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 3, 14), Color(UI.INK, 0.65)))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_stage = "home"
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("env_intro"), 21, UI.INK))
	var n := EV.count()
	if n == 0:
		vb.add_child(UI.label(Loc.t("env_empty"), 24, UI.RED))
		return
	if not bool(Save.get_v("env_seen_help", false)):
		vb.add_child(_help_panel())
	var cleared := 0
	var total := 0
	for i in n:
		total += stars_of(i)
		if stars_of(i) >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("env_progress") % [cleared, n, total], 20, UI.INDIGO))
	if cleared == n:
		vb.add_child(UI.label(Loc.t("env_all_done"), 22, UI.GREEN))
	var cb := CheckButton.new()
	cb.text = Loc.t("env_assist")
	cb.button_pressed = assist_on()
	cb.custom_minimum_size = Vector2(0, 56)
	cb.toggled.connect(func(on: bool): set_assist(on))
	vb.add_child(cb)
	var first: Button = null
	for i in n:
		var sc: Dictionary = EV.scenario(i)
		var txt: String
		if unlocked(i):
			var tail := Loc.t("env_level_stars") % stars_of(i) if _map("env_stars").has(_sid(i)) else Loc.t("env_level_new")
			txt = Loc.t("env_level_btn") % [i + 1, Loc.pick(sc["name"]), tail]
		else:
			txt = Loc.t("env_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_scenario(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if first == null and not b.disabled:
			first = b
		if unlocked(i) and (i == n - 1 or not unlocked(i + 1)):
			first = b
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.add_child(UI.button(Loc.t("env_couplet_btn"), func(): _show_couplet(), Vector2(0, 56)))
	hb.add_child(UI.button(Loc.t("env_help_btn"), func(): _show_help(), Vector2(0, 56)))
	vb.add_child(hb)
	vb.add_child(UI.label(Loc.t("env_note"), 17, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


func set_assist(on: bool) -> void:
	Save.set_v("env_assist", on)
	Save.save()


func _help_panel() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(UI.label(Loc.t("env_help_title"), 22, UI.INDIGO))
	v.add_child(UI.label(Loc.t("env_help_body"), 18, UI.INK))
	v.add_child(UI.primary(UI.button(Loc.t("env_help_ok"), func(): dismiss_help(), Vector2(200, 56))))
	var pn := UI.panel(v)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pn


func dismiss_help() -> void:
	Save.set_v("env_seen_help", true)
	Save.save()
	_show_home()


func _show_help() -> void:
	Save.set_v("env_seen_help", false)
	_show_home()


func _show_couplet() -> void:
	_clear()
	_stage = "couplet"
	var vb := _scroll()
	var c: Dictionary = EV.couplet()
	vb.add_child(UI.label(Loc.pick(c.get("title", {})), 28, UI.INDIGO))
	var k := 1
	for st in c.get("steps", []):
		_bi(vb, st, 20, UI.INK)
		k += 1
	vb.add_child(UI.label(Loc.pick(c.get("note", {})), 18, UI.RED))
	var b := UI.primary(UI.button(Loc.t("env_couplet_back"), func(): _show_home(), Vector2(220, 60)))
	vb.add_child(b)
	b.grab_focus()


# ---- play ----------------------------------------------------------------------------------------

func open_scenario(i: int) -> void:
	if i < 0 or i >= EV.count():
		_show_home()
		return
	si = i
	s = EV.new_run(i, assist_on())
	_result_shown = false
	_show_brief()


func _dossier(include_note: bool) -> Control:
	var sc: Dictionary = EV.scenario(si)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(UI.label(Loc.t("env_brief_instr"), 18, UI.INDIGO))
	_bi(v, sc["instruction"], 18, UI.INK)
	v.add_child(UI.label(Loc.t("env_brief_mood"), 18, UI.INDIGO))
	_bi(v, sc["mood"], 18, UI.INK)
	v.add_child(UI.label(Loc.t("env_brief_note"), 18, UI.INDIGO))
	var g := int(s["gathered"])
	if g >= 0 and include_note:
		_bi(v, sc["gather"]["options"][g]["note"], 18, UI.INK)
	else:
		v.add_child(UI.label(Loc.t("env_brief_none"), 18, Color(UI.INK, 0.6)))
	var pn := UI.panel(v)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pn


func _show_brief() -> void:
	_clear()
	_stage = "brief"
	var sc: Dictionary = EV.scenario(si)
	var vb := _scroll()
	vb.add_child(UI.label("%s · %s" % [Loc.pick(sc["name"]), str(sc["year"])], 26, UI.INDIGO))
	vb.add_child(UI.rich(_label_text(str(sc["label"])), 20))
	_bi(vb, sc["setting"], 20, UI.INK)
	vb.add_child(UI.label(Loc.t("env_brief_title"), 22, UI.INDIGO))
	vb.add_child(_dossier(false))
	vb.add_child(UI.label(Loc.t("env_note"), 16, Color(UI.INK, 0.7)))
	var b := UI.primary(UI.button(Loc.t("env_start"), func(): _show_gather(), Vector2(320, 60)))
	vb.add_child(b)
	b.grab_focus()


func _show_gather() -> void:
	_clear()
	_stage = "gather"
	var sc: Dictionary = EV.scenario(si)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("env_gather_title"), 26, UI.INDIGO))
	_bi(vb, sc["gather"]["prompt"], 21, UI.INK)
	vb.add_child(UI.label(Loc.t("env_gather_pick"), 17, Color(UI.INK, 0.7)))
	var opts: Array = sc["gather"]["options"]
	for i in opts.size():
		var o: Dictionary = opts[i]
		var b := UI.button("%d. %s" % [i + 1, Loc.pick(o["text"])], func(): do_gather(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		_src_btns.append(b)
	vb.add_child(UI.label(Loc.t("env_keys"), 16, Color(UI.INK, 0.7)))
	if _src_btns.size() > 0:
		(_src_btns[0] as Button).grab_focus()


## Choose the information source i. Shows what it revealed, then "enter the audience".
func do_gather(i: int) -> String:
	if _stage != "gather":
		return "phase"
	var why := EV.gather(s, i)
	if why != "":
		return why
	var sc: Dictionary = EV.scenario(si)
	var o: Dictionary = sc["gather"]["options"][i]
	_clear()
	_stage = "gather_done"
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("env_gather_got") % Loc.pick(o["text"]), 22, UI.INDIGO))
	_bi(vb, o["note"], 21, UI.INK)
	var key := bool(o["key"])
	vb.add_child(UI.label(Loc.t("env_gather_key") if key else Loc.t("env_gather_off"), 20, UI.GREEN if key else UI.RED))
	Sfx.play("good" if key else "bad")
	var b := UI.primary(UI.button(Loc.t("env_go"), func(): _show_round(), Vector2(260, 60)))
	vb.add_child(b)
	b.grab_focus()
	return ""


func _show_round() -> void:
	_clear()
	_stage = "round"
	var sc: Dictionary = EV.scenario(si)
	var r := int(s["round"])
	var rd: Dictionary = sc["rounds"][r]
	var nr := EV.rounds_n(si)
	var vb := _scroll()
	vb.add_child(UI.label("%s · %s · %s" % [Loc.pick(sc["name"]), Loc.t("env_round") % [r + 1, nr], Loc.t("env_kind_" + str(rd["kind"]))], 20, UI.INDIGO))
	_bar = Bar.new()
	_bar.face_max = EV.face_start(si, bool(s["assist"]))
	vb.add_child(_bar)
	_face_l = UI.label("", 19, UI.RED)
	vb.add_child(_face_l)
	_pres_l = UI.label("", 19, UI.GOLD_TEXT)
	vb.add_child(_pres_l)
	_dossier_btn = UI.button(Loc.t("env_dossier"), func(): _toggle_dossier(), Vector2(0, 52))
	vb.add_child(_dossier_btn)
	_dossier_box = _dossier(true)
	_dossier_box.visible = false
	vb.add_child(_dossier_box)
	_bi(vb, rd["challenge"], 23, UI.INK)
	var reps: Array = rd["replies"]
	for i in reps.size():
		var rp: Dictionary = reps[i]
		var tag := Loc.t("env_trad_tag") if bool(rp.get("trad", false)) else ""
		var head := "%d. [%s]" % [i + 1, Loc.t("env_tone_" + str(rp["tone"]))]
		if tag != "":
			head += " (%s)" % tag
		var b := UI.button("%s %s" % [head, Loc.pick(rp["text"])], func(): pick(i), Vector2(0, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		_reply_btns.append(b)
	_feedback = VBoxContainer.new()
	(_feedback as VBoxContainer).add_theme_constant_override("separation", 6)
	vb.add_child(_feedback)
	vb.add_child(UI.label(Loc.t("env_keys"), 16, Color(UI.INK, 0.7)))
	_refresh()
	if _reply_btns.size() > 0:
		(_reply_btns[0] as Button).grab_focus()


func _toggle_dossier() -> void:
	if _dossier_box == null:
		return
	_dossier_box.visible = not _dossier_box.visible
	_dossier_btn.text = Loc.t("env_dossier_hide") if _dossier_box.visible else Loc.t("env_dossier")


func _refresh() -> void:
	if _bar == null:
		return
	_bar.face = maxi(int(s["face"]), 0)
	_bar.pres = int(s["pres"])
	_bar.pres_max = EV.max_pres(si)
	_bar.queue_redraw()
	_face_l.text = Loc.t("env_face") % int(s["face"])
	_pres_l.text = Loc.t("env_pres") % [int(s["pres"]), EV.max_pres(si)]


## Choose reply i of the current round. Returns the round result ({} when refused).
func pick(i: int) -> Dictionary:
	if _stage != "round" or s.is_empty():
		return {}
	var res := EV.choose(s, i)
	if res.is_empty():
		return res
	_stage = "feedback"
	var sc: Dictionary = EV.scenario(si)
	var rd: Dictionary = sc["rounds"][int(res["round"])]
	for b in _reply_btns:
		(b as Button).disabled = true
	(_reply_btns[i] as Button).modulate = Color(1.0, 0.85, 0.35)
	_refresh()
	var g := str(res["grade"])
	var msg := ""
	var col := UI.GREEN
	if g == "B":
		msg = Loc.t("env_res_best") % int(res["pres_d"])
		Sfx.play("good")
	elif g == "F":
		msg = Loc.t("env_res_fair") % [int(res["pres_d"]), -int(res["face_d"])]
		col = UI.GOLD_TEXT
		Sfx.play("bad")
	else:
		msg = Loc.t("env_res_poor") % -int(res["face_d"])
		col = UI.RED
		Sfx.play("bad")
	var fb := _feedback as VBoxContainer
	fb.add_child(UI.label(msg, 21, col))
	if g != "B":
		fb.add_child(UI.label(Loc.t("env_best_was") % (int(res["best"]) + 1), 18, UI.INK))
	fb.add_child(UI.label(Loc.t("env_why") % Loc.pick(rd["why"]), 19, UI.INK))
	if Loc.bilingual:
		fb.add_child(UI.label(Loc.pick(rd["why"], Loc.other()), 16, Color(UI.INK, 0.65)))
	var last := bool(s["finished"])
	_next_btn = UI.primary(UI.button(Loc.t("env_finish") if last else Loc.t("env_next"), func(): advance(), Vector2(260, 60)))
	fb.add_child(_next_btn)
	_next_btn.grab_focus()
	return res


## Continue after the feedback: next round, or the result when the run ended.
func advance() -> void:
	if _stage != "feedback":
		return
	if bool(s["finished"]):
		_finish()
	else:
		_show_round()


func _finish() -> void:
	var sc := EV.score(s)
	var st := EV.stars(s)
	var id := _sid(si)
	var stars_d: Dictionary = _map("env_stars").duplicate()
	var best_d: Dictionary = _map("env_best").duplicate()
	if int(stars_d.get(id, -1)) < st:
		stars_d[id] = st
	if int(best_d.get(id, -1)) < sc:
		best_d[id] = sc
	Save.set_v("env_stars", stars_d)
	Save.set_v("env_best", best_d)
	Save.set_v("env_runs", int(Save.get_v("env_runs", 0)) + 1)
	Save.save()
	_show_result(sc, st)


func _show_result(sc: int, st: int) -> void:
	_result_shown = true
	_clear()
	_stage = "result"
	var scn: Dictionary = EV.scenario(si)
	var won := bool(s["won"])
	var vb := _scroll()
	Sfx.play("win" if won else "lose")
	vb.add_child(UI.label(Loc.t("env_win") if won else Loc.t("env_lose"), 30, UI.GREEN if won else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("env_stars") % st, 26, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("env_score") % [sc, EV.max_pres(si), maxi(int(s["face"]), 0)], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var db: Dictionary = scn["debrief"]
	var fb := VBoxContainer.new()
	fb.add_theme_constant_override("separation", 6)
	fb.add_child(UI.label(Loc.t("env_debrief"), 22, UI.INDIGO))
	fb.add_child(UI.rich(_label_text(str(scn["label"])), 20))
	fb.add_child(UI.label(Loc.t("env_debrief_real") % Loc.pick(db["real"]), 19, UI.INK))
	fb.add_child(UI.label(Loc.t("env_debrief_trad") % Loc.pick(db["trad"]), 19, UI.INK))
	if Loc.bilingual:
		fb.add_child(UI.label(Loc.pick(db["real"], Loc.other()), 16, Color(UI.INK, 0.65)))
		fb.add_child(UI.label(Loc.pick(db["trad"], Loc.other()), 16, Color(UI.INK, 0.65)))
	fb.add_child(UI.label(Loc.t("env_sources") % "; ".join(PackedStringArray(db["sources"])), 15, Color(UI.INK, 0.7)))
	var pn := UI.panel(fb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(pn)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var focus_btn: Button = null
	if st >= 1 and si + 1 < EV.count():
		var nb := UI.primary(UI.button(Loc.t("env_next_scn"), func(): open_scenario(si + 1), Vector2(240, 60)))
		hb.add_child(nb)
		focus_btn = nb
	var rb := UI.button(Loc.t("env_retry"), func(): open_scenario(si), Vector2(200, 60))
	hb.add_child(rb)
	hb.add_child(UI.button(Loc.t("env_levels"), func(): _show_home(), Vector2(240, 60)))
	(focus_btn if focus_btn else rb).grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	var n := -1
	if k >= KEY_1 and k <= KEY_3:
		n = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_3:
		n = k - KEY_KP_1
	if n >= 0:
		if _stage == "round":
			pick(n)
			get_viewport().set_input_as_handled()
		elif _stage == "gather":
			do_gather(n)
			get_viewport().set_input_as_handled()
