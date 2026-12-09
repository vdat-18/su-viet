extends Control
## "Surprise me": one activity is already chosen; one huge button plays it, a second one picks another.
## Args: back (scene for the Back button, default "menu"). Save key: "sp_recent".

const LOGIC := preload("res://src/core/surprise.gd")
const SRS := preload("res://src/core/srs.gd")
const SAVE_KEY := "sp_recent"

var args: Dictionary = {}

## Activities return here with no args, so where the child came from is remembered while the game runs.
static var _from := "menu"

var _rng := RandomNumberGenerator.new()
var _list: Array = []
var _shown: Array = []  # last few offers, so "another one" does not bounce between two
var _current: Dictionary = {}
var _name: Label
var _desc: Label


func _ready() -> void:
	_rng.randomize()
	Sfx.music("menu")
	var back := str(args.get("back", _from))
	_from = back
	var content := UI.page(self, Loc.t("sp_title"), back)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(760, 0)
	col.add_theme_constant_override("separation", 20)
	center.add_child(UI.panel(col))
	_name = UI.label("", 44, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_name)
	_desc = UI.label("", 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_desc)
	var play := UI.primary(UI.button(Loc.t("sp_play"), _play, Vector2(560, 170)))
	play.add_theme_font_size_override("font_size", 56)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.set_meta("tip", "")
	col.add_child(play)
	var other := UI.button(Loc.t("sp_other"), _another, Vector2(360, 72))
	other.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	other.set_meta("tip", "")
	col.add_child(other)
	_list = LOGIC.available(state())
	_another()


static func state() -> Dictionary:
	var reached := 0
	for e: Dictionary in Data.episodes:
		if Save.episode_done(str(e["id"])) or (e.get("codex", []) as Array).any(func(c): return Save.has_codex(str(c["id"]))):
			reached += 1
	return {"reached": reached, "daily_done": int(Save.get_v("daily_last", -10)) == SRS.day_number()}


func _recent() -> Array:
	var v: Variant = Save.get_v(SAVE_KEY, [])
	return v if v is Array else []


func _another() -> void:
	_current = LOGIC.pick(_list, _recent(), _rng, _shown)
	_shown.append(_current["id"])
	if _shown.size() > 4:
		_shown.pop_front()
	_name.text = Loc.t("sp_n_" + str(_current["id"]))
	_desc.text = Loc.t("sp_d_" + str(_current["id"]))


func _play() -> void:
	Save.set_v(SAVE_KEY, LOGIC.remember(_recent(), _current["id"]))
	Save.save()
	Fx.goto(_current["route"], LOGIC.target_args(_current))
