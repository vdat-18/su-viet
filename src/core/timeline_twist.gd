extends RefCounted
## "Dat vao dong thoi gian" (Timeline-style card game) core. Pure and deterministic: no nodes, no Save, no autoload.
## A shared row of event cards is sorted by year. On a turn the player must place the first card of their hand
## (only the title is shown, the year is hidden) into a gap of the row. The year is then revealed:
##   right gap -> the card joins the row and leaves the hand;
##   wrong gap -> the card goes to the bottom of the deck and the player draws a replacement (hand size stays).
## First player with an empty hand wins. Equal years may sit in any order, so a card fits every gap between
## equal neighbours. The game always ends: after MAX_ROUNDS rounds the smaller hand wins (equal = draw, winner -1).
##   const TT := preload("res://src/core/timeline_twist.gd")
##   var s := TT.new_game(seed, TT.MODE_SOLO, TT.NORMAL)   -> state Dictionary
##   TT.current_card(s), TT.place(s, gap) -> {ok, year, card, gap, player}, TT.bot_gap(s), TT.over(s), TT.winner(s)
## Deck source: src/data/today.json, only events of kind "true" (an exact year the game already shows on the
## "Today" screen) whose title does not contain a number (no year leak). Nothing is invented.

const PATH := "res://src/data/today.json"
const MODE_SOLO := "solo"
const MODE_DUO := "duo"
const EASY := "easy"
const NORMAL := "normal"
const HARD := "hard"
const LEVELS: Array[String] = [EASY, NORMAL, HARD]
const HAND := 5
const MAX_ROUNDS := 120

static var _cards: Array = []
static var _loaded := false


# ---- cards ---------------------------------------------------------------------------------------

## All usable cards: {id, year, title{vi,en}, why{vi,en}}. Sorted by year then id.
static func cards() -> Array:
	if _loaded:
		return _cards
	_loaded = true
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (p is Dictionary):
		return _cards
	var rx := RegEx.new()
	rx.compile("[0-9]{3,4}")
	for e: Variant in (p as Dictionary).get("events", []):
		if not (e is Dictionary):
			continue
		var d := e as Dictionary
		if str(d.get("kind", "")) != "true" or not d.has("y") or not d.has("title") or not d.has("text"):
			continue
		var t: Variant = d["title"]
		if not (t is Dictionary) or rx.search(str(t.get("vi", ""))) != null or rx.search(str(t.get("en", ""))) != null:
			continue
		_cards.append({"id": str(d["id"]), "year": int(d["y"]), "title": _bi(t), "why": _bi(d["text"])})
	_cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["year"]) < int(b["year"]) or (int(a["year"]) == int(b["year"]) and str(a["id"]) < str(b["id"])))
	return _cards


static func _bi(d: Variant) -> Dictionary:
	if d is Dictionary:
		return {"vi": str(d.get("vi", "")), "en": str(d.get("en", d.get("vi", "")))}
	return {"vi": str(d), "en": str(d)}


# ---- private generator ---------------------------------------------------------------------------

static func _next(s: Dictionary) -> int:
	var x: int = int(s["rng"])
	x = x * 6364136223846793005 + 1442695040888963407
	s["rng"] = x
	return (x >> 33) & 0x7fffffff


## Random int in [0, n).
static func _rand(s: Dictionary, n: int) -> int:
	return _next(s) % maxi(n, 1)


