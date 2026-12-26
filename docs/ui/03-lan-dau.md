# 03 - Lần đầu / First run and onboarding: "Tờ vé ba dấu triện" (the three-seal ticket)

**Later change:** step 2 now asks for the way to play ("Chơi thôi" / "Chơi và học", see `17-hai-che-do.md`): two picture cards,
nothing preselected, a tap on a card is the answer; easy / normal is the small pair below. "Chơi thôi" skips step 3.

Scope: `src/ui/first_run.gd` (the one-time setup screen) and the controls-practice prompt in `src/game/run.gd`
(`tut_box`) with its touch ring in `src/game/touch_controls.gd`. Follows `00-huong-thiet-ke.md`: its tokens, type
scale, recipes and Layer B helpers (`seal`, `stamp`, `band`, `heading`, `misprint`, `lacquer`, `well`, `selected`, `quiet`,
`button_icon`, `icon_tex`, `enter`). **No string is added or changed**: every label below is an existing Loc key.
`src/core/tutor.gd` is the history-tutor network client and draws nothing: it is not touched. `src/game/coach.gd` tips are
toasts and get their look from the central toast restyle: not touched either.

## 1. Today, and why it falls flat (`vi_first_run_auto.png`, `844x390/en_first_run_auto.png`; shots predate the 5-button row)
1. It is a settings form, not a welcome: no game name, no picture, the painting is a 15% ghost behind beige slabs.
2. Four questions at once, nine equal 96-high slabs; row 1 squeezes five buttons (language + one/both) into one line.
3. Four red things on screen (three "selected" slabs and Start): selection and the primary action look the same.
4. Every tap frees and rebuilds the whole screen (`_build`): no feedback, no reward, focus has to be patched back.
5. In battle the practice box is a red-bordered paper slab with one long sentence: no progress, no key pictures, and its
   text is re-formatted on every HUD update (`run.gd:3404`).

## 2. Target design
One question at a time on a paper sheet, over the full-colour title painting. Each confirmed answer stamps a red seal
(1, 2, 3) on the ticket; three seals and the child is in. Skip stays one tap for classrooms. Canvas is always 720 high;
a 844x390 phone is a **1558x720** canvas shown at 0.54 (see `tests/phone_menu_tests.gd` `SIZES`).

### 2a. 1280x720
```
0    60                                  560  600                                              1240
+--------------------------------------------+-----------------------------------------------------+ y 40
| (A) SỬ VIỆT                                | (C) [1][2][3]                         (D) [ Bỏ qua ] |
| (B) [Cuốn Sử Ký xuyên thời gian]           | (E) 1. NGÔN NGỮ: MỘT THỨ TIẾNG HAY CẢ HAI?          |
|                                            | (F) ╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗ |
|        title.webp, full bleed,             | (G) +----------------------+ +--------------------+ |
|        no tint, no shade                   |     |    ✔ TIẾNG VIỆT      | |      ENGLISH       | |
|                                            |     +----------------------+ +--------------------+ |
|   (boatman and bamboo stay visible)        | (H) [ ✔ Một thứ tiếng     ] [ Cả hai thứ tiếng    ] |
|                                            | (I) [< Quay lại]            (J) [   Tiếp tục  >   ] |
+--------------------------------------------+-----------------------------------------------------+ y 680
```
### 2b. 844x390 phone (canvas 1558x720; css px = units x 0.54)
```
0   60+inset                                    758                                     1518-inset
+-----------------------------------------------+--------------------------------------------------+
| SỬ VIỆT                                       | [1][2][3]                           [ Skip ]     |
| [The Chronicle Through Time]                  | 2. PLAY STYLE                                    |
|        (boatman, sun and ships all visible)   | ╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗╔╗ |
|                                               | +---------------------+ +----------------------+ |
|                                               | |       (kite)        | |       (drum)         | |
|                                               | |   Easy for kids     | |      ✔ Normal        | |
|                                               | +---------------------+ +----------------------+ |
|                                               | [< Back]                    [    Continue  >   ] |
+-----------------------------------------------+--------------------------------------------------+
```
Same tree, only the sheet is wider. On the phone: sheet 410x346 css px, choice 191x184 css px, choice label 15 px, body
labels 25 units (115%) = 13.7 px, primary 45 px high, every target >= 30 css px (56 units, the project floor).

