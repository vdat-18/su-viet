extends Node
## Cross-cutting helpers: navigation, input map, hit-stop, screen shake, texture cache.

var main: Node = null
var shake_amount := 0.0
var base_ts := 1.0   # debug: --ts=N speeds the game up for automated tests
var _tex: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ts="):
			base_ts = float(a.substr(5))
			Engine.time_scale = base_ts


func goto(scene: String, args: Dictionary = {}) -> void:
	if main:
		main.goto(scene, args)


## Cached art. Bounded: at most TEX_BUDGET bytes of decoded pixels stay cached (least recently used go first),
## so visiting many picture screens cannot grow memory without limit. A screen that still shows a texture keeps
## it alive through its own reference; the ResourceLoader hands the same object back if it is asked again.
## Names with no art file are remembered in _missing (no per-name disk probe, and no null entries in the cache).
## 160 MB on a desktop (kidstory alone shows about 75 MB of pictures, and a screen that does not fit in the budget
## decodes everything again on every visit); 96 MB on phones and in the browser. Only unused ones are ever dropped.
const TEX_BUDGET := 160 * 1024 * 1024
const TEX_BUDGET_SMALL := 96 * 1024 * 1024
const THUMB_BUDGET := 24 * 1024 * 1024
var _missing: Dictionary = {}
var _thumbs: Dictionary = {}   # "name@width" -> Texture2D, same LRU rules


func tex(name: String) -> Texture2D:
	if _tex.has(name):
		var hit: Texture2D = _tex[name]
		_tex.erase(name)  # re-insert: Dictionary keeps insertion order, so the first key is the oldest
		_tex[name] = hit
		return hit
	if _missing.has(name):
		return null
	var t: Texture2D = null
	for ext in ["webp", "png"]:
		var path := "res://assets/art/%s.%s" % [name, ext]
		if ResourceLoader.exists(path):
			t = load(path)
			break
	if t == null:
		_missing[name] = true
		return null
	_tex[name] = t
	_trim(_tex, _tex_budget())
	return t


## A small copy of the art for thumbnails (about 15x less memory than the 1024 px original). Falls back to the
## full texture when the image cannot be read (e.g. a compressed-only texture).
func tex_thumb(name: String, width: int) -> Texture2D:
	var key := "%s@%d" % [name, width]
	if _thumbs.has(key):
		var hit: Texture2D = _thumbs[key]
		_thumbs.erase(key)
		_thumbs[key] = hit
		return hit
	var cached := _tex.has(name)
	var full: Texture2D = tex(name)
	if full == null:
		return null
	var out: Texture2D = full
	if full.get_width() > width:
		var img := full.get_image()
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			var h := maxi(1, int(round(float(img.get_height()) * width / img.get_width())))
			img.resize(width, h, Image.INTERPOLATE_BILINEAR)
			out = ImageTexture.create_from_image(img)
	_thumbs[key] = out
	_trim(_thumbs, THUMB_BUDGET)
	if not cached:
		_tex.erase(name)  # a thumbnail request must not leave the big original cached
	return out


func _tex_budget() -> int:
	return TEX_BUDGET_SMALL if (OS.has_feature("mobile") or OS.has_feature("web")) else TEX_BUDGET


static func _bytes(t: Texture2D) -> int:
	return t.get_width() * t.get_height() * 4


## Only pictures nobody else holds (reference count 1 = this dictionary) count against the budget and may go:
## one a screen still shows costs nothing extra, and dropping it would only force a second decode.
func _trim(cache: Dictionary, budget: int) -> void:
	var total := 0
	for k in cache:
		var t: Texture2D = cache[k]
		if t.get_reference_count() <= 2:  # the dictionary + this loop variable
			total += _bytes(t)
	if total <= budget:
		return
	var keys := cache.keys()
	for i in keys.size() - 1:  # the newest entry always stays
		var old: Texture2D = cache[keys[i]]
		if old.get_reference_count() > 2:  # in use elsewhere
			continue
		total -= _bytes(old)
		cache.erase(keys[i])
		if total <= budget:
			return


## For tests: how many textures and (approximate) bytes the caches hold.
func cache_stats() -> Dictionary:
	var b := 0
	for k in _tex:
		b += _bytes(_tex[k])
	for k in _thumbs:
		b += _bytes(_thumbs[k])
	return {"tex": _tex.size(), "thumbs": _thumbs.size(), "bytes": b}


func hitstop(seconds: float) -> void:
	if Engine.time_scale < base_ts * 0.5:
		return
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = base_ts


## Short slow motion (e.g. a perfect dodge). Uses real time so it always ends.
func slowmo(scale: float, seconds: float) -> void:
	if Engine.time_scale < base_ts * 0.5:
		return
	Engine.time_scale = base_ts * scale
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = base_ts


func shake(amount: float) -> void:
	if Save.get_v("shake", true) and not Save.get_v("low_fx", false):
		shake_amount = maxf(shake_amount, amount)


func _process(delta: float) -> void:
	shake_amount = move_toward(shake_amount, 0.0, delta * 40.0)


func _setup_input() -> void:
	_action("move_left", [KEY_A, KEY_LEFT])
	_action("move_right", [KEY_D, KEY_RIGHT])
	_action("move_up", [KEY_W, KEY_UP])
	_action("move_down", [KEY_S, KEY_DOWN])
	_action("dash", [KEY_SPACE, KEY_SHIFT])
	_action("attack", [KEY_J, KEY_K])
	_action("stake", [KEY_E, KEY_L])
	_action("pause", [KEY_ESCAPE, KEY_P])
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("stake", MOUSE_BUTTON_RIGHT)
	_joy_button("dash", JOY_BUTTON_A)
	_joy_button("attack", JOY_BUTTON_X)
	_joy_button("stake", JOY_BUTTON_B)
	_joy_button("pause", JOY_BUTTON_START)
	_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _ensure(name: String) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name, 0.3)


func _action(name: String, keys: Array) -> void:
	_ensure(name)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)


func _mouse(name: String, b: int) -> void:
	_ensure(name)
	var e := InputEventMouseButton.new()
	e.button_index = b
	InputMap.action_add_event(name, e)


func _joy_button(name: String, b: int) -> void:
	_ensure(name)
	var e := InputEventJoypadButton.new()
	e.button_index = b
	InputMap.action_add_event(name, e)


func _joy_axis(name: String, axis: int, value: float) -> void:
	_ensure(name)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(name, e)
