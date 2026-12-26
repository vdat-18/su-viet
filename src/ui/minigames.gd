extends Control
## Three mini games built from existing content: "who" (people.json), "place" (places.json),
## "tf" (episode quiz questions shown with one proposed answer).
## Args: back (scene), game ("who" | "place" | "tf"; empty shows the chooser).

const Map := preload("res://src/ui/vnmap.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const HP := preload("res://src/ui/hub_parts.gd")
const EL := preload("res://src/core/explore_logic.gd")
const PEOPLE := "res://src/data/people.json"
## Games on their own screens, offered next to the three here: [route, name key, help key, icon].
const MORE_GAMES := [
	["jigsaw", "sp_n_jigsaw", "sp_d_jigsaw", "hand"], ["spotdiff", "sp_n_spotdiff", "sp_d_spotdiff", "search"],
	["drum", "sp_n_drum", "sp_d_drum", "drum"], ["memory", "sp_n_memory", "sp_d_memory", "replay"],
	["colouring", "tm_title", "mg_colour_help", "kite"], ["stickers", "sk_title", "mg_sticker_help", "star"],
	["village", "vl_title", "vl_help_menu", "home"], ["river", "rv_title", "rv_help", "map"],
]
## Picture and icon of the three games here: [file in assets/art, focus, icon].
const COVERS := {
	"who": ["s5_victory", Vector2(0.68, 0.22), "people"], "place": ["s2_meet", Vector2(0.52, 0.42), "map"],
	"tf": ["bg_hub", Vector2(0.44, 0.62), "check"],
}
const ROUNDS := {"who": 6, "place": 6, "tf": 8}
const SWIPE := 120.0
const PLACE_GAP := 2.0  # degrees between offered places, so their markers do not crowd
const LEARN_MAX := 3    # missed questions shown again on the end card

var args: Dictionary = {}
var _game := ""
var _items: Array = []
var _i := 0
var _right := 0
var _answered := false
var _content: VBoxContainer
var _score: Label
var _turn: Label
var _sheet: Sheet
var _hint: Label         # what to do; the verdict takes its place
var _missed: Array = []  # [question, right answer] of each wrong answer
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
	var opts := {}
	if _game != "":
		opts = {"help": [Map.s("mg_" + _game + "_help")], "action": UI.button(Map.s("mg_other"), func(): _open(""))}
	_content = Shell.open(self, Map.s("mg_title" if _game == "" else "mg_" + _game), str(args.get("back", "menu")), opts)
	if _game == "":
		_chooser()
		return
	_i = 0
	_right = 0
	_missed.clear()
	_items = _make_items()
	_score = Shell.stat(_content, "score", "coin", 32)
	_score.text = "0"
	_turn = Shell.stat(_content, "round")
	_round()


func _chooser() -> void:
	var col := scroll_list(_content)
	var frames: Array = []
	var row: Array = []
	var w := (get_viewport_rect().size.x - 92.0 - 2.0 * UI.S4) / 3.0
	var h := 164.0 if w < 420.0 else 148.0  # larger text on phones needs the room
	for g: String in ROUNDS:
		row.append(cover(Map.s("mg_" + g), Map.s("mg_" + g + "_help"), COVERS[g], func(): _open(g), Vector2(w, h), frames))
	shelf(col, row, w)
	var tried := EL.mark_tried(Save.get_v(EL.TRIED_KEY, []), "")
	w = (get_viewport_rect().size.x - 92.0 - 3.0 * UI.S4) / 4.0
	for at in range(0, MORE_GAMES.size(), 4):
		row = []
		for it: Array in MORE_GAMES.slice(at, at + 4):
			var route: String = it[0]
			var b: Button = HP.tile(Loc.t(it[1]), Loc.t(it[2]), route, "", func(): Fx.goto(route, {"back": "minigames"}), tried.has(route))
			b.icon = UI.icon_tex(it[3], 40, Color.WHITE)
			row.append(b)
		shelf(col, row, w)
	HP.bake_all(get_tree(), frames)


# ---------------------------------------------------------------- parts shared with minigames2.gd

## Column of rows that scrolls when the screen is small, with room for focus rings.
static func scroll_list(parent: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	parent.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	scroll.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	pad.add_child(col)
	return col


## One row of tiles, all as tall as the one with the longest caption.
static func shelf(col: Control, row: Array, w: float) -> void:
	HP.level(row, w)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S4)
	for b: Button in row:
		hb.add_child(b)
	col.add_child(hb)


## A game with its picture on top. `size` is the width of the block and the height of the picture; art: [file, focus, icon].
## The picture is cut later: pass `frames` to HP.bake_all().
static func cover(title: String, desc: String, art: Array, cb: Callable, size: Vector2, frames: Array) -> Button:
	var b: Button = HP.tile(title, desc, "", "red", cb)
	b.icon = UI.icon_tex(art[2], 40, Color.WHITE)
	var d: Dictionary = b.get_meta("hub")
	var m: Vector4 = d.margins
	d.kind = "cover%d" % int(size.y)
	d.margins = Vector4(m.x, size.y + 20.0, m.z, m.w)
	b.custom_minimum_size.y += size.y + 12.0
	HP._dress(b)
	var f: Control = HP.art_frame(Vector2(floorf(size.x) - 24.0, size.y), [art[0], art[1]])
	b.get_node("over").add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	f.offset_left = 12.0
	f.offset_right = -12.0
	f.offset_top = 12.0
	f.offset_bottom = 12.0 + size.y
	frames.append(f)
	return b


## Paper sheet for one question: `col` scrolls when the words need more room than there is, `foot` stays in view.
class Sheet extends Container:
	var panel: PanelContainer
	var scroll := ScrollContainer.new()
	var col := VBoxContainer.new()
	var foot := HBoxContainer.new()
	var most := 980.0
	var fill := false  # as tall as the room, not as its words
	var _top := -1.0   # held here once the answer is given, so the question does not jump

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", UI.S3)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.follow_focus = true
		vb.add_child(scroll)
		var pad := MarginContainer.new()  # focus rings and the lower edge of buttons
		for side: Array in [["left", 6], ["right", 6], ["top", 6], ["bottom", 8]]:
			pad.add_theme_constant_override("margin_" + str(side[0]), side[1])
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(pad)
		col.add_theme_constant_override("separation", UI.S4)
		pad.add_child(col)
		foot.alignment = BoxContainer.ALIGNMENT_CENTER
		foot.custom_minimum_size.y = 68
		vb.add_child(foot)
		panel = UI.panel(vb)
		add_child(panel)
		pad.minimum_size_changed.connect(queue_sort)

	## The verdict is in: the sheet grows downwards only, and shows it when the words do not all fit.
	func show_verdict(card: Control) -> void:
		_top = panel.position.y
		col.add_child(card)
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(card) and card.is_inside_tree():
			scroll.ensure_control_visible(card)

	func _get_minimum_size() -> Vector2:
		return Vector2(0, panel.get_combined_minimum_size().y + 60.0)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var words := (scroll.get_child(0) as Control).get_combined_minimum_size().y
		var need := panel.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y + words
		var h := size.y if fill else minf(need, size.y)
		var w := minf(most, size.x)
		fit_child_in_rect(panel, Rect2(Vector2((size.x - w) * 0.5, (size.y - h) * 0.4 if _top < 0.0 else minf(_top, size.y - h)).floor(), Vector2(w, h)))


## A big answer block; it keeps its words at any length.
static func option(text: String, cb: Callable, tone: String, h := 100.0) -> Button:
	var b := UI.button(text, cb, Vector2(140, h))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UI.tone(b, tone)


## An answered block: green when it was right, red when it was picked by mistake, dull otherwise.
static func settle(b: Button, right: bool, picked: bool, sign := true) -> void:
	b.disabled = true
	if not right and not picked:
		return
	UI.tone(b, "jade" if right else "red")
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.add_theme_color_override("font_disabled_color", UI.INK)
	if sign:  # also told apart without colour
		b.text = ("✔ " if right else "✘ ") + b.text


## Right or wrong, and why. `rest`: more controls under the first line.
static func verdict(ok: bool, head: String, rest: Array) -> PanelContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var m := UI.mark("ok" if ok else "bad", 36.0)
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(m)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", UI.S1)
	row.add_child(vb)
	vb.add_child(UI.heading(plain(head), UI.T_H3, UI.GREEN_DEEP if ok else UI.RED_DEEP))
	for c: Control in rest:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE  # a finger on the words scrolls them
		vb.add_child(c)
	var card := UI.card(row, "jade" if ok else "red")
	UI.enter(card, "pop")
	return card


## "✔ Right!" -> "Right!": the mark is drawn beside it.
static func plain(text: String) -> String:
	return text.trim_prefix("✔").trim_prefix("✘").strip_edges()


## One line of "what you learned": the question, then its answer in green.
static func lesson(question: String, answer: String) -> String:
	return "%s\n[color=#%s]%s[/color]" % [question.replace("[", "[lb]"), UI.GREEN.to_html(false), answer.replace("[", "[lb]")]


## Text of the player's language, large, with the other language small under it in bilingual mode.
static func big_text(v: Variant, token: int, color: Color) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	var h := UI.heading(Loc.pick(v), token, color)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(h)
	if Loc.bilingual and v is Dictionary and Loc.pick(v, Loc.other()) != Loc.pick(v):
		vb.add_child(UI.label(Loc.pick(v, Loc.other()), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	return vb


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
	var by_key := _i > 0  # "Next" had the focus: the first answer takes it over
	for ch in _content.get_children():
		_content.remove_child(ch)
		ch.queue_free()
	_answers.clear()
	_answered = false
	_drag_from = Vector2.INF
	if _i >= _items.size():
		_finish()
		return
	var item: Dictionary = _items[_i]
	_turn.text = Map.s("mg_round") % [_i + 1, _items.size()]
	_sheet = Sheet.new()
	match _game:
		"who": _round_who(item)
		"place": _round_place(item)
		"tf": _round_tf(item)
	if by_key and not _answers.is_empty():
		_answers[0].grab_focus()


func _ask(text: String) -> void:
	var l := UI.label(text, UI.T_BODY_L, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	_sheet.col.add_child(l)


## What to do, where "Next" will stand after the answer.
func _add_hint(text: String, to: Control) -> void:
	_hint = UI.label(text, UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(_hint)


func _round_who(item: Dictionary) -> void:
	_content.add_child(_sheet)
	_ask(Map.s("mg_q_who"))
	var deed := HBoxContainer.new()
	deed.add_theme_constant_override("separation", UI.S4)
	deed.add_child(UI.seal("?", 76, UI.INDIGO))
	deed.add_child(big_text(item["event"], UI.T_H2, UI.INK))
	deed.custom_minimum_size.y = 120
	_sheet.col.add_child(UI.card(deed, "gold"))
	var others := _all.filter(func(p): return p["id"] != item["id"])
	others.shuffle()
	var opts: Array = [item, others[0], others[1]]
	opts.shuffle()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	_sheet.col.add_child(row)
	for p: Dictionary in opts:
		var ok: bool = p["id"] == item["id"]
		var b := option(Loc.pick(p["name"]), func(): pass, "indigo", 108)
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H3))
		b.set_meta("ok", ok)
		b.pressed.connect(func():
			if _answered:
				return
			for o in _answers:
				settle(o, o.get_meta("ok"), o == b)
			_result(ok, Loc.pick(item["name"]), "", [Loc.pick(item["event"]), Loc.pick(item["name"])]))
		row.add_child(b)
		_answers.append(b)
	_add_hint(Map.s("mg_who_help"), _sheet.foot)
	UI.enter(_sheet.panel)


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
	hb.add_theme_constant_override("separation", UI.S4)
	_content.add_child(hb)
	var map := Map.MapView.new()
	map.custom_minimum_size = Vector2(400, 200)
	map.island_names = [Map.s("map_hoang_sa"), Map.s("map_truong_sa")]
	for k in opts.size():
		map.places.append({"id": opts[k]["id"], "lat": opts[k]["lat"], "lon": opts[k]["lon"], "text": "ABCD"[k], "tip": ""})
	var mat := UI.card(map)  # the map as a print on its paper edge
	mat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mat.size_flags_stretch_ratio = 1.35
	hb.add_child(mat)
	_sheet.fill = true
	hb.add_child(_sheet)
	_sheet.col.add_child(UI.misprint(UI.heading(Map.s("mg_q_place") % Loc.pick(item["name"]), UI.T_H2)))
	_sheet.col.add_child(clue_card(item["clue"]))
	_add_hint(Map.s("mg_place_help"), _sheet.col)
	_sheet.foot.add_child(UI.label(Map.s("map_note"), UI.T_MICRO, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	(_sheet.foot.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		_result(id == item["id"], "%s – %s" % [letter, Loc.pick(item["name"])], "", [Loc.pick(item["clue"]), Loc.pick(item["name"])]))
	_focus_mark.call_deferred(map)


## The markers exist once the map has its size.
func _focus_mark(map: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(map) and map.is_inside_tree() and not _answered:
		for c: Control in UI.KEYNAV.focusables(map):
			c.grab_focus()
			return


static func clue_card(v: Variant) -> PanelContainer:
	var t := UI.rich(Loc.both(v), UI.T_BODY)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return UI.card(t, "gold")


func _round_tf(item: Dictionary) -> void:
	_content.add_child(_sheet)
	var choices: Array = item["choices"]
	var ans := int(item["answer"])
	_truth = randf() < 0.5
	var shown := ans if _truth else (ans + 1 + randi() % (choices.size() - 1)) % choices.size()
	_ask(Map.s("mg_q_tf"))
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(big_text(item["q"], UI.T_H3, UI.INK))
	var said := UI.heading("%s: %s" % [Map.s("mg_answer"), Loc.pick(choices[shown])], UI.T_H3, UI.RED_DEEP)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(UI.well(said))
	var card := UI.card(vb, "gold")
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_DRAG
	card.custom_minimum_size = Vector2(0, 136)
	card.offset_transform_enabled = true
	card.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	card.gui_input.connect(_on_card_input.bind(card))
	_sheet.col.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S6)
	_sheet.col.add_child(row)
	for v: bool in [false, true]:
		var b := option(Map.s("mg_true" if v else "mg_false"), func(): _judge(v), "gold" if v else "indigo", 88)
		b.add_theme_font_size_override("font_size", maxi(UI.T_H2, UI.fs(UI.T_BODY)))
		b.set_meta("said", v)
		row.add_child(b)
		_answers.append(b)
	_add_hint(Map.s("mg_tf_help"), _sheet.foot)
	UI.enter(_sheet.panel)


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
			_lean(card, 0.0)
			if absf(dx) >= SWIPE:
				_judge(dx > 0.0)
	elif ev is InputEventMouseMotion and _drag_from != Vector2.INF:
		_lean(card, ev.global_position.x - _drag_from.x)


## The card follows the finger and tips over a little, like a card held at its foot.
func _lean(card: Control, dx: float) -> void:
	card.offset_transform_position = Vector2(dx, 0)
	card.offset_transform_rotation = 0.0 if UI.ACCESS.reduce_motion() else clampf(dx / 2400.0, -0.12, 0.12)


func _judge(said: bool) -> void:
	if _answered:
		return
	for b in _answers:
		settle(b, b.get_meta("said") == _truth, b.get_meta("said") == said, false)
	var item: Dictionary = _items[_i]
	var correct := Loc.pick(item["choices"][int(item["answer"])])
	_result(said == _truth, correct, Loc.pick(item.get("explain", "")), [Loc.pick(item["q"]), correct])


func _result(ok: bool, correct: String, explain: String, learned: Array) -> void:
	_answered = true
	if ok:
		_right += 1
		_score.text = str(_right)
		Shell.bump(_score)
	else:
		_missed.append(learned)
	Sfx.play("good" if ok else "bad")
	var rest: Array = [UI.label(Map.s("mg_correct_is") % correct, UI.T_BODY)]
	if explain != "":
		rest.append(UI.label(explain, UI.T_CAPTION))
	_hint.get_parent().remove_child(_hint)
	_hint.queue_free()
	_sheet.show_verdict(verdict(ok, Map.s("mg_right" if ok else "mg_wrong"), rest))
	for ch in _sheet.foot.get_children():
		_sheet.foot.remove_child(ch)
		ch.queue_free()
	var next := UI.primary(UI.button(Map.s("mg_next"), func():
		_i += 1
		_round(), Vector2(320, 64)))
	next.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_sheet.foot.add_child(next)
	next.grab_focus()


func _finish() -> void:
	var merit := maxi(1, _right >> 1)
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win")
	Shell.finish(_content, {"won": _right > 0, "head": Map.s("mg_score") % [_right, _items.size()],
		"score": _right, "score_fmt": "%d/" + str(_items.size()), "seal": Shell.tier(true, _missed.is_empty(), -1, 0),
		"best": "+%d %s" % [merit, Loc.t("hud_merit")],
		"learn": _missed.slice(0, LEARN_MAX).map(func(m: Array) -> String: return lesson(m[0], m[1])),
		"buttons": [[Map.s("mg_other"), func(): _open(""), "quiet"], [Map.s("mg_again"), func(): _open(_game), "primary", "Again"]]})
