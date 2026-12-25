extends RefCounted
## Pure combat rules for the battle (src/game/run.gd): finishers, dash strike, perfect-dodge window, the special meter,
## the telegraph token pool and the numbers that go with them. No autoloads, no state. Preload it; no class_name.
## These are game mechanics, not history. Tests: tests/combat_logic_tests.gd.

# ---- finishers
const CHAIN_RESET := 1.2            # seconds without attacking that break the chain
const FINISH := {
	"cung": {"every": 5, "dmg": 2.0, "pierce": 2, "knock": 260.0, "length": 52.0, "speed": 760.0},
	"giao": {"every": 3, "dmg": 1.8, "pierce": 3, "knock": 0.0, "length": 52.0, "speed": 720.0},
	"cheo": {"every": 3, "dmg": 1.7, "pierce": 0, "knock": 520.0, "radius": 1.25, "hitstop": 0.07},
}

# ---- dash strike, perfect dodge, counter
const DASH_WINDOW := 0.30           # an attack this soon after a dash ends is a dash strike
const DASH_MUL := 1.6
const DASH_LUNGE := 60.0            # cheo only
const DODGE_MIN_DASH_T := 0.08      # of a 0.2 s dash: only its first 0.12 s count
const COUNTER_TIME := 1.5
const COUNTER_MUL := 2.0

# ---- special ("Tuyệt kỹ")
const METER_MAX := 100.0
const GAIN := {"hit": 4.0, "finisher": 6.0, "kill": 8.0, "dodge": 25.0}
const ARROWS := 13
const ARROW_ARC_DEG := 80.0
const ARROW_DMG := 12.0
const LUNGE_DIST := 280.0
const LUNGE_TIME := 0.22
const LUNGE_DMG := 55.0
const LUNGE_REACH := 40.0           # added to the target's radius, measured from the path
const LUNGE_KNOCK := 420.0
const SWEEP_R := 210.0
const SWEEP_DMG := 40.0
const SWEEP_KNOCK := 650.0
const SWEEP_ERASE_R := 230.0
const BOSS_KNOCK := 0.35
const AUTO_COUNT := 3
const AUTO_R := {"cung": 450.0, "giao": 220.0, "cheo": 220.0}

# ---- hit weight
const STAGGER := 0.12
const SQUASH_TIME := 0.1
const CORPSE_TIME := 0.35
const CORPSE_CAP := 24
const KICK := 6.0

# ---- telegraphs
const ARCHER_WIND := 0.45
const ARCHER_WIND_SPEED := 0.35
const AIM_LOCK := 0.2               # the aim no longer follows during the last part of the wind-up
const HEAVY_WIND := 0.70
const HEAVY_REACH := 70.0           # added to its radius: how near the goal must be to start a slam
const SLAM_R := 100.0
const SLAM_DMG := 18.0
const SLAM_RECOVER := 0.6
const SLAM_COOLDOWN := 2.5

# ---- waves: an opening, a reinforcement and a final push (boss waves are not split)
const WAVE_ALIVE_CAP := 14          # no more enemies of a wave join while this many are on the field
const WAVE_ALIVE_CAP_LOW := 10      # ... on low effects (weak devices)
const PART_ALIVE := 2               # the next part comes when at most this many are left (1 on easy) ...
const PART_MIN_WAIT := 1.5          # ... at least this long after the last one was out (at once when none are left)
const PART_SECS := 8.0              # ... or after this long whatever is left (longer on easy)
const PART_SECS_EASY := 12.0
const EMPTY_WAIT := 0.8             # an empty field never waits longer than this for a squad still to come
const LIGHT_MUL := 1.5              # from wave 2: more light soldiers, each weaker
const LIGHT_HP := 0.7
const LIGHT_DMG := 0.75             # ... hitting a little softer, so the hero and a defended place are not swamped


## Where each part of a wave of n soldiers ends, as a running count ([4, 7, 10]). Small waves have fewer parts.
static func wave_parts(n: int) -> Array[int]:
	var a := mini(n, maxi(3, int(round(n * 0.4))))
	var b := mini(n - a, maxi(2, int(round(n * 0.3))))
	var out: Array[int] = [a]
	if b > 0:
		out.append(a + b)
	if n - a - b > 0:
		out.append(n)
	return out


