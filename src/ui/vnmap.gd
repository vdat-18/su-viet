extends Control
## Interactive sketch map of Vietnam. Places come from src/data/places.json (each one traced to codex cards).
## Args: back (scene), place (place id to preselect).
## The other explore screens preload this script for `s()`, `read_json()`, `episode_links()` and `MapView`.

const Shell := preload("res://src/ui/game_shell.gd")
const STRINGS := "res://src/data/ui/explore.json"
const PLACES := "res://src/data/places.json"

static var _strings: Dictionary = {}


static func read_json(path: String) -> Dictionary:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return p if p is Dictionary else {}


## UI string: Loc first, else the explore strings file (Loc does not merge src/data/ui/*.json yet).
static func s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _strings.is_empty():
		_strings = read_json(STRINGS)
	return Loc.pick(_strings.get(key, key))


## Buttons that open an episode's story and its codex cards (shared with the people screen).
static func episode_links(box: VBoxContainer, ep_id: String, back: String) -> void:
	var ep := Data.episode(ep_id)
	if ep.is_empty():
		return
	box.add_child(UI.label("%s – %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], 20, UI.INDIGO))
	var open := Data.is_unlocked(ep)
	var story := UI.button(s("ex_story") if open else "✘ " + s("ex_locked"),
		func(): Fx.goto("story", {"episode": ep_id, "beats": "intro", "then": "watch"}), Vector2(0, 52))
	story.disabled = not open
	box.add_child(story)
	var cards: Array = ep.get("codex", [])
	var have := cards.filter(func(c): return Save.has_codex(c["id"])).size()
	box.add_child(UI.button(s("ex_cards") % [have, cards.size()],
		func(): Fx.goto("codex", {"back": back, "episode": ep_id}), Vector2(0, 52)))


class MapView extends Control:
	## Equirectangular sketch. Markers are Buttons; crowded ones are pushed apart (with a leader line)
	## or, in views listed in `clustered`, merged into one "+" button.
	signal picked(id: String)
	signal zoom_wanted(view: String)

	const VIEWS := {  # lat min, lat max, lon min, lon max
		"all": [7.6, 23.7, 101.8, 116.2],
		"north": [19.4, 22.9, 102.4, 108.0],
		"delta": [20.55, 21.45, 105.25, 106.25],
		"central": [13.4, 19.4, 104.4, 110.0],
		"south": [8.4, 13.4, 103.6, 109.6],
	}
	const SIZE := 48.0
	const LAND := Color("e9d39a")
	## Rough hand-picked outline, [lat, lon].
	const OUTLINE := [
		[21.55, 108.05], [20.95, 107.1], [20.85, 106.75], [20.25, 106.55], [19.8, 105.95], [19.1, 105.7],
		[18.75, 105.8], [18.1, 106.45], [17.5, 106.65], [17.0, 107.1], [16.55, 107.6], [16.15, 108.15],
		[15.9, 108.4], [15.2, 108.95], [14.3, 109.15], [13.3, 109.3], [12.6, 109.45], [11.9, 109.25],
		[11.35, 109.0], [10.95, 108.3], [10.4, 107.25], [10.35, 106.8], [9.7, 106.65], [9.25, 106.15],
		[8.6, 104.75], [9.2, 104.8], [10.0, 104.8], [10.4, 104.45], [10.95, 105.05], [10.85, 105.9],
		[11.65, 105.85], [12.3, 107.5], [13.55, 107.45], [14.7, 107.5], [15.5, 107.6], [16.3, 107.2],
		[16.65, 106.55], [17.7, 105.75], [18.4, 105.2], [19.2, 103.9], [19.7, 104.9], [20.4, 104.7],
		[20.8, 104.1], [20.7, 103.7], [20.85, 103.2], [21.4, 102.9], [21.7, 102.7], [22.4, 102.15],
		[22.75, 102.5], [22.5, 103.35], [22.8, 103.95], [22.7, 104.8], [23.35, 105.35], [22.95, 105.9],
		[22.9, 106.7], [22.35, 106.65], [21.95, 106.7], [21.65, 107.35],
	]
	const ISLANDS := [[10.2, 103.97], [8.68, 106.6], [20.8, 107.0], [21.0, 107.75]]
	const HOANG_SA := [[16.85, 112.3], [16.55, 111.65], [16.45, 111.95], [16.0, 111.75], [16.7, 112.7], [15.8, 111.2]]
	const TRUONG_SA := [[11.45, 114.35], [10.4, 114.35], [10.75, 115.8], [9.9, 113.6], [9.5, 112.9], [8.65, 111.9],
		[8.85, 114.1], [10.2, 113.0], [7.95, 113.9]]

	var places: Array = []          # each: {id, lat, lon, text, tip}
	var view := "all"
	var clustered: Array = []       # views where crowded markers merge
	var selected := ""
	var frame_view := ""            # inset mode: no markers, draw the rectangle of this view
	var island_names: Array = []    # [Hoang Sa label, Truong Sa label]; empty draws none
	var _marks: Array = []          # [{button, true_pos, pos}]

	func _init() -> void:
		clip_contents = true
		resized.connect(rebuild)

	func project(lat: float, lon: float) -> Vector2:
		var v: Array = VIEWS[view]
		var squeeze := cos(deg_to_rad(16.0))
		var k := minf(size.x / ((v[3] - v[2]) * squeeze), size.y / (v[1] - v[0]))
		return size * 0.5 + Vector2((lon - (v[2] + v[3]) * 0.5) * squeeze, (v[0] + v[1]) * 0.5 - lat) * k

	static func inside(view_id: String, p: Dictionary) -> bool:
		var v: Array = VIEWS[view_id]
		return p["lat"] >= v[0] and p["lat"] <= v[1] and p["lon"] >= v[2] and p["lon"] <= v[3]

	func rebuild() -> void:
		for m in _marks:
			remove_child(m["button"])
			m["button"].queue_free()
		_marks.clear()
		queue_redraw()
		if size.x < 10.0 or frame_view != "":
			return
		var groups: Array = []  # [{pos, members}]
		for p: Dictionary in places:
			if not inside(view, p):
				continue
			var at := project(p["lat"], p["lon"])
			var joined := false
			# In the north view only the very crowded Hanoi area is merged.
			if clustered.has(view) and (view != "north" or inside("delta", p)):
				for g: Dictionary in groups:
					if g["pos"].distance_to(at) < SIZE and (view != "north" or inside("delta", g["members"][0])):
						g["members"].append(p)
						joined = true
						break
			if not joined:
				groups.append({"pos": at, "members": [p]})
		var pos: Array = groups.map(func(g): return g["pos"])
		var half := Vector2.ONE * SIZE * 0.5
		for it in 150:
			for i in pos.size():
				for j in range(i + 1, pos.size()):
					var d: Vector2 = pos[j] - pos[i]
					var gap := SIZE + 2.0 - d.length()
					if gap > 0.0:
						var dir := d.normalized() if d.length() > 0.5 else Vector2.from_angle(i * 2.4 + j)
						pos[i] -= dir * gap * 0.5
						pos[j] += dir * gap * 0.5
				pos[i] = pos[i].clamp(half, size - half)
		for i in groups.size():
			var members: Array = groups[i]["members"]
			var first: Dictionary = members[0]
			var many := members.size() > 1
			var sel := members.any(func(p): return p["id"] == selected)
			var b := Button.new()
			b.text = "%d+" % members.size() if many else str(first["text"])
			b.tooltip_text = ", ".join(PackedStringArray(members.map(func(p): return str(p.get("tip", "")))))
			# Selected: thick border and gold; groups: square corners and "+".
			var style := UI.box(UI.GOLD if sel else UI.PAPER, UI.RED if many else UI.INK, 8 if many else 24, 7 if sel else 3, 2)
			for k in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(k, style)
			for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_disabled_color"]:
				b.add_theme_color_override(k, UI.INK)
			b.add_theme_font_override("font", UI.FONT_STRONG)
			b.add_theme_font_size_override("font_size", 19)
			add_child(b)
			b.size = Vector2.ONE * SIZE
			b.position = pos[i] - half
			if many:
				var lat := 0.0
				for p in members:
					lat += float(p["lat"]) / members.size()
				var to := "delta" if view == "north" else ("north" if lat > 19.4 else ("central" if lat > 13.4 else "south"))
				b.pressed.connect(func():
					Sfx.play("click")
					zoom_wanted.emit(to))
			else:
				var pid: String = first["id"]
				b.pressed.connect(func():
					Sfx.play("click")
					picked.emit(pid))
			_marks.append({"button": b, "true_pos": groups[i]["pos"], "pos": pos[i]})

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("bcd3d6"))
		var pts := PackedVector2Array()
		for c: Array in OUTLINE:
			pts.append(project(c[0], c[1]))
		draw_colored_polygon(pts, LAND)
		pts.append(pts[0])
		draw_polyline(pts, UI.INK, 2.0, true)
		var dot := 2.0 if frame_view != "" else 4.0
		for list: Array in [ISLANDS, HOANG_SA, TRUONG_SA]:
			for c: Array in list:
				var at := project(c[0], c[1])
				draw_circle(at, dot, LAND)
				draw_arc(at, dot, 0.0, TAU, 12, UI.INK, 1.5)
		if view == "all" and island_names.size() == 2:
			_island_name(project(17.75, 112.4), island_names[0])
			_island_name(project(12.5, 113.8), island_names[1])
		if frame_view != "":
			var v: Array = VIEWS[frame_view]
			var a := project(v[1], v[2])
			draw_rect(Rect2(a, project(v[0], v[3]) - a), UI.RED, false, 3.0)
		for m: Dictionary in _marks:
			if m["pos"].distance_to(m["true_pos"]) > 6.0:
				draw_line(m["true_pos"], m["pos"], UI.INK, 1.5, true)
				draw_circle(m["true_pos"], 3.5, UI.RED)
		draw_rect(Rect2(Vector2.ZERO, size), UI.INK, false, 3.0)

	## Two lines (name, then "(Vietnam)"), centred and kept inside the map.
	func _island_name(at: Vector2, text: String) -> void:
		var fsize := UI.fs(14)
		var cut := text.find(" (Vi")
		var lines: Array = [text] if cut < 0 else [text.substr(0, cut), text.substr(cut + 1)]
		for i in lines.size():
			var w := UI.FONT_STRONG.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			var x := clampf(at.x - w * 0.5, 4.0, maxf(4.0, size.x - w - 4.0))
			draw_string(UI.FONT_STRONG, Vector2(x, at.y + i * (fsize + 3)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, UI.INK)


var args: Dictionary = {}
var _places: Array = []
var _map: MapView
var _inset: MapView
var _inset_panel: PanelContainer
var _side: VBoxContainer
var _side_scroll: ScrollContainer
var _tabs: Dictionary = {}
var _sel := ""


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, s("map_title"), str(args.get("back", "menu")), {"help": Shell.steps([s("map_hint")])})
	content.add_theme_constant_override("separation", 8)
	_places = read_json(PLACES).get("places", [])
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	content.add_child(tabs)
	for v: String in MapView.VIEWS:
		var b := UI.button(s("map_" + v), func(): _set_view(v), Vector2(180, 56))
		tabs.add_child(b)
		_tabs[v] = b
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 12)
	content.add_child(hb)
	var side_inset := VBoxContainer.new()
	side_inset.custom_minimum_size = Vector2(160, 0)
	_inset_panel = UI.panel(side_inset)
	hb.add_child(_inset_panel)
	_inset = MapView.new()
	_inset.custom_minimum_size = Vector2(160, 180)
	side_inset.add_child(_inset)
	side_inset.add_child(UI.label(s("map_inset"), UI.T_CAPTION))
	side_inset.add_child(UI.label("%s\n%s" % [s("map_hoang_sa"), s("map_truong_sa")], UI.T_CAPTION))
	_map = MapView.new()
	_map.custom_minimum_size = Vector2(540, 380)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.clustered = ["all", "north"]
	_map.island_names = [s("map_hoang_sa"), s("map_truong_sa")]
	for i in _places.size():
		var p: Dictionary = _places[i]
		_map.places.append({"id": p["id"], "lat": p["lat"], "lon": p["lon"], "text": str(i + 1), "tip": Loc.pick(p["name"])})
	_map.picked.connect(_select)
	_map.zoom_wanted.connect(_set_view)
	hb.add_child(_map)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	hb.add_child(panel)
	_side_scroll = ScrollContainer.new()
	_side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_side_scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	_side_scroll.add_child(_side)
	content.add_child(UI.panel(UI.label(s("map_note"), UI.T_CAPTION)))
	_set_view("all")
	if str(args.get("place", "")) != "":
		_select(str(args["place"]))


