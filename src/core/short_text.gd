extends RefCounted
## Cuts a longer explanation to what is shown at first sight; the whole text stays behind "Read more".

const MIN_WORDS := 4  # "Đúng vậy." alone says nothing
## Words that tell legend, tradition, dispute or fiction from fact: a text is never cut in front of the first of them.
const LABELS := ["truyền thuyết", "huyền thoại", "tương truyền", "truyền thống", "theo truyền", "dã sử", "hư cấu", "giai thoại",
	"tranh cãi", "tranh luận", "chưa rõ", "chưa chắc", "chưa thống nhất", "tùy sách", "không thống nhất", "giả thuyết", "có sách", "khác nhau", "ước tính", "không phải", "không có thật",
	"được bàn", "không nói", "chỉ nói", "chỉ cho biết", "một số sách", "some history books", "discussed", "not say", "only say", "only tell",
	"legend", "myth", "tradition", "fiction", "invented", "disputed", "debate", "uncertain", "not certain", "unclear", "sources differ", "disagree", "theory", "some books", "some sources", "estimate", "not real", "folk", "anecdote", "differ"]

## Words of a note about history or about a legend, not only about how the game works.
const TEACHES := ["sử thật", "[có thật]", "(có thật)", "truyền thuyết", "sử sách", "sử chép", "sách chép", "theo sử", "trong sử", "ngoài đời",
	"đời thật", "sự thật:", "bài học:", "khảo cổ", "sử trung quốc", "sử tống", "trong lịch sử", "theo phần lớn sách",
	"history:", "[true]", "true:", "(true)", "fact:", "legend", "records say", "chronicle", "in real life", "in history", "lesson:", "archaeolog", "history says", "real history", "the records", "sources record", "sources say",
	"books say", "books differ", "books describe", "most books"]


static func teaches(text: String) -> bool:
	var low := text.to_lower()
	return TEACHES.any(func(w: String): return low.contains(w))


## The first sentence, or the whole text when what follows says how true it is.
static func opening(text: String) -> String:
	var first := first_sentence(text)
	var low := first.to_lower()
	var rest := text.substr(first.length()).to_lower()
	for w: String in LABELS:
		if rest.contains(w) and not low.contains(w):
			return text
	return first


## For a long text whose later part says how true it is: the first sentence and every later one with such a word, joined
## by "(...)" where something is left out. Shorter by a quarter at least, or the whole text stays.
static func brief(text: String) -> String:
	var short := opening(text)
	if short != text or text.split(" ", false).size() <= 40:
		return short
	var out := first_sentence(text)
	var rest := text.substr(out.length()).strip_edges()
	var gap := false
	while rest != "":
		var s := first_sentence(rest)
		rest = rest.substr(s.length()).strip_edges()
		var low := s.to_lower()
		if LABELS.any(func(w: String): return low.contains(w)):
			out += (" (...) " if gap else " ") + s
			gap = false
		else:
			gap = true
	if gap:
		out += " (...)"
	return out if out.length() < text.length() * 0.75 else text


## Up to the first full stop that a new sentence follows ("4.000", "3. Bắc" and dates stay whole). A first sentence that
## ends inside a bracket or a quotation is not cut.
static func first_sentence(text: String) -> String:
	var open := 0
	for i in text.length() - 2:
		if text[i] in "([“":
			open += 1
		elif text[i] in ")]”":
			open -= 1
		if i > 0 and open <= 0 and text[i] in ".!?" and text[i + 1] == " " and not text[i - 1].is_valid_int() and not _short_word(text, i):
			var c := text[i + 2]
			if (c != c.to_lower() or c.is_valid_int()) and text.left(i).split(" ", false).size() >= MIN_WORDS:
				return text.left(i + 1)
	return text


## "Dr.", "St." and initials: one or two letters after a space are no end of a sentence.
static func _short_word(text: String, dot: int) -> bool:
	var from := text.rfind(" ", dot - 1) + 1
	return text[dot] == "." and dot - from <= 2 and text[from] != text[from].to_lower()
