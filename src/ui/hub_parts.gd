extends RefCounted
## Building blocks of the hub "Sap tranh" (docs/ui/04-hub-kham-pha.md 2c-2e, section 4): framed prints cut from
## existing art, favourite tiles, shelf cards, the featured card, filter chips. Static only; explore.gd lays them out.
## Order of use for pictures: build the screen, then `bake_all(frames)` cuts one picture per frame.

const ACCESS := preload("res://src/core/access.gd")
const SAVER := preload("res://src/core/data_saver.gd")
const THUMBS := preload("res://src/ui/thumbs.gd")  # the pictures are cut from these small copies

const PORTRAIT := Vector2(-1, -1)  # focus value: full width, from 5% down (heads stay whole)
const WHOLE := Vector2(-2, -2)     # focus value: the whole scene
## Shelf id -> [file in assets/art, focus]. Do not add files by pattern: many *_card / *_bN / p_* are flat placeholders.
const ART := {
	"hub_learn": ["p_ong_su", PORTRAIT],
	"quiz": ["p_minh", PORTRAIT],
	"puzzle": ["s2_meet", Vector2(0.50, 0.50)],
	"action": ["s4_tide", Vector2(0.55, 0.45)],
	"creative": ["bg_hub", Vector2(0.35, 0.60)],
	"folk": ["p_ba_lai", PORTRAIT],
	"story": ["s1_dai_la", Vector2(0.62, 0.55)],
	"lookup": ["p_ong_thay", PORTRAIT],
}
## Featured pictures of the favourites, by tone.
const TONE_ART := {"jade": ["p_ong_su", PORTRAIT], "red": ["p_be_ti", PORTRAIT], "indigo": ["title", WHOLE]}
## Favourite route -> icon kind.
const ICONS := {
	"codex": "book", "review": "replay", "listen": "sound_on", "kidstory": "scroll",
	"game_picker": "play", "minigames": "drum", "word_guess": "search", "share_card": "people",
	"album": "star", "vnmap": "map", "storyline": "next", "bedtime": "lantern",
}
const TONE_ICONS := {"jade": "book", "red": "drum", "indigo": "map"}
const FACES := {"jade": UI.WASH_JADE, "red": UI.WASH_RED, "indigo": UI.WASH_INDIGO}
const RULES := {"jade": UI.JADE, "red": UI.RED, "indigo": UI.INDIGO}

const CROP_W := 0.62      # share of a scene's width shown on a card
const COIN := 18.0
const FADE := 0.12
const TILE_H := 88.0
const SHELF_H := 124.0
const ENTRY_H := 60.0
const SINK := 4.0         # a pressed block goes down this far

static var _art := {}     # "name@WxH@scale@focus" -> ImageTexture
static var _boxes := {}   # "<kind>|<tone>|<fs>|<open>|<left>" -> {style name: StyleBox}


# ---- art ---------------------------------------------------------------------------------------

## A rounded cut of an art file, w x h canvas units. Cached; null when the file is missing or unreadable.
static func art_tex(name: String, w: int, h: int, focus: Vector2 = WHOLE) -> Texture2D:
	if name == "" or w <= 0 or h <= 0:
		return null
	var k := bake_scale()
	var key := _art_key(name, w, h, focus)
	if _art.has(key):
		return _art[key]
	var fine := minf(k, maxf(DisplayServer.window_get_size().y / 720.0, 1.0))  # no finer than the screen shows
	var img: Image = THUMBS.image(name, ceili(w * fine / (1.0 if focus.x < 0.0 else CROP_W)))
	if img == null:
		return null
	img = img.get_region(crop(img.get_size(), float(w) / h, focus))
	img.convert(Image.FORMAT_RGBA8)
	while img.get_width() >= w * k * 2.0 and img.get_height() >= h * k * 2.0:  # halving steps: one big jump leaves speckles
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	k = minf(k, img.get_width() / float(w))  # never blown up here
	img.resize(maxi(1, roundi(w * k)), maxi(1, roundi(h * k)), Image.INTERPOLATE_BILINEAR)
	_round(img, UI.R_S * k)
	var t := ImageTexture.create_from_image(img)
	t.set_size_override(Vector2i(w, h))
	if not ArtPack.away(name):  # web: a cut of the blurred copy is not kept, the frame asks again (ArtFrame.art_ready)
		_art[key] = t
	return t


static func _art_key(name: String, w: int, h: int, focus: Vector2) -> String:
	return "%s@%dx%d@%.1f@%s" % [name, w, h, bake_scale(), focus]


