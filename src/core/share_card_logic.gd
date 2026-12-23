extends RefCounted
## "The" share card: a small picture a pupil can show to family and friends. Pure logic, no scene:
##   collect()  -> what goes on the card (read from the local Save only; nothing is sent anywhere)
##   build()    -> a list of drawing operations for one of the three styles
##   render()   -> a CPU-drawn Image (flat colours, no shader, no SubViewport: works the same headless)
##   texts()    -> every string on the card (the tests check it for private data)
##   the web helpers only build JavaScript text or call it behind feature detection.
## Preload this file; it has no class_name:   const SC := preload("res://src/core/share_card_logic.gd")
## Save keys it owns: sc_style (last style shown), sc_hide_name (bool). It never writes anything else.

const Journal := preload("res://src/core/journal.gd")
const Badges := preload("res://src/core/badges.gd")
const Today := preload("res://src/core/today.gd")
const SRS := preload("res://src/core/srs.gd")

const W := 1080
const H := 1350
const STYLES: Array[String] = ["achieve", "journey", "today"]
const SITE := "https://vdat-18.github.io/su-viet/"
const FILE_NAME := "su-viet-the.png"
const NAME_MAX := 16
const PEOPLE := "res://src/data/people.json"

const PAPER := Color("f4e6c8")
const PAPER_DARK := Color("e6d2a5")
const INK := Color("3b2416")
const RED := Color("b8321f")
const INDIGO := Color("2b3a67")
const GOLD := Color("d9a12b")
const GREEN := Color("3f6b3a")

static var _people: Array = []


# ---- what is on the card ---------------------------------------------------------------------------

## A name is only used when it looks like a nickname: short, no @, no phone-number-like digit run.
static func clean_name(raw: String) -> String:
	var n := raw.strip_edges().replace("\n", " ").replace("\t", " ")
	if n == "" or "@" in n or "http" in n.to_lower() or "www." in n.to_lower():
		return ""
	var digits := 0
	for ch in n:
		if ch >= "0" and ch <= "9":
			digits += 1
	if digits >= 6:
		return ""
	return n.left(NAME_MAX).strip_edges()


static func hide_name() -> bool:
	return bool(Save.get_v("sc_hide_name", false))


static func default_name() -> String:
	return Loc.t("sc_default_name")


## The name shown on the card: the saved nickname (if it passes clean_name and is not hidden) or "Một bạn nhỏ".
static func card_name(hidden: bool = false) -> String:
	if hidden:
		return default_name()
	var n := clean_name(str(Save.get_v("nickname", "")))
	return n if n != "" else default_name()


## Same thresholds as the title screen and the certificate: rank_0 .. rank_4.
static func rank_key(done_n: int, total_n: int) -> String:
	var key := "rank_0"
	for th in [[total_n, "rank_4"], [15, "rank_3"], [8, "rank_2"], [3, "rank_1"]]:
		if done_n >= int(th[0]) and int(th[0]) > 0:
			key = str(th[1])
			break
	return key


static func _load_people() -> Array:
	if _people.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PEOPLE))
		if p is Dictionary and p.get("people") is Array:
			_people = p["people"]
	return _people


## "An Dương Vương (Thục Phán)" -> "An Dương Vương".
static func short_name(s: String) -> String:
	var i := s.find(" (")
	return s.left(i) if i > 0 else s


## Up to `n` historical figures whose cards the pupil has collected the most of (ties: list order).
## Each is {id, name (current language), n}.
static func favourites(n: int = 2) -> Array:
	var have: Array = Save.get_v("codex", []) as Array
	var scored: Array = []
	var order := 0
	for p: Dictionary in _load_people():
		var c := 0
		for card in p.get("cards", []):
			if have.has(str(card)):
				c += 1
		if c > 0:
			scored.append({"id": str(p.get("id", "")), "name": short_name(Loc.pick(p.get("name", ""))), "n": c, "o": order})
		order += 1
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["n"]) > int(b["n"]) if int(a["n"]) != int(b["n"]) else int(a["o"]) < int(b["o"]))
	var out: Array = []
	for s in scored.slice(0, n):
		out.append({"id": s["id"], "name": s["name"], "n": s["n"]})
	return out


