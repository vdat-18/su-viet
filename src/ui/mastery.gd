extends Control
## Weapon mastery marks and the collection of beaten enemy commanders (core/mastery_logic.gd).
## Optional args: back (default "explore"), tab ("cmd" | "weapons").

const M := preload("res://src/core/mastery_logic.gd")
const Kit := preload("res://src/ui/collect_kit.gd")
const HP := preload("res://src/ui/hub_parts.gd")
const Faces := preload("res://src/ui/card_face.gd")
const FACE := Vector2(116, 116)
## Portraits the stories already use. The commanders without a finished one get a printed shield instead.
const FACES := {
	"ep01_hongbang": "p_p_thuy_tinh", "ep04_haibatrung": "p_p_to_dinh", "ep05_batrieu": "p_p_luc_dan",
	"ep06_lynamde": "p_duong_san", "ep07_maithucloan_phunghung": "p_cao_chinh_binh", "ep11_bachdang938": "p_hoang_thao",
	"ep12_dinhbolinh": "p_do_canh_thac", "ep13_lehoan981": "p_hau_nhan_bao",
}
const PLATES := {"cung": UI.RED, "giao": UI.INDIGO, "cheo": UI.GREEN}  # as in the shop
const EDGE := 6  # room for focus rings and card shadows inside the scroll clip

var args: Dictionary = {}
var _body: VBoxContainer
var _scroll: ScrollContainer
var _built := false


func _ready() -> void:
	var content := UI.page(self, Loc.t("mst_title"), str(args.get("back", "explore")))
	var all := M.commanders(Data.episodes)
	var beaten := all.filter(func(c): return int(Save.d["stars"].get(c["episode"], 0)) > 0)  # watched only = 0 stars
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	content.add_child(row)
	var grp := ButtonGroup.new()
	var tabs := {}
	for t: String in ["cmd", "weapons"]:
		var text := Loc.t("mst_tab_wpn") if t == "weapons" else Loc.t("mst_tab_cmd") % [beaten.size(), all.size()]
		var cb := _show.bind(t, beaten, all.size() - beaten.size())
		var b: Button
		if t == "weapons":
			b = Kit.weapon_icon(UI.button(text, cb, Vector2(330, 56)), "cung")
			b.add_theme_constant_override("h_separation", UI.S2)
		else:
			b = UI.button_icon("book", text, cb, Vector2(330, 56))
		b.toggle_mode = true
		b.button_group = grp
		row.add_child(b)
		tabs[t] = b
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rim := MarginContainer.new()  # the clip is EDGE wider than the page, so the cards still line up with the tabs
	rim.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rim.add_theme_constant_override("margin_left", -EDGE)
	rim.add_theme_constant_override("margin_right", -EDGE)
	content.add_child(rim)
	rim.add_child(_scroll)
	var edge := MarginContainer.new()
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, EDGE)
	_scroll.add_child(edge)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", UI.S3)
	edge.add_child(_body)
	var start := "weapons" if str(args.get("tab", "")) == "weapons" else "cmd"
	tabs[start].button_pressed = true
	_show(start, beaten, all.size() - beaten.size())


func _show(tab: String, beaten: Array, waiting: int) -> void:
	for n in _body.get_children():
		_body.remove_child(n)
		n.queue_free()
	_scroll.scroll_vertical = 0
	var cards := _weapons() if tab == "weapons" else _commanders(beaten, waiting)
	_pass_drags(_body)
	if _built:
		UI.enter(_body, "fade")
	else:
		for i in mini(cards.size(), 8):
			UI.enter(cards[i], "rise", i * 0.03)
	_built = true


# ---- commanders ----------------------------------------------------------------------------------

func _commanders(beaten: Array, waiting: int) -> Array[Control]:
	var out: Array[Control] = []
	_body.add_child(_line("lantern", Loc.t("mst_note"), UI.T_BODY, UI.INK))
	if beaten.is_empty():
		var hint := _empty()
		_body.add_child(hint)
		out.append(hint)
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", UI.S3)
		grid.add_theme_constant_override("v_separation", UI.S3)
		_body.add_child(grid)
		var frames := []
		for c: Dictionary in beaten:
			var card := _commander(c)
			grid.add_child(card)
			out.append(card)
			if card.has_meta("face"):
				frames.append(card.get_meta("face"))
		HP.bake_all(get_tree(), frames)
	if waiting > 0:
		_body.add_child(_line("", Kit.counted("ck_more_cmd", waiting), UI.T_CAPTION, UI.INK_SOFT))
	return out


