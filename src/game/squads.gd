extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Enemy squads: officers, formations and morale.
## run.gd tags every member of one spawned group with meta "group" and calls
## on_spawn / steer / on_kill / update. Each squad keeps a formation around its leader,
## an officer (with a banner) holds it together, and losses lower squad morale.
## Morale below ROUT_AT -> the squad flees to the nearest world edge.
## Killing the enemy general (the boss) makes every squad flee.
## Tide-mode episodes never rout (the tide rule handles the boats there).

const ROUT_AT := 0.3
const LOSS_MEMBER := 0.15
const LOSS_OFFICER := 0.5
const RECOVER := 0.02          # morale per second while the officer lives
const STEADY := 0.7            # heavies-only squads lose morale slower
const ROUT_SPEED := 1.2
const LINK_TIME := 1.0         # seconds the "this is one group" link lines are shown
const ENGAGE_MELEE := 190.0    # closer than this to its target a soldier breaks rank and fights
const ENGAGE_ARCHER := 330.0
const SKIRMISH_R := 300.0
const FLANK_CHANCE := 0.25
const ROUT_FAILSAFE := 14.0    # a routing unit that never reaches an edge is removed after this

var run
var squads: Array = []         # squad dictionaries (see _new_squad)
var general_down := false
var _by_gid: Dictionary = {}   # group id -> current squad
var _sq_of: Dictionary = {}    # unit instance id -> squad
var _rout: Dictionary = {}     # unit instance id -> {"u": Unit, "dir": Vector2, "t": float}
var _t := 0.0
var _prune_t := 0.0
var _was_visible := true
var _flags: Array[Flag] = []
var _auto_gid := -1            # ids for enemies spawned without a "group" meta


func setup(run_node) -> void:
	run = run_node
	squads.clear()
	_by_gid.clear()
	_sq_of.clear()
	_rout.clear()
	general_down = false
	z_index = 5


# ---------------------------------------------------------------- interface
func on_spawn(e) -> void:
	if run == null or e == null or not is_instance_valid(e) or e.is_boss:
		return
	var gid: int
	if e.has_meta("group"):
		gid = int(e.get_meta("group"))
	else:
		gid = _auto_gid
		_auto_gid -= 1
	var sq: Dictionary = _by_gid.get(gid, {})
	# a reused group id for a squad that already broke or spawned long ago starts a fresh squad
	if sq.is_empty() or sq["routing"] or _t - float(sq["born"]) > 4.0:
		sq = _new_squad(gid)
		squads.append(sq)
		_by_gid[gid] = sq
	sq["members"].append(e)
	sq["born"] = _t
	_sq_of[e.get_instance_id()] = sq
	_refresh(sq)


func steer(e, desired: Vector2, delta: float) -> Vector2:
	if run == null or e == null or not is_instance_valid(e) or e.is_boss:
		return desired
	var id: int = e.get_instance_id()
	if _rout.has(id):
		return _flee(e, _rout[id])
	if not _sq_of.has(id):
		return desired
	if e.stuck_t > 0.0 or e.retreating or e.charge_t > 0.0:
		return desired
	var sq: Dictionary = _sq_of[id]
	var lead = sq["lead"]
	if lead == null or not is_instance_valid(lead) or lead.hp <= 0.0:
		return desired  # leaderless: everyone for himself
	var goal := _goal_pos(e)
	if sq["intent"] == "skirmish":
		return _skirmish(e, sq, desired, goal)
	if e == lead:
		return _lead_steer(e, sq, desired, goal, delta)
	return _member_steer(e, sq, desired, goal, lead)


