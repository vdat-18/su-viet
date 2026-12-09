extends Control
## Three mini games built from existing content: "who" (people.json), "place" (places.json),
## "tf" (episode quiz questions shown with one proposed answer).
## Args: back (scene), game ("who" | "place" | "tf"; empty shows the chooser).

const Map := preload("res://src/ui/vnmap.gd")
const PEOPLE := "res://src/data/people.json"
## Games on their own screens, offered next to the three here: [route, name key, help key].
const MORE_GAMES := [
	["jigsaw", "sp_n_jigsaw", "sp_d_jigsaw"], ["spotdiff", "sp_n_spotdiff", "sp_d_spotdiff"],
	["drum", "sp_n_drum", "sp_d_drum"], ["memory", "sp_n_memory", "sp_d_memory"],
	["colouring", "tm_title", "mg_colour_help"], ["stickers", "sk_title", "mg_sticker_help"], ["village", "vl_title", "vl_help_menu"], ["river", "rv_title", "rv_help"],
]
const ROUNDS := {"who": 6, "place": 6, "tf": 8}
const SWIPE := 120.0
const PLACE_GAP := 2.0  # degrees between offered places, so their markers do not crowd

var args: Dictionary = {}
var _game := ""
var _items: Array = []
var _i := 0
var _right := 0
var _answered := false
var _content: VBoxContainer
var _body: VBoxContainer
var _feedback: VBoxContainer
var _answers: Array[Button] = []
var _drag_from := Vector2.INF
var _truth := false
var _all: Array = []   # full people / places list, for wrong options


func _ready() -> void:
	Sfx.music("story")
	_open(str(args.get("game", "")))


func _open(game: String) -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_game = game if ROUNDS.has(game) else ""
	_content = UI.page(self, Map.s("mg_title" if _game == "" else "mg_" + _game), str(args.get("back", "menu")))
	if _game == "":
		_chooser()
		return
	_i = 0
	_right = 0
	_items = _make_items()
	var top := HBoxContainer.new()
	top.add_child(UI.button(Map.s("mg_other"), func(): _open(""), Vector2(220, 56)))
	_content.add_child(top)
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	var plate := UI.panel(_body)  # keeps text readable over the background art
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(plate)
	_round()


func _chooser() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	var scroll := ScrollContainer.new()  # small screens and large text
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	_content.add_child(scroll)
	for g: String in ROUNDS:
		_tile(grid, Map.s("mg_" + g), Map.s("mg_" + g + "_help"), func(): _open(g))
	for it: Array in MORE_GAMES:
		var route: String = it[0]
		_tile(grid, Loc.t(it[1]), Loc.t(it[2]), func(): Fx.goto(route, {"back": "minigames"}))


