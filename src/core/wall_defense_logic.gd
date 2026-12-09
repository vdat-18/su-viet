extends RefCounted
## "Giữ thành" (hold the wall): lane tower-defence. Pure logic, no nodes, so it can be tested headless with bots.
## Board: LANES x COLS. Enemies walk from the right edge (x = COLS) to the wall at x = 0; one that reaches it
## costs wall health. Units sit on cells; every unit except the stake blocks the lane and gets attacked.
## One instance = one battle: setup(stage, mode, seed), then step() 15 times a second.
## Data: src/data/wall_defense.json (stages, history text; AI draft, check: true).
## Save keys: wd_stars {stage id: 0-3}, wd_best {stage id: score}, wd_mode ("easy" / "normal").

const PATH := "res://src/data/wall_defense.json"
const LANES := 5
const COLS := 9
const HZ := 15
const DT := 1.0 / 15.0
const WALL_MAX := 10
const MAX_ENEMIES := 24   # alive at once; with at most 45 units and MAX_FX shots the screen holds ~80 things
const MAX_FX := 10
const SELL_BACK := 0.75
const MODES: Array[String] = ["easy", "normal"]
const FIRST_WAVE_AT := 7.0
const WAVE_GAP := 12.0
const SPAWN_GAP := 0.9
const MAX_SECONDS := 900.0  # a safety net: a battle never runs longer (the bots finish in 2-3 minutes)

## Units (order = palette order). range is in cells from the unit's own cell; the stake is a trap (hp = uses).
const UNIT_ORDER: Array[String] = ["stake", "spear", "archer", "crossbow", "elephant"]
const UNITS := {
	"stake": {"cost": 25, "hp": 6.0, "dmg": 18.0, "cd": 0.5, "range": 0.0, "trap": true},
	"spear": {"cost": 50, "hp": 200.0, "dmg": 14.0, "cd": 0.7, "range": 1.0},
	"archer": {"cost": 75, "hp": 80.0, "dmg": 12.0, "cd": 1.0, "range": 4.5, "ranged": true},
	"crossbow": {"cost": 125, "hp": 90.0, "dmg": 8.0, "cd": 0.3, "range": 6.0, "ranged": true, "pierce": true},
	"elephant": {"cost": 150, "hp": 620.0, "dmg": 34.0, "cd": 0.9, "range": 0.9},
}
## Enemies: hp, speed (cells per second), dmg per hit and hit gap (s) against units, bounty (lương), points (wave
## budget), wall (health lost on reaching the wall). A shield takes half damage from non-piercing shots.
const ENEMIES := {
	"foot": {"hp": 60.0, "speed": 0.28, "dmg": 6.0, "cd": 1.0, "bounty": 8, "pts": 1, "wall": 1},
	"shield": {"hp": 130.0, "speed": 0.22, "dmg": 6.0, "cd": 1.0, "bounty": 12, "pts": 2, "wall": 1, "shield": true},
	"cav": {"hp": 80.0, "speed": 0.55, "dmg": 8.0, "cd": 1.0, "bounty": 12, "pts": 2, "wall": 1},
	"siege": {"hp": 240.0, "speed": 0.17, "dmg": 30.0, "cd": 1.5, "bounty": 25, "pts": 4, "wall": 2},
	"boss": {"hp": 700.0, "speed": 0.18, "dmg": 20.0, "cd": 1.0, "bounty": 100, "pts": 10, "wall": 3},
}
## Per mode: enemy hp / speed / wave size multipliers, lương per second and starting lương.
const MODE := {
	"easy": {"hp": 0.7, "speed": 0.9, "size": 0.75, "income": 6.0, "start": 190.0},
	"normal": {"hp": 1.0, "speed": 1.0, "size": 1.0, "income": 4.5, "start": 150.0},
}

static var _data: Dictionary = {}
static var _ud: Dictionary = {}   # UNITS with every flag present (faster lookups)
static var _ed: Dictionary = {}

