extends Control
## "Mang luoi nhan vat" (web of historical figures). Logic in src/core/relations.gd, data in
## src/data/relations.json (AI draft, needs teacher review).
## Graph screen: filter by era, tap a person (or press [ and ] / shoulder buttons / the Prev-Next buttons) to
## focus them; the side panel lists every verified link with a one-line explanation. Tap a link to jump to that
## person. Two quizzes: "What relation?" (rel) and "Who links A and B?" (path). Keys 1-4 answer, Enter/Space go on.
## Progress: Save keys rl_seen ({person id: true}), rl_done ({question key: true}), rl_runs (int).
## Args: back (scene to return to, default "menu"), mode ("rel" | "path" | "" = graph), seed (int), n (rounds),
## focus (person id), era (era id).

const Shell := preload("res://src/ui/game_shell.gd")
const RL := preload("res://src/core/relations.gd")

const LEARN_MAX := 3  # missed questions shown again on the end card

const TYPE_COLORS := {
	"parent": Color("2b3a67"), "spouse": Color("b8321f"), "sibling": Color("3f6b3a"), "kin": Color("7a4a8a"),
	"mentor": Color("a8761a"), "ally": Color("1f7a7a"), "rival": Color("5a2a1a"), "succession": Color("6a6a6a"),
	"other": Color("8a8a8a"),
}


## The drawn graph. Pure view: owner sets ids / pos / edges / focus and listens to picked(id).
class GraphView extends Control:
	signal picked(id: String)
	var ids: Array = []
	var pos: Dictionary = {}       # id -> Vector2 in 0..1
	var edges: Array = []          # [{a, b, type, label}]
	var names: Dictionary = {}     # id -> short display name
	var focus := ""
	var neighbours: Dictionary = {}
	var seen: Dictionary = {}

	func _init() -> void:
		custom_minimum_size = Vector2(300, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _px(id: String) -> Vector2:
		var u: Vector2 = pos.get(id, Vector2(0.5, 0.5))
		return Vector2(34.0 + u.x * maxf(size.x - 68.0, 1.0), 30.0 + u.y * maxf(size.y - 70.0, 1.0))

	func id_at(p: Vector2) -> String:
		var best := ""
		var bd := 32.0
		for id in ids:
			var d := _px(id).distance_to(p)
			if d < bd:
				bd = d
				best = id
		return best

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var id := id_at(e.position)
			if id != "":
				picked.emit(id)
				accept_event()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35))
		var font := UI.FONT_STRONG
		var fsz := 15 if size.x > 600 else 13
		for ed in edges:
			var a: String = ed["a"]
			var b: String = ed["b"]
			var col: Color = TYPE_COLORS.get(ed["type"], Color.GRAY)
			var hot := focus != "" and (a == focus or b == focus)
			col.a = 1.0 if (hot or focus == "") else 0.22
			var w := 4.0 if hot else 2.0
			if ed["label"] == "disputed":
				draw_dashed_line(_px(a), _px(b), col, w, 8.0)
			else:
				draw_line(_px(a), _px(b), col, w, true)
		var label_all := ids.size() <= 22
		for id in ids:
			var p := _px(id)
			var is_f: bool = id == focus
			var near: bool = neighbours.has(id)
			var r := 20.0 if is_f else 13.0
			var fill := UI.RED if is_f else (UI.GOLD if near else (UI.INDIGO if seen.has(id) else Color("8d7a62")))
			if focus != "" and not is_f and not near:
				fill.a = 0.45
			draw_circle(p, r + 2.0, Color(UI.PAPER, 0.9))
			draw_circle(p, r, fill)
			if is_f or near or label_all:
				var txt: String = names.get(id, id)
				draw_string_outline(font, p + Vector2(-80, r + fsz + 2), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, fsz, 6, Color(UI.PAPER, 0.95))
				draw_string(font, p + Vector2(-80, r + fsz + 2), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, fsz, UI.INK)


var args: Dictionary = {}
var era := ""
var focus_id := ""
var shown_ids: Array = []
var mode := ""
var rounds: Array = []
var idx := 0
var clean := 0
var mistakes := 0
var total_mistakes := 0
var answered := false
var finished := false
var _missed: Array = []  # questions answered wrong in this round
var _info: Label  # plaque: people seen (graph) or question and mistakes (quiz)
var _top: HBoxContainer
var _main: VBoxContainer
var _era_opt: OptionButton
var _graph: GraphView
var _panel: VBoxContainer
var _opts: Array[Button] = []
var _next_btn: Button
var _era_ids: Array = [""]


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("rl_title"), str(args.get("back", "menu")), {
		"help": Shell.steps([Loc.t("rl_intro"), Loc.t("rl_note")]), "keys": Loc.t("rl_keys")})
	_info = Shell.stat(content, "info", "search")
	_top = HBoxContainer.new()
	_top.add_theme_constant_override("separation", 10)
	content.add_child(_top)
	_main = VBoxContainer.new()
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override("separation", 10)
	content.add_child(_main)
	_build_top()
	era = str(args.get("era", ""))
	if era != "":
		_era_opt.select(maxi(_era_ids.find(era), 0))
	var m := str(args.get("mode", ""))
	if m == "rel":
		start_rel(int(args.get("seed", Time.get_ticks_usec())), int(args.get("n", 6)))
	elif m == "path":
		start_path(int(args.get("seed", Time.get_ticks_usec())), int(args.get("n", 6)))
	else:
		show_graph(str(args.get("focus", "")))


