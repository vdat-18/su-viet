extends Control
## Pre-battle briefing: episode title, objective, side objective, a small map of the
## battlefield (terrain, hero start, place to defend, where the enemy comes from) and a
## formation choice for the allied troops. run.gd adds it to its HUD layer while
## run.state == "intro" (nothing moves), and starts the battle when done() fires.
##
## While the controls practice is still ahead, only the goal, the map, a short legend and Start show,
## and the hotkeys of the hidden buttons do nothing.
## Keys: 1 / 2 / 3 pick a formation, Enter or Space starts. Buttons are big for touch.
## The order (follow, line, ambush) matches the in-battle order keys 1 Follow / 2 Hold, so a
## key means the same thing before and during the battle.
## Dev: --brief=<ambush|line|follow> picks that formation by itself after a moment.

signal done(choice: String)

const StoryBridge := preload("res://src/core/story_bridge.gd")
const Diff := preload("res://src/core/difficulty.gd")
const CoopLogic := preload("res://src/core/coop_logic.gd")
const CHOICES := ["follow", "line", "ambush"]
## must match army.gd: it looks for a hiding place in rings up to this far from the hero
const AMBUSH_SEARCH := 720.0
## map colours per terrain zone (close to terrain.gd, a bit stronger so they read when small)
const ZONE_COL := {
	"forest": Color("3f7a5f"), "reeds": Color("a39a4a"), "grass": Color("6f8f3a"),
	"marsh": Color("4f5a2e"), "river": Color("4f8f9a"), "sandbar": Color("ecd59a"),
	"stakes": Color("7a4a26"), "trench": Color("a86a3c"), "road": Color("d9b77a"),
}
const SOLID_COL := {"wall": Color("6b5a4a"), "palisade": Color("7a4a26"), "rampart": Color("8a6a4a"),
	"rock": Color("7d8fa6"), "hut": Color("8a5a32"), "tree": Color("2f5233")}

var run
var choice := "follow"
var has_army := false
var simple := false                 # first battle: controls practice still ahead
var can_ambush := false
var hide_spot := Vector2.INF       # nearest hidden spot (forest / reeds / tall grass), same search as army.gd
var face := Vector2.RIGHT          # where the enemy comes from, seen from the hero's start
var _go: Button = null
var _btns: Dictionary = {}         # choice -> Button
var _desc: Label
var _map: Control
var _pan: Control
var _closed := false
var _goal_btns: Dictionary = {}    # offered goal kind ("dodge", ... or the episode goal) -> Button
var _legend_text: RichTextLabel = null


