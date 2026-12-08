extends Control
## Sổ học tập: a gentle overview of what has been learnt, per episode, and what is worth reviewing.
## Args: back (scene to return to, default "menu").
## Strings: src/data/ui/notebook.json (merged by Loc). Nothing here ranks or compares players.

const SRS := preload("res://src/core/srs.gd")
const WEAK_BELOW := 0.6   # last-answer accuracy under this (with enough answers) = worth reviewing
const MIN_ANSWERED := 2
const SOLID_FROM := 0.8
const SOLID_MIN := 3

var args: Dictionary = {}


## Per episode, in story order: {ep, answered, right, cards, cards_total, stars, done, level}
## level: "new" | "try" | "ok" | "good". Quiz numbers use the latest answer to each history
## question (so a question put right later counts as right); vocabulary questions are left out.
static func progress() -> Array:
	var ep_of := {}
	for q in Data.quiz:
		if not SRS.is_vocab(q):
			ep_of[str(q["id"])] = str(q["episode"])
	var last := {}
	for r in Save.get_v("qlog", []):
		var qid := str(r.get("q", ""))
		if ep_of.has(qid):
			last[qid] = bool(r.get("ok", false))
	var out: Array = []
	for ep in Data.episodes:
		var id := str(ep["id"])
		var answered := 0
		var right := 0
		for qid in last:
			if ep_of[qid] == id:
				answered += 1
				if last[qid]:
					right += 1
		var codex: Array = ep.get("codex", [])
		var cards := codex.filter(func(c): return Save.has_codex(str(c["id"]))).size()
		var done := Save.episode_done(id)
		var level := "new"
		if answered > 0:
			var acc := float(right) / float(answered)
			if answered >= MIN_ANSWERED and acc < WEAK_BELOW:
				level = "try"
			elif answered >= SOLID_MIN and acc >= SOLID_FROM:
				level = "good"
			else:
				level = "ok"
		elif done or cards > 0:
			level = "ok"
		out.append({"ep": ep, "answered": answered, "right": right, "cards": cards,
			"cards_total": codex.size(), "stars": int((Save.get_v("stars", {}) as Dictionary).get(id, 0)),
			"done": done, "level": level})
	return out


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("nb_title"), str(args.get("back", "menu")))
	var rows := progress()
	var weak := rows.filter(func(r): return r["level"] == "try")
	var done_n := rows.filter(func(r): return r["done"]).size()
	var cards_n := (Save.get_v("codex", []) as Array).size()
	var right_n := 0
	for r in rows:
		right_n += int(r["right"])
	# friendly summary
	var line := Loc.t("nb_summary") % [done_n, Data.episodes.size(), cards_n, right_n]
	if done_n == 0 and cards_n == 0 and right_n == 0:
		line = Loc.t("nb_summary_none")
	var sum := UI.label(line, 22, UI.INDIGO)
	var sum_p := UI.panel(sum)
	content.add_child(sum_p)
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 14)
	content.add_child(mid)
	# left: every episode
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	mid.add_child(left)
	left.add_child(UI.label(Loc.t("nb_section_eps"), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	for r in rows:
		list.add_child(_episode_row(r))
	# right: review list and shortcuts
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(400, 0)
	right.add_theme_constant_override("separation", 8)
	mid.add_child(right)
	right.add_child(UI.label(Loc.t("nb_section_review"), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var rp := PanelContainer.new()
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rp)
	var rsc := ScrollContainer.new()
	rsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp.add_child(rsc)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 8)
	rsc.add_child(rv)
	var due := SRS.due_count()
	if not weak.is_empty():
		rv.add_child(UI.label(Loc.t("nb_summary_review") % weak.size(), 19, UI.INK))
	elif done_n + right_n > 0:
		rv.add_child(UI.label(Loc.t("nb_review_none") if due == 0 else Loc.t("nb_summary_good"), 19, UI.GREEN))
	else:
		rv.add_child(UI.label(Loc.t("nb_review_none"), 19, UI.GREEN))
	for r in weak:
		rv.add_child(_review_item(r))
	if due > 0:
		rv.add_child(UI.label(Loc.t("nb_review_due") % due, 19, UI.INDIGO))
	right.add_child(UI.primary(UI.button(Loc.t("nb_review_go"), _go_review, Vector2(0, 58))))
	var cert := UI.button(Loc.t("nb_cert_btn"), func(): Fx.goto("certificate", {"back": "notebook", "back_args": args}), Vector2(0, 54))
	right.add_child(cert)
	right.add_child(UI.button(Loc.t("nb_open_album"), func(): Fx.goto("album", {"back": "notebook"}), Vector2(0, 54)))


## Whole review (episode empty) or only one episode's questions.
func _go_review(episode: String = "") -> void:
	var a := {"back": "notebook"}
	if episode != "":
		a["episode"] = episode
	Fx.goto("review", a)


func _episode_row(r: Dictionary) -> Control:
	var ep: Dictionary = r["ep"]
	var level: String = r["level"]
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dim: bool = level == "new"
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.85) if dim else Color("fbf1da"), Color(UI.INK, 0.35) if dim else UI.INK, 10, 2, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(_mark(level))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var t := UI.label(Loc.pick(ep.get("title", "")), 21, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.clip_text = true
	v.add_child(t)
	var quiz := Loc.t("nb_quiz_none") if r["answered"] == 0 else Loc.t("nb_quiz_val") % [r["right"], r["answered"]]
	var info := "%s: %s   •   %s: %d/%d" % [Loc.t("nb_quiz"), quiz, Loc.t("nb_cards"), r["cards"], r["cards_total"]]
	v.add_child(UI.label(info, 17, Color(UI.INK, 0.85), HORIZONTAL_ALIGNMENT_LEFT, false))
	h.add_child(_bar(r))
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(150, 0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(side)
	var st := UI.stars(int(r["stars"]), 22.0)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(st)
	side.add_child(UI.label("%s: %d/3" % [Loc.t("nb_stars"), r["stars"]], 14, Color(UI.INK, 0.8), HORIZONTAL_ALIGNMENT_CENTER, false))
	var ml := UI.label(Loc.t("nb_mastery_" + level), 16, _level_color(level), HORIZONTAL_ALIGNMENT_RIGHT, false)
	ml.custom_minimum_size = Vector2(150, 0)
	h.add_child(ml)
	return p


func _level_color(level: String) -> Color:
	match level:
		"good": return UI.GREEN
		"try": return UI.RED
		"ok": return UI.INDIGO
	return Color(UI.INK, 0.7)


## Quiz accuracy bar (width = share right). The numbers beside it say the same thing in words.
func _bar(r: Dictionary) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(110, 18)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var rect := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(rect, Color(UI.INK, 0.12))
		if int(r["answered"]) > 0:
			var w := c.size.x * float(r["right"]) / float(r["answered"])
			c.draw_rect(Rect2(0, 0, w, c.size.y), UI.GOLD)
		c.draw_rect(rect, UI.INK, false, 2.0))
	return c


## Shape marks, so the level is never shown by colour alone: hollow circle, triangle, circle, diamond.
func _mark(level: String) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(22, 22)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := _level_color(level)
	m.draw.connect(func():
		match level:
			"good":
				m.draw_colored_polygon(PackedVector2Array([Vector2(11, 0), Vector2(22, 11), Vector2(11, 22), Vector2(0, 11)]), col)
			"try":
				m.draw_colored_polygon(PackedVector2Array([Vector2(11, 1), Vector2(22, 21), Vector2(0, 21)]), col)
			"ok":
				m.draw_circle(Vector2(11, 11), 10, col)
			_:
				m.draw_arc(Vector2(11, 11), 9, 0, TAU, 24, col, 2.5)
	)
	return m


func _review_item(r: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("fbf1da"), UI.INK, 10, 2, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var ep: Dictionary = r["ep"]
	v.add_child(UI.label(Loc.pick(ep.get("title", "")), 20, UI.RED))
	v.add_child(UI.label(Loc.t("nb_review_row") % [r["right"], r["answered"]], 17, UI.INK))
	v.add_child(UI.button(Loc.t("nb_review_go"), _go_review.bind(str(ep["id"])), Vector2(0, 52)))
	return p
