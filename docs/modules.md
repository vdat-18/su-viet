# Battle modules (hooks in `src/game/run.gd`)

`run.gd` loads optional modules with `_module(path)`. A missing file, or a file that does not parse, simply turns the feature off. Every hook is optional: `run.gd` calls a method only when the module has it (`has_method`). Modules get `run` set (a property named `run`) before anything else is called.

| Module | File | When loaded |
|---|---|---|
| Episode rule | `src/game/rules/<mode.rule>.gd` | episode JSON has `mode.rule` (any value except `"line"`, which is built into run.gd for ep15) |
| Side objective | `src/game/objectives.gd` | always (it decides itself whether the episode has one, from `src/data/side_objectives.json`) |
| Coach (tactical tips) | `src/game/coach.gd` | always, except in bot runs |
| Champions, events, caches | `src/game/elites.gd`, `events.gd`, `secrets.gd` | optional; not in `boss_only` or a mutator challenge. Attached after the HUD (`run.elites` / `run.events` / `run.secrets`, `setup(run)`). The module decides for itself about difficulty, endless, short, wave number and map size |
| Mutators (challenge) | `src/game/mutators.gd` | only when `args` has `mutators` (an Array of ids) or the bot gets `--mutators=a,b`; never in endless or short battles |
| Briefing screen | `src/game/briefing.gd` | before battle, except in bot runs; must be a `Control` with `signal done(choice: String)` and `func open(run)` |

Modules should `extends Node2D` (rule, side, coach) and can draw through the hooks below. Use typed GDScript, no `class_name` (to avoid global name clashes).

## Hooks a rule / side / coach module may define

