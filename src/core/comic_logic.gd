extends RefCounted
## "Lam truyen tranh" (comic maker): pure model + drawing operations + CPU export of a 1-4 panel history comic.
## Nothing here is a scene. Preload it:   const CM := preload("res://src/core/comic_logic.gd")
##   comic   = {"sid": "", "title": "", "panels": [panel]}      (1..MAX_PANELS panels)
##   panel   = {"scene": art name, "chars": [{"id": char id, "slot": 0..5}], "bubbles": [{"who": char id or "", "text": "", "ph": phrase id or ""}]}
## Slots are six fixed places: 0..2 = far row (left, middle, right), 3..5 = near row (left, middle, right).
## ops(comic) is a list of drawing operations (bg / rect / poly / portrait / text) in page pixels; the screen draws
## them with Control._draw, render() draws the same list on an Image (CPU, no shader, no SubViewport: works headless).
## Text on the picture is filtered (no "@", "http", "www.", no run of 6+ digits) and short. Nothing is sent anywhere.
## Data: src/data/comic_maker.json (AI draft: sample lines and attributions need a person's check).
## Save keys: cm_draft (one comic), cm_saved (array of at most MAX_SAVED comics, newest first).

const SC := preload("res://src/core/share_card_logic.gd")
const DATA := "res://src/data/comic_maker.json"

const MAX_PANELS := 4
const MAX_CHARS := 2
const MAX_BUBBLES := 2
const MAX_TEXT := 60
const MAX_PHRASE := 80
const MAX_TITLE := 24
const MAX_SAVED := 5
const SLOTS := 6
const FILE_NAME := "su-viet-truyen-tranh.png"

const W := 1080
const MARGIN := 40
const HEAD := 120
const FOOT := 64
const GAP := 24
const PW := 1000
const PH := 667

const PAPER := Color("f4e6c8")
const INK := Color("3b2416")
const RED := Color("b8321f")
const INDIGO := Color("2b3a67")
const GOLD := Color("d9a12b")
const WHITE := Color("fffaf0")
const NARR := Color("f7e9b0")

static var _data: Dictionary = {}


# ---- data ----------------------------------------------------------------------------------------------

static func data() -> Dictionary:
	if _data.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_data = p if p is Dictionary else {"scenes": [], "chars": [], "phrases": []}
	return _data


static func chars() -> Array:
	return data().get("chars", []) as Array


static func phrases() -> Array:
	return data().get("phrases", []) as Array


static func char_by(id: String) -> Dictionary:
	for c: Dictionary in chars():
		if str(c["id"]) == id:
			return c
	return {}


static func phrase(id: String) -> Dictionary:
	for p: Dictionary in phrases():
		if str(p["id"]) == id:
			return p
	return {}


static func tex_exists(name: String) -> bool:
	return name != "" and (ResourceLoader.exists("res://assets/art/%s.webp" % name) or ResourceLoader.exists("res://assets/art/%s.png" % name))


## Every scene a pupil may use: the generic pictures, then the background of each unlocked lesson (all lessons
## when `unlocked_only` is false). Each is {id, name {vi,en}}; only art that exists is listed.
static func scenes(unlocked_only: bool = true) -> Array:
	var out: Array = []
	var seen := {}
	for s: Dictionary in data().get("scenes", []):
		if tex_exists(str(s["id"])) and not seen.has(s["id"]):
			seen[s["id"]] = true
			out.append(s)
	for ep: Dictionary in Data.episodes:
		var art: Variant = ep.get("art")
		var bg := str((art as Dictionary).get("bg", "")) if art is Dictionary else ""
		if bg == "" or seen.has(bg) or not tex_exists(bg):
			continue
		if unlocked_only and not Data.is_unlocked(ep):
			continue
		seen[bg] = true
		out.append({"id": bg, "name": ep.get("title", {"vi": bg, "en": bg})})
	return out


static func scene_ok(id: String) -> bool:
	for s: Dictionary in scenes(false):
		if str(s["id"]) == id:
			return true
	return false


static func slot_name_key(slot: int) -> String:
	return "cmk_slot_%d" % clampi(slot, 0, SLOTS - 1)


## Phrases that suit the given characters first, then the ones for everybody, then the rest.
static func suggested(char_ids: Array) -> Array:
	var mine: Array = []
	var any: Array = []
	var rest: Array = []
	for p: Dictionary in phrases():
		var who: Array = p.get("who", [])
		var hit := false
		for c in char_ids:
			if who.has(str(c)):
				hit = true
		if hit:
			mine.append(p)
		elif who.has("any"):
			any.append(p)
		else:
			rest.append(p)
	return mine + any + rest


