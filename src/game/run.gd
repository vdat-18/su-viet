extends Node2D
## The action level. Parameterised by an episode's "mode" block:
##   type "tide_stakes": prep (low tide, place stakes) -> rise (lure) -> high -> ebb (ships impale on stakes).
##   type "waves": survive waves then defeat a boss. Optional "fog" modifier and "defend" objective.

const Eras := preload("res://src/game/eras.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const HudSkin := preload("res://src/game/hud_skin.gd")
const HitFx := preload("res://src/game/hit_fx.gd")
const HudFx := preload("res://src/game/battle_hud_fx.gd")
const Pal := preload("res://src/core/palette.gd")
const Journal := preload("res://src/core/journal.gd")
const Haptics := preload("res://src/core/haptics.gd")
const W := 1280.0
const MODAL_Z := 20   # modals, briefing: above the HUD texts (z 1)
const H := 720.0
const PREP_TIME := 16.0
const PREP_TIME_LATER := 12.0   # tide levels, from the second cycle on: less waiting
const RISE_TIME := 20.0
const HELPER_DMG := 0.8      # Ông Sử's help: enemy damage x0.8, enemy hp x0.9
const HELPER_HP := 0.9
const HIGH_TIME := 5.0
const HAZARD_WIND := 0.9      # hazard boss (storm, flood...): warning before its area attack
const LUNGE_WIND := 0.7       # ... and before its lunge
const BOSS_STALL := 5.0       # seconds without getting closer before a boss breaks through walls
const BOSS_LEAP := 2.5
const EBB_TIME := 22.0
const WEAPONS := {
	"cung": {"rate": 0.27, "dmg": 12.0, "speed": 760.0, "pierce": 0, "life": 0.95, "melee": false},
	"giao": {"rate": 0.62, "dmg": 30.0, "speed": 560.0, "pierce": 2, "life": 1.0, "melee": false},
	"cheo": {"rate": 0.42, "dmg": 24.0, "speed": 0.0, "pierce": 0, "life": 0.0, "melee": true},
}
const KINDS := {
	"light": {"hp": 26.0, "speed": 178.0, "radius": 20.0, "h": 74.0, "contact": 7.0, "merit": 1, "draft": 0.0, "rate": 0.0},
	"archer": {"hp": 34.0, "speed": 108.0, "radius": 22.0, "h": 80.0, "contact": 5.0, "merit": 2, "draft": 0.32, "rate": 1.9},
	"heavy": {"hp": 120.0, "speed": 62.0, "radius": 36.0, "h": 156.0, "contact": 8.0, "merit": 4, "draft": 0.62, "rate": 0.0},
}

const Access := preload("res://src/core/access.gd")
const Diff := preload("res://src/core/difficulty.gd")
const BossRush := preload("res://src/core/boss_rush_logic.gd")
const CoopLogic := preload("res://src/core/coop_logic.gd")
const CL := preload("res://src/core/combat_logic.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Steer := preload("res://src/core/steer.gd")
const DidYouKnow := preload("res://src/core/didyouknow.gd")
const Warmup := preload("res://src/core/warmup.gd")
const Learn := preload("res://src/core/learn.gd")
const Goals := preload("res://src/core/goals_logic.gd")
const Say := preload("res://src/game/battle_say.gd")
const ShortText := preload("res://src/core/short_text.gd")
## Just play ("Chơi thôi") keeps the lines that name the boss or say what changes in the fight. It leaves out "win" and
## the lines about the tide: the title over the gauge already says what to do.
const PLAY_BARKS := ["boss", "boss2", "boss3", "snag"]
const LOW_HP := 0.3             # below this share the health bar pulses
const SEAL_SKIP := 0.3          # seconds before a press may cut the wave seal short
const MAX_STEP := 0.1           # longest battle step in seconds: a hitch never skips a warning or a hit
var args: Dictionary = {}
var ep: Dictionary = {}
var mode: Dictionary = {}
var tide_mode := false
var land := false
var fog := false
var defend := false
var line_rule := false       # mode.rule == "line": enemies try to cross a rampart on the left (ep15 Nhu Nguyet)
var line_hp := 10
var WW := 1280.0              # world size: land and river battles are bigger than the screen and the camera follows the hero
var WH := 720.0
var VW := 1280.0              # width of the canvas on this screen (wider than W on phones): HUD and view, never a rule
var cam: Camera2D
var army = null               # army.gd: allied troops the player commands (follow / hold / charge)
var terrain = null            # terrain.gd: forests, marsh, walls, chokepoints
var squads = null             # squads.gd: enemy squads, officers, morale and rout
var rule = null               # src/game/rules/<mode.rule>.gd: the episode's own rule (see docs/modules.md)
var side = null               # objectives.gd: optional side objective that earns a bonus
var coach = null              # coach.gd: one-time tactical tips during battle
var mut = null                # mutators.gd: only when args has "mutators" (challenge mode, see docs/modules.md)
var boons = null              # boons.gd: build-defining upgrade cards (hook contract: docs/modules.md)
var bossctl = null            # flagship_boss.gd: owns some bosses (think, damage gate, timing)
var boss_art = null           # boss_art.gd (optional): own drawing for a boss; its hazard bosses never shoot
var watch = null              # target_watch.gd: shows the health of the defend target
var elites = null             # elites.gd (optional): champion enemies
var events = null             # events.gd (optional): mid-battle events
var secrets = null            # secrets.gd (optional): hidden evidence caches
var learn := true             # the play mode of the running wave (learn.gd); a change in the pause sheet waits for the wave's end
var plain_waves := false      # part of this battle was fought in just play
var _gift := {}               # {hp, merit} earned while a panel was open: they fly to their counters once it is gone
var facts_kept: Array[String] = []   # notes of this battle (keep_fact): pause screen and results
var _facts_new: Array[String] = []   # ... not yet shown on the card after a wave (play and learn)
var _facts_card := {}   # a long note -> its text for that card, 40 words at most
var _banner_next := []        # [title, sub] of a banner that waits for a warning to end
var _line_next := {}          # the spoken line that waits for its turn: {who, name, text, t}
var _floated := {}            # words that have floated over the field in this battle
var _briefed := false         # the briefing screen came before this battle
var _covered: Array[Control] = []    # plates hidden behind a panel
const LINE_WAIT := 4.0        # seconds a spoken line waits for its turn
const LINE_MIN := 2.4         # ... and stays at least
const LINE_HELD := 1.6        # ... of which this long before an order may take its place
var _line_age := 0.0
var _bark_next := {}          # bark key -> index of the line to show next
# combat feel (rules: src/core/combat_logic.gd)
var chain := 0                # attacks in the current finisher chain
var chain_idle := 9.0         # seconds since the last attack
var dash_window := 0.0        # > 0: the next attack is a dash strike
var strike_queued := false    # attack pressed during a dash
var counter_t := 0.0          # "Phản đòn" after a perfect dodge
var meter := 0.0              # special meter 0-100, kept between waves
var sp_t := 0.0               # spear charge (special) time left
var sp_dir := Vector2.ZERO
var sp_from := Vector2.ZERO
var sp_hit: Array = []
var specials := 0
var perfect_dodges := 0
var pad_last := false         # the gamepad was the last input used
var boss_seen := false
var boss_frac_left := -1.0    # health fraction of a boss that sailed away
var cam_kick := Vector2.ZERO
var swing_full := false
var swing_r := 105.0
var trial := false            # a look at a battle whose card is still locked: played for itself, the story goes on where it was
var view3d = null              # src/view3d/view3d.gd with args.view == "3d": the same battle drawn in 3D; null = the 2D picture
var drops = null               # drops.gd: what the hero's kills leave on the ground
var zero_in = null             # zero_in.gd: stones at a hero who stays in one place
var corpses: Array = []       # fading copies of dead units (cosmetic): {p, tex, h, r, rot, face, c, age}
var hud_meter: ProgressBar
var hud_ready: Label          # "special ready [key]", on the meter while it is full
var _meter_i := -1
var briefing_choice := ""     # formation picked on the briefing screen before battle
var bonus := false            # side objective completed
var endless := false          # survival mode: waves without end, no boss, record the best wave
var short := false            # "trận ngắn": one wave, no boss / rule / briefing, merit only (args.short, args.back)
var helper := false           # "Ông Sử cho thêm gợi ý": optional gentle help after 2 losses in a row (strings: battle2.json)
var helper_avail := false     # the offer is open to this pupil on this episode (shows the toggle in the pause menu)
var hero_ally = null          # hero_ally.gd: a historical ally with one skill
var coop = null               # coop.gd: the second, player-controlled hero (two-player battle); null = single player
var coop_on := false          # two-player battle wanted for this run (Save "coop", args.coop, --coop; docs/modules.md)
var slow_t := 0.0             # hero skills: enemies slowed / damage up / hero faster
var buff_t := 0.0
var haste_t := 0.0
var hud_rule: Label
var group_id := 0
var _announced := false
var ambush_cd := 0.0
var hud_cmd: Array = []
var hud_allies: Label
const STAKE_LINE := 0.4       # water above this hides the stakes and stops planting (the gold tick on the tide gauge)
const LINE_Y := 500.0         # the south-bank rampart in the level art

var state := "intro"
var time_total := 0.0
var cycles := 3
var cycle := 0
var boss_cycle := false
var phase := "prep"
var phase_t := 0.0
var phase_dur := PREP_TIME
var tide := 0.1
var wave_queue: Array = []
var spawn_timer := 0.0
var wave_ends: Array[int] = [] # where each part of this wave ends (combat_logic.wave_parts); empty = not planned yet
var wave_part := 0             # 0 opening, 1 reinforcement, 2 final push
var wave_out := 0              # soldiers of this wave that have come in
var part_wait := 0.0           # seconds since the current part was fully out
var part_entry := Vector2.INF  # where the current part marches in
var opening_entry := Vector2.ZERO
var light_hp_mul := 1.0        # health of this wave's light soldiers (more of them, each weaker)
var light_dmg_mul := 1.0       # ... and their blows
var wave_role := ""            # this wave's special soldier: "shield", "charger" or "" (combat_logic.wave_role)
var role_seen := 0             # light soldiers of this wave so far (decides who takes the role)
var wave_shape := "one"        # "one", "pincer" or "ring" (combat_logic.wave_shape)
var wave_groups: Array = []    # a shaped part's groups still to come: {at, n (soldiers), gap (s until the next group)}
var entry_marks: Array[Vector2] = []   # an arrow points at each while entry_mark_t > 0
var entry_mark_t := 0.0
var _part_said := -1           # the last part announced with a horn
var _clear_t := 0.0            # tide levels: seconds the field has been clear while the water still rises
var _gap_t := 0.0              # bot: seconds without any enemy in the middle of a wave
var boss: Unit = null
var boss_spawned := false
var boss_dead := false
var boss_hp_saved := -1.0
var enemies: Array = []
var stakes: Array = []
var projs: Array = []
var player: Unit
var target: Unit = null
var texts: Array = []         # always empty: numbers, words and chips live in hitfx
var parts: Array = []
var hitfx := HitFx.new()      # cuts, chips, stars, numbers and words over the field
var hudfx: HudFx              # danger frame, banner band, boss plate, wave seal
var _paper_f := 0             # frames left of the one paper flash when a commander falls
var _seal_t := 0.0            # the breath after a cleared wave, while the seal stands: only the hero and his men move
var _seal_age := 0.0
var _combo_n := -1            # the combo the cached text belongs to
var _combo_text := ""
var _combo_px := 0
var _combo_w := 0.0

var mods := {"dmg": 1.0, "speed": 1.0, "dash_cd": 1.0, "stake_cap": 0, "stake_dmg": 1.0, "multishot": 0, "pierce": 0,
	"melee_r": 1.0, "prep_bonus": 0.0, "stuck_bonus": 1.0, "fire_stake": false, "maxhp": 0, "regen": 0.0, "merit_mul": 1.0}
var weapon := "cung"
var atk_cd := 0.0
var dash_t := 0.0
var dash_cd_t := 0.0
var dash_dir := Vector2.ZERO
var steer := Steer.new()
var _way := Vector2.ZERO     # the last direction steered, and how long ago (s): a dash just after letting go still goes there
var _way_age := 99.0
var _aim_ms := -99999        # when the mouse was last really moved or clicked ...
var _aim_last := -99999
var _aim_px := 0.0           # ... and how far it has gone in this movement
var _aim_at: Unit = null     # the enemy a key attack is aimed at
var dash_buf := 0.0          # input buffer: a dash pressed slightly early still happens
var dodged := false          # perfect dodge already rewarded during this dash
var ghosts: Array = []       # dash afterimages: {p, rot, age}
var combo := 0
var combo_t := 0.0
var best_combo := 0
var stake_cd := 0.0
var stakes_left := 8
var run_merit := 0
var kills := 0
var stuck_kills := 0
var quiz_right := 0
var quiz_total := 0
var taken: Array = []
const BOLD_EXTRA := 0.4       # risk choice (upgrade panel, after the card): +40% enemies in the coming wave
const BOLD_MERIT := 12
var bold := false             # the player chose the bold way for the coming wave
var bold_won := false         # the bold reward message waits until no panel covers it
var rare_next := false        # a bold wave was cleared: the next offer holds a rare or duo card
var shake_off := Vector2.ZERO
var swing_t := 0.0
var swing_dir := Vector2.RIGHT
var heat := 0
var assist := false
var diff := "normal"          # difficulty id (src/core/difficulty.gd); "easy" also sets assist
var dm: Dictionary = {}       # the multipliers of that difficulty
var boss_only := false        # boss duel (args.boss_only, "Đấu trường thủ lĩnh"): no waves, only the boss + a small squad
var auto_attack := false  # kids / phones: swing automatically at the nearest enemy in range
var touch: Control = null
var _prev_phase := ""
var _hud_text_ms := -1000  # last rebuild of the composed HUD strings
var _first := {}
var bot := false
var bot_stake := false
var bot_passive := false
var _bot_i := 0
var tut := -1  # first-run controls practice: 0 move, 1 attack, 2 dash, -1 off
var tut_move := 0.0
var tut_atk := 0
var tut_box: PanelContainer
var _tut_shown := -99           # step, swings left and input device the practice card shows now
var _tut_row: HBoxContainer     # its top row: three coins, then the key chips
var _tut_keys: HBoxContainer
var scrolls: Array = []  # history scrolls to pick up: {p, id, t}
var scrolls_got := 0
var scrolls_read: Array = []
var held_cards: Array = []     # records picked up in a fight: their text waits for the end of the wave
var _card_panel: Control       # that text, while it is on screen (state "card")
var missed_q: Array = []       # quiz questions answered wrong this battle (results: "Look again")
var _pause_menu: Control       # the pause menu (other panels also use state "pause" and close themselves)
var _pause_back := Callable()  # what Esc / Start / gamepad B does while that menu is up
var _card_scroll: ScrollContainer  # record text on screen: up / down reads on
var tut_lbl: Label

var layer_stakes: Node2D
var layer_units: Node2D
var layer_proj: Node2D
var overlay: Node2D
var world_deco: Node2D        # rule decoration (draw_world), 20-30 Hz, drawn above the ground and below everything else
var world_water: Node2D       # guide line, tide tint, banks and waves, 20 Hz
var world_top: Node2D         # corpses, dash ghosts and ring, swing: drawn only while there is something to show
var bar_layer: Node2D         # every health bar, above all units (unit.gd fills it)
var ov_spot: SlowLayer        # overlay parts that stand on the ground (scrolls, clocks, meters): under the hit marks
var ov_near: SlowLayer        # ... that go with the hero (combo, guide arrows)
var ov_edge: SlowLayer        # ... that go with the screen (edge arrows, entry mark)
var ov_ring: SlowLayer        # the coach's ring round an officer
var ov_tag: SlowLayer         # name of the hero ally
var fog_rim: Node2D           # dark rings round the hero in fog levels: drawn once, then only moved
var goal_for_id := 0
var goal_for_pos := Vector2.ZERO
var _hud_hp_i := -99999
var _hud_merit_i := -99999
var _hud_stakes_i := -1
var _deco_on := -1         # some module has a draw_world hook
var _top_was := false
var _bank_x := PackedFloat32Array()
var _bank_dt := PackedFloat32Array()
var _bank_db := PackedFloat32Array()
var _bank_top_v := -1.0
var _bank_bot_v := -1.0
var _bank_pt := PackedVector2Array()
var _bank_pb := PackedVector2Array()
var _bank_lt := PackedVector2Array()
var _bank_lb := PackedVector2Array()
var _waves: PackedVector2Array = PackedVector2Array()   # segment endpoints of the nine wave lines (one draw_multiline)
var _bank_segs := PackedVector2Array()
var hud: CanvasLayer
var ui: Control
var hud_phase: Label
var hud_tb: Control              # the phase panel (top centre): toasts go under it
var hud_top: PanelContainer         # health / merit plate, top left
var hud_hp: ProgressBar
var hud_tide: ProgressBar
var hud_stakes: Label
var hud_cycle: Label
var hud_heart: Control
var hud_warn_slot: Control      # hudfx puts the low-health mark here
var hud_merit: Label
var hud_hp_text: Label
var hud_info: PanelContainer
var hud_touchy := false
var hud_stakes_box: Control
var hud_boss: ProgressBar
var hud_boss_name: Label
var hud_ghost: ProgressBar       # behind hud_hp: the health just lost, and the track of the bar
var hud_star: Control            # drum star beside the special bar: solid gold when it is ready
var _hud_rects: Array[Rect2] = []   # what edge arrows keep clear of
var hud_pips: WavePips           # one coin per wave, a lozenge for the boss
var hud_crest: Control           # wave crest riding the edge of the tide gauge
var hud_side: Label              # the side goal, with its lozenge
var hud_side_pip: Control
var hud_pause: Button
var hud_map: Minimap
var _side_ok := false
var _cmd_mode := ""
var hud_scrolls: Label            # records picked up in this battle, with their picture; hidden until there is one
var hud_scrolls_box: Control
var hud_morale: Control           # a broken flag and a bar: the enemy's morale, once it is low
var hud_rule2: Label              # second line of the rule
var hud_ring: Control             # time left in this phase of the tide, beside its title
var hud_side_pic: Control
var _goal_bars := {}              # goal label -> the bars drawn after it
var _morale := 1.0
var _title_at := 0.0              # when the wave title came up: words for TITLE_TIME, then the coins say it alone
var _side_at := 0.0               # when the side goal was reached: its tick stays DONE_TIME
var _combo_pop := 0.0             # the counter swells every ten blows
const TITLE_TIME := 2.0           # seconds of play
const DONE_TIME := 2.0
const LOW_MORALE := 0.6
var _hud_tw := {}                # animated HUD piece -> its one tween
var banner: Label
var bark_panel: PanelContainer
var bark_pic: TextureRect
var bark_text: RichTextLabel
var bark_t := 0.0
var modal: Control = null
var ready_btn: Button


class Stake extends Node2D:
	var run: Node2D
	var tex: Texture2D
	var fire := false

	func _draw() -> void:
		var vis := 1.0
		if run.tide_mode and run.tide > STAKE_LINE:
			vis = clampf(1.0 - (run.tide - STAKE_LINE) * 2.2, 0.2, 1.0)
		var col := Color(1, 1, 1, vis)
		if tex:
			var s := 64.0 / float(tex.get_height())
			var sz := Vector2(tex.get_width(), tex.get_height()) * s
			draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, col)
		else:
			draw_line(Vector2(0, 22), Vector2(0, -22), Color(0.4, 0.25, 0.1, vis), 8.0)
		if fire:
			DrawKit.disc(self, Vector2(0, -22), 7.0, Color(1.0, 0.5, 0.1, 0.7 * vis))


class Minimap extends Control:
	## small map of the whole battlefield (only when the world is bigger than the screen)
	const RIM := 5.0
	var run: Node2D
	var frame: StyleBox   # lacquer frame, drawn RIM outside the map
	var _acc := 1.0

	func _process(d: float) -> void:
		_acc += d / maxf(Engine.time_scale, 0.01)
		if _acc >= 0.1:  # 10 Hz is plenty for a 224 px map
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		var sz := size
		var k := Vector2(sz.x / run.WW, sz.y / run.WH)
		var fast := HudSkin.map_ready()  # quads of the HUD atlas: the whole map is one batch
		if not fast:
			_draw_plain(sz, k)
			return
		var ally: Color = Pal.pick("ally", UI.JADE)
		var foe: Color = Pal.pick("bad", UI.RED)
		if run.view3d == null:   # in 3D a painted map of the land lies under this one (src/view3d/chart.gd)
			if frame != null:
				draw_style_box(frame, Rect2(Vector2.ZERO, sz).grow(RIM))
			HudSkin.fill_rect(self, Rect2(Vector2.ZERO, sz), Color(UI.PAPER, 0.92))
		HudSkin.frame_rect(self, Rect2(Vector2.ZERO, sz), UI.INK, 1.5)
		if run.cam:
			HudSkin.corner_marks(self, _view(k), UI.INK, 2.0, 12.0)
		if run.target and run.target.hp > 0.0:
			HudSkin.fill_rect(self, Rect2(run.target.position * k - Vector2(5, 5), Vector2(10, 10)), UI.INDIGO)
		for sc in run.scrolls:
			HudSkin.disc(self, sc["p"] * k, 3.5, UI.GOLD_TEXT)
		if run.army:
			for a in run.army.allies:
				if is_instance_valid(a):
					HudSkin.disc(self, a.position * k, 2.5, ally)
		for e in run.enemies:
			if is_instance_valid(e) and not (run.fog and e.fog_alpha < 0.5):
				HudSkin.disc(self, e.position * k, 6.0 if e.is_boss else 3.0, foe)
		if run.entry_mark_t > 0.0 and (run.Access.reduce_motion() or fmod(run.entry_mark_t, 0.5) > 0.2):   # they come from here
			for at: Vector2 in run.entry_marks:
				var p: Vector2 = (at * k).clamp(Vector2(7, 7), sz - Vector2(7, 7))
				HudSkin.disc(self, p, 9.0, UI.INK)
				HudSkin.disc(self, p, 7.0, foe)
				HudSkin.disc(self, p, 3.0, UI.GOLD_LIGHT)
		# the hero: a gold dot with a thin ink rim (ink disc, gold disc on top)
		HudSkin.disc(self, run.player.position * k, 5.25, UI.INK)
		HudSkin.disc(self, run.player.position * k, 3.75, UI.GOLD)

	func _view(k: Vector2) -> Rect2:
		var v: Rect2 = run.view_rect().intersection(Rect2(0, 0, run.WW, run.WH))
		return Rect2(v.position * k, v.size * k)

	func _draw_plain(sz: Vector2, k: Vector2) -> void:
		var ally: Color = Pal.pick("ally", UI.JADE)
		var foe: Color = Pal.pick("bad", UI.RED)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(UI.PAPER, 0.85))
		draw_rect(Rect2(Vector2.ZERO, sz), UI.INK, false, 2.0)
		if run.cam:
			draw_rect(_view(k), UI.INK, false, 2.0)
		if run.target and run.target.hp > 0.0:
			draw_rect(Rect2(run.target.position * k - Vector2(5, 5), Vector2(10, 10)), UI.INDIGO)
		for sc in run.scrolls:
			DrawKit.disc(self, sc["p"] * k, 3.5, UI.GOLD_TEXT)
		if run.army:
			for a in run.army.allies:
				if is_instance_valid(a):
					DrawKit.disc(self, a.position * k, 2.5, ally)
		for e in run.enemies:
			if is_instance_valid(e) and not (run.fog and e.fog_alpha < 0.5):
				DrawKit.disc(self, e.position * k, 6.0 if e.is_boss else 3.0, foe)
		DrawKit.disc(self, run.player.position * k, 4.5, UI.GOLD)
		DrawKit.circle_line(self, run.player.position * k, 4.5, UI.INK, 1.5, 12)


## The waves of the battle: an old coin for each one won, a ring with a dot for this one, an empty ring for the rest;
## a level that ends with a commander adds a lozenge. The shape carries the state, not only the colour.
class WavePips extends Control:
	const S := 18.0
	const GAP := 10.0
	var total := 0
	var boss := false
	var now := -1
	var pop := 1.0:           # size of the coin just won
		set(v):
			pop = v
			queue_redraw()

	func setup(waves: int, with_boss: bool) -> void:
		total = waves
		boss = with_boss
		var n := total + int(boss)
		custom_minimum_size = Vector2(n * S + (n - 1) * GAP, S)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in total + int(boss):
			var c := Vector2(i * (S + GAP) + S * 0.5, size.y * 0.5)
			var h := S * 0.5 * (pop if i == now - 1 else 1.0)
			var box := Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0)
			var done := i < now
			if i == total:
				var on := now >= total
				if not HudSkin.draw_sprite(self, "loz" if on else "loz_open", box, UI.GOLD_LIGHT if on else UI.PAPER_SHADE):
					draw_arc(c, h * 0.7, 0.0, TAU, 4, UI.GOLD_LIGHT if on else UI.PAPER_SHADE, 3.0 if on else 2.0)
			elif not HudSkin.draw_sprite(self, "coin_done" if done else ("coin_now" if i == now else "coin_todo"), box):
				draw_circle(c, h - 1.0, UI.GOLD if i <= now else UI.PAPER_SHADE, done, -1.0 if done else 2.0)


class Overlay extends Node2D:
	var run: Node2D

	func _draw() -> void:
		run.draw_overlay(self)


## Thin layers between the ground (run._draw) and the terrain/units, so each part is drawn again only as often as it changes.
class WorldLayer extends Node2D:
	var paint: Callable

	func _init(what := Callable()) -> void:
		paint = what

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


## A part of the overlay that does not need every frame: painted `every` seconds in world coordinates, and moved with
## `follow` (the hero, the view) in between, so it never lags behind what it belongs to.
class SlowLayer extends Node2D:
	var paint: Callable
	var follow: Callable
	var on := false:           # something to show; the first frame paints at once, the last one clears
		set(v):
			if v != on:
				on = v
				_wait = 0.0
				queue_redraw()
	var every := 0.05
	var _wait := 0.0
	var _at := Vector2.ZERO

	func _init(what := Callable(), anchor := Callable()) -> void:
		paint = what
		follow = anchor
		process_priority = 50   # after the camera, or an edge arrow would trail the view by a frame

	func _process(delta: float) -> void:
		if not on:
			return
		_wait -= delta / maxf(Engine.time_scale, 0.01)
		if _wait <= 0.0:
			refresh()
		else:
			position = (follow.call() if follow.is_valid() else Vector2.ZERO) - _at

	func refresh() -> void:
		_wait = every
		_at = follow.call() if follow.is_valid() else Vector2.ZERO
		position = Vector2.ZERO
		queue_redraw()

	func _draw() -> void:
		if on:
			paint.call(self)


func _exit_tree() -> void:
	_fade_tips(1.0)
	if is_instance_valid(hud_tide) and hud_tide.get_parent() == null:  # only parented in tide levels; never-added node would be an orphan
		hud_tide.free()
	# two players pinned the special trigger to gamepad 0: give it back to the menus (children, so coop.gd, exit first)
	if InputMap.has_action("special"):
		for e in InputMap.action_get_events("special"):
			if e is InputEventJoypadMotion:
				e.device = -1


signal built               # everything stands: main.gd takes its cover off
var staged := false        # main.gd: build one part a frame, because the cover is up
var is_built := false


## End of one part of the set-up. Built in one go it froze the web page for up to 0.7 s; without `staged` nothing waits
## and _ready() is over when the node is in the tree.
func _breath() -> void:
	if staged:
		await get_tree().process_frame


func _ready() -> void:
	if staged:   # half a battle must neither run nor show; entrance tweens wait with it
		process_mode = Node.PROCESS_MODE_DISABLED
		hide()
		await _breath()   # the old screen went away in this frame
	await _build()
	if staged:
		await _breath()   # the panels are laid out and drawn in one frame, the battlefield in the next
		process_mode = Node.PROCESS_MODE_INHERIT
		visible = view3d == null
	is_built = true
	built.emit()


func _build() -> void:
	Eras.load_strings()
	var id: String = str(args.get("episode", Data.episodes[0]["id"]))
	ep = Data.episode(id)
	mode = ep.get("mode", {})
	tide_mode = mode.get("type", "waves") == "tide_stakes"
	land = mode.get("terrain", "water") == "land"
	fog = mode.get("modifier", "") == "fog"
	defend = mode.get("objective", "boss") == "defend"
	line_rule = str(mode.get("rule", "")) == "line"
	endless = bool(args.get("endless", false)) or OS.get_cmdline_user_args().has("--endless")
	_read_mode()
	cycles = int(mode.get("cycles", mode.get("waves", []).size() if not tide_mode else 3))
	if not tide_mode:
		cycles = (mode.get("waves", []) as Array).size()
	short = (bool(args.get("short", false)) or OS.get_cmdline_user_args().has("--short")) and not endless  # --short: test hook
	if short:
		cycles = 1
	bot = OS.get_cmdline_user_args().has("--bot") or bool(args.get("bot", false))
	bot_passive = OS.get_cmdline_user_args().has("--passive")
	heat = int(Save.get_v("heat", 0))
	boss_only = bool(args.get("boss_only", false)) or OS.get_cmdline_user_args().has("--boss-only")  # --boss-only: test hook
	if boss_only:
		endless = false
		short = false
		defend = false
		cycles = 0  # the boss cycle starts at once
	coop_on = _coop_wanted()
	set_difficulty(_start_difficulty(), false)
	auto_attack = bool(Save.get_v("auto_attack", false))
	weapon = str(Save.get_v("weapon", "cung"))
	if not (Save.get_v("unlocks") as Array).has(weapon):
		weapon = "cung"
	if bot:  # bot / QA: --weapon=cheo
		for a in OS.get_cmdline_user_args():
			if str(a).begins_with("--weapon=") and WEAPONS.has(str(a).get_slice("=", 1)):
				weapon = str(a).get_slice("=", 1)
	stakes_left = _stake_cap()
	trial = bool(args.get("trial", false)) and not endless and not short and not boss_only and not args.has("mutators") and not Data.is_unlocked(ep)
	if not short and not boss_only and not trial:
		Save.set_v("runs", int(Save.get_v("runs", 0)) + 1)
	if not tide_mode and not line_rule:
		WW = 2240.0
		WH = 1260.0 if land else H
	var rname := str(mode.get("rule", ""))
	if rname != "" and rname != "line" and not endless and not short and not boss_only:  # episode rules count on a fixed number of waves
		rule = _module("res://src/game/rules/%s.gd" % rname)
		if rule:
			rule.set("run", self)
			if rule.has_method("configure"):
				rule.configure(self)  # may change WW / WH before the terrain is laid out
	_setup_inputs()
	UI.fit_canvas(get_window())   # the battle fills a wide screen: more ground at the sides, HUD at the real corners
	VW = maxf(W, get_viewport_rect().size.x)
	_read_low_fx()
	await _breath()

	hitfx.setup(self)
	if str(args.get("view", "")) == "3d":
		for path: String in Warmup.VIEW3D:
			Warmup.take(path)
			await _breath()
		view3d = _module("res://src/view3d/view3d.gd")
	_make_world_layers()  # before the terrain, so they draw under it
	terrain = _module("res://src/game/terrain.gd")
	if terrain:
		terrain.set("run", self)
		add_child(terrain)
		await _breath()
		terrain.setup(self, ep, Vector2(WW, WH))
	await _breath()
	layer_stakes = Node2D.new()
	add_child(layer_stakes)
	layer_units = Node2D.new()
	add_child(layer_units)
	bar_layer = Node2D.new()
	layer_units.child_entered_tree.connect(func(n: Node):
		if n is Unit:
			(n as Unit).bars = bar_layer
			(n as Unit).in_3d = view3d != null)
	layer_units.add_child(DrawKit.Shadows.new())  # must stay the first child
	add_child(bar_layer)
	layer_proj = Node2D.new()
	add_child(layer_proj)
	squads = _module("res://src/game/squads.gd")
	if squads:
		squads.set("run", self)
		add_child(squads)
		squads.setup(self)
	_make_overlay()
	_make_player()
	if boss_only and float(args.get("carry_hp", 0.0)) > 0.0:  # boss chain: the hero arrives with the health he had left
		player.hp = maxf(player.max_hp * 0.25, player.max_hp * clampf(float(args["carry_hp"]), 0.0, 1.0))
	if defend and not boss_only:
		_make_target()
	army = _module("res://src/game/army.gd") if not tide_mode else null  # the tide levels are tuned around a lone lure boat
	if army:
		army.set("run", self)
		add_child(army)
		army.setup(self, mini(int(mode.get("army", 6 if land else 4)), 4) if boss_only else int(mode.get("army", 6 if land else 4)))
	hero_ally = _attach("res://src/game/hero_ally.gd")
	if rule:
		add_child(rule)
		if rule.has_method("setup"):
			rule.setup(self)
	side = _attach("res://src/game/objectives.gd") if not endless and not short and not boss_only else null
	coach = _attach("res://src/game/coach.gd") if not bot else null
	for a in OS.get_cmdline_user_args():  # bot / QA: --mutators=fog,fast
		if str(a).begins_with("--mutators="):
			args["mutators"] = str(a).get_slice("=", 1).split(",")
	mut = _attach("res://src/game/mutators.gd") if args.has("mutators") and not endless and not short else null
	cam = Camera2D.new()
	_limit_cam()
	cam.limit_top = 0
	cam.limit_bottom = int(WH)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 10.0 / maxf(1.0, Fx.base_ts)  # fast-forwarded bot runs: smoothing must not overshoot
	cam.position = player.position
	add_child(cam)
	cam.make_current()
	await _breath()
	_build_hud()
	if coop_on:
		coop = _attach("res://src/game/coop.gd")
		coop_on = coop != null
		if coop and coop.hp_label != null:  # player 2's health belongs to the health plate, not on top of the phase title
			coop.hp_label.reparent(hud_top.get_child(0), false)
			coop.hp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			coop.hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			coop.hp_label.add_theme_constant_override("outline_size", 0)
			coop.hp_label.z_index = 1
	await _breath()
	_attach_combat_modules()
	if not boss_only:   # boss duels keep their recorded times
		drops = _attach("res://src/game/drops.gd")
		if drops != null:
			move_child(drops, layer_units.get_index())   # above the ground and the stakes, under everyone
		zero_in = _attach("res://src/game/zero_in.gd")
		if zero_in != null:
			move_child(zero_in, layer_units.get_index())
	if view3d != null:
		add_child(view3d)
		await view3d.setup(self)
	Music.play(Music.mood_for_episode(str(ep.get("id", ""))))
	if mode.has("boss"):
		Music.prewarm(["boss"])   # win and lose wait for the first panel (_open_quiz, _open_upgrades)
	if args.has("stage"):
		_attach("res://src/view3d/dev_stage.gd")
	_plan_warm()
	state = "intro"
	_adapt_setup()
	await _breath()
	var brief = _module("res://src/game/briefing.gd") if not bot and not endless and not short and not boss_only and not args.has("no_brief") else null
	if brief:
		brief.z_index = MODAL_Z
		hud.add_child(brief)
		brief.done.connect(func(choice: String):
			briefing_choice = choice
			if army and army.has_method("set_formation"):
				army.set_formation(choice)
			_hook("on_briefing", [choice])
			_start_intro())
		_briefed = true
		brief.open(self)
	else:
		_start_intro()


var _warm_list: Array = []     # what this battle will need, loaded one piece a frame while nothing is at stake
var _warm_kept: Array = []


