extends Control
## "Danh cho phu huynh: du lieu": a short, honest page about what the game stores and sends.
## Static text only (no _process). Strings: src/data/ui/privacy_page.json (pv_*). It is an AI draft and says it is not
## legal advice. Buttons lead to the existing parent area (delete data, play-time limit) and Settings (sound).
## Args: back (scene to return to, default "settings").

var args: Dictionary = {}


## Sections: [heading key, [paragraph keys]]. The tests check every key exists.
const SECTIONS: Array = [
	["pv_sum_h", ["pv_sum_1", "pv_sum_2", "pv_sum_3", "pv_sum_4", "pv_sum_5"]],
	["pv_stored_h", ["pv_stored_1", "pv_stored_2", "pv_stored_3", "pv_stored_4", "pv_stored_5"]],
	["pv_net_h", ["pv_net_1", "pv_net_2", "pv_net_3", "pv_net_4", "pv_net_5"]],
	["pv_delete_h", ["pv_delete_1", "pv_delete_2"]],
	["pv_sound_h", ["pv_sound_1"]],
	["pv_time_h", ["pv_time_1"]],
]


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("pv_title"), str(args.get("back", "settings")), args.get("back_args", {}))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("pv_draft"), 18, UI.RED))
	for sec: Array in SECTIONS:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		box.add_child(UI.label(Loc.t(str(sec[0])), 26, UI.RED))
		for k in sec[1]:
			box.add_child(UI.label("• " + Loc.t(str(k)), 20, UI.INK))
		if sec[0] == "pv_stored_h":
			box.add_child(UI.label(now_line(), 18, UI.INDIGO))
		elif sec[0] == "pv_delete_h":
			box.add_child(_btn(Loc.t("pv_open_parent"), func(): Fx.goto("parent")))
		elif sec[0] == "pv_sound_h":
			box.add_child(_btn(Loc.t("pv_open_settings"), func(): Fx.goto("settings")))
		elif sec[0] == "pv_time_h":
			box.add_child(_btn(Loc.t("pv_open_parent"), func(): Fx.goto("parent")))
		vb.add_child(UI.panel(box))
	vb.add_child(UI.label(Loc.t("pv_foot"), 16, Color(UI.INK, 0.75)))


func _btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 56))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(300, 56)
	return b


## A live line about this device. It says whether a nickname is set, never what it is.
static func now_line() -> String:
	var done := (Save.get_v("done", {}) as Dictionary).size()
	var cards := (Save.get_v("codex", []) as Array).size()
	var nick := str(Save.get_v("nickname", "")).strip_edges() != ""
	return Loc.t("pv_now") % [done, cards, Loc.t("pv_now_yes" if nick else "pv_now_no")]


## True when every button is at least 56 px tall.
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true
