extends Control
## Title screen.

const CL := preload("res://src/ui/classroom.gd")
const Today := preload("res://src/core/today.gd")
const Suggest := preload("res://src/core/suggest.gd")
const SRS := preload("res://src/core/srs.gd")

var args: Dictionary = {}


func _ready() -> void:
	Sfx.music("menu")
	CL.ensure_strings()
	var bg := UI.tex_rect("title")
	UI.full(bg)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.05, 0.02, 0.38)
	UI.full(shade)
	add_child(shade)
	var m := MarginContainer.new()
	UI.full(m)
	m.add_theme_constant_override("margin_left", 60)
	m.add_theme_constant_override("margin_top", 40)
	m.add_theme_constant_override("margin_bottom", 36)
	m.add_theme_constant_override("margin_right", 60)
	add_child(m)
	var root := HBoxContainer.new()
	m.add_child(root)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.custom_minimum_size = Vector2(430, 0)
	root.add_child(left)
	var title := UI.label(Loc.t("game_title"), 84, UI.PAPER)
	title.add_theme_color_override("font_outline_color", UI.INK)
	title.add_theme_constant_override("outline_size", 18)
	left.add_child(title)
	var sub := UI.label(Loc.t("game_subtitle"), 28, UI.GOLD)
	sub.add_theme_color_override("font_outline_color", UI.INK)
	sub.add_theme_constant_override("outline_size", 10)
	left.add_child(sub)
	# scholar rank from progress (real titles of the old examination system)
	var done_n := (Save.get_v("done") as Dictionary).size()
	var total_n := Data.episodes.size()
	var rank_key := "rank_0"
	for th in [[total_n, "rank_4"], [15, "rank_3"], [8, "rank_2"], [3, "rank_1"]]:
		if done_n >= int(th[0]):
			rank_key = str(th[1])
			break
	var rk := UI.label("%s: %s   •   %d/%d %s   •   %d/%d %s" % [Loc.t("rank_label"), Loc.t(rank_key), done_n, total_n, Loc.t("rank_eps"), (Save.d["codex"] as Array).size(), Data.codex.size(), Loc.t("rank_cards")], 18, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	rk.add_theme_color_override("font_outline_color", UI.INK)
	rk.add_theme_constant_override("outline_size", 6)
	left.add_child(rk)
	var has_progress: bool = (Save.get_v("done") as Dictionary).size() > 0 or Save.get_v("runs", 0) > 0
	left.add_child(UI.primary(UI.button(Loc.t("btn_continue") if has_progress else Loc.t("btn_play"), _play, Vector2(0, 62))))
	left.add_child(UI.button(Loc.t("btn_timeline"), func(): Fx.goto("timeline"), Vector2(0, 56)))
	left.add_child(UI.button(Loc.t("daily_btn"), func(): Fx.goto("daily", {"back": "menu"}), Vector2(0, 56)))
	left.add_child(UI.button(Loc.t("hub_btn"), func(): Fx.goto("explore", {"back": "menu"}), Vector2(0, 56)))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	left.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var bs := UI.button(Loc.t("btn_settings"), func(): Fx.goto("settings", {"back": "menu"}))
	var bt := UI.button(Loc.t("btn_teacher"), func(): Fx.goto("teacher"))
	for b in [bs, bt]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	left.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	root.add_child(right)
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 6)
	for l in ["vi", "en"]:
		var b := UI.button(l.to_upper(), func():
			Loc.set_language(l)
			Save.set_v("lang", l)
			Fx.goto("menu"), Vector2(70, 46))
		if Loc.lang == l:
			b.disabled = true
		lang_row.add_child(b)
	right.add_child(lang_row)
	# Classroom is the main use: a big, easy-to-find button. In a lesson it shows the lesson code.
	var in_class := Save.in_class()
	var join := UI.button(("%s: %s" % [Loc.t("cl_class_btn"), Save.get_v("class_lesson", "")]) if in_class else Loc.t("cl_join_btn"),
		func(): Fx.goto("classroom", {"mode": "class" if in_class else "join"}), Vector2(330, 76))
	join.add_theme_font_size_override("font_size", UI.fs(28))
	join.add_theme_stylebox_override("normal", UI.box(UI.GOLD, UI.INK, 14, 4, 16))
	join.add_theme_stylebox_override("hover", UI.box(UI.GOLD.lightened(0.15), UI.RED, 14, 4, 16))
	join.add_theme_stylebox_override("pressed", UI.box(UI.GOLD.darkened(0.1), UI.RED, 14, 4, 16))
	join.add_theme_color_override("font_pressed_color", UI.INK)  # theme's paper-white text is unreadable on gold
	right.add_child(join)
	_home_cards(right)
	var foot := UI.label(Loc.t("draft_notice"), 16, UI.PAPER)
	foot.add_theme_color_override("font_outline_color", UI.INK)
	foot.add_theme_constant_override("outline_size", 6)
	foot.custom_minimum_size = Vector2(300, 0)
	right.add_child(foot)
	var ver := UI.label("v0.2 - Godot 4.7", 14, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	ver.position = Vector2(1120, 694)
	add_child(ver)


func _play() -> void:
	if Save.mark_seen("prologue"):
		Fx.goto("story", {"beats": "prologue", "then": "timeline"})
	else:
		Fx.goto("timeline")


## Today-in-history banner (only when today has an event) and the "today's tip" card with the streak.
func _home_cards(right: VBoxContainer) -> void:
	var evs := Today.todays_events()
	if not evs.is_empty():
		var b := UI.button("%s\n%s" % [Loc.t("hm_today_head"), Today.banner_text(evs)], func(): Fx.goto("today", {"back": "menu"}), Vector2(330, 64))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(17))
		right.add_child(b)
	var ids: Array = []
	for ep in Data.episodes:
		ids.append(str(ep["id"]))
	var day := SRS.day_number()
	var sv: Dictionary = Save.d
	var sg := Suggest.suggest(sv, {"day": day, "due": SRS.due_count(day), "episodes": ids})
	var fmt: Array = (sg["fmt"] as Array).duplicate()
	if sg["label_key"] == "hm_s_episode" and not fmt.is_empty():
		fmt[0] = Loc.pick(Data.episode(str(fmt[0])).get("title", fmt[0]))
	var text := Loc.t(str(sg["label_key"]))
	if not fmt.is_empty():
		text = text % fmt
	var st := Suggest.streak(sv, day)
	if st > 0:
		text += "\n" + Loc.t("hm_streak") % st
	var card := UI.button("%s\n%s" % [Loc.t("hm_tip_head"), text], func(): Fx.goto(str(sg["route"]), sg["args"]), Vector2(330, 64))
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_theme_font_size_override("font_size", UI.fs(17))
	right.add_child(card)
