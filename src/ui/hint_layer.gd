extends CanvasLayer
## One on-theme hint bubble, drawn above every screen (used by UI.attach_hint).
## Shows a short usage hint next to a button: press-and-hold on touch, keyboard/gamepad focus.
## Hover on a mouse uses the native tooltip (themed in UI.make_theme).

const MAX_W := 360.0
const MARGIN := 8.0

var _panel: PanelContainer
var _label: Label
var _owner: Control
var _until := 0
var _token := 0
var _last_nav := -100000


func _init() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_M, 2, 12)
	sb.shadow_color = Color(UI.INK, 0.35)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 4)
	_panel.add_theme_stylebox_override("panel", sb)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_override("font", UI.FONT_BODY)
	_label.add_theme_color_override("font_color", UI.INK)
	_panel.add_child(_label)
	_panel.visible = false
	add_child(_panel)
	set_process(false)


func is_showing() -> bool:
	return _panel != null and _panel.visible


func shown_for() -> Control:
	return _owner if is_showing() else null


func panel_rect() -> Rect2:
	return _panel.get_global_rect() if _panel else Rect2()


## True when the last key / gamepad input was within `ms` (keyboard focus moves, not mouse clicks).
func recent_nav(ms: int = 300) -> bool:
	return Time.get_ticks_msec() - _last_nav <= ms


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed or e is InputEventJoypadButton and e.pressed:
		_last_nav = Time.get_ticks_msec()
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		_last_nav = Time.get_ticks_msec()
	elif e is InputEventMouseButton and e.pressed:
		hide_now()  # the next press (on a button, a hold starts again) closes an old bubble


func hide_now() -> void:
	_token += 1
	if _panel:
		_panel.visible = false
	_owner = null
	set_process(false)


## Shorten the remaining time (finger lifted: keep it readable a moment longer, then fade).
func release(linger_ms: int) -> void:
	_until = mini(_until, Time.get_ticks_msec() + linger_ms)


func show_for(b: Control, text: String, max_ms: int = 2500) -> void:
	if text == "" or not is_instance_valid(b) or _panel == null:
		return
	_token += 1
	var tok := _token
	_owner = b
	_until = Time.get_ticks_msec() + max_ms
	var size_px := UI.fs(20)
	_label.add_theme_font_size_override("font_size", size_px)
	_label.text = text
	var w := 0.0
	for line in text.split("\n"):
		w = maxf(w, UI.FONT_BODY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x)
	_label.custom_minimum_size = Vector2(clampf(ceilf(w) + 4.0, 80.0, MAX_W), 0)
	_label.size = Vector2(_label.custom_minimum_size.x, 0)
	_panel.modulate.a = 0.0
	_panel.visible = true
	_panel.reset_size()
	await get_tree().process_frame
	if tok != _token or not is_instance_valid(b):
		return
	_panel.reset_size()
	var vis := get_viewport().get_visible_rect().size
	var r := b.get_global_transform() * Rect2(Vector2.ZERO, b.size)
	r = r.abs()
	var ps := _panel.size
	var x := clampf(r.position.x + r.size.x * 0.5 - ps.x * 0.5, MARGIN, maxf(MARGIN, vis.x - ps.x - MARGIN))
	var y := r.position.y - ps.y - 12.0  # above first: a finger covers what is below
	if y < MARGIN:
		y = r.end.y + 12.0
	y = clampf(y, MARGIN, maxf(MARGIN, vis.y - ps.y - MARGIN))
	_panel.position = Vector2(x, y)
	_panel.modulate.a = 1.0
	set_process(true)


func _process(_d: float) -> void:
	if not is_instance_valid(_owner) or not _owner.is_visible_in_tree() or Time.get_ticks_msec() >= _until:
		hide_now()
