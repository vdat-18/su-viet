# 09 - Cảm giác đòn đánh / Combat feel: "Khắc, in, đóng triện" (carve, print, stamp)

Follows `00-huong-thiet-ke.md` (tokens, type, motion). In battle the sheet is being printed while you fight: a hit is a
**chisel cut** (nhát khắc), a kill leaves an **ink blot** (vết mực), a cleared wave gets a **seal** (triện son). Flat ink, hard
edges, an `INK` keyline under every light shape; marks end by **shrinking**, never by a long alpha fade. No shader, no glow.
Scope: `src/game/run.gd` (overlay + boss bar), `unit.gd`, `flagship_boss.gd`, `boss_art.gd`, `elites.gd`, `draw_kit.gd`,
`src/core/fx.gd`, two new files. Battle runs on the fixed 1280x720 canvas (`UI.fit_canvas(win, true)`, KEEP aspect).

## 1. Today, and why it falls flat
1. Hit spark = `_particle(pos, cream, 3)`: three 2-6 unit discs at random angles (1-3 css px on a phone). No direction, no shape, the same for arrow, blade and finisher. A kill throws 22 more of them.
2. The hit flash is invisible: `unit.gd` lerps the tint to white, a no-op on untinted sprites. Enemy bars are 6 units, no keyline.
3. Numbers: engine fallback font 26, one per hit at a random x, 0.9 s alpha fade; a crowd turns to mush. A stake hit is gold colour only.
4. Warnings: archer aim line 1.5-3 units (under 2 px on a phone); the old boss charge line flickers at 4 Hz; "danger" and "strike now" rings differ by colour alone.
5. Missing beats: a cleared wave drops straight into the quiz panel; the boss bar is a bare 600x24 strip (15-unit caption, no hit reaction); the 44-unit banner at `H * 0.38` covers the hero; low health only brightens the HP bar; a hurt is a full-screen red wash (nothing at all under reduced motion).

## 2. Target design
```
1280x720 (desktop, web)                                                                              units
+---------------------------------------------------------------------------------------------------------+ 0
|[♥ ▓▓▓░░░ ▲24] [◎135]            [ ĐỢT 2/3 · hint ]                 [objective plate]           [II]   |
|# A danger frame, 10 thick, all four edges (low health / hurt)                                          #|
|#═══ B banner band, full width, y 150..290 max ═══════════════════════════════════════════════════════ #|
|#          AN DƯƠNG VƯƠNG VÀ THÀNH CỔ LOA  (Phudu 44)   ·   objective line (SemiBold 24)               #|
|#                                   C wave seal 148 @ (640, 250)                                        #|
|#                                                   D "36!"        E ✸ sun star r54                     #|
|#                         hero ☺ ⟋F cut 44x6 + chips        ▭▭▭▭ H unit bar 8 high                      #|
|#                         G x12 ▁▁▁                          ◌ I danger ring (teeth)   ◎ J opening ring  #|
|#              ┌ K boss plate x324..956 y612..708 ─────────────────────────────┐                        #|
|#              │ ⛨  TÊN CHỦ TƯỚNG (Phudu 26)  [● Lịch sử]                      │                        #|
|#              │ [▓▓▓▓▓▓▓▓▓▓▓▓▒▒▒◆░░░░░░░░░░◆░░░░░░░░░░]  600x24, y 656         │                        #|
|#              │ Chiêu thức là thiết kế của trò chơi • Moves are game design 16 │                        #|
+---------------------------------------------------------------------------------------------------------+ 720
844x390 phone: the same canvas pillarboxed to 693x390 css px (1 unit = 0.54 px), touch controls on top
+----------------------------------------------------------------------+
|[♥ ▓▓░ ▲24][◎135]       [ ĐỢT 2/3 ]              [objective]     [II] |
|#        [ touch hint plate, 28 ]                                    #|
|#═══ B band: top = max(150, bottom of hint/tut plate + 10) ═════════ #|
|#                    C seal 148                          (stake r66) #|
|#           hero ☺ x12        ▭▭▭ enemy               (special r48)  #|
|# (stick)  ┌ K plate x340..888 (ends 16 before dash) ┐           (attack|
|#          │ ⛨ TÊN CHỦ TƯỚNG [●]   bar 516x24        │ (dash r66)  r90) |
|#          │ caption: current language only, fs(18)   │                 |
+----------------------------------------------------------------------+
```
Phone floors: numbers >= 24 units (13 px), words >= 30, boss name 26, every stroke >= 4 units over a 6-7 unit `INK` underlay.

