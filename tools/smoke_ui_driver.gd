extends SceneTree
## Throwaway UI driver for tools/smoke_ui.sh. Opens every route in src/main.gd SCENES and audits it.
## Run: godot [--headless] -s tools/smoke_ui_driver.gd -- --cfg=vi --out=DIR [--routes=a,b] [--shots=1]
## Size: --size=WxH, else the engine's --resolution, else the name of the --out folder. The root window is really set
## to it (headless keeps a 64x64 window whatever --resolution says). Under 500 px high, text starts at the phone default.
## cfg: vi | en | bi | big | lowfx  (language / bilingual / big_text / low_fx).
## A case can name a setup method: it brings the opened route to the wanted state (a wave under way, a panel over the
## battle) and returns the node to audit. Names: run_play, run_tide, panel_cards, panel_risk, panel_quiz, panel_quiz_done,
## story_ribbon, story_badge, story_card_badge, story_long, blitz_play, blitz_end, match_three_play, match_three_end,
## spotdiff_won. A story case has a fifth item, the beat to show.
## Output lines (stdout, parsed by smoke_ui.sh):  UIW|<kind>|<route>|<detail>
##   kinds: OFFSCREEN CLIPPED RAWKEY BBCODE SMALLTARGET NOFOCUS UNREACHABLE NOKEYS MOUSEONLY BACK VIETTEXT OPENED
## Nothing in src/ is edited: raw keys are found by scanning visible text, not by hooking _loc.

const SMALL_TARGET := 56.0
const LAND_EP := "ep02_aduongvuong"
const TIDE_EP := "ep11_bachdang938"
const KEY_RE := "^[a-z][a-z0-9]*(_[a-z0-9]+)+$"

var cfg := "vi"
var out_dir := "res://tools/.cache/smoke_ui"
var want := Vector2i.ZERO  # requested window size
var only: PackedStringArray = []
var shots := true
var verbose := false
var walk := false
var back_test := true
var main: Node
var _save: Node
var _loc: Node
var _data: Node
var _key_re := RegEx.new()
var _viet_re := RegEx.new()


func _initialize() -> void:
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cfg="): cfg = a.substr(6)
		elif a.begins_with("--out="): out_dir = a.substr(6)
		elif a.begins_with("--size="): want = _parse_size(a.substr(7))
		elif a.begins_with("--routes="): only = a.substr(9).split(",")
		elif a == "--noshots": shots = false
		elif a == "--noback": back_test = false
		elif a == "--verbose": verbose = true
		elif a == "--walk": walk = true
	if shots and DisplayServer.get_name() == "headless":
		shots = false  # nothing is drawn: asking for the image only logs engine errors
		print("UIW|INFO|-|headless: layout audit only, no screenshots")
	if want == Vector2i.ZERO:
		var eng := OS.get_cmdline_args()
		var i := eng.find("--resolution")
		if i >= 0 and i + 1 < eng.size():
			want = _parse_size(eng[i + 1])
	if want == Vector2i.ZERO:
		want = _parse_size(out_dir.get_file())
	_key_re.compile(KEY_RE)
	_viet_re.compile("[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]")
	_run.call_deferred()


func _parse_size(s: String) -> Vector2i:
	var p := s.split("x")
	if p.size() != 2 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return Vector2i.ZERO
	return Vector2i(int(p[0]), int(p[1]))


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _phone() -> bool:
	return want.y > 0 and want.y < 500


func _apply_cfg() -> void:
	_save.set_v("big_text", cfg == "big")
	# what a new phone player gets (Platform.defaults_for); "big" stays at 100, where big_text counts
	_save.set_v("text_scale", 115 if _phone() and cfg != "big" else 100)
	_save.set_v("low_fx", cfg == "lowfx")
	_save.set_v("lang", "en" if cfg == "en" else "vi")
	_save.set_v("bilingual", cfg == "bi" or cfg == "big" or cfg == "lowfx")
	_loc.lang = "en" if cfg == "en" else "vi"
	_loc.bilingual = cfg == "bi" or cfg == "big" or cfg == "lowfx"
	_save.set_v("touch", _phone())  # a phone battle has its thumb buttons
	_save.set_v("hub_open", "")  # an explore case that opens a shelf must not change the next one
	# keep the scratch save from changing between runs: music / voice off (headless-safe too)
	_save.set_v("music", 0.0)
	_save.set_v("sfx", 0.0)
	_save.set_v("voice", false)