func _commander(c: Dictionary) -> PanelContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S4)
	vb.add_child(head)
	var face := _face(c)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", UI.S1)
	head.add_child(words)
	words.add_child(UI.heading(Loc.pick(c["name"]), UI.T_H3, UI.INK))
	words.add_child(_slip(c["kind"]))
	if not c["fate"].is_empty():
		var fate := UI.rich(Loc.both(c["fate"]), UI.T_BODY)
		fate.custom_minimum_size.x = 300
		words.add_child(fate)
	# the truth label of the fate and the button share the last line, at the bottom of the taller card of a pair too
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.S3)
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	vb.add_child(foot)
	var left: Control = Control.new() if c["fate"].is_empty() else _slip(c["fate_kind"])
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(left)
	foot.add_child(UI.button_icon("book", Loc.t("mst_codex"), func(): Fx.goto("codex", {"back": "mastery", "episode": c["episode"]}), Vector2(180, 56)))
	var card := UI.card(vb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.spine(card, c["kind"])
	if face is HP.ArtFrame:
		card.set_meta("face", face)
	return card


func _face(c: Dictionary) -> Control:
	if FACES.has(c["episode"]):
		return HP.art_frame(FACE, [FACES[c["episode"]], HP.PORTRAIT], "red")
	var plate := Kit.plate(UI.INDIGO, FACE)
	plate.draw.connect(func():
		var e := FACE.y * 0.62
		Faces.draw_emblem(plate, "shield", Rect2((plate.size - Vector2(e, e)) * 0.5, Vector2(e, e)), UI.GOLD, UI.INK, UI.INDIGO))
	return plate


## Truth label kept on one line: there is room for it here at every text size.
func _slip(kind: String) -> HBoxContainer:
	var s := Kit.kind_slip(kind)
	(s.get_meta("label") as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	return s


## Nothing won yet: an invitation, not an error.
func _empty() -> PanelContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S5)
	row.add_child(_picture(Kit.weapon_tex("giao", 96, UI.RED)))
	var l := UI.label(Loc.t("mst_empty"), UI.T_BODY_L)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	return UI.card(row, "gold")


## One sentence on an opaque strip (it lies straight on the page picture), with a small picture before it when `icon` is not "".
func _line(icon: String, text: String, size: int, color: Color) -> PanelContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	if icon != "":
		row.add_child(_picture(UI.icon_tex(icon, 28, UI.RED)))
	var l := UI.label(text, size, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	return UI.card(row, "locked")


func _picture(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A finger swipe that starts on a card or a text must reach the scroller; buttons keep their own input.
func _pass_drags(n: Node) -> void:
	if n is Control and not n is BaseButton and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for child in n.get_children():
		_pass_drags(child)


# ---- weapons -------------------------------------------------------------------------------------

func _weapons() -> Array[Control]:
	var out: Array[Control] = []
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	_body.add_child(row)
	for w: String in M.WEAPONS:
		var card := _weapon(w, M.record_of(Save.get_v("mastery", {}), w))
		row.add_child(card)
		out.append(card)
	return out


func _weapon(w: String, rec: Dictionary) -> PanelContainer:
	var got := M.marks(rec)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	var plate := Kit.plate(PLATES[w], Vector2(0, 132 if UI.fs(UI.T_BODY) <= UI.T_BODY else 104))
	plate.draw.connect(func():
		var e := plate.size.y * 0.74
		Kit.draw_weapon(plate, w, Rect2((plate.size - Vector2(e, e)) * 0.5, Vector2(e, e)), UI.PAPER_LIGHT))
	vb.add_child(plate)
	if got.size() == M.MARKS.size():
		var seal := UI.seal(Loc.t("ck_master").replace(" ", "\n"), 64, UI.INDIGO if w == "cung" else UI.RED)  # stacked words keep it at its small size
		seal.name = "MasterSeal"
		plate.add_child(seal)
		var px := seal.custom_minimum_size.x
		seal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		seal.offset_right = -UI.S3
		seal.offset_left = -UI.S3 - px
		seal.offset_top = UI.S3
		seal.offset_bottom = UI.S3 + px
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S3)
	vb.add_child(head)
	var title := UI.misprint(UI.heading(Loc.t("w_" + w), UI.T_H2))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var coins := UI.pips(got.size(), M.MARKS.size(), 22)
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(coins)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", UI.S1)
	for k: String in ["wins", "combo", "dodges"]:
		stats.add_child(_stat(Loc.t("mst_" + k), rec[k]))
	vb.add_child(UI.well(stats))
	var marks := VBoxContainer.new()
	marks.add_theme_constant_override("separation", UI.S2)
	vb.add_child(marks)
	for id: String in M.MARKS:
		marks.add_child(_mark(id, got.has(id), rec[M.MARKS[id][0]]))
	var card := UI.card(vb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


## "Battles won: %d" set as two columns: the words left, the number right.
func _stat(text: String, n: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	var l := UI.label(text.replace("%d", "").strip_edges().trim_suffix(":"), UI.T_BODY)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var num := UI.label(str(n), UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
	num.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	num.custom_minimum_size.x = 64
	row.add_child(num)
	return row


## One mark: a gold star when earned, else an empty star and how far along it is.
func _mark(id: String, has: bool, have: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	var star := UI.stars(1 if has else 0, 22, 1)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star)
	var l := UI.label(Loc.t("mst_m_" + id), UI.T_BODY, UI.INK if has else UI.INK_SOFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if not has:
		var n := UI.label("%d/%d" % [have, M.MARKS[id][1]], UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT, false)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
	return row
