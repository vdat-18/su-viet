# 05 - Chọn bài và dòng thời gian / Episode select and timeline: "Đường in mực vàng" (the road inked in gold)

Screens: `src/ui/journey.gd` (route `journey`, the map, reached from the menu), `src/ui/timeline.gd` (route `timeline`, full list
and options, reached from results / story / the map), `src/ui/yearline.gd` (route `yearline`, the year scrubber). Tokens, helpers
and recipes are those of `00-huong-thiet-ke.md`; nothing here adds a colour or a font. Units are canvas units (720 high).
Data today: 38 episodes in 18 era runs (some runs are one episode with a 30-character era name).

## 1. Today, and why it falls flat
- Journey: 37 of 38 nodes are the same grey padlock disc; the road shows nothing of what you have done or what waits ahead.
- A finished lesson is a green disc with a tick: no picture, no trophy, no reason to scroll back and feel proud.
- Era banners and the record plate use 14-15 unit text with tightened line spacing (below the floor, cut on phones); `b7a98c`,
  `Color.WHITE` and many `Color(INK, a)` texts are off-token.
- Timeline: 250-wide cards all look alike, the selected card is not marked at all, and "year - title" runs to 70 characters in Phudu.
- Yearline: six stacked rows of era names and 1-unit stripes eat the track, three red primaries compete, and nothing says "drag me".

## 2. Target design

### 2a. Journey map (the main screen). 1280x720
```
y28  [‹ Quay lại]  HÀNH TRÌNH  ◆──────────◦──────────◆   (★ Sao 5/114)   [Danh sách & tuỳ chọn]         header 56
y96  ┌ Thời tiền sử ─────────┐┌ Thời dựng nước ───────────────────────────┐┌ Thời Bắc thuộc ───   era plates 60
     └┬──────────────────────┘└┬──────────────────────────────────────────┘└┬──────────────────   road strip 396
      ◆                        ◆               ┌ Tiếp theo ┐                 ◆                     (scrolls sideways)
      ¦        (picture)       ¦   (picture)        ▼                        ¦     ( lock )
  ════╪═══════(  ep 1   )══════╪══(  ep 2   )════(   ▶   )- - - - - - - - - -╪- - -(      )- - - - - (
      ¦        (   ▣tick)      ¦   (  ▣tick )    (  RED  )     ( lock )      ¦                  ( lock )
                 Bài 1               Bài 2        [Bài 3]        Bài 4              Bài 5         Bài 6
                 ★★★                 ★★☆         Tiếp theo     Đang khoá          Đang khoá     Đang khoá
y492 ▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂ scrollbar 12 (theme) ▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂▂
y504 ╔═ sheet 184 (the only L1 sheet on the screen) ════════════════════════════════════════════════════════════════╗
     ║ ┌─────────┐  AN DƯƠNG VƯƠNG VÀ THÀNH CỔ LOA                                              ┌───────────────┐ ║
     ║ │ picture │  Bài 3 · Khoảng 257–179 TCN · Thời dựng nước                                 │   ▶  Chơi     │ ║
     ║ │ 240x150 │  (done only)  ★★☆  Đã xong · 2 sao    Khó · Phụ ✓ · 221 giây                 └───────────────┘ ║
y688 ╚═ └─────────┘ ════════════════════════════════════════════════════════════════════════ [Tới bài tiếp theo] ═══╝
```
### 844x390 phone = canvas 1558x720 (1 unit = 0.54 css px, fresh saves at text 115%)
```
y28  [‹ Back]  JOURNEY  ◆───────────────────◦───────────────────◆     (★ Stars 5/114)     [List & options]      56 = 30 css px
y96  era plates 60, text 21 ............................................................ 6.8 nodes visible (5.6 at 1280),
     nodes 120 (65 css px) every 216; a node is always cut at the right edge = "there is more that way"
y504 ╔ picture 240x150 │ title 28, caption 25, record 21 ............................... │ [ ▶ Play  260x84 ] right thumb ╗
```
Same rows and heights at both sizes; only the width grows. Constants: `STEP 216` (was 196), `NODE 120` (128), `MID_Y 220`,
`WAVE 36` (54), `BANNER_H 60` (52); `EDGE 130`, `ROAD_H 396`, `CARD_H 184` stay. Worst-case stack inside the 384 strip at 130%
text: plate 0-60, flag top >= 68, node bottoms <= 316, tag + status line <= 382.

