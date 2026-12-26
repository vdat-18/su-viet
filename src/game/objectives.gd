extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Side objective: one optional extra goal per battle. It is a game challenge, not a
## historical event, and every title says so on the briefing screen.
##
## Data: src/data/side_objectives.json, keyed by episode id:
##   {"type": "rescue" | "officers" | "keep_allies" | "no_hurt_target" | "scrolls",
##    "n": count, "pct": percent (no_hurt_target), "alt": {...same shape...}}
## "alt" is used when the first choice cannot work in this run (for example every history
## scroll of the episode is already read, so none will drop).
## run.gd: a won battle with done() == true sets run.bonus (+15 merit, shown on results).
##
## Skill goals: the briefing offers the episode goal plus two feasible skill goals ("dodge", "finisher",
## "snag"); the player picks one, so it replaces the episode goal for this battle. Counts are in the
## "_skill" entry of the data file. Winning with one done leaves a permanent mark (Save "skill_marks",
## written by results.gd). No streaks. Not offered in the very first battle or in mutator challenges.

const PATH := "res://src/data/side_objectives.json"
const TOUCH_R := 46.0       # how close the hero must get to a villager
const WALK := 95.0          # rescued villagers walk to safety at this speed
const GONE_T := 3.5         # ... and fade out after this many seconds
const SKILLS := ["snag", "dodge", "finisher"]  # order of preference; the first two feasible are offered
const MIN_FOES := 8         # finisher kills are only asked where at least this many enemies come

static var last_skill := ""  # the skill goal of the latest battle ("" = none), read by results.gd


var run
var kind := ""              # "" = no side objective in this episode / run
var n := 0
var pct := 0
var got := 0                # rescued villagers or defeated officers
var folk: Array = []        # rescue: {p: Vector2, safe: Vector2, saved: bool, t: float, ph: float}
var _scroll0 := 0
var _cheered := false       # the "side objective done" sound is played once
var _time := 0.0
var _base := {"kind": "", "n": 0, "pct": 0}  # the episode goal, kept while a skill goal is picked
var _need := {}             # skill kind -> count, only the feasible ones that are offered


func setup(run_node) -> void:
	run = run_node
	last_skill = ""
	var all: Variant = _read()
	if not (all is Dictionary):
		return
	var cfg: Variant = (all as Dictionary).get(str(run.ep.get("id", "")), null)
	if cfg is Dictionary and not _try(cfg) and (cfg as Dictionary).get("alt", null) is Dictionary:
		_try(cfg["alt"])
	_base = {"kind": kind, "n": n, "pct": pct}
	_need = {}
	# run.gd counts "runs" before it loads this module: 1 means the very first battle
	if int(Save.get_v("runs", 0)) > 1 and not run.args.has("mutators"):
		var want: Dictionary = (all as Dictionary).get("_skill", {})
		for k in feasible(run.mode, run.tide_mode, want).slice(0, 2):
			_need[k] = int(want[k])
	if run.bot:  # QA: --skillgoal=dodge|finisher|snag
		for a in OS.get_cmdline_user_args():
			if str(a).begins_with("--skillgoal="):
				var k := str(a).get_slice("=", 1)
				_need[k] = int((all as Dictionary).get("_skill", {}).get(k, 2))
				pick(k)
	if run.bot and kind != "":
		print("BOT side ", kind, " n=", n, " pct=", pct)


## Skill goals that can be finished in a battle with these waves, best first.
static func feasible(mode: Dictionary, tide: bool, want: Dictionary) -> Array:
	var foes := 0
	var boats := 0  # most boats of one wave that can catch on stakes (light boats ride over them)
	for w in mode.get("waves", []):
		foes += int(w.get("light", 0)) + int(w.get("archer", 0)) + int(w.get("heavy", 0))
		boats = maxi(boats, int(w.get("archer", 0)) + int(w.get("heavy", 0)))
	var out: Array = []
	for k: String in SKILLS:
		var c := int(want.get(k, 0))
		var ok := false
		match k:
			"snag":
				ok = tide and boats >= c
			"dodge":
				ok = foes > 0
			"finisher":
				ok = foes >= maxi(MIN_FOES, c)
		if ok and c > 0:
			out.append(k)
	return out


## What the briefing can offer: "" first stands for the episode goal (when there is one), then skill goals.
func offers() -> Array:
	if _need.is_empty():
		return []
	var out: Array = [str(_base["kind"])] if str(_base["kind"]) != "" else []
	out.append_array(_need.keys())
	return out


## Make one of offers() the goal of this battle (before it starts).
func pick(want: String) -> void:
	if _need.has(want):
		kind = want
		n = int(_need[want])
		pct = 0
		last_skill = want
	elif want == str(_base["kind"]):
		kind = want
		n = int(_base["n"])
		pct = int(_base["pct"])
		last_skill = ""
	else:
		return
	if kind != "rescue":
		got = 0
	_cheered = false


