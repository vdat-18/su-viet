extends Control
## Thống kê học tập: a read-only view of the active pupil profile. Episodes done per era (bar chart,
## colour plus numbers so it is colour-blind safe), stars, quiz accuracy from the answer log,
## review questions due, play time, strongest and weakest era. Writes nothing to Save.
## Args: back (scene to return to, default "explore").

const Profiles = preload("res://src/core/profiles.gd")
const Playtime = preload("res://src/core/playtime.gd")
const SRS_KEY := "daily_srs"
const SRS_MAX_WAIT := 7

var args: Dictionary = {}


## One horizontal bar per era: dark part = done, light part = not done. Text is drawn by labels.
class Bars extends Control:
	var done := 0
	var total := 1

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(UI.PAPER_DARK, 1.0))
		if total > 0 and done > 0:
			var w := size.x * clampf(float(done) / float(total), 0.0, 1.0)
			draw_rect(Rect2(0, 0, w, size.y), UI.GREEN)
		draw_rect(r, UI.INK, false, 2.0)


func _ready() -> void:
	var content := UI.page(self, Loc.t("st_title"), str(args.get("back", "explore")))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL  # keyboard users can scroll with the arrow keys
	content.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	_build(vb)


# ---------- pure data (read only) ----------

## [{name: {vi,en}, done, total, stars}] in episode order, one entry per era.
static func era_rows() -> Array:
	var rows: Array = []
	var idx := {}
	var done: Dictionary = Save.get_v("done", {})
	var stars: Dictionary = Save.get_v("stars", {})
	for ep in Data.episodes:
		var era: Variant = ep.get("era", {})
		var key := Loc.pick(era, "vi")
		if not idx.has(key):
			idx[key] = rows.size()
			rows.append({"name": era, "done": 0, "total": 0, "stars": 0})
		var row: Dictionary = rows[idx[key]]
		row["total"] = int(row["total"]) + 1
		var id := str(ep.get("id", ""))
		if done.has(id):
			row["done"] = int(row["done"]) + 1
		row["stars"] = int(row["stars"]) + int(stars.get(id, 0))
	return rows


## {right, total} over the answer log (empty log = total 0). last = only the newest n answers.
static func accuracy(last: int = 0) -> Dictionary:
	var lg: Array = Save.get_v("qlog", [])
	var start := 0 if last <= 0 else maxi(0, lg.size() - last)
	var ok := 0
	for i in range(start, lg.size()):
		var r: Variant = lg[i]
		if r is Dictionary and bool(r.get("ok", false)):
			ok += 1
	return {"right": ok, "total": lg.size() - start}


## Review questions due today, counted without creating the schedule (srs.gd would write it).
static func due_count() -> int:
	var today := _day_number()
	var c: Dictionary = {}
	var v: Variant = Save.get_v(SRS_KEY)
	if v is Dictionary:
		c = v
	else:
		for r in Save.get_v("qlog", []):
			if r is Dictionary:
				c[str(r.get("q", ""))] = {"stage": 0, "due": today if not bool(r.get("ok", false)) else -999999}
	var n := 0
	for q in Data.quiz:
		var id := str(q.get("id", ""))
		if not c.has(id) or not (c[id] is Dictionary):
			continue
		var due := int((c[id] as Dictionary).get("due", 0))
		if due == -999999:
			continue
		if (due <= today or due > today + SRS_MAX_WAIT) and not _is_vocab(q):
			n += 1
	return n


static func _day_number() -> int:
	var d := Time.get_date_dict_from_system()
	var noon := {"year": d["year"], "month": d["month"], "day": d["day"], "hour": 12, "minute": 0, "second": 0}
	return floori(float(Time.get_unix_time_from_datetime_dict(noon)) / 86400.0)


static func _is_vocab(q: Dictionary) -> bool:
	var t := str((q.get("q", {}) as Dictionary).get("vi", "")) if q.get("q") is Dictionary else ""
	return t.contains("tiếng Anh") or t.contains("tiếng Việt")


## [strongest row, weakest row] by share of episodes done (stars break ties); empty if nothing done.
static func strong_weak(rows: Array) -> Array:
	var any := false
	for r in rows:
		if int(r["done"]) > 0:
			any = true
	if not any or rows.size() < 2:
		return []
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a, b):
		var fa := float(a["done"]) / maxf(1.0, float(a["total"]))
		var fb := float(b["done"]) / maxf(1.0, float(b["total"]))
		if fa != fb:
			return fa > fb
		return float(a["stars"]) / maxf(1.0, float(a["total"])) > float(b["stars"]) / maxf(1.0, float(b["total"])))
	return [sorted[0], sorted[sorted.size() - 1]]


