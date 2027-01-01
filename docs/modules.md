# Modules

The first part is the contract of the battle modules (hooks in `src/game/run.gd`); the list of every source file, one line each, is at the end.

# Battle modules (hooks in `src/game/run.gd`)

`run.gd` loads optional modules with `_module(path)`. A missing file, or a file that does not parse, simply turns the feature off. Every hook is optional: `run.gd` calls a method only when the module has it (`has_method`). Modules get `run` set (a property named `run`) before anything else is called.

| Module | File | When loaded |
|---|---|---|
| Episode rule | `src/game/rules/<mode.rule>.gd` | episode JSON has `mode.rule` (any value except `"line"`, which is built into run.gd for ep15) |
| Side objective | `src/game/objectives.gd` | not in endless, short or `boss_only` battles (it decides itself whether the episode has one, from `src/data/side_objectives.json`) |
| Coach (tactical tips) | `src/game/coach.gd` | always, except in bot runs |
| Champions, events, caches | `src/game/elites.gd`, `events.gd`, `secrets.gd` | optional; not in `boss_only` or a mutator challenge. Caches only in play and learn, because they ask a question. Attached after the HUD (`run.elites` / `run.events` / `run.secrets`, `setup(run)`). The module decides for itself about difficulty, endless, short, wave number and map size |
| Things left by kills | `src/game/drops.gd` | not in `boss_only` battles; `run.drops`; under the units, `on_kill(unit)` for the hero's own kills, `update(delta)` |
| Stones at a hero who stays in one place | `src/game/zero_in.gd` | not in `boss_only` battles; `run.zero_in`; `update(delta)`, `clear()` when a wave ends; does nothing on easy, with two players or in the first wave of the game; `way_out()` for the bot; a rule may offer `unaware(e)`: that enemy has not noticed the hero and does not throw |
| Mutators (challenge) | `src/game/mutators.gd` | only when `args` has `mutators` (an Array of ids) or the bot gets `--mutators=a,b`; never in endless or short battles |
| Briefing screen | `src/game/briefing.gd` | before battle; not in bot runs, endless, short or `boss_only` battles, nor with `args.no_brief`; must be a `Control` with `signal done(choice: String)` and `func open(run)` |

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
Where `dm` is used in run.gd: enemy speed (`_enemy` move step), contact damage and `_enemy_shot` damage (`dm.damage`), enemy and boss max hp in `_spawn` (`dm.hp`), wave size in `_queue_wave` (`dm.count`, min 1 per kind present; boss escorts unchanged), `_damage_enemy` (`dm.ally` for ally hits, `dm.hero` for the hero), scroll drop chance in `_kill` (`dm.drop`), hero max hp in `_max_hp` (`dm.player_hp`). `_end_run`: hard / hero add `Diff.merit_gain` (+10% / +25%, never a reduction) to the merit and `res.difficulty` is passed to the results; stars and `mark_done` are untouched in every difficulty (assist never changed them either). The banner and the top-left HUD label show a "HARD / HERO" badge. The settings screen has the 4-way selector (replaces the assist tick, writes `difficulty` and keeps `assist` in step) and the briefing has a one-tap chip (key T, in the details) calling `run.set_difficulty`.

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

## Words during a battle

What a rule, the side goal or an event says goes through `src/game/battle_say.gd`: `"<key>"` is the order, at most 8 words in each language, shown at once; `"<key>_note"` is the fact, legend or longer rule with its truth label, never shown in the fight but kept by `run.keep_fact()` for the pause screen and the results. A module may offer `hud_text()` (at most 8 words), `hud_icon()` (a name from `hud_icons.gd`) and `hud_ratio()` (0 to 1, -1 = no bar). `tests/battle_words_tests.gd` checks the lengths. Before the battle the words come from `src/core/brief_words.gd`.

## Keys and focus

