extends RefCounted
## "Ca nha cung doan" (family quiz) core: a pass-and-play quiz for two players (a child and an adult, or two
## kids). Pure and deterministic: no nodes, no Save access, no autoload. Questions are passed in (the screen
## gives it Data.quiz), a seed always gives the same round.
##   const FQ := preload("res://src/core/family_quiz.gd")
##   FQ.make_round(questions, seed, 10) -> [{"q": question, "order": [choice indexes as shown], "player": 0|1}]
##   FQ.hint_for(q, "vi")               -> one-line hint for the adult, answer blanked out
##   FQ.points(ok, hint_used)           -> 2 / 1 / 0
##   FQ.summary(results, n_players)     -> team score, per-player correct counts, misses
## Difficulty: the question bank has NO difficulty tags (docs/research/family_quiz.md), so players simply
## alternate. If every question of a pool had an int "difficulty", the adult (player 1) would get the harder ones.

const LEN := 10
const POINTS_OK := 2
const POINTS_HINT := 1
const HINT_MAX := 150
const BLANK := "___"
const WORD_MIN := 4  # answer words of at least this many letters are blanked and checked on their own
const GENERIC_HINT := {"vi": "Hãy nhớ lại bài học của tập này.", "en": "Think back to what you learned in this episode."}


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


## A question that can be played: id, text and explanation in both languages, 3+ choices, valid answer index.
static func playable(q: Dictionary) -> bool:
	if str(q.get("id", "")) == "":
		return false
	var ch: Variant = q.get("choices", [])
	if not (ch is Array) or (ch as Array).size() < 3:
		return false
	var a: int = int(q.get("answer", -1))
	if a < 0 or a >= (ch as Array).size():
		return false
	for k in ["q", "explain"]:
		var d: Variant = q.get(k, null)
		if not (d is Dictionary) or str(d.get("vi", "")) == "" or str(d.get("en", "")) == "":
			return false
	for c in ch:
		if not (c is Dictionary) or str(c.get("vi", "")) == "":
			return false
	return true


static func has_difficulty(questions: Array) -> bool:
	if questions.is_empty():
		return false
	for q in questions:
		if not (q is Dictionary) or not (q as Dictionary).has("difficulty"):
			return false
	return true


## Seeded pick of n playable questions, spread over topics (one per topic before any topic repeats).
static func pick_questions(questions: Array, seed: int, n: int = LEN) -> Array:
	var by_topic: Dictionary = {}
	var topics: Array = []
	for q in questions:
		if not playable(q):
			continue
		var t := str(q.get("topic", q.get("episode", "")))
		if not by_topic.has(t):
			by_topic[t] = []
			topics.append(t)
		(by_topic[t] as Array).append(q)
	topics = shuffled(topics, seed)
	for i in topics.size():
		by_topic[topics[i]] = shuffled(by_topic[topics[i]], seed * 7 + i + 1)
	var out: Array = []
	var round_i := 0
	while out.size() < n:
		var added := false
		for t in topics:
			var l: Array = by_topic[t]
			if round_i < l.size() and out.size() < n:
				out.append(l[round_i])
				added = true
		if not added:
			break
		round_i += 1
	return out


## Round of up to n turns. Player i % 2 answers turn i. With difficulty tags the harder half goes to player 1.
static func make_round(questions: Array, seed: int, n: int = LEN) -> Array:
	var picked := pick_questions(questions, seed, n)
	if has_difficulty(picked):
		var sorted_q := picked.duplicate()
		sorted_q.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["difficulty"]) < int(b["difficulty"]))
		var easy: Array = sorted_q.slice(0, sorted_q.size() / 2 + sorted_q.size() % 2)
		var hard: Array = sorted_q.slice(easy.size())
		picked = []
		for i in easy.size():
			picked.append(easy[i])
			if i < hard.size():
				picked.append(hard[i])
	var out: Array = []
	for i in picked.size():
		var q: Dictionary = picked[i]
		var ord: Array = []
		for k in (q["choices"] as Array).size():
			ord.append(k)
		ord = shuffled(ord, seed * 13 + i * 5 + 3)
		out.append({"q": q, "order": ord, "player": player_of(i)})
	return out


