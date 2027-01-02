extends Control
## End-of-run summary with a short "what you just played, in history" recap.
## In classroom mode it also shows the result code the student gives to the teacher.
## Few words at first sight: the award print, what was won (medals), ONE next goal, the next step. "Chơi và học" adds one
## history card and the title of the next chapter. Everything else stands folded behind one line, "The true story behind
## this battle" (docs/ui/17-hai-che-do.md); inside a lesson it is open from the start.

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
const ShortText := preload("res://src/core/short_text.gd")
const SCENE_MIN := 88.0  # a lower strip of picture is not worth showing
const FEEDBACK_EVERY := 3  # battles between two questions to the player
const FACE := 40.0
const MEDAL := 52.0
const MEDALS_SHOWN := 5
const CUE_R := 13.0  # half size of the "more below" mark

var args: Dictionary = {}
var _guard_until := 0
var _print: Control  # the award print; the only thing here that ever moves
var _body: HBoxContainer
var _right: VBoxContainer
var _next: Container  # the next-step buttons: a row under the text, or a column beside it
var _steps: Array[Button] = []  # the first one is the main action
var _small: Container  # wide canvas: the picture-only steps, side by side under the others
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
	var trial := bool(args.get("trial", false))   # run.gd: a look at the 3D picture from a locked card, outside the story
	var counted: bool = not trial and args.has("quiz_total") and str(args.get("side", "")) != "(demo)" and Data.episode(str(args.get("episode", ""))).size() > 0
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
	var news := _news(mastered)
	_print = ResultPrint.make({"win": win, "stars": int(args.get("stars", 0)), "rows": _rows(), "extras": _extras(),
		"who": str(who["who"]), "who_name": "" if _play else Loc.pick(who["name"]), "wide": _is_wide()})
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
	var sc := ScrollContainer.new()
	rp.add_child(sc)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", UI.S3)
	var inset := MarginContainer.new()  # cards keep off the sheet's rule, the last line off the mark below
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["top", 6], ["right", 6], ["bottom", UI.S4]]:
		inset.add_theme_constant_override("margin_" + str(side[0]), side[1])
	inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inset.add_child(rv)
	sc.add_child(inset)
	rp.add_child(_more_cue(sc))
	sc.custom_minimum_size = Vector2(0, 96)  # the goals stay readable even with the class code under them
	var more := VBoxContainer.new()  # the folded part of the sheet
	more.name = "TrueStory"
	more.add_theme_constant_override("separation", UI.S3)
	if trial:
		rv.add_child(_teaser(Loc.t("v3_trial_won" if win else "v3_trial_lost")))
	if not news.is_empty():  # what was just earned comes first
		rv.add_child(_news_card(news))
	var shown := pick_goals(goals)
	if not shown.is_empty():
		rv.add_child(_goals_block(shown, null if win else _more_tips(ep)))
	if not _play:
		_add_learning(rv, ep, win)
	var on: Dictionary = Data.next_episode(str(ep.get("id", ""))) if win and not trial else ep
	rv.add_child(_scene_picture(str((on if not on.is_empty() else ep).get("id", "")), more))
	_add_facts(more, args.get("facts_kept", []))
	_add_points(more, "recap_title", ep.get("recap", []), UI.T_H2, UI.RED if win else UI.INDIGO)
	if win:
		var fate := _fate_block(ep)
		if fate != null:
			more.add_child(fate)
	if _play:
		var again_block := _look_again(args.get("missed", []))
		if again_block != null:
			more.add_child(again_block)
	_add_learned(more, args.get("scrolls", []))
	var cards: Array = []
	for c in ep.get("codex", []):
		if Save.has_codex(c["id"]):
			cards.append(c)
	more.add_child(UI.label("%s: %d/%d" % [Loc.t("codex_unlocked"), cards.size(), (ep.get("codex", []) as Array).size()], UI.T_BODY, UI.GREEN))
	if args.has("quiz_total"):  # real runs only: one more verbatim card sentence to leave with
		more.add_child(preload("res://src/ui/tip_card.gd").make())
	var next_story := StoryBridge.next(str(ep.get("id", ""))) if win and not trial else ""
	if next_story != "":
		more.add_child(_teaser("[b][color=#%s]%s:[/color][/b] %s" % [UI.INDIGO.to_html(false), Loc.t("sl_next"), next_story]))
	_right.add_child(_fold(rv, more, sc, ep))
	_pass_drags(inset)
	if not entry.is_empty():
		_right.add_child(CL.code_panel(entry))
	if counted and _feedback_due():
		_right.add_child(_feedback_row(str(args.get("episode", ""))))
	# One obvious next step: after a win the next lesson, after a loss another try.
	var nxt: Dictionary = Data.next_episode(str(ep["id"])) if win and not trial else {}
	if trial and win:   # the one step that makes sense: the story, from where this player stands in it
		_step("next", "v3_go_story", _to_story, 240).icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	elif not nxt.is_empty():
		var go := _step("next", "btn_next_ep", func(): Learn.start(str(nxt["id"]), args), 240)
		go.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var again := {"episode": ep["id"]}
	if args.has("view"):
		again["view"] = args["view"]
	if trial:
		again["trial"] = true
	var played := str(args.get("difficulty", ""))
	if played != "" and played != Diff.current():  # started from a "try Hard" button: retry the same way
		again["difficulty"] = played
	if _steps.is_empty():
		_step("replay", "btn_retry", func(): Fx.goto("run", again), 240)
	else:
		_icon_step("replay", "btn_retry", func(): Fx.goto("run", again))
	var main_btn := UI.primary(_steps[0])
	main_btn.add_theme_font_size_override("font_size", maxi(UI.T_H2, UI.fs(UI.T_BODY)))
	main_btn.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	if args.has("quiz_total") and Goals.shop_offer(Data.perms, _snapshot()).get("affordable", false):
		_step("", "btn_shop", func(): Fx.goto("shop"), 120)
	if _play:
		pass  # the chronicle opens from the folded story
	elif win:
		_icon_step("book", "btn_codex", func(): Fx.goto("codex", {"back": "timeline", "episode": ep["id"]}))
	else:
		_step("lantern", "btn_tutor", func(): Fx.goto("tutor", {"back": "timeline"}), 180)
	_icon_step("map", "btn_timeline", func(): Fx.goto("timeline"))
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


