extends Node2D
## Hidden evidence cache (a game mechanic): one per battlefield larger than the screen, at a spot seeded by the
## episode id. Dash through the faint glint to open it, then say how far one of this episode's codex cards can be
## trusted (the answer is the card's own `kind`). +10 merit, once per episode (Save "secrets": episode ids).
## Attached by run.gd (docs/modules.md). Hooks used: setup, update. Strings: ui/secrets.json, kind_* in ui.json.

const DrawKit := preload("res://src/game/draw_kit.gd")
const Access := preload("res://src/core/access.gd")

const MERIT := 10
const KINDS: Array[String] = ["true", "legend", "fiction"]
const OPEN_R := 36.0      # how close the dash has to pass
const HINT_R := 130.0     # walking this close says what to do, once
const MIN_FAR := 480.0    # from where the hero starts
const INSET := 70.0       # from the edges of the open ground


class Glint extends Node2D:
	func _draw() -> void:
		var gold := Color(1.0, 0.86, 0.45)
		DrawKit.disc(self, Vector2.ZERO, 16.0, Color(gold, 0.18))
		for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			draw_line(d * 3.0, d * 13.0, Color(gold, 0.9), 2.0)
		draw_circle(Vector2.ZERO, 3.0, Color(1.0, 0.97, 0.85))


var run = null
var spot := Vector2.INF       # INF = no cache in this battle
var card: Dictionary = {}
var glint: Node2D = null
var _prev := Vector2.ZERO
var _was_dash := false
var _prev2 := Vector2.INF     # the second hero (two players); INF = none last frame
var _was_dash2 := false
var _hinted := false
var _still := false
var _t := 0.0
var _opening := false
var _open_panel: Control = null  # the cache panel while it is up
var _big := 1.0               # font factor on phones and small windows, as in quiz_panel


func setup(r) -> void:
	run = r
	spot = Vector2.INF
	if run.WW <= 1280.0 and run.WH <= 720.0:  # the whole field is on screen: nothing can hide
		return
	var id := str(run.ep.get("id", ""))
	if id == "" or (Save.get_v("secrets", []) as Array).has(id):
		return
	card = pick_card(run.ep.get("codex", []), id)
	if card.is_empty():
		return
	_prev = run.player.position
	spot = find_spot(id, _prev)
	if spot == Vector2.INF:
		return
	_still = Access.reduce_motion()
	glint = Glint.new()
	glint.position = spot
	glint.modulate.a = 0.55
	add_child(glint)
	var under: Variant = run.get("layer_stakes")
	if under != null:  # on the ground, under the soldiers
		run.move_child(self, (under as Node).get_index())


## The same card every time for an episode; the label is picked first so "historical" does not always win.
static func pick_card(cards: Array, id: String) -> Dictionary:
	var by_kind := {}
	for c: Dictionary in cards:
		var k := str(c.get("kind", ""))
		if KINDS.has(k):
			if not by_kind.has(k):
				by_kind[k] = []
			by_kind[k].append(c)
	if by_kind.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + "/card")
	var kinds := KINDS.filter(func(k: String): return by_kind.has(k))
	var list: Array = by_kind[kinds[rng.randi() % kinds.size()]]
	return list[rng.randi() % list.size()]


