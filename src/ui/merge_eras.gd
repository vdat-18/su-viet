extends Control
## "Gop qua thoi ky" (merge through the eras): a 4x4 merge game. Two matching tiles merge into the next level; each new
## level reached for the first time unlocks a history card. Home = mode (relaxed / normal) + 2 chains + the collection.
## Play = one drawn board (_draw, redrawn by a short Tween on a move, otherwise static; no _process), a card panel
## and big arrow buttons. After a game: stars, score, best and the "You just learned" cards.
## Logic: src/core/merge_logic.gd. Data: src/data/merge_eras.json (AI draft, needs a teacher's review).
## Save keys: mge_unlocked {chain id: bit mask of levels reached}, mge_stars {"n_c1"/"e_c1": 0-3}, mge_best {same keys: score}, mge_easy (bool).
## Keys: arrows or W A S D slide, U undoes, R restarts.
## Args: back (scene to return to, default "explore"), chain (int: start that chain), easy (bool).

const MG := preload("res://src/core/merge_logic.gd")
const ACC := preload("res://src/core/access.gd")
const ANIM_SEC := 0.16
const SWIPE_MIN := 24.0

const TILE_BG := [
	Color("f1e4c3"), Color("eed49a"), Color("f0bd6a"), Color("ee9a4d"), Color("e3743d"), Color("cf4f3a"),
	Color("b83a4b"), Color("8f3f70"), Color("5f4a8b"), Color("3c5f9c"), Color("2c7a7b"),
]
const C_BOARD := Color("6b4a2e")
const C_EMPTY := Color("8a6642")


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
			_boxes[k] = sb
		return _boxes[k]

	## Paint one tile of level `lv` in `rect` on any canvas item. `pop` scales it around its center.
	static func paint(ci: CanvasItem, font: Font, rect: Rect2, lv: int, pop: float, short_name: String) -> void:
		var r := Rect2(rect.get_center() - rect.size * 0.5 * pop, rect.size * pop)
		var bg: Color = TILE_BG[clampi(lv - 1, 0, TILE_BG.size() - 1)]
		var dark := lv >= 5
		var fg := Color("fff6e0") if dark else Color("3b2416")
		ci.draw_style_box(box(bg, int(r.size.x * 0.12)), r)
		var cell := r.size.x
		# number in the top-left corner
		var fsz := maxi(11, int(cell * 0.26))
		ci.draw_string(font, r.position + Vector2(cell * 0.09, cell * 0.09 + font.get_ascent(fsz)), str(lv), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, fg)
		# shape: a regular polygon with lv + 2 corners
		var named := short_name != "" and cell >= 84.0
		var c := r.position + Vector2(cell * (0.56 if not named else 0.5), cell * (0.58 if not named else 0.47))
		var rad := cell * (0.27 if not named else 0.24)
		var n := lv + 2
		var pts := PackedVector2Array()
		for k in n:
			pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * k / n) * rad)
		ci.draw_colored_polygon(pts, Color(fg, 0.28))
		pts.append(pts[0])
		ci.draw_polyline(pts, fg, maxf(2.0, cell * 0.03), true)
		if named:
			var nsz := maxi(12, int(cell * 0.16))
			var tw := font.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x
			if tw > cell - 8.0:
				nsz = maxi(10, int(nsz * (cell - 8.0) / tw))
				tw = font.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x
			ci.draw_string(font, Vector2(r.position.x + (cell - tw) * 0.5, r.position.y + cell * 0.93), short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz, fg)

	func _draw() -> void:
		var g := geo()
		var side: float = g["side"]
		var cell: float = g["cell"]
		var font := get_theme_default_font()
		draw_style_box(box(C_BOARD, int(side * 0.03)), Rect2(float(g["ox"]), float(g["oy"]), side, side))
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
			draw_rect(Rect2(float(g["ox"]), float(g["oy"]), side, side), UI.GOLD, false, 3.0)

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


