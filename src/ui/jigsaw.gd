extends Control
## Ghép tranh (jigsaw). An episode picture is cut into square-ish pieces; tap one, tap another to swap.
## Pictures: the card art of finished episodes (the first episode is always there; unlock_all opens all).
## Args: back (default "minigames"), episode (id to start with), size (0..2).
## Writes only Save "jigsaw_best" ({"3x2": fewest swaps, ...}).

const Shell := preload("res://src/ui/game_shell.gd")
const LOGIC := preload("res://src/core/jigsaw_logic.gd")
const INDEX := preload("res://src/core/gallery_index.gd")
const SIDE_W := 330.0
const SIDE_W_WIDE := 440.0  # phones: a wider canvas and larger text
const MAT := 10.0  # paper edge around the picture

var args: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _eps: Array = []  # episode dictionaries that can be played
var _ep := 0
var _size := 0
var _board: Array = []
var _tex: Texture2D
var _selected := -1
var _moves := 0
var _time := 0.0
var _running := false
var _paused := false  # the help sheet is open
var _finished := false
var _shown_sec := -1

var _frame: AspectRatioContainer
var _grid: GridContainer
var _original: TextureRect
var _tiles: Array[Button] = []
var _pics: Array[TextureRect] = []
var _marks: Array[Control] = []
var _size_btns: Array[Button] = []
var _preview: Button
var _new_btn: Button
var _next_btn: Button  # the same in red, once the picture is whole
var _best_box: Control
var _msg_ok: Control
var _stack: Control
var _l_moves: Label
var _l_correct: Label
var _l_time: Label
var _l_best: Label
var _msg: Label
var _info: VBoxContainer
var _info_scroll: ScrollContainer


static func playable_episodes() -> Array:
	var out: Array = []
	for i in Data.episodes.size():
		var ep: Dictionary = Data.episodes[i]
		var open: bool = i == 0 or Save.episode_done(str(ep.get("id", ""))) or bool(Save.get_v("unlock_all", false))
		if open and INDEX.has_art(str((ep.get("art", {}) as Dictionary).get("card", ""))):
			out.append(ep)
	return out


func _ready() -> void:
	_rng.randomize()
	_size = clampi(int(args.get("size", 0)), 0, LOGIC.SIZES.size() - 1)
	_eps = playable_episodes()
	var content := Shell.open(self, Loc.t("jg_title"), str(args.get("back", "minigames")), {} if _eps.is_empty() else {
		"help": Shell.steps([Loc.t("jg_intro")]), "on_help": func(open: bool): _paused = open})
	if _eps.is_empty():
		Shell.intro(content, {"steps": [Loc.t("jg_empty")]})
		return
	_l_correct = Shell.stat(content, "correct", "check", 52)
	_l_moves = Shell.stat(content, "moves")
	_l_time = Shell.stat(content, "time", "clock", 52)
	_ep = _eps.size() - 1  # newest picture first
	for i in _eps.size():
		if str(_eps[i]["id"]) == str(args.get("episode", "")):
			_ep = i

	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", UI.S4)
	content.add_child(hb)
	_frame = AspectRatioContainer.new()
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var edge := MarginContainer.new()  # room for the paper mat and its red plate
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, int(MAT) + 4)
	hb.add_child(edge)
	edge.add_child(_frame)
	var stack := Control.new()
	_stack = stack
	stack.draw.connect(func():
		var a := Rect2(Vector2.ZERO, stack.size).grow(MAT)
		stack.draw_rect(Rect2(a.position + Vector2(5, 5), a.size), Color(UI.RED, 0.45))
		stack.draw_rect(a, UI.PAPER_LIGHT)
		stack.draw_rect(a, UI.INK, false, 3.0))
	stack.resized.connect(stack.queue_redraw)
	_frame.add_child(stack)
	_grid = GridContainer.new()
	UI.full(_grid)
	stack.add_child(_grid)
	_original = TextureRect.new()
	_original.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_original.stretch_mode = TextureRect.STRETCH_SCALE
	_original.visible = false
	UI.full(_original)
	stack.add_child(_original)
	_build_side(hb)
	new_game()


