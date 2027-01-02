extends Control
## Pick one of three upgrades ("Phúc") after each tide: printed cards (card_face.gd), then Steady / Bold when asked.
## A card shows its picture, its name and the "short" effect with the number large; the whole card is the button. The
## full "desc" is the hint: mouse hover, press and hold, or moving the keyboard / gamepad focus onto the card.
## boons.gd fills owned_tags / rerolls / reroll_cb / opening before the panel is added. Look: docs/ui/10, 2a and 2b.

signal picked(u: Dictionary)

const HudSkin := preload("res://src/game/hud_skin.gd")
const Learn := preload("res://src/core/learn.gd")

const CARD_W := 340.0
const CARD_W_PHONE := 390.0      # three still fit the 1280 canvas
const CARD_H := 380.0
const GAP := 24
const LIFT := 10.0               # the card you are on comes up a little
const TAP_SLOP := 24.0
const RISK_BAND := 92.0          # picture band of a Steady / Bold block
const RISK_PAD := 12.0
const RISK_W := 480.0
const RISK_W_PHONE := 560.0
const DIM := 0.84                # deeper than a page's scrim: the battle and its plates must not compete with the cards
const CROWN := 132.0             # picture band of a card
const KEYCAP := 40.0
const LINK := 40.0               # the chain mark of a card that builds on what you hold
const T_NUMBER := 54
const DONE := 9223372036854775807
const GUARD_MS := 500            # a player still dashing when the wave ends must not pick a card unseen

static var _tall := {}           # block face -> the same with room for the picture band on top
static var _pills := {}          # label boxes of the card's small marks
static var _rings := {}          # focus frame round a whole card
static var _number: RegEx

var choices: Array = []
var owned_tags := {}
var opening := false
var rerolls := 0
var reroll_cb := Callable()      # () -> Array: new choices, [] when none are left
var touchy := false              # run.gd: phone / tablet
var ask_risk := false            # run.gd: after the card, ask steady or bold for the coming wave
var bold := false                # the answer (read in the "picked" handler)
var bold_merit := 0
var learn: bool = Learn.on()     # "Chơi và học": second-language names and the game-rule line
var _guard_until := 0            # 0 once keys and gamepad may pick
var _phone := false
var _big := 1.0                  # card font factor on small screens
var _key_down := -1              # number key pressed after the guard

var _title: Label
var _cards: HBoxContainer
var _hover: Control              # the card under the mouse
var _focus: Control              # the card whose Take button has the focus
var _note: Label
var _press: Control              # the card a tap began on
var _press_at := Vector2.ZERO
var _reroll_btn: Button
var _risk: HBoxContainer         # the second step, once a card is taken
var _taken_card: Dictionary = {}


func _ready() -> void:
	_guard_until = Time.get_ticks_msec() + GUARD_MS
	_phone = touchy or get_window().size.y < 500
	if _phone:  # phones show the 1280x720 canvas at about half size
		_big = maxf(1.0, 130.0 / UI.ACCESS.text_scale())  # a large text setting already counts
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UI.SCRIM, DIM)
	UI.full(dim)
	add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	add_child(c)
	var vb := VBoxContainer.new()
	vb.name = "Body"
	vb.add_theme_constant_override("separation", 14)
	c.add_child(vb)
	var plate := _title_plate(Loc.t("boon_opening" if opening else "choose_upgrade"))
	vb.add_child(plate)
	UI.enter(plate, "fade")
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", GAP)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_cards)
	_fill()
	if learn and choices.any(func(u): return u.has("tags")):
		_note = _line(_bi("boon_mechanic"), UI.T_CAPTION, UI.PAPER)
		vb.add_child(_note)
	if reroll_cb.is_valid():
		_reroll_btn = UI.button_icon("replay", "", _reroll, Vector2(240, 56))
		_reroll_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(_reroll_btn)
		_update_reroll()


func _held() -> bool:
	return Input.is_action_pressed("ui_accept") or (InputMap.has_action("dash") and Input.is_action_pressed("dash"))


