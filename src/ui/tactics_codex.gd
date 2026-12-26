extends Control
## Kế sách và binh pháp Việt: a browsable list of named strategies that recur through the history.
## Each entry has a plain definition, the episodes that use it, a real example with a year, and a
## one-question "which kế is this?" check. Data: src/data/tactics_codex.json (AI draft, check:true).
## Args: back (scene to return to, default "menu"), item (item id to open), quiz (true = start the quiz).

const Shell := preload("res://src/ui/game_shell.gd")
const DATA_PATH := "res://src/data/tactics_codex.json"
const QUIZ_LEN := 6

var args: Dictionary = {}
var _items: Array = []
var _by_id: Dictionary = {}
var _same: Dictionary = {}
var _cur := ""
var _btns: Dictionary = {}       # item id -> list button
var _list: VBoxContainer
var _detail: VBoxContainer
var _detail_scroll: ScrollContainer
var _rng := RandomNumberGenerator.new()
# quiz state
var _quiz: Array = []            # item ids still to ask, in order
var _qi := 0
var _score := 0
var _answered := false
var _single := false             # one-question check opened from an item
var _feedback: Label
var _next_btn: Button
var _page: VBoxContainer
var _columns: Control            # list and detail; steps aside for the end card
var _end: Control                # the end card while it shows


