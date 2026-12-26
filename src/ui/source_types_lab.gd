extends Control
## "Phong tu lieu" (source types lab): (1) sort source cards into four bins (tap card then bin, or drag and drop),
## (2) a 3-question check on a few cards (who/when vs the event, what it can prove, what it can NOT prove),
## (3) the reliability ladder: order 3 sources about one event by closeness in time.
## Logic: src/core/source_types_lab.gd. Data: src/data/source_types_lab.json. Draft, needs teacher review.
## Static screen: no _process, no timer; a page is rebuilt only after a choice. platform_idle() says so.
## Progress (Save): srt_best (best stars), srt_runs (int).
## Args: back (scene to return to, default "menu"), seed (int, fixed round for tests), players (1 or 2, hot-seat).

const Shell := preload("res://src/ui/game_shell.gd")
const STL := preload("res://src/core/source_types_lab.gd")
const PAL := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _pts_lbl: Label
var _shown_pts := 0
var _seed := 0
var _players := 1
var _phase := "home"
var _deck: Array = []
var _pool: Array = []              ## ids still to sort
var _placed: Dictionary = {}       ## id -> bin the player chose
var _sel := ""                     ## selected card id
var _fb_card := ""                 ## card whose sorting feedback is on screen ("" = none)
var _fb_ok := false
var _checks: Array = []            ## ids that get the check
var _chk: Dictionary = {}          ## current check (from STL.make_check)
var _ci := 0
var _qi := 0
var _qans := -1                    ## answered option of the current question (-1 = open)
var _answers: Array = []
var _chk_pts := 0
var _pts: Array = [0, 0]           ## per player: sorting + checks
var _turn := 0                     ## number of sorted cards so far (decides whose turn)
var _ladder: Dictionary = {}
var _lad_cur: Array = []
var _lad_done := false
var _lad_pts := 0
var _fb: Label = null
var _msg: Label = null             ## hint label next to the bins
var _lock_until := 0               ## ms tick: taps that change the page are ignored until then (double-tap guard)


func _ready() -> void:
	var content := Shell.open(self, Loc.t("srt__title"), str(args.get("back", "menu")), {
		"help": Shell.steps([Loc.t("srt__intro"), Loc.t("srt__sort_hint")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_players = clampi(int(args.get("players", 1)), 1, 2)
	if not STL.playable():
		_body.add_child(UI.label(Loc.t("srt__empty"), 24, UI.RED))
		return
	_pts_lbl = Shell.stat(content, "points", "coin")
	show_home()


## No _process, timer or tween: the screen can rest.
func platform_idle() -> bool:
	return true


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	_fb = null
	_msg = null
	_lock_until = Time.get_ticks_msec() + 500
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_hud()


## Every page starts with _clear(), so the points are written there.
func _hud() -> void:
	var now := total_points()
	_pts_lbl.text = Loc.t("srt__res_points") % [now, max_points()]
	if now > _shown_pts and _phase != "result":
		Shell.bump(_pts_lbl)
	_shown_pts = now


## True when the page was built more than ~0.5 s ago: a double tap on a button that rebuilds the page under the same
## screen position must not also hit the next page's button. Public actions (select_card, place, ...) are not guarded.
func _tap_ok() -> bool:
	return Time.get_ticks_msec() >= _lock_until


func _scroll(parent: Control = null) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	(parent if parent != null else _body).add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _tint(b: Button, role: String) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = PAL.color(role)
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(2)
		sb.border_color = PAL.INK
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, PAL.symbol_color(role))


## Text of a bilingual field: the current language, plus the other one after " / " when bilingual mode is on.
func _bt(d: Variant) -> String:
	var t := Loc.pick(d)
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != t:
			return "%s / %s" % [t, o]
	return t


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), Color(UI.INK, 0.65)))


# ---- card details ----------------------------------------------------------------------------------

func _label_line(c: Dictionary) -> Label:
	match str(c["confidence"]):
		"reconstruction": return UI.label(Loc.t("srt__lbl_recon"), 19, PAL.text_color("warn"))
		"true": return UI.label(Loc.t("srt__lbl_true"), 19, PAL.text_color("ok"))
		"fiction": return UI.label(Loc.t("srt__lbl_fiction"), 19, PAL.text_color("bad"))
	return UI.label(Loc.t("srt__lbl_disputed"), 19, PAL.text_color("warn"))


