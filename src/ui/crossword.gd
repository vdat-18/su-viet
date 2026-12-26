extends Control
## Ô chữ lịch sử: a small crossword built from people, places or glossary terms of one era.
## Answers are typed without diacritics or spaces; the proper spelling shows once a word is solved.
## Header and the seal on a solved board come from game_shell.gd.
## Args: back (scene to return to, default "explore"), era (see CrosswordGen.ERAS), seed (int).

const Gen = preload("res://src/core/crossword_gen.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const Platform := preload("res://src/core/platform.gd")
const CELL := 40
const FACE := {"": UI.PAPER_LIGHT, "ok": UI.WASH_JADE, "bad": UI.WASH_RED, "shown": UI.WASH_INDIGO}

var args: Dictionary = {}
var _era := "e1"
var _seed := 0
var _puz: Dictionary = {}
var _words: Array = []
var _sol: Dictionary = {}      # Vector2i -> letter
var _fill: Dictionary = {}     # Vector2i -> letter typed
var _state: Dictionary = {}    # Vector2i -> "" | "ok" | "bad" | "shown"
var _cells: Dictionary = {}    # Vector2i -> Label
var _boxes: Dictionary = {}    # Vector2i -> Panel
var _sel := 0
var _cur := 0                  # index inside the selected word
var _grid: Control
var _clues: VBoxContainer
var _clue_btns: Array = []
var _status: Label
var _count: Label              # words solved, in the header
var _board: Control
var _board_scroll: ScrollContainer
var _clue_scroll: ScrollContainer
var _keys: Control             # on-screen letters; folded away where there is a real keyboard
var _fold: Button              # shows or hides _keys
var _tools: Array[Button] = [] # check, reveal, give up: replaced by _next_btn once the board is full
var _next_btn: Button
var _done := false
var _gave_up := false
var _following := false
var _boxes_of: Dictionary = {} # "state|in word|cursor" -> StyleBoxFlat, shared by the squares
var _era_btns: Dictionary = {}


func _ready() -> void:
	_era = str(args.get("era", "e1"))
	if not Gen.ERAS.has(_era):
		_era = "e1"
	_seed = int(args.get("seed", 0))
	var fresh := UI.button_icon("replay", Loc.t("cw_new"), _next_puzzle)
	var content := Shell.open(self, Loc.t("cw_title"), str(args.get("back", "explore")),
		{"help": [Loc.t("cw_hint"), Loc.t("cw_note")], "action": fresh})
	_count = Shell.stat(content, "words", "check", 52)
	var room := get_viewport_rect().size.x - 80.0
	var eras := HFlowContainer.new()
	eras.add_theme_constant_override("h_separation", UI.S2)
	eras.add_theme_constant_override("v_separation", UI.S2)
	content.add_child(eras)
	for e in Gen.ERAS:
		var b := UI.button(Loc.t("cw_era_" + e), _pick_era.bind(e), Vector2(0, 56))
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
		eras.add_child(b)
		_era_btns[e] = b
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", UI.S4)
	content.add_child(hb)
	_board_scroll = ScrollContainer.new()
	_board_scroll.custom_minimum_size = Vector2(CELL * 6, CELL * 5)
	_board_scroll.follow_focus = true
	var middle := CenterContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid = Control.new()
	middle.add_child(_grid)
	_board_scroll.add_child(middle)
	_board = UI.well(_board_scroll)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_board)
	var side_w := clampf(room * 0.43, 380.0, 600.0)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = side_w
	right.add_theme_constant_override("separation", UI.S2)
	hb.add_child(right)
	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", UI.S2)
	acts.add_theme_constant_override("v_separation", UI.S2)
	right.add_child(acts)
	_tools = [UI.button(Loc.t("cw_check"), _check), UI.button(Loc.t("cw_reveal"), _reveal_letter),
		UI.quiet(UI.button(Loc.t("cw_giveup"), _give_up))]
	for b in _tools:
		acts.add_child(b)
	_fold = UI.button_icon("keys", "", _toggle_keys, Vector2(56, 56))
	_fold.set_meta("tip", Loc.pick({"vi": "Hiện hoặc ẩn bàn phím chữ", "en": "Show or hide the letter keys"}))
	acts.add_child(_fold)
	_next_btn = UI.primary(UI.button_icon("next", Loc.t("cw_new"), _next_puzzle, Vector2(0, 64)))
	_next_btn.visible = false
	right.add_child(_next_btn)
	_status = UI.label("", UI.T_BODY, UI.INDIGO)
	right.add_child(_status)
	_clue_scroll = ScrollContainer.new()
	_clue_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_clue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_clue_scroll)
	var pad := MarginContainer.new()  # for the focus ring and the lower edge of the clues
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 5], ["right", 8], ["top", 5], ["bottom", 8]]:
		pad.add_theme_constant_override("margin_" + str(side[0]), side[1])
	_clue_scroll.add_child(pad)
	_clues = VBoxContainer.new()
	_clues.add_theme_constant_override("separation", UI.S2)
	pad.add_child(_clues)
	_build_keyboard(right, floorf((side_w - 9 * 4.0) / 10.0))
	right.add_child(UI.label(Loc.t("cw_note"), UI.T_MICRO, UI.INK_SOFT))
	_rebuild()


