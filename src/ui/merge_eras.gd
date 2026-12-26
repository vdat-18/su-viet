extends Control
## "Gop qua thoi ky" (merge through the eras): a 4x4 merge game. Two matching tiles merge into the next level; each new
## level reached for the first time unlocks a history card. Home = mode (relaxed / normal) + 2 chains + the collection.
## Play = one drawn board (_draw, redrawn by a short Tween on a move, otherwise static; no _process), the goal and the
## newest history card on the left, big arrow buttons on the right. Header, rules, plaque, collection sheet and end card
## (stars, score, best, "You just learned") come from game_shell.gd.
## Logic: src/core/merge_logic.gd. Data: src/data/merge_eras.json (AI draft, needs a teacher's review).
## Save keys: mge_unlocked {chain id: bit mask of levels reached}, mge_stars {"n_c1"/"e_c1": 0-3}, mge_best {same keys: score}, mge_easy (bool).
## Keys: arrows or W A S D slide, U undoes, R restarts.
## Args: back (scene to return to, default "explore"), chain (int: start that chain), easy (bool).

const MG := preload("res://src/core/merge_logic.gd")
const ACC := preload("res://src/core/access.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const Lists := preload("res://src/ui/detective.gd")  # its static level-list helpers
const ANIM_SEC := 0.16
const SWIPE_MIN := 24.0

const TILE_BG := [
	Color("f1e4c3"), Color("eed49a"), Color("f0bd6a"), Color("ee9a4d"), Color("e3743d"), Color("cf4f3a"),
	Color("b83a4b"), Color("8f3f70"), Color("5f4a8b"), Color("3c5f9c"), Color("2c7a7b"),
]
const C_BOARD := Color("6b4a2e")
const C_EMPTY := Color("8a6642")
const KIND_ROLE := {"real": "green", "legend": "gold", "illustration": "indigo"}


## The drawn board. Emits swiped(dir) for arrow keys, W A S D and swipes. Shapes: level k is a regular polygon
## with k+2 corners, plus its number, so tiles never rely on colour alone.
class Board extends Control:
	signal swiped(dir: int)
	var b: Array = []
	var top := 10
	var names: Array = []          # short names by level - 1
	var anim: Array = []           # [from, to, level] per tile of the last move
	var merged: Array = []         # destination cells that merged
	var spawn := -1
	var anim_t := 1.0: set = _set_anim_t
	var _press := Vector2.ZERO
	var _pressing := false
	static var _boxes: Dictionary = {}

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(200, 200)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		b = []
		b.resize(16)
		b.fill(0)

	func _set_anim_t(v: float) -> void:
		anim_t = v
		queue_redraw()

	func set_board(nb: Array, last: Dictionary = {}) -> void:
		b = nb.duplicate()
		anim = last.get("anim", [])
		merged = last.get("merged", [])
		spawn = int(last.get("spawn", -1))
		queue_redraw()

	## Square playing area centered in the control.
	func geo() -> Dictionary:
		var side := minf(size.x, size.y)
		var ox := (size.x - side) * 0.5
		var oy := (size.y - side) * 0.5
		var pad := maxf(3.0, side * 0.028)
		var cell := (side - pad * 5.0) / 4.0
		return {"side": side, "ox": ox, "oy": oy, "pad": pad, "cell": cell}

	func cell_pos(g: Dictionary, i: int) -> Vector2:
		var pad: float = g["pad"]
		var cell: float = g["cell"]
		return Vector2(float(g["ox"]) + pad + (i % 4) * (cell + pad), float(g["oy"]) + pad + (i / 4) * (cell + pad))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and not e.echo:
			var d := -1
			if e.is_action("ui_up") or e.keycode == KEY_W:
				d = 0
			elif e.is_action("ui_right") or e.keycode == KEY_D:
				d = 1
			elif e.is_action("ui_down") or e.keycode == KEY_S:
				d = 2
			elif e.is_action("ui_left") or e.keycode == KEY_A:
				d = 3
			if d >= 0:
				swiped.emit(d)
				accept_event()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press = e.position
				_pressing = true
				accept_event()
			elif _pressing:
				_pressing = false
				var dv: Vector2 = e.position - _press
				if dv.length() >= SWIPE_MIN:
					if absf(dv.x) > absf(dv.y):
						swiped.emit(1 if dv.x > 0 else 3)
					else:
						swiped.emit(2 if dv.y > 0 else 0)
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	static func box(col: Color, r: int) -> StyleBoxFlat:
		var k := "%s_%d" % [col.to_html(), r]
		if not _boxes.has(k):
			var sb := StyleBoxFlat.new()
			sb.bg_color = col
			sb.set_corner_radius_all(r)
			sb.anti_aliasing_size = 0.7
			_boxes[k] = sb
		return _boxes[k]

	## Paint one tile of level `lv` in `rect` on any canvas item: a carved block with an ink key line and a darker foot.
	## `pop` scales it around its center.
	static func paint(ci: CanvasItem, font: Font, rect: Rect2, lv: int, pop: float, short_name: String) -> void:
		var r := Rect2(rect.get_center() - rect.size * 0.5 * pop, rect.size * pop)
		var bg: Color = TILE_BG[clampi(lv - 1, 0, TILE_BG.size() - 1)]
		var fg := UI.PAPER_LIGHT if lv >= 6 else UI.INK
		var cell := r.size.x
		var key := maxf(1.5, cell * 0.022)
		var foot := cell * 0.055
		var round_px := int(rect.size.x * 0.13)
		var face := Rect2(r.position + Vector2(key, key), r.size - Vector2(key * 2.0, key * 2.0 + foot))
		ci.draw_style_box(box(UI.INK, round_px), r)
		ci.draw_style_box(box(bg.darkened(0.3), round_px), Rect2(face.position, face.size + Vector2(0, foot)))
		ci.draw_style_box(box(bg, round_px), face)
		# shape: a regular polygon with lv + 2 corners, on a pale disc
		var named := short_name != "" and cell >= 84.0
		var c := r.position + Vector2(cell * (0.5 if named else 0.56), cell * (0.45 if named else 0.54))
		var rad := cell * (0.23 if named else 0.27)
		var n := lv + 2
		var pts := PackedVector2Array()
		var rays := PackedVector2Array()
		for k in n:
			var dir := Vector2.from_angle(-PI * 0.5 + TAU * k / n)
			pts.append(c + dir * rad)
			rays.append(c)
			rays.append(c + dir * rad)
		ci.draw_circle(c, rad * 1.2, Color(fg, 0.14), true, -1.0, true)
		ci.draw_colored_polygon(pts, Color(fg, 0.24))
		ci.draw_multiline(rays, Color(fg, 0.4), maxf(1.0, cell * 0.014))
		pts.append(pts[0])
		ci.draw_polyline(pts, fg, maxf(2.0, cell * 0.034), true)
		ci.draw_circle(c, rad * 0.2, fg, true, -1.0, true)
		# number in the top-left corner
		var fsz := maxi(11, int(cell * 0.24))
		ci.draw_string(font, r.position + Vector2(cell * 0.09, cell * 0.05 + font.get_ascent(fsz)), str(lv), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, fg)
		if named:
			var nsz := maxi(12, int(cell * 0.165))
			var tw := font.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x
			if tw > cell - 14.0:
				nsz = maxi(10, int(nsz * (cell - 14.0) / tw))
				tw = font.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x
			ci.draw_string(font, Vector2(r.position.x + (cell - tw) * 0.5, r.position.y + cell * 0.885), short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz, fg)

	func _draw() -> void:
		var g := geo()
		var side: float = g["side"]
		var cell: float = g["cell"]
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var whole := Rect2(float(g["ox"]), float(g["oy"]), side, side)
		var edge := int(side * 0.035)
		draw_style_box(box(UI.INK, edge), whole)
		draw_style_box(box(UI.GOLD, edge), whole.grow(-2.0))
		draw_style_box(box(C_BOARD, edge), whole.grow(-4.0))
		for i in 16:
			draw_style_box(box(C_EMPTY, int(cell * 0.12)), Rect2(cell_pos(g, i), Vector2(cell, cell)))
		var moving := anim_t < 0.6 and not anim.is_empty()
		if moving:
			var k := anim_t / 0.6
			k = k * (2.0 - k)   # ease out
			for a: Array in anim:
				var p0 := cell_pos(g, int(a[0]))
				var p1 := cell_pos(g, int(a[1]))
				paint(self, font, Rect2(p0.lerp(p1, k), Vector2(cell, cell)), int(a[2]), 1.0, _name_of(int(a[2])))
		else:
			var t2 := 1.0 if anim_t >= 1.0 else (anim_t - 0.6) / 0.4
			for i in 16:
				var lv := int(b[i])
				if lv <= 0:
					continue
				var pop := 1.0
				if i == spawn:
					pop = clampf(t2, 0.05, 1.0)
				elif merged.has(i):
					pop = 1.0 + 0.16 * sin(PI * t2)
				paint(self, font, Rect2(cell_pos(g, i), Vector2(cell, cell)), lv, pop, _name_of(lv))
		if has_focus():
			draw_rect(whole.grow(-2.0), UI.GOLD_LIGHT, false, 4.0)

	func _name_of(lv: int) -> String:
		return str(names[lv - 1]) if lv >= 1 and lv <= names.size() else ""


## A direction arrow drawn on a button (no font symbols needed).
class Arrow extends Control:
	var dir := 0

	func _init(d: int = 0) -> void:
		dir = d
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.26
		var v := Vector2.from_angle(-PI * 0.5 + dir * PI * 0.5)
		var w := Vector2(-v.y, v.x)
		var pts := PackedVector2Array([c + v * r, c - v * r * 0.8 + w * r, c - v * r * 0.8 - w * r])
		draw_colored_polygon(pts, UI.INK)


## One tile as a picture: collection rows, the newest card (locked tiles are a grey box with a question mark).
class Chip extends Control:
	var lv := 1
	var locked := false
	var px := 64.0

	func _init(l: int = 1, lk: bool = false, size_px: float = 64.0) -> void:
		lv = l
		locked = lk
		px = size_px
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var rect := Rect2(Vector2.ZERO, Vector2(px, px))
		if locked:
			draw_style_box(Board.box(UI.INK_SOFT, int(px * 0.13)), rect)
			draw_style_box(Board.box(UI.PAPER_SHADE, int(px * 0.13)), rect.grow(-2.0))
			var fsz := int(px * 0.46)
			draw_string(font, Vector2(0, px * 0.5 + (font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5), "?", HORIZONTAL_ALIGNMENT_CENTER, px, fsz, UI.INK_SOFT)
		else:
			Board.paint(self, font, rect, lv, 1.0, "")


## The whole chain in one line: levels already seen in colour, the others grey, a gold ring on the goal.
class Ladder extends Control:
	var total := 1
	var mask := 0
	var goal := 0

	func _init(n: int, seen: int, target: int) -> void:
		total = n
		mask = seen
		goal = target
		custom_minimum_size = Vector2(0, 46)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var step := minf(size.x / total, 54.0)
		var px := minf(step - 6.0, 40.0)
		draw_line(Vector2(px * 0.5, 23), Vector2(step * (total - 1) + px * 0.5, 23), UI.INK_SOFT, 3.0)
		for i in total:
			var r := Rect2(i * step, 23.0 - px * 0.5, px, px)
			var seen := (mask >> i) & 1 == 1
			var face: Color = TILE_BG[mini(i, TILE_BG.size() - 1)] if seen else UI.PAPER_SHADE
			if i + 1 == goal:
				draw_style_box(Board.box(UI.INK, 11), r.grow(4.0))
				draw_style_box(Board.box(UI.GOLD, 10), r.grow(2.5))
			draw_style_box(Board.box(UI.INK if seen else UI.INK_SOFT, 8), r)
			draw_style_box(Board.box(face, 7), r.grow(-2.0))
			var ink := UI.INK_SOFT if not seen else (UI.PAPER_LIGHT if i >= 5 else UI.INK)
			draw_string(font, Vector2(r.position.x, 23.0 + (font.get_ascent(18) - font.get_descent(18)) * 0.5), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, px, 18, ink)


var args: Dictionary = {}
var s: Dictionary = {}
var ci := -1
var easy := true
var _body: VBoxContainer
var _board: Board
var _info: Label
var _card: Label
var _card_pic: Chip
var _goal_bar: ProgressBar
var _score_lbl: Label
var _level_lbl: Label
var _shown := [0, 0]            # score and level last shown
var _undo_btn: Button
var _over := false
var _result_done := false
var _tween: Tween
var _seed := 0
var _card_text := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("mge_easy", true))
	_body = Shell.open(self, Loc.t("mge_title"), str(args.get("back", "explore")), {"help": _steps(), "keys": Loc.t("mge_keys")})
	_score_lbl = Shell.stat(_body, "score", "coin")
	_level_lbl = Shell.stat(_body, "level", "star")
	if MG.chain_count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("mge_empty")]})
		return
	if args.has("chain"):
		open_chain(int(args["chain"]))
	else:
		_show_home()


