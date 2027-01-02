extends RefCounted
## Everything of a battle that is neither a soldier nor the land: the flags of officers and of those who give up, the
## banner of our troops, people to be rescued, the cart of an event, the glint of a secret; the words and arrows for them;
## and the rule of the battle through its connector src/view3d/rules/<rule>.gd, if there is one.
## view3d.gd owns it:  setup(v) · cast() · still() · step(delta) ·  labels.gd calls paint(pen) ·  ground_canvas.gd calls
## wants_marks(), rule_painted(), marks(pen).  It only reads the battle.
##
## A connector (all functions optional), docs/ui/18-ban-3d.md "Viết một cảnh":
##   cast(run) -> Array            models it will use, "name/variant"
##   lay(run) -> Array             roads, streams that only the rule knows, laid on the ground: {t, pts, hw}
##   still(run) -> Array           things that never move, rows as world/field.gd props()
##   step(v, run, delta, calm)     every frame: v.put / flame / smoke / burst / glint, v.water_level, v.land_.want_day
##   marks(c, run)                 rings, arcs and lines on the ground INSTEAD of every drawing hook of the 2D rule
##   words(run) -> Array           rules_kit.word(...) ...
##   edges(run) -> Array           [{p, color}]: an arrow at the rim while p is out of the picture
##   look(run) -> Vector2          what the picture leans to while no enemy is near, or Vector2.INF
##   key(run) -> int               the marks are painted again when it changes (rules_kit.beat() while something pulses)

const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const Scenes := preload("res://src/view3d/scenes.gd")
const RULES := "res://src/view3d/rules/"
const LEAVE := 9.0           # toon.gdshader: walks off and thins out
const MODERN := 1858         # from here on other clothes

var v
var run
var link = null              # the connector, or null: then the 2D drawings of the rule lie on the ground as they are
var folk_key := "villager/0"
var _key := -1
var _amb := false
var said: Array[Rect2] = []   # where words stand in this picture, so that the next ones make way (labels.gd empties it)


func setup(view) -> void:
	v = view
	run = v.run
	link = connector(run)
	folk_key = str((v.scene["cast"] as Dictionary).get("folk", "villager/0"))


## By mode.rule, not run.rule: "line" (1077) lives in run.gd itself. Short, endless and boss-only battles have no rule.
static func connector(r):
	var name := str(r.mode.get("rule", ""))
	if name == "" and (r.tide_mode or r.land or r.target != null):   # no rule module: the scene file may name a connector for things of its own (ep17, ep23, ep27)
		name = str(Scenes.of(str(r.ep.get("id", ""))).get("rule", ""))
		return load(RULES + name + ".gd").new() if name != "" and ResourceLoader.exists(RULES + name + ".gd") else null
	if name == "" or (r.rule == null and not (name == "line" and r.line_rule)):
		return null
	var path := RULES + name + ".gd"
	return load(path).new() if ResourceLoader.exists(path) else null


func _has(f: String) -> bool:
	return link != null and link.has_method(f)


func cast() -> Array[String]:
	var out: Array[String] = []
	if run.land or not run.tide_mode:
		if run.squads != null and not run.tide_mode:
			out.append_array(["flag/1", "flag/2"])
	if run.army != null or run.events != null:
		out.append("flag/0")
	if run.side != null and str(run.side.kind) == "rescue" or run.events != null:
		for i in 2:
			out.append("%s/%d" % [folk_key.get_slice("/", 0), i])
		if not run.land:
			out.append("cart/1")
	if run.events != null and run.land:
		out.append("cart/0")
	if _has("cast"):
		for k: String in link.cast(run):
			if not out.has(k):
				out.append(k)
	return out


## Roads and the like that only the rule knows: [{"t": "road", "pts": PackedVector2Array, "hw": half width}], battle pixels.
func lay() -> Array:
	return link.lay(run) if _has("lay") else []


