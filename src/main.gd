extends Node
## Scene router. Every screen is a script that builds its own nodes.

const SCENES := {
	"menu": "res://src/ui/menu.gd",
	"timeline": "res://src/ui/timeline.gd",
	"story": "res://src/ui/story.gd",
	"run": "res://src/game/run.gd",
	"results": "res://src/ui/results.gd",
	"codex": "res://src/ui/codex.gd",
	"tutor": "res://src/ui/tutor_screen.gd",
	"settings": "res://src/ui/settings.gd",
	"teacher": "res://src/ui/teacher.gd",
	"shop": "res://src/ui/shop.gd",
	"vocab": "res://src/ui/vocab.gd",
	"review": "res://src/ui/review.gd",
	"order": "res://src/ui/order_game.gd",
	"classroom": "res://src/ui/classroom.gd",
	"explore": "res://src/ui/explore.gd",
	"daily": "res://src/ui/daily.gd",
	"album": "res://src/ui/album.gd",
	"vnmap": "res://src/ui/vnmap.gd",
	"minigames": "res://src/ui/minigames.gd",
	"people": "res://src/ui/people.gd",
	"endless": "res://src/ui/endless.gd",
	"parent": "res://src/ui/parent.gd",
	"notebook": "res://src/ui/notebook.gd",
	"certificate": "res://src/ui/certificate.gd",
	"transfer": "res://src/ui/transfer.gd",
	"minigames2": "res://src/ui/minigames2.gd",
	"crossroads": "res://src/ui/crossroads.gd",
	"duel": "res://src/ui/duel.gd",
	"wardrobe": "res://src/ui/wardrobe.gd",
	"yearline": "res://src/ui/yearline.gd",
	"glossary": "res://src/ui/glossary.gd",
	"picquiz": "res://src/ui/picquiz.gd",
	"listen": "res://src/ui/listen.gd",
	"journal": "res://src/ui/journal.gd",
	"profiles": "res://src/ui/profiles.gd",
	"classquiz": "res://src/ui/classquiz.gd",
	"worksheet": "res://src/ui/worksheet.gd",
	"today": "res://src/ui/today.gd",
	"factcheck": "res://src/ui/factcheck.gd",
	"dynasties": "res://src/ui/dynasties.gd",
	"exam": "res://src/ui/exam.gd",
	"lesson": "res://src/ui/lesson.gd",
	"playtest": "res://src/ui/playtest.gd",
	"sorter": "res://src/ui/sorter.gd",
	"compare": "res://src/ui/compare.gd",
	"crossword": "res://src/ui/crossword.gd",
	"whoami": "res://src/ui/whoami.gd",
	"flashcards": "res://src/ui/flashcards.gd",
	"memory": "res://src/ui/memory.gd",
	"bingo": "res://src/ui/bingo.gd",
	"blitz": "res://src/ui/blitz.gd",
	"stats": "res://src/ui/stats.gd",
	"mapquiz": "res://src/ui/mapquiz.gd",
	"tactics_codex": "res://src/ui/tactics_codex.gd",
}
const Playtime := preload("res://src/core/playtime.gd")

var ui: Control
var holder: Control
var fade: ColorRect
var toast_box: VBoxContainer
var current: Node = null
var _busy := false
var _shots: Array = []
var _frame := 0


func _ready() -> void:
	Fx.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = Control.new()
	ui.theme = UI.make_theme()
	UI.full(ui)
	add_child(ui)
	holder = Control.new()
	UI.full(holder)
	ui.add_child(holder)
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.offset_left = -330.0
	toast_box.offset_right = 330.0
	toast_box.offset_top = 96.0
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	ui.add_child(toast_box)
	fade = ColorRect.new()
	fade.color = Color(0.1, 0.05, 0.02, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(fade)
	ui.add_child(fade)
	ui.add_child(preload("res://src/ui/rotate_hint.gd").new())  # portrait hint on phones
	Save.codex_unlocked.connect(func(id):
		var c: Dictionary = Data.codex.get(id, {})
		toast(Loc.t("new_card") + ": " + Loc.pick(c.get("title", id)), UI.GOLD))
	Save.save_failed.connect(func(): toast(Loc.t("save_failed"), UI.RED))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			for n in a.substr(8).split(","):
				_shots.append(int(n))
	var start: String = "menu"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			start = a.substr(8)
	add_child(Playtime.new())
	_swap(start, _args_from_cmdline())


func _process(_delta: float) -> void:
	if _shots.is_empty():
		return
	_frame += 1
	if _shots.has(_frame):
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute("res://tools/.cache/shots")
		img.save_png("res://tools/.cache/shots/shot_%05d.png" % _frame)
	if _frame > int(_shots.max()) + 2:
		get_tree().quit()


func _args_from_cmdline() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ep="):
			out["episode"] = a.substr(5)
		elif a == "--nobrief":  # dev: skip the briefing screen
			out["no_brief"] = true
		elif a.begins_with("--scrolls="):  # dev: preview the results screen with collected records
			out["scrolls"] = Array(a.substr(10).split(","))
			out["win"] = true
			out["stars"] = 2
	return out


func goto(scene: String, args: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.18)
	await tw.finished
	_swap(scene, args)
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.22)
	await tw2.finished
	_busy = false


func _swap(scene: String, args: Dictionary) -> void:
	if current:
		current.queue_free()
		current = null
	Engine.time_scale = Fx.base_ts
	get_tree().paused = false
	var path: String = SCENES.get(scene, SCENES["menu"])
	var scr: GDScript = load(path)
	var node: Node = scr.new()
	if "args" in node:
		node.set("args", args)
	holder.add_child(node)
	if node is Control:
		UI.full(node as Control)
	current = node


func toast(msg: String, color: Color = UI.INK) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.97), color, 12, 3, 14))
	var l := UI.label(msg, 21)
	l.custom_minimum_size = Vector2(600, 0)
	p.add_child(l)
	toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save()