## The "today in history" event for the card: one of today's, else the nearest coming up, else {}.
static func event_for_today() -> Dictionary:
	var t := Today.today_date()
	return event_for_date(int(t["d"]), int(t["m"]), int(t["y"]))


## Same for a given date (tests inject dates). Always {} or a full event with y/m/d/title/text.
static func event_for_date(d: int, m: int, y: int) -> Dictionary:
	var list := Today.events_on(d, m)
	if list.is_empty():
		# Today.upcoming returns day rows {days, d, m, events}, not events.
		for row: Variant in Today.upcoming(d, m, y, 1):
			if row is Dictionary and (row as Dictionary).get("events") is Array:
				list = (row as Dictionary)["events"]
				break
	if list.is_empty() or not (list[0] is Dictionary):
		return {}
	var ev: Dictionary = list[0]
	for k in ["y", "m", "d", "title", "text"]:
		if not ev.has(k):
			return {}
	return ev


## Everything the card shows, read from the live Save. `hidden` forces the default name.
static func collect(hidden: bool = false) -> Dictionary:
	var total := Data.episodes.size()
	var done := (Save.get_v("done", {}) as Dictionary).size()
	var stars := 0
	for v in (Save.get_v("stars", {}) as Dictionary).values():
		stars += clampi(int(v), 0, 3)
	var bl: Array = Badges.all()
	var earned := 0
	for b: Dictionary in bl:
		if bool(b["earned"]):
			earned += 1
	var day := SRS.day_number()
	return {
		"name": card_name(hidden), "done": mini(done, maxi(total, done)), "total": total,
		"stars": stars, "stars_max": total * 3,
		"badges": earned, "badges_total": bl.size(),
		"streak": Journal.streak(day), "days": Journal.total_days(),
		"cards": (Save.get_v("codex", []) as Array).size(), "cards_total": Data.codex.size(),
		"rank": rank_key(done, total), "fav": favourites(2), "event": event_for_today(),
		"done_ids": (Save.get_v("done", {}) as Dictionary).keys(),
	}


# ---- the three styles --------------------------------------------------------------------------------

static func style_name(style: String) -> String:
	return Loc.t("sc_style_" + style)


static func next_style(style: String) -> String:
	return STYLES[(maxi(0, STYLES.find(style)) + 1) % STYLES.size()]


static func _font(kind: String) -> Font:
	for base: Font in [UI.FONT_TITLE, UI.FONT_STRONG, UI.FONT_BODY]:
		if base.fallbacks.is_empty():
			base.fallbacks = [UI.FONT_SYMBOL]
	if kind == "title":
		return UI.title_font()
	return UI.FONT_STRONG if kind == "strong" else UI.FONT_BODY


static func _fit_size(font: Font, text: String, size: int, max_w: float, min_size: int = 28) -> int:
	var s := size
	while s > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > max_w:
		s -= 4
	return s


## Word wrap by measuring; a word longer than the line is cut where it no longer fits.
static func wrap_lines(font: Font, text: String, size: int, max_w: float, max_lines: int = 99) -> Array:
	var lines: Array = []
	var cur := ""
	for word in text.split(" ", false):
		var trial := word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	if lines.size() > max_lines:
		lines = lines.slice(0, max_lines)
		lines[max_lines - 1] = str(lines[max_lines - 1]).rstrip(".,; ") + "…"
	return lines


static func _rect(ops: Array, r: Rect2, c: Color) -> void:
	ops.append({"k": "rect", "r": r, "c": c})


static func _frame(ops: Array, r: Rect2, w: float, c: Color) -> void:
	_rect(ops, Rect2(r.position, Vector2(r.size.x, w)), c)
	_rect(ops, Rect2(r.position + Vector2(0, r.size.y - w), Vector2(r.size.x, w)), c)
	_rect(ops, Rect2(r.position, Vector2(w, r.size.y)), c)
	_rect(ops, Rect2(r.position + Vector2(r.size.x - w, 0), Vector2(w, r.size.y)), c)


static func _diamond(ops: Array, c: Vector2, r: float, col: Color) -> void:
	ops.append({"k": "poly", "p": PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), "c": col})


