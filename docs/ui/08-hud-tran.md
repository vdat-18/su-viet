# 08 - HUD trận đánh / Battle HUD: "Bộ sơn then" (one lacquer set over the picture)

Follows `00-huong-thiet-ke.md` (tokens, L3 lacquer recipe, type floors, motion). Scope: `src/game/run.gd` (`_build_hud`,
`_update_hud`), `hud_skin.gd`, `touch_controls.gd`, `target_watch.gd`, battle toasts in `main.gd`. `coach.gd` and
`objectives.gd` only feed text and are not edited. Units are canvas units. **Fact that fixes the phone layout:** a battle
runs `UI.fit_canvas(win, true)`, so the canvas is always 1280x720 (KEEP). An 844x390 phone shows the same coordinates at
`k = 0.542 css px / unit` (693x390 picture, 75 px bars left and right); what changes is the touch profile (`hud_touchy`).

**Newer than this page (look of 2027):** the black plates are now red-brown lacquer boards with scooped corners, the hero
plate is 234 wide with the small map hung under it at the same width, bars run in a gold-lined well, the studs of the phase
plate are gone and the boss plate is 70 high. See `20-3d-dep.md`, "Giao diện trên hình 3D"; sizes and colours below that
differ are history. Order of pieces, states, motion and tests below still hold.

## 1. Today, and why it falls flat (`vi_run_short.png`, `tools/.cache/review/battle18.png`, `mob_after.png`)
- Four black boxes of four heights (78 / 74 / 64-110 / 44) with four top edges (6, 8, 10, 12) and no shared row: it reads
  as a debug overlay on top of the folk-print field. The phase box even sits 8 units off centre (400-864).
- Two bars with no identity: health is a plain red pill, the special meter an 18-unit sliver with a 14-unit label (under
  the 16 floor) and no icon; fills are literals (`d8402a`, `e8b020`, `6b4a2a`), borders 1 unit.
- The phase box is a junk drawer: title, tide bar and an 18-unit hint in one plate on keyboard; on phones the hint is a
  second gold-rimmed plate, set in Phudu (28 >= `TITLE_SIZE`) although it is running text.
- Objectives are 16-unit gold lines, right-ragged, glued with `\n`; "done" is only a word. Order buttons mark the
  current order by dimming the other two to 0.72, so two of three look disabled.
- Thumb controls are flat see-through discs in literal colours with no press feedback and an idle stick ring at 14%
  alpha; they cost about 12 draw calls. Toasts carry their role by border colour alone. The target bar uses pure black/white.

## 2. Target design
One row of lacquer plates along the top, all starting at `y = 8`, first text row centred on `y = 31`; nothing else is
dark. Recipe for every plate (00, section 5 L3): fill `HUD_BG` a 0.82, rim `Color(GOLD, 0.85)` 2, radius 12, pad 12 x 7.2.
Text on plates: `PAPER`, `GOLD`, `GOLD_LIGHT`, `JADE_LIGHT`, `RED_LIGHT` only, **no outline** (outline stays on text that
floats over art: banner, boss name, thumb labels). Numbers: BVP SemiBold 22. Captions: 18. Titles: Phudu 26, glyph spacing +1.

