extends RefCounted
## Progress transfer without accounts: "mã chuyển" (transfer code).
## Preload this file; it has no class_name.
##
## Code format:  SVT1.<raw length>.<check>.<payload>
##   payload = base64url(deflate(JSON)), JSON = {"v": 1, "p": {<progress fields>}}
##   check   = first 8 hex digits of the SHA-256 of the JSON text
## Only the fields listed in SPEC travel. Settings, nickname, class data and the parent PIN never do.
## Importing never executes anything: the text is decompressed with a fixed size cap, parsed as plain
## JSON, and every field is rebuilt from scratch after a strict type, range and size check.

const STRINGS := "res://src/data/ui/transfer.json"
const VERSION := 1
const TAG := "SVT"
const MAX_CODE_CHARS := 24000   # whole pasted text
const MAX_RAW := 65536          # JSON bytes after decompression
const MAX_ITEMS := 600          # entries of any array or dictionary
const MAX_ID := 64              # characters of any id
const MAX_INT := 100000000
const UNDO_KEY := "transfer_undo"  # previous progress, kept once so an import can be undone (never exported)

## key -> [kind, min, max]. Kinds: int, float, id, ids, flags, ints, quiz, qlog, srs.
const SPEC := {
	"codex": ["ids", 0, 0], "done": ["flags", 0, 0], "stars": ["ints", 0, 3], "seen": ["ids", 0, 0],
	"merit": ["int", 0, MAX_INT], "unlocks": ["ids", 0, 0], "weapon": ["id", 0, 0], "heat": ["int", 0, 1000],
	"perm": ["ints", 0, 100], "runs": ["int", 0, MAX_INT], "wins": ["int", 0, MAX_INT],
	"deaths": ["int", 0, MAX_INT], "kills": ["int", 0, MAX_INT], "play_seconds": ["float", 0, 1000000000],
	"tutor_questions": ["int", 0, MAX_INT], "quiz": ["quiz", 0, 0], "qlog": ["qlog", 0, 300],
	"daily_srs": ["srs", 0, 0], "badges": ["ids", 0, 0], "daily_streak": ["int", 0, 100000],
	"daily_total": ["int", 0, 100000], "daily_last": ["int", -100, 1000000], "endless_best": ["ints", 0, 100000],
	"seasons_done": ["ids", 0, 0], "jigsaw_best": ["ints", 0, 100000], "drum_best": ["int", 0, 1000],
	"stickers_got": ["ids", 0, 0], "stickers_placed": ["ids", 0, 0],
	"village": ["ids", 0, 0], "village_merit_peak": ["int", 0, 1000000], "river_best": ["int", 0, 100000], "quests_stamps": ["ids", 0, 0],
}

static var _strings: Dictionary = {}


static func text(key: String) -> String:
	if _strings.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
		if p is Dictionary:
			_strings = p
	return Loc.pick(_strings.get(key, key))


# ---- export

## The code for the progress on this device.
static func export_code() -> String:
	var p := {}
	for k: String in SPEC:
		var v: Variant = clean_field(k, Save.get_v(k))
		if v != null:
			p[k] = v
	var raw := JSON.stringify({"v": VERSION, "p": p}).to_utf8_buffer()
	var check := raw.get_string_from_utf8().sha256_text().substr(0, 8)
	var b64 := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	b64 = b64.replace("+", "-").replace("/", "_").replace("=", "")
	return "%s%d.%d.%s.%s" % [TAG, VERSION, raw.size(), check, b64]


# ---- import

