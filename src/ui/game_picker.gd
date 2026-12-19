extends Control
## "Chơi gì hôm nay?": three big-button questions (time, mood, who) -> three suggestion cards.
## Nothing has to be answered: "Just suggest" and "Surprise me" skip ahead. Static screen, no _process.
## Logic: src/core/picker_logic.gd. Catalog: src/data/game_catalog.json (AI draft, needs review).
## Save key: gp_recent (routes opened from here, newest last). Args: back (default "explore").

const PL := preload("res://src/core/picker_logic.gd")

var args: Dictionary = {}
var step := 0                 # 0..2 = questions, 3 = results
var answers := {"time": 0, "mood": "", "who": ""}
var picks: Array = []
var shown: Array = []         # routes already shown, so "Other picks" gives new ones
var seed_v := 1
var _content: VBoxContainer
var _body: Control


func _ready() -> void:
	seed_v = int(Time.get_unix_time_from_system()) % 100000
	_content = UI.page(self, Loc.t("gp_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(_body)
	_show()


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _compact() -> bool:
	return get_viewport().get_visible_rect().size.y < 500.0


func _show() -> void:
	_clear()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)
	if step >= 3:
		_results(col)
	else:
		_question(col)


func _question(col: VBoxContainer) -> void:
	var keys: Array
	var field: String
	var q: String
	if step == 0:
		keys = [[2, "gp_t2"], [5, "gp_t5"], [15, "gp_t15"]]
		field = "time"
		q = "gp_q_time"
	elif step == 1:
		keys = [["calm", "gp_m_calm"], ["action", "gp_m_action"], ["think", "gp_m_think"], ["creative", "gp_m_creative"]]
		field = "mood"
		q = "gp_q_mood"
	else:
		keys = [["solo", "gp_w_solo"], ["family", "gp_w_family"]]
		field = "who"
		q = "gp_q_who"
	col.add_child(UI.label(Loc.t("gp_step") % (step + 1), 18, Color(UI.INK, 0.65)))
	col.add_child(UI.label(Loc.t(q), 30, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	var h := 64.0 if _compact() else 84.0
	for k in keys:
		var b := UI.button(Loc.t(k[1]), func():
			answers[field] = k[0]
			step += 1
			if step >= 3:
				_compute(true)
			_show(), Vector2(0, h))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	var skip := UI.primary(UI.button(Loc.t("gp_skip"), func():
		step = 3
		_compute(true)
		_show(), Vector2(0, 60)))
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(skip)
	var rnd := UI.button(Loc.t("gp_random"), func():
		answers = {"time": 0, "mood": "", "who": ""}
		step = 3
		seed_v += 1
		_compute(true)
		_show(), Vector2(0, 60))
	rnd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rnd)


func _compute(reset_shown: bool) -> void:
	if reset_shown:
		shown = []
	var recent := PL.recent_routes(Save.d)
	picks = PL.pick(PL.catalog(), answers, seed_v, recent, shown)
	for it: Dictionary in picks:
		shown.append(it["route"])


func _results(col: VBoxContainer) -> void:
	col.add_child(UI.label(Loc.t("gp_result"), 30, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var wide := get_viewport().get_visible_rect().size.x >= 700.0
	var grid := GridContainer.new()
	grid.columns = 3 if wide else 1
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	for it: Dictionary in picks:
		grid.add_child(_card(it))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	var more := UI.button(Loc.t("gp_more"), func():
		seed_v += 1
		_compute(false)
		_show(), Vector2(0, 60))
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(more)
	var rnd := UI.button(Loc.t("gp_random"), func():
		answers = {"time": 0, "mood": "", "who": ""}
		seed_v += 1
		_compute(true)
		_show(), Vector2(0, 60))
	rnd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rnd)
	var again := UI.button(Loc.t("gp_again"), func():
		step = 0
		answers = {"time": 0, "mood": "", "who": ""}
		_show(), Vector2(0, 60))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(again)
	col.add_child(UI.label(Loc.t("gp_note"), 16, Color(UI.INK, 0.6)))


func _card(it: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(UI.label(Loc.t(str(it["title_key"])), 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var meta := "%s · %s" % [Loc.t("gp_min") % int(it["minutes"]), Loc.t("gp_type_" + str(it["type"]))]
	if str(it["players"]) == "family":
		meta += " · " + Loc.t("gp_players_family")
	box.add_child(UI.label(meta, 17, Color(UI.INK, 0.7)))
	box.add_child(UI.label(Loc.t("gp_d_" + str(it["route"])), 19, UI.INK))
	var route := str(it["route"])
	var play := UI.primary(UI.button(Loc.t("gp_play"), func():
		Save.set_v("gp_recent", PL.push_recent(Save.get_v("gp_recent", []), route))
		Fx.goto(route, {"back": "game_picker"}), Vector2(0, 60)))
	box.add_child(play)
	return UI.panel(box)


## Test helper: every Button on the screen is at least 56 px tall.
func _buttons_ok() -> bool:
	return _all_ok(self)


func _all_ok(n: Node) -> bool:
	if n is Button and (n as Button).custom_minimum_size.y < 56.0:
		return false
	for c in n.get_children():
		if not _all_ok(c):
			return false
	return true