func _set_view(v: String) -> void:
	_map.view = v
	_inset.frame_view = v
	_inset_panel.visible = v != "all"
	_inset.queue_redraw()
	for k: String in _tabs:
		UI.selected(_tabs[k], k == v)
	_select("")


func _select(id: String) -> void:
	_sel = id
	_map.selected = id
	_map.rebuild.call_deferred()  # may be called from a marker's own press
	_fill_side()


func _fill_side() -> void:
	for ch in _side.get_children():
		_side.remove_child(ch)
		ch.queue_free()
	_side_scroll.scroll_vertical = 0
	for i in _places.size():
		var p: Dictionary = _places[i]
		if p["id"] != _sel:
			continue
		_side.add_child(UI.button("< " + s("map_list"), func(): _select(""), Vector2(0, 48)))
		_side.add_child(UI.label("%d. %s" % [i + 1, Loc.pick(p["name"])], 28, UI.RED))
		if p.get("uncertain", false):
			_side.add_child(UI.label(s("map_rough"), UI.T_CAPTION))
		_side.add_child(UI.rich(Loc.both(p["clue"]), 21))
		for ep_id: String in p["episodes"]:
			episode_links(_side, ep_id, "vnmap")
		return
	_side.add_child(UI.label(s("map_hint"), UI.T_CAPTION))
	for i in _places.size():
		var p: Dictionary = _places[i]
		if not MapView.inside(_map.view, p):
			continue
		var id: String = p["id"]
		var b := UI.button("%d. %s%s" % [i + 1, Loc.pick(p["name"]), " (?)" if p.get("uncertain", false) else ""],
			func(): _select(id), Vector2(0, 48))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_side.add_child(b)