## [route, args, tag, setup method (optional)]; a tag starting with "=" is the whole name
func _cases() -> Array:
	var eps: Array = _data.episodes
	var ep1: String = str(eps[0]["id"]) if eps.size() > 0 else "ep01_hongbang"
	var ep2: String = str(eps[1]["id"]) if eps.size() > 1 else ep1
	var b := {"back": "settings"}
	var long := _longest_beat()
	var c: Array = [
		["menu", {}, ""],
		["timeline", {}, ""],
		["journey", {}, ""],
		["story", {"episode": ep1, "beats": "intro", "then": "run"}, "intro"],
		["story", {"beats": "prologue", "then": "timeline"}, "prologue"],
		["story", {"episode": LAND_EP, "beats": "intro", "then": "run"}, "ribbon", "_set_beat", 0],
		["story", {"episode": "ep04_haibatrung", "beats": "outro", "then": "timeline"}, "badge", "_set_beat", -1],  # labelled by the beat
		["story", {"episode": "ep04_haibatrung", "beats": "outro", "then": "timeline"}, "card_badge", "_set_beat", 0],  # by its card
		["story", {"episode": long[0], "beats": long[1], "then": "run"}, "long", "_set_beat", long[2]],
		["run", {"episode": ep1}, "brief"],
		["run", {"episode": ep2, "short": true, "back": "settings"}, "short"],
		["run", _battle(LAND_EP), "play", "_set_play"],
		["run", _battle(TIDE_EP), "tide", "_set_play"],
		["run", _battle(LAND_EP), "=panel_cards", "_set_cards"],
		["run", _battle(LAND_EP), "=panel_risk", "_set_risk"],
		["run", _battle(LAND_EP), "=panel_quiz", "_set_quiz"],
		["run", _battle(LAND_EP), "=panel_quiz_done", "_set_quiz_done"],
		["first_run", {"step": 1}, "s1"],
		["first_run", {"step": 2}, "s2"],
		["first_run", {"step": 3}, "s3"],
		["results", {"episode": ep1, "win": true, "stars": 2, "kills": 12, "quiz_right": 3, "quiz_total": 4, "merit": 20, "time": 95}, "win"],
		["results", {"episode": ep1, "win": false}, "lose"],
		["codex", b.duplicate(), ""],
		["tutor", b.duplicate(), ""],
		["settings", {"back": "menu"}, ""],
		["settings", {"back": "menu", "tab": "text"}, "text"],
		["settings", {"back": "menu", "tab": "sound"}, "sound"],
		["settings", {"back": "menu", "tab": "play"}, "play"],
		["settings", {"back": "menu", "tab": "see"}, "see"],
		["settings", {"back": "menu", "tab": "save"}, "save"],
		["settings", {"back": "menu", "tab": "adult"}, "adult"],
		["access_panel", b.duplicate(), ""],
		["keymap", b.duplicate(), ""],
		["teacher", {}, "pin"],
		["teacher", {"ok": true}, "ok"],
		["shop", {}, ""],
		["vocab", b.duplicate(), ""],
		["review", b.duplicate(), ""],
		["order", b.duplicate(), ""],
		["classroom", {"mode": "join"}, "join"],
		["classroom", {"mode": "class"}, "class"],
		["classroom", {"mode": "mine"}, "mine"],
		["explore", b.duplicate(), ""],
		["explore", {"back": "settings", "open": "puzzle"}, "open"],
		["explore", {"back": "settings", "find": "tr"}, "find"],
		["daily", b.duplicate(), ""],
		["album", b.duplicate(), ""],
		["album", {"back": "settings", "tab": "badges"}, "badges"],
		["mastery", b.duplicate(), ""],
		["mastery", {"back": "settings", "tab": "weapons"}, "weapons"],
		["vo_duong", b.duplicate(), ""],
		["vnmap", b.duplicate(), ""],
		["minigames", b.duplicate(), ""],
		["minigames", {"back": "settings", "game": "who"}, "who"],
		["minigames", {"back": "settings", "game": "place"}, "place"],
		["minigames", {"back": "settings", "game": "tf"}, "tf"],
		["people", b.duplicate(), ""],
		["endless", b.duplicate(), ""],
		["parent", {}, "pin"],
		["parent", {"ok": true}, "ok"],
		["notebook", b.duplicate(), ""],
		["certificate", b.duplicate(), ""],
		["transfer", b.duplicate(), ""],
		["minigames2", b.duplicate(), ""],
		["minigames2", {"back": "settings", "game": "cause"}, "cause"],
		["minigames2", {"back": "settings", "game": "era"}, "era"],
		["blitz", b.duplicate(), "auto"],
		["blitz", b.duplicate(), "play", "_set_blitz_play"],
		["blitz", b.duplicate(), "end", "_set_blitz_end"],
		["match_three", b.duplicate(), "auto"],
		["match_three", {"back": "settings", "level": 5, "fast": true}, "play"],
		["match_three", {"back": "settings", "level": 5, "fast": true}, "end", "_set_match_end"],
		["spotdiff", b.duplicate(), "auto"],
		["spotdiff", {"back": "settings", "seed": 3}, "won", "_set_spot_won"],
	]
	# every SCENES route must be covered (catches routes added later)
	var have := {}
	for x in c:
		have[x[0]] = true
	for k in main.SCENES:
		if not have.has(k):
			c.append([k, b.duplicate(), "auto"])
	return c


