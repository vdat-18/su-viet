extends Control
## Nhat ky hoc tap: a month calendar where every day with some learning gets a seal (Dong Ho woodblock
## style, drawn in code), a gentle weekly goal card and a kind word. Nothing here blames or ranks:
## a day without a stamp is just a day, and the goals restart every Monday.
## Args: back (scene to return to, default "menu"). Data: core/journal.gd. Strings: src/data/ui/journal.json.
## Shapes carry the meaning (every kind of activity has its own picture; today has a thick outline;
## goal progress is filled vs hollow dots plus numbers), never colour alone.

const Journal := preload("res://src/core/journal.gd")
const SRS := preload("res://src/core/srs.gd")
const STRINGS := "res://src/data/ui/journal.json"
const SEAL := Color("b8321f")
const SEAL_ALT := Color("2b3a67")
const CARD := Color("fbf1da")

var args: Dictionary = {}
var _today := 0
var _year := 2000
var _month := 1
var _sel := 0
var _cal: VBoxContainer
var _side: VBoxContainer


## Loc merges src/data/ui/*.json itself; this is only for callers that run before it, and is harmless twice.
static func ensure_strings() -> void:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


func _ready() -> void:
	ensure_strings()
	Sfx.music("story")
	Journal.sync()
	_today = SRS.day_number()
	_sel = int(args.get("select", _today))
	var ymd := Journal.ymd(int(args.get("month_day", _sel)))
	_year = int(ymd["year"])
	_month = int(ymd["month"])
	var content := UI.page(self, Loc.t("jn_title"), str(args.get("back", "menu")))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	_cal = VBoxContainer.new()
	_cal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cal.add_theme_constant_override("separation", 6)
	row.add_child(_cal)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(400, 0)
	_side.add_theme_constant_override("separation", 10)
	row.add_child(_side)
	_render()


func _render() -> void:
	for box: Control in [_cal, _side]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var entries := Journal.entries()
	_build_calendar(entries)
	_build_side(entries)


# ---- calendar ------------------------------------------------------------------------------------

func _build_calendar(entries: Dictionary) -> void:
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	_cal.add_child(nav)
	nav.add_child(UI.button(Loc.t("jn_prev"), _step.bind(-1), Vector2(170, 48)))
	var title := UI.label(Loc.t("jn_month_fmt") % [Loc.t("jn_mon_%d" % _month), _year], 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(title)
	var now := Journal.ymd(_today)
	var here := _year == int(now["year"]) and _month == int(now["month"])
	var home := UI.button(Loc.t("jn_this_month"), _go_today, Vector2(140, 48))
	home.disabled = here
	nav.add_child(home)
	nav.add_child(UI.button(Loc.t("jn_next"), _step.bind(1), Vector2(150, 48)))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_cal.add_child(grid)
	for i in 7:
		var h := UI.label(Loc.t("jn_wd_%d" % (i + 1)), 18, UI.INK if i < 5 else UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(h)
	var first := Journal.day_of(_year, _month, 1)
	var lead := Journal.weekday(first)
	var n := Journal.days_in_month(_year, _month)
	var cells := int(ceil(float(lead + n) / 7.0)) * 7
	for i in cells:
		var d := i - lead + 1
		if d < 1 or d > n:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 56)
			grid.add_child(gap)
		else:
			grid.add_child(_cell(first + d - 1, d, entries))
	var kind := "jn_mot_done_%d" if entries.has(_today) else "jn_mot_idle_%d"
	var mot := UI.label(Loc.t(kind % (posmod(_today, 4) + 1)), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_cal.add_child(UI.panel(mot))


func _cell(day: int, num: int, entries: Dictionary) -> Button:
	var future := day > _today
	var is_today := day == _today
	var has: bool = entries.has(day)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 56)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.disabled = future
	var bg := Color(UI.PAPER_DARK, 0.9) if day == _sel else (CARD if not future else Color(UI.PAPER_DARK, 0.3))
	# today: a thick double outline (shape, not colour); other days: a thin one
	var face := UI.box(bg, UI.INK if not future else Color(UI.INK, 0.3), 6, 5 if is_today else 2, 4)
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, face)
	var lab := UI.label(str(num), 18, UI.INK if not future else Color(UI.INK, 0.5), HORIZONTAL_ALIGNMENT_LEFT, false)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.position = Vector2(8, 3)
	b.add_child(lab)
	var stamp := Control.new()
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(stamp)
	b.add_child(stamp)
	if has:
		var e: Dictionary = entries[day]
		stamp.draw.connect(func():
			draw_stamp(stamp, Vector2(stamp.size.x * 0.62, stamp.size.y * 0.5), minf(stamp.size.y * 0.42, 24.0), e, day))
	if is_today:
		# a small ribbon marker so "today" also reads without colour or outline width
		stamp.draw.connect(func():
			stamp.draw_colored_polygon(PackedVector2Array([Vector2(stamp.size.x - 14, 4), Vector2(stamp.size.x - 4, 4), Vector2(stamp.size.x - 4, 16)]), UI.INK))
	b.pressed.connect(_select.bind(day))
	return b


