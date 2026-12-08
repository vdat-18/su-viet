extends Control
## Ai đây? (Who am I?): up to 4 clues about a person from src/data/people.json, revealed one at a
## time (era, a place from the same chapter or the years, a deed, a codex line); the player picks
## the person among 4. Fewer clues = more points. 8 rounds, then a results list linking to "people".
## Every clue is text already in the data; the person's name is masked. Writes nothing to Save.
## Args: back (scene to return to, default "explore").

const PEOPLE := "res://src/data/people.json"
const PLACES := "res://src/data/places.json"
const ROUNDS := 8
const MAX_CLUES := 4
const CHOICES := 4

var args: Dictionary = {}
var _people: Array = []
var _places: Array = []
var _queue: Array = []        # person dictionaries for this session
var _round := 0
var _clues: Array = []        # [{head, text (vi/en dict), kind}] for the current person
var _shown := 0
var _choices: Array = []
var _answered := false
var _score := 0
var _log: Array = []          # [{id, name, points, clues, right}]
var _box: VBoxContainer
var _status: Label


func _ready() -> void:
	var content := UI.page(self, Loc.t("wh_title"), str(args.get("back", "explore")))
	content.add_theme_constant_override("separation", 10)
	_people = _read(PEOPLE).get("people", [])
	_places = _read(PLACES).get("places", [])
	_status = UI.label("", 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER, false)
	content.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_box)
	start()


