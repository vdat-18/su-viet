extends RefCounted
## "Doan chu Su Viet" (word guess) core. Pure and deterministic: no nodes, no Save access.
##   const WG := preload("res://src/core/word_guess_logic.gd")
##   var s := WG.new_game(WG.daily_index(WG.days_from_civil(2026, 12, 19)), false)
##   WG.type_letter(s, "a"); WG.submit(s)     # "" on success, else "short" / "done"
##   WG.score_guess("sassy", "glass")         # [0, 1, 2, 2, 0] (0 absent, 1 present, 2 correct; Wordle rules for repeats)
## Data: src/data/word_guess.json (AI draft, needs a teacher's review): answers are a-z with no accents, 4-7 letters.
## Save keys (used by the screen): wg_streak (int), wg_last_day (int), wg_stats (Dictionary), wg_daily (today's result), wg_easy (bool).

const PATH := "res://src/data/word_guess.json"
const MAX_GUESSES := 6
const EASY_GUESSES := 7
const HINT1_AFTER := 2
const HINT2_AFTER := 4
const ABSENT := 0
const PRESENT := 1
const CORRECT := 2

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func words() -> Array:
	return data().get("words", [])


static func word_count() -> int:
	return words().size()


static func entry(i: int) -> Dictionary:
	var w := words()
	if w.is_empty():
		return {}
	return w[posmod(i, w.size())]


## Indexes usable in easy mode (4-5 letters).
static func easy_indexes() -> Array:
	var r: Array = []
	var w := words()
	for i in w.size():
		if str(w[i]["w"]).length() <= 5:
			r.append(i)
	return r


# ---- grading ------------------------------------------------------------------------------------

## Per-letter result of `guess` against `answer` (same length). Repeated letters follow the Wordle rule:
## greens are taken first, then each remaining answer letter can mark only one yellow.
static func score_guess(guess: String, answer: String) -> Array:
	var n := guess.length()
	var res: Array = []
	res.resize(n)
	res.fill(ABSENT)
	if n != answer.length():
		return res
	var left: Dictionary = {}
	for i in n:
		if guess[i] == answer[i]:
			res[i] = CORRECT
		else:
			left[answer[i]] = int(left.get(answer[i], 0)) + 1
	for i in n:
		if int(res[i]) == CORRECT:
			continue
		var c := guess[i]
		if int(left.get(c, 0)) > 0:
			res[i] = PRESENT
			left[c] = int(left[c]) - 1
	return res


## Best known result for every letter after the guesses so far: {"a": 2, ...}.
static func letter_states(guesses: Array, results: Array) -> Dictionary:
	var d: Dictionary = {}
	for gi in guesses.size():
		var g: String = guesses[gi]
		var r: Array = results[gi]
		for i in g.length():
			d[g[i]] = maxi(int(d.get(g[i], -1)), int(r[i]))
	return d


static func is_letters(w: String) -> bool:
	if w == "":
		return false
	for i in w.length():
		var c := w.unicode_at(i)
		if c < 97 or c > 122:
			return false
	return true


# ---- the daily word -----------------------------------------------------------------------------

## Days since 1970-01-01 for a calendar date (proleptic Gregorian).
@warning_ignore("integer_division")
static func days_from_civil(y: int, m: int, d: int) -> int:
	var yy := y - (1 if m <= 2 else 0)
	var era := (yy if yy >= 0 else yy - 399) / 400
	var yoe := yy - era * 400
	var mp := (m + 9) % 12
	var doy := (153 * mp + 2) / 5 + d - 1
	var doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468


static func today_days() -> int:
	var t := Time.get_date_dict_from_system()   # local date
	return days_from_civil(int(t["year"]), int(t["month"]), int(t["day"]))


## A step coprime to n, so day -> index visits every word once before repeating.
@warning_ignore("integer_division")
static func _step(n: int) -> int:
	var st := maxi(1, n / 3 + 1)
	while _gcd(st, n) != 1:
		st += 1
	return st


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := a % b
		a = b
		b = t
	return a


## The word for a day (same for everyone). Pure function of the day number.
static func daily_index(day: int) -> int:
	var n := word_count()
	if n == 0:
		return 0
	return posmod(day * _step(n), n)


# ---- one game -----------------------------------------------------------------------------------

## mode "daily" | "free" | "easy" (easy: 4-5 letters, 7 guesses, first letter shown). `idx` picks the word.
static func new_game(idx: int, easy: bool, mode: String = "free") -> Dictionary:
	var n := word_count()
	if easy:
		var pool := easy_indexes()
		if not pool.is_empty() and not pool.has(posmod(idx, maxi(n, 1))):
			idx = int(pool[posmod(idx, pool.size())])
	var e := entry(idx)
	var ans := str(e.get("w", ""))
	var s := {"idx": posmod(idx, maxi(n, 1)), "answer": ans, "easy": easy, "mode": mode,
		"max": EASY_GUESSES if easy else MAX_GUESSES, "guesses": [], "results": [], "cur": "",
		"status": "play", "locked": 1 if easy else 0}
	if easy and ans != "":
		s["cur"] = ans.substr(0, 1)
	return s


static func word_len(s: Dictionary) -> int:
	return str(s["answer"]).length()


static func type_letter(s: Dictionary, ch: String) -> bool:
	if str(s["status"]) != "play" or ch.length() != 1 or not is_letters(ch.to_lower()):
		return false
	if str(s["cur"]).length() >= word_len(s):
		return false
	s["cur"] = str(s["cur"]) + ch.to_lower()
	return true


static func backspace(s: Dictionary) -> bool:
	var c := str(s["cur"])
	if str(s["status"]) != "play" or c.length() <= int(s["locked"]):
		return false
	s["cur"] = c.substr(0, c.length() - 1)
	return true