Actions are made in `Fx._setup_input()` (not in project.godot) and rebound by `keymap.gd`; read movement through a `steer.gd` object, one per player. Gamepad A / B are `ui_accept` / `ui_cancel` outside a battle, while the briefing is open and while a modal is open (`main._pad_menu_keys`). On Windows `telex.gd` turns text typed by UniKey back into the key; on the web the page does it (`site/web_shell.html`). Tests: `steer_tests`, `telex_tests`, `pad_reach_tests`, `briefing_ui_tests`.

## Strings

`Loc` reads `src/data/ui.json`, then merges every `src/data/ui/*.json` on top. Each feature keeps its own strings file (`src/data/ui/<feature>.json`, `{"key": {"vi": "...", "en": "..."}}`), so features can be built at the same time without editing the same file.

## Testing

`bash tools/godot.sh --headless --path . --quit-after 6000 -- --scene=run --ep=<id> --bot --ts=8` and look for `SCRIPT ERROR`, `Parse Error` and the `BOT END` line. Always pass `--quit-after`. "RID leaked" lines are noise.

# Every source file

`src/main.gd` is the scene router: `SCENES` maps a route to its screen. Files end in `.gd`; most core files are pure (no nodes, no save) and tested in `tests/`. The head comment of each file says more.

## `src/core`: start, data and saves

- `artpack`: autoload; web: pictures come in packs per episode, a blurred copy stands in until then
- `data`: autoload; loads episodes, codex, quizzes and game data from JSON
- `data_saver`: less data and lighter effects on weak phones (`ds_*`)
- `features`: switches for parts that are built but still hidden
- `fx`: autoload; navigation (`Fx.goto`), input actions, hit-stop, shake, texture cache
- `loc`: autoload; Vietnamese, English and both at once
- `platform`: autoload; phone, web or desktop version, hints for its controls, full screen
- `profiles`: up to 8 local pupil profiles, each with its own save
- `save`: autoload; the local save, anonymous
- `save_schema`: types of the save keys; a wrong value is dropped
- `transfer`: progress as a text code, no account
- `voicepack`: web: the narration is fetched after the start
- `warmup`: compiles the scripts of the next screens before they are asked for (`BATTLE`, `LATER`, `RESULTS`)
- `webguard`: pauses a battle when the tab loses focus; offers light mode on a slow device
- `webshare`: web: share a result, install as an app
- `webshot`: web: the current picture as a PNG

## `src/core`: controls, looks and sound

- `access`: text size, easy-read font, marks beside colours, less motion
- `access_logic`: contrast maths and colour audit for the accessibility panel
- `haptics`: short phone vibrations
- `keymap`: rebinding of keys and gamepad for one and two players
- `music`: period music, written as code, rendered ahead by `tools/bake_music.gd`
- `palette`: colour-blind friendly palettes
- `safe_area`: notch and home bar insets
- `sfx`: autoload; sounds and narration; a missing file is skipped
- `steer`: how the hero answers the controls: last key wins, short speed-up, slipping round corners
- `telex`: Windows: Vietnamese typing tools (Telex, VNI) no longer swallow the keys of the game

## `src/core`: playing and learning

- `badges`: knowledge badges, computed from the save
- `boon_logic`: boon cards: offer, rerolls, effect maths
- `boss_moves`: boss fights: phases, damage gate, move choice, timings
- `boss_rush_logic`: boss arena (see above)
- `brief_words`: the order before a battle (at most 8 words) and one sentence of context
- `combat_logic`: numbers of the fight: finishers, dash, special meter, warnings, squads, drops, tide
- `confidence_logic`: "how sure are you" on quiz answers (`cfw_on`)
- `coop_logic`: two-player battle (see above)
- `didyouknow`: "Did you know" tips from the codex
- `difficulty`: the four difficulty steps (see above)
- `goals_logic`: next goal on the results, third star, seals
- `grade_path`: which episodes belong to a school grade
- `journal`: days with some learning, weekly goals
- `learn`: just play, or play and learn (see above)
- `mastery_logic`: weapon mastery and the commanders collection
- `mutator_logic`: mutator challenge (see above)
- `playtest`: anonymous classroom counts per episode
- `playtime`: daily play time and a gentle reminder; never locks
- `quests`: three quests a week
- `seasons`: holidays from `seasons.json`
- `short_text`: cuts an explanation to its first part; the rest stays behind "Read more"
- `srs`: missed questions come back the same day, after 3 and after 7 days
- `sticker_logic`: sticker book
- `story_bridge`: "previously" and "next time" lines between episodes
- `streak_logic`: day streak, forgiving
- `suggest`: today's tip on the menu
- `surprise`: which activity to open for "Surprise me"
- `tutor`: autoload; answers from the approved codex only, online through the proxy or offline

