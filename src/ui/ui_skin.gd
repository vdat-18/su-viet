extends RefCounted
## Baked SVG pieces of the UI kit: carved blocks, focus ring, sheet, icons, bands, seals (docs/ui/01-ui-kit.md 4.2).
## Every function returns null when a piece cannot be baked, so callers must keep a fallback.
## Each piece is rendered once per key at BAKE x its unit size. Icons, tiles and seals carry a size override, so they
## lay out in units but keep the sharp pixels. No per-frame cost.

const BAKE := 2.0

## 24 x 24, stroke 2, round caps and joins. {c} is the icon colour; T marks a shape that also gets a light tint of it.
const TINT := "fill='{c}' fill-opacity='0.22'"
const SOLID := "fill='{c}'"
const ICONS := {
	"back": "<path d='M15 5L8 12L15 19'/>",
	"next": "<path d='M9 5L16 12L9 19'/>",
	"down": "<path d='M5 9L12 16L19 9'/>",
	"check": "<path d='M5 12.5L10 17.5L19 7'/>",
	"cross": "<path d='M6 6L18 18M18 6L6 18'/>",
	"play": "<path d='M8 5L19 12L8 19Z' {solid}/>",
	"search": "<circle cx='10.5' cy='10.5' r='6' {tint}/><path d='M15 15L20 20'/>",
	"lock": "<path d='M8 11V8a4 4 0 0 1 8 0V11'/><rect x='5' y='11' width='14' height='10' rx='2' {tint}/><path d='M12 15V17'/>",
	"gear": "<path d='M10.1 5.3L10.3 2.3L13.7 2.3L13.9 5.3L15.5 5.9L17.7 4L20 6.3L18.1 8.5L18.7 10.1L21.7 10.3L21.7 13.7L18.7 13.9L18.1 15.5L20 17.7L17.7 20L15.5 18.1L13.9 18.7L13.7 21.7L10.3 21.7L10.1 18.7L8.5 18.1L6.3 20L4 17.7L5.9 15.5L5.3 13.9L2.3 13.7L2.3 10.3L5.3 10.1L5.9 8.5L4 6.3L6.3 4L8.5 5.9Z' {tint}/><circle cx='12' cy='12' r='2.6'/>",
	"book": "<path d='M12 6.5C10 5 6.5 4.5 3 5V18.5C6.5 18 10 18.5 12 20C14 18.5 17.5 18 21 18.5V5C17.5 4.5 14 5 12 6.5Z' {tint}/><path d='M12 6.5V20'/>",
	"scroll": "<path d='M4.5 6.5H19.5V17.5H4.5Z' {tint}/><path d='M4 3.5V20.5M20 3.5V20.5M8.5 10.5H15.5M8.5 13.8H13'/>",
	"map": "<path d='M3 6L9 4L15 6L21 4V18L15 20L9 18L3 20Z' {tint}/><path d='M9 4V18M15 6V20'/>",
	"replay": "<path d='M5 12a7 7 0 1 0 2.2 -5.1L4.5 9.5M4.5 4.5V9.5H9.5'/>",
	"home": "<path d='M5.5 11V20H18.5V11'/><path d='M2 11.5C6 10.5 9.5 8 12 4C14.5 8 18 10.5 22 11.5Z' {tint}/><path d='M10 20V15H14V20'/>",
	"sound_on": "<path d='M4 9.5H7.5L12 5.5V18.5L7.5 14.5H4Z' {tint}/><path d='M15.5 9a4.2 4.2 0 0 1 0 6M18 6.2a8 8 0 0 1 0 11.6'/>",
	"sound_off": "<path d='M4 9.5H7.5L12 5.5V18.5L7.5 14.5H4Z' {tint}/><path d='M16 9.5L21 14.5M21 9.5L16 14.5'/>",
	"star": "<path d='M12 2.8L14.6 8.7L20.9 9.3L16.1 13.5L17.6 19.8L12 16.4L6.4 19.8L7.9 13.5L3.1 9.3L9.4 8.7Z' {solid}/>",
	"drum": "<circle cx='12' cy='12' r='10' {tint}/><path d='M12 5.4L13.1 9.3L16.7 7.3L14.7 10.9L18.6 12L14.7 13.1L16.7 16.7L13.1 14.7L12 18.6L10.9 14.7L7.3 16.7L9.3 13.1L5.4 12L9.3 10.9L7.3 7.3L10.9 9.3Z' {solid} stroke-width='0.6'/>",
	"lantern": "<path d='M8.5 5C2.5 7.5 2.5 13.5 8.5 16H15.5C21.5 13.5 21.5 7.5 15.5 5Z' {tint}/><path d='M12 2V5M9.5 16V19.5M12 16V22M14.5 16V19.5'/>",
	"people": "<path d='M15.5 5a3.2 3.2 0 0 1 0 6.1M17.8 14C20 14.9 21 16.8 21 19.5'/><circle cx='9' cy='8' r='3.2' {tint}/><path d='M3 19.5C3 15.6 5.5 13.8 9 13.8C12.5 13.8 15 15.6 15 19.5Z' {tint}/>",
	"kite": "<path d='M12 2L19 10L12 19L5 10Z' {tint}/><path d='M12 2V19M5 10H19M12 19C10 20.5 14 21.5 12 23'/>",
	"hand": "<path d='M10 12V5.5a1.5 1.5 0 0 1 3 0V11l4 1a2 2 0 0 1 1.5 2.3L18 19a3 3 0 0 1 -3 2.5h-3a3 3 0 0 1 -2.5 -1.3L6.2 15.6a1.4 1.4 0 0 1 2.2 -1.7L10 15.5Z' {tint}/>",
	"keys": "<path d='M9.7 5.9h4.6v4.6h-4.6ZM2 13.6h4.6v4.6h-4.6ZM9.7 13.6h4.6v4.6h-4.6ZM17.4 13.6h4.6v4.6h-4.6Z' {tint}/>",
}

