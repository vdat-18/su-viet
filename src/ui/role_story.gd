extends Control
## "Nhap vai: mot ngay xua" (role story): choose-your-path tales of ordinary people (student, boat rower, courier, bronze caster).
## Static screen: no _process, no timers. Home = story list + diary (endings found). Play = one passage, 2-3 big choice buttons,
## four small stats (food / knowledge / friendship / courage), one "Back one step" and, when the system has a voice, "Read aloud".
## Progress is saved after every step (rs_run), so the story continues after quitting. Endings carry a "Historical fact" (AI draft).
## Logic: src/core/role_story_logic.gd. Data: src/data/role_story.json. Strings: src/data/ui/role_story.json (rs_*).
## Save keys: rs_endings {story_id: [end ids]}, rs_run {story, node, stats, prev, steps} ({} when none).
## Args: back (scene to return to, default "explore"), story (story id: start it at once), resume (bool: continue the saved run).

const RS := preload("res://src/core/role_story_logic.gd")

var args: Dictionary = {}
var run: Dictionary = {}
var _body: VBoxContainer
var _last_fx := ""
var _new_end := false
var _first_choice: Button


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("rs_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if RS.count() == 0:
		_body.add_child(UI.label(Loc.t("rs_empty"), 26, UI.RED))
		return
	if args.has("story"):
		var i := RS.index_of(str(args["story"]))
		if i >= 0:
			start_story(i)
			return
	if bool(args.get("resume", false)) and resume():
		return
	_show_home()


func _exit_tree() -> void:
	_hush()


func _clear() -> void:
	_first_choice = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


# ---- save -----------------------------------------------------------------------------------------

func _endings() -> Variant:
	return Save.get_v("rs_endings", {})


func saved_run() -> Dictionary:
	return RS.unpack(Save.get_v("rs_run", {}))


func _store() -> void:
	if run.is_empty() or RS.finished(run):
		Save.set_v("rs_run", {})
	else:
		Save.set_v("rs_run", RS.pack(run))


# ---- home -----------------------------------------------------------------------------------------

func _show_home() -> void:
	_hush()
	_clear()
	run = {}
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("rs_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("rs_diary") % [RS.found_total(_endings()), RS.total_ends()], 24, UI.INDIGO))
	var first: Button = null
	var sv := saved_run()
	if not sv.is_empty():
		var nm := Loc.pick(RS.story(int(sv["story"]))["name"])
		var cb := UI.primary(UI.button(Loc.t("rs_continue") % nm, func(): resume(), Vector2(0, 64)))
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(cb)
		first = cb
	for i in RS.count():
		var st := RS.story(i)
		var sid := str(st["id"])
		var txt := Loc.t("rs_story_line") % [Loc.pick(st["name"]), Loc.t("rs_era_" + sid), RS.found_in(_endings(), i), RS.end_ids(i).size()]
		var b := UI.button(txt, func(): start_story(i), Vector2(0, 76))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		if first == null:
			first = b
	vb.add_child(UI.label(Loc.t("rs_fiction"), 18, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("rs_draft"), 15, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play -----------------------------------------------------------------------------------------

## Start story i from its first passage (a saved run of any story is replaced).
func start_story(i: int) -> void:
	if i < 0 or i >= RS.count():
		_show_home()
		return
	run = RS.new_run(i)
	_last_fx = ""
	_new_end = false
	_store()
	_show_passage()


## Continue the saved run. False when there is none.
func resume() -> bool:
	var r := saved_run()
	if r.is_empty():
		return false
	run = r
	_last_fx = ""
	_new_end = false
	_show_passage()
	return true


func pick(ci: int) -> bool:
	if run.is_empty() or not RS.available(run, ci):
		return false
	var before: Dictionary = (run["stats"] as Dictionary).duplicate()
	if not RS.choose(run, ci):
		return false
	_last_fx = _fx_text(before, run["stats"])
	Sfx.play("click")
	if RS.finished(run):
		_finish()
	else:
		_store()
		_show_passage()
	return true


func step_back() -> bool:
	if run.is_empty() or not RS.back(run):
		return false
	_last_fx = ""
	_new_end = false
	_store()
	_show_passage()
	return true


func _stat_name(k: String) -> String:
	return Loc.t("rs_stat_" + k)


func _fx_text(before: Dictionary, after: Dictionary) -> String:
	var parts: Array = []
	for k in RS.STATS:
		var d := int(after[k]) - int(before[k])
		if d > 0:
			parts.append("+%d %s" % [d, _stat_name(k)])
		elif d < 0:
			parts.append("%d %s" % [d, _stat_name(k)])
	return ", ".join(parts)


func _stats_row() -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	for k in RS.STATS:
		var l := UI.label(Loc.t("rs_stat_fmt") % [_stat_name(k), int(run["stats"][k]), RS.STAT_MAX], 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
		hb.add_child(l)
	return hb


func _show_passage() -> void:
	_hush()
	_clear()
	if RS.finished(run):
		_show_end()
		return
	_body.add_child(_stats_row())
	var vb := _scroll()
	var n := RS.current(run)
	if _last_fx != "":
		vb.add_child(UI.label(Loc.t("rs_fx_line") % _last_fx, 18, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.pick(n["text"]), 26, UI.INK))
	var cs: Array = n.get("choices", [])
	for ci in cs.size():
		var c: Dictionary = cs[ci]
		var open := RS.available(run, ci)
		var txt := Loc.pick(c["text"])
		if not open:
			var need: Dictionary = c["req"]
			var k0: String = str(need.keys()[0])
			txt = Loc.t("rs_locked") % [txt, _stat_name(k0), int(need[k0])]
		var b := UI.button(txt, func(): pick(ci), Vector2(0, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not open
		vb.add_child(b)
		if open and _first_choice == null:
			_first_choice = b
	_body.add_child(_bottom_row(false))
	if _first_choice:
		_first_choice.grab_focus()


func _bottom_row(ended: bool) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var back := UI.button(Loc.t("rs_back_step"), step_back, Vector2(0, 56))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.disabled = not RS.can_back(run)
	hb.add_child(back)
	if _tts_voice() != "":
		var ls := UI.button(Loc.t("rs_listen"), read_aloud, Vector2(0, 56))
		ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(ls)
	if ended:
		var again := UI.button(Loc.t("rs_restart"), func(): start_story(int(run["story"])), Vector2(0, 56))
		again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(again)
	var home := UI.button(Loc.t("rs_home"), _show_home, Vector2(0, 56))
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(home)
	return hb


# ---- ending ---------------------------------------------------------------------------------------

func _finish() -> void:
	var i := int(run["story"])
	var eid := str(run["end"])
	var before := RS.found_in(_endings(), i)
	var upd := RS.with_found(_endings(), i, eid)
	Save.set_v("rs_endings", upd)
	_new_end = RS.found_in(upd, i) > before
	_store()   # clears the saved run
	Sfx.play("win")
	_show_passage()


func _show_end() -> void:
	var i := int(run["story"])
	var n := RS.current(run)
	var e: Dictionary = n["end"]
	_body.add_child(_stats_row())
	var vb := _scroll()
	if _last_fx != "":
		vb.add_child(UI.label(Loc.t("rs_fx_line") % _last_fx, 18, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.t("rs_end_head") % Loc.pick(e["title"]), 32, UI.GREEN))
	vb.add_child(UI.label(Loc.pick(n["text"]), 24, UI.INK))
	var got := RS.found_in(_endings(), i)
	var all := RS.end_ids(i).size()
	vb.add_child(UI.label(Loc.t("rs_end_new" if _new_end else "rs_end_old"), 22, UI.INDIGO))
	vb.add_child(UI.label((Loc.t("rs_end_all") % all) if got >= all else (Loc.t("rs_end_count") % [got, all]), 20, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("rs_fact_title"), 24, UI.RED))
	learn.add_child(UI.label(Loc.pick(e["fact"]), 22, UI.INK))
	learn.add_child(UI.label(Loc.t("rs_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	_body.add_child(_bottom_row(true))


# ---- reading aloud (system voice, only when it exists) --------------------------------------------

func _tts_voice() -> String:
	if not bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)) \
			or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices := DisplayServer.tts_get_voices_for_language(Loc.lang)
	return "" if voices.is_empty() else voices[0]


func read_aloud() -> void:
	_hush()
	if run.is_empty() or bool(Save.get_v("muted", false)):   # the system voice ignores the mute bus
		return
	var voice := _tts_voice()
	if voice == "":
		return
	var n := RS.current(run)
	var text := Loc.pick(n["text"])
	if n.has("end"):
		text += " " + Loc.pick(n["end"]["title"]) + ". " + Loc.pick(n["end"]["fact"])
	DisplayServer.tts_speak(text, voice, 50, 1.0, 0.85)


func _hush() -> void:
	if _tts_voice() != "":
		DisplayServer.tts_stop()
