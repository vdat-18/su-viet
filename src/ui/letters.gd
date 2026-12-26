extends Control
## "Thu tu qua khu" (Letters from the Past). 24 short FICTIONAL letters from ordinary people living through
## real events, one per episode. A list of parchment letters; a reading view with previous / next; after
## each letter a "What is real" box (2-3 verified facts with source names and a true / disputed label) and
## one reflection question with a short answer. Logic and data: src/core/letters.gd, src/data/letters.json.
## Letters of episodes the player has not cleared show a seal; "Open all" opens every letter.
## Progress: Save keys ltr_read ({letter id: true}) and ltr_all (bool, "Open all" pressed).
## Keys in the reading view: PageUp / PageDown = previous / next letter.
## Args: back (scene to return to, default "explore"), open (letter id or index to open directly, tests).

const Shell := preload("res://src/ui/game_shell.gd")
const LT := preload("res://src/core/letters.gd")

var args: Dictionary = {}
var idx := -1                  # letter shown in the reading view, -1 = list
var _body: VBoxContainer
var _answer_lbl: Label
var _answer_btn: Button
var _first: Button


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("ltr_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("ltr_intro")])})
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	var o: Variant = args.get("open", null)
	var start := -1
	if o is int or o is float:
		start = int(o)
	elif o is String:
		for i in LT.letters().size():
			if str(LT.letters()[i]["id"]) == o:
				start = i
	if start >= 0 and start < LT.letters().size():
		open_letter(start)
	else:
		_show_list()


# ---- save helpers --------------------------------------------------------------------------------

func read_map() -> Dictionary:
	var d: Variant = Save.get_v("ltr_read", {})
	return d if d is Dictionary else {}


func open_all() -> bool:
	return bool(Save.get_v("ltr_all", false)) or bool(Save.get_v("unlock_all", false))


func _done() -> Dictionary:
	var d: Variant = Save.d.get("done", {})
	return d if d is Dictionary else {}


func is_open(i: int) -> bool:
	return LT.is_unlocked(LT.letters()[i], _done(), open_all())


func _clear() -> void:
	_answer_lbl = null
	_answer_btn = null
	_first = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _ep_title(ep_id: String) -> String:
	for ep in Data.episodes:
		if str(ep.get("id", "")) == ep_id:
			return Loc.pick(ep.get("title", ep_id))
	return ep_id


func _parchment(border: Color = Color("a8761a")) -> StyleBoxFlat:
	var s := UI.box(Color("f7ebcf"), border, 8, 3, 18)
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s


# ---- list ----------------------------------------------------------------------------------------

func _show_list() -> void:
	_clear()
	idx = -1
	_body.add_child(UI.label(Loc.t("ltr_intro"), 22, UI.INK))
	var all := LT.letters()
	if all.is_empty():
		_body.add_child(UI.label(Loc.t("ltr_empty"), 24, UI.RED))
		return
	var n_open := LT.unlocked_count(_done(), open_all())
	_body.add_child(UI.label(Loc.t("ltr_progress") % [LT.read_count(read_map()), all.size(), n_open, all.size()], 20, UI.INDIGO))
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 12)
	_body.add_child(tb)
	var toggle := UI.button(Loc.t("ltr_lock_again") if bool(Save.get_v("ltr_all", false)) else Loc.t("ltr_unlock_all"), toggle_open_all, Vector2(220, 60))
	tb.add_child(toggle)
	for i in all.size():
		var b := _card(i)
		_body.add_child(b)
		if _first == null:
			_first = b
	_body.add_child(UI.label(Loc.t("ltr_note"), 18, UI.INK_SOFT))
	if _first:
		_first.grab_focus.call_deferred()
		get_tree().process_frame.connect(_to_top, CONNECT_ONE_SHOT)


## The first focus is taken before the texts have their final height and would leave the list scrolled to its end.
func _to_top() -> void:
	if idx < 0:
		(_body.get_parent() as ScrollContainer).set_deferred("scroll_vertical", 0)


func toggle_open_all() -> void:
	Save.set_v("ltr_all", not bool(Save.get_v("ltr_all", false)))
	Save.save()
	_show_list()