## A seeded open spot the hero can walk to from `from`, away from it. INF when the field has none.
func find_spot(id: String, from: Vector2) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + "/cache")
	var area := Rect2(0, 0, run.WW, run.WH).grow(-INSET)
	area = area.intersection(Rect2(0, 110.0, run.WW, run.WH))  # clear of the HUD at the top edge
	var t = run.terrain
	if t == null:
		for i in 64:
			var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
			if p.distance_to(from) >= MIN_FAR:
				return p
		return Vector2.INF
	area = area.intersection((t._margins() as Rect2).grow(-INSET))
	# terrain.gd's own reachability grid: flood from the hero, keep the cells he can get to
	var cell: float = t.CELL
	var w := int(ceil(run.WW / cell))
	var h := int(ceil(run.WH / cell))
	var blocked: PackedByteArray = t._block_grid(cell, t.CLEAR)
	var dist: PackedInt32Array = t._bfs(blocked, w, h, t._free_cell(blocked, w, h, from), false)
	var open: Array[Vector2] = []
	for c in w * h:
		if dist[c] < 0 or blocked[c] == 1:
			continue
		var p := Vector2((c % w + 0.5) * cell, (c / w + 0.5) * cell)
		if area.has_point(p) and p.distance_to(from) >= MIN_FAR:
			open.append(p)
	return open[rng.randi() % open.size()] if not open.is_empty() else Vector2.INF


func update(delta: float) -> void:
	if spot == Vector2.INF:
		return
	var p: Vector2 = run.player.position
	var dashing: bool = run.dash_t > 0.0
	var through := (dashing or _was_dash) and _passes(_prev, p)
	through = _second_through() or through
	_prev = p
	_was_dash = dashing
	if not _still and glint != null:
		_t += delta
		glint.modulate.a = 0.5 + 0.3 * sin(_t * 2.6)
	if run.tut >= 0:
		return
	if through and not _opening:
		_opening = true
		_open.call_deferred()  # after this frame: a quiz or the end of the battle comes first
	elif not _hinted and minf(p.distance_squared_to(spot), _prev2.distance_squared_to(spot)) <= HINT_R * HINT_R:  # either hero
		_hinted = true
		run._float_text(spot + Vector2(0, -34), Loc.t("sec_hint"), UI.GOLD)


