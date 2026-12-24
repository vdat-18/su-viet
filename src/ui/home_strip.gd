class_name HomeStrip
extends RefCounted
## "Bang hom nay": a compact horizontal strip of one-tap cards for the main menu. Not a route (no scene of its own).
##   HomeStrip.build(parent)  -> Control  (adds the strip to parent and returns it; height <= 150, scrolls sideways when narrow)
##   HomeStrip.record_play()  -> Dictionary  (call once when the player starts any game: updates the whole-game streak,
##                                            shows a small self-closing popup for a milestone gift)
## Cards: Continue (next lesson) | Streak | Today's word guess | Today in history | What to play today?
## Only reads Save (plus the ps_ streak keys written by record_play). No _process, nothing animated.

const SL := preload("res://src/core/streak_logic.gd")
const SRS := preload("res://src/core/srs.gd")
const WG := preload("res://src/core/word_guess_logic.gd")

const STRIP_H := 128.0
const CARD_W := 232.0
const CARD_H := 112.0


static func _s(key: String) -> String:
	return Loc.t(key)


## Streak update + milestone popup. Safe to call many times a day.
static func record_play() -> Dictionary:
	var r := SL.touch(Save.d, SRS.day_number())
	for k: String in ["ps_streak", "ps_best", "ps_last_day", "ps_freezes", "ps_claimed"]:
		Save.set_v(k, Save.d[k])
	if Fx.main != null:
		if bool(r["used_freeze"]):
			Fx.main.toast(_s("hs_freeze_used"), UI.GOLD)
		for m: int in r["rewards"]:
			Fx.main.toast(_s("hs_reward") % [m, _s("hs_title_%d" % m)], UI.GOLD)
	return r


static func _card(row: HBoxContainer, head: String, sub: String, cb: Callable) -> Button:
	var b := UI.button("%s\n%s" % [head, sub], cb, Vector2(CARD_W, CARD_H))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", UI.fs(17))
	b.clip_text = false
	b.name = "Card%d" % row.get_child_count()
	row.add_child(b)
	return b


static func word_done(save: Dictionary, wg_today: int) -> bool:
	var d: Variant = save.get("wg_daily", {})
	var day_in: int = int((d as Dictionary).get("day", -1)) if d is Dictionary else -1
	return int(save.get("wg_last_day", -1)) == wg_today and day_in == wg_today


static func build(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, STRIP_H)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.name = "HomeStrip"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	var sv: Dictionary = Save.d
	var day := SRS.day_number()
	# 1. Continue
	var has_progress: bool = (Save.get_v("done", {}) as Dictionary).size() > 0 or int(Save.get_v("runs", 0)) > 0
	if has_progress:
		var nx: Dictionary = Data.next_episode()
		_card(row, _s("hs_cont"), _s("hs_cont_sub") % Loc.pick(nx.get("title", "")), func():
			record_play()
			Fx.goto("story", {"episode": str(nx.get("id", "")), "beats": "intro", "then": "run"}))
	else:
		_card(row, _s("hs_cont_new"), _s("hs_cont_new_sub"), func():
			record_play()
			if Save.mark_seen("prologue"):
				Fx.goto("story", {"beats": "prologue", "then": "play_next"})
			else:
				Fx.goto("story", {"episode": str(Data.next_episode().get("id", "")), "beats": "intro", "then": "run"}))
	# 2. Streak (display only; tapping opens the daily challenge page for a quick win)
	var st := SL.live(sv, day)
	var head := _s("hs_streak") % st if st > 0 else _s("hs_streak0")
	var nm := SL.next_milestone(st)
	var sub := (_s("hs_streak_sub") % [SL.freezes(sv), nm]) if nm > 0 else (_s("hs_streak_sub_max") % SL.freezes(sv))
	var state := _s("hs_streak_today") if SL.played_today(sv, day) else _s("hs_streak_todo")
	_card(row, head, "%s\n%s" % [state, sub], func(): Fx.goto("daily", {"back": "menu"}))
	# 3. Word guess
	var done := word_done(sv, WG.today_days())
	_card(row, _s("hs_word"), _s("hs_word_done") if done else _s("hs_word_todo"), func(): Fx.goto("word_guess", {"back": "menu"}))
	# 4. Today in history
	_card(row, _s("hs_today"), _s("hs_today_sub"), func(): Fx.goto("today", {"back": "menu"}))
	# 5. Game picker
	_card(row, _s("hs_pick"), _s("hs_pick_sub"), func(): Fx.goto("game_picker", {"back": "menu"}))
	# Cards past the screen edge are clipped, and Godot's arrow search skips those: chain them by hand.
	sc.follow_focus = true
	var cards := row.get_children()
	for i in range(1, cards.size()):
		var a := cards[i - 1] as Control
		var b := cards[i] as Control
		a.focus_neighbor_right = NodePath("../" + String(b.name))
		b.focus_neighbor_left = NodePath("../" + String(a.name))
	if parent != null:
		parent.add_child(sc)
	return sc
