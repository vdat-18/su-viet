extends Control
## End-of-run summary with a short "what you just played, in history" recap.
## In classroom mode it also shows the result code the student gives to the teacher.
## "Chơi thôi" (docs/ui/17-hai-che-do.md): the history stands folded behind one line, "The true story behind this battle".

const StoryBridge := preload("res://src/core/story_bridge.gd")
const CL := preload("res://src/ui/classroom.gd")
const Badges := preload("res://src/core/badges.gd")
const PT := preload("res://src/core/playtest.gd")
const WebShare := preload("res://src/core/webshare.gd")
const Goals := preload("res://src/core/goals_logic.gd")
const Diff := preload("res://src/core/difficulty.gd")
const Mastery := preload("res://src/core/mastery_logic.gd")
const Objectives := preload("res://src/game/objectives.gd")
const ResultPrint := preload("res://src/ui/result_print.gd")
const Pal := preload("res://src/core/palette.gd")
const Learn := preload("res://src/core/learn.gd")

const GUARD_MS := 900  # Space is also the dash key: a player still dashing must not skip this screen
const REPRESS_MS := 400
const LOSS_LINES := 3  # per cause, keys lv_<cause>_<n> in data/ui/loss_voices.json
## historical people who speak in battle or story: a made-up encouragement is never put in their mouths
const NOT_COMPANIONS := ["ong_su", "ngo_quyen", "hoang_thao"]

const WIDE := 1500.0  # canvas width from which the next steps get a column of their own (phones in landscape)
const NEXT_W := 280.0
const TEXT_W := 640.0
const CUE_R := 13.0  # half size of the "more below" mark

var args: Dictionary = {}
var _guard_until := 0
var _print: Control  # the award print; the only thing here that ever moves
var _body: HBoxContainer
var _right: VBoxContainer
var _next: Container  # the next-step buttons: a row under the text, or a column beside it
var _steps: Array[Button] = []  # the first one is the main action
var _keep: Array[Button] = []  # web only, save picture and share: at the end of the title row, or last in the column
var _head: Container
var _play := false  # this battle was fought in "Chơi thôi"

static var _faces := {}  # outline face -> the same on paper


