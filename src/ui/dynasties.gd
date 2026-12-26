extends Control
## Gia phả triều đại: a scrollable chart of the Vietnamese dynasties and periods (src/data/dynasties.json)
## with a card for each one (years, capital, rulers, linked episodes / people / dictionary words)
## and an 8-question "who came next" quiz built from the same data.
## Args: back (scene to return to, default "explore"), id (period id to open first).
## The quiz never writes to the SRS or quiz log. Data is an AI draft: see docs/research/dynasties.md.

const Shell := preload("res://src/ui/game_shell.gd")
const DATA_FILE := "res://src/data/dynasties.json"
const PEOPLE_FILE := "res://src/data/people.json"
const QUIZ_LEN := 8
const OPTIONS := 4
const CARD_W := 320

var args: Dictionary = {}
var periods: Array = []                 # entries of dynasties.json, in chart order
var by_id: Dictionary = {}              # id -> entry
var _people: Dictionary = {}            # person id -> {name: {vi, en}}
var _btns: Dictionary = {}              # period id -> list button
var _cur := ""
var _draft := true                      # dynasties.json "check": AI draft until a teacher signs it off
var _list_scroll: ScrollContainer
var _detail_scroll: ScrollContainer
var _detail: VBoxContainer
var _foot: HBoxContainer
var _prev: Button
var _next: Button
var _pos: Label
# quiz state
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _in_quiz := false
var _opt_btns: Array[Button] = []
var _feedback: Label
var _go_next: Button
var _content: VBoxContainer
var _main: Control                      # chart and cards; steps aside for the end card
var _end: Control
var _score_lbl: Label                   # in the plaque
var _plaque_on := true


func _ready() -> void:
	load_data()
	var back: String = str(args.get("back", "explore"))
	var content := Shell.open(self, Loc.t("dyn_title"), back, {"help": Shell.steps([Loc.t("dyn_pick")])})
	_content = content
	content.add_theme_constant_override("separation", 8)
	if periods.is_empty():
		content.add_child(UI.label(Loc.t("dyn_empty"), 26, UI.RED))
		return
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	_main = hb
	_build_list(hb)
	_build_detail(hb)
	var first := str(args.get("id", ""))
	if not by_id.has(first):
		first = ""
	if first != "":
		_show(first)
	else:
		_show_intro()


## Reads the two data files. Safe to call more than once.
func load_data() -> void:
	periods = []
	by_id = {}
	_people = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
	if parsed is Dictionary:
		_draft = bool((parsed as Dictionary).get("check", true))
		for p in (parsed as Dictionary).get("periods", []):
			periods.append(p)
			by_id[str(p["id"])] = p
	var pp: Variant = JSON.parse_string(FileAccess.get_file_as_string(PEOPLE_FILE))
	if pp is Dictionary:
		for p in (pp as Dictionary).get("people", []):
			_people[str(p["id"])] = p


# ---- layout ---------------------------------------------------------------------------------------

