# 04 - Hub / Khám phá: "Sạp tranh" (the print stall)

Scope: `src/ui/explore.gd` (route `explore`) and `src/core/explore_logic.gd` (`EL`). Follows `00-huong-thiet-ke.md` exactly:
its tokens, type scale, recipes and Layer B helpers (`UI.card`, `tone`, `selected`, `quiet`, `badge`, `seal`, `bar`, `pips`, `well`,
`heading`, `icon_tex`, `button_icon`, `enter`, `stamp`). **Blocked by Layer A + B of 00 section 12**; do not copy helpers into this screen.
Units are canvas units (720 high). A 844x390 phone is a **1558x720** canvas with `text_scale` 115.

## 1. Today, and why it falls flat
1. 138 hub entries (135 while `Features.SCHOOL` is off) are one `PAPER_DARK` plate on beige: 12 "big cards" are only taller plates with a caption under them,
   and not one picture is shown although `assets/art` holds painted scenes and portraits.
2. No hierarchy: nothing is featured, the one red primary sits inside the folded "Xem thêm" area, first focus lands on a random plate.
3. The long tail (105 routes) hides behind a toggle and then seven text accordions (`▸ Giải đố (15)`): a list of lists that never
   says what is inside or what the player already tried.
4. Search is an engine-default field with look-alike results; the learn / play / discover split (`hub_learn`, `hub_play`,
   `hub_discover` already exist) is not used as colour or as a filter.
5. Nothing remembers the player except "Gần đây": no progress mark, no reward for exploring.
(The `smoke_ui` shots of 8 Dec predate the current file of 19 Dec: they still show three red headings; the look is the same.)

## 2. Target design
One vertical page, three zones: **today** (featured + recent), **favourites** (the 12 `MAIN` entries as three tone columns),
**shelves** (8 art cards, each opens its tray in place). Search and filter chips are pinned above the scroll. Tone code everywhere:
learn = jade (`WASH_JADE`, icon `book`), play = red (`WASH_RED`, icon `drum`), discover = indigo (`WASH_INDIGO`, icon `map`).

### 2a. 1280x720 (content x 40..1240, body y 96..696)
```
y28  [‹ Quay lại] KHÁM PHÁ ───────────◆───────────────────────────────────────────  UI.page(), untouched
y96  [⌕ Tìm nhanh: gõ tên trò chơi…              ] (Tất cả✔)(▤ Học)(◎ Chơi)(⌖ Khám phá)   A h60 | B chips h56
y172 ┌──────────────────────────────────────────────────┐   Gần đây                        (scroll starts here)
     │[MỚI]┌──────────┐ Gợi ý cho em hôm nay             │   [↻ Ghép tranh               ]  D 392 wide,
     │ seal│ art      │ GHÉP TRANH                        │   [↻ Trống đồng               ]    3 x h56, gap 8
     │     │ 300x200  │ Ghép các mảnh thành tranh lịch sử.│   [↻ Lật thẻ ghép đôi         ]
     │     └──────────┘ (5 phút)(Trò chơi)     [▶ Chơi ]  │
y396 └──────────────────────────────────────────────────┘   C 792x224
y420  ▤ Học ━━━━━━━━━━━━━━   ◎ Chơi ━━━━━━━━━━━━━   ⌖ Khám phá ━━━━━━━━━━    E column heads h36
y464 [▤ Sử Ký             ] [▶ Chơi gì hôm nay?  ] [★ Album Sử Ký        ]   F tiles 389x88, gap 16 x 12
     [  Đọc thẻ lịch sử đã…] [  Trả lời 3 câu, nhậ…] [  Sưu tầm tem và huy…]
y564 [↻ Ôn tập (Thi Hương)●] [◎ Trò chơi nhỏ      ] [⌖ Bản đồ            ●]   ● = tried coin
y664 [ row 3 peeks 32 units: tells the eye to scroll ...                    ]
- - - - - - - - - - - - - - - - - - - below the fold - - - - - - - - - - - - - - - - - - - - - - -
      XEM THEO NHÓM                                  Đã thử 12/138 [████░░░░░░░░]       G head h40 + bar 220x20
     ┌─────────────────────────────────────┐ ┌─────────────────────────────────────┐
     │┌────────┐ Giải đố & Ghép hình      ⌄ │ │┌────────┐ Hành động & Chiến thuật › │  H shelf card 592x124
     ││art     │ Ghép bản đồ, Ô chữ, Tìm… │ ││art     │ Con nước, Hành quân, Nỏ…  │    (the left one is open:
     ││150x100 │ Đã thử 3/15 [███░░░░░░]  │ ││150x100 │ Đã thử 0/15 [░░░░░░░░░]   │     RED 4 keyline)
     └─────────────────────────────────────┘ └─────────────────────────────────────┘
     ╔══════════════════════════════════════════════════════════════════════════════╗   I tray: one L1 sheet,
     ║ [Hai nửa bản đồ ●][Xưởng sử liệu    ][Đồng hồ thế kỷ  ][Xoay dòng thời gian●] ║     full width, 4 cols x h60
     ║ [Ghép tranh     ●][Tìm điểm khác    ][Phân loại       ][Ô chữ               ] ║
     ╚══════════════════════════════════════════════════════════════════════════════╝
      ... 3 more rows of shelf cards (order: Học, Đố vui | Giải đố, Hành động | Sáng tạo, Dân gian | Phiêu lưu, Tra cứu)
                                                  Dành cho người lớn:  (Quyền riêng tư)   J quiet row h56
```

