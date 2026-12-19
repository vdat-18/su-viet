extends RefCounted
## Pure logic for "Chuyen ke truoc gio ngu" (bedtime story playlists). No nodes, no Save, no audio.
## A track is {ep: episode id, kind: "intro"|"outro", i: beat index}; the text/voice is the game's existing narration.

const COLLECTIONS: Array = [
	{"id": "dung_nuoc", "eps": ["ep00_tiensu_dongson", "ep01_hongbang", "ep02_aduongvuong", "ep03_trieuda"]},
	{"id": "hai_ba", "eps": ["ep04_haibatrung", "ep05_batrieu", "ep06_lynamde", "ep07_maithucloan_phunghung"]},
	{"id": "ngoai_xam", "eps": ["ep08_khuc", "ep10_duongdinhnghe931", "ep11_bachdang938", "ep12_dinhbolinh", "ep13_lehoan981"]},
	{"id": "ly_tran", "eps": ["ep14_lythaito1010", "ep15_lythuongkiet1077", "ep16_diephong_mongnguyen", "ep17_bachdang1288"]},
	{"id": "le_tay_son", "eps": ["ep17b_nhaho1400", "ep18_lamson1418", "ep19_lethanhtong", "ep19b_trinhnguyen", "ep19c_namtien", "ep20_taysonraygam", "ep21_quangtrung1789"]},
	{"id": "can_hien_dai", "eps": ["ep21b_nhanguyen1802", "ep22_phapxamluoc1858", "ep23a_yenthe", "ep23_yeunuoc_dautranh", "ep23b_1930", "ep24_cachmang1945", "ep24b_khangchien1946", "ep25_dienbienphu1954", "ep25b_1954_1973", "ep26_thongnhat1975", "ep26b_1976_1989", "ep27_doimoi1986"]},
]

## Sleep timer choices in minutes; 0 = until the collection ends.
const TIMERS: Array[int] = [15, 30, 60, 0]
const FADE_SECONDS := 60.0
const DIM_SECONDS := 600.0     # the screen reaches its darkest after 10 minutes of listening
const DIM_MAX := 0.7
const READ_CPS := 13.0
const READ_MIN := 4.0
const READ_PAD := 1.5
const GAP := 1.2


static func collection(id: String) -> Dictionary:
	for c: Dictionary in COLLECTIONS:
		if c["id"] == id:
			return c
	return {}


static func collection_ids() -> Array:
	var out: Array = []
	for c: Dictionary in COLLECTIONS:
		out.append(c["id"])
	return out


## episodes: Array of episode dictionaries (Data.episodes). Episodes that do not exist are skipped.
static func build(coll_id: String, episodes: Array) -> Array:
	var by_id := {}
	for ep: Dictionary in episodes:
		by_id[str(ep.get("id", ""))] = ep
	var out: Array = []
	for id: String in collection(coll_id).get("eps", []):
		if not by_id.has(id):
			continue
		var ep: Dictionary = by_id[id]
		for kind in ["intro", "outro"]:
			var arr: Array = ep.get(kind, [])
			for i in arr.size():
				out.append({"ep": id, "kind": kind, "i": i, "of": arr.size()})
	return out


## Seconds a part takes when read without a recording.
static func read_seconds(text_len: int) -> float:
	return maxf(READ_MIN, float(text_len) / READ_CPS + READ_PAD)


## Volume (0..1) for the sleep fade: full until `fade` seconds remain, then falls to silence.
## left < 0 means no timer is running (full volume).
static func fade_gain(left: float, fade: float = FADE_SECONDS) -> float:
	if left < 0.0:
		return 1.0
	if left <= 0.0:
		return 0.0
	if left >= fade:
		return 1.0
	var k := left / fade
	return k * k


## Alpha of the dark veil after `elapsed` seconds of listening: gentle, never fully black.
static func dim_alpha(elapsed: float) -> float:
	return clampf(elapsed / DIM_SECONDS, 0.0, 1.0) * DIM_MAX


## Seconds a timer choice lasts; -1 for "until the collection ends".
static func timer_seconds(minutes: int) -> float:
	return -1.0 if minutes <= 0 else minutes * 60.0


static func clock(seconds: float) -> String:
	var s := maxi(0, int(ceil(seconds)))
	return "%d:%02d" % [s / 60, s % 60]


## Saved listening position {playlist, index}; index is the last track heard.
static func encode_pos(coll_id: String, index: int) -> Dictionary:
	return {"playlist": coll_id, "index": maxi(index, 0)}


## Returns {playlist, index} that is valid for a playlist of `length` tracks, or {} when nothing usable was saved.
static func decode_pos(v: Variant, length_of: Callable) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var id := str((v as Dictionary).get("playlist", ""))
	if collection(id).is_empty():
		return {}
	var n: int = int(length_of.call(id))
	if n <= 0:
		return {}
	var idx := clampi(int((v as Dictionary).get("index", 0)), 0, n - 1)
	return {"playlist": id, "index": idx}
