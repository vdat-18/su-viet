# 14 - Khung trò chơi phụ / Mini-game shell: "Trò nào cũng một tờ tranh, cùng một con triện"

One shared shell for every mini-game in `src/ui`: header (back, title, score plaque, help), intro card, end card, score
display. Follows `00-huong-thiet-ke.md` exactly (tokens, type, surfaces, motion); nothing here adds a colour or a font.
Sampled: blitz, memory, match_three, minigames (who / place / tf), hero_match, spotdiff, guess_year, jigsaw, sorter, drum,
tide_game, word_guess (plus merge_eras, millionaire, dike, crossword for the test contracts).

## 1. Today, and why it falls flat
1. 159 screens call `UI.page()` and then improvise: 60 own a `_show_home`, 48 a `_show_result`, 90 a `_clear`. No shared code.
2. The score is in a new place every time: a red "0/5" (spotdiff), three plain lines in a side sheet (memory, jigsaw), a
   centred label row (blitz), one 20-unit sentence (match_three). A child has to find it again in each game.
3. "How to play" is 2-4 stacked labels in three colours, down to 15-17 units with `Color(INK, 0.65-0.85)` (under the 00
   floors); there is no help once play starts; mode switches are `"[x] "` text plus a yellow `modulate` (18 files).
4. Endings do not reward: a 34-unit line and still stars in a scroll, `UI.panel(learn)` nested as a sheet (16 files); in
   board games the win is one sentence changing in a side panel (`vi_jigsaw_auto`). 72 files play `win`; nothing moves.
5. The right half of the header is an empty rule (`vi_drum_auto`, `vi_minigames_tf`) while "Chọn trò khác" takes a whole
   row, and sheets are beige on beige. 150 games read as 150 small apps, not one product.

## 2. Target design
### 2.1 One new file, six calls (`const Shell := preload("res://src/ui/game_shell.gd")`, static, no `class_name`)
```gdscript
static func open(screen: Control, title: String, back := "explore", opts := {}) -> VBoxContainer   # wraps UI.page, same return
#   opts: help (Array of step strings), keys (String), on_help (Callable(open: bool)), action (Button), back_args (Dictionary)
static func stat(content: VBoxContainer, id: String, icon := "", min_w := 72) -> Label           # one plaque segment
static func bump(value: Label) -> void                                                            # score changed
static func intro(parent: Control, spec: Dictionary) -> PanelContainer
#   spec: lead, steps, keys, extra (Control), best (String), stars (-1 = none), stars_total, seal, start_text, start, note
static func finish(parent: Control, spec: Dictionary) -> PanelContainer
#   spec: won, head, score (-1 = none), best, new_best, stars, stars_total, stats (Array of String), learn_title,
#         learn (Array of String), body (Control), buttons (Array of [text, Callable, role, node_name]), note
static func cheer(screen: Control, anchor: Control, tier: String) -> void    # board games: seal on the board, no card
static func tier(won: bool, new_best: bool, stars: int, stars_total: int) -> String   # pure: "", "done", "good", "best"
static func header_fit(avail: float, title_w: float, help_w: float, action_w: float, seg_w: Array) -> Dictionary  # pure
```
All texts are passed in by the game from its own string keys (history lines stay untouched). The shell owns seven new keys (4.1). `tier` and `header_fit` are pure helpers for tests.

