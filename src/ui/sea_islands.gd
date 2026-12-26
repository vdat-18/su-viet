extends Control
## "Bien dao Viet Nam" (seas and islands): a sourced learning path, a document reader, term cards, a quiz and
## a schematic locator. Logic and data: src/core/sea_islands.gd, src/data/sea_islands.json (AI draft: needs expert
## and teacher review). Every point shows its label (fact / legal / one party's position / disputed) and its sources.
## Static layout, no per-frame work: the two diagrams are drawn once and again only when resized.
## Progress (Save): sea_seen {statement id: true}, sea_known {term id: true}, sea_best (int, best quiz score),
## sea_runs (int, finished quiz rounds).
## Args: back (scene to return to, default "explore").

const Shell := preload("res://src/ui/game_shell.gd")
const SEA := preload("res://src/core/sea_islands.gd")

const LEARN_MAX := 3  # missed questions shown again on the end card

const C_SEA := Color("cfe3ef")
const C_LAND := Color("d9c79a")
const C_DOT := Color("b8321f")
const C_ZONE: Array[Color] = [Color("7fb2d9"), Color("9cc5e3"), Color("bcd8ec"), Color("c9b98e")]

## Schematic of the coast and the places (positions only show the north-south order). Drawn once.
class Locator extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(320, 300)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), C_SEA)
		var coast := PackedVector2Array([Vector2(0, 0), Vector2(w * 0.22, 0), Vector2(w * 0.28, h * 0.18), Vector2(w * 0.20, h * 0.38),
			Vector2(w * 0.28, h * 0.60), Vector2(w * 0.24, h * 0.80), Vector2(w * 0.10, h * 0.94), Vector2(0, h * 0.94)])
		draw_colored_polygon(coast, C_LAND)
		draw_polyline(coast.slice(1, 7), Color("8a7a4a"), 2.0)
		var font := ThemeDB.fallback_font
		var fs := clampi(int(h * 0.05), 13, 20)
		draw_string(font, Vector2(8, h * 0.45), Loc.t("sea_map_land"), HORIZONTAL_ALIGNMENT_LEFT, w * 0.2, fs, Color("5a4a22"))
		for p in SEA.places():
			var pos := Vector2(w * float(p["x"]), h * float(p["y"]))
			var r := 9.0 if str(p["kind"]) == "archipelago" else 6.0
			draw_circle(pos, r, C_DOT)
			if str(p["kind"]) == "archipelago":
				draw_circle(pos + Vector2(14, 8), 4.0, C_DOT)
				draw_circle(pos + Vector2(-12, 11), 3.0, C_DOT)
			var nm := Loc.pick(p["name"])
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var tx := clampf(pos.x - tw / 2.0, 4.0, maxf(4.0, w - tw - 4.0))
			draw_string(font, Vector2(tx, pos.y - 14.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("1d2a44"))
		draw_string(font, Vector2(w - 8, 18), Loc.t("sea_map_sea"), HORIZONTAL_ALIGNMENT_RIGHT, w * 0.5, fs, Color("3f6b8a"))
		draw_string(font, Vector2(8, h - 6), Loc.t("sea_map_shown"), HORIZONTAL_ALIGNMENT_LEFT, w - 16, fs, Color("3a3a3a"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("3a3a3a"), false, 2.0)


## Cross-section of the zones (not to scale). Drawn once.
class Zones extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(320, 120)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var land := w * 0.14
		draw_rect(Rect2(0, 0, land, h), C_LAND)
		var cuts: Array[float] = [0.14, 0.30, 0.46, 1.0]
		var x0 := land
		for i in 3:
			var x1 := w * cuts[i + 1]
			draw_rect(Rect2(x0, 0, x1 - x0, h * 0.5), C_ZONE[i])
			draw_line(Vector2(x1, 0), Vector2(x1, h * 0.5), Color("3a3a3a"), 2.0)
			x0 = x1
		draw_rect(Rect2(land, h * 0.5, w - land, h * 0.5), C_ZONE[3])
		draw_rect(Rect2(Vector2.ZERO, size), Color("3a3a3a"), false, 2.0)
		var font := ThemeDB.fallback_font
		for i in 4:
			var cx := land + 6.0
			if i > 0:
				cx = w * cuts[i] + 6.0
			if i == 3:
				cx = land + 6.0
			var cy := h * 0.3 if i < 3 else h * 0.82
			draw_string(font, Vector2(cx, cy), ["12", "24", "200", "~200"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("1d2a44"))


var args: Dictionary = {}
var _body: VBoxContainer
var _round: Array = []
var _qi := 0
var _right := 0
var _missed: Array = []  # question numbers answered wrong in this round
var _locked := false
var _opt_btns: Array = []
var _fb: VBoxContainer
var _next_btn: Button
var _cards: Array = []
var _ci := 0
var _def_box: Label


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("sea_title"), str(args.get("back", "explore")), {
		"help": [Loc.t("sea_intro"), Loc.t("sea_note")]})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_home()


func _clear() -> void:
	_opt_btns.clear()
	_fb = null
	_next_btn = null
	_def_box = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## A scrolling column inside the body.
func _column() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 60))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(b)
	return b


