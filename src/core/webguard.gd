extends Node
## Web resilience: auto-pause a running battle when the tab/window loses focus, and offer light mode once
## when the frame rate stays low. Add as a child of Main. Inert in headless / --bot runs.

const FPS_LIMIT := 25.0
const FPS_WINDOW := 5.0
const WARMUP := 1.0
const POLL_SEC := 0.25

var _active := true
var _in_battle_t := 0.0
var _sum := 0.0
var _n := 0
var _win_t := 0.0
var _card: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--bot"):
		_active = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			_active = false
	set_process(false)
	if _active:
		var t := Timer.new()  # sampled 4 times a second instead of every frame
		t.wait_time = POLL_SEC
		t.autostart = true
		t.timeout.connect(_poll)
		add_child(t)


func _run_node() -> Node:
	var m: Node = Fx.main
	if m == null:
		return null
	var c: Node = m.get("current")
	if c != null and c.has_method("_open_pause") and "state" in c:
		return c
	return null


func _notification(what: int) -> void:
	if not _active:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		var r := _run_node()
		if r != null:
			var s: String = str(r.get("state"))
			if s == "play" or s == "quiz" or s == "choice":
				if s == "play":
					r.call("_open_pause")


func _poll() -> void:
	var delta := POLL_SEC
	var r := _run_node()
	if r == null and _card != null:
		_close_card()  # the battle is gone: do not leave the hint over the next screen
	if r == null or str(r.get("state")) != "play" or get_tree().paused:
		_in_battle_t = 0.0
		_sum = 0.0
		_n = 0
		_win_t = 0.0
		return
	_in_battle_t += delta
	if _card != null:
		_place_card()
	if _in_battle_t < WARMUP or _card != null:
		return
	if Save.get_v("low_fx", false) or (Save.get_v("seen", []) as Array).has("fps_hint_seen"):
		return
	var view: Variant = r.get("view3d")
	if view != null and view.easing():   # the 3D picture still has something to save: no question yet
		_in_battle_t = 0.0
		_sum = 0.0
		_n = 0
		_win_t = 0.0
		return
	_sum += Engine.get_frames_per_second()
	_n += 1
	_win_t += delta
	if _win_t >= FPS_WINDOW:
		var avg := _sum / maxf(1.0, float(_n))
		_sum = 0.0
		_n = 0
		_win_t = 0.0
		if avg < FPS_LIMIT:
			Save.mark_seen("fps_hint_seen")
			_show_card()


func _show_card() -> void:
	var ui: Control = Fx.main.ui
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.98), UI.GOLD, 12, 3, 14))
	_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_card.offset_left = -300.0
	_card.offset_right = 300.0
	_place_card()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("wg_fps_title"), 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("wg_fps_text"), 19, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(UI.button(Loc.t("wg_fps_on"), func():
		Save.set_v("low_fx", true)
		_close_card(), Vector2(220, 56)))
	hb.add_child(UI.button(Loc.t("wg_fps_off"), _close_card, Vector2(160, 56)))
	vb.add_child(hb)
	_card.add_child(vb)
	ui.add_child(_card)


## Above the commander's plate while there is one: it would cover the buttons.
func _place_card() -> void:
	var r := _run_node()
	var bar: Variant = r.get("hud_boss") if r != null else null
	var up := 120.0 if bar is Control and (bar as Control).is_visible_in_tree() else 0.0
	_card.offset_top = -190.0 - up
	_card.offset_bottom = -30.0 - up


func _close_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	_card = null
	_in_battle_t = -1.0e9  # never re-evaluate this session
