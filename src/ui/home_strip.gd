class_name HomeStrip
extends RefCounted
## "Bang hom nay": a compact horizontal strip of one-tap cards for the main menu. Not a route (no scene of its own).
##   HomeStrip.build(parent)  -> Control  (adds the strip to parent and returns it; height <= 150, scrolls sideways when narrow)
##   HomeStrip.build(parent, true) -> the "Hom nay" tray of the title screen: toned cards with icons, no Continue and no
##                                    streak card (Play sits right above; the streak itself is still recorded)
##   HomeStrip.record_play()  -> Dictionary  (call once when the player starts any game: updates the whole-game streak,
##                                            shows a small self-closing popup for a milestone gift)
## Cards: Continue (next lesson) | Streak | Today's word guess | Today in history | What to play today?
## Tray cards: Season (near a festival) | Today's tip | Word guess | Today in history (first and wide on an event day) |
##             What to play today? | Surprise me
## Tray in "Chơi thôi" (learn.gd): today's game | Boss arena | Surprise me | Season | Word guess | Today in history.
## The Continue card opens "story" or "run", as learn.gd decides.
## Only reads Save (plus the ps_ streak keys written by record_play). No _process, nothing animated.

const SL := preload("res://src/core/streak_logic.gd")
const SRS := preload("res://src/core/srs.gd")
const WG := preload("res://src/core/word_guess_logic.gd")

const TODAY := preload("res://src/core/today.gd")
const SUGGEST := preload("res://src/core/suggest.gd")
const SEASON_CARD := preload("res://src/ui/season_card.gd")
const Learn := preload("res://src/core/learn.gd")
const EL := preload("res://src/core/explore_logic.gd")

const STRIP_H := 128.0
const CARD_W := 232.0
const CARD_H := 112.0
## Tray only.
const TRAY_H := 124.0  # card, focus ring; no scroll bar (the title screen shows a "More" cap instead)
const WIDE_W := 348.0  # "Today in history" on a day with an event
const TEXT_SIZE := 18
const PAD_X := 16.0
const ICON := 28.0
const SUB_LINES := 2
const SUB_GAP := 2.0
const SINK := 4.0  # how far a pressed block goes down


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


static func _card(row: HBoxContainer, head: String, sub: String, cb: Callable, w := CARD_W) -> Button:
	var b := UI.button("%s\n%s" % [head, sub], cb, Vector2(w, CARD_H))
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


## `date` ({d, m, y}) replaces the real date for the season and history cards of the tray (tests).
static func build(parent: Control, for_menu := false, date: Dictionary = {}) -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, STRIP_H)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.name = "HomeStrip"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	if for_menu:
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		sc.custom_minimum_size.y = TRAY_H
		_tray_cards(sc, row, date if not date.is_empty() else TODAY.today_date())
	else:
		_strip_cards(row)
	# Cards past the screen edge are clipped, and Godot's arrow search skips those: chain them by hand.
	sc.follow_focus = true
	_chain(row)
	if parent != null:
		parent.add_child(sc)
	return sc


static func _chain(row: HBoxContainer) -> void:
	var cards := row.get_children()
	for i in range(1, cards.size()):
		var a := cards[i - 1] as Control
		var b := cards[i] as Control
		a.focus_neighbor_right = NodePath("../" + String(b.name))
		b.focus_neighbor_left = NodePath("../" + String(a.name))


static func _strip_cards(row: HBoxContainer) -> void:
	var sv: Dictionary = Save.d
	var day := SRS.day_number()
	# 1. Continue
	var has_progress: bool = (Save.get_v("done", {}) as Dictionary).size() > 0 or int(Save.get_v("runs", 0)) > 0
	if has_progress:
		var nx: Dictionary = Data.next_episode()
		_card(row, _s("hs_cont"), _s("hs_cont_sub") % Loc.pick(nx.get("title", "")), func():
			record_play()
			Learn.start(str(nx.get("id", ""))))
	else:
		_card(row, _s("hs_cont_new"), _s("hs_cont_new_sub"), func():
			record_play()
			Learn.play_next())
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


