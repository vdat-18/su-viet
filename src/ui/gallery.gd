extends Control
## Phòng tranh: every story illustration in a 4-column grid. Pictures of episodes not yet played are
## dark silhouettes with the words "Play X to unlock". Tap an unlocked one for the full-screen viewer.
## Args: back (scene to return to, default "explore").
## Only tiles near the visible part of the scroll area exist as real nodes (button, picture, label): every
## other tile is just an empty aspect box that keeps the layout. Pictures are small copies (Fx.tex_thumb), and
## tiles that scroll more than two screens away are taken apart again, so memory and node count stay bounded.

const INDEX := preload("res://src/core/gallery_index.gd")
const COLUMNS := 4
const THUMB := Vector2(260, 174)
const LOAD_PER_FRAME := 6
const THUMB_PX := 400  # decoded width of a tile picture (a tile is about 290 px wide at 1280)
const SWIPE_MIN := 70.0
const COMPACT_HEIGHT := 560.0

var args: Dictionary = {}
var _items: Array = []
var _tiles: Array = []  # {ratio, btn, tex, item, idx, built}
var _fitted := false
var _scroll: ScrollContainer
var _dirty := 3
var _overlay: ColorRect
var _shown := -1  # index into _items of the picture in the viewer
var _body: BoxContainer
var _caption_panel: PanelContainer
var _img: TextureRect
var _title_l: Label
var _count_l: Label
var _cap: RichTextLabel
var _prev: Button
var _next: Button
var _read: Button
var _close: Button
var _reading := false
var _focus_pending := true
var _press := Vector2.ZERO


func _ready() -> void:
	add_to_group("voice_listeners")
	var content := UI.page(self, Loc.t("gallery_title"), str(args.get("back", "explore")))
	content.add_theme_constant_override("separation", 8)
	_items = INDEX.build()
	var have := _items.filter(func(x): return x["unlocked"]).size()
	content.add_child(UI.label(Loc.t("gallery_count") % [have, _items.size()], 26, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	if _items.is_empty():
		content.add_child(UI.label(Loc.t("gallery_empty"), 24))
		return
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	_scroll.add_child(v)
	var i := 0
	while i < _items.size():
		var ep_id: String = _items[i]["ep"]
		var j := i
		while j < _items.size() and _items[j]["ep"] == ep_id:
			j += 1
		var n := 0
		for k in range(i, j):
			if _items[k]["unlocked"]:
				n += 1
		var head := "%s   %d/%d" % [Loc.pick(_items[i]["ep_title"]), n, j - i]
		if n == 0:  # say once per lesson how to open its pictures, not on every tile
			head += "   -   " + Loc.t("gallery_play_to_open") % Loc.pick(_items[i]["ep_title"])
		v.add_child(UI.label(head, 21, UI.RED))
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		v.add_child(grid)
		for k in range(i, j):
			grid.add_child(_tile(k))
		i = j
	_scroll.get_v_scroll_bar().value_changed.connect(func(_x): _dirty = 2)
	_scroll.resized.connect(_fit_tiles)
	_fit_tiles.call_deferred()


func _tile(idx: int) -> Control:
	var ratio := AspectRatioContainer.new()
	ratio.ratio = THUMB.x / THUMB.y
	ratio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ratio.custom_minimum_size = Vector2(0, 60)  # real height set by _fit_tiles
	_tiles.append({"ratio": ratio, "btn": null, "tex": null, "item": _items[idx], "idx": idx, "built": false})
	return ratio


## The real tile: frame button, picture, and for a locked one the shade and the "locked" label.
func _build_tile(t: Dictionary) -> void:
	var idx: int = t["idx"]
	var it: Dictionary = _items[idx]
	var open: bool = it["unlocked"]
	var ratio: AspectRatioContainer = t["ratio"]
	var b := Button.new()
	b.flat = true
	b.clip_contents = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger drag still scrolls the page
	b.tooltip_text = Loc.pick(it["ep_title"])
	var frame := UI.box(UI.PAPER_DARK, UI.GOLD if open else Color(UI.INK, 0.5), 8, 3 if open else 2, 0)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, frame)
	if open:
		b.pressed.connect(_open_viewer.bind(idx))
	else:
		b.focus_mode = Control.FOCUS_NONE
	ratio.add_child(b)
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(tr)
	tr.offset_left = 3
	tr.offset_top = 3
	tr.offset_right = -3
	tr.offset_bottom = -3
	if not open:
		tr.modulate = Color(0.3, 0.26, 0.26)  # silhouette
	b.add_child(tr)
	if not open:
		var shade := ColorRect.new()
		shade.color = Color(0.05, 0.03, 0.02, 0.4)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(shade)
		b.add_child(shade)
		var l := UI.label(Loc.t("gallery_locked"), 18, Color("f4e6c8"), HORIZONTAL_ALIGNMENT_CENTER)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 4)
		l.max_lines_visible = 4
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UI.full(l)
		l.offset_left = 8
		l.offset_right = -8
		b.add_child(l)
	tr.texture = Fx.tex_thumb(str(it["art"]), THUMB_PX)
	t["btn"] = b
	t["tex"] = tr
	t["built"] = true


