# 12 - Bản lĩnh và Sử Ký / Collection screens: "Tủ thư tịch" (the scroll cabinet)

Scope: `src/ui/album.gd` (Album Sử Ký), `codex.gd` (Sử Ký), `mastery.gd` (Thành tích & Tướng địch), `vo_duong.gd` (Võ đường).
Follows `00-huong-thiet-ke.md` exactly and needs its Layer A and Layer B helpers (`card`, `well`, `lacquer`, `seal`, `pips`, `bar`,
`misprint`, `tone`, `button_icon`, `icon_tex`, `enter`, `stamp`). Units are canvas units; the canvas is always 720 high.

## 1. Today, and why it falls flat
1. **Album**: the "stamps" are text boxes, and on a new save 298 of 300 tiles are dashed "?" boxes, so the page reads as an
   unfinished to-do list. Text at 13 / 15 / 17 is under the floor; legend colour is the off-token `a8761a`; ASCII `<` `>`.
2. **Sử Ký**: a wall of disabled "???" buttons; chips print green and gold on `PAPER_DARK` (4.18, fails) and all three trust
   labels share one `●` (colour alone); two identical ornate sheets; nothing looks like a scroll; 40 / 44 / 46 heights lean on the hook.
3. **Mastery**: one ornate sheet per commander (up to 29 frames, the limit is 3); a 600-wide text beside a lone button;
   weapons are three text columns with ★ / ☆ in faded ink (`Color(INK, 0.65)`, 3.9:1). No smoke screenshot exists.
4. **Võ đường**: the demo is a beige box of circles that loops forever (`_process` + redraw + allocations every frame, so a
   weak phone never idles); the text floats on the page art; control lines in indigo look like links; literal colours.
5. **All four**: completion is a fraction of a huge total (2/300) where emptiness dominates, nothing happens when a card
   was earned since the last visit, and the four screens share no visual vocabulary.

## 2. Target design
Idea: one cabinet. **Shelves** hold things you found (stamps on a plank), **drawers** are episodes, an open card is a
**scroll** between two rollers, a thing not found yet is an **uncut block** (quiet, never a "?" wall). Counts are shown
small and per shelf (2 of 10), never as a percent, a red number or a bar over 300.

### 2.1 Shared kit (new `src/ui/collect_kit.gd`, preloaded as `Kit`; all static, cached, no node kept in a cache)
| Helper | Recipe |
|---|---|
| `kind_fill / kind_ink / kind_wash(kind)` | true: `GREEN` / `GREEN` / `WASH_JADE`; legend: `GOLD` / `GOLD_TEXT` / `GOLD_LIGHT`; fiction: `INDIGO` / `INDIGO` / `WASH_INDIGO`. `kind_ink` is text on `PAPER` / `PAPER_LIGHT` only; on washes and blocks the label is `INK` |
| `kind_tex(kind, size := 18, on := true)` | baked SVG, one shape per label: circle (true), diamond (legend), triangle (fiction); fill `kind_fill`, `INK` stroke 2, round joins. Off: fill `PAPER_SHADE`, stroke `INK_SOFT`. Works as `Button.icon` |
| `kind_slip(kind, on := true)` | HBox: `kind_tex` 18 + gap 8 + `Loc.t("kind_" + kind)`, `T_CAPTION` SemiBold in `kind_ink` (`INK_SOFT` when off), wraps. Mouse ignore. Replaces `UI.kind_badge` on these screens (shape + word, never colour alone) |
| `stamp_box(kind)` | `StyleBoxTexture` from a 48x48 SVG, margins 12, both axes `TILE_FIT`: a 2..46 square whose sides are bitten every 12 units by an inward half circle r 3 (bites centred at 6, 18, 30, 42 so tiles join), fill `kind_wash`, `INK` stroke 2. Content margins 10. Fallback `UI.box(kind_wash, INK, 4, 2, 10)`. Its partner `blank_box()` (uncut block) is `UI.box(PAPER, INK_SOFT, 8, 2, 10)`: no shadow, no bites |
| `shelf_head(text, have, total, art := "")` | One per episode ("year - title"). HBox h 54: optional thumb 72x54 from `Fx.tex_thumb(ep.art.card, 144)` (`PAPER_SHADE` box, `INK` 2, radius 8, clipped) + title `T_H3` 24 SemiBold `INK` (wraps, expands) + `UI.pips(have, total)` when total <= 14, else "have/total" `T_CAPTION` `INK_SOFT` |
| `plank(flow)` | connects `flow.draw`: under every row of children (distinct bottoms) a board `Rect2(0, bottom + 3, w, 6)`, fill `PAPER_SHADE`, `INK` outline 2. Set the flow's `v_separation` to 16. Skipped in `low_fx`, high contrast, dyslexia |
| `locked_row(n)` | `UI.well`, h 44: `icon_tex("lock", 24, INK_SOFT)` + `ck_locked_n % n` `T_CAPTION` `INK_SOFT`. Not focusable, mouse pass |
| `spine(card, kind)` | 10-unit colour spine inside the left edge of a `UI.card`: cached `StyleBoxFlat` (`kind_fill`, radius 10 on the two left corners) drawn at `Rect2(2, 2, 10, h - 4)` in the card's `draw`; content margin left + 10 |
| `roller()` | Control h 16, mouse ignore, draws a rod `Rect2(-4, 3, w + 8, 10)` fill `PAPER_SHADE`, `INK` outline 2, and a `GOLD` disc r 7 with `INK` ring 2 at each end. Zero height in high contrast / dyslexia |
| `weapon_tex(id, size := 40, color := INK)` | baked 24x24 SVG, stroke 2: `cung` arc + string + arrow; `giao` shaft + leaf tip; `cheo` shaft + paddle blade |

