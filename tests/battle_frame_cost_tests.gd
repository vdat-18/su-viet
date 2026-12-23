extends SceneTree
## Headless tests for the battle frame-cost round (src/game/run.gd, army.gd, draw_kit.gd): static layers are not
## redrawn every frame, and the batched ring helpers behave.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/battle_frame_cost_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const DrawKit := preload("res://src/game/draw_kit.gd")

var _pass := 0
var _fail := 0
var _save: Node
var _draws := {}


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_battle_frame_cost_tests_save.json"
	_save.d = _save._defaults()
	for t in [test_ring_helpers, test_quad_helpers, test_shadows_gating, test_battle_static_layers, test_hud_skin]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _count(n: CanvasItem) -> void:
	_draws[n] = 0
	n.draw.connect(func(): _draws[n] = int(_draws[n]) + 1)


class Dummy extends Node2D:
	var big := false

	func _draw() -> void:
		DrawKit.circle_line(self, Vector2(50, 50), 20.0, Color.WHITE, 4.0)
		DrawKit.circle_line(self, Vector2(50, 50), 300.0, Color.WHITE, 4.0)   # too big for the texture: falls back to draw_arc
		DrawKit.ring(self, Vector2(200, 50), 30.0, 11.0, 0.8, Color.RED)
		DrawKit.circle_line(self, Vector2.ZERO, 2.0, Color.WHITE, 8.0)       # thicker than the radius: falls back


func test_ring_helpers(errs: Array) -> void:
	var a := DrawKit.ring_tex(0.8)
	var b := DrawKit.ring_tex(0.801)
	if a != b:
		errs.append("ring textures are not cached by inner radius")
	var img := a.get_image()
	var n := img.get_width()
	if img.get_pixel(n / 2, n / 2).a > 0.01:
		errs.append("the middle of a ring must be clear")
	if img.get_pixel(n / 2, 1).a < 0.5:
		errs.append("the rim of a ring must be solid")
	var d := Dummy.new()
	root.add_child(d)
	await _frames(2)   # draws without errors
	d.queue_free()


class QuadDummy extends Node2D:
	func _draw() -> void:
		DrawKit.line_q(self, Vector2(0, 0), Vector2(40, 0), 4.0, Color.WHITE)
		DrawKit.rect_q(self, Rect2(0, 10, 20, 8), Color.RED)
		DrawKit.oval_q(self, Vector2(30, 30), 8.0, 5.0, Color.GREEN)
		DrawKit.dome_q(self, Vector2(30, 60), 10.0, Color.BLUE)
		DrawKit.tri_q(self, Vector2(0, 0), Vector2(10, 0), Vector2(5, 9), Color.WHITE)
		DrawKit.poly_q(self, PackedVector2Array([Vector2(0, 0), Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)]), Color.WHITE)
		DrawKit.poly_q(self, PackedVector2Array([Vector2(0, 0), Vector2(9, 0), Vector2(4, 9)]), Color.WHITE)   # not a quad: real polygon


## The drawn-soldier primitives all share the dot texture (so a crowd batches) and a drawn ally army draws without errors.
func test_quad_helpers(errs: Array) -> void:
	var d := QuadDummy.new()
	root.add_child(d)
	_count(d)
	await _frames(2)
	if int(_draws[d]) < 1:
		errs.append("the quad helpers did not draw")
	d.queue_free()
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep25_dienbienphu1954"})
	root.add_child(r)
	await _frames(3)
	r.state = "play"
	await _frames(10)
	var looks := {}
	if r.army != null:
		for a in r.army.allies:
			looks[a.look] = true
	if r.army == null or r.army.allies.is_empty():
		errs.append("ep25 has no allies to draw")
	elif not looks.has("person"):
		errs.append("ep25 allies are not drawn people (looks: %s)" % str(looks.keys()))
	r.queue_free()


