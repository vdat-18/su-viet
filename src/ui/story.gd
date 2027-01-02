extends Control
## Illustrated story beats (visual-novel style) with optional narration. Source:
##   args.beats == "prologue"  -> Data.guide["prologue"]
##   args.beats == "intro"/"outro" -> episode["intro"/"outro"]
## args.then: "run" | "results" | "timeline"
## Staging: slow pan/zoom over the art, cross-fades, weather particles, ambience and era cues. The words are on a
## handscroll (story_scroll.gd) that opens from the middle; the speaker's print stands over its top edge.
## On the way to a battle the intro is told in three or four beats (KEY_BEATS); then "To battle" stands beside "Hear more",
## which tells the rest. Nothing is lost: Explore keeps every story whole, and the cards of unheard beats still unlock.
## Save key "motion" (default true), reduced motion and low effects each turn off everything that moves.

## One letter per beat, [intro, outro]: l leaves, m mist, e embers, r rain, d dust motes.
const SCENERY := {
	"ep01_hongbang": ["ddmlr", "mddd"], "ep02_aduongvuong": ["ellme", "emld"],
	"ep03_trieuda": ["llllm", "ldld"], "ep04_haibatrung": ["lldee", "emml"],
	"ep05_batrieu": ["dlllm", "emld"], "ep06_lynamde": ["llemmm", "mldl"],
	"ep07_maithucloan_phunghung": ["llelle", "elld"], "ep08_khuc": ["eldlle", "ledl"],
	"ep10_duongdinhnghe931": ["elllee", "eldl"], "ep11_bachdang938": ["eellmm", "mmld"],
	"ep12_dinhbolinh": ["elllle", "llld"], "ep13_lehoan981": ["delmme", "mldm"],
	"ep14_lythaito1010": ["ddllmm", "mmld"], "ep15_lythuongkiet1077": ["deemem", "meld"],
	"ep16_diephong_mongnguyen": ["eeddle", "eeld"], "ep17_bachdang1288": ["eelmmm", "mmmd"],
	"ep17b_nhaho1400": ["dddlle", "emld"], "ep18_lamson1418": ["llllee", "eldl"],
	"ep19_lethanhtong": ["dddddl", "eddl"], "ep19b_trinhnguyen": ["ddlell", "mmll"],
	"ep20_taysonraygam": ["llemmm", "memd"], "ep21_quangtrung1789": ["dlllle", "eeel"],
	"ep22_phapxamluoc1858": ["dmmeme", "eddl"], "ep23_yeunuoc_dautranh": ["elddlr", "dlml"],
	"ep23b_1930": ["ddddeeelr", "eeld"], "ep24_cachmang1945": ["llldr", "lddl"],
	"ep25_dienbienphu1954": ["llllr", "emml"], "ep25b_1954_1973": ["mlllr", "dddl"],
	"ep26_thongnhat1975": ["elllr", "dddl"], "ep27_doimoi1986": ["dddlr", "ldld"],
}
## The beats of the intro told before the battle, counted from 0: who and when, what it was about, the player's part.
## Picked by hand so that they make sense without the others and keep every "legend" / "made up for the game" remark
## about what they tell. An episode that is not listed, or has no more beats than this, is told whole.
const KEY_BEATS := {
	"ep00_tiensu_dongson": [0, 5, 6], "ep01_hongbang": [0, 2, 4], "ep02_aduongvuong": [0, 2, 4],
	"ep03_trieuda": [0, 3, 4], "ep04_haibatrung": [0, 2, 4], "ep04b_champa": [0, 6, 7],
	"ep04c_phunam_oceo": [0, 3, 6], "ep05_batrieu": [0, 3, 4], "ep06_lynamde": [1, 4, 5],
	"ep07_maithucloan_phunghung": [1, 3, 5], "ep08_khuc": [0, 1, 5], "ep10_duongdinhnghe931": [0, 1, 2],
	"ep11_bachdang938": [0, 1, 2, 5], "ep12_dinhbolinh": [0, 1, 5], "ep13_lehoan981": [1, 2, 5],
	"ep14_lythaito1010": [0, 3, 5], "ep15_lythuongkiet1077": [0, 4, 5], "ep16_diephong_mongnguyen": [0, 2, 5],
	"ep17_bachdang1288": [0, 2, 5], "ep17b_nhaho1400": [0, 1, 5], "ep18_lamson1418": [0, 2, 5],
	"ep19_lethanhtong": [0, 3, 5], "ep19b_trinhnguyen": [0, 3, 5], "ep19c_namtien": [0, 1, 6],
	"ep20_taysonraygam": [1, 3, 4, 5], "ep21_quangtrung1789": [0, 2, 5], "ep21b_nhanguyen1802": [0, 5, 7],
	"ep22_phapxamluoc1858": [0, 1, 5], "ep23a_yenthe": [0, 2, 5], "ep23_yeunuoc_dautranh": [0, 2, 3, 5],
	"ep23b_1930": [0, 4, 6, 8], "ep24_cachmang1945": [0, 1, 4], "ep24b_khangchien1946": [0, 4, 9],
	"ep25_dienbienphu1954": [0, 1, 4], "ep25b_1954_1973": [0, 1, 4], "ep26_thongnhat1975": [0, 2, 4],
	"ep26b_1976_1989": [0, 1, 8], "ep27_doimoi1986": [0, 2, 4],
}
const AMBIENCE := {"l": "leaves", "m": "mist", "e": "embers", "r": "rain", "d": ""}
## Camera moves: [zoom from, zoom to, focus from, focus to]; focus is a fraction of the screen.
const MOVES := [
	[1.04, 1.14, Vector2(0.5, 0.5), Vector2(0.4, 0.4)],
	[1.13, 1.13, Vector2(0.05, 0.4), Vector2(0.95, 0.4)],
	[1.15, 1.04, Vector2(0.65, 0.35), Vector2(0.5, 0.5)],
	[1.13, 1.13, Vector2(0.95, 0.5), Vector2(0.05, 0.3)],
]
const MOVE_SECONDS := 18.0
const SHEET_SIDE := 40.0
const SHEET_BOTTOM := 26.0
const HOLD := 0.12  # the scroll waits, rolled up, while main.gd takes the cover off the screen
const UNROLL := 0.42
const QUICK := 0.12  # every fade when nothing may move
const CARD := 168.0  # portrait print
const CARD_LIFT := 44.0  # how far it stands above the text row
const PRINT := CARD - 12.0  # the picture inside the card's mount
const GAP := 18
const RECAP_GAP := 18.0  # between the recap and the scroll: the rollers stand 14 above the paper
const SKY := 0.25  # of the height a painting has to spare, this part goes at the top: heads are up there, the scroll is below
const SIDE_W := 196.0
const COLUMN_EM := 32  # longest text line, in units of the type size
const MAX_PIPS := 9
const TEXT_MIN_H := 100.0
const TEXT_MAX_H := 420.0  # taller text scrolls (the screen is 720 high)
const StoryBridge := preload("res://src/core/story_bridge.gd")
const StoryScroll := preload("res://src/ui/story_scroll.gd")
const TruthBadge := preload("res://src/ui/truth_badge.gd")
const Weather := preload("res://src/ui/weather.gd")
const Platform := preload("res://src/core/platform.gd")
const Learn := preload("res://src/core/learn.gd")
## Truth labels, same words as the codex. Order = order of the badges.
const KIND_COLORS := {"true": UI.GREEN, "legend": UI.GOLD, "fiction": UI.INDIGO}