func _toggle_keys() -> void:
	_keys.visible = not _keys.visible
	_fold.set_meta("open", _keys.visible)
	_follow()


func _next_puzzle() -> void:
	_seed += 1
	_rebuild()


func _build_keyboard(parent: Control, key_w: float) -> void:
	# A gamepad has no letter keys, so with one connected the on-screen keys take the focus.
	var mode := Control.FOCUS_NONE if Input.get_connected_joypads().is_empty() else Control.FOCUS_ALL
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", UI.S2)
	parent.add_child(all)
	_keys = all
	var rows := ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	for r in rows:
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 4)
		all.add_child(hb)
		for ch in r:
			hb.add_child(_key(ch, _type.bind(ch), key_w, mode))
		if r == "ZXCVBNM":
			hb.add_child(_key(Loc.t("cw_del"), _backspace, key_w * 2.0, mode))


## Narrow keys: the letter needs no side padding.
func _key(text: String, cb: Callable, w: float, mode: Control.FocusMode) -> Button:
	var b := UI.button(text, cb, Vector2(w, 56))
	for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBox = b.get_theme_stylebox(k)
		if not b.has_theme_stylebox_override(k):
			sb = UI._button_boxes("default").get(k)
		if sb != null:
			sb = sb.duplicate()
			sb.content_margin_left = 2.0
			sb.content_margin_right = 2.0
			b.add_theme_stylebox_override(k, sb)
	b.focus_mode = mode
	return b


func _pick_era(e: String) -> void:
	_era = e
	_seed = 0
	_rebuild()


func _rebuild() -> void:
	for e in _era_btns:
		UI.selected(_era_btns[e], e == _era)
	_done = false
	_gave_up = false
	_show_done(false)
	_puz = Gen.build(_era, _seed)
	_words = _puz.get("words", [])
	_sol.clear()
	_fill.clear()
	_state.clear()
	_cells.clear()
	_boxes.clear()
	for c in _grid.get_children():
		c.queue_free()
	for w in _words:
		var cs: Array = Gen.cells(w)
		for i in cs.size():
			_sol[cs[i]] = str(w["answer"])[i]
	_grid.custom_minimum_size = Vector2(int(_puz.get("w", 0)) * CELL, int(_puz.get("h", 0)) * CELL)
	var nums := {}
	for w in _words:
		nums[Vector2i(int(w["x"]), int(w["y"]))] = int(w["num"])
	for c in _sol.keys():
		var p := Panel.new()
		p.position = Vector2(c.x * CELL, c.y * CELL)
		p.size = Vector2(CELL, CELL)
		p.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger may start a scroll on a square
		p.draw.connect(_draw_state.bind(p, c))
		p.focus_mode = Control.FOCUS_ALL
		p.gui_input.connect(_cell_input.bind(c))
		# deferred: a click focuses before gui_input runs, and must still see the old cursor
		p.focus_entered.connect(_cell_focused.bind(c), CONNECT_DEFERRED)
		_grid.add_child(p)
		_boxes[c] = p
		if nums.has(c):
			var n := UI.label(str(nums[c]), 12, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
			n.position = Vector2(4, -1)
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(n)
		var l := UI.label("", 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(CELL, CELL)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
		_cells[c] = l
		var ring := Panel.new()
		ring.size = Vector2(CELL, CELL)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0), UI.RED, 4, 4, 0))
		ring.visible = false
		p.add_child(ring)
		p.focus_entered.connect(ring.show)
		p.focus_exited.connect(ring.hide)
	_link_cells()
	_sel = 0
	_cur = 0
	_status.text = Loc.t("cw_empty") if _words.is_empty() else Loc.t("cw_hint")
	_build_clues()
	_refresh()
	UI.enter(_grid, "fade")


