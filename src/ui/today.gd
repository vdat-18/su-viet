extends Control
## Hôm nay trong lịch sử: events from src/data/today.json that fall on today's day and month (solar
## calendar). With no event today it lists the nearest upcoming days. Tap an event to read its card:
## trust label, source, note, and buttons to the related codex card / episode story.
## Args: back (scene to return to, default "explore"), day, month (optional: show another day, for testing).
## Entries are AI drafts (check: true) until a teacher reviews them. Reads and writes nothing in the save.

const Today := preload("res://src/core/today.gd")
const UPCOMING_N := 6

var args: Dictionary = {}
var _date: Dictionary = {}      # shown day {d, m, y}
var _now: Dictionary = {}       # real today {d, m, y}
var _head: Label
var _info: Label
var _list: VBoxContainer
var _detail: VBoxContainer
var _btns: Dictionary = {}      # event id -> list button
var _grp := ButtonGroup.new()
var _cur := ""


func _ready() -> void:
	var back: String = str(args.get("back", "explore"))
	var content := UI.page(self, Loc.t("td_title"), back)
	content.add_theme_constant_override("separation", 8)
	_now = Today.today_date()
	_date = _now.duplicate()
	if args.has("day") and args.has("month"):
		var ad := int(args["day"])
		var am := int(args["month"])
		if am >= 1 and am <= 12 and ad >= 1 and ad <= Today.days_in_month(am, int(_now["y"])):
			_date = {"d": ad, "m": am, "y": int(_now["y"])}
	_build_nav(content)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(440, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	_info = UI.label("", 19, Color(UI.INK, 0.8))
	_info.custom_minimum_size = Vector2(400, 0)
	lv.add_child(_info)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	sc.add_child(_list)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp.add_child(dsc)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	dsc.add_child(_detail)
	var hint := UI.label(Loc.t("td_hint"), 16, Color(UI.INK, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
	hint.custom_minimum_size = Vector2(600, 0)
	content.add_child(hint)
	_refresh()


func _build_nav(content: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	row.add_child(UI.button("< " + Loc.t("td_prev"), func(): _go(-1), Vector2(190, 50)))
	_head = UI.label("", 26, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER, false)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_head)
	row.add_child(UI.button(Loc.t("td_now"), func(): _set_date(_now), Vector2(140, 50)))
	row.add_child(UI.button(Loc.t("td_next") + " >", func(): _go(1), Vector2(190, 50)))


func _go(delta: int) -> void:
	_set_date(Today.shift(int(_date["d"]), int(_date["m"]), int(_date["y"]), delta))


func _set_date(dt: Dictionary) -> void:
	_date = dt.duplicate()
	_cur = ""
	_refresh()


func _is_today() -> bool:
	return int(_date["d"]) == int(_now["d"]) and int(_date["m"]) == int(_now["m"]) and int(_date["y"]) == int(_now["y"])


func _refresh() -> void:
	var d := int(_date["d"])
	var m := int(_date["m"])
	_head.text = Loc.t("td_head_today" if _is_today() else "td_head_day") % ("%d/%d" % [d, m])
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_btns.clear()
	var evs := Today.events_on(d, m)
	if not evs.is_empty():
		_info.text = Loc.t("td_events_n") % evs.size()
		for e: Dictionary in evs:
			_add_event_button(e)
		if _cur == "" or not _btns.has(_cur):
			_cur = str(evs[0]["id"])
	else:
		_info.text = Loc.t("td_none")
		for row: Dictionary in Today.upcoming(d, m, int(_date["y"]), UPCOMING_N):
			var n := int(row["days"])
			var when := Loc.t("td_tomorrow") if n == 1 else Loc.t("td_in_days") % n
			_list.add_child(UI.label("%d/%d  (%s)" % [int(row["d"]), int(row["m"]), when], 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
			for e: Dictionary in row["events"]:
				_add_event_button(e)
		if _cur != "" and not _btns.has(_cur):
			_cur = ""
	_show(_cur)


func _add_event_button(e: Dictionary) -> void:
	var id := str(e["id"])
	var b := Button.new()
	b.text = "%d  -  %s" % [int(e["y"]), Loc.pick(e["title"])]
	b.toggle_mode = true
	b.button_group = _grp
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(380, 56)
	b.add_theme_font_size_override("font_size", UI.fs(20))
	b.pressed.connect(func():
		Sfx.play("click")
		_show(id))
	_list.add_child(b)
	_btns[id] = b


func _show(id: String) -> void:
	_cur = id
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var e := Today.get_event(id)
	if e.is_empty():
		var p := UI.label(Loc.t("td_pick"), 22, Color(UI.INK, 0.7))
		p.custom_minimum_size = Vector2(500, 0)
		_detail.add_child(p)
		return
	if _btns.has(id):
		(_btns[id] as Button).set_pressed_no_signal(true)
	var w := 560.0
	var t := UI.label(Loc.pick(e["title"]), 30, UI.RED)
	t.custom_minimum_size = Vector2(w, 0)
	_detail.add_child(t)
	var ago := int(_now["y"]) - int(e["y"])
	var when := "%d/%d/%d" % [int(e["d"]), int(e["m"]), int(e["y"])]
	if ago > 0:
		when += "  (" + Loc.t("td_years_ago") % ago + ")"
	_detail.add_child(UI.label(when, 21, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	_detail.add_child(UI.rich(UI.kind_badge(str(e.get("kind", "true"))), 20))
	var body := UI.label(Loc.pick(e["text"]), 23)
	body.custom_minimum_size = Vector2(w, 0)
	_detail.add_child(body)
	if Loc.bilingual:
		var other := UI.label(Loc.pick(e["text"], Loc.other()), 19, Color(UI.INK, 0.7))
		other.custom_minimum_size = Vector2(w, 0)
		_detail.add_child(other)
	var note := Loc.pick(e.get("note", {}))
	if note != "":
		var nl := UI.label(Loc.t("td_note_head") + " " + note, 19, Color(UI.INK, 0.85))
		nl.custom_minimum_size = Vector2(w, 0)
		_detail.add_child(nl)
	var src := UI.label(Loc.t("td_source") % str(e.get("source", "")), 16, Color(UI.INK, 0.6))
	src.custom_minimum_size = Vector2(w, 0)
	_detail.add_child(src)
	if bool(e.get("check", false)):
		var dr := UI.label(Loc.t("td_draft"), 16, Color(UI.INK, 0.6))
		dr.custom_minimum_size = Vector2(w, 0)
		_detail.add_child(dr)
	_add_links(e, w)


func _add_links(e: Dictionary, w: float) -> void:
	var ep_id := str(e.get("episode", ""))
	var card_id := str(e.get("card", ""))
	var ep: Dictionary = Data.episode(ep_id)
	var ep_title := Loc.pick(ep.get("title", {})) if not ep.is_empty() else ""
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_detail.add_child(row)
	if card_id != "" and Data.codex.has(card_id):
		if Save.has_codex(card_id):
			row.add_child(UI.button(Loc.t("td_open_card"), func():
				Fx.goto("codex", {"back": "today", "episode": ep_id, "card": card_id}), Vector2(w, 52)))
		elif ep_title != "":
			var l := UI.label(Loc.t("td_card_locked") % ep_title, 18, Color(UI.INK, 0.75))
			l.custom_minimum_size = Vector2(w, 0)
			row.add_child(l)
	if not ep.is_empty():
		if Data.is_unlocked(ep):
			row.add_child(UI.button(Loc.t("td_open_ep") % ep_title, func():
				Fx.goto("story", {"episode": ep_id, "beats": "intro", "then": "timeline"}), Vector2(w, 52)))
		else:
			var l2 := UI.label(Loc.t("td_ep_locked") % ep_title, 18, Color(UI.INK, 0.75))
			l2.custom_minimum_size = Vector2(w, 0)
			row.add_child(l2)
