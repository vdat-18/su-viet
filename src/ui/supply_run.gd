extends Control
## "Hau can" (supply run): plan routes for porters, boats, elephants, carts, bicycles and trucks so that goods reach
## camps before their deadlines. Logic: src/core/supply_logic.gd. Data: src/data/supply_run.json (AI draft).
## Home = level list (8 levels, one after another). Play = map drawn with _draw + side panel (clock, units, orders).
## Header, rules, plaque (day, goods on time), first briefing and end card come from game_shell.gd.
## Tap a unit (on the map or in the list), then tap a destination: the path is highlighted and the unit goes.
## The day clock runs at 1x / 2x or is paused (plan while paused). A level ends at its last day or when all is delivered.
## Keys: arrows move the map cursor, Enter selects / sends, Q/E previous/next unit, L load, U unload, X stop, Space pause,
## 1 / 2 speed, N one day. Assist (slower clock, smaller hazard losses) is saved as hc_assist.
## Progress (Save): hc_stars {level id: best stars}, hc_best {level id: best score}, hc_runs, hc_assist, hc_seen (help shown).
## Args: back (scene to return to, default "explore"), level (int, open that level directly).

const SL := preload("res://src/core/supply_logic.gd")

const Shell := preload("res://src/ui/game_shell.gd")
const Lists := preload("res://src/ui/detective.gd")  # its static level-list helpers

const DAY_SEC := 1.3
const DAY_SEC_ASSIST := 2.2
const C_RIVER := Color("3f78b5")
const C_TRAIL := Color("8a6a3b")
const C_ROAD := Color("5d5d5d")
const C_GOLD := Color("d9a12b")
const C_RED := Color("b8321f")
const C_GREEN := Color("3f6b3a")
const C_UNIT := Color("2b3a67")


