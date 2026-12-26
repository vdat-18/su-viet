extends Control
## "Bao tang cua em": pick 6 exhibits, place each in the right era room, keep a summary card.
## Logic: src/core/mini_museum.gd. Exhibits = episode illustrations (Data.episodes, read-only). Static screens,
## no per-frame work. Art: exactly one picture is shown at a time, via Fx.tex (Fx keeps a bounded cache).
## Progress (Save, per pupil profile): mmu_museum = {theme, items, rooms, mistakes} of the last finished museum.
## Args: back (default "explore"), mode ("view" opens the saved card), seed (int, fixed shortlist for tests).

const Shell := preload("res://src/ui/game_shell.gd")
const MM := preload("res://src/core/mini_museum.gd")
const Palette := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _count: Label           # header plaque: exhibits picked
var _seed := 0
var _ids: Array = []        # episode ids that have an illustration
var _short: Array = []      # shortlist
var _picked: Array = []
var _theme := ""
var _idx := 0               # position in the shortlist (pick screen)
var _state: Dictionary = {}
var _msg := ""
var _msg_ok := true
var _lock_until := 0        # ticks (ms): room taps right after the screen is rebuilt are ignored (double tap)
const LOCK_SEC := 0.5


func _ready() -> void:
	var content := Shell.open(self, Loc.t("mmu_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("mmu_intro")])})
	_count = Shell.stat(content, "picked")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	_ids = exhibit_ids()
	if _ids.size() < MM.PICK:
		_body.add_child(UI.label(Loc.t("mmu_empty"), 24, UI.RED))
		return
	if str(args.get("mode", "")) == "view" and not saved_museum().is_empty():
		show_card(saved_museum(), false)
	else:
		show_home()


# ---- data ----------------------------------------------------------------------------------------

## Episodes that have a picture file (checked without loading it).
func exhibit_ids() -> Array:
	var out: Array = []
	for ep in Data.episodes:
		var art: Dictionary = ep.get("art", {})
		var card := str(art.get("card", ""))
		if card != "" and (ResourceLoader.exists("res://assets/art/%s.webp" % card) or ResourceLoader.exists("res://assets/art/%s.png" % card)):
			out.append(str(ep["id"]))
	return out


func saved_museum() -> Dictionary:
	return MM.sanitize(Save.get_v("mmu_museum", {}), exhibit_ids())


func _ep(id: String) -> Dictionary:
	return Data.episode(id)


func _title(id: String) -> String:
	return Loc.pick(_ep(id).get("title", id))


func _year(id: String) -> String:
	return Loc.pick(_ep(id).get("year", ""))


func _unlocked() -> Array:
	var out: Array = []
	for id in _ids:
		if Save.episode_done(str(id)):
			out.append(id)
	return out


# ---- helpers -------------------------------------------------------------------------------------

func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, maxf(h, 56.0)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## One picture, loaded now (Fx.tex caches within its budget). A box of fixed size when there is none.
func _art_box(id: String) -> Control:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(0, 250)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture = Fx.tex(str(_ep(id).get("art", {}).get("card", "")))
	return tr


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	var spec := {"steps": Shell.steps([Loc.t("mmu_intro")]), "note": Loc.t("mmu_note"),
		"start_text": Loc.t("mmu_btn_new"), "start": start_new}
	var saved := saved_museum()
	if not saved.is_empty():
		var st := MM.stars(saved)
		var mine := VBoxContainer.new()
		mine.add_theme_constant_override("separation", UI.S3)
		mine.add_child(UI.label(Loc.t("mmu_saved_line") % [Loc.t("mmu_theme_" + str(saved["theme"])), "%d/3" % st], UI.T_BODY, UI.INDIGO))
		mine.add_child(_btn(Loc.t("mmu_btn_view"), func(): show_card(saved, false), 64))
		spec.merge({"extra": mine, "stars": st, "seal": Shell.tier(true, false, st, 3)})
	Shell.intro(_body, spec)


func start_new() -> void:
	_seed += 1
	_picked = []
	_idx = 0
	_state = {}
	_msg = ""
	_tally()
	_short = MM.candidates(_seed, _ids, _unlocked())
	show_themes()


func _tally() -> void:
	_count.text = Loc.t("mmu_pick_count") % [_picked.size(), MM.PICK]


# ---- theme ---------------------------------------------------------------------------------------

func show_themes() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("mmu_theme_h"), 26, UI.RED))
	var first: Button = null
	for t in MM.THEMES:
		var tid: String = t
		var b := _btn(Loc.t("mmu_theme_" + tid), func(): choose_theme(tid))
		vb.add_child(b)
		if first == null:
			first = b
	_focus.call_deferred(first)


func choose_theme(t: String) -> void:
	_theme = t
	_idx = 0
	show_pick()


# ---- pick ----------------------------------------------------------------------------------------