### 2c. Elements (node `name` in bold; set them, tests and smoke shots use them)
| | Node | Size / place | Colour tokens | Type | Ornament |
|---|---|---|---|---|---|
| bg | **Bg** `UI.tex_rect("title")` | full rect, cover | none (no tint quad) | | high contrast or dyslexia: `bg_menu_paper` + `PAPER` 1.0 |
| A | **Title** `game_title` | at (60 + left inset, 40) | `PAPER`, ink outline 18 (as `menu.gd`) | `T_DISPLAY` 84 Phudu | `UI.misprint(l, RED)` (4, 5). HC: `RED`, no outline |
| B | **Sub** `game_subtitle` in `UI.lacquer()` | under A, gap 12, shrink to text | `GOLD_LIGHT` on `HUD_BG` 0.94 (12.9:1) | `T_H2` 28 Phudu | gold rim is the ornament |
| sheet | **Sheet** `UI.panel()` | w `clampf(canvas_w * 0.5, 640, 760)`, h 640, right-centre, right margin 40 + right inset | L1 recipe, `PAPER_LIGHT` | | the only sheet on screen; inner VBox separation 12 |
| C | **Stamps** HBox, 3 x **Slot1..3** | 56x56 each, gap 12, left | waiting: `UI.well` look, digit `INK_SOFT`; current: + `INK` keyline 2, digit `INK`; done: `UI.seal(str(n), 56, RED)` | digit `T_H2` 28 Phudu | seal: -4 degrees, notches (helper). Not buttons |
| D | **Skip** `UI.quiet(UI.button(fr_skip))` | min 160x56, right end of row C | `INK` label, `INK_SOFT` border 2 | `T_BODY` SemiBold | none |
| E | **Question** `UI.heading(Loc.t(q), T_H2)` | full width, wrap, `custom_minimum_size.y = 74` (2 lines) | `RED` on `PAPER_LIGHT` (5.4) | `T_H2` 28 Phudu, left | none (the band below) |
| F | **Band** `UI.band("fret", RED, 16)` | full inner width | `RED` 0.55 | | band |
| G | **Choices** HBox, **ChoiceA**, **ChoiceB** (`UI.button`) | gap 16, each EXPAND_FILL, min height 200 (about 264 on step 1, 340 on steps 2-3) | block recipe: face `PAPER_DARK`, label `INK`; chosen = `UI.selected(b)`: `INDIGO` face, `PAPER_LIGHT` label, text prefix `"✔ "` | step 1: `T_H1` 38 Phudu (`UI.title_font()`); steps 2-3: `T_CTA` 28 SemiBold, autowrap | steps 2-3: `icon_tex(kind, 112, label colour)` on top (`vertical_icon_alignment = TOP`), the 56 feature size doubled, these four cards only |
| H | **Pair** HBox, **PairOne**, **PairBoth** | step 1 only; gap 16, EXPAND_FILL, min height 64, autowrap | as G | `T_BODY` SemiBold (`UI.button` default path, scales to 130%) | none |
| I | **Back** `UI.quiet(UI.button_icon("back", btn_back))` | min 170x56, bottom-left; `visible = false` on step 1 | `INK` | `T_BODY` SemiBold | chevron icon, no ASCII `<` |
| J | **Go** `UI.primary(UI.button_icon(...))` | min 320x84, bottom-right | `RED` face, `RED_DEEP` band, `PAPER_LIGHT` label | `T_CTA` 30 SemiBold | icon `next` (steps 1-2), `play` (step 3). The one red thing |

Height check, sheet inner 618 (640 less the 11 + 11 frame margins): C 56 + E 74 + F 16 + footer 84 + four gaps of 12 = 278,
so G gets 340; on step 1 H and its gap take 76 (G 264). At 130% a two-line Pair button (about 84 high) still leaves G
above its 200 minimum. No `ScrollContainer`, no `small` branch.

### 2d. The three steps (order and numbering are fixed by the existing headings)
| Step | E | ChoiceA (icon) | ChoiceB (icon) | H | J |
|---|---|---|---|---|---|
| 1 | `fr_q_lang` | `fr_lang_vi` -> `_set_lang("vi")` | `fr_lang_en` -> `_set_lang("en")` | `fr_lang_one` / `fr_lang_two` -> `_pick(2, v)` | `btn_continue` |
| 2 | `fr_q_style` | `fr_easy` (`kite`) -> `_pick(0, true)` | `fr_normal` (`drum`) -> `_pick(0, false)` | hidden | `btn_continue` |
| 3 | `fr_q_device` | `fr_touch` (`hand`) -> `_pick(1, true)` | `fr_keys` (`keys`) -> `_pick(1, false)` | hidden | `fr_start` |

