extends Control
## "Chay qua cac thoi dai" (run through the eras): an auto-runner along the timeline. The runner moves right by itself;
## jump (tap / Space / Up) over low things, duck (swipe down / Down) under high things, collect coins and scrolls.
## At the end of every era a gate with 3 lanes asks a history question (from the episode quizzes): move to a lane
## (tap a lane, jump = up, down = down) - right lane = bonus, wrong lane = lose a heart.
## Home = mode (easy / normal) + length (3 eras / 6 eras). Play = one drawn board (_draw, redrawn 30 times a second by
## a Timer: no node per object) and a side column with Pause / Play again / Quit. After a run: stars, score, best, "You just learned".
## Header, rules, plaque (hearts, score, scrolls) and end card come from game_shell.gd.
## Logic: src/core/era_logic.gd. Data: src/data/era_runner.json (AI draft, needs a teacher's review).
## Save keys: erun_stars {"n_f": 0-3, "e_s": ...}, erun_best {same keys: score}, erun_easy (bool), erun_short (bool).
## Keys: Space / Up jump (lane up), Down duck (lane down), P pauses, R restarts.
## Args: back (scene to return to, default "explore"), easy (bool), short (bool), start (bool: begin at once).

const ER := preload("res://src/core/era_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const Lists := preload("res://src/ui/detective.gd")  # its static mode_row()
const TICK := 1.0 / 30.0

const C_INK := Color(0.15, 0.09, 0.05)
const C_GOLD := Color("e0a82a")
const C_RED := Color("b32a22")
const C_STRAW := Color("ecd9a0")
const PROGRESS_H := 18.0        # strip along the top edge of the board
const C_SKIN := Color("e8b98a")
const C_SHIRT := Color("2d5f8a")


## The drawn, tappable board.
class Board extends Control:
	signal jumped
	signal ducked
	signal lane_tapped(lane: int)
	var s: Dictionary = {}
	var paused := false
	var msg := ""
	var msg_sub := ""
	var _press := Vector2.ZERO
	var _pressed := false
	var _swiped := false
	var _col: Dictionary = {}
	var _col_era := -1

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		clip_contents = true
		custom_minimum_size = Vector2(300, 170)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func bands_top() -> float:
		return minf(size.y * 0.3, 120.0)

	func lane_at(y: float) -> int:
		var top := bands_top()
		var bh := (size.y - top - 4.0) / 3.0
		return clampi(int((y - top) / bh), 0, 2)

	func _gui_input(e: InputEvent) -> void:
		if s.is_empty() or paused:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press = e.position
				_pressed = true
				_swiped = false
				if s["phase"] == "approach":
					lane_tapped.emit(lane_at(e.position.y))
					_swiped = true
				accept_event()
			else:
				if _pressed and not _swiped:
					jumped.emit()
				_pressed = false
				accept_event()
		elif e is InputEventMouseMotion and _pressed and not _swiped:
			if e.position.y - _press.y > 28.0 and s["phase"] == "run":
				_swiped = true
				ducked.emit()
		elif e is InputEventKey and e.pressed and not e.echo:
			if e.is_action("ui_accept") or e.is_action("ui_up") or e.keycode == KEY_W:
				jumped.emit()
				accept_event()
			elif e.is_action("ui_down") or e.keycode == KEY_S:
				ducked.emit()
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _era_colors(era: int) -> Dictionary:
		if era != _col_era:
			var d: Dictionary = ER.eras()[era]
			var sky := Color.html(str(d["sky"]))
			var ground := Color.html(str(d["ground"]))
			_col = {"sky": sky, "low": sky.lerp(UI.PAPER_LIGHT, 0.6), "far": Color.html(str(d["far"])), "ground": ground,
				"haze": sky.lerp(Color.html(str(d["far"])), 0.35), "turf": ground.lightened(0.18), "sun": Color(UI.GOLD, 0.55)}
			_col_era = era
		return _col

	# ---- drawing helpers --------------------------------------------------------------------------

	## A runner in a conical hat, drawn with an ink outline: the ink goes first, a little larger.
	func _runner(px: float, fy: float, k: float, ducking: bool, t: int, airborne: bool) -> void:
		draw_colored_polygon(_oval(Vector2(px, fy + 2.0 * k), Vector2(15.0, 3.5) * k), Color(C_INK, 0.25))
		for pass_i in 2:
			var ink := pass_i == 0
			var o := 1.8 * k if ink else 0.0
			var skin := C_INK if ink else C_SKIN
			var shirt := C_INK if ink else C_SHIRT
			var pants := C_INK if ink else UI.PAPER_LIGHT
			var hat := C_INK if ink else C_STRAW
			var limb := 4.0 * k + o * 1.6
			if ducking:
				draw_line(Vector2(px - 9.0 * k, fy - 9.0 * k), Vector2(px - 13.0 * k, fy - o * 0.4), pants, limb)
				draw_line(Vector2(px + 4.0 * k, fy - 9.0 * k), Vector2(px + 8.0 * k, fy - o * 0.4), pants, limb)
				draw_colored_polygon(_oval(Vector2(px - 2.0 * k, fy - 14.0 * k), Vector2(13.0 * k + o, 8.0 * k + o)), shirt)
				draw_circle(Vector2(px + 12.0 * k, fy - 20.0 * k), 6.0 * k + o, skin, true, -1.0, true)
				_hat(Vector2(px + 12.0 * k, fy - 23.0 * k), k, o, hat)
				continue
			var sw := 7.0 * k * sin(t * 0.55) if not airborne else 6.0 * k
			var lift := 4.0 * k if airborne else 0.0
			draw_line(Vector2(px - 2.0 * k, fy - 17.0 * k), Vector2(px - 2.0 * k + sw, fy - maxf(0.0, sw * 0.3) - lift), pants, limb)
			draw_line(Vector2(px + 2.0 * k, fy - 17.0 * k), Vector2(px + 2.0 * k - sw, fy - maxf(0.0, -sw * 0.3) - lift), pants, limb)
			draw_line(Vector2(px - 3.0 * k, fy - 34.0 * k), Vector2(px - 5.0 * k - sw, fy - 25.0 * k - lift * 2.0), skin, 3.2 * k + o * 1.6)
			draw_colored_polygon(PackedVector2Array([Vector2(px - 5.5 * k - o, fy - 39.0 * k - o), Vector2(px + 5.5 * k + o, fy - 39.0 * k - o),
				Vector2(px + 7.0 * k + o, fy - 15.0 * k + o), Vector2(px - 7.0 * k - o, fy - 15.0 * k + o)]), shirt)
			draw_line(Vector2(px + 3.0 * k, fy - 34.0 * k), Vector2(px + 7.0 * k + sw, fy - 27.0 * k - lift * 3.0), skin, 3.2 * k + o * 1.6)
			draw_circle(Vector2(px + 1.0 * k, fy - 45.0 * k), 6.5 * k + o, skin, true, -1.0, true)
			_hat(Vector2(px + 1.0 * k, fy - 48.0 * k), k, o, hat)
			if not ink:
				draw_line(Vector2(px - 6.5 * k, fy - 23.0 * k), Vector2(px + 6.5 * k, fy - 23.0 * k), C_RED, 3.0 * k)

	func _hat(c: Vector2, k: float, o: float, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-13.0 * k - o * 1.6, 1.0 * k + o), c + Vector2(0, -10.0 * k - o * 1.4), c + Vector2(13.0 * k + o * 1.6, 1.0 * k + o)]), col)

	func _oval(c: Vector2, half: Vector2) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 14:
			pts.append(c + Vector2.from_angle(TAU * i / 14.0) * half)
		return pts

	func _low(sx: float, gy: float, k: float, deco: String) -> void:
		var wdt := 40.0 * k
		var hgt := 34.0 * k
		match deco:
			"drum":   # bamboo stakes
				for i in 3:
					var bx := sx + (i - 1) * wdt * 0.36
					draw_colored_polygon(PackedVector2Array([Vector2(bx - 5.0 * k, gy), Vector2(bx + 5.0 * k, gy), Vector2(bx, gy - hgt * (1.0 if i == 1 else 0.82))]), Color("c9a040"))
					draw_polyline(PackedVector2Array([Vector2(bx - 5.0 * k, gy), Vector2(bx, gy - hgt * (1.0 if i == 1 else 0.82)), Vector2(bx + 5.0 * k, gy)]), C_INK, 2.0, true)
			"pagoda":   # stone steps
				draw_colored_polygon(PackedVector2Array([Vector2(sx - wdt * 0.5, gy), Vector2(sx + wdt * 0.5, gy), Vector2(sx + wdt * 0.5, gy - hgt * 0.4), Vector2(sx + wdt * 0.15, gy - hgt * 0.4), Vector2(sx + wdt * 0.15, gy - hgt * 0.7), Vector2(sx - wdt * 0.2, gy - hgt * 0.7), Vector2(sx - wdt * 0.2, gy - hgt), Vector2(sx - wdt * 0.5, gy - hgt)]), Color("a9a49a"))
			"stele":   # stone tablet
				draw_rect(Rect2(sx - wdt * 0.3, gy - hgt, wdt * 0.6, hgt), Color("9a9488"))
				draw_circle(Vector2(sx, gy - hgt), wdt * 0.3, Color("9a9488"))
				draw_line(Vector2(sx - 6.0 * k, gy - hgt * 0.7), Vector2(sx + 6.0 * k, gy - hgt * 0.7), C_INK, 1.5)
				draw_line(Vector2(sx - 6.0 * k, gy - hgt * 0.45), Vector2(sx + 6.0 * k, gy - hgt * 0.45), C_INK, 1.5)
			"city":   # wooden crate
				draw_rect(Rect2(sx - wdt * 0.45, gy - hgt, wdt * 0.9, hgt), Color("a8763a"))
				draw_line(Vector2(sx - wdt * 0.45, gy - hgt), Vector2(sx + wdt * 0.45, gy), C_INK, 2.0)
				draw_line(Vector2(sx + wdt * 0.45, gy - hgt), Vector2(sx - wdt * 0.45, gy), C_INK, 2.0)
			_:   # wooden / bamboo fence
				for i in 4:
					var fx := sx - wdt * 0.45 + i * wdt * 0.3
					draw_rect(Rect2(fx - 3.0 * k, gy - hgt, 6.0 * k, hgt), Color("b08a4a"))
				draw_line(Vector2(sx - wdt * 0.45, gy - hgt * 0.65), Vector2(sx + wdt * 0.45, gy - hgt * 0.65), C_INK, 2.0)
				draw_line(Vector2(sx - wdt * 0.45, gy - hgt * 0.3), Vector2(sx + wdt * 0.45, gy - hgt * 0.3), C_INK, 2.0)

	func _high(sx: float, gy: float, k: float, deco: String, top_y: float) -> void:
		var by := gy - 48.0 * k
		var wdt := 44.0 * k
		draw_line(Vector2(sx - wdt * 0.35, top_y), Vector2(sx - wdt * 0.35, by), C_INK, 2.0)
		draw_line(Vector2(sx + wdt * 0.35, top_y), Vector2(sx + wdt * 0.35, by), C_INK, 2.0)
		match deco:
			"mount":   # banner
				draw_rect(Rect2(sx - wdt * 0.45, by - 26.0 * k, wdt * 0.9, 26.0 * k), Color("c9453a"))
				draw_rect(Rect2(sx - wdt * 0.45, by - 26.0 * k, wdt * 0.9, 26.0 * k), C_INK, false, 2.0)
				draw_line(Vector2(sx - wdt * 0.25, by - 13.0 * k), Vector2(sx + wdt * 0.25, by - 13.0 * k), C_GOLD, 3.0)
			"city":   # wire with insulators
				draw_line(Vector2(sx - wdt * 0.6, by - 6.0 * k), Vector2(sx + wdt * 0.6, by - 6.0 * k), C_INK, 3.0)
				draw_circle(Vector2(sx - wdt * 0.35, by - 6.0 * k), 3.0 * k, Color("8a9ab0"))
				draw_circle(Vector2(sx + wdt * 0.35, by - 6.0 * k), 3.0 * k, Color("8a9ab0"))
			_:   # branch with leaves
				draw_rect(Rect2(sx - wdt * 0.5, by - 10.0 * k, wdt, 10.0 * k), Color("6b4a22"))
				for i in 3:
					var lx := sx - wdt * 0.3 + i * wdt * 0.3
					draw_colored_polygon(PackedVector2Array([Vector2(lx - 7.0 * k, by), Vector2(lx + 7.0 * k, by), Vector2(lx, by + 14.0 * k)]), Color("4f8a3a"))

	func _scroll(sx: float, sy: float, k: float) -> void:
		draw_rect(Rect2(sx - 9.0 * k, sy - 6.0 * k, 18.0 * k, 12.0 * k), Color("f3e7cf"))
		draw_rect(Rect2(sx - 11.0 * k, sy - 7.0 * k, 4.0 * k, 14.0 * k), Color("b8923a"))
		draw_rect(Rect2(sx + 7.0 * k, sy - 7.0 * k, 4.0 * k, 14.0 * k), Color("b8923a"))
		draw_line(Vector2(sx - 5.0 * k, sy - 2.0 * k), Vector2(sx + 5.0 * k, sy - 2.0 * k), C_INK, 1.0)
		draw_line(Vector2(sx - 5.0 * k, sy + 2.0 * k), Vector2(sx + 5.0 * k, sy + 2.0 * k), C_INK, 1.0)

	func _deco(deco: String, bx: float, gy: float, k: float, far: Color) -> void:
		var dk := far.darkened(0.25)
		match deco:
			"drum":   # bronze drum: a wide drum with a star in the middle
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 34.0 * k, gy - 50.0 * k), Vector2(bx + 34.0 * k, gy - 50.0 * k), Vector2(bx + 26.0 * k, gy), Vector2(bx - 26.0 * k, gy)]), Color("a9843c"))
				draw_circle(Vector2(bx, gy - 50.0 * k), 6.0 * k, Color("f0d98a"))
				draw_arc(Vector2(bx, gy - 50.0 * k), 17.0 * k, 0, TAU, 20, C_INK, 1.5)
				draw_arc(Vector2(bx, gy - 50.0 * k), 27.0 * k, 0, TAU, 20, C_INK, 1.5)
			"mount":
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 60.0 * k, gy), Vector2(bx - 10.0 * k, gy - 70.0 * k), Vector2(bx + 20.0 * k, gy - 30.0 * k), Vector2(bx + 45.0 * k, gy - 55.0 * k), Vector2(bx + 80.0 * k, gy)]), dk)
			"pagoda":   # a pagoda with a curved roof (stacked roofs)
				draw_rect(Rect2(bx - 22.0 * k, gy - 30.0 * k, 44.0 * k, 30.0 * k), dk)
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 38.0 * k, gy - 30.0 * k), Vector2(bx + 38.0 * k, gy - 30.0 * k), Vector2(bx, gy - 56.0 * k)]), Color("8a4a2a"))
				draw_rect(Rect2(bx - 12.0 * k, gy - 52.0 * k, 24.0 * k, 12.0 * k), dk)
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 24.0 * k, gy - 52.0 * k), Vector2(bx + 24.0 * k, gy - 52.0 * k), Vector2(bx, gy - 72.0 * k)]), Color("8a4a2a"))
			"stele":   # tablet on a turtle
				draw_rect(Rect2(bx - 12.0 * k, gy - 62.0 * k, 24.0 * k, 44.0 * k), dk)
				draw_circle(Vector2(bx, gy - 62.0 * k), 12.0 * k, dk)
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 28.0 * k, gy), Vector2(bx + 28.0 * k, gy), Vector2(bx + 20.0 * k, gy - 18.0 * k), Vector2(bx - 20.0 * k, gy - 18.0 * k)]), dk.darkened(0.15))
			"hut":   # thatched house
				draw_rect(Rect2(bx - 26.0 * k, gy - 26.0 * k, 52.0 * k, 26.0 * k), dk)
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 36.0 * k, gy - 26.0 * k), Vector2(bx + 36.0 * k, gy - 26.0 * k), Vector2(bx, gy - 56.0 * k)]), Color("8a6a30"))
			_:   # city blocks
				draw_rect(Rect2(bx - 30.0 * k, gy - 60.0 * k, 26.0 * k, 60.0 * k), dk)
				draw_rect(Rect2(bx - 2.0 * k, gy - 90.0 * k, 22.0 * k, 90.0 * k), dk.darkened(0.12))
				draw_rect(Rect2(bx + 22.0 * k, gy - 44.0 * k, 28.0 * k, 44.0 * k), dk)
				for i in 3:
					draw_rect(Rect2(bx + 2.0 * k, gy - 82.0 * k + i * 22.0 * k, 5.0 * k, 8.0 * k), Color("f3e7cf"))

	static var _boxes := {}

	static func _box(face: Color, edge: Color, radius: int, bw: int) -> StyleBoxFlat:
		var key := "%s|%s|%d|%d" % [face.to_html(), edge.to_html(), radius, bw]
		if not _boxes.has(key):
			_boxes[key] = UI.box(face, edge, radius, bw, 0)
		return _boxes[key]

	func _panel_text(font: Font, text: String, pos: Vector2, width: float, fs: int, dark: bool) -> Vector2:
		var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, fs)
		var r := Rect2(pos.x - 14.0, pos.y - 8.0, sz.x + 28.0, sz.y + 16.0)
		draw_style_box(_box(Color(UI.LACQUER, 0.94), UI.GOLD, 12, 2) if dark else _box(UI.PAPER_LIGHT, UI.INK, 12, 2), r)
		draw_multiline_string(font, Vector2(pos.x, pos.y + font.get_ascent(fs)), text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, -1, UI.PAPER_LIGHT if dark else UI.INK)
		return r.size

	## Two rows of hills that move at different speeds.
	func _hills(w: float, gy: float, x: float, k: float, step: float, speed: float, low: float, tall: float, col: Color) -> void:
		var off := x * speed
		var first := floori(off / step) - 1
		var pts := PackedVector2Array([Vector2(-2.0, gy)])
		for i in int(w / step) + 4:
			var at := first + i
			var hx := at * step - off
			var hh := (low + float(posmod(at * 7, 5)) * 0.25 * tall) * k
			for j in 5:   # a round top
				var f := j / 4.0
				pts.append(Vector2(maxf(hx + step * f, -2.0 + 0.01 * (i * 5 + j)), gy - lerpf(low * 0.6 * k, hh, sin(PI * f))))
		pts.append(Vector2(w + step * 3.0, gy))
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		if s.is_empty():
			return
		var w := size.x
		var h := size.y
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var era := int(s["era"])
		var ed: Dictionary = ER.eras()[era]
		var col := _era_colors(era)
		var x: float = s["x"]
		var approach: bool = s["phase"] == "approach"
		var k := h / 250.0
		var xs := (w * 0.78) / ER.VIEW
		var px := w * 0.2
		var gy := h * 0.84
		# sky, sun, clouds
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, gy), Vector2(0, gy)]), PackedColorArray([col["sky"], col["sky"], col["low"], col["low"]]))
		var sun := Vector2(w * 0.76, h * 0.27)
		draw_circle(sun, 25.0 * k, Color(UI.PAPER_LIGHT, 0.35), true, -1.0, true)
		draw_circle(sun, 18.0 * k, col["sun"], true, -1.0, true)
		for i in 3:
			var cx := fposmod(w * (0.18 + 0.4 * i) - x * 0.05, w + 160.0 * k) - 80.0 * k
			var cy := h * (0.17 + 0.09 * ((i * 2) % 3))
			for c: Array in [[-15.0, 3.0, 8.0], [0.0, 0.0, 12.0], [15.0, 3.0, 9.0]]:
				draw_circle(Vector2(cx + float(c[0]) * k, cy + float(c[1]) * k), float(c[2]) * k, Color(UI.PAPER_LIGHT, 0.6))
		_hills(w, gy, x, k, 150.0 * k, 0.08, 62.0, 40.0, col["haze"])
		_hills(w, gy, x, k, 96.0 * k, 0.15, 26.0, 34.0, (col["far"] as Color).lightened(0.12))
		# scenery
		var period := 700.0
		var i0 := int(floor((x * 0.5 - px / xs) / period)) - 1
		var i1 := int(ceil((x * 0.5 + (w - px) / xs) / period)) + 1
		for i in range(i0, i1 + 1):
			var bx := px + (float(i) * period - x * 0.5) * xs
			_deco(str(ed["deco"]), bx, gy, k * 1.15, col["far"])
		# ground
		draw_rect(Rect2(0, gy, w, h - gy), col["ground"])
		draw_rect(Rect2(0, gy, w, 7.0 * k), col["turf"])
		draw_rect(Rect2(0, gy - 1.0, w, 3.0), C_INK)
		var dashes := PackedVector2Array()
		var dxx := -fmod(x * xs, 60.0)
		while dxx < w:
			dashes.append(Vector2(dxx, gy + (h - gy) * 0.5))
			dashes.append(Vector2(dxx + 24.0, gy + (h - gy) * 0.5))
			dashes.append(Vector2(dxx + 34.0, gy + (h - gy) * 0.76))
			dashes.append(Vector2(dxx + 46.0, gy + (h - gy) * 0.76))
			dxx += 60.0
		draw_multiline(dashes, (col["ground"] as Color).lightened(0.25), 3.0)
		# objects
		if not approach:
			var ex: PackedInt32Array = s["ex"]
			var et: PackedInt32Array = s["et"]
			var ey: PackedInt32Array = s["ey"]
			var taken: Array = s["taken"]
			var i := int(s["ptr"])
			var deco := str(ed["deco"])
			while i < ex.size() and float(ex[i]) - x < ER.VIEW:
				if taken[i] == 0:
					var sx := px + (float(ex[i]) - x) * xs
					match et[i]:
						ER.K_LOW:
							_low(sx, gy, k, deco)
						ER.K_HIGH:
							_high(sx, gy, k, deco, 0.0)
						ER.K_COIN:
							var c := Vector2(sx, gy - float(ey[i]) * k - 8.0 * k)
							draw_circle(c, 8.5 * k, C_INK, true, -1.0, true)
							draw_circle(c, 7.3 * k, C_GOLD, true, -1.0, true)
							draw_rect(Rect2(c - Vector2(2.2, 2.2) * k, Vector2(4.4, 4.4) * k), C_INK)
						_:
							_scroll(sx, gy - float(ey[i]) * k - 8.0 * k, k * 1.3)
				i += 1
		# runner
		var y := int(s["y"])
		var fy := gy - float(y) * k
		var blink: bool = int(s["inv"]) > 0 and (int(s["inv"]) / 3) % 2 == 0
		var top := bands_top()
		var bh := (h - top - 4.0) / 3.0
		if approach:
			fy = top + int(s["lane"]) * bh + bh * 0.86
			for b in 3:
				var by := top + b * bh
				draw_rect(Rect2(0, by, w, bh), Color(UI.GOLD_LIGHT, 0.55) if int(s["lane"]) == b else Color(UI.PAPER_LIGHT, 0.2 if b % 2 == 0 else 0.1))
				draw_line(Vector2(0, by), Vector2(w, by), Color(C_INK, 0.45), 2.0)
		if not blink:
			_runner(px, fy, k * (0.72 if approach else 1.0), int(s["duck"]) > 0 and y == 0 and not approach, int(s["t"]), y > 0)
		if approach:
			_draw_gate(font, w, h, px + (ER.gate_x() - x) * xs, top, bh)
		_draw_progress(w, x)
		# banners
		var fsm := int(clampf(h / 18.0, 14.0, 26.0))
		if paused:
			draw_rect(Rect2(0, 0, w, h), UI.SCRIM)
			_center_banner(UI.title_font(), Loc.t("erun_paused"), Vector2(w * 0.5, h * 0.5), 44)
		elif msg != "" and approach:  # low on the left: never over the question or the answers
			var words := msg + ("\n" + msg_sub if msg_sub != "" else "")
			var small := maxi(13, fsm - 4)
			var tall := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w * 0.33, small).y
			_panel_text(font, words, Vector2(24, h - tall - 18.0), w * 0.33, small, true)
		elif msg != "":
			_panel_text(font, msg + ("\n" + msg_sub if msg_sub != "" else ""), Vector2(28, h * 0.5 - 20.0), w - 60.0, fsm, true)
		elif int(s["banner_t"]) > 0 and not approach:
			_panel_text(font, "%s\n%s" % [Loc.pick(ed["name"]), Loc.pick(ed["hint"])], Vector2(28, maxf(h * 0.12, PROGRESS_H + 16.0)), w - 60.0, fsm, true)
		draw_style_box(_box(Color(UI.INK, 0.0), UI.GOLD if has_focus() else UI.INK, 6, 4 if has_focus() else 3), Rect2(0, 0, w, h))

	## The question on top, one answer per lane, and the gate the runner comes to.
	func _draw_gate(font: Font, w: float, h: float, gx: float, top: float, bh: float) -> void:
		if gx < w:
			draw_rect(Rect2(gx - 9.0, top, 18.0, h - top), C_INK)
			draw_rect(Rect2(gx - 6.0, top, 12.0, h - top), C_RED)
			draw_rect(Rect2(gx - 24.0, top - 4.0, 48.0, 10.0), C_INK)
			draw_rect(Rect2(gx - 22.0, top - 2.0, 44.0, 6.0), C_GOLD)
		var g: Dictionary = s["gate"]
		if g.is_empty():
			return
		var fs_a := int(clampf(h / 20.0, 13.0, 26.0))
		var fs_q := int(clampf(h / 17.0, 14.0, 28.0))
		var aw := w * 0.5 - 70.0
		var ax := w * 0.47 + 44.0
		var q: Dictionary = g["q"]
		var opts: Array = g["opts"]
		for b in 3:
			var is_me := int(s["lane"]) == b
			var txt := Loc.pick((q["choices"] as Array)[int(opts[b])])
			var sz := font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, aw, fs_a)
			var tall := maxf(sz.y + 12.0, minf(bh - 10.0, 44.0))
			var rr := Rect2(ax - 48.0, top + b * bh + (bh - tall) * 0.5, aw + 60.0, tall)
			draw_style_box(_box(UI.GOLD_LIGHT if is_me else UI.PAPER_LIGHT, UI.RED if is_me else UI.INK, 10, 4 if is_me else 2), rr)
			var c := Vector2(rr.position.x + 25.0, rr.get_center().y)
			draw_circle(c, 16.0, C_INK, true, -1.0, true)
			draw_circle(c, 14.0, C_RED if is_me else C_GOLD, true, -1.0, true)
			draw_string(font, Vector2(c.x - 16.0, c.y + (font.get_ascent(18) - font.get_descent(18)) * 0.5), char(65 + b), HORIZONTAL_ALIGNMENT_CENTER, 32, 18, UI.PAPER_LIGHT if is_me else UI.INK)
			draw_multiline_string(font, Vector2(ax, rr.get_center().y - sz.y * 0.5 + font.get_ascent(fs_a)), txt, HORIZONTAL_ALIGNMENT_LEFT, aw, fs_a, -1, UI.INK)
			if is_me:
				draw_colored_polygon(PackedVector2Array([Vector2(rr.position.x - 22.0, c.y - 11.0), Vector2(rr.position.x - 22.0, c.y + 11.0), Vector2(rr.position.x - 4.0, c.y)]), C_RED)
		_panel_text(font, Loc.pick(q["q"]), Vector2(24, PROGRESS_H + 14.0), w - 52.0, fs_q, false)

	## One stretch per era along the top edge: how far the run has come.
	func _draw_progress(w: float, x: float) -> void:
		var ord: Array = s["order"]
		var pos := int(s["pos"])
		var seg := (w - 8.0) / ord.size()
		draw_rect(Rect2(0, 0, w, PROGRESS_H), UI.LACQUER)
		for i in ord.size():
			var frac := 1.0 if i < pos else (clampf(x / ER.gate_x(), 0.0, 1.0) if i == pos else 0.0)
			var r := Rect2(4.0 + i * seg + 2.0, 6.0, seg - 4.0, PROGRESS_H - 11.0)
			draw_rect(r, Color(UI.PAPER, 0.25))
			draw_rect(Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), UI.GOLD)

	func _center_banner(font: Font, text: String, center: Vector2, fsz: int) -> void:
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var r := Rect2(center.x - tw.x * 0.5 - 24, center.y - tw.y * 0.5 - 8, tw.x + 48, tw.y + 16)
		draw_style_box(_box(UI.LACQUER, UI.GOLD, 12, 3), r)
		draw_string(font, Vector2(r.position.x + 24, r.position.y + 8 + font.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UI.GOLD_LIGHT)


var args: Dictionary = {}
var s: Dictionary = {}
var easy := false
var short := false
var _body: VBoxContainer
var _board: Board
var _timer: Timer
var _pause_btn: Button
var _hearts_lbl: Label
var _score_lbl: Label
var _scrolls_lbl: Label
var _shown := [0, 0, 0]         # hearts, score, scrolls last shown
var _paused := false
var _over := false
var _msg_ticks := 0
var _seed := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("erun_easy", false))
	short = bool(args["short"]) if args.has("short") else bool(Save.get_v("erun_short", true))
	_body = Shell.open(self, Loc.t("erun_title"), str(args.get("back", "explore")), {
		"help": _steps(), "keys": Loc.t("erun_keys"), "on_help": _on_help})
	_hearts_lbl = Shell.stat(_body, "hearts", "heart", 24)
	_score_lbl = Shell.stat(_body, "score", "coin")
	_scrolls_lbl = Shell.stat(_body, "scrolls", "scroll", 32)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if ER.era_count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("erun_empty")]})
		return
	if bool(args.get("start", false)):
		start()
	else:
		_show_home()