static func _star(ops: Array, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ops.append({"k": "poly", "p": pts, "c": col})


## A row of small lozenges, the folk "chain" border.
static func _chain(ops: Array, x0: float, x1: float, y: float, r: float, c1: Color, c2: Color) -> void:
	var step := r * 2.6
	var n := int((x1 - x0) / step)
	var start := x0 + ((x1 - x0) - (n - 1) * step) * 0.5
	for i in n:
		_diamond(ops, Vector2(start + i * step, y), r, c1 if i % 2 == 0 else c2)


static func _text(ops: Array, s: String, x: float, y: float, size: int, c: Color, kind: String = "body", align: String = "l") -> void:
	ops.append({"k": "text", "s": s, "x": x, "y": y, "size": size, "c": c, "font": kind, "align": align})


## Text that must fit one line: shrinks, then draws. Returns the baseline just below.
static func _fit_text(ops: Array, s: String, cx: float, y: float, size: int, max_w: float, c: Color, kind: String = "body") -> void:
	var f := _font(kind)
	_text(ops, s, cx, y, _fit_size(f, s, size, max_w), c, kind, "c")


static func _paragraph(ops: Array, s: String, cx: float, y: float, size: int, max_w: float, c: Color, max_lines: int, kind: String = "body") -> float:
	var f := _font(kind)
	for ln: String in wrap_lines(f, s, size, max_w, max_lines):
		_text(ops, ln, cx, y, size, c, kind, "c")
		y += size * 1.35
	return y


static func _base(ops: Array, st: Dictionary) -> void:
	_rect(ops, Rect2(0, 0, W, H), PAPER)
	_rect(ops, Rect2(30, 30, W - 60, H - 60), PAPER_DARK)
	_rect(ops, Rect2(44, 44, W - 88, H - 88), PAPER)
	_frame(ops, Rect2(30, 30, W - 60, H - 60), 10, RED)
	_frame(ops, Rect2(56, 56, W - 112, H - 112), 4, INK)
	for p in [Vector2(56, 56), Vector2(W - 56, 56), Vector2(56, H - 56), Vector2(W - 56, H - 56)]:
		_diamond(ops, p, 34, GOLD)
		_diamond(ops, p, 20, RED)
	_text(ops, Loc.t("sc_game"), W * 0.5, 160, 76, RED, "title", "c")
	_chain(ops, 150, W - 150, 196, 9, RED, GOLD)
	# footer
	_chain(ops, 150, W - 150, H - 150, 8, GOLD, RED)
	_fit_text(ops, Loc.t("sc_tagline"), W * 0.5, H - 104, 30, W - 220, Color(INK, 1.0), "body")
	_fit_text(ops, SITE.replace("https://", "").trim_suffix("/"), W * 0.5, H - 70, 26, W - 220, INDIGO, "strong")


static func _tile(ops: Array, r: Rect2, value: String, label: String, col: Color) -> void:
	_rect(ops, r, INK)
	_rect(ops, Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)), PAPER_DARK)
	_fit_text(ops, value, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.55, 74, r.size.x - 30, col, "title")
	_fit_text(ops, label, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.86, 30, r.size.x - 24, INK, "body")


static func _rank_band(ops: Array, st: Dictionary, y: float) -> void:
	var rt := Loc.t(str(st["rank"]))
	var f := _font("strong")
	var size := _fit_size(f, rt, 46, 640)
	var w := minf(f.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 90, 760.0)
	var r := Rect2((W - w) * 0.5, y, w, 82)
	_rect(ops, r, INK)
	_rect(ops, Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)), RED)
	_text(ops, rt, W * 0.5, y + 56, size, PAPER, "strong", "c")


static func _favs(ops: Array, st: Dictionary, y: float) -> void:
	var names: Array = []
	for f: Dictionary in st["fav"]:
		names.append(str(f["name"]))
	if names.is_empty():
		return
	_fit_text(ops, Loc.t("sc_fav"), W * 0.5, y, 30, W - 220, Color(INK, 1.0), "body")
	_fit_text(ops, " · ".join(names), W * 0.5, y + 52, 44, W - 220, INDIGO, "strong")