## Pictures and ring textures otherwise load (3-20 ms each on the web) the first time they are drawn: in mid-fight.
func _plan_warm() -> void:
	for panel in ["quiz_panel", "card_face", "upgrade_panel"]:   # open in mid-battle; the idle warm-up may not have come this far
		_warm_list.append("res://src/ui/%s.gd" % panel)
	var names: Array[String] = []
	for k: String in KINDS:
		names.append(("spr_land_" + k) if land else ("spr_enemy_big" if k == "heavy" else "spr_enemy_small"))
	if tide_mode:
		names.append("spr_stake")
	for key: String in ep.get("barks", {}):
		for b: Dictionary in ep["barks"][key]:
			names.append("p_" + str(b.get("who", "ngo_quyen")))
	if mode.has("boss"):
		names.append_array(["spr_boss_" + str(ep.get("id", "")), "spr_land_boss" if land else "spr_boss"])
		_warm_list.append("res://src/game/boss_art.gd")
	for n in names:
		if not _warm_list.has(n):
			_warm_list.append(n)
	for key: int in [46, 50, 55, 58, 59, 60, 56, 57, 54, 53, 52, 51, 49, 48, 61, 62]:   # ring thickness in 1/64 (DrawKit.ring_tex)
		_warm_list.append(key)


func _warm_step() -> void:
	if _warm_list.is_empty():
		if state == "end":
			DidYouKnow.prepare(4.0)   # the results screen shows a tip
		return
	var it: Variant = _warm_list.pop_front()
	if it is int:
		DrawKit.ring_tex(int(it) / 64.0)
	elif str(it).begins_with("res://"):
		Warmup.take(str(it))   # kept for the session: the next battle does not compile it again
	else:
		_warm_kept.append(Fx.tex(str(it)))


func _start_intro() -> void:
	if helper_avail and not helper and not bot and not args.has("helper_asked"):
		args["helper_asked"] = true
		_open_helper_offer()
		return
	_update_cycle_label()
	_refresh_phase_label()
	_update_hud()   # the plates come in with their numbers, not empty
	_hud_enter()
	var sub := "" if _briefed else _objective()   # the briefing has just said what to do
	if view3d != null:
		view3d.sweep()
		Say.note(self, "v3_made")   # pause screen and results: how much of the picture is known
		_facts_new.erase(Loc.t("v3_made_note"))   # no reason to stop after a wave
		if sub == "" and Save.mark_seen("v3_made"):
			sub = Loc.t("v3_made")
	_show_banner(Loc.pick(ep.get("title", "")), sub)
	get_tree().create_timer(2.6).timeout.connect(func():
		if state == "intro":
			if _opening_pick_wanted():
				_update_cycle_label()
				_refresh_phase_label()
				_update_hud()  # otherwise the boxes behind the cards are empty
				_open_upgrades()
			else:
				_begin_cycle())


func _objective() -> String:
	return Loc.t("endless_goal") if endless else Loc.pick(ep.get("objective", {"vi": "Hạ tướng địch!", "en": "Defeat the enemy commander!"}))


## The boon, boss and defend-target modules (see docs/modules.md). A missing file turns the feature off.
func _attach_combat_modules() -> void:
	if not boss_only and mut == null:
		boons = _attach("res://src/game/boons.gd")
		elites = _attach("res://src/game/elites.gd")
		events = _attach("res://src/game/events.gd")
		if learn:  # the cache asks a question about a history card
			secrets = _attach("res://src/game/secrets.gd")
	if mode.has("boss"):
		bossctl = _attach("res://src/game/flagship_boss.gd")
		if bossctl != null and not (bossctl.has_method("active") and bool(bossctl.active())):
			remove_child(bossctl)
			bossctl.queue_free()
			bossctl = null
	if target != null:
		watch = _attach("res://src/game/target_watch.gd")


## One card before wave 1 when the boon module asks for it. Not in endless / short runs or before the controls practice.
func _opening_pick_wanted() -> bool:
	if boons == null or endless or short:
		return false
	if not bot and not Save.get_v("tutorial_off", false) and not Save.d["seen"].has("tutorial_controls"):
		return false
	return bool(_boon("wants_opening_pick", false))


## Ask the boon module; `fallback` when it is absent or has no such method.
func _boon(method: String, fallback: Variant, a: Array = []) -> Variant:
	if boons != null and boons.has_method(method):
		var r: Variant = boons.callv(method, a)
		return fallback if r == null else r
	return fallback


func _boss_q(method: String, fallback: Variant, a: Array = []) -> Variant:
	if bossctl != null and bossctl.has_method(method):
		var r: Variant = bossctl.callv(method, a)
		return fallback if r == null else r
	return fallback


func _boss_owns(e: Unit) -> bool:
	return bossctl != null and e.is_boss and bool(_boss_q("owns", false, [e]))


func _clamp_boss_damage(e: Unit, d: float) -> float:
	if bossctl != null and _boss_owns(e):
		return float(_boss_q("clamp_damage", d, [e, d]))
	return d


## Optional module: instance it, give it run, add it to the tree and call setup(run).
func _attach(path: String):
	var m = _module(path)
	if m == null:
		return null
	m.set("run", self)
	add_child(m)
	if m.has_method("setup"):
		m.setup(self)
	return m


## Every module that gets the common hooks, in call order (absent ones are null).
func _modules() -> Array:
	return [rule, side, coach, mut, boons, bossctl, elites, events, secrets]


## Call an optional hook on the episode rule, the side objective, the coach and the other modules.
func _hook(name: String, a: Array = []) -> void:
	for m in _modules():
		if m != null and m.has_method(name):
			m.callv(name, a)


func _module(path: String):
	if not ResourceLoader.exists(path):
		return null
	var scr = load(path)
	if scr == null or not scr.can_instantiate():
		return null
	return scr.new()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad_last = true
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		pad_last = false
	_note_aim(event)
	if is_instance_valid(_card_scroll) and _card_scroll.is_visible_in_tree():  # only one button there: up / down scrolls
		var step := 60 if event.is_action_pressed("ui_down", true) else (-60 if event.is_action_pressed("ui_up", true) else 0)
		if step != 0:
			_card_scroll.scroll_vertical += step
			get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		for b in hud_cmd:
			if (b as Button).get_global_rect().has_point(event.position):
				_command(str(b.get_meta("cmd")))
	if _seal_t > 0.0 and _seal_age >= SEAL_SKIP and state == "play" \
			and (event.is_action_pressed("attack") or (event is InputEventScreenTouch and event.pressed)):
		_seal_t = 0.001   # over at the next step
		hudfx.seal_off()


func _make_world_layers() -> void:
	world_deco = WorldLayer.new(_draw_deco)
	world_water = WorldLayer.new(_draw_water)
	world_top = WorldLayer.new(_draw_top)
	for n: Node2D in [world_deco, world_water, world_top, WorldLayer.new(_draw_rim)]:
		add_child(n)


func _make_overlay() -> void:
	var hero := func() -> Vector2: return player.position if is_instance_valid(player) else Vector2.ZERO
	ov_spot = SlowLayer.new(_draw_spots)
	var ov := Overlay.new()
	ov.run = self
	overlay = ov
	fog_rim = WorldLayer.new(func(c: Node2D):
		for i in 9:   # the last three only show at the sides of a wide screen
			c.draw_arc(Vector2.ZERO, 330.0 + i * 70.0, 0.0, TAU, 48, Color(0.1, 0.1, 0.15, 0.10 + mini(i, 5) * 0.07), 70.0))
	fog_rim.visible = false
	ov_near = SlowLayer.new(_draw_near, hero)
	ov_edge = SlowLayer.new(_draw_edge, func() -> Vector2: return view_rect().position)
	ov_ring = SlowLayer.new(func(o: Node2D): coach.draw_overlay(o),
		func() -> Vector2: return coach._focus.position if coach != null and is_instance_valid(coach._focus) else Vector2.ZERO)
	ov_tag = SlowLayer.new(func(o: Node2D): hero_ally.draw_tag(o),
		func() -> Vector2: return hero_ally.unit.position if hero_ally != null and is_instance_valid(hero_ally.unit) else Vector2.ZERO)
	for n: Node2D in [ov_spot, overlay, fog_rim, ov_near, ov_edge, ov_ring, ov_tag]:
		add_child(n)


func _read_low_fx() -> void:
	DrawKit.low = bool(Save.get_v("low_fx", false))
	DrawKit.Shadows.off = DrawKit.low


## Where a battle position is on the screen in the 3D view, `up` metres above the ground. 2D code asks the canvas.
func _seen_at(p: Vector2, up := 0.0) -> Vector2:
	return view3d.to_screen(p, up)


## The part of the world on screen (co-op may zoom out).
func view_rect() -> Rect2:
	if cam == null:
		return Rect2(Vector2.ZERO, Vector2(VW, H))
	var sz := Vector2(VW, H) / cam.zoom.x
	return Rect2(cam.get_screen_center_position() - sz * 0.5, sz)


var _shaken := false          # the camera / world offset was last set by a shake
var _ov_was := true           # the overlay had something to show last frame (one more redraw clears it)
var _ov_mods: Array = []      # the modules, as last asked what they draw ...
var _ov_frame: Array = []     # ... [module, has overlay_active] of those that draw in the overlay
var _ov_has := [false, false, false]   # ... and whether any draws on the ground, near the hero, at the edge
var _deco_wait := 0.0
var _water_wait := 0.0
var _low_wait := 0.0


