extends Control
## Small floating speaker button, bottom-left above the safe area. Toggles Master bus mute; remembers Save "muted".
## Add to Main's `ui` layer:  ui.add_child(preload("res://src/ui/mute_button.gd").new())

const SafeArea := preload("res://src/core/safe_area.gd")
const QuizPanel := preload("res://src/ui/quiz_panel.gd")

var _btn: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var muted: bool = bool(Save.get_v("muted", false))
	AudioServer.set_bus_mute(0, muted)
	_btn = Button.new()
	_btn.custom_minimum_size = Vector2(76, 60)
	_btn.size = Vector2(76, 60)
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.modulate.a = 0.6
	_btn.add_theme_font_size_override("font_size", 22)
	_btn.icon = QuizPanel.speaker_icon(22)  # drawn in code: the web font has no emoji
	_btn.pressed.connect(_toggle)
	var t := Timer.new()  # state check 3 times a second instead of every frame
	t.wait_time = 0.33
	t.autostart = true
	t.timeout.connect(_poll)
	add_child(t)
	_btn.mouse_entered.connect(func(): _btn.modulate.a = 1.0)
	_btn.mouse_exited.connect(func(): _btn.modulate.a = 0.6)
	add_child(_btn)
	_place()
	_refresh()
	get_viewport().size_changed.connect(_place)
	Loc.language_changed.connect(_refresh)  # this button outlives every screen


func _place() -> void:
	var ins := SafeArea.insets()
	# bottom-left: the top-right corner holds language / pause / back buttons on most screens
	_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_btn.offset_left = 8.0 + ins.x
	_btn.offset_right = _btn.offset_left + 76.0
	_btn.offset_bottom = -(8.0 + ins.w)
	_btn.offset_top = _btn.offset_bottom - 60.0


## Hidden during a battle (the touch stick lives there; the pause menu has its own sound sliders).
func _poll() -> void:
	var cur: Node = Fx.main.current if Fx.main else null
	_btn.visible = not (cur != null and cur.has_method("_open_pause"))
	var want := bool(Save.get_v("muted", false))  # another pupil profile may have been picked
	if want != AudioServer.is_bus_mute(0):
		AudioServer.set_bus_mute(0, want)
		_refresh()


func _toggle() -> void:
	var m := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, m)
	Save.set_v("muted", m)
	_refresh()


func _refresh() -> void:
	var m := AudioServer.is_bus_mute(0)
	# icon + word + tooltip: never colour alone
	_btn.text = Loc.t("wg_mute_word_off") if m else Loc.t("wg_mute_word_on")
	_btn.tooltip_text = Loc.t("wg_mute_off") if m else Loc.t("wg_mute_on")
