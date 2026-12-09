extends RefCounted
## Cheaper battle drawing for phones and the web. draw_circle / draw_colored_polygon build a new
## polygon (its own draw call) every time an item redraws; a shared dot texture and quad
## primitives are plain batched quads.

const SIZE := 32
static var _dot: ImageTexture


static func dot() -> ImageTexture:
	if _dot == null:
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var r := SIZE * 0.5 - 1.0
		for y in SIZE:
			for x in SIZE:
				var d := Vector2(x + 0.5 - SIZE * 0.5, y + 0.5 - SIZE * 0.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(r + 0.5 - d, 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(img)
	return _dot


## Same look as ci.draw_circle(p, r, col).
static func disc(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	oval(ci, p, r, r, col)


static func oval(ci: CanvasItem, p: Vector2, rx: float, ry: float, col: Color) -> void:
	var k := SIZE / (SIZE - 2.0)  # the dot has a 1 px clear margin
	var h := Vector2(rx, ry) * k
	ci.draw_texture_rect(dot(), Rect2(p - h, h * 2.0), false, col)


## A filled triangle as a quad primitive, so it batches with draw_line.
static func tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c, c]), PackedColorArray([col]), PackedVector2Array())


## First child of the unit layer: every ground shadow in one batch, under all the units, so the
## sprites that follow can batch with each other.
class Shadows extends Node2D:
	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		for u in get_parent().get_children():
			if u != self and u.visible and u.has_method("draw_shadow"):
				u.draw_shadow(self)
