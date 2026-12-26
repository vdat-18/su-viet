extends Control
## Ai đây? (Who am I?): up to 4 clues about a person from src/data/people.json, revealed one at a
## time (era, a place from the same chapter or the years, a deed, a codex line); the player picks
## the person among 4. Fewer clues = more points. 8 rounds, then a results list linking to "people".
## Every clue is text already in the data; the person's name is masked. Writes nothing to Save.
## Header, help and end card come from game_shell.gd.
## Args: back (scene to return to, default "explore").

const Shell := preload("res://src/ui/game_shell.gd")
const TRUTH := preload("res://src/ui/truth_badge.gd")
const THUMBS := preload("res://src/ui/thumbs.gd")
const MapKit := preload("res://src/ui/vnmap.gd")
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
var _round_lbl: Label
var _score_lbl: Label


func _ready() -> void:
	_people = _read(PEOPLE).get("people", [])
	_places = _read(PLACES).get("places", [])
	_box = Shell.open(self, Loc.t("wh_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("wh_intro")])})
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
		Shell.intro(_box, {"steps": [Loc.t("wh_empty")]})
		return
	_round_lbl = Shell.stat(_box, "round", "", 104)
	_score_lbl = Shell.stat(_box, "score", "coin")
	_begin_round()


func _clear() -> void:
	for ch in _box.get_children():
		_box.remove_child(ch)
		ch.queue_free()


func _wrap(l: Label) -> Label:
	l.custom_minimum_size = Vector2(200, 0)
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


## Clues on the left (those still closed too), the answers on the right.
func _render() -> void:
	_clear()
	_round_lbl.text = Loc.t("wh_round") % [_round + 1, _queue.size()]
	_score_lbl.text = Loc.t("wh_score") % _score
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S5)
	_box.add_child(row)
	if not _answered and get_viewport_rect().size.x >= 1100.0:
		row.add_child(_stranger())
	var left := _column(row)
	var clues := left.get_parent().get_parent() as Control
	if _round == 0 and _shown == 1 and not _answered:
		left.add_child(_wrap(UI.label(Loc.t("wh_intro"), UI.T_CAPTION, UI.INK_SOFT)))
	for i in _clues.size():
		var card := _clue_card(i) if i < _shown else _closed_card(i)
		left.add_child(card)
		if i == _shown - 1 and not _answered:
			UI.enter(card)
	var side := _column(row)
	var answers := side.get_parent().get_parent() as Control
	assert(clues != answers)
	answers.size_flags_horizontal = Control.SIZE_FILL
	answers.custom_minimum_size.x = clampf(get_viewport_rect().size.x * (0.38 if _answered else 0.35), 300.0, 540.0)
	if _answered:
		_render_feedback(side, _cur())
	else:
		_render_choices(side)


## Who is it? A shadow on gold paper until the answer is in.
func _stranger() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(236, 330)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = UI.title_font()
	c.draw.connect(func():
		var r := Rect2(Vector2(0, 5), c.size - Vector2(0, 5))
		c.draw_style_box(UI.box(Color(UI.RED, 0.30), Color(UI.RED, 0.0), UI.R_M, 0, 0), Rect2(r.position + Vector2(4, 4), r.size))
		c.draw_style_box(UI.box(UI.GOLD_LIGHT, UI.INK, UI.R_M, 3, 0), r)
		var mid := Vector2(r.get_center().x, r.position.y + r.size.y * 0.42)
		var out := r.grow(-14.0)
		for i in 24:  # sun rays, cut off by the frame
			if i % 2 == 0:
				var a := Vector2.from_angle(TAU * (i - 0.5) / 24.0) * 420.0
				var b := Vector2.from_angle(TAU * (i + 0.5) / 24.0) * 420.0
				for p in Geometry2D.intersect_polygons(PackedVector2Array([mid, mid + a, mid + b]),
						PackedVector2Array([out.position, Vector2(out.end.x, out.position.y), out.end, Vector2(out.position.x, out.end.y)])):
					c.draw_colored_polygon(p, Color(UI.GOLD, 0.55))
		var foot := out.end.y
		var k := r.size.x / 236.0
		var bust := PackedVector2Array([Vector2(out.position.x + 8, foot)])
		for i in 9:  # shoulders
			bust.append(Vector2(mid.x - 88 * k, foot - 44 * k) + Vector2(-cos(i * PI / 16.0), -sin(i * PI / 16.0)) * 8.0 * k + Vector2(i * 7.0, -i * 3.0) * k)
		bust.append_array([Vector2(mid.x - 20 * k, foot - 82 * k), Vector2(mid.x + 20 * k, foot - 82 * k)])
		for i in range(8, -1, -1):
			bust.append(Vector2(mid.x + 88 * k, foot - 44 * k) + Vector2(cos(i * PI / 16.0), -sin(i * PI / 16.0)) * 8.0 * k + Vector2(-i * 7.0, -i * 3.0) * k)
		bust.append(Vector2(out.end.x - 8, foot))
		c.draw_colored_polygon(bust, UI.INDIGO)
		var head := Vector2(mid.x, foot - 142 * k)
		c.draw_circle(head, 56.0 * k, UI.INDIGO, true, -1.0, true)
		c.draw_rect(Rect2(head + Vector2(-18, 30) * k, Vector2(36, 40) * k), UI.INDIGO)
		c.draw_set_transform(head + Vector2(0, -34) * k, 0.0, Vector2(1.0, 0.42))  # turban
		c.draw_circle(Vector2.ZERO, 68.0 * k, UI.INK, true, -1.0, true)
		c.draw_set_transform(Vector2.ZERO)
		var px := roundi(76 * k)
		c.draw_string(font, Vector2(head.x - 60, head.y + 30 * k), "?", HORIZONTAL_ALIGNMENT_CENTER, 120, px, UI.GOLD_LIGHT))
	return c


## One scrolled column, with room for focus rings and second plates.
func _column(row: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	row.add_child(sc)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m: Array in [["left", 5], ["right", 6], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(m[0]), m[1])
	sc.add_child(room)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	room.add_child(vb)
	return vb


func _clue_card(i: int) -> Control:
	var c: Dictionary = _clues[i]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.S1)
	var head := HFlowContainer.new()
	head.add_theme_constant_override("h_separation", UI.S3)
	head.add_theme_constant_override("v_separation", UI.S1)
	head.add_child(UI.badge(Loc.t("wh_clue") % (i + 1), "indigo"))
	head.add_child(UI.label(Loc.t(str(c["head"])), UI.T_CAPTION, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var kind := str(c["kind"])
	if kind != "":
		head.add_child(TRUTH.make(kind, Loc.t("kind_" + kind)))
	v.add_child(head)
	v.add_child(_wrap(UI.label(Loc.pick(c["text"]), UI.T_BODY)))
	if Loc.bilingual:
		var o := Loc.pick(c["text"], Loc.other())
		if o != Loc.pick(c["text"]):
			v.add_child(_wrap(UI.label(o, UI.T_CAPTION, UI.INK_SOFT)))
	return UI.card(v)


func _closed_card(i: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var pic := TextureRect.new()
	pic.texture = UI.icon_tex("lock", 28, UI.INK_SOFT)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(28, 28)
	row.add_child(pic)
	row.add_child(UI.label(Loc.t("wh_clue") % (i + 1), UI.T_BODY, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false))
	return UI.card(row, "locked")


func _render_choices(side: VBoxContainer) -> void:
	var worth := points_for(_shown)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UI.S3)
	var coins := UI.pips(worth, MAX_CLUES, 24)
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(coins)
	var l := UI.heading(Loc.t("wh_worth") % worth, UI.T_H3, UI.INDIGO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l)
	side.add_child(UI.card(line, "gold"))
	var first: Button = null
	for q in _choices:
		var qid := str(q["id"])
		var b := UI.button(Loc.pick(q["name"]), func(): _answer(qid), Vector2(0, 68))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		side.add_child(b)
		if first == null:
			first = b
	if _shown < _clues.size():
		var more := UI.quiet(UI.button_icon("lantern", Loc.t("wh_more"), _more, Vector2(240, 56)))
		more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		side.add_child(more)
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


func _render_feedback(side: VBoxContainer, p: Dictionary) -> void:
	var last: Dictionary = _log[_log.size() - 1]
	var ok := bool(last["right"])
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UI.S3)
	var m := UI.mark("ok" if ok else "bad", 36.0)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(m)
	var msg := Loc.t("wh_right") % int(last["points"]) if ok else Loc.t("wh_wrong") % Loc.pick(p["name"])
	var l := UI.heading(msg, UI.T_H3, UI.GREEN if ok else UI.RED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l)
	side.add_child(line)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	var art := str((Data.episode(str(p.get("episode", ""))).get("art", {}) as Dictionary).get("card", ""))
	var tex := THUMBS.texture(art, THUMBS.CARD_W) if art != "" else null
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(0, clampf(get_viewport_rect().size.y * 0.32, 100.0, 230.0))
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(pic)
	vb.add_child(UI.heading(Loc.pick(p["name"]), UI.T_H2, UI.INDIGO))
	if tex != null:  # it shows the chapter, not a portrait
		vb.add_child(UI.label(MapKit.s("people_art"), UI.T_CAPTION, UI.INK_SOFT))
	var card := UI.card(vb)
	side.add_child(card)
	UI.enter(card, "pop")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	side.add_child(row)
	row.add_child(_profile_button(str(p["id"]), 130.0))
	var last_round := _round + 1 >= _queue.size()
	var nb := UI.primary(UI.button(Loc.t("wh_finish") if last_round else Loc.t("wh_next"), _next, Vector2(140, 64)))
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nb)
	if ok:
		Shell.bump(_score_lbl)
	if is_inside_tree():
		_focus.call_deferred(nb)


func _profile_button(pid: String, w: float) -> Button:
	return UI.button_icon("people", Loc.t("wh_profile"), func(): Fx.goto("people", {"back": "whoami", "person": pid}), Vector2(w, 56))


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
	var most := _queue.size() * MAX_CLUES
	var rights := 0
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S2)
	for e in _log:
		rights += 1 if e["right"] else 0
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		var m := UI.mark("ok" if e["right"] else "bad", 28.0)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(m)
		var l := _wrap(UI.label(Loc.t("wh_row") % [Loc.pick(e["name"]), int(e["points"]), int(e["clues"])], UI.T_BODY, UI.INK if e["right"] else UI.RED))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		row.add_child(_profile_button(str(e["id"]), 130.0))
		list.add_child(row)
	var room := MarginContainer.new()  # for the focus ring at the edge of the scroller
	room.add_theme_constant_override("margin_right", 6)
	room.add_theme_constant_override("margin_bottom", 8)
	room.add_child(list)
	Shell.finish(_box, {"won": _score > 0, "head": Loc.t("wh_done") % [_score, most], "stars": rights, "stars_total": _queue.size(),
		"seal": Shell.tier(true, false, _score, most), "body": room, "buttons": [[Loc.t("wh_again"), start, "primary", "Again"]]})