func _build_list(hb: HBoxContainer) -> void:
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(430 if get_viewport_rect().size.x >= 1000.0 else 300, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	lv.add_child(UI.button(Loc.t("dyn_quiz_btn"), start_quiz, Vector2(0, 56)))
	lv.add_child(UI.label(Loc.t("dyn_chart"), 19, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(_list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	_list_scroll.add_child(list)
	for p in periods:
		var id: String = str(p["id"])
		var row := MarginContainer.new()
		row.add_theme_constant_override("margin_left", 30 if int(p.get("level", 0)) > 0 else 0)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(row)
		var b := UI.button(_row_text(p), func(): _show(id), Vector2(0, 68))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		_btns[id] = b


func _row_text(p: Dictionary) -> String:
	var tag := ""
	if str(p.get("kind", "true")) == "legend":
		tag = " (" + Loc.t("dyn_kind_legend") + ")"
	return Loc.pick(p["name"]) + tag + "\n" + Loc.pick(p["years"])


func _build_detail(hb: HBoxContainer) -> void:
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rp.add_child(rv)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(_detail_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	_detail_scroll.add_child(_detail)
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 10)
	rv.add_child(_foot)
	_prev = UI.button("< " + Loc.t("dyn_prev"), func(): _step(-1), Vector2(0, 56))
	_foot.add_child(_prev)
	_pos = UI.label("", 19, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, false)
	_pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_child(_pos)
	_next = UI.button(Loc.t("dyn_next") + " >", func(): _step(1), Vector2(0, 56))
	_foot.add_child(_next)


## The score plaque belongs to the quiz: reading pages go without it.
func _show_plaque(on: bool) -> void:
	if on == _plaque_on:
		return
	_plaque_on = on
	_content.get_meta("shell").on_card(-1 if on else 1)


func _clear_detail() -> void:
	if _end != null:
		_content.remove_child(_end)
		_end.queue_free()
		_end = null
	_main.visible = true
	_show_plaque(_in_quiz)
	for ch in _detail.get_children():
		_detail.remove_child(ch)
		ch.queue_free()
	_detail_scroll.scroll_vertical = 0


func _rich(d: Variant, size: int = 22) -> RichTextLabel:
	var r := UI.rich(Loc.both(d), size)
	r.custom_minimum_size = Vector2(CARD_W, 0)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


func _head(key: String) -> Label:
	return UI.label(Loc.t(key), 21, UI.INDIGO)


# ---- chart and cards --------------------------------------------------------------------------------

func _show_intro() -> void:
	_in_quiz = false
	_cur = ""
	_clear_detail()
	_foot.visible = false
	_detail.add_child(UI.label(Loc.t("dyn_pick"), 24, UI.INK))
	if get_viewport_rect().size.x >= 1100.0:
		_detail.add_child(Shell.picture(["ep14_lythaito1010_card", 0.5], Vector2(0, 420)))
	_mark("")


func _mark(id: String) -> void:
	for k: String in _btns:
		UI.selected(_btns[k], k == id)


func _step(d: int) -> void:
	var i := _index_of(_cur)
	if i < 0:
		return
	var j := clampi(i + d, 0, periods.size() - 1)
	_show(str(periods[j]["id"]))


func _index_of(id: String) -> int:
	for i in periods.size():
		if str(periods[i]["id"]) == id:
			return i
	return -1


## Opens the card of one period.
func _show(id: String) -> void:
	if not by_id.has(id):
		return
	_in_quiz = false
	_cur = id
	var p: Dictionary = by_id[id]
	_clear_detail()
	_foot.visible = true
	_mark(id)
	var i := _index_of(id)
	_prev.disabled = i <= 0
	_next.disabled = i >= periods.size() - 1
	_pos.text = "%d / %d" % [i + 1, periods.size()]
	if _btns.has(id):
		_list_scroll.ensure_control_visible(_btns[id])
	var title := UI.label(Loc.pick(p["name"]), 34, UI.RED)
	title.custom_minimum_size = Vector2(CARD_W, 0)
	_detail.add_child(title)
	if Loc.bilingual:
		var other := Loc.pick(p["name"], Loc.other())
		if other != Loc.pick(p["name"]):
			_detail.add_child(UI.label(other, 20, UI.INK_SOFT))
	_detail.add_child(UI.label(_kind_text(p), 20, _kind_color(p)))
	if int(p.get("level", 0)) > 0:
		var parent := _parent_of(i)
		if parent != "":
			_detail.add_child(UI.label(Loc.t("dyn_phase") % Loc.pick(by_id[parent]["name"]), 18, UI.INK_SOFT))
	_detail.add_child(_head("dyn_years"))
	_detail.add_child(_rich(p["years"], 26))
	_detail.add_child(_head("dyn_capital"))
	_detail.add_child(_rich(p["capital"], 22))
	var rulers: Array = p.get("rulers", [])
	if not rulers.is_empty():
		_detail.add_child(_head("dyn_rulers"))
		for r in rulers:
			var l := _rich({"vi": "• " + Loc.pick(r, "vi"), "en": "• " + Loc.pick(r, "en")}, 21)
			_detail.add_child(l)
	_detail.add_child(UI.ornament_rule())
	_detail.add_child(_rich(p["summary"], 22))
	var note: Dictionary = p.get("note", {})
	if Loc.pick(note, "vi") != "":
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UI.box(Color("f7e7b5"), UI.GOLD, 10, 2, 10))
		var nv := VBoxContainer.new()
		box.add_child(nv)
		nv.add_child(UI.label(Loc.t("dyn_note"), 19, UI.RED))
		nv.add_child(_rich(note, 20))
		_detail.add_child(box)
	_add_links(p)
	if _draft:
		_detail.add_child(UI.label(Loc.t("dyn_draft"), 16, UI.INK_SOFT))


func _parent_of(i: int) -> String:
	var j := i - 1
	while j >= 0:
		if int(periods[j].get("level", 0)) == 0:
			return str(periods[j]["id"])
		j -= 1
	return ""


func _kind_text(p: Dictionary) -> String:
	return "● " + Loc.t("dyn_kind_" + str(p.get("kind", "true")))


func _kind_color(p: Dictionary) -> Color:
	match str(p.get("kind", "true")):
		"legend":
			return UI.RED
		"disputed":
			return UI.INDIGO
	return UI.GREEN


func _add_links(p: Dictionary) -> void:
	var eps: Array = []
	for e in p.get("episodes", []):
		var ep: Dictionary = Data.episode(str(e))
		if not ep.is_empty():
			eps.append(ep)
	if not eps.is_empty():
		_detail.add_child(_head("dyn_eps"))
		var fl := _flow()
		for ep: Dictionary in eps:
			var eid: String = str(ep["id"])
			fl.add_child(UI.button(Loc.pick(ep["title"]), func(): Fx.goto("codex", {"back": "dynasties", "episode": eid}), Vector2(0, 56)))
	var ppl: Array = []
	for pid in p.get("people", []):
		if _people.has(str(pid)):
			ppl.append(_people[str(pid)])
	if not ppl.is_empty():
		_detail.add_child(_head("dyn_people"))
		var fl2 := _flow()
		for person: Dictionary in ppl:
			var pid2: String = str(person["id"])
			fl2.add_child(UI.button(Loc.pick(person["name"]), func(): Fx.goto("people", {"back": "dynasties", "person": pid2}), Vector2(0, 56)))
	var Glossary: GDScript = load("res://src/core/glossary.gd")
	var terms: Array = []
	for t in p.get("terms", []):
		var e2: Dictionary = Glossary.get_term(str(t))
		if not e2.is_empty():
			terms.append(e2)
	if not terms.is_empty():
		_detail.add_child(_head("dyn_terms"))
		var fl3 := _flow()
		for e3: Dictionary in terms:
			var tid: String = str(e3["id"])
			fl3.add_child(UI.button(Loc.pick(e3), func(): Fx.goto("glossary", {"back": "dynasties", "term": tid}), Vector2(0, 56)))


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	f.custom_minimum_size = Vector2(CARD_W, 0)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_child(f)
	return f


# ---- "who came next" quiz ---------------------------------------------------------------------------

## Builds up to `n` questions: {from, answer, options (ids, shuffled)}. Only periods with a "next"
## id are asked; wrong options come from the "pool" periods, never the question itself, the right
## answer, or an id listed in the question period's "ambig" list. `seed` < 0 = random.
func build_quiz(n: int = QUIZ_LEN, seed: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	var asks: Array = []
	for p in periods:
		var nx := str(p.get("next", ""))
		if nx != "" and by_id.has(nx):
			asks.append(p)
	_shuffle(asks, rng)
	var out: Array = []
	for p: Dictionary in asks:
		if out.size() >= n:
			break
		var from := str(p["id"])
		var ans := str(p["next"])
		var bad: Array = []
		for q in periods:
			var qid := str(q["id"])
			if bool(q.get("pool", false)) and qid != from and qid != ans and not (p.get("ambig", []) as Array).has(qid):
				bad.append(qid)
		_shuffle(bad, rng)
		var opts: Array = [ans]
		for k in mini(OPTIONS - 1, bad.size()):
			opts.append(bad[k])
		_shuffle(opts, rng)
		out.append({"from": from, "answer": ans, "options": opts})
	return out


func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


func start_quiz() -> void:
	_qs = build_quiz()
	_qi = 0
	_score = 0
	_score_lbl = Shell.stat(_content, "score", "coin")
	_score_lbl.text = "0/%d" % _qs.size()
	_show_question()


func _show_question() -> void:
	_in_quiz = true
	_answered = false
	_cur = ""
	_mark("")
	_clear_detail()
	_foot.visible = false
	if _qi >= _qs.size():
		_show_result()
		return
	var q: Dictionary = _qs[_qi]
	_detail.add_child(UI.label(Loc.t("dyn_q_head") % [_qi + 1, _qs.size()], 20, UI.INK_SOFT))
	var qt := UI.label(Loc.t("dyn_q_text") % Loc.pick(by_id[q["from"]]["name"]), 28, UI.INK)
	qt.custom_minimum_size = Vector2(CARD_W, 0)
	_detail.add_child(qt)
	_opt_btns = []
	for k in (q["options"] as Array).size():
		var oid: String = str((q["options"] as Array)[k])
		var b := UI.button("%d.  %s" % [k + 1, Loc.pick(by_id[oid]["name"])], func(): _answer(oid), Vector2(0, 60))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(b)
		_opt_btns.append(b)
	_feedback = UI.label("", 22, UI.INK)
	_feedback.custom_minimum_size = Vector2(CARD_W, 0)
	_detail.add_child(_feedback)
	var last := _qi + 1 >= _qs.size()
	_go_next = UI.button(Loc.t("dyn_q_done" if last else "dyn_q_next"), _after_answer, Vector2(0, 56))
	_go_next.visible = false
	_detail.add_child(_go_next)
	_detail.add_child(UI.label(Loc.t("dyn_quiz_note"), 16, UI.INK_SOFT))
	if _opt_btns.size() > 0 and is_inside_tree():
		_focus.call_deferred(_opt_btns[0])


func _answer(oid: String) -> void:
	if _answered or not _in_quiz or _qi >= _qs.size():
		return
	_answered = true
	var q: Dictionary = _qs[_qi]
	var ok := oid == str(q["answer"])
	if ok:
		_score += 1
		_score_lbl.text = "%d/%d" % [_score, _qs.size()]
		Shell.bump(_score_lbl)
		_feedback.text = Loc.t("dyn_right")
		_feedback.add_theme_color_override("font_color", UI.GREEN)
	else:
		_feedback.text = Loc.t("dyn_wrong") % Loc.pick(by_id[q["answer"]]["name"])
		_feedback.add_theme_color_override("font_color", UI.RED)
	for b in _opt_btns:
		b.disabled = true
	_go_next.visible = true
	if is_inside_tree():
		_focus.call_deferred(_go_next)


func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()


func _after_answer() -> void:
	_qi += 1
	_show_question()


func _show_result() -> void:
	var good := _score * 4 >= _qs.size() * 3
	_main.visible = false
	_end = Shell.finish(_content, {"won": good, "head": Loc.t("dyn_result") % [_score, _qs.size()],
		"score": _score, "score_fmt": "%d/" + str(_qs.size()), "stats": [Loc.t("dyn_result_good" if good else "dyn_result_try")],
		"note": Loc.t("dyn_quiz_note"),
		"buttons": [[Loc.t("dyn_to_chart"), _show_intro, "quiet"], [Loc.t("dyn_again"), start_quiz, "primary", "Again"]]}).get_parent()


## Keys 1-4 pick an answer while a question is open.
func _unhandled_key_input(e: InputEvent) -> void:
	if not _in_quiz or _answered or not (e is InputEventKey) or not e.is_pressed() or (e as InputEventKey).echo:
		return
	var k := (e as InputEventKey).keycode
	var idx := k - KEY_1
	if k >= KEY_KP_1 and k <= KEY_KP_4:
		idx = k - KEY_KP_1
	if idx >= 0 and idx < _opt_btns.size() and _qi < _qs.size():
		_answer(str((_qs[_qi]["options"] as Array)[idx]))
		get_viewport().set_input_as_handled()
