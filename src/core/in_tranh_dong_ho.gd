extends RefCounted
## "In tranh Dong Ho" core. Pure and deterministic: no nodes, no Save access, no autoload.
## A print is made of layers: the black outline block ("key") first, then the colour blocks of the design.
## Per layer the player inks the block (coverage / evenness) and presses it on a swinging registration guide.
##   const ITD := preload("res://src/core/in_tranh_dong_ho.gd")
##   ITD.ink_score(cover, overlap), ITD.reg_score(offset_len), ITD.layer_quality(ink, reg), ITD.stars(quality)
##   ITD.design_for_date(n, y, m, d)  -> index, rotates one design per day
##   ITD.render_image(design, layer_results, 3.0) -> Image (for export), ITD.hatch_segments / hatch_dots (accessibility)
## Data: src/data/in_tranh_dong_ho.json. The designs are the game's own original silhouettes inspired by the genre.
## Draft, needs teacher / craftsperson review: docs/research/in_tranh_dong_ho.md.

const DATA_PATH := "res://src/data/in_tranh_dong_ho.json"
const W := 100.0                ## design space (units)
const H := 130.0
const INK_COLS := 8
const INK_ROWS := 6
const TOL := 1.2                ## offset (units) that still counts as perfect registration
const MAX_OFF := 14.0           ## offset (units) at which registration is 0
const AMP := 20.0               ## swing amplitude (units)
const STAR_AT: Array[float] = [0.35, 0.65, 0.85]   ## quality needed for 1, 2, 3 stars
const RANK_AT: Array[float] = [0.0, 0.2, 0.5, 0.8] ## share of all stars for each rank (hoc viec, tho phu, tho in, tho ca)
const MIN_COVER := 0.6          ## share of the block that must be wiped before it may be pressed
const OUTLINE := 1.4            ## key-block line width (units)
const LABELS: Array[String] = ["true", "tradition", "disputed"]
const CONFS: Array[String] = ["high", "medium", "low"]

static var _data: Dictionary = {}


static func _load() -> void:
	if not _data.is_empty():
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if p is Dictionary:
		_data = p


static func data() -> Dictionary:
	_load()
	return _data


static func designs() -> Array:
	_load()
	return _data.get("designs", [])


static func ids() -> Array:
	var out: Array = []
	for d in designs():
		out.append(str(d["id"]))
	return out


static func design(id: String) -> Dictionary:
	for d in designs():
		if str(d["id"]) == id:
			return d
	return {}


static func layer_def(id: String) -> Dictionary:
	_load()
	return (_data.get("layers", {}) as Dictionary).get(id, {})


static func layer_color(id: String) -> Color:
	return Color(str(layer_def(id).get("color", "888888")))


static func hatch_of(id: String) -> String:
	return str(layer_def(id).get("hatch", "solid"))


# ---- layer order -------------------------------------------------------------------------------------

## Printing order: the black outline block first, then the colour blocks in the order of the design.
static func layer_order(d: Dictionary) -> Array:
	var out: Array = ["key"]
	out.append_array(d.get("order", []))
	return out


## The next layer to print given the layers already printed ("" when the print is complete).
static func next_layer(d: Dictionary, done: Array) -> String:
	var ord := layer_order(d)
	return "" if done.size() >= ord.size() else str(ord[done.size()])


static func is_valid_pick(d: Dictionary, done: Array, pick: String) -> bool:
	return pick != "" and pick == next_layer(d, done)


# ---- ink coverage ------------------------------------------------------------------------------------

static func new_ink() -> PackedInt32Array:
	var a := PackedInt32Array()
	a.resize(INK_COLS * INK_ROWS)
	return a


## Cell under a point of the ink pad (point and size in the same unit), -1 outside.
static func ink_cell(p: Vector2, size: Vector2) -> int:
	if size.x <= 0.0 or size.y <= 0.0 or p.x < 0.0 or p.y < 0.0 or p.x >= size.x or p.y >= size.y:
		return -1
	return int(p.y / size.y * INK_ROWS) * INK_COLS + int(p.x / size.x * INK_COLS)


## Cells crossed by a pointer move from a to b (excluding the cell of a), in order, no repeats (fast drags skip no cell).
static func ink_cells_between(a: Vector2, b: Vector2, size: Vector2) -> Array:
	var out: Array = []
	if size.x <= 0.0 or size.y <= 0.0:
		return out
	var step := minf(size.x / float(INK_COLS), size.y / float(INK_ROWS)) * 0.4
	var n := maxi(int(ceilf(a.distance_to(b) / step)), 1)
	var last := ink_cell(a, size)
	for i in range(1, n + 1):
		var c := ink_cell(a.lerp(b, float(i) / float(n)), size)
		if c >= 0 and c != last:
			out.append(c)
		last = c
	return out


