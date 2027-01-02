extends RefCounted
## ep23, the night class (docs/research/3d-can-hien-dai.md): no rule of its own, so the scene file names this one ("rule").
## The lamp on the table is the only real light of the night. Its circle shrinks as the wind tears at it, the class sits
## round it and moves closer, our people with lanterns carry small circles of their own. When the squall is over, it dawns.
## Everybody here is invented; no known person is shown.

const Coords := preload("res://src/view3d/coords.gd")
const SEATS := [Vector2(-46, 20), Vector2(-40, 46), Vector2(-14, 50), Vector2(16, 52), Vector2(42, 44), Vector2(48, 18), Vector2(-50, -8)]
const NIGHT := Color("8c9fe0")
const DAWN := Color(1.3, 1.1, 0.84)   # past white: the change is slow and the battle ends a few seconds later
const PERSON := 2.4
const POSTS := [Vector2(0.305, 0.462), Vector2(0.43, 0.615), Vector2(0.535, 0.455), Vector2(0.70, 0.64)]   # paper lanterns beside the lane, parts of the map

var _seen_boss := false
var _t := 0.0


func cast(_run) -> Array:
	return ["people_new/4", "people_new/5", "lamp/0"]


func step(v, run, delta: float, calm: bool) -> void:
	_t += delta
	if is_instance_valid(run.boss):
		_seen_boss = true
		var beat := fposmod(_t, 8.5)   # far lightning, one soft glow now and then
		v.land_.want_day = Color("c2cbe8") if beat < 0.35 and not calm else NIGHT
	elif _seen_boss:
		v.land_.want_day = DAWN
	var t = run.target
	if t == null or not is_instance_valid(t):
		return
	var left := clampf(t.hp / maxf(t.max_hp, 1.0), 0.0, 1.0)
	var flick := 0.0 if calm else 0.03 * sin(_t * 9.0) + 0.02 * sin(_t * 23.0)
	v.lamp(t.position, 9.0 + 9.0 * left, 0.55 + 0.45 * left + flick)
	for i in SEATS.size():
		var p: Vector2 = t.position + SEATS[i] * lerpf(0.9, 1.08, left)
		_sit(v, p, t.position, i)
	v.put("people_new/5", t.position + Vector2(4, -36), PI, PERSON * 1.08, Color.WHITE, Color(fposmod(_t * 0.1, 1.0), 0.0, 0.0, 0.4))   # who teaches them
	v.lamp(run.player.position, 8.0, 0.4)   # a little of it goes with the hero: found at once, and the wind near him seen
	for i in POSTS.size():   # a string of small warm lights leads the eye to the class; the wind shakes them
		var p: Vector2 = POSTS[i] * Vector2(run.WW, run.WH)
		v.put("lamp/0", p, 0.25 * (i % 3 - 1), 1.05)
		v.lamp(p + Vector2(0, 10), 7.5, 0.62 + (0.0 if calm else 0.08 * sin(_t * 6.0 + i * 1.9)))
	if run.army != null:
		for a in run.army.allies:
			if is_instance_valid(a) and str(a.type_id) == "lantern":
				v.lamp(a.position, 6.5, 0.7)


func _sit(v, p: Vector2, to: Vector2, i: int) -> void:
	v.put("people_new/4", p, Coords.yaw((to - p).angle()), PERSON, [Color.WHITE, Color(1.06, 1.0, 0.9), Color(0.88, 0.94, 1.0)][i % 3], Color(fposmod(_t * 0.11 + i * 0.37, 1.0), 0.0, 0.0, fposmod(i * 0.37, 1.0)))
