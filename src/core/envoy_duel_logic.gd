extends RefCounted
## "Doi dap su than" (envoy duel) core. Pure and deterministic: no randomness, no nodes, no Save access.
##   const EV := preload("res://src/core/envoy_duel_logic.gd")
##   var s := EV.new_run(0, false)        # scenario 0, assist off
##   EV.gather(s, 1)                      # pick one information source (option index)
##   EV.choose(s, 2)                      # pick reply 2 of the current round -> result Dictionary
##   EV.stars(s), EV.score(s)
## Data: src/data/envoy_duel.json (8 scenarios, AI draft; dialogue is the game's own, not a transcript).
##
## Rules (all integers):
##  - Every scenario starts with "face" (the nation's standing) and 0 "prestige" (uy tin).
##  - Step 1 (gather): one source out of three. The key source gives +2 prestige; the others give 0.
##  - Step 2: 4-5 rounds. Each round has 3 replies with a tone (humble / sharp / firm) and a grade:
##      best (B): prestige +3, face 0      fair (F): prestige +1, face -1      poor (P): prestige 0, face -3
##    Exactly one reply per round is best. Which one depends on the briefing (instruction, mood, clue).
##  - Assist: +2 starting face and a poor reply costs 2 instead of 3.
##  - Face <= 0 ends the run at once (lost). After the last round the run is won if face > 0.
##  - Stars: lost 0; won 1; won with prestige >= 60% of the maximum 2; every best reply (and the key source) 3.

const PATH := "res://src/data/envoy_duel.json"
const FACE_D := {"B": 0, "F": -1, "P": -3}
const PRES_D := {"B": 3, "F": 1, "P": 0}
const FACE_D_ASSIST := {"B": 0, "F": -1, "P": -2}
const KEY_PRES := 2
const ASSIST_FACE := 2
const TONES: Array[String] = ["humble", "sharp", "firm"]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func scenarios() -> Array:
	return data().get("scenarios", [])


static func count() -> int:
	return scenarios().size()


static func scenario(si: int) -> Dictionary:
	return scenarios()[si]


static func couplet() -> Dictionary:
	return data().get("couplet", {})


static func rounds_n(si: int) -> int:
	return (scenario(si)["rounds"] as Array).size()


static func face_start(si: int, assist: bool) -> int:
	return int(scenario(si)["face0"]) + (ASSIST_FACE if assist else 0)


static func max_pres(si: int) -> int:
	return KEY_PRES + 3 * rounds_n(si)


static func best_index(si: int, ri: int) -> int:
	var reps: Array = scenario(si)["rounds"][ri]["replies"]
	for i in reps.size():
		if str(reps[i]["grade"]) == "B":
			return i
	return -1


static func key_index(si: int) -> int:
	var opts: Array = scenario(si)["gather"]["options"]
	for i in opts.size():
		if bool(opts[i]["key"]):
			return i
	return -1


static func new_run(si: int, assist: bool = false) -> Dictionary:
	return {"si": si, "assist": assist, "face": face_start(si, assist), "pres": 0, "round": 0, "gathered": -1,
		"phase": "gather", "log": [], "finished": false, "won": false}


## Choose the information source. Returns "" or a refusal code.
static func gather(s: Dictionary, opt: int) -> String:
	if bool(s["finished"]) or str(s["phase"]) != "gather":
		return "phase"
	var opts: Array = scenario(int(s["si"]))["gather"]["options"]
	if opt < 0 or opt >= opts.size():
		return "option"
	s["gathered"] = opt
	if bool(opts[opt]["key"]):
		s["pres"] = int(s["pres"]) + KEY_PRES
	s["phase"] = "rounds"
	return ""


## Choose reply `ri` for the current round. Returns {} on refusal, else the result of the round.
static func choose(s: Dictionary, ri: int) -> Dictionary:
	if bool(s["finished"]) or str(s["phase"]) != "rounds":
		return {}
	var si := int(s["si"])
	var r := int(s["round"])
	var reps: Array = scenario(si)["rounds"][r]["replies"]
	if ri < 0 or ri >= reps.size():
		return {}
	var g := str(reps[ri]["grade"])
	var fd: int = int((FACE_D_ASSIST if bool(s["assist"]) else FACE_D)[g])
	var pd: int = int(PRES_D[g])
	s["face"] = int(s["face"]) + fd
	s["pres"] = int(s["pres"]) + pd
	var res := {"round": r, "pick": ri, "grade": g, "face_d": fd, "pres_d": pd, "tone": str(reps[ri]["tone"]), "best": best_index(si, r)}
	(s["log"] as Array).append(res)
	s["round"] = r + 1
	if int(s["face"]) <= 0:
		s["finished"] = true
		s["won"] = false
		s["phase"] = "done"
	elif r + 1 >= rounds_n(si):
		s["finished"] = true
		s["won"] = true
		s["phase"] = "done"
	return res


static func score(s: Dictionary) -> int:
	return int(s["pres"])


static func stars(s: Dictionary) -> int:
	if not bool(s["finished"]) or not bool(s["won"]):
		return 0
	var si := int(s["si"])
	var mx := max_pres(si)
	if int(s["pres"]) >= mx:
		return 3
	if int(s["pres"]) * 5 >= mx * 3:
		return 2
	return 1


## Play a whole scenario from picks (reply indexes per round). Stops when the run ends.
static func play(si: int, gather_pick: int, picks: Array, assist: bool = false) -> Dictionary:
	var s := new_run(si, assist)
	gather(s, gather_pick)
	for p in picks:
		if bool(s["finished"]):
			break
		choose(s, int(p))
	return s


## The best path: key source plus every best reply.
static func best_picks(si: int) -> Array:
	var out: Array = []
	for r in rounds_n(si):
		out.append(best_index(si, r))
	return out


## Count the paths (source x replies) that reach the maximum prestige with the run won.
static func perfect_paths(si: int) -> int:
	var n := rounds_n(si)
	var total := 0
	for g in 3:
		var combos := 1
		for i in n:
			combos *= 3
		for c in combos:
			var picks: Array = []
			var x := c
			for i in n:
				picks.append(x % 3)
				x /= 3
			var s := play(si, g, picks, false)
			if bool(s["won"]) and int(s["pres"]) == max_pres(si) and int(s["face"]) == face_start(si, false):
				total += 1
	return total


## A scripted bot: gather the first source and always take the reply at index `idx` (or the reply with `tone`).
static func bot(si: int, idx: int, tone: String = "", assist: bool = false) -> Dictionary:
	var picks: Array = []
	for r in rounds_n(si):
		var p := idx
		if tone != "":
			var reps: Array = scenario(si)["rounds"][r]["replies"]
			for i in reps.size():
				if str(reps[i]["tone"]) == tone:
					p = i
		picks.append(p)
	return play(si, 0, picks, assist)