## Full frame rate only while the print is being pulled (core/platform.gd asks).
func platform_idle() -> bool:
	return _print == null or _print.is_done()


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
	_play = _just_play()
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
	_head = content.get_parent().get_child(0)
	if not win:
		_calm_title(content)
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", UI.S5)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_body)
	var who := companion(ep)
	_print = ResultPrint.make({"win": win, "stars": int(args.get("stars", 0)), "rows": _rows(), "extras": _extras(),
		"who": str(who["who"]), "who_name": Loc.pick(who["name"]), "wide": _is_wide()})
	_body.add_child(_print)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 10)
	_body.add_child(_right)
	var rp := PanelContainer.new()
	rp.name = "ReadSheet"
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(rp)
	# classroom: one result code per finished battle of a lesson episode
	var entry := CL.result_for_run(args) if args.has("quiz_total") else {}
	var teaser_card: Control = null
	var next_story := StoryBridge.next(str(ep.get("id", ""))) if win else ""
	if next_story != "":
		var teaser := UI.rich("[b][color=#%s]%s:[/color][/b] %s" % [UI.INDIGO.to_html(false), Loc.t("sl_next"), next_story], UI.T_BODY)
		teaser.custom_minimum_size = Vector2(TEXT_W, 0)
		teaser.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var strip := UI.card(teaser, "indigo")  # opaque: the page's picture must not run through the line
		strip.name = "Teaser"
		if entry.is_empty() and not _play:  # under the scrolling recap, so the link to the next lesson is seen without scrolling
			_right.add_child(strip)
		else:  # the class code takes that place; both would squeeze the text and shrink a page with large text; just play folds it away
			teaser_card = strip
	var sc := ScrollContainer.new()
	rp.add_child(sc)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", UI.S3)
	var inset := MarginContainer.new()  # cards keep off the sheet's rule, the last line off the mark below
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["top", 6], ["right", 6], ["bottom", UI.S4]]:
		inset.add_theme_constant_override("margin_" + str(side[0]), side[1])
	inset.add_child(rv)
	sc.add_child(inset)
	rp.add_child(_more_cue(sc))
	sc.custom_minimum_size = Vector2(0, 96)  # the goals stay readable even with the class code under them
	var more: VBoxContainer = rv  # where the history goes: the sheet itself, or the folded part of it
	if _play:
		more = VBoxContainer.new()
		more.name = "TrueStory"
		more.add_theme_constant_override("separation", UI.S3)
	var shop_in_goals := false
	if win:  # what was just earned comes first
		_add_news(rv, mastered)
	var voice := _fate_block(ep) if win else _loss_block(ep)
	if voice != null:  # inside the scroller, so the buttons never move
		(more if win else rv).add_child(voice)
	if not goals.is_empty():  # first thing above the recap; it scrolls with it, so the buttons never move
		rv.add_child(_goals_block(goals))
		shop_in_goals = goals.any(func(g): return g["action"] == "shop")
	var again_block := _look_again(args.get("missed", []))
	if win:
		_add_points(more, "recap_title", ep.get("recap", []), UI.T_H2, UI.RED)
		if again_block != null:
			more.add_child(again_block)
	else:  # what helps the next try comes before the lesson; red is kept for the one main button
		_add_points(rv, "tips_title", ep.get("tips", []), UI.T_H3, UI.INDIGO)
		if again_block != null:
			more.add_child(again_block)
		_add_news(rv, mastered)
		_add_points(more, "recap_title", ep.get("recap", []), UI.T_H2, UI.INDIGO)
	_add_learned(more, args.get("scrolls", []))
	var cards: Array = []
	for c in ep.get("codex", []):
		if Save.has_codex(c["id"]):
			cards.append(c)
	more.add_child(UI.label("%s: %d/%d" % [Loc.t("codex_unlocked"), cards.size(), (ep.get("codex", []) as Array).size()], UI.T_BODY, UI.GREEN))
	if args.has("quiz_total"):  # real runs only: one more verbatim card sentence to leave with
		more.add_child(preload("res://src/ui/tip_card.gd").make())
	if teaser_card != null:
		more.add_child(teaser_card)
	if _play:
		_right.add_child(_fold(rv, more, sc, ep))
	_pass_drags(inset)
	if not entry.is_empty():
		_right.add_child(CL.code_panel(entry))
	if counted:
		_right.add_child(_feedback_row(str(args.get("episode", ""))))
	# One obvious next step: after a win the next lesson, after a loss another try.
	var nxt: Dictionary = Data.next_episode(str(ep["id"])) if win else {}
	if not nxt.is_empty():
		var go := _step("next", "btn_next_ep", func(): Learn.start(str(nxt["id"]), args), 240)
		go.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var again := {"episode": ep["id"]}
	var played := str(args.get("difficulty", ""))
	if played != "" and played != Diff.current():  # started from a "try Hard" button: retry the same way
		again["difficulty"] = played
	_step("replay", "btn_retry", func(): Fx.goto("run", again), 150 if not nxt.is_empty() else 240)
	var main_btn := UI.primary(_steps[0])
	main_btn.add_theme_font_size_override("font_size", maxi(UI.T_H2, UI.fs(UI.T_BODY)))
	main_btn.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	if args.has("quiz_total") and not shop_in_goals and Goals.shop_offer(Data.perms, _snapshot()).get("affordable", false):
		_step("", "btn_shop", func(): Fx.goto("shop"), 120)
	if _play:
		pass  # the chronicle opens from the folded story
	elif win:
		_step("book", "btn_codex", func(): Fx.goto("codex", {"back": "timeline", "episode": ep["id"]}), 130)
	else:
		_step("lantern", "btn_tutor", func(): Fx.goto("tutor", {"back": "timeline"}), 180)
	_outline(_step("", "btn_timeline", func(): Fx.goto("timeline"), 150))
	if WebShare.available():  # web only: keep a picture of this result
		_keep.append(_outline(UI.button(Loc.t("wg_shot_btn"), func():
			if preload("res://src/core/webshot.gd").save_png_web():
				Fx.main.toast(Loc.t("wg_shot_done")))))
	if win and WebShare.available():  # web only: phone share sheet, or copy
		_keep.append(_outline(UI.button(Loc.t("share_btn"), func():
			var how := WebShare.share(Loc.t("share_text") % [Loc.pick(ep.get("title", "")), int(args.get("stars", 0))])
			if how == "copied":
				Fx.main.toast(Loc.t("share_copied"), UI.GREEN))))
	_place_steps()
	get_viewport().size_changed.connect(_place_steps)  # a phone turned on its side gets a wider canvas
	# the main action holds the first focus (after keynav's own deferred pick)
	main_btn.grab_focus.call_deferred()