## Hands in the current row. Returns "" or "done" / "short".
static func submit(s: Dictionary) -> String:
	if str(s["status"]) != "play":
		return "done"
	var c := str(s["cur"])
	if c.length() != word_len(s):
		return "short"
	var r := score_guess(c, str(s["answer"]))
	(s["guesses"] as Array).append(c)
	(s["results"] as Array).append(r)
	s["cur"] = str(s["answer"]).substr(0, 1) if bool(s["easy"]) else ""
	if c == str(s["answer"]):
		s["status"] = "won"
	elif (s["guesses"] as Array).size() >= int(s["max"]):
		s["status"] = "lost"
	if str(s["status"]) != "play":
		s["cur"] = ""
	return ""


static func hint_level(s: Dictionary) -> int:
	var n := (s["guesses"] as Array).size()
	if str(s["status"]) != "play":
		return 2
	return 2 if n >= HINT2_AFTER else (1 if n >= HINT1_AFTER else 0)


## Guesses left to wait until the next hint opens (0 = all open).
static func hint_wait(s: Dictionary) -> int:
	var n := (s["guesses"] as Array).size()
	if n < HINT1_AFTER:
		return HINT1_AFTER - n
	if n < HINT2_AFTER:
		return HINT2_AFTER - n
	return 0


## Share text: a grid of squares that never shows the answer. Square shapes differ in text: G Y B in the legend line.
static func share_text(s: Dictionary, title: String, label: String) -> String:
	var rows := PackedStringArray()
	for r: Array in s["results"]:
		var line := ""
		for v in r:
			line += "🟩" if int(v) == CORRECT else ("🟨" if int(v) == PRESENT else "⬛")
		rows.append(line)
	var score := str((s["guesses"] as Array).size()) if str(s["status"]) == "won" else "X"
	return "%s %s %s/%d\n%s" % [title, label, score, int(s["max"]), "\n".join(rows)]


# ---- streak with a weekly rest card ---------------------------------------------------------------

static func week_of(day: int) -> int:
	return int(floor(float(day) / 7.0))


static func new_stats() -> Dictionary:
	return {"played": 0, "won": 0, "best": 0, "dist": {}, "card_week": -1}


## A rest card covers ONE missed day if none was used in the week of the missed day.
static func card_free(stats: Dictionary, missed_day: int) -> bool:
	return int(stats.get("card_week", -1)) != week_of(missed_day)


## The streak shown today: still alive after a gap of at most one day, or two days when a card can cover it.
static func live_streak(streak: int, last_day: int, today: int, stats: Dictionary) -> int:
	if streak <= 0 or last_day < 0:
		return 0
	var gap := today - last_day
	if gap <= 1:
		return streak
	if gap == 2 and card_free(stats, last_day + 1):
		return streak
	return 0


## Records the end of the daily game. Returns {"streak", "last_day", "stats", "used_card"}. Pure.
static func finish_daily(streak: int, last_day: int, today: int, stats: Dictionary, won: bool, tries: int) -> Dictionary:
	var st: Dictionary = stats.duplicate(true)
	if not st.has("dist"):
		st["dist"] = {}
	var used := false
	var ns := 1
	if last_day == today:
		return {"streak": streak, "last_day": last_day, "stats": st, "used_card": false}
	if streak > 0 and last_day >= 0:
		var gap := today - last_day
		if gap == 1:
			ns = streak + 1
		elif gap == 2 and card_free(st, last_day + 1):
			ns = streak + 1
			st["card_week"] = week_of(last_day + 1)
			used = true
	st["played"] = int(st.get("played", 0)) + 1
	if won:
		st["won"] = int(st.get("won", 0)) + 1
		var dist: Dictionary = st["dist"]
		dist[str(tries)] = int(dist.get(str(tries), 0)) + 1
	st["best"] = maxi(int(st.get("best", 0)), ns)
	return {"streak": ns, "last_day": today, "stats": st, "used_card": used}


# ---- bot ----------------------------------------------------------------------------------------

## Words of the bank (same length) still consistent with every result so far.
static func candidates(s: Dictionary) -> Array:
	var out: Array = []
	var n := word_len(s)
	for e: Dictionary in words():
		var w := str(e["w"])
		if w.length() != n:
			continue
		var ok := true
		if bool(s["easy"]) and w[0] != str(s["answer"])[0]:
			ok = false
		var gs: Array = s["guesses"]
		for gi in gs.size():
			if ok and score_guess(str(gs[gi]), w) != (s["results"] as Array)[gi]:
				ok = false
		if ok:
			out.append(w)
	return out


## The bot plays one guess (a consistent candidate, chosen with rng). With `lazy` it sometimes guesses nonsense.
static func bot_guess(s: Dictionary, rng: RandomNumberGenerator, lazy: float = 0.0) -> String:
	var c := candidates(s)
	if c.is_empty() or rng.randf() < lazy:
		var n := word_len(s)
		var g := str(s["cur"])
		while g.length() < n:
			g += char(97 + rng.randi_range(0, 25))
		return g
	return str(c[rng.randi_range(0, c.size() - 1)])


## Types and submits the bot's guess. Returns the submit result.
static func bot_step(s: Dictionary, rng: RandomNumberGenerator, lazy: float = 0.0) -> String:
	var g := bot_guess(s, rng, lazy)
	while backspace(s):
		pass
	for i in g.length():
		if i >= int(s["locked"]):
			type_letter(s, g[i])
	return submit(s)


## Facts for the "You just learned" panel: [{vi, en}].
static func learned(s: Dictionary) -> Dictionary:
	return entry(int(s["idx"])).get("learn", {})
