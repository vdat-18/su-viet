# Battle modules (hooks in `src/game/run.gd`)

`run.gd` loads optional modules with `_module(path)`. A missing file, or a file that does not parse, simply turns the feature off. Every hook is optional: `run.gd` calls a method only when the module has it (`has_method`). Modules get `run` set (a property named `run`) before anything else is called.

| Module | File | When loaded |
|---|---|---|
| Episode rule | `src/game/rules/<mode.rule>.gd` | episode JSON has `mode.rule` (any value except `"line"`, which is built into run.gd for ep15) |
| Side objective | `src/game/objectives.gd` | always (it decides itself whether the episode has one, from `src/data/side_objectives.json`) |
| Coach (tactical tips) | `src/game/coach.gd` | always, except in bot runs |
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
| `draw_world(canvas)` | in run `_draw`, above the background, below units | draw with `canvas.draw_*` in world coordinates |
| `draw_overlay(o)` | on top of units | world coordinates |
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

## Boss arena ("Đấu trường thủ lĩnh", route `boss_rush`, strings `br_*`)

`src/core/boss_rush_logic.gd` (pure, `tests/boss_rush_tests.gd`) lists every episode's boss, builds args and records `br_best` {episode id or "chain": best winning seconds}, `br_runs`, `br_wins`; the screen is `src/ui/boss_rush.gd`. It starts `Fx.goto("run", {"episode", "boss_only": true, "no_brief": true, "back": "boss_rush", "br_back"})` (bot / QA: `--boss-only`). In run.gd `boss_only` forces `cycles = 0` (the boss cycle starts at once), no waves, no boss escort, no defend target, no side objective, no rule module, no briefing, no tutorial / adaptive help, at most 4 allies, and does not count in `runs`. `_end_run` returns early to `_end_boss_only(win)` (after the mutator check): nothing of the campaign changes (no stars, done, merit, wins/deaths).
Chain: extra args `chain` (episode ids), `chain_i`, `chain_t` (seconds so far) and `carry_hp` (hero health fraction, min 25% on arrival). After a win with bosses left, `_end_boss_only` re-enters `run` with the next episode; at the end (or on a loss) it goes to `boss_rush` with `result` (`BossRush.finish(key, win, seconds, diff)`).

## Useful run.gd state

`run.player`, `run.enemies`, `run.army` (`allies`, `command()`), `run.terrain` (`is_hidden(p)`, `cover(p)`, `push_out(p, r)`, `entry_points()`), `run.squads`, `run.boss`, `run.target`, `run.cycle`, `run.cycles`, `run.time_total`, `run.WW/WH`, `run.bot`, `run.land`, `run.fog`. Helpers: `run._float_text(p, text, color)`, `run._particle(p, color, n)`, `run._spawn(kind, at)`, `run._kill(e)`, `run._end_run(win)`, `Fx.main.toast(text, color)`, `Sfx.play(name)`, `UI.GOLD / UI.RED / UI.GREEN / UI.PAPER / UI.INK`.

## Strings

`Loc` reads `src/data/ui.json`, then merges every `src/data/ui/*.json` on top. Each feature keeps its own strings file (`src/data/ui/<feature>.json`, `{"key": {"vi": "...", "en": "..."}}`), so features can be built at the same time without editing the same file.

## Testing

`bash tools/godot.sh --headless --path . --quit-after 6000 -- --scene=run --ep=<id> --bot --ts=8` and look for `SCRIPT ERROR`, `Parse Error` and the `BOT END` line. Always pass `--quit-after`. "RID leaked" lines are noise.
