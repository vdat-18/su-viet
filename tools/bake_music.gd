extends SceneTree
## Renders the ten loops of src/core/music.gd to assets/audio/loop_<mood>.res (QOA-compressed AudioStreamWAV), so the
## game loads its music instead of synthesising it on the main thread. Run it again after any change to the mood
## table or the synthesis code:
##   bash tools/godot.sh --headless --path . -s res://tools/bake_music.gd              bake, then check
##   bash tools/godot.sh --headless --path . -s res://tools/bake_music.gd -- --check   check only, writes nothing
## The check plays each file through the engine's mixer, across the loop point, and compares it sample by sample with
## the fresh synthesis repeated end to end (at 12 kHz), and with the synthesis played by the mixer (at its own rate).

const MIN_SNR := 25.0       # dB, file against synthesis
const MIN_SEAM := 25.0      # dB, the same within EDGE samples of the join
const LAG := 2              # the mixer's interpolation delay, in samples
const EDGE := 512           # samples compared on each side of the loop point

var _failed := 0


func _init() -> void:
	var music: Node = (load("res://src/core/music.gd") as GDScript).new()
	var check_only := OS.get_cmdline_user_args().has("--check")
	var specs: Dictionary = music.call("_specs")
	var total := 0
	for mood: String in specs:
		var raw: AudioStreamWAV = music.call("_synth", specs[mood], mood)
		var path := str(music.call("loop_path", mood))
		if not check_only:
			_bake(raw, path, int(music.call("_stamp", mood)))
		var size := FileAccess.get_file_as_bytes(path).size()
		total += size
		_check(mood, raw, music.call("_load_loop", mood), size)
	music.free()
	print("bake_music: %d loops, %d bytes, %d failed" % [specs.size(), total, _failed])
	quit(1 if _failed > 0 else 0)


func _bake(raw: AudioStreamWAV, path: String, stamp: int) -> void:
	var qoa := AudioStreamWAV.load_from_buffer(_wav_bytes(raw), {"compress/mode": 2})
	qoa.loop_mode = AudioStreamWAV.LOOP_FORWARD
	qoa.loop_begin = 0
	qoa.loop_end = raw.loop_end
	qoa.set_meta("stamp", stamp)
	var err := ResourceSaver.save(qoa, path)
	if err != OK:
		push_error("cannot write %s: %s" % [path, error_string(err)])


func _wav_bytes(w: AudioStreamWAV) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_data("RIFF".to_ascii_buffer())
	b.put_u32(36 + w.data.size())
	b.put_data("WAVEfmt ".to_ascii_buffer())
	b.put_u32(16)
	b.put_u16(1)
	b.put_u16(1)
	b.put_u32(w.mix_rate)
	b.put_u32(w.mix_rate * 2)
	b.put_u16(2)
	b.put_u16(16)
	b.put_data("data".to_ascii_buffer())
	b.put_u32(w.data.size())
	b.put_data(w.data)
	return b.data_array


func _check(mood: String, raw: AudioStreamWAV, baked: AudioStreamWAV, size: int) -> void:
	if baked == null:
		_failed += 1
		print("FAIL %s: no file, or it was baked from an older mood table" % mood)
		return
	var n := raw.loop_end
	var a := PackedFloat32Array()
	a.resize(n + EDGE)
	for i in range(LAG, n + EDGE):
		a[i] = raw.data.decode_s16(((i - LAG) % n) * 2) / 32768.0
	var step := AudioServer.get_mix_rate() / float(raw.mix_rate)
	var b := _render(baked, n + EDGE, step)
	# the same join at the rate the game plays it, where positions fall between samples
	var m := int(n * step)
	var fine := _snr(_render(raw, m + EDGE, 1.0), _render(baked, m + EDGE, 1.0), m - EDGE, m + EDGE)
	var snr := _snr(a, b, 0, n)
	var seam := _snr(a, b, n - EDGE, n + EDGE)
	# biggest sample-to-sample step at the join, against the biggest inside the loop
	var inside := 0.0
	for i in range(1, n - 1):
		inside = maxf(inside, absf(b[i] - b[i - 1]))
	var join := 0.0
	for i in range(n + LAG - 1, n + LAG + 2):
		join = maxf(join, absf(b[i] - b[i - 1]))
	var ok := baked.format == AudioStreamWAV.FORMAT_QOA and baked.mix_rate == raw.mix_rate \
		and baked.loop_mode == raw.loop_mode and baked.loop_begin == 0 and baked.loop_end == n \
		and absf(baked.get_length() - raw.get_length()) < 0.5 / raw.mix_rate \
		and snr >= MIN_SNR and seam >= MIN_SEAM and fine >= MIN_SEAM and join <= inside
	if not ok:
		_failed += 1
	print("%s %-8s %6d samples %5.2f s  %6d bytes  snr %.1f dB  at the join %.1f / %.1f dB  step at join %.4f (max inside %.4f)" % [
		"ok  " if ok else "FAIL", mood, n, raw.get_length(), size, snr, seam, fine, join, inside])


## The first count frames as the engine's mixer plays them; speed = mix rate / file rate gives one frame per sample.
func _render(w: AudioStreamWAV, count: int, speed: float) -> PackedFloat32Array:
	var pb := w.instantiate_playback()
	pb.start(0.0)
	var out := PackedFloat32Array()
	while out.size() < count:
		var got: PackedVector2Array = pb.mix_audio(speed, mini(4096, count - out.size()))
		if got.is_empty():
			break
		for v in got:
			out.append(v.x)
	out.resize(count)
	return out


func _snr(a: PackedFloat32Array, b: PackedFloat32Array, from: int, to: int) -> float:
	var sig := 0.0
	var err := 0.0
	for i in range(from, to):
		sig += a[i] * a[i]
		err += (a[i] - b[i]) * (a[i] - b[i])
	return 10.0 * log(maxf(sig, 1e-12) / maxf(err, 1e-12)) / log(10.0)