# ---- text filter ---------------------------------------------------------------------------------------

## True when the text may be written on a picture that is shared: no "@", "http", "www." and no run of six
## digits (spaces, dots and dashes inside a run do not break it, so a phone number cannot slip through).
static func is_safe(s: String) -> bool:
	var low := s.to_lower()
	if "@" in s or "http" in low or "www." in low or "://" in low:
		return false
	var run := 0
	for ch in s:
		if ch >= "0" and ch <= "9":
			run += 1
			if run >= 6:
				return false
		elif ch != " " and ch != "." and ch != "-":
			run = 0
	return true


## One short line: control characters and line breaks become spaces, spaces collapse, cut to `max_len`.
static func tidy(raw: String, max_len: int = MAX_TEXT) -> String:
	var out := ""
	for ch in raw:
		out += " " if ch.unicode_at(0) < 32 else ch
	var parts := out.split(" ", false)
	return " ".join(parts).left(max_len).strip_edges()


## What is allowed on the picture: the tidy text, or "" when it is not safe.
static func clean(raw: String, max_len: int = MAX_TEXT) -> String:
	var t := tidy(raw, max_len)
	return t if is_safe(t) else ""


# ---- the model -----------------------------------------------------------------------------------------

static func blank_panel(scene: String = "bg_hub") -> Dictionary:
	return {"scene": scene, "chars": [], "bubbles": []}


static func new_comic(panels: int = 3) -> Dictionary:
	var c := {"sid": "", "title": "", "panels": []}
	for i in clampi(panels, 1, MAX_PANELS):
		(c["panels"] as Array).append(blank_panel())
	return c


static func panel_count(c: Dictionary) -> int:
	return (c.get("panels", []) as Array).size()


static func panel(c: Dictionary, i: int) -> Dictionary:
	var ps: Array = c.get("panels", [])
	return ps[i] if i >= 0 and i < ps.size() else {}


static func add_panel(c: Dictionary) -> bool:
	if panel_count(c) >= MAX_PANELS:
		return false
	(c["panels"] as Array).append(blank_panel())
	return true


static func remove_panel(c: Dictionary, i: int) -> bool:
	if panel_count(c) <= 1 or i < 0 or i >= panel_count(c):
		return false
	(c["panels"] as Array).remove_at(i)
	return true


## Move panel i one place earlier (dir -1) or later (+1). Returns the new index, or -1 when it cannot move.
static func move_panel(c: Dictionary, i: int, dir: int) -> int:
	var j := i + (-1 if dir < 0 else 1)
	if i < 0 or i >= panel_count(c) or j < 0 or j >= panel_count(c):
		return -1
	var ps: Array = c["panels"]
	var t: Variant = ps[i]
	ps[i] = ps[j]
	ps[j] = t
	return j


static func set_title(c: Dictionary, raw: String) -> bool:
	var t := tidy(raw, MAX_TITLE)
	if not is_safe(t):
		return false
	c["title"] = t
	return true


static func set_scene(c: Dictionary, i: int, id: String) -> bool:
	if panel(c, i).is_empty() or not scene_ok(id):
		return false
	(panel(c, i))["scene"] = id
	return true


static func char_at_slot(p: Dictionary, slot: int) -> int:
	var cs: Array = p.get("chars", [])
	for k in cs.size():
		if int(cs[k]["slot"]) == slot:
			return k
	return -1


static func char_index(p: Dictionary, id: String) -> int:
	var cs: Array = p.get("chars", [])
	for k in cs.size():
		if str(cs[k]["id"]) == id:
			return k
	return -1


## Put a character in a slot. "" = done; "bad" = unknown character or slot; "full" = already two characters
## and this slot is empty. A character already in the panel is moved (swapped with the one in the slot).
static func put_char(c: Dictionary, i: int, slot: int, id: String) -> String:
	var p := panel(c, i)
	if p.is_empty() or slot < 0 or slot >= SLOTS or char_by(id).is_empty():
		return "bad"
	var cs: Array = p["chars"]
	var have := char_index(p, id)
	var at := char_at_slot(p, slot)
	if have >= 0:
		if at >= 0 and at != have:
			cs[at]["slot"] = int(cs[have]["slot"])
		cs[have]["slot"] = slot
		return ""
	if at >= 0:
		var old := str(cs[at]["id"])
		cs[at] = {"id": id, "slot": slot}
		_forget_speaker(p, old)
		return ""
	if cs.size() >= MAX_CHARS:
		return "full"
	cs.append({"id": id, "slot": slot})
	return ""