New strings (vi / en) in new `src/data/ui/collect_kit.json`: `ck_locked_n` "Còn %d thẻ đang chờ" / "%d more cards waiting";
`ck_new_n` "%d tem mới" / "%d new stamps"; `ck_new` "Mới" / "New"; `ck_more_cmd` "Còn %d vị tướng trên dòng thời gian" /
"%d more commanders on the timeline"; `ck_master` "Tinh thông" / "Master"; `ck_replay` "Xem lại" / "Replay"; `ck_era_pos`
"Thời %d/%d" / "Era %d of %d". Extra text pairs (computed, add to `ui_contrast_tests.gd`): `GOLD_TEXT` on `PAPER_LIGHT` 6.5,
`INDIGO` on `PAPER_LIGHT` 10.0, `INK` / `INK_SOFT` on a well over `PAPER_LIGHT` 11.6 / 6.0.

### 2.2 Album Sử Ký, 1280x720
```
 [‹ Quay lại 150] ALBUM SỬ KÝ ◆────────────────────── ∘●∘ ──────────────────────◆               y28   h56
 [Tem Sử Ký 2/300  330][Huy hiệu 1/17  330]                        (2 tem mới) lacquer chip h40      y96   h56
 [‹ Thời trước 210] █ THỜI DỰNG NƯỚC    2/19 · Thời 2/16 █ [Thời sau › 210]   indigo era plate   y160  h64
 ╔═ sheet L1 = the album page (the only sheet), scrolls ═══════════════════════════════════════════╗ y232..696
 ║ [ảnh 72x54] Thời Hùng Vương (truyền thuyết) - Hồng Bàng - Văn Lang               ●●○○○○○○○○    ║ shelf head 54
 ║ ┌~tem~┐ ┌─────┐ ┌─────┐ ┌─────┐ ┌─────┐ ┌─────┐     6 per row, each 184x192, gap 10             ║
 ║ │title│ │khoá │ │khoá │ │khoá │ │khoá │ │khoá │     stamp = bitten edge + wash; blank = uncut block ║
 ║ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬  plank 6       ║
 ╚══════════════════════════════════════════════════════════════════════════════════════════════╝
```
- Tabs as today (selected = indigo from Layer A). New-stamp chip: `UI.lacquer`, `ck_new_n` in `GOLD_LIGHT` SemiBold 22, only when > 0.
- Era plate (not pressable, so no side band): `UI.box(INDIGO, INK, 12, 3, 16)` + plate shadow `INDIGO` 0.30 (3, 3). Era name
  Phudu 28 `GOLD_LIGHT`, one line, ellipsis; then `T_CAPTION` SemiBold `PAPER_LIGHT` "2/19 · `ck_era_pos`". Prev / next:
  `UI.button_icon("back" / "next", ...)` 210x56, no ASCII arrows. `ui_page_up` / `ui_page_down` also turn the page.
