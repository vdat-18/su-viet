# 11 - Kết quả / Results, win and loss (`src/ui/results.gd`): "Tờ tranh mừng công" (the award print)

Follows `00-huong-thiet-ke.md` (tokens, recipes, motion, sound). Needs Layer A + B of 00 merged first: tokens `PAPER_LIGHT`,
`PAPER_SHADE`, `INK_SOFT`, `JADE`; helpers `UI.card`, `UI.well`, `UI.seal`, `UI.heading`, `UI.misprint`, `UI.quiet`,
`UI.selected`, `UI.icon_tex`. If one is missing, ask the Layer B owner; this spec never edits `ui.gd`.
Units are canvas units (720 high). A 844x390 phone gets a **1558x720** canvas (1 unit = 0.54 css px) and `text_scale` 115.

## 1. Today, and why it falls flat (`tools/.cache/smoke_ui/*/{vi,en,big,lowfx}_results_{win,lose}.png`)
1. Win and loss are the same picture: same Ông Sử portrait, same layout, same red title; only the words change.
2. The reward is three static 46-unit stars. A loss shows three grey stars (a "0 out of 3" mark) and five rows of zeros.
3. The left sheet is five plain text lines of equal weight and a dead lower third; nothing says "you earned this".
4. The best content (commander fate, next goals) hides in a scroller under the recap, as a frame inside a frame; the
   "Did you know" card is a third nested frame.
5. Up to 11 beige buttons in two rows under the text; the next step is told by colour alone and ends in an ASCII `>`. On the
   phone the two rows eat a third of the height and the recap is left with four lines.

## 2. Target design
Idea: the left sheet becomes **one printed award sheet** (portrait, printed stars, red seal, a ledger of what you did). The
right side is for reading and never moves. The next step is one large red block. A loss keeps the companion and the ledger of
what the player managed, and drops everything that grades (stars, seal, zeros, red text).

### 2.1 Layout 1280x720 (win)
```
(40,28)[‹ Quay lại] CHIẾN THẮNG! ◆──────────────── ∘●∘ ────────────────◆(1240)     header 56, as UI.page()
(40,96)                          (444,96)
╔ PrintSheet 380 x 600 ════════╗ ╔ ReadSheet 796 x flex (scroller min 96) ════════════════╗
║┌ Plate 344 x flex (min 110) ┐║ ║┌ VoiceCard ──────────────────────────────────────────┐▲║
║│                  ┌───────┐ │║ ║│[scroll 40] Chuyện về sau: Ô Mã Nhi  ● Sử thật        │█║
║│  companion art   │ THẮNG │ │║ ║│ fate, VI line / EN line in italics                   │█║
║│                  │  WON  │ │║ ║└─────────────────────────────────────────────────────┘ ║
║│                  └─Seal──┘ │║ ║┌ GoalsCard: Mục tiêu tiếp theo ............[Thử Khó]─┐ ║
║└────────────────────────────┘║ ║ ĐIỀU BẠN VỪA CHƠI, TRONG LỊCH SỬ   (H2)                 ║
║ Bé Lúa  ● Hư cấu             ║ ║ • recap bullets, look-again, learned cards, tip card    ║
║        ★     ★     ☆         ║ ╚═════════════════════════════════════════════════════════╝
║        2 trên 3 sao          ║ ┌ Teaser (well): Chuyện tiếp theo: ...                    ┐
║ Hạ địch ................. 12 ║ [class code panel]                  (classroom lesson only)
║ Trả lời đúng ........... 3/4 ║ Trận này thế nào? (có thể bỏ qua)   [Quá dễ][Vừa][Khó quá]  [Chán][Hay]   (quiet)
║ ◎ Công ................. +20 ║ [ Bài tiếp theo  › ] [↻ Chơi lại] [▤ Sử Ký] [Dòng thời gian]
║ Thời gian ............. 1:35 ║   primary 240 x 64     150 x 56    130 x 56    quiet 170 x 56
║ Nhiệm vụ phụ: Cứu dân ✓      ║
╚══════════════════════════════╝ (1240,696)
```
Loss, same grid: title `Cuốn sách tua lại...`; Plate grows (no stars, no seal); caption; heading `Bạn đã làm được`; ledger rows
with a value above zero only. Right: VoiceCard = the companion's line, GoalsCard, **tips**, look-again, then the recap.
Buttons: `[↻ Chơi lại]` primary 240 x 64 (holds focus), `[Hỏi Ông Sử]`, `[Dòng thời gian]` quiet.