## After the guard the first card takes the focus: Enter / Space / gamepad A and the arrows work from there.
func _process(_delta: float) -> void:
	if _guard_until == 0:
		set_process(false)
		return
	if Time.get_ticks_msec() < _guard_until or _held():
		return
	_guard_until = 0
	if _risk != null:
		(_risk.get_child(0) as Button).grab_focus()
		return
	var fo := get_viewport().gui_get_focus_owner()
	if (fo == null or not is_ancestor_of(fo)) and _cards.get_child_count() > 0:
		(_cards.get_child(0).find_child("Take", true, false) as Button).grab_focus()


## Keys 1 / 2 / 3 take a card, on release: the same keys order the troops on the frame they go down.
func _input(event: InputEvent) -> void:
	if _guard_until > 0:
		if event.is_action("ui_accept"):
			get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k == null or k.echo:
		return
	var i := [KEY_1, KEY_2, KEY_3].find(k.physical_keycode)
	if i < 0:
		i = [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(k.physical_keycode)
	if i < 0 or i >= (2 if _risk != null else choices.size()):
		return
	get_viewport().set_input_as_handled()
	if k.pressed:
		_key_down = i
	elif _key_down == i:
		_key_down = -1
		if _risk != null:
			risk_pick(i == 1)
		else:
			_take(choices[i])


func _take(u: Dictionary) -> void:
	if _guard_until == DONE or _risk != null:
		return
	var i := choices.find(u)
	if i >= 0 and i < _cards.get_child_count():
		_farewell(_cards.get_child(i))
	if ask_risk:
		_show_risk(u)
	else:
		_done(u)


func _done(u: Dictionary) -> void:
	_guard_until = DONE  # one pick only
	set_process(false)
	picked.emit(u)


## Step two. The same input guard again, so a double press or tap on "Take" cannot choose unseen. No time limit.
func _show_risk(u: Dictionary) -> void:
	_taken_card = u
	_key_down = -1
	_guard_until = Time.get_ticks_msec() + GUARD_MS
	get_viewport().gui_release_focus()
	var vb := _cards.get_parent()
	_cards.visible = false
	if _reroll_btn != null:
		_reroll_btn.visible = false
	if _note != null:
		_note.visible = false
	_title.text = Loc.t("risk_title")
	_title.get_parent().queue_redraw()
	# the question waits for the chosen card to leave; the input guard is longer than that
	vb.modulate.a = 0.0
	var tw := vb.create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(vb, "modulate:a", 1.0, 0.12)
	_risk = HBoxContainer.new()
	_risk.add_theme_constant_override("separation", GAP)
	_risk.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_risk)
	_risk_block("risk_steady", "jade", "shield", UI.GREEN, UI.GREEN_DEEP)
	_risk_block("risk_bold", "red", "flame", UI.RED, UI.RED_DEEP)
	if Loc.bilingual:  # the other language small under its button: both in one button read as one block
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", GAP)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(row)
		for key in ["risk_steady", "risk_bold"]:
			var text := Loc.pick(Loc._ui.get(key, key), Loc.other()).replace("{merit}", str(bold_merit))
			var l := UI.label(text, _fs(18), UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			l.add_theme_color_override("font_outline_color", UI.INK)
			l.add_theme_constant_override("outline_size", 6)
			l.custom_minimum_size = Vector2(RISK_W_PHONE if _phone else RISK_W, 0)
			row.add_child(l)
	set_process(true)


## A tinted block built like a card: picture band, name, what comes, and on a gold strip what it pays. The words are
## children, so each line has its own weight. It must be in the tree before its faces are read.
func _risk_block(key: String, tone: String, emblem: String, ink: Color, title_ink: Color) -> void:
	var text := Loc.t(key).replace("{merit}", str(bold_merit))
	var b := UI.button("", risk_pick.bind(key == "risk_bold"), Vector2(RISK_W_PHONE if _phone else RISK_W, 190))
	b.accessibility_name = text
	UI.tone(b, tone)
	_risk.add_child(b)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		# pressed keeps a light face: the words on it stay ink
		var face := b.get_theme_stylebox("hover" if state.ends_with("pressed") else state)
		if not _tall.has(face):
			var tall: StyleBox = face.duplicate()
			tall.content_margin_top = RISK_PAD + RISK_BAND
			_tall[face] = tall
		b.add_theme_stylebox_override(state, _tall[face])
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 6)
	b.add_child(words)
	UI.full(words)
	words.offset_left = RISK_PAD
	words.offset_top = RISK_PAD
	words.offset_right = -RISK_PAD
	words.offset_bottom = -RISK_PAD
	words.add_child(CardFace.banner(ink, emblem, 0 if _phone else _risk.get_child_count(), RISK_BAND))
	words.add_child(_gap(true))
	var lines := text.split("\n")
	for i in lines.size():
		var l: Label
		if i == 0:
			l = UI.heading(lines[i], _fs(UI.T_H2), title_ink)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			l = _line(lines[i], 22, UI.INK)
		if i == 2:
			l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
			l.add_theme_stylebox_override("normal", _pill("reward"))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(l)
	words.add_child(_gap(true))
	var fit := func(): b.custom_minimum_size.y = maxf(190.0, words.get_combined_minimum_size().y + RISK_PAD * 2.0)
	words.minimum_size_changed.connect(fit)
	fit.call()
	UI.enter(b, "rise", 0.3)


