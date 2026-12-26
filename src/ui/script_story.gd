extends Control
## "Chu cua nguoi Viet" (script story): a tap-through museum of four rooms (Han, Nom, quoc ngu, then-and-now)
## and a closing sorter. Nom room: decode 7 characters by choosing the sound part and the meaning part (tiles only, no drawing).
## Logic: src/core/script_story.gd. Data: src/data/script_story.json. Draft, needs teacher review.
## Static screen: rebuilt only on a tap; no _process, no timer. Han / Nom glyphs are shown only when the font has them
## (the game ships no CJK font), otherwise the reading and meaning are shown, so a missing glyph never appears as a box.
## Progress (Save): scr_stamps (Array of finished room ids), scr_best (best score).
## Args: back (scene to return to, default "menu"), room (open a room directly), seed (int, fixed order for tests).

const Shell := preload("res://src/ui/game_shell.gd")
const SS := preload("res://src/core/script_story.gd")
const PAL := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _score_lbl: Label
var _page_lbl: Label
var _shown_score := -1
var _seed := 0
var _state: Dictionary = {}
var _room := ""
var _pages: Array = []
var _pi := 0
var _answered := false
var _sound_pick := -1
var _meaning_pick := -1
var _taken: Array = []
var _order: Array = []
var _tiles: Array = []
var _last: Dictionary = {}
var _fb: Label = null
var _lock_until := 0   ## ms tick: taps are ignored until then (a page rebuild puts new buttons under the finger)
const LOCK_MS := 500


func _ready() -> void:
	var content := Shell.open(self, Loc.t("scr__title"), str(args.get("back", "menu")), {
		"help": Shell.steps([Loc.t("scr__intro")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_state = SS.new_state()
	var saved: Variant = Save.get_v("scr_stamps", [])
	if saved is Array:
		for r in saved:
			SS.stamp(_state, str(r))
	var scored: Variant = Save.get_v("scr_scored", [])
	if scored is Array:
		for k in scored:
			SS.award(_state, 1, str(k))
	if not SS.playable():
		_body.add_child(UI.label(Loc.t("scr__empty"), 24, UI.RED))
		return
	_score_lbl = Shell.stat(content, "score", "coin")
	_page_lbl = Shell.stat(content, "page")
	var r := str(args.get("room", ""))
	if SS.ROOMS.has(r):
		open_room(r)
	else:
		show_hub()


func platform_idle() -> bool:
	return true   # nothing animates; the screen only changes on a tap


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _lock() -> void:
	_lock_until = Time.get_ticks_msec() + LOCK_MS


func _locked() -> bool:
	return Time.get_ticks_msec() < _lock_until


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_fb = null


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


func _bi(vb: VBoxContainer, d: Variant, size: int, col: Color) -> void:
	vb.add_child(UI.label(Loc.pick(d), size, col))
	if Loc.bilingual and d is Dictionary:
		var o := Loc.pick(d, Loc.other())
		if o != "" and o != Loc.pick(d):
			vb.add_child(UI.label(o, maxi(size - 3, 15), Color(UI.INK, 0.65)))


## True when the default font can draw every character of `g` (so no box is shown).
func glyph_ok(g: String) -> bool:
	if g == "":
		return false
	var f := get_theme_default_font()
	if f == null:
		return false
	for i in g.length():
		if not f.has_char(g.unicode_at(i)):
			return false
	return true


func _g(g: String) -> String:
	return g if glyph_ok(g) else ""


# ---- progress ---------------------------------------------------------------------------------------

func _save_progress() -> int:
	Save.set_v("scr_stamps", (_state["stamps"] as Array).duplicate())
	Save.set_v("scr_scored", (_state["scored"] as Array).duplicate())
	var best := mini(maxi(int(Save.get_v("scr_best", 0)), int(_state["score"])), SS.max_score())
	Save.set_v("scr_best", best)
	Save.save()
	return best


# ---- hub --------------------------------------------------------------------------------------------

func show_hub() -> void:
	_clear()
	_shown_score = -1
	var rooms := VBoxContainer.new()
	rooms.custom_minimum_size = Vector2(480, 0)
	rooms.add_theme_constant_override("separation", UI.S2)
	var first: Button = null
	var todo: Button = null
	for r in SS.ROOMS:
		var rr: String = r
		var stamped := SS.has_stamp(_state, rr)
		var t := Loc.t("scr__room_" + rr) + "\n" + Loc.t("scr__room_%s_d" % rr)
		var cb := func(): if not _locked(): open_room(rr)
		var b := UI.button_icon("check", t, cb, Vector2(0, 76)) if stamped else UI.button(t, cb, Vector2(0, 76))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if stamped:
			UI.tone(b, "jade")
		elif todo == null:
			todo = b
		rooms.add_child(b)
		if first == null:
			first = b
	var all := SS.finished(_state)
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("scr__intro")]), "wide": true, "extra": rooms,
		"best": Loc.t("scr__score") % [int(_state["score"]), SS.max_score()], "seal": "best" if all else "",
		"aside": UI.label(Loc.t("scr__all_stamps"), 20, PAL.text_color("ok")) if all else null,
		"note": Loc.t("scr__draft") + "\n" + Loc.t("scr__no_glyph")})
	(todo if todo != null else first).grab_focus()