func on_kill(e) -> void:
	if run == null or e == null or not is_instance_valid(e):
		return
	if e.is_boss:
		general_down = true
		if not _tide():
			if run.bot:
				print("BOT rout general_down squads=%d" % squads.size())
			var any := false
			for sq in squads:
				if not sq["routing"] and not sq["members"].is_empty():
					_rout_squad(sq, "general", false)
					any = true
			if any:
				Sfx.play("horn", 0.7)
				Fx.shake(8.0)
		return
	var id: int = e.get_instance_id()
	_rout.erase(id)
	if not _sq_of.has(id):
		return
	var sq: Dictionary = _sq_of[id]
	_sq_of.erase(id)
	sq["members"].erase(e)
	var f := STEADY if sq["steady"] else 1.0
	sq["morale"] = float(sq["morale"]) - LOSS_MEMBER * f
	if e == sq["officer"]:
		sq["officer"] = null
		sq["morale"] = float(sq["morale"]) - LOSS_OFFICER * f
		run.run_merit += 3
		run._float_text(e.position + Vector2(-50.0, -e.tex_h * 0.5 - 30.0), Loc.pick({"vi": "Hạ chỉ huy!", "en": "Officer down!"}), UI.GOLD)
		run._particle(e.position, Color(0.8, 0.1, 0.08, 0.9), 10)
		Fx.shake(4.0)
		if run.bot:
			print("BOT officer_down squad=%d left=%d morale=%.2f" % [sq["gid"], sq["members"].size(), sq["morale"]])
	sq["morale"] = maxf(0.0, float(sq["morale"]))
	_refresh(sq)
	if float(sq["morale"]) < ROUT_AT and not sq["members"].is_empty():
		_rout_squad(sq, "morale", true)


func is_routing(e) -> bool:
	return e != null and is_instance_valid(e) and _rout.has(e.get_instance_id())


func is_officer(e) -> bool:
	if e == null or not is_instance_valid(e) or not _sq_of.has(e.get_instance_id()):
		return false
	return _sq_of[e.get_instance_id()]["officer"] == e


func update(delta: float) -> void:
	if run == null:
		return
	_t += delta
	# forget units that left without dying (escaped, breached, cleared at the end of a wave); twice a second is plenty
	_prune_t -= delta
	if _prune_t <= 0.0:
		_prune_t = 0.5
		for id in _sq_of.keys():
			if instance_from_id(id) == null:
				_sq_of.erase(id)
	var visible_now := false   # link lines; the flags are nodes of their own
	for sq in squads.duplicate():
		var before: int = sq["members"].size()
		var alive: Array = []
		for m in sq["members"]:
			if is_instance_valid(m) and m.hp > 0.0:
				alive.append(m)
		if alive.size() != before:
			sq["members"] = alive
			_refresh(sq)
		if alive.is_empty():
			squads.erase(sq)
			if is_same(_by_gid.get(sq["gid"], {}), sq):
				_by_gid.erase(sq["gid"])
			continue
		var off = sq["officer"]
		if off != null and is_instance_valid(off) and not sq["routing"]:
			sq["morale"] = minf(1.0, float(sq["morale"]) + RECOVER * delta)
		if _t - float(sq["born"]) < LINK_TIME:
			visible_now = true   # link lines
		sq["lag"] = _lag(sq)
	for id in _rout.keys():
		var r: Dictionary = _rout[id]
		var u = r["u"]
		if not is_instance_valid(u):
			_rout.erase(id)
			continue
		r["t"] = float(r["t"]) + delta
		if float(r["t"]) > ROUT_FAILSAFE and run.enemies.has(u) and run.has_method("_remove_enemy"):
			_rout.erase(id)
			run._remove_enemy(u, false)
	if not ("view3d" in run and run.view3d != null):   # there extras.gd puts them
		_place_flags(delta)
	if visible_now or _was_visible:
		queue_redraw()   # no link line to draw: leave the node alone
	_was_visible = visible_now


func morale() -> float:
	if general_down and not _tide():
		return 0.0
	var tot := 0.0
	var n := 0
	for sq in squads:
		var c: int = sq["members"].size()
		if c == 0:
			continue
		tot += (0.0 if sq["routing"] else float(sq["morale"])) * c
		n += c
	return 1.0 if n == 0 else clampf(tot / n, 0.0, 1.0)


# ---------------------------------------------------------------- squad bookkeeping
func _new_squad(gid: int) -> Dictionary:
	var roll := "flank" if randf() < FLANK_CHANCE else "assault"
	if _tide() or bool(run.get("line_rule")):
		roll = "assault"
	return {
		"gid": gid, "members": [], "officer": null, "had_officer": false, "lead": null,
		"morale": 1.0, "routing": false, "steady": false,
		"roll": roll, "intent": roll, "side": (1.0 if randf() < 0.5 else -1.0),
		"born": _t, "face": Vector2.LEFT, "slots": {}, "lag": 0.0,
	}


