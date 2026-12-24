extends RefCounted
## "Hoi chuyen ong ba" (interview an elder): core. Pure and deterministic: no nodes, no Save access.
## Data: src/data/hoi_chuyen_ong_ba.json (3 eras x 6 open prompts x VI+EN, each prompt followed by one sourced
## "what historians say" fact labelled true / disputed / unverified). Nothing here asks for a name, address or phone number.
##   const OH := preload("res://src/core/hoi_chuyen_ong_ba.gd")
##   var st := OH.new_state("war")          state = {era, answers: {prompt_id: {c: [choice idx], t: note, skip: bool, cmp: ""}}}
##   OH.toggle_choice(st, pid, 1); OH.set_note(st, pid, "text") -> bool (false = looks private, not stored)
##   OH.skip(st, pid); OH.set_compare(st, pid, "same"|"diff"|"new")
##   OH.card_ops(OH.summary(st)) -> ops for share_card_logic.render()  (the Family memory card)
## Draft, needs a teacher's review: docs/research/hoi_chuyen_ong_ba.md.

const SC := preload("res://src/core/share_card_logic.gd")
const PATH := "res://src/data/hoi_chuyen_ong_ba.json"
const LABELS: Array[String] = ["true", "disputed", "unverified"]
const COMPARE: Array[String] = ["same", "diff", "new"]
const NOTE_MAX := 160
const PER_ERA := 6
const STAMP_MIN := 3          ## answered prompts needed for the era stamp (half the interview)
## Words no prompt may ask for (checked by the tests, vi + en).
const PRIVATE_WORDS: Array[String] = ["địa chỉ", "dia chi", "số điện thoại", "so dien thoai", "họ tên", "ho ten", "họ và tên", "address", "phone",
	"full name", "surname", "email", "e-mail", "cmnd", "cccd", "your name", "tên của"]

static var _data: Dictionary = {}


static func _load() -> void:
	if not _data.is_empty():
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if p is Dictionary:
		_data = p


static func eras() -> Array:
	_load()
	return _data.get("eras", [])


static func era(id: String) -> Dictionary:
	for e in eras():
		if str(e["id"]) == id:
			return e
	return {}


static func era_ids() -> Array:
	var out: Array = []
	for e in eras():
		out.append(str(e["id"]))
	return out


static func prompts(era_id: String) -> Array:
	return era(era_id).get("prompts", [])


static func prompt(era_id: String, pid: String) -> Dictionary:
	for p in prompts(era_id):
		if str(p["id"]) == pid:
			return p
	return {}



# ---- privacy -------------------------------------------------------------------------------------------

## True when a free-text note looks like it holds private data: a phone-like run of digits (groups may be joined by space, dot,
## dash or brackets), an "@", or a web address. Years and dates are the point of this feature, so a run made only of 4-digit
## groups ("1972 1973 1975") and short dates ("12-03-1958") are fine. Refused: any group of 7+ digits, or 9+ digits in one run
## whose groups are not all 4-digit years ("091 234 5678", "0912.345.678").
static func looks_private(s0: String) -> bool:
	# dot-grouped money ("100.000.000 dong") is not a phone number
	var rx := RegEx.new()
	rx.compile("(?<![0-9])[0-9]{1,3}(\\.[0-9]{3}){2,}(?![0-9])")
	var s := rx.sub(s0, "x", true)
	var groups: Array[int] = []
	var cur := 0
	var alive := false
	for i in s.length() + 1:
		var ch: String = s[i] if i < s.length() else "\n"
		if ch >= "0" and ch <= "9":
			cur += 1
			alive = true
			continue
		if cur > 0:
			groups.append(cur)
			cur = 0
		if " .-()+,/_".contains(ch) and alive:
			continue
		if _digit_run_private(groups):
			return true
		groups = []
		alive = false
	var low := s.to_lower()
	return low.contains("@") or low.contains("http") or low.contains("www.") or low.contains("(at)") or low.contains(" at gmail") or low.contains("dot com") or low.contains("[at]")


static func _digit_run_private(groups: Array[int]) -> bool:
	var total := 0
	var all_years := true
	for g in groups:
		total += g
		if g >= 7:
			return true
		if g != 4:
			all_years = false
	return total >= 9 and not all_years


