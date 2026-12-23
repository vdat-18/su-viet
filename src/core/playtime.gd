extends Node
## Daily screen-time counter and gentle break reminder. It reminds, it never locks the game.
## Usage (src/main.gd): const Playtime := preload("res://src/core/playtime.gd") ... add_child(Playtime.new())
## Save keys: pt_limit (minutes, 0 = off), pt_day (local date), pt_seconds (open and focused today).

const STRINGS := "res://src/data/ui/parent.json"
const BATTLE := "res://src/game/run.gd"
const SNOOZE := 300.0        # seconds until the next reminder after either button
const BATTLE_GRACE := 600.0  # longest the reminder waits for a battle to end
const SAVE_EVERY := 30.0  # hand counted time to Save this often; it only rides along with the next real write

static var _strings: Dictionary = {}
static var _live: Array = []  # running counters (normally one), so a profile delete can drop their pending seconds

var _last_ms := 0
var _pending := 0.0     # counted seconds not yet written to Save
var _wait := 0.0        # snooze left
var _in_battle := 0.0   # how long a due reminder has been held back by a battle
var _focused := true
var _layer: CanvasLayer = null
var _was_paused := false


static func text(key: String) -> String:
	if _strings.is_empty():
		var f := FileAccess.open(STRINGS, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_strings = p
	return Loc.pick(_strings.get(key, key))


## Forget counted-but-unwritten seconds (the pupil they belong to is being deleted).
static func reset_pending() -> void:
	for n in _live:
		if is_instance_valid(n):
			n._pending = 0.0


## Seconds counted today (0 on a new day).
static func today_seconds() -> float:
	if str(Save.get_v("pt_day", "")) != Time.get_date_string_from_system():
		return 0.0
	return float(Save.get_v("pt_seconds", 0.0))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_ms = Time.get_ticks_msec()
	if not _live.has(self):
		_live.append(self)
	if not Save.flushing.is_connected(_flush):
		Save.flushing.connect(_flush)  # pause, focus loss, close and page hide write the time first


func _exit_tree() -> void:
	_live.erase(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


func _process(_delta: float) -> void:
	# real time, not delta: Engine.time_scale changes during hit-stop and slow motion
	var now := Time.get_ticks_msec()
	var step := minf((now - _last_ms) / 1000.0, 1.0)  # the cap drops sleep and hidden-tab gaps
	_last_ms = now
	if _layer:
		get_tree().paused = true
		return
	if not _focused:
		return
	tick(step)


## Count `step` seconds and show the reminder when due.
func tick(step: float) -> void:
	_pending += step
	_wait = maxf(_wait - step, 0.0)
	var total := today_seconds() + _pending
	if _pending >= SAVE_EVERY:
		_hand_over(total, false)
	var limit := float(Save.get_v("pt_limit", 0)) * 60.0
	if limit <= 0.0 or total < limit or _wait > 0.0:
		return
	if _battle():
		_in_battle += step
		if _in_battle < BATTLE_GRACE:
			return
	_show()


## Put the counted time into Save. `mark` = also ask for a disk write (only on pause, close, page hide).
func _hand_over(total: float, mark: bool) -> void:
	var day := Time.get_date_string_from_system()
	if mark:
		Save.set_v("pt_day", day)
		Save.set_v("pt_seconds", total)
	else:  # no dirty flag: the 30 s timer must not cause a disk write by itself
		Save.d["pt_day"] = day
		Save.d["pt_seconds"] = total
	_pending = 0.0


func _flush() -> void:
	if _pending > 0.0:
		_hand_over(today_seconds() + _pending, true)


func _battle() -> bool:
	var m: Node = Fx.main
	if m == null or m.current == null:
		return false
	return (m.current.get_script() as Script).resource_path == BATTLE


func _show() -> void:
	_in_battle = 0.0
	_was_paused = get_tree().paused
	get_tree().paused = true
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var root := Control.new()
	root.theme = UI.make_theme()
	UI.full(root)
	_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.02, 0.7)
	UI.full(dim)
	root.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	root.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(560, 0)
	c.add_child(UI.panel(vb))
	vb.add_child(UI.label(text("pt_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(text("pt_body"), 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var rest := UI.primary(UI.button(text("pt_rest"), close.bind(true)))
	vb.add_child(rest)
	vb.add_child(UI.button(text("pt_more"), close.bind(false)))
	rest.grab_focus.call_deferred()


## Close the reminder; `rest` also saves and returns to the main menu.
func close(rest: bool) -> void:
	if _layer == null:
		return
	_layer.queue_free()
	_layer = null
	_wait = SNOOZE
	get_tree().paused = _was_paused
	if rest:
		_flush()
		Save.save()
		Fx.goto("menu")
