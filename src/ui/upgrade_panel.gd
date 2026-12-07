extends Control
## Pick one of three upgrades ("Phúc") after each tide.

signal picked(u: Dictionary)

var choices: Array = []


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.01, 0.7)
	UI.full(dim)
	add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	c.add_child(vb)
	var t := UI.label(Loc.t("choose_upgrade"), 38, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_color_override("font_outline_color", UI.INK)
	t.add_theme_constant_override("outline_size", 10)
	vb.add_child(t)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)
	for u in choices:
		hb.add_child(_card(u))


func _card(u: Dictionary) -> Control:
	var pn := PanelContainer.new()
	pn.custom_minimum_size = Vector2(300, 300)
	var rare: String = str(u.get("rarity", "common"))
	var col := UI.GOLD if rare == "rare" else UI.INDIGO
	pn.add_theme_stylebox_override("panel", UI.box(UI.PAPER, col, 16, 5, 18))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pn.add_child(vb)
	vb.add_child(UI.label(Loc.pick(u["name"]), 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if Loc.bilingual:
		vb.add_child(UI.label(Loc.pick(u["name"], Loc.other()), 18, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.rich(Loc.both(u["desc"]), 20))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)
	vb.add_child(UI.button(Loc.t("btn_take"), func(): picked.emit(u)))
	return pn
