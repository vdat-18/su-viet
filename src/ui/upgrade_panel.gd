extends Control
## Pick one of three upgrades ("Phúc") after each tide. Boon cards (they carry "tags") show tag chips and notes;
## boons.gd fills owned_tags / rerolls / reroll_cb / opening before the panel is added.

signal picked(u: Dictionary)

const CARD_W := 300.0
const CARD_W_BIG := 390.0        # phones: three still fit the 1280 canvas
const GUARD_MS := 500            # a player still dashing when the wave ends must not pick a card unseen
const TAG_COLORS := {"lua": Color("a3361c"), "song": Color("2b3a67"), "trong": Color("705314"), "bong": Color("4a3268")}

var choices: Array = []
var owned_tags := {}
var opening := false
var rerolls := 0
var reroll_cb := Callable()      # () -> Array: new choices, [] when none are left
var touchy := false              # run.gd: phone / tablet
var ask_risk := false            # run.gd: after the card, ask steady or bold for the coming wave
var bold := false                # the answer (read in the "picked" handler)
var bold_merit := 0
var _guard_until := 0            # 0 once keys and gamepad may pick
var _big := 1.0                  # card font factor on small screens
var _key_down := -1              # number key pressed after the guard

var _cards: HBoxContainer
var _reroll_btn: Button
var _risk: HBoxContainer         # the second step, once a card is taken
var _taken_card: Dictionary = {}


func _ready() -> void:
	_guard_until = Time.get_ticks_msec() + GUARD_MS
	if touchy or get_window().size.y < 500:  # phones show the 1280x720 canvas at about half size
		_big = maxf(1.0, 130.0 / UI.ACCESS.text_scale())  # a large text setting already counts
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.01, 0.7)
	UI.full(dim)
	add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	add_child(c)
	var vb := VBoxContainer.new()
	vb.name = "Body"
	vb.add_theme_constant_override("separation", 14)
	c.add_child(vb)
	var t := UI.label(Loc.t("boon_opening" if opening else "choose_upgrade"), 38, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_color_override("font_outline_color", UI.INK)
	t.add_theme_constant_override("outline_size", 10)
	vb.add_child(t)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 20)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_cards)
	_fill()
	if reroll_cb.is_valid():
		_reroll_btn = UI.button("", _reroll, Vector2(320, 56))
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
	if not ask_risk:
		_done(u)
	elif _risk == null:
		_show_risk(u)


func _done(u: Dictionary) -> void:
	_guard_until = 9223372036854775807  # one pick only
	set_process(false)
	picked.emit(u)


## Step two. The same input guard again, so a double press or tap on "Take" cannot choose unseen. No time limit.
func _show_risk(u: Dictionary) -> void:
	_taken_card = u
	_key_down = -1
	_guard_until = Time.get_ticks_msec() + GUARD_MS
	get_viewport().gui_release_focus()
	var vb := _cards.get_parent()
	for n: Control in vb.get_children():
		n.visible = false
	var t := UI.label(Loc.t("risk_title"), 38, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_color_override("font_outline_color", UI.INK)
	t.add_theme_constant_override("outline_size", 10)
	vb.add_child(t)
	_risk = HBoxContainer.new()
	_risk.add_theme_constant_override("separation", 24)
	_risk.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_risk)
	for b: Button in [UI.button(Loc.t("risk_steady"), risk_pick.bind(false), Vector2(440, 150)),
			UI.button(Loc.t("risk_bold").replace("{merit}", str(bold_merit)), risk_pick.bind(true), Vector2(440, 150))]:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", _fs(22))
		_risk.add_child(b)
	if Loc.bilingual:  # the other language small under its button: both in one button read as one block
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(row)
		for key in ["risk_steady", "risk_bold"]:
			var text := Loc.pick(Loc._ui.get(key, key), Loc.other()).replace("{merit}", str(bold_merit))
			var l := UI.label(text, _fs(17), UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			l.custom_minimum_size = Vector2(440, 0)
			row.add_child(l)
	set_process(true)


func risk_pick(take_bold: bool) -> void:
	if Time.get_ticks_msec() < _guard_until:
		return
	bold = take_bold
	_done(_taken_card)


func _fs(size: int) -> int:
	return roundi(size * _big)


func _fill() -> void:
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	for u in choices:
		_cards.add_child(_card(u))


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


func _card(u: Dictionary) -> Control:
	var pn := PanelContainer.new()
	pn.custom_minimum_size = Vector2(CARD_W_BIG if _big > 1.0 else CARD_W, 300)
	var rare: String = str(u.get("rarity", "common"))
	var duo := rare == "duo"
	var col := UI.RED if duo else (UI.GOLD if rare == "rare" else UI.INDIGO)
	pn.add_theme_stylebox_override("panel", UI.box(Color("fbe6b8") if duo else UI.PAPER, col, 16, 8 if duo else 5, 18))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pn.add_child(vb)
	var tags: Array = u.get("tags", [])
	if duo:
		vb.add_child(UI.label(_bi("boon_duo"), _fs(22), UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if not tags.is_empty():
		var chips := HBoxContainer.new()
		chips.alignment = BoxContainer.ALIGNMENT_CENTER
		chips.add_theme_constant_override("separation", 8)
		for tag in tags:
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", UI.box(TAG_COLORS.get(tag, UI.INK), UI.INK, 8, 2, 8))
			chip.add_child(UI.label(_bi("boon_tag_" + str(tag)), _fs(16), UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, false))
			chips.add_child(chip)
		vb.add_child(chips)
	vb.add_child(UI.label(Loc.pick(u["name"]), _fs(28), UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(u["name"], Loc.other()), _fs(18), Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.rich(Loc.both(u["desc"]), _fs(20)))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)
	var feeds: Array = tags.filter(func(tag): return owned_tags.has(tag))
	if not feeds.is_empty():
		var names := ", ".join(feeds.map(func(tag): return Loc.t("boon_tag_" + str(tag))))
		vb.add_child(UI.label(Loc.t("boon_feeds") % names, _fs(17), UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	if not tags.is_empty():
		vb.add_child(UI.label(_bi("boon_mechanic"), _fs(14), Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	var take := UI.button(Loc.t("btn_take"), _take.bind(u))
	take.name = "Take"
	vb.add_child(take)
	return pn