## Trim and cap a note (no private-data check; see looks_private).
static func clean_note(s: String) -> String:
	var t := s.strip_edges().replace("\n", " ").replace("\r", " ")
	if t.length() > NOTE_MAX:
		t = t.substr(0, NOTE_MAX).strip_edges()
	return t


## True when `text` contains one of the words that must never be asked for.
static func asks_private(text: String) -> bool:
	var low := text.to_lower()
	for w in PRIVATE_WORDS:
		if low.contains(w):
			return true
	return false


# ---- state ---------------------------------------------------------------------------------------------

static func new_state(era_id: String) -> Dictionary:
	return {"era": era_id, "answers": {}}


static func _ans(st: Dictionary, pid: String) -> Dictionary:
	var a: Dictionary = st["answers"]
	if not a.has(pid):
		a[pid] = {"c": [], "t": "", "skip": false, "cmp": ""}
	return a[pid]


static func answer(st: Dictionary, pid: String) -> Dictionary:
	return (st["answers"] as Dictionary).get(pid, {"c": [], "t": "", "skip": false, "cmp": ""})


## Tick or untick a quick choice. Ticking clears "skipped". Returns the new state of that choice.
static func toggle_choice(st: Dictionary, pid: String, idx: int) -> bool:
	var p := prompt(str(st["era"]), pid)
	if p.is_empty() or idx < 0 or idx >= (p["choices"] as Array).size():
		return false
	var a := _ans(st, pid)
	var c: Array = a["c"]
	var on := not c.has(idx)
	if on:
		if is_none_choice(p, idx):   # "prefers not to say": exclusive, counts as skipped
			c.clear()
			a["skip"] = true
		else:
			for j in c.duplicate():
				if is_none_choice(p, int(j)):
					c.erase(j)
			a["skip"] = false
		c.append(idx)
		c.sort()
	else:
		c.erase(idx)
	return on


## True when choice `idx` is the "my elder prefers not to say" choice (data flag "none").
static func is_none_choice(p: Dictionary, idx: int) -> bool:
	var chs: Array = p.get("choices", [])
	if idx < 0 or idx >= chs.size():
		return false
	return chs[idx] is Dictionary and bool((chs[idx] as Dictionary).get("none", false))


## The ticked choices that count as an answer (the "prefers not to say" choice does not).
static func real_ticks(era_id: String, pid: String, ticks: Array) -> Array:
	var p := prompt(era_id, pid)
	var out: Array = []
	for i in ticks:
		if not is_none_choice(p, int(i)):
			out.append(int(i))
	return out


## Store the optional note. False (nothing stored) when it looks like private data.
static func set_note(st: Dictionary, pid: String, text: String) -> bool:
	var t := clean_note(text)
	if looks_private(t):
		return false
	var a := _ans(st, pid)
	a["t"] = t
	if t != "":
		a["skip"] = false
	return true


## Skip a prompt: always possible. Earlier ticks and notes are cleared.
static func skip(st: Dictionary, pid: String) -> void:
	var a := _ans(st, pid)
	a["c"] = []
	a["t"] = ""
	a["skip"] = true


static func set_compare(st: Dictionary, pid: String, v: String) -> bool:
	if not COMPARE.has(v):
		return false
	_ans(st, pid)["cmp"] = v
	return true


static func is_answered(st: Dictionary, pid: String) -> bool:
	var a := answer(st, pid)
	return not real_ticks(str(st["era"]), pid, a["c"]).is_empty() or str(a["t"]) != ""


static func answered_count(st: Dictionary) -> int:
	var n := 0
	for p in prompts(str(st["era"])):
		if is_answered(st, str(p["id"])):
			n += 1
	return n


static func skipped_count(st: Dictionary) -> int:
	var n := 0
	for p in prompts(str(st["era"])):
		if bool(answer(st, str(p["id"]))["skip"]) and not is_answered(st, str(p["id"])):
			n += 1
	return n


static func earns_stamp(st: Dictionary) -> bool:
	return answered_count(st) >= STAMP_MIN


# ---- saving (the caller owns the store dictionary, so tests never touch Save) ----------------------------

