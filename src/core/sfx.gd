extends Node
## Audio: pooled SFX, looping music, narration. Missing files are silently skipped.

var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _cache: Dictionary = {}
var _music_name := ""
var _amb: Array[AudioStreamPlayer] = []  # two players so ambiences can cross-fade
var _amb_i := 0
var _amb_name := ""
var _amb_owner := 0
var _amb_gain: Array[float] = [0.0, 0.0]
var _cue: AudioStreamPlayer
## Shortest real time (seconds) between two plays of the same sound; ids not listed are not limited.
const MIN_GAP := {"finisher": 0.15, "special_ready": 1.0, "arrow_rain": 0.3, "spear_charge": 0.3,
	"oar_sweep": 0.3, "perfect_dodge": 0.2, "windup": 0.45, "boss_phase": 1.5, "mastery": 1.0,
	"click": 0.05}
## Sounds asked for by name that borrow another file.
const ALIAS := {"coin": "upgrade"}
var _last: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	for i in 2:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_amb.append(p)
	_cue = AudioStreamPlayer.new()
	add_child(_cue)


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
		_cache[path] = s  # a miss is not remembered: on the web the narration arrives after start
	return s


## False when nothing started: no such file, rate-limited, or every player busy.
func play(name: String, vol: float = 1.0, pitch: float = 1.0) -> bool:
	name = ALIAS.get(name, name)
	var s := _load("res://assets/audio/sfx_%s.wav" % name)
	if s == null:
		return false
	var now := Time.get_ticks_msec()
	if MIN_GAP.has(name) and _last.has(name) and now - int(_last[name]) < int(float(MIN_GAP[name]) * 1000.0):
		return false
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.volume_db = linear_to_db(clampf(vol * float(Save.get_v("sfx", 0.8)), 0.0001, 1.0))
			p.pitch_scale = pitch + randf_range(-0.05, 0.05)
			p.play()
			_last[name] = now
			return true
	return false


func music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	# Procedural music (core/music.gd) takes over when it is installed as the Music autoload.
	var pm := get_node_or_null("/root/Music")
	if pm:
		_music.stop()
		if name == "":
			pm.call("stop")
		else:
			pm.call("play", name)
		return
	var s := _load("res://assets/audio/music_%s.wav" % name)
	if s == null:
		_music.stop()
		return
	_set_loop(s)
	_music.stream = s
	_apply_music_volume()
	_music.play()


## Loop the whole file. loop_end counts samples; data.size() would be wrong for compressed (QOA) imports.
func _set_loop(s: AudioStream) -> void:
	var w := s as AudioStreamWAV
	if w:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)


## Cross-fade to a looping background ambience ("" = silence). Follows the SFX volume.
## owner lets a screen that is being freed release only its own ambience.
func ambience(name: String, owner: Object = null) -> void:
	if Save.get_v("low_fx", false):
		name = ""
	_amb_owner = owner.get_instance_id() if owner else 0
	if name == _amb_name:
		return
	_amb_name = name
	_amb_i = 1 - _amb_i
	_amb_gain[_amb_i] = 0.0
	var p := _amb[_amb_i]
	p.stop()
	var s := _load("res://assets/audio/amb_%s.wav" % name) if name != "" else null
	if s:
		_set_loop(s)
		p.stream = s
		p.volume_db = -80.0
		p.play()


func release_ambience(owner: Object) -> void:
	if owner.get_instance_id() == _amb_owner:
		ambience("")
		_cue.stop()


## One-shot musical cue (drum, flute...). Follows the music volume.
func cue(name: String) -> void:
	var s := _load("res://assets/audio/cue_%s.wav" % name)
	if s == null:
		return
	_cue.stream = s
	_cue.volume_db = linear_to_db(clampf(float(Save.get_v("music", 0.55)) * 0.8, 0.0001, 1.0))
	_cue.play()


func _process(delta: float) -> void:
	var vol := float(Save.get_v("sfx", 0.8)) * 0.45
	for i in _amb.size():
		var p := _amb[i]
		if not p.playing:
			continue
		var target := 1.0 if i == _amb_i and _amb_name != "" else 0.0
		_amb_gain[i] = move_toward(_amb_gain[i], target, delta / maxf(Engine.time_scale, 0.01) * 0.9)
		p.volume_db = linear_to_db(clampf(_amb_gain[i] * vol, 0.0001, 1.0))
		if target == 0.0 and _amb_gain[i] <= 0.0:
			p.stop()


func _apply_music_volume() -> void:
	_music.volume_db = linear_to_db(clampf(float(Save.get_v("music", 0.55)) * 0.6, 0.0001, 1.0))


func refresh_volume() -> void:
	_apply_music_volume()
	var pm := get_node_or_null("/root/Music")
	if pm:
		pm.call("refresh_volume")


func speak(path: String) -> void:
	_voice.stop()
	if not bool(Save.get_v("voice", true)):
		return
	var s := _load(path)
	if s:
		_voice.stream = s
		_voice.volume_db = 0.0
		_voice.play()


func stop_voice() -> void:
	_voice.stop()
