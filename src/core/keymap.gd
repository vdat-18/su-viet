extends RefCounted
## Key / gamepad rebinding for the battle, plus the touch-controls options. Preload this file; no class_name.
##
## Data model ("data" dictionary, plain ints and strings so it survives JSON):
##   {"keys": {action: [slot1, slot2]}, "pad": {action: button}}   (0 = empty slot, -1 = no pad button)
## Key codes are physical keycodes (like Fx._setup_input). Pad buttons are JOY_BUTTON_* ints.
## apply(data) rewrites only the keyboard and gamepad-button events of ACTIONS in the InputMap. Mouse buttons
## and stick axes stay as Fx set them, so run.gd needs no change.
## "special" (the battle special): run.gd rebuilds it with Q for every battle, so apply() watches for the battle
## node and applies the saved layout again once it is ready. Right mouse and the right trigger are not rebindable.
##
## Startup:   Keymap.apply_saved()   (after Fx has set up its default actions, i.e. any time after autoloads)
## Save keys: km_keys (Dictionary), km_pad (Dictionary), km_preset (String), km_touch_size ("s"/"m"/"l"),
##            km_touch_hand ("right"/"left")
## Touch API: Keymap.touch_scale() -> float (0.85 / 1.0 / 1.2), Keymap.touch_left_handed() -> bool

const STRINGS := "res://src/data/ui/keymap.json"
const PRESETS := ["wasd", "arrows", "lefty"]
const ESC := KEY_ESCAPE
const TOUCH_SIZES := ["s", "m", "l"]
const TOUCH_SCALE := {"s": 0.85, "m": 1.0, "l": 1.2}
const RUN_SCRIPT := "res://src/game/run.gd"

## Every rebindable action, in the order the screen lists them.
const ACTIONS := ["move_up", "move_down", "move_left", "move_right", "attack", "dash", "stake",
	"cmd_follow", "cmd_hold", "cmd_charge", "pause",
	"special"]  # last: on a clash in an old save the player's earlier binding keeps the key
## Fallbacks for "special" when its default is taken; if all are too, right mouse and the trigger still work.
const SPECIAL_SPARES := [KEY_R, KEY_F, KEY_C, KEY_V, KEY_G, KEY_H, KEY_T]
## Player 2 (local co-op, src/game/coop.gd). Keyboard only here; player 2's gamepad (device 1) is fixed: left stick, X attack, A dash.
## Stored in the same "keys" dictionary as the actions above (old saves without them get the defaults) and conflict-checked
## only against each other (P1 and P2 may both have the arrow keys saved; apply(data, true) drops them from P1 during co-op).
## Shift / Ctrl codes bound to a P2 action mean the RIGHT key (apply sets the key location), and P1 gets the LEFT one.
const ACTIONS_P2 := ["p2_up", "p2_down", "p2_left", "p2_right", "p2_attack", "p2_dash", "p2_special"]
## Actions with a rebindable gamepad button (movement stays on the left stick).
const PAD_ACTIONS := ["attack", "dash", "stake", "cmd_follow", "cmd_hold", "cmd_charge", "pause", "special"]
## Keys that can never be bound to anything (Esc is pause + back, F11 is full screen, Delete / Backspace clear a slot).
const BLOCKED := [KEY_ESCAPE, KEY_F11, KEY_DELETE, KEY_BACKSPACE, KEY_F12, KEY_PRINT]
const PAD_NAMES := ["A", "B", "X", "Y", "Back", "Guide", "Start", "L3", "R3", "LB", "RB", "D-pad up", "D-pad down", "D-pad left", "D-pad right"]

static var _strings: Dictionary = {}


static func text(key: String) -> String:
	if _strings.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
		if p is Dictionary:
			_strings = p
	if not _strings.has(key) and key.begins_with("cp_"):
		return Loc.t(key)  # player 2 strings live in src/data/ui/coop.json
	return Loc.pick(_strings.get(key, key))


# ---- defaults and presets

## No Ctrl here: held together with W of player 1 it is Ctrl+W, and the browser closes the tab.
static func p2_defaults() -> Dictionary:
	return {"p2_up": [KEY_UP, 0], "p2_down": [KEY_DOWN, 0], "p2_left": [KEY_LEFT, 0], "p2_right": [KEY_RIGHT, 0],
		"p2_attack": [KEY_ENTER, KEY_KP_ENTER], "p2_dash": [KEY_SHIFT, KEY_KP_0], "p2_special": [KEY_SLASH, KEY_KP_1]}


static func is_p2(action: String) -> bool:
	return action in ACTIONS_P2