func _refresh(sq: Dictionary) -> void:
	var members: Array = sq["members"]
	if members.is_empty():
		sq["lead"] = null
		return
	# officer: the first non-archer of a squad of 3+
	if not sq["had_officer"] and members.size() >= 3:
		for m in members:
			if m.kind != "archer":
				_promote(sq, m)
				break
	var all_heavy := true
	var all_archer := true
	for m in members:
		if m.kind != "heavy":
			all_heavy = false
		if m.kind != "archer":
			all_archer = false
	sq["steady"] = all_heavy
	sq["intent"] = "skirmish" if all_archer else sq["roll"]
	# leader
	var lead = null
	var off = sq["officer"]
	if off != null and is_instance_valid(off):
		lead = off
	elif not sq["had_officer"]:
		for m in members:
			if m.kind != "archer":
				lead = m
				break
		if lead == null:
			lead = members[0]
	sq["lead"] = lead
	if lead != null:
		_make_slots(sq, lead)


func _promote(sq: Dictionary, e) -> void:
	sq["officer"] = e
	sq["had_officer"] = true
	e.max_hp *= 2.0
	e.hp *= 2.0
	e.tex_h *= 1.15
	e.radius *= 1.1
	e.set_meta("officer", true)


## Formation slots in the leader's frame (x = forward): spears/heavies in a shallow wedge
## in front of the leader, archers in a line behind.
func _make_slots(sq: Dictionary, lead) -> void:
	var front: Array = []
	var back: Array = []
	for m in sq["members"]:
		if m == lead:
			continue
		if m.kind == "archer":
			back.append(m)
		else:
			front.append(m)
	var slots := {}
	_row(slots, front, lead.radius, 1.0)
	_row(slots, back, lead.radius, -1.0)
	sq["slots"] = slots


func _row(slots: Dictionary, row: Array, lead_r: float, sgn: float) -> void:
	if row.is_empty():
		return
	var maxr := 0.0
	for m in row:
		maxr = maxf(maxr, m.radius)
	var sp := maxr * 2.0 + 18.0
	var per_rank := 5
	var x0 := (lead_r + maxr + 14.0) * sgn
	for i in row.size():
		var rank := i / per_rank
		var n := mini(per_rank, row.size() - rank * per_rank)
		var k := i % per_rank
		var y := (float(k) - float(n - 1) * 0.5) * sp
		var x := x0 + sgn * float(rank) * (maxr * 2.0 + 12.0)
		if sgn > 0.0:
			x -= absf(y) * 0.3  # wedge: the middle of the front rank leads
		slots[row[i].get_instance_id()] = Vector2(x, y)


func _lag(sq: Dictionary) -> float:
	var lead = sq["lead"]
	if lead == null or not is_instance_valid(lead):
		return 0.0
	var ang: float = sq["face"].angle()
	var tot := 0.0
	var n := 0
	for m in sq["members"]:
		if m == lead or not sq["slots"].has(m.get_instance_id()):
			continue
		var slot: Vector2 = lead.position + (sq["slots"][m.get_instance_id()] as Vector2).rotated(ang)
		tot += m.position.distance_to(slot)
		n += 1
	return 0.0 if n == 0 else tot / n


func _rout_squad(sq: Dictionary, reason: String, horn: bool) -> void:
	if sq["routing"] or _tide():
		return
	sq["routing"] = true
	if run.bot:
		print("BOT rout squad=%d n=%d reason=%s morale=%.2f" % [sq["gid"], sq["members"].size(), reason, sq["morale"]])
	for m in sq["members"]:
		_rout_unit(m)
	if horn:
		Sfx.play("horn", 0.7)


func _rout_unit(e) -> void:
	if e == null or not is_instance_valid(e) or e.is_boss or e.hp <= 0.0:
		return
	var id: int = e.get_instance_id()
	if _rout.has(id):
		return
	_rout[id] = {"u": e, "dir": _edge_dir(e), "t": 0.0}
	e.set_meta("routing", true)
	run._float_text(e.position + Vector2(-30.0, -e.tex_h * 0.5 - 10.0), Loc.pick({"vi": "Tháo chạy!", "en": "Fleeing!"}), UI.PAPER)


# ---------------------------------------------------------------- steering
func _goal_pos(e) -> Vector2:
	if int(run.get("goal_for_id")) == e.get_instance_id():
		return run.goal_for_pos   # set by run._update_enemies for this very enemy, this frame
	if run.has_method("_goal_for"):
		var g = run._goal_for(e)
		if g != null and is_instance_valid(g):
			return g.position
	if run.player != null and is_instance_valid(run.player):
		return run.player.position
	return e.position + Vector2.LEFT * 500.0