## Time line: how long after the event the source was made (never presents a modern picture as period evidence).
func gap_line(c: Dictionary) -> String:
	var cls := STL.gap_class(c)
	if cls == "undated":
		return Loc.t("srt__gap_none")
	if bool(c.get("modern", false)):       # drawn today: no false precision, not called an "account"
		return Loc.t("srt__gap_modern")
	var rough := bool(c.get("approx", false))
	if cls == "close":
		return Loc.t("srt__gap_approx_close") if rough else Loc.t("srt__gap_close")
	return (Loc.t("srt__gap_n_approx") if rough else Loc.t("srt__gap_n")) % STL.gap_years(c)


## mode: "brief" (name, text, label, maker, date), "check" (+ the event it tells about, no time gap: question 1 asks for it),
## "full" (+ event and the time gap).
func _card_info(vb: VBoxContainer, c: Dictionary, mode: String) -> void:
	vb.add_child(UI.label(_bt(c["name"]), 26, UI.RED))
	_bi(vb, c["text"], 21, UI.INK)
	vb.add_child(_label_line(c))
	if bool(c["modern"]):
		vb.add_child(UI.label(Loc.t("srt__modern"), 19, PAL.text_color("bad")))
	vb.add_child(UI.label(Loc.t("srt__maker") % _bt(c["maker"]), 19, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("srt__made") % _bt(c["date_made"]), 19, UI.INDIGO))
	if mode != "brief":
		vb.add_child(UI.label(Loc.t("srt__about") % _bt(c["event"]), 19, UI.INDIGO))
	if mode == "full":
		vb.add_child(UI.label(gap_line(c), 19, UI.GOLD_TEXT))


# ---- progress --------------------------------------------------------------------------------------

func best_stars() -> int:
	return int(Save.get_v("srt_best", 0))


func _save_result(stars: int) -> int:
	var best := maxi(best_stars(), stars)
	Save.set_v("srt_best", best)
	Save.set_v("srt_runs", int(Save.get_v("srt_runs", 0)) + 1)
	Save.save()
	return best


func max_points() -> int:
	return STL.max_points(_deck.size(), _checks.size())


func total_points() -> int:
	return int(_pts[0]) + int(_pts[1]) + _lad_pts


func _player() -> int:
	return _turn % _players


# ---- home ------------------------------------------------------------------------------------------

func show_home() -> void:
	_phase = "home"
	_clear()
	var bins := VBoxContainer.new()
	bins.add_theme_constant_override("separation", UI.S1)
	for b in STL.BINS:
		bins.add_child(UI.label("%s: %s" % [Loc.t("srt__bin_" + b), Loc.t("srt__bind_" + b)], 19, UI.INK))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("srt__intro")]), "body": UI.well(bins), "wide": true,
		"stars": best_stars() if best_stars() > 0 else -1, "seal": "best" if best_stars() >= 3 else "",
		"extra": _btn(Loc.t("srt__players_2") if _players == 2 else Loc.t("srt__players_1"), _toggle_players, 56),
		"note": Loc.t("srt__rules") + "\n" + Loc.t("srt__note"),
		"start_text": Loc.t("srt__start"), "start": func(): if _tap_ok(): start()})


func _toggle_players() -> void:
	_players = 2 if _players == 1 else 1
	show_home()


func start() -> void:
	_seed += 1
	_deck = STL.make_deck(_seed)
	_pool = _deck.duplicate()
	_placed = {}
	_sel = ""
	_fb_card = ""
	_checks = STL.pick_checks(_deck, _seed)
	_pts = [0, 0]
	_turn = 0
	_lad_pts = 0
	_lad_done = false
	_ci = 0
	_phase = "sort"
	_render_sort()


# ---- step 1: sorting -------------------------------------------------------------------------------

