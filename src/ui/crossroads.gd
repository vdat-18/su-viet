extends Control
## "Ngã rẽ lịch sử" (History crossroads): a non-combat decision mode.
## The pupil reads a situation, picks one of 2-3 choices, then learns what the historical figure
## actually did, why and what followed (all from episode JSON, cited verbatim), plus a gentle note
## on the choice they made when it differs. Invented alternatives are labelled "game design, not history".
## Data: src/data/crossroads.json (scenarios with "uncertain": true are skipped in play).
## Strings: src/data/ui/crossroads.json (merged by Loc).
## Args: back (scene), scenario (id, optional; empty shows the list).

const DATA := "res://src/data/crossroads.json"
const SAVE_KEY := "crossroads_done"
const MERIT_FIRST := 4
const MERIT_AGAIN := 1
const LETTERS := "ABC"

var args: Dictionary = {}
var _all: Array = []
var _content: VBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _last_id := ""


func _ready() -> void:
	Sfx.music("story")
	_all = _load()
	_content = UI.page(self, Loc.t("cr_title"), str(args.get("back", "menu")))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_scroll.add_child(_body)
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


func _to_top() -> void:
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0


## Plain (non-BBCode) text for buttons; adds the other language on a second line in bilingual mode.
func _plain(d: Variant) -> String:
	var a := Loc.pick(d)
	if Loc.bilingual and d is Dictionary:
		var b := Loc.pick(d, Loc.other())
		if b != "" and b != a:
			return a + "\n" + b
	return a


