extends RefCounted
## Cheaper battle drawing for phones and the web. draw_circle / draw_colored_polygon build a new
## polygon (its own draw call) every time an item redraws; a shared dot texture and quad
## primitives are plain batched quads.

const SIZE := 32
static var low := false        # the low-effects setting; run.gd keeps it up to date (this file must not need the autoloads)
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


## A primitive like everything below, so discs batch with the lines and rects around them.
static func oval(ci: CanvasItem, p: Vector2, rx: float, ry: float, col: Color) -> void:
	oval_q(ci, p, rx, ry, col)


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


static var _um := PackedVector2Array([_MID, _MID, _MID, _MID])


## One colour all over: the common case, with less to write.
static func _flat(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	_qp[0] = a
	_qp[1] = b
	_qp[2] = c
	_qp[3] = d
	_qc[0] = col
	ci.draw_primitive(_qp, _qc, _um, _dot if _dot != null else dot())


## Same look as ci.draw_line(a, b, col, width) (butt ends, no antialiasing).
static func line_q(ci: CanvasItem, a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var n := (b - a).orthogonal().normalized() * (width * 0.5)
	_flat(ci, a + n, b + n, b - n, a - n, col)


## Same look as a filled ci.draw_rect(r, col).
static func rect_q(ci: CanvasItem, r: Rect2, col: Color) -> void:
	_flat(ci, r.position, r.position + Vector2(r.size.x, 0), r.position + r.size, r.position + Vector2(0, r.size.y), col)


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
	_flat(ci, a, b, c, c, col)


## A convex four-point polygon (the order goes round its outline).
static func poly_q(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() == 4:
		_flat(ci, pts[0], pts[1], pts[2], pts[3], col)
	else:
		ci.draw_colored_polygon(pts, col)


# ---- the same shapes with the argument order of the CanvasItem calls they replace, for rule and overlay code:
# line = draw_line, rect = draw_rect, poly = draw_colored_polygon, pline = draw_polyline, arc = draw_arc.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width := 1.0) -> void:
	line_q(ci, a, b, width, col)


static func rect(ci: CanvasItem, r: Rect2, col: Color, filled := true, width := 1.0) -> void:
	if filled:
		rect_q(ci, r, col)
		return
	var h := Vector2(width, width) * 0.5   # four strips that do not overlap: a see-through frame has even corners
	var o := Rect2(r.position - h, r.size + h * 2.0)
	var tall := maxf(0.0, o.size.y - width * 2.0)
	rect_q(ci, Rect2(o.position, Vector2(o.size.x, width)), col)
	rect_q(ci, Rect2(o.position.x, o.end.y - width, o.size.x, width), col)
	rect_q(ci, Rect2(o.position.x, o.position.y + width, width, tall), col)
	rect_q(ci, Rect2(o.end.x - width, o.position.y + width, width, tall), col)


## A filled CONVEX polygon (a fan of quads). For a waving cloth use strip().
static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var n := pts.size()
	var i := 1
	while i < n - 1:
		_flat(ci, pts[0], pts[i], pts[i + 1], pts[mini(i + 2, n - 1)], col)
		i += 2


## A filled band: the first half of `pts` runs along one long side, the second half comes back along the other
## (the way a waving flag is built).
static func strip(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var n := pts.size() / 2
	for i in n - 1:
		_flat(ci, pts[i], pts[i + 1], pts[n * 2 - 2 - i], pts[n * 2 - 1 - i], col)


## A line through `pts` with mitred corners; closed when the last point repeats the first. Neighbouring pieces share
## their edge, so a see-through line has no darker joints.
static func pline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width := 1.0) -> void:
	var n := pts.size()
	if n < 2:
		return
	var half := width * 0.5
	var closed := n > 2 and pts[0].is_equal_approx(pts[n - 1])
	var before := (pts[n - 1] - pts[n - 2]).orthogonal().normalized() if closed else Vector2.ZERO
	var after := (pts[1] - pts[0]).orthogonal().normalized()
	var off := _miter(before, after, half)
	for i in range(1, n):
		before = after
		if i < n - 1:
			after = (pts[i + 1] - pts[i]).orthogonal().normalized()
		else:
			after = (pts[1] - pts[0]).orthogonal().normalized() if closed else Vector2.ZERO
		var next := _miter(before, after, half)
		_flat(ci, pts[i - 1] + off, pts[i] + next, pts[i] - next, pts[i - 1] - off, col)
		off = next


static func _miter(a: Vector2, b: Vector2, half: float) -> Vector2:
	if a == Vector2.ZERO or b == Vector2.ZERO:
		return (a + b) * half
	var m := a + b
	var l := m.length_squared()
	return m * (2.0 * half / l) if l > 0.6 else m.normalized() * half * 2.5   # a very sharp corner is cut short


## Same look as ci.draw_arc(). Whole circles are cheaper with circle_line().
static func arc(ci: CanvasItem, p: Vector2, r: float, a0: float, a1: float, pts: int, col: Color, width := 1.0) -> void:
	if width <= 0.0 or a0 == a1:
		return
	var n := maxi(1, pts - 1)
	var u := Vector2.from_angle(a0)
	for i in n:
		var v := Vector2.from_angle(lerpf(a0, a1, float(i + 1) / n))
		_band(ci, p, u, v, r, width, col)
		u = v


static func dashed(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float, dash: float) -> void:
	var l := a.distance_to(b)
	if l < 1.0:
		return
	var d := (b - a) / l
	var at := 0.0
	while at < l:
		line_q(ci, a + d * at, a + d * minf(at + dash, l), width, col)
		at += dash * 2.0


## A see-through ground shade from `c0` on one side to `c1` on the other (left to right, or top to bottom).
static func shade(ci: CanvasItem, r: Rect2, c0: Color, c1: Color, down := false) -> void:
	var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	ci.draw_primitive(q, PackedColorArray([c0, c0, c1, c1] if down else [c0, c1, c1, c0]), PackedVector2Array())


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
	img.fill(Color(1, 1, 1, 0))
	# only the pixels of the line, a quarter at a time: a warning may need a new ring in the middle of a fight
	for y in int(half):
		var dy := y + 0.5
		if dy >= ro + 0.5:
			break
		var x0 := maxi(0, int(sqrt(maxf(0.0, (ri - 0.5) * (ri - 0.5) - dy * dy)) - 0.5))
		var x1 := mini(int(half) - 1, int(sqrt((ro + 0.5) * (ro + 0.5) - dy * dy)))
		for x in range(x0, x1 + 1):
			var d := Vector2(x + 0.5, dy).length()
			var c := Color(1, 1, 1, clampf(minf(ro + 0.5 - d, d - ri + 0.5), 0.0, 1.0))
			var r := int(half) + x
			var l := int(half) - 1 - x
			var b := int(half) + y
			var u := int(half) - 1 - y
			img.set_pixel(r, b, c)
			img.set_pixel(l, b, c)
			img.set_pixel(r, u, c)
			img.set_pixel(l, u, c)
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


## A filled triangle without a texture: it batches with draw_line, not with the *_q shapes.
static func tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c, c]), PackedColorArray([col]), PackedVector2Array())


