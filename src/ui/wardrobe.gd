extends Control
## Wardrobe: cosmetic options for the hero (Minh). Decoration only, no gameplay effect.
## args: back (scene to return to, default "shop"). Choices are stored in Save key "cosmetic".

const Cosmetic := preload("res://src/game/cosmetic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const CARD := Vector2(236, 108)

var args: Dictionary = {}
var _merit_lbl: Label
var _list: VBoxContainer
var _preview_land: Control
var _preview_boat: Control
var _earned: Array = []


func _ready() -> void:
	Cosmetic.ensure_strings()
	var Badges := load("res://src/core/badges.gd")
	Badges.ensure_strings()
	_earned = Cosmetic.earned_badge_ids()
	var content := Shell.open(self, Loc.t("wardrobe_title"), str(args.get("back", "shop")))
	content.add_theme_constant_override("separation", UI.S2)
	_merit_lbl = Shell.stat(content, "merit", "coin")
	content.add_child(UI.label(Loc.t("wardrobe_note"), UI.T_CAPTION, UI.INK_SOFT))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	content.add_child(row)
	# live preview, left
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	row.add_child(pv)
	_preview_land = _make_preview("spr_hero_land", true, Vector2(260, 250), 232.0)
	pv.add_child(_preview_land)
	pv.add_child(UI.label(Loc.t("wardrobe_preview_land"), 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_preview_boat = _make_preview("spr_player", false, Vector2(260, 196), 152.0)
	pv.add_child(_preview_boat)
	pv.add_child(UI.label(Loc.t("wardrobe_preview_boat"), 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(UI.button(Loc.t("wardrobe_reset"), _reset, Vector2(260, 56)))
	# options, right
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	sc.add_child(_list)
	_refresh()


func _make_preview(art: String, land: bool, size: Vector2, hero_h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.draw.connect(func():
		var t := Fx.tex(art)
		if t == null:
			return
		c.draw_rect(Rect2(Vector2.ZERO, size), Color(UI.PAPER_DARK, 0.7))
		c.draw_rect(Rect2(Vector2.ZERO, size), UI.INK, false, 3.0)
		c.draw_set_transform(size * 0.5, 0.0, Vector2.ONE)
		var s := hero_h / float(t.get_height())
		var sz := Vector2(t.get_width(), t.get_height()) * s
		c.draw_texture_rect(t, Rect2(-sz * 0.5, sz), false)
		Cosmetic.draw_on(c, t, hero_h, land))
	return c


func _refresh() -> void:
	_merit_lbl.text = "%s: %d" % [Loc.t("wardrobe_merit"), int(Save.get_v("merit", 0))]
	for c in _list.get_children():
		c.queue_free()
	for slot in Cosmetic.SLOTS:
		_list.add_child(UI.heading(Loc.t("slot_" + slot), UI.T_H3))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		_list.add_child(grid)
		for o in Cosmetic.options(slot):
			grid.add_child(_card(slot, o))
	_preview_land.queue_redraw()
	_preview_boat.queue_redraw()


func _status(slot: String, o: Dictionary) -> Array:
	## [text, usable (can be equipped or bought), colour]
	var on: bool = Cosmetic.chosen(slot)["id"] == o["id"]
	if on:
		return [Loc.t("wardrobe_on"), true, UI.GREEN]
	if int(o["cost"]) == 0:
		return [Loc.t("wardrobe_use"), true, UI.INK]
	if Cosmetic.owned_list().has(o["id"]):
		return [Loc.t("wardrobe_use"), true, UI.INK]
	if Cosmetic.condition_met(o, _earned):
		return [Loc.t("wardrobe_use") + " - " + Loc.t("wardrobe_earned"), true, UI.INK]
	var cost := int(o["cost"])
	var txt := Loc.t("wardrobe_buy") % cost
	var cond := _cond_text(o)
	if cond != "":
		txt += "\n" + cond
	return [txt, int(Save.get_v("merit", 0)) >= cost, UI.INK if int(Save.get_v("merit", 0)) >= cost else UI.INK_SOFT]


func _cond_text(o: Dictionary) -> String:
	var need: Dictionary = o.get("need", {})
	if need.has("badge"):
		return Loc.t("wardrobe_need_badge") % Loc.t("badge_" + str(need["badge"]))
	if need.has("done"):
		return Loc.t("wardrobe_need_done") % int(need["done"])
	return ""


func _card(slot: String, o: Dictionary) -> Control:
	var st := _status(slot, o)
	var b := UI.button("", func(): _pick(slot, o), CARD)
	b.disabled = not st[1]
	b.clip_contents = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Cosmetic.chosen(slot)["id"] == o["id"]:
		UI.tone(b, "gold")
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 8)
	b.add_child(hb)
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(46, 46)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gl := str(o["glyph"])
	var colr := Color(str(o["color"]))
	ic.draw.connect(func(): Cosmetic.draw_glyph(ic, gl, colr, Rect2(Vector2(3, 3), Vector2(40, 40))))
	hb.add_child(ic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	var nm := UI.label(Loc.t("cos_" + str(o["id"])), 18, UI.INK)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(nm)
	var sl := UI.label(str(st[0]), UI.T_MICRO, st[2])
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sl)
	return b


func _pick(slot: String, o: Dictionary) -> void:
	var owned: bool = int(o["cost"]) == 0 or Cosmetic.owned_list().has(o["id"]) or Cosmetic.condition_met(o, _earned)
	if not owned:
		if not Cosmetic.buy(o):
			return
		Sfx.play("upgrade")
	Cosmetic.set_choice(slot, str(o["id"]))
	_refresh()


func _reset() -> void:
	Cosmetic.reset_choices()
	_refresh()
