extends RefCounted
## "Ai la trieu phu Su" (history millionaire quiz) core. Pure and deterministic given the seed: no nodes, no Save.
##   const ML := preload("res://src/core/millionaire_logic.gd")
##   var s := ML.new_game(Data.quiz, false, 1234)     # quiz bank, easy, seed
##   ML.answer(s, pos)  -> "correct" | "won" | "wrong" | "retry"      (pos 0..3 = A..D as shown)
##   ML.walk(s)                                       # stop and keep the current prize
##   ML.fifty(s) / ML.audience(s) / ML.phone(s) / ML.swap(s) / ML.dip(s)   # helplines (each once per game)
## Questions come from the episode quizzes (Data.quiz, read only): 4 choices, `answer` = index, `explain` = {vi, en}.
## The bank has no difficulty field, so difficulty() estimates it (length, numbers/years, how late the episode is).
## Prizes are VIRTUAL "gold" points. Safe marks: question 4 and question 8.
## Save keys (used by the screen): mil_best {"n": int, "e": int}, mil_stars {"n","e": 0-3}, mil_easy (bool), mil_games (int).

const PATH := "res://src/data/millionaire.json"
const N := 12
const LADDER := [100, 200, 300, 500, 1000, 2000, 4000, 8000, 16000, 32000, 64000, 150000]
const SAFE := [4, 8]               ## number of correct answers that become a guaranteed floor
const MAX_Q_LEN := 175
const MAX_C_LEN := 60
const LL := ["fifty", "aud", "phone", "swap"]
const LL_EASY := ["fifty", "aud", "phone", "swap", "dip"]

static var _cache: Dictionary = {}
static var _pool_cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_cache = d
	return _cache


static func characters() -> Array:
	return data().get("friends", [])


static func lifelines(easy: bool) -> Array:
	return LL_EASY if easy else LL


# ---- the question pool -------------------------------------------------------------------------------

static func _norm(t: String) -> String:
	var s := t.to_lower().strip_edges()
	var p := s.find("(")
	if p > 0:
		s = s.substr(0, p).strip_edges()
	return s


## True when the question is fit for this quiz: 4 distinct, non-overlapping, short choices in both languages.
static func usable(q: Dictionary) -> bool:
	var ch: Variant = q.get("choices", [])
	if not (ch is Array) or (ch as Array).size() != 4:
		return false
	var qd: Variant = q.get("q", {})
	if not (qd is Dictionary):
		return false
	var vi := str((qd as Dictionary).get("vi", ""))
	if vi == "" or vi.length() > MAX_Q_LEN or str((qd as Dictionary).get("en", "")) == "":
		return false
	if vi.contains("tiếng Anh") or vi.contains("tiếng Việt") or vi.contains("đáp án"):
		return false   # vocabulary / meta questions are not history
	var ans := int(q.get("answer", -1))
	if ans < 0 or ans > 3:
		return false
	var ex: Variant = q.get("explain", {})
	if not (ex is Dictionary) or str((ex as Dictionary).get("vi", "")) == "" or str((ex as Dictionary).get("en", "")) == "":
		return false
	var seen_vi: Array = []
	var seen_en: Array = []
	for c in ch:
		if not (c is Dictionary):
			return false
		var cv := str(c.get("vi", ""))
		var ce := str(c.get("en", ""))
		if cv == "" or ce == "" or cv.length() > MAX_C_LEN or ce.length() > MAX_C_LEN:
			return false
		var lo := cv.to_lower()
		if lo.begins_with("tất cả") or lo.begins_with("cả ") or lo.begins_with("không có") or lo.contains("đều đúng") or lo.contains(" và b") or lo.contains("cả hai"):
			return false
		seen_vi.append(_norm(cv))
		seen_en.append(_norm(ce))
	for list: Array in [seen_vi, seen_en]:
		for i in 4:
			for j in range(i + 1, 4):
				var a: String = list[i]
				var b: String = list[j]
				if a == b:
					return false
				if a.length() >= 4 and b.length() >= 4 and (a.contains(b) or b.contains(a)):
					return false   # two answers that nearly say the same thing
	return true


## Estimated difficulty (bigger = harder). `ep_rank` 0..1 = how late the episode comes in the game.
static func difficulty(q: Dictionary, ep_rank: float = 0.0) -> float:
	var qv := str((q["q"] as Dictionary).get("vi", ""))
	var d := qv.length() / 30.0
	var tot := 0
	var digits := 0
	var all_num := true
	for c in q["choices"]:
		var cv := str(c.get("vi", ""))
		tot += cv.length()
		var has_digit := false
		for i in cv.length():
			var ch := cv.unicode_at(i)
			if ch >= 48 and ch <= 57:
				digits += 1
				has_digit = true
		if not has_digit:
			all_num = false
	d += tot / 4.0 / 12.0
	if all_num:
		d += 1.2   # "which year" questions
	d += minf(digits, 12) * 0.05
	for w in ["Vì sao", "Tại sao", "Nguyên nhân", "Ý nghĩa", "Điểm chung", "khác"]:
		if qv.contains(w):
			d += 0.4
	d += ep_rank * 0.6
	return d


