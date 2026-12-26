extends Control
## "Canh nuoc Bach Dang" (watch the tide): a timing game. At low tide plant stakes in the river; at high tide
## the enemy ships advance over the hidden stakes; when the water falls, ships standing on stakes run aground.
## Home = mode (easy / normal) + 5 levels. Play = one drawn board (_draw, redrawn at 10 Hz when the logic ticks)
## and a side column with the goal, Pause / Play again / Quit. After a game: stars, score, best and the "You just learned"
## facts. Header, home card and result card: game_shell.gd.
## Logic: src/core/tide_logic.gd. Data: src/data/tide_game.json (AI draft, needs a teacher's review).
## Save keys: tide_stars {"n_l1": 0-3, "e_l1": ...}, tide_best {same keys: score}, tide_easy (bool).
## Keys: arrows move the cursor, Enter / Space plant, P pauses, R restarts.
## Args: back (scene to return to, default "explore"), level (int: start that level), easy (bool).

const Shell := preload("res://src/ui/game_shell.gd")
const TG := preload("res://src/core/tide_logic.gd")
const TICK := 0.1

const C_BED := Color("e2c792")
const C_BED_DARK := Color("b8925a")
const C_BANK := Color("6f9d4a")
const C_WATER := Color("3a78bd")
const C_STAKE := Color("4a2b14")
const C_IRON := Color("9aa3ab")
const C_HULL := UI.RED_DEEP
const C_SAIL := UI.PAPER_LIGHT

