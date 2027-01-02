extends Control
## The ground of the small map in 3D: shaded paper with the roads, waters and woods of this battle, painted once under the
## dots (run.gd Minimap). Out of the discs of the HUD atlas, so it joins the draw call of the HUD. The 2D map stays as it was.

const HudSkin := preload("res://src/game/hud_skin.gd")
const PAPER := Color("dccba3")
const WATER := Color("9dbcb4")
const SHORE := Color("c9b47e")
const TONES := [["sandbar", Color("e9d6a2")], ["marsh", Color("a3a980")], ["reeds", Color("c3bd82")], ["grass", Color("c3bd82")],
	["forest", Color("8fa26d")], ["road", Color("bf9457")], ["trench", Color("bd9c6a")], ["river", Color("6f9fa3")]]
const STONE := Color("a29679")
const EDGE := Color("b9975e")
const NIGHT := Color(0.74, 0.76, 0.86)
const RIM := 5.0

var _run
var _land


func setup(run, land) -> void:
	_run = run
	_land = land
	show_behind_parent = true
	var day := Color(str(land.scene.get("ground", {}).get("day", "#fffaf0"))).get_luminance()
	self_modulate = Color.WHITE.lerp(NIGHT, clampf((0.92 - day) * 3.0, 0.0, 1.0))   # by lamplight the paper does not outshine the fight
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	run.hud_map.add_child(self)
	run.hud_map.queue_redraw()


func _draw() -> void:
	if _run == null or not HudSkin.map_ready():
		return
	var all := Rect2(Vector2.ZERO, size)
	if _run.hud_map.frame != null:
		draw_style_box(_run.hud_map.frame, all.grow(RIM))
	HudSkin.fill_rect(self, all, PAPER)
	_edge(all)
	if not _run.land:   # water between its banks
		var n := maxf(_land.north(_run.WW * 0.5) / _run.WH, 0.0)
		var s := minf(_land.south(_run.WW * 0.5) / _run.WH, 1.0)
		HudSkin.fill_rect(self, Rect2(0, 0, size.x, n * size.y), SHORE)
		HudSkin.fill_rect(self, Rect2(0, n * size.y, size.x, (s - n) * size.y), WATER)
		HudSkin.fill_rect(self, Rect2(0, s * size.y, size.x, (1.0 - s) * size.y), SHORE)
	if _run.terrain == null:
		return
	for it: Array in TONES:
		for z: Dictionary in _run.terrain.zones:
			if str(z["t"]) != it[0]:
				continue
			if z["kind"] == "line":
				var r := maxf(float(z["hw"]), 15.0)
				var was := Vector2.INF
				for p: Vector2 in z["pts"]:
					var steps := 1 if was == Vector2.INF else maxi(1, int(p.distance_to(was) / (r * 0.7)))
					for i in steps:
						_dot(p if was == Vector2.INF else was.lerp(p, (i + 1.0) / steps), r, it[1])
					was = p
			else:
				var rx := float(z["rx"])
				var ry := float(z["ry"])
				var n := clampi(ceili(maxf(rx, ry) / minf(rx, ry) * 2.5), 1, 9)
				for i in n:
					var t := 0.0 if n == 1 else (i * 2.0 / (n - 1) - 1.0) * (1.0 - minf(rx, ry) / maxf(rx, ry))
					_dot(z["c"] + (Vector2(rx * t, 0) if rx > ry else Vector2(0, ry * t)), minf(rx, ry) * (1.0 - 0.25 * absf(t)), it[1])
	for s: Dictionary in _run.terrain.solids:
		if int(s["kind"]) == 0:
			_dot(s["a"], maxf(float(s["r"]), 22.0), STONE)


## Old paper is darker along its edge.
func _edge(all: Rect2) -> void:
	for i in 3:
		HudSkin.frame_rect(self, all.grow(-3.0 - i * 3.0), Color(EDGE, 0.42 - i * 0.13), 3.0)


## Battle position and radius; never over the edge of the map.
func _dot(p: Vector2, r: float, c: Color) -> void:
	r = minf(r, minf(minf(p.x, _run.WW - p.x), minf(p.y, _run.WH - p.y)) - 12.0)
	if r > 8.0:
		HudSkin.disc(self, Vector2(p.x / _run.WW, p.y / _run.WH) * size, r / _run.WW * size.x, c)