class MapView extends Control:
	## Draws the whole battlefield scaled into this control.
	var b                          # the briefing node
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var run = b.run
		var k := minf(size.x / run.WW, size.y / run.WH)
		var sz := Vector2(run.WW, run.WH) * k
		var off := (size - sz) * 0.5
		draw_set_transform(off, 0.0, Vector2.ONE)
		var paper := Color("ecd9ae") if run.land else Color("e6d6a8")
		draw_rect(Rect2(Vector2.ZERO, sz), paper)
		if not run.land:
			# open water between the two banks
			var y0 := 82.0
			var y1: float = run.WH - 82.0
			if run.has_method("_bank_top"):
				y0 = float(run._bank_top())
				y1 = float(run._bank_bot())
			draw_rect(Rect2(Vector2(0, y0 * k), Vector2(sz.x, (y1 - y0) * k)), Color("7fb0b5"))
		var ter = run.terrain
		if ter != null:
			for z in ter.zones:
				_zone(z, k)
			for s in ter.solids:
				var col: Color = SOLID_COL.get(str(s["t"]), Color("6b5a4a"))
				if str(s["t"]) == "hut":
					var hr := maxf(3.0, float(s["r"]) * k * 0.8)
					draw_rect(Rect2(s["a"] * k - Vector2(hr, hr), Vector2(hr, hr) * 2.0), col)
				elif int(s["kind"]) == 0:
					draw_circle(s["a"] * k, maxf(2.0, float(s["r"]) * k), col)
				else:
					draw_line(s["a"] * k, s["b"] * k, col, maxf(2.0, float(s["r"]) * 2.0 * k))
		# enemy directions
		for e in b.enemy_dirs():
			var tip: Vector2 = e[0] * k
			tip = tip.clamp(Vector2(40, 40), sz - Vector2(40, 40))  # keep the whole arrow inside the map
			_arrow(tip, e[1], Color("b8321f"))
		# rescue villagers of the side objective
		if not b.simple and run.side != null and str(run.side.get("kind")) == "rescue":
			for f in run.side.folk:
				# a little conical hat, so villagers do not look like the hero
				var p: Vector2 = f["p"] * k
				var tri := PackedVector2Array([p + Vector2(-8, 5), p + Vector2(8, 5), p + Vector2(0, -8)])
				draw_colored_polygon(tri, UI.PAPER)
				tri.append(tri[0])
				draw_polyline(tri, UI.INK, 1.5)
		# defended place
		if run.target != null:
			var tp: Vector2 = run.target.position * k
			draw_rect(Rect2(tp - Vector2(9, 9), Vector2(18, 18)), UI.INDIGO)
			draw_rect(Rect2(tp - Vector2(9, 9), Vector2(18, 18)), UI.PAPER, false, 2.0)
		# formation preview
		var pulse := 0.6 + 0.4 * sin(t * 4.0)
		for p in b.preview_spots():
			draw_circle(p * k, 4.5, Color(0.15, 0.55, 0.2, pulse))
			draw_arc(p * k, 4.5, 0.0, TAU, 10, UI.INK, 1.0)
		if b.choice == "ambush" and b.hide_spot != Vector2.INF:
			draw_arc(b.hide_spot * k, 22.0 + 3.0 * sin(t * 4.0), 0.0, TAU, 28, Color(UI.GOLD, 0.95), 2.5)
		# the hero
		var hp: Vector2 = run.player.position * k
		draw_circle(hp, 8.0, UI.GOLD)
		draw_arc(hp, 8.0, 0.0, TAU, 16, UI.INK, 2.0)
		var font := get_theme_default_font()
		draw_string_outline(font, hp + Vector2(12, 6), b._t("brief_lg_hero"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, UI.PAPER)
		draw_string(font, hp + Vector2(12, 6), b._t("brief_lg_hero"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.INK)
		draw_rect(Rect2(Vector2.ZERO, sz), UI.INK, false, 3.0)

	func _zone(z: Dictionary, k: float) -> void:
		var col: Color = ZONE_COL.get(str(z["t"]), Color("a86a3c"))
		if z["kind"] == "ell":
			var pts := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				pts.append((z["c"] + Vector2(cos(a) * float(z["rx"]), sin(a) * float(z["ry"]))) * k)
			draw_colored_polygon(pts, Color(col, 0.75))
		else:
			var pts := PackedVector2Array()
			for p in z["pts"]:
				pts.append(p * k)
			if pts.size() >= 2:
				draw_polyline(pts, Color(col, 0.75), maxf(2.0, float(z["hw"]) * 2.0 * k))

	func _arrow(tip: Vector2, d: Vector2, col: Color) -> void:
		var s := d.orthogonal()
		var tail := tip - d * 30.0
		draw_line(tail, tip - d * 8.0, col, 5.0)
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 13.0 + s * 9.0, tip - d * 13.0 - s * 9.0]), col)