## The drawn, tappable board. Emits cell_tapped(lane, col).
class Board extends Control:
	signal cell_tapped(lane: int, col: int)
	var s: Dictionary = {}
	var cursor := Vector2i(0, 3)   # (lane, col)
	var paused := false
	var msg := ""
	var _curve := PackedVector2Array()
	var _curve_key := ""
	static var _plate: StyleBoxFlat

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(280, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func strip_h() -> float:
		return 34.0

	func cell_at(p: Vector2) -> Vector2i:
		if s.is_empty():
			return Vector2i(-1, -1)
		var top := strip_h() + 4.0
		if p.y < top:
			return Vector2i(-1, -1)
		var lanes := int(s["lanes"])
		var ch := (size.y - top) / lanes
		var lane := int((p.y - top) / ch)
		var col := int(p.x / (size.x / TG.W))
		if lane < 0 or lane >= lanes or col < 0 or col >= TG.W:
			return Vector2i(-1, -1)
		return Vector2i(lane, col)

	func _gui_input(e: InputEvent) -> void:
		if s.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var c := cell_at(e.position)
			if c.x >= 0:
				cursor = c
				queue_redraw()
				cell_tapped.emit(c.x, c.y)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var lanes := int(s["lanes"])
			var nl := cursor.x
			var nc := cursor.y
			if e.is_action("ui_left"):
				nc -= 1
			elif e.is_action("ui_right"):
				nc += 1
			elif e.is_action("ui_up"):
				nl -= 1
			elif e.is_action("ui_down"):
				nl += 1
			elif e.is_action("ui_accept"):
				cell_tapped.emit(cursor.x, cursor.y)
				accept_event()
				return
			else:
				return
			if nl >= 0 and nl < lanes and nc >= 1 and nc < TG.W:
				cursor = Vector2i(nl, nc)
				queue_redraw()
				accept_event()   # at an edge the key is left alone so focus can leave the board

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	# ---- drawing ----------------------------------------------------------------------------------

	func _hull(x: float, yb: float, u: float, big: bool) -> PackedVector2Array:
		var hw := 0.5 * u if big else 0.38 * u
		return PackedVector2Array([Vector2(x - hw, yb - 0.2 * u), Vector2(x + hw, yb - 0.2 * u), Vector2(x + hw * 0.7, yb), Vector2(x - hw * 0.7, yb)])

	func _draw_boat(x: float, yb: float, u: float, b: Dictionary, outline_only: bool) -> void:
		var big := bool(b["big"])
		var hull := _hull(x, yb, u, big)
		var line_col := Color(0.15, 0.05, 0.03, 0.55 if outline_only else 1.0)
		if outline_only:
			var pl := hull.duplicate()
			pl.append(hull[0])
			draw_polyline(pl, line_col, 2.0)
			draw_line(Vector2(x, yb - 0.2 * u), Vector2(x, yb - 0.75 * u), line_col, 2.0)
			return
		draw_colored_polygon(hull, C_HULL)
		var pl2 := hull.duplicate()
		pl2.append(hull[0])
		draw_polyline(pl2, line_col, 2.0)
		var masts: PackedFloat32Array = PackedFloat32Array([-0.18 * u, 0.2 * u]) if big else PackedFloat32Array([0.0])
		for mx in masts:
			draw_line(Vector2(x + mx, yb - 0.2 * u), Vector2(x + mx, yb - 0.78 * u), line_col, 2.0)
			var sail := PackedVector2Array([Vector2(x + mx, yb - 0.76 * u), Vector2(x + mx, yb - 0.26 * u), Vector2(x + mx - 0.3 * u, yb - 0.26 * u)])
			draw_colored_polygon(sail, C_SAIL)
			draw_polyline(PackedVector2Array([sail[0], sail[1], sail[2], sail[0]]), line_col, 1.5)
		# stakes needed: small triangles on the hull
		var need := 2 if big else 1
		for k in need:
			var cx := x + (k - (need - 1) * 0.5) * 0.2 * u
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 0.07 * u, yb - 0.04 * u), Vector2(cx + 0.07 * u, yb - 0.04 * u), Vector2(cx, yb - 0.17 * u)]), Color.WHITE)
		# arrows = cells per tide
		var m := int(b["m"])
		var hw := 0.5 * u if big else 0.38 * u
		for k in m:
			var ax := x - hw - 0.12 * u - k * 0.11 * u
			draw_polyline(PackedVector2Array([Vector2(ax + 0.06 * u, yb - 0.3 * u), Vector2(ax, yb - 0.2 * u), Vector2(ax + 0.06 * u, yb - 0.1 * u)]), Color(0.15, 0.05, 0.03), 2.5)

	func _stake(x: float, y_base: float, h: float, w: float) -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.5, y_base), Vector2(x + w * 0.5, y_base), Vector2(x, y_base - h)]), C_STAKE)
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.18, y_base - h * 0.78), Vector2(x + w * 0.18, y_base - h * 0.78), Vector2(x, y_base - h)]), C_IRON)

	func _stake_outline(x: float, y_base: float, h: float, w: float) -> void:
		draw_polyline(PackedVector2Array([Vector2(x - w * 0.5, y_base), Vector2(x, y_base - h), Vector2(x + w * 0.5, y_base)]), Color(0.1, 0.1, 0.2, 0.6), 1.5)

	func _build_curve(w: float, h: float) -> void:
		var low := int(s["low"])
		var p := int(s["P"])
		_curve = PackedVector2Array()
		for i in p:
			var lv := TG.level_at(low, i)
			_curve.append(Vector2(w * (i + 0.5) / p, h - 3.0 - (h - 8.0) * (lv - 1) / 9.0))
		_curve_key = "%d_%d_%d" % [low, int(w), int(h)]

	func _draw() -> void:
		if s.is_empty():
			return
		var w := size.x
		var h := size.y
		var sh := strip_h()
		var lanes := int(s["lanes"])
		var top := sh + 4.0
		var cw := w / TG.W
		var ch := (h - top) / lanes
		var u := minf(cw * 0.95, ch * 1.05)
		var level := int(s["level"])
		# --- tide strip: the whole cycle as a curve, hatched where stakes can be planted, blue where ships move
		draw_rect(Rect2(0, 0, w, sh), UI.PAPER_LIGHT)
		var key := "%d_%d_%d" % [int(s["low"]), int(w), int(sh)]
		if key != _curve_key:
			_build_curve(w, sh)
		var y_plant := sh - 3.0 - (sh - 8.0) * 3.0 / 9.0   # level 4
		var y_flow := sh - 3.0 - (sh - 8.0) * 5.0 / 9.0    # level 6
		draw_rect(Rect2(0, y_plant, w, sh - y_plant), UI.WASH_JADE)
		draw_rect(Rect2(0, 0, w, y_flow), Color("bcd3ea"))
		var hatch := PackedVector2Array()
		var x := 0.0
		while x < w:
			hatch.append(Vector2(x, sh))
			hatch.append(Vector2(x + (sh - y_plant), y_plant))
			x += 10.0
		draw_multiline(hatch, Color(UI.GREEN, 0.55), 1.0)
		draw_polyline(_curve, UI.INDIGO, 3.0)
		var mx := w * (float(int(s["t"]) % int(s["P"])) + 0.5) / int(s["P"])
		var my := sh - 3.0 - (sh - 8.0) * (level - 1) / 9.0
		draw_line(Vector2(mx, 0), Vector2(mx, sh), UI.RED, 2.0)
		draw_circle(Vector2(mx, my), 8.0, UI.INK)
		draw_circle(Vector2(mx, my), 6.0, UI.GOLD)
		draw_rect(Rect2(0, 0, w, sh), UI.INK, false, 2.0)
		# --- lanes
		var frac := 0.3 + 0.07 * level
		var plant_now := level <= TG.PLANT_MAX and int(s["hand"]) > 0 and int(s["cd"]) == 0 and not bool(s["finished"])
		var plus := PackedVector2Array()
		var stakes: Array = s["stakes"]
		var phase := 0.0 if UI.ACCESS.reduce_motion() else float(int(s["t"]) % 63) * 0.2   # 63 ticks = two whole waves
		for lane in lanes:
			var y0 := top + lane * ch
			draw_rect(Rect2(cw, y0, w - cw, ch), C_BED if lane % 2 == 0 else C_BED.darkened(0.05))
			draw_rect(Rect2(cw, y0 + ch * 0.86, w - cw, ch * 0.14), C_BED_DARK)
			# stakes (under the water)
			for col in range(1, TG.W):
				var n := int(stakes[lane * TG.W + col])
				if n > 0:
					var cx := (col + 0.5) * cw
					for k in n:
						var sx := cx + (k - (n - 1) * 0.5) * 0.26 * cw
						_stake(sx, y0 + ch * 0.93, ch * 0.55, minf(cw * 0.22, 16.0))
				elif plant_now:
					var cxp := (col + 0.5) * cw
					var cyp := y0 + ch * 0.62
					plus.append(Vector2(cxp - 6, cyp))
					plus.append(Vector2(cxp + 6, cyp))
					plus.append(Vector2(cxp, cyp - 6))
					plus.append(Vector2(cxp, cyp + 6))
			# water: its surface follows the tide
			var wy := y0 + ch * (1.0 - frac)
			draw_rect(Rect2(cw, wy, w - cw, y0 + ch - wy), Color(C_WATER, 0.6 + 0.02 * level))
			var crest := PackedVector2Array()
			var swell := PackedVector2Array()
			for k in TG.W * 4 - 3:
				var px := cw + k * cw * 0.25
				crest.append(Vector2(px, wy + sin(k * 1.1 + phase + lane) * 2.0))
				if k % 4 != 3 and k < TG.W * 4 - 4:
					swell.append(Vector2(px, wy + ch * 0.17 + sin(k * 1.1 - phase + lane) * 2.0))
					swell.append(Vector2(px + cw * 0.25, wy + ch * 0.17 + sin((k + 1) * 1.1 - phase + lane) * 2.0))
			draw_polyline(crest, UI.INDIGO, 4.0)
			draw_polyline(crest, Color.WHITE, 2.0)
			draw_multiline(swell, Color(1, 1, 1, 0.35), 1.5)
			if level >= TG.SAFE:
				for col in range(1, TG.W):
					var n2 := int(stakes[lane * TG.W + col])
					for k in n2:
						_stake_outline((col + 0.5) * cw + (k - (n2 - 1) * 0.5) * 0.26 * cw, y0 + ch * 0.93, ch * 0.55, minf(cw * 0.22, 16.0))
			draw_line(Vector2(cw, y0), Vector2(w, y0), Color(UI.INK, 0.6), 1.5)
		if plus.size() > 0:
			draw_multiline(plus, UI.PAPER_LIGHT, 5.0)
			draw_multiline(plus, UI.GREEN_DEEP, 2.5)
		# --- our bank (column 0) with a flag in every lane
		draw_rect(Rect2(0, top, cw, h - top), C_BANK)
		draw_rect(Rect2(cw * 0.88, top, cw * 0.12, h - top), C_BANK.darkened(0.25))
		for lane in lanes:
			var y0 := top + lane * ch
			var pole := cw * 0.3
			draw_line(Vector2(pole, y0 + ch * 0.88), Vector2(pole, y0 + ch * 0.12), UI.INK, 4.0)
			var cloth := PackedVector2Array([Vector2(pole, y0 + ch * 0.16), Vector2(cw * 0.82, y0 + ch * 0.32), Vector2(pole, y0 + ch * 0.5)])
			draw_colored_polygon(cloth, UI.RED)
			cloth.append(cloth[0])
			draw_polyline(cloth, UI.INK, 2.0)
			draw_circle(Vector2(lerpf(pole, cw * 0.82, 0.32), y0 + ch * 0.325), minf(cw, ch) * 0.07, UI.GOLD)
		draw_line(Vector2(cw, top), Vector2(cw, h), UI.INK, 3.0)
		# --- ships (and, if asked, the faint ship where each one will stop)
		var resting := level < TG.SAFE
		var ghost_on := bool(s["ghost"]) and resting
		var counts: Dictionary = {}
		for b: Dictionary in s["boats"]:
			var lane := int(b["lane"])
			var col := int(b["col"])
			var y0 := top + lane * ch
			var surface := y0 + ch * (1.0 - frac)
			var yb := minf(surface + ch * 0.2, y0 + ch * 0.9)
			var ck := lane * 100 + col
			var nth := int(counts.get(ck, 0))
			counts[ck] = nth + 1
			_draw_boat((col + 0.5) * cw + nth * 0.18 * cw, yb - nth * 0.12 * ch, u, b, false)
			if ghost_on:
				var pc := TG.predicted(b)
				if pc >= 1:
					_draw_boat((pc + 0.5) * cw, y0 + ch * 0.9, u, b, true)
				else:
					var bx := cw * 0.5
					draw_line(Vector2(bx - 8, y0 + ch * 0.55 - 8), Vector2(bx + 8, y0 + ch * 0.55 + 8), Color("8e1f17"), 4.0)
					draw_line(Vector2(bx + 8, y0 + ch * 0.55 - 8), Vector2(bx - 8, y0 + ch * 0.55 + 8), Color("8e1f17"), 4.0)
		# --- cursor, frame
		if has_focus() and not bool(s["finished"]):
			var cr := Rect2(cursor.y * cw, top + cursor.x * ch, cw, ch)
			draw_rect(cr.grow(-3.0), UI.INK, false, 7.0)
			draw_rect(cr.grow(-3.0), UI.GOLD, false, 4.0)
		draw_rect(Rect2(0, top, w, h - top), UI.INK, false, 3.0)
		# --- banner message and pause cover
		if paused:
			draw_rect(Rect2(0, top, w, h - top), Color(UI.INK, 0.55))
			_banner(tr_paused(), Vector2(w * 0.5, top + (h - top) * 0.5), 40)
		elif msg != "":
			_banner(msg, Vector2(w * 0.5, top + 26.0), UI.fs(UI.T_BODY))

	func tr_paused() -> String:
		return Loc.t("tide_paused")

	func _banner(text: String, center: Vector2, fsz: int) -> void:
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		while fsz > UI.T_MICRO and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > size.x - 40.0:
			fsz -= 1
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		if _plate == null:
			_plate = UI.box(UI.LACQUER, UI.GOLD, UI.R_M, 2, 0)
		var r := Rect2(center.x - tw.x * 0.5 - 16, center.y - tw.y * 0.5 - 6, tw.x + 32, tw.y + 12)
		draw_style_box(_plate, r)
		draw_string(font, Vector2(r.position.x + 16, r.position.y + 6 + font.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UI.PAPER_LIGHT)


var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var easy := false
var _body: VBoxContainer
var _board: Board
var _timer: Timer
var _hud: Label                # ships sunk, first in the header plaque
var _stakes_lbl: Label
var _leak_lbl: Label
var _goal_bar: ProgressBar
var _zone: Label
var _pause_btn: Button
var _paused := false
var _help_paused := false      # paused by the open help sheet
var _over := false
var _msg_ticks := 0
var _seed := 0
var _sunk_shown := 0
var _zone_text := ""
var _hud_text := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("tide_easy", false))
	var content := Shell.open(self, Loc.t("tide_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("tide_intro"), Loc.t("tide_intro2"), Loc.t("tide_legend")]),
		"keys": Loc.t("tide_keys"), "on_help": _on_help})
	_hud = Shell.stat(content, "sunk")
	_stakes_lbl = Shell.stat(content, "stakes", "stake")
	_leak_lbl = Shell.stat(content, "leaks", "shield")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UI.S2)
	content.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if TG.level_count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("tide_empty")]})
		return
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


