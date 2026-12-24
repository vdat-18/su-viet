extends Control
## Ô chữ lịch sử: a small crossword built from people, places or glossary terms of one era.
## Answers are typed without diacritics or spaces; the proper spelling shows once a word is solved.
## Args: back (scene to return to, default "explore"), era (see CrosswordGen.ERAS), seed (int).

const Gen = preload("res://src/core/crossword_gen.gd")
const CELL := 40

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
var _era_btns: Dictionary = {}


func _ready() -> void:
	_era = str(args.get("era", "e1"))
	if not Gen.ERAS.has(_era):
		_era = "e1"
	_seed = int(args.get("seed", 0))
	var content := UI.page(self, Loc.t("cw_title"), str(args.get("back", "explore")))
	var eras := HFlowContainer.new()
	eras.add_theme_constant_override("h_separation", 8)
	eras.add_theme_constant_override("v_separation", 6)
	content.add_child(eras)
	for e in Gen.ERAS:
		var b := UI.button(Loc.t("cw_era_" + e), _pick_era.bind(e), Vector2(0, 56))
		eras.add_child(b)
		_era_btns[e] = b
	eras.add_child(UI.button(Loc.t("cw_new"), func(): _seed += 1; _rebuild(), Vector2(0, 56)))
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	hb.add_child(left)
	var gs := ScrollContainer.new()
	gs.custom_minimum_size = Vector2(CELL * 14 + 8, CELL * 6)
	gs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gs.follow_focus = true
	left.add_child(gs)
	_grid = Control.new()
	gs.add_child(_grid)
	_build_keyboard(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	hb.add_child(right)
	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 8)
	acts.add_theme_constant_override("v_separation", 6)
	right.add_child(acts)
	acts.add_child(UI.button(Loc.t("cw_check"), _check, Vector2(0, 56)))
	acts.add_child(UI.button(Loc.t("cw_reveal"), _reveal_letter, Vector2(0, 56)))
	acts.add_child(UI.button(Loc.t("cw_giveup"), _give_up, Vector2(0, 56)))
	_status = UI.label("", 19, Color(UI.INK, 0.8))
	_status.custom_minimum_size = Vector2(300, 0)
	right.add_child(_status)
	var cs := ScrollContainer.new()
	cs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(cs)
	_clues = VBoxContainer.new()
	_clues.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clues.add_theme_constant_override("separation", 6)
	cs.add_child(_clues)
	right.add_child(UI.label(Loc.t("cw_note"), 16, Color(UI.INK, 0.65)))
	_rebuild()


func _build_keyboard(parent: Control) -> void:
	# A gamepad has no letter keys, so with one connected the on-screen keys take the focus.
	var mode := Control.FOCUS_NONE if Input.get_connected_joypads().is_empty() else Control.FOCUS_ALL
	var rows := ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	for r in rows:
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 4)
		parent.add_child(hb)
		for ch in r:
			var b := UI.button(ch, _type.bind(ch), Vector2(50, 56))
			b.focus_mode = mode
			hb.add_child(b)
		if r == "ZXCVBNM":
			var del := UI.button(Loc.t("cw_del"), _backspace, Vector2(90, 56))
			del.focus_mode = mode
			hb.add_child(del)


func _pick_era(e: String) -> void:
	_era = e
	_seed = 0
	_rebuild()


func _rebuild() -> void:
	for e in _era_btns:
		(_era_btns[e] as Button).modulate = Color(1, 1, 1) if e == _era else Color(1, 1, 1, 0.6)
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
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.focus_mode = Control.FOCUS_ALL
		p.gui_input.connect(_cell_input.bind(c))
		# deferred: a click focuses before gui_input runs, and must still see the old cursor
		p.focus_entered.connect(_cell_focused.bind(c), CONNECT_DEFERRED)
		_grid.add_child(p)
		_boxes[c] = p
		if nums.has(c):
			var n := UI.label(str(nums[c]), 11, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_LEFT, false)
			n.position = Vector2(2, 0)
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(n)
		var l := UI.label("", 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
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
		var bg := Color(UI.PAPER)
		match str(_state.get(c, "")):
			"ok": bg = Color(0.75, 0.9, 0.7)
			"bad": bg = Color(0.95, 0.7, 0.65)
			"shown": bg = Color(0.85, 0.85, 0.95)
		if sel_cells.has(c):
			bg = bg.darkened(0.12)
		var box := UI.box(bg, UI.INK, 2, 2 if not (sel_cells.size() > _cur and sel_cells[_cur] == c) else 4, 0)
		(_boxes[c] as Panel).add_theme_stylebox_override("panel", box)
	for i in _clue_btns.size():
		var b: Button = _clue_btns[i]
		b.text = _clue_text(_words[i], _solved(i))
		b.modulate = Color(1, 1, 1) if i == _sel else Color(1, 1, 1, 0.85)
	var all := not _words.is_empty()
	for i in _words.size():
		if not _solved(i):
			all = false
	if all:
		_status.text = Loc.t("cw_done")
	# keep the focus ring on the typing cursor
	var cur_box: Panel = _boxes.get(sel_cells[_cur]) if sel_cells.size() > _cur else null
	var f := get_viewport().gui_get_focus_owner()
	if cur_box != null and f != cur_box and _boxes.values().has(f):
		cur_box.grab_focus()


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
