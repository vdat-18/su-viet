extends Control
## "Xếp dòng thời gian": put up to 5 reached episodes in chronological order.
## The correct order is the episode order of index.json (the game's timeline).

var args: Dictionary = {}
var _eps: Array = []       # chosen episodes, in correct order
var _next_i := 0
var _mistakes := 0
var _content: VBoxContainer
var _msg: RichTextLabel
var _slots: HBoxContainer
var _grid: GridContainer
var _buttons: Dictionary = {}

const N := 5


func _ready() -> void:
	Sfx.music("story")
	_content = UI.page(self, Loc.t("order_title"), str(args.get("back", "menu")))
	var reached: Array = []
	for i in Data.episodes.size():
		var e: Dictionary = Data.episodes[i]
		var any := Save.episode_done(str(e["id"]))
		for c in e.get("codex", []):
			if Save.has_codex(str(c["id"])):
				any = true
				break
		if any:
			reached.append(i)
	if reached.size() < 3:
		_content.add_child(UI.label(Loc.t("order_need"), 24, UI.INDIGO))
		return
	reached.shuffle()
	var pick: Array = reached.slice(0, N)
	pick.sort()
	for i in pick:
		_eps.append(Data.episodes[i])
	_content.add_child(UI.label(Loc.t("order_help"), 22, UI.INDIGO))
	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override("separation", 10)
	_slots.custom_minimum_size = Vector2(0, 150)
	_content.add_child(_slots)
	_msg = UI.rich("", 22)
	_msg.custom_minimum_size = Vector2(0, 64)
	_content.add_child(_msg)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_content.add_child(_grid)
	var shuffled: Array = _eps.duplicate()
	shuffled.shuffle()
	for e in shuffled:
		var b := UI.button(Loc.pick(e["title"]), func(): _pick(e), Vector2(380, 70))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_grid.add_child(b)
		_buttons[str(e["id"])] = b


func _pick(e: Dictionary) -> void:
	var want: Dictionary = _eps[_next_i]
	if str(e["id"]) == str(want["id"]):
		Sfx.play("good")
		(_buttons[str(e["id"])] as Button).disabled = true
		var card := UI.panel()
		card.custom_minimum_size = Vector2(228, 140)
		var vb := VBoxContainer.new()
		card.add_child(vb)
		vb.add_child(UI.label(Loc.pick(e["year"]), 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(UI.label(Loc.pick(e["title"]), 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		_slots.add_child(card)
		_msg.text = "[color=#3f6b3a][b]" + Loc.t("order_right") + "[/b][/color]  " + Loc.pick(e["title"]) + " (" + Loc.pick(e["year"]) + "): " + Loc.pick(e.get("blurb", ""))
		_next_i += 1
		if _next_i >= _eps.size():
			_finish()
	else:
		_mistakes += 1
		Sfx.play("bad")
		_msg.text = "[color=#b8321f][b]" + Loc.t("order_wrong") + "[/b][/color]  " + Loc.pick(want["title"]) + " (" + Loc.pick(want["year"]) + ")"


func _finish() -> void:
	var merit := maxi(1, 6 - _mistakes * 2)
	Save.add_merit(merit)
	Save.save()
	Sfx.play("win")
	_grid.visible = false
	var txt: String = Loc.t("order_perfect") if _mistakes == 0 else Loc.t("order_done") % _mistakes
	_content.add_child(UI.label("%s   +%d %s" % [txt, merit, Loc.t("hud_merit")], 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(UI.button(Loc.t("review_again"), func(): Fx.goto("order", args), Vector2(220, 54)))
	_content.add_child(hb)