## The river stands still while the rules are open.
func _on_help(open: bool) -> void:
	if open:
		_help_paused = _board != null and not _over and not _paused
		if _help_paused:
			toggle_pause()
	elif _help_paused:
		_help_paused = false
		if _paused:
			toggle_pause()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null:
		return
	if k.keycode == KEY_P and not _over:
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_R:
		restart()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _board != null and not _over and not _paused and not s.is_empty():
		toggle_pause()   # never lose a game because the tab or app went to the background


func _clear() -> void:
	_timer.stop()
	_board = null
	_goal_bar = null
	_zone = null
	_pause_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(TG.levels()[i]["id"])


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("tide_stars").get(("e_" if mode_easy else "n_") + _lid(i), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("tide_best").get(("e_" if mode_easy else "n_") + _lid(i), 0))


## A level opens when the one before it was won (in either mode).
func unlocked(i: int) -> bool:
	return i == 0 or maxi(stars_of(i - 1, false), stars_of(i - 1, true)) >= 1


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", UI.S3)
	list.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var mb := UI.button(Loc.t("tide_mode_easy" if mode_easy else "tide_mode_normal"), func(): _set_mode(mode_easy), Vector2(200, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.size_flags_stretch_ratio = 2.0 if mode_easy else 1.0
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mrow.add_child(UI.selected(mb, easy == mode_easy))
	var n := TG.level_count()
	var cleared := 0
	var total := 0
	var newest: Button = null
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			cleared += 1
		var b := _level_button(i)
		list.add_child(b)
		if unlocked(i):
			newest = b
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	Shell.intro(_body, {"lead": Loc.t("tide_progress") % [cleared, n, total], "steps": Shell.steps([Loc.t("tide_intro"), Loc.t("tide_intro2")]),
		"extra": room, "wide": true, "note": Loc.t("tide_draft"),
		"seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")})
	if newest:
		newest.grab_focus()


## One level: number coin, name, goal, stars won. The record is in its tooltip.
func _level_button(i: int) -> Button:
	var open := unlocked(i)
	var b := UI.button("", func(): open_level(i), Vector2(260, 76))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not open
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var coin := Control.new()
	coin.custom_minimum_size = Vector2(40, 40)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.draw.connect(_draw_coin.bind(coin, i + 1, open))
	row.add_child(coin)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	if open:
		var g := TG.new_game(i, easy, 1)
		var name := Loc.pick(TG.levels()[i]["name"])
		var goal := Loc.t("tide_level_goal") % [int(g["goal"]), int(g["limit"])]
		var played := _map("tide_stars").has(("e_" if easy else "n_") + _lid(i))
		words.add_child(UI.heading(name, UI.T_BODY, UI.INK))
		words.add_child(UI.label(goal, UI.T_CAPTION, UI.INK_SOFT))
		var won := UI.stars(stars_of(i, easy), 24.0)
		won.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(won)
		var tail := (Loc.t("tide_level_stars") % [stars_of(i, easy), best_of(i, easy)]) if played else Loc.t("tide_level_new")
		b.set_meta("tip", "%s (%s)\n%s" % [Loc.t("tide_level_btn") % [i + 1, name], tail, goal])
		if not played:
			UI.tone(b, "gold")
	else:
		words.add_child(UI.label(Shell.lock_line(Loc.t("tide_level_locked") % (i + 1), unlocked(i - 1)), UI.T_CAPTION, UI.INK_SOFT))
	var box := MarginContainer.new()
	UI.full(box)
	for side: Array in [["left", 14], ["right", 14], ["top", 8], ["bottom", 12]]:
		box.add_theme_constant_override("margin_" + str(side[0]), side[1])
	box.add_child(row)
	b.add_child(box)
	_let_through(box)
	box.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(76.0, box.get_combined_minimum_size().y))
	return b