## Texture px per canvas unit: sharp on big windows, half size on weak devices.
static func bake_scale() -> float:
	if bool(Save.get_v("low_fx", false)) or SAVER.should_reduce_art():
		return 0.5
	return 2.0 if DisplayServer.window_get_size().y > 800 else 1.0


## The part of a picture that is shown, always inside it and of the asked shape.
static func crop(img: Vector2i, aspect: float, focus: Vector2) -> Rect2i:
	var full := Vector2(img)
	var w := full.x if focus.x < 0.0 else full.x * CROP_W
	var h := w / aspect
	if h > full.y:
		h = full.y
		w = h * aspect
	var at := (full - Vector2(w, h)) * 0.5
	if focus == PORTRAIT:
		at.y = full.y * 0.05
	elif focus.x >= 0.0:
		at = full * focus - Vector2(w, h) * 0.5
	at = at.clamp(Vector2.ZERO, full - Vector2(w, h))
	return Rect2i(Vector2i(at), Vector2i(maxi(1, int(w)), maxi(1, int(h))))


static func _round(img: Image, r: float) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var n := mini(ceili(r), mini(w, h) / 2)
	for y in n:
		for x in n:
			var a := clampf(r - Vector2(r - x - 0.5, r - y - 0.5).length() + 0.5, 0.0, 1.0)
			if a >= 1.0:
				continue
			for p: Vector2i in [Vector2i(x, y), Vector2i(w - 1 - x, y), Vector2i(x, h - 1 - y), Vector2i(w - 1 - x, h - 1 - y)]:
				var c := img.get_pixelv(p)
				c.a = a
				img.set_pixelv(p, c)


## [name, focus] for the featured card: the art of the route's shelf (scenes whole), else the tone's own.
static func featured_art(shelf: String, tone: String) -> Array:
	var a: Array = ART.get(shelf, TONE_ART.get(tone, TONE_ART["indigo"]))
	return [a[0], PORTRAIT if a[1] == PORTRAIT else WHOLE]


## A print in an ink frame. Shows a shaded plate with the tone's icon until its picture is cut.
class ArtFrame extends Control:
	static var _shade: StyleBoxFlat
	static var _edge: StyleBoxFlat
	var art := ""
	var focus := WHOLE
	var kind := "book"
	var tex: Texture2D
	var _a := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _shade == null:
			_shade = UI.box(UI.PAPER_SHADE, UI.PAPER_SHADE, UI.R_S, 0, 0)
			_edge = UI.box(UI.PAPER_SHADE, UI.INK, UI.R_S, 2, 0)
			_edge.draw_center = false

	func show_tex(t: Texture2D, fade := true) -> void:
		tex = t
		if fade and is_inside_tree():
			create_tween().tween_method(_fade, 0.0, 1.0, FADE)
		else:
			_fade(1.0)

	## Web: a pack of pictures came (core/artpack.gd).
	func art_ready(_code: String) -> void:
		if ArtPack.away(art):
			return
		remove_from_group("art_listeners")
		var t: Texture2D = load("res://src/ui/hub_parts.gd").art_tex(art, int(custom_minimum_size.x), int(custom_minimum_size.y), focus)
		if t != null:
			show_tex(t, false)

	func _fade(v: float) -> void:
		_a = v
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if _a < 1.0:
			draw_style_box(_shade, r)
			var ic: Texture2D = UI.icon_tex(kind, 56, UI.INK_SOFT)
			if ic != null:
				draw_texture_rect(ic, Rect2((size - Vector2(56, 56)) * 0.5, Vector2(56, 56)), false)
		if tex != null and _a > 0.0:
			draw_texture_rect(tex, r, false, Color(1, 1, 1, _a))
		draw_style_box(_edge, r)


static func art_frame(size: Vector2, art: Array = [], tone := "") -> ArtFrame:
	var f := ArtFrame.new()
	f.custom_minimum_size = size
	f.size = size
	f.kind = TONE_ICONS.get(tone, "book")
	if art.size() == 2:
		f.art = art[0]
		f.focus = art[1]
	return f


## Cut a frame's picture now and fade it in; a missing file leaves the shaded plate.
static func load_art(f: ArtFrame) -> void:
	if f.tex != null or f.art == "":
		return
	if ArtPack.away(f.art):
		f.add_to_group("art_listeners")
	var t := art_tex(f.art, int(f.custom_minimum_size.x), int(f.custom_minimum_size.y), f.focus)
	if t != null:
		f.show_tex(t)