func _name(id: String) -> String:
	return Loc.pick(RL.person(id).get("name", id))


func _done_map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _mark(key: String, id: String) -> void:
	var d: Dictionary = _done_map(key).duplicate()
	d[id] = true
	Save.set_v(key, d)


func _clear_main() -> void:
	_opts.clear()
	_next_btn = null
	_graph = null
	_panel = null
	for ch in _main.get_children():
		_main.remove_child(ch)
		ch.queue_free()


func _btn(text: String, cb: Callable, h: float = 56.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _build_top() -> void:
	_era_opt = OptionButton.new()
	_era_opt.custom_minimum_size = Vector2(240, 56)
	_era_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era_opt.add_theme_font_size_override("font_size", UI.fs(20))
	_era_opt.add_item(Loc.t("rl_era_all"))
	for e in RL.eras():
		_era_ids.append(str(e["id"]))
		_era_opt.add_item(Loc.pick(e))
	_era_opt.item_selected.connect(func(i: int): set_era(str(_era_ids[i])))
	_top.add_child(_era_opt)
	_top.add_child(_btn(Loc.t("rl_graph"), func(): show_graph(focus_id)))
	_top.add_child(_btn(Loc.t("rl_quiz_rel"), func(): start_rel(Time.get_ticks_usec(), 6)))
	_top.add_child(_btn(Loc.t("rl_quiz_path"), func(): start_path(Time.get_ticks_usec(), 6)))


# ---- graph ---------------------------------------------------------------------------------------

## Filter the graph by era id ("" = everyone).
func set_era(e: String) -> void:
	era = e
	if _era_opt and _era_ids.has(e):
		_era_opt.select(_era_ids.find(e))
	show_graph(focus_id if focus_id != "" and RL.ids_of_era(e).has(focus_id) else "")


func show_graph(focus: String = "") -> void:
	mode = ""
	finished = false
	answered = false
	_clear_main()
	shown_ids = RL.ids_of_era(era)
	var edges: Array = []
	for l in RL.links():
		if shown_ids.has(str(l["a"])) and shown_ids.has(str(l["b"])):
			edges.append(l)
	_graph = GraphView.new()
	_graph.ids = shown_ids
	_graph.edges = edges
	_graph.pos = RL.layout(shown_ids, RL.edges_within(shown_ids))
	for id in shown_ids:
		_graph.names[id] = _name(id)
	_graph.picked.connect(func(id: String): focus_on(id))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_main.add_child(row)
	row.add_child(_graph)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 0)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 0.8
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	_panel = VBoxContainer.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_theme_constant_override("separation", 8)
	sc.add_child(_panel)
	focus_id = ""
	if focus != "" and shown_ids.has(focus):
		focus_on(focus)
	else:
		_refresh_panel()


## Focus a person: highlight them and their links, list the links in the side panel.
func focus_on(id: String) -> void:
	if mode != "" or _graph == null:
		return
	if not shown_ids.has(id):
		if RL.person(id).is_empty():
			return
		era = ""  # a link may lead to somebody of another era: show everyone
		_era_opt.select(0)
		show_graph(id)
		return
	focus_id = id
	_mark("rl_seen", id)
	_refresh_panel()


## Next (+1) or previous (-1) person of the current filter.
func cycle(delta: int) -> void:
	if mode != "" or shown_ids.is_empty():
		return
	var i := shown_ids.find(focus_id)
	i = 0 if i < 0 else posmod(i + delta, shown_ids.size())
	focus_on(str(shown_ids[i]))


func _legend_bbcode() -> String:
	var parts: Array = []
	for t in RL.TYPES:
		parts.append("[color=#%s]●[/color] %s" % [(TYPE_COLORS[t] as Color).to_html(false), Loc.t("rl_type_" + t)])
	return "   ".join(parts)