static var _tex := {}  # string key -> ImageTexture (null when the bake failed: never retried)
static var _bytes := 0


## Nine-patch over its own texture. Fields are exported so duplicate() keeps them.
class Nine extends StyleBox:
	@export var tex: Texture2D
	@export var region := Rect2()
	@export var ts := 1.0  # texture px per destination px
	@export var ml := 0.0  # margins in destination px
	@export var mt := 0.0
	@export var mr := 0.0
	@export var mb := 0.0
	@export var el := 0.0  # drawn this far outside the control
	@export var et := 0.0
	@export var er := 0.0
	@export var eb := 0.0
	@export var hollow := false  # the centre is clear: skip that quad

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return Rect2(rect.position.x - el, rect.position.y - et, rect.size.x + el + er, rect.size.y + et + eb)

	func _draw(ci: RID, rect: Rect2) -> void:
		if tex == null:
			return
		var rid := tex.get_rid()
		var x0 := rect.position.x - el
		var y0 := rect.position.y - et
		var x3 := rect.end.x + er
		var y3 := rect.end.y + eb
		var sx := minf(1.0, (x3 - x0) / maxf(ml + mr, 0.001))
		var sy := minf(1.0, (y3 - y0) / maxf(mt + mb, 0.001))
		var x1 := x0 + ml * sx
		var x2 := x3 - mr * sx
		var y1 := y0 + mt * sy
		var y2 := y3 - mb * sy
		var u0 := region.position.x
		var v0 := region.position.y
		var u3 := region.end.x
		var v3 := region.end.y
		var u1 := u0 + ml * ts
		var u2 := u3 - mr * ts
		var v1 := v0 + mt * ts
		var v2 := v3 - mb * ts
		_quad(ci, rid, x0, y0, x1, y1, u0, v0, u1, v1)
		_quad(ci, rid, x1, y0, x2, y1, u1, v0, u2, v1)
		_quad(ci, rid, x2, y0, x3, y1, u2, v0, u3, v1)
		_quad(ci, rid, x0, y1, x1, y2, u0, v1, u1, v2)
		if not hollow:
			_quad(ci, rid, x1, y1, x2, y2, u1, v1, u2, v2)
		_quad(ci, rid, x2, y1, x3, y2, u2, v1, u3, v2)
		_quad(ci, rid, x0, y2, x1, y3, u0, v2, u1, v3)
		_quad(ci, rid, x1, y2, x2, y3, u1, v2, u2, v3)
		_quad(ci, rid, x2, y2, x3, y3, u2, v2, u3, v3)

	static func _quad(ci: RID, rid: RID, xa: float, ya: float, xb: float, yb: float, ua: float, va: float, ub: float, vb: float) -> void:
		if xb > xa and yb > ya and ub > ua and vb > va:
			RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(xa, ya, xb - xa, yb - ya), rid, Rect2(ua, va, ub - ua, vb - va))


