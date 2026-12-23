extends RefCounted
## "Muc chac chan" (confidence) rating on quiz answers: pure scoring + calibration stats.
## Opt-in (Save key "cfw_on", default off). Stars: 1 = guessing, 2 = think so, 3 = sure.
## Outcomes (no penalty, no hearts): sure_right = small bonus; unsure_right = stays in review;
## sure_wrong = friendly "surprise" card + shorter SRS interval; unsure_wrong = normal.
## Counts only are stored, under Save key "cfw_stats". Strings: src/data/ui/confidence.json (cfw_).
## Preload this file; it has no class_name.

const KEY_ON := "cfw_on"
const KEY_STATS := "cfw_stats"
const SURE_STARS := 3
const MAX_STARS := 3
## When the counts add up to more than this, all are halved (keeps the save small, favours recent play).
const MAX_TOTAL := 400
## Messages need at least this many rated answers to say anything about calibration.
const MIN_FOR_MESSAGE := 6
const BONUS_SURE_RIGHT := 1
const OUTCOMES := ["sure_right", "unsure_right", "sure_wrong", "unsure_wrong"]
const STAT_KEYS := {"sure_right": "sr", "unsure_right": "ur", "sure_wrong": "sw", "unsure_wrong": "uw"}


static func enabled() -> bool:
	return bool(Save.get_v(KEY_ON, false))


## For the settings screen checkbox (and the panel's own "stop asking" button).
static func set_enabled(on: bool) -> void:
	Save.set_v(KEY_ON, on)


static func is_sure(stars: int) -> bool:
	return stars >= SURE_STARS


## stars 1-3 (0 or less = not rated -> ""). Returns one of OUTCOMES.
static func outcome(ok: bool, stars: int) -> String:
	if stars < 1:
		return ""
	if is_sure(stars):
		return "sure_right" if ok else "sure_wrong"
	return "unsure_right" if ok else "unsure_wrong"


## Extra stars for the answer: only right + sure earns a small bonus; nothing is ever taken away.
static func bonus(ok: bool, stars: int) -> int:
	return BONUS_SURE_RIGHT if outcome(ok, stars) == "sure_right" else 0


## True for the "bat ngo!" card (confidently wrong).
static func is_surprise(ok: bool, stars: int) -> bool:
	return outcome(ok, stars) == "sure_wrong"


## Counts as a plain dictionary {sr, ur, sw, uw}; tolerant of a missing or damaged save value.
static func stats() -> Dictionary:
	return clean_stats(Save.get_v(KEY_STATS))


static func clean_stats(v: Variant) -> Dictionary:
	var out := {"sr": 0, "ur": 0, "sw": 0, "uw": 0}
	if v is Dictionary:
		for k in out:
			var n: Variant = (v as Dictionary).get(k, 0)
			if n is int or n is float:
				out[k] = clampi(int(n), 0, MAX_TOTAL)
	return _bound(out)


static func total(s: Dictionary) -> int:
	return int(s["sr"]) + int(s["ur"]) + int(s["sw"]) + int(s["uw"])


## Halve every count while the sum is above MAX_TOTAL.
static func _bound(s: Dictionary) -> Dictionary:
	while total(s) > MAX_TOTAL:
		for k in s:
			s[k] = int(s[k]) >> 1
	return s


## Pure: stats after one more rated answer.
static func add_to(s: Dictionary, ok: bool, stars: int) -> Dictionary:
	var out := clean_stats(s)
	var o := outcome(ok, stars)
	if o == "":
		return out
	var k: String = STAT_KEYS[o]
	out[k] = int(out[k]) + 1
	return _bound(out)


static func record(ok: bool, stars: int) -> void:
	if stars < 1:
		return
	Save.set_v(KEY_STATS, add_to(stats(), ok, stars))


## Share (0..1) of "sure" answers that were right, or -1 when there are none.
static func sure_accuracy(s: Dictionary) -> float:
	var n := int(s["sr"]) + int(s["sw"])
	return float(int(s["sr"])) / float(n) if n > 0 else -1.0


## Key of the one-line calibration message for these stats (see src/data/ui/confidence.json).
static func message_key(s: Dictionary) -> String:
	if total(s) < MIN_FOR_MESSAGE:
		return "cfw_msg_few"
	var sure_n := int(s["sr"]) + int(s["sw"])
	if sure_n >= 3 and sure_accuracy(s) < 0.6:
		return "cfw_msg_over"   # often sure but wrong: check twice
	var unsure_n := int(s["ur"]) + int(s["uw"])
	if unsure_n >= 3 and float(int(s["ur"])) / float(unsure_n) >= 0.8:
		return "cfw_msg_under"  # often unsure but right: trust yourself more
	return "cfw_msg_good"


## One friendly line for any screen (parent area, results). Empty string when the feature has no data yet.
static func message(s: Dictionary = {}) -> String:
	var st := stats() if s.is_empty() else clean_stats(s)
	if total(st) == 0:
		return ""
	return Loc.t(message_key(st))