## `src/game`: the battle

- `army`: allied troops: follow, hold, charge, formations
- `battle_hud_fx`: danger frame, banner, boss plate, wave seal
- `battle_say`: the words said in a battle (see above)
- `boons`: boon cards in the battle
- `boss_art`: drawn boss figures, by episode
- `briefing`: the sheet before a battle: poster, and details behind "i"
- `briefing_art`: formation pictures and map marks of the briefing
- `briefing_map`: the printed map of the briefing
- `coach`: tactical tips, each once per save
- `coop`: the second hero
- `cosmetic`: headband and sash colours; no effect on the fight
- `draw_kit`: drawing that batches; use it instead of `draw_circle` and the like
- `drops`: drums and rice left by kills
- `zero_in`: stones at a hero who stays in one place
- `elites`: one champion enemy per wave from wave 2
- `eras`: which upgrade cards fit which battle; dynasties of endless mode
- `events`: at most one mid-battle event
- `first_tide`: the opening scene of Bach Dang 938; its own route
- `flagship_boss`: boss fights with phases and readable moves
- `hero_ally`: a historical ally with one skill
- `hit_fx`: hit marks, damage numbers, ink blots
- `hud_icons`: pictures of the battle HUD: orders, goals, gains, practice
- `hud_skin`: HUD plates and bars in one shared texture
- `mutators`: mutator challenge
- `objectives`: the side goal
- `proj`: arrows, spears and bolts
- `run`: the battle itself; loads the others
- `secrets`: a hidden cache on large maps
- `squads`: enemy squads: officers, formations, morale
- `target_watch`: health bar and warnings of a place to defend
- `terrain`: forest, marsh, roads, rocks, walls
- `touch_controls`: stick and buttons on phones
- `unit`: a boat or a soldier
- `zero_in`: stones thrown at a hero who stays in one place

## `src/view3d`: the 3D picture of a battle (only with `args.view == "3d"`)
Reads `run`, never changes it. Everything about it, for model makers too: `docs/ui/18-ban-3d.md`. Strings `v3_*` in `src/data/ui/view3d.json`, tests `tests/view3d_tests.gd`, pictures `tools/shot3d.sh`.
- `view3d`, `coords`, `batch`, `labels`, `ground_canvas`, `fx3d`, `world/land`, `world/water`: the picture
- `mesh_kit`, `figure_kit`, `models`, `models/*`: meshes built in code
- `model_room` (route `model_room`), `dev_stage` (`--stage=`): for looking and measuring

## `src/game/rules`: one per episode

- `ba_trieu` (ep05): forest guerrilla, morale, elephant charge
- `cang_buon` (ep04b): the Champa trading harbour
- `chi_lang` (ep18): the ambush at Chi Lang
- `co_loa` (ep02): hold the citadel with crossbows
- `da_trach` (ep06): the Da Trach marsh
- `dai_la` (ep10): win back the citadel of Dai La
- `dep_loan` (ep12): ending the chaos of the warlords
- `doi_do` (ep14): survey the land for the new capital
- `duong_so_4` (ep24b): Route 4 and Dong Khe
- `hong_bang` (ep01): the Son Tinh - Thuy Tinh flood legend
- `khai_hoang` (ep19c): opening the south
- `khoan_ruong` (ep26b): the rice field as a metaphor
- `le_hoan` (ep13): two routes, two fronts
- `luy_thay` (ep19b): a fictional village at Luy Thay
- `mai_thuc_loan` (ep07): the siege of Tong Binh
- `mua_gat` (ep00): the Dong Son rice harvest
- `nghe_tinh` (ep23b): call the villagers to the yard
- `nuoc_oceo` (ep04c): living with the water at Oc Eo
- `rach_gam` (ep20): the river ambush
- `tap_hop` (ep04): rally the people
- `tay_do` (ep17b): the Ho dynasty and Tay Do
- `than_toc` (ep21): the lightning march
- `thanh_da` (ep16): empty gardens, empty houses
- `tien_nhanh` (ep26): reconnect the roads fast
- `tong_khoi_nghia` (ep24): the General Uprising, no fighting
- `tram_dich` (ep21b): the north-south official road
- `trieu_da` (ep03): border tension, force or diplomacy
- `truong_son` (ep25b): keep the supply road open
- `vay_lan` (ep25): dig trenches toward Hill A1
- `ven_bien` (ep22): the coast under fire from ships
- `yen_the` (ep23a): the Yen The uprising

