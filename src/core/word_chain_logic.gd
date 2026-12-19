extends RefCounted
## "Noi chu lich su" (history word chain) core. Pure and deterministic given the seed: no nodes, no Save access.
##   const WC := preload("res://src/core/word_chain_logic.gd")
##   var s := WC.new_game(1, 1234)        # mode 0 easy / 1 normal / 2 hard, seed. The machine opens with a name.
##   WC.player_move(s, idx)               # "" when accepted, else a refusal code ("used", "nomatch", "over", "turn")
##   WC.tick(s)                           # one clock step (the screen calls it 4 times a second from a Timer)
## Data: src/data/word_chain.json (names with a one-line note, AI draft) + the names in people.json and the glossary.
##
## Rules:
##  - Two players (you and the machine) say a name in turn. The FIRST syllable of the new name must be the LAST
##    syllable of the name before it. Tone marks do not count (sac, huyen, hoi, nga, nang) and "d-bar" counts as d,
##    but a, ă, â, e, ê, o, ô, ơ, u, ư stay different letters (they are different vowels).
##  - A name can be used only once. You lose when the time runs out (easy 30 s, normal / hard 15 s) or when
##    no unused name can follow. The machine loses when it has no name to say (easy: it sometimes gives up).
##  - Stars come from how many names YOU chained (see star_steps).
## Save keys (used by the screen): wc_best {"easy|normal|hard": most names chained}, wc_stars {same keys: 0-3},
## wc_mode (0-2).

const PATH := "res://src/data/word_chain.json"
const PEOPLE_PATH := "res://src/data/people.json"
const GLOSSARY_PATH := "res://src/data/glossary.json"
const MODES := ["easy", "normal", "hard"]
const SECONDS := [30, 15, 15]
const TICKS_PER_SEC := 4
const THINK := 3                      ## ticks the machine "thinks" before it answers
const MAX_VALID := [3, 2, 1]          ## most correct names among the answer buttons
const BUTTONS := [4, 6, 6]            ## number of answer buttons
const STAR_STEPS := [[3, 6, 10], [4, 8, 12], [4, 8, 12]]

const TONED := "àáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ"
const TONED_BASE := ["a", "ă", "â", "e", "ê", "i", "o", "ô", "ơ", "u", "ư", "y"]
const TONE_MARKS := [0x0300, 0x0301, 0x0309, 0x0303, 0x0323]

static var _bank: Array = []
static var _by_first: Dictionary = {}     # first-syllable key -> Array of indices
static var _by_loose: Dictionary = {}     # loose full-name key -> index
static var _tone_map: Dictionary = {}
static var _loose_map: Dictionary = {"ă": "a", "â": "a", "ê": "e", "ô": "o", "ơ": "o", "ư": "u"}


# ---- Vietnamese text helpers (pure) -------------------------------------------------------------------

static func _tones() -> Dictionary:
	if _tone_map.is_empty():
		for i in TONED.length():
			_tone_map[TONED[i]] = TONED_BASE[i / 5]
		_tone_map["đ"] = "d"
	return _tone_map


## Lower case, tone marks removed, d-bar -> d. Keeps ă â ê ô ơ ư. Extra spaces collapsed.
static func norm(text: String) -> String:
	var m := _tones()
	var out := ""
	for ch in text.to_lower():
		if ch.unicode_at(0) in TONE_MARKS:
			continue
		out += str(m.get(ch, ch))
	return " ".join(out.split(" ", false))


## norm() and also ă â ê ô ơ ư -> a a e o o u: what a player typing without accents means.
static func loose(text: String) -> String:
	var out := ""
	for ch in norm(text):
		out += str(_loose_map.get(ch, ch))
	return out


static func syllables(name: String) -> PackedStringArray:
	return name.strip_edges().split(" ", false)


static func first_key(name: String) -> String:
	var p := syllables(norm(name))
	return p[0] if p.size() > 0 else ""


static func last_key(name: String) -> String:
	var p := syllables(norm(name))
	return p[p.size() - 1] if p.size() > 0 else ""


## True when `next` may follow `prev` in the chain (syllable rule only).
static func links(prev: String, next: String) -> bool:
	var a := last_key(prev)
	return a != "" and a == first_key(next)