- Stamp (found), 184x192, a Button with `stamp_box(kind)` for normal / hover / pressed: inner picture panel
  `UI.box(PAPER_LIGHT, INK, 4, 2, 6)` h 106 with the title `T_CAPTION` 18 SemiBold `INK`, centred, max 3 lines, ellipsis;
  under it `kind_slip` with the word in `INK` (it sits on a wash). No side band: the bitten edge is its identity.
- Uncut block (not found), same size, still a Button (opens the "where to find it" sheet): `blank_box()`, lock icon 40
  `INK_SOFT`, `album_locked` `T_CAPTION` `INK_SOFT`, `kind_slip(kind, false)`. No dashed line, no 40-unit "?".
- Card sheet (modal, 00 recipe): `SCRIM`, sheet 760 wide x min 560, H2 `RED` title (Phudu only when <= 40 characters, else
  `T_H3`), `kind_slip`, body `T_BODY_L` 24 via `UI.rich(Loc.both(...))`, source in a `UI.well` (`T_CAPTION` `INK_SOFT`),
  one button `album_close` 200x56 right aligned. Locked: lock icon 56, `album_locked_hint` 24, episode line `T_H3` `INDIGO`.
- Badges tab: grid of `UI.card`, 3 columns. Earned: `UI.stars(1, 34, 1)`, name `T_H3` `RED`, description `T_CAPTION` `INK`,
  "✓ `album_earned`" `GREEN`. Not yet: locked card recipe, name `INK`, `UI.pips(have, goal)` when goal <= 10 else
  `UI.bar("reward", 12)`, then "`album_not_yet` have/goal" `T_CAPTION` `INK_SOFT`. No seals here (17 badges, limit 3).

### 2.3 Sử Ký (codex), 1280x720
```
 [‹ Quay lại] SỬ KÝ ◆─────────────────────────────── ∘●∘ ───────────────────────────────◆          y28   h56
 [‹ Tập trước][ Tất cả các tập   2/300 ...................................... ▾ ][Tập sau ›]           y96   h56
 [Tất cả 2/300][● Sử thật 1/223][◆ Truyền thuyết / còn tranh cãi 0/45][▲ Hư cấu của game 1/32]         y160  h56
 ╔═ cabinet: sheet, 430 wide ══════╗   ─●════════════ roller 16 ════════════════════════════●─      y224
 ║ ▒ Thời Hùng Vương… ●○○○○ 1/10 ▒ ║   │ HỒNG BÀNG: TRUYỆN HAY SỬ?      H2 34 RED, gold misprint       │
 ║ [● Hồng Bàng: truyện hay sử? ] ║   │ Hong Bang: story or history?   22 INK_SOFT (bilingual only)   │
 ║ ░ khoá  Còn 9 thẻ đang chờ    ░ ║   │ ● Sử thật                      kind_slip                      │
 ║ ▒ Khoảng 257-179 TCN… 0/9     ▒ ║   │ body T_BODY_L 24, column <= 760, left aligned                 │
 ║ ░ khoá  Còn 9 thẻ đang chờ    ░ ║   │ ░ Nguồn: … (well, 18 INK_SOFT) ░                              │
 ║                                ║   │ ┌ Từ vựng tiếng Anh (card) ┐   [Hỏi Ông Sử về thẻ này 320x56] │
 ║ 2/300 thẻ đã mở… (18 INK_SOFT) ║   │ [‹ Thẻ trước]        ●○  1/2          [Thẻ sau ›]      h56    │
 ╚════════════════════════════════╝   ─●════════════ roller 16 ════════════════════════════●─      y696
```
- Chips: plain toggles, label `INK` (never coloured text on a block), `Button.icon = Kit.kind_tex(kind)`, min 56 high.
  Empty state: a `UI.well` with lock icon 40 and the existing message in `INK` 22 (no faded 24-unit text).