static func remove_char(c: Dictionary, i: int, slot: int) -> bool:
	var p := panel(c, i)
	var k := char_at_slot(p, slot) if not p.is_empty() else -1
	if k < 0:
		return false
	var id := str(p["chars"][k]["id"])
	(p["chars"] as Array).remove_at(k)
	_forget_speaker(p, id)
	return true


static func _forget_speaker(p: Dictionary, id: String) -> void:
	for b: Dictionary in p["bubbles"]:
		if str(b["who"]) == id:
			b["who"] = ""


static func add_bubble(c: Dictionary, i: int) -> int:
	var p := panel(c, i)
	if p.is_empty() or (p["bubbles"] as Array).size() >= MAX_BUBBLES:
		return -1
	var who := ""
	if not (p["chars"] as Array).is_empty():
		who = str(p["chars"][0]["id"])
	(p["bubbles"] as Array).append({"who": who, "text": "", "ph": ""})
	return (p["bubbles"] as Array).size() - 1


static func remove_bubble(c: Dictionary, i: int, j: int) -> bool:
	var p := panel(c, i)
	if p.is_empty() or j < 0 or j >= (p["bubbles"] as Array).size():
		return false
	(p["bubbles"] as Array).remove_at(j)
	return true


## Typed text: "" = stored; "unsafe" = refused (the old text stays). Typing replaces a chosen sample line.
static func set_bubble_text(c: Dictionary, i: int, j: int, raw: String) -> String:
	var p := panel(c, i)
	if p.is_empty() or j < 0 or j >= (p["bubbles"] as Array).size():
		return "bad"
	var t := tidy(raw, MAX_TEXT)
	if not is_safe(t):
		return "unsafe"
	var b: Dictionary = p["bubbles"][j]
	b["text"] = t
	b["ph"] = ""
	return ""


static func set_bubble_phrase(c: Dictionary, i: int, j: int, pid: String) -> bool:
	var p := panel(c, i)
	if p.is_empty() or j < 0 or j >= (p["bubbles"] as Array).size() or phrase(pid).is_empty():
		return false
	var b: Dictionary = p["bubbles"][j]
	b["ph"] = pid
	b["text"] = ""
	return true


## Next speaker for the bubble: narrator, then each character of the panel, then back to the narrator.
static func cycle_speaker(c: Dictionary, i: int, j: int) -> String:
	var p := panel(c, i)
	if p.is_empty() or j < 0 or j >= (p["bubbles"] as Array).size():
		return ""
	var opts: Array = [""]
	for ch: Dictionary in p["chars"]:
		opts.append(str(ch["id"]))
	var b: Dictionary = p["bubbles"][j]
	var n := (opts.find(str(b["who"])) + 1) % opts.size()
	b["who"] = opts[n]
	return str(opts[n])


## The words of a bubble in `lang`: the chosen sample line, or what was typed. Unsafe text gives "".
static func bubble_text(b: Dictionary, lang: String = "") -> String:
	var ph := str(b.get("ph", ""))
	var t := ""
	if ph != "":
		var l := lang if lang != "" else str(Loc.lang)
		t = str(phrase(ph).get("en" if l == "en" else "vi", ""))
	else:
		t = str(b.get("text", ""))
	t = tidy(t, MAX_PHRASE)
	return t if is_safe(t) else ""


static func is_blank(c: Dictionary) -> bool:
	for p: Dictionary in c.get("panels", []):
		if not (p["chars"] as Array).is_empty():
			return false
		for b: Dictionary in p["bubbles"]:
			if bubble_text(b) != "":
				return false
	return true