### 2a. 1280x720, keyboard / gamepad
```
 x 12            370   408                      872    >=900            1204 1212  1268
y8 +-P1 hero-------+   <>+-P2 phase--------------+<>      +-P4 goals------+  +P5-+
   |(h) [=======..] 100|  |      DOT 1/3          |       |(s) 6  Si khi dich 100%|  | II |
   |(*) [====......]   |  |      (o)(O)( )        |       | Dich vao ai 9%: cho!  |  +----+ y64
   |(c)120 (/)8/8 Con nuoc 1/3| +-----------------+ y82   |<> Phu: doi truong 0/3 |
   +---------------+ y102  +-P3 hint strip (when text)-+ y88+  +---------------+
y116 +minimap 224-+          [ toast ] [ toast ] [ toast ]             +-P6 1 Theo ta v-+ y>=96
     |            |               (470 wide, centred)                   |  2 Giu tran     |
     +------------+                                                     |  3 Xung phong   | y280
                              BANNER (Phudu 44, y 274, unchanged)
y570 +-bark 620x110+----+      boss name (y 624)
     +------------------+      [==== boss bar 600x24, y 656 ====]      [ San sang! 210x56 ] (1058, 652)
```
| Id | Node | Rect | Content and tokens |
|---|---|---|---|
| P1 | `hud_top` | (12, 8), about 358 x 94, bottom <= 108 even at text scale 115 | Grid 3 cols, h-gap 8, v-gap 2. Row A: heart icon 26, **HP bar** 240x24, `hud_hp_text` 22 SemiBold `PAPER`, min width 48, right aligned. Row B: **drum-star** icon 24, **special bar** 240x20, empty cell. Then gap 4 and stats row: coin 26 + `hud_merit` 22 `GOLD` (min 40), stake 26 + `hud_stakes` 22 `PAPER` (tide only), `hud_cycle` 18 `PAPER` |
| P2 | `hud_tb` | (408, 8), 464 wide (true centre), about 74 high | `hud_phase` Phudu 26 `PAPER` (`GOLD_LIGHT` on the boss cycle), centred. Second row, 20 high: wave pips centred; in tide levels `[tide gauge 350x20][gap 16][pips]`. Ornament: two gold lozenge studs 12 (`GOLD`, `INK` keyline 2) centred on the left and right rim |
| P3 | `hud_hint_plate` | under P2 + 6, width <= 560, placed by `_place_hint()` | **Now for every input.** Bare lacquer: `HUD_BG` a 0.72, no rim. `hud_hint` BVP SemiBold 22 `PAPER`, centred, wraps, <= 3 lines. Hidden when the text is empty |
| P4 | `hud_info` | right edge at `W - 76`, y 8, width 180-304 | Left aligned, gap 4. `hud_allies` row: shield 26 + SemiBold 20 `PAPER`. `hud_rule` 18 SemiBold `GOLD_LIGHT`, wrap 280. NEW `hud_side` 18 `PAPER` with a 14-unit lozenge pip in front |
| P5 | pause | (1212, 8) 56x56 | `II`, `HudSkin.button` face (was 52x44, under the 56 rule) |
| P6 | `hud_cmd` | x 1088, y `max(96, hud_info bottom + 8)`, 180x56 each, gap 8 | Label 20 SemiBold. Current order = pressed face (`INDIGO`, `PAPER_LIGHT` label, leading "✔ "); the other two are normal blocks at full colour. No modulate dimming |
| - | `ready_btn` | (1058, 652) 210x56 | The only red primary of the HUD (`RED` face, `RED_DEEP` band, `PAPER_LIGHT` label) |
| - | minimap | (16, 116) 224 wide | Fill `Color(PAPER, 0.85)`, frame `INK` 2, camera box `INK` 2; dots: hero `GOLD` + `INK` rim, allies `Pal "ally"`/`JADE`, enemies `Pal "bad"`/`RED`, target `INDIGO` square, scrolls `GOLD_TEXT` |

**Bars** (HP, special, boss, tide; all through `HudSkin`): track `Color(0, 0, 0, 0.55)`, `INK` border 2, radius 8.
- HP fill `Pal.pick("bad", UI.RED)` with one flat 3-unit `RED_LIGHT` stripe baked into the top slice (two inks, no
  gradient; default palette only). Ticks at 25 / 50 / 75%: three 2-unit `Color(HUD_BG, 0.5)` atlas quads, drawn once.
  A **damage ghost** bar in `RED_LIGHT` sits behind the fill (section 3).
- Special fill `GOLD`. `hud_ready` stays inside it: SemiBold **16** `INK` (drop to plain 16 when `UI.fs(16)` is wider than 232).
- Tide fill keeps the allowed water blue `3b6fb5`. A 14x16 `PAPER_LIGHT` wave-crest sprite rides the leading edge: it
  faces right on `rise`, left on `ebb`, hidden on `prep` / `high`. One 2-unit `GOLD` tick at 40% is the stake line (the
  0.4 already used by `_place_stake` and `Stake._draw`; hoist it to `const STAKE_LINE`).
