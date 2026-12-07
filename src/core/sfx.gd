extends Node
## Audio: pooled SFX, looping music, narration. Missing files are silently skipped.

var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _cache: Dictionary = {}
var _music_name := ""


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


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_cache[path] = s
	return s


func play(name: String, vol: float = 1.0, pitch: float = 1.0) -> void:
	var s := _load("res://assets/audio/sfx_%s.wav" % name)
	if s == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.volume_db = linear_to_db(clampf(vol * float(Save.get_v("sfx", 0.8)), 0.0001, 1.0))
			p.pitch_scale = pitch + randf_range(-0.05, 0.05)
			p.play()
			return


func music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	var s := _load("res://assets/audio/music_%s.wav" % name)
	if s == null:
		_music.stop()
		return
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = (s as AudioStreamWAV).data.size() / 2
	_music.stream = s
	_apply_music_volume()
	_music.play()


func _apply_music_volume() -> void:
	_music.volume_db = linear_to_db(clampf(float(Save.get_v("music", 0.55)) * 0.6, 0.0001, 1.0))


func refresh_volume() -> void:
	_apply_music_volume()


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