func test_shadows_gating(errs: Array) -> void:
	var layer := Node2D.new()
	var sh := DrawKit.Shadows.new()
	layer.add_child(sh)
	var u1 = load("res://src/game/unit.gd").new()
	var u2 = load("res://src/game/unit.gd").new()
	for u in [u1, u2]:
		u.land = true
		u.tex = DrawKit.dot()
		layer.add_child(u)
	root.add_child(layer)
	_count(sh)
	await _frames(3)
	var base: int = _draws[sh]
	await _frames(20)
	if int(_draws[sh]) != base:
		errs.append("shadows of a standing crowd redrew %d times in 20 frames" % (int(_draws[sh]) - base))
	base = _draws[sh]
	u1.position = Vector2(40, 10)
	await _frames(2)
	if int(_draws[sh]) <= base:
		errs.append("a moved unit did not redraw the shadows")
	base = _draws[sh]
	u2.fog_alpha = 0.5
	await _frames(2)
	if int(_draws[sh]) <= base:
		errs.append("a faded unit did not redraw the shadows")
	base = _draws[sh]
	var u3 = load("res://src/game/unit.gd").new()
	u3.land = true
	u3.tex = DrawKit.dot()
	layer.add_child(u3)
	await _frames(2)
	if int(_draws[sh]) <= base:
		errs.append("a new unit did not redraw the shadows")
	layer.queue_free()


func test_battle_static_layers(errs: Array) -> void:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep11_bachdang938"})
	root.add_child(r)
	await _frames(3)
	r.state = "play"
	_count(r)
	_count(r.overlay)
	if r.army != null:
		_count(r.army)
	await _frames(4)
	var g0: int = _draws[r]
	var o0: int = _draws[r.overlay]
	r.enemies.clear()   # an empty field, a standing hero: nothing moves
	r.parts.clear()
	r.texts.clear()
	await _frames(30)
	if int(_draws[r]) != g0:
		errs.append("the static ground was redrawn %d times in 30 frames" % (int(_draws[r]) - g0))
	var od: int = int(_draws[r.overlay]) - o0
	if od > 4:
		errs.append("an empty overlay was redrawn %d times in 30 frames" % od)
	# something to show: a floating text brings the overlay back
	r._float_text(r.player.position, "x", Color.WHITE)
	var o1: int = _draws[r.overlay]
	await _frames(3)
	if int(_draws[r.overlay]) <= o1:
		errs.append("a floating text did not redraw the overlay")
	r.queue_free()
	await _frames(2)


func test_hud_skin(errs: Array) -> void:
	var HudSkin = load("res://src/game/hud_skin.gd")   # loaded late: it needs the Sfx autoload through UI
	var b = HudSkin.box(Color(0, 0, 0, 0.5), Color.WHITE, 12, 2, 12)
	if not (b is StyleBox) or b is StyleBoxFlat:
		errs.append("the plate must be baked into the atlas, not a StyleBoxFlat")
	var again = HudSkin.box(Color(0, 0, 0, 0.5), Color.WHITE, 12, 2, 12)
	if again.region != b.region:
		errs.append("a box baked twice must reuse its atlas region")
	var ic: Control = HudSkin.icon("heart", 30.0)
	root.add_child(ic)
	await _frames(2)   # draws without errors
	if ic.custom_minimum_size != Vector2(30, 30):
		errs.append("icon size changed")
	ic.queue_free()
	var btn: Button = HudSkin.button(Button.new())
	if btn.z_index != 1 or btn.get_child_count() != 1:
		errs.append("a HUD button sits on z 1 with its face as a child")
	if not (b.ts == 2.0) or b.region.size.x != 56.0:
		errs.append("boxes are baked at 2x (56 px for a radius-12 plate), got %s" % str(b.region.size))
	# a button that becomes disabled / pressed repaints its baked face
	var hb: Button = HudSkin.button(Button.new())
	hb.toggle_mode = true
	hb.text = "x"
	root.add_child(hb)
	await _frames(3)
	var face: Control = hb.get_child(0)
	if face.get_meta("state", "") != "normal":
		errs.append("button face starts normal, got %s" % str(face.get_meta("state", "")))
	hb.disabled = true
	await _frames(3)
	if face.get_meta("state", "") != "disabled":
		errs.append("a disabled button kept its old face: %s" % str(face.get_meta("state", "")))
	hb.disabled = false
	hb.button_pressed = true
	await _frames(3)
	if face.get_meta("state", "") != "pressed":
		errs.append("a toggled button kept its old face: %s" % str(face.get_meta("state", "")))
	hb.queue_free()
	btn.free()
	if not HudSkin.map_ready():
		errs.append("the minimap pieces must fit in the atlas")
