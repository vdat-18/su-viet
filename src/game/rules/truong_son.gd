extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "truong_son" (ep25b, 1954-1973): keep the supply road open.
##
## What the sources say (docs/research/ep25b_1954_1973.md, cards c25b_truongson, c25b_trail_people,
## c25b_12days, c25b_division): Group 559 was set up on 19 May 1959 to open a supply road along
## the Truong Son range; loads went first on foot and by pack, from the mid-1960s by truck;
## soldiers, youth volunteers and civilian workers built and repaired it under bombing and many
## died. The Paris Agreement was signed on 27 January 1973 and says the 17th parallel is only
## provisional.
## The level is an IMAGINED SCENE (the episode says so): the convoy, rockslides and floods are a game
## metaphor, not a real battle. GAME DESIGN, NOT HISTORY: every number below, the path shape, the
## repair time and the raid warnings. The 17th parallel line is drawn schematically.
## How it plays:
## - Carriers walk the road one after another from the North (top left) to the South.
## - Rockslides and floods block the road: a carrier waits, the hero stands at the block to clear it.
## - Now and then a raid warning shows a red circle: keep the hero near a carrier so it takes
##   cover; a carrier caught in the circle without cover loses its load. Raids leave a crater.
## - Deliver LOADS loads before time runs out, losing fewer than MAX_LOST.
## Casualties are never shown as numbers or pictures; a lost load is only a lost load.
## NOTE: the wave/boss flow of run.gd still runs; if the boss dies first the level is won by run.gd.

const STR_PATH := "res://src/data/ui/rule_truong_son.json"
const PATH_FR := [Vector2(0.07, 0.14), Vector2(0.26, 0.2), Vector2(0.34, 0.45), Vector2(0.52, 0.52),
	Vector2(0.62, 0.78), Vector2(0.8, 0.74), Vector2(0.93, 0.88)]   # fractions of the world, north to south
const PARALLEL_Y := 0.5         # schematic 17th parallel, fraction of the world height
const LOADS := 5
const MAX_LOST := 3             # the road fails when this many loads are lost
const TIME_LIMIT := 240.0
const SPAWN_EVERY := 6.0
const SPEED := 105.0
const GAP := 70.0               # carriers keep this distance from the one ahead
const BLOCK_EVERY := 17.0
const FIRST_BLOCK := 7.0
const CLEAR_R := 110.0
const CLEAR_TIME := 2.2
const RAID_FIRST := 20.0
const RAID_EVERY := 26.0
const WARN_TIME := 5.0
const RAID_R := 170.0
const ESCORT_R := 360.0         # the hero must be this close to call a carrier into cover
const END_DELAY := 2.5
const INK := UI.INK

var run
var S: Dictionary = {}
var pts: Array = []
var cum: Array = []             # distance along the path at each node
var total := 1.0
var carriers: Array = []        # {d, st: go/cover/dead, wait}
var blocks: Array = []          # {d, kind 0 rockslide / 1 flood / 2 crater, prog}
var delivered := 0
var lost := 0
var warn := 0.0                 # seconds until impact (0 = no warning)
var zone := Vector2.ZERO
var after := 0.0                # time since the last impact (for the dust)
var finished := false
var failed := false
var _end_t := 0.0
var _t := 0.0
var _spawn_t := 1.5
var _block_t := FIRST_BLOCK
var _raid_t := RAID_FIRST
var _said := {}


func _s(key: String) -> String:
	if S.has(key):
		return Loc.pick(S[key])
	return Loc.t(key)


