extends Control
## Two more learning games built only from existing data:
##  "cause": "Vì sao? Rồi sao?" - pick the cause or the result of an event (src/data/causes.json,
##           every item cites its episode and the sentence it comes from).
##  "era":   "Triều đại nào?" - put an event / figure / place card into the right era
##           (same grouping as the timeline: the `era` of each episode).
## Args: back (scene), game ("cause" | "era"; empty shows the chooser).

const Shell := preload("res://src/ui/game_shell.gd")
const One := preload("res://src/ui/minigames.gd")  # question sheet, answer blocks, verdict
const HP := preload("res://src/ui/hub_parts.gd")
const CAUSES := "res://src/data/causes.json"
const PEOPLE := "res://src/data/people.json"
const PLACES := "res://src/data/places.json"
const ROUNDS := {"cause": 7, "era": 8}
const LANES := ["bac", "ngo", "ly", "tran", "ho", "le", "tay", "nguyen", "hien"]
## Episodes whose timeline era does not name a lane on its own.
const LANE_OVERRIDE := {"ep11_bachdang938": "ngo"}
const KIND_KEY := {"event": "g2_kind_event", "person": "g2_kind_person", "place": "g2_kind_place"}

## Picture and icon of each game: [file in assets/art, focus, icon].
const COVERS := {"cause": ["s3_stakes", Vector2(0.60, 0.50), "search"], "era": ["s1_dai_la", Vector2(0.60, 0.42), "home"]}

var args: Dictionary = {}
var _game := ""
var _items: Array = []
var _i := 0
var _right := 0
var _mistakes := 0
var _answered := false
var _content: VBoxContainer
var _score: Label
var _turn: Label
var _sheet: One.Sheet
var _hint: Control       # what to do; the verdict takes its place
var _missed: Array = []  # [question, right answer] of each wrong answer
var _buttons: Array[Button] = []


func _ready() -> void:
	Sfx.music("story")
	_open(str(args.get("game", "")))


static func _json(path: String) -> Dictionary:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return p if p is Dictionary else {}


func _open(game: String) -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_game = game if ROUNDS.has(game) else ""
	var opts := {}
	if _game != "":
		opts = {"help": [Loc.t("g2_" + _game + "_help")], "action": UI.button(Loc.t("g2_other"), func(): _open(""))}
	_content = Shell.open(self, Loc.t("g2_title" if _game == "" else "g2_" + _game), str(args.get("back", "menu")), opts)
	if _game == "":
		_chooser()
		return
	_i = 0
	_right = 0
	_mistakes = 0
	_missed.clear()
	_items = _make_cause_items() if _game == "cause" else _make_era_items()
	if _items.is_empty():
		Shell.intro(_content, {"steps": [Loc.t("g2_empty")]})
		return
	_score = Shell.stat(_content, "score", "coin", 32)
	_score.text = "0"
	_turn = Shell.stat(_content, "round")
	_round()


func _chooser() -> void:
	var frames: Array = []
	var row: Array = []
	var w := (get_viewport_rect().size.x - 92.0 - UI.S4) / 2.0
	var h := clampf(get_viewport_rect().size.y - 350.0, 120.0, 370.0)
	for g: String in ROUNDS:
		row.append(One.cover(Loc.t("g2_" + g), Loc.t("g2_" + g + "_help"), COVERS[g], func(): _open(g), Vector2(w, h), frames))
	One.shelf(One.scroll_list(_content), row, w)
	HP.bake_all(get_tree(), frames)


# ---------------------------------------------------------------- shared helpers

## Items from episodes the player has reached; all of them while there are too few of those.
func _prefer_reached(list: Array, ep_of: Callable, need: int) -> Array:
	var got := list.filter(func(x):
		var id: String = ep_of.call(x)
		return Save.episode_done(id) or (Data.episode(id).get("codex", []) as Array).any(func(c): return Save.has_codex(c["id"])))
	return got if got.size() >= need else list.duplicate()


func _ep_title(id: String) -> String:
	return Loc.pick(Data.episode(id).get("title", id))


func _lane_of(ep_id: String) -> String:
	if LANE_OVERRIDE.has(ep_id):
		return LANE_OVERRIDE[ep_id]
	var era := Loc.pick(Data.episode(ep_id).get("era", ""), "vi").strip_edges()
	if era.contains("Bắc thuộc") and not era.contains("Pháp"):
		return "bac"
	if era.contains("Đinh"):
		return "ngo"
	if era == "Thời Lý":
		return "ly"
	if era == "Thời Trần":
		return "tran"
	if era == "Thời Hồ":
		return "ho"
	if era.contains("Lê sơ"):
		return "le"
	if era.contains("Tây Sơn"):
		return "tay"
	if era.contains("Nguyễn"):
		return "nguyen"
	if era.contains("hiện đại"):
		return "hien"
	return ""  # founding era, early autonomy, divided country: no lane in this game