## One parchment row of the list: a seal / READ stamp on the left, writer + time on the right.
func _card(i: int) -> Button:
	var l: Dictionary = LT.letters()[i]
	var opened := is_open(i)
	var is_read := read_map().has(str(l["id"]))
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", UI.fs(20))
	b.add_theme_color_override("font_color", UI.INK)
	b.add_theme_color_override("font_hover_color", UI.INK)
	b.add_theme_color_override("font_focus_color", UI.INK)
	b.add_theme_color_override("font_pressed_color", UI.INK)
	var bg := UI.box(Color("f7ebcf") if opened else Color("d8c9a3"), Color("a8761a") if opened else Color("7a6a50"), 8, 3, 12)
	bg.content_margin_left = 84
	var hi := UI.box(Color("fff4d8") if opened else Color("e0d2ad"), UI.RED, 8, 4, 12)
	hi.content_margin_left = 84
	b.add_theme_stylebox_override("normal", bg)
	b.add_theme_stylebox_override("hover", hi)
	b.add_theme_stylebox_override("pressed", hi)
	b.add_theme_stylebox_override("focus", hi)
	if opened:
		b.text = "%s\n%s" % [Loc.pick(l["writer"]), Loc.pick(l["when"])]
	else:
		b.text = "%s\n%s" % [Loc.t("ltr_locked_short"), _ep_title(str(l["ep"]))]
	var stamp := Control.new()
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	stamp.offset_right = 80
	stamp.draw.connect(_draw_stamp.bind(stamp, opened, is_read))
	b.add_child(stamp)
	b.pressed.connect(open_letter.bind(i))
	return b


## Seal (locked), blank letter (unread) or a READ stamp (read), drawn with code.
func _draw_stamp(c: Control, opened: bool, is_read: bool) -> void:
	var ctr := Vector2(40, c.size.y * 0.5)
	if not opened:
		c.draw_circle(ctr, 24, Color("8e2a1a"))
		c.draw_arc(ctr, 24, 0, TAU, 32, Color("5c1a10"), 3.0)
		c.draw_circle(ctr, 9, Color("b8321f"))
		c.draw_rect(Rect2(ctr + Vector2(-5, -2), Vector2(10, 9)), Color("f4e6c8"))
		c.draw_arc(ctr + Vector2(0, -2), 4.5, PI, TAU, 12, Color("f4e6c8"), 2.0)
	elif is_read:
		c.draw_arc(ctr, 24, 0, TAU, 32, UI.GREEN, 4.0)
		c.draw_polyline(PackedVector2Array([ctr + Vector2(-11, 1), ctr + Vector2(-3, 10), ctr + Vector2(12, -9)]), UI.GREEN, 5.0)
	else:
		c.draw_rect(Rect2(ctr + Vector2(-22, -15), Vector2(44, 30)), Color("fff8e6"))
		c.draw_rect(Rect2(ctr + Vector2(-22, -15), Vector2(44, 30)), Color("a8761a"), false, 2.0)
		c.draw_polyline(PackedVector2Array([ctr + Vector2(-22, -15), ctr, ctr + Vector2(22, -15)]), Color("a8761a"), 2.0)


# ---- reading view --------------------------------------------------------------------------------

## Open letter i (0-based). A sealed letter shows the seal and how to open it.
func open_letter(i: int) -> void:
	var all := LT.letters()
	if i < 0 or i >= all.size():
		return
	_clear()
	idx = i
	var l: Dictionary = all[i]
	var opened := is_open(i)
	_body.add_child(UI.label(Loc.t("ltr_pos") % [i + 1, all.size()], 20, UI.INDIGO))
	_body.add_child(UI.label(Loc.t("ltr_episode") % _ep_title(str(l["ep"])), 20, UI.INK_SOFT))
	if not opened:
		_build_locked(l)
	else:
		_build_letter(l)
	_build_nav()