- Boss bar fill `Pal.pick("bad", UI.RED)`; the kind chip is 18 (was 16) on `PAPER_LIGHT` + `INK` 2, text `GREEN` / `GOLD_TEXT` / `INDIGO`.

**Wave pips** (00 `UI.pips`, lacquer version, 18 units, gap 10, one per cycle; hidden when `endless`, `cycles <= 1` or
`cycles > 6`): done = old coin (`GOLD` disc, `INK` ring 2, square hole); current = `GOLD_LIGHT` ring 3 with a centre dot;
to come = `PAPER_SHADE` ring 2, hollow. A level with a boss adds a lozenge-shaped last pip. Shape carries the state.

**Objective pip** (`hud_side`): hollow `GOLD` lozenge while open; filled `JADE_LIGHT` lozenge with a tick when
`side.done()`, and the line turns `JADE_LIGHT`. The words from `hud_text()` (" - xong!") are untouched.

**Toasts** (00 recipe: `PAPER_LIGHT`, role border 3, block shadow, `INK` 21, alpha 1.0): column 470 wide, centred, top =
`max(96, lowest of P2 / P3 / ready / tutorial + 8)` (existing rule). At most 3: a fourth frees the oldest. A leading 24
icon by role, chosen from the colour the caller already passes: `GREEN` lantern (coach and tips), `RED` `UI.mark("warn")`,
`GOLD` coin, `INDIGO` scroll, `INK` none. The coach keeps its "prefix: text" wording.

**Target watch** (world space): bar 140x14, track `Color(HUD_BG, 0.82)` + `INK` 2; fill `Pal.pick("ally", UI.JADE)` above
50%, `Pal.pick("warn", UI.GOLD)` to 25%, `Pal.pick("bad", UI.RED)` below; label 18 SemiBold `PAPER` with `INK` outline 6;
edge arrow `JADE_LIGHT` with `INK` keyline 3. No pure black or white.

**Paint only:** banner gets a `RED` misprint (2, 3) and keeps outline 14; tutorial box becomes `PAPER_LIGHT` + `RED`
border 3 + block shadow, skip button quiet; bark panel follows the central sheet restyle.

### 2b. 844x390 phone (same canvas, touch profile; right-handed, size "m"; left-handed mirrors x as today)
```
 x 12           370   408                 872  >=884      1188 1196  1268
y8 +-P1 (same)----+  <>+-P2 (same)----------+<>   +-P4------+  +-P5 72x64+
   +--------------+    +--------------------+ y82 +---------+  +---------+ y72
y116 +minimap+        +-P3 hint, 28 SemiBold, <= 640 wide-+     +-P6 180x64 x3, gap 12-+ y>=96
     +-------+        [ San sang! 210x72, centred, under P3 ]   +----------------------+ y<=312
                      [ toasts ]                                        ( STAKE r89 ) tide levels only
                                                       ( SPECIAL r89 )    1157,387
        .  <>  .                                         947,429
      <> ( o ) <>   idle stick ring r90        bark 420-580 wide
        .  <>  .    at 150,570                             ( DASH r89 )   (  ATTACK r90  )
                                                             947,630          1150,590
```
- Sizes on the glass: 18 units = 9.8 px (captions; 21 = 11.4 px at the phone default text scale 115), numbers 22 -> 25 =
  13.7 px, hint 28 = 15.2 px, order buttons 180x64 = 98x35 px, pause 39x35 px, every thumb button >= 96 px (`MIN_PX`).
- Thumb geometry is **not redesigned**: `_btn()`, `_stick_home()`, `_r()`, `MIN_PX`, `MAX_R` stay byte for byte. At
  1280x720 with touch (tablet, k >= 1) the same code gives attack (1150, 590) r 90, dash (970, 630) r 66, stake
  (1180, 410) r 66, special (970, 492) r 48.
- Zones: left half = stick (any touch there starts it); right cluster x >= 859, y >= 299; orders column x 1088-1268 ends
  at y 312 and is 183 units from the special button; stake and orders never coexist (tide levels have no army).
  P4 ends at `W - 92`, P5 at (1196, 8). `ready_btn` and `tut_box` stay under the phase plate, never at the bottom.

