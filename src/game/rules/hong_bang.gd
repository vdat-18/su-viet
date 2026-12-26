extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "hong_bang" (ep01, Hong Bang / Van Lang): the Son Tinh - Thuy Tinh flood legend.
##
## What the sources say (docs/research/ep01_hongbang.md, episode JSON, glossary c01_*):
## - LEGEND (not a real battle): in the time of the 18th Hung King, the mountain spirit Son Tinh
##   and the water spirit Thuy Tinh both asked for Princess My Nuong; Thuy Tinh lost and raised the
##   floods. The tale explains the yearly floods in the north and praises people's strength against
##   natural disasters.
## - TRUE (archaeology): the Dong Son culture, wet-rice farming, bronze casting, bronze drums
##   carved with boats and birds; the Ngoc Lu drum is about 2,000-2,500 years old.
## - NOT CONFIRMED: the list of eighteen kings and the dates in the old books.
## The game never says that dykes were built in the Hung Kings' age: the sources do not say so.
##
## How it plays (GAME DESIGN, NOT HISTORY: every number and the earth mounds):
## - flood water creeps in from the enemy side towards the village; the front line is drawn.
##   Enemies standing in the water move faster; if the water reaches the village it is damaged;
## - three earth mounds stand between the hero and the water. Stand on a ready mound until its ring
##   fills to raise earth: the flood falls back a little, then that mound rests for a while;
## - clearing a wave also lets the water fall. The tale's moral: people working together hold the flood.
## Every toast marks which part is legend and which is archaeology.

const STR_PATH := "res://src/data/ui/rule_hong_bang.json"
const START_LEVEL := 0.15
const RISE := 1.0 / 60.0          # flood level per second
const RISE_BOSS := 1.0 / 48.0
const LOWER := 0.12               # per mound raised
const WAVE_FALL := 0.18           # the water falls when a wave is cleared
const DIG_TIME := 2.2             # seconds on a mound to raise it
const REST_TIME := 12.0           # seconds before the same mound can be raised again
const USE_R := 95.0
const WATER_SPEED := 1.15         # enemies in the water
const FLOOD_DMG := 16.0           # village damage per second while the water is at the village
const BOT_LEVEL := 0.3            # the test bot goes to a mound when the flood is above this
const SITES := [Vector2(0.30, 0.22), Vector2(0.30, 0.52), Vector2(0.30, 0.82)]  # x is mirrored with the flood side
const BLUE := Color("2f6f8f")
const EARTH := Color("8a5a33")

var run
var _own: Dictionary = {}
var level := START_LEVEL
var sites: Array = []             # {p, prog, rest, built, t}
var built := 0
var peak := START_LEVEL
var _t := 0.0
var _said := {}
var _side := 1.0                  # +1: the flood comes from the east (right)
var _village := Vector2(150, 360)
var _far := 1280.0                # world edge on the flood side


func _s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _own.is_empty():
		var f := FileAccess.open(STR_PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_own = parsed
	var e: Variant = _own.get(key)
	if e is Dictionary:
		return str((e as Dictionary).get(Loc.lang, (e as Dictionary).get("vi", key)))
	return key


func setup(r) -> void:
	run = r
	z_index = 0
	_village = run.target.position if run.target else Vector2(150, run.WH * 0.5)
	var ex := 0.0
	var pts: Array = run.terrain.entry_points() if run.terrain else []
	for q in pts:
		ex += (q as Vector2).x
	if not pts.is_empty():
		_side = 1.0 if ex / pts.size() >= _village.x else -1.0
	_far = run.WW if _side > 0.0 else 0.0
	sites.clear()
	for f in SITES:
		var fx: float = (f as Vector2).x
		var p := Vector2((fx if _side < 0.0 else 1.0 - fx) * run.WW, (f as Vector2).y * run.WH)
		if run.terrain:
			p = run.terrain.push_out(p, 60.0)
		sites.append({"p": p, "prog": 0.0, "rest": 0.0, "built": 0, "t": 0.0})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "hb_rule_intro", UI.GREEN)
	elif cycle == 1:
		_say("fact", "hb_rule_fact", UI.GOLD)
	if run.boss_cycle:
		_say("legend", "hb_rule_legend", UI.GOLD)


