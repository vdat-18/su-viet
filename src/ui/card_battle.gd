extends Control
## "Binh thu bai" (card battler). Logic: src/core/card_battle_logic.gd, data: src/data/card_battle.json (AI draft).
## Screens: home, campaign map, briefing, battle, result (debrief "Dieu co that" + reward), collection, deck, how to play.
## Battle: tap a card in the hand, then tap a lane (cards without a target: tap the card twice). Keys: left/right pick a
## card, Enter takes it, up/down pick a lane, Enter plays, Esc cancels, E ends the turn, H shows a hint.
## Save keys: cbt_owned {card id: copies}, cbt_deck [card ids], cbt_wins {battle id: victories}, cbt_assist (bool),
## cbt_seen_help (bool), cbt_runs (int).
## Args: back (scene to return to, default "explore"), battle (int, open the briefing of that battle directly).

const CB := preload("res://src/core/card_battle_logic.gd")

const C_TYPE := {"tuong": Color("8a4fa0"), "quan": Color("3f6b3a"), "ke": Color("2b3a67"), "dia": Color("8a6a2a")}
const C_MINE := Color("dbe9c9")
const C_FOE := Color("f0cfc4")
const C_ROW := Color(0.35, 0.22, 0.1, 0.12)


## Drawn battlefield + hand. Emits hand_tap(i) and lane_tap(l).
class Arena extends Control:
	signal hand_tap(i: int)
	signal lane_tap(l: int)
	var st: Dictionary = {}
	var sel := -1
	var cur_h := 0
	var cur_l := 0
	var lane_mode := false
	var hint: Dictionary = {}

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(380, 250)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func geom() -> Dictionary:
		var fh := size.y * 0.6
		var rh := fh / 3.0
		var mid := clampf(size.x * 0.17, 74.0, 150.0)
		var sw := (size.x - mid) / 2.0
		return {"fh": fh, "rh": rh, "mid": mid, "sw": sw, "hy": fh + 6.0, "hh": size.y - fh - 6.0}

	func _font() -> Font:
		var f := get_theme_default_font()
		return f if f != null else ThemeDB.fallback_font

	func _gui_input(e: InputEvent) -> void:
		if st.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var g := geom()
			if e.position.y >= float(g["hy"]):
				var n := (st["hand"][0] as Array).size()
				if n > 0:
					var i := clampi(int(e.position.x / (size.x / maxf(5.0, n))), 0, n - 1)
					cur_h = i
					hand_tap.emit(i)
			elif e.position.y < float(g["fh"]):
				var l := clampi(int(e.position.y / float(g["rh"])), 0, 2)
				cur_l = l
				lane_tap.emit(l)
			accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var n2 := (st["hand"][0] as Array).size()
			if e.is_action("ui_left") or e.is_action("ui_right"):
				var d := -1 if e.is_action("ui_left") else 1
				if (cur_h + d >= 0 and cur_h + d < n2) or lane_mode:
					lane_mode = false
					cur_h = clampi(cur_h + d, 0, maxi(n2 - 1, 0))
					queue_redraw()
					accept_event()
			elif e.is_action("ui_up") or e.is_action("ui_down"):
				if lane_mode:
					cur_l = clampi(cur_l + (-1 if e.is_action("ui_up") else 1), 0, 2)
					queue_redraw()
					accept_event()
			elif e.is_action("ui_accept"):
				if lane_mode:
					lane_tap.emit(cur_l)
				elif n2 > 0:
					hand_tap.emit(cur_h)
				accept_event()
			elif e.is_action("ui_cancel") and (lane_mode or sel >= 0):
				lane_mode = false
				sel = -1
				hand_tap.emit(-1)
				queue_redraw()
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _txt(text: String, pos: Vector2, size_px: int, col: Color, width: float = -1.0, max_lines: int = 2) -> void:
		draw_multiline_string(_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size_px, max_lines, col)

	func _disc(c: Vector2, r: float, col: Color, text: String, fsz: int) -> void:
		draw_circle(c, r, col)
		draw_string(_font(), c + Vector2(-r, fsz * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fsz, Color.WHITE)

	func _unit_box(r: Rect2, u: Variant, side: int, lane: int) -> void:
		var col: Color = C_MINE if side == 0 else C_FOE
		draw_rect(r, col)
		draw_rect(r, Color(0.2, 0.12, 0.05, 0.8), false, 2.0)
		if u == null:
			return
		var c: Dictionary = CB.card(str(u["id"]))
		var fsz := int(clampf(r.size.y * 0.24, 11.0, 20.0))
		_txt(Loc.pick(c["name"]), r.position + Vector2(5, fsz + 2), fsz, Color("2b1a0c"), r.size.x - 10.0, 2)
		var rad := clampf(r.size.y * 0.2, 9.0, 16.0)
		var a := CB.eff_atk(st, side, lane)
		_disc(r.position + Vector2(rad + 3, r.size.y - rad - 2), rad, Color("b8321f"), str(a), int(rad * 1.2))
		_disc(r.position + Vector2(r.size.x - rad - 3, r.size.y - rad - 2), rad, Color("3f6b3a"), str(int(u["hp"])), int(rad * 1.2))
		var tag := ""
		if bool(u["new"]):
			tag = Loc.t("cbt_tag_new")
		elif bool(u["imm"]):
			tag = Loc.t("cbt_tag_dodge")
		if tag != "":
			draw_string(_font(), r.position + Vector2(rad * 2.0 + 8, r.size.y - 5), tag, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - rad * 4.0 - 14.0, maxi(fsz - 3, 10), Color(0.3, 0.2, 0.1))

	func _draw() -> void:
		if st.is_empty():
			return
		var g := geom()
		var rh: float = g["rh"]
		var mid: float = g["mid"]
		var sw: float = g["sw"]
		var fsz := int(clampf(rh * 0.2, 10.0, 17.0))
		var selc: Dictionary = {}
		var hand: Array = st["hand"][0]
		if sel >= 0 and sel < hand.size():
			selc = CB.card(str(hand[sel]))
		for l in 3:
			var y := rh * l
			var row := Rect2(0, y + 1, size.x, rh - 2)
			draw_rect(row, C_ROW)
			var valid := false
			if not selc.is_empty() and CB.needs_lane(selc):
				valid = CB.can_play(st, 0, sel, l) == ""
			_unit_box(Rect2(2, y + 3, sw - 6, rh - 6), st["u"][0][l], 0, l)
			_unit_box(Rect2(sw + mid + 4, y + 3, sw - 6, rh - 6), st["u"][1][l], 1, l)
			var tm: String = st["terr"][0][l]
			var tf: String = st["terr"][1][l]
			var lines: Array = [Loc.t("cbt_lane") % (l + 1)]
			var mt := ""
			if tm != "":
				mt += Loc.t("cbt_terr_" + tm)
			if int(st["trap"][0][l]) > 0:
				mt += (" " if mt != "" else "") + Loc.t("cbt_trap") % int(st["trap"][0][l])
			var ft := ""
			if tf != "":
				ft = Loc.t("cbt_terr_" + tf)
			var mx := sw
			draw_string(_font(), Vector2(mx + 2, y + fsz + 4), lines[0], HORIZONTAL_ALIGNMENT_CENTER, mid, fsz, Color(0.25, 0.15, 0.08))
			if mt != "":
				draw_string(_font(), Vector2(mx + 2, y + rh * 0.55), mt, HORIZONTAL_ALIGNMENT_CENTER, mid, fsz, Color("2e5a2a"))
			if ft != "":
				draw_string(_font(), Vector2(mx + 2, y + rh * 0.85), ft, HORIZONTAL_ALIGNMENT_CENTER, mid, fsz, Color("8a2a1a"))
			if valid:
				draw_rect(row, Color(0.9, 0.7, 0.1, 0.9), false, 3.0)
			if not hint.is_empty() and int(hint.get("lane", -1)) == l and (sel < 0 or int(hint.get("hi", -1)) == sel):
				draw_rect(row.grow(-3), Color(0.15, 0.55, 0.9, 0.9), false, 3.0)
			if lane_mode and cur_l == l and has_focus():
				draw_rect(row.grow(-1), Color("d9a12b"), false, 4.0)
		# hand
		var n := hand.size()
		var hw := size.x / maxf(5.0, n)
		var hy: float = g["hy"]
		var hh: float = g["hh"]
		for i in n:
			var c: Dictionary = CB.card(str(hand[i]))
			var r := Rect2(i * hw + 3, hy + (0.0 if i != sel else -4.0), hw - 6, hh - 2)
			var afford := int(c["cost"]) <= int(st["lu"][0])
			var base: Color = C_TYPE[str(c["type"])]
			draw_rect(r, Color("f8ecd0") if afford else Color("cfc5ac"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 7)), base)
			draw_rect(r, Color("d9a12b") if i == sel else Color(0.2, 0.12, 0.05, 0.85), false, 4.0 if i == sel else 2.0)
			var f2 := int(clampf(hh * 0.15, 10.0, 17.0))
			_disc(r.position + Vector2(14, 22), 12, Color("d9a12b") if afford else Color("8a8070"), str(int(c["cost"])), 15)
			_txt(Loc.pick(c["name"]), r.position + Vector2(30, 14 + f2 * 0.6), f2, Color("2b1a0c"), r.size.x - 34.0, 2)
			var kind := Loc.t("cbt_type_" + str(c["type"]))
			if CB.is_unit(c):
				kind += "  %d / %d" % [int(c["atk"]), int(c["hp"])]
			draw_string(_font(), r.position + Vector2(5, r.size.y - 6), kind, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8.0, maxi(f2 - 1, 10), base)
			if not hint.is_empty() and int(hint.get("hi", -1)) == i:
				draw_rect(r.grow(1), Color(0.15, 0.55, 0.9, 0.95), false, 3.0)
			if has_focus() and not lane_mode and cur_h == i:
				draw_rect(r.grow(2), Color(0.85, 0.6, 0.1, 0.9), false, 2.0)


