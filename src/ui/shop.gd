extends Control
## Merit shop, laid out as a market stall on one sheet: goods and hero allies as calm rows on the left, the chosen one
## large on the right with the only red button of the screen. Buying takes two presses, so a slip never spends merit.
## Merit goes to variety (weapons) and small permanent boosts; heroes are earned by winning, never sold.

const Eras := preload("res://src/game/eras.gd")
const HeroAlly := preload("res://src/game/hero_ally.gd")
const HP := preload("res://src/ui/hub_parts.gd")
const Kit := preload("res://src/ui/collect_kit.gd")
const EDGE := 6        # room for focus rings inside the scroll clip
const ROW_H := 92.0
const PIC := 68.0
const DETAIL_W := 380.0
const SCENE := Vector2(0.5, 0.58)  # the middle of an episode print, without its border
const WIDE := 1500.0   # canvas width from which the rows stand three abreast
const TXT := {
	"goods": {"vi": "Đồ dùng cho trận đấu", "en": "For your battles"},
	"level": {"vi": "Cấp %d / %d", "en": "Level %d of %d"},
	"left": {"vi": "Mua xong còn %d công trạng", "en": "Leaves you %d merit"},
	"short": {"vi": "Cần thêm %d công trạng. Mỗi trận đấu đều cho công trạng.", "en": "%d more merit needed. Every battle gives merit."},
}
const PLATES := {"hp": UI.RED, "stakes": UI.GOLD, "w_giao": UI.INDIGO, "w_cheo": UI.GREEN, "reroll": UI.HUD_BG}
## Portrait of each hero; those without one in the game show the scene card of their episode instead.
const FACES := {
	"trung_trac": "p_p_trung_trac", "ba_trieu": "p_p_ba_trieu", "trieu_quang_phuc": "p_trieu_quang_phuc",
	"phung_hung": "p_phung_hung", "ngo_quyen": "p_ngo_quyen", "dinh_bo_linh": "p_dinh_bo_linh", "le_hoan": "p_le_hoan",
	"ly_thuong_kiet": "p_ly_thuong_kiet", "tran_hung_dao": "p_tran_hung_dao",
}

var args: Dictionary = {}
var _merit_lbl: Label
var _detail: VBoxContainer
var _buy_btn: Button
var _rows := {}      # id -> row button
var _items := {}     # id -> perm or hero data
var _sel := ""
var _grids: Array[GridContainer] = []


func _ready() -> void:
	Eras.load_strings()
	var content := UI.page(self, Loc.t("shop_title"), "timeline")
	var head := content.get_parent().get_child(0)
	var wardrobe := UI.button(Loc.t("wardrobe_btn"), func(): Fx.goto("wardrobe", {"back": "shop"}), Vector2(150, 56))
	head.add_child(wardrobe)
	var purse := UI.hud_stat("coin", UI.GOLD_LIGHT, 26)
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	_merit_lbl = purse.get_meta("value")
	var plate := UI.lacquer(purse)
	plate.name = "Purse"
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(plate)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", UI.S4)
	var sheet := UI.panel(cols)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(sheet)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, EDGE)
	sc.add_child(pad)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UI.S3)
	pad.add_child(list)

	list.add_child(UI.heading(Loc.pick(TXT["goods"])))
	var goods := _grid(list)
	for p: Dictionary in Data.perms:
		_add_row(goods, p, _good_pic(str(p["id"]), Vector2(PIC, PIC)))
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(gap)  # section gap: twice the row gap
	list.add_child(UI.heading(Loc.t("ally_shop_title")))
	list.add_child(UI.label(Loc.t("ally_shop_note"), UI.T_CAPTION, UI.INK_SOFT))
	var allies := _grid(list)
	var frames := []
	for h: Dictionary in HeroAlly.all():
		var f := HP.art_frame(Vector2(PIC, PIC), _hero_art(h), "red")
		frames.append(f)
		_add_row(allies, h, f)

	var card := UI.card()
	card.name = "Detail"
	card.custom_minimum_size.x = DETAIL_W
	var air := MarginContainer.new()  # clear of the red rule and the lozenges of the sheet
	var inset := 0 if _tight() else EDGE
	air.add_theme_constant_override("margin_top", inset)
	air.add_theme_constant_override("margin_bottom", inset)
	air.add_theme_constant_override("margin_right", UI.S1)
	air.add_child(card)
	cols.add_child(air)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", UI.S3)
	card.add_child(_detail)

	_fit()
	resized.connect(_fit)
	_refresh()
	for p: Dictionary in Data.perms:
		if not _owned(p):
			_sel = str(p["id"])
			break
	if _sel == "" and not Data.perms.is_empty():
		_sel = str(Data.perms[0]["id"])
	if _sel != "":
		_mark(_sel, true)
		_show_detail()
		(_rows[_sel] as Button).grab_focus()
	HP.bake_all(get_tree(), frames)


