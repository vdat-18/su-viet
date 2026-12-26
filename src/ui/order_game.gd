extends Control
## "Xếp dòng thời gian": put up to 5 reached episodes in chronological order.
## The correct order is the episode order of index.json (the game's timeline).
## Header, help and end card come from game_shell.gd; the finished row of years stays in view above the end card.

const Shell := preload("res://src/ui/game_shell.gd")
const THUMBS := preload("res://src/ui/thumbs.gd")
const N := 5
const SLOT_H := 206.0
const PIC_H := 72.0
const PIC_H_END := 48.0  # the end card needs the room

var args: Dictionary = {}
var _eps: Array = []       # chosen episodes, in correct order
var _next_i := 0
var _mistakes := 0
var _content: VBoxContainer
var _placed: Label         # "2/5" in the header
var _rail: Control
var _slots: HBoxContainer
var _msg_card: Control
var _msg: RichTextLabel
var _ok: Control
var _bad: Control
var _grid: GridContainer
var _buttons: Dictionary = {}


func _ready() -> void:
	Sfx.music("story")
	_content = Shell.open(self, Loc.t("order_title"), str(args.get("back", "menu")), {"help": Shell.steps([Loc.t("order_help")])})
	var reached: Array = []
	for i in Data.episodes.size():
		var e: Dictionary = Data.episodes[i]
		var any := Save.episode_done(str(e["id"]))
		for c in e.get("codex", []):
			if Save.has_codex(str(c["id"])):
				any = true
				break
		if any:
			reached.append(i)
	if reached.size() < 3:
		Shell.intro(_content, {"steps": [Loc.t("order_need")]})
		return
	reached.shuffle()
	var pick: Array = reached.slice(0, N)
	pick.sort()
	for i in pick:
		_eps.append(Data.episodes[i])
	_placed = Shell.stat(_content, "placed", "scroll", 52)
	_placed.text = "0/%d" % _eps.size()
	if get_viewport_rect().size.y < 600.0 or UI.fs(UI.T_BODY) > 26:  # a low screen or very large text scrolls
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_content.add_child(sc)
		_content = VBoxContainer.new()
		_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.add_child(_content)
	_content.add_theme_constant_override("separation", UI.S3)
	_build_row()
	_build_msg()
	_build_choices()


# ---- the row of years ------------------------------------------------------------------------------

func _build_row() -> void:
	_rail = Control.new()
	_rail.custom_minimum_size = Vector2(0, 32)
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail.draw.connect(_draw_rail)
	_content.add_child(_rail)
	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override("separation", UI.S3)
	_slots.custom_minimum_size = Vector2(0, SLOT_H)
	_slots.sort_children.connect(_rail.queue_redraw)
	_content.add_child(_slots)
	for i in _eps.size():
		var slot := MarginContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_stretch_ratio = 1.0
		var q := UI.heading("?", UI.T_H1, UI.INK_SOFT)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(UI.well(q))
		_slots.add_child(slot)


## A string from the oldest to the newest, one numbered coin over each place.
func _draw_rail() -> void:
	var y := 16.0
	var w := _rail.size.x
	_rail.draw_line(Vector2(0, y), Vector2(w - 8.0, y), UI.INK, 6.0)
	_rail.draw_line(Vector2(2, y), Vector2(w - 10.0, y), UI.RED, 3.0)
	_rail.draw_colored_polygon(PackedVector2Array([Vector2(w, y), Vector2(w - 18.0, y - 10.0), Vector2(w - 18.0, y + 10.0)]), UI.INK)
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	for i in _slots.get_child_count():
		var s: Control = _slots.get_child(i)
		var c := Vector2(s.position.x + s.size.x * 0.5, y)
		var here := i == _next_i
		_rail.draw_circle(c, 16.0, UI.INK, true, -1.0, true)
		_rail.draw_circle(c, 13.5, UI.GOLD if i < _next_i else (UI.RED if here else UI.PAPER_LIGHT), true, -1.0, true)
		var base := y + (font.get_ascent(18) - font.get_descent(18)) * 0.5
		_rail.draw_string(font, Vector2(c.x - 16.0, base), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 32, 18, UI.PAPER_LIGHT if here else UI.INK)