## All usable questions of the bank, sorted from easiest to hardest. Cached per bank size.
static func pool(quiz: Array) -> Array:
	var key := quiz.size()
	if _pool_cache.has(key):
		return _pool_cache[key]
	var eps: Dictionary = {}
	for q: Dictionary in quiz:
		var e := str(q.get("episode", q.get("topic", "")))
		if not eps.has(e):
			eps[e] = eps.size()
	var out: Array = []
	var seen: Dictionary = {}
	for q: Dictionary in quiz:
		if not usable(q):
			continue
		var id := str(q.get("id", ""))
		if id != "" and seen.has(id):
			continue
		seen[id] = true
		var rank := float(eps[str(q.get("episode", q.get("topic", "")))]) / maxf(1.0, eps.size() - 1.0)
		out.append({"q": q, "d": difficulty(q, rank), "id": id})
	out.sort_custom(func(a, b): return a["d"] < b["d"] if a["d"] != b["d"] else str(a["id"]) < str(b["id"]))
	_pool_cache[key] = out
	return out


static func pool_size(quiz: Array) -> int:
	return pool(quiz).size()


## Tier (0 easy, 1 medium, 2 hard) of the question at index `level` (0-based).
static func tier_of(level: int, easy: bool) -> int:
	if easy:
		return 0 if level < 6 else (1 if level < 10 else 2)
	return 0 if level < 4 else (1 if level < 8 else 2)


# ---- a game ------------------------------------------------------------------------------------------