## Make any loaded value a valid comic: right types, known art, caps, safe text. Always at least one panel.
static func normalize(raw: Variant) -> Dictionary:
	var out := {"sid": "", "title": "", "panels": []}
	if raw is Dictionary:
		var d: Dictionary = raw
		out["sid"] = str(d.get("sid", "")).left(24)
		var t := tidy(str(d.get("title", "")), MAX_TITLE)
		out["title"] = t if is_safe(t) else ""
		var ps: Variant = d.get("panels", [])
		if ps is Array:
			for rp in (ps as Array).slice(0, MAX_PANELS):
				if not (rp is Dictionary):
					continue
				var np := blank_panel(str(rp.get("scene", "bg_hub")) if tex_exists(str(rp.get("scene", ""))) else "bg_hub")
				var seen_slots := {}
				var rcs: Variant = rp.get("chars", [])
				if rcs is Array:
					for rc in rcs:
						if rc is Dictionary and not char_by(str(rc.get("id", ""))).is_empty():
							var s := int(rc.get("slot", 0))
							if s >= 0 and s < SLOTS and not seen_slots.has(s) and char_index(np, str(rc["id"])) < 0 and (np["chars"] as Array).size() < MAX_CHARS:
								seen_slots[s] = true
								(np["chars"] as Array).append({"id": str(rc["id"]), "slot": s})
				var rbs: Variant = rp.get("bubbles", [])
				if rbs is Array:
					for rb in rbs:
						if rb is Dictionary and (np["bubbles"] as Array).size() < MAX_BUBBLES:
							var who := str(rb.get("who", ""))
							if who != "" and char_index(np, who) < 0:
								who = ""
							var ph := str(rb.get("ph", ""))
							if phrase(ph).is_empty():
								ph = ""
							var tx := tidy(str(rb.get("text", "")), MAX_TEXT)
							(np["bubbles"] as Array).append({"who": who, "text": tx if (is_safe(tx) and ph == "") else "", "ph": ph})
				(out["panels"] as Array).append(np)
	if (out["panels"] as Array).is_empty():
		(out["panels"] as Array).append(blank_panel())
	return out


# ---- saving (Save keys cm_draft, cm_saved) ----------------------------------------------------------------

static func load_draft() -> Dictionary:
	var d: Variant = Save.get_v("cm_draft", {})
	return normalize(d) if (d is Dictionary and not (d as Dictionary).is_empty()) else {}


static func save_draft(c: Dictionary) -> void:
	Save.set_v("cm_draft", c.duplicate(true))


static func clear_draft() -> void:
	Save.set_v("cm_draft", {})


static func saved_list() -> Array:
	var out: Array = []
	var raw: Variant = Save.get_v("cm_saved", [])
	if raw is Array:
		for r in (raw as Array).slice(0, MAX_SAVED):
			out.append(normalize(r))
	return out


## Keep a finished comic. "" = kept (a comic already kept is updated); "full" = five are kept; "empty" = nothing in it.
static func keep(c: Dictionary) -> String:
	if is_blank(c):
		return "empty"
	var list := saved_list()
	var sid := str(c.get("sid", ""))
	if sid != "":
		for k in list.size():
			if str(list[k]["sid"]) == sid:
				list[k] = c.duplicate(true)
				Save.set_v("cm_saved", list)
				return ""
	if list.size() >= MAX_SAVED:
		return "full"
	var nc := c.duplicate(true)
	nc["sid"] = "%d_%d" % [int(Time.get_unix_time_from_system()), list.size()]
	c["sid"] = nc["sid"]
	list.push_front(nc)
	Save.set_v("cm_saved", list)
	return ""


static func delete_saved(i: int) -> bool:
	var list := saved_list()
	if i < 0 or i >= list.size():
		return false
	list.remove_at(i)
	Save.set_v("cm_saved", list)
	return true


static func caption() -> String:
	return Loc.t("cmk_caption")


# ---- layout and drawing operations ----------------------------------------------------------------------------

static func export_size(n: int) -> Vector2i:
	n = clampi(n, 1, MAX_PANELS)
	return Vector2i(W, MARGIN + HEAD + n * PH + (n - 1) * GAP + FOOT)


static func panel_origin(i: int) -> Vector2:
	return Vector2((W - PW) * 0.5, MARGIN + HEAD + i * (PH + GAP))


## Centre and side of the portrait in a slot, in panel pixels.
static func slot_rect(slot: int) -> Rect2:
	var col := slot % 3
	var near := slot >= 3
	var d := 0.50 * PH if near else 0.36 * PH
	var cx := PW * (0.2 + 0.3 * col)
	var bottom := PH - 22.0 if near else PH * 0.80
	return Rect2(cx - d * 0.5, bottom - d, d, d)


static func _font(kind: String) -> Font:
	return SC._font(kind)


static func _rect(ops: Array, r: Rect2, c: Color) -> void:
	ops.append({"k": "rect", "r": r, "c": c})


