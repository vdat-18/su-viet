extends SceneTree
## Headless tests for the contrast table of docs/ui/00-huong-thiet-ke.md section 2, and for the kit satellites
## (docs/ui/01-ui-kit.md T4): back chevron and first focus, toast, hint bubble, plain panel, sound limits.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ui_contrast_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

const MIN_RATIO := 4.5
## text token -> surfaces it may be printed on
const PAIRS := {
	"INK": ["PAPER_LIGHT", "PAPER", "PAPER_DARK", "GOLD_LIGHT", "WASH_RED", "WASH_INDIGO", "WASH_JADE", "PAPER_SHADE", "GOLD", "JADE"],
	"INK_SOFT": ["PAPER_LIGHT", "PAPER", "PAPER_DARK", "GOLD_LIGHT", "WASH_RED", "WASH_INDIGO", "WASH_JADE"],
	"RED": ["PAPER_LIGHT", "PAPER"],
	"RED_DEEP": ["PAPER_DARK", "WASH_RED", "GOLD_LIGHT"],
	"INDIGO": ["PAPER", "PAPER_DARK", "WASH_INDIGO"],
	"PAPER_LIGHT": ["RED", "RED_DEEP", "INDIGO", "GREEN"],
	"PAPER": ["HUD_BG"],
	"GOLD": ["HUD_BG", "INDIGO"],
	"GOLD_LIGHT": ["HUD_BG", "INDIGO"],
	"JADE_LIGHT": ["HUD_BG"],
	"RED_LIGHT": ["HUD_BG"],
	"GOLD_TEXT": ["PAPER", "PAPER_DARK", "GOLD_LIGHT"],
	"GREEN": ["PAPER_LIGHT", "PAPER"],
	"GREEN_DEEP": ["PAPER_DARK", "WASH_JADE"],
}
const FORBIDDEN := {
	"RED": ["PAPER_DARK", "WASH_RED", "WASH_INDIGO", "WASH_JADE", "HUD_BG"],
	"GREEN": ["PAPER_DARK", "WASH_RED", "WASH_INDIGO", "WASH_JADE"],
	"GOLD": ["PAPER", "PAPER_LIGHT", "PAPER_DARK"],
	"INK": ["RED"],
	"PAPER": ["JADE"],
	"INK_SOFT": ["PAPER_SHADE"],
}
## theme type -> [text colour, stylebox behind it]
const SLOTS := {
	"Button": [["font_color", "normal"], ["font_focus_color", "normal"], ["font_hover_color", "hover"], ["font_pressed_color", "pressed"], ["font_disabled_color", "disabled"]],
	"OptionButton": [["font_color", "normal"], ["font_focus_color", "normal"], ["font_hover_color", "hover"], ["font_pressed_color", "pressed"], ["font_disabled_color", "disabled"]],
	"CheckBox": [["font_color", "normal"], ["font_hover_color", "hover"], ["font_pressed_color", "pressed"], ["font_disabled_color", "disabled"]],
	"CheckButton": [["font_color", "normal"], ["font_hover_color", "hover"], ["font_pressed_color", "pressed"], ["font_disabled_color", "disabled"]],
	"LineEdit": [["font_color", "normal"], ["font_placeholder_color", "normal"], ["font_uneditable_color", "read_only"]],
	"TextEdit": [["font_color", "normal"], ["font_placeholder_color", "normal"], ["font_readonly_color", "read_only"]],
	"PopupMenu": [["font_color", "panel"], ["font_disabled_color", "panel"], ["font_hover_color", "hover"]],
	"ProgressBar": [["font_color", "fill"]],
}

var _pass := 0
var _fail := 0
var _save: Node
var UIS: GDScript
var Palette: GDScript
var T: Dictionary  # token name -> colour


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_save.path = "user://ui_contrast_test.json"
	_save.d = {"lang": "vi"}
	UIS = load("res://src/ui/ui.gd")
	Palette = load("res://src/core/palette.gd")
	T = UIS.get_script_constant_map()
	_table()
	_theme()
	await _back_and_focus()
	await _toast()
	await _hint()
	_plain_panel()
	_sounds()
	if FileAccess.file_exists(_save.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save.path))
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  " + what)


func _table() -> void:
	for a: String in PAIRS:
		for b: String in PAIRS[a]:
			var r: float = Palette.contrast_ratio(T[a], T[b])
			_check(r >= MIN_RATIO, "%s on %s: %.2f" % [a, b, r])
			_check(not (FORBIDDEN.get(a, []) as Array).has(b), "%s on %s is both allowed and forbidden" % [a, b])
	for a: String in FORBIDDEN:
		for b: String in FORBIDDEN[a]:
			if a == "GREEN" and b == "WASH_JADE":
				continue  # just passes on paper, still banned: GREEN_DEEP is the green for washes
			_check(Palette.contrast_ratio(T[a], T[b]) < MIN_RATIO, "%s on %s passes now: move it to the allowed pairs" % [a, b])