### 2.2 Desktop, canvas 1280x720 (margins 40 / 28 / 24; header row y 28-84, never taller than 56)
```
x40                                                                                                            x1240
[< Quay lại ] HỎI NHANH 60 GIÂY ◆───────○───────◆  ╭ (xu) 12 điểm │ (tim) 3 │ 0:42 ╮  [(đèn) Cách chơi]    <- play
  150x56        H1 38 RED            rule (grows)      ShellPlaque, lacquer, h56          ShellHelp, h56

            ╔═══════ ShellIntro: L1 sheet 760 wide, x260-1020, top y108, height by content (max to y696) ═══╗
            ║ CÁCH CHƠI                                    (H2 28 Phudu RED)                       ┌──────┐ ║
            ║ ─────────────────── 2-unit line, Color(RED, 0.55) ───────────────────                │ XONG │ seal 80
            ║ (1) Mỗi câu có hai đáp án. Chọn đáp án đúng thật nhanh.   ┐ ShellSteps: T_BODY 22    │ DONE │ only if
            ║ (2) Đúng liên tiếp thì được cộng thêm điểm.               │ INK, column <= 640,      └──────┘ earned
            ║ (3) Hết 60 giây thì dừng.                                 ┘ number coin 32, row gap 12
            ║ ┌ well: Phím mũi tên trái / phải, hoặc A / D  (T_CAPTION 18 INK; only if Platform.show_keys()) ┐
            ║ [ Dễ (đang chọn) ] [ Thường ]        <- `extra`: the game's own option row, 64 high, UI.selected
            ║ ( Kỷ lục: 24 )  ★ ★ ☆                <- ShellBest: gold badge h28 + UI.stars(n, 28)
            ║                 ┌──────────────────────────┐
            ║                 │         BẮT ĐẦU          │  <- ShellStart: UI.primary 320x64, T_CTA 28, holds focus
            ║                 └──────────────────────────┘
            ║ Bản nháp, chờ giáo viên duyệt.       <- note: T_MICRO 16 INK_SOFT (credit / draft lines only)
            ╚═══════════════════════════════════════════════════════════════════════════════════════════════╝

            ╔═══════ ShellEnd: same sheet, same place ════════════════════════════════════════════╗ ┌──────┐
            ║ (dấu ✔) HẾT GIỜ!            mark 32 + H2 28 Phudu: GREEN if won, INDIGO if not yet   ║ │ NHẤT │ seal 104
            ║ ★ ★ ☆                       ShellStars: UI.stars(n, 44)                              ║ │ BEST │ hangs 14
            ║ 18   ( Kỷ lục: 24 )         ShellScore: Phudu 38 INDIGO + gold misprint; gold badge  ║ └──────┘ over the
            ║ ┌ well: Đúng 14/17 · Chuỗi dài nhất 6            (ShellStats, T_BODY 22 INK) ┐         corner
            ║ ┌ card L2: (đèn) Điều em vừa học   (T_H3 24 RED) ───────────────────────────┐   <- only this middle
            ║ │ fact lines from the game, T_BODY 22 INK, column <= 640                     │      part scrolls
            ║ └────────────────────────────────────────────────────────────────────────────┘
            ║ [ Thoát ]  [ Chia sẻ ]  [ Chơi lại ]  [ Màn tiếp (primary) ]   row h64, outside the scroll, primary last
            ╚═════════════════════════════════════════════════════════════════════════════════════╝
```
### 2.3 Phone 844x390 = canvas 1558x720 (1 unit = 0.54 css px, text 115%: body 25, caption 21). Two columns when W >= 1500
```
[< Back ] SPEED ROUND ◆────────────────○────────────────◆ ╭ (coin) 12 pts │ (heart) 3 │ 0:42 ╮ [(lantern) How to play]
     ╔══════════ ShellIntro / ShellEnd: 1100 wide, x229-1329, y108-696, columns 640 + 24 gap + 380 ═════════════╗
     ║ HOW TO PLAY                                         │ ( Best: 24 )  ★ ★ ☆                      [seal] ║
     ║ ────────────────────────────────────                │ [ Easy (selected) ] [ Normal ]    64 high        ║
     ║ (1) step text, 25 units = 13.5 css px               │                                                  ║
     ║ (2) step text          left column scrolls          │ ┌──────────────────────────────┐                 ║
     ║ (3) step text          when it is too tall          │ │            START             │ 380x84 primary  ║
     ║ note                                                │ └──────────────────────────────┘ under the thumb ║
     ╚═════════════════════════════════════════════════════════════════════════════════════════════════════════╝
 End card: left = head, stars, score, stats, learn card (scrolls). Right = buttons stacked 380x64, gap 12, primary on top.
```
A raw 844x390-unit viewport exists only in tests (section 4.3): there the sheet is `min(760, W - 80)` wide, one column.