## What moves by itself or warns (hit marks, charge lanes, shots of a rule) is redrawn every frame, low effects or not,
## and only while there is some of it. The rest of the overlay lives in SlowLayers: 20 Hz, 15 under low effects.
func _redraw_overlay(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_low_wait -= real
	if _low_wait <= 0.0:
		_low_wait = 0.5
		_read_low_fx()
	var busy: bool = hitfx.active() or _paper_f > 0 or coop != null
	if not busy:
		for e in enemies:
			if is_instance_valid(e) and e.charge_t > 0.7:
				busy = true
				break
	var spot := not scrolls.is_empty()
	var near := combo >= 3
	var edge := entry_mark_t > 0.0 or ((WW > W or WH > H) and not enemies.is_empty())
	if _ov_mods != _modules():   # who draws what does not change: ask once
		_ov_mods = _modules()
		_ov_frame.clear()
		_ov_has = [false, false, false]
		for m in _ov_mods:
			if m == null:
				continue
			if m != coach and m.has_method("draw_overlay"):
				_ov_frame.append([m, m.has_method("overlay_active")])
			for i in 3:
				_ov_has[i] = _ov_has[i] or m.has_method(["draw_spot", "draw_near", "draw_edge"][i])
	if not busy:
		for m: Array in _ov_frame:
			if not m[1] or m[0].overlay_active():
				busy = true
				break
	spot = spot or _ov_has[0] or _mark_midstream()
	near = near or _ov_has[1] or tut >= 0
	edge = edge or _ov_has[2]
	if busy or _ov_was:
		overlay.queue_redraw()
	_ov_was = busy
	var every := 1.0 / 15.0 if DrawKit.low else 0.05
	for l: SlowLayer in [ov_spot, ov_near, ov_edge, ov_ring]:
		l.every = every
	ov_spot.on = spot
	ov_near.on = near
	if near and combo != _combo_n:
		ov_near._wait = 0.0   # a new count shows at once
	ov_edge.on = edge
	ov_ring.on = coach != null and coach.overlay_active()
	ov_tag.on = hero_ally != null and hero_ally.unit != null
	if ov_tag.on:
		ov_tag.every = every if float(hero_ally.get("_fx_t")) > 0.0 else 0.5
	fog_rim.visible = fog and is_instance_valid(player)
	if fog_rim.visible:
		fog_rim.position = player.position


## Called wherever the whole battlefield used to be redrawn each frame.
func _redraw_world(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	if _deco_on < 0:  # side/coach/mut are attached after the layers are made: look once, at the first redraw
		_deco_on = 0
		for m in _modules():
			if m != null and m.has_method("draw_world"):
				_deco_on = 1
	_deco_wait -= real
	if _deco_on == 1 and _deco_wait <= 0.004:
		var fast: bool = boons != null and not (boons.burns.is_empty() and boons.rings.is_empty() and boons.darts.is_empty())
		fast = fast or (rule != null and rule.has_method("world_fast") and rule.world_fast())
		_deco_wait = 1.0 / (30.0 if fast else (15.0 if DrawKit.low else 20.0))   # darts and falling shells move, flags only sway
		world_deco.queue_redraw()
	_water_wait -= real
	if (line_rule or not land) and _water_wait <= 0.004:
		_water_wait = 0.1 if DrawKit.low else 0.05
		world_water.queue_redraw()
	var active := dash_cd_t > 0.0 or swing_t > 0.0 or not ghosts.is_empty() or not corpses.is_empty()
	if active or _top_was:
		world_top.queue_redraw()
	_top_was = active


func _setup_inputs() -> void:
	for pair in [["cmd_follow", KEY_1], ["cmd_hold", KEY_2], ["cmd_charge", KEY_3]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var ev := InputEventKey.new()
			ev.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], ev)
	_setup_special_input()


## "special": Q, right trigger, and the right mouse button where it does not place stakes. Rebuilt for every battle.
func _setup_special_input() -> void:
	if not InputMap.has_action("special"):
		InputMap.add_action("special", 0.5)
	InputMap.action_erase_events("special")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	InputMap.action_add_event("special", key)
	var trig := InputEventJoypadMotion.new()
	trig.device = 0 if coop_on else -1   # two players: device 1 belongs to the second one
	trig.axis = JOY_AXIS_TRIGGER_RIGHT
	trig.axis_value = 1.0
	InputMap.action_add_event("special", trig)
	if not tide_mode:
		var rmb := InputEventMouseButton.new()
		rmb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("special", rmb)


func _command(cmd: String) -> void:
	if army == null:
		return
	army.command(cmd)
	_refresh_cmd_buttons()


## The current order is the pushed-in indigo block, its picture pushed in with it; the others stay at full colour.
func _refresh_cmd_buttons() -> void:
	_cmd_mode = str(army.get("mode")) if army else ""
	for b: Button in hud_cmd:
		var on: bool = str(b.get_meta("cmd")) == _cmd_mode
		b.set_pressed_no_signal(on)
		for c: Control in b.get_children().filter(func(n): return n.has_meta("y")):
			c.position.y = float(c.get_meta("y")) + (4.0 if on else 0.0)
			if c is Label:
				c.add_theme_color_override("font_color", UI.PAPER_LIGHT if on else UI.INK)


## Difficulty (src/core/difficulty.gd): --difficulty=<id> (bot / QA) > args.difficulty > the saved choice.
func _start_difficulty() -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--difficulty="):
			return Diff.clean(str(a).get_slice("=", 1))
	if args.has("difficulty"):
		return Diff.clean(args["difficulty"])
	return Diff.current()


## Switch difficulty (also from the briefing chip). Before the battle starts only; refills the hero's health.
func set_difficulty(id: String, rebuild := true) -> void:
	var old_k := float(dm["player_hp"]) if not dm.is_empty() else 1.0
	diff = Diff.clean(id)
	dm = Diff.mult(diff)
	if coop_on:
		dm = CoopLogic.scaled(dm)  # two heroes: enemies x1.4 in number and hp
	assist = diff == "easy"
	if rebuild and player:  # scale (keeps mutator / upgrade effects on max hp), refill: nothing has happened yet
		player.max_hp *= float(dm["player_hp"]) / old_k
		player.hp = player.max_hp
		if coop != null and coop.get("unit") != null:   # hero 2 gets the same health as hero 1 (coop.setup copied it once)
			coop.unit.max_hp = player.max_hp
			coop.unit.hp = player.max_hp


## Two-player battle (src/game/coop.gd): only in an ordinary campaign battle, never on a touch-only device.
func _coop_wanted() -> bool:
	if endless or short or boss_only or args.has("mutators") or CoopLogic.here_touch_only():
		return false
	return bool(args.get("coop", Save.get_v("coop", false))) or OS.get_cmdline_user_args().has("--coop")


## Switch two-player mode before the battle starts (briefing chip, key P). Enemy strength is rescaled, nothing has happened yet.
func set_coop(on: bool) -> void:
	if on == (coop != null) or (on and (endless or short or boss_only)):
		return
	coop_on = on
	set_difficulty(diff)
	_setup_special_input()
	if on:
		coop = _attach("res://src/game/coop.gd")
		coop_on = coop != null
	else:
		coop.remove()
		coop = null


func _stake_cap() -> int:
	return 8 + int(mods["stake_cap"]) + Save.perm_level("stakes") * 2


func _max_hp() -> float:
	var hp := 100.0 + Save.perm_level("hp") * 10.0 + float(mods["maxhp"])
	if float(dm["player_hp"]) != 1.0:
		hp *= float(dm["player_hp"])  # easy = the old assist option (x1.4)
	elif Save.struggling():
		hp *= 1.2  # adaptive: gentle help when recent quiz answers were mostly wrong
	return hp


func _make_player() -> void:
	player = Unit.new()
	player.team = 0
	player.kind = "player"
	player.max_hp = _max_hp()
	player.hp = player.max_hp
	player.radius = 22.0
	player.speed = 255.0
	player.tex_h = 84.0
	player.land = land
	player.tex = Fx.tex("spr_hero_land") if land and Fx.tex("spr_hero_land") else Fx.tex("spr_player")
	player.position = Vector2(300, WH * 0.5)
	if terrain and terrain.player_start() != Vector2.ZERO:
		player.position = terrain.player_start()
	player.heading = 0.0
	layer_units.add_child(player)


func _make_target() -> void:
	target = Unit.new()
	target.team = 0
	target.kind = "target"
	target.max_hp = 400.0
	target.hp = 400.0
	target.radius = 60.0
	target.tex_h = 150.0
	target.tex = Fx.tex("spr_target")
	target.position = Vector2(150, WH * 0.5)
	if terrain and terrain.player_start() != Vector2.ZERO:
		target.position = terrain.player_start() + Vector2(-150, 0)
		target.position.x = maxf(target.position.x, 90.0)
	if terrain and terrain.target_start() != Vector2.ZERO:
		target.position = terrain.target_start()
	target.heading = -PI * 0.5
	layer_units.add_child(target)


# ---------------------------------------------------------------- test bot (--bot)
func _bot_move() -> Vector2:
	bot_stake = false
	for e: Unit in enemies:  # get out of a winding heavy's circle
		if e.wind_t > 0.0 and e.wind_kind == "heavy" and e.position.distance_to(player.position) < CL.SLAM_R + player.radius + 20.0:
			return (player.position - e.position).normalized()
		if e.wind_t > 0.0 and e.wind_kind == "hazard" and e.position.distance_to(player.position) < Unit.HAZARD_R + player.radius + 20.0:
			return (player.position - e.position).normalized()
		if e.wind_kind == "charge" and (e.lunge_t > 0.0 or (e.wind_t > 0.0 and e.wind_t <= CL.AIM_LOCK)):   # step out of the lane
			var way := (e.aim_at - e.position).normalized()
			var off: Vector2 = player.position - e.position
			var wide: float = way.orthogonal().dot(off)
			if off.dot(way) > -10.0 and off.dot(way) < e.lunge_len + 40.0 and absf(wide) < e.radius + player.radius + 12.0:
				return way.orthogonal() * (1.0 if wide >= 0.0 else -1.0)
	if zero_in != null and zero_in.way_out() != Vector2.ZERO:   # stones are coming down here
		return zero_in.way_out()
	if phase == "prep" and tide_mode:
		var tgt := Vector2(640.0 + (_bot_i % 2) * 70.0 + (_bot_i / 8 % 3) * 150.0, 150.0 + (_bot_i % 8) * 62.0)
		if player.position.distance_to(tgt) < 26.0:
			bot_stake = true
			if stake_cd <= 0.0 and stakes_left > 0:
				_bot_i += 1
		if stakes_left <= 0:
			tgt = Vector2(330, 360)
		return (tgt - player.position).normalized()
	var boss_goal: Vector2 = _boss_q("bot_goal", Vector2.INF)
	if boss_goal != Vector2.INF:
		var to_goal := boss_goal - player.position
		return Vector2.ZERO if to_goal.length() < 18.0 else to_goal.normalized()
	if not scrolls.is_empty() and enemies.size() <= 2:
		return (scrolls[0]["p"] - player.position).normalized()
	var drop := _bot_drop()
	if drop != Vector2.INF and drop.distance_to(player.position) < 420.0 and not line_rule:
		return (drop - player.position).normalized()
	var home := Vector2(640.0, 430.0) if line_rule else Vector2(330.0, 360.0)
	var n := _nearest_enemy(player.position)
	if rule and rule.has_method("bot_goal") and not (n and n.position.distance_to(player.position) < 200.0):
		var bg: Vector2 = rule.bot_goal()  # optional rule hook: where the test bot should walk (INF = nowhere special)
		if bg != Vector2.INF:
			if player.position.distance_to(bg) < 30.0:
				return Vector2.ZERO
			return (bg - player.position).normalized()
	if line_rule:  # ep15: run to the enemy that is closest to breaching the rampart and fight it there
		var adv: Unit = null
		for e: Unit in enemies:
			if not e.is_boss and (adv == null or e.position.y > adv.position.y):
				adv = e
		if adv:
			var gp := Vector2(adv.position.x, clampf(adv.position.y - 110.0, 110.0, LINE_Y - 60.0))
			return Vector2.ZERO if player.position.distance_to(gp) < 25.0 else (gp - player.position).normalized()
	var guard: bool = target != null and target.hp > 0.0 and not line_rule  # defend the place: stand between it and the enemy
	if guard:
		var gt := _nearest_enemy(target.position)
		home = target.position + ((gt.position - target.position).normalized() if gt else Vector2.RIGHT) * (target.radius + 110.0)
	var scared := player.hp < player.max_hp * 0.4  # low health: keep a wider distance
	var v := (home - player.position) * (0.02 if guard else 0.01)
	if drop != Vector2.INF:
		v = (drop - player.position).normalized() * 1.5
	var push := Vector2.ZERO
	for e: Unit in enemies:
		var d: float = e.position.distance_to(player.position)
		var reach := 340.0 if scared else 280.0
		if guard and not scared and e.position.distance_to(target.position) < target.radius + 300.0:
			reach = 130.0  # they are hitting the place we defend: stay in the fight
		if d < reach and d > 1.0:
			push += (player.position - e.position) / d * ((reach - d) / reach) * (1.0 + e.contact_dmg / 10.0)
	if push.length() > 0.05:
		var pn: Vector2 = push.normalized()
		var side: float = signf(pn.orthogonal().dot(home - player.position))
		v += pn + pn.orthogonal() * 0.6 * (side if side != 0.0 else 1.0)
	for pr in projs:  # sidestep enemy shots that are flying at the hero
		if not is_instance_valid(pr) or pr.team == 0:
			continue
		var rel: Vector2 = pr.position - player.position
		if rel.length() < 230.0 and pr.vel.length() > 1.0 and rel.dot(pr.vel) < 0.0:
			var lat: Vector2 = pr.vel.normalized().orthogonal()
			v += lat * (signf(-rel.dot(lat)) if rel.dot(lat) != 0.0 else 1.0) * 0.9
	var pp: Vector2 = player.position  # do not get pinned against the edge of the field
	var m := 90.0
	v += Vector2(clampf((m - pp.x) / m, 0.0, 1.0) - clampf((pp.x - (WW - m)) / m, 0.0, 1.0), clampf((m - pp.y) / m, 0.0, 1.0) - clampf((pp.y - (WH - m)) / m, 0.0, 1.0)) * 1.2
	return v.limit_length(1.0)


## Where the bot goes for a token: not when it is nearly down, nor away from a place under attack.
func _bot_drop() -> Vector2:
	if drops == null or player.hp < player.max_hp * 0.4:
		return Vector2.INF
	var at: Vector2 = drops.goal()
	if at != Vector2.INF and target != null and at.distance_to(target.position) > 300.0:
		for e: Unit in enemies:
			if e.position.distance_to(target.position) < 520.0:
				return Vector2.INF
	return at


# ---------------------------------------------------------------- phases
func _begin_cycle() -> void:
	state = "play"
	_cover_hud(false)
	if bold_won:
		bold_won = false
		_owe(0, BOLD_MERIT)
	if not _gift.is_empty():
		_gain("heart", int(_gift["hp"]), hud_hp)
		_gain("coin", int(_gift["merit"]), hud_merit)
		_gift = {}
	_read_mode()
	if events != null and events.has_method("say_held"):
		events.say_held()
	if touch:
		touch.call("clear_presses")
	if cycle == 0 and not bot and not short and not Save.get_v("tutorial_off", false) and not Save.d["seen"].has("tutorial_controls"):
		tut = 0
	boss_cycle = (cycle >= cycles) and not endless and not short
	if tide_mode:
		_set_phase("prep")
	else:
		_set_phase("rise")
		_queue_wave()
	_update_cycle_label()
	if tut < 0:
		_drop_scroll(Vector2.ZERO)
	if line_rule and cycle == 0:
		Fx.main.toast(Loc.t("line_intro"), UI.GREEN)
	if helper:
		_helper_hint()
	if tide_mode and cycle == 0:
		keep_fact(Loc.t("tide_rule"))
	_hook("on_wave_start", [cycle])


# ---------------------------------------------------------------- history scrolls (learn while moving)
func _drop_scroll(at: Vector2) -> void:
	var taken_ids: Array = scrolls.map(func(x): return x["id"])
	var left: Array = (ep.get("codex", []) as Array).filter(func(c): return not Save.has_codex(str(c["id"])) and not taken_ids.has(c["id"]))
	if left.is_empty():
		return
	var c: Dictionary = left[randi() % left.size()]
	var pos := at
	if pos == Vector2.ZERO:
		if WW > W:
			pos = player.position + Vector2(randf_range(220.0, 420.0) * (1.0 if randf() < 0.5 else -1.0), randf_range(-160.0, 120.0))
			pos.x = clampf(pos.x, 120.0, WW - 120.0)
			pos.y = clampf(pos.y, 140.0, WH - 220.0) if land else clampf(pos.y, _bank_top() + 90.0, _bank_bot() - 160.0)
			if terrain:
				pos = terrain.push_out(pos, 40.0)
		else:
			pos = Vector2(randf_range(420.0, W - 260.0), randf_range(_bank_top() + 90.0, minf(_bank_bot() - 90.0, H * 0.62)) if not land else randf_range(140.0, H * 0.62))
	scrolls.append({"p": pos, "id": str(c["id"]), "t": 0.0})
	if not bot and Fx.main != null and Save.mark_seen("tip_scroll"):
		Fx.main.toast(Loc.t("tip_scroll"), UI.GREEN)


func _update_scrolls(delta: float) -> void:
	for sc in scrolls.duplicate():
		sc["t"] = float(sc["t"]) + delta
		var picker: Vector2 = coop.picker_pos(sc["p"]) if coop else player.position  # two players: whoever is nearer
		if picker.distance_to(sc["p"]) < player.radius + 30.0:
			scrolls.erase(sc)
			_read_scroll(str(sc["id"]))


func _read_scroll(id: String) -> void:
	var c: Dictionary = Data.codex.get(id, {})
	if c.is_empty():
		return
	if learn:
		Save.unlock_codex(id)
		held_cards.append(id)   # no reading in a fight: one card opens after the wave, the results list them all
	else:
		Learn.keep_card(id)
		Save.save()
	scrolls_got += 1
	scrolls_read.append(id)
	if bot:
		print("BOT scroll ", id)
	run_merit += 3
	Sfx.play("upgrade")
	Save.mark_seen("scroll_picked")   # from now on the glowing scroll needs no word over it
	hud_scrolls_box.visible = true
	hud_scrolls.text = str(scrolls_got)
	_gain("scroll", 1, hud_scrolls_box)


func _set_phase(p: String) -> void:
	if bot:
		print("BOT phase=%s cycle=%d tide_t=%.1f enemies=%d stakes=%d hp=%d" % [p, cycle, time_total, enemies.size(), stakes.size(), int(player.hp)])
	phase = p
	phase_t = 0.0
	match p:
		"prep":
			phase_dur = (PREP_TIME if cycle == 0 else PREP_TIME_LATER) + float(mods["prep_bonus"])
			stakes_left = mini(stakes_left + 3, _stake_cap()) if cycle > 0 else _stake_cap()
			if cycle == 0:
				_bark("prep")
			Sfx.play("horn", 0.7)
			if ready_btn:
				ready_btn.visible = true
		"rise":
			phase_dur = CL.RISE_SHORT if _tide_wave() else RISE_TIME
			_lured_t = 0.0
			for e in enemies:
				e.retreating = false
			if tide_mode:
				_queue_wave()
				if cycle == 0:
					_bark("rise")
				Sfx.play("horn", 0.9, 1.2)
			if ready_btn:
				ready_btn.visible = false
		"high":
			phase_dur = CL.HIGH_LONG if _tide_wave() else HIGH_TIME
			if cycle == 0:
				_bark("high")
		"ebb":
			phase_dur = CL.EBB_SHORT if _tide_wave() else EBB_TIME
			if cycle == 0:
				_bark("ebb")
			Sfx.play("horn", 0.7, 0.8)
	phase_dur = float(_boss_q("phase_seconds", phase_dur, [p, phase_dur]))
	_refresh_phase_label()


## Someone names the turn of the tide the first time round only; after that the title and the gauge do.
func _queue_wave() -> void:
	wave_queue.clear()
	var waves: Array = mode.get("waves", [])
	var spec: Dictionary = {}
	if cycle < waves.size():
		spec = waves[cycle]
	if short and not waves.is_empty():  # short battle: the first two waves together make the one wave (about 2 minutes)
		spec = (waves[0] as Dictionary).duplicate()
		var w2: Dictionary = waves[1] if waves.size() > 1 else waves[0]
		for k in ["heavy", "archer", "light"]:
			spec[k] = int(spec.get(k, 0)) + int(w2.get(k, 0))
	var hm := (1.0 + 0.25 * heat) * float(dm["count"])
	# more light soldiers (a few on easy), tougher but softer in their blows from wave 2. Never at a rampart, with a boss or in the very first wave
	var more_lights := not boss_cycle and not line_rule and not (cycle == 0 and _first_battle())
	light_hp_mul = (CL.LIGHT_HP if _free_entry() else CL.LIGHT_HP_FAR) if more_lights and cycle >= 1 and diff != "easy" else 1.0
	light_dmg_mul = CL.LIGHT_DMG if more_lights and cycle >= 1 and diff != "easy" else 1.0
	wave_role = "" if boss_cycle or boss_only or line_rule or _first_battle() else CL.wave_role(cycle)
	role_seen = 0
	if boss_only:
		spec = {}  # boss duel: no waves
	if endless and not waves.is_empty():
		spec = waves[cycle % waves.size()]
		hm *= minf(1.0 + 0.1 * cycle, 3.0)
		if (cycle + 1) % 5 == 0:
			hm *= 1.3
			Fx.main.toast(Loc.t("endless_big"), UI.RED)
	for k in ["heavy", "archer", "light"]:
		var n := int(round(float(spec.get(k, 0)) * hm))
		if int(spec.get(k, 0)) > 0:
			n = maxi(n, 1)  # difficulty: never fewer than one of a kind that the wave has
		if more_lights and k == "light" and n > 0:
			n = CL.light_count(n, cycle, diff, _free_entry())
		for i in n:
			wave_queue.append(k)
	if bold and not wave_queue.is_empty():
		var n := wave_queue.size()  # still grouped by kind: evenly spaced picks grow every kind alike
		var extra := maxi(1, roundi(n * BOLD_EXTRA))
		for i in extra:
			wave_queue.append(wave_queue[int((i + 0.5) * n / extra)])
	wave_queue.shuffle()
	if _tide_wave():
		CL.scouts_first(wave_queue)
		wave_queue = CL.ships_early(wave_queue)
	_announced = false
	wave_ends.clear()
	wave_groups.clear()
	wave_shape = "one"
	wave_part = 0
	wave_out = 0
	part_wait = 0.0
	part_entry = Vector2.INF
	_part_said = -1
	_clear_t = 0.0
	if boss_cycle and not boss_spawned:
		wave_queue.push_front("boss")
		var esc: Dictionary = mode.get("boss", {}).get("escort", {}) if not boss_only else {}
		for k in esc:
			for i in int(esc[k]):
				wave_queue.append(k)
	spawn_timer = 0.5 if not tide_mode else 0.0


## The wave is over: a red seal lands and the fight holds for one breath, then the panels open. Nothing is stamped (and
## nothing waits) for the bot, when survivors only withdrew, or in the boss's wave: his fate card owns that beat.
func _wave_cleared() -> void:
	if bot or boss_cycle or hudfx == null or not enemies.is_empty():
		_cycle_done()
		return
	projs_clear()   # a shot still in the air must not hit after the wave is won
	_seal_age = 0.0
	_seal_t = hudfx.seal(Loc.t("fx_wave_clear"))


## One step of that breath. The clock, the rules and the end checks stand still, so it changes no time and no result.
func _hold_seal(delta: float) -> void:
	_seal_age += delta
	_seal_t -= delta
	if _seal_t <= 0.0:
		_seal_t = 0.0
		_cycle_done()
		_update_fx(delta)
		return
	_update_player(delta)
	if army:
		army.update(delta)
	if hero_ally:
		hero_ally.update(delta)
	if coop:
		coop.update(delta)
	_follow_cam(delta)
	_update_scrolls(delta)
	_update_projs(delta)   # only our own shots are left
	_update_fx(delta)
	_update_hud()


func _follow_cam(delta: float) -> void:
	if cam == null:
		return
	if coop:
		coop.camera(delta)  # frames both heroes
		if WW > W or WH > H:   # a wide screen may not zoom out past the map
			var least := maxf(VW / WW, H / WH)
			if cam.zoom.x < least:
				cam.zoom = Vector2(least, least)
	else:
		# a little ahead of the hero, eased so that a quick turn does not swing the picture
		_ahead = _ahead.lerp((player.vel * LOOK_AHEAD).limit_length(LOOK_MAX) if not Access.reduce_motion() else Vector2.ZERO, 1.0 - exp(-3.0 * delta))
		cam.position = player.position + _ahead
		if hud_touchy:   # the hero stands in the middle of what the buttons leave free
			cam.position.x += -TOUCH_SIDE if Keymap.touch_left_handed() else TOUCH_SIDE
	if touch != null and is_instance_valid(touch):
		_clear_buttons(delta)
		_room_at_top(delta)
	if cam.is_inside_tree() and (not cam.is_current() or cam.get_screen_center_position() == Vector2.ZERO):
		cam.make_current()  # a camera that never took over (seen once in the web build) left the hero off centre
		cam.force_update_scroll()


var _look_t := 0.0


## The buttons turn to glass while the hero, the boss or the nearest foe is under them.
func _clear_buttons(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.12
		var at: Array[Vector2] = []
		var see := get_viewport().canvas_transform
		for u in [player, boss, _nearest_enemy(player.position)]:
			if u != null and is_instance_valid(u):
				at.append(see * u.position if view3d == null else _seen_at(u.position, 1.0))
		touch.call("fighters_at", at)
	touch.call("fade", delta)


## Left and right end of the camera: the map, or a strip of ground on both sides when the screen is wider than the map.
## With touch buttons there is always a strip on their side, so that the thumbs cover ground and not the fight.
func _limit_cam() -> void:
	var over := ceili(maxf(0.0, VW - WW))
	var left := over - over / 2
	var right := over / 2
	if hud_touchy:
		right = int(PAST)
		left = maxi(0, over - right)
		if Keymap.touch_left_handed():
			var swap := left
			left = right
			right = swap
	cam.limit_left = -left
	cam.limit_right = int(WW) + right


const LOOK_AHEAD := 0.28      # seconds of the hero's way the camera looks ahead, at most LOOK_MAX
const LOOK_MAX := 75.0
const TOUCH_SIDE := 100.0
var _ahead := Vector2.ZERO
const TOP_ROOM := 150.0       # how far the camera may look past the top edge of the map
const TOP_CLEAR := 118.0      # height of the plates at the top of the screen, and a health bar
var _room := 0.0


## The plates cover the top of the screen, so a fighter at the top edge of the map would stand under them: the camera
## goes a little past the edge (ground is painted there, see _draw). For the boss as well, unless the hero is far down.
func _room_at_top(delta: float) -> void:
	var y := minf(cam.position.y, WH - H * 0.5)
	var want := clampf(TOP_CLEAR + player.tex_h * 0.5 - player.position.y, 0.0, TOP_ROOM)
	if boss != null and is_instance_valid(boss) and boss.hp > 0.0 and absf(boss.position.x - player.position.x) < VW:
		var for_boss := clampf(TOP_CLEAR + boss.tex_h * 0.5 - boss.position.y, 0.0, TOP_ROOM)
		if for_boss > 0.0:
			want = maxf(want, for_boss)
			y = lerpf(y, minf(y, H * 0.5 - for_boss), clampf((H - 160.0 - player.position.y) / 200.0, 0.0, 1.0))
	_room = move_toward(_room, want, 240.0 * delta)
	cam.position.y = y
	var top := -ceili(_room)
	if cam.limit_top != top:
		cam.limit_top = top


func _cycle_done() -> void:
	# retreat survivors, then quiz, then upgrade, then next cycle
	if bold:  # the bold wave is cleared: pay now, the rare card comes with the next offer
		bold = false
		rare_next = true
		run_merit += BOLD_MERIT
		bold_won = true
	_read_mode()
	_hook("on_cycle_done", [cycle])
	if state == "end":
		return
	for e in enemies.duplicate():
		if not e.is_boss:
			_remove_enemy(e, false)
	projs_clear()
	_facts_new = _facts_new.filter(ShortText.teaches)   # a game rule alone is no reason to stop: it stays in the notes
	# a campaign win goes straight to the results, which list every record: nothing delays it
	var to_results := boss_dead and not short and not endless and not boss_only and mut == null
	if (held_cards.is_empty() and _facts_new.is_empty()) or bot or to_results:
		held_cards.clear()
		_facts_new.clear()
		_after_wave()
	else:
		_open_held_cards()


func _after_wave() -> void:
	_cover_hud(false)
	if short:
		_end_run(true)  # one wave only
		return
	if endless:
		_endless_next()
		return
	if boss_dead:
		_end_run(true)
		return
	if boss_cycle:
		# boss survived the tide: another tide cycle (boss keeps its health)
		state = "play"
		if tide_mode:
			_set_phase("prep")
		else:
			_queue_wave()
			_set_phase("rise")
		return
	cycle += 1
	if army:
		army.on_wave_end()
	Save.add_merit(0)
	if cycle == 1 and str(ep.get("id", "")) == str(Data.episodes[0]["id"]):
		_open_upgrades()  # first battle: keep the pace, the first quiz comes after wave 2
		return
	Music.prewarm(["win", "lose"])   # behind the panel, not in the fight
	state = "quiz"
	_open_quiz()


## The play mode, asked anew between waves: what follows a wave (quiz or not, cards to read) is already the new one.
func _read_mode() -> void:
	learn = Learn.on(args)
	if learn:
		return
	plain_waves = true
	held_cards.clear()
	_facts_new.clear()
	if secrets != null:
		secrets.queue_free()
		secrets = null


## Endless mode: pay for the wave, heal a little, a quiz every third wave and a card after every wave.
func _endless_next() -> void:
	cycle += 1
	var pay := 4 + cycle
	run_merit += pay
	_owe(0, pay)
	player.hp = minf(player.max_hp, player.hp + 12.0)
	if target:
		target.hp = minf(target.max_hp, target.hp + target.max_hp * 0.15)
	if line_rule:
		line_hp = mini(line_hp + 2, 10)
		_update_cycle_label()
	if army:
		army.on_wave_end()
	if bot:
		print("BOT endless cleared=%d hp=%d t=%.0f" % [cycle, int(player.hp), time_total])
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--endless-stop=") and cycle >= int(a.get_slice("=", 1)):
				_end_run(false)
				return
	if cycle % 3 == 0:
		state = "quiz"
		_open_quiz()
	else:
		_open_upgrades()


func projs_clear() -> void:
	for p in projs:
		if is_instance_valid(p):
			p.queue_free()
	projs.clear()
	if zero_in != null:
		zero_in.clear()


# ---------------------------------------------------------------- main loop
var _pad_on := false          # gamepad A currently presses buttons (a modal is open)
var _modal_ms := -1


## Gamepad A dashes in battle, so it is not ui_accept there. While a modal is open it is, after a moment
## in which a player still hammering dash cannot pick anything by accident.
func _pad_modal_keys() -> void:
	var want := false
	if modal == null:
		_modal_ms = -1
	else:
		if _modal_ms < 0:
			_modal_ms = Time.get_ticks_msec()
		want = _pad_on or (Time.get_ticks_msec() - _modal_ms >= 500 and not Input.is_action_pressed("dash"))
	if want != _pad_on:
		_pad_on = want
		if Fx.main != null and Fx.main.has_method("_pad_menu_keys"):
			Fx.main._pad_menu_keys(want)


## Leaving the game (another window, a phone call, the home button) pauses a running battle. It never resumes by itself.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT and what != NOTIFICATION_APPLICATION_PAUSED:
		return
	if bot or ui == null:
		return
	_release_input()
	if state == "play" and modal == null:
		_open_pause()


## Forget whatever is held: the release event may never arrive while the game is in the background.
func _release_input() -> void:
	for a in InputMap.get_actions():
		if Input.is_action_pressed(a):
			Input.action_release(a)
	dash_buf = 0.0
	strike_queued = false
	if touch:
		touch.set("attack_down", false)
		touch.set("move_vec", Vector2.ZERO)
		touch.set("_stick_id", -1)
		touch.set("_atk_id", -1)
		touch.call("clear_presses")
		touch.queue_redraw()


func _process(delta: float) -> void:
	_pad_modal_keys()
	if state == "intro" or state == "end":
		_update_fx(delta)
		return
	if Input.is_action_just_pressed("pause") and modal == null:
		_open_pause()
		return
	if modal != null and modal == _pause_menu and (Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel")):
		_pause_back.call()
		return
	if state != "play":
		hudfx.set_low(false)  # no beating frame round a quiz or a menu; the next battle step brings it back
		_update_fx(delta)
		return
	delta = minf(delta, MAX_STEP * maxf(1.0, Fx.base_ts))  # --ts (bot / QA) makes every step longer on purpose
	if _seal_t > 0.0:
		_hold_seal(delta)
		return
	time_total += delta
	Save.d["play_seconds"] = float(Save.d["play_seconds"]) + delta
	_update_phase(delta)
	_update_player(delta)
	slow_t = maxf(0.0, slow_t - delta)
	buff_t = maxf(0.0, buff_t - delta)
	haste_t = maxf(0.0, haste_t - delta)
	if army:
		army.update(delta)
	if hero_ally:
		hero_ally.update(delta)
	if coop:
		coop.update(delta)
	if squads:
		squads.update(delta)
	_hook("update", [delta])
	_follow_cam(delta)
	_update_scrolls(delta)
	if drops != null:
		drops.update(delta)
	if zero_in != null:
		zero_in.update(delta)
	_update_enemies(delta)
	_update_projs(delta)
	_update_stuck(delta)
	_update_hud()
	_update_fx(delta)   # last: it also asks for the redraws
	_check_end(delta)


func _update_tutorial(delta: float) -> void:
	match tut:
		0:
			tut_move += player.vel.length() * delta
			if tut_move > 450.0:
				tut = 1
				Sfx.play("upgrade")
		1:
			if tut_atk >= 3:
				tut = 2
				Sfx.play("upgrade")
		2:
			if dash_t > 0.0:
				tut = -1
				Save.mark_seen("tutorial_controls")
				Fx.main.toast(Loc.t("pr_done"), UI.GREEN)
				_drop_scroll(Vector2.ZERO)


## Row of the practice card: a coin per step, then (keyboard and gamepad only) the keys of the step.
func _tut_top_row() -> HBoxContainer:
	_tut_row = HBoxContainer.new()
	_tut_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tut_row.add_theme_constant_override("separation", 8)
	_tut_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var coin := Control.new()
		coin.custom_minimum_size = Vector2(18, 18)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.draw.connect(func():
			var key := "coin_done" if i < tut else ("coin_now" if i == tut else "coin_todo")
			if not HudSkin.draw_sprite(coin, key, Rect2(0, 0, 18, 18)):
				coin.draw_circle(Vector2(9, 9), 8.0, UI.GOLD if i <= tut else UI.PAPER_SHADE, i < tut, -1.0 if i < tut else 2.0))
		_tut_row.add_child(coin)
	_tut_keys = HBoxContainer.new()
	_tut_keys.add_theme_constant_override("separation", 6)
	_tut_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tut_keys.visible = false
	_tut_row.add_child(_tut_keys)
	return _tut_row


## Runs only when the step, the swings left or the input device changed.
func _refresh_tut(card: int) -> void:
	var old_step := -1 if _tut_shown < 0 else floori(_tut_shown / 20.0)
	var old_pad := posmod(_tut_shown, 2) == 1
	_tut_shown = card
	tut_lbl.text = Loc.t(["pr_move", "pr_attack", "pr_dash"][clampi(tut, 0, 2)]) + ("  ×%d" % maxi(0, 3 - tut_atk) if tut == 1 else "")
	if tut == old_step and old_pad == pad_last:
		if tut == 1:   # one blow less to go
			_stamp(tut_lbl, 1.2)
		return
	if not hud_touchy:
		_fill_tut_keys()
	tut_box.reset_size()
	_place_tut()
	if tut == old_step:
		return
	for i in 3:
		(_tut_row.get_child(i) as Control).queue_redraw()
	if Access.reduce_motion():
		return
	if old_step < 0:  # the card arrives: fade and drop into place
		tut_box.offset_transform_enabled = true
		tut_box.offset_transform_position = Vector2(0, -12)
		tut_box.modulate.a = 0.0
		var tw := tut_box.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(tut_box, "offset_transform_position", Vector2.ZERO, UI.T_BASE)
		tw.tween_property(tut_box, "modulate:a", 1.0, UI.T_BASE)
		return
	tut_lbl.modulate.a = 0.0
	tut_lbl.create_tween().tween_property(tut_lbl, "modulate:a", 1.0, 0.12)
	if tut > old_step:  # the coin just earned pops
		var coin := _tut_row.get_child(tut - 1) as Control
		coin.offset_transform_enabled = true
		coin.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		coin.offset_transform_scale = Vector2(1.4, 1.4)
		coin.create_tween().tween_property(coin, "offset_transform_scale", Vector2.ONE, UI.T_BASE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The keys of the current step as the player has bound them (on a gamepad: its button; the stick has no chip).
func _fill_tut_keys() -> void:
	for c in _tut_keys.get_children():
		_tut_keys.remove_child(c)
		c.queue_free()
	var data: Dictionary = Keymap.load_saved()
	var acts: Array = [["move_up", "move_left", "move_down", "move_right"], ["attack"], ["dash"]][clampi(tut, 0, 2)]
	if tut == 1 and not pad_last:
		_tut_keys.add_child(HudSkin.picture("mouse", 40.0))
	for a: String in acts:
		var key := ""
		if pad_last:
			var btn := Keymap.pad_of(data, a)
			key = Keymap.pad_name(btn) if btn >= 0 else ""
		else:
			var code := Keymap.key_of(data, a, 0)
			if code == 0:
				code = Keymap.key_of(data, a, 1)
			key = Keymap.key_name(code) if code != 0 else ""
		if key == "":
			continue
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(40, 40)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", HudSkin.box(UI.PAPER_LIGHT, UI.INK, 8, 2, 8))
		var l := UI.label(key, 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
		l.add_theme_font_override("font", UI.FONT_STRONG)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.z_index = 1  # with the other HUD texts
		chip.add_child(l)
		chip.set_meta("act", a)
		_tut_keys.add_child(chip)
	_tut_keys.visible = _tut_keys.get_child_count() > 0
	HudSkin.flush()


## Under the phase plate on touch; low on the screen elsewhere, moved up when big text makes the card taller.
func _place_tut() -> void:
	tut_box.position = Vector2((VW - tut_box.size.x) * 0.5, 136.0 if hud_touchy else minf(H * 0.7, H - 12.0 - tut_box.size.y))


## 3D only: the camera looks from the south, so the hero and his first goal are where the card lies in 2D. It goes to the
## bottom edge; while somebody talks down there it goes over a hero who stands low, or to its 2D place.
func _clear_tut() -> void:
	if not bark_panel.visible:
		tut_box.position.y = H - 10.0 - tut_box.size.y
		return
	var y := _seen_at(player.position).y
	if y < H * 0.62:
		_place_tut()
	else:
		tut_box.position.y = y - 130.0 - tut_box.size.y


## The key caps of the practice light up under the finger.
func _light_tut_keys() -> void:
	for c: Control in _tut_keys.get_children():
		if c.has_meta("act"):
			var tint := Color(1.0, 0.82, 0.38) if Input.is_action_pressed(str(c.get_meta("act"))) else Color.WHITE
			if c.self_modulate != tint:
				c.self_modulate = tint


func _update_phase(delta: float) -> void:
	if tut >= 0:
		_update_tutorial(delta)
		return
	phase_t += delta
	if tide_mode:
		match phase:
			"prep":
				tide = 0.1
				if phase_t >= phase_dur or _all_planted(delta):
					_set_phase("rise")
			"rise":
				tide = lerpf(0.1, 0.95, clampf(phase_t / phase_dur, 0.0, 1.0))
				if phase_t >= phase_dur:
					_set_phase("high")
			"high":
				tide = move_toward(tide, 0.95, delta * 1.5)  # no jump when the rise was cut short
				if phase_t >= phase_dur:
					_set_phase("ebb")
			"ebb":
				var out := clampf(phase_t / phase_dur, 0.0, 1.0)
				tide = lerpf(0.95, 0.1, pow(out, CL.EBB_EASE) if _tide_wave() else out)
				if phase_t >= phase_dur and not (_tide_wave() and _ship_held()):   # a ship on the stakes is still to be won
					_wave_cleared()
					return
		if _tide_wave() and _ships_lured(delta):   # the water answers the fight instead of the clock
			if phase == "rise":
				_set_phase("high")
				phase_dur = CL.HIGH_SHORT
			elif phase_t >= CL.HIGH_SHORT:
				_set_phase("ebb")
			return
		# the whole wave fell while the water still rose: bring the high tide now instead of waiting on an empty river
		if phase == "rise" and not boss_cycle and wave_out > 0 and wave_queue.is_empty() and enemies.is_empty():
			_clear_t += delta
			if _clear_t >= CL.EMPTY_WAIT:
				_set_phase("high")
				return
		# early finish: everything dead after the wave arrived
		if phase in ["high", "ebb"] and wave_queue.is_empty() and enemies.is_empty() and not boss_cycle:
			if phase_t > 1.2:
				_wave_cleared()
				return
		if boss_dead and enemies.is_empty():
			_wave_cleared()
			return
	else:
		tide = 0.9
		if wave_queue.is_empty() and enemies.is_empty():
			if boss_cycle and boss_dead:
				_wave_cleared()
				return
			if not boss_cycle or boss_spawned:
				if phase_t > 1.2:
					_wave_cleared()
					return
	if bot:
		_bot_gap(delta)
	# spawning
	if (not tide_mode and phase == "rise") or (tide_mode and phase == "rise" and (tide >= 0.3 or _scouts_due())) or (tide_mode and phase in ["high", "ebb"]):
		if wave_queue.size() > 0:
			if boss_cycle:
				_spawn_boss_wave(delta)
			else:
				_spawn_wave_part(delta)


# ---------------------------------------------------------------- the tide follows the fight (Bạch Đằng 938, 1288)
## Game rules, not history: how fast the water moves, and that it waits for the ships. The boss's wave keeps its own
## clock (flagship_boss.gd phase_seconds).
var _planted_t := 0.0          # since the last stake of this low tide went in
var _lured_t := 0.0            # since the first big ship came past the stakes, with the whole wave in


func _tide_wave() -> bool:
	return tide_mode and not land and not boss_cycle


## Every stake is in: no waiting for the clock.
func _all_planted(delta: float) -> bool:
	_planted_t = _planted_t + delta if stakes_left <= 0 and _tide_wave() else 0.0
	return _planted_t >= CL.PLANTED_WAIT


## Two light boats come in with the first of the flood; the ships wait for deeper water.
func _scouts_due() -> bool:
	return _tide_wave() and wave_out < CL.SCOUTS and not wave_queue.is_empty() and wave_queue[0] == "light"


## Most of the light boats are beaten and the big ships have followed the hero past the stakes: time for the water to fall.
func _ships_lured(delta: float) -> bool:
	if not phase in ["rise", "high"] or wave_out == 0 or not wave_queue.is_empty() or enemies.is_empty():
		return false
	var ships := 0
	var past := 0
	for e: Unit in enemies:
		if e.kind != "heavy":
			continue
		ships += 1
		if _stake_ahead(e) != null:
			past += 1
	if past > 0:
		_lured_t += delta
	return enemies.size() - ships <= CL.TURN_REST and CL.tide_turns(ships, past, _lured_t)


func _ship_held() -> bool:
	return enemies.any(func(e: Unit) -> bool: return e.is_stuck())


## The stake a ship runs onto when the ebb carries it back out to the east; null = open water.
func _stake_ahead(e: Unit) -> Node2D:
	var best: Node2D = null
	var near := 1e9
	for s: Node2D in stakes:
		var off := s.position - e.position
		if CL.on_the_way(off) and off.length_squared() < near:
			near = off.length_squared()
			best = s
	return best


## The boss and his escort: not split, not capped (episode rules hold them back with spawn_timer).
func _spawn_boss_wave(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	group_id += 1
	if tide_mode or line_rule or wave_queue[0] == "boss":
		_spawn(wave_queue.pop_front())
		spawn_timer = 0.9 if tide_mode else (1.1 if line_rule else 1.6)
		return
	# a squad marches in together from one entry point
	var at := _march_in(_entry_point())
	if not _announced and not bot:
		_announced = true
		_announce_entry(at)
	var n := mini(wave_queue.size(), randi_range(3, 5))
	for i in n:
		if wave_queue.is_empty() or wave_queue[0] == "boss":
			break
		_spawn(wave_queue.pop_front(), at + Vector2(randf_range(-60, 60), randf_range(-60, 60)))
	spawn_timer = 3.4 + 0.4 * n


## An ordinary wave: opening, reinforcement, final push (combat_logic), with a cap on how many are on the field.
func _spawn_wave_part(delta: float) -> void:
	if wave_ends.is_empty():  # planned late: mutators add to the queue after it is made
		if _one_body():
			wave_ends = [wave_queue.size()]
		else:
			if _free_entry():
				wave_shape = CL.wave_shape(cycle, _episode_index())
			wave_ends = CL.wave_parts(wave_queue.size(), wave_shape)
	var split := wave_ends.size() > 1
	if wave_out > 0 and enemies.is_empty():
		spawn_timer = minf(spawn_timer, CL.EMPTY_WAIT)
	var last := wave_part >= wave_ends.size() - 1
	if not last and wave_out >= wave_ends[wave_part] and wave_groups.is_empty():
		part_wait += delta
		if not CL.part_due(enemies.size(), part_wait, diff):
			return
		wave_part += 1
		part_wait = 0.0
		part_entry = Vector2.INF
		spawn_timer = 0.0
		last = wave_part >= wave_ends.size() - 1
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	# an ambush is judged on the whole column or fleet being in the reach, so no cap holds any of it back
	var room := wave_queue.size() if _ambush() else CL.alive_cap(bool(Save.get_v("low_fx", false))) - enemies.size()
	if room <= 0:
		return
	var new_part := _part_said != wave_part
	_part_said = wave_part
	group_id += 1
	if tide_mode or line_rule:
		_spawn(wave_queue.pop_front())
		wave_out += 1
		spawn_timer = 0.9 if tide_mode else 1.1
		if new_part and wave_part > 0:
			_announce_part(enemies.back().position)
		return
	if new_part and split and wave_part == (1 if wave_shape == "pincer" else 2) and wave_shape != "one":
		_plan_groups((wave_queue.size() if last else mini(wave_ends[wave_part] - wave_out, wave_queue.size())))
		var marks: Array[Vector2] = []
		for g: Dictionary in wave_groups:
			g["at"] = _march_in(g["at"])
			marks.append(g["at"])
		part_entry = marks[0]
		_announce_part(marks[0], marks)
	if not wave_groups.is_empty():
		_spawn_groups(room)
		return
	# a squad marches in together; the final push comes from another side than the opening
	var at := part_entry
	if not split or part_entry == Vector2.INF:
		part_entry = _second_entry(opening_entry) if split and last else _entry_point()
		at = part_entry
		if wave_part == 0:
			opening_entry = part_entry
	elif rule and rule.has_method("entry_point"):
		at = _entry_point()  # a rule moves its entry (and keeps it off the hero): ask for every squad
	at = _march_in(at)
	if new_part:
		_announce_part(at)
	var due := wave_queue.size() if last else mini(wave_ends[wave_part] - wave_out, wave_queue.size())
	var n := due if split and due <= 5 else mini(due, randi_range(3, 5))  # a small part comes all together
	n = mini(n, room)
	for i in n:
		_spawn(wave_queue.pop_front(), at + Vector2(randf_range(-60, 60), randf_range(-60, 60)))
	wave_out += n
	spawn_timer = 3.4 + 0.4 * n


## A shaped part: its groups come from different sides, those without a gap in the same moment.
func _spawn_groups(room: int) -> void:
	while room > 0 and not wave_groups.is_empty() and not wave_queue.is_empty():
		var g: Dictionary = wave_groups[0]
		var n := mini(mini(int(g["n"]), room), wave_queue.size())
		for i in n:
			_spawn(wave_queue.pop_front(), (g["at"] as Vector2) + Vector2(randf_range(-45, 45), randf_range(-45, 45)))
		wave_out += n
		room -= n
		g["n"] = int(g["n"]) - n
		if int(g["n"]) > 0:
			break   # the field is full: the rest of this group follows
		wave_groups.pop_front()
		if not wave_groups.is_empty():
			group_id += 1   # every group is a squad of its own
			if float(g["gap"]) > 0.0:
				spawn_timer = float(g["gap"])
				return
	if wave_queue.is_empty():
		wave_groups.clear()
	spawn_timer = 1.0


## Split the next `due` soldiers into the wave's shape. In a ring the heavies come last, together, after a gap to dash through.
func _plan_groups(due: int) -> void:
	var part := wave_queue.slice(0, due)
	var rest := wave_queue.slice(due)
	var ring := wave_shape == "ring"
	var heavies := part.filter(func(k): return k == "heavy")
	var light := part.filter(func(k): return k != "heavy")
	var want := CL.shape_groups(wave_shape, due, diff)
	var apart := ring and want > 1 and not heavies.is_empty() and light.size() >= want - 1
	var sides := _far_sides(want)
	wave_queue = light + heavies + rest
	wave_groups.clear()
	var each := want - 1 if apart else want   # groups the lighter soldiers (or everyone) are dealt to
	var pool := light.size() if apart else due
	for i in each:
		wave_groups.append({"at": sides[i], "n": pool * (i + 1) / each - pool * i / each, "gap": 0.0})
	if apart:
		wave_groups.back()["gap"] = CL.HEAVY_GAP
		wave_groups.append({"at": sides[want - 1], "n": heavies.size(), "gap": 0.0})


## `count` places to come from, as far apart round the hero as the map allows: the entries of the map first, then open
## ground at its edges with nothing solid between it and the hero. Never beside the place he defends.
func _far_sides(count: int) -> Array[Vector2]:
	var me := player.position
	var spots: Array[Vector2] = [_second_entry(opening_entry)]
	if terrain != null:
		for p: Vector2 in terrain.entry_points():
			if p.distance_to(me) > 350.0 and p != spots[0]:
				spots.append(p)
	if land:
		var seen := view_rect().grow(20.0)
		for p: Vector2 in [Vector2(WW + 40.0, me.y), Vector2(me.x, -40.0), Vector2(me.x, WH + 40.0), Vector2(-40.0, me.y),
				Vector2(WW + 40.0, 60.0), Vector2(WW + 40.0, WH - 60.0), Vector2(60.0, -40.0), Vector2(60.0, WH + 40.0)]:
			if not seen.has_point(p) and p.distance_to(me) > 400.0 and (target == null or p.distance_to(target.position) > 520.0) \
					and (terrain == null or terrain.los(p, me)):
				spots.append(p)
	var angles := spots.map(func(p: Vector2) -> float: return (p - me).angle())
	var out: Array[Vector2] = []
	for i in CL.spread(angles, count, deg_to_rad(35.0)):
		out.append(spots[i])
	while out.size() < count:   # a map with one way in: they come one behind the other
		out.append(out[out.size() % maxi(1, out.size())])
	return out


## Waves that may be shaped and brought near: they walk in over open ground, and no rule decides where from.
func _free_entry() -> bool:
	return not tide_mode and not line_rule and not _ambush() and not (rule != null and rule.has_method("entry_point"))


## From an entry of the map along the way they would walk anyway (round walls, through gates) to just outside the picture.
## Worked out once for a squad, not while it walks.
func _march_in(from: Vector2, margin := CL.MARCH_VIEW) -> Vector2:
	if not _free_entry():
		return from
	var near := view_rect().grow(margin)
	var me := player.position
	var at := from
	var open := terrain == null
	for i in 60:
		if near.has_point(at) or at.distance_squared_to(me) < CL.MARCH_NEAR * CL.MARCH_NEAR \
				or (target != null and at.distance_squared_to(target.position) < CL.MARCH_NEAR * CL.MARCH_NEAR):
			break
		open = open or terrain.los(at, me)   # from here on the way is straight
		at += (at.direction_to(me) if open else terrain.path_dir(at, me)) * 40.0
	return terrain.push_out(at, 30.0) if terrain != null and at != from else at


## These waves stay in one body: the first wave of the first battle, and rules that ambush a whole column or fleet.
func _one_body() -> bool:
	return (cycle == 0 and _first_battle()) or _ambush()


func _ambush() -> bool:
	return str(mode.get("rule", "")) in ["chi_lang", "rach_gam"]


func _episode_index() -> int:
	for i in Data.episodes.size():
		if str(Data.episodes[i]["id"]) == str(ep.get("id", "")):
			return i
	return 0


func _first_battle() -> bool:
	return str(ep.get("id", "")) == str(Data.episodes[0]["id"])


func _announce_part(at: Vector2, all: Array[Vector2] = []) -> void:
	entry_marks = all if not all.is_empty() else ([at] as Array[Vector2])
	entry_mark_t = 2.5
	if not bot:
		_announce_entry(at, all)


func _second_entry(first: Vector2) -> Vector2:
	var q := first
	for i in 8:
		q = _entry_point()
		if q.distance_to(first) > 350.0:
			return q
	if terrain and (rule == null or not rule.has_method("entry_point")):  # only one entry is far from the hero: take another
		for p: Vector2 in terrain.entry_points():
			if p.distance_to(first) > q.distance_to(first) and p.distance_to(player.position) > 300.0:
				q = p
	return q


## Test bot: report a wave that leaves the field empty for more than 3 s.
func _bot_gap(delta: float) -> void:
	if wave_out == 0 or boss_cycle or phase == "prep" or not enemies.is_empty():
		_gap_t = 0.0
		return
	if _gap_t <= 3.0 and _gap_t + delta > 3.0:
		print("BOT gap over 3 s cycle=%d phase=%s left=%d" % [cycle, phase, wave_queue.size()])
	_gap_t += delta


func _check_end(_delta: float) -> void:
	if player.hp <= 0.0 and (coop == null or coop.both_down()):  # two players: lost only when both heroes are down
		_end_run(false)
	elif target and target.hp <= 0.0:
		_end_run(false)
	elif line_rule and line_hp <= 0:
		_end_run(false)
	elif rule and rule.has_method("end_check"):
		var r := int(rule.end_check())  # 1 = won by the rule, -1 = lost by the rule
		if r != 0:
			_end_run(r > 0)


# ---------------------------------------------------------------- player
func _move_input() -> Vector2:
	if bot:
		return _bot_move()
	var v := steer.read()
	if touch and touch.get("move_vec") != null and (touch.get("move_vec") as Vector2).length() > 0.05:
		v = touch.get("move_vec")
	return v


func _aim_dir() -> Vector2:
	if bot:
		var nb := _nearest_enemy(player.position)
		if nb and nb.position.distance_to(player.position) > 130.0:
			for e: Unit in enemies:  # nothing in the hero's face: shoot the nearest archer first
				if e.shoot_rate > 0.0 and e.position.distance_to(player.position) < 380.0 and (nb.kind != "archer" or e.position.distance_to(player.position) < nb.position.distance_to(player.position) + 120.0):
					nb = e
					break
		return (nb.position - player.position).normalized() if nb else Vector2.RIGHT
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy.length() > 0.4:
		return joy.normalized()
	if _aims_by_mouse():
		var m: Vector2 = (get_global_mouse_position() if view3d == null else view3d.pointer()) - player.position
		if m.length() >= 4.0:
			return m.normalized()
	else:
		var e := _assist_target()
		if e:
			return (e.position - player.position).normalized()
	return _facing()


const AIM_MS := 1200          # a mouse that moved this recently still aims for the attack key
const AIM_PX := 24.0          # ... if it was a movement, not a knock against the table
const AIM_KEEP := 0.65        # the target in hand counts as this much nearer than it is


func _note_aim(event: InputEvent) -> void:
	# a finger is no mouse, and the click on a card or a menu aims at nobody
	if state != "play" or not (event is InputEventMouse) or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var now := Time.get_ticks_msec()
	if event is InputEventMouseButton:
		if event.pressed:
			_aim_ms = now
	elif event is InputEventMouseMotion:
		_aim_px = (_aim_px if now - _aim_last < 250 else 0.0) + (event as InputEventMouseMotion).relative.length()
		_aim_last = now
		if _aim_px >= AIM_PX:
			_aim_ms = now


## The cursor aims for whoever uses the mouse: its button is down, or it has just been moved. A key, a gamepad button, the
## touch button and auto-attack are aimed at an enemy instead (_assist_target).
func _aims_by_mouse() -> bool:
	if touch or auto_attack:
		return false
	if (pad_last or coop != null) and Input.get_connected_joypads().size() > 0:
		return false
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Time.get_ticks_msec() - _aim_ms < AIM_MS


func _facing() -> Vector2:
	return _way if _way_age < 0.25 else Vector2.RIGHT.rotated(player.heading)


## Nearest enemy, one ahead of the hero counting as nearer than one behind him. The same one is kept until another is clearly
## better, so the aim does not flicker between two. With a blade, whoever stands within its reach comes first: a stroke at
## somebody out of reach, with another one beside the hero, hits nobody.
func _assist_target() -> Unit:
	var front := _facing()
	var reach: float = 105.0 * float(mods["melee_r"]) if WEAPONS[weapon]["melee"] else INF
	var best: Unit = null
	var least := INF
	for e: Unit in enemies:
		if not is_instance_valid(e) or (fog and e.fog_alpha < 0.5):
			continue
		var off := e.position - player.position
		var far := off.length()
		var score := maxf(0.0, far - e.radius) * (1.3 - 0.3 * off.dot(front) / maxf(far, 1.0))
		if e == _aim_at:
			score *= AIM_KEEP
		if far >= reach + e.radius:
			score += 10000.0
		if score < least:
			least = score
			best = e
	_aim_at = best
	return best


func _nearest_enemy(p: Vector2) -> Unit:
	var best: Unit = null
	var bd := 1e9
	for e in enemies:
		var d := p.distance_squared_to(e.position)
		if d < bd:
			bd = d
			best = e
	return best


func _update_player(delta: float) -> void:
	player.hurt_cd = maxf(0.0, player.hurt_cd - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	stake_cd = maxf(0.0, stake_cd - delta)
	dash_cd_t = maxf(0.0, dash_cd_t - delta)
	swing_t = maxf(0.0, swing_t - delta)
	for g in ghosts:
		g["age"] = float(g["age"]) + delta
	ghosts = ghosts.filter(func(g): return float(g["age"]) < 0.25)
	if _seal_t <= 0.0:   # nothing to hit while the seal stands: the combo and the counter wait for the next wave
		combo_t = maxf(0.0, combo_t - delta)
		counter_t = maxf(0.0, counter_t - delta)
	if combo_t <= 0.0:
		combo = 0
	chain_idle += delta
	if dash_window > 0.0:
		dash_window -= delta
		if dash_window <= 0.0:
			strike_queued = false
	var glow := Color(1.0, 0.85, 0.35) if counter_t > 0.0 else Color.WHITE
	if player.tint != glow:
		player.tint = glow
	if coop and player.hp <= 0.0:  # downed in a two-player battle: lie still until the other hero revives
		player.vel = Vector2.ZERO
		dash_t = 0.0
		sp_t = 0.0
		return
	if float(mods["regen"]) > 0.0 and _seal_t <= 0.0:
		player.hp = minf(player.max_hp, player.hp + float(mods["regen"]) * delta)
	ambush_cd = maxf(0.0, ambush_cd - delta)
	if Input.is_action_just_pressed("cmd_follow"):
		_command("follow")
	elif Input.is_action_just_pressed("cmd_hold"):
		_command("hold")
	elif Input.is_action_just_pressed("cmd_charge"):
		_command("charge")
	var mv := _move_input()
	_way_age += delta
	if mv.length() > 0.2:
		_way = mv.normalized()
		_way_age = 0.0
	var spd: float = player.speed * float(mods["speed"]) * (1.25 if haste_t > 0.0 else 1.0)
	if terrain and dash_t <= 0.0:
		spd *= terrain.speed_mul(player.position)
	if sp_t <= 0.0 and dash_t <= 0.0:
		player.immune_t = maxf(0.0, player.immune_t - delta)
		_dash_input(delta, mv)
	if sp_t > 0.0:
		_update_lunge(delta)
	elif dash_t > 0.0:
		dash_t -= delta
		player.vel = dash_dir * 720.0
		player.immune_t = maxf(player.immune_t, 0.2)  # never shortens a longer shield
		if randf() < 0.6:
			_particle(player.position, Color(0.8, 0.9, 1.0, 0.8), 1)
		ghosts.append({"p": player.position, "rot": player.heading, "age": 0.0})
		if dash_t <= 0.0:
			dash_window = CL.DASH_WINDOW
			_hook("on_dash_end")
	else:
		player.vel = Steer.velocity(player.vel, mv * spd if mv.length() > 0.05 else Vector2.ZERO, spd, not land, delta)
	if touch:
		touch.set("dash_pressed", false)
	var from := player.position
	var at := from
	if sp_t <= 0.0:
		at += player.vel * delta
	if terrain:
		var free := at
		at = terrain.push_out(at, player.radius * 0.8)
		if at != free and dash_t <= 0.0 and sp_t <= 0.0:
			at = steer.slip(terrain, from, at, mv * spd, player.radius * 0.8, delta)
	player.position = at
	_clamp_to_water(player)
	if player.vel.length() > 20.0:
		player.heading = lerp_angle(player.heading, player.vel.angle(), 1.0 - exp(-20.0 * delta))
	# attack
	# a click on a button of the HUD is no attack; the attack key is one wherever the pointer rests
	var mouse_atk := Input.is_action_pressed("attack") and not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control() is Button)
	var attacking: bool = (bot and enemies.size() > 0 and not (bot_passive and phase != "ebb")) or mouse_atk or (touch != null and touch.get("attack_down") == true)
	if auto_attack and not attacking and tut != 1:
		var ne := _nearest_enemy(player.position)
		attacking = ne != null and ne.position.distance_to(player.position) < (150.0 if WEAPONS[weapon]["melee"] else 460.0)
	if dash_t > 0.0:
		strike_queued = strike_queued or attacking
	elif sp_t <= 0.0:
		var strike := dash_window > 0.0 and (attacking or strike_queued)  # a dash strike ignores the cooldown once
		if strike or (attacking and atk_cd <= 0.0):
			if strike:
				dash_window = 0.0
				strike_queued = false
			_player_attack(strike)
	# special
	var want_special := Input.is_action_just_pressed("special")
	if touch:
		want_special = want_special or touch.get("special_pressed") == true
		touch.set("special_pressed", false)
	if not want_special and (auto_attack or bot) and tut < 0 and CL.meter_full(meter):
		want_special = _auto_special()
	if want_special and CL.meter_full(meter) and dash_t <= 0.0 and sp_t <= 0.0 and _seal_t <= 0.0:  # not wasted on an empty field
		_use_special()
	# stake
	var want_stake: bool = bot_stake or Input.is_action_pressed("stake") or (touch != null and touch.get("stake_pressed") == true)
	if touch:
		touch.set("stake_pressed", false)
	if want_stake and tide_mode and stake_cd <= 0.0 and _seal_t <= 0.0:
		_place_stake()


## A dash goes where the keys point, else where they pointed a moment ago, else ahead.
func _dash_input(delta: float, mv: Vector2) -> void:
	if Input.is_action_just_pressed("dash") or (touch and touch.get("dash_pressed") == true):
		dash_buf = 0.15
	dash_buf = maxf(0.0, dash_buf - delta)
	if bot and dash_cd_t <= 0.0:
		var bn := _nearest_enemy(player.position)
		if bn and bn.position.distance_to(player.position) < bn.radius + 70.0:
			dash_buf = 0.15
		var crowd := 0
		for ce: Unit in enemies:  # surrounded: dash out
			if ce.position.distance_to(player.position) < ce.radius + 110.0:
				crowd += 1
		if crowd >= 2:
			dash_buf = 0.15
	if dash_buf > 0.0 and dash_cd_t <= 0.0:
		dash_buf = 0.0
		dodged = false
		dash_dir = mv.normalized() if mv.length() > 0.2 else _facing()
		dash_t = 0.2 + delta   # it moves in this very step, and still protects for the full 0.2 s
		dash_cd_t = 1.1 * float(mods["dash_cd"])
		Sfx.play("dash")
		Fx.shake(2.0)
		_hook("on_dash", [player.position, dash_dir])


func _player_attack(strike := false) -> void:
	if tut == 1:
		tut_atk += 1
	var w: Dictionary = WEAPONS[weapon]
	var f: Dictionary = CL.FINISH[weapon]
	var dir := _aim_dir()
	player.heading = lerp_angle(player.heading, dir.angle(), 0.5)
	atk_cd = float(w["rate"])
	var every := int(_boon("finisher_every", int(f["every"]), [int(f["every"])]))
	chain = CL.chain_next(chain, chain_idle)
	chain_idle = 0.0
	var fin := CL.is_finisher(chain, every)
	if fin:
		chain = 0
		Sfx.play("finisher")
		if Save.get_v("shake", true) and not Save.get_v("low_fx", false):
			cam_kick = dir * CL.KICK
	var mult := float(f["dmg"]) if fin else 1.0
	if strike:
		mult *= float(_boon("dash_strike_mul", CL.DASH_MUL, [CL.DASH_MUL]))
	var counter := counter_t > 0.0
	if counter:  # the counter is spent on this one attack
		mult *= float(_boon("counter_mul", CL.COUNTER_MUL, [CL.COUNTER_MUL]))
		counter_t = 0.0
	var info := {"src": "melee" if w["melee"] else "arrow", "finisher": fin, "dash_strike": strike, "meter": true, "counter": counter}
	if w["melee"]:
		if strike:
			_shift_player(dir * CL.DASH_LUNGE)
		swing_t = 0.18
		swing_dir = dir
		swing_full = fin
		var r := 105.0 * float(mods["melee_r"]) * (float(f["radius"]) if fin else 1.0)
		swing_r = r
		var half := PI + 0.01 if fin else deg_to_rad(80.0)
		var kb := (float(f["knock"]) if fin else 380.0) * float(_boon("knock_mul", 1.0))
		Sfx.play("swing", 1.0, 0.75 if fin else 1.0)
		var hit_any := false
		var amb_swing := false
		for e in enemies:
			var rr: Vector2 = e.position - player.position
			if rr.length() < r + e.radius and absf(angle_difference(dir.angle(), rr.angle())) <= half:
				amb_swing = _can_ambush()
				break
		for e in enemies.duplicate():
			var rel: Vector2 = e.position - player.position
			if rel.length() < r + e.radius and absf(angle_difference(dir.angle(), rel.angle())) <= half:
				var resist := 0.35 if e.kind == "heavy" or e.is_boss else 1.0
				e.knock = rel.normalized() * kb * resist
				_damage_enemy(e, float(w["dmg"]) * float(mods["dmg"]) * mult, false, amb_swing, info)
				hit_any = true
		if hit_any:
			Fx.hitstop(float(f["hitstop"]) if fin else 0.035)
	else:
		Sfx.play("shoot", 0.7, (1.0 if weapon == "cung" else 0.8) * (0.75 if fin else 1.0))
		var amb_shot := _can_ambush()
		var tone: Color = _boon("shot_color", Color(0.95, 0.68, 0.1), [Color(0.95, 0.68, 0.1)]) if fin else Color.WHITE
		var n := 1 + int(mods["multishot"])
		var spread := deg_to_rad(9.0)
		for i in n:
			var off := (i - (n - 1) * 0.5) * spread
			var p := _hero_proj(dir.rotated(off), float(f["speed"]) if fin else float(w["speed"]), float(w["dmg"]) * float(mods["dmg"]) * mult, info)
			if amb_shot:
				p.set_meta("amb", true)
			p.pierce = int(w["pierce"]) + int(mods["pierce"]) + (int(f["pierce"]) if fin else 0)
			p.length = float(f["length"]) if fin else (34.0 if weapon == "cung" else 52.0)
			if fin:
				p.color = tone


func _hero_proj(dir: Vector2, spd: float, dmg: float, info: Dictionary) -> Proj:
	var p := Proj.new()
	p.team = 0
	p.position = player.position + dir * 26.0
	p.vel = dir * spd
	p.dmg = dmg
	p.life = maxf(float(WEAPONS[weapon]["life"]), 0.6)
	p.radius = 10.0 if weapon == "cung" else 14.0
	p.set_meta("info", info)
	layer_proj.add_child(p)
	projs.append(p)
	return p


## Move the hero at once (dash-strike lunge, spear charge), staying out of walls and on the water.
func _shift_player(step: Vector2) -> void:
	player.position += step
	if terrain:
		player.position = terrain.push_out(player.position, player.radius * 0.8)
	_clamp_to_water(player)


# ---------------------------------------------------------------- special ("Tuyệt kỹ")
func _gain_meter(amount: float) -> void:
	var was := CL.meter_full(meter)
	meter = CL.meter_add(meter, amount * float(_boon("meter_mul", 1.0)))
	if not was and CL.meter_full(meter):
		Sfx.play("special_ready")
	if not was and CL.meter_full(meter) and not bot and not hud_touchy and Fx.main != null and Save.mark_seen("tip_special"):
		Fx.main.toast(Loc.t("cmb_tip_special").replace("{key}", _special_key()), UI.GREEN)   # a thumb button lights up by itself


## Auto-attack players and the test bot: fire when at least three enemies, or a boss, are in reach.
func _auto_special() -> bool:
	var reach: float = CL.AUTO_R[weapon]
	var near := 0
	for e: Unit in enemies:
		if e.position.distance_to(player.position) < reach + (e.radius if e.is_boss else 0.0):
			near += CL.AUTO_COUNT if e.is_boss else 1
	return near >= CL.AUTO_COUNT


func _use_special() -> void:
	meter = 0.0
	specials += 1
	_hook("on_special", [weapon])
	if bot:
		print("BOT special w=%s t=%.0f" % [weapon, time_total])
	var dir := _aim_dir()
	player.heading = dir.angle()
	var info := {"src": "special", "finisher": false, "dash_strike": false}
	_float_text(player.position + Vector2(-40, -70), Loc.t("cmb_sp_" + weapon), UI.GOLD)
	Sfx.play("upgrade", 0.8, 0.7)
	match weapon:
		"cung":
			var arc := deg_to_rad(CL.ARROW_ARC_DEG)
			for i in CL.ARROWS:
				var p := _hero_proj(dir.rotated(-arc * 0.5 + arc * i / float(CL.ARROWS - 1)), float(WEAPONS["cung"]["speed"]), CL.ARROW_DMG * float(mods["dmg"]), info)
				p.pierce = 1
				p.color = Color(0.95, 0.68, 0.1)
			Sfx.play("arrow_rain")
		"giao":
			sp_t = CL.LUNGE_TIME
			sp_dir = dir
			sp_from = player.position
			sp_hit.clear()
			dash_t = 0.0
			player.immune_t = maxf(player.immune_t, CL.LUNGE_TIME + 0.05)
			Sfx.play("spear_charge")
		"cheo":
			Sfx.play("oar_sweep")
			var kb := CL.SWEEP_KNOCK * float(_boon("knock_mul", 1.0))
			swing_t = 0.18
			swing_dir = dir
			swing_full = true
			swing_r = CL.SWEEP_R
			Sfx.play("swing", 1.0, 0.6)
			Fx.shake(8.0)
			for pr in projs:  # the sweep knocks enemy bolts out of the air
				if pr.team != 0 and pr.position.distance_to(player.position) < CL.SWEEP_ERASE_R:
					pr.life = 0.0
			for e in enemies.duplicate():
				var rel: Vector2 = e.position - player.position
				if rel.length() < CL.SWEEP_R + e.radius:
					e.knock = rel.normalized() * kb * (CL.BOSS_KNOCK if e.is_boss else 1.0)
					_damage_enemy(e, CL.SWEEP_DMG * float(mods["dmg"]), false, false, info)


func _update_lunge(delta: float) -> void:
	var step := minf(delta, sp_t)
	sp_t -= delta
	player.vel = sp_dir * (CL.LUNGE_DIST / CL.LUNGE_TIME)
	ghosts.append({"p": player.position, "rot": player.heading, "age": 0.0})
	_shift_player(player.vel * step)
	var kb := CL.LUNGE_KNOCK * float(_boon("knock_mul", 1.0))
	var info := {"src": "special", "finisher": false, "dash_strike": false}
	for e in enemies.duplicate():
		var id: int = e.get_instance_id()
		if sp_hit.has(id):
			continue
		var near := Geometry2D.get_closest_point_to_segment(e.position, sp_from, player.position)
		if near.distance_to(e.position) <= e.radius + CL.LUNGE_REACH:
			sp_hit.append(id)
			var side := 1.0 if (e.position - near).dot(sp_dir.orthogonal()) >= 0.0 else -1.0
			e.knock = sp_dir.orthogonal() * side * kb * (CL.BOSS_KNOCK if e.is_boss else 1.0)
			_damage_enemy(e, CL.LUNGE_DMG * float(mods["dmg"]), false, false, info)
	if sp_t <= 0.0:
		player.vel = sp_dir * player.speed * 0.5


func _place_stake() -> void:
	if phase != "prep" and tide > STAKE_LINE:
		_float_text(player.position, Loc.t("hint_water_high"), UI.INDIGO)
		stake_cd = 0.6
		return
	if stakes_left <= 0:
		_float_text(player.position, Loc.t("hint_no_stakes"), UI.RED)
		stake_cd = 0.6
		return
	for s in stakes:
		if s.position.distance_to(player.position) < 34.0:
			stake_cd = 0.2
			return
	var st := Stake.new()
	st.run = self
	st.tex = Fx.tex("spr_stake")
	st.fire = bool(mods["fire_stake"])
	st.position = player.position
	layer_stakes.add_child(st)
	stakes.append(st)
	stakes_left -= 1
	stake_cd = 0.28
	Sfx.play("stake")
	Fx.shake(2.5)
	_particle(player.position, Color(0.7, 0.85, 1.0, 0.9), 8)
	_first_event("first_stake")


func _clamp_to_water(u: Unit) -> void:
	var was := u.position   # every read and write of a position goes through the engine
	var p := was
	if land:
		var foe := u.team == 1
		if foe and was.x > 30.0 and was.x < WW - 30.0 and was.y > 40.0 and was.y < WH - 40.0 and not u.has_meta("entered"):
			u.set_meta("entered", true)
		if was.x >= 30.0 and was.x <= WW - 30.0 and was.y >= 40.0 and was.y <= WH - 40.0:   # well inside: nothing to hold back
			return
		var out := 60.0 if (foe and (not u.has_meta("entered") or (squads and squads.is_routing(u)))) else 0.0
		p = Vector2(clampf(was.x, 30.0 - out, WW - 30.0 + out), clampf(was.y, 40.0 - out, WH - 40.0 + out))
	else:
		p = Vector2(clampf(was.x, 30.0, WW + 140.0 if u.team == 1 else WW - 30.0),
			clampf(was.y, _bank_top() + u.radius, _bank_bot() - u.radius))
	if p != was:
		u.position = p


func _bank_top() -> float:
	return 78.0 + (1.0 - tide) * 50.0 if tide_mode else 82.0


func _bank_bot() -> float:
	return 642.0 - (1.0 - tide) * 50.0 if tide_mode else 638.0


# ---------------------------------------------------------------- enemies
## One horn; the arrows at the edge and the blinking minimap show where. The sentence is for screen readers only.
func _announce_entry(at: Vector2, all: Array[Vector2] = []) -> void:
	var from: Array[String] = []
	for p: Vector2 in (all if not all.is_empty() else [at]):
		var d := p - player.position
		var key := ("dir_e" if d.x > 0.0 else "dir_w") if absf(d.x) >= absf(d.y) else ("dir_s" if d.y > 0.0 else "dir_n")
		if not from.has(Loc.t(key)):
			from.append(Loc.t(key))
	hud_tb.accessibility_description = Loc.t("enemy_from") % ", ".join(from)
	Sfx.play("horn", 0.8, 0.9)


func _entry_point() -> Vector2:
	if rule and rule.has_method("entry_point"):
		var rp: Vector2 = rule.entry_point()
		if rp != Vector2.INF:
			return rp
	if terrain:
		var pts: Array = terrain.entry_points()
		if not pts.is_empty():
			# prefer entries that are not right next to the hero
			var far: Array = pts.filter(func(q): return (q as Vector2).distance_to(player.position) > 650.0)
			var pool: Array = far if not far.is_empty() else pts
			return pool[randi() % pool.size()]
	if land:
		var best := Vector2(WW + 40, WH * 0.5)
		for i in 6:
			var q: Vector2
			match randi() % 3:
				0: q = Vector2(WW + 40, randf_range(120, WH - 120))
				1: q = Vector2(randf_range(WW * 0.3, WW - 80), -40)
				_: q = Vector2(randf_range(WW * 0.3, WW - 80), WH + 40)
			if q.distance_to(player.position) > 700.0:
				return q
			best = q
		return best
	if line_rule:
		return Vector2(randf_range(220.0, W - 180.0), _bank_top() + 30.0)
	return Vector2(WW + 90, randf_range(_bank_top() + 100, _bank_bot() - 100))


func _spawn(kind: String, at: Vector2 = Vector2.INF) -> void:
	var u := Unit.new()
	u.team = 1
	u.land = land
	var hm := 1.0 + 0.06 * heat
	if kind == "boss":
		var b: Dictionary = mode.get("boss", {})
		u.kind = "boss"
		u.is_boss = true
		u.max_hp = float(b.get("hp", 600.0)) * (1.0 + 0.15 * heat)
		if diff != "easy" and not boss_only and _free_entry() and not _boss_owns(u):
			u.max_hp *= CL.BOSS_NEAR_HP
		u.hp = u.max_hp if boss_hp_saved < 0.0 else boss_hp_saved
		u.speed = 80.0
		u.radius = 62.0
		u.tex_h = 240.0
		u.contact_dmg = 22.0
		u.draft = 0.72
		u.merit = 25
		u.shoot_rate = 2.6
		u.armor = 0.8 if tide_mode else 0.0
		u.tex = Fx.tex("spr_boss_" + str(ep.get("id", "")))  # an episode's own boss art, when it exists
		if u.tex == null:
			u.tex = Fx.tex("spr_land_boss") if land and Fx.tex("spr_land_boss") else Fx.tex("spr_boss")
		if boss_art == null:
			boss_art = _attach("res://src/game/boss_art.gd")
		var eid := str(ep.get("id", ""))
		if boss_art != null and boss_art.has_method("active") and bool(boss_art.active(eid)):
			u.art = boss_art
		if boss_art != null and boss_art.has_method("is_hazard") and bool(boss_art.is_hazard(eid)):
			u.set_meta("hazard", true)
		boss_seen = true
		boss = u
		boss_spawned = true
		Music.play("boss")
		_show_boss_bar(b)
		_bark("boss")
	else:
		var k: Dictionary = KINDS[kind]
		u.kind = kind
		u.max_hp = float(k["hp"]) * (1.0 + 0.1 * heat)
		u.hp = u.max_hp
		u.speed = float(k["speed"]) * hm
		u.radius = float(k["radius"])
		u.tex_h = float(k["h"])
		u.contact_dmg = float(k["contact"])
		u.draft = float(k["draft"]) if (tide_mode and not land) else 0.0
		u.merit = int(k["merit"])
		u.shoot_rate = float(k["rate"])
		u.armor = 0.75 if (kind == "heavy" and tide_mode) else 0.0
		u.tex = _enemy_tex(kind)
		if kind == "archer":
			u.tint = Color(1.0, 0.82, 0.82)
	if kind == "heavy" and _tide_wave():
		u.max_hp *= CL.SHIP_HP
		u.hp = u.max_hp
	if land:
		# land levels have no tide/stakes advantage, so enemies are softer than on water
		u.max_hp *= 0.8
		u.hp = u.max_hp if kind != "boss" or boss_hp_saved < 0.0 else u.hp
		u.contact_dmg *= 0.7
		u.tint = Color.from_string(str(mode.get("faction_color", "#ffffff")), Color.WHITE).lerp(Color.WHITE, 0.55) if kind != "boss" else Color.WHITE
	if endless:
		u.max_hp *= 1.0 + 0.06 * cycle
		u.hp = u.max_hp
		u.contact_dmg *= minf(1.0 + 0.03 * cycle, 2.0)
	if float(dm["hp"]) != 1.0:  # difficulty
		u.max_hp *= float(dm["hp"])
		if kind != "boss" or boss_hp_saved < 0.0:
			u.hp = u.max_hp
	if kind == "light" and wave_role != "":
		if CL.takes_role(role_seen, diff):
			u.foe = wave_role
		role_seen += 1
	if u.foe != "":  # a special soldier is not one of the weaker extra lights
		u.max_hp *= float(CL.ROLE_HP[u.foe])
		u.hp *= float(CL.ROLE_HP[u.foe])
		u.speed *= float(CL.ROLE_SPEED[u.foe])
		u.slam_cd = 1.0 if u.foe == "charger" else 0.0
	elif kind == "light" and light_hp_mul != 1.0:
		u.max_hp *= light_hp_mul
		u.hp *= light_hp_mul
		u.contact_dmg *= light_dmg_mul
	if helper:  # Ông Sử's help: enemies a little weaker (hp -10%)
		u.max_hp *= HELPER_HP
		u.hp *= HELPER_HP
	u.shoot_cd = randf_range(0.5, 1.8)
	u.spawn_t = 0.6
	# spawn position
	if at != Vector2.INF:
		u.position = at
		if not land:
			u.position.y = clampf(u.position.y, _bank_top() + u.radius, _bank_bot() - u.radius)
	elif land:
		var side := randi() % 3
		match side:
			0: u.position = Vector2(WW + 40, randf_range(80, WH - 80))
			1: u.position = Vector2(randf_range(500, WW - 60), -40)
			_: u.position = Vector2(randf_range(500, WW - 60), WH + 40)
	elif line_rule:
		u.position = Vector2(randf_range(180.0, W - 140.0), _bank_top() + 30.0)  # from the north bank
	else:
		u.position = Vector2(WW + 90, randf_range(_bank_top() + 80, _bank_bot() - 80))
	if kind == "boss" and not boss_only:   # boss duels keep their old length: best times are recorded there
		u.position = _march_in(u.position, CL.MARCH_VIEW + 70.0)   # a rule or the boss module may still move him (on_spawn)
	u.heading = PI * 0.5 if line_rule else (u.position.direction_to(player.position).angle() if land else PI)
	u.set_meta("group", group_id)
	layer_units.add_child(u)
	enemies.append(u)
	if squads:
		squads.on_spawn(u)
	_hook("on_spawn", [u])
	if u.foe != "" and not bot and Fx.main != null and Save.mark_seen("tip_foe_" + u.foe):
		Fx.main.toast(Loc.t("foe_tip_" + u.foe), UI.GREEN)


func _enemy_tex(kind: String) -> Texture2D:
	if land:
		var t: Texture2D = Fx.tex("spr_land_" + kind)
		if t:
			return t
	return Fx.tex("spr_enemy_big") if kind == "heavy" else Fx.tex("spr_enemy_small")


func _goal_for(e: Unit) -> Node2D:
	# light soldiers are after the hero unless the place is nearer; the others prefer the place
	if target and target.hp > 0.0 and (e.position.distance_to(target.position) < e.position.distance_to(player.position) * (0.9 if e.kind == "light" else 1.4) or e.kind == "heavy"):
		return target
	if army:
		var dp := e.position.distance_to(player.position)
		var a = army.nearest_ally(e.position, minf(dp * 0.8, 320.0))
		if a:
			return a
	if coop:
		return coop.pick_goal(e)  # the nearer standing hero
	return player


var _pounce_t := 0.0          # until the next light soldier may start a pounce
var _camp_t := 0.0            # how long the hero has stood in one place
var _flow_frame := -1         # frame of the last new flow field ...
var _flow_key := 0            # ... and its key in terrain.flows


## terrain.path_dir, but at most one new flow field (a search over the whole map) a frame: whoever needs a second one
## walks by the nearest field there is and gets its own a frame later.
func _path_dir(from: Vector2, to: Vector2, key: int) -> Vector2:
	var flows: Dictionary = terrain.flows
	var frame := Engine.get_process_frames()
	if _flow_frame != frame:
		var had := flows.size()
		var dir: Vector2 = terrain.path_dir(from, to, key)
		if flows.size() != had or had > 5:   # it made a new one (a full store drops an old one for it)
			var newest: int = flows.keys()[-1]
			if newest != _flow_key:
				_flow_key = newest
				_flow_frame = frame
		return dir
	if terrain._los_cached(key, from, to):
		return (to - from).normalized()
	var now := Time.get_ticks_msec()
	var gc: Vector2i = terrain._nav_cell(to)
	var near := Vector2.INF
	for k in flows:   # the same test as in path_dir
		var fl: Dictionary = flows[k]
		var g: Vector2 = fl["g"]
		var d := g.distance_to(to)
		if d < 110.0 and (now - int(fl["t"]) < 1500 or fl["c"] == gc):
			return terrain.path_dir(from, to, key)
		if near == Vector2.INF or d < near.distance_to(to):
			near = g
	return terrain.path_dir(from, near)


func _update_enemies(delta: float) -> void:
	var wind_archers := 0  # attack tokens: only a few wind up at once
	var wind_heavies := 0
	var chargers := 0
	_pounce_t = maxf(0.0, _pounce_t - delta)
	var pouncers := 0   # and chargers: they share the tokens
	var rush := diff != "easy" and not tide_mode and not line_rule
	_camp_t = _camp_t + delta if player.vel.length_squared() < 1600.0 else 0.0
	var camping := _camp_t > CL.CAMP_TIME and diff != "easy"
	var pounces := CL.pounce_tokens(diff, cycle == 0 and _first_battle(), camping)
	for u: Unit in enemies:
		if u.kind == "light" and u.foe == "":
			pouncers += 1 if u.wind_t > 0.0 or u.lunge_t > 0.0 else 0
		elif u.foe == "charger":
			chargers += 1 if u.wind_t > 0.0 or u.lunge_t > 0.0 else 0
			pouncers += 1 if u.wind_t > 0.0 or u.lunge_t > 0.0 else 0
		elif u.wind_t > 0.0 and not u.has_meta("hazard"):  # a hazard boss is not an archer or a heavy
			if u.wind_kind == "heavy":
				wind_heavies += 1
			else:
				wind_archers += 1
	var rule_steers: bool = rule != null and rule.has_method("enemy_desired")
	var rule_slows: bool = rule != null and rule.has_method("enemy_speed_mul")
	var big := WW > W or WH > H
	var few: bool = enemies.size() <= CL.FEW_LEFT and terrain != null and not tide_mode and not line_rule and wave_queue.is_empty()
	var haste := float(dm["speed"])
	if not few and not _quiet.is_empty():
		_quiet.clear()
	for each in enemies.duplicate():
		if not is_instance_valid(each):
			continue
		var e: Unit = each   # typed: this is the longest loop of the game
		e.spawn_t = maxf(0.0, e.spawn_t - delta)
		e.hurt_cd = maxf(0.0, e.hurt_cd - delta)
		e.immune_t = maxf(0.0, e.immune_t - delta)
		if e.knock != Vector2.ZERO:
			e.knock = e.knock.move_toward(Vector2.ZERO, 900.0 * delta)
		var here := e.position   # every read of `position` is a call into the engine; he does not move before pos_before
		var hero_at := player.position
		if fog:
			var d: float = here.distance_to(hero_at)
			e.fog_alpha = clampf(1.15 - (d - 260.0) / 160.0, 0.05, 1.0)
		var goal := _goal_for(e)
		goal_for_id = e.get_instance_id()   # squads.steer asks for the same goal a moment later: hand it over instead of searching again
		goal_for_pos = goal.position
		var routing: bool = squads != null and squads.is_routing(e)
		var unseen: bool = terrain != null and big and goal == player and here.distance_to(hero_at) > CL.HIDDEN_SEE and terrain.is_hidden(hero_at)
		var to: Vector2 = goal.position - here
		var dist := to.length()
		var dir := to / maxf(dist, 0.001)
		if big and dist > 90.0 and terrain:
			dir = _path_dir(here, goal.position, goal_for_id)  # go round walls through their gates
		var desired := Vector2.ZERO
		var owned: bool = e.is_boss and _boss_owns(e) and bossctl.has_method("think")
		var held: bool = e.stagger_t > 0.0
		if held:
			e.stagger_t -= delta
		if e.slam_cd > 0.0:
			e.slam_cd -= delta
		if e.wind_t > 0.0 and (held or routing or e.retreating or e.stuck_t > 0.0):
			e.wind_t = 0.0  # interrupted
		if e.lunge_t > 0.0 and (held or routing or e.retreating or e.stuck_t > 0.0):
			e.lunge_t = 0.0
		if e.guard_t > 0.0:
			e.guard_t -= delta
		if e.stuck_t > 0.0:
			e.stuck_t -= delta
			if e.stuck_t <= 0.0:
				e.immune_t = 5.0
			desired = Vector2.ZERO
			e.vel = Vector2.ZERO
		elif owned:
			desired = bossctl.think(e, delta, goal)  # the boss module steers alone: no squads or rule steering
		elif held:
			e.vel = Vector2.ZERO
		elif e.charge_t > 0.0:
			e.charge_t -= delta
			if e.charge_t > 0.0 and e.charge_t < 0.7:
				desired = e.charge_dir * 560.0
		else:
			var spd: float = e.speed * haste
			match e.foe if e.foe != "" else e.kind:
				"shield":
					desired = dir * spd  # walks straight at its goal behind the shield
				"charger":
					desired = dir * spd
					if e.lunge_t > 0.0:
						e.lunge_t -= delta
						if e.lunge_t <= 0.0:
							e.lunge_t = 0.0
							e.recover_t = CL.CHARGE_RECOVER
					elif e.recover_t > 0.0:
						e.recover_t -= delta
					elif e.wind_t > 0.0:
						e.wind_t -= delta
						if e.wind_t > CL.AIM_LOCK:
							e.aim_at = goal.position
						elif e.wind_t <= 0.0:
							e.wind_t = 0.0
							e.charge_dir = (e.aim_at - e.position).normalized()
							e.lunge_t = CL.CHARGE_TIME
							if bot:
								print("BOT lunge")
					elif dist < CL.CHARGE_REACH and e.slam_cd <= 0.0 and e.spawn_t <= 0.0 and not routing and not e.retreating and not unseen and CL.can_wind(chargers, diff):
						chargers += 1
						e.slam_cd = CL.CHARGE_WIND + CL.CHARGE_TIME + CL.CHARGE_RECOVER + CL.CHARGE_COOLDOWN
						_start_wind(e, "charge", CL.CHARGE_WIND, goal.position)
				"light":
					e.ai_t += delta
					if dist < CL.RUSH_FROM and rush:
						spd *= CL.RUSH
					desired = (dir + dir.orthogonal() * sin(e.ai_t * 3.0) * 0.45).normalized() * spd
					if e.lunge_t > 0.0:
						e.lunge_t -= delta
						if e.lunge_t <= 0.0:
							e.lunge_t = 0.0
							e.recover_t = CL.POUNCE_RECOVER
					elif e.recover_t > 0.0:
						e.recover_t -= delta
					elif e.wind_t > 0.0:
						e.wind_t -= delta
						if e.wind_t > CL.AIM_LOCK:
							e.aim_at = _prey(e).position
						elif e.wind_t <= 0.0:
							e.wind_t = 0.0
							e.charge_dir = (e.aim_at - e.position).normalized()
							e.lunge_t = CL.POUNCE_TIME
							Sfx.play("dash", 0.5, 1.25)
					elif pouncers < pounces and (_pounce_t <= 0.0 or camping) and e.slam_cd <= 0.0 and e.spawn_t <= 0.0 and not routing and not e.retreating and not line_rule and not unseen:
						var prey := _prey(e)   # the hero, even for one on his way to an ally or the defended place
						if e.position.distance_squared_to(prey.position) < CL.POUNCE_REACH * CL.POUNCE_REACH and prey.get("hp") > 0.0 \
								and (terrain == null or terrain.los(e.position, prey.position)):
							pouncers += 1
							_pounce_t = float(CL.POUNCE_GAP.get(diff, 1.2))
							var warn := CL.pounce_wind(diff)
							e.slam_cd = warn + CL.POUNCE_TIME + CL.POUNCE_RECOVER + (CL.POUNCE_COOLDOWN if not camping else CL.CAMP_COOLDOWN)
							e.lunge_v = CL.POUNCE_SPEED
							e.lunge_len = CL.POUNCE_SPEED * CL.POUNCE_TIME
							_start_wind(e, "charge", warn, prey.position)
				"archer":
					if dist > 340.0:
						desired = dir * spd
					elif dist < 240.0:
						desired = -dir * spd * 0.7
					else:
						desired = dir.orthogonal() * spd * 0.6
					if e.wind_t > 0.0:  # wind-up: slow, a thin aim line that stops following at the end
						e.wind_t -= delta
						desired *= CL.ARCHER_WIND_SPEED
						if e.wind_t > CL.AIM_LOCK:
							e.aim_at = goal.position
						elif e.wind_t <= 0.0:
							e.wind_t = 0.0
							e.shoot_cd = e.shoot_rate
							_enemy_shot(e, e.aim_at, 1, 0.0, 9.0)
					else:
						e.shoot_cd -= delta
						if e.shoot_cd <= 0.0 and e.spawn_t <= 0.0 and not routing and not unseen and CL.can_wind(wind_archers, diff):
							wind_archers += 1
							_start_wind(e, "archer", CL.ARCHER_WIND, goal.position)
				"heavy":
					desired = dir * spd
					if e.recover_t > 0.0:
						e.recover_t -= delta
					elif e.wind_t > 0.0:
						e.wind_t -= delta
						if e.wind_t <= 0.0:
							e.wind_t = 0.0
							_slam(e)
					elif dist < e.radius + CL.HEAVY_REACH and e.slam_cd <= 0.0 and e.spawn_t <= 0.0 and not routing and not e.retreating and CL.can_wind(wind_heavies, diff):
						wind_heavies += 1
						_start_wind(e, "heavy", CL.HEAVY_WIND, goal.position)
				"boss":
					desired = dir * spd * (1.25 if e.hp < e.max_hp * 0.33 else 1.0)
					_boss_ai(e, delta, goal)
					if e.wind_t > 0.0:
						desired = Vector2.ZERO  # hazard boss: planted while the warning shows
						e.vel = Vector2.ZERO
			if line_rule and (e.kind == "light" or e.kind == "heavy"):
				# they are not after the player: they want to get across the river line
				desired = Vector2(sin(e.ai_t * 2.2 + e.position.x * 0.01) * 0.3, 1.0).normalized() * spd * 0.55
			if unseen and not e.is_boss:
				desired *= 0.35  # lost sight of the hero in the forest / reeds: they hesitate
			if squads and (routing or e.foe != "charger"):  # a charger breaks ranks to reach lunge range
				desired = squads.steer(e, desired, delta)
			if rule_steers:
				desired = rule.enemy_desired(e, desired, delta)
			if e.lunge_t > 0.0:
				desired = e.charge_dir * e.lunge_v  # past squads and rules: the warned line is kept
			elif (e.kind == "heavy" or (e.kind == "light" and e.foe != "shield")) and (e.wind_t > 0.0 or e.recover_t > 0.0):
				desired = Vector2.ZERO  # planted while winding up and recovering
				e.vel = Vector2.ZERO
		if tide_mode and not land and phase == "ebb" and e.draft > 0.0 and tide < e.draft + 0.06 and e.stuck_t <= 0.0 \
				and not (e.is_boss and not bool(_boss_q("allow_retreat", true, [e]))):
			if not e.retreating:
				e.retreating = true
				if e.is_boss:
					_float_text(e.position, Loc.t("retreat"), UI.INDIGO)
		if e.kind == "heavy" and phase in ["rise", "high"] and _tide_wave() and e.position.x > player.position.x + CL.FLOOD_FROM:
			desired *= CL.FLOOD   # the rising water carries the big ships in
		if e.retreating and e.stuck_t <= 0.0 and e.charge_t <= 0.0:
			var snag := _stake_ahead(e) if _tide_wave() and e.immune_t <= 0.0 else null
			desired = (e.position.direction_to(snag.position) if snag != null else Vector2.RIGHT) * e.speed * (CL.EBB_PULL if snag != null else 1.15)
		if (owned and e.stuck_t <= 0.0) or e.lunge_t > 0.0:
			e.vel = desired
		elif e.charge_t <= 0.0 or e.charge_t >= 0.7:
			e.vel = e.vel.lerp(desired, clampf(delta * 3.0, 0.0, 1.0)) if e.stuck_t <= 0.0 else Vector2.ZERO
		else:
			e.vel = desired
		var leaping: bool = e.is_boss and not owned and _boss_leap(e, delta, dist, desired)
		if leaping:  # no progress for a while: break straight through whatever is in the way
			e.vel = to / maxf(dist, 0.001) * e.speed * 1.6 * haste
		elif few and not routing and _comes_out(e, delta):
			leaping = true
			e.vel = e.position.direction_to(player.position) * e.speed * 1.3 * haste
		var walking: bool = terrain != null and (owned or not e.is_boss) and not routing and not e.retreating and e.stuck_t <= 0.0 and e.lunge_t <= 0.0 \
				and desired.length_squared() > 400.0 and desired.dot(dir) > 0.0
		var wading := _wade(e, delta, dist, walking)
		if wading:
			e.vel = to / maxf(dist, 0.001) * e.speed * haste
		var smul: float = terrain.speed_mul(e.position) if terrain else 1.0
		if rule_slows:
			smul *= float(rule.enemy_speed_mul(e))
		if e.lunge_t > 0.0:
			smul = 1.0  # the lunge covers exactly the warned line, whatever the ground
		if slow_t > 0.0:
			smul *= 0.6 if e.is_boss else 0.45
		var pos_before: Vector2 = e.position
		var now_at := pos_before   # written once, below: every write goes through the whole engine
		if e.lunge_t > 0.0 or (e.wind_t > 0.0 and e.kind == "light"):   # planted or in the leap: a plain arrow does not push him off the line
			now_at += e.vel * smul * delta
		else:
			now_at += (e.vel * smul + e.knock) * delta
		if terrain and not routing and not leaping and not wading:
			now_at = terrain.push_out(now_at, e.radius * 0.8)
		if not routing and not owned and not leaping and not wading and e.stuck_t <= 0.0 and not e.retreating and dist > 120.0 and desired.length() > 20.0 and e.charge_t <= 0.0 and e.lunge_t <= 0.0:
			# stuck detector: a soldier pushing straight into a rock slides nowhere. After ~1.5 s without
			# progress it sidesteps (alternating side) for a moment, which gets it round the obstacle.
			if e.nudge_t > 0.0:
				e.nudge_t -= delta
				now_at += desired.normalized().orthogonal() * e.nudge_s * e.speed * 0.9 * delta
				if terrain:
					now_at = terrain.push_out(now_at, e.radius * 0.8)
			else:
				e.idle_t = e.idle_t + delta if now_at.distance_to(pos_before) < 15.0 * delta else 0.0
				if e.idle_t > 1.5:
					e.idle_t = 0.0
					e.nudge_t = 1.2
					e.nudge_s = -e.nudge_s
		if e.foe == "shield" and not routing and not e.retreating:
			if not held and e.stuck_t <= 0.0:  # faces its goal, turning slowly enough to be flanked
				e.heading = rotate_toward(e.heading, to.angle(), CL.SHIELD_TURN * delta)
		elif e.vel.length() > 10.0:
			e.heading = lerp_angle(e.heading, e.vel.angle(), clampf(delta * 5.0, 0.0, 1.0))
		if now_at != pos_before:
			e.position = now_at
		_clamp_to_water(e)
		now_at = e.position
		var past := maxf(maxf(-now_at.x, now_at.x - WW), maxf(-now_at.y, now_at.y - WH))
		if past > 0.0 or e.modulate.a < 1.0:   # the ground goes on past the edge on wide screens: come and go by fading
			e.modulate.a = clampf(1.0 - (past - 4.0) / 44.0, 0.0, 1.0)
		if e.retreating and now_at.x > WW + 70.0:
			_escape(e)
			continue
		if routing and (now_at.x < 0.0 or now_at.y < 0.0 or now_at.x > WW or now_at.y > WH or (not land and now_at.x > WW - 40.0)):
			_rout(e)
			continue
		if line_rule and not e.is_boss and not routing and now_at.y > LINE_Y:
			_breach(e)
			continue
		if routing:
			continue
		# contact with player
		if player.position.distance_to(now_at) < player.radius + e.radius * 0.8 and e.spawn_t <= 0.0:
			_hurt_player(e.contact_dmg * _lunge_hit(e) * float(dm["damage"]) * (HELPER_DMG if helper else 1.0), e)
			if e.charge_t > 0.0:
				e.charge_t = 0.0
		if coop:
			coop.contact(e)  # the second hero
		if target and target.hp > 0.0 and target.position.distance_to(e.position) < target.radius + e.radius * 0.8 and e.spawn_t <= 0.0 \
				and not (e.is_boss and _boss_owns(e) and bool(_boss_q("spares_target", false))):
			if e.hurt_cd <= 0.0:
				e.hurt_cd = 0.8
				var td: float = e.contact_dmg * 0.7 * float(dm["damage"]) * (HELPER_DMG if helper else 1.0)
				target.hp -= td
				target.flash = 1.0
				_float_text(target.position, "-%d" % int(td), UI.RED)
	_separate()


## Nobody stands in another: all pairs in their order, squared distance first, sqrt only on overlap. Only pairs that can
## touch are looked at: those whose x is close, sorted by x; if somebody is pushed farther than the margin allows for, the
## rest goes the long way. So the result is exactly that of the plain double loop (tests/battle_perf_tests.gd).
func _separate() -> void:
	var en := enemies.size()
	_sep_p.resize(en)
	_sep_r.resize(en)
	_sep_x.resize(en)
	var wide := 0.0
	for i in en:
		var u: Unit = enemies[i]
		var p := u.position
		_sep_p[i] = p
		_sep_r[i] = u.radius
		wide = maxf(wide, u.radius)
		_sep_x[i] = (int(clampf(p.x, -50000.0, 50000.0) + 50000.0) << 12) | i
	_sep_x.sort()
	var reach := ceili(wide * 1.6) + 2 * SEP_SLACK + 2
	_sep_pairs.clear()
	for a in en:
		var xa := _sep_x[a]
		var most := (((xa >> 12) + reach) << 12) | 4095
		var ia := xa & 4095
		var b := a + 1
		while b < en and _sep_x[b] <= most:
			var ib := _sep_x[b] & 4095
			_sep_pairs.append((ia << 12) | ib if ia < ib else (ib << 12) | ia)
			b += 1
	_sep_pairs.sort()
	_sep_m.resize(en)
	_sep_m.fill(0.0)
	for pair in _sep_pairs:
		var i := pair >> 12
		var j := pair & 4095
		var minimum := (_sep_r[i] + _sep_r[j]) * 0.8
		var dv := _sep_p[i] - _sep_p[j]
		if dv.length_squared() >= minimum * minimum:
			continue
		var far := _push_apart(i, j)
		_sep_m[i] += far
		_sep_m[j] += far
		if _sep_m[i] > SEP_SLACK or _sep_m[j] > SEP_SLACK:
			for y in range(j + 1, en):
				_push_apart(i, y)
			for x in range(i + 1, en):
				for y in range(x + 1, en):
					_push_apart(x, y)
			return


## Returns how far each was moved.
func _push_apart(i: int, j: int) -> float:
	var minimum := (_sep_r[i] + _sep_r[j]) * 0.8
	var dv := _sep_p[i] - _sep_p[j]
	var d2 := dv.length_squared()
	if d2 >= minimum * minimum:
		return 0.0
	var d := sqrt(d2)
	if d <= 0.01:
		return 0.0
	var a: Unit = enemies[i]
	var b: Unit = enemies[j]
	var push := dv / d * (minimum - d) * 0.5
	if a.stuck_t <= 0.0:
		_sep_p[i] += push
		a.position = _sep_p[i]
	if b.stuck_t <= 0.0:
		_sep_p[j] -= push
		b.position = _sep_p[j]
	return (minimum - d) * 0.5 + 0.01


const SEP_SLACK := 24         # pixels somebody may be pushed in one go before the short list of pairs is given up
var _sep_x := PackedInt64Array()
var _sep_pairs := PackedInt64Array()
var _sep_m := PackedFloat32Array()
var _sep_p := PackedVector2Array()   # places and sizes for the separation above (pairs: too many to ask every unit)
var _sep_r := PackedFloat64Array()


## Whom a light soldier pounces at: the hero, or the nearer of two.
func _prey(_e: Unit) -> Node2D:
	return coop.pick_goal(_e) if coop else player


func _lunge_hit(e: Unit) -> float:
	if e.lunge_t <= 0.0:
		return 1.0
	if e.foe == "charger":
		return CL.CHARGE_HIT
	return (CL.POUNCE_HIT if land else CL.POUNCE_HIT_WATER) / light_dmg_mul   # few may pounce at once: a full blow


## True while a boss that could not get closer to its goal is leaping over the walls. Keeps every run finishable.
func _boss_leap(e: Unit, delta: float, dist: float, desired: Vector2) -> bool:
	if e.retreating or not _may_charge(e):  # a leap goes at the hero: not for a boss leaving, or one that holds its post
		e.set_meta("leap_t", 0.0)
		e.set_meta("stall_t", 0.0)
		e.set_meta("near_d", INF)
		return false
	var leap: float = e.get_meta("leap_t", 0.0)
	if leap > 0.0:
		e.set_meta("leap_t", leap - delta)
		return dist > 90.0
	var best: float = e.get_meta("near_d", INF)
	if e.wind_t > 0.0:  # planted for a warning: the stall clock pauses, it does not start over
		return false
	if dist <= 150.0 or dist < best - 40.0 or desired.length() < 20.0:
		e.set_meta("near_d", dist)
		e.set_meta("stall_t", 0.0)
		return false
	var stall: float = float(e.get_meta("stall_t", 0.0)) + delta
	if stall >= BOSS_STALL:
		stall = 0.0
		e.set_meta("near_d", INF)
		e.set_meta("leap_t", BOSS_LEAP)
	e.set_meta("stall_t", stall)
	return false


## False while the episode rule holds the boss in place (vay_lan before the sally).
func _may_charge(e: Unit) -> bool:
	return rule == null or not rule.has_method("allows_charge") or bool(rule.allows_charge(e))


## Hazard bosses (boss_art.is_hazard) have no arrows: a warned area attack up close, a warned lunge from afar.
func _hazard_ai(e: Unit, delta: float, goal: Node2D) -> void:
	if e.wind_t > 0.0:
		e.wind_t -= delta
		if e.wind_kind == "archer" and e.wind_t > CL.AIM_LOCK:
			e.aim_at = goal.position
		if e.wind_t <= 0.0:
			e.wind_t = 0.0
			e.shoot_cd = 2.6 if e.hp > e.max_hp * 0.5 else 2.0
			if e.wind_kind == "hazard":
				_slam(e, Unit.HAZARD_R, e.contact_dmg * float(dm["damage"]) * (HELPER_DMG if helper else 1.0))
			else:
				e.charge_dir = (e.aim_at - e.position).normalized()
				e.charge_t = 0.69  # below 0.7 the charge moves at once
		return
	e.shoot_cd -= delta
	if e.shoot_cd <= 0.0 and e.charge_t <= 0.0 and e.spawn_t <= 0.0:
		if e.position.distance_to(goal.position) < Unit.HAZARD_R:
			_start_wind(e, "hazard", HAZARD_WIND, goal.position)
		elif _may_charge(e):  # never warn of a lunge the episode rule would cancel
			_start_wind(e, "archer", LUNGE_WIND, goal.position)


func _boss_ai(e: Unit, delta: float, goal: Node2D) -> void:
	if e.is_stuck():
		return
	var hazard: bool = e.has_meta("hazard")
	if hazard:
		_hazard_ai(e, delta, goal)
	else:
		e.shoot_cd -= delta
	e.ai_t += delta
	if not hazard and e.shoot_cd <= 0.0 and e.charge_t <= 0.0:
		var n := 5 if e.hp > e.max_hp * 0.5 else 7
		e.shoot_cd = 2.6 if e.hp > e.max_hp * 0.5 else 2.0
		for i in n:
			var off := (i - (n - 1) * 0.5) * deg_to_rad(12.0)
			_enemy_shot(e, goal.position, 1, off, 10.0, 300.0)
		Sfx.play("shoot", 0.6, 0.7)
	if e.hp < e.max_hp * 0.66 and e.phase == 0:
		e.phase = 1
		_bark("boss2")
		_float_text(e.position, Loc.t("boss_rage"), UI.RED)
	if not hazard and e.hp < e.max_hp * 0.5 and e.ai_t > 7.0 and e.charge_t <= 0.0:
		e.ai_t = 0.0
		e.charge_dir = (goal.position - e.position).normalized()
		e.charge_t = 1.5
		_float_text(e.position, "!", UI.RED)
	if e.phase >= 1 and fmod(e.ai_t, 9.0) < delta and enemies.size() < 9:
		_spawn("light")


func _start_wind(e: Unit, kind: String, seconds: float, at: Vector2) -> void:
	e.wind_kind = kind
	e.wind_max = seconds
	e.wind_t = seconds
	e.aim_at = at
	Sfx.play("windup")


## A heavy's ground slam: everything of ours inside the warned circle.
func _slam(e: Unit, r := CL.SLAM_R, dmg := -1.0) -> void:
	e.recover_t = CL.SLAM_RECOVER
	e.slam_cd = CL.SLAM_COOLDOWN
	var at := e.position
	if dmg < 0.0:
		dmg = CL.slam_damage(e.contact_dmg, float(KINDS["heavy"]["contact"])) * float(dm["damage"]) * (HELPER_DMG if helper else 1.0)
	_particle(at, Color(0.7, 0.55, 0.35, 0.95), 14)
	Fx.shake(5.0)
	Sfx.play("boom", 0.6, 0.8)
	if player.position.distance_to(at) <= r + player.radius * 0.5:
		_hurt_player(dmg, e)
	if coop and coop.unit != null and coop.unit.position.distance_to(at) <= r + coop.unit.radius * 0.5:
		coop.hurt(dmg)
	if army:
		for a in army.allies.duplicate():
			if is_instance_valid(a) and a.hp > 0.0 and a.position.distance_to(at) <= r + a.radius * 0.5:
				army.damage_ally(a, dmg)
	if target and target.hp > 0.0 and target.position.distance_to(at) <= r + target.radius * 0.5:
		target.hp -= dmg
		target.flash = 1.0
		_float_text(target.position, "-%d" % int(dmg), UI.RED)


func _enemy_shot(e: Unit, at: Vector2, _n: int, off: float, dmg: float, spd: float = 330.0) -> void:
	var p := Proj.new()
	p.team = 1
	p.position = e.position
	p.vel = (at - e.position).normalized().rotated(off) * spd
	p.dmg = dmg * float(dm["damage"]) * (HELPER_DMG if helper else 1.0)
	p.life = 2.4
	p.radius = 9.0
	p.color = Color("5a1d1d")
	layer_proj.add_child(p)
	projs.append(p)


func _hurt_player(dmg: float, _src: Node2D = null) -> void:
	if coop and player.hp <= 0.0:
		return  # downed in a two-player battle: waiting for a revive
	if dash_t > 0.0:  # a dash blocks every hit; only one early in the dash is a perfect dodge
		if CL.is_perfect(dash_t) and not dodged:
			_perfect_dodge()
		return
	if player.hurt_cd > 0.0 or player.immune_t > 0.0:
		return
	Haptics.bad()
	if rule and rule.has_method("hurt_mul"):
		dmg *= float(rule.hurt_mul(dmg, _src))
		if dmg <= 0.0:
			return
	combo = 0
	player.hp -= dmg
	player.hurt_cd = 0.7
	player.flash = 1.0
	hudfx.hurt()
	Fx.shake(7.0)
	Fx.hitstop(0.05)
	Sfx.play("hurt")
	_float_text(player.position, "-%d" % int(dmg), Pal.pick("bad", UI.RED))
	_particle(player.position, Pal.pick("bad", UI.RED_LIGHT), 6)


func _perfect_dodge() -> void:
	dodged = true
	if bot:
		print("BOT perfect_dodge")
	dash_cd_t = minf(dash_cd_t, 0.35)  # reward: dash comes back sooner
	run_merit += 1
	_float_text(player.position + Vector2(-30, -40), Loc.t("perfect_dodge"), UI.GOLD)
	perfect_dodges += 1
	counter_t = CL.COUNTER_TIME
	_float_text(player.position + Vector2(-30, -68), Loc.t("cmb_counter"), UI.GOLD)
	_gain_meter(float(CL.GAIN["dodge"]))
	_hook("on_perfect_dodge")
	hitfx.ring(player.position, 40.0, 78.0)
	Haptics.good()
	Sfx.play("perfect_dodge")
	Fx.slowmo(0.35, 0.22)


# ---------------------------------------------------------------- projectiles & damage
func _update_projs(delta: float) -> void:
	for p in projs.duplicate():
		if not is_instance_valid(p):
			projs.erase(p)
			continue
		if terrain and p.life > 0.0 and terrain.blocks(p.position):
			_particle(p.position, Color(0.6, 0.45, 0.3, 0.9), 3)
			p.life = 0.0
		if p.life <= 0.0 or p.position.x < -80.0 or p.position.x > WW + 160.0 or p.position.y < -80.0 or p.position.y > WH + 80.0:
			projs.erase(p)
			p.queue_free()
			continue
		var from: Vector2 = p.position if p.prev == Vector2.INF else p.prev
		if p.team == 0:
			var at: Vector2 = p.position
			var thick: float = p.radius
			for e: Unit in enemies:   # _swept_dist, written out
				var ep := e.position
				if Geometry2D.get_closest_point_to_segment(ep, from, at).distance_to(ep) < e.radius + thick and not p.hit_ids.has(e.get_instance_id()):
					p.hit_ids.append(e.get_instance_id())
					var ally := bool(p.get_meta("ally", false))
					var info: Dictionary = p.get_meta("info") if p.has_meta("info") else {"src": "ally" if ally else "arrow", "finisher": false, "dash_strike": false}
					if not e.is_boss:
						var push := 150.0
						if bool(info.get("finisher", false)) and float(CL.FINISH[weapon]["knock"]) > 0.0:
							push = float(CL.FINISH[weapon]["knock"])
						if not ally:
							push *= float(_boon("knock_mul", 1.0))
						e.knock += p.vel.normalized() * push * (0.4 if e.kind == "heavy" else 1.0)
					_damage_enemy(e, p.dmg, ally, bool(p.get_meta("amb", false)), info, -p.vel)
					p.set_meta("amb", false)
					if p.pierce <= 0:
						p.life = 0.0
						break
					p.pierce -= 1
		else:
			# in co-op a downed hero 1 does not soak up shots meant for hero 2, who is reviving him
			if not (coop and player.hp <= 0.0) and _swept_dist(from, p.position, player.position) < player.radius + p.radius:
				var cv: float = terrain.cover(player.position) if terrain else 0.0
				_hurt_player(p.dmg * (1.0 - cv))
				p.life = 0.0
			elif coop and coop.hit_by_shot(p):
				p.life = 0.0
			elif army and army.hit_by_enemy_shot(p.position, p.radius, p.dmg):
				p.life = 0.0
			elif target and target.hp > 0.0 and _swept_dist(from, p.position, target.position) < target.radius:
				target.hp -= p.dmg * 0.5
				target.flash = 1.0
				p.life = 0.0


## Distance from `at` to the path a shot flew this step.
func _swept_dist(from: Vector2, to: Vector2, at: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at)


func _can_ambush() -> bool:
	# hero hidden in forest/reeds on a big battlefield; one ambush every 3 s
	if terrain == null or ambush_cd > 0.0 or not (WW > W or WH > H):
		return false
	if not terrain.is_hidden(player.position):
		return false
	ambush_cd = 3.0
	return true


## army.gd counts these arguments (4 or more = ambush support): add new ones only at the end, with a default.
## info: {src: "arrow"|"melee"|"special"|"ally"|"stake"|"boon", finisher, dash_strike, meter (hero attack: fills the meter)}
## from_dir: from the enemy towards the attacker (a shot: back along its path); ZERO = towards the hero.
func _damage_enemy(e: Unit, dmg: float, from_ally := false, amb := false, info: Dictionary = {}, from_dir := Vector2.ZERO) -> void:
	if not is_instance_valid(e) or e.hp <= 0.0:
		return
	if info.is_empty():
		info = {"src": "ally" if from_ally else "melee", "finisher": false, "dash_strike": false}
	var src := str(info.get("src", ""))
	var finisher := bool(info.get("finisher", false))
	var proc := src == "boon"  # card damage: no combo, no meter
	var d := dmg * (1.5 if e.is_stuck() else 1.0) * (1.35 if buff_t > 0.0 else 1.0) * float(dm["ally"] if from_ally else dm["hero"])
	if amb:
		# struck from cover: the enemy did not see it coming
		d *= 2.0
		_float_text(e.position + Vector2(-40, -e.radius - 30), Loc.t("ambush"), UI.GOLD)
		Fx.hitstop(0.06)
	if not e.is_stuck() and e.armor > 0.0:
		d *= (1.0 - e.armor)
		_first_event("first_armor")
	if src == "arrow" and e.kind == "heavy" and not stakes.is_empty() and _tide_wave():
		d *= CL.FLOAT_MUL   # afloat with all its men: the stakes are the quick way
	if e.is_open():
		d *= CL.RECOVER_MUL
	elif e.foe == "shield" and e.guard_t <= 0.0 and not from_ally and not e.is_stuck():
		if from_dir == Vector2.ZERO:
			from_dir = player.position - e.position
		if CL.breaks_guard(src, finisher, bool(info.get("dash_strike", false)), CL.from_behind(e.heading, from_dir)):
			e.guard_t = CL.GUARD_BREAK
			_float_text(e.position + Vector2(-50, -e.radius - 30), Loc.t("foe_guard_break"), UI.GOLD)
			Sfx.play("crack", 0.6, 1.3)
			if bot:
				print("BOT guard_break")
		elif src == "arrow" and CL.in_front(e.heading, from_dir):
			d *= CL.SHIELD_MUL
	if boons != null:
		d *= float(_boon("damage_mul", 1.0, [e, info]))
	d = _clamp_boss_damage(e, d)
	e.hp -= d
	e.flash = 1.0
	e.squash_t = CL.SQUASH_TIME
	if not e.is_boss and (e.kind == "light" or e.kind == "archer") and (finisher or src == "melee" or src == "special") \
			and not (e.foe == "charger" and src == "arrow"):  # braced: arrows do not stop its warning or lunge
		e.stagger_t = maxf(e.stagger_t, CL.STAGGER)
		e.wind_t = 0.0
	if not from_ally and not proc:
		_add_combo()
		Sfx.play("hit", 0.7)
		Fx.shake(4.0 if finisher else (2.0 if not e.is_boss else 1.5))
		if finisher:
			Haptics.hit()
	_mark_hit(e, d, info, from_dir, amb)
	if bool(info.get("meter", false)):
		_gain_meter(float(CL.GAIN["finisher" if finisher else "hit"]) + (float(CL.GAIN["kill"]) if e.hp <= 0.0 else 0.0))
	_hook("on_hit", [e, d, info])
	if e.hp <= 0.0:
		_kill(e, from_ally)


## What a blow looks like: a chisel cut along it on the side it came from, and one growing number per enemy. Cosmetic only.
func _mark_hit(e: Unit, d: float, info: Dictionary, from_dir: Vector2, amb: bool) -> void:
	var src := str(info.get("src", ""))
	var finisher := bool(info.get("finisher", false))
	var tone := UI.GOLD if finisher or e.is_stuck() else UI.PAPER_LIGHT
	if src == "boon" or src == "stake":   # fire and card effects have no direction
		hitfx.chips(e.position, Vector2.ZERO, tone, 3)
	else:
		var way := -(from_dir if from_dir != Vector2.ZERO else player.position - e.position).normalized()
		hitfx.cut(e.position - way * e.radius * 0.8, way, tone, 9 if finisher else 3)
		if finisher and e.hp > 0.0:   # never over a fallen man
			hitfx.star(e.position)
	if d > 0.0:
		var kind := HitFx.HIT
		if finisher or amb or bool(info.get("dash_strike", false)):
			kind = HitFx.FINISHER
		elif e.is_stuck() or bool(info.get("counter", false)) or e.is_open():
			kind = HitFx.WEAK
		hitfx.number(e.get_instance_id(), e.position + Vector2(0, -e.radius), d, kind)
	if e.is_boss:
		hudfx.boss_hit()


func _add_combo() -> void:
	combo += 1
	combo_t = 1.8
	best_combo = maxi(best_combo, combo)
	if combo % 10 == 0:
		run_merit += 2
		hitfx.star(player.position + Vector2(0, -90), 44.0)   # clear of the hero; the counter under him swells (_draw_combo)
		_combo_pop = 1.0
		Sfx.play("upgrade", 0.6, 1.3)
	_hook("on_combo", [combo])


func _kill(e: Unit, from_ally := false) -> void:
	if e.has_meta("dead"):
		return  # a hit hook may already have finished it off
	e.set_meta("dead", true)
	if not (e.is_boss and _boss_owns(e)) and not e.art_drawn:
		_add_corpse(e)
	kills += 1
	if e.kind == "heavy" and randf() < 0.35 * float(dm["drop"]):
		_drop_scroll(e.position)
	var m := int(round(float(e.merit) * float(mods["merit_mul"]) * (1.0 + 0.3 * heat)))
	run_merit += m
	if not from_ally or e.is_boss:
		Fx.hitstop(0.06 if not e.is_boss else 0.25)
		Fx.shake(5.0 if not e.is_boss else 16.0)
	if e.kind == "light" and land:
		Sfx.play("hit", 0.8, 0.6)
	else:
		Sfx.play("boom" if e.kind != "light" else "splash", 0.8)
	if not from_ally:
		Haptics.hit()
	if e.is_boss:   # no blot: many commanders are taken alive
		if Fx.flash_ok():
			_paper_f = 3
		for c: Color in [UI.RED, UI.GOLD, UI.JADE, UI.INDIGO, UI.PAPER_LIGHT]:
			hitfx.chips(e.position, Vector2.ZERO, c, 5)
	else:
		var big: bool = e.kind == "heavy"
		hitfx.blot(e.position, 30.0 if big else 22.0)
		hitfx.chips(e.position, e.knock, UI.PAPER_LIGHT if land else UI.WASH_INDIGO, 8 if big else 5)
	if e.kind != "light":   # the counter jumps for every kill; a number only for a big one
		_float_text(e.position, "+%d" % m, UI.GOLD)
	if helper and not e.is_boss and randf() < 0.2 and player.hp < player.max_hp:  # more healing drops
		player.hp = minf(player.max_hp, player.hp + 7.0)
		_float_text(player.position + Vector2(0, -26), "+7", UI.GREEN)
	if e.is_stuck():
		stuck_kills += 1
	if e.is_boss:
		boss_dead = true
		boss = null
		hud_boss.value = 0.0
		hudfx.boss_hide()
		_first_event("boss_down")
		_bark("win")
	if squads:
		squads.on_kill(e)
	_hook("on_kill", [e, from_ally])
	if drops != null and not from_ally:
		drops.on_kill(e)
	_remove_enemy(e, true)


## A tinted copy that tilts and fades where a unit fell. Cosmetic only: the unit itself leaves enemies[] at once.
func _add_corpse(e: Unit) -> void:
	var cap := CL.CORPSE_CAP
	if Save.get_v("low_fx", false):
		cap /= 2
	corpses.append({"p": e.position, "tex": e.tex, "h": e.tex_h, "r": e.radius, "rot": e.heading + PI * 0.5,
		"face": e.face, "c": e.tint.lerp(Color(0.55, 0.3, 0.25), 0.5), "age": 0.0})
	while corpses.size() > cap:
		corpses.pop_front()


func _escape(e: Unit) -> void:
	if e.is_boss:
		boss_frac_left = e.hp / maxf(e.max_hp, 1.0)
		boss_hp_saved = e.hp
		boss_spawned = false
		boss = null
		hudfx.boss_hide()
		Fx.main.toast(Loc.t("boss_escaped"), UI.INDIGO)
	else:
		_float_text(Vector2(WW - 120.0, e.position.y), Loc.t("escaped"), UI.INDIGO)
	_remove_enemy(e, false)


func _rout(e: Unit) -> void:
	# a fleeing soldier left the field: counts as beaten, half merit
	kills += 1
	run_merit += maxi(1, int(e.merit / 2))
	if bot:
		print("BOT routed ", e.kind)
	_remove_enemy(e, false)


func _breach(e: Unit) -> void:
	line_hp -= 3 if e.kind == "heavy" else 1
	combo = 0
	Fx.shake(9.0)
	Sfx.play("hurt")
	hudfx.hurt()
	_float_text(Vector2(e.position.x - 60.0, LINE_Y - 20.0), Loc.t("line_breach"), UI.RED)
	_particle(e.position, Color(0.7, 0.5, 0.2, 0.9), 10)
	_remove_enemy(e, false)
	_update_cycle_label()


func _remove_enemy(e: Unit, _killed: bool) -> void:
	enemies.erase(e)
	if is_instance_valid(e):
		if view3d != null:
			view3d.unit_left(e, _killed)
		e.queue_free()


var _quiet: Dictionary = {}   # the last few enemies: instance id -> [health, seconds without a scratch]


## The last few of a wave may end up behind a rock, busy with an ally, where no shot of the hero reaches them, and the
## wave would never end. After a while without a scratch such a man comes straight out into the hero's sight.
func _comes_out(e: Unit, delta: float) -> bool:
	if e.is_boss and e.hp >= e.max_hp:   # some commanders wait in their fort until the hero comes
		return false
	var id := e.get_instance_id()
	var q: Array = _quiet.get(id, [e.hp, 0.0])
	q = [e.hp, 0.0] if e.hp < float(q[0]) else [q[0], float(q[1]) + delta]
	_quiet[id] = q
	if float(q[1]) < CL.QUIET_TIME or e.is_stuck() or e.retreating or e.wind_t > 0.0 or e.lunge_t > 0.0 or e.charge_t > 0.0 \
			or (_boss_owns(e) and str(bossctl.get("state")) != "idle"):
		return false
	if not terrain.los(player.position, e.position):
		return true
	return float(q[1]) > CL.FAR_QUIET and not e.is_boss and e.position.distance_to(player.position) > CL.FAR_OFF and _goal_for(e) != target


## An ordinary soldier can be pinned between a rock and the bank (the path grid is coarser than a big man). After
## 5 s of walking without getting anywhere it wades straight at its goal for a moment, through what is in the way.
func _wade(e: Unit, delta: float, dist: float, walking: bool) -> bool:
	if e.wade_t > 0.0:
		e.wade_t -= delta
		return walking
	var near := dist < 250.0
	if e.is_boss:   # too wide for some gates: a commander held there stops to shoot now and then, or has an ally behind the wall
		if not walking:
			return false
		near = near and terrain.los(e.position, _goal_for(e).position)
	if not walking or near or e.position.distance_squared_to(e.pin_at) > 8100.0:
		e.pin_at = e.position
		e.pin_t = 0.0
		return false
	e.pin_t += delta
	if e.pin_t > 5.0:
		e.pin_t = 0.0
		e.wade_t = 1.5
	return false


func _update_stuck(delta: float) -> void:
	if bot and phase == "ebb" and int(phase_t * 2.0) != int((phase_t - delta) * 2.0):
		var info := []
		for e in enemies:
			info.append("%s x=%d%s%s hp=%d" % [e.kind, int(e.position.x), " R" if e.retreating else "", " S" if e.is_stuck() else "", int(e.hp)])
		print("  ebb t=%.1f tide=%.2f player_x=%d :: %s" % [phase_t, tide, int(player.position.x), " | ".join(info)])
	if not tide_mode or land:
		return
	for e in enemies.duplicate():
		if not is_instance_valid(e):
			continue
		if e.is_stuck():
			var dps := 14.0 if not e.is_boss else 34.0
			e.hp -= _clamp_boss_damage(e, dps * float(mods["stake_dmg"]) * delta)
			if randf() < delta * 3.0:  # about three times a second: a third of it each time, in the gold of a stake hit
				hitfx.number(0, e.position + Vector2(0, -e.radius), dps * float(mods["stake_dmg"]) / 3.0, HitFx.WEAK)
			if e.hp <= 0.0:
				_kill(e)
			continue
		if e.draft <= 0.0 or e.immune_t > 0.0 or tide >= e.draft:
			continue
		for s in stakes:
			if s.position.distance_to(e.position) < e.radius * 0.75 + 16.0:
				_impale(e, s)
				break


func _impale(e: Unit, s: Node2D) -> void:
	if bot:
		print("BOT impale %s tide=%.2f" % [e.kind, tide])
	var base := 9.0 if e.kind == "heavy" else (6.0 if e.kind == "archer" else 8.0)
	e.stuck_t = base * float(mods["stuck_bonus"])
	if e.is_boss and _boss_owns(e):
		e.stuck_t = float(_boss_q("stuck_time", e.stuck_t, [e, e.stuck_t]))
	e.wind_t = 0.0
	var sd := _clamp_boss_damage(e, (22.0 if e.is_boss else maxf(22.0, e.max_hp * CL.IMPALE_SHARE)) * float(mods["stake_dmg"]))
	e.hp -= sd
	e.flash = 1.0
	Sfx.play("crack")
	Fx.shake(9.0)
	Fx.hitstop(0.08)
	Sfx.play("splash", 0.9, 0.7)
	hitfx.star(e.position, e.radius * 2.2)
	hitfx.ring(e.position, e.radius, e.radius * 3.4)
	hitfx.ring(s.position, 14.0, e.radius * 2.2, UI.PAPER_LIGHT)
	hitfx.chips(e.position, Vector2.ZERO, UI.WASH_INDIGO, 10)   # water
	hitfx.chips(s.position, Vector2.ZERO, UI.GOLD, 14)           # and broken planks
	Haptics.good()
	_gain_meter(float(CL.GAIN["impale"]))
	_float_text(e.position, Loc.t("impaled"), UI.RED)
	if e.is_boss:
		hudfx.boss_hit()
	_first_event("first_stuck")
	if bool(mods["fire_stake"]):
		for o in enemies:
			if o != e and o.position.distance_to(e.position) < 140.0:
				_damage_enemy(o, 22.0, false, false, {"src": "stake", "finisher": false, "dash_strike": false})
	_hook("on_impale", [e, s])
	_hook("on_hit", [e, sd, {"src": "stake", "finisher": false, "dash_strike": false}])
	if e.hp <= 0.0:
		_kill(e)


func _first_event(ev: String) -> void:
	if _first.has(ev):
		return
	_first[ev] = true
	var hints: Dictionary = ep.get("events", {})
	if hints.has(ev):
		var h: Dictionary = hints[ev]
		if h.has("tip"):
			keep_fact(Loc.pick(h["tip"]))  # says how it really was: read on the pause screen, after the wave or in the results
		if h.has("codex"):
			Save.unlock_codex(str(h["codex"]))


# ---------------------------------------------------------------- fx
## Numbers, words and chips: every module calls these two; the marks themselves live in hit_fx.gd.
static func _has_digit(text: String) -> bool:
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= 48 and c <= 57:
			return true
	return false


## A word that names a trick or a good moment ("Ambush!") floats the first time only; later the star and the sound say
## it. Numbers, and warnings in red, always show.
func _float_text(pos: Vector2, text: String, color: Color, big := false) -> void:
	if color != UI.RED and not _has_digit(text):
		if _floated.has(text):
			return
		_floated[text] = true
	hitfx.float_text(pos, text, color, big)


# ---------------------------------------------------------------- what is said (docs: main.gd, "messages in a battle")
## A fact, a legend's note or a longer rule, with its label. Never shown in the fight: it waits on the pause screen and
## in the results, and with play and learn on the card after the wave.
func keep_fact(text: String, card := "") -> void:
	if text.strip_edges() == "" or facts_kept.has(text):
		return
	facts_kept.append(text)
	if card != "":
		_facts_card[text] = card
	if learn:
		_facts_new.append(text)


## How much the thing on screen matters (main.gd PRIO_*): the practice and a banner stand like an order.
func say_prio() -> int:
	if tut >= 0 or (banner != null and banner.visible):
		return 2
	if bark_t > 0.0:
		return 2 if _line_age < LINE_HELD else 1   # only danger cuts a line that has just begun
	return -1


## Something more urgent takes the place.
func clear_say() -> void:
	bark_t = 0.0
	if bark_panel != null:
		bark_panel.visible = false
	if banner != null:
		banner.hide()   # hudfx takes the band away with it


## One short spoken line. It waits for its turn like every other message (see _step_line).
func say_line(who: String, name: String, text: String) -> void:
	_line_next = {"who": who, "name": name, "text": text, "t": 0.0}
	_step_line(0.0)


func _step_line(delta: float) -> void:
	if not _banner_next.is_empty() and state == "play" and int(Fx.main.slot_prio()) < 3:
		_show_banner(_banner_next[0], _banner_next[1])
	if _line_next.is_empty() or tut >= 0 or state not in ["play", "intro"]:
		return
	var toast_now := int(Fx.main.slot_prio()) if Fx.main != null and Fx.main.has_method("slot_prio") else -1
	if toast_now >= 1 or (banner != null and banner.visible):
		_line_next["t"] = float(_line_next["t"]) + delta
		if float(_line_next["t"]) > LINE_WAIT:
			_line_next = {}
		return
	if toast_now >= 0:
		Fx.main.clear_battle_toasts()
	bark_pic.texture = Fx.tex("p_" + str(_line_next["who"]))
	bark_text.text = "[b]" + str(_line_next["name"]) + "[/b]\n" + str(_line_next["text"])
	bark_panel.visible = true
	_line_age = 0.0
	bark_t = maxf(LINE_MIN, Say.words(str(_line_next["text"])) / 2.5)
	_line_next = {}


## Something earned: a picture and a number rise from the hero and fly to their counter. No words.
func _gain(pic: String, n: int, to: Control) -> void:
	if ui == null or n <= 0 or to == null:
		return
	var row := _hud_row(6)
	row.add_child(HudSkin.picture(pic, 30.0) if HudSkin.has_picture(pic) else HudSkin.icon(pic, 30.0))
	var l := UI.label("+%d" % n, 28, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_font_override("font", UI.title_font())
	l.add_theme_color_override("font_outline_color", UI.INK)
	l.add_theme_constant_override("outline_size", 8)
	row.add_child(l)
	row.z_index = 1
	ui.add_child(row)
	HudSkin.flush()
	var size := row.get_combined_minimum_size()
	var side := -0.5 if pic != "coin" else 0.5   # health and merit rise side by side
	var from := (player.get_global_transform_with_canvas().origin if view3d == null else _seen_at(player.position, 1.0)) + Vector2(size.x * (side - 0.5) + 14.0 * signf(side), -player.tex_h * 0.5 - 40.0)
	from = from.clamp(Vector2(8.0, 120.0), Vector2(VW - size.x - 8.0, H - 60.0))
	row.position = from
	var tw := row.create_tween()
	if Access.reduce_motion():
		tw.tween_interval(1.2)
	else:
		row.pivot_offset = size * 0.5
		row.scale = Vector2(0.4, 0.4)
		tw.tween_property(row, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(row, "position:y", from.y - 26.0, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.45)
		tw.tween_method(func(k: float): row.position = Vector2(from.x, from.y - 26.0).lerp(to.get_global_rect().get_center() - size * 0.5, k * k), 0.0, 1.0, 0.38)
		tw.parallel().tween_property(row, "scale", Vector2(0.6, 0.6), 0.38)
	tw.tween_property(row, "modulate:a", 0.0, 0.1)
	tw.tween_callback(row.queue_free)
	tw.tween_callback(func(): _stamp(to, 1.25))


## Health and merit given while a panel is open: they fly when it is gone.
func _owe(hp: int, merit: int) -> void:
	_gift = {"hp": int(_gift.get("hp", 0)) + hp, "merit": int(_gift.get("merit", 0)) + merit}


## A panel over the fight (a card, a quiz, the upgrades) stands alone: the plates behind it are not there to be read.
func _cover_hud(on: bool) -> void:
	if on == not _covered.is_empty() or ui == null:
		return
	if not on:
		for c in _covered:
			if is_instance_valid(c):
				c.visible = true
		_covered.clear()
		return
	clear_say()
	_line_next = {}
	_banner_next = []
	if Fx.main != null and Fx.main.has_method("clear_battle_toasts"):
		Fx.main.clear_battle_toasts()
	var parts: Array = [hud_top, hud_tb, hud_info, hud_pause, hud_map, ready_btn, touch]   # the commander's plate goes with him
	if not hud_cmd.is_empty():
		parts.append(hud_cmd[0].get_parent())
	for c: Control in parts:
		if c != null and c.visible:
			c.visible = false
			_covered.append(c)


func _particle(pos: Vector2, color: Color, n: int) -> void:
	hitfx.chips(pos, Vector2.ZERO, color, n)   # hit_fx thins them itself under low effects


func _update_fx(delta: float) -> void:
	entry_mark_t = maxf(0.0, entry_mark_t - delta)
	_paper_f = maxi(0, _paper_f - 1)
	hitfx.update(delta)
	if not corpses.is_empty():
		for c in corpses:
			c["age"] += delta
		while not corpses.is_empty() and float(corpses[0]["age"]) >= CL.CORPSE_TIME:  # oldest first
			corpses.pop_front()
	if Fx.shake_amount > 0.0 or cam_kick != Vector2.ZERO or _shaken:   # no shake: leave the camera alone (a camera write re-derives the canvas transform)
		cam_kick = cam_kick.move_toward(Vector2.ZERO, 40.0 * delta)
		_shaken = Fx.shake_amount > 0.0 or cam_kick != Vector2.ZERO
		if cam:
			cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * Fx.shake_amount + cam_kick
		else:
			position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * Fx.shake_amount + cam_kick
	_step_line(delta)
	if bark_t > 0.0 and tut < 0:
		bark_t -= delta
		_line_age += delta
		if bark_t <= 0.0:
			bark_panel.visible = false
	if bark_panel != null and bark_panel.visible:
		_place_bark()
	if state != "play" and _tips_a < 1.0:   # nobody checks behind the tips now: no faded message over a quiz or a menu
		_tips_clear = 1.0
		_fade_tips(1.0)
	_warm_step()
	if view3d != null:
		return   # it draws itself
	_redraw_world(delta)
	_redraw_overlay(delta)


const PAST := 240.0           # ground painted past the edges of the map: wide screens and the room at the top show it


func _draw() -> void:
	var bgname: String = str(ep.get("art", {}).get("bg", "bg_arena"))
	var bg := Fx.tex(bgname)
	if terrain and terrain.has_method("draw_ground") and terrain.draw_ground(self, bg):
		var baked: Texture2D = terrain.ground_texture()  # the terrain painted its own ground for the big world
		if baked != null:
			# the same ground, mirrored, above the top edge and (touch) past the edge on the side of the buttons
			var px := Vector2(baked.get_width() / WW, baked.get_height() / WH)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, -1.0))
			draw_texture_rect_region(baked, Rect2(0, 0, WW, PAST), Rect2(0, 0, baked.get_width(), PAST * px.y))
			if hud_touchy:
				var x := 0.0 if Keymap.touch_left_handed() else WW - PAST
				for up: float in [1.0, -1.0]:
					var h := WH if up > 0.0 else PAST
					draw_set_transform(Vector2(0.0 if x == 0.0 else WW * 2.0, 0.0), 0.0, Vector2(-1.0, up))
					draw_texture_rect_region(baked, Rect2(x, 0, PAST, h), Rect2(x * px.x, 0, PAST * px.x, h * px.y))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif bg:
		# one picture over the whole world when it has its 16:9 shape (terrain layouts line up with the painted walls and
		# rivers); else, and past the edges, mirrored tiles so the seams match
		var tile := Vector2(WW, WH) if absf(WW / WH - W / H) < 0.01 else Vector2(W, H)
		for ty in range(-1, ceili(WH / tile.y)):
			for tx in range(-1, ceili(WW / tile.x) + 1):
				var fx := -1.0 if posmod(tx, 2) == 1 else 1.0
				var fy := -1.0 if posmod(ty, 2) == 1 else 1.0
				draw_set_transform(Vector2(tx, ty) * tile + Vector2(tile.x if fx < 0.0 else 0.0, tile.y if fy < 0.0 else 0.0), 0.0, Vector2(fx, fy))
				draw_texture_rect(bg, Rect2(Vector2.ZERO, tile), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_rect(Rect2(-PAST, -PAST, WW + PAST * 2.0, WH + PAST), Color("6fa8b5"))


## The ground past the edges gets darker with the distance: nobody can walk there.
func _draw_rim(c: Node2D) -> void:
	var near := Color(0.1, 0.06, 0.03, 0.0)   # no step at the edge: it would read as a wall
	var far := Color(0.1, 0.06, 0.03, 0.62)
	DrawKit.shade(c, Rect2(-PAST, -PAST, WW + PAST * 2.0, PAST), far, near, true)
	DrawKit.shade(c, Rect2(-PAST, 0, PAST, WH), far, near)
	DrawKit.shade(c, Rect2(WW, 0, PAST, WH), near, far)


## Static decoration of the rules (routes, towers, hills): its own node, redrawn at 20 Hz (30 with darts or burns), under everything drawn by _draw_top.
func _draw_deco(c: Node2D) -> void:
	_hook("draw_world", [c])


## Guide line, tide banks and water waves: they change slowly, 20 Hz is plenty.
func _draw_water(c: Node2D) -> void:
	if line_rule:
		# guide line along the south-bank rampart that is painted in the level art
		var weak := line_hp <= 3
		c.draw_line(Vector2(-PAST, LINE_Y), Vector2(WW + PAST, LINE_Y), Color(0.85, 0.15, 0.1, 0.5 + 0.4 * sin(time_total * 8.0)) if weak else Color(1, 1, 1, 0.35), 4.0)
	if tide_mode and not land:
		c.draw_rect(Rect2(-PAST, -PAST, W + PAST * 2.0, H + PAST), Color(0.08, 0.2, 0.45, 0.06 + tide * 0.30))
		_draw_banks(c)
	if not land:
		_draw_waves(c)


## Fallen units, dash afterimages and ring, the melee swing.
func _draw_top(c: Node2D) -> void:
	# fallen units: tilt and fade
	for d in corpses:
		var k := clampf(float(d["age"]) / CL.CORPSE_TIME, 0.0, 1.0)
		var col: Color = d["c"]
		col.a = 0.9 * (1.0 - k)
		var ct: Texture2D = d["tex"]
		if ct == null:
			DrawKit.disc(c, d["p"], float(d["r"]), col)
			continue
		var csz := Vector2(ct.get_width(), ct.get_height()) * (float(d["h"]) / float(ct.get_height()))
		if land:
			c.draw_set_transform(d["p"], k * 1.2 * float(d["face"]), Vector2(d["face"], 1.0))
		else:
			c.draw_set_transform(d["p"], float(d["rot"]) + k * 0.8, Vector2.ONE)
		c.draw_texture_rect(ct, Rect2(-csz * 0.5, csz), false, col)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# dash afterimages (drawn under the units)
	if is_instance_valid(player) and player.tex:
		var t: Texture2D = player.tex
		var sc := player.tex_h / float(t.get_height())
		var sz := Vector2(t.get_width(), t.get_height()) * sc
		for g in ghosts:
			if land:
				c.draw_set_transform(g["p"], 0.0, Vector2(player.face, 1.0))
			else:
				c.draw_set_transform(g["p"], float(g["rot"]) + PI * 0.5, Vector2.ONE)
			c.draw_texture_rect(t, Rect2(-sz * 0.5, sz), false, Color(0.6, 0.85, 1.0, 0.45 * (1.0 - float(g["age"]) / 0.25)))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_hero_marks(c)


func _draw_hero_marks(c: Node2D) -> void:
	# dash cooldown ring under the player
	if is_instance_valid(player) and dash_cd_t > 0.0:
		var full := 1.1 * float(mods["dash_cd"])
		var frac := 1.0 - clampf(dash_cd_t / full, 0.0, 1.0)
		DrawKit.arc(c, player.position, player.radius + 14.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, Color(0.7, 0.9, 1.0, 0.55), 4.0)
	# melee swing: a filled, fading crescent
	if swing_t > 0.0 and is_instance_valid(player):
		var a := swing_dir.angle()
		var r := swing_r
		var k := swing_t / 0.18
		if swing_full:  # finisher / sweep: the whole circle (a closed ring polygon cannot be triangulated)
			DrawKit.arc(c, player.position, r * 0.775, 0.0, TAU, 40, Color(1.0, 0.85, 0.45, 0.35 * k), r * 0.45)
			DrawKit.arc(c, player.position, r, 0.0, TAU, 40, Color(1, 1, 1, k), 6.0)
			return
		var pts := PackedVector2Array()
		for i in 17:
			pts.append(player.position + Vector2.from_angle(a - deg_to_rad(80) + deg_to_rad(160) * i / 16.0) * r)
		for i in range(16, -1, -1):
			pts.append(player.position + Vector2.from_angle(a - deg_to_rad(80) + deg_to_rad(160) * i / 16.0) * r * 0.55)
		DrawKit.strip(c, pts, Color(1.0, 0.95, 0.8, 0.35 * k))
		DrawKit.arc(c, player.position, r, a - deg_to_rad(80), a + deg_to_rad(80), 20, Color(1, 1, 1, k), 6.0)


## Bank outlines: the x-only sine offsets are computed once, only the bank heights follow the tide.
func _draw_banks(c: Node2D) -> void:
	if _bank_x.is_empty():
		var x := -PAST
		while x <= W + PAST:
			_bank_x.append(x)
			_bank_dt.append(sin(x * 0.02 + 1.0) * 8.0 + sin(x * 0.05) * 4.0)
			_bank_db.append(sin(x * 0.021) * 8.0 + sin(x * 0.047 + 2.0) * 4.0)
			x += 40.0
	var top := _bank_top()
	var bank_b := _bank_bot()
	if top != _bank_top_v or bank_b != _bank_bot_v or _bank_pt.is_empty():
		_bank_top_v = top
		_bank_bot_v = bank_b
		var n := _bank_x.size()
		var pt := PackedVector2Array()
		var pb := PackedVector2Array()
		pt.resize(n + 2)
		pb.resize(n + 2)
		pt[0] = Vector2(-PAST, -PAST)
		pb[0] = Vector2(-PAST, H)
		for i in n:
			pt[i + 1] = Vector2(_bank_x[i], top + _bank_dt[i])
			pb[i + 1] = Vector2(_bank_x[i], bank_b - _bank_db[i])
		pt[n + 1] = Vector2(W + PAST, -PAST)
		pb[n + 1] = Vector2(W + PAST, H)
		_bank_pt = pt
		_bank_pb = pb
		_bank_lt = pt.slice(1, n + 1)
		_bank_lb = pb.slice(1, n + 1)
		_bank_segs = PackedVector2Array()   # the two wet edges as segment pairs: one draw instead of two polylines
		for ln in [_bank_lt, _bank_lb]:
			for i in range(1, ln.size()):
				_bank_segs.append(ln[i - 1])
				_bank_segs.append(ln[i])
	var mud := Color(0.46, 0.34, 0.2, 0.95)
	var wet := Color(0.3, 0.22, 0.14, 0.85)
	c.draw_colored_polygon(_bank_pt, mud)
	c.draw_colored_polygon(_bank_pb, mud)
	c.draw_multiline(_bank_segs, wet, 6.0)


## Nine faint wave lines (nothing else in their layer moves faster than its 20 Hz).
func _draw_waves(c: Node2D) -> void:
	var tt := Time.get_ticks_msec() * 0.001
	var x0 := -PAST if VW > WW or hud_touchy else 0.0
	var cols := int((WW - x0 * 2.0) / 40.0) + 2
	_waves.resize(9 * (cols - 1) * 2)   # segment endpoints: nine lines as ONE draw_multiline (nine polylines were nine draws)
	var n := 0
	for i in 9:
		var y := 120.0 + i * 62.0
		var prev := Vector2(x0, y + sin(x0 * 0.02 + tt * 1.4 + i) * 6.0)
		for k in range(1, cols):
			var xx := x0 + k * 40.0
			var cur := Vector2(xx, y + sin(xx * 0.02 + tt * 1.4 + i) * 6.0)
			_waves[n] = prev
			_waves[n + 1] = cur
			n += 2
			prev = cur
	c.draw_multiline(_waves, Color(1, 1, 1, 0.10), 3.0)


## The part of the overlay that is drawn every frame.
func draw_overlay(o: Node2D) -> void:
	for e in enemies:
		if is_instance_valid(e) and e.charge_t > 0.7:   # 0.8 s of warning, then 0.7 s at 560
			DrawKit.warn_lane(o, e.position, e.charge_dir, 392.0 + e.radius, e.radius * 1.6, 1.0 - (e.charge_t - 0.7) / 0.8,
				Pal.pick("bad", UI.RED), e.charge_t <= 0.7 + CL.AIM_LOCK)
	hitfx.draw(o)
	if combo >= 3 and combo != _combo_n:   # the combo shows with the blow that made it
		ov_near.on = true
		ov_near.refresh()
	if _paper_f > 0:
		DrawKit.rect(o, view_rect().grow(20.0), Color(UI.PAPER_LIGHT, 0.5))
	if coop:
		coop.draw_tag(o)
	for m in _modules():
		if m != null and m != coach and m.has_method("draw_overlay") and (not m.has_method("overlay_active") or m.overlay_active()):
			m.draw_overlay(o)


## Slow parts of the overlay. Modules join in with draw_spot (stands on the ground), draw_near (goes with the hero) and
## draw_edge (goes with the screen); all three draw in world coordinates.
func _draw_spots(o: Node2D) -> void:
	for sc in scrolls:
		var p: Vector2 = sc["p"] + Vector2(0, sin(float(sc["t"]) * 3.0) * 6.0)
		var glow := 0.45 + 0.3 * sin(float(sc["t"]) * 5.0)
		DrawKit.disc(o, p, 50.0, Color(1.0, 0.85, 0.3, glow * 0.45))
		DrawKit.circle_line(o, p, 46.0, Color(1.0, 0.9, 0.4, glow), 3.0, 40)
		DrawKit.rect(o, Rect2(p + Vector2(-26, -17), Vector2(52, 34)), Color(0.96, 0.9, 0.74))
		DrawKit.rect(o, Rect2(p + Vector2(-26, -17), Vector2(52, 34)), Color(0.25, 0.15, 0.1), false, 2.5)
		DrawKit.rect(o, Rect2(p + Vector2(-33, -21), Vector2(8, 42)), Color(0.7, 0.17, 0.15))
		DrawKit.rect(o, Rect2(p + Vector2(25, -21), Vector2(8, 42)), Color(0.7, 0.17, 0.15))
		for i in 3:
			DrawKit.line(o, p + Vector2(-17, -8 + i * 8), p + Vector2(17, -8 + i * 8), Color(0.3, 0.2, 0.15, 0.7), 2.0)
		if Save.d["seen"].has("scroll_picked"):
			continue
		var lp := p + Vector2(-80, -34)
		var px := 24 if hud_touchy else 20
		o.draw_string_outline(UI.FONT_STRONG, lp, Loc.t("scroll_found"), HORIZONTAL_ALIGNMENT_CENTER, 160, px, 6, UI.INK)
		o.draw_string(UI.FONT_STRONG, lp, Loc.t("scroll_found"), HORIZONTAL_ALIGNMENT_CENTER, 160, px, UI.GOLD_LIGHT)
	if _mark_midstream():
		_draw_midstream(o)
	_hook("draw_spot", [o])


## Where stakes belong, painted on the water in the first low tide: the stretch the big ships sail through.
func _mark_midstream() -> bool:
	return tide_mode and phase == "prep" and cycle == 0 and state == "play" and not Data.episodes.is_empty()


func _draw_midstream(o: Node2D) -> void:
	var mid := (_bank_top() + _bank_bot()) * 0.5
	var from := WW * 0.34
	var wide := WW * 0.36
	var tall := 74.0
	var beat := 0.0 if Access.reduce_motion() else 0.5 + 0.5 * sin(time_total * 4.0)
	DrawKit.rect(o, Rect2(from, mid - tall, wide, tall * 2.0), Color(UI.GOLD, 0.10 + 0.06 * beat))
	var dash := 34.0
	var n := int(wide / dash)
	for i in n:
		if i % 2 == 0:
			for y: float in [mid - tall, mid + tall]:
				DrawKit.rect(o, Rect2(from + i * dash, y - 2.5, dash, 5.0), Color(UI.GOLD_LIGHT, 0.55 + 0.35 * beat))
	for i in 5:   # ghosts of stakes to come
		var at := Vector2(from + wide * (0.1 + 0.2 * i), mid + (26.0 if i % 2 == 0 else -26.0))
		if not stakes.any(func(s): return s.position.distance_to(at) < 60.0):
			HudSkin.draw_sprite(o, "i_stake", Rect2(at - Vector2(20, 20), Vector2(40, 40)), Color(1, 1, 1, 0.35 + 0.25 * beat))


func _draw_near(o: Node2D) -> void:
	if not is_instance_valid(player):
		return
	if combo >= 3:
		_draw_combo(o)
	else:
		_combo_n = combo
	if tut >= 0 and not hud_touchy:
		_draw_practice(o)
	_hook("draw_near", [o])


## Arrows round the hero show what the practice asks for: any way (move), at the enemy (hit), forward (dash).
func _draw_practice(o: Node2D) -> void:
	var beat := 0.5 if Access.reduce_motion() else fmod(Time.get_ticks_msec() * 0.0012, 1.0)
	var ways: Array[Vector2] = [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]
	if tut > 0:
		ways = [_aim_dir() if tut == 1 else Vector2.from_angle(player.heading)]
	for d in ways:
		for i in (1 if tut < 2 else 3):
			var at := player.position + d * (player.radius + 34.0 + 16.0 * beat + 20.0 * i)
			var s := 17.0
			var side := d.orthogonal() * s
			var a := 1.0 - 0.35 * beat
			DrawKit.tri_q(o, at + d * (s + 5.0), at - d * 6.0 + side * 1.4, at - d * 6.0 - side * 1.4, Color(UI.INK, a))
			DrawKit.tri_q(o, at + d * s, at - d * 3.0 + side, at - d * 3.0 - side, Color(UI.GOLD_LIGHT, a))


func _draw_edge(o: Node2D) -> void:
	var view := view_rect()
	if WW > W or WH > H:
		# arrows at the screen edge point to enemies you cannot see yet
		var inner := view.grow(-34.0)
		var c := inner.get_center()
		for e in enemies:
			if not is_instance_valid(e) or view.has_point(e.position) or (fog and e.fog_alpha < 0.5):
				continue
			var d: Vector2 = (e.position - c)
			var k := minf(absf(inner.size.x * 0.5 / maxf(absf(d.x), 0.01)), absf(inner.size.y * 0.5 / maxf(absf(d.y), 0.01)))
			var ap := c + d * k
			var dirn := d.normalized()
			ap = _clear_of_hud(ap - view.position, dirn) + view.position
			var col: Color = Pal.pick("bad", UI.RED) if not e.is_boss else UI.GOLD
			var sz := 16.0 if not e.is_boss else 24.0
			var wing := dirn.orthogonal() * sz * 0.7
			DrawKit.tri_q(o, ap + dirn * (sz + 7.0), ap - dirn * (sz * 0.6 + 4.0) + wing * 1.45, ap - dirn * (sz * 0.6 + 4.0) - wing * 1.45, UI.INK)
			DrawKit.tri_q(o, ap + dirn * sz, ap - dirn * sz * 0.6 + wing, ap - dirn * sz * 0.6 - wing, col)
	if entry_mark_t > 0.0:
		for at in entry_marks:
			_draw_entry_mark(o, view, at)
	_hook("draw_edge", [o])


## The combo under the hero: a step bigger every ten blows, over a bar of the time left to keep it.
func _draw_combo(o: Node2D) -> void:
	_combo_pop = 0.0 if Access.reduce_motion() else maxf(0.0, _combo_pop - 0.12)   # painted 20 times a second
	var size := 26 + 4 * mini(combo / 10, 3) + int(16.0 * _combo_pop)
	var f := UI.title_font()
	if combo != _combo_n or _combo_pop > 0.0 or size != _combo_px:
		_combo_n = combo
		_combo_px = size
		_combo_text = "x%d" % combo
		_combo_w = f.get_string_size(_combo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var a := minf(1.0, combo_t)
	var at := player.position + Vector2(-_combo_w * 0.5, player.radius + 22.0 + size * 0.85)
	o.draw_string_outline(f, at, _combo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(UI.INK, a))
	o.draw_string(f, at, _combo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(UI.GOLD_LIGHT.lerp(Color.WHITE, _combo_pop), a))
	var bar := Rect2(player.position.x - 24.0, at.y + 8.0, 48.0, 5.0)
	DrawKit.rect_q(o, bar.grow(2.0), Color(UI.INK, 0.8 * a))
	DrawKit.rect_q(o, Rect2(bar.position, Vector2(48.0 * clampf(combo_t / 1.8, 0.0, 1.0), 5.0)), Color(UI.GOLD, a))


## Where a new part of the wave marches in: an enemy's face on a red seal with an arrow (at the screen edge while the
## place is off screen). It stands there for as long as entry_mark_t runs.
func _draw_entry_mark(o: Node2D, view: Rect2, place: Vector2) -> void:
	var inner := view.grow(-78.0)
	var at := place.clamp(inner.position, inner.end)
	var dirn := (place - view.get_center()).normalized()
	at = _clear_of_hud(at - view.position, dirn, 34.0) + view.position
	var side := dirn.orthogonal()
	var k := 1.0 if Access.reduce_motion() else 1.0 + 0.12 * sin(time_total * 8.0)
	var red: Color = Pal.pick("bad", UI.RED)
	var r := (34.0 if hud_touchy else 28.0) * k
	var tip := at + dirn * (r + 22.0 * k)
	var root := at + dirn * (r * 0.55)
	DrawKit.tri_q(o, tip + dirn * 9.0, root + side * (r * 0.8 + 4.0), root - side * (r * 0.8 + 4.0), UI.INK)
	DrawKit.tri_q(o, tip, root + side * r * 0.76, root - side * r * 0.76, red)
	DrawKit.disc(o, at, r + 3.0, UI.INK)
	DrawKit.disc(o, at, r, red)
	DrawKit.circle_line(o, at, r - 4.0, UI.GOLD_LIGHT, 2.5, 32)
	var h := r * 0.68
	HudSkin.draw_sprite(o, "i_foe", Rect2(at - Vector2(h, h), Vector2(h, h) * 2.0))


## An edge arrow under a plate or a button tells nothing: it slides in towards the middle until it is free (`room`: it is that wide).
func _clear_of_hud(p: Vector2, dirn: Vector2, room: float = 0.0) -> Vector2:
	for i in 40:
		var under := false
		for r in _hud_rects:
			if r.grow(room).has_point(p):
				under = true
				break
		if not under:
			break
		p -= dirn * 12.0
	return p


## Where the HUD stands now, with room for an arrow around it (10 times a second).
func _note_hud_rects() -> void:
	_hud_rects.clear()
	var parts: Array = [hud_top, hud_tb, hud_info, hud_pause, hud_map, hudfx.plate]
	if not hud_cmd.is_empty():
		parts.append(hud_cmd[0].get_parent())
	for c: Control in parts:
		if c != null and c.visible:
			_hud_rects.append(Rect2(c.position, c.size).grow(22.0))
	if touch:
		for n: String in ["attack", "dash", "special", "stake"]:
			if n != "stake" or tide_mode:
				var b: Vector3 = touch.call("_btn", n)
				_hud_rects.append(Rect2(b.x - b.z, b.y - b.z, b.z * 2.0, b.z * 2.0).grow(12.0))


# ---------------------------------------------------------------- HUD
## Touch screens: the dialogue box sits between the movement stick and the thumb buttons.
func _touch_layout() -> void:
	var dash: Vector3 = touch.call("_btn", "dash")
	var left := dash.x < VW * 0.5  # left-handed: buttons on the left, stick on the right
	var edge := dash.x + (dash.z + 8.0 if left else -dash.z - 8.0)
	var width := clampf(VW - 260.0 - edge if left else edge - 260.0, 420.0, 580.0)
	bark_panel.custom_minimum_size = Vector2(width, 88)
	bark_text.custom_minimum_size = Vector2(width - 164.0, 0)  # portrait, gap and the panel's margins
	bark_panel.position.x = VW - 260.0 - width if left else 260.0


## Keep the dialogue box above the boss bar.
func _place_bark() -> void:
	var bottom := H - 40.0
	if hud_boss.visible:
		bottom = HudFx.PLATE_Y - 6.0
	var need := bark_panel.get_combined_minimum_size()
	if bark_panel.size.x > need.x or bark_panel.size.y > need.y:  # a shorter text (or a narrower touch box) shrinks it
		bark_panel.reset_size()
	bark_panel.position.y = bottom - bark_panel.size.y


## Left and right ends of the boss bar; on touch screens it stops short of the thumb buttons.
func _boss_span() -> Vector2:
	var x0 := VW * 0.5 - 300.0
	var x1 := VW * 0.5 + 300.0
	if touch:
		var dash: Vector3 = touch.call("_btn", "dash")
		if dash.x > VW * 0.5:
			x1 = minf(x1, dash.x - dash.z - 16.0)
		else:
			x0 = maxf(x0, dash.x + dash.z + 16.0)
	return Vector2(x0, x1)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	ui = Control.new()
	ui.theme = UI.make_theme()  # a CanvasLayer does not inherit the app theme, so buttons here need it set
	UI.full(ui)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ui)
	var touchy: bool = bool(Save.get_v("touch", false)) or DisplayServer.is_touchscreen_available()
	hud_touchy = touchy
	_build_hero_plate()
	_build_phase_plate()
	tut_box = PanelContainer.new()
	tut_box.add_theme_stylebox_override("panel", HudSkin.board(16))
	tut_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_box.resized.connect(_place_tut)
	tut_lbl = UI.label("", 28 if touchy else 26, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, false)
	tut_lbl.add_theme_font_override("font", _strong())
	var tut_row := _tut_top_row()
	tut_row.add_theme_constant_override("separation", 12)
	tut_box.add_child(tut_row)
	tut_row.add_child(tut_lbl)
	var tut_skip := UI.quiet(UI.button(Loc.t("pr_skip"), func():  # never trap a player in the practice
		tut = -1
		if touch:
			touch.set("tut_step", -1)
		Save.mark_seen("tutorial_controls"), Vector2(0, 56 if touchy else 40)))
	tut_skip.add_theme_font_size_override("font_size", 20 if touchy else 18)
	for state_name: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		tut_skip.add_theme_color_override(state_name, UI.INK if state_name == "font_hover_color" else UI.PAPER_SHADE)
	tut_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tut_row.add_child(tut_skip)
	tut_box.visible = false
	ui.add_child(tut_box)
	# boss name and bar: hudfx dresses and places them when the boss arrives
	hud_boss_name = UI.label("", 26, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	hud_boss_name.visible = false
	ui.add_child(hud_boss_name)
	hud_boss = ProgressBar.new()
	hud_boss.custom_minimum_size = Vector2(600, 24)
	hud_boss.show_percentage = false
	hud_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_boss.visible = false
	ui.add_child(hud_boss)
	# banner: the title line; hudfx lays the lacquer band behind it and the second line under it
	banner = UI.label("", 44, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	UI.misprint(banner, UI.RED)
	banner.visible = false
	ui.add_child(banner)
	# bark panel
	bark_panel = PanelContainer.new()
	bark_panel.position = Vector2(20, H - 150)
	bark_panel.custom_minimum_size = Vector2(470, 88)
	bark_panel.visible = false
	bark_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	bark_pic = TextureRect.new()
	bark_pic.custom_minimum_size = Vector2(68, 68)
	bark_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bark_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hb.add_child(bark_pic)
	bark_text = UI.rich("", 20)
	bark_text.custom_minimum_size = Vector2(350, 0)
	hb.add_child(bark_text)
	bark_panel.add_child(hb)
	ui.add_child(bark_panel)
	# ready button (skip prep)
	if tide_mode:
		ready_btn = UI.button(Loc.t("btn_ready"), func():
			if phase == "prep" and state == "play":
				_set_phase("rise"), Vector2(210, 72 if touchy else 56))
		# on touch screens the bottom belongs to the thumbs and the dialogue box, so the button sits under the phase panel
		HudSkin.button(ready_btn, "primary")
		ready_btn.visible = false
		ui.add_child(ready_btn)
	# touch controls
	if touchy:
		var tc: Control = load("res://src/game/touch_controls.gd").new()
		tc.set("show_stake", tide_mode)
		ui.add_child(tc)
		tc.set("gate", func() -> bool: return state == "play" and modal == null)
		touch = tc
		_touch_layout()
	if WW > W or WH > H:
		var mm := Minimap.new()
		mm.run = self
		mm.position = Vector2(17, 104)   # its frame lines up with the hero plate
		mm.frame = HudSkin.map_frame()
		mm.size = Vector2(224, 224.0 * WH / WW)
		mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(mm)
		hud_map = mm
		_hang_map()
	# troop commands (keys 1 2 3)
	if army:
		_build_orders()
		hud_allies = UI.label("", 20, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
		hud_allies.add_theme_font_override("font", _strong())
	_build_goal_plate()
	# pause button
	hud_pause = UI.button("", func(): _open_pause(), Vector2(72, 64) if touchy else Vector2(56, 56))
	hud_pause.accessibility_name = Loc.t("paused")
	HudSkin.button(hud_pause, "block")
	var bars := _hud_mark(Vector2.ZERO, func(c: Control):
		var mid := (c.size * 0.5).round()
		for x: float in [-9.0, 3.0]:
			if HudSkin.map_ready():
				HudSkin.fill_rect(c, Rect2(mid.x + x, mid.y - 11.0, 6.0, 22.0), UI.INK))
	UI.full(bars)
	hud_pause.add_child(bars)
	ui.add_child(hud_pause)
	# All HUD texts share z 1: they sit after every plate, icon and bar, so the glyph quads of the whole HUD batch into one or two draws
	# instead of being split by each plate and icon between them.
	HudSkin.flush()
	for l in [hud_hp_text, hud_merit, hud_stakes, hud_cycle, hud_phase, hud_boss_name, banner, tut_lbl, bark_text, hud_allies, hud_rule, hud_rule2, hud_side, hud_ready, hud_scrolls]:
		if l:
			l.z_index = 1
	hudfx = HudFx.new()
	hud.add_child(hudfx)
	hudfx.setup(self)
	_layout_hud()
	ui.resized.connect(_on_canvas_resized)


## The window changed shape (a phone turned, a browser resized): the plates go back to the corners.
func _on_canvas_resized() -> void:
	var w := maxf(W, get_viewport_rect().size.x)
	if is_equal_approx(w, VW):
		return
	VW = w
	if cam != null:
		_limit_cam()
	_layout_hud()


## Everything placed by the width of the canvas that does not place itself.
func _layout_hud() -> void:
	if cam != null:
		_limit_cam()
	hud_tb.position.x = (VW - hud_tb.size.x) * 0.5
	hud_pause.position = Vector2(VW - 84, 8) if hud_touchy else Vector2(VW - 68, 8)
	hud_info.position.x = VW - (92.0 if hud_touchy else 76.0) - hud_info.size.x
	if not hud_cmd.is_empty():
		var orders := hud_cmd[0].get_parent() as Control
		orders.position.x = VW - 12.0 - orders.size.x
	if ready_btn:
		ready_btn.position = Vector2(VW * 0.5 - 105, 96) if hud_touchy else Vector2(VW - 222, H - 68)
	if touch:
		_touch_layout()
	if hud_boss.visible:
		var span := _boss_span()
		hudfx.boss_place(span.x, span.y)
	_place_tut()
	hudfx.set_width(VW)


func _strong() -> Font:
	return Access.font(UI.FONT_STRONG, "strong")


## SemiBold with less air above and below: the plate's rows are as tall as their icons. For numbers only.
func _tight() -> Font:
	var f := FontVariation.new()
	f.base_font = _strong()
	f.spacing_top = -3
	f.spacing_bottom = -3
	return f


## Red fill of the health and boss bars: a light line along the top in the default palette only.
func _bad_fill() -> StyleBox:
	var c: Color = Pal.pick("bad", UI.RED)
	return HudSkin.bar_fill(c, UI.RED_LIGHT if c == UI.RED else Color.TRANSPARENT)


func _bar(size: Vector2, fill: StyleBox, track: StyleBox) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", track)
	return b


func _track() -> StyleBox:
	return HudSkin.bar_track()


func _hud_row(gap: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## A small drawn piece: `paint` gets the control.
func _hud_mark(size: Vector2, paint: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint.bind(c))
	return c


## P1, top left: health, special and the counters.
func _build_hero_plate() -> void:
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_row := _hud_row(8)
	hud_heart = HudSkin.icon("heart", 26.0)
	hp_row.add_child(hud_heart)
	hud_hp = _bar(Vector2(180, 24), _bad_fill(), StyleBoxEmpty.new())
	hud_ghost = _bar(Vector2.ZERO, HudSkin.bar_fill(UI.RED_LIGHT), _track())
	hud_ghost.show_behind_parent = true
	UI.full(hud_ghost)
	hud_hp.add_child(hud_ghost)
	var ticks := _hud_mark(Vector2.ZERO, func(c: Control):
		if HudSkin.map_ready():
			for i in 3:
				HudSkin.fill_rect(c, Rect2(roundf(c.size.x * 0.25 * (i + 1)) - 1.0, 3.0, 2.0, c.size.y - 6.0), Color(HudSkin.LACQUER_DEEP, 0.55)))
	UI.full(ticks)
	hud_hp.add_child(ticks)
	hp_row.add_child(hud_hp)
	hud_hp_text = UI.label("", 22, UI.PAPER, HORIZONTAL_ALIGNMENT_RIGHT, false)
	hud_hp_text.add_theme_font_override("font", _tight())
	hud_hp_text.add_theme_color_override("font_outline_color", HudSkin.LACQUER_DEEP)
	hud_hp_text.add_theme_constant_override("outline_size", 6)
	hud_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.full(hud_hp_text)
	hud_hp_text.offset_right = -9.0
	hud_hp.add_child(hud_hp_text)   # the number stands in the end of its own bar, so the plate needs no room for it
	top.add_child(hp_row)
	var sp_row := _hud_row(8)
	hud_star = _hud_mark(Vector2(26, 22), func(c: Control):
		var on := CL.meter_full(meter)
		if not HudSkin.draw_sprite(c, "drum", Rect2(2, 0, 22, 22), UI.GOLD_LIGHT if on else Color(UI.GOLD, 0.4)):
			c.draw_circle(Vector2(13, 12), 10.0, UI.GOLD_LIGHT if on else Color(UI.GOLD, 0.4)))
	sp_row.add_child(hud_star)
	hud_meter = _bar(Vector2(148, 18), HudSkin.bar_fill(UI.GOLD), _track())
	hud_meter.max_value = CL.METER_MAX
	hud_ready = UI.label("", 18, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)   # the key to press, as a key cap on the full bar
	hud_ready.add_theme_font_override("font", _tight())
	hud_ready.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_ready.add_theme_stylebox_override("normal", HudSkin.box(UI.PAPER_LIGHT, UI.INK, 8, 2, 10))
	hud_ready.set_anchors_preset(Control.PRESET_CENTER)
	hud_ready.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud_ready.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud_ready.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_ready.visible = false
	hud_meter.add_child(hud_ready)
	sp_row.add_child(hud_meter)
	hud_warn_slot = _hud_mark(Vector2(24, 24), func(_c: Control): pass)
	sp_row.add_child(hud_warn_slot)
	top.add_child(sp_row)
	var stats := MarginContainer.new()
	stats.add_theme_constant_override("margin_top", 1)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := _hud_row(10)
	stats.add_child(row)
	top.add_child(stats)
	var merit_box := HudSkin.stat("coin", UI.GOLD)
	hud_stakes_box = HudSkin.stat("stake")
	hud_merit = merit_box.get_meta("value")
	hud_merit.custom_minimum_size.x = 40
	hud_stakes = hud_stakes_box.get_meta("value")
	hud_scrolls_box = _hud_row(6)
	hud_scrolls_box.add_child(HudSkin.picture("scroll", 26.0))
	hud_scrolls = UI.label("0", 22, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, false)
	hud_scrolls_box.add_child(hud_scrolls)
	hud_scrolls_box.visible = false
	for l: Label in [hud_merit, hud_stakes, hud_scrolls]:
		l.add_theme_font_override("font", _tight())
	hud_cycle = UI.label("", 18, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	for n: Control in [merit_box, hud_stakes_box, hud_scrolls_box, hud_cycle]:
		row.add_child(n)
	hud_top = HudSkin.plate(top, "rim")
	hud_top.position = Vector2(12, 8)
	hud_top.resized.connect(_hang_map)  # big text or a second player: the map makes room
	hud_top.minimum_size_changed.connect(hud_top.reset_size, CONNECT_DEFERRED)  # and it shrinks back
	ui.add_child(hud_top)


## The small map hangs under the hero's plate, as wide as it with its frame.
func _hang_map() -> void:
	if hud_map != null:
		hud_map.position.y = hud_top.position.y + hud_top.size.y + hud_map.RIM + 5.0


## P2, top centre: the phase, then the wave coins and (tide levels) the tide gauge.
func _build_phase_plate() -> void:
	var tb := VBoxContainer.new()
	tb.custom_minimum_size = Vector2(440 if tide_mode else 0, 0)
	tb.add_theme_constant_override("separation", 4)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_phase = UI.label("", 26, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER, false)
	var face := UI.title_font().duplicate() as FontVariation
	face.spacing_glyph = 1
	hud_phase.add_theme_font_override("font", face)
	var title := _hud_row(10)
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_child(hud_phase)
	hud_ring = _hud_mark(Vector2(24, 24), func(c: Control):   # an hourglass without numbers: the ring runs out
		var left := clampf(1.0 - phase_t / maxf(phase_dur, 0.01), 0.0, 1.0)
		c.draw_arc(Vector2(12, 12), 9.0, 0.0, TAU, 28, Color(UI.PAPER_SHADE, 0.35), 4.0, true)
		if left > 0.0:
			c.draw_arc(Vector2(12, 12), 9.0, -PI * 0.5, -PI * 0.5 + TAU * left, 28, UI.RED_LIGHT if left < 0.25 else UI.GOLD_LIGHT, 4.0, true))
	hud_ring.visible = false
	title.add_child(hud_ring)
	tb.add_child(title)
	hud_tide = _bar(Vector2(240, 20), HudSkin.bar_fill(Color("3b6fb5")), _track())
	hud_tide.max_value = 1.0
	hud_tide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := _hud_mark(Vector2.ZERO, func(c: Control):  # above this water no stake can be planted
		if HudSkin.map_ready():
			HudSkin.fill_rect(c, Rect2(roundf(c.size.x * STAKE_LINE) - 1.0, 2.0, 2.0, c.size.y - 4.0), UI.GOLD))
	UI.full(line)
	hud_tide.add_child(line)
	hud_crest = _hud_mark(Vector2(14, 16), func(c: Control):
		HudSkin.draw_sprite(c, "crest", Rect2(0, 0, 14, 16), Color.WHITE, phase == "ebb"))
	hud_crest.visible = false
	hud_tide.add_child(hud_crest)
	hud_pips = WavePips.new()
	hud_pips.setup(cycles, mode.has("boss") and not short)
	hud_pips.visible = not endless and cycles > 1 and cycles <= 6
	hud_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := _hud_row(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size.y = 20
	row.visible = tide_mode or hud_pips.visible
	if tide_mode:
		row.add_child(hud_tide)
	row.add_child(hud_pips)
	tb.add_child(row)
	hud_tb = HudSkin.plate(tb, "rim")
	hud_tb.position = Vector2(VW * 0.5 - 232, 8)
	hud_tb.resized.connect(func(): hud_tb.position.x = (VW - hud_tb.size.x) * 0.5)
	hud_tb.minimum_size_changed.connect(hud_tb.reset_size, CONNECT_DEFERRED)
	ui.add_child(hud_tb)


## P4, top right: allies (with the enemy's morale once it is low), the episode's rule, the side goal. Pictures with a
## number or a bar; the words stand in the tooltip and on the pause screen.
func _build_goal_plate() -> void:
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hud_allies:
		var ally_row := _hud_row(6)
		ally_row.add_child(HudSkin.icon("shield", 26.0))
		ally_row.add_child(hud_allies)
		hud_morale = _hud_mark(Vector2(100, 26), func(c: Control):
			HudSkin.draw_sprite(c, "i_flag_broken", Rect2(8, 0, 26, 26))
			_paint_bar(c, Rect2(40, 7, 58, 12), _morale, UI.RED_LIGHT))
		hud_morale.visible = false
		ally_row.add_child(hud_morale)
		info.add_child(ally_row)
	hud_rule = UI.label("", 20, UI.GOLD_LIGHT)
	hud_rule2 = UI.label("", 20, UI.GOLD_LIGHT)
	hud_side = UI.label("", 20, UI.PAPER)
	hud_side_pip = _hud_mark(Vector2(20, 20), func(c: Control):
		if not HudSkin.draw_sprite(c, "loz_done", Rect2(0, 0, 20, 20)):
			c.draw_arc(Vector2(10, 10), 6.0, 0.0, TAU, 4, UI.JADE_LIGHT, 2.0))
	hud_side_pip.visible = false
	for l: Label in [hud_rule, hud_rule2, hud_side]:
		l.add_theme_font_override("font", _strong())
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := _hud_row(6)
		var pic := HudSkin.picture("", 26.0)
		row.add_child(pic)
		l.set_meta("pic", pic)
		row.add_child(l)
		var bars := _hud_mark(Vector2.ZERO, func(c: Control):
			var vals: PackedFloat32Array = c.get_meta("vals", PackedFloat32Array())
			for i in vals.size():
				var at := Rect2(i * (BAR_W + 6.0), 7.0, BAR_W if vals.size() > 1 else c.size.x, 12.0)
				var need := float(c.get_meta("need", 0.0))
				_paint_bar(c, at, vals[i], _goal_ink(str(pic.get_meta("pic")), vals[i] if need <= 0.0 else (1.0 if vals[i] >= need else 0.0)))
				if need > 0.0 and HudSkin.map_ready():
					HudSkin.fill_rect(c, Rect2(roundf(at.position.x + at.size.x * need) - 1.5, 3.0, 3.0, 20.0), UI.PAPER_LIGHT))
		row.add_child(bars)
		_goal_bars[l] = bars
		if l == hud_side:
			hud_side_pic = pic
			row.add_child(hud_side_pip)
		row.visible = false
		info.add_child(row)
	hud_info = HudSkin.plate(info, "rim")
	hud_info.position = Vector2(VW - 76.0 - 90.0, 8)
	hud_info.mouse_filter = Control.MOUSE_FILTER_PASS   # for the tooltip; blows are read from the input map, not from here
	ui.add_child(hud_info)


const BAR_W := 34.0


## A small bar in the HUD's own atlas: ink frame, dark track, flat fill.
func _paint_bar(c: Control, at: Rect2, v: float, ink: Color) -> void:
	if not HudSkin.map_ready():
		return
	HudSkin.fill_rect(c, at, UI.INK)
	HudSkin.fill_rect(c, at.grow(-2.0), Color(UI.PAPER_SHADE, 0.35))
	var inside := at.grow(-2.0)
	inside.size.x *= clampf(v, 0.0, 1.0)
	HudSkin.fill_rect(c, inside, ink)


## Colour of a goal's bar: water rising and things running out turn red; the length says the same.
static func _goal_ink(pic: String, v: float) -> Color:
	if pic == "wave":
		return UI.RED_LIGHT if v > 0.7 else Color("6f9fdc")
	return UI.RED_LIGHT if v < 0.35 and pic in ["rice", "gate", "tower", "shield"] else UI.GOLD


## P6: three order blocks under the goals (keys 1 2 3): a picture and its key. Footsteps, a shield, crossed swords.
const CMD_PIC := {"follow": "follow", "hold": "shield", "charge": "charge"}


func _build_orders() -> void:
	var cr := VBoxContainer.new()
	cr.add_theme_constant_override("separation", 12 if hud_touchy else 8)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := 64.0 if hud_touchy else 56.0
	cr.position = Vector2(VW - 12.0 - side, 96)
	for i in 3:
		var cmd: String = ["follow", "hold", "charge"][i]
		var words := Loc.t("cmd_" + cmd)
		var drawn := HudSkin.has_picture(CMD_PIC[cmd])
		var b := UI.button("" if drawn else "%d %s" % [i + 1, words], func(): _command(cmd), Vector2(side, side))
		b.set_meta("cmd", cmd)
		b.tooltip_text = "%d  %s" % [i + 1, words]
		b.accessibility_name = words
		b.toggle_mode = true
		HudSkin.button(b, "block")
		b.focus_mode = Control.FOCUS_NONE
		if drawn:
			var px := 40.0 if hud_touchy else 34.0
			var pic := HudSkin.picture(CMD_PIC[cmd], px)
			pic.size = Vector2(px, px)
			pic.position = Vector2((side - px) * 0.5 - (0.0 if hud_touchy else 5.0), (side - px) * 0.5 - (0.0 if hud_touchy else 3.0))
			pic.set_meta("y", pic.position.y)
			b.add_child(pic)
			if not hud_touchy:   # a thumb has no number keys
				var key := UI.label(str(i + 1), 18, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
				key.add_theme_font_override("font", _tight())
				key.mouse_filter = Control.MOUSE_FILTER_IGNORE
				key.z_index = 1
				b.add_child(key)
				key.size = Vector2(14, 22)
				key.position = Vector2(side - 22.0, side - 29.0)
				key.set_meta("y", key.position.y)
		cr.add_child(b)
		hud_cmd.append(b)
	cr.resized.connect(func(): cr.position.x = VW - 12.0 - cr.size.x)
	ui.add_child(cr)
	_refresh_cmd_buttons()


## The one tween of a HUD piece: a new one replaces the running one.
func _hud_tween(c: Control) -> Tween:
	var old: Tween = _hud_tw.get(c)
	if old != null:
		old.kill()
	var tw := c.create_tween()
	_hud_tw[c] = tw
	return tw


## Something was earned: the mark lands like a seal.
func _stamp(c: Control, from := 1.6, sec := 0.22) -> void:
	if Access.reduce_motion():
		return
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	c.offset_transform_scale = Vector2(from, from)
	_hud_tween(c).tween_property(c, "offset_transform_scale", Vector2.ONE, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The plates arrive once, one after the other.
func _hud_enter() -> void:
	var still := Access.reduce_motion()
	var i := 0
	for p: Control in [hud_top, hud_tb, hud_info, hud_pause]:
		p.modulate.a = 0.0
		var tw := _hud_tween(p).set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var wait := 0.0 if still else 0.03 * i
		tw.tween_property(p, "modulate:a", 1.0, 0.12 if still else UI.T_BASE).set_delay(wait)
		if not still:
			p.offset_transform_enabled = true
			p.offset_transform_position = Vector2(0, -12)
			tw.tween_property(p, "offset_transform_position", Vector2.ZERO, UI.T_BASE).set_delay(wait)
		i += 1


## Sets a wrapped goal line and makes it only as wide as its text needs.
func _goal_line(l: Label, text: String, limit: float) -> void:
	if l.text == text:
		return
	l.text = text
	var need := l.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x + 2.0
	var wide := minf(limit, ceilf(need / 20.0) * 20.0)  # in steps, so a counting number does not shake the plate
	l.custom_minimum_size.x = wide
	l.size = Vector2(wide, 0.0)
	l.get_line_count()  # shape at this width before the plate measures the height
	l.update_minimum_size()


## One line of a goal as the HUD shows it: {"say": text, "bars": shares}. With a picture before it, "Label: 3/5" needs
## only "3/5" and "Label: 90% · 40%" only its bars; every other line keeps its words.
static func goal_part(line: String, drawn: bool) -> Dictionary:
	var out := {"say": line, "bars": PackedFloat32Array()}
	if not drawn or line.count(": ") != 1:
		return out
	var v := line.get_slice(": ", 1).strip_edges()
	var need := 0.0
	var cut := v.find("% (")   # "80% (cần 50%)": a bar with a line at the half
	if cut > 0 and v.ends_with("%)"):
		need = v.get_slice(" ", v.get_slice_count(" ") - 1).to_float() / 100.0
		v = v.left(cut + 1)
	var bars := PackedFloat32Array()
	for part in v.split(" · "):
		var pct := part.trim_suffix("%") if part.ends_with("%") else (part.trim_suffix("/100") if part.ends_with("/100") else "")
		if not pct.is_valid_int():
			bars.clear()
			break
		bars.append(float(pct) / 100.0)
	if not bars.is_empty():
		return {"say": "", "bars": bars, "need": need}
	for n in v.split("/"):
		if not n.is_valid_int():
			return out
	out["say"] = v
	return out


## A second line has no picture of its own, except here: rule -> picture.
const SECOND_PIC := {"hong_bang": "mound"}


func _show_goal(l: Label, line: String, pic: String, limit: float) -> void:
	var drawn := HudSkin.has_picture(pic)
	var part := goal_part(line, drawn)
	var p := l.get_meta("pic") as Control
	p.visible = drawn
	if drawn and str(p.get_meta("pic")) != pic:
		p.set_meta("pic", pic)
		p.queue_redraw()
	_goal_line(l, str(part["say"]), limit)
	l.visible = part["say"] != ""
	var bars: Control = _goal_bars[l]
	var vals: PackedFloat32Array = part["bars"]
	bars.visible = not vals.is_empty()
	if bars.visible and bars.get_meta("vals", PackedFloat32Array()) != vals:
		bars.set_meta("vals", vals)
		bars.set_meta("need", float(part.get("need", 0.0)))
		bars.custom_minimum_size = Vector2(84.0 if vals.size() == 1 else vals.size() * (BAR_W + 6.0) - 6.0, 26.0)
		bars.queue_redraw()
	(l.get_parent() as Control).visible = line != ""


## The rule and the side goal, 10 times a second; the order buttons follow the height of the plate.
func _update_goals() -> void:
	var rt := str(rule.hud_text()) if rule != null and rule.has_method("hud_text") else ""
	var st := str(side.hud_text()) if side != null and side.has_method("hud_text") else ""
	var rule_pic := str(rule.hud_icon()) if rule != null and rule.has_method("hud_icon") else ""
	var side_pic := str(side.hud_icon()) if side != null and side.has_method("hud_icon") else ""
	var cut := rt.find("\n")
	_show_goal(hud_rule, rt if cut < 0 else rt.left(cut), rule_pic, 270.0)
	_show_goal(hud_rule2, "" if cut < 0 else rt.substr(cut + 1), str(SECOND_PIC.get(str(mode.get("rule", "")), "")), 270.0)
	var empty: bool = rule != null and rule.has_method("hud_ratio") and rule_pic == "arrow" and float(rule.hud_ratio()) <= 0.03
	hud_rule.add_theme_color_override("font_color", UI.RED_LIGHT if empty else UI.GOLD_LIGHT)
	_show_goal(hud_side, st, side_pic, 240.0)
	var ok: bool = st != "" and side.has_method("done") and side.done()
	if ok != _side_ok:
		_side_ok = ok
		_side_at = time_total
		hud_side.add_theme_color_override("font_color", UI.JADE_LIGHT if ok else UI.PAPER)
		hud_side_pip.visible = ok
		if ok:
			_stamp(hud_side_pip)
	if ok and time_total - _side_at > DONE_TIME:   # reached, ticked, out of the way
		(hud_side.get_parent() as Control).visible = false
	hud_info.visible = rt != "" or (hud_side.get_parent() as Control).visible or hud_allies != null
	hud_info.tooltip_text = _goal_words(rt, st)
	hud_info.accessibility_name = hud_info.tooltip_text
	hud_info.size = hud_info.get_combined_minimum_size()  # fit the new text before aligning it
	hud_info.position.x = VW - (92.0 if hud_touchy else 76.0) - hud_info.size.x
	if not hud_cmd.is_empty():  # the order buttons move down under a tall objective panel
		(hud_cmd[0].get_parent() as Control).position.y = maxf(96.0, hud_info.position.y + hud_info.size.y + 8.0)
		if str(army.get("mode")) != _cmd_mode:  # the army changed its order by itself
			_refresh_cmd_buttons()


## The plate at the top right in words: its tooltip, and the list on the pause screen.
func _goal_words(rt: String, st: String) -> String:
	var out: Array[String] = []
	if hud_allies:
		out.append(Loc.t("a_troops") % int(army.alive_count()))
		if hud_morale.visible:
			out.append(Loc.t("a_morale") % roundi(_morale * 100.0))
	for s in [rt, st]:
		if s != "":
			out.append(s)
	return "\n".join(out)


## Health changed: the part just lost stays for a moment, then runs out.
func _ghost_step() -> void:
	if player.hp < hud_ghost.value and not Access.reduce_motion():
		var tw := _hud_tween(hud_ghost)
		tw.tween_interval(0.25)
		tw.tween_property(hud_ghost, "value", player.hp, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		if _hud_tw.has(hud_ghost):
			(_hud_tw[hud_ghost] as Tween).kill()
		hud_ghost.value = player.hp


## A wave was won: its coin lands.
func _update_pips() -> void:
	var won := hud_pips.now >= 0 and cycle > hud_pips.now
	hud_pips.now = cycle
	hud_pips.queue_redraw()
	if not won or not hud_pips.visible:
		return
	Sfx.play("stake", 0.6, 1.2)
	if not Access.reduce_motion():
		hud_pips.pop = 1.6
		_hud_tween(hud_pips).tween_property(hud_pips, "pop", 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_hud() -> void:
	var now := Time.get_ticks_msec()
	var texts_due := now - _hud_text_ms >= 100  # joining and formatting strings 10 times a second is enough
	if texts_due:
		_hud_text_ms = now
	if texts_due:
		if hud_allies:  # before the goals: they fit the plate to this text
			hud_allies.text = "%d" % army.alive_count()
			var low: float = squads.morale() if squads and not tide_mode and not enemies.is_empty() else 1.0
			hud_morale.visible = low < LOW_MORALE
			if low != _morale:
				_morale = low
				hud_morale.queue_redraw()
		_update_goals()
		if WW > W or WH > H:
			_note_hud_rects()
	if hud_pips.now != cycle:
		_update_pips()
	hud_hp.max_value = player.max_hp
	hud_ghost.max_value = player.max_hp
	hud_hp.value = player.hp
	var hp_i := ceili(player.hp)
	if hp_i != _hud_hp_i:   # only touch a Label when its number changed
		_hud_hp_i = hp_i
		hud_hp_text.text = "%d" % hp_i if player.hp < player.max_hp else ""   # a full bar says it
		_ghost_step()
	var hp_tint := Color.WHITE
	if player.hp < player.max_hp * LOW_HP:  # danger: a colour change only
		if Access.reduce_motion():
			hp_tint = Color(1.5, 1.5, 0.7)
		else:
			var glow := 1.0 + 0.6 * (0.5 + 0.5 * sin(now * 0.01))
			hp_tint = Color(glow, glow, glow)
	hud_hp.modulate = hp_tint
	hudfx.set_low(player.hp < player.max_hp * LOW_HP)
	if run_merit != _hud_merit_i:
		if _hud_merit_i >= 0 and run_merit > _hud_merit_i:
			hudfx.bump_merit()
		_hud_merit_i = run_merit
		hud_merit.text = str(run_merit)
	var mi := int(meter)
	if mi != _meter_i:
		var was_full := CL.meter_full(_meter_i)
		_meter_i = mi
		hud_meter.value = meter
		hud_meter.modulate = Color.WHITE
		if touch:
			touch.set("special_ready", CL.meter_full(meter))
			touch.set("special_fill", meter / CL.METER_MAX)
		if CL.meter_full(meter) != was_full:
			hud_star.queue_redraw()
			if not was_full:
				_stamp(hud_star)
	if CL.meter_full(meter):  # ready pulse: a colour change only, nothing is redrawn
		var pulse := 1.0 if Access.reduce_motion() else 1.0 + 0.35 * (0.5 + 0.5 * sin(now * 0.008))
		hud_meter.modulate = Color(pulse, pulse, pulse)
	var full := CL.meter_full(meter)
	if full and not hud_touchy and (texts_due or not hud_ready.visible):   # a thumb button shows itself that it is ready
		hud_ready.text = _special_key()
		hud_ready.accessibility_name = "%s %s" % [Loc.t("cmb_ready"), hud_ready.text]
	hud_ready.visible = full and not hud_touchy
	hud_stakes_box.visible = tide_mode
	var stk := stakes_left * 1000 + _stake_cap()
	if stk != _hud_stakes_i:
		_hud_stakes_i = stk
		hud_stakes.text = "%d/%d" % [stakes_left, _stake_cap()]
	if tide_mode and hud_tide.value != tide:
		hud_tide.value = tide
		hud_crest.position = Vector2(clampf(hud_tide.value * hud_tide.size.x - 7.0, 0.0, maxf(0.0, hud_tide.size.x - 14.0)), 2.0)
	if boss and is_instance_valid(boss):
		hud_boss.max_value = boss.max_hp
		hud_boss.value = boss.hp
		if view3d == null:
			hudfx.boss_see_through(player.get_global_transform_with_canvas().origin, (boss as Node2D).get_global_transform_with_canvas().origin)
		else:
			hudfx.boss_see_through(_seen_at(player.position), _seen_at(boss.position))
	if phase != _prev_phase:
		_prev_phase = phase
		_refresh_phase_label()
		hud_crest.visible = phase == "rise" or phase == "ebb"
		hud_crest.queue_redraw()
	tut_box.visible = tut >= 0
	if tut < 0:
		_tut_shown = -99
	else:
		_light_tut_keys()
		if view3d != null and not hud_touchy:
			_clear_tut()
	if touch:
		touch.set("tut_step", tut)  # the control of the current practice step is ringed
	# controls practice: no dialogue box or Ready button on top of the instructions (the tide waits too)
	var bark_on := bark_t > 0.0 and tut < 0
	if bark_panel.visible != bark_on:
		bark_panel.visible = bark_on
	if ready_btn:
		var ready_on := state == "play" and phase == "prep" and tut < 0
		if ready_btn.visible != ready_on:
			ready_btn.visible = ready_on
	if ready_btn and hud_touchy:  # under the phase panel
		ready_btn.position.y = hud_tb.position.y + hud_tb.size.y + 8.0
	if texts_due:
		var words := tide_mode or not hud_pips.visible or time_total - _title_at < TITLE_TIME
		(hud_phase.get_parent() as Control).visible = words
		hud_ring.visible = tide_mode and phase in ["prep", "ebb"]
		if hud_ring.visible:
			hud_ring.queue_redraw()
	if texts_due and Fx.main != null and Fx.main.get("toast_box") != null:  # toasts go under the phase panel (and the coach)
		var under := hud_tb.position.y + hud_tb.size.y
		if hud_touchy and tut_box.visible:
			under = tut_box.position.y + tut_box.size.y
		elif hud_touchy and ready_btn != null and ready_btn.visible:
			under = ready_btn.position.y + ready_btn.size.y
		if hudfx.band != null and hudfx.band.visible:
			under = maxf(under, hudfx.band.position.y + hudfx.band.size.y)
		(Fx.main.toast_box as Control).offset_top = maxf(96.0, under + 8.0)
		_tips_clear = 0.4 if _fighter_under_tips() else 1.0
	if _tips_a != _tips_clear:
		_fade_tips(move_toward(_tips_a, _tips_clear, get_process_delta_time() * 4.0))
	if tut >= 0:
		var card := (tut * 10 + maxi(0, 3 - tut_atk)) * 2 + int(pad_last)
		if card != _tut_shown:
			_refresh_tut(card)


var _tips_a := 1.0
var _tips_clear := 1.0


## The message card turns see-through while the hero, the boss or a fighter stands behind it.
func _fade_tips(a: float) -> void:
	_tips_a = a
	if Fx.main != null and Fx.main.get("toast_box") != null:
		(Fx.main.toast_box as Control).modulate.a = a


func _fighter_under_tips() -> bool:
	if not _toast_up():
		return false
	var spot := (Fx.main.toast_box as Control).get_child(0) as Control
	var card := spot.get_global_rect()
	var to_screen := get_viewport().get_canvas_transform()
	for u: Unit in ([player] as Array[Unit]) + enemies:
		if not is_instance_valid(u):
			continue
		var half := Vector2(u.radius, u.tex_h * 0.5)
		var box := to_screen * Rect2(u.position - half, half * 2.0)
		if view3d != null:
			box = Rect2(_seen_at(u.position, 1.0) - half, half * 2.0)
		if card.intersects(box):
			return true
	return false


func _toast_up() -> bool:
	return Fx.main != null and Fx.main.get("toast_box") != null and (Fx.main.toast_box as Control).get_child_count() > 0


## The key an action is really bound to right now (the player may have rebound it); on a gamepad, its button (or RT).
func _key_of(action: String) -> String:
	if pad_last:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton:
				return Keymap.pad_name((ev as InputEventJoypadButton).button_index)
		return "RT"
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return Keymap.key_name((ev as InputEventKey).physical_keycode)
	return "-"


func _special_key() -> String:
	return _key_of("special")


func _refresh_phase_label() -> void:
	var text := ""
	if endless:
		text = Loc.t("endless_wave") % (cycle + 1)
		if tide_mode:
			text += "  •  " + Loc.t("phase_" + phase)
	elif tide_mode:
		text = Loc.t("phase_" + phase)
		if phase == "prep" and not hud_touchy:
			text += "  [%s]" % _key_of("stake")
	else:
		text = Loc.t("wave") + " %d/%d" % [mini(cycle + 1, cycles), cycles] if not boss_cycle else Loc.t("phase_boss")
	if text == hud_phase.text:
		return
	var first := hud_phase.text == ""
	_title_at = time_total
	hud_tb.accessibility_name = text
	hud_phase.text = text
	hud_phase.add_theme_color_override("font_color", UI.GOLD_LIGHT if boss_cycle else UI.PAPER)
	var size := UI.fs(26)
	while size > 20 and hud_phase.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 436.0:
		size -= 1
	hud_phase.add_theme_font_size_override("font_size", size)
	if not first:
		_stamp(hud_phase, 0.92, UI.T_BASE)


func _update_cycle_label() -> void:
	if line_rule:
		hud_cycle.text = "%s: %d" % [Loc.t("line_name"), maxi(line_hp, 0)]
	elif not tide_mode:
		hud_cycle.text = _diff_badge()  # the top label already shows "Wave n/3"
	elif endless or boss_cycle or hud_pips.visible:
		hud_cycle.text = ""  # the coins, the lit lozenge and the boss plate say it
	else:
		hud_cycle.text = "%s %d/%d" % [Loc.t("hud_cycle"), cycle + 1, cycles]


func _diff_badge() -> String:
	return Loc.t("dfc_badge_" + diff) if Diff.is_hard(diff) else ""


func _show_banner(title: String, sub: String) -> void:
	_banner_next = []
	if state == "play" and Fx.main != null and Fx.main.has_method("slot_prio") and int(Fx.main.slot_prio()) >= 3:
		_banner_next = [title, sub]   # a warning is read to its end first (_step_line brings the banner)
		return
	if bark_t > 0.0:   # one thing at a time: the line gives way
		bark_t = 0.0
		bark_panel.visible = false
	if Fx.main != null and Fx.main.has_method("clear_battle_toasts"):
		Fx.main.clear_battle_toasts()
	hudfx.banner(title, sub.strip_edges())


## The commander's name without the note in brackets when the chip beside it says the same ("Hổ dữ (trò chơi)").
func _boss_name(b: Dictionary) -> String:
	var name := Loc.pick(b.get("name", {"vi": "Tướng địch", "en": "Enemy commander"}))
	return name.get_slice(" (", 0) if boss_kind(ep) != "" else name


func _show_boss_bar(b: Dictionary) -> void:
	hud_boss_name.text = _boss_name(b)
	var span := _boss_span()
	hudfx.boss_place(span.x, span.y)
	hudfx.boss_show(hud_boss, hud_boss_name)
	_show_boss_kind()
	_show_banner(_boss_name(b), "")
	Sfx.play("horn", 1.0, 0.7)


## "true" / "legend" / "fiction" for this episode's boss, from the episode's own data; "" when unknown.
## A mark in the boss name wins; without one, only a "true" codex card that names the boss counts.
static func boss_kind(data: Dictionary) -> String:
	var n: Dictionary = ((data.get("mode", {}) as Dictionary).get("boss", {}) as Dictionary).get("name", {})
	var en := str(n.get("en", "")).to_lower()
	for mark in ["(fiction)", "(fictional)", "(game)", "(in the game)"]:
		if en.contains(mark):
			return "fiction"
	if en.contains("(legend)"):
		return "legend"
	var names: Array = [en.get_slice(" (", 0), str(n.get("vi", "")).to_lower().get_slice(" (", 0)]
	for c: Dictionary in data.get("codex", []):
		if str(c.get("kind", "")) != "true":
			continue
		var text := JSON.stringify(c).to_lower()
		for s: String in names:
			if s != "" and text.contains(s):
				return "true"
	return ""


func _show_boss_kind() -> void:
	var chip: Label = hud_boss_name.get_node_or_null("Kind")
	if chip == null:
		chip = UI.label("", 18, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		chip.name = "Kind"
		var face := HudSkin.box(UI.PAPER_LIGHT, UI.INK, 8, 2, 4)
		if face is HudSkin.AtlasBox:  # long names on phones need the room: a slim label, its face drawn 3 units wider
			face.content_margin_left = 2.0
			face.content_margin_right = 2.0
			face.el = 3.0
			face.er = 3.0
		chip.add_theme_stylebox_override("normal", face)
		HudSkin.flush()
		hud_boss_name.add_child(chip)
	var kind := boss_kind(ep)
	chip.visible = kind != ""
	if kind == "":
		return
	chip.text = "● " + Loc.t({"true": "kind_true", "legend": "boss_kind_legend", "fiction": "boss_kind_fiction"}[kind])
	chip.add_theme_color_override("font_color", {"true": UI.GREEN, "legend": UI.GOLD_TEXT, "fiction": UI.INDIGO}[kind] as Color)
	chip.reset_size()
	hudfx.boss_fit()   # name and chip as one centred group


## The lines of one bark key in the order they are said. A line with "after": <episode id> is hidden until that
## episode is done, then comes before the others.
func _bark_lines(key: String) -> Array:
	if not learn and not PLAY_BARKS.has(key):
		return []
	var first: Array = []
	var rest: Array = []
	for b: Dictionary in (ep.get("barks", {}) as Dictionary).get(key, []):
		if not b.has("after"):
			rest.append(b)
		elif Save.episode_done(str(b["after"])):
			first.append(b)
	return first + rest


func _bark(key: String) -> void:
	var list := _bark_lines(key)
	if list.is_empty():
		return
	# first use: an "after" line leads; otherwise start anywhere, so keys said once a battle still vary
	var i := int(_bark_next.get(key, 0 if list[0].has("after") else randi() % list.size()))
	_bark_next[key] = i + 1
	var b: Dictionary = list[i % list.size()]
	var full := Loc.pick(b.get("text", ""))
	var line := short_line(b, key)
	if line != full and (_labelled(full) or b.has("after") or key == "boss"):   # who came, too, is worth keeping
		keep_fact(full)
	if line != "":
		say_line(str(b.get("who", "ngo_quyen")), Loc.pick(b.get("name", "")), line)


## What is said of a line in a fight, at most Say.MAX_WORDS words in one language: its "short" field, the text or its
## first sentence when that is short, else a plain line for that moment ("bk_<key>"); "" = nothing.
static func short_line(b: Dictionary, key: String) -> String:
	var text := Loc.pick(b.get("text", ""))
	for s: String in [Loc.pick(b.get("short", "")), text, ShortText.opening(text), Loc.t("bk_" + key)]:
		if s != "" and s != "bk_" + key and Say.words(s) <= Say.MAX_WORDS:
			return s
	return ""


## Does the text say how true it is (legend, disputed, fiction), or what the books and the game make of it?
static func _labelled(text: String) -> bool:
	var low := text.to_lower()
	return (ShortText.LABELS + ["trong sử", "sử thật", "ông sử nói", "chép", "màn chơi", "ngoài đời thật", "histor", "chronicle", "record", "in this level", "in the game", "in real life"]).any(func(w): return low.contains(w))


# ---------------------------------------------------------------- modal flows
func _open_pause() -> void:
	if modal:
		return
	var prev := state
	state = "pause"
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = UI.SCRIM
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var pn := UI.panel()
	var k := maxf(1.0, UI.fs(20) / 20.0)  # larger text gets wider columns, so the lines break where they do at 100%
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	var title := UI.heading(Loc.t("paused").to_upper())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(UI.misprint(title))
	vb.add_child(UI.band())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", UI.S5)
	vb.add_child(cols)
	# left: what to do next
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", UI.S3)
	left.custom_minimum_size = Vector2(320 * k, 0)
	cols.add_child(left)
	var resume := func():
		m.queue_free()
		modal = null
		state = prev
	_pause_back = resume
	var resume_btn := UI.primary(UI.button_icon("play", Loc.t("btn_resume"), resume, Vector2(0, 64)))
	resume_btn.add_theme_font_size_override("font_size", maxi(28, UI.fs(22)))
	left.add_child(resume_btn)
	left.add_child(UI.button_icon("replay", Loc.t("pause_restart"), func():
		m.queue_free()
		modal = null
		Fx.goto("run", args)))
	var reads := HBoxContainer.new()   # two halves of one row: what was kept, and how to fight
	reads.add_theme_constant_override("separation", UI.S3)
	for it: Array in [["ps_notes", _open_card_review], ["ps_how", _open_how]]:
		var b := UI.button(Loc.t(it[0]), (it[1] as Callable).bind(pn))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reads.add_child(b)
	left.add_child(reads)
	left.add_child(_pause_leave_button(m))
	for b: Control in left.get_children():   # the column ends where the right one does; Resume is the biggest
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	resume_btn.size_flags_stretch_ratio = 1.25
	# right: sound, help, controls
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", UI.S3)
	right.custom_minimum_size = Vector2(340 * k, 0)
	cols.add_child(right)
	right.add_child(UI.heading(Loc.t("pause_sound"), UI.T_H3))
	right.add_child(_pause_slider(Loc.t("set_music"), "music", k))
	right.add_child(_pause_slider(Loc.t("set_sfx"), "sfx", k))
	if helper_avail:
		var hb := UI.button_icon("lantern", Loc.t("helper_on") if helper else Loc.t("helper_off"), func(): pass)
		UI.selected(hb, helper)
		hb.pressed.connect(func():
			helper = not helper
			hb.text = Loc.t("helper_on") if helper else Loc.t("helper_off")
			UI.selected(hb, helper))
		right.add_child(hb)
	right.add_child(_pause_controls())
	var pair: Array[Button] = []  # just play | play and learn
	if Learn.locked(args):
		vb.add_child(UI.label(Loc.t("learn_locked"), UI.T_CAPTION, UI.INK_SOFT))
	elif not short and not boss_only:  # those have no next wave
		var mode_row := HBoxContainer.new()
		mode_row.add_theme_constant_override("separation", UI.S3)
		vb.add_child(mode_row)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(UI.label(Loc.t("learn_set"), UI.T_BODY))
		words.add_child(UI.label(Loc.t("learn_pause_note"), UI.T_CAPTION, UI.INK_SOFT))
		mode_row.add_child(words)
		for on: bool in [false, true]:
			var b := UI.button(Loc.t("learn_study" if on else "learn_play"), func():
				Learn.set_on(on)
				UI.selected(pair[0], not on)
				UI.selected(pair[1], on))
			b.custom_minimum_size.x = b.get_combined_minimum_size().x + 24.0 + UI.S2  # room for the tick: nothing moves
			UI.selected(b, on == Learn.on(args))
			pair.append(b)
			mode_row.add_child(b)
	var ring: Array[Control] = []  # up / down walk the left column, then the right one, and round again
	for b: Control in left.find_children("*", "Button", true, false) + right.find_children("*", "HSlider", true, false) + right.find_children("*", "Button", false, false):
		ring.append(b)
		if b is Button:
			(b as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := Panel.new()   # the sheet's paper lets 3% through: enough to read the HUD in it
	var solid := UI.box(UI.PAPER_LIGHT, UI.PAPER_LIGHT, UI.R_S, 0, 0)
	solid.set_expand_margin_all(8.0)
	back.add_theme_stylebox_override("panel", solid)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.add_child(back)
	pn.add_child(vb)
	c.add_child(pn)
	m.z_index = MODAL_Z  # above the HUD texts, which sit on z 1 so they batch
	ui.add_child(m)
	for i in ring.size():
		ring[i].focus_neighbor_bottom = ring[i].get_path_to(ring[(i + 1) % ring.size()])
		ring[i].focus_neighbor_top = ring[i].get_path_to(ring[i - 1])
	if not pair.is_empty():  # one more stop below the columns; left / right walk along the two blocks
		pair[0].focus_neighbor_right = pair[0].get_path_to(pair[1])
		pair[1].focus_neighbor_left = pair[1].get_path_to(pair[0])
		for b: Button in pair:
			b.focus_neighbor_top = b.get_path_to(ring[-1])
			b.focus_neighbor_bottom = b.get_path_to(ring[0])
		ring[-1].focus_neighbor_bottom = ring[-1].get_path_to(pair[0])
		ring[0].focus_neighbor_top = ring[0].get_path_to(pair[0])
	modal = m
	_pause_menu = m
	resume_btn.grab_focus()  # without a focused button a gamepad cannot move in the menu
	dim.modulate.a = 0.0
	dim.create_tween().set_ignore_time_scale(true).tween_property(dim, "modulate:a", 1.0, 0.12)
	UI.enter(pn)
	if pn.has_meta("fx_tw"):  # a hit-stop may be running, and the sheet rises slower than a card does
		(pn.get_meta("fx_tw") as Tween).set_ignore_time_scale(true).set_speed_scale(UI.T_BASE / UI.T_SLOW)


## Leaving takes two presses: the first only asks (red edge, warning mark) and is forgotten when the focus moves on.
func _pause_leave_button(m: Control) -> Button:
	var b := UI.quiet(UI.button_icon("map", Loc.t("pause_quit"), func(): pass))
	var icon := b.icon
	var warn := Access.mark("warn", 28)
	warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, UI.S4)
	warn.visible = false
	b.add_child(warn)
	b.pressed.connect(func():
		if b.get_meta("sure", false):
			m.queue_free()
			modal = null
			if endless:
				_end_run(false)  # leaving keeps the merit and the record
			elif short:
				Fx.goto(str(args.get("back", "menu")))
			else:
				Fx.goto("timeline")
			return
		b.set_meta("sure", true)  # no silent loss of a battle
		b.text = Loc.t("pause_confirm")
		b.icon = null
		warn.visible = true
		var face := UI.box(UI.PAPER_LIGHT, UI.RED, UI.R_L, 4, 10)
		face.content_margin_left = 16.0 + warn.custom_minimum_size.x + (UI.S2 if warn.custom_minimum_size.x > 0.0 else 0)
		for s: String in ["normal", "hover"]:
			b.add_theme_stylebox_override(s, face))
	b.focus_exited.connect(func():
		if not b.get_meta("sure", false) or not b.is_inside_tree():
			return
		b.set_meta("sure", false)
		b.text = Loc.t("pause_quit")
		b.icon = icon
		warn.visible = false
		UI.quiet(b))
	return b


## Sound without leaving the battle: name, slider, percent. The effects slider plays one sample when it comes to rest.
func _pause_slider(text: String, key: String, k: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var sn := UI.label(text, 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	sn.custom_minimum_size = Vector2(96 * k, 0)
	sn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sn)
	var hs := HSlider.new()
	hs.max_value = 1.0
	hs.step = 0.05
	hs.value = float(Save.get_v(key, 0.5))
	hs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hs.custom_minimum_size = Vector2(0, 56)
	row.add_child(hs)
	var pct := UI.label("%d%%" % roundi(hs.value * 100.0), 20, UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false)
	pct.custom_minimum_size = Vector2(56 * k, 0)
	pct.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pct)
	var rest := Timer.new()
	rest.one_shot = true
	rest.wait_time = 0.25
	rest.ignore_time_scale = true
	row.add_child(rest)
	if key == "sfx":
		rest.timeout.connect(func(): Sfx.play("good", 0.7))
	hs.value_changed.connect(func(v: float):
		Save.set_v(key, v)
		Sfx.refresh_volume()
		pct.text = "%d%%" % roundi(v * 100.0)
		rest.start())  # restarts while the coin still moves
	return row


## How to play, always in view: the keys as bound now (or the gamepad's buttons); on touch the practice sentences.
func _pause_controls() -> PanelContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UI.S2)
	box.add_child(UI.label(Loc.t("pause_help"), UI.T_CAPTION, UI.INK_SOFT))
	if hud_touchy:
		for key: String in ["tut_move_t", "tut_attack_t", "tut_dash_t"]:
			var line := Loc.t(key)   # the long sentences live here only: the practice itself shows a verb
			line = line.substr(line.find(": ") + 2)  # without "Practice 1/3:" and the count of swings left
			if line.contains("{n}"):
				line = line.get_slice(". ", 0) + "."
			box.add_child(UI.label(line.left(1).to_upper() + line.substr(1), UI.T_CAPTION))
		return UI.well(box)
	var data: Dictionary = Keymap.load_saved()
	var face := UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_S, 2, 0)
	face.content_margin_left = 9.0
	face.content_margin_right = 9.0
	var moves := Loc.pick({"vi": "Di chuyển", "en": "Move"})
	var hits := Loc.pick({"vi": "Đánh (hoặc chuột trái)", "en": "Attack (or left mouse)"})
	if pad_last:
		moves = Keymap.text("km_pad_stick")
		hits = Keymap.act_label("attack")
	for line: Array in [[["move_up", "move_left", "move_down", "move_right"], moves], [["attack"], hits], [["dash"], Keymap.act_label("dash")], [["special"], Keymap.act_label("special")]]:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 4)
		for a: String in line[0]:
			var key := ""
			if pad_last:
				var btn := Keymap.pad_of(data, a)
				key = Keymap.pad_name(btn) if btn >= 0 else ""
			else:
				var code := Keymap.key_of(data, a, 0)
				if code == 0:
					code = Keymap.key_of(data, a, 1)
				if code != 0:
					key = str({KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→"}.get(code, Keymap.key_name(code)))
			if key == "" and pad_last and a == "special":
				key = "RT"
			if key == "":
				continue
			var chip := PanelContainer.new()
			chip.custom_minimum_size = Vector2(32, 32)
			chip.add_theme_stylebox_override("panel", face)
			var l := UI.label(key, UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
			l.add_theme_font_override("font", UI.FONT_STRONG)
			chip.add_child(l)
			row.add_child(chip)
		var what := UI.label(str(line[1]), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(what)
		box.add_child(row)
	return UI.well(box)


func _open_quiz() -> void:
	var qs: Array = Data.questions_for(str(ep["id"]))
	if not learn:
		if not qs.is_empty():
			var g: Dictionary = Learn.wave_gift()
			player.hp = minf(player.max_hp, player.hp + float(g["hp"]))
			run_merit += int(g["merit"])
			_owe(int(g["hp"]), int(g["merit"]))
		_open_upgrades()
		return
	var qlog: Array = Save.get_v("qlog", [])
	var seen: Array = qlog.map(func(x): return x["q"])
	var last_ok := {}
	for x in qlog:
		last_ok[x["q"]] = x["ok"]
	var missed := qs.filter(func(q): return last_ok.has(q["id"]) and not last_ok[q["id"]])
	var pool := qs.filter(func(q): return not seen.has(q["id"]))
	if not missed.is_empty() and (pool.is_empty() or randf() < 0.5):
		pool = missed  # spaced repetition: revisit what the learner got wrong
	if pool.is_empty():
		pool = qs
	if pool.is_empty():
		_open_upgrades()
		return
	var q: Dictionary = pool[randi() % pool.size()]
	var panel: Control = load("res://src/ui/quiz_panel.gd").new()
	panel.set("question", q)
	panel.set("title_key", "quiz_tide_title" if str(ep["id"]) == "ep11_bachdang938" else "quiz_su_title")
	panel.set("npc", "ong_thay" if str(ep["id"]) == "ep11_bachdang938" else "ong_su")
	panel.connect("answered", func(ok: bool):
		quiz_total += 1
		if ok:
			quiz_right += 1
			player.hp = minf(player.max_hp, player.hp + 25.0)
			run_merit += 10
			_owe(25, 10)
		else:
			missed_q.append(str(q["id"]))
		Save.record_quiz(str(ep["id"]), str(q["id"]), ok))
	panel.connect("closed", func():
		panel.queue_free()
		modal = null
		_open_upgrades())
	panel.z_index = MODAL_Z
	_cover_hud(true)
	ui.add_child(panel)
	modal = panel
	if bot:
		get_tree().create_timer(0.4).timeout.connect(func():
			panel._pick(int(q["answer"]) if _bot_knows() else (int(q["answer"]) + 1) % (q["choices"] as Array).size())
			get_tree().create_timer(0.3).timeout.connect(func(): panel.closed.emit()))


## Bot / QA: --quiz-right=0.6 answers that share of the quizzes right, as learn.gd assumes; without it, all of them.
func _bot_knows() -> bool:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--quiz-right="):
			return randf() < float(str(a).get_slice("=", 1))
	return true


func _open_upgrades() -> void:
	var panel: Control = load("res://src/ui/upgrade_panel.gd").new()
	# only cards that fit this period and this kind of battle (see eras.gd)
	var group: String = Eras.group_of(str(ep["id"]))
	var pool: Array = Data.upgrades.filter(func(u): return (not taken.has(u["id"]) or u.get("repeat", false)) and Eras.card_fits(u, group, tide_mode, land, bool(WEAPONS[weapon]["melee"])))
	var ctx := {"group": group, "tide": tide_mode, "land": land, "melee": bool(WEAPONS[weapon]["melee"]), "weapon": weapon, "rare": rare_next}
	rare_next = false
	var choices: Array = []
	if boons != null and boons.has_method("offer"):
		choices = boons.offer(pool.duplicate(), taken, ctx)
	else:
		var mixed := pool.duplicate()
		mixed.shuffle()
		choices = mixed.slice(0, 3)
	panel.set("choices", choices)
	panel.set("touchy", hud_touchy)
	panel.set("ask_risk", _risk_allowed())
	panel.set("bold_merit", BOLD_MERIT)
	panel.connect("picked", func(u: Dictionary):
		bold = bool(panel.get("bold"))  # bots emit "picked" directly: they stay steady
		_apply_upgrade(u)
		panel.queue_free()
		modal = null
		_begin_cycle())
	panel.z_index = MODAL_Z
	_cover_hud(true)
	_boon("decorate_panel", null, [panel, pool, taken, ctx])
	ui.add_child(panel)
	modal = panel
	state = "choice"
	if bot and not (panel.get("choices") as Array).is_empty():
		get_tree().create_timer(0.4).timeout.connect(func(): panel.picked.emit((panel.get("choices") as Array)[0]))


## Steady or bold is asked only when an ordinary wave follows: never in short, boss-only or mutator runs, the first
## battle, or before the boss.
func _risk_allowed() -> bool:
	if boons == null or mut != null or short or boss_only or (_first_battle() and not endless):
		return false
	var waves: Array = mode.get("waves", [])
	return not waves.is_empty() and (endless or cycle < mini(cycles, waves.size()))


func _apply_upgrade(u: Dictionary) -> void:
	taken.append(u["id"])
	for k in u.get("add", {}):
		mods[k] = mods[k] + u["add"][k]
	for k in u.get("mul", {}):
		mods[k] = float(mods[k]) * float(u["mul"][k])
	for k in u.get("set", {}):
		mods[k] = u["set"][k]
	if u.has("heal"):
		player.hp = minf(player.max_hp, player.hp + float(u["heal"]))
	if u["add"].has("maxhp") if u.has("add") else false:
		player.max_hp = _max_hp()
		player.hp += float(u["add"]["maxhp"])
	_boon("on_take", null, [u])
	stakes_left = mini(stakes_left + int(u.get("stakes", 0)), _stake_cap())
	if u.has("codex"):
		Save.unlock_codex(str(u["codex"]))
	Sfx.play("upgrade")


func _end_run(win: bool) -> void:
	if state == "end":
		return
	if bot:
		if drops != null:
			print("BOT drops ", drops.stats())
		print("BOT best_combo=", best_combo)
		print("BOT specials=%d perfect=%d" % [specials, perfect_dodges])
		print("BOT hp=%d target=%d" % [int(player.hp), int(target.hp) if target else -1])
		print("BOT END win=%s kills=%d stuck_kills=%d merit=%d t=%.0f" % [win, kills, stuck_kills, run_merit, time_total])
		if OS.get_cmdline_user_args().has("--botquit"):  # QA scripts: no need to wait for a timeout
			get_tree().create_timer(1.0, true, false, true).timeout.connect(get_tree().quit)  # bound to the tree: survives this node
	state = "end"
	_seal_t = 0.0
	if zero_in != null:
		zero_in.clear()   # no circle left under the results
	if win and boss_dead:   # the line of his fate stays readable; his plate is leaving by itself
		hudfx.set_low(false)
	else:
		hudfx.hide_all()
	Engine.time_scale = Fx.base_ts
	if _card_panel != null:  # a rule can end the battle right after a wave
		_card_panel.queue_free()
		_card_panel = null
		modal = null
	if mut != null:  # mutator challenge: own score and results, the campaign (done, stars, merit) is left alone
		mut.on_end(win)
		return
	if boss_only:  # boss duel / chain: own best times, the campaign is left alone
		_end_boss_only(win)
		return
	if endless:
		_end_endless()
		return
	if short:
		_end_short(win)
		return
	_adapt_record(win)
	bonus = win and side != null and side.has_method("done") and bool(side.done())
	var third := {"quiz_right": quiz_right, "quiz_total": quiz_total, "bonus": bonus, "best_combo": best_combo, "learn": not plain_waves and Learn.on(args)}
	var stars := 0
	if win:
		stars = 1
		if player.hp >= player.max_hp * 0.5:
			stars += 1
		if Goals.third_star(third):  # a battle fought partly in each mode may earn it either way
			stars += 1
		if not trial:   # else the next lesson would open before the ones leading up to it
			Save.set_v("wins", int(Save.get_v("wins", 0)) + 1)
			Save.mark_done(str(ep["id"]), stars)
	else:
		Save.set_v("deaths", int(Save.get_v("deaths", 0)) + 1)
	Journal.touch("battle")  # a lost battle is still a day of learning
	Save.set_v("kills", int(Save.get_v("kills", 0)) + kills)
	if bonus:
		run_merit += 15
	var gain := int(round(float(run_merit) * (1.0 if win else 0.6)))
	var dfc_bonus := Diff.merit_gain(gain, diff) - gain  # hard / hero: small extra merit, never a reduction
	gain += dfc_bonus
	Save.add_merit(gain)
	Save.save()
	Sfx.play("win" if win else "lose")
	Music.prewarm(["win" if win else "lose"])
	_warm_list = Warmup.RESULTS.duplicate()   # in the moment before the screen changes
	if dfc_bonus > 0 and not bot:
		_gain("coin", dfc_bonus, hud_merit)
	var res := {"difficulty": diff, "episode": ep["id"], "win": win, "stars": stars, "merit": gain, "kills": kills, "stuck_kills": stuck_kills,
		"quiz_right": quiz_right, "quiz_total": quiz_total, "time": int(time_total), "upgrades": taken, "scrolls": scrolls_read, "missed": missed_q,
		"hp_frac": clampf(player.hp / maxf(player.max_hp, 1.0), 0.0, 1.0), "cause": "" if win else _lose_cause(),
		"boss_hp_frac": _boss_hp_frac(), "best_combo": best_combo, "perfect_dodges": perfect_dodges, "coop": coop != null,
		"helper": helper, "bonus": bonus, "side": (side.title() if side != null and side.has_method("title") else ""), "formation": briefing_choice,
		"learn": Learn.on(args), "third": Goals.third_star(third), "facts_kept": facts_kept}
	if args.has("view"):
		res["view"] = args["view"]   # "again" on the results opens the same picture
	if trial:
		res["trial"] = true
	if bot:
		print("BOT bonus=%s side=%s" % [bonus, res["side"]])
	var go := func():
		if trial:   # no closing story: its opening has not been told
			Fx.goto("results", res)
		else:
			Learn.finish(res, args)
	if win and bool(_boss_q("hold_end", false, [go])):
		return  # the boss module holds the moment and calls go() itself
	get_tree().create_timer(1.6).timeout.connect(go)


## Why a battle was lost, for the results screen: "hero", "target", "line", "rule" or "" (left on purpose).
func _lose_cause() -> String:
	if player.hp <= 0.0:
		return "hero"
	if target != null and target.hp <= 0.0:
		return "target"
	if line_rule and line_hp <= 0:
		return "line"
	return "rule" if rule != null else ""


## Health fraction the boss had left; -1 when it never appeared.
func _boss_hp_frac() -> float:
	if boss != null and is_instance_valid(boss):
		return clampf(boss.hp / maxf(boss.max_hp, 1.0), 0.0, 1.0)
	if boss_dead:
		return 0.0
	return boss_frac_left if boss_seen else -1.0


## Boss duel ("Đấu trường thủ lĩnh", src/ui/boss_rush.gd): args.boss_only, optional args.chain (episode ids),
## args.chain_i (index), args.carry_hp (hero health fraction kept between bosses), args.chain_t (seconds so far).
func _end_boss_only(win: bool) -> void:
	var t := float(args.get("chain_t", 0.0)) + time_total
	var chain: Array = args.get("chain", []) if args.get("chain", []) is Array else []
	var ci := int(args.get("chain_i", 0))
	if bot:
		return
	Save.set_v("kills", int(Save.get_v("kills", 0)) + kills)
	get_tree().create_timer(1.6).timeout.connect(func():
		if win and ci + 1 < chain.size():
			var nxt := args.duplicate()
			nxt["episode"] = chain[ci + 1]
			nxt["chain_i"] = ci + 1
			nxt["chain_t"] = t
			nxt["carry_hp"] = clampf(player.hp / player.max_hp, 0.0, 1.0)
			Fx.goto("run", nxt)
		else:
			var rec_id := "chain" if chain.size() > 0 else str(ep["id"])
			Fx.goto("boss_rush", {"result": BossRush.finish(rec_id, win, t, diff), "back": str(args.get("br_back", "explore")), "episode": str(ep["id"])}))


func _end_endless() -> void:
	var key: String = Eras.dynasty_key(ep)
	var new_best: bool = Eras.record_wave(key, cycle)
	Save.set_v("kills", int(Save.get_v("kills", 0)) + kills)
	Save.add_merit(run_merit)
	Save.save()
	Sfx.play("win" if new_best else "lose")
	if bot:
		print("BOT END endless waves=%d kills=%d merit=%d best=%d new=%s t=%.0f" % [cycle, kills, run_merit, Eras.best_wave(key), new_best, time_total])
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(620, 0)
	vb.add_child(UI.label(Loc.t("endless_over"), 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("endless_result") % [cycle, kills, run_merit], 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var best_text: String = Loc.t("endless_new_best") if new_best else Loc.t("endless_best") % Eras.best_wave(key)
	vb.add_child(UI.label(best_text, 24, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	var again := {"episode": ep["id"], "endless": true}
	vb.add_child(UI.button(Loc.t("endless_again"), func(): Fx.goto("run", again)))
	vb.add_child(UI.button(Loc.t("endless_back"), func(): Fx.goto("endless")))
	var pn := UI.panel()
	pn.add_child(vb)
	c.add_child(pn)
	m.z_index = MODAL_Z  # above the HUD texts, which sit on z 1 so they batch
	ui.add_child(m)
	modal = m


# ---------------------------------------------------------------- short battle ("trận ngắn")
## One wave, merit only: no stars, no "done" flag, no wins/deaths count. Returns to args.back (default "menu").
func _end_short(win: bool) -> void:
	var gain := int(round(float(run_merit) * (1.0 if win else 0.6)))
	Save.set_v("kills", int(Save.get_v("kills", 0)) + kills)
	Save.add_merit(gain)
	Save.save()
	Sfx.play("win" if win else "lose")
	if bot:
		print("BOT END short win=%s kills=%d merit=%d t=%.0f" % [win, kills, gain, time_total])
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(620, 0)
	vb.add_child(UI.label(Loc.t("short_win_title") if win else Loc.t("short_lose_title"), 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("short_result") % [kills, gain], 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var back := str(args.get("back", "menu"))
	vb.add_child(UI.primary(UI.button(Loc.t("short_back"), func(): Fx.goto(back))))
	var pn := UI.panel()
	pn.add_child(vb)
	c.add_child(pn)
	m.z_index = MODAL_Z  # above the HUD texts, which sit on z 1 so they batch
	ui.add_child(m)
	modal = m


# ---------------------------------------------------------------- adaptive help ("Ông Sử cho thêm gợi ý")
## Save key "adapt": {episode_id: {"losses": consecutive losses, "helped": runs played with the help, "last_helped": bool}}.
## Rule-based and on-device. The help is only ever offered (never silent), can be turned off in the pause menu,
## and does not touch the star / merit rules (same as the existing "assist" setting); results show that it was on.
func _adapt_entry() -> Dictionary:
	var a: Variant = Save.get_v("adapt", {})
	if a is Dictionary and (a as Dictionary).get(str(ep["id"]), null) is Dictionary:
		return (a as Dictionary)[str(ep["id"])]
	return {}


func _adapt_setup() -> void:
	if short or endless or assist or boss_only:
		return
	if bot:
		if OS.get_cmdline_user_args().has("--helper"):  # test hook: play the bot with the help on
			helper = true
			helper_avail = true
		return
	helper_avail = int(_adapt_entry().get("losses", 0)) >= 2


func _adapt_record(win: bool) -> void:
	if bot and not OS.get_cmdline_user_args().has("--adapt-record"):
		return  # bot runs must not touch the real save's adaptive state
	var a: Dictionary = Save.get_v("adapt", {}) if Save.get_v("adapt", {}) is Dictionary else {}
	var id := str(ep["id"])
	var e: Dictionary = a.get(id, {}) if a.get(id, {}) is Dictionary else {}
	e["losses"] = 0 if win else int(e.get("losses", 0)) + 1
	e["last_helped"] = helper
	if helper:
		e["helped"] = int(e.get("helped", 0)) + 1
	a[id] = e
	Save.set_v("adapt", a)


func _open_helper_offer() -> void:
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(640, 0)
	var pic := UI.tex_rect("p_ong_su", TextureRect.EXPAND_IGNORE_SIZE, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	pic.custom_minimum_size = Vector2(0, 150)
	vb.add_child(pic)
	vb.add_child(UI.label(Loc.t("helper_offer_title"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("helper_offer_text"), 21, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var choose := func(on: bool):
		helper = on
		m.queue_free()
		modal = null
		_start_intro()
	vb.add_child(UI.primary(UI.button(Loc.t("helper_yes"), func(): choose.call(true))))
	vb.add_child(UI.button(Loc.t("helper_no"), func(): choose.call(false)))
	var pn := UI.panel()
	pn.add_child(vb)
	c.add_child(pn)
	m.z_index = MODAL_Z  # above the HUD texts, which sit on z 1 so they batch
	ui.add_child(m)
	modal = m


## While the help is on: one of the episode's tips at the start of each wave when it is short; the long ones wait under
## "How to fight" on the pause screen, and the first wave says so.
func _helper_hint() -> void:
	var tips: Array = ep.get("tips", [])
	if tips.is_empty() or bot:
		return
	var tip := Loc.pick(tips[cycle % tips.size()])
	if Say.words(tip) > Say.MAX_WORDS:
		if _first.has("ps_helper"):
			return
		_first["ps_helper"] = true
		tip = Loc.t("ps_helper")
	Fx.main.toast(tip, UI.INDIGO)


# ---------------------------------------------------------------- records: read after the wave, or again from pause
## The full text of these codex cards, scrollable.
func _card_list(ids: Array, font_size: int) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(700, 360)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 10)
	sc.add_child(lv)
	for id in ids:
		var cd: Dictionary = Data.codex.get(str(id), {})
		if cd.is_empty():
			continue
		var rt := UI.rich("[b]" + Loc.pick(cd.get("title", "")) + "[/b]  " + UI.kind_badge(str(cd.get("kind", "true"))) + "\n" + Loc.pick(cd.get("body", "")), font_size)
		rt.custom_minimum_size = Vector2(660, 0)
		rt.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger dragged over the text scrolls
		lv.add_child(rt)
	if lv.get_child_count() == 0:
		lv.add_child(UI.label(Loc.t("review_cards_none"), 21, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	return sc


## The wave is over: one card, its name, its label and its first sentence; "Read more" opens the rest. Other records and
## notes of this wave wait for the next pause, the pause screen or the results.
func _open_held_cards() -> void:
	state = "card"
	_cover_hud(true)
	var title := Loc.t("learn_facts")
	var badge := ""
	var full := ""
	var written := ""   # a long record has its own short text, 40 words at most
	var pic := "flag"
	if not held_cards.is_empty():
		var cd: Dictionary = Data.codex.get(held_cards[0], {})
		title = Loc.pick(cd.get("title", ""))
		badge = UI.kind_badge(str(cd.get("kind", "true")))
		full = Loc.pick(cd.get("body", ""))
		written = Loc.pick(cd.get("short", ""))
		pic = "scroll"
	else:
		full = _facts_new.pop_front()
		written = _facts_card.get(full, "")
	held_cards.clear()
	var short_text := written if written != "" else ShortText.brief(full)
	var m := Control.new()
	UI.full(m)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UI.full(dim)
	m.add_child(dim)
	var c := CenterContainer.new()
	UI.full(c)
	m.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var mark := HudSkin.picture(pic, 56.0)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(mark)
	vb.add_child(UI.label(title, 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var px := 26 if hud_touchy else 23
	var body := UI.rich("", px)
	body.custom_minimum_size = Vector2(600, 0)
	body.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger dragged over the text scrolls
	var show_text := func(text: String, centred: bool):
		body.text = ("[center]" + badge + "[/center]\n" if badge != "" else "") + ("[center]" + text + "[/center]" if centred else text)
	show_text.call(short_text, short_text.length() < 100)   # a sentence sits under its title; a paragraph starts at the left
	_card_scroll = ScrollContainer.new()
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_scroll.custom_minimum_size = Vector2(620, 0)
	_card_scroll.add_child(body)
	vb.add_child(_card_scroll)
	var fit := func():   # as tall as the text, up to what the screen holds
		_card_scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y + 4.0, 330.0)
	body.minimum_size_changed.connect(fit)
	fit.call()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S4)
	vb.add_child(row)
	var ok := UI.primary(UI.button(Loc.t("btn_continue"), func():
		if _card_panel != m:
			return
		_card_panel = null
		modal = null
		m.queue_free()
		_after_wave(), Vector2(240, 56)))
	if short_text != full:
		var more := UI.button(Loc.t("learn_read_more"), func(): pass, Vector2(180, 56))
		more.pressed.connect(func():
			show_text.call(full, false)
			more.hide()
			ok.grab_focus())
		row.add_child(more)
	row.add_child(ok)
	var pn := UI.panel()
	pn.add_child(vb)
	c.add_child(pn)
	m.z_index = MODAL_Z
	ui.add_child(m)
	HudSkin.flush()
	modal = m
	_card_panel = m
	# Space is also the dash key: the button takes the focus only after a moment, so a late dash cannot close it
	get_tree().create_timer(0.6, true, false, true).timeout.connect(func():
		if _card_panel == m:
			ok.grab_focus())


# ---------------------------------------------------------------- pause: review cards picked up this run
func _open_card_review(pause_panel: Control) -> void:
	var list := _card_list(scrolls_read, 19)
	if not facts_kept.is_empty():
		var lv := list.get_child(0)
		if scrolls_read.is_empty():
			lv.get_child(0).free()   # "no cards yet": there is something to read after all
		lv.add_child(UI.heading(Loc.t("learn_facts"), UI.T_H3))
		_paragraphs(lv, facts_kept, 19)
	_open_sheet(pause_panel, Loc.t("ps_notes"), list)


## What the short words and pictures of the fight stand for: the goals on the plate now, then every longer tip.
func _open_how(pause_panel: Control) -> void:
	var list := _card_list([], 19)
	var lv := list.get_child(0)
	lv.get_child(0).free()
	var said: Array[String] = [_objective()]
	if hud_info.tooltip_text != "":
		said.append(hud_info.tooltip_text)
	if army != null:   # the three pictures under the goals
		var names: Array[String] = []
		for cmd: String in ["follow", "hold", "charge"]:
			names.append("%d %s" % [names.size() + 1, Loc.t("cmd_" + cmd)])
		said.append(" · ".join(names))
	var sfx := "_t" if hud_touchy else ""
	if tide_mode:
		for key in ["tide_how_prep" + sfx, "hint_rise", "hint_high", "hint_ebb"]:
			said.append(Loc.t(key))
	if line_rule:
		said.append(Loc.t("line_intro_long"))
	if helper:
		for tip: Variant in ep.get("tips", []):
			said.append(Loc.pick(tip))
	said.append(Loc.t("cmb_tip_special_long" + sfx))
	for role in ["shield", "charger"]:
		if Save.d["seen"].has("tip_foe_" + role):
			said.append(Loc.t("foe_tip_%s_long" % role))
	if coach != null and coach.has_method("how_to_fight"):
		said.append_array(coach.how_to_fight())
	said.append(Loc.t("ps_design"))
	_paragraphs(lv, said, 19)
	_open_sheet(pause_panel, Loc.t("ps_how"), list)


func _paragraphs(to: Node, texts: Array[String], font_size: int) -> void:
	for text in texts:
		var l := UI.label(text, font_size)
		l.custom_minimum_size = Vector2(660, 0)
		to.add_child(l)


## A page over the pause menu: a title, a list to scroll, and the way back.
func _open_sheet(pause_panel: Control, title: String, list: ScrollContainer) -> void:
	var resume := _pause_back
	var opener := get_viewport().gui_get_focus_owner()
	pause_panel.visible = false
	var pn := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size = Vector2(700, 0)
	vb.add_child(UI.label(title, 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	_card_scroll = list
	vb.add_child(_card_scroll)
	pn.add_child(vb)
	var holder := pause_panel.get_parent()
	var back := func():
		pn.get_parent().queue_free()
		pause_panel.visible = true
		_pause_back = resume
		if is_instance_valid(opener):
			opener.grab_focus()
	_pause_back = back  # Esc / B goes back to the menu, not straight into the fight
	var back_btn := UI.button(Loc.t("review_cards_back"), back)
	vb.add_child(back_btn)
	var cc := CenterContainer.new()
	UI.full(cc)
	cc.add_child(pn)
	holder.get_parent().add_child(cc)
	back_btn.grab_focus()