func _lead_steer(e, sq: Dictionary, desired: Vector2, goal: Vector2, delta: float) -> Vector2:
	if desired.length() > 5.0:
		var a := lerp_angle(sq["face"].angle(), desired.angle(), clampf(delta * 2.5, 0.0, 1.0))
		sq["face"] = Vector2.from_angle(a)
	var v := desired
	var dist: float = e.position.distance_to(goal)
	if sq["intent"] == "flank" and dist > 240.0:
		# swing wide: the farther away, the wider the arc, so they come in from the side
		v = v.rotated(float(sq["side"]) * clampf((dist - 240.0) / 500.0, 0.0, 1.0) * 0.95)
	if float(sq["lag"]) > 140.0 and dist > 400.0:
		v *= 0.7  # let the ranks catch up before closing in
	return v


func _member_steer(e, sq: Dictionary, desired: Vector2, goal: Vector2, lead) -> Vector2:
	var id: int = e.get_instance_id()
	if not sq["slots"].has(id):
		return desired
	var engage := ENGAGE_ARCHER if e.kind == "archer" else ENGAGE_MELEE
	var dist_goal: float = e.position.distance_to(goal)
	if dist_goal < engage:
		return desired
	if e.kind != "archer" and lead.position.distance_to(goal) < engage:
		return desired  # the leader is in the fight: charge!
	var slot: Vector2 = lead.position + (sq["slots"][id] as Vector2).rotated(sq["face"].angle())
	var to: Vector2 = slot - e.position
	var keep: Vector2 = lead.vel + to * 2.2
	var cap: float = e.speed * 1.2
	keep = keep.limit_length(cap)
	var w := 0.8 * clampf((dist_goal - engage) / 160.0, 0.0, 1.0)
	return (desired * (1.0 - w) + keep * w).limit_length(cap)


func _skirmish(e, sq: Dictionary, desired: Vector2, goal: Vector2) -> Vector2:
	var away: Vector2 = e.position - goal
	var d := away.length()
	if d < 0.001:
		return desired
	var n := away / d
	var radial := clampf((SKIRMISH_R - d) / 120.0, -1.0, 1.0)
	var v := n.orthogonal() * float(sq["side"]) * 0.6 + n * radial
	if v.length() < 0.01:
		return desired
	v = v.normalized() * e.speed
	return (desired * 0.35 + v * 0.65).limit_length(e.speed * 1.1)


func _flee(e, r: Dictionary) -> Vector2:
	var dir: Vector2 = r["dir"]
	if run.player != null and is_instance_valid(run.player):
		var away: Vector2 = e.position - run.player.position
		var d := away.length()
		if d < 220.0 and d > 0.01:
			dir = (dir + away / d * 0.6).normalized()
	return dir * e.speed * ROUT_SPEED


func _edge_dir(e) -> Vector2:
	if not run.land:
		return Vector2.RIGHT  # on water boats flee back downstream, the way they came
	var ws := _world()
	var p: Vector2 = e.position
	var best := Vector2.RIGHT
	var bd := ws.x - p.x
	if p.x < bd:
		bd = p.x
		best = Vector2.LEFT
	if p.y < bd:
		bd = p.y
		best = Vector2.UP
	if ws.y - p.y < bd:
		best = Vector2.DOWN
	return best


func _world() -> Vector2:
	var ww = run.get("WW")
	var wh = run.get("WH")
	return Vector2(float(ww) if ww != null else 1280.0, float(wh) if wh != null else 720.0)


func _tide() -> bool:
	return run != null and bool(run.tide_mode)


# ---------------------------------------------------------------- drawing (world coordinates)
func _draw() -> void:
	if run == null:
		return
	for sq in squads:
		var lead = sq["lead"]
		var age: float = _t - float(sq["born"])
		if age < LINK_TIME and lead != null and is_instance_valid(lead) and sq["members"].size() > 1:
			var a := 0.5 * (1.0 - age / LINK_TIME)
			for m in sq["members"]:
				if m != lead and is_instance_valid(m):
					DrawKit.line(self, lead.position, m.position, Color(1.0, 0.92, 0.6, a), 2.0)