var args: Dictionary = {}
var s: Dictionary = {}           # battle state
var bi := -1                     # current battle index
var sel := -1                    # selected hand card
var last_result: Dictionary = {}
var seed_n := 1
var _body: VBoxContainer
var _arena: Arena
var _info: Label
var _log: Label
var _foe_l: Label
var _lu_l: Label
var _turn_l: Label
var _hp_me: ProgressBar
var _hp_foe: ProgressBar
var _hp_me_l: Label
var _hp_foe_l: Label
var _end_btn: Button
var _in_battle := false
var _done := false


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("cbt_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_ensure_save()
	if args.has("battle"):
		_show_brief(int(args["battle"]))
	elif not bool(Save.get_v("cbt_seen_help", false)):
		_show_help(true)
	else:
		_show_home()


# ---- save helpers ---------------------------------------------------------------------------------

func _ensure_save() -> void:
	var o: Variant = Save.get_v("cbt_owned", null)
	if not (o is Dictionary) or (o as Dictionary).is_empty():
		Save.set_v("cbt_owned", CB.start_owned())
		Save.set_v("cbt_deck", CB.starter_deck())
	var d: Variant = Save.get_v("cbt_deck", null)
	if not (d is Array) or not CB.deck_errors(d, owned()).is_empty():
		Save.set_v("cbt_deck", CB.fix_deck(d if d is Array else CB.starter_deck(), owned()))


func owned() -> Dictionary:
	var o: Variant = Save.get_v("cbt_owned", {})
	return o if o is Dictionary else {}


func deck() -> Array:
	var d: Variant = Save.get_v("cbt_deck", [])
	return d if d is Array else []


func wins_of(i: int) -> int:
	var w: Variant = Save.get_v("cbt_wins", {})
	return int((w as Dictionary).get(str(CB.battles()[i]["id"]), 0)) if w is Dictionary else 0


func unlocked(i: int) -> bool:
	return i == 0 or wins_of(i - 1) >= 1


func assist() -> bool:
	return bool(Save.get_v("cbt_assist", false))


func _clear() -> void:
	_in_battle = false
	_arena = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(vb: Control, text: String, cb: Callable, primary: bool = false) -> Button:
	var b := UI.button(text, cb, Vector2(0, 60))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if primary:
		UI.primary(b)
	vb.add_child(b)
	return b


func _label_bb(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("cbt_label_true") + "[/color]"
		"disputed": return "[color=#a8761a]" + Loc.t("cbt_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("cbt_label_game") + "[/color]"


## Effect lines of a card in words (from its fx list and traits).
func fx_text(c: Dictionary) -> String:
	var parts: Array = []
	if CB.has_tr(c, "xung"):
		parts.append(Loc.t("cbt_tr_xung"))
	if CB.has_tr(c, "xa"):
		parts.append(Loc.t("cbt_tr_xa"))
	if str(c["type"]) == "dia":
		parts.append(Loc.t("cbt_terr_desc_" + str(c["terr"])))
	for fx in c.get("fx", []):
		var op := str(fx[0])
		var n: int = int(fx[1]) if not (fx[1] is String) else 0
		if op == "starve":
			parts.append(Loc.t("cbt_fx_starve") % [n, int(fx[2]) if fx.size() > 2 else 1])
		elif op == "terrain":
			parts.append(Loc.t("cbt_terr_desc_" + str(fx[1])))
		else:
			var t := Loc.t("cbt_fx_" + op)
			parts.append(t % n if t.contains("%") else t)
	return ". ".join(PackedStringArray(parts))


func card_line(id: String) -> String:
	var c := CB.card(id)
	var st := ""
	if CB.is_unit(c):
		st = "  %d/%d" % [int(c["atk"]), int(c["hp"])]
	return "%s  (%s %d%s)" % [Loc.pick(c["name"]), Loc.t("cbt_lu_short"), int(c["cost"]), st]


# ---- home ---------------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("cbt_intro"), 21, UI.INK))
	var cleared := 0
	for i in CB.battle_count():
		if wins_of(i) >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("cbt_progress") % [cleared, CB.battle_count()], 20, UI.INDIGO))
	var first := _btn(vb, Loc.t("cbt_btn_campaign"), func(): _show_map(), true)
	_btn(vb, Loc.t("cbt_btn_deck"), func(): _show_deck())
	_btn(vb, Loc.t("cbt_btn_collection"), func(): _show_collection())
	_btn(vb, Loc.t("cbt_btn_help"), func(): _show_help(false))
	var ab := _btn(vb, Loc.t("cbt_assist_on") if assist() else Loc.t("cbt_assist_off"), func(): pass)
	ab.pressed.connect(func():
		Save.set_v("cbt_assist", not assist())
		Save.save()
		ab.text = Loc.t("cbt_assist_on") if assist() else Loc.t("cbt_assist_off"))
	vb.add_child(UI.label(Loc.t("cbt_assist_note"), 17, Color(UI.INK, 0.75)))
	vb.add_child(UI.label(Loc.t("cbt_note"), 17, Color(UI.INK, 0.75)))
	first.grab_focus()


# ---- how to play ----------------------------------------------------------------------------------------

func _show_help(first_time: bool) -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("cbt_help_title"), 28, UI.RED))
	for i in range(1, 9):
		vb.add_child(UI.label("%d. %s" % [i, Loc.t("cbt_help_%d" % i)], 20, UI.INK))
	var b := _btn(vb, Loc.t("cbt_help_ok") if first_time else Loc.t("cbt_back_home"), func():
		Save.set_v("cbt_seen_help", true)
		Save.save()
		_show_home(), true)
	b.grab_focus()


