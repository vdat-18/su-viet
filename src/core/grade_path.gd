extends RefCounted
## "Học theo lớp": which episodes belong to a grade and which one comes next. Pure logic, the
## mapping is data (src/data/grades.json). Grade ids: "1".."9", or ALL for every episode.

const PATH := "res://src/data/grades.json"
const ALL := "all"
const KEY := "grade"  # Save key of the chosen grade


static func load_data() -> Dictionary:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return p.get("grades", {}) if p is Dictionary else {}


static func valid(data: Dictionary, grade: String) -> bool:
	return grade == ALL or data.has(grade)


## Episode ids of a grade, in order. `all_ids` is the game's full list; unknown ids are dropped.
static func lessons(data: Dictionary, grade: String, all_ids: Array) -> Array:
	if grade == ALL:
		return all_ids.duplicate()
	var wanted: Array = data.get(grade, {}).get("episodes", [])
	return wanted.filter(func(id): return all_ids.has(id))


## "intro", "topics", "period" or ALL: picks the explanation line.
static func kind(data: Dictionary, grade: String) -> String:
	return ALL if grade == ALL else str(data.get(grade, {}).get("kind", ALL))


static func done_count(ids: Array, done: Dictionary) -> int:
	return ids.filter(func(id): return done.has(id)).size()


## First lesson not finished yet, "" when all are done.
static func next_id(ids: Array, done: Dictionary) -> String:
	for id in ids:
		if not done.has(id):
			return str(id)
	return ""
