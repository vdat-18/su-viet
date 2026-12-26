extends Control
## "Nghe va doan": play a short sound that already ships in the game and pick what it is from 4 choices,
## then read a one-line fact. Text mode swaps every sound for a written description, so the game works
## with sound off (deaf pupils, muted device). Logic: src/core/sound_clue.gd. Strings: src/data/ui/sound_clue.json.
## Static screen: no per-frame work, no tweens. Sounds only play when the pupil presses the play button.
## Progress (Save): snd_best (best score), snd_runs, snd_text (bool; absent = automatic).
## Args: back (scene for the Back button, default "explore"), seed (int, fixed round for tests),
##       text (bool, force the mode).

const Shell := preload("res://src/ui/game_shell.gd")
const SC := preload("res://src/core/sound_clue.gd")
const Palette := preload("res://src/core/palette.gd")

const LEARN_MAX := 3  # missed sounds explained again on the end card

var args: Dictionary = {}
var _body: VBoxContainer
var _score_lbl: Label
var _num_lbl: Label
var _missed: Array = []  # ids of the sounds guessed wrong in this round
var _seed := 0
var _quiz: Array = []
var _qi := 0
var _score := 0
var _correct := 0
var _answered := false
var _last_right := false
var _last_fb := ""
var _text := false
var _auto_text := false


func _ready() -> void:
	var content := Shell.open(self, Loc.t("snd_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("snd_intro"), Loc.t("snd_sound_note")])})
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_auto_text = SC.default_text_mode(
		bool(Save.get_v("muted", false)),
		float(Save.get_v("sfx", 0.8)), float(Save.get_v("music", 0.55)), false)
	var saved: Variant = Save.get_v("snd_text", null)
	_text = bool(args["text"]) if args.has("text") else SC.text_mode(saved, _auto_text)
	if SC.count() == 0:
		_body.add_child(UI.label(Loc.t("snd_empty"), 24, UI.RED))
		return
	_score_lbl = Shell.stat(content, "score", "coin")
	_num_lbl = Shell.stat(content, "question")
	show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _mode_text() -> String:
	return Loc.t("snd_mode_text") if _text else Loc.t("snd_mode_audio")


func _toggle_mode() -> void:
	_text = not _text
	Save.set_v("snd_text", _text)
	Save.save()
	if _quiz.is_empty():
		show_home()
	else:
		_render_question(_last_fb if _answered else "")


func play_item(it: Dictionary) -> void:
	if str(it.get("kind", "sfx")) == "cue":
		Sfx.cue(str(it["name"]))
	else:
		Sfx.play(str(it["name"]), 1.0, 1.0)


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	_quiz = []
	var best := int(Save.get_v("snd_best", 0))
	var warn: Control = null
	if _auto_text and Save.get_v("snd_text", null) == null:
		warn = UI.label(Loc.t("snd_auto_note"), 19, UI.INDIGO)
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("snd_intro")]), "body": warn,
		"best": Loc.t("snd_best") % best if best > 0 else "", "seal": "done" if best > 0 else "",
		"extra": _btn(_mode_text(), _toggle_mode), "note": Loc.t("snd_sound_note") + "\n" + Loc.t("snd_draft"),
		"start_text": Loc.t("snd_start"), "start": start_quiz})


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz() -> void:
	_seed += 1
	_quiz = SC.make_quiz(_seed, SC.QUIZ_LEN)
	_qi = 0
	_score = 0
	_correct = 0
	_missed.clear()
	_answered = false
	_last_fb = ""
	_render_question("")


