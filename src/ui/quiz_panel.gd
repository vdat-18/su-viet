extends Control
## One multiple-choice question, shown by a character. Emits answered(ok) then closed.

signal answered(ok: bool)
signal closed

var question: Dictionary = {}
var title_key := "quiz_title"
var npc := "ong_su"
var _done := false
var _buttons: Array = []
var _order: Array = []
var _fb: RichTextLabel
var _next: Button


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
	var pn := UI.panel()
	pn.custom_minimum_size = Vector2(980, 0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	pn.add_child(hb)
	var pic := UI.tex_rect("p_" + npc)
	pic.custom_minimum_size = Vector2(190, 190)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	vb.add_child(UI.label(Loc.t(title_key), 28, UI.RED))
	var q := UI.rich(Loc.both(question.get("q", "")), 24)
	vb.add_child(q)
	_order = range((question.get("choices", []) as Array).size())
	_order.shuffle()
	for i in _order:
		var ch: Variant = question["choices"][i]
		var b := UI.button(Loc.both(ch).replace("[i]", "").replace("[/i]", ""), func(): _pick(i), Vector2(0, 56))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		_buttons.append([i, b])
	_fb = UI.rich("", 21)
	_fb.visible = false
	vb.add_child(_fb)
	_next = UI.button(Loc.t("btn_continue"), func(): closed.emit(), Vector2(240, 52))
	_next.visible = false
	vb.add_child(_next)
	c.add_child(pn)


func _pick(i: int) -> void:
	if _done:
		return
	_done = true
	var ok: bool = i == int(question.get("answer", 0))
	for pair in _buttons:
		var b: Button = pair[1]
		b.disabled = true
		if pair[0] == int(question.get("answer", 0)):
			b.add_theme_stylebox_override("disabled", UI.box(Color("bfe0a8"), UI.GREEN, 14, 4, 16))
		elif pair[0] == i:
			b.add_theme_stylebox_override("disabled", UI.box(Color("f0b4a8"), UI.RED, 14, 4, 16))
	_fb.visible = true
	var head := "[b][color=#3f6b3a]" + Loc.t("quiz_right") + "[/color][/b]" if ok else "[b][color=#b8321f]" + Loc.t("quiz_wrong") + "[/color][/b]"
	_fb.text = head + "  " + Loc.both(question.get("explain", ""))
	_next.visible = true
	Sfx.play("good" if ok else "bad")
	answered.emit(ok)
