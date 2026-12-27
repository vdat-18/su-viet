extends Control
## Tìm điểm khác (spot the difference) made from the episode illustrations. Two pictures side by side;
## tapping either one on a difference rings and numbers it. A wrong tap costs nothing.
## Args: back (default "minigames"), episode (id), art (art key), seed (int).
## Reads Save only; never writes it.

const Shell := preload("res://src/ui/game_shell.gd")
const Gen := preload("res://src/core/spotdiff_gen.gd")
const Gallery := preload("res://src/core/gallery_index.gd")
const PIC_W := 592           # on-screen width of one picture; the art is scaled to this before editing
const MIN_HIT := 44.0        # smallest tap radius in logical pixels (about 48 px across on a 844x390 phone)
const HIT_SLACK := 1.25
const MAT := 8.0             # paper edge around a picture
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
		var k := maxf(minf((size.x - 2.0 * MAT) / s.x, (size.y - 2.0 * MAT) / s.y), 0.0)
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
		draw_rect(Rect2(a.position + Vector2(MAT, MAT) * 0.5, a.size + Vector2(MAT, MAT)), Color(UI.RED, 0.45))  # a print on its mat, red plate behind
		draw_rect(a.grow(MAT), UI.PAPER_LIGHT)
		draw_rect(a.grow(MAT), UI.INK, false, 3.0)
		draw_texture_rect(tex, a, false)
		draw_rect(a, UI.INK, false, 2.0)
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
var _msg_ok: Control
var _story: ScrollContainer  # holds _caption; shown when the picture is solved
var _hint_btn: Button
var _new_btn: Button
var _next_btn: Button        # the same as _new_btn, in red, once the picture is solved
var _caption: VBoxContainer
var _spots: Array = []
var _found: Array = []       # indexes into _spots, in the order found
var _hinted := -1
var _ep: Dictionary = {}
var _art := ""
var _rough := false          # web: the round is on the blurred copy of a picture still to come
var _again: Array = []       # [episode, picture] to play once more


func _ready() -> void:
	add_to_group("art_listeners")
	_rng.randomize()
	var content := Shell.open(self, Loc.t("sd_title"), str(args.get("back", "minigames")), {"help": Shell.steps([Loc.t("sd_intro")])})
	_count = Shell.stat(content, "count", "search", 48)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.size_flags_stretch_ratio = 3.0
	content.add_child(row)
	for i in 2:
		var p := Pic.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, PIC_W * 2.0 / 3.0 - 40.0 if get_viewport_rect().size.y >= 600.0 else 110.0)
		p.tapped.connect(tap)
		p.focus_mode = Control.FOCUS_ALL
		p.aimed.connect(func(at: Vector2):  # the aim shows on both pictures, like the marks
			for q in _pics:
				q.cursor = at
				q.queue_redraw())
		row.add_child(p)
		_pics.append(p)

	# under the pictures: what to do, then what the picture shows; the buttons stand to the right
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.S4)
	foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(foot)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", UI.S1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UI.S2)
	words.add_child(line)
	_msg_ok = UI.mark("ok")
	_msg_ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_msg_ok)
	_msg = UI.heading("", UI.T_BODY, UI.INK)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_msg)
	_story = ScrollContainer.new()
	_story.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	words.add_child(_story)
	_caption = VBoxContainer.new()
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption.add_theme_constant_override("separation", 2)
	_story.add_child(_caption)
	var card := UI.card(words)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(card)
	var acts := VBoxContainer.new()
	acts.add_theme_constant_override("separation", UI.S2)
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(acts)
	_hint_btn = UI.button_icon("search", Loc.t("sd_hint"), func(): give_hint(), Vector2(210, 60))
	acts.add_child(_hint_btn)
	_new_btn = UI.button_icon("replay", Loc.t("sd_new"), func(): new_game(), Vector2(210, 60))
	acts.add_child(_new_btn)
	_next_btn = UI.primary(UI.button_icon("next", Loc.t("sd_new"), func(): new_game(), Vector2(210, 60)))
	acts.add_child(_next_btn)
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
	var near := choices.filter(func(c): return not ArtPack.away(c[1]))  # web: pictures that are already here first
	if not near.is_empty():
		choices = near
	if not _again.is_empty():
		choices = [_again]
	var pick: Array = choices[_rng.randi_range(0, choices.size() - 1)] if not choices.is_empty() else [{}, ""]
	_ep = pick[0]
	_art = pick[1]
	_rough = ArtPack.away(_art)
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
	var from_next := _next_btn.has_focus()
	_solved(false)
	if from_next:
		_new_btn.grab_focus()
	Shell.cheer(self, null, "")
	_refresh()


## Web: a pack of pictures came (core/artpack.gd). A round on the blurred copy starts again with the real picture.
func art_ready(_code: String) -> void:
	if _rough and _found.is_empty() and not ArtPack.away(_art):
		_again = [_ep, _art]
		new_game()
		_again = []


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
	Shell.bump(_count)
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


## Playing: Hint and a quiet way to another picture. Solved: the next picture is the one red button.
func _solved(on: bool) -> void:
	_msg_ok.visible = on
	_story.visible = on
	_msg.add_theme_color_override("font_color", UI.GREEN if on else UI.INK)
	_new_btn.visible = not on
	_next_btn.visible = on


func _win() -> void:
	_msg.text = Loc.t("sd_win") % _spots.size()
	_hint_btn.disabled = true
	_solved(true)
	if is_inside_tree():
		_next_btn.grab_focus()
	Sfx.play("win")
	_caption.add_child(UI.heading(Loc.pick(_ep.get("title", "")), UI.T_H3))
	var body := UI.rich(Loc.both(_ep.get("blurb", {})), UI.T_CAPTION)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger on the words scrolls them
	_caption.add_child(body)
	Shell.cheer(self, _pics[1], Shell.tier(true, false, -1, 0))