### 2b. 844x390 phone (canvas 1558x720, content x 40..1518, text 115%)
```
y28  [‹ Back] EXPLORE ─────────────────────◆──────────────────────────────────────────────────────────
y96  [⌕ Quick find: type a name…                          ] (All✔)(▤ Learn)(◎ Play)(⌖ Discover)    A h64
y176 ┌───────────────────────────────────────────────────┐  Recent
     │[NEW]┌──────────┐ Picks for you today                │  [↻ Picture jigsaw     ] [↻ Memory match    ]  D 600 wide,
     │     │ art      │ PICTURE JIGSAW                     │  [↻ Bronze drum        ] [↻ 60-second blitz ]    2 cols x 3
     │     │ 330x220  │ Put pieces together into a history │  [↻ Story Time         ] [↻ Map             ]
     │     └──────────┘ (5 min)(Game)            [▶ Play ] │
y424 └───────────────────────────────────────────────────┘  C 862x248
y448  ▤ Learn ━━━━━━━━━━━━━━━━   ◎ Play ━━━━━━━━━━━━━━━━   ⌖ Discover ━━━━━━━━━━━━━━   E h40
y496 [▤ Chronicle               ] [▶ What to play today?    ] [★ History album          ]   F 482x100: row 1 whole,
     [  Read the history cards… ] [  Answer 3 quick quest…  ] [  Collect stamps and ba… ]     row 2 peeks 88
```
Same node tree at both sizes. Only three numbers change when `size.x >= 1500`: recent grid 1 -> 2 columns (392 -> 600 wide),
featured art 300x200 -> 330x220, shelf art 150x100 -> 198x132. Shelves stay 2 columns, tiles 3, tray 4. Heights grow with
`UI.fs()`; nothing has a fixed height except art. At 0.54 css px per unit a tile title is 15 css px and its caption 11.3.

