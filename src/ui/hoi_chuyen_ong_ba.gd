extends Control
## "Hoi chuyen ong ba" (interview an elder): the pupil picks an era, asks an elder six gentle, open questions (a Skip button on
## every one), ticks quick choices and may add a short note, then reads one sourced "what historians say" card per question.
## It is an interview with a real person, not a quiz: no score, no right or wrong. Output: a printable Family memory card
## (drawn with share_card_logic, saved / shared like the share card) and an era stamp.
## Logic: src/core/hoi_chuyen_ong_ba.gd. Data: src/data/hoi_chuyen_ong_ba.json. Strings: src/data/ui/hoi_chuyen_ong_ba.json (ohi_*).
## Draft, needs a teacher's review: docs/research/hoi_chuyen_ong_ba.md.
## Privacy: answers stay in memory unless the pupil turns saving on (Save key ohi_save), then they are kept on this device only
## (ohi_data). Stamps (era ids only) are ohi_stamps. No names, addresses or phone numbers are asked; a note that looks like
## one is refused. Static screen: no _process, no timer; layout is anchors and containers (nothing assumes a fixed canvas width).
## Args: back (default "explore"), era (open this era directly), no_lock (tests: no double-tap guard), out_dir (tests: PNG folder).

const Shell := preload("res://src/ui/game_shell.gd")
const OH := preload("res://src/core/hoi_chuyen_ong_ba.gd")
const SC := preload("res://src/core/share_card_logic.gd")
const PAL := preload("res://src/core/palette.gd")
const LOCK_MS := 500
const MIN_FONT := 20

var args: Dictionary = {}
var _body: VBoxContainer
static var _states: Dictionary = {}     ## era id -> state (kept while the screen is open)
var _era := ""
var _pi := 0
var _lock_until := 0
var _note: TextEdit = null
var _warn: Label = null
var _count: Label = null
var _pick_btns: Array = []
var _img: Image = null
var _status: Label = null


