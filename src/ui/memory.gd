extends Control
## Lật thẻ ghép đôi (memory match). Face-down cards; turn two per move and find the pairs:
## year <-> event (episodes.json year + title), person <-> deed (people.json name + event),
## place <-> what happened there (places.json name + clue). All text comes from the data files;
## the trust label (true / legend / fiction) of the source card is shown when a pair is found.
## Args: back (scene to return to, default "explore"), mode ("mix"/"year"/"person"/"place"), pairs (6/8/10).
## Reads Save (reduce_motion / low_fx) only; never writes Save, SRS or the quiz log.

const Shell := preload("res://src/ui/game_shell.gd")

const MODES: Array[String] = ["mix", "year", "person", "place"]
const SIZES: Array[int] = [6, 8, 10]
const FLIP_TIME := 0.12
const MISS_DELAY := 0.9
const CARD_H := 100.0

static var _boxes := {}  # "down" / "up" / "done" + state -> StyleBox

var args: Dictionary = {}
var _mode := "mix"
var _size := 8
var _rng := RandomNumberGenerator.new()

var _grid: GridContainer
var _scroll: ScrollContainer
var _new_btn: Button
var _next_btn: Button     # the same in red, once every pair is found
var _msg_ok: Control
var _stats_moves: Label
var _stats_found: Label
var _stats_time: Label
var _msg: Label
var _info: VBoxContainer
var _mode_btns: Dictionary = {}
var _size_btns: Dictionary = {}

var _cards: Array = []        # {pid, side, text, kind, ep, open, done}
var _buttons: Array[Button] = []
var _open: Array[int] = []    # indexes of face-up, unmatched cards (0..2)
var _busy := false
var _moves := 0
var _found := 0
var _pairs := 0
var _time := 0.0
var _shown_sec := -1
var _running := false
var _finished := false
var _paused := false        # the help sheet is open
var _deal := 0              # counts the games, so a late flip cannot touch a new one


func _ready() -> void:
	_rng.randomize()
	_mode = str(args.get("mode", "mix"))
	if not MODES.has(_mode):
		_mode = "mix"
	_size = int(args.get("pairs", 8))
	if not SIZES.has(_size):
		_size = 8
	var content := Shell.open(self, Loc.t("mm_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("mm_intro")]), "on_help": func(open: bool): _paused = open})
	_stats_found = Shell.stat(content, "found")
	_stats_moves = Shell.stat(content, "moves")
	_stats_time = Shell.stat(content, "time", "clock", 52)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", UI.S2)
	content.add_child(bar)
	for m: String in MODES:
		var b := UI.button(Loc.t("mm_mode_" + m), func(): _pick_mode(m))
		_mode_btns[m] = b
		bar.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	for s: int in SIZES:
		var b := UI.button(Loc.t("mm_pairs") % s, func(): _pick_size(s))
		_size_btns[s] = b
		bar.add_child(b)

	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", UI.S4)
	content.add_child(hb)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(_scroll)
	var pad := MarginContainer.new()  # focus rings and the lower edge of the cards
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		pad.add_theme_constant_override("margin_" + str(side[0]), side[1])
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 12)
	pad.add_child(_grid)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", UI.S3)
	var side := UI.panel(sv)
	side.custom_minimum_size = Vector2(420 if get_viewport_rect().size.x >= 1500.0 else 330, 0)  # phones: a wider canvas and larger text
	hb.add_child(side)
	var iscroll := ScrollContainer.new()
	iscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(iscroll)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", UI.S3)
	iscroll.add_child(words)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UI.S2)
	words.add_child(line)
	_msg_ok = UI.mark("ok")
	_msg_ok.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(_msg_ok)
	_msg = UI.label("", UI.T_BODY)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_msg)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", UI.S2)
	words.add_child(_info)
	var teaser := Shell.picture(["ep08_khuc_card", 0.5], Vector2(0, 184))  # until there is a pair to read about
	words.add_child(teaser)
	_info.child_order_changed.connect(func(): teaser.visible = _info.get_child_count() == 0)
	_new_btn = UI.button_icon("replay", Loc.t("mm_new"), func(): new_game())
	sv.add_child(_new_btn)
	_next_btn = UI.primary(UI.button_icon("replay", Loc.t("mm_new"), func(): new_game(), Vector2(0, 64)))
	sv.add_child(_next_btn)
	new_game()


