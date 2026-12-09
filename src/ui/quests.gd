extends Control
## "Nhiệm vụ tuần" screen: three quests, a "Làm ngay" button for each, and the weekly stamps.
## Args: back (default "explore"). Logic and save keys: core/quests.gd. Draws once, nothing per frame.

const Quests := preload("res://src/core/quests.gd")
const SRS := preload("res://src/core/srs.gd")
const DOT := 30.0
const SHOWN_STAMPS := 12

var args: Dictionary = {}


func _ready() -> void:
	var content := UI.page(self, Loc.t("qs_title"), str(args.get("back", "explore")))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	scroll.add_child(col)
	col.add_child(UI.label(Loc.t("qs_intro"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var today := SRS.day_number()
	var r := Quests.refresh(today, Data.codex.size())
	var daily_done := int(Save.get_v("daily_last", -10)) == today
	var due := SRS.due_count(today)
	for q: Dictionary in r["quests"]:
		col.add_child(_card(q, Quests.route(q["id"], daily_done, due)))
	col.add_child(_stamps(int(r["stamps"])))
	if r["fresh"]:
		Sfx.play("win")


func _card(q: Dictionary, route: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	row.add_child(v)
	v.add_child(UI.label(Loc.t("qs_q_" + str(q["id"])) % int(q["goal"]), 23, UI.INK))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	v.add_child(line)
	line.add_child(_dots(int(q["goal"]), int(q["have"]), UI.RED))
	line.add_child(UI.label("%d/%d" % [q["have"], q["goal"]], 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var side: Control
	if q["done"]:
		side = UI.label(Loc.t("qs_done"), 24, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	elif route == "":
		side = UI.label(Loc.t("qs_later"), 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		side = UI.primary(UI.button(Loc.t("qs_go"), func(): Fx.goto(route, {"back": "quests"}), Vector2(220, 60)))
	side.custom_minimum_size = Vector2(220, 60)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(side)
	return UI.panel(row)


## One circle per step: filled when reached, hollow when still to come.
func _dots(total: int, filled: int, color: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(DOT * total, DOT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in total:
			var p := Vector2(DOT * (i + 0.5), DOT * 0.5)
			if i < filled:
				c.draw_circle(p, DOT * 0.36, color)
			else:
				c.draw_arc(p, DOT * 0.33, 0.0, TAU, 20, Color(UI.INK, 0.6), 2.0, true))
	return c


func _stamps(n: int) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(UI.label(Loc.t("qs_stamps") % n if n > 0 else Loc.t("qs_stamps_none"), 22, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if n > 0:
		var d := _dots(mini(n, SHOWN_STAMPS), mini(n, SHOWN_STAMPS), UI.GOLD)
		d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(d)
	v.add_child(UI.label(Loc.t("qs_note"), 17, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	return UI.panel(v)