| ID | Element | Size | Tokens | Shape / ornament |
|---|---|---|---|---|
| A | Danger frame (HUD) | 10 thick + inner keyline 2 | `Pal.pick("bad", UI.RED)`; keyline `INK` | edge only: the field stays readable. Pairs with a `UI.mark("warn", 24)` left of the HP number (never colour alone) |
| B | Banner band | full width, text height + 24 | fill `Color(HUD_BG, 0.82)`, top and bottom rule `Color(GOLD, 0.85)` 2 | title Phudu 44 `PAPER_LIGHT` + misprint `RED` (4, 5), 1 line; sub SemiBold 24 `GOLD_LIGHT`, max 2 lines. No outline needed on lacquer |
| C | Wave seal | 148, at (640, 250), -4 degrees | `RED`, label `PAPER_LIGHT`; plate ghost `Color(RED, 0.30)` | `UI.seal` recipe: 2 Phudu lines ("ĐỢT 2" / "XONG!"), font shrinks until the widest line <= 78% of the seal (floor 30). Bilingual: other language as SemiBold 22 `PAPER_LIGHT` + ink outline 6 under it |
| D | Numbers and words | table below | | |
| E | Sun star (finisher, combo x10) | r 54 (r 60 `INK` under-star) | `GOLD` | 12 rays (the Đông Sơn drum face): triangles from 0.38 r to r + centre disc. Celebrates the hero's skill; never drawn on a fallen figure |
| F | Cut mark + chips | slash 44x6 over 50x12; chips 5-7 squares | slash `PAPER_LIGHT` over `INK`; chips 2 `PAPER_LIGHT` + 1 tone (`GOLD` staked / finisher, else `PAPER_LIGHT`) | slash along the blow +-0.5 rad at the enemy edge facing the attacker; 3 chips in a +-35 degree cone along the knock-back |
| G | Combo | Phudu 26 / 30 / 34 / 38 (step per 10) + timer bar 48x5 | `GOLD_LIGHT`, ink outline 8; bar `GOLD` over `Color(INK, 0.8)` | under the hero; bar = `combo_t / 1.8` |
| H | Unit health bar | max(2 r, 44) x 8 | keyline `INK` (rect grown 2), track `Color(HUD_BG, 0.7)`, fill `Pal` bad (enemy) / `JADE` (ally, target), lost chunk `PAPER_LIGHT` | chunk shows while `flash > 0`; champion keyline `GOLD` |
| I | Danger telegraph | ring, lane or line | fill `Pal` bad 0.22, growing inner fill 0.34; rim `Color(INK, 0.8)` 6 + bad 3 | **teeth**: 8 inward triangles (12 wide, 10 deep) on every danger ring; lanes end in 3 chevrons; aim line 4 over 7, dashed (<= 12 dashes) while tracking. Last 0.2 s (`AIM_LOCK`): rim 5 with a `PAPER_LIGHT` core 2, line solid + 14-unit arrowhead |
| J | Opening ("strike now") | ship radius + 14 and + 22 | `GOLD` over `Color(INK, 0.8)` | **double ring, no teeth** + the existing 120x8 timer bar. Teeth = it hurts, double = hit it |
| K | Boss plate | bar rect grown 16 (desktop); touch: plate = clamped rect, bar inset 16 | L3 lacquer: `Color(HUD_BG, 0.82)`, rim `Color(GOLD, 0.85)` 2, radius 12 | name Phudu 26 `PAPER` + misprint `RED` (2, 3); bar track `Color(0, 0, 0, 0.55)`, fill `Pal` bad, lag chunk `GOLD_LIGHT`, ink border 2, radius 8; phase ticks `GOLD_LIGHT` 3 wide, 3 over each edge; a 14-unit lozenge on each tick: `GOLD` + ink 2 = phase ahead, `INK` + `GOLD_LIGHT` 2 = phase broken; shield icon left of the name while `invuln_t > 0` and the fill turns `PAPER_SHADE`; kind chip = `kind_badge` (`PAPER_LIGHT` pill, legend `GOLD_TEXT`), `UI.fs(18)` |
| L | Ink blot (kill) | disc r 22 (heavy 30) | `Color(INK, 0.5)` | under the fading corpse, shrinks to 0 in 0.35 s |

