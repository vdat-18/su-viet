extends Control
## "Chuyen ke truoc gio ngu": a dark, quiet player for the game's existing narration (the intro/outro beats of the
## episodes, voiced when a recording exists, otherwise read-speed captions). Home = pick a set + sleep timer (+ "continue").
## Player = big title, big buttons, no art, no tweens. While paused nothing runs (set_process(false)).
## The veil (ColorRect) darkens by itself; at the end of the sleep timer the voice fades out, then stops.
## Logic: src/core/bedtime_logic.gd. Content: only existing game text / recordings (AI drafts, see the episodes' check flags).
## Save keys: bt_pos {playlist, index}, bt_timer (index in BL.TIMERS).
## Args: back (default "menu"), playlist (id: start it now), keep (bool: force keep-awake, for tests).

const Platform := preload("res://src/core/platform.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const BL := preload("res://src/core/bedtime_logic.gd")
const VO_DIR := "res://assets/audio/vo/"
const BG := Color(0.03, 0.04, 0.08)
const TXT := Color(0.86, 0.84, 0.78)
const DIM_TXT := Color(0.62, 0.62, 0.6)

var args: Dictionary = {}
var tracks: Array = []
var coll := ""
var index := 0
var playing := false
var timer_idx := 0
var sleep_left := -1.0      # seconds; -1 = no timer running
var listened := 0.0
var in_player := false
var ended := false
var _back := "menu"
var _bt := 0.0
var _dur := 5.0
var _voiced := false
var _keep_on := false
var _keep_prev := false
var _veil: ColorRect
var _title_l: Label
var _sub_l: Label
var _text_l: Label
var _left_l: Label
var _play_b: Button
var _end_box: Control
var _last_alpha := -1.0
var _last_sec := -1
var _buttons: Array[Button] = []


func _ready() -> void:
	_back = str(args.get("back", "menu"))
	timer_idx = clampi(int(Save.get_v("bt_timer", 1)), 0, BL.TIMERS.size() - 1)
	set_process(false)
	var want := str(args.get("playlist", ""))
	if want != "" and not BL.collection(want).is_empty():
		start(want, 0)
		return
	_show_home()


func _exit_tree() -> void:
	_save_pos()
	_release()


func _release() -> void:
	var v: AudioStreamPlayer = Sfx._voice
	if v:
		v.stream_paused = false
		v.volume_db = 0.0
	Sfx.stop_voice()
	_set_keep(false)


func _set_keep(on: bool) -> void:
	if on == _keep_on:
		return
	if on:
		_keep_prev = DisplayServer.screen_is_kept_on()
		DisplayServer.screen_set_keep_on(true)
		_keep_on = true
	else:
		DisplayServer.screen_set_keep_on(_keep_prev)
		_keep_on = false


# ---- data ---------------------------------------------------------------------------------------

func playlist_length(id: String) -> int:
	return BL.build(id, Data.episodes).size()


func saved_pos() -> Dictionary:
	return BL.decode_pos(Save.get_v("bt_pos"), playlist_length)


func _save_pos() -> void:
	if coll == "" or tracks.is_empty():
		return
	if ended:
		Save.set_v("bt_pos", {})
	else:
		Save.set_v("bt_pos", BL.encode_pos(coll, index))
	Save.set_v("bt_timer", timer_idx)


func _episode(id: String) -> Dictionary:
	for ep: Dictionary in Data.episodes:
		if str(ep.get("id", "")) == id:
			return ep
	return {}


func _beat(t: Dictionary) -> Dictionary:
	var arr: Array = _episode(str(t["ep"])).get(str(t["kind"]), [])
	var i := int(t["i"])
	return arr[i] if i < arr.size() and arr[i] is Dictionary else {}


func _vo_path(t: Dictionary) -> String:
	return "%s%s_%s%d.mp3" % [VO_DIR, t["ep"], t["kind"], int(t["i"])]


func estimate_minutes(id: String) -> int:
	var secs := 0.0
	for t: Dictionary in BL.build(id, Data.episodes):
		secs += BL.read_seconds(Loc.pick(_beat(t).get("text", "")).length()) 
	return maxi(1, int(round(secs / 60.0)))


# ---- home ---------------------------------------------------------------------------------------

func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_buttons.clear()
	_veil = null
	_end_box = null
	_play_b = null


func _show_home() -> void:
	_pause_audio(true)
	_release()
	set_process(false)
	in_player = false
	playing = false
	_clear()
	var content := Shell.open(self, Loc.t("bt_title"), _back, {"help": Shell.steps([Loc.t("bt_intro")])})
	content.add_child(UI.label(Loc.t("bt_intro"), 20, UI.INK))
	var sp := saved_pos()
	if not sp.is_empty():
		var n := playlist_length(str(sp["playlist"]))
		var rb := UI.primary(UI.button(Loc.t("bt_resume") % [Loc.t("bt_c_" + str(sp["playlist"])), int(sp["index"]) + 1, n],
				func(): start(str(sp["playlist"]), int(sp["index"])), Vector2(0, 64)))
		content.add_child(rb)
		_buttons.append(rb)
	content.add_child(UI.label(Loc.t("bt_timer_head"), 22, UI.RED))
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 10)
	content.add_child(tr)
	for k in BL.TIMERS.size():
		var m: int = BL.TIMERS[k]
		var txt := (Loc.t("bt_timer_min") % m) if m > 0 else Loc.t("bt_timer_end")
		var b := UI.button(txt, func(): _pick_timer(k), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.selected(b, k == timer_idx)
		tr.add_child(b)
		_buttons.append(b)
	content.add_child(UI.label(Loc.t("bt_sets"), 22, UI.RED))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var any := false
	for id: String in BL.collection_ids():
		var n := playlist_length(id)
		if n == 0:
			continue
		any = true
		var b := UI.button("%s\n%s" % [Loc.t("bt_c_" + id), Loc.t("bt_set_info") % [n, estimate_minutes(id)]],
				func(): start(id, 0), Vector2(0, 76))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # English set names can be wider than the half-width cell
		grid.add_child(b)
		_buttons.append(b)
	if not any:
		content.add_child(UI.label(Loc.t("bt_empty"), 22, UI.INK))


func _pick_timer(k: int) -> void:
	timer_idx = k
	Save.set_v("bt_timer", k)
	_show_home()


func _buttons_ok() -> bool:
	for b in _buttons:
		if is_instance_valid(b) and (b.size.y < 55.5 or b.size.x < 55.5):
			return false
	return true


# ---- player -------------------------------------------------------------------------------------

func start(id: String, from: int) -> void:
	coll = id
	tracks = BL.build(id, Data.episodes)
	if tracks.is_empty():
		_show_home()
		return
	index = clampi(from, 0, tracks.size() - 1)
	ended = false
	listened = 0.0
	var m: int = BL.TIMERS[timer_idx]
	sleep_left = BL.timer_seconds(m)
	_build_player()
	_begin(index, true)


func _build_player() -> void:
	_clear()
	in_player = true
	var bg := ColorRect.new()
	bg.color = BG
	UI.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var m := MarginContainer.new()
	UI.full(m)
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 32)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	m.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	vb.add_child(top)
	var back_b := UI.button("< " + Loc.t("btn_back"), _show_home, Vector2(150, 56))
	top.add_child(back_b)
	_buttons.append(back_b)
	_left_l = UI.label("", 20, DIM_TXT, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_left_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_left_l)
	_title_l = UI.label("", 40, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	_title_l.add_theme_font_size_override("font_size", 38)
	vb.add_child(_title_l)
	_sub_l = UI.label("", 22, DIM_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_sub_l)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	_text_l = UI.label("", 24, DIM_TXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_text_l)
	var cb := HBoxContainer.new()
	cb.add_theme_constant_override("separation", 12)
	cb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(cb)
	var pb := _nofocus(UI.button(Loc.t("bt_prev"), func(): step(-1), Vector2(0, 84)))
	var nb := _nofocus(UI.button(Loc.t("bt_next"), func(): step(1), Vector2(0, 84)))
	_play_b = _nofocus(UI.primary(UI.button(Loc.t("bt_pause"), toggle, Vector2(0, 84))))
	for b: Button in [pb, _play_b, nb]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		cb.add_child(b)
		_buttons.append(b)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(_veil)
	add_child(_veil)
	_last_alpha = -1.0
	_last_sec = -1
	_play_b.grab_focus.call_deferred()
	if bool(args.get("keep", false)) or Platform.kind() == "mobile":
		_set_keep(true)


## Player buttons stay focusable (Tab, gamepad); Left / Right are taken in _input so they keep stepping tracks.
func _nofocus(b: Button) -> Button:
	return b


func _begin(i: int, start_playing: bool) -> void:
	index = clampi(i, 0, tracks.size() - 1)
	var t: Dictionary = tracks[index]
	var ep := _episode(str(t["ep"]))
	var b := _beat(t)
	var yr := Loc.pick(ep.get("year", ""))
	_title_l.text = Loc.pick(ep.get("title", ""))
	_sub_l.text = ((yr + " · ") if yr != "" else "") + Loc.t("bt_part") % [index + 1, tracks.size()]
	var txt := Loc.pick(b.get("text", ""))
	_text_l.text = txt
	_bt = 0.0
	_voiced = false
	var v: AudioStreamPlayer = Sfx._voice
	v.stream_paused = false
	var vo := _vo_path(t)
	if Loc.lang == "vi" and bool(Save.get_v("voice", true)) and Sfx._load(vo) != null:
		Sfx.speak(vo)
		if v.stream:
			_voiced = true
			_dur = maxf(v.stream.get_length(), 1.0) + BL.GAP
	else:
		Sfx.stop_voice()
	if not _voiced:
		_dur = BL.read_seconds(txt.length()) + BL.GAP
	_apply_gain()
	_update_left(true)
	set_playing(start_playing)
	_save_pos()


func set_playing(on: bool) -> void:
	playing = on
	_pause_audio(not on)
	set_process(on and in_player)
	if _play_b:
		_play_b.text = Loc.t("bt_pause") if on else Loc.t("bt_play")
	if not on:
		_save_pos()


func _pause_audio(paused: bool) -> void:
	var v: AudioStreamPlayer = Sfx._voice
	if v:
		v.stream_paused = paused


func toggle() -> void:
	if not in_player or ended:
		return
	set_playing(not playing)


func step(dir: int) -> void:
	if not in_player or tracks.is_empty() or ended:
		return
	if dir < 0:
		_begin(index - 1 if _bt < 3.0 else index, playing)
	elif index + 1 < tracks.size():
		_begin(index + 1, playing)
	else:
		_finish(Loc.t("bt_done"))


func _apply_gain() -> void:
	var v: AudioStreamPlayer = Sfx._voice
	if v:
		v.volume_db = linear_to_db(clampf(BL.fade_gain(sleep_left), 0.0001, 1.0))


func _update_left(force: bool = false) -> void:
	if _left_l == null:
		return
	if sleep_left < 0.0:
		if force:
			_left_l.text = Loc.t("bt_timer_end") if BL.TIMERS[timer_idx] == 0 else Loc.t("bt_no_timer")
		return
	var s := int(ceil(sleep_left))
	if force or s != _last_sec:
		_last_sec = s
		_left_l.text = Loc.t("bt_left") % BL.clock(sleep_left)


func _process(delta: float) -> void:
	if not playing or not in_player:
		return
	_bt += delta
	listened += delta
	if sleep_left >= 0.0:
		sleep_left -= delta
		if sleep_left <= 0.0:
			sleep_left = 0.0
			_apply_gain()
			_finish(Loc.t("bt_goodnight"))
			return
		_update_left()
		_apply_gain()
	var a := snappedf(BL.dim_alpha(listened), 0.01)
	if _veil and a != _last_alpha:
		_last_alpha = a
		_veil.color = Color(0, 0, 0, a)
	if _bt >= _dur:
		step(1)


func _finish(msg: String) -> void:
	var timed_out := sleep_left == 0.0
	set_playing(false)
	Sfx.stop_voice()
	ended = not timed_out
	_save_pos()
	if _veil:
		_veil.color = Color(0, 0, 0, BL.DIM_MAX)
	_show_end(msg, timed_out)


func _show_end(msg: String, resumable: bool) -> void:
	if _end_box and is_instance_valid(_end_box):
		_end_box.queue_free()
	var box := CenterContainer.new()
	UI.full(box)
	add_child(box)
	move_child(box, _veil.get_index())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	box.add_child(vb)
	var l := UI.label(msg, 40, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(420, 0)
	vb.add_child(l)
	if resumable:
		var b := UI.primary(UI.button(Loc.t("bt_continue"), _resume_after_sleep, Vector2(0, 72)))
		vb.add_child(_nofocus(b))
		_buttons.append(b)
	else:
		var b := UI.primary(UI.button(Loc.t("bt_again"), func(): start(coll, 0), Vector2(0, 72)))
		vb.add_child(_nofocus(b))
		_buttons.append(b)
	var h := UI.button(Loc.t("bt_list"), _show_home, Vector2(0, 64))
	vb.add_child(_nofocus(h))
	_buttons.append(h)
	_end_box = box
	(_buttons[_buttons.size() - 2] as Button).grab_focus.call_deferred()  # the primary button


func _resume_after_sleep() -> void:
	if _end_box and is_instance_valid(_end_box):
		_end_box.queue_free()
	_end_box = null
	sleep_left = -1.0
	listened = 0.0
	_begin(index, true)


## Left / Right (arrow keys and the D-pad) step tracks. In _input, so focus navigation does not eat them.
func _input(event: InputEvent) -> void:
	if not in_player or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_LEFT:
			step(-1)
		KEY_RIGHT:
			step(1)
		_:
			return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not in_player:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		_show_home()  # Esc / gamepad B: back to the list (the page's own Esc handler is gone in the player)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		if get_viewport().gui_get_focus_owner() is BaseButton:
			return  # the focused button already reacts to Space (ui_accept); toggling here would undo it
		toggle()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		if in_player and playing:
			set_playing(false)
