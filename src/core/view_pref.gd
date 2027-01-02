extends RefCounted
## Which picture a battle opens in: 3D unless the player chose 2D in the settings ("battle_3d"), or plays in light mode
## and never chose (the 2D picture asks less of a weak machine). A screen that wants one of the two for this battle only
## says so in args.view ("2d" / "3d"); main._swap asks here for every battle that does not.

const KEY := "battle_3d"
const Scenes := preload("res://src/view3d/scenes.gd")


## `sv`: a save dictionary (tests); null = the player's.
static func on(sv: Variant = null) -> bool:
	var s: Dictionary = sv if sv is Dictionary else Save.d
	var v: Variant = s.get(KEY)
	return v if v is bool else not bool(s.get("low_fx", false))


## The args of a battle with its picture named.
static func named(args: Dictionary, sv: Variant = null) -> Dictionary:
	if args.has("view") or not on(sv) or not Scenes.ready(str(args.get("episode", ""))):
		return args
	var out := args.duplicate()
	out["view"] = "3d"
	return out