| Number / word | Face, size | Colour | Path |
|---|---|---|---|
| hit; hits on one enemy within 0.25 s **merge** into one growing number | SemiBold 24; 28 from 20; Phudu 34 from 50 | `PAPER_LIGHT`, ink outline 6 | up 26, ease-out 0.45 s, gone at 0.7 s; slots -14 / 0 / +14, never random |
| weak hit (staked, charger open, counter) | same + 4, suffix `!` | `GOLD_LIGHT` | same |
| finisher, dash strike, ambush | Phudu 34 | `PAPER_LIGHT` + ink 8 + `RED` plate (2, 3) | pop 1.3 -> 1 in 0.10 s |
| merit `+3` | SemiBold 24 | `GOLD` | up 34, 0.8 s; `hud_merit` bumps 1.2 -> 1 |
| hero hurt `-12` | SemiBold 28 | `Pal.pick("bad", UI.RED_LIGHT)`, ink 8 | **falls** 18: down = loss, up = gain |
| heal | SemiBold 24 | `JADE_LIGHT` | up |
| word (perfect dodge, counter, guard break, ambush, combo bonus) | Phudu 30 | `GOLD_LIGHT` + ink 8 + `RED` plate | pop, hold 0.7 s; max 2 at once, 32 apart |

Callers keep passing their colours; `_float_text` remaps for contrast over art: `UI.GREEN` -> `JADE_LIGHT`, `UI.RED` / bad ->
`RED_LIGHT`, `UI.PAPER` -> `PAPER_LIGHT`, gold stays; `big` or a non-numeric string -> word style.

## 3. States and motion
| Element | Enter | Idle | Hit | Success | Reduced motion (`Access.reduce_motion()`, incl. `low_fx`) |
|---|---|---|---|---|---|
| F cut, chips | full size on frame 0 | - | slash holds 0.04 s, shrinks from the tail by 0.10 s; chips 160-320 u/s, drag 0.90, shrink to 0 in 0.22-0.35 s | kill: L + 5 chips (heavy 8) | slash static 0.10 s; no chips |
| Unit / boss figure | - | - | over-bright in **two steps**: x1.9 while `flash > 0.75` (0.06 s), x1.35 to 0.5, then normal; squash as today | corpse fade as today | one step x1.35 for 0.10 s, no squash |
| E star | 0.6 -> 1 in 0.08 s | - | holds to 0.14 s, rays fold in 0.04 s | - | static 0.10 s |
| D numbers | pop only for plated ones | rise or fall | merge: value updates, size steps up, age resets to 0.15 s | - | in place, no pop, fade 0.12 s |
| I / J telegraph | on frame 0 | inner fill grows with the wind-up | steady, **never blinks** (the 4 Hz line goes) | hard step to "locked" for the last 0.2 s | same (information, not decoration) |
| K boss plate | rises 16 + fade 0.18 s, bar fills 0 -> 100% in 0.32 s, `horn` | - | fill over-bright x1.6 for 0.05 s; lag chunk waits 0.35 s then drains at 45% of max per s | phase: lozenge turns hollow, 6 `GOLD` chips, plate jolts 6 units 0.18 s, `boss_phase`; kill: plate drops 16 + fade 0.12 s | appears; lag chunk hidden; no jolt |
| B band | wipes in from the left 0.18 s, text rises 12 | holds 1.6 s | - | exits in 0.13 s | fade 0.12 s |
| A frame | hurt: alpha 1.0 for 0.15 s | low health: two hard steps 0.85 / 0.45, one swap per 0.5 s (1 Hz); heart icon 1 -> 1.2 for 0.12 s each second | - | leaves 0.12 s when health >= 30% | steady 0.7; hurt: steady 0.3 s; no heart beat |
| C seal | scale 1.6 -> 1, rotation -12 -> -4 degrees, 0.22 s `TRANS_BACK`; plate ghost settles (8, 8) -> (4, 4) | holds to 0.9 s | at 0.22 s: `stake` (vol 0.6, pitch 1.2), shake 3, 12 `RED` chips, HUD plates jump 4 for 0.10 s, `Haptics.good()` | fades 0.12 s, then the quiz / card panel opens; attack or tap after 0.3 s skips | appears in place, same sound, 0.6 s |

