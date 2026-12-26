extends Control
## "In tranh Dong Ho" (Dong Ho woodblock printing): print one design layer by layer. For each layer: pick the right block
## (black outline first), wipe ink evenly over it (coverage), then press it on a swinging registration guide (registration).
## Logic: src/core/in_tranh_dong_ho.gd. Data: src/data/in_tranh_dong_ho.json. Strings: src/data/ui/in_tranh_dong_ho.json (prefix itd__).
## Designs are the game's own original silhouettes inspired by the genre. Draft, needs teacher / craftsperson review.
## Layers differ by hatch pattern as well as colour. Static between actions: the board redraws only on change
## (ink strokes are batched to one redraw per frame); only the swing stage runs _process.
## Progress (Save): itd_stars {design: 0..3}, itd_best {design: percent}, itd_gallery [records], itd_slow (bool), itd_runs (int).
## Args: back (default "menu"), design (id, start a print at once), date ([y, m, d], fixes the commission), slow (bool).

const Shell := preload("res://src/ui/game_shell.gd")
const ITD := preload("res://src/core/in_tranh_dong_ho.gd")
const PAL := preload("res://src/core/palette.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const SC := preload("res://src/core/share_card_logic.gd")
const FILE_NAME := "su-viet-tranh-dong-ho.png"

enum Stage { HOME, PICK, INK, SWING, DONE, CARD, GALLERY }

var args: Dictionary = {}
var _body: VBoxContainer
var _stage := Stage.HOME
var _design: Dictionary = {}
var _done: Array = []          ## [{id, off: Vector2, cov, ink, reg}]
var _cur := ""                 ## layer being inked / pressed
var _hits := ITD.new_ink()
var _last_cell := -1
var _last_pos := Vector2(-1, -1)   ## last pointer position on the ink pad (-1 = none), so drags fill the cells between events
var _lock_until := 0              ## ms: buttons ignore taps for a moment after a page rebuild (double-tap guard)
var _lock_ms := 500
var _cursor := Vector2i(0, 0)
var _t := 0.0
var _slow := false
var _paused := false          ## the help sheet is open
var _date := [2025, 1, 1]
var _board: Control = null
var _side: VBoxContainer = null
var _msg: Label = null         ## feedback line
var _cover_lbl: Label = null
var _flush_queued := false
var _hcache: Dictionary = {}   ## "design|layer" -> [{poly, segs, dots}]
var _view_rec: Dictionary = {} ## gallery record being viewed ({} = the print just made)
var _last_result := ""
var _status: Label = null
var _result: Dictionary = {}   ## {q, stars, unlocked}


# ---- helper controls ---------------------------------------------------------------------------------

class Board:
	extends Control
	var host: Control

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		clip_contents = true
		resized.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		host._draw_board(self)

	func _gui_input(ev: InputEvent) -> void:
		host._board_input(ev)


class Swatch:
	extends Control
	var layer := "key"

	func _ready() -> void:
		custom_minimum_size = Vector2(52, 52)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, ITD.layer_color(layer), true)
		var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		var h := ITD.hatch_of(layer)
		var dark := ITD.layer_color(layer).darkened(0.55) if layer != "key" else PAL.PALE
		var segs := ITD.hatch_segments(poly, h, 8.0)
		for i in range(0, segs.size() - 1, 2):
			draw_line(segs[i], segs[i + 1], dark, 2.0)
		if h == "dots":
			for p in ITD.hatch_dots(poly, 10.0):
				DrawKit.disc(self, p, 2.2, dark)
		draw_rect(r, PAL.INK, false, 2.0)


# ---- setup -------------------------------------------------------------------------------------------

func _ready() -> void:
	var content := Shell.open(self, Loc.t("itd__title"), str(args.get("back", "menu")), {
		"help": [Loc.t("itd__intro"), Loc.t("itd__ink_help"), Loc.t("itd__swing_help")], "on_help": _on_help})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	var dd := Time.get_date_dict_from_system()
	_date = args.get("date", [int(dd["year"]), int(dd["month"]), int(dd["day"])])
	_slow = bool(args.get("slow", Save.get_v("itd_slow", false)))
	if ITD.designs().is_empty():
		_body.add_child(UI.label(Loc.t("itd__empty"), 24, UI.RED))
		return
	var want := str(args.get("design", ""))
	if want != "" and not ITD.design(want).is_empty():
		start_print(want)
	else:
		show_home()