func _fill_slot(i: int, e: Dictionary) -> void:
	var slot := _slots.get_child(i)
	for ch in slot.get_children():
		slot.remove_child(ch)
		ch.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var pic := TextureRect.new()
	pic.texture = _thumb(e, 400)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.name = "Pic"
	pic.custom_minimum_size = Vector2(0, PIC_H)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pic)
	var year := UI.label(Loc.pick(e["year"]), UI.T_CAPTION, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	year.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	vb.add_child(year)
	vb.add_child(UI.label(Loc.pick(e["title"]), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var card := UI.card(vb)
	slot.add_child(card)
	UI.enter(card, "pop")


static func _thumb(e: Dictionary, width: int) -> Texture2D:
	return THUMBS.texture(str((e.get("art", {}) as Dictionary).get("card", "")), width)


# ---- message and choices ---------------------------------------------------------------------------

func _build_msg() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	_ok = UI.mark("ok", 32.0)
	_bad = UI.mark("bad", 32.0)
	for m: Control in [_ok, _bad]:
		m.visible = false
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(m)
	_msg = UI.rich("[b]" + Loc.t("order_help") + "[/b]", UI.T_BODY)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_msg)
	row.custom_minimum_size.y = 60.0
	_msg_card = UI.card(row)
	_content.add_child(_msg_card)


func _say(ok: bool, text: String) -> void:
	_ok.visible = ok
	_bad.visible = not ok
	_msg.text = text


func _build_choices() -> void:
	_grid = GridContainer.new()
	_grid.columns = 3 if get_viewport_rect().size.x >= 1100.0 else 2
	_grid.add_theme_constant_override("h_separation", UI.S3)
	_grid.add_theme_constant_override("v_separation", UI.S3)
	_content.add_child(_grid)
	var shuffled: Array = _eps.duplicate()
	shuffled.shuffle()
	for e in shuffled:
		var b := UI.button(Loc.pick(e["title"]), func(): _pick(e), Vector2(0, 88))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.icon = _thumb(e, 160)
		b.add_theme_constant_override("icon_max_width", 104)
		b.add_theme_constant_override("h_separation", UI.S3)
		_grid.add_child(b)
		_buttons[str(e["id"])] = b


func _pick(e: Dictionary) -> void:
	if _next_i >= _eps.size():
		return
	var want: Dictionary = _eps[_next_i]
	if str(e["id"]) == str(want["id"]):
		Sfx.play("good")
		(_buttons[str(e["id"])] as Button).disabled = true
		_fill_slot(_next_i, e)
		_say(true, "[color=#3f6b3a][b]" + Loc.t("order_right") + "[/b][/color]  " + Loc.pick(e["title"]) + " (" + Loc.pick(e["year"]) + "): " + Loc.pick(e.get("blurb", "")))
		_next_i += 1
		_placed.text = "%d/%d" % [_next_i, _eps.size()]
		Shell.bump(_placed)
		_rail.queue_redraw()
		if _next_i >= _eps.size():
			_finish()
			return
		for b: Button in _grid.get_children():
			if not b.disabled:
				b.grab_focus()
				break
	else:
		_mistakes += 1
		Sfx.play("bad")
		_say(false, "[color=#b8321f][b]" + Loc.t("order_wrong") + "[/b][/color]  " + Loc.pick(want["title"]) + " (" + Loc.pick(want["year"]) + ")")


func _finish() -> void:
	var merit := maxi(1, 6 - _mistakes * 2)
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win")
	_grid.visible = false
	_msg_card.visible = false
	_slots.custom_minimum_size.y = 0.0
	for pic: Control in _slots.find_children("Pic", "TextureRect", true, false):
		pic.custom_minimum_size.y = PIC_H_END
	var learn: Array = []
	for e: Dictionary in _eps:
		learn.append("[b]%s[/b] (%s): %s" % [Loc.pick(e["title"]), Loc.pick(e["year"]), Loc.pick(e.get("blurb", ""))])
	Shell.finish(_content, {"won": true, "head": Loc.t("order_perfect") if _mistakes == 0 else Loc.t("order_done") % _mistakes,
		"seal": Shell.tier(true, false, maxi(N - _mistakes, 0), N), "score": merit, "score_fmt": "%d " + Loc.t("hud_merit"),
		"learn": learn, "buttons": [[Loc.t("review_again"), func(): Fx.goto("order", args), "primary", "Again"]]})