static func part_due(alive: int, waited: float, diff: String) -> bool:
	if alive <= 0:
		return true
	var easy := diff == "easy"
	if alive <= (1 if easy else PART_ALIVE) and waited >= PART_MIN_WAIT:
		return true
	return waited >= (PART_SECS_EASY if easy else PART_SECS)


static func alive_cap(low_fx: bool) -> int:
	return WAVE_ALIVE_CAP_LOW if low_fx else WAVE_ALIVE_CAP


static func light_count(n: int) -> int:
	return int(round(n * LIGHT_MUL))


## A heavy's slam grows and shrinks with its contact damage (land, endless waves, episode rules).
static func slam_damage(contact: float, base_contact: float) -> float:
	return SLAM_DMG * contact / maxf(base_contact, 0.001)


## Position in the chain of the attack being made now (1 = first).
static func chain_next(chain: int, idle: float) -> int:
	return 1 if idle > CHAIN_RESET else chain + 1


## True when the attack at this chain position is the finisher (the chain then starts again).
static func is_finisher(chain: int, every: int) -> bool:
	return chain >= maxi(1, every)


## Only a hit early in the dash is a perfect dodge; later ones are merely blocked.
static func is_perfect(dash_t: float) -> bool:
	return dash_t > DODGE_MIN_DASH_T


static func meter_add(meter: float, gain: float) -> float:
	return clampf(meter + gain, 0.0, METER_MAX)


static func meter_full(meter: float) -> bool:
	return meter >= METER_MAX - 0.001


## How many enemies of one kind (archer or heavy) may wind up at the same time.
static func tokens(diff: String) -> int:
	match diff:
		"easy":
			return 1
		"hard", "hero":
			return 3
	return 2


static func can_wind(active: int, diff: String) -> bool:
	return active < tokens(diff)


# ---- shield bearer and charger (game roles on light soldiers, no era-specific look), one kind per wave from wave 2
const SHIELD_ARC_DEG := 60.0        # guarded arc: this far either side of where it faces
const SHIELD_MUL := 0.2             # hero arrows and thrown spears from the front
const GUARD_BREAK := 2.0
const SHIELD_TURN := 2.4            # rad/s: slow enough to dash round it
const CHARGE_WIND := 0.6            # line warning (the line stops following for the last AIM_LOCK)
const CHARGE_TIME := 0.3
const CHARGE_SPEED := 800.0
const CHARGE_REACH := 270.0         # starts a charge when its goal is this near
const CHARGE_HIT := 2.0             # contact damage during the lunge
const CHARGE_RECOVER := 1.0
const RECOVER_MUL := 1.5            # damage taken while recovering
const CHARGE_COOLDOWN := 3.0        # after the recovery
const ROLE_HP := {"shield": 1.6, "charger": 3.0}      # a charger must live long enough to get its lunge in
const ROLE_SPEED := {"shield": 0.65, "charger": 1.1}


## The special soldier of wave index `cycle` (0 = first wave): none, then shield bearers and chargers in turn.
static func wave_role(cycle: int) -> String:
	if cycle < 1:
		return ""
	return "shield" if cycle % 2 == 1 else "charger"


## Whether the n-th light soldier of a wave (0 = first) takes the wave's role: every third, up to a few.
static func takes_role(n: int, diff: String) -> bool:
	return n % 3 == 1 and n / 3 < tokens(diff)


## `to_attacker` points from the shield bearer to whoever hits it.
static func in_front(heading: float, to_attacker: Vector2) -> bool:
	return absf(angle_difference(heading, to_attacker.angle())) <= deg_to_rad(SHIELD_ARC_DEG) + 0.001


static func from_behind(heading: float, to_attacker: Vector2) -> bool:
	return absf(angle_difference(heading, to_attacker.angle())) >= PI - deg_to_rad(SHIELD_ARC_DEG) - 0.001


## A hero hit that opens the guard: dash strike, finisher, special, or any hit from behind.
static func breaks_guard(src: String, finisher: bool, dash_strike: bool, rear: bool) -> bool:
	return finisher or dash_strike or src == "special" or (rear and (src == "arrow" or src == "melee"))
