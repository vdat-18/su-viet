extends Control
## "Phan loai nguon": media-literacy game. Ten Su Ky cards, one at a time; the player puts each one into
## a bin: real history / legend or disputed / fiction made for the game. Then the card's own reason and
## source are shown. Keys 1, 2, 3 choose a bin, Enter or Space goes on. Wrong cards put a related quiz
## question on the review list (SRS.record, the same call quiz_panel.gd and review.gd use).
## Header, feedback card and end card come from game_shell.gd.
## Args: back (scene to return to, default "menu"), seed (int, for tests), n (cards, default 10).

const Shell := preload("res://src/ui/game_shell.gd")
const SG := preload("res://src/core/sorter_gen.gd")
const SRS := preload("res://src/core/srs.gd")
const WHY_CARD := "c17_contrast"   # existing codex card that shows why the label matters
const LOOK := {"true": ["jade", "scroll"], "legend": ["gold", "lantern"], "fiction": ["indigo", "kite"]}  # bin -> tone, icon

var args: Dictionary = {}
var cards: Array = []
var idx := 0
var right := 0
var streak := 0
var best := 0
var answered := false
var finished := false
var missed: Array = []        # cards answered wrongly
var review_ids: Array = []    # quiz ids put on the review list
var _body: VBoxContainer
var _card_lbl: Label
var _streak_lbl: Label
var _bins: Array[Button] = []
var _next_btn: Button


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("so_title"), str(args.get("back", "menu")), {"help": Shell.steps([Loc.t("so_intro")])})
	_card_lbl = Shell.stat(_body, "card", "scroll")
	_streak_lbl = Shell.stat(_body, "streak", "star")
	start(int(args.get("seed", Time.get_ticks_usec())), int(args.get("n", 10)))


## (Re)start a session.
func start(seed_value: int, n: int = 10) -> void:
	cards = SG.session(seed_value, n)
	idx = 0
	right = 0
	streak = 0
	best = 0
	answered = false
	finished = false
	missed.clear()
	review_ids.clear()
	if cards.is_empty():
		_clear()
		Shell.intro(_body, {"lead": Loc.t("so_title"), "steps": [Loc.t("so_empty")]})
		return
	_show_card()


func _clear() -> void:
	_bins.clear()
	_next_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _kind_name(kind: String) -> String:
	return Loc.t("kind_" + kind)


func _hud() -> void:
	_card_lbl.text = Loc.t("so_card") % [idx + 1, cards.size()]
	_streak_lbl.text = Loc.t("so_streak") % streak


## The lesson's own illustration on a paper mat; null when there is none.
func _print_of(ep_id: String) -> Control:
	var tex := Fx.tex(str(Data.episode(ep_id).get("art", {}).get("card", "")))
	if tex == null:
		return null
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(378, 252)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel", UI.box(UI.PAPER_LIGHT, UI.INK, 4, 3, 7))
	mat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mat.add_child(pic)
	return mat


func _show_card() -> void:
	_clear()
	answered = false
	_hud()
	var c: Dictionary = cards[idx]
	var room := get_viewport_rect().size
	var low := room.y < 600.0
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2 if low else UI.S3)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var coins := UI.pips(idx, cards.size(), 18)
	coins.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(coins)
	vb.add_child(UI.heading(Loc.pick(c["title"]), UI.T_H2 if low else UI.T_H1, UI.RED))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(c["title"], Loc.other()), UI.T_BODY, UI.INK_SOFT))
	vb.add_child(UI.label(Loc.t("so_from") % [Loc.pick(c["year"]), Loc.pick(c["ep_title"])], UI.T_CAPTION, UI.INK_SOFT))
	for l in vb.get_children():
		if l is Label:
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S5)
	var pic := _print_of(str(c["ep"])) if not low else null
	if pic != null:
		row.add_child(pic)
	row.add_child(vb)
	var inset := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 2 if low else 10)
	inset.add_child(row)
	var sheet := UI.panel(inset)
	sheet.custom_minimum_size.x = minf(1040.0, room.x - 80.0)
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(sheet)
	_body.add_child(cc)
	var ask := UI.label(Loc.t("so_intro"), UI.T_CAPTION if low else UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	ask.custom_minimum_size.x = minf(860.0, room.x - 80.0)  # two even lines
	ask.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(ask)
	var bins := HBoxContainer.new()
	bins.add_theme_constant_override("separation", UI.S4)
	_body.add_child(bins)
	for i in SG.KINDS.size():
		var kind: String = SG.KINDS[i]
		var b := UI.button_icon(LOOK[kind][1], "%d. %s" % [i + 1, _kind_name(kind)], func(): choose(kind), Vector2(120, 64 if low else 124))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION if low else UI.T_H3))
		UI.tone(b, LOOK[kind][0])
		bins.add_child(b)
		_bins.append(b)
	if not _bins.is_empty():
		_bins[0].grab_focus()
	UI.enter(sheet)