## The button under the words takes the press.
func _let_through(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_let_through(c)


func _draw_coin(c: Control, n: int, open: bool) -> void:
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	c.draw_circle(Vector2(20, 20), 20.0, UI.INK if open else UI.INK_SOFT, true, -1.0, true)
	c.draw_circle(Vector2(20, 20), 17.5, UI.GOLD if open else UI.PAPER_SHADE, true, -1.0, true)
	if not open:
		var lock := UI.icon_tex("lock", 24, UI.INK)
		if lock:
			c.draw_texture_rect(lock, Rect2(8, 8, 24, 24), false)
		return
	c.draw_arc(Vector2(20, 20), 14.5, 0.0, TAU, 28, Color(UI.INK, 0.45), 1.0, true)
	c.draw_string(font, Vector2(0, 20.0 + (font.get_ascent(20) - font.get_descent(20)) * 0.5), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, UI.INK)


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("tide_easy", easy)
	_show_home()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) level i.
func open_level(i: int) -> void:
	if i < 0 or i >= TG.level_count():
		_show_home()
		return
	li = i
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _new_game() -> void:
	s = TG.new_game(li, easy, _seed)
	_over = false
	_paused = false
	_msg_ticks = 0
	_board.paused = false
	_board.msg = ""
	_board.s = s
	_board.cursor = Vector2i(0, 3)
	_pause_btn.text = Loc.t("tide_pause")
	_refresh()
	_timer.start()


