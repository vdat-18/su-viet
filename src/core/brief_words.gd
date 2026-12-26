extends RefCounted
## The few words said about a battle before it starts: the order (at most eight words) and one sentence of context.
## Static only, no class_name:   const Words := preload("res://src/core/brief_words.gd")
## An episode's "order" is {"vi", "en", "kind"}. "kind" is there when what the order names is a legend or was made up for
## the game ("legend" / "fiction"); whoever shows the order shows that label with it.

## Which sentence of the blurb is the context line, counted from 0; the first when not listed. It is the one about this
## battle, or the one that says the level stands for something else.
const CONTEXT_AT := {"ep01_hongbang": 1, "ep06_lynamde": 1, "ep11_bachdang938": 1, "ep13_lehoan981": 1,
	"ep14_lythaito1010": 1, "ep15_lythuongkiet1077": 1, "ep17_bachdang1288": 1, "ep17b_nhaho1400": 2,
	"ep18_lamson1418": 1, "ep19_lethanhtong": 1, "ep19b_trinhnguyen": 2, "ep19c_namtien": 2, "ep20_taysonraygam": 1,
	"ep21_quangtrung1789": 1, "ep21b_nhanguyen1802": 1, "ep22_phapxamluoc1858": 1, "ep23_yeunuoc_dautranh": 1,
	"ep23b_1930": 3, "ep24_cachmang1945": 2, "ep24b_khangchien1946": 3, "ep25b_1954_1973": 1, "ep26_thongnhat1975": 1,
	"ep26b_1976_1989": 2, "ep27_doimoi1986": 1}


## The order in the current language; an episode without one falls back to its longer goal.
static func order(ep: Dictionary) -> String:
	var short := Loc.pick(ep.get("order", ""))
	return short if short != "" else Loc.pick(ep.get("objective", ""))


## "legend", "fiction" or "" (nothing to label).
static func order_kind(ep: Dictionary) -> String:
	var o: Variant = ep.get("order", {})
	return str((o as Dictionary).get("kind", "")) if o is Dictionary else ""


## The sentence CONTEXT_AT picks from the blurb, in language `l` or the current one.
static func context(ep: Dictionary, l: String = "") -> String:
	var parts: Array[String] = []
	var text := Loc.pick(ep.get("blurb", ""), l)
	var from := 0
	for i in range(1, text.length()):
		if text[i] == " " and text[i - 1] in [".", "!", "?"]:
			parts.append(text.substr(from, i - from))
			from = i + 1
	parts.append(text.substr(from))
	return parts[clampi(int(CONTEXT_AT.get(str(ep.get("id", "")), 0)), 0, parts.size() - 1)]
