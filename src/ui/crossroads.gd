extends Control
## "Ngã rẽ lịch sử" (History crossroads): a non-combat decision mode.
## The pupil reads a situation, picks one of 2-3 choices, then learns what the historical figure
## actually did, why and what followed (all from episode JSON, cited verbatim), plus a gentle note
## on the choice they made when it differs. Invented alternatives are labelled "game design, not history".
## Data: src/data/crossroads.json (scenarios with "uncertain": true are skipped in play).
## Strings: src/data/ui/crossroads.json (merged by Loc).
## Header, list card and result card come from game_shell.gd.
## Args: back (scene), scenario (id, optional; empty shows the list).

const Shell := preload("res://src/ui/game_shell.gd")
const DATA := "res://src/data/crossroads.json"
const SAVE_KEY := "crossroads_done"
const MERIT_FIRST := 4
const MERIT_AGAIN := 1
const LETTERS := "ABC"
const WIDE := 1180.0         # canvas width from which story and choices stand side by side

var args: Dictionary = {}
var _all: Array = []
var _body: VBoxContainer
var _done_lbl: Label
var _last_id := ""


func _ready() -> void:
	Sfx.music("story")
	_all = _load()
	_body = Shell.open(self, Loc.t("cr_title"), str(args.get("back", "menu")), {"help": Shell.steps([Loc.t("cr_help")])})
	_done_lbl = Shell.stat(_body, "done", "check", 52)
	_tally()
	var sc := _find(str(args.get("scenario", "")))
	if sc.is_empty():
		_list()
	else:
		_choose(sc)


# ---------------------------------------------------------------- data

## Playable scenarios only: uncertain ones and ones with a broken shape are left out.
func _load() -> Array:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not (p is Dictionary):
		return []
	var out: Array = []
	for s: Variant in (p as Dictionary).get("scenarios", []):
		if not (s is Dictionary):
			continue
		var d: Dictionary = s
		if d.get("uncertain", false):
			continue
		var opts: Array = d.get("options", [])
		if opts.size() < 2 or not opts.any(func(o): return o.get("actual", false)):
			continue
		out.append(d)
	return out


func _find(id: String) -> Dictionary:
	for s: Dictionary in _all:
		if str(s["id"]) == id:
			return s
	return {}


func _done() -> Dictionary:
	var d: Variant = Save.get_v(SAVE_KEY, {})
	return d if d is Dictionary else {}


## Same notion of "reached" as the timeline order game: lesson finished or any of its cards found.
func _reached(ep_id: String) -> bool:
	if Save.episode_done(ep_id):
		return true
	for c: Dictionary in Data.episode(ep_id).get("codex", []):
		if Save.has_codex(str(c["id"])):
			return true
	return false


func _ep_title(ep_id: String) -> String:
	return Loc.pick(Data.episode(ep_id).get("title", ep_id))


## Scenarios from lessons the pupil has reached first, then the rest, each in the order of the data file.
func _ordered() -> Array:
	var a: Array = _all.filter(func(s): return _reached(str(s["episode"])))
	var b: Array = _all.filter(func(s): return not _reached(str(s["episode"])))
	return a + b


func _pick_random() -> Dictionary:
	var done := _done()
	var pools: Array = [
		_all.filter(func(s): return _reached(str(s["episode"])) and not done.has(str(s["id"])) and str(s["id"]) != _last_id),
		_all.filter(func(s): return not done.has(str(s["id"])) and str(s["id"]) != _last_id),
		_all.filter(func(s): return str(s["id"]) != _last_id),
		_all,
	]
	for pool: Array in pools:
		if not pool.is_empty():
			return pool[randi() % pool.size()]
	return {}


# ---------------------------------------------------------------- shared bits

func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## Crossroads already taken, of all there are.
func _tally() -> void:
	var done := _done()
	_done_lbl.text = "%d/%d" % [_all.filter(func(s): return done.has(str(s["id"]))).size(), _all.size()]


## Plain (non-BBCode) text for buttons; adds the other language on a second line in bilingual mode.
func _plain(d: Variant) -> String:
	var a := Loc.pick(d)
	if Loc.bilingual and d is Dictionary:
		var b := Loc.pick(d, Loc.other())
		if b != "" and b != a:
			return a + "\n" + b
	return a


## A paper card with a tag line (symbol + words, never colour alone) and body text.
func _block(tag: String, tag_color: Color, body_bbcode: String, tone := "", size: int = UI.T_BODY) -> PanelContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	if tag != "":
		vb.add_child(UI.heading(tag, UI.T_H3, tag_color))
	vb.add_child(UI.rich(body_bbcode, size))
	var p := UI.card(vb, tone)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


func _random() -> void:
	var s := _pick_random()
	if not s.is_empty():
		_choose(s)


func _column(sep: int) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", sep)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return vb


## The lesson's own illustration on a paper mat; null when there is none.
func _print_of(ep_id: String, height: float) -> Control:
	var tex := Fx.tex(str(Data.episode(ep_id).get("art", {}).get("card", "")))
	if tex == null:
		return null
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(0, height)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel", UI.box(UI.PAPER_LIGHT, UI.INK, 4, 3, 7))
	mat.mouse_filter = Control.MOUSE_FILTER_PASS
	mat.add_child(pic)
	return mat


