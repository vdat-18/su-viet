extends PanelContainer
## Small reusable "Ban co biet?" card: one verbatim codex sentence with its trust label and source.
##   parent.add_child(preload("res://src/ui/tip_card.gd").make())
## Cards come from src/core/didyouknow.gd. The label is words plus a symbol, never colour alone.
## Not wired into any screen. If there is no tip the card hides itself.

const DYK := preload("res://src/core/didyouknow.gd")
const MARKS := {"true": "✔", "legend": "◆", "fiction": "✎"}

var tip: Dictionary = {}
var _box: VBoxContainer


static func make() -> Control:
	var c := new()
	c.tip = DYK.random_tip()
	return c


func _ready() -> void:
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)
	if not Loc.language_changed.is_connected(_build):
		Loc.language_changed.connect(_build)
	_build()


## Show another tip.
func next_tip() -> void:
	tip = DYK.random_tip()
	_build()


func _build() -> void:
	if _box == null:
		return
	for ch in _box.get_children():
		_box.remove_child(ch)
		ch.queue_free()
	if tip.is_empty():
		visible = false
		return
	visible = true
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_box.add_child(head)
	head.add_child(UI.label(Loc.t("pq_dyk"), 24, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	head.add_child(badge(str(tip.get("kind", "true"))))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UI.button(Loc.t("pq_dyk_more"), next_tip, Vector2(150, 56)))
	var body := UI.label(Loc.pick(tip["text"]), 22, UI.INK)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(body)
	if Loc.bilingual:
		var other := Loc.pick(tip["text"], Loc.other())
		if other != "" and other != Loc.pick(tip["text"]):
			_box.add_child(UI.label(other, 18, UI.INDIGO))
	_box.add_child(UI.label(Loc.t("pq_dyk_src") % str(tip.get("source", "")), 16, UI.INDIGO))


## Trust-label badge: symbol + word on a tinted chip.
static func badge(kind: String) -> Control:
	if not MARKS.has(kind):
		kind = "true"
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	var col: Color = {"true": UI.GREEN, "legend": UI.GOLD, "fiction": UI.INDIGO}[kind]
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", sb)
	var l := UI.label("%s %s" % [MARKS[kind], Loc.t("pq_kind_" + kind)], 18, Color.WHITE if kind != "legend" else UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	chip.add_child(l)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip
