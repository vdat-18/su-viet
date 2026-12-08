extends Control
## End-of-run summary with a short "what you just played, in history" recap.

var args: Dictionary = {}


func _ready() -> void:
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
	var st := ""
	for i in 3:
		st += "* " if i < stars else "- "
	lv.add_child(UI.label(st, 44, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	for line in [
		"%s: %d" % [Loc.t("res_kills"), int(args.get("kills", 0))],
		"%s: %d" % [Loc.t("res_stuck"), int(args.get("stuck_kills", 0))],
		"%s: %d/%d" % [Loc.t("res_quiz"), int(args.get("quiz_right", 0)), int(args.get("quiz_total", 0))],
		"%s: +%d" % [Loc.t("hud_merit"), int(args.get("merit", 0))],
		"%s: %d s" % [Loc.t("res_time"), int(args.get("time", 0))],
	]:
		lv.add_child(UI.label(line, 22))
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
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	right.add_child(btns)
	btns.add_child(UI.button(Loc.t("btn_retry"), func(): Fx.goto("run", {"episode": ep["id"]}), Vector2(170, 54)))
	btns.add_child(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline", "episode": ep["id"]}), Vector2(150, 54)))
	btns.add_child(UI.button(Loc.t("btn_tutor"), func(): Fx.goto("tutor", {"back": "timeline"}), Vector2(180, 54)))
	btns.add_child(UI.button(Loc.t("btn_timeline"), func(): Fx.goto("timeline"), Vector2(200, 54)))
