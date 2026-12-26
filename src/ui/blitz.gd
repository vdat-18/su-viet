extends Control
## Hỏi nhanh 60 giây: an arcade speed round. Each question from the episode quiz banks is shown
## with two answers: the right one and one wrong choice from the same question. +1 per right
## answer, plus a streak bonus. Keys: left / right arrows or A / D.
## Questions come from finished episodes; when none is finished, from every episode.
## The header, the rules, the score plaque and the end card come from game_shell.gd.
## Best score: Save key "bz_best" (generic Save.get_v / set_v). Nothing else is written:
## no SRS, no quiz log, no merit.
## Args: back (scene to return to, default "explore").

const Platform := preload("res://src/core/platform.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const SRS := preload("res://src/core/srs.gd")
const STRINGS := "res://src/data/ui/blitz.json"
const ROUND_TIME := 60.0
const BEST_KEY := "bz_best"
const HURRY := 10            # seconds left when the clock turns red
const LEARN_MAX := 3         # missed questions shown again on the end card

var args: Dictionary = {}
var _body: VBoxContainer
var _playing := false
var _paused := false         # the help sheet is open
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
var _fb_ok: Control
var _fb_bad: Control
var _bar: ProgressBar
var _shown_sec := -1
var _missed: Array = []      # questions answered wrong in this round, each once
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
	_body = Shell.open(self, Loc.t("bz_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("bz_intro")]), "keys": Loc.t("bz_keys"), "on_help": _on_help})
	var info := build_pool()
	_pool = info["qs"]
	_from_done = bool(info["done"])
	_intro(int(info["n"]))


func _clear() -> void:
	_btns.clear()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


## The clock stands still while the rules are open, and the question is out of sight.
func _on_help(open: bool) -> void:
	_paused = open
	_body.visible = not (open and _playing)


func _intro(n_done: int) -> void:
	_clear()
	if _pool.is_empty():
		Shell.intro(_body, {"steps": [Loc.t("bz_empty")]})
		return
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("bz_intro")]), "keys": Loc.t("bz_keys"),
		"best": Loc.t("bz_best") % best() if best() > 0 else "", "seal": "done" if best() > 0 else "",
		"note": Loc.t("bz_pool_done") % n_done if _from_done else Loc.t("bz_pool_all"),
		"start_text": Loc.t("bz_start"), "start": _start})


func _start() -> void:
	_playing = true
	_time_left = ROUND_TIME
	_score = 0
	_combo = 0
	_best_combo = 0
	_right = 0
	_asked = 0
	_missed.clear()
	_shown_sec = -1
	_pool.shuffle()
	_clear()
	_time_lbl = Shell.stat(_body, "time", "clock", 52)
	_score_lbl = Shell.stat(_body, "score", "coin")
	_combo_lbl = Shell.stat(_body, "streak")
	var low := get_viewport_rect().size.y < 600.0
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2 if low else UI.S4)
	var sheet := UI.panel(vb)
	sheet.custom_minimum_size.x = minf(940.0, get_viewport_rect().size.x - 80.0)
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(sheet)
	_body.add_child(cc)
	_bar = UI.bar("gold", 16)
	_bar.max_value = ROUND_TIME
	vb.add_child(_bar)
	_q_lbl = UI.heading("", UI.T_H3, UI.INK)
	_q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_q_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_q_lbl.custom_minimum_size.y = 56 if low else 120
	vb.add_child(_q_lbl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	vb.add_child(row)
	for slot in 2:
		var b := UI.button("", func(): _answer(slot), Vector2(200, 64 if low else 132))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_H3))
		b.focus_mode = Control.FOCUS_NONE   # the round is played with left/right keys or taps
		UI.tone(b, "indigo" if slot == 0 else "gold")
		row.add_child(b)
		_btns.append(b)
	var fb := HBoxContainer.new()
	fb.alignment = BoxContainer.ALIGNMENT_CENTER
	fb.custom_minimum_size.y = 32 if low else 64
	fb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(fb)
	_fb_ok = UI.mark("ok")
	_fb_bad = UI.mark("bad")
	for m: Control in [_fb_ok, _fb_bad]:
		m.visible = false
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fb.add_child(m)
	_fb_lbl = UI.heading("", UI.T_BODY, UI.GREEN)
	_fb_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_fb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fb.add_child(_fb_lbl)
	UI.enter(sheet)
	_tally()
	_hud()
	_next()


