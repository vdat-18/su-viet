extends RefCounted
## "Truyện tranh cho bé": the data behind the picture stories. Pure helpers: episodes are passed in.
## src/data/kid_stories.json: {episode id: [{beat: "intro2", vi, en, legend?}, ...]}. Each page takes its
## picture and (Vietnamese) recording from the story beat it was written from.

const PATH := "res://src/data/kid_stories.json"
const VO_DIR := "res://assets/audio/vo/"
const CHOICES := 3


static func load_all() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


## The story beat a page was written from, or {} when the reference is wrong.
static func beat(ep: Dictionary, ref: String) -> Dictionary:
	var part := ref.rstrip("0123456789")
	var num := ref.substr(part.length())
	var list: Array = ep.get(part, [])
	if not num.is_valid_int() or int(num) >= list.size():
		return {}
	return list[int(num)]


## [{art, text {vi,en}, legend, vo}] for one episode. vo is the beat's recording path (may not exist).
static func pages(stories: Dictionary, ep: Dictionary) -> Array:
	var id := str(ep.get("id", ""))
	var out: Array = []
	for p: Dictionary in stories.get(id, []):
		var ref := str(p.get("beat", ""))
		out.append({"art": str(beat(ep, ref).get("art", "")), "text": {"vi": p.get("vi", ""), "en": p.get("en", "")},
			"legend": bool(p.get("legend", false)), "vo": "%s%s_%s.mp3" % [VO_DIR, id, ref]})
	return out


## The closing question: one picture from this story among pictures from other stories.
## {options: [art keys], answer: index}
static func question(stories: Dictionary, episodes: Array, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var mine: Array = []
	var others: Array = []  # one list of pictures per other episode
	for ep: Dictionary in episodes:
		var arts := pages(stories, ep).map(func(p): return p["art"])
		if str(ep.get("id", "")) == id:
			mine = arts
		elif not arts.is_empty():
			others.append(arts)
	if mine.is_empty():
		return {}
	var right: String = mine[rng.randi_range(0, mine.size() - 1)]
	var options: Array = []
	while options.size() < CHOICES - 1 and not others.is_empty():
		var arts: Array = others.pop_at(rng.randi_range(0, others.size() - 1))
		var a: String = arts[rng.randi_range(0, arts.size() - 1)]
		if not mine.has(a) and not options.has(a):
			options.append(a)
	var at := rng.randi_range(0, options.size())
	options.insert(at, right)
	return {"options": options, "answer": at}