Tapping a choice only selects; **Go** always moves on, so the pre-ticked defaults cost one tap per step and never surprise.
The language cards are written each in its own language, so step 1 needs no translation line.
New icon kinds for the `ui.gd` icon dictionary (24x24, stroke 2, round joins; tune by eye in the baked preview):
- `kite`: `M12 2 L19 10 L12 19 L5 10 Z M12 2 V19 M5 10 H19 M12 19 C10 20.5 14 21.5 12 23`
- `hand`: one raised finger over a rounded palm: `M10 12 V5.5 a1.5 1.5 0 0 1 3 0 V11 l4 1 a2 2 0 0 1 1.5 2.3 L18 19
  a3 3 0 0 1 -3 2.5 h-3 a3 3 0 0 1 -2.5 -1.3 L6.2 15.6 a1.4 1.4 0 0 1 2.2 -1.7 L10 15.5 Z`
- `keys`: the inverted-T of four key caps: `M9 4 h6 v6 h-6 Z M2 12 h6 v6 h-6 Z M9 12 h6 v6 h-6 Z M16 12 h6 v6 h-6 Z`

### 2e. The practice card in battle (`tut_box`, same place and 660 width as today)
```
+------------------------------------------------------------------+  lacquer over the battlefield
| (●)(○)(○)      [W] [A] [S] [D]                                   |  TutPips 18 + TutKeys 40 (keyboard only)
| Bài tập 1/3: di chuyển bằng WASD hoặc phím mũi tên ...           |  tut_lbl, PAPER, centred, wraps
|                     [ Bỏ qua phần tập ]                          |  skip, 180x56, HudSkin.button
+------------------------------------------------------------------+
```
| Part | Recipe |
|---|---|
| panel | `HudSkin.box(Color(UI.HUD_BG, 0.82), Color(UI.GOLD, 0.85), 12, 2, 16)` (lacquer L3; pad stays 16 so the box keeps its size) |
| **TutPips** | 3 coins, 18 units, gap 8: done = `GOLD` fill, waiting = `PAPER_SHADE`, ink keyline 2 (the `UI.pips` look, baked through `HudSkin` so draw calls do not grow) |
| **TutKeys** | only `not hud_touchy`: chips 40 high, min 40 wide, `HudSkin.box(UI.PAPER_LIGHT, UI.INK, 8, 2, 8)`, label `INK` 22 SemiBold. Text = `Keymap.key_name(Keymap.key_of(data, action, 0))` for the step's actions (four move keys, attack, dash), so remapped keys show correctly |
| `tut_lbl` | text unchanged (`tut_move` / `tut_attack` / `tut_dash`, `_t` on touch). Colour `PAPER` (14.7:1). Size 24, 28 when `hud_touchy` |
| skip | unchanged button and callback; it stays the first `Button` under `tut_box` |
| ring (`touch_controls.gd` `Ring._draw`) | `Color(1.0, 0.85, 0.3)` becomes `UI.GOLD`; ink under-stroke, radius, position and pulse unchanged |

## 3. States and motion (durations and easings are the tokens of 00 section 8)
| Moment | First run | Practice card |
|---|---|---|
| enter | first build only: Sheet `UI.enter(sheet, "rise")` (16 units + fade, `T_SLOW`); Choices stagger 0.03. Title and painting are simply there. Input live from frame 0; first focus on **Go** | when `tut` becomes 0: fade + drop 12 units in `T_BASE` |
| idle | nothing moves, no timer, no pulse (the screen stays in `Platform.IDLE_SCREENS`) | touch ring pulse only (battle already runs every frame) |
| hover / press / focus | the block recipe of 00 section 6, untouched | same |
| pick | the two buttons of that pair are restyled in place (`UI.selected` on, default off) and get or lose `"✔ "`; `click` from `UI.button`; no rebuild, focus stays where it is | |
| success | **Go**: `UI.stamp` on the step's seal (scale 1.6 -> 1, -12 -> -4 degrees, 0.22 s) with `Sfx.play("stake", 0.6, 1.2)`; step body (E, G, H, J label) swaps with a 0.12 s fade-out and `UI.enter(body, "rise")` 12 units. Step 3: seal 3 stamps and `_go(true)` runs in the same frame (the fade-out is not delayed) | step done: its pip fills and pops 1.4 -> 1 in `T_BASE` (`TRANS_BACK`), label fades in 0.12 s, `upgrade` sound as today; the last step keeps today's toast (`tut_done`) and scroll drop |
| back | **Back**, Esc or pad B on steps 2-3: previous step, that step's seal returns to a numbered slot (fade 0.12 s) | |
| reduced motion / `low_fx` | no rise, scale or rotation: seals and step bodies appear in place (fade <= 0.12 s). `low_fx` also drops the title misprint | pips fill without the pop, the card appears without the drop, ring scale stays 1 (already tested) |
| high contrast / dyslexia | plain paper background, title `RED`, helpers skip band, misprint and seal notches | unchanged (lacquer is already the highest-contrast pair) |

