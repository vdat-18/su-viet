extends Control
## Spend merit on variety (weapons) and small permanent boosts. Also lists the hero allies.

const Eras := preload("res://src/game/eras.gd")
const HeroAlly := preload("res://src/game/hero_ally.gd")

var args: Dictionary = {}
var _merit_lbl: Label
var _list: VBoxContainer


func _ready() -> void:
	Eras.load_strings()
	var content := UI.page(self, Loc.t("shop_title"), "timeline")
	_merit_lbl = UI.label("", 28, UI.RED)
	content.add_child(_merit_lbl)
	content.add_child(UI.button(Loc.t("wardrobe_btn"), func(): Fx.goto("wardrobe", {"back": "shop"}), Vector2(0, 52)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	sc.add_child(_list)
	_refresh()


func _refresh() -> void:
	_merit_lbl.text = "%s: %d" % [Loc.t("hud_merit"), int(Save.get_v("merit", 0))]
	for c in _list.get_children():
		c.queue_free()
	for p in Data.perms:
		_list.add_child(_row(p))
	_list.add_child(UI.label(Loc.t("ally_shop_title"), 30, UI.RED))
	_list.add_child(UI.label(Loc.t("ally_shop_note"), 18, UI.INK))
	for h in HeroAlly.all():
		_list.add_child(_hero_row(h))


func _row(p: Dictionary) -> Control:
	var pn := PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	pn.add_child(hb)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var id: String = p["id"]
	var is_weapon: bool = p.get("weapon", "") != ""
	var lvl := Save.perm_level(id)
	var maxl := int(p.get("max", 1))
	var owned: bool = (Save.get_v("unlocks") as Array).has(p.get("weapon", "")) if is_weapon else lvl >= maxl
	var title := Loc.pick(p["name"]) + ("" if is_weapon else "  (%d/%d)" % [lvl, maxl])
	vb.add_child(UI.label(title, 24, UI.RED))
	vb.add_child(UI.rich(Loc.both(p["desc"]), 19))
	var cost := int(p["cost"]) * (lvl + 1)
	var b := UI.button(Loc.t("owned") if owned else "%s (%d)" % [Loc.t("btn_buy"), cost], func(): _buy(p, cost), Vector2(200, 50))
	b.disabled = owned or int(Save.get_v("merit", 0)) < cost
	hb.add_child(b)
	return pn


func _hero_row(h: Dictionary) -> Control:
	var pn := PanelContainer.new()
	var vb := VBoxContainer.new()
	pn.add_child(vb)
	var open: bool = HeroAlly.unlocked(h)
	var ep: Dictionary = Data.episode(str((h["episodes"] as Array)[0]))
	var status: String = Loc.t("ally_ready") if open else Loc.t("ally_locked") % Loc.pick(ep.get("title", ""))
	vb.add_child(UI.label("%s  -  %s" % [Loc.pick(h["name"]), Loc.pick(h["skill_name"])], 24, UI.RED))
	vb.add_child(UI.rich(Loc.both(h["desc"]), 19))
	vb.add_child(UI.label(status, 18, UI.GREEN if open else Color(UI.INK, 0.65)))
	return pn


func _buy(p: Dictionary, cost: int) -> void:
	if int(Save.get_v("merit", 0)) < cost:
		return
	Save.set_v("merit", int(Save.get_v("merit")) - cost)
	if p.get("weapon", "") != "":
		var u: Array = Save.get_v("unlocks")
		if not u.has(p["weapon"]):
			u.append(p["weapon"])
	else:
		(Save.d["perm"] as Dictionary)[p["id"]] = Save.perm_level(p["id"]) + 1
	Save.save()
	Sfx.play("upgrade")
	_refresh()
