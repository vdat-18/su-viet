extends Control
## Holiday screen: the story of a holiday (src/data/seasons.json) and one 3-choice question.
## No shaming: a wrong answer shows the right one with a short explanation. Finishing marks it done
## (core/seasons.gd, Save key "seasons_done"). Draft content (needs teacher review).
## Args: back (default "menu"), id (event; default = the active one today), year (default = today's year),
##       day / month / year (optional: pretend date, for testing).

const Seasons := preload("res://src/core/seasons.gd")
const Today := preload("res://src/core/today.gd")
const Badges := preload("res://src/core/badges.gd")
const W := 820.0

var args: Dictionary = {}
var _ev: Dictionary = {}
var _year := 0
var _box: VBoxContainer
var _choices: Array[Button] = []
var _answered := false
var _other: Label


func _ready() -> void:
	var back := str(args.get("back", "menu"))
	var content := UI.page(self, Loc.t("se_title"), back)
	var now := Today.today_date()
	if args.has("day") and args.has("month"):
		now = {"d": int(args["day"]), "m": int(args["month"]), "y": int(args.get("year", now["y"]))}
	var id := str(args.get("id", ""))
	if id != "":
		_ev = Seasons.get_event(id)
		_year = int(args.get("year", now["y"]))
	else:
		var a := Seasons.active(now)
		if not a.is_empty():
			_ev = Seasons.get_event(str(a["id"]))
			_year = int(a["year"])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 12)
	sc.add_child(_box)
	if _ev.is_empty():
		_add(UI.label(Loc.t("se_none"), 24))
		return
	_add(UI.label(Loc.pick(_ev["title"]), 34, UI.RED))
	_add(UI.label(Loc.pick(_ev["story"]), 23))
	if bool(_ev.get("draft", false)):
		_add(UI.label(Loc.t("se_draft"), 16, Color(UI.INK, 0.6)))
	_build_quiz()
	if Loc.bilingual:  # last, so it never pushes the answers off the screen
		_other = UI.label(Loc.pick(_ev["story"], Loc.other()), 19, Color(UI.INK, 0.7))
		_add(_other)


func _add(c: Control) -> void:
	c.custom_minimum_size = Vector2(W, c.custom_minimum_size.y)
	_box.add_child(c)


func _build_quiz() -> void:
	var q: Dictionary = _ev["quiz"]
	_add(UI.label(Loc.t("se_quiz_head"), 26, UI.INDIGO))
	_add(UI.label(Loc.pick(q["q"]), 24))
	var order := range((q["choices"] as Array).size())
	order.shuffle()  # the right answer must not sit in a predictable place
	_choices.resize(order.size())  # kept by data index; shown in the shuffled order
	for idx: int in order:
		var b := UI.button(Loc.pick((q["choices"] as Array)[idx]), func(): _answer(idx), Vector2(W, 60))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", UI.fs(21))
		_box.add_child(b)
		_choices[idx] = b


func _answer(idx: int) -> void:
	if _answered:
		return
	_answered = true
	var q: Dictionary = _ev["quiz"]
	var right := int(q["correct"])
	for k in _choices.size():
		var b := _choices[k]
		var txt := Loc.pick((q["choices"] as Array)[k])
		if k == right:
			b.text = "✔ " + txt + "  (" + Loc.t("se_right") + ")"
		elif k == idx:
			b.text = "✘ " + txt
		b.disabled = k != right and k != idx
	var right_txt := Loc.pick((q["choices"] as Array)[right])
	_add(UI.label(Loc.t("se_right") if idx == right else Loc.t("se_wrong") % right_txt, 24, UI.INDIGO))
	_add(UI.label(Loc.t("se_why") % Loc.pick(q["why"]), 21))
	Seasons.award(str(_ev["id"]), _year)
	Badges.ensure_strings()
	for id: String in Badges.take_new():  # the reward is shown here, not after some later battle
		_add(UI.label("★ %s %s - %s" % [Loc.t("album_new_badge"), Loc.t("badge_" + id), Loc.t("badge_%s_d" % id)], 22, UI.RED))
	_add(UI.label(Loc.t("se_finished"), 21, Color(UI.INK, 0.8)))
	_box.add_child(UI.button(Loc.t("se_to_menu"), func(): Fx.goto(str(args.get("back", "menu"))), Vector2(W, 56)))
	if _other:
		_box.move_child(_other, -1)