## `src/ui`: shared pieces

- `card_face`: face of an upgrade card
- `collect_kit`: shared pieces of album, codex, mastery and training hall
- `esc_back`: Esc and Android back press the page's Back button
- `game_shell`: header, rules card, result card and seal of every mini-game
- `hint_layer`: the usage bubble (touch hold, keyboard focus)
- `home_strip`: one-tap cards on the menu
- `hub_parts`: prints, shelves and chips of Explore
- `keynav`: first focus of a page, arrows through scrolled lists
- `mute_button`: floating mute button
- `quiz_panel`: one multiple-choice question
- `result_print`: the award print on the results
- `rotate_hint`: "turn your phone" banner
- `season_card`: menu card of a holiday
- `setting_row`: rows of Settings, Accessibility, Controls and Pause
- `story_scroll`: the paper scroll of a story
- `thumbs`: small baked copies of pictures shown in numbers
- `tip_card`: "Did you know" card with label and source
- `title_scene`: the moving picture of the title screen
- `truth_badge`: record, legend or fiction: word, shape and colour
- `ui`: theme and helpers used everywhere
- `ui_parts`: widgets of the UI kit, reached through `ui.gd`
- `ui_skin`: baked pieces: blocks, focus ring, sheets, icons, seals
- `upgrade_panel`: pick one of three cards, then Steady or Bold
- `weather`: leaves, mist, embers, rain over a painting

## Screens: main path and settings (`src/ui`, with its rules in `src/core`)

- `access_panel` + core `access_logic`: every comfort setting in one place
- `album` + core `badges`: codex cards as stamps, badges
- `bedtime` + core `bedtime_logic`: dark, quiet player of the narration
- `codex`: every record with its trust label and source
- `data_saver` + core `data_saver`: weak phone and data settings
- `endless`: pick a dynasty and map for endless mode
- `explore` + core `explore_logic`: hub of everything beyond play
- `first_run`: language and play mode, once
- `grade` + core `grade_path`: lessons of one school grade
- `journey`: all episodes on one road
- `keymap_screen` + core `keymap`: controls (route `keymap`)
- `mastery` + core `mastery_logic`: weapon marks, beaten commanders
- `menu`: title screen
- `parent` + core `playtime`: play-time limit, summary, delete data
- `privacy_page`: what the game stores and sends
- `profiles` + core `profiles`: pupil profiles
- `results` + core `goals_logic`: end of a battle
- `search` + core `search_index`: one search box for everything
- `season` + core `seasons`: the story of a holiday
- `settings`: six tabs with a live preview
- `share_card` + core `share_card_logic`: achievement card as a PNG
- `shop`: merit shop
- `stickers` + core `sticker_logic`: sticker book
- `story`: story beats with narration
- `storyline`: all episodes as one story
- `surprise` + core `surprise`: one activity picked at random
- `timeline`: one card per episode
- `transfer` + core `transfer`: progress code
- `tutor_screen`: Ask Ong Su (route `tutor`)
- `vo_duong`: how to fight, weapon by weapon
- `wardrobe`: looks of the hero

