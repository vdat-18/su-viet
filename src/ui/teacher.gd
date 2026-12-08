extends Control
## Teacher dashboard. Local and anonymous: nickname + class code only, no personal data.
## The PIN is a light gate against curious students, not real security.

var args: Dictionary = {}
var _http: HTTPRequest
var _status: Label


func _ready() -> void:
	var content := UI.page(self, Loc.t("teacher_title"), "menu")
	if OS.get_cmdline_user_args().has("--export-test"):  # dev: exercise the report export headless
		_dashboard(content)
		_export()
		print("EXPORT ", _status.text)
	elif bool(args.get("ok", false)):
		_dashboard(content)
	else:
		_gate(content)


func _gate(content: VBoxContainer) -> void:
	var c := CenterContainer.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(c)
	var pn := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(420, 0)
	pn.add_child(vb)
	vb.add_child(UI.label(Loc.t("teacher_pin"), 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var le := LineEdit.new()
	le.secret = true
	le.max_length = 8
	le.custom_minimum_size = Vector2(0, 52)
	vb.add_child(le)
	var msg := UI.label("", 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(msg)
	var go := func():
		if le.text == str(Save.get_v("teacher_pin", "1938")):
			Fx.goto("teacher", {"ok": true})
		else:
			msg.text = Loc.t("teacher_wrong")
	le.text_submitted.connect(func(_t): go.call())
	vb.add_child(UI.button(Loc.t("btn_open"), go))
	c.add_child(pn)


func _dashboard(content: VBoxContainer) -> void:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pn)
	var nick: String = str(Save.get_v("nickname", ""))
	vb.add_child(UI.label("%s: %s   |   %s: %s" % [Loc.t("set_nick"), nick if nick != "" else "-", Loc.t("set_class"), str(Save.get_v("class_code", "-"))], 22))
	var done := (Save.get_v("done") as Dictionary).size()
	var mins := int(float(Save.get_v("play_seconds", 0.0)) / 60.0)
	vb.add_child(UI.label("%s: %d min   |   %s: %d   |   %s: %d   |   %s: %d/%d   |   %s: %d/%d" % [
		Loc.t("t_playtime"), mins, Loc.t("t_runs"), int(Save.get_v("runs", 0)), Loc.t("t_wins"), int(Save.get_v("wins", 0)),
		Loc.t("t_episodes"), done, Data.episodes.size(), Loc.t("t_codex"), (Save.get_v("codex") as Array).size(), Data.codex.size()], 20))
	vb.add_child(UI.label(Loc.t("t_tutor_q") + ": " + str(Save.get_v("tutor_questions", 0)), 20))
	vb.add_child(UI.label(Loc.t("t_by_episode"), 26, UI.INDIGO))
	var weak: Array = []
	for ep in Data.episodes:
		var q: Dictionary = (Save.get_v("quiz") as Dictionary).get(ep["id"], {"right": 0, "wrong": 0})
		var tot := int(q["right"]) + int(q["wrong"])
		var pct := (float(q["right"]) / float(tot) * 100.0) if tot > 0 else -1.0
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var nm := UI.label("%s %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], 18)
		nm.custom_minimum_size = Vector2(430, 0)
		row.add_child(nm)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(260, 22)
		bar.value = maxf(pct, 0.0)
		bar.show_percentage = false
		row.add_child(bar)
		var status := "-" if tot == 0 else "%d%% (%d)" % [int(pct), tot]
		if str(ep.get("status", "draft")) == "draft":
			status += "   [" + Loc.t("draft_tag") + "]"
		row.add_child(UI.label(status, 18))
		vb.add_child(row)
		if tot >= 2 and pct < 60.0:
			weak.append(Loc.pick(ep.get("title", "")))
	if not weak.is_empty():
		vb.add_child(UI.label(Loc.t("t_weak") + ": " + ", ".join(weak), 20, UI.RED))
	vb.add_child(UI.label(Loc.t("t_content_warn"), 17, Color(UI.INK, 0.7)))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)
	btns.add_child(UI.button(Loc.t("t_export"), _export, Vector2(240, 48)))
	var uc := CheckButton.new()
	uc.text = Loc.t("t_unlock_all")
	uc.button_pressed = bool(Save.get_v("unlock_all", false))
	uc.toggled.connect(func(v): Save.set_v("unlock_all", v))
	btns.add_child(uc)
	btns.add_child(UI.button(Loc.t("t_gen"), _gen_quiz, Vector2(300, 48)))
	_status = UI.label("", 18, UI.GREEN)
	vb.add_child(_status)
	_http = HTTPRequest.new()
	_http.timeout = 120.0
	add_child(_http)
	_http.request_completed.connect(_on_gen)


func _export() -> void:
	var report := {
		"nickname": Save.get_v("nickname"), "class_code": Save.get_v("class_code"),
		"play_minutes": float(Save.get_v("play_seconds", 0.0)) / 60.0, "runs": Save.get_v("runs"), "wins": Save.get_v("wins"),
		"episodes_done": Save.get_v("done"), "codex_unlocked": Save.get_v("codex"), "quiz": Save.get_v("quiz"),
		"generated_at": Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open("user://report.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(report, "\t"))
		_status.text = Loc.t("t_exported") + " " + ProjectSettings.globalize_path("user://report.json")
	# spreadsheet-friendly copy: one row per episode, then one row per question answered
	var c := FileAccess.open("user://report.csv", FileAccess.WRITE)
	if c:
		c.store_string("﻿")  # BOM so Excel reads Vietnamese correctly
		c.store_csv_line(PackedStringArray(["type", "id", "title", "right", "wrong", "percent"]))
		for ep in Data.episodes:
			var q: Dictionary = (Save.get_v("quiz") as Dictionary).get(ep["id"], {"right": 0, "wrong": 0})
			var tot := int(q["right"]) + int(q["wrong"])
			c.store_csv_line(PackedStringArray(["episode", str(ep["id"]), Loc.pick(ep.get("title", "")), str(int(q["right"])), str(int(q["wrong"])), str(int(float(q["right"]) / float(tot) * 100.0)) if tot > 0 else ""]))
		var per: Dictionary = {}
		for r in Save.d["qlog"]:
			var id := str(r["q"])
			if not per.has(id):
				per[id] = [0, 0]
			per[id][0 if r["ok"] else 1] += 1
		var text_of: Dictionary = {}
		for qq in Data.quiz:
			text_of[str(qq["id"])] = Loc.pick(qq.get("q", ""))
		for id in per:
			var t := int(per[id][0]) + int(per[id][1])
			c.store_csv_line(PackedStringArray(["question", id, str(text_of.get(id, "")), str(per[id][0]), str(per[id][1]), str(int(float(per[id][0]) / float(t) * 100.0))]))
		_status.text += "  +  report.csv"


func _gen_quiz() -> void:
	if not Tutor.online:
		_status.text = Loc.t("tutor_offline")
		return
	_status.text = Loc.t("tutor_thinking")
	var ep: Dictionary = Data.episodes[0]
	for e in Data.episodes:
		if Data.is_unlocked(e) and not Save.episode_done(e["id"]):
			ep = e
			break
	var cards: Array = []
	for c in ep.get("codex", []):
		cards.append({"id": c["id"], "title": c["title"], "body": c["body"]})
	_http.request(str(Save.get_v("proxy_url")) + "/quizgen", PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST, JSON.stringify({"episode": ep["id"], "cards": cards, "n": 4}))


func _on_gen(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200:
		_status.text = Loc.t("tutor_fail")
		return
	var p: Variant = JSON.parse_string(body.get_string_from_utf8())
	if p is Dictionary and p.has("questions"):
		var f := FileAccess.open("user://quiz_pending.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(p["questions"], "\t"))
		_status.text = "%s: %d  (%s)" % [Loc.t("t_gen_done"), (p["questions"] as Array).size(), ProjectSettings.globalize_path("user://quiz_pending.json")]
