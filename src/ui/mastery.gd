extends Control
## Weapon mastery marks and the collection of beaten enemy commanders (core/mastery_logic.gd).
## Optional args: back (default "explore"), tab ("cmd" | "weapons").

const M := preload("res://src/core/mastery_logic.gd")

var args: Dictionary = {}
var _body: VBoxContainer


func _ready() -> void:
	var content := UI.page(self, Loc.t("mst_title"), str(args.get("back", "explore")))
	var all := M.commanders(Data.episodes)
	var beaten := all.filter(func(c): return int(Save.d["stars"].get(c["episode"], 0)) > 0)  # watched only = 0 stars
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	var grp := ButtonGroup.new()
	var tabs := {}
	for t: String in ["cmd", "weapons"]:
		var text := Loc.t("mst_tab_wpn") if t == "weapons" else Loc.t("mst_tab_cmd") % [beaten.size(), all.size()]
		var b := UI.button(text, _show.bind(t, beaten), Vector2(330, 56))
		b.toggle_mode = true
		b.button_group = grp
		row.add_child(b)
		tabs[t] = b
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	sc.add_child(_body)
	var start := "weapons" if str(args.get("tab", "")) == "weapons" else "cmd"
	tabs[start].button_pressed = true
	_show(start, beaten)


func _show(tab: String, beaten: Array) -> void:
	for n in _body.get_children():
		_body.remove_child(n)
		n.queue_free()
	if tab == "weapons":
		_weapons()
		_pass_drags(_body)
		return
	_body.add_child(UI.label(Loc.t("mst_note"), 19, UI.INDIGO))
	if beaten.is_empty():
		_body.add_child(UI.label(Loc.t("mst_empty"), 22))
	for c: Dictionary in beaten:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var text := "[b]" + Loc.pick(c["name"]) + "[/b]  " + UI.kind_badge(c["kind"])
		if not c["fate"].is_empty():
			text += "\n" + Loc.both(c["fate"]) + "  " + UI.kind_badge(c["fate_kind"])
		var rt := UI.rich(text, 21)
		rt.custom_minimum_size = Vector2(600, 0)
		rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(rt)
		var open := UI.button(Loc.t("mst_codex"), func(): Fx.goto("codex", {"back": "mastery", "episode": c["episode"]}), Vector2(180, 56))
		open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(open)
		_body.add_child(UI.panel(row))
	_pass_drags(_body)


## A finger swipe that starts on a card or a text must reach the scroller; buttons keep their own input.
func _pass_drags(n: Node) -> void:
	if n is Control and not n is BaseButton and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for child in n.get_children():
		_pass_drags(child)


func _weapons() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	for w: String in M.WEAPONS:
		var rec := M.record_of(Save.get_v("mastery", {}), w)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		vb.add_child(UI.label(Loc.t("w_" + w), 28, UI.RED))
		vb.add_child(UI.label(Loc.t("mst_wins") % rec["wins"], 21))
		vb.add_child(UI.label(Loc.t("mst_combo") % rec["combo"], 21))
		vb.add_child(UI.label(Loc.t("mst_dodges") % rec["dodges"], 21))
		var got := M.marks(rec)
		for id: String in M.MARKS:
			var has := got.has(id)
			vb.add_child(UI.label(("★ " if has else "☆ ") + Loc.t("mst_m_" + id), 20, UI.GREEN if has else Color(UI.INK, 0.65)))
		var p := UI.panel(vb)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
