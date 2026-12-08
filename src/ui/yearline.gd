extends Control
## "Du hành thời gian": a year scrubber from the earliest to the latest episode.
## Args: back (scene to return to, default "menu"), year (int, optional start year).
## Years come only from the repo: the year text of each episode and src/data/people.json
## (numbers transcribed into src/data/ui/yearline.json, key "yl_data"). Uncertain years carry "~".
## Episode 1 is legend and has no year, so it lives in its own "legend" zone at the left of the track.

const DATA_FILE := "res://src/data/ui/yearline.json"
const PEOPLE_FILE := "res://src/data/people.json"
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
	content.add_theme_constant_override("separation", 8)
	# year pill + era
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	content.add_child(head)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.RED, 14, 4, 8))
	head.add_child(pp)
	_pill = UI.label("", 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
	_pill.custom_minimum_size = Vector2(300, 0)
	pp.add_child(_pill)
	_era_l = UI.label("", 26, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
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
	_btn_prev = UI.button(Loc.t("yl_prev_mark"), _jump_stop.bind(-1), Vector2(150, 64))
	_btn_back = UI.button(Loc.t("yl_back10"), _nudge.bind(-STEP), Vector2(150, 64))
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	_btn_next = UI.button(Loc.t("yl_next_mark"), _jump_stop.bind(1), Vector2(150, 64))
	_btn_fwd = UI.button(Loc.t("yl_fwd10"), _nudge.bind(STEP), Vector2(150, 64))
	for b: Button in [_btn_prev, _btn_back, _btn_next, _btn_fwd]:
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
	var kp := PanelContainer.new()
	kp.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.9), Color(UI.INK, 0.3), 8, 2, 6))
	kp.add_child(UI.label(Loc.t("yl_key"), 15, UI.INK))
	content.add_child(kp)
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
	_col_eps = _column(cols)
	_col_people = _column(cols)
	_set_year(_start_year())
	_track.grab_focus()