func _render_sort() -> void:
	_clear()
	if _fb_card != "":
		var fv := _scroll()
		_sort_head(fv)
		_draw_sort_feedback(fv)
		return
	# Cards scroll on the left; the four bins stay in a fixed column on the right (always in reach at 844x390).
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var vb := _scroll(row)
	_sort_head(vb)
	vb.add_child(UI.label(Loc.t("srt__sort_hint"), 19, Color(UI.INK, 0.75)))
	if _sel != "":
		_card_info(vb, STL.card(_sel), "brief")
	else:
		vb.add_child(UI.label(Loc.t("srt__pick_first"), 20, Color(UI.INK, 0.75)))
	var first: Button = null
	for id in _pool:
		var cid: String = id
		var nm := _bt(STL.card(cid)["name"])
		var b := _btn(("> " + nm) if cid == _sel else nm, func(): select_card(cid), 56)
		if cid == _sel:
			_tint(b, "warn")
		b.set_drag_forwarding(_drag_card.bind(cid, b), Callable(), Callable())
		vb.add_child(b)
		if first == null:
			first = b
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(250, 0)
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	_msg = UI.label("", 18, PAL.text_color("warn"))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_msg)
	var first_bin: Button = null
	for bn in STL.BINS:
		var bin: String = bn
		var bb := _btn(Loc.t("srt__bin_" + bin), func(): place(bin), 60)
		bb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bb.set_drag_forwarding(Callable(), _can_drop_card, _drop_card.bind(bin))
		col.add_child(bb)
		if first_bin == null:
			first_bin = bb
	# Focus never jumps the card list: once a card is chosen, focus the first bin (outside the scroll).
	_focus.call_deferred(first_bin if _sel != "" else first)


func _sort_head(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Loc.t("srt__sort_h"), 28, UI.RED))
	if _players == 2:
		vb.add_child(UI.label(Loc.t("srt__turn") % (_player() + 1), 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("srt__sort_left") % _pool.size(), 20, UI.GOLD_TEXT))


func _drag_card(_at: Vector2, id: String, src: Control) -> Variant:
	if _fb_card != "" or not _pool.has(id):
		return null
	var pv := UI.label(_bt(STL.card(id)["name"]), 20, UI.INK)
	src.set_drag_preview(pv)
	return id


func _can_drop_card(_at: Vector2, data: Variant, _bin: String = "") -> bool:
	return _fb_card == "" and data is String and _pool.has(data)


func _drop_card(_at: Vector2, data: Variant, bin: String) -> void:
	if data is String and _pool.has(data):
		_sel = data
		place(bin)


func select_card(id: String) -> void:
	if _fb_card != "" or not _pool.has(id):
		return
	_sel = id
	_render_sort()


## Put the selected card in a bin: 1 point when it is the right one.
func place(bin: String) -> void:
	if _fb_card != "":
		return
	if _sel == "" or not _pool.has(_sel):
		if _msg != null:
			_msg.text = Loc.t("srt__pick_first")
		return
	var ok := STL.bin_ok(_sel, bin)
	_placed[_sel] = bin
	_fb_card = _sel
	_fb_ok = ok
	if ok:
		_pts[_player()] = int(_pts[_player()]) + 1
	_pool.erase(_sel)
	_sel = ""
	_render_sort()


func _draw_sort_feedback(vb: VBoxContainer) -> void:
	var c := STL.card(_fb_card)
	var right_bin := Loc.t("srt__bin_" + str(c["type"]))
	if _fb_ok:
		vb.add_child(UI.label("[OK] " + Loc.t("srt__placed_ok") % right_bin, 24, PAL.text_color("ok")))
	else:
		vb.add_child(UI.label("[X] " + Loc.t("srt__placed_no") % right_bin, 24, PAL.text_color("bad")))
		vb.add_child(UI.label(Loc.t("srt__because") % _bt(c["because"]), 21, UI.INK))
	# Continue right under the verdict and the reason, before the card details, so focus does not scroll them away.
	var last := _pool.is_empty()
	var nb := UI.primary(_btn(Loc.t("srt__to_check") if last else Loc.t("srt__next"), func(): if _tap_ok(): _after_sort()))
	vb.add_child(nb)
	# A card that gets the check keeps its time gap secret (question 1 asks for it).
	_card_info(vb, c, "check" if _checks.has(_fb_card) else "full")
	_focus.call_deferred(nb)


func _after_sort() -> void:
	_fb_card = ""
	_turn += 1
	if _pool.is_empty():
		_ci = 0
		_turn = 0
		_phase = "check"
		_begin_check()
	else:
		_render_sort()


