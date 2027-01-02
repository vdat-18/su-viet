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
const GAIN := {"hit": 4.0, "finisher": 6.0, "kill": 5.0, "dodge": 25.0, "impale": 20.0}   # part of what a kill gives lies on the ground (drops)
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
const PART_ALIVE := 5               # the next part overlaps the last: it comes when at most this many are left ...
const PART_ALIVE_EASY := 2
const PART_MIN_WAIT := 2.5          # ... at least this long after the last one was out (at once when none are left)
const PART_SECS := 8.0              # ... or after this long whatever is left (longer on easy)
const PART_SECS_EASY := 12.0
const EMPTY_WAIT := 0.8             # an empty field never waits longer than this for a squad still to come
const SHAPE_PARTS := {"one": [0.4, 0.3], "pincer": [0.3, 0.45], "ring": [0.3, 0.2]}   # opening, reinforcement; the rest is the final push
const HEAVY_GAP := 1.5              # ring: the heavy group comes this long after the others
const MARCH_VIEW := 50.0            # a squad appears this far outside the picture ...
const MARCH_NEAR := 430.0           # ... never nearer to the hero (or the defended place) than this
const LIGHT_MUL := 2.5              # squads brought near the picture die sooner, so from wave 2 there are more light soldiers ...
const LIGHT_MUL_FIRST := 2.0        # ... (wave 1, at full health)
const LIGHT_LEAST: Array[int] = [8, 14, 18]   # ... never fewer than this in the first, second, later waves
const LIGHT_MOST := 14               # ... nor more than this many extra (late endless waves are big already)
const LIGHT_LEAST_EASY: Array[int] = [5, 7, 9]
const LIGHT_HP := 1.75              # four plain arrows each on land instead of two: some live to reach the hero
const LIGHT_MUL_FAR := 1.5          # tide battles and rules with their own way in keep the long march: from wave 2, never on easy ...
const LIGHT_HP_FAR := 0.7           # ... more of them, each weaker
const BOSS_NEAR_HP := 1.5           # a commander who no longer spends half his fight walking in
const LIGHT_DMG := 0.75             # hitting a little softer, so the hero and a defended place are not swamped


## Where each part of a wave of n soldiers ends, as a running count ([4, 7, 10]). Small waves have fewer parts.
## The part that gives a shaped wave its shape is the biggest one.
static func wave_parts(n: int, shape := "one") -> Array[int]:
	var share: Array = SHAPE_PARTS[shape]
	var a := mini(n, maxi(3, int(round(n * float(share[0])))))
	var b := mini(n - a, maxi(2, int(round(n * float(share[1])))))
	var out: Array[int] = [a]
	if b > 0:
		out.append(a + b)
	if n - a - b > 0:
		out.append(n)
	return out


## The shape of wave `cycle` (0 = first): one squad, then a pincer (the reinforcement comes from two sides at once) and a
## ring (the final push comes in small groups all round). Neighbouring battles have the two the other way round.
static func wave_shape(cycle: int, episode: int) -> String:
	match cycle % 3:
		1:
			return "pincer" if episode % 2 == 0 else "ring"
		2:
			return "ring" if episode % 2 == 0 else "pincer"
	return "one"


## How many groups a shaped part of n soldiers comes in. Never more than three: a way out always stays open.
static func shape_groups(shape: String, n: int, diff: String) -> int:
	match shape:
		"pincer":
			return clampi(n, 1, 2)
		"ring":
			return clampi(n, 1, 2 if diff == "easy" else 3)
	return 1


## Pick `count` places round the middle as far apart (by angle) as they come, starting from the first one.
## Returns indices into `angles`. A place counts only when it is more than `least` radians from every one taken.
static func spread(angles: Array, count: int, least: float) -> Array[int]:
	var out: Array[int] = []
	if angles.is_empty():
		return out
	out.append(0)
	while out.size() < count:
		var best := -1
		var best_gap := least
		for i in angles.size():
			var gap := TAU
			for j in out:
				gap = minf(gap, absf(angle_difference(float(angles[i]), float(angles[j]))))
			if gap > best_gap + 0.001:
				best = i
				best_gap = gap
		if best < 0:
			break
		out.append(best)
	return out