# ---- battle state -------------------------------------------------------------------------------------
var stage_idx := 0
var mode := "normal"
var seed_v := 0
var time := 0.0
var luong := 0.0
var wall := WALL_MAX
var kills := 0
var state := "play"       # play / won / lost
var u_type: Array = []    # per cell (lane * COLS + col): unit id or ""
var u_hp: Array = []
var u_cd: Array = []
var enemies: Array = []   # Dictionary: type, lane, x, hp, max, cd, spd, mult
var fx: Array = []        # shots for drawing: [lane, x0, x1, ttl]
var events: Array = []    # strings for the screen's sounds: shoot, hit, hurt, kill, breach, fall, win, lose
var spawns: Array = []    # [time, type, lane, wave]
var spawn_i := 0
var waves := 0
var avail: Array = []
var _hp_mult := 1.0
var _spd_mult := 1.0
var _income := 4.5
var _rng := RandomNumberGenerator.new()


# ---- data ---------------------------------------------------------------------------------------------

static func data() -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if d is Dictionary else {}
	return _data


static func stages() -> Array:
	return data().get("stages", [])


static func stage_count() -> int:
	return stages().size()


static func stage(i: int) -> Dictionary:
	var s := stages()
	return s[i] if i >= 0 and i < s.size() else {}


static func stage_id(i: int) -> String:
	return str(stage(i).get("id", ""))


static func cost(type: String) -> int:
	return int(UNITS[type]["cost"])


static func stars_for(wall_left: int) -> int:
	if wall_left >= 9:
		return 3
	if wall_left >= 6:
		return 2
	return 1 if wall_left >= 1 else 0


# ---- setup --------------------------------------------------------------------------------------------

static func _defs() -> void:
	if not _ud.is_empty():
		return
	for k: String in UNITS:
		var d: Dictionary = (UNITS[k] as Dictionary).duplicate()
		for f: String in ["trap", "ranged", "pierce"]:
			if not d.has(f):
				d[f] = false
		_ud[k] = d
	for k: String in ENEMIES:
		var d: Dictionary = (ENEMIES[k] as Dictionary).duplicate()
		if not d.has("shield"):
			d["shield"] = false
		_ed[k] = d


func setup(stage_i: int, p_mode: String = "normal", p_seed: int = 1) -> void:
	_defs()
	stage_idx = clampi(stage_i, 0, maxi(stage_count() - 1, 0))
	mode = p_mode if MODE.has(p_mode) else "normal"
	seed_v = p_seed
	_rng.seed = p_seed
	var st := stage(stage_idx)
	var m: Dictionary = MODE[mode]
	_hp_mult = float(m["hp"]) * (1.0 + 0.08 * stage_idx)
	_spd_mult = float(m["speed"])
	_income = float(m["income"])
	luong = float(m["start"])
	time = 0.0
	wall = WALL_MAX
	kills = 0
	state = "play"
	u_type.clear()
	u_hp.clear()
	u_cd.clear()
	for i in LANES * COLS:
		u_type.append("")
		u_hp.append(0.0)
		u_cd.append(0.0)
	enemies.clear()
	fx.clear()
	events.clear()
	avail = []
	for u in st.get("units", UNIT_ORDER):
		avail.append(str(u))
	_make_spawns(st, float(m["size"]))


func _make_spawns(st: Dictionary, size_mult: float) -> void:
	spawns.clear()
	spawn_i = 0
	waves = int(st.get("waves", 6))
	for k in waves:
		var start := FIRST_WAVE_AT + k * WAVE_GAP
		var budget := (float(st.get("b0", 2.0)) + float(st.get("grow", 1.2)) * k) * size_mult
		var list: Array = []
		if k == waves - 1 and bool(st.get("boss", false)):
			list.append("boss")
		var rem := budget
		var guard := 0
		while rem >= 1.0 and guard < 40:
			guard += 1
			var t := _pick(st, k)
			var pts := float(ENEMIES[t]["pts"])
			if pts > rem:
				t = "foot"
				pts = 1.0
			list.append(t)
			rem -= pts
		for i in list.size():
			spawns.append([start + i * SPAWN_GAP, list[i], _rng.randi_range(0, LANES - 1), k])


func _pick(st: Dictionary, k: int) -> String:
	var bag: Array = ["foot", "foot", "foot", "foot", "foot"]
	if k >= int(st.get("shield_from", 99)):
		bag.append_array(["shield", "shield", "shield"])
	if k >= int(st.get("cav_from", 99)):
		bag.append_array(["cav", "cav"])
	if k >= int(st.get("siege_from", 99)):
		bag.append("siege")
	return bag[_rng.randi_range(0, bag.size() - 1)]


