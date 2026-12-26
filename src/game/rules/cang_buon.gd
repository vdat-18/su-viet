extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "cang_buon" (ep04b, Champa: the trading harbour).
##
## The history lesson (docs/research/ep04b_champa.md, codex c04b_trade): the Champa coast lay on the
## sea route between China, Southeast Asia and India; Cham ports sold agarwood, ivory and fine
## timber, and trade made Champa wealthy and brought it into contact with many cultures.
## GAME DESIGN, NOT HISTORY: merchant ships (fictional) dock at two quays one after another.
## Stand at a quay with a waiting ship until the ring fills to receive its cargo: the hero is
## healed and one more harbour guard joins (trade makes the harbour stronger). A ship that waits
## too long, or whose quay is held by pirates, sails away. All numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_cang_buon.json"
const QUAYS := [[0.2, 0.22], [0.2, 0.78]]    # fractions of the world
const CAP_R := 120.0
const CAP_TIME := 2.0
const FIRST_SHIP := 6.0
const SHIP_GAP := 12.0         # seconds between ships
const SHIP_WAIT := 22.0        # a ship waits this long
const HEAL := 0.25             # of max hp
const MAX_EXTRA := 4
const GOODS := ["cangbuon_g0", "cangbuon_g1", "cangbuon_g2"]
const GOODS_COL := [Color("8a5a2a"), Color("f1e4bc"), Color("6b4a22")]

var run
var S: Dictionary = {}
var quays: Array = []          # {p, ship (0 none / left seconds), cap, good}
var next_ship := FIRST_SHIP
var delivered := 0
var extra := 0
var _t := 0.0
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
	for q in QUAYS:
		quays.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "ship": 0.0, "cap": 0.0, "good": 0})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "cangbuon_intro", UI.GREEN)


func _pirates_at(p: Vector2) -> bool:
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and (e.position as Vector2).distance_to(p) < CAP_R + 20.0:
			return true
	return false


func on_cycle_done(cycle: int) -> void:
	if run.bot:
		print("BOT cang_buon cycle=%d delivered=%d extra=%d" % [cycle, delivered, extra])


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	next_ship -= delta
	if next_ship <= 0.0:
		var free: Array = []
		for i in quays.size():
			if float(quays[i]["ship"]) <= 0.0:
				free.append(i)
		if not free.is_empty():
			var qi: int = free[randi() % free.size()]
			quays[qi]["ship"] = SHIP_WAIT
			quays[qi]["cap"] = 0.0
			quays[qi]["good"] = randi() % GOODS.size()
			Sfx.play("horn", 1.1, 1.2)
			_say("ship", "cangbuon_ship", UI.GOLD)
		next_ship = SHIP_GAP
	for q in quays:
		if float(q["ship"]) <= 0.0:
			continue
		var p: Vector2 = q["p"]
		q["ship"] = float(q["ship"]) - delta
		if float(q["ship"]) <= 0.0:
			q["cap"] = 0.0
			continue
		if _pirates_at(p):
			q["cap"] = maxf(float(q["cap"]) - delta, 0.0)
		elif pp.distance_to(p) < CAP_R:
			q["cap"] = float(q["cap"]) + delta
			if float(q["cap"]) >= CAP_TIME:
				_deliver(q)
		else:
			q["cap"] = maxf(float(q["cap"]) - delta * 0.5, 0.0)


func _deliver(q: Dictionary) -> void:
	var p: Vector2 = q["p"]
	q["ship"] = 0.0
	q["cap"] = 0.0
	delivered += 1
	run._particle(p, UI.GOLD, 14)
	Sfx.play("good")
	run._float_text(p + Vector2(0, -90), _s(GOODS[int(q["good"])]), UI.GOLD)
	if run.player and is_instance_valid(run.player):
		run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * HEAL)
	_say("trade%d" % mini(delivered, 3), "cangbuon_fact%d" % mini(delivered, 3), UI.GREEN)
	if extra < MAX_EXTRA and run.army and run.army.has_method("_spawn_ally"):
		extra += 1
		run.army._spawn_ally(str(run.army._most_missing_type()), p + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0)))


## test bot: go to the quay with a waiting ship (closest first) unless pirates hold it
func bot_goal() -> Vector2:
	var best := Vector2.INF
	var bd := 1e9
	for q in quays:
		if float(q["ship"]) <= 0.0 or _pirates_at(q["p"]):
			continue
		var d: float = (q["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = q["p"]
	return best


func hud_text() -> String:
	var line := _s("cangbuon_hud") % delivered
	for q in quays:
		if float(q["ship"]) > 0.0:
			return line + "\n" + _s("cangbuon_hud_wait") % int(ceil(float(q["ship"])))
	return line


func hud_icon() -> String:
	return "boat"


func hud_ratio() -> float:
	return -1.0


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for q in quays:
		var p: Vector2 = q["p"]
		# wooden quay
		for k in 4:
			var y := -30.0 + k * 20.0
			DrawKit.line(c, p + Vector2(-70, y), p + Vector2(70, y), UI.INK, 13.0)
			DrawKit.line(c, p + Vector2(-70, y), p + Vector2(70, y), Color("8a5a30"), 8.0)
		if float(q["ship"]) > 0.0:
			var pulse := 0.5 + 0.5 * sin(_t * 4.0)
			DrawKit.circle_line(c, p, CAP_R, Color(UI.GOLD, 0.4 + 0.3 * pulse), 4.0, 48)
			if float(q["cap"]) > 0.0:
				DrawKit.arc(c, p, CAP_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(q["cap"]) / CAP_TIME, 40, UI.GREEN, 8.0)
			_ship(c, p + Vector2(-20.0, -64.0 + sin(_t * 2.0 + p.y) * 4.0), GOODS_COL[int(q["good"])])


func _ship(c: Node2D, p: Vector2, cargo: Color) -> void:
	var hull := PackedVector2Array([p + Vector2(-60, 0), p + Vector2(60, 0), p + Vector2(42, 24), p + Vector2(-42, 24)])
	DrawKit.poly(c, hull, Color("6b4a2a"))
	DrawKit.pline(c, PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[0]]), UI.INK, 3.0)
	DrawKit.line(c, p + Vector2(0, 0), p + Vector2(0, -52), UI.INK, 5.0)
	DrawKit.poly(c, PackedVector2Array([p + Vector2(0, -50), p + Vector2(40, -20), p + Vector2(0, -8)]), Color("f1e4bc"))
	for i in 3:
		DrawKit.disc(c, p + Vector2(-26.0 + 26.0 * i, -6.0), 9.0, cargo)
		DrawKit.circle_line(c, p + Vector2(-26.0 + 26.0 * i, -6.0), 9.0, UI.INK, 2.0, 16)
