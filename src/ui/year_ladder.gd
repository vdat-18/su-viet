extends Control
## "Leo bac nam thang" (Climb the Year Ladder): two events, tap the one that happened FIRST. 12 rungs, the gap
## between the two years shrinks as you climb; a wrong answer slips one rung (never game over).
## Logic: src/core/year_ladder.gd (years come from src/data/guess_year.json and today.json, exact "true" entries only).
## Static screens: the ladder strip redraws only when the rung changes; no tweens, no per-frame work.
## Save keys: yld_top (highest rung reached, 1..12), yld_summits (times at the top), yld_runs (climbs started).
## Args: back (scene to return to, default "explore"), seed (int, fixed questions for tests).

const YL := preload("res://src/core/year_ladder.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const LOW := 600.0  # a viewport under this height gets a shorter strip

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
var _shown := 1  # rung on the plaque


## The 12-step strip: a stair up to the right, filled up to the current rung, with a flag on it. Redraws only when
## set_rung is called.
class Ladder extends Control:
	const Pal := preload("res://src/core/palette.gd")
	const FLAG := 26.0  # head room over the top step
	var rung := 1

	func _init(r := 1, h := 100.0) -> void:
		rung = r
		custom_minimum_size = Vector2(0, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_rung(r: int) -> void:
		if r != rung:
			rung = r
			queue_redraw()

	func _draw() -> void:
		var n: int = preload("res://src/core/year_ladder.gd").RUNGS
		var w := size.x / n
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var low := 26.0
		for i in n:
			var h := low + (size.y - FLAG - low) * float(i) / float(n - 1)
			var r := Rect2(i * w + 2.0, size.y - h, w - 4.0, h)
			var done := (i + 1) < rung
			var here := (i + 1) == rung
			var c := Pal.pick("warn", Color("d9a12b")) if here else (Pal.pick("ok", Color("3f6b3a")) if done else UI.PAPER_SHADE)
			draw_rect(r, c)
			draw_rect(Rect2(r.position, Vector2(r.size.x, 5.0)), c.lightened(0.35))
			draw_rect(r, UI.INK if here or done else UI.INK_SOFT, false, 3.0 if here else 2.0)
			var tc := UI.INK if (here or not done) else UI.PAPER_LIGHT
			draw_string(font, Vector2(r.position.x, size.y - 6.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, tc)
			if i + 1 == mini(rung, n):
				var foot := Vector2(r.get_center().x - 8.0, r.position.y)
				draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -24), foot + Vector2(22, -17), foot + Vector2(0, -9)]), UI.RED)
				draw_line(foot, foot + Vector2(0, -25), UI.INK, 3.0)


func _ready() -> void:
	var content := Shell.open(self, Loc.t("yld_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("yld_intro")]), "keys": Loc.t("yld_keys")})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if YL.count() < 4:
		Shell.intro(_body, {"steps": [Loc.t("yld_empty")]})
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
	var top := _num("yld_top")
	var own := VBoxContainer.new()
	own.add_theme_constant_override("separation", UI.S3)
	own.add_child(UI.label(Loc.t("yld_label"), UI.T_CAPTION, UI.INDIGO))
	if top > 0:  # how far you have come
		own.add_child(UI.label(_best_text(), UI.T_BODY, UI.GOLD_TEXT))
		own.add_child(Ladder.new(top, 80.0))
	for l: Control in own.get_children():
		l.custom_minimum_size.x = 600.0
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("yld_intro")]), "keys": Loc.t("yld_keys"), "body": own,
		"seal": "best" if _num("yld_summits") > 0 else "", "note": Loc.t("yld_note"),
		"start_text": Loc.t("yld_start"), "start": start})


func _best_text() -> String:
	return Loc.t("yld_best") % [maxi(1, _num("yld_top")), YL.RUNGS, _num("yld_summits")]


func start() -> void:
	_n = 0
	_rung = 1
	_used = {}
	_avoid = []
	_answers = 0
	_rights = 0
	_streak = 0
	_best_streak = 0
	_shown = 1
	Save.set_v("yld_runs", _num("yld_runs") + 1)
	Save.save()
	_ask()


