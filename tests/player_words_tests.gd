extends SceneTree
## Text only: the short text of a long record (docs/ui/17-hai-che-do.md) and one way of calling the player.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/player_words_tests.gd --quit-after 3000

const MAX := 40
## Another session owns these files (2026-12): not checked here.
const SKIP := ["match_three.json", "word_chain.json", "comic_maker.json", "role_story.json", "bai_choi.json"]
## "em" that is not the player: brothers and sisters, children, and the pupils a teacher speaks of.
const KIN := "(anh em|chị em|trẻ em|em bé|em gái|em trai|em họ|em ruột|bọn em|chúng em|con em)"
const CLASS_KEYS := ["t_hardest", "t_wrong_n", "lsn_dq_retell", "lsn_dq_fiction", "lsn_dq_legend", "lsn_dq_obj"]
const HEDGES := {
	"vi": ["truyền thuyết", "tương truyền", "dân gian", "hư cấu", "tranh cãi", "tranh luận", "bàn", "khác nhau", "chưa", "không rõ", "không chắc", "ước", "một số", "còn mỏng"],
	"en": ["legend", "tradition", "fiction", "disputed", "debate", "discussed", "differ", "not", "unknown", "rough", "estimate", "some", "disagree", "never"]}

var _ok := 0
var _fail := 0


func _init() -> void:
	_shorts()
	_player()
	_own_voice()
	print("PLAYER WORDS: %d ok, %d fail" % [_ok, _fail])
	quit(1 if _fail > 0 else 0)


func _check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
	else:
		_fail += 1
		printerr("FAIL: " + what)


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _shorts() -> void:
	var num := RegEx.create_from_string("[0-9]+")
	var n := 0
	for f: String in DirAccess.get_files_at("res://src/data/episodes"):
		if not (f.begins_with("ep") and f.ends_with(".json")):
			continue
		for c: Dictionary in (_json("res://src/data/episodes/" + f) as Dictionary)["codex"]:
			if not c.has("short"):
				continue
			n += 1
			for lang: String in ["vi", "en"]:
				var s := str((c["short"] as Dictionary).get(lang, ""))
				var full := str(c["body"][lang])
				var where := "%s.%s: " % [c["id"], lang]
				_check(s != "" and s.split(" ", false).size() <= MAX, where + "%d words" % s.split(" ", false).size())
				_check(s.length() < full.length(), where + "not shorter than the record")
				var known: Array = num.search_all(full).map(func(m: RegExMatch): return m.get_string())
				for m: RegExMatch in num.search_all(s):
					_check(known.has(m.get_string()), where + m.get_string() + " is not in the record")
				if str(c["kind"]) != "true":
					_check((HEDGES[lang] as Array).any(func(w: String): return s.to_lower().contains(w)), where + "no word says that it is not plain fact")
	_check(n > 0, "no short texts found")


## A button or a shared line that the player says ("I", "my" in English) is "mình", not "bạn"; "đội bạn" is the other team.
func _own_voice() -> void:
	for at: Array in [["parent", "pt_rest"], ["grade", "gr_all"], ["share_card", "sc_caption"], ["crossroads", "cr_random"], ["heritage_passport", "hp_visit_btn"], ["home_province", "qe_btn_mark"]]:
		var s := str(_json("res://src/data/ui/%s.json" % at[0])[at[1]]["vi"])
		_check(s.to_lower().contains("mình") and not s.to_lower().contains("bạn"), "%s is said by the player: %s" % [at[1], s])
	var hp: Dictionary = _json("res://src/data/ui/heritage_passport.json")
	_check(str(hp["hp_intro"]["vi"]).contains(str(hp["hp_visit_btn"]["vi"])), "the passport names its button")
	var team := RegEx.create_from_string("(?i)đội bạn(?![\\p{L}])")
	for f: String in ["res://src/data/hero_match.json", "res://src/data/ui.json"]:
		_check(team.search(FileAccess.get_file_as_string(f)) == null, f + ": 'đội bạn' reads as the other team")
	_check(not str(_json("res://src/data/ui.json")["tutor_rules"]["vi"]).contains("đã duyệt"), "no card is approved yet")


## The interface says "bạn" to everyone.
func _player() -> void:
	var kin := RegEx.create_from_string("(?i)" + KIN)
	var em := RegEx.create_from_string("(?i)(?<![\\p{L}])em(?![\\p{L}])")
	_check(em.search("Chào em!") != null and em.search("xem đêm") == null, "the pattern")
	var files: Array = ["res://src/data/ui.json"]
	for f: String in DirAccess.get_files_at("res://src/data/ui"):
		if f.ends_with(".json") and not SKIP.has(f):
			files.append("res://src/data/ui/" + f)
	for path: String in files:
		var d: Dictionary = _json(path)
		for k: String in d:
			if not (d[k] is Dictionary) or CLASS_KEYS.has(k):
				continue
			var s := str((d[k] as Dictionary).get("vi", ""))
			_check(em.search(kin.sub(s, "", true)) == null, "%s %s calls the player em: %s" % [path.get_file(), k, s])
