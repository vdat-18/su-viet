extends Control
## "Mot ngay cua em o thoi xua": pick a role, walk through 5 moments of an ordinary day, choose among 3 actions.
## No score. Each choice shows what the sources say, a confidence label and how the same thing is today.
## Logic: src/core/day_in_life.gd. Data: src/data/day_in_life.json (AI draft, needs teacher review).
## Static screens only: no per-frame work, no tweens, no art loaded.
## Progress (Save): dil_done {role_id: true}, dil_runs (int).
## Args: back (scene to return to, default "explore"), role (open that role directly), seed (int, fixed order for tests).

const Shell := preload("res://src/ui/game_shell.gd")
const DIL := preload("res://src/core/day_in_life.gd")
const Palette := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _role := ""
var _mi := 0
var _picks: Array = []


func _ready() -> void:
	var content := Shell.open(self, Loc.t("dil_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("dil_intro")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if DIL.count() == 0:
		_body.add_child(UI.label(Loc.t("dil_empty"), 24, UI.RED))
		return
	if args.has("role") and not DIL.find(str(args["role"])).is_empty():
		start_role(str(args["role"]))
	else:
		show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var sheet := UI.panel(sc)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(sheet)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 64.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Text in the current language; the other language is added in smaller type in bilingual mode.
func _bi(vb: VBoxContainer, vi: String, en: String, size: int, col: Color) -> void:
	var main := vi if Loc.lang == "vi" else en
	vb.add_child(UI.label(main, size, col))
	if Loc.bilingual:
		var other := en if Loc.lang == "vi" else vi
		if other != "" and other != main:
			vb.add_child(UI.label(other, maxi(size - 3, 15), UI.INK_SOFT))


func _conf_color(c: String) -> Color:
	match c:
		"true": return Palette.text_color("ok")
		"disputed": return Palette.text_color("warn")
	return UI.INDIGO


func _conf_label(c: String) -> Label:
	var l := UI.label("[ %s ]" % Loc.t("dil_conf_" + c), 19, _conf_color(c))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ---- progress ------------------------------------------------------------------------------------

func _done_map() -> Dictionary:
	var d: Variant = Save.get_v("dil_done", {})
	return d if d is Dictionary else {}


func done_count() -> int:
	var m := _done_map()
	var n := 0
	for id in DIL.ids():
		if m.has(id):
			n += 1
	return n


func _mark_done(id: String) -> void:
	var m := _done_map()
	m[id] = true
	Save.set_v("dil_done", m)
	Save.set_v("dil_runs", int(Save.get_v("dil_runs", 0)) + 1)
	Save.save()


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	_role = ""
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 420.0
	list.add_theme_constant_override("separation", UI.S3)
	list.add_child(UI.heading(Loc.t("dil_pick_role"), UI.T_H3, UI.INDIGO))
	var done := _done_map()
	for r in DIL.roles():
		var rid := str(r["id"])
		var txt := "%s  (%s)" % [Loc.pick(r["name"]), Loc.pick(r["years"])]
		if done.has(rid):
			txt += "  " + Loc.t("dil_done_mark")
		list.add_child(_btn(txt, func(): start_role(rid), 72))
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	var n := done_count()
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("dil_intro")]), "best": Loc.t("dil_progress") % [n, DIL.count()] if n > 0 else "",
		"extra": room, "wide": true, "note": Loc.t("dil_note"), "seal": "best" if n >= DIL.count() else ""})


# ---- the walk ------------------------------------------------------------------------------------

func start_role(id: String) -> void:
	_role = id
	_mi = 0
	_picks = []
	_clear()
	var r := DIL.find(id)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.pick(r["name"]), 32, UI.RED))
	vb.add_child(UI.label(Loc.pick(r["years"]), 21, UI.INDIGO))
	vb.add_child(UI.label(Loc.pick(r["intro"]), 22, UI.INK))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(r["intro"], Loc.other()), 18, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("dil_scene_note"), 19, UI.GOLD_TEXT))
	var go := UI.primary(_btn(Loc.t("dil_begin"), func(): show_moment()))
	vb.add_child(go)
	vb.add_child(_btn(Loc.t("dil_to_roles"), func(): show_home(), 60))
	if get_viewport_rect().size.x >= 1100.0:
		vb.add_child(Shell.picture(["bg_hub", 0.42], Vector2(0, 208)))
	_focus.call_deferred(go)


