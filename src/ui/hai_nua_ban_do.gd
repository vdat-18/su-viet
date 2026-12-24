extends Control
## "Hai nua ban do" (two halves of one map): cooperative describe-and-place game for two people on one device, or solo.
## The describer reads a source card naming a place and describes it aloud without naming it; the placer sees only an
## unlabelled outline of Vietnam and puts a pin. Scoring is by region plus a generous radius (never exact coordinates).
## Logic: src/core/hai_nua_ban_do.gd. Data: src/data/hai_nua_ban_do.json (AI draft, teacher review).
## Two panels (card | map) in a BoxContainer: side by side when wide, stacked when narrow. Static between taps:
## the pad redraws only when a pin or phase changes, no _process, so the idle detector lets the screen rest.
## Progress (Save): hnb_stars (team total), hnb_region_stars {region: stars}, hnb_rounds (int).
## Args: back (scene to return to, default "explore"), solo (bool), seed (int, fixed rounds for tests), stars (int, tests only:
##       overrides the saved team stars so a test can open every region).

const HB := preload("res://src/core/hai_nua_ban_do.gd")
const PAL := preload("res://src/core/palette.gd")
const VN := preload("res://src/ui/vnmap.gd")

const GUARD_MS := 500
const NARROW := 760.0

var args: Dictionary = {}
var solo := false
var phase := "home"
var round_idx := 0
var ids: Array = []              ## card ids of this round
var pin_i := 0
var pin := Vector2.INF           ## placed pin (lat, lon), INF until placed
var results: Array = []          ## result id per finished pin of this round
var used: Array = []             ## cards already played in this session
var _stars_override := -1
var _seed := 0
var _lock_until := 0
var _body: VBoxContainer
var _panels: BoxContainer
var _pad: Pad
var _confirm: Button


