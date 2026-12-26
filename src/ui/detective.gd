extends Control
## "Thám tử sử" (history detective): a static deduction screen. No timer, no _process: the tree is built once per
## case and only button texts change afterwards.
## Home = mode (easy / normal) + 10 cases. Play = the question on top, clue cards on the left (each: trust / doubt, and
## a who / when / where tag on hand-written cases), the answers to accuse and a small reasoning board on the right (below
## the clues on a narrow canvas). After the case: "Hồ sơ vụ án" (answer, every clue you opened with its real label,
## source episodes) and the "You just learned" lines. Header, rules, plaque and end card come from game_shell.gd.
## level_card(), mode_row() and level_list() below also build the level lists of banh_chung.gd and supply_run.gd.
## Logic: src/core/detective_logic.gd. Data: src/data/detective.json (AI draft, needs a teacher's review).
## Save keys: det_stars {"n_d01": 0-3, "e_d01": ...}, det_best {same keys: score}, det_easy (bool).
## Args: back (scene to return to, default "explore"), level (int: start that case), easy (bool), seed (int).

const DG := preload("res://src/core/detective_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const TWO_COLUMNS := 1100.0    # canvas width from which clues and answers stand side by side
const KIND_ROLE := {"true": "green", "legend": "gold", "fiction": "indigo"}

var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var easy := false
var _body: VBoxContainer
var _clue_lbl: Label
var _wrong_lbl: Label
var _msg: Label
var _msg_box: Control
var _scroll: ScrollContainer
var _cards: VBoxContainer
var _card_nodes: Array = []
var _board_lbl: Label
var _accuse_btns: Array = []
var _open_btn: Button
var _over := false
var _seed := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("det_easy", false))
	if args.has("seed"):
		_seed = int(args["seed"])
	_body = Shell.open(self, Loc.t("det_title"), str(args.get("back", "explore")), {"help": _steps()})
	_clue_lbl = Shell.stat(_body, "clues", "search")
	_wrong_lbl = Shell.stat(_body, "wrong", "cross", 28)
	if DG.level_count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("det_empty")]})
		return
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


func _steps() -> Array:
	return Shell.steps([Loc.t("det_intro"), Loc.t("det_intro2")])


func _txt(d: Variant) -> String:
	var a := Loc.pick(d)
	if Loc.bilingual and d is Dictionary:
		var b := Loc.pick(d, Loc.other())
		if b != "" and b != a:
			return a + "\n" + b
	return a


func _clear() -> void:
	_msg = null
	_msg_box = null
	_scroll = null
	_cards = null
	_board_lbl = null
	_open_btn = null
	_card_nodes = []
	_accuse_btns = []
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("det_stars").get(("e_" if mode_easy else "n_") + DG.level_id(i), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("det_best").get(("e_" if mode_easy else "n_") + DG.level_id(i), 0))


## A case opens when the one before it was solved (in either mode).
func unlocked(i: int) -> bool:
	return i == 0 or maxi(stars_of(i - 1, false), stars_of(i - 1, true)) >= 1


# ---- level lists (also used by banh_chung.gd and supply_run.gd) -------------------------------------

