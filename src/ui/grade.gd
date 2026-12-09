extends Control
## "Học theo lớp": pick a grade once, then follow that grade's lessons in order.
## Lessons here are open in any order (a grade 9 pupil does not have to finish ancient history first).
## Args: back (scene to return to, default "menu"), pick (show the grade picker),
## grade (show this grade without storing it).

const GP := preload("res://src/core/grade_path.gd")

var args: Dictionary = {}
var _data: Dictionary = {}


func _ready() -> void:
	# Classroom mode keeps pupils on the lesson's own list (same rule as the journey).
	if Save.in_class():
		var cl: Control = load("res://src/ui/classroom.gd").new()
		cl.set("args", {"mode": "class"})
		add_child(cl)
		UI.full(cl)
		return
	_data = GP.load_data()
	var back := str(args.get("back", "menu"))
	var content := UI.page(self, Loc.t("gr_title"), back)
	var grade := str(args.get("grade", Save.get_v(GP.KEY, "")))
	if bool(args.get("pick", false)) or not GP.valid(_data, grade):
		_picker(content, grade)
	else:
		_path(content, grade)


func _picker(content: VBoxContainer, current: String) -> void:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	content.add_child(box)
	box.add_child(UI.label(Loc.t("gr_ask"), 34, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)
	for i in range(1, 10):
		var g := str(i)
		var b := UI.button(Loc.t("gr_grade") % g, _choose.bind(g), Vector2(180, 100))
		grid.add_child(UI.primary(b) if g == current else b)
	var all := UI.button(Loc.t("gr_all"), _choose.bind(GP.ALL), Vector2(420, 80))
	all.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(UI.primary(all) if current == GP.ALL else all)


func _choose(grade: String) -> void:
	Save.set_v(GP.KEY, grade)
	Save.save()
	Fx.goto("grade", {"back": str(args.get("back", "menu"))})


func _path(content: VBoxContainer, grade: String) -> void:
	var all_ids: Array = Data.episodes.map(func(e): return e["id"])
	var ids := GP.lessons(_data, grade, all_ids)
	var done: Dictionary = Save.get_v("done", {})
	var next := GP.next_id(ids, done)
	var count := GP.done_count(ids, done)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	content.add_child(top)
	var head := Loc.t("gr_all_head") if grade == GP.ALL else Loc.t("gr_grade") % grade
	var title := UI.label("%s  -  %s" % [head, Loc.t("gr_progress") % [count, ids.size()]], 28, UI.INDIGO)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UI.button(Loc.t("gr_change"), func():
		Fx.goto("grade", {"back": str(args.get("back", "menu")), "pick": true}), Vector2(200, 56)))

	var bar := ProgressBar.new()
	bar.max_value = maxi(ids.size(), 1)
	bar.value = count
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.add_theme_stylebox_override("background", UI.box(UI.PAPER_DARK, UI.INK, 8, 2, 0))
	bar.add_theme_stylebox_override("fill", UI.box(UI.GREEN, UI.INK, 8, 2, 0))
	content.add_child(bar)
	content.add_child(UI.label(Loc.t("gr_note_" + GP.kind(_data, grade)), 19))

	if next == "":
		content.add_child(UI.label(Loc.t("gr_finished"), 28, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var go := UI.primary(UI.button("%s: %s" % [Loc.t("gr_next"), _title(next)], _play.bind(next), Vector2(0, 96)))
		go.add_theme_font_size_override("font_size", 28)
		go.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		content.add_child(go)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.scroll_deadzone = 16
	content.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	for i in ids.size():
		var id := str(ids[i])
		var state := "gr_done" if done.has(id) else ("gr_now" if id == next else "gr_todo")
		var year := Loc.pick(Data.episode(id).get("year", ""))
		var b := UI.button("%d.  %s  (%s)  -  %s" % [i + 1, _title(id), year, Loc.t(state)], _play.bind(id), Vector2(0, 64))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # a swipe that starts on a row scrolls the list
		list.add_child(b)


func _title(id: String) -> String:
	return Loc.pick(Data.episode(id).get("title", id))


func _play(id: String) -> void:
	Fx.goto("story", {"episode": id, "beats": "intro", "then": "run"})
