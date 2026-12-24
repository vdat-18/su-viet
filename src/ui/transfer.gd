extends Control
## Back up and move progress with a text code ("mã chuyển"). Route "transfer"; args.back = screen to return to.
## Everything stays on the device: the code is only shown, copied to the clipboard, or pasted back in.

const Transfer := preload("res://src/core/transfer.gd")

var args: Dictionary = {}
var _code_box: TextEdit
var _info: Label
var _in: TextEdit
var _msg: Label
var _confirm: VBoxContainer
var _pending: Dictionary = {}


func _ready() -> void:
	var content := UI.page(self, Transfer.text("tr_title"), str(args.get("back", "settings")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pn)
	vb.add_child(UI.label(Transfer.text("tr_intro"), 18, Color(UI.INK, 0.8)))
	_export_section(vb)
	_import_section(vb)


func _export_section(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Transfer.text("tr_export_head"), 26, UI.INDIGO))
	_code_box = _box(false)
	vb.add_child(_code_box)
	_info = UI.label("", 18, Color(UI.INK, 0.8))
	vb.add_child(_info)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	hb.add_child(UI.button(Transfer.text("tr_make"), _make, Vector2(200, 48)))
	hb.add_child(UI.primary(UI.button(Transfer.text("tr_copy"), func():
		DisplayServer.clipboard_set(_code_box.text)
		Fx.main.toast(Transfer.text("tr_copied")), Vector2(220, 48))))
	_make()


func _make() -> void:
	var code := Transfer.export_code()
	_code_box.text = code
	var s := Transfer.summary()
	_info.text = Transfer.text("tr_info") % [code.length(), s["done"], s["stars"], s["codex"]]
	var warn := Transfer.warning_text()
	if warn != "":
		_info.text += "\n" + warn


func _import_section(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Transfer.text("tr_import_head"), 26, UI.INDIGO))
	_in = _box(true)
	_in.placeholder_text = Transfer.text("tr_import_hint")
	vb.add_child(_in)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	hb.add_child(UI.button(Transfer.text("tr_paste"), func():
		_in.text = DisplayServer.clipboard_get().substr(0, Transfer.MAX_CODE_CHARS + 1), Vector2(240, 48)))
	hb.add_child(UI.primary(UI.button(Transfer.text("tr_check"), _check, Vector2(200, 48))))
	_msg = UI.label("", 20, UI.RED)
	vb.add_child(_msg)
	_confirm = VBoxContainer.new()
	_confirm.add_theme_constant_override("separation", 8)
	_confirm.visible = false
	vb.add_child(_confirm)
	if Transfer.undo_code() != "":
		var undo := UI.button(Transfer.text("tr_undo"), _undo, Vector2(300, 48))
		undo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vb.add_child(undo)


func _box(editable: bool) -> TextEdit:
	var t := TextEdit.new()
	t.editable = editable
	t.tab_input_mode = false  # Tab moves on instead of typing a tab (keyboard trap)
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.custom_minimum_size = Vector2(0, 110)
	t.add_theme_font_size_override("font_size", UI.fs(16))
	t.add_theme_color_override("font_color", UI.INK)
	t.add_theme_color_override("font_readonly_color", UI.INK)
	t.add_theme_stylebox_override("normal", UI.box(Color.WHITE, UI.INK, 8, 2, 10))
	t.add_theme_stylebox_override("read_only", UI.box(Color.WHITE, UI.INK, 8, 2, 10))
	t.add_theme_stylebox_override("focus", UI.box(Color.WHITE, UI.RED, 8, 3, 10))
	return t


## Validate the pasted code. Nothing changes until the pupil confirms.
func _check() -> void:
	_clear_confirm()
	var r := Transfer.decode(_in.text.substr(0, Transfer.MAX_CODE_CHARS + 1))
	if not bool(r["ok"]):
		_say(Transfer.text("tr_error") % Transfer.text(str(r["err"])), true)
		return
	_pending = r["data"]
	_msg.text = ""
	var now := Transfer.summary()
	var s: Dictionary = r["summary"]
	_confirm.visible = true
	_confirm.add_child(UI.label(Transfer.text("tr_confirm_head"), 24, UI.RED))
	_confirm.add_child(UI.label(Transfer.text("tr_confirm_now") % [now["done"], now["stars"], now["codex"], now["merit"]], 20))
	_confirm.add_child(UI.label(Transfer.text("tr_confirm_new") % [s["done"], s["stars"], s["codex"], s["merit"]], 20))
	_confirm.add_child(UI.label(Transfer.text("tr_confirm_warn"), 18, Color(UI.INK, 0.8)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_confirm.add_child(hb)
	hb.add_child(UI.button(Transfer.text("tr_confirm_no"), _clear_confirm, Vector2(220, 48)))
	hb.add_child(UI.primary(UI.button(Transfer.text("tr_confirm_yes"), _do_import, Vector2(260, 48))))


func _do_import() -> void:
	if _pending.is_empty():
		return
	Transfer.apply(_pending)
	_after(Transfer.text("tr_done"))


func _undo() -> void:
	var r := Transfer.decode(Transfer.undo_code())
	if bool(r["ok"]):
		Transfer.apply(r["data"])
		_after(Transfer.text("tr_undone"))


## Reload the screen so every figure and the undo button show the new state.
func _after(msg: String) -> void:
	Fx.main.toast(Transfer.text("tr_ok") % msg)
	Fx.goto("transfer", args)


func _clear_confirm() -> void:
	_pending = {}
	_confirm.visible = false
	for c in _confirm.get_children():
		c.queue_free()


## Messages start with a word (Error / Done), never colour alone.
func _say(text: String, bad: bool) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", UI.RED if bad else UI.GREEN)