# ---- battle marks (docs/ui/09-cam-giac-don-danh.md, I and J). Teeth = it hurts; double ring = hit it now. The shapes
# tell them apart without colour. `tone.a` fades the whole mark (fog); `k` 0..1 = how far the wind-up is; `locked` = the
# last moment, when it no longer follows. Steady on purpose: nothing here blinks.
const INK := Color("3b2416")          # UI.INK / UI.PAPER_LIGHT; ui.gd needs the autoloads, this file must not
const PAPER_LIGHT := Color("fbf3dd")
const TEETH := 8
const DASHES := 12


## How bright a figure is drawn while its hit `flash` (1 -> 0) runs: two hard steps, one softer step when `calm`.
static func flash_light(flash: float, calm: bool) -> float:
	if calm:
		return 1.35 if flash > 0.6 else 1.0
	return 1.9 if flash > 0.75 else (1.35 if flash > 0.5 else 1.0)


static func lozenge_q(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	_flat(ci, p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), col)


## A line with an ink edge of 1.5 on each side.
static func inked_line(ci: CanvasItem, a: Vector2, b: Vector2, width: float, tone: Color) -> void:
	line_q(ci, a, b, width + 3.0, Color(INK, 0.8 * tone.a))
	line_q(ci, a, b, width, tone)


