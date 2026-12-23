extends RefCounted
## "Mot ngay cua em o thoi xua" (a day of your own in the past) core. Pure and deterministic: no nodes, no Save
## access, no autoload. The player picks a role, walks through 5 moments of an ordinary day and chooses among 3
## actions each. There is no score: every choice shows what the sources say, with a confidence label.
##   const DIL := preload("res://src/core/day_in_life.gd")
##   DIL.roles(), DIL.find("ly"), DIL.moment("ly", 2), DIL.order(seed, "ly", 2)  -> shuffled [0,1,2]
##   DIL.card("ly_work")  -> the daily_life.json card the choice leans on (read only)
##   DIL.summary("ly", [0, 2, 1, 0, 1]) -> {"true": n, "disputed": n, "recon": n}
## Data: src/data/day_in_life.json (AI draft, reuses the cards of src/data/daily_life.json, see
## docs/research/day_in_life.md). Confidence: true = the action itself is in a verified card, disputed = the
## card is debated or thin, recon = reconstructed (the setting is sourced, this action is imagined).

const PATH := "res://src/data/day_in_life.json"
const CARDS_PATH := "res://src/data/daily_life.json"
const CONFS: Array[String] = ["true", "disputed", "recon"]
const MOMENTS := 5
const CHOICES := 3

static var _cache: Dictionary = {}
static var _cards: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func roles() -> Array:
	return data().get("roles", [])


static func count() -> int:
	return roles().size()


static func ids() -> Array[String]:
	var out: Array[String] = []
	for r in roles():
		out.append(str(r["id"]))
	return out


static func find(id: String) -> Dictionary:
	for r in roles():
		if str(r["id"]) == id:
			return r
	return {}


static func moments(role_id: String) -> Array:
	return find(role_id).get("moments", [])


static func moment(role_id: String, i: int) -> Dictionary:
	var ms := moments(role_id)
	if i < 0 or i >= ms.size():
		return {}
	return ms[i]


static func choice(role_id: String, mi: int, ci: int) -> Dictionary:
	var cs: Array = moment(role_id, mi).get("choices", [])
	if ci < 0 or ci >= cs.size():
		return {}
	return cs[ci]


static func conf_valid(c: String) -> bool:
	return CONFS.has(c)


## The daily_life.json card by id (empty when missing).
static func card(id: String) -> Dictionary:
	if _cards.is_empty():
		var f := FileAccess.open(CARDS_PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				for c in p.get("cards", []):
					_cards[str(c["id"])] = c
	return _cards.get(id, {})


## Deterministic shuffle of the three choices of one moment, so the "fully sourced" one is not always first.
static func order(seed_v: int, role_id: String, mi: int) -> Array:
	var idx: Array = []
	for i in CHOICES:
		idx.append(i)
	var s: int = absi(seed_v * 7919 + role_id.hash() % 100003 + mi * 104729) % 2147483647
	for i in range(CHOICES - 1, 0, -1):
		s = (s * 48271 + 11) % 2147483647
		var j: int = s % (i + 1)
		var t: Variant = idx[i]
		idx[i] = idx[j]
		idx[j] = t
	return idx


## picks = chosen choice index (into the data order) for each moment so far.
static func summary(role_id: String, picks: Array) -> Dictionary:
	var out := {"true": 0, "disputed": 0, "recon": 0}
	for mi in picks.size():
		var c := choice(role_id, mi, int(picks[mi]))
		var k := str(c.get("conf", ""))
		if out.has(k):
			out[k] += 1
	return out