| Element | Size | Colours (tokens) | Type | Ornament / notes |
|---|---|---|---|---|
| Progress chip (header, after the rule) | h 44, not a button | `UI.lacquer`: `HUD_BG` 0.94, rim `GOLD` 0.85 2 | "Sao %d/%d" SemiBold 22 `GOLD_LIGHT`, fixed min width 150 | `icon_tex("star", 24, GOLD)`; sum of `stars` / 3 x episodes |
| Era plate | run width - 8, h 60 | `box(INDIGO, INK, 10, 3, 6)`, label `PAPER_LIGHT` | BVP SemiBold `mini(UI.fs(18), 21)`, 2 lines, ellipsis, normal line spacing | plate shadow `Color(RED, 0.30)` (3, 3); the full name is always in the sheet caption |
| Era post | 2 wide, plate bottom to road | `INK`; lozenge 7 `GOLD` + ink 2 where it meets the road | | drawn in `_draw_road`, once |
| Road, not yet walked | 30 wide | ink edge `INK` 30, fill `PAPER_SHADE` 24, centre dashes `INK_SOFT` 3 (10 on / 10 off) | | one `draw_polyline` pair + one `draw_multiline` |
| Road, walked | 30 wide | fill `GOLD` 24, dashes `INK` 3 | | lives in `_walked`, a clipped child (see 4) |
| Node `done` | disc 120 | rim `INK` 5, ring `GOLD` 6, face = the episode's own card picture (round crop, r 49); `GOLD_LIGHT` until it arrives | | side band `PAPER_SHADE` (0, 5); tick seal 44 at 45 degrees on the rim: `RED` square r 5, `PAPER_LIGHT` tick 5, rotated -4 |
| Node `next` | disc 120 | face `RED`, rim `INK` 5, band `RED_DEEP` (0, 5) | play triangle `PAPER_LIGHT` | flag above + pulse ring `RED` 6 (existing `_pulse`) |
| Node `open` (unlock-all only) | disc 120 | face `GOLD_LIGHT`, rim `INK` 5, band `PAPER_SHADE` | open-book lines `INK` | |
| Node `locked` | disc 120 | face `PAPER` opaque, rim `INK_SOFT` 3, no band (an uncarved block lies flat) | padlock `INK_SOFT` | no picture is loaded for it: the art is the reward |
| Node hover / pressed / focus | | hover face `GOLD_LIGHT` (done: rim only -> `RED_DEEP`); pressed: band gone, face 4 lower; focus `GOLD` 4 + ink halo, radius +6 | | never recolour the label |
| Lesson tag (under node) | h 28, pill | plain: `INK` text, `PAPER` outline 8. **Selected**: `box(INDIGO, INK, 14, 2, 10)`, text `PAPER_LIGHT` | "Bài N" SemiBold `fs(18)` | "state is indigo": the tag, not a fourth ring, says which lesson the sheet shows |
| Status line (under tag) | h 24 | done: `UI.stars(n, 20)`. Others: `jr_next` / `jr_open` `INK`, `jr_locked` `INK_SOFT`, `PAPER` outline 8 | SemiBold `fs(18)` | |
| Flag "Tiếp theo" | h 40 | `box(RED, INK, 10, 2, 8)`, text `PAPER_LIGHT`, pointer triangle `RED` | SemiBold `fs(20)` | shadow `Color(INK, 0.30)` (3, 3); not pressable, so no side band |
| Sheet picture | 240x150 | `UI.tex_rect`, ink keyline 2, radius 8; locked: modulate (0.4, 0.4, 0.45) + `icon_tex("lock", 56, PAPER_LIGHT)` centred | | |
| Sheet title | 1-2 lines | `RED` + `UI.misprint(GOLD)` | `UI.heading(title, T_H2)` 28 if <= 40 characters, else `T_H3` 24 SemiBold | |
| Sheet caption | 1 line | lesson and year `INK`, era `INDIGO` | `T_BODY` 22: "Bài N · year · era" | not shown when locked (room for the reason) |
| Sheet result line (done) | 1 line | `UI.stars(n, 24)`, `jr_done` `GREEN`, record (`timeline.seal_text`) `INK_SOFT` | `T_CAPTION` 18 | |
| Sheet locked reason | <= 3 lines | `UI.well`: `icon_tex("lock", 28)` + `jr_need` in `INK` | `T_BODY` 22 | `jr_now` is replaced by the button below |
| CTA | 220x84 (260 on the wide canvas) | `UI.primary` (the one red primary) | `UI.button_icon("play", jr_play or jr_replay)`, `T_CTA` 30 | "Chơi lại" when done |
| "Tới bài tiếp theo" | 220x56, under the CTA (alone when locked) | default block | `jr_goto_next` % (next + 1) | only when the selected lesson is not `_next`; scrolls, selects, focuses the CTA |