## Unlabelled outline of Vietnam with the player's pin and, after the reveal, the true spot and its radius.
class Pad extends Control:
	signal moved(ll: Vector2)
	const HBC := preload("res://src/core/hai_nua_ban_do.gd")
	var interactive := false
	var pin := Vector2.INF
	var truth := Vector2.INF
	var radius_km := 0.0
	var pin_text := "A"

	func _init() -> void:
		clip_contents = true
		custom_minimum_size = Vector2(240, 240)
		focus_mode = Control.FOCUS_ALL
		resized.connect(queue_redraw)

	func set_state(p: Vector2, t: Vector2, r: float, can_tap: bool) -> void:
		pin = p
		truth = t
		radius_km = r
		interactive = can_tap
		mouse_default_cursor_shape = Control.CURSOR_CROSS if can_tap else Control.CURSOR_ARROW
		queue_redraw()

	## A wheel over the pad scrolls the page (the pad itself stops mouse events, so pass it on).
	func _scroll_page(dir: int) -> void:
		var n: Node = get_parent()
		while n != null and not (n is ScrollContainer):
			n = n.get_parent()
		if n != null:
			(n as ScrollContainer).scroll_vertical += dir * 80

	func _gui_input(e: InputEvent) -> void:
		var wh := e as InputEventMouseButton
		if wh != null and wh.pressed and (wh.button_index == MOUSE_BUTTON_WHEEL_UP or wh.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_scroll_page(-1 if wh.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			accept_event()
			return
		if not interactive:
			return
		var mb := e as InputEventMouseButton
		var mm := e as InputEventMouseMotion
		var key := e as InputEventKey
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			moved.emit(HBC.to_ll(mb.position, size))
		elif mm != null and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			moved.emit(HBC.to_ll(mm.position, size))
		elif key != null and key.pressed:
			var step := Vector2.ZERO
			match key.keycode:
				KEY_UP: step = Vector2(0.3, 0.0)
				KEY_DOWN: step = Vector2(-0.3, 0.0)
				KEY_LEFT: step = Vector2(0.0, -0.3)
				KEY_RIGHT: step = Vector2(0.0, 0.3)
			if step != Vector2.ZERO:
				var from := pin if pin != Vector2.INF else Vector2((HBC.LAT_MIN + HBC.LAT_MAX) * 0.5, (HBC.LON_MIN + HBC.LON_MAX) * 0.5)
				moved.emit(Vector2(clampf(from.x + step.x, HBC.LAT_MIN, HBC.LAT_MAX), clampf(from.y + step.y, HBC.LON_MIN, HBC.LON_MAX)))
				accept_event()

	func _at(ll: Vector2) -> Vector2:
		return HBC.to_px(ll.x, ll.y, size)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("bcd3d6"))
		var pts := PackedVector2Array()
		for c: Array in VN.MapView.OUTLINE:
			pts.append(HBC.to_px(c[0], c[1], size))
		draw_colored_polygon(pts, VN.MapView.LAND)
		pts.append(pts[0])
		draw_polyline(pts, UI.INK, 2.0, true)
		for isl: Array in VN.MapView.ISLANDS:
			var ip := HBC.to_px(isl[0], isl[1], size)
			draw_circle(ip, 4.0, VN.MapView.LAND)
			draw_arc(ip, 4.0, 0.0, TAU, 12, UI.INK, 1.5)
		_draw_inset()
		if truth != Vector2.INF:
			var tp := _at(truth)
			draw_arc(tp, HBC.km_to_px(radius_km, size), 0.0, TAU, 48, Color(UI.INK, 0.6), 2.0, true)
			if pin != Vector2.INF:
				draw_dashed_line(_at(pin), tp, UI.INK, 2.0, 8.0)
			var d := PackedVector2Array([tp + Vector2(0, -15), tp + Vector2(12, 0), tp + Vector2(0, 15), tp + Vector2(-12, 0)])
			draw_colored_polygon(d, UI.GOLD)
			d.append(d[0])
			draw_polyline(d, UI.INK, 3.0, true)
		if pin != Vector2.INF:
			var p := _at(pin)
			draw_circle(p, 15.0, UI.INDIGO)
			draw_arc(p, 15.0, 0.0, TAU, 24, UI.PAPER, 3.0, true)
			draw_string(UI.FONT_STRONG, p + Vector2(-20, 7), pin_text, HORIZONTAL_ALIGNMENT_CENTER, 40, UI.fs(20), UI.PAPER)
		draw_rect(Rect2(Vector2.ZERO, size), UI.INK, false, 3.0)
		if has_focus() and interactive:
			draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), UI.INDIGO, false, 3.0)

	## Hoang Sa and Truong Sa lie east of the frame: a small inset at the bottom right (never scored).
	func _draw_inset() -> void:
		var w := minf(size.x * 0.3, 150.0)
		var h := minf(size.y * 0.28, 130.0)
		var box := Rect2(size - Vector2(w, h) - Vector2(6, 6), Vector2(w, h))
		draw_rect(box, Color("bcd3d6"))
		draw_rect(box, UI.INK, false, 1.5)
		var lat0 := 17.4
		var lat1 := 7.6
		var lon0 := 110.8
		var lon1 := 116.4
		for list: Array in [VN.MapView.HOANG_SA, VN.MapView.TRUONG_SA]:
			for c: Array in list:
				var at := box.position + Vector2((float(c[1]) - lon0) / (lon1 - lon0) * w, (lat0 - float(c[0])) / (lat0 - lat1) * h)
				draw_circle(at, 2.5, VN.MapView.LAND)
				draw_arc(at, 2.5, 0.0, TAU, 10, UI.INK, 1.2)
		var fs := UI.fs(16)
		draw_string(UI.FONT_STRONG, box.position + Vector2(4, fs + 1), Loc.t("hnb_hs"), HORIZONTAL_ALIGNMENT_LEFT, w - 6, fs, UI.INK)
		draw_string(UI.FONT_STRONG, box.position + Vector2(4, h - 5), Loc.t("hnb_ts"), HORIZONTAL_ALIGNMENT_LEFT, w - 6, fs, UI.INK)