func restart() -> void:
	if li < 0:
		return
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _build_play() -> void:
	_clear()
	_hud_text = ""
	_zone_text = ""
	_sunk_shown = 0
	var low := get_viewport_rect().size.y < 600.0
	_zone = UI.heading("", UI.T_CAPTION if low else UI.T_H3, UI.INDIGO)
	_zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(row)
	var river := VBoxContainer.new()
	river.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	river.add_theme_constant_override("separation", UI.S1 if low else UI.S3)
	row.add_child(river)
	river.add_child(_zone if low else UI.well(_zone))
	_board = Board.new()
	_board.cell_tapped.connect(func(lane: int, col: int): tap(lane, col))
	river.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(180 if low else 260, 0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", UI.S2 if low else UI.S3)
	row.add_child(side)
	if not low:
		side.add_child(_goal_card())
	_pause_btn = UI.button(Loc.t("tide_pause"), toggle_pause, Vector2(0, 60))
	side.add_child(_pause_btn)
	side.add_child(UI.button_icon("replay", Loc.t("tide_restart"), restart, Vector2(0, 60)))
	side.add_child(UI.quiet(UI.button(Loc.t("tide_exit"), _show_home, Vector2(0, 56))))
	_board.grab_focus()


## Level name, the goal with its bar, and what the marks on the ships mean.
func _goal_card() -> Control:
	var g := TG.new_game(li, easy, 1)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(UI.heading(Loc.t("tide_level_btn") % [li + 1, Loc.pick(TG.levels()[li]["name"])], UI.T_H3))
	vb.add_child(UI.label(Loc.t("tide_goal_line") % [int(g["goal"]), int(g["limit"])], UI.T_CAPTION, UI.INK))
	_goal_bar = UI.bar("jade", 18)
	_goal_bar.max_value = int(g["goal"])
	vb.add_child(_goal_bar)
	vb.add_child(UI.label(Loc.t("tide_legend"), UI.T_MICRO, UI.INK_SOFT))
	return UI.card(vb)


func toggle_pause() -> void:
	if s.is_empty() or _over or _board == null:
		return
	_paused = not _paused
	_board.paused = _paused
	_pause_btn.text = Loc.t("tide_resume" if _paused else "tide_pause")
	if _paused:
		_timer.stop()
	else:
		_timer.start()
	_board.queue_redraw()


## Plant at (lane, col). Returns "" on success, else the refusal code ("paused" too).
func tap(lane: int, col: int) -> String:
	if s.is_empty():
		return "done"
	if _paused:
		_say(Loc.t("tide_err_paused"))
		return "paused"
	var why := TG.plant(s, lane, col)
	if why != "":
		_say(Loc.t("tide_err_" + why))
		Sfx.play("bad")
		return why
	Sfx.play("stake")
	_say(Loc.t("tide_ok_plant"), 8)
	_refresh()
	return ""


func _say(text: String, ticks: int = 15) -> void:
	_msg_ticks = ticks
	if _board:
		_board.msg = text
		_board.queue_redraw()


## One logic step (10 per second, from the Timer).
func _tick() -> void:
	if s.is_empty() or _over or _paused or _board == null:
		return
	var ev := TG.step(s)
	for e: String in ev:
		match e:
			"spawn":
				if int(s["t"]) > 0:
					Sfx.play("horn")
					_say(Loc.t("tide_ev_spawn"), 15)
			"sink", "sink_big":
				Sfx.play("crack")
				_say(Loc.t("tide_ev_" + e), 15)
			"leak":
				Sfx.play("hurt")
				_say(Loc.t("tide_ev_leak"), 20)
	if _msg_ticks > 0:
		_msg_ticks -= 1
		if _msg_ticks == 0:
			_board.msg = ""
	_refresh()
	if bool(s["finished"]):
		_finish()


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	var sunk := int(s["sunk"])
	var ht := Loc.t("tide_hud") % [int(s["hand"]), sunk, int(s["goal"]), int(s["leaked"]), int(s["limit"])]
	if ht != _hud_text:
		_hud_text = ht
		var parts := ht.split(" · ")   # stakes, ships sunk, ships let through
		_stakes_lbl.text = parts[0]
		_hud.text = parts[1]
		_leak_lbl.text = parts[2]
		if _goal_bar != null:
			_goal_bar.value = sunk
		if sunk > _sunk_shown:
			Shell.bump(_hud)
		_sunk_shown = sunk
	var ph := TG.phase(s)
	var dir := "up" if (ph == "low" or ph == "rise") else ("down" if ph == "fall" else "high")
	var z := TG.zone(int(s["level"]))
	var zt := Loc.t("tide_zone_%s_%s" % [z, dir])
	if zt != _zone_text:
		_zone_text = zt
		_zone.text = zt
		_zone.add_theme_color_override("font_color", {"plant": UI.GREEN_DEEP, "flow": UI.RED_DEEP}.get(z, UI.INDIGO))
	_board.queue_redraw()


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	_timer.stop()
	var st := TG.stars(s)
	var sc := TG.score(s)
	var k := TG.key(s)
	var stars := _map("tide_stars").duplicate()
	var best := _map("tide_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	if int(stars.get(k, 0)) < st or not stars.has(k):
		stars[k] = maxi(int(stars.get(k, 0)), st)
	if new_best or not best.has(k):
		best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("tide_stars", stars)
	Save.set_v("tide_best", best)
	Sfx.play("win" if bool(s["won"]) else "lose")
	_show_result(new_best and bool(s["won"]))


func _show_result(new_best: bool) -> void:
	_clear()
	var won := bool(s["won"])
	var stats: Array = []
	if not won and str(s["why"]) != "":
		stats.append(Loc.t("tide_lose_" + str(s["why"])))
	stats.append(Loc.t("tide_stats") % [int(s["sunk"]), int(s["leaked"]), int(s["hand"])])
	if not won:
		stats.append(Loc.t("tide_tip"))
	var best := int(_map("tide_best").get(TG.key(s), 0))
	var buttons: Array = [[Loc.t("tide_exit"), _show_home, "quiet"], [Loc.t("tide_restart"), restart, ""]]
	if won and li + 1 < TG.level_count():
		buttons.append([Loc.t("tide_next"), func(): open_level(li + 1), "primary"])
	Shell.finish(_body, {"won": won, "head": Loc.t("tide_win" if won else "tide_lose"), "score": TG.score(s), "new_best": new_best,
		"best": Loc.t("tide_new_best") if new_best else (Loc.t("tide_best_line") % best if best > 0 else ""),
		"stars": TG.stars(s), "stats": stats, "learn_title": Loc.t("tide_learned"), "learn": TG.facts(li),
		"note": Loc.t("tide_draft"), "buttons": buttons})


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return _paused or _over or _timer == null or _timer.is_stopped()
