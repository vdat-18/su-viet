extends RefCounted
const DrawKit := preload("res://src/game/draw_kit.gd")
## Cosmetic hero options (decoration only, no gameplay effect). Static only: preload this file.
## Save key "cosmetic": {"band": id, "sash": id, "banner": id, "style": id, "owned": [ids]}.
## Ids are unique across slots. The first option of every slot is the default (draws nothing extra).
## These are decorations, not historical sources.

const STRINGS := "res://src/data/ui/wardrobe.json"
const SLOTS: Array = ["band", "sash", "banner", "style"]
const INK := Color(0.16, 0.09, 0.05)
const STRAW := Color("d8b866")

## id, color, glyph (a shape, so colour is never the only cue), cost (merit; 0 = free),
## need: optional free unlock {"badge": id} or {"done": n episodes}.
const OPTIONS := {
	"band": [
		{"id": "band_red", "color": "d8402a", "glyph": "circle", "cost": 0},
		{"id": "band_blue", "color": "2f5f9e", "glyph": "square", "cost": 20},
		{"id": "band_green", "color": "3f7a45", "glyph": "triangle", "cost": 20},
		{"id": "band_yellow", "color": "e6b422", "glyph": "diamond", "cost": 30},
		{"id": "band_white", "color": "f2eee0", "glyph": "plus", "cost": 30, "need": {"done": 3}},
		{"id": "band_purple", "color": "7a4a9a", "glyph": "star", "cost": 60, "need": {"badge": "quiz10"}},
	],
	"sash": [
		{"id": "sash_gold", "color": "e6b422", "glyph": "circle", "cost": 0},
		{"id": "sash_red", "color": "c23a28", "glyph": "square", "cost": 20},
		{"id": "sash_blue", "color": "2f5f9e", "glyph": "triangle", "cost": 20},
		{"id": "sash_green", "color": "3f7a45", "glyph": "diamond", "cost": 30},
		{"id": "sash_black", "color": "2a2622", "glyph": "plus", "cost": 30, "need": {"badge": "first_win"}},
		{"id": "sash_white", "color": "f2eee0", "glyph": "star", "cost": 60, "need": {"badge": "cards25"}},
	],
	"banner": [
		{"id": "banner_none", "color": "00000000", "glyph": "none", "cost": 0},
		{"id": "banner_ribbon", "color": "c23a28", "glyph": "ribbon", "cost": 25},
		{"id": "banner_pennant", "color": "2f5f9e", "glyph": "pennant", "cost": 25},
		{"id": "banner_flag", "color": "3f7a45", "glyph": "flag", "cost": 40},
		{"id": "banner_swallow", "color": "e6b422", "glyph": "swallow", "cost": 60, "need": {"done": 5}},
	],
	"style": [
		{"id": "style_plain", "color": "00000000", "glyph": "none", "cost": 0},
		{"id": "style_wrap", "color": "00000000", "glyph": "wrap", "cost": 25},
		{"id": "style_tail", "color": "00000000", "glyph": "tail", "cost": 40},
		{"id": "style_non", "color": "00000000", "glyph": "non", "cost": 50, "need": {"badge": "full_episode"}},
	],
}


static func ensure_strings() -> void:
	if Loc.t("wardrobe_title") != "wardrobe_title":
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


static func options(slot: String) -> Array:
	return OPTIONS.get(slot, [])


static func find(slot: String, id: String) -> Dictionary:
	for o in options(slot):
		if o["id"] == id:
			return o
	return options(slot)[0]


static func _data() -> Dictionary:
	var d: Variant = Save.get_v("cosmetic", {})
	return d if d is Dictionary else {}


## Chosen option for a slot (the default when nothing valid is saved).
static func chosen(slot: String) -> Dictionary:
	return find(slot, str(_data().get(slot, "")))


static func is_default(slot: String, o: Dictionary) -> bool:
	return o["id"] == options(slot)[0]["id"]


static func owned_list() -> Array:
	var o: Variant = _data().get("owned", [])
	return o if o is Array else []


## Free unlock by progress (badge / episodes done). Read-only on Badges and Save.
static func condition_met(o: Dictionary, earned_badges: Array) -> bool:
	var need: Dictionary = o.get("need", {})
	if need.has("badge"):
		return earned_badges.has(need["badge"])
	if need.has("done"):
		return (Save.get_v("done", {}) as Dictionary).size() >= int(need["done"])
	return false