func _render_question(feedback: String) -> void:
	_clear()
	var q: Dictionary = _quiz[_qi]
	var it := SC.find(str(q["id"]))
	var vb := _scroll()
	_num_lbl.text = Loc.t("snd_q_num") % [_qi + 1, _quiz.size()]
	_score_lbl.text = Loc.t("snd_q_score") % _score
	vb.add_child(UI.label(Loc.t("snd_q_read") if _text else Loc.t("snd_q_listen"), 24, UI.INK))
	var play: Button = null
	if _text:
		vb.add_child(UI.label(Loc.t("snd_desc_h"), 20, UI.INDIGO))
		vb.add_child(UI.label(Loc.t(SC.key(str(it["id"]), "desc")), 22, UI.INK))
	else:
		if SC.item_silent(it, float(Save.get_v("sfx", 0.8)), float(Save.get_v("music", 0.55)), bool(Save.get_v("muted", false))):
			vb.add_child(UI.label(Loc.t("snd_auto_note"), 19, UI.INDIGO))
		play = _btn(Loc.t("snd_replay") if _answered else Loc.t("snd_play"), func(): play_item(it), 72)
		vb.add_child(play)
	vb.add_child(UI.label(Loc.t("snd_q_what"), 22, UI.RED))
	var first: Button = null
	for i in (q["options"] as Array).size():
		var oid := str(q["options"][i])
		var b := _btn(Loc.t(SC.key(oid, "name")), func(): answer(i))
		b.disabled = _answered
		vb.add_child(b)
		if first == null:
			first = b
	var focus_btn: Button = play if play else first
	if feedback != "":
		var col: Color = Palette.color("ok") if _last_right else Palette.color("bad")
		vb.add_child(UI.label(feedback, 22, col))
		if _text == false and _answered:
			vb.add_child(UI.label(Loc.t("snd_desc_h") + ": " + Loc.t(SC.key(str(it["id"]), "desc")), 18, Color(UI.INK, 0.8)))
		vb.add_child(UI.label(Loc.t("snd_fact_h"), 20, UI.INDIGO))
		vb.add_child(UI.label("%s  [%s]" % [Loc.t(SC.key(str(it["id"]), "fact")), Loc.t("snd_label_" + str(it["label"]))], 21, UI.INK))
	if _answered:
		var last := _qi + 1 >= _quiz.size()
		var nb := UI.primary(_btn(Loc.t("snd_finish") if last else Loc.t("snd_next"), func(): _next()))
		vb.add_child(nb)
		focus_btn = nb
	vb.add_child(_btn(_mode_text(), func(): _toggle_mode()))
	if focus_btn:
		_focus.call_deferred(focus_btn)


func answer(i: int) -> void:
	if _answered or _quiz.is_empty():
		return
	var q: Dictionary = _quiz[_qi]
	_answered = true
	_last_right = i == int(q["answer"])
	var fb := ""
	if _last_right:
		_score += 1
		_correct += 1
		Sfx.play("win")
		fb = Loc.t("snd_ok")
	else:
		_missed.append(str(q["id"]))
		Sfx.play("lose")
		fb = Loc.t("snd_no") % Loc.t(SC.key(str(q["id"]), "name"))
	_last_fb = fb
	_render_question(fb)
	if _last_right:
		Shell.bump(_score_lbl)


func _next() -> void:
	_qi += 1
	_answered = false
	_last_fb = ""
	if _qi >= _quiz.size():
		_result()
	else:
		_render_question("")


func _result() -> void:
	var old := int(Save.get_v("snd_best", 0))
	var best := maxi(old, _score)
	Save.set_v("snd_best", best)
	Save.set_v("snd_runs", int(Save.get_v("snd_runs", 0)) + 1)
	Save.save()
	_clear()
	var learn: Array = []
	for id: String in _missed.slice(0, LEARN_MAX):
		learn.append("%s\n%s  [%s]" % [Loc.t(SC.key(id, "name")), Loc.t(SC.key(id, "fact")), Loc.t("snd_label_" + str(SC.find(id)["label"]))])
	Shell.finish(_body, {"won": _correct * 2 >= _quiz.size(), "head": Loc.t("snd_result") % [_correct, _quiz.size()],
		"score": _score, "new_best": _score > old, "best": Loc.t("snd_best") % best, "learn": learn,
		"buttons": [[Loc.t("snd_start"), show_home, "quiet"], [Loc.t("snd_again"), start_quiz, "primary"]]})
