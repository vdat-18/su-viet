extends RefCounted
## Opt-in widgets of the UI kit, reached through the forwarders on UI (docs/ui/01-ui-kit.md 4.4).
## SCAFFOLD: plain, working nodes without the new look until task T3 fills them in.

const SKIN := preload("res://src/ui/ui_skin.gd")


static func card(child: Control = null, _tone := "") -> PanelContainer:
	return UI.panel(child)


static func well(child: Control) -> PanelContainer:
	return UI.panel(child)


static func lacquer(child: Control) -> PanelContainer:
	return UI.hud_plate(child)


static func badge(text: String, _role := "indigo") -> PanelContainer:
	var p := UI.panel(UI.label(text, UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func seal(text: String, size := 64, color := UI.RED) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, UI.T_BODY, color, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.full(l)
	c.add_child(l)
	return c


static func band(kind := "fret", color := UI.RED, h := 16) -> TextureRect:
	var r := TextureRect.new()
	r.texture = SKIN.band(kind, color, h)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func misprint(l: Label, _color := UI.GOLD) -> Label:
	return l


static func heading(text: String, token := UI.T_H2, color := UI.RED) -> Label:
	return UI.label(text, token, color)


static func bar(_role := "", h := 20) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(0, h)
	p.show_percentage = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func pips(_done: int, total: int, size := 18) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size * total, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func selected(b: Button, _on := true) -> Button:
	return b


static func tone(b: Button, _tone: String) -> Button:
	return b


static func quiet(b: Button) -> Button:
	return b


static func button_icon(_kind: String, text: String, cb: Callable, min_size := Vector2(0, 56)) -> Button:
	return UI.button(text, cb, min_size)


static func icon_tex(kind: String, size := 28, color := UI.INK) -> Texture2D:
	return SKIN.icon(kind, size, color)


static func enter(_node: Control, _kind := "rise", _delay := 0.0) -> void:
	pass


static func stamp(_node: Control) -> void:
	pass


## True for a page's back button: meta `back`, or the older "< ..." label.
static func is_back(c: Object) -> bool:
	if c == null:
		return false
	return bool(c.get_meta("back", false)) or (c is Button and (c as Button).text.begins_with("<"))