### 2c. Elements
| | Element | Recipe (tokens from 00) | Type | Ornament |
|---|---|---|---|---|
| A | Search, the only `LineEdit` | theme field: `PAPER_LIGHT`, ink 2, `R_S`, focus `RED` 3; h 60; expands. Child icon `search` 28 `INK_SOFT` at left 14, text inset 48; `clear_button_enabled` | `T_BODY` `INK`; placeholder `INK_SOFT` | none |
| B | 4 filter chips | `UI.button_icon`, h 56, min w 96, gap 12. Faces: All = default block, others `UI.tone(jade / red / indigo)`. Current chip `UI.selected` (indigo face, ✔). Never `disabled` | `T_BODY` SemiBold | none |
| C | Featured card | `UI.card()`: `PAPER_LIGHT`, ink 2, `R_M`, pad 14, plate shadow `RED` 0.30 (3, 3). Art left (see 2d). Right column: caption `gp_result`; title; text `gp_d_<route>` max 2 lines; bottom row: `UI.badge(gp_min % minutes, gold)`, `UI.badge(gp_type_<type>, indigo)`, then the screen's **only** `UI.primary(UI.button_icon("play", gp_play))` 220x64 right aligned | caption `T_CAPTION` `INK_SOFT`; title `UI.heading(T_H2)` `RED`; text `T_BODY` `INK`; CTA `T_CTA` 28 | `UI.seal` "Mới / New" 64 `RED` at the art's top-left (-10, -10), only while the route is untried |
| D | Recent | caption `hub_recent`, then up to 3 (6 when wide) `UI.button_icon("replay", label)` default blocks, h 56, gap 8, newest first. No recents: column is not built and C spans the row | caption `T_CAPTION` SemiBold `INK_SOFT`; buttons `T_BODY` | none |
| E | 3 column heads (not pressable) | icon 28 `INK` + word (`hub_learn`, `hub_play`, `hub_discover`) + a 4-unit rule filling the column in `JADE` / `RED` / `INDIGO` | `T_H3` SemiBold `INK` | the rule |
| F | 12 favourite tiles | composite block (2e), `UI.tone` face of its column, h 88, 3 columns (gap 16 x 12), one tone per column. Icon 40 `INK` + title; caption under both, 1 line, ellipsis; full sentence in `set_meta("tip", ...)` | title `T_H3` `INK`; caption `T_CAPTION` `INK_SOFT` | tried coin `UI.pips(1, 1)` 18 at top-right inset 10 |
| G | Shelves head | `UI.heading(hub_shelves, T_H2)` `RED` left; right: `hub_tried % [n, total]` (total = unique routes shown, never a literal) + `UI.bar("gold", 20)` 220 wide | counter `T_CAPTION` SemiBold `INK`, fixed min width | none |
| H | 8 shelf cards = the group heads | composite block (2e), tone face, h 124, 2 columns gap 16. Art left 12 in. Title = the group name; line 2 = names of its first 3 entries joined with ", " + "…", 1 line; line 3 = `hub_tried % [done, n]` (min w 130) + `UI.bar("jade", 20)` (role `gold` when full). Chevron `next` 24 top-right, turned 90 degrees when open. Open: keyline `RED` 4 | title `T_H3` `INK`; line 2 `T_CAPTION` `INK_SOFT`; line 3 `T_CAPTION` SemiBold `INK` | none |
| I | Tray of the open shelf | one `UI.panel()` sheet directly under the row of its card; 4-column grid (12 x 10) of `UI.tone` entry buttons h 60, face = shelf tone | `T_BODY` SemiBold | tried coin at right inset 10 |
| J | Adults row | right aligned: `hub_adults` caption + one `UI.quiet` button per entry (1, or 3 in school builds), h 56 | `T_CAPTION` `INK_SOFT`; `T_BODY` | none |
| K | Search results (replace C..J while typing) | same grid and buttons as I, face = each entry's own tone, max 40; the active chip narrows them. Nothing found: `UI.well` with icon `search` 40 + `hub_no_result` | `T_BODY` `INK` | none |

Ornament kinds on screen: page rule + title misprint (from `UI.page`) + seal = 3. So **no band, no lacquer** here.
Tones by route. Learn: `codex`, `review`, `listen`, `kidstory` + shelf `hub_learn`. Play: `game_picker`, `minigames`, `word_guess`,
`share_card` + shelves `quiz`, `puzzle`, `action`, `creative`, `folk`. Discover: `album`, `vnmap`, `storyline`, `bedtime` + shelves `story`,
`lookup`. Tile icons, in that order: `book`, `replay`, `sound_on`, `scroll` | `play`, `drum`, `search`, `people` | `star`, `map`, `next`, `lantern`.

### 2d. Art: existing files only, used as a framed print
All art is 3:2, with baked rounded corners (`R_S` 8) and an ink 2 frame drawn over it (`UI.box` with `draw_center = false`).
Scenes are 1024x683, portraits 640x640. Card size crops a 62%-wide 3:2 window centred on the focus (portraits: full width,
two thirds of the height, from 15% down). The featured card shows the whole scene (portraits: same crop as the card).

| Shelf | File in `assets/art` | Focus | Shelf | File | Focus |
|---|---|---|---|---|---|
| `hub_learn` | `p_ong_su` (historian, book) | portrait | `creative` | `bg_hub` (workshop) | 0.35, 0.60 |
| `quiz` | `p_minh` (schoolboy) | portrait | `folk` | `p_ba_lai` (basket of bánh chưng) | portrait |
| `puzzle` | `s2_meet` (map by torchlight) | 0.50, 0.50 | `story` | `s1_dai_la` (court) | 0.62, 0.55 |
| `action` | `s4_tide` (river battle) | 0.55, 0.45 | `lookup` | `p_ong_thay` (teacher, scroll) | portrait |