## The drawn, tappable map. Emits node_tapped(i) / unit_tapped(uid).
class MapView extends Control:
	signal node_tapped(i: int)
	signal unit_tapped(uid: int)
	var s: Dictionary = {}
	var names: Array = []
	var sel := -1
	var cursor := 0
	var frac := 0.0
	var goods_i: Dictionary = {}     # good -> initial
	var preview: Array = []          # edge indices of a path preview
	var offs: Array = []             # per edge: perpendicular offset in px for parallel edges
	static var _boxes := {}

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(300, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func setup(state: Dictionary) -> void:
		s = state
		var groups := {}
		offs = []
		for e in (s["edges"] as Array).size():
			var ed: Dictionary = s["edges"][e]
			var key := "%d_%d" % [mini(int(ed["a"]), int(ed["b"])), maxi(int(ed["a"]), int(ed["b"]))]
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(e)
			offs.append(0.0)
		for key in groups:
			var g: Array = groups[key]
			for j in g.size():
				offs[g[j]] = (float(j) - float(g.size() - 1) / 2.0) * 1.0
		queue_redraw()

	func k_scale() -> float:
		return maxf(4.0, minf(size.x / 108.0, size.y / 68.0))

	func org() -> Vector2:
		var k := k_scale()
		return Vector2((size.x - 100.0 * k) / 2.0, (size.y - 60.0 * k) / 2.0 + 4.0)

	func npos(i: int) -> Vector2:
		var nd: Dictionary = s["nodes"][i]
		return org() + Vector2(float(nd["x"]), float(nd["y"])) * k_scale()

	func nrad() -> float:
		return clampf(k_scale() * 2.4, 13.0, 22.0)

	func edge_pts(e: int) -> Array:
		var ed: Dictionary = s["edges"][e]
		var a := npos(int(ed["a"]))
		var b := npos(int(ed["b"]))
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x) * float(offs[e]) * 11.0
		return [a + perp, b + perp]

	## Where a unit is drawn (chip centre).
	func chip_pos(u: Dictionary) -> Vector2:
		if int(u["edge"]) >= 0:
			var e: int = u["edge"]
			var ed: Dictionary = s["edges"][e]
			var pts := edge_pts(e)
			var from_a := int(ed["a"]) == int(u["to"])
			var p0: Vector2 = pts[1] if from_a else pts[0]
			var p1: Vector2 = pts[0] if from_a else pts[1]
			var sp := SL.speed_of(str(u["type"]), str(ed["kind"]), SL.is_rain(s, int(s["day"]) + 1))
			var t := clampf((float(u["prog"]) + frac * float(sp)) / maxf(1.0, float(u["total"])), 0.0, 1.0)
			return p0.lerp(p1, t)
		var here := int(u["node"])
		var k := 0
		var cnt := 0
		for v: Dictionary in s["units"]:
			if int(v["edge"]) < 0 and int(v["node"]) == here:
				if int(v["id"]) == int(u["id"]):
					k = cnt
				cnt += 1
		var w := chip() * 2.0 + 6.0
		return npos(here) + Vector2((float(k) - float(cnt - 1) / 2.0) * w, -nrad() - chip() - 9.0)

	## Half the side of a unit's plate.
	func chip() -> float:
		return clampf(k_scale() * 2.1, 13.0, 20.0)

	func node_at(p: Vector2) -> int:
		var best := -1
		var bd := 44.0
		for i in (s["nodes"] as Array).size():
			var d := npos(i).distance_to(p)
			if d < bd:
				bd = d
				best = i
		return best

	func unit_at(p: Vector2) -> int:
		var best := -1
		var bd := chip() + 7.0
		for u: Dictionary in s["units"]:
			var d := chip_pos(u).distance_to(p)
			if d < bd:
				bd = d
				best = int(u["id"])
		return best

	func _gui_input(e: InputEvent) -> void:
		if s.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			var uid := unit_at(e.position)
			if uid >= 0:
				unit_tapped.emit(uid)
				accept_event()
				return
			var i := node_at(e.position)
			if i >= 0:
				cursor = i
				queue_redraw()
				node_tapped.emit(i)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var dir := Vector2.ZERO
			if e.is_action("ui_left"):
				dir = Vector2.LEFT
			elif e.is_action("ui_right"):
				dir = Vector2.RIGHT
			elif e.is_action("ui_up"):
				dir = Vector2.UP
			elif e.is_action("ui_down"):
				dir = Vector2.DOWN
			elif e.is_action("ui_accept"):
				node_tapped.emit(cursor)
				accept_event()
				return
			else:
				return
			var best := -1
			var bs := 1.0e9
			var here := npos(cursor)
			for i in (s["nodes"] as Array).size():
				if i == cursor:
					continue
				var d := npos(i) - here
				var along := d.dot(dir)
				if along <= 4.0:
					continue
				var across := absf(d.dot(Vector2(-dir.y, dir.x)))
				var sc := d.length() + across * 1.5
				if sc < bs:
					bs = sc
					best = i
			if best >= 0:
				cursor = best
				queue_redraw()
				node_tapped.emit(-1 - best)      # a cursor move only (negative index): the screen shows a path preview
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	static func _box(face: Color, edge: Color, radius: int, bw: int) -> StyleBoxFlat:
		var key := "%s|%s|%d|%d" % [face.to_html(), edge.to_html(), radius, bw]
		if not _boxes.has(key):
			_boxes[key] = UI.box(face, edge, radius, bw, 0)
		return _boxes[key]

	## Words on a small paper label centred on `p`, so they read over any road. Returns the lower edge.
	func _tag(font: Font, p: Vector2, t: String, sz: int, ink: Color, face: Color = UI.PAPER_LIGHT, edge: Color = Color(UI.INK, 0.35)) -> float:
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var th := font.get_ascent(sz) + font.get_descent(sz)
		var r := Rect2(p.x - tw * 0.5 - 6.0, p.y, tw + 12.0, th + 1.0)
		draw_style_box(_box(face, edge, 6, 1), r)
		draw_string(font, Vector2(p.x - tw * 0.5, p.y + font.get_ascent(sz)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink)
		return r.end.y + 1.0

	## A route in two strokes, ink edge first.
	func _route(a: Vector2, b: Vector2, face: Color, wd: float) -> void:
		draw_line(a, b, UI.INK_SOFT, wd + 3.0, true)
		draw_line(a, b, face, wd, true)

	func _draw() -> void:
		if s.is_empty():
			return
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var fsz := int(clampf(k_scale() * 2.1, 13.0, 20.0))
		var raining := SL.is_rain(s, int(s["day"]))
		draw_style_box(_box(UI.PAPER.lerp(UI.WASH_INDIGO, 0.6) if raining else UI.PAPER, UI.GOLD if has_focus() else UI.INK, 14, 4 if has_focus() else 3), Rect2(Vector2.ZERO, size))
		_draw_land(raining)
		var tom := SL.forecast(s, int(s["day"]) + 1)
		var selu: Dictionary = (s["units"][sel] as Dictionary) if sel >= 0 and sel < (s["units"] as Array).size() else {}
		# the routes: highlight below, then the road itself, then its number of days
		for e: int in preview:
			var pp := edge_pts(e)
			draw_line(pp[0], pp[1], UI.GOLD_LIGHT, 20.0, true)
		if not selu.is_empty():
			for e: int in selu["path"]:
				var pp2 := edge_pts(e)
				draw_line(pp2[0], pp2[1], C_GOLD, 20.0, true)
		for e in (s["edges"] as Array).size():
			var ed: Dictionary = s["edges"][e]
			var pts := edge_pts(e)
			var a: Vector2 = pts[0]
			var b: Vector2 = pts[1]
			if (tom["haz"] as Array).has(e):
				draw_line(a, b, Color(C_RED, 0.55), 17.0, true)
			match str(ed["kind"]):
				"river":
					_route(a, b, C_RIVER, 9.0)
					draw_line(a, b, Color(UI.PAPER_LIGHT, 0.5), 2.0, true)
				"trail":
					var n := maxi(1, int(a.distance_to(b) / 13.0))
					var dashes := PackedVector2Array()
					for j in n:
						dashes.append(a.lerp(b, float(j) / n))
						dashes.append(a.lerp(b, (float(j) + 0.58) / n))
					draw_multiline(dashes, C_TRAIL, 4.5)
				_:
					_route(a, b, Color("a9a295"), 7.0)
					draw_line(a, b, Color(UI.PAPER_LIGHT, 0.7), 1.5, true)
		for e in (s["edges"] as Array).size():
			var ed: Dictionary = s["edges"][e]
			var pts := edge_pts(e)
			var mid: Vector2 = (pts[0] as Vector2).lerp(pts[1], 0.5)
			var th := font.get_ascent(fsz) + font.get_descent(fsz)
			_tag(font, mid - Vector2(0, th * 0.5), str(int(ed["days"])), fsz, UI.INK, UI.PAPER_LIGHT, UI.INK)
			if int(ed["risk"]) > 0:
				_tag(font, mid + Vector2(fsz + 5.0, -th * 0.5), "!".repeat(int(ed["risk"])), fsz, UI.PAPER_LIGHT, UI.RED, UI.INK)
			if bool(ed["cover"]):
				draw_circle(mid + Vector2(-fsz - 4.0, 0), 7.0, UI.INK, true, -1.0, true)
				draw_circle(mid + Vector2(-fsz - 4.0, 0), 5.5, C_GREEN, true, -1.0, true)
		# places
		var r := nrad()
		for i in (s["nodes"] as Array).size():
			_draw_place(font, fsz, i, r)
		var cc := npos(cursor)
		draw_arc(cc, r + 8.0, 0.0, TAU, 32, UI.INK if has_focus() else Color(UI.INK, 0.4), 7.0 if has_focus() else 3.0, true)
		draw_arc(cc, r + 8.0, 0.0, TAU, 32, C_GOLD if has_focus() else Color(C_GOLD, 0.6), 4.0 if has_focus() else 2.0, true)
		for u: Dictionary in s["units"]:
			_draw_unit(font, u)

	## Rice fields, hills and rain: quiet marks away from the routes, always in the same places.
	func _draw_land(raining: bool) -> void:
		var ink := Color(UI.INK_SOFT, 0.2)
		var marks := PackedVector2Array()
		for i in 26:
			var p := Vector2(fposmod(i * 0.381966 + 0.07, 1.0), fposmod(i * 0.724, 1.0)) * (size - Vector2(70, 50)) + Vector2(30, 28)
			if i % 3 == 0:
				for h: Array in [[-13.0, 8.0], [0.0, 15.0], [13.0, 9.0]]:
					marks.append_array([p + Vector2(float(h[0]) - 9.0, 0), p + Vector2(float(h[0]), -float(h[1])), p + Vector2(float(h[0]), -float(h[1])), p + Vector2(float(h[0]) + 9.0, 0)])
			else:
				for j in 3:
					marks.append_array([p + Vector2(j * 9.0, 0), p + Vector2(j * 9.0 - 3.0, -8.0), p + Vector2(j * 9.0, 0), p + Vector2(j * 9.0 + 3.0, -8.0)])
		draw_multiline(marks, ink, 2.0)
		if raining:
			var drops := PackedVector2Array()
			for i in 60:
				var p := Vector2(fposmod(i * 0.618034, 1.0), fposmod(i * 0.271, 1.0)) * (size - Vector2(30, 30)) + Vector2(18, 8)
				drops.append(p)
				drops.append(p + Vector2(-5, 15))
			draw_multiline(drops, Color(UI.INDIGO, 0.35), 2.0)

	func _draw_place(font: Font, fsz: int, i: int, r: float) -> void:
		var nd: Dictionary = s["nodes"][i]
		var p := npos(i)
		var kind := str(nd["kind"])
		var col: Color = {"depot": UI.GOLD, "camp": C_RED, "village": Color("8fb25a")}.get(kind, UI.PAPER_SHADE)
		if bool(nd["rest"]):
			draw_circle(p, r + 5.0, C_GREEN, true, -1.0, true)
			draw_circle(p, r + 2.0, UI.PAPER_LIGHT, true, -1.0, true)
		draw_circle(p, r, UI.INK, true, -1.0, true)
		draw_circle(p, r - 2.5, col, true, -1.0, true)
		if kind == "depot" or kind == "village":  # a house: the store has a wide door
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.68, -0.05) * r, p + Vector2(0, -0.62) * r, p + Vector2(0.68, -0.05) * r]), UI.INK)
			draw_rect(Rect2(p + Vector2(-0.44, -0.05) * r, Vector2(0.88, 0.55) * r), UI.INK)
			var door := 0.5 if kind == "depot" else 0.24
			draw_rect(Rect2(p + Vector2(-door * 0.5, 0.1) * r, Vector2(door, 0.4) * r), col)
		elif kind == "camp":  # a tent
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.62, 0.42) * r, p + Vector2(0, -0.6) * r, p + Vector2(0.62, 0.42) * r]), UI.PAPER_LIGHT)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.2, 0.42) * r, p + Vector2(0, -0.1) * r, p + Vector2(0.2, 0.42) * r]), UI.INK)
		var y := _tag(font, Vector2(p.x, p.y + r + 10.0), str(names[i]), fsz, UI.INK)
		var stock := ""
		for g in SL.GOODS:
			var n := int((nd["stock"] as Dictionary).get(g, 0))
			if n > 0:
				stock += "%s%d " % [str(goods_i.get(g, "?")), n]
		if stock != "":
			y = _tag(font, Vector2(p.x, y), stock.strip_edges(), fsz - 1, UI.INK, UI.GOLD_LIGHT)
		var asks := ""
		var all_in := true
		for d: Dictionary in s["dem"]:
			if int(d["node"]) == i:
				asks += "%s %d/%d (%d)  " % [str(goods_i.get(str(d["good"]), "?")), int(d["got"]), int(d["n"]), int(d["by"])]
				all_in = all_in and int(d["got"]) >= int(d["n"])
		if asks != "":
			y = _tag(font, Vector2(p.x, y), asks.strip_edges(), fsz - 1, UI.GREEN_DEEP if all_in else UI.RED_DEEP, UI.WASH_JADE if all_in else UI.WASH_RED)
		if int(nd["seize"]) > 0 and int(nd["seize"]) >= int(s["day"]):
			_tag(font, Vector2(p.x, y), "x %d" % int(nd["seize"]), fsz, UI.PAPER_LIGHT, UI.RED)

	func _draw_unit(font: Font, u: Dictionary) -> void:
		var cp := chip_pos(u)
		var h := chip()
		var selected := int(u["id"]) == sel
		var rc := Rect2(cp - Vector2(h, h), Vector2(h, h) * 2.0)
		if selected:
			draw_style_box(_box(UI.INK, UI.INK, 10, 0), rc.grow(5.0))
			draw_style_box(_box(UI.GOLD, UI.GOLD, 9, 0), rc.grow(3.5))
		draw_style_box(_box(C_UNIT, UI.INK if selected else UI.PAPER_LIGHT, 7, 2), rc)
		Glyph.paint(self, str(u["type"]), cp, h * 0.78, UI.PAPER_LIGHT, C_UNIT)
		var ct := SL.cargo_total(u)
		if ct > 0:
			var at := rc.position + Vector2(h * 2.0, 0)
			draw_circle(at, 10.0, UI.INK, true, -1.0, true)
			draw_circle(at, 8.5, C_GOLD, true, -1.0, true)
			draw_string(font, at + Vector2(-10, (font.get_ascent(14) - font.get_descent(14)) * 0.5), str(ct), HORIZONTAL_ALIGNMENT_CENTER, 20, 14, UI.INK)
		if int(u["edge"]) < 0 and str(u["wait"]) == "tired":
			draw_line(Vector2(rc.position.x, rc.end.y + 4.0), Vector2(rc.end.x, rc.end.y + 4.0), C_RED, 4.0)