func _gap(grow: bool) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if grow:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


## Box behind a small line of a card: "special" (rare, duo) or "reward" (what the bold wave pays).
static func _pill(kind: String) -> StyleBoxFlat:
	if not _pills.has(kind):
		var s: StyleBoxFlat
		match kind:
			"special": s = UI.box(UI.GOLD_LIGHT, UI.INK, 16, 2, 12)
			"key": s = UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_S, 2, 0)
			"key_side": s = UI.box(UI.PAPER_SHADE, UI.INK, UI.R_S, 2, 0)
			_: s = UI.box(UI.GOLD_LIGHT, UI.INK, UI.R_S, 2, 10)
		s.content_margin_top = 6.0 if kind == "reward" else 2.0
		s.content_margin_bottom = s.content_margin_top
		_pills[kind] = s
	return _pills[kind]


## Puts a one-line label in its pill, no wider than its words.
func _mark(l: Label, kind: String) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.add_theme_stylebox_override("normal", _pill(kind))
	return l


func risk_pick(take_bold: bool) -> void:
	if Time.get_ticks_msec() < _guard_until:
		return
	bold = take_bold
	_done(_taken_card)


func _fs(size: int) -> int:
	return roundi(size * _big)


func _fill() -> void:
	_hover = null
	_focus = null
	_press = null
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	for i in choices.size():
		var card := _card(choices[i], i)
		_cards.add_child(card)
		if not UI.ACCESS.reduce_motion():
			card.modulate.a = 0.0
			card.offset_transform_position = Vector2(0, 16)
			card.offset_transform_scale = Vector2(0.92, 0.92)
			_settle(card, UI.T_SLOW, i * 0.03)


func _update_reroll() -> void:
	_reroll_btn.text = Loc.t("boon_reroll") % rerolls
	_reroll_btn.disabled = rerolls <= 0


func _reroll() -> void:
	var next: Array = reroll_cb.call()
	if next.is_empty():
		return
	choices = next
	_fill()
	_update_reroll()
	# keyboard / gamepad players keep a focused button
	if _reroll_btn.disabled:
		var b: Button = _cards.get_child(0).find_child("Take", true, false)
		b.grab_focus()
	else:
		_reroll_btn.grab_focus()


## A boon string in the current language, with the other one behind a slash in bilingual mode.
func _bi(key: String) -> String:
	var a := Loc.t(key)
	if not Loc.bilingual:
		return a
	var b := Loc.pick(Loc._ui.get(key, key), Loc.other())
	return a if b == a else "%s / %s" % [a, b]