## Two or three choices side by side, the current one marked. A text such as "Easy: slower" is split: the word goes on
## the button, and what the current choice means goes on a line below.
static func mode_row(texts: Array, on: int, cb: Callable) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	vb.add_child(row)
	for i in texts.size():
		var full := str(texts[i])
		var b := UI.button(full.get_slice(": ", 0), cb.bind(i), Vector2(120, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.set_meta("tip", full)
		row.add_child(UI.selected(b, i == on))
	var at := str(texts[on]).find(": ")
	if at > 0:
		var more := str(texts[on]).substr(at + 2)
		vb.add_child(UI.label(more[0].to_upper() + more.substr(1), UI.T_CAPTION, UI.INK_SOFT))
	return vb


## `above` (options) over a two-column grid of level cards, with room for the focus rings. For `extra` of Shell.intro().
static func level_list(above: Control, cards: Array) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600
	if above != null:
		list.add_child(above)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	list.add_child(grid)
	for c: Control in cards:
		grid.add_child(c)
	return ring_room(list)


static func ring_room(c: Control) -> MarginContainer:
	var room := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(c)
	return room


## One level: number coin (or a lock), name, a short line and the stars won. Gold until it is played. `tip` has it all in words.
static func level_card(n: int, title: String, line: String, tip: String, stars_won: int, open: bool, played: bool, cb: Callable) -> Button:
	var b := UI.button("", cb, Vector2(260, 84))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not open
	b.set_meta("tip", tip)
	b.accessibility_name = tip
	if open and not played:
		UI.tone(b, "gold")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var coin := Control.new()
	coin.custom_minimum_size = Vector2(40, 40)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.draw.connect(_draw_coin.bind(coin, n, open))
	row.add_child(coin)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", UI.S1)
	row.add_child(words)
	var name_l := UI.label(title, UI.T_CAPTION, UI.INK if open else UI.INK_SOFT)
	if open:
		name_l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	words.add_child(name_l)
	if open:
		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", UI.S2)
		words.add_child(foot)
		var sub := UI.label(line, UI.T_MICRO, UI.INK if not played else UI.INK_SOFT)
		sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(sub)
		var won := UI.stars(stars_won, 20.0)
		won.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(won)
	fill_button(b, row, 84.0)
	return b


## Puts `inside` on the face of a button, which grows with it and still takes every press.
static func fill_button(b: Button, inside: Control, least: float) -> void:
	var box := MarginContainer.new()
	UI.full(box)
	for side: Array in [["left", 14], ["right", 14], ["top", 8], ["bottom", 12]]:
		box.add_theme_constant_override("margin_" + str(side[0]), side[1])
	box.add_child(inside)
	b.add_child(box)
	_let_through(box)
	box.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(least, box.get_combined_minimum_size().y))


static func _let_through(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_let_through(c)


static func _draw_coin(c: Control, n: int, open: bool) -> void:
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	c.draw_circle(Vector2(20, 20), 20.0, UI.INK if open else UI.INK_SOFT, true, -1.0, true)
	c.draw_circle(Vector2(20, 20), 17.5, UI.GOLD if open else UI.PAPER_SHADE, true, -1.0, true)
	if not open:
		var lock := UI.icon_tex("lock", 24, UI.INK)
		if lock:
			c.draw_texture_rect(lock, Rect2(8, 8, 24, 24), false)
		return
	c.draw_arc(Vector2(20, 20), 14.5, 0.0, TAU, 28, Color(UI.INK, 0.45), 1.0, true)
	c.draw_string(font, Vector2(0, 20.0 + (font.get_ascent(20) - font.get_descent(20)) * 0.5), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, UI.INK)


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	var n := DG.level_count()
	var cleared := 0
	var total := 0
	var cards: Array = []
	var first: Button = null   # the newest open case
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			cleared += 1
		var open := unlocked(i)
		var played := _map("det_stars").has(("e_" if easy else "n_") + DG.level_id(i))
		var name := Loc.t("det_level_btn") % [i + 1, Loc.pick(DG.level_name(i))] if open else Shell.lock_line(Loc.t("det_level_locked") % (i + 1), unlocked(i - 1))
		var tail := Loc.t("det_level_new")
		var line := tail
		if played:
			tail = Loc.t("det_level_stars") % [stars_of(i, easy), best_of(i, easy)]
			line = Loc.t("det_best_line") % best_of(i, easy)
		var b := level_card(i + 1, Loc.pick(DG.level_name(i)) if open else name, line[0].to_upper() + line.substr(1),
			"%s (%s)" % [name, tail] if open else name, stars_of(i, easy), open, played, open_level.bind(i))
		cards.append(b)
		if open:
			first = b
	var modes := mode_row([Loc.t("det_mode_easy"), Loc.t("det_mode_normal")], 0 if easy else 1, func(i: int): _set_mode(i == 0))
	Shell.intro(_body, {"lead": Loc.t("det_progress") % [cleared, n, total], "steps": _steps(), "extra": level_list(modes, cards),
		"wide": true, "note": Loc.t("det_draft"), "seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")})
	if first:
		first.grab_focus()


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("det_easy", easy)
	_show_home()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) case i.