static func _style_achieve(ops: Array, st: Dictionary) -> void:
	_fit_text(ops, Loc.t("sc_style_achieve_head"), W * 0.5, 276, 40, W - 220, INK, "strong")
	_fit_text(ops, str(st["name"]), W * 0.5, 372, 92, W - 200, RED, "title")
	_rank_band(ops, st, 408)
	var tw := 440.0
	var th := 190.0
	var gx := (W - 2 * tw) / 3.0
	var y0 := 528.0
	var tiles: Array = [
		[Loc.t("sc_tile_lessons"), "%d/%d" % [st["done"], st["total"]], RED],
		[Loc.t("sc_tile_stars"), "%d" % int(st["stars"]), GOLD],
		[Loc.t("sc_tile_badges"), "%d/%d" % [st["badges"], st["badges_total"]], INDIGO],
		[Loc.t("sc_tile_streak"), "%d" % int(st["streak"]), GREEN],
	]
	for i in 4:
		var col := i % 2
		var row := i / 2
		_tile(ops, Rect2(gx + col * (tw + gx), y0 + row * (th + 28), tw, th), tiles[i][1], tiles[i][0], tiles[i][2])
	# three stars: how much of the road is walked (a third, two thirds, all); empty ones are outlined
	var got := 0
	if int(st["done"]) > 0 and int(st["total"]) > 0:
		got = clampi(ceili(3.0 * int(st["done"]) / int(st["total"])), 1, 3)
	for i in 3:
		var c := Vector2(W * 0.5 + (i - 1) * 150, 1000)
		if i < got:
			_star(ops, c, 38, GOLD)
		else:
			_star(ops, c, 38, INK)
			_star(ops, c, 32, PAPER)
	_favs(ops, st, 1086)


static func _style_journey(ops: Array, st: Dictionary) -> void:
	_fit_text(ops, Loc.t("sc_style_journey_head"), W * 0.5, 276, 40, W - 220, INK, "strong")
	_fit_text(ops, str(st["name"]), W * 0.5, 364, 78, W - 200, RED, "title")
	_rank_band(ops, st, 396)
	# one lozenge per lesson: filled = played
	var total := maxi(1, int(st["total"]))
	var per_row := 10
	var rows := ceili(float(total) / per_row)
	var cell := 82.0
	var x0 := (W - per_row * cell) * 0.5 + cell * 0.5
	var y0 := 560.0
	for i in total:
		var c := Vector2(x0 + (i % per_row) * cell, y0 + (i / per_row) * cell)
		if i < int(st["done"]):
			_diamond(ops, c, 31, INK)
			_diamond(ops, c, 25, RED)
		else:
			_diamond(ops, c, 31, INK)
			_diamond(ops, c, 25, PAPER_DARK)
	var y := y0 + rows * cell + 36
	_fit_text(ops, Loc.t("sc_journey_lessons") % [int(st["done"]), int(st["total"])], W * 0.5, y, 54, W - 220, INK, "strong")
	_fit_text(ops, Loc.t("sc_journey_cards") % [int(st["cards"]), int(st["cards_total"])], W * 0.5, y + 62, 40, W - 220, INDIGO, "body")
	_fit_text(ops, Loc.t("sc_journey_days") % [int(st["days"]), int(st["streak"])], W * 0.5, y + 118, 40, W - 220, GREEN, "body")


static func _style_today(ops: Array, st: Dictionary) -> void:
	_fit_text(ops, Loc.t("sc_style_today"), W * 0.5, 290, 56, W - 220, INK, "strong")
	var ev: Dictionary = st["event"]
	if ev.is_empty() or not ev.has("y") or not ev.has("title") or not ev.has("text"):
		_paragraph(ops, Loc.t("sc_today_none"), W * 0.5, 520, 44, W - 240, INK, 4)
		return
	var date := "%d/%d/%d" % [int(ev["d"]), int(ev["m"]), int(ev["y"])]
	_fit_text(ops, date, W * 0.5, 430, 100, W - 200, RED, "title")
	_chain(ops, 300, W - 300, 470, 8, GOLD, RED)
	var y := _paragraph(ops, Loc.pick(ev["title"]), W * 0.5, 548, 54, W - 220, INDIGO, 3, "strong")
	y = _paragraph(ops, Loc.pick(ev["text"]), W * 0.5, y + 28, 38, W - 240, INK, 6, "body")
	if str(ev.get("kind", "true")) != "true":
		_fit_text(ops, Loc.t("sc_today_legend"), W * 0.5, minf(y + 40, 1060.0), 32, W - 240, GREEN, "body")
	var nm := str(st["name"])
	_fit_text(ops, Loc.t("sc_today_by") % [nm, int(st["done"]), int(st["total"])], W * 0.5, 1130, 34, W - 220, RED, "strong")