var args: Dictionary = {}
var _beats: Array = []
var _i := 0  # the beat on screen, an index into _beats (recordings and scenery go by it)
var _order: Array[int] = []  # the beats in the order they are told
var _at := 0  # place of _i in _order
var _short := 0  # how many beats come before the choice to go or to hear more; 0 = the story is told whole
var _art: TextureRect  # incoming / current picture
var _old: TextureRect  # outgoing picture during a cross-fade
var _move: Array = MOVES[0]
var _old_move: Array = MOVES[0]
var _t := 0.0
var _old_t := 0.0
var _moves_used := 0
var _fade: Tween
var _motion := true
var _weather: Weather
var _mood := ""
var _name: Label
var _sheet: StoryScroll
var _open_tw: Tween
var _head: HFlowContainer
var _head_gap: Control  # pushes the hint to the right end of the head row
var _badges: HFlowContainer
var _badge_key := ""  # what the badges on screen say
var _column: MarginContainer  # keeps the text lines short on wide screens
var _text: RichTextLabel
var _text_box: ScrollContainer
var _portrait: Control  # room for the print in the row
var _card: Panel
var _pic: TextureRect
var _who := ""
var _hint: Label
var _next: Button
var _arrow: TextureRect  # on _next; nudges once when the line is complete
var _arrow_tw: Tween
var _count: Label
var _steps: HBoxContainer  # counter, new cards, coins
var _cards: HBoxContainer  # a book and "+2": cards this story has put in the album
var _new_cards := 0
var _pips: Control
var _line_done := false
var _typing := 0.0
var _full_chars := 0
var _ep_id := ""
var _vo_missing := -1
var _skip: Button
var _ribbon: PanelContainer  # "Previously...", on the first intro beat only
var _recap: Label  # its words

