extends Node
## Procedural period music. Every loop is written as code (mood table + synthesis below) and rendered ahead of
## time by tools/bake_music.gd to assets/audio/loop_<mood>.res; the game loads those files. Synthesis on the main
## thread (0.2-0.75 s a loop on the web) is only the fallback for a missing or outdated file: run the tool again
## after changing the table or the synthesis. Pentatonic modes evoke the Vietnamese sound world:
## bronze-drum rhythm (ancient), sparse flute + zither (Ly-Tran), fast pulse (resistance), calm (modern).
##
## API (add as an autoload named Music, or let Sfx.music() forward to it, see sfx.gd):
##   Music.play(mood)                 cross-fades to a mood
##   Music.stop()                     fades out
##   Music.set_volume(v)              0..1, stored as the "music" setting (0 = muted)
##   Music.mood_for_episode(ep_id)    "ancient" | "lytran" | "resist" | "modern" (calm story/battle loop)
## Moods: menu, story, battle, boss, win, lose, ancient, lytran, resist, modern.
## Reads Save "music" (0..1) and optional Save "mute"; ignores low_fx / reduce-motion on purpose.

const SR := 12000
## The loop's first sample is repeated after loop_end, because the mixer reads one sample past it at the join (a
## click otherwise). Keep it at one: browsers play the whole buffer and start over, so a longer tail would be heard.
const TAIL := 1
const FADE := 1.3          # seconds to cross-fade
const MASTER := 0.6        # same scaling as Sfx music volume
const SC_MAJ: Array[int] = [0, 2, 4, 7, 9]
const SC_MIN: Array[int] = [0, 3, 5, 7, 10]
const SC_SAD: Array[int] = [0, 2, 3, 7, 8]

## Episode -> mood by era/year (the era of each episode as written in its JSON):
## ep01-02 Age of Founding (before 179 BCE): ancient bronze-drum.
## ep12, 14, 19, 19b Dinh-Le / Ly / Le Thanh Tong / divided country: sparse Ly-Tran melody.
## ep26-27 1975 and after: calm modern.  Every war or uprising episode: tense pulse.
const EP_MOOD := {
	"ep01_hongbang": "ancient", "ep02_aduongvuong": "ancient",
	"ep12_dinhbolinh": "lytran", "ep14_lythaito1010": "lytran",
	"ep19_lethanhtong": "lytran", "ep19b_trinhnguyen": "lytran",
	"ep26_thongnhat1975": "modern", "ep27_doimoi1986": "modern",
}

var _players: Array[AudioStreamPlayer] = []
var _gain: Array[float] = [0.0, 0.0]
var _cur := -1
var _mood := ""
var _cache: Dictionary = {}
var _last_build_ms := 0.0
var _warm: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


# ---------------------------------------------------------------- public API

func play(mood: String) -> void:
	if not _specs().has(mood):
		return
	if mood == _mood and _cur >= 0 and _players[_cur].playing:
		return
	_mood = mood
	_start_current()


func stop() -> void:
	_mood = ""
	_cur = -1   # _process fades both players to silence, then stops them


func set_volume(v: float) -> void:
	var sv := _save()
	if sv:
		sv.call("set_v", "music", clampf(v, 0.0, 1.0))
	refresh_volume()


func refresh_volume() -> void:
	if _mood != "" and (_cur < 0 or not _players[_cur].playing):
		_start_current()


## Load loops ahead of time, one per frame, so play() is instant later. Does nothing while the music is off:
## play() loads what it needs when the volume comes back.
func prewarm(moods: Array) -> void:
	if _vol() <= 0.0:
		return
	for m in moods:
		if _specs().has(m) and not _cache.has(m) and not _warm.has(m):
			_warm.append(m)


func current_mood() -> String:
	return _mood


## Calm loop (story / calm battle) that fits an episode's era. Boss and last-wave: play("boss").
func mood_for_episode(ep_id: String) -> String:
	if EP_MOOD.has(ep_id):
		return EP_MOOD[ep_id]
	var data := _node("Data")
	if data:
		var ep: Dictionary = data.call("episode", ep_id)
		var era := str((ep.get("era", {}) as Dictionary).get("en", "")).to_lower()
		if era.contains("founding"):
			return "ancient"
		if era.contains("renovation"):
			return "modern"
		if era.contains("ly dynasty") or era.contains("dinh") or era.contains("divided"):
			return "lytran"
	return "resist"


func loop_path(mood: String) -> String:
	return "res://assets/audio/loop_%s.res" % mood


## Identifies the notes a file was baked from; an edited mood table no longer matches it.
func _stamp(mood: String) -> int:
	return var_to_str([SR, TAIL, _specs()[mood]]).hash()


