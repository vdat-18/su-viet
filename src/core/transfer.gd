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
const MAX_ITEMS := 1500         # entries of any array or dictionary
const MAX_ID := 64              # characters of any id
const MAX_INT := 100000000
const UNDO_KEY := "transfer_undo"  # previous progress, kept once so an import can be undone (never exported)

## key -> [kind, min, max]. Kinds: int, float, id, ids, flags, ints, quiz, qlog, srs, mastery, marks.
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
	"secrets": ["ids", 0, 0], "mastery": ["mastery", 0, MAX_INT], "skill_marks": ["marks", 0, 0],
}
## Added after codes were already in use: a code without one leaves this device's value alone. Export always
## writes them (empty when unused), so a new code, and the undo code, replaces them like any other field.
const LATER := {"secrets": [], "mastery": {}, "skill_marks": {}}

## Per-game results travel too, in one extra field "x" (older games ignore it, older codes simply lack it):
## any save key named <prefix>_stars or <prefix>_best holding an int or a flat {id: int} dictionary.
const EXTRA_RE := "^[a-z0-9_]{1,40}_(stars|best)$"
const MAX_EXTRA_KEYS := 200
const MAX_EXTRA_ITEMS := 200
## Keys that never travel on purpose (settings, identity, PINs, class data, screen-time, internal).
const NEVER := ["lang", "bilingual", "music", "sfx", "voice", "shake", "assist", "touch", "nickname", "class_code",
	"teacher_pin", "parent_pin", "proxy_url", "ai_enabled", "class_lesson", "class_nick", "class_results", "class_watch",
	"teacher_lesson", "teacher_lesson_sel", "teacher_lesson_story", "teacher_import", "transfer_undo", "unlock_all",
	"pt_limit", "pt_day", "pt_seconds", "hub_open", "hub_recent", "big_text", "text_scale", "high_contrast", "low_fx",
	"auto_attack", "battle_3d"]

## Per-game keys known to hold a {id: int} dictionary (a brand-new key may arrive as a dictionary only for these;
## any other new key must be a plain int). Found by reading how the screens use them.
const DICT_EXTRAS := ["br_best", "bc_stars", "shape_stars", "jigsaw_best", "endless_best", "crossbow_best", "crossbow_stars",
	"dk_best", "env_best", "kq_best", "hc_best", "tch_best", "tp_best", "tun_best", "mu_stars", "tdn_best", "dk_stars",
	"env_stars", "bch_best", "bch_stars", "eth_best", "kq_stars", "hc_stars", "tun_stars", "pot_best", "m3_stars", "hnb_region_stars"]

static var _strings: Dictionary = {}
static var _re_extra: RegEx = null
## Filled by export_code(): {"extras": n, "dropped": [keys that did not fit or were invalid]}.
static var last_export: Dictionary = {"extras": 0, "dropped": []}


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
	var dropped: Array = []
	for k: String in SPEC:
		var v: Variant = clean_field(k, Save.get_v(k, LATER.get(k)))
		if v != null:
			p[k] = v
		elif Save.d.has(k) and Save.d[k] != Save._defaults().get(k):
			dropped.append(k)  # present but invalid or over a limit: say so instead of losing it silently
	var x := _extras()
	var code := _build(p, x)
	if x.size() > 0 and (code.length() > MAX_CODE_CHARS or code.length() > MAX_RAW):
		dropped.append_array(x.keys())  # too big with the per-game results: fall back to the core fields
		x = {}
		code = _build(p, x)
	last_export = {"extras": x.size(), "dropped": dropped}
	return code


static func _build(p: Dictionary, x: Dictionary) -> String:
	var body := {"v": VERSION, "p": p}
	if not x.is_empty():
		body["x"] = x
	var raw := JSON.stringify(body).to_utf8_buffer()
	var check := raw.get_string_from_utf8().sha256_text().substr(0, 8)
	var b64 := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	b64 = b64.replace("+", "-").replace("/", "_").replace("=", "")
	return "%s%d.%d.%s.%s" % [TAG, VERSION, raw.size(), check, b64]


## Per-game results of this device that pass the strict check.
static func _extras() -> Dictionary:
	var out := {}
	for k in Save.d:
		if k is String and not SPEC.has(k):
			var ev: Variant = clean_extra(k, Save.d[k])
			if ev != null:
				out[k] = ev
		if out.size() >= MAX_EXTRA_KEYS:
			break
	return out