func open_room(room: String) -> void:
	_room = room
	_pages = SS.pages(room, _seed)
	_pi = 0
	_render()


## Room name on the page; score and page number on the plaque.
func _page_head() -> VBoxContainer:
	var vb := _scroll()
	vb.add_child(UI.heading(Loc.t("scr__room_" + _room)))
	var score := int(_state["score"])
	_score_lbl.text = Loc.t("scr__score") % [score, SS.max_score()]
	_page_lbl.text = Loc.t("scr__page") % [_pi + 1, _pages.size()]
	if _shown_score >= 0 and score > _shown_score:
		Shell.bump(_score_lbl)
	_shown_score = score
	return vb


# ---- pages ------------------------------------------------------------------------------------------

func _render() -> void:
	_lock()
	_clear()
	_answered = false
	_sound_pick = -1
	_meaning_pick = -1
	_taken = []
	var pg: Dictionary = _pages[_pi]
	var vb := _page_head()
	match str(pg["kind"]):
		"fact": _draw_fact(vb, str(pg["id"]))
		"nom": _draw_nom(vb, str(pg["id"]))
		"order": _draw_order(vb, str(pg["id"]))
		_: _draw_sorter(vb, str(pg["id"]))


func _label_line(vb: VBoxContainer, label: String, conf: String) -> void:
	var role := "ok" if label == "true" else "warn"
	vb.add_child(UI.label(Loc.t("scr__label_" + label), 19, PAL.text_color(role)))
	if SS.is_uncertain(label):
		vb.add_child(UI.label(Loc.t("scr__uncertain_" + label), 18, PAL.text_color("warn")))
	vb.add_child(UI.label(Loc.t("scr__conf_" + conf), 17, Color(UI.INK, 0.7)))


func _sources(vb: VBoxContainer, src: Array) -> void:
	vb.add_child(UI.label(Loc.t("scr__src") + " " + "; ".join(PackedStringArray(src)), 16, Color(UI.INK, 0.65)))


func _next_button(vb: VBoxContainer) -> void:
	var last := _pi + 1 >= _pages.size()
	var nb := UI.primary(_btn(Loc.t("scr__finish_room") if last else Loc.t("scr__next"), func(): if not _locked(): _next()))
	vb.add_child(nb)
	_settle.call_deferred(nb, _fb)


func _settle(nb: Control, fb: Control) -> void:
	_focus(nb)
	if is_instance_valid(fb) and fb.is_inside_tree():
		var sc := fb.get_parent().get_parent()
		if sc is ScrollContainer:
			(sc as ScrollContainer).ensure_control_visible(fb)


func _draw_fact(vb: VBoxContainer, id: String) -> void:
	var f := SS.fact(id)
	_bi(vb, f["text"], 22, UI.INK)
	_label_line(vb, str(f["label"]), str(f["confidence"]))
	_sources(vb, f["source"])
	_next_button(vb)


func _tile_text(t: Dictionary) -> String:
	var gl := _g(str(t["glyph"]))
	var s := "%s  %s" % [gl, t["reading"]] if gl != "" else str(t["reading"])
	return "%s\n%s" % [s, Loc.pick(t["mean"])]


# -- Nom decode --