## Total size of every baked texture so far (kit budget: 1.5 MB).
static func baked_bytes() -> int:
	return _bytes


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


## Renders the SVG body (natural size w x h) once per key. `sized`: the texture reports w x h units instead of its pixels.
static func _bake(key: String, w: int, h: int, body: String, sized := false, view := "") -> ImageTexture:
	if _tex.has(key):
		return _tex[key]
	_tex[key] = null
	if w < 1 or h < 1:
		return null
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='%s'>%s</svg>" % [w, h, view if view != "" else "0 0 %d %d" % [w, h], body]
	var im := Image.new()
	if im.load_svg_from_string(svg, BAKE) != OK or im.get_width() < 1:
		return null
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(im)
	if t == null:
		return null
	_bytes += im.get_width() * im.get_height() * 4
	if sized:
		t.set_size_override(Vector2i(w, h))
	_tex[key] = t
	return t


static func _nine(t: ImageTexture, l: float, top: float, r: float, b: float) -> Nine:
	var s := Nine.new()
	s.tex = t
	s.region = Rect2(Vector2.ZERO, t.get_size())
	s.ts = BAKE
	s.ml = l
	s.mt = top
	s.mr = r
	s.mb = b
	return s


## Carved block face. A new box per call over a cached texture; the caller sets content margins. band.a == 0: flat.
static func block(face: Color, band: Color, key: Color = UI.INK, kw: int = 3, sunk := false, hi := true, gold_line := false) -> StyleBox:
	var raised := band.a > 0.0 and not sunk
	var id := "block|%s|%s|%s|%d|%d%d%d" % [face.to_html(), band.to_html() if raised else "-", key.to_html(), kw, int(sunk), int(hi), int(gold_line)]
	var half := kw * 0.5
	var y := 4.0 if sunk else 0.0
	var svg := ""
	if raised:
		svg += "<rect x='1' y='5' width='46' height='46' rx='13' fill='%s' stroke='%s' stroke-width='2'/>" % [_hex(band), _hex(key)]
	svg += "<rect x='%.1f' y='%.1f' width='%d' height='%d' rx='%.1f' fill='%s' fill-opacity='%.3f' stroke='%s' stroke-opacity='%.3f' stroke-width='%d'/>" % [
		half, y + half, 48 - kw, 48 - kw, 14.0 - half, _hex(face), face.a, _hex(key), key.a, kw]
	if hi and not sunk and not gold_line and face.a > 0.0:
		svg += "<path d='M13 5.5H35' stroke='%s' stroke-opacity='0.7' stroke-width='2' stroke-linecap='round'/>" % _hex(UI.PAPER_LIGHT)
	if gold_line:
		svg += "<rect x='6' y='%d' width='36' height='36' rx='8' fill='none' stroke='%s' stroke-width='2'/>" % [int(y) + 6, _hex(UI.GOLD)]
	var t := _bake(id, 48, 52, svg)
	if t == null:
		return null
	var s := _nine(t, 16.0, 20.0 if sunk else 16.0, 16.0, 20.0)
	s.eb = 4.0
	s.hollow = face.a <= 0.0
	return s


