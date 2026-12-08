extends Control
## Tìm điểm khác (spot the difference) made from the episode illustrations. Two pictures side by side;
## tapping either one on a difference rings and numbers it. A wrong tap costs nothing.
## Args: back (default "minigames"), episode (id), art (art key), seed (int).
## Reads Save only; never writes it.

const Gen := preload("res://src/core/spotdiff_gen.gd")
const Gallery := preload("res://src/core/gallery_index.gd")
const PIC_W := 592           # on-screen width of one picture; the art is scaled to this before editing
const MIN_HIT := 44.0        # smallest tap radius in logical pixels (about 48 px across on a 844x390 phone)
const HIT_SLACK := 1.25
const STEP := 24.0           # image pixels per arrow press, under the smallest hit radius


## One picture with the markers drawn on top. Positions are in image pixels.
class Pic:
	extends Control
	signal tapped(at: Vector2)
	var tex: Texture2D
	var marks: Array = []        # {pos, r, n}
	var hint: Dictionary = {}    # {pos, r}
	var miss := Vector2(-1, -1)
	var cursor := Vector2(-1, -1)  # keyboard / gamepad aim; hidden until an arrow or accept is pressed

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_exited.connect(func(): aim(Vector2(-1, -1)))
		resized.connect(queue_redraw)

	## Where the picture sits inside the control (aspect kept).
	func area() -> Rect2:
		if tex == null:
			return Rect2()
		var s := tex.get_size()
		var k := minf(size.x / s.x, size.y / s.y)
		return Rect2((size - s * k) * 0.5, s * k)

	signal aimed(at: Vector2)

	func aim(at: Vector2) -> void:
		aimed.emit(at)

	## Arrows move the aim, accept taps it; at an edge the arrow is left alone so focus can move on.
	func _key(ev: InputEvent) -> void:
		if tex == null:
			return
		var dir := Vector2.ZERO
		for a: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if ev.is_action_pressed(a[0], true):
				dir = a[1]
		var accept := ev.is_action_pressed("ui_accept")
		if dir == Vector2.ZERO and not accept:
			return
		var s := tex.get_size()
		if cursor.x < 0:
			aim(s * 0.5)
		elif accept:
			tapped.emit(cursor)
		else:
			var to := (cursor + dir * STEP).clamp(Vector2.ZERO, s)
			if to == cursor:
				return
			aim(to)
		accept_event()

	func _gui_input(ev: InputEvent) -> void:  # touch arrives as an emulated mouse click
		if ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			_key(ev)
			return
		var m := ev as InputEventMouseButton
		if m and m.pressed and m.button_index == MOUSE_BUTTON_LEFT and area().has_point(m.position):
			accept_event()
			tapped.emit((m.position - area().position) / (area().size.x / tex.get_width()))

	func _draw() -> void:
		if tex == null:
			return
		var a := area()
		var k := a.size.x / tex.get_width()
		draw_texture_rect(tex, a, false)
		draw_rect(a, UI.INK, false, 3.0)
		for m: Dictionary in marks:
			var p: Vector2 = a.position + (m["pos"] as Vector2) * k
			var r: float = float(m["r"]) * k + 4.0
			draw_arc(p, r, 0.0, TAU, 48, UI.INK, 8.0, true)
			draw_arc(p, r, 0.0, TAU, 48, UI.PAPER, 4.0, true)
			var b := (p + Vector2(r, -r) * 0.72).clamp(a.position + Vector2(17, 17), a.end - Vector2(17, 17))
			draw_circle(b, 16.0, UI.INK)
			draw_string(UI.FONT_STRONG, b + Vector2(-16, 8), str(m["n"]), HORIZONTAL_ALIGNMENT_CENTER, 32, 22, UI.PAPER)
		if not hint.is_empty():
			var p: Vector2 = a.position + (hint["pos"] as Vector2) * k
			var r: float = float(hint["r"]) * k + 10.0
			for i in 12:  # dashed ring: told apart from a found mark by shape
				draw_arc(p, r, TAU * i / 12.0, TAU * (i + 0.6) / 12.0, 6, UI.INK, 12.0, true)
				draw_arc(p, r, TAU * i / 12.0, TAU * (i + 0.6) / 12.0, 6, UI.RED, 7.0, true)
		if miss.x >= 0:
			var p: Vector2 = a.position + miss * k
			draw_arc(p, 12.0, 0.0, TAU, 24, Color(UI.INK, 0.8), 5.0, true)
			draw_arc(p, 12.0, 0.0, TAU, 24, Color(UI.PAPER, 0.9), 2.0, true)
		if cursor.x >= 0:
			var p: Vector2 = a.position + cursor * k
			for pass_: Array in [[UI.INK, 7.0], [UI.PAPER, 3.0]]:
				draw_arc(p, 18.0, 0.0, TAU, 32, pass_[0], pass_[1], true)
				for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					draw_line(p + d * 10.0, p + d * 28.0, pass_[0], pass_[1])


var args: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _pics: Array[Pic] = []
var _count: Label
var _msg: Label
var _hint_btn: Button
var _caption: VBoxContainer
var _spots: Array = []
var _found: Array = []       # indexes into _spots, in the order found
var _hinted := -1
var _ep: Dictionary = {}
var _art := ""


