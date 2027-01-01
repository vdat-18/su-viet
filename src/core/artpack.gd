extends Node
## Web only: most pictures are not in index.pck, so the game starts sooner. tools/split_art.py moves them out of the
## exported pack into art_<episode>.<hash>.pck files and leaves in it: art_packs.json (which picture lies in which
## pack, and its size), art_tiny.bin (a 64 px copy of each) and data.zip (the .json files, compressed). The hash in a
## pack's name keeps the packs of two builds apart. In every other build none of these files exist, every picture is
## in the game, and this node does nothing.
##  - Fx.tex(name) of a picture that is not here yet gives a stand-in of the same size: the baked card (Thumbs) or the
##    tiny copy, blurred. Its pack is fetched and the real picture is put into the same texture, one per frame, so a
##    screen has nothing to do. One that made its own copy of a picture joins the group "art_listeners": art_ready(code),
##    called when the stand-ins of that pack are pictures.
##  - Packs are asked for by the open screen's episode (briefing, story, the chosen card on the timeline), by the pictures
##    on screen, and one ahead for the next lesson when nothing else is loading. Data saver: only for full-size pictures.
##  - The 3D view of the battles is such a pack as well ("view3d", src/view3d): fetch_view3d() before a battle in 3D.
## First in the autoload list: the other autoloads read their .json files when they start.

const VoicePack := preload("res://src/core/voicepack.gd")
const INDEX := "res://art_packs.json"
const TINY := "res://art_tiny.bin"
const DATA := "res://data.zip"
const GROUP := "art_listeners"
const DONE := "!"
const VIEW3D := "view3d"
const VIEW3D_WAIT := 45.0  # seconds under the cover, no more: then the battle opens in 2D
const VIEW3D_AGAIN_S := 1.5
const POLL_S := 0.5
const RETRY_S := 8.0
const TIMEOUT_S := 240.0
const AHEAD_S := 12.0     # after the start: the page itself is still being stored
const SMALL := 520        # up to this width a picture is a tile: not worth a download in data-saver mode
const ENOUGH := 0.75      # a baked card at least this share of the wanted width will do
const UNUSED_BUDGET := 32 * 1024 * 1024  # stand-ins nobody refers to: one drawn in a _draw() looks like that too

static var pics := {}     # name -> [width, height, first byte and length in art_tiny.bin, [pack codes]]
static var packs := {}    # code -> {name, bytes}

var loader: VoicePack.Loader
var _here := {}           # code -> true: pack mounted
var _out := {}            # "name@width" -> {name, tex, w, h, ask}: stand-ins on screen
var _fill: Array[String] = []  # keys of _out whose picture is here, then DONE + the pack's code
var _hint := ""           # episode code the open screen showed at the last look
var _wait := 0.0
var _age := 0.0


static func _static_init() -> void:
	if FileAccess.file_exists(DATA):
		ProjectSettings.load_resource_pack(DATA, false)
	if FileAccess.file_exists(INDEX):
		read_index(FileAccess.get_file_as_string(INDEX))