| Hook | Called | Notes |
|---|---|---|
| `configure(run)` | rule only, very early, before terrain | may change `run.WW` / `run.WH` |
| `setup(run)` | after terrain, squads, player, target and army exist | |
| `update(delta)` | every frame while playing | |
| `on_briefing(choice)` | after the briefing screen closes | `"ambush"`, `"line"` or `"follow"` |
| `on_wave_start(cycle)` | start of each wave | |
| `on_cycle_done(cycle)` | when a wave is cleared, before the quiz | may call `run._end_run(win)` |
| `on_spawn(u)` / `on_kill(e, from_ally)` | | |
| `draw_world(canvas)` | 20 times a second (30 with burns or darts, or while the rule's optional `world_fast() -> bool` is true: falling shells, something that goes with the hero), above the background, below units | world coordinates |
| `draw_overlay(o)` | on top of units, **every frame** | world coordinates; only for what moves fast (shots, warnings). Add `overlay_active() -> bool`, so nothing is redrawn while there is none |
| `draw_spot(o)` | on top of units, 20 times a second | things that stand on the ground (clocks, meters); world coordinates |
| `draw_near(o)` | on top of units, 20 times a second, moved with the hero in between | things that go with the hero (guide arrows); world coordinates |
| `draw_edge(o)` | on top of units, 20 times a second, moved with the view in between | things that go with the screen (edge arrows); world coordinates, use `run.view_rect()` |
| `hud_text() -> String` | every frame | rule and side only; shown top-right in gold |
| `end_check() -> int` | rule only, every frame | `1` win now, `-1` lose now, `0` keep playing |
| `entry_point() -> Vector2` | rule only | where the next enemy squad enters; `Vector2.INF` = default |
| `enemy_desired(e, desired, delta) -> Vector2` | rule only | override enemy steering |
| `enemy_speed_mul(e) -> float` | rule only | multiplies terrain speed |
| `bot_goal() -> Vector2` | rule only, test bot (`--bot`) only | where the bot walks when no enemy is within 200 px; `Vector2.INF` = no special goal |
| `hurt_mul(dmg, src) -> float` | rule only | multiplies damage to the hero; `0` blocks it |
| `done() -> bool`, `title() -> String` | side only, at the end | a won battle with `done()` true gives `bonus` and +15 merit |

## Mutator challenge ("Thử thách đột biến", route `mutators`, strings `mu_*`)

Logic and scoring (pure, tested) are in `src/core/mutator_logic.gd`; the screen is `src/ui/mutators.gd`, which starts `Fx.goto("run", {"episode", "mutators": [...], "back": "mutators", "mu_back"})`. The module is stored in `run.mut` and is called through `_hook` (so it gets `update`, `on_spawn`, `on_wave_start`). It has no `on_*` rule hooks of its own beyond those, plus `on_end(win)`.

The only edits in run.gd: the `mut` variable, `mut` added to the `_hook` list, the lines that attach it (and read `--mutators=` for the bot) after the coach, and in `_end_run` right after `Engine.time_scale = Fx.base_ts`: `if mut != null: mut.on_end(win); return`. That early return is what keeps the campaign untouched (no `mark_done`, stars, merit, wins/deaths, adaptive help). With no `mutators` arg `mut` is null and nothing changes. The module records `mu_best`, `mu_stars`, `mu_runs`, `mu_wins`, `mu_sel` only.

Mutators: `fog` (sets `run.fog`), `fast` (enemy `speed` x1.3 in `on_spawn`), `brittle` (hero damage x1.5, measured as hp drops in `update`), `onelife` (hero max hp x0.4), `fewallies` (half the allies, `army._start_count` lowered so no refill), `horde` (+50% enemies appended to `run.wave_queue` in `on_wave_start`), `timer` (game-time limit, loses at 0), `nosupply` (any hp gain is undone in `update`). Score multiplier = 1 + sum of the bonuses (max 3 picked).

## Difficulty ladder (Save `difficulty`: easy / normal / hard / hero, strings `dfc_*`)

`src/core/difficulty.gd` (pure, tested in `tests/difficulty_tests.gd`) holds the multipliers. `run.gd` keeps `diff` (id) and `dm` (the multiplier dictionary), set by `set_difficulty(id, rebuild)`; the id comes from `--difficulty=<id>` (bot / QA), then `args.difficulty`, then `Diff.current()` (the saved key; an old save with `assist` on and no `difficulty` key reads as easy). `set_difficulty` also sets `assist = (diff == "easy")`, so every module that reads `run.assist` (army.gd) still works. **Normal is exactly the old game (all multipliers 1.0); easy is exactly the old assist (speed x0.75, enemy damage x0.6, hero max hp x1.4).**
Where `dm` is used in run.gd: enemy speed (`_enemy` move step), contact damage and `_enemy_shot` damage (`dm.damage`), enemy and boss max hp in `_spawn` (`dm.hp`), wave size in `_queue_wave` (`dm.count`, min 1 per kind present; boss escorts unchanged), `_damage_enemy` (`dm.ally` for ally hits, `dm.hero` for the hero), scroll drop chance in `_kill` (`dm.drop`), hero max hp in `_max_hp` (`dm.player_hp`). `_end_run`: hard / hero add `Diff.merit_gain` (+10% / +25%, never a reduction) to the merit and `res.difficulty` is passed to the results; stars and `mark_done` are untouched in every difficulty (assist never changed them either). The banner and the top-left HUD label show a "HARD / HERO" badge. The settings screen has the 4-way selector (replaces the assist tick, writes `difficulty` and keeps `assist` in step) and the briefing has a one-tap chip (key D) calling `run.set_difficulty`.

## Two play modes ("Chơi thôi" / "Chơi và học", Save `learn`, `learn_seen`, strings `learn_*`)

`src/core/learn.gd` (tested in `tests/learn_tests.gd`, spec `docs/ui/17-hai-che-do.md`) is the only reader of the two keys. Ask `Learn.on(args)`; classes and assigned runs are always learn (`Learn.locked`). `Learn.start(ep)`, `play_next()` and `finish(res)` pick the route; where just play leaves out a quiz the hero gets `Learn.wave_gift()` (15 health, 6 merit). A result carries `learn`: false makes `goals_logic.third_star(res)` accept the side objective or a 40-hit combo instead of the quiz. Weekly quests, journal goals, badges, stickers and the menu tip never ask a just-play player for quiz answers.

## Boss arena ("Đấu trường thủ lĩnh", route `boss_rush`, strings `br_*`)

`src/core/boss_rush_logic.gd` (pure, `tests/boss_rush_tests.gd`) lists every episode's boss, builds args and records `br_best` {episode id or "chain": best winning seconds}, `br_runs`, `br_wins`; the screen is `src/ui/boss_rush.gd`. It starts `Fx.goto("run", {"episode", "boss_only": true, "no_brief": true, "back": "boss_rush", "br_back"})` (bot / QA: `--boss-only`). In run.gd `boss_only` forces `cycles = 0` (the boss cycle starts at once), no waves, no boss escort, no defend target, no side objective, no rule module, no briefing, no tutorial / adaptive help, at most 4 allies, and does not count in `runs`. `_end_run` returns early to `_end_boss_only(win)` (after the mutator check): nothing of the campaign changes (no stars, done, merit, wins/deaths).
Chain: extra args `chain` (episode ids), `chain_i`, `chain_t` (seconds so far) and `carry_hp` (hero health fraction, min 25% on arrival). After a win with bosses left, `_end_boss_only` re-enters `run` with the next episode; at the end (or on a loss) it goes to `boss_rush` with `result` (`BossRush.finish(key, win, seconds, diff)`).

## Two-player battle ("Chiến đấu hai người", Save `coop`, strings `cp_*` in `src/data/ui/coop.json`, no route)

Local co-op, same computer. `src/core/coop_logic.gd` (pure, `tests/coop_tests.gd`): revive timer (2 s within 110 px, hero comes back with 35% hp and 2 s immunity), `team_lost` (both down), camera framing (`frame`: centre between heroes, zoom 1.0 down to 0.6), `tether` (P2 never more than 1200 x 650 from P1), `pick_target` (enemy goes for the nearer standing hero, sticky 0.85), `nearer` (pickups), `scaled(dm)` (enemy hp and count x1.4), `move_vector` / `stick_vector`, `touch_only`, `bot_plan` (scripted P2). `src/game/coop.gd` is the node: the second hero is a `Unit` (kind `player2`, blue tint, ring + "P2" tag) driven by the `p2_*` actions (arrows, Enter / right Ctrl attack, right Shift / Num 0 dash) or by gamepad device 1 (left stick, X, A; right stick aims; no mouse: otherwise it auto-aims the nearest enemy). Same weapon and `mods` (upgrades) as P1, own hp (`player.max_hp`), own dash cooldown.
Switch on: Save `coop` (settings tick; briefing chip, key P), `args.coop`, or `--coop` (bot / QA: the bot plays P1 and `bot_plan` plays P2). Only ordinary campaign battles (`_coop_wanted`: not endless / short / boss_only / mutators), never on a touch-only device (`CoopLogic.here_touch_only()`; settings shows the reason instead of the tick, the briefing chip is hidden). **With `coop == null` every hook below is skipped and behaviour is unchanged.** Hooks in run.gd:
- `_ready`: `coop_on = _coop_wanted()` before `set_difficulty` (which does `dm = CoopLogic.scaled(dm)` when on); `coop = _attach("res://src/game/coop.gd")` after `_build_hud()`; `set_coop(on)` is the briefing's switch (rescales `dm`, attaches / `coop.remove()`).
- `_process`: `coop.update(delta)` after `hero_ally.update`; the camera line becomes `coop.camera(delta)` (zoom only on battlefields bigger than the screen).
- `_check_end`: P1 down only ends the run when `coop.both_down()`; `_update_player` returns early while P1 is down; `_hurt_player` returns early while P1 is down.
- `_goal_for` ends with `coop.pick_goal(e)`; `_update_enemies` calls `coop.contact(e)`; `_update_projs` calls `coop.hit_by_shot(p)` before the army check; `_update_scrolls` uses `coop.picker_pos` (nearer standing hero collects); `draw_overlay` calls `coop.draw_tag(o)`.
- Quiz, upgrade choice, stars (P1 hp), merit, campaign progress and the results screen are unchanged (the quiz is answered by whoever uses the mouse / P1 keys).
Keys: `Keymap.ACTIONS_P2` (+ `p2_defaults`, `is_p2`, `act_label`) live in the same `km_keys` save dictionary as P1's (old saves just get the defaults) and are conflict-checked only among themselves; `Keymap.apply(data, true)` / `apply_coop()` (called by `coop.setup`) drops from P1 every key P2 uses and makes Shift / Ctrl left-only for P1 / right-only for P2 (key location); P1's gamepad events are pinned to device 0. `coop._exit_tree` calls `Keymap.apply_saved()`. The keymap screen has a "Player 2" section. Test: `bash tools/godot.sh --headless --path . --quit-after 6000 -- --scene=run --ep=ep01_hongbang --bot --botquit --ts=8 --coop` (prints `BOT coop ...` on downs / revives). Special: `special` / `p2_special` (default Q and /) are rebindable; `run.gd` rebuilds `special` with Q each battle, so Keymap watches `node_added` and re-applies the saved layout when the battle is ready. P2's special (`coop.use_special`) spends the shared `run.meter` (filled by P1's hits). Test: `tests/special_key_tests.gd`.

