extends Control
## End-of-run summary with a short "what you just played, in history" recap.
## In classroom mode it also shows the result code the student gives to the teacher.

const StoryBridge := preload("res://src/core/story_bridge.gd")
const CL := preload("res://src/ui/classroom.gd")
const Badges := preload("res://src/core/badges.gd")
const PT := preload("res://src/core/playtest.gd")
const WebShare := preload("res://src/core/webshare.gd")
const Goals := preload("res://src/core/goals_logic.gd")
const Diff := preload("res://src/core/difficulty.gd")
const Mastery := preload("res://src/core/mastery_logic.gd")
const Objectives := preload("res://src/game/objectives.gd")

const GUARD_MS := 900  # Space is also the dash key: a player still dashing must not skip this screen
const REPRESS_MS := 400
const LOSS_LINES := 3  # per cause, keys lv_<cause>_<n> in data/ui/loss_voices.json
## historical people who speak in battle or story: a made-up encouragement is never put in their mouths
const NOT_COMPANIONS := ["ong_su", "ngo_quyen", "hoang_thao"]

var args: Dictionary = {}
var _guard_until := 0


## ui_accept (Space, Enter, gamepad A) is swallowed for a moment; a press or a held key in that time starts a
## shorter wait, so it only counts after the player lets go. No _process: this screen stays idle.
func _input(event: InputEvent) -> void:
	if not event.is_action("ui_accept"):
		return
	var now := Time.get_ticks_msec()
	if now >= _guard_until:
		return
	if event.is_pressed():
		_guard_until = maxi(_guard_until, now + REPRESS_MS)
	get_viewport().set_input_as_handled()