## A circle outline with an ink edge: neutral, neither danger nor opening.
static func inked_ring(ci: CanvasItem, p: Vector2, r: float, tone: Color, width := 4.0) -> void:
	circle_line(ci, p, r, Color(INK, 0.8 * tone.a), width + 3.0, 48)
	circle_line(ci, p, r, tone, width, 48)


static func _tooth(ci: CanvasItem, p: Vector2, ang: float, r: float, s: float, tone: Color) -> void:
	var n := Vector2.from_angle(ang)
	var side := n.orthogonal()
	var base := p + n * r
	tri_q(ci, base + side * 11.0 * s, base - side * 11.0 * s, base - n * 19.0 * s, Color(INK, 0.8 * tone.a))
	tri_q(ci, base + side * 8.0 * s, base - side * 8.0 * s, base - n * 14.0 * s, tone)


## Danger circle: everything inside `r` is hit when the inner fill reaches the rim.
static func warn_ring(ci: CanvasItem, p: Vector2, r: float, k: float, tone: Color, locked := false) -> void:
	disc(ci, p, r, Color(tone, 0.22 * tone.a))
	if k > 0.0:
		disc(ci, p, r * minf(k, 1.0), Color(tone, 0.34 * tone.a))
	circle_line(ci, p, r, Color(INK, 0.8 * tone.a), 8.0 if locked else 6.0, 64)
	var s := clampf(r / 60.0, 0.6, 1.0)
	for i in TEETH:
		_tooth(ci, p, TAU * (i + 0.5) / TEETH, r - 1.0, s, tone)
	circle_line(ci, p, r, tone, 5.0 if locked else 3.0, 64)
	if locked:
		circle_line(ci, p, r, Color(PAPER_LIGHT, tone.a), 2.0, 64)


## The same warning as an open arc from angle a0 to a1 (shots flying outwards, with a safe gap): a filling band.
static func warn_arc(ci: CanvasItem, p: Vector2, r: float, a0: float, a1: float, k: float, tone: Color, locked := false) -> void:
	var n := clampi(ceili((a1 - a0) / 0.18), 4, 32)
	var step := (a1 - a0) / n
	var inner := r - 40.0
	var mid := lerpf(inner, r, clampf(k, 0.0, 1.0))
	for layer in 4:
		if layer == 3 and not locked:
			break
		for i in n:
			var u := Vector2.from_angle(a0 + step * i)
			var v := Vector2.from_angle(a0 + step * (i + 1))
			match layer:
				0:
					_flat(ci, p + u * inner, p + u * r, p + v * r, p + v * inner, Color(tone, 0.22 * tone.a))
					_flat(ci, p + u * inner, p + u * mid, p + v * mid, p + v * inner, Color(tone, 0.34 * tone.a))
				1:
					_band(ci, p, u, v, r, 8.0 if locked else 6.0, Color(INK, 0.8 * tone.a))
				2:
					_band(ci, p, u, v, r, 5.0 if locked else 3.0, tone)
				3:
					_band(ci, p, u, v, r, 2.0, Color(PAPER_LIGHT, tone.a))
	for i in TEETH:
		_tooth(ci, p, a0 + (a1 - a0) * (i + 0.5) / TEETH, r - 3.0, 1.0, tone)


## One step of a thick arc; neighbours share their corners, so a see-through colour shows no seams.
static func _band(ci: CanvasItem, p: Vector2, u: Vector2, v: Vector2, r: float, width: float, col: Color) -> void:
	var lo := r - width * 0.5
	var hi := r + width * 0.5
	_flat(ci, p + u * lo, p + u * hi, p + v * hi, p + v * lo, col)


