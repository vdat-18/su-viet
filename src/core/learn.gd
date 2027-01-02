extends RefCounted
## The two ways to play (docs/ui/17-hai-che-do.md): "Chơi và học" (learn) and "Chơi thôi" (just play).
## Static only, no class_name:   const Learn := preload("res://src/core/learn.gd")
## Every screen asks here; nothing else reads the save keys. Strings: src/data/ui/learn.json.
## `args` is the args dictionary of the screen that asks; `sv` a save dictionary (default: the live Save).

const KEY := "learn"            # bool, default true
const SEEN_KEY := "learn_seen"  # bool: the player has chosen, or has closed the one-time notice
## A run with one of these set in its args belongs to a lesson and always has the learning parts.
const CLASS_ARGS := ["classroom", "class_code", "assigned", "exam"]
const CLASS_BACKS := ["classroom", "teacher", "exam"]

const QUIZ_HP := 25.0  # what run.gd gives for a right answer
const QUIZ_MERIT := 10
## Share of right answers the stand-in is worth. There is no player data, so it lies between the two marks the
## game itself sets: under one half counts as struggling (Save.struggling), 0.66 earns the quiz star
## (goals_logic.QUIZ_STAR). It stays under the star mark: a learner who earns that star always gets more.
const ANSWER_RATE := 0.6


## Is learning on? True for lessons and for anyone who never chose.
static func on(args: Dictionary = {}, sv: Variant = null) -> bool:
	if locked(args, sv):
		return true
	var v: Variant = _sv(sv).get(KEY, true)
	return v if v is bool else true


## True inside a class or an assigned lesson: the mode cannot be changed there.
static func locked(args: Dictionary = {}, sv: Variant = null) -> bool:
	for k: String in CLASS_ARGS:
		var v: Variant = args.get(k)
		if v != null and not (v is bool and not v) and str(v) != "":
			return true
	if CLASS_BACKS.has(str(args.get("back", ""))):
		return true
	var s := _sv(sv)
	return str(s.get("class_lesson", "")) != "" or str(s.get("class_code", "")) != ""


## Store the player's choice. What was earned the just-play way (stickers for battle days) is written down first,
## because learn mode earns those another way. Nothing else in the save changes.
static func set_on(v: bool) -> void:
	if v and not on():
		_keep_stickers()
	Save.set_v(KEY, v)
	Save.set_v(SEEN_KEY, true)
	Save.save()


static func _keep_stickers() -> void:
	var book: GDScript = load("res://src/core/sticker_logic.gd")  # it asks learn.gd for the mode, so no preload
	var cat: Array = (book.catalog() as Array).filter(func(s: Dictionary) -> bool: return s["need"] == "days")
	var e: Dictionary = book.earned(Save.d, cat)
	if not (e["fresh"] as Array).is_empty():
		Save.set_v(book.GOT_KEY, e["got"])


static func chosen(sv: Variant = null) -> bool:
	var v: Variant = _sv(sv).get(SEEN_KEY, false)
	return v is bool and v


## Someone who already played before the choice existed is told once (not in a class, where it is fixed).
static func notice_due(sv: Variant = null) -> bool:
	var s := _sv(sv)
	var done: Variant = s.get("done", {})
	var progress: bool = (done is Dictionary and not (done as Dictionary).is_empty()) or int(s.get("runs", 0)) > 0
	return progress and not chosen(sv) and not locked({}, sv)


## The notice was shown and closed; the mode stays as it is.
static func notice_done() -> void:
	Save.set_v(SEEN_KEY, true)
	Save.save()


## Where an episode starts, as [route, args]: the story first, or straight to the battle (its briefing comes first).
static func route(ep_id: String, args: Dictionary = {}) -> Array:
	return story_route(ep_id) if on(args) else ["run", {"episode": ep_id}]


## "Nghe truyện": the story, then the battle, in either mode.
static func story_route(ep_id: String) -> Array:
	return ["story", {"episode": ep_id, "beats": "intro", "then": "run"}]


## Start an episode the way the player likes to play.
static func start(ep_id: String, args: Dictionary = {}) -> void:
	if not on(args):
		unlock_beats(ep_id, "intro")
	var to := route(ep_id, args)
	_go(with_tide(ep_id, [to[0], keep_view(to[1], args)], args))


## The next battle opens in the picture of the last one: whoever chose 2D for it goes on in 2D (`args`: the results' own).
static func keep_view(to: Dictionary, args: Dictionary) -> Dictionary:
	if str(args.get("view", "")) in ["2d", "3d"]:
		to["view"] = args["view"]
	return to


## Straight to the battle, the story skipped.
static func battle(ep_id: String, args: Dictionary = {}) -> void:
	_go(with_tide(ep_id, ["run", keep_view({"episode": ep_id}, args)], args))


## The First Tide opens Bach Dang 938 once, never in a class.
static func with_tide(ep_id: String, to: Array, args: Dictionary = {}) -> Array:
	if ep_id == "ep11_bachdang938" and not locked(args) and not (Save.d["seen"] as Array).has("first_tide"):
		return ["first_tide", {"then": to[0], "then_args": to[1]}]
	return to


## The big Play button: the next episode. In learn mode the prologue comes once before it; just play leaves it
## unseen, so it is still there for someone who changes to learn mode later.
static func play_next(args: Dictionary = {}) -> void:
	if on(args) and Save.mark_seen("prologue"):
		Save.save()
		Fx.goto("story", keep_view({"beats": "prologue", "then": "play_next"}, args))
		return
	start(str(Data.next_episode()["id"]), args)


## Where a finished campaign battle goes: the closing story and then the results, or the results at once.
static func finish_route(res: Dictionary, args: Dictionary = {}) -> Array:
	if bool(res.get("win", false)) and on(args):
		return ["story", {"episode": str(res.get("episode", "")), "beats": "outro", "then": "results", "results": res}]
	return ["results", res]


static func finish(res: Dictionary, args: Dictionary = {}) -> void:
	if bool(res.get("win", false)) and not on(args):
		for kind: String in ["intro", "outro"]:
			unlock_beats(str(res.get("episode", "")), kind)
	_go(finish_route(res, args))


## The Sử Ký cards of story beats that are not shown still go to the album, as with the story's own Skip button.
static func unlock_beats(ep_id: String, kind: String) -> void:
	for b: Dictionary in Data.episode(ep_id).get(kind, []):
		for id in b.get("unlock", []):
			keep_card(str(id))
	Save.save()


## Puts a card in the album without a word: a whole story's cards at once would cover the start of the battle.
static func keep_card(id: String) -> void:
	if Data.codex.has(id) and not Save.has_codex(id):
		Save.set_v("codex", (Save.get_v("codex", []) as Array) + [id])


## Given wherever just play leaves out a quiz: {hp: float, merit: int} (15 and 6), once per quiz left out.
static func wave_gift() -> Dictionary:
	return {"hp": roundf(QUIZ_HP * ANSWER_RATE), "merit": roundi(QUIZ_MERIT * ANSWER_RATE)}


static func _sv(sv: Variant) -> Dictionary:
	return sv if sv is Dictionary else Save.d


static func _go(to: Array) -> void:
	Fx.goto(str(to[0]), to[1])
