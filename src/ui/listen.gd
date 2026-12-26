extends Control
## "Nghe ke chuyen": listen mode. The pupil picks an episode (or plays everything in order) and the
## story beats (intro, then outro) run by themselves: narration audio when it exists, captions over
## the painting with a slow Ken-Burns pan, otherwise captions paced to reading speed.
## Args: back (scene for the Back button, default "menu"), episode (optional id: start playing it).
## Keys while playing: Space pause / play, Left / Right previous / next part, Esc back to the list.
## Pauses by itself when the window loses focus. Narration is Vietnamese only (same rule as story.gd).
## Playback speed is deliberately absent: AudioStreamPlayer.pitch_scale would change the voice's pitch.
## Listening never marks an episode done and never unlocks anything.

const Shell := preload("res://src/ui/game_shell.gd")
const Platform := preload("res://src/core/platform.gd")
const ST := preload("res://src/ui/story.gd")
const VO_DIR := "res://assets/audio/vo/"
const GAP := 0.7            # silence after a narrated part
const READ_CPS := 13.0      # reading speed for parts without narration
const READ_MIN := 4.0
const READ_PAD := 1.5
const SLEEP_STEPS: Array[int] = [0, 10, 20]
const PROLOGUE := "_prologue"

var args: Dictionary = {}
var entries: Array = []     # {id, title, year, art, beats: Array, locked, voiced}
var cur := -1               # index in entries of what is playing
var seq: Array = []         # beats of the current entry: {kind, i, b, vo}
var bi := 0
var playing := false
var auto_next := true
var sleep_step := 0
var sleep_left := 0.0
var in_player := false
var _direct := false
var _back := "menu"

var _bt := 0.0              # seconds into the current part
var _dur := 5.0
var _voiced := false
var _art: TextureRect
var _old: TextureRect
var _move: Array = ST.MOVES[0]
var _old_move: Array = ST.MOVES[0]
var _cam := 0.0
var _old_cam := 0.0
var _moves_used := 0
var _fade: Tween
var _motion := true
var _weather: Control
var _mood := ""
var _title_l: Label
var _count_l: Label
var _name_l: Label
var _text_l: RichTextLabel
var _pic: TextureRect
var _bar: ProgressBar
var _play_b: Button
var _sleep_b: Button
var _auto_b: Button
var _end_box: Control
var _sleep_shown := -1
var _pick_sc: ScrollContainer


func _ready() -> void:
	add_to_group("voice_listeners")
	Sfx.music("story")
	_back = str(args.get("back", "menu"))
	_motion = bool(Save.get_v("motion", true)) and not bool(Save.get_v("low_fx", false))
	_build_entries()
	var want := str(args.get("episode", ""))
	if want != "":
		var k := find_entry(want)
		if k >= 0 and not entries[k]["locked"]:
			_direct = true
			play_entry(k)
			return
	_show_picker()


## Web: voice.pck arrived while this screen was open (see core/voicepack.gd).
func voice_ready() -> void:
	var had := ""
	if in_player and bi < seq.size():
		had = str(seq[bi].get("vo", ""))
	var old_voiced := {}
	for e: Dictionary in entries:
		old_voiced[e["id"]] = int(e["voiced"])
	_build_entries()
	if not in_player:
		var changed := entries.size() != old_voiced.size()
		for e: Dictionary in entries:
			if int(old_voiced.get(e["id"], -1)) != int(e["voiced"]):
				changed = true
		if changed:
			var keep := _pick_sc.scroll_vertical if _pick_sc != null and is_instance_valid(_pick_sc) else 0
			_show_picker()
			if keep > 0 and _pick_sc != null:
				_pick_sc.set_deferred("scroll_vertical", keep)
	elif cur >= 0 and cur < entries.size():
		# narration of the open episode arrived while it plays: pick up the recordings for the beats
		seq = entries[cur]["beats"]
		if had == "" and bi < seq.size() and str(seq[bi].get("vo", "")) != "":
			_begin_beat(bi, playing)


## Web: ask for the episode's narration pack now (per-episode packs, see core/voicepack.gd).
func _need_pack(entry_id: String) -> void:
	if Fx.main == null:
		return
	for c in Fx.main.get_children():
		var sc: Script = c.get_script()
		if sc != null and sc.resource_path.ends_with("voicepack.gd") and c.has_method("need"):
			c.need("guide" if entry_id == PROLOGUE else entry_id)
			return