func _tile(grid: GridContainer, title: String, help: String, go: Callable) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := UI.button(title, go, Vector2(0, 96))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(b)
	box.add_child(UI.label(help, 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	grid.add_child(box)


## Entries from episodes the player has reached; all entries while there are too few of those.
func _reached(list: Array, eps_of: Callable, need: int) -> Array:
	var got := list.filter(func(x):
		for id: String in eps_of.call(x):
			if Save.episode_done(id) or (Data.episode(id).get("codex", []) as Array).any(func(c): return Save.has_codex(c["id"])):
				return true
		return false)
	return got if got.size() >= need else list.duplicate()


func _make_items() -> Array:
	var n: int = ROUNDS[_game]
	var pool: Array = []
	match _game:
		"who":
			_all = Map.read_json(PEOPLE).get("people", [])
			pool = _reached(_all, func(p): return [p["episode"]], n)
		"place":
			_all = Map.read_json(Map.PLACES).get("places", [])
			pool = _reached(_all, func(p): return p["episodes"], n)
		"tf":
			# "Which of the following ..." questions make no sense with a single answer shown.
			var usable := Data.quiz.filter(func(q):
				var t := str(q["q"]["vi"])
				return not t.contains("sau đây") and not t.contains("dưới đây"))
			pool = _reached(usable, func(q): return [q["episode"]], n)
	pool.shuffle()
	return pool.slice(0, n)


func _round() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_answers.clear()
	_answered = false
	_drag_from = Vector2.INF
	if _i >= _items.size():
		_finish()
		return
	var item: Dictionary = _items[_i]
	_body.add_child(UI.label(Map.s("mg_round") % [_i + 1, _items.size()], 18, UI.INDIGO))
	match _game:
		"who": _round_who(item)
		"place": _round_place(item)
		"tf": _round_tf(item)


func _feedback_box(parent: Control) -> void:
	_feedback = VBoxContainer.new()
	_feedback.add_theme_constant_override("separation", 8)
	parent.add_child(_feedback)


func _round_who(item: Dictionary) -> void:
	_body.add_child(UI.label(Map.s("mg_q_who"), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(UI.panel(UI.rich("[center][b]" + Loc.both(item["event"]) + "[/b][/center]", 26)))
	var others := _all.filter(func(p): return p["id"] != item["id"])
	others.shuffle()
	var opts: Array = [item, others[0], others[1]]
	opts.shuffle()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	for p: Dictionary in opts:
		var ok: bool = p["id"] == item["id"]
		var b := UI.button(Loc.pick(p["name"]), func(): pass, Vector2(370, 100))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.set_meta("ok", ok)
		b.pressed.connect(func():
			if _answered:
				return
			for o in _answers:
				if o.get_meta("ok"):
					o.text = "✔ " + o.text
				elif o == b:
					o.text = "✘ " + o.text
				o.disabled = true
			_result(ok, Loc.pick(item["name"]), ""))
		row.add_child(b)
		_answers.append(b)
	_feedback_box(_body)


func _round_place(item: Dictionary) -> void:
	var opts: Array = [item]
	var others := _all.duplicate()
	others.shuffle()
	for p: Dictionary in others:
		if opts.size() >= 4:
			break
		if opts.all(func(o): return Vector2(o["lon"], o["lat"]).distance_to(Vector2(p["lon"], p["lat"])) > PLACE_GAP):
			opts.append(p)
	opts.shuffle()
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	_body.add_child(hb)
	var map := Map.MapView.new()
	map.custom_minimum_size = Vector2(600, 420)
	map.island_names = [Map.s("map_hoang_sa"), Map.s("map_truong_sa")]
	for k in opts.size():
		map.places.append({"id": opts[k]["id"], "lat": opts[k]["lat"], "lon": opts[k]["lon"], "text": "ABCD"[k], "tip": ""})
	hb.add_child(map)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	hb.add_child(side)
	side.add_child(UI.label(Map.s("mg_q_place") % Loc.pick(item["name"]), 30, UI.RED))
	side.add_child(UI.rich(Loc.both(item["clue"]), 21))
	side.add_child(UI.label(Map.s("map_note"), 15))
	_feedback_box(side)
	map.picked.connect(func(id: String):
		if _answered:
			return
		var letter := ""
		for mp: Dictionary in map.places:
			if mp["id"] == item["id"]:
				letter = str(mp["text"])
				mp["text"] = "✔"
			elif mp["id"] == id:
				mp["text"] = "✘"
		map.selected = item["id"]
		map.rebuild.call_deferred()
		_result(id == item["id"], "%s – %s" % [letter, Loc.pick(item["name"])], ""))


func _round_tf(item: Dictionary) -> void:
	var choices: Array = item["choices"]
	var ans := int(item["answer"])
	_truth = randf() < 0.5
	var shown := ans if _truth else (ans + 1 + randi() % (choices.size() - 1)) % choices.size()
	_body.add_child(UI.label(Map.s("mg_q_tf"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var rich := UI.rich("[center]%s\n[b]%s: %s[/b][/center]" % [Loc.both(item["q"]), Map.s("mg_answer"), Loc.pick(choices[shown])], 25)
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := UI.panel(rich)
	card.custom_minimum_size = Vector2(0, 150)
	card.offset_transform_enabled = true
	card.gui_input.connect(_on_card_input.bind(card))
	_body.add_child(card)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	_body.add_child(row)
	for v: bool in [false, true]:
		var b := UI.button(Map.s("mg_true" if v else "mg_false"), func(): _judge(v), Vector2(360, 100))
		b.add_theme_font_size_override("font_size", 32)
		row.add_child(b)
		_answers.append(b)
	_body.add_child(UI.label(Map.s("mg_tf_help"), 16, Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	_feedback_box(_body)


## Drag the card right for "true", left for "false" (touch arrives as emulated mouse events).
func _on_card_input(ev: InputEvent, card: Control) -> void:
	if _answered:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_drag_from = ev.global_position
		elif _drag_from != Vector2.INF:
			var dx: float = ev.global_position.x - _drag_from.x
			_drag_from = Vector2.INF
			card.offset_transform_position = Vector2.ZERO
			if absf(dx) >= SWIPE:
				_judge(dx > 0.0)
	elif ev is InputEventMouseMotion and _drag_from != Vector2.INF:
		card.offset_transform_position = Vector2(ev.global_position.x - _drag_from.x, 0)


func _judge(said: bool) -> void:
	if _answered:
		return
	for b in _answers:
		b.disabled = true
	var item: Dictionary = _items[_i]
	_result(said == _truth, Loc.pick(item["choices"][int(item["answer"])]), Loc.pick(item.get("explain", "")))


func _result(ok: bool, correct: String, explain: String) -> void:
	_answered = true
	if ok:
		_right += 1
	Sfx.play("good" if ok else "bad")
	var head := Map.s("mg_right" if ok else "mg_wrong")
	_feedback.add_child(UI.label("%s  %s" % [head, Map.s("mg_correct_is") % correct], 22, UI.GREEN if ok else UI.RED))
	if explain != "":
		_feedback.add_child(UI.label(explain, 19))
	var next := UI.primary(UI.button(Map.s("mg_next"), func():
		_i += 1
		_round(), Vector2(280, 56)))
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_feedback.add_child(next)


func _finish() -> void:
	var merit := maxi(1, _right >> 1)
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win")
	_body.add_child(UI.label("%s   +%d %s" % [Map.s("mg_score") % [_right, _items.size()], merit, Loc.t("hud_merit")], 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var again := UI.button(Map.s("mg_again"), func(): _open(_game), Vector2(260, 60))
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(again)
