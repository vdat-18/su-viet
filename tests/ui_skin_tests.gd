extends SceneTree
## Headless tests for src/ui/ui_skin.gd (baked pieces of the UI kit, docs/ui/01-ui-kit.md 4.2).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ui_skin_tests.gd --quit-after 3000

const KIT_CAP := 1572864  # 1.5 MB for all kit textures together
const KINDS := ["back", "next", "down", "check", "cross", "play", "search", "lock", "gear", "book", "scroll", "map", "replay",
	"home", "sound_on", "sound_off", "star", "drum", "lantern", "people", "kite", "hand", "keys"]

var S: GDScript = null
var U: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	S = load("res://src/ui/ui_skin.gd")
	U = load("res://src/ui/ui.gd")
	var tests: Array[Callable] = [t_blocks, t_block_pixels, t_ring_sheet, t_nine, t_icons, t_controls, t_band_seal, t_budget]
	for t in tests:
		_report(t.get_method(), t.call())
	_report("t_draw", await t_draw())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(test_name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [test_name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % test_name)


## Every box the kit's theme needs (4.3), by name.
func _boxes() -> Dictionary:
	var clear := Color(0, 0, 0, 0)
	var d := {
		"normal": S.block(U.PAPER_DARK, U.PAPER_SHADE),
		"hover": S.block(U.GOLD_LIGHT, U.PAPER_SHADE),
		"pressed": S.block(U.INDIGO, clear, U.INK, 3, true),
		"disabled": S.block(U.PAPER, clear, U.INK_SOFT, 2, false, false),
		"primary": S.block(U.RED, U.RED_DEEP),
		"primary_hover": S.block(U.RED, U.RED_DEEP, U.INK, 3, false, true, true),
		"primary_pressed": S.block(U.RED_DEEP, clear, U.INK, 3, true),
		"quiet": S.block(clear, clear, U.INK_SOFT, 2, false, false),
		"quiet_hover": S.block(U.GOLD_LIGHT, clear, U.INK_SOFT, 2, false, false),
		"ring": S.ring(),
		"ring_flat": S.ring(false),
		"sheet": S.sheet(),
		"sheet_plain": S.sheet(true),
	}
	for c: Color in [U.WASH_RED, U.WASH_INDIGO, U.WASH_JADE, U.GOLD_LIGHT]:
		d["tone_" + c.to_html()] = S.block(c, c.darkened(0.18))
	return d


func t_blocks() -> Array:
	var e: Array = []
	var a := _boxes()
	var b := _boxes()
	for k: String in a:
		if a[k] == null or a[k].tex == null:
			e.append("%s did not bake" % k)
			continue
		if a[k] == b[k]:
			e.append("%s: a second call must give a new box" % k)
		if a[k].tex != b[k].tex:
			e.append("%s: the texture is not shared" % k)
	return e


func _px(box: StyleBox, x: float, y: float) -> Color:
	return box.tex.get_image().get_pixel(int(x * 2.0), int(y * 2.0))


func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a) < 0.05


func t_block_pixels() -> Array:
	var e: Array = []
	var d := _boxes()
	if not _near(_px(d.normal, 24, 24), U.PAPER_DARK): e.append("normal face colour")
	if not _near(_px(d.normal, 24, 1), U.INK): e.append("normal keyline")
	if not _near(_px(d.normal, 24, 49), U.PAPER_SHADE): e.append("normal side band")
	if _px(d.pressed, 24, 2).a > 0.01: e.append("the pressed face must start 4 lower")
	if not _near(_px(d.pressed, 24, 28), U.INDIGO): e.append("pressed face colour")
	if _px(d.disabled, 24, 50).a > 0.01: e.append("a flat block has no band")
	if _px(d.quiet, 24, 24).a > 0.01 or not d.quiet.hollow: e.append("the quiet face must be clear")
	if not _near(_px(d.primary_hover, 24, 6), U.GOLD): e.append("gold line of the primary hover")
	if _px(d.ring, 26, 28).a > 0.01 or not d.ring.hollow: e.append("the ring must be hollow")
	if not _near(_px(d.ring, 26, 4), U.GOLD): e.append("gold of the ring")
	if _px(d.sheet, 50, 26).a < 0.1: e.append("the sheet has no red plate")
	if _px(d.sheet_plain, 50, 26).a > 0.01: e.append("the plain sheet must have no plate")
	if not _near(_px(d.sheet_plain, 24, 24), U.PAPER_LIGHT): e.append("the plain sheet must be opaque")
	return e


func t_ring_sheet() -> Array:
	var e: Array = []
	if S.ring().eb != 6.0 or S.ring(false).eb != 2.0:
		e.append("the ring must wrap the band only when asked")
	var s: StyleBox = S.sheet()
	if s.er != 4.0 or s.eb != 4.0:
		e.append("the sheet must draw its plate outside the control")
	if s.get_margin(SIDE_LEFT) > 0.0:
		e.append("the caller sets the content margins")
	return e