func _select(day: int) -> void:
	Sfx.play("click")
	_sel = day
	_render()


func _step(by: int) -> void:
	var m := Journal.shift_month(_year, _month, by)
	_year = int(m[0])
	_month = int(m[1])
	_render()


func _go_today() -> void:
	var now := Journal.ymd(_today)
	_year = int(now["year"])
	_month = int(now["month"])
	_sel = _today
	_render()


# ---- the seal ------------------------------------------------------------------------------------

## The stamp of a day: a seal ring (printed twice, a hair apart, like a woodblock off its register),
## the picture of the day's first kind in the middle and a dot for every further kind below.
static func draw_stamp(c: CanvasItem, p: Vector2, r: float, e: Dictionary, day: int) -> void:
	var kinds := Journal.kinds_of(e)
	if kinds.is_empty():
		return
	var jit := Vector2(float(posmod(day * 7, 5) - 2) * 0.5, float(posmod(day * 3, 5) - 2) * 0.5)
	c.draw_arc(p + Vector2(1.6, 1.2), r, 0.0, TAU, 32, Color(SEAL_ALT, 0.35), 2.0, true)
	c.draw_arc(p + jit, r, 0.0, TAU, 32, SEAL, 3.0, true)
	c.draw_arc(p + jit, r - 4.5, 0.0, TAU, 32, Color(SEAL, 0.55), 1.2, true)
	draw_glyph(c, str(kinds[0]), p + jit - Vector2(0, 1), r * 0.5, SEAL)
	for i in mini(kinds.size() - 1, 4):
		var x := (float(i) - float(mini(kinds.size() - 1, 4) - 1) * 0.5) * 7.0
		c.draw_circle(p + jit + Vector2(x, r * 0.62), 2.2, SEAL_ALT)


## One simple picture per kind of activity (all fit a circle of radius r around p).
static func draw_glyph(c: CanvasItem, kind: String, p: Vector2, r: float, col: Color) -> void:
	var w := maxf(2.0, r * 0.22)
	match kind:
		"daily":  # a sun
			c.draw_circle(p, r * 0.45, col)
			for i in 8:
				var a := Vector2.from_angle(i * TAU / 8.0)
				c.draw_line(p + a * r * 0.7, p + a * r * 1.0, col, w * 0.8)
		"battle":  # crossed blades
			c.draw_line(p + Vector2(-r, -r), p + Vector2(r, r), col, w)
			c.draw_line(p + Vector2(r, -r), p + Vector2(-r, r), col, w)
		"ep":  # a star
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(p + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * (r * 1.05 if k % 2 == 0 else r * 0.45))
			c.draw_colored_polygon(pts, col)
		"review":  # a loop with an arrowhead
			c.draw_arc(p, r * 0.8, 0.5, TAU - 0.9, 20, col, w, true)
			var tip := p + Vector2.from_angle(0.5) * r * 0.8
			c.draw_colored_polygon(PackedVector2Array([tip + Vector2(r * 0.55, -r * 0.05), tip + Vector2(-r * 0.3, -r * 0.5), tip + Vector2(-r * 0.3, r * 0.4)]), col)
		"duel":  # two rings that touch
			c.draw_arc(p + Vector2(-r * 0.45, 0), r * 0.55, 0.0, TAU, 16, col, w, true)
			c.draw_arc(p + Vector2(r * 0.45, 0), r * 0.55, 0.0, TAU, 16, col, w, true)
		"card":  # a little card
			c.draw_rect(Rect2(p + Vector2(-r * 0.65, -r * 0.85), Vector2(r * 1.3, r * 1.7)), col, false, w)
			c.draw_line(p + Vector2(-r * 0.3, -r * 0.25), p + Vector2(r * 0.3, -r * 0.25), col, w * 0.7)
			c.draw_line(p + Vector2(-r * 0.3, r * 0.2), p + Vector2(r * 0.3, r * 0.2), col, w * 0.7)
		_:  # quiz: a tick
			c.draw_polyline(PackedVector2Array([p + Vector2(-r * 0.8, 0), p + Vector2(-r * 0.2, r * 0.6), p + Vector2(r * 0.85, -r * 0.7)]), col, w, true)