func _exit_tree() -> void:
	_release_voice()


func _release_voice() -> void:
	var v: AudioStreamPlayer = Sfx._voice
	if v:
		v.stream_paused = false  # a paused flag would otherwise silence the next screen's narration
	Sfx.stop_voice()


# ---- data ----------------------------------------------------------------------------------------

func find_entry(id: String) -> int:
	for k in entries.size():
		if entries[k]["id"] == id:
			return k
	return -1


func _build_entries() -> void:
	entries.clear()
	var pro: Array = Data.guide.get("prologue", [])
	if not pro.is_empty():
		entries.append(_entry(PROLOGUE, {"title": Loc.t("ls_prologue")}, "guide", {"prologue": pro}, false))
	for ep: Dictionary in Data.episodes:
		var e := _entry(str(ep["id"]), ep, str(ep["id"]), ep, not Data.is_unlocked(ep))
		if not (e["beats"] as Array).is_empty():
			entries.append(e)


func _entry(id: String, meta: Dictionary, vo_id: String, src: Dictionary, locked: bool) -> Dictionary:
	var beats: Array = []
	var voiced := 0
	for kind in (["prologue"] if id == PROLOGUE else ["intro", "outro"]):
		var arr: Array = src.get(kind, [])
		for i in arr.size():
			var vo := "%s%s_%s%d.mp3" % [VO_DIR, vo_id, kind, i]
			var has := Sfx._load(vo) != null
			voiced += 1 if has else 0
			beats.append({"kind": kind, "i": i, "b": arr[i], "vo": vo if has else "", "of": arr.size()})
	return {"id": id, "title": meta.get("title", ""), "year": meta.get("year", ""),
		"art": str(meta.get("art", {}).get("card", "title")) if meta.get("art") is Dictionary else "title",
		"beats": beats, "locked": locked, "voiced": voiced, "ep": meta}


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_pick_sc = null
	_art = null
	_old = null
	_weather = null
	_end_box = null
	_play_b = null
	_sleep_b = null
	_auto_b = null


# ---- picker --------------------------------------------------------------------------------------

