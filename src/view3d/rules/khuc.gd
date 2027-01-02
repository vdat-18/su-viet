extends RefCounted
## ep08 in 3D: no rule of its own, only the life of the yard inside Đại La: smoke from the potter's kiln, people who watch from
## their doors. The sun goes down while the thieves come (the scene file's "day" is the sunset): rose after the first wave, dusk
## after the second, and lanterns are lit one after the other at the three gaps of the fence and by the flag.
## The scene file names this connector ("rule": "khuc").

const KILN := Vector2(0.27, -0.002)     # as in src/data/view3d/ep08_khuc.json
const FOLK := [["villager/1", 0.293, 0.028, 2.6], ["villager/2", 0.322, 0.032, 3.4], ["villager/0", 0.2, 0.022, 2.9]]
const HOURS := [Color(1.06, 0.955, 0.815), Color(1.02, 0.86, 0.83), Color(0.80, 0.71, 0.90), Color(0.62, 0.62, 0.92)]   # waves 1, 2, 3, the chief
## At the foot of the fence, beside its gaps (src/game/terrain.gd, "defend"): they stand where nobody can walk anyway.
const LANTERNS := [Vector2(0.2760, 0.5572), Vector2(0.2560, 0.3638), Vector2(0.2560, 0.6362)]

var _puff := 0.0
var _lit := 0.0


func cast(_run) -> Array:
	return ["villager/0", "villager/1", "villager/2", "lamp/0"]


func step(v, run, delta: float, calm: bool) -> void:
	var all := Vector2(run.WW, run.WH)
	var hour := mini(run.cycle, HOURS.size() - 1)
	if run.boss != null:
		hour = HOURS.size() - 1
	v.land_.want_day = HOURS[hour]
	_lit = move_toward(_lit, clampf(hour - 1.0, 0.0, 2.0) * 0.5 if hour < 3 else 1.0, delta * 0.35)
	for i in LANTERNS.size():
		var at: Vector2 = LANTERNS[i] * all
		v.put("lamp/0", at, 0.0, 1.25)
		if _lit > 0.0:
			v.lamp(at + Vector2(6, 4), 13.0, _lit * (0.66 if calm else 0.64 + 0.05 * sin(run.time_total * 3.1 + i * 2.0)))
	if _lit > 0.0 and is_instance_valid(run.player):   # the chief and his men are seen at once in the dusk
		if run.target != null and is_instance_valid(run.target):
			v.lamp(run.target.position, 12.0, _lit * 0.6)
		v.lamp(run.player.position, 10.0, _lit * 0.5)
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.28
		v.smoke(KILN * all + Vector2(0, -4), 1.15, 7.0)
	for f: Array in FOLK:
		v.put(f[0], Vector2(f[1], f[2]) * all, f[3], 2.45, Color.WHITE, Color(0.0 if calm else fposmod(run.time_total * 0.3 + f[1] * 9.0, 1.0), 0, 0, f[1]))
