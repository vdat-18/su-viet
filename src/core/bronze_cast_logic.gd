extends RefCounted
## Pure rules for "Duc trong dong" (bronze drum casting): alloy model, mould gauge, motif scoring,
## furnace simulation, pour simulation, tuning score, stars, save record and a scripted bot.
## No scene tree. All randomness comes from a seeded RandomNumberGenerator. Fixed step TICK.
## Every number is a GAME number (src/data/bronze_cast.json), not historical data.

const DATA_PATH := "res://src/data/bronze_cast.json"
const TICK := 0.05
const MAX_LEVEL := 5
const MOTIFS: Array[String] = ["sun", "bird", "boat", "people", "deer", "circles"]
const GALLERY_MAX := 12
const TIN_MAX := 25
const LEAD_MAX := 25
const DEFAULT_TIN := 5
const DEFAULT_LEAD := 5
# furnace constants (game units: temperature 20..120, fuel 0..100)
const T_AMBIENT := 20.0
const T_MAX := 120.0
const T_CENTRE := 65.0
const GAIN := 24.0
const COOL0 := 4.0
const COOL1 := 10.0
const PRESS_TAU := 0.35
const POUR_VOLUME := 100.0
const POUR_CAP := 150.0
const POUR_PUSH := 1.8

static var _d: Dictionary = {}


static func data() -> Dictionary:
	if _d.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_d = v if v is Dictionary else {}
	return _d


## Parameters of a level (1..5), copied; relaxed mode widens every window and slows the tempo.
static func level(n: int, relaxed: bool = false) -> Dictionary:
	var lv: Array = data()["levels"]
	var p: Dictionary = (lv[clampi(n, 1, lv.size()) - 1] as Dictionary).duplicate(true)
	if relaxed:
		var r: Dictionary = data()["relaxed"]
		var w := float(r["window"])
		var pr := float(r["pressure"])
		var tm := float(r["tempo"])
		p["gauge"]["half"] = float(p["gauge"]["half"]) * w
		p["gauge"]["period"] = float(p["gauge"]["period"]) * tm
		p["furnace"]["half"] = float(p["furnace"]["half"]) * w
		p["furnace"]["dip_amt"] = float(p["furnace"]["dip_amt"]) * pr
		p["pour"]["zone"] = minf(0.9, float(p["pour"]["zone"]) * w)
		p["pour"]["drift"] = float(p["pour"]["drift"]) * pr
		p["tune"]["tol"] = float(p["tune"]["tol"]) * w
		p["tune"]["interval"] = float(p["tune"]["interval"]) * tm
		p["alloy"]["ring_need"] = float(p["alloy"]["ring_need"]) - 8.0
		p["alloy"]["flow_need"] = float(p["alloy"]["flow_need"]) - 6.0
		p["alloy"]["hard_band"] = float(p["alloy"]["hard_band"]) * w
	return p


# ------------------------------------------------------------------ stage 1: alloy

## Game model only. Tin makes bronze harder and rings clearer up to a point, then brittle and duller;
## lead lowers the pouring difficulty (flows better) but softens and dulls the tone.
static func alloy_stats(tin: int, lead: int) -> Dictionary:
	var t := float(clampi(tin, 0, TIN_MAX))
	var l := float(clampi(lead, 0, LEAD_MAX))
	return {
		"copper": 100 - int(t) - int(l),
		"hardness": clampf(15.0 + 3.5 * t - 0.8 * l, 0.0, 100.0),
		"ring": clampf(35.0 + 5.0 * t - 8.0 * maxf(0.0, t - 12.0) - 1.2 * l, 0.0, 100.0),
		"flow": clampf(55.0 + 3.0 * l - 2.0 * t, 0.0, 100.0),
	}


