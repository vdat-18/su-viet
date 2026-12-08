extends Control
## Classroom playtest viewer: per-episode table of tries / wins / losses / time / votes, CSV export, clear.
## Data lives in src/core/playtest.gd (own file, not the save). Args: back (scene to return to, default "menu").

const PT := preload("res://src/core/playtest.gd")
const CL := preload("res://src/ui/classroom.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _status: Label
var _confirm: Control


func _ready() -> void:
	var content := UI.page(self, Loc.t("plt_title"), str(args.get("back", "menu")))
	var intro := UI.label(Loc.t("plt_intro"), 18, Color(UI.INK, 0.75))
	intro.custom_minimum_size = Vector2(900, 0)
	content.add_child(intro)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	content.add_child(bar)
	bar.add_child(UI.button(Loc.t("plt_export"), _export, Vector2(200, 52)))
	bar.add_child(UI.button(Loc.t("plt_clear"), _ask_clear, Vector2(220, 52)))
	_confirm = HBoxContainer.new()
	_confirm.visible = false
	_confirm.add_theme_constant_override("separation", 12)
	content.add_child(_confirm)
	var q := UI.label(Loc.t("plt_confirm"), 20, UI.RED)
	q.custom_minimum_size = Vector2(560, 0)
	_confirm.add_child(q)
	_confirm.add_child(UI.button(Loc.t("plt_yes"), _do_clear, Vector2(120, 48)))
	_confirm.add_child(UI.button(Loc.t("plt_no"), func(): _confirm.visible = false, Vector2(120, 48)))
	_status = UI.label("", 18, UI.GREEN)
	_status.custom_minimum_size = Vector2(900, 0)
	content.add_child(_status)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	sc.add_child(_body)
	_fill()
	var cmd := OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
	if cmd.has("--playtest-test"):  # dev: export headless and print what was written
		_export()
		print("PLAYTEST ", _status.text.replace("\n", " / "))


func _label_of(kind: String, v: String) -> String:
	return Loc.t("plt_%s_%s" % [kind, v]) if v != "" else Loc.t("plt_none")


func _fill() -> void:
	for c in _body.get_children():
		c.queue_free()
	var data := PT.load_all()
	var rows: Array = []
	for ep in Data.episodes:  # episode order; ids no longer in the game are ignored
		if data.has(str(ep["id"])):
			rows.append(ep)
	if rows.is_empty():
		var e := UI.label(Loc.t("plt_empty"), 22)
		e.custom_minimum_size = Vector2(700, 0)
		_body.add_child(e)
		return
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 6)
	_body.add_child(g)
	for h in ["ep", "try", "win", "lose", "time", "diff", "fun"]:
		var hl := UI.label(Loc.t("plt_col_" + h), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
		if h == "ep":
			hl.custom_minimum_size = Vector2(330, 0)
		g.add_child(hl)
	var tt := 0
	var tw := 0
	var tl := 0
	for ep in rows:
		var d: Dictionary = data[str(ep["id"])]
		var n := int(d["attempts"])
		tt += n
		tw += int(d["wins"])
		tl += int(d["losses"])
		var title := UI.label(Loc.pick(ep.get("title", "")), 19, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		title.custom_minimum_size = Vector2(330, 0)
		title.clip_text = true
		g.add_child(title)
		for s in [str(n), str(int(d["wins"])), str(int(d["losses"])), str(int(round(float(d["seconds"]) / float(n)))) if n > 0 else "-",
				_label_of("diff", str(d["diff"])), _label_of("fun", str(d["fun"]))]:
			g.add_child(UI.label(s, 19, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var tot := UI.label(Loc.t("plt_total") % [tt, tw, tl], 21, UI.RED)
	tot.custom_minimum_size = Vector2(700, 0)
	_body.add_child(tot)


## Same delivery as the teacher report (CL.deliver): user://playtest.csv, or a download on the web.
func _export() -> void:
	var data := PT.load_all()
	var t := CL.csv_line(["episode_id", "episode", "attempts", "wins", "losses", "seconds_total", "seconds_avg", "difficulty_vote", "fun_vote"])
	for ep in Data.episodes:
		var id := str(ep["id"])
		if not data.has(id):
			continue
		var d: Dictionary = data[id]
		var n := int(d["attempts"])
		t += CL.csv_line([id, Loc.pick(ep.get("title", "")), n, d["wins"], d["losses"], d["seconds"],
			str(int(round(float(d["seconds"]) / float(n)))) if n > 0 else "", d["diff"], d["fun"]])
	_status.text = CL.deliver("playtest.csv", t)


func _ask_clear() -> void:
	_confirm.visible = true


func _do_clear() -> void:
	PT.clear()
	_confirm.visible = false
	_status.text = Loc.t("plt_cleared")
	_fill()
