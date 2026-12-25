extends SceneTree
## Battle HUD moments: danger frame, banner band, boss plate with its lag bar, wave seal.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/battle_hud_fx_tests.gd --quit-after 6000

const PATH := "res://src/game/battle_hud_fx.gd"

var _fail := 0
var _done := 0  # sections that ran to their end
var save: Node


func _initialize() -> void:
	await process_frame
	save = root.get_node("Save")
	var before := JSON.stringify(save.d)
	root.size = Vector2i(1280, 720)
	_strings()
	for still in [false, true]:
		for k in ["reduce_motion", "low_fx"]:
			save.d[k] = still
		await _frame(still)
		await _seal(still)
		await _banner(still)
		await _boss(still)
	save.d["low_fx"] = false
	save.d["reduce_motion"] = false
	await _places()
	save.d = JSON.parse_string(before)
	save.set("_dirty", true)  # autosave may have written the test settings: put the real ones back
	save.flush()
	_check(_done == 11, "only %d of 11 sections finished" % _done)
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + what)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout
	await process_frame


func _make(touch := false) -> Node:
	save.d["touch"] = touch
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep11_bachdang938", "no_brief": true, "helper_asked": true})
	root.add_child(r)
	for i in 3:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)
	for t: Tween in get_processed_tweens():  # the intro banner's own tween
		t.kill()
	r.banner.visible = false
	var fx: Node = load(PATH).new()
	r.hud.add_child(fx)
	fx.setup(r)
	r.set_meta("fx", fx)
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await process_frame
	await process_frame


func _strings() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/combat.json"))
	for k in ["fx_wave_clear", "fx_seal_win"]:
		for l in ["vi", "en"]:
			_check(str((d.get(k, {}) as Dictionary).get(l, "")) != "", "%s has no %s" % [k, l])


func _frame(still: bool) -> void:
	var r := await _make()
	var fx: Node = r.get_meta("fx")
	_check(not fx.frame.visible and not fx.is_processing(), "frame off and idle at start")
	_check(not r.ui.is_ancestor_of(fx.frame), "frame is outside ui")
	_check(fx.warn_mark != null and not fx.warn_mark.visible, "warn mark hidden at start")
	fx.set_low(true)
	_check(fx.frame.visible and fx.warn_mark.visible, "low health shows frame and mark")
	var seen := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1100:
		await process_frame
		seen[snappedf(fx.frame.modulate.a, 0.01)] = true
	_check(seen.size() == (1 if still else 2), "still=%s: low steps %s" % [still, seen.keys()])
	await process_frame
	var plate: Rect2 = r.hud_top.get_global_rect()
	_check(not plate.intersects(r.hud_tb.get_global_rect()), "warn mark pushes the top plate into the centre plate")
	fx.set_low(false)
	await _wait(0.25)
	_check(not fx.frame.visible and not fx.is_processing(), "frame gone after recovery")
	fx.hurt()
	_check(fx.frame.visible and is_equal_approx(fx.frame.modulate.a, 0.7 if still else 1.0), "hurt strength")
	await _wait(0.6)
	_check(not fx.frame.visible, "hurt frame leaves")
	fx.bump_merit()
	_check(is_equal_approx(r.hud_merit.scale.x, 1.0 if still else 1.2), "merit bump")
	await _free(r)
	_done += 1


func _seal(still: bool) -> void:
	var r := await _make()
	var fx: Node = r.get_meta("fx")
	var hold: float = fx.seal("Đợt 2", "Xong!", "Wave 2 · Clear!")
	_check(is_equal_approx(hold, 0.6 if still else 0.9), "still=%s: seal holds %.2f" % [still, hold])
	for l: Label in fx.seal_box.find_children("Line*", "Label", true, false):
		var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		_check(w <= 148.0 * 0.78 + 0.5 and l.get_theme_font_size("font_size") >= 30, "seal line %s: %.0f wide" % [l.text, w])
	await _wait(0.3)
	_check(fx.chips.visible != still, "still=%s: seal chips" % still)
	await _wait(0.95)
	_check(fx.seal_box == null and not fx.chips.visible, "seal cleaned up")
	_check(is_zero_approx(r.ui.position.y), "plates back in place")
	fx.seal("Thắng", "")
	fx.seal_off()
	await _wait(0.25)
	_check(fx.seal_box == null, "skip removes the seal")
	await _free(r)
	_done += 1


func _banner(still: bool) -> void:
	var r := await _make()
	var fx: Node = r.get_meta("fx")
	fx.banner("An Dương Vương và thành Cổ Loa, một tiêu đề rất dài để thử co chữ", "Dòng mục tiêu dài. ".repeat(14))
	await _wait(0.3)
	var b: Rect2 = fx.band.get_global_rect()
	_check(b.position.y >= 150.0 and b.end.y <= 300.0 and is_equal_approx(b.size.x, 1280.0), "band rect %s" % b)
	_check(fx.sub_lbl.get_global_rect().end.y <= b.end.y and r.banner.get_global_rect().position.y >= b.position.y, "text inside the band")
	r.banner.visible = false
	_check(not fx.band.visible and not fx.sub_lbl.visible, "hiding run.banner hides the band")
	fx.banner("Đợt 1", "")
	await _wait(2.1)
	_check(not fx.band.visible and not r.banner.visible, "band leaves")
	await _free(r)
	_done += 1