static func part_due(alive: int, waited: float, diff: String) -> bool:
	if alive <= 0:
		return true
	var easy := diff == "easy"
	if alive <= (PART_ALIVE_EASY if easy else PART_ALIVE) and waited >= PART_MIN_WAIT:
		return true
	return waited >= (PART_SECS_EASY if easy else PART_SECS)


static func alive_cap(low_fx: bool) -> int:
	return WAVE_ALIVE_CAP_LOW if low_fx else WAVE_ALIVE_CAP


## `near`: the squads of this wave are brought near the picture.
static func light_count(n: int, cycle: int, diff := "normal", near := true) -> int:
	if not near:
		return n if cycle == 0 or diff == "easy" else int(round(n * LIGHT_MUL_FAR))
	if diff == "easy":
		return maxi(n, LIGHT_LEAST_EASY[clampi(cycle, 0, 2)])
	var more := mini(int(round(n * (LIGHT_MUL_FIRST if cycle == 0 else LIGHT_MUL))), n + LIGHT_MOST)
	return maxi(more, LIGHT_LEAST[clampi(cycle, 0, 2)])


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


# ---- the pounce of an ordinary light soldier: plant, leap along the warned lane, stand open for a moment
const POUNCE_WIND := 0.45           # the aim stops following for the last AIM_LOCK
const POUNCE_WIND_EASY := 0.6
const RUSH_FROM := 430.0            # not on easy: they run the last stretch before the pounce
const RUSH := 1.3
const POUNCE_TIME := 0.22
const POUNCE_SPEED := 740.0
const POUNCE_REACH := 195.0
const POUNCE_HIT := 3.2             # contact damage during the leap (of a soldier who is not one of the softer extra ones):
const POUNCE_HIT_WATER := 2.3       # ... about a heavy's slam; on water every blow is harder already
const POUNCE_RECOVER := 0.7
const POUNCE_COOLDOWN := 2.5        # after the recovery
const POUNCE_GAP := {"easy": 3.0, "normal": 1.2, "hard": 0.9, "hero": 0.8}   # between any two: a crowd stays readable
const CAMP_TIME := 1.5              # not on easy: who stands still this long gets no such gap, and two more of them at once
const CAMP_COOLDOWN := 0.8          # ... and each of them comes again sooner


static func pounce_wind(diff: String) -> float:
	return POUNCE_WIND_EASY if diff == "easy" else POUNCE_WIND


## How many may pounce at the same time; one while the very first wave of the game teaches it.
static func pounce_tokens(diff: String, first_wave: bool, camping := false) -> int:
	return 1 if first_wave else tokens(diff) + (2 if camping and diff != "easy" else 0)


# ---- zero in: stones at the place where the hero keeps standing (src/game/zero_in.gd). Never on easy.
const ZERO_STAY := 70.0             # within this of one spot counts as standing there: a wobble does not help, two steps do
const ZERO_AFTER := 3.0             # stands there this long: the first throw ...
const ZERO_GAP := 2.0               # ... and the next ones this long after the last landed
const ZERO_WIND := 1.0              # warning; a walking hero is out of the circle in a third of it
const ZERO_WIND_LONG := 1.5         # ... with Ong Su's help or automatic attack
const ZERO_R := 60.0
const ZERO_DMG := 5.0               # the first; each later one at the same place adds ZERO_MORE
const ZERO_MORE := 2.0
const ZERO_DMG_MOST := 13.0
const ZERO_FAR := 900.0             # nobody throws from further away
const ZERO_ARC := 170.0
const HIDDEN_SEE := 240.0           # reeds and forest on a big field hide the hero from everyone further away than this


static func zeroes_in(diff: String, first_wave: bool) -> bool:
	return diff != "easy" and not first_wave


