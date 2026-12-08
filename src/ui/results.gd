extends Control
## End-of-run summary with a short "what you just played, in history" recap.
## In classroom mode it also shows the result code the student gives to the teacher.

const CL := preload("res://src/ui/classroom.gd")
const Badges := preload("res://src/core/badges.gd")

var args: Dictionary = {}


func _ready() -> void:
	CL.ensure_strings()
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--demo-class"):  # dev screenshot: a won battle inside a pretend lesson
		CL.demo_state(self)
		args = {"episode": Data.episodes[2]["id"], "win": true, "stars": 3, "kills": 40, "quiz_right": 3, "quiz_total": 3,
			"merit": 120, "time": 300, "bonus": true, "side": "(demo)"}
	var win: bool = bool(args.get("win", false))
	Sfx.music("story")
	var ep := Data.episode(str(args.get("episode", "")))
	var content := UI.page(self, Loc.t("results_win") if win else Loc.t("results_lose"), "timeline")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(hb)
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	hb.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	var pic := UI.tex_rect("p_ong_su")
	pic.custom_minimum_size = Vector2(0, 200)
	lv.add_child(pic)
	var stars := int(args.get("stars", 0))
	lv.add_child(UI.stars(stars, 46.0))
	for line in [
		"%s: %d" % [Loc.t("res_kills"), int(args.get("kills", 0))],
		"%s: %d" % [Loc.t("res_stuck"), int(args.get("stuck_kills", 0))],
		"%s: %d/%d" % [Loc.t("res_quiz"), int(args.get("quiz_right", 0)), int(args.get("quiz_total", 0))],
		"%s: +%d" % [Loc.t("hud_merit"), int(args.get("merit", 0))],
		"%s: %d s" % [Loc.t("res_time"), int(args.get("time", 0))],
	]:
		lv.add_child(UI.label(line, 22))
	if bool(args.get("bonus", false)):  # side objective done (run.gd: won battle + side.done())
		lv.add_child(UI.label("%s: %s ✓" % [Loc.t("res_side_done"), str(args.get("side", ""))], 21, UI.GREEN))
	if bool(args.get("helper", false)):  # adaptive help was on (src/game/run.gd); shown so it is never silent
		lv.add_child(UI.label(Loc.t("helper_used"), 19, UI.INDIGO))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)
	var rp := PanelContainer.new()
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rp)
	var sc := ScrollContainer.new()
	rp.add_child(sc)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 10)
	sc.add_child(rv)
	if args.has("quiz_total"):  # real runs only: announce badges once
		Badges.ensure_strings()
		for id in Badges.take_new():
			rv.add_child(UI.label("★ %s %s - %s" % [Loc.t("album_new_badge"), Loc.t("badge_" + id), Loc.t("badge_%s_d" % id)], 22, UI.RED))
	var read: Array = args.get("scrolls", [])
	if not read.is_empty():
		rv.add_child(UI.label(Loc.t("res_learned"), 26, UI.GREEN))
		for id in read:
			var c: Dictionary = Data.codex.get(str(id), {})
			if c.is_empty():
				continue
			var lt := UI.rich("[b]" + Loc.pick(c.get("title", "")) + "[/b]  " + UI.kind_badge(str(c.get("kind", "true"))) + "
" + Loc.pick(c.get("body", "")), 19)
			lt.custom_minimum_size = Vector2(640, 0)
			rv.add_child(lt)
	rv.add_child(UI.label(Loc.t("recap_title"), 28, UI.RED))
	var recap: Array = ep.get("recap", [])
	for r in recap:
		var rt := UI.rich("• " + Loc.both(r), 21)
		rt.custom_minimum_size = Vector2(640, 0)
		rv.add_child(rt)
	if not win:
		rv.add_child(UI.label(Loc.t("tips_title"), 24, UI.INDIGO))
		for tip in ep.get("tips", []):
			var tt := UI.rich("• " + Loc.both(tip), 20)
			tt.custom_minimum_size = Vector2(640, 0)
			rv.add_child(tt)
	var cards: Array = []
	for c in ep.get("codex", []):
		if Save.has_codex(c["id"]):
			cards.append(c)
	rv.add_child(UI.label("%s: %d/%d" % [Loc.t("codex_unlocked"), cards.size(), (ep.get("codex", []) as Array).size()], 22, UI.GREEN))
	# classroom: one result code per finished battle of a lesson episode
	var entry := CL.result_for_run(args) if args.has("quiz_total") else {}
	if not entry.is_empty():
		right.add_child(CL.code_panel(entry))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	right.add_child(btns)
	btns.add_child(UI.button(Loc.t("btn_retry"), func(): Fx.goto("run", {"episode": ep["id"]}), Vector2(170, 54)))
	btns.add_child(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline", "episode": ep["id"]}), Vector2(150, 54)))
	btns.add_child(UI.button(Loc.t("btn_tutor"), func(): Fx.goto("tutor", {"back": "timeline"}), Vector2(180, 54)))
	btns.add_child(UI.button(Loc.t("btn_timeline"), func(): Fx.goto("timeline"), Vector2(200, 54)))
