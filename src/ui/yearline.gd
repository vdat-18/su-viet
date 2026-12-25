extends Control
## "Du hành thời gian": a year scrubber from the earliest to the latest episode.
## Args: back (scene to return to, default "menu"), year (int, optional start year).
## Years come only from the repo: the year text of each episode and src/data/people.json
## (numbers transcribed into src/data/ui/yearline.json, key "yl_data"). Uncertain years carry "~".
## Episode 1 is legend and has no year, so it lives in its own "legend" zone at the left of the track.

const DATA_FILE := "res://src/data/ui/yearline.json"
const PEOPLE_FILE := "res://src/data/people.json"
const HUB := preload("res://src/ui/hub_parts.gd")  # rounded prints in an ink frame
const LEG := -100000          # handle value for the legend zone
const STEP := 10
const NEAR_YEARS := 25
const NEAR_EPS := 3

static var _last := LEG - 1   # last year shown this session (LEG - 1 = none yet)

var args: Dictionary = {}
var _eps: Array = []          # {ep, id, a, b, approx, legend}
var _people: Array = []       # {p, id, a, b, approx}  (a / b = INF-free ints, null when unknown)
var _bands: Array = []        # {name, a, b}
var _stops: Array = []
var _vmin := 0
var _vmax := 0
var _y := LEG
var _track: Track
var _pill: Label
var _era_l: Label
var _col_eps: VBoxContainer
var _col_people: VBoxContainer
var _btn_prev: Button
var _btn_next: Button
var _btn_back: Button
var _btn_fwd: Button
var _btn_zoom: Button
var _sig := ""
var _refresh_queued := false


## "257 TCN", "năm 40", "~179 TCN"; the legend zone has no year.
static func fmt_year(y: int, approx: bool = false) -> String:
	if y == LEG:
		return Loc.t("yl_legend_year")
	var s := (Loc.t("yl_bce") % str(-y)) if y < 0 else (Loc.t("yl_ce") % str(y))
	return ("~" if approx else "") + s


static func fmt_range(a: int, b: int, approx: bool) -> String:
	if a == b:
		return fmt_year(a, approx)
	var s := ""
	if a < 0 and b < 0:
		s = Loc.t("yl_bce") % ("%d–%d" % [-a, -b])
	elif a > 0 and b > 0:
		s = Loc.t("yl_ce") % ("%d–%d" % [a, b])
	else:
		s = fmt_year(a) + " – " + fmt_year(b)
	return ("~" if approx else "") + s


func _ready() -> void:
	Sfx.music("menu")
	_load()
	var content := UI.page(self, Loc.t("yl_title"), str(args.get("back", "menu")))
	content.add_theme_constant_override("separation", 6)
	# year pill + era
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	content.add_child(head)
	_pill = UI.label("", 34, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	_pill.custom_minimum_size = Vector2(276, 0)  # 300 with the plate: a running counter never jitters
	head.add_child(UI.lacquer(_pill))
	_era_l = UI.misprint(UI.heading("", UI.T_H2, UI.INDIGO))
	_era_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	_era_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_era_l)
	_btn_zoom = UI.button(Loc.t("yl_zoom_in"), _toggle_zoom, Vector2(220, 56))
	head.add_child(_btn_zoom)
	# track flanked by big buttons
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	_btn_prev = _step("back", "yl_prev_mark", _jump_stop.bind(-1))
	_btn_back = _step("back", "yl_back10", _nudge.bind(-STEP))
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	_btn_next = _step("next", "yl_next_mark", _jump_stop.bind(1))
	_btn_fwd = _step("next", "yl_fwd10", _nudge.bind(STEP))
	for b: Button in [_btn_prev, _btn_back, _btn_next, _btn_fwd]:
		UI.tone(b, "indigo")
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_btn_prev)
	left.add_child(_btn_back)
	right.add_child(_btn_next)
	right.add_child(_btn_fwd)
	_track = Track.new()
	_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track.setup(_eps, _people, _bands, _vmin, _vmax, fmt_year)
	_track.picked.connect(_set_year)
	_track.nudged.connect(_nudge)
	_track.homed.connect(func(end: bool): _set_year(_vmax if end else LEG))
	row.add_child(left)
	row.add_child(_track)
	row.add_child(right)
	content.add_child(UI.well(_key()))
	# information
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(panel)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	sc.add_child(cols)
	_col_eps = _column(cols, 1.3)  # its cards carry a picture and two buttons
	_col_people = _column(cols)
	_set_year(_start_year())
	_track.grab_focus()


## A tall side button: arrow above the words (an arrow typed into the text wrapped to a line of its own).
func _step(kind: String, key: String, cb: Callable) -> Button:
	var b := UI.button_icon(kind, Loc.t(key).replace("◀", "").replace("▶", "").strip_edges(), cb, Vector2(150, 64))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return b


