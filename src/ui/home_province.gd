extends Control
## "Que em" (home province). Logic in src/core/home_province.gd, data in src/data/home_province.json.
##   home     progress badge, 34 provinces grouped by region (or the schematic map)
##   profile  "Ho so que huong": heritage, people, game places, old names, did-you-know facts
##   quiz     "Thu tai que em": 5 questions, 4 choices each
##   map      sketch map (vnmap.gd MapView), tap a dot to open a profile
## Static screens, no per-frame work. Save keys: hp_seen {id: true}, hp_home (id), hp_best {id: 0-5}.
## Args: back (scene, default "explore"), mode ("map"|"profile"|"quiz"|""), prov (province id), seed (int, tests).

const Shell := preload("res://src/ui/game_shell.gd")
const HP := preload("res://src/core/home_province.gd")
const VN := preload("res://src/ui/vnmap.gd")

var args: Dictionary = {}
var mode := ""
var prov := ""
var qs: Array = []
var qi := 0
var score := 0
var answered := false
var _body: VBoxContainer
var _host: VBoxContainer     # page content: the scroller, or the end card
var _main: ScrollContainer
var _end: Control
var _missed: Array = []      # [question, right answer] of this round
var _opts: Array[Button] = []
var _next_btn: Button
var _fb: Label


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("qe_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("qe_intro"), Loc.t("qe_map_tip")])})
	_host = content
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_main = sc
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	prov = str(args.get("prov", ""))
	match str(args.get("mode", "")):
		"map": show_map()
		"profile": show_profile(prov)
		"quiz": start_quiz(prov, int(args.get("seed", Time.get_ticks_usec())))
		_: show_home()


## The end card stands in place of the screen's own scroller.
func _drop_end() -> void:
	if _end != null:
		_host.remove_child(_end)
		_end.queue_free()
		_end = null
	_main.visible = true


func _clear() -> void:
	_drop_end()
	_opts.clear()
	_next_btn = null
	_fb = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map_of(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _wrap(text: String, size: int, col: Color = UI.INK) -> Label:
	var l := UI.label(text, size, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 60))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _pname(p: Dictionary) -> String:
	return Loc.pick({"vi": p["vi"], "en": p["en"]})


func _top_buttons() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	row.add_child(_btn(Loc.t("qe_btn_list"), show_home))
	row.add_child(_btn(Loc.t("qe_btn_map"), show_map))


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	mode = "home"
	if HP.provinces().is_empty():
		_body.add_child(UI.label(Loc.t("qe_empty_data"), 24, UI.RED))
		return
	_body.add_child(_wrap(Loc.t("qe_intro"), 24))
	_body.add_child(_wrap(Loc.t("qe_badge") % HP.seen_count(_map_of("hp_seen")), 24, UI.INDIGO))
	_top_buttons()
	var home := str(Save.get_v("hp_home", ""))
	if home != "" and not HP.province(home).is_empty():
		var hb := UI.primary(_btn(Loc.t("qe_home_is") % _pname(HP.province(home)), func(): show_profile(home)))
		_body.add_child(hb)
	var seen := _map_of("hp_seen")
	for r: String in HP.REGIONS:
		var list := HP.by_region(r)
		if list.is_empty():
			continue
		_body.add_child(_wrap(Loc.t("qe_region_" + r), 22, UI.RED))
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 10)
		fl.add_theme_constant_override("v_separation", 10)
		_body.add_child(fl)
		for p: Dictionary in list:
			var pid := str(p["id"])
			var b := UI.button(("* " if seen.get(pid, false) else "") + _pname(p), func(): show_profile(pid), Vector2(210, 56))
			b.name = "P_" + pid
			fl.add_child(b)
	_body.add_child(_wrap(Loc.t("qe_draft"), 18, UI.INK_SOFT))


# ---- profile -------------------------------------------------------------------------------------

func _section(title: String) -> VBoxContainer:
	_body.add_child(_wrap(title, 26, UI.RED))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_body.add_child(v)
	return v


func _line(v: VBoxContainer, text: String, size: int = 21, col: Color = UI.INK) -> void:
	v.add_child(_wrap(text, size, col))