## Share of cells wiped at least once, 0..1.
static func ink_cover(hits: PackedInt32Array) -> float:
	if hits.is_empty():
		return 0.0
	var n := 0
	for h in hits:
		if h > 0:
			n += 1
	return float(n) / float(hits.size())


## Share of wipes that were repeat passes over a cell, 0..1 (uneven, over-inked).
static func ink_overlap(hits: PackedInt32Array) -> float:
	var tot := 0
	var extra := 0
	for h in hits:
		tot += h
		extra += maxi(h - 1, 0)
	return 0.0 if tot == 0 else float(extra) / float(tot)


## Ink score 0..1: grows with coverage, never grows with overlap (at most 25% off).
static func ink_score(cover: float, overlap: float) -> float:
	return clampf(cover, 0.0, 1.0) * (1.0 - 0.25 * clampf(overlap, 0.0, 1.0))


# ---- registration ------------------------------------------------------------------------------------

## Registration score 0..1 for an offset length in units: 1 inside the tolerance, falling linearly to 0 at MAX_OFF.
static func reg_score(offset_len: float) -> float:
	var l := absf(offset_len)
	if l <= TOL:
		return 1.0
	return clampf(1.0 - (l - TOL) / (MAX_OFF - TOL), 0.0, 1.0)


## Swing period in seconds: faster for later layers; `slow` (accessibility) makes it 1.8 times slower.
static func swing_period(layer_idx: int, slow: bool = false) -> float:
	var p := maxf(1.6, 2.8 - 0.3 * float(layer_idx))
	return p * (1.8 if slow else 1.0)


## Guide offset (units) at time t: a pendulum along a slightly tilted arc, so one moment is perfectly aligned.
static func swing_offset(t: float, layer_idx: int, slow: bool = false) -> Vector2:
	var x := AMP * sin(TAU * t / swing_period(layer_idx, slow))
	return Vector2(x, x * 0.35)


# ---- quality, stars, ranks ---------------------------------------------------------------------------

## Registration of layer i: colour blocks are scored against where the outline block landed (key offset), the key block
## against the fixed marks. layers: [{"id","off": Vector2}] in printing order.
static func layer_reg(layers: Array, i: int) -> float:
	var base := Vector2.ZERO
	if i > 0 and not layers.is_empty() and str(layers[0]["id"]) == "key":
		base = layers[0]["off"]
	return reg_score((Vector2(layers[i]["off"]) - base).length())


static func layer_quality(ink: float, reg: float) -> float:
	return clampf(ink, 0.0, 1.0) * 0.5 + clampf(reg, 0.0, 1.0) * 0.5


## layers: Array of {"ink": 0..1, "reg": 0..1}. Mean layer quality, 0..1.
static func print_quality(layers: Array) -> float:
	if layers.is_empty():
		return 0.0
	var s := 0.0
	for l in layers:
		s += layer_quality(float(l.get("ink", 0.0)), float(l.get("reg", 0.0)))
	return s / float(layers.size())


static func stars(q: float) -> int:
	var n := 0
	for t in STAR_AT:
		if q >= t:
			n += 1
	return n


## Rank index 0..3 from the total stars earned over `max_stars` possible.
static func rank_for(total_stars: int, max_stars: int) -> int:
	if max_stars <= 0:
		return 0
	var share := float(total_stars) / float(max_stars)
	var r := 0
	for i in RANK_AT.size():
		if share >= RANK_AT[i]:
			r = i
	return r


static func total_stars(star_map: Dictionary) -> int:
	var s := 0
	for id in ids():
		s += clampi(int(star_map.get(id, 0)), 0, 3)
	return s


static func max_stars() -> int:
	return designs().size() * 3


# ---- daily commission --------------------------------------------------------------------------------

## Days since 1970-01-01 (proleptic Gregorian civil date).
static func day_number(y: int, m: int, d: int) -> int:
	var yy := y - (1 if m <= 2 else 0)
	var era := (yy if yy >= 0 else yy - 399) / 400
	var yoe := yy - era * 400
	var doy := (153 * (m + (-3 if m > 2 else 9)) + 2) / 5 + d - 1
	var doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468


## Index of the design commissioned on a date: one per day, rotating through all designs.
static func design_for_date(n: int, y: int, m: int, d: int) -> int:
	if n <= 0:
		return 0
	return posmod(day_number(y, m, d) + 3, n)


# ---- gallery -----------------------------------------------------------------------------------------

const GALLERY_MAX := 12


