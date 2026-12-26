extends Control
## Profiles of historical figures (src/data/people.json, every entry traced to codex cards).
## Args: back (scene), person (person id to preselect).

const Map := preload("res://src/ui/vnmap.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const PEOPLE := "res://src/data/people.json"

var args: Dictionary = {}
var _people: Array = []
var _buttons: Array[Button] = []
var _detail: VBoxContainer
var _detail_scroll: ScrollContainer


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Map.s("people_title"), str(args.get("back", "menu")))
	_people = Map.read_json(PEOPLE).get("people", [])
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(400, 0)
	hb.add_child(lp)
	var ls := ScrollContainer.new()
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lp.add_child(ls)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ls.add_child(list)
	var start := 0
	for i in _people.size():
		var p: Dictionary = _people[i]
		if p["id"] == str(args.get("person", "")):
			start = i
		var b := UI.button(Loc.pick(p["name"]), func(): _show(i), Vector2(0, 52))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
		_buttons.append(b)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp.add_child(_detail_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	_detail_scroll.add_child(_detail)
	if not _people.is_empty():
		_show(start)


func _show(i: int) -> void:
	for ch in _detail.get_children():
		_detail.remove_child(ch)
		ch.queue_free()
	_detail_scroll.scroll_vertical = 0
	for k in _buttons.size():
		UI.selected(_buttons[k], k == i)
	var p: Dictionary = _people[i]
	_detail.add_child(UI.label(Loc.pick(p["name"]), 34, UI.RED))
	var years: Variant = p.get("years")
	if years is Dictionary:
		var note := "  " + Map.s("people_uncertain") if p.get("uncertain", false) else ""
		_detail.add_child(UI.label("%s: %s%s" % [Map.s("people_years"), Loc.pick(years), note], 22, UI.INDIGO))
	else:
		_detail.add_child(UI.label(Map.s("people_no_years"), 18, UI.INDIGO))
	_detail.add_child(UI.rich("[b]" + Loc.both(p["event"]) + "[/b]", 22))
	var card: Dictionary = Data.codex.get(p["line"]["card"], {})
	_detail.add_child(UI.label(Map.s("people_line"), 17, Color(UI.INK, 0.75)))
	var other := "\n[i]" + Loc.pick(p["line"], Loc.other()) + "[/i]" if Loc.bilingual else ""
	_detail.add_child(UI.rich("“" + Loc.pick(p["line"]) + "”" + other, 24))
	if not card.is_empty():
		# The trust label matters: some of these lines are legend.
		_detail.add_child(UI.rich(UI.kind_badge(str(card.get("kind", "true"))), 18))
		_detail.add_child(UI.label("%s: %s" % [Loc.t("source"), str(card.get("source", ""))], 15, Color(UI.INK, 0.7)))
	var ep := Data.episode(str(p["episode"]))
	var tex: Texture2D = Fx.tex(str((ep.get("art", {}) as Dictionary).get("card", "")))
	if tex:
		var art := TextureRect.new()
		art.texture = tex
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(0, 220)
		_detail.add_child(art)
		_detail.add_child(UI.label(Map.s("people_art"), 15, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	Map.episode_links(_detail, str(p["episode"]), "people")