func _ready() -> void:
	var content := Shell.open(self, Loc.t("ohi_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("ohi_intro"), Loc.t("ohi_ask_first")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	if OH.eras().is_empty():
		_body.add_child(_lbl(Loc.t("ohi_empty"), 24, UI.RED))
		return
	var want := str(args.get("era", ""))
	if OH.era_ids().has(want):
		start_era(want)
	else:
		show_home()


## Static: nothing moves. Only a focused note box (blinking caret) counts as busy.
func platform_idle() -> bool:
	return _note == null or not is_instance_valid(_note) or not _note.has_focus()


func _locked() -> bool:
	return not bool(args.get("no_lock", false)) and Time.get_ticks_msec() < _lock_until


func _arm_lock() -> void:
	_lock_until = Time.get_ticks_msec() + LOCK_MS


func _clear() -> void:
	_arm_lock()
	_note = null
	_warn = null
	_count = null
	_pick_btns = []
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Every label is at least 20 px: on a phone the canvas is scaled down to about 0.54, so smaller text is unreadable.
func _lbl(text: String, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return UI.label(text, maxi(size, MIN_FONT), col, align)


func _bi(vb: Control, d: Variant, size: int, col: Color) -> void:
	vb.add_child(_lbl(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(_lbl(o, maxi(size - 3, MIN_FONT), UI.INK_SOFT))


# ---- saving ---------------------------------------------------------------------------------------------

func save_on() -> bool:
	return bool(Save.get_v("ohi_save", false))


func stamps() -> Array:
	var s: Variant = Save.get_v("ohi_stamps", [])
	return (s as Array) if s is Array else []


func _state(era_id: String) -> Dictionary:
	if not _states.has(era_id):
		_states[era_id] = OH.restore(Save.get_v("ohi_data", {}), era_id) if save_on() else OH.new_state(era_id)
	return _states[era_id]


func _persist() -> void:
	if not save_on() or _era == "":
		return
	Save.set_v("ohi_data", OH.merged(Save.get_v("ohi_data", {}), _state(_era)))
	Save.save()


## Leaving by the page's Back button or closing the app must not lose the current ticks and note.
func _exit_tree() -> void:
	_persist()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_persist()


func toggle_saving() -> void:
	if _locked():
		return
	Save.set_v("ohi_save", not save_on())
	Save.save()
	show_home()


func _save_note() -> String:
	if save_on():
		return Loc.t("ohi_save_on_note")
	var d: Variant = Save.get_v("ohi_data", {})
	return Loc.t("ohi_save_off_old") if d is Dictionary and not (d as Dictionary).is_empty() else Loc.t("ohi_save_off_note")


var _del_armed := false
var _del_armed_keep := false


func delete_saved() -> void:
	if _locked():
		return
	if not _del_armed:
		_del_armed = true
		_del_armed_keep = true
		show_home()
		return
	_del_armed = false
	Save.set_v("ohi_data", {})
	_states = {}
	Save.save()
	show_home()


# ---- home -----------------------------------------------------------------------------------------------

func show_home() -> void:
	if not _del_armed_keep:
		_del_armed = false
	_del_armed_keep = false
	_clear()
	_era = ""
	var vb := _scroll()
	vb.add_child(_lbl(Loc.t("ohi_intro"), 22, UI.INK))
	vb.add_child(_lbl(Loc.t("ohi_distinct"), 19, UI.INDIGO))
	vb.add_child(UI.panel(_lbl(Loc.t("ohi_ask_first"), 20, UI.RED)))
	vb.add_child(_lbl(Loc.t("ohi_pick_era"), 24, UI.RED))
	var first: Button = null
	var got: Array = stamps()
	for e in OH.eras():
		var id := str(e["id"])
		var mark := ("  " + Loc.t("ohi_stamp_mark")) if got.has(id) else ""
		var b := _btn(Loc.pick(e["title"]) + mark, func(): start_era(id), 64)
		if first == null:
			first = b
		vb.add_child(b)
		vb.add_child(_lbl(Loc.pick(e["blurb"]), 18, UI.INK_SOFT))
	vb.add_child(_lbl(Loc.t("ohi_stamps_line") % [got.size(), OH.eras().size()], 19, UI.GOLD_TEXT))
	vb.add_child(UI.selected(_btn(("[x] " if save_on() else "[ ] ") + Loc.t("ohi_save_toggle"), toggle_saving, 56), save_on()))
	vb.add_child(_lbl(_save_note(), 20, UI.INK_SOFT))
	var d: Variant = Save.get_v("ohi_data", {})
	if d is Dictionary and not (d as Dictionary).is_empty():
		if _del_armed:
			vb.add_child(_lbl(Loc.t("ohi_delete_sure"), 20, UI.RED))
		vb.add_child(_btn(Loc.t("ohi_delete_yes") if _del_armed else Loc.t("ohi_delete"), delete_saved, 56))
	vb.add_child(_lbl(Loc.t("ohi_draft"), 17, UI.INK_SOFT))
	_focus.call_deferred(first)


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


# ---- interview ------------------------------------------------------------------------------------------

func start_era(era_id: String) -> void:
	if _locked():
		return
	if OH.era(era_id).is_empty():
		return
	_era = era_id
	_pi = 0
	show_prompt()


func _prompt() -> Dictionary:
	return OH.prompts(_era)[_pi]


func show_prompt() -> void:
	_clear()
	var p := _prompt()
	var pid := str(p["id"])
	var vb := _scroll()
	vb.add_child(_lbl(Loc.pick(OH.era(_era)["title"]), 20, UI.INDIGO))
	vb.add_child(_lbl(Loc.t("ohi_q_num") % [_pi + 1, OH.prompts(_era).size()] + "  -  " + Loc.pick(p["theme"]), 22, UI.GOLD_TEXT))
	_bi(vb, p["q"], 26, UI.INK)
	vb.add_child(_lbl(Loc.t("ohi_pick_hint"), 18, UI.INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	var st := _state(_era)
	var ticked: Array = OH.answer(st, pid)["c"]
	var first: Button = null
	for i in (p["choices"] as Array).size():
		var idx: int = i
		var b := _btn(_choice_text(p, idx, ticked.has(idx)), func(): pick(pid, idx), 60)
		UI.selected(b, ticked.has(idx))
		_pick_btns.append(b)
		grid.add_child(b)
		if first == null:
			first = b
	_note = TextEdit.new()
	_note.tab_input_mode = false
	_note.placeholder_text = Loc.t("ohi_note_ph")
	_note.custom_minimum_size = Vector2(0, 84)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note.scroll_fit_content_height = true   # the box grows, so a touch drag over it scrolls the page
	_note.text = str(OH.answer(st, pid)["t"])
	_note.text_changed.connect(func(): _on_note(pid))
	vb.add_child(_note)
	_count = _lbl(Loc.t("ohi_note_count") % [_note.text.length(), OH.NOTE_MAX], 20, UI.INK_SOFT)
	vb.add_child(_count)
	_warn = _lbl(Loc.t("ohi_note_private"), 18, PAL.text_color("bad"))
	_warn.visible = false
	vb.add_child(_warn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	var skip_b := _btn(Loc.t("ohi_skip"), skip_prompt, 60)
	row.add_child(skip_b)
	var next_b := UI.primary(_btn(Loc.t("ohi_next_fact"), done_prompt, 60))
	row.add_child(next_b)
	if _pi > 0:
		vb.add_child(_btn(Loc.t("ohi_prev"), previous_prompt, 56))
	vb.add_child(_btn(Loc.t("ohi_to_home"), _leave, 56))
	_focus.call_deferred(first)


func _choice_text(p: Dictionary, idx: int, on: bool) -> String:
	return ("[x] " if on else "[ ] ") + Loc.pick(p["choices"][idx])


func pick(pid: String, idx: int) -> void:
	if _locked():
		return
	var st := _state(_era)
	OH.toggle_choice(st, pid, idx)
	var ticked: Array = OH.answer(st, pid)["c"]
	for i in _pick_btns.size():
		if is_instance_valid(_pick_btns[i]):
			(_pick_btns[i] as Button).text = _choice_text(_prompt(), i, ticked.has(i))
			UI.selected(_pick_btns[i], ticked.has(i))
	_persist()


func _on_note(pid: String) -> void:
	if _note == null:
		return
	if _note.text.length() > OH.NOTE_MAX:   # hard cap, so what is on screen is what is kept
		_note.text = _note.text.substr(0, OH.NOTE_MAX)
		_note.set_caret_line(_note.get_line_count() - 1)
		_note.set_caret_column(_note.get_line(_note.get_line_count() - 1).length())
	if _count != null:
		_count.text = Loc.t("ohi_note_count") % [_note.text.length(), OH.NOTE_MAX]
	var ok := OH.set_note(_state(_era), pid, _note.text)
	if _warn != null:
		_warn.visible = not ok


func previous_prompt() -> void:
	if _locked() or _pi <= 0:
		return
	_persist()
	_pi -= 1
	show_prompt()


## Skip is always possible and never needs an answer.
func skip_prompt() -> void:
	if _locked():
		return
	OH.skip(_state(_era), str(_prompt()["id"]))
	_to_fact()


func done_prompt() -> void:
	if _locked():
		return
	if _note != null and OH.looks_private(OH.clean_note(_note.text)):
		if _warn != null:
			_warn.visible = true
		return   # the note is not stored while it looks private: the pupil removes it first
	_to_fact()


func _leave() -> void:
	if _locked():
		return
	_persist()
	show_home()


func _to_fact() -> void:
	_persist()
	show_fact()


# ---- what historians say ----------------------------------------------------------------------------------

func show_fact(teach: bool = false) -> void:
	_clear()
	var p := _prompt()
	var pid := str(p["id"])
	var fact: Dictionary = p["fact"]
	var st := _state(_era)
	var vb := _scroll()
	vb.add_child(_lbl(Loc.t("ohi_q_num") % [_pi + 1, OH.prompts(_era).size()] + "  -  " + Loc.pick(p["theme"]), 20, UI.GOLD_TEXT))
	vb.add_child(_lbl(Loc.t("ohi_hist_h"), 26, UI.RED))
	var lbl := str(fact["label"])
	var lcol: Color = {"true": PAL.text_color("ok"), "disputed": PAL.text_color("warn"), "unverified": UI.INDIGO}.get(lbl, UI.INDIGO)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(_lbl(Loc.t("ohi_lbl_" + lbl), 21, lcol))
	_bi(box, fact["text"], 22, UI.INK)
	box.add_child(_lbl(Loc.t("ohi_source") % str(fact.get("source_name", "")), 20, UI.INK_SOFT))
	if bool(fact.get("check", false)):
		box.add_child(_lbl(Loc.t("ohi_check"), 20, UI.RED))
	var det := _lbl(str(fact["source"]), 20, UI.INK_SOFT)
	det.visible = false
	det.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # long URLs wrap anywhere
	var det_b := _btn(Loc.t("ohi_teacher_details"), func(): det.visible = not det.visible, 56)
	box.add_child(det_b)
	box.add_child(det)
	vb.add_child(UI.panel(box))
	vb.add_child(_lbl(Loc.t("ohi_neutral"), 17, UI.INK_SOFT))
	var cmp_q := Loc.t("ohi_cmp_q_self") if _era == "mine" else Loc.t("ohi_cmp_q")
	vb.add_child(_lbl(cmp_q, 23, UI.INDIGO))
	var cur := str(OH.answer(st, pid)["cmp"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var first: Button = null
	for v in OH.COMPARE:
		var vv: String = v
		var b := _btn(("[x] " if cur == vv else "[ ] ") + Loc.t("ohi_cmp_" + vv), func(): compare(vv), 60)
		row.add_child(UI.selected(b, cur == vv))
		if first == null:
			first = b
	if cur != "":
		vb.add_child(_lbl(Loc.t("ohi_mem_" + cur), 21, UI.INK))
		var mb := VBoxContainer.new()
		mb.add_theme_constant_override("separation", 6)
		mb.add_child(_lbl(Loc.t("ohi_mem_h"), 22, UI.RED))
		mb.add_child(_lbl(Loc.t("ohi_mem_strength"), 19, UI.INK))
		mb.add_child(_lbl(Loc.t("ohi_mem_limit"), 19, UI.INK))
		vb.add_child(UI.panel(mb))
		var lr := HBoxContainer.new()
		lr.add_theme_constant_override("separation", 8)
		vb.add_child(lr)
		lr.add_child(_btn(Loc.t("ohi_link_types"), func(): _goto("source_types_lab"), 56))
		lr.add_child(_btn(Loc.t("ohi_link_ask"), func(): _goto("ask_the_source"), 56))
	var last := _pi + 1 >= OH.prompts(_era).size()
	var nb := UI.primary(_btn(Loc.t("ohi_finish") if last else Loc.t("ohi_next"), next_prompt, 60))
	vb.add_child(nb)
	_focus.call_deferred(nb if teach else first)


func _goto(route: String) -> void:
	if _locked():
		return
	_persist()
	Fx.goto(route, {"back": "hoi_chuyen_ong_ba"})


func compare(v: String) -> void:
	if _locked():
		return
	OH.set_compare(_state(_era), str(_prompt()["id"]), v)
	_persist()
	show_fact(true)


func next_prompt() -> void:
	if _locked():
		return
	if _pi + 1 >= OH.prompts(_era).size():
		show_done()
	else:
		_pi += 1
		show_prompt()


# ---- finish: stamp and Family memory card ------------------------------------------------------------------

func _award_stamp() -> bool:
	var st := _state(_era)
	if not OH.earns_stamp(st):
		return false
	var got := stamps().duplicate()
	if not got.has(_era):
		got.append(_era)
		Save.set_v("ohi_stamps", got)
		Save.save()
	return true


func show_done() -> void:
	_clear()
	var st := _state(_era)
	var stamped := _award_stamp()
	_persist()
	var vb := _scroll()
	vb.add_child(_lbl(Loc.t("ohi_done_h"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_lbl(Loc.t("ohi_done_sum") % [OH.answered_count(st), OH.skipped_count(st)], 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if stamped:
		vb.add_child(_lbl(Loc.t("ohi_stamp_got") % Loc.pick(OH.era(_era)["title"]), 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(_lbl(Loc.t("ohi_stamp_none"), 19, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_lbl(Loc.t("ohi_thanks"), 20, UI.INDIGO))
	var mk := UI.primary(_btn(Loc.t("ohi_make_card"), make_card, 64))
	vb.add_child(mk)
	vb.add_child(_btn(Loc.t("ohi_again"), func(): _leave(), 56))
	_focus.call_deferred(mk)


## Draw the Family memory card (CPU, once) and show it with Save / Share.
func make_card() -> void:
	if _locked():
		return
	var st := _state(_era)
	_img = SC.render(OH.card_ops(OH.summary(st)))
	_clear()
	var vb := _scroll()
	var view := TextureRect.new()
	view.custom_minimum_size = Vector2(0, 300)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _img != null and not _img.is_empty():
		var small := _img.duplicate() as Image
		small.resize(SC.W / 2, SC.H / 2, Image.INTERPOLATE_BILINEAR)
		view.texture = ImageTexture.create_from_image(small)
	vb.add_child(view)
	_status = _lbl(Loc.t("ohi_card_ready") if view.texture != null else Loc.t("ohi_save_fail"), 18, UI.INDIGO)
	vb.add_child(_status)
	vb.add_child(_lbl(Loc.t("ohi_card_local"), 17, UI.INK_SOFT))
	var save_b := UI.primary(_btn(Loc.t("ohi_card_save"), do_save, 60))
	vb.add_child(save_b)
	vb.add_child(_btn(Loc.t("ohi_card_share"), do_share, 60))
	vb.add_child(_btn(Loc.t("ohi_privacy_link"), func(): _goto_priv(), 56))
	vb.add_child(_btn(Loc.t("ohi_again"), func(): _leave(), 56))
	_focus.call_deferred(save_b)


func _goto_priv() -> void:
	if _locked():
		return
	Fx.goto("privacy_page", {"back": "hoi_chuyen_ong_ba"})


func _save_native() -> String:
	var dirs: Array = []
	if str(args.get("out_dir", "")) != "":
		dirs = [str(args["out_dir"])]
	else:
		var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		if docs != "":
			dirs.append(docs.path_join("SuViet"))
		dirs.append("user://share_cards")
	for d in dirs:
		var p := SC.save_png(_img, str(d), "su-viet-the-ky-uc.png")
		if p != "":
			return ProjectSettings.globalize_path(p) if p.begins_with("user://") else p
	return ""


func do_save() -> String:
	if _locked():
		return ""
	_arm_lock()
	if _img == null or _img.is_empty():
		return ""
	if OS.has_feature("web"):
		if SC.web_download(_img, "su-viet-the-ky-uc.png"):
			_status.text = Loc.t("ohi_downloaded")
			return "su-viet-the-ky-uc.png"
		_status.text = Loc.t("ohi_save_fail")
		return ""
	var p := _save_native()
	_status.text = (Loc.t("ohi_saved") % p) if p != "" else Loc.t("ohi_save_fail")
	return p


func do_share() -> String:
	if _locked():
		return ""
	_arm_lock()
	if _img == null or _img.is_empty():
		return ""
	var cap := Loc.t("ohi_card_title") + " - " + Loc.t("sc_game")
	if OS.has_feature("web"):
		if SC.web_share_file(_img, cap) == "file":
			_status.text = Loc.t("ohi_shared")
			return "shared"
		var ok := SC.web_download(_img, "su-viet-the-ky-uc.png")
		SC.copy(SC.link())
		_status.text = (Loc.t("ohi_share_fallback") + " " + Loc.t("ohi_clip_note")) if ok else Loc.t("ohi_save_fail")
		return "fallback" if ok else ""
	var p := _save_native()
	SC.copy(cap + " " + SC.link())
	_status.text = ((Loc.t("ohi_saved") % p) + " " + Loc.t("ohi_clip_note")) if p != "" else Loc.t("ohi_save_fail")
	return "saved" if p != "" else ""


## True when every visible button is at least 56 px tall.
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true