## The colour a box is filled with: read from the flat box, or from the middle of the baked block.
func _fill(sb: StyleBox) -> Color:
	if sb is StyleBoxFlat:
		return (sb as StyleBoxFlat).bg_color
	var tex: Texture2D = sb.get("tex")
	if tex == null:
		return Color(0, 0, 0, 0)
	var im := tex.get_image()
	return im.get_pixel(im.get_width() / 2, im.get_height() / 2)


func _theme() -> void:
	for contrast: bool in [false, true]:
		_save.set_v("high_contrast", contrast)
		var t: Theme = UIS.make_theme()
		for type: String in SLOTS:
			for s: Array in SLOTS[type]:
				var fg := t.get_color(s[0], type)
				var bg := _fill(t.get_stylebox(s[1], type))
				var what := "%s %s on %s" % [type, s[0], s[1]]
				var r: float = Palette.contrast_ratio(fg, bg)
				_check(bg.a > 0.9 and fg.a == 1.0 and r >= MIN_RATIO, "%s: %.2f" % [what, r])
				for a: String in FORBIDDEN:
					for b: String in FORBIDDEN[a]:
						_check(not (fg.to_html() == (T[a] as Color).to_html() and bg.to_html(false) == (T[b] as Color).to_html(false)), "%s is the forbidden %s on %s" % [what, a, b])
	_save.set_v("high_contrast", false)


func _back_and_focus() -> void:
	var host := Control.new()
	host.theme = UIS.make_theme()
	UIS.full(host)
	root.add_child(host)
	var body: VBoxContainer = UIS.page(host, "Khám phá")
	var first: Button = UIS.button("Chơi", func(): pass)
	body.add_child(first)
	var back := host.find_child("Back", true, false) as Button
	_check(back != null and back.icon != null and not back.text.contains("<"), "the back button carries a chevron, not a <")
	_check(UIS.is_back(back) and not UIS.is_back(first), "only the back button is the back button")
	_check(back.get_combined_minimum_size().y == 56.0, "the back button is still 56 high")
	for i in 4:
		await process_frame
	_check(root.gui_get_focus_owner() == first, "first focus skips the back button")
	host.queue_free()
	await process_frame


func _toast() -> void:
	var m: Node = (load("res://src/main.gd") as GDScript).new()
	var box := VBoxContainer.new()  # main itself stays out of the tree: only its toast is under test
	root.add_child(box)
	m.set("toast_box", box)
	var row_w := {}
	for on: bool in [true, false]:
		_save.set_v("cb_marks", on)
		for col: Color in [UIS.GOLD, UIS.GREEN, UIS.RED, UIS.INDIGO, UIS.INK]:
			var p: PanelContainer = m.call("_toast_panel", "Đã mở thẻ mới", col)
			box.add_child(p)
			await process_frame
			var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
			_check(sb.bg_color == UIS.PAPER_LIGHT and sb.border_color == col, "toast is opaque paper with a role border")
			var row := p.get_child(0)
			var mark := row.get_child(0) as Control
			_check(mark.size.x == 28.0 and mark.size.y == 28.0, "toast has a leading mark (%s, marks %s)" % [col.to_html(false), on])
			_check(not mark is TextureRect or (mark as TextureRect).texture != null, "toast icon is drawn")
			_check(row.get_child(1) is Label, "toast keeps its words")
			row_w[p.get_combined_minimum_size().x] = true
	_check(row_w.size() == 1, "every toast is equally wide")
	_save.set_v("cb_marks", true)
	box.queue_free()
	m.free()
	await process_frame


func _hint() -> void:
	var b := Button.new()
	b.position = Vector2(200, 200)
	root.add_child(b)
	var h: Node = (load("res://src/ui/hint_layer.gd") as GDScript).new()
	root.add_child(h)
	await h.show_for(b, "Bấm để quay lại")
	var sb := (h.get("_panel") as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	_check(h.is_showing() and sb.bg_color == UIS.PAPER_LIGHT and sb.border_width_top == 2, "hint bubble is light paper with a thin key line")
	h.queue_free()
	b.queue_free()
	await process_frame


func _plain_panel() -> void:
	var p: PanelContainer = UIS.ACCESS.plain_panel(null)
	var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
	_check(sb.bg_color == UIS.PAPER_LIGHT and sb.border_color == UIS.INK, "plain panel uses the tokens")
	p.free()


func _sounds() -> void:
	var sfx: Node = root.get_node("Sfx")
	_check(is_equal_approx(float(sfx.MIN_GAP["click"]), 0.05), "clicks are limited")
	(sfx.get("_last") as Dictionary).clear()
	_check(sfx.play("click") and not sfx.play("click"), "a second click in the same moment is dropped")
	for k: String in sfx.ALIAS:
		_check(ResourceLoader.exists("res://assets/audio/sfx_%s.wav" % sfx.ALIAS[k]), "%s has a sound to borrow" % k)
	_check(sfx.play("coin"), "coin is heard")