## Battle pixels from the hero to what the connector wants in the picture; zero = nothing.
func look() -> Vector2:
	var p: Vector2 = link.look(run) if _has("look") else Vector2.INF
	return Vector2.ZERO if p == Vector2.INF else (p - run.player.position).limit_length(500.0)


func still() -> Array:
	return link.still(run) if _has("still") else []


# ---------------------------------------------------------------- what stands there

func step(delta: float) -> void:
	if run.squads != null and not run.tide_mode:
		var bad: Color = Pal.pick("bad", Color("7a1410"))
		for sq: Dictionary in run.squads.squads:
			var off = sq["officer"]
			if off != null and is_instance_valid(off) and not run.squads._rout.has(off.get_instance_id()):
				_over(off, "flag/1", bad, 0.55)
		for r: Dictionary in run.squads._rout.values():
			if is_instance_valid(r["u"]):
				_over(r["u"], "flag/2", Color.WHITE, 0.5)
	if run.army != null and run.army.mode == "hold" and run.army._has_banner:
		v.put("flag/0", run.army._banner, 0.0, 1.2, UI.RED)
	_folk(delta)
	_event()
	if run.secrets != null and is_instance_valid(run.secrets.glint) and run.secrets.glint.visible:
		v.glint(run.secrets.spot)
	if run.boons != null:   # fire on the water, on the ground and on those it caught
		for p: Dictionary in run.boons.patches:
			v.flame(p["p"], 1.1 * clampf(float(p["t"]) * 2.0, 0.2, 1.0))
		for b: Dictionary in run.boons.burns.values():
			if is_instance_valid(b["e"]):
				v.flame(b["e"].position, 1.0, 0.7)
	if _has("step"):
		link.step(v, run, delta, v._calm)


## On a pole at his back, clear of his head.
func _over(u: Unit, key: String, tint: Color, size: float) -> void:
	var a = v.actors.get(u.get_instance_id())
	if u.fog_alpha > 0.5 and a != null and a.shown:
		v.put(key, u.position + Vector2(u.radius * 0.8, 2.0), 0.0, size, tint, Color(0, 0, 0, fposmod(u.get_instance_id() * 0.618, 1.0)), a.top * 0.55)


func _folk(_delta: float) -> void:
	if run.side == null or str(run.side.kind) != "rescue":
		return
	var m := folk_key.get_slice("/", 0)
	for i in run.side.folk.size():
		var f: Dictionary = run.side.folk[i]
		var act := 0.0
		var turn := 0.25
		if f["saved"]:
			var k := float(f["t"]) / float(run.side.GONE_T)
			if k >= 1.0:
				continue
			act = LEAVE + minf(k, 0.98)
			turn = Coords.yaw(((f["safe"] as Vector2) - (f["p"] as Vector2)).angle())
		else:   # facing us, so that the children see who waits
			turn = PI + 0.3
		var up := 0.0
		if not run.land:
			v.put("cart/1", f["p"], 0.3, 0.7)
			up = 0.5
		v.put("%s/%d" % [m, i % 2], f["p"], turn, 2.5, Color.WHITE, Color(fposmod(float(run.side._time) * 0.8 + float(f["ph"]), 1.0), act, 0.0, 0.3), up)


func _event() -> void:
	var ev = run.events
	if ev == null or str(ev.state) != "on":
		return
	match str(ev.plan["id"]):
		"cart":
			v.put("flag/0", ev.goal, 0.0, 0.9, UI.GOLD)
			v.put("cart/0" if run.land else "cart/1", ev.pos, Coords.yaw(((ev.goal as Vector2) - (ev.pos as Vector2)).angle()), 1.0, Color.WHITE, Color(fposmod(ev.pos.x * 0.01, 1.0), 1.0, 0, 0))
		"free":
			if not run.land:
				v.put("cart/1", ev.pos, 0.3, 0.7)
			v.put(folk_key, ev.pos, PI, 2.5, Color.WHITE, Color(0, 0, 0, 0.4), 0.0 if run.land else 0.5)