Feel ladder (existing values kept unless **bold**; one row = one event; sounds are the existing `sfx_*`):

| Event | Freeze | Shake | Marks | Sound, haptic |
|---|---|---|---|---|
| arrow hit / blade hit | 0 / 0.035 | 2 | F | `hit` 0.7 |
| finisher | 0.07 | **4** + kick 6 | F + E + 6 chips | `finisher`, **`Haptics.hit()`** |
| kill (light / heavy) | 0.06 | 5 | L + chips, merit `+n` | `splash` / `boom`, **`Haptics.hit()`** |
| perfect dodge | slow 0.35 x 0.22 s | 0 | **gold double ring r 40 -> 78 in 0.18 s** + 2 words | `perfect_dodge`, **`Haptics.good()`** |
| hero hurt | 0.05 | 7 | A flash, 6 `RED_LIGHT` chips, `-n` falls | `hurt`, `Haptics.bad()` |
| boss phase | 0 | 8 | K lozenge, B band | `boss_phase` |
| boss kill | 0.25 | 16 | **paper flash** (view rect `PAPER_LIGHT` 0.5 for 2 frames, once), 24 chips in the five inks, fate card + seal | `boom`, `stake` on the seal |

Safety: one full-view flash per event, at most 3 light flashes per second in total (`Fx.flash_ok()`), none under reduced
motion; nothing blinks faster than 1 Hz. `low_fx` also drops chips to a third, the plate misprints and the paper flash.

## 4. Implementation notes
**Add**
- `src/game/hit_fx.gd` (`extends RefCounted`): `setup(run)`, `cut(at, dir, tone, chips := 3)`, `star(at, r, tone)`, `blot(at, r)`,
  `ring(at, r0, r1, tone)`, `chips(at, dir, tone, n)` (dir `ZERO` = radial), `number(id, at, amount, kind)`, `word(at, text, tone)`,
  `update(delta)`, `active() -> bool`, `draw(o)`. Fixed ring buffers in Packed arrays (cuts 16, chips 96 / 32 `low_fx`, stars 4,
  blots 12, rings 4, numbers 24 / 12, words 4; the oldest is overwritten). Number strings come from a table `"0".."999"` built
  once. Draw order: blots, cuts, stars, chips, rings, then all strings. Quads only through `DrawKit.rect_q / line_q / tri_q / disc`.
- `src/game/battle_hud_fx.gd` (`extends Node`, child of `run.hud`, **not** of `run.ui`): builds A (two border-only `HudSkin.box`
  panels, `visible = false` when off), the band behind `banner`, the boss plate + lag bar + lozenge deco, and the seal.
  API: `hurt()`, `set_low(on)`, `bump_merit()`, `boss_show(bar, name)`, `boss_hit()`, `boss_phase(n)`, `boss_place(x0, x1)`,
  `boss_hide()`, `seal(top, bottom, caption) -> float` (seconds to hold), `banner(title, sub)`, `hide_all()` (state `"end"`).
  Uses `UI.seal` / `UI.stamp` / `UI.misprint` when layer B of doc 00 has landed; until then draw the same recipes locally.
- `draw_kit.gd`: `warn_ring(ci, p, r, k, tone, locked)`, `good_ring(ci, p, r, tone)`, `warn_lane(ci, from, dir, len, width, k, tone, locked)`, `aim_line(ci, a, b, tone, locked)`.
- `src/data/ui/combat.json`: `fx_wave_clear` {"vi": "Xong!", "en": "Clear!"}, `fx_seal_win` {"vi": "Thắng", "en": "Won"}. The seal's first line reuses `endless_wave`.

