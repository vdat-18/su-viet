extends Control
## Hỏi nhanh 60 giây: an arcade speed round. Each question from the episode quiz banks is shown
## with two answers: the right one and one wrong choice from the same question. +1 per right
## answer, plus a streak bonus. Keys: left / right arrows or A / D.
## Questions come from finished episodes; when none is finished, from every episode.
## Best score: Save key "bz_best" (generic Save.get_v / set_v). Nothing else is written:
## no SRS, no quiz log, no merit.
## Args: back (scene to return to, default "explore").

const Platform := preload("res://src/core/platform.gd")
const SRS := preload("res://src/core/srs.gd")
const STRINGS := "res://src/data/ui/blitz.json"
const ROUND_TIME := 60.0
const BEST_KEY := "bz_best"

var args: Dictionary = {}
var _body: VBoxContainer
var _playing := false
var _time_left := 0.0
var _score := 0
var _combo := 0
var _best_combo := 0
var _right := 0
var _asked := 0
var _pool: Array = []
var _from_done := false
var _cur: Dictionary = {}
var _opts: Array = []        # [choice index on left, choice index on right]
var _time_lbl: Label
var _score_lbl: Label
var _combo_lbl: Label
var _q_lbl: Label
var _fb_lbl: Label
var _btns: Array[Button] = []


## Loc does not merge src/data/ui/*.json, so add ours. Safe to call any number of times.
static func ensure_strings() -> void:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


## Questions usable here: history questions with at least two choices, from finished
## episodes (or every episode when none is finished). Returns {"qs": Array, "done": bool}.
static func build_pool() -> Dictionary:
	var done: Array = []
	for e in Data.episodes:
		if Save.episode_done(str(e["id"])):
			done.append(str(e["id"]))
	var qs: Array = []
	for q in Data.quiz:
		if SRS.is_vocab(q) or (q.get("choices", []) as Array).size() < 2:
			continue
		if done.is_empty() or done.has(str(q.get("episode", ""))):
			qs.append(q)
	return {"qs": qs, "done": not done.is_empty(), "n": done.size()}


## Points for a right answer given the streak including it: 1, then +1 every 3 in a row (max +3).
static func points_for(combo: int) -> int:
	return 1 + mini(combo / 3, 3)


## Two answer slots: the right choice and one random wrong choice, in random order.
static func two_options(q: Dictionary) -> Array:
	var n := (q.get("choices", []) as Array).size()
	var ans := int(q.get("answer", 0))
	var wrong: Array = []
	for i in n:
		if i != ans:
			wrong.append(i)
	if wrong.is_empty():
		return [ans, ans]
	var w: int = wrong[randi() % wrong.size()]
	return [ans, w] if randf() < 0.5 else [w, ans]


static func best() -> int:
	return int(Save.get_v(BEST_KEY, 0))


func _ready() -> void:
	ensure_strings()
	_body = UI.page(self, Loc.t("bz_title"), str(args.get("back", "explore")))
	var info := build_pool()
	_pool = info["qs"]
	_from_done = bool(info["done"])
	_intro(int(info["n"]))


func _clear() -> VBoxContainer:
	for c in _body.get_children():
		c.queue_free()
	_btns.clear()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(820, 0)
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(UI.panel(vb))
	_body.add_child(cc)
	return vb