## A small tile used by the collection page (locked tiles are drawn as a grey box with a question mark).
class Chip extends Control:
	var lv := 1
	var locked := false

	func _init(l: int = 1, lk: bool = false) -> void:
		lv = l
		locked = lk
		custom_minimum_size = Vector2(64, 64)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font := get_theme_default_font()
		var rect := Rect2(Vector2.ZERO, Vector2(64, 64))
		if locked:
			draw_style_box(Board.box(Color("b7ab94"), 8), rect)
			draw_string(font, Vector2(0, 42), "?", HORIZONTAL_ALIGNMENT_CENTER, 64, 30, Color("5a4a36"))
		else:
			Board.paint(self, font, rect, lv, 1.0, "")


var args: Dictionary = {}
var s: Dictionary = {}
var ci := -1
var easy := true
var _body: VBoxContainer
var _board: Board
var _info: Label
var _card: Label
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
	var content := UI.page(self, Loc.t("mge_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if MG.chain_count() == 0:
		_body.add_child(UI.label(Loc.t("mge_empty"), 26, UI.RED))
		return
	if args.has("chain"):
		open_chain(int(args["chain"]))
	else:
		_show_home()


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

func _scroll_box() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("mge_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("mge_intro2"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("mge_mode"), 22, UI.INDIGO))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	vb.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var txt := Loc.t("mge_mode_easy" if mode_easy else "mge_mode_normal")
		var sel := easy == mode_easy
		var mb := UI.button(("[x] " if sel else "[ ] ") + txt, func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		mrow.add_child(mb)
	var total := 0
	for i in MG.chain_count():
		total += maxi(stars_of(i, false), stars_of(i, true))
	vb.add_child(UI.label(Loc.t("mge_progress") % [cards_open(), total_cards(), total], 20, UI.INDIGO))
	var first: Button = null
	for i in MG.chain_count():
		var c := MG.chain(i)
		var g := MG.new_game(i, easy, 1)
		var played := _map("mge_stars").has(("e_" if easy else "n_") + _cid(i))
		var tail := (Loc.t("mge_chain_stars") % [stars_of(i, easy), best_of(i, easy)]) if played else Loc.t("mge_chain_new")
		var goal_name := Loc.pick(MG.level_info(i, int(g["target"])).get("name", {}))
		var txt2 := "%s (%s)\n%s\n%s · %s" % [Loc.pick(c["name"]), _kind_text(str(c.get("kind", "real"))), Loc.pick(c.get("blurb", {})), Loc.t("mge_chain_goal") % [int(g["target"]), goal_name], tail]
		var b := UI.button(txt2, func(): open_chain(i), Vector2(0, 96))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		if first == null:
			first = b
	var cb := UI.button(Loc.t("mge_coll_open"), func(): _show_collection(false), Vector2(0, 60))
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(cb)
	vb.add_child(UI.label(Loc.t("mge_keys"), 16, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.t("mge_draft"), 16, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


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
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("mge_coll_title"), 30, UI.RED))
	vb.add_child(UI.label(Loc.t("mge_coll_progress") % [cards_open(), total_cards()], 20, UI.INDIGO))
	for i in MG.chain_count():
		var c := MG.chain(i)
		vb.add_child(UI.label("%s (%s)" % [Loc.pick(c["name"]), _kind_text(str(c.get("kind", "real")))], 24, UI.INDIGO))
		for lv in range(1, MG.level_count(i) + 1):
			var info := MG.level_info(i, lv)
			var open := is_unlocked(i, lv)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			row.add_child(Chip.new(lv, not open))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var head := ("%s · %s" % [Loc.t("mge_card_level") % lv, Loc.pick(info["name"])]) if open else Loc.t("mge_card_level") % lv
			if open and str(info.get("kind", "real")) == "legend":
				head += " (%s)" % _kind_text("legend")
			col.add_child(UI.label(head, 20, UI.INK))
			col.add_child(UI.label(Loc.pick(info["card"]) if open else Loc.t("mge_locked"), 18, Color(UI.INK, 0.9 if open else 0.6)))
			row.add_child(col)
			vb.add_child(UI.panel(row))
	vb.add_child(UI.label(Loc.t("mge_draft"), 15, Color(UI.INK, 0.65)))
	var back := UI.button(Loc.t("mge_coll_close"), func(): _resume_play() if from_play and not s.is_empty() and not _over else _show_home(), Vector2(0, 56))
	_body.add_child(back)
	back.grab_focus()


func _resume_play() -> void:
	_build_play()
	_sync_board({})
	_refresh()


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
	var names: Array = []
	for lv in range(1, MG.level_count(ci) + 1):
		names.append(Loc.pick(MG.level_info(ci, lv).get("short", {})))
	_board.names = names
	_board.top = int(s["top"])
	unlock_to(ci, 1)
	_card_text = Loc.t("mge_card_first")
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
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	# left: numbers and the card of the newest level
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.9
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	_info = UI.label("", 18, UI.INDIGO)
	left.add_child(_info)
	var cs := ScrollContainer.new()
	cs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card = UI.label("", 17, UI.INK)
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cs.add_child(_card)
	var pn := UI.panel(cs)
	pn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(pn)
	# middle: the board
	_board = Board.new()
	_board.swiped.connect(func(d: int): move(d))
	row.add_child(_board)
	# right: big arrows and buttons
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.custom_minimum_size = Vector2(180, 0)
	row.add_child(side)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	side.add_child(grid)
	var layout := [-1, 0, -1, 3, 2, 1]
	for d: int in layout:
		if d < 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(56, 56)
			grid.add_child(gap)
		else:
			grid.add_child(_arrow_button(d))
	_undo_btn = UI.button("", undo, Vector2(0, 56))
	_undo_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_undo_btn)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	side.add_child(hb)
	var cards := UI.button(Loc.t("mge_cards"), func(): _show_collection(true), Vector2(0, 56))
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(cards)
	var done := UI.button(Loc.t("mge_done"), finish_now, Vector2(0, 56))
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(done)
	_board.grab_focus()


func _arrow_button(d: int) -> Button:
	var names := ["mge_dir_up", "mge_dir_right", "mge_dir_down", "mge_dir_left"]
	var b := UI.button("", func(): move(d), Vector2(56, 56))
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
	var line2 := Loc.t("mge_hud_goal_done") % goal if int(s["best"]) >= goal else Loc.t("mge_hud_goal") % goal
	_info.text = "%s\n%s\n%s" % [Loc.t("mge_hud_level") % [int(s["best"]), int(s["top"])], line2, Loc.t("mge_hud_score") % [int(s["score"]), int(s["moves"])]]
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
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("mge_win" if won else "mge_lose"), 34, UI.GREEN if won else UI.RED))
	vb.add_child(UI.label(Loc.t("mge_end_" + str(s["why"])), 22, UI.INK))
	var star_row := UI.stars(MG.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var best := _map("mge_best")
	var line := Loc.t("mge_score") % int(s["score"])
	line += " · " + Loc.t("mge_best_line") % int(best.get(MG.key(s), 0))
	if new_best:
		line += " · " + Loc.t("mge_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("mge_stats") % [int(s["best"]), int(s["moves"])], 20, Color(UI.INK, 0.85)))
	if not won:
		vb.add_child(UI.label(Loc.t("mge_tip"), 20, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("mge_learned"), 24, UI.RED))
	for lv in range(int(s["best"]), maxi(0, int(s["best"]) - 2), -1):
		var info := MG.level_info(ci, lv)
		learn.add_child(UI.label(Loc.t("mge_card_old") % [lv, Loc.pick(info.get("name", {}))], 20, UI.INDIGO))
		learn.add_child(UI.label(Loc.pick(info.get("card", {})), 20, UI.INK))
	learn.add_child(UI.label(Loc.t("mge_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("mge_restart"), restart, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	var cl := UI.button(Loc.t("mge_coll_open"), func(): _show_collection(false), Vector2(0, 56))
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(cl)
	var ex := UI.button(Loc.t("mge_back_home"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)
	again.grab_focus()
