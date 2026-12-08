extends Node
## Localization: Vietnamese + English, plus bilingual mode for learning English.

signal language_changed

var lang: String = "vi"
var bilingual: bool = true
var _ui: Dictionary = {}


func _ready() -> void:
	var f := FileAccess.open("res://src/data/ui.json", FileAccess.READ)
	if f:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			_ui = parsed
	# each feature keeps its own strings file, merged on top (docs/modules.md)
	for file in DirAccess.get_files_at("res://src/data/ui"):
		if not file.ends_with(".json"):
			continue
		var extra: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + file))
		if extra is Dictionary:
			_ui.merge(extra, true)


func set_language(l: String) -> void:
	lang = l
	language_changed.emit()


func other() -> String:
	return "en" if lang == "vi" else "vi"


## UI string by key. Falls back to the key itself so missing strings are visible.
func t(key: String) -> String:
	var e: Variant = _ui.get(key)
	if e is Dictionary:
		return str(e.get(lang, e.get("vi", key)))
	return key


## Pick text from a {vi, en} dictionary (data files).
func pick(d: Variant, l: String = "") -> String:
	if d is Dictionary:
		var use := l if l != "" else lang
		return str(d.get(use, d.get("vi", "")))
	return str(d)


## Primary text, plus the other language on a second line when bilingual mode is on.
func both(d: Variant) -> String:
	var a := pick(d)
	if bilingual and d is Dictionary:
		var b := pick(d, other())
		if b != "" and b != a:
			return a + "\n[i]" + b + "[/i]"
	return a


## Strip Vietnamese diacritics and lowercase (used by offline search).
static func fold(s: String) -> String:
	var map := {
		"à": "a", "á": "a", "ả": "a", "ã": "a", "ạ": "a", "ă": "a", "ằ": "a", "ắ": "a", "ẳ": "a", "ẵ": "a", "ặ": "a",
		"â": "a", "ầ": "a", "ấ": "a", "ẩ": "a", "ẫ": "a", "ậ": "a", "è": "e", "é": "e", "ẻ": "e", "ẽ": "e", "ẹ": "e",
		"ê": "e", "ề": "e", "ế": "e", "ể": "e", "ễ": "e", "ệ": "e", "ì": "i", "í": "i", "ỉ": "i", "ĩ": "i", "ị": "i",
		"ò": "o", "ó": "o", "ỏ": "o", "õ": "o", "ọ": "o", "ô": "o", "ồ": "o", "ố": "o", "ổ": "o", "ỗ": "o", "ộ": "o",
		"ơ": "o", "ờ": "o", "ớ": "o", "ở": "o", "ỡ": "o", "ợ": "o", "ù": "u", "ú": "u", "ủ": "u", "ũ": "u", "ụ": "u",
		"ư": "u", "ừ": "u", "ứ": "u", "ử": "u", "ữ": "u", "ự": "u", "ỳ": "y", "ý": "y", "ỷ": "y", "ỹ": "y", "ỵ": "y",
		"đ": "d",
	}
	var out := ""
	for ch in s.to_lower():
		out += map.get(ch, ch)
	return out
