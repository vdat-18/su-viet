extends Control
## Pick a dynasty and one of its maps for the endless (survival) mode.

const Shell := preload("res://src/ui/game_shell.gd")
const Eras := preload("res://src/game/eras.gd")

var args: Dictionary = {}


func _ready() -> void:
	Eras.load_strings()
	var content := Shell.open(self, Loc.t("endless_title"), str(args.get("back", "menu")), {
		"help": Shell.steps([Loc.t("endless_intro")])})
	content.add_child(UI.label(Loc.t("endless_intro"), UI.T_BODY, UI.INK))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	for d in Eras.dynasties(Data.episodes):
		list.add_child(_row(d))


func _row(d: Dictionary) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pn := UI.card(vb)
	var best := Eras.best_wave(str(d["key"]))
	var record: String = Loc.t("endless_best") % best if best > 0 else Loc.t("endless_none")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S4)
	vb.add_child(head)
	var title := UI.heading(Loc.pick(d["name"]), UI.T_H3)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var tag := UI.badge(record, "gold" if best > 0 else "indigo")
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tag)
	var maps: Array = (d["episodes"] as Array).filter(func(e): return Save.get_v("unlock_all", false) or Save.episode_done(str(e["id"])))
	if maps.is_empty():
		vb.add_child(UI.label(Loc.t("endless_locked"), 18, UI.INK_SOFT))
		return pn
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	vb.add_child(flow)
	for e in maps:
		var id := str(e["id"])
		flow.add_child(UI.button(Loc.pick(e.get("title", id)), func(): Fx.goto("run", {"episode": id, "endless": true}), Vector2(260, 56)))
	return pn
