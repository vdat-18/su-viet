extends RefCounted
## Colour-blind friendly palette option. Preload this file; it has no class_name.
## Save key: pal_mode = "default" | "deuteranopia" | "tritanopia" (default "default": nothing changes).
##   "deuteranopia" is also the pick for protanopia (red-green confusion): Okabe-Ito blue / vermillion / yellow.
##   "tritanopia" (blue-yellow confusion): Okabe-Ito bluish green / vermillion / yellow.
## Screens ask:  Palette.color("ok" | "bad" | "warn" | "ally" | "enemy")  and may add alpha with Color(c, a).
## The default mode returns exactly the colours the game always used.
## Pure helpers (tested): contrast_ratio, simulate (Machado 2009, severity 1.0), delta_e (CIE76 after simulation),
## pair_delta, min_pair_delta.
## Strings: src/data/ui/palette.json (pal_). The selector row lives in the accessibility panel.

const MODES := ["default", "deuteranopia", "tritanopia"]
const DEFAULT_MODE := "default"
const ROLES := ["ok", "bad", "warn", "ally", "enemy"]
## Pairs that must stay apart under every simulated deficiency.
const PAIRS := [["ok", "bad"], ["ally", "enemy"], ["ok", "warn"], ["bad", "warn"]]
const DEFICIENCIES := ["protanopia", "deuteranopia", "tritanopia"]
## Minimum CIE76 difference after simulation for the colour-blind palettes (a just-noticeable difference is ~2.3).
const MIN_DELTA := 30.0
## Minimum WCAG contrast of a role colour against the symbol drawn on it (marks and rings use these).
const MIN_CONTRAST := 3.0
const PALE := Color("f4e6c8")  # tick / cross drawn on ok / bad fills
const INK := Color("2b1d14")   # outline, and the bar on a warn fill

const TABLE := {
	# Exactly the colours used before this option existed (marks in access.gd, ally / enemy rings in army.gd).
	"default": {
		"ok": "2f6b3a", "bad": "a3281a", "warn": "c88a12", "ally": "4df259", "enemy": "ff6633",
	},
	# Okabe-Ito: blue, vermillion, yellow, sky blue.
	"deuteranopia": {
		"ok": "0072b2", "bad": "d55e00", "warn": "f0e442", "ally": "56b4e9", "enemy": "d55e00",
	},
	# Okabe-Ito: bluish green (darkened for the pale tick), vermillion, yellow.
	"tritanopia": {
		"ok": "008a63", "bad": "d55e00", "warn": "f0e442", "ally": "008a63", "enemy": "d55e00",
	},
}

## Machado, Oliveira, Fernandes 2009, severity 1.0, applied to linear RGB.
const _MATRIX := {
	"protanopia": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
	"deuteranopia": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
	"tritanopia": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}


# ---- setting

static func clean_mode(v: Variant) -> String:
	var s := str(v)
	return s if MODES.has(s) else DEFAULT_MODE


static func mode() -> String:
	return clean_mode(Save.get_v("pal_mode", DEFAULT_MODE))


static func set_mode(m: String) -> void:
	Save.set_v("pal_mode", clean_mode(m))


## Colour for a role in the chosen mode. Unknown role: ink (never null).
static func color(role: String) -> Color:
	return color_for(mode(), role)


static func color_for(m: String, role: String) -> Color:
	var t: Dictionary = TABLE[clean_mode(m)]
	return Color(str(t.get(role, "2b1d14")))


# ---- contrast (WCAG 2.x)

static func _lin(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)


static func _gamma(c: float) -> float:
	c = clampf(c, 0.0, 1.0)
	return 12.92 * c if c <= 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055


static func luminance(c: Color) -> float:
	return 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b)


## WCAG contrast ratio, 1.0 (same) to 21.0 (black on white).
static func contrast_ratio(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


# ---- colour-vision simulation

## The colour as a person with the given deficiency ("protanopia", "deuteranopia", "tritanopia") sees it.
static func simulate(c: Color, deficiency: String) -> Color:
	if not _MATRIX.has(deficiency):
		return c
	var m: Array = _MATRIX[deficiency]
	var l := [_lin(c.r), _lin(c.g), _lin(c.b)]
	var o: Array = []
	for i in 3:
		var row: Array = m[i]
		o.append(_gamma(row[0] * l[0] + row[1] * l[1] + row[2] * l[2]))
	return Color(o[0], o[1], o[2], c.a)


static func _lab(c: Color) -> Vector3:
	var r := _lin(c.r)
	var g := _lin(c.g)
	var b := _lin(c.b)
	var x := (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	var y := 0.2126 * r + 0.7152 * g + 0.0722 * b
	var z := (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	var fx := _f(x)
	var fy := _f(y)
	var fz := _f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


## CIE76 colour difference of two colours as seen with the given deficiency ("" or "normal" = normal vision).
static func delta_e(a: Color, b: Color, deficiency: String = "") -> float:
	return _lab(simulate(a, deficiency)).distance_to(_lab(simulate(b, deficiency)))


## Difference of two roles of a mode under one deficiency.
static func pair_delta(m: String, role_a: String, role_b: String, deficiency: String = "") -> float:
	return delta_e(color_for(m, role_a), color_for(m, role_b), deficiency)


## Smallest difference over all PAIRS and all three deficiencies (the number the tests hold above MIN_DELTA).
static func min_pair_delta(m: String) -> float:
	var worst := INF
	for d: String in DEFICIENCIES:
		for p: Array in PAIRS:
			worst = minf(worst, pair_delta(m, p[0], p[1], d))
	return worst


## The role colour in a colour-blind mode, or `legacy` (the literal the screen always used) in the default mode.
## Screens whose old colour differs slightly from the table default call this so the default look never changes.
static func pick(role: String, legacy: Color) -> Color:
	var m := mode()
	return legacy if m == DEFAULT_MODE else color_for(m, role)


## Pale answer-box fill: `legacy` in the default mode, else the role colour washed towards white.
static func pale(role: String, legacy: Color) -> Color:
	var m := mode()
	return legacy if m == DEFAULT_MODE else color_for(m, role).lerp(Color.WHITE, 0.78)


## Symbol drawn on a role colour: tick / cross are pale, the warning bar is ink.
static func symbol_color(role: String) -> Color:
	return INK if role == "warn" else PALE


## Minimum WCAG contrast of a role colour used as TEXT on the paper panel.
const TEXT_CONTRAST := 4.5


## Role colour for text on the light paper panel (PALE). The default mode returns the colour the game always
## used (except warn, darkened to read as text); the colour-blind modes get the role colour darkened towards ink until it reads at TEXT_CONTRAST
## (the bright Okabe-Ito yellow of "warn" is ~1.05:1 on paper otherwise).
static func text_color(role: String) -> Color:
	return text_color_for(mode(), role)


static func text_color_for(m: String, role: String) -> Color:
	var c := color_for(m, role)
	# default mode keeps every old colour as TEXT except warn (amber c88a12 is ~2.6:1 on paper): it darkens like the other modes
	if clean_mode(m) == DEFAULT_MODE and role != "warn":
		return c
	var t := 0.0
	while contrast_ratio(c.lerp(INK, t), PALE) < TEXT_CONTRAST and t < 1.0:
		t += 0.05
	return c.lerp(INK, minf(t, 1.0))