func _text(vb: VBoxContainer, text: String, size: int, color: Color = UI.INK) -> Label:
	var l := UI.label(text, size, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(800, 0)
	vb.add_child(l)
	return l


func _intro(n_done: int) -> void:
	var vb := _clear()
	_text(vb, Loc.t("bz_intro"), 26, UI.RED)
	if Platform.show_keys():
		_text(vb, Loc.t("bz_keys"), 20)
	if _pool.is_empty():
		_text(vb, Loc.t("bz_empty"), 22, UI.INDIGO)
		return
	_text(vb, Loc.t("bz_pool_done") % n_done if _from_done else Loc.t("bz_pool_all"), 20, UI.INDIGO)
	if best() > 0:
		_text(vb, Loc.t("bz_best") % best(), 22, UI.GOLD_TEXT)
	var b := UI.primary(UI.button(Loc.t("bz_start"), _start, Vector2(280, 64)))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	b.call_deferred("grab_focus")


func _start() -> void:
	_playing = true
	_time_left = ROUND_TIME
	_score = 0
	_combo = 0
	_best_combo = 0
	_right = 0
	_asked = 0
	_pool.shuffle()
	var vb := _clear()
	var hud := HBoxContainer.new()
	hud.alignment = BoxContainer.ALIGNMENT_CENTER
	hud.add_theme_constant_override("separation", 40)
	vb.add_child(hud)
	_time_lbl = UI.label("", 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
	_score_lbl = UI.label("", 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	_combo_lbl = UI.label("", 26, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER, false)
	hud.add_child(_time_lbl)
	hud.add_child(_score_lbl)
	hud.add_child(_combo_lbl)
	_q_lbl = _text(vb, "", 28)
	_q_lbl.custom_minimum_size = Vector2(800, 110)
	_q_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)
	for slot in 2:
		var b := UI.button("", func(): _answer(slot), Vector2(390, 120))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UI.fs(24))
		b.focus_mode = Control.FOCUS_NONE   # the round is played with left/right keys or taps
		row.add_child(b)
		_btns.append(b)
	_fb_lbl = _text(vb, "", 22, UI.GREEN)
	_fb_lbl.custom_minimum_size = Vector2(800, 64)
	_hud()
	_next()


func _hud() -> void:
	_time_lbl.text = Loc.t("bz_time") % ceili(maxf(_time_left, 0.0))
	_score_lbl.text = Loc.t("bz_score") % _score
	_combo_lbl.text = Loc.t("bz_combo") % _combo


func _next() -> void:
	if _pool.is_empty():
		return
	_cur = _pool[_asked % _pool.size()]
	if _asked > 0 and _asked % _pool.size() == 0:
		_pool.shuffle()
		_cur = _pool[0]
	_opts = two_options(_cur)
	_q_lbl.text = Loc.pick(_cur.get("q", ""))
	var ch: Array = _cur.get("choices", [])
	for slot in 2:
		_btns[slot].text = Loc.pick(ch[int(_opts[slot])]).replace("[i]", "").replace("[/i]", "")


func _answer(slot: int) -> void:
	if not _playing or _cur.is_empty():
		return
	_asked += 1
	var ans := int(_cur.get("answer", 0))
	if int(_opts[slot]) == ans:
		_combo += 1
		_best_combo = maxi(_best_combo, _combo)
		_right += 1
		var pts := points_for(_combo)
		_score += pts
		_fb_lbl.text = Loc.t("bz_right") % pts
		_fb_lbl.add_theme_color_override("font_color", UI.GREEN)
		Sfx.play("click")
	else:
		_combo = 0
		var ch: Array = _cur.get("choices", [])
		_fb_lbl.text = Loc.t("bz_wrong") % Loc.pick(ch[ans]).replace("[i]", "").replace("[/i]", "")
		_fb_lbl.add_theme_color_override("font_color", UI.RED)
	_hud()
	_next()


func _process(delta: float) -> void:
	if not _playing:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_end()
	else:
		_hud()


func _input(e: InputEvent) -> void:
	if not _playing or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if k == KEY_LEFT or k == KEY_A:
		_answer(0)
		get_viewport().set_input_as_handled()
	elif k == KEY_RIGHT or k == KEY_D:
		_answer(1)
		get_viewport().set_input_as_handled()


func _end() -> void:
	_playing = false
	var prev := best()
	var is_best := _score > prev
	if is_best:
		Save.set_v(BEST_KEY, _score)
	var vb := _clear()
	_text(vb, Loc.t("bz_over"), 34, UI.RED)
	_text(vb, Loc.t("bz_final") % _score, 30)
	_text(vb, Loc.t("bz_stats") % [_right, _asked, _best_combo], 22)
	if is_best and _score > 0:
		Sfx.play("win")
		_text(vb, Loc.t("bz_new_best"), 26, UI.GOLD_TEXT)
	_text(vb, Loc.t("bz_best") % best(), 22, UI.GOLD_TEXT)
	var b := UI.primary(UI.button(Loc.t("bz_again"), _start, Vector2(280, 64)))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	b.call_deferred("grab_focus")
