extends Control
## "Chay qua cac thoi dai" (run through the eras): an auto-runner along the timeline. The runner moves right by itself;
## jump (tap / Space / Up) over low things, duck (swipe down / Down) under high things, collect coins and scrolls.
## At the end of every era a gate with 3 lanes asks a history question (from the episode quizzes): move to a lane
## (tap a lane, jump = up, down = down) - right lane = bonus, wrong lane = lose a heart.
## Home = mode (easy / normal) + length (3 eras / 6 eras). Play = one drawn board (_draw, redrawn 30 times a second by
## a Timer: no node per object) and a side column with Pause / Play again / Quit. After a run: stars, score, best, "You just learned".
## Logic: src/core/era_logic.gd. Data: src/data/era_runner.json (AI draft, needs a teacher's review).
## Save keys: erun_stars {"n_f": 0-3, "e_s": ...}, erun_best {same keys: score}, erun_easy (bool), erun_short (bool).
## Keys: Space / Up jump (lane up), Down duck (lane down), P pauses, R restarts.
## Args: back (scene to return to, default "explore"), easy (bool), short (bool), start (bool: begin at once).

const ER := preload("res://src/core/era_logic.gd")
const TICK := 1.0 / 30.0

const C_INK := Color(0.15, 0.09, 0.05)
const C_GOLD := Color("e0a82a")
const C_RED := Color("b32a22")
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
		custom_minimum_size = Vector2(300, 170)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func bands_top() -> float:
		return minf(size.y * 0.3, 92.0)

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
			_col = {"sky": Color.html(str(d["sky"])), "far": Color.html(str(d["far"])), "ground": Color.html(str(d["ground"]))}
			_col_era = era
		return _col

	# ---- drawing helpers --------------------------------------------------------------------------

	func _runner(px: float, fy: float, k: float, ph: int, ducking: bool, t: int, airborne: bool) -> void:
		var bw := 12.0 * k
		if ducking:
			draw_rect(Rect2(px - bw * 1.4, fy - 22.0 * k, bw * 2.8, 16.0 * k), C_SHIRT)
			draw_circle(Vector2(px + bw * 0.9, fy - 26.0 * k), 6.0 * k, C_SKIN)
			draw_line(Vector2(px - bw, fy - 6.0 * k), Vector2(px - bw, fy), C_INK, 3.0 * k)
			draw_line(Vector2(px + bw * 0.6, fy - 6.0 * k), Vector2(px + bw * 0.6, fy), C_INK, 3.0 * k)
			return
		draw_rect(Rect2(px - bw * 0.5, fy - 38.0 * k, bw, 22.0 * k), C_SHIRT)
		draw_circle(Vector2(px, fy - 46.0 * k), 7.0 * k, C_SKIN)
		draw_rect(Rect2(px - 7.0 * k, fy - 54.0 * k, 14.0 * k, 4.0 * k), C_INK)
		var sw := 0.0 if airborne else (5.0 * k if (t / 3) % 2 == 0 else -5.0 * k)
		draw_line(Vector2(px - 2.0 * k, fy - 16.0 * k), Vector2(px - 2.0 * k + sw, fy), C_INK, 3.0 * k)
		draw_line(Vector2(px + 2.0 * k, fy - 16.0 * k), Vector2(px + 2.0 * k - sw, fy), C_INK, 3.0 * k)
		if airborne:
			draw_line(Vector2(px + bw * 0.5, fy - 34.0 * k), Vector2(px + bw * 1.3, fy - 44.0 * k), C_SKIN, 3.0 * k)

	func _low(sx: float, gy: float, k: float, deco: String) -> void:
		var wdt := 40.0 * k
		var hgt := 34.0 * k
		match deco:
			"drum":   # bamboo stakes
				for i in 3:
					var bx := sx + (i - 1) * wdt * 0.36
					draw_colored_polygon(PackedVector2Array([Vector2(bx - 5.0 * k, gy), Vector2(bx + 5.0 * k, gy), Vector2(bx, gy - hgt * (1.0 if i == 1 else 0.82))]), Color("c9a040"))
					draw_line(Vector2(bx, gy), Vector2(bx, gy - hgt * (1.0 if i == 1 else 0.82)), C_INK, 1.5)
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

	func _heart(c: Vector2, r: float, full: bool) -> void:
		var pts := PackedVector2Array([Vector2(c.x - r, c.y - r * 0.2), Vector2(c.x, c.y + r), Vector2(c.x + r, c.y - r * 0.2)])
		if full:
			draw_circle(Vector2(c.x - r * 0.5, c.y - r * 0.35), r * 0.55, C_RED)
			draw_circle(Vector2(c.x + r * 0.5, c.y - r * 0.35), r * 0.55, C_RED)
			draw_colored_polygon(pts, C_RED)
		else:
			draw_arc(Vector2(c.x - r * 0.5, c.y - r * 0.35), r * 0.55, 0, TAU, 12, C_RED, 2.0)
			draw_arc(Vector2(c.x + r * 0.5, c.y - r * 0.35), r * 0.55, 0, TAU, 12, C_RED, 2.0)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2]]), C_RED, 2.0)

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

	func _panel_text(font: Font, text: String, pos: Vector2, width: float, fs: int, fill: Color, txt_col: Color) -> Vector2:
		var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, fs)
		var r := Rect2(pos.x - 8.0, pos.y - 4.0, sz.x + 16.0, sz.y + 8.0)
		draw_rect(r, fill)
		draw_rect(r, C_GOLD, false, 2.0)
		draw_multiline_string(font, Vector2(pos.x, pos.y + font.get_ascent(fs)), text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, -1, txt_col)
		return r.size

	func _draw() -> void:
		if s.is_empty():
			return
		var w := size.x
		var h := size.y
		var font := get_theme_default_font()
		var era := int(s["era"])
		var ed: Dictionary = ER.eras()[era]
		var col := _era_colors(era)
		var x: float = s["x"]
		var approach: bool = s["phase"] == "approach"
		var k := h / 250.0
		var xs := (w * 0.78) / ER.VIEW
		var px := w * 0.2
		var gy := h * 0.84
		draw_rect(Rect2(0, 0, w, h), col["sky"])
		# far hills (parallax)
		var hills := PackedVector2Array([Vector2(0, gy)])
		var off := fmod(x * 0.15, 220.0)
		var n := int(w / 110.0) + 3
		for i in n:
			var hx := i * 110.0 - off
			var hh := (26.0 + float((i + int(x * 0.15 / 220.0) * 2) % 3) * 16.0) * k
			hills.append(Vector2(hx, gy - hh))
		hills.append(Vector2(w + 220.0, gy))
		draw_colored_polygon(hills, (col["far"] as Color).lightened(0.1))
		# scenery
		var period := 700.0
		var i0 := int(floor((x * 0.5 - px / xs) / period)) - 1
		var i1 := int(ceil((x * 0.5 + (w - px) / xs) / period)) + 1
		for i in range(i0, i1 + 1):
			var bx := px + (float(i) * period - x * 0.5) * xs
			_deco(str(ed["deco"]), bx, gy, k, col["far"])
		# ground
		draw_rect(Rect2(0, gy, w, h - gy), col["ground"])
		draw_rect(Rect2(0, gy, w, 3.0), C_INK)
		var dashes := PackedVector2Array()
		var dx0 := fmod(x * xs, 60.0)
		var dxx := -dx0
		while dxx < w:
			dashes.append(Vector2(dxx, gy + (h - gy) * 0.5))
			dashes.append(Vector2(dxx + 24.0, gy + (h - gy) * 0.5))
			dxx += 60.0
		draw_multiline(dashes, (col["ground"] as Color).lightened(0.25), 2.0)
		# objects
		if not approach:
			var ex: PackedInt32Array = s["ex"]
			var et: PackedInt32Array = s["et"]
			var ey: PackedInt32Array = s["ey"]
			var taken: Array = s["taken"]
			var i := int(s["ptr"])
			var deco := str(ed["deco"])
			var top_y := 0.0
			while i < ex.size() and float(ex[i]) - x < ER.VIEW:
				if taken[i] == 0:
					var sx := px + (float(ex[i]) - x) * xs
					match et[i]:
						ER.K_LOW:
							_low(sx, gy, k, deco)
						ER.K_HIGH:
							_high(sx, gy, k, deco, top_y)
						ER.K_COIN:
							var cyy := gy - float(ey[i]) * k - 8.0 * k
							draw_circle(Vector2(sx, cyy), 7.0 * k, C_GOLD)
							draw_arc(Vector2(sx, cyy), 7.0 * k, 0, TAU, 14, C_INK, 1.5)
							draw_line(Vector2(sx, cyy - 3.0 * k), Vector2(sx, cyy + 3.0 * k), C_INK, 1.5)
						_:
							_scroll(sx, gy - float(ey[i]) * k - 8.0 * k, k * 1.3)
				i += 1
		# runner
		var y := int(s["y"])
		var fy := gy - float(y) * k
		var blink: bool = int(s["inv"]) > 0 and (int(s["inv"]) / 3) % 2 == 0
		if approach:
			var top := bands_top()
			var bh := (h - top - 4.0) / 3.0
			fy = top + int(s["lane"]) * bh + bh * 0.82
			# lane bands
			for b in 3:
				var by := top + b * bh
				draw_rect(Rect2(0, by, w, bh), Color(1, 1, 1, 0.14 if b % 2 == 0 else 0.06))
				draw_line(Vector2(0, by), Vector2(w, by), Color(C_INK, 0.45), 1.5)
			draw_line(Vector2(0, h - 4.0), Vector2(w, h - 4.0), Color(C_INK, 0.45), 1.5)
		if not blink:
			_runner(px, fy, k * (0.75 if approach else 1.0), STAND_H_SAFE, int(s["duck"]) > 0 and y == 0 and not approach, int(s["t"]), y > 0)
		# gate and question
		if approach:
			var g: Dictionary = s["gate"]
			var top2 := bands_top()
			var bh2 := (h - top2 - 4.0) / 3.0
			var gx := px + (ER.gate_x() - x) * xs
			if gx < w:
				draw_rect(Rect2(gx - 5.0, top2, 10.0, h - top2), C_INK)
				draw_rect(Rect2(gx - 14.0, top2 - 6.0, 28.0, 8.0), C_GOLD)
			if not g.is_empty():
				var fs_a := int(clampf(h / 20.0, 13.0, 22.0))
				var fs_q := int(clampf(h / 17.0, 14.0, 24.0))
				var aw := w * 0.5 - 24.0
				var ax := w * 0.47
				var q: Dictionary = g["q"]
				var opts: Array = g["opts"]
				for b in 3:
					var by2 := top2 + b * bh2
					var is_me := int(s["lane"]) == b
					var txt := "%s  %s" % [char(65 + b), Loc.pick((q["choices"] as Array)[int(opts[b])])]
					var sz := font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, aw, fs_a)
					var rr := Rect2(ax - 6.0, by2 + (bh2 - sz.y) * 0.5 - 4.0, aw + 12.0, sz.y + 8.0)
					draw_rect(rr, Color(0.98, 0.95, 0.85, 0.95))
					draw_rect(rr, C_INK if is_me else Color(C_INK, 0.35), false, 4.0 if is_me else 1.5)
					draw_multiline_string(font, Vector2(ax, rr.position.y + 4.0 + font.get_ascent(fs_a)), txt, HORIZONTAL_ALIGNMENT_LEFT, aw, fs_a, -1, C_INK)
					if is_me:
						var ty := rr.position.y + rr.size.y * 0.5
						draw_colored_polygon(PackedVector2Array([Vector2(ax - 24.0, ty - 8.0), Vector2(ax - 24.0, ty + 8.0), Vector2(ax - 10.0, ty)]), C_RED)
				_panel_text(font, Loc.pick(q["q"]), Vector2(10, 30), w - 36.0, fs_q, Color(0.98, 0.95, 0.85, 0.96), C_INK)
		# HUD: hearts, score, era, progress
		for hi in ER.HEARTS:
			_heart(Vector2(16.0 + hi * 24.0, 14.0), 8.0, hi < int(s["hearts"]))
		var line := Loc.t("erun_hud") % [ER.score(s), int(s["coins"]), int(s["scrolls"])]
		draw_string(font, Vector2(90.0, 20.0), line, HORIZONTAL_ALIGNMENT_LEFT, w * 0.5, 15, C_INK)
		var ord: Array = s["order"]
		var seg := (w * 0.3) / ord.size()
		var bx0 := w - w * 0.3 - 8.0
		for si in ord.size():
			var frac := 1.0 if si < int(s["pos"]) else (clampf(x / ER.gate_x(), 0.0, 1.0) if si == int(s["pos"]) else 0.0)
			draw_rect(Rect2(bx0 + si * seg + 1.0, 8.0, seg - 2.0, 10.0), Color(C_INK, 0.2))
			draw_rect(Rect2(bx0 + si * seg + 1.0, 8.0, (seg - 2.0) * frac, 10.0), C_INK)
		# banners
		if paused:
			draw_rect(Rect2(0, 0, w, h), Color(0.1, 0.1, 0.15, 0.55))
			_center_banner(font, Loc.t("erun_paused"), Vector2(w * 0.5, h * 0.5), 38)
		elif msg != "":
			var fsm := int(clampf(h / 18.0, 14.0, 22.0))
			var wrap := w - 60.0
			_panel_text(font, msg + ("\n" + msg_sub if msg_sub != "" else ""), Vector2(14, h * 0.5 - 20.0), wrap, fsm, Color(0.12, 0.08, 0.04, 0.9), Color.WHITE)
		elif int(s["banner_t"]) > 0 and not approach:
			var t2 := "%s\n%s" % [Loc.pick(ed["name"]), Loc.pick(ed["hint"])]
			_panel_text(font, t2, Vector2(14, h * 0.2), w - 60.0, int(clampf(h / 18.0, 14.0, 22.0)), Color(0.12, 0.08, 0.04, 0.85), Color.WHITE)
		if has_focus():
			draw_rect(Rect2(1, 1, w - 2, h - 2), Color(C_GOLD, 0.8), false, 2.0)

	const STAND_H_SAFE := 60

	func _center_banner(font: Font, text: String, center: Vector2, fsz: int) -> void:
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var r := Rect2(center.x - tw.x * 0.5 - 14, center.y - tw.y * 0.5 - 6, tw.x + 28, tw.y + 12)
		draw_rect(r, Color(0.12, 0.08, 0.04, 0.88))
		draw_rect(r, C_GOLD, false, 2.0)
		draw_string(font, Vector2(r.position.x + 14, r.position.y + 6 + font.get_ascent(fsz)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)


var args: Dictionary = {}
var s: Dictionary = {}
var easy := false
var short := false
var _body: VBoxContainer
var _board: Board
var _timer: Timer
var _pause_btn: Button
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
	var content := UI.page(self, Loc.t("erun_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if ER.era_count() == 0:
		_body.add_child(UI.label(Loc.t("erun_empty"), 26, UI.RED))
		return
	if bool(args.get("start", false)):
		start()
	else:
		_show_home()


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

func _toggle_row(vb: VBoxContainer, label_key: String, opts: Array, current: int, cb: Callable) -> void:
	vb.add_child(UI.label(Loc.t(label_key), 22, UI.INDIGO))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	for i in opts.size():
		var idx: int = i
		var sel := idx == current
		var b := UI.button(("[x] " if sel else "[ ] ") + Loc.t(str(opts[i])), func(): cb.call(idx), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		row.add_child(b)


func _show_home() -> void:
	_clear()
	_over = false
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("erun_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("erun_intro2"), 20, Color(UI.INK, 0.85)))
	_toggle_row(vb, "erun_mode", ["erun_mode_easy", "erun_mode_normal"], 0 if easy else 1, func(i: int): _set_mode(i == 0, short))
	_toggle_row(vb, "erun_len", ["erun_len_short", "erun_len_full"], 0 if short else 1, func(i: int): _set_mode(easy, i == 0))
	var mins := ER.seconds(short, easy)
	vb.add_child(UI.label(Loc.t("erun_len_info") % [ER.order(short).size(), int(round(mins / 60.0))], 20, UI.INDIGO))
	var st := stars_of(easy, short)
	var known := _map("erun_stars").has(_key(easy, short))
	vb.add_child(UI.label((Loc.t("erun_level_stars") % [st, best_of(easy, short)]) if known else Loc.t("erun_level_new"), 20, UI.INDIGO))
	var go := UI.primary(UI.button(Loc.t("erun_start"), start, Vector2(0, 64)))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(go)
	vb.add_child(UI.label(Loc.t("erun_keys"), 16, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.t("erun_draft"), 16, Color(UI.INK, 0.7)))
	go.grab_focus()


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
	_board.queue_redraw()
	_timer.start()


func _build_play() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_board = Board.new()
	_board.jumped.connect(func(): do_jump())
	_board.ducked.connect(func(): do_down())
	_board.lane_tapped.connect(pick_lane)
	row.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(150, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	_pause_btn = UI.button(Loc.t("erun_pause"), toggle_pause, Vector2(0, 56))
	side.add_child(_pause_btn)
	side.add_child(UI.button(Loc.t("erun_restart"), restart, Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("erun_exit"), _show_home, Vector2(0, 56)))
	_board.grab_focus()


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
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_board = null
	var won := bool(s["won"])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("erun_win" if won else "erun_lose"), 34, UI.GREEN if won else UI.RED))
	if not won:
		vb.add_child(UI.label(Loc.t("erun_lose_hearts"), 22, UI.INK))
	var star_row := UI.stars(ER.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var best := _map("erun_best")
	var line := Loc.t("erun_score") % ER.score(s)
	line += " · " + Loc.t("erun_best_line") % int(best.get(ER.key(s), 0))
	if new_best:
		line += " · " + Loc.t("erun_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("erun_stats") % [int(s["gates_ok"]), int(s["gates_done"]), int(s["coins"]), int(s["scrolls"])], 20, Color(UI.INK, 0.85)))
	if not won:
		vb.add_child(UI.label(Loc.t("erun_tip"), 20, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("erun_learned"), 24, UI.RED))
	for t in learned_lines():
		learn.add_child(UI.label(str(t), 22, UI.INK))
	learn.add_child(UI.label(Loc.t("erun_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	# buttons stay outside the scroll area: they are always on screen
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("erun_restart"), restart, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	again.grab_focus()
	var ex2 := UI.button(Loc.t("erun_exit"), _show_home, Vector2(0, 56))
	ex2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex2)