## Tick or cross in the corner of a checked square, a dot for a revealed one: never colour alone.
func _draw_state(p: Panel, c: Vector2i) -> void:
	var at := Vector2(CELL - 10, 10)
	match str(_state.get(c, "")):
		"ok":
			p.draw_polyline(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(-1, 3), at + Vector2(4, -4)]), UI.GREEN_DEEP, 2.5, true)
		"bad":
			p.draw_line(at + Vector2(-4, -4), at + Vector2(4, 4), UI.RED_DEEP, 2.5, true)
			p.draw_line(at + Vector2(4, -4), at + Vector2(-4, 4), UI.RED_DEEP, 2.5, true)
		"shown":
			p.draw_circle(at, 3.0, UI.INDIGO, true, -1.0, true)


## Face of a square, one box per look.
func _face(state: String, in_word: bool, cursor: bool) -> StyleBoxFlat:
	var key := "%s|%s|%s" % [state, in_word, cursor]
	if not _boxes_of.has(key):
		var bg: Color = FACE[state]
		if in_word:
			bg = UI.GOLD_LIGHT if state == "" else bg.darkened(0.1)
		_boxes_of[key] = UI.box(UI.GOLD if cursor else bg, UI.RED if cursor else UI.INK, 3, 4 if cursor else 2, 0)
	return _boxes_of[key]


func _clue_text(w: Dictionary, solved: bool) -> String:
	var dir := Loc.t("cw_across") if w["dir"] == "a" else Loc.t("cw_down")
	var t := "%d %s (%d): %s" % [int(w["num"]), dir, str(w["answer"]).length(), Loc.pick(w["clue"])]
	if w["src"] == "glossary" and Loc.lang == "en":
		t += " [" + str(w["name"].get("en", "")) + "]"
	var kind := str(w.get("kind", ""))
	var kl := ""
	if kind == "term":
		kl = Loc.t("cw_kind_term")
	elif kind in ["true", "legend", "fiction"]:
		kl = Loc.t("cw_kind_" + kind)
	if kl != "":
		t += "  [" + kl + "]"
	if bool(w.get("uncertain", false)):
		t += "  [" + Loc.t("cw_uncertain") + "]"
	if solved:
		t += "\n= " + str(w["name"].get("vi", ""))
		if str(w["name"].get("en", "")) != "" and Loc.lang == "en":
			t += " (" + str(w["name"]["en"]) + ")"
	return t