# ---- title-screen tray ---------------------------------------------------------------------------

static func _tray_cards(sc: ScrollContainer, row: HBoxContainer, date: Dictionary) -> void:
	# room for the focus ring, which the scroll area would clip
	var room := StyleBoxEmpty.new()
	room.content_margin_left = 6.0
	room.content_margin_right = 6.0
	room.content_margin_top = 4.0
	sc.add_theme_stylebox_override("panel", room)
	var evs := TODAY.events_on(int(date["d"]), int(date["m"]))
	if not Learn.on():
		_play_cards(row, date, evs)
		return
	if not evs.is_empty():
		_today_card(row, TODAY.banner_text(evs), "gold", WIDE_W)  # the one card that is new every day
	_season_card(row, date)
	_tip_card(row)
	_word_card(row)
	if evs.is_empty():
		_today_card(row, _s("hs_today_sub"), "indigo", CARD_W)
	_tray_card(row, "drum", "red", _s("hs_pick"), _s("hs_pick_sub"), "game_picker", {"back": "menu"})
	_surprise_card(row)


## "Chơi thôi": something to play first, the word and the day in history after it.
static func _play_cards(row: HBoxContainer, date: Dictionary, evs: Array) -> void:
	var pool := EL.play_pool(EL.all_group_entries()).filter(func(it: Array) -> bool: return it[1] != "boss_rush")
	var game: Dictionary = EL.featured(pool, (load("res://src/core/picker_logic.gd") as GDScript).catalog(), SRS.day_number(), Save.get_v(EL.TRIED_KEY, []))
	if not game.is_empty():
		_tray_card(row, "drum", "red", Loc.pick({"vi": "Trò hôm nay", "en": "Today's game"}), _s(game["label_key"]), game["route"], {"back": "menu"})
	_tray_card(row, "star", "red", _s("br_title"), Loc.pick({"vi": "Đấu lại các thủ lĩnh", "en": "Face the bosses again"}), "boss_rush", {"back": "menu"})
	_surprise_card(row)
	_season_card(row, date)
	_word_card(row)
	_today_card(row, _s("hs_today_sub") if evs.is_empty() else TODAY.banner_text(evs), "indigo", CARD_W if evs.is_empty() else WIDE_W)


static func _word_card(row: HBoxContainer) -> void:
	var done := word_done(Save.d, WG.today_days())
	# the drawn icon says done / not done here, so the text mark in front of the words is dropped
	var word_sub := _s("hs_word_done").trim_prefix("✓ ") if done else _s("hs_word_todo").trim_prefix("○ ")
	_tray_card(row, "check" if done else "book", "red", _s("hs_word"), word_sub, "word_guess", {"back": "menu"})


static func _surprise_card(row: HBoxContainer) -> void:
	_tray_card(row, "replay", "indigo", _s("sp_title"), Loc.pick({"vi": "Một chạm, game chọn trò giúp bạn", "en": "One tap and the game picks for you"}), "surprise", {"back": "menu"})


static func _today_card(row: HBoxContainer, sub: String, tone: String, w: float) -> void:
	_tray_card(row, "scroll", tone, _s("hs_today"), sub, "today", {"back": "menu"}, w)


## The one next thing to do. No episode list is handed over: "play the next lesson" is the Play button's job.
static func _tip_card(row: HBoxContainer) -> void:
	var day := SRS.day_number()
	var sg := SUGGEST.suggest(Save.d, {"day": day, "due": SRS.due_count(day), "episodes": []})
	var text := _s(str(sg["label_key"]))
	if not (sg["fmt"] as Array).is_empty():
		text = text % sg["fmt"]
	_tray_card(row, "lantern", "jade", _s("hm_tip_head"), text, str(sg["route"]), sg["args"])