## The block stands still while the rules are open, then swings again from its starting point.
func _on_help(open: bool) -> void:
	_paused = open
	if not open and _stage == Stage.SWING:
		_t = _swing_start()


func platform_idle() -> bool:
	return _stage != Stage.SWING


func _clear() -> void:
	_arm_lock()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_board = null
	_side = null
	_msg = null
	_cover_lbl = null
	_status = null


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


## Taps right after a page rebuild are ignored: a double-tap must not hit the button that appears under the finger.
func _locked() -> bool:
	return Time.get_ticks_msec() < _lock_until


func _arm_lock() -> void:
	_lock_until = Time.get_ticks_msec() + _lock_ms


func _g(cb: Callable) -> Callable:
	return func():
		if not _locked():
			cb.call()


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, _g(cb), Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _bi(vb: Control, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), UI.INK_SOFT))


func _layer_name(id: String) -> String:
	return Loc.pick(ITD.layer_def(id).get("name", {}))


func _hatch_name(id: String) -> String:
	return Loc.t("itd__h_" + ITD.hatch_of(id))


# ---- progress ----------------------------------------------------------------------------------------

func star_map() -> Dictionary:
	var d: Variant = Save.get_v("itd_stars", {})
	return d if d is Dictionary else {}


func stars_of(id: String) -> int:
	return clampi(int(star_map().get(id, 0)), 0, 3)


func _star_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(3 - n)


func commission_id() -> String:
	var all := ITD.ids()
	return str(all[ITD.design_for_date(all.size(), int(_date[0]), int(_date[1]), int(_date[2]))])


func _gallery() -> Array:
	var g: Variant = Save.get_v("itd_gallery", [])
	return g if g is Array else []


func _save_result(id: String, q: float) -> Dictionary:
	var st := star_map()
	var s := ITD.stars(q)
	var unlocked := s > 0 and int(st.get(id, 0)) == 0
	st[id] = maxi(int(st.get(id, 0)), s)
	Save.set_v("itd_stars", st)
	var bm: Variant = Save.get_v("itd_best", {})
	var best: Dictionary = bm if bm is Dictionary else {}
	best[id] = maxi(int(best.get(id, 0)), int(round(q * 100.0)))
	Save.set_v("itd_best", best)
	var rec := ITD.make_record(id, _done, q, int(_date[0]), int(_date[1]), int(_date[2]))
	Save.set_v("itd_gallery", ITD.add_to_gallery(_gallery(), rec))
	Save.set_v("itd_runs", int(Save.get_v("itd_runs", 0)) + 1)
	Save.save()
	return {"q": q, "stars": s, "unlocked": unlocked}


# ---- home --------------------------------------------------------------------------------------------

func show_home() -> void:
	_stage = Stage.HOME
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("itd__draft"), 18, PAL.text_color("warn")))
	vb.add_child(UI.label(Loc.t("itd__intro"), 22, UI.INK))
	_bi(vb, ITD.data()["origin"]["text"], 19, UI.INDIGO)
	vb.add_child(UI.label(Loc.t("itd__lab_tradition") + " | " + Loc.t("itd__origin_conf"), 17, PAL.text_color("warn")))
	vb.add_child(UI.label(Loc.t("itd__materials"), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("itd__original"), 18, UI.INK_SOFT))
	var tot := ITD.total_stars(star_map())
	var rk := ITD.rank_for(tot, ITD.max_stars())
	vb.add_child(UI.label(Loc.t("itd__rank_line") % [Loc.t("itd__rank_%d" % rk), tot, ITD.max_stars()], 24, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("itd__order_note"), 18, UI.INK_SOFT))
	var cid := commission_id()
	var first: Button = null
	vb.add_child(UI.label(Loc.t("itd__designs"), 24, UI.RED))
	var all := ITD.designs()
	var ordered: Array = [ITD.design(cid)]
	for d in all:
		if str(d["id"]) != cid:
			ordered.append(d)
	for d: Dictionary in ordered:
		var id := str(d["id"])
		var tag := Loc.t("itd__today_tag") if id == cid else ""
		var t := "%s  %s %s" % [Loc.pick(d["name"]), _star_text(stars_of(id)), tag]
		var b := _btn(t, func(): start_print(id))
		if first == null:
			first = b
		vb.add_child(b)
		var cb := _btn(Loc.t("itd__card_btn") if stars_of(id) > 0 else Loc.t("itd__card_locked"), func(): show_card(id), 52)
		cb.disabled = stars_of(id) == 0
		vb.add_child(cb)
	vb.add_child(_btn(Loc.t("itd__gallery_btn") % _gallery().size(), show_gallery))
	vb.add_child(_btn(Loc.t("itd__slow_on") if _slow else Loc.t("itd__slow_off"), _toggle_slow, 56))
	vb.add_child(UI.label(Loc.t("itd__slow_note"), 17, UI.INK_SOFT))
	_focus.call_deferred(first)