### 2.4 Elements
| Element (node name) | Size | Surface and colour tokens | Type | Ornament |
|---|---|---|---|---|
| Back, H1, rule | as `UI.page()` | as 00 section 5 L0 (central restyle) | H1 38 Phudu `RED` | misprint + rule (from 00) |
| `ShellPlaque` | h 56, width by content, 1-3 segments | L3 `UI.lacquer`: `HUD_BG` 0.94, rim `Color(GOLD, 0.85)` 2, radius 12, pad 12; 2x28 rim-colour divider between segments | T_BODY 22 SemiBold; first segment `GOLD_LIGHT`, others `PAPER`; fixed `min_w` | the gold rim |
| `ShellStat_<id>` | icon 24 + 8 + Label | icons: existing `UI.icon("coin" / "heart")`, `UI.stars(1, 22, 1)`, or none | text and format set by the game | none |
| `ShellHelp` | h 56, natural width | default carved block via `UI.button_icon("lantern", ...)` | T_BODY SemiBold `INK` | none |
| `ShellIntro` / `ShellEnd` | 760 (or 1100 two-column) | L1 sheet (`UI.panel`), one per screen, never inside a sheet; divider `Color(RED, 0.55)` 2 | lead H2 28 Phudu `RED` (<= 40 chars, else T_H3) | seal only |
| Step row | coin 32 + 12 + text | coin: `GOLD` disc, `INK` keyline 2, `INK` digit SemiBold 18, drawn in one `draw` callback | T_BODY 22 `INK`; second language T_CAPTION `INK_SOFT` | none |
| `ShellStart` | 320x64 (380x84 phone) | `UI.primary`, the only red block on the screen | T_CTA 28 `PAPER_LIGHT` | none |
| `ShellBest`, new-best | h 28 pills | `UI.badge(text, "gold")`: `GOLD` fill, `INK` label, ink border 2 | T_CAPTION SemiBold | none |
| `ShellScore` | min width 120 | on the sheet | Phudu 38 `INDIGO` + `UI.misprint(GOLD)` | misprint |
| `ShellStats` | full width | `UI.well` | T_BODY 22 `INK` | none |
| `ShellLearn` | full width | L2 `UI.card` (replaces nested `UI.panel(learn)`); `kind_badge` line kept | title T_H3 24 `RED`, lines T_BODY `INK` | lantern icon 28 |
| `ShellSeal` | 80 intro, 104 end and cheer | `UI.seal`, `RED`, radius 12%, -4 degrees, 14 units over the top-right corner | Phudu at 34%, `PAPER_LIGHT`; 4-letter words: Xong/Done, Giỏi/Good, Nhất/Best, both stacked when `Loc.bilingual` | the seal |
| End buttons | h 64, equal widths | default blocks; exit is `UI.quiet`; exactly one `UI.primary` (next level if any, else play again) | T_BODY SemiBold | none |
| `ShellHelpSheet` | modal, sheet <= 760 | `SCRIM` + one L1 sheet with the same steps, primary `ShellHelpClose` "Đã hiểu / Got it" | as intro | none |

Ornament count stays at three kinds per state: play = misprint, rule, plaque; intro and end = misprint, rule, seal (the
plaque is hidden while a shell card is up, the score is on the card). That is why the cards use a plain line, not a band.
Not won: head `INDIGO`, no mark, no seal, stars shown empty, primary = play again. A loss is "not yet", never red.

## 3. States and motion (durations and easings are the 00 section 8 tokens)
| Moment | Motion | Reduced motion / `low_fx` |
|---|---|---|
| Screen enter | plaque and help `UI.enter("rise")` 0.18 s, 0.03 s apart; game content is not animated by the shell | appear in place |
| Intro enter | sheet rise 16 units + fade, 0.32 s cubic out; steps stagger 0.03 s; `ShellStart` has focus from frame 0 | fade <= 0.12 s, no stagger |
| Idle | nothing moves. Once, if the intro is still up after 6 s: `ShellStart` scale 1 -> 1.04 -> 1, two cycles | no pulse |
| Press | carved-block states from 00 section 6; Help opens the modal in 0.32 s; Esc / B / tap on scrim closes it first | colour only |
| Score change | `bump`: segment scale 1 -> 1.15 -> 1 in 0.20 s (offset transform); a running bump is killed, never stacked | label colour swaps to `PAPER` for 0.12 s |
| Success | 0.00 sheet rise; 0.20 / 0.40 / 0.60 stars pop (back out 0.22 s, `good` pitch 1.0 / 1.12 / 1.26, vol 0.7); 0.20-0.80 score counts up in 6 steps; 0.90 seal stamps (scale 1.6 -> 1, -12 -> -4 degrees, 0.22 s, `stake` vol 0.6 pitch 1.2, haptic tap). Ends at 1.12 s. Any press jumps to the final state; buttons work from frame 0 | everything in place at once, one `stake`, final number shown |
| Not won | sheet rise only; no stars pop, no seal, no shell sound | fade only |
| `cheer` (board games) | the same seal stamp on the board's top-right corner at 0.25 s; the board stays visible and usable | seal appears in place |