## Label of an action in the keymap screen (P1 strings: keymap.json, P2: coop.json).
static func act_label(action: String) -> String:
	return Loc.t("cp_act_" + action) if is_p2(action) else text("km_act_" + action)


static func default_pad() -> Dictionary:
	return {"attack": JOY_BUTTON_X, "dash": JOY_BUTTON_A, "stake": JOY_BUTTON_B, "pause": JOY_BUTTON_START,
		"cmd_follow": JOY_BUTTON_LEFT_SHOULDER, "cmd_hold": JOY_BUTTON_Y, "cmd_charge": JOY_BUTTON_RIGHT_SHOULDER,
		"special": -1}  # the right trigger always works (run.gd); a button here is an extra


## A preset's keyboard layout. "wasd" is the default (it matches what Fx sets up).
static func preset_data(preset: String) -> Dictionary:
	var k: Dictionary = {}
	match preset:
		"arrows":
			k = {"move_up": [KEY_UP, 0], "move_down": [KEY_DOWN, 0], "move_left": [KEY_LEFT, 0], "move_right": [KEY_RIGHT, 0],
				"attack": [KEY_Z, KEY_X], "dash": [KEY_SPACE, KEY_SHIFT], "stake": [KEY_C, KEY_V]}
		"lefty":
			k = {"move_up": [KEY_I, KEY_UP], "move_down": [KEY_K, KEY_DOWN], "move_left": [KEY_J, KEY_LEFT], "move_right": [KEY_L, KEY_RIGHT],
				"attack": [KEY_F, KEY_G], "dash": [KEY_SPACE, KEY_SHIFT], "stake": [KEY_E, KEY_R]}
		_:
			k = {"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
				"attack": [KEY_J, KEY_K], "dash": [KEY_SPACE, KEY_SHIFT], "stake": [KEY_E, KEY_L]}
	k["cmd_follow"] = [KEY_1, 0]
	k["cmd_hold"] = [KEY_2, 0]
	k["cmd_charge"] = [KEY_3, 0]
	k["pause"] = [ESC, KEY_P]
	k["special"] = [KEY_Q, 0]
	k.merge(p2_defaults())
	return {"keys": k, "pad": default_pad()}


static func default_data() -> Dictionary:
	return preset_data("wasd")


## Name of the preset whose keys equal `data`, or "custom".
static func detect_preset(data: Dictionary) -> String:
	for p in PRESETS:
		if _same_keys(preset_data(p), data):
			return p
	return "custom"


static func _same_keys(a: Dictionary, b: Dictionary) -> bool:
	for act in ACTIONS:
		if _slots(a, act) != _slots(b, act):
			return false
	return true


# ---- reading / editing

static func _slots(data: Dictionary, action: String) -> Array:
	var ks: Dictionary = data.get("keys", {})
	var v: Variant = ks.get(action, [0, 0])
	if v is Array and (v as Array).size() >= 2:
		return [int(v[0]), int(v[1])]
	return [0, 0]


static func key_of(data: Dictionary, action: String, slot: int) -> int:
	return _slots(data, action)[slot]


static func pad_of(data: Dictionary, action: String) -> int:
	return int((data.get("pad", {}) as Dictionary).get(action, -1))


## True when the slot cannot be edited: slot 1 of pause is Esc, always.
static func is_locked(action: String, slot: int) -> bool:
	return action == "pause" and slot == 0


static func key_name(code: int) -> String:
	if code == 0:
		return "-"
	var s := OS.get_keycode_string(code)
	return s if s != "" else "#%d" % code


static func pad_name(btn: int) -> String:
	if btn < 0:
		return "-"
	return PAD_NAMES[btn] if btn < PAD_NAMES.size() else "#%d" % btn


## Whether a key code may be bound at all.
static func key_allowed(code: int) -> bool:
	return code > 0 and not (code in BLOCKED)


## The other action that already uses this key ("" when free). `skip_action`/`skip_slot` is the slot being edited.
static func key_conflict(data: Dictionary, action: String, slot: int, code: int) -> String:
	for a in (ACTIONS_P2 if is_p2(action) else ACTIONS):
		var s := _slots(data, a)
		for i in 2:
			if a == action and i == slot:
				continue
			if s[i] == code:
				return a
	return ""


static func pad_conflict(data: Dictionary, action: String, btn: int) -> String:
	for a in PAD_ACTIONS:
		if a != action and pad_of(data, a) == btn:
			return a
	return ""


## How many keys an action has.
static func key_count(data: Dictionary, action: String) -> int:
	var n := 0
	for c in _slots(data, action):
		if c != 0:
			n += 1
	return n


