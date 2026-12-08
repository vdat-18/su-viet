extends Control
## Pick a dynasty and one of its maps for the endless (survival) mode.

const Eras := preload("res://src/game/eras.gd")

var args: Dictionary = {}


func _ready() -> void:
	Eras.load_strings()
	var content := UI.page(self, Loc.t("endless_title"), str(args.get("back", "menu")))
	content.add_child(UI.label(Loc.t("endless_intro"), 20))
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
	var pn := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pn.add_child(vb)
	var best := Eras.best_wave(str(d["key"]))
	var record: String = Loc.t("endless_best") % best if best > 0 else Loc.t("endless_none")
	vb.add_child(UI.label(Loc.pick(d["name"]) + "   •   " + record, 24, UI.RED))
	var maps: Array = (d["episodes"] as Array).filter(func(e): return Save.get_v("unlock_all", false) or Save.episode_done(str(e["id"])))
	if maps.is_empty():
		vb.add_child(UI.label(Loc.t("endless_locked"), 18, Color(UI.INK, 0.65)))
		return pn
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	vb.add_child(flow)
	for e in maps:
		var id := str(e["id"])
		flow.add_child(UI.button(Loc.pick(e.get("title", id)), func(): Fx.goto("run", {"episode": id, "endless": true}), Vector2(260, 52)))
	return pn