## [episode, "intro" or "outro", beat] with the most text in the two languages together.
func _longest_beat() -> Array:
	var best := ["", "intro", 0]
	var most := 0
	for ep: Dictionary in _data.episodes:
		for part: String in ["intro", "outro"]:
			var beats: Array = ep.get(part, [])
			for i in beats.size():
				var words: Dictionary = beats[i].get("text", {})
				var n := str(words.get("vi", "")).length() + str(words.get("en", "")).length()
				if n > most:
					most = n
					best = [str(ep["id"]), part, i]
	return best


## One beat with the scroll open and every letter written.
func _set_beat(beat: int) -> Node:
	var s: Node = main.current
	s._show(posmod(beat, s._beats.size()))
	await create_timer(1.0).timeout  # the unroll
	s._snap_sheet()
	if s._text.visible_characters < s._full_chars:
		s._finish_line()
	await create_timer(0.3).timeout
	return s


## A question on the table, the clock standing still so the shot is the same each time.
func _set_blitz_play() -> Node:
	var g: Node = main.current
	g._start()
	g._paused = true
	await create_timer(0.5).timeout
	return g


func _set_blitz_end() -> Node:
	var g: Node = main.current
	g._start()
	for right: bool in [true, true, false]:
		var at: int = (g._opts as Array).find(int(g._cur["answer"]))
		g._answer(at if right else 1 - at)
	g._end()
	await create_timer(1.4).timeout  # stars, score and seal
	return g


func _set_match_end() -> Node:
	var g: Node = main.current
	g.s["won"] = true
	g.s["finished"] = true
	g._finish()
	await create_timer(1.4).timeout
	return g


func _set_spot_won() -> Node:
	var g: Node = main.current
	for i in g._spots.size():
		g.tap(g._centre(i))
	await create_timer(1.0).timeout
	return g


func _battle(episode: String) -> Dictionary:
	return {"episode": episode, "no_brief": true, "helper_asked": true, "difficulty": "normal", "back": "settings"}