### 2.2 Layout 844x390 phone = canvas 1558x720 (`wide := get_viewport_rect().size.x >= 1500.0`)
```
(40,28)[‹ Back] VICTORY! ◆──────────────────────── ∘●∘ ────────────────────────◆(1518)
╔ PrintSheet 400 x 600 ═╗ ╔ ReadSheet 750 x flex ═══════════════════════╗ ┌ NextStep 280 ─────┐
║ Plate 364 x flex      ║ ║ VoiceCard                                   ▲║ │[ Next lesson   › ]│ 280 x 84, T_CTA 28
║        [Seal 112]     ║ ║ GoalsCard                                   █║ │[↻ Play again     ]│ 280 x 56
║ Bé Lúa ● Fiction      ║ ║ WHAT YOU JUST PLAYED, IN HISTORY             ║ │[▤ Chronicle      ]│ 280 x 56
║     ★    ★    ☆       ║ ║ • recap ...                                  ║ │[  Timeline       ]│ quiet
║ ledger rows (25 text) ║ ╚══════════════════════════════════════════════╝ │[  Save picture   ]│ web only, quiet
║                       ║ Teaser well / class code / feedback row (as 2.1)  │[  Share          ]│ web + win, quiet
╚═══════════════════════╝                                                   └───────────────────┘ gap 12, top aligned
```
The button column frees the two rows under the text, so the phone shows about twice as much recap. The reading column is
750 wide, inside the 760 line-length cap of 00. Worst case column: 84 + 6 x 56 + 6 x 12 = 492 of 600.

### 2.3 Elements
| Element (node name) | Size | Colours (tokens) | Type | Ornament / notes |
|---|---|---|---|---|
| Title (page H1) | as `UI.page` | win `RED`, loss `INDIGO`; both with `GOLD` misprint | `T_H1` 38 Phudu | loss recolour: first `Label` of the header row |
| `PrintSheet` | 380 (400 wide) x fill | L1 sheet recipe | | the only sheet on the left; nothing framed inside it |
| `Plate` | fill width, height flex, min 110 | art; `INK` keyline 2, radius 8 | | `p_<companion>` (fallback `p_ong_su`), `KEEP_ASPECT_COVERED`; takes all spare height, so no dead zone |
| `Seal` (win only) | 96 (112 wide), top right of Plate, inset 10 | `UI.seal(…, RED)` | Phudu, fitted (see 4) | `res_seal` "Thắng"; other language under it at 26 when `Loc.bilingual`; -4 degrees |
| Caption | 1 line | name `INK` SemiBold + `UI.kind_badge("fiction")` | `T_CAPTION` 18 rich | the companion is made up, and says so |
| `Stars` (win only) | row 84 high; 3 x 64, pitch 74, middle one 8 higher | earned: `GOLD` fill, `INK` keyline 3, `RED` 0.30 plate offset (3,3). Not earned: `PAPER_SHADE` fill, `INK_SOFT` keyline 2, scale 0.86, no plate | | state shown by fill + size + keyline + caption, never colour alone |
| Stars caption | 1 line, centred | `INK_SOFT` | `T_CAPTION` 18 | `res_stars_of` "%d trên 3 sao" |
| `Ledger` rows | row min 34; value column min 72 | label `INK`; value `INK`; row rule 2 units `Color(INK, 0.25)` under each row but the last | label `T_BODY` 22, value SemiBold 24 right aligned | rows: kills; stake kills (only > 0); quiz `a/b` (only total > 0); merit `+n` with `UI.icon("coin", 24)`; time as `m:ss`. Loss: rows with value > 0 only, under `res_did` (`T_H3` 24 `INDIGO`); no rows = no heading |
| Extra lines | 1 line each | side goal `GREEN` (text as today, with ✓); skill mark `RED` (win only by nature); helper `INDIGO` | 22 / 22 / 18 | all on `PAPER_LIGHT`: pairs 5.6 / 5.4 / 10.0 |
| `ReadSheet` | fill | L1 sheet | | holds the one `ScrollContainer`; children are cards and plain text only |
| `VoiceCard` | fill x content | `UI.card`; heading `INDIGO` | heading `T_H3` 24, body `T_BODY` 22 | win: `UI.icon_tex("scroll", 40, INDIGO)` left, fate text and truth badge unchanged. Loss: no picture (it is on the Plate), text unchanged |
| `GoalsCard` | fill x content | `UI.card`; title `INDIGO`; lines `INK`; the cause line `INDIGO` SemiBold (not red) | title `T_H3` 24, lines 22 | action button default block 56 high, text unchanged |
| Section heads | | recap `RED` (`UI.heading`, `T_H2` 28); look-again, tips `INDIGO`; learned `GREEN` | `T_H3` 24 | bullets 22 `INK`; codex count `GREEN` 22 |
| `Teaser` (win) | fill x content | `UI.well`; prefix `INDIGO` bold, rest `INK` | `T_BODY` 22 rich | replaces the framed panel; pad 12 x 8 |
| Feedback row | buttons 130 / 110 x 56 | `UI.quiet`; ask `INK_SOFT` 18; thanks `GREEN` 18 with `UI.mark("ok", 20)` | | picked button `UI.selected`, the rest disabled |
| Primary (`NextStep` child 0) | 240 x 64; wide 280 x 84 | `UI.primary` | `T_CTA` 28 SemiBold | win: `btn_next_ep` + `next` icon on the right (`icon_alignment`), no `" >"`. Loss or last episode: `btn_retry` + `replay` icon |
| Secondary | 56 high (widths as today; wide: fill 280) | default block: retry, Chronicle (`book`) / tutor (`lantern`), shop. `UI.quiet`: timeline, save picture, share | `T_BODY` 22 SemiBold | wide: `autowrap_mode = WORD_SMART` so a long label wraps instead of widening the column |