## layers: Array of {"id", "dx", "dy", "cov"} (offset in units x10 as ints keeps the save small).
static func make_record(design_id: String, layers: Array, quality: float, y: int, m: int, d: int) -> Dictionary:
	var ls: Array = []
	for l in layers:
		ls.append({"id": str(l["id"]), "dx": int(round(float(l["off"].x) * 10.0)), "dy": int(round(float(l["off"].y) * 10.0)), "cov": int(round(float(l["cov"]) * 100.0))})
	return {"design": design_id, "q": int(round(quality * 100.0)), "stars": stars(quality), "date": "%04d-%02d-%02d" % [y, m, d], "layers": ls}


static func add_to_gallery(list: Array, rec: Dictionary) -> Array:
	var out := list.duplicate()
	out.append(rec)
	while out.size() > GALLERY_MAX:
		out.pop_front()
	return out


## Layer results ({"id","off": Vector2,"cov"}) back from a saved record.
static func record_layers(rec: Dictionary) -> Array:
	var out: Array = []
	for l in rec.get("layers", []):
		out.append({"id": str(l.get("id", "")), "off": Vector2(float(l.get("dx", 0)) / 10.0, float(l.get("dy", 0)) / 10.0), "cov": float(l.get("cov", 100)) / 100.0})
	return out


# ---- culture card ------------------------------------------------------------------------------------

## A card is valid with text, a known label, a known confidence and at least one source.
static func card_ok(d: Dictionary) -> bool:
	var c: Variant = d.get("card", null)
	if not (c is Dictionary):
		return false
	var cd: Dictionary = c
	return cd.get("text") is Dictionary and str((cd["text"] as Dictionary).get("vi", "")) != "" and str((cd["text"] as Dictionary).get("en", "")) != "" \
		and LABELS.has(str(cd.get("label", ""))) and CONFS.has(str(cd.get("confidence", ""))) \
		and cd.get("source") is Array and not (cd["source"] as Array).is_empty()


# ---- geometry ----------------------------------------------------------------------------------------

## Outline polygon of a part in design units.
static func part_points(part: Dictionary) -> PackedVector2Array:
	var g: Dictionary = part["g"]
	var pts := PackedVector2Array()
	if g.has("e"):
		var e: Array = g["e"]
		var rot := deg_to_rad(float(e[4]))
		var n := 24
		for i in n:
			var a := TAU * float(i) / float(n)
			var v := Vector2(cos(a) * float(e[2]), sin(a) * float(e[3])).rotated(rot)
			pts.append(Vector2(float(e[0]), float(e[1])) + v)
	elif g.has("r"):
		var r: Array = g["r"]
		var x := float(r[0])
		var y := float(r[1])
		var w := float(r[2])
		var h := float(r[3])
		pts = PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	else:
		var p: Array = g.get("p", [])
		for i in range(0, p.size() - 1, 2):
			pts.append(Vector2(float(p[i]), float(p[i + 1])))
	return pts


## Polygons of a layer: filled shapes and (key layer only) outline loops. Returns {"fills": [polys], "lines": [closed polys]}.
static func layer_shapes(d: Dictionary, layer: String) -> Dictionary:
	var fills: Array = []
	var lines: Array = []
	for part in d.get("parts", []):
		var pts := part_points(part)
		if layer == "key":
			if str(part["c"]) == "key":
				fills.append(pts)
			elif not bool(part.get("nl", false)):
				lines.append(pts)
		elif str(part["c"]) == layer:
			fills.append(pts)
	return {"fills": fills, "lines": lines}


static func in_poly(p: Vector2, poly: PackedVector2Array) -> bool:
	var inside := false
	var n := poly.size()
	var j := n - 1
	for i in n:
		var a := poly[i]
		var b := poly[j]
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
		j = i
	return inside


## Hatch line segments (pairs of points) clipped to a polygon: "horiz", "diag" or "cross" ("solid" and "dots" give none).
static func hatch_segments(poly: PackedVector2Array, pattern: String, spacing: float = 3.6) -> PackedVector2Array:
	var out := PackedVector2Array()
	if poly.size() < 3:
		return out
	if pattern == "horiz" or pattern == "cross":
		_scan(poly, out, spacing, false)
	if pattern == "diag" or pattern == "cross":
		_scan(poly, out, spacing * 1.4, true)
	return out