func on_cycle_done(_cycle: int) -> void:
	level = maxf(0.0, level - WAVE_FALL)
	if run.boss_cycle:
		_say("lesson", "hb_rule_lesson", UI.INDIGO)
	if run.bot:
		print("BOT hong_bang level=%.2f peak=%.2f built=%d" % [level, peak, built])


func front_x() -> float:
	# level 0 = at the world edge, level 1 = at the village
	var near := _village.x + _side * 85.0
	return lerpf(_far, near, clampf(level, 0.0, 1.0))


func in_water(p: Vector2) -> bool:
	return level > 0.0 and (p.x - front_x()) * _side > 0.0


func update(delta: float) -> void:
	_t += delta
	var ease := 0.65 if Save.get_v("assist", false) else 1.0  # "easy for kids": the flood climbs slower
	level = minf(1.15, level + (RISE_BOSS if run.boss_cycle else RISE) * ease * delta)
	peak = maxf(peak, minf(level, 1.0))
	if level >= 0.8:
		_say("warn", "hb_rule_warn", UI.RED)
	if level >= 1.0 and run.target and run.target.hp > 0.0:
		run.target.hp = maxf(0.0, run.target.hp - FLOOD_DMG * delta)
	var pl: Unit = run.player
	for s in sites:
		s["t"] = maxf(0.0, float(s["t"]) - delta)
		if float(s["rest"]) > 0.0:
			s["rest"] = maxf(0.0, float(s["rest"]) - delta)
			continue
		if is_instance_valid(pl) and pl.hp > 0.0 and pl.position.distance_to(s["p"]) < USE_R:
			s["prog"] = float(s["prog"]) + delta / DIG_TIME
			if int(_t * 4.0) != int((_t - delta) * 4.0):
				run._particle(s["p"] + Vector2(randf_range(-30, 30), -10), Color(0.6, 0.42, 0.22, 0.9), 2)
			if float(s["prog"]) >= 1.0:
				_raise(s)
		else:
			s["prog"] = maxf(0.0, float(s["prog"]) - delta * 0.5)


func _raise(s: Dictionary) -> void:
	s["prog"] = 0.0
	s["rest"] = REST_TIME
	s["built"] = int(s["built"]) + 1
	s["t"] = 1.0
	built += 1
	level = maxf(0.0, level - LOWER)
	run._float_text(s["p"] + Vector2(0, -60), _s("hb_rule_raised"), UI.GREEN)
	run._particle(s["p"], Color(0.6, 0.42, 0.22, 0.9), 10)
	Sfx.play("upgrade", 0.8)
	_say("first", "hb_rule_first", UI.GREEN)


func enemy_speed_mul(e) -> float:
	if in_water(e.position):
		return WATER_SPEED if not e.is_boss else 1.12
	return 1.0


func bot_goal() -> Vector2:
	if level < BOT_LEVEL:
		return Vector2.INF
	var pl: Unit = run.player
	var best := Vector2.INF
	var bd := INF
	for s in sites:
		if float(s["rest"]) <= 0.0:
			var d: float = pl.position.distance_to(s["p"])
			if d < bd:
				bd = d
				best = s["p"]
	return best


func hud_text() -> String:
	var line := _s("hb_rule_hud") % int(round(clampf(level, 0.0, 1.0) * 100.0))
	if level >= 1.0:
		return line + "\n" + _s("hb_rule_hud_hit")
	var ready := 0
	for s in sites:
		if float(s["rest"]) <= 0.0:
			ready += 1
	return line + "\n" + _s("hb_rule_hud2") % [ready, sites.size()]


func hud_icon() -> String:
	return "wave"