func _steps() -> Array:
	return Shell.steps([Loc.t("mge_intro"), Loc.t("mge_intro2")])


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null:
		return
	if k.keycode == KEY_R:
		restart()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_U:
		undo()
		get_viewport().set_input_as_handled()
	else:
		var d := -1
		match k.keycode:
			KEY_UP, KEY_W:
				d = 0
			KEY_RIGHT, KEY_D:
				d = 1
			KEY_DOWN, KEY_S:
				d = 2
			KEY_LEFT, KEY_A:
				d = 3
		if d >= 0:
			move(d)
			get_viewport().set_input_as_handled()


func _clear() -> void:
	if _tween:
		_tween.kill()
	_board = null
	_info = null
	_card = null
	_card_pic = null
	_goal_bar = null
	_undo_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _cid(i: int) -> String:
	return str(MG.chain(i).get("id", "c" + str(i)))


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("mge_stars").get(("e_" if mode_easy else "n_") + _cid(i), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("mge_best").get(("e_" if mode_easy else "n_") + _cid(i), 0))


func mask_of(i: int) -> int:
	return int(_map("mge_unlocked").get(_cid(i), 0))


func is_unlocked(i: int, lv: int) -> bool:
	return (mask_of(i) >> (lv - 1)) & 1 == 1