## A {vi, en} text: current language, plus the other language smaller when bilingual mode is on.
func _txt(parent: Control, d: Variant, size: int = 21, col: Color = UI.INK) -> void:
	parent.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			parent.add_child(UI.label(o, maxi(size - 5, 15), Color(UI.INK, 0.65)))


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _mark(key: String, id: String) -> void:
	var m := _map(key)
	if not m.has(id):
		m[id] = true
		Save.set_v(key, m)
		Save.save()


# ---- home ----------------------------------------------------------------------------------------

func _home() -> void:
	_clear()
	var total := SEA.statements().size()
	var seen := 0
	for s in SEA.statements():
		if _map("sea_seen").has(str(s["id"])):
			seen += 1
	var tn := SEA.terms().size()
	var known := 0
	for t in SEA.terms():
		if _map("sea_known").has(str(t["id"])):
			known += 1
	var qn := mini(SEA.QUIZ_LEN, SEA.quiz().size())
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(480, 0)
	vb.add_theme_constant_override("separation", UI.S3)
	var first := _btn(vb, Loc.t("sea_m_path"), _topics)
	_btn(vb, Loc.t("sea_m_docs"), _docs)
	_btn(vb, Loc.t("sea_m_cards"), _cards_start)
	_btn(vb, Loc.t("sea_m_quiz"), _quiz_start)
	_btn(vb, Loc.t("sea_m_map"), _diagram)
	Shell.intro(_body, {"lead": Loc.t("sea_title"), "steps": [Loc.t("sea_intro")], "extra": vb, "wide": true, "note": Loc.t("sea_note"),
		"aside": UI.label(Loc.t("sea_progress") % [seen, total, known, tn, mini(int(Save.get_v("sea_best", 0)), qn), qn], 19, UI.INDIGO)})
	first.grab_focus()


func _sub_page(title: String, back: Callable) -> VBoxContainer:
	_clear()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_body.add_child(hb)
	var b := UI.button("< " + Loc.t("sea_home"), back, Vector2(0, 56))
	hb.add_child(b)
	hb.add_child(UI.label(title, 26, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	var vb := _column()
	b.grab_focus()
	return vb


# ---- learning path -------------------------------------------------------------------------------

func _topics() -> void:
	var vb := _sub_page(Loc.t("sea_m_path"), _home)
	for t in SEA.TOPICS:
		var topic: String = t
		var n := SEA.statements_of(topic).size()
		_btn(vb, "%s  %s" % [Loc.t("sea_topic_" + topic), Loc.t("sea_topic_count") % n], func(): _topic(topic))
	vb.add_child(UI.label(Loc.t("sea_note"), 18, Color(UI.INK, 0.8)))


func _label_bbcode(label: String) -> String:
	var col := "#3f6b3a"
	match label:
		"legal": col = "#2b3a67"
		"position": col = "#a8761a"
		"disputed": col = "#8a2a2a"
	return "[color=%s][b]%s[/b][/color]" % [col, Loc.t("sea_label_" + label)]


func _topic(topic: String) -> void:
	var vb := _sub_page(Loc.t("sea_topic_" + topic), _topics)
	for s in SEA.statements_of(topic):
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.55), Color(UI.INK, 0.35), 10, 2, 12))
		vb.add_child(panel)
		var in_vb := VBoxContainer.new()
		in_vb.add_theme_constant_override("separation", 6)
		panel.add_child(in_vb)
		in_vb.add_child(UI.rich(_label_bbcode(str(s["label"])), 18))
		_txt(in_vb, s["text"], 21)
		if s.has("note"):
			_txt(in_vb, s["note"], 18, Color(UI.INK, 0.8))
		in_vb.add_child(UI.label(Loc.t("sea_src") % "; ".join(PackedStringArray(SEA.source_titles(s["src"]))), 15, Color(UI.INK, 0.7)))
		_mark("sea_seen", str(s["id"]))
	_btn(vb, Loc.t("sea_home"), _home)


# ---- documents -----------------------------------------------------------------------------------

func _docs() -> void:
	var vb := _sub_page(Loc.t("sea_m_docs"), _home)
	vb.add_child(UI.label(Loc.t("sea_docs_intro"), 20, UI.INK))
	for i in SEA.docs().size():
		var idx := i
		var dc: Dictionary = SEA.docs()[i]
		_btn(vb, Loc.pick(dc["name"]), func(): _doc(idx))