# ---- player actions -----------------------------------------------------------------------------------

static func cell(lane: int, col: int) -> int:
	return lane * COLS + col


func unit_at(lane: int, col: int) -> String:
	return str(u_type[cell(lane, col)])


func units_count() -> int:
	var n := 0
	for t in u_type:
		if t != "":
			n += 1
	return n


## "" when the unit can be placed, else why not: state, type, cell, occupied, cost.
func can_place(type: String, lane: int, col: int) -> String:
	if state != "play":
		return "state"
	if not avail.has(type):
		return "type"
	if lane < 0 or lane >= LANES or col < 0 or col >= COLS:
		return "cell"
	if u_type[cell(lane, col)] != "":
		return "occupied"
	if luong < cost(type):
		return "cost"
	return ""


func place(type: String, lane: int, col: int) -> bool:
	if can_place(type, lane, col) != "":
		return false
	var i := cell(lane, col)
	u_type[i] = type
	u_hp[i] = float(UNITS[type]["hp"])
	u_cd[i] = 0.0
	luong -= cost(type)
	return true


func refund_of(type: String) -> int:
	return int(round(cost(type) * SELL_BACK))


## Take a unit down; returns the lương given back (0 when the cell was empty).
func remove(lane: int, col: int) -> int:
	if state != "play" or lane < 0 or lane >= LANES or col < 0 or col >= COLS:
		return 0
	var i := cell(lane, col)
	var t := str(u_type[i])
	if t == "":
		return 0
	u_type[i] = ""
	var back := refund_of(t)
	luong += back
	return back


# ---- the battle step ----------------------------------------------------------------------------------

func step() -> void:
	if state != "play":
		return
	time += DT
	luong += _income * DT
	_spawn()
	_units_act()
	_enemies_act()
	for i in range(fx.size() - 1, -1, -1):
		fx[i][3] -= DT
		if fx[i][3] <= 0.0:
			fx.remove_at(i)
	if wall <= 0:
		wall = 0
		state = "lost"
		_ev("lose")
	elif spawn_i >= spawns.size() and enemies.is_empty():
		state = "won"
		_ev("win")
	elif time > MAX_SECONDS:
		state = "lost"  # cannot happen in play (enemies always move on); a guard so a battle always ends
		_ev("lose")


func _ev(e: String) -> void:
	if events.size() < 24:
		events.append(e)


func _spawn() -> void:
	while spawn_i < spawns.size() and float(spawns[spawn_i][0]) <= time and enemies.size() < MAX_ENEMIES:
		var sp: Array = spawns[spawn_i]
		spawn_i += 1
		var def: Dictionary = ENEMIES[sp[1]]
		var mult := _hp_mult if sp[1] != "boss" else _hp_mult * 0.8
		var hp := float(def["hp"]) * mult
		enemies.append({"type": sp[1], "lane": int(sp[2]), "x": float(COLS) - 0.01, "hp": hp, "max": hp, "cd": 0.0})


func wave_now() -> int:
	if spawn_i <= 0:
		return 0
	return int(spawns[mini(spawn_i, spawns.size()) - 1][3]) + 1


func _units_act() -> void:
	var busy := [false, false, false, false, false]
	for e: Dictionary in enemies:
		busy[e["lane"]] = true
	for lane in LANES:
		var lane_busy: bool = busy[lane]
		for col in COLS:
			var i := lane * COLS + col
			var t: String = u_type[i]
			if t == "":
				continue
			var def: Dictionary = _ud[t]
			var cd: float = u_cd[i] - DT
			if cd > 0.0:
				u_cd[i] = cd
				continue
			if not lane_busy:
				u_cd[i] = 0.0
				continue
			if def["trap"]:
				_trap(i, lane, col, def)
				continue
			var tgt := _target(lane, col, def["range"])
			if tgt < 0:
				u_cd[i] = 0.0
				continue
			u_cd[i] = def["cd"]
			var e: Dictionary = enemies[tgt]
			var dmg: float = def["dmg"]
			if def["ranged"]:
				if _ed[e["type"]]["shield"] and not def["pierce"]:
					dmg *= 0.5
				if fx.size() < MAX_FX:
					fx.append([lane, col + 0.5, e["x"], 0.15])
				_ev("shoot")
			else:
				_ev("hit")
			e["hp"] = float(e["hp"]) - dmg
	# kills after everybody has fired (so order inside a tick does not matter much)
	for k in range(enemies.size() - 1, -1, -1):
		if float(enemies[k]["hp"]) <= 0.0:
			luong += int(ENEMIES[enemies[k]["type"]]["bounty"])
			kills += 1
			enemies.remove_at(k)
			_ev("kill")