## Player picks a bin (kind = "true" | "legend" | "fiction"). Returns true when correct. Ignored when
## the card is already answered or the session is over (returns false).
func choose(kind: String) -> bool:
	if answered or finished or idx >= cards.size() or not SG.KINDS.has(kind):
		return false
	answered = true
	var c: Dictionary = cards[idx]
	var ok: bool = kind == str(c["kind"])
	if ok:
		right += 1
		streak += 1
		best = maxi(best, streak)
		Sfx.play("good")
	else:
		streak = 0
		missed.append(c)
		for q in c["qids"]:
			SRS.record(str(q), false)
			if not review_ids.has(str(q)):
				review_ids.append(str(q))
		Sfx.play("bad")
	_show_feedback(c, ok)
	_hud()
	if ok:
		Shell.bump(_streak_lbl)
	return ok


func _show_feedback(c: Dictionary, ok: bool) -> void:
	_clear()
	var kind := str(c["kind"])
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", UI.S1)
	top.add_child(UI.rich("[b]" + UI.kind_badge(kind) + "[/b]", UI.T_BODY))
	top.add_child(UI.heading(Loc.pick(c["title"]), UI.T_H2, UI.INK))
	vb.add_child(UI.card(top, LOOK[kind][0]))
	vb.add_child(UI.label(Loc.t("so_reason") % Loc.pick(c["reason"]), UI.T_BODY))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(c["reason"], Loc.other()), UI.T_CAPTION, UI.INK_SOFT))
	if str(c["src"]) != "":
		vb.add_child(UI.well(UI.label(Loc.t("so_source") % str(c["src"]), UI.T_CAPTION)))
	var full := UI.label(Loc.pick(c["body"]), UI.T_BODY)
	full.visible = false
	var more := UI.quiet(UI.button_icon("book", Loc.t("so_more"), func(): pass, Vector2(260, 56)))
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.pressed.connect(func():
		full.visible = true
		more.visible = false
		if _next_btn != null:
			_next_btn.grab_focus())
	vb.add_child(more)
	vb.add_child(full)
	var last := idx >= cards.size() - 1
	var card := Shell.finish(_body, {"won": false, "body": vb,  # the seal and the green head are for the end of the round
		"head": Loc.t("so_right") if ok else Loc.t("so_wrong") % _kind_name(kind),
		"buttons": [[Loc.t("so_finish") if last else Loc.t("so_next"), advance, "primary", "Next"]]})
	var head := card.find_child("ShellHead", true, false)
	head.add_child(UI.mark("ok" if ok else "bad", 36.0))
	head.move_child(head.get_child(-1), 0)
	if ok:
		(head.find_children("*", "Label", true, false)[0] as Label).add_theme_color_override("font_color", UI.GREEN)
	_next_btn = card.find_child("Next", true, false)
	_next_btn.grab_focus()


## Go on to the next card, or to the results after the last one. Ignored before the card is answered.
func advance() -> void:
	if not answered or finished:
		return
	idx += 1
	if idx >= cards.size():
		_show_results()
	else:
		_show_card()


func _show_results() -> void:
	finished = true
	answered = false
	if not review_ids.is_empty():
		Save.save()
	_clear()
	var won := right * 2 >= cards.size()
	Sfx.play("win" if won else "lose")
	var stats: Array = [Loc.t("so_best") % best]
	var learn: Array = []
	var note := ""
	if missed.is_empty():
		stats.append(Loc.t("so_all_right"))
	else:
		for c in missed:
			learn.append(Loc.t("so_missed_row") % [Loc.pick(c["title"]), _kind_name(str(c["kind"]))])
		note = Loc.t("so_review_added") % review_ids.size() if not review_ids.is_empty() else Loc.t("so_review_none")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	vb.add_child(UI.heading(Loc.t("so_why_title"), UI.T_H3, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("so_why_1"), UI.T_BODY))
	if Data.codex.has(WHY_CARD):
		var wc: Dictionary = Data.codex[WHY_CARD]
		vb.add_child(UI.label(Loc.t("so_why_ex") % [Loc.pick(wc["title"]), Loc.pick(wc["body"])], UI.T_CAPTION))
	Shell.finish(_body, {"won": won, "seal": Shell.tier(won, false, right, cards.size()),
		"head": Loc.t("so_done") % [right, cards.size()], "score": right, "score_fmt": "%d/" + str(cards.size()),
		"stats": stats, "learn_title": Loc.t("so_missed"), "learn": learn, "body": UI.card(vb, "indigo"), "note": note,
		"buttons": [[Loc.t("so_codex"), func(): Fx.goto("codex", {"back": "sorter"}), ""],
			[Loc.t("so_again"), func(): Fx.goto("sorter", args), "primary", "Again"]]})


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if not answered and not finished:
		var n := -1
		if k >= KEY_1 and k <= KEY_3:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_3:
			n = k - KEY_KP_1
		if n >= 0 and not cards.is_empty():
			choose(SG.KINDS[n])
			get_viewport().set_input_as_handled()
	elif answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()