func open_level(i: int) -> void:
	if i < 0 or i >= DG.level_count():
		_show_home()
		return
	li = i
	if args.has("seed") and _seed != 0:
		_seed = _seed + 1   # same start seed gives the same first case; replays differ
	else:
		_seed = _rng.randi_range(1, 1000000)
	s = DG.new_game(Data.episodes, li, easy, _seed)
	if s.is_empty():
		_show_home()
		return
	_over = false
	_build_play()


func restart() -> void:
	if li >= 0:
		open_level(li)


func _build_play() -> void:
	_clear()
	var two := get_viewport_rect().size.x >= TWO_COLUMNS
	var low := get_viewport_rect().size.y < 600.0
	_msg = UI.label("", UI.T_BODY, UI.INK)
	_msg_box = UI.card(_msg, "red")
	_msg_box.visible = false
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", UI.S5)
	if not low:
		_body.add_child(_question())
	_body.add_child(_msg_box)
	_body.add_child(cols)
	var left := _column(cols)
	_scroll = left.get_meta("scroll")
	if low:
		left.add_child(_question())
	_cards = VBoxContainer.new()
	_cards.add_theme_constant_override("separation", UI.S3)
	left.add_child(_cards)
	for i in int(s["open"]):
		_add_card(i)
	var right := left
	if two:
		right = _column(cols)
		(right.get_meta("scroll") as Control).size_flags_stretch_ratio = 0.62
	right.add_child(_answers())
	if bool(s["board"]):
		right.add_child(_reasoning())
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", UI.S3)
	_body.add_child(bar)
	var ex := UI.quiet(UI.button(Loc.t("det_exit"), _show_home, Vector2(160, 60)))
	bar.add_child(ex)
	_open_btn = UI.primary(UI.button_icon("search", "", open_clue, Vector2(0, 60)))
	_open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_open_btn)
	_refresh()
	_open_btn.grab_focus()