func _drop_tile(t: Dictionary) -> void:
	var b: Button = t["btn"]
	if b != null and is_instance_valid(b):
		(t["ratio"] as Control).remove_child(b)
		b.queue_free()
	t["btn"] = null
	t["tex"] = null
	t["built"] = false


## How many tiles are real nodes right now (tests and the perf driver look at this).
func built_count() -> int:
	var n := 0
	for t in _tiles:
		if t["built"]:
			n += 1
	return n


## The tile height follows the column width (the aspect container needs a real height to work from).
func _fit_tiles() -> void:
	var w := (_scroll.size.x - 16.0 - 10.0 * (COLUMNS - 1)) / COLUMNS
	var h := floorf(w * THUMB.y / THUMB.x)
	for t in _tiles:
		(t["ratio"] as Control).custom_minimum_size = Vector2(0, h)
	_fitted = true
	_dirty = 3


func _process(_dt: float) -> void:
	if _dirty <= 0 or _scroll == null or not _fitted:
		return
	_dirty -= 1
	var view := _scroll.get_global_rect()
	var near := view.grow_individual(0, view.size.y, 0, view.size.y)  # one screen above and below
	var far := view.grow_individual(0, view.size.y * 2.0, 0, view.size.y * 2.0)
	var n := 0
	for t in _tiles:
		var rect := (t["ratio"] as Control).get_global_rect()
		if t["built"]:
			if not rect.intersects(far) and not (t["btn"] as Button).has_focus():
				_drop_tile(t)
		elif n < LOAD_PER_FRAME and rect.intersects(near):
			_build_tile(t)
			n += 1
	if _focus_pending:
		_focus_first_tile()
	if n >= LOAD_PER_FRAME:
		_dirty = maxi(_dirty, 1)  # more to do next frame


## Tiles are built lazily, after the keyboard-navigation setup has already put the focus on Back: move it to the
## first picture once one exists (unless the player has focused something else meanwhile).
func _focus_first_tile() -> void:
	var fo := get_viewport().gui_get_focus_owner()
	if fo != null and not (fo is Button and (fo as Button).text.begins_with("<")):
		_focus_pending = false
		return
	for t in _tiles:
		if t["built"] and t["btn"] != null and t["item"]["unlocked"] and not (t["btn"] as Button).disabled:
			(t["btn"] as Button).grab_focus()
			_focus_pending = false
			return


# ---- viewer -------------------------------------------------------------------------------------

func _open_viewer(idx: int) -> void:
	if _overlay == null:
		_build_viewer()
	_overlay.visible = true
	_apply_layout()
	_show(idx)
	_close.grab_focus()  # keyboard / gamepad must not stay on the tile hidden behind


func _build_viewer() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.05, 0.03, 0.02, 0.95)
	UI.full(_overlay)
	_overlay.gui_input.connect(_swipe)
	_overlay.resized.connect(_apply_layout)
	add_child(_overlay)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(m)
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 24)
	for side: String in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	_overlay.add_child(m)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)
	_body = BoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 14)
	vb.add_child(_body)
	_img = TextureRect.new()
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_img)
	_caption_panel = PanelContainer.new()
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_caption_panel.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.GOLD, 10, 3, 12))
	_body.add_child(_caption_panel)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	_caption_panel.add_child(cv)
	_title_l = UI.label("", 21, UI.RED)
	cv.add_child(_title_l)
	_count_l = UI.label("", 17, Color(UI.INK, 0.75))
	cv.add_child(_count_l)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.mouse_filter = Control.MOUSE_FILTER_PASS
	cv.add_child(sc)
	_cap = UI.rich("", 20)
	_cap.add_theme_color_override("default_color", UI.INK)
	_cap.mouse_filter = Control.MOUSE_FILTER_PASS
	_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_cap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	_prev = UI.button("< " + Loc.t("gallery_prev"), _step.bind(-1), Vector2(0, 56))
	_read = UI.button(Loc.t("gallery_read"), _toggle_read, Vector2(0, 56))
	_next = UI.button(Loc.t("gallery_next") + " >", _step.bind(1), Vector2(0, 56))
	_close = UI.button(Loc.t("gallery_close"), _close_viewer, Vector2(0, 56))
	for b: Button in [_prev, _read, _next, _close]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