## The effect on the face of a card: "short", or the full text of a card without one.
static func effect_text(u: Dictionary, lang := "") -> String:
	return Loc.pick(u.get("short", u.get("desc", "")), lang if lang != "" else Loc.lang).trim_suffix(".")


## The effect cut in three: what stands before its first number, the number with its unit, what follows.
static func split_effect(text: String) -> PackedStringArray:
	if _number == null:
		_number = RegEx.create_from_string("[+\\-×x]?\\d+(?:[.,]\\d+)?(?:%|/giây|/s)?(?: (?:giây|máu|health|nhịp|s)(?![a-zà-ỹ]))?")
	var m := _number.search(text)
	if m == null:
		return PackedStringArray([text, "", ""])
	return PackedStringArray([text.substr(0, m.get_start()).strip_edges().trim_suffix(":"), m.get_string(),
		text.substr(m.get_end()).strip_edges().trim_prefix(",").strip_edges()])


## Everything the face leaves out: the full effect, the schools, what it builds on.
func _hint_text(u: Dictionary) -> String:
	var out := Loc.pick(u.get("desc", ""))
	if learn and Loc.bilingual:
		out += "\n" + Loc.pick(u.get("desc", ""), Loc.other())
	var tags: Array = u.get("tags", [])
	var name_of := func(tag) -> String: return Loc.t("boon_tag_" + str(tag))
	if not tags.is_empty():
		out += "\n" + " + ".join(tags.map(name_of))
	var feeds := _feeds(u)
	if not feeds.is_empty():
		out += "\n" + Loc.t("boon_feeds") % ", ".join(feeds.map(name_of))
	return out


func _feeds(u: Dictionary) -> Array:
	return (u.get("tags", []) as Array).filter(func(tag): return owned_tags.has(tag))


func _title_plate(text: String) -> Control:
	_title = UI.misprint(UI.heading(text, UI.T_H1, UI.PAPER), UI.RED)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var plate := UI.lacquer(_title)
	plate.custom_minimum_size = Vector2(620, 64)
	plate.add_theme_stylebox_override("panel", HudSkin.board(16))   # the same board as the battle behind it
	HudSkin.flush()
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.draw.connect(func(): CardFace.flank(plate, plate.size * 0.5, _title.get_minimum_size().x * 0.5 + 20.0, UI.GOLD, 72.0))
	return plate


func _line(text: String, size: int, color: Color) -> Label:
	return UI.label(text, _fs(size), color, HORIZONTAL_ALIGNMENT_CENTER)


func _card(u: Dictionary, index: int) -> Control:
	var rarity := str(u.get("rarity", "common"))
	var pn := PanelContainer.new()
	pn.custom_minimum_size = Vector2(CARD_W_PHONE if _phone else CARD_W, CARD_H)
	pn.add_theme_stylebox_override("panel", CardFace.frame(rarity))
	pn.set_meta("rarity", rarity)
	pn.offset_transform_enabled = true
	pn.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	pn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CardFace.decorate(pn, rarity)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.add_child(vb)
	var crown := CardFace.crown(u, 0, CROWN)
	vb.add_child(crown)
	if not _phone:
		crown.add_child(_keycap(index + 1))
	if not _feeds(u).is_empty():
		crown.add_child(_link())
	if CardFace.lozenges(rarity) > 0:
		var rare := _mark(_line(Loc.t("boon_duo" if rarity == "duo" else "boon_rare"), 18, UI.INK), "special")
		crown.add_child(rare)  # on the picture, so the names of the three cards stay in line
		rare.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 8)
		rare.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var title := UI.heading(Loc.pick(u["name"]), _fs(UI.T_H2), UI.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	if learn and Loc.bilingual:
		vb.add_child(_line(Loc.pick(u["name"], Loc.other()), 18, UI.INK_SOFT))
	vb.add_child(_gap(true))
	var parts := split_effect(effect_text(u))
	for i in 3:
		if parts[i] == "":
			continue
		var l := _line(parts[i], T_NUMBER if i == 1 else (UI.T_H3 if parts[1] == "" else UI.T_BODY), _ink_of(u) if i == 1 else UI.INK)
		if i == 1:
			l.name = "Number"
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.add_theme_constant_override("line_spacing", 0)
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))  # the title face has no strong + % ×
		vb.add_child(l)
	vb.add_child(_gap(true))
	for n: Control in vb.get_children():
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var take := _take_button(u)
	pn.add_child(take)
	for n: Control in [pn, take]:  # the button hides the card from the mouse
		n.mouse_entered.connect(_on_hover.bind(pn, true))
		n.mouse_exited.connect(_on_hover.bind(pn, false))
		n.gui_input.connect(_on_card_input.bind(pn, u))
	take.focus_entered.connect(_on_focus.bind(pn, true))
	take.focus_exited.connect(_on_focus.bind(pn, false))
	return pn


