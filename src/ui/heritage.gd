extends Control
## "Di tich Viet Nam": a map of about 40 well-documented historical sites. Tap a pin (or a name in the list)
## to open its card: place, era, what happened (labelled true / legend / still debated), the game episodes it
## connects to and a fun fact. A site opens (is "visited") when its episode is finished (see core/heritage.gd).
## Filters: view of the country, era, "unlocked only". Plus a 6-question "Where is it?" pin-placement quiz.
## Args: back (scene, default "explore"), site (site id to preselect).
## Pins come from vnmap.gd MapView (same projection and outline as the Vietnam map and the place-the-pin quiz).

const VN := preload("res://src/ui/vnmap.gd")
const HG := preload("res://src/core/heritage.gd")
const MG := preload("res://src/core/mapquiz_gen.gd")
const Platform := preload("res://src/core/platform.gd")
const STEP := 6.0
const VIEW_KEYS: Array[String] = ["all", "north", "delta", "central", "south"]
const COMPACT_HEIGHT := 560.0


## The country map whose pins show whether a site is unlocked (green) and have a clear keyboard focus ring.
class HMap extends VN.MapView:
	var open_pins: Dictionary = {}   # pin text -> true when the site is unlocked
	var sel_text := ""               # pin text of the selected site

	func rebuild() -> void:
		super.rebuild()
		for m: Dictionary in _marks:
			var b: Button = m["button"]
			if b.text.ends_with("+"):
				continue
			var sel := b.text == sel_text
			if open_pins.has(b.text) and not sel:
				var green := UI.box(UI.GREEN, UI.INK, 24, 3, 2)
				for k in ["normal", "hover", "pressed", "disabled"]:
					b.add_theme_stylebox_override(k, green)
				for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_disabled_color"]:
					b.add_theme_color_override(k, UI.PAPER)
			var ring := UI.box(UI.GREEN if open_pins.has(b.text) and not sel else (UI.GOLD if sel else UI.PAPER), UI.INDIGO, 24, 8, 2)
			b.add_theme_stylebox_override("focus", ring)


var args: Dictionary = {}
var _d: Dictionary = {}
var _num: Dictionary = {}          # site id -> pin number (position in the file, 1-based, as text)
var _content: VBoxContainer
var _era := ""
var _only_open := false
var _view := "all"
var _sel := ""
var _map: HMap
var _scroll: ScrollContainer
var _side: VBoxContainer
var _btns: Dictionary = {}         # focus key -> Button
var _focus_key := ""
# quiz state
var q_rounds: Array = []
var q_idx := 0
var q_points := 0
var q_close := 0
var q_results: Array = []
var q_pin := Vector2(-1, -1)
var q_answered := false
var q_finished := false
var _qseed := 0
var _qmap: VN.MapView
var _qlayer: Control
var _qscroll: ScrollContainer
var _qside: VBoxContainer
var _qconfirm: Button
var _qhint: Label


func _ready() -> void:
	Sfx.music("story")
	_d = HG.load_data()
	var all: Array = HG.sites(_d)
	for i in all.size():
		_num[all[i]["id"]] = str(i + 1)
	_content = UI.page(self, Loc.t("hr_title"), str(args.get("back", "explore")))
	_content.add_theme_constant_override("separation", 8)
	_show_browse()
	if str(args.get("site", "")) != "":
		_select(str(args["site"]))


func _compact() -> bool:
	return get_viewport_rect().size.y < COMPACT_HEIGHT


func _done() -> Dictionary:
	return Save.d["done"]


func _unlock_all() -> bool:
	return bool(Save.get_v("unlock_all", false))


func _clear_content() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_btns.clear()