## A scrolling column with room for focus rings and second plates.
func _column(row: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	row.add_child(sc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.set_meta("scroll", sc)
	var room := ring_room(vb)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(room)
	return vb


## What the case asks, with the hint of the easy mode.
func _question() -> Control:
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", UI.S1)
	words.add_child(UI.label(Loc.t("det_question"), UI.T_CAPTION, UI.INK))
	words.add_child(UI.heading(_txt(s["q"]), UI.T_H3, UI.RED_DEEP))
	if easy:
		var hint := _txt(s["hint"]) if (s["hint"] is Dictionary and not (s["hint"] as Dictionary).is_empty()) else ""
		words.add_child(UI.label((Loc.t("det_hint") % hint) if hint != "" else Loc.t("det_hint_gen"), UI.T_CAPTION, UI.INK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	var glass := TextureRect.new()
	glass.texture = UI.icon_tex("search", 44, UI.INK)
	glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(glass)
	row.add_child(words)
	return UI.card(row, "gold")


func _answers() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(UI.heading(Loc.t("det_accuse_title"), UI.T_H3))
	for k in (s["choices"] as Array).size():
		var b := UI.button(_txt(s["choices"][k]), accuse.bind(k), Vector2(0, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.tone(b, "indigo")
		vb.add_child(b)
		_accuse_btns.append(b)
	return vb


func _reasoning() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	vb.add_child(UI.heading(Loc.t("det_board_title"), UI.T_BODY, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("det_board_how"), UI.T_CAPTION, UI.INK_SOFT))
	_board_lbl = UI.label("", UI.T_CAPTION, UI.INK)
	vb.add_child(UI.well(_board_lbl))
	return UI.card(vb)


func _kind_label(k: String) -> String:
	return Loc.t("det_kind_" + k)


func _add_card(i: int) -> void:
	var c: Dictionary = s["clues"][i]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	vb.add_child(UI.heading(Loc.t("det_clue_n") % [i + 1, _txt(c["title"])], UI.T_BODY, UI.INDIGO))
	vb.add_child(UI.label(_txt(c["body"]), UI.T_BODY, UI.INK))
	if easy and str(c["source"]) != "":
		vb.add_child(UI.label(Loc.t("det_source") % str(c["source"]), UI.T_CAPTION, UI.INK_SOFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	vb.add_child(row)
	var tb := UI.tone(UI.button(Loc.t("det_trust"), mark.bind(i, 1), Vector2(0, 56)), "jade")
	var db := UI.tone(UI.button(Loc.t("det_doubt"), mark.bind(i, 2), Vector2(0, 56)), "red")
	for b: Button in [tb, db]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
	var sb: Button = null
	if bool(s["board"]):
		sb = UI.button("", cycle_slot.bind(i), Vector2(0, 56))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(sb)
	var card := UI.card(vb)
	_cards.add_child(card)
	_card_nodes.append({"tb": tb, "db": db, "sb": sb})
	_refresh_card(i)


func _refresh_card(i: int) -> void:
	if i >= _card_nodes.size():
		return
	var nd: Dictionary = _card_nodes[i]
	var m := int((s["marks"] as Array)[i])
	UI.selected(nd["tb"], m == 1)
	UI.selected(nd["db"], m == 2)
	if nd["sb"] != null:
		var sl := int((s["slots"] as Array)[i])
		(nd["sb"] as Button).text = Loc.t("det_slot_btn") % Loc.t("det_slot_none" if sl == 0 else "det_slot_" + DG.SLOTS[sl])


func _refresh_board() -> void:
	if _board_lbl == null:
		return
	var lines: Array = []
	for sl in range(1, DG.SLOTS.size()):
		var names: Array = []
		for i in int(s["open"]):
			if int((s["slots"] as Array)[i]) == sl:
				names.append(_txt_first(s["clues"][i]["title"]))
		lines.append("%s: %s" % [Loc.t("det_slot_" + DG.SLOTS[sl]), ", ".join(names) if not names.is_empty() else Loc.t("det_board_empty")])
	_board_lbl.text = "\n".join(lines)


func _txt_first(d: Variant) -> String:
	return Loc.pick(d)


func _refresh() -> void:
	if s.is_empty() or _open_btn == null:
		return
	_clue_lbl.text = "%d/%d" % [int(s["open"]), (s["clues"] as Array).size()]
	_wrong_lbl.text = str(int(s["wrong"]))
	var left := (s["clues"] as Array).size() - int(s["open"])
	_open_btn.text = Loc.t("det_open_btn") % [int(s["open"]), (s["clues"] as Array).size()] if left > 0 else Loc.t("det_open_none")
	_open_btn.disabled = left <= 0
	for k in _accuse_btns.size():
		var b: Button = _accuse_btns[k]
		var gone := bool((s["elim"] as Array)[k])
		b.text = (Loc.t("det_gone") % _txt(s["choices"][k])) if gone else _txt(s["choices"][k])
		b.disabled = gone
	_refresh_board()


func _say(text: String) -> void:
	if _msg:
		_msg.text = text
		_msg_box.visible = text != ""


## Open the next clue by choice. Returns true if one was opened.
func open_clue() -> bool:
	if s.is_empty() or _over:
		return false
	if not DG.open_next(s):
		return false
	_add_card(int(s["open"]) - 1)
	_say("")
	_refresh()
	Shell.bump(_clue_lbl)
	_show_last_card()
	return true


func _show_last_card() -> void:
	if _scroll and _cards and _cards.get_child_count() > 0:
		var last := _cards.get_child(_cards.get_child_count() - 1) as Control
		UI.enter(last)
		_scroll.call_deferred("ensure_control_visible", last)


## Mark clue i: 1 trust, 2 doubt (tap again to clear).
func mark(i: int, v: int) -> bool:
	if s.is_empty() or _over or i < 0 or i >= int(s["open"]):
		return false
	var cur := int((s["marks"] as Array)[i])
	DG.set_mark(s, i, 0 if cur == v else v)
	_refresh_card(i)
	return true


func cycle_slot(i: int) -> bool:
	if s.is_empty() or _over or i < 0 or i >= int(s["open"]):
		return false
	var cur := int((s["slots"] as Array)[i])
	DG.set_slot(s, i, (cur + 1) % DG.SLOTS.size())
	_refresh_card(i)
	_refresh_board()
	return true


## Accuse answer ci. Returns "right", "wrong", "gone", "done" or "bad".
func accuse(ci: int) -> String:
	if s.is_empty():
		return "done"
	var before := int(s["open"])
	var r := DG.accuse(s, ci)
	match r:
		"right":
			Sfx.play("win")
			_finish()
		"wrong":
			Sfx.play("bad")
			if int(s["open"]) > before:
				_add_card(int(s["open"]) - 1)
				_say(Loc.t("det_ev_wrong"))
				_show_last_card()
			else:
				_say(Loc.t("det_ev_wrong_all"))
			_refresh()
			Shell.bump(_wrong_lbl)
		"gone":
			_say(Loc.t("det_ev_gone"))
	return r


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	var st := DG.stars(s)
	var sc := DG.score(s)
	var k := DG.key(s)
	var stars := _map("det_stars").duplicate()
	var best := _map("det_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	stars[k] = maxi(int(stars.get(k, 0)), st)
	best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("det_stars", stars)
	Save.set_v("det_best", best)
	_show_result(new_best)


func _ep_title(id: String) -> String:
	for ep: Dictionary in Data.episodes:
		if str(ep["id"]) == id:
			return "%s (%s)" % [Loc.pick(ep.get("title", {})), id]
	return id


func _show_result(new_best: bool) -> void:
	_clear()
	var best := int(_map("det_best").get(DG.key(s), 0))
	var learn: Array = DG.facts(s).duplicate()
	if bool(s["gen"]):
		learn.append(Loc.t("det_learned_rule"))
	var buttons: Array = [[Loc.t("det_exit"), _show_home, "quiet"], [Loc.t("det_again"), restart, ""]]
	if li + 1 < DG.level_count():
		buttons.append([Loc.t("det_next"), open_level.bind(li + 1), "primary"])
	Shell.finish(_body, {"won": true, "head": Loc.t("det_closed"), "score": DG.score(s), "stars": DG.stars(s), "new_best": new_best,
		"best": Loc.t("det_new_best") if new_best else (Loc.t("det_best_line") % best if best > 0 else ""),
		"stats": [Loc.t("det_stats") % [int(s["wrong"]), DG.marks_right(s), int(s["open"])]],
		"learn_title": Loc.t("det_learned"), "learn": learn, "body": _case_file(), "note": Loc.t("det_draft"), "buttons": buttons})


## The question, its answer, and every opened clue with its real label next to what the player thought of it.
func _case_file() -> Control:
	var file := VBoxContainer.new()
	file.add_theme_constant_override("separation", UI.S2)
	file.add_child(UI.heading(Loc.t("det_file"), UI.T_H3))
	file.add_child(UI.label(_txt(s["q"]), UI.T_BODY, UI.INK))
	file.add_child(UI.label(Loc.t("det_file_answer") % _txt(s["choices"][int(s["answer"])]), UI.T_BODY, UI.GREEN))
	file.add_child(UI.heading(Loc.t("det_file_clues"), UI.T_BODY, UI.INDIGO))
	for i in int(s["open"]):
		var c: Dictionary = s["clues"][i]
		var m := int((s["marks"] as Array)[i])
		var right := DG.mark_ok(s, i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		var tick := UI.mark("ok" if right else "bad", 28.0)
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tick)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", UI.S1)
		words.add_child(UI.label(Loc.pick(c["title"]), UI.T_BODY, UI.INK))
		var mine := Loc.t("det_trust") if m == 1 else (Loc.t("det_doubt") if m == 2 else Loc.t("det_file_unmarked"))
		# second line of "det_file_row": what the player chose, and whether it was right
		var said := Loc.t("det_file_row").get_slice("\n", 1) % [mine, Loc.t("det_file_ok" if right else "det_file_bad")]
		words.add_child(UI.label(said, UI.T_CAPTION, UI.INK_SOFT))
		row.add_child(words)
		row.add_child(UI.badge(_kind_label(str(c["kind"])), str(KIND_ROLE.get(str(c["kind"]), "indigo"))))
		file.add_child(UI.well(row))
	var srcs: Array = []
	for id in s["sources"]:
		srcs.append(_ep_title(str(id)))
	file.add_child(UI.label(Loc.t("det_file_sources") % ", ".join(srcs), UI.T_CAPTION, UI.INK_SOFT))
	return UI.card(file)