func setup(r) -> void:
	run = r
	if FileAccess.file_exists(STR_PATH):
		var f := FileAccess.open(STR_PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				S = parsed
	var ws := Vector2(run.WW, run.WH)
	var acc := 0.0
	for i in PATH_FR.size():
		pts.append((PATH_FR[i] as Vector2) * ws)
		if i > 0:
			acc += (pts[i] as Vector2).distance_to(pts[i - 1])
		cum.append(acc)
	total = acc


func _toast(key: String, col: Color, once_id := "") -> void:
	if run.bot or not Fx.main:
		return
	if once_id != "":
		if _said.has(once_id):
			return
		_said[once_id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_toast("ts_rule_intro", UI.GREEN, "intro")


## position on the path at distance d
func _at(d: float) -> Vector2:
	d = clampf(d, 0.0, total)
	for i in range(1, pts.size()):
		if d <= float(cum[i]):
			var seg := float(cum[i]) - float(cum[i - 1])
			return (pts[i - 1] as Vector2).lerp(pts[i], (d - float(cum[i - 1])) / maxf(seg, 1.0))
	return pts[pts.size() - 1]


func _lead_d() -> float:
	var best := -1.0
	for c in carriers:
		best = maxf(best, float(c.d))
	return best


## the nearest block at or beyond distance d (null if none)
func _block_ahead(d: float):
	var best = null
	for b in blocks:
		if float(b.d) >= d and (best == null or float(b.d) < float(best.d)):
			best = b
	return best


func update(delta: float) -> void:
	if finished or failed:
		_end_t += delta
		return
	if run.tut >= 0 or run.player == null:
		return
	_t += delta
	_update_spawn(delta)
	_update_blocks(delta)
	_update_raid(delta)
	_update_carriers(delta)
	if delivered >= LOADS:
		finished = true
		_toast("ts_rule_paris", UI.GOLD)
		if run.bot:
			print("BOT truong_son delivered=%d lost=%d t=%.1f" % [delivered, lost, _t])
	elif lost >= MAX_LOST or _t >= TIME_LIMIT:
		failed = true
		_toast("ts_rule_fail", UI.RED)
		if run.bot:
			print("BOT truong_son FAILED delivered=%d lost=%d t=%.1f" % [delivered, lost, _t])


func _update_spawn(delta: float) -> void:
	_spawn_t -= delta
	# a new carrier is sent only while the loads delivered plus those on the road are fewer than LOADS
	if _spawn_t <= 0.0 and delivered + carriers.size() < LOADS:
		_spawn_t = SPAWN_EVERY
		carriers.append({"d": 0.0, "st": "go", "wait": 0.0})


func _block_free(d: float) -> bool:
	for b in blocks:
		if absf(float(b.d) - d) < 160.0:
			return false
	return true


func _update_blocks(delta: float) -> void:
	_block_t -= delta
	if _block_t <= 0.0 and blocks.size() < 2:
		_block_t = BLOCK_EVERY
		var lead := maxf(_lead_d(), 0.0)
		var cands: Array = []
		for i in range(1, pts.size() - 1):
			if float(cum[i]) > lead + 120.0 and _block_free(float(cum[i])):
				cands.append(float(cum[i]))
		if not cands.is_empty():
			blocks.append({"d": float(cands[randi() % cands.size()]), "kind": randi() % 2, "prog": 0.0})
			_toast("ts_rule_blocked", UI.GOLD, "blocked")
	var pp: Vector2 = run.player.position
	for b in blocks.duplicate():
		var p := _at(float(b.d))
		if pp.distance_to(p) < CLEAR_R:
			b.prog = float(b.prog) + delta
			if float(b.prog) >= CLEAR_TIME:
				blocks.erase(b)
				run._particle(p, Color(0.9, 0.8, 0.5, 1.0), 14)
				Sfx.play("good")
				_toast("ts_rule_cleared", UI.GREEN, "cleared")
		else:
			b.prog = maxf(float(b.prog) - delta * 0.3, 0.0)


func _update_raid(delta: float) -> void:
	if after > 0.0:
		after += delta
		if after > 1.2:
			after = 0.0
	if warn > 0.0:
		warn -= delta
		for c in carriers:
			var cp := _at(float(c.d))
			if c.st == "go" and cp.distance_to(zone) < RAID_R + 50.0 and cp.distance_to(run.player.position) < ESCORT_R:
				c.st = "cover"
		if warn <= 0.0:
			warn = 0.0
			_impact()
		return
	_raid_t -= delta
	if _raid_t <= 0.0:
		_raid_t = RAID_EVERY
		var lead := _lead_d()
		var d := total * 0.4
		if lead >= 0.0:
			d = clampf(lead + randf_range(160.0, 520.0), 300.0, total - 160.0)
		zone = _at(d)
		warn = WARN_TIME
		_toast("ts_rule_warning", UI.RED, "warning")


func _impact() -> void:
	after = 0.0001
	run._particle(zone, Color(0.4, 0.3, 0.25, 1.0), 22)
	var hit := false
	for c in carriers.duplicate():
		var cp := _at(float(c.d))
		if c.st == "go" and cp.distance_to(zone) < RAID_R:
			carriers.erase(c)
			lost += 1
			hit = true
			run._float_text(cp + Vector2(-50, -60), _s("ts_rule_ft_lost"), UI.RED)
		elif c.st == "cover":
			c.wait = 1.2
	if hit:
		_toast("ts_rule_lost", UI.RED, "lost")
	else:
		_toast("ts_rule_safe", UI.GREEN, "safe")
	# the raid leaves a crater in the road (unless a block is already close)
	var best_d := 0.0
	var best_dist := 1e9
	for i in 60:
		var d := total * float(i) / 59.0
		var dist := _at(d).distance_to(zone)
		if dist < best_dist:
			best_dist = dist
			best_d = d
	if best_dist < RAID_R and _block_free(best_d) and best_d > 200.0:
		blocks.append({"d": best_d, "kind": 2, "prog": 0.0})


func _update_carriers(delta: float) -> void:
	var ahead := total + 999.0
	var ordered: Array = carriers.duplicate()
	ordered.sort_custom(func(a, b): return float(a.d) > float(b.d))
	for c in ordered:
		if c.st == "cover":
			if warn <= 0.0:
				c.wait = float(c.wait) - delta
				if float(c.wait) <= 0.0:
					c.st = "go"
			ahead = float(c.d)
			continue
		var stop := ahead - GAP
		var b = _block_ahead(float(c.d))
		if b != null:
			stop = minf(stop, float(b.d) - 34.0)
		c.d = minf(float(c.d) + SPEED * delta, maxf(float(c.d), stop))
		ahead = float(c.d)
		if float(c.d) >= total - 2.0:
			carriers.erase(c)
			delivered += 1
			Sfx.play("good")
			run._float_text(_at(total) + Vector2(-50, -60), _s("ts_rule_ft_delivered"), UI.GOLD)
			if delivered == 1:
				_toast("ts_rule_lesson", UI.GOLD, "lesson")


func end_check() -> int:
	if finished and _end_t >= END_DELAY:
		return 1
	if failed and _end_t >= END_DELAY:
		return -1
	return 0


func hurt_mul(_dmg: float, _src) -> float:
	return 0.75   # gentle for children


## test bot: take cover with the carrier nearest to the raid, else clear the block ahead of the convoy, else escort
func bot_goal() -> Vector2:
	if warn > 0.0:
		var best = null
		var bd := 1e9
		for c in carriers:
			var dd := _at(float(c.d)).distance_to(zone)
			if dd < RAID_R + 200.0 and dd < bd:
				bd = dd
				best = c
		if best != null:
			return _at(float(best.d)) + Vector2(-40, 0)
	if not blocks.is_empty():
		var tb = blocks[0]
		for b in blocks:
			if float(b.d) < float(tb.d):
				tb = b
		return _at(float(tb.d))
	var lead := _lead_d()
	if lead >= 0.0:
		return _at(lead)
	return pts[0]


func hud_text() -> String:
	if finished:
		return _s("ts_rule_hud_done")
	if failed:
		return _s("ts_rule_hud_fail")
	var lines: Array = [_s("ts_rule_hud") % [delivered, LOADS, lost, MAX_LOST]]
	if warn > 0.0:
		lines.append(_s("ts_rule_hud_warn") % int(ceil(warn)))
	elif not blocks.is_empty():
		lines.append(_s("ts_rule_hud_block"))
	else:
		lines.append(_s("ts_rule_hud_time") % int(maxf(TIME_LIMIT - _t, 0.0)))
	return "\n".join(lines)


func hud_icon() -> String:
	return "person"


func hud_ratio() -> float:
	return clampf(float(delivered) / float(LOADS), 0.0, 1.0)


# ---------------------------------------------------------------- drawing
## Something quick is on the ground: draw_world runs 30 times a second instead of 20.
func world_fast() -> bool:
	return warn > 0.0 or after > 0.0


func draw_world(c: Node2D) -> void:
	if pts.is_empty():
		return
	# schematic 17th parallel: a dashed line with a plain label
	var y: float = run.WH * PARALLEL_Y
	var x := 0.0
	while x < run.WW:
		DrawKit.line(c, Vector2(x, y), Vector2(minf(x + 36.0, run.WW), y), Color(INK, 0.45), 3.0)
		x += 64.0
	_label(c, Vector2(run.WW * 0.8, y - 10.0), _s("ts_rule_parallel"), UI.PAPER, 560.0, 20)
	# the road
	for i in range(1, pts.size()):
		DrawKit.line(c, pts[i - 1], pts[i], Color(INK, 0.8), 22.0)
		DrawKit.line(c, pts[i - 1], pts[i], Color("a9824f"), 14.0)
	for p in pts:
		DrawKit.disc(c, p, 12.0, INK)
		DrawKit.disc(c, p, 8.0, Color("a9824f"))
	_label(c, (pts[0] as Vector2) + Vector2(0, -48), _s("ts_rule_north"), UI.GREEN, 260.0, 22)
	_label(c, (pts[pts.size() - 1] as Vector2) + Vector2(0, -48), _s("ts_rule_south"), UI.GOLD, 260.0, 22)
	for b in blocks:
		_draw_block(c, b)
	if warn > 0.0:
		var pulse := 0.5 + 0.5 * sin(_t * 9.0)
		DrawKit.disc(c, zone, RAID_R, Color(UI.RED, 0.14 + 0.1 * pulse))
		DrawKit.circle_line(c, zone, RAID_R, Color(UI.RED, 0.8), 5.0, 56)
		_label(c, zone + Vector2(0, 14), str(int(ceil(warn))), UI.PAPER, 120.0, 44)
	elif after > 0.0:
		DrawKit.disc(c, zone, RAID_R * (0.6 + after * 0.3), Color(0.35, 0.28, 0.22, maxf(0.35 - after * 0.3, 0.0)))
	for cr in carriers:
		_draw_carrier(c, cr)


func _draw_block(c: Node2D, b: Dictionary) -> void:
	var p := _at(float(b.d))
	var kind := int(b.kind)
	if kind == 0:
		for k in 5:
			var q := p + Vector2(-34.0 + k * 17.0, (k % 2) * 12.0 - 8.0)
			DrawKit.disc(c, q, 15.0, INK)
			DrawKit.disc(c, q, 12.0, Color("8a8a84"))
	elif kind == 1:
		DrawKit.disc(c, p, 54.0, Color(0.2, 0.45, 0.75, 0.55))
		for k in 3:
			var q := p + Vector2(-30.0, -14.0 + k * 16.0)
			DrawKit.pline(c, PackedVector2Array([q, q + Vector2(15, -7), q + Vector2(30, 0), q + Vector2(45, -7), q + Vector2(60, 0)]), Color(0.85, 0.93, 1.0), 3.0)
	else:
		DrawKit.disc(c, p, 40.0, INK)
		DrawKit.disc(c, p, 34.0, Color("4a3a2c"))
	var frac := clampf(float(b.prog) / CLEAR_TIME, 0.0, 1.0)
	if frac > 0.0:
		DrawKit.arc(c, p, 62.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 36, UI.GREEN, 8.0)
	else:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		DrawKit.circle_line(c, p, CLEAR_R, Color(UI.PAPER, 0.3 + 0.3 * pulse), 4.0, 40)


func _draw_carrier(c: Node2D, cr: Dictionary) -> void:
	var p := _at(float(cr.d))
	var cover: bool = cr.st == "cover"
	var body := Color("3d4a30") if cover else Color("5d6b45")
	DrawKit.disc(c, p + Vector2(0, 14), 16.0, Color(0, 0, 0, 0.25))
	DrawKit.rect(c, Rect2(p + Vector2(-13, -24), Vector2(26, 28)), INK)          # load on the back
	DrawKit.rect(c, Rect2(p + Vector2(-10, -21), Vector2(20, 22)), Color("c8a560"))
	DrawKit.disc(c, p + Vector2(0, 4), 14.0, INK)
	DrawKit.disc(c, p + Vector2(0, 4), 11.0, body)
	DrawKit.disc(c, p + Vector2(0, -6), 7.0, Color("e8c9a0"))
	if cover:   # leafy cover over the carrier
		DrawKit.disc(c, p + Vector2(0, -2), 28.0, Color(0.2, 0.5, 0.25, 0.75))
		DrawKit.circle_line(c, p + Vector2(0, -2), 28.0, INK, 3.0, 28)


func draw_near(o: Node2D) -> void:
	if pts.is_empty() or run.player == null:
		return
	var pp: Vector2 = run.player.position
	var target := Vector2.INF
	var col := UI.GOLD
	if warn > 0.0:
		target = zone
		col = UI.RED
	elif not blocks.is_empty():
		target = _at(float(blocks[0].d))
	if target != Vector2.INF and pp.distance_to(target) > 260.0:
		var dir: Vector2 = (target - pp).normalized()
		var base: Vector2 = pp + dir * 80.0
		var tri := PackedVector2Array([base + dir * 22.0, base + dir.orthogonal() * 13.0, base - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(col, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)
	if warn > 0.0:   # escort range while a raid is coming
		DrawKit.circle_line(o, pp, ESCORT_R, Color(UI.GREEN, 0.35), 3.0, 56)


func _label(c: Node2D, at: Vector2, title: String, col: Color, w: float, size: int) -> void:
	var f: Font = UI.FONT_STRONG
	c.draw_string_outline(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, size, 7, INK)
	c.draw_string(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, size, col)