## Focus ring: ink, gold, ink. `wrap_band`: also goes round the block's side band.
static func ring(wrap_band := true) -> StyleBox:
	var h := 56 if wrap_band else 52
	var ink := _hex(UI.INK)
	var svg := "<g fill='none'><rect x='1' y='1' width='50' height='%d' rx='15' stroke='%s' stroke-opacity='0.9' stroke-width='2'/>" % [h - 2, ink]
	svg += "<rect x='4' y='4' width='44' height='%d' rx='12' stroke='%s' stroke-width='4'/>" % [h - 8, _hex(UI.GOLD)]
	svg += "<rect x='7' y='7' width='38' height='%d' rx='9' stroke='%s' stroke-width='2'/></g>" % [h - 14, ink]
	var t := _bake("ring|%d" % h, 52, h, svg)
	if t == null:
		return null
	var s := _nine(t, 18.0, 18.0, 18.0, 18.0)
	s.el = 2.0
	s.et = 2.0
	s.er = 2.0
	s.eb = 6.0 if wrap_band else 2.0
	s.hollow = true
	return s


## Same corners as UI.FRAME_SVG with a shorter middle (52 units instead of 100: a quarter of the memory).
## Paper sheet with the misregistered red plate; `plain` for high contrast / dyslexia mode.
static func sheet(plain := false) -> StyleBox:
	var ink := _hex(UI.INK)
	var red := _hex(UI.RED)
	var svg := ""
	if not plain:
		svg += "<rect x='4' y='4' width='48' height='48' rx='16' fill='%s' fill-opacity='0.22'/>" % red
	svg += "<rect x='2' y='2' width='44' height='44' rx='14' fill='%s' fill-opacity='%s' stroke='%s' stroke-width='4'/>" % [_hex(UI.PAPER_LIGHT), "1" if plain else "0.97", ink]
	svg += "<rect x='9' y='9' width='30' height='30' rx='8' fill='none' stroke='%s' stroke-opacity='0.55' stroke-width='2'/>" % red
	if not plain:
		svg += "<g fill='%s' stroke='%s' stroke-width='2'><path d='M9 3l6 6-6 6-6-6z'/><path d='M39 3l6 6-6 6-6-6z'/><path d='M9 33l6 6-6 6-6-6z'/><path d='M39 33l6 6-6 6-6-6z'/></g>" % [_hex(UI.GOLD), ink]
	var t := _bake("sheet|%d" % int(plain), 52, 52, svg)
	if t == null:
		return null
	var s := _nine(t, 20.0, 20.0, 24.0, 24.0)
	s.er = 4.0
	s.eb = 4.0
	return s


## Line icon; null for an unknown kind.
static func icon(kind: String, size: int, color: Color) -> Texture2D:
	if not ICONS.has(kind):
		return null
	var c := _hex(color)
	var body: String = ICONS[kind]
	body = body.replace("{tint}", TINT).replace("{solid}", SOLID).replace("{c}", c)
	body = "<g fill='none' stroke='%s' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>%s</g>" % [c, body]
	return _bake("icon|%s|%d|%s" % [kind, size, c], size, size, body, true, "0 0 24 24")


## Old coin with a square hole (slider grabber).
static func coin(size := 32) -> Texture2D:
	var ink := _hex(UI.INK)
	var svg := "<circle cx='16' cy='16' r='14.5' fill='%s' stroke='%s' stroke-width='3'/>" % [_hex(UI.GOLD), ink]
	svg += "<circle cx='16' cy='16' r='11' fill='none' stroke='%s' stroke-width='2'/>" % _hex(UI.GOLD_LIGHT)
	svg += "<rect x='12' y='12' width='8' height='8' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>" % [_hex(UI.PAPER_LIGHT), ink]
	return _bake("coin|%d" % size, size, size, svg, true, "0 0 32 32")