func _build_side(hb: HBoxContainer) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.S3)
	var side := UI.panel(v)
	side.custom_minimum_size = Vector2(SIDE_W_WIDE if get_viewport_rect().size.x >= 1500.0 else SIDE_W, 0)
	hb.add_child(side)
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(0, 56)
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	pick.tooltip_text = Loc.t("jg_picture")
	for ep in _eps:
		pick.add_item(Loc.pick(ep.get("title", "")))
	pick.select(_ep)
	pick.item_selected.connect(func(i: int):
		_ep = i
		new_game())
	v.add_child(pick)
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", UI.S2)
	v.add_child(sizes)
	for i in LOGIC.SIZES.size():
		var s: Vector2i = LOGIC.SIZES[i]
		var b := UI.button(str(s.x * s.y), func():
			_size = i
			new_game(), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = Loc.t("jg_size_btn") % (s.x * s.y)
		sizes.add_child(b)
		_size_btns.append(b)
	var note := HBoxContainer.new()
	note.add_theme_constant_override("separation", UI.S2)
	_msg_ok = UI.mark("ok")
	_msg_ok.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	note.add_child(_msg_ok)
	_msg = UI.label("", UI.T_BODY)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.add_child(_msg)
	_info_scroll = ScrollContainer.new()
	_info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info_scroll.follow_focus = true
	v.add_child(_info_scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", UI.S2)
	_info_scroll.add_child(_info)
	_info.add_child(note)
	_best_box = UI.badge("", "gold")
	_l_best = _best_box.get_child(0)
	v.add_child(_best_box)
	_preview = UI.button_icon("search", Loc.t("jg_preview"), func(): _set_preview(not _original.visible))
	v.add_child(_preview)
	_new_btn = UI.button_icon("replay", Loc.t("jg_new"), func(): new_game())
	v.add_child(_new_btn)
	_next_btn = UI.primary(UI.button_icon("replay", Loc.t("jg_new"), func(): new_game(), Vector2(0, 64)))
	v.add_child(_next_btn)


## Playing: a quiet way to a new deal. Solved: the new deal is the one red button.
func _solved(on: bool) -> void:
	_msg_ok.visible = on
	_msg.add_theme_color_override("font_color", UI.GREEN if on else UI.INK)
	_preview.visible = not on
	_new_btn.visible = not on
	_next_btn.visible = on


func new_game() -> void:
	var size_v: Vector2i = LOGIC.SIZES[_size]
	_tex = Fx.tex(str(_eps[_ep]["art"]["card"]))
	_board = LOGIC.shuffle(size_v.x * size_v.y, _rng)
	_selected = -1
	_moves = 0
	_time = 0.0
	_shown_sec = -1
	_running = false
	_finished = false
	for i in _size_btns.size():
		UI.selected(_size_btns[i], i == _size)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for c in _info.get_children().slice(1):  # the first line is the message
		_info.remove_child(c)
		c.queue_free()
	_solved(false)
	Shell.cheer(self, null, "")
	_tiles.clear()
	_pics.clear()
	_marks.clear()
	_frame.ratio = _tex.get_size().x / _tex.get_size().y
	_original.texture = _tex
	_set_preview(false)
	_grid.columns = size_v.x
	_gap(4)
	for k in _board.size():
		_add_tile(k)
	_msg.text = Loc.t("jg_intro")
	_info_scroll.scroll_vertical = 0
	_refresh()
	if is_inside_tree():
		_tiles[0].grab_focus.call_deferred()


func _gap(px: int) -> void:
	_grid.add_theme_constant_override("h_separation", px)
	_grid.add_theme_constant_override("v_separation", px)


func _add_tile(k: int) -> void:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(_on_tile.bind(k))
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(pic)
	b.add_child(pic)
	var mark := Control.new()  # borders and ✔, drawn above the picture
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(mark)
	mark.draw.connect(_draw_mark.bind(k, mark))
	b.add_child(mark)
	for sig: Signal in [b.focus_entered, b.focus_exited, b.mouse_entered, b.mouse_exited]:
		sig.connect(mark.queue_redraw)
	_grid.add_child(b)
	_tiles.append(b)
	_pics.append(pic)
	_marks.append(mark)


func _draw_mark(k: int, c: Control) -> void:
	if _finished:
		return
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(r.grow(-1), UI.INK, false, 2.0)
	if k == _selected:  # thick double frame inside the piece: readable without colour
		c.draw_rect(r, Color(UI.GOLD_LIGHT, 0.25))
		c.draw_rect(r.grow(-5), UI.PAPER_LIGHT, false, 10.0)
		c.draw_rect(r.grow(-5), UI.RED, false, 5.0)
		c.draw_rect(r.grow(-14), UI.INK, false, 3.0)
	if _tiles[k].has_focus() or _tiles[k].is_hovered():
		c.draw_rect(r.grow(-3), UI.INK, false, 7.0)
		c.draw_rect(r.grow(-3), UI.GOLD, false, 4.0)
	if LOGIC.is_correct(_board, k):
		var rad := clampf(c.size.y * 0.13, 13.0, 24.0)
		var o := Vector2(c.size.x - rad - 5.0, rad + 5.0)
		c.draw_circle(o, rad, UI.INK, true, -1.0, true)
		c.draw_circle(o, rad - 2.0, UI.GOLD_LIGHT, true, -1.0, true)
		c.draw_polyline(PackedVector2Array([o + Vector2(-0.55, 0.0) * rad, o + Vector2(-0.15, 0.42) * rad,
			o + Vector2(0.58, -0.42) * rad]), UI.INK, rad * 0.26, true)


func _set_preview(on: bool) -> void:
	_original.visible = on
	_preview.text = Loc.t("jg_preview_off" if on else "jg_preview")


func _on_tile(k: int) -> void:
	if _finished or _paused or _original.visible:
		return
	_running = true
	if _selected < 0:
		_selected = k
		_msg.text = Loc.t("jg_picked")
	elif _selected == k:
		_selected = -1
		_msg.text = Loc.t("jg_intro")
	else:
		var a := _selected
		_selected = -1
		var before := LOGIC.correct_count(_board)
		if LOGIC.move(_board, a, k):
			_moves += 1
			var better := LOGIC.correct_count(_board) > before
			_msg.text = Loc.t("jg_placed" if better else "jg_swapped")
			if better:
				Sfx.play("good")
				Shell.bump(_l_correct)
			for i: int in [a, k]:
				UI.enter(_tiles[i], "pop")
	_refresh()
	if LOGIC.is_solved(_board):
		_win()


func _refresh() -> void:
	var size_v: Vector2i = LOGIC.SIZES[_size]
	for k in _tiles.size():
		var at := AtlasTexture.new()
		at.atlas = _tex
		at.region = LOGIC.region(_tex.get_size(), size_v, int(_board[k]))
		at.filter_clip = true
		_pics[k].texture = at
		_tiles[k].tooltip_text = Loc.t("jg_tile_ok" if LOGIC.is_correct(_board, k) else "jg_tile") % (k + 1)
		_marks[k].queue_redraw()
	_l_moves.text = Loc.t("jg_moves") % _moves
	_l_correct.text = "%d/%d" % [LOGIC.correct_count(_board), _board.size()]
	_show_time()
	var best: Variant = Save.get_v("jigsaw_best", {})
	var k_size := LOGIC.key(size_v)
	_best_box.visible = best is Dictionary and best.has(k_size)
	if _best_box.visible:
		_l_best.text = Loc.t("jg_best") % int(best[k_size])


func _win() -> void:
	_finished = true
	_running = false
	var k_size := LOGIC.key(LOGIC.SIZES[_size])
	var old: Variant = Save.get_v("jigsaw_best", {})
	var new_best := LOGIC.with_best(old, k_size, _moves)
	var improved: bool = not (old is Dictionary and old.has(k_size)) or _moves < int(old[k_size])
	Save.set_v("jigsaw_best", new_best)
	Save.save()
	_gap(0)  # the pieces close up into the whole picture
	_refresh()
	_msg.text = Loc.t("jg_solved") % [_moves, _clock(_time)]
	if improved:
		_msg.text += " " + Loc.t("jg_new_best")
	var ep: Dictionary = _eps[_ep]
	_info.add_child(UI.heading(Loc.pick(ep.get("title", "")), UI.T_H3))
	var caption := UI.rich(Loc.both(ep.get("blurb", "")), UI.T_CAPTION)
	caption.name = "Caption"
	caption.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger on the words scrolls them
	_info.add_child(caption)
	if _eps.size() < Data.episodes.size():
		_info.add_child(UI.label(Loc.t("jg_more"), UI.T_MICRO, UI.INK_SOFT))
	_solved(true)
	if is_inside_tree():
		_next_btn.grab_focus()
	Sfx.play("win")
	Shell.cheer(self, _stack, Shell.tier(true, improved, -1, 0))


func _process(delta: float) -> void:
	if _running and not _finished and not _paused:
		_time += delta
		_show_time()


## Runs every frame: the text is only set when it changes.
func _show_time() -> void:
	var sec := int(_time)
	if sec != _shown_sec:
		_shown_sec = sec
		_l_time.text = _clock(_time)


static func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [int(s / 60.0), s % 60]