- Cabinet list: per episode a drawer label (not pressable): `UI.box(WASH_INDIGO, INK, 8, 2, 10)`, text `T_CAPTION` SemiBold
  `INK`, count right. Found cards: block buttons 56 high, left aligned, wrap, `icon = kind_tex`, toggled = indigo.
  Every run of cards not found collapses into one `Kit.locked_row(n)`: no "???", no dead focus stops, far fewer nodes.
- Scroll (right): `Kit.roller()`, a `PanelContainer` with `UI.box(PAPER_LIGHT, INK, 8, 2, 18)` (a card-level surface, so the
  screen has one sheet), `Kit.roller()`. Title: Phudu 34 + `UI.misprint` when <= 40 characters, else `T_H3` `RED`.
  Vocabulary: `UI.card` with an `INDIGO` `T_H3` head and rows "en = vi" 22 `INK`. Ask button: `UI.tone(b, "jade")`.
  Footer: prev / next via `UI.button_icon`, position as `UI.pips(i, n)` when n <= 12 plus "i/n" `T_CAPTION` `INK_SOFT`.

### 2.4 Mastery, 1280x720 (commanders tab; weapons tab described below)
```
 [‹ Quay lại] THÀNH TÍCH & TƯỚNG ĐỊCH ◆──────────────────── ∘●∘ ────────────────────◆             y28   h56
 [Tướng địch 3/29  330][Vũ khí  330]                                                                  y96   h56
 ░ (đèn lồng) Thắng trong game không phải là lịch sử. Số phận dưới đây là điều sách sử…  well, 22 INK ░  scrolls
 ┌▌Thục Phán   ● Sử thật ───────────────────┐ ┌▌Tô Định   ● Sử thật ─────────────────────┐  2 columns,
 │▌fate, UI.rich 22 INK (bilingual pair)     │ │▌…                                        │  gap 12, each
 │▌                         [Xem sổ sử ›]    │ │▌                        [Xem sổ sử ›]    │  UI.card + spine
 ░ Còn 26 vị tướng trên dòng thời gian  (well, T_CAPTION INK_SOFT; no names, no silhouettes) ░
```
- Commander card: `UI.card` + `Kit.spine(card, kind)`; name `T_H3` 24 SemiBold `INK` + `kind_slip`; fate 22 with its own
  `kind_slip(fate_kind)` under it; the one button 180x56 bottom right (`button_icon("book", mst_codex)`).
- Weapons tab: three `UI.card` in a row (equal width). Head: `weapon_tex` 56 + name Phudu 28 `RED` + gold misprint. Three
  stat rows in one `UI.well`: label 22 `INK` left, number SemiBold 22 right with a fixed 64 minimum width. Four marks:
  `UI.stars(1 or 0, 22, 1)` + text 22 `INK` (earned) or `INK_SOFT` + "have/needed" `T_CAPTION` (not yet). All four earned:
  `UI.seal(Loc.t("ck_master"), 64)` in the card's top right corner (3 weapons = 3 seals, the limit).