static func earned_badge_ids() -> Array:
	var Badges := load("res://src/core/badges.gd")
	var out: Array = []
	for b in Badges.all():
		if b["earned"]:
			out.append(b["id"])
	return out


static func is_unlocked(slot: String, o: Dictionary, earned_badges: Array) -> bool:
	return int(o["cost"]) == 0 or owned_list().has(o["id"]) or condition_met(o, earned_badges)


static func set_choice(slot: String, id: String) -> void:
	var d := _data().duplicate()
	d[slot] = id
	Save.set_v("cosmetic", d)
	Save.save()


static func buy(o: Dictionary) -> bool:
	var cost := int(o["cost"])
	if int(Save.get_v("merit", 0)) < cost:
		return false
	Save.set_v("merit", int(Save.get_v("merit", 0)) - cost)
	var d := _data().duplicate()
	var own := owned_list().duplicate()
	own.append(o["id"])
	d["owned"] = own
	Save.set_v("cosmetic", d)
	Save.save()
	return true


static func reset_choices() -> void:
	var d := _data().duplicate()
	for s in SLOTS:
		d.erase(s)
	Save.set_v("cosmetic", d)
	Save.save()


# ---------------------------------------------------------------- drawing

## Draw the chosen options on top of the hero sprite. `ci` is the canvas (already in the sprite's
## own space: centred, pointing up for the boat / upright for the land hero), `tex` the sprite,
## `tex_h` its drawn height. `choice` is an optional override {slot: id} (wardrobe preview).
static func draw_on(ci: CanvasItem, tex: Texture2D, tex_h: float, land: bool, a: float = 1.0, choice: Dictionary = {}) -> void:
	if tex == null:
		return
	var o := {}
	for s in SLOTS:
		o[s] = find(s, str(choice[s])) if choice.has(s) else chosen(s)
	var u := tex_h / float(tex.get_height())
	var org := Vector2(tex.get_width(), tex.get_height()) * -0.5
	var P := func(x: float, y: float) -> Vector2: return (org + Vector2(x, y)) * u
	var w := maxf(2.0, 3.0 * u)
	if land:
		_land(ci, o, P, u, w, a)
	else:
		_boat(ci, o, P, u, w, a)


static func _col(o: Dictionary, a: float) -> Color:
	var c := Color(str(o["color"]))
	c.a *= a
	return c


static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, w: float, a: float) -> void:
	ci.draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	ci.draw_polyline(ring, Color(INK, a), w, true)


static func _land(ci: CanvasItem, o: Dictionary, P: Callable, u: float, w: float, a: float) -> void:
	var line := Color(INK, a)
	# banner on a small pole behind the right shoulder
	if o["banner"]["glyph"] != "none":
		ci.draw_line(P.call(330, 214), P.call(330, 40), Color(0.45, 0.3, 0.15, a), 5.0 * u)
		_banner_shape(ci, str(o["banner"]["glyph"]), _col(o["banner"], a), P.call(330, 40), P.call(330, 124), 1.0, u, w, a)
	# sash: a cloth band over the yellow waist knot and its tails
	if not is_default("sash", o["sash"]):
		var sc := _col(o["sash"], a)
		_poly(ci, PackedVector2Array([P.call(128, 236), P.call(172, 226), P.call(252, 258), P.call(246, 282), P.call(168, 262), P.call(126, 262)]), sc, w, a)
		DrawKit.disc(ci, P.call(188, 252), 17.0 * u, sc)
		DrawKit.circle_line(ci, P.call(188, 252), 17.0 * u, line, w, 20)
		_poly(ci, PackedVector2Array([P.call(176, 262), P.call(158, 322), P.call(184, 318), P.call(196, 268)]), sc, w, a)
		_poly(ci, PackedVector2Array([P.call(194, 264), P.call(214, 322), P.call(236, 306), P.call(212, 262)]), sc, w, a)
	# headband in the chosen colour, with its trailing tail
	if not is_default("band", o["band"]):
		var bc := _col(o["band"], a)
		_poly(ci, PackedVector2Array([P.call(128, 80), P.call(190, 70), P.call(250, 78), P.call(252, 100), P.call(190, 92), P.call(130, 104)]), bc, w, a)
		_poly(ci, PackedVector2Array([P.call(246, 80), P.call(300, 66), P.call(362, 92), P.call(304, 96), P.call(258, 100)]), bc, w, a)
	# head cover, drawn over the hair and above the band
	var g := str(o["style"]["glyph"])
	var cc: Color = _col(o["band"], a) if not is_default("band", o["band"]) else Color("b8321f", a)
	if g == "wrap" or g == "tail":
		var pts := PackedVector2Array()
		for i in 24:
			var t := TAU * i / 24.0
			pts.append(P.call(190 + cos(t) * 64.0, 52 + sin(t) * 26.0))
		_poly(ci, pts, cc, w, a)
		ci.draw_line(P.call(140, 46), P.call(222, 70), line, w)
		ci.draw_line(P.call(160, 36), P.call(236, 58), line, w)
		if g == "tail":
			_poly(ci, PackedVector2Array([P.call(132, 56), P.call(112, 80), P.call(84, 150), P.call(120, 140), P.call(146, 78)]), cc, w, a)
	elif g == "non":
		var brim := PackedVector2Array()
		for i in 28:
			var t2 := TAU * i / 28.0
			brim.append(P.call(190 + cos(t2) * 92.0, 66 + sin(t2) * 20.0))
		_poly(ci, brim, Color(STRAW, a), w, a)
		_poly(ci, PackedVector2Array([P.call(190, -22), P.call(112, 64), P.call(268, 64)]), Color(STRAW, a).lightened(0.15), w, a)
		ci.draw_line(P.call(122, 66), P.call(138, 118), line, w)
		ci.draw_line(P.call(258, 66), P.call(244, 118), line, w)


