extends Control
## "Lam truyen tranh" (comic maker): make a 1-4 panel history comic from the game's own pictures. Per panel: pick a
## scene, put up to two portraits in six fixed places, add up to two speech bubbles (type up to 60 characters or pick
## a sample line). Then preview the whole comic, save the picture, share it, or keep it (at most 5 kept comics).
## Home = new comic / continue the draft / kept comics. Edit = a drawn stage + five buttons (Scene, People, Words,
## Panel, Preview). The stage is one Control drawn from the ops of core/comic_logic.gd; nothing runs per frame.
## Logic: src/core/comic_logic.gd. Data: src/data/comic_maker.json (AI draft: sample lines need a person's check).
## Save keys: cm_draft (the comic being made), cm_saved (up to 5 kept comics, newest first).
## Args: back (scene to return to, default "explore"), out_dir (tests: where "Save picture" writes).

const CM := preload("res://src/core/comic_logic.gd")
const SC := preload("res://src/core/share_card_logic.gd")

const TABS: Array[String] = ["scene", "chars", "words", "panel"]

## A drawn picture: the ops of one panel (scale = fit) or of the whole page. Redraws only when set_ops is called.
class Sheet extends Control:
	var ops: Array = []
	var logical := Vector2(1000, 667)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_ops(o: Array, l: Vector2) -> void:
		ops = o
		logical = l
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if ops.is_empty():
			return
		var k := minf(size.x / logical.x, size.y / logical.y)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		for o: Dictionary in ops:
			match str(o["k"]):
				"rect":
					draw_rect(o["r"], o["c"])
				"poly":
					draw_colored_polygon(o["p"], o["c"])
				"bg", "portrait":
					var r: Rect2 = o["r"]
					var t: Texture2D = Fx.tex(str(o["tex"]))
					if t == null:
						draw_rect(r, Color("8a7a60"))
					else:
						draw_texture_rect_region(t, r, CM.cover_src(t.get_size(), r.size))
				"frame":
					var fr: Rect2 = o["r"]
					var w := float(o["w"])
					var c: Color = o["c"]
					draw_rect(Rect2(fr.position, Vector2(fr.size.x, w)), c)
					draw_rect(Rect2(fr.position + Vector2(0, fr.size.y - w), Vector2(fr.size.x, w)), c)
					draw_rect(Rect2(fr.position, Vector2(w, fr.size.y)), c)
					draw_rect(Rect2(fr.position + Vector2(fr.size.x - w, 0), Vector2(w, fr.size.y)), c)
				"text":
					var f := CM._font(str(o["font"]))
					var sz := int(o["size"])
					var s := str(o["s"])
					var wd := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
					draw_string(f, Vector2(float(o["x"]) - wd * 0.5, float(o["y"])), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, o["c"])


var args: Dictionary = {}
var comic: Dictionary = {}
var mode := "home"
var pi := 0                      # the panel being edited
var tab := "scene"
var slot_sel := 4                # the slot that "People" fills (near, middle)
var picking := -1                # bubble whose sample line is being chosen (-1: none)
var last_msg := ""
var _body: VBoxContainer
var _stage: Sheet = null
var _nav_label: Label = null
var _tab_body: VBoxContainer = null
var _tab_btns: Dictionary = {}
var _slot_btns: Array = []
var _char_btns: Dictionary = {}
var _img: Image = null
var _armed := ""
var _toast: PanelContainer = null
var _toast_label: Label = null
var _toast_serial := 0