## From the 3D trial into the story: whoever came straight to the trial is first asked how he wants to play.
func _to_story() -> void:
	if not (Save.d["seen"] as Array).has("first_run") and (Save.get_v("done", {}) as Dictionary).is_empty():
		Fx.goto("first_run")
	else:
		Learn.play_next(args)


## How this battle was fought (run.gd puts "learn" in the result); a lesson always counts as "Chơi và học".
func _just_play() -> bool:
	if Learn.locked(args):
		return false
	var v: Variant = args.get("learn")
	return not v if v is bool else not Learn.on(args)


## Puts the history at the end of the sheet, closed, and returns the line that opens and closes it.
func _fold(rv: Control, more: Control, sc: ScrollContainer, ep: Dictionary) -> Button:
	var src := _sources(ep)
	if not src.is_empty():
		more.add_child(UI.label(Loc.t("source") + ": " + "; ".join(src), UI.T_CAPTION, UI.INK_SOFT))
	var book := UI.button_icon("book", Loc.t("btn_codex"), func(): Fx.goto("codex", {"back": "timeline", "episode": str(ep.get("id", ""))}))
	book.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.add_child(book)
	more.visible = Learn.locked(args)  # a lesson is there to be read
	rv.add_child(more)
	var line := _outline(UI.button_icon("scroll", Loc.t("learn_true_story"), func(): pass))
	line.name = "TrueStoryLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_draw_arrow(line, more)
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
	var b := UI.button_icon(icon, Loc.t(key) if key != "" else "", cb)
	b.set_meta("w", w)
	_steps.append(b)
	return b


## The place the next step leads to, printed on whatever room the sheet has left; gone while the history is open.
func _scene_picture(ep_id: String, more: Control) -> Control:
	var c := Control.new()
	c.name = "Scene"
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := Fx.tex(ep_id + "_card")
	c.draw.connect(func():
		if art == null or more.visible or c.size.y < SCENE_MIN:
			return
		var whole := Rect2(Vector2.ZERO, art.get_size())
		var part := whole.grow_individual(-whole.size.x * 0.04, -whole.size.y * 0.06, -whole.size.x * 0.04, -whole.size.y * 0.06)  # without the painted frame
		var to := Rect2(Vector2(1, 1), c.size - Vector2(2, 2))
		var want := Vector2(minf(part.size.x, part.size.y * to.size.aspect()), minf(part.size.y, part.size.x / to.size.aspect()))
		part = Rect2(part.position + (part.size - want) * Vector2(0.5, 0.4), want)
		c.draw_texture_rect_region(art, to, part)
		c.draw_rect(to, UI.INK, false, 2.0))
	more.visibility_changed.connect(c.queue_redraw)
	return c


