extends Control
## "Điều khiển" (route "keymap"): rebind keys and gamepad buttons, presets, touch-control options.
## Works with keyboard and gamepad alone: pick a box (Enter / A), a visible prompt says "press the new key",
## Esc (or gamepad B for a key box) cancels. Esc itself can never be bound; pause always keeps it.
## All the logic lives in src/core/keymap.gd.

const Keymap := preload("res://src/core/keymap.gd")
const PAD_LISTEN_SECS := 8.0
const GUARD_SECS := 0.2  # ignore input right after listening starts (the press that opened it)

var args: Dictionary = {}
var data: Dictionary = {}
var _btns: Dictionary = {}  # "action:slot" (slot 2 = gamepad) -> Button
var _listen: Dictionary = {}  # {action, slot} while waiting for a key / button
var _conflict: Dictionary = {}  # {action, slot, code, other} while asking swap / cancel
var _guard := 0.0
var _pad_left := 0.0
var _listen_box: PanelContainer
var _listen_label: Label
var _conf_box: PanelContainer
var _conf_label: Label
var _swap_btn: Button
var _cancel_conf_btn: Button
var _cur_label: Label
var _pad_label: Label
var _preset_btns: Dictionary = {}
var _from: Button  # the box to give focus back to


func _ready() -> void:
	data = Keymap.load_saved()
	var content := UI.page(self, Keymap.text("km_title"), str(args.get("back", "settings")))
	# the two prompts sit above the list so they are always in view
	_listen_box = _prompt_box(content)
	_listen_label = _listen_box.get_child(0).get_child(0)
	(_listen_box.get_child(0).get_child(1) as Button).pressed.connect(_cancel_listen)
	_conf_box = _prompt_box(content, true)
	_conf_label = _conf_box.get_child(0).get_child(0)
	_swap_btn = _conf_box.get_child(0).get_child(1)
	_cancel_conf_btn = _conf_box.get_child(0).get_child(2)
	_swap_btn.pressed.connect(_do_swap)
	_cancel_conf_btn.pressed.connect(_cancel_conflict)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 16)
	sc.add_child(col)
	_build_presets(_section(col, "km_sec_preset"))
	_build_keys(_section(col, "km_sec_keys"))
	var pb := _section(col, "km_sec_pad")
	_pad_label = UI.label("", 22)
	pb.add_child(_pad_label)
	_build_touch(_section(col, "km_sec_touch"))
	_build_p2(_section(col, "cp_keys_title"))  # player 2 keys for co-op battles (src/game/coop.gd, strings coop.json)
	_refresh()