func show_pick() -> void:
	_clear()
	var id: String = str(_short[_idx])
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("mmu_pick_item") % [_idx + 1, _short.size(), _title(id)], 26, UI.RED))
	vb.add_child(_art_box(id))
	vb.add_child(UI.label(Loc.t("mmu_when") % _year(id), 21, UI.INK))
	var taken := _picked.has(id)
	var tb: Button
	if taken:
		tb = _btn(Loc.t("mmu_btn_drop"), func(): toggle_pick(id))
	else:
		tb = _btn(Loc.t("mmu_btn_take"), func(): toggle_pick(id))
	if not taken and _picked.size() >= MM.PICK:
		tb.disabled = true
	vb.add_child(tb)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vb.add_child(nav)
	nav.add_child(_btn(Loc.t("mmu_btn_prev"), func(): step(-1)))
	nav.add_child(_btn(Loc.t("mmu_btn_next"), func(): step(1)))
	var done := _btn(Loc.t("mmu_btn_done_pick"), func(): start_place())
	done.disabled = _picked.size() != MM.PICK
	vb.add_child(done)
	if _picked.size() != MM.PICK:
		vb.add_child(UI.label(Loc.t("mmu_pick_need"), 18, UI.INK_SOFT))
	_focus.call_deferred(done if _picked.size() == MM.PICK else tb)


func step(d: int) -> void:
	_idx = (_idx + d + _short.size()) % _short.size()
	show_pick()


func toggle_pick(id: String) -> void:
	if _picked.has(id):
		_picked.erase(id)
	elif _picked.size() < MM.PICK:
		_picked.append(id)
		Shell.bump(_count)
	_tally()
	show_pick()


# ---- place ---------------------------------------------------------------------------------------

func start_place() -> void:
	if _picked.size() != MM.PICK:
		return
	_state = MM.new_museum(_theme, _picked)
	_msg = ""
	show_place()


func show_place() -> void:
	var id := MM.next_unplaced(_state)
	if id == "":
		finish()
		return
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("mmu_place_h"), 26, UI.RED))
	vb.add_child(UI.label(Loc.t("mmu_place_prog") % [(_state["rooms"] as Dictionary).size(), MM.PICK], 21, UI.INDIGO))
	vb.add_child(UI.label(_title(id), 26, UI.INK))
	vb.add_child(_art_box(id))
	if _msg != "":
		vb.add_child(UI.label(_msg, 21, Palette.color("ok") if _msg_ok else Palette.color("bad")))
	var first: Button = null
	var rooms: Array = []
	for r in MM.ROOM_COUNT:
		var room: int = r
		var b := _btn("%s  (%s)" % [Loc.t("mmu_room_%d" % room), Loc.t("mmu_room_span_%d" % room)], func(): _tap_room(id, room))
		b.disabled = true
		rooms.append(b)
		vb.add_child(b)
		if first == null:
			first = b
	_lock_until = Time.get_ticks_msec() + int(LOCK_SEC * 1000.0)
	get_tree().create_timer(LOCK_SEC).timeout.connect(func() -> void:
		for bt in rooms:
			if is_instance_valid(bt):
				bt.disabled = false)
	_focus.call_deferred(first)


func _tap_room(id: String, room: int) -> void:
	if Time.get_ticks_msec() < _lock_until:
		return
	choose_room(id, room)


func choose_room(id: String, room: int) -> void:
	var res := MM.place(_state, id, room)
	_state = res["state"]
	if bool(res["ok"]):
		_msg = Loc.t("mmu_right") % Loc.t("mmu_room_%d" % room)
		_msg_ok = true
	elif not res.has("ignored"):
		_msg = Loc.t("mmu_wrong") % _year(id)
		_msg_ok = false
	show_place()


func finish() -> void:
	if not MM.complete(_state):
		return
	Save.set_v("mmu_museum", _state.duplicate(true))
	Save.save()
	show_card(_state, true)


# ---- summary card (text only: no pictures are loaded here) ---------------------------------------

func show_card(m: Dictionary, fresh: bool) -> void:
	_clear()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	for r in MM.ROOM_COUNT:
		vb.add_child(UI.label(Loc.t("mmu_room_%d" % r), 23, UI.INDIGO))
		var items := MM.room_items(m, r)
		if items.is_empty():
			vb.add_child(UI.label(Loc.t("mmu_card_empty"), 19, UI.INK_SOFT))
		for id in items:
			vb.add_child(UI.label("%s  (%s)" % [_title(str(id)), _year(str(id))], 20, UI.INK))
	Shell.finish(_body, {"won": fresh, "head": Loc.t("mmu_theme_" + str(m["theme"])), "stars": MM.stars(m),
		"stats": [Loc.t("mmu_card_h"), Loc.t("mmu_card_curator"), Loc.t("mmu_card_stars") % [MM.stars(m), int(m["mistakes"])]],
		"body": UI.card(vb), "note": Loc.t("mmu_note"),
		"buttons": [[Loc.t("mmu_btn_home"), show_home, "quiet"], [Loc.t("mmu_btn_again"), start_new, "primary"]]})
