extends RefCounted
## Difficulty ladder for the battle mode (easy / normal / hard / hero). Pure data, headless-testable.
## Save key "difficulty" holds the id; when it is missing an old save's "assist" flag maps to "easy", else "normal".
## "normal" is EXACTLY the game as it was before the ladder existed (every multiplier 1.0). "easy" is exactly the old
## assist option (enemy speed x0.75, enemy damage x0.6, hero max hp x1.4). Applied in src/game/run.gd (see docs/modules.md).
## Strings: src/data/ui/difficulty.json (prefix dfc_).

const IDS := ["easy", "normal", "hard", "hero"]

## All multipliers are factors on today's value.
##  speed    enemy move speed        damage   enemy contact + shot damage     hp      enemy max hp (incl. boss)
##  count    enemies per wave (the wave's own kinds, rounded, min 1 per kind that appears; boss escorts unchanged)
##  ally     damage dealt by allies  hero     damage dealt by the hero        drop    chance of a history-scroll drop
##  player_hp hero max hp            merit    merit gain at the end of a battle (never below 1.0)
const DEFS := {
	"easy": {"speed": 0.75, "damage": 0.6, "hp": 1.0, "count": 1.0, "ally": 1.0, "hero": 1.0, "drop": 1.0, "player_hp": 1.4, "merit": 1.0},
	"normal": {"speed": 1.0, "damage": 1.0, "hp": 1.0, "count": 1.0, "ally": 1.0, "hero": 1.0, "drop": 1.0, "player_hp": 1.0, "merit": 1.0},
	"hard": {"speed": 1.08, "damage": 1.25, "hp": 1.2, "count": 1.15, "ally": 0.9, "hero": 1.0, "drop": 0.8, "player_hp": 1.0, "merit": 1.1},
	"hero": {"speed": 1.15, "damage": 1.5, "hp": 1.4, "count": 1.3, "ally": 0.8, "hero": 0.95, "drop": 0.6, "player_hp": 1.0, "merit": 1.25},
}


static func clean(id: Variant) -> String:
	var s := str(id)
	return s if IDS.has(s) else "normal"


## The difficulty stored in the save ("assist" of an old save means easy).
static func current() -> String:
	var v: Variant = Save.get_v("difficulty", "")
	if IDS.has(str(v)):
		return str(v)
	return "easy" if bool(Save.get_v("assist", false)) else "normal"


## Store a difficulty. Keeps the old "assist" flag in step so older code and old exports still agree.
static func store(id: String) -> void:
	id = clean(id)
	Save.set_v("difficulty", id)
	Save.set_v("assist", id == "easy")


static func mult(id: String) -> Dictionary:
	return DEFS[clean(id)]


## Enemies of a wave kind: the scaled count, rounded, at least 1 when the wave has any of that kind.
static func scale_count(base: int, factor: float) -> int:
	if base <= 0:
		return 0
	return maxi(1, int(round(float(base) * factor)))


## Merit after the battle: hard / hero add a small bonus, never a reduction.
static func merit_gain(base: int, id: String) -> int:
	return maxi(base, int(round(float(base) * float(mult(id)["merit"]))))


static func is_hard(id: String) -> bool:
	return id == "hard" or id == "hero"


static func text(key: String) -> String:
	return Loc.t(key)  # src/data/ui/*.json is merged into Loc at start