func _steps() -> Array:
	return Shell.steps([Loc.t("erun_intro"), Loc.t("erun_intro2")])


## The run stops while the rules are open, and waits for "Resume" afterwards: nobody can jump the moment a sheet closes.
func _on_help(open: bool) -> void:
	if _board == null or _over:
		return
	if open and not _paused:
		toggle_pause()
	elif not open:
		_pause_btn.grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null:
		return
	if k.keycode == KEY_P and not _over:
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_R:
		restart()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _board != null and not _over and not _paused and not s.is_empty():
		toggle_pause()   # never lose a run because the tab or app went to the background


func _clear() -> void:
	_timer.stop()
	_board = null
	_pause_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _key(mode_easy: bool, mode_short: bool) -> String:
	return ("e_" if mode_easy else "n_") + ("s" if mode_short else "f")


func stars_of(mode_easy: bool, mode_short: bool) -> int:
	return int(_map("erun_stars").get(_key(mode_easy, mode_short), 0))


func best_of(mode_easy: bool, mode_short: bool) -> int:
	return int(_map("erun_best").get(_key(mode_easy, mode_short), 0))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	var opts := VBoxContainer.new()
	opts.custom_minimum_size = Vector2(minf(440.0, get_viewport_rect().size.x * 0.46), 0)
	opts.add_theme_constant_override("separation", UI.S3)
	opts.add_child(Lists.mode_row([Loc.t("erun_mode_easy"), Loc.t("erun_mode_normal")], 0 if easy else 1, func(i: int): _set_mode(i == 0, short)))
	opts.add_child(Lists.mode_row([Loc.t("erun_len_short").get_slice(": ", 0), Loc.t("erun_len_full").get_slice(": ", 0)], 0 if short else 1,
		func(i: int): _set_mode(easy, i == 0)))
	var length := UI.label(Loc.t("erun_len_info") % [ER.order(short).size(), int(round(ER.seconds(short, easy) / 60.0))], UI.T_CAPTION, UI.INK_SOFT)
	opts.add_child(length)
	var known := _map("erun_stars").has(_key(easy, short))
	var record := HBoxContainer.new()
	record.add_theme_constant_override("separation", UI.S3)
	if known:
		record.add_child(UI.stars(stars_of(easy, short)))
	var words := UI.label(Loc.t("erun_best_line") % best_of(easy, short) if known else Loc.t("erun_level_new"), UI.T_BODY, UI.INK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	record.add_child(words)
	opts.add_child(UI.card(record, "gold"))
	# the eras of this run, in order
	var road := HFlowContainer.new()
	road.add_theme_constant_override("h_separation", UI.S2)
	road.add_theme_constant_override("v_separation", UI.S2)
	for e: int in ER.order(short):
		road.add_child(UI.badge(Loc.pick(ER.eras()[e]["name"])))
	opts.add_child(road)
	Shell.intro(_body, {"steps": _steps(), "keys": Loc.t("erun_keys"), "extra": opts, "wide": true, "note": Loc.t("erun_draft"),
		"seal": "best" if stars_of(easy, short) >= 3 else "", "start_text": Loc.t("erun_start"), "start": start})


func _set_mode(mode_easy: bool, mode_short: bool) -> void:
	easy = mode_easy
	short = mode_short
	Save.set_v("erun_easy", easy)
	Save.set_v("erun_short", short)
	_show_home()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) a run with the chosen mode.
