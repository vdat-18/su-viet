extends Control
## "Nhin tranh doan chuyen": a cropped piece of an episode's story illustration (story beat art, no
## captions) and four episode titles. After the answer the whole picture is shown with the episode blurb
## and one codex sentence (verbatim, with its trust label and source). 8 rounds; merit is added once at the
## end, like order_game. Right and wrong are shown with a mark AND words, never colour alone.
## Route "picquiz". Args: back (scene to return to, default "menu"), seed (int, tests), rounds (default 8).
## Header, help and end card come from game_shell.gd.
## Nothing is invented: pictures, titles, blurbs and facts are all existing episode data.

const DYK := preload("res://src/core/didyouknow.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const TIP_CARD := preload("res://src/ui/tip_card.gd")
const ROUNDS := 8
const OPTIONS := 4
const CROP := Vector2(0.62, 0.55)   # share of the picture that is shown before the answer

var args: Dictionary = {}
var rounds: Array = []     # [{ep, art, region (shares of the picture), options:Array of episode dicts, answer:int, fact:Dictionary}]
var idx := 0
var right := 0
var answered := false
var finished := false
var merit_given := 0
var _rng := RandomNumberGenerator.new()
var _missed: Array = []    # episodes guessed wrong, shown again on the end card
var _body: VBoxContainer
var _round_lbl: Label
var _right_lbl: Label
var _pic: TextureRect
var _caption: Label          # title and year of the picture, after the answer
var _ask: HBoxContainer      # the question, then the verdict
var _opts: Array[Button] = []
var _feedback: VBoxContainer
var _next: Button


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("pq_title"), str(args.get("back", "menu")), {"help": Shell.steps([Loc.t("pq_help")])})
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
		r["region"] = Rect2(_rng.randf() * (1.0 - CROP.x), _rng.randf() * (1.0 - CROP.y), CROP.x, CROP.y)
	return out


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


# ---- flow ----------------------------------------------------------------------------------------

func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func start(seed_value: int, n: int = ROUNDS) -> void:
	_clear()
	idx = 0
	right = 0
	finished = false
	merit_given = 0
	_missed.clear()
	rounds = build(seed_value, n)
	if rounds.is_empty():
		Shell.intro(_body, {"steps": [Loc.t("pq_need")]})
		return
	_round_lbl = Shell.stat(_body, "round", "", 96)
	_right_lbl = Shell.stat(_body, "right", "star", 28)
	_show_round()


## The picture keeps the 3:2 shape of the art and leaves room for its title below.
func _pic_size() -> Vector2:
	var vs := get_viewport_rect().size
	var h := clampf(minf(vs.y - 264.0, vs.x * (0.53 if vs.y >= 600.0 else 0.48) / 1.5), 100.0, 456.0)
	return Vector2(roundf(h * 1.5), h)


func _show_round() -> void:
	_clear()
	_opts.clear()
	answered = false
	var r: Dictionary = rounds[idx]
	_round_lbl.text = Loc.t("pq_round") % [idx + 1, rounds.size()]
	_right_lbl.text = str(right)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S5)
	var low := get_viewport_rect().size.y < 600.0  # the whole round scrolls
	if low:
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(row)
		_body.add_child(sc)
	else:
		_body.add_child(row)
	var px := _pic_size()
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", UI.S2)
	row.add_child(left)
	_pic = TextureRect.new()
	_pic.custom_minimum_size = px
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic.clip_contents = true
	var at := AtlasTexture.new()
	at.atlas = Fx.tex(str(r["art"]))  # each picture is read when its round comes
	if at.atlas != null:
		var cut: Rect2 = r["region"]
		at.region = Rect2(cut.position * at.atlas.get_size(), cut.size * at.atlas.get_size())
	_pic.texture = at
	var frame := UI.panel(_pic)
	left.add_child(frame)
	_caption = UI.heading("", UI.T_H3, UI.INDIGO)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.custom_minimum_size.x = px.x
	left.add_child(_caption)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UI.S3)
	row.add_child(col)
	_ask = HBoxContainer.new()
	_ask.add_theme_constant_override("separation", UI.S3)
	col.add_child(_ask)
	_ask_line(Loc.t("pq_help"), UI.INDIGO)
	for i in (r["options"] as Array).size():
		var b := UI.button("%d.  %s" % [i + 1, Loc.pick(r["options"][i]["title"])], choose.bind(i), Vector2(0, 84 if not low else 72))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(b)
		_opts.append(b)
		UI.enter(b, "rise", 0.03 * i)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 150.0 if low else 0.0
	col.add_child(scroll)
	_feedback = VBoxContainer.new()
	_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback.add_theme_constant_override("separation", UI.S2)
	scroll.add_child(_feedback)
	var last := idx + 1 >= rounds.size()
	_next = UI.primary(UI.button(Loc.t("pq_finish") if last else Loc.t("pq_next"), _advance, Vector2(260, 64)))
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.visible = false
	col.add_child(_next)
	UI.enter(frame)
	if is_inside_tree():
		_focus.call_deferred(_opts[0])


