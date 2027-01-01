extends RefCounted
## ep19c, opening the land of the south: what src/game/rules/khai_hoang.gd knows, seen in 3D. Each wild patch is a thicket whose
## trees go down one after the other while the hero stands there; then four plots of young rice and the people who planted
## them. The land was not empty: an older house and its ripe fields are in the scene file.

const Kit := preload("res://src/view3d/rules_kit.gd")
const TREES := 11
const FALL := 0.16            # share of the clearing one tree takes to go down
const PLOTS := [Vector2(-52, -37), Vector2(52, -37), Vector2(-52, 37), Vector2(52, 37)]
const WHO := [["villager/3", "villager/1"], ["villager/0", "villager/4"], ["villager/1", "villager/3"], ["villager/4", "villager/0"]]

var _new := {}                # patch -> seconds since it was cleared


func cast(_run) -> Array:
	return ["tree_light/0", "tree/4", "reeds/1", "field/0", "field/2", "villager/0", "villager/1", "villager/3", "villager/4", "goods/1"]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.patches.size():
		var pt: Dictionary = r.patches[i]
		var p: Vector2 = pt["p"]
		if pt["done"]:
			_new[i] = float(_new.get(i, 0.0)) + delta
			_fields(v, r, i, p, _new[i], calm)
		else:
			_wild(v, i, p, clampf(float(pt["cap"]) / r.CAP_TIME, 0.0, 1.0))


func _wild(v, i: int, p: Vector2, k: float) -> void:
	if k > 0.5:
		v.put("field/0", p, 0.3 * i, 1.0 + 0.4 * k)
	for j in TREES + 7:
		var a := j * 2.4 + i * 1.7
		var far := 88.0 * sqrt((j + 0.6) / (TREES + 7.0))
		var at := p + Vector2(cos(a), sin(a) * 0.92) * far
		var odd := fposmod(j * 0.618 + i * 0.37, 1.0)
		if j % 3 == 2:          # grass and young bananas between them
			if k < 0.25 + 0.6 * odd:
				v.put("tree/4" if j % 2 == 0 else "reeds/1", at, a, 0.75 + 0.3 * odd, Color.WHITE, Color(0, -1, 0, odd))
			continue
		var down := clampf((k - odd * (1.0 - FALL)) / FALL, 0.0, 1.0)
		if down < 1.0:          # it sinks into its own shade: no crash, no stump to trip over
			v.put("tree_light/0", at, a, (0.95 + 0.3 * odd) * (1.0 - 0.75 * down * down), Color(1, 1, 1).lerp(Color(0.95, 0.9, 0.7), odd * 0.6), Color(0, -1, 0, odd))


func _fields(v, r, i: int, p: Vector2, t: float, calm: bool) -> void:
	for j in PLOTS.size():
		var grow := 1.0 if calm else smoothstep(0.0, 0.5, t - j * 0.22)
		if grow > 0.0:
			v.put("field/2", p + PLOTS[j], 0.0, grow)
	for s in 2:
		var beat := 0.0 if calm else fposmod(r._t * 0.5 + s * 0.4 + i * 0.2, 1.0)
		var walk := sin(r._t * 0.35 + i + s * PI) if not calm else 0.0
		v.put(WHO[i % WHO.size()][s], p + Vector2(walk * 60.0, -4.0 if s == 0 else 74.0), PI * 0.5 * (-1.0 if cos(r._t * 0.35 + i + s * PI) > 0.0 else 1.0), 2.3, Color.WHITE, Color(beat, 0.0 if calm else 1.0, 0.0, 0.3 + 0.3 * s))
	v.put("goods/1", p + Vector2(96, -62), 0.4, 1.1)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for pt: Dictionary in r.patches:
		if pt["done"]:
			Kit.ring(c, pt["p"], r.CAP_R, -1.0, Color(UI.JADE_LIGHT, 0.6), false)
		else:
			var held: bool = r._enemy_near(pt["p"])
			Kit.ring(c, pt["p"], r.CAP_R, float(pt["cap"]) / r.CAP_TIME, UI.RED if held else UI.GOLD_LIGHT, not held)


func key(run) -> int:
	return Kit.beat() if run.rule.cleared < run.rule.patches.size() else -7


func words(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.patches.size():
		var pt: Dictionary = r.patches[i]
		if pt["done"] and float(_new.get(i, 9.0)) < 9.0:
			out.append(Kit.word(pt["p"], "✓", "", -1.0, 6.0, UI.PAPER))
		elif not pt["done"] and float(pt["cap"]) > 0.0:
			out.append(Kit.word(pt["p"], "", "", float(pt["cap"]) / r.CAP_TIME, 10.0))
	return out


func edges(run) -> Array:
	var g: Vector2 = run.rule.bot_goal() if run.player != null else Vector2.INF   # the nearest wild patch, unless the village is under attack
	return [] if g == Vector2.INF else [{"p": g, "color": UI.JADE_LIGHT}]