static func time_text(sec: float) -> String:
	var m := int(sec / 60.0)
	if m < 60:
		return Loc.t("st_minutes") % m
	return Loc.t("st_hours") % [m / 60, m % 60]


# ---------- view ----------

func _build(vb: VBoxContainer) -> void:
	var who := Profiles.active_name()
	var nick := str(Save.get_v("nickname", ""))
	if who == "":
		who = nick if nick != "" else Loc.t("st_no_name")
	_line(vb, Loc.t("st_profile"), who)
	vb.add_child(_note(Loc.t("st_readonly")))

	var rows := era_rows()
	var done_n := 0
	var star_n := 0
	for r in rows:
		done_n += int(r["done"])
		star_n += int(r["stars"])
	_line(vb, Loc.t("st_episodes"), Loc.t("st_done_of") % [done_n, Data.episodes.size()])
	_line(vb, Loc.t("st_stars"), "%d / %d" % [star_n, Data.episodes.size() * 3])
	_line(vb, Loc.t("st_codex"), "%d / %d" % [(Save.get_v("codex", []) as Array).size(), Data.codex.size()])
	_line(vb, Loc.t("st_runs"), "%d / %d" % [int(Save.get_v("runs", 0)), int(Save.get_v("wins", 0))])

	var acc := accuracy()
	_line(vb, Loc.t("st_accuracy"), _acc_text(acc))
	var recent := accuracy(10)
	_line(vb, Loc.t("st_recent"), _acc_text(recent))
	var due := due_count()
	_line(vb, Loc.t("st_due"), str(due) if not (Save.get_v("qlog", []) as Array).is_empty() or due > 0 else Loc.t("st_empty"))

	var total_sec := float(Save.get_v("play_seconds", 0.0))
	var today_sec := Playtime.today_seconds()
	_line(vb, Loc.t("st_time_total"), time_text(total_sec) if total_sec >= 1.0 else Loc.t("st_empty"))
	_line(vb, Loc.t("st_time_today"), time_text(today_sec) if today_sec >= 1.0 else Loc.t("st_empty"))

	var sw := strong_weak(rows)
	_line(vb, Loc.t("st_strong"), Loc.pick(sw[0]["name"]) if sw.size() == 2 else Loc.t("st_empty"))
	_line(vb, Loc.t("st_weak"), Loc.pick(sw[1]["name"]) if sw.size() == 2 else Loc.t("st_empty"))

	vb.add_child(UI.ornament_rule())
	var h := UI.label(Loc.t("st_eras"), 28, UI.RED)
	h.custom_minimum_size = Vector2(300, 0)
	vb.add_child(h)
	vb.add_child(_note(Loc.t("st_legend")))
	for r in rows:
		vb.add_child(_era_bar(r))


func _acc_text(a: Dictionary) -> String:
	var t := int(a["total"])
	if t <= 0:
		return Loc.t("st_empty")
	var ok := int(a["right"])
	return Loc.t("st_acc_val") % [roundi(100.0 * ok / t), ok, t]


func _note(text: String) -> Label:
	var l := UI.label(text, 18, Color(UI.INK, 0.75))
	l.custom_minimum_size = Vector2(300, 0)
	return l


func _line(vb: VBoxContainer, key_text: String, value: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	var k := UI.label(key_text, 22, UI.INK)
	k.custom_minimum_size = Vector2(360, 0)
	hb.add_child(k)
	var v := UI.label(value, 22, UI.INDIGO)
	v.custom_minimum_size = Vector2(200, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	vb.add_child(hb)


func _era_bar(r: Dictionary) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var n := UI.label(Loc.both(r["name"]).replace("[i]", "").replace("[/i]", ""), 20, UI.INK)
	n.custom_minimum_size = Vector2(300, 0)
	hb.add_child(n)
	var bars := Bars.new()
	bars.done = int(r["done"])
	bars.total = int(r["total"])
	bars.custom_minimum_size = Vector2(240, 28)
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(bars)
	var t := UI.label(Loc.t("st_done_of") % [int(r["done"]), int(r["total"])] + "  ·  %d %s" % [int(r["stars"]), Loc.t("st_stars").to_lower()], 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	t.custom_minimum_size = Vector2(220, 0)
	hb.add_child(t)
	return hb
