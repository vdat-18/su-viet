extends Control
## Daily challenge: a few questions chosen by the local date, then an optional battle.
## The streak only ever cheers: a missed day starts a new count without any message about it.
## Save keys: daily_set (today's questions and progress), daily_streak, daily_last, daily_total.

const SRS := preload("res://src/core/srs.gd")
const Journal := preload("res://src/core/journal.gd")
const STRINGS := "res://src/data/ui/daily.json"
const N := 3

var args: Dictionary = {}
var _content: VBoxContainer
var _body: VBoxContainer
var _today := 0
var _set: Dictionary = {}


## Loc does not merge src/data/ui/*.json, so add ours. Safe to call any number of times.
static func ensure_strings() -> void:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


## Order that depends only on the date and the id, so it is the same all day.
static func date_order(ids: Array, day: int) -> Array:
	var out := ids.duplicate()
	out.sort_custom(func(a, b):
		var ha := ("%d|%s" % [day, a]).md5_text()
		var hb := ("%d|%s" % [day, b]).md5_text()
		return ha < hb)
	return out


## Episodes the pupil has reached; the first one for a new player.
static func reached_ids() -> Array:
	var out: Array = []
	for e in Data.episodes:
		var seen: bool = Save.episode_done(str(e["id"]))
		for c in e.get("codex", []):
			seen = seen or Save.has_codex(str(c["id"]))
		if seen:
			out.append(str(e["id"]))
	if out.is_empty() and not Data.episodes.is_empty():
		out.append(str(Data.episodes[0]["id"]))
	return out


## Today's questions and progress. Stored so new progress during the day does not swap them.
static func today_set(day: int) -> Dictionary:
	var v: Variant = Save.get_v("daily_set")
	if v is Dictionary and int(v.get("day", -1)) == day:
		return v
	var eps := reached_ids()
	var ids: Array = []
	for q in Data.quiz:
		if eps.has(str(q["episode"])) and not SRS.is_vocab(q):
			ids.append(str(q["id"]))
	var s := {"day": day, "ids": date_order(ids, day).slice(0, N), "done": 0, "right": 0}
	Save.set_v("daily_set", s)
	return s


## Count today once. Yesterday played: the streak grows; otherwise a new one starts.
static func mark_day(day: int) -> void:
	var last := int(Save.get_v("daily_last", -10))
	# same day, or the clock stepped back one day: already counted
	if day == last or day == last - 1:
		return
	Save.set_v("daily_streak", int(Save.get_v("daily_streak", 0)) + 1 if day == last + 1 else 1)
	Save.set_v("daily_total", int(Save.get_v("daily_total", 0)) + 1)
	Save.set_v("daily_last", day)


## Streak still alive on `day` (0 when a new one has not started yet).
static func streak(day: int) -> int:
	var last := int(Save.get_v("daily_last", -10))
	return int(Save.get_v("daily_streak", 0)) if absi(day - last) <= 1 else 0


static func done_today(day: int = -1) -> bool:
	var today := day if day >= 0 else SRS.day_number()
	return int(Save.get_v("daily_last", -10)) == today


## A battle picked by the date, only from episodes already open to this pupil.
static func battle_id(day: int) -> String:
	var won: Array = []
	var open: Array = []
	for e in Data.episodes:
		if Data.is_unlocked(e):
			open.append(str(e["id"]))
			if Save.episode_done(str(e["id"])):
				won.append(str(e["id"]))
	var pool := won if not won.is_empty() else open
	return "" if pool.is_empty() else str(date_order(pool, day)[0])