## Unlock levels 1..up_to of chain i. Returns the highest level that was new (0 if none).
func unlock_to(i: int, up_to: int) -> int:
	var m := mask_of(i)
	var fresh := 0
	for lv in range(1, up_to + 1):
		if (m >> (lv - 1)) & 1 == 0:
			m |= 1 << (lv - 1)
			fresh = lv
	if fresh > 0:
		var d := _map("mge_unlocked").duplicate()
		d[_cid(i)] = m
		Save.set_v("mge_unlocked", d)
	return fresh


func total_cards() -> int:
	var n := 0
	for i in MG.chain_count():
		n += MG.level_count(i)
	return n


func cards_open() -> int:
	var n := 0
	for i in MG.chain_count():
		for lv in range(1, MG.level_count(i) + 1):
			if is_unlocked(i, lv):
				n += 1
	return n


func _kind_text(kind: String) -> String:
	return Loc.t("mge_kind_" + kind)


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	list.custom_minimum_size.x = 600
	list.add_child(Lists.mode_row([Loc.t("mge_mode_easy"), Loc.t("mge_mode_normal")], 0 if easy else 1, func(i: int): _set_mode(i == 0)))
	var total := 0
	var first: Button = null
	for i in MG.chain_count():
		total += maxi(stars_of(i, false), stars_of(i, true))
		var b := _chain_button(i)
		list.add_child(b)
		if first == null:
			first = b
	list.add_child(UI.button_icon("book", Loc.t("mge_coll_open"), _show_collection.bind(false), Vector2(0, 60)))
	Shell.intro(_body, {"lead": Loc.t("mge_progress") % [cards_open(), total_cards(), total], "steps": _steps(), "extra": Lists.ring_room(list),
		"wide": true, "note": Loc.t("mge_draft"), "seal": "best" if cards_open() >= total_cards() else ""})
	if first:
		first.grab_focus()