Ornament count: title rule + misprint + seal = three kinds (the limit). No band. Red on a loss screen: the primary block only.
Sheets on screen: 2. Seals: 1. Gap between touch targets: 10 in the flow row (as today), 12 in the column.

## 3. States and motion
All motion lives on the print sheet; the reading column and the buttons are in place and live from frame 0.

**Enter, win** (motion allowed, `s` = stars 0..3). Stars are printed the Đông Hồ way: colour block first, ink key block last.
| t (s) | What | Tween | Sound (`Sfx.play`) |
|---|---|---|---|
| 0.00 | layout final; earned stars' fill and keyline at alpha 0; seal at alpha 0; not-earned stars already shown | | `Music.play("win")` (as today) |
| 0.12 + 0.20 i | star i colour block: fill alpha 0 -> 1 | 0.08 linear | |
| +0.08 | star i key block: keyline alpha 1, scale 1.25 -> 1 | 0.14 `TRANS_BACK` `EASE_OUT` | `good`, vol 0.7, pitch 1.0 / 1.12 / 1.26 |
| 0.18 + 0.20 s | seal: alpha 1, scale 1.6 -> 1, rotation -12 -> -4 degrees | 0.22 `TRANS_BACK` `EASE_OUT` | `stake`, vol 0.6, pitch 1.2 when it lands |
| on landing | the sheet takes the press: `PrintSheet` offset y 0 -> 3 -> 0 | 0.05 + 0.05 | |
| on landing, `s == 3` only | one burst from the seal centre: `CPUParticles2D`, 24 flat 6-unit squares, colours `RED` `INDIGO` `GOLD` `JADE` `GREEN`, 1.2 s, one shot, freed on `finished` | | |
Whole sequence ends by 1.00 s (limit 1.2). Any key, click, touch or pad button jumps it to the final state at once and is
**not consumed**: the same tap still presses the button under it. `ui_accept` keeps its 900 ms guard as today.
- **Enter, loss**: nothing but the normal screen fade. No sequence, no `bad` sound; `Music.play("lose")` as today.
- **Idle**: nothing moves. No loops, no pulse on the primary (it would need a timer; this screen must sleep).
- **Hover / focus / press**: the block states of 00 section 6, unchanged. First focus: the primary (win), retry (loss).
- **Success**: feedback vote = picked button turns `UI.selected`, thanks line appears (no motion). Share and save picture =
  the existing toasts. A new badge or mastery line stays a text line in the reading column (`mastery` sound as today).
- **Reduced motion or `low_fx`** (`ACCESS.reduce_motion()`): stars and seal are in their final state on frame 0, no tweens,
  no burst, no sequence sounds. `low_fx` also drops the star plate offset. High contrast / dyslexia: the seal stays (it
  carries meaning); notches and misprint are dropped inside the helpers.

## 4. Implementation notes
**New file `src/ui/result_print.gd`** (`extends PanelContainer`, no `class_name`; it is not a screen, so tweens are allowed):
- `static func make(d: Dictionary) -> Control`; `d = {win, stars, rows: [[label, value, icon_kind]], extras: [[text, color,
  size]], who, who_name, wide}`. It builds Plate, Seal, caption, Stars, Ledger with the node names of 2.3. It reads no save
  data and no `args`: results.gd prepares every string, so the widget can be tested alone.
