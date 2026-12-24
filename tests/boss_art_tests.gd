extends SceneTree
## Headless tests for the code-drawn boss figures (src/game/boss_art.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/boss_art_tests.gd --quit-after 3000
## Set BOSS_ART_SHOT=<file.png> in a non-headless run to save a contact sheet (optional).

var _fail := 0
var _checks := 0


class FakeRun extends RefCounted:
	var ep := {}
	var boss = null


class Canvas extends Node2D:
	var art
	var unit
	var drew := false
	func _draw() -> void:
		drew = art.draw_boss(self, unit)


func check(ok: bool, msg: String) -> void:
	_checks += 1
	if not ok:
		_fail += 1
		print("FAIL  ", msg)


func _initialize() -> void:
	await process_frame
	var Art: GDScript = load("res://src/game/boss_art.gd")
	var art = Art.new()
	root.add_child(art)
	var data: Node = root.get_node("Data")
	var seen := {}
	for row in data.episodes:
		var id := str(row["id"])
		var mode: Dictionary = data.episode(id).get("mode", {})
		if not mode.has("boss"):
			continue
		seen[id] = true
		var name_vi := str(mode["boss"]["name"]["vi"])
		if str(mode.get("terrain", "water")) == "land":
			check(art.active(id), "land boss has a figure: " + id)
		elif art.active(id):
			check(art.is_hazard(id), "on water only non-people are redrawn: " + id)
		for word in ["Cơn", "Trận", "Cứ điểm", "Con hổ", "Hổ dữ", "Đàn", "Thủy Tinh"]:
			if name_vi.begins_with(word) and art.active(id):
				check(art.is_hazard(id), "hazard: %s %s" % [id, name_vi])
		for word in ["Tướng", "Thủ lĩnh", "Đầu lĩnh", "Tên đầu lĩnh", "Chỉ huy", "Thái thú"]:
			if name_vi.begins_with(word):
				check(not art.is_hazard(id), "commander is not a hazard: " + id)
	for id in Art.FIGURES:
		check(seen.has(id), "figure table names a real episode with a boss: " + id)
	check(not art.active("ep11_bachdang938") and not art.active("ep17_bachdang1288") and not art.active("nope"), "flagship fights keep their boats")

	var Unit: GDScript = load("res://src/game/unit.gd")
	var u = Unit.new()
	u.tex_h = 240.0
	u.shoot_rate = 2.6
	u.shoot_cd = 1.5
	check(Art.attack_amount(u) == 0.0, "idle")
	u.shoot_cd = 0.1
	check(Art.attack_amount(u) < 0.0, "draws back before a shot")
	u.shoot_cd = 2.55
	check(Art.attack_amount(u) > 0.0, "strikes after a shot")
	u.charge_t = 0.5
	check(Art.attack_amount(u) == 1.0, "strikes while charging")

	var run := FakeRun.new()
	var canvas := Canvas.new()
	canvas.art = art
	canvas.unit = u
	root.add_child(canvas)
	check(not art.draw_boss(canvas, u), "no run: nothing drawn")
	art.run = run
	for id in Art.FIGURES:
		run.ep = {"id": id}
		canvas.drew = false
		canvas.queue_redraw()
		await process_frame
		await process_frame
		check(canvas.drew, "draws " + id)
		var m: Dictionary = Art.figure(Art.FIGURES[id])
		check(Art.figure(Art.FIGURES[id])["body"] == m["body"], "cached " + id)
		var box: AABB = (m["body"] as ArrayMesh).get_aabb().merge((m["part"] as ArrayMesh).get_aabb())
		check(box.position.x >= -135.0 and box.end.x <= 135.0 and box.position.y >= -135.0 and box.end.y <= 125.0, "fits the boss box: %s %s" % [id, box])
	run.ep = {"id": "ep11_bachdang938"}
	check(not art.draw_boss(canvas, u), "boat bosses are left alone")

	var shot := OS.get_environment("BOSS_ART_SHOT")
	if shot != "":
		await _sheet(Art, shot)
	u.free()
	print("boss_art_tests: %d checks, %d failed" % [_checks, _fail])
	quit(1 if _fail > 0 else 0)


## All figures on one paper-coloured sheet, rendered off screen (needs a real renderer).
func _sheet(Art: GDScript, path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1500, 750)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.82, 0.74, 0.55)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var names := {}
	for id in Art.FIGURES:
		names[Art.FIGURES[id]] = true
	var i := 0
	for fig in names:
		var m: Dictionary = Art.figure(fig)
		for part in ["body", "part"]:
			var mi := MeshInstance2D.new()
			mi.mesh = m[part]
			mi.position = Vector2(150 + (i % 6) * 240, 130 + (i / 6) * 250)
			vp.add_child(mi)
		i += 1
	for f in 5:
		await process_frame
	var img := vp.get_texture().get_image()
	if img != null:
		img.save_png(path)
