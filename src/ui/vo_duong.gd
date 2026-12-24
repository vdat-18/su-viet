extends Control
## "Vo duong / How to fight": each weapon's attack, finisher, dash strike, dodge, special, enemy warnings, boon
## families and the boss stake tactic, with looping code-drawn demos. Numbers come from the game's own rules
## (combat_logic.gd, run.gd WEAPONS, boss_moves.gd, boons.json) so they cannot drift. Strings: data/ui/vo_duong.json.
## Args: back (default "explore"), weapon ("cung"/"giao"/"cheo"), topic (one of TOPICS).

const CL := preload("res://src/core/combat_logic.gd")
const Keymap := preload("res://src/core/keymap.gd")
const RUN_PATH := "res://src/game/run.gd"
const MOVES_PATH := "res://src/core/boss_moves.gd"
const BOONS_PATH := "res://src/data/boons.json"
const DASH_T := 0.2   # dash length, mirrors run.gd "dash_t = 0.2" (checked by tests/vo_duong_tests.gd)
const WEAPON_IDS := ["cung", "giao", "cheo"]
const TOPICS := ["attack", "finisher", "strike", "dodge", "special", "telegraph", "boons", "stake"]
const FAMILIES := ["lua", "song", "trong", "bong"]


## The scroll area takes focus; up / down scroll it and only leave it at the top / bottom.
class TextScroll extends ScrollContainer:
	func _gui_input(e: InputEvent) -> void:
		var down := e.is_action_pressed("ui_down", true)
		if not down and not e.is_action_pressed("ui_up", true):
			return
		var before := scroll_vertical
		scroll_vertical += 60 if down else -60
		if scroll_vertical != before:
			accept_event()

	func _draw() -> void:
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), Color("b8321f"), false, 3.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()