func _build_clues() -> void:
	for c in _clues.get_children():
		_clues.remove_child(c)
		c.queue_free()
	_clue_btns.clear()
	for i in _words.size():
		var b := UI.button("", _select.bind(i), Vector2(0, 56))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(280, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_clues.add_child(b)
		_clue_btns.append(b)


func _solved(i: int) -> bool:
	for c in Gen.cells(_words[i]):
		if str(_fill.get(c, "")) != str(_sol[c]):
			return false
	return true


func _refresh() -> void:
	var sel_cells: Array = Gen.cells(_words[_sel]) if _sel < _words.size() else []
	for c in _cells:
		(_cells[c] as Label).text = str(_fill.get(c, ""))
		var st := str(_state.get(c, ""))
		var face := _face(st, sel_cells.has(c), sel_cells.size() > _cur and sel_cells[_cur] == c)
		var sq: Panel = _boxes[c]
		if not sq.has_theme_stylebox_override("panel") or sq.get_theme_stylebox("panel") != face or sq.get_meta("state", "") != st:
			sq.set_meta("state", st)
			sq.add_theme_stylebox_override("panel", face)
			sq.queue_redraw()
	var solved := 0
	for i in _clue_btns.size():
		var b: Button = _clue_btns[i]
		var ok := _solved(i)
		solved += int(ok)
		var words := _clue_text(_words[i], ok)
		if b.text != words:
			b.text = words
		if ok != b.has_meta("solved"):
			UI.selected(b, false)
			if ok:
				b.set_meta("solved", true)
				UI.tone(b, "jade")
			else:
				b.remove_meta("solved")
				b.remove_theme_stylebox_override("normal")
		UI.selected(b, i == _sel)
	var tally := "%d/%d" % [solved, _words.size()]
	if _count.text != tally:
		var rose := solved > int(_count.text)
		_count.text = tally
		if rose:
			Shell.bump(_count)
	var all := not _words.is_empty() and solved == _words.size()
	if all != _done:
		_done = all
		_show_done(all)
		_status.text = Loc.t("cw_gaveup" if _gave_up else "cw_done") if all else Loc.t("cw_hint")
		if all and not _gave_up:
			Shell.cheer(self, _board, Shell.tier(true, not _state.values().has("shown"), -1, 0))
	_follow()
	# keep the focus ring on the typing cursor
	var cur_box: Panel = _boxes.get(sel_cells[_cur]) if sel_cells.size() > _cur else null
	var f := get_viewport().gui_get_focus_owner()
	if cur_box != null and f != cur_box and _boxes.values().has(f):
		cur_box.grab_focus()


## The board is full: the tools make room for the next puzzle. Any change takes the seal away again.
func _show_done(on: bool) -> void:
	if not on:
		Shell.cheer(self, null, "")
	for b in _tools:
		b.visible = not on
	_fold.visible = not on
	_keys.visible = not on and (_fold.get_meta("open") if _fold.has_meta("open") else
		not Platform.show_keys() or not Input.get_connected_joypads().is_empty())
	_next_btn.visible = on
	if on:
		_next_btn.grab_focus.call_deferred()


## Big boards scroll: keep the typing square and its clue in view.
func _follow() -> void:
	if _following or not is_inside_tree():
		return
	_following = true
	await get_tree().process_frame  # the clues get their height in this frame
	await get_tree().process_frame
	_following = false
	if not is_inside_tree() or _sel >= _words.size() or _sel >= _clue_btns.size():
		return
	var cs: Array = Gen.cells(_words[_sel])
	if _cur < cs.size() and _boxes.has(cs[_cur]):
		_board_scroll.ensure_control_visible(_boxes[cs[_cur]])
	_clue_scroll.ensure_control_visible(_clue_btns[_sel])


## Arrow keys / d-pad go to the next cell in that row or column, skipping gaps.
## At the edge the neighbour stays unset, so Godot's own search can leave the grid.
func _link_cells() -> void:
	var dirs := {SIDE_LEFT: Vector2i.LEFT, SIDE_RIGHT: Vector2i.RIGHT, SIDE_TOP: Vector2i.UP, SIDE_BOTTOM: Vector2i.DOWN}
	var span := maxi(int(_puz.get("w", 0)), int(_puz.get("h", 0)))
	for c in _boxes:
		var p: Panel = _boxes[c]
		for side in dirs:
			for k in range(1, span):
				var n: Vector2i = c + dirs[side] * k
				if _boxes.has(n):
					p.set_focus_neighbor(side, p.get_path_to(_boxes[n]))
					break


## Focus arrived by keyboard / gamepad: move the cursor there, keeping the current word if it fits.
func _cell_focused(c: Vector2i) -> void:
	if not _boxes.has(c) or not (_boxes[c] as Panel).has_focus():
		return
	var cs: Array = Gen.cells(_words[_sel])
	if cs[_cur] == c:
		return
	if not cs.has(c):
		for i in _words.size():
			if Gen.cells(_words[i]).has(c):
				_sel = i
				break
	_cur = Gen.cells(_words[_sel]).find(c)
	_refresh()


func _select(i: int) -> void:
	_sel = i
	_cur = 0
	var cs: Array = Gen.cells(_words[i])
	for k in cs.size():
		if str(_fill.get(cs[k], "")) == "":
			_cur = k
			break
	_refresh()


func _cell_input(e: InputEvent, c: Vector2i) -> void:
	# touch arrives as an emulated left click; handling ScreenTouch too would switch direction twice
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if not click:
		# the project's ui_accept has no gamepad button, so A is checked here
		var pad_a: bool = e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A
		if not pad_a and not e.is_action_pressed("ui_accept"):
			return
		accept_event()
	var first := -1
	for i in _words.size():
		var cs: Array = Gen.cells(_words[i])
		if cs.has(c):
			if i == _sel and cs.find(c) == _cur:
				continue  # tap the same cell again: switch direction
			first = i
			if i == _sel:
				break
	if first < 0:
		return
	_sel = first
	_cur = Gen.cells(_words[first]).find(c)
	_refresh()


func _type(ch: String) -> void:
	if _words.is_empty():
		return
	var cs: Array = Gen.cells(_words[_sel])
	var c: Vector2i = cs[_cur]
	if str(_state.get(c, "")) != "shown":
		_fill[c] = ch
		_state.erase(c)
	if _cur < cs.size() - 1:
		_cur += 1
	_refresh()


func _backspace() -> void:
	if _words.is_empty():
		return
	var cs: Array = Gen.cells(_words[_sel])
	var c: Vector2i = cs[_cur]
	if str(_fill.get(c, "")) == "" and _cur > 0:
		_cur -= 1
		c = cs[_cur]
	if str(_state.get(c, "")) != "shown":
		_fill.erase(c)
		_state.erase(c)
	_refresh()


func _check() -> void:
	var wrong := 0
	for c in _fill:
		if str(_state.get(c, "")) == "shown":
			continue
		var ok := str(_fill[c]) == str(_sol[c])
		_state[c] = "ok" if ok else "bad"
		if not ok:
			wrong += 1
	var left := _sol.size() - _fill.size()
	_status.text = Loc.t("cw_checked") % [wrong, left]
	_refresh()


func _reveal_letter() -> void:
	if _words.is_empty():
		return
	for c in Gen.cells(_words[_sel]):
		if str(_fill.get(c, "")) != str(_sol[c]):
			_fill[c] = _sol[c]
			_state[c] = "shown"
			break
	_refresh()


func _give_up() -> void:
	_gave_up = true
	for c in _sol:
		if str(_fill.get(c, "")) != str(_sol[c]):
			_fill[c] = _sol[c]
			_state[c] = "shown"
	_status.text = Loc.t("cw_gaveup")
	_refresh()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed):
		return
	var k := e as InputEventKey
	if k.keycode >= KEY_A and k.keycode <= KEY_Z:
		_type(char(k.keycode))
	elif k.keycode == KEY_BACKSPACE:
		_backspace()
	elif k.keycode == KEY_LEFT or k.keycode == KEY_UP:
		_cur = maxi(_cur - 1, 0)
		_refresh()
	elif k.keycode == KEY_RIGHT or k.keycode == KEY_DOWN:
		if not _words.is_empty():
			_cur = mini(_cur + 1, str(_words[_sel]["answer"]).length() - 1)
			_refresh()
	elif k.keycode == KEY_TAB:
		if not _words.is_empty():
			_select((_sel + 1) % _words.size())
	else:
		return
	get_viewport().set_input_as_handled()