## A wave under way: enemies on the field, every text filled, the special ready, low health, a side goal.
func _set_play() -> Node:
	var r: Node = main.current
	r._begin_cycle()
	r.tut = -1
	if r.tide_mode:
		r.phase_t = r.phase_dur  # straight to the rising tide, when the enemy comes
	for i in 20:  # the hero only stands there: he must live through it
		await create_timer(0.25).timeout
		r.player.hp = r.player.max_hp
	r.meter = 100.0
	r.player.hp = r.player.max_hp * 0.25
	r.run_merit = 24
	r._hud_text_ms = -1000
	r._update_hud()
	await create_timer(0.5).timeout  # stamps and the lost part of the health bar settle
	if r.state != "play" or r.hud_phase.text == "" or r.hud_info.size.y < 20.0:
		print("UIW|OPENED|run|battle did not start: state=%s" % r.state)
	return r


## A battle standing still, with `panel` on top as run.gd shows it.
func _mount(panel: Control) -> Control:
	var r: Node = main.current
	r.state = "choice"
	r.tut = -1
	r._update_cycle_label()
	r._refresh_phase_label()
	r._update_hud()
	panel.z_index = r.MODAL_Z
	r.ui.add_child(panel)
	r.modal = panel
	await create_timer(1.0).timeout  # entrance and the 0.5 s input guard
	return panel


## One common, one rare and one duo card.
func _cards_panel() -> Control:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/boons.json"))["boons"]
	var p: Control = load("res://src/ui/upgrade_panel.gd").new()
	p.choices = ["lua_dash", "song_ring", "duo_lua_trong"].map(func(id): return all.filter(func(x): return x["id"] == id)[0])
	p.owned_tags = {"lua": true, "trong": true}
	p.rerolls = 1
	p.reroll_cb = func(): return []
	p.touchy = _phone()
	p.bold_merit = 12
	main.current.hud_tb.visible = false
	main.current.hud_hint_plate.visible = false
	return p


func _set_cards() -> Node:
	return await _mount(_cards_panel())


func _set_risk() -> Node:
	var p := _cards_panel()
	p.ask_risk = true
	await _mount(p)
	p._take(p.choices[0])
	await create_timer(1.2).timeout  # the chosen card leaves first
	return p


func _set_quiz() -> Node:
	var p: Control = load("res://src/ui/quiz_panel.gd").new()
	p.question = _data.questions_for(LAND_EP)[0]
	p.title_key = "quiz_su_title"
	return await _mount(p)


func _set_quiz_done() -> Node:
	var p: Control = await _set_quiz()
	p._pick((int(p.question["answer"]) + 1) % (p.question["choices"] as Array).size())  # wrong: the explanation shows
	await create_timer(1.0).timeout
	return p


func _run() -> void:
	_apply_cfg()
	if want != Vector2i.ZERO and root.size != want:
		root.size = want  # before main: _ready() code reads the window size
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await _wait(5)
	var vp := root.get_viewport()
	print("UIW|INFO|-|cfg=%s requested=%s window=%s content=%s" % [cfg, str(want), str(root.size), str(root.get_visible_rect().size)])
	if want != Vector2i.ZERO and root.size != want:
		print("UIW|OFFSCREEN|-|window is %s, not the requested %s: this run does not show that size" % [str(root.size), str(want)])
	DirAccess.make_dir_recursive_absolute(out_dir)
	for cs in _cases():
		var route: String = cs[0]
		var tag: String = cs[2]
		var name := route if tag == "" else (tag.substr(1) if tag.begins_with("=") else route + "_" + tag)
		if not only.is_empty() and not (only.has(route) or only.has(name)):
			continue
		_apply_cfg()
		for t in main.toast_box.get_children():
			t.free()  # a battle's last toast must not cover the next screen
		main._swap(route, (cs[1] as Dictionary).duplicate(true))
		await _wait(30)
		if not is_instance_valid(main.current):
			print("UIW|OPENED|%s|current node missing" % name)
			continue
		print("UIW|OPENED|%s|%s" % [name, main.current.get_script().resource_path])
		var scr: Node = main.current
		if cs.size() > 3:
			scr = await callv(cs[3], cs.slice(4))
			await _wait(4)
		_audit(name, scr)
		if shots:
			var img: Image = vp.get_texture().get_image()
			if img:
				img.save_png("%s/%s_%s.png" % [out_dir, cfg, name])
		if shots:
			# second shot with every ScrollContainer scrolled to its end (what is below the fold)
			var scs: Array = []
			_collect_scroll(main.current, scs)
			var any := false
			for sc: ScrollContainer in scs:
				if sc.is_visible_in_tree() and sc.get_v_scroll_bar().max_value > sc.get_v_scroll_bar().page + 4:
					sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
					any = true
			if any:
				await _wait(4)
				var img2: Image = vp.get_texture().get_image()
				if img2:
					img2.save_png("%s/%s_%s__scrolled.png" % [out_dir, cfg, name])
		if walk:
			await _walk(name)
		if back_test:
			await _back_test(name, cs)
	quit(0)