func _process(delta: float) -> void:
	if _running and not _finished and not _paused:
		_time += delta
		var s := int(_time)
		if s != _shown_sec:  # the label only changes once a second
			_shown_sec = s
			_stats_time.text = _clock(_time)


static func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [int(s / 60.0), s % 60]


static func reduce_motion() -> bool:
	return bool(Save.get_v("reduce_motion", false)) or bool(Save.get_v("low_fx", false))


func _pick_mode(m: String) -> void:
	_mode = m
	new_game()


func _pick_size(s: int) -> void:
	_size = s
	new_game()


# ---------------------------------------------------------------- data

static func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


static func _card_kind(ids: Array) -> String:
	for id: Variant in ids:
		var c: Dictionary = Data.codex.get(str(id), {})
		if not c.is_empty():
			return str(c.get("kind", "true"))
	return ""


static func pool_year() -> Array:
	var out: Array = []
	for e: Variant in Data.episodes:
		if not (e is Dictionary):
			continue
		var y: Variant = e.get("year")
		var t: Variant = e.get("title")
		if y is Dictionary and t is Dictionary:
			out.append({"cat": "year", "a": y, "b": t, "kind": "", "ep": str(e.get("id", ""))})
	return out


static func pool_person() -> Array:
	var out: Array = []
	for p: Variant in _json("res://src/data/people.json").get("people", []):
		if p is Dictionary and p.get("name") is Dictionary and p.get("event") is Dictionary:
			var line: Variant = p.get("line")
			var ids: Array = []
			if line is Dictionary:
				ids.append(str(line.get("card", "")))
			ids.append_array(p.get("cards", []))
			out.append({"cat": "person", "a": p["name"], "b": p["event"], "kind": _card_kind(ids), "ep": str(p.get("episode", ""))})
	return out


static func pool_place() -> Array:
	var out: Array = []
	for p: Variant in _json("res://src/data/places.json").get("places", []):
		if p is Dictionary and p.get("name") is Dictionary and p.get("clue") is Dictionary:
			var eps: Array = p.get("episodes", [])
			out.append({"cat": "place", "a": p["name"], "b": p["clue"], "kind": _card_kind(p.get("cards", [])),
				"ep": str(eps[0]) if not eps.is_empty() else ""})
	return out


## Picks n pairs for a mode with no repeated face text, so every card has exactly one partner.
static func build_pairs(mode: String, n: int, rng: RandomNumberGenerator) -> Array:
	var pools: Array = []
	match mode:
		"year": pools = [pool_year()]
		"person": pools = [pool_person()]
		"place": pools = [pool_place()]
		_: pools = [pool_year(), pool_person(), pool_place()]
	for p: Array in pools:
		_shuffle(p, rng)
	var out: Array = []
	var seen: Dictionary = {}
	var i := 0
	var progress := true
	while out.size() < n and progress:
		progress = false
		for p: Array in pools:  # round-robin so "mix" draws from all three kinds
			if out.size() >= n or i >= p.size():
				continue
			progress = true
			var it: Dictionary = p[i]
			var a := Loc.pick(it["a"])
			var b := Loc.pick(it["b"])
			if a == "" or b == "" or seen.has(a) or seen.has(b) or a == b:
				continue
			seen[a] = true
			seen[b] = true
			out.append(it)
		i += 1
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for k in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var t: Variant = a[k]
		a[k] = a[j]
		a[j] = t


