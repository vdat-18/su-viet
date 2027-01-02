extends Node
## Scene router. Every screen is a script that builds its own nodes.

const SCENES := {
	"menu": "res://src/ui/menu.gd",
	"timeline": "res://src/ui/timeline.gd",
	"story": "res://src/ui/story.gd",
	"run": "res://src/game/run.gd",
	"first_tide": "res://src/game/first_tide.gd",
	"results": "res://src/ui/results.gd",
	"mastery": "res://src/ui/mastery.gd",
	"codex": "res://src/ui/codex.gd",
	"tutor": "res://src/ui/tutor_screen.gd",
	"settings": "res://src/ui/settings.gd",
	"teacher": "res://src/ui/teacher.gd",
	"shop": "res://src/ui/shop.gd",
	"vocab": "res://src/ui/vocab.gd",
	"review": "res://src/ui/review.gd",
	"order": "res://src/ui/order_game.gd",
	"classroom": "res://src/ui/classroom.gd",
	"explore": "res://src/ui/explore.gd",
	"daily": "res://src/ui/daily.gd",
	"album": "res://src/ui/album.gd",
	"vnmap": "res://src/ui/vnmap.gd",
	"minigames": "res://src/ui/minigames.gd",
	"people": "res://src/ui/people.gd",
	"endless": "res://src/ui/endless.gd",
	"parent": "res://src/ui/parent.gd",
	"notebook": "res://src/ui/notebook.gd",
	"certificate": "res://src/ui/certificate.gd",
	"transfer": "res://src/ui/transfer.gd",
	"minigames2": "res://src/ui/minigames2.gd",
	"crossroads": "res://src/ui/crossroads.gd",
	"duel": "res://src/ui/duel.gd",
	"wardrobe": "res://src/ui/wardrobe.gd",
	"yearline": "res://src/ui/yearline.gd",
	"glossary": "res://src/ui/glossary.gd",
	"picquiz": "res://src/ui/picquiz.gd",
	"listen": "res://src/ui/listen.gd",
	"journal": "res://src/ui/journal.gd",
	"profiles": "res://src/ui/profiles.gd",
	"classquiz": "res://src/ui/classquiz.gd",
	"worksheet": "res://src/ui/worksheet.gd",
	"today": "res://src/ui/today.gd",
	"factcheck": "res://src/ui/factcheck.gd",
	"dynasties": "res://src/ui/dynasties.gd",
	"exam": "res://src/ui/exam.gd",
	"lesson": "res://src/ui/lesson.gd",
	"playtest": "res://src/ui/playtest.gd",
	"sorter": "res://src/ui/sorter.gd",
	"compare": "res://src/ui/compare.gd",
	"crossword": "res://src/ui/crossword.gd",
	"whoami": "res://src/ui/whoami.gd",
	"flashcards": "res://src/ui/flashcards.gd",
	"memory": "res://src/ui/memory.gd",
	"battle_puzzle": "res://src/ui/battle_puzzle.gd",
	"poems": "res://src/ui/poems.gd",
	"cause_effect": "res://src/ui/cause_effect.gd",
	"heritage": "res://src/ui/heritage.gd",
	"daily_life": "res://src/ui/daily_life.gd",
	"keymap": "res://src/ui/keymap_screen.gd",
	"party": "res://src/ui/party.gd",
	"guess_year": "res://src/ui/guess_year.gd",
	"can_chi": "res://src/ui/can_chi.gd",
	"names_capitals": "res://src/ui/names_capitals.gd",
	"street_names": "res://src/ui/street_names.gd",
	"hero_match": "res://src/ui/hero_match.gd",
	"instruments": "res://src/ui/instruments.gd",
	"tide_game": "res://src/ui/tide_game.gd",
	"march_run": "res://src/ui/march_run.gd",
	"crossbow_game": "res://src/ui/crossbow.gd",
	"wall_defense": "res://src/ui/wall_defense.gd",
	"tactics_grid": "res://src/ui/tactics_grid.gd",
	"anachron": "res://src/ui/anachron.gd",
	"two_views": "res://src/ui/two_views.gd",
	"world_time": "res://src/ui/world_time.gd",
	"old_names": "res://src/ui/old_names.gd",
	"relations": "res://src/ui/relations.gd",
	"mutators": "res://src/ui/mutators.gd",
	"campaign_maps": "res://src/ui/campaign_maps.gd",
	"dike": "res://src/ui/dike.gd",
	"letters": "res://src/ui/letters.gd",
	"quiz_maker": "res://src/ui/quiz_maker.gd",
	"folk_games": "res://src/ui/folk_games.gd",
	"trade_ports": "res://src/ui/trade_ports.gd",
	"card_battle": "res://src/ui/card_battle.gd",
	"courier": "res://src/ui/courier.gd",
	"bronze_cast": "res://src/ui/bronze_cast.gd",
	"tunnels": "res://src/ui/tunnels.gd",
	"boss_rush": "res://src/ui/boss_rush.gd",
	"excavation": "res://src/ui/excavation.gd",
	"envoy_duel": "res://src/ui/envoy_duel.gd",
	"festival": "res://src/ui/festival.gd",
	"supply_run": "res://src/ui/supply_run.gd",
	"home_province": "res://src/ui/home_province.gd",
	"court_swipe": "res://src/ui/court_swipe.gd",
	"women_history": "res://src/ui/women_history.gd",
	"ethnic_groups": "res://src/ui/ethnic_groups.gd",
	"sea_islands": "res://src/ui/sea_islands.gd",
	"teach_pupil": "res://src/ui/teach_pupil.gd",
	"reforms_compare": "res://src/ui/reforms_compare.gd",
	"vn_world": "res://src/ui/vn_world.gd",
	"heritage_passport": "res://src/ui/heritage_passport.gd",
	"what_if": "res://src/ui/what_if.gd",
	"tour_mode": "res://src/ui/tour_mode.gd",
	"ho_chi_minh": "res://src/ui/ho_chi_minh.gd",
	"timeline_twist": "res://src/ui/timeline_twist.gd",
	"map_trail": "res://src/ui/map_trail.gd",
	"proverb_hist": "res://src/ui/proverb_hist.gd",
	"family_quiz": "res://src/ui/family_quiz.gd",
	"mini_museum": "res://src/ui/mini_museum.gd",
	"chain_react": "res://src/ui/chain_react.gd",
	"day_in_life": "res://src/ui/day_in_life.gd",
	"sound_clue": "res://src/ui/sound_clue.gd",
	"year_ladder": "res://src/ui/year_ladder.gd",
	"century_clock": "res://src/ui/century_clock.gd",
	"map_legend_reader": "res://src/ui/map_legend_reader.gd",
	"ask_the_source": "res://src/ui/ask_the_source.gd",
	"source_types_lab": "res://src/ui/source_types_lab.gd",
	"script_story": "res://src/ui/script_story.gd",
	"in_tranh_dong_ho": "res://src/ui/in_tranh_dong_ho.gd",
	"nong_lich": "res://src/ui/nong_lich.gd",
	"hoi_chuyen_ong_ba": "res://src/ui/hoi_chuyen_ong_ba.gd",
	"hai_nua_ban_do": "res://src/ui/hai_nua_ban_do.gd",
	"banh_chung": "res://src/ui/banh_chung.gd",
	"detective": "res://src/ui/detective.gd",
	"role_story": "res://src/ui/role_story.gd",
	"era_runner": "res://src/ui/era_runner.gd",
	"data_saver": "res://src/ui/data_saver.gd",
	"bedtime": "res://src/ui/bedtime.gd",
	"access_panel": "res://src/ui/access_panel.gd",
	"citadel_walk": "res://src/ui/citadel_walk.gd",
	"brush_write": "res://src/ui/brush_write.gd",
	"merge_eras": "res://src/ui/merge_eras.gd",
	"comic_maker": "res://src/ui/comic_maker.gd",
	"word_chain": "res://src/ui/word_chain.gd",
	"millionaire": "res://src/ui/millionaire.gd",
	"block_build": "res://src/ui/block_build.gd",
	"match_three": "res://src/ui/match_three.gd",
	"pottery": "res://src/ui/pottery.gd",
	"game_picker": "res://src/ui/game_picker.gd",
	"word_guess": "res://src/ui/word_guess.gd",
	"share_card": "res://src/ui/share_card.gd",
	"privacy_page": "res://src/ui/privacy_page.gd",
	"bingo": "res://src/ui/bingo.gd",
	"blitz": "res://src/ui/blitz.gd",
	"stats": "res://src/ui/stats.gd",
	"mapquiz": "res://src/ui/mapquiz.gd",
	"tactics_codex": "res://src/ui/tactics_codex.gd",
	"first_run": "res://src/ui/first_run.gd",
	"search": "res://src/ui/search.gd",
	"season": "res://src/ui/season.gd",
	"gallery": "res://src/ui/gallery.gd",
	"jigsaw": "res://src/ui/jigsaw.gd",
	"journey": "res://src/ui/journey.gd",
	"spotdiff": "res://src/ui/spotdiff.gd",
	"drum": "res://src/ui/drum.gd",
	"surprise": "res://src/ui/surprise.gd",
	"stickers": "res://src/ui/stickers.gd",
	"colouring": "res://src/ui/colouring.gd",
	"storyline": "res://src/ui/storyline.gd",
	"village": "res://src/ui/village.gd",
	"river": "res://src/ui/river.gd",
	"quests": "res://src/ui/quests.gd",
	"grade": "res://src/ui/grade.gd",
	"kidstory": "res://src/ui/kidstory.gd",
	"vo_duong": "res://src/ui/vo_duong.gd",
	"model_room": "res://src/view3d/model_room.gd",
}
const Playtime := preload("res://src/core/playtime.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Warmup := preload("res://src/core/warmup.gd")
const ViewPref := preload("res://src/core/view_pref.gd")
const Telex := preload("res://src/core/telex.gd")

const Pal := preload("res://src/core/palette.gd")
const TOAST_MARK := 28.0
const TOAST_MAX := 3
const TOAST_MAX_BATTLE := 1   # one message at a time over a fight
const TOAST_DROP := 12.0
const FADE_OUT := 0.10
const FADE_IN := 0.14

var ui: Control
var holder: Control
var fade: ColorRect
var toast_box: VBoxContainer
var current: Node = null
var _busy := false        # a screen change is on its way: further ones are ignored until the new screen is in
var _fade_tw: Tween
var _opening: Control     # the "opening" card, on top of the fade; made when first needed
var _drum: TextureRect    # on it
var _held: Resource       # the script of the screen that opens next
var _toast_w := 600.0
var _shots: Array = []
var _frame := 0


func _ready() -> void:
	Fx.main = self
	Keymap.apply_saved()
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = Control.new()
	ui.theme = UI.make_theme()
	UI.full(ui)
	add_child(ui)
	holder = Control.new()
	UI.full(holder)
	ui.add_child(holder)
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.offset_left = -330.0
	toast_box.offset_right = 330.0
	toast_box.offset_top = 96.0
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.theme = ui.theme
	var toast_layer := CanvasLayer.new()  # own canvas: a battle's Camera2D must not move the toasts off screen
	toast_layer.layer = 0                 # still under the battle HUD and its panels
	add_child(toast_layer)
	toast_layer.add_child(toast_box)
	fade = ColorRect.new()
	fade.color = Color(0.1, 0.05, 0.02, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(fade)
	var cover := CanvasLayer.new()  # own canvas over the battle HUD (5) and its camera
	cover.layer = 50
	add_child(cover)
	cover.add_child(fade)
	ui.add_child(preload("res://src/ui/rotate_hint.gd").new())  # portrait hint on phones
	ui.add_child(preload("res://src/ui/mute_button.gd").new())  # one-tap mute everywhere outside battle
	Save.codex_unlocked.connect(func(id):
		if _in_battle():
			return  # a record picked up in a fight flies to its counter; its name and label come after the wave
		var c: Dictionary = Data.codex.get(id, {})
		toast(Loc.t("new_card") + ": " + Loc.pick(c.get("title", id)), UI.GOLD))
	Save.save_failed.connect(func(): _show_notice(Loc.t("save_failed")))  # never kept back, a fight or not
	Save.save_recovered.connect(func(kind: String): _show_notice(Loc.t("ss_recovered_" + kind)))
	for a in _user_args():
		if a.begins_with("--shots="):
			for n in a.substr(8).split(","):
				_shots.append(int(n))
	var start: String = "menu"
	var forced := false
	for a in _user_args():
		if a.begins_with("--scene="):
			start = a.substr(8)
			forced = true
	# a brand-new visitor (no progress, never saw it) is asked once how they want to play
	if not forced and not (Save.d["seen"] as Array).has("first_run") and (Save.get_v("done") as Dictionary).is_empty() and int(Save.get_v("runs", 0)) == 0:
		start = "first_run"
	if not forced and wants_3d(_query("3d")):   # play/?3d=1 on any host: straight into a 3D battle, &ep=ep08 picks one
		start = "run"
		_start_args = {"episode": battle_3d(_query("ep")), "view": "3d", "trial": true}   # of a battle that is still locked it is a look, not a lesson
	get_window().size_changed.connect(func(): UI.fit_canvas(get_window(), not UI._wide_ok), CONNECT_DEFERRED)  # inside the signal, the engine puts its old margins back afterwards: a squeezed picture
	add_child(Playtime.new())
	if Telex.wanted():
		add_child(Telex.new())  # after the screens in the tree, so it sees every key before they do
	add_child(preload("res://src/core/webguard.gd").new())  # pause on tab switch, slow-device hint
	add_child(preload("res://src/core/voicepack.gd").new())  # web: narration arrives after start
	if Warmup.staged_here(forced):
		_boot(start)
	else:
		await _swap(start, _args_from_cmdline())
		_tell_page(true)


## Web: compile the battle while the loading page still covers the canvas, then show the first screen. The canvas holds
## the opening card meanwhile, in case the page uncovers it early.
func _boot(start: String) -> void:
	_tell_page(false)
	_busy = true
	fade.color.a = 1.0
	_show_opening({"vi": "Đang mở sách…", "en": "Opening the book…"})
	var primer := Warmup.Primer.new()
	holder.add_child(primer)  # under the fade
	await get_tree().process_frame
	await get_tree().process_frame  # drawn by now
	primer.queue_free()
	await Warmup.warm_battle(get_tree())
	await _swap(start, _args_from_cmdline())
	await _reveal()
	add_child(Warmup.Idle.new(Warmup.BATTLE + Warmup.LATER))
	_tell_page(true)


## The web page keeps its loading cover until the game says it is ready; false = still preparing (site/web_shell.html).
func _tell_page(ready: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("typeof window.__gameReady === 'function' && window.__gameReady(%s)" % ("true" if ready else "false"), true)


func _process(delta: float) -> void:
	_battle_step(delta)
	if _opening != null and _opening.visible and not UI.ACCESS.reduce_motion():
		_drum.offset_transform_rotation += minf(delta, 0.05) * TAU * 0.3  # a long frame does not make it jump
	if _shots.is_empty():
		return
	_frame += 1
	if _shots.has(_frame):
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute("res://tools/.cache/shots")
		img.save_png("res://tools/.cache/shots/shot_%05d.png" % _frame)
	if _frame > int(_shots.max()) + 2:
		get_tree().quit()


## Command-line user args. On the web they can also come from "?args=--scene=run,--ep=ep20_x" but only when the
## page itself is served from localhost (a developer measuring speed); a public page ignores the query.
func _user_args() -> PackedStringArray:
	var out := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var host := str(JavaScriptBridge.eval("window.location.hostname", true))
		if host == "localhost" or host == "127.0.0.1":
			var q := _query("args")
			if q != "":
				out.append_array(q.split(","))
	return out


var _start_args := {}   # of the first screen, from the page address


## One value of the page address ("" = not there, or not on the web).
func _query(key: String) -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('%s') || ''" % key, true))


## Pure: does ?3d=... ask for the 3D trial?
static func wants_3d(value: String) -> bool:
	return value in ["1", "true", "yes"]


## The battle that play/?3d=1&ep=... names, by its whole id or the part before the "_"; anything else is the first 3D battle.
static func battle_3d(name: String) -> String:
	for ep: Dictionary in Data.episodes:
		if name != "" and name in [str(ep["id"]), str(ep["id"]).get_slice("_", 0)]:
			return str(ep["id"])
	return "ep11_bachdang938"


func _args_from_cmdline() -> Dictionary:
	var out := _start_args.duplicate()
	for a in _user_args():
		if a.begins_with("--ep="):
			out["episode"] = a.substr(5)
		elif a.begins_with("--view="):  # dev: --view=3d
			out["view"] = a.substr(7)
		elif a.begins_with("--model="):  # dev: model_room shows this one (name or name/variant)
			out["model"] = a.substr(8)
		elif a.begins_with("--act=") or a.begins_with("--turn="):  # ... doing this, seen from this side
			out[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
		elif a == "--scene=run" and not out.has("view"):  # dev: without --view=3d the 2D picture, whatever the settings say
			out["view"] = "2d"
		elif a == "--bot":  # dev: the test bot plays (web too)
			out["bot"] = true
		elif a == "--boss":  # dev: only the commander and his guard
			out["boss_only"] = true
		elif a.begins_with("--stage="):  # dev: src/view3d/dev_stage.gd
			out["stage"] = a.substr(8)
		elif a == "--nobrief":  # dev: skip the briefing screen
			out["no_brief"] = true
		elif a.begins_with("--scrolls="):  # dev: preview the results screen with collected records
			out["scrolls"] = Array(a.substr(10).split(","))
			out["win"] = true
			out["stars"] = 2
	return out


func goto(scene: String, args: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	if _fade_tw != null:
		_fade_tw.kill()
	if _opening != null:
		_opening.hide()
	_fade_tw = create_tween()
	_fade_tw.tween_property(fade, "color:a", 1.0, FADE_OUT)
	await _fade_tw.finished
	var path: String = SCENES.get(scene, SCENES["menu"])
	var cold := Warmup.is_cold(path)
	if cold:  # the swap will hold the picture still: say so first
		_show_opening({"vi": "Đang vào trận…", "en": "Entering the battle…"} if scene == "run" else {"vi": "Đang mở…", "en": "Opening…"})
		await get_tree().process_frame
		await get_tree().process_frame  # drawn by now
		_held = load(path) if ResourceLoader.exists(path) else null  # compiled in one frame, built in the next
		await get_tree().process_frame
	elif scene == "run":  # built over several frames: only the drum turns meanwhile
		_show_opening({})
	await _swap(scene, args)
	await _reveal()


## After a swap: take the cover off. The next screen change is free after one frame (taps made while nothing could be
## seen are dropped); the fade starts a frame later, so the long frame that built the screen does not eat it.
func _reveal() -> void:
	await get_tree().process_frame
	_busy = false
	if not _in_battle() and ViewPref.on():
		Warmup.want_3d(self)   # web: the 3D picture gets ready while the player is still in the menus
	await get_tree().process_frame
	if _busy:
		return  # already on the way to another screen
	_fade_tw = create_tween()
	_fade_tw.tween_property(fade, "color:a", 0.0, FADE_IN)
	if _opening != null and _opening.visible:
		_fade_tw.parallel().tween_property(_opening, "modulate:a", 0.0, FADE_IN)
		_fade_tw.tween_callback(_opening.hide)


## A small lacquer plate in the middle of the covered screen: a turning drum, words (none: only the drum), fret band.
func _show_opening(words: Dictionary) -> void:
	if _opening == null:
		_opening = CenterContainer.new()
		_opening.name = "Opening"
		_opening.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_opening.theme = ui.theme
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", UI.S3)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", UI.S4)
		var drum := TextureRect.new()
		drum.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drum.texture = UI.icon_tex("drum", 44, UI.GOLD)
		drum.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		drum.offset_transform_enabled = true
		drum.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		_drum = drum
		row.add_child(drum)
		var l := UI.label("", UI.T_H2, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.name = "Words"
		row.add_child(l)
		col.add_child(row)
		col.add_child(UI.band("fret", UI.GOLD, 14))
		var plate := MarginContainer.new()
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["left", "right"]:
			plate.add_theme_constant_override("margin_" + side, UI.S5)
		for side in ["top", "bottom"]:
			plate.add_theme_constant_override("margin_" + side, UI.S3)
		plate.add_child(col)
		_opening.add_child(UI.lacquer(plate))
		UI.full(_opening)
		fade.add_sibling(_opening)
	var said := _opening.find_child("Words", true, false) as Label
	said.visible = not words.is_empty()
	said.text = Loc.pick(words) if said.visible else ""
	_opening.modulate.a = 1.0
	_opening.show()


## Done at once, except for a screen that can build itself in parts (run.gd): under the cover that takes a few frames.
func _swap(scene: String, args: Dictionary) -> void:
	var flat := false  # asked for in 3D, opened in 2D
	if scene == "run":
		args = ViewPref.named(args)
	if (scene == "model_room" or (scene == "run" and str(args.get("view", "")) == "3d")) and ArtPack.view3d_away():
		_show_opening({"vi": "Đang tải cảnh 3D…", "en": "Loading the 3D view…"})
		if not await ArtPack.fetch_view3d():   # no network: the same battle in 2D
			args = args.duplicate()
			args.erase("view")   # "again" on the results asks for the usual picture once more
			flat = true
		if fade.color.a < 1.0:   # a first screen without a cover: nobody takes the card off later
			_opening.hide()
	if scene != "menu" and scene != "settings" and scene != "explore" and scene != "results":  # opening a game counts for the daily streak
		load("res://src/ui/home_strip.gd").record_play()
	if current:
		holder.remove_child(current)  # its _exit_tree restores input now, before the next scene sets its own
		current.queue_free()
		current = null
	Engine.time_scale = Fx.base_ts
	_clear_toasts(scene == "run" or _in_battle())
	toast_box.offset_top = 96.0  # a battle moves it under its phase panel
	_toast_w = 470.0 if scene == "run" else 600.0  # in a battle a wide toast runs under the corner panels
	toast_box.offset_left = -_toast_w * 0.5 - (15.0 if scene == "run" else 30.0)
	toast_box.offset_right = -toast_box.offset_left
	get_tree().paused = false
	_pad_menu_keys(scene != "run")
	UI.fit_canvas(get_window(), scene == "run")
	var path: String = SCENES.get(scene, SCENES["menu"])
	var scr: GDScript = load(path)
	var node: Node = scr.new()
	if "args" in node:
		node.set("args", args)
	if "staged" in node:
		node.set("staged", fade.color.a >= 1.0)
	holder.add_child(node)
	if node is Control:
		UI.full(node as Control)
	current = node
	_held = null  # the screen has it now
	if "staged" in node and not node.get("is_built"):
		await node.get("built")
	if flat:
		toast(Loc.t("v3_flat"))


## Gamepad A / B press and leave buttons on menu screens. Removed during a battle, where
## those buttons belong to the fight.
func _pad_menu_keys(on: bool) -> void:
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = pair[1]
		ev.device = -1
		var has := InputMap.action_has_event(pair[0], ev)
		if on and not has:
			InputMap.action_add_event(pair[0], ev)
		elif not on and has:
			InputMap.action_erase_event(pair[0], ev)


func toast(msg: String, color: Color = UI.INK) -> void:
	if _in_battle():
		_battle_toast(msg, color)
	else:
		_show_toast(msg, color, 3.2)


# ---------------------------------------------------------------- messages in a battle
## One message at a time: a toast, a spoken line, a banner and the practice card share one place. Danger comes before
## what to do now, that before a commander's line, that before a gain. A message replaces a lesser one; otherwise one
## message waits for its turn, WAIT_MAX seconds at most. More than Say.MAX_WORDS words are no message for a fight: such
## a text goes to the notes on the pause screen.
const Say := preload("res://src/game/battle_say.gd")
enum {PRIO_NONE = -1, PRIO_GAIN, PRIO_LINE, PRIO_TODO, PRIO_DANGER}
const WAIT_MAX := 4.0
const TOAST_MIN := 2.0      # seconds; longer texts stay for their words at READ_SPEED
const READ_SPEED := 2.5     # words a second
var _slot := PRIO_NONE      # priority of the toast now showing
var _next := {}             # the message that waits: {msg, color, prio, t}


func _in_battle() -> bool:
	return _toast_w < 600.0   # the narrow column _swap sets for "run"


static func toast_prio(color: Color) -> int:
	if color == UI.RED or color == Pal.pick("bad", UI.RED):
		return PRIO_DANGER
	return PRIO_GAIN if color == UI.GOLD else PRIO_TODO


static func read_time(msg: String) -> float:
	return maxf(TOAST_MIN, Say.words(msg) / READ_SPEED)


## Priority of what the player is reading now; PRIO_NONE = the place is free.
func slot_prio() -> int:
	return _slot if not _messages().is_empty() else PRIO_NONE


## The toasts on screen without the notices, which stand beside the messages of a fight.
func _messages() -> Array[Node]:
	return toast_box.get_children().filter(func(t: Node) -> bool: return not t.has_meta("notice"))


func _said() -> int:
	return int(current.say_prio()) if current != null and current.has_method("say_prio") else PRIO_NONE


func _battle_toast(msg: String, color: Color) -> void:
	var prio := toast_prio(color)
	if Say.words(msg) > Say.MAX_WORDS and prio < PRIO_DANGER:   # a warning is said even when it is too long
		if current != null and current.has_method("keep_fact"):
			current.keep_fact(msg)
		return
	if _talking() and prio > maxi(slot_prio(), _said()):
		_say_now(msg, color, prio)
	elif _next.is_empty() or prio >= int(_next["prio"]):
		_next = {"msg": msg, "color": color, "prio": prio, "t": 0.0}


## The fight goes on: no panel is open and it has begun.
func _talking() -> bool:
	return current == null or str(current.get("state")) == "play"


func _say_now(msg: String, color: Color, prio: int) -> void:
	if current != null and current.has_method("clear_say"):
		current.clear_say()
	_slot = prio
	_show_toast(msg, color, read_time(msg))


func _battle_step(delta: float) -> void:
	if _next.is_empty() or not _in_battle() or not _talking():
		return
	var busy := maxi(slot_prio(), _said())
	var prio := int(_next["prio"])
	if busy < prio:
		var m := _next
		_next = {}
		_say_now(m["msg"], m["color"], prio)
	elif current == null or int(current.get("tut")) < 0:   # the practice is long: what was said meanwhile keeps
		_next["t"] = float(_next["t"]) + delta
		if float(_next["t"]) > WAIT_MAX:
			_next = {}


## Another screen, another moment: what was said about the old one goes. Between menus a toast younger than a second
## belongs to the button that led here ("Saved"), so it stays.
func _clear_toasts(all: bool) -> void:
	_next = {}
	for t: Control in toast_box.get_children():
		if t.has_meta("notice"):
			continue   # about the player's own progress: it stays for its time, whatever screen comes
		if all or Time.get_ticks_msec() - int(t.get_meta("born", 0)) > 1000:
			toast_box.remove_child(t)
			t.queue_free()


func clear_battle_toasts() -> void:
	_clear_toasts(true)


## Something about the saved progress: up long enough to read, and no message and no new screen takes its place.
func _show_notice(msg: String) -> void:
	for t in toast_box.get_children():
		if t.has_meta("notice"):   # one at a time
			toast_box.remove_child(t)
			t.queue_free()
	_show_toast(msg, UI.RED, maxf(6.0, read_time(msg)), true)


func _show_toast(msg: String, color: Color, hold: float, notice := false) -> void:
	var p := _toast_panel(msg, color)
	p.set_meta("born", Time.get_ticks_msec())
	if notice:
		p.set_meta("notice", true)
	while not notice and _messages().size() >= (TOAST_MAX_BATTLE if _in_battle() else TOAST_MAX):  # the oldest makes room at once
		var old := _messages()[0]
		toast_box.remove_child(old)
		old.queue_free()
	toast_box.add_child(p)
	var still := UI.ACCESS.reduce_motion()
	p.modulate.a = 0.0
	var tw := p.create_tween()  # the panel's own: it ends with a toast that is freed early
	tw.tween_property(p, "modulate:a", 1.0, 0.12 if still else UI.T_BASE)
	if not still:
		p.offset_transform_enabled = true  # moves the picture only, so the column does not lay out again
		p.offset_transform_position = Vector2(0, -TOAST_DROP)
		tw.parallel().tween_property(p, "offset_transform_position", Vector2.ZERO, UI.T_BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


func _toast_panel(msg: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI.box(UI.PAPER_LIGHT, color, UI.R_M, 3, 14)  # opaque: the text must not mix with the screen behind
	sb.shadow_color = Color(UI.INK, 0.35)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S3)
	p.add_child(row)
	var mark := _toast_mark(color)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	var l := UI.label(msg, 21)
	var wide := _toast_w - TOAST_MARK - UI.S3
	if _in_battle():   # a few words: the card is no wider than they are
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wide = minf(wide, ceilf(l.get_theme_font("font").get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x) + 4.0)
	l.custom_minimum_size = Vector2(wide, 0)
	row.add_child(l)
	return p


## Leading sign of a toast, so its meaning does not rest on the border colour alone.
## In a battle green is a tip or good news from the field (lantern) and gold a gain (coin); on menus tick and star.
func _toast_mark(color: Color) -> Control:
	var kind := "scroll"
	var tint := color
	var battle := _in_battle()
	if color == UI.GREEN or color == Pal.pick("ok", UI.GREEN):
		kind = "lantern" if battle else "check"
	elif color == UI.RED or color == Pal.pick("bad", UI.RED):
		if UI.ACCESS.marks_on():
			return UI.mark("warn", TOAST_MARK)
		kind = "drum"  # the alarm drum
	elif color == UI.GOLD:
		kind = "star"
		tint = UI.GOLD_TEXT  # plain gold is lost on paper
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(TOAST_MARK, TOAST_MARK)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if battle and color == UI.GOLD:
		r.texture = UI.SKIN.coin(int(TOAST_MARK))
	if r.texture == null:
		r.texture = UI.icon_tex(kind, int(TOAST_MARK), tint)
	return r


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save()