# ---------------------------------------------------------------- what lies on the ground

## ground_canvas.gd: is there something of ours to paint, and did it change?
func wants_marks() -> bool:
	return _has("marks") or (run.army != null and (run.army.mode in ["hold", "ambush"] or not run.army.allies.is_empty())) or link_lines()


## The connector paints the rule itself: the 2D hooks draw_world / draw_spot / draw_near / draw_overlay of run.rule are skipped.
func rule_painted() -> bool:
	return _has("marks")


func changed() -> bool:
	var k: int = link.key(run) if _has("key") else 0
	var was := _key
	_key = k
	return k != was


func link_lines() -> bool:
	if run.squads == null:
		return false
	for sq: Dictionary in run.squads.squads:
		if run.squads._t - float(sq["born"]) < 1.0 and (sq["members"] as Array).size() > 1:
			return true
	return false


func marks(c: Node2D) -> void:
	if _has("marks"):
		link.marks(c, run)
	if run.squads != null:
		for sq: Dictionary in run.squads.squads:
			var lead = sq["lead"]
			var age: float = run.squads._t - float(sq["born"])
			if age < 1.0 and lead != null and is_instance_valid(lead):
				for m in sq["members"]:
					if m != lead and is_instance_valid(m):
						DrawKit.line(c, lead.position, m.position, Color(1.0, 0.92, 0.6, 0.6 * (1.0 - age)), 3.0)
	var army = run.army
	if army == null:
		return
	if army.mode == "hold" and army._has_banner:
		DrawKit.circle_line(c, army._banner, army.HOLD_CHASE + 40.0, Color(0.95, 0.25, 0.15, 0.35), 4.0, 48)
	elif army.mode == "ambush":
		DrawKit.circle_line(c, army._amb_spot, army.AMBUSH_TRIGGER, Color(1.0, 0.85, 0.3, 0.3), 3.0, 64)


# ---------------------------------------------------------------- what is read (labels.gd, canvas pixels)

func paint(pen: Node2D, screen: Rect2) -> void:
	pen.draw_set_transform(Vector2.ZERO)
	_target(pen, screen)
	_cover(pen)
	_captured(pen)
	if _has("words"):
		for w: Dictionary in link.words(run):
			_word(pen, screen, w)
	if _has("edges"):
		for e: Dictionary in link.edges(run):
			arrow(pen, screen, e["p"], e.get("color", UI.GOLD))
	if run.events != null and str(run.events.state) == "on" and not (str(run.events.plan["id"]) == "flank" and run.events.spawned):
		arrow(pen, screen, run.events.pos, UI.RED)
	if run.side != null and str(run.side.kind) == "rescue":
		var near := Vector2.INF
		for f: Dictionary in run.side.folk:
			if f["saved"]:
				continue
			if screen.grow(-20.0).has_point(v.to_screen(f["p"], 1.0)):
				near = Vector2.INF
				break
			if near == Vector2.INF or run.player.position.distance_to(f["p"]) < run.player.position.distance_to(near):
				near = f["p"]
		if near != Vector2.INF:
			arrow(pen, screen, near, UI.GREEN)


## An arrow on a paper disc at the rim while `p` is out of the picture: unlike the plain arrows for enemies.
func arrow(pen: Node2D, screen: Rect2, p: Vector2, tone: Color) -> void:
	var at: Vector2 = v.to_screen(p, 1.0)
	if screen.grow(10.0).has_point(at):
		return
	var inner := screen.grow(-46.0)
	var d := at - inner.get_center()
	var k := minf(absf(inner.size.x * 0.5 / maxf(absf(d.x), 0.01)), absf(inner.size.y * 0.5 / maxf(absf(d.y), 0.01)))
	var way := d.normalized()
	var q: Vector2 = fit(screen, run._clear_of_hud(inner.get_center() + d * k, way, 14.0), 23.0, 23.0, 23.0)   # off the HUD towards the middle, then off any words
	var s := way.orthogonal()
	DrawKit.disc(pen, q, 23.0, UI.INK)
	DrawKit.disc(pen, q, 20.0, UI.PAPER)
	DrawKit.tri_q(pen, q + way * 15.0, q - way * 9.0 + s * 11.0, q - way * 9.0 - s * 11.0, tone)


