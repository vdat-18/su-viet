extends RefCounted
## "Chiến đấu hai người" (local co-op, prefix cp_): pure helper rules. No scene tree, no input, no randomness.
## Used by src/game/coop.gd (the second hero) and src/game/run.gd. Strings: src/data/ui/coop.json.
## Rules in one place:
##   * each hero has own hp; a downed hero (hp <= 0) is revived when the other stands within REVIVE_RANGE for
##     REVIVE_TIME seconds; both down = the run is lost.
##   * the second hero is tethered to the first (MAX_APART); the camera frames both (zoom 1.0 down to MIN_ZOOM).
##   * enemies pick the nearer standing hero (small stickiness so they do not flip back and forth).
##   * enemy hp and wave size scale by SCALE.

const REVIVE_TIME := 2.0
const REVIVE_RANGE := 110.0
const REVIVE_HP := 0.35            # fraction of max hp a revived hero gets back
const REVIVE_IMMUNE := 2.0
const SCALE := 1.4                 # enemy hp and enemy count factor on top of the difficulty
const MAX_APART := Vector2(1200.0, 650.0)
const MARGIN := Vector2(360.0, 200.0)
const MIN_ZOOM := 0.6
const STICKY := 0.85               # a new target must be this fraction as far as the current one to take over
const DEAD := 0.2


## Enemy multipliers with the co-op factor on hp and count (everything else is the difficulty's own).
static func scaled(dm: Dictionary) -> Dictionary:
	var out := dm.duplicate()
	out["hp"] = float(dm["hp"]) * SCALE
	out["count"] = float(dm["count"]) * SCALE
	return out


## Touch-only device: a phone or tablet web / native build (no keyboard, one screen). Features come from OS.has_feature.
static func touch_only(features: Array) -> bool:
	for f in ["mobile", "android", "ios", "web_android", "web_ios"]:
		if features.has(f):
			return true
	return false


## touch_only() for the device this runs on.
static func here_touch_only() -> bool:
	return touch_only(["mobile", "android", "ios", "web_android", "web_ios"].filter(func(f: String) -> bool: return OS.has_feature(f)))


## Strength of four opposite keys as a movement vector (length <= 1, dead zone, no faster diagonals).
static func move_vector(up: float, down: float, left: float, right: float) -> Vector2:
	var v := Vector2(right - left, down - up)
	if v.length() < 0.05:
		return Vector2.ZERO
	return v.limit_length(1.0)


## Gamepad stick with a radial dead zone, rescaled so the edge of the zone is 0.
static func stick_vector(x: float, y: float, dead: float = DEAD) -> Vector2:
	var v := Vector2(x, y)
	var l := v.length()
	if l <= dead:
		return Vector2.ZERO
	return v.normalized() * clampf((l - dead) / (1.0 - dead), 0.0, 1.0)


## One step of a revive timer: counts up while the helper stands near, falls back twice as fast otherwise.
static func revive_step(timer: float, helper_near: bool, delta: float) -> float:
	if helper_near:
		return minf(timer + delta, REVIVE_TIME)
	return maxf(0.0, timer - delta * 2.0)


static func revived(timer: float) -> bool:
	return timer >= REVIVE_TIME


## A hero is down at 0 hp or less.
static func is_down(hp: float) -> bool:
	return hp <= 0.0


## The run is lost only when both heroes are down.
static func team_lost(hp1: float, hp2: float) -> bool:
	return is_down(hp1) and is_down(hp2)


static func near_enough(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) <= REVIVE_RANGE


## Camera centre and zoom framing both heroes. view = screen size in world pixels at zoom 1.
static func frame(a: Vector2, b: Vector2, view: Vector2) -> Dictionary:
	var span := Vector2(absf(a.x - b.x), absf(a.y - b.y)) + MARGIN
	var z := minf(1.0, minf(view.x / span.x, view.y / span.y))
	return {"center": (a + b) * 0.5, "zoom": clampf(z, MIN_ZOOM, 1.0)}


## Frame a single hero (the other is down): follows the standing one at zoom 1.
static func frame_one(a: Vector2) -> Dictionary:
	return {"center": a, "zoom": 1.0}


## Pull p back so it is never further than MAX_APART from the anchor (a box, not a circle: the screen is wide).
static func tether(anchor: Vector2, p: Vector2) -> Vector2:
	var h := MAX_APART * 0.5
	return Vector2(clampf(p.x, anchor.x - h.x, anchor.x + h.x), clampf(p.y, anchor.y - h.y, anchor.y + h.y))


## Which hero an enemy goes for: 0 = first, 1 = second, -1 = nobody (both down). `current` is the last choice (-1 none).
static func pick_target(e: Vector2, p1: Vector2, down1: bool, p2: Vector2, down2: bool, current: int = -1) -> int:
	if down1 and down2:
		return -1
	if down1:
		return 1
	if down2:
		return 0
	var d1 := e.distance_to(p1)
	var d2 := e.distance_to(p2)
	if current == 0:
		return 1 if d2 < d1 * STICKY else 0
	if current == 1:
		return 0 if d1 < d2 * STICKY else 1
	return 0 if d1 <= d2 else 1


## The hero nearer to a point (pickups go to whoever reaches them): 0 / 1, downed heroes cannot pick up (-1 if both down).
static func nearer(at: Vector2, p1: Vector2, down1: bool, p2: Vector2, down2: bool) -> int:
	if down1 and down2:
		return -1
	if down1:
		return 1
	if down2:
		return 0
	return 0 if at.distance_to(p1) <= at.distance_to(p2) else 1


## Simple scripted second player for bot / test runs. Returns {"move": Vector2, "attack": bool, "dash": bool}.
## Downed partner: walk to them. Enemies close: keep a mid distance and shoot. Otherwise stay about 170 px from the partner.
static func bot_plan(me: Vector2, partner: Vector2, partner_down: bool, enemies: Array) -> Dictionary:
	if partner_down:
		var to := partner - me
		return {"move": to.normalized() if to.length() > REVIVE_RANGE * 0.5 else Vector2.ZERO, "attack": false, "dash": false}
	var nearest := Vector2.INF
	var nd := 1e9
	var crowd := 0
	var push := Vector2.ZERO
	for e in enemies:
		var d := me.distance_to(e)
		if d < nd:
			nd = d
			nearest = e
		if d < 120.0:
			crowd += 1
		if d < 230.0 and d > 1.0:
			push += (me - e) / d * ((230.0 - d) / 230.0)
	var mv := Vector2.ZERO
	var home_d := me.distance_to(partner)
	if home_d > 190.0:
		mv += (partner - me).normalized() * minf((home_d - 190.0) / 120.0, 1.0)
	if push.length() > 0.05:
		mv += push.normalized() * 1.2
	return {"move": mv.limit_length(1.0), "attack": nd < 430.0, "dash": crowd >= 2}