## The whole card as one clear button: it holds the focus and the hint. Its mouse mask is empty, because a tap is
## judged by _on_card_input (guard, slop).
func _take_button(u: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Take"
	b.button_mask = 0
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.accessibility_name = "%s. %s" % [Loc.pick(u["name"]), Loc.pick(u.get("desc", ""))]
	b.set_meta("tip", _hint_text(u))
	for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _ring(false))
	b.add_theme_stylebox_override("focus", _ring(true))
	b.pressed.connect(func(): _take(u))
	return b


## Gold frame outside the card's own red one, so the card with the focus is found at a glance on the dark ground.
static func _ring(on: bool) -> StyleBox:
	if not _rings.has(on):
		if on:
			var s := UI.box(UI.GOLD, UI.GOLD, UI.R_M + 6, 6, 0)
			s.draw_center = false
			s.set_expand_margin_all(CardFace.PAD + 8.0)
			_rings[on] = s
		else:
			_rings[on] = StyleBoxEmpty.new()
	return _rings[on]


## Colour of the big number: the school's ink where it reads on paper.
static func _ink_of(u: Dictionary) -> Color:
	var tags: Array = u.get("tags", [])
	match str(tags[0]) if not tags.is_empty() else "":
		"song": return UI.INDIGO
		"bong": return UI.INK
		"": return UI.GREEN_DEEP
	return UI.RED


## The number key that takes the card, drawn as a key.
func _keycap(digit: int) -> Control:
	var c := Control.new()
	c.name = "Keycap"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = Vector2(8, 8)
	c.size = Vector2(KEYCAP, KEYCAP)
	c.draw.connect(func():
		var f: Font = UI.FONT_STRONG
		var face := Rect2(0, 0, KEYCAP, KEYCAP - 4.0)
		c.draw_style_box(_pill("key_side"), Rect2(0, 4, KEYCAP, KEYCAP - 4.0))
		c.draw_style_box(_pill("key"), face)
		var base := face.get_center().y + (f.get_ascent(UI.T_H3) - f.get_descent(UI.T_H3)) * 0.5
		c.draw_string(f, Vector2(0, base), str(digit), HORIZONTAL_ALIGNMENT_CENTER, KEYCAP, UI.T_H3, UI.INK))
	return c


## Two links of a chain on the lower edge of the picture: this card builds on one you hold.
func _link() -> Control:
	var c := Control.new()
	c.name = "Link"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.offset_left = -LINK - 8.0
	c.offset_top = -LINK - 8.0
	c.offset_right = -8.0
	c.offset_bottom = -8.0
	c.draw.connect(func():
		var mid := c.size * 0.5
		c.draw_circle(mid, LINK * 0.5, UI.INK, true, -1.0, true)
		c.draw_circle(mid, LINK * 0.5 - 2.0, UI.WASH_JADE, true, -1.0, true)
		for dir: float in [-1.0, 1.0]:
			var ring := PackedVector2Array()
			for i in 25:
				var a := TAU * i / 24.0
				var p := Vector2(cos(a) * 4.0 + signf(cos(a)) * 3.5, sin(a) * 4.0)
				ring.append(mid + (p + Vector2(dir * 5.0, 0)).rotated(-PI / 4))
			c.draw_polyline(ring, UI.GREEN_DEEP, 3.0, true))
	return c