# ---- campaign map ---------------------------------------------------------------------------------------

func _show_map() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("cbt_map_intro"), 20, UI.INK))
	var focus: Button = null
	for i in CB.battle_count():
		var b: Dictionary = CB.battles()[i]
		var txt: String
		if unlocked(i):
			var w := wins_of(i)
			var tail := Loc.t("cbt_map_won") % w if w > 0 else Loc.t("cbt_map_new")
			txt = "%d. %s %s  (%s)" % [i + 1, str(b["year"]), Loc.pick(b["name"]), tail]
		else:
			txt = Loc.t("cbt_map_locked") % (i + 1)
		var bt := _btn(vb, txt, func(): _show_brief(i))
		bt.disabled = not unlocked(i)
		if unlocked(i) and (i == CB.battle_count() - 1 or not unlocked(i + 1)):
			focus = bt
	_btn(vb, Loc.t("cbt_back_home"), func(): _show_home())
	if focus:
		focus.grab_focus()


func _show_brief(i: int) -> void:
	if i < 0 or i >= CB.battle_count():
		_show_map()
		return
	_clear()
	bi = i
	var b: Dictionary = CB.battles()[i]
	var vb := _scroll()
	vb.add_child(UI.label("%s  %s" % [str(b["year"]), Loc.pick(b["name"])], 28, UI.RED))
	vb.add_child(UI.label(Loc.pick(b["intro"]), 20, UI.INK))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(b["intro"], Loc.other()), 16, Color(UI.INK, 0.65)))
	vb.add_child(UI.label(Loc.t("cbt_brief_foe") % [Loc.pick(b["foe"]["name"]), Loc.pick(b["foe_tip"])], 19, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("cbt_brief_tip") % Loc.pick(b["tip"]), 19, UI.GREEN))
	vb.add_child(UI.label(Loc.t("cbt_brief_limit") % int(b["limit"]), 18, UI.INK))
	var errs := CB.deck_errors(deck(), owned())
	var go: Button
	if errs.is_empty():
		vb.add_child(UI.label(Loc.t("cbt_brief_deck") % deck().size(), 18, UI.INK))
		go = _btn(vb, Loc.t("cbt_brief_go"), func(): start_battle(i), true)
	else:
		vb.add_child(UI.label(Loc.t("cbt_deck_illegal"), 19, UI.RED))
		go = _btn(vb, Loc.t("cbt_deck_fix"), func():
			Save.set_v("cbt_deck", CB.fix_deck(deck(), owned()))
			Save.save()
			_show_brief(i), true)
	_btn(vb, Loc.t("cbt_btn_deck"), func(): _show_deck(i))
	_btn(vb, Loc.t("cbt_back_map"), func(): _show_map())
	go.grab_focus()