func show_profile(pid: String) -> void:
	_clear()
	mode = "profile"
	var p := HP.province(pid)
	if p.is_empty():
		show_home()
		return
	prov = pid
	var seen := _map_of("hp_seen").duplicate()
	seen[pid] = true
	Save.set_v("hp_seen", seen)
	_body.add_child(UI.label(_pname(p), 38, UI.INK))
	var kind := Loc.t("qe_kind_" + str(p["kind"]))
	var lang := "vi" if Loc.lang == "vi" else "en"
	var merged := HP.merged_names(p, lang)
	if merged.size() > 0:
		_body.add_child(_wrap("%s. %s" % [kind, Loc.t("qe_merged") % ", ".join(PackedStringArray(merged))], 20, UI.INDIGO))
	else:
		_body.add_child(_wrap("%s. %s" % [kind, Loc.t("qe_unchanged")], 20, UI.INDIGO))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	row.add_child(UI.primary(_btn(Loc.t("qe_btn_quiz"), func(): start_quiz(pid, Time.get_ticks_usec()))))
	row.add_child(_btn(Loc.t("qe_btn_map"), func(): show_map(pid)))
	var mark := _btn(Loc.t("qe_marked") if Save.get_v("hp_home", "") == pid else Loc.t("qe_btn_mark"), func():
		Save.set_v("hp_home", pid)
		show_profile(pid))
	mark.name = "MarkHome"
	_body.add_child(mark)
	var best: int = int(_map_of("hp_best").get(pid, 0))
	if best > 0:
		_body.add_child(_wrap(Loc.t("qe_best") % best, 19, UI.INK_SOFT))
	if HP.count_of(pid) == 0:
		_body.add_child(_wrap(Loc.t("qe_empty"), 24, UI.RED))
	var her := HP.heritage_of(pid)
	if her.size() > 0:
		var v := _section(Loc.t("qe_sec_heritage"))
		for s: Dictionary in her:
			_line(v, "%s  (%s)" % [Loc.pick(s["name"]), Loc.pick(s["era_text"])], 22)
			_line(v, Loc.pick(s["what"]), 19, UI.INK_SOFT)
	var ppl := HP.people_of(pid)
	if ppl.size() > 0:
		var v := _section(Loc.t("qe_sec_people"))
		for x: Dictionary in ppl:
			_line(v, _pname(x), 22)
			var tmpl := "qe_born" if x["rel"] == "born" else "qe_home"
			_line(v, Loc.t(tmpl) % Loc.pick(x["born"]), 19, UI.INK_SOFT)
	var evs := HP.events_of(pid)
	if evs.size() > 0:
		var v := _section(Loc.t("qe_sec_events"))
		for e: Dictionary in evs:
			var pl: Dictionary = e["place"]
			_line(v, Loc.pick(pl["name"]), 22)
			_line(v, Loc.pick(pl["clue"]), 19, UI.INK_SOFT)
			var titles: Array = []
			for ep: Dictionary in e["episodes"]:
				if ep["title"] is Dictionary:
					titles.append(Loc.pick(ep["title"]))
			if titles.size() > 0:
				_line(v, Loc.t("qe_ep") % ", ".join(PackedStringArray(titles)), 18, UI.INDIGO)
	var olds := HP.old_names_of(pid)
	if olds.size() > 0:
		var v := _section(Loc.t("qe_sec_names"))
		for it: Dictionary in olds:
			_line(v, "%s: %s" % [Loc.pick(it["old"]), Loc.pick(it["what"])], 20)
	var facts := HP.facts_of(pid)
	if facts.size() > 0:
		var v := _section(Loc.t("qe_sec_facts"))
		for f: Dictionary in facts:
			_line(v, Loc.pick(f), 21)
			_line(v, Loc.t("qe_sources") % "; ".join(PackedStringArray(f["sources"])), 16, UI.INK_SOFT)
	_body.add_child(_wrap(Loc.t("qe_draft"), 18, UI.INK_SOFT))


# ---- map -----------------------------------------------------------------------------------------

