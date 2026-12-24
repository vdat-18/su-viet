extends RefCounted
## Pure rules of the flagship boss fights (Bach Dang 938 / 1288 and the land commanders): phases, the damage gate, move choice and timings.
## No autoloads, no nodes; randomness is injected. Used by src/game/flagship_boss.gd, tested in tests/boss_moves_tests.gd.
## The moves are game design, not history.

const THRESHOLDS: Array[float] = [0.66, 0.33]   # phase 1: 100-66%, phase 2: 66-33%, phase 3: below
const MIN_WARN := 0.7
const EASY_WARN := 1.3
const GAPS: Array[float] = [1.4, 1.1, 0.8]
## move: [warn, act, recover] in seconds. The drum's warning is its interruptible channel.
const TIMES := {
	"volley": [0.8, 0.3, 0.8],
	"ram": [1.0, 1.1, 1.2],
	"rain": [1.1, 0.15, 0.6],
	"escort": [0.7, 0.1, 0.6],
	"drum": [2.5, 0.1, 0.6],
	"burst": [0.7, 0.1, 0.8],
	"sweep": [0.9, 0.15, 1.1],  # land only: a warned circle round the commander
}
const DOUBLE_RAM_PAUSE := 0.6
const ESCORT_COOLDOWN := 14.0
const DRUM_COOLDOWN := 14.0
const DRUM_INTERRUPT := 60.0      # raw damage (before the ship's armour) that stops the drum
const DRUM_STAGGER := 2.0
const DRUM_BOOST := 1.35
const DRUM_BOOST_TIME := 6.0
const SNAG_BURST_EVERY := 2.5
const BURST_BOLTS := 14
const BURST_SAFE := PI / 3.0      # the 60 degree gap
const BOSS_CYCLE := {"prep": 8.0, "rise": 10.0, "high": 4.0, "ebb": 30.0}
const RAM_FAR := 300.0
const SWEEP_R := 180.0
const SWEEP_NEAR := 260.0
const LAND_CHARGE_REST := 1.8     # a commander is winded after a charge: the opening to strike
const EASY_HP := 0.75             # easy: a shorter fight


## Health multiplier of a fight: per weapon (cfg.weapon_hp, so each weapon gets a similar length) and difficulty.
static func hp_mul(cfg: Dictionary, weapon: String, easy: bool) -> float:
	return float((cfg.get("weapon_hp", {}) as Dictionary).get(weapon, 1.0)) * (EASY_HP if easy else 1.0)


static func phase_for(frac: float) -> int:
	if frac > THRESHOLDS[0]:
		return 1
	return 2 if frac > THRESHOLDS[1] else 3


## The health the current phase cannot be pushed below (0 in the last phase).
static func floor_for(phase: int, max_hp: float) -> float:
	return max_hp * THRESHOLDS[phase - 1] if phase >= 1 and phase <= THRESHOLDS.size() else 0.0


## One hit never crosses the next threshold. Returns {dmg, reached}.
static func gate(hp: float, max_hp: float, phase: int, dmg: float) -> Dictionary:
	var low := floor_for(phase, max_hp)
	if low > 0.0 and hp - dmg <= low:
		return {"dmg": maxf(0.0, hp - low), "reached": true}
	return {"dmg": dmg, "reached": false}


static func gap(phase: int) -> float:
	return GAPS[clampi(phase, 1, 3) - 1]


static func stuck_seconds(phase: int) -> float:
	return 6.0 if phase >= 3 else 5.0


static func warn_time(move: String, easy: bool) -> float:
	return maxf(MIN_WARN, float(TIMES[move][0])) * (EASY_WARN if easy else 1.0)


static func act_time(move: String) -> float:
	return float(TIMES[move][1])


static func recover_time(move: String) -> float:
	return float(TIMES[move][2])


## Moves allowed now with their weights. rain_from: the first phase with rain (Omar: 1, Hongcao: 2).
## only: the short move list of a smaller fight (bosses.json "moves"); its drum and escort start in phase 2.
static func weights(phase: int, dist: float, rain_from: int, escort_ready: bool, drum_ready: bool, land := false, only: Array = []) -> Dictionary:
	var far := dist > RAM_FAR
	if not only.is_empty():
		var all := {"volley": 2.5, "ram": 4.0 if far else 1.5, "sweep": 3.0 if dist < SWEEP_NEAR else 0.0,
			"escort": 1.2 if escort_ready and phase >= 2 else 0.0, "drum": 1.2 if drum_ready and phase >= 2 else 0.0}
		var out := {}
		for m in only:
			if float(all.get(m, 0.0)) > 0.0:
				out[m] = all[m]
		return out
	var w := {"volley": 1.5 if far else 2.5, "ram": 4.0 if far else 1.0}
	if phase >= rain_from:
		w["rain"] = 1.5
	if phase == 2:
		if escort_ready:
			w["escort"] = 1.2
		if drum_ready:
			w["drum"] = 1.0
	if phase >= 3:
		w["burst"] = 1.2 if far else 2.5
	if land and dist < SWEEP_NEAR:
		w["sweep"] = 3.0
	return w


## Weighted choice; never the same move twice in a row, unless it is the only one possible now.
static func pick(rng: RandomNumberGenerator, phase: int, dist: float, last: String, rain_from: int, escort_ready: bool, drum_ready: bool, land := false, only: Array = []) -> String:
	var w := weights(phase, dist, rain_from, escort_ready, drum_ready, land, only)
	if w.size() > 1:
		w.erase(last)
	var total := 0.0
	for k in w:
		total += float(w[k])
	var roll := rng.randf() * total
	for k in w:
		roll -= float(w[k])
		if roll <= 0.0:
			return str(k)
	return str(w.keys().back())


## Angle of bolt i of the ring; no bolt flies inside gap_center +- 30 degrees.
static func burst_angle(gap_center: float, i: int) -> float:
	return gap_center + BURST_SAFE * 0.5 + (TAU - BURST_SAFE) * float(i) / float(BURST_BOLTS - 1)


static func cycle_seconds(phase_name: String, base: float) -> float:
	return float(BOSS_CYCLE.get(phase_name, base))