func _show_picker() -> void:
	_pause_audio(true)
	_release_voice()
	in_player = false
	playing = false
	_clear()
	var content := Shell.open(self, Loc.t("ls_title"), _back, {"help": Shell.steps([Loc.t("ls_intro")]), "keys": Loc.t("ls_keys")})
	content.add_child(UI.label(Loc.t("ls_intro"), 22, UI.INK))
	if entries.is_empty():
		content.add_child(UI.label(Loc.t("ls_empty"), 24, UI.INK))
		return
	var all_b := UI.primary(UI.button(Loc.t("ls_all"), func(): play_entry(0), Vector2(0, 60)))
	all_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(all_b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_pick_sc = sc
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	for k in entries.size():
		grid.add_child(_entry_card(k))


func _entry_card(k: int) -> Control:
	var e: Dictionary = entries[k]
	var locked: bool = e["locked"]
	var pn := PanelContainer.new()
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pn.add_theme_stylebox_override("panel", UI.box(UI.PAPER if not locked else Color(UI.PAPER_DARK, 0.7), UI.INK if not locked else Color(UI.INK, 0.4), 12, 3, 8))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pn.add_child(hb)
	var img := UI.tex_rect(str(e["art"]))
	img.custom_minimum_size = Vector2(110, 76)
	if locked:
		img.modulate = Color(0.35, 0.35, 0.4)
	hb.add_child(img)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var yr := Loc.pick(e["year"])
	if yr != "":
		vb.add_child(UI.label(yr, 18, UI.RED))
	vb.add_child(UI.label(Loc.pick(e["title"]), 20, UI.INK))
	var tag: String
	if locked:
		tag = Loc.t("locked_hint")
	elif int(e["voiced"]) > 0:
		tag = Loc.t("ls_voiced")
	else:
		tag = Loc.t("ls_text_only")
	vb.add_child(UI.label(tag, 16, UI.INK_SOFT))
	var b := UI.button(Loc.t("locked") if locked else Loc.t("ls_listen"), func(): play_entry(k), Vector2(120, 56))
	b.disabled = locked
	if locked:
		b.tooltip_text = Loc.t("locked_hint")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(b)
	return pn


# ---- player --------------------------------------------------------------------------------------

func play_entry(k: int) -> void:
	if k < 0 or k >= entries.size() or entries[k]["locked"]:
		return
	_release_voice()
	_need_pack(str(entries[k]["id"]))
	cur = k
	seq = entries[k]["beats"]
	bi = 0
	if not in_player:
		_build_player()
	_clear_end()
	_title_l.text = _head(k)
	_begin_beat(0, true)


func _head(k: int) -> String:
	var e: Dictionary = entries[k]
	var yr := Loc.pick(e["year"])
	return Loc.pick(e["title"]) + ((" - " + yr) if yr != "" else "")


func _build_player() -> void:
	_clear()
	in_player = true
	clip_contents = true
	var backing := ColorRect.new()
	backing.color = Color(0.1, 0.05, 0.02)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(backing)
	add_child(backing)
	_old = _layer()
	_art = _layer()
	if _motion:
		_weather = ST.Weather.new()
		_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(_weather)
		add_child(_weather)
	_mood = ""
	# top bar
	var top := MarginContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left", 24)
	top.add_theme_constant_override("margin_right", 24)
	top.add_theme_constant_override("margin_top", 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top.add_child(th)
	var back_b := UI.button("< " + Loc.t("btn_back"), _leave_player, Vector2(150, 52))
	back_b.focus_mode = Control.FOCUS_NONE
	th.add_child(back_b)
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.92), UI.INK, 10, 3, 8))
	tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(tp)
	_title_l = UI.label("", 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	_title_l.clip_text = true
	tp.add_child(_title_l)
	# bottom: caption, progress, controls
	var bot := VBoxContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot.offset_left = 28
	bot.offset_right = -28
	bot.offset_bottom = -14
	bot.add_theme_constant_override("separation", 8)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.95), UI.INK, 12, 3, 10))
	bot.add_child(cap)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 16)
	cap.add_child(ch)
	_pic = UI.tex_rect("p_ong_su")
	_pic.custom_minimum_size = Vector2(110, 110)
	ch.add_child(_pic)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(cv)
	_name_l = UI.label("", 24, UI.RED)
	cv.add_child(_name_l)
	_text_l = UI.rich("", 23)
	_text_l.custom_minimum_size = Vector2(500, 84)
	cv.add_child(_text_l)
	_count_l = UI.label("", 18, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_count_l.size_flags_vertical = Control.SIZE_SHRINK_END
	ch.add_child(_count_l)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.custom_minimum_size = Vector2(0, 14)
	bot.add_child(_bar)
	var ctl := PanelContainer.new()
	ctl.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.95), UI.INK, 12, 3, 8))
	bot.add_child(ctl)
	var cb := HBoxContainer.new()
	cb.add_theme_constant_override("separation", 12)
	cb.alignment = BoxContainer.ALIGNMENT_CENTER
	ctl.add_child(cb)
	cb.add_child(_nofocus(UI.button(Loc.t("ls_prev"), func(): step(-1), Vector2(170, 72))))
	_play_b = UI.primary(UI.button(Loc.t("ls_pause"), toggle, Vector2(210, 80)))
	_play_b.focus_mode = Control.FOCUS_NONE
	cb.add_child(_play_b)
	cb.add_child(_nofocus(UI.button(Loc.t("ls_next"), func(): step(1), Vector2(170, 72))))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(20, 0)
	cb.add_child(sp)
	var opt := VBoxContainer.new()
	opt.add_theme_constant_override("separation", 6)
	cb.add_child(opt)
	_sleep_b = _nofocus(UI.button("", cycle_sleep, Vector2(330, 46)))
	opt.add_child(_sleep_b)
	_auto_b = _nofocus(UI.button("", toggle_auto, Vector2(330, 46)))
	opt.add_child(_auto_b)
	var keys := UI.label(Loc.t("ls_keys"), 15, Color(UI.PAPER, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	keys.visible = Platform.show_keys()
	keys.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	bot.add_child(keys)
	_refresh_opts()


func _nofocus(b: Button) -> Button:
	b.focus_mode = Control.FOCUS_NONE
	return b


func _layer() -> TextureRect:
	var r := UI.tex_rect("title")
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	UI.full(r)
	add_child(r)
	return r


func _leave_player() -> void:
	if _direct:
		Fx.goto(_back)
	else:
		_show_picker()


func _begin_beat(i: int, start_playing: bool) -> void:
	bi = clampi(i, 0, seq.size() - 1)
	var s: Dictionary = seq[bi]
	var b: Dictionary = s["b"]
	var ep: Dictionary = entries[cur]["ep"]
	var t: Texture2D = Fx.tex(str(b.get("art", "")))
	if t == null:
		t = Fx.tex(str(ep.get("art", {}).get("card", "title")) if ep.get("art") is Dictionary else "title")
	_set_art(t)
	_set_mood(s)
	var who := str(b.get("who", "ong_su"))
	_pic.texture = Fx.tex("p_" + who)
	_pic.visible = _pic.texture != null
	_name_l.text = Loc.pick(b.get("name", Data.guide.get("names", {}).get(who, "")))
	_text_l.text = Loc.both(b.get("text", ""))
	var tag := Loc.t("ls_outro_tag") if s["kind"] == "outro" else (Loc.t("ls_intro_tag") if s["kind"] == "intro" else "")
	_count_l.text = ((tag + "\n") if tag != "" else "") + Loc.t("ls_beat") % [int(s["i"]) + 1, int(s["of"])]
	_bt = 0.0
	_cam = 0.0
	_voiced = false
	var v: AudioStreamPlayer = Sfx._voice
	v.stream_paused = false
	if str(s["vo"]) != "" and Loc.lang == "vi" and bool(Save.get_v("voice", true)):
		Sfx.speak(str(s["vo"]))
		if v.stream:
			_voiced = true
			_dur = maxf(v.stream.get_length(), 1.0) + GAP
	else:
		Sfx.stop_voice()
	if not _voiced:
		var n := Loc.pick(b.get("text", "")).length()
		if Loc.bilingual and b.get("text") is Dictionary:
			n += Loc.pick(b.get("text", ""), Loc.other()).length()
		_dur = maxf(READ_MIN, float(n) / READ_CPS + READ_PAD)
	set_playing(start_playing)


func _set_mood(s: Dictionary) -> void:
	if _weather == null:
		return
	var row: Array = ST.SCENERY.get(str(entries[cur]["id"]), [])
	var letters := "d"
	if s["kind"] != "prologue" and not row.is_empty():
		letters = row[1 if s["kind"] == "outro" else 0]
	var m := letters[mini(int(s["i"]), letters.length() - 1)]
	if m != _mood:
		_mood = m
		_weather.call("set_mood", m)


func _set_art(t: Texture2D) -> void:
	if t == _art.texture and _art.modulate.a > 0.0:
		return  # same painting: the camera keeps moving
	if _fade:
		_fade.kill()
	_old.texture = _art.texture
	_old.modulate.a = _art.modulate.a
	_old_move = _move
	_old_cam = _cam
	_art.texture = t
	_art.modulate.a = 0.0
	_move = ST.MOVES[_moves_used % ST.MOVES.size()]
	_moves_used += 1
	_cam = 0.0
	_frame_art(_art, _move, _cam)
	_frame_art(_old, _old_move, _old_cam)
	_fade = create_tween()
	_fade.tween_property(_art, "modulate:a", 1.0, 0.9 if _motion else 0.35)
	_fade.tween_property(_old, "modulate:a", 0.0, 0.05)


func _frame_art(r: TextureRect, move: Array, t: float) -> void:
	if not _motion:
		return
	var k := smoothstep(0.0, 1.0, clampf(t / ST.MOVE_SECONDS, 0.0, 1.0))
	r.pivot_offset = size * (move[2] as Vector2).lerp(move[3], k)
	r.scale = Vector2.ONE * lerpf(move[0], move[1], k)


# ---- transport -----------------------------------------------------------------------------------

func set_playing(on: bool) -> void:
	playing = on
	_pause_audio(not on)
	if _play_b:
		_play_b.text = Loc.t("ls_pause") if on else Loc.t("ls_play")


func _pause_audio(paused: bool) -> void:
	var v: AudioStreamPlayer = Sfx._voice
	if v:
		v.stream_paused = paused


func toggle() -> void:
	if not in_player:
		return
	if _end_box != null:
		return
	set_playing(not playing)


## dir -1: restart this part, or the previous one when it has only just begun. +1: next part / episode.
func step(dir: int) -> void:
	if not in_player or seq.is_empty():
		return
	_clear_end()
	if dir < 0:
		_begin_beat(bi - 1 if _bt < 3.0 else bi, playing)
	elif bi + 1 < seq.size():
		_begin_beat(bi + 1, playing)
	else:
		_episode_done()


func cycle_sleep() -> void:
	sleep_step = (sleep_step + 1) % SLEEP_STEPS.size()
	sleep_left = SLEEP_STEPS[sleep_step] * 60.0
	_refresh_opts()


func toggle_auto() -> void:
	auto_next = not auto_next
	_refresh_opts()


func _refresh_opts() -> void:
	if _sleep_b:
		if sleep_step == 0:
			_sleep_b.text = Loc.t("ls_sleep_off")
		else:
			var s := int(ceil(sleep_left))
			_sleep_b.text = Loc.t("ls_sleep_on") % [SLEEP_STEPS[sleep_step], "%d:%02d" % [floori(s / 60.0), s % 60]]
	if _auto_b:
		_auto_b.text = Loc.t("ls_auto_on") if auto_next else Loc.t("ls_auto_off")


func _next_entry() -> int:
	return cur + 1 if cur + 1 < entries.size() else -1


func _episode_done() -> void:
	set_playing(false)
	_release_voice()
	var nx := _next_entry()
	if auto_next and nx >= 0 and not entries[nx]["locked"]:
		play_entry(nx)
		return
	var msg := Loc.t("ls_ep_done")
	var opts: Array = []
	if nx < 0:
		msg = Loc.t("ls_all_done")
	elif entries[nx]["locked"]:
		msg = Loc.t("ls_next_locked")
	else:
		opts.append([Loc.t("ls_next_ep"), func(): play_entry(nx)])
	opts.append([Loc.t("ls_replay"), func(): play_entry(cur)])
	opts.append([Loc.t("ls_episodes"), _show_picker])
	_show_end(msg, opts)


func _sleep_done() -> void:
	sleep_step = 0
	sleep_left = 0.0
	_refresh_opts()
	set_playing(false)
	_show_end(Loc.t("ls_sleep_end"), [[Loc.t("ls_resume"), func(): _clear_end(); set_playing(true)], [Loc.t("ls_episodes"), _show_picker]])


func _show_end(msg: String, opts: Array) -> void:
	_clear_end()
	var box := CenterContainer.new()
	UI.full(box)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var pn := PanelContainer.new()
	pn.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.97), UI.RED, 14, 4, 18))
	box.add_child(pn)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pn.add_child(vb)
	var l := UI.label(msg, 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(520, 0)
	vb.add_child(l)
	for o: Array in opts:
		var b := UI.button(str(o[0]), o[1], Vector2(0, 58))
		b.focus_mode = Control.FOCUS_NONE
		vb.add_child(b)
	_end_box = box


func _clear_end() -> void:
	if _end_box and is_instance_valid(_end_box):
		_end_box.queue_free()
	_end_box = null


func _process(delta: float) -> void:
	if not in_player or _art == null:
		return
	if playing:
		_bt += delta
		_cam += delta
		_old_cam += delta
		if sleep_step > 0:
			sleep_left -= delta
			if sleep_left <= 0.0:
				_sleep_done()
				return
			var shown := int(ceil(sleep_left))
			if shown != _sleep_shown:
				_sleep_shown = shown
				_refresh_opts()
		if _bt >= _dur:
			step(1)
	_frame_art(_art, _move, _cam)
	_frame_art(_old, _old_move, _old_cam)
	_bar.value = clampf(_bt / maxf(_dur, 0.1), 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not in_player or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE:
			toggle()
		KEY_LEFT:
			step(-1)
		KEY_RIGHT:
			step(1)
		KEY_ESCAPE:
			_leave_player()
		_:
			return
	get_viewport().set_input_as_handled()


## Leaving the window must never leave a story talking to nobody.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		if in_player and playing:
			set_playing(false)