## A step told by its picture; the words are its hint.
func _icon_step(icon: String, key: String, cb: Callable) -> Button:
	var b := _outline(_step(icon, "", cb, 72))
	b.name = "Icon_" + key
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.accessibility_name = Loc.t(key)
	b.set_meta("tip", Loc.t(key))
	b.set_meta("small", true)
	return b


## Row under the text on a 16:9 canvas, column beside it on a wide one, so the text keeps the full height there.
func _place_steps() -> void:
	if not is_inside_tree():   # the next battle widens the canvas while this page leaves
		return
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
	_small = null
	if wide and _steps.any(func(b): return b.has_meta("small")):
		_small = HBoxContainer.new()
		_small.add_theme_constant_override("separation", UI.S3)
	for b in _steps:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
		var main := b == _steps[0]
		if wide and b.has_meta("small"):
			b.custom_minimum_size = Vector2(72, 64)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_small.add_child(b)
			continue
		b.size_flags_horizontal = Control.SIZE_FILL
		if wide:
			b.custom_minimum_size = Vector2(NEXT_W, 84 if main else 56)
		else:
			b.custom_minimum_size = Vector2(float(b.get_meta("w")), 64 if main else 56)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
		_next.add_child(b)
	if _small != null:
		_next.add_child(_small)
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
	for r: Array in [["res_t_kills", int(args.get("kills", 0)), "blade"], ["res_t_stuck", int(args.get("stuck_kills", 0)), "stake"]]:
		if r[1] > 0:
			out.append([Loc.t(r[0]), "%d" % r[1], r[2]])
	if not _play and (right > 0 or (asked > 0 and bool(args.get("win", false)))):
		out.append([Loc.t("res_t_quiz"), "%d/%d" % [right, asked], "book"])
	if _play and int(args.get("best_combo", 0)) > 1:  # no quizzes in this mode: the record stands in that place
		out.append([Loc.t("res_t_combo"), "%d" % int(args["best_combo"]), "flame"])
	if int(args.get("merit", 0)) > 0:
		out.append([Loc.t("hud_merit"), "+%d" % int(args["merit"]), "coin"])
	if secs > 0:
		out.append([Loc.t("res_time"), "%d:%02d" % [secs / 60, secs % 60], "clock"])
	return out


func _extras() -> Array:
	var out: Array = []
	if bool(args.get("bonus", false)):  # side objective done (run.gd: won battle + side.done())
		out.append(["✓ " + str(args.get("side", "")), UI.GREEN, UI.T_BODY])
	if bool(args.get("helper", false)):  # adaptive help was on (src/game/run.gd); shown so it is never silent
		out.append([Loc.t("helper_used"), UI.INDIGO, UI.T_CAPTION])
	return out


## New badges, weapon marks and the skill mark as [name, what it is for]; each is announced once.
func _news(mastered: Array) -> Array:
	var out: Array = []
	if args.has("quiz_total"):  # real runs only
		Badges.ensure_strings()
		for id in Badges.take_new():
			out.append([Loc.t("badge_" + id), Loc.t("badge_%s_d" % id)])
	for id: String in mastered:
		out.append([Loc.t("mst_m_" + id), Loc.t("w_" + _weapon())])
	# a won skill goal leaves a permanent mark for this episode
	if bool(args.get("bonus", false)) and args.has("quiz_total") and not args.has("trial") and Objectives.add_mark(str(args.get("episode", "")), Objectives.last_skill):
		Save.save()
		out.append([Loc.t("skg_mark_new"), ""])
	return out


## Gold card: one medal for each thing earned and their number. Pressing it names them.
func _news_card(news: Array) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.custom_minimum_size = Vector2(TEXT_W, 0)
	var names := VBoxContainer.new()
	names.name = "MedalNames"
	names.visible = false
	for n: Array in news:
		var l := UI.label("★ %s%s" % [n[0], " - " + str(n[1]) if str(n[1]) != "" else ""], UI.T_BODY, UI.RED_DEEP)
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		names.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	for i in mini(news.size(), MEDALS_SHOWN):
		var m := _medal(i)
		row.add_child(m)
		UI.enter(m, "pop", 0.25 + 0.12 * i)
	var words := ", ".join(news.map(func(n: Array) -> String: return str(n[0])))
	var open := _toggle("+%d" % news.size(), names)
	open.name = "MedalsLine"
	open.accessibility_name = words
	open.set_meta("tip", words)
	open.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	open.custom_minimum_size.x = 110
	row.add_child(open)
	vb.add_child(row)
	vb.add_child(names)
	var card := UI.card(vb, "gold")
	card.name = "NewsCard"
	return card


