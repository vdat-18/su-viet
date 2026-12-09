extends RefCounted
## "Soan do": questions written by the players themselves. Pure static functions, headless-testable.
## Preload this file; it has no class_name:  const QP := preload("res://src/core/quiz_pack.gd")
## These questions are NEVER verified by the game and never mix with the official quiz / exam banks.
##
## Item:  {q: String, a: [String x3-4], c: int (index of the one right answer), e: String (optional explanation)}
## Code:  SVQ1.<raw length>.<check>.<payload>   (same idea as src/core/transfer.gd)
##   payload = base64url(deflate(JSON)), JSON = {"v": 1, "q": [[question, [answers], correct, explanation], ...]}
##   check   = first 8 hex digits of the SHA-256 of the JSON text
## Codes come from untrusted people. Importing never evaluates anything: the text is length-capped,
## decompressed with a fixed size cap, parsed as plain JSON and every item is rebuilt from scratch after
## a strict type / length check. Any bad item rejects the whole code.

const VERSION := 1
const TAG := "SVQ"
const MAX_ITEMS := 60
const MAX_CODE_CHARS := 60000   # whole pasted text
const MAX_RAW := 160000         # JSON bytes after decompression
const Q_MIN := 5
const Q_MAX := 200
const A_MIN := 3
const A_MAX := 4
const ANS_MAX := 80
const E_MAX := 300
const SAMPLES := "res://src/data/quiz_maker_samples.json"
const SAVE_KEY := "qm_items"

static var _samples: Array = []


# ---- text and item validation ------------------------------------------------------------------------

## Single-line clean text: control characters, newlines and invisible direction marks become/vanish, runs of
## spaces collapse, edges are trimmed.
static func clean_text(s: String) -> String:
	var out := ""
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 32 or c == 127 or (c >= 0x80 and c < 0xA0):
			out += " "
		elif c in [0x200B, 0x200C, 0x200D, 0x200E, 0x200F, 0xFEFF, 0x2028, 0x2029] or (c >= 0x202A and c <= 0x202E) or (c >= 0x2066 and c <= 0x2069):
			continue
		else:
			out += s.substr(i, 1)
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


static func _as_int(v: Variant) -> Variant:
	if v is int:
		return v
	if v is float and is_finite(v) and absf(v) < 1.0e9 and v == floorf(v):
		return int(v)
	return null


## Check one item. Returns {ok: bool, errs: [string keys], item: clean item (only when ok)}.
## raw may be any Variant (it can come from a pasted code). Error keys are UI string keys.
static func check_item(raw: Variant) -> Dictionary:
	var errs: Array = []
	if not (raw is Dictionary):
		return {"ok": false, "errs": ["qm_err_shape"], "item": {}}
	var d: Dictionary = raw
	if not (d.get("q") is String) or not (d.get("a") is Array) or _as_int(d.get("c")) == null:
		return {"ok": false, "errs": ["qm_err_shape"], "item": {}}
	if d.has("e") and not (d["e"] is String):
		return {"ok": false, "errs": ["qm_err_shape"], "item": {}}
	var arr: Array = d["a"]
	if arr.size() > A_MAX:
		return {"ok": false, "errs": ["qm_err_a_count"], "item": {}}
	var q := clean_text(d["q"])
	var e := clean_text(str(d.get("e", "")))
	var answers: Array = []
	for x in arr:
		if not (x is String):
			return {"ok": false, "errs": ["qm_err_shape"], "item": {}}
		answers.append(clean_text(x))
	var c: int = _as_int(d["c"])
	if q.length() < Q_MIN:
		errs.append("qm_err_q_short")
	if q.length() > Q_MAX:
		errs.append("qm_err_q_long")
	if answers.size() < A_MIN:
		errs.append("qm_err_a_count")
	var seen := {}
	var empty := false
	var longa := false
	var dup := false
	for a in answers:
		var s: String = a
		if s == "":
			empty = true
		if s.length() > ANS_MAX:
			longa = true
		var key := s.to_lower()
		if seen.has(key) and s != "":
			dup = true
		seen[key] = true
	if empty:
		errs.append("qm_err_a_empty")
	if longa:
		errs.append("qm_err_a_long")
	if dup:
		errs.append("qm_err_a_dup")
	if c < 0 or c >= answers.size():
		errs.append("qm_err_c_none")
	elif answers[c] == "":
		errs.append("qm_err_c_none")
	if e.length() > E_MAX:
		errs.append("qm_err_e_long")
	if not errs.is_empty():
		return {"ok": false, "errs": errs, "item": {}}
	return {"ok": true, "errs": [], "item": {"q": q, "a": answers, "c": c, "e": e}}


## Items from a Variant (the save). Invalid entries are dropped, at most MAX_ITEMS are kept.
static func clean_list(v: Variant) -> Array:
	var out: Array = []
	if not (v is Array):
		return out
	var seen := {}
	for x in v:
		if out.size() >= MAX_ITEMS:
			break
		var r := check_item(x)
		if bool(r["ok"]) and not seen.has((r["item"]["q"] as String).to_lower()):
			seen[(r["item"]["q"] as String).to_lower()] = true
			out.append(r["item"])
	return out


static func has_question(items: Array, q: String) -> bool:
	var k := clean_text(q).to_lower()
	for it in items:
		if str(it["q"]).to_lower() == k:
			return true
	return false


