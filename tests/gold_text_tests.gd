extends SceneTree
## UI.GOLD_TEXT is the gold used for TEXT on paper: contrast >= 4.5:1 on PAPER and PAPER_DARK, still gold-hued.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/gold_text_tests.gd --quit-after 3000

const MIN_RATIO := 4.5
var _fail := 0
var _pass := 0


func _lum(c: Color) -> float:
	var ch: Array[float] = []
	for v: float in [c.r, c.g, c.b]:
		ch.append(v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2]


func _ratio(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
		print("PASS  " + what)
	else:
		_fail += 1
		print("FAIL  " + what)


func _initialize() -> void:
	var UI: GDScript = load("res://src/ui/ui.gd")
	await process_frame
	var g: Color = UI.GOLD_TEXT
	var r1 := _ratio(g, UI.PAPER)
	var r2 := _ratio(g, UI.PAPER_DARK)
	print("GOLD_TEXT contrast: PAPER %.2f, PAPER_DARK %.2f (old GOLD: %.2f / %.2f)" % [r1, r2, _ratio(UI.GOLD, UI.PAPER), _ratio(UI.GOLD, UI.PAPER_DARK)])
	_check(r1 >= MIN_RATIO, "GOLD_TEXT on PAPER >= 4.5 (%.2f)" % r1)
	_check(r2 >= MIN_RATIO, "GOLD_TEXT on PAPER_DARK >= 4.5 (%.2f)" % r2)
	_check(absf(g.h - UI.GOLD.h) < 0.03, "GOLD_TEXT keeps the gold hue")
	_check(g != UI.GOLD and _lum(g) < _lum(UI.GOLD), "GOLD_TEXT is darker than GOLD")
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