| Control | Face (atlas disc, alpha 0.62 idle, 0.92 pressed or high contrast) | Rings | Label (`tc_*`) |
|---|---|---|---|
| Attack | `RED` | `INK` keyline 4 at r; inner rule 2 at r - 8, `PAPER_LIGHT` | 28 SemiBold `PAPER_LIGHT`, `INK` outline 6 |
| Dash | `INDIGO` | same | 26, same |
| Stake | `GOLD` | same, rule `INK` | stake icon 40 above, 24 SemiBold `INK`, no outline |
| Special | `HUD_BG`, rim `GOLD` 2 | charge arc `GOLD` 6 at r - 6, from 12 o'clock, clockwise | drum star 0.7 r behind; 22 `PAPER`, `GOLD_LIGHT` when ready |
| Stick idle | `PAPER_LIGHT` a 0.14, r 90 | `INK` 3 a 0.45; four `GOLD` lozenges 10 at N E S W; knob ghost r 36 | - |
| Stick held | `PAPER_LIGHT` a 0.22 at the touch point | `INK` 4; knob r 36 `RED` a 0.9 + `INK` 3 + `PAPER_LIGHT` rule | - |
| Practice ring | (`Ring`, geometry unchanged) | `INK` 13 under `GOLD_LIGHT` 7 | - |

## 3. States and motion (durations and easings from 00, section 8)
| Element | Enter | Idle | Event | Reduced motion (`ACCESS.reduce_motion()`, includes `low_fx`) |
|---|---|---|---|---|
| Plates P1 P2 P4 P5 | once at battle start: fade 0.18 + 12-unit drop, stagger 0.03 | still | - | fade 0.12, no move |
| HP | - | still; under 30% the existing `hud_hp.modulate` pulse | hit: ghost holds 0.25 s, then shrinks to the new value in 0.32 s cubic-out (one stored tween, killed and restarted); heal: ghost snaps | no ghost; the existing steady tint |
| Special bar + drum icon | - | icon unlit (`GOLD` a 0.4); bar steps on integer change | full: icon turns solid `GOLD_LIGHT` and stamps (1.6 -> 1, 0.22 s, back-out), `hud_ready` shows, existing bar pulse and `special_ready` sound; used: unlit, bar empty | icon swaps colour in place; pulse already static |
| Thumb Special | - | arc redraws when `int(fill * 24)` changes | full: star turns `GOLD`, stamps, one ring grows r -> r + 16 and fades in 0.32 s; tap while charging: nothing (as today) | colour swap only, no ring |
| Thumb Attack / Dash / Stake | - | idle face | press: pressed face on the same frame, rule turns `GOLD`, disc drawn at 0.94; held for Attack, 0.12 s flash for the others | face and rule change only |
| Phase title | - | still | phase or wave change: text swaps, scale 0.92 -> 1 in 0.18 s | swap only |
| Wave pips | - | still | wave cleared: its coin stamps (1.6 -> 1, 0.22 s) + `Sfx.play("stake", 0.6, 1.2)` | coin appears |
| Tide crest | - | follows the value | flips with the phase | same (it is position, not animation) |
| Hint strip | fade 0.12 when the hint key changes | still; the "(12s)" count never animates | - | same |
| Objective pip | - | still | done: pip stamps, line turns `JADE_LIGHT` (existing toast stays) | colour and shape swap |
| Orders | - | current = pressed face | tap: face changes at once (no tween) | same |
| Toast | fade + 12-unit drop 0.18 s | 3.2 s | out: fade 0.3 s | fade only |

High contrast and dyslexia modes: plates and thumb faces opaque, lozenge studs and banner misprint skipped. No idle
tweens anywhere; the two pulses that exist are `modulate` writes inside `_update_hud`, as today. Input is never delayed.