## Wide screens: picture on top, caption under it. Short screens (a phone on its side): side by side.
func _apply_layout() -> void:
	if _body == null:
		return
	var compact := _overlay.size.y < COMPACT_HEIGHT
	_body.vertical = not compact
	_caption_panel.custom_minimum_size = Vector2(300, 0) if compact else Vector2(0, clampf(_overlay.size.y * 0.22, 110.0, 170.0))
	_caption_panel.size_flags_horizontal = Control.SIZE_FILL if compact else Control.SIZE_EXPAND_FILL
	_caption_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_FILL


func _open_list() -> Array:
	var out: Array = []
	for i in _items.size():
		if _items[i]["unlocked"]:
			out.append(i)
	return out


func _show(idx: int) -> void:
	_shown = idx
	var it: Dictionary = _items[idx]
	_img.texture = Fx.tex(str(it["art"]))
	_title_l.text = Loc.pick(it["ep_title"])
	var list := _open_list()
	var pos := list.find(idx)
	_count_l.text = "%d/%d" % [pos + 1, list.size()]
	_cap.text = Loc.both(it["caption"])
	_prev.disabled = pos <= 0
	_next.disabled = pos >= list.size() - 1
	_read.visible = str(it["voice"]) != "" and Loc.lang == "vi"
	_set_reading(false)
	Sfx.stop_voice()


func _step(d: int) -> void:
	if _overlay == null or not _overlay.visible:
		return
	var list := _open_list()
	var pos := list.find(_shown) + d
	if pos >= 0 and pos < list.size():
		_show(list[pos])


## Web: voice.pck arrived while this screen was open (see core/voicepack.gd).
func voice_ready() -> void:
	var fresh: Array = INDEX.build()
	for i in mini(fresh.size(), _items.size()):
		_items[i]["voice"] = fresh[i]["voice"]  # in place: the tiles hold these same dictionaries
	if _overlay and _overlay.visible:
		_read.visible = str(_items[_shown]["voice"]) != "" and Loc.lang == "vi"


func _toggle_read() -> void:
	if _reading:
		Sfx.stop_voice()
		_set_reading(false)
	else:
		Sfx.speak(str(_items[_shown]["voice"]))
		_set_reading(true)


func _set_reading(on: bool) -> void:
	_reading = on
	_read.text = Loc.t("gallery_stop") if on else Loc.t("gallery_read")


func _close_viewer() -> void:
	Sfx.stop_voice()
	_reading = false
	if _overlay:
		_overlay.visible = false
	for t in _tiles:
		if t["item"] == _items[_shown]:
			if t["btn"] == null:  # stepped to a picture whose tile is not built yet
				_scroll.ensure_control_visible(t["ratio"])
				_build_tile(t)
			if t["btn"] != null:
				(t["btn"] as Button).grab_focus()


func _swipe(e: InputEvent) -> void:
	if not (e is InputEventMouseButton) or (e as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var mb := e as InputEventMouseButton
	if mb.pressed:
		_press = mb.position
		return
	var d := mb.position - _press
	if absf(d.x) >= SWIPE_MIN and absf(d.x) > absf(d.y) * 1.5:
		_step(1 if d.x < 0.0 else -1)


## _input (not _unhandled_input) so Esc closes the viewer before the page's Esc-to-back sees it.
func _input(event: InputEvent) -> void:
	if _overlay == null or not _overlay.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_close_viewer()
	elif event.is_action_pressed("ui_left"):
		_step(-1)
	elif event.is_action_pressed("ui_right"):
		_step(1)
	elif _read.visible and ((event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y)):
		_toggle_read()  # left / right turn the pictures, so the button needs its own key (as in the drum game)
	else:
		return
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	Sfx.stop_voice()