## A paper plate with a tag line (symbol + words, never colour alone) and body text.
func _block(tag: String, tag_color: Color, body_bbcode: String, size: int = 21) -> PanelContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	if tag != "":
		vb.add_child(UI.label(tag, 18, tag_color))
	vb.add_child(UI.rich(body_bbcode, size))
	var p := UI.panel(vb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


func _top_bar() -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.add_child(UI.button(Loc.t("cr_list"), func(): _list(), Vector2(260, 52)))
	_body.add_child(hb)


func _header(sc: Dictionary) -> void:
	_body.add_child(UI.label("%s  ·  %s" % [Loc.pick(sc["year"]), Loc.pick(sc["title"])], 30, UI.RED))
	_body.add_child(UI.label(Loc.t("cr_from") % _ep_title(str(sc["episode"])), 18, UI.INDIGO))


# ---------------------------------------------------------------- list

func _list() -> void:
	_clear()
	_body.add_child(_block("", UI.INK, Loc.t("cr_help"), 21))
	if _all.is_empty():
		_body.add_child(UI.label(Loc.t("cr_empty"), 24, UI.INDIGO))
		return
	var rb := UI.primary(UI.button(Loc.t("cr_random"), func():
		var s := _pick_random()
		if not s.is_empty():
			_choose(s), Vector2(420, 64)))
	rb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(rb)
	var done := _done()
	for s: Dictionary in _ordered():
		var status := Loc.t("cr_st_learned" if _reached(str(s["episode"])) else "cr_st_new")
		if done.has(str(s["id"])):
			status += "   " + Loc.t("cr_st_done")
		var b := UI.button("%s  ·  %s\n%s" % [Loc.pick(s["year"]), _plain(s["title"]), status], func(): _choose(s), Vector2(0, 92))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(b)
	_to_top()


# ---------------------------------------------------------------- play

func _choose(sc: Dictionary) -> void:
	_clear()
	_last_id = str(sc["id"])
	_top_bar()
	_header(sc)
	_body.add_child(_block(Loc.t("cr_situation"), UI.INDIGO, Loc.both(sc["situation"])))
	_body.add_child(UI.panel(UI.rich("[b]" + Loc.both(sc["question"]) + "[/b]", 24)))
	_body.add_child(_block("", UI.INK, Loc.t("cr_hint"), 18))
	var shown: Array = (sc["options"] as Array).duplicate()
	shown.shuffle()
	for k in shown.size():
		var o: Dictionary = shown[k]
		var b := UI.button("%s.  %s" % [LETTERS[k], _plain(o["text"])], func(): _result(sc, shown, k), Vector2(0, 96))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(b)
	_to_top()


func _alt_text(o: Dictionary) -> String:
	var lead: String = Loc.both(o["lead"]) if o.has("lead") else Loc.t("cr_alt_lead")
	return "[b]" + lead + "[/b]\n" + Loc.both(o["note"])


func _alt_tag(o: Dictionary) -> String:
	return Loc.t("cr_tag_game") if o.get("hypothetical", true) else Loc.t("cr_tag_hist")


func _result(sc: Dictionary, shown: Array, k: int) -> void:
	var mine: Dictionary = shown[k]
	var merit := _award(str(sc["id"]))
	Sfx.play("good")
	_clear()
	_top_bar()
	_header(sc)
	_body.add_child(_block(Loc.t("cr_situation"), UI.INDIGO, Loc.both(sc["situation"])))
	# what the pupil chose
	var chosen_txt := "[b]%s.[/b]  %s" % [LETTERS[k], Loc.both(mine["text"])]
	_body.add_child(_block(Loc.t("cr_chosen"), UI.INK, chosen_txt))
	if mine["actual"]:
		_body.add_child(_block(Loc.t("cr_tag_hist"), UI.GREEN, "[b]" + Loc.t("cr_same") + "[/b]"))
	else:
		_body.add_child(_block(_alt_tag(mine), UI.GOLD.darkened(0.45), _alt_text(mine)))
	# what really happened
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("cr_did"), 20, UI.GREEN))
	vb.add_child(UI.rich(Loc.both(sc["did"]), 21))
	vb.add_child(UI.label(Loc.t("cr_why"), 18, UI.INDIGO))
	vb.add_child(UI.rich(Loc.both(sc["why"]), 21))
	vb.add_child(UI.label(Loc.t("cr_after"), 18, UI.INDIGO))
	vb.add_child(UI.rich(Loc.both(sc["after"]), 21))
	_body.add_child(UI.panel(vb))
	# the other ideas
	var others: Array = []
	for j in shown.size():
		if j != k and not shown[j]["actual"]:
			others.append(j)
	if not others.is_empty():
		_body.add_child(_block("", UI.INDIGO, "[b]" + Loc.t("cr_others") + "[/b]", 22))
		for j: int in others:
			var o: Dictionary = shown[j]
			_body.add_child(_block(_alt_tag(o), UI.GOLD.darkened(0.45),
				"[b]%s.[/b]  %s\n%s" % [LETTERS[j], Loc.both(o["text"]), _alt_text(o)]))
	_sources(sc)
	# reward + navigation
	_body.add_child(UI.label(Loc.t("cr_merit_again" if merit == MERIT_AGAIN else "cr_merit_first") % merit, 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	hb.add_child(UI.primary(UI.button(Loc.t("cr_next"), func():
		var s := _pick_random()
		if not s.is_empty():
			_choose(s), Vector2(300, 60))))
	hb.add_child(UI.button(Loc.t("cr_list"), func(): _list(), Vector2(300, 60)))
	_body.add_child(hb)
	_to_top()


## First time through a scenario pays more; no choice is scored right or wrong.
func _award(id: String) -> int:
	var done := _done()
	var merit := MERIT_AGAIN if done.has(id) else MERIT_FIRST
	done[id] = true
	Save.set_v(SAVE_KEY, done)
	Save.add_merit(merit)
	Save.save()
	return merit


func _sources(sc: Dictionary) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("cr_src") % _ep_title(str(sc["episode"])), 18, UI.INDIGO))
	for s: Dictionary in sc.get("sources", []):
		vb.add_child(UI.rich(_quoted(s), 19))
		vb.add_child(UI.label("— " + _where(str(s.get("episode", sc["episode"])), str(s.get("where", ""))), 15, Color(UI.INK, 0.75)))
	_body.add_child(UI.panel(vb))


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
