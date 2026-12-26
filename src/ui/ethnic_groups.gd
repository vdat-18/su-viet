extends Control
## "Cac dan toc Viet Nam": the 54 communities by region, a list, 15 detailed profiles and two quizzes.
## Logic: src/core/ethnic_groups.gd. Data: src/data/ethnic_groups.json. Strings: src/data/ui/ethnic_groups.json (eth_).
## Screens: home (progress + badge) / region map (schematic, drawn once) / all 54 / profiles / detail / quiz.
## Keys: arrows + Enter on the map; Tab and arrows through lists; Esc goes back to the menu you came from.
## Progress (Save): eth_seen {community id: true}, eth_best {"who": n, "fest": n}, eth_round {"who": n, "fest": n}.
## Args: back (scene to return to, default "explore"), group (open one community directly).

const Shell := preload("res://src/ui/game_shell.gd")
const EG := preload("res://src/core/ethnic_groups.gd")

const C_BOX := Color("e6d2a5")
const C_BOX_SEL := Color("d9a12b")
const C_EDGE := Color("3b2416")

## Schematic region selector. Drawn only when something changes (never per frame).
class RegionMap extends Control:
	signal region_chosen(id: String)
	var cursor := 0
	var selected := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(320, 360)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _rect_of(i: int) -> Rect2:
		var b: Array = EG.regions()[i]["box"]
		return Rect2(Vector2(b[0] * size.x, b[1] * size.y), Vector2(b[2] * size.x, b[3] * size.y)).grow(-3.0)

	func _gui_input(e: InputEvent) -> void:
		var n := EG.regions().size()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			for i in n:
				if _rect_of(i).has_point(e.position):
					cursor = i
					queue_redraw()
					region_chosen.emit(str(EG.regions()[i]["id"]))
					accept_event()
					return
		elif e is InputEventKey and e.pressed and not e.echo:
			var step := 0
			if e.is_action("ui_down") or e.is_action("ui_right"):
				step = 1
			elif e.is_action("ui_up") or e.is_action("ui_left"):
				step = -1
			elif e.is_action("ui_accept"):
				region_chosen.emit(str(EG.regions()[cursor]["id"]))
				accept_event()
				return
			if step != 0:
				cursor = posmod(cursor + step, n)
				queue_redraw()
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var font := get_theme_default_font()
		var fsz := maxi(UI.fs(18), 16)
		for i in EG.regions().size():
			var r: Dictionary = EG.regions()[i]
			var rc := _rect_of(i)
			var sel: bool = str(r["id"]) == selected
			draw_rect(rc, C_BOX_SEL if sel else C_BOX)
			draw_rect(rc, C_EDGE, false, 2.0)
			var nm := Loc.pick(r["name"])
			var cnt := "%d" % EG.groups_in_region(str(r["id"])).size()
			var pos := rc.position + Vector2(8, fsz + 6)
			draw_string(font, pos, nm, HORIZONTAL_ALIGNMENT_LEFT, rc.size.x - 16, fsz, C_EDGE)
			draw_string(font, pos + Vector2(0, fsz + 4), cnt, HORIZONTAL_ALIGNMENT_LEFT, rc.size.x - 16, fsz, Color(C_EDGE, 0.8))
			if i == cursor:
				draw_rect(rc.grow(-1.5), Color("b8321f") if has_focus() else Color(0.72, 0.2, 0.12, 0.5), false, 4.0 if has_focus() else 2.0)


var args: Dictionary = {}
var _body: VBoxContainer
var _quiz: Array = []
var _qi := 0
var _score := 0
var _mode := ""
var _answered := false
var _fb: Label
var _next: Button
var _opt_btns: Array = []
var _map: RegionMap
var _right: VBoxContainer
var _content: VBoxContainer
var _score_lbl: Label       # in the plaque
var _plaque_on := true
var _view := ""             # which list screen the detail page returns to