## Later in the frame, unless the screen has moved on by then.
func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.focus_mode != Control.FOCUS_NONE:
		b.grab_focus()


func _ask_line(text: String, ink: Color, mark := "") -> void:
	for ch in _ask.get_children():
		_ask.remove_child(ch)
		ch.queue_free()
	if mark != "":
		var m := UI.mark(mark, 32.0)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_ask.add_child(m)
	var l := UI.heading(text, UI.T_H3, ink)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ask.add_child(l)


## Pick option k (button or key 1-4).
func choose(k: int) -> void:
	if answered or finished or idx >= rounds.size() or k < 0 or k >= _opts.size():
		return
	answered = true
	var r: Dictionary = rounds[idx]
	var ep: Dictionary = r["ep"]
	var ans: int = r["answer"]
	var ok := k == ans
	if ok:
		right += 1
		_right_lbl.text = str(right)
		Shell.bump(_right_lbl)
	else:
		_missed.append(ep)
	Sfx.play("good" if ok else "bad")
	# the right title and the one that was picked stay; the others make room for the story
	for j in _opts.size():
		var b := _opts[j]
		var title := Loc.pick((r["options"][j] as Dictionary)["title"])
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.visible = j == ans or j == k
		if j == ans:
			b.text = "✔  " + title
			UI.tone(b, "jade")
		elif j == k:
			b.text = "✘  " + title
			UI.tone(b, "red")
	# reveal the whole picture
	_pic.texture = Fx.tex(str(r["art"]))
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.enter(_pic, "fade")
	var verdict := Loc.t("pq_right") if ok else Loc.t("pq_wrong") % Loc.pick(ep["title"])
	_ask_line(verdict.trim_prefix("✔ ").trim_prefix("✘ "), UI.GREEN if ok else UI.RED, "ok" if ok else "bad")
	_caption.text = "%s (%s)" % [Loc.pick(ep["title"]), Loc.pick(ep["year"])]
	UI.enter(_caption, "rise", 0.06)
	_tell(UI.label(Loc.pick(ep.get("blurb", "")), UI.T_BODY, UI.INK), "", 0.06)
	var f: Dictionary = r["fact"]
	if not f.is_empty():
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", UI.S2)
		var head := HFlowContainer.new()
		head.add_theme_constant_override("h_separation", UI.S3)
		var t := UI.heading(Loc.t("pq_fact_head"), UI.T_H3, UI.RED)
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.add_child(t)
		head.add_child(TIP_CARD.badge(str(f["kind"])))
		vb.add_child(head)
		vb.add_child(UI.label(Loc.pick(f["text"]), UI.T_BODY, UI.INK))
		vb.add_child(UI.label(Loc.t("pq_source") % str(f["source"]), UI.T_CAPTION, UI.INK_SOFT))
		_tell(vb, "gold", 0.12)
	_next.visible = true
	_next.grab_focus()


## One card of the story told after the answer.
func _tell(c: Control, tone: String, delay: float) -> void:
	var room := MarginContainer.new()  # for the card's second plate
	room.add_theme_constant_override("margin_right", UI.S1)
	room.add_theme_constant_override("margin_bottom", UI.S1)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := UI.card(c, tone)
	room.add_child(card)
	_feedback.add_child(room)
	UI.enter(card, "rise", delay)


func _advance() -> void:
	if not answered or finished:
		return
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
	_clear()
	var learn: Array = []
	for ep: Dictionary in _missed:
		learn.append("[b]%s[/b] (%s): %s" % [Loc.pick(ep["title"]), Loc.pick(ep["year"]), Loc.pick(ep.get("blurb", ""))])
	var txt: String = Loc.t("pq_perfect") if right == rounds.size() else Loc.t("pq_done")
	Shell.finish(_body, {"won": right > 0, "head": txt % [right, rounds.size()], "stars": right, "stars_total": rounds.size(),
		"score": merit, "score_fmt": "%d " + Loc.t("hud_merit"), "learn": learn,
		"buttons": [[Loc.t("btn_back"), func(): Fx.goto(str(args.get("back", "menu"))), "quiet"],
			[Loc.t("pq_again"), func(): Fx.goto("picquiz", args), "primary", "Again"]]})


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var kc: int = (ev as InputEventKey).keycode
	if kc >= KEY_1 and kc <= KEY_4:
		choose(kc - KEY_1)
	elif (kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE) and answered and not finished:
		_advance()