func _passes(a: Vector2, b: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(spot, a, b).distance_to(spot) <= OPEN_R


## The same dash test for the second hero of a two-player battle.
func _second_through() -> bool:
	var coop = run.get("coop")
	if coop == null or coop.unit == null or coop.unit.hp <= 0.0:
		_prev2 = Vector2.INF
		_was_dash2 = false
		return false
	var p: Vector2 = coop.unit.position
	var dashing: bool = coop.dash_t > 0.0
	var through := (dashing or _was_dash2) and _prev2 != Vector2.INF and _passes(_prev2, p)
	_prev2 = p
	_was_dash2 = dashing
	return through


func _open() -> void:
	_opening = false
	if spot == Vector2.INF or run.state != "play" or run.modal != null:
		return  # stays closed; dash through again
	spot = Vector2.INF
	if glint != null:
		glint.queue_free()
		glint = null
	var found: Array = (Save.get_v("secrets", []) as Array).duplicate()
	found.append(str(run.ep["id"]))
	Save.set_v("secrets", found)
	Save.add_merit(MERIT)
	Save.save()
	Sfx.play("upgrade")
	run._release_input()
	run.state = "pause"
	var m := _panel()
	m.z_index = run.MODAL_Z
	run.ui.add_child(m)
	run.modal = m
	_open_panel = m
	if run.bot:
		get_tree().create_timer(0.4).timeout.connect(func():
			answer(m, str(card["kind"]))
			get_tree().create_timer(0.3).timeout.connect(func(): close(m)))


func _fs(size: int) -> int:
	return roundi(size * _big)


func _rich(text: String, size: int, color: Color) -> RichTextLabel:
	var r := UI.rich("[color=#%s]%s[/color]" % [color.to_html(false), text], _fs(size))
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS  # a swipe on the card scrolls it
	return r


func _panel() -> Control:
	var compact: bool = bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available() or get_window().size.y < 500
	_big = maxf(1.0, 130.0 / UI.ACCESS.text_scale()) if compact else 1.0
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var pn := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.custom_minimum_size = Vector2(860 if _big == 1.0 else 1040, 0)
	vb.add_child(UI.label(Loc.t("sec_title"), _fs(30), UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("sec_merit") % MERIT, _fs(20), UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 250)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(_rich(Loc.both(card["title"]), 24, UI.INDIGO))
	text.add_child(_rich(Loc.both(card["body"]), 20, UI.INK))
	sc.add_child(text)
	vb.add_child(sc)
	var ask := UI.label(Loc.t("sec_ask"), _fs(22), UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(ask)
	var row := HBoxContainer.new()
	row.name = "Choices"
	row.add_theme_constant_override("separation", 10)
	for i in KINDS.size():
		var k := KINDS[i]
		var b := UI.button(Loc.t("kind_" + k), func(): answer(m, k))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var key := InputEventKey.new()
		key.keycode = (KEY_1 + i) as Key
		b.shortcut = Shortcut.new()
		b.shortcut.events = [key]
		b.shortcut_in_tooltip = false
		if _big > 1.0:
			b.add_theme_font_size_override("font_size", UI.fs(_fs(20)))
			b.custom_minimum_size.y = 72
		row.add_child(b)
	vb.add_child(row)
	pn.add_child(vb)
	c.add_child(pn)
	m.set_meta("box", vb)
	m.set_meta("row", row)
	m.set_meta("scroll", sc)
	m.set_meta("ask", ask)
	# keyboard / gamepad focus, a moment late: a player still tapping dash must not answer by accident
	var late: WeakRef = weakref(row)   # an answer before that frees the row, and a lambda that holds it reports an error
	get_tree().create_timer(0.8).timeout.connect(func():
		var r := late.get_ref() as Control
		if r != null and r.is_visible_in_tree():
			(r.get_child(0) as Button).grab_focus())
	return m


## Show whether `picked` matches the card's label and why; the card stays readable above.
func answer(m: Control, picked: String) -> void:
	if not is_instance_valid(m) or m.has_meta("picked"):
		return
	m.set_meta("picked", picked)
	var kind := str(card["kind"])
	var ok := picked == kind
	var vb: VBoxContainer = m.get_meta("box")
	var row: Control = m.get_meta("row")
	row.visible = false
	(m.get_meta("ask") as Control).visible = false
	(m.get_meta("scroll") as Control).custom_minimum_size.y = 180.0
	for b: Button in row.get_children():
		b.shortcut = null
	var verdict := Loc.t("sec_right" if ok else "sec_wrong") % Loc.t("kind_" + kind)
	vb.add_child(UI.label(verdict, _fs(22), UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_rich("[center]%s[/center]" % Loc.t("sec_why_" + kind), 20, UI.INK))  # body font, also when large
	if kind != "fiction":
		vb.add_child(UI.label(Loc.t("sec_source") % str(card.get("source", "")), _fs(16), Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	var done := UI.button(Loc.t("sec_close"), func(): close(m))
	vb.add_child(done)
	done.grab_focus.call_deferred()
	Sfx.play("upgrade" if ok else "hit")


## Up / down reads a long card; gamepad B / Esc leaves once answered.
func _input(event: InputEvent) -> void:
	var m := _open_panel
	if not is_instance_valid(m) or run.modal != m:
		return
	var step := 0
	if event.is_action_pressed("ui_down", true):
		step = 60
	elif event.is_action_pressed("ui_up", true):
		step = -60
	if step != 0:
		(m.get_meta("scroll") as ScrollContainer).scroll_vertical += step
		get_viewport().set_input_as_handled()
	elif m.has_meta("picked") and event.is_action_pressed("ui_cancel"):
		m.set_meta("cancel", true)
		get_viewport().set_input_as_handled()
	elif m.has_meta("cancel") and event.is_action_released("ui_cancel"):
		get_viewport().set_input_as_handled()
		close(m)  # on release: Esc is also "pause", which must see the panel on the frame it goes down


func close(m: Control) -> void:
	if not is_instance_valid(m) or run.modal != m:
		return
	_open_panel = null
	m.queue_free()
	run.modal = null
	run.state = "play"