func _round() -> void:
	var by_key := _i > 0  # "Next" had the focus: the first answer takes it over
	for ch in _content.get_children():
		_content.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_answered = false
	if _i >= _items.size():
		_finish()
		return
	_turn.text = Loc.t("g2_round") % [_i + 1, _items.size()]
	_sheet = One.Sheet.new()
	if _game == "cause":
		_round_cause(_items[_i])
	else:
		_round_era(_items[_i])
	if by_key and not _buttons.is_empty():
		_buttons[0].grab_focus()


## Verdict + the sentence from the game's own data that settles the question.
func _verdict(ok: bool, correct_line: String, source: String, src_title: String, learned: Array) -> void:
	_answered = true
	if ok:
		_right += 1
		_score.text = str(_right)
		Shell.bump(_score)
	else:
		_mistakes += 1
		_missed.append(learned)
	Sfx.play("good" if ok else "bad")
	var rest: Array = []
	if not ok:
		rest.append(UI.label(correct_line, UI.T_BODY))
	rest.append(UI.label(Loc.t("g2_source") % src_title, UI.T_MICRO, UI.INK_SOFT))
	rest.append(UI.rich(source, UI.T_CAPTION))
	_hint.get_parent().remove_child(_hint)
	_hint.queue_free()
	_sheet.show_verdict(One.verdict(ok, Loc.t("g2_right" if ok else "g2_wrong"), rest))
	var last := _i + 1 >= _items.size()
	var next := UI.primary(UI.button(Loc.t("g2_finish" if last else "g2_next"), func():
		_i += 1
		_round(), Vector2(320, 64)))
	next.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_sheet.foot.add_child(next)
	next.grab_focus()


func _finish() -> void:
	var merit := maxi(1, 6 - _mistakes)
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win")
	Shell.finish(_content, {"won": _right > 0, "head": Loc.t("g2_perfect") if _mistakes == 0 else Loc.t("g2_score") % [_right, _items.size()],
		"score": _right, "score_fmt": "%d/" + str(_items.size()), "seal": Shell.tier(true, _mistakes == 0, -1, 0),
		"best": "+%d %s" % [merit, Loc.t("hud_merit")],
		"learn": _missed.slice(0, One.LEARN_MAX).map(func(m: Array) -> String: return One.lesson(m[0], m[1])),
		"buttons": [[Loc.t("g2_other"), func(): _open(""), "quiet"], [Loc.t("g2_again"), func(): _open(_game), "primary", "Again"]]})


# ---------------------------------------------------------------- game 1: cause / effect

func _make_cause_items() -> Array:
	var all: Array = (_json(CAUSES).get("items", []) as Array).filter(func(x): return not x.get("uncertain", false))
	var pool := _prefer_reached(all, func(x): return str(x["episode"]), ROUNDS["cause"])
	pool.shuffle()
	var out: Array = []
	for it: Dictionary in pool:
		var wrong := all.filter(func(o): return o["kind"] == it["kind"] and o["episode"] != it["episode"])
		if wrong.size() < 3:
			continue
		wrong.shuffle()
		var opts: Array = [{"t": it["answer"], "ok": true}]
		for k in 3:
			opts.append({"t": wrong[k]["answer"], "ok": false})
		opts.shuffle()
		out.append({"it": it, "opts": opts})
		if out.size() >= ROUNDS["cause"]:
			break
	return out