## Combat feel and the build / boss / target hooks

Rules and numbers are pure in `src/core/combat_logic.gd` (`tests/combat_logic_tests.gd`), strings in `src/data/ui/combat.json`. These are game mechanics, not history. In short: every 5th arrow / 3rd spear or oar attack is a finisher (chain resets after 1.2 s); an attack within 0.30 s after a dash is a dash strike; a hit in the first 0.12 s of a dash is a perfect dodge (next attack x2), a dash blocks every hit; the special meter (0-100, kept between waves) is spent with action `special` (Q, right trigger, right mouse where there are no stakes, or the touch button); archers and heavies wind up before shooting / slamming, a limited number at once.

### Modules

| Module | File | When loaded |
|---|---|---|
| `run.boons` | `src/game/boons.gd` | unless `boss_only` or a mutator challenge |
| `run.bossctl` | `src/game/flagship_boss.gd` | episode has `mode.boss` and the module's `active() -> bool` is true (otherwise freed) |
| `run.watch` | `src/game/target_watch.gd` | there is a defend target; self-drawing, gets no hooks |

`elites`, `events` and `secrets` get the same common hooks and events as `boons` and `bossctl` (table above).

They are attached after the HUD exists (`setup(run)`). `boons` and `bossctl` also get all the common hooks above (`update`, `on_spawn`, `on_kill`, `on_wave_start`, `draw_world`, `draw_overlay` with optional `overlay_active()`). Every call is guarded by `has_method`; with the files absent nothing changes.

