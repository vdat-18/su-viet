extends RefCounted
## "Tap viet chu xua" (brush writing) core. Pure: no nodes, no Save access.
##   const BW := preload("res://src/core/brush_logic.gd")
##   var s := BW.new_trace(0, false)           # practise character 0
##   var r := BW.submit(s, points)             # points = the pupil's stroke, PackedVector2Array in the 0..100 box
##   var g := BW.new_guess(seed, false)        # "guess the character" quiz
## Data: src/data/brush_write.json (AI draft, check:true; a person must verify stroke order and stories).
## Judging a stroke compares it with the model stroke after resampling both to N points by arc length:
## mean distance (position + shape), length ratio and direction (forward vs reversed). It is generous on purpose.
## Save keys (used by the screen): brush_stars {char id: 0-3}, brush_best {char id: best accuracy %},
## brush_guess_stars (0-3), brush_guess_best (best right answers), brush_easy (bool).

const PATH := "res://src/data/brush_write.json"
const N := 16
const TOL_NORMAL := 17.0
const TOL_EASY := 24.0
const MAX_PTS := 48
const MAX_TRIES := 3
const GUESS_Q := 8
const AUTO_ACC := 0.3

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func chars() -> Array:
	return data().get("chars", [])


static func count() -> int:
	return chars().size()


static func char_at(i: int) -> Dictionary:
	var a: Array = chars()
	return a[i] if i >= 0 and i < a.size() else {}


static func facts(i: int) -> Array:
	return char_at(i).get("story", [])


## The model strokes of character i as PackedVector2Array list.
static func strokes(i: int) -> Array:
	var out: Array = []
	for st: Array in char_at(i).get("strokes", []):
		var p := PackedVector2Array()
		for pt: Array in st:
			p.append(Vector2(float(pt[0]), float(pt[1])))
		out.append(p)
	return out


# ---- geometry -------------------------------------------------------------------------------------

static func path_len(p: PackedVector2Array) -> float:
	var l := 0.0
	for k in range(1, p.size()):
		l += p[k - 1].distance_to(p[k])
	return l


## n points evenly spaced along the polyline.
static func resample(p: PackedVector2Array, n: int = N) -> PackedVector2Array:
	var out := PackedVector2Array()
	if p.is_empty():
		for k in n:
			out.append(Vector2.ZERO)
		return out
	var total := path_len(p)
	if total < 0.0001:
		for k in n:
			out.append(p[0])
		return out
	var seg := 1
	var acc := 0.0
	var seg_len := p[0].distance_to(p[1])
	for k in n:
		var target := total * k / float(n - 1)
		while seg < p.size() - 1 and acc + seg_len < target:
			acc += seg_len
			seg += 1
			seg_len = p[seg - 1].distance_to(p[seg])
		var t := 0.0 if seg_len < 0.0001 else clampf((target - acc) / seg_len, 0.0, 1.0)
		out.append(p[seg - 1].lerp(p[seg], t))
	return out


