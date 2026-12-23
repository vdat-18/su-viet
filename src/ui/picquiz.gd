extends Control
## "Nhin tranh doan chuyen": a cropped piece of an episode's story illustration (story beat art, no
## captions) and four episode titles. After the answer the whole picture is shown with the episode blurb
## and one codex sentence (verbatim, with its trust label and source). 8 rounds; merit is added once at the
## end, like order_game. Right and wrong are shown with a mark AND words, never colour alone.
## Route "picquiz". Args: back (scene to return to, default "menu"), seed (int, tests), rounds (default 8).
## Nothing is invented: pictures, titles, blurbs and facts are all existing episode data.

const DYK := preload("res://src/core/didyouknow.gd")
const TIP_CARD := preload("res://src/ui/tip_card.gd")
const ROUNDS := 8
const OPTIONS := 4
const CROP := Vector2(0.62, 0.55)   # share of the picture that is shown before the answer

var args: Dictionary = {}
var rounds: Array = []     # [{ep, art, region, options:Array of episode dicts, answer:int, fact:Dictionary}]
var idx := 0
var right := 0
var answered := false
var finished := false
var merit_given := 0
var _rng := RandomNumberGenerator.new()
var _content: VBoxContainer
var _body: VBoxContainer
var _pic: TextureRect
var _opts: Array[Button] = []
var _feedback: VBoxContainer
var _next: Button


