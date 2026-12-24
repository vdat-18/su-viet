extends Control
## Illustrated story beats (visual-novel style) with optional narration. Source:
##   args.beats == "prologue"  -> Data.guide["prologue"]
##   args.beats == "intro"/"outro" -> episode["intro"/"outro"]
## args.then: "run" | "results" | "timeline"
## Staging: slow pan/zoom over the art, cross-fades, weather particles, ambience and era cues.
## Save key "motion" (default true) turns off pan/zoom and particles.

## One letter per beat, [intro, outro]: l leaves, m mist, e embers, r rain, d dust motes.
const SCENERY := {
	"ep01_hongbang": ["ddmlr", "mddd"], "ep02_aduongvuong": ["ellme", "emld"],
	"ep03_trieuda": ["llllm", "ldld"], "ep04_haibatrung": ["lldee", "emml"],
	"ep05_batrieu": ["dlllm", "emld"], "ep06_lynamde": ["llemmm", "mldl"],
	"ep07_maithucloan_phunghung": ["llelle", "elld"], "ep08_khuc": ["eldlle", "ledl"],
	"ep10_duongdinhnghe931": ["elllee", "eldl"], "ep11_bachdang938": ["eellmm", "mmld"],
	"ep12_dinhbolinh": ["elllle", "llld"], "ep13_lehoan981": ["delmme", "mldm"],
	"ep14_lythaito1010": ["ddllmm", "mmld"], "ep15_lythuongkiet1077": ["deemem", "meld"],
	"ep16_diephong_mongnguyen": ["eeddle", "eeld"], "ep17_bachdang1288": ["eelmmm", "mmmd"],
	"ep17b_nhaho1400": ["dddlle", "emld"], "ep18_lamson1418": ["llllee", "eldl"],
	"ep19_lethanhtong": ["dddddl", "eddl"], "ep19b_trinhnguyen": ["ddlell", "mmll"],
	"ep20_taysonraygam": ["llemmm", "memd"], "ep21_quangtrung1789": ["dlllle", "eeel"],
	"ep22_phapxamluoc1858": ["dmmeme", "eddl"], "ep23_yeunuoc_dautranh": ["elddlr", "dlml"],
	"ep23b_1930": ["ddddeeelr", "eeld"], "ep24_cachmang1945": ["llldr", "lddl"],
	"ep25_dienbienphu1954": ["llllr", "emml"], "ep25b_1954_1973": ["mlllr", "dddl"],
	"ep26_thongnhat1975": ["elllr", "dddl"], "ep27_doimoi1986": ["dddlr", "ldld"],
}
const AMBIENCE := {"l": "leaves", "m": "mist", "e": "embers", "r": "rain", "d": ""}
## Camera moves: [zoom from, zoom to, focus from, focus to]; focus is a fraction of the screen.
const MOVES := [
	[1.04, 1.14, Vector2(0.5, 0.5), Vector2(0.4, 0.4)],
	[1.13, 1.13, Vector2(0.05, 0.4), Vector2(0.95, 0.4)],
	[1.15, 1.04, Vector2(0.65, 0.35), Vector2(0.5, 0.5)],
	[1.13, 1.13, Vector2(0.95, 0.5), Vector2(0.05, 0.3)],
]
const MOVE_SECONDS := 18.0
const TEXT_MIN_H := 100.0
const TEXT_MAX_H := 420.0  # taller text scrolls (the screen is 720 high)
const StoryBridge := preload("res://src/core/story_bridge.gd")
## Truth labels, same words and colours as the codex. Order = order of the badges.
const KIND_COLORS := {"true": Color("3f6b3a"), "legend": Color("705314"), "fiction": Color("2b3a67")}

var args: Dictionary = {}
var _beats: Array = []
var _i := 0
var _art: TextureRect  # incoming / current picture
var _old: TextureRect  # outgoing picture during a cross-fade
var _move: Array = MOVES[0]
var _old_move: Array = MOVES[0]
var _t := 0.0
var _old_t := 0.0
var _moves_used := 0
var _fade: Tween
var _motion := true
var _weather: Weather
var _mood := ""
var _name: Label
var _badges: HBoxContainer
var _text: RichTextLabel
var _text_box: ScrollContainer
var _pic: TextureRect
var _hint: Label
var _next: Label  # pulsing arrow: shown when the line is fully typed
var _count: Label
var _typing := 0.0
var _full_chars := 0
var _ep_id := ""
var _vo_missing := -1
var _skip: Button
var _ribbon: PanelContainer  # "Previously...", on the first intro beat only