## One chain: name, truth label, its tiles seen so far, the goal and the stars won.
func _chain_button(i: int) -> Button:
	var c := MG.chain(i)
	var g := MG.new_game(i, easy, 1)
	var kind := str(c.get("kind", "real"))
	var played := _map("mge_stars").has(("e_" if easy else "n_") + _cid(i))
	var goal := Loc.t("mge_chain_goal") % [int(g["target"]), Loc.pick(MG.level_info(i, int(g["target"])).get("name", {}))]
	var tail := (Loc.t("mge_chain_stars") % [stars_of(i, easy), best_of(i, easy)]) if played else Loc.t("mge_chain_new")
	var b := UI.button("", open_chain.bind(i), Vector2(0, 150))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("tip", "%s (%s)\n%s · %s" % [Loc.pick(c["name"]), _kind_text(kind), goal, tail])
	b.accessibility_name = str(b.get_meta("tip"))
	if not played:
		UI.tone(b, "gold")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UI.S3)
	vb.add_child(top)
	var name_l := UI.heading(Loc.pick(c["name"]), UI.T_H3, UI.RED_DEEP)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	top.add_child(UI.badge(_kind_text(kind), str(KIND_ROLE.get(kind, "indigo"))))
	vb.add_child(UI.label(Loc.pick(c.get("blurb", {})), UI.T_CAPTION, UI.INK))
	vb.add_child(Ladder.new(MG.level_count(i), mask_of(i), int(g["target"])))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.S3)
	vb.add_child(foot)
	var goal_l := UI.label(goal, UI.T_CAPTION, UI.INK)
	goal_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(goal_l)
	var won := UI.stars(stars_of(i, easy), 24.0)
	won.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(won)
	Lists.fill_button(b, vb, 150.0)
	return b


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("mge_easy", easy)
	_show_home()


