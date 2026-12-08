extends Control
## Banner "turn your phone sideways", shown while the window is taller than wide on a touch device.
## Dismiss hides it for the session. Add once, on top of the app UI:  ui.add_child(RotateHint.new()) -- see below.
## (no class_name; use  preload("res://src/ui/rotate_hint.gd").new() )

static var dismissed := false

var _panel: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(self)
	z_index = 100
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("mob_rotate"), 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.button(Loc.t("mob_dismiss"), func():
		dismissed = true
		_refresh(), Vector2(200, 64))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	_panel = UI.panel(vb)
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.custom_minimum_size = Vector2(560, 0)
	_panel.offset_left = -280.0
	_panel.offset_right = 280.0
	_panel.offset_top = 12.0
	add_child(_panel)
	get_viewport().size_changed.connect(_refresh)
	_refresh()


static func wanted() -> bool:
	if dismissed:
		return false
	if not (DisplayServer.is_touchscreen_available() or bool(Save.get_v("touch", false))):
		return false
	var w := DisplayServer.window_get_size()
	return w.y > w.x


func _refresh() -> void:
	if _panel:
		_panel.visible = wanted()
