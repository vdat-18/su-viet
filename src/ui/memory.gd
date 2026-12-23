extends Control
## Lật thẻ ghép đôi (memory match). Face-down cards; turn two per move and find the pairs:
## year <-> event (episodes.json year + title), person <-> deed (people.json name + event),
## place <-> what happened there (places.json name + clue). All text comes from the data files;
## the trust label (true / legend / fiction) of the source card is shown when a pair is found.
## Args: back (scene to return to, default "explore"), mode ("mix"/"year"/"person"/"place"), pairs (6/8/10).
## Reads Save (reduce_motion / low_fx) only; never writes Save, SRS or the quiz log.

const MODES: Array[String] = ["mix", "year", "person", "place"]
const SIZES: Array[int] = [6, 8, 10]
const FLIP_TIME := 0.12
const MISS_DELAY := 0.9
const FACE_DOWN := Color("2b3a67")
const FACE_UP := Color("fbf3df")
const FACE_DONE := Color("dcebd3")

var args: Dictionary = {}
var _mode := "mix"
var _size := 8
var _rng := RandomNumberGenerator.new()

var _grid: GridContainer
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


func _ready() -> void:
	_rng.randomize()
	_mode = str(args.get("mode", "mix"))
	if not MODES.has(_mode):
		_mode = "mix"
	_size = int(args.get("pairs", 8))
	if not SIZES.has(_size):
		_size = 8
	var content := UI.page(self, Loc.t("mm_title"), str(args.get("back", "explore")))
	content.add_theme_constant_override("separation", 8)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	content.add_child(bar)
	for m: String in MODES:
		var b := UI.button(Loc.t("mm_mode_" + m), func(): _pick_mode(m), Vector2(0, 56))
		b.toggle_mode = true
		_mode_btns[m] = b
		bar.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	for s: int in SIZES:
		var b := UI.button(Loc.t("mm_pairs") % s, func(): _pick_size(s), Vector2(0, 56))
		b.toggle_mode = true
		_size_btns[s] = b
		bar.add_child(b)
	bar.add_child(UI.primary(UI.button(Loc.t("mm_new"), func(): new_game(), Vector2(0, 56))))

	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 14)
	content.add_child(hb)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(scroll)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	hb.add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	side.add_child(sv)
	_stats_moves = UI.label("", 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	_stats_found = UI.label("", 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	_stats_time = UI.label("", 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	sv.add_child(_stats_moves)
	sv.add_child(_stats_found)
	sv.add_child(_stats_time)
	_msg = UI.label(Loc.t("mm_intro"), 17, Color(UI.INK, 0.8))
	_msg.custom_minimum_size = Vector2(290, 0)
	sv.add_child(_msg)
	var iscroll := ScrollContainer.new()
	iscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(iscroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 6)
	iscroll.add_child(_info)
	new_game()


func _process(delta: float) -> void:
	if _running and not _finished:
		_time += delta
		var s := int(_time)
		if s != _shown_sec:  # the label only changes once a second
			_shown_sec = s
			_stats_time.text = Loc.t("mm_time") % _clock(_time)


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
		(_mode_btns[m] as Button).set_pressed_no_signal(m == _mode)
	for s: int in _size_btns:
		(_size_btns[s] as Button).set_pressed_no_signal(s == _size)
	for ch in _grid.get_children():
		_grid.remove_child(ch)
		ch.queue_free()
	for ch in _info.get_children():
		_info.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_open.clear()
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
	_msg.text = Loc.t("mm_intro") if _pairs >= 2 else Loc.t("mm_empty")
	var total := _cards.size()
	_grid.columns = 5 if total > 16 else 4
	var w := 168.0 if _grid.columns == 5 else 200.0
	for k in total:
		var b := Button.new()
		b.custom_minimum_size = Vector2(w, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = true
		b.focus_mode = Control.FOCUS_ALL
		b.pivot_offset = Vector2(w, 100) * 0.5
		b.pressed.connect(_on_card.bind(k))
		b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
		_grid.add_child(b)
		_buttons.append(b)
		_paint(k)
	_update_stats()
	if not _buttons.is_empty() and is_inside_tree():
		_buttons[0].grab_focus.call_deferred()


func _paint(k: int) -> void:
	var b := _buttons[k]
	var c: Dictionary = _cards[k]
	var up: bool = c["open"] or c["done"]
	if up:
		b.text = Loc.pick(c["text"])
		b.tooltip_text = b.text
		b.add_theme_font_size_override("font_size", UI.fs(16))
		b.add_theme_color_override("font_color", UI.INK)
		b.add_theme_color_override("font_focus_color", UI.INK)
		b.add_theme_color_override("font_hover_color", UI.INK)
		b.add_theme_color_override("font_pressed_color", UI.INK)
	else:
		b.text = Loc.t("mm_hidden")
		b.tooltip_text = Loc.t("mm_card_hidden") % (k + 1)
		b.add_theme_font_size_override("font_size", UI.fs(34))
		for n: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(n, FACE_UP)
	var bg: Color = FACE_DONE if c["done"] else (FACE_UP if up else FACE_DOWN)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var box := UI.box(bg, UI.RED if st == "focus" else UI.INK, 10, 4 if st == "focus" else 2, 8)
		if st == "hover":
			box.bg_color = bg.lightened(0.08)
		if st == "focus":
			box.draw_center = true
		b.add_theme_stylebox_override(st, box)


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
	if _busy or _finished or k < 0 or k >= _cards.size():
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
		_found += 1
		_msg.text = Loc.t("mm_match")
		Sfx.play("good")
		_show_pair(i, j)
		if _found >= _pairs:
			_win()
	else:
		_msg.text = Loc.t("mm_nomatch")
		Sfx.play("bad")
		_busy = true
		if is_inside_tree():
			await get_tree().create_timer(MISS_DELAY).timeout
		if not is_instance_valid(self) or _cards.size() <= maxi(i, j):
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
	_info.add_child(UI.label(Loc.t("mm_last"), 17, Color(UI.INK, 0.7)))
	var head := UI.label("%s: %s" % [Loc.t("mm_kind_" + str(a["cat"])), Loc.pick(a["text"])], 21, UI.RED)
	head.custom_minimum_size = Vector2(290, 0)
	_info.add_child(head)
	var body := UI.rich(Loc.both(b["text"]), 19)
	body.custom_minimum_size = Vector2(290, 0)
	_info.add_child(body)
	var kind := str(a["kind"])
	if kind != "":
		_info.add_child(UI.rich(UI.kind_badge(kind), 17))
	var ep := Data.episode(str(a["ep"]))
	if not ep.is_empty():
		var from := UI.label(Loc.t("mm_from") % Loc.pick(ep.get("title", "")), 16, Color(UI.INK, 0.75))
		from.custom_minimum_size = Vector2(290, 0)
		_info.add_child(from)


func _win() -> void:
	_finished = true
	_running = false
	var good := _moves <= _pairs + int(_pairs / 2.0) + 2
	_msg.text = (Loc.t("mm_win") % [_pairs, _moves, _clock(_time)]) + "\n" + Loc.t("mm_win_good" if good else "mm_win_ok")
	Sfx.play("win")


func _update_stats() -> void:
	_stats_moves.text = Loc.t("mm_moves") % _moves
	_stats_found.text = Loc.t("mm_found") % [_found, _pairs]
	_stats_time.text = Loc.t("mm_time") % _clock(_time)


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return true