func _build_locked(l: Dictionary) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var seal := Control.new()
	seal.custom_minimum_size = Vector2(0, 90)
	seal.draw.connect(func():
		_draw_stamp_at(seal, Vector2(seal.size.x * 0.5, 45)))
	vb.add_child(seal)
	vb.add_child(UI.label(Loc.t("ltr_locked") % _ep_title(str(l["ep"])), 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var pn := PanelContainer.new()
	pn.add_theme_stylebox_override("panel", _parchment(Color("7a6a50")))
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pn.add_child(vb)
	_body.add_child(pn)
	var ob := UI.primary(UI.button(Loc.t("ltr_unlock_all"), unlock_all_here, Vector2(260, 64)))
	ob.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(ob)
	_first = ob


func _draw_stamp_at(c: Control, ctr: Vector2) -> void:
	c.draw_circle(ctr, 32, Color("8e2a1a"))
	c.draw_arc(ctr, 32, 0, TAU, 32, Color("5c1a10"), 4.0)
	c.draw_circle(ctr, 12, Color("b8321f"))
	c.draw_rect(Rect2(ctr + Vector2(-7, -3), Vector2(14, 12)), Color("f4e6c8"))
	c.draw_arc(ctr + Vector2(0, -3), 6.0, PI, TAU, 12, Color("f4e6c8"), 3.0)


func unlock_all_here() -> void:
	Save.set_v("ltr_all", true)
	Save.save()
	open_letter(idx)


func _build_letter(l: Dictionary) -> void:
	# mark as read
	if not read_map().has(str(l["id"])):
		Save.set_v("ltr_read", LT.mark_read(read_map(), str(l["id"])))
		Save.save()
	_body.add_child(UI.label(Loc.t("ltr_fiction"), 21, UI.INDIGO))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("ltr_when") % Loc.pick(l["when"]), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("ltr_from") % Loc.pick(l["writer"]), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.pick(l["to"]), 22, UI.RED))
	vb.add_child(UI.label(Loc.pick(l["body"]), 23, UI.INK))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(l["to"], Loc.other()), 18, UI.INK_SOFT))
		vb.add_child(UI.label(Loc.pick(l["body"], Loc.other()), 19, UI.INK_SOFT))
	var pn := PanelContainer.new()
	pn.add_theme_stylebox_override("panel", _parchment())
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pn.add_child(vb)
	_body.add_child(pn)
	# "What is real"
	var rb := VBoxContainer.new()
	rb.add_theme_constant_override("separation", 8)
	rb.add_child(UI.label(Loc.t("ltr_real_title"), 24, UI.GREEN))
	for f: Dictionary in l["facts"]:
		var disputed := str(f["label"]) == "disputed"
		var badge := ("[color=#a8761a]● " + Loc.t("ltr_label_disputed") + "[/color]") if disputed else ("[color=#3f6b3a]● " + Loc.t("ltr_label_true") + "[/color]")
		rb.add_child(UI.rich(badge, 18))
		rb.add_child(UI.label(Loc.pick(f), 21, UI.INK))
		if Loc.bilingual:
			rb.add_child(UI.label(Loc.pick(f, Loc.other()), 18, UI.INK_SOFT))
		rb.add_child(UI.label(Loc.t("ltr_source") % str(f["src"]), 16, UI.INK_SOFT))
	rb.add_child(UI.label(Loc.t("ltr_think"), 22, UI.INDIGO))
	rb.add_child(UI.label(Loc.pick(l["q"]), 21, UI.INK))
	if Loc.bilingual:
		rb.add_child(UI.label(Loc.pick(l["q"], Loc.other()), 18, UI.INK_SOFT))
	_answer_lbl = UI.label(Loc.t("ltr_answer") % Loc.pick(l["a"]), 21, UI.GREEN)
	_answer_lbl.visible = false
	_answer_btn = UI.button(Loc.t("ltr_show_answer"), show_answer, Vector2(300, 60))
	_answer_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rb.add_child(_answer_btn)
	rb.add_child(_answer_lbl)
	var pn2 := UI.panel(rb)
	pn2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn2)


func show_answer() -> void:
	if _answer_lbl:
		_answer_lbl.visible = true
	if _answer_btn:
		_answer_btn.visible = false


func _build_nav() -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(hb)
	var prev := UI.button(Loc.t("ltr_prev"), go.bind(-1), Vector2(200, 64))
	prev.disabled = LT.step(idx, -1) < 0
	hb.add_child(prev)
	hb.add_child(UI.button(Loc.t("ltr_list"), _show_list, Vector2(200, 64)))
	var nxt := UI.button(Loc.t("ltr_next"), go.bind(1), Vector2(200, 64))
	nxt.disabled = LT.step(idx, 1) < 0
	hb.add_child(nxt)
	if _first == null:
		_first = nxt if not nxt.disabled else prev
	if _first and not _first.disabled:
		_first.grab_focus.call_deferred()


## Previous (-1) / next (+1) letter. Returns false at either end.
func go(dir: int) -> bool:
	var j := LT.step(idx, dir)
	if j < 0:
		return false
	open_letter(j)
	return true


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or idx < 0:
		return
	var k := (e as InputEventKey).keycode
	if k == KEY_PAGEDOWN:
		go(1)
		get_viewport().set_input_as_handled()
	elif k == KEY_PAGEUP:
		go(-1)
		get_viewport().set_input_as_handled()