## season_card.gd owns the wording and the route; its button is re-dressed as a tray card.
static func _season_card(row: HBoxContainer, date: Dictionary) -> void:
	var b := SEASON_CARD.make(date) as Button
	if b == null:
		return
	var head := b.text.get_slice("\n", 0)
	var sub := b.text.get_slice("\n", 1)
	var cut := head.find(" (")  # "(tomorrow)" / "(done)" reads better in the second line
	if cut > 0:
		sub = "%s · %s" % [head.substr(cut + 2).trim_suffix(")"), sub]
		head = head.left(cut)
	b.text = head
	b.icon = UI.icon_tex("star", int(ICON), Color.WHITE)
	UI.PARTS._track_icon(b)
	b.set_meta("route", "season")
	_dress(row, b, "gold", sub, CARD_W)


static func _tray_card(row: HBoxContainer, icon: String, tone: String, head: String, sub: String, route: String, args: Dictionary, w := CARD_W) -> void:
	var b := UI.button_icon(icon, head, func(): Fx.goto(route, args), Vector2(w, CARD_H))
	b.set_meta("route", route)
	_dress(row, b, tone, sub, w)


## Icon and bold head on the first line (the button's own text), the second line as a label under it.
## The card grows sideways, never downwards, when large text needs more room.
static func _dress(row: HBoxContainer, b: Button, tone: String, sub: String, w: float) -> void:
	var px := UI.fs(TEXT_SIZE)
	var strong: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	var body: Font = UI.ACCESS.font(UI.FONT_BODY, "body")
	UI.tone(b, tone)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("h_separation", UI.S2)
	b.add_theme_font_override("font", strong)
	b.add_theme_font_size_override("font_size", px)
	w = maxf(w, ceilf(strong.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + ICON + UI.S2 + PAD_X * 2.0 + 2.0)
	var line := ceilf(body.get_height(px))
	var widest := WIDE_W * px / TEXT_SIZE  # large text: the wide card may grow too
	while w < widest and body.get_multiline_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, w - PAD_X * 2.0 - 2.0, px).y > line * SUB_LINES + 1.0:
		w += 12.0
	b.custom_minimum_size = Vector2(w, CARD_H)
	var head_h := maxf(ICON, ceilf(strong.get_height(px)))
	var top := maxf(4.0, floorf((CARD_H - head_h - SUB_GAP - line * SUB_LINES) / 2.0))
	for k: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var from := "pressed" if k == "hover_pressed" else k
		var sb := (b.get_theme_stylebox(from) if b.has_theme_stylebox_override(from) else UI._button_boxes()[from]).duplicate() as StyleBox
		var sink := SINK if from == "pressed" else 0.0
		sb.content_margin_top = top + sink
		sb.content_margin_bottom = CARD_H - top - head_h - sink
		b.add_theme_stylebox_override(k, sb)
	var l := UI.label(sub, TEXT_SIZE)
	l.name = "Sub"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE  # taps and drags belong to the card
	l.add_theme_font_override("font", body)
	l.add_theme_constant_override("line_spacing", 0)
	l.max_lines_visible = SUB_LINES
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.offset_transform_enabled = true
	b.add_child(l)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_left = PAD_X
	l.offset_right = -PAD_X
	l.offset_top = top + head_h + SUB_GAP
	l.offset_bottom = l.offset_top + line * SUB_LINES - CARD_H
	b.draw.connect(_follow_press.bind(b, l))  # a button redraws on every change of state
	b.name = "Card%d" % row.get_child_count()
	row.add_child(b)


## The second line sinks and turns light together with the face.
static func _follow_press(b: Button, l: Label) -> void:
	var down := b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
	if down == l.has_meta("down"):
		return
	if down:
		l.set_meta("down", true)
	else:
		l.remove_meta("down")
	l.add_theme_color_override("font_color", UI.PAPER_LIGHT if down else UI.INK)
	l.offset_transform_position = Vector2(0, SINK if down else 0.0)
