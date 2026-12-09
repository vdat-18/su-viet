extends RefCounted
## "Đời sống xưa" (everyday life): logic behind the cards and the "Which period?" quiz. Pure helpers.
## Data: src/data/daily_life.json (AI draft, check: true, see docs/research/daily_life.md).
## Save keys: dl_seen (Array of card ids opened), dl_best (best quiz score, 0-10).

const PATH := "res://src/data/daily_life.json"
const QUIZ_LEN := 10
const CHOICES := 3
const KINDS: Array[String] = ["true", "disputed", "fiction"]
## Words that would give the answer away; the quiz hides them from the question text.
const LEAKS := {
	"dongson": ["Đông Sơn", "Dong Son", "Hùng Vương", "Hung Kings"],
	"bacthuoc": ["Bắc thuộc", "Chinese rule", "Nhâm Diên", "Nham Dien"],
	"ngodinh": ["Hoa Lư", "Hoa Lu", "Đinh", "Dinh", "Lê Hoàn", "Le Hoan", "Ngô", "Tiền Lê"],
	"ly": ["Lý", "Ly"],
	"tran": ["Trần", "Tran"],
	"holeso": ["Hồ", "Ho", "Lê sơ", "Early Le", "Lê Thánh Tông", "Le Thanh Tong", "Thành nhà Hồ", "Minh đô hộ", "Ming rule"],
	"trinhnguyen": ["Trịnh", "Trinh", "Nguyễn", "Nguyen", "Hội An", "Hoi An", "Đàng Trong", "Đàng Ngoài", "Phố Hiến", "Pho Hien", "Kẻ Chợ", "Ke Cho"],
	"taysonnguyen": ["Tây Sơn", "Tay Son", "Nguyễn", "Nguyen", "Minh Mạng", "Minh Mang", "Phú Xuân", "Phu Xuan"],
	"thuocdia": ["thuộc địa", "colonial", "Pháp", "French", "Doumer", "Đông Dương", "Indochina"],
	"hiendai": ["bao cấp", "subsidy", "Đổi Mới", "Doi Moi", "Hà Nội"],
}


static func load_all() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


static func periods(d: Dictionary) -> Array:
	return d.get("periods", [])


static func cards(d: Dictionary) -> Array:
	return d.get("cards", [])


static func period(d: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in periods(d):
		if str(p["id"]) == id:
			return p
	return {}


static func card(d: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in cards(d):
		if str(c["id"]) == id:
			return c
	return {}


## The cards of one period, in theme order (food, clothing, house, work, school, travel).
static func cards_of(d: Dictionary, period_id: String) -> Array:
	var themes: Array = d.get("themes", [])
	var out: Array = []
	for c: Dictionary in cards(d):
		if str(c["p"]) == period_id:
			out.append(c)
	out.sort_custom(func(a, b): return themes.find(a["t"]) < themes.find(b["t"]))
	return out


static func text(c: Dictionary, lang: String) -> String:
	return str(c.get(lang, c.get("vi", "")))


static func now_text(c: Dictionary, lang: String) -> String:
	return str(c.get("now_" + lang, c.get("now_vi", "")))


## The question text of a quiz card: words that name the period are replaced by "...".
static func masked(c: Dictionary, lang: String) -> String:
	var s := text(c, lang)
	var words: Array = LEAKS.get(str(c["p"]), []).duplicate()
	words.sort_custom(func(a, b): return str(a).length() > str(b).length())
	for w in words:
		var re := RegEx.create_from_string("(?<![\\p{L}])%s(?![\\p{L}])" % RegEx.create_from_string("[.*+?()\\[\\]{}|\\\\^$]").sub(str(w), "\\$0", true))
		if re != null and re.is_valid():
			s = re.sub(s, "...", true)
	return s


## A card can be asked in the quiz when it carries real facts of its period (not a "no evidence" card).
static func quizzable(c: Dictionary) -> bool:
	return not bool(c.get("thin", false)) and str(c.get("kind", "")) != "fiction"


## 10 questions, one per period, in random order: [{card, options: [period ids], answer: index}].
static func quiz(d: Dictionary, rng: RandomNumberGenerator) -> Array:
	var ids: Array = periods(d).map(func(p): return str(p["id"]))
	var out: Array = []
	for pid: String in ids:
		var pool: Array = cards_of(d, pid).filter(func(c): return quizzable(c))
		if pool.is_empty():
			continue
		var c: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		var others: Array = ids.filter(func(i): return i != pid)
		var opts: Array = [pid]
		while opts.size() < CHOICES and not others.is_empty():
			opts.append(others.pop_at(rng.randi_range(0, others.size() - 1)))
		shuffle(opts, rng)
		out.append({"card": str(c["id"]), "options": opts, "answer": opts.find(pid)})
	shuffle(out, rng)
	return out.slice(0, QUIZ_LEN)


static func shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# ---- save (namespace dl_) -----------------------------------------------------------------------

static func seen(save: Object) -> Array:
	var v: Variant = save.call("get_v", "dl_seen", [])
	return v if v is Array else []


static func mark_seen(save: Object, id: String) -> bool:
	var s := seen(save)
	if s.has(id):
		return false
	s.append(id)
	save.call("set_v", "dl_seen", s)
	return true


static func best(save: Object) -> int:
	return int(save.call("get_v", "dl_best", 0))


## Stores the score when it beats the best one. Returns true on a new best.
static func record_score(save: Object, score: int) -> bool:
	if score > best(save):
		save.call("set_v", "dl_best", score)
		return true
	return false
