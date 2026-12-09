extends RefCounted
## "Tiếng xưa" (traditional instruments): pure logic. Data: src/data/instruments.json (AI draft, check: true).
## Sounds are synthesised once, in code, into a 16-bit mono AudioStreamWAV at a low sample rate and cached
## (no threads, no AudioStreamGenerator, no files; works on web). Scale: major pentatonic (do re mi sol la).
## Save keys: ins_seen (Array of ids heard/opened), ins_best (best quiz score, 0-4).

const PATH := "res://src/data/instruments.json"
const SR := 12000
const MAX_LEN := 1.5
const QUIZ_LEN := 4
const CHOICES := 3
const PENTA: Array[int] = [0, 2, 4, 7, 9]
const NOTE_COUNT := 5

## Additive timbres. parts: [ratio, amp, decay/s]; atk: attack s; glide: start pitch ratio and time;
## vib: [Hz, depth]; noise: breath/click amount; hold: sustained (flute / bow) with a short release.
const TIMBRES := {
	"bronze": {"parts": [[1.0, 1.0, 3.0], [1.59, 0.45, 6.0], [2.14, 0.25, 9.0], [2.65, 0.15, 12.0]], "atk": 0.004, "glide": [1.35, 0.06], "noise": 0.05},
	"bau": {"parts": [[1.0, 1.0, 1.6], [2.0, 0.35, 2.5], [3.0, 0.22, 3.0]], "atk": 0.01, "glide": [0.92, 0.18], "vib": [5.0, 0.012]},
	"flute": {"parts": [[1.0, 1.0, 0.0], [2.0, 0.12, 0.0], [3.0, 0.04, 0.0]], "atk": 0.07, "hold": true, "vib": [5.0, 0.004], "noise": 0.06},
	"pluck": {"parts": [[1.0, 1.0, 3.0], [2.0, 0.45, 4.5], [3.0, 0.2, 6.0], [4.0, 0.08, 8.0]], "atk": 0.003},
	"lute": {"parts": [[1.0, 1.0, 5.0], [2.0, 0.6, 7.0], [3.0, 0.35, 9.0], [4.0, 0.15, 11.0]], "atk": 0.002},
	"bow": {"parts": [[1.0, 1.0, 0.0], [2.0, 0.5, 0.0], [3.0, 0.33, 0.0], [4.0, 0.2, 0.0], [5.0, 0.12, 0.0]], "atk": 0.1, "hold": true, "vib": [5.5, 0.007]},
	"skin": {"parts": [[1.0, 1.0, 14.0], [1.7, 0.3, 20.0]], "atk": 0.002, "glide": [1.5, 0.05], "noise": 0.25},
	"bamboo": {"parts": [[1.0, 1.0, 7.0], [2.7, 0.35, 14.0]], "atk": 0.002, "noise": 0.08},
	"gong": {"parts": [[1.0, 1.0, 2.2], [1.52, 0.5, 3.0], [2.1, 0.35, 4.0], [2.9, 0.2, 5.5], [0.5, 0.3, 2.0]], "atk": 0.008, "glide": [1.04, 0.2]},
	"stone": {"parts": [[1.0, 1.0, 6.0], [2.76, 0.4, 10.0], [5.4, 0.15, 16.0]], "atk": 0.001, "noise": 0.1},
}


static func load_all() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


static func instruments(d: Dictionary) -> Array:
	return d.get("instruments", [])


static func inst(d: Dictionary, id: String) -> Dictionary:
	for i: Dictionary in instruments(d):
		if str(i["id"]) == id:
			return i
	return {}


static func text(i: Dictionary, field: String, lang: String) -> String:
	return str(i.get("%s_%s" % [field, lang], i.get("%s_vi" % field, "")))


static func has_keys(i: Dictionary) -> bool:
	return bool(i.get("keys", false))


# ---- notes & synthesis ----------------------------------------------------------------------------------