static func alloy_score(tin: int, lead: int, lv: Dictionary) -> float:
	var s := alloy_stats(tin, lead)
	var a: Dictionary = lv["alloy"]
	var h: float = s["hardness"]
	var out := maxf(0.0, maxf(45.0 - h, h - 65.0))
	var s_hard := 1.0 - clampf(out / float(a["hard_band"]), 0.0, 1.0)
	var s_ring := clampf(1.0 - (float(a["ring_need"]) - float(s["ring"])) / 25.0, 0.0, 1.0)
	var s_flow := clampf(1.0 - (float(a["flow_need"]) - float(s["flow"])) / 25.0, 0.0, 1.0)
	return (s_hard + s_ring + s_flow) / 3.0


## Best (tin, lead) by exhaustive search, used by the bot and the tests.
static func best_alloy(lv: Dictionary) -> Vector2i:
	var best := Vector2i(DEFAULT_TIN, DEFAULT_LEAD)
	var bs := -1.0
	for t in TIN_MAX + 1:
		for l in LEAD_MAX + 1:
			if t + l > 40:
				continue
			var s := alloy_score(t, l, lv)
			if s > bs + 1e-9:
				bs = s
				best = Vector2i(t, l)
	return best


# ------------------------------------------------------------------ stage 2: mould

## Gauge position 0..1 at time t: a triangle wave (0 -> 1 -> 0) with the given full period.
static func gauge_pos(t: float, period: float) -> float:
	var ph := fposmod(t / period, 1.0)
	return 1.0 - absf(2.0 * ph - 1.0)


## Score of one tap on the smoothing gauge: 1 at the centre, 0.5 at `half`, 0 at 2*half.
static func gauge_tap_score(t: float, period: float, half: float) -> float:
	return clampf(1.0 - absf(gauge_pos(t, period) - 0.5) / (2.0 * half), 0.0, 1.0)


static func smooth_score(tap_times: Array, lv: Dictionary) -> float:
	var g: Dictionary = lv["gauge"]
	var n := int(g["taps"])
	var sum := 0.0
	for i in mini(n, tap_times.size()):
		sum += gauge_tap_score(float(tap_times[i]), float(g["period"]), float(g["half"]))
	return sum / float(n)


## slots[0] is the centre of the drum face, the others are rings from inside out; "" = empty.
static func motif_score(slots: Array, lv: Dictionary) -> float:
	var n := int(lv["slots"])
	var filled := 0
	var kinds := {}
	for i in mini(n, slots.size()):
		var m := str(slots[i])
		if m != "" and m in MOTIFS:
			filled += 1
			kinds[m] = true
	var centre := 1.0 if slots.size() > 0 and str(slots[0]) == "sun" else 0.0
	var need := mini(n, 4)
	return 0.4 * float(filled) / float(n) + 0.3 * centre + 0.3 * minf(1.0, float(kinds.size()) / float(need))


static func mould_score(tap_times: Array, slots: Array, lv: Dictionary) -> float:
	return 0.5 * smooth_score(tap_times, lv) + 0.5 * motif_score(slots, lv)


# ------------------------------------------------------------------ stage 3: furnace

class Furnace extends RefCounted:
	var temp := 20.0
	var press := 0.0   # bellows pressure 0..1, follows the input with a short lag
	var fuel := 100.0
	var clock := 0.0
	var timer := 0.0   # time since the metal first reached the window
	var in_window := 0.0
	var warmed := false
	var done := false
	var lo := 0.0
	var hi := 0.0
	var dur := 0.0
	var burn0 := 1.0
	var dip_amt := 0.0
	var dips: Array[float] = []
	var tmax := 0.0

	func _init(lv: Dictionary, seed_i: int) -> void:
		var f: Dictionary = lv["furnace"]
		var half := float(f["half"])
		lo = T_CENTRE - half
		hi = T_CENTRE + half
		dur = float(f["dur"])
		burn0 = float(f["burn0"])
		dip_amt = float(f["dip_amt"])
		tmax = dur + 25.0
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_i * 7919 + 17
		var at := 5.0
		while at < tmax:
			dips.append(at)
			at += float(f["dip_every"]) * rng.randf_range(0.8, 1.2)

	func tick(dt: float, blow: bool) -> void:
		if done:
			return
		press += ((1.0 if blow else 0.0) - press) * minf(1.0, dt / PRESS_TAU)
		var extra := 0.0
		for d in dips:
			if clock >= d and clock < d + 1.0:
				extra += dip_amt
		var cool := COOL0 + COOL1 * temp / 100.0 + extra
		var gain := GAIN * press if fuel > 0.0 else 0.0
		temp = clampf(temp + (gain - cool) * dt, T_AMBIENT, T_MAX)
		fuel = maxf(0.0, fuel - (burn0 + 2.0 * press) * dt)
		clock += dt
		if not warmed and temp >= lo:
			warmed = true
		if warmed:
			timer += dt
			if temp >= lo and temp <= hi:
				in_window += dt
			if timer >= dur:
				done = true
		if clock >= tmax:
			done = true

	func in_zone() -> bool:
		return temp >= lo and temp <= hi

	func score() -> float:
		return clampf(in_window / dur, 0.0, 1.0)


