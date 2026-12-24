extends Control
## "Cau noi, cau chuyen": match famous sayings to the person or event they belong to (3 per round), then read
## the context. Logic: src/core/proverb_hist.gd. Data: src/data/proverb_hist.json (AI draft, needs teacher review).
## Static screens, no per-frame work.
## Save: prh_read {id: true}, prh_perfect (rounds with no mistake), prh_runs.
## Args: back (default "explore"), id (open that saying's card), mode ("play"), seed (int, fixed rounds for tests).

const PH := preload("res://src/core/proverb_hist.gd")

const COL_TRUE := "#3f6b3a"
const COL_DISPUTED := "#a8761a"
const COL_TRADITION := "#2b3a67"
const COL_LEGEND := "#7a3b6b"

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _session: Array = []
var _ri := 0
var _matched: Dictionary = {}
var _sel := ""
var _wrong := 0
var _total_wrong := 0
var _total_stars := 0


func _ready() -> void:
	var content := UI.page(self, Loc.t("prh_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if PH.count() == 0:
		_body.add_child(UI.label(Loc.t("prh_empty"), 24, UI.RED))
		return
	if args.has("id") and not PH.find(str(args["id"])).is_empty():
		show_card(str(args["id"]), "")
	elif str(args.get("mode", "")) == "play":
		start_play()
	else:
		show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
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


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, maxf(h, 56.0)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


# ---- progress ------------------------------------------------------------------------------------

func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func read_count() -> int:
	var seen := _map("prh_read")
	var n := 0
	for id in PH.ids():
		if seen.has(id):
			n += 1
	return n


func _mark_read(id: String) -> void:
	var seen := _map("prh_read")
	if seen.has(id):
		return
	seen[id] = true
	Save.set_v("prh_read", seen)
	Save.save()


func _int_v(key: String) -> int:
	var v: Variant = Save.get_v(key, 0)
	return int(v) if (v is int or v is float) else 0


# ---- helpers -------------------------------------------------------------------------------------

func _label_bbcode(label: String) -> String:
	var col := COL_TRUE
	match label:
		"disputed": col = COL_DISPUTED
		"tradition": col = COL_TRADITION
		"legend": col = COL_LEGEND
	return "[color=%s]%s[/color]" % [col, Loc.t("prh_label_" + label)]


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), Color(UI.INK, 0.65)))