func show_moment() -> void:
	_clear()
	var m := DIL.moment(_role, _mi)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("dil_moment_n") % [_mi + 1, DIL.MOMENTS], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.pick(m["time"]), 30, UI.RED))
	_bi(vb, str(m["scene"]["vi"]), str(m["scene"]["en"]), 23, UI.INK)
	vb.add_child(UI.label(Loc.t("dil_what_do"), 22, UI.GOLD_TEXT))
	var first: Button = null
	for ci in DIL.order(_seed, _role, _mi):
		var idx: int = int(ci)
		var c := DIL.choice(_role, _mi, idx)
		var b := _btn(Loc.pick(c), func(): choose(idx), 68)
		vb.add_child(b)
		if first == null:
			first = b
	_focus.call_deferred(first)


func choose(ci: int) -> void:
	if _role == "" or _picks.size() > _mi:
		return
	_picks.append(ci)
	_show_reveal()


func _show_reveal() -> void:
	_clear()
	var m := DIL.moment(_role, _mi)
	var picked: int = int(_picks[_mi])
	var vb := _scroll()
	vb.add_child(UI.label(Loc.pick(m["time"]), 28, UI.RED))
	var c := DIL.choice(_role, _mi, picked)
	vb.add_child(UI.label(Loc.t("dil_you_chose") % Loc.pick(c), 24, UI.INK))
	vb.add_child(UI.label(Loc.t("dil_then_h"), 21, UI.INDIGO))
	_bi(vb, str(c["why_vi"]), str(c["why_en"]), 22, UI.INK)
	vb.add_child(_conf_label(str(c["conf"])))
	var cd := DIL.card(str(c["card"]))
	if not cd.is_empty():
		vb.add_child(UI.label(Loc.t("dil_now_h"), 21, UI.INDIGO))
		_bi(vb, str(cd.get("now_vi", "")), str(cd.get("now_en", "")), 21, UI.INK)
	vb.add_child(UI.label(Loc.t("dil_others_h"), 20, UI.GOLD_TEXT))
	for ci in 3:
		if ci == picked:
			continue
		var o := DIL.choice(_role, _mi, ci)
		vb.add_child(UI.label("- " + Loc.pick(o), 20, UI.INK))
		var w := UI.label(Loc.pick({"vi": o["why_vi"], "en": o["why_en"]}), 18, UI.INK_SOFT)
		vb.add_child(w)
		vb.add_child(_conf_label(str(o["conf"])))
	var last := _mi + 1 >= DIL.MOMENTS
	var nb := UI.primary(_btn(Loc.t("dil_finish") if last else Loc.t("dil_next"), func(): _next(), 64))
	vb.add_child(nb)
	_focus.call_deferred(nb)


func _next() -> void:
	_mi += 1
	if _mi >= DIL.MOMENTS:
		show_summary()
	else:
		show_moment()


func show_summary() -> void:
	_mark_done(_role)
	_clear()
	var r := DIL.find(_role)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	for mi in _picks.size():
		var m := DIL.moment(_role, mi)
		var c := DIL.choice(_role, mi, int(_picks[mi]))
		vb.add_child(UI.label("%s: %s" % [Loc.pick(m["time"]), Loc.pick(c)], UI.T_BODY, UI.INK))
		vb.add_child(_conf_label(str(c["conf"])))
		var cd := DIL.card(str(c["card"]))
		if not cd.is_empty():
			vb.add_child(UI.label(Loc.t("dil_sum_today") % Loc.pick({"vi": cd.get("now_vi", ""), "en": cd.get("now_en", "")}), UI.T_CAPTION, UI.INK_SOFT))
	var s := DIL.summary(_role, _picks)
	Shell.finish(_body, {"won": true, "seal": "done", "head": Loc.t("dil_sum_title") + ": " + Loc.pick(r["name"]),
		"stats": [Loc.t("dil_sum_counts") % [s["true"], s["disputed"], s["recon"]], Loc.t("dil_sum_hint")],
		"body": UI.card(vb), "note": Loc.t("dil_note"),
		"buttons": [[Loc.t("dil_to_roles"), show_home, "quiet"], [Loc.t("dil_again"), func(): _seed += 1; start_role(_role), "primary", "Again"]]})
