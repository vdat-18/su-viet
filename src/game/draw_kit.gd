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


# ---- textured primitives: lines, rects, ovals, triangles and quads that all use the dot texture, so
# they batch with each other (draw_line / draw_rect / draw_colored_polygon / draw_circle are three
# different draw types and every switch between them is a new draw call).
static var _qp := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _qc := PackedColorArray([Color.WHITE])
static var _qu := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
const _MID := Vector2(0.5, 0.5)


static func _quad(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	_qp[0] = a
	_qp[1] = b
	_qp[2] = c
	_qp[3] = d
	_qc[0] = col
	_qu[0] = ua
	_qu[1] = ub
	_qu[2] = uc
	_qu[3] = ud
	ci.draw_primitive(_qp, _qc, _qu, dot())


## Same look as ci.draw_line(a, b, col, width) (butt ends, no antialiasing).
static func line_q(ci: CanvasItem, a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var n := (b - a).orthogonal().normalized() * (width * 0.5)
	_quad(ci, a + n, b + n, b - n, a - n, col, _MID, _MID, _MID, _MID)


## Same look as a filled ci.draw_rect(r, col).
static func rect_q(ci: CanvasItem, r: Rect2, col: Color) -> void:
	_quad(ci, r.position, r.position + Vector2(r.size.x, 0), r.position + r.size, r.position + Vector2(0, r.size.y), col, _MID, _MID, _MID, _MID)


## Same look as oval(), as a primitive.
static func oval_q(ci: CanvasItem, p: Vector2, rx: float, ry: float, col: Color) -> void:
	var k := SIZE / (SIZE - 2.0)
	var h := Vector2(rx, ry) * k
	_quad(ci, p - h, p + Vector2(h.x, -h.y), p + h, p + Vector2(-h.x, h.y), col, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


## The upper half of a disc of radius r whose flat side is the horizontal line through p.
static func dome_q(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var h := r * SIZE / (SIZE - 2.0)
	_quad(ci, p + Vector2(-h, -h), p + Vector2(h, -h), p + Vector2(h, 0), p + Vector2(-h, 0), col, Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.5), Vector2(0, 0.5))


static func tri_q(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_quad(ci, a, b, c, c, col, _MID, _MID, _MID, _MID)


## A convex four-point polygon (the order goes round its outline).
static func poly_q(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() == 4:
		_quad(ci, pts[0], pts[1], pts[2], pts[3], col, _MID, _MID, _MID, _MID)
	else:
		ci.draw_colored_polygon(pts, col)


static var _rings := {}


## A ring texture (outer radius 1, inner radius `inner`), cached by inner radius in 1/64 steps.
static func ring_tex(inner: float) -> ImageTexture:
	var key := clampi(roundi(inner * 64.0), 1, 63)
	if _rings.has(key):
		return _rings[key]
	var n := 128
	var half := n * 0.5
	var ri := float(key) / 64.0 * (half - 1.0)
	var ro := half - 1.0
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - half, y + 0.5 - half).length()
			var a := clampf(minf(ro + 0.5 - d, d - ri + 0.5), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var t := ImageTexture.create_from_image(img)
	_rings[key] = t
	return t


## An ellipse outline of outer radii (rx, ry) whose line is `thick` of the radius wide: one batched textured quad
## instead of the polyline mesh draw_arc builds (same look as draw_arc under a squashed transform).
static func ring(ci: CanvasItem, p: Vector2, rx: float, ry: float, inner: float, col: Color) -> void:
	var h := Vector2(rx, ry) * (float(64) / 63.0)
	ci.draw_texture_rect(ring_tex(inner), Rect2(p - h, h * 2.0), false, col)


## Same look as ci.draw_arc(p, r, 0.0, TAU, pts, col, width): a full circle outline as one batched textured quad
## (draw_arc builds a new polyline mesh on every redraw). Very large circles keep the real arc, the texture would blur.
static func circle_line(ci: CanvasItem, p: Vector2, r: float, col: Color, width: float, pts := 32) -> void:
	var half := width * 0.5
	var outer := r + half
	if outer > 110.0 or r <= half or width <= 0.0:
		ci.draw_arc(p, r, 0.0, TAU, pts, col, width)
		return
	ring(ci, p, outer, outer, (r - half) / outer, col)


## A filled triangle as a quad primitive, so it batches with draw_line.
static func tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c, c]), PackedColorArray([col]), PackedVector2Array())


## First child of the unit layer: every ground shadow in one batch, under all the units, so the
## sprites that follow can batch with each other.
class Shadows extends Node2D:
	var _sig := PackedFloat32Array()   # what the shadows depend on, as last drawn: a standing crowd is not redrawn

	func _process(_delta: float) -> void:
		var kids := get_parent().get_children()
		var n := kids.size() * 4
		var changed := _sig.size() != n
		if changed:
			_sig.resize(n)
		var i := 0
		for u in kids:
			if u != self and u.has_method("draw_shadow"):
				var p: Vector2 = u.position
				var v := 1.0 if u.visible else 0.0
				var f: float = float(u.fog_alpha) * u.modulate.a * v
				var h: float = float(u.tex_h) if u.tex != null else -1.0
				if _sig[i] != p.x or _sig[i + 1] != p.y or _sig[i + 2] != f or _sig[i + 3] != h:
					changed = true
					_sig[i] = p.x
					_sig[i + 1] = p.y
					_sig[i + 2] = f
					_sig[i + 3] = h
			i += 4
		if changed:
			queue_redraw()

	func _draw() -> void:
		for u in get_parent().get_children():
			if u != self and u.visible and u.has_method("draw_shadow"):
				u.draw_shadow(self)