func _ready() -> void:
	_rng.randomize()
	var content := UI.page(self, Loc.t("sd_title"), str(args.get("back", "minigames")))
	content.add_theme_constant_override("separation", 8)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	content.add_child(bar)
	_count = UI.label("", 30, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_count.custom_minimum_size = Vector2(80, 0)
	bar.add_child(_count)
	_msg = UI.label("", 20)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_msg)
	_hint_btn = UI.button(Loc.t("sd_hint"), func(): give_hint(), Vector2(140, 60))
	bar.add_child(_hint_btn)
	bar.add_child(UI.primary(UI.button(Loc.t("sd_new"), func(): new_game(), Vector2(170, 60))))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	for i in 2:
		var p := Pic.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, PIC_W * 2.0 / 3.0)
		p.tapped.connect(tap)
		p.focus_mode = Control.FOCUS_ALL
		p.aimed.connect(func(at: Vector2):  # the aim shows on both pictures, like the marks
			for q in _pics:
				q.cursor = at
				q.queue_redraw())
		row.add_child(p)
		_pics.append(p)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_caption = VBoxContainer.new()
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_caption)
	new_game(true)


## [episode, art key] pairs: finished episodes only (no story spoilers), else the first episode.
static func pool() -> Array:
	var done: Array = Data.episodes.filter(func(e): return Save.episode_done(str(e["id"])))
	if done.is_empty() and not Data.episodes.is_empty():
		done = [Data.episodes[0]]
	var out: Array = []
	for e: Dictionary in done:
		for key in art_keys(e):
			out.append([e, key])
	return out


static func art_keys(e: Dictionary) -> Array:
	var keys: Array = []
	var art: Dictionary = e.get("art", {})
	var all: Array = [art.get("card", ""), art.get("bg", "")]
	for part: String in ["intro", "outro"]:
		for b: Dictionary in e.get(part, []):
			all.append(b.get("art", ""))
	for k: Variant in all:
		if not keys.has(str(k)) and Gallery.has_art(str(k)):
			keys.append(str(k))
	return keys


## The art as a small plain Image (scaled first, so the editing stays quick on the web). Null if unreadable.
static func load_picture(key: String) -> Image:
	var tex: Texture2D = Fx.tex(key)
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		return null
	if img.is_compressed() and img.decompress() != OK:
		return null
	img.clear_mipmaps()
	var h := roundi(float(PIC_W) * img.get_height() / img.get_width())
	img.resize(PIC_W, h, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGBA8)
	return img


func new_game(first: bool = false) -> void:
	var choices := pool()
	var wanted := Data.episode(str(args.get("episode", "")))
	if not wanted.is_empty():
		choices = art_keys(wanted).map(func(k): return [wanted, k])
	if choices.size() > 1:
		choices = choices.filter(func(c): return c[1] != _art)
	var pick: Array = choices[_rng.randi_range(0, choices.size() - 1)] if not choices.is_empty() else [{}, ""]
	_ep = pick[0]
	_art = pick[1]
	if first and args.has("art"):
		_art = str(args["art"])
	var seed_value: int = int(args["seed"]) if first and args.has("seed") else int(_rng.randi())
	_spots = []
	_found = []
	_hinted = -1
	for p in _pics:
		p.miss = Vector2(-1, -1)
		p.cursor = Vector2(-1, -1)
	for ch in _caption.get_children():
		_caption.remove_child(ch)
		ch.queue_free()
	var img := load_picture(_art) if _art != "" else null
	var made: Dictionary = Gen.make(img, seed_value) if img else {}
	_spots = made.get("spots", [])
	_pics[0].tex = ImageTexture.create_from_image(img) if img else null
	_pics[1].tex = ImageTexture.create_from_image(made["image"]) if img else null
	_msg.text = Loc.t("sd_intro") if img else Loc.t("sd_empty")
	_hint_btn.disabled = _spots.is_empty()
	_refresh()


## A tap at `at` (image pixels) on either picture. Returns true when it marked a new difference.
func tap(at: Vector2) -> bool:
	if _spots.is_empty() or _found.size() >= _spots.size():
		return false
	var best := -1
	var best_d := INF
	var area := _pics[0].area()
	var k := area.size.x / _pics[0].tex.get_width() if area.size.x > 0 else 1.0
	for i in _spots.size():
		var d := at.distance_to(_centre(i))
		if d <= maxf(float(_spots[i]["r"]) * HIT_SLACK, MIN_HIT / k) and d < best_d:
			best = i
			best_d = d
	for p in _pics:
		p.miss = Vector2(-1, -1)
	if best < 0:
		for p in _pics:
			p.miss = at
		_msg.text = Loc.t("sd_miss")
		_refresh()
		return false
	if _found.has(best):
		_msg.text = Loc.t("sd_again")
		_refresh()
		return false
	_found.append(best)
	if _hinted == best:
		_hinted = -1
	_msg.text = Loc.t("sd_found")
	Sfx.play("good")
	_refresh()
	if _found.size() >= _spots.size():
		_win()
	return true


func give_hint() -> void:
	for i in _spots.size():
		if not _found.has(i):
			_hinted = i
			_msg.text = Loc.t("sd_hinted")
			_refresh()
			return


func _centre(i: int) -> Vector2:
	return Vector2(_spots[i]["x"], _spots[i]["y"])


func _refresh() -> void:
	var marks: Array = []
	for n in _found.size():
		marks.append({"pos": _centre(_found[n]), "r": _spots[_found[n]]["r"], "n": n + 1})
	for p in _pics:
		p.marks = marks
		p.hint = {} if _hinted < 0 else {"pos": _centre(_hinted), "r": _spots[_hinted]["r"]}
		p.queue_redraw()
	_count.text = "%d/%d" % [_found.size(), _spots.size()]


func _win() -> void:
	_msg.text = Loc.t("sd_win") % _spots.size()
	_hint_btn.disabled = true
	Sfx.play("win")
	_caption.add_child(UI.label(Loc.pick(_ep.get("title", "")), 22, UI.RED))
	var body := UI.rich(Loc.both(_ep.get("blurb", {})), 18)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption.add_child(body)