# ------------------------------------------------------------------ stage 4: pour

class Pour extends RefCounted:
	var tilt := 0.0      # -1..1, 0 = the stream falls straight into the sprue
	var drift := 0.0
	var drift_left := 0.0
	var clean := 0.0
	var spill := 0.0
	var zone := 0.3
	var dm := 0.5
	var rate := 10.0
	var done := false
	var rng := RandomNumberGenerator.new()

	func _init(lv: Dictionary, flow: float, seed_i: int) -> void:
		zone = float(lv["pour"]["zone"])
		dm = float(lv["pour"]["drift"])
		rate = 7.0 + flow * 0.08   # fluid metal pours faster (game model)
		rng.seed = seed_i * 104729 + 3

	## input: -1 nudge left, 0 none, +1 nudge right
	func tick(dt: float, input: int) -> void:
		if done:
			return
		drift_left -= dt
		if drift_left <= 0.0:
			drift = rng.randf_range(-dm, dm)
			drift_left = rng.randf_range(0.5, 1.1)
		tilt = clampf(tilt + (drift + POUR_PUSH * float(input)) * dt, -1.0, 1.0)
		if absf(tilt) <= zone:
			clean += rate * dt
		else:
			spill += rate * dt
		if clean >= POUR_VOLUME or clean + spill >= POUR_CAP:
			done = true

	func score() -> float:
		return clampf(clean / maxf(POUR_VOLUME, clean + spill), 0.0, 1.0)


# ------------------------------------------------------------------ stage 5: tuning

## Beat times of the tuning exercise (seconds from the start).
static func tune_beats(lv: Dictionary) -> Array[float]:
	var t: Dictionary = lv["tune"]
	var out: Array[float] = []
	for i in int(t["beats"]):
		out.append(1.5 + float(i) * float(t["interval"]))
	return out


## Each beat takes the nearest unused tap; error 0 = 1.0, error >= tol = 0.
static func tune_score(beats: Array, taps: Array, tol: float) -> float:
	if beats.is_empty():
		return 0.0
	var used := {}
	var sum := 0.0
	for b in beats:
		var bi := -1
		var be := 1e9
		for i in taps.size():
			if used.has(i):
				continue
			var e := absf(float(taps[i]) - float(b))
			if e < be:
				be = e
				bi = i
		if bi >= 0 and be < tol:
			used[bi] = true
			sum += 1.0 - be / tol
	return sum / float(beats.size())


# ------------------------------------------------------------------ result

static func total(sc: Dictionary) -> float:
	var w: Dictionary = data()["weights"]
	var s := 0.0
	for k: String in w:
		s += float(w[k]) * clampf(float(sc.get(k, 0.0)), 0.0, 1.0)
	return s


## 0..3 stars. In relaxed mode nobody fails: at least one star.
static func stars(tot: float, relaxed: bool = false) -> int:
	var at: Array = data()["star_at"]
	var n := 0
	for th in at:
		if tot >= float(th) - 1e-9:
			n += 1
	return maxi(n, 1) if relaxed else n