- `func is_done() -> bool` (true when no sequence was started or when it and the burst have ended); `func finish()`.
- Nodes are built in their **final** state. `_ready()` hides and tweens only when `win and not ACCESS.reduce_motion()` (a
  win with no star still gets the seal), with one `create_tween()` on this node (it dies with the node). `_input()` calls `finish()`,
  never `set_input_as_handled()`, then `set_process_input(false)`.
- Each star is two Controls (fill, keyline) drawing one shared `static var` unit polygon in a `draw` callback; they move by
  `offset_transform_*` and `modulate` only, so nothing is redrawn or allocated per frame. No `_process`, no shader.
- Seal text fit: after `UI.seal()`, measure the label with `get_string_size`; if wider than 74% of the seal, lower the font
  size override until it fits (floor 26). VI "THẮNG" needs about 28 on a 96 seal.
- `mouse_filter = IGNORE` on Plate, Seal, stars and particles.

**New file `src/data/ui/results_print.json`** (UI words only, merged by `Loc` automatically): `res_seal` {"vi": "Thắng",
"en": "Won"}, `res_did` {"vi": "Bạn đã làm được", "en": "What you managed"}, `res_stars_of` {"vi": "%d trên 3 sao",
"en": "%d of 3 stars"}.

**Changes in `src/ui/results.gd`**
- `_ready()`: compute `wide`; replace the `left` panel block (portrait, `UI.stars`, the five `"%s: %d"` labels, bonus / mark /
  helper lines) by `ResultPrint.make(...)`, kept in `var _print`; keep the `Objectives.add_mark` + `Save.save()` side effect
  where it is. Build `btns` as `HFlowContainer` (narrow) or a top-aligned `VBoxContainer` in a third column of `hb` (wide);
  every later line only calls `btns.add_child`, so the button code stays single. Loss order in `rv`: voice, goals, tips,
  look-again, recap, codex count. Teaser becomes `UI.well(UI.rich(...))`. Title recolour on a loss.
- `_voice_panel()` and `_goals_block()`: return `UI.card(...)` instead of `UI.panel(...)`; sizes and colours of 2.3.
- `_look_again()`: answer colour from `Pal.pick("ok", UI.GREEN).to_html(false)` instead of the literal; size 22.
- `_feedback_row()`: `UI.quiet`, `INK_SOFT` instead of `Color(UI.INK, 0.75)`, `UI.selected` on the picked button.
- Add `func platform_idle() -> bool: return _print == null or _print.is_done()`. "results" stays in
  `Platform.IDLE_SCREENS`; this tells the pacer to render at full rate only during the one-second sequence.
- All font sizes 19, 20, 21 in this file become 22 (or 18 for the helper line): the floors of 00 section 3.

**Must not change** (asserted by tests, or relied on by other code)
| Test | What it holds us to |
|---|---|
| `tests/screen_perf_tests.gd` | the source of `results.gd` may not contain `create_tween`, `create_timer`, `Timer.new`, `func _process(`, `set_process(true`; `Platform.pace("results", 0, true).low` stays true. All tweens go in `result_print.gd` |
| `tests/combat_logic_tests.gd` `test_results_guard` | `_input`, `GUARD_MS` 900, `REPRESS_MS`; a Button holds focus 3 frames after a loss with args `{episode, win}` only; Space presses it once after 1.1 s |
| `tests/result_voice_tests.gd` | `LOSS_LINES`, static `loss_key()`, static `companion()`; win tree text holds the fate in VI and EN and `kind_true`, never `lv_game_line`; no `lv_fate` without an entry; loss holds `lv_game_line`; the focused Button's `text == Loc.t("btn_retry")` exactly (icons go in `Button.icon`); every `ScrollContainer` and visible Button inside 1280x720 and 1558x720 |
| `tests/goals_logic_tests.gd` `t_results_layout`, `t_easy_button` | same bounds with the class code panel (tallest case), vi and en, bilingual; a Button with `text == Loc.t("goal_btn_easy")` exists exactly when offered; `Save "seals"` is still written by `_goals()` (that data is not the visual Seal) |
| `tests/mastery_tests.gd` | `args` and `_mastery()` work on a node outside the tree, counted once; under the scroller only buttons may have `MOUSE_FILTER_STOP`, so `_pass_drags(rv)` stays the last call after every card is added |
| `tests/learning_moment_tests.gd` `test_results` | the screen is added straight to `root` with no theme; text holds `lm_look_again`, the question, `"✔ " + answer`, the explanation |
| `tests/old_save_tests.gd`, `tests/soak_tests.gd` | opens through the router with sparse args: every `args.get` keeps a default; nothing outlives the screen |
| `tools/smoke_ui_driver.gd`, `tools/layout_audit.gd` | cases `results` win / lose: no `BUTTON_OVERLAP`, `*.smalltargets.txt` clean |
Also unchanged: every route and callback of the buttons, `PT.record_run`, `CL.result_for_run`, badge / mastery / goals logic,
`Music.play`, and all history text (fate, recap, tips, codex bodies, teaser, loss lines) character for character.