The game keeps playing `win` / `lose` itself (72 files do); the shell never adds a second one. High contrast and
dyslexia modes: plaque alpha 1.0, no misprint, no seal notches or rotation (inside `UI.seal`).

## 4. Implementation notes
### 4.1 What to add
- `src/ui/game_shell.gd`: `extends RefCounted`, static functions only, no `_process`, no `await`, no `Fx.main`, no Save writes.
  Modal uses one inner class `HelpSheet extends Control` (`_input` takes `ui_cancel` before `esc_back.gd` sees it; focus is
  trapped and returns to `ShellHelp`; `on_help.call(true / false)` lets a timed game stop its clock; never `tree.paused`).
- `open()` calls `UI.page(screen, title, back, back_args)` and returns its content box unchanged. The header row is
  `content.get_parent().get_child(0)` (assert it is an `HBoxContainer` whose first child is a Button starting `"< "`).
  It appends `ShellPlaque` (hidden until the first `stat()`), `opts.action` if given, and `ShellHelp` (only if `help`).
- `ShellHelp` is created with `FOCUS_NONE` and set to `FOCUS_ALL` by one `call_deferred` queued after `UI.page()`:
  `keynav.gd` queues its first-focus pick earlier, so default focus stays on the game's first button, not on Help.
- Header fit (`header_fit`, pure; run at build and on `screen.resized`, sizes from `get_combined_minimum_size()`): if
  `150 + title + rule 60 + plaque + action + help + gaps of 16` exceeds `W - 80`: hide the rule (expand spacer instead),
  then hide plaque segments last-first, then Help. Hidden segments stay alive, so the game's Label fields keep working.