## Set a key. Returns "ok", "blocked", "locked", "same" (nothing changes), "conflict" (nothing changed, ask the
## player) or "last" (cannot clear the last key). With swap=true a conflict is resolved by giving the other
## action the key this slot had; if that would leave the other action without a key it returns "last" and changes nothing.
static func set_key(data: Dictionary, action: String, slot: int, code: int, swap: bool = false) -> String:
	if is_locked(action, slot):
		return "locked"
	var cur := _slots(data, action)
	if code == cur[slot]:
		return "same"
	if code == 0:  # clear
		if key_count(data, action) <= 1:
			return "last"
		cur[slot] = 0
		(data["keys"] as Dictionary)[action] = cur
		return "ok"
	if not key_allowed(code):
		return "blocked"
	var other := key_conflict(data, action, slot, code)
	if other != "":
		if not swap:
			return "conflict"
		var osl := _slots(data, other)
		var oi := osl.find(code)
		if cur[slot] == 0 and key_count(data, other) <= 1:
			return "last"
		if is_locked(other, oi):
			return "last"
		osl[oi] = cur[slot]
		(data["keys"] as Dictionary)[other] = osl
	cur[slot] = code
	(data["keys"] as Dictionary)[action] = cur
	return "ok"


## Same for a gamepad button (btn -1 clears). "last" when it would leave pause without a button.
static func set_pad(data: Dictionary, action: String, btn: int, swap: bool = false) -> String:
	if not (action in PAD_ACTIONS):
		return "blocked"
	var cur := pad_of(data, action)
	if btn == cur:
		return "same"
	var pad: Dictionary = data["pad"]
	if btn < 0:
		if action == "pause":
			return "last"
		pad[action] = -1
		return "ok"
	var other := pad_conflict(data, action, btn)
	if other != "":
		if not swap:
			return "conflict"
		if other == "pause" and cur < 0:
			return "last"
		pad[other] = cur
	pad[action] = btn
	return "ok"


# ---- validate / serialise

## Fix a data dictionary in place so the game is always playable: every action has a key, pause keeps Esc,
## no key is used twice, pause has a pad button. Missing entries come from the default layout.
static func sanitize(data: Dictionary) -> Dictionary:
	var def := default_data()
	if not (data.get("keys") is Dictionary):
		data["keys"] = {}
	if not (data.get("pad") is Dictionary):
		data["pad"] = {}
	var seen: Dictionary = {}
	for a in ACTIONS + ACTIONS_P2:
		if a == ACTIONS_P2[0]:
			seen = {}  # player 2 keys are only checked against each other
		var s := _slots(data, a)
		var d := _slots(def, a)
		for i in 2:
			if s[i] != 0 and (not key_allowed(s[i]) or seen.has(s[i])) and not (a == "pause" and i == 0 and s[i] == ESC):
				s[i] = 0
		if a == "pause":
			s[0] = ESC
			if s[1] == ESC:
				s[1] = 0
		if s[0] == 0 and s[1] == 0:
			s = d.duplicate()
			for i in 2:
				if seen.has(s[i]):
					s[i] = 0
			if s[0] == 0 and s[1] == 0 and a == "special":  # an old save uses Q elsewhere: take a free key
				for c: int in SPECIAL_SPARES:
					if not seen.has(c):
						s[0] = c
						break
			elif s[0] == 0 and s[1] == 0:
				s[0] = d[0]  # last resort: the default key, even if it is shared
		for c in s:
			if c != 0:
				seen[c] = true
		(data["keys"] as Dictionary)[a] = s
	var pad: Dictionary = data["pad"]
	var used: Dictionary = {}
	for a in PAD_ACTIONS:
		var b := int(pad.get(a, default_pad()[a]))
		if b < 0 or b >= PAD_NAMES.size() or used.has(b):
			b = -1
		if a == "pause" and b < 0:
			b = JOY_BUTTON_START
		if b >= 0:
			used[b] = true
		pad[a] = b
	return data


static func to_dict(data: Dictionary) -> Dictionary:
	return {"keys": (data.get("keys", {}) as Dictionary).duplicate(true), "pad": (data.get("pad", {}) as Dictionary).duplicate(true)}


## Rebuild a data dictionary from anything the save (JSON) may hold: floats become ints, junk is dropped.
static func from_dict(raw: Variant) -> Dictionary:
	var out := default_data()
	if not (raw is Dictionary):
		return out
	var rk: Variant = (raw as Dictionary).get("keys")
	var rp: Variant = (raw as Dictionary).get("pad")
	if rk is Dictionary:
		for a in ACTIONS + ACTIONS_P2:
			var v: Variant = (rk as Dictionary).get(a)
			if v is Array and (v as Array).size() >= 2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
				(out["keys"] as Dictionary)[a] = [int(v[0]), int(v[1])]
	if rp is Dictionary:
		for a in PAD_ACTIONS:
			var v: Variant = (rp as Dictionary).get(a)
			if v is float or v is int:
				(out["pad"] as Dictionary)[a] = int(v)
	return sanitize(out)