func _toggle_slow() -> void:
	_slow = not _slow
	Save.set_v("itd_slow", _slow)
	Save.save()
	show_home()


# ---- culture card ------------------------------------------------------------------------------------

func show_card(id: String) -> void:
	_stage = Stage.CARD
	_clear()
	var d := ITD.design(id)
	var c: Dictionary = d["card"]
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("itd__draft"), 18, PAL.text_color("warn")))
	_bi(vb, c["title"], 28, UI.RED)
	_bi(vb, c["text"], 21, UI.INK)
	var lab := str(c["label"])
	vb.add_child(UI.label(Loc.t("itd__lab_" + lab) + " | " + Loc.t("itd__conf_" + str(c["confidence"])), 19, PAL.text_color("ok" if lab == "true" else "warn")))
	if lab == "disputed":
		vb.add_child(UI.label(Loc.t("itd__disputed_note"), 18, PAL.text_color("warn")))
	vb.add_child(UI.label(Loc.t("itd__src_head"), 19, UI.INDIGO))
	for s in c["source"]:
		vb.add_child(UI.label("- " + str(s), 17, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("itd__src_note"), 17, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("itd__original"), 17, UI.INK_SOFT))
	var back := _btn(Loc.t("itd__back"), show_home)
	vb.add_child(back)
	_focus.call_deferred(back)


# ---- gallery -----------------------------------------------------------------------------------------

func show_gallery() -> void:
	_stage = Stage.GALLERY
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("itd__gallery_title"), 28, UI.RED))
	var g := _gallery()
	if g.is_empty():
		vb.add_child(UI.label(Loc.t("itd__gallery_empty"), 21, UI.INK))
	var first: Button = null
	for i in range(g.size() - 1, -1, -1):
		var rec: Dictionary = g[i]
		var d := ITD.design(str(rec.get("design", "")))
		if d.is_empty():
			continue
		var t := "%s | %s | %s %d%%" % [str(rec.get("date", "")), Loc.pick(d["name"]), _star_text(int(rec.get("stars", 0))), int(rec.get("q", 0))]
		var r: Dictionary = rec
		var b := _btn(t, func(): view_record(r))
		if first == null:
			first = b
		vb.add_child(b)
	var back := _btn(Loc.t("itd__back"), show_home)
	vb.add_child(back)
	_focus.call_deferred(first if first != null else back)


func view_record(rec: Dictionary) -> void:
	_design = ITD.design(str(rec.get("design", "")))
	_done = ITD.record_layers(rec)
	_view_rec = rec
	_result = {"q": float(rec.get("q", 0)) / 100.0, "stars": int(rec.get("stars", 0)), "unlocked": false}
	_stage = Stage.DONE
	_build_play()
	_fill_done(true)


# ---- printing ----------------------------------------------------------------------------------------

func start_print(id: String) -> void:
	_design = ITD.design(id)
	_done = []
	_view_rec = {}
	_last_result = ""
	_build_play()
	_to_pick()


## Board on the left, panel on the right (the same layout for every printing stage).
func _build_play() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var b := Board.new()
	b.host = self
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(240, 200)
	row.add_child(b)
	_board = b
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(380, 0)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 0.8
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	sc.add_child(_side)


func _side_clear() -> void:
	_arm_lock()
	for ch in _side.get_children():
		_side.remove_child(ch)
		ch.queue_free()
	_msg = null
	_cover_lbl = null
	_status = null