static func _boat(ci: CanvasItem, o: Dictionary, P: Callable, u: float, w: float, a: float) -> void:
	var line := Color(INK, a)
	if o["banner"]["glyph"] != "none":
		ci.draw_line(P.call(160, 44), P.call(160, -26), Color(0.45, 0.3, 0.15, a), 5.0 * u)
		_banner_shape(ci, str(o["banner"]["glyph"]), _col(o["banner"], a), P.call(160, -26), P.call(160, 40), 1.0, u, w, a)
	if not is_default("sash", o["sash"]):
		var sc := _col(o["sash"], a)
		_poly(ci, PackedVector2Array([P.call(110, 188), P.call(214, 188), P.call(214, 206), P.call(110, 206)]), sc, w, a)
		DrawKit.disc(ci, P.call(176, 197), 10.0 * u, sc)
		DrawKit.circle_line(ci, P.call(176, 197), 10.0 * u, line, w, 16)
	if not is_default("band", o["band"]):
		var bc := _col(o["band"], a)
		_poly(ci, PackedVector2Array([P.call(118, 140), P.call(160, 150), P.call(202, 140), P.call(206, 156), P.call(160, 166), P.call(114, 156)]), bc, w, a)
	var g := str(o["style"]["glyph"])
	if g == "wrap" or g == "tail":
		# the boat hero already wears a nón: add a cloth wrap around its tip and a tail hanging at the side
		var cc: Color = _col(o["band"], a) if not is_default("band", o["band"]) else Color("b8321f", a)
		_poly(ci, PackedVector2Array([P.call(146, 112), P.call(174, 112), P.call(180, 126), P.call(140, 126)]), cc, w, a)
		if g == "tail":
			_poly(ci, PackedVector2Array([P.call(176, 116), P.call(210, 138), P.call(204, 166), P.call(184, 130)]), cc, w, a)
	elif g == "non":
		# a darker straw hat: a stripe pattern over the existing nón
		for k in 3:
			ci.draw_line(P.call(160 - 14 - k * 12, 150 - k * 12), P.call(160 + 14 + k * 12, 150 - k * 12), Color(0.55, 0.38, 0.12, a), w)


