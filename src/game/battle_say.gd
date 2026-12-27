extends RefCounted
## What the episode rules, side goal and events say during a battle. Static only:
##   const Say := preload("res://src/game/battle_say.gd")
## One message has up to three parts in its strings file (src/data/ui/*.json):
##   "<key>"       the order: at most 8 words in each language, shown at once (toast);
##   "<key>_note"  the fact, legend, lesson or longer game rule, with its truth label: never shown in the fight,
##                 kept by run.keep_fact() for the pause screen and the results;
##   "<key>_card"  a long note in at most 40 words, for the card after the wave (its "Read more" opens the note).
## Any part may be missing. tests/battle_words_tests.gd checks the lengths.
##
## The rules and the side goal also offer hud_text() (at most 8 words), hud_icon() (one of ICONS) and
## hud_ratio() (0 to 1 for a bar, -1 = no bar).

const NOTE := "_note"
const CARD := "_card"
const MAX_WORDS := 8
const ICONS: Array[String] = ["arrow", "boat", "cart", "clock", "elephant", "flag", "gate", "gun", "person",
	"rice", "scroll", "shield", "sprout", "stake", "sword", "tower", "wave"]


## Shows the order of `key` (with `args` for its % signs) and keeps its note.
static func tell(run, key: String, col: Color, args: Array = []) -> void:
	note(run, key)
	var s := Loc.t(key)
	if s != key and Fx.main:
		Fx.main.toast(s % args if not args.is_empty() else s, col)


## Keeps the note of `key` for the pause screen and the results; nothing is shown now.
static func note(run, key: String) -> void:
	var s := Loc.t(key + NOTE)
	if s == key + NOTE or run == null or not run.has_method("keep_fact"):
		return
	var kept: Variant = run.get("facts_kept")
	if not (kept is Array and (kept as Array).has(s)):
		if Loc.t(key + CARD) != key + CARD:
			run.keep_fact(s, Loc.t(key + CARD))
		else:
			run.keep_fact(s)


## Words a reader has to read: signs such as "·" do not count, a number does.
static func words(s: String) -> int:
	var n := 0
	for w in s.replace("\n", " ").split(" ", false):
		for ch in w:
			if ch.to_upper() != ch.to_lower() or ch.is_valid_int() or ch == "%":
				n += 1
				break
	return n