func _ready() -> void:
	add_to_group("art_listeners")
	Sfx.music("story")
	var content := UI.page(self, Loc.t("cmk_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_toast = PanelContainer.new()
	_toast_label = UI.label("", 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.add_child(_toast_label)
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.z_index = 50
	add_child(_toast)
	_show_home()


# ---- helpers --------------------------------------------------------------------------------------------------

func _clear() -> void:
	_stage = null
	_nav_label = null
	_tab_body = null
	_tab_btns = {}
	_slot_btns = []
	_char_btns = {}
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## True when every visible button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).size.y < 55.0:
			return false
	return true


func _scroll_box(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func say(text: String) -> void:
	last_msg = text
	if _toast == null:
		return
	_toast_label.text = text
	_toast.visible = true
	_toast.reset_size()
	_toast.position = Vector2((size.x - _toast.size.x) * 0.5, size.y - _toast.size.y - 14.0)
	_toast_serial += 1
	var mine := _toast_serial
	get_tree().create_timer(3.0).timeout.connect(func():
		if mine == _toast_serial and is_instance_valid(_toast):
			_toast.visible = false)


func _name_of(id: String) -> String:
	return Loc.pick(CM.char_by(id).get("name", id))


func _touch() -> void:
	_img = null
	CM.save_draft(comic)


func _refresh_stage() -> void:
	if _stage != null:
		_stage.set_ops(CM.panel_ops(CM.panel(comic, pi), Vector2.ZERO, "%d/%d" % [pi + 1, CM.panel_count(comic)]), Vector2(CM.PW, CM.PH))
	if _nav_label != null:
		_nav_label.text = Loc.t("cmk_panel_of") % [pi + 1, CM.panel_count(comic)]


func _arm(key: String, msg: String) -> bool:
	if _armed == key:
		_armed = ""
		return true
	_armed = key
	say(msg)
	return false


# ---- home -------------------------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = "home"
	_armed = ""
	var vb := _scroll_box(_body)
	vb.add_child(UI.label(Loc.t("cmk_intro"), 22, UI.INK))
	var draft := CM.load_draft()
	var has_draft := not draft.is_empty() and not CM.is_blank(draft)
	var nb := UI.primary(UI.button(Loc.t("cmk_new"), _on_new, Vector2(0, 60)))
	vb.add_child(nb)
	if has_draft:
		var db := UI.button(Loc.t("cmk_continue") % [str(draft.get("title", "")) if str(draft.get("title", "")) != "" else Loc.t("cmk_default_title"), CM.panel_count(draft)], func(): open_comic(draft), Vector2(0, 60))
		db.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(db)
	var saved := CM.saved_list()
	vb.add_child(UI.label(Loc.t("cmk_saved_head") % [saved.size(), CM.MAX_SAVED], 22, UI.INDIGO))
	if saved.is_empty():
		vb.add_child(UI.label(Loc.t("cmk_saved_none"), 20, Color(UI.INK, 0.85)))
	for k in saved.size():
		var c: Dictionary = saved[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var tt := str(c.get("title", "")) if str(c.get("title", "")) != "" else Loc.t("cmk_default_title")
		var ob := UI.button(Loc.t("cmk_saved_row") % [tt, CM.panel_count(c)], func(): open_comic(c), Vector2(0, 60))
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(ob)
		var kk := k
		row.add_child(UI.button(Loc.t("cmk_delete"), func(): _on_delete(kk), Vector2(120, 60)))
	vb.add_child(UI.label(Loc.t("cmk_privacy"), 18, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("cmk_draft"), 15, Color(UI.INK, 0.65)))


func _on_new() -> void:
	var d := CM.load_draft()
	if not d.is_empty() and not CM.is_blank(d) and not _arm("new", Loc.t("cmk_new_confirm")):
		return
	open_comic(CM.new_comic(3))


func _on_delete(k: int) -> void:
	if not _arm("del%d" % k, Loc.t("cmk_delete_confirm")):
		return
	CM.delete_saved(k)
	_show_home()


## Start editing a comic (a copy of it).
func open_comic(c: Dictionary) -> void:
	comic = CM.normalize(c)
	pi = 0
	tab = "scene"
	picking = -1
	_img = null
	_touch()
	_show_edit()


# ---- edit ---------------------------------------------------------------------------------------------------------

func _stage_width() -> float:
	return clampf(minf(size.x * 0.36, (size.y - 190.0) * 1.5), 280.0, 600.0)


func _show_edit() -> void:
	_clear()
	mode = "edit"
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	var w := _stage_width()
	_stage = Sheet.new()
	_stage.custom_minimum_size = Vector2(w, w / 1.5)
	left.add_child(_stage)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	left.add_child(nav)
	var pb := UI.button("<", func(): go_panel(pi - 1), Vector2(64, 56))
	nav.add_child(pb)
	_nav_label = UI.label("", 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER, false)
	_nav_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav.add_child(_nav_label)
	nav.add_child(UI.button(">", func(): go_panel(pi + 1), Vector2(64, 56)))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	right.add_child(tabs)
	for t in TABS:
		var tn: String = t
		var b := UI.button(Loc.t("cmk_tab_" + tn), func(): set_tab(tn), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.add_theme_font_size_override("font_size", UI.fs(18))
		tabs.add_child(b)
		_tab_btns[tn] = b
	var pv := UI.primary(UI.button(Loc.t("cmk_tab_preview"), open_preview, Vector2(0, 56)))
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.clip_text = true
	pv.add_theme_font_size_override("font_size", UI.fs(18))
	tabs.add_child(pv)
	_tab_body = _scroll_box(right)
	_refresh_stage()
	set_tab(tab)


func go_panel(i: int) -> void:
	if i < 0 or i >= CM.panel_count(comic):
		return
	pi = i
	picking = -1
	_refresh_stage()
	set_tab(tab)


func set_tab(t: String) -> void:
	if mode != "edit" or _tab_body == null:
		return
	if t != tab:
		picking = -1
	tab = t
	for k: String in _tab_btns:
		var b: Button = _tab_btns[k]
		b.modulate = Color(1.0, 0.88, 0.45) if k == t else Color.WHITE
	for ch in _tab_body.get_children():
		_tab_body.remove_child(ch)
		ch.queue_free()
	_slot_btns = []
	_char_btns = {}
	match t:
		"scene":
			_build_scene_tab()
		"chars":
			_build_chars_tab()
		"words":
			_build_words_tab()
		_:
			_build_panel_tab()


## A picture button with a name on a dark strip (outlined text, readable on any picture).
func _thumb(tex_name: String, label: String, selected: bool, cb: Callable, h: float = 84.0) -> Button:
	var b := UI.button("", cb, Vector2(0, h))
	b.clip_contents = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tr := TextureRect.new()
	tr.texture = Fx.tex(tex_name)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 5.0
	tr.offset_top = 5.0
	tr.offset_right = -5.0
	tr.offset_bottom = -5.0
	b.add_child(tr)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.55)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_top = -24.0
	strip.offset_left = 5.0
	strip.offset_right = -5.0
	strip.offset_bottom = -5.0
	b.add_child(strip)
	var l := Label.new()
	l.name = "Name"
	l.text = ("[x] " if selected else "") + label
	l.add_theme_font_size_override("font_size", UI.fs(15))
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", UI.INK)
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -26.0
	l.offset_left = 7.0
	l.offset_right = -7.0
	l.offset_bottom = -4.0
	b.add_child(l)
	b.modulate = Color(1.0, 0.9, 0.55) if selected else Color.WHITE
	return b


func _grid(parent: Control, cols: int = 3) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	parent.add_child(g)
	return g


# ---- tab: scene ------------------------------------------------------------------------------------------------------

func _build_scene_tab() -> void:
	_tab_body.add_child(UI.label(Loc.t("cmk_scene_help"), 18, Color(UI.INK, 0.9)))
	var g := _grid(_tab_body)
	var cur := str(CM.panel(comic, pi).get("scene", ""))
	for s: Dictionary in CM.scenes(true):
		var id := str(s["id"])
		g.add_child(_thumb(id, Loc.pick(s["name"]), id == cur, func(): pick_scene(id)))
	_tab_body.add_child(UI.label(Loc.t("cmk_scene_more"), 16, Color(UI.INK, 0.8)))


func pick_scene(id: String) -> void:
	if CM.set_scene(comic, pi, id):
		_touch()
		_refresh_stage()
		set_tab("scene")


# ---- tab: people -------------------------------------------------------------------------------------------------------

func _slot_text(slot: int) -> String:
	var p := CM.panel(comic, pi)
	var k := CM.char_at_slot(p, slot)
	var t := Loc.t(CM.slot_name_key(slot))
	if k >= 0:
		t += ": " + _name_of(str(p["chars"][k]["id"]))
	return ("> " if slot == slot_sel else "") + t


func _build_chars_tab() -> void:
	_tab_body.add_child(UI.label(Loc.t("cmk_chars_help"), 18, Color(UI.INK, 0.9)))
	var g := _grid(_tab_body)
	for s in CM.SLOTS:
		var slot := s
		var b := UI.button(_slot_text(slot), func(): select_slot(slot), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(15))
		g.add_child(b)
		_slot_btns.append(b)
	var rm := UI.button(Loc.t("cmk_chars_remove"), remove_slot, Vector2(0, 56))
	_tab_body.add_child(rm)
	var cg := _grid(_tab_body)
	var p := CM.panel(comic, pi)
	for c: Dictionary in CM.chars():
		var id := str(c["id"])
		var b := _thumb(str(c["tex"]), Loc.pick(c["name"]), CM.char_index(p, id) >= 0, func(): pick_char(id), 96.0)
		cg.add_child(b)
		_char_btns[id] = b
	_tab_body.add_child(UI.label(Loc.t("cmk_chars_note"), 16, Color(UI.INK, 0.8)))


func select_slot(s: int) -> void:
	slot_sel = clampi(s, 0, CM.SLOTS - 1)
	_refresh_chars_tab()


func pick_char(id: String) -> void:
	var why := CM.put_char(comic, pi, slot_sel, id)
	if why == "full":
		say(Loc.t("cmk_err_full"))
		Sfx.play("bad")
		return
	if why != "":
		return
	_touch()
	_refresh_stage()
	_refresh_chars_tab()


func remove_slot() -> void:
	if CM.remove_char(comic, pi, slot_sel):
		_touch()
		_refresh_stage()
		_refresh_chars_tab()
	else:
		say(Loc.t("cmk_err_slot_empty"))


## Update the labels in place so the scrolled list does not jump back to the top.
func _refresh_chars_tab() -> void:
	var p := CM.panel(comic, pi)
	for s in _slot_btns.size():
		(_slot_btns[s] as Button).text = _slot_text(s)
	for id: String in _char_btns:
		var b: Button = _char_btns[id]
		var inside := CM.char_index(p, id) >= 0
		var l: Label = b.get_node("Name")
		l.text = ("[x] " if inside else "") + _name_of(id)
		b.modulate = Color(1.0, 0.9, 0.55) if inside else Color.WHITE


# ---- tab: words -----------------------------------------------------------------------------------------------------------

func _speaker_text(b: Dictionary) -> String:
	var who := str(b.get("who", ""))
	return Loc.t("cmk_speaker") % (_name_of(who) if who != "" else Loc.t("cmk_narrator"))


func _build_words_tab() -> void:
	if picking >= 0:
		_build_phrase_picker()
		return
	var p := CM.panel(comic, pi)
	_tab_body.add_child(UI.label(Loc.t("cmk_words_help"), 18, Color(UI.INK, 0.9)))
	var bs: Array = p["bubbles"]
	for j in bs.size():
		var jj := j
		var b: Dictionary = bs[j]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		if str(b.get("ph", "")) != "":
			var ph := CM.phrase(str(b["ph"]))
			var lb := UI.label(CM.bubble_text(b), 20, UI.INK)
			box.add_child(lb)
			box.add_child(UI.label(Loc.pick(ph.get("era", "")), 15, Color(UI.INK, 0.75)))
			var r2 := HBoxContainer.new()
			r2.add_theme_constant_override("separation", 6)
			box.add_child(r2)
			var o1 := UI.button(Loc.t("cmk_pick_other"), func(): open_picker(jj), Vector2(0, 56))
			o1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r2.add_child(o1)
			var o2 := UI.button(Loc.t("cmk_type_own"), func(): type_own(jj), Vector2(0, 56))
			o2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r2.add_child(o2)
		else:
			var le := LineEdit.new()
			le.max_length = CM.MAX_TEXT
			le.text = str(b.get("text", ""))
			le.placeholder_text = Loc.t("cmk_type_here")
			le.custom_minimum_size = Vector2(0, 56)
			le.add_theme_font_size_override("font_size", UI.fs(20))
			le.text_changed.connect(func(t: String): _on_text(jj, t, le))
			box.add_child(le)
			box.add_child(UI.label(Loc.t("cmk_type_limit") % CM.MAX_TEXT, 15, Color(UI.INK, 0.75)))
			var r3 := UI.button(Loc.t("cmk_pick_sample"), func(): open_picker(jj), Vector2(0, 56))
			box.add_child(r3)
		var r4 := HBoxContainer.new()
		r4.add_theme_constant_override("separation", 6)
		box.add_child(r4)
		var sp := UI.button(_speaker_text(b), func(): cycle_speaker(jj), Vector2(0, 56))
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r4.add_child(sp)
		r4.add_child(UI.button(Loc.t("cmk_delete"), func(): remove_bubble(jj), Vector2(110, 56)))
		_tab_body.add_child(UI.panel(box))
	if bs.size() < CM.MAX_BUBBLES:
		_tab_body.add_child(UI.button(Loc.t("cmk_add_bubble"), add_bubble, Vector2(0, 56)))


func add_bubble() -> void:
	if CM.add_bubble(comic, pi) >= 0:
		_touch()
		_refresh_stage()
		set_tab("words")


func remove_bubble(j: int) -> void:
	if CM.remove_bubble(comic, pi, j):
		_touch()
		_refresh_stage()
		set_tab("words")


func cycle_speaker(j: int) -> void:
	CM.cycle_speaker(comic, pi, j)
	_touch()
	_refresh_stage()
	set_tab("words")


func _on_text(j: int, t: String, le: LineEdit) -> void:
	var why := CM.set_bubble_text(comic, pi, j, t)
	if why == "unsafe":
		var prev := str(CM.panel(comic, pi)["bubbles"][j]["text"])
		le.text = prev
		le.caret_column = prev.length()
		say(Loc.t("cmk_err_unsafe"))
		Sfx.play("bad")
		return
	_touch()
	_refresh_stage()


func type_own(j: int) -> void:
	var b: Dictionary = CM.panel(comic, pi)["bubbles"][j]
	CM.set_bubble_text(comic, pi, j, CM.bubble_text(b))
	_touch()
	_refresh_stage()
	set_tab("words")


func open_picker(j: int) -> void:
	picking = j
	set_tab("words")


func pick_phrase(pid: String) -> void:
	if picking >= 0 and CM.set_bubble_phrase(comic, pi, picking, pid):
		_touch()
		_refresh_stage()
	picking = -1
	set_tab("words")


func _build_phrase_picker() -> void:
	var p := CM.panel(comic, pi)
	var ids: Array = []
	for ch: Dictionary in p["chars"]:
		ids.append(str(ch["id"]))
	_tab_body.add_child(UI.button("< " + Loc.t("cmk_picker_back"), func():
		picking = -1
		set_tab("words"), Vector2(0, 56)))
	_tab_body.add_child(UI.label(Loc.t("cmk_picker_head"), 20, UI.INDIGO))
	var shown_any := false
	for ph: Dictionary in CM.suggested(ids):
		var pid := str(ph["id"])
		var who: Array = ph.get("who", [])
		var mine := false
		for i in ids:
			if who.has(i):
				mine = true
		if not shown_any and mine:
			_tab_body.add_child(UI.label(Loc.t("cmk_picker_mine"), 18, UI.RED))
		shown_any = true
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		var b := UI.button(Loc.pick(ph), func(): pick_phrase(pid), Vector2(0, 56))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(b)
		box.add_child(UI.label(Loc.t("cmk_kind_" + str(ph.get("kind", "fact"))) + " · " + Loc.pick(ph.get("era", "")), 14, Color(UI.INK, 0.8)))
		_tab_body.add_child(box)
	_tab_body.add_child(UI.label(Loc.t("cmk_draft"), 14, Color(UI.INK, 0.65)))


# ---- tab: panel -----------------------------------------------------------------------------------------------------------

func _build_panel_tab() -> void:
	_tab_body.add_child(UI.label(Loc.t("cmk_title_label"), 18, UI.INDIGO))
	var le := LineEdit.new()
	le.max_length = CM.MAX_TITLE
	le.text = str(comic.get("title", ""))
	le.placeholder_text = Loc.t("cmk_title_here")
	le.custom_minimum_size = Vector2(0, 56)
	le.add_theme_font_size_override("font_size", UI.fs(20))
	le.text_changed.connect(func(t: String):
		if CM.set_title(comic, t):
			_touch()
		else:
			le.text = str(comic.get("title", ""))
			le.caret_column = le.text.length()
			say(Loc.t("cmk_err_unsafe")))
	_tab_body.add_child(le)
	var g := _grid(_tab_body, 2)
	var add_b := UI.button(Loc.t("cmk_panel_add"), add_panel, Vector2(0, 56))
	add_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(add_b)
	var del_b := UI.button(Loc.t("cmk_panel_del"), remove_panel, Vector2(0, 56))
	del_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(del_b)
	var e_b := UI.button(Loc.t("cmk_panel_earlier"), func(): move_panel(-1), Vector2(0, 56))
	e_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(e_b)
	var l_b := UI.button(Loc.t("cmk_panel_later"), func(): move_panel(1), Vector2(0, 56))
	l_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(l_b)
	_tab_body.add_child(UI.button(Loc.t("cmk_panel_clear"), clear_panel, Vector2(0, 56)))
	_tab_body.add_child(UI.label(Loc.t("cmk_autosave"), 16, Color(UI.INK, 0.8)))


func add_panel() -> void:
	if CM.add_panel(comic):
		pi = CM.panel_count(comic) - 1
		_touch()
		_refresh_stage()
		set_tab("panel")
	else:
		say(Loc.t("cmk_err_max_panels") % CM.MAX_PANELS)


func remove_panel() -> void:
	if CM.panel_count(comic) <= 1:
		say(Loc.t("cmk_err_min_panels"))
		return
	if not _arm("rmpanel", Loc.t("cmk_panel_del_confirm")):
		return
	CM.remove_panel(comic, pi)
	pi = clampi(pi, 0, CM.panel_count(comic) - 1)
	_touch()
	_refresh_stage()
	set_tab("panel")


func move_panel(dir: int) -> void:
	var j := CM.move_panel(comic, pi, dir)
	if j < 0:
		say(Loc.t("cmk_err_move"))
		return
	pi = j
	_touch()
	_refresh_stage()
	set_tab("panel")


func clear_panel() -> void:
	if not _arm("clear", Loc.t("cmk_panel_clear_confirm")):
		return
	var p := CM.panel(comic, pi)
	(p["chars"] as Array).clear()
	(p["bubbles"] as Array).clear()
	_touch()
	_refresh_stage()
	set_tab("panel")


# ---- preview, save, share ------------------------------------------------------------------------------------------------------

func open_preview() -> void:
	_touch()
	_clear()
	mode = "preview"
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var pw := clampf(size.x - 80.0 - 300.0, 240.0, 620.0)
	var sz := CM.export_size(CM.panel_count(comic))
	var sheet := Sheet.new()
	sheet.custom_minimum_size = Vector2(pw, pw * sz.y / sz.x)
	sc.add_child(sheet)
	sheet.set_ops(CM.ops(comic), Vector2(sz))
	var side := _scroll_box(row)
	side.get_parent().custom_minimum_size = Vector2(280, 0)
	side.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_END
	var g := _grid(side, 2)
	var bs: Array = [[Loc.t("cmk_back_edit"), back_to_edit], [Loc.t("cmk_save_pic"), do_save], [Loc.t("cmk_share"), do_share], [Loc.t("cmk_keep"), do_keep]]
	for e: Array in bs:
		var b := UI.button(str(e[0]), e[1], Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(18))
		g.add_child(b)
	side.add_child(UI.label(Loc.t("cmk_filter_note"), 16, Color(UI.INK, 0.85)))
	side.add_child(UI.label(Loc.t("cmk_draft"), 14, Color(UI.INK, 0.65)))


func back_to_edit() -> void:
	_show_edit()


## Web: a pack of pictures came (core/artpack.gd). The screen shows them by itself, the exported image is drawn anew.
func art_ready(_code: String) -> void:
	_img = null


func _ensure() -> bool:
	if _img == null or _img.is_empty():
		_img = CM.render(comic)
	return _img != null and not _img.is_empty()


func _save_native() -> String:
	var dirs: Array = []
	if str(args.get("out_dir", "")) != "":
		dirs = [str(args["out_dir"])]
	else:
		var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		if docs != "":
			dirs.append(docs.path_join("SuViet"))
		dirs.append("user://comics")
	for d in dirs:
		var p := CM.save_png(_img, str(d))
		if p != "":
			return ProjectSettings.globalize_path(p) if p.begins_with("user://") else p
	return ""


## Save the picture: a browser download on the web, else a file (Documents/SuViet, or the game's data folder).
## Returns the path or file name, "" on failure.
func do_save() -> String:
	if not _ensure():
		return ""
	if OS.has_feature("web"):
		if SC.web_download(_img, CM.FILE_NAME):
			say(Loc.t("cmk_downloaded") % CM.FILE_NAME)
			return CM.FILE_NAME
		say(Loc.t("cmk_save_fail"))
		return ""
	var p := _save_native()
	say((Loc.t("cmk_saved_to") % p) if p != "" else Loc.t("cmk_save_fail"))
	return p


## Share: the system share sheet with the picture when the browser can; else download + copy the link.
## Off the web: save the picture and copy the caption.
func do_share() -> String:
	if not _ensure():
		return ""
	var cap := CM.caption()
	if OS.has_feature("web"):
		if SC.web_share_file(_img, cap) == "file":
			say(Loc.t("cmk_shared"))
			return "shared"
		var ok := SC.web_download(_img, CM.FILE_NAME)
		SC.copy(SC.link())
		say(Loc.t("cmk_share_fallback") if ok else Loc.t("cmk_save_fail"))
		return "fallback" if ok else ""
	var p := _save_native()
	SC.copy(cap + " " + SC.link())
	say((Loc.t("cmk_share_saved") % p) if p != "" else Loc.t("cmk_save_fail"))
	return "saved" if p != "" else ""


func do_keep() -> String:
	var why := CM.keep(comic)
	match why:
		"":
			CM.save_draft(comic)
			say(Loc.t("cmk_kept"))
		"full":
			say(Loc.t("cmk_err_full_saved") % CM.MAX_SAVED)
		_:
			say(Loc.t("cmk_err_empty"))
	return why