## Full sentence for one of offers(), without picking it.
func offer_title(k: String) -> String:
	if _need.has(k):
		return _t("skg_" + k) % int(_need[k])
	return _sentence(k, int(_base["n"]), int(_base["pct"]))


static func has_mark(episode: String, k: String) -> bool:
	var all: Variant = Save.get_v("skill_marks", {})
	return all is Dictionary and (all as Dictionary).get(episode, []) is Array and ((all as Dictionary).get(episode, []) as Array).has(k)


## Keep a mark for good; true when it is new. The caller saves.
static func add_mark(episode: String, k: String) -> bool:
	if episode == "" or not SKILLS.has(k) or has_mark(episode, k):
		return false
	var old: Variant = Save.get_v("skill_marks", {})
	var all: Dictionary = (old as Dictionary).duplicate(true) if old is Dictionary else {}
	var list: Array = all.get(episode, []) if all.get(episode, []) is Array else []
	list.append(k)
	all[episode] = list
	Save.set_v("skill_marks", all)
	return true


func _read() -> Variant:
	if not FileAccess.file_exists(PATH):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


## Use this config if it can be finished in this run; returns false otherwise.
func _try(cfg: Dictionary) -> bool:
	var t := str(cfg.get("type", ""))
	var want := int(cfg.get("n", 0))
	match t:
		"rescue":
			if want <= 0:
				return false
			n = want
			_place_folk()
			if folk.is_empty():
				return false
			n = folk.size()  # a small map may fit fewer; never ask for more than are there
		"officers":
			# tide and "line" levels send boats one by one, so squads there never get officers
			if run.squads == null or want <= 0 or run.tide_mode or run.line_rule:
				return false
			n = want
		"keep_allies":
			if run.army == null or want <= 0 or int(run.army.alive_count()) < want:
				return false
			n = want
		"no_hurt_target":
			if run.target == null:
				return false
			pct = clampi(int(cfg.get("pct", 50)), 1, 99)
		"scrolls":
			# scrolls only drop for cards the player has not read yet
			var unread := 0
			for c in run.ep.get("codex", []):
				if c is Dictionary and not Save.has_codex(str(c.get("id", ""))):
					unread += 1
			n = mini(want, unread)
			if n <= 0:
				return false
			_scroll0 = int(run.scrolls_got)
		_:
			return false
	kind = t
	return true


# ---------------------------------------------------------------- rescue
## Villagers wait at spots spread over the field, away from the hero's start.
## Positions are seeded by episode id so a class sees the same map on every computer.
func _place_folk() -> void:
	folk.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(run.ep.get("id", ""))) + 77
	var ww: float = run.WW
	var wh: float = run.WH
	var y0 := 110.0
	var y1 := wh - 150.0
	if not run.land and run.has_method("_bank_top"):
		y0 = float(run._bank_top()) + 70.0
		y1 = float(run._bank_bot()) - 90.0
	var start: Vector2 = run.player.position
	var safe: Vector2 = run.target.position if run.target != null else start
	# keep villagers away from where enemy squads walk in, so they are not met at the door
	var entries: Array = run.terrain.entry_points() if run.terrain != null else []
	var tries := 0
	while folk.size() < n and tries < 400:
		tries += 1
		var p := Vector2(rng.randf_range(160.0, ww - 160.0), rng.randf_range(y0, y1))
		if p.distance_to(start) < minf(380.0, ww * 0.25):
			continue
		if run.target != null and p.distance_to(run.target.position) < 260.0:
			continue
		var ok := true
		for q in entries:
			if p.distance_to(q) < 300.0:
				ok = false
				break
		for f in folk:
			if p.distance_to(f["p"]) < 260.0:
				ok = false
				break
		if not ok:
			continue
		if run.terrain:
			p = run.terrain.push_out(p, 30.0)
		folk.append({"p": p, "safe": safe, "saved": false, "t": 0.0, "ph": rng.randf() * TAU})


func _update_folk(delta: float) -> void:
	var pl = run.player
	var p2 = run.coop.unit if run.coop != null else null
	if p2 != null and p2.hp <= 0.0:
		p2 = null
	for f in folk:
		if not f["saved"]:
			if is_instance_valid(pl) and pl.position.distance_to(f["p"]) < pl.radius + TOUCH_R \
					or p2 != null and p2.position.distance_to(f["p"]) < p2.radius + TOUCH_R:
				f["saved"] = true
				got += 1
				run._float_text(f["p"] + Vector2(0, -50), _t("side_saved_one") % [got, n], UI.GREEN)
				run._particle(f["p"], UI.GOLD, 10)
				Sfx.play("upgrade")
		else:
			f["t"] = float(f["t"]) + delta
			var to: Vector2 = f["safe"] - f["p"]
			if to.length() > 8.0:
				f["p"] = f["p"] + to.normalized() * minf(WALK * delta, to.length())


