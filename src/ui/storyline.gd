extends Control
## "Dòng chảy lịch sử": every episode in play order as one scrollable story. Pages the player has
## reached show how they follow from the one before; locked pages show only their date and title.
## args.back: route of the Back button (default "explore").

const Shell := preload("res://src/ui/game_shell.gd")
const Bridge := preload("res://src/core/story_bridge.gd")

var args: Dictionary = {}
var _scroll: ScrollContainer


func _ready() -> void:
	var body := Shell.open(self, Loc.t("sl_title"), str(args.get("back", "explore")))
	var done := 0
	var here := ""
	for ep in Data.episodes:
		if Save.episode_done(str(ep["id"])):
			done += 1
		elif here == "" and Data.is_unlocked(ep):
			here = str(ep["id"])
	Shell.stat(body, "done", "star").text = Loc.t("sl_progress") % [done, Data.episodes.size()]
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	body.add_child(_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	_scroll.add_child(col)
	var current: Control = null
	var current_button: Button = null
	for i in Data.episodes.size():
		var ep: Dictionary = Data.episodes[i]
		var id := str(ep["id"])
		var finished := Save.episode_done(id)
		var open := finished or Data.is_unlocked(ep)
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger drag on a card scrolls the story
		var border := UI.RED if id == here else (UI.GREEN if finished else Color(UI.INK, 0.4))
		card.add_theme_stylebox_override("panel", UI.box(UI.PAPER if open else UI.PAPER_DARK, border, 14, 5 if id == here else 3, 16))
		col.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)
		var state := "sl_here" if id == here else ("sl_done" if finished else ("sl_open" if open else "sl_locked"))
		vb.add_child(UI.label("%d. %s  (%s)" % [i + 1, Loc.pick(ep.get("title", "")), Loc.pick(ep.get("year", ""))], 24, UI.RED if open else UI.INK))
		vb.add_child(UI.label(Loc.t(state), 18, UI.GREEN if finished else UI.INK))
		if not open:
			continue
		vb.add_child(UI.label(Bridge.previous(id), 21))
		if id == here or (finished and i == Data.episodes.size() - 1):
			vb.add_child(UI.label(Loc.t("sl_next") + ": " + Bridge.next(id), 21, UI.INDIGO))
		var b := UI.button(Loc.t("sl_read"), func(): Fx.goto("story", {"episode": id, "beats": "intro", "then": "run"}), Vector2(280, 56))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		if id == here:
			UI.primary(b)
			current = card
			current_button = b
		vb.add_child(b)
	if current:
		_show_current.call_deferred(current, current_button)


## Open the story at the player's own page (after the containers have their sizes).
func _show_current(card: Control, b: Button) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	b.grab_focus()
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.scroll_vertical = int(card.position.y)


## Page keys reach the locked pages, which have no button to move the focus to.
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed:
		return
	var step := int(_scroll.size.y * 0.8)
	match (e as InputEventKey).keycode:
		KEY_PAGEDOWN:
			_scroll.scroll_vertical += step
		KEY_PAGEUP:
			_scroll.scroll_vertical -= step
		KEY_HOME:
			_scroll.scroll_vertical = 0
		KEY_END:
			_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
		_:
			return
	get_viewport().set_input_as_handled()
