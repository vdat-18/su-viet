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