static func zero_wind(gentle: bool) -> float:
	return ZERO_WIND_LONG if gentle else ZERO_WIND


## Of the n-th throw at the same place (1 = first).
static func zero_damage(n: int) -> float:
	return minf(ZERO_DMG_MOST, ZERO_DMG + ZERO_MORE * (n - 1))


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

const FEW_LEFT := 3                 # the last ones of a wave: not a scratch for this long and out of the hero's sight ...
const QUIET_TIME := 8.0             # ... and they come out to him (nobody hides behind a rock for ever)
const FAR_QUIET := 24.0             # the same for one in plain sight but further off than FAR_OFF: a big man can turn about for
const FAR_OFF := 600.0              # ever at a gate that is too narrow for him, out of everybody's reach


# ---- drops: what the hero's kills leave on the ground (src/game/drops.gd). A fixed count, never luck.
const DROP_EVERY := 3               # light soldiers and archers: the 1st, 4th, 7th ... leaves a drum
const DROP_CAP := 16                # on the ground at once; the oldest then comes by itself
const DROP_LIFE := 10.0
const DROP_BLINK := 2.0             # it pulses for the last part of its life
const DROP_PULL := 110.0            # from this near it flies to the hero
const DROP_METER := 8.0             # a drum
const DROP_HEAL := 8.0              # a rice bundle, for a wounded hero ...
const DROP_METER_RICE := 15.0       # ... or at full health
const DROP_PLACE := 10.0            # any of them, for the place he defends (400 health)


static func drops_now(nth: int) -> bool:
	return nth % DROP_EVERY == 1


# ---- the tide of an ordinary wave (game rules, not history: how fast the water moves and that it waits for the ships)
const PLANTED_WAIT := 1.0           # the flood starts this long after the last stake
const SCOUTS := 2                   # light boats that come in at once; the others wait for deeper water
const RISE_SHORT := 14.0
const HIGH_SHORT := 1.5
const HIGH_LONG := 3.0              # light boats are still about
const EBB_SHORT := 12.0
const EBB_EASE := 0.7                # it falls fast at first: the ships are caught early
const EBB_PULL := 1.8                # ... and carries a leaving ship onto the stakes in its way
const TURN_REST := 2                # smaller boats that may still be about when the water turns
const TURN_WAIT := 5.0              # some ships are past the stakes: how long the water waits for the others
const FLOOD := 1.6                  # the flood carries the big ships in ...
const FLOOD_FROM := 260.0           # ... until they are this near the hero
const SHIP_HP := 1.6                # a big ship lives until the water falls ...
const FLOAT_MUL := 0.75             # ... and arrows bite less while it floats free and there are stakes to lure it over
const IMPALE_SHARE := 0.45          # of a ship's full health, when it runs onto a stake
const EBB_REACH := 150.0            # how far to either side of a leaving ship the ebb may set it onto a stake


## The queue with light boats in front, for the scouts.
static func scouts_first(queue: Array) -> void:
	for i in SCOUTS:
		var at := queue.find("light", i)
		if at < 0:
			return
		queue.remove_at(at)
		queue.push_front("light")


## The big ships next: they are slow, and must be past the stakes while the water is still high.
static func ships_early(queue: Array) -> Array[String]:
	var out: Array[String] = []
	var rest: Array[String] = []
	for i in queue.size():
		if i < SCOUTS or queue[i] == "heavy":
			out.append(queue[i])
		else:
			rest.append(queue[i])
	out.append_array(rest)
	return out


## The water falls once all the big ships are past the stakes, or some are and the rest let it wait.
static func tide_turns(ships: int, past: int, waited: float) -> bool:
	return past > 0 and (past >= ships or waited >= TURN_WAIT)


## Whether a stake at `off` from a ship lies on its way out to the east.
static func on_the_way(off: Vector2) -> bool:
	return off.x > -10.0 and absf(off.y) < clampf(off.x * 0.8, 45.0, EBB_REACH)
