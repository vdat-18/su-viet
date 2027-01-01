extends Node2D
## Mid-battle events (game mechanics, not history: gev_note says so on the pause screen). At most one per battle,
## on wave 2 or 3, picked from a seed: escort a supply cart (a raft on water), free a surrounded ally, or beat a
## warned flanking party. 20 seconds; missing it costs nothing. Clearing the wave also finishes it.
## Rules (which battlefields, which episode rules clash): src/data/events.json. Strings: ui/events.json.
## Hooks used (docs/modules.md): setup, on_wave_start, on_kill, on_cycle_done, update. It draws by itself.
## Seed: args "seed" if given, else episode id + number of battles played. QA: --event=cart|free|flank (wave 2).

const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
const PATH := "res://src/data/events.json"

const WARN := 3.0            # flank: warning before the party arrives (part of the 20 s)
const CART_SPEED := 70.0
const CART_NEAR := 170.0     # hero this close: the cart moves
const CART_BLOCK := 75.0     # an enemy this close holds it up
const CART_LEN := 420.0
const FREE_R := 70.0
const FREE_HOLD := 2.5
const HEAL := 25.0
const MERIT := 10
const TICK := 1.4            # seconds the green tick of a finished event stays

var run = null
var plan := {}              # {id, wave (cycle index), delay}; empty = no event in this battle
var limit := 20.0
var state := ""             # "" = not started, "on", "done", "missed"
var held := false           # the tick is waiting for the panels to close
var t := 0.0                # seconds left
var wait_t := 0.0           # seconds until the planned event starts; 0 = not waiting
var pos := Vector2.ZERO     # cart / captive / flank entry
var goal := Vector2.ZERO    # cart destination
var hold := 0.0             # free: seconds stood beside
var party: Array = []       # flank: spawned units still alive
var spawned := false
var _title := ""
var _tick_t := 0.0
var _tick_at := Vector2.ZERO
var _water := false


func setup(r) -> void:
	run = r
	if run.boss_only or run.endless or run.short or run.args.has("mutators"):
		return
	var data: Dictionary = read_data()
	limit = float(data.get("time", 20.0))
	var forced := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--event="):
			forced = str(a).get_slice("=", 1)
	var seed_v := int(run.args.get("seed", hash("%s:%d" % [run.ep.get("id", ""), int(Save.get_v("runs", 0))])))
	var side_kind := str(run.side.kind) if run.side != null else ""
	plan = pick(seed_v, data, context(run.mode, int(run.cycles), side_kind))
	if forced != "" and data.get("events", {}).has(forced):
		plan = {"id": forced, "wave": 1, "delay": 3.0}


static func read_data() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


## What the filter needs to know about a battle, from the episode's "mode".
static func context(mode: Dictionary, cycles: int, side_kind := "") -> Dictionary:
	return {"tide": str(mode.get("type", "")) == "tide_stakes", "land": str(mode.get("terrain", "water")) == "land",
		"rule": str(mode.get("rule", "")), "side": side_kind, "cycles": cycles}