# ---------------------------------------------------------------- list

func _list() -> void:
	_clear()
	if _all.is_empty():
		Shell.intro(_body, {"lead": Loc.t("cr_title"), "steps": [Loc.t("cr_empty")]})
		return
	var done := _done()
	var list := _column(UI.S3)
	list.custom_minimum_size.x = 400.0
	for s: Dictionary in _ordered():
		var learned := _reached(str(s["episode"]))
		var taken := done.has(str(s["id"]))
		var status := Loc.t("cr_st_learned" if learned else "cr_st_new")
		if taken:
			status += "   " + Loc.t("cr_st_done")
		var b := UI.button_icon("check" if taken else ("star" if learned else "scroll"),
			"%s  ·  %s\n%s" % [Loc.pick(s["year"]), _plain(s["title"]), status], func(): _choose(s), Vector2(0, 88))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if taken or learned:
			UI.tone(b, "jade" if taken else "gold")
		list.add_child(b)
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	Shell.intro(_body, {"lead": Loc.t("cr_list"), "steps": Shell.steps([Loc.t("cr_help")]), "extra": room, "wide": true,
		"start_text": Loc.t("cr_random"), "start": _random})


# ---------------------------------------------------------------- play

func _choose(sc: Dictionary) -> void:
	_clear()
	_last_id = str(sc["id"])
	var size := get_viewport_rect().size
	var wide := size.x >= WIDE
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 5], ["right", 8], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	scroll.add_child(room)
	var cols := BoxContainer.new()
	cols.vertical = not wide
	cols.add_theme_constant_override("separation", UI.S5 if wide else UI.S4)
	room.add_child(cols)
	# the story, on the one sheet of the screen
	var story := _column(UI.S3)
	var pic := _print_of(str(sc["episode"]), 200.0) if wide else null
	if pic != null:
		story.add_child(pic)
	story.add_child(UI.heading("%s  ·  %s" % [Loc.pick(sc["year"]), Loc.pick(sc["title"])], UI.T_H2))
	story.add_child(UI.label(Loc.t("cr_from") % _ep_title(str(sc["episode"])), UI.T_CAPTION, UI.INK_SOFT))
	story.add_child(UI.heading(Loc.t("cr_situation"), UI.T_H3, UI.INDIGO))
	story.add_child(UI.rich(Loc.both(sc["situation"]), UI.T_BODY))
	var inset := MarginContainer.new()
	for side: Array in [["left", 10], ["right", 10], ["top", 8], ["bottom", 8]]:
		inset.add_theme_constant_override("margin_" + str(side[0]), side[1])
	inset.add_child(story)
	var sheet := UI.panel(inset)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cols.add_child(sheet)
	# the question and the ways to go
	var ask := _column(UI.S3)
	cols.add_child(ask)
	ask.add_child(UI.card(UI.rich("[b]" + Loc.both(sc["question"]) + "[/b]", UI.T_H3), "indigo"))
	ask.add_child(UI.well(UI.label(Loc.t("cr_hint"), UI.T_CAPTION)))
	var shown: Array = (sc["options"] as Array).duplicate()
	shown.shuffle()
	var first: Button = null
	for k in shown.size():
		var o: Dictionary = shown[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		row.add_child(_letter(LETTERS[k]))
		var b := UI.button(_plain(o["text"]), func(): _result(sc, shown, k), Vector2(0, 88))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		ask.add_child(row)
		UI.enter(row, "rise", 0.04 * (k + 1))
		if first == null:
			first = b
	var back := UI.quiet(UI.button_icon("map", Loc.t("cr_list"), _list, Vector2(260, 56)))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ask.add_child(back)
	_pass_drags(room)
	UI.enter(sheet)
	first.grab_focus()
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = 0


## A finger that starts on a sheet or a text must still scroll the page.
func _pass_drags(n: Node) -> void:
	if (n is PanelContainer or n is RichTextLabel) and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_pass_drags(c)


## The letter of a choice on an old coin.
func _letter(ch: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(48, 48)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
	c.draw.connect(func():
		var mid := Vector2(24, 24)
		c.draw_circle(mid, 23.0, UI.INK, true, -1.0, true)
		c.draw_circle(mid, 20.5, UI.GOLD, true, -1.0, true)
		c.draw_arc(mid, 17.0, 0.0, TAU, 32, Color(UI.INK, 0.45), 1.5, true)
		c.draw_string(font, Vector2(0, 24.0 + (font.get_ascent(24) - font.get_descent(24)) * 0.5), ch, HORIZONTAL_ALIGNMENT_CENTER, 48, 24, UI.INK))
	return c


func _alt_text(o: Dictionary) -> String:
	var lead: String = Loc.both(o["lead"]) if o.has("lead") else Loc.t("cr_alt_lead")
	return "[b]" + lead + "[/b]\n" + Loc.both(o["note"])


func _alt_tag(o: Dictionary) -> String:
	return Loc.t("cr_tag_game") if o.get("hypothetical", true) else Loc.t("cr_tag_hist")


## Everything the records say, on one card. No choice is right or wrong, so every pupil gets the same tick.
func _result(sc: Dictionary, shown: Array, k: int) -> void:
	var mine: Dictionary = shown[k]
	var merit := _award(str(sc["id"]))
	Sfx.play("good")
	_clear()
	_tally()
	var vb := _column(UI.S4)
	# what the pupil chose
	var chosen := _column(UI.S2)
	chosen.add_child(UI.heading(Loc.t("cr_chosen"), UI.T_H3, UI.INDIGO))
	chosen.add_child(UI.rich("[b]%s.[/b]  %s" % [LETTERS[k], Loc.both(mine["text"])], UI.T_BODY))
	vb.add_child(UI.card(chosen, "indigo"))
	if mine["actual"]:
		vb.add_child(_block(Loc.t("cr_tag_hist"), UI.GREEN_DEEP, "[b]" + Loc.t("cr_same") + "[/b]", "jade"))
	else:
		vb.add_child(_block(_alt_tag(mine), UI.GOLD_TEXT, _alt_text(mine), "gold"))
	# what really happened
	var real := _column(UI.S2)
	var pic := _print_of(str(sc["episode"]), 170.0) if get_viewport_rect().size.y >= 600.0 else null
	if pic != null:
		real.add_child(pic)
	for part: Array in [["cr_did", "did", UI.GREEN_DEEP], ["cr_why", "why", UI.INDIGO], ["cr_after", "after", UI.INDIGO]]:
		real.add_child(UI.heading(Loc.t(part[0]), UI.T_H3, part[2]))
		real.add_child(UI.rich(Loc.both(sc[part[1]]), UI.T_BODY))
	vb.add_child(UI.card(real))
	# the other ideas
	var others: Array = []
	for j in shown.size():
		if j != k and not shown[j]["actual"]:
			others.append(j)
	if not others.is_empty():
		vb.add_child(UI.heading(Loc.t("cr_others"), UI.T_H3, UI.RED))
		for j: int in others:
			var o: Dictionary = shown[j]
			vb.add_child(_block(_alt_tag(o), UI.GOLD_TEXT,
				"[b]%s.[/b]  %s\n%s" % [LETTERS[j], Loc.both(o["text"]), _alt_text(o)], "gold"))
	vb.add_child(_block(Loc.t("cr_situation"), UI.INDIGO, Loc.both(sc["situation"])))
	vb.add_child(_sources(sc))
	Shell.finish(_body, {"won": true, "head": "%s  ·  %s" % [Loc.pick(sc["year"]), Loc.pick(sc["title"])],
		"seal": "done", "body": vb,
		"best": Loc.t("cr_merit_again" if merit == MERIT_AGAIN else "cr_merit_first") % merit,
		"buttons": [[Loc.t("cr_list"), _list, ""], [Loc.t("cr_next"), _random, "primary", "Next"]]})


## First time through a scenario pays more; no choice is scored right or wrong.
func _award(id: String) -> int:
	var done := _done()
	var merit := MERIT_AGAIN if done.has(id) else MERIT_FIRST
	done[id] = true
	Save.set_v(SAVE_KEY, done)
	Save.add_merit(merit)
	Save.save()
	return merit


func _sources(sc: Dictionary) -> PanelContainer:
	var vb := _column(UI.S2)
	vb.add_child(UI.label(Loc.t("cr_src") % _ep_title(str(sc["episode"])), UI.T_CAPTION, UI.INDIGO))
	for s: Dictionary in sc.get("sources", []):
		vb.add_child(UI.rich(_quoted(s), UI.T_CAPTION))
		vb.add_child(UI.label("— " + _where(str(s.get("episode", sc["episode"])), str(s.get("where", ""))), UI.T_MICRO, UI.INK_SOFT))
	return UI.well(vb)


## A source sentence in quotation marks, each language closed on its own (bilingual mode adds the second line).
func _quoted(d: Dictionary) -> String:
	var out := "“" + Loc.pick(d) + "”"
	if Loc.bilingual:
		var b := Loc.pick(d, Loc.other())
		if b != "" and b != Loc.pick(d):
			out += "
[i]“" + b + "”[/i]"
	return out


## Human label for a JSON pointer such as /intro/3/text or /codex/4/body.
func _where(ep_id: String, ptr: String) -> String:
	var parts := ptr.trim_prefix("/").split("/")
	if parts.size() >= 2 and parts[0] == "intro":
		return Loc.t("cr_src_intro")
	if parts.size() >= 2 and parts[0] == "outro":
		return Loc.t("cr_src_outro")
	if parts.size() >= 2 and parts[0] == "codex":
		var cards: Array = Data.episode(ep_id).get("codex", [])
		var i := int(parts[1])
		if i >= 0 and i < cards.size():
			return Loc.t("cr_src_card") % Loc.pick(cards[i].get("title", ""))
	return ptr
