extends RefCounted
## One shell for every mini-game (docs/ui/14-khung-tro-choi-phu.md): header with score plaque and help, intro card,
## end card, seal. Preload it; no class_name. All words are passed in by the game from its own string keys.
##   const Shell := preload("res://src/ui/game_shell.gd")
##   _body = Shell.open(self, title, back, {"help": Shell.steps([Loc.t(..), Loc.t(..)])})   timed game: add "on_help"
##   _score_lbl = Shell.stat(_body, "score", "coin")      then .text = ... and Shell.bump(_score_lbl)
##   Shell.intro(_body, {...})   Shell.finish(_body, {...})   Shell.cheer(self, board, Shell.tier(true, improved, -1, 0))
## The game plays its own win / lose sound. Nothing here runs per frame and nothing is saved.
## A text is a String (also with a "\n[i]second language[/i]" line, as Loc.both() gives, or other BBCode) or a {vi, en} seg.

const Platform := preload("res://src/core/platform.gd")
const Haptics := preload("res://src/core/haptics.gd")
const Thumbs := preload("res://src/ui/thumbs.gd")

const BACK_W := 150.0
const RULE_W := 60.0
const GAP := 16.0
const ROW_H := 56.0
const SEG_GAP := 26  # between readouts, with a gold line in the middle
const SMALL_TITLE := 30  # H1 when the header is short of room
const WIDE := 1500.0  # canvas width from which a card has two columns (phones in landscape)
const WIDE_LEVELS := 1180.0  # the same for a level list that asks for it ("wide")
const CARD_W := 760.0
const CARD_W_WIDE := 1112.0  # both columns, the gap, and room for the scrollbar
const SIDE_W := 380.0  # right column of a two-column card
const SIDE_STEPS: Array[float] = [380.0, 450.0, 520.0]  # wider when the rules there would scroll beside a short list
const PRINT_MIN := Vector2(200, 132)  # a picture is only hung where at least this much of the sheet is empty
const PRINT_ROOM := 236.0  # height a two-column card keeps free for it
const PRINT_WIDEST := 2.7  # width / height
const PRINT_STRIP := Vector2(340, 88)  # a lower but long empty part takes a strip, as on the briefing
const STRIP_WIDEST := 4.2
const TEXT_W := 640.0  # longest comfortable line
const SHEET_PAD := 56.0  # left + right padding of the sheet, with the inset of CardBox.inset
const SCORE_SIZE := 56
const HANG := 14.0  # how far a seal hangs over the corner
const SEAL_INTRO := 80
const SEAL_END := 104
const PULSE_AFTER := 6.0
const TIERS: Array[String] = ["done", "good", "best"]

## Screen file -> [picture in assets/art, how far down its middle lies]. Painted scenes only (many *_card files are flat
## placeholders). Leave a game out when no picture fits its time and place.
const ART := {
	"anachron": ["ep08_khuc_card", 0.5], "ask_the_source": ["p_ong_su", 0.32], "banh_chung": ["bg_hub", 0.6],
	"battle_puzzle": ["s2_meet", 0.45], "blitz": ["ep04_haibatrung_card", 0.45], "block_build": ["ep02_aduongvuong_card", 0.4],
	"boss_rush": ["ep12_dinhbolinh_card", 0.5], "bronze_cast": ["ep01_hongbang_card", 0.55], "brush_write": ["p_ong_thay", 0.32],
	"campaign_maps": ["s2_meet", 0.45], "card_battle": ["ep07_maithucloan_phunghung_card", 0.5], "cause_effect": ["ep08_khuc_card", 0.5],
	"century_clock": ["title", 0.62], "chain_react": ["ep02_aduongvuong_card", 0.4], "citadel_walk": ["ep14_lythaito1010_card", 0.55],
	"courier": ["ep06_lynamde_card", 0.55], "court_swipe": ["s1_dai_la", 0.45], "crossbow": ["ep02_aduongvuong_card", 0.4],
	"crossroads": ["ep15_lythuongkiet1077_card", 0.6], "day_in_life": ["bg_hub", 0.6], "detective": ["ep06_lynamde_card", 0.55],
	"dike": ["ep15_lythuongkiet1077_card", 0.6], "duel": ["p_ong_thay", 0.32], "envoy_duel": ["ep03_trieuda_card", 0.5],
	"era_runner": ["ep12_dinhbolinh_card", 0.5], "excavation": ["ep01_hongbang_card", 0.6], "factcheck": ["p_ong_su", 0.32],
	"family_quiz": ["bg_hub", 0.6], "festival": ["ep14_lythaito1010_card", 0.55], "folk_games": ["bg_hub", 0.6],
	"guess_year": ["title", 0.62], "hai_nua_ban_do": ["ep05_batrieu_card", 0.5], "hero_match": ["ep04_haibatrung_card", 0.45],
	"map_legend_reader": ["s2_meet", 0.45], "map_trail": ["ep12_dinhbolinh_card", 0.5], "march_run": ["ep07_maithucloan_phunghung_card", 0.5],
	"match_three": ["ep14_lythaito1010_card", 0.55], "merge_eras": ["ep01_hongbang_card", 0.55], "millionaire": ["p_ong_thay", 0.32],
	"mini_museum": ["ep01_hongbang_card", 0.6], "nong_lich": ["ep15_lythuongkiet1077_card", 0.6], "old_names": ["ep03_trieuda_card", 0.5],
	"order_game": ["ep13_lehoan981_card", 0.5], "party": ["ep04_haibatrung_card", 0.45], "pottery": ["ep03_trieuda_card", 0.6],
	"proverb_hist": ["bg_hub", 0.6], "reforms_compare": ["ep08_khuc_card", 0.5], "relations": ["ep04_haibatrung_card", 0.45],
	"review": ["p_ong_su", 0.32], "river": ["ep15_lythuongkiet1077_card", 0.6], "script_story": ["p_ong_thay", 0.32],
	"sea_islands": ["ep13_lehoan981_card", 0.5], "sound_clue": ["ep01_hongbang_card", 0.55], "source_types_lab": ["ep01_hongbang_card", 0.55],
	"supply_run": ["bg_hub", 0.6], "tactics_grid": ["ep07_maithucloan_phunghung_card", 0.5], "teach_pupil": ["p_ong_thay", 0.32],
	"tide_game": ["s4_tide", 0.5], "timeline_twist": ["ep08_khuc_card", 0.5], "tour_mode": ["ep05_batrieu_card", 0.5],
	"trade_ports": ["ep03_trieuda_card", 0.5], "two_views": ["s1_dai_la", 0.45], "vn_world": ["ep13_lehoan981_card", 0.5],
	"wall_defense": ["ep02_aduongvuong_card", 0.4], "what_if": ["ep06_lynamde_card", 0.55], "women_history": ["ep04_haibatrung_card", 0.45],
	"word_guess": ["ep14_lythaito1010_card", 0.55], "world_time": ["title", 0.62], "year_ladder": ["title", 0.62],
}

static var _plaque_boxes := {}  # high contrast? -> StyleBox


# ---- the calls -------------------------------------------------------------------------------------