# ---- battle ---------------------------------------------------------------------------------------------

func start_battle(i: int) -> void:
	if i < 0 or i >= CB.battle_count():
		return
	bi = i
	seed_n = int(Save.get_v("cbt_runs", 0)) * 7 + i + 1
	s = CB.new_battle(i, deck(), seed_n, {"assist": assist()})
	sel = -1
	_done = false
	_build_battle()


func _build_battle() -> void:
	_clear()
	_in_battle = true
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	_arena = Arena.new()
	_arena.hand_tap.connect(func(i: int): on_hand(i))
	_arena.lane_tap.connect(func(l: int): on_lane(l))
	row.add_child(_arena)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(250, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	sc.add_child(side)
	_turn_l = UI.label("", 19, UI.RED)
	side.add_child(_turn_l)
	_lu_l = UI.label("", 22, UI.GOLD_TEXT)
	side.add_child(_lu_l)
	_hp_me_l = UI.label("", 16, UI.GREEN)
	side.add_child(_hp_me_l)
	_hp_me = _bar(side, Color("3f6b3a"))
	_hp_foe_l = UI.label("", 16, UI.RED)
	side.add_child(_hp_foe_l)
	_hp_foe = _bar(side, Color("b8321f"))
	_end_btn = UI.primary(UI.button(Loc.t("cbt_end_turn"), func(): end_turn_ui(), Vector2(0, 58)))
	_end_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_end_btn)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	side.add_child(hb)
	var hbtn := UI.button(Loc.t("cbt_hint"), func(): show_hint(), Vector2(0, 56))
	hbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(hbtn)
	var qb := UI.button(Loc.t("cbt_quit"), func(): _show_map(), Vector2(0, 56))
	qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(qb)
	_info = UI.label(Loc.t("cbt_pick"), 16, UI.INK)
	side.add_child(_info)
	_foe_l = UI.label("", 15, UI.INDIGO)
	side.add_child(_foe_l)
	_log = UI.label("", 15, Color(UI.INK, 0.85))
	side.add_child(_log)
	side.add_child(UI.label(Loc.t("cbt_keys"), 14, Color(UI.INK, 0.65)))
	_refresh()
	_arena.grab_focus()