## Danger lane: a charge or a volley along `dir`. Three chevrons at the far end show which way it comes.
static func warn_lane(ci: CanvasItem, from: Vector2, dir: Vector2, length: float, width: float, k: float, tone: Color, locked := false) -> void:
	if length < 1.0 or dir == Vector2.ZERO:
		return
	var to := from + dir * length
	var side := dir.orthogonal() * (width * 0.5)
	var ink := Color(INK, 0.8 * tone.a)
	line_q(ci, from, to, width, Color(tone, 0.22 * tone.a))
	if k > 0.0:
		line_q(ci, from, from + dir * length * minf(k, 1.0), width, Color(tone, 0.34 * tone.a))
	var edge := 5.0 if locked else 3.0
	for s: float in [1.0, -1.0]:
		line_q(ci, from + side * s, to + side * s, edge + 3.0, ink)
	line_q(ci, to + side, to - side, edge + 3.0, ink)
	for s: float in [1.0, -1.0]:
		line_q(ci, from + side * s, to + side * s, edge, tone)
		if locked:
			line_q(ci, from + side * s, to + side * s, 2.0, Color(PAPER_LIGHT, tone.a))
	line_q(ci, to + side, to - side, edge, tone)
	if locked:
		line_q(ci, to + side, to - side, 2.0, Color(PAPER_LIGHT, tone.a))
	var h := clampf(width * 0.3, 7.0, 24.0)   # half height of a chevron
	var gap := h + 9.0
	for i in 3:
		var tip := to - dir * (13.0 + gap * i)
		if (tip - from).dot(dir) < h:
			break   # a short lane keeps the ones that fit
		for w: float in [7.0, 4.0]:
			for s: float in [1.0, -1.0]:
				line_q(ci, tip + dir * w * 0.3, tip - dir * h * 0.8 + side.normalized() * h * s, w, ink if w > 5.0 else tone)


## An archer's aim: dashed while it follows its goal, solid with an arrowhead once `locked`.
static func aim_line(ci: CanvasItem, a: Vector2, b: Vector2, tone: Color, locked := false) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var dir := (b - a) / length
	if locked:
		var n := dir.orthogonal()
		var neck := b - dir * minf(14.0, length)
		inked_line(ci, a, neck, 4.0, tone)
		tri_q(ci, b + dir * 4.0, neck - dir * 2.0 + n * 11.0, neck - dir * 2.0 - n * 11.0, Color(INK, 0.8 * tone.a))
		tri_q(ci, b, neck + n * 7.0, neck - n * 7.0, tone)
		return
	var count := clampi(int(length / 30.0), 1, DASHES)
	var step := length / count
	for i in count:
		var from := a + dir * step * (i + 0.4)
		var to := a + dir * step * (i + 1)
		line_q(ci, from - dir * 1.5, to + dir * 1.5, 7.0, Color(INK, 0.8 * tone.a))
		line_q(ci, from, to, 4.0, tone)


## Opening, "strike now": a double ring without teeth, at `r` and 8 further out.
static func good_ring(ci: CanvasItem, p: Vector2, r: float, tone: Color) -> void:
	circle_line(ci, p, r + 4.0, Color(INK, 0.8 * tone.a), 15.0, 48)
	circle_line(ci, p, r, tone, 4.0, 48)
	circle_line(ci, p, r + 8.0, tone, 4.0, 48)


## First child of the unit layer: every ground shadow in one batch, under all the units, so the
## sprites that follow can batch with each other. Off under low effects.
class Shadows extends Node2D:
	var _sig := PackedFloat32Array()   # what the shadows depend on, as last drawn: a standing crowd is not redrawn
	static var off := false            # run.gd: true under low effects
	var _off := false

	func _process(_delta: float) -> void:
		if off != _off:
			_off = off
			queue_redraw()
		if _off:
			return
		var kids := get_parent().get_children()
		var n := kids.size() * 4
		var changed := _sig.size() != n
		if changed:
			_sig.resize(n)
		var i := 0
		for u in kids:
			if u != self and u is Node2D and "fog_alpha" in u:
				var p: Vector2 = u.position
				var f: float = float(u.fog_alpha) * u.modulate.a if u.visible else 0.0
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
		if _off:
			return
		for u in get_parent().get_children():
			if u != self and u.visible and u.has_method("draw_shadow"):
				u.draw_shadow(self)