# ---------------------------------------------------------------- hooks
func update(delta: float) -> void:
	_time += delta
	if kind == "rescue":
		_update_folk(delta)
	if not _cheered and kind in ["rescue", "officers", "scrolls", "snag", "dodge", "finisher"] and done():
		_cheered = true  # no words: the HUD stamps its mark
		Sfx.play("good")


func on_kill(e, _from_ally := false) -> void:
	if kind == "officers" and e != null and is_instance_valid(e) and bool(e.get_meta("officer", false)):
		got += 1
		if got <= n:
			# squads.gd already shows "Officer down!" just above the unit; put the count higher
			run._float_text(e.position + Vector2(-40.0, -float(e.tex_h) * 0.5 - 75.0), _t("side_officer_one") % [got, n], UI.GOLD)


func on_perfect_dodge() -> void:
	if kind == "dodge":
		got += 1


## Sent before the kill check, so hp <= 0 here means this hit defeats the enemy.
func on_hit(e, _dmg, info: Dictionary) -> void:
	if kind == "finisher" and bool(info.get("finisher", false)) and e.hp <= 0.0:
		got += 1


## "snag": the most enemy boats caught on stakes at the same moment.
func on_impale(_e, _stake) -> void:
	if kind != "snag":
		return
	var held := 0
	for u in run.enemies:
		if u.is_stuck():
			held += 1
	got = maxi(got, held)


## run.gd skips the overlay redraw while nothing wants it.
func draw_spot(o) -> void:
	if kind != "rescue":
		return
	for f in folk:
		var a := 1.0
		if f["saved"]:
			a = clampf(1.0 - float(f["t"]) / GONE_T, 0.0, 1.0)
			if a <= 0.0:
				continue
		_draw_villager(o, f["p"], f["ph"], f["saved"], a)


## Points to the nearest waiting villager, only when none is already on screen.
func draw_edge(o) -> void:
	if kind != "rescue":
		return
	var view := _view_rect()
	var nearest := Vector2.INF
	for f in folk:
		if f["saved"]:
			continue
		if view.has_point(f["p"]):
			return
		if nearest == Vector2.INF or run.player.position.distance_to(f["p"]) < run.player.position.distance_to(nearest):
			nearest = f["p"]
	if nearest != Vector2.INF and view.size.x > 0.0:
		_edge_arrow(o, view, nearest)


## The visible part of the world (the camera follows the hero).
func _view_rect() -> Rect2:
	if run.cam == null:
		return Rect2(Vector2.ZERO, Vector2(run.WW, run.WH))
	if run.has_method("view_rect"):
		return run.view_rect()
	var c: Vector2 = run.cam.get_screen_center_position()
	return Rect2(c - Vector2(640, 360), Vector2(1280, 720))


func _draw_villager(o, p: Vector2, ph: float, saved: bool, a: float) -> void:
	var bob := sin(_time * 3.0 + ph) * 2.0
	var c := p + Vector2(0, bob)
	if not run.land:
		# a small bamboo raft on water levels
		DrawKit.rect(o, Rect2(c + Vector2(-26, 10), Vector2(52, 12)), Color(0.48, 0.29, 0.15, a))
		for i in 4:
			DrawKit.line(o, c + Vector2(-26 + i * 13, 10), c + Vector2(-26 + i * 13, 22), Color(0.23, 0.14, 0.09, a), 1.5)
	if not saved:
		# pulsing gold ring = "come and help me"
		var r := 34.0 + sin(_time * 4.0 + ph) * 4.0
		DrawKit.circle_line(o, c, r, Color(UI.GOLD, 0.85 * a), 3.0, 32)
	var ink := Color(UI.INK, a)
	DrawKit.line(o, c + Vector2(-5, 10), c + Vector2(-7, 18), ink, 3.0)
	DrawKit.line(o, c + Vector2(5, 10), c + Vector2(7, 18), ink, 3.0)
	DrawKit.rect(o, Rect2(c + Vector2(-8, -6), Vector2(16, 17)), Color(UI.INDIGO, a))
	var arm_up := -14.0 if not saved and fmod(_time * 2.0 + ph, 2.0) < 1.0 else -2.0  # waving
	DrawKit.line(o, c + Vector2(7, -3), c + Vector2(15, arm_up), ink, 3.0)
	DrawKit.line(o, c + Vector2(-7, -3), c + Vector2(-13, 4), ink, 3.0)
	DrawKit.disc(o, c + Vector2(0, -11), 6.0, Color(0.93, 0.78, 0.6, a))
	# conical hat
	DrawKit.tri_q(o, c + Vector2(-13, -12), c + Vector2(13, -12), c + Vector2(0, -25), Color(0.93, 0.84, 0.6, a))
	DrawKit.pline(o, PackedVector2Array([c + Vector2(-13, -12), c + Vector2(13, -12), c + Vector2(0, -25), c + Vector2(-13, -12)]), ink, 1.5)


