extends RefCounted
## Small copies of the pictures that many screens show at once (episode cards, the two quiz teachers), shrunk
## beforehand by tools/bake_thumbs.gd into one file. Without them every screen decoded the full picture, read it back
## from the graphics card and shrank it, which made the first visit of the maps stutter for seconds in a browser.
## A picture that is not in the file still works: its original is shrunk on the spot.

const FILE := "res://assets/art/thumbs/thumbs.res"  # its meta "pics": name -> WebP bytes
const CARD_W := 400      # width of the baked cards
const TEACHER_W := 448   # and of the baked portraits
const LARGE := 512       # width of a copy made on the spot, at least

static var _pics := {}
static var _read := false
static var _tex := {}  # "name@width" -> Texture2D


## The picture at `need` px wide or more (less when the original is smaller). A new Image each time, so the caller may
## edit it. Null when there is no such picture.
static func image(name: String, need: int) -> Image:
	var img := baked(name)
	if img != null and img.get_width() >= need:
		return img
	if ArtPack.away(name):
		return ArtPack.rough(name, need)
	var path := "res://assets/art/%s.webp" % name
	if not ResourceLoader.exists(path):
		return null
	var full: Texture2D = load(path)
	var raw: Image = full.get_image() if full != null else null
	if raw == null or raw.is_empty() or (raw.is_compressed() and raw.decompress() != OK):
		return null
	return shrink(raw, maxi(need, LARGE))


## The copy in the file, a new Image each time; null when there is none.
static func baked(name: String) -> Image:
	if not _read:
		_read = true
		if ResourceLoader.exists(FILE):
			_pics = load(FILE).get_meta("pics", {})
	var img := Image.new()
	return img if _pics.has(name) and img.load_webp_from_buffer(_pics[name]) == OK else null


static func shrink(img: Image, width: int) -> Image:
	if img.get_width() > width:
		img.resize(width, maxi(1, roundi(float(img.get_height()) * width / img.get_width())), Image.INTERPOLATE_BILINEAR)
	return img


## A texture at most `width` px wide, kept for the next screen that asks.
static func texture(name: String, width: int) -> Texture2D:
	var key := "%s@%d" % [name, width]
	if _tex.has(key):
		return _tex[key]
	if ArtPack.away(name):
		return ArtPack.stand_in(name, width)
	var img := image(name, width)
	if img == null:
		return null
	_tex[key] = ImageTexture.create_from_image(shrink(img, width))
	return _tex[key]