static func read_index(text: String) -> void:
	var d: Variant = JSON.parse_string(text)
	if d is Dictionary and int((d as Dictionary).get("version", 0)) == 1:
		pics = d["pics"]
		packs = d["packs"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	start(_fetch, func(path: String) -> bool: return ProjectSettings.load_resource_pack(path, false))


## `fetch` and `mount` as in VoicePack.Loader; tests pass their own.
func start(fetch: Callable, mount: Callable) -> void:
	set_process(not packs.is_empty())
	loader = VoicePack.Loader.new()
	loader.groups = packs
	loader.counted = false
	loader.retry_s = RETRY_S
	loader.fetch = fetch
	loader.mount = mount
	loader.on_ready = _on_pack


# ---------------------------------------------------------------- the 3D view
func view3d_away() -> bool:
	return packs.has(VIEW3D) and not _here.has(VIEW3D)


## Bring the scripts of the 3D battle; true as soon as they are here (at once, in a build that has them).
func fetch_view3d() -> bool:
	if loader.state_of(VIEW3D) == "failed":   # asked for again, perhaps with the network back
		loader.tries.erase(VIEW3D)
		loader.retry_at.erase(VIEW3D)
	var until := Time.get_ticks_msec() + int(VIEW3D_WAIT * 1000.0)
	while view3d_away():
		var s: String = loader.need(VIEW3D, true)
		if (s == "failed" and int(loader.tries.get(VIEW3D, 0)) >= loader.MAX_TRIES) or Time.get_ticks_msec() > until:
			return false
		if s == "failed":  # somebody is waiting under the cover: not the long pause of a download in the background
			await get_tree().create_timer(VIEW3D_AGAIN_S, true, false, true).timeout
			loader.retry_at.erase(VIEW3D)
		await get_tree().create_timer(0.1, true, false, true).timeout
	return true


# ---------------------------------------------------------------- questions of the screens
## Is there such a picture, here or still to come?
static func has(pic: String) -> bool:
	return pic != "" and (pics.has(pic) or ResourceLoader.exists("res://assets/art/%s.webp" % pic)
			or ResourceLoader.exists("res://assets/art/%s.png" % pic))


## Still to come: not in the game's own pack nor in one fetched so far.
func away(pic: String) -> bool:
	if not pics.has(pic):
		return false
	for c in pics[pic][4]:
		if _here.has(c):
			return false
	return true


## Is a stand-in what everybody should show? Also true for the moment between the arrival of the pack and the turn of this
## picture: a second texture of it would push out the one already drawn.
func due(pic: String, width: int = 0) -> bool:
	return away(pic) or (not _out.is_empty() and _out.has("%s@%d" % [pic, width]))


## The texture to show until the picture is here, and that becomes the picture then. `width` 0 = full size.
func stand_in(pic: String, width: int = 0) -> Texture2D:
	var p: Array = pics[pic]
	var w := int(p[0]) if width <= 0 else mini(width, int(p[0]))
	var key := "%s@%d" % [pic, width]
	if not _out.has(key):
		var h := maxi(1, roundi(float(p[1]) * w / float(p[0])))
		var baked: Image = load("res://src/ui/thumbs.gd").baked(pic)
		var will_do := baked != null and baked.get_width() >= w * ENOUGH
		var tex := ImageTexture.create_from_image(enlarge(baked if baked != null else tiny(pic), w, h))
		_out[key] = {"name": pic, "tex": tex, "w": w, "h": h, "width": width, "will_do": will_do}
	else:
		var e: Dictionary = _out[key]
		_out.erase(key)  # re-insert: the first key is the oldest
		_out[key] = e
	if _asks(_out[key]):
		loader.need(_pack_of(pic), true)
	return _out[key]["tex"]


## An image of a picture that is away, at `w` px: for screens that work on a copy.
func rough(pic: String, w: int) -> Image:
	var p: Array = pics[pic]
	var baked: Image = load("res://src/ui/thumbs.gd").baked(pic)
	if w > SMALL or not _saving():
		loader.need(_pack_of(pic), true)
	return enlarge(baked if baked != null else tiny(pic), w, maxi(1, roundi(float(p[1]) * w / float(p[0]))))


static func tiny(pic: String) -> Image:
	var img := Image.new()
	var f := FileAccess.open(TINY, FileAccess.READ)
	if f != null and int(pics[pic][3]) > 0:
		f.seek(int(pics[pic][2]))
		img.load_webp_from_buffer(f.get_buffer(int(pics[pic][3])))
	if img.is_empty():
		img = Image.create(3, 2, false, Image.FORMAT_RGB8)
		img.fill(Color("8a7a60"))
	return img


## In two steps: a smooth one to a middle size, then a quick one. Straight up from 64 px shows a grid.
static func enlarge(img: Image, w: int, h: int) -> Image:
	if img.get_width() * 4 < w:
		img.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_CUBIC)
	if img.get_width() != w or img.get_height() != h:
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return img


# ---------------------------------------------------------------- fetching
func _process(delta: float) -> void:
	_age += delta
	_wait -= delta
	if not _fill.is_empty():
		_fill_one(_fill.pop_front())
	elif _wait <= 0.0:
		_wait = POLL_S
		_poll()


func _poll() -> void:
	loader.tick(Time.get_ticks_msec() / 1000.0)
	_drop_unused()
	for key: String in _out:
		if _asks(_out[key]):
			loader.need(_pack_of(_out[key]["name"]))
	var scene := _scene()
	var code := _episode_of(scene)
	var stays := code == _hint
	_hint = code
	if _saving():
		return
	if code != "" and stays:  # looked at for a moment, not only passed by
		loader.need(code)
	if _age > AHEAD_S and loader.active == "" and loader.queue.is_empty() and not _in_battle(scene):
		loader.need(_next_pack())


## The open screen, or the one being built: it asks for its pictures before main.gd calls it `current`.
static func _scene() -> Object:
	if Fx.main == null:
		return null
	var now: Variant = Fx.main.get("current")
	var holder: Variant = Fx.main.get("holder")
	if not is_instance_valid(now) and holder is Node and (holder as Node).get_child_count() > 0:
		return (holder as Node).get_child(-1)
	return now if is_instance_valid(now) else null


static func _in_battle(scene: Object) -> bool:
	return scene is Node and str((scene.get_script() as Script).resource_path).begins_with("res://src/game/")


## The episode the open screen is about: the chosen card of the timeline, else as for the narration.
static func _episode_of(scene: Object) -> String:
	if scene == null or not is_instance_valid(scene):
		return ""
	var chosen: Variant = scene.get("_selected")
	if chosen is String and (chosen as String).begins_with("ep"):
		return VoicePack.code_of(chosen)
	if chosen is int and scene.get("_nodes") is Array and int(chosen) >= 0 and int(chosen) < Data.episodes.size():  # journey.gd
		return VoicePack.code_of(str(Data.episodes[int(chosen)]["id"]))
	var codes := VoicePack.episodes_of_scene(scene)
	return codes[0] if not codes.is_empty() else ""