func _ready() -> void:
	add_to_group("voice_listeners")
	Sfx.music("story")
	var kind: String = str(args.get("beats", "intro"))
	_ep_id = str(args.get("episode", ""))
	if _ep_id != "":
		Music.play(Music.mood_for_episode(_ep_id))
	if kind == "prologue":
		_beats = Data.guide.get("prologue", [])
	else:
		var ep := Data.episode(_ep_id)
		_beats = ep.get(kind, [])
	if _beats.is_empty():
		_finish()
		return
	_motion = bool(Save.get_v("motion", true)) and not bool(Save.get_v("low_fx", false))
	clip_contents = true
	var backing := ColorRect.new()
	backing.color = Color(0.1, 0.05, 0.02)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(backing)
	add_child(backing)
	_old = _layer()
	_art = _layer()
	if _motion:
		_weather = Weather.new()
		_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(_weather)
		add_child(_weather)
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -230
	bottom.offset_left = 40
	bottom.offset_right = -40
	bottom.offset_bottom = -26
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN  # long bilingual beats grow upward, not off screen
	bottom.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(bottom)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	bottom.add_child(hb)
	_pic = UI.tex_rect("p_ong_su")
	_pic.custom_minimum_size = Vector2(150, 150)
	hb.add_child(_pic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var head := HFlowContainer.new()  # the badges wrap under the name if there is no room
	head.add_theme_constant_override("h_separation", 14)
	vb.add_child(head)
	_name = UI.label("", 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	head.add_child(_name)
	_badges = HBoxContainer.new()
	_badges.add_theme_constant_override("separation", 8)
	head.add_child(_badges)
	_text_box = ScrollContainer.new()
	_text_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text_box.custom_minimum_size = Vector2(600, TEXT_MIN_H)
	_text_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_text_box)
	_text = UI.rich("", 24)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # height is final before typing ends
	_text.minimum_size_changed.connect(_fit_text)
	_text_box.add_child(_text)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	hb.add_child(side)
	side.custom_minimum_size = Vector2(150, 0)
	var count_row := HBoxContainer.new()
	count_row.alignment = BoxContainer.ALIGNMENT_END
	count_row.add_theme_constant_override("separation", 8)
	_next = UI.label("▼", 22, UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_count = UI.label("", 18, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, false)
	count_row.add_child(_next)
	count_row.add_child(_count)
	side.add_child(count_row)
	_hint = UI.label(Loc.t("tap_continue"), 16, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.custom_minimum_size = Vector2(150, 0)
	side.add_child(_hint)
	# on the way to a battle the button says so and goes all the way there
	var skip := UI.button(Loc.t("btn_skip_story" if _to_battle() else "btn_skip"), _skip_story, Vector2(150, 52))
	if _to_battle():
		UI.primary(skip)
	_skip = skip
	side.add_child(skip)
	_pass_through(bottom)
	var before := StoryBridge.ribbon(_ep_id) if kind == "intro" else ""
	if before != "":
		_add_ribbon(before)
	# keyboard / gamepad: the whole page is the "next line" target (Enter, Space or A), arrows reach Skip
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	# the page covers the Skip button, so the engine's geometric search finds no way between them: link both ways
	for side_id: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_focus_neighbor(side_id, get_path_to(skip))
		skip.set_focus_neighbor(side_id, skip.get_path_to(self))
	focus_next = get_path_to(skip)
	focus_previous = get_path_to(skip)
	skip.focus_next = skip.get_path_to(self)
	skip.focus_previous = skip.get_path_to(self)
	_show(0)
	Sfx.cue(_era_cue())


func _add_ribbon(text: String) -> void:
	_ribbon = PanelContainer.new()
	_ribbon.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_ribbon.offset_left = 40
	_ribbon.offset_right = -40
	_ribbon.offset_top = 16
	var l := UI.label(Loc.t("story_previously") + ": " + text, 19, UI.INDIGO)
	_ribbon.add_child(l)
	add_child(_ribbon)
	_pass_through(_ribbon)


func _layer() -> TextureRect:
	var r := UI.tex_rect("title")
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	UI.full(r)
	add_child(r)
	return r


func _pass_through(n: Node) -> void:
	if n is Control and not n is BaseButton:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_pass_through(c)


func _exit_tree() -> void:
	Sfx.release_ambience(self)


func _era_cue() -> String:
	var era: Variant = Data.episode(_ep_id).get("era", "") if _ep_id != "" else ""
	var name := Loc.pick(era, "vi")
	if "dựng nước" in name:
		return "drum"
	if "hiện đại" in name or "Pháp" in name:
		return "modern"
	return "flute"


func _set_mood(i: int) -> void:
	var kind: String = str(args.get("beats", "intro"))
	var row: Array = SCENERY.get(_ep_id, [])
	var letters := "d" if kind == "prologue" else "l"
	if kind != "prologue" and not row.is_empty():
		letters = row[1 if kind == "outro" else 0]
	var mood := letters[mini(i, letters.length() - 1)]
	if mood == "e" and _mood != "e" and i > 0:
		Sfx.cue("war")
	_mood = mood
	Sfx.ambience(AMBIENCE.get(mood, ""), self)
	if _weather:
		_weather.set_mood(mood)


func _set_art(t: Texture2D) -> void:
	if t == _art.texture and _art.modulate.a > 0.0:
		return  # same painting: let the camera keep moving
	if _fade:
		_fade.kill()
	_old.texture = _art.texture
	_old.modulate.a = _art.modulate.a
	_old_move = _move
	_old_t = _t
	_art.texture = t
	_art.modulate.a = 0.0
	_move = MOVES[_moves_used % MOVES.size()]
	_moves_used += 1
	_t = 0.0
	_frame_art(_art, _move, _t)
	_frame_art(_old, _old_move, _old_t)
	var dur := 0.9 if _motion else 0.35
	_fade = create_tween()
	_fade.tween_property(_art, "modulate:a", 1.0, dur)
	_fade.tween_property(_old, "modulate:a", 0.0, 0.05)


## Zooming about a pivot inside the screen can never uncover an edge.
func _frame_art(r: TextureRect, move: Array, t: float) -> void:
	if not _motion:
		return
	var k := smoothstep(0.0, 1.0, clampf(t / MOVE_SECONDS, 0.0, 1.0))
	r.pivot_offset = size * (move[2] as Vector2).lerp(move[3], k)
	r.scale = Vector2.ONE * lerpf(move[0], move[1], k)


func _show(i: int) -> void:
	_i = i
	if _ribbon:
		_ribbon.visible = i == 0
	var b: Dictionary = _beats[i]
	for cid in b.get("unlock", []):
		Save.unlock_codex(str(cid))
	var art_name := str(b.get("art", ""))
	var t: Texture2D = Fx.tex(art_name)
	if t == null:
		t = Fx.tex(str(Data.episode(_ep_id).get("art", {}).get("card", "title")))
	_set_art(t)
	_set_mood(i)
	var who := str(b.get("who", "ong_su"))
	_pic.texture = Fx.tex("p_" + who)
	_pic.visible = _pic.texture != null
	_name.text = Loc.pick(b.get("name", Data.guide.get("names", {}).get(who, "")))
	_show_badges(b)
	var txt := Loc.both(b.get("text", ""))
	_text.text = txt
	_full_chars = _text.get_total_character_count()
	_text.visible_characters = 0
	_text_box.scroll_vertical = 0
	_typing = 0.0
	_count.text = "%d / %d" % [i + 1, _beats.size()]
	var vo := _vo_path(i)
	_vo_missing = -1
	if Loc.lang == "vi":
		if Sfx._load(vo) == null:
			_vo_missing = i  # web: the recording may still arrive (see voice_ready)
		Sfx.speak(vo)
	else:
		Sfx.stop_voice()


## Truth labels the data gives this beat: its own "kind", else the kinds of the codex cards it
## unlocks (the badge then says it is about the card). No data, no badge.
func beat_kinds(b: Dictionary) -> Array:
	var found: Array = [str(b.get("kind", ""))]
	if found[0] == "":
		for cid in b.get("unlock", []):
			found.append(str(Data.codex.get(str(cid), {}).get("kind", "")))
	return KIND_COLORS.keys().filter(func(k): return k in found)


func _show_badges(b: Dictionary) -> void:
	for c in _badges.get_children():
		_badges.remove_child(c)
		c.queue_free()
	var own := str(b.get("kind", "")) != ""
	for kind: String in beat_kinds(b):
		var text := Loc.t("kind_" + kind)
		if not own:
			text = Loc.t("story_card_badge") + ": " + text
		var l := UI.label(text, 19, KIND_COLORS[kind], HORIZONTAL_ALIGNMENT_LEFT, false)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1.0, 0.97, 0.88)
		box.border_color = KIND_COLORS[kind]
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		box.content_margin_left = 8
		box.content_margin_right = 8
		l.add_theme_stylebox_override("normal", box)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		_badges.add_child(l)


func _fit_text() -> void:
	_text_box.custom_minimum_size.y = clampf(_text.get_combined_minimum_size().y, TEXT_MIN_H, TEXT_MAX_H)


func _vo_path(i: int) -> String:
	return "res://assets/audio/vo/%s_%s%d.mp3" % [_ep_id if _ep_id != "" else "guide", str(args.get("beats", "intro")), i]


## Web: a narration pack was mounted. Speak the current beat if its recording just became available.
func voice_ready() -> void:
	if _vo_missing != _i or _i < 0 or _i >= _beats.size() or Loc.lang != "vi":
		return
	var v: AudioStreamPlayer = Sfx._voice
	if v != null and v.playing:
		return
	if Sfx._load(_vo_path(_i)) != null:
		_vo_missing = -1
		Sfx.speak(_vo_path(_i))


func _process(delta: float) -> void:
	if _art:
		_t += delta
		_old_t += delta
		_frame_art(_art, _move, _t)
		_frame_art(_old, _old_move, _old_t)
	if _text and _text.visible_characters < _full_chars:
		_typing += delta * 70.0
		_text.visible_characters = int(_typing)
	if _next:
		var done: bool = _text.visible_characters >= _full_chars
		_next.modulate.a = (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)) if done else 0.0


## Mouse and touch (touch arrives as an emulated mouse click, so it advances only once).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]:
		_advance()
	elif event.is_action_pressed("ui_cancel") and not event.is_echo():
		_skip_story()  # Esc / gamepad B skips, like the Skip button
	elif event is InputEventJoypadButton and event.is_action_pressed("ui_accept"):
		_advance()


func _advance() -> void:
	if _beats.is_empty():
		return
	if _text.visible_characters < _full_chars:
		_text.visible_characters = _full_chars
		return
	var bar := _text_box.get_v_scroll_bar()
	if bar.value + bar.page < bar.max_value - 1.0:  # capped text: read the rest before the next line
		_text_box.scroll_vertical += int(bar.page * 0.8)
		return
	if _i + 1 < _beats.size():
		_show(_i + 1)
	else:
		_finish()


func _to_battle() -> bool:
	return str(args.get("then", "")) in ["run", "play_next"]


## The Skip button. Heading for a battle, it also jumps over the episode intro that follows the prologue.
## Nothing is lost: the listen screen (Explore) keeps the prologue and every open episode's story.
func _skip_story() -> void:
	if not _to_battle():
		_finish()
		return
	var next_id := str(Data.next_episode()["id"])
	var skipped := _beats.duplicate()
	if str(args.get("then", "")) == "play_next":  # the intro that is jumped over too
		skipped.append_array(Data.episode(next_id).get("intro", []))
	for b: Dictionary in skipped:  # the codex cards of unseen beats still unlock
		for cid in b.get("unlock", []):
			Save.unlock_codex(str(cid))
	if Fx.main != null:
		Fx.main.toast(Loc.t("story_skip_note"), UI.INDIGO)
	Sfx.stop_voice()
	var id := _ep_id if str(args.get("then", "")) == "run" else next_id
	Fx.goto("run", {"episode": id})


func _finish() -> void:
	Sfx.stop_voice()
	var then: String = str(args.get("then", "timeline"))
	match then:
		"run":
			Fx.goto("run", {"episode": _ep_id})
		"results":
			Fx.goto("results", args.get("results", {}))
		"play_next":  # after the prologue: straight into the first unfinished episode
			Fx.goto("story", {"episode": str(Data.next_episode()["id"]), "beats": "intro", "then": "run"})
		"watch":  # story-only mode: intro, then outro, no battle
			Fx.goto("story", {"episode": _ep_id, "beats": "outro", "then": "watched"})
		"watched":
			if not Save.episode_done(_ep_id):
				Save.mark_done(_ep_id, 0)  # unlocks the next episode, earns no stars
			Fx.goto("timeline")
		_:
			Fx.goto("timeline")


## Light weather drawn over the painting (under the text box). Cheap enough for the web build.
class Weather extends Control:
	const COUNT := {"l": 22, "m": 9, "e": 46, "r": 90, "d": 28}
	var _mood := ""
	var _p: Array = []
	var _puff: GradientTexture2D
	var _time := 0.0

	func _init() -> void:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_puff = GradientTexture2D.new()
		_puff.gradient = g
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)

	func set_mood(m: String) -> void:
		if m == _mood:
			return
		_mood = m
		_p.clear()
		for i in int(COUNT.get(m, 0)):
			# x, y are screen fractions; s size/speed factor; a phase
			_p.append({"x": randf(), "y": randf(), "s": randf_range(0.5, 1.3), "a": randf() * TAU})
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 1.2)

	func _process(delta: float) -> void:
		_time += delta
		var v := Vector2.ZERO  # screen fractions per second
		match _mood:
			"l": v = Vector2(0.035, 0.07)
			"m": v = Vector2(0.018, 0.0)
			"e": v = Vector2(0.012, -0.09)
			"r": v = Vector2(-0.12, 1.1)
			"d": v = Vector2(0.006, -0.012)
		for q: Dictionary in _p:
			q["x"] = wrapf(q["x"] + v.x * q["s"] * delta, -0.25, 1.25)
			q["y"] = wrapf(q["y"] + v.y * q["s"] * delta, -0.1, 1.1)
		queue_redraw()

	func _draw() -> void:
		for q: Dictionary in _p:
			var s: float = q["s"]
			var a: float = q["a"]
			var wob := sin(_time * 1.4 + a)
			var at := Vector2(q["x"], q["y"]) * size
			match _mood:
				"l":
					at.x += wob * 18.0
					var dir := Vector2.from_angle(a + _time * s + wob * 0.5) * 12.0 * s
					var side := dir.orthogonal() * 0.45 * (0.35 + absf(sin(_time * 2.0 + a)))
					var col := Color(0.45, 0.58, 0.2).lerp(Color(0.85, 0.55, 0.15), absf(sin(a)))
					draw_colored_polygon(PackedVector2Array([at - dir, at + side, at + dir, at - side]), Color(col, 0.85))
				"m":
					# keep the banks of mist in the lower half so faces stay clear
					at.y = size.y * (0.38 + 0.3 * float(q["y"])) + wob * 6.0
					var box := Vector2(760, 120) * s
					draw_texture_rect(_puff, Rect2(at - box * 0.5, box), false, Color(0.93, 0.95, 0.96, 0.24))
				"e":
					at.x += wob * 14.0
					var glow := 0.55 + 0.45 * sin(_time * 5.0 + a * 3.0)
					draw_texture_rect(_puff, Rect2(at - Vector2.ONE * 8.0 * s, Vector2.ONE * 16.0 * s), false, Color(1.0, 0.45, 0.1, 0.5 * glow))
					draw_circle(at, 1.8 * s, Color(1.0, 0.82, 0.4, 0.5 + 0.5 * glow))
				"r":
					draw_line(at, at + Vector2(-3, 26) * s, Color(0.82, 0.87, 0.95, 0.35), 1.2)
				"d":
					at += Vector2(wob, cos(_time * 0.9 + a)) * 10.0
					draw_circle(at, 1.7 * s, Color(1.0, 0.9, 0.6, 0.25 + 0.3 * absf(wob)))
