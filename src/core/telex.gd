extends Node
## Windows desktop: UniKey, EVKey and OpenKey (Telex or VNI) swallow a key press that changes the text being typed and send
## Backspaces plus the new text instead (W -> "ư", A then S -> "á"), so the game never hears that W or S. This node turns
## the text back into the key. The web page does the same for the web build (telex-filter in site/web_shell.html).
##
## What Godot 4.7 makes of it (display_server_windows.cpp, key_mapping_windows.cpp): text arrives as WM_KEYDOWN + WM_CHAR of
## VK_PACKET, that is a press with keycode UNKNOWN and only `unicode` set (physical_keycode reads PAUSE, the name of scan
## code 0), then a release with keycode UNKNOWN. The Backspaces look real. The key's own release still arrives.
##
## The text is kept as the tool sees it. When a burst ends (12 ms) it is compared with the text before; the letter or mark
## that was added names the key. Released by: the real release, the release of a key never seen pressed (the guess was
## wrong: that key is tapped instead), leaving the window, entering a text field, silence of a key that should repeat.
## A real Backspace after a letter comes 40 ms late, because at first it looks like a synthetic one.
## Added by main.gd. Text fields with the focus are left alone.

const BURST := 12         # ms: a burst of text is over
const BACK := 40          # ms: after a Backspace the new text must follow
const SILENCE := 1600     # ms without a repeat of the key pressed last: its release was lost
const LONGEST := 15000    # ms: a key that is not the last one does not repeat
const TAP := 120          # ms: text without a Backspace comes from an on-screen keyboard, which sends no release
const OURS := &"telex"    # meta on the events made here
const FILLER := 0x202f    # some tools type this before the Backspaces
# each row: the bare letter, then with grave, acute, hook, tilde, dot. The shape key in front is Telex / VNI.
const ROWS := ["  aàáảãạ", "w8aằắẳẵặ", "a6aầấẩẫậ", "  eèéẻẽẹ", "e6eềếểễệ", "  iìíỉĩị", "  oòóỏõọ", "o6oồốổỗộ",
	"w7oờớởỡợ", "  uùúủũụ", "w7uừứửữự", "  yỳýỷỹỵ"]
const BARE := {"w8a": "ă", "a6a": "â", "e6e": "ê", "o6o": "ô", "w7o": "ơ", "w7u": "ư"}
const TONES := ["fsrxj", "21345"]
const JOINED := {0x300: "f2", 0x301: "s1", 0x309: "r3", 0x303: "x4", 0x323: "j5", 0x306: "w8", 0x31b: "w7"}  # typed as separate marks

static var _table := {}   # letter -> [base, shape Telex + VNI or "", tone index or -1]

var vni := false          # which keys the marks stand for; learnt from the releases
var _held := {}           # key pressed here, the real press was swallowed -> the key it is if the marks were read the wrong way, or ""
var _real := {}           # key -> true: pressed by itself
var _text := ""
var _old := ""
var _open := false        # a burst is running, _old is the text before it
var _last := ""           # the key that should be repeating
var _skip := 0            # synthetic Backspaces whose release is still to come
var _fed := false
var _wait_at := -1
var _guard_at := -1
var _taps := {}           # key -> when to let go
var _now := 0


static func wanted() -> bool:
	return OS.get_name() == "Windows" and not OS.has_feature("web")


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		let_go()


func _process(_delta: float) -> void:
	step(Time.get_ticks_msec())


func _input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or e.has_meta(OURS):
		return
	if _typing():
		let_go()
		return
	if take(e, Time.get_ticks_msec()):
		get_viewport().set_input_as_handled()


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return (f is LineEdit and (f as LineEdit).editable) or (f is TextEdit and (f as TextEdit).editable)


## What is due by now: the end of a burst, taps, lost releases.
func step(now: int) -> void:
	_now = now
	if _wait_at >= 0 and now >= _wait_at:
		_flush()
	for k: String in _taps.keys():
		if now >= int(_taps[k]):
			_up(k)
	if _guard_at >= 0 and now >= _guard_at:
		let_go()
	if not _held.is_empty() and is_inside_tree() and _typing():
		let_go()


## One key event. true = the game must not see it.
func take(e: InputEventKey, now: int) -> bool:
	step(now)
	var code := e.keycode
	if code == KEY_NONE or code == KEY_UNKNOWN:
		if not e.pressed:
			return code == KEY_UNKNOWN
		if e.unicode < 32:
			return false
		_fed = e.unicode != FILLER
		_edit(_text + char(e.unicode).to_lower(), BURST)
		return true
	if code == KEY_BACKSPACE:
		if not e.pressed:
			if _skip > 0:
				_skip -= 1
				return true
			return false
		if (_text == "" and not _open) or e.echo:
			return false
		if _fed:
			_fed = false
			_flush()
		_skip += 1
		_edit(_text.left(-1), BACK)
		return true
	var c := _key_of_code(code)
	return _press(e, code, c) if e.pressed else _release(c)


func _press(e: InputEventKey, code: Key, c: String) -> bool:
	if code in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]:
		_last = ""   # Shift is a dash key: from now on it repeats, not the letter still held
		_watch()
		return false
	if c != "" and c != " " and not c.is_valid_int() and not (e.ctrl_pressed or e.alt_pressed or e.meta_pressed):
		_flush()
		_text = (_text + c).right(40)
	else:
		for i in _text.length():
			if _text.unicode_at(i) > 126:
				_flush()
				break
		_close()
		_text = ""
	_last = c
	_watch()
	if _held.has(c):   # the repeats of a key the tool let through again
		return true
	if c != "":
		if e.echo and not _real.has(c):
			_misread(c)   # it repeats, but was never seen pressed
		_real[c] = true
	return false