func _doc(i: int) -> void:
	var dc: Dictionary = SEA.docs()[i]
	var st := SEA.statement(str(dc["stmt"]))
	var vb := _sub_page(Loc.pick(dc["name"]), _docs)
	vb.add_child(UI.label(Loc.t("sea_doc_kind") % Loc.pick(dc["kind"]), 19, UI.INDIGO))
	_txt(vb, dc["what"], 21)
	vb.add_child(UI.label(Loc.t("sea_doc_says"), 20, UI.INDIGO))
	vb.add_child(UI.rich(_label_bbcode(str(st["label"])), 18))
	_txt(vb, st["text"], 21)
	if st.has("note"):
		_txt(vb, st["note"], 18, Color(UI.INK, 0.8))
	vb.add_child(UI.label(Loc.t("sea_src") % "; ".join(PackedStringArray(SEA.source_titles(st["src"]))), 15, Color(UI.INK, 0.7)))
	vb.add_child(UI.label(Loc.t("sea_doc_caution"), 18, Color(UI.INK, 0.8)))
	_mark("sea_seen", str(st["id"]))
	_btn(vb, Loc.t("sea_doc_back"), _docs)


# ---- term cards ----------------------------------------------------------------------------------

func _cards_start() -> void:
	_cards = []
	for t in SEA.terms():
		_cards.append(t)
	_ci = 0
	_card()


func _card() -> void:
	var vb := _sub_page(Loc.t("sea_m_cards"), _home)
	if _ci >= _cards.size():
		var known := _map("sea_known").size()
		vb.add_child(UI.label(Loc.t("sea_card_done") % [mini(known, SEA.terms().size()), SEA.terms().size()], 24, UI.GREEN))
		_btn(vb, Loc.t("sea_card_restart"), _cards_start)
		return
	var t: Dictionary = _cards[_ci]
	vb.add_child(UI.label(Loc.t("sea_card_pos") % [_ci + 1, _cards.size()], 18, Color(UI.INK, 0.7)))
	vb.add_child(UI.label(Loc.pick(t["term"]), 34, UI.RED))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(t["term"], Loc.other()), 22, Color(UI.INK, 0.7)))
	_def_box = UI.label("", 22, UI.INK)
	vb.add_child(_def_box)
	var showb := _btn(vb, Loc.t("sea_card_show"), func(): _reveal(vb, t))
	showb.grab_focus()