### 2.5 Võ đường, 1280x720
```
 [‹ Quay lại] VÕ ĐƯỜNG ◆──────────────────────────── ∘●∘ ────────────────────────────◆            y28   h56
 [(cung) Cung 180x60][(giáo) Giáo 180x60][(chèo) Chèo 180x60]                                         y96   h60
 [Đòn thường  320x58]  ╔═ sheet (the only one) ═══════════════════════════════════════════════╗   y168..696
 [Đòn kết           ]  ║ ┌ demo card h190: PAPER_LIGHT, INK 3, ground strip PAPER_DARK ───────┐ ║
 [Lướt rồi đánh     ]  ║ │   (hero) ──→            (foe)                    [↻ Xem lại 56h] │ ║
 [Né hoàn hảo       ]  ║ └────────────────────────────────────────────────────────────────────┘ ║
 [Tuyệt chiêu       ]  ║ rule lines 22 INK; the other language under each, 18 INK_SOFT          ║
 [Đòn địch báo trước]  ║ ░ Bàn phím: J    Tay cầm: X    Chạm: nút Đánh   (well, 22 INK)       ░ ║
 [Thẻ bài           ]  ║ ░ (sách) history line, 22 INK ░   ░ (đèn lồng) note, 18 INK_SOFT ░     ║
 [Cắm cọc           ]  ╚════════════════════════════════════════════════════════════════════════╝
```
- Weapon tabs get `icon = Kit.weapon_tex(id, 28)`; topic buttons unchanged in text and size, selected = indigo.
- Demo print: ground `PAPER_LIGHT`, `INK` 3 keyline radius 12 (cached style box), ground strip the lower 20% in `PAPER_DARK`
  with an `INK` 2 line; hero `Pal.pick` ally with legacy `INDIGO`, foe `Pal.pick` enemy with legacy `RED`, accents `GOLD`.
- Text: rules stay plain labels; the three control lines go into one `UI.well`, the line for the input in use first and
  SemiBold; the special-move line keeps `RED`; `vd_stake_history` is a well with the `book` icon; `vd_note` a well with `lantern`.

### 2.6 Phone, 844x390 (= canvas 1558x720, 1 unit = 0.54 css px; text 115%: body 25, reading 28, captions 21)
```
 Album    [‹ back] ALBUM … / [tabs]            (n new) / [‹ era] █ era plate 1038 █ [era ›] / sheet: 7 stamps per row
 Mastery  commanders: 2 columns x 728 (589 at 1280); weapons: 3 cards x 484 (392 at 1280); badges (album): 4 columns
 Sử Ký    ╔ cabinet 480 ╗  ─● roller ─────────────────────────────────────────────●─
          ║ drawers…    ║  │ title, slip, body column 630         │ side column 300: │
          ║ rows 56 high║  │ source well                          │ vocabulary card  │
          ╚═════════════╝  │ [‹ prev]   ●○ 1/2   [next ›]         │ [Hỏi Ông Sử]     │
 Võ đường [topics 360] ╔ sheet: ┌ demo card 460 wide, full height ┐  text scroll (rules, wells), full height ╗
```
Rule: `wide := size.x >= 1500` (in `_ready` and on `resized`): vocabulary and ask button move beside the reading column, the demo beside its text; height is the scarce side on a phone.

## 3. States and motion (durations and easings from 00 section 8)
| State | Behaviour |
|---|---|
| Enter | First build only: the sheet and the first 8 cards / shelves use `UI.enter(node, "rise", i * 0.03)`. List rows and stamps never stagger. Input is live from frame 0 |
| Change tab, era, episode, card | Rebuild, then one opacity fade of the body, 0 -> 1 in `T_BASE` 0.18, no slide. Sử Ký card: text fades in 0.12 while the bottom roller settles, `offset_transform_position.y` -16 -> 0, `T_BASE`, cubic out |
| Idle | Nothing moves. Võ đường demo plays 2 loops (4.8 s) after a topic or weapon change, then rests on its key frame and shows the replay button |
| Hover / press / focus | Blocks follow 00 section 6. Stamps: scale 1.03 / 0.97, same face. Focus: gold ring 4 with ink halo; `TextScroll` draws the same ring |
| Selected / locked | Selected row or tab: indigo face, `PAPER_LIGHT` label, never `disabled = true`. Tap on an uncut block: hint sheet, `click` at pitch 0.7, never `bad` |
| Success | New stamps are pressed onto the page (section 6). Weapon seals and badges appear in place: results already announced them |
| Reduced motion | No rise, scale, rotation or roller move; seals appear in place; fades <= 0.12; demo shows the still frame and no replay button. `low_fx` adds: no thumbs, no planks, no misprint |