## The kind of transport as a small picture (the unit list and the map use the same ones).
class Glyph extends Control:
	var type := ""
	var px := 34.0

	func _init(t: String = "", size_px: float = 34.0) -> void:
		type = t
		px = size_px
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(MapView._box(C_UNIT, UI.INK, 7, 2), Rect2(Vector2.ZERO, Vector2(px, px)))
		paint(self, type, Vector2(px, px) * 0.5, px * 0.39, UI.PAPER_LIGHT, C_UNIT)

	static func paint(ci: CanvasItem, t: String, c: Vector2, r: float, ink: Color, hole: Color) -> void:
		var wd := maxf(1.6, r * 0.15)
		match t:
			"porter":  # shoulder pole with two baskets
				ci.draw_circle(c + Vector2(0, -0.62) * r, r * 0.2, ink, true, -1.0, true)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.38, -0.66) * r, c + Vector2(0, -1.02) * r, c + Vector2(0.38, -0.66) * r]), ink)
				ci.draw_line(c + Vector2(0, -0.45) * r, c + Vector2(0, 0.25) * r, ink, wd * 1.7)
				ci.draw_line(c + Vector2(0, 0.2) * r, c + Vector2(-0.26, 0.95) * r, ink, wd * 1.2)
				ci.draw_line(c + Vector2(0, 0.2) * r, c + Vector2(0.26, 0.95) * r, ink, wd * 1.2)
				ci.draw_line(c + Vector2(-0.95, -0.28) * r, c + Vector2(0.95, -0.28) * r, ink, wd)
				for x: float in [-0.8, 0.8]:
					ci.draw_line(c + Vector2(x, -0.28) * r, c + Vector2(x, 0.2) * r, ink, wd * 0.6)
					ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x - 0.28, 0.2) * r, c + Vector2(x + 0.28, 0.2) * r, c + Vector2(x + 0.18, 0.55) * r, c + Vector2(x - 0.18, 0.55) * r]), ink)
			"boat":
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.0, 0.25) * r, c + Vector2(1.0, 0.25) * r, c + Vector2(0.62, 0.8) * r, c + Vector2(-0.62, 0.8) * r]), ink)
				ci.draw_line(c + Vector2(0, 0.3) * r, c + Vector2(0, -0.95) * r, ink, wd)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.12, -0.9) * r, c + Vector2(0.85, 0.05) * r, c + Vector2(0.12, 0.05) * r]), ink)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -0.6) * r, c + Vector2(-0.12, 0.05) * r, c + Vector2(-0.62, 0.05) * r]), ink)
			"elephant":
				ci.draw_circle(c + Vector2(-0.18, -0.1) * r, r * 0.56, ink, true, -1.0, true)
				ci.draw_circle(c + Vector2(0.52, -0.28) * r, r * 0.36, ink, true, -1.0, true)
				ci.draw_line(c + Vector2(0.8, -0.2) * r, c + Vector2(0.9, 0.62) * r, ink, wd * 1.5)
				for x: float in [-0.52, 0.12]:
					ci.draw_line(c + Vector2(x, 0.2) * r, c + Vector2(x, 0.88) * r, ink, wd * 2.0)
				ci.draw_arc(c + Vector2(0.36, -0.22) * r, r * 0.24, 0.6, 4.2, 10, hole, wd * 0.7, true)
				ci.draw_circle(c + Vector2(0.64, -0.36) * r, r * 0.07, hole, true, -1.0, true)
			"cart":
				ci.draw_rect(Rect2(c + Vector2(-0.85, -0.5) * r, Vector2(1.25, 0.6) * r), ink)
				ci.draw_line(c + Vector2(0.3, 0.05) * r, c + Vector2(1.0, 0.05) * r, ink, wd)
				_wheel(ci, c + Vector2(-0.24, 0.42) * r, r * 0.46, ink, hole, wd)
			"bicycle":
				_wheel(ci, c + Vector2(-0.55, 0.38) * r, r * 0.42, ink, hole, wd)
				_wheel(ci, c + Vector2(0.55, 0.38) * r, r * 0.42, ink, hole, wd)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-0.55, 0.38) * r, c + Vector2(-0.25, -0.3) * r, c + Vector2(0.4, -0.3) * r, c + Vector2(0.02, 0.38) * r,
					c + Vector2(-0.25, -0.3) * r]), ink, wd, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(0.55, 0.38) * r, c + Vector2(0.34, -0.65) * r, c + Vector2(0.66, -0.72) * r]), ink, wd, true)
				ci.draw_rect(Rect2(c + Vector2(-0.75, -0.72) * r, Vector2(0.72, 0.4) * r), ink)
			"truck":
				ci.draw_rect(Rect2(c + Vector2(-1.0, -0.6) * r, Vector2(1.22, 0.95) * r), ink)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.32, -0.3) * r, c + Vector2(0.72, -0.3) * r, c + Vector2(1.0, 0.02) * r, c + Vector2(1.0, 0.35) * r, c + Vector2(0.32, 0.35) * r]), ink)
				for x: float in [-0.55, 0.6]:
					ci.draw_circle(c + Vector2(x, 0.45) * r, r * 0.33, hole, true, -1.0, true)
					ci.draw_circle(c + Vector2(x, 0.45) * r, r * 0.23, ink, true, -1.0, true)

	static func _wheel(ci: CanvasItem, c: Vector2, r: float, ink: Color, hole: Color, wd: float) -> void:
		ci.draw_circle(c, r + wd * 0.5, hole, true, -1.0, true)
		ci.draw_arc(c, r - wd * 0.5, 0.0, TAU, 20, ink, wd, true)
		ci.draw_circle(c, wd * 0.8, ink, true, -1.0, true)