## Small looping picture of one move. Flat shapes only.
class Demo extends Control:
	const HERO := Color("2b3a67")
	const FOE := Color("b8321f")
	const GOLD := Color("d9a12b")
	const INK := Color("3b2416")
	const PERIOD := 2.4

	var weapon := "cung"
	var topic := "attack"
	var t := 0.0

	func setup(w: String, tp: String) -> void:
		weapon = w
		topic = tp
		t = 0.0
		if UI.ACCESS.reduce_motion():
			t = PERIOD * 0.55   # one still frame
		set_process(not UI.ACCESS.reduce_motion())
		queue_redraw()

	func _process(delta: float) -> void:
		t = fmod(t + delta, PERIOD)
		queue_redraw()

	func _foe(p: Vector2, r := 16.0) -> void:
		draw_circle(p, r, FOE)
		draw_arc(p, r, 0.0, TAU, 24, INK, 2.0)

	func _hero(p: Vector2) -> void:
		draw_circle(p, 18.0, HERO)
		draw_arc(p, 18.0, 0.0, TAU, 24, INK, 2.0)

	func _bolt(p: Vector2, big := false) -> void:
		draw_line(p - Vector2(26.0 if big else 16.0, 0), p, GOLD if big else INK, 7.0 if big else 4.0)

	func _swing(c: Vector2, r: float, half: float, k: float, col: Color) -> void:
		draw_arc(c, r, -half, -half + 2.0 * half * clampf(k, 0.05, 1.0), 40, col, 8.0)

	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color("e6d2a5"))
		draw_rect(Rect2(Vector2.ZERO, s), INK, false, 2.0)
		var mid := s.y * 0.5
		var k := t / PERIOD
		var hero := Vector2(s.x * 0.2, mid)
		var foe := Vector2(s.x * 0.75, mid)
		match topic:
			"attack":
				var a := fmod(k * 3.0, 1.0)
				if weapon == "cheo":
					foe.x = hero.x + 80.0
					_swing(hero, 62.0, deg_to_rad(80.0), a * 2.0, INK)
				else:
					_bolt(hero.lerp(foe, a) + Vector2(20, 0))
				_foe(foe)
				_hero(hero)
			"finisher":
				var every: int = CL.FINISH[weapon]["every"]
				var i := mini(int(k * every), every - 1)
				var a := fmod(k * every, 1.0)
				var last := i == every - 1
				if weapon == "cheo":
					foe.x = hero.x + 80.0
					_swing(hero, 62.0 * (float(CL.FINISH["cheo"]["radius"]) if last else 1.0), PI if last else deg_to_rad(80.0), a * 1.6, GOLD if last else INK)
				else:
					_bolt(hero.lerp(foe, a) + Vector2(20, 0), last)
				_foe(foe + Vector2(40.0 * a if last else 0.0, 0))
				_hero(hero)
				for n in every:
					var p := Vector2(hero.x - 10.0 + n * 26.0, 20.0)
					draw_circle(p, 9.0, (GOLD if n == every - 1 else HERO) if n <= i else Color(INK, 0.2))
			"strike":
				var dash := clampf(k / 0.35, 0.0, 1.0)
				var p := hero.lerp(Vector2(s.x * 0.6, mid), dash)
				if dash < 1.0:
					for n in 3:
						draw_circle(p - Vector2(24.0 * (n + 1), 0), 14.0 - n * 3.0, Color(HERO, 0.25))
				elif k < 0.75:
					_swing(p, 58.0, deg_to_rad(80.0), (k - 0.35) * 4.0, GOLD)
				_foe(foe)
				_hero(p)
			"dodge":
				var p := hero
				if k > 0.4:
					p = hero + Vector2(0, -46.0 * clampf((k - 0.4) / 0.1, 0.0, 1.0))
				if k < 0.65:
					_bolt(foe.lerp(Vector2(hero.x - 40.0, mid), clampf(k / 0.65, 0.0, 1.0)))
				else:
					_bolt(p.lerp(foe, (k - 0.65) / 0.35) + Vector2(20, 0), true)
				if k > 0.45 and k < 0.75:
					draw_arc(p, 28.0, 0.0, TAU, 32, GOLD, 4.0)
				_foe(foe)
				_hero(p)
			"special":
				var fill := clampf(k / 0.45, 0.0, 1.0) if k < 0.45 else 0.0
				draw_rect(Rect2(16, 14, 200, 14), Color(0, 0, 0, 0.5))
				draw_rect(Rect2(16, 14, 200.0 * fill, 14), GOLD)
				var a := clampf((k - 0.45) / 0.4, 0.0, 1.0)
				var p := hero
				if k >= 0.45:
					if weapon == "cung":
						var arc := deg_to_rad(CL.ARROW_ARC_DEG)
						for i in CL.ARROWS:
							var d := Vector2.from_angle(-arc * 0.5 + arc * i / float(CL.ARROWS - 1))
							var q := hero + d * (30.0 + a * s.x * 0.65)
							draw_line(q - d * 16.0, q, INK, 3.0)
					elif weapon == "giao":
						p = hero.lerp(Vector2(s.x * 0.85, mid), a)
						draw_line(hero, p, Color(GOLD, 0.7), 14.0)
					else:
						var r := 30.0 + a * (mid - 34.0)
						draw_arc(hero, r, 0.0, TAU, 48, GOLD, 10.0 * (1.0 - a) + 2.0)
				_foe(foe)
				_hero(p)
			"telegraph":
				var a := clampf(k / 0.7, 0.0, 1.0)
				var archer := Vector2(s.x * 0.72, mid * 0.5)
				var heavy := Vector2(s.x * 0.62, s.y - 58.0)
				var me := Vector2(s.x * 0.2, mid * 0.5)
				_hero(me)
				if k < 0.7:
					var locked := (1.0 - a) * CL.ARCHER_WIND <= CL.AIM_LOCK
					draw_line(archer, me, Color(FOE, 0.95 if locked else 0.5), 4.0 if locked else 2.0)
					draw_circle(heavy, 48.0 * a, Color(FOE, 0.3))
				draw_arc(heavy, 48.0, 0.0, TAU, 32, FOE, 3.0)
				_foe(archer)
				_foe(heavy, 22.0)
			"boons":
				var f: Font = UI.FONT_STRONG
				var cols := [Color("b8321f"), Color("2b3a67"), Color("d9a12b"), Color("3b2416")]
				var cur := int(k * 4.0) % 4
				for i in 4:
					var c := Vector2(s.x * (0.15 + 0.233 * i), mid - 10.0)
					draw_circle(c, 40.0 if i == cur else 30.0, cols[i])
					var name := Loc.t("boon_tag_" + FAMILIES[i])
					var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
					draw_string(f, c + Vector2(-w * 0.5, 66), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
			"stake":
				var water := 1.0 - clampf((k - 0.25) / 0.45, 0.0, 1.0)
				draw_rect(Rect2(2, mid - 10.0 - 30.0 * water, s.x - 4, s.y - mid + 8.0 + 30.0 * water), Color(HERO, 0.25))
				var stake := Vector2(s.x * 0.5, mid + 24.0)
				for dx in [-16.0, 0.0, 16.0]:
					draw_line(stake + Vector2(dx, 36), stake + Vector2(dx, -14), INK, 6.0)
				var ship := Vector2(lerpf(s.x * 0.85, stake.x + 8.0, clampf(k / 0.6, 0.0, 1.0)), mid + 4.0)
				draw_colored_polygon(PackedVector2Array([ship + Vector2(-44, -10), ship + Vector2(44, -10), ship + Vector2(26, 18), ship + Vector2(-26, 18)]), FOE)
				if k > 0.6:
					draw_arc(ship, 56.0, 0.0, TAU, 32, GOLD, 4.0)
				_hero(Vector2(s.x * 0.15, mid + 4.0))


var args: Dictionary = {}
var weapon := "cung"
var topic := "attack"
var _weapon_btns: Dictionary = {}
var _topic_btns: Dictionary = {}
var _demo: Demo
var _scroll: TextScroll
var _lines: VBoxContainer
var _weapons: Dictionary = {}


func _ready() -> void:
	_weapons = (load(RUN_PATH) as GDScript).get_script_constant_map()["WEAPONS"]
	weapon = str(args.get("weapon", Save.get_v("weapon", "cung")))
	if not WEAPON_IDS.has(weapon):
		weapon = "cung"
	topic = str(args.get("topic", "attack"))
	if not TOPICS.has(topic):
		topic = "attack"
	var content := UI.page(self, Loc.t("vd_title"), str(args.get("back", "explore")))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	content.add_child(top)
	var group := ButtonGroup.new()
	for id in WEAPON_IDS:
		var b := UI.button(Loc.t("w_" + id), set_weapon.bind(id), Vector2(180, 60))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == weapon
		top.add_child(b)
		_weapon_btns[id] = b
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	content.add_child(body)
	var side := ScrollContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(side)
	var menu := VBoxContainer.new()
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(menu)
	var tg := ButtonGroup.new()
	for id in TOPICS:
		var b := UI.button(Loc.t("vd_t_" + id), show_topic.bind(id), Vector2(0, 58))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.toggle_mode = true
		b.button_group = tg
		menu.add_child(b)
		_topic_btns[id] = b
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	_demo = Demo.new()
	_demo.custom_minimum_size = Vector2(0, 190)
	_demo.clip_contents = true
	_demo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_demo)
	_scroll = TextScroll.new()
	_scroll.focus_mode = Control.FOCUS_ALL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_scroll)
	_lines = VBoxContainer.new()
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines.add_theme_constant_override("separation", 6)
	_scroll.add_child(_lines)
	show_topic(topic)
	(_topic_btns[topic] as Button).grab_focus.call_deferred()


