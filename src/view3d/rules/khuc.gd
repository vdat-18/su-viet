extends RefCounted
## ep08 in 3D: no rule of its own, only the life of the yard inside Đại La: smoke from the potter's kiln, people who watch from
## their doors. The scene file names this connector ("rule": "khuc").

const KILN := Vector2(0.27, -0.002)     # as in src/data/view3d/ep08_khuc.json
const FOLK := [["villager/1", 0.293, 0.028, 2.6], ["villager/2", 0.322, 0.032, 3.4], ["villager/0", 0.2, 0.022, 2.9]]

var _puff := 0.0


func cast(_run) -> Array:
	return ["villager/0", "villager/1", "villager/2"]


func step(v, run, delta: float, calm: bool) -> void:
	var all := Vector2(run.WW, run.WH)
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.28
		v.smoke(KILN * all + Vector2(0, -4), 1.15, 7.0)
	for f: Array in FOLK:
		v.put(f[0], Vector2(f[1], f[2]) * all, f[3], 2.45, Color.WHITE, Color(0.0 if calm else fposmod(run.time_total * 0.3 + f[1] * 9.0, 1.0), 0, 0, f[1]))