func _draw_nom(vb: VBoxContainer, id: String) -> void:
	var e := SS.nom_entry(id)
	vb.add_child(UI.label(Loc.t("scr__nom_h"), 24, UI.INDIGO))
	var gl := _g(str(e["glyph"]))
	if gl != "":
		vb.add_child(UI.label(gl, 56, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("scr__nom_word") % [e["word"], Loc.pick(e["meaning"])], 24, UI.INK))
	_tiles = SS.nom_tiles(id, _seed)
	var q := Loc.t("scr__nom_q_sound") if _sound_pick < 0 else Loc.t("scr__nom_q_meaning")
	if _answered:
		q = ""
	if q != "":
		vb.add_child(UI.label(q, 21, UI.INDIGO))
	var first: Button = null
	for i in _tiles.size():
		var ii: int = i
		var b := _btn(_tile_text(_tiles[i]), func(): if not _locked(): _tap_nom(id, ii), 76)
		if _answered:
			b.disabled = true
			var role := str(_tiles[i]["role"])
			if role == "sound" or role == "meaning":
				_tint(b, "ok")
			elif ii == _sound_pick or ii == _meaning_pick:
				_tint(b, "bad")
		elif _sound_pick >= 0 and ii == _sound_pick:
			b.disabled = true
		vb.add_child(b)
		if first == null and not b.disabled:
			first = b
	if _answered:
		_nom_feedback(vb, e)
		_next_button(vb)
	else:
		_focus.call_deferred(first)


func _tap_nom(id: String, i: int) -> void:
	if _answered:
		return
	if _sound_pick < 0:
		_sound_pick = i
		_lock()
		_redraw_nom(id)
		return
	if i == _sound_pick:
		return
	_meaning_pick = i
	answer_nom(id, _sound_pick, _meaning_pick)


## Public for tests: answer a Nom puzzle with tile indexes (of SS.nom_tiles(id, _seed)).
func answer_nom(id: String, sound_i: int, meaning_i: int) -> void:
	if _answered:
		return
	_sound_pick = sound_i
	_meaning_pick = meaning_i
	_last = SS.check_nom(id, sound_i, meaning_i, _seed)
	_answered = true
	if int(_last["point"]) > 0:
		SS.award(_state, 1, "nom:" + id)
		Sfx.play("win")
	else:
		Sfx.play("lose")
	_lock()
	_redraw_nom(id)


func _redraw_nom(id: String) -> void:
	var keep_answered := _answered
	var sp := _sound_pick
	var mp := _meaning_pick
	_clear()
	_answered = keep_answered
	_sound_pick = sp
	_meaning_pick = mp
	var vb := _page_head()
	_draw_nom(vb, id)


func _nom_feedback(vb: VBoxContainer, e: Dictionary) -> void:
	if int(_last["point"]) > 0:
		_fb = UI.label(Loc.t("scr__nom_ok"), 24, PAL.text_color("ok"))
	elif bool(_last["sound_ok"]) or bool(_last["meaning_ok"]):
		_fb = UI.label(Loc.t("scr__nom_half"), 24, PAL.text_color("warn"))
	else:
		_fb = UI.label(Loc.t("scr__nom_no"), 24, PAL.text_color("bad"))
	vb.add_child(_fb)
	for p in e["parts"]:
		var gl := _g(str(p["glyph"]))
		var head := Loc.t("scr__role_" + str(p["role"])) % ((gl + " ") + str(p["reading"]) if gl != "" else str(p["reading"]))
		vb.add_child(UI.label(head, 20, UI.INK))
		_bi(vb, p["gloss"], 19, Color(UI.INK, 0.85))
	_bi(vb, e["note"], 19, UI.INK)
	_label_line(vb, str(e["label"]), str(e["confidence"]))
	_sources(vb, e["source"])


# -- then and now --

