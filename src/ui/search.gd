extends Control
## Global search: one box that finds people, dynasties, dictionary words, episodes and codex cards.
## Args: back (scene to return to, default "menu"). Logic lives in src/core/search_index.gd.

const SearchIndex = preload("res://src/core/search_index.gd")
const LIMIT := 60
const DEBOUNCE := 0.15
const KIND_KEYS := {
	"person": "sr_k_person", "dynasty": "sr_k_dynasty", "term": "sr_k_term",
	"episode": "sr_k_episode", "card": "sr_k_card",
}

static var _last_q := ""   # reopening the screen (back from a result) shows the same search

var args: Dictionary = {}
var _input: LineEdit
var _list: VBoxContainer
var _scroll: ScrollContainer
var _timer: Timer


func _ready() -> void:
	var content := UI.page(self, Loc.t("sr_title"), str(args.get("back", "menu")))
	content.add_theme_constant_override("separation", 10)
	_input = LineEdit.new()
	_input.placeholder_text = Loc.t("sr_ph")
	_input.custom_minimum_size = Vector2(0, 64)
	_input.add_theme_font_size_override("font_size", UI.fs(30))
	_input.add_theme_color_override("font_placeholder_color", Color(UI.INK, 0.55))
	_input.clear_button_enabled = true
	_input.text_changed.connect(_on_text)
	content.add_child(_input)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = DEBOUNCE
	_timer.timeout.connect(_refresh)
	add_child(_timer)
	_input.text = _last_q
	_refresh()
	if not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")):
		_input.grab_focus.call_deferred()  # a phone would pop its keyboard up at once


func _on_text(_t: String) -> void:
	_timer.start()


func _clear() -> void:
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()


func _refresh() -> void:
	_last_q = _input.text
	_clear()
	_scroll.scroll_vertical = 0
	var q := _input.text.strip_edges()
	if q.length() < SearchIndex.MIN_LEN:
		_list.add_child(UI.label(Loc.t("sr_empty"), 26, Color(UI.INK, 0.75)))
		return
	var found := SearchIndex.query(q, LIMIT)
	if found.is_empty():
		_list.add_child(UI.label(Loc.t("sr_none"), 26, UI.RED))
		_list.add_child(UI.label(Loc.t("sr_tip"), 21, Color(UI.INK, 0.75)))
		return
	for kind in SearchIndex.KINDS:
		var first := true
		for r in found:
			if r["kind"] != kind:
				continue
			if first:
				first = false
				_list.add_child(UI.label(Loc.t(KIND_KEYS[kind]), 22, UI.INDIGO))
			_list.add_child(_row(r))


func _row(r: Dictionary) -> Button:
	var route: String = r["route"]
	var go_args: Dictionary = (r["args"] as Dictionary).duplicate()
	go_args["back"] = "search"
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_font_size_override("font_size", UI.fs(21))
	var snip: String = r["snippet"]
	b.text = str(r["title"]) + ("\n" + snip if snip != "" else "")
	b.pressed.connect(func():
		Sfx.play("click")
		Fx.goto(route, go_args))
	return b