# ---- step 2: per-card check ------------------------------------------------------------------------

func _begin_check() -> void:
	_chk = STL.make_check(str(_checks[_ci]), _seed * 13 + _ci)
	if _chk.is_empty():       # unknown card id: skip the check instead of crashing
		_begin_ladder()
		return
	_qi = 0
	_qans = -1
	_answers = []
	_chk_pts = 0
	_render_check()


func _opt_text(o: Dictionary) -> String:
	if o.has("key"):
		return Loc.t("srt__gk_" + str(o["key"]))
	return _bt(o["text"])


func _render_check() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("srt__chk_h"), 28, UI.RED))
	var head := Loc.t("srt__chk_card") % [_ci + 1, _checks.size()]
	if _players == 2:
		head += "  |  " + Loc.t("srt__turn") % ((_ci % _players) + 1)
	vb.add_child(UI.label(head, 20, UI.INDIGO))
	_card_info(vb, STL.card(str(_checks[_ci])), "check")
	var q: Dictionary = (_chk["qs"] as Array)[_qi]
	vb.add_child(UI.label(Loc.t("srt__chk_q") % (_qi + 1), 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("srt__q_" + str(q["kind"])), 23, UI.INK))
	var first: Button = null
	var opts: Array = q["options"]
	for i in opts.size():
		var ot := _opt_text(opts[i])
		if _qans >= 0:
			if i == int(q["answer"]):
				ot = "[OK] " + ot
			elif i == _qans:
				ot = "[X] " + ot
		var b := _btn(ot, func(): if _tap_ok(): answer_q(i), 64)
		b.disabled = _qans >= 0
		if _qans >= 0:
			if i == int(q["answer"]):
				_tint(b, "ok")
			elif i == _qans:
				_tint(b, "bad")
		vb.add_child(b)
		if first == null:
			first = b
	if _qans >= 0:
		var right := _qans == int(q["answer"])
		if right:
			_fb = UI.label("[OK] " + Loc.t("srt__q_ok"), 24, PAL.text_color("ok"))
		else:
			_fb = UI.label("[X] " + Loc.t("srt__q_no") % _opt_text(opts[int(q["answer"])]), 22, PAL.text_color("bad"))
		vb.add_child(_fb)
		var cc := STL.card(str(_checks[_ci]))
		if _qi == 0:
			vb.add_child(UI.label(gap_line(cc), 20, UI.GOLD_TEXT))
		elif _qi == 1:
			vb.add_child(UI.label(Loc.t("srt__can_why") % _bt(cc["can_prove"]), 20, UI.INK))
		else:
			vb.add_child(UI.label(Loc.t("srt__cannot_why") % _bt(cc["cannot_prove"]), 20, UI.INK))
			vb.add_child(UI.label(Loc.t("srt__chk_score") % _chk_pts, 21, UI.GOLD_TEXT))
			vb.add_child(UI.label(Loc.t("srt__because") % _bt(cc["because"]), 20, UI.INK))
		var last := _qi == 2 and _ci + 1 >= _checks.size()
		var nb := UI.primary(_btn(Loc.t("srt__to_ladder") if last else Loc.t("srt__next"), func(): if _tap_ok(): _next_q()))
		vb.add_child(nb)
		_focus.call_deferred(nb)
	else:
		_focus.call_deferred(first)


func answer_q(i: int) -> void:
	if _qans >= 0 or _phase != "check":
		return
	var q: Dictionary = (_chk["qs"] as Array)[_qi]
	_qans = i
	_answers.append(i)
	if i == int(q["answer"]):
		_chk_pts += 1
		var p := _ci % _players
		_pts[p] = int(_pts[p]) + 1
	_render_check()


func _next_q() -> void:
	if _qi < 2:
		_qi += 1
		_qans = -1
		_render_check()
	elif _ci + 1 < _checks.size():
		_ci += 1
		_begin_check()
	else:
		_begin_ladder()


# ---- step 3: reliability ladder --------------------------------------------------------------------

func _begin_ladder() -> void:
	_phase = "ladder"
	_ladder = STL.make_ladder(_seed)
	_lad_cur = (_ladder["ids"] as Array).duplicate()
	_lad_done = false
	_render_ladder()