func _draw_order(vb: VBoxContainer, step: String) -> void:
	var tiles := SS.order_tiles(step)
	vb.add_child(UI.label(Loc.t("scr__tn_h_" + step), 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("scr__tn_ask_" + step), 20, UI.INK))
	if _order.is_empty() or _taken.is_empty():
		_order = SS.order_shuffle(step, _seed)
	var done := SS.order_done(step, _taken)
	var line: Array = []
	for i in _taken:
		line.append(str(tiles[int(i)]["label"]))
	vb.add_child(UI.label(" ".join(PackedStringArray(line)) if not line.is_empty() else "...", 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if _fb != null and not done:
		vb.add_child(_fb)   # above the tiles so a wrong tap is seen at once
	var first: Button = null
	for k in _order:
		var idx: int = k
		var t: Dictionary = tiles[idx]
		var gl := _g(str(t["glyph"]))
		var txt := ("%s  %s" % [gl, t["label"]]) if gl != "" else str(t["label"])
		var gd: Variant = t["gloss"]
		if gd is Dictionary and not (gd as Dictionary).is_empty():
			txt += "\n" + Loc.pick(gd)
		var b := _btn(txt, func(): if not _locked(): tap_order(step, idx), 72)
		b.disabled = done or _taken.has(idx)
		if _taken.has(idx):
			_tint(b, "ok")
		vb.add_child(b)
		if first == null and not b.disabled:
			first = b
	if done:
		_fb = UI.label(Loc.t("scr__tn_done"), 24, PAL.text_color("ok"))
		vb.add_child(_fb)
		vb.add_child(UI.label(Loc.t("scr__tn_full_" + step), 22, UI.RED))
		_bi(vb, SS.proverb()["note"], 19, UI.INK)
		_label_line(vb, str(SS.proverb()["label"]), str(SS.proverb()["confidence"]))
		_next_button(vb)
	else:
		_focus.call_deferred(first)


## Public for tests: tap tile `idx` of an ordering step. A wrong tap changes nothing but the message.
func tap_order(step: String, idx: int) -> bool:
	var ok := SS.order_ok(step, _taken, idx)
	if ok:
		_taken.append(idx)
	var keep := _taken.duplicate()
	_clear()
	_taken = keep
	_lock()
	if not ok:
		Sfx.play("lose")
		_fb = UI.label("✗ " + Loc.t("scr__tn_no"), 21, PAL.text_color("warn"))
	var vb := _page_head()
	_draw_order(vb, step)
	return ok


# -- sorter --

func _draw_sorter(vb: VBoxContainer, id: String) -> void:
	var e := SS.sorter_item(id)
	vb.add_child(UI.label(Loc.t("scr__sorter_h"), 24, UI.INDIGO))
	_bi(vb, e["text"], 23, UI.INK)
	vb.add_child(UI.label(Loc.t("scr__sorter_q"), 20, UI.INK))
	var first: Button = null
	for s in SS.SCRIPTS:
		var ss: String = s
		var b := _btn(Loc.t("scr__script_" + ss), func(): if not _locked(): answer_sorter(id, ss))
		if _answered:
			b.disabled = true
			if ss == str(e["answer"]):
				_tint(b, "ok")
			elif ss == str(_last.get("pick", "")):
				_tint(b, "bad")
		vb.add_child(b)
		if first == null:
			first = b
	if _answered:
		var r: Dictionary = _last
		if bool(r["ok"]):
			_fb = UI.label(Loc.t("scr__sorter_ok"), 24, PAL.text_color("ok"))
		else:
			_fb = UI.label(Loc.t("scr__sorter_no") % Loc.t("scr__script_" + str(e["answer"])), 24, PAL.text_color("bad"))
		vb.add_child(_fb)
		_bi(vb, e["why"], 20, UI.INK)
		if not bool(r["ok"]) and r["wrong"] is Dictionary and not (r["wrong"] as Dictionary).is_empty():
			vb.add_child(UI.label(Loc.t("scr__sorter_wrong_h"), 19, UI.INDIGO))
			_bi(vb, r["wrong"], 19, Color(UI.INK, 0.85))
		_label_line(vb, str(e["label"]), str(e["confidence"]))
		_sources(vb, e["source"])
		_next_button(vb)
	else:
		_focus.call_deferred(first)


func answer_sorter(id: String, pick: String) -> void:
	if _answered:
		return
	_last = SS.check_sorter(id, pick)
	_last["pick"] = pick
	_answered = true
	if int(_last["point"]) > 0:
		SS.award(_state, 1, "sorter:" + id)
		Sfx.play("win")
	else:
		Sfx.play("lose")
	_lock()
	var keep := true
	_clear()
	_answered = keep
	var vb := _page_head()
	_draw_sorter(vb, id)


# -- flow --

func _next() -> void:
	_pi += 1
	_order = []
	if _pi >= _pages.size():
		_room_done()
	else:
		_render()


func _room_done() -> void:
	SS.stamp(_state, _room)
	var best := _save_progress()
	_lock()
	_clear()
	Shell.finish(_body, {"won": true, "head": Loc.t("scr__room_" + _room), "seal": "best" if SS.finished(_state) else "done",
		"score": int(_state["score"]), "score_fmt": "%d/" + str(SS.max_score()), "best": Loc.t("scr__best") % [best, SS.max_score()],
		"stats": [Loc.t("scr__stamp")] + ([Loc.t("scr__all_stamps")] if SS.finished(_state) else []),
		"buttons": [[Loc.t("scr__to_hub"), func(): if not _locked(): show_hub(), "primary"]]})