func _short(s: String, n: int = 46) -> String:
	return s if s.length() <= n else s.substr(0, n - 1).strip_edges() + "..."


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("prh_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("prh_progress") % [read_count(), PH.count()], 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("prh_best") % _int_v("prh_perfect"), 20, UI.GOLD_TEXT))
	var first: Button = UI.primary(_btn(Loc.t("prh_start"), func(): start_play()))
	vb.add_child(first)
	vb.add_child(UI.label(Loc.t("prh_list_h"), 24, UI.RED))
	var seen := _map("prh_read")
	for id in PH.ids():
		var iid: String = id
		var it := PH.find(iid)
		var txt := _short(Loc.pick(it["saying"]))
		if seen.has(iid):
			txt += "  (+)"
		vb.add_child(_btn(txt, func(): show_card(iid, "")))
	vb.add_child(UI.label(Loc.t("prh_note"), 18, Color(UI.INK, 0.7)))
	_focus.call_deferred(first)


# ---- card ----------------------------------------------------------------------------------------

func _add_card(vb: VBoxContainer, id: String) -> void:
	var it := PH.find(id)
	vb.add_child(UI.label(Loc.pick(it["saying"]), 26, UI.RED))
	if Loc.bilingual:
		_bi_second(vb, it["saying"], 20)
	vb.add_child(UI.rich(_label_bbcode(str(it["label"])), 21))
	vb.add_child(UI.label(Loc.t("prh_who_line") % Loc.pick(it["who"]), 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("prh_when") % Loc.pick(it["when"]), 20, UI.INDIGO))
	_bi(vb, it["context"], 21, UI.INK)
	if it.has("note"):
		vb.add_child(UI.label(Loc.t("prh_note_h"), 20, UI.GOLD_TEXT))
		_bi(vb, it["note"], 19, UI.INK)
	var conf := Loc.t("prh_conf") % Loc.t("prh_conf_" + str(it["confidence"]))
	if bool(it.get("single_source", false)):
		conf += "  " + Loc.t("prh_single")
	vb.add_child(UI.label(conf, 17, Color(UI.INK, 0.75)))
	vb.add_child(UI.label(Loc.t("prh_sources") % "; ".join(PackedStringArray(it["sources"])), 16, Color(UI.INK, 0.7)))


func _bi_second(vb: VBoxContainer, d: Variant, size: int) -> void:
	var o := Loc.pick(d, Loc.other())
	if o != "" and o != Loc.pick(d):
		vb.add_child(UI.label(o, size, Color(UI.INK, 0.65)))


func show_card(id: String, _from: String) -> void:
	if PH.find(id).is_empty():
		show_home()
		return
	_mark_read(id)
	_clear()
	var vb := _scroll()
	_add_card(vb, id)
	vb.add_child(UI.label(Loc.t("prh_note"), 16, Color(UI.INK, 0.7)))
	var back := _btn(Loc.t("prh_to_list"), func(): show_home())
	vb.add_child(back)
	_focus.call_deferred(back)


# ---- play ----------------------------------------------------------------------------------------

func start_play() -> void:
	_seed += 1
	_session = PH.make_session(_seed)
	_ri = 0
	_total_wrong = 0
	_total_stars = 0
	_begin_round()


func _begin_round() -> void:
	_matched = {}
	_sel = ""
	_wrong = 0
	_render_round("")


func _render_round(feedback: String) -> void:
	_clear()
	var r: Dictionary = _session[_ri]
	var sayings: Array = r["sayings"]
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("prh_title"), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("prh_round") % [_ri + 1, _session.size()], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("prh_wrong") % _wrong, 20, UI.GOLD_TEXT))
	if _sel != "":
		vb.add_child(UI.label(Loc.t("prh_pick") % _short(Loc.pick(PH.find(_sel)["saying"]), 60), 20, UI.GOLD_TEXT))
	if feedback != "":
		vb.add_child(UI.label(feedback, 21, UI.GREEN if feedback == Loc.t("prh_ok") else UI.RED))
	var cols := VBoxContainer.new()
	cols.add_theme_constant_override("separation", 8)
	vb.add_child(cols)
	cols.add_child(UI.label(Loc.t("prh_h_say"), 21, UI.INDIGO))
	var focus_btn: Button = null
	for id in sayings:
		var sid := str(id)
		var done := _matched.has(sid)
		var b := _btn(Loc.pick(PH.find(sid)["saying"]), func(): pick_saying(sid), 72)
		if _sel == sid:
			b.text = "> " + b.text
		b.disabled = done
		cols.add_child(b)
		if focus_btn == null and not done and _sel == "":
			focus_btn = b
	cols.add_child(UI.label(Loc.t("prh_h_who"), 21, UI.INDIGO))
	for id in r["whos"]:
		var wid := str(id)
		var done2 := _matched.has(wid)
		var b2 := _btn(Loc.pick(PH.find(wid)["who"]), func(): pick_who(wid), 64)
		b2.disabled = done2
		cols.add_child(b2)
		if _sel != "" and focus_btn == null and not done2:
			focus_btn = b2
	if focus_btn:
		_focus.call_deferred(focus_btn)


func pick_saying(id: String) -> void:
	if _matched.has(id) or _session.is_empty():
		return
	_sel = id
	_render_round("")


func pick_who(id: String) -> void:
	if _sel == "" or _matched.has(id) or _session.is_empty():
		return
	if PH.match_ok(_sel, id):
		_matched[id] = true
		_sel = ""
		Sfx.play("win")
		if _matched.size() >= (_session[_ri]["sayings"] as Array).size():
			_round_done()
		else:
			_render_round(Loc.t("prh_ok"))
	else:
		_wrong += 1
		Sfx.play("lose")
		_render_round(Loc.t("prh_no"))


func _round_done() -> void:
	var st := PH.stars(_wrong)
	_total_stars += st
	_total_wrong += _wrong
	if _wrong == 0:
		Save.set_v("prh_perfect", _int_v("prh_perfect") + 1)
	var ids: Array = _session[_ri]["sayings"]
	for id in ids:
		_mark_read(str(id))
	Save.save()
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("prh_round_done") % [_ri + 1, st, _wrong], 24, UI.GREEN))
	vb.add_child(UI.label(Loc.t("prh_read_h"), 26, UI.RED))
	for id in ids:
		_add_card(vb, str(id))
		vb.add_child(HSeparator.new())
	var last := _ri + 1 >= _session.size()
	var nb: Button = UI.primary(_btn(Loc.t("prh_finish") if last else Loc.t("prh_next"), func(): _after_round()))
	vb.add_child(nb)
	_focus.call_deferred(nb)


func _after_round() -> void:
	_ri += 1
	if _ri >= _session.size():
		_session_result()
	else:
		_begin_round()


func _session_result() -> void:
	Save.set_v("prh_runs", _int_v("prh_runs") + 1)
	Save.save()
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("prh_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("prh_result") % [_total_stars, _session.size() * 3, _total_wrong], 26, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	var again: Button = UI.primary(_btn(Loc.t("prh_again"), func(): start_play()))
	vb.add_child(again)
	vb.add_child(_btn(Loc.t("prh_to_list"), func(): show_home()))
	_focus.call_deferred(again)
