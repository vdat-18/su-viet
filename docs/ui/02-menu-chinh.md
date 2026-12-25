# 02 - Menu chính / Title screen: "Tờ tranh mở đầu" (the opening print)

Scope: `src/ui/menu.gd`, `src/ui/home_strip.gd`, new `src/ui/title_scene.gd`. Follows `00-huong-thiet-ke.md` (tokens,
recipes, motion) and needs its Layer A + B helpers (`seal`, `lacquer`, `card`, `tone`, `selected`, `button_icon`, `enter`,
`stamp`, new tokens) merged first; this spec edits no line of `ui.gd`. Units are design units on the 720-high canvas.

## 1. Today, and why it falls flat
1. A full-screen brown shade (`Color(0.1, 0.05, 0.02, 0.38)`) dulls the print, and the centre crop cuts the boat; nothing moves.
2. Up to 20 buttons, 19 of them the same beige plate: 3 nav, 5 strip cards, 3-6 utilities, 2-4 "home cards", in two columns.
3. Duplicates: Continue twice (Play + strip card), Today-in-history twice (banner + card), the tip is often "Play next" again.
4. The UI sits on the subject: left column + strip cover the rower, the right column grows down into the sun and the fleet.
5. Logo = outlined text, muddy gold-on-ink subtitle, an 18-unit outlined rank line over art; current language looks disabled.
(QA: the `*_menu.png` shots do not show the HomeStrip that the code builds, and `big_menu.png` is an older layout. Re-shoot first.)

