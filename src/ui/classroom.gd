extends Control
## Classroom mode, fully offline: no accounts, no server, nothing leaves the device.
## The teacher makes a short "lesson code" (which episodes, which options); students type it in,
## play, and get a short "result code" per episode that they show or read to the teacher.
## Codes are Crockford base32 (no I, L, O, U) with a 10-bit checksum so typos are caught.
## Screens here: "join" (type the lesson code + nickname), "class" (the lesson's episodes) and
## "mine" (the student's result codes). The teacher side lives in teacher.gd and uses the codec below.

const Learn := preload("res://src/core/learn.gd")

const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LESSON_VER := 1
const RESULT_VER := 1
const NICK_MAX := 8
const MAX_Q := 16  # wrong-answer bits per episode in a result code
## Episode order inside codes. APPEND-ONLY: never reorder or remove ids, or codes already written
## on a board would point to other episodes. New episodes not listed here are appended automatically
## (in index.json order), but add them here too once they are final.
const CODE_ORDER := [
	"ep01_hongbang", "ep02_aduongvuong", "ep03_trieuda", "ep04_haibatrung", "ep05_batrieu",
	"ep06_lynamde", "ep07_maithucloan_phunghung", "ep08_khuc", "ep10_duongdinhnghe931", "ep11_bachdang938",
	"ep12_dinhbolinh", "ep13_lehoan981", "ep14_lythaito1010", "ep15_lythuongkiet1077", "ep16_diephong_mongnguyen",
	"ep17_bachdang1288", "ep17b_nhaho1400", "ep18_lamson1418", "ep19_lethanhtong", "ep19b_trinhnguyen",
	"ep20_taysonraygam", "ep21_quangtrung1789", "ep22_phapxamluoc1858", "ep23_yeunuoc_dautranh", "ep23b_1930",
	"ep24_cachmang1945", "ep25_dienbienphu1954", "ep25b_1954_1973", "ep26_thongnhat1975", "ep27_doimoi1986",
]

var args: Dictionary = {}


