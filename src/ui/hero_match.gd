extends Control
## "Em giống nhân vật lịch sử nào?": 8 everyday-life questions, one per screen, then a result card with the
## closest historical figure (and a second one), why, two recorded facts, a link to the people page, a share
## button and a reminder that it is only a fun game. Static screen: no _process, no per-frame drawing.
## Logic: src/core/hero_match.gd. Data: src/data/hero_match.json (AI draft, check: true). Save key: hero_match.
## Args: back (scene to return to, default "explore").

const Core := preload("res://src/core/hero_match.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const Map := preload("res://src/ui/vnmap.gd")  # strings of the people page
const WebShare := preload("res://src/core/webshare.gd")

var args: Dictionary = {}
var _d: Dictionary = {}
var _box: VBoxContainer
var _answers: Array = []
var _msg: Label
var _last_result: Dictionary = {}


func _ready() -> void:
	_d = Core.load_all()
	_box = Shell.open(self, Loc.t("hm_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("hm_intro"), Loc.t("hm_fun")])})
	if Core.questions(_d).is_empty() or Core.heroes(_d).is_empty():
		Shell.intro(_box, {"steps": [Loc.t("hm_empty")]})
		return
	show_intro()


func _wide() -> bool:
	return get_viewport_rect().size.x >= 700.0


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_msg = null


func _name(id: String) -> String:
	return Loc.pick(Core.hero(_d, id))


# ---- intro ------------------------------------------------------------------------------------------

func show_intro() -> void:
	_clear()
	_answers = []
	var met := Core.found(Save).size()
	var all := Core.heroes(_d).size()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	var last := Core.hero(_d, str(Core.saved(Save).get("last", "")))
	if not last.is_empty():
		vb.add_child(UI.heading(Loc.t("hm_last") % Loc.pick(last), UI.T_BODY, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hm_met") % [met, all], UI.T_CAPTION, UI.INK))
	vb.add_child(UI.pips(met, all, 24))
	Shell.intro(_box, {"steps": Shell.steps([Loc.t("hm_intro")]), "body": UI.card(vb, "gold" if met > 0 else ""),
		"seal": "" if met == 0 else ("best" if met >= all else "done"), "note": Loc.t("hm_draft"),
		"start_text": Loc.t("hm_start"), "start": start})


# ---- questions --------------------------------------------------------------------------------------

func start() -> void:
	_answers = []
	_show_question()


func _show_question() -> void:
	_clear()
	var qs := Core.questions(_d)
	var i := _answers.size()
	var q: Dictionary = qs[i]
	Shell.stat(_box, "question", "people").text = Loc.t("hm_q_head") % [i + 1, qs.size()]
	var wide := _wide()
	var low := get_viewport_rect().size.y < 600.0
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(sc)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3 if low else UI.S5)
	var sheet := UI.panel(vb)
	sheet.custom_minimum_size.x = minf(1040.0, get_viewport_rect().size.x - 104.0)
	cc.add_child(sheet)
	var steps := UI.pips(i + 1, qs.size(), 26)
	steps.name = "Progress"
	steps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(steps)
	var ask := UI.heading(Loc.pick(q), UI.T_H2, UI.INDIGO)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ask)
	if Loc.bilingual and Loc.pick(q, Loc.other()) != "":
		vb.add_child(UI.label(Loc.pick(q, Loc.other()), UI.T_BODY, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UI.S4)
	grid.add_theme_constant_override("v_separation", UI.S4)
	vb.add_child(grid)
	var opts: Array = q["answers"]
	for k in opts.size():
		var o: Dictionary = opts[k]
		var txt := Loc.pick(o)
		if Loc.bilingual and Loc.pick(o, Loc.other()) != "":
			txt += "\n" + Loc.pick(o, Loc.other())
		var b := UI.button(txt, answer.bind(k), Vector2(0, 72 if low else 116))
		b.name = "Answer%d" % k
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.tone(b, ["gold", "jade", "red", "indigo"][k % 4])
		grid.add_child(b)
		if k == 0:
			b.grab_focus()
	UI.enter(sheet)


func answer(k: int) -> void:
	var qs := Core.questions(_d)
	if _answers.size() >= qs.size():
		return
	_answers.append(k)
	if _answers.size() < qs.size():
		_show_question()
	else:
		_show_result()


# ---- result -----------------------------------------------------------------------------------------

func _show_result() -> void:
	_clear()
	var r := Core.result(_d, _answers)
	_last_result = r
	var h := Core.hero(_d, str(r["hero"]))
	var fresh := Core.record(Save, str(r["hero"]), str(r["second"]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S5)
	var art := _episode_art(str(h.get("person", "")))
	if art != null:
		row.add_child(art)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", UI.S2)
	row.add_child(v)
	var nm := UI.heading(Loc.pick(h), UI.T_H1)
	nm.name = "HeroName"
	v.add_child(nm)
	if Loc.bilingual:
		v.add_child(UI.label(Loc.pick(h, Loc.other()), UI.T_BODY, UI.INK_SOFT))
	if fresh:
		var tag := UI.badge(Loc.t("hm_new"), "green")
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(tag)
	v.add_child(UI.heading(_why_text(r["why"]), UI.T_BODY, UI.INDIGO))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", UI.S3)
	_msg = UI.heading("", UI.T_BODY, UI.GREEN)
	_msg.visible = false
	body.add_child(_msg)
	body.add_child(row)
	var facts := VBoxContainer.new()
	facts.add_child(UI.label(Core.text(h, "facts", Loc.lang), UI.T_BODY))
	if Loc.bilingual:
		facts.add_child(UI.label(Core.text(h, "facts", Loc.other()), UI.T_CAPTION, UI.INK_SOFT))
	body.add_child(UI.card(facts))
	var second := Core.hero(_d, str(r["second"]))
	if not second.is_empty():
		var s := UI.label(Loc.t("hm_second") % Loc.pick(second), UI.T_BODY, UI.INK)
		s.name = "Second"
		body.add_child(s)
	var buttons: Array = []
	if str(h.get("person", "")) != "":
		buttons.append([Loc.t("hm_open"), _open_person.bind(str(h["person"])), "quiet", "Open"])
	buttons.append([Loc.t("hm_share"), _share, "", "Share"])
	buttons.append([Loc.t("hm_again"), start, "primary", "Again"])
	Shell.finish(_box, {"won": true, "head": Loc.t("hm_result_head"), "seal": "good" if fresh else "done", "body": body,
		"note": Loc.t("hm_fun") + " " + Loc.t("hm_draft"), "buttons": buttons})


## Picture of the figure's episode, with the note that it is not a portrait; null when there is none.
func _episode_art(pid: String) -> Control:
	if pid == "":
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/people.json"))
	var ep := ""
	for p: Dictionary in (parsed.get("people", []) if parsed is Dictionary else []):
		if str(p["id"]) == pid:
			ep = str(p["episode"])
	var key := str((Data.episode(ep).get("art", {}) as Dictionary).get("card", ""))
	var tex: Texture2D = Fx.tex_thumb(key, 512) if key != "" else null
	if tex == null:
		return null
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel", UI.box(UI.PAPER_LIGHT, UI.INK, 4, 3, 9))
	mat.custom_minimum_size = Vector2(270, 180)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mat.add_child(pic)
	var vb := VBoxContainer.new()
	vb.add_child(mat)
	vb.add_child(UI.label(Map.s("people_art"), UI.T_MICRO, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.custom_minimum_size.x = 270
	return vb


func _why_text(ids: Array) -> String:
	if ids.is_empty():
		return Loc.t("hm_why_none")
	var names: Array[String] = []
	for id in ids:
		names.append(str(Core.trait_dict(_d, str(id)).get(Loc.lang, "")))
	return Loc.t("hm_why") % Loc.t("hm_why_and").join(names)


func _open_person(pid: String) -> void:
	Fx.goto("people", {"person": pid, "back": "hero_match"})


func _share() -> void:
	var text := Loc.t("hm_share_text") % _name(str(_last_result.get("hero", "")))
	var r := WebShare.share(text)
	if r == "":
		DisplayServer.clipboard_set(text)
		r = "copied"
	if _msg == null:
		return
	_msg.text = Loc.t("hm_share_done") if r == "shared" else Loc.t("hm_share_copied")
	_msg.visible = true
	await get_tree().process_frame
	var up: Node = _msg
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(_msg)