# ----------------------------------------------------------------------------------------------

func _collect_scroll(n: Node, acc: Array) -> void:
	for c in n.get_children():
		if c is ScrollContainer:
			acc.append(c)
		_collect_scroll(c, acc)


func _all(n: Node, acc: Array) -> void:
	for c in n.get_children():
		acc.append(c)
		_all(c, acc)


func _text_of(c: Control) -> String:
	if c is Label: return (c as Label).text
	if c is BaseButton and c is Button: return (c as Button).text
	if c is RichTextLabel: return (c as RichTextLabel).get_parsed_text()
	if c is LineEdit: return (c as LineEdit).placeholder_text
	return ""


func _clip_ancestor(c: Control, stop: Node) -> Control:
	var p := c.get_parent()
	while p and p != stop:
		if p is Control and ((p as Control).clip_contents or p is ScrollContainer):
			return p
		p = p.get_parent()
	return null


func _audit(name: String, scr: Node) -> void:
	var nodes: Array = []
	_all(scr, nodes)
	var vsize := root.get_visible_rect().size  # the canvas really laid out; content_scale_size is only its base
	var focusables: Array = []
	var seen_off := 0
	var seen_clip := 0
	for n in nodes:
		if not (n is Control):
			continue
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		var rect := c.get_global_rect()
		var txt := _text_of(c)
		# --- raw keys / bbcode / format leftovers
		if txt != "":
			for line in txt.split("\n"):
				var l := line.strip_edges()
				if l.length() > 3 and _key_re.search(l):
					print("UIW|RAWKEY|%s|%s  (%s)" % [name, l, c.name])
			if c is Label and ("[i]" in txt or "[/" in txt or "[b]" in txt or "[color" in txt):
				print("UIW|BBCODE|%s|Label shows literal tags: %s" % [name, txt.substr(0, 60).replace("\n", " / ")])
			if "%s" in txt or "%d" in txt or "<null>" in txt or txt == "null":
				print("UIW|RAWKEY|%s|format leftover: %s" % [name, txt.substr(0, 60).replace("\n", " / ")])
			if cfg == "en" and not _loc.bilingual and _viet_re.search(txt.to_lower()) and (c is Label or c is Button):
				print("UIW|VIETTEXT|%s|%s" % [name, txt.substr(0, 70).replace("\n", " / ")])
		# --- off-screen (unless inside a scroll area)
		var in_scroll := false
		var p := c.get_parent()
		while p and p != scr.get_parent():
			if p is ScrollContainer:
				in_scroll = true
				break
			p = p.get_parent()
		if not in_scroll and (c is Label or c is BaseButton or c is RichTextLabel or c is LineEdit):
			if rect.size.x > 0 and (rect.position.x < -2 or rect.position.y < -2 or rect.end.x > vsize.x + 2 or rect.end.y > vsize.y + 2):
				if seen_off < 6:
					print("UIW|OFFSCREEN|%s|%s '%s' rect=%s" % [name, c.name, txt.substr(0, 40).replace("\n", " / "), str(rect)])
				seen_off += 1
		# --- text clipped: label with fixed height smaller than its text, or button text wider than the button
		if c is Label:
			var lb := c as Label
			if lb.clip_text or lb.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
				if lb.get_minimum_size().x > rect.size.x + 1 and lb.autowrap_mode == TextServer.AUTOWRAP_OFF:
					pass
			if lb.autowrap_mode != TextServer.AUTOWRAP_OFF and rect.size.x < 70 and txt.length() > 6 and lb.get_line_count() >= 3:
				print("UIW|CLIPPED|%s|COLLAPSED label (%dpx wide, %d lines, wraps per character): %s" % [name, rect.size.x, lb.get_line_count(), txt.substr(0, 30)])
			if lb.autowrap_mode != TextServer.AUTOWRAP_OFF and lb.get_line_count() > lb.get_visible_line_count() and lb.get_visible_line_count() > 0:
				print("UIW|CLIPPED|%s|Label hides lines %d/%d: %s" % [name, lb.get_visible_line_count(), lb.get_line_count(), txt.substr(0, 40).replace("\n", " / ")])
		if c is Button and txt != "":
			var bt := c as Button
			var f: Font = bt.get_theme_font("font")
			var fsz := bt.get_theme_font_size("font_size")
			var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var sb := bt.get_theme_stylebox("normal")
			var avail := rect.size.x - sb.get_minimum_size().x
			if bt.autowrap_mode == TextServer.AUTOWRAP_OFF and w > avail + 2 and not bt.clip_text and rect.size.x > 0:
				print("UIW|CLIPPED|%s|Button text %dpx wider than %dpx: %s" % [name, w, avail, txt.substr(0, 40)])
			elif bt.clip_text and w > avail + 2 and bt.autowrap_mode == TextServer.AUTOWRAP_OFF:
				print("UIW|CLIPPED|%s|Button text clipped (%dpx>%dpx): %s" % [name, w, avail, txt.substr(0, 40)])
		# clipped by ancestor with clip_contents that is not a scroll container
		var ca := _clip_ancestor(c, scr.get_parent())
		if ca and not (ca is ScrollContainer) and (c is Label or c is BaseButton or c is RichTextLabel):
			var cr := ca.get_global_rect()
			if rect.end.y > cr.end.y + 3 or rect.end.x > cr.end.x + 3:
				if seen_clip < 4:
					print("UIW|CLIPPED|%s|%s '%s' sticks out of clipping %s" % [name, c.name, txt.substr(0, 30), ca.name])
				seen_clip += 1
		# --- touch targets
		if c is BaseButton and not (c as BaseButton).disabled:
			var sc := c.get_global_transform().get_scale()
			var h := rect.size.y
			if h < SMALL_TARGET - 0.5 and h > 0:
				print("UIW|SMALLTARGET|%s|%s '%s' %dx%d" % [name, c.name, txt.substr(0, 28).replace("\n", " "), rect.size.x, h])
			if (c as BaseButton).focus_mode == Control.FOCUS_NONE:
				print("UIW|NOKEYS|%s|%s '%s' cannot take focus" % [name, c.name, txt.substr(0, 28)])
			else:
				focusables.append(c)
		elif c is LineEdit or c is TextEdit or c is Slider or c is SpinBox or c is OptionButton:
			if c.focus_mode != Control.FOCUS_NONE:
				focusables.append(c)
		elif not (c is BaseButton) and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.focus_mode == Control.FOCUS_NONE:
			if c.get_signal_connection_list("gui_input").size() > 0 and not (c is ScrollContainer):
				print("UIW|MOUSEONLY|%s|%s (%s) handles gui_input but is not focusable" % [name, c.name, c.get_class()])
	# --- focus
	var fo := root.gui_get_focus_owner()
	if fo == null and not focusables.is_empty():
		print("UIW|NOFOCUS|%s|no control focused on open (%d focusable)" % [name, focusables.size()])
	if focusables.size() > 0:
		# tab-chain reachability
		var start: Control = fo if fo else focusables[0]
		var chain := {}
		var cur: Control = start
		var guard := 0
		while cur and not chain.has(cur) and guard < 600:
			chain[cur] = true
			cur = cur.find_next_valid_focus()
			guard += 1
		var missing := 0
		var firstm := ""
		for f in focusables:
			if not chain.has(f):
				missing += 1
				if firstm == "":
					firstm = "%s '%s'" % [f.name, _text_of(f).substr(0, 24)]
		if missing > 0:
			print("UIW|UNREACHABLE|%s|%d of %d focusables not in Tab chain, e.g. %s" % [name, missing, focusables.size(), firstm])
		# arrow-key reachability (BFS over 4 directions)
		var vis := {start: true}
		var q: Array = [start]
		while not q.is_empty():
			var x: Control = q.pop_front()
			for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
				var nb: Control = x.find_valid_focus_neighbor(side)
				if nb and not vis.has(nb):
					vis[nb] = true
					q.append(nb)
		var amiss := 0
		var afirst := ""
		for f in focusables:
			if not vis.has(f):
				amiss += 1
				if verbose:
					print("UIW|DETAIL|%s|unreachable by arrows: %s '%s' %s vis=%s" % [name, f.name, _text_of(f).substr(0, 24), str(f.get_global_rect()), str(f.is_visible_in_tree())])
				if afirst == "":
					afirst = "%s '%s'" % [f.name, _text_of(f).substr(0, 24)]
		if amiss > 0:
			print("UIW|UNREACHABLE|%s|ARROWS: %d of %d focusables unreachable by arrow keys, e.g. %s" % [name, amiss, focusables.size(), afirst])