# ---- the card you are on --------------------------------------------------------------------------

func _on_hover(card: Control, on: bool) -> void:
	if on:
		_hover = card
	elif _hover == card:
		_hover = null
	_light()


func _on_focus(card: Control, on: bool) -> void:
	if on:
		_focus = card
	elif _focus == card:
		_focus = null
	_light()


## One card at most is lit: the mouse wins over the keyboard focus. The frames share their margins, so nothing moves.
func _light() -> void:
	var hot := _hover if _hover != null else _focus
	for card: Control in _cards.get_children():
		var on := card == hot
		if on != card.has_meta("lit"):
			card.set_meta("lit", true if on else null)  # null removes it
			_lift(card, on)


func _lift(card: Control, on: bool) -> void:
	card.add_theme_stylebox_override("panel", CardFace.frame(str(card.get_meta("rarity")), on))
	_settle(card, UI.T_FAST)


## Glide to the rest pose from wherever the card is now (being dealt, lifted, let go).
func _settle(card: Control, secs: float, delay := 0.0) -> void:
	if card.has_meta("tw"):
		(card.get_meta("tw") as Tween).kill()
		card.remove_meta("tw")
	if UI.ACCESS.reduce_motion() or not card.is_inside_tree():
		return
	var tw := card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	card.set_meta("tw", tw)
	tw.tween_property(card, "modulate:a", 1.0, secs).set_delay(delay)
	tw.tween_property(card, "offset_transform_scale", Vector2.ONE, secs).set_delay(delay)
	tw.tween_property(card, "offset_transform_position", Vector2(0, -LIFT if card.has_meta("lit") else 0.0), secs).set_delay(delay)


## A tap anywhere on a card takes it, but only a tap that began after the guard: a thumb may still be on "dash".
func _on_card_input(event: InputEvent, card: Control, u: Dictionary) -> void:
	var e := event as InputEventMouseButton
	if e == null or e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		_press = card if _guard_until == 0 else null
		_press_at = e.global_position
	elif _press == card:
		_press = null
		var take := card.find_child("Take", true, false)
		if bool(take.get_meta("hold_fired", false)):
			return  # a long press asked for the full text
		if e.global_position.distance_to(_press_at) < TAP_SLOP:
			_take(u)


## The chosen card stays a moment over whatever comes next, gets its seal and lifts away. Never blocks input:
## it hangs beside the panel, deaf to the mouse and the focus, and frees itself.
func _farewell(card: Control) -> void:
	if not is_inside_tree():
		return
	var at := card.get_global_rect()
	if card.has_meta("tw"):
		(card.get_meta("tw") as Tween).kill()
	var ghost := Control.new()
	ghost.name = "Farewell"
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.z_index = z_index
	ghost.theme = theme
	UI.full(ghost)
	get_parent().add_child(ghost)
	for n: Control in [card] + card.find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.focus_mode = Control.FOCUS_NONE
	card.modulate.a = 1.0
	card.offset_transform_scale = Vector2.ONE
	card.reparent(ghost, false)
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.size = at.size
	card.global_position = at.position
	var words := Loc.t("boon_taken").replace(" ", "\n")
	if Loc.bilingual:
		words = "%s\n%s" % [Loc.t("boon_taken"), Loc.pick(Loc._ui.get("boon_taken", ""), Loc.other())]
	var seal := UI.seal(words, 150 if _phone else 120)
	ghost.add_child(seal)
	seal.size = seal.custom_minimum_size
	seal.global_position = at.end - seal.size - Vector2(20, 16)
	UI.stamp(seal)
	var calm: bool = UI.ACCESS.reduce_motion()
	var out := 0.12 if calm else 0.22
	var tw := ghost.create_tween()
	tw.tween_interval(0.3 if calm else 0.45)
	tw.tween_property(ghost, "modulate:a", 0.0, out)
	if not calm:
		tw.parallel().tween_property(ghost, "position:y", ghost.position.y - 16.0, out)
	tw.tween_callback(ghost.queue_free)