## Cut one picture per frame, in the given order. Freed frames are skipped, so a screen may leave half-way.
## Pictures cut earlier in this run are there from the first frame.
static func bake_all(tree: SceneTree, frames: Array) -> void:
	var todo: Array = []
	for f: ArtFrame in frames:
		var key := _art_key(f.art, int(f.custom_minimum_size.x), int(f.custom_minimum_size.y), f.focus)
		if _art.has(key):
			f.show_tex(_art[key], false)
		else:
			todo.append(f)
	for f: Variant in todo:
		await tree.process_frame
		if is_instance_valid(f):
			load_art(f)


# ---- carved blocks -----------------------------------------------------------------------------

static func _line(size: int) -> float:
	return ceilf(UI.FONT_STRONG.get_height(UI.fs(size)))


static func _style(kind: String, tone: String, open: bool, m: Vector4) -> Dictionary:
	var key := "%s|%s|%d|%s|%d|%d" % [kind, tone, UI.fs(UI.T_BODY), open, int(m.x), int(m.w)]
	if _boxes.has(key):
		return _boxes[key]
	var face: Color = FACES.get(tone, UI.PAPER_DARK)
	var side := face.darkened(0.18)
	var edge := UI.RED if open else UI.INK
	var kw := 4 if open else 3
	var pressed := _box(UI.INDIGO, Color.TRANSPARENT, UI.INK, 3, m, true)
	var focus: StyleBox = UI.SKIN.ring()
	if focus == null:
		focus = UI.box(Color.TRANSPARENT, UI.GOLD, UI.R_L, 4, 0)
	var d := {
		"normal": _box(face, side, edge, kw, m),
		"hover": _box(UI.GOLD_LIGHT, UI.GOLD_LIGHT.darkened(0.18), edge, kw, m),
		"pressed": pressed, "hover_pressed": pressed, "focus": focus,
	}
	_boxes[key] = d
	return d


## Margins: x left, y top, z right, w bottom. The label of a pressed block follows the face down.
static func _box(face: Color, side: Color, edge: Color, kw: int, m: Vector4, sunk := false) -> StyleBox:
	var s: StyleBox = UI.SKIN.block(face, side, edge, kw, sunk)
	if s == null:
		var f := UI.box(face, edge, UI.R_L, kw, 0)
		if side.a > 0.0:
			f.shadow_color = side
			f.shadow_size = 1
			f.shadow_offset = Vector2(0, 4)
		s = f
	var dy := SINK if sunk else 0.0
	s.content_margin_left = m.x
	s.content_margin_top = m.y + dy
	s.content_margin_right = m.z
	s.content_margin_bottom = m.w - dy
	return s


## A real UI.button with a tone face and an `over` layer for sub-lines and marks (none of them take input).
## kind: "tile", "shelf" or "entry"; `left` is the text inset (shelves leave room for the picture).
static func block(kind: String, title: String, tone: String, cb: Callable, h: float, left := 14.0) -> Button:
	var title_size := UI.T_BODY if kind == "entry" else UI.T_H3
	var cap := _line(UI.T_CAPTION)
	var m := Vector4(left, 6, 14, 6)
	var text_h := _line(title_size)
	match kind:
		"tile":
			m = Vector4(left, 8, 14 + COIN, cap + 12)
			text_h = maxf(text_h, 40.0)
		"shelf":
			m = Vector4(left, 10, 48, cap + maxf(cap, 20.0) + 22)
	var b := UI.button(title, cb, Vector2(0, maxf(h, ceilf(m.y + text_h + m.w))))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", UI.fs(title_size))
	for st: Array in [["", UI.INK], ["_focus", UI.INK], ["_hover", UI.RED_DEEP], ["_pressed", UI.PAPER_LIGHT], ["_hover_pressed", UI.PAPER_LIGHT]]:
		b.add_theme_color_override("font%s_color" % st[0], st[1])
		b.add_theme_color_override("icon%s_color" % ("_normal" if st[0] == "" else st[0]), st[1])
	b.set_meta("hub", {"kind": kind, "tone": tone, "margins": m, "open": false, "down": false, "ink": []})
	_dress(b)
	var over := Control.new()
	over.name = "over"
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(over)
	b.add_child(over)
	# Follow what is really drawn: a scroll drag that cancels the press sends no button_up.
	b.draw.connect(_sync_press.bind(b))
	return b