func _render_ladder() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("srt__lad_h"), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("srt__lad_ask"), 21, UI.INK))
	if _players == 2:
		vb.add_child(UI.label(Loc.t("srt__lad_shared"), 18, UI.INDIGO))
	_bi(vb, _ladder["event"], 22, UI.INDIGO)
	var ans: Array = _ladder["answer"]
	var first: Button = null
	for i in _lad_cur.size():
		var c := STL.card(str(_lad_cur[i]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var mark := ""
		if _lad_done:
			mark = "[OK] " if str(_lad_cur[i]) == str(ans[i]) else "[X] "
		info.add_child(UI.label("%s%d. %s" % [mark, i + 1, _bt(c["name"])], 22, UI.INK))
		info.add_child(UI.label(Loc.t("srt__made") % _bt(c["date_made"]), 18, UI.INDIGO))
		if bool(c["modern"]):
			info.add_child(UI.label(Loc.t("srt__modern"), 17, PAL.text_color("bad")))
		info.add_child(_label_line(c))
		var up := UI.button(Loc.t("srt__lad_up"), func(): ladder_move(i, -1), Vector2(110, 56))
		var dn := UI.button(Loc.t("srt__lad_down"), func(): ladder_move(i, 1), Vector2(110, 56))
		up.disabled = _lad_done or i == 0
		dn.disabled = _lad_done or i == _lad_cur.size() - 1
		row.add_child(up)
		row.add_child(dn)
		if first == null and not up.disabled:
			first = up
		elif first == null and not dn.disabled:
			first = dn
	if not _lad_done:
		var cb := UI.primary(_btn(Loc.t("srt__lad_check"), func(): if _tap_ok(): ladder_submit()))
		vb.add_child(cb)
		if first == null:
			first = cb
		_focus.call_deferred(first)
	else:
		if _lad_pts == STL.LADDER_LEN:
			_fb = UI.label("[OK] " + Loc.t("srt__lad_ok") % _lad_pts, 24, PAL.text_color("ok"))
		else:
			_fb = UI.label("[X] " + Loc.t("srt__lad_no") % _lad_pts, 22, PAL.text_color("bad"))
		vb.add_child(_fb)
		if _lad_pts != STL.LADDER_LEN:
			for i in ans.size():
				var c := STL.card(str(ans[i]))
				vb.add_child(UI.label(Loc.t("srt__lad_row") % [i + 1, _bt(c["name"]), gap_line(c)], 19, UI.INK))
		vb.add_child(UI.label(Loc.t("srt__lad_lesson"), 20, UI.INDIGO))
		var nb := UI.primary(_btn(Loc.t("srt__res_h"), func(): if _tap_ok(): _result()))
		vb.add_child(nb)
		_focus.call_deferred(nb)


func ladder_move(i: int, d: int) -> void:
	var j := i + d
	if _lad_done or _phase != "ladder" or i < 0 or j < 0 or i >= _lad_cur.size() or j >= _lad_cur.size():
		return
	var t: Variant = _lad_cur[i]
	_lad_cur[i] = _lad_cur[j]
	_lad_cur[j] = t
	_render_ladder()


func ladder_submit() -> void:
	if _lad_done or _phase != "ladder":
		return
	_lad_done = true
	_lad_pts = STL.score_ladder(_lad_cur, _ladder["answer"])
	_render_ladder()


# ---- result ----------------------------------------------------------------------------------------

func _result() -> void:
	_phase = "result"
	var total := total_points()
	var st := STL.stars(total, max_points())
	var old := best_stars()
	var best := _save_result(st)
	_clear()
	var stats: Array = []
	if _players == 2:
		for p in 2:
			stats.append(Loc.t("srt__res_player") % [p + 1, int(_pts[p])])
		stats.append(Loc.t("srt__res_ladder") % _lad_pts)
	Shell.finish(_body, {"won": st > 0, "head": Loc.t("srt__res_h"), "score": total, "score_fmt": "%d/" + str(max_points()),
		"stars": st, "new_best": st > old, "best": Loc.t("srt__res_best") % best, "stats": stats, "learn": [Loc.t("srt__lad_lesson")],
		"buttons": [[Loc.t("srt__to_menu"), show_home, "quiet"], [Loc.t("srt__again"), func(): if _tap_ok(): start(), "primary"]]})