static func _shuffle(s: Dictionary, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rand(s, i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# ---- game state ----------------------------------------------------------------------------------

## State: {mode, level, players, hands [[card]], row [card sorted], deck [card], turn (player index), round,
##   seen {id: card} (cards whose year was shown), rng, log [{player, id, gap, ok}], over, winner}.
## pool = list of cards (default cards()). The first card of the shuffled pool starts the row.
static func new_game(seed_v: int, mode: String = MODE_SOLO, level: String = NORMAL, hand: int = HAND, pool: Array = []) -> Dictionary:
	var src: Array = pool if not pool.is_empty() else cards()
	var s := {"mode": mode, "level": level, "players": 2, "hands": [[], []], "row": [], "deck": [], "turn": 0,
		"round": 0, "seen": {}, "rng": seed_v * 2654435761 + 12345, "log": [], "over": false, "winner": -1}
	_next(s)
	var all: Array = src.duplicate()
	_shuffle(s, all)
	hand = maxi(hand, 1)
	if all.size() < 2 * hand + 1:
		hand = maxi((all.size() - 1) / 2, 0)
	if not all.is_empty():
		s["row"].append(all.pop_front())
		s["seen"][str(s["row"][0]["id"])] = s["row"][0]
	for p in 2:
		for i in hand:
			s["hands"][p].append(all.pop_front())
	s["deck"] = all
	if hand == 0:
		_finish(s)
	return s


static func over(s: Dictionary) -> bool:
	return bool(s["over"])


## Winning player index, or -1 for a draw / game not over.
static func winner(s: Dictionary) -> int:
	return int(s["winner"]) if bool(s["over"]) else -1


static func is_bot_turn(s: Dictionary) -> bool:
	return str(s["mode"]) == MODE_SOLO and int(s["turn"]) == 1 and not bool(s["over"])


static func hand_size(s: Dictionary, p: int) -> int:
	return (s["hands"][p] as Array).size()


## The card the player to move must place (year hidden in the UI), or {} when the game is over.
static func current_card(s: Dictionary) -> Dictionary:
	if bool(s["over"]):
		return {}
	var h: Array = s["hands"][int(s["turn"])]
	return h[0] if not h.is_empty() else {}


# ---- placement -----------------------------------------------------------------------------------

## Gap g (0 .. row.size) sits before row[g]; gap row.size is the end. Valid when the year fits between neighbours;
## equal years are allowed on either side.
static func fits(row: Array, year: int, gap: int) -> bool:
	if gap < 0 or gap > row.size():
		return false
	if gap > 0 and int(row[gap - 1]["year"]) > year:
		return false
	if gap < row.size() and int(row[gap]["year"]) < year:
		return false
	return true


## Every valid gap for a year (never empty for a sorted row).
static func valid_gaps(row: Array, year: int) -> Array[int]:
	var out: Array[int] = []
	for g in row.size() + 1:
		if fits(row, year, g):
			out.append(g)
	return out


## Place the current card into a gap. Returns {ok, year, card, gap, player, over}; ok false for a wrong gap,
## and {} when the move is impossible (game over, gap out of range).
static func place(s: Dictionary, gap: int) -> Dictionary:
	var card := current_card(s)
	var row: Array = s["row"]
	if card.is_empty() or gap < 0 or gap > row.size():
		return {}
	var p := int(s["turn"])
	var ok := fits(row, int(card["year"]), gap)
	var hand: Array = s["hands"][p]
	hand.pop_front()
	s["seen"][str(card["id"])] = card
	if ok:
		row.insert(gap, card)
	else:
		var deck: Array = s["deck"]
		deck.append(card)
		hand.append(deck.pop_front())   # replacement (the same card when the deck was empty)
	(s["log"] as Array).append({"player": p, "id": str(card["id"]), "gap": gap, "ok": ok})
	var res := {"ok": ok, "year": int(card["year"]), "card": card, "gap": gap, "player": p, "over": false}
	if hand.is_empty():
		_finish(s, p)
	else:
		s["turn"] = 1 - p
		if p == 1:
			s["round"] = int(s["round"]) + 1
			if int(s["round"]) >= MAX_ROUNDS:
				_finish(s)
	res["over"] = bool(s["over"])
	return res


static func _finish(s: Dictionary, win: int = -2) -> void:
	s["over"] = true
	if win >= 0:
		s["winner"] = win
	else:
		var a := hand_size(s, 0)
		var b := hand_size(s, 1)
		s["winner"] = 0 if a < b else (1 if b < a else -1)


# ---- bot -----------------------------------------------------------------------------------------

## Gap the bot picks for the current card. Never fails: an empty row or deck gives gap 0.
##   easy   : right 55 % of the time, otherwise off by 1-2 slots;
##   normal : right 80 %, otherwise off by 1 slot;
##   hard   : reads the year with a +-2 year error and places it by year distance.
static func bot_gap(s: Dictionary) -> int:
	var card := current_card(s)
	var row: Array = s["row"]
	if card.is_empty():
		return 0
	var year := int(card["year"])
	var n := row.size()
	var lvl := str(s["level"])
	if lvl == HARD:
		var seen_year := year + _rand(s, 5) - 2
		var best := 0
		var bd := 1 << 40
		for g in n + 1:
			var lo: int = int(row[g - 1]["year"]) if g > 0 else -1000000
			var hi: int = int(row[g]["year"]) if g < n else 1000000
			var d := 0 if (seen_year >= lo and seen_year <= hi) else mini(absi(seen_year - lo), absi(seen_year - hi))
			if d < bd:
				bd = d
				best = g
		return best
	var good := valid_gaps(row, year)
	var g0: int = good[_rand(s, good.size())] if not good.is_empty() else 0
	var right_pct := 55 if lvl == EASY else 80
	if _rand(s, 100) < right_pct:
		return g0
	var span := 2 if lvl == EASY else 1
	var shift := 1 + _rand(s, span)
	if _rand(s, 2) == 0:
		shift = -shift
	return clampi(g0 + shift, 0, n)


# ---- summary -------------------------------------------------------------------------------------

## Cards whose year was shown during the game (row + wrong guesses), sorted by year, for the summary list.
static func revealed(s: Dictionary) -> Array:
	var out: Array = (s["seen"] as Dictionary).values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["year"]) < int(b["year"]) or (int(a["year"]) == int(b["year"]) and str(a["id"]) < str(b["id"])))
	return out