## Screens: study and class (`src/ui`, with its rules in `src/core`)

- `bingo` + core `bingo_gen`: printed class bingo
- `certificate`: certificate to print
- `classquiz` + core `classquiz_score`: projector quiz for a class
- `classroom`: offline class code, no accounts
- `compare` + core `compare_gen`: two events side by side
- `daily`: a few questions a day
- `exam` + core `exam_gen`: printable test
- `flashcards` + core `flashcard_gen`: double-sided cards to print
- `journal` + core `journal`: calendar of learning days
- `lesson` + core `lesson_gen`: 45-minute lesson plan
- `notebook`: what is learnt, what to review
- `playtest` + core `playtest`: table of classroom tries
- `quests` + core `quests`: the three weekly quests
- `quiz_maker` + core `quiz_pack`: pupils write their own questions
- `review` + core `srs`: 10 questions from reached episodes
- `stats`: numbers of the active profile
- `teacher`: local teacher page
- `vocab`: English words from the codex
- `worksheet` + core `worksheet_gen`: printable worksheet

## Screens: reading, maps and collections (`src/ui`, with its rules in `src/core`)

- `ask_the_source` + core `ask_the_source`: what a source can and cannot answer
- `campaign_maps` + core `campaign_maps`: campaigns step by step on a map
- `can_chi` + core `can_chi`: solar year to Can Chi
- `daily_life` + core `daily_life`: everyday life in ten periods
- `dynasties`: chart of dynasties
- `ethnic_groups` + core `ethnic_groups`: the 54 communities
- `gallery` + core `gallery_index`: every story picture
- `glossary` + core `glossary`: Han-Viet and period terms
- `heritage` + core `heritage`: map of historical sites
- `heritage_passport` + core `heritage_passport`: passport for real visits
- `ho_chi_minh` + core `ho_chi_minh`: biography in three parts
- `home_province` + core `home_province`: stories of a province
- `instruments` + core `instruments`: ten traditional instruments
- `kidstory` + core `kid_story`: picture stories for small children
- `letters` + core `letters`: fictional letters from the past
- `listen`: listen to the stories
- `names_capitals` + core `names_capitals`: country names and capitals
- `old_names` + core `old_names`: old and new place names
- `people`: profiles of historical figures
- `poems` + core `poems`: old verse with word cards
- `proverb_hist` + core `proverb_hist`: sayings and who they belong to
- `reforms_compare` + core `reforms_compare`: three reforms side by side
- `relations` + core `relations`: web of historical figures
- `script_story` + core `script_story`: the scripts of the Vietnamese
- `sea_islands` + core `sea_islands`: seas and islands, with sources
- `street_names` + core `street_names`: who a street is named after
- `tactics_codex`: named strategies
- `today` + core `today`: this day in history
- `tour_mode` + core `tour_mode`: guided tour of an episode
- `two_views` + core `two_views`: how historians weigh sources
- `vn_world` + core `vn_world`: Vietnam and the world, 1945-2025
- `vnmap`: map of the places in the codex
- `what_if` + core `what_if`: turning points: the real event first
- `women_history` + core `women_history`: women in Vietnamese history
- `world_time` + core `world_time`: the world at the same time
- `yearline`: year scrubber

## Screens: games (`src/ui`, with its rules in `src/core`)