var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var sel := -1
var running := false
var speed := 1
var acc := 0.0
var assist := false
var safe_route := false
var log_lines: Array = []
var _body: VBoxContainer
var _map: MapView
var _row: Control
var _day_lbl: Label
var _score_lbl: Label
var _score_shown := 0
var _weather: Label
var _hud: Label                 # next deadline
var _dem: Label
var _fc: Label
var _unit_words: Array = []
var _uinfo: Label
var _status: Label
var _log: Label
var _play_btn: Button
var _speed_btns: Dictionary = {}
var _load_btns: Dictionary = {}
var _unload_btn: Button
var _stop_btn: Button
var _safe_btn: Button
var _unit_btns: Array = []
var _in_play := false
var _result_shown := false
var _help: Control = null


func _ready() -> void:
	Sfx.music("story")
	assist = bool(Save.get_v("hc_assist", false))
	_body = Shell.open(self, Loc.t("hc_title"), str(args.get("back", "explore")), {
		"help": _help_steps() + [Loc.t("hc_legend")], "keys": Loc.t("hc_keys"), "on_help": _on_help})
	_day_lbl = Shell.stat(_body, "day", "clock")
	_score_lbl = Shell.stat(_body, "score", "coin")
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


## "1) ... 2) ..." -> one step each.
func _help_steps() -> Array:
	var out: Array = []
	var words := Loc.t("hc_help_body")
	for i in range(1, 9):
		var at := words.find("%d) " % i)
		if at < 0:
			break
		var end := words.find(" %d) " % (i + 1), at)
		out.append(words.substr(at + 3, (end if end >= 0 else words.length()) - at - 3))
	return out if not out.is_empty() else [words]