func _trap(i: int, lane: int, col: int, def: Dictionary) -> void:
	var hit := false
	for e: Dictionary in enemies:
		if int(e["lane"]) == lane and int(floor(float(e["x"]))) == col:
			e["hp"] = float(e["hp"]) - float(def["dmg"])
			hit = true
	if hit:
		u_cd[i] = float(def["cd"])
		u_hp[i] = float(u_hp[i]) - 1.0
		_ev("stake")
		if float(u_hp[i]) <= 0.0:
			u_type[i] = ""
	else:
		u_cd[i] = 0.0


## Index of the nearest enemy in the lane that is at or in front of the unit and within range, or -1.
func _target(lane: int, col: int, rng: float) -> int:
	var best := -1
	var bx := 1000.0
	var lo := float(col)
	var hi := col + 0.5 + rng
	for k in enemies.size():
		var e: Dictionary = enemies[k]
		if int(e["lane"]) != lane:
			continue
		var x := float(e["x"])
		if x >= lo and x <= hi and x < bx:
			bx = x
			best = k
	return best


func _enemies_act() -> void:
	for k in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[k]
		var def: Dictionary = _ed[e["type"]]
		var lane: int = e["lane"]
		var x: float = e["x"]
		var c := clampi(int(x), 0, COLS - 1)
		var i := lane * COLS + c
		var ut: String = u_type[i]
		var is_trap := false
		if ut != "":
			is_trap = _ud[ut]["trap"]
			if not is_trap:
				# blocked: hit the unit
				var cd: float = e["cd"] - DT
				if cd <= 0.0:
					cd = def["cd"]
					u_hp[i] = float(u_hp[i]) - float(def["dmg"])
					_ev("hurt")
					if float(u_hp[i]) <= 0.0:
						u_type[i] = ""
						_ev("fall")
				e["cd"] = cd
				continue
		var sp: float = def["speed"] * _spd_mult
		if is_trap:
			sp *= 0.5   # stakes slow whoever walks over them
		x -= sp * DT
		e["x"] = x
		if x <= 0.0:
			wall -= int(def["wall"])
			enemies.remove_at(k)
			_ev("breach")


# ---- result -------------------------------------------------------------------------------------------

func score() -> int:
	return maxi(wall, 0) * 100 + kills * 10


func stars() -> int:
	return stars_for(wall) if state == "won" else 0


func finished() -> bool:
	return state != "play"


# ---- save ---------------------------------------------------------------------------------------------

static func _map(save: Object, key: String) -> Dictionary:
	var d: Variant = save.get_v(key, {})
	return d if d is Dictionary else {}


static func stars_of(save: Object, id: String) -> int:
	return int(_map(save, "wd_stars").get(id, 0))


static func best_of(save: Object, id: String) -> int:
	return int(_map(save, "wd_best").get(id, 0))


static func has_best(save: Object, id: String) -> bool:
	return _map(save, "wd_best").has(id)


static func unlocked(save: Object, i: int) -> bool:
	return i == 0 or stars_of(save, stage_id(i - 1)) >= 1


static func total_stars(save: Object) -> int:
	var n := 0
	for i in stage_count():
		n += stars_of(save, stage_id(i))
	return n


static func get_mode(save: Object) -> String:
	var m := str(save.get_v("wd_mode", "easy"))
	return m if MODE.has(m) else "easy"


static func set_mode(save: Object, m: String) -> void:
	if MODE.has(m):
		save.set_v("wd_mode", m)


## Keep the better score and star count. True when the score is a new record.
static func record(save: Object, id: String, sc: int, st: int) -> bool:
	var best := _map(save, "wd_best").duplicate()
	var stars_d := _map(save, "wd_stars").duplicate()
	var fresh := sc > int(best.get(id, 0))
	if fresh:
		best[id] = sc
		save.set_v("wd_best", best)
	if st > int(stars_d.get(id, 0)):
		stars_d[id] = st
		save.set_v("wd_stars", stars_d)
	return fresh
