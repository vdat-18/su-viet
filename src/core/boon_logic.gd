extends RefCounted
## Pure rules of the boon cards (src/data/boons.json): offer, rerolls and effect maths. No autoloads, no nodes.
## src/game/boons.gd applies the effects in battle. A card's id is its effect id.
## Randomness is always the injected RandomNumberGenerator.

const PATH := "res://src/data/boons.json"
const TAGS := ["lua", "song", "trong", "bong"]
const EFFECTS := [
	"lua_finisher", "lua_dash", "lua_spread", "lua_special", "song_knock", "song_crash", "song_crush", "song_ring",
	"trong_combo", "trong_rally", "trong_meter", "trong_cadence", "bong_counter", "bong_refresh", "bong_strike", "bong_ward",
	"duo_lua_song", "duo_lua_trong", "duo_song_trong", "duo_bong_lua",
]
const WEIGHTS := {"common": 100.0, "rare": 35.0, "duo": 80.0}
const SHARED_TAG := 1.8          # a card sharing an owned tag is offered more often
const MIN_BOONS := 2             # of the 3 offered cards, when that many boons are available
# the first card of a battle must show itself by itself: none that waits for a perfect dodge, a crash or a special
const OPENING := ["lua_finisher", "lua_dash", "song_knock", "song_ring", "trong_combo", "trong_cadence"]
const SHOCK_EVERY := 8           # trong_combo: a shockwave every so many hits (the card's text says the same number)
const SHOW_R := 140.0            # the burst that shows a new card, once, in the wave after the pick
const SHOW_REACH := 260.0
const SHOW_DMG := 12.0
const SHOW_STAGGER := 0.3
const TAG_COLORS := {"lua": Color(1.0, 0.45, 0.1), "song": Color(0.3, 0.65, 1.0), "trong": Color(0.95, 0.75, 0.2), "bong": Color(0.55, 0.35, 0.85)}
const BURN_SOURCES := ["lua_finisher", "lua_dash", "lua_special", "duo_bong_lua"]

const BURN_DPS := 10.0           # finisher / spread / special burn
const PATCH_DPS := 12.0
const BURN_TIME := 3.0
const PATCH_TIME := 2.0
const BURN_TICK := 0.5
const PATCH_MAX := 12
const PATCH_R := 40.0
const KNOCKED := 250.0           # knock speed above which an enemy counts as flung


static func load_cards() -> Array:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return (d as Dictionary).get("boons", []) if d is Dictionary else []


static func owned_tags(cards: Array, taken: Array) -> Dictionary:
	var out := {}
	for c in cards:
		if taken.has(c["id"]):
			for t in c["tags"]:
				out[t] = true
	return out


static func available(c: Dictionary, cards: Array, taken: Array) -> bool:
	if taken.has(c["id"]):
		return false
	if str(c.get("rarity", "")) == "duo":
		var have := owned_tags(cards, taken)
		for t in c["tags"]:
			if not have.has(t):
				return false
	for n in c.get("need", []):
		if n == "shock" and not taken.has("trong_combo"):
			return false
		if n == "burn" and BURN_SOURCES.filter(func(id): return taken.has(id)).is_empty():
			return false
	return true


static func weight(c: Dictionary, have: Dictionary) -> float:
	var w: float = WEIGHTS.get(str(c.get("rarity", "common")), 100.0)
	for t in c.get("tags", []):
		if have.has(t):
			return w * SHARED_TAG
	return w


static func _draw_index(list: Array, have: Dictionary, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for c in list:
		total += weight(c, have)
	var x := rng.randf() * total
	for i in list.size():
		x -= weight(list[i], have)
		if x < 0.0:
			return i
	return list.size() - 1


## Up to 3 distinct cards from the fitting stat cards `stats` and the boons; at least MIN_BOONS boons when available.
static func offer(stats: Array, cards: Array, taken: Array, rng: RandomNumberGenerator) -> Array:
	var have := owned_tags(cards, taken)
	var boons := cards.filter(func(c): return available(c, cards, taken))
	var out: Array = []
	while out.size() < MIN_BOONS and not boons.is_empty():
		var i := _draw_index(boons, have, rng)
		out.append(boons[i])
		boons.remove_at(i)
	var rest: Array = boons + stats
	while out.size() < 3 and not rest.is_empty():
		var i := _draw_index(rest, have, rng)
		var c: Dictionary = rest[i]
		rest.remove_at(i)
		if not out.any(func(o): return o["id"] == c["id"]):
			out.append(c)
	for i in range(out.size() - 1, 0, -1):  # the guaranteed boons must not always sit on the left
		var j := rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


## Before wave 1: 3 boons, each with a different tag, out of those that act at once (OPENING).
static func opening_offer(cards: Array, taken: Array, rng: RandomNumberGenerator) -> Array:
	var pool := cards.filter(func(c): return OPENING.has(c["id"]) and available(c, cards, taken))
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var c: Dictionary = pool[_draw_index(pool, {}, rng)]
		out.append(c)
		pool = pool.filter(func(o): return not c["tags"].any(func(t): return o["tags"].has(t)))
	return out


## Colour of the n-th finisher shot: that of an owned card; the first two colours owned take turns.
static func shot_color(cards: Array, taken: Array, n: int, plain: Color) -> Color:
	var tags: Array = []
	for id in taken:
		for c in cards:
			if c["id"] == id and not tags.has(c["tags"][0]):
				tags.append(c["tags"][0])
	return plain if tags.is_empty() else TAG_COLORS[tags[n % mini(tags.size(), 2)]]


static func rerolls(perm_level: int) -> int:
	return 1 + clampi(perm_level, 0, 2)


# ---- effect maths ---------------------------------------------------------------------------------

static func knock_mul(taken: Array) -> float:
	return 1.5 if taken.has("song_knock") else 1.0


static func finisher_every(taken: Array, base: int) -> int:
	return maxi(2, base - 1) if taken.has("trong_cadence") else base


static func meter_mul(taken: Array) -> float:
	return 1.35 if taken.has("trong_meter") else 1.0


static func counter_mul(taken: Array, base: float) -> float:
	return 3.0 if taken.has("bong_counter") else base


static func dash_strike_mul(taken: Array, base: float) -> float:
	return 2.2 if taken.has("bong_strike") else base


static func damage_mul(taken: Array, src: String, held: bool, rallying: bool) -> float:
	var m := 1.0
	if held and taken.has("song_crush"):
		m *= 1.35
	if rallying and src == "ally":
		m *= 1.4
	return m


static func burn_dps(taken: Array, base: float, held_or_flung: bool) -> float:
	var d := base * (2.0 if taken.has("lua_special") else 1.0)
	if held_or_flung and taken.has("duo_lua_song"):
		d *= 3.0
	return d


## Only hero hits start procs: boon damage never does (no recursion), ally hits neither.
static func procs_from(src: String) -> bool:
	return src == "arrow" or src == "melee" or src == "special"