## 2. Target design
Idea: the art is the screen. UI lives in an **L** (top band in the empty sky + a low tray bottom-left); the right-bottom 60%
(sun, fleet, reflection, stakes) and the rower's head and shoulders are never covered. One red block. Everything "today"
is one tray. Scene fit (new): `k = max(W/1024, H/683)`, `off.x = (W - 1024k)/2`,
`off.y = clampf(420 - 400k, H - 683k, 0)` (pins the rower's hat top, source y 400, to canvas y 420). No shade, no tint.

```
1280x720   (1 column = 16 units, 1 row = 36 units)                 x: 60 .......... 800 ........ 1220
+--------------------------------------------------------------------------------+ y 0
|   S U  V I E T  [SI]                             [VI*][EN][o Tim kiem]         | 28   B C | H
|   ============  [TU]                             [Toan man hinh][Thoat game]   | 96
|   (# CUON SU KY XUYEN THOI GIAN #)               (# Hoc vi: Si tu . 0/30 tap   | 136  D | I
|                                                     . 0/300 the Su Ky #)       |
|   [#######  >  TIEP TUC  #######]         sky                                  | 198  E (red, 460x84)
|   [#############################]   ~~~cloud~~~           .-----.    v  v      |
|   | Bai tiep: Hong Bang - Van Lang |                    /  SUN   \     v birds | 288  F
|   [map Chon bai][drum Kham pha][gear Cai dat]          |  o o o o |            | 343  G
|                                                ships -> A  A  A  A  A          | 403
|          /\  hat                    ______________________________ horizon 479 | 420  (keep clear)
|  bamboo (rower: head, shoulders)                   -  =  -   glints            |
|                                                     =  -  =                    |
|  (Hom nay)                                                                     | 538  K
|  [* Goi y   ][* Chuoi   ][book Doa:              /|     /|      /|   stakes    | 568  L (600 wide)
|  [  hom nay ][  3 ngay  ][  hom na:             / |    / |     / | (  ) ripple |
|mute[        ][          ][        :                                            | 696
+--------------------------------------------------------------------------------+ 720
   x 96 ............. 696 (2.5 cards, half-card peek = "this scrolls")

844x390 phone = canvas 1558x720 (1 unit = 0.54 css px; 1 column = 19.5 units; text_scale 115)
+--------------------------------------------------------------------------------+ y 0
|  S U  V I E T [SI]                                [VI*][EN][o Search][Fullscr] | 28
|  ===========  [TU]                                [Install]                    | 96
|  (# THE CHRONICLE THROUGH TIME #)                 (# Rank: Student . 0/30 . #) | 136
|  [######  >  START  ######]                                .------.            | 198
|  [########################]        ~~cloud~~              /  SUN   \   v v     |
|  [map Pick a lesson][drum Explore][gear Settings]        | o o o o o |         | 294
|              /\ hat                    ___________________________ horizon 491 | 420
|   bamboo   (rower)                                  - = -  glints              |
|  (Today)                                                                       | 538
|  [* Today's ][* No streak][book Today][scroll Tod:        /|    /|    stakes   | 568
|mute[  tip   ][  yet      ][ word gue][ in histo:         / |   / |             | 696
+--------------------------------------------------------------------------------+ 720
   x 96+inset ............ 938 (3.5 cards)          right column 560 wide (x 938-1498 less the right inset)
```
Margins: left / right `60 + safe inset`, top 28, bottom 24. Tray left edge is `96 + inset` (the global mute button owns
x 8-84, y 652-712). Width rule: canvas >= 1500 wide -> tray 842, right column 560; else tray 600, right column 420.

| # | Element (node name) | Size and place at 1280x720 | Surface and tokens | Type | Ornament / note |
|---|---|---|---|---|---|
| A | Scene (`Scene` > `Art`, `Live`) | full rect, mouse ignore | `title.webp` fitted as above; nothing over it | - | live overlay, section 3 |
| B | Title (`Logo`) | x 60, y 28, about 250 x 104 | face `PAPER`, outline `INK` 18, shadow `RED` offset (5, 6) with `shadow_outline_size` 18 (else the red plate hides under the ink) | `T_DISPLAY` 84 Phudu | 00 7d "PAPER over art + RED" |
| C | Rank seal (`Seal`) | 76 x 76, 16 right of the title, -4 deg | `UI.seal(text, 76, RED)`, label `PAPER_LIGHT` | Phudu 26, two stacked syllables | the scholar's seal; changes with rank |
| D | Subtitle (`Subtitle`) | gap 4 under title, about 50 high, shrinks to text | `UI.lacquer`: `HUD_BG` 0.94, `GOLD` 0.85 rim 2, radius 12 | `T_H2` 28 Phudu, `GOLD_LIGHT` | reads as a hoành phi board |
| E | Play (`Play`) | 460 x 84, y 198 | `UI.primary`: `RED`, band `RED_DEEP`, label `PAPER_LIGHT`, icon `play` 28 | `T_CTA` 34 SemiBold | the only red block |
| F | Next lesson (`NextCard`), only with progress | 460 x about 43, gap 6 | `UI.card(.., "indigo")`: `PAPER_LIGHT`, `INK` 2, radius 12 | 20 (`UI.fs`) `INK`, one line, ellipsis | not pressable: no side band |
| G | Nav (`Nav`): Pick a lesson, Explore, Settings | height 60, gap 12, natural widths, 12 under F (or E) | `UI.tone` "red" / "indigo" / default `PAPER_DARK` | 20 (`UI.fs`) SemiBold `INK` | icons `map`, `drum`, `gear` 28 |
| H | Utilities (`Utilities`, `HFlowContainer`, aligned end) | 56 high, gaps 12, wraps inside the right column | default blocks; current language `UI.selected` (`INDIGO` + check) | 22 | order: VI, EN, Search (icon `search`), Fullscreen, Install, Quit |
| I | Rank chip (`RankChip`) | column width, about 44, 10 under H | `UI.lacquer`; text `PAPER` | `T_CAPTION` 18 (`UI.fs`), wraps | same string as today |
| J | Class button, only `Features.SCHOOL and Save.in_class()` | 56 high, 10 under I | `UI.tone` "jade" | 22 | icon `people` |
| K | Today tab (`TodayTab`) | about 130 x 30, flush on the tray's top-left | lacquer, top corners 12, bottom 0; text `GOLD_LIGHT` | `T_CAPTION` 18 SemiBold | new key `mn_today` |
| L | Today tray (`Today` > `HomeStrip`) | 600 x 128, x 96, y 568-696 | cards 232 x 112 (348 wide for "today has an event"), gap 10 | 18 (`UI.fs`) `INK` | section below |

Tray cards, in order (5-7, sideways scroll as today): Season (only near a festival, tone "gold", icon `star`) | Today's tip
(`hm_tip_head` + suggestion + streak line; "jade"; `lantern`) | Streak ("red"; `star`) | Word guess ("jade"; `book`) | Today in
history ("jade"; `scroll`; when `Today.todays_events()` is not empty it moves to the front, is 348 wide and its second line is
`Today.banner_text(evs)`) | What to play today? ("red"; `drum`) | Surprise me (`sp_title`; "red"; `replay`). The Continue card
is dropped on this screen (Play is right above). Done today (streak played, word guessed): icon becomes `check`, words as now.
Phone floors: every label above is >= 18 before scaling; 115% gives 21-25. All targets >= 56; gaps >= 10.
Counts: fresh desktop player sees 1 red + 3 nav + 4-5 utilities + 3 visible tray cards = 12 buttons in 4 clear groups.
Ornament kinds on screen: seal, misprint, lacquer (3, the 00 maximum). Lacquer area about 4.5% of the screen.

## 3. States and motion
**Enter, first visit per launch only** ("ba nước in", three passes; `static var _printed`). Input is live from frame 0.
| t (s) | What | How |
|---|---|---|
| 0.00 | art shows; title shows only its `RED` plate | face and outline colours start at alpha 0 (colour overrides, no tween) |
| 0.18 | title face `PAPER` lands | one `tween_callback`; colour plates before the keyline, as in Đông Hồ printing |
| 0.36 | title `INK` keyline lands | callback |
| 0.30-0.60 | subtitle, Play, nav, tray cards rise | `UI.enter(node, "rise", delay)`, 12 units, `T_BASE`, stagger 0.03, first 8 items |
| 0.54 | rank seal stamps | `UI.stamp(seal)`: scale 1.6 -> 1, rotation -12 -> -4 deg in 0.22 s, `Sfx.play("stake", 0.6, 1.2)` |
Total 0.95 s. Later visits: everything in place at frame 0 (only Main's 0.22 s fade).

**Idle** ("tranh biết thở", the print breathes). One `Timer` (0.25 s) calls `step()`; every moving thing changes on that
same beat, like a hand-pulled flip book. No tween, no shader, no particle, no `_process`. All coordinates are source pixels of
`title.webp`, drawn in `Live._draw` under `draw_set_transform(off, 0, Vector2(k, k))` with `draw_multiline` (3 calls per tick).
- Sun glints, `GOLD_LIGHT`, width 3, horizontal dashes `(x, y, length)`; plate = `(tick / 2) % 3`:
  A `(640,458,26) (742,462,18) (690,472,34) (776,480,22) (655,492,16) (724,503,30) (700,522,20)`
  B `(700,457,22) (660,468,18) (760,470,26) (628,482,20) (735,490,24) (680,508,28) (752,518,16)`
  C `(668,460,30) (780,464,14) (715,478,20) (648,486,24) (765,498,18) (702,512,26) (668,526,18)`
- Stake ripples, `PAPER_LIGHT`, width 3, at bases `(625,553) (773,553) (858,549) (975,541) (982,612) (868,638)`; plate =
  `((tick + 1) / 2) % 2`: plate 0 dashes `(bx-22, by, 12)` and `(bx+10, by+3, 14)`; plate 1 `(bx-30, by+2, 12)` and `(bx+18, by+5, 12)`.
- Three birds, `INK`, width 2.5, each a V of two segments; wings alternate per tick: up `(-9,-5)-(0,0)-(9,-5)`, down
  `(-9,3)-(0,0)-(9,3)`; flock offsets `(0,0) (22,9) (40,-4)`. Start at tick 12 from `(1060, 330)`, move `(-6, -0.6)` per
  tick (they cross the face of the sun), vanish at x < 300 (behind the UI), wait 40 ticks, start again.
- Budget: 4 redraws a second, and it **stops by itself** after 80 ticks (20 s) without input, on focus loss and when hidden;
  any input calls `wake()`. The frozen frame is a valid print. Coordinates are a first pass: tune +-6 px against a web shot.
- Play pulse (00 section 8): one-shot 6 s timer, then scale 1 -> 1.04 -> 1 twice (0.5 s each), once per visit, cancelled by input.
- **Flag for the direction owner**: 00 sections 8 and 11.6 say "no idle loops" because running tweens keep `Platform.pace`
  busy. This idle uses no tween and "menu" stays in `IDLE_SCREENS`, so `low` stays true and the engine redraws only on the
  4 ticks. It is a bounded exception; if it is refused, ship the same screen with `Live` drawn once (tick 0) and no timer.

**Press**: central block recipe (face sinks 4, scale 0.97, `click`). Play adds nothing (`horn` belongs to battle).
Pressing the current language does nothing (today it reloads the screen). **Hover / focus**: central; Play has focus on open.
**Success**: (a) the rank changed since the last menu visit in this launch (`static var _last_rank`): the seal stamps again
with `Sfx.play("mastery")`; (b) a finished daily card shows `check` and its "done" words; (c) install refused -> toast as now.
**Reduced motion** (`ACCESS.reduce_motion()`, includes `low_fx`): no timer is created, `Live` draws tick 0 once (glints A,
ripples plate 0, no birds); title complete at frame 0; seal in place, no pulse, no stagger; fades <= 0.12 s only.
**Low effects** also drops the title's red plate. **High contrast / dyslexia**: no red plate, seal without notches, title is
`INK` on a `UI.card` (no outline); `Live` is not drawn. Headless: timer not started (tests call `step()` by hand).

## 4. Implementation notes
**`src/ui/title_scene.gd`** (new, `extends Control`, preloaded, no `class_name`):
- `const SRC := Vector2(1024, 683)`, `PIN_SRC_Y := 400.0`, `PIN_Y := 420.0`, `TICK := 0.25`, `REST_TICKS := 80`.
- `static func fit(view: Vector2) -> Dictionary` -> `{"k": float, "off": Vector2}` (pure; formula in section 2).
- `static func keep_clear(view: Vector2) -> Array[Rect2]`: canvas rects of source `Rect2(185, 400, 150, 135)` (rower head and
  shoulders) and `Rect2(480, 285, 420, 250)` (sun, fleet, reflection). Used by tests and by nobody else.
- Children: `Art` (`_draw`: one `draw_texture_rect_region` of `Fx.tex("title")`; redraw on resize only) and `Live` (overlay).
- `func step()`, `func wake()`, `static func live_allowed() -> bool`; `_input` only calls `wake()` (never consumes).
- Dash arrays are `PackedVector2Array` members built once in `_ready`; `step()` changes ints and one `Vector2`, then `queue_redraw()`.

**`src/ui/home_strip.gd`**: `build(parent, for_menu := false)`. With `for_menu`: skip the Continue card, add Season
(`season_card.gd` `make()`, resized to a card), Tip (the suggestion code moved here from `menu._home_cards`), Surprise, the
wide Today card; apply tone + icon; font `UI.fs(18)`; `STRIP_H` 128 kept. `_card(row, head, sub, cb, w := CARD_W)`. Extract
the neighbour chaining into `_chain(row)` and call it last. `build(vb)` with one argument must behave exactly as today.

**`src/ui/menu.gd`**: split `_ready()` into `_build_scene()`, `_build_logo(left)`, `_build_play(left)`, `_build_nav(left)`,
`_build_utilities(right)`, `_build_today(left)`, `_enter()`. Remove the shade `ColorRect`, `_home_cards()`, the right-column
cards and `disabled = true` on the language button. Tree: `Scene`; `MarginContainer` > `HBoxContainer` > `Left`
(`VBoxContainer`: Logo row, Subtitle, Play, NextCard, Nav, expanding spacer, `MarginContainer(left 36)` > `Today`
(`VBoxContainer`, shrink begin, min width 600 / 842, separation 0: TodayTab, HomeStrip)), spacer, `Right` (`VBoxContainer`,
min width 420 / 560, shrink begin vertically). Focus: Play down -> Nav -> first tray card; Play right -> first utility.
Rank key: reuse `certificate.gd` `rank_key(done_n, total_n)` instead of the inline loop.
New strings in new `src/data/ui/menu.json`: `mn_today` (Hôm nay / Today), `mn_quit` (Thoát game / Quit game, replaces the
inline dictionary), `mn_seal_0..4` = the existing rank names split in two lines (vi "Sĩ\ntử", en "Si\ntu" ... "Trạng\nnguyên",
"Trang\nnguyen"; `check_ui_strings.py` forbids Vietnamese letters in "en").

**Must not change** (tests that load this screen or its parts):
- `tests/screen_perf_tests.gd` `test_menu_home_strip_once`: loads `menu.gd`; exactly one node named `HomeStrip`; its parent `is VBoxContainer`.
- `tests/focus_trap_tests.gd`: route "menu": one `ScrollContainer` named `HomeStrip`; `get_child(0).get_children()` are the
  cards; card 0 can take focus and `KEY_RIGHT` walks card by card. So: the row holds only focusable cards, visible on open.
- `tests/home_strip_tests.gd`: `HS.build(vb)` -> exactly 5 Buttons, strip height and minimum <= 150, each >= 56 high, no raw
  `hs_` key; the source keeps the literals "story", "daily", "word_guess", "today", "game_picker".
- `tests/phone_menu_tests.gd`: menu in a bare `SubViewport` (no Main: do not touch `Fx.main` while building) at 1280x720 and
  1558x720, vi 100 / en 130 / vi 130, fresh and full save: every visible button on screen or in a scroll, >= 55.5 both ways,
  no two overlapping by more than 4 x 4.
- `tests/soak_tests.gd`, `tests/risk_choice_tests.gd` (`_swap("menu")`): no node or orphan growth, so timers and the scene are
  children of the screen; no static node caches; the input map is untouched.
- `tests/platform_tests.gd`, `tests/idle_cost_tests.gd`: "menu" stays in `Platform.IDLE_SCREENS`; do **not** add a
  `platform_idle()` method (answering "busy" would switch off low-processor mode).
- Button `text` stays the plain `Loc.t(...)` string (`UI.hint_key` maps text to `tip_` keys; "VI" / "EN" map to `lang_btn`):
  icons go in `Button.icon`, never into the text. Unchanged: `_play()`, `_fullscreen()`, every route and its args,
  `Sfx.music("menu")`, `play.grab_focus.call_deferred()`, `Warmup.start(self)` as the last line, `HomeStrip.record_play()`.
- Keys kept: `game_title`, `game_subtitle`, `btn_play`, `btn_continue`, `menu_next`, `menu_pick`, `hub_btn`, `btn_settings`,
  `sr_btn`, `menu_full`, `menu_install`, `menu_install_na`, `sp_title`, `hm_tip_head`, `rank_*`, `hs_*`, `cl_class_btn`.

**Performance limits**: screen builds in one frame, no `await` before Play can take focus; <= 80 nodes; one texture
(`title.webp`, already loaded today) plus the shared baked UI caches; `Art` 1 draw call, `Live` <= 3; no per-tick allocation;
<= 4 redraws a second while idle-active and 0 after 20 s; tweens only during enter (<= 1 s) and the pulse; no shader, no
particles, no `_process`, no `set_process(true)`.

## 5. Work split
| Task | Files (disjoint) | Acceptance |
|---|---|---|
| T1 Scene | `src/ui/title_scene.gd`, `tests/title_scene_tests.gd` (both new) | Headless: `fit(1280x720)` = k 1.25, off (0, -80); `fit(1558x720)` off.y = -188.6 +-0.5; off.y always inside `[H - 683k, 0]` for 1280-1728 wide; 200 x `step()` leaves child count and `Performance.OBJECT_COUNT` unchanged; timer stops at 80 quiet ticks, `wake()` restarts it; with `reduce_motion` no Timer child exists. Web shot: whole boat at 1280x720, glints inside the gold reflection and not on a ship, birds read as ink Vs on the sun |
| T2 Today tray | `src/ui/home_strip.gd`, `tests/home_strip_tests.gd` (add cases) | Headless: old cases pass untouched; `build(vb, true)` has no card that routes to "story", 5-7 Buttons, every card has a right neighbour except the last, height <= 150 at 100 and 130%; with a fake event day the first card is 348 wide. Web shot: two washes, an icon left of each head, 2.5 cards with a clean half-card peek, no text under 18 |
| T3 Menu layout, logo, enter | `src/ui/menu.gd`, `src/data/ui/menu.json`, `tests/menu_tests.gd` (last two new) | Headless at 1280x720 and 1558x720, fresh and full save: nodes `Scene`, `Logo`, `Seal`, `Subtitle`, `Play`, `Nav`, `Utilities`, `RankChip`, `TodayTab`, `HomeStrip` exist; no full-rect `ColorRect`; no visible button intersects `keep_clear(view)` at 100% text; <= 16 visible buttons outside the tray; Play has focus after 2 frames; current-language button is not `disabled`. `python tools/check_ui_strings.py` clean. Web shot: red Play is the first thing seen, sun and rower's face uncovered, nothing under the mute button |
| T4 Integration and QA | no source file, only constant tuning in `title_scene.gd` after T1 lands | `bash tools/run_tests.sh` green (the suites named in section 4 first); re-shoot `vi`, `en`, `big`, `lowfx` at 1280x720 and 844x390 headless, `*.smalltargets.txt` empty; `lowfx_menu.png` shows no red plate and no birds; idle check on a weak phone: redraws stop 20 s after the last touch |
T1 and T2 can run in parallel; T3 codes against the signatures in section 4 and merges after them.

## 6. The one "wow", and what is left out
**Wow: "tranh biết thở".** The title print is alive on a 4-beat: gold light flickers on the water under the sun, three ink
birds cross the red disc, rings open around the Bạch Đằng stakes, all snapping together like a block-printed flip book, then
going still by themselves. It costs one timer, three draw calls and no art, and it is the 5-second hook: a child sees the
picture move, an adult sees a folk print, and the stakes in the water are the first history question of the game.
**Left out on purpose:**
- Cutting the art into parallax layers, a bobbing boat, drifting clouds: `title.webp` is one flat image and no new art is allowed.
- Water or paper shaders, particles, continuous tweens, Ken Burns pan: they break low-redraw mode on weak phones (00 section 4).
- Hiding the daily cards behind a "Today" button: cleaner, but three test suites need the strip on screen and it hides the streak.
- An era-art carousel, a version or credit line, a logo redraw, a band ornament (would be a fourth ornament kind).
- New wording for existing strings, any history text, new fonts, new sounds or a looping ambience.