func _find_back(scr: Node) -> Button:
	var nodes: Array = []
	_all(scr, nodes)
	for n in nodes:
		if n is Button and (n as Button).is_visible_in_tree() and (bool(n.get_meta("back", false)) or (n as Button).text.begins_with("<")):
			return n
	return null


func _back_test(name: String, cs: Array) -> void:
	var route: String = cs[0]
	if route in ["menu", "run", "story", "results", "first_run"]:
		return
	var b := _find_back(main.current)
	if b == null:
		print("UIW|BACK|%s|no '< Back' button found" % name)
		return
	var before: String = main.current.get_script().resource_path
	b.pressed.emit()
	await _wait(50)
	var after: String = main.current.get_script().resource_path if is_instance_valid(main.current) else "?"
	var expect_arg: String = str((cs[1] as Dictionary).get("back", ""))
	var reached := ""
	for k in main.SCENES:
		if main.SCENES[k] == after:
			reached = k
	print("UIW|BACKTO|%s|requested_back=%s reached=%s" % [name, expect_arg, reached])
	if expect_arg != "" and reached != expect_arg:
		print("UIW|BACK|%s|back arg '%s' ignored: went to '%s'" % [name, expect_arg, reached])
	main._busy = false


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	root.push_input(e)
	var r := InputEventKey.new()
	r.keycode = k
	r.physical_keycode = k
	r.pressed = false
	root.push_input(r)