func _ready() -> void:
	Sfx.music("story")
	_content = UI.page(self, Loc.t("pq_title"), str(args.get("back", "menu")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_content.add_child(_body)
	start(int(args.get("seed", Time.get_ticks_usec())), int(args.get("rounds", ROUNDS)))


# ---- data --------------------------------------------------------------------------------------

## Beat pictures of an episode that no other episode uses (so a picture points to one story only).
static func pictures(ep: Dictionary, use_count: Dictionary) -> Array:
	var out: Array = []
	for key in ["intro", "outro"]:
		for b in ep.get(key, []):
			var a := str((b as Dictionary).get("art", ""))
			if a != "" and int(use_count.get(a, 0)) == 1 and not out.has(a) and _art_exists(a):
				out.append(a)
	return out


static var _exists: Dictionary = {}   # art name -> bool; a file check only (Fx.tex would decode every picture)


static func _art_exists(a: String) -> bool:
	if not _exists.has(a):
		_exists[a] = ResourceLoader.exists("res://assets/art/%s.webp" % a) or ResourceLoader.exists("res://assets/art/%s.png" % a)
	return bool(_exists[a])


static func _art_use_count() -> Dictionary:
	var uses: Dictionary = {}    # art name -> set of episode ids
	for e in Data.episodes:
		for key in ["intro", "outro"]:
			for b in e.get(key, []):
				var a := str((b as Dictionary).get("art", ""))
				if a != "":
					var s: Dictionary = uses.get(a, {})
					s[str(e["id"])] = true
					uses[a] = s
	var cnt: Dictionary = {}
	for a in uses:
		cnt[a] = (uses[a] as Dictionary).size()
	return cnt


static func _reached(ep: Dictionary) -> bool:
	if Save.episode_done(str(ep["id"])):
		return true
	for c in ep.get("codex", []):
		if Save.has_codex(str(c["id"])):
			return true
	return false


## One codex sentence of the episode: unlocked and "true" cards first.
func fact_for(ep: Dictionary) -> Dictionary:
	var best: Array = []
	var best_score := -1
	for c in ep.get("codex", []):
		var s := DYK.sentences(Loc.pick(c.get("body", ""), "vi"))
		var en := DYK.sentences(Loc.pick(c.get("body", ""), "en"))
		if s.is_empty() or en.is_empty() or str(c.get("source", "")) == "":
			continue
		var score := (2 if Save.has_codex(str(c["id"])) else 0) + (1 if str(c.get("kind", "true")) == "true" else 0)
		var t := {"text": {"vi": s[0], "en": en[0]}, "source": str(c["source"]), "kind": str(c.get("kind", "true")), "card": str(c["id"])}
		if score > best_score:
			best_score = score
			best = [t]
		elif score == best_score:
			best.append(t)
	if best.is_empty():
		return {}
	return best[_rng.randi() % best.size()]


## Build the rounds. Questions come from reached episodes; distractors too, topped up from all episodes.
func build(seed_value: int, n: int) -> Array:
	_rng.seed = seed_value
	var use := _art_use_count()
	var reached: Array = []
	for e in Data.episodes:
		if _reached(e) and not pictures(e, use).is_empty():
			reached.append(e)
	var all_eps: Array = Data.episodes
	if reached.is_empty():
		return []
	var order: Array = reached.duplicate()
	_shuffle(order)
	var out: Array = []
	var used_art: Dictionary = {}
	var guard := 0
	while out.size() < n and guard < n * 6:
		for ep in order:
			if out.size() >= n:
				break
			var pics: Array = (pictures(ep, use) as Array).filter(func(a): return not used_art.has(a))
			if pics.is_empty():
				continue
			var art: String = pics[_rng.randi() % pics.size()]
			used_art[art] = true
			out.append({"ep": ep, "art": art})
		guard += 1

	# options
	for r in out:
		var ep: Dictionary = r["ep"]
		var opts: Array = [ep]
		var seen: Dictionary = {Loc.pick(ep["title"], "vi"): true}
		var pools: Array = [reached, all_eps]
		for pool in pools:
			var cand: Array = (pool as Array).filter(func(e): return str(e["id"]) != str(ep["id"]))
			_shuffle(cand)
			for e in cand:
				if opts.size() >= OPTIONS:
					break
				var tv := Loc.pick(e["title"], "vi")
				if seen.has(tv):
					continue
				seen[tv] = true
				opts.append(e)
		_shuffle(opts)
		r["options"] = opts
		r["answer"] = opts.find(ep)
		r["fact"] = fact_for(ep)
		var size := Vector2(1280, 853)
		var t: Texture2D = Fx.tex(str(r["art"]))
		if t:
			size = t.get_size()
		var cw := size.x * CROP.x
		var ch := size.y * CROP.y
		r["region"] = Rect2(_rng.randf() * (size.x - cw), _rng.randf() * (size.y - ch), cw, ch)
	return out


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


# ---- flow ----------------------------------------------------------------------------------------

func start(seed_value: int, n: int = ROUNDS) -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	idx = 0
	right = 0
	finished = false
	merit_given = 0
	rounds = build(seed_value, n)
	if rounds.is_empty():
		_body.add_child(UI.label(Loc.t("pq_need"), 24, UI.INDIGO))
		return
	_show_round()


func _show_round() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_opts.clear()
	answered = false
	var r: Dictionary = rounds[idx]
	_body.add_child(UI.label("%s   -   %s" % [Loc.t("pq_round") % [idx + 1, rounds.size()], Loc.t("pq_help")], 22, UI.INDIGO))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	_body.add_child(top)
	var frame := UI.panel()
	frame.custom_minimum_size = Vector2(540, 250)
	top.add_child(frame)
	_pic = TextureRect.new()
	_pic.custom_minimum_size = Vector2(520, 230)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic.clip_contents = true
	var at := AtlasTexture.new()
	at.atlas = Fx.tex(str(r["art"]))
	at.region = r["region"]
	_pic.texture = at
	frame.add_child(_pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	top.add_child(col)
	var i := 0
	for e in r["options"]:
		var k := i
		var b := UI.button("%d.  %s" % [i + 1, Loc.pick(e["title"])], func(): choose(k), Vector2(0, 58))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(b)
		_opts.append(b)
		i += 1
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	_feedback = VBoxContainer.new()
	_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback.add_theme_constant_override("separation", 8)
	scroll.add_child(_feedback)
	_next = null


## Pick option k (button or key 1-4).
func choose(k: int) -> void:
	if answered or finished or idx >= rounds.size() or k < 0 or k >= _opts.size():
		return
	answered = true
	var r: Dictionary = rounds[idx]
	var ans: int = r["answer"]
	var ok := k == ans
	if ok:
		right += 1
	Sfx.play("good" if ok else "bad")
	for j in _opts.size():
		var b := _opts[j]
		var title := Loc.pick((r["options"][j] as Dictionary)["title"])
		b.disabled = true
		if j == ans:
			b.text = "✔  " + title
			b.add_theme_color_override("font_disabled_color", UI.GREEN)
		elif j == k:
			b.text = "✘  " + title
			b.add_theme_color_override("font_disabled_color", UI.RED)
		else:
			b.text = "    " + title
	# reveal the whole picture
	_pic.texture = Fx.tex(str(r["art"]))
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ep: Dictionary = r["ep"]
	var verdict := Loc.t("pq_right") if ok else Loc.t("pq_wrong") % Loc.pick(ep["title"])
	var vcol := "#3f6b3a" if ok else "#b8321f"
	_feedback.add_child(UI.rich("[color=%s][b]%s[/b][/color]" % [vcol, verdict], 24))
	_feedback.add_child(UI.rich("[b]%s[/b] (%s): %s" % [Loc.pick(ep["title"]), Loc.pick(ep["year"]), Loc.pick(ep.get("blurb", ""))], 20))
	var f: Dictionary = r["fact"]
	if not f.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UI.label(Loc.t("pq_fact_head"), 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
		row.add_child(TIP_CARD.badge(str(f["kind"])))
		_feedback.add_child(row)
		_feedback.add_child(UI.label(Loc.pick(f["text"]), 20, UI.INK))
		_feedback.add_child(UI.label(Loc.t("pq_source") % str(f["source"]), 16, UI.INDIGO))
	var last := idx + 1 >= rounds.size()
	_next = UI.button(Loc.t("pq_finish") if last else Loc.t("pq_next"), _advance, Vector2(240, 58))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_child(_next)
	_content.add_child(hb)
	hb.name = "NextRow"


func _advance() -> void:
	if not answered or finished:
		return
	var row := _content.get_node_or_null("NextRow")
	if row:
		_content.remove_child(row)
		row.queue_free()
	idx += 1
	if idx >= rounds.size():
		_finish()
	else:
		_show_round()


func _finish() -> void:
	finished = true
	var merit := maxi(1, roundi(right * 6.0 / maxf(1.0, rounds.size())))
	if merit_given == 0:
		merit_given = merit
		Save.add_merit(merit)
		Save.save()
	Sfx.play("win")
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	var txt: String = Loc.t("pq_perfect") if right == rounds.size() else Loc.t("pq_done")
	_body.add_child(UI.label("%s   +%d %s" % [txt % [right, rounds.size()], merit, Loc.t("hud_merit")], 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	hb.add_child(UI.button(Loc.t("pq_again"), func(): Fx.goto("picquiz", args), Vector2(220, 58)))
	hb.add_child(UI.button(Loc.t("btn_back"), func(): Fx.goto(str(args.get("back", "menu"))), Vector2(220, 58)))
	_body.add_child(hb)


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var kc: int = (ev as InputEventKey).keycode
	if kc >= KEY_1 and kc <= KEY_4:
		choose(kc - KEY_1)
	elif (kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE) and answered and not finished:
		_advance()