## The drawing operations of one style: [{k: rect|poly|text, ...}] in a W x H picture.
static func build(st: Dictionary, style: String) -> Array:
	var ops: Array = []
	_base(ops, st)
	match style:
		"journey":
			_style_journey(ops, st)
		"today":
			_style_today(ops, st)
		_:
			_style_achieve(ops, st)
	return ops


## Every string drawn on the card, in order.
static func texts(ops: Array) -> Array:
	var out: Array = []
	for o: Dictionary in ops:
		if o["k"] == "text":
			out.append(str(o["s"]))
	return out


# ---- drawing on an Image (CPU, flat colours) ---------------------------------------------------------------

static func _fill_poly(img: Image, pts: PackedVector2Array, c: Color) -> void:
	var miny := INF
	var maxy := -INF
	for p in pts:
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
	for y in range(maxi(0, int(floor(miny))), mini(img.get_height(), int(ceil(maxy)) + 1)):
		var yc := y + 0.5
		var xs: Array = []
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
				xs.append(a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			var x0 := maxi(0, int(round(xs[k])))
			var x1 := mini(img.get_width(), int(round(xs[k + 1])))
			if x1 > x0:
				img.fill_rect(Rect2i(x0, y, x1 - x0, 1), c)


## Draw one line of text with the TextServer's glyph bitmaps (so it also works with no window).
static func _draw_text(img: Image, o: Dictionary) -> void:
	var font := _font(str(o["font"]))
	var size := int(o["size"])
	var s := str(o["s"])
	var ts := TextServerManager.get_primary_interface()
	if ts == null or s == "":
		return
	var sid := ts.create_shaped_text()
	ts.shaped_text_add_string(sid, s, font.get_rids(), size)
	ts.shaped_text_shape(sid)
	var width := ts.shaped_text_get_width(sid)
	var x := float(o["x"])
	if str(o["align"]) == "c":
		x -= width * 0.5
	var y := float(o["y"])
	var col: Color = o["c"]
	var glyphs: Array = ts.shaped_text_get_glyphs(sid)
	# render every glyph first, then read each atlas once
	for g: Dictionary in glyphs:
		if g.has("font_rid") and (g["font_rid"] as RID).is_valid():
			ts.font_render_glyph(g["font_rid"], Vector2i(int(g["font_size"]), 0), int(g["index"]))
	var atlas: Dictionary = {}
	var pen := x
	for g: Dictionary in glyphs:
		var frid: RID = g.get("font_rid", RID())
		var rep := int(g.get("repeat", 1))
		if frid.is_valid() and int(g["index"]) != 0:
			var fsz := Vector2i(int(g["font_size"]), 0)
			var idx := int(g["index"])
			var tex := ts.font_get_glyph_texture_idx(frid, fsz, idx)
			if tex >= 0:
				var key := "%d_%d_%d" % [frid.get_id(), fsz.x, tex]
				if not atlas.has(key):
					atlas[key] = ts.font_get_texture_image(frid, fsz, tex)
				var at: Image = atlas[key]
				var uv: Rect2 = ts.font_get_glyph_uv_rect(frid, fsz, idx)
				var gs: Vector2 = ts.font_get_glyph_size(frid, fsz, idx)
				if at != null and uv.size.x >= 1.0 and uv.size.y >= 1.0:
					var off: Vector2 = ts.font_get_glyph_offset(frid, fsz, idx)
					var mask := at.get_region(Rect2i(Vector2i(uv.position), Vector2i(uv.size)))
					mask.convert(Image.FORMAT_RGBA8)
					# LA8 -> RGBA8 keeps white colour + alpha; tint by multiplying through a solid source
					var src := Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
					src.fill(col)
					for r in rep:
						var gp := Vector2(pen + r * float(g["advance"]), y) + Vector2(g.get("offset", Vector2.ZERO)) + off
						img.blend_rect_mask(src, mask, Rect2i(0, 0, mask.get_width(), mask.get_height()), Vector2i(int(round(gp.x)), int(round(gp.y))))
		pen += float(g.get("advance", 0.0)) * rep
	ts.free_rid(sid)


## Draw the operations on a W x H RGBA image. Takes about a tenth of a second; never runs per frame.
static func render(ops: Array) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	for o: Dictionary in ops:
		match str(o["k"]):
			"rect":
				var r: Rect2 = o["r"]
				img.fill_rect(Rect2i(int(round(r.position.x)), int(round(r.position.y)), int(round(r.size.x)), int(round(r.size.y))), o["c"])
			"poly":
				_fill_poly(img, o["p"], o["c"])
			"text":
				_draw_text(img, o)
	return img


## True when the picture is not blank: at least `min_share` of the sampled pixels differ from the paper colour.
static func looks_drawn(img: Image, min_share: float = 0.05) -> bool:
	if img == null or img.is_empty():
		return false
	var n := 0
	var other := 0
	for yy in range(0, img.get_height(), 9):
		for xx in range(0, img.get_width(), 9):
			n += 1
			if img.get_pixel(xx, yy).to_html() != PAPER.to_html():
				other += 1
	return n > 0 and float(other) / n >= min_share


# ---- saving and sharing ------------------------------------------------------------------------------------

## Save the PNG into `dir` (created when missing). Returns the full path, or "" on failure.
static func save_png(img: Image, dir: String, file_name: String = FILE_NAME) -> String:
	if img == null or img.is_empty():
		return ""
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		return ""
	var path := dir.path_join(file_name)
	return path if img.save_png(path) == OK else ""


static func web_js_ok() -> bool:
	return OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge")


## Browser download of the PNG. False when this is not a web page or the bridge is missing.
static func web_download(img: Image, file_name: String = FILE_NAME) -> bool:
	if not web_js_ok() or img == null or img.is_empty():
		return false
	JavaScriptBridge.download_buffer(img.save_png_to_buffer(), file_name, "image/png")
	return true


## JavaScript for "share the picture as a file": returns "file" when the browser can share files (the sheet is
## then opened), "" otherwise. Feature-detected; never throws. `b64` is the PNG, `text` the caption.
static func share_js(b64: String, text: String, file_name: String = FILE_NAME) -> String:
	return "(function(b,t,n){ try {" \
		+ " if (!navigator.share || !navigator.canShare || typeof File === 'undefined') return '';" \
		+ " var s = atob(b), a = new Uint8Array(s.length); for (var i = 0; i < s.length; i++) a[i] = s.charCodeAt(i);" \
		+ " var f = new File([a], n, {type: 'image/png'});" \
		+ " if (!navigator.canShare({files: [f]})) return '';" \
		+ " navigator.share({files: [f], text: t, url: location.href.split('#')[0]}).catch(function(){});" \
		+ " return 'file'; } catch (e) { return ''; } })(%s, %s, %s)" % [JSON.stringify(b64), JSON.stringify(text), JSON.stringify(file_name)]


## Share the picture through the system share sheet. "file" = sheet opened; "" = not supported (use download + link).
static func web_share_file(img: Image, text: String) -> String:
	if not web_js_ok() or img == null or img.is_empty():
		return ""
	var r: Variant = JavaScriptBridge.eval(share_js(Marshalls.raw_to_base64(img.save_png_to_buffer()), text), true)
	return str(r) if r != null else ""


## The address to copy: the page address on the web, the public site otherwise.
static func link() -> String:
	if web_js_ok():
		var r: Variant = JavaScriptBridge.eval("location.href.split('#')[0]", true)
		if r != null and str(r).begins_with("http"):
			return str(r)
	return SITE


## Copy text to the clipboard: the browser clipboard when present, else the engine's. Returns true when copied.
static func copy(text: String) -> bool:
	if web_js_ok():
		var ok: Variant = JavaScriptBridge.eval("(function(t){ try { if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText(t).catch(function(){}); return true; } } catch (e) {} return false; })(%s)" % JSON.stringify(text), true)
		if bool(ok):
			return true
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(text)
		return true
	return false


## The short caption sent along with the picture. No name, only progress.
static func caption(st: Dictionary) -> String:
	return Loc.t("sc_caption") % [int(st["done"]), int(st["total"]), int(st["stars"])]