func _round_cause(r: Dictionary) -> void:
	var it: Dictionary = r["it"]
	_content.add_child(_sheet)
	_sheet.most = 1100.0
	var ask := UI.label(Loc.t("g2_q_cause" if it["kind"] == "cause" else "g2_q_effect"), UI.T_BODY_L, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	ask.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	_sheet.col.add_child(ask)
	var event := VBoxContainer.new()
	event.add_theme_constant_override("separation", UI.S1)
	var tag := UI.badge(Loc.t("g2_event"), "indigo")
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	event.add_child(tag)
	event.add_child(One.big_text(it["event"], UI.T_H2, UI.RED_DEEP))
	_sheet.col.add_child(UI.card(event, "gold"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S4)
	grid.add_theme_constant_override("v_separation", UI.S4)
	_sheet.col.add_child(grid)
	var opts: Array = r["opts"]
	for k in opts.size():
		var o: Dictionary = opts[k]
		var b := One.option("%s.  %s" % ["ABCD"[k], Loc.pick(o["t"])], func(): pass, "indigo", 92)
		b.set_meta("ok", o["ok"])
		b.pressed.connect(func():
			if _answered:
				return
			for x in _buttons:
				One.settle(x, x.get_meta("ok"), x == b)
				x.visible = x.get_meta("ok") or x == b  # the other two make room for the explanation
			_cause_verdict(it, bool(o["ok"])))
		grid.add_child(b)
		_buttons.append(b)
	_hint = UI.label(Loc.t("g2_cause_help"), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet.foot.add_child(_hint)
	UI.enter(_sheet.panel)


func _cause_verdict(it: Dictionary, ok: bool) -> void:
	var src: Dictionary = it["source"]
	_verdict(ok, Loc.t("g2_correct_is") % Loc.pick(it["answer"]), "“" + Loc.both(src) + "”", _ep_title(str(it["episode"])),
		[Loc.pick(it["event"]), Loc.pick(it["answer"])])


# ---------------------------------------------------------------- game 2: which era

func _make_era_items() -> Array:
	var events: Array = []
	for e: Dictionary in Data.episodes:
		var id := str(e["id"])
		if _lane_of(id) != "":
			events.append({"kind": "event", "text": e["title"], "ep": id, "lane": _lane_of(id),
				"expl": e.get("blurb", ""), "key": id})
	var people: Array = []
	for p: Dictionary in _json(PEOPLE).get("people", []):
		var lane := _lane_of(str(p["episode"]))
		if lane != "" and not p.get("uncertain", false):
			people.append({"kind": "person", "text": p["name"], "ep": p["episode"], "lane": lane,
				"expl": p["line"], "key": p["id"]})
	var places: Array = []
	for p: Dictionary in _json(PLACES).get("places", []):
		if p.get("uncertain", false):
			continue
		var lanes := {}
		for id: String in p["episodes"]:
			lanes[_lane_of(id)] = true
		if lanes.size() == 1 and not lanes.has(""):
			places.append({"kind": "place", "text": p["name"], "ep": p["episodes"][0], "lane": lanes.keys()[0],
				"expl": p["clue"], "key": p["id"]})
	var by_ep := func(c: Dictionary) -> String: return str(c["ep"])
	var out: Array = []
	for pair: Array in [[events, 3], [people, 3], [places, 2]]:
		var pool := _prefer_reached(pair[0], by_ep, pair[1])
		pool.shuffle()
		out.append_array(pool.slice(0, pair[1]))
	# top up if one kind ran short, then mix
	var rest: Array = events + people + places
	rest.shuffle()
	for c: Dictionary in rest:
		if out.size() >= ROUNDS["era"]:
			break
		if not out.any(func(o): return o["key"] == c["key"] and o["kind"] == c["kind"]):
			out.append(c)
	out.shuffle()
	return out


func _round_era(c: Dictionary) -> void:
	var box := HBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", UI.S4)
	_content.add_child(box)
	# left: the card to place, then the verdict
	_sheet.fill = true
	_sheet.size_flags_stretch_ratio = 0.72
	box.add_child(_sheet)
	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", UI.S2)
	var card := UI.card(cv, "gold")
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_DRAG
	card.custom_minimum_size = Vector2(0, 150)
	var tag := UI.badge(Loc.t(KIND_KEY[c["kind"]]), "indigo")
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cv.add_child(tag)
	cv.add_child(One.big_text(c["text"], UI.T_H2, UI.RED_DEEP))
	card.set_drag_forwarding(_drag_card.bind(c), Callable(), Callable())
	_sheet.col.add_child(card)
	_hint = UI.label(Loc.t("g2_era_ask"), UI.T_BODY, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_sheet.col.add_child(_hint)
	UI.enter(card, "pop")
	# right: 3 x 3 era boxes, oldest first
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S4)
	box.add_child(grid)
	for lane: String in LANES:
		var b := One.option(Loc.t("g2_lane_" + lane), func(): pass, "indigo", 72)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H3))
		b.set_meta("lane", lane)
		b.pressed.connect(_place.bind(c, lane))
		b.set_drag_forwarding(Callable(),
			func(_pos: Vector2, d: Variant) -> bool: return not _answered and d is Dictionary and d.has("card"),
			func(_pos: Vector2, _d: Variant) -> void: _place(c, lane))
		grid.add_child(b)
		_buttons.append(b)


func _drag_card(_pos: Vector2, c: Dictionary) -> Variant:
	if _answered:
		return null
	set_drag_preview(UI.card(UI.heading(Loc.pick(c["text"]), UI.T_H3, UI.RED_DEEP), "gold"))
	return {"card": true}


func _place(c: Dictionary, lane: String) -> void:
	if _answered:
		return
	var want: String = c["lane"]
	for b in _buttons:
		One.settle(b, b.get_meta("lane") == want, b.get_meta("lane") == lane)
	var expl := Loc.both(c["expl"])
	if c["kind"] == "person" or c["kind"] == "place":
		expl = "“" + expl + "”"
	_verdict(lane == want, Loc.t("g2_era_is") % Loc.t("g2_lane_" + want), expl, _ep_title(str(c["ep"])),
		[Loc.pick(c["text"]), Loc.t("g2_lane_" + want)])