## 4. Implementation notes
**`src/ui/first_run.gd`**
- New state `var _step := 1` (start from `int(args.get("step", 1))` so the smoke driver can shoot steps 2 and 3).
- `_build()` now makes the persistent skeleton once (Bg, Title, Sub, Sheet, Stamps, Skip, Back, Go, empty **Body** VBox) and
  calls `_fill_step()`. `_fill_step()` frees and refills only Body (Question, Band, Choices, Pair), sets the slots, the Back
  visibility and the Go label. A language change at step 1 may call the full `_build()` (no seal is stamped yet).
- `_question()` is replaced by `_choice(key, on, cb, icon := "") -> Button`; it keeps the `"✔ " + Loc.t(key)` text rule.
- `_pick(which, v)` keeps its signature and meaning but restyles the affected pair in place; it must stay safe to call
  directly at any step (tests call `_pick(2, v)` then `_go(true)`), so guard for buttons that are not in the tree.
- `_set_lang`, `_show_both`, `_go` and every `Save` key they write are unchanged. `_refocus` and the `held` index go away.
- Add `_next()` / `_prev()`; `_unhandled_input` handles `ui_cancel` as `_prev()` on steps 2-3 and accepts the event. On
  step 1 it does nothing: `first_run` is in `Platform.ROOT_SCREENS`, so Android back still leaves the app there.
- Sheet width from `get_viewport_rect().size.x` (tests run the screen in a `SubViewport`), insets from
  `preload("res://src/core/safe_area.gd").insets(size)` as `touch_controls.gd` does. Do not touch `Fx.main` while building.
- After `UI.add_keynav(_root)`, focus **Go** deferred (keynav would otherwise pick Skip, the first button in tree order).

**`src/game/run.gd`** (three hunks only: the `tut_box` block near 3151-3171, `_update_tutorial` at 1241, the HUD lines 3379-3405)
- Restyle the panel, add TutPips and TutKeys above `tut_lbl` inside the existing `tut_vb`.
- Add `var _tut_shown := -99` and refresh pips, key chips and `tut_lbl.text` only when `tut * 10 + maxi(0, 3 - tut_atk)`
  changes. This removes the `Loc.t(...).replace(...)` that today allocates a string on every HUD update.
- Tweens are created only at a step change; nothing new in `_process`.

**Must not change (tests that assert on this area)**
- `tests/first_minutes_tests.gd`: one frame after the screen enters the tree there is a `Button` whose text is exactly
  `"✔ " + Loc.t("fr_lang_one")` (touch save) or `"✔ " + Loc.t("fr_lang_two")` (otherwise); `_pick(2, bool)` and `_go(bool)`
  exist and work synchronously; `_go(false)` resets to the preselection; `Save.d["bilingual"]` and `Loc.bilingual` are set.
  Its `FakeRun` relies on `run.has_method("_update_tutorial")` (used by `briefing.gd`): do not rename that function.
- `tests/phone_menu_tests.gd` (`["first_run", {}]` at 1280x720 and 1558x720, text 100 / 130, vi / en / bilingual): every
  visible `BaseButton` fully on screen (there is no scroll list to excuse it any more), at least 55.5 in both directions,
  no two overlapping by more than 4. Slots are plain `Control`s, never buttons; a hidden Back must be `visible = false`.
