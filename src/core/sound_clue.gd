extends RefCounted
## "Nghe va doan" (listen and guess) core. Pure and deterministic: no nodes, no Save access, no autoload.
## Every item is a sound that ALREADY ships in assets/audio (nothing new is generated). The pupil hears it
## and picks what it is from 4 choices; each item also has a written description of how it sounds, so the
## game is fully playable with the sound off (deaf pupils, muted devices, locked web audio).
##   const SC := preload("res://src/core/sound_clue.gd")
##   SC.items(), SC.find("stake"), SC.audio_path(item), SC.audio_exists(item)
##   SC.make_quiz(seed, 5)  -> [{"id": answer id, "options": [4 distinct ids], "answer": index}]
##   SC.default_text_mode(muted, sfx_volume, music_volume, web_locked) -> bool
## Text for item X lives in src/data/ui/sound_clue.json: snd_X_name, snd_X_fact, snd_X_desc (prefix snd_).
## Facts are only those already in src/data (instruments.json, episodes/ep11_bachdang938.json, ...),
## see docs/research/sound_clue.md. The descriptions come from measuring the shipped files.

const OPTIONS := 4
const QUIZ_LEN := 5
const LABELS: Array[String] = ["true", "legend"]
const AUDIO_DIR := "res://assets/audio/"

## kind "sfx" is played with Sfx.play(name), kind "cue" with Sfx.cue(name).
## label: how solid the attached fact is. src: where the fact is already in the game data.
const ITEMS: Array[Dictionary] = [
	{"id": "drum", "kind": "cue", "name": "drum", "label": "true", "src": "instruments.json (trongdong)"},
	{"id": "flute", "kind": "cue", "name": "flute", "label": "true", "src": "instruments.json (saotruc)"},
	{"id": "stake", "kind": "sfx", "name": "stake", "label": "true", "src": "episodes/ep11_bachdang938.json"},
	{"id": "splash", "kind": "sfx", "name": "splash", "label": "true", "src": "episodes/ep11_bachdang938.json"},
	{"id": "shoot", "kind": "sfx", "name": "shoot", "label": "legend", "src": "episodes (Co Loa, no than Kim Quy)"},
]


static func items() -> Array[Dictionary]:
	return ITEMS


static func count() -> int:
	return ITEMS.size()


static func ids() -> Array[String]:
	var out: Array[String] = []
	for it in ITEMS:
		out.append(str(it["id"]))
	return out


static func find(id: String) -> Dictionary:
	for it in ITEMS:
		if str(it["id"]) == id:
			return it
	return {}


static func audio_path(it: Dictionary) -> String:
	return "%s%s_%s.wav" % [AUDIO_DIR, str(it.get("kind", "sfx")), str(it.get("name", ""))]


static func audio_exists(it: Dictionary) -> bool:
	return ResourceLoader.exists(audio_path(it))


## Loc keys of an item: part is "name", "fact" or "desc".
static func key(id: String, part: String) -> String:
	return "snd_%s_%s" % [id, part]


static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


static func shuffled(arr: Array, seed: int) -> Array:
	var a: Array = arr.duplicate()
	var s := (absi(seed) * 2654435761 + 977) & 0x7fffffff
	for i in range(a.size() - 1, 0, -1):
		s = _next(s)
		var j := (s >> 8) % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## n questions (at most one per item, so no sound repeats in a round); each has OPTIONS distinct ids
## including the answer, in a seeded order.
static func make_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var all := ids()
	var out: Array = []
	var order := shuffled(all, seed)
	for q in mini(n, order.size()):
		var ans := str(order[q])
		var pool: Array = []
		for id in shuffled(all, seed * 31 + q * 7 + 5):
			if str(id) != ans:
				pool.append(id)
		var opts: Array = [ans]
		for k in mini(OPTIONS - 1, pool.size()):
			opts.append(pool[k])
		opts = shuffled(opts, seed * 17 + q * 13 + 3)
		out.append({"id": ans, "options": opts, "answer": opts.find(ans)})
	return out


static func quiz_max(n: int) -> int:
	return n


## The volume that decides whether an item can be heard: cues follow the music volume (Sfx.cue), effects
## follow the sfx volume (Sfx.play). See src/core/sfx.gd.
static func item_volume(it: Dictionary, sfx_volume: float, music_volume: float) -> float:
	return music_volume if str(it.get("kind", "sfx")) == "cue" else sfx_volume


## True when this item would be silent at the given volumes.
## A muted game (Save "muted") or a still-locked web audio context is silent for every item.
static func item_silent(it: Dictionary, sfx_volume: float, music_volume: float, muted: bool = false, web_locked: bool = false) -> bool:
	return muted or web_locked or item_volume(it, sfx_volume, music_volume) <= 0.0


## Text (description) mode is the default when the pupil cannot rely on hearing: the game is muted, web audio
## is still locked by the browser, or EITHER volume is 0 (the quiz mixes cues and effects, so one silent
## channel would make some questions unanswerable by ear).
static func default_text_mode(muted: bool, sfx_volume: float, music_volume: float, web_locked: bool) -> bool:
	return muted or web_locked or sfx_volume <= 0.0 or music_volume <= 0.0


## Resolve the saved choice (null / absent = automatic) to the mode in use.
static func text_mode(saved: Variant, auto_value: bool) -> bool:
	if saved is bool:
		return saved
	return auto_value