func _boss(still: bool) -> void:
	var r := await _make()
	var fx: Node = r.get_meta("fx")
	r.hud_boss_name.text = "Hoằng Tháo"
	r.hud_boss.max_value = 400.0
	r.hud_boss.value = 400.0
	var kids: int = r.hud_boss.get_child_count()
	fx.boss_show(r.hud_boss, r.hud_boss_name)
	fx.boss_ticks(PackedFloat32Array([0.66, 0.33]))
	await _wait(0.45)
	_check(r.hud_boss.get_child_count() == kids, "nothing is added under the bar")
	_check(is_equal_approx(fx.lag.value, 400.0) and is_equal_approx(r.hud_boss.scale.x, 1.0), "bar filled in")
	r.hud_boss.value = 100.0
	fx.boss_hit()
	await process_frame
	_check(is_equal_approx(fx.lag.value, 100.0) == still, "still=%s: lag chunk after a hit (%.0f)" % [still, fx.lag.value])
	r.hud_boss.value = 0.0
	await _wait(2.6)
	_check(is_zero_approx(fx.lag.value), "lag bar arrived: %.1f" % fx.lag.value)
	await process_frame
	_check(not fx.is_processing(), "idle after the drain")
	_check(r.hud_boss.self_modulate == Color.WHITE, "hit flash over")
	fx.boss_phase(2)
	_check(fx._broken == 1, "first lozenge broken")
	fx.boss_guard(true)
	_check(fx.shield.visible, "guard shield")
	await _wait(0.4)
	fx.boss_hide()
	await _wait(0.25)
	for c: Control in [fx.plate, fx.lag, fx.deco, r.hud_boss, r.hud_boss_name]:
		_check(not c.visible, "%s hidden" % c.name)
	_check(is_equal_approx(r.hud_boss.modulate.a, 1.0), "bar ready for the next boss")
	fx.boss_show(r.hud_boss, r.hud_boss_name)
	r.hud_boss.visible = false
	_check(not fx.plate.visible, "plate follows the bar")
	fx.boss_show(r.hud_boss, r.hud_boss_name)
	fx.set_low(true)
	fx.banner("a", "b")
	fx.seal("a", "b")
	fx.hide_all()
	await process_frame
	for c: Control in [fx.plate, fx.band, fx.frame, fx.chips, r.hud_boss, r.banner]:
		_check(not c.visible, "hide_all leaves %s" % c.name)
	await _free(r)
	_done += 1


## Every boss name of the game, in both languages, at each layout: inside the dash clamp and never cut.
func _places() -> void:
	var title_font: Font = load("res://src/ui/ui.gd").title_font()  # the UI class cannot be named here: autoloads come later
	var names := {}
	for f in DirAccess.get_files_at("res://src/data/episodes"):
		if f.ends_with(".json"):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/" + f))
			if d is Dictionary:
				var n: Variant = ((d.get("mode", {}) as Dictionary).get("boss", {}) as Dictionary).get("name", {})
				if n is Dictionary:
					for v: Variant in n.values():
						names[str(v)] = true
	_check(names.size() > 10, "boss names found: %d" % names.size())
	for c: Array in [[Vector2i(1280, 720), false, false], [Vector2i(693, 390), true, false], [Vector2i(693, 390), true, true]]:
		root.size = c[0]
		save.d["km_touch_hand"] = "left" if c[2] else "right"
		var r := await _make(c[1])
		var fx: Node = r.get_meta("fx")
		var x0 := 340.0
		var x1 := 940.0
		if r.touch:
			var dash: Vector3 = r.touch.call("_btn", "dash")
			if dash.x > 640.0:
				x1 = minf(x1, dash.x - dash.z - 16.0)
			else:
				x0 = maxf(x0, dash.x + dash.z + 16.0)
		fx.boss_place(x0, x1)
		r.hud_boss_name.text = "x"
		r._show_boss_kind()
		var chip: Label = r.hud_boss_name.get_node("Kind")
		chip.text = "● Truyền thuyết"
		chip.visible = true
		chip.reset_size()
		fx.boss_show(r.hud_boss, r.hud_boss_name)
		await _wait(0.4)
		var grow := 16.0 if x1 - x0 > 599.0 else 0.0
		var p: Rect2 = fx.plate.get_global_rect()
		_check(p.position.x >= x0 - grow - 0.5 and p.end.x <= x1 + grow + 0.5, "%s plate %s outside %d..%d" % [c, p, x0, x1])
		_check(p.encloses(r.hud_boss.get_global_rect()) and p.encloses(r.hud_boss_name.get_global_rect()), "%s bar or name leaves the plate" % [c])
		for n: String in names:
			r.hud_boss_name.text = n
			fx.boss_fit()
			var fs: int = r.hud_boss_name.get_theme_font_size("font_size")
			var w := title_font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_check(w + chip.size.x + 12.0 <= r.hud_boss_name.size.x + 0.5, "%s name cut at %d: %s" % [c, fs, n])
			_check(p.encloses(chip.get_global_rect()), "%s chip leaves the plate: %s" % [c, n])
		print("%s plate %s, chip %s" % [c, p, chip.size])
		await _free(r)
		_done += 1
	root.size = Vector2i(1280, 720)