func _load_loop(mood: String) -> AudioStreamWAV:
	var path := loop_path(mood)
	if not ResourceLoader.exists(path):
		return null
	var w := load(path) as AudioStreamWAV
	return w if w != null and int(w.get_meta("stamp", 0)) == _stamp(mood) else null


## Load (or, without a baked file, synthesise) and cache the loop for a mood. Public so tests can time it.
func build_stream(mood: String) -> AudioStreamWAV:
	if _cache.has(mood):
		return _cache[mood]
	var t0 := Time.get_ticks_usec()
	var s := _load_loop(mood)
	if s == null:
		s = _synth(_specs()[mood] as Dictionary, mood)
	_last_build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	_cache[mood] = s
	return s


func last_build_ms() -> float:
	return _last_build_ms


# ---------------------------------------------------------------- playback

func _node(n: String) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(n) if tree else null


func _save() -> Node:
	return _node("Save")


func _vol() -> float:
	var sv := _save()
	if sv == null:
		return 0.5 * MASTER
	if bool(sv.call("get_v", "mute", false)):
		return 0.0
	return clampf(float(sv.call("get_v", "music", 0.55)), 0.0, 1.0) * MASTER


func _start_current() -> void:
	if _players.is_empty() or _vol() <= 0.0:
		return   # muted: remember the mood, start when the volume comes back
	var spec_gain := float((_specs()[_mood] as Dictionary).get("gain", 0.8))
	var idx := 0 if _cur != 0 else 1
	_cur = idx
	var p := _players[idx]
	p.stream = build_stream(_mood)
	_gain[idx] = 0.0
	p.volume_db = -80.0
	p.set_meta("g", spec_gain)
	p.play()


func _process(delta: float) -> void:
	if not _warm.is_empty():
		var s := build_stream(str(_warm.pop_front()))
		# browsers play music as registered samples; doing that here spares the first play() 25-90 ms
		if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s):
			AudioServer.register_stream_as_sample(s)
	var vol := _vol()
	var step := delta / maxf(Engine.time_scale, 0.01) / FADE
	for i in _players.size():
		var p := _players[i]
		if not p.playing:
			continue
		var target := 1.0 if (i == _cur and vol > 0.0) else 0.0
		_gain[i] = move_toward(_gain[i], target, step)
		var g := float(p.get_meta("g", 0.8))
		p.volume_db = linear_to_db(clampf(_gain[i] * vol * g, 0.0001, 1.0))
		if target == 0.0 and _gain[i] <= 0.0:
			p.stop()


# ---------------------------------------------------------------- mood table

## bpm, spb = steps per bar (8 = eighths, 16 = sixteenths; 4 beats a bar), bars, root = MIDI note,
## lead = flute, acc = zither pluck, bass = low pluck, drum = bronze drum (X strong, x soft, h tap).
## Note chars: 0-4 scale degree, a-e same degree an octave up, A-E an octave down, '.' rest, '-' hold.
func _specs() -> Dictionary:
	return {
		"menu": {"bpm": 66, "spb": 8, "bars": 4, "root": 50, "sc": SC_MAJ, "drone": true, "gain": 0.8,
			"lead": "4---2--- 3-2-0--- 4---3-2- 0-------",
			"acc": "0.2.4.2. 0.2.3.2. 0.2.4.2. 1.2.3.2.",
			"drum": "x...h..."},
		"story": {"bpm": 52, "spb": 8, "bars": 4, "root": 45, "sc": SC_SAD, "drone": true, "gain": 0.7,
			"lead": "2------- 4---3-2- 0------- 1-------",
			"acc": "0...2... 0...3... 0...2... 1...-...",
			"drum": ""},
		"ancient": {"bpm": 88, "spb": 8, "bars": 4, "root": 48, "sc": SC_MAJ, "drone": true, "gain": 0.9,
			"lead": "0---2-4- ---3-2-- 0-2---4- 3---2---",
			"acc": "",
			"drum": "X.x.xX.x X.x.xX.. X.xxxX.x XxX.X..."},
		"lytran": {"bpm": 60, "spb": 8, "bars": 4, "root": 50, "sc": SC_MAJ, "drone": true, "gain": 0.75,
			"lead": "4---2-0- 2---4--- 3-2-0--- 1-------",
			"acc": "0.2.4.a. 4.2.0.2. 0.2.4.3. 2.1.0...",
			"drum": "....h..."},
		"resist": {"bpm": 128, "spb": 16, "bars": 4, "root": 45, "sc": SC_MIN, "drone": false, "gain": 0.95,
			"lead": "a---..c-..d---.. e---c---..a-c-d-",
			"acc": "",
			"bass": "0.0.0.0.0.0.0.0. 0.0.0.0.0.0.0.0. 3.3.3.3.2.2.2.2. 0.0.0.0.0.0.0.0.",
			"drum": "X..xx.X.x.xxX.x."},
		"modern": {"bpm": 72, "spb": 8, "bars": 4, "root": 52, "sc": SC_MAJ, "drone": true, "gain": 0.7,
			"lead": "4---a--- 3-2-0--- 2---4--- 0-------",
			"acc": "0.2.4.2.0.2.4.2.0.2.3.2.0.2.4.2.",
			"drum": ""},
		"battle": {"bpm": 100, "spb": 8, "bars": 4, "root": 45, "sc": SC_MIN, "drone": true, "gain": 0.85,
			"lead": "0---..2- 3---..2- 0---..4- 3-2-0---",
			"acc": "",
			"bass": "0...0.0.",
			"drum": "X...x.x."},
		"boss": {"bpm": 156, "spb": 16, "bars": 4, "root": 43, "sc": SC_MIN, "drone": false, "gain": 1.0,
			"lead": "a.a.c.d.a.a.e.d. a.a.c.d.e.d.c.a.",
			"acc": "",
			"bass": "00.00.0000.00.0.",
			"drum": "X.xxX.xxX.xxXxXx"},
		"win": {"bpm": 104, "spb": 8, "bars": 4, "root": 50, "sc": SC_MAJ, "drone": true, "gain": 0.85,
			"lead": "0-2-4-a- e---d-a- 4-a-e-d- a-------",
			"acc": "0.2.4.a.",
			"drum": "X...x..."},
		"lose": {"bpm": 54, "spb": 8, "bars": 3, "root": 45, "sc": SC_MIN, "drone": true, "gain": 0.7,
			"lead": "c---a-3- 2---0--- A-------",
			"acc": "",
			"drum": "x......."},
	}