## 4. Implementation notes
**Change**
- `hud_skin.gd`: `plate(child, kind := "rim")` with `"bare"` (bw 0, a 0.72); `bar_fill(color, stripe)`; `sprite(key) ->
  Rect2i` + `draw_sprite(ci, key, rect, modulate)` for `loz`, `coin_done`, `coin_now`, `coin_todo`, `drum`, `crest`,
  `disc` (white, 184 px), `ring4`, `ring2`; `button(b, kind := "")` with a `"primary"` face set. All white-or-token
  sprites baked once, tinted by modulate. Old signatures keep working. No `UI.*` Layer B helper is required.
- `run.gd` `_build_hud()`: P1 grid (keep `hud_hp`, `hud_meter`, `hud_ready`, `hud_hp_text`, `hud_merit`, `hud_stakes`,
  `hud_stakes_box`, `hud_cycle`); ghost = child of `hud_hp` with `show_behind_parent`, it owns the track and `hud_hp`'s
  background becomes empty; P2 at `W * 0.5 - 232`; `hud_hint` always in `hud_hint_plate` with `UI.FONT_STRONG` forced;
  NEW `hud_pips`, `hud_side`, `hud_star`; pause and order sizes; minimap y 116; add new labels to the z 1 list.
- `_update_hud()`: `rule.hud_text()` -> `hud_rule`, `side.hud_text()` -> `hud_side`; info right edge `W - 76` / `W - 92`;
  orders y from 96; ghost and star events inside the existing `hp_i` / `mi` change blocks; `touch.set("special_fill",
  meter / CL.METER_MAX)` there too; pips and crest redraw only when `cycle` / `phase` / `int(tide * 350)` change.
- `_refresh_cmd_buttons()`: `toggle_mode` + `button_pressed` instead of modulate. `_refresh_phase_label()`: text logic
  unchanged, add the swap tween. `_show_boss_kind()`, `Minimap._draw()`, `_draw_plain()`: tokens.
