extends Node2D
## Mutator challenge module (see docs/modules.md). Loaded by run.gd only when args has "mutators".
## Applies 1-3 rules from src/core/mutator_logic.gd to a normal battle using the existing hooks, and
## replaces the end of run: its own score and mutator stars (Save keys mu_*), never the campaign progress.

const ML := preload("res://src/core/mutator_logic.gd")

var run
var picked: Array = []
var _last_hp := 0.0
var _t := 0.0
var _limit := 0.0
var _label: Label
var _warned := false


func setup(run_node) -> void:
	run = run_node
	var raw: Array = []
	for x in (run.args.get("mutators", []) as Variant):
		raw.append(str(x))
	picked = ML.clean(raw)
	if picked.has("fog"):
		run.fog = true
	var pl = run.player
	if picked.has("onelife"):
		pl.max_hp = maxf(20.0, pl.max_hp * ML.hp_mul(picked))
		pl.hp = pl.max_hp
	_last_hp = pl.hp
	if picked.has("fewallies") and run.army != null:
		var al: Array = run.army.allies
		var keep := ML.ally_keep(al.size(), picked)
		run.army.set("_start_count", keep)  # reinforcements stop at the smaller number too
		for a in al.slice(keep):
			al.erase(a)
			if is_instance_valid(a):
				a.queue_free()
	_limit = ML.time_limit(int(run.cycles))
	_build_hud()
	if bool(run.bot):
		print("BOT mutators=", picked, " mult=", ML.multiplier(picked))


func _build_hud() -> void:
	if run.ui == null:
		return
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", UI.fs(18))
	_label.add_theme_color_override("font_color", UI.GOLD)
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	_label.add_theme_constant_override("outline_size", 6)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-300, 62)
	_label.custom_minimum_size = Vector2(600, 0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run.ui.add_child(_label)
	_refresh_label()


func _names() -> String:
	var n: Array = []
	for id in picked:
		n.append(Loc.t("mu_n_" + str(id)))
	return ", ".join(n)


func _refresh_label() -> void:
	if _label == null:
		return
	var s := "%s x%.1f" % [_names(), ML.multiplier(picked)]
	if picked.has("timer"):
		var left := maxi(0, int(ceil(_limit - _t)))
		s += "  |  " + Loc.t("mu_time") % ("%d:%02d" % [left / 60, left % 60])
	_label.text = s
	_label.add_theme_color_override("font_color", UI.RED if picked.has("timer") and _limit - _t < 30.0 else UI.GOLD)


func update(delta: float) -> void:
	var pl = run.player
	if not is_instance_valid(pl):
		return
	var hp: float = pl.hp
	if hp < _last_hp and picked.has("brittle"):
		hp = _last_hp - (_last_hp - hp) * ML.hurt_mul(picked)
		pl.hp = hp
	elif hp > _last_hp and picked.has("nosupply"):
		hp = _last_hp
		pl.hp = hp
	_last_hp = hp
	_t += delta
	if picked.has("timer"):
		if not _warned and _limit - _t < 30.0:
			_warned = true
			Fx.main.toast(Loc.t("mu_warn"), UI.RED)
		if _t >= _limit and str(run.state) == "play":
			Fx.main.toast(Loc.t("mu_timeup"), UI.RED)
			run._end_run(false)
	_refresh_label()


func on_spawn(u) -> void:
	if picked.has("fast") and is_instance_valid(u):
		u.speed *= ML.speed_mul(picked)


func on_wave_start(_cycle: int) -> void:
	if not picked.has("horde"):
		return
	var q: Array = run.wave_queue
	var base: Array = q.filter(func(k): return str(k) != "boss")
	var extra := ML.horde_extra(base.size(), picked)
	for i in extra:
		q.append(base[i % base.size()])
	if extra > 0:
		Fx.main.toast(Loc.t("mu_horde"), UI.RED)


## End of the run (called by run.gd instead of the normal ending).
func on_end(win: bool) -> void:
	var pl = run.player
	var frac := clampf(float(pl.hp) / maxf(1.0, float(pl.max_hp)), 0.0, 1.0) if is_instance_valid(pl) else 0.0
	var res: Dictionary = ML.record(str(run.ep["id"]), win, int(run.run_merit), int(run.kills), frac, picked)
	Sfx.play("win" if win else "lose")
	if bool(run.bot):
		print("BOT MUT win=%s score=%d stars=%d mult=%.2f new_best=%s" % [win, res["score"], res["stars"], ML.multiplier(picked), res["new_best"]])
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(620, 0)
	vb.add_child(UI.label(Loc.t("mu_win_title") if win else Loc.t("mu_lose_title"), 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("mu_result") % [res["score"], ML.multiplier(picked), res["stars"]], 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("mu_new_best") if res["new_best"] else Loc.t("mu_best") % [ML.best(str(run.ep["id"])), ML.best_stars(str(run.ep["id"]))], 22, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("mu_campaign_note"), 18, Color(UI.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	var again := {"episode": run.ep["id"], "mutators": picked.duplicate(), "back": "mutators", "mu_back": str(run.args.get("mu_back", "explore"))}
	vb.add_child(UI.primary(UI.button(Loc.t("mu_again"), func(): Fx.goto("run", again), Vector2(0, 60))))
	vb.add_child(UI.button(Loc.t("mu_back"), func(): Fx.goto("mutators", {"episode": run.ep["id"], "back": str(run.args.get("mu_back", "explore"))}), Vector2(0, 60)))
	var pn := UI.panel()
	pn.add_child(vb)
	c.add_child(pn)
	m.z_index = 20
	run.ui.add_child(m)
	run.modal = m