func set_weapon(id: String) -> void:
	weapon = id
	show_topic(topic)


func show_topic(id: String) -> void:
	topic = id
	(_topic_btns[id] as Button).set_pressed_no_signal(true)
	for ch in _lines.get_children():
		_lines.remove_child(ch)
		ch.queue_free()
	for line in lines_for(id, weapon):
		_lines.add_child(UI.label(str(line[0]), int(line[1]), line[2]))
	_scroll.scroll_vertical = 0
	_demo.setup(weapon, id)


static func num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else String.num(v, 2)


## [[text, size, colour], ...] for a string key; bilingual mode adds the other language underneath.
func _say(out: Array, key: String, a: Array = [], col: Color = UI.INK) -> void:
	var main := Loc.t(key)
	out.append([main % a if not a.is_empty() else main, 22, col])
	if Loc.bilingual:
		var o := Loc.pick(Loc.get("_ui").get(key, {}), Loc.other())
		if o != "":
			out.append([o % a if not a.is_empty() else o, 18, Color(UI.INK, 0.65)])


func _key_text(data: Dictionary, action: String, extra: String = "") -> String:
	var names: PackedStringArray = []
	for slot in 2:
		var c := Keymap.key_of(data, action, slot)
		if c != 0:
			names.append(Keymap.key_name(c))
	if extra != "":
		names.append(extra)
	return " / ".join(names)


func _pad_text(data: Dictionary, action: String) -> String:
	var b := Keymap.pad_of(data, action)
	if action == "special":
		return "RT" if b < 0 else "RT / " + Keymap.pad_name(b)
	return Keymap.pad_name(b)


## Keyboard, gamepad and touch lines for the actions a topic uses.
func _controls(out: Array, actions: Array) -> void:
	var data := Keymap.load_saved()
	var keys: PackedStringArray = []
	var pads: PackedStringArray = []
	var touch: PackedStringArray = []
	for a in actions:
		var mouse := ""
		if a == "attack":
			mouse = Loc.t("vd_mouse_l")
		elif a == "stake":
			mouse = Loc.t("vd_mouse_r")
		elif a == "special":
			mouse = Loc.t("vd_mouse_r_nostake")
		keys.append(_key_text(data, a, mouse))
		pads.append(_pad_text(data, a))
		touch.append(Loc.t("tc_" + a))
	var two := actions.size() > 1
	out.append([Loc.t("vd_keys") % (Loc.t("vd_dash_then") % [keys[0], keys[1]] if two else keys[0]), 20, UI.INDIGO])
	out.append([Loc.t("vd_pad") % (Loc.t("vd_dash_then") % [pads[0], pads[1]] if two else pads[0]), 20, UI.INDIGO])
	out.append([Loc.t("vd_touch") % (Loc.t("vd_t_dash_then") % [touch[0], touch[1]] if two else Loc.t("vd_t_btn") % touch[0]), 20, UI.INDIGO])