### Events (sent to every module through `_hook`)

| Event | Notes |
|---|---|
| `on_hit(e, dmg, info)` | `info = {src: "arrow" / "melee" / "special" / "ally" / "stake" / "boon", finisher: bool, dash_strike: bool}` (hero attacks also carry `meter: true`). Sent before the kill check; a handler may damage `e` again (`_kill` runs once). Stake damage over time sends none. |
| `on_dash(from, dir)` / `on_dash_end()` | |
| `on_perfect_dodge()` / `on_special(weapon)` | |
| `on_impale(e, stake)` / `on_combo(n)` | |

To damage from a card call `run._damage_enemy(e, dmg, from_ally, false, {"src": "boon"})`: no combo, no meter. New parameters of `_damage_enemy` go at the end with a default (army.gd counts them).

Unit fields modules may read or set: `stagger_t` (no moving or attacking; cancels a wind-up), `wind_t`, `wind_kind`, `knock`.

### `boons` queries

`damage_mul(e, info) -> float`, `knock_mul()`, `finisher_every(base) -> int`, `meter_mul()`, `counter_mul(base)`, `dash_strike_mul(base)`, `offer(pool, taken, ctx) -> Array` (up to 3 cards; `ctx = {group, tide, land, melee, weapon}`; replaces the shuffle), `on_take(card)`, `decorate_panel(panel, pool, taken, ctx)` (before the panel is added), `wants_opening_pick() -> bool` (one card before wave 1; not asked in endless, short or before the controls practice).