func _head() -> void:
	_side.add_child(UI.label(Loc.pick(_design["name"]), 26, UI.RED))
	_side.add_child(UI.label(Loc.t("itd__step") % [mini(_done.size() + 1, ITD.layer_order(_design).size()), ITD.layer_order(_design).size()], 19, UI.INDIGO))


func _to_pick() -> void:
	_stage = Stage.PICK
	_side_clear()
	_head()
	if _last_result != "":
		_side.add_child(UI.label(_last_result, 18, UI.GOLD_TEXT))
	_side.add_child(UI.label(Loc.t("itd__pick_head"), 21, UI.INK))
	_msg = UI.label("", 18, PAL.text_color("warn"))
	_side.add_child(_msg)
	var left: Array = []
	for id in ITD.layer_order(_design):
		var done := false
		for r in _done:
			if str(r["id"]) == str(id):
				done = true
		if not done:
			left.append(str(id))
	left.sort()   # alphabetical: the list never gives the order away
	var first: Button = null
	for id: String in left:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var sw := Swatch.new()
		sw.layer = id
		row.add_child(sw)
		var b := _btn("%s (%s)" % [_layer_name(id), _hatch_name(id)], func(): _pick(id), 56)
		row.add_child(b)
		_side.add_child(row)
		if first == null:
			first = b
	_board.queue_redraw()
	_focus.call_deferred(first)


func _pick(id: String) -> void:
	if not ITD.is_valid_pick(_design, _done_ids(), id):
		var want := ITD.next_layer(_design, _done_ids())
		if _msg != null:
			_msg.text = Loc.t("itd__wrong_key") if want == "key" else Loc.t("itd__wrong_colour")
		return
	_cur = id
	_to_ink()


func _done_ids() -> Array:
	var out: Array = []
	for r in _done:
		out.append(str(r["id"]))
	return out


func _to_ink() -> void:
	_stage = Stage.INK
	_hits = ITD.new_ink()
	_last_cell = -1
	_last_pos = Vector2(-1, -1)
	_cursor = Vector2i(ITD.INK_COLS / 2, ITD.INK_ROWS / 2)
	_side_clear()
	_head()
	_side.add_child(UI.label(Loc.t("itd__ink_head") % _layer_name(_cur), 21, UI.INK))
	_side.add_child(UI.label(Loc.t("itd__ink_help"), 18, UI.INK_SOFT))
	_cover_lbl = UI.label("", 22, UI.GOLD_TEXT)
	_side.add_child(_cover_lbl)
	_update_cover()
	_msg = UI.label("", 18, PAL.text_color("warn"))
	_side.add_child(_msg)
	var ok := _btn(Loc.t("itd__ink_done"), _to_swing)
	_side.add_child(ok)
	_side.add_child(_btn(Loc.t("itd__ink_clear"), func(): _hits = ITD.new_ink(); _last_pos = Vector2(-1, -1); _update_cover(); _board.queue_redraw(), 56))
	_board.queue_redraw()
	_focus.call_deferred(_board)


func _update_cover() -> void:
	if _cover_lbl != null:
		_cover_lbl.text = Loc.t("itd__ink_cover") % [int(round(ITD.ink_cover(_hits) * 100.0)), int(round(ITD.ink_overlap(_hits) * 100.0))]


func _mark(c: int) -> void:
	if c < 0 or c == _last_cell:
		return
	_last_cell = c
	_hits[c] += 1
	_dirty()


## One redraw per frame however many pointer events arrive (batched drag strokes).
func _dirty() -> void:
	if _flush_queued:
		return
	_flush_queued = true
	_flush.call_deferred()


func _flush() -> void:
	_flush_queued = false
	if is_instance_valid(_board):
		_board.queue_redraw()
	_update_cover()


func _to_swing() -> void:
	var cov := ITD.ink_cover(_hits)
	if cov < ITD.MIN_COVER:
		if _msg != null:
			_msg.text = "! " + Loc.t("itd__ink_more") % [int(round(ITD.MIN_COVER * 100.0)), int(round(cov * 100.0))]
		return
	_stage = Stage.SWING
	_t = _swing_start()
	_side_clear()
	_head()
	_side.add_child(UI.label(Loc.t("itd__swing_head") % _layer_name(_cur), 21, UI.INK))
	_side.add_child(UI.label(Loc.t("itd__swing_help"), 18, UI.INK_SOFT))
	var press := _btn(Loc.t("itd__press"), press_now, 84)
	_side.add_child(press)
	_board.queue_redraw()
	_focus.call_deferred(press)


