extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "mua_gat" (ep00, prehistory: the Dong Son rice harvest).
##
## The history lesson (docs/research/ep00_tiensu_dongson.md, codex c00_lua_nuoc, c00_duc_dong):
## Dong Son people lived mainly by wet-rice farming, used bronze ploughshares and sickles, and
## raised buffalo and other animals. In the game three rice plots stand beside the village.
## GAME DESIGN, NOT HISTORY: wild beasts (fictional) trample a plot while they stand in it, and
## the hero standing in a plot drives them off and lets the rice recover. If every plot is
## lost the harvest fails. No source describes such a raid; all numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_mua_gat.json"
const PLOTS := [[0.16, 0.26], [0.16, 0.74], [0.33, 0.5]]   # fractions of the world
const PLOT_R := 125.0
const FULL := 100.0
const DRAIN := 3.0             # grain lost per second per beast inside the plot
const BOSS_DRAIN := 6.0
const GUARD_REGROW := 8.0      # grain regained per second while the hero stands in the plot
const SLOW_REGROW := 0.6       # tiny regrowth when nobody tramples it
const FACTS := ["muagat_fact0", "muagat_fact1", "muagat_fact2"]

var run
var S: Dictionary = {}
var plots: Array = []          # {p, grain}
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
	for q in PLOTS:
		plots.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "grain": FULL})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "muagat_intro", UI.GREEN)
	elif cycle - 1 < FACTS.size():
		_say("fact%d" % cycle, FACTS[cycle - 1], UI.GOLD)


func _alive() -> int:
	var n := 0
	for pl in plots:
		if float(pl["grain"]) > 0.0:
			n += 1
	return n


## Grain left in all plots together, 0 to 1.
func _grain() -> float:
	var g := 0.0
	for pl in plots:
		g += float(pl["grain"]) / FULL
	return g / float(maxi(plots.size(), 1))


func on_cycle_done(cycle: int) -> void:
	if run.bot:
		print("BOT mua_gat cycle=%d grain=%s" % [cycle, hud_text()])


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for pl in plots:
		var g := float(pl["grain"])
		if g <= 0.0:
			continue
		var p: Vector2 = pl["p"]
		var drain := 0.0
		for e in run.enemies:
			if is_instance_valid(e) and e.hp > 0.0 and (e.position as Vector2).distance_to(p) < PLOT_R:
				drain += BOSS_DRAIN if e.is_boss else DRAIN
		if drain > 0.0:
			g -= drain * delta
			if g <= 0.0:
				g = 0.0
				run._particle(p, Color("7a5a2a"), 14)
				_say("lost", "muagat_lost", UI.RED)
		if pp.distance_to(p) < PLOT_R and g > 0.0:
			g += GUARD_REGROW * delta
		elif drain <= 0.0 and g > 0.0:
			g += SLOW_REGROW * delta
		pl["grain"] = clampf(g, 0.0, FULL)


func end_check() -> int:
	if run.tut >= 0 or plots.is_empty():
		return 0
	return -1 if _alive() == 0 else 0


## test bot: guard the plot that is under the most pressure, otherwise the emptiest one
func bot_goal() -> Vector2:
	var best := Vector2.INF
	var bs := -1.0
	for pl in plots:
		var g := float(pl["grain"])
		if g <= 0.0:
			continue
		var p: Vector2 = pl["p"]
		var score := (FULL - g)
		for e in run.enemies:
			if is_instance_valid(e) and (e.position as Vector2).distance_to(p) < PLOT_R + 220.0:
				score += 40.0
		if score > bs:
			bs = score
			best = p
	return best


func hud_text() -> String:
	var parts: Array = []
	for pl in plots:
		parts.append("%d%%" % int(round(float(pl["grain"]))))
	return _s("muagat_hud") % " · ".join(parts)


func hud_icon() -> String:
	return "rice"


func hud_ratio() -> float:
	return _grain()


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	# three passes (plots, stalks, grain heads) so each kind of primitive is one batch instead of alternating line / dot
	var heads := PackedVector2Array()
	var stalks := PackedVector2Array()
	for pl in plots:
		var p: Vector2 = pl["p"]
		var f := float(pl["grain"]) / FULL
		var col := Color(0.55, 0.62, 0.2, 0.28).lerp(Color(0.4, 0.3, 0.15, 0.3), 1.0 - f)
		DrawKit.disc(c, p, PLOT_R, col)
		DrawKit.circle_line(c, p, PLOT_R, Color(UI.GOLD, 0.35 + 0.2 * f), 4.0, 48)
		var n := int(round(18.0 * f))
		for i in n:
			var a := float(i) * 2.399
			var r := PLOT_R * (0.15 + 0.78 * fmod(float(i) * 0.37, 1.0))
			var q := p + Vector2(cos(a), sin(a)) * r
			var sway := sin(_t * 1.6 + float(i)) * 3.0
			stalks.append(q)
			stalks.append(q + Vector2(sway, -26.0))
			heads.append(q + Vector2(sway * 1.2, -29.0))
	if not stalks.is_empty():
		c.draw_multiline(stalks, Color("a8a24a"), 3.0)
	for h in heads:
		DrawKit.disc(c, h, 5.0, Color("e0c25a"))
