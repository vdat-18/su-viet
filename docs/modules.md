# Battle modules (hooks in `src/game/run.gd`)

`run.gd` loads optional modules with `_module(path)`. A missing file, or a file that does not parse, simply turns the feature off. Every hook is optional: `run.gd` calls a method only when the module has it (`has_method`). Modules get `run` set (a property named `run`) before anything else is called.

| Module | File | When loaded |
|---|---|---|
| Episode rule | `src/game/rules/<mode.rule>.gd` | episode JSON has `mode.rule` (any value except `"line"`, which is built into run.gd for ep15) |
| Side objective | `src/game/objectives.gd` | always (it decides itself whether the episode has one, from `src/data/side_objectives.json`) |
| Coach (tactical tips) | `src/game/coach.gd` | always, except in bot runs |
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

## Useful run.gd state

`run.player`, `run.enemies`, `run.army` (`allies`, `command()`), `run.terrain` (`is_hidden(p)`, `cover(p)`, `push_out(p, r)`, `entry_points()`), `run.squads`, `run.boss`, `run.target`, `run.cycle`, `run.cycles`, `run.time_total`, `run.WW/WH`, `run.bot`, `run.land`, `run.fog`. Helpers: `run._float_text(p, text, color)`, `run._particle(p, color, n)`, `run._spawn(kind, at)`, `run._kill(e)`, `run._end_run(win)`, `Fx.main.toast(text, color)`, `Sfx.play(name)`, `UI.GOLD / UI.RED / UI.GREEN / UI.PAPER / UI.INK`.

## Strings

`Loc` reads `src/data/ui.json`, then merges every `src/data/ui/*.json` on top. Each feature keeps its own strings file (`src/data/ui/<feature>.json`, `{"key": {"vi": "...", "en": "..."}}`), so features can be built at the same time without editing the same file.

## Testing

`bash tools/godot.sh --headless --path . --quit-after 6000 -- --scene=run --ep=<id> --bot --ts=8` and look for `SCRIPT ERROR`, `Parse Error` and the `BOT END` line. Always pass `--quit-after`. "RID leaked" lines are noise.