## Medal on a two-colour ribbon, drawn once.
static func _medal(i: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(MEDAL, 60)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band: Color = [UI.RED, UI.INDIGO, UI.GREEN][i % 3]
	c.draw.connect(func():
		var mid := Vector2(MEDAL * 0.5, 37)
		for dir: float in [-1.0, 1.0]:
			c.draw_colored_polygon(PackedVector2Array([Vector2(mid.x + dir * 17.0, 2), Vector2(mid.x + dir * 5.0, 2), mid + Vector2(dir * -4.0, -12), mid + Vector2(dir * 8.0, -12)]), band)
		c.draw_circle(mid, 21.0, UI.INK, true, -1.0, true)
		c.draw_circle(mid, 19.0, UI.GOLD, true, -1.0, true)
		c.draw_circle(mid, 14.0, UI.GOLD_LIGHT, true, -1.0, true)
		CardFace.draw_emblem(c, "drum", Rect2(mid - Vector2(11, 11), Vector2(22, 22)), UI.RED, UI.RED, UI.GOLD_LIGHT))
	return c


## A quiet button that opens and closes `what`; its arrow points down while there is more to see.
func _toggle(text: String, what: Control, icon := "") -> Button:
	var b := _outline(UI.button_icon(icon, text, func(): pass) if icon != "" else UI.button(text, func(): pass))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT  # the arrow stands at the right
	_draw_arrow(b, what)
	b.pressed.connect(func():
		what.visible = not what.visible
		b.queue_redraw())
	return b


func _draw_arrow(b: Button, what: Control) -> void:
	b.draw.connect(func():
		var way := -5.0 if what.visible else 5.0
		var at := Vector2(b.size.x - 26.0, b.size.y * 0.5)
		b.draw_polyline(PackedVector2Array([at + Vector2(-8, -way), at + Vector2(0, way), at + Vector2(8, -way)]), UI.INK, 3.0, true))


## "Chơi và học": the questions to look at again, one history card, the title of the next chapter.
func _add_learning(rv: Control, ep: Dictionary, win: bool) -> void:
	var again := _look_again(args.get("missed", []))
	if again != null:
		var asked := (args.get("missed", []) as Array).size()
		again.visible = false
		rv.add_child(_toggle("%s (%d)" % [Loc.t("lm_look_again"), asked], again, "book"))
		rv.add_child(again)
	var card := _fate_card(ep) if win else null
	var recap: Array = ep.get("recap", [])
	if card == null and not recap.is_empty():
		card = _fact_card("scroll", "", recap[0])
	if card != null:
		rv.add_child(card)
	var nxt: Dictionary = Data.next_episode(str(ep.get("id", ""))) if win and not args.has("trial") else {}
	if not nxt.is_empty():
		var strip := _teaser("[b][color=#%s]%s:[/color][/b] %s" % [UI.INDIGO.to_html(false), Loc.t("sl_next"), Loc.pick(nxt.get("title", ""))])
		strip.name = "Teaser"
		rv.add_child(strip)


func _teaser(bbcode: String) -> Control:
	return UI.card(_text(bbcode), "indigo")


## Notes kept out of the fight (run.gd keep_fact): they carry their own "legend" wording.
func _add_facts(more: Control, facts: Array) -> void:
	var seen: Array = []
	for f in facts:
		var text := str(f).strip_edges()
		if text == "" or seen.has(text):
			continue
		if seen.is_empty():
			more.add_child(UI.heading(Loc.t("learn_facts"), UI.T_H3, UI.INDIGO))
		seen.append(text)
		more.add_child(_text("• " + text.replace("[", "[lb]")))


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


## After a win: what happened to the commander, word for word from commanders.json; {} without an entry.
func _fate(ep: Dictionary) -> Dictionary:
	var c: Dictionary = {} if ep.is_empty() else Mastery.commander(ep, Mastery.facts())
	return c if not c.is_empty() and not (c["fate"] as Dictionary).is_empty() else {}


func _fate_head(c: Dictionary) -> String:
	return "[b]%s: %s[/b]  %s\n" % [Loc.t("lv_fate"), Loc.pick(c["name"]), UI.kind_badge(str(c["fate_kind"]))]


func _fate_block(ep: Dictionary) -> Control:
	var c := _fate(ep)
	return null if c.is_empty() or not _play else _voice_panel("scroll", _fate_head(c) + Loc.both(c["fate"]))


func _fate_card(ep: Dictionary) -> Control:
	var c := _fate(ep)
	return null if c.is_empty() else _fact_card("scroll", _fate_head(c), c["fate"])


## One piece of history at first sight: its first sentence. "Read more" puts the whole text there, in both languages
## when the player reads both.
func _fact_card(icon: String, head: String, text: Variant) -> Control:
	var short := ShortText.opening(Loc.pick(text))
	var whole := Loc.both(text)
	var card := _voice_panel(icon, head + short)
	if short == whole:
		return card
	var rt: RichTextLabel = card.find_children("*", "RichTextLabel", true, false)[0]
	var row := rt.get_parent()
	var b := _outline(UI.button(Loc.t("learn_read_more"), func(): pass))
	b.name = "ReadMore"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		rt.text = _inked(head + whole)
		b.visible = false
		_steps[0].grab_focus())
	row.add_child(b)
	return card


