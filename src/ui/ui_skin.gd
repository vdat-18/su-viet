extends RefCounted
## Baked SVG pieces of the UI kit: carved blocks, focus ring, sheet, icons, bands, seals (docs/ui/01-ui-kit.md 4.2).
## Every function returns null when a piece cannot be baked, so callers must keep a fallback.
## SCAFFOLD: the bodies are stubs (always null) until task T1 fills them in.

const BAKE := 2.0

static var _tex := {}  # string key -> ImageTexture


## Nine-patch over its own texture. Fields are exported so duplicate() keeps them.
class Nine extends StyleBox:
	@export var tex: Texture2D
	@export var region := Rect2()
	@export var ts := 1.0  # texture px per destination px
	@export var ml := 0.0  # margins in destination px
	@export var mt := 0.0
	@export var mr := 0.0
	@export var mb := 0.0
	@export var el := 0.0  # drawn this far outside the control
	@export var et := 0.0
	@export var er := 0.0
	@export var eb := 0.0

	func _draw(_ci: RID, _rect: Rect2) -> void:
		pass


## Carved block face. A new box per call over a cached texture; the caller sets content margins. band.a == 0: flat.
static func block(_face: Color, _band: Color, _key: Color = UI.INK, _kw: int = 3, _sunk := false, _hi := true, _gold_line := false) -> StyleBox:
	return null


## Focus ring: ink, gold, ink. `wrap_band`: also goes round the block's side band.
static func ring(_wrap_band := true) -> StyleBox:
	return null


## Paper sheet with the misregistered red plate; `plain` for high contrast / dyslexia mode.
static func sheet(_plain := false) -> StyleBox:
	return null


## Line icon; null for an unknown kind.
static func icon(_kind: String, _size: int, _color: Color) -> Texture2D:
	return null


static func coin(_size := 32) -> Texture2D:
	return null


static func check_box(_on: bool, _size := 28) -> Texture2D:
	return null


static func toggle(_on: bool) -> Texture2D:
	return null


## Horizontal ornament tile, `h` units high.
static func band(_kind: String, _color: Color, _h: int) -> Texture2D:
	return null


static func seal(_size: int, _color: Color) -> Texture2D:
	return null