func _section(parent: Control, title_key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var pn := UI.panel(box)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(pn)
	box.add_child(UI.label(Keymap.text(title_key), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	return box


## A hidden panel: label + one button (listening) or two (conflict).
func _prompt_box(parent: Control, conflict: bool = false) -> PanelContainer:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 12)
	h.add_theme_constant_override("v_separation", 8)
	var l := UI.label("", 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(520, 0)
	h.add_child(l)
	if conflict:
		h.add_child(UI.button(Keymap.text("km_swap"), func(): pass, Vector2(150, 56)))
	h.add_child(UI.button(Keymap.text("km_cancel"), func(): pass, Vector2(150, 56)))
	var pn := UI.panel(h)
	pn.visible = false
	parent.add_child(pn)
	return pn


func _build_presets(vb: VBoxContainer) -> void:
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 12)
	fl.add_theme_constant_override("v_separation", 10)
	vb.add_child(fl)
	for p in Keymap.PRESETS:
		var b := UI.button(Keymap.text("km_preset_" + p), func(): _use_preset(p), Vector2(240, 56))
		_preset_btns[p] = b
		fl.add_child(b)
	fl.add_child(UI.button(Keymap.text("km_reset"), _reset, Vector2(240, 56)))
	_cur_label = UI.label("", 22)
	vb.add_child(_cur_label)


func _build_keys(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Keymap.text("km_hint"), 20, Color(UI.INK, 0.85)))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	vb.add_child(g)
	var hd := UI.label(Keymap.text("km_col_action"), 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	hd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(hd)
	for k in ["km_col_key1", "km_col_key2", "km_col_pad"]:
		var h := UI.label(Keymap.text(k), 20, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
		h.custom_minimum_size = Vector2(170, 0)
		g.add_child(h)
	for a in Keymap.ACTIONS:
		var l := UI.label(Keymap.text("km_act_" + a), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(l)
		for slot in 3:
			if slot == 2 and not (a in Keymap.PAD_ACTIONS):
				var sp := Control.new()
				g.add_child(sp)
				continue
			var b := UI.button("", func(): _begin(a, slot), Vector2(170, 56))
			_btns["%s:%d" % [a, slot]] = b
			g.add_child(b)
	vb.add_child(UI.label(Keymap.text("km_locked"), 18, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Keymap.text("km_special_note"), 18, Color(UI.INK, 0.8)))


## Player 2 (co-op): keys only, two slots per action; a short note explains the fixed gamepad and the right Shift / Ctrl.
func _build_p2(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Loc.t("cp_keys_note"), 18, Color(UI.INK, 0.85)))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	vb.add_child(g)
	for a in Keymap.ACTIONS_P2:
		var l := UI.label(Keymap.act_label(a), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(l)
		for slot in 2:
			var b := UI.button("", func(): _begin(a, slot), Vector2(170, 56))
			_btns["%s:%d" % [a, slot]] = b
			g.add_child(b)


func _build_touch(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Keymap.text("km_touch_size"), 22))
	var fl := HBoxContainer.new()
	fl.add_theme_constant_override("separation", 12)
	vb.add_child(fl)
	var grp := ButtonGroup.new()
	for s in Keymap.TOUCH_SIZES:
		var b := UI.button(Keymap.text("km_size_" + s), func(): pass, Vector2(150, 56))
		b.toggle_mode = true
		b.button_group = grp
		b.button_pressed = Keymap.touch_size() == s
		b.pressed.connect(func(): Keymap.set_touch_size(s))
		fl.add_child(b)
	vb.add_child(UI.label(Keymap.text("km_touch_hand"), 22))
	var hg := ButtonGroup.new()
	for side in ["right", "left"]:
		var b := UI.button(Keymap.text("km_hand_" + side), func(): pass, Vector2(0, 56))
		b.toggle_mode = true
		b.button_group = hg
		b.button_pressed = Keymap.touch_left_handed() == (side == "left")
		b.pressed.connect(func(): Keymap.set_touch_left_handed(side == "left"))
		vb.add_child(b)
	vb.add_child(UI.label(Keymap.text("km_touch_note"), 18, Color(UI.INK, 0.8)))


# ---- display

func _refresh() -> void:
	for a in Keymap.ACTIONS:
		for slot in 2:
			var b: Button = _btns["%s:%d" % [a, slot]]
			b.text = Keymap.key_name(Keymap.key_of(data, a, slot))
			b.disabled = Keymap.is_locked(a, slot)
		if a in Keymap.PAD_ACTIONS:
			(_btns["%s:2" % a] as Button).text = Keymap.pad_name(Keymap.pad_of(data, a))
	for a in Keymap.ACTIONS_P2:
		for slot in 2:
			(_btns["%s:%d" % [a, slot]] as Button).text = Keymap.key_name(Keymap.key_of(data, a, slot))
	var cur := Keymap.detect_preset(data)
	_cur_label.text = Keymap.text("km_current").replace("{0}", Keymap.text("km_preset_" + cur))
	_pad_label.text = "\n".join(PackedStringArray(Keymap.pad_layout_lines(data)))


func _commit() -> void:
	Keymap.save_data(data)
	Keymap.apply(data)
	_refresh()


func _use_preset(p: String) -> void:
	var p2: Dictionary = {}
	for a in Keymap.ACTIONS_P2:
		p2[a] = (data["keys"] as Dictionary).get(a, Keymap.p2_defaults()[a])  # a preset is for player 1: keep player 2's keys
	data = Keymap.preset_data(p)
	(data["keys"] as Dictionary).merge(p2, true)
	_commit()
	Fx.main.toast(Keymap.text("km_preset_" + p))


func _reset() -> void:
	data = Keymap.default_data()
	_commit()
	Fx.main.toast(Keymap.text("km_reset_done"))


# ---- listening

func _begin(action: String, slot: int) -> void:
	if slot < 2 and Keymap.is_locked(action, slot):
		Fx.main.toast(Keymap.text("km_locked_toast"))
		return
	_cancel_conflict(false)
	_listen = {"action": action, "slot": slot}
	_from = _btns["%s:%d" % [action, slot]]
	_guard = GUARD_SECS
	_pad_left = PAD_LISTEN_SECS
	_listen_box.visible = true
	_update_prompt()


func _update_prompt() -> void:
	if _listen.is_empty():
		return
	var act_name := Keymap.act_label(str(_listen["action"]))
	if int(_listen["slot"]) < 2:
		_listen_label.text = Keymap.text("km_listen_key").replace("{0}", act_name)
	else:
		_listen_label.text = Keymap.text("km_listen_pad").replace("{0}", act_name).replace("{1}", str(ceili(_pad_left)))


func _cancel_listen() -> void:
	_listen = {}
	_listen_box.visible = false
	_back_focus()


func _cancel_conflict(refocus: bool = true) -> void:
	_conflict = {}
	_conf_box.visible = false
	if refocus:
		_back_focus()


func _back_focus() -> void:
	if is_instance_valid(_from) and _from.is_inside_tree():
		_from.grab_focus()


func _process(delta: float) -> void:
	if _listen.is_empty():
		return
	_guard = maxf(0.0, _guard - delta)
	if int(_listen["slot"]) == 2:
		_pad_left -= delta
		if _pad_left <= 0.0:
			_cancel_listen()
			return
		_update_prompt()


func _input(e: InputEvent) -> void:
	var is_key := e is InputEventKey
	var is_joy := e is InputEventJoypadButton
	if not (is_key or is_joy) or not e.is_pressed() or (is_key and (e as InputEventKey).echo):
		return
	var code := 0
	if is_key:
		var ke := e as InputEventKey
		code = ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode
	var joy := (e as InputEventJoypadButton).button_index if is_joy else -1
	if not _conflict.is_empty():  # swap / cancel: Esc or B cancels, the rest drives the two buttons
		if code == KEY_ESCAPE or joy == JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			_cancel_conflict()
		return
	if _listen.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _guard > 0.0:
		return
	var slot := int(_listen["slot"])
	if code == KEY_ESCAPE:
		_cancel_listen()
	elif slot < 2:
		if joy == JOY_BUTTON_B:
			_cancel_listen()
		elif is_key:
			_bind_key(code)
	else:
		if code == KEY_DELETE or code == KEY_BACKSPACE:
			_bind_pad(-1)
		elif is_joy:
			_bind_pad(joy)


func _bind_key(code: int) -> void:
	var a := str(_listen["action"])
	var slot := int(_listen["slot"])
	if code == KEY_DELETE or code == KEY_BACKSPACE:
		_result(Keymap.set_key(data, a, slot, 0), a, 0)
		return
	var r := Keymap.set_key(data, a, slot, code)
	if r == "conflict":
		var other := Keymap.key_conflict(data, a, slot, code)
		_ask({"action": a, "slot": slot, "code": code, "other": other}, Keymap.key_name(code))
		return
	_result(r, a, code)


func _bind_pad(btn: int) -> void:
	var a := str(_listen["action"])
	var r := Keymap.set_pad(data, a, btn)
	if r == "conflict":
		var other := Keymap.pad_conflict(data, a, btn)
		_ask({"action": a, "slot": 2, "code": btn, "other": other}, Keymap.pad_name(btn))
		return
	_result(r, a, btn)


func _result(r: String, action: String, code: int) -> void:
	match r:
		"ok":
			_commit()
			var slot := int(_listen["slot"])
			if code < 0 or (slot < 2 and code == 0):
				Fx.main.toast(Keymap.text("km_cleared"))
			else:
				var nm := Keymap.key_name(code) if slot < 2 else Keymap.pad_name(code)
				Fx.main.toast(Keymap.text("km_bound").replace("{0}", nm).replace("{1}", Keymap.act_label(action)))
			_cancel_listen()
		"same":
			_cancel_listen()
		"blocked":
			Fx.main.toast(Keymap.text("km_blocked"))  # stay in the listening state so another key can be tried
		"last":
			Fx.main.toast(Keymap.text("km_last"))
			_cancel_listen()
		"locked":
			Fx.main.toast(Keymap.text("km_locked_toast"))
			_cancel_listen()


func _ask(c: Dictionary, keyname: String) -> void:
	_conflict = c
	_listen_box.visible = false
	_conf_label.text = Keymap.text("km_conflict").replace("{0}", keyname).replace("{1}", Keymap.act_label(str(c["other"])))
	_conf_box.visible = true
	_listen = {}
	_cancel_conf_btn.grab_focus()


func _do_swap() -> void:
	if _conflict.is_empty():
		return
	var a := str(_conflict["action"])
	var slot := int(_conflict["slot"])
	var code := int(_conflict["code"])
	var r := Keymap.set_pad(data, a, code, true) if slot == 2 else Keymap.set_key(data, a, slot, code, true)
	_conf_box.visible = false
	_conflict = {}
	if r == "ok":
		_commit()
	elif r == "last":
		Fx.main.toast(Keymap.text("km_last"))
	_back_focus()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return true