static func player_of(turn: int) -> int:
	return turn % 2


## Index in the shown order of the right answer.
static func right_slot(turn: Dictionary) -> int:
	return (turn["order"] as Array).find(int(turn["q"]["answer"]))


static func _clean(s: String) -> String:
	return s.replace("[i]", "").replace("[/i]", "").strip_edges()


## Words of an answer worth hiding on their own (>= WORD_MIN chars, punctuation stripped, lower case).
static func _answer_words(ans: String) -> Array:
	var out: Array = []
	for w in ans.split(" ", false):
		var t := (w as String).strip_edges().trim_prefix("(").trim_suffix(")").trim_suffix(",").trim_suffix(".").to_lower()
		if t.length() >= WORD_MIN and not t.is_valid_int() and not out.has(t):
			out.append(t)
	return out


static func _num_rx(n: String) -> RegEx:
	var rx := RegEx.new()
	rx.compile("(?<![0-9])" + n + "(?![0-9])")
	return rx


## Blank the answer case-insensitively: the whole answer, then each longer word of it. A short number is only
## replaced as a whole number (the answer "5" must not eat the 5 of "15").
static func _blank_answer(s: String, ans: String) -> String:
	if ans.length() < 2 and not ans.is_valid_int():
		return s
	if ans.is_valid_int():
		return _num_rx(ans).sub(s, BLANK, true)
	s = s.replacen(ans, BLANK)
	for w in _answer_words(ans):
		s = s.replacen(w, BLANK)
	return s


static func _leaks(s: String, ans: String) -> bool:
	var low := s.to_lower()
	if ans.is_valid_int():
		return _num_rx(ans).search(low) != null
	if ans.length() >= 2 and low.contains(ans.to_lower()):
		return true
	for w in _answer_words(ans):
		if low.contains(w):
			return true
	return false


## One-line hint for the adult: the first sentence of the explanation, the right answer blanked out.
## The adult may turn it into a nudge. Cut at HINT_MAX characters on a word boundary.
static func hint_for(q: Dictionary, lang: String = "vi") -> String:
	var d: Dictionary = q.get("explain", {})
	var s := _clean(str(d.get(lang, d.get("vi", ""))))
	var cut := -1
	for i in s.length():
		var ch := s[i]
		if (ch == "." or ch == "!" or ch == "?") and (i + 1 >= s.length() or s[i + 1] == " "):
			cut = i
			break
	if cut >= 0:
		s = s.substr(0, cut + 1)
	var cd: Dictionary = (q.get("choices", []) as Array)[int(q.get("answer", 0))]
	var ans := _clean(str(cd.get(lang, cd.get("vi", ""))))
	s = _blank_answer(s, ans)
	if _leaks(s, ans):
		s = str(GENERIC_HINT.get(lang, GENERIC_HINT["vi"]))
	if s.length() > HINT_MAX:
		var t := s.substr(0, HINT_MAX)
		var sp := t.rfind(" ")
		s = (t.substr(0, sp) if sp > 40 else t) + "..."
	return s


static func points(ok: bool, hint_used: bool) -> int:
	if not ok:
		return 0
	return POINTS_HINT if hint_used else POINTS_OK


static func max_points(turns: int) -> int:
	return turns * POINTS_OK


## results: [{"qid", "player", "picked" (shown slot or -1), "ok", "hint"}]
static func summary(results: Array, n_players: int = 2) -> Dictionary:
	var correct: Array = []
	var asked: Array = []
	for p in n_players:
		correct.append(0)
		asked.append(0)
	var score := 0
	var misses: Array = []
	for r in results:
		var p: int = clampi(int(r["player"]), 0, n_players - 1)
		asked[p] += 1
		if bool(r["ok"]):
			correct[p] += 1
		else:
			misses.append(r)
		score += points(bool(r["ok"]), bool(r["hint"]))
	return {"score": score, "max": max_points(results.size()), "correct": correct, "asked": asked, "misses": misses}