func start() -> void:
	_seed = _rng.randi()
	_build_play()
	_new_game()


func restart() -> void:
	start()


func _new_game() -> void:
	s = ER.new_game(Data.quiz, easy, short, _seed)
	_over = false
	_paused = false
	_msg_ticks = 0
	_board.paused = false
	_board.msg = ""
	_board.msg_sub = ""
	_board.s = s
	_pause_btn.text = Loc.t("erun_pause")
	_shown = [int(s["hearts"]), 0, 0]
	_hud()
	_board.queue_redraw()
	_timer.start()


func _build_play() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(row)
	_board = Board.new()
	_board.jumped.connect(func(): do_jump())
	_board.ducked.connect(func(): do_down())
	_board.lane_tapped.connect(pick_lane)
	row.add_child(_board)
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.custom_minimum_size = Vector2(150 if get_viewport_rect().size.y < 600.0 else 200, 0)
	side.add_theme_constant_override("separation", UI.S3)
	row.add_child(side)
	_pause_btn = UI.tone(UI.button(Loc.t("erun_pause"), toggle_pause, Vector2(0, 72)), "gold")
	side.add_child(_pause_btn)
	side.add_child(UI.button(Loc.t("erun_restart"), restart, Vector2(0, 60)))
	side.add_child(UI.quiet(UI.button(Loc.t("erun_exit"), _show_home, Vector2(0, 56))))
	_board.grab_focus()