## Away from the aligned moment.
func _swing_start() -> float:
	return ITD.swing_period(layer_index(), _slow) * 0.25


func _process(dt: float) -> void:
	if _stage == Stage.SWING and not _paused:
		_t += dt
		if is_instance_valid(_board):
			_board.queue_redraw()


func layer_index() -> int:
	return _done.size()


func current_offset() -> Vector2:
	return ITD.swing_offset(_t, layer_index(), _slow)


## Press the block now: the layer lands at the guide's current offset.
func press_now() -> void:
	if _stage != Stage.SWING:
		return
	var off := current_offset()
	press_at(off)


## Press with a given offset (tests drive this directly).
func press_at(off: Vector2) -> void:
	var cov := ITD.ink_cover(_hits)
	var ink := ITD.ink_score(cov, ITD.ink_overlap(_hits))
	var base := Vector2.ZERO
	if not _done.is_empty() and str(_done[0]["id"]) == "key":
		base = Vector2(_done[0]["off"])
	var reg := ITD.reg_score((off - base).length())
	_done.append({"id": _cur, "off": off, "cov": ink, "ink": ink, "reg": reg})
	_last_result = Loc.t("itd__last") % [_layer_name(_cur), int(round(ink * 100.0)), int(round(reg * 100.0))]
	if ITD.next_layer(_design, _done_ids()) == "":
		_finish()
	else:
		_to_pick()


func _finish() -> void:
	_stage = Stage.DONE
	_view_rec = {}
	_result = _save_result(str(_design["id"]), ITD.print_quality(_done))
	_side_clear()
	_fill_done(false)
	_board.queue_redraw()
	var st := int(_result["stars"])
	Shell.cheer(self, _board, Shell.tier(st > 0, false, st, 3))


func _fill_done(viewing: bool) -> void:
	_side_clear()
	_side.add_child(UI.label(Loc.pick(_design["name"]), 26, UI.RED))
	var q := float(_result["q"])
	_side.add_child(UI.label(Loc.t("itd__result") % [_star_text(int(_result["stars"])), int(round(q * 100.0))], 24, UI.GOLD_TEXT))
	for i in _done.size():
		var r: Dictionary = _done[i]
		_side.add_child(UI.label(Loc.t("itd__last") % [_layer_name(str(r["id"])), int(round(float(r["cov"]) * 100.0)), int(round(ITD.layer_reg(_done, i) * 100.0))], 17, UI.INK_SOFT))
	if not viewing:
		var tot := ITD.total_stars(star_map())
		_side.add_child(UI.label(Loc.t("itd__rank_line") % [Loc.t("itd__rank_%d" % ITD.rank_for(tot, ITD.max_stars())), tot, ITD.max_stars()], 20, UI.INDIGO))
		if bool(_result["unlocked"]):
			_side.add_child(UI.label(Loc.t("itd__card_new"), 20, PAL.text_color("ok")))
		_side.add_child(UI.label(Loc.t("itd__saved"), 18, UI.INK_SOFT))
	var ex := _btn(Loc.t("itd__export"), do_export)
	_side.add_child(ex)
	_status = UI.label("", 17, UI.INK_SOFT)
	_side.add_child(_status)
	if not viewing:
		_side.add_child(_btn(Loc.t("itd__again"), func(): start_print(str(_design["id"]))))
		if stars_of(str(_design["id"])) > 0:
			_side.add_child(_btn(Loc.t("itd__card_btn"), func(): show_card(str(_design["id"])), 56))
	_side.add_child(_btn(Loc.t("itd__home"), show_home, 56))
	_focus.call_deferred(ex)


## Export the print as a picture (web download, else a file in the game's data folder).
func do_export() -> String:
	var img := ITD.render_image(_design, _done, 3.0)
	var res := ""
	if OS.has_feature("web"):
		res = FILE_NAME if SC.web_download(img, FILE_NAME) else ""
	else:
		var p := SC.save_png(img, "user://prints", FILE_NAME)
		res = ProjectSettings.globalize_path(p) if p.begins_with("user://") else p
	if _status != null:
		_status.text = (Loc.t("itd__exported") % res) if res != "" else Loc.t("itd__export_fail")
	return res