## After a loss, closed at first: one line from the companion, marked as game dialogue (no history, no blame), and the
## episode's own tips.
func _more_tips(ep: Dictionary) -> Control:
	if ep.is_empty():
		return null
	var vb := VBoxContainer.new()
	vb.name = "MoreTips"
	vb.add_theme_constant_override("separation", UI.S2)
	for p in ep.get("tips", []):
		vb.add_child(_text("• " + Loc.both(p)))
	var who := companion(ep)
	var key := loss_key(str(args.get("cause", "")), int(Save.get_v("deaths", 0)))  # run.gd counts each loss
	vb.add_child(_text(_inked("[b]%s[/b]  %s · %s\n%s" % [Loc.pick(who["name"]),
		UI.kind_badge("fiction"), Loc.t("lv_game_line"), Loc.both(Loc._ui.get(key, {}))])))
	return vb


static func _inked(text: String) -> String:
	return text.replace("[b]", "[b][color=#%s]" % UI.INDIGO.to_html(false)).replace("[/b]", "[/color][/b]")


## Card with one voice; the first line is its heading.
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
	var rt := UI.rich(_inked(text), UI.T_BODY)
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
	if not args.has("quiz_total") or args.has("trial"):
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


## What stands on the screen of the ranked goals: after a win the first that can be reached in the next battle, with one
## line; after a loss why it was lost, and Easy when it is offered. The shop has its own button, once something can be paid.
static func pick_goals(goals: Array) -> Array:
	var out: Array = []
	for g: Dictionary in goals:
		var type := str(g["type"])
		if type == "perm" or (type == "time" and str(g["lines"][0][0]) != "goal_best_beat"):
			continue
		if type == "cause" or type == "easy":
			out.append(g)
		elif out.is_empty():
			var one := g.duplicate()
			one["lines"] = (g["lines"] as Array).slice(0, 1)
			return [one]
	return out


## [how far the last battle came, what it takes] for a goal that counts; [] for the others.
static func goal_progress(line: Array) -> Array:
	var v: Array = line[1]
	match str(line[0]):
		"learn_star_combo", "learn_star_side": return [int(v[1]), int(v[0])]
		"goal_star_hp": return [int(v[0]), roundi(Goals.HP_STAR * 100.0)]
		"goal_star_quiz": return [int(v[0]), maxi(1, ceili(int(v[1]) * Goals.QUIZ_STAR))]
	return []


func _goals_block(goals: Array, tips: Control) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(TEXT_W, 0)
	for g: Dictionary in goals:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		vb.add_child(row)
		var cause: bool = g["type"] == "cause"
		row.add_child(_goal_mark("heart" if cause else "star"))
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
			var line := UI.label(text, UI.T_H3 if i == 0 else UI.T_BODY, UI.INDIGO if i == 0 else UI.INK)
			if i == 0:
				line.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
			texts.add_child(line)
			var far := goal_progress(lines[i])
			if not far.is_empty():
				var bar := UI.bar("gold", 16)
				bar.max_value = far[1]
				bar.value = far[0]
				texts.add_child(bar)
		if g["action"] == "difficulty":
			var d := str(g["difficulty"])
			var run_args := {"episode": str(args.get("episode", "")), "difficulty": d}
			if args.has("view"):
				run_args["view"] = args["view"]
			if args.has("trial"):
				run_args["trial"] = true
			row.add_child(UI.button(Loc.t("goal_btn_" + d), func(): Fx.goto("run", run_args), Vector2(150, 56)))
	if tips != null:
		tips.visible = false
		var more := _toggle(Loc.t("goal_more_tips"), tips, "lantern")
		more.name = "MoreTipsLine"
		more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more.custom_minimum_size.x = 240
		vb.add_child(more)
		vb.add_child(tips)
	var card := UI.card(vb)
	card.name = "GoalsCard"
	return card