static func mtof(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## MIDI note of a pentatonic degree (0-4 = octave of the root, 5-9 = one octave up, negatives go down).
static func degree_midi(root: int, degree: int) -> int:
	var oct := floori(float(degree) / NOTE_COUNT)
	return root + 12 * oct + PENTA[posmod(degree, NOTE_COUNT)]


## One note of a timbre, dur seconds long (clamped to MAX_LEN), as raw floats in -1..1 (not normalised).
static func synth_note(timbre: String, midi: int, dur: float) -> PackedFloat32Array:
	var tp: Dictionary = TIMBRES.get(timbre, TIMBRES["pluck"])
	var n := int(minf(dur, MAX_LEN) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var f0 := mtof(midi)
	var parts: Array = tp["parts"]
	var atk := float(tp.get("atk", 0.005)) * SR
	var hold := bool(tp.get("hold", false))
	var glide: Array = tp.get("glide", [1.0, 0.0])
	var vib: Array = tp.get("vib", [0.0, 0.0])
	var noise := float(tp.get("noise", 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = midi * 31 + n
	var phase := 0.0
	var rel := minf(0.12 * SR, float(n) * 0.5)
	for i in n:
		var t := float(i) / SR
		var fr := f0
		var g0 := float(glide[0])
		var gt := float(glide[1])
		if gt > 0.0 and t < gt:
			fr *= lerpf(g0, 1.0, t / gt)
		if float(vib[1]) > 0.0:
			fr *= 1.0 + float(vib[1]) * sin(TAU * float(vib[0]) * t) * minf(1.0, t / 0.25)
		phase += TAU * fr / SR
		var s := 0.0
		for p: Array in parts:
			var env := 1.0 if hold else exp(-float(p[2]) * t)
			s += float(p[1]) * env * sin(phase * float(p[0]))
		if noise > 0.0:
			var ne := 1.0 if hold else exp(-60.0 * t)
			s += noise * ne * rng.randf_range(-1.0, 1.0)
		var e := minf(1.0, float(i) / maxf(atk, 1.0))
		if hold and i > n - int(rel):
			e *= float(n - i) / rel
		elif not hold:
			e *= minf(1.0, float(n - i) / (0.05 * SR))   # short fade so a clipped tail never clicks
		out[i] = s * e
	return out


## Scales a buffer so its loudest sample is `peak`.
static func normalize(buf: PackedFloat32Array, peak: float = 0.8) -> PackedFloat32Array:
	var m := 0.0001
	for v in buf:
		m = maxf(m, absf(v))
	var k := peak / m
	var out := buf.duplicate()
	for i in out.size():
		out[i] *= k
	return out


## The short lick of an instrument: its notes [[degree, start, dur], ...] mixed, never longer than MAX_LEN.
static func render_lick(i: Dictionary) -> PackedFloat32Array:
	var root := int(i.get("root", 60))
	var timbre := str(i.get("timbre", "pluck"))
	var total := int(MAX_LEN * SR)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var used := 0
	for n: Array in i.get("lick", []):
		var start := int(float(n[1]) * SR)
		if start >= total:
			continue
		var dur := minf(float(n[2]), MAX_LEN - float(n[1]))
		var tpl := synth_note(timbre, degree_midi(root, int(n[0])), dur)
		for k in tpl.size():
			if start + k < total:
				buf[start + k] += tpl[k]
		used = maxi(used, mini(start + tpl.size(), total))
	buf.resize(maxi(used, 1))
	return normalize(buf)


## One key of the 5-note pentatonic keyboard (degree 0-4).
static func render_key(i: Dictionary, degree: int) -> PackedFloat32Array:
	var dur := 0.7 if str(i.get("timbre", "")) == "flute" else 1.1
	return normalize(synth_note(str(i.get("timbre", "pluck")), degree_midi(int(i.get("root", 60)), degree), dur))


static func to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for k in buf.size():
		bytes.encode_s16(k * 2, int(clampf(buf[k], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = bytes
	return w


## Linear volume 0..1 from the user's settings: 0 when muted. Uses the effects volume ("sfx").
static func volume(save: Object) -> float:
	if save == null:
		return 0.5
	if bool(save.call("get_v", "mute", false)):
		return 0.0
	return clampf(float(save.call("get_v", "sfx", 0.8)), 0.0, 1.0)


# ---- quiz -----------------------------------------------------------------------------------------------

static func shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## "Which instrument?": QUIZ_LEN distinct instruments, each with CHOICES options. Same seed, same quiz.
## [{id: instrument id, options: [ids], answer: index}]
static func quiz(d: Dictionary, rng: RandomNumberGenerator) -> Array:
	var ids: Array = instruments(d).map(func(i): return str(i["id"]))
	var pool := ids.duplicate()
	shuffle(pool, rng)
	var out: Array = []
	for k in mini(QUIZ_LEN, pool.size()):
		var pid := str(pool[k])
		var others: Array = ids.filter(func(x): return x != pid)
		var opts: Array = [pid]
		while opts.size() < CHOICES and not others.is_empty():
			opts.append(others.pop_at(rng.randi_range(0, others.size() - 1)))
		shuffle(opts, rng)
		out.append({"id": pid, "options": opts, "answer": opts.find(pid)})
	return out


static func quiz_seeded(d: Dictionary, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return quiz(d, rng)


# ---- save (namespace ins_) ------------------------------------------------------------------------------

static func seen(save: Object) -> Array:
	var v: Variant = save.call("get_v", "ins_seen", [])
	return v if v is Array else []


static func mark_seen(save: Object, id: String) -> bool:
	var s := seen(save)
	if s.has(id):
		return false
	s.append(id)
	save.call("set_v", "ins_seen", s)
	return true


static func best(save: Object) -> int:
	return int(save.call("get_v", "ins_best", 0))


static func record_score(save: Object, score: int) -> bool:
	if score > best(save):
		save.call("set_v", "ins_best", score)
		return true
	return false