# ---- board -------------------------------------------------------------------------------------------

func _area(b: Control) -> Rect2:
	var k := minf((b.size.x - 16.0) / ITD.W, (b.size.y - 16.0) / ITD.H)
	k = maxf(k, 0.5)
	var sz := Vector2(ITD.W, ITD.H) * k
	return Rect2((b.size - sz) * 0.5, sz)


func _hatch(layer: String, idx: int) -> Array:
	var key := "%s|%s" % [_design["id"], layer]
	if _hcache.has(key):
		return _hcache[key]
	var out: Array = []
	var h := ITD.hatch_of(layer)
	var fills: Array = ITD.layer_shapes(_design, layer)["fills"]
	for poly: PackedVector2Array in fills:
		var dsegs := PackedVector2Array()
		if h == "dots":
			for p in ITD.hatch_dots(poly):   # tiny segments: one draw_multiline instead of one disc per dot
				dsegs.append(p - Vector2(0.45, 0))
				dsegs.append(p + Vector2(0.45, 0))
		out.append({"poly": poly, "segs": ITD.hatch_segments(poly, h), "dsegs": dsegs})
	_hcache[key] = out
	return out


func _key_lines() -> Array:
	var key := "%s|#lines" % _design["id"]
	if not _hcache.has(key):
		_hcache[key] = ITD.layer_shapes(_design, "key")["lines"]
	return _hcache[key]


## Draws one layer in design units (the caller set the canvas transform). alpha < 1 for a faint ghost.
func _draw_layer(b: Control, layer: String, off: Vector2, alpha: float, outline_only: bool = false) -> void:
	var col := ITD.layer_color(layer)
	col.a = alpha
	var dark := col.darkened(0.45) if layer != "key" else col
	for item: Dictionary in _hatch(layer, 0):
		var poly: PackedVector2Array = item["poly"]
		var pts := PackedVector2Array()
		for p in poly:
			pts.append(p + off)
		if not outline_only and poly.size() >= 3:
			if layer == "key":
				b.draw_colored_polygon(pts, col)
			else:
				b.draw_colored_polygon(pts, col)
				var segs: PackedVector2Array = item["segs"]
				if segs.size() >= 2:
					var s2 := PackedVector2Array()
					for p in segs:
						s2.append(p + off)
					b.draw_multiline(s2, dark, 0.5)
				var ds: PackedVector2Array = item["dsegs"]
				if ds.size() >= 2:
					var d2 := PackedVector2Array()
					for p in ds:
						d2.append(p + off)
					b.draw_multiline(d2, dark, 1.0)
		else:
			pts.append(pts[0])
			b.draw_polyline(pts, col, 0.5)
	if layer == "key":
		for poly: PackedVector2Array in _key_lines():
			var pts := PackedVector2Array()
			for p in poly:
				pts.append(p + off)
			pts.append(pts[0])
			b.draw_polyline(pts, col, ITD.OUTLINE)