## A flag node for every officer and every routing soldier; spare ones are hidden and used again.
func _place_flags(delta: float) -> void:
	var n := 0
	for sq in squads:
		var off = sq["officer"]
		if off != null and is_instance_valid(off) and not _rout.has(off.get_instance_id()):
			_flag(n).show_for(off, false, _t, delta)
			n += 1
	for r in _rout.values():
		if is_instance_valid(r["u"]):
			_flag(n).show_for(r["u"], true, _t, delta)
			n += 1
	for i in range(n, _flags.size()):
		_flags[i].visible = false


func _flag(i: int) -> Flag:
	while _flags.size() <= i:
		var f := Flag.new()
		add_child(f)
		_flags.append(f)
	return _flags[i]


## One pennant or white flag: its own node that follows its bearer, so only the cloth is drawn again, FLAG_HZ times a
## second, instead of every flag on every frame.
class Flag extends Node2D:
	const FLAG_HZ := 15.0
	var u = null
	var white := false
	var t := 0.0          # squads clock
	var _wait := 0.0

	func _process(_delta: float) -> void:
		if visible and not is_instance_valid(u):   # the wave was cleared while the battle stands still (a freed u == null)
			u = null
			visible = false

	func show_for(unit, is_white: bool, clock: float, delta: float) -> void:
		_wait -= delta
		if u != unit or white != is_white:
			u = unit
			white = is_white
			_wait = 0.0
		t = clock
		position = u.position
		modulate.a = u.modulate.a   # its bearer fades past the edge of the map (run._update_enemies)
		visible = true
		if _wait <= 0.0:
			_wait = 1.0 / (FLAG_HZ * (0.5 if DrawKit.low else 1.0))
			queue_redraw()

	func _draw() -> void:
		if u == null or not is_instance_valid(u):
			return
		if white:
			_draw_white()
		else:
			_draw_pennant()

	func _draw_pennant() -> void:
		var a: float = u.fog_alpha
		var x: float = u.radius * 0.6
		var base := Vector2(x, -u.tex_h * 0.4)
		var top := Vector2(x, -u.tex_h * 0.5 - 50.0)
		DrawKit.line(self, base, top, Color(0.25, 0.16, 0.07, a), 3.0)
		DrawKit.disc(self, top, 3.5, Color(0.85, 0.7, 0.2, a))
		var ph: float = t * 6.0 + float(u.get_instance_id() % 7)
		# black pennant with a red band and red trim (allied pennants are plain red)
		var pts := _cloth(top, ph, 6, 1.0)
		DrawKit.strip(self, pts, Color(0.09, 0.07, 0.06, a))
		DrawKit.strip(self, _cloth(top, ph, 2, 0.6), Color(0.8, 0.1, 0.07, a))
		pts.remove_at(7)   # the tip belongs to both sides; the trim passes it once
		pts.append(pts[0])
		DrawKit.pline(self, pts, Color(0.8, 0.1, 0.07, a), 2.0)

	## The upper edge out to step `n`, then the lower edge back.
	func _cloth(top: Vector2, ph: float, n: int, part: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(n * 2 + 2)
		for i in n + 1:
			var s := float(i) / 6.0 * part
			var w := sin(ph - s * 3.0) * 4.0 * s + 2.0
			out[i] = top + Vector2(s * 42.0, s * 13.0 + w)
			out[n * 2 + 1 - i] = top + Vector2(s * 42.0, 26.0 - s * 13.0 + w)
		return out

	func _draw_white() -> void:
		var a: float = u.fog_alpha
		var x: float = -u.radius * 0.4
		var base := Vector2(x, -u.tex_h * 0.3)
		var top := Vector2(x, -u.tex_h * 0.5 - 22.0)
		DrawKit.line(self, base, top, Color(0.3, 0.2, 0.1, a), 2.0)
		var ph: float = t * 9.0 + float(u.get_instance_id() % 5)
		var w1 := sin(ph) * 2.5
		var w2 := sin(ph - 1.5) * 2.5
		var pts := PackedVector2Array([top, top + Vector2(16.0, w1), top + Vector2(16.0, 11.0 + w2), top + Vector2(0.0, 11.0)])
		DrawKit.poly(self, pts, Color(0.97, 0.97, 0.94, a))
		pts.append(top)
		DrawKit.pline(self, pts, Color(0.2, 0.2, 0.2, a * 0.8), 1.0)