## The pack of the next lesson (or of the one after it, when the next has none of its own); "" = it is here.
func _next_pack() -> String:
	var ep: Dictionary = Data.next_episode()
	for i in 2:
		var code := VoicePack.code_of(str(ep.get("id", "")))
		if packs.has(code):
			return code if loader.state_of(code) == "idle" else ""
		ep = Data.next_episode(str(ep.get("id", "")))
	return ""


## Data saver or a slow network (the same rule as for the narration, whatever the wish for a voice).
func _saving() -> bool:
	return DataSaver.decide_skip_voice(DataSaver.mode(), true, DataSaver.is_save_data(), DataSaver.is_slow_network())


## A picture drawn by hand has no owner to ask, and without its texture it turns white: only the oldest ones beyond the
## budget go.
func _drop_unused() -> void:
	var keys := _out.keys()
	keys.reverse()
	var total := 0
	for key: String in keys:
		if not _held(_out[key]):
			total += int(_out[key]["w"]) * int(_out[key]["h"]) * 3
			if total > UNUSED_BUDGET:
				_out.erase(key)


## Does anyone but this list still use the stand-in?
static func _held(e: Dictionary) -> bool:
	var t: Texture2D = e["tex"]
	return t.get_reference_count() > 2  # the entry + this variable


func _asks(e: Dictionary) -> bool:
	return not bool(e["will_do"]) and not (int(e["w"]) <= SMALL and _saving())


## A picture can lie in several packs: one already on its way, then the open episode's, then the first that
## has not failed for good.
func _pack_of(pic: String) -> String:
	var codes: Array = pics[pic][4]
	for c: String in codes:
		if loader.state_of(c) == "loading" or loader.state_of(c) == "queued":
			return c
	var open: Array = codes.filter(func(c: String) -> bool: return int(loader.tries.get(c, 0)) < loader.MAX_TRIES)
	if open.is_empty():
		return str(codes[0])
	var here := _episode_of(_scene())
	return here if open.has(here) else str(open[0])


func _fetch(file: String, done: Callable) -> void:
	var http := HTTPRequest.new()
	var path := "/tmp/" + file
	http.accept_gzip = false  # the browser has already unpacked the response
	http.timeout = TIMEOUT_S
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		done.call(result == HTTPRequest.RESULT_SUCCESS and code == 200 and VoicePack.keep(path, body), path))
	var url := str(JavaScriptBridge.eval("new URL('%s', window.location.href).href" % file, true)) if OS.has_feature("web") else ""
	if url == "" or http.request(url) != OK:
		http.queue_free()
		done.call(false, path)


# ---------------------------------------------------------------- the picture is here
func _on_pack(code: String) -> void:
	_here[code] = true
	for key: String in _out:
		if (pics[_out[key]["name"]][4] as Array).has(code) and not _fill.has(key):
			_fill.append(key)
	_fill.append(DONE + code)


func _fill_one(key: String) -> void:
	if key.begins_with(DONE):
		get_tree().call_group(GROUP, "art_ready", key.trim_prefix(DONE))
		return
	var e: Dictionary = _out.get(key, {})
	_out.erase(key)
	if e.is_empty():
		return
	var img := picture(e["name"])
	if img != null:
		if img.get_width() != int(e["w"]) or img.get_height() != int(e["h"]):
			img.resize(int(e["w"]), int(e["h"]), Image.INTERPOLATE_BILINEAR)
		(e["tex"] as ImageTexture).set_image(img)
	Fx.keep(e["name"], int(e["width"]), e["tex"])


## The picture as an Image straight from its imported file (header, then a WebP). Loading it as a texture and asking that
## for its image would send it to the graphics card and wait for it to come back.
static func picture(pic: String) -> Image:
	for ext: String in ["webp", "png"]:
		var path := "res://assets/art/%s.%s" % [pic, ext]
		var cfg := ConfigFile.new()
		if cfg.load(path + ".import") != OK:
			continue
		var bytes := FileAccess.get_file_as_bytes(str(cfg.get_value("remap", "path", "")))
		if bytes.size() > 56 and bytes.slice(0, 4).get_string_from_ascii() == "GST2" and bytes.slice(56, 60).get_string_from_ascii() == "RIFF":
			var img := Image.new()
			if img.load_webp_from_buffer(bytes.slice(56, 56 + bytes.decode_u32(52))) == OK:
				return img
		var tex := load(path) as Texture2D
		var back := tex.get_image() if tex != null else null
		if back != null and (not back.is_compressed() or back.decompress() == OK):
			return back
	return null