Featured art = the art of the route's shelf; a `MAIN` route uses its tone: jade `p_ong_su`, red `p_be_ti`, indigo `title`.
Do **not** pick other files by pattern: every `*_card.webp` and many `*_bN.webp` / `p_*.webp` are flat placeholders. Art is
decoration, with no caption and no claim. Missing texture or art not baked yet: the frame shows `PAPER_SHADE` with the tone icon at 56.

### 2e. Composite block (tiles F and shelf cards H) - one recipe
A real `UI.button(title, cb, Vector2(0, h))`, so `text`, hints, click sound, focus ring and the 56 rule keep working:
`alignment` left, autowrap on, then `UI.tone(b, tone)`. Extra content is children of the button with `mouse_filter = IGNORE`,
anchored with offsets (no containers inside the button): tile icon through `Button.icon`; shelf art at (12, 12); the sub-lines
anchored bottom-wide. Room is reserved by overriding the button's five style boxes with duplicates that have a larger
`content_margin_bottom` (tile: + caption height + 4; shelf: + two lines + 8) and, for shelves, `content_margin_left` = 12 + art
width + 12. Cache the duplicates in a static Dictionary keyed `"<kind>|<tone>|<UI.fs(22)>|<open>"` (at most about 30 boxes, built once).
Set `custom_minimum_size.y` from `UI.fs()` so large text grows the block instead of clipping.
On `button_down` / `button_up` switch the child labels to `PAPER_LIGHT` / back: the pressed face is `INDIGO`.

## 3. States and motion
| Moment | What happens | Reduced motion / `low_fx` |
|---|---|---|
| Enter (first hub visit of a run) | `UI.enter(node, "rise", i * 0.03)` on 8 items: C, D, then the first six tiles. Later visits: no stagger | no slide; opacity 0.12 |
| Art arrives | one texture is baked per frame after the first frame (featured first, then shelves top-down); each fades in 0.12 s over its `PAPER_SHADE` frame | same (opacity only); `low_fx` / data saver: half-size bake |
| Idle | nothing moves. Once, after 6 s without input, the CTA does the 2-cycle attention pulse from 00 section 8 | no pulse |
| Hover / focus | central recipes (hover `GOLD_LIGHT` + scale 1.03, mouse only; focus gold ring 4 + ink halo). `follow_focus` scrolls focus into view | colour only |
| Press | scale 0.97, face `INDIGO`, child labels `PAPER_LIGHT`; `click` once (inside `UI.button`) | colour only |
| Open a shelf | chevron turns 90 degrees in `T_FAST`; the other tray is freed at once; the new tray `UI.enter("rise")` in `T_BASE`; `scroll_vertical` tweens (`T_BASE`, cubic out) so the card's top sits 12 under the pinned row; focus stays on the card | chevron and scroll jump; opacity 0.12 |
| Close a shelf | tray is freed at once, keyline back to ink 3. No exit animation: layout must not thrash | same |
| Filter chip | chip becomes `UI.selected`; other tones are hidden (2 columns of tiles when filtered); scroll to top; `_browse` fades in 0.12 s | same |
| Typing in search | C..J hide and K is built **in the same call** (no debounce: a test checks it synchronously) | same |
| Launch | `click` from the button, then the screen fade of `main.goto` | same |
| Success: back from a first try | see section 6: seal stamp on the newest Recent button + bars count up | seal appears in place, bars jump |
| Empty and error | no recents: D absent. No catalog match: C absent, tiles move up. Junk in `hub_tried`: treated as empty | same |

Sounds: `click` only, plus `stake` (vol 0.6, pitch 1.2) with the stamp. No `_process`, no particles, no shaders; every tween ends within 0.5 s.

