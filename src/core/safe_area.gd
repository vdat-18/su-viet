extends RefCounted
## Notch / home-bar insets in canvas units (the 1280x720 stretched canvas). Preload; no class_name.
## Only phones and tablets report insets; desktop (taskbar) and web return zero.
## Save "safe_test" (array [left, top, right, bottom] in canvas units) forces insets, for screenshots.
## Use:  var m := SafeArea.insets()  ->  Vector4(left, top, right, bottom)

static func insets(canvas: Vector2 = Vector2(1280, 720)) -> Vector4:
	var test: Variant = Save.get_v("safe_test", null)
	if test is Array and (test as Array).size() == 4:
		return Vector4(float(test[0]), float(test[1]), float(test[2]), float(test[3]))
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return Vector4.ZERO
	var screen := Vector2(DisplayServer.screen_get_size())
	var win := Vector2(DisplayServer.window_get_size())
	if screen.x <= 0.0 or screen.y <= 0.0 or win.x <= 0.0 or win.y <= 0.0:
		return Vector4.ZERO
	var area := Rect2(DisplayServer.get_display_safe_area())
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return Vector4.ZERO
	# screen pixels -> canvas units (keep aspect: one scale for both axes)
	var k := minf(win.x / canvas.x, win.y / canvas.y)
	if k <= 0.0:
		return Vector4.ZERO
	var l := maxf(0.0, area.position.x) / k
	var t := maxf(0.0, area.position.y) / k
	var r := maxf(0.0, screen.x - area.end.x) / k
	var b := maxf(0.0, screen.y - area.end.y) / k
	return Vector4(minf(l, 160.0), minf(t, 160.0), minf(r, 160.0), minf(b, 160.0))