func _ready() -> void:
	ensure_strings()
	Sfx.music("story")
	_content = UI.page(self, Loc.t("daily_title"), str(args.get("back", "menu")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_content.add_child(_body)
	_today = SRS.day_number()
	_set = today_set(_today)
	if int(_set["done"]) >= (_set["ids"] as Array).size():
		_finished(0)
	else:
		_intro()


func _clear() -> VBoxContainer:
	for c in _body.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(760, 0)
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.add_child(UI.panel(vb))
	_body.add_child(cc)
	return vb


func _text(vb: VBoxContainer, text: String, size: int, color: Color = UI.INK) -> void:
	vb.add_child(UI.label(text, size, color, HORIZONTAL_ALIGNMENT_CENTER))


func _intro() -> void:
	var vb := _clear()
	_text(vb, Loc.t("daily_intro") % (_set["ids"] as Array).size(), 28, UI.RED)
	var n := streak(_today)
	_text(vb, Loc.t("daily_streak") % n if n > 0 else Loc.t("daily_hello"), 22, UI.INDIGO)
	var key := "daily_resume" if int(_set["done"]) > 0 else "daily_start"
	var b := UI.primary(UI.button(Loc.t(key), _ask, Vector2(260, 56)))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)


func _question(id: String) -> Dictionary:
	for q in Data.quiz:
		if str(q["id"]) == id:
			return q
	return {}


func _ask() -> void:
	var ids: Array = _set["ids"]
	var i := int(_set["done"])
	# an id can disappear when the game is updated during the day
	while i < ids.size() and _question(str(ids[i])).is_empty():
		i += 1
	_set["done"] = i
	if i >= ids.size():
		_complete()
		return
	var q := _question(str(ids[i]))
	var panel: Control = load("res://src/ui/quiz_panel.gd").new()
	panel.set("question", q)
	panel.set("title_key", "daily_title")
	panel.connect("answered", func(ok: bool):
		Save.record_quiz(str(q["episode"]), str(q["id"]), ok)
		_set["done"] = i + 1
		if ok:
			_set["right"] = int(_set["right"]) + 1
		Save.set_v("daily_set", _set)
		# count the day at the last answer, so closing the game on the explanation loses nothing
		if i + 1 >= ids.size():
			_reward())
	panel.connect("closed", func():
		panel.queue_free()
		if int(_set["done"]) >= ids.size():
			_finished(int(_set.get("merit", 0)))
		else:
			_ask())
	add_child(panel)


func _reward() -> void:
	if done_today(_today):
		return
	mark_day(_today)
	Journal.touch("daily")
	_set["merit"] = int(_set["right"]) * 2
	Save.add_merit(int(_set["merit"]))
	Save.set_v("daily_set", _set)
	Save.save()


func _complete() -> void:
	_reward()
	_finished(int(_set.get("merit", 0)))


func _finished(merit: int) -> void:
	var vb := _clear()
	if merit > 0:
		Sfx.play("win")
	_text(vb, Loc.t("daily_done"), 34, UI.RED)
	_text(vb, Loc.t("daily_score") % [int(_set["right"]), (_set["ids"] as Array).size()], 24)
	if merit > 0:
		_text(vb, "+%d %s" % [merit, Loc.t("hud_merit")], 26, UI.GOLD_TEXT)
	var n := streak(_today)
	if n > 0:
		_text(vb, Loc.t("daily_streak") % n, 24, UI.INDIGO)
	_text(vb, Loc.t("daily_total") % int(Save.get_v("daily_total", 0)), 20)
	_text(vb, Loc.t("daily_tomorrow"), 20)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var ep := battle_id(_today)
	if ep != "":
		_text(vb, Loc.t("daily_battle_hint") % Loc.pick(Data.episode(ep).get("title", ep)), 20, UI.GREEN)
		vb.move_child(hb, -1)
		hb.add_child(UI.primary(UI.button(Loc.t("daily_battle"), func(): Fx.goto("run", {"episode": ep, "short": true, "back": "daily"}), Vector2(260, 54))))
	var due := SRS.due_count(_today)
	if due > 0:
		hb.add_child(UI.button(Loc.t("daily_review") % due, func(): Fx.goto("review", {"back": "daily"}), Vector2(260, 54)))