## Real key presses: starting from the first focusable, walk with the arrow keys and with Tab; count distinct controls reached.
func _walk(name: String) -> void:
	var nodes: Array = []
	_all(main.current, nodes)
	var foc: Array = []
	for n in nodes:
		if n is Control and (n as Control).is_visible_in_tree() and (n as Control).focus_mode == Control.FOCUS_ALL:
			if not (n is BaseButton and (n as BaseButton).disabled):
				foc.append(n)
	if foc.is_empty():
		return
	(foc[0] as Control).grab_focus()
	await process_frame
	for mode in ["tab", "arrows"]:
		var seen := {}
		(foc[0] as Control).grab_focus()
		await process_frame
		var phases: Array = [[KEY_TAB, 70]] if mode == "tab" else [[KEY_DOWN, 45], [KEY_RIGHT, 45], [KEY_DOWN, 45], [KEY_LEFT, 45], [KEY_DOWN, 45], [KEY_RIGHT, 45], [KEY_UP, 45], [KEY_LEFT, 45]]
		for ph in phases:
			for rep in int(ph[1]):
				_key(ph[0])
				await process_frame
				var o := root.gui_get_focus_owner()
				if o:
					seen[o] = true
		var miss := 0
		for f in foc:
			if not seen.has(f):
				miss += 1
				if verbose:
					print("UIW|DETAIL|%s|%s never focused: %s '%s' %s" % [name, mode, f.name, _text_of(f).substr(0, 24), str(f.get_global_rect())])
		print("UIW|WALK|%s|%s: reached %d of %d focusable controls" % [name, mode, seen.size(), foc.size()])
