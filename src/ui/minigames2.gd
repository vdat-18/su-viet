extends Control
## Two more learning games built only from existing data:
##  "cause": "Vì sao? Rồi sao?" - pick the cause or the result of an event (src/data/causes.json,
##           every item cites its episode and the sentence it comes from).
##  "era":   "Triều đại nào?" - put an event / figure / place card into the right era
##           (same grouping as the timeline: the `era` of each episode).
## Args: back (scene), game ("cause" | "era"; empty shows the chooser).

const CAUSES := "res://src/data/causes.json"
const PEOPLE := "res://src/data/people.json"
const PLACES := "res://src/data/places.json"
const ROUNDS := {"cause": 7, "era": 8}
const LANES := ["bac", "ngo", "ly", "tran", "ho", "le", "tay", "nguyen", "hien"]
## Episodes whose timeline era does not name a lane on its own.
const LANE_OVERRIDE := {"ep11_bachdang938": "ngo"}
const KIND_KEY := {"event": "g2_kind_event", "person": "g2_kind_person", "place": "g2_kind_place"}

var args: Dictionary = {}
var _game := ""
var _items: Array = []
var _i := 0
var _right := 0
var _mistakes := 0
var _answered := false
var _content: VBoxContainer
var _body: Control
var _feedback: VBoxContainer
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
	_content = UI.page(self, Loc.t("g2_title" if _game == "" else "g2_" + _game), str(args.get("back", "menu")))
	if _game == "":
		for g: String in ROUNDS:
			var b := UI.button(Loc.t("g2_" + g), func(): _open(g), Vector2(640, 96))
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_content.add_child(b)
			_content.add_child(UI.label(Loc.t("g2_" + g + "_help"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
		return
	_i = 0
	_right = 0
	_mistakes = 0
	_items = _make_cause_items() if _game == "cause" else _make_era_items()
	var top := HBoxContainer.new()
	top.add_child(UI.button(Loc.t("g2_other"), func(): _open(""), Vector2(220, 48)))
	_content.add_child(top)
	if _items.is_empty():
		_content.add_child(UI.label(Loc.t("g2_empty"), 24, UI.INDIGO))
		return
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	_body = vb
	_round()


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


func _clear_body() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_answered = false


func _round() -> void:
	_clear_body()
	if _i >= _items.size():
		_finish()
		return
	_body.add_child(UI.label(Loc.t("g2_round") % [_i + 1, _items.size()], 18, UI.INDIGO))
	if _game == "cause":
		_round_cause(_items[_i])
	else:
		_round_era(_items[_i])


## Verdict area on its own paper plate, so the text stays readable over the background art.
func _feedback_box(parent: Control) -> void:
	_feedback = VBoxContainer.new()
	_feedback.add_theme_constant_override("separation", 6)
	var plate := UI.panel(_feedback)
	plate.visible = false
	parent.add_child(plate)


func _next_button(box: Control) -> void:
	var last := _i + 1 >= _items.size()
	var next := UI.primary(UI.button(Loc.t("g2_finish" if last else "g2_next"), func():
		_i += 1
		_round(), Vector2(280, 60)))
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(next)


## Verdict + the sentence from the game's own data that settles the question.
func _verdict(ok: bool, correct_line: String, source: String, src_title: String) -> void:
	_answered = true
	(_feedback.get_parent() as Control).visible = true
	if ok:
		_right += 1
	else:
		_mistakes += 1
	Sfx.play("good" if ok else "bad")
	_feedback.add_child(UI.label(Loc.t("g2_right" if ok else "g2_wrong"), 26, UI.GREEN if ok else UI.RED))
	if not ok:
		_feedback.add_child(UI.label(correct_line, 21, UI.INK))
	_feedback.add_child(UI.label(Loc.t("g2_source") % src_title, 16, Color(UI.INK, 0.75)))
	_feedback.add_child(UI.rich(source, 19))
	_next_button(_feedback)


func _finish() -> void:
	var merit := maxi(1, 6 - _mistakes)
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win")
	var txt := Loc.t("g2_perfect") if _mistakes == 0 else Loc.t("g2_score") % [_right, _items.size()]
	_body.add_child(UI.label("%s   +%d %s" % [txt, merit, Loc.t("hud_merit")], 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	hb.add_child(UI.button(Loc.t("g2_again"), func(): _open(_game), Vector2(240, 60)))
	hb.add_child(UI.button(Loc.t("g2_other"), func(): _open(""), Vector2(240, 60)))
	_body.add_child(hb)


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
	_body.add_child(UI.label(Loc.t("g2_q_cause" if it["kind"] == "cause" else "g2_q_effect"), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(UI.panel(UI.rich("[center]%s: [b]%s[/b][/center]" % [Loc.t("g2_event"), Loc.both(it["event"])], 26)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var opts: Array = r["opts"]
	for k in opts.size():
		var o: Dictionary = opts[k]
		var b := UI.button("%s.  %s" % ["ABCD"[k], Loc.pick(o["t"])], func(): pass, Vector2(580, 92))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("ok", o["ok"])
		b.pressed.connect(func():
			if _answered:
				return
			for x in _buttons:
				if x.get_meta("ok"):
					x.text = "✔ " + x.text
				elif x == b:
					x.text = "✘ " + x.text
				x.disabled = true
			_cause_verdict(it, bool(o["ok"])))
		grid.add_child(b)
		_buttons.append(b)
	_feedback_box(_body)


func _cause_verdict(it: Dictionary, ok: bool) -> void:
	var src: Dictionary = it["source"]
	_verdict(ok, Loc.t("g2_correct_is") % Loc.pick(it["answer"]), "“" + Loc.both(src) + "”", _ep_title(str(it["episode"])))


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
	box.add_theme_constant_override("separation", 16)
	_body.add_child(box)
	# left: the card to place, then the verdict
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 10)
	box.add_child(left)
	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := UI.panel(cv)
	card.custom_minimum_size = Vector2(0, 150)
	cv.add_child(UI.label(Loc.t(KIND_KEY[c["kind"]]), 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	cv.add_child(UI.label(Loc.pick(c["text"]), 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if Loc.bilingual and Loc.pick(c["text"]) != Loc.pick(c["text"], Loc.other()):
		cv.add_child(UI.label(Loc.pick(c["text"], Loc.other()), 18, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	card.set_drag_forwarding(_drag_card.bind(c), Callable(), Callable())
	left.add_child(card)
	left.add_child(UI.label(Loc.t("g2_era_ask"), 18, UI.INDIGO))
	_feedback_box(left)
	# right: 3 x 3 era boxes
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for lane: String in LANES:
		var b := UI.button(Loc.t("g2_lane_" + lane), func(): pass, Vector2(250, 118))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	set_drag_preview(UI.panel(UI.label(Loc.pick(c["text"]), 24, UI.RED)))
	return {"card": true}


func _place(c: Dictionary, lane: String) -> void:
	if _answered:
		return
	var want: String = c["lane"]
	for b in _buttons:
		var l: String = b.get_meta("lane")
		if l == want:
			b.text = "✔ " + b.text
		elif l == lane:
			b.text = "✘ " + b.text
		b.disabled = true
	var expl := Loc.both(c["expl"])
	if c["kind"] == "person" or c["kind"] == "place":
		expl = "“" + expl + "”"
	_verdict(lane == want, Loc.t("g2_era_is") % Loc.t("g2_lane_" + want), expl, _ep_title(str(c["ep"])))