## UI.page() with the shell header; same return value.
## opts: help (Array of steps), keys (String), on_help (Callable(open: bool), to stop a clock), action (Button), back_args.
static func open(screen: Control, title: String, back := "explore", opts := {}) -> VBoxContainer:
	var content := UI.page(screen, title, back, opts.get("back_args", {}))
	var h := _header(content)
	screen.resized.connect(h.queue_fit)
	var late: Array[Control] = []
	var act: Button = opts.get("action")
	if act != null:
		h.action = act
		h.row.add_child(act)
		late.append(act)
	var steps: Array = opts.get("help", [])
	if not steps.is_empty():
		var words := Loc.t("shell_help")
		var b := UI.button_icon("lantern", words, func(): pass, Vector2(ROW_H, ROW_H))
		b.name = "ShellHelp"
		b.set_meta("tip", Loc.t("tip_shell_help"))
		b.pressed.connect(_open_help.bind(screen, b, steps, str(opts.get("keys", "")), opts.get("on_help", Callable())))
		b.mouse_entered.connect(_note_focus.bind(b))
		h.help = b
		h.help_words = words
		h.row.add_child(b)
		late.append(b)
		UI.enter(b, "rise", 0.03)
	# keynav.gd (queued by UI.page) picks the first focus before these can take it
	for b: Button in late:
		if b.focus_mode == Control.FOCUS_ALL:
			b.focus_mode = Control.FOCUS_NONE
			b.set_deferred("focus_mode", Control.FOCUS_ALL)
	# left / right walk along the header; by distance alone an arrow key can pass one of its buttons by
	var last: Button = h.back
	for b: Button in late:
		if last.focus_neighbor_right.is_empty():
			last.focus_neighbor_right = last.get_path_to(b)
		if b.focus_neighbor_left.is_empty():
			b.focus_neighbor_left = b.get_path_to(last)
		last = b
	h.fit()
	return content