func hud_ratio() -> float:
	return clampf(level, 0.0, 1.0)


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	var ink := UI.INK
	var fx := front_x()
	if level > 0.0:
		var x0 := minf(fx, _far)
		var w := absf(_far - fx)
		DrawKit.rect(c, Rect2(Vector2(x0, 0), Vector2(w, run.WH)), Color(BLUE, 0.3))
		# wavy front line and a few ripples inside the water
		var edge := PackedVector2Array()
		for i in 25:
			var y: float = float(run.WH) * i / 24.0
			edge.append(Vector2(fx + sin(_t * 2.0 + y * 0.03) * 8.0, y))
		DrawKit.pline(c, edge, Color(BLUE.lightened(0.35), 0.9), 5.0)
		for i in 7:
			var ry: float = float(run.WH) * (i + 0.5) / 7.0
			var off := fmod(_t * 18.0 + i * 97.0, maxf(w - 80.0, 1.0))
			var rx := fx + _side * (60.0 + off)
			DrawKit.line(c, Vector2(rx - 18, ry), Vector2(rx + 18, ry), Color(1, 1, 1, 0.18), 3.0)
	for s in sites:
		_draw_site(c, s, ink)
	if level > 0.05:
		var f: Font = UI.FONT_STRONG
		var tag := _s("hb_rule_tag")
		var sz := 18
		var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var tx := fx + 20.0 if _side > 0.0 else fx - 20.0 - tw
		var tp := Vector2(clampf(tx, 10.0, run.WW - tw - 10.0), 26.0)
		c.draw_string_outline(f, tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, ink)
		c.draw_string(f, tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("cfe8f5"))


func _draw_site(c: Node2D, s: Dictionary, ink: Color) -> void:
	var p: Vector2 = s["p"]
	var ready := float(s["rest"]) <= 0.0
	if ready:
		var pulse := 0.5 + 0.3 * sin(_t * 4.0)
		DrawKit.disc(c, p, USE_R, Color(UI.GOLD, 0.1))
		for i in 14:
			var a := TAU * i / 14.0 + _t * 0.4
			DrawKit.arc(c, p, USE_R, a, a + TAU / 28.0, 4, Color(UI.GOLD, pulse), 4.0)
	# the earth mound grows with every time it is raised
	var h := 26.0 + 8.0 * minf(float(s["built"]), 4.0) + float(s["t"]) * 8.0
	c.draw_set_transform(p + Vector2(6, 22), 0.0, Vector2(1.0, 0.35))
	DrawKit.disc(c, Vector2.ZERO, 56.0, Color(ink, 0.28))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mound := PackedVector2Array([p + Vector2(-54, 20), p + Vector2(-26, 20 - h * 0.8), p + Vector2(0, 20 - h), p + Vector2(26, 20 - h * 0.8), p + Vector2(54, 20)])
	DrawKit.poly(c, mound, EARTH if ready else EARTH.darkened(0.2))
	DrawKit.pline(c, mound, ink, 3.0)
	for i in 3:
		DrawKit.line(c, p + Vector2(-20 + i * 20, 14), p + Vector2(-14 + i * 20, 20 - h * 0.6), Color(ink, 0.25), 2.0)
	# progress while the hero raises earth; rest clock afterwards
	var pr := clampf(float(s["prog"]), 0.0, 1.0)
	if pr > 0.0:
		DrawKit.arc(c, p + Vector2(0, -10), 70.0, -PI * 0.5, -PI * 0.5 + TAU * pr, 40, ink, 11.0)
		DrawKit.arc(c, p + Vector2(0, -10), 70.0, -PI * 0.5, -PI * 0.5 + TAU * pr, 40, UI.GREEN, 7.0)
	var rest := float(s["rest"])
	if rest > 0.0:
		var k := 1.0 - rest / REST_TIME
		DrawKit.arc(c, p + Vector2(0, -10), 70.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, ink, 9.0)
		DrawKit.arc(c, p + Vector2(0, -10), 70.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Color(0.7, 0.7, 0.7), 5.0)
	var f: Font = UI.FONT_STRONG
	var txt := _s("hb_rule_site") if ready else _s("hb_rule_site_rest")
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var lp := p + Vector2(-w * 0.5, 54)
	c.draw_string_outline(f, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, ink)
	c.draw_string(f, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD if ready else Color("c9c3b4"))


func draw_spot(o: Node2D) -> void:
	if run.target == null:
		return
	# flood meter above the village
	var w := 110.0
	var at := _village + Vector2(-w * 0.5, -96.0)
	var r := clampf(level, 0.0, 1.0)
	DrawKit.rect(o, Rect2(at - Vector2(2, 2), Vector2(w + 4, 14)), UI.INK)
	DrawKit.rect(o, Rect2(at, Vector2(w * r, 10)), Color("4a9ac0") if r < 0.8 else UI.RED)