# ---- the name bank ----------------------------------------------------------------------------------------

static func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func _first_sentence(t: String) -> String:
	var i := t.find(". ")
	return t.substr(0, i + 1) if i > 0 else t


static func _add(seen: Dictionary, n: String, vi: String, en: String) -> void:
	n = n.strip_edges()
	var cnt := syllables(n).size()
	if cnt < 2 or cnt > 4:
		return
	var k := norm(n)
	if seen.has(k):
		return
	seen[k] = true
	var ps := syllables(k)
	_bank.append({"n": n, "vi": vi, "en": en, "a": ps[0], "b": ps[ps.size() - 1], "l": loose(n)})


static func bank() -> Array:
	if _bank.is_empty():
		var seen: Dictionary = {}
		var d: Variant = _read(PATH)
		if d is Dictionary:
			for e: Dictionary in (d as Dictionary).get("names", []):
				_add(seen, str(e.get("n", "")), str(e.get("vi", "")), str(e.get("en", "")))
		# names already in the game's own data (read only), with their short notes
		var pd: Variant = _read(PEOPLE_PATH)
		if pd is Dictionary:
			for p: Dictionary in (pd as Dictionary).get("people", []):
				var nm: Variant = p.get("name", {})
				var ev: Variant = p.get("event", {})
				if nm is Dictionary:
					var vi_name := str((nm as Dictionary).get("vi", "")).split("(")[0]
					_add(seen, vi_name, str((ev as Dictionary).get("vi", "")) + "." if ev is Dictionary else "", str((ev as Dictionary).get("en", "")) + "." if ev is Dictionary else "")
		var gd: Variant = _read(GLOSSARY_PATH)
		if gd is Dictionary:
			for t: Dictionary in (gd as Dictionary).get("terms", []):
				var term := str(t.get("vi", ""))
				if term == "":
					continue
				var df: Variant = t.get("def", {})
				var up := term.substr(0, 1).to_upper() + term.substr(1)
				_add(seen, up, _first_sentence(str((df as Dictionary).get("vi", ""))) if df is Dictionary else "", _first_sentence(str((df as Dictionary).get("en", ""))) if df is Dictionary else "")
		_by_first.clear()
		_by_loose.clear()
		for i in _bank.size():
			var b: Dictionary = _bank[i]
			if not _by_first.has(b["a"]):
				_by_first[b["a"]] = []
			(_by_first[b["a"]] as Array).append(i)
			_by_loose[b["l"]] = i
	return _bank


static func size() -> int:
	return bank().size()


static func name_of(i: int) -> String:
	return str(bank()[i]["n"])


static func note(i: int, lang: String) -> String:
	var b: Dictionary = bank()[i]
	return str(b.get(lang, b.get("vi", "")))


static func has_note(i: int) -> bool:
	var b: Dictionary = bank()[i]
	return str(b.get("vi", "")) != "" and str(b.get("en", "")) != ""


## Index of the name the player typed (accents and capitals do not matter), or -1.
static func find(text: String) -> int:
	bank()
	var k := loose(text)
	return int(_by_loose.get(k, -1))


## All names whose first syllable is `key`.
static func starting_with(key: String) -> Array:
	bank()
	return _by_first.get(key, [])


## Names that can follow name i ignoring what was already used.
static func followers(i: int) -> Array:
	var out: Array = []
	for j: int in starting_with(str(bank()[i]["b"])):
		if j != i:
			out.append(j)
	return out


## Share of names that have at least one follower (the rest are "end points").
static func linked_share() -> float:
	var n := size()
	var ok := 0
	for i in n:
		if not followers(i).is_empty():
			ok += 1
	return float(ok) / maxf(1.0, float(n))


# ---- a game -------------------------------------------------------------------------------------------------

static func key(mode: int) -> String:
	return MODES[clampi(mode, 0, 2)]