## Two cards per pair, shuffled.
static func deal(pairs: Array, rng: RandomNumberGenerator) -> Array:
	var cards: Array = []
	for k in pairs.size():
		var it: Dictionary = pairs[k]
		for side: String in ["a", "b"]:
			cards.append({"pid": k, "side": side, "text": it[side], "cat": it["cat"], "kind": it["kind"],
				"ep": it["ep"], "open": false, "done": false})
	_shuffle(cards, rng)
	return cards


# ---------------------------------------------------------------- game

func new_game() -> void:
	for m: String in _mode_btns:
		UI.selected(_mode_btns[m], m == _mode)
	for s: int in _size_btns:
		UI.selected(_size_btns[s], s == _size)
	for ch in _grid.get_children():
		_grid.remove_child(ch)
		ch.queue_free()
	for ch in _info.get_children():
		_info.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_open.clear()
	_deal += 1
	Shell.cheer(self, null, "")
	_busy = false
	_moves = 0
	_found = 0
	_time = 0.0
	_shown_sec = -1
	_running = false
	_finished = false
	var pairs := build_pairs(_mode, _size, _rng)
	_pairs = pairs.size()
	_cards = deal(pairs, _rng)
	_say(Loc.t("mm_intro") if _pairs >= 2 else Loc.t("mm_empty"), false)
	_new_btn.visible = true
	_next_btn.visible = false
	var total := _cards.size()
	_grid.columns = 5 if total > 16 else 4
	for k in total:
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, CARD_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = true
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(_on_card.bind(k))
		b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
		_grid.add_child(b)
		_buttons.append(b)
		_paint(k)
	_update_stats()
	if not _buttons.is_empty() and is_inside_tree():
		_buttons[0].grab_focus.call_deferred()


func _say(text: String, ok: bool) -> void:
	_msg.text = text
	_msg_ok.visible = ok
	_msg.add_theme_color_override("font_color", UI.GREEN if ok else UI.INK)


## Card faces, shared by all cards: back = indigo with a gold line, front = paper, found = green wash.
static func _face(kind: String, hover: bool) -> StyleBox:
	var key := "%s|%s|%s" % [kind, hover, UI.ACCESS.high_contrast()]
	if not _boxes.has(key):
		var c: Color = {"down": UI.INDIGO, "up": UI.PAPER_LIGHT, "done": UI.WASH_JADE}[kind]
		if hover:
			c = c.lightened(0.18) if kind == "down" else c.lerp(UI.GOLD_LIGHT, 0.5)
		var s: StyleBox = UI.SKIN.block(c, c.darkened(0.35 if kind == "down" else 0.2), UI.INK, 3, false, kind != "down", kind == "down")
		if s == null:
			s = UI.box(c, UI.INK, UI.R_M, 3, 8)
		s.content_margin_left = 10.0
		s.content_margin_right = 10.0
		s.content_margin_top = 6.0
		s.content_margin_bottom = 6.0
		_boxes[key] = s
	return _boxes[key]


func _paint(k: int) -> void:
	var b := _buttons[k]
	var c: Dictionary = _cards[k]
	var up: bool = c["open"] or c["done"]
	b.begin_bulk_theme_override()
	if up:
		b.text = Loc.pick(c["text"])
		b.tooltip_text = b.text
		b.icon = null
		var n := b.text.length()  # a year or a name stands large, a sentence small
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H3 if n <= 12 else (UI.T_CAPTION if n <= 44 else UI.T_MICRO)))
		for col: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(col, UI.INK)
	else:
		b.text = ""
		b.tooltip_text = Loc.t("mm_card_hidden") % (k + 1)
		b.icon = UI.icon_tex("drum", 56, UI.GOLD_LIGHT)
		for col: String in ["icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(col, Color.WHITE)
	var kind := "done" if c["done"] else ("up" if up else "down")
	for st: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, _face(kind, st == "hover" and not c["done"]))
	b.end_bulk_theme_override()
	if c["done"] and not b.has_node("Done"):  # also told apart without colour
		var m := UI.mark("ok", 22.0)
		m.name = "Done"
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(m)
		m.position = Vector2(-4, -4)