## Runs every frame: a text is only set when it changes.
func _hud() -> void:
	var sec := ceili(maxf(_time_left, 0.0))
	if sec != _shown_sec:
		_shown_sec = sec
		_bar.value = sec
		_time_lbl.text = "%d:%02d" % [sec / 60, sec % 60]
		var ink := UI.RED_LIGHT if sec <= HURRY else UI.GOLD_LIGHT
		if sec == HURRY or sec == int(ROUND_TIME):
			_time_lbl.set_meta("ink", ink)
			_time_lbl.add_theme_color_override("font_color", ink)
			if sec == HURRY:
				Shell.bump(_time_lbl)


func _tally() -> void:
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
	_q_lbl.text = _plain(_cur.get("q", ""))
	var ch: Array = _cur.get("choices", [])
	for slot in 2:
		_btns[slot].text = _plain(ch[int(_opts[slot])])
	if get_viewport_rect().size.y < 600.0:  # a low window: long answers get smaller letters
		var long := maxi(_btns[0].text.length(), _btns[1].text.length()) > 40
		for b in _btns:
			b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION if long else UI.T_H3))


func _plain(v: Variant) -> String:
	return Loc.pick(v).replace("[i]", "").replace("[/i]", "")


func _answer(slot: int) -> void:
	if not _playing or _paused or _cur.is_empty():
		return
	_asked += 1
	var ans := int(_cur.get("answer", 0))
	var ok := int(_opts[slot]) == ans
	if ok:
		_combo += 1
		_best_combo = maxi(_best_combo, _combo)
		_right += 1
		var pts := points_for(_combo)
		_score += pts
		_say(Loc.t("bz_right") % pts, true)
		Sfx.play("click")
	else:
		_combo = 0
		_say(Loc.t("bz_wrong") % _plain(_cur.get("choices", [])[ans]), false)
		if not _missed.has(_cur):
			_missed.append(_cur)
	_tally()
	if ok:
		Shell.bump(_score_lbl)
		if _combo > 1 and points_for(_combo) > points_for(_combo - 1):
			Shell.bump(_combo_lbl)
	_next()


## The last answer, right or wrong, on one or two lines.
func _say(text: String, ok: bool) -> void:
	_fb_ok.visible = ok
	_fb_bad.visible = not ok
	_fb_lbl.add_theme_color_override("font_color", UI.GREEN if ok else UI.RED)
	_fb_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_fb_lbl.custom_minimum_size.x = 0.0
	_fb_lbl.text = text
	var most := minf(940.0, get_viewport_rect().size.x - 80.0) - 120.0  # the sheet less its padding and the mark; it may have no size yet
	if _fb_lbl.get_minimum_size().x > most:
		_fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_fb_lbl.custom_minimum_size.x = most


func _process(delta: float) -> void:
	if not _playing or _paused:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_end()
	else:
		_hud()


func _input(e: InputEvent) -> void:
	if not _playing or _paused or not (e is InputEventKey) or not e.pressed or e.echo:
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
	var is_best := _score > best()
	if is_best:
		Save.set_v(BEST_KEY, _score)
		Sfx.play("win")
	_clear()
	var learn: Array = []
	for q: Dictionary in _missed.slice(0, LEARN_MAX):
		var right := _plain((q["choices"] as Array)[int(q.get("answer", 0))])
		learn.append("%s\n[color=#%s]%s[/color]" % [_plain(q["q"]).replace("[", "[lb]"), UI.GREEN.to_html(false), right.replace("[", "[lb]")])
	Shell.finish(_body, {"won": _score > 0, "head": Loc.t("bz_over"), "score": _score, "new_best": is_best,
		"best": Loc.t("bz_new_best") if is_best else (Loc.t("bz_best") % best() if best() > 0 else ""),
		"stats": [Loc.t("bz_stats") % [_right, _asked, _best_combo]], "learn": learn,
		"buttons": [[Loc.t("bz_again"), _start, "primary", "Again"]]})