## Check a pasted code. Returns {ok, err (strings key), data (clean fields), summary}.
static func decode(code: String) -> Dictionary:
	var fail := func(key: String) -> Dictionary: return {"ok": false, "err": key, "data": {}}
	var s := ""
	for ch in code:
		if not (ch in [" ", "\t", "\n", "\r", " ", "​", "﻿"]):
			s += ch
	if s == "":
		return fail.call("tr_err_empty")
	if s.length() > MAX_CODE_CHARS:
		return fail.call("tr_err_toolong")
	var re := RegEx.create_from_string("^[A-Za-z0-9._-]+$")
	if re.search(s) == null:
		return fail.call("tr_err_format")
	var parts := s.split(".")
	if parts.size() != 4 or not parts[0].begins_with(TAG):
		return fail.call("tr_err_format")
	var ver := parts[0].substr(TAG.length())
	if not ver.is_valid_int():
		return fail.call("tr_err_format")
	if int(ver) != VERSION:
		return fail.call("tr_err_version" if int(ver) > VERSION else "tr_err_format")
	if not parts[1].is_valid_int() or parts[1].length() > 6:
		return fail.call("tr_err_format")
	var raw_len := int(parts[1])
	if raw_len < 2 or raw_len > MAX_RAW:
		return fail.call("tr_err_format")
	var check := parts[2].to_lower()
	if check.length() != 8 or not check.is_valid_hex_number():
		return fail.call("tr_err_format")
	var b64: String = parts[3].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var packed := Marshalls.base64_to_raw(b64)
	if packed.is_empty():
		return fail.call("tr_err_checksum")
	var raw := packed.decompress(raw_len, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_len:
		return fail.call("tr_err_checksum")
	var json_text := raw.get_string_from_utf8()
	if json_text.sha256_text().substr(0, 8) != check:
		return fail.call("tr_err_checksum")
	var parser := JSON.new()
	if parser.parse(json_text) != OK or not (parser.data is Dictionary):
		return fail.call("tr_err_data")
	var top: Dictionary = parser.data
	if _as_int(top.get("v")) != VERSION or not (top.get("p") is Dictionary):
		return fail.call("tr_err_data")
	var src: Dictionary = top["p"]
	var out := {}
	for k: String in SPEC:   # fields not in SPEC are ignored, never copied
		if not src.has(k):
			continue
		var v: Variant = clean_field(k, src[k])
		if v == null:
			return fail.call("tr_err_data")
		out[k] = v
	if out.is_empty():
		return fail.call("tr_err_nodata")
	return {"ok": true, "err": "", "data": out, "summary": summary(out)}


## Replace the progress fields with a decoded code. The old progress is kept once for undo.
static func apply(data: Dictionary) -> void:
	Save.set_v(UNDO_KEY, export_code())
	var defaults: Dictionary = Save._defaults()
	for k: String in SPEC:
		if data.has(k):
			Save.set_v(k, data[k])
		elif defaults.has(k):
			Save.set_v(k, defaults[k])
		else:
			Save.d.erase(k)
	Save.save()


## The code kept before the last import, or "".
static func undo_code() -> String:
	var v: Variant = Save.get_v(UNDO_KEY, "")
	return v if v is String else ""


## Progress figures for a decoded data dictionary (or the live save when `data` is empty).
static func summary(data: Dictionary = {}) -> Dictionary:
	var src := data
	if src.is_empty():
		for k: String in SPEC:
			var v: Variant = clean_field(k, Save.get_v(k))
			if v != null:
				src[k] = v
	var stars := 0
	for n in (src.get("stars", {}) as Dictionary).values():
		stars += int(n)
	return {"done": (src.get("done", {}) as Dictionary).size(), "stars": stars,
		"codex": (src.get("codex", []) as Array).size(), "merit": int(src.get("merit", 0))}


# ---- validation

## A clean copy of one field, or null when it is not valid.
static func clean_field(key: String, v: Variant) -> Variant:
	var spec: Array = SPEC[key]
	var lo: int = spec[1]
	var hi: int = spec[2]
	match spec[0]:
		"int":
			var n: Variant = _as_int(v)
			return n if n != null and n >= lo and n <= hi else null
		"float":
			if (v is int or v is float) and is_finite(float(v)) and float(v) >= lo and float(v) <= hi:
				return float(v)
			return null
		"id":
			return v if _is_id(v) else null
		"ids":
			if not (v is Array) or (v as Array).size() > MAX_ITEMS:
				return null
			var a: Array = []
			for x in v:
				if not _is_id(x):
					return null
				if not a.has(x):
					a.append(x)
			return a
		"flags":
			if not (v is Dictionary) or (v as Dictionary).size() > MAX_ITEMS:
				return null
			var d := {}
			for k in v:
				if not _is_id(k) or v[k] != true:
					return null
				d[k] = true
			return d
		"ints":
			if not (v is Dictionary) or (v as Dictionary).size() > MAX_ITEMS:
				return null
			var d := {}
			for k in v:
				var n: Variant = _as_int(v[k])
				if not _is_id(k) or n == null or n < lo or n > hi:
					return null
				d[k] = n
			return d
		"quiz":
			if not (v is Dictionary) or (v as Dictionary).size() > MAX_ITEMS:
				return null
			var d := {}
			for k in v:
				var e: Variant = v[k]
				if not _is_id(k) or not (e is Dictionary):
					return null
				var r: Variant = _as_int(e.get("right"))
				var w: Variant = _as_int(e.get("wrong"))
				if r == null or w == null or r < 0 or w < 0 or r > MAX_INT or w > MAX_INT:
					return null
				d[k] = {"right": r, "wrong": w}
			return d
		"qlog":
			if not (v is Array) or (v as Array).size() > hi:
				return null
			var a: Array = []
			for e in v:
				if not (e is Dictionary) or not _is_id(e.get("q")) or not (e.get("ok") is bool):
					return null
				a.append({"q": e["q"], "ok": e["ok"]})
			return a
		"srs":
			if not (v is Dictionary) or (v as Dictionary).size() > MAX_ITEMS:
				return null
			var d := {}
			for k in v:
				var e: Variant = v[k]
				if not _is_id(k) or not (e is Dictionary):
					return null
				var st: Variant = _as_int(e.get("stage"))
				var due: Variant = _as_int(e.get("due"))
				if st == null or due == null or st < 0 or st > 5 or due < 0 or due > 10000000:
					return null
				d[k] = {"stage": st, "due": due}
			return d
	return null


## An int from an int or a whole-number float (JSON numbers come back as floats); otherwise null.
static func _as_int(v: Variant) -> Variant:
	if v is int:
		return v
	if v is float and is_finite(v) and absf(v) < 1.0e12 and v == floorf(v):
		return int(v)
	return null


static func _is_id(v: Variant) -> bool:
	if not (v is String):
		return false
	var s: String = v
	if s.length() < 1 or s.length() > MAX_ID:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c in [45, 46, 58, 64, 95]
		if not ok:
			return false
	return true