## The thing we guard: its health, the words of target_watch.gd, and the arrow while it is being hit out of sight.
func _target(pen: Node2D, screen: Rect2) -> void:
	var w = run.watch
	var t = run.target
	if w == null or t == null or not is_instance_valid(t) or t.hp <= 0.0:
		return
	var share := clampf(t.hp / maxf(t.max_hp, 1.0), 0.0, 1.0)
	if w._track == null or w._pal != Pal.mode():
		w._skin()
	var size: Vector2 = w.BAR
	var top: Vector2 = v.head(t) + Vector2(-size.x * 0.5, -6.0)
	if screen.grow(60.0).has_point(top):
		var px := 27 if run.hud_touchy else 18
		var half := maxf(size.x * 0.5 + w.RIM, wide(w._label, px) * 0.5)
		top = fit(screen, top + Vector2(size.x * 0.5, 0.0), half, px + 6.0 if w._label != "" else 4.0, size.y + 4.0) - Vector2(size.x * 0.5, 0.0)
		pen.draw_style_box(w._track, Rect2(top, size).grow(w.RIM))
		pen.draw_style_box(w._fills[0 if share > 0.5 else (1 if share > 0.25 else 2)], Rect2(top, Vector2(maxf(size.x * share, 10.0), size.y)))
		for k: float in [0.25, 0.5]:
			pen.draw_rect(Rect2(top + Vector2(size.x * k - 1.0, size.y - 5.0), Vector2(2.0, 5.0)), UI.INK)
		if w._label != "":
			text(pen, top + Vector2(size.x * 0.5, -7.0), w._label, px, UI.PAPER)
	if w._alert > 0.0:
		arrow(pen, screen, t.position, UI.JADE)


## The leaf over the hero while he is in cover, struck through when nobody sees him (terrain.Icon).
func _cover(pen: Node2D) -> void:
	var p: Unit = run.player
	if run.terrain == null or not is_instance_valid(p):
		return
	var hidden: bool = run.terrain.is_hidden(p.position)
	if not hidden and run.terrain.cover(p.position) <= 0.05:
		return
	var at: Vector2 = v.head(p) + Vector2(34.0, -4.0)
	DrawKit.disc(pen, at, 18.0, Color("3b2416"))
	DrawKit.disc(pen, at, 15.5, Color(0.96, 0.9, 0.74))
	pen.draw_set_transform(at, -0.6, Vector2(1.0, 0.55))
	DrawKit.disc(pen, Vector2.ZERO, 12.0, Color("5d7a3a"))
	pen.draw_set_transform(Vector2.ZERO)
	pen.draw_line(at + Vector2(-9, 6), at + Vector2(9, -6), Color("3b2416"), 2.0)
	if hidden:
		pen.draw_line(at + Vector2(-11, -11), at + Vector2(11, 11), UI.RED, 4.0)


## "Captured" stands upright over the spot; the 2D boss module would lay it flat.
func _captured(pen: Node2D) -> void:
	var b = run.bossctl
	if b != null and "_cap_t" in b and b._cap_t > 0.0 and not b._fled:
		text(pen, v.to_screen(b._cap_pos, 9.0), Loc.t("bm_captured"), 36, UI.GOLD)