static func _dress(b: Button) -> void:
	var d: Dictionary = b.get_meta("hub")
	var set_: Dictionary = _style(d.kind, d.tone, d.open, d.margins)
	for k: String in set_:
		b.add_theme_stylebox_override(k, set_[k])


static func _sync_press(b: Button) -> void:
	var d: Dictionary = b.get_meta("hub")
	var down := b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
	if down == bool(d.down):
		return
	d.down = down
	var over: Control = b.get_node("over")
	over.offset_top = SINK if down else 0.0
	over.offset_bottom = over.offset_top
	for pair: Array in d.ink:
		var c: Color = UI.PAPER_LIGHT if down else pair[1]
		if pair[0] is Label:
			(pair[0] as Label).add_theme_color_override("font_color", c)
		else:
			(pair[0] as Control).self_modulate = c


static func _over(b: Button) -> Control:
	return b.get_node("over")


## One caption line inside a block, `up` units above its bottom edge.
static func _sub(b: Button, text: String, color: Color, left: float, right: float, up: float) -> Label:
	if ACCESS.high_contrast():
		color = UI.INK
	var l := UI.label(text, UI.T_CAPTION, color, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_left = left
	l.offset_right = -right
	l.offset_bottom = -up
	l.offset_top = -up - _line(UI.T_CAPTION)
	_over(b).add_child(l)
	(b.get_meta("hub").ink as Array).append([l, color])
	return l


## The small gold coin that says "tried".
static func coin(size := COIN) -> Control:
	var t: Texture2D = UI.SKIN.coin(int(size))
	if t == null:
		return UI.icon("coin", size)
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func _add_coin(b: Button, preset: Control.LayoutPreset) -> void:
	var c := coin()
	c.name = "coin"
	_over(b).add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = -10 - COIN
	c.offset_right = -10
	c.offset_top = 10.0 if preset == Control.PRESET_TOP_RIGHT else -COIN * 0.5
	c.offset_bottom = c.offset_top + COIN


## Favourite: icon and title, one caption line, coin once tried. `desc` in full is the usage hint.
static func tile(title: String, desc: String, route: String, tone: String, cb: Callable, tried := false) -> Button:
	var b := block("tile", title, tone, cb, TILE_H)
	b.icon = UI.icon_tex(str(ICONS.get(route, TONE_ICONS.get(tone, "book"))), 40, Color.WHITE)
	b.add_theme_constant_override("icon_max_width", 40)
	b.add_theme_constant_override("h_separation", 10)
	b.set_meta("tip", desc)
	b.set_meta("caption", _sub(b, desc, UI.INK_SOFT, 14, 14, 9))
	if tried:
		_add_coin(b, Control.PRESET_TOP_RIGHT)
	return b


## Tiles of one row, each `w` wide: when a caption needs a second line, all of them make room, so the row stays level.
static func level(row: Array, w: float) -> void:
	var cap := _line(UI.T_CAPTION)
	var lines := 1
	for b: Button in row:
		var l: Label = b.get_meta("caption")
		if l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > w - 28.0:
			lines = 2
	for b: Button in row:
		var d: Dictionary = b.get_meta("hub")
		var m: Vector4 = d.margins
		var foot := cap * lines + 12.0
		if is_equal_approx(m.w, foot):
			continue
		b.custom_minimum_size.y += foot - m.w
		d.margins = Vector4(m.x, m.y, m.z, foot)
		_dress(b)
		var l: Label = b.get_meta("caption")
		l.add_theme_constant_override("line_spacing", 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if lines > 1 else TextServer.AUTOWRAP_OFF
		l.max_lines_visible = lines
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.offset_top = l.offset_bottom - cap * lines


## One activity in an open tray, or with a caption (where it lives) in the search results.
static func entry(title: String, tone: String, cb: Callable, tried := false, caption := "") -> Button:
	var b := block("entry", title, tone, cb, ENTRY_H)
	if caption != "":
		var e: Dictionary = b.get_meta("hub")
		var cap := _line(UI.T_CAPTION)
		e.kind = "entry_found"
		e.margins = Vector4(14, 8, 18 + COIN, cap + 12)
		b.custom_minimum_size.y = maxf(ENTRY_H, 8.0 + _line(UI.T_BODY) + cap + 14.0)
		_dress(b)
		_sub(b, caption, UI.INK_SOFT, 14, 18 + COIN, 9)
		if tried:
			_add_coin(b, Control.PRESET_CENTER_RIGHT)
	elif tried:
		var d: Dictionary = b.get_meta("hub")
		d.kind = "entry_tried"
		d.margins = Vector4(14, 6, 18 + COIN, 6)
		_dress(b)
		_add_coin(b, Control.PRESET_CENTER_RIGHT)
	return b


## Head of a group: picture, name, teaser line, "tried" line with a bar, chevron. Then use set_open / set_progress;
## the picture is `art_of(b)`. `id` is a key of ART, `teaser` the names of the first entries.
static func shelf_card(id: String, title: String, teaser: String, tone: String, cb: Callable, done := 0, total := 0, wide := false) -> Button:
	var pic := Vector2(198, 132) if wide else Vector2(150, 100)
	var left := 12.0 + pic.x + 12.0
	var b := block("shelf", title, tone, cb, maxf(SHELF_H, pic.y + 24.0), left)
	var over := _over(b)
	var f := art_frame(pic, ART.get(id, []), tone)
	f.position = Vector2(12, 12)
	over.add_child(f)
	b.set_meta("art", f)
	var cap := _line(UI.T_CAPTION)
	var row := maxf(cap, 20.0)
	_sub(b, teaser, UI.INK_SOFT, left, 14, 12 + row + 6)
	var l := _sub(b, "", UI.INK, left, 14, 12 + (row - cap) * 0.5)
	l.add_theme_font_override("font", UI.FONT_STRONG if not ACCESS.dyslexia() else ACCESS.font(UI.FONT_STRONG, "strong"))
	b.set_meta("count", l)
	var chev := Control.new()
	chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chev.self_modulate = UI.INK
	chev.draw.connect(func(): chev.draw_polyline(PackedVector2Array([Vector2(9, 5), Vector2(16, 12), Vector2(9, 19)]), Color.WHITE, 3.0, true))
	over.add_child(chev)
	chev.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chev.offset_left = -38
	chev.offset_right = -14
	chev.offset_top = 14
	chev.offset_bottom = 38
	chev.pivot_offset = Vector2(12, 12)
	(b.get_meta("hub").ink as Array).append([chev, UI.INK])
	b.set_meta("chevron", chev)
	set_progress(b, done, total)
	return b


static func art_of(b: Control) -> ArtFrame:
	return b.get_meta("art") if b.has_meta("art") else null


## Ends the move a part is still making, so an older target cannot overwrite the new one.
static func _stop(c: Control) -> void:
	if c.has_meta("run"):
		(c.get_meta("run") as Tween).kill()
		c.remove_meta("run")


## Open: red keyline and the chevron points down.
static func set_open(b: Button, on: bool) -> void:
	var d: Dictionary = b.get_meta("hub")
	if bool(d.open) == on:
		return
	d.open = on
	_dress(b)
	var chev: Control = b.get_meta("chevron")
	_stop(chev)
	var to := PI * 0.5 if on else 0.0
	if b.is_inside_tree() and not ACCESS.reduce_motion():
		var tw := chev.create_tween()
		tw.tween_property(chev, "rotation", to, UI.T_FAST)
		chev.set_meta("run", tw)
	else:
		chev.rotation = to


## "Tried 3 of 15" text; safe when the translation has no numbers in it.
static func tried_text(done: int, total: int) -> String:
	var s := Loc.t("hub_tried")
	return s % [done, total] if s.count("%d") == 2 else "%d/%d" % [done, total]


## Numbers and bar of a shelf card; jade while going, gold when full. `count_up` lets the bar run from its old value.
static func set_progress(b: Button, done: int, total: int, count_up := false) -> void:
	var l: Label = b.get_meta("count")
	l.text = tried_text(done, total)
	var left: float = (b.get_meta("hub").margins as Vector4).x
	# wide enough for two-digit numbers, so all the bars start on one line
	var w := ceilf(UI.FONT_STRONG.get_string_size(tried_text(88, 88), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(UI.T_CAPTION)).x) + 4.0
	l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT, true)
	l.offset_left = left
	l.offset_right = left + maxf(130.0, w)
	var full := total > 0 and done >= total
	var old: ProgressBar = b.get_meta("bar") if b.has_meta("bar") else null
	var from := old.value if old != null else 0.0
	if old == null or bool(old.get_meta("full")) != full:
		if old != null:
			old.queue_free()
		var p := UI.bar("gold" if full else "jade", 20)
		p.set_meta("full", full)
		p.show_percentage = false
		p.add_theme_stylebox_override("background", UI.PARTS._bar_box(UI.PAPER_LIGHT, UI.INK))  # an empty bar on a wash stays clean
		_over(b).add_child(p)
		p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		p.offset_left = l.offset_right + 8
		p.offset_right = -16
		var row := maxf(_line(UI.T_CAPTION), 20.0)
		p.offset_bottom = -12 - (row - 20.0) * 0.5
		p.offset_top = p.offset_bottom - 20
		b.set_meta("bar", p)
		old = p
	_stop(old)
	old.max_value = maxi(total, 1)
	old.step = 0.01
	if count_up and b.is_inside_tree() and not ACCESS.reduce_motion():
		old.value = from
		var tw := old.create_tween()
		tw.tween_property(old, "value", float(done), UI.T_SLOW)
		old.set_meta("run", tw)
	else:
		old.value = done


# ---- other parts -------------------------------------------------------------------------------

## Filter chip; kind "" for the plain "All" chip. `on` marks the current one.
static func chip(kind: String, text: String, tone: String, cb: Callable, on := false) -> Button:
	var b := UI.button(text, cb, Vector2(96, 56)) if kind == "" else UI.button_icon(kind, text, cb, Vector2(96, 56))
	if tone != "":
		UI.tone(b, tone)
	if on:
		UI.selected(b, true)
	return b


## Column title: icon, word, and a rule in the column's colour. Not pressable.
static func column_head(text: String, tone: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UI.S2)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic: Texture2D = UI.icon_tex(TONE_ICONS.get(tone, "book"), 28)
	if ic != null:
		var r := TextureRect.new()
		r.texture = ic
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(28, 28)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(r)
	var l := UI.label(text, UI.T_H3, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_font_override("font", ACCESS.font(UI.FONT_STRONG, "strong"))
	h.add_child(l)
	var line := ColorRect.new()
	line.color = RULES.get(tone, UI.INK)
	line.custom_minimum_size = Vector2(24, 4)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(line)
	return h


## Today's pick. `item` = {label_key, route, minutes, type}; `shelf` = its shelf id, "" for a favourite.
## The call to action is get_meta("cta") (the screen's only UI.primary), the picture is art_of(card).
## `alone`: nothing stands beside the card, so a scene is shown as a panorama (portraits keep their shape).
static func featured_card(item: Dictionary, shelf: String, tone: String, cb: Callable, fresh := true, wide := false, alone := false) -> PanelContainer:
	var pic := Vector2(330, 220) if wide else Vector2(300, 200)
	var art := featured_art(shelf, tone)
	if alone and art[1] == WHOLE:
		pic.x = pic.y * 2.2
	var f := art_frame(pic, art, tone)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if fresh:
		var s := UI.seal(Loc.t("hub_seal_new"), 64, UI.RED)
		s.name = "seal"
		s.position = Vector2(-10, -10)
		f.add_child(s)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UI.S1)
	var over_title := UI.label(Loc.t("gp_result"), UI.T_CAPTION, UI.INDIGO)
	over_title.add_theme_font_override("font", ACCESS.font(UI.FONT_STRONG, "strong"))
	col.add_child(over_title)
	var name_ := UI.misprint(UI.heading(Loc.t(str(item.get("label_key", ""))), UI.T_H2))
	if alone:  # nothing beside it: the name may carry the row
		name_.add_theme_font_size_override("font_size", 34)
	col.add_child(name_)
	var dkey := "gp_d_" + str(item.get("route", ""))
	var desc := Loc.t(dkey)
	if desc != "" and desc != dkey:
		var d := UI.label(desc, UI.T_BODY)
		d.max_lines_visible = 2
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		col.add_child(d)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var tags := HFlowContainer.new()  # wraps when large text needs the room
	tags.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tags.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tags.add_theme_constant_override("h_separation", UI.S2)
	tags.add_theme_constant_override("v_separation", UI.S1)
	if int(item.get("minutes", 0)) > 0:
		tags.add_child(UI.badge(Loc.t("gp_min") % int(item.minutes), "gold"))
	if str(item.get("type", "")) != "":
		tags.add_child(UI.badge(Loc.t("gp_type_" + str(item.type)), "indigo"))
	row.add_child(tags)
	var cta := UI.primary(UI.button_icon("play", Loc.t("gp_play"), cb, Vector2(220, 64)))
	cta.add_theme_font_size_override("font_size", 28)
	cta.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(cta)
	row.custom_minimum_size.y = 72  # the button stands 8 up: its side band and focus ring keep off the card's edge
	col.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UI.S5 if alone else UI.S4)
	h.add_child(f)
	h.add_child(col)
	var card := UI.card(h)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.set_meta("cta", cta)
	card.set_meta("art", f)
	return card