static func new_game(quiz: Array, easy: bool, seed_v: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7919 + 13
	var pl := pool(quiz)
	var n := pl.size()
	var tiers: Array = []
	for t in 3:
		tiers.append(range(n * t / 3, n * (t + 1) / 3))
	var main: Array = []
	var spare: Array = []
	var taken: Dictionary = {}
	main.resize(N)
	spare.resize(N)
	# pick the main questions per tier, sorted ascending inside the tier so the climb is gentle
	for t in 3:
		var levels: Array = []
		for l in N:
			if tier_of(l, easy) == t:
				levels.append(l)
		var picks: Array = []
		for _i in levels.size():
			picks.append(_draw(tiers[t], taken, rng, n))
		picks.sort_custom(func(a, b): return pl[a]["d"] < pl[b]["d"])
		for i in levels.size():
			main[levels[i]] = pl[picks[i]]["q"]
	for l in N:
		var t := tier_of(l, easy)
		spare[l] = pl[_draw(tiers[t], taken, rng, n)]["q"]
	var s := {
		"seed": seed_v, "easy": easy, "main": main, "spare": spare,
		"level": 0, "correct_n": 0, "over": false, "won": false, "reason": "",
		"used": {}, "swaps": 0, "learned": [], "missed": {}, "wrong_pos": -1, "picked": -1,
		"dip_armed": false, "audience_shown": [], "phone_shown": {},
		"answers": 0, "wrong_taps": 0,
	}
	_present(s)
	return s


static func _draw(cands: Array, taken: Dictionary, rng: RandomNumberGenerator, n: int) -> int:
	var free: Array = []
	for i in cands:
		if not taken.has(i):
			free.append(i)
	if free.is_empty():   # tiny bank: take anything not taken, else repeat
		for i in n:
			if not taken.has(i):
				free.append(i)
	if free.is_empty():
		return rng.randi() % n
	var pick: int = free[rng.randi() % free.size()]
	taken[pick] = true
	return pick


static func _present(s: Dictionary) -> void:
	var l := int(s["level"])
	s["cur"] = s["main"][l]
	_shuffle_choices(s)


static func _shuffle_choices(s: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s["seed"]) * 104729 + int(s["level"]) * 131 + int(s["swaps"]) * 17 + 5
	var perm: Array = [0, 1, 2, 3]
	for i in range(3, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: int = perm[i]
		perm[i] = perm[j]
		perm[j] = tmp
	s["perm"] = perm
	s["removed"] = []
	s["dip_armed"] = false
	s["audience_shown"] = []
	s["phone_shown"] = {}
	s["picked"] = -1


static func question(s: Dictionary) -> Dictionary:
	return s["cur"]


static func correct_pos(s: Dictionary) -> int:
	return (s["perm"] as Array).find(int(s["cur"]["answer"]))


## Choice shown at position `pos` ({vi, en}).
static func choice(s: Dictionary, pos: int) -> Dictionary:
	return s["cur"]["choices"][int((s["perm"] as Array)[pos])]


static func letter(pos: int) -> String:
	return "ABCD".substr(pos, 1)


static func is_removed(s: Dictionary, pos: int) -> bool:
	return (s["removed"] as Array).has(pos)


static func remaining(s: Dictionary) -> Array:
	var out: Array = []
	for p in 4:
		if not is_removed(s, p):
			out.append(p)
	return out


# ---- prizes ------------------------------------------------------------------------------------------

static func prize_of(n_correct: int) -> int:
	return LADDER[n_correct - 1] if n_correct > 0 else 0


static func prize_now(s: Dictionary) -> int:
	return prize_of(int(s["correct_n"]))


static func floor_n(n_correct: int) -> int:
	var f := 0
	for m: int in SAFE:
		if n_correct >= m:
			f = m
	return f


## Number of answers that count at the end: all of them after a walk-away or a win, only the safe floor after a miss.
static func banked_n(s: Dictionary) -> int:
	if str(s["reason"]) == "wrong":
		return floor_n(int(s["correct_n"]))
	return int(s["correct_n"])


static func final_prize(s: Dictionary) -> int:
	return prize_of(banked_n(s))


## Rank 0..4: pupil, licentiate (Tu tai), Cu nhan, Tien si, Trang nguyen.
static func rank_of(n_banked: int) -> int:
	if n_banked >= N:
		return 4
	if n_banked >= 11:
		return 3
	if n_banked >= 8:
		return 2
	if n_banked >= 4:
		return 1
	return 0


static func stars(s: Dictionary) -> int:
	var n := banked_n(s)
	if n >= N:
		return 3
	return 2 if n >= 8 else (1 if n >= 4 else 0)


# ---- answering ---------------------------------------------------------------------------------------

static func answer(s: Dictionary, pos: int) -> String:
	if bool(s["over"]) or pos < 0 or pos > 3 or is_removed(s, pos):
		return "none"
	s["answers"] = int(s["answers"]) + 1
	s["picked"] = pos
	var right := pos == correct_pos(s)
	if right:
		s["correct_n"] = int(s["correct_n"]) + 1
		var l: Array = s["learned"]
		l.append(s["cur"]["explain"])
		if l.size() > 2:
			l.pop_front()
		s["dip_armed"] = false
		if int(s["correct_n"]) >= N:
			s["over"] = true
			s["won"] = true
			s["reason"] = "won"
			return "won"
		return "correct"
	s["wrong_taps"] = int(s["wrong_taps"]) + 1
	if bool(s["dip_armed"]):
		(s["removed"] as Array).append(pos)
		s["dip_armed"] = false
		return "retry"
	s["over"] = true
	s["reason"] = "wrong"
	s["missed"] = s["cur"]
	s["wrong_pos"] = pos
	return "wrong"


## Moves on to the next question after a correct answer.
static func next(s: Dictionary) -> void:
	if bool(s["over"]):
		return
	s["level"] = int(s["level"]) + 1
	_present(s)


static func walk(s: Dictionary) -> void:
	if bool(s["over"]):
		return
	s["over"] = true
	s["reason"] = "walk"


# ---- helplines ---------------------------------------------------------------------------------------

static func available(s: Dictionary, ll: String) -> bool:
	if bool(s["over"]):
		return false
	if not lifelines(bool(s["easy"])).has(ll):
		return false
	if bool((s["used"] as Dictionary).get(ll, false)):
		return false
	if ll == "dip" and bool(s["dip_armed"]):
		return false
	return true


static func _rng_for(s: Dictionary, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = int(s["seed"]) * 15485863 + int(s["level"]) * 211 + int(s["swaps"]) * 29 + salt
	return r


## 50:50: removes two wrong choices. The right one always stays. Returns the removed positions ([] when unavailable).
static func fifty(s: Dictionary) -> Array:
	if not available(s, "fifty"):
		return []
	(s["used"] as Dictionary)["fifty"] = true
	var rng := _rng_for(s, 1)
	var wrong: Array = []
	for p in remaining(s):
		if p != correct_pos(s):
			wrong.append(p)
	var out: Array = []
	while wrong.size() > 1 and out.size() < 2:
		var i := rng.randi() % wrong.size()
		out.append(wrong[i])
		wrong.remove_at(i)
	for p in out:
		(s["removed"] as Array).append(p)
	return out


static func _t(s: Dictionary) -> float:
	var t := float(int(s["level"])) / float(N - 1)
	return t * 0.8 if bool(s["easy"]) else t


## Audience: 4 percentages (sum 100, 0 for removed choices). The right answer usually leads; less so on hard questions.
static func audience(s: Dictionary) -> Array:
	if not available(s, "aud"):
		return []
	(s["used"] as Dictionary)["aud"] = true
	var rng := _rng_for(s, 2)
	var t := _t(s)
	var rem := remaining(s)
	var cp := correct_pos(s)
	var pc := lerpf(74.0, 42.0, t) + rng.randf_range(-7.0, 7.0)
	var w: Array = [0.0, 0.0, 0.0, 0.0]
	var wrongs: Array = []
	for p in rem:
		if p != cp:
			wrongs.append(p)
	var shares: Array = []
	var tot := 0.0
	for _p in wrongs:
		var x := rng.randf_range(0.3, 1.0)
		shares.append(x)
		tot += x
	for i in wrongs.size():
		w[wrongs[i]] = (100.0 - pc) * shares[i] / tot
	w[cp] = pc
	if rem.size() == 1:
		w[cp] = 100.0
	elif t > 0.55 and rng.randf() < 0.15 * t / 0.8 and wrongs.size() > 0:
		var top: int = wrongs[0]
		for p in wrongs:
			if w[p] > w[top]:
				top = p
		var tmp: float = w[cp]
		w[cp] = w[top]
		w[top] = tmp
	var out := _to_percent(w)
	s["audience_shown"] = out
	return out


static func _to_percent(w: Array) -> Array:
	var sum := 0.0
	for x: float in w:
		sum += x
	var out: Array = [0, 0, 0, 0]
	var rest: Array = []
	var used := 0
	for i in 4:
		var raw: float = w[i] * 100.0 / sum if sum > 0.0 else 0.0
		out[i] = int(floor(raw))
		used += out[i]
		rest.append([raw - floor(raw), i])
	rest.sort_custom(func(a, b): return a[0] > b[0])
	var k := 0
	while used < 100 and k < 4:
		if w[rest[k][1]] > 0.0:
			out[rest[k][1]] += 1
			used += 1
		k += 1
		if k == 4 and used < 100:
			k = 0
	return out


## Phone a friend: {"who": friend id, "pick": pos, "sure": bool}. May be wrong, more often on hard questions.
static func phone(s: Dictionary) -> Dictionary:
	if not available(s, "phone"):
		return {}
	(s["used"] as Dictionary)["phone"] = true
	var rng := _rng_for(s, 3)
	var fr := characters()
	var f: Dictionary = fr[rng.randi() % fr.size()] if fr.size() > 0 else {"id": "guide", "acc": 0.0}
	var p := lerpf(0.97, 0.58, _t(s)) + float(f.get("acc", 0.0))
	if bool(s["easy"]):
		p += 0.06
	var cp := correct_pos(s)
	var rem := remaining(s)
	var pick := cp
	var right := rng.randf() < p
	if not right:
		var wr: Array = []
		for x in rem:
			if x != cp:
				wr.append(x)
		if wr.size() > 0:
			pick = wr[rng.randi() % wr.size()]
		else:
			right = true
	var sure := rng.randf() < (0.8 if right else 0.35)
	var out := {"who": str(f.get("id", "guide")), "pick": pick, "sure": sure}
	s["phone_shown"] = out
	return out


## Swap the question for a spare one of the same tier (no penalty). Returns true when swapped.
static func swap(s: Dictionary) -> bool:
	if not available(s, "swap"):
		return false
	(s["used"] as Dictionary)["swap"] = true
	s["swaps"] = int(s["swaps"]) + 1
	s["cur"] = s["spare"][int(s["level"])]
	_shuffle_choices(s)
	return true


## Second try: if the next answer on this question is wrong, it is only crossed out and you pick again.
static func dip(s: Dictionary) -> bool:
	if not available(s, "dip"):
		return false
	(s["used"] as Dictionary)["dip"] = true
	s["dip_armed"] = true
	return true


# ---- bots (tests) ------------------------------------------------------------------------------------

## kind: "oracle" always answers right, "random" picks any open choice, "smart" uses helplines and follows them.
## Returns the finished state.
static func play_bot(quiz: Array, easy: bool, seed_v: int, kind: String) -> Dictionary:
	var s := new_game(quiz, easy, seed_v)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 7
	var guard := 0
	while not bool(s["over"]) and guard < 500:
		guard += 1
		var pos := correct_pos(s)
		if kind == "random":
			var rem := remaining(s)
			pos = rem[rng.randi() % rem.size()]
		elif kind == "smart":
			if available(s, "fifty") and int(s["level"]) >= 6:
				fifty(s)
			elif available(s, "swap") and int(s["level"]) >= 3 and rng.randf() < 0.3:
				swap(s)
			var rem2 := remaining(s)
			pos = rem2[rng.randi() % rem2.size()]
		var r := answer(s, pos)
		if r == "correct":
			next(s)
	return s


## Short result text for sharing (the screen adds the game name).
static func rank_key(s: Dictionary) -> int:
	return rank_of(banked_n(s))