func _low() -> bool:
	return get_viewport_rect().size.y < LOW


func _strip(h := 100.0) -> void:
	_ladder = Ladder.new(_rung, 72.0 if _low() else h)
	_body.add_child(_ladder)


## The plaque: the rung, then right answers out of all answers.
func _tally() -> void:
	var rung := Shell.stat(_body.get_parent(), "rung", "stake")
	rung.text = Loc.t("yld_rung") % [mini(_rung, YL.RUNGS), YL.RUNGS]
	Shell.stat(_body.get_parent(), "right", "check").text = "%d/%d" % [_rights, _answers]
	if _rung > _shown:
		Shell.bump(rung)
	_shown = _rung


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
		Shell.intro(_body, {"steps": [Loc.t("yld_empty")]})
		return
	_used[_pair["key"]] = true
	_answered = false
	_clear()
	_tally()
	_strip()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UI.S4)
	var q := UI.heading(Loc.t("yld_q"), UI.T_H2)
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(q)
	top.add_child(UI.badge(Loc.t("yld_tier_%d" % YL.tier_of(mini(_rung, YL.RUNGS)))))
	_body.add_child(top)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S5)
	_body.add_child(row)
	var which := ["a", "b"]
	for i in 2:
		var ev: Dictionary = _pair[which[i]]
		var w: String = which[i]
		var b: Button = UI.button(Loc.t("yld_pick") % [i + 1, Loc.t("yld_e_" + str(ev["key"]))], func(): answer(w), Vector2(0, 96))
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_BODY if _low() else UI.T_H2))
		UI.tone(b, "gold" if i == 0 else "indigo")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		_picks.append(b)
		UI.enter(b, "rise", 0.03 * i)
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
	if not _low():
		_strip(84.0)
	var msg := ""
	if ok:
		msg = Loc.t("yld_ok_up_summit") if _rung >= YL.SUMMIT else Loc.t("yld_ok_up")
	else:
		msg = Loc.t("yld_bad_stay") if before <= 1 else Loc.t("yld_bad_drop")
	# the two events left to right in the order they happened
	var first: String = str(_pair["first"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	for w: String in [first, "b" if first == "a" else "a"]:
		row.add_child(_event_card(_pair[w], w == first))
	var gap := int(_pair["gap"])
	Shell.finish(_body, {"won": ok, "head": msg, "seal": "", "stars": 1 if ok else -1, "stars_total": 1,
		"best": Loc.t("yld_rung") % [mini(_rung, YL.RUNGS), YL.RUNGS] if ok else "", "body": row,
		"stats": [Loc.t("yld_gap_one") if gap == 1 else Loc.t("yld_gap") % gap,
			Loc.t("yld_stats") % [_answers, _rights, _best_streak]],
		"buttons": [[Loc.t("yld_next"), _ask, "primary"]]})


func _event_card(ev: Dictionary, is_first: bool) -> PanelContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	vb.add_child(UI.badge(Loc.t("yld_first_mark") if is_first else Loc.t("yld_later_mark"), "green" if is_first else "indigo"))
	vb.add_child(UI.heading(fmt_year(int(ev["y"])), UI.T_H2, UI.GREEN if is_first else UI.INDIGO))
	var words := UI.label(Loc.t("yld_e_" + str(ev["key"])), UI.T_BODY, UI.INK)
	words.custom_minimum_size.x = 270.0  # a wrapping label of no set width makes the shell card lay itself out in circles
	vb.add_child(words)
	var card := UI.card(vb, "jade" if is_first else "indigo")
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


func _show_summit() -> void:
	_clear()
	if not _low():
		_strip(84.0)
	Shell.finish(_body, {"won": true, "head": Loc.t("yld_summit_title"), "seal": "best",
		"stats": [Loc.t("yld_summit_text"), Loc.t("yld_stats") % [_answers, _rights, _best_streak], _best_text()],
		"buttons": [[Loc.t("yld_again"), func(): _seed += 1; start(), "primary"]]})
