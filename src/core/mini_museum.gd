extends RefCounted
## "Bao tang cua em" (my little museum) core. Pure and deterministic: no nodes, no Save, no autoload.
## The pupil picks PICK exhibits (episode illustrations: each one is an event, person or place of an
## episode) out of a seeded shortlist, then places each in one of ROOM_COUNT era rooms. A placement is
## right when the exhibit's episode belongs to that room. Nothing is typed: the title is picked from a list.
##   const MM := preload("res://src/core/mini_museum.gd")
##   MM.room_of("ep11_bachdang938") -> 0..2        MM.candidates(seed, all_ids, unlocked_ids) -> [ids]
##   MM.new_museum(theme, items) -> state          MM.place(state, id, room) -> {"ok", "state"}
##   MM.complete(state), MM.stars(state), MM.sanitize(raw, known_ids), MM.room_items(state, room)
## Rooms follow the episode order in src/data/episodes/index.json (no facts of their own):
##   room 0: ep00 .. ep08  (founding, Northern rule, first self-rule, to 905)
##   room 1: ep10 .. ep19c (self-rule restored 931 through Ly, Tran, Ho, Le, Trinh-Nguyen, southward expansion)
##   room 2: ep20 and later (Tay Son, Nguyen, French rule, 1945 to Doi Moi)

const ROOM_COUNT := 3
const PICK := 6
const SHORTLIST_PER_ROOM := 4
const THEMES: Array[String] = ["heroes", "water", "land", "everyday", "journey"]
## First episode-id prefix of room 1 and room 2 (ids compare as strings, "ep04b" < "ep10" < "ep19c" < "ep20").
const ROOM1_FROM := "ep10"
const ROOM2_FROM := "ep20"
## Episodes whose span runs across a room boundary (Champa 192-1471, Phu Nam c. 1st-7th c.) have no single
## right room, so they are never offered as exhibits.
const SPANNING_EPISODES: Array[String] = ["ep04b", "ep04c"]
const MISTAKES_3STAR := 0
const MISTAKES_2STAR := 2


static func room_of(ep_id: String) -> int:
	var p := ep_id.substr(0, 4)
	if p >= ROOM2_FROM:
		return 2
	if p >= ROOM1_FROM:
		return 1
	return 0


static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


static func shuffled(arr: Array, seed: int) -> Array:
	var a: Array = arr.duplicate()
	var s := (absi(seed) * 2654435761 + 977) & 0x7fffffff
	for i in range(a.size() - 1, 0, -1):
		s = _next(s)
		var j := (s >> 8) % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## Shortlist of SHORTLIST_PER_ROOM exhibits per room (unlocked episodes first, then the others), the whole
## list shuffled by the seed. Always at least PICK ids when the data has enough episodes in each room.
static func candidates(seed: int, all_ids: Array, unlocked: Array) -> Array:
	var out: Array = []
	for r in ROOM_COUNT:
		var open_: Array = []
		var shut: Array = []
		for id in all_ids:
			if room_of(str(id)) != r or SPANNING_EPISODES.has(str(id).substr(0, 5)):
				continue
			if unlocked.has(id):
				open_.append(id)
			else:
				shut.append(id)
		var pool: Array = shuffled(open_, seed + r * 17) + shuffled(shut, seed + r * 29 + 3)
		for i in mini(SHORTLIST_PER_ROOM, pool.size()):
			out.append(pool[i])
	return shuffled(out, seed * 7 + 11)


static func new_museum(theme: String, items: Array) -> Dictionary:
	return {"theme": theme, "items": items.duplicate(), "rooms": {}, "mistakes": 0}


static func place(m: Dictionary, id: String, room: int) -> Dictionary:
	var st: Dictionary = m.duplicate(true)
	if not (st["items"] as Array).has(id) or (st["rooms"] as Dictionary).has(id) or room < 0 or room >= ROOM_COUNT:
		return {"ok": false, "state": st, "ignored": true}
	if room_of(id) == room:
		st["rooms"][id] = room
		return {"ok": true, "state": st}
	st["mistakes"] = int(st["mistakes"]) + 1
	return {"ok": false, "state": st}


static func complete(m: Dictionary) -> bool:
	return (m.get("items", []) as Array).size() == PICK and (m.get("rooms", {}) as Dictionary).size() == PICK


## Next exhibit still to place ("" when none).
static func next_unplaced(m: Dictionary) -> String:
	for id in m.get("items", []):
		if not (m.get("rooms", {}) as Dictionary).has(id):
			return str(id)
	return ""


static func room_items(m: Dictionary, room: int) -> Array:
	var out: Array = []
	for id in m.get("items", []):
		if int((m.get("rooms", {}) as Dictionary).get(id, -1)) == room:
			out.append(str(id))
	return out


static func stars(m: Dictionary) -> int:
	var x := int(m.get("mistakes", 0))
	if x <= MISTAKES_3STAR:
		return 3
	if x <= MISTAKES_2STAR:
		return 2
	return 1


## A museum read back from the save: a valid complete state or {} (unknown ids, wrong rooms, wrong count).
static func sanitize(raw: Variant, known_ids: Array) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var items: Variant = raw.get("items", [])
	var rooms: Variant = raw.get("rooms", {})
	if not (items is Array) or not (rooms is Dictionary) or (items as Array).size() != PICK:
		return {}
	var theme := str(raw.get("theme", ""))
	if not THEMES.has(theme):
		return {}
	var clean_items: Array = []
	var clean_rooms := {}
	for id in items:
		var s := str(id)
		if not known_ids.has(s) or clean_items.has(s) or not (rooms as Dictionary).has(s):
			return {}
		if room_of(s) != int((rooms as Dictionary)[s]):
			return {}
		clean_items.append(s)
		clean_rooms[s] = room_of(s)
	return {"theme": theme, "items": clean_items, "rooms": clean_rooms, "mistakes": maxi(0, int(raw.get("mistakes", 0)))}
