extends RefCounted
## Short phone vibration cues. Preload this file; it has no class_name.
## Does nothing on desktop, when Save "low_fx" is on, or when Save "haptics" is false (default true).
## Calls:  Haptics.tap()  Haptics.hit()  Haptics.good()  Haptics.bad()

const MIN_GAP_MS := 40

static var _last_ms := 0


static func enabled() -> bool:
	if not (OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web")):
		return false
	if bool(Save.get_v("low_fx", false)):
		return false
	return bool(Save.get_v("haptics", true))


static func _buzz(ms: int, amp: float = -1.0) -> void:
	if not enabled():
		return
	var now := Time.get_ticks_msec()
	if now - _last_ms < MIN_GAP_MS:
		return
	_last_ms = now
	Input.vibrate_handheld(ms, amp)


static func tap() -> void:
	_buzz(12, 0.4)


static func hit() -> void:
	_buzz(28, 0.7)


static func good() -> void:
	_buzz(40, 0.5)


static func bad() -> void:
	_buzz(80, 1.0)