static var _prints := {}  # "speaker@pixels" -> Texture2D


func _ready() -> void:
	add_to_group("voice_listeners")
	var kind: String = str(args.get("beats", "intro"))
	_ep_id = str(args.get("episode", ""))
	var tune: String = Music.mood_for_episode(_ep_id) if _ep_id != "" else "story"
	Sfx.music(tune)   # one loop only; Sfx remembers the name, so the next screen's music starts
	Music.play(tune)  # ... and a battle may have changed the tune behind its back
	if kind == "prologue":
		_beats = Data.guide.get("prologue", [])
	else:
		var ep := Data.episode(_ep_id)
		_beats = ep.get(kind, [])
	if _beats.is_empty():
		_finish()
		return
	_order.assign(range(_beats.size()))
	if kind == "intro" and str(args.get("then", "")) == "run":
		var first: Array = (KEY_BEATS.get(_ep_id, []) as Array).filter(func(k: int) -> bool: return k < _beats.size())
		if first.size() > 0 and first.size() < _beats.size():
			_short = first.size()
			_order.assign(first + range(_beats.size()).filter(func(k: int) -> bool: return not first.has(k)))
	_motion = bool(Save.get_v("motion", true)) and not UI.ACCESS.reduce_motion()
	clip_contents = true
	var backing := ColorRect.new()
	backing.color = UI.HUD_BG
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(backing)
	add_child(backing)
	_old = _layer()
	_art = _layer()
	if _motion:
		_weather = Weather.new()
		_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(_weather)
		add_child(_weather)
	_build_sheet()
	var skip := _skip
	# someone who has just finished the episode before needs no recap of it (the briefing details still have it)
	var before := StoryBridge.ribbon(_ep_id) if kind == "intro" and not _played_before() else ""
	if before != "":
		_add_ribbon(before)
	# keyboard / gamepad: the whole page is the "next line" target (Enter, Space or A), arrows reach Skip
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	# the page covers the Skip button, so the engine's geometric search finds no way between them: link both ways
	for side_id: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_focus_neighbor(side_id, get_path_to(skip))
		skip.set_focus_neighbor(side_id, skip.get_path_to(self))
	focus_next = get_path_to(skip)
	focus_previous = get_path_to(skip)
	skip.focus_next = skip.get_path_to(self)
	skip.focus_previous = skip.get_path_to(self)
	_show(_order[0])
	resized.connect(_on_resized)
	_open_sheet()
	Sfx.cue(_era_cue())