func _grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.add_theme_constant_override("h_separation", UI.S3)
	g.add_theme_constant_override("v_separation", UI.S3)
	parent.add_child(g)
	_grids.append(g)
	return g


## The window may be made wider or narrower while the shop is open.
func _fit() -> void:
	for g in _grids:
		g.columns = 3 if get_viewport_rect().size.x >= WIDE else 2


# ---- state -------------------------------------------------------------------------------------

func _is_hero(it: Dictionary) -> bool:
	return it.has("episodes")


## Bought to the last level, or (heroes) won.
func _owned(it: Dictionary) -> bool:
	if _is_hero(it):
		return HeroAlly.unlocked(it)
	if str(it.get("weapon", "")) != "":
		return (Save.get_v("unlocks") as Array).has(it["weapon"])
	return Save.perm_level(str(it["id"])) >= int(it.get("max", 1))


func _cost(p: Dictionary) -> int:
	return int(p["cost"]) * (Save.perm_level(str(p["id"])) + 1)


func _merit() -> int:
	return int(Save.get_v("merit", 0))


# ---- rows --------------------------------------------------------------------------------------

func _add_row(grid: GridContainer, it: Dictionary, pic: Control) -> void:
	var id := str(it["id"])
	var line := ceilf(UI.FONT_STRONG.get_height(UI.fs(UI.T_BODY)))
	var cap := ceilf(UI.FONT_STRONG.get_height(UI.fs(UI.T_CAPTION)))
	var h := ROW_H if UI.fs(UI.T_BODY) <= UI.T_BODY else maxf(ROW_H, line * 2.0 + cap + 22.0)  # larger text wraps long names
	var b := HP.block("tile", Loc.pick(it["name"]), "", _select.bind(id), h, PIC + 24.0)
	b.name = "Row_" + id
	b.add_theme_font_size_override("font_size", UI.fs(UI.T_BODY))
	var over: Control = b.get_node("over")
	pic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	pic.offset_left = 12.0
	pic.offset_right = 12.0 + PIC
	pic.offset_top = -PIC * 0.5
	pic.offset_bottom = PIC * 0.5
	over.add_child(pic)
	_rows[id] = b
	_items[id] = it
	grid.add_child(b)