func _ready() -> void:
	Sfx.music("story")
	_content = Shell.open(self, Loc.t("eth_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("eth_intro")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_content.add_child(_body)
	if args.has("group") and not EG.group(str(args["group"])).is_empty():
		_show_detail(str(args["group"]), "home")
	else:
		_show_home()


## The score plaque belongs to the quiz: reading pages go without it.
func _show_plaque(on: bool) -> void:
	if on == _plaque_on:
		return
	_plaque_on = on
	_content.get_meta("shell").on_card(-1 if on else 1)


func _clear() -> void:
	_show_plaque(false)
	_map = null
	_right = null
	_opt_btns.clear()
	_fb = null
	_next = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------------------

func _seen() -> Dictionary:
	var d: Variant = Save.get_v("eth_seen", {})
	return d if d is Dictionary else {}


func _best(mode: String) -> int:
	var d: Variant = Save.get_v("eth_best", {})
	return int((d as Dictionary).get(mode, 0)) if d is Dictionary else 0


func _counts() -> Dictionary:
	var seen := _seen()
	var ps := 0
	for pid in EG.profile_ids():
		if seen.has(pid):
			ps += 1
	var n := 0
	for g in EG.groups():
		if seen.has(g["id"]):
			n += 1
	return {"seen": n, "prof": ps}


func _mark_seen(gid: String) -> void:
	var d := _seen()
	if d.has(gid):
		return
	d[gid] = true
	Save.set_v("eth_seen", d)
	Save.save()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var sheet := UI.panel(sc)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(sheet)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _back_btn(parent: Control, cb: Callable, key: String = "eth_home") -> void:
	var b := UI.button(Loc.t(key), cb, Vector2(0, 56))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(b)


# ---- home ----------------------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_view = "home"
	var c := _counts()
	var lvl := EG.badge_level(int(c["seen"]), int(c["prof"]), _best("who"), _best("fest"))
	var badge: String = Loc.t("eth_badge_line") % Loc.t("eth_badge_%d" % lvl)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", UI.S3)
	if lvl == 0:
		menu.add_child(UI.label(badge, UI.T_CAPTION, UI.INK_SOFT))
	var items: Array = [
		[Loc.t("eth_menu_map"), _show_map],
		[Loc.t("eth_menu_list"), _show_list],
		[Loc.t("eth_menu_profiles") % EG.profiles().size(), _show_profiles],
		[Loc.t("eth_menu_who"), func(): _start_quiz("who")],
		[Loc.t("eth_menu_fest"), func(): _start_quiz("fest")],
	]
	for it in items:
		var b := UI.button(str(it[0]), it[1], Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu.add_child(b)
	Shell.intro(_body, {"lead": Loc.t("eth_progress") % [c["seen"], EG.groups().size(), c["prof"], EG.profiles().size()],
		"steps": Shell.steps([Loc.t("eth_intro")]), "best": badge if lvl > 0 else "", "seal": ["", "done", "good", "best"][clampi(lvl, 0, 3)],
		"extra": menu, "wide": true, "note": Loc.t("eth_note")})


# ---- region map ----------------------------------------------------------------------------------------------

func _show_map() -> void:
	_clear()
	_view = "map"
	_back_btn(_body, _show_home)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.9
	row.add_child(left)
	left.add_child(UI.label(Loc.t("eth_map_hint"), 18, UI.INDIGO))
	_map = RegionMap.new()
	_map.region_chosen.connect(_on_region)
	left.add_child(_map)
	left.add_child(UI.label(Loc.t("eth_map_schematic"), 16, UI.INK_SOFT))
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 8)
	sc.add_child(_right)
	_right.add_child(UI.label(Loc.t("eth_pick_region"), 20, UI.INK))
	var pre := str(args.get("region", ""))
	if pre != "":
		_on_region(pre)
	_map.grab_focus.call_deferred()


func _on_region(rid: String) -> void:
	if _map == null or _right == null or EG.region(rid).is_empty():
		return
	_map.selected = rid
	for i in EG.regions().size():
		if str(EG.regions()[i]["id"]) == rid:
			_map.cursor = i
	_map.queue_redraw()
	for ch in _right.get_children():
		_right.remove_child(ch)
		ch.queue_free()
	var gs := EG.groups_in_region(rid)
	_right.add_child(UI.label(Loc.t("eth_region_head") % [Loc.pick(EG.region(rid)["name"]), gs.size()], 22, UI.RED))
	for g in gs:
		_right.add_child(_group_button(g, "map"))


func _pop_text(n: int) -> String:
	var a := EG.approx(n, Loc.lang)
	match str(a["unit"]):
		"million":
			return Loc.t("eth_pop_approx_million") % a["v"]
		"thousand":
			return Loc.t("eth_pop_approx_thousand") % a["v"]
	return str(a["v"])


func _group_button(g: Dictionary, from: String) -> Button:
	var has_p := not EG.profile(str(g["id"])).is_empty()
	var key := "eth_row_profile" if has_p else "eth_row"
	var txt: String = Loc.t(key) % [str(g["name"]), _pop_text(int(g["pop"]))]
	var gid: String = g["id"]
	var b := UI.button(txt, func(): _show_detail(gid, from), Vector2(0, 58))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


# ---- list screens --------------------------------------------------------------------------------------------

func _show_list() -> void:
	_clear()
	_view = "list"
	_back_btn(_body, _show_home)
	_body.add_child(UI.label(Loc.t("eth_list_title"), 22, UI.INDIGO))
	var vb := _scroll()
	for g in EG.groups():
		vb.add_child(_group_button(g, "list"))


func _show_profiles() -> void:
	_clear()
	_view = "profiles"
	_back_btn(_body, _show_home)
	_body.add_child(UI.label(Loc.t("eth_profiles_title"), 22, UI.INDIGO))
	var vb := _scroll()
	for p in EG.profiles():
		vb.add_child(_group_button(EG.group(str(p["id"])), "profiles"))


func _return(from: String) -> void:
	match from:
		"map":
			args["region"] = _map.selected if _map != null else str(args.get("region", ""))
			_show_map()
		"list":
			_show_list()
		"profiles":
			_show_profiles()
		_:
			_show_home()


# ---- detail --------------------------------------------------------------------------------------------------

func _show_detail(gid: String, from: String) -> void:
	var sel := _map.selected if _map != null else str(args.get("region", ""))
	_clear()
	if from == "map":
		args["region"] = sel
	var g := EG.group(gid)
	if g.is_empty():
		_show_home()
		return
	_mark_seen(gid)
	_back_btn(_body, func(): _return(from), "eth_back_list")
	var vb := _scroll()
	vb.add_child(UI.label(str(g["name"]), 34, UI.RED))
	var n := int(g["pop"])
	var ap := _pop_text(n)
	if str(EG.approx(n, Loc.lang)["unit"]) == "":
		vb.add_child(UI.label(Loc.t("eth_pop_exact") % EG.fmt_int(n, Loc.lang), 21, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("eth_pop_line") % [EG.fmt_int(n, Loc.lang), ap], 21, UI.INK))
	if gid == "kinh":
		vb.add_child(UI.label(Loc.t("eth_share") % str(EG.share(n)), 20, UI.INK))
	vb.add_child(UI.label(Loc.t("eth_family") % Loc.pick(EG.family(str(g["fam"]))["name"]), 20, UI.INK))
	var regs: Array = []
	if (g["reg"] as Array).size() >= EG.regions().size():
		regs.append(Loc.t("eth_everywhere"))
	else:
		for rid in g["reg"]:
			regs.append(Loc.pick(EG.region(str(rid))["name"]))
	vb.add_child(UI.label(Loc.t("eth_regions") % ", ".join(regs), 20, UI.INK))
	var p := EG.profile(gid)
	if p.is_empty():
		vb.add_child(UI.label(Loc.t("eth_no_profile"), 20, UI.INK_SOFT))
		return
	vb.add_child(UI.label(Loc.pick(p["intro"]), 22, UI.INK))
	if not (p["festivals"] as Array).is_empty():
		_section(vb, "eth_sec_festivals")
		for f in p["festivals"]:
			vb.add_child(UI.label("%s: %s" % [Loc.pick(f["name"]), Loc.pick(f["desc"])], 20, UI.INK))
	for key in ["craft", "house", "heritage"]:
		if p.get(key) != null:
			_section(vb, "eth_sec_" + key)
			vb.add_child(UI.label(Loc.pick(p[key]), 20, UI.INK))
	var h: Variant = p.get("history")
	if h is Dictionary:
		_section(vb, "eth_sec_history")
		vb.add_child(UI.label("[%s] %s" % [Loc.t("eth_label_" + str(h["label"])), Loc.pick(h["text"])], 20, UI.INK))
		var ep: Dictionary = Data.episode(str(h.get("ep", "")))
		if ep.is_empty():
			vb.add_child(UI.label(Loc.t("eth_no_ep"), 18, UI.INK_SOFT))
		else:
			vb.add_child(UI.label(Loc.t("eth_ep") % Loc.pick(ep.get("title", "")), 18, UI.INDIGO))
	if p.get("note") != null:
		vb.add_child(UI.label(Loc.pick(p["note"]), 18, UI.INK_SOFT))
	_section(vb, "eth_sec_sources")
	var names: Array = []
	for s in p["sources"]:
		names.append(str(s["t"]))
	vb.add_child(UI.label("; ".join(names), 16, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("eth_note"), 16, UI.INK_SOFT))


func _section(vb: VBoxContainer, key: String) -> void:
	vb.add_child(UI.label(Loc.t(key), 24, UI.INDIGO))


# ---- quiz ----------------------------------------------------------------------------------------------------

func _rounds() -> Dictionary:
	var d: Variant = Save.get_v("eth_round", {})
	return d if d is Dictionary else {}


func _start_quiz(mode: String) -> void:
	_mode = mode
	var rd := _rounds()
	_quiz = EG.new_quiz(mode, int(rd.get(mode, 0)))
	_qi = 0
	_score = 0
	_score_lbl = Shell.stat(_content, "score", "coin")
	_score_lbl.text = "0/%d" % _quiz.size()
	_show_question()


func _show_question() -> void:
	_clear()
	_view = "quiz"
	_show_plaque(true)
	_back_btn(_body, _show_home)
	if _quiz.is_empty():
		_body.add_child(UI.label(Loc.t("eth_quiz_empty"), 22, UI.RED))
		return
	var q: Dictionary = _quiz[_qi]
	_answered = false
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("eth_q_num") % [_qi + 1, _quiz.size()], 20, UI.INDIGO))
	var head := Loc.t("eth_q_who")
	var text: String
	if _mode == "who":
		text = Loc.pick(q["prompt"])
	else:
		head = Loc.t("eth_q_fest_head")
		text = Loc.t("eth_q_fest") % str(q["prompt"]["gname"])
	vb.add_child(UI.label(head, 26, UI.RED))
	vb.add_child(UI.label(text, 22, UI.INK))
	_opt_btns.clear()
	for i in 4:
		var idx := i
		var b := UI.button(Loc.pick(q["options"][i]["text"]), func(): _answer(idx), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		_opt_btns.append(b)
	(_opt_btns[0] as Button).grab_focus()
	_fb = UI.label("", 22, UI.GREEN)
	vb.add_child(_fb)
	_next = UI.button(Loc.t("eth_finish") if _qi == _quiz.size() - 1 else Loc.t("eth_next"), _advance, Vector2(0, 60))
	_next.visible = false
	vb.add_child(_next)


func _answer(i: int) -> void:
	if _answered:
		return
	_answered = true
	var q: Dictionary = _quiz[_qi]
	var ok := i == int(q["answer"])
	if ok:
		_score += 1
		_score_lbl.text = "%d/%d" % [_score, _quiz.size()]
		Shell.bump(_score_lbl)
		_fb.text = Loc.t("eth_right")
		_fb.add_theme_color_override("font_color", UI.GREEN)
	else:
		_fb.text = Loc.t("eth_wrong") % Loc.pick(q["options"][int(q["answer"])]["text"])
		_fb.add_theme_color_override("font_color", UI.RED)
	for b in _opt_btns:
		(b as Button).disabled = true
	_next.visible = true
	_next.grab_focus()


func _advance() -> void:
	if _qi + 1 < _quiz.size():
		_qi += 1
		_show_question()
	else:
		_show_result()


func _show_result() -> void:
	var best_d: Variant = Save.get_v("eth_best", {})
	var best: Dictionary = best_d if best_d is Dictionary else {}
	var fresh := _score > int(best.get(_mode, 0))
	best[_mode] = maxi(int(best.get(_mode, 0)), _score)
	Save.set_v("eth_best", best)
	var rd := _rounds()
	rd[_mode] = int(rd.get(_mode, 0)) + 1
	Save.set_v("eth_round", rd)
	Save.save()
	_clear()
	var c := _counts()
	var lvl := EG.badge_level(int(c["seen"]), int(c["prof"]), _best("who"), _best("fest"))
	var md := _mode
	Shell.finish(_body, {"won": _score * 2 >= _quiz.size(), "head": Loc.t("eth_result") % [_score, _quiz.size()],
		"score": _score, "score_fmt": "%d/" + str(_quiz.size()), "new_best": fresh, "best": Loc.t("eth_best") % [int(best[_mode]), EG.QUIZ_LEN],
		"stats": [Loc.t("eth_badge_line") % Loc.t("eth_badge_%d" % lvl)],
		"buttons": [[Loc.t("eth_home"), _show_home, "quiet"], [Loc.t("eth_again"), func(): _start_quiz(md), "primary", "Again"]]})