- `tests/touch_hud_tests.gd` `test_ring`: `r.tut_box.find_children("*", "Button", true, false)[0]` is the skip button and
  pressing it sets `tut = -1` and hides the ring at once; `tc.ring` position equals the stick home or button centre;
  `ring.scale == Vector2.ONE` under reduced motion. Key chips must therefore be `PanelContainer` + `Label`, not `Button`.
- `tut` (-1 off, 0..2), `tut_atk`, `tut_move`, `tut_box`, `tut_lbl` keep their names: read by `coach.gd`, `events.gd`,
  `secrets.gd`, the `src/game/rules/*.gd` scripts and set by ten test files (`battle_focus`, `combat_logic`, `event`, `hud_cue`,
  `learning_moment`, `pad_reach`, `risk_choice`, `run_boss`, `secret`, `soak`). `tut_lbl` stays in the label list at `run.gd:3304`.
- `Save.mark_seen("first_run")`, `mark_seen("tutorial_controls")`, `tutorial_off`, the start rule at `main.gd:228` and the
  position of `"first_run"` in `Platform.IDLE_SCREENS` (`tests/screen_perf_tests.gd` slices the list after it;
  `platform_tests`, `old_save_tests`, `soak_tests` use the seen flags).
- `src/data/ui/first_run.json`, `ui.json`, `ui/easy.json`: no edits, so `docs/can-giao-vien-duyet.md` needs no new row.

**Performance limits**: first run: under 60 controls, one screen texture (`title.webp`, already shipped for the menu) and
no second full-screen quad; at most 4 one-shot tweens alive, none after 0.4 s; no `_process`, `Timer`, shader or
particle. Practice card: at most 12 extra nodes, built once; zero string or node work per frame; one tween per step change.

## 5. Work split
| # | Task | Files | Acceptance |
|---|---|---|---|
| 1 | Icon kinds `kite`, `hand`, `keys` (append-only hunk; give it to whoever lands Layer B) | `src/ui/ui.gd` | Headless: `UI.icon_tex(k, 112)` is non-null, 112x112 and returns the same object on a second call, for the three kinds. Web shot: each reads as its object at phone size on a step 2 / 3 card |
| 2 | The three-seal ticket (needs Layer A + B of 00 merged first) | `src/ui/first_run.gd` | Headless: `first_minutes_tests` and `phone_menu_tests` pass unchanged. Web shots 1280x720 and 844x390, vi and en, steps 1-3: painting in full colour, exactly one red button, chosen card indigo with ✔, seals 1..n red, nothing clipped |
| 3 | Practice card and ring token | `src/game/run.gd`, `src/game/touch_controls.gd` | Headless: `touch_hud_tests` passes unchanged; new check that `tut_lbl.text` is the same `String` across 30 HUD updates with no step change. Web shot of episode 1 on a fresh save: lacquer card, first pip gold, key chips on PC and none on touch |
| 4 | Flow test and smoke shots | new `tests/first_run_flow_tests.gd`, `tools/smoke_ui_driver.gd` | Test: fresh save -> Go, Go -> `_step == 3`, two `Slot` seals, Back hidden only at step 1, `ui_cancel` at step 2 -> step 1, exactly one button with the primary look per step, focus owner is Go after build, `reduce_motion` leaves zero running tweens after a pick. Driver writes `*_first_run_s1..s3.png` in both sizes |

Tasks 2, 3 and 4 touch disjoint files and can run in parallel once task 1 and Layer B are in.

## 6. The one "wow", and what is left out
**Wow: the seals.** Every confirmed answer lands a vermilion chop on the ticket with the woodblock thunk; the third lands as
the story opens. It is the direction's own seal and stamp, costs three cached textures and three 0.22 s tweens, and gives
a nine-year-old a reward for answering three setup questions.

Left out on purpose:
- Tap-to-advance on the choice cards (fast, but a mis-tap on a language would throw the child forward in a language they
  cannot read) and any auto-advance timer.
- An idle attention pulse on Go: it needs a timer on a screen that is allowed to sleep.
- A mascot, speech bubbles or a greeting line: no new words, no new art; the boatman of `title.webp` is the welcome.
- A translated second line under the step 1 heading (would need a new `Loc` accessor; the two cards already read in both).
- Flags for the languages (00: nothing national is used as a button).
- Rewording `tut_move` / `tut_attack` (they name phone controls to keyboard players): teacher-reviewed text, flagged here
  for the owner, not changed.
- Particles, confetti, parallax on the painting, and any change to `coach.gd` tips or `tutor.gd`.