func _ready() -> void:
	load_data()
	_rng.randomize()
	var content := Shell.open(self, Loc.t("tc_title"), str(args.get("back", "menu")))
	_page = content
	content.add_theme_constant_override("separation", 8)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	_columns = hb
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(380, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	lv.add_child(UI.button(Loc.t("tc_quiz_all"), func(): start_quiz(), Vector2(0, 56)))
	var ls := ScrollContainer.new()
	ls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(ls)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	ls.add_child(_list)
	lv.add_child(UI.label(Loc.t("tc_count") % _items.size(), 17, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp.add_child(_detail_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	_detail_scroll.add_child(_detail)
	_build_list()
	var first := str(args.get("item", ""))
	if bool(args.get("quiz", false)):
		start_quiz()
	elif _by_id.has(first):
		show_item(first)
	elif not _items.is_empty():
		show_item(str(_items[0]["id"]))


# ---------- data and logic (no nodes needed; used by the headless check) ----------

func load_data() -> void:
	_items = []
	_by_id = {}
	_same = {}
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var items: Variant = parsed.get("items", [])
		if items is Array:
			_items = items
		for it in _items:
			_by_id[str(it["id"])] = it
		var s: Variant = parsed.get("same_idea", {})
		if s is Dictionary:
			_same = s


func items() -> Array:
	return _items


func item(id: String) -> Dictionary:
	return _by_id.get(id, {})


## Items whose uses mention an episode id (so an episode screen can say "kế used here").
func items_for_episode(ep_id: String) -> Array:
	var out: Array = []
	for it in _items:
		for u in it.get("uses", []):
			if str(u.get("ep", "")) == ep_id:
				out.append(it)
				break
	return out


## One question for an item: {id, clue, choices: [item ids shuffled], answer}.
## The distractors are listed in the data so near-identical tactics are never offered together.
func question_for(id: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var it := item(id)
	if it.is_empty():
		return {}
	var choices: Array = [id]
	for d in it.get("distract", []):
		if _by_id.has(str(d)) and not choices.has(str(d)):
			choices.append(str(d))
	var r: RandomNumberGenerator = rng if rng != null else _rng
	for i in range(choices.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp: Variant = choices[i]
		choices[i] = choices[j]
		choices[j] = tmp
	return {"id": id, "clue": it.get("clue", {}), "choices": choices, "answer": id}


## Order of ids for a quiz: shuffled, at most n.
func quiz_ids(n: int = QUIZ_LEN, rng: RandomNumberGenerator = null) -> Array:
	var ids: Array = []
	for it in _items:
		ids.append(str(it["id"]))
	var r: RandomNumberGenerator = rng if rng != null else _rng
	for i in range(ids.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp: Variant = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	return ids.slice(0, mini(n, ids.size()))


## Problems with the data file (empty list = fine). Needs the Data autoload and glossary file.
func validate() -> Array:
	var errs: Array = []
	if _items.is_empty():
		errs.append("no items")
	var seen: Dictionary = {}
	for it in _items:
		var id := str(it.get("id", ""))
		if id == "" or seen.has(id):
			errs.append("bad or duplicate id '%s'" % id)
		seen[id] = true
		if it.get("check", false) != true:
			errs.append("%s: check:true missing (needs teacher review flag)" % id)
		for key in ["name", "def", "clue"]:
			errs.append_array(_need_bilingual(it.get(key), "%s.%s" % [id, key]))
		if it.get("uses", []).is_empty():
			errs.append("%s: no episode uses" % id)
		for u in it.get("uses", []):
			var ep: Dictionary = Data.episode(str(u.get("ep", "")))
			if ep.is_empty():
				errs.append("%s: unknown episode %s" % [id, u.get("ep", "")])
			if not ["true", "disputed", "game"].has(str(u.get("label", ""))):
				errs.append("%s: bad label on use %s" % [id, u.get("ep", "")])
			errs.append_array(_need_bilingual(u.get("note"), "%s.uses.%s.note" % [id, u.get("ep", "")]))
			if u.has("card") and not _card_in_episode(str(u["card"]), str(u.get("ep", ""))):
				errs.append("%s: card %s is not in %s" % [id, u["card"], u.get("ep", "")])
		var ex: Dictionary = it.get("example", {})
		if ex.is_empty():
			errs.append("%s: no example" % id)
		else:
			if Data.episode(str(ex.get("ep", ""))).is_empty():
				errs.append("%s: example episode unknown" % id)
			if ex.has("card") and not _card_in_episode(str(ex["card"]), str(ex.get("ep", ""))):
				errs.append("%s: example card %s not in %s" % [id, ex["card"], ex.get("ep", "")])
			errs.append_array(_need_bilingual(ex.get("year"), "%s.example.year" % id))
			errs.append_array(_need_bilingual(ex.get("text"), "%s.example.text" % id))
		if it.has("caveat"):
			errs.append_array(_need_bilingual(it["caveat"], "%s.caveat" % id))
		var ds: Array = it.get("distract", [])
		if ds.size() < 3:
			errs.append("%s: needs 3 distractors" % id)
		for d in ds:
			if str(d) == id or not _by_id.has(str(d)):
				errs.append("%s: bad distractor %s" % [id, d])
		if it.has("gloss"):
			var g: GDScript = load("res://src/core/glossary.gd")
			if g.get_term(str(it["gloss"])).is_empty():
				errs.append("%s: unknown glossary term %s" % [id, it["gloss"]])
	if not _same.is_empty():
		for k in ["a", "b"]:
			if Data.episode(str(_same.get(k, ""))).is_empty():
				errs.append("same_idea.%s unknown episode" % k)
		if not _by_id.has(str(_same.get("item", ""))):
			errs.append("same_idea.item unknown")
		errs.append_array(_need_bilingual(_same.get("text"), "same_idea.text"))
		errs.append_array(_need_bilingual(_same.get("caveat"), "same_idea.caveat"))
	return errs


func _need_bilingual(v: Variant, what: String) -> Array:
	var out: Array = []
	if not (v is Dictionary) or str(v.get("vi", "")).strip_edges() == "" or str(v.get("en", "")).strip_edges() == "":
		out.append("%s: needs vi and en" % what)
	return out


func _card_in_episode(card: String, ep_id: String) -> bool:
	for c in Data.episode(ep_id).get("codex", []):
		if str(c.get("id", "")) == card:
			return true
	return false


# ---------- screen ----------

func _build_list() -> void:
	var grp := ButtonGroup.new()
	for it in _items:
		var id := str(it["id"])
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = Loc.pick(it["name"])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", UI.fs(21))
		b.pressed.connect(func():
			Sfx.play("click")
			show_item(id))
		_list.add_child(b)
		_btns[id] = b


func _clear_detail() -> void:
	if _end != null:
		_page.remove_child(_end)
		_end.queue_free()
		_end = null
	_columns.show()
	for ch in _detail.get_children():
		_detail.remove_child(ch)
		ch.queue_free()
	_detail_scroll.scroll_vertical = 0


func _wrapped(text: String, size: int, color: Color = UI.INK) -> Label:
	var l := UI.label(text, size, color)
	l.custom_minimum_size = Vector2(520, 0)
	return l


func _heading(key: String) -> Label:
	return UI.label(Loc.t(key), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)


func show_item(id: String) -> void:
	var it := item(id)
	if it.is_empty():
		return
	_clear_detail()
	_cur = id
	if _btns.has(id):
		(_btns[id] as Button).button_pressed = true
	_detail.add_child(_wrapped(Loc.pick(it["name"]), 34, UI.RED))
	if Loc.lang == "en" or Loc.bilingual:
		_detail.add_child(_wrapped(Loc.pick(it["name"], Loc.other()), 22, UI.INK_SOFT))
	_detail.add_child(_heading("tc_h_def"))
	_detail.add_child(_wrapped(Loc.both(it["def"]).replace("[i]", "").replace("[/i]", ""), 24))
	if it.has("gloss"):
		var gid := str(it["gloss"])
		_detail.add_child(UI.button(Loc.t("tc_gloss"), func(): Fx.goto("glossary", {"back": "tactics_codex", "term": gid}), Vector2(300, 56)))
	_detail.add_child(_heading("tc_h_uses"))
	for u in it.get("uses", []):
		_add_use(u)
	_detail.add_child(_heading("tc_h_example"))
	var ex: Dictionary = it["example"]
	_detail.add_child(_wrapped("%s  |  %s" % [Loc.pick(ex["year"]), _ep_title(str(ex["ep"]))], 20, UI.GREEN))
	_detail.add_child(_wrapped(Loc.pick(ex["text"]), 22))
	if it.has("caveat"):
		_detail.add_child(_wrapped(Loc.t("tc_caveat") + " " + Loc.pick(it["caveat"]), 18, UI.INK_SOFT))
	if bool(it.get("same_idea", false)) and not _same.is_empty():
		_add_same_idea()
	_detail.add_child(UI.button(Loc.t("tc_try"), func(): start_quiz([id]), Vector2(300, 56)))
	if it.get("check", false):
		_detail.add_child(_wrapped(Loc.t("tc_draft"), 16, UI.INK_SOFT))


func _ep_title(ep_id: String) -> String:
	var ep: Dictionary = Data.episode(ep_id)
	if ep.is_empty():
		return ep_id
	return "%s (%s)" % [Loc.pick(ep.get("title", ep_id)), Loc.pick(ep.get("year", ""))]


func _label_text(label: String) -> String:
	return Loc.t("tc_lab_" + label)


func _label_color(label: String) -> Color:
	match label:
		"true":
			return UI.GREEN
		"disputed":
			return UI.RED
	return UI.INDIGO


func _add_use(u: Dictionary) -> void:
	var ep_id := str(u["ep"])
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	_detail.add_child(row)
	row.add_child(_wrapped(_ep_title(ep_id), 20, UI.GREEN))
	row.add_child(_wrapped("[" + _label_text(str(u["label"])) + "] " + Loc.pick(u["note"]), 19, _label_color(str(u["label"]))))
	var ep: Dictionary = Data.episode(ep_id)
	if not ep.is_empty():
		if Data.is_unlocked(ep):
			row.add_child(UI.button(Loc.t("tc_open_ep"), func(): Fx.goto("story", {"episode": ep_id, "beats": "intro", "then": "run"}), Vector2(240, 56)))
		else:
			row.add_child(_wrapped(Loc.t("tc_locked"), 17, UI.INK_SOFT))


func _add_same_idea() -> void:
	_detail.add_child(_heading("tc_h_same"))
	_detail.add_child(_wrapped(Loc.pick(_same["title"]), 22, UI.RED))
	_detail.add_child(_wrapped(Loc.pick(_same["text"]), 21))
	_detail.add_child(_wrapped(Loc.t("tc_caveat") + " " + Loc.pick(_same["caveat"]), 18, UI.INK_SOFT))
	var a := str(_same["a"])
	var b := str(_same["b"])
	_detail.add_child(UI.button(Loc.t("tc_compare"), func(): Fx.goto("compare", {"back": "tactics_codex", "a": a, "b": b}), Vector2(360, 56)))


# ---------- quiz ----------

## Start the "which kế is this?" check. ids = [] means a mixed round over all items.
func start_quiz(ids: Array = []) -> void:
	_single = ids.size() == 1
	_quiz = ids if not ids.is_empty() else quiz_ids()
	_qi = 0
	_score = 0
	_show_question()


func _show_question() -> void:
	_clear_detail()
	_answered = false
	var q := question_for(str(_quiz[_qi]))
	_detail.add_child(UI.label(Loc.t("tc_quiz_title"), 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	if not _single:
		_detail.add_child(UI.label(Loc.t("tc_q_of") % [_qi + 1, _quiz.size()], 18, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false))
	_detail.add_child(_wrapped(Loc.pick(q["clue"]), 25))
	_detail.add_child(_wrapped(Loc.t("tc_which"), 22, UI.RED))
	for c in q["choices"]:
		var cid := str(c)
		var b := UI.button(Loc.pick(item(cid)["name"]), func(): _answer(cid), Vector2(0, 56))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(b)
	_feedback = UI.label("", 21, UI.GREEN)
	_feedback.custom_minimum_size = Vector2(520, 0)
	_detail.add_child(_feedback)
	_next_btn = UI.button(Loc.t("tc_finish") if _qi == _quiz.size() - 1 else Loc.t("tc_next"), _on_next, Vector2(0, 56))
	_next_btn.visible = false
	_detail.add_child(_next_btn)
	_detail.add_child(UI.button(Loc.t("tc_to_list"), func(): show_item(_cur if _by_id.has(_cur) else str(_items[0]["id"])), Vector2(0, 56)))


## Returns true when the pick was right. Ignored after the first answer of a question.
func _answer(pick: String) -> bool:
	if _answered:
		return false
	_answered = true
	var ok := pick == str(_quiz[_qi])
	if ok:
		_score += 1
	var right: String = Loc.pick(item(str(_quiz[_qi]))["name"])
	_feedback.text = Loc.t("tc_right") if ok else Loc.t("tc_wrong") % right
	_feedback.add_theme_color_override("font_color", UI.GREEN if ok else UI.RED)
	Sfx.play("good" if ok else "bad")
	_next_btn.visible = true
	return ok


func _on_next() -> void:
	if _qi >= _quiz.size() - 1:
		_show_score()
	else:
		_qi += 1
		_show_question()


func _show_score() -> void:
	_clear_detail()
	var last := str(_quiz[0]) if _single else (_cur if _by_id.has(_cur) else str(_items[0]["id"]))
	var learn: Array = []
	for id: String in _quiz:
		var it := item(id)
		var line := {}
		for lang: String in ["vi", "en"]:
			line[lang] = "%s: %s" % [Loc.pick(it["name"], lang), Loc.pick(it["def"], lang)]
		learn.append(line)
	var buttons: Array = [[Loc.t("tc_to_list"), func(): show_item(last), "quiet"]]
	if not _single:
		buttons.append([Loc.t("tc_again"), func(): start_quiz(), "primary"])
	_columns.hide()
	Shell.finish(_page, {"won": _score > 0, "head": Loc.t("tc_score") % [_score, _quiz.size()], "stars": _score, "stars_total": _quiz.size(),
		"seal": "done" if _single else Shell.tier(_score > 0, false, _score, _quiz.size()), "learn": learn, "note": Loc.t("tc_draft"),
		"buttons": buttons})
	_end = _page.get_child(-1)