## 4. Implementation notes
- **album.gd**: `_ready` (new-stamp chip, read `album_seen`), `_first_era` (prefer the era of the newest id in
`Save.d["codex"]`), `_build_stamps` (era plate, `Kit.shelf_head`, `Kit.plank`, thumbs loaded one per frame and dropped if the
era changed), `_stamp` (`STAMP = Vector2(184, 192)`; delete the dashed `draw` callback, `Color("fbf1da")`,
`Color(UI.PAPER_DARK, 0.45)`), `_open` (00 modal; focus goes to Close and returns to the opener; tap on scrim closes),
`_build_badges`. Move `_mark` / `_draw_mark` / `KIND_COLORS` into the kit. Keep args `back`, `tab`, `era`, and `_unhandled_input`.
- **codex.gd**: `_ready` (right side becomes roller + box + roller), `_build_episode_nav` (icons, tokens in the popup),
`_build_chips`, `_fill`, `_show`, `_show_empty`, `_update_card_nav`; replace `_fs` with `UI.fs`. Trap: `_refresh` decides
"no cards of this kind" from `_card_btns.is_empty()`; rows not found are no longer buttons, so count listed cards in a new
`_listed` int. `UI.keynav` gives first focus to the first button whose text does not start with "< ": once the arrows are
icons, call `grab_focus` on the selected row yourself. Keep `KINDS`, `_order`, `_step_card`, `_reveal`.
- **mastery.gd**: `_show` (grid of cards, `ck_more_cmd` well; drop the 600 minimum, text minimum 320), `_weapons`. Keep
`_pass_drags` after every build; every new control must be mouse ignore or pass.
- **vo_duong.gd**: `_ready` (sheet, wide layout, icons, replay button as a child of the demo, bottom right, 12 from the edges),
`show_topic` (render by role), `lines_for` / `_say` (append a 4th tuple item `role`: rule, other, key, special, history,
note; `Color(UI.INK, 0.65 / 0.7)` becomes `INK_SOFT`), `Demo.setup` (cache colours, boon names and widths, the ship
polygon, the style box), `Demo._process` (stop after 2 loops), `Demo._draw` (no `Loc.t`, no array literal, no
`PackedVector2Array(...)` inside), `TextScroll._draw`. Add `func platform_idle() -> bool: return not _demo.is_processing()`.

**Must not change** (tests that load these screens, from a grep of `tests/` and `tools/`)
- `tests/mastery_tests.gd`: `Button` count is exactly `3 + beaten` on the commanders tab and `3` on weapons (so no new
  buttons on this screen); every button ends inside the width, is >= 56 high and focusable; every `PanelContainer` ends
  inside 1280 and 1558; nothing but buttons and scroll bars inside a `ScrollContainer` has `MOUSE_FILTER_STOP`; args `tab`.
- `tests/vo_duong_tests.gd`: builds the screen with no theme, no args and zero size; `WEAPON_IDS`, `TOPICS`, `CL`,
  `set_weapon`, `show_topic`, `lines_for(tp, w)[i][0]` stays the text, with no "vd_", "%s" or "%d" left; `DASH_T` mirror.
- `tests/phone_menu_tests.gd`: `mastery` (both tabs), `vo_duong` (two arg sets), `codex` (all and one episode) at 1280 and
  1558 wide, text 100 / 130%, fresh and full saves: every visible button >= 56 both ways, on screen or inside a scroll
  list, not cut sideways, no overlaps (the replay button must not touch a neighbour).
- `tests/search_tests.gd` (`codex` args `episode`, `card`), `tests/soak_tests.gd` (`codex`, `mastery` visited 10 rounds:
  node, orphan and object counts must not grow, so tweens are created on nodes and caches hold only textures and style
  boxes). `tools/smoke_ui_driver.gd` shoots `codex` and `album` and needs a `ScrollContainer` for the `__scrolled` shot.
- Callers (`results.gd`, `timeline.gd`, `mastery.gd` open `codex` with `back` / `episode`; `notebook.gd` opens `album`). History
  text (card titles, bodies, sources, fates, `mst_note`) is shown word for word, cut only by the ellipsis on a stamp.

**Performance limits**: no `_process` in album, codex, mastery; Võ đường processes only while the demo plays. All tweens end
within 1.2 s of a build. Album era view: at most 84 stamps x 5 nodes, 3 stamp textures, 6 thumbs of 144 px. Codex full save: 38 drawer
labels + 300 rows, one shared `ButtonGroup`, shared icons, no per-row tween or draw callback. Draw callbacks run on resize only.