static func eligible(data: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = []
	var all: Dictionary = data.get("events", {})
	for id: String in all:
		var c: Dictionary = all[id]
		if not bool(c.get("land" if ctx["land"] else "water", false)) or (ctx["tide"] and not bool(c.get("tide", false))):
			continue
		if (c.get("not_rules", []) as Array).has(ctx["rule"]) or (c.get("not_side", []) as Array).has(ctx["side"]):
			continue
		out.append(id)
	return out


## The same seed and battle always give the same event, wave and start delay.
static func pick(seed_v: int, data: Dictionary, ctx: Dictionary) -> Dictionary:
	var pool := eligible(data, ctx)
	if pool.is_empty() or int(ctx["cycles"]) < 2:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	rng.randi()  # the first draw of close seeds is alike
	var id: String = pool[rng.randi() % pool.size()]
	var wave := mini(1 + rng.randi() % 2, int(ctx["cycles"]) - 1)
	return {"id": id, "wave": wave, "delay": rng.randf_range(3.0, 6.0)}


func on_wave_start(cycle: int) -> void:
	wait_t = 0.0
	if state == "" and not plan.is_empty() and cycle == int(plan["wave"]) and not run.boss_cycle:
		wait_t = float(plan["delay"])


func update(delta: float) -> void:
	if _tick_t > 0.0:
		_tick_t = maxf(0.0, _tick_t - delta)
		queue_redraw()
	if wait_t > 0.0:
		if run.tut >= 0 or run.phase != "rise":
			return
		wait_t -= delta
		if wait_t <= 0.0:
			wait_t = 0.0
			start(str(plan["id"]))
		return
	if state != "on":
		return
	match str(plan["id"]):
		"cart":
			_cart(delta)
		"free":
			_free_ally(delta)
		"flank":
			_flank()
	if state == "on":
		t -= delta
		if t <= 0.0:
			_finish(false)
	queue_redraw()


func start(id: String) -> void:
	plan["id"] = id
	state = "on"
	t = limit
	hold = 0.0
	party.clear()
	spawned = false
	_water = not run.land
	var key := "gev_" + id + ("_water" if id == "cart" and _water else "")
	_title = Loc.t(key)
	match id:
		"cart":
			_place_cart()
		"free":
			pos = _spot(run.player.position, 420.0)
		"flank":
			pos = run._entry_point()
	Say.note(run, "gev")
	Say.tell(run, key, UI.GOLD)
	Sfx.play("horn", 0.8, 1.1)
	if run.get("bot") == true:
		print("BOT event ", id, " wave=", int(run.cycle) + 1)
	queue_redraw()


func _area() -> Rect2:
	var y0 := 130.0
	var y1: float = run.WH - 140.0
	if not run.land:
		y0 = float(run._bank_top()) + 60.0
		y1 = float(run._bank_bot()) - 60.0
	return Rect2(140.0, y0, run.WW - 280.0, y1 - y0)


## A free point about `dist` from `from`, inside the field; directions are tried in a seeded order.
func _spot(from: Vector2, dist: float) -> Vector2:
	var area := _area()
	var first := absi(int(run.cycle) * 3 + int(plan.get("delay", 0.0) * 10.0))
	var best := area.get_center()
	for i in 8:
		var p := from + Vector2.from_angle(float((first + i * 3) % 8) * TAU / 8.0) * dist
		var q := p.clamp(area.position, area.end)
		if q.distance_to(from) > best.distance_to(from) or i == 0:
			best = q
		if p == q:
			best = p
			break
	return run.terrain.push_out(best, 34.0) if run.terrain != null else best


func _place_cart() -> void:
	pos = _spot(run.player.position, 130.0)
	goal = _spot(pos, CART_LEN)


func _cart(delta: float) -> void:
	if not _hero_near(CART_NEAR):
		return
	for e: Unit in run.enemies:
		if e.position.distance_squared_to(pos) < CART_BLOCK * CART_BLOCK:
			return
	var dir: Vector2 = pos.direction_to(goal)
	if run.terrain != null:
		dir = run.terrain.path_dir(pos, goal, get_instance_id())
	pos += dir * minf(CART_SPEED * delta, pos.distance_to(goal))
	if run.terrain != null:
		pos = run.terrain.push_out(pos, 30.0)
	if pos.distance_to(goal) < 24.0:
		_finish(true)


func _free_ally(delta: float) -> void:
	var near := _hero_near(FREE_R, true)
	hold = hold + delta if near else maxf(0.0, hold - delta * 0.5)
	if hold >= FREE_HOLD:
		_finish(true)


## A standing hero (either of the two) within `r` of the marker; `body` adds the hero's own radius.
func _hero_near(r: float, body := false) -> bool:
	var p: Unit = run.player
	if p.hp > 0.0 and p.position.distance_to(pos) <= r + (p.radius if body else 0.0):
		return true
	var coop = run.get("coop")
	if coop == null or coop.unit == null:
		return false
	var q: Unit = coop.unit
	return q.hp > 0.0 and q.position.distance_to(pos) <= r + (q.radius if body else 0.0)


func _flank() -> void:
	if not spawned and t <= limit - WARN:
		spawned = true
		run.group_id += 1
		var before: int = run.enemies.size()
		for i in (2 if str(run.diff) == "easy" else 3):
			run._spawn("light", pos + Vector2((i - 1) * 46.0, (i % 2) * 40.0))
		party = run.enemies.slice(before)
		Sfx.play("horn", 0.8, 0.9)
	if not spawned:
		return
	# a man can leave the field without on_kill (routed, or removed by the squads' failsafe)
	for i in range(party.size() - 1, -1, -1):
		if not is_instance_valid(party[i]) or not run.enemies.has(party[i]):
			party.remove_at(i)
	if party.is_empty():
		_finish(true)


func on_kill(e: Unit, _from_ally := false) -> void:
	if state != "on" or not spawned:
		return
	party.erase(e)
	if party.is_empty():
		_finish(true)


## The wave is over, so the field is safe: whatever was being protected gets through.
func on_cycle_done(_cycle: int) -> void:
	wait_t = 0.0
	if state != "on":
		return
	if str(plan["id"]) == "flank" and not spawned:
		state = "done"  # the party never arrived: no reward, nothing missed
		queue_redraw()
		return
	_finish(true, true)


## The quiz and card panels cover the field: a success at wave end gets its tick when the next wave starts.
func say_held() -> void:
	if held:
		held = false
		_show_tick(run.player.position)


func _show_tick(at: Vector2) -> void:
	_tick_at = at + Vector2(0, -70)
	_tick_t = TICK
	queue_redraw()


func _finish(won: bool, at_wave_end := false) -> void:
	state = "done" if won else "missed"
	party.clear()
	queue_redraw()
	if run.get("bot") == true:
		print("BOT event ", plan["id"], " ", state, " left=%.1f" % t)
	if not won:
		return  # it costs nothing, so nothing is said
	if at_wave_end:
		held = true
	else:
		_show_tick(run.player.position if str(plan["id"]) == "flank" else pos)
	Sfx.play("upgrade")
	_reward(str(plan["id"]))


func _reward(id: String) -> void:
	var p: Unit = run.player
	var at: Vector2 = p.position + Vector2(0, -30)
	if id == "flank":
		run.run_merit += MERIT
		run._float_text(at, Loc.t("gev_merit") % MERIT, UI.GOLD)
	elif id == "free" and run.army != null and int(run.army.reinforce(1)) > 0:
		run._float_text(at, Loc.t("gev_ally"), UI.GREEN)
	else:
		_heal(p)
		var coop = run.get("coop")  # two players: both are healed
		if coop != null and coop.unit != null:
			_heal(coop.unit)


func _heal(u: Unit) -> void:
	if u.hp <= 0.0:  # a downed hero (two players) is not revived by it
		return
	u.hp = minf(u.max_hp, u.hp + HEAL)
	run._float_text(u.position + Vector2(0, -30), Loc.t("gev_heal") % int(HEAL), UI.GREEN)


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	draw_ground(self)
	if state == "on" and not (str(plan["id"]) == "flank" and spawned):
		_draw_label(self, pos.clamp(Vector2(160, 110), Vector2(run.WW - 160, run.WH - 40)))
		_draw_arrow(pos)


## What stands on the ground (the 3D view paints it on its ground canvas; the label goes over the picture).
func draw_ground(o: CanvasItem) -> void:
	if _tick_t > 0.0:
		var a := minf(1.0, _tick_t / 0.4)
		var pts := PackedVector2Array([_tick_at + Vector2(-18, 0), _tick_at + Vector2(-5, 14), _tick_at + Vector2(20, -16)])
		DrawKit.pline(o, pts, Color(UI.INK, a), 13.0)
		DrawKit.pline(o, pts, Color(0.45, 0.85, 0.4, a), 7.0)
	if state != "on":
		return
	var id := str(plan["id"])
	if id == "flank" and spawned:
		return  # the party itself is on screen
	var ink: Color = UI.INK
	var flat := o != self     # the 3D view has its own flag, cart and people: only the circles are painted there
	match id:
		"cart":
			DrawKit.circle_line(o, goal, 30.0, UI.GOLD, 3.0, 24)
			if flat:
				return
			DrawKit.line(o, goal + Vector2(0, 8), goal + Vector2(0, -44), ink, 4.0)
			DrawKit.tri_q(o, goal + Vector2(2, -44), goal + Vector2(34, -34), goal + Vector2(2, -24), UI.GOLD)
			_draw_cart(o)
		"free":
			DrawKit.circle_line(o, pos, FREE_R, Color(UI.GOLD, 0.8), 3.0, 32)
			DrawKit.disc(o, pos, FREE_R * clampf(hold / FREE_HOLD, 0.0, 1.0), Color(UI.GREEN, 0.3))
			if flat:
				return
			DrawKit.rect(o, Rect2(pos + Vector2(-9, -6), Vector2(18, 20)), UI.INDIGO)
			DrawKit.disc(o, pos + Vector2(0, -13), 7.0, Color(0.93, 0.78, 0.6))
			DrawKit.tri_q(o, pos + Vector2(-14, -15), pos + Vector2(14, -15), pos + Vector2(0, -29), Color(0.93, 0.84, 0.6))
		"flank":
			DrawKit.disc(o, pos.clamp(Vector2(40, 40), Vector2(run.WW - 40, run.WH - 40)), 22.0, Color(UI.RED, 0.85))


## The supplies: a raft on water, else two porters with a shoulder pole (no wheeled cart: this fits every period).
func _draw_cart(o: CanvasItem) -> void:
	var wood := Color(0.55, 0.34, 0.17)
	if _water:
		DrawKit.rect(o, Rect2(pos + Vector2(-28, -8), Vector2(56, 22)), wood)
		for x in [-18.0, 18.0]:
			DrawKit.line(o, pos + Vector2(x - 14, 18), pos + Vector2(x + 14, 18), UI.INK, 5.0)
	else:
		for x in [-32.0, 32.0]:
			DrawKit.rect(o, Rect2(pos + Vector2(x - 7, -6), Vector2(14, 20)), UI.INDIGO)
			DrawKit.disc(o, pos + Vector2(x, -13), 7.0, Color(0.93, 0.78, 0.6))
			DrawKit.tri_q(o, pos + Vector2(x - 12, -15), pos + Vector2(x + 12, -15), pos + Vector2(x, -27), Color(0.93, 0.84, 0.6))
		DrawKit.line(o, pos + Vector2(-32, -4), pos + Vector2(32, -4), wood, 5.0)
	for i in 3:  # sacks of rice
		DrawKit.disc(o, pos + Vector2(-16 + i * 16, -12 if _water else 8), 10.0, Color(0.9, 0.82, 0.6))


## Name and a shrinking bar for the time left, above the marker.
func _draw_label(o: CanvasItem, at: Vector2) -> void:
	var f: Font = ThemeDB.fallback_font
	_text(o, f, at + Vector2(0, -70), _title, 22, UI.GOLD)
	DrawKit.rect(o, Rect2(at + Vector2(-60, -60), Vector2(120, 7)), Color(0.1, 0.05, 0.02, 0.8))
	DrawKit.rect(o, Rect2(at + Vector2(-59, -59), Vector2(118.0 * clampf(t / limit, 0.0, 1.0), 5)), UI.GOLD)


func _text(o: CanvasItem, f: Font, at: Vector2, s: String, size: int, color: Color) -> void:
	var from := at - Vector2(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, 0.0)
	o.draw_string_outline(f, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0.1, 0.05, 0.02))
	o.draw_string(f, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Points from the screen edge to a marker that is off screen.
func _draw_arrow(to: Vector2) -> void:
	if run.cam == null:
		return
	var c: Vector2 = run.cam.get_screen_center_position()
	var half := maxf(640.0, float(run.get("VW") if run.get("VW") != null else 0.0) * 0.5)
	if Rect2(c - Vector2(half, 360), Vector2(half * 2.0, 720)).has_point(to):
		return
	var d := (to - c).normalized()
	var p := c + d * minf((half - 80.0) / maxf(absf(d.x), 0.001), 290.0 / maxf(absf(d.y), 0.001))
	var s := d.orthogonal()
	DrawKit.disc(self, p, 22.0, Color(UI.PAPER, 0.9))
	DrawKit.tri_q(self, p + d * 16.0, p - d * 9.0 + s * 11.0, p - d * 9.0 - s * 11.0, UI.RED)