func _refresh_panel() -> void:
	if _panel == null or _graph == null:
		return
	for ch in _panel.get_children():
		_panel.remove_child(ch)
		ch.queue_free()
	_graph.focus = focus_id
	_graph.neighbours = {}
	_graph.seen = _done_map("rl_seen")
	_info.text = Loc.t("rl_seen") % [_graph.seen.size(), RL.people().size()]
	if focus_id == "":
		_panel.add_child(UI.label(Loc.t("rl_intro"), 20, UI.INK))
	else:
		var p := RL.person(focus_id)
		_panel.add_child(UI.label(_name(focus_id), 28, UI.RED))
		_panel.add_child(UI.label(Loc.pick(p["role"]), 19, UI.INK))
		if Loc.bilingual:
			_panel.add_child(UI.label(Loc.pick(p["role"], Loc.other()), 16, Color(UI.INK, 0.65)))
		var ls := RL.links_of(focus_id)
		if ls.is_empty():
			_panel.add_child(UI.label(Loc.t("rl_no_links"), 18, UI.INK))
		else:
			_panel.add_child(UI.label(Loc.t("rl_links_title") % ls.size(), 20, UI.INDIGO))
		for e in ls:
			var other := str(e["other"])
			_graph.neighbours[other] = true
			var l: Dictionary = e["link"]
			var tail := "  (" + Loc.t("rl_label_disputed") + ")" if str(l["label"]) == "disputed" else ""
			var b := _btn("%s: %s%s\n%s" % [Loc.t("rl_type_" + str(l["type"])), _name(other), tail, Loc.pick(l["text"])], func(): focus_on(other), 76)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var col: Color = TYPE_COLORS.get(l["type"], UI.INK)
			b.add_theme_color_override("font_color", col)
			b.add_theme_color_override("font_hover_color", col)
			b.add_theme_color_override("font_focus_color", col)
			_panel.add_child(b)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	nav.add_child(_btn("< " + Loc.t("rl_prev"), func(): cycle(-1)))
	nav.add_child(_btn(Loc.t("rl_next_person") + " >", func(): cycle(1)))
	_panel.add_child(nav)
	_panel.add_child(UI.rich(_legend_bbcode(), 16))
	_panel.add_child(UI.label(Loc.t("rl_note"), 16, Color(UI.INK, 0.7)))
	_graph.queue_redraw()


# ---- quizzes -------------------------------------------------------------------------------------

func start_rel(seed_value: int, n: int = 6) -> void:
	mode = "rel"
	rounds = RL.rel_session(seed_value, n, _done_map("rl_done"))
	_begin()


func start_path(seed_value: int, n: int = 6) -> void:
	mode = "path"
	rounds = RL.path_session(seed_value, n, _done_map("rl_done"))
	_begin()


func _begin() -> void:
	idx = 0
	clean = 0
	total_mistakes = 0
	_missed.clear()
	finished = false
	answered = false
	if rounds.is_empty():
		_clear_main()
		Shell.intro(_main, {"steps": [Loc.t("rl_empty")]})
		return
	_show_round()


func _head() -> void:
	_info.text = "%s  ·  %s" % [Loc.t("rl_round") % [idx + 1, rounds.size()], Loc.t("rl_mistakes") % total_mistakes]


func _scroll_body() -> VBoxContainer:
	_clear_main()
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_main.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	sc.add_child(vb)
	return vb


func _show_round() -> void:
	answered = false
	mistakes = 0
	var vb := _scroll_body()
	_head()
	var r: Dictionary = rounds[idx]
	if str(r["type"]) == "rel":
		var l: Dictionary = r["link"]
		vb.add_child(UI.label(Loc.t("rl_rel_q") % [_name(str(l["a"])), _name(str(l["b"]))], 30, UI.RED))
		vb.add_child(UI.label(Loc.t("rl_rel_help"), 19, Color(UI.INK, 0.8)))
		for i in r["options"].size():
			var o: Dictionary = r["options"][i]
			_add_opt(vb, "%d. %s" % [i + 1, Loc.t("rl_type_" + str(o["type"]))], i)
	else:
		vb.add_child(UI.label(Loc.t("rl_path_q") % [_name(str(r["a"])), _name(str(r["b"]))], 30, UI.RED))
		vb.add_child(UI.label(Loc.t("rl_path_help"), 19, Color(UI.INK, 0.8)))
		for i in r["options"].size():
			_add_opt(vb, "%d. %s" % [i + 1, _name(str(r["options"][i]))], i)
	if not _opts.is_empty():
		_opts[0].grab_focus()


func _add_opt(vb: VBoxContainer, text: String, i: int) -> void:
	var b := _btn(text, func(): choose(i), 64)
	vb.add_child(b)
	_opts.append(b)


func _is_ok(r: Dictionary, n: int) -> bool:
	if str(r["type"]) == "rel":
		return bool(r["options"][n]["ok"])
	return str(r["options"][n]) == str(r["mid"])