## True when every visible button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- collection ----------------------------------------------------------------------------------

func _show_collection(from_play: bool) -> void:
	_clear()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 600
	list.add_theme_constant_override("separation", UI.S3)
	for i in MG.chain_count():
		var c := MG.chain(i)
		var kind := str(c.get("kind", "real"))
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", UI.S3)
		var name_l := UI.heading(Loc.pick(c["name"]), UI.T_H3, UI.INDIGO)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		top.add_child(UI.badge(_kind_text(kind), str(KIND_ROLE.get(kind, "indigo"))))
		list.add_child(top)
		for lv in range(1, MG.level_count(i) + 1):
			list.add_child(_collection_row(i, lv))
	var close := func(): _resume_play() if from_play and not s.is_empty() and not _over else _show_home()
	Shell.intro(_body, {"lead": Loc.t("mge_coll_title"), "steps": [Loc.t("mge_coll_progress") % [cards_open(), total_cards()]],
		"extra": Lists.ring_room(list), "wide": true, "note": Loc.t("mge_draft"), "start_text": Loc.t("mge_coll_close"), "start": close})


func _collection_row(i: int, lv: int) -> Control:
	var info := MG.level_info(i, lv)
	var open := is_unlocked(i, lv)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	row.add_child(Chip.new(lv, not open))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", UI.S1)
	var level := Loc.t("mge_card_level") % lv
	var head := UI.label("%s · %s" % [level, Loc.pick(info["name"])] if open else level, UI.T_BODY, UI.INK if open else UI.INK_SOFT)
	if open:
		head.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	col.add_child(head)
	if open and str(info.get("kind", "real")) == "legend":
		col.add_child(UI.badge(_kind_text("legend"), "gold"))
	col.add_child(UI.label(Loc.pick(info["card"]) if open else Loc.t("mge_locked"), UI.T_CAPTION, UI.INK if open else UI.INK_SOFT))
	row.add_child(col)
	return UI.card(row, "" if open else "locked")


func _resume_play() -> void:
	_build_play()
	_name_tiles()
	_card_pic.lv = maxi(1, int(s["best"]))
	_sync_board({})
	_refresh()


func _name_tiles() -> void:
	var names: Array = []
	for lv in range(1, MG.level_count(ci) + 1):
		names.append(Loc.pick(MG.level_info(ci, lv).get("short", {})))
	_board.names = names
	_board.top = int(s["top"])


# ---- play ----------------------------------------------------------------------------------------

func open_chain(i: int) -> void:
	if i < 0 or i >= MG.chain_count():
		_show_home()
		return
	ci = i
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _new_game() -> void:
	s = MG.new_game(ci, easy, _seed)
	_over = false
	_result_done = false
	_name_tiles()
	unlock_to(ci, 1)
	_card_text = Loc.t("mge_card_first")
	_shown = [0, 1]
	_sync_board({})
	_refresh()


