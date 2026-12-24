extends Control
## "Leo bac nam thang" (Climb the Year Ladder): two events, tap the one that happened FIRST. 12 rungs, the gap
## between the two years shrinks as you climb; a wrong answer slips one rung (never game over).
## Logic: src/core/year_ladder.gd (years come from src/data/guess_year.json and today.json, exact "true" entries only).
## Static screens: the ladder strip redraws only when the rung changes; no tweens, no per-frame work.
## Save keys: yld_top (highest rung reached, 1..12), yld_summits (times at the top), yld_runs (climbs started).
## Args: back (scene to return to, default "explore"), seed (int, fixed questions for tests).

const YL := preload("res://src/core/year_ladder.gd")
const Palette := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _n := 0
var _rung := 1
var _used: Dictionary = {}
var _avoid: Array = []
var _pair: Dictionary = {}
var _answered := false
var _answers := 0
var _rights := 0
var _streak := 0
var _best_streak := 0
var _picks: Array[Button] = []
var _ladder: Ladder


## The 12-step strip: bars grow to the right, filled up to the current rung. Redraws only when set_rung is called.
class Ladder extends Control:
	const Pal := preload("res://src/core/palette.gd")
	var rung := 1

	func _init() -> void:
		custom_minimum_size = Vector2(0, 84)

	func set_rung(r: int) -> void:
		if r != rung:
			rung = r
			queue_redraw()

	func _draw() -> void:
		var n: int = preload("res://src/core/year_ladder.gd").RUNGS
		var w := size.x / n
		var font := ThemeDB.fallback_font
		for i in n:
			var h := 24.0 + (size.y - 28.0) * float(i) / float(n - 1)
			var r := Rect2(i * w + 3.0, size.y - h, w - 6.0, h)
			var done := (i + 1) < rung
			var here := (i + 1) == rung
			var c := Pal.pick("warn", Color("d9a12b")) if here else (Pal.pick("ok", Color("3f6b3a")) if done else Color("e6d2a5"))
			draw_rect(r, c)
			draw_rect(r, Color("3b2416"), false, 2.0 if here else 1.0)
			var tc := Color("3b2416") if (here or not done) else Color("f4e6c8")
			draw_string(font, Vector2(r.position.x, size.y - 6.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, tc)


func _ready() -> void:
	var content := UI.page(self, Loc.t("yld_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if YL.count() < 4:
		_body.add_child(UI.label(Loc.t("yld_empty"), 24, UI.RED))
		return
	show_home()


func _unhandled_key_input(ev: InputEvent) -> void:
	if _answered or _pair.is_empty() or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var k := (ev as InputEventKey).keycode
	if k == KEY_1 or k == KEY_KP_1:
		answer("a")
		get_viewport().set_input_as_handled()
	elif k == KEY_2 or k == KEY_KP_2:
		answer("b")
		get_viewport().set_input_as_handled()


func _clear() -> void:
	_picks.clear()
	_ladder = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


# ---- save ----------------------------------------------------------------------------------------

func _num(key: String) -> int:
	return int(Save.get_v(key, 0))


func _record() -> void:
	var top := maxi(_num("yld_top"), mini(_rung, YL.RUNGS))
	Save.set_v("yld_top", top)
	if _rung >= YL.SUMMIT:
		Save.set_v("yld_summits", _num("yld_summits") + 1)
	Save.save()


# ---- screens -------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("yld_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("yld_label"), 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("yld_best") % [maxi(1, _num("yld_top")), YL.RUNGS, _num("yld_summits")], 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("yld_note"), 18, UI.RED))
	vb.add_child(UI.label(Loc.t("yld_keys"), 18, UI.INDIGO))
	var b: Button = UI.button(Loc.t("yld_start"), func(): start(), Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(b)
	_focus(b)


func start() -> void:
	_n = 0
	_rung = 1
	_used = {}
	_avoid = []
	_answers = 0
	_rights = 0
	_streak = 0
	_best_streak = 0
	Save.set_v("yld_runs", _num("yld_runs") + 1)
	Save.save()
	_ask()


func _header(vb: Control) -> void:
	_ladder = Ladder.new()
	_ladder.rung = _rung
	vb.add_child(_ladder)
	var r := mini(_rung, YL.RUNGS)
	vb.add_child(UI.label("%s   -   %s" % [Loc.t("yld_rung") % [r, YL.RUNGS], Loc.t("yld_tier_%d" % YL.tier_of(r))], 22, UI.INDIGO))


func _ask() -> void:
	if _rung >= YL.SUMMIT:
		_show_summit()
		return
	_pair = YL.next_pair(_seed, _n, _rung, _used, _avoid)
	if _pair.is_empty():
		_used = {}   # every pair was shown: start the pairs over
		_pair = YL.next_pair(_seed, _n, _rung, _used, _avoid)
	if _pair.is_empty():
		_clear()
		_body.add_child(UI.label(Loc.t("yld_empty"), 24, UI.RED))
		return
	_used[_pair["key"]] = true
	_answered = false
	_clear()
	_header(_body)
	_body.add_child(UI.label(Loc.t("yld_q"), 30, UI.RED))
	var row := VBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var which := ["a", "b"]
	for i in 2:
		var ev: Dictionary = _pair[which[i]]
		var w: String = which[i]
		var b: Button = UI.button(Loc.t("yld_pick") % [i + 1, Loc.t("yld_e_" + str(ev["key"]))], func(): answer(w), Vector2(0, 120))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		_picks.append(b)
	_focus(_picks[0])


func answer(choice: String) -> void:
	if _answered or _pair.is_empty():
		return
	_answered = true
	var ok := YL.is_right(_pair, choice)
	_answers += 1
	if ok:
		_rights += 1
		_streak += 1
		_best_streak = maxi(_best_streak, _streak)
	else:
		_streak = 0
	var before := _rung
	_rung = YL.after(_rung, ok)
	_n += 1
	_avoid = [_pair["a"]["id"], _pair["b"]["id"]]
	_record()
	_show_result(ok, before)


static func fmt_year(y: int) -> String:
	return (Loc.t("yld_year_bce") % (-y)) if y < 0 else (Loc.t("yld_year_ce") % y)


func _show_result(ok: bool, before: int) -> void:
	_clear()
	_header(_body)
	var msg := ""
	if ok:
		msg = Loc.t("yld_ok_up_summit") if _rung >= YL.SUMMIT else Loc.t("yld_ok_up")
	else:
		msg = Loc.t("yld_bad_stay") if before <= 1 else Loc.t("yld_bad_drop")
	_body.add_child(UI.label(msg, 28, Palette.color("ok") if ok else Palette.color("bad")))
	var vb := _scroll()
	var first: String = str(_pair["first"])
	for w in ["a", "b"]:
		var ev: Dictionary = _pair[w]
		var mark := Loc.t("yld_first_mark") if w == first else Loc.t("yld_later_mark")
		vb.add_child(UI.label(Loc.t("yld_e_" + str(ev["key"])), 24, UI.INK))
		vb.add_child(UI.label(Loc.t("yld_line") % [mark, fmt_year(int(ev["y"]))], 24, UI.GREEN if w == first else UI.INDIGO))
	var gap := int(_pair["gap"])
	vb.add_child(UI.label(Loc.t("yld_gap_one") if gap == 1 else Loc.t("yld_gap") % gap, 22, UI.INK))
	vb.add_child(UI.label(Loc.t("yld_stats") % [_answers, _rights, _best_streak], 20, UI.INDIGO))
	var nb: Button = UI.button(Loc.t("yld_next"), func(): _ask(), Vector2(0, 64))
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(nb)
	_focus(nb)


func _show_summit() -> void:
	_clear()
	_header(_body)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("yld_summit_title"), 34, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("yld_summit_text"), 24, UI.INK))
	vb.add_child(UI.label(Loc.t("yld_stats") % [_answers, _rights, _best_streak], 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("yld_best") % [maxi(1, _num("yld_top")), YL.RUNGS, _num("yld_summits")], 20, UI.GOLD_TEXT))
	var b: Button = UI.button(Loc.t("yld_again"), func(): _seed += 1; start(), Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(b)
	_focus(b)