- `intro` / `finish` add `CenterContainer (expand) > PanelContainer` to `parent` (the game's `_body` after its `_clear()`).
  Inside: head, `ScrollContainer` (expand, may shrink to 0), button row outside the scroll. Width from
  `screen.get_viewport_rect().size.x` (`screen.size` can be zero in `_ready`). Shell-made nodes are named `Shell*`;
  nodes the game passes in (`extra`, `body`, a `node_name` for a button) keep their names. One primary is enforced.
- Layer B helpers (`UI.lacquer`, `card`, `well`, `badge`, `seal`, `misprint`, `button_icon`, `enter`, `stamp`, `selected`,
  `quiet`) are called only through private wrappers `_lacquer()`, `_seal()`... in the shell. Until Layer B lands, each
  wrapper builds the 00 recipe from `UI.box()` and a `draw` callback, marked `# TODO(layer-B)`: one place to switch.
- `src/data/ui/game_shell.json` (merged by `Loc` automatically; run `tools/check_ui_strings.py`): `shell_help`
  Cách chơi / How to play, `shell_got_it` Đã hiểu / Got it, `shell_learned` Điều em vừa học / What you learned,
  `shell_seal_done` Xong / Done, `shell_seal_good` Giỏi / Good, `shell_seal_best` Nhất / Best, `tip_shell_help`.
  Sentence case in the file; Phudu gives the capitals (never `to_upper()`).

### 4.2 Migration recipe (per game; M1 alone is already a visible gain)
| Step | Time | Edit |
|---|---|---|
| M1 header | 2 min | add the `Shell` const; `UI.page(self, T, B)` -> `Shell.open(self, T, B, {"help": [Loc.t("x_intro"), Loc.t("x_intro2")], "keys": Loc.t("x_keys")})` using the game's existing help keys. Timed game: add `on_help`. |
| M2 score | 3 min | `_hud = UI.label(...)` + `side.add_child(_hud)` -> `_hud = Shell.stat(content, "score", "coin")`; same variable, same text format; call `Shell.bump(_hud)` where the score rises. At most 3 segments, most important first. |
| M3 cards | 5-10 min | intro / top of `_show_home()`: label stack -> `Shell.intro(_body, {...})` (level lists and mode rows go in `extra`; no `start` when the levels are the buttons). `_show_result()` after `_clear()` -> `Shell.finish(_body, {...})` with the same callbacks and `Shell.tier(...)`. In touched lines: `"[x] "` + `modulate` -> `UI.selected`, `Color(UI.INK, 0.x)` -> `UI.INK_SOFT`, drop `UI.panel(learn)`. |
| M3b board games | 3 min | no end card (the solved board must stay visible): in `_win()` add `Shell.cheer(self, board, Shell.tier(true, improved, -1, 0))`; keep `_msg` and captions as they are. |

Families: round games (blitz, guess_year, hero_match, sorter, minigames) take M1-M3; level ladders (match_three,
tide_game, merge_eras, dike, millionaire, word_guess) take M1-M3 with `extra`; instant boards (memory, jigsaw, drum,
spotdiff, crossword) take M1, M2, M3b. Order by likely traffic (entry points: menu "Surprise", home strip, Games hub):
1. Pilot, one per family: `blitz`, `match_three`, `spotdiff`.
2. One tap away (`surprise.gd` ACTIVITIES + `minigames.gd` MORE_GAMES + Explore MAIN): `minigames`, `minigames2`,
   `jigsaw`, `drum`, `memory`, `word_guess`, `order_game`, `picquiz`, `whoami`, `factcheck`, `sorter`, `crossword`,
   `crossroads`, `mapquiz`.
3. Game picker catalog, where the end card pays most: `guess_year`, `hero_match`, `anachron`, `duel`, `battle_puzzle`,
   `party`, `dike`, `tide_game`, `march_run`, `millionaire`, `merge_eras`, `bai_choi`, `banh_chung`, `detective`,
   `era_runner`, `supply_run`.
4. Long tail in `src/data/game_catalog.json` `items` order, then the rest of `main.SCENES`: M1 everywhere, M2 / M3 where
   the file has `_show_result`. Creative and reading screens (colouring, stickers, village, river, comic_maker) take M1 only.
Not shell screens: menu, timeline, journey, story, results, settings, shop, codex, explore, teacher / parent / classroom.

### 4.3 What must not change (grep of `tests/`, `tools/`, `src/ui/keynav.gd`)
- Back button text starts with `"< "`: `src/ui/keynav.gd:25,116`, `tools/smoke_ui_driver.gd:335`, and the `_buttons()`
  helper in `century_clock_tests:409`, `hai_nua_ban_do_tests:470`, `in_tranh_dong_ho_tests:320`, `nong_lich_tests:598`,
  `script_story_tests:368`, `source_types_lab_tests:422`. `UI.page()` signature and return value stay; no shell button
  text may start with `"< "`. (If the 00 chevron replaces the text, those nine places move in that same change.)
- Every visible Button >= 56 high, at raw 844x390 and 1280x720 viewports (tests add the screen to a `SubViewport` of that
  size in units, with no `main`): `_buttons_ok` in `match_three_tests:489,560,599`, `tide_game_tests:364`,
  `millionaire_tests:380,398,458,473`, `merge_eras_tests:445,473,506,564`, `word_guess_tests:344,358,376`,
  `hero_match_tests:264`. Buttons inside the window: `merge_eras_tests:469`, `word_guess_tests:331`.
  Board room at 844x390: `merge_eras_tests:463`. Hence: header stays one 56-unit row, `header_fit`, end buttons on screen.
- Node names: `hero_match_tests:247,252` (`Progress`, `Answer3`, `HeroName`, `Share`, `Again`); `QNext` (9 uses in the
  can_chi, daily_life, instruments, names_capitals, street_names tests), `StreetInput` (street_names), `Next` (kidstory).
- Fields read by tests: `spotdiff_tests:135,147,166` (`_count.text == "0/5"`, `_caption.get_child_count()` 0 then 2,
  `_hint_btn.disabled`), `merge_eras_tests:579` (`_info.text`, `_card.text`), `millionaire_tests:401` (`_answers`),
  `sea_islands_tests:415` (`_body.get_child(1).get_child(0)`: update that line when sea_islands is migrated).
- Each game's Save keys, string keys (button labels feed `UI.hint_key` tips), `Sfx` calls, `platform_idle()`, args.

### 4.4 Performance limits
- No `_process`, shader, particles or timers that repeat. Extra nodes: header <= 14, intro <= 40, end <= 60 plus fact lines.
- Every tween is per event and finite; the end sequence is over in 1.12 s, so `Platform.scan` reports idle after its
  1.5 s tail. Count-up is 6 `tween_callback` steps with 6 strings built once: no per-frame allocation.
- One shared static `StyleBoxFlat` for the plaque, seals cached by (text, size, colour) in `UI.seal`; coins and dividers
  are `draw` callbacks that run only on redraw. `stat()` text is set by the game only when it changes.

## 5. Tasks
| # | Files (disjoint) | Work | Acceptance: headless test | Acceptance: smoke shot (`tools/smoke_ui.sh`, never a window) |
|---|---|---|---|---|
| T1 | NEW `src/ui/game_shell.gd`, `src/data/ui/game_shell.json`, `tests/game_shell_tests.gd` | the six calls, modal, fit, wrappers | bare Control in a `SubViewport` at 1280x720, 1558x720 and raw 844x390; vi / en / bilingual; text 100 / 115 / 130; reduce motion on / off. Assert: `Shell*` names exist; header row height 56 and inside the window; every Button >= 56 and inside the window; first child of the header still starts `"< "`; focus owner after 2 frames is not `ShellHelp`; `tier()` and `header_fit()` tables; one primary; after 2.0 s of frames `Platform.screen_busy(Platform.scan(n))` is false; with reduce motion every `offset_transform_scale` is ONE and the seal is visible on frame 1; `Palette.contrast_ratio >= 4.5` for each text / surface pair used | none (no route yet) |
| T2 | `src/ui/blitz.gd`, `src/ui/match_three.gd`, `src/ui/spotdiff.gd`, `tools/smoke_ui_driver.gd` (end-state cases: optional 4th item = method to call, e.g. blitz `_end`) | pilot M1-M3 / M3b | `match_three_tests`, `spotdiff_tests` green with no test edits; NEW `tests/game_shell_pilot_tests.gd`: blitz intro has `ShellIntro` + `ShellStart`, `_start()` shows 3 plaque segments, `_end()` shows `ShellEnd` with one seal at most | `vi_blitz_auto`, `vi_blitz_end`, `vi_match_three_auto`, `vi_spotdiff_auto` at 1280x720 and 844x390: header in one row, gold-rimmed plaque right of the rule, one sheet (none nested), one red button, seal overlaps the corner, phone card in two columns |
| T3 | the 14 files of order group 2 (one owner per file; split freely across parallel workers) | M1-M3 per family | each `tests/<game>_tests.gd` green unchanged (jigsaw, drum, word_guess, mapquiz, sorter_check); `game_shell_pilot_tests` extended with one open-and-finish pass per migrated route | `vi_<route>_auto.png` both sizes; `*.smalltargets.txt` stay clean; no label under 18 units in the cards |
| T4 | the 16 files of order group 3 | M1-M3 with `extra` level lists | their suites green unchanged (`_buttons_ok` at both sizes is the gate) | same checks; level list scrolls inside the card, buttons never leave the window at 844x390 |
| T5 | remaining catalog routes, batches of 10 files | M1 sweep, M2 / M3 where `_show_result` exists | full `tools/run_tests.sh` | contact sheet via `tools/smoke_ui_sheet.py`: every game header looks the same |

T1 first; T2 proves the API on three families; T3-T5 run in parallel after T2 (files never overlap; nobody edits `ui.gd`).

## 6. The one "wow", and what is left out
**Đóng triện (the seal stamp).** Every game, whatever its rules, ends the same way: stars pop, the score counts up, and a
vermilion seal thuds onto the corner of the sheet (or of the solved board) with the woodblock `stake` sound and a haptic
tap: Xong, Giỏi or Nhất. Next visit, the intro card of that game still carries the seal the child earned (the game passes
`seal` from its own best / stars keys). One 1.1-second ritual, 150 games: that is what makes them one product, and a
child will replay a level to turn "Xong" into "Nhất". It costs one cached texture and two tweens.

Left out on purpose: confetti or any particles (00 allows them on the main results screen only); a shell-level pause or
timer; an automatic tutorial overlay on first visit (it would cover instant boards and break their tests); replacing
each game's own strings with shared ones (tips and translations hang on them); new Save keys; per-game accent themes;
a help hotkey; moving game-specific bars (spotdiff "Gợi ý", jigsaw size buttons) into the header; fret bands on cards
(ornament budget); any edit to `ui.gd`, `keynav.gd` or `esc_back.gd`.