### 2b. Timeline list (`timeline.gd`) 1280x720: prints hung on a string
```
y28  [‹ Quay lại]  DÒNG THỜI GIAN LỊCH SỬ VIỆT NAM  ◆──────────◦─────────◆
y96  [Sử Ký][Hỏi Ông Sử][Từ vựng]   [Cửa hàng][Cài đặt]        [Cung ▾] Độ khó: [Nước lặng ▾]  (◎ 120)      toolbar 56
y164 ──┬──┬────────┬──────┬────────┬──────┬───────┬──────┬────────┬──────┬──── string INK 2, two pegs per card ─────
     ┌era───┐ ┌─picture──┐ ┏━picture━━┓ ┌era───┐ ┌─picture──┐ ┌dim + lock┐
     │INDIGO│ │[Khó·221s]│ ┃   ▣MỚI   ┃ │      │ │          │ │          │  cards 250x232, era plates 150x232
     │ Thời │ │ year RED │ ┃ year RED ┃ │ Thời │ │ year     │ │ year     │  ┏ ┓ = selected: RED 4
     │ dựng │ │ title    │ ┃ title    ┃ │ Bắc  │ │ title    │ │ title    │
     │ nước │ │ ★★☆      │ ┃          ┃ │thuộc │ │ ★★★      │ │ Chưa mở  │
y410 └──────┘ └──────────┘ ┗━━━━━━━━━━┛ └──────┘ └──────────┘ └──────────┘  + scrollbar
y430 ╔ sheet ═ ┌pic 200x112┐  Khoảng 257–179 TCN (INDIGO 20 SemiBold)                                               ╗
     ║         │           │  AN DƯƠNG VƯƠNG VÀ THÀNH CỔ LOA (H2 RED)      blurb `UI.rich` 18 VI + EN, scrolls     ║
y688 ╚═════════ [▶ Nghe kể rồi vào trận] [Vào trận ngay] [Chỉ xem truyện]═══════════════════════════════════════════╝
```
Phone (1558 wide): identical rows; 5.2 cards visible instead of 4.2; the toolbar stays on one line (it wraps only at 130%).
- Toolbar: learning tools `UI.tone(b, "jade")`, shop and settings default blocks, merit in `UI.lacquer` (as today, restyled centrally).
- String: `INK` 2 line 6 units under the row top; per card two pegs 6x12 `INK_SOFT` at 40 and 210; the row gets a 12-unit top
  margin. Drawn once in the row's `draw`. This is how Đông Hồ prints hang at a Tết market; it is the screen's one ornament.