func _word(pen: Node2D, screen: Rect2, w: Dictionary) -> void:
	var at: Vector2 = v.to_screen(w["p"], float(w.get("up", 6.0)))
	if not screen.grow(80.0).has_point(at):
		return
	var big := 27 if run.hud_touchy else 19   # a phone shows the canvas at half its size
	var bar := float(w.get("bar", -1.0))
	var first := str(w.get("text", ""))
	var second := str(w.get("sub", ""))
	var done := second == "✓" or first.ends_with("✓")   # drawn: the sign in our font is a speck on a phone
	if done:
		first = first.trim_suffix("✓").strip_edges()
		second = second.trim_suffix("✓")
	at = fit(screen, at, maxf(maxf(wide(first, big), wide(second, big - 3)), (160.0 if done else 92.0) if bar >= 0.0 else 0.0) * 0.5,
			big * (1.0 if first == "" or second == "" else 2.0), 18.0 if bar >= 0.0 else (30.0 if done else 6.0))
	if done:
		var c := at + (Vector2(0, 15) if bar < 0.0 else Vector2(64, 9))   # under the word, or after its bar
		var tick := PackedVector2Array([c + Vector2(-13, 0), c + Vector2(-4, 9), c + Vector2(14, -10)])
		DrawKit.pline(pen, tick, UI.INK, 13.0)
		DrawKit.pline(pen, tick, Color("b9e08a"), 6.0)
	if bar >= 0.0:
		pen.draw_rect(Rect2(at + Vector2(-46, 4), Vector2(92, 12)), UI.INK)
		pen.draw_rect(Rect2(at + Vector2(-44, 6), Vector2(88.0 * minf(bar, 1.0), 8)), UI.GREEN if bar >= 1.0 else UI.GOLD)
	if second != "":
		text(pen, at, second, big - 3, UI.PAPER)
		at.y -= big + 2.0
	if first != "":
		text(pen, at, first, big, w.get("col", UI.GOLD_LIGHT))


## Words centred on `at`, `half` to each side, from `up` over it to `down` under it: back into the picture, and out from under
## the plates, the small map, the thumb buttons and other words by the shortest way.
func fit(screen: Rect2, at: Vector2, half: float, up: float, down: float) -> Vector2:
	var free := Rect2(screen.position + Vector2(half + 6.0, up + 6.0), (screen.size - Vector2(half * 2.0 + 12.0, up + down + 12.0)).max(Vector2.ZERO))
	at = at.clamp(free.position, free.end)
	var bad: Array[Rect2] = []   # where `at` may not be; the HUD's rects already have room for arrows round them
	var hit := false
	for r: Rect2 in run._hud_rects:
		bad.append(Rect2(r.position - Vector2(half, down), r.size + Vector2(half * 2.0, up + down)).grow(-10.0))
		hit = hit or bad[-1].has_point(at)
	for r in said:
		bad.append(Rect2(r.position - Vector2(half, down), r.size + Vector2(half * 2.0, up + down)))
		hit = hit or bad[-1].has_point(at)
	var best := at
	var least := INF
	for b in bad if hit else [] as Array[Rect2]:
		for q: Vector2 in [Vector2(at.x, b.position.y - 0.1), Vector2(at.x, b.end.y), Vector2(b.position.x - 0.1, at.y), Vector2(b.end.x, at.y)]:
			var far := q.distance_squared_to(at)
			if far >= least or q != q.clamp(free.position, free.end):
				continue
			var open := true
			for c in bad:
				if c.has_point(q):
					open = false
					break
			if open:
				best = q
				least = far
	said.append(Rect2(best.x - half, best.y - up, half * 2.0, up + down))
	return best


static func wide(s: String, px: int) -> float:
	return UI.FONT_STRONG.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if s != "" else 0.0


static func text(pen: Node2D, at: Vector2, s: String, px: int, tone: Color) -> void:
	var from := at - Vector2(450.0, 0.0)
	pen.draw_string_outline(UI.FONT_STRONG, from, s, HORIZONTAL_ALIGNMENT_CENTER, 900.0, px, 6, UI.INK)
	pen.draw_string(UI.FONT_STRONG, from, s, HORIZONTAL_ALIGNMENT_CENTER, 900.0, px, tone)