## Runs with every step: a text is only set when its number changes.
func _hud() -> void:
	var now := [int(s["hearts"]), ER.score(s), int(s["scrolls"])]
	var labels := [_hearts_lbl, _score_lbl, _scrolls_lbl]
	for i in 3:
		var l: Label = labels[i]
		var words := str(now[i])
		if l.text != words:
			l.text = words
	if now[0] != _shown[0]:
		Shell.bump(_hearts_lbl)
	if now[2] > _shown[2]:
		Shell.bump(_scrolls_lbl)
	_shown = now


func do_jump() -> void:
	if s.is_empty() or _paused or _over:
		return
	ER.jump(s)
	if int(s["vy"]) == ER.JUMP_V:
		Sfx.play("swing", 0.5)


func pick_lane(l: int) -> void:
	if s.is_empty() or _paused or _over:
		return
	ER.lane_to(s, l)


func do_down() -> void:
	if s.is_empty() or _paused or _over:
		return
	ER.press_down(s)


func toggle_pause() -> void:
	if s.is_empty() or _over or _board == null:
		return
	_paused = not _paused
	_board.paused = _paused
	_pause_btn.text = Loc.t("erun_resume" if _paused else "erun_pause")
	if _paused:
		_timer.stop()
	else:
		_timer.start()
	_board.queue_redraw()