func restart() -> void:
	if ci < 0:
		return
	_seed = _rng.randi()
	_build_play()
	_new_game()


func _build_play() -> void:
	_clear()
	var low := get_viewport_rect().size.y < 600.0
	var key := 56.0 if low else 76.0
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10 if low else UI.S5)
	_body.add_child(row)
	# left: the goal and the card of the newest level
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.62
	left.add_theme_constant_override("separation", UI.S2 if low else UI.S4)
	row.add_child(left)
	var goal := VBoxContainer.new()
	goal.add_theme_constant_override("separation", UI.S1 if low else UI.S2)
	_info = UI.label("", UI.T_CAPTION, UI.INK)
	_info.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	goal.add_child(_info)
	_goal_bar = UI.bar("gold", 16)
	goal.add_child(_goal_bar)
	left.add_child(UI.card(goal) if not low else goal)
	var cs := ScrollContainer.new()
	cs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var news := VBoxContainer.new()
	news.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	news.add_theme_constant_override("separation", UI.S3)
	cs.add_child(news)
	_card_pic = Chip.new(1, false, 56.0 if low else 112.0)
	_card_pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	news.add_child(_card_pic)
	_card = UI.label("", UI.T_CAPTION if low else UI.T_BODY, UI.INK)
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	news.add_child(_card)
	var pn := UI.card(cs)
	pn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(pn)
	# middle: the board
	_board = Board.new()
	_board.swiped.connect(func(d: int): move(d))
	row.add_child(_board)
	# right: big arrows and buttons
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8 if low else UI.S3)
	side.custom_minimum_size = Vector2(180 if low else 244, 0)
	row.add_child(side)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	side.add_child(grid)
	for d: int in [-1, 0, -1, 3, 2, 1]:
		if d < 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(key, key)
			grid.add_child(gap)
		else:
			grid.add_child(_arrow_button(d, key))
	if not low:
		var air := Control.new()
		air.custom_minimum_size.y = UI.S4
		side.add_child(air)
	_undo_btn = UI.button_icon("replay", "", undo, Vector2(0, 56))
	side.add_child(_undo_btn)
	var pair: BoxContainer = HBoxContainer.new() if low else VBoxContainer.new()
	pair.add_theme_constant_override("separation", 6 if low else UI.S3)
	side.add_child(pair)
	for it: Array in [["mge_cards", _show_collection.bind(true), "book"], ["mge_done", finish_now, "check"]]:
		var b := UI.button(Loc.t(it[0]), it[1], Vector2(0, 56)) if low else UI.button_icon(it[2], Loc.t(it[0]), it[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(UI.quiet(b) if it[2] == "check" else b)
	_board.grab_focus()


func _arrow_button(d: int, px: float) -> Button:
	var names := ["mge_dir_up", "mge_dir_right", "mge_dir_down", "mge_dir_left"]
	var b := UI.button("", func(): move(d), Vector2(px, px))
	b.focus_mode = Control.FOCUS_NONE   # arrows go to the board; these buttons are for touch and mouse
	b.accessibility_name = Loc.t(names[d])
	b.add_child(Arrow.new(d))
	return b


func _sync_board(last: Dictionary) -> void:
	if _board == null or s.is_empty():
		return
	_board.set_board(s["board"], last)
	_board.anim_t = 1.0


## Slide every tile one way. Returns true if the board changed.
func move(dir: int) -> bool:
	if s.is_empty() or _over or _board == null:
		return false
	var r := MG.play(s, dir)
	if not bool(r["moved"]):
		Sfx.play("bad")
		return false
	Sfx.play("good" if not (r["merged"] as Array).is_empty() else "click")
	_board.set_board(s["board"], r)
	if _tween:
		_tween.kill()
	if ACC.reduce_motion() or not is_inside_tree():
		_board.anim_t = 1.0
	else:
		_board.anim_t = 0.0
		_tween = create_tween()
		_tween.tween_property(_board, "anim_t", 1.0, ANIM_SEC)
	var fresh := unlock_to(ci, int(s["best"]))
	if fresh > 0:
		var info := MG.level_info(ci, fresh)
		_card_text = "%s\n%s" % [Loc.t("mge_card_new") % Loc.pick(info.get("name", {})), Loc.pick(info.get("card", {}))]
		Sfx.play("upgrade")
		if _card_pic:
			_card_pic.lv = fresh
			_card_pic.queue_redraw()
			UI.enter(_card_pic, "pop")
	if bool(r["rescued"]):
		_card_text = Loc.t("mge_rescued")
	_refresh()
	if bool(r["over"]):
		_over = true
		if is_inside_tree():
			get_tree().create_timer(0.45).timeout.connect(_finish)
		else:
			_finish()
	return true


func undo() -> void:
	if s.is_empty() or _over or _board == null:
		return
	if MG.undo(s):
		Sfx.play("click")
		if _tween:
			_tween.kill()
		_sync_board({})
		_refresh()
	elif bool(s["easy"]):
		_card_text = Loc.t("mge_undo_none")
		_refresh()
	if _board:
		_board.grab_focus()


func finish_now() -> void:
	if s.is_empty() or _board == null:
		return
	MG.finish(s, "quit")
	_over = true
	_finish()


func _refresh() -> void:
	if s.is_empty() or _info == null:
		return
	var goal := int(s["target"])
	var now := [int(s["score"]), int(s["best"])]
	_score_lbl.text = str(now[0])
	_level_lbl.text = "%d/%d" % [now[1], int(s["top"])]
	if now[0] > _shown[0]:
		Shell.bump(_score_lbl)
	if now[1] > _shown[1]:
		Shell.bump(_level_lbl)
	_shown = now
	_goal_bar.max_value = goal
	_goal_bar.value = mini(now[1], goal)
	_info.text = Loc.t("mge_hud_goal_done") % goal if now[1] >= goal else Loc.t("mge_hud_goal") % goal
	_card.text = _card_text
	_undo_btn.visible = bool(s["easy"])
	_undo_btn.text = Loc.t("mge_undo") % int(s["undo_left"])
	_undo_btn.disabled = not MG.can_undo(s)


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	if _result_done or s.is_empty() or not bool(s["finished"]):
		return
	_result_done = true
	_over = true
	var st := MG.stars(s)
	var sc := int(s["score"])
	var k := MG.key(s)
	var stars := _map("mge_stars").duplicate()
	var best := _map("mge_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	if not stars.has(k) or int(stars.get(k, 0)) < st:
		stars[k] = maxi(int(stars.get(k, 0)), st)
	if new_best or not best.has(k):
		best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("mge_stars", stars)
	Save.set_v("mge_best", best)
	Sfx.play("win" if bool(s["won"]) else "lose")
	_show_result(new_best)


func _show_result(new_best: bool) -> void:
	_clear()
	var won := bool(s["won"])
	var best := int(_map("mge_best").get(MG.key(s), 0))
	var learn: Array = []
	for lv in range(int(s["best"]), maxi(0, int(s["best"]) - 2), -1):
		var info := MG.level_info(ci, lv)
		var head := Loc.t("mge_card_old") % [lv, Loc.pick(info.get("name", {}))]
		if str(info.get("kind", "real")) == "legend":
			head += " (%s)" % _kind_text("legend")
		learn.append("[color=#%s]%s[/color]\n%s" % [UI.INDIGO.to_html(false), head.replace("[", "[lb]"), Loc.pick(info.get("card", {})).replace("[", "[lb]")])
	var stats: Array = [Loc.t("mge_end_" + str(s["why"])), Loc.t("mge_stats") % [int(s["best"]), int(s["moves"])]]
	if not won:
		stats.append(Loc.t("mge_tip"))
	Shell.finish(_body, {"won": won, "head": Loc.t("mge_win" if won else "mge_lose"), "score": int(s["score"]), "stars": MG.stars(s),
		"best": Loc.t("mge_new_best") if new_best else (Loc.t("mge_best_line") % best if best > 0 else ""), "new_best": new_best,
		"stats": stats, "learn_title": Loc.t("mge_learned"), "learn": learn, "note": Loc.t("mge_draft"),
		"buttons": [[Loc.t("mge_back_home"), _show_home, "quiet"], [Loc.t("mge_coll_open"), _show_collection.bind(false), ""],
			[Loc.t("mge_restart"), restart, "primary"]]})