func _bar(parent: Control, col: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(0, 16)
	p.show_percentage = false
	p.add_theme_stylebox_override("fill", UI.box(col, col, 4, 0, 0))
	parent.add_child(p)
	return p


func _refresh() -> void:
	if s.is_empty() or _arena == null:
		return
	_turn_l.text = "%s  %s" % [Loc.pick(CB.battles()[bi]["name"]), Loc.t("cbt_turn") % [mini(int(s["turn"]), int(s["limit"])), int(s["limit"])]]
	_lu_l.text = Loc.t("cbt_lu") % int(s["lu"][0])
	_hp_me.max_value = int(s["max"][0])
	_hp_me.value = maxi(0, int(s["hp"][0]))
	_hp_foe.max_value = int(s["max"][1])
	_hp_foe.value = maxi(0, int(s["hp"][1]))
	_hp_me_l.text = Loc.t("cbt_base_me") % [maxi(0, int(s["hp"][0])), int(s["max"][0])]
	_hp_foe_l.text = Loc.t("cbt_base_foe") % [maxi(0, int(s["hp"][1])), int(s["max"][1])]
	var names: Array = []
	for id in (s["hand"][1] as Array):
		names.append(Loc.pick(CB.card(str(id))["name"]))
	_foe_l.text = Loc.t("cbt_foe_hand") % (", ".join(PackedStringArray(names)) if not names.is_empty() else "-")
	_arena.st = s
	_arena.sel = sel
	_arena.lane_mode = sel >= 0 and CB.needs_lane(CB.card(str((s["hand"][0] as Array)[sel])))
	_arena.queue_redraw()


func _log_lines() -> String:
	var out: Array = []
	for e in (s["ev"] as Array):
		var k := str(e["k"])
		if k == "play" and int(e["side"]) == 1:
			out.append(Loc.t("cbt_ev_foe_play") % [Loc.pick(CB.card(str(e["id"]))["name"]), int(e["lane"]) + 1])
		elif k == "die":
			var nm := Loc.pick(CB.card(str(e["id"]))["name"])
			out.append((Loc.t("cbt_ev_die_me") if int(e["side"]) == 0 else Loc.t("cbt_ev_die_foe")) % [nm, int(e["lane"]) + 1])
		elif k == "base" and int(e["n"]) > 0:
			out.append((Loc.t("cbt_ev_base_me") if int(e["side"]) == 0 else Loc.t("cbt_ev_base_foe")) % int(e["n"]))
		elif k == "trap":
			out.append(Loc.t("cbt_ev_trap") % [int(e["lane"]) + 1, int(e["n"])])
		elif k == "yield":
			out.append(Loc.t("cbt_ev_yield") % Loc.pick(CB.card(str(e["id"]))["name"]))
		elif k == "truce":
			out.append(Loc.t("cbt_ev_truce"))
	if out.size() > 8:
		out = out.slice(out.size() - 8)
	return "\n".join(PackedStringArray(out))


## Tap on hand card i (-1 clears). Cards without a target play on the second tap.
func on_hand(i: int) -> String:
	if s.is_empty() or bool(s["over"]) or _done:
		return "over"
	_arena.hint = {}
	var hand: Array = s["hand"][0]
	if i < 0 or i >= hand.size():
		sel = -1
		_info.text = Loc.t("cbt_pick")
		_refresh()
		return ""
	var c := CB.card(str(hand[i]))
	if sel == i:
		if CB.needs_lane(c):
			sel = -1
			_info.text = Loc.t("cbt_pick")
			_refresh()
			return ""
		return _do_play(i, -1)
	sel = i
	Sfx.play("click")
	_info.text = _card_info(c) + "\n" + (Loc.t("cbt_choose_lane") if CB.needs_lane(c) else Loc.t("cbt_tap_again"))
	_refresh()
	return ""


func on_lane(l: int) -> String:
	if s.is_empty() or bool(s["over"]) or _done:
		return "over"
	_arena.hint = {}
	if sel < 0:
		var mine: Variant = s["u"][0][l]
		var foe: Variant = s["u"][1][l]
		var parts: Array = []
		if mine != null:
			parts.append(Loc.t("cbt_unit_mine") + " " + _unit_info(mine))
		if foe != null:
			parts.append(Loc.t("cbt_unit_foe") + " " + _unit_info(foe))
		_info.text = "\n".join(PackedStringArray(parts)) if not parts.is_empty() else Loc.t("cbt_pick")
		return ""
	var c := CB.card(str((s["hand"][0] as Array)[sel]))
	if not CB.needs_lane(c):
		return _do_play(sel, -1)
	return _do_play(sel, l)


func _do_play(hi: int, lane: int) -> String:
	var c := CB.card(str((s["hand"][0] as Array)[hi]))
	var r := CB.play(s, hi, lane)
	if not bool(r["ok"]):
		_info.text = Loc.t("cbt_err_" + str(r["why"]))
		Sfx.play("bad")
		return str(r["why"])
	Sfx.play("stake" if str(c.get("tg", "")) == "lane" else "good")
	sel = -1
	_info.text = Loc.t("cbt_played") % Loc.pick(c["name"])
	_refresh()
	if bool(s["over"]):
		_finish()
	return ""


func _unit_info(u: Dictionary) -> String:
	var c := CB.card(str(u["id"]))
	return "%s  %d/%d  %s" % [Loc.pick(c["name"]), int(u["atk"]), int(u["hp"]), fx_text(c)]


func _card_info(c: Dictionary) -> String:
	var head := "%s  [%s, %s %d]" % [Loc.pick(c["name"]), Loc.t("cbt_type_" + str(c["type"])), Loc.t("cbt_lu_short"), int(c["cost"])]
	if CB.is_unit(c):
		head += "  %d/%d" % [int(c["atk"]), int(c["hp"])]
	var fx := fx_text(c)
	return head + ("\n" + fx if fx != "" else "")


func show_hint() -> Dictionary:
	if s.is_empty() or bool(s["over"]) or _arena == null:
		return {}
	var a := CB.suggest(s)
	_arena.hint = a
	if a.is_empty():
		_info.text = Loc.t("cbt_hint_end")
	else:
		var c := CB.card(str((s["hand"][0] as Array)[int(a["hi"])]))
		_info.text = Loc.t("cbt_hint_play") % Loc.pick(c["name"]) + ((" " + Loc.t("cbt_hint_lane") % (int(a["lane"]) + 1)) if int(a["lane"]) >= 0 else "")
	_arena.queue_redraw()
	return a


func end_turn_ui() -> void:
	if s.is_empty() or bool(s["over"]) or _done:
		return
	var hp0 := int(s["hp"][0])
	sel = -1
	CB.end_turn(s)
	_arena.hint = {}
	_log.text = _log_lines()
	_info.text = Loc.t("cbt_pick")
	Sfx.play("hurt" if int(s["hp"][0]) < hp0 else "hit")
	_refresh()
	if bool(s["over"]):
		_finish()


# ---- result -------------------------------------------------------------------------------------------

func _finish() -> void:
	_done = true
	_in_battle = false
	last_result = {"won": bool(s["won"]), "why": str(s["why"]), "turns": int(s["turn"]), "hp": int(s["hp"][0])}
	var b: Dictionary = CB.battles()[bi]
	var offers: Array = []
	if bool(s["won"]):
		var w: Dictionary = (Save.get_v("cbt_wins", {}) as Dictionary).duplicate() if Save.get_v("cbt_wins", {}) is Dictionary else {}
		var before := int(w.get(str(b["id"]), 0))
		offers = CB.offers_for(bi, before, owned())
		w[str(b["id"])] = before + 1
		Save.set_v("cbt_wins", w)
	Save.set_v("cbt_runs", int(Save.get_v("cbt_runs", 0)) + 1)
	Save.save()
	_show_result(offers)


func _show_result(offers: Array) -> void:
	_clear()
	var b: Dictionary = CB.battles()[bi]
	var won: bool = bool(last_result["won"])
	var vb := _scroll()
	Sfx.play("win" if won else "lose")
	vb.add_child(UI.label(Loc.t("cbt_win") if won else Loc.t("cbt_lose_" + str(last_result["why"])), 30, UI.GREEN if won else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if won:
		vb.add_child(UI.label(Loc.t("cbt_win_stats") % [int(last_result["turns"]), int(last_result["hp"])], 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		var d: Dictionary = b["debrief"]
		var fb := VBoxContainer.new()
		fb.add_theme_constant_override("separation", 6)
		fb.add_child(UI.label(Loc.t("cbt_debrief"), 22, UI.INDIGO))
		fb.add_child(UI.rich(_label_bb(str(d["label"])), 19))
		fb.add_child(UI.label(Loc.pick(d), 19, UI.INK))
		if Loc.bilingual:
			fb.add_child(UI.label(Loc.pick(d, Loc.other()), 16, Color(UI.INK, 0.65)))
		fb.add_child(UI.label(Loc.t("cbt_caveat") + " " + Loc.pick(d["caveat"]), 17, Color(UI.INK, 0.85)))
		fb.add_child(UI.label(Loc.t("cbt_sources") % "; ".join(PackedStringArray(d["sources"])), 14, Color(UI.INK, 0.7)))
		var pn := UI.panel(fb)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(pn)
		if not offers.is_empty():
			vb.add_child(UI.label(Loc.t("cbt_reward_title"), 22, UI.RED))
			for id in offers:
				var cid: String = id
				var c := CB.card(cid)
				var bt := _btn(vb, card_line(cid) + "\n" + fx_text(c), func(): pick_reward(cid))
				bt.custom_minimum_size = Vector2(0, 72)
		else:
			vb.add_child(UI.label(Loc.t("cbt_reward_none"), 19, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("cbt_lose_hint"), 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var rb := UI.button(Loc.t("cbt_retry"), func(): start_battle(bi), Vector2(200, 60))
	hb.add_child(rb)
	hb.add_child(UI.button(Loc.t("cbt_btn_deck"), func(): _show_deck(bi), Vector2(200, 60)))
	hb.add_child(UI.button(Loc.t("cbt_back_map"), func(): _show_map(), Vector2(200, 60)))
	if won and offers.is_empty():
		rb.grab_focus()


## Take reward card `id`: owned +1; put it in the deck when there is room.
func pick_reward(id: String) -> void:
	var o: Dictionary = owned().duplicate()
	o[id] = int(o.get(id, 0)) + 1
	Save.set_v("cbt_owned", o)
	var d: Array = deck().duplicate()
	if d.size() < CB.DECK_MAX and CB.deck_errors(d + [id], o).is_empty():
		d.append(id)
		Save.set_v("cbt_deck", d)
	Save.save()
	Sfx.play("upgrade")
	if bi + 1 < CB.battle_count():
		_show_brief(bi + 1)
	else:
		_show_map()


# ---- collection and deck --------------------------------------------------------------------------------

func _show_collection() -> void:
	_clear()
	var vb := _scroll()
	var o := owned()
	var have := 0
	for id in CB.collectible():
		if int(o.get(id, 0)) > 0:
			have += 1
	vb.add_child(UI.label(Loc.t("cbt_coll_title") % [have, CB.collectible().size()], 24, UI.RED))
	vb.add_child(UI.label(Loc.t("cbt_game_numbers"), 18, UI.INDIGO))
	for t in ["tuong", "quan", "ke", "dia"]:
		vb.add_child(UI.label(Loc.t("cbt_types_" + t), 22, UI.INDIGO))
		for id in CB.collectible():
			var c := CB.card(str(id))
			if str(c["type"]) != t:
				continue
			var n := int(o.get(id, 0))
			var fb := VBoxContainer.new()
			fb.add_theme_constant_override("separation", 3)
			var head := card_line(str(id)) + "   " + (Loc.t("cbt_owned") % n if n > 0 else Loc.t("cbt_locked"))
			fb.add_child(UI.label(head, 19, UI.INK if n > 0 else Color(UI.INK, 0.55)))
			var fx := fx_text(c)
			if fx != "":
				fb.add_child(UI.label(fx, 16, UI.GREEN))
			fb.add_child(UI.rich(_label_bb(str(c["label"])), 16))
			fb.add_child(UI.label(Loc.pick(c["note"]), 16, Color(UI.INK, 0.9)))
			var pn := UI.panel(fb)
			pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(pn)
	var b := _btn(vb, Loc.t("cbt_back_home"), func(): _show_home())
	b.grab_focus()


func _show_deck(back_brief: int = -1) -> void:
	_clear()
	var vb := _scroll()
	var o := owned()
	var d: Array = deck()
	var errs := CB.deck_errors(d, o)
	vb.add_child(UI.label(Loc.t("cbt_deck_title") % [d.size(), CB.DECK_MIN, CB.DECK_MAX], 24, UI.RED))
	vb.add_child(UI.label(Loc.t("cbt_deck_ok") if errs.is_empty() else Loc.t("cbt_deck_illegal"), 19, UI.GREEN if errs.is_empty() else UI.RED))
	var first: Button = null
	for id in CB.collectible():
		var sid: String = id
		var have := int(o.get(sid, 0))
		if have <= 0:
			continue
		var inn := d.count(sid)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var lab := UI.label("%s   %d / %d" % [card_line(sid), inn, have], 18, UI.INK)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(lab)
		var minus := UI.button("-", func(): _deck_change(sid, -1, back_brief), Vector2(64, 56))
		var plus := UI.button("+", func(): _deck_change(sid, 1, back_brief), Vector2(64, 56))
		minus.disabled = inn <= 0
		plus.disabled = inn >= mini(have, CB.max_copies(sid)) or d.size() >= CB.DECK_MAX
		hb.add_child(minus)
		hb.add_child(plus)
		vb.add_child(hb)
		if first == null:
			first = plus if not plus.disabled else minus
	_btn(vb, Loc.t("cbt_deck_fix"), func():
		Save.set_v("cbt_deck", CB.fix_deck(deck(), owned()))
		Save.save()
		_show_deck(back_brief))
	_btn(vb, Loc.t("cbt_deck_reset"), func():
		Save.set_v("cbt_deck", CB.fix_deck(CB.starter_deck(), owned()))
		Save.save()
		_show_deck(back_brief))
	var bk := _btn(vb, Loc.t("cbt_back_home") if back_brief < 0 else Loc.t("cbt_back_brief"), func():
		if back_brief < 0:
			_show_home()
		else:
			_show_brief(back_brief), true)
	if first:
		first.grab_focus()
	else:
		bk.grab_focus()


func _deck_change(id: String, delta: int, back_brief: int) -> void:
	var d: Array = deck().duplicate()
	if delta > 0:
		d.append(id)
	else:
		d.erase(id)
	Save.set_v("cbt_deck", d)
	Save.save()
	_show_deck(back_brief)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_battle or s.is_empty():
		return
	var k := (e as InputEventKey).keycode
	var n := -1
	if k >= KEY_1 and k <= KEY_5:
		n = k - KEY_1
	if n >= 0 and n < (s["hand"][0] as Array).size():
		on_hand(n)
		get_viewport().set_input_as_handled()
	elif k == KEY_E:
		end_turn_ui()
		get_viewport().set_input_as_handled()
	elif k == KEY_H:
		show_hint()
		get_viewport().set_input_as_handled()