## One readout of the plaque: the game keeps the Label and writes its text. At most three, the most important first.
## icon: coin, heart, stake, shield, star, clock, any UI.icon_tex() kind, or "". Asking again for the same id gives the same Label.
static func stat(content: VBoxContainer, id: String, icon := "", min_w := 72) -> Label:
	var h := _header(content)
	for s: Control in h.segs:
		if s.name == "ShellStat_" + id:
			return s.get_meta("value")
	var first := h.segs.is_empty()
	var seg := HBoxContainer.new()
	seg.name = "ShellStat_" + id
	seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seg.add_theme_constant_override("separation", UI.S2)
	var ink := UI.GOLD_LIGHT if first else UI.PAPER
	var pic := _stat_icon(icon, ink)
	if pic != null:
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seg.add_child(pic)
	var l := UI.label("", UI.T_BODY, ink, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.name = "Value"
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	l.custom_minimum_size = Vector2(min_w, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_meta("ink", ink)
	l.set_meta("flash", UI.PAPER if first else UI.GOLD_LIGHT)
	l.set_meta("seg", seg)
	seg.add_child(l)
	seg.set_meta("value", l)
	h.segs.append(seg)
	h.plaque_row.add_child(seg)
	seg.minimum_size_changed.connect(h.queue_fit)
	if first:
		UI.enter(h.plaque)
	h.fit()
	return l


## The number just rose: its readout swells once. Never stacks.
static func bump(value: Label) -> void:
	if value == null or not value.is_inside_tree():
		return
	var seg: Control = value.get_meta("seg", value)
	_stop(seg)
	var ink: Color = value.get_meta("ink", UI.PAPER)
	if UI.ACCESS.reduce_motion():
		value.add_theme_color_override("font_color", value.get_meta("flash", UI.GOLD_LIGHT))
		var still := seg.create_tween()
		still.tween_interval(0.12)
		still.tween_callback(value.add_theme_color_override.bind("font_color", ink))
		seg.set_meta("shell_tw", still)
		return
	_swell(seg, 1.15, 0.20, 1)


## "How to play" card. spec: lead, steps, keys, extra (Control), best (String), stars (-1 = none), stars_total,
## seal ("done" / "good" / "best", what was earned before), start_text, start (Callable), note, body (Control under the
## steps: a question, a picture), aside (Control, stays with
## the rules when `extra` is a level list), wide (bool: level list and rules side by side on a desktop screen too),
## art ([picture, middle] instead of the one in ART, [] = none; it only fills empty paper).
## Without `start` the game's own buttons in `extra` begin the round.
static func intro(parent: Control, spec: Dictionary) -> PanelContainer:
	var box := _sheet("ShellIntro", spec.get("lead", Loc.t("shell_help")), UI.RED)
	_seal_on(box, str(spec.get("seal", "")), SEAL_INTRO)
	_add_steps(box, spec.get("steps", []), str(spec.get("keys", "")))
	var own: Control = spec.get("body")
	if own != null:
		_pass_drags(own)
		box.body.add_child(own)
	var row := _tally(int(spec.get("stars", -1)), int(spec.get("stars_total", 3)), str(spec.get("best", "")))
	if row != null:
		box.side.add_child(row)
	_add_note(box, spec)
	_hang(box, parent, spec)
	box.roomy = true
	var aside: Control = spec.get("aside")
	if aside != null:
		_pass_drags(aside)
		box.side.add_child(aside)
	box.wide_from = WIDE_LEVELS if bool(spec.get("wide", false)) or box.art != null else WIDE
	var extra: Control = spec.get("extra")
	if extra != null:
		_pass_drags(extra)
		if extra.get_combined_minimum_size().x > SIDE_W:  # a level grid: needs the broad column for itself
			box.broad = extra
		else:
			box.side.add_child(_ring_room(extra))
	var start: Callable = spec.get("start", Callable())
	if start.is_valid():
		var b := _act(str(spec.get("start_text", Loc.t("btn_play"))), start, "primary", "ShellStart")
		box.add_act(b)
		box.pulse = b
	_mount(parent, box)
	if aside != null and extra != null and box.is_inside_tree():
		box.get_tree().create_timer(0.1).timeout.connect(_link_side.bind(box.card, extra, aside))
	return box.card


## Arrow keys and gamepad: from the level list into the side column when its first button lies below the visible part
## (Godot only finds neighbours that show), and back.
static func _link_side(card: Variant, extra: Variant, aside: Variant) -> void:
	if not is_instance_valid(extra) or not is_instance_valid(aside) or not (extra as Control).is_inside_tree():
		return
	var there: Array = (aside as Control).find_children("*", "BaseButton", true, false).filter(_can_focus)
	var here: Array = (extra as Control).find_children("*", "BaseButton", true, false).filter(_can_focus)
	if there.is_empty() or here.is_empty():
		return
	for b: Control in here:
		if b.focus_neighbor_right.is_empty() and not _within(card, b.find_valid_focus_neighbor(SIDE_RIGHT)):
			b.focus_neighbor_right = b.get_path_to(there[0])
	for b: Control in there:
		if b.focus_neighbor_left.is_empty() and not _within(card, b.find_valid_focus_neighbor(SIDE_LEFT)):
			b.focus_neighbor_left = b.get_path_to(here[0])


static func _within(card: Control, c: Control) -> bool:
	return c != null and card.is_ancestor_of(c)


static func _can_focus(b: Control) -> bool:
	return b.focus_mode == Control.FOCUS_ALL and b.is_visible_in_tree()


## End card. spec: won, head, score (-1 = none), score_fmt ("%d"), best (String), new_best (bool), stars (-1 = none), stars_total,
## stats (Array), learn_title, learn (Array), body (Control), note, seal (overrides tier()),
## buttons (Array of [text, Callable, role, node_name]; role "primary", "quiet" for the way out, or "").
## Exactly one button is red: the first "primary", else the last one that is not quiet.
static func finish(parent: Control, spec: Dictionary) -> PanelContainer:
	var won := bool(spec.get("won", false))
	var stars := int(spec.get("stars", -1))
	var total := int(spec.get("stars_total", 3)) if stars >= 0 else 0
	var box := _sheet("ShellEnd", spec.get("head", ""), UI.GREEN if won else UI.INDIGO, won)
	if won:
		_seal_on(box, str(spec.get("seal", tier(won, bool(spec.get("new_best", false)), stars, total))), SEAL_END)
	box.won = won
	_add_tray(box, spec, stars, total)
	var stats: Array = spec.get("stats", [])
	if not stats.is_empty():
		var vb := _lines(box, stats, UI.INK, 24.0)
		var well := UI.well(vb)
		well.name = "ShellStats"
		box.body.add_child(well)
	var learn: Array = spec.get("learn", [])
	if not learn.is_empty():
		var vb := _lines(box, learn, UI.INK, 32.0)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", UI.S2)
		head.add_child(_pic("lantern", 28, UI.RED))
		var t := UI.heading(str(spec.get("learn_title", Loc.t("shell_learned"))), UI.T_H3)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		vb.add_child(head)
		vb.move_child(head, 0)
		var card := UI.card(vb)
		card.name = "ShellLearn"
		box.body.add_child(_plate_room(card))
	var own: Control = spec.get("body")
	if own != null:
		_pass_drags(own)
		box.body.add_child(own)
	_add_note(box, spec)
	_hang(box, parent, spec)
	_add_buttons(box, spec.get("buttons", []))
	_mount(parent, box)
	return box.card


## Board games: the seal lands on the corner of the finished board, which stays in view. No card.
## Tier "" takes an old seal away (call it when the same board is dealt again).
static func cheer(screen: Control, anchor: Control, tier_id: String) -> void:
	var old := screen.get_node_or_null("ShellSeal")
	if old != null:
		screen.remove_child(old)
		old.queue_free()
	if anchor == null or not tier_id in TIERS:
		return
	var s := _seal(tier_id, SEAL_END)
	screen.add_child(s)
	var pin := Pin.new()
	pin.screen = screen
	pin.anchor = anchor
	s.add_child(pin)
	pin.place()
	pin.place.call_deferred()  # the last move may still be changing the layout
	anchor.item_rect_changed.connect(pin.place)
	screen.resized.connect(pin.place)
	anchor.tree_exiting.connect(s.queue_free, CONNECT_ONE_SHOT)
	if UI.ACCESS.reduce_motion() or not s.is_inside_tree():
		_land(s)
		return
	s.visible = false
	var tw := s.create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(pin.place)
	tw.tween_callback(_land.bind(s))


## A closed level of a list: only the next one to open says how, the others just their number (the row has a lock).
static func lock_line(text: String, next: bool) -> String:
	return text if next else text.get_slice(" (", 0).get_slice(":", 0)


## Which seal a result earns: "" (not yet), "done", "good" or "best". Pure.
## With stars, only a full row is "best"; a new record on fewer stars is "good", so there is still something to come back for.
static func tier(won: bool, new_best: bool, stars: int, stars_total: int) -> String:
	if not won:
		return ""
	if stars < 0 or stars_total <= 0:
		return "best" if new_best else "done"
	if stars >= stars_total:
		return "best"
	return "good" if new_best or stars * 2 >= stars_total else "done"


## What fits in one header row. Pure. Widths of absent parts are 0; seg_w holds one width per readout.
## Gives way in this order: rule, title size, words on the help button, readouts last-first, help, the first readout.
static func header_fit(avail: float, title_w: float, help_w: float, action_w: float, seg_w: Array) -> Dictionary:
	var o := {"rule": true, "big_title": true, "help_words": help_w > 0.0, "help": help_w > 0.0, "segs": seg_w.size()}
	while _header_need(o, title_w, help_w, action_w, seg_w) > avail:
		if o["rule"]:
			o["rule"] = false
		elif o["big_title"]:
			o["big_title"] = false
		elif o["help_words"]:
			o["help_words"] = false
		elif o["segs"] > 1:
			o["segs"] -= 1
		elif o["help"]:
			o["help"] = false
		elif o["segs"] > 0:
			o["segs"] = 0
		else:
			break
	return o


static func _header_need(o: Dictionary, title_w: float, help_w: float, action_w: float, seg_w: Array) -> float:
	var w := BACK_W + GAP + title_w * (1.0 if o["big_title"] else float(SMALL_TITLE) / UI.T_H1)
	if o["rule"]:
		w += GAP + RULE_W
	if action_w > 0.0:
		w += GAP + action_w
	if o["help"]:
		w += GAP + (help_w if o["help_words"] else ROW_H)
	var n := int(o["segs"])
	if n > 0:
		w += GAP + 2.0 * UI.S3 + (n - 1) * SEG_GAP
		for i in n:
			w += float(seg_w[i])
	return w


## Help texts written as paragraphs -> one step per sentence, for `help` and `steps`. Pure; words are never changed.
## Texts with markup or line breaks stay whole.
static func steps(texts: Array) -> Array:
	var out: Array = []
	for t: String in texts:
		var from := 0
		if not t.contains("[") and not t.contains("\n"):
			for i in range(1, t.length() - 1):
				if t[i] != " " or not t[i - 1] in [".", "!", "?"] or t[i + 1] == t[i + 1].to_lower():
					continue
				var words := t.substr(from, i - 1 - from).split(" ")
				if not _abbreviated(words[-1]):
					out.append(t.substr(from, i - from))
					from = i + 1
		if from < t.length():
			out.append(t.substr(from))
	return out


## "TP", "St", "1": the full stop after these does not end a sentence.
static func _abbreviated(word: String) -> bool:
	return word.length() <= 2 and word != "" and (word[0].is_valid_int() or word[0] != word[0].to_lower())


# ---- header ----------------------------------------------------------------------------------------

## Parts of one page's header; lives as meta "shell" on the content box.
class Header extends RefCounted:
	var row: HBoxContainer
	var back: Button
	var title: Label
	var rule: Control
	var plaque: PanelContainer
	var plaque_row: HBoxContainer
	var segs: Array[Control] = []
	var help: Button
	var help_words := ""
	var action: Button
	var solve: Callable  # header_fit(); an inner class cannot call the static functions out here
	var cards := 0  # shell cards on screen: they carry the score, so the plaque steps aside
	var _queued := false

	func queue_fit() -> void:
		if not _queued:
			_queued = true
			fit.call_deferred()

	func on_card(n: int) -> void:
		cards = maxi(cards + n, 0)
		if is_instance_valid(plaque) and plaque.is_inside_tree():
			plaque.visible = cards == 0 and not segs.is_empty()
			queue_fit()

	## Sizes are measured from the words, not from what is showing now, so fitting twice gives the same answer.
	func fit() -> void:
		_queued = false
		if not is_instance_valid(row) or not row.is_inside_tree():
			return
		var help_w := 0.0
		if help != null:
			help_w = maxf(ROW_H, _text_w(help, help_words, help.get_theme_font_size("font_size")) + 28.0 + UI.S2 + 34.0)
		var widths: Array = []
		if cards == 0:
			for s in segs:
				widths.append(s.get_combined_minimum_size().x)
		var title_w := _text_w(title, title.text, UI.T_H1) if title != null else 0.0
		var back_w := back.get_combined_minimum_size().x
		var o: Dictionary = solve.call(row.get_viewport_rect().size.x - 80.0, title_w + maxf(0.0, back_w - BACK_W), help_w,
			action.get_combined_minimum_size().x if action != null and action.visible else 0.0, widths)
		if rule != null:
			rule.visible = o["rule"]
		if title != null:
			title.size_flags_horizontal = Control.SIZE_FILL if o["rule"] else Control.SIZE_EXPAND_FILL
			var px: int = UI.T_H1 if o["big_title"] else SMALL_TITLE
			if title.get_theme_font_size("font_size") != px:
				title.add_theme_font_size_override("font_size", px)
		if help != null:
			help.visible = o["help"]
			var words := help_words if o["help_words"] else ""
			if help.text != words:
				help.text = words
		for i in widths.size():
			segs[i].visible = i < int(o["segs"])
		plaque.visible = not widths.is_empty() and int(o["segs"]) > 0

	func _text_w(c: Control, words: String, px: int) -> float:
		return ceilf(c.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


static func _header(content: Control) -> Header:
	if content.has_meta("shell"):
		return content.get_meta("shell")
	var h := Header.new()
	h.solve = header_fit
	h.row = content.get_parent().get_child(0) as HBoxContainer
	assert(h.row != null and UI.is_back(h.row.get_child(0)), "Shell: not the content box of UI.page()")
	h.back = h.row.get_child(0)
	for c in h.row.get_children():
		if c is Label and h.title == null:
			h.title = c
		elif c.get_class() == "Control" and h.rule == null:
			h.rule = c
	h.plaque_row = HBoxContainer.new()
	h.plaque_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.plaque_row.add_theme_constant_override("separation", SEG_GAP)
	h.plaque_row.draw.connect(_draw_dividers.bind(h.plaque_row))
	h.plaque_row.sort_children.connect(h.plaque_row.queue_redraw)
	h.plaque = UI.lacquer(h.plaque_row)
	h.plaque.name = "ShellPlaque"
	h.plaque.custom_minimum_size = Vector2(0, ROW_H)
	var hc: bool = UI.ACCESS.high_contrast()
	if not _plaque_boxes.has(hc):  # the lacquer plate without its upper and lower padding: 130% text stays within the row
		var sb: StyleBox = h.plaque.get_theme_stylebox("panel").duplicate()
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		_plaque_boxes[hc] = sb
	h.plaque.add_theme_stylebox_override("panel", _plaque_boxes[hc])
	h.plaque.visible = false
	h.row.add_child(h.plaque)
	content.set_meta("shell", h)
	return h


static func _draw_dividers(row: HBoxContainer) -> void:
	for i in range(1, row.get_child_count()):
		var seg: Control = row.get_child(i)
		if seg.visible:
			row.draw_rect(Rect2(seg.position.x - SEG_GAP * 0.5 - 1.0, row.size.y * 0.5 - 14.0, 2.0, 28.0), Color(UI.GOLD, 0.85))


## The header above a node inside the page; null on a page that was not opened by the shell.
static func _header_over(n: Node) -> Header:
	while n != null:
		if n.has_meta("shell"):
			return n.get_meta("shell")
		n = n.get_parent()
	return null


static func _stat_icon(kind: String, ink: Color) -> Control:
	match kind:
		"":
			return null
		"coin", "heart", "stake", "shield":
			return UI.icon(kind, 24.0)
		"star":
			return UI.stars(1, 22.0, 1)
		"clock":
			return _clock(ink)
	return _pic(kind, 24, ink)


## The kit has no clock.
static func _clock(ink: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(24, 24)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_circle(Vector2(12, 12), 10.0, Color(ink, 0.22), true, -1.0, true)
		c.draw_arc(Vector2(12, 12), 10.0, 0.0, TAU, 28, ink, 2.0, true)
		c.draw_polyline(PackedVector2Array([Vector2(12, 6), Vector2(12, 12.5), Vector2(16, 14.5)]), ink, 2.0, true))
	return c


static func _pic(kind: String, px: int, ink: Color) -> TextureRect:
	var tex := UI.icon_tex(kind, px, ink)
	if tex == null:
		return null
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ---- help sheet ------------------------------------------------------------------------------------

## A click moves the focus to the help button before it is pressed; remember who had it.
static func _note_focus(b: Button) -> void:
	var had := b.get_viewport().gui_get_focus_owner()
	if had != b:
		b.set_meta("had_focus", weakref(had) if had != null else null)


static func _open_help(screen: Control, from: Button, steps: Array, keys: String, on_help: Callable) -> void:
	if screen.has_node("ShellHelpSheet"):
		return
	var m := HelpSheet.new()
	m.name = "ShellHelpSheet"
	m.from = from
	m.by_mouse = from.is_hovered()
	m.on_help = on_help
	UI.full(m)
	m.z_index = 100  # boards may lift their pieces
	var dim := ColorRect.new()
	dim.color = UI.SCRIM
	UI.full(dim)
	dim.gui_input.connect(m.on_scrim)
	m.add_child(dim)
	var frame := MarginContainer.new()
	UI.full(frame)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Array in [["left", 40], ["right", 40], ["top", 24], ["bottom", 24]]:
		frame.add_theme_constant_override("margin_" + str(side[0]), side[1])
	m.add_child(frame)
	var box := _sheet("ShellHelpCard", Loc.t("shell_help"), UI.RED)
	box.may_split = false
	_add_steps(box, steps, keys)
	m.done = _act(Loc.t("shell_got_it"), m.close, "primary", "ShellHelpClose")
	box.add_act(m.done)
	m.box = box
	frame.add_child(box)
	screen.add_child(m)
	UI.enter(dim, "fade")
	UI.enter(box.card)
	m.done.grab_focus()
	if on_help.is_valid():
		on_help.call(true)


## Modal over the whole screen. It sits last in the tree, so it sees every key before the game does.
class HelpSheet extends Control:
	var from: Button
	var by_mouse := false
	var on_help := Callable()
	var done: Button
	var box: CardBox
	var _closed := false
	var _later: WeakRef  # what the game wanted focused while the sheet was open

	func _enter_tree() -> void:
		get_viewport().gui_focus_changed.connect(_hold_focus)

	func _exit_tree() -> void:
		get_viewport().gui_focus_changed.disconnect(_hold_focus)

	## A card or button that arrives under the sheet gets its focus when the sheet closes.
	func _hold_focus(c: Control) -> void:
		if not _closed and c != from and not is_ancestor_of(c):
			_later = weakref(c)
			done.grab_focus()

	func _input(e: InputEvent) -> void:
		if not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion):
			return
		if e is InputEventKey and (e as InputEventKey).keycode >= KEY_F1 and (e as InputEventKey).keycode <= KEY_F35:
			return
		get_viewport().set_input_as_handled()
		if e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept"):
			close()
		elif e.is_action_pressed("ui_down", true):
			box.left.scroll_vertical += 60
		elif e.is_action_pressed("ui_up", true):
			box.left.scroll_vertical -= 60

	func on_scrim(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			close()

	func close() -> void:
		if _closed:
			return
		_closed = true
		name = "ShellHelpGone"
		hide()
		set_process_input(false)
		queue_free()
		if on_help.is_valid():  # first: a game that hid its question shows it again, so the focus can go back there
			on_help.call(false)
		var now := get_viewport().gui_get_focus_owner()
		if now == null or not now.is_visible_in_tree() or is_ancestor_of(now):  # else the game has chosen a control itself
			_return_focus()

	## Opened with a click: back to the control the game was using, so Space does not open this again.
	func _return_focus() -> void:
		var late: Control = _later.get_ref() if _later != null else null
		if late != null and late.is_visible_in_tree() and late.focus_mode != Control.FOCUS_NONE:
			late.grab_focus()
			return
		if not is_instance_valid(from) or not from.is_visible_in_tree():
			return
		if by_mouse:
			var ref: WeakRef = from.get_meta("had_focus") if from.has_meta("had_focus") else null
			var had: Control = ref.get_ref() if ref != null else null
			if had != null and had.is_visible_in_tree() and had.focus_mode != Control.FOCUS_NONE:
				had.grab_focus()
			else:
				get_viewport().gui_release_focus()
		elif from.focus_mode != Control.FOCUS_NONE:
			from.grab_focus()


# ---- picture ---------------------------------------------------------------------------------------

## The game's picture for the empty part of its card. It lies over the sheet and never takes room from words or buttons.
static func _hang(box: CardBox, parent: Node, spec: Dictionary) -> void:
	var a: Array = spec.get("art", [])
	var n := parent
	while not spec.has("art") and n != null:
		var sc: Script = n.get_script()
		if sc != null and ART.has(sc.resource_path.get_file().get_basename()):
			a = ART[sc.resource_path.get_file().get_basename()]
			break
		n = n.get_parent()
	if a.size() != 2:
		return
	box.art = Print.new()
	box.art.name = "ShellArt"
	box.art.pic = a[0]
	box.art.middle = a[1]
	box.art.visible = false
	box.add_child(box.art)


## The same print for an empty corner of a game's own page; `art` as in ART.
static func picture(art: Array, min_size: Vector2) -> Print:
	var p := Print.new()
	p.pic = art[0]
	p.middle = art[1]
	p.custom_minimum_size = min_size
	p.resized.connect(p.fetch)
	return p


## A print in an ink frame that fills any shape. The picture is fetched when there is a place for it.
class Print extends Control:
	var pic := ""
	var middle := 0.5
	var tex: Texture2D
	var _a := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func fetch() -> void:
		if tex != null or not is_inside_tree():
			return
		# small copies are enough up to about 1.3 times their size
		var px := size.x * maxf(DisplayServer.window_get_size().y / 720.0, 1.0)
		if px <= Thumbs.CARD_W * 1.3 or bool(Save.get_v("low_fx", false)):
			tex = Thumbs.texture(pic, Thumbs.CARD_W)
		elif ArtPack.away(pic):
			tex = ArtPack.stand_in(pic)
		elif ResourceLoader.exists("res://assets/art/%s.webp" % pic):
			tex = load("res://assets/art/%s.webp" % pic)
		if UI.ACCESS.reduce_motion():
			_fade(1.0)
		else:
			create_tween().tween_method(_fade, 0.0, 1.0, UI.T_BASE)

	func _fade(v: float) -> void:
		_a = v
		queue_redraw()

	func _draw() -> void:
		if tex == null or size.x < 8.0:
			return
		var ts := tex.get_size()
		var part := Vector2(ts.x, ts.x * size.y / size.x)
		if part.y > ts.y:
			part = Vector2(ts.y * size.x / size.y, ts.y)
		var from := Vector2((ts.x - part.x) * 0.5, clampf(ts.y * middle - part.y * 0.5, 0.0, ts.y - part.y))
		var pts := PackedVector2Array()
		var r := float(UI.R_S)
		for c: Array in [[Vector2(r, r), PI], [Vector2(size.x - r, r), 1.5 * PI], [size - Vector2(r, r), 0.0], [Vector2(r, size.y - r), 0.5 * PI]]:
			for i in 6:
				pts.append((c[0] as Vector2) + Vector2.from_angle(float(c[1]) + 0.1 * PI * i) * r)
		var uv := PackedVector2Array()
		for p in pts:
			uv.append((from + p / size * part) / ts)
		var plate := PackedVector2Array()
		for p in pts:
			plate.append(p + Vector2(4, 4))
		draw_colored_polygon(plate, Color(UI.RED, 0.30 * _a))
		draw_polygon(pts, PackedColorArray([Color(1, 1, 1, _a)]), uv, tex)
		pts.append(pts[0])
		draw_polyline(pts, Color(UI.INK, _a), 3.0, true)


# ---- card building ---------------------------------------------------------------------------------

## Empty sheet with a head line. Head and buttons stay put; only the middle scrolls.
static func _sheet(node_name: String, head: Variant, ink: Color, tick := false) -> CardBox:
	var box := CardBox.new()
	box.land = _land
	box.swell = _swell
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	box.inset = MarginContainer.new()
	box.inset.add_child(vb)
	box.card = UI.panel(box.inset)
	box.card.name = node_name
	box.add_child(box.card)
	var row := HBoxContainer.new()
	row.name = "ShellHead"
	row.add_theme_constant_override("separation", UI.S3)
	vb.add_child(row)
	if tick:
		var m := UI.mark("ok", 32.0)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(m)
	var two := _two(head)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(UI.heading(two[0], UI.T_H2 if two[0].length() <= 40 else UI.T_H3, ink))
	if two[1] != "":
		words.add_child(UI.label(two[1], UI.T_CAPTION, UI.INK_SOFT))
	box.head = row
	var line := ColorRect.new()
	line.color = Color(UI.RED, 0.55)
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(line)
	box.build(vb)
	return box


static func _mount(parent: Control, box: CardBox) -> void:
	var h := _header_over(parent)
	if h != null:
		box.tree_entered.connect(h.on_card.bind(1))
		box.tree_exiting.connect(h.on_card.bind(-1))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not parent is Container:
		UI.full(box)
	parent.add_child(box)
	UI.enter(box.card)


## "text\n[i]other language[/i]" or {vi, en} -> [text, other language or ""].
static func _two(v: Variant) -> Array[String]:
	var s: String = Loc.both(v) if v is Dictionary else str(v)
	var at := s.find("\n[i]")
	if at < 0 or not s.ends_with("[/i]"):
		return [s, ""]
	return [s.substr(0, at), s.substr(at + 4, s.length() - at - 8)]


## One text of the card's middle, set to the reading width less `inset`.
static func _text(box: CardBox, words: String, size: int, ink: Color, inset := 0.0) -> Control:
	var c: Control
	if words.contains("[/"):  # BBCode: the true / legend / fiction badges of history lines
		c = UI.rich(words, size)
		(c as RichTextLabel).add_theme_color_override("default_color", ink)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		c = UI.label(words, size, ink)
	box.texts.append([c, inset])
	return c


static func _block(box: CardBox, v: Variant, ink: Color, inset: float) -> VBoxContainer:
	var two := _two(v)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.add_child(_text(box, two[0], UI.T_BODY, ink, inset))
	if two[1] != "":
		vb.add_child(_text(box, two[1], UI.T_CAPTION, UI.INK_SOFT, inset))
	return vb


static func _lines(box: CardBox, items: Array, ink: Color, inset: float) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	for it: Variant in items:
		vb.add_child(_block(box, it, ink, inset))
	return vb


static func _add_steps(box: CardBox, steps: Array, keys: String) -> void:
	if not steps.is_empty():
		var vb := VBoxContainer.new()
		vb.name = "ShellSteps"
		vb.add_theme_constant_override("separation", UI.S3)
		for i in steps.size():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", UI.S3)
			var solo := steps.size() == 1  # a lone sentence is not a list
			if not solo:
				row.add_child(_coin(i + 1))
			var words := _block(box, steps[i], UI.INK, 0.0 if solo else 44.0)
			if words.get_child(0) is Label:  # one line stands level with its coin
				var l: Label = words.get_child(0)
				l.custom_minimum_size.y = 32.0
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(words)
			vb.add_child(row)
			UI.enter(row, "rise", 0.03 * (i + 1))
		box.body.add_child(vb)
	if keys != "" and Platform.show_keys():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		var pic := _pic("keys", 28, UI.INK)
		if pic != null:
			row.add_child(pic)
		row.add_child(_text(box, keys, UI.T_CAPTION, UI.INK, 64.0))
		var well := UI.well(row)
		well.name = "ShellKeys"
		box.body.add_child(well)


static func _add_note(box: CardBox, spec: Dictionary) -> void:
	var note := str(spec.get("note", ""))
	if note != "":
		var l := _text(box, note, UI.T_MICRO, UI.INK_SOFT)
		l.name = "ShellNote"
		box.body.add_child(l)
		box.note = l


## Numbered old coin.
static func _coin(n: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(32, 32)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	c.draw.connect(func():
		c.draw_circle(Vector2(16, 16), 16.0, UI.INK, true, -1.0, true)
		c.draw_circle(Vector2(16, 16), 14.0, UI.GOLD, true, -1.0, true)
		c.draw_arc(Vector2(16, 16), 11.5, 0.0, TAU, 28, Color(UI.INK, 0.45), 1.0, true)
		var base := 16.0 + (font.get_ascent(18) - font.get_descent(18)) * 0.5
		c.draw_string(font, Vector2(0, base), str(n), HORIZONTAL_ALIGNMENT_CENTER, 32, 18, UI.INK))
	return c


## What was won, on one gold card: stars, score, record. Plain paper when the round was not won.
static func _add_tray(box: CardBox, spec: Dictionary, stars: int, total: int) -> void:
	var score := int(spec.get("score", -1))
	var best := str(spec.get("best", ""))
	if total <= 0 and score < 0 and best == "":
		return
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", UI.S5)
	row.add_theme_constant_override("v_separation", UI.S2)
	if total > 0:
		var line := _star_row(stars, total, clampf((SIDE_W - 44.0 + UI.S2) / total - UI.S2, 18.0, 44.0), box.pops)
		line.name = "ShellStars"
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(line)
	if score >= 0:
		var fmt := str(spec.get("score_fmt", "%d"))
		var l := UI.misprint(UI.label(fmt % score, SCORE_SIZE, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
		l.name = "ShellScore"
		l.add_theme_constant_override("line_spacing", 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		box.score = l
		for i in 6:
			box.counts.append(fmt % roundi(score * (i + 1) / 6.0))
	if best != "":
		row.add_child(_best(best))
	var card := UI.card(row, "gold" if box.won else "")
	card.name = "ShellTray"
	box.tray = _plate_room(card)
	box.body.add_child(box.tray)


## Room for the second plate of a card inside a scroller.
static func _plate_room(card: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", UI.S1)
	m.add_theme_constant_override("margin_bottom", UI.S1)
	m.add_child(card)
	return m


## Room for the focus ring and the lower edge of buttons inside a scroller.
static func _ring_room(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		m.add_theme_constant_override("margin_" + str(side[0]), side[1])
	m.add_child(c)
	return m


static func _best(text: String) -> Control:
	var b := UI.badge(text, "gold")
	b.name = "ShellBest"
	return b


## Record and stars from earlier visits; null when there is nothing to show.
static func _tally(stars: int, total: int, best: String) -> Control:
	if best == "" and (stars < 0 or total <= 0):
		return null
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UI.S4)
	row.add_theme_constant_override("v_separation", UI.S2)
	if best != "":
		row.add_child(_best(best))
	if stars >= 0 and total > 0:
		var s := UI.stars(stars, 28.0, total)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(s)
	return row


## Empty stars with a gold one over each that was won; the gold ones are handed to `pops`.
static func _star_row(got: int, total: int, px: float, pops: Array[Control]) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	for i in total:
		var slot := UI.stars(0, px, 1)
		if i < got:
			var gold := UI.stars(1, px, 1)
			UI.full(gold)
			gold.offset_transform_enabled = true
			gold.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
			slot.add_child(gold)
			pops.append(gold)
		row.add_child(slot)
	return row


static func _act(text: String, cb: Callable, role: String, node_name: String) -> Button:
	var b := UI.button(text.trim_prefix("<").strip_edges(), cb, Vector2(0, 64))  # only the header's button is a way "back"
	if node_name != "":
		b.name = node_name
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if role == "quiet":
		UI.quiet(b)
	elif role == "primary":
		UI.primary(b)
		b.add_theme_font_size_override("font_size", maxi(UI.T_H2, UI.fs(UI.T_BODY)))
	return b


static func _add_buttons(box: CardBox, list: Array) -> void:
	var main := -1
	for i in list.size():
		var role := str(list[i][2]) if (list[i] as Array).size() > 2 else ""
		if role == "primary":
			main = i
			break
		if role != "quiet":
			main = i
	if main < 0:
		main = list.size() - 1
	var order := range(list.size())
	order.erase(main)
	order.append(main)
	for i: int in order:
		if i < 0:
			continue
		var it: Array = list[i]
		var role := "primary" if i == main else ("quiet" if it.size() > 2 and str(it[2]) == "quiet" else "")
		box.add_act(_act(str(it[0]), it[1], role, str(it[3]) if it.size() > 3 else ""))


## A finger that starts on a sheet or a text must still scroll the card.
static func _pass_drags(n: Node) -> void:
	if (n is PanelContainer or n is RichTextLabel) and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_pass_drags(c)


# ---- seal and motion -------------------------------------------------------------------------------

static func _seal(tier_id: String, px: int) -> Control:
	var key := "shell_seal_" + tier_id
	var words := Loc.t(key)
	if Loc.bilingual:
		words += "\n" + Loc.pick(Loc._ui.get(key, ""), Loc.other())
	var s := UI.seal(words, px)
	s.name = "ShellSeal"
	return s


static func _seal_on(box: CardBox, tier_id: String, px: int) -> void:
	if tier_id in TIERS:
		box.seal = _seal(tier_id, px)
		box.add_child(box.seal)


static func _land(s: Control) -> void:
	s.visible = true
	UI.stamp(s)
	Haptics.tap()


## Keeps its parent, a seal, on the upper right corner of the board and inside the screen.
class Pin extends Node:
	var screen: Control
	var anchor: Control

	func place() -> void:
		if not is_instance_valid(anchor) or not anchor.is_inside_tree() or not is_inside_tree():
			return
		var s: Control = get_parent()
		var r := screen.get_global_transform().affine_inverse() * anchor.get_global_rect()
		s.size = s.custom_minimum_size
		var most := (screen.get_viewport_rect().size - s.size - Vector2(8, 8)).max(Vector2(8, 8))
		var top := clampf(r.position.y, 8.0, 88.0)  # clear of the score plaque
		s.position = Vector2(r.end.x - s.size.x + HANG, r.position.y - HANG).clamp(Vector2(8, top), most.max(Vector2(8, top)))


static func _stop(c: Control) -> void:
	if c.has_meta("shell_tw"):
		(c.get_meta("shell_tw") as Tween).kill()
		c.remove_meta("shell_tw")
	c.offset_transform_scale = Vector2.ONE


## 1 -> k -> 1, `times` times, `sec` each.
static func _swell(c: Control, k: float, sec: float, times: int) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tw := c.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in times:
		tw.tween_property(c, "offset_transform_scale", Vector2(k, k), sec * 0.4)
		tw.tween_property(c, "offset_transform_scale", Vector2.ONE, sec * 0.6)
	c.set_meta("shell_tw", tw)


## Places one sheet in the room it is given: as tall as its words ask, never taller than the room, then the middle
## scrolls. One column, or two on a wide canvas. Also runs the end-of-game sequence.
class CardBox extends Container:
	var card: PanelContainer
	var inset: MarginContainer
	var head: Control
	var cols: BoxContainer
	var left: ScrollContainer
	var body: VBoxContainer
	var right: VBoxContainer
	var side_scroll: ScrollContainer
	var side: VBoxContainer  # record and options: under the text, or on top of the right column
	var foot: BoxContainer
	var broad: Control  # options too wide for the right column: they get the left one, and the text goes right
	var note: Control
	var tray: Control  # result: on top of the text, or over the buttons when they have a column of their own
	var art: Print
	var roomy := false  # may be taller than its words, to show the picture
	var seal: Control
	var texts: Array = []  # [text node, inset]
	var acts: Array[Button] = []  # row order, main action last
	var may_split := true
	var wide_from := WIDE
	var pulse: Button
	var won := false
	var pops: Array[Control] = []
	var score: Label
	var counts: Array[String] = []
	var land: Callable  # _land() and _swell()
	var swell: Callable
	var _wide := false
	var _w := CARD_W
	var _side := 0  # step of SIDE_STEPS
	var _placing := false
	var _show: Tween
	var _hushed := false
	var _cue: Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process_input(false)

	func build(vb: VBoxContainer) -> void:
		cols = BoxContainer.new()
		cols.vertical = true
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(cols)
		left = _scroller()
		left.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left.custom_minimum_size.y = 48.0
		body = _column(left)
		cols.add_child(left)
		right = VBoxContainer.new()
		right.add_theme_constant_override("separation", UI.S3)
		cols.add_child(right)
		side_scroll = _scroller()
		side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_column(side_scroll).minimum_size_changed.connect(queue_sort)
		right.add_child(side_scroll)
		side = VBoxContainer.new()
		side.name = "ShellSide"
		side.add_theme_constant_override("separation", UI.S3)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot = BoxContainer.new()
		foot.alignment = BoxContainer.ALIGNMENT_CENTER
		foot.add_theme_constant_override("separation", UI.S3)
		right.add_child(foot)
		body.minimum_size_changed.connect(queue_sort)
		_cue = Control.new()
		_cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cue.draw.connect(_draw_cue)
		add_child(_cue)
		for sc: ScrollContainer in [left, side_scroll]:
			var bar := sc.get_v_scroll_bar()
			bar.changed.connect(_cue.queue_redraw)
			bar.value_changed.connect(_cue.queue_redraw.unbind(1))
			sc.item_rect_changed.connect(_settle)
			sc.get_child(0).minimum_size_changed.connect(_settle)

	func add_act(b: Button) -> void:
		acts.append(b)
		foot.add_child(b)

	func _scroller() -> ScrollContainer:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		# the bar's room is always kept: a text that wraps only beside the bar would show and hide it without end
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.follow_focus = true
		return sc

	func _column(sc: ScrollContainer) -> VBoxContainer:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", UI.S3)
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(vb)
		return vb

	func _ready() -> void:
		if seal != null:  # the head line keeps clear of the seal
			var room := Control.new()
			room.custom_minimum_size = Vector2(seal.custom_minimum_size.x - HANG - 10.0, 0)
			room.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(room)
			move_child(seal, -1)
			head.custom_minimum_size.y = seal.custom_minimum_size.y - 32.0
		_arrange(true)
		get_viewport().size_changed.connect(_arrange)
		_focus_main.call_deferred()
		if pulse != null and not UI.ACCESS.reduce_motion():
			var t := Timer.new()
			t.one_shot = true
			t.wait_time = PULSE_AFTER
			t.autostart = true
			t.timeout.connect(func():
				if not pulse.is_hovered() and not pulse.button_pressed and not UI.ACCESS.reduce_motion():
					swell.call(pulse, 1.04, 0.5, 2))
			add_child(t)
		if won:
			_celebrate()

	## The main button is ready for Enter or gamepad A; without one the first option is.
	func _focus_main() -> void:
		if not is_inside_tree() or is_queued_for_deletion():
			return
		if not acts.is_empty():
			_to_top.call_deferred()
			acts[-1].grab_focus()
			return
		var held := get_viewport().gui_get_focus_owner()
		if held != null and held.is_visible_in_tree() and not UI.is_back(held):
			if broad != null and broad.is_ancestor_of(held) and UI.KEYNAV.focusables(broad)[0] != held:
				get_tree().process_frame.connect(_to_held, CONNECT_ONE_SHOT)  # the level to play next, once the list has its size
			else:
				_to_top.call_deferred()
			return
		_to_top.call_deferred()
		for c: Control in UI.KEYNAV.focusables(card):
			if c is BaseButton:
				c.grab_focus()
				return

	## The first focus must not scroll the head of the text away.
	func _to_top() -> void:
		left.scroll_vertical = 0

	func _to_held() -> void:
		var held := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if held != null and left.is_ancestor_of(held):
			var end := held.get_global_rect().end.y - body.get_global_rect().position.y
			left.scroll_vertical = int(maxf(0.0, end + UI.S4 - left.size.y))

	func _settle() -> void:
		if not _placing and is_inside_tree():
			_placing = true
			_place.call_deferred()

	## Once the columns have their sizes: more width for rules that would scroll beside a short list, then the picture
	## goes on the larger empty part of the sheet, if there is one.
	func _place() -> void:
		_placing = false
		if not is_inside_tree() or is_queued_for_deletion():
			return
		var beside := side_scroll.get_child(0) as Control
		var gap := Vector2(left.size.y - body.get_combined_minimum_size().y, side_scroll.size.y - beside.get_combined_minimum_size().y)
		if _wide and broad != null and gap.y < 0.0 and gap.x > -200.0 and _side + 1 < SIDE_STEPS.size() \
				and cols.size.x - UI.S5 - SIDE_STEPS[_side + 1] - 14.0 >= body.get_combined_minimum_size().x:
			_side += 1
			_arrange(false, true)
			return
		if art == null:
			return
		var where := left if gap.x >= gap.y or not _wide else side_scroll
		var r := get_global_transform().affine_inverse() * where.get_global_rect()
		var used := (where.get_child(0) as Control).get_combined_minimum_size().y
		if used > 0.0:
			used += UI.S4
		r = Rect2(r.position + Vector2(2, used + 2), r.size - Vector2(14.0 + 6.0, used + 8.0 + (UI.S2 if where == side_scroll else 0)))
		var strip := r.size.y < PRINT_MIN.y
		var least := PRINT_STRIP if strip else PRINT_MIN
		var fits := _wide and r.size.x >= least.x and r.size.y >= least.y
		art.visible = fits
		if not fits:
			return
		var widest := STRIP_WIDEST if strip else PRINT_WIDEST
		if r.size.x > r.size.y * widest:
			var w := floorf(r.size.y * widest)
			r = Rect2(r.position + Vector2(floorf((r.size.x - w) * 0.5), 0), Vector2(w, r.size.y))
		if art.position != r.position or art.size != r.size:
			art.position = r.position
			art.size = r.size
			art.queue_redraw()
		art.fetch()

	## One or two columns, by the canvas; runs again when a phone is turned.
	func _arrange(force := false, wider := false) -> void:
		if not is_inside_tree():
			return
		if not wider:
			_side = 0
		var side_w := SIDE_STEPS[_side]
		var room := get_viewport_rect().size.x
		var wide := may_split and room >= wide_from and (not acts.is_empty() or side.get_child_count() > 0 or broad != null)
		var pad := UI.S2 if get_viewport_rect().size.y >= 600.0 else 0
		for k: String in ["left", "right", "top", "bottom"]:
			inset.add_theme_constant_override("margin_" + k, 10 if k == "left" or k == "right" else pad)
		_w = minf(CARD_W_WIDE if wide else CARD_W, room - 80.0)
		if force or wide != _wide:
			_wide = wide
			var held := get_viewport().gui_get_focus_owner()
			cols.vertical = not wide
			cols.add_theme_constant_override("separation", UI.S5 if wide else UI.S3)
			_deal(wide)
			side_scroll.visible = wide
			right.custom_minimum_size.x = side_w if wide else 0.0
			right.visible = wide or not acts.is_empty()
			foot.vertical = wide
			foot.visible = not acts.is_empty()
			var solo := acts.size() == 1
			for i in acts.size():
				var b := acts[i]
				foot.move_child(b, acts.size() - 1 - i if wide else i)
				b.custom_minimum_size = Vector2(SIDE_W, 84 if solo else 64) if wide else Vector2(320 if solo else 110, 64)
				b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if solo and not wide else Control.SIZE_EXPAND_FILL
			if held != null and (side.is_ancestor_of(held) or (broad != null and broad.is_ancestor_of(held))):
				held.grab_focus()
		if wide:
			right.custom_minimum_size.x = side_w
		var line_w := minf(TEXT_W, _w - SHEET_PAD - 12.0) if not wide or broad == null else side_w - 12.0
		for t: Array in texts:
			(t[0] as Control).custom_minimum_size.x = maxf(line_w - float(t[1]), 80.0)
		queue_sort()

	## Which part stands in which column. In one column: text, record and options, small print.
	func _deal(wide: bool) -> void:
		var beside := side_scroll.get_child(0) as VBoxContainer
		var swap := wide and broad != null
		for c: Control in [side, broad]:
			if c != null and c.get_parent() != null:
				c.get_parent().remove_child(c)
		side.visible = side.get_child_count() > 0
		if broad != null:
			for c in (body if swap else beside).get_children():
				c.reparent(beside if swap else body, false)
		if tray != null:  # the result over the buttons, the facts beside it
			var alone := body.get_child_count() <= (1 if tray.get_parent() == body else 0)
			tray.reparent(beside if wide and not alone else body, false)
			tray.get_parent().move_child(tray, 0)
		(beside if wide else body).add_child(side)
		if broad != null:
			body.add_child(broad)
		if note != null:
			note.get_parent().move_child(note, -1)

	func _get_minimum_size() -> Vector2:
		return card.get_combined_minimum_size() if card != null else Vector2.ZERO

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or card == null:
			return
		var need := card.get_combined_minimum_size()
		var tall := body.get_combined_minimum_size().y
		if _wide:
			var beside := (side_scroll.get_child(0) as Control).get_combined_minimum_size().y
			if foot.visible:
				beside += foot.get_combined_minimum_size().y + UI.S3
			if roomy and art != null:
				tall = maxf(tall, minf(tall, beside) + PRINT_ROOM)
			tall = maxf(tall, beside)
		elif foot.visible:
			tall += foot.get_combined_minimum_size().y + UI.S3
		var h := minf(maxf(need.y - cols.get_combined_minimum_size().y + tall, need.y), maxf(size.y, need.y))
		var w := maxf(minf(_w, size.x), need.x)
		var at := Vector2((size.x - w) * 0.5, maxf(size.y - h, 0.0) * 0.4).floor()
		fit_child_in_rect(card, Rect2(at, Vector2(w, h)))
		if seal != null:
			seal.size = seal.custom_minimum_size
			seal.position = Vector2(at.x + w - seal.size.x + HANG, at.y - HANG)
		_cue.position = Vector2.ZERO
		_cue.size = size
		_cue.queue_redraw()

	## Small coin with a chevron at the foot of the scrollbar while there is more to read below.
	func _draw_cue() -> void:
		for sc: ScrollContainer in [left, side_scroll]:
			var bar := sc.get_v_scroll_bar()
			if not sc.is_visible_in_tree() or bar.max_value - bar.page - bar.value < 16.0:
				continue
			var r := get_global_transform().affine_inverse() * bar.get_global_rect()
			var at := Vector2(r.get_center().x + 1.0, r.end.y - 11.0)
			_cue.draw_circle(at, 13.0, UI.INK, true, -1.0, true)
			_cue.draw_circle(at, 11.0, UI.GOLD_LIGHT, true, -1.0, true)
			_cue.draw_polyline(PackedVector2Array([at + Vector2(-5, -2), at + Vector2(0, 3), at + Vector2(5, -2)]), UI.INK, 3.0, true)

	## Stars pop, the score counts up, the seal lands: 1.12 s in all. Buttons work from the first frame.
	func _celebrate() -> void:
		if UI.ACCESS.reduce_motion():
			if seal != null:
				land.call(seal)
			return
		if pops.is_empty() and score == null and seal == null:
			return  # a plain card: nothing to play
		_show = create_tween().set_parallel()
		var gap := minf(0.2, 0.4 / maxf(pops.size() - 1, 1.0))
		for i in pops.size():
			var s := pops[i]
			var at := 0.2 + gap * i
			s.visible = false
			s.offset_transform_scale = Vector2(0.3, 0.3)
			_show.tween_callback(_pop.bind(s, i)).set_delay(at)
			_show.tween_property(s, "offset_transform_scale", Vector2.ONE, 0.22).set_delay(at) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if score != null and not counts.is_empty():
			score.custom_minimum_size.x = score.get_combined_minimum_size().x  # the badge beside it stays put
			score.text = counts[0]
			for i in range(1, counts.size()):
				_show.tween_callback(score.set_text.bind(counts[i])).set_delay(0.2 + 0.12 * i)
		if seal != null:
			seal.visible = false
			_show.tween_callback(land.bind(seal)).set_delay(0.9)
		_show.finished.connect(set_process_input.bind(false))
		set_process_input.call_deferred(true)  # not for the press that ended the game

	func _pop(s: Control, i: int) -> void:
		s.visible = true
		if not _hushed:
			Sfx.play("good", 0.7, 1.0 + 0.13 * mini(i, 4))

	## Any press goes straight to the end; the press itself still reaches what it was meant for.
	func _input(e: InputEvent) -> void:
		if e.is_pressed() and not e.is_echo() and _show != null and _show.is_running():
			_hushed = true
			set_process_input(false)
			_show.custom_step(5.0)