static func new_game(mode: int, seed_v: int) -> Dictionary:
	bank()
	mode = clampi(mode, 0, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var openers: Array = []
	for i in size():
		if followers(i).size() >= 3:
			openers.append(i)
	var o: int = openers[rng.randi() % openers.size()]
	var s := {
		"mode": mode, "seed": seed_v, "rng": rng, "chain": [o], "who": ["m"], "used": {o: true},
		"turn": "p", "left": SECONDS[mode] * TICKS_PER_SEC, "think": 0, "over": false, "won": false, "why": "",
		"mine": 0, "theirs": 1, "choices": [], "gave_up": false,
	}
	s["choices"] = make_choices(s)
	return s


static func last_index(s: Dictionary) -> int:
	return int((s["chain"] as Array).back())


## Unused names that may follow the last name of the chain.
static func candidates(s: Dictionary) -> Array:
	var out: Array = []
	var used: Dictionary = s["used"]
	for j: int in starting_with(str(bank()[last_index(s)]["b"])):
		if not used.has(j):
			out.append(j)
	return out


## How many unused names could follow name i if it were said now (i itself counts as used).
static func open_after(s: Dictionary, i: int) -> int:
	var n := 0
	var used: Dictionary = s["used"]
	for j: int in starting_with(str(bank()[i]["b"])):
		if j != i and not used.has(j):
			n += 1
	return n


## The answer buttons for the player's turn: 4-6 names, at least one of them correct (when any name can follow).
static func make_choices(s: Dictionary) -> Array:
	var rng: RandomNumberGenerator = s["rng"]
	var mode := int(s["mode"])
	var cands := candidates(s)
	if cands.is_empty():
		return []
	var picks: Array = []
	var want := mini(cands.size(), 1 + rng.randi() % int(MAX_VALID[mode]))
	var pool := cands.duplicate()
	for _k in want:
		var at := rng.randi() % pool.size()
		picks.append(pool[at])
		pool.remove_at(at)
	var need_key := str(bank()[last_index(s)]["b"])
	var used: Dictionary = s["used"]
	var guard := 0
	while picks.size() < int(BUTTONS[mode]) and guard < 400:
		guard += 1
		var j := rng.randi() % size()
		if used.has(j) or picks.has(j) or str(bank()[j]["a"]) == need_key:
			continue
		picks.append(j)
	# shuffle (Fisher-Yates with our rng)
	for i in range(picks.size() - 1, 0, -1):
		var r := rng.randi() % (i + 1)
		var tmp: Variant = picks[i]
		picks[i] = picks[r]
		picks[r] = tmp
	return picks


static func _finish(s: Dictionary, won: bool, why: String) -> void:
	s["over"] = true
	s["won"] = won
	s["why"] = why
	s["choices"] = []


## The player says name i. Returns "" when it was accepted.
static func player_move(s: Dictionary, i: int) -> String:
	if bool(s["over"]):
		return "over"
	if str(s["turn"]) != "p":
		return "turn"
	if i < 0 or i >= size():
		return "unknown"
	if (s["used"] as Dictionary).has(i):
		return "used"
	if str(bank()[i]["a"]) != str(bank()[last_index(s)]["b"]):
		return "nomatch"
	(s["chain"] as Array).append(i)
	(s["who"] as Array).append("p")
	(s["used"] as Dictionary)[i] = true
	s["mine"] = int(s["mine"]) + 1
	s["turn"] = "m"
	s["think"] = THINK
	s["choices"] = []
	if candidates(s).is_empty():
		_finish(s, true, "machine_stuck")
	return ""


## The machine answers (called by tick() after its thinking time).
static func machine_move(s: Dictionary) -> void:
	if bool(s["over"]) or str(s["turn"]) != "m":
		return
	var rng: RandomNumberGenerator = s["rng"]
	var mode := int(s["mode"])
	var cands := candidates(s)
	if cands.is_empty():
		_finish(s, true, "machine_stuck")
		return
	if mode == 0 and int(s["mine"]) >= 2 and rng.randf() < minf(0.12 + 0.05 * (int(s["mine"]) - 2), 0.45):
		s["gave_up"] = true
		_finish(s, true, "machine_gaveup")
		return
	# names that leave the player at least one answer
	var safe: Array = []
	var killers: Array = []
	for c: int in cands:
		if open_after(s, c) >= 1:
			safe.append(c)
		else:
			killers.append(c)
	var pick: int
	if mode == 1:
		pick = cands[rng.randi() % cands.size()]            # normal: any name that links
	elif mode == 2:
		if not killers.is_empty():
			pick = killers[rng.randi() % killers.size()]    # hard: a name nobody can follow when it has one
		else:
			var tough := safe.duplicate()
			tough.sort_custom(func(x: int, y: int) -> bool: return open_after(s, x) < open_after(s, y))
			pick = tough[rng.randi() % maxi(1, int(ceil(tough.size() / 3.0)))]   # else one of the hardest third
	else:
		# easy: never a killer when it can help it, and a name with plenty of followers
		var pool: Array = safe if not safe.is_empty() else cands
		var roomy := pool.duplicate()
		roomy.sort_custom(func(x: int, y: int) -> bool:
			var ox := open_after(s, x)
			var oy := open_after(s, y)
			return ox > oy if ox != oy else x < y)
		pick = roomy[rng.randi() % maxi(1, int(ceil(roomy.size() / 2.0)))]
	(s["chain"] as Array).append(pick)
	(s["who"] as Array).append("m")
	(s["used"] as Dictionary)[pick] = true
	s["theirs"] = int(s["theirs"]) + 1
	s["turn"] = "p"
	s["left"] = int(SECONDS[mode]) * TICKS_PER_SEC
	s["choices"] = make_choices(s)
	if candidates(s).is_empty():
		_finish(s, false, "player_stuck")


## One clock step. Returns "" normally, "machine" when the machine just answered, "time" when the player ran out of time.
static func tick(s: Dictionary) -> String:
	if bool(s["over"]):
		return ""
	if str(s["turn"]) == "p":
		s["left"] = int(s["left"]) - 1
		if int(s["left"]) <= 0:
			s["left"] = 0
			_finish(s, false, "time")
			return "time"
		return ""
	s["think"] = int(s["think"]) - 1
	if int(s["think"]) <= 0:
		machine_move(s)
		return "machine"
	return ""


static func seconds_left(s: Dictionary) -> int:
	return int(ceil(float(s["left"]) / TICKS_PER_SEC))


static func stars(s: Dictionary) -> int:
	var steps: Array = STAR_STEPS[int(s["mode"])]
	var n := int(s["mine"])
	var st := 0
	for t: int in steps:
		if n >= t:
			st += 1
	return st


## Two names from this game that have a note (the "You just learned" lines), the player's names first.
static func learned(s: Dictionary, count: int = 2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s["seed"]) + 7
	var mine: Array = []
	var other: Array = []
	var chain: Array = s["chain"]
	var who: Array = s["who"]
	for k in chain.size():
		var i: int = chain[k]
		if has_note(i):
			(mine if who[k] == "p" else other).append(i)
	var out: Array = []
	for group: Array in [mine, other]:
		while out.size() < count and not group.is_empty():
			var at := rng.randi() % group.size()
			out.append(group[at])
			group.remove_at(at)
	var guard := 0
	while out.size() < count and guard < 200:
		guard += 1
		var j := rng.randi() % size()
		if has_note(j) and not out.has(j):
			out.append(j)
	return out


# ---- bots (tests and demos) --------------------------------------------------------------------------------

## Plays a whole game. style: "random" (any correct name), "smart" (prefers a name nobody can follow),
## "buttons" (a random correct button), "idle" (never answers: loses on time). Returns the finished state.
static func play_bot(mode: int, seed_v: int, style: String) -> Dictionary:
	var s := new_game(mode, seed_v)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 5
	var guard := 0
	while not bool(s["over"]) and guard < 20000:
		guard += 1
		if str(s["turn"]) == "p" and style != "idle":
			var cands := candidates(s)
			var pick := -1
			match style:
				"smart":
					for c: int in cands:
						if open_after(s, c) == 0:
							pick = c
							break
					if pick < 0:
						pick = cands[rng.randi() % cands.size()]
				"buttons":
					var valid: Array = []
					for c: int in (s["choices"] as Array):
						if cands.has(c):
							valid.append(c)
					pick = valid[rng.randi() % valid.size()] if not valid.is_empty() else -1
				_:
					pick = cands[rng.randi() % cands.size()]
			if pick < 0 or player_move(s, pick) != "":
				break
		else:
			tick(s)
	s["guard"] = guard
	return s
