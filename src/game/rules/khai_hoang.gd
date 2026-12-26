extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "khai_hoang" (ep19c, opening the south, 1558-1757).
##
## The history lesson (docs/research/ep19c_namtien.md, codex c19c_luudan, c19c_dattruoc, c19c_sulieu):
## the land in the south was not empty; Cham, Khmer and other peoples already lived there, and
## settlers (Vietnamese, Chinese and others) cleared land, dug canals and built villages together,
## mostly as ordinary people rather than armies.
## GAME DESIGN, NOT HISTORY: four patches of wild forest lie around the new village (fictional
## places). Stand in a patch until the ring fills to clear it for rice. Each cleared patch heals the
## hero and brings one more helper; a toast names the people whose work the real history tells of
## (Viet, Hoa, Cham, Khmer). The bandits and beasts are fictional too. All numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_khai_hoang.json"
const PATCHES := [[0.18, 0.24], [0.18, 0.76], [0.4, 0.14], [0.4, 0.86]]    # fractions of the world
const CAP_R := 105.0
const CAP_TIME := 3.0
const HEAL := 0.2              # of max hp per cleared patch
const MAX_EXTRA := 4
const PEOPLES := ["khaihoang_p0", "khaihoang_p1", "khaihoang_p2", "khaihoang_p3"]

var run
var S: Dictionary = {}
var patches: Array = []        # {p, cap, done}
var cleared := 0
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
	for q in PATCHES:
		patches.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "cap": 0.0, "done": false})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "khaihoang_intro", UI.GREEN)


func _enemy_near(p: Vector2) -> bool:
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and (e.position as Vector2).distance_to(p) < CAP_R + 40.0:
			return true
	return false


func on_cycle_done(cycle: int) -> void:
	if run.bot:
		print("BOT khai_hoang cycle=%d cleared=%d extra=%d" % [cycle, cleared, extra])


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for pt in patches:
		if pt["done"]:
			continue
		var p: Vector2 = pt["p"]
		if pp.distance_to(p) < CAP_R and not _enemy_near(p):
			pt["cap"] = float(pt["cap"]) + delta
			if float(pt["cap"]) >= CAP_TIME:
				_clear(pt)
		else:
			pt["cap"] = maxf(float(pt["cap"]) - delta * 0.5, 0.0)


func _clear(pt: Dictionary) -> void:
	var p: Vector2 = pt["p"]
	pt["done"] = true
	pt["cap"] = CAP_TIME
	var who: String = PEOPLES[cleared % PEOPLES.size()]
	cleared += 1
	run._particle(p, UI.GREEN, 16)
	Sfx.play("good")
	run._float_text(p + Vector2(0, -90), _s(who), UI.GOLD)
	if run.player and is_instance_valid(run.player):
		run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * HEAL)
	_say("cleared", "khaihoang_cleared", UI.GREEN)
	if cleared >= patches.size():
		_say("all", "khaihoang_all", UI.GOLD)
	if extra < MAX_EXTRA and run.army and run.army.has_method("_spawn_ally"):
		extra += 1
		run.army._spawn_ally(str(run.army._most_missing_type()), p + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0)))


## test bot: walk to the nearest patch that is still wild
func bot_goal() -> Vector2:
	if run.target != null and run.target.hp > 0.0:
		for e in run.enemies:   # the village is under attack: the bot defends first
			if is_instance_valid(e) and (e.position as Vector2).distance_to(run.target.position) < 420.0:
				return Vector2.INF
	var best := Vector2.INF
	var bd := 1e9
	for pt in patches:
		if pt["done"]:
			continue
		var d: float = (pt["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = pt["p"]
	return best


func hud_text() -> String:
	return _s("khaihoang_hud") % [cleared, patches.size()]


func hud_icon() -> String:
	return "sprout"


func hud_ratio() -> float:
	return float(cleared) / float(maxi(patches.size(), 1))


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for pt in patches:
		var p: Vector2 = pt["p"]
		if pt["done"]:
			DrawKit.disc(c, p, CAP_R, Color(0.6, 0.65, 0.25, 0.3))
			DrawKit.circle_line(c, p, CAP_R, Color(UI.GREEN, 0.5), 4.0, 40)
			for i in 3:   # furrows of a new rice field
				var y := -30.0 + 30.0 * i
				DrawKit.line(c, p + Vector2(-60, y), p + Vector2(60, y), Color("a8a24a"), 3.0)
			continue
		DrawKit.disc(c, p, CAP_R, Color(0.1, 0.25, 0.1, 0.3))
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		DrawKit.circle_line(c, p, CAP_R, Color(UI.PAPER, 0.3 + 0.3 * pulse), 4.0, 40)
		if float(pt["cap"]) > 0.0:
			DrawKit.arc(c, p, CAP_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(pt["cap"]) / CAP_TIME, 40, UI.GREEN, 8.0)
		for i in 5:   # wild trees
			var q := p + Vector2(-60.0 + 30.0 * i, (i % 2) * 22.0 - 12.0)
			DrawKit.line(c, q, q + Vector2(0, -34), UI.INK, 8.0)
			DrawKit.line(c, q, q + Vector2(0, -34), Color("6b4a22"), 4.0)
			DrawKit.disc(c, q + Vector2(0, -42), 17.0, UI.INK)
			DrawKit.disc(c, q + Vector2(0, -42), 14.0, Color("3f7a3a"))
