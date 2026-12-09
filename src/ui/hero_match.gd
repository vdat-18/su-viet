extends Control
## "Em giống nhân vật lịch sử nào?": 8 everyday-life questions, one per screen, then a result card with the
## closest historical figure (and a second one), why, two recorded facts, a link to the people page, a share
## button and a reminder that it is only a fun game. Static screen: no _process, no per-frame drawing.
## Logic: src/core/hero_match.gd. Data: src/data/hero_match.json (AI draft, check: true). Save key: hero_match.
## Args: back (scene to return to, default "explore").

const Core := preload("res://src/core/hero_match.gd")
const WebShare := preload("res://src/core/webshare.gd")

var args: Dictionary = {}
var _d: Dictionary = {}
var _box: VBoxContainer
var _scroll: ScrollContainer
var _answers: Array = []
var _msg: Label
var _last_result: Dictionary = {}


func _ready() -> void:
	_d = Core.load_all()
	var content := UI.page(self, Loc.t("hm_title"), str(args.get("back", "explore")))
	content.add_theme_constant_override("separation", 8)
	if Core.questions(_d).is_empty() or Core.heroes(_d).is_empty():
		content.add_child(UI.label(Loc.t("hm_empty"), 26, UI.RED))
		return
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 12)
	_scroll.add_child(_box)
	show_intro()


func _wide() -> bool:
	return get_viewport_rect().size.x >= 700.0


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	_msg = null


## Text in the chosen language, and the other one beneath it in bilingual mode.
func _add_text(into: Control, d: Dictionary, size: int, col: Color = UI.INK) -> void:
	into.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and Loc.pick(d, Loc.other()) != "":
		into.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 4, 15), Color(UI.INK, 0.7)))


func _name(id: String) -> String:
	return Loc.pick(Core.hero(_d, id))


# ---- intro ------------------------------------------------------------------------------------------

func show_intro() -> void:
	_clear()
	_answers = []
	_box.add_child(UI.label(Loc.t("hm_intro"), 22))
	var sv := Core.saved(Save)
	var last := Core.hero(_d, str(sv.get("last", "")))
	if not last.is_empty():
		_box.add_child(UI.label(Loc.t("hm_last") % Loc.pick(last), 20, UI.INDIGO))
	_box.add_child(UI.label(Loc.t("hm_met") % [Core.found(Save).size(), Core.heroes(_d).size()], 18, Color(UI.INK, 0.7)))
	var b := UI.primary(UI.button(Loc.t("hm_start"), start, Vector2(0, 68)))
	b.name = "Start"
	_box.add_child(b)
	_box.add_child(UI.label(Loc.t("hm_draft"), 16, Color(UI.INK, 0.65)))


# ---- questions --------------------------------------------------------------------------------------

func start() -> void:
	_answers = []
	_show_question()


func _show_question() -> void:
	_clear()
	var qs := Core.questions(_d)
	var i := _answers.size()
	var q: Dictionary = qs[i]
	_box.add_child(UI.label(Loc.t("hm_q_head") % [i + 1, qs.size()], 22, UI.RED))
	var bar := ProgressBar.new()
	bar.name = "Progress"
	bar.min_value = 0
	bar.max_value = qs.size()
	bar.value = i + 1
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	_box.add_child(bar)
	_add_text(_box, q, 26, UI.INDIGO)
	var grid := GridContainer.new()
	grid.columns = 2 if _wide() else 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	var opts: Array = q["answers"]
	for k in opts.size():
		var o: Dictionary = opts[k]
		var txt := Loc.pick(o)
		if Loc.bilingual and Loc.pick(o, Loc.other()) != "":
			txt += "\n" + Loc.pick(o, Loc.other())
		var b := UI.button(txt, answer.bind(k), Vector2(0, 72))
		b.name = "Answer%d" % k
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)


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
	_box.add_child(UI.label(Loc.t("hm_result_head"), 22, UI.RED))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), UI.RED, 12, 3, 14))
	_box.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var nm := UI.label(Loc.pick(h), 36, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true)
	nm.name = "HeroName"
	v.add_child(nm)
	if Loc.bilingual:
		v.add_child(UI.label(Loc.pick(h, Loc.other()), 22, Color(UI.INK, 0.7)))
	if fresh:
		v.add_child(UI.label("* " + Loc.t("hm_new"), 18, UI.GREEN))
	v.add_child(UI.label(_why_text(r["why"]), 20, UI.INDIGO))
	v.add_child(UI.label(Core.text(h, "facts", Loc.lang), 20))
	if Loc.bilingual:
		v.add_child(UI.label(Core.text(h, "facts", Loc.other()), 17, Color(UI.INK, 0.7)))
	var second := Core.hero(_d, str(r["second"]))
	if not second.is_empty():
		var s := UI.label(Loc.t("hm_second") % Loc.pick(second), 20, Color(UI.INK, 0.85))
		s.name = "Second"
		_box.add_child(s)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	_box.add_child(row)
	if str(h.get("person", "")) != "":
		var ob := UI.button(Loc.t("hm_open"), _open_person.bind(str(h["person"])), Vector2(220, 60))
		ob.name = "Open"
		row.add_child(ob)
	var sb := UI.button(Loc.t("hm_share"), _share, Vector2(220, 60))
	sb.name = "Share"
	row.add_child(sb)
	var ab := UI.primary(UI.button(Loc.t("hm_again"), start, Vector2(220, 60)))
	ab.name = "Again"
	row.add_child(ab)
	_msg = UI.label("", 18, UI.GREEN)
	_box.add_child(_msg)
	_box.add_child(UI.label(Loc.t("hm_fun"), 18, Color(UI.INK, 0.85)))
	_box.add_child(UI.label(Loc.t("hm_draft"), 16, Color(UI.INK, 0.65)))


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
	if _msg != null:
		_msg.text = Loc.t("hm_share_done") if r == "shared" else Loc.t("hm_share_copied")