## Picture in front of a goal: the star still to win, or the heart that ran out.
static func _goal_mark(kind: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(MEDAL, MEDAL)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "star":
		var tex := UI.icon_tex("star", int(MEDAL), UI.GOLD)
		var back := UI.icon_tex("star", int(MEDAL) + 8, UI.INK)
		c.draw.connect(func():
			if tex != null and back != null:
				c.draw_texture_rect(back, Rect2(Vector2.ZERO, c.size).grow(2), false)
				c.draw_texture_rect(tex, Rect2(Vector2.ZERO, c.size).grow(-4), false))
	else:
		c.draw.connect(func(): CardFace.draw_emblem(c, kind, Rect2(Vector2.ZERO, c.size).grow(-4), UI.INDIGO, UI.INK, UI.PAPER_LIGHT))
	return c


## One question after every third battle, difficulty and fun in turn, so nobody is asked each time.
func _feedback_due() -> bool:
	return _battles() % FEEDBACK_EVERY == 0


func _battles() -> int:
	var n := 0
	for d: Dictionary in PT.load_all().values():
		n += int(d["attempts"])
	return n


## Optional, skippable feedback for the teacher's playtest data: three faces for how hard it was, two for how much fun.
func _feedback_row(ep_id: String) -> Control:
	var fun := _battles() % (FEEDBACK_EVERY * 2) == 0
	var kind := "fun" if fun else "diff"
	var row := HBoxContainer.new()
	row.name = "FeedbackRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S3)
	var thanks := HBoxContainer.new()  # takes the place of the faces not chosen
	thanks.visible = false
	thanks.add_child(UI.mark("ok", 24))
	var words := UI.label(Loc.t("plt_thanks"), UI.T_BODY, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false)
	thanks.add_child(words)
	var all: Array[Button] = []
	for v: String in (PT.FUNS if fun else PT.DIFFS):
		var b := _outline(UI.button(Loc.t("plt_%s_%s" % [kind, v]), func(): pass, Vector2(150, 60)))
		b.name = "Face_" + v
		b.icon = _face(v)
		b.accessibility_name = "%s %s" % [Loc.t("plt_ask"), b.text]
		b.set_meta("tip", Loc.t("plt_ask"))
		b.add_theme_constant_override("h_separation", UI.S2)
		b.pressed.connect(func():
			if b.has_meta("voted") or not PT.vote(ep_id, kind, v):
				return
			b.set_meta("voted", true)
			for o in all:
				o.visible = o == b
			thanks.visible = true)
		all.append(b)
		row.add_child(b)
	row.add_child(thanks)
	return row


## A face for each answer; the word beside it says the same.
static func _face(v: String) -> Texture2D:
	var mouth: String = {"easy": "M13 26H27", "ok": "M11 23Q20 34 29 23", "hard": "M12 28Q16 22 20 27T28 26", "boring": "M12 29Q20 21 28 29", "good": "M10 22Q20 38 30 22Z"}[v]
	var eyes: String = {"easy": "M10 17H16M24 17H30", "hard": "M10 13L16 17M30 13L24 17", "boring": "M10 17H16M24 17H30"}.get(v, "M13 14V18M27 14V18")
	var ink := "#" + UI.INK.to_html(false)
	return UI.SKIN._bake("face|" + v, int(FACE), int(FACE), "<circle cx='20' cy='20' r='18' fill='#%s' stroke='%s' stroke-width='2.5'/><path d='%s' fill='none' stroke='%s' stroke-width='3' stroke-linecap='round'/><path d='%s' fill='%s' stroke='%s' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/>" % [
		UI.GOLD_LIGHT.to_html(false), ink, eyes, ink, mouth, "#" + UI.RED.to_html(false) if v == "good" else "none", ink], true)
