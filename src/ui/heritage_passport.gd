extends Control
## "Ho chieu di san": a passport for real family visits to the 40 heritage sites. Tick "Em da den" to earn a stamp
## (self-reported: no location, camera or network), answer two on-site questions and keep a short note.
## Logic: src/core/heritage_passport.gd. Data: src/data/heritage_passport.json (+ read-only heritage.json).
## Static screens, nothing redrawn per frame. Everything stays on the device.
## Progress (Save): hp_visited {site id: true}, hp_notes {site id: text <= HP.NOTE_MAX}, hp_prov (province filter id).
## Args: back (scene to return to, default "explore"), id (open that site), prov (province filter id).

const HP := preload("res://src/core/heritage_passport.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _back := "explore"
var _prov := ""
var _shown: Dictionary = {}     # question index -> true when its answer is revealed
var _cur := ""
var _edit: LineEdit
var _saved_lbl: Label


## A round ink stamp. Drawn once (and again only when `on` changes).
class StampMark extends Control:
	var on := false
	var word := ""

	func _init() -> void:
		custom_minimum_size = Vector2(150, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_on(v: bool) -> void:
		if v != on:
			on = v
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 6.0
		var col := Color("#9b2d20") if on else Color(0.35, 0.3, 0.25, 0.4)
		draw_arc(c, r, 0.0, TAU, 48, col, 4.0, true)
		draw_arc(c, r - 9.0, 0.0, TAU, 48, col, 2.0, true)
		if on:
			var f := get_theme_default_font()
			var fs := 20
			var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(c.x - w / 2.0, c.y + 7.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		else:
			draw_line(c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.4, 0), col, 3.0)


func _ready() -> void:
	_back = str(args.get("back", "explore"))
	_body = Shell.open(self, Loc.t("hp_title"), _back, {"help": Shell.steps([Loc.t("hp_intro"), Loc.t("hp_privacy")])})
	if HP.count() == 0:
		_body.add_child(UI.label(Loc.t("hp_empty"), 24, UI.RED))
		return
	_count_stamps()
	var p := str(args.get("prov", Save.get_v("hp_prov", "")))
	_prov = p if p == "" or not HP.province(p).is_empty() else ""
	if args.has("id") and HP.has_site(str(args["id"])):
		show_site(str(args["id"]))
	else:
		show_home()


func _exit_tree() -> void:
	_commit_note()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	_edit = null
	_saved_lbl = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var sheet := UI.panel(vb)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(sheet)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


# ---- progress (a damaged save value never crashes) -----------------------------------------------

func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func stamp_count() -> int:
	return HP.stamp_count(Save.get_v("hp_visited", {}))


## The number of stamps in the header.
func _count_stamps() -> void:
	Shell.stat(_body, "stamps", "star", 40).text = "%d / %d" % [stamp_count(), HP.count()]


func is_visited(id: String) -> bool:
	return _map("hp_visited").get(id, false) == true


func set_visited(id: String, on: bool) -> void:
	if not HP.has_site(id):
		return
	var m := _map("hp_visited")
	if on:
		m[id] = true
	else:
		m.erase(id)
	Save.set_v("hp_visited", m)
	Save.save()


func note_of(id: String) -> String:
	return HP.clean_note(_map("hp_notes").get(id, ""))


func set_note(id: String, text: String) -> void:
	if not HP.has_site(id):
		return
	var m := _map("hp_notes")
	var t := HP.clean_note(text)
	if t == "":
		m.erase(id)
	else:
		m[id] = t
	Save.set_v("hp_notes", m)


func _commit_note() -> void:
	if _cur != "" and is_instance_valid(_edit):
		set_note(_cur, _edit.text)
		Save.save()


func _name_of(id: String) -> String:
	return Loc.pick(HP.site(id).get("name", {}))


func _prov_name(id: String) -> String:
	if id == "":
		return Loc.t("hp_filter_all")
	return Loc.pick(HP.province(id).get("name", {}))


# ---- passport grid --------------------------------------------------------------------------------

func show_home() -> void:
	_commit_note()
	_cur = ""
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("hp_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("hp_privacy"), 18, UI.INK_SOFT))
	var total := HP.count()
	var got := stamp_count()
	vb.add_child(UI.label(Loc.t("hp_progress") % [got, total], 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hp_badge_line") % Loc.t("hp_badge_%d" % HP.badge_level(got, total)), 20, UI.GOLD_TEXT))
	var sites := HP.sites_in(_prov)
	var fb := _btn(Loc.t("hp_filter") % [_prov_name(_prov), sites.size()], func(): _next_province(), 60)
	vb.add_child(fb)
	vb.add_child(UI.label(Loc.t("hp_filter_hint"), 16, UI.INK_SOFT))
	if sites.is_empty():
		vb.add_child(UI.label(Loc.t("hp_no_sites"), 21, UI.RED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	var visited := _map("hp_visited")
	for id in sites:
		var sid: String = id
		var mark := Loc.t("hp_stamped") if visited.get(sid, false) == true else Loc.t("hp_unstamped")
		var b := _btn("%s\n%s" % [_name_of(sid), mark], func(): show_site(sid), 72)
		if visited.get(sid, false) == true:
			UI.tone(b, "gold")
		grid.add_child(b)
	vb.add_child(UI.label(Loc.t("hp_note"), 17, UI.INK_SOFT))
	_focus.call_deferred(fb)


func _next_province() -> void:
	_prov = HP.cycle_province(_prov, 1)
	Save.set_v("hp_prov", _prov)
	show_home()


# ---- one site -------------------------------------------------------------------------------------

func show_site(id: String) -> void:
	_commit_note()
	var h := HP.site(id)
	var x := HP.extra(id)
	if h.is_empty() or x.is_empty():
		show_home()
		return
	_cur = id
	_shown = {}
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(_name_of(id), 32, UI.RED))
	vb.add_child(UI.label(Loc.t("hp_where") % Loc.pick(h.get("where", {})), 19, UI.INDIGO))
	var pn: Array[String] = []
	for p in x.get("provinces", []):
		pn.append(_prov_name(str(p)))
	vb.add_child(UI.label(Loc.t("hp_provinces") % ", ".join(PackedStringArray(pn)), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("hp_era") % Loc.pick(h.get("era_text", {})), 18, UI.INK_SOFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	var stamp := StampMark.new()
	stamp.word = Loc.t("hp_stamp_word")
	stamp.set_on(is_visited(id))
	row.add_child(stamp)
	var rc := VBoxContainer.new()
	rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rc.add_theme_constant_override("separation", 8)
	row.add_child(rc)
	var status := UI.label(Loc.t("hp_status_yes") if is_visited(id) else Loc.t("hp_status_no"), 20, UI.GREEN if is_visited(id) else UI.INK)
	rc.add_child(status)
	var vref: Array = [null]  # the lambda captures the array, so it sees the button once it exists
	var vbtn := _btn(Loc.t("hp_unvisit_btn") if is_visited(id) else Loc.t("hp_visit_btn"), func(): _toggle_visit(id, stamp, status, vref[0]), 64)
	vref[0] = vbtn
	_visit_btn = vbtn
	if not is_visited(id):
		UI.primary(vbtn)
	rc.add_child(vbtn)
	vb.add_child(UI.label(Loc.t("hp_what_h"), 22, UI.INDIGO))
	_bi(vb, h.get("what", {}), 20, UI.INK)
	vb.add_child(UI.label(Loc.t("hp_know_h"), 22, UI.INDIGO))
	_bi(vb, x.get("know", {}), 20, UI.INK)
	vb.add_child(UI.label(Loc.t("hp_know_hours"), 17, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("hp_q_h"), 24, UI.RED))
	vb.add_child(UI.label(Loc.t("hp_q_tip"), 17, UI.INK_SOFT))
	var qs: Array = x.get("questions", [])
	for i in qs.size():
		_question_block(vb, i, qs[i])
	vb.add_child(UI.label(Loc.t("hp_note_h"), 24, UI.RED))
	_edit = LineEdit.new()
	_edit.max_length = HP.NOTE_MAX
	_edit.placeholder_text = Loc.t("hp_note_ph")
	_edit.custom_minimum_size = Vector2(0, 66)
	_edit.add_theme_font_size_override("font_size", 26)
	_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_edit.text = note_of(id)
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.text_submitted.connect(func(_t: String): _save_note())
	vb.add_child(_edit)
	vb.add_child(UI.label(Loc.t("hp_note_limit") % HP.NOTE_MAX, 16, UI.INK_SOFT))
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 12)
	vb.add_child(nrow)
	nrow.add_child(_btn(Loc.t("hp_note_save"), func(): _save_note(), 60))
	_saved_lbl = UI.label("", 18, UI.GREEN)
	nrow.add_child(_saved_lbl)
	vb.add_child(_btn(Loc.t("hp_map_btn"), func(): _commit_note(); Fx.goto("heritage", {"site": id, "back": "heritage_passport"}), 60))
	vb.add_child(UI.label(Loc.t("hp_sources") % "; ".join(PackedStringArray(x.get("sources", []))), 14, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("hp_note"), 16, UI.INK_SOFT))
	var ids := HP.sites_in(_prov)
	if not ids.has(id):
		ids = HP.ids()
	var k := ids.find(id)
	var n := ids.size()
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	var pid: String = ids[(k - 1 + n) % n]
	var nid: String = ids[(k + 1) % n]
	nav.add_child(_btn(Loc.t("hp_prev"), func(): show_site(pid)))
	nav.add_child(_btn(Loc.t("hp_next"), func(): show_site(nid)))
	var back := _btn(Loc.t("hp_to_list"), func(): show_home())
	vb.add_child(back)
	_focus.call_deferred(vbtn)


func _question_block(vb: VBoxContainer, i: int, q: Dictionary) -> void:
	vb.add_child(UI.label(Loc.t("hp_q_n") % (i + 1), 20, UI.GOLD_TEXT))
	_bi(vb, q.get("q", {}), 21, UI.INK)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	vb.add_child(holder)
	_fill_answer(holder, i, q)


func _fill_answer(holder: VBoxContainer, i: int, q: Dictionary) -> void:
	for ch in holder.get_children():
		holder.remove_child(ch)
		ch.queue_free()
	var open: bool = _shown.get(i, false)
	var b: Button
	b = _btn(Loc.t("hp_a_hide") if open else Loc.t("hp_a_show"), func(): _shown[i] = not _shown.get(i, false); _fill_answer(holder, i, q), 56)
	holder.add_child(b)
	if open:
		holder.add_child(UI.label(Loc.t("hp_a_label") % Loc.pick(q.get("a", {})), 20, UI.GREEN))
		if Loc.bilingual:
			var o := Loc.pick(q.get("a", {}), Loc.other())
			if o != "" and o != Loc.pick(q.get("a", {})):
				holder.add_child(UI.label(o, 17, UI.INK_SOFT))


var _visit_btn: Button = null


func _toggle_visit(id: String, stamp: StampMark, status: Label, btn: Button) -> void:
	var on := not is_visited(id)
	set_visited(id, on)
	_count_stamps()
	stamp.set_on(on)
	status.text = Loc.t("hp_status_yes") if on else Loc.t("hp_status_no")
	status.add_theme_color_override("font_color", UI.GREEN if on else UI.INK)
	btn.text = Loc.t("hp_unvisit_btn") if on else Loc.t("hp_visit_btn")
	if on:
		Sfx.play("win")
		Shell.bump(Shell.stat(_body, "stamps"))


func _save_note() -> void:
	if _cur == "" or not is_instance_valid(_edit):
		return
	set_note(_cur, _edit.text)
	Save.save()
	if is_instance_valid(_saved_lbl):
		_saved_lbl.text = Loc.t("hp_note_saved")