**Performance limits**: at most 30 more nodes than today; one Tween with at most 12 tweeners; one particle node of 24
squares, 3-star wins only; no new texture besides the companion portrait already in `Fx.tex`; zero work after 2.2 s (the
screen sleeps again). Height budget at 1280, worst case (class code + feedback + two button rows): 128 + 86 + 140 + 60 +
118 + 4 x 10 = 572 of 600; the scroller minimum 96 is the only flex, so keep separations at 10 there.

## 5. Work split
| # | Task | Files (disjoint) | Acceptance: headless test | Acceptance: web screenshot |
|---|---|---|---|---|
| T1 | The award print widget, its three strings, its test | new `src/ui/result_print.gd`, new `src/data/ui/results_print.json`, new `tests/result_print_tests.gd` | `make()` with stars 0..3: named nodes exist; seal and stars absent when `win` is false; `is_done()` false right after a 2-star win and true after 1.3 s; true at once with `reduce_motion`; an injected key press makes it true on the next frame and the event is not handled; seal label fits inside the seal in vi and en | 3-star win, 1280x720: three gold stars with a red offset plate, seal square on the top right of the portrait, text inside it; 1-star win: two smaller uncarved stars |
| T2 | Screen layout: print on the left, cards, next-step row / column, loss order, `platform_idle` | `src/ui/results.gd` | all tests of the table in 4 pass unchanged, plus T3 | `vi_results_win`, `vi_results_lose`, `en_*` at 844x390: no frame inside a frame; phone shows the button column and at least 8 recap lines; loss shows no stars, no zeros, indigo title, one red block |
| T3 | Layout matrix test for the new screen | new `tests/result_layout_tests.gd` | vi / en x win / loss x class code on / off x 1280 / 1558 x text scale 100 / 115 / 130: buttons and scroller inside the canvas, every Button >= 56 high, no `PanelContainer` with the sheet stylebox inside another one, primary is child 0 of `NextStep` and focused, `platform_idle()` true on a loss | `big_results_*`: nothing clipped, primary label not pale when focused |
| T4 | Flatten the two frames that other files put inside the reading sheet | `src/ui/tip_card.gd`, `src/ui/classroom.gd` (`code_panel` only) | their own tests pass; both return a card recipe (`PAPER_LIGHT`, `INK` 2, radius 12), no literal `fff4d6`, hint text `INK_SOFT` | `vi_results_win__scrolled`: "Did you know" is a flat card; class code panel has an ink edge and gold only as fill accents |
Order: T1 first (T2 needs `make`, `is_done`); T3 and T4 in parallel with T2. T4 touches files that other specs may own:
agree with those owners before starting.

## 6. The one wow, and what is left out
**Wow: "in hai nước, rồi đóng triện" (two passes, then the seal).** Each earned star is printed the way a Đông Hồ sheet is: the
gold colour block appears a hair out of register, then the black key block lands on it with a wooden knock, and last the
red seal comes down and the whole sheet dips 3 units under the press. It lasts one second, costs eight nodes and one tween,
and it is the game's own subject (woodblock printing) used as the reward, not a borrowed slot-machine effect.

Left out on purpose:
- Count-up numbers, coin showers, multipliers, "claim" buttons, chests, streak or daily-loss pressure, timers, any offer
  that appears only after a loss. Merit is one ledger row with a plain number.
- Confetti for every win: the burst is for three stars only, so it keeps its meaning.
- Grey stars, zero rows, red text, a sad face or a `bad` sound on a loss; and no "so close" line that is not true (the
  boss-health goal line already says it, with a number).
- A portrait of the defeated commander: there is no verified art for most of them, and a made-up face next to a "true
  history" badge would be wrong.
- Motion in the reading column, idle loops, an attention pulse, shaders, a second sheet for the buttons, a fret band.