## Keep only well-formed content from a saved dictionary {era: {answers}}.
static func restore(store: Variant, era_id: String) -> Dictionary:
	var st := new_state(era_id)
	if not (store is Dictionary) or not (store as Dictionary).get(era_id) is Dictionary:
		return st
	var saved: Dictionary = (store as Dictionary)[era_id]
	for p in prompts(era_id):
		var pid := str(p["id"])
		if not saved.has(pid) or not saved[pid] is Dictionary:
			continue
		var s: Dictionary = saved[pid]
		for idx in s.get("c", []):
			if idx is int or idx is float:
				toggle_choice(st, pid, int(idx))
		set_note(st, pid, str(s.get("t", "")))
		if bool(s.get("skip", false)) and not is_answered(st, pid):
			skip(st, pid)
		if COMPARE.has(str(s.get("cmp", ""))):
			set_compare(st, pid, str(s["cmp"]))
	return st


## A copy of `store` with this state's answers written under the era.
static func merged(store: Variant, st: Dictionary) -> Dictionary:
	var out: Dictionary = (store as Dictionary).duplicate(true) if store is Dictionary else {}
	out[str(st["era"])] = (st["answers"] as Dictionary).duplicate(true)
	return out


# ---- the Family memory card --------------------------------------------------------------------------------

## Per prompt: {theme, picked (texts), has_note, skipped}. The note itself is never put on the card.
static func summary(st: Dictionary) -> Dictionary:
	var rows: Array = []
	for p in prompts(str(st["era"])):
		var pid := str(p["id"])
		var a := answer(st, pid)
		var picked: Array = []
		for i in real_ticks(str(st["era"]), pid, a["c"]):
			picked.append(Loc.pick(p["choices"][int(i)]))
		rows.append({"theme": Loc.pick(p["theme"]), "picked": picked, "has_note": str(a["t"]) != "", "skipped": bool(a["skip"]) and picked.is_empty() and str(a["t"]) == ""})
	var e := era(str(st["era"]))
	return {"era": str(st["era"]), "title": Loc.pick(e.get("title", {})), "years": str(e.get("years", "")), "rows": rows,
		"answered": answered_count(st), "total": prompts(str(st["era"])).size(), "stamp": earns_stamp(st)}


## Drawing operations for share_card_logic.render(): paper, frames, title, one line per prompt, stamp, writing lines.
static func card_ops(sm: Dictionary) -> Array:
	var ops: Array = []
	SC._base(ops, {})
	var w := float(SC.W)
	SC._fit_text(ops, Loc.t("ohi_card_title"), w * 0.5, 262, 58, w - 480, SC.INDIGO, "title")
	SC._fit_text(ops, str(sm["title"]), w * 0.5, 332, 36, w - 220, SC.INK, "strong")
	SC._fit_text(ops, Loc.t("ohi_card_count") % [int(sm["answered"]), int(sm["total"])], w * 0.5, 368, 28, w - 220, Color(SC.INK, 0.85), "body")
	var y := 420.0
	var f: Font = SC._font("body")
	for r: Dictionary in sm["rows"]:
		var theme := str(r["theme"])
		var line: String
		if (r["picked"] as Array).is_empty():
			line = Loc.t("ohi_card_note_only") if bool(r["has_note"]) else (Loc.t("ohi_card_skipped") if bool(r["skipped"]) else Loc.t("ohi_card_blank"))
		else:
			line = ", ".join(r["picked"])
		SC._text(ops, "[x] " + theme if not (r["picked"] as Array).is_empty() else "[ ] " + theme, 110, y, 30, SC.RED, "strong", "l")
		var size := SC._fit_size(f, line, 30, w - 260)
		SC._text(ops, line, 130, y + 40, size, SC.INK, "body", "l")
		y += 84.0
	# stamp (top right of the title block), a symbol as well as colour
	if bool(sm["stamp"]):
		SC._diamond(ops, Vector2(w - 140, 235), 58, SC.RED)
		SC._diamond(ops, Vector2(w - 140, 235), 44, SC.PAPER)
		SC._star(ops, Vector2(w - 140, 235), 28, SC.GOLD)
	# writing lines for the elder's own words
	SC._fit_text(ops, Loc.t("ohi_card_words"), w * 0.5, y + 14, 30, w - 220, SC.INDIGO, "strong")
	for i in 2:
		SC._rect(ops, Rect2(110, y + 70 + i * 54, w - 220, 3), Color(SC.INK, 0.6))
	return ops


## Every string drawn on the card (the tests check no free-text note is among them).
static func card_texts(sm: Dictionary) -> Array:
	return SC.texts(card_ops(sm))