func _release(c: String) -> bool:
	if c == "":
		return false
	var due := _open
	_flush()
	var ours := false
	if _held.has(c):
		_held.erase(c)
		_taps.erase(c)
		ours = due   # pressed just now, so that press comes after this release: send another one
		if ours:
			_send(c, false)
	elif _real.has(c):
		_real.erase(c)
	elif _misread(c) or _drop_guess():
		_send(c, true)
		_send(c, false)
		ours = true
	if _last == c:
		_last = ""
	_watch()
	return ours


## Is `c` the true name of a key pressed here? Then the marks are read the other way from now on, and that key is let go.
func _misread(c: String) -> bool:
	for k: String in _held:
		if _held[k] == c:
			vni = c.is_valid_int()
			_up(k)
			return true
	return false


## A key was let go that was never seen pressed, and no key here has its name: one read from a mark must be it.
func _drop_guess() -> bool:
	for k: String in _held:
		if _held[k] != "":
			_up(k)
			return true
	return false


## Forget everything and let go of what was pressed here.
func let_go() -> void:
	for k: String in _held.keys():
		_up(k)
	_real.clear()
	_close()
	_text = ""
	_skip = 0
	_fed = false
	_last = ""
	_guard_at = -1


func _up(k: String) -> void:
	_taps.erase(k)
	if _held.erase(k):
		_send(k, false)


func _close() -> void:
	_open = false
	_wait_at = -1


func _edit(t: String, ms: int) -> void:
	if not _open:
		_old = _text
		_open = true
	_text = t
	_wait_at = _now + ms


func _watch() -> void:
	_guard_at = -1 if _held.is_empty() else _now + (SILENCE if _held.has(_last) else LONGEST)


func _flush() -> void:
	if not _open:
		return
	_close()
	if _old.begins_with(_text):   # only Backspaces: real ones
		_send("back", true)
		if _skip == 0:
			_send("back", false)
		_skip = 0
		return
	var got := key_between(_old, _text, vni)
	var k: String = got[0]
	if k.length() != 1 or not (k == " " or k.is_valid_int() or (k >= "a" and k <= "z")):
		return
	var plain := _text.begins_with(_old) and _text.unicode_at(_text.length() - 1) < 127
	var other: String = key_between(_old, _text, not vni)[0]
	if k == " ":
		_text = ""
	if (k == "6" or k == "9") and other == _last and _real.has(other):
		return   # D held rather than D and 9: a letter repeats
	if other == k:
		_misread(k)   # its repeat took the mark back and shows the key itself: "á" -> "a1"
	_last = k
	if not _held.has(k) and not _real.has(k):
		_held[k] = other if other != k else ""
		_send(k, true)
		if plain:
			_taps[k] = _now + TAP
	_watch()


## [the key that turned `before` into `after`, whether it was read from a mark].
static func key_between(before: String, after: String, use_vni: bool) -> Array:
	var left: Array = _typed(before, use_vni).map(func(x: Array) -> String: return x[0])
	var all := _typed(after, use_vni)
	if all.is_empty():
		return ["", false]
	var more: Array = []
	var last_new := false
	for x: Array in all:
		var i := left.find(x[0])
		last_new = i < 0
		if last_new:
			more.append(x)
		else:
			left.remove_at(i)
	var end: Array = all.back()
	if end[0] == " " or (not end[1] and last_new):
		return [end[0], false]
	if not more.is_empty():
		for i in range(more.size() - 1, -1, -1):
			if more[i][1]:
				return more[i]
		return more.back()
	for x: Array in _typed(before, use_vni):   # a mark taken back leaves its key as a letter, maybe not the last one: "ấ" -> "aá"
		if not x[1]:
			all.erase(x)
	for i in range(all.size() - 1, -1, -1):
		if not all[i][1]:
			return all[i]
	if not left.is_empty() and end[0] != "w":
		return ["0" if use_vni else "z", true]
	return end


## The keys that type `text`, as [key, is a mark]: "ứ" = u w s in Telex, u 7 1 in VNI.
static func _typed(text: String, use_vni: bool) -> Array:
	if _table.is_empty():
		_fill_table()
	var v := int(use_vni)
	var out: Array = []
	for i in text.length():
		var c := text[i]
		var code := text.unicode_at(i)
		if _table.has(c):
			var t: Array = _table[c]
			out.append([t[0], false])
			if t[1] != "":
				out.append([str(t[1])[v], true])
			if t[2] >= 0:
				out.append([str(TONES[v])[t[2]], true])
		elif JOINED.has(code):
			out.append([str(JOINED[code])[v], true])
		elif code == 0x302:
			out.append(["6" if use_vni or out.is_empty() else str(out.back()[0]), true])
		else:
			out.append([c, false])
	return out


static func _fill_table() -> void:
	_table["đ"] = ["d", "d9", -1]
	for row: String in ROWS:
		var shape := row.left(2).strip_edges()
		for i in range(3, 8):
			_table[row[i]] = [row[2], shape, i - 3]
		if shape != "":
			_table[BARE[row.left(3)]] = [row[2], shape, -1]


static func _key_of_code(code: Key) -> String:
	if code == KEY_SPACE:
		return " "
	if (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9):
		return char(code).to_lower()
	return ""


## A made-up key event through the normal input path, so actions, menus and screens all see it.
func _send(k: String, down: bool) -> void:
	var e := InputEventKey.new()
	var code := KEY_BACKSPACE if k == "back" else k.to_upper().unicode_at(0) as Key
	e.keycode = code
	e.physical_keycode = code
	e.key_label = code
	e.pressed = down
	if down and k != "back":
		e.unicode = k.unicode_at(0)
	e.set_meta(OURS, true)
	Input.parse_input_event(e)
