extends RefCounted
## Pure helpers for the "Easy to see, easy to use" panel (src/ui/access_panel.gd). No scene, no Save access.
## WCAG 2.x contrast maths, the colour audit table of the main UI palette, a contrast-fixing colour function and the
## defaults of every setting the panel owns. Strings: src/data/ui/access_panel.json (prefix ac_).

const MIN_TEXT := 4.5   # WCAG AA, normal text
const MIN_LARGE := 3.0  # WCAG AA, large text (>= 24 px, or >= 19 px bold) and graphics
const PAPER := Color("f4e6c8")
const PAPER_DARK := Color("e6d2a5")
const PAPER_HOVER := Color("f0d890")
const INK := Color("3b2416")
const RED := Color("b8321f")
const INDIGO := Color("2b3a67")
const GOLD := Color("d9a12b")
const GREEN := Color("3f6b3a")
const OK_COL := Color("2f6b3a")
const BAD_COL := Color("a3281a")
const WARN_COL := Color("c88a12")
const PANEL_PAPER := Color("fbf3dd")

## Text size levels (percent) shared with src/core/access.gd (Save "text_scale").
const SIZE_LEVELS := [100, 115, 130]

## Settings this panel writes: save key -> default. "motion" / "shake" / "voice" are existing keys read elsewhere.
const DEFAULTS := {
	"text_scale": 100, "big_text": false, "high_contrast": false, "reduce_motion": false,
	"shake": true, "motion": true, "voice": true, "ac_labels": true,
}
## Kid mode = difficulty "easy" + auto_attack; off = "normal" + no auto attack.
const KID_DIFFICULTY := "easy"
const KID_OFF_DIFFICULTY := "normal"


# ---- WCAG contrast

static func _lin(v: float) -> float:
	return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)


## Relative luminance 0..1 (alpha ignored).
static func luminance(c: Color) -> float:
	return 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b)


## Colour c drawn over an opaque background (alpha blend).
static func over(c: Color, bg: Color) -> Color:
	return Color(bg.r + (c.r - bg.r) * c.a, bg.g + (c.g - bg.g) * c.a, bg.b + (c.b - bg.b) * c.a, 1.0)


## WCAG contrast ratio 1..21 of fg on bg; a translucent fg is blended onto bg first.
static func ratio(fg: Color, bg: Color) -> float:
	var f := over(fg, bg) if fg.a < 1.0 else fg
	var a := luminance(f)
	var b := luminance(bg)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


## The nearest colour to c (same hue, moved toward black on a light bg, toward white on a dark bg) that reaches
## `need` against bg. Opaque result. Returns c itself (opaque) when it already passes. Used by the high-contrast option:
## the UI applies it to any text colour:  label.color = AccessLogic.contrast_color(color, background).
static func contrast_color(c: Color, bg: Color = PAPER, need: float = MIN_TEXT) -> Color:
	var base := over(c, bg) if c.a < 1.0 else c
	if ratio(base, bg) >= need:
		return base
	var target := Color.BLACK if luminance(bg) > 0.18 else Color.WHITE
	var lo := 0.0
	var hi := 1.0
	for _i in 14:
		var mid := (lo + hi) * 0.5
		if ratio(base.lerp(target, mid), bg) >= need:
			hi = mid
		else:
			lo = mid
	return base.lerp(target, hi)


# ---- audit of the main UI palette (src/ui/ui.gd, src/core/access.gd)

## [where used, foreground, background, minimum needed]
static func pairs() -> Array:
	return [
		["body text: UI.INK on page paper", INK, PAPER, MIN_TEXT],
		["body text on plain panel (Access.plain_panel)", INK, PANEL_PAPER, MIN_TEXT],
		["secondary button: INK on PAPER_DARK", INK, PAPER_DARK, MIN_TEXT],
		["secondary button hover: INK on f0d890", INK, PAPER_HOVER, MIN_TEXT],
		["primary button: PAPER on RED", PAPER, RED, MIN_TEXT],
		["primary button hover: PAPER on RED lightened 12%", PAPER, RED.lightened(0.12), MIN_TEXT],
		["primary button pressed: PAPER on RED darkened 15%", PAPER, RED.darkened(0.15), MIN_TEXT],
		["pressed secondary button: INK on RED", INK, RED, MIN_TEXT],
		["headings / titles: RED on PAPER", RED, PAPER, MIN_LARGE],
		["RED used as small text on PAPER", RED, PAPER, MIN_TEXT],
		["INDIGO text on PAPER", INDIGO, PAPER, MIN_TEXT],
		["GREEN text on PAPER", GREEN, PAPER, MIN_TEXT],
		["GOLD text on PAPER (decor / stars only)", GOLD, PAPER, MIN_LARGE],
		["faded note text INK a=0.85 on PAPER", Color(INK, 0.85), PAPER, MIN_TEXT],
		["faded note text INK a=0.75 on PAPER", Color(INK, 0.75), PAPER, MIN_TEXT],
		["faded note text INK a=0.70 on PAPER", Color(INK, 0.70), PAPER, MIN_TEXT],
		["faded note text INK a=0.65 on PAPER", Color(INK, 0.65), PAPER, MIN_TEXT],
		["disabled button text INK a=0.4 on PAPER_DARK a=0.6", Color(INK, 0.4), over(Color(PAPER_DARK, 0.6), PAPER), MIN_LARGE],
		["right marker OK_COL on PAPER (shape also marks it)", OK_COL, PAPER, MIN_LARGE],
		["wrong marker BAD_COL on PAPER (shape also marks it)", BAD_COL, PAPER, MIN_LARGE],
		["careful marker WARN_COL on PAPER (shape also marks it)", WARN_COL, PAPER, MIN_LARGE],
		["HUD text: PAPER on HUD_BG 1c1412", PAPER, Color("1c1412"), MIN_TEXT],
	]


## Rows of the audit as {use, ratio, need, pass}.
static func audit() -> Array:
	var out: Array = []
	for p: Array in pairs():
		var r := ratio(p[1], p[2])
		out.append({"use": p[0], "ratio": r, "need": p[3], "pass": r >= float(p[3])})
	return out


## Only the failing rows of audit().
static func failures() -> Array:
	return audit().filter(func(r): return not r["pass"])


# ---- settings

## Value of every owned key after "Reset to defaults".
static func defaults() -> Dictionary:
	return DEFAULTS.duplicate()


## Clamp a text-size percent to a known level.
static func clean_scale(v: Variant) -> int:
	var s := int(v)
	return s if SIZE_LEVELS.has(s) else 100


## Index of the level for a percent (0..2).
static func level_of(pct: int) -> int:
	return maxi(0, SIZE_LEVELS.find(clean_scale(pct)))


## True when the settings differ from the defaults (kid mode is checked by the caller).
static func is_default(get_v: Callable) -> bool:
	for k: String in DEFAULTS:
		if get_v.call(k, DEFAULTS[k]) != DEFAULTS[k]:
			return false
	return true