## Flag shapes hanging from a pole between pole_top and pole_bot (pole x is the left edge).
static func _banner_shape(ci: CanvasItem, glyph: String, c: Color, top: Vector2, bot: Vector2, side: float, u: float, w: float, a: float) -> void:
	var L := absf(bot.y - top.y)
	var x := top.x
	var y := top.y
	match glyph:
		"ribbon":
			_poly(ci, PackedVector2Array([Vector2(x, y), Vector2(x + 14 * u, y), Vector2(x + 14 * u, y + L * 0.9), Vector2(x + 7 * u, y + L * 0.78), Vector2(x, y + L * 0.9)]), c, w, a)
		"pennant":
			_poly(ci, PackedVector2Array([Vector2(x, y), Vector2(x + 52 * u, y + L * 0.28), Vector2(x, y + L * 0.56)]), c, w, a)
		"flag":
			_poly(ci, PackedVector2Array([Vector2(x, y), Vector2(x + 48 * u, y), Vector2(x + 48 * u, y + L * 0.5), Vector2(x, y + L * 0.5)]), c, w, a)
		"swallow":
			_poly(ci, PackedVector2Array([Vector2(x, y), Vector2(x + 54 * u, y), Vector2(x + 38 * u, y + L * 0.25), Vector2(x + 54 * u, y + L * 0.5), Vector2(x, y + L * 0.5)]), c, w, a)


## Little shape that names an option without colour (used on wardrobe cards). Fits in `r`.
static func draw_glyph(ci: CanvasItem, glyph: String, c: Color, r: Rect2) -> void:
	var m := r.get_center()
	var h := minf(r.size.x, r.size.y) * 0.5
	var pts := PackedVector2Array()
	match glyph:
		"circle":
			for i in 24:
				pts.append(m + Vector2.from_angle(TAU * i / 24.0) * h)
		"square":
			pts = PackedVector2Array([m + Vector2(-h, -h), m + Vector2(h, -h), m + Vector2(h, h), m + Vector2(-h, h)])
		"triangle":
			pts = PackedVector2Array([m + Vector2(0, -h), m + Vector2(h, h), m + Vector2(-h, h)])
		"diamond":
			pts = PackedVector2Array([m + Vector2(0, -h), m + Vector2(h, 0), m + Vector2(0, h), m + Vector2(-h, 0)])
		"plus":
			var q := h * 0.38
			pts = PackedVector2Array([m + Vector2(-q, -h), m + Vector2(q, -h), m + Vector2(q, -q), m + Vector2(h, -q), m + Vector2(h, q), m + Vector2(q, q), m + Vector2(q, h), m + Vector2(-q, h), m + Vector2(-q, q), m + Vector2(-h, q), m + Vector2(-h, -q), m + Vector2(-q, -q)])
		"star":
			for i in 10:
				var rr := h if i % 2 == 0 else h * 0.45
				pts.append(m + Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0) * rr)
		"none":
			DrawKit.circle_line(ci, m, h * 0.8, INK, 3.0, 20)
			ci.draw_line(m + Vector2(-h, h) * 0.6, m + Vector2(h, -h) * 0.6, INK, 3.0)
			return
		"ribbon", "pennant", "flag", "swallow":
			ci.draw_line(Vector2(r.position.x + 3, r.position.y), Vector2(r.position.x + 3, r.end.y), Color(0.45, 0.3, 0.15), 4.0)
			var pr := Rect2(r.position + Vector2(3, 0), r.size - Vector2(3, 0))
			_banner_shape(ci, glyph, c, pr.position, pr.position + Vector2(0, pr.size.y * 1.8), 1.0, pr.size.x / 52.0, 2.0, 1.0)
			return
		"wrap":
			for i in 20:
				pts.append(m + Vector2(cos(TAU * i / 20.0) * h, sin(TAU * i / 20.0) * h * 0.6))
			c = Color("b8321f")
		"tail":
			for i in 20:
				pts.append(m + Vector2(-h * 0.2 + cos(TAU * i / 20.0) * h * 0.8, -h * 0.2 + sin(TAU * i / 20.0) * h * 0.5))
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-h, -h * 0.1), m + Vector2(-h * 0.6, h), m + Vector2(-h * 0.1, h * 0.1)]), Color("b8321f"))
			c = Color("b8321f")
		"non":
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -h), m + Vector2(h, h * 0.6), m + Vector2(-h, h * 0.6)]), STRAW)
			ci.draw_polyline(PackedVector2Array([m + Vector2(0, -h), m + Vector2(h, h * 0.6), m + Vector2(-h, h * 0.6), m + Vector2(0, -h)]), INK, 2.5)
			return
	if pts.size() >= 3:
		ci.draw_colored_polygon(pts, c)
		var ring := pts.duplicate()
		ring.append(pts[0])
		ci.draw_polyline(ring, INK, 2.5, true)