func open(run_node) -> void:
	run = run_node
	has_army = run.army != null and not run.tide_mode and int(run.army.alive_count()) > 0
	# the same condition run.gd uses to start the practice
	simple = run.has_method("_update_tutorial") and not bool(Save.get_v("tutorial_off", false)) \
			and not (Save.d["seen"] as Array).has("tutorial_controls")
	_find_hide_spot()
	face = _enemy_face()
	choice = "follow"
	UI.full(self)
	theme = UI.make_theme()  # the HUD CanvasLayer does not inherit the main UI theme
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_select(choice)
	# build the battle music here, one loop per frame, while this still screen is up (each loop costs
	# 80-100 ms to synthesise; doing it after "Start" made the first seconds of the battle stutter)
	Music.prewarm([Music.mood_for_episode(str(run.ep.get("id", ""))), "boss", "win", "lose"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--brief="):
			get_tree().create_timer(1.2).timeout.connect(_auto_pick.bind(a.substr(8)))


## Dev (--brief=<choice>): pick a formation and start, for screenshot runs.
func _auto_pick(want: String) -> void:
	if has_army and CHOICES.has(want) and (want != "ambush" or can_ambush):
		_select(want)
	_finish()


# ---------------------------------------------------------------- layout
func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.02, 0.72)
	UI.full(dim)
	add_child(dim)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	var pan := UI.panel(root)
	pan.custom_minimum_size = Vector2(1120, 0)
	add_child(pan)
	pan.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pan.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pan.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pan = pan
	# with "large text" or a long objective the panel can be taller than the screen
	pan.resized.connect(_fit)
	resized.connect(_fit)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(UI.label(Loc.pick(run.ep.get("title", "")), 34, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var yr := UI.label(Loc.pick(run.ep.get("year", "")), 20, Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_LEFT, false)
	yr.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(yr)
	root.add_child(head)
	if not simple:
		_build_chips(head)
		var before := UI.label(Loc.t("sl_previous") + ": " + StoryBridge.previous(str(run.ep.get("id", ""))), 18, UI.INDIGO)
		before.custom_minimum_size = Vector2(1140, 0)
		root.add_child(before)

	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 20)
	root.add_child(mid)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.add_theme_constant_override("separation", 6)
	mid.add_child(left)
	left.add_child(UI.label(_t("brief_goal"), 20, UI.RED))
	left.add_child(UI.label(Loc.pick(run.ep.get("objective", "")), 22))
	var side_t := ""
	if run.side != null and run.side.has_method("title"):
		side_t = str(run.side.title())
	var offered: Array = run.side.offers() if run.side != null and run.side.has_method("offers") and not simple else []
	if not offered.is_empty():
		_build_goals(left, offered)
	elif side_t != "" and not simple:
		left.add_child(UI.label(_t("brief_side"), 20, UI.RED))
		left.add_child(UI.label(side_t, 21, UI.GREEN))
		left.add_child(UI.label(_t("brief_side_note"), 16, Color(UI.INK, 0.7)))
	if run.tide_mode and not simple:
		left.add_child(UI.label(_t("brief_tide"), 18, Color(UI.INK, 0.85)))

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	mid.add_child(right)
	var mv := MapView.new()
	mv.b = self
	var mw := 580.0
	mv.custom_minimum_size = Vector2(mw, clampf(mw * run.WH / run.WW, 180.0, 330.0))
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.clip_contents = true
	right.add_child(mv)
	_map = mv
	_legend_text = UI.rich(_legend(), 16)
	right.add_child(_legend_text)

	if has_army and not simple:
		root.add_child(UI.label(_t("brief_pick") % int(run.army.alive_count()), 20, UI.RED))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		for i in CHOICES.size():
			var c: String = CHOICES[i]
			var b := UI.button("%d  %s" % [i + 1, _t("brief_" + c)], func(): _select(c); _after_click(), Vector2(372, 62))
			if c == "ambush" and not can_ambush:
				b.disabled = true
			row.add_child(b)
			_btns[c] = b
		root.add_child(row)
		_desc = UI.label("", 18)
		_desc.custom_minimum_size = Vector2(1140, 50)
		root.add_child(_desc)
	elif not run.tide_mode and not simple:
		root.add_child(UI.label(_t("brief_no_army"), 18, Color(UI.INK, 0.8)))

	# the one button that matters: big, red, centred (formation is optional, "follow" is already chosen)
	var go := UI.primary(UI.button(_t("brief_start"), func(): _finish(), Vector2(440, 76)))
	go.add_theme_font_size_override("font_size", UI.fs(30))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(go)
	_go = go
	go.grab_focus.call_deferred()  # keyboard / gamepad: Enter or A starts at once


func _build_chips(head: HBoxContainer) -> void:
	var gap := Control.new()  # one-tap difficulty chip (key T; D moves right), saved like the settings selector
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_chip = UI.button("", func(): _cycle_difficulty(); _after_click(), Vector2(260, 56))
	_chip.add_theme_font_size_override("font_size", 18)
	head.add_child(_chip)
	_refresh_chip()
	if run.has_method("set_coop") and not run.endless and not run.boss_only and not run.args.has("mutators") \
			and not CoopLogic.here_touch_only():
		# two-player battle chip (key P); hidden on phones / tablets (src/game/coop.gd, strings coop.json)
		_coop_chip = UI.button("", func(): _toggle_coop(); _after_click(), Vector2(240, 56))
		_coop_chip.add_theme_font_size_override("font_size", 18)
		head.add_child(_coop_chip)
		_refresh_coop_chip()


## One side goal per battle: the episode goal (already chosen) or one of two skill goals. A star marks a
## skill goal already won in this episode.
func _build_goals(box: VBoxContainer, offered: Array) -> void:
	box.add_child(UI.label(_t("skg_pick"), 20, UI.RED))
	for k: String in offered:
		var text := str(run.side.offer_title(k))
		if run.side.has_mark(str(run.ep.get("id", "")), k):
			text = "★ " + text
		var btn := UI.button(text, func(): _pick_goal(k); _after_click(), Vector2(560, 56))
		btn.add_theme_font_size_override("font_size", UI.fs(17))
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(btn)
		_goal_btns[k] = btn
	box.add_child(UI.label(_t("skg_note"), 15, Color(UI.INK, 0.7)))
	_paint_goals(str(run.side.kind))


func _pick_goal(k: String) -> void:
	run.side.pick(k)
	_paint_goals(k)
	if _legend_text != null:  # the villagers leave the map with the rescue goal
		_legend_text.text = _legend()
	Sfx.play("click")


func _paint_goals(sel: String) -> void:
	for k: String in _goal_btns:
		var btn: Button = _goal_btns[k]
		for s: String in ["normal", "hover"]:
			if k == sel:
				btn.add_theme_stylebox_override(s, UI.box(Color("f0d890"), UI.RED, 14, 4, 8))
			else:
				btn.remove_theme_stylebox_override(s)


## Shrink the whole panel (around its centre) when it does not fit on the screen.
## Scaling keeps touch working: Godot maps input through the scale.
func _fit() -> void:
	if _pan == null:
		return
	var avail := size if size.x > 0.0 else get_viewport_rect().size
	var need := _pan.size
	var k := 1.0
	if need.x > 0.0 and need.y > 0.0:
		k = minf(1.0, minf((avail.x - 16.0) / need.x, (avail.y - 16.0) / need.y))
	_pan.pivot_offset = need * 0.5
	_pan.scale = Vector2(k, k)


func _legend() -> String:
	var parts: Array = ["[color=#d9a12b]●[/color] " + _t("brief_lg_hero"),
		"[color=#b8321f]➜[/color] " + _t("brief_lg_enemy")]
	if run.target != null:
		parts.append("[color=#2b3a67]■[/color] " + _t("brief_lg_target"))
	if simple:
		return _join_legend(parts)
	if has_army:
		parts.append("[color=#3f8f3a]●[/color] " + _t("brief_lg_allies"))
	if run.side != null and str(run.side.get("kind")) == "rescue":
		parts.append("[color=#3b2416]△[/color] " + _t("brief_lg_folk"))
	if has_army:
		parts.append("[color=#3f7a5f]■[/color] " + _t("brief_lg_hide"))
	return _join_legend(parts)


func _join_legend(parts: Array) -> String:
	# no-break spaces inside an item, so a line only wraps between items
	return "   ".join(parts.map(func(x): return str(x).replace(" ", "\u00a0")))


# ---------------------------------------------------------------- choice
func _select(c: String) -> void:
	if not has_army or not _btns.has(c) or (_btns[c] as Button).disabled:
		return
	choice = c
	for k in _btns:
		var b: Button = _btns[k]
		if k == c:
			b.add_theme_stylebox_override("normal", UI.box(Color("f0d890"), UI.RED, 14, 4, 16))
			b.add_theme_stylebox_override("hover", UI.box(Color("f0d890"), UI.RED, 14, 4, 16))
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_stylebox_override("hover")
	if _desc:
		_desc.text = _t("brief_" + c + "_desc") + "  " + _t("brief_keys_note")
	Sfx.play("click")


## A mouse / touch click leaves focus on the clicked chip; hand it back to Start so Enter / Space starts
## the battle. Keyboard (Tab + Enter) and gamepad activations keep their focus.
var _last_pointer := false


func _after_click() -> void:
	if _last_pointer and not _closed and is_instance_valid(_go):
		_go.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_last_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_last_pointer = false
	if _closed or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	match k:
		KEY_1, KEY_KP_1:
			_select(CHOICES[0])
		KEY_2, KEY_KP_2:
			_select(CHOICES[1])
		KEY_3, KEY_KP_3:
			_select(CHOICES[2])
		KEY_T when not simple:  # not a movement key: a player still holding WASD on a retry must not change the difficulty
			_cycle_difficulty()
		KEY_P:
			if _coop_chip == null:
				return
			_toggle_coop()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			# a focused chip / formation button takes its own Enter or Space (keyboard users)
			var fo := get_viewport().gui_get_focus_owner()
			if fo is BaseButton and fo != _go and is_ancestor_of(fo):
				return
			_finish()
		_:
			return
	get_viewport().set_input_as_handled()


var _chip: Button = null


func _refresh_chip() -> void:
	_chip.text = Diff.text("dfc_chip") % Diff.text("dfc_" + str(run.diff))
	_chip.modulate = Color(1.0, 0.9, 0.55) if Diff.is_hard(str(run.diff)) else Color.WHITE


var _coop_chip: Button = null


func _refresh_coop_chip() -> void:
	_coop_chip.text = Loc.t("cp_chip") % Loc.t("cp_on" if run.coop != null else "cp_off")
	_coop_chip.modulate = Color(0.6, 0.85, 1.0) if run.coop != null else Color.WHITE


func _toggle_coop() -> void:
	var on: bool = run.coop == null
	run.set_coop(on)
	if (run.coop != null) != on:
		return  # the battle refused (not a two-player mode): keep the saved choice
	Save.set_v("coop", on)
	_refresh_coop_chip()
	if on and Fx.main != null:
		Fx.main.toast(Loc.t("cp_briefing_note"), UI.GREEN)


func _cycle_difficulty() -> void:
	var nxt: String = Diff.IDS[(Diff.IDS.find(str(run.diff)) + 1) % Diff.IDS.size()]
	Diff.store(nxt)
	run.set_difficulty(nxt)
	_refresh_chip()


func _finish() -> void:
	if _closed:
		return
	_closed = true
	done.emit(choice if has_army else "follow")
	queue_free()


# ---------------------------------------------------------------- map helpers
## [[tip, direction]] for each way the enemy enters, in world coordinates.
func enemy_dirs() -> Array:
	var out: Array = []
	var mid := Vector2(run.WW, run.WH) * 0.5
	var pts: Array = run.terrain.entry_points() if run.terrain != null else []
	if run.land and not pts.is_empty():
		for p in pts:
			var d: Vector2 = (mid - p).normalized()
			out.append([(p as Vector2) + d * 40.0, d])
	elif run.land:
		# run.gd spawns from the right, top and bottom edges when the map has no entry points
		out.append([Vector2(run.WW - 40.0, run.WH * 0.5), Vector2.LEFT])
		out.append([Vector2(run.WW * 0.7, 60.0), Vector2.DOWN])
		out.append([Vector2(run.WW * 0.7, run.WH - 60.0), Vector2.UP])
	elif run.line_rule:
		out.append([Vector2(run.WW * 0.5, 150.0), Vector2.DOWN])  # from the north bank
	else:
		out.append([Vector2(run.WW - 50.0, run.WH * 0.5), Vector2.LEFT])
	return out


## Same choice as army.gd _main_entry(): the nearest entry point that is not right next to
## the hero, or the right edge when the map has none.
func _main_entry() -> Vector2:
	var pl: Vector2 = run.player.position
	var best := Vector2.INF
	var bd := 1e18
	if run.terrain != null:
		for q in run.terrain.entry_points():
			var d := (q as Vector2).distance_to(pl)
			var cost := d if d > 650.0 else d + 5000.0
			if cost < bd:
				bd = cost
				best = q
	return best if best != Vector2.INF else Vector2(run.WW + 40.0, pl.y)


func _enemy_face() -> Vector2:
	var sum := Vector2.ZERO
	for e in enemy_dirs():
		sum += (e[0] as Vector2) - run.player.position
	return sum.normalized() if sum.length() > 1.0 else Vector2.RIGHT


func _find_hide_spot() -> void:
	can_ambush = false
	hide_spot = Vector2.INF
	var ter = run.terrain
	if ter == null or not has_army or not ter.has_method("is_hidden"):
		return
	# the same search army.gd does when the battle starts (rings of 24 points, 80 px apart
	# growing by 40), so a greyed-out button really means "no hiding place near you"
	var start: Vector2 = run.player.position
	var r := 80.0
	while r <= AMBUSH_SEARCH and hide_spot == Vector2.INF:
		for k in 24:
			var q: Vector2 = start + Vector2.from_angle(TAU * k / 24.0) * r
			if q.x < 0.0 or q.y < 0.0 or q.x > run.WW or q.y > run.WH:
				continue
			if ter.is_hidden(q) and not (ter.has_method("blocks") and ter.blocks(q)):
				hide_spot = q
				break
		r += 40.0
	can_ambush = hide_spot != Vector2.INF


## Where the allies will stand for the chosen formation (preview only; army.gd places them).
func preview_spots() -> Array:
	var out: Array = []
	if not has_army or simple:
		return out
	var cnt := int(run.army.alive_count())
	var pl: Vector2 = run.player.position
	var s := face.orthogonal()
	match choice:
		"ambush":
			for i in cnt:
				var a := TAU * i / float(cnt)
				out.append(hide_spot + Vector2(cos(a), sin(a)) * 40.0)
		"line":
			# army.gd: a banner 130-260 px toward the main enemy entry, a row of 6 in front of it
			var to := _main_entry() - pl
			var f := to.normalized() if to.length() > 1.0 else face
			var ban := pl + f * clampf(to.length() * 0.3, 130.0, 260.0)
			var fs := f.orthogonal()
			for i in cnt:
				var row := i / 6
				var in_row := mini(6, cnt - row * 6)
				out.append(ban + f * (45.0 - row * 55.0) + fs * ((i % 6) - (in_row - 1) * 0.5) * 58.0)
		_:
			for i in cnt:
				var side := -1.0 if i % 2 == 0 else 1.0
				var k := i / 2
				out.append(pl + s * side * (78.0 + k * 56.0) - face * (10.0 + k * 34.0))
	return out


## UI string: Loc first; falls back to our own strings file in case Loc does not merge
## src/data/ui/*.json in this build yet.
static var _own: Dictionary = {}

static func _t(key: String) -> String:
	var s := Loc.t(key)
	if s != key:
		return s
	if _own.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tactics.json"))
		_own = parsed if parsed is Dictionary else {"_": {}}
	var e: Variant = _own.get(key)
	if e is Dictionary:
		return str(e.get(Loc.lang, e.get("vi", key)))
	return key