## A clean copy of one per-game result (int, or flat dictionary id -> int), or null.
static func clean_extra(key: String, v: Variant) -> Variant:
	if _re_extra == null:
		_re_extra = RegEx.create_from_string(EXTRA_RE)
	if _re_extra.search(key) == null:
		return null
	var n: Variant = _as_int(v)
	if n != null:
		return n if n >= -1 and n <= MAX_INT else null
	if v is Dictionary and (v as Dictionary).size() <= MAX_EXTRA_ITEMS:
		var d := {}
		for k in v:
			var e: Variant = _as_int(v[k])
			if not _is_id(k) or e == null or e < -1 or e > MAX_INT:
				return null
			d[k] = e
		return d
	return null


## Save keys that a code does not carry (so the screen can warn). Sorted.
static func not_carried() -> Array:
	var out: Array = []
	for k in Save.d:
		if not (k is String) or SPEC.has(k) or NEVER.has(k):
			continue
		if clean_extra(k, Save.d[k]) != null:
			continue
		out.append(k)
	out.sort()
	return out


## One localized line to show next to the code: how many things the code leaves behind, plus any field
## that was too large. Empty when nothing is left behind. Call after export_code().
static func warning_text() -> String:
	var parts: Array = []
	var n := not_carried().size()
	if n > 0:
		parts.append(Loc.t("ss_transfer_warn") % n)
	var dr: Array = last_export.get("dropped", [])
	if not dr.is_empty():
		parts.append(Loc.t("ss_transfer_dropped") % ", ".join(dr.slice(0, 6)))
	return "\n".join(parts)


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
	var extra := {}
	if top.get("x") is Dictionary:  # per-game results: invalid entries are skipped, never fatal
		for k in (top["x"] as Dictionary):
			if extra.size() >= MAX_EXTRA_KEYS:
				break
			var ev: Variant = clean_extra(str(k), (top["x"] as Dictionary)[k]) if k is String else null
			if ev != null and not SPEC.has(k):
				extra[k] = ev
	if out.is_empty() and extra.is_empty():
		return fail.call("tr_err_nodata")
	if not extra.is_empty():
		out["x"] = extra
	return {"ok": true, "err": "", "data": out, "summary": summary(out)}


## Replace the progress fields with a decoded code. The old progress is kept once for undo.
static func apply(data: Dictionary) -> void:
	Save.set_v(UNDO_KEY, export_code())
	var defaults: Dictionary = Save._defaults()
	for k: String in SPEC:
		if data.has(k):
			Save.set_v(k, data[k])
		elif LATER.has(k):
			continue
		elif defaults.has(k):
			Save.set_v(k, defaults[k])
		else:
			Save.d.erase(k)
	if data.get("x") is Dictionary:  # per-game results: set the ones in the code, leave the rest alone
		for k in (data["x"] as Dictionary):
			var nv: Variant = data["x"][k]
			if Save.d.has(k):
				var ov: Variant = Save.d[k]
				if (ov is Dictionary) != (nv is Dictionary) or (ov is int or ov is float) != (nv is int or nv is float):
					continue  # never change a key's type: a screen does int(Save.get_v(...)) on it
			elif not (nv is int or (nv is Dictionary and DICT_EXTRAS.has(k))):
				continue  # a new key: a plain int, or a dictionary only for keys known to hold one
			Save.set_v(k, nv)
	Save._repair(Save.d)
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
		"mastery":
			if not (v is Dictionary) or (v as Dictionary).size() > MAX_ITEMS:
				return null
			var d := {}
			for k in v:
				var e: Variant = v[k]
				if not _is_id(k) or not (e is Dictionary):
					return null
				var rec := {}
				for f: String in ["wins", "combo", "dodges"]:
					var n: Variant = _as_int(e.get(f, 0))
					if n == null or n < lo or n > hi:
						return null
					rec[f] = n
				d[k] = rec
			return d
		"marks":
			if not (v is Dictionary) or (v as Dictionary).size() > MAX_ITEMS:
				return null
			var d := {}
			for k in v:
				var list: Variant = clean_field("secrets", v[k])  # a list of ids
				if not _is_id(k) or list == null:
					return null
				d[k] = list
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