func _say(text: String, sub: String = "", ticks: int = 45) -> void:
	_msg_ticks = ticks
	if _board:
		_board.msg = text
		_board.msg_sub = sub
		_board.queue_redraw()


## One logic step (30 per second, from the Timer).
func _tick() -> void:
	if s.is_empty() or _over or _paused or _board == null:
		return
	if Input.is_action_pressed("ui_down") and _board.has_focus():
		ER.hold_duck(s)
	var ev := ER.step(s)
	for e: String in ev:
		match e:
			"hit", "hit_gate":
				Sfx.play("hurt")
			"coin":
				Sfx.play("click", 0.4, 1.6)
			"scroll":
				Sfx.play("good", 0.7)
			"approach":
				_say(Loc.t("erun_lane_hint"), "", 90)
			"gate_ok":
				Sfx.play("good")
				_say(Loc.t("erun_gate_ok") % ER.PTS_GATE, "", 40)
			"gate_bad":
				var wq: Array = s["wrong"]
				var qd: Dictionary = wq[wq.size() - 1]
				var right := Loc.pick((qd["choices"] as Array)[int(qd["answer"])])
				_say(Loc.t("erun_gate_bad") % right, Loc.pick(qd.get("explain", "")), 100)
	if _msg_ticks > 0:
		_msg_ticks -= 1
		if _msg_ticks == 0:
			_board.msg = ""
			_board.msg_sub = ""
	_hud()
	_board.queue_redraw()
	if bool(s["finished"]):
		_finish()


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	_timer.stop()
	var st := ER.stars(s)
	var sc := ER.score(s)
	var k := ER.key(s)
	var stars := _map("erun_stars").duplicate()
	var best := _map("erun_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	if not stars.has(k) or int(stars.get(k, 0)) < st:
		stars[k] = maxi(int(stars.get(k, 0)), st)
	if new_best or not best.has(k):
		best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("erun_stars", stars)
	Save.set_v("erun_best", best)
	Sfx.play("win" if bool(s["won"]) else "lose")
	_show_result(new_best)


## Facts of the eras whose gate the runner reached (the last two), plus the explanation of a missed question.
func learned_lines() -> Array:
	var out: Array = []
	var ord: Array = s["order"]
	var reached := mini(int(s["pos"]) + (0 if bool(s["won"]) else 1), ord.size())
	var i := reached - 1
	while i >= 0 and out.size() < 2:
		var f: Array = ER.facts(int(ord[i]))
		if not f.is_empty():
			out.append(Loc.pick(f[0]))
		i -= 1
	out.reverse()
	var wr: Array = s["wrong"]
	if not wr.is_empty():
		var ex: Variant = (wr[wr.size() - 1] as Dictionary).get("explain", "")
		if Loc.pick(ex) != "":
			out.append(Loc.pick(ex))
	return out


func _show_result(new_best: bool) -> void:
	_clear()
	var won := bool(s["won"])
	var best := int(_map("erun_best").get(ER.key(s), 0))
	var stats: Array = [Loc.t("erun_stats") % [int(s["gates_ok"]), int(s["gates_done"]), int(s["coins"]), int(s["scrolls"])]]
	if not won:
		stats = [Loc.t("erun_lose_hearts"), stats[0], Loc.t("erun_tip")]
	Shell.finish(_body, {"won": won, "head": Loc.t("erun_win" if won else "erun_lose"), "score": ER.score(s), "stars": ER.stars(s),
		"best": Loc.t("erun_new_best") if new_best else (Loc.t("erun_best_line") % best if best > 0 else ""), "new_best": new_best,
		"stats": stats, "learn_title": Loc.t("erun_learned"), "learn": learned_lines(), "note": Loc.t("erun_draft"),
		"buttons": [[Loc.t("erun_exit"), _show_home, "quiet"], [Loc.t("erun_restart"), restart, "primary"]]})