- `anachron` + core `anachron`: find what does not belong to the era
- `banh_chung` + core `banh_chung_logic`: wrap a banh chung
- `battle_puzzle` + core `battle_puzzle`: formation puzzles
- `blitz`: 60 seconds of questions
- `block_build` + core `block_logic`: 8 x 8 block puzzle
- `boss_rush` + core `boss_rush_logic`: boss arena
- `bronze_cast` + core `bronze_cast_logic`: cast a bronze drum
- `brush_write` + core `brush_logic`: write old characters
- `card_battle` + core `card_battle_logic`: card battler
- `cause_effect` + core `cause_effect`: put causes and effects in order
- `century_clock` + core `century_clock`: years and centuries
- `chain_react` + core `chain_react`: what came before and after
- `citadel_walk` + core `citadel_logic`: walk through the citadel
- `colouring` + core `colour_logic`: colouring pictures
- `comic_maker` + core `comic_logic`: make a short comic
- `courier` + core `courier_logic`: stealth: carry a letter
- `court_swipe` + core `court_logic`: decisions at court
- `crossbow` + core `crossbow_logic`: the Co Loa crossbow (route `crossbow_game`)
- `crossroads`: decide in a historical situation
- `crossword` + core `crossword_gen`: crossword of one era
- `day_in_life` + core `day_in_life`: a day in the past
- `detective` + core `detective_logic`: history detective
- `dike` + core `dike_logic`: build the dike
- `drum` + core `drum_logic`: repeat the drum pattern
- `duel`: quiz duel on one device
- `envoy_duel` + core `envoy_duel_logic`: dialogue at foreign courts
- `era_runner` + core `era_logic`: run along the timeline
- `excavation` + core `excavation_logic`: dig like an archaeologist
- `factcheck` + core `factcheck_gen`: find the wrong statement
- `family_quiz` + core `family_quiz`: a child and an adult play together
- `festival` + core `festival_logic`: five village-festival games
- `folk_games` + core `oan_quan_logic`: O an quan and other folk games
- `game_picker` + core `picker_logic`: three questions, three suggestions
- `guess_year` + core `guess_year`: guess the year
- `hai_nua_ban_do` + core `hai_nua_ban_do`: two halves of one map, for two
- `hero_match` + core `hero_match`: which figure are you like
- `hoi_chuyen_ong_ba` + core `hoi_chuyen_ong_ba`: interview an elder
- `in_tranh_dong_ho` + core `in_tranh_dong_ho`: print a Dong Ho picture
- `jigsaw` + core `jigsaw_logic`: jigsaw of an episode picture
- `map_legend_reader` + core `map_legend_reader`: legend and directions of a map
- `map_trail` + core `map_trail`: follow a campaign route
- `mapquiz` + core `mapquiz_gen`: put place names on the map
- `march_run` + core `march_run_logic`: roguelite march
- `match_three` + core `match_logic`: match three
- `memory`: find the pairs
- `merge_eras` + core `merge_logic`: 2048 through the eras
- `millionaire` + core `millionaire_logic`: 12 questions, a ladder
- `mini_museum` + core `mini_museum`: set up a museum
- `minigames`: who, where, true or false
- `minigames2`: cause, era
- `mutators` + core `mutator_logic`: mutator challenge
- `nong_lich` + core `nong_lich`: a lunar year on the farm
- `order_game`: put episodes in order (route `order`)
- `party` + core `party_logic`: party quiz for 2 to 4
- `picquiz`: guess the story from a picture
- `pottery` + core `pottery_logic`: pottery wheel
- `river` + core `river_logic`: row down the river of history
- `role_story` + core `role_story_logic`: choose a path as an ordinary person
- `sorter` + core `sorter_gen`: sort the sources
- `sound_clue` + core `sound_clue`: listen and guess
- `source_types_lab` + core `source_types_lab`: kinds of sources
- `spotdiff` + core `spotdiff_gen`: spot the difference
- `supply_run` + core `supply_logic`: plan supply routes
- `tactics_grid` + core `tactics_grid_logic`: turn-based tactics on a 7 x 5 grid
- `teach_pupil` + core `teach_logic`: teach a little pupil
- `tide_game` + core `tide_logic`: plant stakes, wait for the tide
- `timeline_twist` + core `timeline_twist`: timeline card game
- `trade_ports` + core `trade_logic`: trading between ports
- `tunnels` + core `tunnels_logic`: maze in the tunnels
- `village` + core `village_logic`: build a village
- `wall_defense` + core `wall_defense_logic`: hold the wall, lane by lane
- `whoami`: clues about a person
- `word_chain` + core `word_chain_logic`: chain of history names
- `word_guess` + core `word_guess_logic`: a secret word a day
- `year_ladder` + core `year_ladder`: which came first