- Era plate 150x232: `box(INDIGO, INK, 10, 3, 8)`, text `PAPER_LIGHT` SemiBold 22, inner `GOLD` line 2 inset 6, shadow `Color(RED, 0.30)` (3, 3).
- Card = `UI.card` (`PAPER_LIGHT`, `INK` 2, r 12, shadow `Color(INK, 0.30)` (3, 3)); **min size stays (250, 232)**; picture 80 high.
  Year `RED` SemiBold 20; title `INK` 20, two lines. Status row: done `UI.stars(n, 22)`; the first lesson not yet done carries one
  `UI.seal(Loc.t("new"), 56, RED)` on the picture's top-right corner (other open ones: `UI.badge(Loc.t("new"), "red")`); locked =
  card locked recipe (`PAPER`, `INK_SOFT` 2, no shadow), `icon_tex("lock", 40, PAPER_LIGHT)` on the dimmed picture, "Chưa mở" `INK_SOFT` 18.
  Draft tag 16 `INK_SOFT` (was 14). **Selected**: border `RED` 4 (today nothing shows which card the sheet describes).
- Record plate ("Khó · Phụ ✓ · 221 giây"): `UI.lacquer` chip, text `GOLD_LIGHT` `fs(16)`, anchored bottom-wide inside the picture
  (left 3, right -3), `clip_text` + ellipsis so it can never leave the card.
- Sheet: year and title on two lines (title rule as 2a); draft notice `T_MICRO` 16 `INK_SOFT`; primary `UI.button_icon("play",
  btn_story_play)`, skip = default block, watch = `UI.quiet`; locked = `UI.well` with lock icon + `locked_hint` `INK` 22.

### 2c. Year scrubber (`yearline.gd`) 1280x720: paint and de-clutter only
```
y96  (  1288  lacquer 300x64 )  THỜI KỲ: THỜI TRẦN (H2 INDIGO + gold misprint)                         [Phóng to 220x56]
y172 [◀ Mốc   ] ┌ track = card: PAPER_LIGHT, INK 2, r 12 ─────────────────────────────────────────┐ [Mốc sau ▶ ]
     [  trước ] │                              ┌ Thời Trần ┐   one name plate: the current era    │ [           ]
     [◀ Lùi 10] │ ░░░│▒▒▒▒▒▒▒▒▒▒▒▒▒▒│░░│▒▒│░░░│███████│▒▒│░░░│▒▒▒│░░░░│   bands 26               │ [Tiến 10 ▶  ]
     [  năm   ] │  ◆    ◌   ◌    ◌  ◌   ▣ ▣  ▣ ◉ ┃▼┃ ◌ ◌  ◌ ◌ ◌     marks r 12; handle = red window │ [  năm      ]
                │        ├────┤  ▲    ✕  ├──┤     ┃ ┃               lives                         │
                │ 200 TCN      1        500      1000     1500     2000      axis `fs(16)`         │
                └─────────────────────────────────────────────────────────────────────────────────┘
     ( well: ✓ đã xong   ◉ có thể xem   ✘ chưa mở   ◆ truyền thuyết ...  T_CAPTION 18 )
     ╔ sheet ═ Tập gần nhất (H3 RED) ═════════════════════╦═ Cùng thời (H3 RED) ═══════════════════════╗  cards inside = UI.card
```
Phone: same; the track is 278 units wider, and the shorter track (below) gives the information sheet about 100 more units.
- Year pill -> `UI.lacquer`, Phudu 34 `GOLD_LIGHT`, min width 300 (a counter never jitters). Era line `UI.heading(.., T_H2)` `INDIGO`.
- Step buttons `UI.tone(b, "indigo")`; zoom uses `UI.selected` while zoomed (text swap stays).
- Bands: even `WASH_INDIGO`, odd `GOLD_LIGHT` with 2-wide `PAPER_SHADE` stripes every 8 (no 1-unit lines); boundary `INK` 2.
  The band under the handle is solid `INDIGO`. Full view draws **one** name plate (current era, `box(INDIGO)` + `PAPER_LIGHT`
  `fs(18)`) instead of six staggered rows; zoomed view labels every visible band (<= 2 rows). Owner may veto: then keep rows at `fs(16)`.
