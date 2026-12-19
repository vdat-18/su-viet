extends Node
## Web only: the narration (about 20 MB) is left out of index.pck so the game starts sooner.
## It sits next to the page as voice.pck (made by tools/make_voice_pck.gd), is fetched in the background
## and mounted when it arrives; until then screens behave as for a line with no recording.

const SAMPLE := "res://assets/audio/vo/ep01_hongbang_intro0.mp3"
const GROUP := "voice_listeners"
const TARGET := "/tmp/voice.pck"  # in-memory file system: not kept in the browser's storage


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web") or ResourceLoader.exists(SAMPLE):
		return
	if load("res://src/core/data_saver.gd").should_skip_voice_download():  # data-saver mode: skip the 39 MB voice pack
		return
	var http := HTTPRequest.new()
	http.download_file = TARGET
	http.accept_gzip = false  # the browser has already unpacked the response; a second pass fails
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray):
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			if mount(TARGET):
				get_tree().call_group(GROUP, "voice_ready")  # screens that listed the recordings
		http.queue_free())
	http.request(str(JavaScriptBridge.eval("new URL('voice.pck', window.location.href).href", true)))


static func mount(path: String) -> bool:
	return ProjectSettings.load_resource_pack(path, false)