func _reveal(vb: VBoxContainer, t: Dictionary) -> void:
	if _def_box == null:
		return
	_def_box.text = Loc.pick(t["def"])
	if Loc.bilingual:
		_def_box.text += "\n" + Loc.pick(t["def"], Loc.other())
	vb.add_child(UI.label(Loc.t("sea_src") % "; ".join(PackedStringArray(SEA.source_titles(t["src"]))), 15, Color(UI.INK, 0.7)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var yes := UI.primary(UI.button(Loc.t("sea_card_known"), func(): _rate(t, true), Vector2(0, 60)))
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(yes)
	var no := UI.button(Loc.t("sea_card_again"), func(): _rate(t, false), Vector2(0, 60))
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(no)
	for ch in vb.get_children():
		if ch is Button and (ch as Button).text == Loc.t("sea_card_show"):
			ch.queue_free()
	yes.grab_focus()


func _rate(t: Dictionary, known: bool) -> void:
	if known:
		_mark("sea_known", str(t["id"]))
	_ci += 1
	_card()


# ---- quiz ----------------------------------------------------------------------------------------

func _quiz_start() -> void:
	_round = SEA.make_round(SEA.QUIZ_LEN, int(Time.get_ticks_msec()) + 17 * int(Save.get_v("sea_runs", 0)))
	_qi = 0
	_right = 0
	_missed.clear()
	_quiz_q()


func _quiz_q() -> void:
	if _qi >= _round.size():
		_quiz_result()
		return
	var e: Dictionary = _round[_qi]
	var q: Dictionary = SEA.quiz()[int(e["q"])]
	var vb := _sub_page(Loc.t("sea_m_quiz"), _home)
	_locked = false
	vb.add_child(UI.label(Loc.t("sea_quiz_q") % [_qi + 1, _round.size()], 18, Color(UI.INK, 0.7)))
	_txt(vb, q["q"], 24, UI.INK)
	var first: Button = null
	for pos in 4:
		var p: int = pos
		var o: Dictionary = q["opts"][int((e["order"] as Array)[pos])]
		var txt := Loc.pick(o)
		if Loc.bilingual and Loc.pick(o, Loc.other()) != txt:
			txt += "  /  " + Loc.pick(o, Loc.other())
		var b := _btn(vb, txt, func(): _answer(p))
		_opt_btns.append(b)
		if first == null:
			first = b
	_fb = VBoxContainer.new()
	_fb.add_theme_constant_override("separation", 6)
	vb.add_child(_fb)
	if first:
		first.grab_focus()


func _answer(pos: int) -> void:
	if _locked:
		return
	_locked = true
	var e: Dictionary = _round[_qi]
	var q: Dictionary = SEA.quiz()[int(e["q"])]
	var ok := SEA.is_right(e, pos)
	if ok:
		_right += 1
	else:
		_missed.append(int(e["q"]))
	Sfx.play("good" if ok else "bad")
	var rp := SEA.right_pos(e)
	for i in _opt_btns.size():
		var b: Button = _opt_btns[i]
		b.disabled = true
		if i == rp:
			UI.tone(b, "jade")
		elif i == pos:
			UI.tone(b, "red")
	if ok:
		_fb.add_child(UI.label(Loc.t("sea_quiz_right"), 24, UI.GREEN))
	else:
		_fb.add_child(UI.label(Loc.t("sea_quiz_wrong") % Loc.pick((q["opts"] as Array)[int(q["ans"])]), 22, UI.RED))
	var st := SEA.statement(str(q["stmt"]))
	_fb.add_child(UI.label(Loc.t("sea_quiz_why"), 18, UI.INDIGO))
	_txt(_fb, st["text"], 19)
	_fb.add_child(UI.label(Loc.t("sea_src") % "; ".join(PackedStringArray(SEA.source_titles(st["src"]))), 15, Color(UI.INK, 0.7)))
	var last := _qi + 1 >= _round.size()
	_next_btn = UI.primary(UI.button(Loc.t("sea_quiz_finish") if last else Loc.t("sea_quiz_next"), _next_q, Vector2(0, 60)))
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb.add_child(_next_btn)
	_next_btn.grab_focus()


func _next_q() -> void:
	_qi += 1
	_quiz_q()


func _quiz_result() -> void:
	_clear()
	var n := _round.size()
	var old := int(Save.get_v("sea_best", 0))
	var best := maxi(old, _right)
	Save.set_v("sea_best", best)
	Save.set_v("sea_runs", int(Save.get_v("sea_runs", 0)) + 1)
	Save.save()
	var learn: Array = []
	for qi: int in _missed.slice(0, LEARN_MAX):
		var q: Dictionary = SEA.quiz()[qi]
		var right := Loc.pick((q["opts"] as Array)[int(q["ans"])]).replace("[", "[lb]")
		learn.append("%s\n%s\n[color=#%s]%s[/color]" % [_label_bbcode(str(SEA.statement(str(q["stmt"]))["label"])),
			Loc.pick(q["q"]).replace("[", "[lb]"), UI.GREEN.to_html(false), right])
	var stars := SEA.stars(_right, n)
	Shell.finish(_body, {"won": stars > 0, "head": Loc.t("sea_quiz_result") % [_right, n], "stars": stars,
		"new_best": _right > old, "best": Loc.t("sea_quiz_best") % [mini(best, n), n], "learn": learn,
		"buttons": [[Loc.t("sea_home"), _home, "quiet"], [Loc.t("sea_quiz_again"), _quiz_start, "primary"]]})


# ---- schematic diagrams --------------------------------------------------------------------------

func _diagram() -> void:
	var vb := _sub_page(Loc.t("sea_m_map"), _home)
	vb.add_child(UI.label(Loc.t("sea_map_title"), 22, UI.INDIGO))
	var loc := Locator.new()
	loc.custom_minimum_size = Vector2(320, 300)
	loc.tooltip_text = Loc.t("sea_map_a11y")
	vb.add_child(loc)
	_txt(vb, (SEA.data().get("schematic", {}) as Dictionary).get("note", {}), 18, Color(UI.INK, 0.8))
	vb.add_child(UI.label(Loc.t("sea_map_zones"), 22, UI.INDIGO))
	var z := Zones.new()
	vb.add_child(z)
	var keys := ["sea_zone_ts", "sea_zone_cz", "sea_zone_eez", "sea_zone_shelf"]
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		var chip := ColorRect.new()
		chip.color = C_ZONE[i]
		chip.custom_minimum_size = Vector2(28, 28)
		row.add_child(chip)
		row.add_child(UI.label(Loc.t(keys[i]), 19, UI.INK))
	vb.add_child(UI.label(Loc.t("sea_zone_scale"), 16, Color(UI.INK, 0.7)))
	vb.add_child(UI.label(Loc.t("sea_note"), 18, Color(UI.INK, 0.8)))