func _ready() -> void:
	var content := UI.page(self, Loc.t("hnb_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_stars_override = int(args.get("stars", -1))
	solo = bool(args.get("solo", false))
	if not HB.playable():
		_body.add_child(UI.label(Loc.t("hnb_empty"), 24, UI.RED))
		return
	show_home()


## Platform pace hook: nothing animates here, redraw only on change.
func platform_idle() -> bool:
	return true


# ---- helpers ----------------------------------------------------------------------------------------

func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_panels = null
	_pad = null
	_confirm = null


## True while the screen has just been rebuilt: ignores a second tap on the same spot.
func _guarded() -> bool:
	return Time.get_ticks_msec() < _lock_until


func _arm() -> void:
	_lock_until = Time.get_ticks_msec() + GUARD_MS


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _wrap(text: String, size: int, col: Color = UI.INK) -> Label:
	var l := UI.label(text, size, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _bi(vb: Control, d: Variant, size: int, col: Color = UI.INK) -> void:
	vb.add_child(_wrap(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(_wrap(o, maxi(size - 3, 18), Color(UI.INK, 0.8)))


func _scroll(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _seat(s: String) -> String:
	return Loc.t("hnb_seat_" + s.to_lower())


# ---- progress ---------------------------------------------------------------------------------------

func team_stars() -> int:
	if _stars_override >= 0:
		return _stars_override
	return int(Save.get_v("hnb_stars", 0))


func region_stars() -> Dictionary:
	var d: Variant = Save.get_v("hnb_region_stars", {})
	return d if d is Dictionary else {}


func _add_stars(region: String, pts: int) -> void:
	if pts <= 0:
		return
	var m := region_stars()
	m[region] = int(m.get(region, 0)) + pts
	Save.set_v("hnb_region_stars", m)
	var total := int(Save.get_v("hnb_stars", 0)) + pts
	Save.set_v("hnb_stars", total)
	if _stars_override >= 0:
		_stars_override += pts


## The tick only for a card that is "true" AND signed off (no draft flag). Draft cards say so in words.
func _checked(c: Dictionary) -> bool:
	return str(c.get("label", "")) == "true" and not bool(c.get("draft", false))


func _label_text(c: Dictionary) -> String:
	if _checked(c):
		return "✓ " + Loc.t("hnb_label_true")
	match str(c.get("label", "")):
		"true": return "? " + Loc.t("hnb_label_draft")
		"legend-disputed": return "~ " + Loc.t("hnb_label_legend")
	return "? " + Loc.t("hnb_label_unverified")


func _label_col(c: Dictionary) -> Color:
	return PAL.text_color("ok") if _checked(c) else PAL.text_color("warn")


## Present-day province: a plain string, or {vi, en} when the name changed in the 2025 reorganisation.
func _modern(c: Dictionary) -> String:
	var m: Variant = c.get("modern", "")
	return Loc.pick(m) if m is Dictionary else str(m)


# ---- home -------------------------------------------------------------------------------------------

func show_home() -> void:
	phase = "home"
	_arm()
	_clear()
	var vb := _scroll(_body)
	vb.add_child(_wrap(Loc.t("hnb_intro"), 22))
	vb.add_child(_wrap(Loc.t("hnb_rules"), 20, UI.INDIGO))
	var first := _btn(Loc.t("hnb_mode_pass"), func(): _start_mode(false))
	vb.add_child(first)
	vb.add_child(_wrap(Loc.t("hnb_mode_pass_d"), 18, Color(UI.INK, 0.75)))
	vb.add_child(_btn(Loc.t("hnb_mode_solo"), func(): _start_mode(true)))
	vb.add_child(_wrap(Loc.t("hnb_mode_solo_d"), 18, Color(UI.INK, 0.75)))
	_chart(vb)
	vb.add_child(_wrap(Loc.t("hnb_note"), 18, Color(UI.INK, 0.7)))
	_focus.call_deferred(first)


func _chart(vb: VBoxContainer) -> void:
	var stars := team_stars()
	vb.add_child(_wrap(Loc.t("hnb_chart_h") % stars, 24, UI.GOLD_TEXT))
	var rs := region_stars()
	for r: Dictionary in HB.chart(stars):
		var rid := str(r["id"])
		var name := Loc.pick(HB.region(rid)["name"])
		var line := ""
		if bool(r["open"]):
			line = Loc.t("hnb_chart_open") % [name, int(rs.get(rid, 0))]
		else:
			line = Loc.t("hnb_chart_locked") % [name, int(r["need"]) - stars]
		vb.add_child(_wrap(line, 19, PAL.text_color("ok") if bool(r["open"]) else Color(UI.INK, 0.8)))


func _start_mode(is_solo: bool) -> void:
	if _guarded():
		return
	solo = is_solo
	round_idx = 0
	used.clear()
	start_round()


# ---- round ------------------------------------------------------------------------------------------

func start_round() -> void:
	_seed += 1
	var fresh_n := HB.pool(team_stars()).filter(func(i): return not used.has(i)).size()
	if fresh_n < HB.PINS_PER_ROUND:
		used = ids.duplicate()   ## pool used up: recycle, avoiding only the round just played
	ids = HB.make_round(_seed, team_stars(), used)
	pin_i = 0
	results.clear()
	pin = Vector2.INF
	if ids.is_empty():
		show_home()
		return
	for id in ids:
		if not used.has(id):
			used.append(id)
	_goto(HB.phases(solo)[0])


func _goto(ph: String) -> void:
	phase = ph
	_arm()
	_render()


## Advance to the next phase of the current pin (after "reveal" the next pin, or the end of the round).
func advance() -> void:
	var nx := HB.next_phase(phase, solo)
	if nx != "":
		_goto(nx)
		return
	pin_i += 1
	pin = Vector2.INF
	if pin_i >= ids.size():
		_round_end()
	else:
		_goto(HB.phases(solo)[0])


func _step() -> void:
	if _guarded():
		return
	advance()


func current_card() -> Dictionary:
	return HB.card(str(ids[pin_i])) if pin_i < ids.size() else {}


## Put (or move) the pin. Only in the "place" phase.
func place_pin(lat: float, lon: float) -> void:
	if phase != "place":
		return
	pin = Vector2(lat, lon)
	if _pad != null:
		_pad.set_state(pin, Vector2.INF, 0.0, true)
	if _confirm != null:
		_confirm.disabled = false
		_confirm.text = Loc.t("hnb_confirm")


## Lock the pin in and show the reveal.
func confirm_pin() -> void:
	if phase != "place" or pin == Vector2.INF or _guarded():
		return
	var s := HB.score_pin(str(ids[pin_i]), pin.x, pin.y)
	results.append(str(s["result"]))
	Sfx.play("win" if s["result"] == "in_region" else "click")
	_goto("reveal")


func _render() -> void:
	_clear()
	if phase.begins_with("cover_"):
		_draw_cover()
		return
	var seat := HB.seats(round_idx)
	var head := _wrap(Loc.t("hnb_head") % [round_idx + 1, pin_i + 1, ids.size(), _seat(seat["placer"]), _seat(seat["describer"])], 20, UI.INDIGO)
	_body.add_child(head)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	_body.add_child(sc)
	_panels = BoxContainer.new()
	_panels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panels.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panels.add_theme_constant_override("separation", 14)
	sc.add_child(_panels)
	var left := _panel()
	var right := _panel()
	_set_orientation()
	_panels.resized.connect(_set_orientation)
	_fill_left(left)
	_fill_right(right)
	_focus.call_deferred(_confirm if phase == "place" and _confirm != null and not _confirm.disabled else null)


func _set_orientation() -> void:
	if _panels != null:
		_panels.vertical = size.x < NARROW


func _panel() -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)
	_panels.add_child(pc)
	return vb


func _fill_left(vb: VBoxContainer) -> void:
	var c := current_card()
	var seat := HB.seats(round_idx)
	match phase:
		"describe":
			vb.add_child(_wrap(Loc.t("hnb_card_h") % _seat(seat["describer"]), 24, UI.RED))
			_bi(vb, c["name"], 28, UI.INK)
			_bi(vb, c["clue"], 21, UI.INK)
			vb.add_child(_wrap(Loc.t("hnb_dont_say"), 20, PAL.text_color("warn")))
			vb.add_child(_wrap(_label_text(c), 20, _label_col(c)))
			var hide := _btn(Loc.t("hnb_hide"), func(): _step())
			vb.add_child(hide)
		"place":
			vb.add_child(_wrap(Loc.t("hnb_hidden_h"), 24, UI.RED))
			vb.add_child(_wrap(Loc.t("hnb_hidden") % _seat(seat["placer"]), 21))
		"reveal":
			var res := str(results[results.size() - 1])
			var sym := {"in_region": "✓✓", "neighbour": "≈", "miss": "✗"}
			vb.add_child(_wrap("%s %s" % [sym[res], Loc.t("hnb_res_" + res)], 26, PAL.text_color("ok") if res == "in_region" else (PAL.text_color("warn") if res == "neighbour" else PAL.text_color("bad"))))
			vb.add_child(_wrap(Loc.t("hnb_pts") % int(HB.POINTS[res]), 20, UI.GOLD_TEXT))
			_bi(vb, c["name"], 26, UI.RED)
			_bi(vb, c["fact"], 21, UI.INK)
			vb.add_child(_wrap(Loc.t("hnb_region_is") % Loc.pick(HB.region(str(c["region"]))["name"]), 20, UI.INDIGO))
			vb.add_child(_wrap(_label_text(c), 20, _label_col(c)))
			if not _checked(c):
				vb.add_child(_wrap(Loc.t("hnb_unsure_note"), 20, PAL.text_color("warn")))
			vb.add_child(_wrap(Loc.t("hnb_source") % Loc.pick(c["source"]), 20, Color(UI.INK, 0.9)))
			vb.add_child(_wrap(Loc.t("hnb_modern") % _modern(c), 20, Color(UI.INK, 0.9)))
			vb.add_child(_wrap(Loc.t("hnb_modern_note"), 20, Color(UI.INK, 0.85)))
			var last := pin_i + 1 >= ids.size()
			var nb := UI.primary(_btn(Loc.t("hnb_finish") if last else Loc.t("hnb_next"), func(): _step()))
			vb.add_child(nb)
			_focus.call_deferred(nb)


## The pad takes every drag (to move the pin), so on a touch screen the page could not be scrolled from it.
## This strip passes drags on to the ScrollContainer, so a finger always has somewhere to scroll from.
func _scroll_strip() -> Control:
	var strip := Label.new()
	strip.text = Loc.t("hnb_scroll_strip")
	strip.custom_minimum_size = Vector2(0, 44)
	strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	strip.add_theme_font_size_override("font_size", 16)
	strip.add_theme_color_override("font_color", Color(UI.INK, 0.6))
	return strip


func _fill_right(vb: VBoxContainer) -> void:
	var seat := HB.seats(round_idx)
	_pad = Pad.new()
	_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pad.custom_minimum_size = Vector2(260, 240)
	_pad.pin_text = str(seat["placer"])
	_pad.moved.connect(func(ll: Vector2): place_pin(ll.x, ll.y))
	match phase:
		"describe":
			vb.add_child(_wrap(Loc.t("hnb_wait") % _seat(seat["placer"]), 21, Color(UI.INK, 0.8)))
			vb.add_child(_pad)
			vb.add_child(_scroll_strip())
			_pad.set_state(Vector2.INF, Vector2.INF, 0.0, false)
		"place":
			vb.add_child(_wrap(Loc.t("hnb_place_h") % _seat(seat["placer"]), 22, UI.INDIGO))
			_confirm = UI.primary(_btn(Loc.t("hnb_confirm") if pin != Vector2.INF else Loc.t("hnb_tap_first"), func(): confirm_pin()))
			_confirm.disabled = pin == Vector2.INF
			vb.add_child(_confirm)   ## above the pad: always reachable without scrolling
			vb.add_child(_pad)
			vb.add_child(_scroll_strip())
			_pad.set_state(pin, Vector2.INF, 0.0, true)
		"reveal":
			var c := current_card()
			vb.add_child(_wrap(Loc.t("hnb_legend_map"), 19, Color(UI.INK, 0.8)))
			vb.add_child(_pad)
			vb.add_child(_scroll_strip())
			_pad.set_state(pin, Vector2(float(c["lat"]), float(c["lon"])), float(c["radius_km"]), false)


func _draw_cover() -> void:
	var seat := HB.seats(round_idx)
	var describer := phase == "cover_describer"
	var who := _seat(seat["describer"] if describer else seat["placer"])
	var vb := _scroll(_body)   ## fills the width (no fixed minimum), scrolls on short screens
	vb.add_child(_wrap(Loc.t("hnb_head") % [round_idx + 1, pin_i + 1, ids.size(), _seat(seat["placer"]), _seat(seat["describer"])], 20, UI.INDIGO))
	vb.add_child(_wrap(Loc.t("hnb_cover_pass") % who, 30, UI.RED))
	vb.add_child(_wrap(Loc.t("hnb_cover_describer") if describer else Loc.t("hnb_cover_placer"), 21))
	var b := UI.primary(_btn(Loc.t("hnb_reveal_card") if describer else Loc.t("hnb_reveal_map"), func(): _step(), 72))
	vb.add_child(b)
	_focus.call_deferred(b)


# ---- end of round -----------------------------------------------------------------------------------

func _round_end() -> void:
	var before := team_stars()
	var pts := HB.round_points(results)
	for i in ids.size():
		_add_stars(str(HB.card(str(ids[i]))["region"]), int(HB.POINTS[str(results[i])]))
	Save.set_v("hnb_rounds", int(Save.get_v("hnb_rounds", 0)) + 1)
	Save.save()
	var after := team_stars()
	var fresh := HB.newly_unlocked(before, after)
	phase = "round_end"
	_arm()
	_clear()
	var vb := _scroll(_body)
	vb.add_child(UI.label(Loc.t("hnb_round_done") % (round_idx + 1), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("hnb_round_pts") % [pts, HB.max_points()], 28, PAL.text_color("ok"), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("hnb_team_stars") % after, 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	for id in fresh:
		vb.add_child(UI.label(Loc.t("hnb_unlocked") % Loc.pick(HB.region(str(id))["name"]), 22, PAL.text_color("ok"), HORIZONTAL_ALIGNMENT_CENTER))
	var goal := HB.next_goal(after)
	if not goal.is_empty():
		vb.add_child(UI.label(Loc.t("hnb_next_goal") % [Loc.pick(HB.region(str(goal["id"]))["name"]), int(goal["need"]) - after], 20, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	var seat := HB.seats(round_idx + 1)
	vb.add_child(UI.label(Loc.t("hnb_swap") % [_seat(seat["placer"]), _seat(seat["describer"])], 21, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var again := UI.primary(_btn(Loc.t("hnb_again"), func(): _next_round()))
	vb.add_child(again)
	vb.add_child(_btn(Loc.t("hnb_to_home"), func(): _home_guarded()))
	_focus.call_deferred(again)


func _home_guarded() -> void:
	if _guarded():
		return
	show_home()


func _next_round() -> void:
	if _guarded():
		return
	round_idx += 1
	start_round()
