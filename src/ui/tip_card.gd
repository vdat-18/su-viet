extends PanelContainer
## Small reusable "Ban co biet?" card: one verbatim codex sentence with its trust label and source.
##   parent.add_child(preload("res://src/ui/tip_card.gd").make())
## Cards come from src/core/didyouknow.gd. The label is words plus a symbol, never colour alone.
## If there is no tip the card hides itself.

const DYK := preload("res://src/core/didyouknow.gd")
const TRUTH := preload("res://src/ui/truth_badge.gd")

var tip: Dictionary = {}
var _box: VBoxContainer


static func make() -> Control:
	var c := new()
	c.tip = DYK.random_tip()
	return c


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.PARTS._card_box(""))  # a flat card: this often sits inside a sheet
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
	head.add_child(_title())
	head.add_child(badge(str(tip.get("kind", "true"))))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UI.quiet(UI.button(Loc.t("pq_dyk_more"), next_tip, Vector2(150, 56))))
	var body := UI.label(Loc.pick(tip["text"]), UI.T_BODY, UI.INK)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(body)
	if Loc.bilingual:
		var other := Loc.pick(tip["text"], Loc.other())
		if other != "" and other != Loc.pick(tip["text"]):
			_box.add_child(UI.label(other, UI.T_CAPTION, UI.INDIGO))
	_box.add_child(UI.label(Loc.t("pq_dyk_src") % str(tip.get("source", "")), UI.T_CAPTION, UI.INK_SOFT))


func _title() -> Label:
	var l := UI.heading(Loc.t("pq_dyk"), UI.T_H3, UI.INDIGO)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## Trust-label badge: symbol + word on a filled pill.
static func badge(kind: String) -> Control:
	if not TRUTH.FILL.has(kind):
		kind = "true"
	return TRUTH.make(kind, Loc.t("pq_kind_" + kind))