## Player picks option n (0-3). Returns true when right; ignored (false) once answered.
func choose(n: int) -> bool:
	if answered or finished or rounds.is_empty() or mode == "":
		return false
	var r: Dictionary = rounds[idx]
	if n < 0 or n >= (r["options"] as Array).size():
		return false
	var ok := _is_ok(r, n)
	if not ok:
		mistakes += 1
		_missed.append(r)
	Sfx.play("good" if ok else "bad")
	for i in _opts.size():
		_opts[i].disabled = true
		if _is_ok(r, i):
			UI.tone(_opts[i], "jade")
		elif i == n:
			UI.tone(_opts[i], "red")
	answered = true
	if ok and mistakes == 0:
		clean += 1
		_mark("rl_done", str(r["key"]))
	total_mistakes += mistakes
	_show_card(r, ok)
	return ok


func _show_card(r: Dictionary, ok: bool) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or finished or idx >= rounds.size() or rounds[idx] != r:
		return
	var vb := _scroll_body()
	_head()
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 8)
	card.add_child(UI.label(Loc.t("rl_right") if ok else Loc.t("rl_wrong"), 28, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if str(r["type"]) == "rel":
		var l: Dictionary = r["link"]
		card.add_child(UI.label(Loc.t("rl_answer") % Loc.t("rl_type_" + str(l["type"])), 22, UI.INK))
		card.add_child(UI.label(Loc.pick(l["text"]), 21, UI.INK))
		if Loc.bilingual:
			card.add_child(UI.label(Loc.pick(l["text"], Loc.other()), 18, Color(UI.INK, 0.65)))
		card.add_child(UI.rich(UI.kind_badge("true"), 20))
	else:
		var a := str(r["a"])
		var b := str(r["b"])
		var mid := str(r["mid"])
		card.add_child(UI.label(Loc.t("rl_answer") % _name(mid), 22, UI.INK))
		for pair in [[a, mid], [mid, b]]:
			card.add_child(UI.label(_link_line(str(pair[0]), str(pair[1])), 19, UI.INK))
	card.add_child(UI.label(Loc.t("rl_note"), 16, Color(UI.INK, 0.7)))
	var pn := UI.panel(card)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(pn)
	var last := idx >= rounds.size() - 1
	_next_btn = UI.primary(UI.button(Loc.t("rl_finish") if last else Loc.t("rl_next"), advance, Vector2(300, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(_next_btn)
	_next_btn.grab_focus()


func _link_line(a: String, b: String) -> String:
	var l := RL.link_between(a, b)
	var kind := Loc.t("rl_type_" + str(l["type"]))
	if str(l["label"]) == "disputed":
		kind += ", " + Loc.t("rl_label_disputed")
	return "%s - %s (%s): %s" % [_name(a), _name(b), kind, Loc.pick(l["text"])]


func advance() -> void:
	if not answered or finished:
		return
	idx += 1
	if idx >= rounds.size():
		_show_results()
	else:
		_show_round()


func _show_results() -> void:
	finished = true
	answered = false
	Save.set_v("rl_runs", int(Save.get_v("rl_runs", 0)) + 1)
	Save.save()
	var won := clean * 2 >= rounds.size()
	var all := clean == rounds.size()
	Sfx.play("win" if won else "lose")
	_clear_main()
	var learn: Array = []
	for r: Dictionary in _missed.slice(0, LEARN_MAX):
		if str(r["type"]) == "rel":
			learn.append(_link_line(str(r["link"]["a"]), str(r["link"]["b"])))
		else:
			learn.append(_link_line(str(r["a"]), str(r["mid"])) + "\n" + _link_line(str(r["mid"]), str(r["b"])))
	Shell.finish(_main, {"won": won, "head": Loc.t("rl_all_clean") if all else Loc.t("rl_some_missed"),
		"score": clean, "score_fmt": "%d/" + str(rounds.size()), "seal": "best" if all else "done",
		"stats": [Loc.t("rl_result") % [clean, rounds.size()]], "learn": learn,
		"buttons": [[Loc.t("rl_home"), func(): show_graph(focus_id), "quiet"], [Loc.t("rl_again"), _restart, "primary"]]})


func _restart() -> void:
	if mode == "path":
		start_path(Time.get_ticks_usec(), rounds.size())
	else:
		start_rel(Time.get_ticks_usec(), rounds.size())


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if mode == "":
		if k == KEY_BRACKETRIGHT or k == KEY_PAGEDOWN:
			cycle(1)
			get_viewport().set_input_as_handled()
		elif k == KEY_BRACKETLEFT or k == KEY_PAGEUP:
			cycle(-1)
			get_viewport().set_input_as_handled()
	elif not answered and not finished and not _opts.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_4:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_4:
			n = k - KEY_KP_1
		if n >= 0:
			choose(n)
			get_viewport().set_input_as_handled()
	elif answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()


func _input(e: InputEvent) -> void:
	if mode == "" and e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			cycle(1)
		elif e.button_index == JOY_BUTTON_LEFT_SHOULDER:
			cycle(-1)