## The bottom line of a row: price coin and level coins, or a tick and "owned" on jade, or a lock.
func _update_row(id: String) -> void:
	var b: Button = _rows[id]
	var it: Dictionary = _items[id]
	var over: Control = b.get_node("over")
	var d: Dictionary = b.get_meta("hub")
	var old := over.get_node_or_null("Status")
	if old:
		over.remove_child(old)
		old.queue_free()
	d["ink"] = []
	var owned := _owned(it)
	d["tone"] = "jade" if owned else ""
	HP._dress(b)
	var hb := HBoxContainer.new()
	hb.name = "Status"
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 6)
	hb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hb.offset_left = PIC + 24.0
	hb.offset_right = -14.0
	hb.offset_top = -9.0
	hb.offset_bottom = -9.0
	over.add_child(hb)
	var hero := _is_hero(it)
	var words := ""
	var ink := UI.INK
	if owned:
		words = Loc.t("ally_ready" if hero else "owned")
		ink = UI.GREEN_DEEP
		hb.add_child(_tinted_icon(d, "check", ink))
	elif hero:
		words = Loc.pick(it["skill_name"])
		ink = UI.INK_SOFT
		hb.add_child(_tinted_icon(d, "lock", ink))
	else:
		words = str(_cost(it))
		hb.add_child(_mid(UI.icon("coin", 22.0)))
	if UI.ACCESS.high_contrast():
		ink = UI.INK
	var l := UI.label(words, UI.T_CAPTION, ink, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb.add_child(l)
	(d["ink"] as Array).append([l, ink])
	if not hero and int(it.get("max", 1)) > 1:
		hb.add_child(_mid(UI.pips(Save.perm_level(id), int(it["max"]), 16)))


func _tinted_icon(d: Dictionary, kind: String, ink: Color) -> Control:
	var t := TextureRect.new()
	t.texture = UI.icon_tex(kind, 20, Color.WHITE)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.self_modulate = ink
	(d["ink"] as Array).append([t, ink])
	return t


func _mid(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## The chosen row wears the thick red keyline and points at the detail card.
func _mark(id: String, on: bool) -> void:
	var b: Button = _rows[id]
	b.get_meta("hub")["open"] = on
	HP._dress(b)
	var over: Control = b.get_node("over")
	var arrow := over.get_node_or_null("Arrow") as TextureRect
	if arrow == null:
		arrow = TextureRect.new()
		arrow.name = "Arrow"
		arrow.texture = UI.icon_tex("next", 24, UI.RED_DEEP)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		arrow.offset_left = -32.0
		arrow.offset_right = -8.0
		arrow.offset_top = 12.0
		arrow.offset_bottom = 36.0
		over.add_child(arrow)
	arrow.visible = on


func _select(id: String) -> void:
	if id == _sel:
		return
	if _sel != "":
		_mark(_sel, false)
	_sel = id
	_mark(id, true)
	_show_detail()


func _refresh() -> void:
	_merit_lbl.text = "%s: %d" % [Loc.t("hud_merit"), _merit()]
	for id: String in _rows:
		_update_row(id)


# ---- detail card -------------------------------------------------------------------------------

## Large text or two languages: every unit of the detail card is needed for words.
func _tight() -> bool:
	return UI.fs(UI.T_BODY) > 25 or Loc.bilingual


func _show_detail() -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_buy_btn = null
	var it: Dictionary = _items[_sel]
	var band_h := 116.0 if _tight() else 204.0
	if UI.fs(UI.T_BODY) > 25 and Loc.bilingual:
		band_h = 88.0
	if _is_hero(it):
		_hero_detail(it, minf(band_h, 184.0) if _owned(it) else minf(band_h, 180.0 if UI.fs(UI.T_BODY) <= UI.T_BODY else 136.0))
	else:
		_good_detail(it, band_h)
	_link_buy()


## The buy button sits low beside the list, out of reach of the engine's arrow-key search: link it both ways.
func _link_buy() -> void:
	var live := _buy_btn != null and not _buy_btn.disabled
	for id: String in _rows:
		var b: Button = _rows[id]
		var g: GridContainer = b.get_parent()
		var i := b.get_index()
		if i % g.columns == g.columns - 1 or i == g.get_child_count() - 1:
			b.focus_neighbor_right = b.get_path_to(_buy_btn) if live else NodePath()
	if live:
		_buy_btn.focus_neighbor_left = _buy_btn.get_path_to(_rows[_sel])


func _good_detail(p: Dictionary, band_h: float) -> void:
	var id := str(p["id"])
	var maxl := int(p.get("max", 1))
	var owned := _owned(p)
	var pic := _good_pic(id, Vector2(0, band_h))
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL  # the print takes whatever height the words leave
	_detail.add_child(pic)
	_detail.add_child(UI.heading(Loc.pick(p["name"])))
	if maxl > 1:
		var lv := HBoxContainer.new()
		lv.name = "Level"
		lv.add_theme_constant_override("separation", UI.S3)
		var lvl := Save.perm_level(id)
		lv.add_child(UI.label(Loc.pick(TXT["level"]) % [lvl, maxl], UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false))
		lv.add_child(_mid(UI.pips(lvl, maxl, 22)))
		_detail.add_child(lv)
	_detail.add_child(UI.rich(Loc.both(p["desc"]), UI.T_BODY))
	if owned:
		_detail.add_child(_status_plate("check", Loc.t("owned"), "jade", UI.GREEN_DEEP))
		return
	var cost := _cost(p)
	var gap := cost - _merit()
	var price := UI.hud_stat("coin", UI.INK, 30)
	price.name = "Price"
	(price.get_meta("value") as Label).text = str(cost)
	_detail.add_child(price)
	_detail.add_child(UI.label(Loc.pick(TXT["short"]) % gap if gap > 0 else Loc.pick(TXT["left"]) % -gap, UI.T_CAPTION, UI.INK_SOFT))
	_buy_btn = UI.primary(UI.button(Loc.t("btn_buy"), func(): _buy(p, cost), Vector2(0, 64)))
	_buy_btn.name = "Buy"
	_buy_btn.disabled = gap > 0
	_detail.add_child(_buy_btn)


func _hero_detail(h: Dictionary, band_h: float) -> void:
	var art := _hero_art(h)
	var frame: HP.ArtFrame
	if FACES.has(h["id"]):  # a face keeps its shape on a printed plate
		var band := Kit.plate(UI.INDIGO, Vector2(0, band_h))
		var mid := CenterContainer.new()
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(mid)
		band.add_child(mid)
		frame = HP.art_frame(Vector2(band_h - 16.0, band_h - 16.0), art, "red")
		mid.add_child(frame)
		_detail.add_child(band)
	else:
		frame = HP.art_frame(Vector2(DETAIL_W - 28.0, band_h), [art[0], SCENE], "red")
		_detail.add_child(frame)
	HP.load_art(frame)
	_detail.add_child(UI.heading(Loc.pick(h["name"])))
	_detail.add_child(UI.badge(Loc.pick(h["skill_name"]), "indigo"))
	_detail.add_child(UI.rich(Loc.both(h["desc"]), UI.T_BODY))
	_detail.add_child(UI.label(Loc.t("ally_shop_note"), UI.T_CAPTION, UI.INK_SOFT))
	_spacer()
	if HeroAlly.unlocked(h):
		_detail.add_child(_status_plate("check", Loc.t("ally_ready"), "jade", UI.GREEN_DEEP))
	else:
		var ep: Dictionary = Data.episode(str((h["episodes"] as Array)[0]))
		_detail.add_child(_status_plate("lock", Loc.t("ally_locked") % Loc.pick(ep.get("title", "")), "locked", UI.INK_SOFT))


func _spacer() -> void:
	var s := Control.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(s)


## Read-only plate where the button would be: a mark and words, so colour is never the only sign.
func _status_plate(kind: String, words: String, tone: String, ink: Color) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S2)
	var t := TextureRect.new()
	t.texture = UI.icon_tex(kind, 28, ink)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	hb.add_child(t)
	var l := UI.label(words, UI.T_BODY, ink)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	var c := UI.card(hb, tone)
	c.name = "State"
	return c


# ---- pictures ----------------------------------------------------------------------------------

func _hero_art(h: Dictionary) -> Array:
	if FACES.has(h["id"]):
		return [FACES[h["id"]], HP.PORTRAIT]
	return [str((h["episodes"] as Array)[0]) + "_card", HP.WHOLE]


func _good_pic(id: String, size_min: Vector2) -> Control:
	var ink: Color = PLATES.get(id, UI.PAPER_SHADE)
	var c := Kit.plate(ink, size_min)
	c.draw.connect(func():
		var e := minf(c.size.y * 0.7, 190.0)
		_draw_good(c, id, Rect2((c.size - Vector2(e, e)) * 0.5, Vector2(e, e)), ink))
	return c


## Heart and stake come from the upgrade cards, spear and oar from collect_kit.gd; the two cards are cut here alike.
func _draw_good(c: Control, id: String, r: Rect2, ground: Color) -> void:
	var fill := CardFace.motif_ink(ground)
	var line := UI.GOLD if ground == UI.HUD_BG else UI.INK
	match id:
		"hp":
			CardFace.draw_emblem(c, "heart", r, fill, line, ground)
		"stakes":
			CardFace.draw_emblem(c, "stake", r, fill, line, ground)
		"w_giao", "w_cheo":
			Kit.draw_weapon(c, id.trim_prefix("w_"), r, fill, line)
		"reroll":
			var face := [Vector2(0.24, 0.10), Vector2(0.76, 0.10), Vector2(0.76, 0.90), Vector2(0.24, 0.90)]
			Kit._cut(c, r, -16.0, face, UI.RED, line)
			Kit._cut(c, r, 12.0, face, fill, line)
			Kit._cut(c, r, 12.0, [Vector2(0.50, 0.32), Vector2(0.64, 0.50), Vector2(0.50, 0.68), Vector2(0.36, 0.50)], UI.GOLD, UI.INK)
		_:
			CardFace.draw_emblem(c, "coin", r, fill, line, ground)


# ---- buying ------------------------------------------------------------------------------------

func _buy(p: Dictionary, cost: int) -> void:
	if _merit() < cost or _owned(p):
		return
	Save.set_v("merit", _merit() - cost)
	if p.get("weapon", "") != "":
		var u: Array = Save.get_v("unlocks")
		if not u.has(p["weapon"]):
			u.append(p["weapon"])
	else:
		(Save.d["perm"] as Dictionary)[p["id"]] = Save.perm_level(p["id"]) + 1
	Save.save()
	Sfx.play("upgrade")
	var had_focus := _buy_btn != null and _buy_btn.has_focus()
	_refresh()
	_mark(_sel, true)
	_show_detail()
	if had_focus:  # the old button is gone: stay on the new one, or go back to the row
		var next: Button = _buy_btn if _buy_btn != null and not _buy_btn.disabled else _rows[_sel]
		next.grab_focus()
	var state := _detail.get_node_or_null("State") as Control
	if state:
		UI.enter(state, "pop")