func _ready() -> void:
	ensure_strings()
	if OS.get_cmdline_user_args().has("--classroom-test"):
		_self_test()
		return
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--demo-class"):  # dev screenshots: a pretend lesson, restored on exit
		_demo()
	var mode: String = str(args.get("mode", "class" if Save.in_class() else "join"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
	match mode:
		"mine":
			_mine()
		"class":
			if Save.in_class():
				_class_view()
			else:
				_join()
		_:
			_join()


func _demo() -> void:
	demo_state(self)


## dev screenshots only: put Save into a pretend lesson with two results; the real values come back
## (and are saved again) when `node` leaves the tree.
static func demo_state(node: Node) -> void:
	var keep: Dictionary = {}
	for k in ["class_lesson", "class_nick", "class_results", "class_watch"]:
		keep[k] = Save.d.get(k)
	var ids: Array = []
	for ep in Data.episodes.slice(0, 5):
		ids.append(str(ep["id"]))
	var code := encode_lesson(ids, true)
	Save.d["class_lesson"] = code
	Save.d["class_nick"] = "LAN3"
	var res: Array = []
	for i in 2:
		var r := {"win": true, "watched": false, "stars": 3 - i, "right": 3 - i, "total": 3}
		var e := r.duplicate()
		e["code"] = encode_result("LAN3", code, ids[i], r)
		e["lesson"] = code
		e["ep"] = ids[i]
		res.append(e)
	Save.d["class_results"] = res
	node.tree_exiting.connect(func():
		for k in keep:
			Save.d[k] = keep[k]
		Save.save())


# ---------------------------------------------------------------- strings

## Loc is meant to merge src/data/ui/*.json itself; until it does, merge ours so keys never show raw.
static func ensure_strings() -> void:
	if Loc.t("cl_join_btn") != "cl_join_btn":
		return
	var f := FileAccess.open("res://src/data/ui/classroom.json", FileAccess.READ)
	if f == null:
		return
	var p: Variant = JSON.parse_string(f.get_as_text())
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


# ---------------------------------------------------------------- codec helpers

static func code_order() -> Array:
	var out: Array = CODE_ORDER.duplicate()
	for ep in Data.episodes:
		if not out.has(str(ep["id"])):
			out.append(str(ep["id"]))
	return out


static func _push(bits: Array, v: int, n: int) -> void:
	for i in range(n - 1, -1, -1):
		bits.append((v >> i) & 1)


static func _take(bits: Array, pos: int, n: int) -> int:
	var v := 0
	for i in n:
		v = (v << 1) | int(bits[pos + i])
	return v


static func _to_chars(bits: Array) -> String:
	var b := bits.duplicate()
	while b.size() % 5 != 0:
		b.append(0)
	var s := ""
	for i in range(0, b.size(), 5):
		s += ALPHABET[_take(b, i, 5)]
	return s


## Empty array when a character is not in the alphabet.
static func _to_bits(s: String) -> Array:
	var bits: Array = []
	for ch in s:
		var v := ALPHABET.find(ch)
		if v < 0:
			return []
		_push(bits, v, 5)
	return bits


## Upper-case, drop separators, and fix the look-alike letters children often type (O->0, I/L->1).
static func normalize(s: String) -> String:
	var out := ""
	for ch in s.strip_edges().to_upper():
		if ch == "O":
			out += "0"
		elif ch == "I" or ch == "L":
			out += "1"
		elif not " -_.\t".contains(ch):
			out += ch
	return out


static func _hash(s: String) -> int:  # FNV-1a, 32 bit
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h


## Two base32 characters (10 bits) of checksum.
static func _check(s: String) -> String:
	var h := _hash(s)
	var v := (h ^ (h >> 10) ^ (h >> 20)) & 1023
	return ALPHABET[v >> 5] + ALPHABET[v & 31]


static func _group(s: String, n: int) -> String:
	var parts := PackedStringArray()
	for i in range(0, s.length(), n):
		parts.append(s.substr(i, n))
	return "-".join(parts)


## A nickname as it appears in codes: no diacritics, A-Z and 0-9 only, at most NICK_MAX.
static func clean_nick(s: String) -> String:
	var f := Loc.fold(s).to_upper()
	var out := ""
	for ch in f:
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out.left(NICK_MAX)


# ---------------------------------------------------------------- lesson codes
# bits: version(3) options(2: bit0 = story-only allowed) length(7) mask(length, in code order), then checksum

static func encode_lesson(ids: Array, story_ok: bool) -> String:
	var order := code_order()
	var last := -1
	for id in ids:
		last = maxi(last, order.find(str(id)))
	if last < 0 or last > 126:
		return ""
	var bits: Array = []
	_push(bits, LESSON_VER, 3)
	_push(bits, 1 if story_ok else 0, 2)
	_push(bits, last + 1, 7)
	for i in last + 1:
		bits.append(1 if ids.has(order[i]) else 0)
	var body := _to_chars(bits)
	return "SV-" + _group(body + _check("L" + body), 4)


## {ok, code (canonical), ids (timeline order), story_ok} or {ok: false}.
static func decode_lesson(text: String) -> Dictionary:
	var s := normalize(text)
	if s.begins_with("SV"):
		var r := _decode_lesson_body(s.substr(2))
		if r["ok"]:
			return r
	return _decode_lesson_body(s)


static func _decode_lesson_body(s: String) -> Dictionary:
	var bad := {"ok": false}
	if s.length() < 4:
		return bad
	var body := s.left(s.length() - 2)
	if _check("L" + body) != s.right(2):
		return bad
	var bits := _to_bits(body)
	if bits.size() < 12 or _take(bits, 0, 3) != LESSON_VER:
		return bad
	var opts := _take(bits, 3, 2)
	var n := _take(bits, 5, 7)
	var pad := bits.size() - 12 - n
	if n < 1 or pad < 0 or pad >= 5 or (pad > 0 and _take(bits, 12 + n, pad) != 0):
		return bad
	var order := code_order()
	if n > order.size():
		return bad
	var picked: Array = []
	for i in n:
		if bits[12 + i] == 1:
			if not Data.episode_by_id.has(order[i]):
				return bad
			picked.append(order[i])
	if picked.is_empty():
		return bad
	var ids: Array = []
	for ep in Data.episodes:  # always show in timeline order
		if picked.has(str(ep["id"])):
			ids.append(str(ep["id"]))
	return {"ok": true, "code": "SV-" + _group(s, 4), "ids": ids, "story_ok": (opts & 1) == 1}


## 8-bit tag of a lesson code, stored in result codes so the teacher sees which lesson a result is from.
static func lesson_tag(code: String) -> int:
	var l := decode_lesson(code)
	if not l["ok"]:
		return -1
	return _hash("T" + normalize(str(l["code"]))) & 255


# ---------------------------------------------------------------- result codes
# "NICK-XXXXX-XXXXX": the nickname stays readable; the body holds
# version(2) episode(6) win(1) watched(1) stars(2) right(4) total(4) lesson tag(8) wrong-question mask(q)
# and a checksum over nickname + body.

static func _ep_questions(ep_id: String) -> Array:
	var out: Array = []
	for q in Data.questions_for(ep_id):
		out.append(str(q["id"]))
	return out.slice(0, MAX_Q)


## r: {win, watched, stars, right, total, wrong: Array of question ids}
static func encode_result(nick: String, lesson_code: String, ep_id: String, r: Dictionary) -> String:
	var n := clean_nick(nick)
	var idx := code_order().find(ep_id)
	var tag := lesson_tag(lesson_code)
	if n.length() < 2 or idx < 0 or idx > 63 or tag < 0:
		return ""
	var total := clampi(int(r.get("total", 0)), 0, 15)
	var right := clampi(int(r.get("right", 0)), 0, total)
	var bits: Array = []
	_push(bits, RESULT_VER, 2)
	_push(bits, idx, 6)
	_push(bits, 1 if bool(r.get("win", false)) else 0, 1)
	_push(bits, 1 if bool(r.get("watched", false)) else 0, 1)
	_push(bits, clampi(int(r.get("stars", 0)), 0, 3), 2)
	_push(bits, right, 4)
	_push(bits, total, 4)
	_push(bits, tag, 8)
	var wrong: Array = r.get("wrong", [])
	for qid in _ep_questions(ep_id):
		bits.append(1 if wrong.has(qid) else 0)
	var body := _to_chars(bits)
	return n + "-" + _group(body + _check("R" + n + "|" + body), 5)


## {ok, nick, ep, win, watched, stars, right, total, tag, wrong} or {ok: false}. Never crashes on junk.
static func decode_result(line: String) -> Dictionary:
	var bad := {"ok": false}
	var t := line.strip_edges().replace("\t", " ")
	var cut := -1
	for i in t.length():
		if t[i] == "-" or t[i] == " ":
			cut = i
			break
	if cut < 2:
		return bad
	var nick := t.left(cut).to_upper()
	if clean_nick(nick) != nick:
		return bad
	var s := normalize(t.substr(cut + 1))
	if s.length() < 4:
		return bad
	var body := s.left(s.length() - 2)
	if _check("R" + nick + "|" + body) != s.right(2):
		return bad
	var bits := _to_bits(body)
	if bits.size() < 28 or _take(bits, 0, 2) != RESULT_VER:
		return bad
	var order := code_order()
	var idx := _take(bits, 2, 6)
	if idx >= order.size() or not Data.episode_by_id.has(order[idx]):
		return bad
	var ep_id: String = order[idx]
	var qs := _ep_questions(ep_id)
	var pad := bits.size() - 28 - qs.size()
	if pad < 0 or pad >= 5 or (pad > 0 and _take(bits, 28 + qs.size(), pad) != 0):
		return bad
	var right := _take(bits, 12, 4)
	var total := _take(bits, 16, 4)
	if right > total:
		return bad
	var wrong: Array = []
	for i in qs.size():
		if bits[28 + i] == 1:
			wrong.append(qs[i])
	return {"ok": true, "nick": nick, "ep": ep_id, "win": bits[8] == 1, "watched": bits[9] == 1,
		"stars": _take(bits, 10, 2), "right": right, "total": total, "tag": _take(bits, 20, 8), "wrong": wrong,
		"code": nick + "-" + _group(s, 5)}


# ---------------------------------------------------------------- making results on the student side

## The lesson the student is in, or {ok: false}.
static func current_lesson() -> Dictionary:
	if not Save.in_class():
		return {"ok": false}
	return decode_lesson(str(Save.get_v("class_lesson", "")))


## Called by results.gd after a battle. Returns the stored entry, or {} when not in class or not a lesson episode.
static func result_for_run(res: Dictionary) -> Dictionary:
	var ep_id := str(res.get("episode", ""))
	var lesson := current_lesson()
	if not lesson["ok"] or not (lesson["ids"] as Array).has(ep_id):
		return {}
	# The last quiz_total answers in the quiz log are this battle's (run.gd logs every answer).
	var total := int(res.get("quiz_total", 0))
	var log: Array = Save.get_v("qlog", [])
	var mine := _ep_questions(ep_id)
	var wrong: Array = []
	for i in mini(total, log.size()):
		var e: Dictionary = log[log.size() - 1 - i]
		if not bool(e.get("ok", true)) and mine.has(str(e.get("q", ""))) and not wrong.has(str(e["q"])):
			wrong.append(str(e["q"]))
	var r := {"win": bool(res.get("win", false)), "watched": false, "stars": int(res.get("stars", 0)),
		"right": int(res.get("quiz_right", 0)), "total": total, "wrong": wrong}
	return _store(ep_id, lesson, r)


static func _store(ep_id: String, lesson: Dictionary, r: Dictionary) -> Dictionary:
	var code := encode_result(str(Save.get_v("class_nick", "")), str(lesson["code"]), ep_id, r)
	if code == "":
		return {}
	var entry := {"code": code, "lesson": lesson["code"], "ep": ep_id, "win": r["win"], "watched": r["watched"],
		"stars": r["stars"], "right": mini(int(r["right"]), 15), "total": mini(int(r["total"]), 15)}
	Save.add_class_result(entry)
	return entry


# ---------------------------------------------------------------- CSV (shared with teacher.gd)

static func csv_line(cells: Array) -> String:
	var out := PackedStringArray()
	for c in cells:
		var s := str(c)
		if s.contains(",") or s.contains("\"") or s.contains("\n"):
			s = "\"" + s.replace("\"", "\"\"") + "\""
		out.append(s)
	return ",".join(out) + "\r\n"


## Web: the browser downloads the file. Desktop: written to user:// and the real path is returned.
static func deliver(file_name: String, text: String) -> String:
	var bytes := ("﻿" + text).to_utf8_buffer()  # BOM so Excel reads Vietnamese correctly
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, file_name, "text/csv")
		return Loc.t("t_downloaded") + ": " + file_name
	var path := "user://" + file_name
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "! " + path
	f.store_buffer(bytes)
	return Loc.t("t_saved_to") + ": " + ProjectSettings.globalize_path(path)


static func stars_text(n: int) -> String:
	var st := ""
	for i in 3:
		st += "*" if i < n else "-"
	return "[%s]" % st


# ---------------------------------------------------------------- screens

func _join() -> void:
	var content := UI.page(self, Loc.t("cl_join_title"), "menu")
	var c := CenterContainer.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(700, 0)
	c.add_child(UI.panel(vb))
	vb.add_child(UI.label(Loc.t("cl_lesson_code"), 24, UI.INDIGO))
	var code_le := _big_edit("SV-XXXX-XX", 24)
	code_le.text = str(args.get("code", ""))
	vb.add_child(code_le)
	vb.add_child(UI.label(Loc.t("cl_nick"), 24, UI.INDIGO))
	var nick_le := _big_edit("LAN3", 12)
	nick_le.text = clean_nick(str(Save.get_v("class_nick", "")))
	vb.add_child(nick_le)
	var prev := UI.label("", 20, UI.GREEN)
	vb.add_child(prev)
	var upd := func(t: String): prev.text = "%s: %s" % [Loc.t("cl_nick_preview"), clean_nick(t) if clean_nick(t) != "" else "-"]
	upd.call(nick_le.text)
	nick_le.text_changed.connect(upd)
	vb.add_child(UI.label(Loc.t("cl_nick_hint"), 18, Color(UI.INK, 0.8)))
	var msg := UI.label("", 20, UI.RED)
	vb.add_child(msg)
	var go := func():
		var l := decode_lesson(code_le.text)
		if not l["ok"]:
			msg.text = Loc.t("cl_bad_code")
			return
		var n := clean_nick(nick_le.text)
		if n.length() < 2:
			msg.text = Loc.t("cl_bad_nick")
			return
		Save.set_v("class_lesson", l["code"])
		Save.set_v("class_nick", n)
		Save.set_v("class_watch", "")
		Save.save()
		Fx.goto("classroom", {"mode": "class"})
	code_le.text_submitted.connect(func(_t): nick_le.grab_focus())
	nick_le.text_submitted.connect(func(_t): go.call())
	_mode_line(vb)
	vb.add_child(UI.button(Loc.t("cl_enter"), go, Vector2(0, 64)))
	vb.add_child(UI.label(Loc.t("cl_privacy"), 17, Color(UI.INK, 0.65), HORIZONTAL_ALIGNMENT_CENTER))
	if not (Save.get_v("class_results", []) as Array).is_empty():  # codes stay reachable after leaving a class
		vb.add_child(UI.button(Loc.t("cl_my_results"), func(): Fx.goto("classroom", {"mode": "mine"}), Vector2(0, 50)))


## Lessons are always "Chơi và học" (learn.gd locks it). Told in one line to someone who normally just plays.
func _mode_line(box: Control) -> void:
	if Learn.on({}, {Learn.KEY: Save.get_v(Learn.KEY, true)}):  # their own choice, without the class lock
		return
	var l := UI.label(Loc.t("learn_locked"), 20, UI.GREEN)
	l.name = "ModeLine"
	box.add_child(l)


func _big_edit(placeholder: String, max_len: int) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.max_length = max_len
	le.custom_minimum_size = Vector2(0, 66)
	le.add_theme_font_size_override("font_size", 34)
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	return le


func _class_view() -> void:
	var lesson := current_lesson()
	if not lesson["ok"]:  # stored code no longer valid (e.g. data changed): ask again
		Save.set_v("class_lesson", "")
		_join()
		return
	var content := UI.page(self, Loc.t("cl_title"), "menu")
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	content.add_child(bar)
	var info := UI.label("%s: %s     %s: %s" % [Loc.t("cl_lesson"), lesson["code"], Loc.t("cl_nick"), Save.get_v("class_nick", "")], 24, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(info)
	bar.add_child(UI.button(Loc.t("cl_my_results"), func(): Fx.goto("classroom", {"mode": "mine"}), Vector2(220, 52)))
	bar.add_child(UI.button(Loc.t("cl_leave"), _leave, Vector2(170, 52)))
	content.add_child(UI.label(Loc.t("cl_intro"), 20))
	_mode_line(content)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	sc.add_child(grid)
	var n := 1
	for id in lesson["ids"]:
		grid.add_child(_card(Data.episode(id), n, bool(lesson["story_ok"]), str(lesson["code"])))
		n += 1
	# Story-only flow ends back here (story.gd -> timeline -> class view): turn it into a result code.
	var w := str(Save.get_v("class_watch", ""))
	if w != "":
		Save.set_v("class_watch", "")
		if (lesson["ids"] as Array).has(w):
			var e := _store(w, lesson, {"win": false, "watched": true, "stars": 0, "right": 0, "total": 0, "wrong": []})
			if not e.is_empty():
				_popup(e)


func _card(ep: Dictionary, n: int, story_ok: bool, lesson_code: String) -> Control:
	var id := str(ep["id"])
	var best := -1  # -1 none, 0 watched/lost, 1..3 stars
	var won := false
	var watched := false
	for r in Save.get_v("class_results", []):
		if str(r.get("lesson", "")) == lesson_code and str(r.get("ep", "")) == id:
			best = maxi(best, int(r.get("stars", 0)))
			won = won or bool(r.get("win", false))
			watched = watched or bool(r.get("watched", false))
	var pn := PanelContainer.new()
	pn.custom_minimum_size = Vector2(285, 0)
	pn.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.GREEN if won else UI.RED, 14, 4, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pn.add_child(vb)
	var img := UI.tex_rect(str(ep.get("art", {}).get("card", "title")))
	img.custom_minimum_size = Vector2(0, 86)
	vb.add_child(img)
	vb.add_child(UI.label("%d.  %s" % [n, Loc.pick(ep.get("year", ""))], 20, UI.RED))
	var t := UI.label(Loc.pick(ep.get("title", "")), 20)
	t.custom_minimum_size = Vector2(255, 52)
	vb.add_child(t)
	var status := Loc.t("cl_not_played")
	if won:
		status = stars_text(best)
	elif watched:
		status = Loc.t("cl_watched")
	elif best >= 0:
		status = Loc.t("cl_res_lose")
	vb.add_child(UI.label(status, 20, UI.GREEN if won else Color(UI.INK, 0.65)))
	vb.add_child(UI.button(Loc.t("cl_play"), func():
		Save.set_v("class_watch", "")
		Fx.goto("story", {"episode": id, "beats": "intro", "then": "run"}), Vector2(0, 52)))
	if story_ok:
		vb.add_child(UI.button(Loc.t("cl_watch"), func():
			Save.set_v("class_watch", id)  # read back by the class view when the story ends
			Fx.goto("story", {"episode": id, "beats": "intro", "then": "watch"}), Vector2(0, 46)))
	return pn


func _leave() -> void:
	Save.set_v("class_lesson", "")
	Save.set_v("class_watch", "")
	Save.save()
	Fx.goto("menu")


func _mine() -> void:
	var content := UI.page(self, Loc.t("cl_my_results"), "classroom" if Save.in_class() else "menu", {"mode": "class"})
	content.add_child(UI.label(Loc.t("cl_result_hint"), 20))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	var list: Array = (Save.get_v("class_results", []) as Array).duplicate()
	list.reverse()  # newest first
	if list.is_empty():
		vb.add_child(UI.label(Loc.t("cl_no_results"), 24, UI.INDIGO))
	for e in list:
		vb.add_child(_result_row(e))


func _result_row(e: Dictionary) -> Control:
	var ep := Data.episode(str(e.get("ep", "")))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	var pn := UI.panel(hb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(left)
	left.add_child(UI.label("%s  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], 20, UI.RED))
	left.add_child(UI.label(summary_line(e), 18))
	left.add_child(UI.label("%s: %s" % [Loc.t("cl_lesson"), e.get("lesson", "")], 15, Color(UI.INK, 0.6)))
	var code := UI.label(str(e.get("code", "")), 34, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
	code.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(code)
	hb.add_child(copy_button(str(e.get("code", ""))))
	return pn


static func summary_line(e: Dictionary) -> String:
	var kind := Loc.t("cl_res_watch") if bool(e.get("watched", false)) else (Loc.t("cl_res_win") if bool(e.get("win", false)) else Loc.t("cl_res_lose"))
	var s := kind
	if not bool(e.get("watched", false)):
		s += "   %s: %s   %s: %d/%d" % [Loc.t("cl_stars"), stars_text(int(e.get("stars", 0))), Loc.t("cl_quiz"), int(e.get("right", 0)), int(e.get("total", 0))]
	return s


static func copy_button(text: String) -> Button:
	var b := UI.button(Loc.t("cl_copy"), func(): pass, Vector2(150, 52))
	b.pressed.connect(func():
		DisplayServer.clipboard_set(text)
		b.text = Loc.t("cl_copied"))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## Big result-code panel; results.gd builds the same one with code_panel().
static func code_panel(e: Dictionary) -> PanelContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var pn := UI.card(vb)
	vb.add_child(UI.heading(Loc.t("cl_result_code"), UI.T_H3, UI.INDIGO))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)
	var code := UI.label(str(e.get("code", "")), 40, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := UI.box(Color(UI.GOLD, 0.0), UI.GOLD, 0, 0, 0)  # a gold stroke under the code
	line.border_width_bottom = 4
	code.add_theme_stylebox_override("normal", line)
	hb.add_child(code)
	hb.add_child(copy_button(str(e.get("code", ""))))
	vb.add_child(UI.label(Loc.t("cl_result_hint"), UI.T_CAPTION, UI.INK_SOFT))
	return pn


func _popup(e: Dictionary) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	UI.full(shade)
	add_child(shade)
	var c := CenterContainer.new()
	UI.full(c)
	shade.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(640, 0)
	c.add_child(UI.panel(vb))
	var ep := Data.episode(str(e["ep"]))
	vb.add_child(UI.label(Loc.pick(ep.get("title", "")) + " - " + Loc.t("cl_watched"), 24, UI.RED))
	vb.add_child(code_panel(e))
	vb.add_child(UI.button("OK", func(): shade.queue_free(), Vector2(0, 56)))


# ---------------------------------------------------------------- self test (headless)

func _self_test() -> void:
	var fails: Array = []
	var checks := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1938
	var all: Array = []
	for ep in Data.episodes:
		all.append(str(ep["id"]))
	# lesson round trips
	var samples: Array = [[all[0]], [all[all.size() - 1]], all.duplicate(), all.slice(0, 5)]
	for i in 60:
		var pick: Array = []
		for id in all:
			if rng.randf() < 0.25:
				pick.append(id)
		if not pick.is_empty():
			samples.append(pick)
	for pick in samples:
		for story in [true, false]:
			checks += 1
			var code := encode_lesson(pick, story)
			var d := decode_lesson(code)
			if not d["ok"] or d["ids"] != pick or d["story_ok"] != story or d["code"] != code:
				fails.append("lesson roundtrip %s -> %s" % [str(pick), code])
			# children type lower case, O for 0, l for 1, and forget the dashes
			checks += 1
			var sloppy := code.to_lower().replace("-", " ").replace("0", "o").replace("1", "l")
			if decode_lesson(sloppy).get("code", "") != code:
				fails.append("lesson sloppy %s" % sloppy)
			checks += 1
			if decode_lesson(code.substr(3)).get("code", "") != code:
				fails.append("lesson without SV- %s" % code)
	print("CLASSROOM sample lesson codes: ", encode_lesson(all.slice(0, 5), true), "  ", encode_lesson(all, false))
	# single-character typos must be rejected (10-bit checksum: allow a tiny miss rate)
	var tries := 0
	var passed := 0
	for pick in samples:
		var code := normalize(encode_lesson(pick, true))
		for k in 5:
			var p := rng.randi_range(2, code.length() - 1)
			var ch := ALPHABET[rng.randi_range(0, 31)]
			if ch == code[p]:
				continue
			tries += 1
			if decode_lesson(code.left(p) + ch + code.substr(p + 1))["ok"]:
				passed += 1
	checks += 1
	if float(passed) / float(maxi(tries, 1)) > 0.02:
		fails.append("lesson typo acceptance too high %d/%d" % [passed, tries])
	# result round trips
	var lesson := encode_lesson(all.slice(0, 5), true)
	var other := encode_lesson(all.slice(5, 9), false)
	var nick_tries := 0
	var nick_passed := 0
	for i in 120:
		var ep_id: String = all[rng.randi_range(0, all.size() - 1)]
		var qs := _ep_questions(ep_id)
		var total := rng.randi_range(0, 15)
		var r := {"win": rng.randf() < 0.5, "watched": rng.randf() < 0.2, "stars": rng.randi_range(0, 3),
			"right": rng.randi_range(0, total), "total": total, "wrong": []}
		for q in qs:
			if rng.randf() < 0.3:
				r["wrong"].append(q)
		var nick: String = ["LAN", "minh2", "Đức Anh", "BAO", "hoa0"][i % 5]
		checks += 1
		var code := encode_result(nick, lesson, ep_id, r)
		var d := decode_result(code)
		var ok: bool = d["ok"] and d["nick"] == clean_nick(nick) and d["ep"] == ep_id and d["win"] == r["win"] \
			and d["watched"] == r["watched"] and d["stars"] == r["stars"] and d["right"] == r["right"] \
			and d["total"] == r["total"] and d["wrong"] == r["wrong"] and d["tag"] == lesson_tag(lesson) and d["code"] == code
		if not ok:
			fails.append("result roundtrip %s %s -> %s %s" % [ep_id, str(r), code, str(d)])
		checks += 1
		if decode_result(code.to_lower())["ok"] != true:
			fails.append("result lower case %s" % code)
		nick_tries += 1
		if decode_result("X" + code.substr(1))["ok"]:
			nick_passed += 1
		if i == 0:
			print("CLASSROOM sample result code: ", code)
	checks += 1
	if float(nick_passed) / float(maxi(nick_tries, 1)) > 0.02:
		fails.append("changed nicknames accepted %d/%d" % [nick_passed, nick_tries])
	checks += 1
	if lesson_tag(lesson) == lesson_tag(other) or lesson_tag(lesson) < 0:
		fails.append("lesson tags should differ for these two lessons")
	# junk never crashes and is never accepted
	for junk in ["", "   ", "hello", "SV-", "SV-0000-00", "A-B", "LAN-", "LAN-!!!!!-?????", "--", "LAN-ZZZZZ-ZZZZZ-ZZZZZ-ZZZZZ", "Đức-12345", "🙂-ABCDE"]:
		checks += 2
		if decode_lesson(junk)["ok"]:
			fails.append("lesson junk accepted: " + junk)
		if decode_result(junk)["ok"]:
			fails.append("result junk accepted: " + junk)
	checks += 1
	if encode_result("A", lesson, all[0], {}) != "" or encode_result("LAN", "bad", all[0], {}) != "":
		fails.append("encode_result should refuse a too-short nick or a bad lesson")
	checks += 1
	if csv_line(["a", "b,c", "say \"hi\""]) != "a,\"b,c\",\"say \"\"hi\"\"\"\r\n":
		fails.append("csv quoting")
	checks += 1
	if clean_nick("Đức Anh 123") != "DUCANH12":
		fails.append("clean_nick: " + clean_nick("Đức Anh 123"))
	for f in fails:
		print("CLASSROOM FAIL ", f)
	print("CLASSROOM TEST %s (%d checks, %d failed, typo accepted %d/%d)" % ["PASS" if fails.is_empty() else "FAIL", checks, fails.size(), passed, tries])
	get_tree().quit()