## Scan lines through a polygon. diag=false: y = const. diag=true: x + y = const (coordinates u = x + y, t = x - y).
static func _scan(poly: PackedVector2Array, out: PackedVector2Array, spacing: float, diag: bool) -> void:
	var q := PackedVector2Array()
	for p in poly:
		q.append(Vector2(p.x - p.y, p.x + p.y) if diag else p)   # q.x = along the line, q.y = which line
	var lo := INF
	var hi := -INF
	for p in q:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var y := ceilf(lo / spacing) * spacing
	while y <= hi:
		var xs: Array = []
		var n := q.size()
		for i in n:
			var a := q[i]
			var b := q[(i + 1) % n]
			if (a.y > y) != (b.y > y):
				xs.append(a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			var s := Vector2(float(xs[k]), y)
			var e := Vector2(float(xs[k + 1]), y)
			if diag:
				out.append(Vector2((s.y + s.x) * 0.5, (s.y - s.x) * 0.5))
				out.append(Vector2((e.y + e.x) * 0.5, (e.y - e.x) * 0.5))
			else:
				out.append(s)
				out.append(e)
		y += spacing


## Dot hatch: grid points inside the polygon.
static func hatch_dots(poly: PackedVector2Array, spacing: float = 4.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	if poly.size() < 3:
		return out
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var y := ceilf(lo.y / spacing) * spacing
	var row := 0
	while y <= hi.y:
		var x := ceilf(lo.x / spacing) * spacing + (spacing * 0.5 if row % 2 == 1 else 0.0)
		while x <= hi.x:
			if in_poly(Vector2(x, y), poly):
				out.append(Vector2(x, y))
			x += spacing
		y += spacing
		row += 1
	return out


## Pixel test of a hatch pattern (used by the exported image).
static func hatch_hit(pattern: String, x: int, y: int) -> bool:
	match pattern:
		"horiz": return y % 9 < 3
		"diag": return (x + y) % 12 < 3
		"cross": return y % 9 < 3 or (x + y) % 12 < 3
		"dots": return x % 9 < 3 and y % 9 < 3
	return false


# ---- export image ------------------------------------------------------------------------------------

## The key block is printed first but its dark lines and details must stay readable: draw it on top.
static func draw_order(layers: Array) -> Array:
	var out: Array = []
	var key: Array = []
	for l in layers:
		if str(l["id"]) == "key":
			key.append(l)
		else:
			out.append(l)
	out.append_array(key)
	return out


static func _blend(img: Image, x: int, y: int, c: Color, a: float) -> void:
	var o := img.get_pixel(x, y)
	img.set_pixel(x, y, o.lerp(c, a))


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 <= 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Renders a finished (or partial) print. layers: Array of {"id","off": Vector2,"cov": 0..1} in printing order.
## Layers differ by hatch pattern as well as colour. Size (W * scale) x (H * scale).
static func render_image(d: Dictionary, layers: Array, scale: float = 3.0) -> Image:
	var iw := int(W * scale)
	var ih := int(H * scale)
	var img := Image.create(iw, ih, false, Image.FORMAT_RGB8)
	img.fill(Color("f4e6c8"))
	for l in draw_order(layers):
		var id := str(l["id"])
		var col := layer_color(id)
		var hatch := hatch_of(id)
		var alpha := lerpf(0.5, 1.0, clampf(float(l.get("cov", 1.0)), 0.0, 1.0))
		var off: Vector2 = l.get("off", Vector2.ZERO)
		var sh := layer_shapes(d, id)
		for poly: PackedVector2Array in sh["fills"]:
			var pp := PackedVector2Array()
			for p in poly:
				pp.append((p + off) * scale)
			_fill_poly(img, pp, col, alpha, hatch)
		for poly: PackedVector2Array in sh["lines"]:
			var pp := PackedVector2Array()
			for p in poly:
				pp.append((p + off) * scale)
			_stroke_poly(img, pp, col, alpha, OUTLINE * scale)
	return img


static func _fill_poly(img: Image, pp: PackedVector2Array, col: Color, alpha: float, hatch: String) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pp:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var x0 := maxi(int(lo.x), 0)
	var x1 := mini(int(hi.x) + 1, img.get_width() - 1)
	var y0 := maxi(int(lo.y), 0)
	var y1 := mini(int(hi.y) + 1, img.get_height() - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if in_poly(Vector2(x + 0.5, y + 0.5), pp):
				var c := col
				if hatch != "solid" and hatch_hit(hatch, x, y):
					c = col.darkened(0.45)
				_blend(img, x, y, c, alpha)


static func _stroke_poly(img: Image, pp: PackedVector2Array, col: Color, alpha: float, width: float) -> void:
	var n := pp.size()
	for i in n:
		var a := pp[i]
		var b := pp[(i + 1) % n]
		var x0 := maxi(int(minf(a.x, b.x) - width), 0)
		var x1 := mini(int(maxf(a.x, b.x) + width), img.get_width() - 1)
		var y0 := maxi(int(minf(a.y, b.y) - width), 0)
		var y1 := mini(int(maxf(a.y, b.y) + width), img.get_height() - 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if _seg_dist(Vector2(x + 0.5, y + 0.5), a, b) <= width * 0.5:
					_blend(img, x, y, col, alpha)