## 5. Work split (2 to 5 touch disjoint files and run in parallel once task 1 and 00's Layers A and B are merged)
| # | Task | Files | Acceptance |
|---|---|---|---|
| 1 | Kit, strings, smoke list | new `src/ui/collect_kit.gd`, new `src/data/ui/collect_kit.json`, new `tests/collect_kit_tests.gd`, `tools/smoke_ui_driver.gd` (add `mastery` x2 tabs, `vo_duong`, `album` badges) | Headless: every helper returns mouse ignore / pass nodes; second call returns the same texture; the three `kind_tex` images differ; roller and plank vanish in high contrast; every `ck_` key has vi and en. Shot: none yet |
| 2 | Album | `src/ui/album.gd`, new `tests/album_tests.gd` | Headless: save with 3 cards and `album_seen = 1` gives 2 seals, then `album_seen == 3` and a second build gives none; no "?" label; all buttons >= 56 at 1280 and 1558, 100 / 130%; modal focus returns to the stamp. Shot `vi_album`, `lowfx_album`: bitten stamps on planks, 6 per row, indigo era plate, no dashed boxes |
| 3 | Sử Ký | `src/ui/codex.gd`, new `tests/codex_screen_tests.gd` | Headless: fresh save has no disabled button and no "???"; a kind with zero cards shows the "no such kind" message (the `_listed` trap); `card` arg selects and focuses its row; `phone_menu_tests` and `search_tests` pass. Shot `vi_codex`, `big_codex`: rollers, one sheet, three different chip shapes, ink chip labels |
| 4 | Mastery | `src/ui/mastery.gd` | Headless: `mastery_tests` and `phone_menu_tests` pass unchanged; add one assert that no `PanelContainer` is left without a `panel` style override (no sheet per commander). Shot `vi_mastery`, `vi_mastery_weapons`: two card columns with spines, wells, a seal on a full weapon |
| 5 | Võ đường | `src/ui/vo_duong.gd`, new `tests/vo_duong_idle_tests.gd` | Headless: `vo_duong_tests` unchanged; 6 s after `show_topic` `platform_idle()` is true and `Platform.scan` finds no processing node; with reduced motion it is true at once and there is no replay button. Shot `vi_vo_duong` at 1280 and 844x390: demo beside the text on the phone |

## 6. The one "wow", and what is left out
**New stamps are pressed onto the page.** `album.gd` keeps one int, `album_seen` (how many ids of `Save.d["codex"]` the album
has shown; clamp to the array size). On open, the ids after that index are new: the album opens on the era of the newest
one, the lacquer chip says "2 tem mới", and 0.25 s after the fade each new stamp in view (at most 3, 0.12 s apart) gets a
red `UI.seal("Mới" / "New", 56)` on its top right corner with `UI.stamp` (scale 1.6 -> 1, -12 -> -4 degrees, 0.22 s), the
stamp dips to 0.97 and back, and `Sfx.play("stake", 0.6, 1.2)` thuds. `album_seen` is written in `_ready`, so it never
replays. Reduced motion: seals in place, one sound. About 40 lines and one save int turn "I won a battle" into "something is waiting in my album".

Left out on purpose:
- Commander portraits or named silhouettes (the `p_*` art is story cast; matching a face to a commander is a history claim).
- Percentages, a bar over 300, streaks, "missing" counts, set rewards, rarity sorting: completion stays quiet.
- Pictures on stamps (no per-card art exists, none may be generated); page-curl shaders, paper grain, particles; a
  virtualised list for a full 300-card Sử Ký (kept as today, measure first).
- Numbers in topic button text (breaks the `UI.hint_key` tip lookup); links from weapon cards to Võ đường (button count is
  asserted); an album-to-Sử Ký jump (the back route cannot carry the era). `tactics_codex.gd`, `stickers.gd`,
  `heritage_passport.gd`, `gallery.gd`, `journal.gd` are collection-like with their own tests; they can adopt the kit later.