func t_nine() -> Array:
	var e: Array = []
	var s: StyleBox = S.block(U.PAPER_DARK, U.PAPER_SHADE)
	s.content_margin_left = 16
	var c: StyleBox = s.duplicate()
	for f: String in ["tex", "region", "ts", "ml", "mt", "mr", "mb", "el", "et", "er", "eb", "hollow", "content_margin_left"]:
		if c.get(f) != s.get(f):
			e.append("duplicate() lost %s" % f)
	for k: String in _boxes():
		var n: StyleBox = _boxes()[k]
		if (n.ml + n.mr) * n.ts >= n.region.size.x or (n.mt + n.mb) * n.ts >= n.region.size.y:
			e.append("%s: the margins leave no centre" % k)
	return e


func t_icons() -> Array:
	var e: Array = []
	var seen := {}
	for k: String in KINDS:
		var t: Texture2D = S.icon(k, 28, U.INK)
		if t == null:
			e.append("%s did not bake" % k)
			continue
		if t.get_size() != Vector2(28, 28):
			e.append("%s: size %s" % [k, t.get_size()])
		if t != S.icon(k, 28, U.INK):
			e.append("%s is not cached" % k)
		if t == S.icon(k, 28, Color.WHITE):
			e.append("%s: colours share a texture" % k)
		var im := t.get_image()
		if im.get_width() != 56 or im.get_used_rect().size.x < 14:
			e.append("%s is empty or not baked at 2x" % k)
		var h := hash(im.get_data())
		if seen.has(h):
			e.append("%s looks the same as %s" % [k, seen[h]])
		seen[h] = k
	for k: String in ["kite", "hand", "keys"]:
		if S.icon(k, 112, U.INK) == null or S.icon(k, 112, U.INK).get_size() != Vector2(112, 112):
			e.append("%s at 112" % k)
	if S.icon("no_such_icon", 28, U.INK) != null:
		e.append("an unknown kind must be null")
	return e


func t_controls() -> Array:
	var e: Array = []
	var want := {"coin": [S.coin(), S.coin(), Vector2(32, 32)], "box_on": [S.check_box(true), S.check_box(true), Vector2(28, 28)],
		"box_off": [S.check_box(false), S.check_box(false), Vector2(28, 28)], "on": [S.toggle(true), S.toggle(true), Vector2(68, 36)],
		"off": [S.toggle(false), S.toggle(false), Vector2(68, 36)]}
	for k: String in want:
		var w: Array = want[k]
		if w[0] == null:
			e.append("%s did not bake" % k)
		elif w[0] != w[1]:
			e.append("%s is not cached" % k)
		elif w[0].get_size() != w[2]:
			e.append("%s: size %s" % [k, w[0].get_size()])
	if S.toggle(true) == S.toggle(false) or S.check_box(true) == S.check_box(false):
		e.append("on and off share a texture")
	return e


func t_band_seal() -> Array:
	var e: Array = []
	for k: Array in [["fret", 16, 24], ["cloud", 20, 120]]:
		var t: Texture2D = S.band(k[0], U.RED, k[1])
		if t == null or t.get_size() != Vector2(k[2], k[1]):
			e.append("%s tile" % k[0])
			continue
		# seamless: the first and the last column carry the same line
		var im := t.get_image()
		for y in im.get_height():
			if absf(im.get_pixel(0, y).a - im.get_pixel(im.get_width() - 1, y).a) > 0.1:
				e.append("%s has a seam at row %d" % [k[0], y])
				break
	if S.band("nothing", U.RED, 16) != null:
		e.append("an unknown band must be null")
	var s: Texture2D = S.seal(64, U.RED)
	if s == null or s != S.seal(64, U.RED) or s.get_size() != Vector2(64, 64):
		e.append("seal")
	elif s == S.seal(64, U.RED, true):
		e.append("the plain seal must be another texture")
	return e


func t_budget() -> Array:
	var e: Array = []
	# what a session bakes: every box, control and ornament, all icons white at button size, a few on cards and the first-run ones
	S._tex.clear()
	S._bytes = 0
	_boxes()
	S.coin()
	for on: bool in [true, false]:
		S.check_box(on)
		S.toggle(on)
	S.band("fret", U.RED, 16)
	S.band("cloud", U.INDIGO, 20)
	S.seal(64, U.RED)
	for k: String in KINDS:
		S.icon(k, 28, Color.WHITE)
	for k: String in ["lock", "star", "check"]:
		S.icon(k, 40, U.INK)
	for k: String in ["kite", "drum", "hand", "keys"]:
		S.icon(k, 56, U.INK)
	var n: int = S.baked_bytes()
	print("      kit textures: %d KB in %d pieces" % [n / 1024, S._tex.size()])
	if n <= 0 or n > KIT_CAP:
		e.append("%d bytes, the cap is %d" % [n, KIT_CAP])
	return e


## The boxes draw through a real control, also when it is smaller than the margins.
func t_draw() -> Array:
	var e: Array = []
	for sz: Vector2 in [Vector2(200, 56), Vector2(20, 10), Vector2.ZERO]:
		for k: String in _boxes():
			var p := Panel.new()
			p.add_theme_stylebox_override("panel", _boxes()[k])
			p.size = sz
			root.add_child(p)
			p.queue_free()
	await process_frame
	await process_frame
	var empty: StyleBox = S.Nine.new()
	var q := Panel.new()
	q.add_theme_stylebox_override("panel", empty)
	q.size = Vector2(50, 50)
	root.add_child(q)
	await process_frame
	q.queue_free()
	return e
