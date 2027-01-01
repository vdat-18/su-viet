extends RefCounted
## Shells that a rule lets fall (ep22 from the ships, ep25 from the fort): the red warning circle, the shell that comes down in
## the last half second, the column of earth or water. For src/view3d/rules/*.gd. It reads the rule's `shells` [{p, t}] and
## `booms` [{p, age}] and changes nothing of them.

const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const Coords := preload("res://src/view3d/coords.gd")
const SHELL := "projectile/3"
const DOWN := 0.5        # seconds one sees it come

const HOT := Color("ff4a30")   # the red of the HUD comes out as dark wine on the ground
var _done := {}          # places that have had their burst


func step(v, r, size := 1.5, wet := false) -> void:
	for s: Dictionary in r.shells:
		var t := float(s["t"])
		if t < DOWN:
			var k := t / DOWN
			v.put(SHELL, s["p"] + Vector2(-60.0 * k, -50.0 * k), 0.0, 1.3, Color(0.42, 0.38, 0.36), Color(0, 0, 0, 0), 1.0 + 34.0 * k)
	for b: Dictionary in r.booms:
		var p: Vector2 = b["p"]
		if _done.has(p):
			continue
		_done[p] = true
		if wet:
			v.fx.splash(Coords.to3(p, v.level), 2.6)
			v.fx.splash(Coords.to3(p + Vector2(24, -14), v.level), 1.6)
			v.fx.splash(Coords.to3(p + Vector2(-22, 12), v.level), 1.5)
			v.fx.mark(p, 2.0, 7.5, Color(UI.PAPER_LIGHT, 0.9), 1.3, 0.8)
		else:
			v.burst(p, size)
	if r.booms.is_empty() and _done.size() > 24:
		_done.clear()


func marks(c: CanvasItem, r, radius: float, warn: float) -> void:
	var red: Color = Pal.pick("bad", HOT)
	for s: Dictionary in r.shells:
		var p: Vector2 = s["p"]
		var k := clampf(1.0 - float(s["t"]) / warn, 0.0, 1.0)
		DrawKit.disc(c, p, radius, Color(red, 0.10))
		DrawKit.disc(c, p, radius * k, Color(red, 0.34))
		DrawKit.circle_line(c, p, radius, Color(UI.INK, 0.6), 9.0, 40)
		DrawKit.circle_line(c, p, radius, red, 5.0, 40)
		DrawKit.circle_line(c, p, radius - 4.5, Color(UI.PAPER_LIGHT, 0.75), 1.8, 40)   # pale inside: on dark water too
		for d: Vector2 in [Vector2(13, 13), Vector2(13, -13)]:   # a cross as well: not by colour alone
			DrawKit.line(c, p - d, p + d, red, 5.0)
	for b: Dictionary in r.booms:
		var a := clampf(float(b["age"]) / 0.45, 0.0, 1.0)
		DrawKit.circle_line(c, b["p"], radius * (0.5 + 0.5 * a), Color(UI.PAPER_LIGHT, 0.8 * (1.0 - a)), 6.0, 32)


func busy(r) -> bool:
	return not (r.shells.is_empty() and r.booms.is_empty())