func _draw_board(b: Control) -> void:
	if _design.is_empty():
		return
	var a := _area(b)
	var k := a.size.x / ITD.W
	b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(0.16, 0.11, 0.08, 0.35), true)
	b.draw_rect(a, PAL.PALE, true)
	b.draw_rect(a, PAL.INK, false, 2.0)
	if b.has_focus():
		b.draw_rect(a.grow(5), UI.GOLD, false, 3.0)
	if _stage == Stage.INK:
		_draw_ink(b, a, k)
		return
	b.draw_set_transform(a.position, 0.0, Vector2(k, k))
	for r in ITD.draw_order(_done):
		_draw_layer(b, str(r["id"]), Vector2(r["off"]), lerpf(0.5, 1.0, clampf(float(r["cov"]), 0.0, 1.0)))
	if _stage == Stage.SWING:
		# fixed corner marks and the swinging block (ghost) the player must line up with the printed outline
		var marks := PackedVector2Array([Vector2(4, 4), Vector2(14, 4), Vector2(4, 4), Vector2(4, 14), Vector2(96, 4), Vector2(86, 4), Vector2(96, 4), Vector2(96, 14),
			Vector2(4, 126), Vector2(14, 126), Vector2(4, 126), Vector2(4, 116), Vector2(96, 126), Vector2(86, 126), Vector2(96, 126), Vector2(96, 116)])
		b.draw_multiline(marks, PAL.INK, 0.8)
		var co := current_offset()
		_draw_layer(b, _cur, co, 0.55)
		var guide := PackedVector2Array([Vector2(ITD.W * 0.5 + co.x, 1), Vector2(ITD.W * 0.5 + co.x, 129)])
		b.draw_multiline(guide, PAL.color("warn"), 0.7)
		b.draw_multiline(PackedVector2Array([Vector2(50, 1), Vector2(50, 129)]), PAL.INK, 0.4)
	b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ink(b: Control, a: Rect2, k: float) -> void:
	var col := ITD.layer_color(_cur)
	b.draw_set_transform(a.position, 0.0, Vector2(k, k))
	# the carved block face (pale wood) so the player sees what is being inked
	for poly: PackedVector2Array in ITD.layer_shapes(_design, _cur)["fills"]:
		b.draw_colored_polygon(poly, Color("d9b98a"))
	for poly: PackedVector2Array in ITD.layer_shapes(_design, _cur)["lines"]:
		var pts := PackedVector2Array(poly)
		pts.append(pts[0])
		b.draw_polyline(pts, Color("a98558"), ITD.OUTLINE)
	b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var cw := a.size.x / ITD.INK_COLS
	var ch := a.size.y / ITD.INK_ROWS
	var h := ITD.hatch_of(_cur)
	for i in _hits.size():
		var r := Rect2(a.position + Vector2(float(i % ITD.INK_COLS) * cw, float(i / ITD.INK_COLS) * ch), Vector2(cw, ch))
		if _hits[i] > 0:
			var c := col
			c.a = minf(0.4 + 0.15 * float(_hits[i]), 0.9)
			b.draw_rect(r, c, true)
			var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			var segs := ITD.hatch_segments(poly, h, 9.0)
			var dk := col.darkened(0.55) if _cur != "key" else PAL.PALE
			for s in range(0, segs.size() - 1, 2):
				b.draw_line(segs[s], segs[s + 1], dk, 1.5)
			if h == "dots":
				for p in ITD.hatch_dots(poly, 12.0):
					DrawKit.disc(b, p, 2.0, dk)
		b.draw_rect(r, Color(PAL.INK, 0.25), false, 1.0)
	if b.has_focus():
		var cr := Rect2(a.position + Vector2(float(_cursor.x) * cw, float(_cursor.y) * ch), Vector2(cw, ch))
		b.draw_rect(cr, UI.GOLD, false, 3.0)


func _board_input(ev: InputEvent) -> void:
	if _stage == Stage.INK:
		var a := _area(_board)
		var mb := ev as InputEventMouseButton
		var mm := ev as InputEventMouseMotion
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_board.accept_event()
			_last_cell = -1
			_last_pos = mb.position - a.position
			_mark(ITD.ink_cell(_last_pos, a.size))
		elif mb and not mb.pressed:
			_last_cell = -1
			_last_pos = Vector2(-1, -1)
		elif mm and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_board.accept_event()
			var np := mm.position - a.position
			if _last_pos.x >= 0.0:
				for c in ITD.ink_cells_between(_last_pos, np, a.size):
					_mark(c)
			else:
				_mark(ITD.ink_cell(np, a.size))
			_last_pos = np
		else:
			var d := Vector2i.ZERO
			for x: Array in [["ui_left", Vector2i.LEFT], ["ui_right", Vector2i.RIGHT], ["ui_up", Vector2i.UP], ["ui_down", Vector2i.DOWN]]:
				if ev.is_action_pressed(x[0], true):
					d = x[1]
			if d != Vector2i.ZERO:
				_board.accept_event()
				_cursor = Vector2i(clampi(_cursor.x + d.x, 0, ITD.INK_COLS - 1), clampi(_cursor.y + d.y, 0, ITD.INK_ROWS - 1))
				_last_cell = -1
				_mark(_cursor.y * ITD.INK_COLS + _cursor.x)
	elif _stage == Stage.SWING:
		var mb2 := ev as InputEventMouseButton
		if (mb2 and mb2.pressed and mb2.button_index == MOUSE_BUTTON_LEFT) or ev.is_action_pressed("ui_accept"):
			_board.accept_event()
			if not _locked():
				press_now()