func lines_for(id: String, w: String) -> Array:
	var out: Array = []
	var f: Dictionary = CL.FINISH[w]
	var wd: Dictionary = _weapons[w]
	match id:
		"attack":
			if bool(wd["melee"]):
				_say(out, "vd_attack_melee", [int(wd["dmg"]), num(wd["rate"])])
			elif int(wd["pierce"]) == 0:
				_say(out, "vd_attack_ranged_one", [int(wd["dmg"]), num(wd["rate"])])
			else:
				_say(out, "vd_attack_ranged", [int(wd["dmg"]), num(wd["rate"]), int(wd["pierce"])])
			_say(out, "vd_attack_auto")
			_controls(out, ["attack"])
		"finisher":
			_say(out, "vd_finisher", [int(f["every"]), num(f["dmg"])])
			if w == "cheo":
				_say(out, "vd_finisher_knock", [num(f["radius"])])
			else:
				_say(out, "vd_finisher_pierce", [int(f["pierce"])])
			_say(out, "vd_chain", [num(CL.CHAIN_RESET)])
			_controls(out, ["attack"])
		"strike":
			_say(out, "vd_strike", [num(CL.DASH_WINDOW), num(CL.DASH_MUL)])
			if w == "cheo":
				_say(out, "vd_strike_lunge")
			_controls(out, ["dash", "attack"])
		"dodge":
			_say(out, "vd_dodge", [num(DASH_T - CL.DODGE_MIN_DASH_T)])
			_say(out, "vd_counter", [num(CL.COUNTER_TIME), num(CL.COUNTER_MUL)])
			_controls(out, ["dash"])
		"special":
			match w:
				"cung":
					_say(out, "vd_sp_cung", [CL.ARROWS, int(CL.ARROW_ARC_DEG), int(CL.ARROW_DMG)], UI.RED)
				"giao":
					_say(out, "vd_sp_giao", [int(CL.LUNGE_DIST), int(CL.LUNGE_DMG)], UI.RED)
				"cheo":
					_say(out, "vd_sp_cheo", [int(CL.SWEEP_R), int(CL.SWEEP_DMG), int(CL.SWEEP_ERASE_R)], UI.RED)
			_say(out, "vd_meter", [int(CL.METER_MAX), int(CL.GAIN["hit"]), int(CL.GAIN["finisher"]), int(CL.GAIN["kill"]), int(CL.GAIN["dodge"])])
			_say(out, "vd_sp_auto")
			_controls(out, ["special"])
		"telegraph":
			_say(out, "vd_tg_archer", [num(CL.ARCHER_WIND), num(CL.AIM_LOCK)])
			_say(out, "vd_tg_heavy", [num(CL.HEAVY_WIND), int(CL.SLAM_R), int(CL.SLAM_DMG), num(CL.SLAM_RECOVER)])
			_say(out, "vd_tg_tokens", [CL.tokens("easy"), CL.tokens("normal"), CL.tokens("hard")])
		"boons":
			_say(out, "vd_boon_intro")
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BOONS_PATH))
			var cards: Array = (parsed as Dictionary).get("boons", []) if parsed is Dictionary else []
			for fam in FAMILIES:
				var names: PackedStringArray = []
				for c: Dictionary in cards:
					if str(c.get("rarity", "")) != "duo" and (c["tags"] as Array).has(fam):
						names.append(Loc.pick(c["name"]))
				out.append([Loc.t("vd_boon_family") % [Loc.t("boon_tag_" + fam), names.size(), ", ".join(names)], 22, UI.INK])
		"stake":
			var moves: GDScript = load(MOVES_PATH)
			_say(out, "vd_stake_plant")
			_say(out, "vd_stake_lure")
			_say(out, "vd_stake_stuck", [num(moves.call("stuck_seconds", 1)), num(moves.call("stuck_seconds", 3))])
			_say(out, "vd_stake_drum", [int(moves.get_script_constant_map()["DRUM_INTERRUPT"])])
			_say(out, "vd_stake_history", [], UI.GOLD_TEXT)
			_controls(out, ["stake"])
	if id != "stake":
		_say(out, "vd_note", [], Color(UI.INK, 0.7))
	return out