- `touch_controls.gd`: `_draw()` from atlas sprites (fallback to today's `draw_circle` when a sprite is empty); new
  `special_fill` setter and a small child node for the special face so charging never redraws the other buttons; press flash.
- `target_watch.gd` `_draw()`: tokens. `main.gd` `toast()`: icon by colour, cap 3 (shared with the central Layer A pass).

**Must not change (tests that read these)**
- `tests/hud_cue_tests.gd`: `hud_ready` hidden below full, visible when full, text ends with `[key]` on keyboard only and
  is no wider than `hud_meter.size.x`; `hud_meter` and `hud_hp` live under one plate that is a direct child of `ui`; that
  plate touches no other visible child of `ui` (except `touch`, `bark_panel`) and no thumb button, at 1280x720 and 844x390,
  touch on and off; `hud_hp.modulate` rules; `hud_hint.text` has the bound key, never `{key}`; `_hud_text_ms`.
- `tests/touch_hud_tests.gd`: `touch.ring` position / visibility / scale; the first `Button` found in `tut_box` is Skip;
  on touch `hud_hint` font size >= 28 and `hud_hint_plate` is inside 1280x720, under 190 high, clear of `hud_top`,
  `hud_tb`, `bark_panel`, `hud_boss`, `hud_boss_name`, `hud_info`, `ready_btn`, each `hud_cmd`, the minimap (the child
  with a `run` property), all thumb buttons and the stick; plate visible exactly when the text is not empty; hint rules.
- `tests/combat_logic_tests.gd`: `_btn(name) -> Vector3`, `gate`, `special_ready`, `*_pressed`; the four buttons never
  overlap for both hands and sizes s / m / l. `tests/goals_logic_tests.gd`: `edge_point()`, `VIEW`, `MARGIN` 70.
- `tests/battle_frame_cost_tests.gd` (`test_hud_skin`): `HudSkin.box` is not a `StyleBoxFlat`, same region when baked
  twice, `ts == 2.0`, 56 px for radius 12; `icon("heart", 30)` min size; `button()` z 1 with exactly one face child and
  meta `state`; `map_ready()` true (the atlas must keep room). `tests/battle_budget_tests.gd` times `_update_hud()`.
- `tests/run_boss_tests.gd`, `boss_moves_tests.gd`, `battle_focus_tests.gd`, `learning_moment_tests.gd`: `bark_panel`,
  `bark_pic`, `bark_text` (exact bbcode), `hud_boss`, `_show_banner(title, sub)`. `tests/soak_tests.gd`,
  `access_panel_tests.gd`: toasts are direct children of `main.toast_box`. `tests/skill_goal_tests.gd`: `hud_text()`.
- Every Loc key and every history or objective string. Tests run with the default stretch (canvas 1558x720 at 844x390):
  the HUD keeps the `W` / `H` constants, the thumbs keep `get_viewport_rect()`.

**Performance limits**
- Draw calls do not grow: every new piece is a quad of the one HudSkin atlas on z 0, every label on z 1. Thumb controls
  drop from about 12 calls to <= 4 (quads, one arc, labels). New sprites use <= 25% of the 1024x512 atlas.
- `_update_hud()`: nothing new outside the `texts_due` (10 Hz) and integer-change gates; no string building, no node
  creation, no stylebox creation per frame. One stored tween per animated element, reused. No new `_process`, no
  shader, no particles, no full-screen quad.

## 5. Work split
| # | Files | Work | Acceptance |
|---|---|---|---|
| T1 | `src/game/hud_skin.gd`, new `tests/hud_skin_sprites_tests.gd` | sprites, `bar_fill`, bare plate, primary button faces | Headless: every key returns a non-empty cached region; `map_ready()` true afterwards; `box()` region still 56; `test_hud_skin` passes. Look: dump the atlas PNG once, check crisp lozenge, coin, star |
| T2 | `src/game/run.gd`, new `tests/hud_layout_tests.gd` (after T1) | section 2a / 2b plates, bars, pips, hint strip, goals, orders, minimap, paint-only items | Headless, touch on and off: P1, P2, P4, pause share top 8; P2 centre x 640; `hud_hint_plate` exists on keyboard; every visible Label under `ui` >= 18 (`hud_ready` >= 16); pip count == `cycles`; P1 bottom <= 108 at `text_scale` 115; exactly one order button pressed; all section 4 tests pass. Look (`vi_run_play`): one top row, bars with icons, no clipped text in `en`, `big` |
| T3 | `src/game/touch_controls.gd` | faces, charge arc, press flash, stick | Headless: `test_touch_layout`, `test_touch_gate`, `touch_hud_tests` pass; setting `special_fill` redraws only the special node (count `draw` signals); a tap sets and clears the flash. Look (844x390, touch): red / indigo / gold / lacquer buttons, arc at half, gold star when full, lefty mirror |
| T4 | `src/game/target_watch.gd`, `src/main.gd` (`toast` only) | target bar tokens; toast icon and cap of 3 | Headless: `goals_logic_tests`, `soak_tests` pass; four toasts leave three children, a `GREEN` toast has an icon child. Look: coach tip with lantern under the phase plate, nothing over the hero |
| T5 | `tools/smoke_ui_driver.gd` | shots `run_play` (texts filled, meter full, HP 25%, a side goal), 1280x720 and 844x390 with touch, `vi` / `en` / `big` / `lowfx` | The current `run_short` shot shows empty plates and there is no phone battle shot; after T5 each config writes 2 battle PNGs and `*.smalltargets.txt` stays clean |

T1 first; T3, T4, T5 are parallel from the start (T3 falls back to drawn circles until T1 lands; `run.gd` reaches T3
through `touch.set("special_fill", ...)`, which is harmless before T3). T2 follows T1.

## 6. The one "wow", and what is left out
**Trống tuyệt kỹ (the special is a bronze-drum star).** One motif in two places: the star beside the special bar in P1,
and the face of the phone's Special button, where a gold arc winds round the rim as the meter fills, so **the button
under the thumb is its own gauge**. When full, the star stamps to gold like a seal with one ring and the existing sound.
A child sees "ready" without reading or looking at a corner. Cost: one sprite, one arc, a redraw 24 times per charge.

Left out on purpose: hero portrait in P1; floating damage numbers and combo counters; a low-health screen vignette
(full-screen quad); animated or shader water in the tide gauge; idle shimmer on any plate; a fret band on plates (the
pips are the ornament); moving the banner or redesigning thumb geometry (tested, tuned by play); a radial order menu;
a new minimap; per-toast sounds; any new string.