static func _text(ops: Array, s: String, x: float, y: float, size: int, c: Color, kind: String = "body", outline: bool = false) -> void:
	ops.append({"k": "text", "s": s, "x": x, "y": y, "size": size, "c": c, "font": kind, "align": "c", "outline": outline})


static func _box(ops: Array, r: Rect2, fill: Color, tail: PackedVector2Array = PackedVector2Array()) -> void:
	if tail.size() == 3:
		var t2 := PackedVector2Array([tail[0] + Vector2(-5, -6), tail[1] + Vector2(5, -6), tail[2] + Vector2(0, 7)])
		ops.append({"k": "poly", "p": t2, "c": INK})
	_rect(ops, r, INK)
	_rect(ops, Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)), fill)
	if tail.size() == 3:
		ops.append({"k": "poly", "p": tail, "c": fill})


## One panel at `o` (the page position of its top-left corner): ops in page pixels.
static func panel_ops(p: Dictionary, o: Vector2, tag: String, lang: String = "") -> Array:
	var ops: Array = []
	ops.append({"k": "bg", "tex": str(p["scene"]), "r": Rect2(o, Vector2(PW, PH))})
	var cs: Array = (p["chars"] as Array).duplicate()
	cs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var centres := {}
	for ch: Dictionary in cs:
		var r := slot_rect(int(ch["slot"]))
		var cd := char_by(str(ch["id"]))
		if cd.is_empty():
			continue
		r.position += o
		centres[str(ch["id"])] = r
		_rect(ops, Rect2(r.position - Vector2(7, 7), r.size + Vector2(14, 14)), INK)
		_rect(ops, Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8)), GOLD)
		ops.append({"k": "portrait", "tex": str(cd["tex"]), "r": r})
	var font := _font("body")
	var size := 34
	var y := 26.0
	var nb := 0
	for b: Dictionary in p["bubbles"]:
		var t := bubble_text(b, lang)
		if t == "":
			continue
		var lines: Array = SC.wrap_lines(font, t, size, 560.0, 3)
		var widest := 0.0
		for ln: String in lines:
			widest = maxf(widest, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var bw := minf(widest + 44.0, 640.0)
		var bh := lines.size() * size * 1.3 + 30.0
		var who := str(b.get("who", ""))
		var bx := 28.0 if nb % 2 == 0 else PW - 28.0 - bw
		var r := Rect2(o + Vector2(bx, y), Vector2(bw, bh))
		var tail := PackedVector2Array()
		var fill := WHITE
		if who != "" and centres.has(who):
			var cr: Rect2 = centres[who]
			var tx := clampf(cr.position.x + cr.size.x * 0.5, r.position.x + 34.0, r.position.x + r.size.x - 34.0)
			var tip_y := maxf(cr.position.y - 8.0, r.position.y + r.size.y + 24.0)
			tail = PackedVector2Array([Vector2(tx - 20, r.position.y + r.size.y - 2), Vector2(tx + 20, r.position.y + r.size.y - 2), Vector2(cr.position.x + cr.size.x * 0.5, tip_y)])
		else:
			fill = NARR
		_box(ops, r, fill, tail)
		var ty := r.position.y + 15.0 + size * 0.95
		for ln: String in lines:
			_text(ops, ln, r.position.x + r.size.x * 0.5, ty, size, INK, "body")
			ty += size * 1.3
		y += bh + 18.0
		nb += 1
	ops.append({"k": "frame", "r": Rect2(o, Vector2(PW, PH)), "w": 6.0, "c": INK})
	_rect(ops, Rect2(o + Vector2(PW - 96, PH - 58), Vector2(86, 48)), INK)
	_text(ops, tag, o.x + PW - 53, o.y + PH - 21, 32, PAPER, "strong")
	return ops


## The whole picture: paper, title, every panel, the small "Su Viet" mark. Page pixels, size export_size(n).
static func ops(c: Dictionary, lang: String = "") -> Array:
	var n := panel_count(c)
	var sz := export_size(n)
	var out: Array = []
	_rect(out, Rect2(0, 0, sz.x, sz.y), PAPER)
	_rect(out, Rect2(14, 14, sz.x - 28, sz.y - 28), INK)
	_rect(out, Rect2(20, 20, sz.x - 40, sz.y - 40), PAPER)
	var title := tidy(str(c.get("title", "")), MAX_TITLE)
	if title == "" or not is_safe(title):
		title = Loc.t("cmk_default_title")
	var tf := _font("title")
	var ts := SC._fit_size(tf, title, 72, W - 160.0, 36)
	_text(out, title, W * 0.5, MARGIN + 82, ts, RED, "title")
	for i in n:
		out.append_array(panel_ops(panel(c, i), panel_origin(i), "%d/%d" % [i + 1, n], lang))
	_text(out, Loc.t("cmk_watermark"), W * 0.5, sz.y - MARGIN - 8, 34, INDIGO, "strong")
	return out


## Every string drawn on the picture (the tests check it for private data).
static func texts(c: Dictionary, lang: String = "") -> Array:
	var out: Array = []
	for o: Dictionary in ops(c, lang):
		if str(o["k"]) == "text":
			out.append(str(o["s"]))
	return out


## Which part of a picture of size `src` fills a `dst` rectangle without stretching (centred crop).
static func cover_src(src: Vector2, dst: Vector2) -> Rect2:
	if src.x <= 0.0 or src.y <= 0.0 or dst.x <= 0.0 or dst.y <= 0.0:
		return Rect2(Vector2.ZERO, src)
	var k := maxf(dst.x / src.x, dst.y / src.y)
	var w := dst.x / k
	var h := dst.y / k
	return Rect2((src.x - w) * 0.5, (src.y - h) * 0.5, w, h)


# ---- CPU export -------------------------------------------------------------------------------------------------

static func _image_of(name: String, cache: Dictionary) -> Image:
	if cache.has(name):
		return cache[name]
	var im: Image = null
	var t: Texture2D = Fx.tex(name)
	if t != null:
		im = t.get_image()
		if im != null and im.is_compressed():
			im.decompress()
		if im != null:
			im.convert(Image.FORMAT_RGBA8)
	cache[name] = im
	return im


static func _blit_scaled(img: Image, src: Image, r: Rect2) -> void:
	if src == null or src.is_empty():
		img.fill_rect(Rect2i(r), Color("8a7a60"))
		return
	var sr := cover_src(Vector2(src.get_size()), r.size)
	var part := src.get_region(Rect2i(Vector2i(int(sr.position.x), int(sr.position.y)), Vector2i(maxi(1, int(sr.size.x)), maxi(1, int(sr.size.y)))))
	part.resize(int(r.size.x), int(r.size.y), Image.INTERPOLATE_BILINEAR)
	img.blit_rect(part, Rect2i(0, 0, part.get_width(), part.get_height()), Vector2i(int(r.position.x), int(r.position.y)))


## Draw the picture on an Image of export_size(panel count). A tenth of a second to a second; never per frame.
static func render(c: Dictionary, lang: String = "") -> Image:
	var sz := export_size(panel_count(c))
	var img := Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	var cache := {}
	for o: Dictionary in ops(c, lang):
		match str(o["k"]):
			"rect":
				var r: Rect2 = o["r"]
				img.fill_rect(Rect2i(int(round(r.position.x)), int(round(r.position.y)), int(round(r.size.x)), int(round(r.size.y))), o["c"])
			"poly":
				SC._fill_poly(img, o["p"], o["c"])
			"bg", "portrait":
				_blit_scaled(img, _image_of(str(o["tex"]), cache), o["r"])
			"frame":
				var fr: Rect2 = o["r"]
				var w := float(o["w"])
				var col: Color = o["c"]
				img.fill_rect(Rect2i(int(fr.position.x), int(fr.position.y), int(fr.size.x), int(w)), col)
				img.fill_rect(Rect2i(int(fr.position.x), int(fr.position.y + fr.size.y - w), int(fr.size.x), int(w)), col)
				img.fill_rect(Rect2i(int(fr.position.x), int(fr.position.y), int(w), int(fr.size.y)), col)
				img.fill_rect(Rect2i(int(fr.position.x + fr.size.x - w), int(fr.position.y), int(w), int(fr.size.y)), col)
			"text":
				if bool(o.get("outline", false)):
					for d: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
						var oo: Dictionary = o.duplicate()
						oo["x"] = float(o["x"]) + d.x
						oo["y"] = float(o["y"]) + d.y
						oo["c"] = INK
						SC._draw_text(img, oo)
				SC._draw_text(img, o)
	return img


# ---- saving the picture ---------------------------------------------------------------------------------------------

## Save the PNG into `dir` (created when missing) with the share card's helper. Returns the path, or "".
static func save_png(img: Image, dir: String, file_name: String = FILE_NAME) -> String:
	return SC.save_png(img, dir, file_name)