## 4. Implementation notes
**`src/core/explore_logic.gd` (pure, add only):** `TRIED_KEY := "hub_tried"`; `TONES` (shelf id -> `"jade"` / `"red"` / `"indigo"`) and
`MAIN_TONES` (route -> tone, the 12 above); `shelf_ids()` = `["hub_learn"]` + `group_ids()`;
`tone_map(main: Array, more: Array) -> Dictionary` (route -> tone, built once per screen);
`mark_tried(saved: Variant, route: String) -> Array` (no duplicates, drops non-strings); `is_tried(saved, route) -> bool`;
`progress(entries: Array, saved: Variant) -> Vector2i` (done, total over unique routes); `teaser(entries: Array, n := 3) -> Array` (label keys);
`featured(entries: Array, catalog: Array, day: int, tried: Variant) -> Dictionary` = `{label_key, route, minutes, type}` or `{}`: pool =
entries that have a `game_catalog.json` item, in order, untried ones only while any remain; index `posmod(day * 31 + 7, pool.size())`.
**`src/ui/hub_parts.gd` (new, static only):** consts `ART` (table 2d) and `ICONS`; `art_tex(name, w, h, focus) -> Texture2D` (source
`Fx.tex_thumb(name, 512)`, `get_image()`, decompress if needed, `get_region`, `resize`, RGBA8, clear the four corner arcs, static cache
by `"name@WxH"`; null-safe); `art_frame(size) -> Control`; `block(kind, title, tone, cb, h) -> Button` (2e); `tile(...)`,
`shelf_card(...)`, `featured_card(...)`, `chip(...)`, `coin()`.
**`src/ui/explore.gd`:** `_ready()` builds: pinned row (A, B) -> `ScrollContainer` -> `col` -> `_res_box` + `_browse` (C..J).
Replace `_section`, `_play_section` and the `hub_more` toggle with `_today_row()`, `_favourites()`, `_shelves()`, `_adults_row()`.
Shelves are laid out as rows: an `HBoxContainer` of 2 cards, then a slot `VBoxContainer` (separation 0) holding the 2 body boxes.
`_sync_group(id)` keeps its contract (build the tray only while open, free on fold) and now also sets keyline, chevron, bar.
`_go()` additionally writes `Save.set_v(EL.TRIED_KEY, EL.mark_tried(...))` and sets static `_fresh = route` when it was new.
New statics: `_tone := ""`, `_fresh := ""`, `_greeted := false`. New optional args: `open` (shelf id), `find` (prefilled query).
`_open` keeps its meaning "come back to where I was": set true when a shelf opens; on build, if `_open and _group != ""`, scroll
to that shelf after one frame. Day = `load("res://src/core/srs.gd").day_number()`; catalog = `picker_logic.gd` `catalog()`.
End `_ready()` with `cta.grab_focus()` (first tile when there is no CTA) so `keynav` does not pick the first chip.
**New strings in `src/data/ui/hub.json` (vi | en):** `hub_shelves` "Xem theo nhóm" | "Browse by group"; `hub_tried` "Đã thử %d/%d" |
"Tried %d of %d"; `hub_f_all` "Tất cả" | "All"; `hub_seal_new` "Mới" | "New"; `hub_seal_tried` "Đã thử" | "Tried". Everything else
reuses keys (`gp_result`, `gp_d_*`, `gp_min`, `gp_type_*`, `gp_play`, `hub_*`). No label, route or history text is edited; keep
`hub_more` / `hub_less` in the file.

**Must not change (asserted by tests):**
- `tests/explore_tests.gd`: `t_each_route_once` (`EL.GROUPS` has 7 groups, each route once, all in `main.SCENES`); `t_coverage`
  (reads consts `MAIN` = `[label_key, route, desc_key]` and `MORE` = `[title_key, [[label_key, route], ...]]` from `explore.gd`, plus
  `EL.EXCLUDED` and the catalog: order may change, shape and coverage may not); `t_strings` (those keys plus `hub_recent`,
  `hub_search_ph`, `hub_no_result`, `gp_btn`, `hub_play` in vi and en); `t_filter`, `t_recent` (`EL.filter`, `push_recent`,
  `recent_entries`, `RECENT_N`); `t_screens`: member `args`; `_bodies` and `_heads` hold **exactly the 7 group ids** (so the Learn
  shelf lives in separate `_xheads` / `_xbodies`); a folded body has 0 children; `_heads[id].pressed` opens, folds the other,
  saves `hub_open` (`""` when closed); every `Button.custom_minimum_size.y >= 56`; **exactly one** `LineEdit`, whose
  `text_changed` shows `_res_box` (a `VBoxContainer`, with children) and hides `_browse` at once, and restores on `""`.
- `tests/phone_menu_tests.gd:29,67`: sets statics `_group` and `_open` (keep both names); at 1280x720 and 1558x720, text 100 / 130,
  fresh and full saves: every button on screen or inside the scroll, not wider than it, >= 56 both ways, no two overlapping by
  more than 4 units (seal, coin, art and labels are not buttons, so they may overlap).
