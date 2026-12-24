extends Control
## One-time first screen: language (one or both), play style, device. Shown once (Save "seen" has "first_run").

var args: Dictionary = {}
var _style_easy := false
var _touch := false
var _both := -1  # -1 = not picked: one language on touch screens, both elsewhere
var _root: Control


func _ready() -> void:
	_style_easy = bool(Save.get_v("assist", false)) and bool(Save.get_v("auto_attack", false))
	_touch = bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available()
	_build()


func _build() -> void:
	var held := -1  # which button had the focus, so a choice does not throw it back to the top
	if _root:
		held = _root.find_children("*", "Button", true, false).find(get_viewport().gui_get_focus_owner())
		_root.queue_free()
	_root = Control.new()
	UI.full(_root)
	add_child(_root)
	var bg := UI.tex_rect("bg_menu_paper")
	UI.full(bg)
	_root.add_child(bg)
	var tint := ColorRect.new()
	tint.color = Color(UI.PAPER, 0.85)
	UI.full(tint)
	_root.add_child(tint)
	var m := MarginContainer.new()
	UI.full(m)
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 40)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 16)
	_root.add_child(m)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	m.add_child(outer)
	outer.add_child(UI.label(Loc.t("fr_title"), 36, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	sc.add_child(col)
	var cur := str(Loc.lang)
	var both := _show_both()
	_question(col, "fr_q_lang", [
		["fr_lang_vi", cur == "vi", func(): _set_lang("vi")],
		["fr_lang_en", cur == "en", func(): _set_lang("en")],
		[],  # gap: the same row also asks "one language or both", so the screen gets no taller
		["fr_lang_one", not both, func(): _pick(2, false)],
		["fr_lang_two", both, func(): _pick(2, true)]])
	_question(col, "fr_q_style", [
		["fr_easy", _style_easy, func(): _pick(0, true)],
		["fr_normal", not _style_easy, func(): _pick(0, false)]])
	_question(col, "fr_q_device", [
		["fr_touch", _touch, func(): _pick(1, true)],
		["fr_keys", not _touch, func(): _pick(1, false)]])
	var small := get_viewport_rect().size.y < 600.0
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	(col if small else outer).add_child(foot)
	var go := UI.primary(UI.button(Loc.t("fr_start"), func(): _go(true), Vector2(0, 84)))
	go.add_theme_font_size_override("font_size", UI.fs(32))
	foot.add_child(go)
	var skip := UI.button(Loc.t("fr_skip"), func(): _go(false), Vector2(0, 56))
	skip.flat = true
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.custom_minimum_size.x = 160
	foot.add_child(skip)
	UI.add_keynav(_root)
	if held >= 0:
		_refocus.call_deferred(held)


func _refocus(i: int) -> void:
	await get_tree().process_frame  # after keynav has given its own first focus
	if not is_inside_tree():
		return
	var all := _root.find_children("*", "Button", true, false)
	if i < all.size():
		(all[i] as Button).grab_focus()


## A heading plus a row of big choice buttons; the chosen one gets a tick and the vermilion face.
func _question(col: VBoxContainer, key: String, opts: Array) -> void:
	col.add_child(UI.label(Loc.t(key), 24, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	for o in opts:
		if o.is_empty():
			var gap := Control.new()
			gap.custom_minimum_size.x = 24
			row.add_child(gap)
			continue
		var on: bool = o[1]
		var b := UI.button(("✔ " if on else "") + Loc.t(str(o[0])), o[2], Vector2(0, 96))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(26))
		if on:
			UI.primary(b)
		row.add_child(b)


func _set_lang(l: String) -> void:
	Loc.set_language(l)
	Save.set_v("lang", l)
	_build.call_deferred()


func _pick(which: int, v: bool) -> void:
	if which == 0:
		_style_easy = v
	elif which == 1:
		_touch = v
	else:
		_both = int(v)
	_build.call_deferred()


func _show_both() -> bool:
	return not _touch if _both < 0 else _both == 1


## chosen = apply the answers; otherwise defaults (normal play, device as detected).
func _go(chosen: bool) -> void:
	if not chosen:
		_style_easy = false
		_touch = DisplayServer.is_touchscreen_available()
		_both = -1
	Loc.bilingual = _show_both()
	Save.set_v("bilingual", Loc.bilingual)
	Save.set_v("assist", _style_easy)
	Save.set_v("auto_attack", _style_easy)
	Save.set_v("touch", _touch)
	Save.mark_seen("first_run")
	Save.save()
	if Save.mark_seen("prologue"):
		Save.save()
		Fx.goto("story", {"beats": "prologue", "then": "play_next"})
	else:
		Fx.goto("story", {"episode": str(Data.next_episode()["id"]), "beats": "intro", "then": "run"})