**Change**
- `run.gd`: `_float_text` and `_particle` keep their signatures (30 and 35 files call them) and forward to `hitfx`; `_damage_enemy`
  (set `e.bar_from`, `hitfx.cut`, `hitfx.number` with the enemy id, star on a finisher; drop the 3 cream discs); `_kill` (blot + chips
  replace 22 discs; boss: paper flash, 24 chips); `_hurt_player`; `_perfect_dodge`; `_add_combo` (star at x10); `_update_fx` (no
  `filter` lambdas); `_redraw_overlay` (`busy` also when `hitfx.active()`); `draw_overlay` (particle and text loops -> `hitfx.draw`,
  boss charge line -> `warn_lane`, combo -> G, hurt rect removed, edge arrows get an ink under-triangle and `Pal` bad);
  `_update_phase`: its five `_cycle_done()` calls become `_wave_cleared()` (holds `_seal_t`; 0 when `bot`, and no seal when
  `boss_dead`: the fate card owns that beat); `_build_hud`, `_update_hud`, `_place_boss_bar`, `_place_bark` (above the plate),
  `_show_banner`, `_show_boss_bar`, `_show_boss_kind` (measure at the label's real size, tokens instead of hex).
- `unit.gd`: flash steps, H, `var bar_from`, `_draw_telegraph` through the DrawKit helpers. `elites.gd`: label `UI.FONT_STRONG` 22
  `GOLD_LIGHT` with a leading `◆`, fire circle -> `warn_ring`. `flagship_boss.gd`: `_draw_lane / _draw_ring / _draw_burst` -> helpers
  (opening = `good_ring`), tick colour and height, caption 15 -> 16 (touch: current language, `UI.fs(18)`), skip hint 20 ->
  `UI.fs(22)`, seal 112 on the fate card at 0.35 s of the hold, the `bm_captured` world text in Phudu via `UI.title_font()`.
- `boss_art.gd`: `maf()` becomes the same two steps; the body shifts 5 units away from the hero while `squash_t > 0`.
- `fx.gd`: `hitstop` draws from a bank (max 0.30 s, refills 0.30 s per real second; x0.5 under `low_fx`); `shake` clamps to 16;
  new `flash_ok() -> bool`. Signatures of `hitstop`, `slowmo`, `shake` stay.

**Must not change (tests)**
- `battle_frame_cost_tests`: `r.parts.clear()` / `r.texts.clear()` (keep both Arrays as members, now always empty); an idle overlay redraws <= 4 times in 30 frames; `_float_text(pos, "x", Color.WHITE)` must redraw it; plates stay baked `HudSkin.box`, not `StyleBoxFlat`.
- `hud_cue_tests`: `hud_hp.modulate` != white under 30%, steady under reduced motion, exactly white above: keep those lines as they are. `hud_ready` is not part of this spec.
- `boss_moves_tests`: its stub run has only `hud_boss`, `_float_text(p, t, c)`, `_show_banner(t, s)`: guard every `run.get("hudfx")`; `test_phase_ticks`: **exactly two children** of `hud_boss`, `position.x + 1.5 == Moves.floor_for(...)`, none after `on_spawn` / `on_kill` (lozenges and lag bar are siblings, never children of the bar); banner order phase 2, phase 3, fate; `opening()` implies `overlay_active()`.
- `run_boss_tests`: static `boss_kind()`; a stub overrides `_show_banner(_a: String, _b: String) -> void`; hold timing (`_hold`, slow motion unless `low_fx`, presses before 1.0 s ignored, `go` once).
- `touch_hud_tests`: the top plate may not intersect any **visible** child of `ui` (so A lives outside `ui`; band, seal and plate are hidden when unused); the hint plate may not touch `hud_boss` / `hud_boss_name`.
- `learning_moment_tests`, `pad_reach_tests`, `risk_choice_tests` call `_cycle_done()` and expect the next panel at once: the seal beat sits before it, never inside. `soak_tests`: `Engine.time_scale == Fx.base_ts` after overlapping `hitstop` / `slowmo`.
- `elite_tests`, `event_tests`, `secret_tests`, `coop_tests` stub `_float_text(_p, _t, _c, _b = false)`: modules keep calling only `run._float_text` / `run._particle`, never `run.hitfx`. `combat_logic_tests` (corpses, `wind_kind`), `boss_art_tests` (`attack_amount`, `draw_boss` false for boats), `combat_sfx_tests` (no new sound ids), `palette_tests`, `gold_text_tests`.
- Node name `"Kind"` under `hud_boss_name`; members `banner`, `hud_boss`, `hud_boss_name`; `LOW_HP = 0.3`. No history text is touched.

**Performance limits**
- Nothing is allocated in `hitfx.update` / `draw` or in `_update_hud` (no Dictionary, Array, String, lambda); `str()` only when an event creates a number above 999.
- Overlay cost at full pools: <= 300 quads in one dot-texture batch + <= 60 `draw_string` calls; at most 2 extra batches against today's overlay. No `draw_circle`, `draw_colored_polygon` or `draw_arc` in new code (`circle_line` keeps its own fallback above r 110).
- HUD effects only write `modulate`, `value`, `position`, `scale` on existing nodes; tweens are per event, <= 0.5 s, never looping; the 1 Hz danger step is a compare on `Time.get_ticks_msec()`.
- No shader, no `CPUParticles2D`, no new texture beyond the DrawKit dot and ring caches. `battle_budget_tests` thresholds stay.

## 5. Work split
| Task | Files | Acceptance |
|---|---|---|
| T1 Hit marks and numbers | NEW `src/game/hit_fx.gd`, NEW `tests/hit_fx_tests.gd` | Headless: 500 mixed calls keep every pool at its size; two `number()` calls on one id within 0.25 s give one entry with the sum; `active()` is false 1.0 s after the last call; under `low_fx` the chip count is a third. Shot (driver test scene): slash, 3 chips, star and "36!" all readable at 693x390 |
| T2 Telegraph and unit paint | `src/game/draw_kit.gd`, `unit.gd`, `elites.gd`, `flagship_boss.gd`, `boss_art.gd` | Headless: `boss_moves_tests`, `elite_tests`, `boss_art_tests`, `combat_logic_tests`, `battle_frame_cost_tests` pass; a new check draws each helper on a counting canvas (the `test_quad_helpers` pattern). Shot: ep11 boss "rain" warning shows teeth, the opening shows a double gold ring; in a greyscale copy the two still differ; archer aim line visible at 693x390 |
| T3 HUD beats | NEW `src/game/battle_hud_fx.gd`, NEW `tests/battle_hud_fx_tests.gd`, `src/data/ui/combat.json` | Headless: frame hidden at start; `set_low(true)` shows it and it is not a child of `ui`; `seal()` returns 0.9 (0.6 reduced); the lag bar reaches the bar value within 2.6 s; both new keys have vi and en. Shot: boss plate at 1280x720 and 693x390 (touch, right- and left-handed): inside the dash clamp, name not clipped |
| T4 Freeze bank | `src/core/fx.gd`, `tests/soak_tests.gd` (one added case) | Headless: ten `hitstop(0.1)` calls in one second freeze <= 0.30 s in total; `time_scale` returns to `base_ts`; `flash_ok()` is true at most 3 times per second and false under reduced motion |
| T5 Wiring (after T1-T4) | `src/game/run.gd` | Headless: all suites listed in section 4; new: after `_damage_enemy` `hitfx.active()` is true and `texts` / `parts` stay empty; with `bot` the wave ends with no hold; without, `state` is still `"play"` 0.5 s after the last kill and `"quiz"` by 1.2 s; `_cycle_done()` called directly opens the panel at once. Shots: `vi` + `lowfx`, mid-fight, at 1280x720 and 844x390: a crowd of 20 shows separate numbers; the banner no longer covers the hero; low health shows the frame and the warn mark |

T1-T4 touch disjoint files and can run in parallel; T5 is the only one that edits `run.gd`.

## 6. The one "wow", and what is left out
**Đóng triện (the stamp).** When the last enemy of a wave falls, the fight holds for one breath and a red seal slams onto the
sheet: 1.6 -> 1 with a twist, its ink ghost settling under it, the woodblock thunk, a 3-unit shake, twelve red chips, the HUD
plates hopping once. It is the workshop's own gesture for "done", it fills the emptiest moment of the current loop (kill ->
quiz with nothing between), it costs one node and one tween, and the same stamp lands on the boss's fate card.

Left out on purpose: screen-space shaders (chromatic split, blur, desaturation at low health); a white full-screen flash;
blood; zoom punches on the camera (a canvas re-transform every frame on weak phones); numbers flying into the HUD; trails
on every arrow; critical-hit randomness (no such rule exists); new sounds or a heartbeat loop (no asset, and nothing may
loop); per-hit haptics (finisher, kill, hurt only); idle shimmer on plates; any change to damage, timing or history text.