# ---- InputMap

static func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5 if action == "special" else 0.3)  # 0.5: the trigger, as in run.gd


const MODIFIERS := [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]


## Rewrite the keyboard and gamepad-button events of every action. Mouse and stick events are kept.
## coop = true (a two-player battle): player 1 loses every key player 2 uses (a modifier key becomes the LEFT one) and
## listens to gamepad device 0 only; call apply_saved() when the battle ends to go back to the normal layout.
static func apply(data: Dictionary, coop: bool = false) -> void:
	_watch_battles()
	sanitize(data)
	var p2_codes: Array = []
	if coop:
		for a in ACTIONS_P2:
			p2_codes.append_array(_slots(data, a))
	for a in ACTIONS + ACTIONS_P2:
		_ensure(a)
		for e in InputMap.action_get_events(a):
			if e is InputEventKey or e is InputEventJoypadButton:
				InputMap.action_erase_event(a, e)
		for c in _slots(data, a):
			if c == 0:
				continue
			if coop and not is_p2(a) and c in p2_codes and not (c in MODIFIERS):
				continue
			var ev := InputEventKey.new()
			ev.physical_keycode = c as Key
			if c in MODIFIERS and (is_p2(a) or (coop and c in p2_codes)):
				ev.location = KEY_LOCATION_RIGHT if is_p2(a) else KEY_LOCATION_LEFT
			InputMap.action_add_event(a, ev)
		if a in PAD_ACTIONS and pad_of(data, a) >= 0:
			var jb := InputEventJoypadButton.new()
			jb.button_index = pad_of(data, a) as JoyButton
			if coop:
				jb.device = 0
			InputMap.action_add_event(a, jb)
		if coop and not is_p2(a):
			for e in InputMap.action_get_events(a):
				if e is InputEventJoypadMotion:
					(e as InputEventJoypadMotion).device = 0


static func _watch_battles() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)


static func _on_node_added(n: Node) -> void:
	var s := n.get_script() as Script
	if s != null and s.resource_path == RUN_SCRIPT:
		n.connect("built", _on_battle_ready.bind(n), CONNECT_ONE_SHOT)   # not `ready`: under the cover that comes before run.gd resets "special" to Q


static func _on_battle_ready(run: Node) -> void:
	apply(load_saved(), run.get("coop") != null)


# ---- save

static func load_saved() -> Dictionary:
	return from_dict({"keys": Save.get_v("km_keys"), "pad": Save.get_v("km_pad")})


static func save_data(data: Dictionary) -> void:
	var d := to_dict(sanitize(data))
	Save.set_v("km_keys", d["keys"])
	Save.set_v("km_pad", d["pad"])
	Save.set_v("km_preset", detect_preset(data))


## Co-op battle: apply the saved layout in two-player form (see apply). Leave with apply_saved().
static func apply_coop() -> void:
	apply(load_saved(), true)


## Call once at startup (and nothing else is needed): applies the saved layout. Does nothing harmful when
## nothing was saved (the defaults equal Fx's own).
static func apply_saved() -> void:
	apply(load_saved())


static func reset_saved() -> void:
	Save.d.erase("km_keys")
	Save.d.erase("km_pad")
	Save.d.erase("km_preset")
	Save.set_v("km_preset", "wasd")
	apply(default_data())


# ---- touch controls

static func touch_size() -> String:
	var s := str(Save.get_v("km_touch_size", "m"))
	return s if s in TOUCH_SIZES else "m"


## Multiplier for virtual button radii: 0.85 / 1.0 / 1.2.
static func touch_scale() -> float:
	return float(TOUCH_SCALE[touch_size()])


## True when the stick is on the right and the buttons on the left.
static func touch_left_handed() -> bool:
	return str(Save.get_v("km_touch_hand", "right")) == "left"


static func set_touch_size(s: String) -> void:
	if s in TOUCH_SIZES:
		Save.set_v("km_touch_size", s)


static func set_touch_left_handed(on: bool) -> void:
	Save.set_v("km_touch_hand", "left" if on else "right")


## Text lines describing the gamepad layout (movement on the stick, then each rebindable button).
static func pad_layout_lines(data: Dictionary) -> Array:
	var out: Array = [text("km_pad_stick")]
	for a in PAD_ACTIONS:
		var b := pad_name(pad_of(data, a))
		if a == "special":
			b = "RT" if pad_of(data, a) < 0 else "RT / " + b
		out.append("%s: %s" % [b, text("km_act_" + a)])
	return out
