extends Control
## Title screen.

const Features := preload("res://src/core/features.gd")
const Platform := preload("res://src/core/platform.gd")
const Today := preload("res://src/core/today.gd")
const Suggest := preload("res://src/core/suggest.gd")
const SRS := preload("res://src/core/srs.gd")
const WebShare := preload("res://src/core/webshare.gd")
const Warmup := preload("res://src/core/warmup.gd")

var args: Dictionary = {}


func _ready() -> void:
	Sfx.music("menu")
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
	# wide enough for the three home cards side by side (3 x 232 + gaps) when the canvas has the room; else the strip scrolls
	left.custom_minimum_size = Vector2(716 if get_viewport_rect().size.x >= 1200.0 else 430, 0)
	root.add_child(left)
	var title := UI.label(Loc.t("game_title"), 84, UI.PAPER)
	title.add_theme_color_override("font_outline_color", UI.INK)
	title.add_theme_constant_override("outline_size", 18)
	left.add_child(title)
	var sub := UI.label(Loc.t("game_subtitle"), 28, UI.GOLD_TEXT)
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
	var rk := UI.label("%s: %s   •   %d/%d %s   •   %d/%d %s" % [Loc.t("rank_label"), Loc.t(rank_key), done_n, total_n, Loc.t("rank_eps"), (Save.d["codex"] as Array).size(), Data.codex.size(), Loc.t("rank_cards")], 18, UI.PAPER)  # wraps: at big text it would push the right column off screen
	rk.add_theme_color_override("font_outline_color", UI.INK)
	rk.add_theme_constant_override("outline_size", 6)
	left.add_child(rk)
	var has_progress: bool = (Save.get_v("done") as Dictionary).size() > 0 or Save.get_v("runs", 0) > 0
	# One obvious thing to press; the rest is quieter. Teacher / class tools live under Explore > For adults.
	var play := UI.primary(UI.button(Loc.t("btn_continue") if has_progress else Loc.t("btn_play"), _play, Vector2(0, 84)))
	play.add_theme_font_size_override("font_size", UI.fs(34))
	left.add_child(play)
	play.grab_focus.call_deferred()  # keyboard / gamepad start on the one obvious button
	if has_progress:
		var nx := Data.next_episode()
		var nl := UI.label(Loc.t("menu_next") % Loc.pick(nx.get("title", "")), 20, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
		nl.add_theme_color_override("font_outline_color", UI.INK)
		nl.add_theme_constant_override("outline_size", 6)
		left.add_child(nl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	left.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	left.add_child(row)
	for it in [[Loc.t("menu_pick"), func(): Fx.goto("journey", {"back": "menu"})], [Loc.t("hub_btn"), func(): Fx.goto("explore", {"back": "menu"})], [Loc.t("btn_settings"), func(): Fx.goto("settings", {"back": "menu"})]]:
		var b := UI.button(it[0], it[1], Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UI.fs(20))
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(b)
	if get_viewport_rect().size.y >= 540.0:  # tall screens only: phones in landscape keep the short menu
		load("res://src/ui/home_strip.gd").build(left)  # build() adds the strip to its parent itself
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
			Fx.goto("menu"), Vector2(70, 56))
		if Loc.lang == l:
			b.disabled = true
		lang_row.add_child(b)
	lang_row.add_child(UI.button(Loc.t("sr_btn"), func(): Fx.goto("search", {"back": "menu"}), Vector2(110, 56)))
	right.add_child(lang_row)
	if Features.SCHOOL and Save.in_class():  # a pupil who joined a lesson still gets a way back to it
		right.add_child(UI.button("%s: %s" % [Loc.t("cl_class_btn"), Save.get_v("class_lesson", "")], func(): Fx.goto("classroom", {"mode": "class"}), Vector2(330, 56)))
	if DisplayServer.get_name() != "headless":
		if Platform.can_fullscreen():
			right.add_child(UI.button(Loc.t("menu_full"), _fullscreen, Vector2(330, 56)))
		if Platform.install_mode() != "":
			right.add_child(UI.button(Loc.t("menu_install"), func():
				if not WebShare.install():
					Fx.main.toast(Loc.t("menu_install_na")), Vector2(330, 56)))
		if Platform.can_quit():
			right.add_child(UI.button(Loc.pick({"vi": "Thoát game", "en": "Quit game"}), func():
				Save.save()
				get_tree().quit(), Vector2(330, 56)))
	right.add_child(UI.button(Loc.t("sp_title"), func(): Fx.goto("surprise", {"back": "menu"}), Vector2(330, 64)))
	_home_cards(right)
	Warmup.start(self)  # idle time: pre-load the battle and a few big screens on a loader thread


func _fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


## One press = into the next lesson. First time: a short prologue (skippable), then lesson 1.
func _play() -> void:
	if Save.mark_seen("prologue"):
		Fx.goto("story", {"beats": "prologue", "then": "play_next"})
	else:
		Fx.goto("story", {"episode": str(Data.next_episode()["id"]), "beats": "intro", "then": "run"})


## Today-in-history banner (only when today has an event) and the "today's tip" card with the streak.
func _home_cards(right: VBoxContainer) -> void:
	var sc: Control = load("res://src/ui/season_card.gd").make()  # holiday card, only around a festival
	if sc:
		right.add_child(sc)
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