- `tests/old_save_tests.gd:162` (builds on old and junk saves), `tests/suggest_tests.gd:59` (`explore` with `{"back": "menu"}`),
  `tests/crossbow_tests.gd:588`, `tests/boss_rush_tests.gd:97` (`"explore"` as a back route), `tools/smoke_ui_driver.gd:90`
  (`*.smalltargets.txt` stays clean). Save keys `hub_open`, `hub_recent` and every `EL` signature stay.

**Performance limits:** at most 230 `Control` nodes with one shelf open (25 tray buttons); only the open tray has nodes; no
`_process`; art = 9 small `ImageTexture`s (under 3 MB, static cache with a fixed key set, baked once per run, 1 per frame;
bake 2x units only when the window is over 800 px high and neither `low_fx` nor `DataSaver.should_reduce_art()`); no
`clip_children`, no shader, no `SubViewport`; style boxes and icons come from static caches; search rebuilds at most 40 buttons
per keystroke; `tone_map` and the catalog lookup are built once in `_ready`, never per frame or per keystroke.

## 5. Work split
| # | Task | Files | Acceptance |
|---|---|---|---|
| 1 | Logic + strings | `src/core/explore_logic.gd`, `src/data/ui/hub.json`, new `tests/hub_progress_tests.gd` | Headless: `mark_tried` idempotent and junk-safe; `progress` counts unique routes; `featured` is stable for one day, changes across 7 days, skips tried routes, returns `{}` on an empty pool; every shelf and `MAIN` route has a tone; 5 new keys have vi + en. `explore_tests.gd` still passes untouched |
| 2 | Parts | new `src/ui/hub_parts.gd` | Headless: every `ART` file exists and is over 40 KB (not a placeholder); `art_tex` returns the asked size, transparent corner pixel, same object on the second call, null for a missing name; `tile` / `shelf_card` are `Button`s with `text` set and min height >= 56 at text 100 and 130. Shot: corners of art are round, frame is ink |
| 3 | Screen | `src/ui/explore.gd` | Headless: `explore_tests.gd`, `phone_menu_tests.gd`, `old_save_tests.gd` pass unchanged; one `UI.primary` in the tree; `_go` adds to `hub_tried`. Web shots `vi_explore`, `en_explore`, `big_explore`, `lowfx_explore` at 1280x720 and 844x390: featured + recent + 2 tile rows above the fold, third row peeking; three column colours; no beige-on-beige plate left; `__scrolled`: 8 art cards, bars, adults row |
| 4 | Tests + shots | `tests/explore_tests.gd` (append only), `tests/phone_menu_tests.gd` (screens list), `tools/smoke_ui_driver.gd` | New `t_hub_v2`: 8 shelf cards; Learn shelf opens and folds a group; chip "Chơi" hides jade and indigo tiles; `find` arg shows results; returning with `_fresh` set creates exactly one seal; seals <= 2. Phone sweep gains `{"open": "puzzle"}` and `{"open": "hub_learn"}` (replacing the stale `_group` ids). Driver gains `explore` + `open` and `explore` + `find` shots: open tray sits under its card, red keyline, 4 columns |

Order: 1 and 2 in parallel -> 3 -> 4 (4 can be written against the names above while 3 is in progress). All checks run headless.

## 6. The one "wow", and what is left out
**The stamp book ("sổ triện").** The first time a player comes back from an activity, the newest "Gần đây" button (always above
the fold) gets a red seal "Đã thử / Tried": 0.30 s after the screen is in, `UI.stamp()` (1.6 -> 1, -12 -> -4 degrees, 0.22 s) with
the `stake` thunk; the shelf bar (if visible) and the "Đã thử n/total" bar count up in `T_SLOW`. From the next visit on, that
entry carries the small gold coin everywhere it appears. It costs one seal node and three tweens, uses the game's own
"seals mark what you earned" idea, and turns 138 doors into a collection. "Tried" is the honest word: it means opened from here.

Deliberately left out:
- Art per activity: there is no art for 138 doors and none may be generated. Pictures mark the 8 shelves and the daily pick only.
- Filters by minutes, mood or players: the catalog covers 84 routes and is an unreviewed draft; "Chơi gì hôm nay?" already asks this.
- Carousels, auto-rotating banners, horizontal swipe rows, parallax, idle loops, particles: weak phones and `Platform.pace`.
- Stars or completion per activity, locks, favourites / pinning: no shared signal across the scenes, and new save and strings.
- A two-pane phone layout, a custom header, search debounce, counting "tried" from outside the hub (`main.gd` stays untouched).