## How this battle was fought (run.gd puts "learn" in the result); a lesson always counts as "Chơi và học".
func _just_play() -> bool:
	if Learn.locked(args):
		return false
	var v: Variant = args.get("learn")
	return not v if v is bool else not Learn.on(args)


## Just play: puts the history at the end of the sheet, closed, and returns the line that opens and closes it.
func _fold(rv: Control, more: Control, sc: ScrollContainer, ep: Dictionary) -> Button:
	var src := _sources(ep)
	if not src.is_empty():
		more.add_child(UI.label(Loc.t("source") + ": " + "; ".join(src), UI.T_CAPTION, UI.INK_SOFT))
	var book := UI.button_icon("book", Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline", "episode": str(ep.get("id", ""))}))
	book.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.add_child(book)
	more.visible = rv.get_child_count() == 0
	rv.add_child(more)
	var line := _outline(UI.button_icon("scroll", Loc.t("learn_true_story"), func(): pass))
	line.name = "TrueStoryLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.draw.connect(func():  # down: there is more here; up: folds it again
		var way := -5.0 if more.visible else 5.0
		var at := Vector2(line.size.x - 28.0, line.size.y * 0.5)
		line.draw_polyline(PackedVector2Array([at + Vector2(-9, -way), at + Vector2(0, way), at + Vector2(9, -way)]), UI.INK, 3.0, true))
	line.pressed.connect(func():
		more.visible = not more.visible
		line.queue_redraw()
		await get_tree().process_frame  # the sheet has its new height only then
		if is_inside_tree():
			sc.scroll_vertical = int(more.position.y) if more.visible else 0)
	return line