func _ready() -> void:
	_guard_until = Time.get_ticks_msec() + GUARD_MS
	CL.ensure_strings()
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--demo-class"):  # dev screenshot: a won battle inside a pretend lesson
		CL.demo_state(self)
		args = {"episode": Data.episodes[2]["id"], "win": true, "stars": 3, "kills": 40, "quiz_right": 3, "quiz_total": 3,
			"merit": 120, "time": 300, "bonus": true, "side": "(demo)"}
	var win: bool = bool(args.get("win", false))
	# classroom playtest: one finished real battle = one attempt (own file, see core/playtest.gd); not for the dev demo
	var counted: bool = args.has("quiz_total") and str(args.get("side", "")) != "(demo)" and Data.episode(str(args.get("episode", ""))).size() > 0
	if counted:
		counted = PT.record_run(str(args.get("episode", "")), bool(args.get("win", false)), int(args.get("time", 0)))
	Music.play("win" if win else "lose")
	var goals := _goals()  # also stores the seals
	var mastered := _mastery()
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
	# a won skill goal leaves a permanent mark for this episode
	if bool(args.get("bonus", false)) and args.has("quiz_total") and Objectives.add_mark(str(args.get("episode", "")), Objectives.last_skill):
		Save.save()
		lv.add_child(UI.label("★ " + Loc.t("skg_mark_new"), 20, UI.RED))
	if bool(args.get("helper", false)):  # adaptive help was on (src/game/run.gd); shown so it is never silent
		lv.add_child(UI.label(Loc.t("helper_used"), 19, UI.INDIGO))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)
	var rp := PanelContainer.new()
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rp)
	if win:  # under the scrolling recap, so the link to the next lesson is seen without scrolling
		var teaser := UI.label(Loc.t("sl_next") + ": " + StoryBridge.next(str(ep.get("id", ""))), 20, UI.INDIGO)
		teaser.custom_minimum_size = Vector2(640, 0)
		right.add_child(UI.panel(teaser))
	var sc := ScrollContainer.new()
	rp.add_child(sc)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 10)
	sc.add_child(rv)
	sc.custom_minimum_size = Vector2(0, 96)  # the goals stay readable even with the class code under them
	var shop_in_goals := false
	var voice := _fate_block(ep) if win else _loss_block(ep)
	if voice != null:  # inside the scroller, so the buttons never move
		rv.add_child(voice)
	if not goals.is_empty():  # first thing above the recap; it scrolls with it, so the buttons never move
		rv.add_child(_goals_block(goals))
		shop_in_goals = goals.any(func(g): return g["action"] == "shop")
	var again_block := _look_again(args.get("missed", []))
	if again_block != null:
		rv.add_child(again_block)
	if args.has("quiz_total"):  # real runs only: announce badges once
		Badges.ensure_strings()
		for id in Badges.take_new():
			rv.add_child(UI.label("★ %s %s - %s" % [Loc.t("album_new_badge"), Loc.t("badge_" + id), Loc.t("badge_%s_d" % id)], 22, UI.RED))
	for id: String in mastered:
		rv.add_child(UI.label("★ " + Loc.t("mst_new") % [Loc.t("w_" + _weapon()), Loc.t("mst_m_" + id)], 22, UI.RED))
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
	if args.has("quiz_total"):  # real runs only: one more verbatim card sentence to leave with
		rv.add_child(preload("res://src/ui/tip_card.gd").make())
	_pass_drags(rv)
	# classroom: one result code per finished battle of a lesson episode
	var entry := CL.result_for_run(args) if args.has("quiz_total") else {}
	if not entry.is_empty():
		right.add_child(CL.code_panel(entry))
	if counted:
		right.add_child(_feedback_row(str(args.get("episode", ""))))
	var btns := HFlowContainer.new()  # wraps to a second row when the share button is there
	btns.add_theme_constant_override("h_separation", 10)
	btns.add_theme_constant_override("v_separation", 8)
	right.add_child(btns)
	# One obvious next step: after a win the next lesson, after a loss another try.
	var nxt: Dictionary = Data.next_episode(str(ep["id"])) if win else {}
	if not nxt.is_empty():
		btns.add_child(UI.primary(UI.button(Loc.t("btn_next_ep") + " >", func(): Fx.goto("story", {"episode": str(nxt["id"]), "beats": "intro", "then": "run"}), Vector2(220, 56))))
	var again := {"episode": ep["id"]}
	var played := str(args.get("difficulty", ""))
	if played != "" and played != Diff.current():  # started from a "try Hard" button: retry the same way
		again["difficulty"] = played
	var retry := UI.button(Loc.t("btn_retry"), func(): Fx.goto("run", again), Vector2(150, 56))
	btns.add_child(UI.primary(retry) if nxt.is_empty() else retry)
	# the main action holds the first focus (after keynav's own deferred pick)
	var main_btn: Button = btns.get_child(0) if not nxt.is_empty() else retry
	main_btn.grab_focus.call_deferred()
	if args.has("quiz_total") and not shop_in_goals and Goals.shop_offer(Data.perms, _snapshot()).get("affordable", false):
		btns.add_child(UI.button(Loc.t("btn_shop"), func(): Fx.goto("shop"), Vector2(120, 56)))
	if win:
		btns.add_child(UI.button(Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline", "episode": ep["id"]}), Vector2(130, 56)))
	else:
		btns.add_child(UI.button(Loc.t("btn_tutor"), func(): Fx.goto("tutor", {"back": "timeline"}), Vector2(180, 56)))
	btns.add_child(UI.button(Loc.t("btn_timeline"), func(): Fx.goto("timeline"), Vector2(170, 56)))
	if WebShare.available():  # web only: keep a picture of this result
		btns.add_child(UI.button(Loc.t("wg_shot_btn"), func():
			if preload("res://src/core/webshot.gd").save_png_web():
				Fx.main.toast(Loc.t("wg_shot_done")), Vector2(150, 56)))
	if win and WebShare.available():  # web only: phone share sheet, or copy
		btns.add_child(UI.button(Loc.t("share_btn"), func():
			var how := WebShare.share(Loc.t("share_text") % [Loc.pick(ep.get("title", "")), int(args.get("stars", 0))])
			if how == "copied":
				Fx.main.toast(Loc.t("share_copied"), UI.GREEN), Vector2(130, 56)))


## A finger swipe that starts on a card or a text must reach the scroller; buttons keep their own input.
func _pass_drags(n: Node) -> void:
	if n is Control and not n is BaseButton and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for child in n.get_children():
		_pass_drags(child)


## The quiz questions missed in this battle: question, right answer and the explanation; null when there is none.
func _look_again(ids: Array) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	for q: Dictionary in Data.quiz:
		if not ids.has(str(q.get("id", ""))):
			continue
		var choices: Array = q.get("choices", [])
		var i := int(q.get("answer", 0))
		if i < 0 or i >= choices.size():
			continue
		var right := Loc.both(choices[i]).replace("[i]", "").replace("[/i]", "")
		var rt := UI.rich("[b]%s[/b]\n[color=#3f6b3a]✔ %s[/color]\n%s" % [Loc.both(q.get("q", "")), right, Loc.both(q.get("explain", ""))], 20)
		rt.custom_minimum_size = Vector2(640, 0)
		vb.add_child(rt)
	if vb.get_child_count() == 0:
		vb.free()
		return null
	var head := UI.label(Loc.t("lm_look_again"), 26, UI.INDIGO)
	vb.add_child(head)
	vb.move_child(head, 0)
	return vb


## The episode's made-up companion {who, name}, from its battle barks, then its story; Ông Sử when it has none.
static func companion(ep: Dictionary) -> Dictionary:
	var lines: Array = []
	for list: Array in (ep.get("barks", {}) as Dictionary).values():
		lines.append_array(list)
	lines.append_array(ep.get("intro", []))
	lines.append_array(ep.get("outro", []))
	var names: Dictionary = Data.guide.get("names", {})
	for b: Dictionary in lines:
		var who := str(b.get("who", "ong_su"))
		if not NOT_COMPANIONS.has(who):
			return {"who": who, "name": b.get("name", names.get(who, ""))}
	return {"who": "ong_su", "name": names.get("ong_su", "Ông Sử")}


## String key of the encouragement for a loss cause ("" = the battle was left); n rotates the lines.
static func loss_key(cause: String, n: int) -> String:
	var c := cause if Goals.CAUSES.has(cause) else "other"
	return "lv_%s_%d" % [c, posmod(n, LOSS_LINES) + 1]


## After a win: what happened to the commander, word for word from commanders.json; null without an entry.
func _fate_block(ep: Dictionary) -> Control:
	if ep.is_empty():
		return null
	var c := Mastery.commander(ep, Mastery.facts())
	if c.is_empty() or (c["fate"] as Dictionary).is_empty():
		return null
	return _voice_panel("", "[b]%s: %s[/b]  %s\n%s" % [Loc.t("lv_fate"), Loc.pick(c["name"]),
		UI.kind_badge(str(c["fate_kind"])), Loc.both(c["fate"])])


## After a loss: one line from the companion, marked as game dialogue (no history, no blame).
func _loss_block(ep: Dictionary) -> Control:
	if ep.is_empty():
		return null
	var who := companion(ep)
	var key := loss_key(str(args.get("cause", "")), int(Save.get_v("deaths", 0)))  # run.gd counts each loss
	return _voice_panel(str(who["who"]), "[b]%s[/b]  %s · %s\n%s" % [Loc.pick(who["name"]),
		UI.kind_badge("fiction"), Loc.t("lv_game_line"), Loc.both(Loc._ui.get(key, {}))])


func _voice_panel(who: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(640, 0)
	if who != "" and Fx.tex("p_" + who) != null:
		var pic := UI.tex_rect("p_" + who)
		pic.custom_minimum_size = Vector2(72, 72)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(pic)
	var rt := UI.rich(text, 21)
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rt)
	return UI.panel(row)


func _snapshot() -> Dictionary:
	var adapt: Variant = Save.get_v("adapt", {})  # run.gd _adapt_record: losses in a row per episode
	var entry: Variant = (adapt as Dictionary).get(str(args.get("episode", ""))) if adapt is Dictionary else null
	var losses := int((entry as Dictionary).get("losses", 0)) if entry is Dictionary else 0
	return {"losses": losses, "merit": int(Save.get_v("merit", 0)), "perm": Save.get_v("perm", {}), "unlocks": Save.get_v("unlocks", []), "seals": Save.get_v("seals", {})}


## Ranked goals for this result (empty for anything that is not a real battle); keeps the episode seals.
func _goals() -> Array:
	if not args.has("quiz_total"):
		return []
	var out := Goals.compute(args, _snapshot(), Data.perms)
	if Goals.is_campaign(args) and not Data.episode(str(args.get("episode", ""))).is_empty():
		Save.set_v("seals", out["seals"])
		Save.save()
	return out["goals"]


func _weapon() -> String:
	var w := str(args.get("weapon", Save.get_v("weapon", "cung")))
	var owned: Variant = Save.get_v("unlocks", [])  # run.gd fights with the bow when the saved weapon is not unlocked
	return w if owned is Array and (owned as Array).has(w) else "cung"


## Adds a campaign battle to the weapon's record and returns the marks it just earned.
func _mastery() -> Array:
	if not Goals.is_campaign(args) or Data.episode(str(args.get("episode", ""))).is_empty() or args.has("mastery_done"):
		return []
	args["mastery_done"] = true  # wins and dodges add up: the same result shown again must not count twice
	var out := Mastery.apply(Save.get_v("mastery", {}), _weapon(), args)
	Save.set_v("mastery", out["data"])
	Save.save()
	if not (out["new"] as Array).is_empty():
		Sfx.play("mastery")
	return out["new"]


func _goals_block(goals: Array) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.custom_minimum_size = Vector2(640, 0)
	vb.add_child(UI.label(Loc.t("goal_title"), 24, UI.INDIGO))
	for g: Dictionary in goals:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		var lines: Array = g["lines"]
		for i in lines.size():
			var vals: Array = (lines[i][1] as Array).map(func(v): return Loc.pick(v) if v is Dictionary else v)
			var text := Loc.t(str(lines[i][0]))
			if not vals.is_empty():
				text = text % vals
			texts.add_child(UI.label(("• " if i == 0 else "   ") + text, 20, UI.RED if g["type"] == "cause" and i == 0 else UI.INK))
		if g["action"] == "shop":
			row.add_child(UI.button(Loc.t("btn_shop"), func(): Fx.goto("shop"), Vector2(150, 56)))
		elif g["action"] == "difficulty":
			var d := str(g["difficulty"])
			var run_args := {"episode": str(args.get("episode", "")), "difficulty": d}
			row.add_child(UI.button(Loc.t("goal_btn_" + d), func(): Fx.goto("run", run_args), Vector2(190, 56)))
	return UI.panel(vb)


## Optional, skippable feedback for the teacher's playtest data: difficulty (3 buttons) and fun (2 buttons).
func _feedback_row(ep_id: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var ask := UI.label(Loc.t("plt_ask"), 18, Color(UI.INK, 0.75))
	ask.custom_minimum_size = Vector2(560, 0)
	box.add_child(ask)
	var thanks := UI.label(Loc.t("plt_thanks"), 18, UI.GREEN)
	thanks.custom_minimum_size = Vector2(560, 0)
	thanks.visible = false
	box.add_child(thanks)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var groups := {"diff": [], "fun": []}
	var pick := func(kind: String, v: String):
		if PT.vote(ep_id, kind, v):
			for b in groups[kind]:
				(b as Button).disabled = true
			thanks.visible = true
	for v in PT.DIFFS:
		var b := UI.button(Loc.t("plt_diff_" + v), func(): pick.call("diff", v), Vector2(130, 56))
		groups["diff"].append(b)
		row.add_child(b)
	row.add_child(Control.new())
	for v in PT.FUNS:
		var b := UI.button(Loc.t("plt_fun_" + v), func(): pick.call("fun", v), Vector2(110, 56))
		groups["fun"].append(b)
		row.add_child(b)
	return box