func _edge_arrow(o, view: Rect2, to: Vector2) -> void:
	var c := view.get_center()
	var d := (to - c).normalized()
	var inner := view.grow(-46.0)
	# walk from the centre along d until the inner rectangle edge
	var tx := INF if is_zero_approx(d.x) else ((inner.end.x if d.x > 0.0 else inner.position.x) - c.x) / d.x
	var ty := INF if is_zero_approx(d.y) else ((inner.end.y if d.y > 0.0 else inner.position.y) - c.y) / d.y
	var p := c + d * minf(tx, ty)
	var s := d.orthogonal()
	DrawKit.disc(o, p, 20.0, Color(UI.PAPER, 0.9))
	DrawKit.circle_line(o, p, 20.0, UI.GOLD, 3.0, 24)
	DrawKit.poly(o, PackedVector2Array([p + d * 14.0, p - d * 8.0 + s * 9.0, p - d * 8.0 - s * 9.0]), UI.GREEN)


# ---------------------------------------------------------------- results
func done() -> bool:
	match kind:
		"rescue", "officers", "snag", "dodge", "finisher":
			return got >= n
		"keep_allies":
			return run.army != null and int(run.army.alive_count()) >= n
		"no_hurt_target":
			return run.target != null and is_instance_valid(run.target) and _target_pct() > pct
		"scrolls":
			return int(run.scrolls_got) - _scroll0 >= n
	return false


func _target_pct() -> int:
	var t = run.target
	if t == null or not is_instance_valid(t) or t.max_hp <= 0.0:
		return 0
	return int(floor(maxf(t.hp, 0.0) / t.max_hp * 100.0))


## Full sentence for the briefing and results screens.
func title() -> String:
	if kind in SKILLS:
		return _t("skg_" + kind) % n
	return _sentence(kind, n, pct)


func _sentence(k: String, count: int, percent: int) -> String:
	match k:
		"rescue":
			return _t("side_rescue") % count
		"officers":
			return _t("side_officers") % count
		"keep_allies":
			return _t("side_keep_allies") % count
		"no_hurt_target":
			return _t("side_no_hurt_target") % percent
		"scrolls":
			return _t("side_scrolls") % count
	return ""


## Short progress line for the HUD (top right, gold). The HUD marks it when done() turns true.
func hud_text() -> String:
	if kind == "":
		return ""
	match kind:
		"snag", "dodge", "finisher":
			return _t("skg_hud_" + kind) % [mini(got, n), n]
		"rescue":
			return _t("obj_hud_rescue") % [got, n]
		"officers":
			return _t("obj_hud_officers") % [mini(got, n), n]
		"keep_allies":
			return _t("obj_hud_keep_allies") % [int(run.army.alive_count()), n]
		"no_hurt_target":
			return _t("obj_hud_target") % [_target_pct(), pct]
		"scrolls":
			return _t("obj_hud_scrolls") % [mini(int(run.scrolls_got) - _scroll0, n), n]
	return ""


## One of battle_say.ICONS, "" without a side goal.
func hud_icon() -> String:
	return str({"rescue": "person", "officers": "flag", "keep_allies": "shield", "no_hurt_target": "tower", "scrolls": "scroll",
		"snag": "stake", "dodge": "shield", "finisher": "sword"}.get(kind, ""))


## Progress from 0 to 1, -1 = nothing to draw as a bar.
func hud_ratio() -> float:
	match kind:
		"snag", "dodge", "finisher", "rescue", "officers":
			return clampf(float(got) / float(maxi(n, 1)), 0.0, 1.0)
		"no_hurt_target":
			return _target_pct() / 100.0
		"scrolls":
			return clampf(float(int(run.scrolls_got) - _scroll0) / float(maxi(n, 1)), 0.0, 1.0)
	return -1.0


## UI string: Loc first; falls back to our own strings file in case Loc does not merge
## src/data/ui/*.json in this build yet.
static var _own: Dictionary = {}

static func _t(key: String) -> String:
	var s := Loc.t(key)
	if s != key:
		return s
	if _own.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tactics.json"))
		_own = parsed if parsed is Dictionary else {"_": {}}
	var e: Variant = _own.get(key)
	if e is Dictionary:
		return str(e.get(Loc.lang, e.get("vi", key)))
	return key