static func mean_dist(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var n := mini(a.size(), b.size())
	if n == 0:
		return 999.0
	var t := 0.0
	for k in n:
		t += a[k].distance_to(b[k])
	return t / n


static func reversed(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in range(p.size() - 1, -1, -1):
		o.append(p[k])
	return o


## Keep at most `maxn` points (evenly thinned, ends kept).
static func reduce(p: PackedVector2Array, maxn: int = MAX_PTS) -> PackedVector2Array:
	if p.size() <= maxn:
		return p
	var o := PackedVector2Array()
	for k in maxn:
		o.append(p[roundi(k * (p.size() - 1) / float(maxn - 1))])
	return o


static func tol(easy: bool) -> float:
	return TOL_EASY if easy else TOL_NORMAL


## Judge a drawn stroke against a model stroke.
## Returns {ok, acc 0..1, dist, ratio, reason}; reason is "" when ok, else "tap", "short", "long", "dir" or "shape".
static func judge(user: PackedVector2Array, ref: PackedVector2Array, easy: bool = false) -> Dictionary:
	var res := {"ok": false, "acc": 0.0, "dist": 999.0, "ratio": 0.0, "reason": "tap"}
	var rl := path_len(ref)
	var ul := path_len(user)
	if user.size() < 2 or ul < 6.0 or rl < 1.0:
		return res
	var tl := tol(easy)
	var ru := resample(user)
	var rr := resample(ref)
	var df := mean_dist(ru, rr)
	var dr := mean_dist(ru, reversed(rr))
	var ratio := ul / rl
	res["dist"] = df
	res["ratio"] = ratio
	res["acc"] = clampf(1.0 - df / (tl * 1.6), 0.0, 1.0)
	if rl >= 20.0 and dr < tl and dr < df - 4.0:
		res["reason"] = "dir"
	elif ratio < (0.55 if easy else 0.6):
		res["reason"] = "short"
	elif ratio > 1.75:
		res["reason"] = "long"
	elif df > tl or (rl >= 20.0 and _angle_off(ru, rr) > 55.0):
		res["reason"] = "shape"
	else:
		res["ok"] = true
		res["reason"] = ""
	return res


## Angle in degrees between the overall directions (first point to last point) of two resampled strokes.
static func _angle_off(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var da := a[a.size() - 1] - a[0]
	var db := b[b.size() - 1] - b[0]
	if da.length() < 0.001 or db.length() < 0.001:
		return 180.0
	return rad_to_deg(absf(da.angle_to(db)))


## If the stroke is wrong for stroke `expected` but is a good match for another stroke, that stroke's index; else -1.
static func other_stroke(user: PackedVector2Array, strokes_a: Array, expected: int, easy: bool = false) -> int:
	var best := -1
	var bd := 1e9
	for j in strokes_a.size():
		if j == expected:
			continue
		var r := judge(user, strokes_a[j], easy)
		if bool(r["ok"]) and float(r["dist"]) < bd:
			bd = float(r["dist"])
			best = j
	return best


## A pretend pupil: the model stroke with a smooth wobble (up to ~noise box units) plus a little hand jitter.
static func bot_stroke(ref: PackedVector2Array, rng: RandomNumberGenerator, noise: float = 3.0, pts: int = 18) -> PackedVector2Array:
	var base := resample(ref, maxi(pts, 2))
	var anchors: Array = []
	for k in 4:
		anchors.append(Vector2(rng.randfn(0.0, noise), rng.randfn(0.0, noise)))
	var o := PackedVector2Array()
	var n := base.size()
	for k in n:
		var f := 3.0 * k / float(maxi(n - 1, 1))
		var a := mini(int(f), 2)
		var off: Vector2 = (anchors[a] as Vector2).lerp(anchors[a + 1], f - a)
		o.append(base[k] + off + Vector2(rng.randfn(0.0, noise * 0.2), rng.randfn(0.0, noise * 0.2)))
	return o


# ---- trace session --------------------------------------------------------------------------------

static func new_trace(ci: int, easy: bool) -> Dictionary:
	var st := strokes(ci)
	return {"ci": ci, "easy": easy, "strokes": st, "n": st.size(), "i": 0, "tries": 0, "wrong": 0,
		"acc_sum": 0.0, "done": false}


## Hand in the pupil's stroke. Returns {ok, reason, acc, auto, order (index of the stroke it matches instead or -1),
## i (the stroke index judged), done}. After MAX_TRIES misses on one stroke the model stroke is stamped for free.
static func submit(s: Dictionary, user: PackedVector2Array) -> Dictionary:
	var out := {"ok": false, "reason": "done", "acc": 0.0, "auto": false, "order": -1, "i": int(s["i"]), "done": bool(s["done"])}
	if bool(s["done"]):
		return out
	var i := int(s["i"])
	var r := judge(user, (s["strokes"] as Array)[i], bool(s["easy"]))
	out["reason"] = r["reason"]
	out["acc"] = r["acc"]
	if bool(r["ok"]):
		out["ok"] = true
		s["acc_sum"] = float(s["acc_sum"]) + float(r["acc"])
		_advance(s)
	else:
		if str(r["reason"]) != "tap":
			out["order"] = other_stroke(user, s["strokes"], i, bool(s["easy"]))
			if int(out["order"]) >= 0:
				out["reason"] = "order"
			s["wrong"] = int(s["wrong"]) + 1
			s["tries"] = int(s["tries"]) + 1
			if int(s["tries"]) >= MAX_TRIES:
				out["auto"] = true
				out["ok"] = true
				s["acc_sum"] = float(s["acc_sum"]) + AUTO_ACC
				_advance(s)
	out["done"] = bool(s["done"])
	return out


static func _advance(s: Dictionary) -> void:
	s["i"] = int(s["i"]) + 1
	s["tries"] = 0
	if int(s["i"]) >= int(s["n"]):
		s["done"] = true


static func trace_percent(s: Dictionary) -> int:
	var n := maxi(1, int(s["n"]))
	return roundi(100.0 * float(s["acc_sum"]) / n)


## 1 star for finishing, 2 for a decent try, 3 for a clean, accurate character.
static func trace_stars(s: Dictionary) -> int:
	if not bool(s["done"]):
		return 0
	var avg := float(s["acc_sum"]) / maxi(1, int(s["n"]))
	var wrong := int(s["wrong"])
	if avg >= 0.7 and wrong <= 1:
		return 3
	if avg >= 0.5 and wrong <= 4:
		return 2
	return 1


# ---- guess quiz -----------------------------------------------------------------------------------

## Questions: each {ans (char index), opts (4 char indexes, shuffled), kind (0 = by meaning, 1 = by reading)}.
static func new_guess(seed_v: int, easy: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var n := count()
	var idx: Array = range(n)
	_shuffle(idx, rng)
	var qn := mini(GUESS_Q, n)
	var qs: Array = []
	for q in qn:
		var ans: int = idx[q]
		var pool: Array = range(n)
		pool.erase(ans)
		_shuffle(pool, rng)
		var opts: Array = [ans, pool[0], pool[1], pool[2]]
		_shuffle(opts, rng)
		qs.append({"ans": ans, "opts": opts, "kind": 0 if (easy or q % 2 == 0) else 1})
	return {"qs": qs, "i": 0, "right": 0, "n": qn, "easy": easy, "missed": [], "asked": [], "done": false}


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for k in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var t: Variant = a[k]
		a[k] = a[j]
		a[j] = t


## Answer the current question with option slot `slot` (0-3). Returns true when right.
static func answer(s: Dictionary, slot: int) -> bool:
	if bool(s["done"]):
		return false
	var q: Dictionary = (s["qs"] as Array)[int(s["i"])]
	var ok: bool = int(q["opts"][slot]) == int(q["ans"])
	(s["asked"] as Array).append(int(q["ans"]))
	if ok:
		s["right"] = int(s["right"]) + 1
	else:
		(s["missed"] as Array).append(int(q["ans"]))
	s["i"] = int(s["i"]) + 1
	if int(s["i"]) >= int(s["n"]):
		s["done"] = true
	return ok


static func guess_stars(s: Dictionary) -> int:
	var r := int(s["right"])
	var n := int(s["n"])
	var easy := bool(s["easy"])
	if r >= n - (2 if easy else 1):
		return 3
	if r >= n - (4 if easy else 3):
		return 2
	if r >= (2 if easy else 3):
		return 1
	return 0


## Characters to show in "Em vua hoc" after the quiz: missed ones first, then the others asked, at most 2.
static func guess_learned(s: Dictionary) -> Array:
	var out: Array = []
	for c: int in s["missed"]:
		if not out.has(c):
			out.append(c)
	for c: int in s["asked"]:
		if not out.has(c):
			out.append(c)
	return out.slice(0, 2)