## The days stand still while the rules are open.
func _on_help(open: bool) -> void:
	if open and running:
		running = false
		_refresh()


func _clear() -> void:
	_in_play = false
	running = false
	_map = null
	_row = null
	_help = null
	_unit_words.clear()
	_load_btns.clear()
	_speed_btns.clear()
	_unit_btns.clear()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map_d(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _lid(i: int) -> String:
	return str(SL.levels()[i]["id"])


func stars_of(i: int) -> int:
	return int(_map_d("hc_stars").get(_lid(i), 0))


func unlocked(i: int) -> bool:
	return i == 0 or stars_of(i - 1) >= 1


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var n := SL.level_count()
	if n == 0:
		Shell.intro(_body, {"steps": [Loc.t("hc_empty")]})
		return
	var cleared := 0
	var total := 0
	var cards: Array = []
	var first: Button = null   # the newest open level
	for i in n:
		var st := stars_of(i)
		total += st
		if st >= 1:
			cleared += 1
		var lv: Dictionary = SL.levels()[i]
		var open := unlocked(i)
		var played := _map_d("hc_stars").has(_lid(i))
		var name := Loc.t("hc_level_btn") % [i + 1, Loc.pick(lv["name"])] if open else Shell.lock_line(Loc.t("hc_level_locked") % (i + 1), unlocked(i - 1))
		var tail := Loc.t("hc_level_stars") % st if played else Loc.t("hc_level_new")
		var line := _best_words(int(_map_d("hc_best").get(_lid(i), 0))) if played else tail[0].to_upper() + tail.substr(1)
		var b := Lists.level_card(i + 1, Loc.pick(lv["name"]) if open else name, line,
			"%s (%s)" % [name, tail] if open else name, st, open, played, open_level.bind(i))
		cards.append(b)
		if open:
			first = b
	var steps: Array = Shell.steps([Loc.t("hc_intro")])
	if cleared == n:
		steps.append(Loc.t("hc_all_done"))
	Shell.intro(_body, {"lead": Loc.t("hc_progress") % [cleared, n, total], "steps": steps, "extra": Lists.level_list(_assist_box(), cards),
		"wide": true, "note": Loc.t("hc_note"), "seal": "best" if total >= n * 3 else ("good" if cleared >= n else "")})
	if first:
		first.grab_focus()


func _best_words(n: int) -> String:
	return Loc.pick({"vi": "Kỷ lục: %d", "en": "Best: %d"}) % n


func _assist_box() -> CheckButton:
	var ab := CheckButton.new()
	ab.text = Loc.t("hc_assist")
	ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab.button_pressed = assist
	ab.custom_minimum_size = Vector2(0, 56)
	ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ab.toggled.connect(func(on: bool):
		assist = on
		if not s.is_empty():
			s["assist"] = on
		Save.set_v("hc_assist", on)
		Save.save())
	return ab


# ---- play ----------------------------------------------------------------------------------------

func open_level(i: int) -> void:
	if i < 0 or i >= SL.level_count():
		_show_home()
		return
	li = i
	s = SL.new_game(i)
	s["assist"] = assist
	sel = -1
	acc = 0.0
	speed = 1
	safe_route = false
	log_lines = []
	_result_shown = false
	_build_play()
	if not bool(Save.get_v("hc_seen", false)):
		_show_help()


func _names() -> Array:
	var out: Array = []
	for nd: Dictionary in SL.levels()[li]["nodes"]:
		out.append(Loc.pick(nd))
	return out


func _btn(text: String, cb: Callable, h: float = 56.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _build_play() -> void:
	_clear()
	_in_play = true
	_score_shown = 0
	var lv: Dictionary = SL.levels()[li]
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(row)
	_row = row
	# left: what this level is about, the map, what just happened
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", UI.S2)
	row.add_child(left)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UI.S3)
	left.add_child(top)
	var name_l := UI.heading(Loc.t("hc_level_btn") % [li + 1, Loc.pick(lv["name"])], UI.T_H3)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	var sky := UI.badge("")
	_weather = sky.get_child(0)
	top.add_child(sky)
	var due := UI.badge("", "red")
	_hud = due.get_child(0)
	top.add_child(due)
	_map = MapView.new()
	_map.names = _names()
	for g in SL.GOODS:
		_map.goods_i[g] = Loc.t("hc_gi_" + g)
	_map.setup(s)
	_map.node_tapped.connect(_on_node_signal)
	_map.unit_tapped.connect(select_unit)
	left.add_child(_map)
	_status = UI.label(str(lv["hint"][Loc.lang]), UI.T_CAPTION, UI.INK)
	left.add_child(UI.well(_status))
	# right: clock, units, orders for the chosen unit, goods wanted
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(380, 0)
	right.add_theme_constant_override("separation", UI.S2)
	row.add_child(right)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", UI.S2)
	var room := Lists.ring_room(side)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(room)
	# with enough height the clock and the orders stay in sight and only the lists between them scroll
	var tall := get_viewport_rect().size.y >= 600.0
	var clock := HBoxContainer.new()
	clock.add_theme_constant_override("separation", UI.S2)
	(right if tall else side).add_child(clock)
	right.add_child(sc)
	_play_btn = UI.primary(UI.button(Loc.t("hc_play"), toggle_run, Vector2(0, 60)))
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock.add_child(_play_btn)
	for spv: int in [1, 2]:
		var sb := UI.button("%dx" % spv, set_speed.bind(spv), Vector2(60, 60))
		clock.add_child(sb)
		_speed_btns[spv] = sb
	clock.add_child(UI.button(Loc.t("hc_step"), tick, Vector2(90, 60)))
	side.add_child(UI.heading(Loc.t("hc_units_title"), UI.T_BODY, UI.INDIGO))
	for u: Dictionary in s["units"]:
		side.add_child(_unit_button(u))
	_uinfo = UI.label("", UI.T_CAPTION, UI.INK_SOFT)
	var orders := VBoxContainer.new()
	orders.add_theme_constant_override("separation", UI.S2)
	(right if tall else side).add_child(orders)
	orders.add_child(_uinfo)
	var used := {}   # goods this level has at all
	for nd: Dictionary in s["nodes"]:
		for g: String in nd["stock"]:
			used[g] = true
	for d: Dictionary in s["dem"]:
		used[str(d["good"])] = true
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", UI.S2)
	gr.add_theme_constant_override("v_separation", UI.S2)
	orders.add_child(gr)
	for g: String in SL.GOODS:
		var lb := UI.tone(_btn(Loc.t("hc_load") % Loc.t("hc_g_" + g), do_load.bind(g)), "gold")
		lb.visible = used.has(g)
		gr.add_child(lb)
		_load_btns[g] = lb
	_unload_btn = _btn(Loc.t("hc_unload"), do_unload)
	gr.add_child(_unload_btn)
	_stop_btn = _btn(Loc.t("hc_stop"), do_stop)
	gr.add_child(_stop_btn)
	_safe_btn = _btn("", toggle_safe)
	orders.add_child(_safe_btn)
	var wants := VBoxContainer.new()
	wants.add_theme_constant_override("separation", UI.S2)
	_dem = UI.label("", UI.T_CAPTION, UI.INK)
	wants.add_child(_dem)
	_fc = UI.label("", UI.T_CAPTION, UI.INDIGO)
	wants.add_child(_fc)
	_log = UI.label("", UI.T_CAPTION, UI.INK_SOFT)
	wants.add_child(_log)
	side.add_child(UI.card(wants))
	side.add_child(UI.label(Loc.pick(lv["brief"]), UI.T_CAPTION, UI.INK))
	side.add_child(_assist_box())
	side.add_child(UI.quiet(_btn(Loc.t("hc_levels"), _show_home)))
	side.add_child(UI.label(Loc.t("hc_game_only"), UI.T_MICRO, UI.INK_SOFT))
	_refresh()
	_map.grab_focus()


## One unit: its picture, what it is, and below that its load and where it stands.
func _unit_button(u: Dictionary) -> Button:
	var b := UI.button("", select_unit.bind(int(u["id"])), Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	row.add_child(Glyph.new(str(u["type"]), 40.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var head := UI.label("", UI.T_CAPTION, UI.INK)
	head.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	words.add_child(head)
	var line := UI.label("", UI.T_MICRO, UI.INK)
	words.add_child(line)
	Lists.fill_button(b, row, 64.0)
	_unit_btns.append(b)
	_unit_words.append([head, line])
	return b


## First visit: what this level asks and how to play, over the map.
func _show_help() -> void:
	if _help != null or _row == null:
		return
	running = false
	_row.visible = false
	var lv: Dictionary = SL.levels()[li]
	_help = Shell.intro(_body, {"lead": Loc.pick(lv["name"]), "steps": _help_steps(), "aside": UI.well(UI.label(Loc.pick(lv["brief"]), UI.T_BODY, UI.INK)),
		"note": Loc.t("hc_game_only"), "start_text": Loc.t("hc_help_ok"), "start": _close_help})


func _close_help() -> void:
	Save.set_v("hc_seen", true)
	Save.save()
	if _help != null:
		var box := _help.get_parent()
		_body.remove_child(box)
		box.queue_free()
		_help = null
	if _row:
		_row.visible = true
		_map.grab_focus()


# ---- helpers for text -------------------------------------------------------------------------------

func _nm(i: int) -> String:
	return str(_map.names[i]) if _map and i >= 0 and i < _map.names.size() else ""


func unit_label(u: Dictionary) -> String:
	var same := 0
	var rank := 0
	for v: Dictionary in s["units"]:
		if str(v["type"]) == str(u["type"]):
			same += 1
			if int(v["id"]) <= int(u["id"]):
				rank += 1
	return "%s %d" % [Loc.t("hc_u_" + str(u["type"])), rank] if same > 1 else Loc.t("hc_u_" + str(u["type"]))


func cargo_text(u: Dictionary) -> String:
	var parts: Array = []
	for g in SL.GOODS:
		var n := int((u["cargo"] as Dictionary).get(g, 0))
		if n > 0:
			parts.append("%s %d" % [Loc.t("hc_g_" + g), n])
	return ", ".join(parts) if not parts.is_empty() else Loc.t("hc_empty_cargo")


func _unit_line(u: Dictionary) -> String:
	var where := ""
	if int(u["edge"]) >= 0:
		where = Loc.t("hc_to") % _nm(int(u["to"]))
	else:
		where = Loc.t("hc_at") % _nm(int(u["node"]))
		if not (u["path"] as Array).is_empty():
			var e: int = (u["path"] as Array)[0]
			where += " > " + _nm(SL.other_end(s, e, int(u["node"])))
		if str(u["wait"]) != "":
			where += " (" + Loc.t("hc_wait_" + str(u["wait"])) + ")"
	var stam := "" if SL.unit_stam_max(u) > 50 else "  " + Loc.t("hc_stam") % [int(u["stam"]), SL.unit_stam_max(u)]
	return "%s | %s | %s%s" % [unit_label(u), cargo_text(u), where, stam]


func next_deadline() -> int:
	var best := -1
	for d: Dictionary in s["dem"]:
		if int(d["got"]) < int(d["n"]) and int(d["by"]) >= int(s["day"]) and (best < 0 or int(d["by"]) < best):
			best = int(d["by"])
	return best


func _refresh() -> void:
	if s.is_empty() or _map == null:
		return
	var day := int(s["day"])
	var nd := next_deadline()
	_day_lbl.text = Loc.t("hc_day") % [day, int(s["limit"])]
	_weather.text = Loc.t("hc_rain") if SL.is_rain(s, day) else Loc.t("hc_clear")
	_hud.text = (Loc.t("hc_deadline") % [nd, nd - day]) if nd >= 0 else Loc.t("hc_no_deadline")
	var got := SL.score(s)
	_score_lbl.text = "%d/%d" % [got, SL.max_points(s)]
	if got > _score_shown:
		Shell.bump(_score_lbl)
	_score_shown = got
	var dl_lines: Array = []
	for d: Dictionary in s["dem"]:
		dl_lines.append(Loc.t("hc_dem_line") % [_nm(int(d["node"])), Loc.t("hc_g_" + str(d["good"])), int(d["got"]), int(d["n"]), int(d["by"])])
	_dem.text = Loc.t("hc_score_now") % [SL.score(s), SL.max_points(s), SL.star_need(s, 0)] + "\n" + "\n".join(PackedStringArray(dl_lines))
	var fc := SL.forecast(s, day + 1)
	var parts: Array = [Loc.t("hc_fc_rain") if bool(fc["rain"]) else Loc.t("hc_fc_clear")]
	for e: int in fc["haz"]:
		var ed: Dictionary = s["edges"][e]
		parts.append(Loc.t("hc_fc_haz") % [_nm(int(ed["a"])), _nm(int(ed["b"]))])
	_fc.text = Loc.t("hc_fc") + " " + "; ".join(PackedStringArray(parts))
	_map.s = s
	_map.sel = sel
	_map.frac = 0.0 if not running else clampf(acc / _day_sec(), 0.0, 1.0)
	var here_stock := {}
	if sel >= 0:
		var u: Dictionary = s["units"][sel]
		_uinfo.text = Loc.t("hc_selected") % unit_label(u)
		if int(u["edge"]) < 0:
			here_stock = (s["nodes"][int(u["node"])] as Dictionary)["stock"]
	else:
		_uinfo.text = Loc.t("hc_select_none")
	var can_edit := sel >= 0 and int((s["units"][sel] as Dictionary)["edge"]) < 0 and not bool(s["finished"])
	for g in SL.GOODS:
		(_load_btns[g] as Button).disabled = not (can_edit and int(here_stock.get(g, 0)) > 0)
	_unload_btn.disabled = not (can_edit and SL.cargo_total(s["units"][sel]) > 0)
	_stop_btn.disabled = sel < 0 or (s["units"][sel] as Dictionary)["path"].is_empty()
	_safe_btn.text = Loc.t("hc_safe_on") if safe_route else Loc.t("hc_safe_off")
	_play_btn.text = Loc.t("hc_pause") if running else Loc.t("hc_play")
	for sp in _speed_btns:
		UI.selected(_speed_btns[sp], sp == speed)
	for k in _unit_btns.size():
		var ub: Button = _unit_btns[k]
		var parts2 := _unit_line(s["units"][k]).split(" | ")
		ub.accessibility_name = ", ".join(parts2)
		(_unit_words[k][0] as Label).text = "%s · %s" % [parts2[0], parts2[1]]
		(_unit_words[k][1] as Label).text = parts2[2]
		UI.tone(ub, "jade") if k == sel else UI.quiet(ub)
	_log.visible = not log_lines.is_empty()
	_log.text = "\n".join(PackedStringArray(log_lines.slice(maxi(0, log_lines.size() - 3))))
	_map.preview = []
	_map.queue_redraw()


func _day_sec() -> float:
	return DAY_SEC_ASSIST if assist else DAY_SEC


func _say(t: String) -> void:
	if _status:
		_status.text = t


# ---- actions (also called by tests) ------------------------------------------------------------------

func select_unit(uid: int) -> bool:
	if s.is_empty() or uid < 0 or uid >= (s["units"] as Array).size():
		return false
	sel = uid if sel != uid else -1
	Sfx.play("click")
	_refresh()
	return sel == uid


func _units_at(node: int) -> Array:
	var out: Array = []
	for u: Dictionary in s["units"]:
		if int(u["edge"]) < 0 and int(u["node"]) == node:
			out.append(int(u["id"]))
	return out


func _on_node_signal(i: int) -> void:
	if i < 0:
		_cursor_preview(-1 - i)
	else:
		tap_node(i)


## Keyboard / gamepad cursor moved: preview the path of the selected unit to that node.
func _cursor_preview(i: int) -> void:
	if sel < 0 or s.is_empty():
		return
	var u: Dictionary = s["units"][sel]
	_map.preview = SL.path_for(s, u, i, safe_route)
	_map.queue_redraw()


## Tap on a node: with no unit selected pick a unit standing there; with one selected send it there.
## Returns "" or a refusal code.
func tap_node(i: int) -> String:
	if s.is_empty() or _result_shown:
		return "done"
	if sel < 0:
		var here := _units_at(i)
		if here.is_empty():
			_say(Loc.t("hc_err_nounit"))
			return "nounit"
		select_unit(int(here[0]))
		return ""
	var u: Dictionary = s["units"][sel]
	if int(u["edge"]) < 0 and int(u["node"]) == i:
		var here2 := _units_at(i)
		var at := here2.find(sel)
		if here2.size() > 1:
			sel = int(here2[(at + 1) % here2.size()])
			_refresh()
			return ""
		return "here"
	var why := SL.go(s, sel, i, safe_route)
	if why != "":
		_say(Loc.t("hc_err_" + why))
		Sfx.play("bad")
		return why
	Sfx.play("click")
	_say(Loc.t("hc_ok_go") % [unit_label(u), _nm(i)])
	_map.preview = (u["path"] as Array).duplicate()
	_refresh()
	return ""


func do_load(good: String) -> String:
	if sel < 0:
		return "unit"
	var why := SL.load_cargo(s, sel, good)
	if why != "":
		_say(Loc.t("hc_err_" + why))
		Sfx.play("bad")
	else:
		Sfx.play("good")
		_say(Loc.t("hc_ok_load") % cargo_text(s["units"][sel]))
	_refresh()
	return why


func do_unload() -> String:
	if sel < 0:
		return "unit"
	var why := SL.unload(s, sel)
	if why != "":
		_say(Loc.t("hc_err_" + why))
		Sfx.play("bad")
	else:
		Sfx.play("good")
		_say(Loc.t("hc_ok_unload"))
	_refresh()
	return why


func do_stop() -> void:
	if sel >= 0 and not s.is_empty():
		SL.stop(s, sel)
		_say(Loc.t("hc_ok_stop"))
		_refresh()


func toggle_safe() -> void:
	safe_route = not safe_route
	_refresh()


func toggle_run() -> void:
	if s.is_empty() or _result_shown or bool(s["finished"]):
		return
	running = not running
	acc = 0.0
	_refresh()


func set_speed(v: int) -> void:
	speed = v
	_refresh()


func _process(delta: float) -> void:
	if not running or s.is_empty() or _result_shown or not _in_play:
		return
	acc += delta * float(speed)
	var ds := _day_sec()
	if acc >= ds:
		acc -= ds
		tick()
	elif _map:
		_map.frac = acc / ds
		_map.queue_redraw()


## One day passes (the clock calls this; the "+1 day" button too).
func tick() -> Dictionary:
	if s.is_empty() or _result_shown or bool(s["finished"]):
		return {}
	var rep := SL.step(s)
	for ev: Array in rep["events"]:
		match str(ev[0]):
			"arrive":
				if int(ev[2]) > 0:
					log_lines.append(Loc.t("hc_ev_deliver") % [unit_label(s["units"][int(ev[1])]), int(ev[2])])
					Sfx.play("good")
			"hazard":
				log_lines.append(Loc.t("hc_ev_hazard") % [unit_label(s["units"][int(ev[1])]), int(ev[2])])
				Sfx.play("bad")
			"seized":
				log_lines.append(Loc.t("hc_ev_seized") % [_nm(int(ev[1])), int(ev[2])])
				Sfx.play("bad")
			"drop":
				log_lines.append(Loc.t("hc_ev_drop") % [_nm(int(ev[1])), Loc.t("hc_g_" + str(ev[2]))])
	acc = 0.0 if not running else acc
	if bool(s["finished"]):
		running = false
		_finish()
		return rep
	_refresh()
	return rep


func _finish() -> void:
	var sc := SL.score(s)
	var st := SL.stars(s)
	var id := _lid(li)
	var stars_d: Dictionary = _map_d("hc_stars").duplicate()
	var best_d: Dictionary = _map_d("hc_best").duplicate()
	var new_best := sc > int(best_d.get(id, 0))
	if int(stars_d.get(id, -1)) < st:
		stars_d[id] = st
	if int(best_d.get(id, -1)) < sc:
		best_d[id] = sc
	Save.set_v("hc_stars", stars_d)
	Save.set_v("hc_best", best_d)
	Save.set_v("hc_runs", int(Save.get_v("hc_runs", 0)) + 1)
	Save.save()
	_show_result(sc, st, new_best)


func _label_text(label: String) -> String:
	match label:
		"true": return "[color=#3f6b3a]" + Loc.t("hc_label_true") + "[/color]"
		"legend": return "[color=#705314]" + Loc.t("hc_label_legend") + "[/color]"
		"disputed": return "[color=#8a2416]" + Loc.t("hc_label_disputed") + "[/color]"
	return "[color=#555555]" + Loc.t("hc_label_game") + "[/color]"


func _show_result(sc: int, st: int, new_best: bool) -> void:
	_result_shown = true
	_clear()
	Sfx.play("win" if st >= 1 else "lose")
	var learn: Array = []
	var facts := SL.facts()
	var fi := int(SL.levels()[li].get("fact", li))
	if fi < facts.size():
		var f: Dictionary = facts[fi]
		learn = [_label_text(str(f["label"])), f, Loc.t("hc_sources") % "; ".join(PackedStringArray(f["sources"]))]
	var best := int(_map_d("hc_best").get(_lid(li), 0))
	var buttons: Array = [[Loc.t("hc_levels"), _show_home, "quiet"], [Loc.t("hc_retry"), open_level.bind(li), ""]]
	if st >= 1 and li + 1 < SL.level_count():
		buttons.append([Loc.t("hc_next"), open_level.bind(li + 1), "primary"])
	Shell.finish(_body, {"won": st >= 1, "head": Loc.t("hc_result_win") if st >= 1 else Loc.t("hc_result_lose"), "score": sc,
		"score_fmt": "%d/" + str(SL.max_points(s)), "stars": st, "new_best": new_best, "best": _best_words(best) if best > 0 else "",
		"stats": [Loc.t("hc_result_score") % [sc, SL.max_points(s), SL.star_need(s, 0), SL.star_need(s, 1), SL.star_need(s, 2), int(s["lost"])]],
		"learn_title": Loc.t("hc_fact_title"), "learn": learn, "note": Loc.t("hc_game_only"), "buttons": buttons})


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or not _in_play or s.is_empty() or _help != null:
		return
	var k := (e as InputEventKey).keycode
	var used := true
	if k == KEY_SPACE:
		toggle_run()
	elif k == KEY_1 or k == KEY_KP_1:
		set_speed(1)
	elif k == KEY_2 or k == KEY_KP_2:
		set_speed(2)
	elif k == KEY_N:
		tick()
	elif k == KEY_E or k == KEY_Q:
		var n: int = (s["units"] as Array).size()
		var step := 1 if k == KEY_E else -1
		sel = (sel + step + n) % n if sel >= 0 else 0
		_refresh()
	elif k == KEY_L:
		for g in SL.GOODS:
			if sel >= 0 and not (_load_btns[g] as Button).disabled:
				do_load(g)
				break
	elif k == KEY_U:
		do_unload()
	elif k == KEY_X:
		do_stop()
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


## Platform: nothing animates unless the days are running (see Platform.screen_busy).
func platform_idle() -> bool:
	return not running or s.is_empty() or _result_shown or not _in_play