# ---- right column --------------------------------------------------------------------------------

func _build_side(entries: Dictionary) -> void:
	var s := Journal.streak(_today)
	var total := entries.size()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.add_child(UI.label(Loc.t("jn_streak") % s if s > 0 else Loc.t("jn_streak_none"), 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("jn_total") % total if total > 0 else Loc.t("jn_total_none"), 18, UI.INK))
	_side.add_child(UI.panel(vb))
	_side.add_child(_goal_card())
	_side.add_child(_day_card(entries))


func _goal_card() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(UI.label(Loc.t("jn_week_title"), 26, UI.RED))
	var goals := Journal.week_goals(_today)
	var done_n := 0
	var any := 0
	for g: Dictionary in goals:
		done_n += 1 if g["done"] else 0
		any += int(g["have"])
		vb.add_child(_goal_row(g))
	var msg := "jn_week_all" if done_n == goals.size() else ("jn_week_some" if any > 0 else "jn_week_none")
	vb.add_child(UI.label(Loc.t(msg), 18, UI.GREEN if done_n == goals.size() else UI.INK))
	vb.add_child(UI.label(Loc.t("jn_week_note"), 15, Color(UI.INK, 0.7)))
	var p := UI.panel(vb)
	return p


func _goal_row(g: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var name_l := UI.label(Loc.t("jn_goal_" + str(g["id"])) % int(g["goal"]), 19, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	var txt := Loc.t("jn_goal_done") if g["done"] else "%d/%d" % [g["have"], g["goal"]]
	top.add_child(UI.label(txt, 18, UI.GREEN if g["done"] else UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false))
	# one dot per step: filled when reached, hollow when still to come; a tick instead when all are done
	var dots := Control.new()
	dots.custom_minimum_size = Vector2(0, 22)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(func():
		for i in int(g["goal"]):
			var c := Vector2(11.0 + i * 28.0, 11.0)
			if i < int(g["have"]):
				dots.draw_circle(c, 9.0, SEAL)
			else:
				dots.draw_arc(c, 8.0, 0.0, TAU, 20, Color(UI.INK, 0.6), 2.0, true)
		if g["done"]:
			var x := 11.0 + int(g["goal"]) * 28.0 + 4.0
			dots.draw_polyline(PackedVector2Array([Vector2(x, 12), Vector2(x + 7, 19), Vector2(x + 20, 3)]), UI.GREEN, 3.5, true))
	v.add_child(dots)
	return v


func _day_card(entries: Dictionary) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var ymd := Journal.ymd(_sel)
	vb.add_child(UI.label(Loc.t("jn_day_fmt") % [ymd["day"], ymd["month"], ymd["year"]], 22, UI.RED))
	if _sel > _today:
		vb.add_child(UI.label(Loc.t("jn_day_future"), 18, UI.INK))
	elif not entries.has(_sel):
		vb.add_child(UI.label(Loc.t("jn_day_none_today") if _sel == _today else Loc.t("jn_day_none"), 18, UI.INK))
	else:
		var e: Dictionary = entries[_sel]
		for k in Journal.kinds_of(e):
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			var g := Control.new()
			g.custom_minimum_size = Vector2(28, 28)
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.draw.connect(func(): draw_glyph(g, str(k), Vector2(14, 14), 10.0, SEAL))
			h.add_child(g)
			var n := int(e[k])
			var t := Loc.t("jn_k_" + str(k))
			h.add_child(UI.label(t if n <= 1 else "%s  x%d" % [t, n], 19, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
			vb.add_child(h)
	if _sel == _today and not (entries.get(_today, {}) as Dictionary).has("daily"):
		vb.add_child(UI.button(Loc.t("jn_go_daily"), func(): Fx.goto("daily", {"back": "journal"}), Vector2(0, 46)))
	# a day with every kind of stamp is taller than the space left: scroll inside the card
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(vb)
	var p := UI.panel(sc)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 110)
	return p