### `bossctl` queries

`owns(e) -> bool`; `think(e, delta, goal) -> Vector2` (replaces `_boss_ai`; the result is the velocity, no lerp, squad or rule steering; not called while snagged); `clamp_damage(e, d) -> float` (owned bosses: `_damage_enemy` and both stake damage paths); `stuck_time(e, base)`; `phase_seconds(phase, base)`; `allow_retreat(e) -> bool`; `spares_target() -> bool` (its boss does no contact damage to the defend target); `bot_goal() -> Vector2` (`Vector2.INF` = none); `hold_end(go: Callable) -> bool` (campaign win only, after the result is saved: return true to delay the outro, then call `go.call()` exactly once; `run` is in state "end", so drive the delay from the module's own `_process` or a timer).

### Battle step, focus, barks

The battle step is at most 0.1 s (`run.MAX_STEP`, times `--ts`); shots are tested along the whole step (`Proj.prev`). Losing focus or an application pause opens the pause menu (state "play", no modal, not in bot runs) and releases held input; nothing resumes by itself. `_bark(key)` says the lines of a key in order; a line with `"after": "<episode id>"` is hidden until that episode is done and then comes first.

### Result fields added by `_end_run`

`hp_frac`, `cause` ("hero" / "target" / "line" / "rule" / ""), `boss_hp_frac` (-1 = the boss never appeared), `best_combo`, `perfect_dodges`.

## Useful run.gd state

`run.player`, `run.enemies`, `run.army` (`allies`, `command()`), `run.terrain` (`is_hidden(p)`, `cover(p)`, `push_out(p, r)`, `entry_points()`), `run.squads`, `run.boss`, `run.target`, `run.cycle`, `run.cycles`, `run.time_total`, `run.WW/WH`, `run.bot`, `run.land`, `run.fog`. Helpers: `run._float_text(p, text, color)`, `run._particle(p, color, n)`, `run._spawn(kind, at)`, `run._kill(e)`, `run._end_run(win)`, `Fx.main.toast(text, color)`, `Sfx.play(name)`, `UI.GOLD / UI.RED / UI.GREEN / UI.PAPER / UI.INK`.

Draw with `DrawKit.line / rect / poly / strip / pline / arc / disc / circle_line` instead of `canvas.draw_*`: they share one texture, so they batch (`draw_circle`, `draw_colored_polygon`, `draw_arc` and `draw_polyline` each make new GPU buffers on the web). A script that `run.gd` loads by path must be listed in `Warmup.BATTLE` or `Warmup.LATER` (`src/core/warmup.gd`; `tests/warmup_tests.gd` checks); what the results screen needs is in `Warmup.RESULTS`, loaded in the last moment of a battle.

## Strings

`Loc` reads `src/data/ui.json`, then merges every `src/data/ui/*.json` on top. Each feature keeps its own strings file (`src/data/ui/<feature>.json`, `{"key": {"vi": "...", "en": "..."}}`), so features can be built at the same time without editing the same file.

## Testing

`bash tools/godot.sh --headless --path . --quit-after 6000 -- --scene=run --ep=<id> --bot --ts=8` and look for `SCRIPT ERROR`, `Parse Error` and the `BOT END` line. Always pass `--quit-after`. "RID leaked" lines are noise.
