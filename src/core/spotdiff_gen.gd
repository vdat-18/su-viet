extends RefCounted
## Spot-the-difference generator. Pure: the same Image and seed always give the same result and the
## source is never changed. No autoloads.
## make() -> {"image": Image (modified RGBA8 copy), "spots": [{"x", "y", "r" (pixels), "kind"}]}
## Every spot is a soft-edged circle; nothing outside the circles changes. A change is only kept when
## its brightness differs enough too, so it does not rest on colour alone.

const COUNT := 5
const RADIUS_FRAC := 0.085   # of the shorter side
const GAP_FRAC := 0.6        # clear space between two circles, in radii
const FEATHER := 0.65        # full strength up to this part of the radius
const MIN_LUMA := 0.09       # mean brightness change inside the core
const KINDS: Array[String] = ["hue", "mirror", "copy", "erase"]
const TRIES := 60            # per spot, before the visibility bar is lowered


static func make(src: Image, seed_value: int, n: int = COUNT) -> Dictionary:
	var base: Image = src.duplicate()
	if base.is_compressed():
		base.decompress()
	base.convert(Image.FORMAT_RGBA8)
	var out: Image = base.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := base.get_width()
	var h := base.get_height()
	var r := maxi(4, roundi(mini(w, h) * RADIUS_FRAC))
	var spots: Array = []
	var first := rng.randi_range(0, KINDS.size() - 1)
	for i in n:
		var found := false
		for t in TRIES * 3:
			var c := _free_centre(rng, w, h, r, spots)
			if c.x < 0:
				continue
			# rotate through the kinds so one picture mixes them; move on when one keeps failing
			var kind: String = KINDS[(first + i + t / 12) % KINDS.size()]
			var patch := _patch(base, rng, c, r, kind)
			if _score(base, patch, c, r) >= MIN_LUMA * (1.0 if t < TRIES else 0.6):
				_paste(out, patch, c, r)
				spots.append({"x": c.x, "y": c.y, "r": r, "kind": kind})
				found = true
				break
		if not found:  # very flat picture: a plain tint always shows
			var c := _free_centre(rng, w, h, r, spots)
			for t in 500:
				if c.x >= 0:
					break
				c = _free_centre(rng, w, h, r, spots)
			if c.x < 0:
				break
			_paste(out, _patch(base, rng, c, r, "tint"), c, r)
			spots.append({"x": c.x, "y": c.y, "r": r, "kind": "tint"})
	return {"image": out, "spots": spots}


static func _free_centre(rng: RandomNumberGenerator, w: int, h: int, r: int, spots: Array) -> Vector2i:
	var m := r + 2
	if w <= 2 * m or h <= 2 * m:
		return Vector2i(-1, -1)
	var c := Vector2i(rng.randi_range(m, w - m - 1), rng.randi_range(m, h - m - 1))
	for s: Dictionary in spots:
		if Vector2(c).distance_to(Vector2(s["x"], s["y"])) < r * (2.0 + GAP_FRAC):
			return Vector2i(-1, -1)
	return c


## The new content of the (2r+1) square around c, before feathering.
static func _patch(base: Image, rng: RandomNumberGenerator, c: Vector2i, r: int, kind: String) -> Image:
	var d := 2 * r + 1
	var o := c - Vector2i(r, r)
	var p := base.get_region(Rect2i(o, Vector2i(d, d)))
	match kind:
		"mirror":
			p.flip_x()
		"copy":
			var from := Vector2i(rng.randi_range(0, base.get_width() - d), rng.randi_range(0, base.get_height() - d))
			p = base.get_region(Rect2i(from, Vector2i(d, d)))
		"erase":
			# paint over with what lies right beside it, so the thing seems gone rather than blotted
			var step := d if c.x + r + d < base.get_width() else -d
			p = base.get_region(Rect2i(o + Vector2i(step, 0), Vector2i(d, d))) if o.x + step >= 0 else base.get_region(Rect2i(o + Vector2i(0, d if c.y + r + d < base.get_height() else -d), Vector2i(d, d)))
		"hue":
			var turn := rng.randf_range(0.25, 0.45)
			var lift := 0.17 if base.get_pixelv(c).get_luminance() < 0.5 else -0.17
			for y in d:
				for x in d:
					var col := p.get_pixel(x, y)
					p.set_pixel(x, y, Color.from_hsv(fposmod(col.h + turn, 1.0), col.s,
						clampf(col.v + lift, 0.0, 1.0), col.a))
		"tint":
			var to := Color("23307a") if base.get_pixelv(c).get_luminance() > 0.45 else Color("f6d34a")
			p.fill(to)
	return p


static func _weight(dx: int, dy: int, r: int) -> float:
	var k := sqrt(float(dx * dx + dy * dy)) / r
	return clampf((1.0 - k) / (1.0 - FEATHER), 0.0, 1.0)


static func _score(base: Image, patch: Image, c: Vector2i, r: int) -> float:
	var core := int(r * FEATHER)
	var sum := 0.0
	var n := 0
	for dy in range(-core, core + 1, 2):
		for dx in range(-core, core + 1, 2):
			if dx * dx + dy * dy > core * core:
				continue
			sum += absf(base.get_pixel(c.x + dx, c.y + dy).get_luminance() - patch.get_pixel(r + dx, r + dy).get_luminance())
			n += 1
	return sum / maxi(1, n)


static func _paste(out: Image, patch: Image, c: Vector2i, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var a := _weight(dx, dy, r)
			if a > 0.0:
				var old := out.get_pixel(c.x + dx, c.y + dy)
				out.set_pixel(c.x + dx, c.y + dy, old.lerp(patch.get_pixel(r + dx, r + dy), a))