- Marks r 12, shapes still match the `yl_key` legend: done = `RED` disc + `PAPER_LIGHT` tick (the map's seal colour); open =
  `INDIGO` ring + dot; locked = `INK_SOFT` dashed ring + slash; legend diamond as today. Span lines 6 wide in the same solid
  colour. No `Color.WHITE`, no `Color(INK, a)` text.
- Handle: window `Color(RED, 0.16)` + `RED` 3 keyline, plus a `RED` grip tab 34x22 on top with two `PAPER_LIGHT` chevrons
  ("drag me"). Focus = `GOLD` 4 with ink halo (not indigo). Legend plate -> `UI.well`, 18.
- Info cards -> `UI.card` (locked recipe when locked), captions `INK_SOFT`; only the nearest episode's "yl_see_ep" is `UI.primary`.

## 3. States and motion
| Moment | Journey | Timeline | Reduced motion / low_fx |
|---|---|---|---|
| Enter | strip opens centred on `_next`; the 8 nodes nearest to it `UI.enter(node, "rise", i * 0.03)`; sheet `T_SLOW` rise 16 | first 8 cards rise with 0.03 stagger; "new" seal `UI.stamp` once at 0.30 s | all in place; fades <= 0.12 s only |
| Idle | pulse ring on `next` (existing: 1.4 s cycle, 20 redraws/s), `PULSE_AWAKE_SEC` lowered 10 -> 5.6 (four cycles), then one still ring | nothing moves | still ring from frame 0, `_process` off |
| Hover / press | 00 block recipe: scale 1.03 / 0.97 `T_FAST`; band disappears on press | same on cards; `click` | colour change only |
| Select | tag turns indigo; sheet content swaps with a 0.12 s fade; `click` (locked: `click` pitch 0.7, never `bad`) | border -> `RED` 4, sheet swaps | no fade |
| Success (a lesson was finished since the last visit) | section 6 sequence, <= 0.95 s, skippable by any input | stars already printed; nothing extra | final state at frame 0, `upgrade` at vol 0.6 once |
| Scroll, refresh, language change | no stagger, no stamps (first build only) | same | same |

Yearline has **no motion at all**: every change is one redraw on input (it is on `Platform.IDLE_SCREENS` and the test greps the file).

## 4. Implementation notes
Prerequisite: Layer A and B of 00 (tokens and helpers in `src/ui/ui.gd`) are merged first. These tasks never edit `ui.gd`; if a
helper is still missing, build the same recipe locally with `UI.box` in a private func marked `# TODO(ui-layer-b)`.

**journey.gd**
- `_ready`: build `_pts` (road polyline) and `_dash` (multiline points) once here, not in `_draw_road`. Add `_walked: Control`
  (`clip_contents = true`, full road size, its `draw` paints the whole road in gold + ink dashes); set `_walked.size.x =
  _centre(reached).x`. Add the progress chip to the title row (same parent as the `jr_list` button, before it).
- `_draw_road`: base road from `_pts`, era posts and lozenges. No arrays are created in any draw callback.
- `_add_banners`: tokens, `fs` cap, no negative `line_spacing`. `_add_marker`: flag recipe; keep `_pulse` and its draw logic.
- `_add_node`: remove `Color("b7a98c")`, `fill.lightened/darkened`; state boxes from a static cache keyed by state. Done nodes:
  a child `Control` seal (44) so it can be stamped; picture drawn in `_draw_icon` with
  `draw_colored_polygon(DISC, Color(1, 1, 1), uvs, tex)` (24-point disc, UVs = centre square crop; both arrays precomputed).
  Pictures arrive through the timeline's pattern: jobs sorted by distance from `_next`, `Fx.tex_thumb(art, 160)`, 8 ms a frame,
  then `icon.queue_redraw()`. Locked and next nodes never request a picture.
- `_select`: move the indigo tag style (two cached styleboxes), rebuild the sheet per 2a, keep focus neighbours node <-> CTA.
- New: `static var _known_done := -1`, `_celebrate(i)`, `_goto_next()`; honour optional `args.celebrate` (episode id).
- `src/data/ui/journey.json` adds `jr_replay` (Chơi lại / Play again), `jr_goto_next` (Tới bài %d / Go to lesson %d),
  `jr_stars` (Sao %d/%d / Stars %d/%d). Existing keys keep their text.

**timeline.gd**: `_ready` (toolbar tones, row top margin + string `draw`, era plate recipe, stagger), `_card` (recipes, keep a
ref per id in `_cards: Dictionary`), `_seal_plate` (lacquer chip, bottom-wide anchors), `_select` (swap two card styleboxes from
a cache; two-line heading; quiet / well). `_options`, `_art_rect`, `_fill_art`, `seal_text` logic untouched.

**yearline.gd**: `_ready` (pill, heading, tones, well), `_card_box` / `_ep_card` / `_person_card` (card recipe, `INK_SOFT`, one
primary), `Track._relayout` (labels: current band only unless zoomed; cache the plate StyleBox, the tick list and mark polygons
here), `Track._draw` (tokens; call no `UI.box`, build no `PackedVector2Array`; shapes via `draw_set_transform` + cached arrays),
`_mark`, `_tick`, `set_year` (re-run `_relayout` when the current band changes).

**Must not change (tests that look inside)**
- `tests/screen_perf_tests.gd` `test_journey_rests` and `tests/perf_idle_tests.gd`: members `_pulse`, `_awake_left`, `_settled`,
  `_since_draw`, `_process(delta)`, `_input(e)`; processing is on right after opening a fresh save, stops when `_awake_left`
  runs out, wakes on a key; at most 22 pulse redraws in 60 frames.
- `test_timeline_on_screen`: `_art_jobs` exists and empties within 60 frames; no `Button` with text ends below y 720 (vi, en).
- `test_idle_screens_are_static`: `yearline.gd` must not contain `func _process(`, `Timer.new`, `create_timer`, `create_tween`,
  `set_process(true`. Journey is the listed exception; timeline uses only short one-shot tweens through `UI.enter` / `UI.stamp`.
- `tests/goals_logic_tests.gd` `t_timeline_layout`: the card is found as a `PanelContainer` with `custom_minimum_size ==
  Vector2(250, 232)`; the record is a `Label` whose text contains the seconds, and its parent's rect is inside the card; card
  size is equal with and without a record; every `Button` and `ScrollContainer` is inside 1280x720 and 1558x720.
- `tests/phone_menu_tests.gd` (journey and timeline, 1280 and 1558 wide, 100% and 130%, fresh and full save): every button
  >= 56 both ways, on screen or inside a scroller, no two buttons overlapping. If the page needs more than 720 units `_fit_page`
  shrinks it and targets fall under 56: the journey sheet must fit 184 at 130% (tight spot: locked reason + button column).
- `tests/old_save_tests.gd`, `tests/soak_tests.gd`, `tools/smoke_ui_driver.gd`: both screens build from old saves (keep `.get`
  defaults for `stars`, `seals`), routes and `args` (`back`, `free`, classroom redirect) unchanged.
- `tests/run_tests.gd` (`UI_BLOBS` "yl_data"), `tests/can_chi_tests.gd` (`load_yearline`): `src/data/ui/yearline.json` data untouched;
  `fmt_year`, `fmt_range`, `Track` signals and keys (← → Home End) unchanged. Episode, era and year texts are never edited.

**Performance limits**: journey <= 6 controls per node (38 nodes), 0 road redraws while idle and during the ink tween (only a
clip width changes), <= 5 tweens alive and only inside the 0.95 s sequence, thumbnails <= 160 px wide and <= 8 ms of decoding a
frame, no shader, no particles, no `clip_children`. Timeline: no new TextureRects, one seal. Yearline: zero allocations per
`_draw`, redraw only on input. All three: draw callbacks run on redraw only; no `_process` beyond the existing pulse.

## 5. Work split
| # | Task | Files | Acceptance |
|---|---|---|---|
| T1 | Journey road, nodes, plates, tag, sheet, chip | `src/ui/journey.gd`, `src/data/ui/journey.json` | New `tests/journey_map_tests.gd`: save with 2 done -> 2 nodes hold a seal child, `_walked.size.x == _centre(2).x`, exactly one tag is indigo, CTA text is `jr_play`; select node 0 -> `jr_replay` + a "next" button; fresh save -> `_pulse != null`. `phone_menu_tests`, `screen_perf_tests`, `perf_idle_tests` stay green. Web shot 1280 and 844x390: picture medallions, gold road ends at the red node, flag clear of the plates, plate text >= 18 |
| T2 | Journey success sequence (after T1, same file) | `src/ui/journey.gd` | Same test file: open, mark one more lesson done, open again -> `_celebrate` ran for that index; with `reduce_motion` `get_tree().get_processed_tweens()` holds no position / scale tween and the final state matches; after 1.2 s the list is empty. Shot at 0.4 s: road half inked; with reduced motion: finished frame |
| T3 | Timeline cards, string, selection, sheet | `src/ui/timeline.gd` | New `tests/timeline_cards_tests.gd`: after `_select(ep)` only that card has the 4-wide red border; one seal on a fresh save; locked card has no shadow. `goals_logic_tests`, `screen_perf_tests`, `phone_menu_tests`, `old_save_tests` green. Shot vi / en / big: string and pegs, selected card obvious, heading never over 2 lines |
| T4 | Yearline paint, single era plate, draw caches | `src/ui/yearline.gd` | New `tests/yearline_paint_tests.gd`: open at `{"year": 1288}`, full view `_track._labels.size() == 1`, zoomed >= 1; file passes the idle-screen regex; exactly one primary button; source has no `Color.WHITE`, and the body of `Track._draw` has no `UI.box(` or `PackedVector2Array(`. Shots through `tools/.cache/yl_driver.gd`: track shorter, current band solid indigo, grip tab on the handle |

T1 -> T2 are sequential (one file). T3 and T4 are independent of each other and of T1. All checks run headless; no window.

## 6. The one "wow", and what is left out
**Đóng triện, mực loang đường (stamp, then the road inks itself).** When the map opens and a lesson was finished since the last
visit (`_known_done` grew, or `args.celebrate`): the strip opens centred between the two nodes; 0.00 s the red tick seal lands
on the finished node (`UI.stamp`: scale 1.6 -> 1, rotation -12 -> -4 in 0.22 s, `Sfx.play("stake", 0.6, 1.2)`) and its picture
is revealed; 0.22 s `_walked.size.x` tweens to the next node in 0.50 s (cubic out), gold ink running along the road; 0.72 s
the next node rises (scale 0.92 -> 1) and turns from flat paper to a red carved block, the flag drops in 12 units,
`Sfx.play("upgrade", 0.6)`. Then the normal pulse. Any input jumps to the end state; input is never blocked. It costs one clipped
control and four tweens, and it turns "37 padlocks" into a collection the child fills, one print at a time.

Left out on purpose: per-era landscapes or parallax behind the road; a geographic map (that is `vnmap`); particles, shaders,
idle animation beyond the existing pulse; pictures on locked nodes; a seal on every card (cap is three per screen); era
quick-jump tabs (18 tabs would not fit at 56 units; the yearline does this job); merging journey and timeline into one screen;
changing where results returns to (belongs to the results spec: it should pass `{"celebrate": id}` to `journey`);
any new save key; any change to episode, era or year text.