# ---------------------------------------------------------------- synthesis

func _synth(spec: Dictionary, mood: String) -> AudioStreamWAV:
	var spb := int(spec["spb"])
	var steps := spb * int(spec["bars"])
	var step_n := int(round(SR * 60.0 / float(spec["bpm"]) / (float(spb) / 4.0)))
	var n := step_n * steps
	var buf := PackedFloat32Array()
	buf.resize(n)
	var sc: Array = spec["sc"]
	var root := int(spec["root"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(mood)

	if spec.get("drone", false):
		_drone(buf, n, _mtof(root), 0.16)
		_drone(buf, n, _mtof(root + 7), 0.09)
	var tpl: Dictionary = {}
	for note in _parse(str(spec.get("acc", "")), steps, sc, root + 12):
		var k1 := "a%d" % note[1]
		if not tpl.has(k1):
			tpl[k1] = _pluck(_mtof(note[1]), 3.2, 1.8)
		_mix(buf, n, note[0] * step_n, tpl[k1], 0.30)
	for note in _parse(str(spec.get("bass", "")), steps, sc, root):
		var k2 := "b%d" % note[1]
		if not tpl.has(k2):
			tpl[k2] = _pluck(_mtof(note[1]), 9.0, 0.5)
		_mix(buf, n, note[0] * step_n, tpl[k2], 0.42)
	for note in _parse(str(spec.get("lead", "")), steps, sc, root + 24):
		var k3 := "l%d_%d" % [note[1], note[2]]
		if not tpl.has(k3):
			tpl[k3] = _flute(_mtof(note[1]), note[2] * step_n, rng)
		_mix(buf, n, note[0] * step_n, tpl[k3], 0.34)
	var dr := str(spec.get("drum", "")).replace(" ", "")
	if dr != "":
		var drum_f := _mtof(root - 12)
		var dX := _drum(drum_f, 0.42)
		var dx := _drum(drum_f, 0.30)
		var dh := _drum(drum_f * 2.4, 0.16)
		for i in steps:
			var c := dr[i % dr.length()]
			if c == "X":
				_mix(buf, n, i * step_n, dX, 0.80)
			elif c == "x":
				_mix(buf, n, i * step_n, dx, 0.40)
			elif c == "h":
				_mix(buf, n, i * step_n, dh, 0.30)

	var peak := 0.0001
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var k := 0.82 / peak
	var bytes := PackedByteArray()
	bytes.resize((n + TAIL) * 2)
	for i in n + TAIL:
		bytes.encode_s16(i * 2, int(clampf(buf[i % n] * k, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func _mtof(m: int) -> float:
	return 440.0 * pow(2.0, (float(m) - 69.0) / 12.0)


## Returns [[start_step, midi, length_steps], ...]; the string cycles to fill all steps.
func _parse(s: String, steps: int, sc: Array, base: int) -> Array:
	var out: Array = []
	s = s.replace(" ", "")
	if s == "":
		return out
	var cur: Array = []
	for i in steps:
		var c := s[i % s.length()]
		if c == "-" and not cur.is_empty():
			cur[2] += 1
			continue
		cur = []
		if c == ".":
			continue
		var deg := 0
		var oct := 0
		var code := c.unicode_at(0)
		if code >= 48 and code <= 52:
			deg = code - 48
		elif code >= 97 and code <= 101:
			deg = code - 97
			oct = 1
		elif code >= 65 and code <= 69:
			deg = code - 65
			oct = -1
		else:
			continue
		cur = [i, base + int(sc[deg]) + 12 * oct, 1]
		out.append(cur)
	return out


## Add a rendered template into the loop at start, wrapping past the end so the loop stays seamless.
func _mix(buf: PackedFloat32Array, n: int, start: int, tpl: PackedFloat32Array, vel: float) -> void:
	var len := tpl.size()
	var idx := start
	for i in len:
		if idx >= n:
			idx -= n
		buf[idx] += tpl[i] * vel
		idx += 1


## Bronze-drum hit: pitch-dropping body plus two inharmonic partials that die fast.
## The oscillators are rotating phasors (no sin() per sample); frequency is refreshed every 32 samples.
func _drum(f: float, dur: float) -> PackedFloat32Array:
	var len := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(len)
	var c1 := 1.0
	var s1 := 0.0
	var c2 := 1.0
	var s2 := 0.0
	var e := 1.0
	var e2 := 1.0
	var ek := exp(-7.0 / (dur * SR))
	var ek2 := exp(-22.0 / (dur * SR))
	var cw1 := 1.0
	var sw1 := 0.0
	var cw2 := 1.0
	var sw2 := 0.0
	for i in len:
		if i % 32 == 0:
			var fq := f * (1.0 + 0.7 * exp(-float(i) / SR * 28.0))
			var a := TAU * fq / SR
			cw1 = cos(a)
			sw1 = sin(a)
			a *= 1.59
			cw2 = cos(a)
			sw2 = sin(a)
		var t1 := c1 * cw1 - s1 * sw1
		s1 = s1 * cw1 + c1 * sw1
		c1 = t1
		var t2 := c2 * cw2 - s2 * sw2
		s2 = s2 * cw2 + c2 * sw2
		c2 = t2
		out[i] = (s1 * e + 0.4 * s2 * e2) * minf(1.0, float(i) / 24.0)
		e *= ek
		e2 *= ek2
	return out


## Zither/lute pluck: fundamental + 2nd + 3rd harmonic from one rotating phasor, exponential decay.
func _pluck(f: float, dec: float, ring: float) -> PackedFloat32Array:
	var len := int(ring * SR)
	var out := PackedFloat32Array()
	var a := TAU * f / SR
	var cw := cos(a)
	var sw := sin(a)
	var c := 1.0
	var s := 0.0
	var e := 1.0
	var ek := exp(-dec / SR)
	for i in len:
		var t := c * cw - s * sw
		s = s * cw + c * sw
		c = t
		out.append((s + 0.30 * 2.0 * s * c + 0.10 * (3.0 * s - 4.0 * s * s * s)) * e * minf(1.0, float(i) / 30.0))
		e *= ek
		if e < 0.01:
			break
	return out


## Bamboo flute: soft attack and release, slow vibrato (frequency refreshed every 64 samples), breath noise.
func _flute(f: float, dur_n: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var len := dur_n + int(0.25 * SR)
	var out := PackedFloat32Array()
	out.resize(len)
	var att := 0.07 * SR
	var rel := 0.22 * SR
	var rstart := float(dur_n) - rel * 0.4
	var c := 1.0
	var s := 0.0
	var cw := 1.0
	var sw := 0.0
	for i in len:
		if i % 64 == 0:
			var a := TAU * f / SR * (1.0 + 0.004 * sin(TAU * 5.0 * float(i) / SR) * minf(1.0, float(i) / (0.3 * SR)))
			cw = cos(a)
			sw = sin(a)
		var env := minf(1.0, float(i) / att)
		if float(i) > rstart:
			env *= maxf(0.0, 1.0 - (float(i) - rstart) / rel)
		var t := c * cw - s * sw
		s = s * cw + c * sw
		c = t
		out[i] = ((s + 0.16 * 2.0 * s * c) * 0.9 + (rng.randf() - 0.5) * 0.06) * env
	return out


## Sustained drone (rotating phasor, slow swell). Frequency is snapped to a whole number of cycles
## per loop, so it joins seamlessly.
func _drone(buf: PackedFloat32Array, n: int, f: float, vel: float) -> void:
	var secs := float(n) / SR
	var fs := maxf(1.0, round(f * secs)) / secs
	var a := TAU * fs / SR
	var cw := cos(a)
	var sw := sin(a)
	var c := 1.0
	var s := 0.0
	var sg := 1.0
	for i in n:
		if i % 256 == 0:
			sg = vel * (0.8 + 0.2 * sin(TAU * float(i) / float(n)))
		var t := c * cw - s * sw
		s = s * cw + c * sw
		c = t
		buf[i] += s * sg