## Every source named on this battle's cards and on the cards picked up in it, once each.
func _sources(ep: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var cards: Array = (ep.get("codex", []) as Array).duplicate()
	for id in args.get("scrolls", []):
		cards.append(Data.codex.get(str(id), {}))
	for c: Dictionary in cards:
		for part in str(c.get("source", "")).split(";", false):
			var one := part.strip_edges()
			if one != "" and not out.has(one):
				out.append(one)
	return out


func _is_wide() -> bool:
	return get_viewport_rect().size.x >= WIDE


## One next-step button; "w" is its width in the row under the text.
func _step(icon: String, key: String, cb: Callable, w: float) -> Button:
	var b := UI.button_icon(icon, Loc.t(key), cb)
	b.set_meta("w", w)
	_steps.append(b)
	return b


## Row under the text on a 16:9 canvas, column beside it on a wide one, so the text keeps the full height there.
func _place_steps() -> void:
	var wide := _is_wide()
	if _next != null and (_next is VBoxContainer) == wide:
		return
	var old := _next
	var held: Control = get_viewport().gui_get_focus_owner()
	_next = VBoxContainer.new() if wide else HFlowContainer.new()
	_next.name = "NextStep"
	if wide:
		_next.custom_minimum_size = Vector2(NEXT_W, 0)
		_next.add_theme_constant_override("separation", UI.S3)
	else:
		_next.add_theme_constant_override("h_separation", 10)
		_next.add_theme_constant_override("v_separation", 8)
	for b in _steps:
		if old != null:
			old.remove_child(b)
		var main := b == _steps[0]
		if wide:
			b.custom_minimum_size = Vector2(NEXT_W, 84 if main else 56)
		else:
			b.custom_minimum_size = Vector2(float(b.get_meta("w")), 64 if main else 56)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
		_next.add_child(b)
	for b in _keep:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
		b.custom_minimum_size = Vector2(NEXT_W if wide else 130.0, 56)
		(_next if wide else _head).add_child(b)
	(_body if wide else _right).add_child(_next)
	# on canvases wider than a phone's the print takes its share too, so text lines stay readable
	_print.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	_print.size_flags_stretch_ratio = 400.0 / 750.0
	if old != null:
		old.get_parent().remove_child(old)
		old.queue_free()
		if held is Button and (_steps.has(held) or _keep.has(held)):
			held.grab_focus()


## Third-rank button. The kit's outline is see-through; here it lies on the illustrated page, so it gets paper.
func _outline(b: Button) -> Button:
	UI.quiet(b)
	var face := b.get_theme_stylebox("normal")
	if not _faces.has(face):
		var s: StyleBox = face.duplicate()
		if s is StyleBoxFlat:
			(s as StyleBoxFlat).bg_color = UI.PAPER_LIGHT
		_faces[face] = s
	b.add_theme_stylebox_override("normal", _faces[face])
	return b


## Small coin with a chevron on the lower edge of the sheet while there is more to read below.
func _more_cue(sc: ScrollContainer) -> Control:
	var cue := Control.new()
	cue.name = "MoreCue"
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := sc.get_v_scroll_bar()
	cue.draw.connect(func():
		if bar.max_value - bar.page - bar.value < 24.0:
			return
		var at := Vector2(cue.size.x * 0.5, cue.size.y)
		cue.draw_circle(at, CUE_R, UI.INK, true, -1.0, true)
		cue.draw_circle(at, CUE_R - 2.0, UI.GOLD_LIGHT, true, -1.0, true)
		cue.draw_polyline(PackedVector2Array([at + Vector2(-5, -2), at + Vector2(0, 3), at + Vector2(5, -2)]), UI.INK, 3.0, true))
	bar.changed.connect(cue.queue_redraw)
	bar.value_changed.connect(cue.queue_redraw.unbind(1))
	return cue


## A loss is calm: the page title is printed in indigo, not in red.
func _calm_title(content: Control) -> void:
	for n in content.get_parent().get_child(0).get_children():
		if n is Label:
			(n as Label).add_theme_color_override("font_color", UI.INDIGO)
			return


## Ledger of the print: only what the player really did, never a row of zeros.
func _rows() -> Array:
	var out: Array = []
	var right := int(args.get("quiz_right", 0))
	var asked := int(args.get("quiz_total", 0))
	var secs := int(args.get("time", 0))
	for r: Array in [["res_kills", int(args.get("kills", 0)), "%d", ""], ["res_stuck", int(args.get("stuck_kills", 0)), "%d", ""]]:
		if r[1] > 0:
			out.append([Loc.t(r[0]), r[2] % r[1], r[3]])
	if _play:
		pass  # no quizzes in this mode
	elif right > 0 or (asked > 0 and bool(args.get("win", false))):
		out.append([Loc.t("res_quiz"), "%d/%d" % [right, asked], ""])
	if _play and int(args.get("best_combo", 0)) > 1:  # the record that stands where the quiz row was
		out.append([Loc.t("mst_combo").get_slice(":", 0), "%d" % int(args["best_combo"]), ""])
	if int(args.get("merit", 0)) > 0:
		out.append([Loc.t("hud_merit"), "+%d" % int(args["merit"]), "coin"])
	if secs > 0:
		out.append([Loc.t("res_time"), "%d:%02d" % [secs / 60, secs % 60], ""])
	return out


func _extras() -> Array:
	var out: Array = []
	if bool(args.get("bonus", false)):  # side objective done (run.gd: won battle + side.done())
		out.append(["%s: %s ✓" % [Loc.t("res_side_done"), str(args.get("side", ""))], UI.GREEN, UI.T_BODY])
	# a won skill goal leaves a permanent mark for this episode
	if bool(args.get("bonus", false)) and args.has("quiz_total") and Objectives.add_mark(str(args.get("episode", "")), Objectives.last_skill):
		Save.save()
		out.append(["★ " + Loc.t("skg_mark_new"), UI.RED, UI.T_BODY])
	if bool(args.get("helper", false)):  # adaptive help was on (src/game/run.gd); shown so it is never silent
		out.append([Loc.t("helper_used"), UI.INDIGO, UI.T_CAPTION])
	return out


## New badges and weapon marks, one line each, on a gold card.
func _add_news(rv: Control, mastered: Array) -> void:
	var lines := PackedStringArray()
	if args.has("quiz_total"):  # real runs only: announce badges once
		Badges.ensure_strings()
		for id in Badges.take_new():
			lines.append("★ %s %s - %s" % [Loc.t("album_new_badge"), Loc.t("badge_" + id), Loc.t("badge_%s_d" % id)])
	for id: String in mastered:
		lines.append("★ " + Loc.t("mst_new") % [Loc.t("w_" + _weapon()), Loc.t("mst_m_" + id)])
	if lines.is_empty():
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.custom_minimum_size = Vector2(TEXT_W, 0)
	for line in lines:
		var l := UI.label(line, UI.T_BODY, UI.RED_DEEP)
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		vb.add_child(l)
	var card := UI.card(vb, "gold")
	card.name = "NewsCard"
	rv.add_child(card)


## A section head and its bullets.
func _add_points(rv: Control, key: String, points: Array, size: int, color: Color) -> void:
	rv.add_child(UI.heading(Loc.t(key), size, color))
	for p in points:
		rv.add_child(_text("• " + Loc.both(p)))


## The records picked up in this battle, word for word.
func _add_learned(rv: Control, read: Array) -> void:
	if read.is_empty():
		return
	rv.add_child(UI.heading(Loc.t("res_learned"), UI.T_H3, UI.GREEN))
	for id in read:
		var c: Dictionary = Data.codex.get(str(id), {})
		if not c.is_empty():
			rv.add_child(_text("[b]%s[/b]  %s\n%s" % [Loc.pick(c.get("title", "")), UI.kind_badge(str(c.get("kind", "true"))), Loc.pick(c.get("body", ""))]))


func _text(bbcode: String) -> RichTextLabel:
	var rt := UI.rich(bbcode, UI.T_BODY)
	rt.custom_minimum_size = Vector2(TEXT_W, 0)
	return rt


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
		vb.add_child(_text("[b]%s[/b]\n[color=#%s]✔ %s[/color]\n%s" % [Loc.both(q.get("q", "")),
			Pal.pick("ok", UI.GREEN).to_html(false), right, Loc.both(q.get("explain", ""))]))
	if vb.get_child_count() == 0:
		vb.free()
		return null
	var head := UI.heading(Loc.t("lm_look_again"), UI.T_H3, UI.INDIGO)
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
	return _voice_panel("scroll", "[b]%s: %s[/b]  %s\n%s" % [Loc.t("lv_fate"), Loc.pick(c["name"]),
		UI.kind_badge(str(c["fate_kind"])), Loc.both(c["fate"])])


## After a loss: one line from the companion, marked as game dialogue (no history, no blame).
func _loss_block(ep: Dictionary) -> Control:
	if ep.is_empty():
		return null
	var who := companion(ep)
	var key := loss_key(str(args.get("cause", "")), int(Save.get_v("deaths", 0)))  # run.gd counts each loss
	return _voice_panel("", "[b]%s[/b]  %s · %s\n%s" % [Loc.pick(who["name"]),
		UI.kind_badge("fiction"), Loc.t("lv_game_line"), Loc.both(Loc._ui.get(key, {}))])


## Card with one voice; the first line is its heading. After a loss the speaker's picture is on the print already.
func _voice_panel(icon: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	row.custom_minimum_size = Vector2(TEXT_W, 0)
	var tex: Texture2D = UI.icon_tex(icon, 40, UI.INDIGO) if icon != "" else null
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(40, 40)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(pic)
	var ink := "[color=#%s]" % UI.INDIGO.to_html(false)
	var rt := UI.rich(text.replace("[b]", "[b]" + ink).replace("[/b]", "[/color][/b]"), UI.T_BODY)
	rt.add_theme_font_size_override("bold_font_size", UI.fs(UI.T_H3))
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rt)
	var card := UI.card(row)
	card.name = "VoiceCard"
	return card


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
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(TEXT_W, 0)
	vb.add_child(UI.heading(Loc.t("goal_title"), UI.T_H3, UI.INDIGO))
	var inset := StyleBoxEmpty.new()  # follow-up lines stand under the words, not under the bullet
	inset.content_margin_left = UI.S4
	for g: Dictionary in goals:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(texts)
		var lines: Array = g["lines"]
		for i in lines.size():
			var vals: Array = (lines[i][1] as Array).map(func(v): return Loc.pick(v) if v is Dictionary else v)
			var text := Loc.t(str(lines[i][0]))
			if not vals.is_empty():
				text = text % vals
			var cause: bool = g["type"] == "cause" and i == 0
			var line := UI.label(("• " if i == 0 else "") + text, UI.T_BODY, UI.INDIGO if cause else UI.INK)
			if i > 0:
				line.add_theme_stylebox_override("normal", inset)
			if cause:
				line.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
			texts.add_child(line)
		if g["action"] == "shop":
			row.add_child(UI.button(Loc.t("btn_shop"), func(): Fx.goto("shop"), Vector2(190, 56)))
		elif g["action"] == "difficulty":
			var d := str(g["difficulty"])
			var run_args := {"episode": str(args.get("episode", "")), "difficulty": d}
			row.add_child(UI.button(Loc.t("goal_btn_" + d), func(): Fx.goto("run", run_args), Vector2(190, 56)))
	var card := UI.card(vb)
	card.name = "GoalsCard"
	return card


## Optional, skippable feedback for the teacher's playtest data: difficulty (3 buttons) and fun (2 buttons).
## One row with the question in front when it fits, so the reading sheet keeps the height; else the question above.
func _feedback_row(ep_id: String) -> Control:
	var ask := UI.label(Loc.t("plt_ask"), UI.T_CAPTION, UI.INK_SOFT)
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tick := UI.mark("ok", 20)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var thanks := UI.label(Loc.t("plt_thanks"), UI.T_CAPTION, UI.GREEN)
	thanks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thanks.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var cell := HBoxContainer.new()  # the thanks take the place of the question: nothing moves
	cell.add_theme_constant_override("separation", UI.S2)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c: Control in [ask, tick, thanks]:
		c.visible = c == ask
		cell.add_child(c)
	var groups := {"diff": [], "fun": []}
	var pick := func(kind: String, i: int, v: String):
		var mine: Button = groups[kind][i]
		if mine.has_meta("voted") or not PT.vote(ep_id, kind, v):
			return
		mine.set_meta("voted", true)
		for b: Button in groups[kind]:
			b.disabled = b != mine
		UI.selected(mine)
		mine.icon = null  # the tick stands beside the thanks; in the button it would push the row about
		(mine.get_parent() as Container).queue_sort()
		ask.visible = false
		tick.visible = true
		thanks.visible = true
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	var px := UI.fs(UI.BASE_FONT)
	var all: Array[Button] = []
	var taken := 0.0
	for spec: Array in [["diff", PT.DIFFS, 96.0], ["fun", PT.FUNS, 88.0]]:
		for v: String in spec[1]:
			var kind := str(spec[0])
			var i: int = groups[kind].size()
			var words := Loc.t("plt_%s_%s" % [kind, v])
			var w := maxf(spec[2], font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 34.0)
			var b := _outline(UI.button(words, func(): pick.call(kind, i, v), Vector2(ceilf(w), 56)))
			groups[kind].append(b)
			all.append(b)
			taken += ceilf(w) + UI.S2
	var space := get_viewport_rect().size.x - 80.0
	space = (space - NEXT_W - UI.S5 * 2.0) * 750.0 / 1150.0 if _is_wide() else space - 380.0 - UI.S5
	var gap := Control.new()  # between the two questions
	gap.custom_minimum_size = Vector2(UI.S2, 0)
	if space - taken - UI.S4 >= 170.0 * UI.fs(UI.T_CAPTION) / UI.T_CAPTION:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", UI.S2)
		line.add_child(cell)
		for b in all:
			if b == groups["fun"][0]:
				line.add_child(gap)
			line.add_child(b)
		return line
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(cell)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UI.S2)
	row.add_theme_constant_override("v_separation", UI.S2)
	box.add_child(row)
	for b in all:
		if b == groups["fun"][0]:
			row.add_child(gap)
		row.add_child(b)
	return box
