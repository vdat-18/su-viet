extends Control
## Ghép tranh (jigsaw). An episode picture is cut into square-ish pieces; tap one, tap another to swap.
## Pictures: the card art of finished episodes (the first episode is always there; unlock_all opens all).
## Args: back (default "minigames"), episode (id to start with), size (0..2).
## Writes only Save "jigsaw_best" ({"3x2": fewest swaps, ...}).

const LOGIC := preload("res://src/core/jigsaw_logic.gd")
const INDEX := preload("res://src/core/gallery_index.gd")
const SIDE_W := 300.0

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
var _finished := false

var _frame: AspectRatioContainer
var _grid: GridContainer
var _original: TextureRect
var _tiles: Array[Button] = []
var _pics: Array[TextureRect] = []
var _marks: Array[Control] = []
var _size_btns: Array[Button] = []
var _preview: Button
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
	var content := UI.page(self, Loc.t("jg_title"), str(args.get("back", "minigames")))
	_eps = playable_episodes()
	if _eps.is_empty():
		content.add_child(UI.label(Loc.t("jg_empty"), 24))
		return
	_ep = _eps.size() - 1  # newest picture first
	for i in _eps.size():
		if str(_eps[i]["id"]) == str(args.get("episode", "")):
			_ep = i

	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	_frame = AspectRatioContainer.new()
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(_frame)
	var stack := Control.new()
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
	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	hb.add_child(side)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	side.add_child(v)
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(0, 56)
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.add_theme_font_size_override("font_size", UI.fs(18))
	pick.tooltip_text = Loc.t("jg_picture")
	for ep in _eps:
		pick.add_item(Loc.pick(ep.get("title", "")))
	pick.select(_ep)
	pick.item_selected.connect(func(i: int):
		_ep = i
		new_game())
	v.add_child(pick)
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 4)
	v.add_child(sizes)
	for i in LOGIC.SIZES.size():
		var s: Vector2i = LOGIC.SIZES[i]
		var b := UI.button(str(s.x * s.y), func():
			_size = i
			new_game(), Vector2(0, 56))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = Loc.t("jg_size_btn") % (s.x * s.y)
		sizes.add_child(b)
		_size_btns.append(b)
	_preview = UI.button(Loc.t("jg_preview"), func(): _set_preview(not _original.visible), Vector2(0, 56))
	v.add_child(_preview)
	v.add_child(UI.primary(UI.button(Loc.t("jg_new"), func(): new_game(), Vector2(0, 56))))
	_l_moves = UI.label("", 19)
	_l_correct = UI.label("", 19)
	_l_time = UI.label("", 19)
	_l_best = UI.label("", 19)
	for l: Label in [_l_moves, _l_correct, _l_time, _l_best]:
		v.add_child(l)
	_info_scroll = ScrollContainer.new()
	_info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info_scroll.follow_focus = true
	v.add_child(_info_scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_scroll.add_child(_info)
	_msg = UI.label("", 18)
	_info.add_child(_msg)


func new_game() -> void:
	var size_v: Vector2i = LOGIC.SIZES[_size]
	_tex = Fx.tex(str(_eps[_ep]["art"]["card"]))
	_board = LOGIC.shuffle(size_v.x * size_v.y, _rng)
	_selected = -1
	_moves = 0
	_time = 0.0
	_running = false
	_finished = false
	for i in _size_btns.size():
		_size_btns[i].set_pressed_no_signal(i == _size)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for c in _info.get_children():
		if c != _msg:
			_info.remove_child(c)
			c.queue_free()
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
		c.draw_rect(r.grow(-5), UI.PAPER, false, 10.0)
		c.draw_rect(r.grow(-5), UI.RED, false, 5.0)
		c.draw_rect(r.grow(-14), UI.INK, false, 3.0)
	if _tiles[k].has_focus() or _tiles[k].is_hovered():
		c.draw_rect(r.grow(-3), UI.INK, false, 7.0)
		c.draw_rect(r.grow(-3), UI.GOLD, false, 4.0)
	if LOGIC.is_correct(_board, k):
		var rad := clampf(c.size.y * 0.13, 13.0, 24.0)
		var o := Vector2(c.size.x - rad - 5.0, rad + 5.0)
		c.draw_circle(o, rad, UI.PAPER)
		c.draw_arc(o, rad, 0.0, TAU, 24, UI.INK, 2.0, true)
		c.draw_polyline(PackedVector2Array([o + Vector2(-0.55, 0.0) * rad, o + Vector2(-0.15, 0.42) * rad,
			o + Vector2(0.58, -0.42) * rad]), UI.INK, rad * 0.26, true)


func _set_preview(on: bool) -> void:
	_original.visible = on
	_preview.text = Loc.t("jg_preview_off" if on else "jg_preview")


func _on_tile(k: int) -> void:
	if _finished or _original.visible:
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
	_l_correct.text = Loc.t("jg_correct") % [LOGIC.correct_count(_board), _board.size()]
	_l_time.text = Loc.t("jg_time") % _clock(_time)
	var best: Variant = Save.get_v("jigsaw_best", {})
	var k_size := LOGIC.key(size_v)
	if best is Dictionary and best.has(k_size):
		_l_best.text = Loc.t("jg_best") % int(best[k_size])
	else:
		_l_best.text = Loc.t("jg_best_none")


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
	var title := UI.label(Loc.pick(ep.get("title", "")), 21, UI.RED)
	_info.add_child(title)
	var caption := UI.rich(Loc.both(ep.get("blurb", "")), 18)
	caption.name = "Caption"
	_info.add_child(caption)
	if _eps.size() < Data.episodes.size():
		_info.add_child(UI.label(Loc.t("jg_more"), 16, Color(UI.INK, 0.8)))
	Sfx.play("win")


func _process(delta: float) -> void:
	if _running and not _finished:
		_time += delta
		_l_time.text = Loc.t("jg_time") % _clock(_time)


static func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [int(s / 60.0), s % 60]
