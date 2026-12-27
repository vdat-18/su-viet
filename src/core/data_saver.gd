class_name DataSaver
extends RefCounted
## "Data saver" for weak phones and expensive mobile data. Static helpers only (no autoload, no node).
## Save keys: ds_mode ("auto" | "on" | "off", default "auto"), ds_voice (bool, download the narration, default true).
## The game itself does NOT call this yet: the coordinator wires it (see the report: voicepack.gd, platform.gd).
## Every decision is a pure function that takes its inputs as parameters, so tests can feed made-up values.

const MODES := ["auto", "on", "off"]
const VOICE_MB := 39    # all narration (voice_<ep>.pck packs, total), fetched per episode on demand on the web
const VOICE_PACKS := 39       # number of per-episode packs
const VOICE_PACK_MAX_MB := 3  # the biggest single pack: what one episode can cost
const CORE_MB := 14     # index.pck, always needed (pictures of the episodes come later: artpack.gd)
const VOICE_SAMPLE := "res://assets/audio/vo/ep01_hongbang_intro0.mp3"  # present once voice.pck is mounted
const SLOW_TYPES := ["slow-2g", "2g", "3g"]


# ---------------------------------------------------------------- pure decisions
static func norm_mode(m: Variant) -> String:
	var s := str(m)
	return s if MODES.has(s) else "auto"


## Is this connection type slow? `effective_type` is navigator.connection.effectiveType ("" = unknown).
static func is_slow_type(effective_type: String) -> bool:
	return SLOW_TYPES.has(effective_type.to_lower())


## A weak phone: four cores or fewer, or 2 GB or less. Zero means "not reported".
static func low_end(cores: int, memory_gb: float) -> bool:
	return (cores > 0 and cores <= 4) or (memory_gb > 0.0 and memory_gb <= 2.0)


## Should the lighter art / fewer effects be used?  on = yes, off = no, auto = when the network or device suggests it.
static func decide_reduce_art(mode: String, save_data: bool, slow: bool, weak: bool) -> bool:
	match norm_mode(mode):
		"on":
			return true
		"off":
			return false
	return save_data or slow or weak


## Should the narration download be skipped?
## No wish for narration -> skip. Mode "on" -> skip. Mode "off" -> follow the wish only. Auto -> also skip on a saver / slow network.
static func decide_skip_voice(mode: String, wants_voice: bool, save_data: bool, slow: bool) -> bool:
	if not wants_voice:
		return true
	match norm_mode(mode):
		"on":
			return true
		"off":
			return false
	return save_data or slow


## Megabytes still to be downloaded after the first page: the narration only, and only if it is wanted and not here yet.
static func remaining_mb(voice_loaded: bool, skip_voice: bool) -> int:
	return 0 if (voice_loaded or skip_voice) else VOICE_MB


## Total download of the whole game for a first visit with these choices.
static func total_mb(skip_voice: bool) -> int:
	return CORE_MB + (0 if skip_voice else VOICE_MB)


## What to tell the player: a list of hint keys (strings are in src/data/ui/data_saver.json).
static func hints(save_data: bool, slow: bool, weak: bool, mode: String, low_fx_on: bool) -> Array[String]:
	var out: Array[String] = []
	if save_data:
		out.append("ds_net_saver")
	if slow:
		out.append("ds_net_slow")
	if weak:
		out.append("ds_dev_weak")
	if (save_data or slow or weak) and norm_mode(mode) == "off":
		out.append("ds_tip_auto")
	if (slow or weak) and not low_fx_on and norm_mode(mode) != "on":
		out.append("ds_tip_lowfx")
	if out.is_empty():
		out.append("ds_all_good")
	return out


# ---------------------------------------------------------------- browser probes (safe anywhere)
static func _js(code: String) -> Variant:
	if not OS.has_feature("web"):
		return null
	return JavaScriptBridge.eval(code, true)


## navigator.connection.saveData ("Data Saver" switched on in the browser). False when unknown.
static func is_save_data() -> bool:
	var v: Variant = _js("(function(){var c=navigator.connection||navigator.mozConnection||navigator.webkitConnection;return (c&&c.saveData)?1:0})()")
	return v != null and int(v) == 1


## navigator.connection.effectiveType, or "" when the browser does not tell.
static func effective_type() -> String:
	var v: Variant = _js("(function(){var c=navigator.connection||navigator.mozConnection||navigator.webkitConnection;return (c&&c.effectiveType)?String(c.effectiveType):''})()")
	return str(v) if v != null else ""


static func is_slow_network() -> bool:
	return is_slow_type(effective_type())


## True on a weak phone. Web: navigator.hardwareConcurrency / deviceMemory; elsewhere: OS processor count.
static func low_end_hint() -> bool:
	var cores := OS.get_processor_count()
	var mem := 0.0
	if OS.has_feature("web"):
		var c: Variant = _js("navigator.hardwareConcurrency || 0")
		var m: Variant = _js("navigator.deviceMemory || 0")
		cores = int(c) if c != null else 0
		mem = float(m) if m != null else 0.0
	return low_end(cores, mem)


# ---------------------------------------------------------------- saved choices
static func mode() -> String:
	return norm_mode(Save.get_v("ds_mode", "auto"))


static func set_mode(m: String) -> void:
	Save.set_v("ds_mode", norm_mode(m))


static func wants_voice() -> bool:
	return bool(Save.get_v("ds_voice", true))


static func set_wants_voice(on: bool) -> void:
	Save.set_v("ds_voice", on)


static func voice_loaded() -> bool:
	var vp: int = load("res://src/core/voicepack.gd").unloaded_mb()
	if vp >= 0:
		return vp == 0  # per-episode packs: everything is here only when no pack is left
	return ResourceLoader.exists(VOICE_SAMPLE)


## Call before fetching voice.pck.
static func should_skip_voice_download() -> bool:
	return decide_skip_voice(mode(), wants_voice(), is_save_data(), is_slow_network())


## Call where art / effects can be made lighter (same idea as Save "low_fx").
static func should_reduce_art() -> bool:
	return decide_reduce_art(mode(), is_save_data(), is_slow_network(), low_end_hint())


## Megabytes of narration still to come. With per-episode packs (web) the real manifest numbers are used
## (VoicePack.unloaded_mb(), -1 when unknown), otherwise the total of the one big pack.
static func mb_left() -> int:
	var skip := should_skip_voice_download()
	var vp: int = load("res://src/core/voicepack.gd").unloaded_mb()
	if vp >= 0 and not skip:
		return vp
	return remaining_mb(voice_loaded(), skip)
