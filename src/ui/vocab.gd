extends Control
## English vocabulary practice built from unlocked Codex cards (history + English learning).

const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var _pool: Array = []
var _card: Dictionary = {}
var _box: VBoxContainer
var _score := 0
var _total := 0
var _score_lbl: Label


func _ready() -> void:
	var content := Shell.open(self, Loc.t("vocab_title2"), str(args.get("back", "menu")))
	for id in Data.codex:
		if Save.has_codex(id):
			for v in Data.codex[id].get("vocab", []):
				_pool.append(v)
	var c := CenterContainer.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(c)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.custom_minimum_size = Vector2(700, 0)
	var pn := UI.panel(_box)
	c.add_child(pn)
	if _pool.size() < 4:
		_box.add_child(UI.label(Loc.t("vocab_need_more"), UI.T_BODY_L, UI.INK_SOFT))
		return
	_score_lbl = Shell.stat(content, "score", "coin")
	_score_lbl.text = "0/0"
	_next()


func _next() -> void:
	for ch in _box.get_children():
		ch.queue_free()
	_card = _pool[randi() % _pool.size()]
	var to_vi := randf() < 0.5
	_box.add_child(UI.label(Loc.t("vocab_what") + (" (EN → VI)" if to_vi else " (VI → EN)"), 22, UI.INDIGO))
	_box.add_child(UI.misprint(UI.label(str(_card["en"]) if to_vi else str(_card["vi"]), 46, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)))
	var opts: Array = [_card]
	var guard := 0
	while opts.size() < 4 and guard < 60:
		guard += 1
		var o: Dictionary = _pool[randi() % _pool.size()]
		if not opts.has(o) and o["en"] != _card["en"] and o["vi"] != _card["vi"]:
			opts.append(o)
	opts.shuffle()
	var fb := UI.label("", 22, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	for o in opts:
		var txt := str(o["vi"]) if to_vi else str(o["en"])
		var b := UI.button(txt, func():
			_total += 1
			var ok: bool = o == _card
			if ok:
				_score += 1
				Shell.bump(_score_lbl)
			fb.text = (Loc.t("quiz_right") if ok else Loc.t("quiz_wrong") + "  " + str(_card["en"]) + " = " + str(_card["vi"]))
			Sfx.play("good" if ok else "bad")
			_score_lbl.text = "%d/%d" % [_score, _total]
			await get_tree().create_timer(1.1).timeout
			if is_inside_tree():
				_next(), Vector2(0, 60))
		_box.add_child(b)
	_box.add_child(fb)
