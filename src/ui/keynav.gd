extends Node
## Keyboard / gamepad navigation helper, added to every UI.page().
## 1. Gives the screen a first focus (first button that is not the back button) once it has been built.
## 2. Godot's arrow-key focus search ignores controls scrolled out of view, so lists inside a
##    ScrollContainer were reachable with Tab only. When an arrow press finds no neighbour, step to the
##    next / previous focusable control of the same ScrollContainer and scroll it into view.

var page: Control


func _ready() -> void:
	_setup.call_deferred()


func _setup() -> void:
	if not is_inside_tree() or page == null or not page.is_inside_tree():
		return
	for sc in _of_type(page, "ScrollContainer"):
		(sc as ScrollContainer).follow_focus = true
	for d in _of_type(page, "OptionButton"):
		_link_dropdown(d)
	var fo := get_viewport().gui_get_focus_owner()
	if fo == null or not page.is_ancestor_of(fo):  # (a leaving screen may still hold focus this frame)
		var list := focusables(page)
		var pick: Control = null
		for c in list:
			if c is BaseButton and not UI.is_back(c):
				pick = c
				break
		if pick == null and not list.is_empty():
			pick = list[0]
		if pick:
			pick.grab_focus()


## Two drop-downs in one row reach each other with left / right: the engine's distance search can prefer a card in the
## row below, and then the first drop-down is out of reach. Links set by a screen stay.
func _link_dropdown(d: OptionButton) -> void:
	if not d.get_parent() is HBoxContainer:
		return
	var prev: OptionButton = null
	for c in d.get_parent().get_children():
		if c is OptionButton and (c as OptionButton).visible:
			if c == d and prev != null:
				if d.focus_neighbor_left.is_empty():
					d.focus_neighbor_left = d.get_path_to(prev)
				if prev.focus_neighbor_right.is_empty():
					prev.focus_neighbor_right = prev.get_path_to(d)
			prev = c


func _of_type(n: Node, cls: String) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c.is_class(cls):
			out.append(c)
		out.append_array(_of_type(c, cls))
	return out


## Visible, enabled, focusable controls under `n`, in tree order.
static func focusables(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Control:
			var ctl := c as Control
			if ctl.is_visible_in_tree() and ctl.focus_mode == Control.FOCUS_ALL \
					and not (c is BaseButton and (c as BaseButton).disabled) and not (c is LineEdit and not (c as LineEdit).editable):
				out.append(c)
		out.append_array(focusables(c))
	return out


## Text fields swallow up / down, so a gamepad or arrow keys could get into one and never out. Leave a
## single-line field at once; leave a TextEdit from its first (up) or last (down) visual line.
func _input(e: InputEvent) -> void:
	var down := e.is_action_pressed("ui_down", true)
	if not down and not e.is_action_pressed("ui_up", true):
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null or page == null or not page.is_ancestor_of(f):
		return
	if f is TextEdit:
		var t := f as TextEdit
		var line := t.get_caret_line()
		var wrap := t.get_caret_wrap_index()
		if down and (line < t.get_line_count() - 1 or wrap < t.get_line_wrap_count(line)):
			return
		if not down and (line > 0 or wrap > 0):
			return
	elif not f is LineEdit:
		return
	var next := f.find_valid_focus_neighbor(SIDE_BOTTOM if down else SIDE_TOP)
	if next == null:
		next = f.find_next_valid_focus() if down else f.find_prev_valid_focus()
	if next != null and next != f:
		next.grab_focus()
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_pressed():
		return
	var side := -1
	if e.is_action_pressed("ui_down"):
		side = SIDE_BOTTOM
	elif e.is_action_pressed("ui_up"):
		side = SIDE_TOP
	elif e.is_action_pressed("ui_right"):
		side = SIDE_RIGHT
	elif e.is_action_pressed("ui_left"):
		side = SIDE_LEFT
	else:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null:
		var list := focusables(page)
		if not list.is_empty():
			(list[0] as Control).grab_focus()
			get_viewport().set_input_as_handled()
		return
	if f.find_valid_focus_neighbor(side) != null:
		return
	var sc: ScrollContainer = null
	var p := f.get_parent()
	while p and p != page:
		if p is ScrollContainer:
			sc = p
			break
		p = p.get_parent()
	if sc == null:
		# A drop-down or the Back button above a scrolled list has no visible neighbour: step on in tab
		# order. Only these two, so games that steer with the arrows keep them.
		if (f is OptionButton or UI.is_back(f)) and (side == SIDE_BOTTOM or side == SIDE_TOP):
			var next := f.find_next_valid_focus() if side == SIDE_BOTTOM else f.find_prev_valid_focus()
			if next != null:
				next.grab_focus()
				get_viewport().set_input_as_handled()
		return
	var list := focusables(sc)
	var i := list.find(f)
	if i < 0:
		return
	var j := i + (1 if side == SIDE_BOTTOM or side == SIDE_RIGHT else -1)
	if j < 0 or j >= list.size():
		return
	(list[j] as Control).grab_focus()
	sc.ensure_control_visible(list[j])
	get_viewport().set_input_as_handled()
