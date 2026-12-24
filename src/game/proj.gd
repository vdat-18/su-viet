class_name Proj
extends Node2D
## Arrow, spear or enemy bolt.

const DrawKit := preload("res://src/game/draw_kit.gd")

var vel := Vector2.ZERO
var dmg := 10.0
var team := 0
var life := 1.0
var pierce := 0
var radius := 8.0
var color := Color("3b2416")
var length := 34.0
var fire := false
var hit_ids: Array = []
var prev := Vector2.INF   # where the last step started (INF = not moved yet): run.gd tests hits along the way


func _process(delta: float) -> void:
	delta = minf(delta, 0.1 * maxf(1.0, Fx.base_ts))  # same longest step as the battle (run.MAX_STEP)
	prev = position
	position += vel * delta
	life -= delta
	rotation = vel.angle()  # the shape itself never changes: no queue_redraw


func _draw() -> void:
	draw_line(Vector2(-length * 0.5, 0), Vector2(length * 0.5, 0), color, 4.0)
	DrawKit.tri(self, Vector2(length * 0.5 + 9, 0), Vector2(length * 0.5 - 3, -5), Vector2(length * 0.5 - 3, 5), Color("c9c9c9") if team == 0 else Color("7a2a2a"))
	if fire:
		DrawKit.disc(self, Vector2(length * 0.5 + 4, 0), 7.0, Color(1.0, 0.5, 0.1, 0.8))
	draw_line(Vector2(-length * 0.5, 0), Vector2(-length * 0.5 - 8, -4), Color("b8321f"), 3.0)
	draw_line(Vector2(-length * 0.5, 0), Vector2(-length * 0.5 - 8, 4), Color("b8321f"), 3.0)
