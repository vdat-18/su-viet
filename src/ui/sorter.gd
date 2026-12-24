extends Control
## "Phan loai nguon": media-literacy game. Ten Su Ky cards, one at a time; the player puts each one into
## a bin: real history / legend or disputed / fiction made for the game. Then the card's own reason and
## source are shown. Keys 1, 2, 3 choose a bin, Enter or Space goes on. Wrong cards put a related quiz
## question on the review list (SRS.record, the same call quiz_panel.gd and review.gd use).
## Args: back (scene to return to, default "menu"), seed (int, for tests), n (cards, default 10).

const SG := preload("res://src/core/sorter_gen.gd")
const SRS := preload("res://src/core/srs.gd")
const WHY_CARD := "c17_contrast"   # existing codex card that shows why the label matters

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
var _content: VBoxContainer
var _body: VBoxContainer
var _bins: Array[Button] = []
var _next_btn: Button


func _ready() -> void:
	Sfx.music("story")
	_content = UI.page(self, Loc.t("so_title"), str(args.get("back", "menu")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_content.add_child(_body)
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
		_body.add_child(UI.label(Loc.t("so_empty"), 26, UI.INK))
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


func _show_card() -> void:
	_clear()
	answered = false
	var c: Dictionary = cards[idx]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	_body.add_child(head)
	var l1 := UI.label(Loc.t("so_card") % [idx + 1, cards.size()], 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	head.add_child(UI.label(Loc.t("so_streak") % streak, 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, false))
	_body.add_child(UI.label(Loc.t("so_intro"), 20, Color(UI.INK, 0.8)))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var t := UI.label(Loc.pick(c["title"]), 38, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(760, 0)
	vb.add_child(t)
	if Loc.bilingual:
		var t2 := UI.label(Loc.pick(c["title"], Loc.other()), 22, Color(UI.INK, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
		t2.custom_minimum_size = Vector2(760, 0)
		vb.add_child(t2)
	var f := UI.label(Loc.t("so_from") % [Loc.pick(c["year"]), Loc.pick(c["ep_title"])], 19, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	f.custom_minimum_size = Vector2(760, 0)
	vb.add_child(f)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	for i in SG.KINDS.size():
		var kind: String = SG.KINDS[i]
		var b := UI.button("%d. %s" % [i + 1, _kind_name(kind)], func(): choose(kind), Vector2(0, 96))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		_bins.append(b)
	if not _bins.is_empty():
		_bins[0].grab_focus()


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
	_show_feedback(c, kind, ok)
	return ok


func _show_feedback(c: Dictionary, picked: String, ok: bool) -> void:
	_clear()
	var head := HBoxContainer.new()
	_body.add_child(head)
	var l1 := UI.label(Loc.t("so_card") % [idx + 1, cards.size()], 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	head.add_child(UI.label(Loc.t("so_streak") % streak, 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, false))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var res := UI.label(Loc.t("so_right") if ok else Loc.t("so_wrong") % _kind_name(str(c["kind"])), 30, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	res.custom_minimum_size = Vector2(760, 0)
	vb.add_child(res)
	vb.add_child(UI.rich(UI.kind_badge(str(c["kind"])), 22))
	var ttl := UI.label(Loc.pick(c["title"]), 26, UI.INK)
	ttl.custom_minimum_size = Vector2(760, 0)
	vb.add_child(ttl)
	var why := UI.label(Loc.t("so_reason") % Loc.pick(c["reason"]), 22, UI.INK)
	why.custom_minimum_size = Vector2(760, 0)
	vb.add_child(why)
	if Loc.bilingual:
		var why2 := UI.label(Loc.pick(c["reason"], Loc.other()), 19, Color(UI.INK, 0.65))
		why2.custom_minimum_size = Vector2(760, 0)
		vb.add_child(why2)
	if str(c["src"]) != "":
		var src := UI.label(Loc.t("so_source") % str(c["src"]), 18, Color(UI.INK, 0.7))
		src.custom_minimum_size = Vector2(760, 0)
		vb.add_child(src)
	var full := UI.label(Loc.pick(c["body"]), 20, UI.INK)
	full.custom_minimum_size = Vector2(760, 0)
	full.visible = false
	var more := UI.button(Loc.t("so_more"), func(): pass, Vector2(260, 46))
	more.pressed.connect(func():
		full.visible = true
		more.visible = false)
	vb.add_child(more)
	vb.add_child(full)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(pn)
	_body.add_child(sc)
	var last := idx >= cards.size() - 1
	_next_btn = UI.primary(UI.button(Loc.t("so_finish") if last else Loc.t("so_next"), advance, Vector2(320, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_next_btn)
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
	Sfx.play("win" if right * 2 >= cards.size() else "lose")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.add_child(UI.label(Loc.t("so_done") % [right, cards.size()], 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("so_best") % best, 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if missed.is_empty():
		vb.add_child(UI.label(Loc.t("so_all_right"), 22, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(UI.label(Loc.t("so_missed"), 22, UI.INDIGO))
		for c in missed:
			var r := UI.label(Loc.t("so_missed_row") % [Loc.pick(c["title"]), _kind_name(str(c["kind"]))], 19, UI.INK)
			r.custom_minimum_size = Vector2(760, 0)
			vb.add_child(r)
		var rv := Loc.t("so_review_added") % review_ids.size() if not review_ids.is_empty() else Loc.t("so_review_none")
		var rl := UI.label(rv, 19, UI.GREEN)
		rl.custom_minimum_size = Vector2(760, 0)
		vb.add_child(rl)
	vb.add_child(UI.label(Loc.t("so_why_title"), 24, UI.INDIGO))
	var w1 := UI.label(Loc.t("so_why_1"), 20, UI.INK)
	w1.custom_minimum_size = Vector2(760, 0)
	vb.add_child(w1)
	if Data.codex.has(WHY_CARD):
		var wc: Dictionary = Data.codex[WHY_CARD]
		var w2 := UI.label(Loc.t("so_why_ex") % [Loc.pick(wc["title"]), Loc.pick(wc["body"])], 20, UI.INK)
		w2.custom_minimum_size = Vector2(760, 0)
		vb.add_child(w2)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(pn)
	_body.add_child(sc)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("so_again"), func(): Fx.goto("sorter", args), Vector2(240, 60)))
	hb.add_child(again)
	hb.add_child(UI.button(Loc.t("so_codex"), func(): Fx.goto("codex", {"back": "sorter"}), Vector2(240, 60)))
	again.grab_focus()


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