static func check_box(on: bool, size := 28) -> Texture2D:
	var svg := "<rect x='1' y='1' width='26' height='26' rx='7' fill='%s' stroke='%s' stroke-width='2'/>" % [_hex(UI.INDIGO if on else UI.PAPER_LIGHT), _hex(UI.INK)]
	if on:
		svg += "<path d='M7.5 14.5L12.2 19.2L20.5 9.5' fill='none' stroke='%s' stroke-width='3.5' stroke-linecap='round' stroke-linejoin='round'/>" % _hex(UI.PAPER_LIGHT)
	return _bake("check|%d|%d" % [int(on), size], size, size, svg, true, "0 0 28 28")


## Switch, 68 x 36: a tick on green or a cross on tan, so colour is never the only sign.
static func toggle(on: bool) -> Texture2D:
	var ink := _hex(UI.INK)
	var light := _hex(UI.PAPER_LIGHT)
	var svg := "<rect x='2' y='2' width='64' height='32' rx='16' fill='%s' stroke='%s' stroke-width='3'/>" % [_hex(UI.GREEN if on else UI.PAPER_SHADE), ink]
	svg += "<path d='%s' fill='none' stroke='%s' stroke-width='3.5' stroke-linecap='round' stroke-linejoin='round'/>" % [
		"M15 18l5 5l9 -10" if on else "M44 13l10 10M54 13l-10 10", light if on else ink]
	svg += "<circle cx='%d' cy='18' r='11' fill='%s' stroke='%s' stroke-width='3'/>" % [50 if on else 18, light, ink]
	return _bake("toggle|%d" % int(on), 68, 36, svg, true)


## Horizontal ornament tile, `h` units high, for STRETCH_TILE. "fret" (24:16) or "cloud" (96:16, two mirrored curls).
static func band(kind: String, color: Color, h: int) -> Texture2D:
	var w := 0
	var path := ""
	match kind:
		"fret":
			w = 24
			path = "M0 14H24M4 14V3H19V9.5H10.5V8"
		"cloud":
			w = 96
			path = "M0 13H96M14 13C22 13 27 10 27 6.5A4.5 4.5 0 1 0 22.5 10M31 13A7.5 6.5 0 0 1 46 13M50 13A7.5 6.5 0 0 1 65 13M82 13C74 13 69 10 69 6.5A4.5 4.5 0 1 1 73.5 10"
		_:
			return null
	var svg := "<path d='%s' fill='none' stroke='%s' stroke-opacity='%.3f' stroke-width='2' stroke-linejoin='%s'/>" % [
		path, _hex(color), color.a, "miter" if kind == "fret" else "round"]
	return _bake("band|%s|%s|%d" % [kind, color.to_html(), h], int(round(w * h / 16.0)), h, svg, true, "0 0 %d 16" % w)


## Square seal face without text: four dry-ink notches are cut out of the edge, the same every time. `plain`: no notches.
static func seal(size: int, color: Color, plain := false) -> Texture2D:
	var p := "M12 0H88A12 12 0 0 1 100 12V88A12 12 0 0 1 88 100H12A12 12 0 0 1 0 88V12A12 12 0 0 1 12 0Z"
	if not plain:
		p = "M12 0H63L66 4L70 0H88A12 12 0 0 1 100 12V34L95.5 38L100 41V88A12 12 0 0 1 88 100H33L29 95.5L26 100H12A12 12 0 0 1 0 88V68L4 64.5L0 61V12A12 12 0 0 1 12 0Z"
	var line := 200.0 / maxf(size, 1.0)
	var svg := "<path d='%s' fill='%s'/>" % [p, _hex(color)]
	svg += "<rect x='9' y='9' width='82' height='82' rx='6' fill='none' stroke='%s' stroke-width='%.2f'/>" % [_hex(UI.PAPER_LIGHT), line]
	return _bake("seal|%d|%s|%d" % [size, _hex(color), int(plain)], size, size, svg, true, "0 0 100 100")
