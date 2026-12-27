extends SceneTree
## Headless tests for the picture packs of the web build (src/core/artpack.gd): what screens get while a picture is still
## to come, and that it turns into the picture. No network: the "packs" only say that a file of the project may be used.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/art_pack_tests.gd --quit-after 3000
## The split itself (every picture in the core or in a pack) is checked in python: tests/art_split_tests.py.

const BEAT := "ep13_lehoan981_b1"
const CARD := "ep13_lehoan981_card"
const FACE := "p_le_hoan"

var _ok := 0
var _bad := 0
var A: Node
var fx: Node
var asked: Array = []      # [file, done] of every fetch
var mounts := true


func check(ok: bool, what: String) -> void:
	_ok += int(ok)
	_bad += int(not ok)
	if not ok:
		print("FAIL  " + what)


func _initialize() -> void:
	await process_frame
	A = root.get_node("ArtPack")
	fx = root.get_node("Fx")
	check(A.pics.is_empty() and not A.is_processing(), "outside the web build there is no index and no work")
	check(not A.away(BEAT) and A.has(BEAT) and not A.has("no_such_picture") and not A.has(""), "has / away without an index")
	root.get_node("Save").d["ds_mode"] = "off"
	_reset()

	var beat: Texture2D = fx.tex(BEAT)
	check(beat is ImageTexture and beat.get_size() == Vector2(1024, 683), "a stand-in has the size of the picture")
	check(fx.tex(BEAT) == beat, "the same stand-in for everyone")
	check(asked.size() == 1 and asked[0][0] == "art_ep13.0000abcd.pck", "its pack is asked for at once, once: %s" % str(asked))
	check(fx.tex("no_such_picture") == null, "a name that is no picture stays null")
	var tile: Texture2D = fx.tex_thumb(BEAT, 440)
	check(tile.get_width() == 440, "a tile's stand-in has the tile's width")
	var card: Texture2D = load("res://src/ui/thumbs.gd").texture(CARD, 400)
	check(card != null and card.get_width() == 400, "a baked card needs no pack")
	var face: Texture2D = fx.tex(FACE)
	check(face != null and A.loader.state_of("people") == "queued", "a portrait waits for the portraits")
	fx.tex_thumb("ep14_lythaito1010_b1", 440)  # nobody keeps it
	check(A.loader.state_of("ep14") == "queued" and A.loader.queue[0] == "ep14", "the newest wish goes first")
	var rid := beat.get_rid()
	var changes := [0]
	beat.changed.connect(func(): changes[0] += 1)
	_deliver(true)
	check(not A.away(BEAT) and A.away(FACE), "one pack here, the other not")
	for i in 6:
		await process_frame
	check(beat.get_rid() == rid and beat.get_size() == Vector2(1024, 683), "same texture, same size")
	check(changes[0] == 1, "the picture was put into the stand-in once (%d)" % changes[0])  # headless keeps no pixels to compare
	check(fx.tex(BEAT) == beat and fx.tex_thumb(BEAT, 440) == tile, "and is kept in the cache")
	check(not A._out.has("%s@0" % BEAT), "nothing waits for it any more")

	# a failed pack: tried again a few times, then left alone; the stand-in stays
	mounts = false
	for i in 12:
		if A.loader.active == "":
			A.loader.tick(1000.0 * i)
			A.loader.need("people")
		if A.loader.active != "":
			_deliver(false)
	var tries := asked.filter(func(a): return str(a[0]).begins_with("art_people")).size()
	check(tries == A.loader.MAX_TRIES, "a missing pack is tried %d times (%d)" % [A.loader.MAX_TRIES, tries])
	check(fx.tex(FACE) == face and face.get_width() == 640, "the stand-in stays when the pack never comes")

	# nobody shows it: the entry goes
	_reset()
	fx.tex(BEAT)
	check(A._out.size() == 1, "one stand-in is out")
	A._poll()
	check(A._out.is_empty(), "a stand-in nobody holds is dropped")

	# data saver: tiles are not worth a download, the picture on the whole screen is
	root.get_node("Save").d["ds_mode"] = "on"
	_reset()
	var small: Texture2D = fx.tex_thumb(BEAT, 440)
	check(small != null and asked.is_empty(), "data saver: no download for a tile")
	A._age = 100.0
	A._poll()
	check(asked.is_empty(), "data saver: nothing ahead")
	var full: Texture2D = fx.tex(BEAT)
	check(full != null and asked.size() == 1, "data saver: the picture on the page is fetched")

	# ahead: the next lesson's pack, when nothing else is loading
	root.get_node("Save").d["ds_mode"] = "off"
	_reset()
	A._age = 100.0
	A._poll()
	check(asked.size() == 1 and str(asked[0][0]).begins_with("art_ep01"), "the pack of the next lesson comes ahead: %s" % str(asked))

	var scene := Hint.new()
	scene._selected = "ep13_lehoan981"
	check(A._episode_of(scene) == "ep13", "the chosen card on the timeline names the episode")
	scene._selected = ""
	scene.args = {"episode": "ep14_lythaito1010"}
	check(A._episode_of(scene) == "ep14", "so does the briefing")
	scene.free()

	for n in ["title", "spr_player", "p_ong_su"]:
		check(A.picture(n) != null, "picture() reads " + n)
	check(_differ(A.picture("title"), (load("res://assets/art/title.webp") as Texture2D).get_image()) < 0.001, "picture() is the imported picture")
	for n in [BEAT, FACE]:
		check(_differ(A.picture(n), (load("res://assets/art/%s.webp" % n) as Texture2D).get_image()) < 0.001, "picture() of " + n)
	print("%d ok, %d fail" % [_ok, _bad])
	quit(0 if _bad == 0 else 1)


class Hint extends Node:
	var _selected := ""
	var args := {}


func _reset() -> void:
	asked = []
	mounts = true
	fx._tex.clear()
	fx._thumbs.clear()
	fx._missing.clear()
	A._out.clear()
	A._fill.clear()
	A._here.clear()
	A.packs = {"ep01": _pack("ep01"), "ep13": _pack("ep13"), "ep14": _pack("ep14"), "people": _pack("people")}
	A.pics = {BEAT: [1024, 683, 0, 0, ["ep13"]], CARD: [1024, 683, 0, 0, ["ep13"]], FACE: [640, 640, 0, 0, ["people"]],
		"ep14_lythaito1010_b1": [1024, 683, 0, 0, ["ep14"]]}
	A.start(func(file: String, done: Callable): asked.append([file, done]), func(_p: String) -> bool: return mounts)
	A.set_process(true)


func _pack(code: String) -> Dictionary:
	return {"name": "art_%s.0000abcd.pck" % code, "bytes": 1000}


## The newest fetch ends.
func _deliver(ok: bool) -> void:
	(asked.back()[1] as Callable).call(ok, "/tmp/x")


## Mean difference per channel, 0..1, on a small copy.
func _differ(a: Image, b: Image) -> float:
	var x := a.duplicate() as Image
	var y := b.duplicate() as Image
	for i: Image in [x, y]:
		i.convert(Image.FORMAT_RGB8)
		i.resize(48, 32, Image.INTERPOLATE_BILINEAR)
	var p := x.get_data()
	var q := y.get_data()
	var d := 0.0
	for i in p.size():
		d += absf(p[i] - q[i])
	return d / p.size() / 255.0