func _column(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.0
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
	_col_eps.add_child(UI.label(Loc.t("yl_nearest"), 24, UI.RED))
	for e in near_eps:
		_col_eps.add_child(_ep_card(e))
	_col_people.add_child(UI.label(Loc.t("yl_alive"), 24, UI.RED))
	if _y == LEG:
		_col_people.add_child(UI.label(Loc.t("yl_legend_ep"), 20, UI.INDIGO))
	elif alive.is_empty():
		_col_people.add_child(UI.label(Loc.t("yl_alive_none"), 18, Color(UI.INK, 0.8)))
	for it in alive:
		_col_people.add_child(_person_card(it, false))
	if _y != LEG:
		_col_people.add_child(UI.label(Loc.t("yl_near"), 22, UI.RED))
		if near.is_empty():
			_col_people.add_child(UI.label(Loc.t("yl_near_none"), 18, Color(UI.INK, 0.8)))
		for it in near:
			_col_people.add_child(_person_card(it, true))


func _card_box() -> VBoxContainer:
	var pn := PanelContainer.new()
	pn.add_theme_stylebox_override("panel", UI.box(UI.PAPER, Color(UI.INK, 0.5), 12, 3, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pn.add_child(v)
	# the caller adds `pn` to the right column through v.get_parent()
	return v


func _ep_card(e: Dictionary) -> Control:
	var ep: Dictionary = e["ep"]
	var state: int = e["state"]
	var v := _card_box()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var pic := UI.tex_rect(str((ep.get("art", {}) as Dictionary).get("card", "title")))
	pic.custom_minimum_size = Vector2(120, 72)
	if state == 0:
		pic.modulate = Color(0.35, 0.35, 0.4)
	top.add_child(pic)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tv)
	tv.add_child(UI.label(Loc.pick(ep.get("title", "")), 22, UI.INK))
	var yt := Loc.pick(ep.get("year", ""))
	if e["legend"]:
		tv.add_child(UI.label(yt, 18, UI.INDIGO))
		tv.add_child(UI.label(Loc.t("yl_legend_ep"), 16, Color(UI.INK, 0.8)))
	else:
		tv.add_child(UI.label(yt, 18, UI.INDIGO))
		tv.add_child(UI.label(Loc.t("yl_range_note") % fmt_range(int(e["a"]), int(e["b"]), e["approx"]), 16, Color(UI.INK, 0.8)))
	var d := _dist(e)
	var rel := ""
	if _y != LEG and not e["legend"]:
		if d == 0:
			rel = Loc.t("yl_inside")
		else:
			rel = (Loc.t("yl_gap_approx") if e["approx"] else Loc.t("yl_gap")) % str(d)
	if rel != "":
		v.add_child(UI.label(rel, 18, UI.RED))
	v.add_child(UI.label(Loc.t(["yl_locked", "yl_open", "yl_done"][state]), 18, UI.GREEN if state == 2 else (UI.INK if state == 1 else Color(UI.INK, 0.8))))
	var cards: Array = ep.get("codex", [])
	var have := cards.filter(func(c): return Save.has_codex(c["id"])).size()
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	v.add_child(row)
	var open := state != 0
	var b1 := UI.primary(UI.button(Loc.t("yl_see_ep"), func(): Fx.goto("story", {"episode": ep["id"], "beats": "intro", "then": "watch"}), Vector2(200, 60)))
	b1.disabled = not open
	row.add_child(b1)
	var b2 := UI.button(Loc.t("yl_see_cards") % [have, cards.size()], func(): Fx.goto("codex", {"back": "yearline", "episode": ep["id"]}), Vector2(200, 60))
	b2.disabled = not open
	row.add_child(b2)
	if not open:
		v.add_child(UI.label(Loc.t("locked_hint"), 17, Color(UI.INK, 0.85)))
	# figures of this episode (some have no years in the source, so they are listed, not placed)
	var names: Array = []
	for it in _people:
		if str((it["p"] as Dictionary).get("episode", "")) == str(ep["id"]):
			names.append(Loc.pick((it["p"] as Dictionary)["name"]))
	if not names.is_empty():
		v.add_child(UI.label(Loc.t("yl_in_ep") + ": " + ", ".join(names), 16, Color(UI.INK, 0.85)))
	return v.get_parent()


func _person_card(it: Dictionary, single: bool) -> Control:
	var p: Dictionary = it["p"]
	var v := _card_box()
	v.add_child(UI.label(Loc.pick(p["name"]), 22, UI.INK))
	var years: Variant = p.get("years")
	var yt := Loc.pick(years)
	v.add_child(UI.label(yt, 18, UI.INDIGO))
	if it["approx"]:
		v.add_child(UI.label(Loc.t("yl_uncertain"), 16, Color(UI.INK, 0.8)))
	v.add_child(UI.rich(Loc.both(p.get("event", "")), 17))
	var ep := Data.episode(str(p.get("episode", "")))
	var open := not ep.is_empty() and Data.is_unlocked(ep)
	var card_id := str((p.get("line", {}) as Dictionary).get("card", ""))
	var b := UI.button(Loc.t("yl_see_card"), func(): Fx.goto("codex", {"back": "yearline", "episode": str(p.get("episode", "")), "card": card_id}), Vector2(200, 60))
	b.disabled = not open
	v.add_child(b)
	if not open:
		v.add_child(UI.label(Loc.t("yl_locked") + ". " + Loc.t("locked_hint"), 16, Color(UI.INK, 0.85)))
	return v.get_parent()


# ---------------------------------------------------------------- track

class Track extends Control:
	## The scrubber. Draws era bands, episode marks, figures' lives and the handle; takes mouse, touch,
	## keyboard (← → Home End) and gamepad (d-pad) input. "Zoomed" shows a window of ZOOM_SPAN years.
	signal picked(y: int)
	signal nudged(d: int)
	signal homed(end: bool)

	const LEG := -100000
	const LEG_W := 100.0
	const PAD_R := 26.0
	const HANDLE_W := 34.0
	const ZOOM_SPAN := 240
	const STEP_KEY := 10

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
	var _labels: Array = []   # {text, x, w, row, lead}
	var _rows := 1
	var _lanes: Array = []
	var _lane_n := 1
	var _fs := 15

	func setup(e: Array, p: Array, b: Array, lo: int, hi: int, f: Callable) -> void:
		eps = e
		people = p
		bands = b
		vmin = lo
		vmax = hi
		va = lo
		vb = hi
		fmt = f
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		custom_minimum_size = Vector2(300, 220)
		resized.connect(_relayout)
		_relayout()

	func set_year(y: int) -> void:
		cur = y
		if zoomed:
			_fit_window(false)
		queue_redraw()

	func set_zoom(z: bool) -> void:
		zoomed = z
		_fit_window(true)
		_relayout()

	func refresh_states() -> void:
		queue_redraw()

	## Full view shows every year; zoomed view keeps the handle inside a window (with a margin).
	func _fit_window(centre: bool) -> void:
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

	# --- geometry
	func _zone() -> bool:
		return va <= vmin

	func _l() -> float:
		return LEG_W + 14.0 if _zone() else 14.0

	func x_of(y: int) -> float:
		if y == LEG:
			return LEG_W * 0.5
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

	func _tw(t: String, s: int) -> float:
		return _font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x

	func _band_x(i: int) -> Vector2:
		var a := 0.0 if (i == 0 and _zone()) else x_of(int(bands[i]["a"]))
		var b := x_of(int(bands[i]["b"])) + (PAD_R - 6.0 if i == bands.size() - 1 else 0.0)
		return Vector2(a, b)

	func _relayout() -> void:
		if size.x < 50.0:
			return
		_fs = UI.fs(15)
		# era labels in staggered rows (row 0 is next to the band); leader lines are drawn under the label plates
		_labels.clear()
		for i in bands.size():
			var bx := _band_x(i)
			var x0 := maxf(bx.x, 0.0)
			var x1 := minf(bx.y, size.x)
			if x1 - x0 < 4.0:
				continue
			var text := Loc.pick(bands[i]["name"])
			var w := _tw(text, _fs) + 10.0
			var mid := (x0 + x1) * 0.5
			var lx := clampf(mid - w * 0.5, 2.0, maxf(2.0, size.x - w - 2.0))
			var row := 0
			while row < 7:
				var ok := true
				for p: Dictionary in _labels:
					if p["row"] == row and lx < p["x"] + p["w"] + 4.0 and lx + w + 4.0 > p["x"]:
						ok = false
				if ok:
					break
				row += 1
			_labels.append({"text": text, "x": lx, "w": w, "row": row, "lead": mid})
		_rows = 1
		for l: Dictionary in _labels:
			_rows = maxi(_rows, int(l["row"]) + 1)
		# lanes for the figures' lives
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
		var want := _top_of_band() + 26.0 + 6.0 + 30.0 + 6.0 + _lane_n * 13.0 + 8.0 + float(_fs) + 10.0
		if absf(custom_minimum_size.y - want) > 1.0:
			custom_minimum_size.y = want
		queue_redraw()

	func _row_h() -> float:
		return float(_fs) + 6.0

	func _top_of_band() -> float:
		return 4.0 + _rows * _row_h() + 8.0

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

	# --- drawing
	func _draw() -> void:
		if size.x < 50.0:
			return
		var font := _font()
		var ink := UI.INK
		var plate := Color(UI.PAPER, 0.92)
		draw_style_box(UI.box(plate, Color(ink, 0.55), 12, 3, 0), Rect2(Vector2.ZERO, size))
		var rh := _row_h()
		var bt := _top_of_band()
		var bh := 26.0
		# era bands: alternate tone, odd ones also striped (not colour-only)
		for i in bands.size():
			var bx := _band_x(i)
			var r := Rect2(bx.x, bt, maxf(2.0, bx.y - bx.x), bh)
			draw_rect(r, Color(UI.INDIGO, 0.22) if i % 2 == 0 else Color(UI.GOLD, 0.30))
			if i % 2 == 1:
				var sx := maxf(r.position.x, 0.0) + 3.0
				while sx < minf(r.end.x, size.x):
					draw_line(Vector2(sx, r.position.y), Vector2(sx, r.end.y), Color(ink, 0.25), 1.0)
					sx += 6.0
			draw_line(Vector2(r.position.x, bt - 3.0), Vector2(r.position.x, bt + bh + 3.0), ink, 2.0)
		if _zone():
			var zx := 0.0
			while zx < LEG_W + 4.0:
				draw_line(Vector2(zx, bt + bh), Vector2(minf(zx + 6.0, LEG_W + 4.0), bt + bh), Color(ink, 0.7), 2.0)
				zx += 12.0
		# era labels: leader lines first, then plates with the text
		for l: Dictionary in _labels:
			var ly := 4.0 + (float(_rows) - 1.0 - float(l["row"])) * rh
			draw_line(Vector2(l["lead"], ly + rh - 2.0), Vector2(l["lead"], bt), Color(ink, 0.55), 1.0)
		for l: Dictionary in _labels:
			var ly2 := 4.0 + (float(_rows) - 1.0 - float(l["row"])) * rh
			draw_rect(Rect2(l["x"], ly2, l["w"], rh - 1.0), plate)
			draw_string(font, Vector2(l["x"] + 5.0, ly2 + float(_fs) + 1.0), str(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, ink)
		# episode marks
		var ey := bt + bh + 6.0 + 15.0
		if _zone():
			draw_string(font, Vector2(4.0, ey + 15.0 + float(_fs) - 2.0), Loc.t("yl_legend_zone"), HORIZONTAL_ALIGNMENT_LEFT, LEG_W, _fs - 1, Color(ink, 0.85))
		for e: Dictionary in eps:
			if e["legend"]:
				continue
			var xa := x_of(int(e["a"]))
			var xb := x_of(int(e["b"]))
			if xb - xa > 2.0:
				draw_line(Vector2(xa, ey), Vector2(xb, ey), Color(_state_color(int(e["state"])), 0.55), 6.0)
		for e: Dictionary in eps:
			if e["legend"] and not _zone():
				continue
			_mark(Vector2(LEG_W * 0.5 if e["legend"] else x_of(int(e["a"])), ey), int(e["state"]), bool(e["legend"]))
		# lives of figures: bar = both years known, triangle = birth only, cross = death only; open ends = uncertain
		var ly0 := ey + 15.0 + 8.0
		for i in people.size():
			var it: Dictionary = people[i]
			var y := ly0 + float(_lanes[i]) * 13.0 + 6.0
			var open: bool = it["approx"]
			if it["a"] != null and it["b"] != null:
				var xa2 := x_of(int(it["a"]))
				var xb2 := x_of(int(it["b"]))
				draw_line(Vector2(xa2, y), Vector2(xb2, y), ink, 5.0)
				_end_cap(Vector2(xa2, y), open)
				_end_cap(Vector2(xb2, y), open)
			elif it["a"] != null:
				_born(Vector2(x_of(int(it["a"])), y), open)
			else:
				_died(Vector2(x_of(int(it["b"])), y), open)
		# axis and ticks
		var ay := ly0 + _lane_n * 13.0 + 4.0
		draw_line(Vector2(maxf(x_of(maxi(va, vmin)), 0.0), ay), Vector2(minf(x_of(mini(vb, vmax)), size.x), ay), ink, 2.0)
		var minor := 10 if zoomed else 100
		var major := 50 if zoomed else 500
		var t := (va / minor) * minor
		while t <= vb:
			if t >= va and t != 0 and t % major != 0:
				draw_line(Vector2(x_of(t), ay), Vector2(x_of(t), ay + 4.0), Color(ink, 0.6), 1.0)
			t += minor
		var majors: Array = []
		t = (va / major) * major
		while t <= vb:
			if t >= va and t != 0:
				majors.append(t)
			t += major
		if not zoomed:
			majors.append(-200)
		if va <= 1 and vb >= 1:
			majors.append(1)
		for tv: int in majors:
			if tv < vmin or tv > vmax:
				continue
			var tx := x_of(tv)
			draw_line(Vector2(tx, ay), Vector2(tx, ay + 8.0), ink, 2.0)
			var label := (Loc.t("yl_bce") % str(-tv)) if tv < 0 else str(tv)
			var wv := _tw(label, _fs - 1)
			draw_string(font, Vector2(clampf(tx - wv * 0.5, 2.0, size.x - wv - 2.0), ay + 9.0 + float(_fs)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs - 1, Color(ink, 0.85))
		# handle: a wide translucent window (easy to hit) with a centre line and chevrons
		var hx := x_of(cur)
		var top := bt - 6.0
		var hr := Rect2(hx - HANDLE_W * 0.5, top, HANDLE_W, ay + 6.0 - top)
		draw_rect(hr, Color(UI.RED, 0.16))
		draw_rect(hr, UI.RED, false, 3.0)
		draw_line(Vector2(hx, top), Vector2(hx, hr.end.y), UI.RED, 3.0)
		var my := (top + hr.end.y) * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(hx - 5, my), Vector2(hx - 12, my - 7), Vector2(hx - 12, my + 7)]), UI.RED)
		draw_colored_polygon(PackedVector2Array([Vector2(hx + 5, my), Vector2(hx + 12, my - 7), Vector2(hx + 12, my + 7)]), UI.RED)
		if has_focus():
			draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3, 3)), UI.INDIGO, false, 4.0)

	func _state_color(state: int) -> Color:
		return UI.GREEN if state == 2 else (UI.RED if state == 1 else Color(UI.INK, 0.6))

	## done = green disc with a tick; open = ring with a dot; locked = dashed ring with a slash. Legend = diamond.
	func _mark(c: Vector2, state: int, legend: bool) -> void:
		var r := 10.0
		var col := _state_color(state)
		var paper := Color(UI.PAPER)
		if legend:
			var pts := PackedVector2Array([c + Vector2(0, -r - 3), c + Vector2(r + 3, 0), c + Vector2(0, r + 3), c + Vector2(-r - 3, 0)])
			draw_colored_polygon(pts, col if state == 2 else paper)
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, col, 3.0)
			if state == 2:
				_tick(c)
			elif state == 1:
				draw_circle(c, 3.5, col)
			else:
				draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), col, 2.5)
			return
		match state:
			2:
				draw_circle(c, r, col)
				_tick(c)
			1:
				draw_circle(c, r, paper)
				draw_arc(c, r - 1.5, 0.0, TAU, 24, col, 3.5)
				draw_circle(c, 3.5, col)
			_:
				draw_circle(c, r, paper)
				for k in 4:
					draw_arc(c, r - 1.5, k * TAU / 4.0, k * TAU / 4.0 + 1.1, 8, col, 3.0)
				draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), col, 2.5)

	func _tick(c: Vector2) -> void:
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5.5, -4)]), Color.WHITE, 3.0)

	func _end_cap(c: Vector2, open: bool) -> void:
		if open:
			draw_circle(c, 5.5, Color(UI.PAPER))
			draw_arc(c, 5.0, 0.0, TAU, 16, UI.INK, 2.0)
		else:
			draw_line(c + Vector2(0, -6), c + Vector2(0, 6), UI.INK, 3.0)

	func _born(c: Vector2, open: bool) -> void:
		var pts := PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 6), c + Vector2(-7, 6)])
		if open:
			var cl := pts.duplicate()
			cl.append(pts[0])
			draw_polyline(cl, UI.INK, 2.0)
		else:
			draw_colored_polygon(pts, UI.INK)

	func _died(c: Vector2, open: bool) -> void:
		draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), UI.INK, 3.0)
		draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), UI.INK, 3.0)
		if open:
			draw_arc(c, 9.0, 0.0, TAU, 16, UI.INK, 1.5)
