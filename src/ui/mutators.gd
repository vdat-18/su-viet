extends Control
## "Thử thách đột biến": replay an unlocked battle with 1-3 mutators for a score multiplier (logic in
## src/core/mutator_logic.gd, battle side in src/game/mutators.gd). Only separate mutator scores and stars are
## kept (Save keys mu_*); the campaign is untouched.
## Args: back (scene to return to, default "explore"), episode (id to preselect), mutators (preselected ids).

const ML := preload("res://src/core/mutator_logic.gd")

var args: Dictionary = {}
var open_eps: Array = []        # unlocked episodes, in campaign order
var idx := 0
var picked: Array = []
var _btns: Dictionary = {}      # mutator id -> Button
var _ep_label: Label
var _best_label: Label
var _mult_label: Label
var _status: Label
var _start: Button


func _ready() -> void:
	Sfx.music("story")
	for ep in Data.episodes:
		if Data.is_unlocked(ep):
			open_eps.append(ep)
	var content := UI.page(self, Loc.t("mu_title"), str(args.get("back", "explore")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	sc.add_child(body)
	body.add_child(UI.label(Loc.t("mu_intro"), 22, UI.INK))
	if open_eps.is_empty():
		body.add_child(UI.label(Loc.t("mu_none_open"), 24, UI.RED))
		return
	body.add_child(UI.label(Loc.t("mu_stars_total") % ML.total_stars(), 20, UI.GOLD_TEXT))
	body.add_child(UI.label(Loc.t("mu_pick_ep"), 22, UI.INDIGO))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	var prev := UI.button(Loc.t("mu_prev"), func(): step(-1), Vector2(130, 60))
	row.add_child(prev)
	_ep_label = UI.label("", 24, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	_ep_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ep_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_ep_label)
	var nxt := UI.button(Loc.t("mu_next"), func(): step(1), Vector2(130, 60))
	row.add_child(nxt)
	prev.focus_neighbor_right = prev.get_path_to(nxt)
	nxt.focus_neighbor_left = nxt.get_path_to(prev)
	_best_label = UI.label("", 20, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(_best_label)
	body.add_child(UI.label(Loc.t("mu_pick_mut"), 22, UI.INDIGO))
	for id in ML.ids():
		var mid: String = id
		var b := UI.button("", func(): toggle(mid), Vector2(0, 64))
		b.toggle_mode = false
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(b)
		_btns[mid] = b
	_mult_label = UI.label("", 26, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(_mult_label)
	_status = UI.label("", 20, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(_status)
	_start = UI.primary(UI.button(Loc.t("mu_start"), func(): start(), Vector2(320, 64)))
	_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(_start)
	body.add_child(UI.label(Loc.t("mu_note"), 18, Color(UI.INK, 0.7)))
	# initial state
	var want := str(args.get("episode", ""))
	if want == "":
		want = str(Data.next_episode().get("id", ""))
	idx = maxi(0, _index_of(want))
	var pre: Variant = args.get("mutators", Save.get_v("mu_sel", []))
	picked = ML.clean(pre if pre is Array else [])
	_refresh()
	_start.grab_focus()


func _index_of(id: String) -> int:
	for i in open_eps.size():
		if str(open_eps[i]["id"]) == id:
			return i
	return open_eps.size() - 1


func episode_id() -> String:
	return str(open_eps[idx]["id"]) if not open_eps.is_empty() else ""


func step(d: int) -> void:
	if open_eps.is_empty():
		return
	idx = posmod(idx + d, open_eps.size())
	_refresh()


## Toggle a mutator. Returns false when refused (unknown id, or already 3 picked).
func toggle(id: String) -> bool:
	if not ML.ids().has(id):
		return false
	if picked.has(id):
		picked.erase(id)
		_status.text = ""
	elif picked.size() >= ML.MAX_PICK:
		_status.text = Loc.t("mu_max")
		Sfx.play("bad")
		return false
	else:
		picked.append(id)
		_status.text = ""
	picked = ML.clean(picked)
	_refresh()
	return true


## The args the run is started with (same as a normal start, plus the mutators).
func build_args() -> Dictionary:
	return {"episode": episode_id(), "mutators": picked.duplicate(), "back": "mutators", "mu_back": str(args.get("back", "explore"))}


## Start the battle. Refused (returns false) with no mutator picked.
func start() -> bool:
	if open_eps.is_empty():
		return false
	if picked.is_empty():
		_status.text = Loc.t("mu_pick_one")
		Sfx.play("bad")
		return false
	Save.set_v("mu_sel", picked.duplicate())
	Save.save()
	Fx.goto("run", build_args())
	return true


func _refresh() -> void:
	var ep: Dictionary = open_eps[idx]
	_ep_label.text = Loc.pick(ep.get("title", ep["id"]))
	var bs := ML.best(episode_id())
	_best_label.text = Loc.t("mu_best") % [bs, ML.best_stars(episode_id())] if bs > 0 else Loc.t("mu_best_none")
	for id in _btns:
		var b: Button = _btns[id]
		var on := picked.has(id)
		b.text = "[%s]  %s  (+%d%%)\n%s" % [Loc.t("mu_on") if on else Loc.t("mu_off"), Loc.t("mu_n_" + str(id)), int(round(float(ML.def(id)["bonus"]) * 100.0)), Loc.t("mu_d_" + str(id))]
		b.modulate = Color(1.0, 0.9, 0.55) if on else Color.WHITE
	_mult_label.text = Loc.t("mu_mult") % ML.multiplier(picked)