func _flip(k: int) -> void:
	var b := _buttons[k]
	if reduce_motion() or not b.is_inside_tree():
		_paint(k)
		return
	var tw := b.create_tween()
	tw.tween_property(b, "scale:x", 0.0, FLIP_TIME)
	tw.tween_callback(_paint.bind(k))
	tw.tween_property(b, "scale:x", 1.0, FLIP_TIME)


func _on_card(k: int) -> void:
	if _busy or _finished or _paused or k < 0 or k >= _cards.size():
		return
	var c: Dictionary = _cards[k]
	if c["open"] or c["done"]:
		return
	_running = true
	c["open"] = true
	_open.append(k)
	_flip(k)
	Sfx.play("click")
	if _open.size() < 2:
		return
	_moves += 1
	var i := _open[0]
	var j := _open[1]
	_open.clear()
	if int(_cards[i]["pid"]) == int(_cards[j]["pid"]):
		for x: int in [i, j]:
			_cards[x]["open"] = false
			_cards[x]["done"] = true
			_paint(x)
			UI.enter(_buttons[x], "pop")
		_found += 1
		_say(Loc.t("mm_match"), true)
		Shell.bump(_stats_found)
		Sfx.play("good")
		_show_pair(i, j)
		if _found >= _pairs:
			_win()
	else:
		_say(Loc.t("mm_nomatch"), false)
		Sfx.play("bad")
		_busy = true
		var deal_no := _deal
		if is_inside_tree():
			await get_tree().create_timer(MISS_DELAY).timeout
			while _paused:  # the two cards stay open under the help sheet
				await get_tree().process_frame
		if not is_instance_valid(self) or deal_no != _deal:
			return
		for x: int in [i, j]:
			_cards[x]["open"] = false
			_flip(x)
		_busy = false
	_update_stats()


func _show_pair(i: int, j: int) -> void:
	for ch in _info.get_children():
		_info.remove_child(ch)
		ch.queue_free()
	var a: Dictionary = _cards[i] if _cards[i]["side"] == "a" else _cards[j]
	var b: Dictionary = _cards[j] if _cards[i]["side"] == "a" else _cards[i]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	vb.add_child(UI.label(Loc.t("mm_last"), UI.T_MICRO, UI.INK_SOFT))
	vb.add_child(UI.heading("%s: %s" % [Loc.t("mm_kind_" + str(a["cat"])), Loc.pick(a["text"])], UI.T_H3, UI.RED_DEEP))
	vb.add_child(UI.rich(Loc.both(b["text"]), UI.T_BODY))
	var kind := str(a["kind"])
	if kind != "":
		vb.add_child(UI.rich(UI.kind_badge(kind), UI.T_CAPTION))
	var ep := Data.episode(str(a["ep"]))
	if not ep.is_empty():
		vb.add_child(UI.label(Loc.t("mm_from") % Loc.pick(ep.get("title", "")), UI.T_MICRO, UI.INK_SOFT))
	for ch: Control in vb.get_children():
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE  # a finger on the words scrolls them
	var room := MarginContainer.new()  # the second plate of the card
	room.add_theme_constant_override("margin_right", UI.S1)
	room.add_theme_constant_override("margin_bottom", UI.S1)
	room.add_child(UI.card(vb, "gold"))
	_info.add_child(room)
	UI.enter(room, "pop")


func _win() -> void:
	_finished = true
	_running = false
	var good := _moves <= _pairs + int(_pairs / 2.0) + 2
	_say((Loc.t("mm_win") % [_pairs, _moves, _clock(_time)]) + "\n" + Loc.t("mm_win_good" if good else "mm_win_ok"), true)
	_new_btn.visible = false
	_next_btn.visible = true
	if is_inside_tree():
		_next_btn.grab_focus()
	Sfx.play("win")
	Shell.cheer(self, _scroll, "good" if good else "done")


func _update_stats() -> void:
	_stats_moves.text = Loc.t("mm_moves") % _moves
	_stats_found.text = Loc.t("mm_found") % [_found, _pairs]
	_stats_time.text = _clock(_time)


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return true