func _build_sheet() -> void:
	_sheet = StoryScroll.new()
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sheet.offset_left = SHEET_SIDE
	_sheet.offset_right = -SHEET_SIDE
	_sheet.offset_top = -SHEET_BOTTOM  # as high as its content
	_sheet.offset_bottom = -SHEET_BOTTOM
	_sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN  # long bilingual beats grow upward, not off screen
	add_child(_sheet)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", GAP)
	var foot := MarginContainer.new()  # the band under a block and cut-off text keep clear of the scroll's red rule
	foot.add_theme_constant_override("margin_bottom", 6)
	foot.add_child(hb)
	_sheet.add_child(foot)
	hb.add_child(_build_portrait())
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	_column = MarginContainer.new()
	vb.add_child(_column)
	var lines := VBoxContainer.new()  # the hint ends where the text lines end
	lines.add_theme_constant_override("separation", UI.S2)
	_column.add_child(lines)
	_head = HFlowContainer.new()  # the badges wrap under the name if there is no room
	_head.add_theme_constant_override("h_separation", 14)
	lines.add_child(_head)
	_name = UI.misprint(UI.label("", UI.T_H2, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	_head.add_child(_name)
	_badges = HFlowContainer.new()
	_badges.add_theme_constant_override("h_separation", UI.S2)
	_badges.add_theme_constant_override("v_separation", UI.S1)
	_badges.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(_badges)
	_head_gap = Control.new()
	_head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(_head_gap)
	var how := Loc.t("tap_continue")
	if not Platform.show_keys():
		how = how.replace(" / Space", "")  # a phone has no such key
	_hint = UI.label(how, UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(_hint)
	_text_box = ScrollContainer.new()
	_text_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text_box.custom_minimum_size = Vector2(0, TEXT_MIN_H)
	lines.add_child(_text_box)
	_text = UI.rich("", UI.T_BODY_L)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not UI.ACCESS.dyslexia():  # easy-read mode has its own, wider gap
		_text.add_theme_constant_override("line_separation", 4)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # height is final before typing ends
	_text.minimum_size_changed.connect(_fit_text)
	_text_box.add_child(_text)
	vb.resized.connect(_fit_column.bind(vb))
	hb.add_child(_build_side())
	_pass_through(_sheet)


## The speaker as a small mounted print. It is taller than the room it takes, so it stands over the scroll's edge.
func _build_portrait() -> Control:
	_portrait = Control.new()
	_portrait.custom_minimum_size = Vector2(CARD, CARD - CARD_LIFT)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_card = Panel.new()
	var mount := UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_M, 2, 0)
	if not (UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()):
		mount.shadow_color = Color(UI.INK, 0.3)
		mount.shadow_size = 1
		mount.shadow_offset = Vector2(3, 3)
	_card.add_theme_stylebox_override("panel", mount)
	_card.position = Vector2(0, -CARD_LIFT)
	_card.size = Vector2(CARD, CARD)
	_portrait.add_child(_card)
	_pic = UI.tex_rect("p_ong_su")
	_pic.position = Vector2(6, 6)
	_pic.size = Vector2(PRINT, PRINT)
	_card.add_child(_pic)
	return _portrait


## Counter and coins, then the two blocks. Only one block is red: the way to the battle, else "Continue".
func _build_side() -> VBoxContainer:
	var side := VBoxContainer.new()
	var grown := UI.fs(UI.T_BODY) - UI.T_BODY  # larger words (the default on phones): larger blocks to hit
	var block := Vector2(SIDE_W, UI.MIN_TOUCH) + Vector2(5, 3) * grown
	side.custom_minimum_size = Vector2(block.x, 0)
	side.alignment = BoxContainer.ALIGNMENT_END
	side.add_theme_constant_override("separation", UI.S3)
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", UI.S2)
	_count = UI.label("", UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
	_count.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	steps.add_child(_count)
	_cards = HBoxContainer.new()
	_cards.name = "NewCards"
	_cards.add_theme_constant_override("separation", UI.S1)
	_cards.hide()
	var book := TextureRect.new()
	book.texture = UI.icon_tex("book", 22, UI.GREEN)
	book.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_cards.add_child(book)
	var plus := UI.label("", UI.T_CAPTION, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false)
	plus.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	_cards.add_child(plus)
	_steps = steps
	steps.add_child(_cards)
	_build_pips()
	side.add_child(steps)
	_next = UI.button(Loc.t("btn_continue"), _press_next, block)
	_next.focus_mode = Control.FOCUS_NONE  # the page itself is the "next" target for keys and gamepad
	_arrow = TextureRect.new()
	_arrow.texture = UI.icon_tex("next", 24, Color.WHITE)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_next.add_child(_arrow)
	_next.draw.connect(_tint_arrow)
	side.add_child(_next)
	# on the way to a battle the button says so and goes all the way there
	_skip = UI.button(Loc.t("btn_skip_story" if _to_battle() else "btn_skip"), _skip_story, block)
	if _to_battle():
		UI.primary(_skip)
	else:
		UI.primary(_next)
		UI.quiet(_skip)
	side.add_child(_skip)
	return side


## One coin per beat still planned: the short telling, or all of them after "Hear more".
func _build_pips() -> void:
	if _pips != null:
		_steps.remove_child(_pips)
		_pips.queue_free()
		_pips = null
	var n := _planned()
	if n <= MAX_PIPS:
		_pips = UI.pips(0, n, 18 if n <= 6 else 14)
		_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_steps.add_child(_pips)


func _planned() -> int:
	return _short if _short > 0 else _beats.size()


func _played_before() -> bool:
	for k in range(1, Data.episodes.size()):
		if str(Data.episodes[k]["id"]) == _ep_id:
			return Save.episode_done(str(Data.episodes[k - 1]["id"]))
	return false


## The arrow wears the label's colour in every state of the block.
func _tint_arrow() -> void:
	var slot := "font_color"
	match _next.get_draw_mode():
		BaseButton.DRAW_PRESSED: slot = "font_pressed_color"
		BaseButton.DRAW_HOVER: slot = "font_hover_color"
		BaseButton.DRAW_HOVER_PRESSED: slot = "font_hover_pressed_color"
	_arrow.self_modulate = _next.get_theme_color(slot)


## First sight of the screen. Taps work from the first frame: _advance() finishes this at once.
func _open_sheet() -> void:
	if not _motion:
		_fade_in(_sheet)
		if _ribbon:
			_fade_in(_ribbon)
		return
	_sheet.open = 0.0
	_open_tw = create_tween()
	_open_tw.tween_interval(HOLD)
	_open_tw.tween_callback(_sheet.unroll.bind(UNROLL))
	UI.enter(_card, "rise", HOLD + 0.15)
	if _ribbon:
		UI.enter(_ribbon, "fade", HOLD)


func _snap_sheet() -> void:
	if _open_tw != null:
		_open_tw.kill()
		_open_tw = null
	_sheet.snap()


func _fade_in(c: CanvasItem) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, QUICK)


## Lands from a little larger, words level. Visual only: the layout does not move.
func _land(c: Control) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	c.offset_transform_scale = Vector2(1.3, 1.3)
	c.create_tween().tween_property(c, "offset_transform_scale", Vector2.ONE, 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _add_ribbon(text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var tag := UI.label(Loc.t("story_previously"), UI.T_CAPTION, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false)
	tag.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var recap := UI.label(text, UI.T_BODY, UI.PAPER)
	# both sit on the baseline of the first line
	var drop := UI.FONT_BODY.get_ascent(UI.fs(UI.T_BODY)) - UI.FONT_STRONG.get_ascent(UI.fs(UI.T_CAPTION))
	var lift := StyleBoxEmpty.new()
	lift.content_margin_top = roundf(drop)
	tag.add_theme_stylebox_override("normal", lift)
	row.add_child(tag)
	recap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(recap)
	_recap = recap
	_ribbon = UI.lacquer(row)
	add_child(_ribbon)
	_pass_through(_ribbon)
	_sheet.resized.connect(_seat_ribbon)
	_ribbon.minimum_size_changed.connect(_seat_ribbon)  # a plate cannot shrink before its label has wrapped
	_seat_ribbon()


## The recap stands on the scroll, beside the portrait: all the words in one place, the painting's faces clear.
## Without room there (very long or very large text) it hangs from the top of the screen.
func _seat_ribbon() -> void:
	if not _ribbon.visible:
		return
	var left := SHEET_SIDE + StoryScroll.PAD_X + CARD + GAP  # in line with the text
	var wide := size.x - left - SHEET_SIDE - StoryScroll.PAD_X
	var foot := _sheet.position.y - RECAP_GAP
	var high := _recap_height(wide)
	if foot - high < 8.0:
		left = SHEET_SIDE
		wide = size.x - SHEET_SIDE * 2.0
		high = _recap_height(wide)
		foot = 8.0 + high
	_ribbon.position = Vector2(left, foot - high)
	_ribbon.size = Vector2(wide, high)


## Height of the recap plate at this width. Measured, because a wrapping label only knows after its next layout.
func _recap_height(wide: float) -> float:
	var pad := _ribbon.get_theme_stylebox("panel").get_minimum_size()
	var tag := _ribbon.get_child(0).get_child(0) as Control
	var room := maxf(wide - pad.x - tag.get_combined_minimum_size().x - UI.S3, 50.0)
	var font := _recap.get_theme_font("font")
	var fs := _recap.get_theme_font_size("font_size")
	var one := font.get_height(fs)
	var lines := roundf(font.get_multiline_string_size(_recap.text, HORIZONTAL_ALIGNMENT_LEFT, room, fs).y / one)
	return ceilf(pad.y + lines * one + (lines - 1.0) * _recap.get_theme_constant("line_spacing"))


func _layer() -> TextureRect:
	var r := UI.tex_rect("title")
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	UI.full(r)
	add_child(r)
	return r


## Pictures are taller than the screen: show their upper part, the scroll covers the rest anyway.
func _seat_art(r: TextureRect) -> void:
	var spare := 0.0
	if r.texture != null and r.texture.get_width() > 0:
		spare = maxf(0.0, size.x * r.texture.get_height() / r.texture.get_width() - size.y)
	r.offset_top = -spare * SKY
	r.offset_bottom = spare * (1.0 - SKY)


func _on_resized() -> void:
	_seat_art(_art)
	_seat_art(_old)
	if _ribbon:
		_seat_ribbon()
	_show_hint()


## The speaker's portrait at the size it is seen: shrunk well once, not roughly on every frame.
func _print_of(who: String) -> Texture2D:
	var px := int(ceilf(PRINT * maxf(get_viewport().get_screen_transform().get_scale().y, 0.1) / 40.0)) * 40
	if ArtPack.away("p_" + who):  # web: no copy of it yet
		return ArtPack.stand_in("p_" + who, px)
	var full: Texture2D = Fx.tex("p_" + who)
	if full == null:
		return null
	if full.get_width() < px * 1.5:
		return full
	var key := "%s@%d" % [who, px]
	if not _prints.has(key):
		var img := full.get_image()
		if img == null or img.is_empty():
			return full
		if img.is_compressed():
			img.decompress()
		img.resize(px, int(roundf(float(px) * img.get_height() / img.get_width())), Image.INTERPOLATE_LANCZOS)
		_prints[key] = ImageTexture.create_from_image(img)
	return _prints[key]


func _pass_through(n: Node) -> void:
	if n is Control and not n is BaseButton:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_pass_through(c)


func _exit_tree() -> void:
	if _open_tw != null:
		_open_tw.kill()
	Sfx.release_ambience(self)


func _era_cue() -> String:
	var era: Variant = Data.episode(_ep_id).get("era", "") if _ep_id != "" else ""
	var name := Loc.pick(era, "vi")
	if "dựng nước" in name:
		return "drum"
	if "hiện đại" in name or "Pháp" in name:
		return "modern"
	return "flute"


func _set_mood(i: int) -> void:
	var kind: String = str(args.get("beats", "intro"))
	var row: Array = SCENERY.get(_ep_id, [])
	var letters := "d" if kind == "prologue" else "l"
	if kind != "prologue" and not row.is_empty():
		letters = row[1 if kind == "outro" else 0]
	var mood := letters[mini(i, letters.length() - 1)]
	if mood == "e" and _mood != "e" and i > 0:
		Sfx.cue("war")
	_mood = mood
	Sfx.ambience(AMBIENCE.get(mood, ""), self)
	if _weather:
		_weather.set_mood(mood)


func _set_art(t: Texture2D) -> void:
	if t == _art.texture and _art.modulate.a > 0.0:
		return  # same painting: let the camera keep moving
	if _fade:
		_fade.kill()
	_old.texture = _art.texture
	_old.modulate.a = _art.modulate.a
	_old_move = _move
	_old_t = _t
	_art.texture = t
	_art.modulate.a = 0.0
	_move = MOVES[_moves_used % MOVES.size()]
	_moves_used += 1
	_t = 0.0
	_seat_art(_art)
	_seat_art(_old)
	_frame_art(_art, _move, _t)
	_frame_art(_old, _old_move, _old_t)
	var dur := 0.9 if _motion else QUICK
	_fade = create_tween()
	_fade.tween_property(_art, "modulate:a", 1.0, dur)
	_fade.tween_property(_old, "modulate:a", 0.0, 0.05)


## Zooming about a pivot inside the screen can never uncover an edge.
func _frame_art(r: TextureRect, move: Array, t: float) -> void:
	if not _motion:
		return
	var k := smoothstep(0.0, 1.0, clampf(t / MOVE_SECONDS, 0.0, 1.0))
	var eye := (move[2] as Vector2).lerp(move[3], k)
	r.pivot_offset = size * Vector2(eye.x, eye.y * 0.3)  # near the top, so zooming in cuts no heads
	r.scale = Vector2.ONE * lerpf(move[0], move[1], k)


func _show(i: int) -> void:
	_i = i
	_at = _order.find(i)
	if _ribbon:
		_ribbon.visible = _at == 0
	var b: Dictionary = _beats[i]
	for cid in b.get("unlock", []):  # quietly: a message for every card covered the painting and the next screen
		if not Save.has_codex(str(cid)):
			Learn.keep_card(str(cid))
			_new_cards += int(Save.has_codex(str(cid)))
	_cards.visible = _new_cards > 0
	(_cards.get_child(1) as Label).text = "+%d" % _new_cards
	_mark_fork()
	var art_name := str(b.get("art", ""))
	var t: Texture2D = Fx.tex(art_name)
	if t == null:
		t = Fx.tex(str(Data.episode(_ep_id).get("art", {}).get("card", "title")))
	_set_art(t)
	_set_mood(i)
	var who := str(b.get("who", "ong_su"))
	_pic.texture = _print_of(who)
	_portrait.visible = _pic.texture != null
	_name.text = Loc.pick(b.get("name", Data.guide.get("names", {}).get(who, "")))
	if _who != "" and _who != who:  # somebody else speaks
		for c: Control in [_card, _name]:
			if _motion:
				UI.enter(c, "rise" if c == _card else "fade")
			else:
				_fade_in(c)
	_who = who
	_show_badges(b)
	_show_hint()
	var txt := Loc.both(b.get("text", ""))
	_text.text = txt
	_full_chars = _text.get_total_character_count()
	_text.visible_characters = 0 if _motion else _full_chars
	_line_done = not _motion
	if _arrow_tw != null:
		_arrow_tw.kill()
		_rest_arrow()
	_text_box.scroll_vertical = 0
	_typing = 0.0
	_count.text = "%d / %d" % [_at + 1, _planned()]
	_show_pips()
	var vo := _vo_path(i)
	_vo_missing = -1
	if Loc.lang == "vi":
		if Sfx._load(vo) == null:
			_vo_missing = i  # web: the recording may still arrive (see voice_ready)
		Sfx.speak(vo)
	else:
		Sfx.stop_voice()


## Truth labels the data gives this beat: its own "kind", else the kinds of the codex cards it
## unlocks (the badge then says it is about the card). No data, no badge.
func beat_kinds(b: Dictionary) -> Array:
	var found: Array = [str(b.get("kind", ""))]
	if found[0] == "":
		for cid in b.get("unlock", []):
			found.append(str(Data.codex.get(str(cid), {}).get("kind", "")))
	return KIND_COLORS.keys().filter(func(k): return k in found)


func _show_badges(b: Dictionary) -> void:
	for c in _badges.get_children():
		_badges.remove_child(c)
		c.queue_free()
	var own := str(b.get("kind", "")) != ""
	var kinds := beat_kinds(b)
	var key := "%s %s" % [own, kinds]
	var fresh := key != _badge_key and _badge_key != ""  # the same labels as on the last beat stay put
	_badge_key = key
	_badges.visible = not kinds.is_empty()
	for kind: String in kinds:
		var text := Loc.t("kind_" + kind)
		if not own:
			text = Loc.t("story_card_badge") + ": " + text
		var l: Label = TruthBadge.make(kind, text)
		_badges.add_child(l)
		if fresh and _motion:
			_land(l)


## "Tap to continue" is said once, on the first beat, and only where it fits beside the name and the labels.
func _show_hint() -> void:
	var need := _name.get_combined_minimum_size().x + _hint.get_combined_minimum_size().x + 14.0 * 3.0
	for l: Control in _badges.get_children():
		need += l.get_combined_minimum_size().x + UI.S2
	var other := _portrait.get_combined_minimum_size().x + GAP if _portrait.visible else 0.0
	var free := size.x - (SHEET_SIDE + StoryScroll.PAD_X) * 2.0 - other - GAP - _side_width()
	free = minf(free, COLUMN_EM * UI.fs(UI.T_BODY_L))
	_hint.visible = _at == 0 and need <= free
	_head_gap.visible = _hint.visible


func _side_width() -> float:
	return (_skip.get_parent() as Control).get_combined_minimum_size().x


func _show_pips() -> void:
	if _pips == null:
		return
	var step := int(_pips.get_meta("done", 0)) + 1
	_pips.set_meta("done", _at + 1)
	_pips.queue_redraw()
	for c in _pips.get_children():
		c.queue_free()
	if _motion and step == _at + 1 and _at > 0:  # the new coin lands on its place in the row
		var d := int(_pips.custom_minimum_size.y)
		var coin := UI.pips(1, 1, d)
		coin.size = Vector2(d, d)
		coin.position.x = (_pips.custom_minimum_size.x - d) / maxf(_planned() - 1, 1) * _at
		_pips.add_child(coin)
		_land(coin)


func _fit_text() -> void:
	_text_box.custom_minimum_size.y = clampf(_text.get_combined_minimum_size().y, TEXT_MIN_H, TEXT_MAX_H)


## Lines longer than about 32 em are hard to follow: the rest of a wide sheet stays empty.
func _fit_column(vb: Control) -> void:
	var spare := vb.size.x - COLUMN_EM * UI.fs(UI.T_BODY_L)
	_column.add_theme_constant_override("margin_right", int(maxf(spare, 0.0)))


## The line is fully shown: the arrow on "Continue" nudges twice, then rests.
func _finish_line() -> void:
	_text.visible_characters = _full_chars
	if _line_done:
		return
	_line_done = true
	if not _motion:
		return
	var x := _arrow.position.x
	_arrow_tw = _arrow.create_tween().set_trans(Tween.TRANS_SINE).set_loops(2)
	_arrow_tw.tween_property(_arrow, "position:x", x + 6.0, 0.16)
	_arrow_tw.tween_property(_arrow, "position:x", x, 0.16)
	_arrow_tw.finished.connect(_rest_arrow)


func _rest_arrow() -> void:
	_arrow_tw = null
	_arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 12)


func _vo_path(i: int) -> String:
	return "res://assets/audio/vo/%s_%s%d.mp3" % [_ep_id if _ep_id != "" else "guide", str(args.get("beats", "intro")), i]


## Web: a narration pack was mounted. Speak the current beat if its recording just became available.
func voice_ready() -> void:
	if _vo_missing != _i or _i < 0 or _i >= _beats.size() or Loc.lang != "vi":
		return
	var v: AudioStreamPlayer = Sfx._voice
	if v != null and v.playing:
		return
	if Sfx._load(_vo_path(_i)) != null:
		_vo_missing = -1
		Sfx.speak(_vo_path(_i))


func _process(delta: float) -> void:
	if _art:
		_t += delta
		_old_t += delta
		_frame_art(_art, _move, _t)
		_frame_art(_old, _old_move, _old_t)
	if _text and _text.visible_characters < _full_chars:
		_typing += delta * 70.0
		_text.visible_characters = int(_typing)
		if _typing >= _full_chars:
			_finish_line()


## Mouse and touch (touch arrives as an emulated mouse click, so it advances only once).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]:
		_advance()
	elif event.is_action_pressed("ui_cancel") and not event.is_echo():
		_skip_story()  # Esc / gamepad B skips, like the Skip button
	elif event is InputEventJoypadButton and event.is_action_pressed("ui_accept"):
		_advance()


func _advance() -> void:
	if _beats.is_empty():
		return
	_snap_sheet()
	if _text.visible_characters < _full_chars:
		_finish_line()
		return
	var bar := _text_box.get_v_scroll_bar()
	if bar.value + bar.page < bar.max_value - 1.0:  # capped text: read the rest before the next line
		_text_box.scroll_vertical += int(bar.page * 0.8)
		return
	if _at_fork():
		_skip_story()  # the short telling is over: a tap goes on to the battle
	elif _at + 1 < _beats.size():
		_show(_order[_at + 1])
	else:
		_finish()


## Is this the last beat of the short telling? The two blocks then read "Hear more" and "To battle".
func _at_fork() -> bool:
	return _short > 0 and _at == _short - 1


func _mark_fork() -> void:
	var on := _at_fork()
	_next.text = Loc.t("story_more" if on else "btn_continue")
	_next.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE  # elsewhere the page itself is the "next" target
	if on:
		_skip.focus_neighbor_top = _skip.get_path_to(_next)
		_next.focus_neighbor_bottom = _next.get_path_to(_skip)
	if _skip.is_inside_tree() and _to_battle():
		_skip.text = Loc.t("story_go" if on else "btn_skip_story")


## The "Continue" block. At the fork it tells the rest of the story instead of leaving.
func _press_next() -> void:
	if not _at_fork() or _text.visible_characters < _full_chars:
		_advance()
		return
	_short = 0
	_build_pips()
	_show(_order[_at + 1])
	grab_focus()


func _to_battle() -> bool:
	return str(args.get("then", "")) in ["run", "play_next"]


## The Skip button. Heading for a battle, it also jumps over the episode intro that follows the prologue.
## Nothing is lost: the listen screen (Explore) keeps the prologue and every open episode's story.
func _skip_story() -> void:
	if not _to_battle():
		_finish()
		return
	var next_id := str(Data.next_episode()["id"])
	var skipped := _beats.duplicate()
	if str(args.get("then", "")) == "play_next":  # the intro that is jumped over too
		skipped.append_array(Data.episode(next_id).get("intro", []))
	for b: Dictionary in skipped:  # the codex cards of unseen beats still unlock
		for cid in b.get("unlock", []):
			Learn.keep_card(str(cid))
	Save.save()
	Sfx.stop_voice()
	var id := _ep_id if str(args.get("then", "")) == "run" else next_id
	Learn.battle(id, Learn.keep_view({}, args))


func _finish() -> void:
	Sfx.stop_voice()
	var then: String = str(args.get("then", "timeline"))
	match then:
		"run":
			Fx.goto("run", Learn.keep_view({"episode": _ep_id}, args))
		"results":
			Fx.goto("results", args.get("results", {}))
		"play_next":  # after the prologue: straight into the first unfinished episode
			Learn.start(str(Data.next_episode()["id"]), Learn.keep_view({}, args))
		"watch":  # story-only mode: intro, then outro, no battle
			Fx.goto("story", {"episode": _ep_id, "beats": "outro", "then": "watched"})
		"watched":
			if not Save.episode_done(_ep_id):
				Save.mark_done(_ep_id, 0)  # unlocks the next episode, earns no stars
			Fx.goto("timeline")
		_:
			Fx.goto("timeline")