func show_map(selected: String = "") -> void:
	_clear()
	mode = "map"
	_body.add_child(_wrap(Loc.t("qe_map_title"), 24))
	_body.add_child(_wrap(Loc.t("qe_map_tip"), 18, UI.INK_SOFT))
	_top_buttons()
	var m := VN.MapView.new()
	m.view = "all"
	m.custom_minimum_size = Vector2(0, 520)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pts: Array = []
	var legend: Array = []
	var i := 0
	for p: Dictionary in HP.provinces():
		i += 1
		pts.append({"id": p["id"], "lat": p["lat"], "lon": p["lon"], "text": str(i), "tip": _pname(p)})
		legend.append("%d. %s" % [i, _pname(p)])
	m.places = pts
	m.selected = selected
	m.picked.connect(show_profile)
	m.zoom_wanted.connect(func(v: String):
		m.view = v
		m.rebuild())
	_body.add_child(m)
	if selected != "":
		var p := HP.province(selected)
		_body.add_child(_wrap("%s: %s" % [_pname(p), Loc.t("qe_map_pos") % [p["lat"], p["lon"]]], 20, UI.INDIGO))
	_body.add_child(_wrap("  ".join(PackedStringArray(legend)), 17, UI.INK_SOFT))
	m.rebuild.call_deferred()


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz(pid: String, seed_value: int) -> void:
	prov = pid
	qs = HP.quiz(pid, seed_value)
	qi = 0
	score = 0
	_missed.clear()
	_show_question()


func _show_question() -> void:
	_clear()
	mode = "quiz"
	answered = false
	if qi >= qs.size():
		_finish()
		return
	var q: Dictionary = qs[qi]
	_body.add_child(_wrap(Loc.t("qe_quiz_head") % [qi + 1, qs.size()], 22, UI.INDIGO))
	_body.add_child(_wrap(_stem(q), 28))
	for i in q["options"].size():
		var o: Dictionary = q["options"][i]
		var b := _btn("%d. %s" % [i + 1, Loc.pick(o["text"])], func(): answer(i))
		b.name = "Opt%d" % i
		_body.add_child(b)
		_opts.append(b)
	_fb = _wrap("", 22)
	_body.add_child(_fb)
	_next_btn = UI.primary(_btn(Loc.t("qe_btn_next"), func():
		qi += 1
		_show_question()))
	_next_btn.visible = false
	_body.add_child(_next_btn)
	_opts[0].grab_focus.call_deferred()


func _stem(q: Dictionary) -> String:
	if q["kind"] == "where":
		return Loc.t("qe_q_where") % Loc.pick(q["stem"])
	return Loc.t("qe_q_which") % _pname(HP.province(prov))


func answer(i: int) -> bool:
	if answered or mode != "quiz" or qi >= qs.size():
		return false
	answered = true
	var q: Dictionary = qs[qi]
	var ok: bool = q["options"][i]["ok"]
	if ok:
		score += 1
	var right: Dictionary = q["options"][q["answer"]]
	if not ok:
		_missed.append("%s %s" % [_stem(q), Loc.pick(right["text"])])
	_fb.text = Loc.t("qe_right") if ok else Loc.t("qe_wrong") % Loc.pick(right["text"])
	_fb.add_theme_color_override("font_color", UI.GREEN if ok else UI.RED)
	for b in _opts:
		b.disabled = true
	_next_btn.visible = true
	_next_btn.grab_focus()
	return true


func _finish() -> void:
	mode = "done"
	var best := _map_of("hp_best").duplicate()
	var fresh := score > int(best.get(prov, 0))
	if fresh:
		best[prov] = score
		Save.set_v("hp_best", best)
	var top := int(best.get(prov, 0))
	_main.visible = false
	_end = Shell.finish(_host, {"won": score * 2 > qs.size(), "head": _pname(HP.province(prov)),
		"score": score, "score_fmt": "%d/" + str(qs.size()), "best": Loc.t("qe_best") % top if top > 0 else "", "new_best": fresh,
		"stats": [Loc.t("qe_score") % [score, qs.size()]], "learn": _missed, "note": Loc.t("qe_draft"),
		"buttons": [[Loc.t("qe_btn_profile"), func(): show_profile(prov), "quiet"],
			[Loc.t("qe_btn_again"), func(): start_quiz(prov, Time.get_ticks_usec()), "primary"]]}).get_parent()