## The key shows the very marks the track draws; each word comes from "yl_key".
func _key() -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 2)
	for part in Loc.t("yl_key").split("   ", false):
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		var text := part.strip_edges()
		if KeyMark.GLYPHS.contains(text.left(1)):
			var m := KeyMark.new()
			m.glyph = text.left(1)
			m.custom_minimum_size = Vector2(20, 22)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.add_child(m)
			text = text.substr(1).strip_edges()
		item.add_child(UI.label(text, UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
		flow.add_child(item)
	return flow


func _column(parent: Control, share := 1.0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = share
	v.add_theme_constant_override("separation", 8)
	parent.add_child(v)
	return v


# ---------------------------------------------------------------- data

func _load() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
	var tbl: Dictionary = (raw as Dictionary).get("yl_data", {}) if raw is Dictionary else {}
	var ep_tbl: Dictionary = tbl.get("eps", {})
	var pe_tbl: Dictionary = tbl.get("people", {})
	var lo := 1 << 30
	var hi := -(1 << 30)
	for ep: Dictionary in Data.episodes:
		var r: Variant = ep_tbl.get(ep["id"])
		if not r is Dictionary:
			continue
		var d: Dictionary = r
		var item := {"ep": ep, "id": ep["id"], "legend": bool(d.get("legend", false)), "a": 0, "b": 0, "approx": bool(d.get("approx", false)), "state": 0}
		if not item["legend"]:
			item["a"] = int(d["a"])
			item["b"] = int(d["b"])
			lo = mini(lo, item["a"])
			hi = maxi(hi, item["b"])
		_eps.append(item)
	var pj: Variant = JSON.parse_string(FileAccess.get_file_as_string(PEOPLE_FILE))
	var plist: Array = (pj as Dictionary).get("people", []) if pj is Dictionary else []
	for p: Dictionary in plist:
		var r2: Variant = pe_tbl.get(p["id"])
		if not r2 is Dictionary:
			continue
		var d2: Dictionary = r2
		var it := {"p": p, "id": p["id"], "a": null, "b": null, "approx": bool(p.get("uncertain", false))}
		if d2.has("a"):
			it["a"] = int(d2["a"])
			lo = mini(lo, int(d2["a"]))
			hi = maxi(hi, int(d2["a"]))
		if d2.has("b"):
			it["b"] = int(d2["b"])
			lo = mini(lo, int(d2["b"]))
			hi = maxi(hi, int(d2["b"]))
		_people.append(it)
	_vmin = lo if lo < (1 << 30) else 0
	_vmax = hi if hi > -(1 << 30) else 1
	# era bands: consecutive episodes with the same Vietnamese era name
	var last := ""
	for e in _eps:
		var key := Loc.pick((e["ep"] as Dictionary).get("era", ""), "vi")
		if key != last:
			last = key
			_bands.append({"name": (e["ep"] as Dictionary).get("era", ""), "a": null, "b": _vmax})
		if not e["legend"]:
			var band: Dictionary = _bands.back()
			band["a"] = e["a"] if band["a"] == null else mini(int(band["a"]), int(e["a"]))
	for i in _bands.size():
		if _bands[i]["a"] == null:
			_bands[i]["a"] = _vmin
		if i > 0:
			_bands[i - 1]["b"] = _bands[i]["a"]
	# stops for the previous / next mark buttons
	var seen := {LEG: true}
	_stops = [LEG]
	for e in _eps:
		if not e["legend"] and not seen.has(e["a"]):
			seen[e["a"]] = true
			_stops.append(e["a"])
	for it in _people:
		for k in ["a", "b"]:
			if it[k] != null and not seen.has(it[k]):
				seen[it[k]] = true
				_stops.append(it[k])
	_stops.sort()


func _start_year() -> int:
	if args.has("year"):
		return clampi(int(args["year"]), _vmin, _vmax)
	if _last >= LEG:
		return _last
	for e in _eps:
		var ep: Dictionary = e["ep"]
		if Data.is_unlocked(ep) and not Save.episode_done(ep["id"]):
			return LEG if e["legend"] else int(e["a"])
	return LEG if _eps.is_empty() or _eps[0]["legend"] else int(_eps[0]["a"])


func _state(ep: Dictionary) -> int:
	if Save.episode_done(ep["id"]):
		return 2
	return 1 if Data.is_unlocked(ep) else 0


# ---------------------------------------------------------------- moving

func _set_year(y: int) -> void:
	if y != LEG:
		y = clampi(y, _vmin, _vmax)
		if y == 0:
			y = 1
	if _track == null:
		return
	if y == _y and _sig != "":
		return
	_y = y
	_last = y
	_track.set_year(y)
	_pill.text = fmt_year(y)
	var band := _band_at(y)
	_era_l.text = "%s: %s" % [Loc.t("yl_era"), Loc.pick(band.get("name", ""))] if not band.is_empty() else ""
	_btn_prev.disabled = y == LEG
	_btn_back.disabled = y == LEG
	_btn_next.disabled = _stops.is_empty() or y >= int(_stops.back())
	_btn_fwd.disabled = y >= _vmax
	if not _refresh_queued:
		_refresh_queued = true
		_refresh_info.call_deferred()


func _toggle_zoom() -> void:
	_track.set_zoom(not _track.zoomed)
	_btn_zoom.text = Loc.t("yl_zoom_out") if _track.zoomed else Loc.t("yl_zoom_in")
	UI.selected(_btn_zoom, _track.zoomed)


func _nudge(d: int) -> void:
	if _y == LEG:
		if d > 0:
			_set_year(_vmin)
		return
	var n := _y + d
	if n < _vmin:
		_set_year(LEG)
	else:
		_set_year(n if n != 0 else (1 if d > 0 else -1))


func _jump_stop(dir: int) -> void:
	if dir > 0:
		for s: int in _stops:
			if s > _y:
				_set_year(s)
				return
	else:
		for i in range(_stops.size() - 1, -1, -1):
			if int(_stops[i]) < _y:
				_set_year(int(_stops[i]))
				return


func _band_at(y: int) -> Dictionary:
	if _bands.is_empty():
		return {}
	if y == LEG:
		return _bands[0]
	for b: Dictionary in _bands:
		if y >= int(b["a"]) and y < int(b["b"]):
			return b
	return _bands.back()


# ---------------------------------------------------------------- information

func _dist(e: Dictionary) -> int:
	if _y == LEG:
		return 0 if e["legend"] else 1 << 20
	if e["legend"]:
		return 1 << 20
	if _y >= int(e["a"]) and _y <= int(e["b"]):
		return 0
	return mini(absi(_y - int(e["a"])), absi(_y - int(e["b"])))


func _refresh_info() -> void:
	_refresh_queued = false
	for e in _eps:
		e["state"] = _state(e["ep"])
	_track.refresh_states()
	# nearest episodes
	var list: Array = _eps.duplicate()
	list.sort_custom(func(x, y): return _dist(x) < _dist(y) if _dist(x) != _dist(y) else str(x["id"]) < str(y["id"]))
	var near_eps: Array = list.slice(0, NEAR_EPS)
	# people
	var alive: Array = []
	var near: Array = []
	if _y != LEG:
		for it in _people:
			if it["a"] != null and it["b"] != null:
				if _y >= int(it["a"]) and _y <= int(it["b"]):
					alive.append(it)
			else:
				var pt: int = int(it["a"]) if it["a"] != null else int(it["b"])
				if absi(_y - pt) <= NEAR_YEARS:
					near.append(it)
	var sig := str(_y) + "|" + ",".join(near_eps.map(func(e): return str(e["id"]) + str(e["state"]))) \
		+ "|" + ",".join(alive.map(func(i): return i["id"])) + "|" + ",".join(near.map(func(i): return i["id"])) \
		+ "|" + Loc.lang + str(Loc.bilingual)
	if sig == _sig:
		return
	_sig = sig
	for c in _col_eps.get_children():
		_col_eps.remove_child(c)
		c.queue_free()
	for c in _col_people.get_children():
		_col_people.remove_child(c)
		c.queue_free()
	_col_eps.add_child(UI.heading(Loc.t("yl_nearest"), UI.T_H3))
	for i in near_eps.size():
		_col_eps.add_child(_ep_card(near_eps[i], i == 0))
	_col_people.add_child(UI.heading(Loc.t("yl_alive"), UI.T_H3))
	if _y == LEG:
		_col_people.add_child(UI.well(UI.label(Loc.t("yl_legend_ep"), 20, UI.INDIGO)))
	elif alive.is_empty():
		_col_people.add_child(UI.label(Loc.t("yl_alive_none"), UI.T_CAPTION, UI.INK_SOFT))
	for it in alive:
		_col_people.add_child(_person_card(it, false))
	if _y != LEG:
		_col_people.add_child(UI.heading(Loc.t("yl_near"), UI.T_BODY))
		if near.is_empty():
			_col_people.add_child(UI.label(Loc.t("yl_near_none"), UI.T_CAPTION, UI.INK_SOFT))
		for it in near:
			_col_people.add_child(_person_card(it, true))


func _card_box(open: bool) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	UI.card(v, "" if open else "locked")
	# the caller adds the card to its column through v.get_parent()
	return v


## The episode's print in a thin ink frame; a locked one stays dark.
func _picture(ep: Dictionary, open: bool) -> Control:
	var pic := HUB.art_frame(Vector2(141, 94), [str((ep.get("art", {}) as Dictionary).get("card", "title")), HUB.WHOLE])
	HUB.load_art(pic)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not open:
		pic.modulate = Color(0.5, 0.5, 0.52)
	return pic


## `lead`: the nearest episode, which carries the one red button of the screen.
func _ep_card(e: Dictionary, lead: bool) -> Control:
	var ep: Dictionary = e["ep"]
	var state: int = e["state"]
	var open := state != 0
	var v := _card_box(open)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	top.add_child(_picture(ep, open))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tv)
	tv.add_child(UI.heading(Loc.pick(ep.get("title", "")), UI.T_BODY, UI.INK))
	var yt := Loc.pick(ep.get("year", ""))
	tv.add_child(UI.label(yt, 18, UI.INDIGO))
	var d := _dist(e)
	var rel := ""
	if _y != LEG and not e["legend"]:
		if d == 0:
			rel = Loc.t("yl_inside")
		else:
			rel = (Loc.t("yl_gap_approx") if e["approx"] else Loc.t("yl_gap")) % str(d)
	var line := HFlowContainer.new()  # one line, so the buttons below stay in sight
	line.add_theme_constant_override("h_separation", 20)
	line.add_child(UI.label(Loc.t(["yl_locked", "yl_open", "yl_done"][state]), UI.T_CAPTION, _track.state_color(state), HORIZONTAL_ALIGNMENT_LEFT, false))
	if rel != "":
		line.add_child(UI.label(rel, UI.T_CAPTION, UI.RED if d == 0 else UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false))
	tv.add_child(line)
	if not (_y == LEG and e["legend"]):  # there the right column says it, and the card ends above the fold
		tv.add_child(UI.label(Loc.t("yl_legend_ep") if e["legend"] else Loc.t("yl_range_note") % fmt_range(int(e["a"]), int(e["b"]), e["approx"]), UI.T_CAPTION, UI.INK_SOFT))
	var cards: Array = ep.get("codex", [])
	var have := cards.filter(func(c): return Save.has_codex(c["id"])).size()
	var row := VBoxContainer.new()  # beside the words, so the way in is in sight without scrolling
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(row)
	var b1 := UI.button(Loc.t("yl_see_ep"), func(): Fx.goto("story", {"episode": ep["id"], "beats": "intro", "then": "watch"}), Vector2(200, 56))
	if lead:
		UI.primary(b1)
	b1.disabled = not open
	row.add_child(b1)
	var b2 := UI.button(Loc.t("yl_see_cards") % [have, cards.size()], func(): Fx.goto("codex", {"back": "yearline", "episode": ep["id"]}), Vector2(200, 56))
	b2.disabled = not open
	row.add_child(b2)
	if not open:
		v.add_child(UI.label(Loc.t("locked_hint"), UI.T_CAPTION, UI.INK_SOFT))
	# figures of this episode (some have no years in the source, so they are listed, not placed)
	var names: Array = []
	for it in _people:
		if str((it["p"] as Dictionary).get("episode", "")) == str(ep["id"]):
			names.append(Loc.pick((it["p"] as Dictionary)["name"]))
	if not names.is_empty():
		v.add_child(UI.label(Loc.t("yl_in_ep") + ": " + ", ".join(names), UI.T_CAPTION, UI.INK_SOFT))
	return v.get_parent()


func _person_card(it: Dictionary, single: bool) -> Control:
	var p: Dictionary = it["p"]
	var ep := Data.episode(str(p.get("episode", "")))
	var open := not ep.is_empty() and Data.is_unlocked(ep)
	var v := _card_box(open)
	v.add_child(UI.heading(Loc.pick(p["name"]), UI.T_BODY, UI.INK))
	var years: Variant = p.get("years")
	var yt := Loc.pick(years)
	v.add_child(UI.label(yt, 18, UI.INDIGO))
	if it["approx"]:
		v.add_child(UI.label(Loc.t("yl_uncertain"), UI.T_CAPTION, UI.INK_SOFT))
	v.add_child(UI.rich(Loc.both(p.get("event", "")), UI.T_CAPTION))
	var card_id := str((p.get("line", {}) as Dictionary).get("card", ""))
	var b := UI.button(Loc.t("yl_see_card"), func(): Fx.goto("codex", {"back": "yearline", "episode": str(p.get("episode", "")), "card": card_id}), Vector2(200, 60))
	b.disabled = not open
	v.add_child(b)
	if not open:
		v.add_child(UI.label(Loc.t("yl_locked") + ". " + Loc.t("locked_hint"), UI.T_CAPTION, UI.INK_SOFT))
	return v.get_parent()


# ---------------------------------------------------------------- track

class Track extends Control:
	## The scrubber. Draws era bands, episode marks, figures' lives and the handle; takes mouse, touch,
	## keyboard (← → Home End) and gamepad (d-pad) input. "Zoomed" shows a window of ZOOM_SPAN years.
	signal picked(y: int)
	signal nudged(d: int)
	signal homed(end: bool)

	const LEG := -100000
	const LEG_MIN := 100.0
	const PAD_R := 26.0
	const HANDLE_W := 34.0
	const ZOOM_SPAN := 240
	const STEP_KEY := 10
	const BAND_H := 26.0
	const MARK_R := 12.0
	const MARK_DROP := 22.0   # second row of episode marks, used where they crowd
	const LANE_H := 13.0
	const GRIP := Vector2(34, 22)
	const STRIPE := 8.0
	const CLEAR := Color(0, 0, 0, 0)

	# Shapes around (0, 0), drawn through draw_set_transform: _draw builds nothing.
	static var _diamond := PackedVector2Array([Vector2(0, -14), Vector2(14, 0), Vector2(0, 14), Vector2(-14, 0)])
	static var _diamond_line := PackedVector2Array([Vector2(0, -14), Vector2(14, 0), Vector2(0, 14), Vector2(-14, 0), Vector2(0, -14)])
	static var _tick_line := PackedVector2Array([Vector2(-6, 0), Vector2(-2, 5), Vector2(6.5, -5)])
	static var _born_tri := PackedVector2Array([Vector2(0, -7), Vector2(7, 6), Vector2(-7, 6)])
	static var _born_line := PackedVector2Array([Vector2(0, -7), Vector2(7, 6), Vector2(-7, 6), Vector2(0, -7)])
	static var _chev_l := PackedVector2Array([Vector2(-5, -6), Vector2(-11, 0), Vector2(-5, 6)])
	static var _chev_r := PackedVector2Array([Vector2(5, -6), Vector2(11, 0), Vector2(5, 6)])

	var eps: Array
	var people: Array
	var bands: Array
	var vmin: int
	var vmax: int
	var cur := LEG
	var zoomed := false
	var va := 0               # first visible year
	var vb := 0               # last visible year
	var fmt: Callable
	var _drag := false
	var _labels: Array = []   # name plates: {text, x, w, row, lead, now}; the full view has one, for the current era
	var _rows := 1
	var _now := 0             # index of the band under the handle
	var _leg_w := LEG_MIN     # legend zone, wide enough for its caption
	# filled by _relayout / setup so that _draw only paints
	var _band_r: Array[Rect2] = []
	var _stripes := PackedVector2Array()
	var _dashes := PackedVector2Array()
	var _minor := PackedFloat32Array()
	var _ticks: Array = []    # {x, text, tx}
	var _legend_text := ""
	var _strong: Font
	var _paper_sb: StyleBox
	var _rim_sb: StyleBox
	var _plate_sb: StyleBox
	var _plate_now_sb: StyleBox
	var _grip_sb: StyleBox
	var _halo_sb: StyleBox
	var _ring_sb: StyleBox
	var _lanes: Array = []
	var _drops := PackedFloat32Array()   # per episode: 0 or MARK_DROP
	var _lane_n := 1
	var _fs := 16
	var _pfs := 18            # name plates

	func setup(e: Array, p: Array, b: Array, lo: int, hi: int, f: Callable) -> void:
		eps = e
		people = p
		bands = b
		vmin = lo
		vmax = hi
		va = lo
		vb = hi
		fmt = f
		_strong = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		_paper_sb = UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_M, 2, 0)
		_rim_sb = UI.box(CLEAR, UI.INK, UI.R_M, 2, 0)
		_plate_sb = UI.box(UI.PAPER, UI.INK_SOFT, UI.R_S, 2, 0)
		_plate_now_sb = UI.box(UI.INDIGO, UI.INK, UI.R_S, 2, 0)
		_grip_sb = UI.box(UI.RED, UI.INK, 6, 2, 0)
		_halo_sb = UI.box(CLEAR, UI.INK, UI.R_M, 7, 0)
		_ring_sb = UI.box(CLEAR, UI.GOLD, UI.R_M, 4, 0)
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		custom_minimum_size = Vector2(300, 220)
		resized.connect(_relayout)
		_relayout()

	func set_year(y: int) -> void:
		cur = y
		var was := _now
		_now = _band_index(y)
		var moved := zoomed and _fit_window(false)
		if _now != was and not moved:
			_relayout()  # the name plate and the solid band move on
		queue_redraw()

	func set_zoom(z: bool) -> void:
		zoomed = z
		_fit_window(true)
		_relayout()

	func refresh_states() -> void:
		queue_redraw()

	## Full view shows every year; zoomed view keeps the handle inside a window (with a margin).
	## Returns true when the window moved (and was laid out again).
	func _fit_window(centre: bool) -> bool:
		var old := va
		if not zoomed:
			va = vmin
			vb = vmax
		else:
			var m := int(ZOOM_SPAN * 0.12)
			var a := va
			if cur == LEG:
				a = vmin
			elif centre:
				a = cur - ZOOM_SPAN / 2
			elif cur < va + m:
				a = cur - m
			elif cur > va + ZOOM_SPAN - m:
				a = cur + m - ZOOM_SPAN
			va = clampi(a, vmin, maxi(vmin, vmax - ZOOM_SPAN))
			vb = va + ZOOM_SPAN
		if va != old:
			_relayout()
			return true
		return false

	## Same rule as the screen's _band_at.
	func _band_index(y: int) -> int:
		if y == LEG:
			return 0
		for i in bands.size():
			if y >= int(bands[i]["a"]) and y < int(bands[i]["b"]):
				return i
		return maxi(0, bands.size() - 1)

	# --- geometry
	func _zone() -> bool:
		return va <= vmin

	func _l() -> float:
		return _leg_w + 14.0 if _zone() else 14.0

	func x_of(y: int) -> float:
		if y == LEG:
			return _leg_w * 0.5
		var l := _l()
		var w := maxf(10.0, size.x - l - PAD_R)
		return l + (float(y - va) / float(maxi(1, vb - va))) * w

	func year_at(x: float) -> int:
		var l := _l()
		if _zone() and x < l - 14.0:
			return LEG
		var w := maxf(10.0, size.x - l - PAD_R)
		return clampi(va + roundi((x - l) / w * float(vb - va)), vmin, vmax)

	func _font() -> Font:
		return get_theme_default_font()

	func _tw(t: String, s: int, f: Font = null) -> float:
		return (f if f != null else _font()).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x

	func _band_x(i: int) -> Vector2:
		var a := 0.0 if (i == 0 and _zone()) else x_of(int(bands[i]["a"]))
		var b := x_of(int(bands[i]["b"])) + (PAD_R - 6.0 if i == bands.size() - 1 else 0.0)
		return Vector2(a, b)

	func _relayout() -> void:
		if size.x < 50.0:
			return
		_fs = UI.fs(UI.T_MICRO)
		_pfs = UI.fs(UI.T_CAPTION)
		_legend_text = Loc.t("yl_legend_zone")
		_leg_w = maxf(LEG_MIN, _tw(_legend_text, _fs) + 20.0)
		_rows = 2 if zoomed else 1  # fixed per view: the track never changes height while the handle moves
		_layout_bands()
		_labels.clear()
		_add_label(_now)  # the current era always gets its plate
		if zoomed:
			for i in bands.size():
				if i != _now:
					_add_label(i)
		_layout_marks()
		_layout_lanes()
		_layout_ticks()
		var want := _axis_y() + 9.0 + float(_fs) + 12.0
		if absf(custom_minimum_size.y - want) > 1.0:
			custom_minimum_size.y = want
		queue_redraw()

	func _layout_bands() -> void:
		_band_r.clear()
		_stripes.clear()
		_dashes.clear()
		var bt := _top_of_band()
		for i in bands.size():
			var bx := _band_x(i)
			var x0 := maxf(bx.x, 0.0)
			var x1 := minf(bx.y, size.x)
			_band_r.append(Rect2(x0, bt, maxf(0.0, x1 - x0), BAND_H))
			if i % 2 == 1 and i != _now:  # odd bands are striped as well: never told apart by colour alone
				var sx := x0 + 5.0
				while sx < x1 - 2.0:
					_stripes.append(Vector2(sx, bt))
					_stripes.append(Vector2(sx, bt + BAND_H))
					sx += STRIPE
		if _zone():
			var zx := 2.0
			while zx < _leg_w:
				_dashes.append(Vector2(zx, bt + BAND_H))
				_dashes.append(Vector2(minf(zx + 6.0, _leg_w), bt + BAND_H))
				zx += 12.0

	## One name plate above its band, in the first row with room; a name that fits in no row is left out.
	func _add_label(i: int) -> void:
		if i >= _band_r.size() or _band_r[i].size.x < 4.0:
			return
		var text := Loc.pick(bands[i]["name"])
		var w := _tw(text, _pfs, _strong) + 20.0
		var mid := _band_r[i].get_center().x
		var lx := clampf(mid - w * 0.5, 10.0, maxf(10.0, size.x - w - 10.0))
		for row in _rows:
			var free := true
			for p: Dictionary in _labels:
				if p["row"] == row and lx < p["x"] + p["w"] + 6.0 and lx + w + 6.0 > p["x"]:
					free = false
			if free:
				_labels.append({"text": text, "x": lx, "w": w, "row": row, "lead": mid, "now": i == _now})
				return

	## A mark that would cover its neighbour goes to the second row (or to the row with more room).
	func _layout_marks() -> void:
		_drops.clear()
		var last: Array[float] = [-1000.0, -1000.0]
		for e: Dictionary in eps:
			var x := _leg_w * 0.5 if e["legend"] else x_of(int(e["a"]))
			var k := 0 if x - last[0] >= MARK_R * 2.0 + 2.0 or last[0] <= last[1] else 1
			last[k] = x
			_drops.append(k * MARK_DROP)

	## Lanes for the figures' lives.
	func _layout_lanes() -> void:
		_lanes.clear()
		var ends: Array = []
		for it: Dictionary in people:
			var xa := x_of(int(it["a"])) if it["a"] != null else x_of(int(it["b"]))
			var xb := x_of(int(it["b"])) if it["b"] != null else x_of(int(it["a"]))
			var lane := 0
			while lane < ends.size() and float(ends[lane]) > xa - 12.0:
				lane += 1
			if lane >= ends.size():
				ends.append(0.0)
			ends[lane] = xb + 12.0
			_lanes.append(lane)
		_lane_n = maxi(1, ends.size())

	func _layout_ticks() -> void:
		_minor.clear()
		_ticks.clear()
		var minor := 10 if zoomed else 100
		var major := 50 if zoomed else 500
		var years: Array[int] = []
		if not zoomed:
			years.append(-200)
		if va <= 1 and vb >= 1:
			years.append(1)
		var t := (va / minor) * minor
		while t <= vb:
			if t >= va and t != 0:
				if t % major == 0:
					years.append(t)
				else:
					_minor.append(x_of(t))
			t += minor
		years.sort()
		var free_x := 10.0 + _tw(_legend_text, _fs) + 8.0 if _zone() else 4.0  # the zone's caption stands on the same line
		for y in years:
			if y < vmin or y > vmax:
				continue
			var x := x_of(y)
			var text := (Loc.t("yl_bce") % str(-y)) if y < 0 else str(y)
			var w := _tw(text, _fs)
			var tx := clampf(x - w * 0.5, 4.0, maxf(4.0, size.x - w - 10.0))
			if tx < free_x and free_x - tx <= 16.0:
				tx = free_x  # a nudge keeps the first number
			if tx < free_x:
				text = ""  # the mark stays, its number would run into the last one
			else:
				free_x = tx + w + 6.0
			_ticks.append({"x": x, "text": text, "tx": tx})

	func _row_h() -> float:
		return float(_pfs) + 12.0

	## Plates, then a strip for the grip tab, then the bands.
	func _top_of_band() -> float:
		return 10.0 + _rows * _row_h() + GRIP.y + 10.0

	func _marks_y() -> float:
		return _top_of_band() + BAND_H + 8.0 + MARK_R

	func _lives_y() -> float:
		return _marks_y() + MARK_DROP + MARK_R + 6.0

	func _axis_y() -> float:
		return _lives_y() + _lane_n * LANE_H + 4.0

	# --- input
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_drag = (e as InputEventMouseButton).pressed
			if _drag:
				grab_focus()
				picked.emit(year_at((e as InputEventMouseButton).position.x))
			accept_event()
		elif e is InputEventMouseMotion and _drag:
			picked.emit(year_at((e as InputEventMouseMotion).position.x))
			accept_event()
		elif e.is_action_pressed("ui_left", true):
			nudged.emit(-STEP_KEY)
			accept_event()
		elif e.is_action_pressed("ui_right", true):
			nudged.emit(STEP_KEY)
			accept_event()
		elif e.is_action_pressed("ui_home"):
			homed.emit(false)
			accept_event()
		elif e.is_action_pressed("ui_end"):
			homed.emit(true)
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()

	# --- drawing (paints what _relayout prepared; runs on input only)
	func _draw() -> void:
		if size.x < 50.0:
			return
		var all := Rect2(Vector2.ZERO, size)
		draw_style_box(_paper_sb, all)
		var ay := _axis_y()
		_draw_bands()
		_draw_episodes()
		_draw_lives()
		_draw_axis(ay)
		draw_style_box(_rim_sb, all)
		_draw_handle(ay)
		if has_focus():
			draw_style_box(_halo_sb, all)
			draw_style_box(_ring_sb, all)

	func _draw_bands() -> void:
		var bt := _top_of_band()
		var bb := bt + BAND_H
		for i in _band_r.size():
			if _band_r[i].size.x > 0.0:
				draw_rect(_band_r[i], UI.INDIGO if i == _now else (UI.WASH_INDIGO if i % 2 == 0 else UI.GOLD_LIGHT))
		if not _stripes.is_empty():
			draw_multiline(_stripes, UI.PAPER_SHADE, 2.0)
		for i in _band_r.size():
			var r := _band_r[i]
			if r.size.x > 0.0 and r.position.x > 0.0:
				draw_line(Vector2(r.position.x, bt - 3.0), Vector2(r.position.x, bb + 3.0), UI.INK, 2.0)
		var right: float = _band_r.back().end.x if not _band_r.is_empty() else size.x
		draw_line(Vector2(0, bt), Vector2(right, bt), UI.INK, 2.0)
		if _zone():  # legend: an unsure, dashed edge
			draw_multiline(_dashes, UI.INK, 2.0)
			draw_line(Vector2(_leg_w + 4.0, bb), Vector2(right, bb), UI.INK, 2.0)
		else:
			draw_line(Vector2(0, bb), Vector2(right, bb), UI.INK, 2.0)
		draw_line(Vector2(right, bt - 3.0), Vector2(right, bb + 3.0), UI.INK, 2.0)
		# leader lines first, then the plates over them
		var rh := _row_h()
		for l: Dictionary in _labels:
			var ly := 10.0 + (float(_rows) - 1.0 - float(l["row"])) * rh
			draw_line(Vector2(l["lead"], ly + rh - 6.0), Vector2(l["lead"], bt), UI.INDIGO if l["now"] else UI.INK_SOFT, 2.0)
		for l: Dictionary in _labels:
			var ly := 10.0 + (float(_rows) - 1.0 - float(l["row"])) * rh
			var h := rh - 4.0
			draw_style_box(_plate_now_sb if l["now"] else _plate_sb, Rect2(l["x"], ly, l["w"], h))
			var base := ly + (h + _strong.get_ascent(_pfs) - _strong.get_descent(_pfs)) * 0.5
			draw_string(_strong, Vector2(l["x"] + 10.0, base), l["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, _pfs, UI.PAPER_LIGHT if l["now"] else UI.INK)

	func _draw_episodes() -> void:
		var ey := _marks_y()
		for i in eps.size():
			var e: Dictionary = eps[i]
			if e["legend"]:
				continue
			var xa := x_of(int(e["a"]))
			var xb := x_of(int(e["b"]))
			if xb - xa > 2.0:
				var y := ey + _drops[i]
				draw_line(Vector2(xa, y), Vector2(xb, y), state_color(int(e["state"])), 6.0)
		for i in eps.size():
			var e: Dictionary = eps[i]
			if e["legend"] and not _zone():
				continue
			_mark(Vector2(_leg_w * 0.5 if e["legend"] else x_of(int(e["a"])), ey + _drops[i]), int(e["state"]), bool(e["legend"]))
		draw_set_transform(Vector2.ZERO)

	## Bar = both years known, triangle = birth only, cross = death only; open ends = uncertain.
	func _draw_lives() -> void:
		var top := _lives_y()
		for i in people.size():
			var it: Dictionary = people[i]
			var y := top + float(_lanes[i]) * LANE_H + 6.0
			var open: bool = it["approx"]
			if it["a"] != null and it["b"] != null:
				var xa := x_of(int(it["a"]))
				var xb := x_of(int(it["b"]))
				draw_line(Vector2(xa, y), Vector2(xb, y), UI.INK, 5.0)
				_end_cap(Vector2(xa, y), open)
				_end_cap(Vector2(xb, y), open)
			elif it["a"] != null:
				_born(Vector2(x_of(int(it["a"])), y), open)
			else:
				_died(Vector2(x_of(int(it["b"])), y), open)

	func _draw_axis(ay: float) -> void:
		draw_line(Vector2(maxf(x_of(maxi(va, vmin)), 0.0), ay), Vector2(minf(x_of(mini(vb, vmax)), size.x), ay), UI.INK, 2.0)
		for x in _minor:
			draw_line(Vector2(x, ay), Vector2(x, ay + 5.0), UI.INK_SOFT, 2.0)
		var font := _font()
		if _zone():  # below the handle's window, which would strike the word through
			draw_string(font, Vector2(10.0, ay + 10.0 + float(_fs)), _legend_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, UI.INK)
		for t: Dictionary in _ticks:
			draw_line(Vector2(t["x"], ay), Vector2(t["x"], ay + 9.0), UI.INK, 2.0)
			if t["text"] != "":
				draw_string(font, Vector2(t["tx"], ay + 10.0 + float(_fs)), t["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, UI.INK_SOFT)

	## A wide see-through window (easy to hit) hanging from a red grip tab: "drag me".
	func _draw_handle(ay: float) -> void:
		var hx := x_of(cur)
		var top := _top_of_band() - 6.0
		var bottom := ay + 5.0
		var hr := Rect2(hx - HANDLE_W * 0.5, top, HANDLE_W, bottom - top)
		draw_rect(hr, Color(UI.RED, 0.16))
		draw_rect(hr, UI.RED, false, 3.0)
		draw_line(Vector2(hx, top), Vector2(hx, bottom), UI.PAPER_LIGHT, 6.0)  # keeps the red line clear of the indigo band
		draw_line(Vector2(hx, top), Vector2(hx, bottom), UI.RED, 3.0)
		draw_style_box(_grip_sb, Rect2(hx - GRIP.x * 0.5, top - GRIP.y + 2.0, GRIP.x, GRIP.y))
		draw_set_transform(Vector2(hx, top - GRIP.y * 0.5 + 2.0))
		draw_polyline(_chev_l, UI.PAPER_LIGHT, 3.0)
		draw_polyline(_chev_r, UI.PAPER_LIGHT, 3.0)
		draw_set_transform(Vector2.ZERO)

	func state_color(state: int) -> Color:
		return UI.RED if state == 2 else (UI.INDIGO if state == 1 else UI.INK_SOFT)

	## done = red seal with a tick; open = ring with a dot; locked = a small blank disc (many crowd together). Legend = diamond.
	## Moves the draw origin to `c`; the caller puts it back.
	func _mark(c: Vector2, state: int, legend: bool, k := 1.0) -> void:
		var col := state_color(state)
		draw_set_transform(c, 0.0, Vector2(k, k))
		if legend:
			draw_colored_polygon(_diamond, col if state == 2 else UI.PAPER_LIGHT)
			draw_polyline(_diamond_line, col, 3.0)
		else:
			draw_circle(Vector2.ZERO, (MARK_R if state != 0 else 8.0) + 1.5, UI.PAPER_LIGHT)  # paper rim: crowded marks stay apart
			if state == 2:
				draw_circle(Vector2.ZERO, MARK_R, col)
			elif state == 1:
				draw_arc(Vector2.ZERO, MARK_R - 2.0, 0.0, TAU, 24, col, 4.0)
			else:
				draw_circle(Vector2.ZERO, 8.0, UI.PAPER_SHADE)
				draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 20, col, 2.5)
		match state:
			2:
				draw_polyline(_tick_line, UI.PAPER_LIGHT, 3.0)
			1:
				draw_circle(Vector2.ZERO, 4.5, col)
			_:
				if legend:
					draw_line(Vector2(-5, 5), Vector2(5, -5), col, 2.5)

	func _end_cap(c: Vector2, open: bool) -> void:
		if open:
			draw_circle(c, 5.5, UI.PAPER_LIGHT)
			draw_arc(c, 5.0, 0.0, TAU, 16, UI.INK, 2.0)
		else:
			draw_line(c + Vector2(0, -6), c + Vector2(0, 6), UI.INK, 3.0)

	func _born(c: Vector2, open: bool) -> void:
		draw_set_transform(c)
		if open:
			draw_polyline(_born_line, UI.INK, 2.0)
		else:
			draw_colored_polygon(_born_tri, UI.INK)
		draw_set_transform(Vector2.ZERO)

	func _died(c: Vector2, open: bool) -> void:
		draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), UI.INK, 3.0)
		draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), UI.INK, 3.0)
		if open:
			draw_arc(c, 9.0, 0.0, TAU, 16, UI.INK, 2.0)


## One sign of the key, painted by the track's own code. `glyph` is the sign that stands for it in the text.
class KeyMark extends Track:
	const GLYPHS := "✓◉✘◆▬▲✕"
	var glyph := ""

	func _draw() -> void:
		var c := size * 0.5
		match glyph:
			"✓":
				_mark(c, 2, false, 0.8)
			"◉":
				_mark(c, 1, false, 0.8)
			"✘":
				_mark(c, 0, false)
			"◆":
				_mark(c, 2, true, 0.7)
			"▬":
				draw_line(c - Vector2(9, 0), c + Vector2(9, 0), UI.INK, 5.0)
				_end_cap(c - Vector2(9, 0), false)
				_end_cap(c + Vector2(9, 0), false)
			"▲":
				_born(c, false)
			"✕":
				_died(c, false)
