extends Control
## Illustrated story beats (visual-novel style) with optional narration. Source:
##   args.beats == "prologue"  -> Data.guide["prologue"]
##   args.beats == "intro"/"outro" -> episode["intro"/"outro"]
## args.then: "run" | "results" | "timeline"

var args: Dictionary = {}
var _beats: Array = []
var _i := 0
var _art: TextureRect
var _name: Label
var _text: RichTextLabel
var _pic: TextureRect
var _hint: Label
var _next: Label  # pulsing arrow: shown when the line is fully typed
var _count: Label
var _typing := 0.0
var _full_chars := 0
var _ep_id := ""


func _ready() -> void:
	Sfx.music("story")
	var kind: String = str(args.get("beats", "intro"))
	_ep_id = str(args.get("episode", ""))
	if kind == "prologue":
		_beats = Data.guide.get("prologue", [])
	else:
		var ep := Data.episode(_ep_id)
		_beats = ep.get(kind, [])
	if _beats.is_empty():
		_finish()
		return
	_art = UI.tex_rect("title")
	UI.full(_art)
	add_child(_art)
	var vign := ColorRect.new()
	vign.color = Color(0, 0, 0, 0.0)
	UI.full(vign)
	add_child(vign)
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -230
	bottom.offset_left = 40
	bottom.offset_right = -40
	bottom.offset_bottom = -26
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
	_name = UI.label("", 26, UI.RED)
	vb.add_child(_name)
	_text = UI.rich("", 24)
	_text.custom_minimum_size = Vector2(600, 100)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_text)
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
	side.add_child(UI.button(Loc.t("btn_skip"), _finish, Vector2(150, 52)))
	_show(0)


func _show(i: int) -> void:
	_i = i
	var b: Dictionary = _beats[i]
	for cid in b.get("unlock", []):
		Save.unlock_codex(str(cid))
	var art_name := str(b.get("art", ""))
	var t: Texture2D = Fx.tex(art_name)
	if t == null:
		t = Fx.tex(str(Data.episode(_ep_id).get("art", {}).get("card", "title")))
	_art.texture = t
	var who := str(b.get("who", "ong_su"))
	_pic.texture = Fx.tex("p_" + who)
	_pic.visible = _pic.texture != null
	_name.text = Loc.pick(b.get("name", Data.guide.get("names", {}).get(who, "")))
	var txt := Loc.both(b.get("text", ""))
	_text.text = txt
	_full_chars = _text.get_total_character_count()
	_text.visible_characters = 0
	_typing = 0.0
	_count.text = "%d / %d" % [i + 1, _beats.size()]
	var vo := "res://assets/audio/vo/%s_%s%d.mp3" % [_ep_id if _ep_id != "" else "guide", str(args.get("beats", "intro")), i]
	if Loc.lang == "vi":
		Sfx.speak(vo)
	else:
		Sfx.stop_voice()
	_art.modulate = Color(1, 1, 1, 0)
	create_tween().tween_property(_art, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	if _text and _text.visible_characters < _full_chars:
		_typing += delta * 70.0
		_text.visible_characters = int(_typing)
	if _next:
		var done: bool = _text.visible_characters >= _full_chars
		_next.modulate.a = (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)) if done else 0.0


func _unhandled_input(event: InputEvent) -> void:
	var go := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go = true
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER]:
		go = true
	elif event is InputEventScreenTouch and event.pressed:
		go = true
	if not go or _beats.is_empty():
		return
	if _text.visible_characters < _full_chars:
		_text.visible_characters = _full_chars
		return
	if _i + 1 < _beats.size():
		_show(_i + 1)
	else:
		_finish()


func _finish() -> void:
	Sfx.stop_voice()
	var then: String = str(args.get("then", "timeline"))
	match then:
		"run":
			Fx.goto("run", {"episode": _ep_id})
		"results":
			Fx.goto("results", args.get("results", {}))
		"watch":  # story-only mode: intro, then outro, no battle
			Fx.goto("story", {"episode": _ep_id, "beats": "outro", "then": "watched"})
		"watched":
			if not Save.episode_done(_ep_id):
				Save.mark_done(_ep_id, 0)  # unlocks the next episode, earns no stars
			Fx.goto("timeline")
		_:
			Fx.goto("timeline")
