extends Control
## Sử Ký: the illustrated codex. Every card carries a trust label (true / legend / fiction) and a source.

var args: Dictionary = {}
var _detail: VBoxContainer
var _list: VBoxContainer
var _filter := "all"


func _ready() -> void:
	var back: String = str(args.get("back", "timeline"))
	var content := UI.page(self, Loc.t("codex_title"), back)
	_filter = str(args.get("episode", "all"))
	var info := UI.label("%d/%d  %s" % [(Save.get_v("codex") as Array).size(), Data.codex.size(), Loc.t("codex_hint")], 20, Color(UI.INK, 0.7))
	content.add_child(info)
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(430, 0)
	hb.add_child(lp)
	var sc := ScrollContainer.new()
	lp.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	sc.add_child(_list)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	var rs := ScrollContainer.new()
	rp.add_child(rs)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	rs.add_child(_detail)
	_fill()
	var first := ""
	for ep in Data.episodes:
		for c in ep.get("codex", []):
			if Save.has_codex(c["id"]) and (_filter == "all" or ep["id"] == _filter):
				first = c["id"]
				break
		if first != "":
			break
	if first != "":
		_show(first)
	else:
		_detail.add_child(UI.label(Loc.t("codex_empty"), 24, Color(UI.INK, 0.7)))


func _fill() -> void:
	for ep in Data.episodes:
		if _filter != "all" and ep["id"] != _filter:
			continue
		_list.add_child(UI.label(Loc.pick(ep.get("year", "")) + " - " + Loc.pick(ep.get("title", "")), 18, UI.INDIGO))
		for c in ep.get("codex", []):
			var have := Save.has_codex(c["id"])
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = ("  " + Loc.pick(c["title"])) if have else ("  ???")
			b.disabled = not have
			b.custom_minimum_size = Vector2(0, 44)
			var cid: String = c["id"]
			b.pressed.connect(func():
				Sfx.play("click")
				_show(cid))
			_list.add_child(b)


func _show(id: String) -> void:
	for ch in _detail.get_children():
		ch.queue_free()
	var c: Dictionary = Data.codex[id]
	_detail.add_child(UI.label(Loc.pick(c["title"]), 34, UI.RED))
	if Loc.bilingual:
		_detail.add_child(UI.label(Loc.pick(c["title"], Loc.other()), 22, Color(UI.INK, 0.65)))
	var badge := UI.rich(UI.kind_badge(str(c.get("kind", "true"))), 20)
	_detail.add_child(badge)
	var body := UI.rich(Loc.both(c["body"]), 23)
	body.custom_minimum_size = Vector2(620, 0)
	_detail.add_child(body)
	if c.has("source"):
		_detail.add_child(UI.label(Loc.t("source") + ": " + str(c["source"]), 17, Color(UI.INK, 0.65)))
	var vocab: Array = c.get("vocab", [])
	if not vocab.is_empty():
		_detail.add_child(UI.label(Loc.t("vocab_title"), 24, UI.INDIGO))
		for v in vocab:
			_detail.add_child(UI.label("%s  =  %s" % [str(v["en"]), str(v["vi"])], 21))
	_detail.add_child(UI.button(Loc.t("btn_ask_tutor"), func(): Fx.goto("tutor", {"back": "codex", "ask": Loc.pick(c["title"])}), Vector2(280, 50)))