## Pure update of the save dictionary. Returns the new values for keys bc_stars, bc_easy, bc_gallery, bc_runs.
static func record(stored: Dictionary, lv_n: int, star: int, slots: Array, relaxed: bool) -> Dictionary:
	var key := "bc_easy" if relaxed else "bc_stars"
	var best: Dictionary = (stored.get(key, {}) as Dictionary).duplicate()
	var k := str(lv_n)
	best[k] = maxi(int(best.get(k, 0)), star)
	var gal: Array = (stored.get("bc_gallery", []) as Array).duplicate()
	if star > 0:
		var ids: Array = []
		for m in slots:
			ids.append(str(m) if str(m) in MOTIFS else "")
		gal.append({"level": lv_n, "stars": star, "motifs": ids})
		while gal.size() > GALLERY_MAX:
			gal.pop_front()
	return {key: best, "bc_gallery": gal, "bc_runs": int(stored.get("bc_runs", 0)) + 1}


# ------------------------------------------------------------------ scripted player

## Plays a whole level through the core API. mode: "pro" (exact), "human" (reaction lag and timing noise),
## "idle" (does nothing). Returns {scores, total, stars, failed}.
static func autoplay(lv_n: int, seed_i: int, mode: String, relaxed: bool = false) -> Dictionary:
	var lv := level(lv_n, relaxed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i + 99
	var idle := mode == "idle"
	var human := mode == "human"
	var noise := 0.06 if human else 0.015
	var lag := 5 if human else 0   # ticks of reaction delay
	var sc := {}
	# 1 alloy
	var alloy := Vector2i(DEFAULT_TIN, DEFAULT_LEAD)
	if not idle:
		alloy = Vector2i(12, 8) if human else best_alloy(lv)
	sc["alloy"] = alloy_score(alloy.x, alloy.y, lv)
	# 2 mould
	var taps: Array = []
	var slots: Array = []
	if not idle:
		var g: Dictionary = lv["gauge"]
		var per := float(g["period"])
		for i in int(g["taps"]):
			taps.append(per * (0.25 + float(i)) + rng.randf_range(-noise, noise))
		var order: Array = ["sun", "bird", "boat", "people", "deer", "circles", "bird"]
		for i in int(lv["slots"]):
			slots.append(order[i % order.size()])
	sc["mould"] = mould_score(taps, slots, lv)
	# 3 furnace
	var fu := Furnace.new(lv, seed_i)
	var hist: Array[float] = []
	var steps := 0
	while not fu.done and steps < 6000:
		hist.append(fu.temp)
		var seen: float = hist[maxi(0, hist.size() - 1 - lag)]
		var blow := false
		if not idle:
			# aim slightly above the window centre while the bellows lag; keep the window in the middle
			blow = seen < T_CENTRE - (1.0 if human else 0.0)
		fu.tick(TICK, blow)
		steps += 1
	sc["furnace"] = fu.score()
	# 4 pour
	var flow: float = alloy_stats(alloy.x, alloy.y)["flow"]
	var po := Pour.new(lv, flow, seed_i)
	var phist: Array[float] = []
	steps = 0
	while not po.done and steps < 6000:
		phist.append(po.tilt)
		var seen_t: float = phist[maxi(0, phist.size() - 1 - lag)]
		var inp := 0
		if not idle:
			inp = int(signf(-seen_t)) if absf(seen_t) > 0.04 else 0
		po.tick(TICK, inp)
		steps += 1
	sc["pour"] = po.score()
	# 5 tune
	var beats := tune_beats(lv)
	var ttaps: Array = []
	if not idle:
		for b in beats:
			ttaps.append(b + rng.randf_range(-noise, noise) + (0.03 if human else 0.0))
	sc["tune"] = tune_score(beats, ttaps, float(lv["tune"]["tol"]))
	var tot := total(sc)
	var st := stars(tot, relaxed)
	return {"scores": sc, "total": tot, "stars": st, "failed": st == 0}