## Merge: items from `extra` that are not already in `items` (same question text), up to MAX_ITEMS.
## Returns {items, added, skipped}.
static func merge(items: Array, extra: Array) -> Dictionary:
	var out: Array = items.duplicate(true)
	var added := 0
	var skipped := 0
	for it in extra:
		if out.size() >= MAX_ITEMS or has_question(out, str(it["q"])):
			skipped += 1
			continue
		out.append(it.duplicate(true))
		added += 1
	return {"items": out, "added": added, "skipped": skipped}


# ---- samples -----------------------------------------------------------------------------------------

## The 5 example questions in one language ("vi" or "en"). They are examples only.
static func samples(lang: String) -> Array:
	if _samples.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAMPLES))
		if p is Dictionary and (p as Dictionary).get("items") is Array:
			_samples = p["items"]
	var out: Array = []
	for s in _samples:
		if s is Dictionary and s.get(lang) is Dictionary:
			var r := check_item(s[lang])
			if bool(r["ok"]):
				out.append(r["item"])
	return out


# ---- play --------------------------------------------------------------------------------------------

static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## A play session: all items (or n of them) in random order, answers shuffled.
## Round: {src: index in items, q, opts: [string], ok: index of the right option, e}
static func session(items: Array, seed_value: int, n: int = 0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var idx: Array = []
	for i in items.size():
		idx.append(i)
	idx = shuffled(idx, rng)
	if n > 0:
		idx = idx.slice(0, mini(n, idx.size()))
	var out: Array = []
	for i in idx:
		var it: Dictionary = items[i]
		var order: Array = []
		for k in (it["a"] as Array).size():
			order.append(k)
		order = shuffled(order, rng)
		var opts: Array = []
		var ok := 0
		for pos in order.size():
			opts.append(it["a"][order[pos]])
			if int(order[pos]) == int(it["c"]):
				ok = pos
		out.append({"src": i, "q": it["q"], "opts": opts, "ok": ok, "e": it.get("e", "")})
	return out


# ---- share code --------------------------------------------------------------------------------------

## The text code for a set of items (only valid items travel, at most MAX_ITEMS). "" when nothing to share.
static func pack(items: Array) -> String:
	var rows: Array = []
	for it in clean_list(items):
		rows.append([it["q"], it["a"], it["c"], it["e"]])
	if rows.is_empty():
		return ""
	var raw := JSON.stringify({"v": VERSION, "q": rows}).to_utf8_buffer()
	var check := raw.get_string_from_utf8().sha256_text().substr(0, 8)
	var b64 := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	b64 = b64.replace("+", "-").replace("/", "_").replace("=", "")
	return "%s%d.%d.%s.%s" % [TAG, VERSION, raw.size(), check, b64]


## Read a pasted code. Returns {ok, err (UI string key), items}. Never raises, never evaluates.
static func unpack(code: String) -> Dictionary:
	var fail := func(key: String) -> Dictionary: return {"ok": false, "err": key, "items": []}
	if code.length() > MAX_CODE_CHARS + 4000:
		return fail.call("qm_err_toolong")
	var s := ""
	for i in code.length():
		var c := code.unicode_at(i)
		if not (c in [32, 9, 10, 13, 0xA0, 0x200B, 0xFEFF]):
			s += code.substr(i, 1)
			if s.length() > MAX_CODE_CHARS:
				return fail.call("qm_err_toolong")
	if s == "":
		return fail.call("qm_err_empty")
	if s.length() > MAX_CODE_CHARS:
		return fail.call("qm_err_toolong")
	var re := RegEx.create_from_string("^[A-Za-z0-9._-]+$")
	if re.search(s) == null:
		return fail.call("qm_err_format")
	var parts := s.split(".")
	if parts.size() != 4 or not parts[0].begins_with(TAG):
		return fail.call("qm_err_format")
	var ver := parts[0].substr(TAG.length())
	if not ver.is_valid_int():
		return fail.call("qm_err_format")
	if int(ver) != VERSION:
		return fail.call("qm_err_version" if int(ver) > VERSION else "qm_err_format")
	if not parts[1].is_valid_int() or parts[1].length() > 6:
		return fail.call("qm_err_format")
	var raw_len := int(parts[1])
	if raw_len < 2 or raw_len > MAX_RAW:
		return fail.call("qm_err_format")
	var check := parts[2].to_lower()
	if check.length() != 8 or not check.is_valid_hex_number():
		return fail.call("qm_err_format")
	var b64: String = parts[3].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var packed := Marshalls.base64_to_raw(b64)
	if packed.is_empty():
		return fail.call("qm_err_checksum")
	var raw := packed.decompress(raw_len, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_len:
		return fail.call("qm_err_checksum")
	var json_text := raw.get_string_from_utf8()
	if json_text.sha256_text().substr(0, 8) != check:
		return fail.call("qm_err_checksum")
	var parser := JSON.new()
	if parser.parse(json_text) != OK or not (parser.data is Dictionary):
		return fail.call("qm_err_data")
	var top: Dictionary = parser.data
	if _as_int(top.get("v")) != VERSION or not (top.get("q") is Array):
		return fail.call("qm_err_data")
	var rows: Array = top["q"]
	if rows.is_empty():
		return fail.call("qm_err_nodata")
	if rows.size() > MAX_ITEMS:
		return fail.call("qm_err_toomany")
	var items: Array = []
	for r in rows:
		if not (r is Array) or (r as Array).size() != 4:
			return fail.call("qm_err_data")
		var res := check_item({"q": r[0], "a": r[1], "c": r[2], "e": r[3]})
		if not bool(res["ok"]):
			return fail.call("qm_err_data")
		items.append(res["item"])
	return {"ok": true, "err": "", "items": items}