static func _read(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


func start() -> void:
	_queue = _people.duplicate()
	_queue.shuffle()
	_queue = _queue.slice(0, mini(ROUNDS, _queue.size()))
	_round = 0
	_score = 0
	_log.clear()
	if _people.size() < CHOICES:
		_clear()
		_box.add_child(_wrap(UI.label(Loc.t("wh_empty"), 22)))
		return
	_begin_round()


func _clear() -> void:
	for ch in _box.get_children():
		_box.remove_child(ch)
		ch.queue_free()


func _wrap(l: Label) -> Label:
	l.custom_minimum_size = Vector2(300, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# --- clue building -------------------------------------------------------------------------

## Name parts to hide: "An Dương Vương (Thục Phán)" -> ["An Dương Vương", "Thục Phán"], both languages.
static func name_parts(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var nm: Variant = p.get("name", {})
	for lang in ["vi", "en"]:
		var s := str((nm as Dictionary).get(lang, "")) if nm is Dictionary else str(nm)
		for part in s.replace(")", "(").split("(", false):
			var t := part.strip_edges()
			if t.begins_with("Vua "):
				t = t.substr(4)
			if t.length() >= 3 and not out.has(t):
				out.append(t)
	out.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	return out


static func mask(text: String, parts: Array[String], hidden: String) -> String:
	var s := text
	for part in parts:
		s = s.replacen(part, hidden)
	return s


func _masked(d: Variant, parts: Array[String]) -> Dictionary:
	var out := {}
	for lang in ["vi", "en"]:
		out[lang] = mask(Loc.pick(d, lang), parts, "___")
	return out


func _card_kind(ids: Array) -> String:
	var kind := "true"
	for id in ids:
		var k := str((Data.codex.get(str(id), {}) as Dictionary).get("kind", "true"))
		if k == "fiction":
			return "fiction"
		if k == "legend":
			kind = "legend"
	return kind


## Up to 4 clues, hardest first. Only text already in people/places/episode data.
func build_clues(p: Dictionary) -> Array:
	var parts := name_parts(p)
	var out: Array = []
	var ep := Data.episode(str(p.get("episode", "")))
	if not ep.is_empty() and ep.get("era") is Dictionary:
		var era := {}
		for lang in ["vi", "en"]:
			var y := Loc.pick(ep.get("year", ""), lang)
			era[lang] = Loc.pick(ep["era"], lang) + ("  (" + y + ")" if y != "" else "")
		out.append({"head": "wh_clue_era", "text": era, "kind": ""})
	var place := _place_for(str(p.get("episode", "")))
	if not place.is_empty():
		out.append({"head": "wh_clue_place", "text": _masked(place["name"], parts), "kind": _card_kind(place.get("cards", []))})
	elif p.get("years") is Dictionary:
		out.append({"head": "wh_clue_years", "text": p["years"], "kind": ""})
	if p.get("event") is Dictionary:
		out.append({"head": "wh_clue_event", "text": _masked(p["event"], parts), "kind": _card_kind(p.get("cards", []))})
	var line: Variant = p.get("line")
	if line is Dictionary:
		out.append({"head": "wh_clue_line", "text": _masked(line, parts), "kind": _card_kind([str(line.get("card", ""))])})
	return out.slice(0, MAX_CLUES)


func _place_for(ep_id: String) -> Dictionary:
	var hits: Array = []
	for pl in _places:
		if ep_id in (pl as Dictionary).get("episodes", []):
			hits.append(pl)
	return hits.pick_random() if not hits.is_empty() else {}


func choices_for(p: Dictionary) -> Array:
	var pool: Array = []
	for q in _people:
		if q["id"] != p["id"]:
			pool.append(q)
	pool.shuffle()
	var out: Array = pool.slice(0, CHOICES - 1)
	out.append(p)
	out.shuffle()
	return out


static func points_for(clues_used: int) -> int:
	return maxi(1, MAX_CLUES + 1 - clues_used)


# --- rounds ----------------------------------------------------------------------------------

func _cur() -> Dictionary:
	return _queue[_round]


func _begin_round() -> void:
	_clues = build_clues(_cur())
	_choices = choices_for(_cur())
	_shown = 1
	_answered = false
	_render()


func _render() -> void:
	_clear()
	var p := _cur()
	_status.text = Loc.t("wh_round") % [_round + 1, _queue.size()] + "     " + Loc.t("wh_score") % _score
	if _round == 0 and _shown == 1 and not _answered:
		_box.add_child(_wrap(UI.label(Loc.t("wh_intro"), 19, Color(UI.INK, 0.75))))
	for i in mini(_shown, _clues.size()):
		var c: Dictionary = _clues[i]
		var panel := PanelContainer.new()
		var v := VBoxContainer.new()
		panel.add_child(v)
		v.add_child(_wrap(UI.label("%s - %s" % [Loc.t("wh_clue") % (i + 1), Loc.t(str(c["head"]))], 17, UI.RED)))
		v.add_child(_wrap(UI.label(Loc.pick(c["text"]), 22)))
		if Loc.bilingual:
			var o := Loc.pick(c["text"], Loc.other())
			if o != Loc.pick(c["text"]):
				v.add_child(_wrap(UI.label(o, 17, Color(UI.INK, 0.65))))
		if str(c["kind"]) != "":
			var badge := UI.rich(UI.kind_badge(str(c["kind"])), 16)
			badge.custom_minimum_size = Vector2(300, 0)
			v.add_child(badge)
		_box.add_child(panel)
	if _answered:
		_render_feedback(p)
		return
	var worth := points_for(_shown)
	_box.add_child(_wrap(UI.label(Loc.t("wh_worth") % worth, 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(grid)
	var first: Button = null
	for q in _choices:
		var qid := str(q["id"])
		var b := UI.button(Loc.pick(q["name"]), func(): _answer(qid), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(b)
		if first == null:
			first = b
	if _shown < _clues.size():
		var more := UI.button(Loc.t("wh_more"), _more, Vector2(0, 56))
		_box.add_child(more)
	if first and is_inside_tree():
		_focus.call_deferred(first)


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _more() -> void:
	if _answered or _shown >= _clues.size():
		return
	Sfx.play("click")
	_shown += 1
	_render()


func _answer(id: String) -> void:
	if _answered:
		return
	_answered = true
	var p := _cur()
	var right := id == str(p["id"])
	var pts := points_for(_shown) if right else 0
	_score += pts
	_log.append({"id": str(p["id"]), "name": p["name"], "points": pts, "clues": _shown, "right": right})
	Sfx.play("good" if right else "bad")
	_shown = _clues.size()  # show every clue after answering, as a short lesson
	_render()


func _render_feedback(p: Dictionary) -> void:
	var last: Dictionary = _log[_log.size() - 1]
	var msg := Loc.t("wh_right") % int(last["points"]) if last["right"] else Loc.t("wh_wrong") % Loc.pick(p["name"])
	_box.add_child(_wrap(UI.label(msg, 26, UI.INDIGO if last["right"] else UI.RED, HORIZONTAL_ALIGNMENT_CENTER)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	var pid := str(p["id"])
	row.add_child(UI.button(Loc.t("wh_profile"), func(): Fx.goto("people", {"back": "whoami", "person": pid}), Vector2(200, 56)))
	var last_round := _round + 1 >= _queue.size()
	var nb := UI.button(Loc.t("wh_finish") if last_round else Loc.t("wh_next"), _next, Vector2(240, 56))
	UI.primary(nb)
	row.add_child(nb)
	if is_inside_tree():
		_focus.call_deferred(nb)


func _next() -> void:
	Sfx.play("click")
	_round += 1
	if _round >= _queue.size():
		_results()
	else:
		_begin_round()


func _results() -> void:
	_clear()
	Sfx.play("win")
	_status.text = Loc.t("wh_done") % [_score, _queue.size() * MAX_CLUES]
	for e in _log:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := _wrap(UI.label(Loc.t("wh_row") % [Loc.pick(e["name"]), int(e["points"]), int(e["clues"])], 20, UI.INK if e["right"] else UI.RED))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var pid := str(e["id"])
		row.add_child(UI.button(Loc.t("wh_profile"), func(): Fx.goto("people", {"back": "whoami", "person": pid}), Vector2(160, 56)))
		_box.add_child(row)
	var again := UI.button(Loc.t("wh_again"), start, Vector2(260, 56))
	UI.primary(again)
	_box.add_child(again)
	if is_inside_tree():
		_focus.call_deferred(again)