func _wrap(text: String, size: int, color: Color = UI.INK) -> Label:
	var l := UI.label(text, size, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _is_open(site: Dictionary) -> bool:
	return HG.visited(site, _done(), _unlock_all())


# ---- browse: map + side panel -------------------------------------------------------------------------

func _show_browse() -> void:
	_clear_content()
	q_finished = false
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 12)
	_content.add_child(hb)
	_map = HMap.new()
	_map.custom_minimum_size = Vector2(300.0 if _compact() else 420.0, 0)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.clustered = ["all", "north"]
	_map.picked.connect(_select)
	_map.zoom_wanted.connect(_set_view)
	hb.add_child(_map)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340.0 if _compact() else 430.0, 0)
	hb.add_child(panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	_scroll.add_child(_side)
	_apply()


## Put the filtered sites on the map and rebuild the side panel.
func _apply() -> void:
	_map.view = _view
	_map.places.clear()
	_map.open_pins.clear()
	for s: Dictionary in HG.filtered(_d, _era, _only_open, _done(), _unlock_all()):
		var n: String = _num[s["id"]]
		_map.places.append({"id": s["id"], "lat": s["lat"], "lon": s["lon"], "text": n, "tip": Loc.pick(s["name"])})
		if _is_open(s):
			_map.open_pins[n] = true
	_map.selected = _sel
	_map.sel_text = str(_num.get(_sel, ""))
	_map.rebuild.call_deferred()  # may be called from a pin's own press
	_fill_side()


func _set_view(v: String) -> void:
	_view = v
	_focus_key = "v:" + v
	_sel = ""
	_apply()


func _set_era(e: String) -> void:
	_era = e
	_focus_key = "e:" + e
	_sel = ""
	_apply()


func _toggle_open() -> void:
	_only_open = not _only_open
	_focus_key = "only"
	_sel = ""
	_apply()


func _select(id: String) -> void:
	_sel = id
	_focus_key = "back" if id != "" else ""
	var s := HG.find(_d, id)
	if not s.is_empty() and _is_open(s):
		HG.mark_seen(id)
	_map.selected = id
	_map.sel_text = str(_num.get(id, ""))
	_map.rebuild.call_deferred()  # may be called from a pin's own press
	_fill_side()


func _btn(key: String, text: String, cb: Callable, h: float = 56.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	_btns[key] = b
	return b


func _fill_side() -> void:
	for ch in _side.get_children():
		_side.remove_child(ch)
		ch.queue_free()
	_btns.clear()
	_scroll.scroll_vertical = 0
	var s := HG.find(_d, _sel)
	if s.is_empty():
		_fill_list()
	else:
		_fill_card(s)
	_refocus.call_deferred()


func _refocus() -> void:
	var b: Control = _btns.get(_focus_key)
	if b != null and is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _fill_list() -> void:
	var total: int = HG.sites(_d).size()
	var have := HG.visited_count(_d, _done(), _unlock_all())
	_side.add_child(_wrap(Loc.t("hr_count") % [have, total], 24, UI.INDIGO))
	_side.add_child(UI.primary(_btn("quiz", Loc.t("hr_quiz_btn"), start_quiz)))
	_side.add_child(_wrap(Loc.t("hr_hint"), 17, Color(UI.INK, 0.8)))
	var views := HFlowContainer.new()
	views.add_theme_constant_override("h_separation", 8)
	views.add_theme_constant_override("v_separation", 8)
	_side.add_child(views)
	for v in VIEW_KEYS:
		var vv: String = v
		views.add_child(_btn("v:" + vv, ("▶ " if vv == _view else "") + Loc.t("hr_view_" + vv), func(): _set_view(vv)))
	var eras := HFlowContainer.new()
	eras.add_theme_constant_override("h_separation", 8)
	eras.add_theme_constant_override("v_separation", 8)
	_side.add_child(eras)
	eras.add_child(_btn("e:", ("▶ " if _era == "" else "") + Loc.t("hr_era_all"), func(): _set_era("")))
	for e: Dictionary in HG.eras(_d):
		var id: String = e["id"]
		eras.add_child(_btn("e:" + id, ("▶ " if _era == id else "") + Loc.pick(e["name"]), func(): _set_era(id)))
	_side.add_child(_btn("only", ("▶ " if _only_open else "") + Loc.t("hr_only_open"), _toggle_open))
	_side.add_child(_wrap(Loc.t("hr_legend"), 16, Color(UI.INK, 0.8)))
	var shown := 0
	for s: Dictionary in HG.filtered(_d, _era, _only_open, _done(), _unlock_all()):
		if not VN.MapView.inside(_view, s):
			continue
		shown += 1
		var sid: String = s["id"]
		var tag := "" if _is_open(s) else "  " + Loc.t("hr_tag_locked")
		var b := _btn("site:" + sid, "%s. %s%s" % [_num[sid], Loc.pick(s["name"]), tag], func(): _select(sid))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_side.add_child(b)
	if shown == 0:
		_side.add_child(_wrap(Loc.t("hr_empty"), 20))
	_side.add_child(_wrap(Loc.t("hr_draft"), 15, Color(UI.INK, 0.7)))


func _label_color(label: String) -> Color:
	return UI.GREEN if label == "true" else (UI.INDIGO if label == "legend" else UI.RED)


func _fill_card(s: Dictionary) -> void:
	_side.add_child(_btn("back", "< " + Loc.t("hr_back_list"), func(): _select("")))
	_side.add_child(_wrap("%s. %s" % [_num[s["id"]], Loc.pick(s["name"])], 28, UI.RED))
	if Loc.bilingual:
		_side.add_child(_wrap(Loc.pick(s["name"], Loc.other()), 19, UI.INDIGO))
	_side.add_child(_wrap(Loc.t("hr_where") % Loc.pick(s["where"]), 19))
	_side.add_child(_wrap(Loc.t("hr_era_line") % Loc.pick(s["era_text"]), 19))
	_side.add_child(_wrap(Loc.t("hr_label_" + str(s["label"])), 19, _label_color(str(s["label"]))))
	if _is_open(s):
		_side.add_child(_wrap(Loc.t("hr_what"), 22, UI.INDIGO))
		_side.add_child(UI.rich(Loc.both(s["what"]), 20))
		_side.add_child(_wrap(Loc.t("hr_fun"), 22, UI.INDIGO))
		_side.add_child(UI.rich(Loc.both(s["fun"]), 20))
	else:
		var ep := Data.episode(HG.unlock_episode(s))
		var title := Loc.pick(ep.get("title", ""))
		_side.add_child(UI.panel(_wrap(Loc.t("hr_locked_note") % title, 20)))
	for ep_id in s["eps"]:
		VN.episode_links(_side, str(ep_id), "heritage")
	_side.add_child(_wrap(Loc.t("hr_source") % str(s["source"]), 14, Color(UI.INK, 0.7)))
	_side.add_child(_wrap(Loc.t("hr_draft"), 15, Color(UI.INK, 0.7)))


# ---- quiz: "Where is it?" -----------------------------------------------------------------------------

func start_quiz() -> void:
	if _qseed == 0:
		_qseed = int(args.get("seed", Time.get_ticks_usec()))
	else:
		_qseed += 1
	q_rounds = HG.quiz_rounds(_d, _qseed, HG.QUIZ_N)
	q_idx = 0
	q_points = 0
	q_close = 0
	q_results.clear()
	q_finished = false
	_show_round()


func _show_round() -> void:
	_clear_content()
	q_answered = false
	q_pin = Vector2(-1, -1)
	var r: Dictionary = q_rounds[q_idx]
	var head := HBoxContainer.new()
	_content.add_child(head)
	var l1 := UI.label(Loc.t("hr_q_round") % [q_idx + 1, q_rounds.size()], 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	head.add_child(UI.label(Loc.t("hr_q_score") % q_points, 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_content.add_child(row)
	_qmap = VN.MapView.new()
	_qmap.view = "all"
	_qmap.custom_minimum_size = Vector2(300.0 if _compact() else 420.0, 0)
	_qmap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_qmap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_qmap)
	_qlayer = Control.new()
	_qlayer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_qlayer.focus_mode = Control.FOCUS_ALL
	_qlayer.mouse_filter = Control.MOUSE_FILTER_STOP
	_qlayer.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_qlayer.draw.connect(_draw_layer)
	_qlayer.gui_input.connect(_layer_input)
	_qlayer.focus_entered.connect(_qlayer.queue_redraw)
	_qlayer.focus_exited.connect(_qlayer.queue_redraw)
	_qmap.add_child(_qlayer)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340.0 if _compact() else 400.0, 0)
	row.add_child(panel)
	_qscroll = ScrollContainer.new()
	_qscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_qscroll)
	_qside = VBoxContainer.new()
	_qside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_qside.add_theme_constant_override("separation", 8)
	_qscroll.add_child(_qside)
	_qside.add_child(_wrap(Loc.t("hr_q_find") % Loc.pick(r["name"]), 26, UI.RED))
	_qside.add_child(_wrap(Loc.t("hr_q_clue") % Loc.pick(r["clue"]), 20))
	_qhint = _wrap(Loc.t("hr_q_tap"), 18, Color(UI.INK, 0.8))
	_qside.add_child(_qhint)
	_qconfirm = UI.primary(UI.button(Loc.t("hr_q_confirm"), confirm, Vector2(0, 56)))
	_qconfirm.disabled = true
	_qside.add_child(_qconfirm)
	if Platform.show_keys():
		_qside.add_child(_wrap(Loc.t("hr_q_keys"), 15, Color(UI.INK, 0.7)))
	_qside.add_child(UI.button(Loc.t("hr_q_quit"), _show_browse, Vector2(0, 56)))
	_focus.call_deferred(_qlayer)


func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		c.grab_focus()


## Put the pin at a pixel of the map layer (clamped). False when no round is open for answers.
func place_pin(px: Vector2) -> bool:
	if q_answered or q_finished or _qlayer == null:
		return false
	var sz := _qlayer.size
	q_pin = Vector2(clampf(px.x, 0.0, sz.x), clampf(px.y, 0.0, sz.y))
	_qconfirm.disabled = false
	_qhint.text = Loc.t("hr_q_placed")
	_qlayer.queue_redraw()
	return true


func nudge(delta: Vector2) -> bool:
	if q_answered or q_finished or _qlayer == null:
		return false
	var at := q_pin if q_pin.x >= 0.0 else _qlayer.size * 0.5
	return place_pin(at + delta)


func _layer_input(e: InputEvent) -> void:
	var layer := _qlayer
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if place_pin(e.position):
			layer.accept_event()
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not q_answered:
		place_pin(e.position)
	elif e is InputEventKey and e.pressed:
		var mul := 4.0 if e.shift_pressed else 1.0
		var d := Vector2.ZERO
		if e.is_action("ui_left"):
			d = Vector2.LEFT
		elif e.is_action("ui_right"):
			d = Vector2.RIGHT
		elif e.is_action("ui_up"):
			d = Vector2.UP
		elif e.is_action("ui_down"):
			d = Vector2.DOWN
		if d != Vector2.ZERO:
			nudge(d * STEP * mul)
			layer.accept_event()
		elif e.is_action("ui_accept"):
			if q_answered:
				next()
			else:
				confirm()
			layer.accept_event()


## Score the pin. Returns the result, or {} when there is no pin / nothing to answer.
func confirm() -> Dictionary:
	if q_answered or q_finished or q_pin.x < 0.0 or q_idx >= q_rounds.size():
		return {}
	q_answered = true
	var r: Dictionary = q_rounds[q_idx]
	var res := HG.grade(r, q_pin, _qlayer.size)
	res["id"] = r["id"]
	q_points += int(res["points"])
	q_results.append(res)
	if int(res["stars"]) > 0:
		q_close += 1
		Sfx.play("good")
	else:
		Sfx.play("bad")
	_show_feedback(r, res)
	return res


func _show_feedback(r: Dictionary, res: Dictionary) -> void:
	_qlayer.queue_redraw()
	_qconfirm.visible = false
	_qhint.visible = false
	var st: int = res["stars"]
	var key := "hr_q_great" if st == 3 else ("hr_q_good" if st == 2 else ("hr_q_ok" if st == 1 else "hr_q_miss"))
	var panel := PanelContainer.new()
	_qside.add_child(panel)
	_qside.move_child(panel, 2)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(UI.stars(st, 30))
	v.add_child(_wrap(Loc.t(key) % int(round(res["km"])), 20, UI.GREEN if st > 0 else UI.RED))
	v.add_child(_wrap(Loc.t("hr_q_where") % [Loc.pick(r["name"]), Loc.pick(r["where"])], 18))
	if HG.uncertain(r):
		v.add_child(_wrap(Loc.t("hr_q_uncertain"), 16, Color(UI.INK, 0.75)))
	var last := q_idx + 1 >= q_rounds.size()
	var nb := UI.primary(UI.button(Loc.t("hr_q_finish") if last else Loc.t("hr_q_next"), next, Vector2(0, 56)))
	_qside.add_child(nb)
	_qside.move_child(nb, 3)
	_qscroll.scroll_vertical = 0
	_focus.call_deferred(nb)


func next() -> bool:
	if not q_answered or q_finished:
		return false
	q_idx += 1
	if q_idx >= q_rounds.size():
		_show_result()
	else:
		_show_round()
	return true


func _show_result() -> void:
	q_finished = true
	var is_best := HG.record_quiz(q_points)
	Save.save()
	_clear_content()
	_content.add_child(_wrap(Loc.t("hr_q_done"), 32, UI.RED))
	_content.add_child(_wrap(Loc.t("hr_q_total") % [q_points, q_rounds.size() * 100, q_close, q_rounds.size()], 22, UI.INDIGO))
	_content.add_child(_wrap(Loc.t("hr_q_best") % HG.best() + ("  " + Loc.t("hr_q_new_best") if is_best else ""), 20, UI.GREEN))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for i in q_rounds.size():
		var r: Dictionary = q_rounds[i]
		var res: Dictionary = q_results[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		list.add_child(line)
		line.add_child(UI.stars(int(res["stars"]), 22))
		var t := _wrap("%s – %d km" % [Loc.pick(r["name"]), int(round(res["km"]))], 19)
		line.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_content.add_child(row)
	var again := UI.primary(UI.button(Loc.t("hr_q_again"), start_quiz, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(again)
	var back := UI.button(Loc.t("hr_q_to_map"), _show_browse, Vector2(0, 56))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	_focus.call_deferred(again)


func _draw_layer() -> void:
	if _qlayer == null or q_idx >= q_rounds.size():
		return
	var sz := _qlayer.size
	if _qlayer.has_focus():
		_qlayer.draw_rect(Rect2(Vector2.ZERO, sz).grow(-3), UI.GOLD, false, 3.0)
	var r: Dictionary = q_rounds[q_idx]
	if q_answered:
		var at := MG.project(r["lat"], r["lon"], sz)
		var mul := MG.UNCERTAIN_MUL if HG.uncertain(r) else 1.0
		var rad := MG.TOL[0] * mul * MG.px_per_km(sz)
		_qlayer.draw_circle(at, rad, Color(UI.GREEN, 0.25))
		_qlayer.draw_arc(at, rad, 0.0, TAU, 48, UI.GREEN, 2.0, true)
		if q_pin.x >= 0.0:
			_qlayer.draw_line(q_pin, at, UI.INK, 2.0, true)
		_qlayer.draw_circle(at, 8.0, UI.RED)
		_qlayer.draw_arc(at, 8.0, 0.0, TAU, 20, UI.INK, 2.0, true)
	if q_pin.x >= 0.0:
		_qlayer.draw_circle(q_pin + Vector2(2, 2), 10.0, Color(0, 0, 0, 0.25))
		_qlayer.draw_circle(q_pin, 10.0, UI.INDIGO)
		_qlayer.draw_arc(q_pin, 10.0, 0.0, TAU, 20, UI.PAPER, 2.5, true)
		_qlayer.draw_line(q_pin - Vector2(16, 0), q_pin + Vector2(16, 0), UI.INK, 1.5)
		_qlayer.draw_line(q_pin - Vector2(0, 16), q_pin + Vector2(0, 16), UI.INK, 1.5)
