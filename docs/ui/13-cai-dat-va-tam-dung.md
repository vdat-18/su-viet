# 13 - Cài đặt, Dễ nhìn, Điều khiển, Tạm dừng / Settings, accessibility, keymap, pause

Follows `00-huong-thiet-ke.md` (tokens, recipes, motion). Needs Layer A + B of 00 merged first (`UI.card`, `well`, `band`,
`seal`, `selected`, `quiet`, `button_icon`, `icon_tex`, `heading`, `misprint`, `bar`, `enter`, `stamp`, slider and scrollbar theme).
Files in scope: `src/ui/settings.gd`, `src/core/access.gd`, `src/ui/access_panel.gd`, `src/ui/keymap_screen.gd`,
`_open_pause()` in `src/game/run.gd`. Canvas is always 720 high and 1280..1728 wide (`UI.fit_canvas`); battle is fixed 1280x720.

## 1. Today, and why it falls flat (`vi_settings*.png`, `en_settings*.png`, both sizes)
- One scroll of 7-9 ornate sheets, about 3 screens long at 1280x720 and the same on a phone: no overview, no "where am I".
- Every switch is a full-width carved block; "on" is the red pressed face, so a page shows 3-5 fake primary buttons.
- Sliders are the engine grey line with a 14-unit knob, no number, no sound sample; in pause they are 36 high (under 56).
- "Live" preview is not live: the sample sits below the fold, text size rebuilds the page and jumps back to the top,
  accessibility is split between a block in Settings and a second screen that repeats three of its controls.
- Selected = disabled (language, text size, palette), difficulty is a yellow `modulate`; notes are 16 units at alpha 0.65;
  pause is 8 same-weight beige buttons on a black dim, and "How to play" answers with a toast that vanishes in 3 s.

## 2. Target design
One pattern for the three pages: **rail of tabs (left) + one sheet (right) + a proof card that reacts to every change**.
A page shows one group at a time, so a child sees 4-7 large rows and rarely scrolls. Sheets per screen: exactly 1.

### 2a. Settings, 1280x720 (content area x 40..1240, y 96..696)
```
[< Quay lại 150x56]  CÀI ĐẶT  T_H1 RED + GOLD misprint   <>--------------- ornament_rule ---------------<>
+ Rail 264 ---------+ 20 + Sheet L1 916x600 (margins 18x11) ------------------------------------------------+
| [v Ngôn ngữ và chữ]|    | NGÔN NGỮ VÀ CHỮ   UI.heading T_H2 RED                                             |
| [  Âm thanh       ]|    | =fret band RED 0.55, h16, full inner width====================================== |
| [  Cách chơi      ]|    | + Scroll "Scroll" 544 (expand) -------+16+ Proof card L2, 320, top-aligned ----+ |
| [  Dễ đọc, dễ nhìn]|    | | Ngôn ngữ   220 | [v VI] [ EN ]      |  | Xem trước    T_CAPTION INK_SOFT     | |
| [  Sao lưu        ]|    | |-- rule 2, Color(INK,0.25) ----------|  | =fret band=                         | |
| [  Người lớn      ]|    | | Song ngữ Việt - Anh       (on  o)   |  | THẺ MẪU: ...  T_H2 RED + misprint   | |
|  tabs 264x56,gap 12|    | |-------------------------------------|  | Chữ mẫu: Hai Bà Trưng ... T_BODY    | |
|                    |    | | Cỡ chữ  | [100%] [v 115%] [130%]    |  | (o) Đúng  [x] Sai  /!\ Chú ý        | |
| + well 264 -------+|    | |-------------------------------------|  | Nhạc  [#######---] bar gold h12     | |
| | Mọi thay đổi    ||    | | Chế độ dễ đọc ...         (o  off)  |  | Tiếng [####------] bar gold h12     | |
| | được lưu ngay.  ||    | | rows >= 64 high, wrap, no h-scroll  |  |              +- seal 72 -+          | |
| +-----------------+|    | +-------------------------------------+  |              |  ĐÃ LƯU   | RED -4deg | |
+--------------------+    +--------------------------------------------------------------------------------+
```
### 2b. Settings, 844x390 phone (canvas 1558x720 units, `text_scale` 115, 1 unit = 0.54 css px)
```
[< Back]  SETTINGS  <>------------------------------------------------------------------------<>
+ Rail 300 ----+ 20 + Sheet 1158x600 ----------------------------------------------------------+
| 6 tabs 300x56|    | TITLE + band                                                              |
| gap 12 = 396 |    | + Scroll 706: rows 64+, label 25, switch 68x36 + 16 + Proof 400 ---------+ |
| well (cap 21)|    | | about 7 rows visible without scrolling     |    | same card, body 25  | |
+--------------+    +----------------------------------------------------------------------------+
```
Widths interpolate with `t = clampf((size.x - 1280) / 278, 0, 1)`: rail 264 -> 300, proof 320 -> 400; rows take the rest.

| Element | Size | Colour tokens | Type | Ornament / notes |
|---|---|---|---|---|
| Tab (rail) | W x 56, gap 12 | block normal; current = `UI.selected` (`INDIGO` face, `PAPER_LIGHT` label, leading mark) | BVP SemiBold `fs(22)`, left aligned, wraps to 2 lines | `UI.button_icon`: `book`, `sound_on`, `play`, `lantern`, `scroll`, `gear` (28). No tone washes |
| Saved note | rail width, under tabs | `UI.well`, text `INK_SOFT` | T_CAPTION, string `ac_saved` | none |
| Sheet | rest x 600 | L1 `UI.panel` (`PAPER_LIGHT` 0.97, ink 4, red plate) | title `UI.heading(T_H2)` `RED` | one `UI.band("fret")` under the title |
| Switch row | row width x >= 64 | face transparent; hover `GOLD_LIGHT` r8; pressed `Color(INK, 0.07)`; bottom rule 2 `Color(INK, 0.25)`; label `INK` (hover `RED_DEEP`) | BVP SemiBold `fs(22)`, autowrap | still a `CheckButton`; icon 68x36: on = `GREEN` track + `PAPER_LIGHT` tick, knob right; off = `PAPER_SHADE` track + `INK` cross, knob left; ink 3 |
| Slider row | label 220, slider >= 240 x 56, value 64 | track `Color(INK, 0.25)` h8, fill `GOLD` + ink 2, coin grabber 32 | label T_BODY; value SemiBold, fixed width, "70%" | leading icon `sound_on` / `sound_off` at 0 |
| Choice row | label 220 + `HFlowContainer`, buttons >= 96 x 56, gap 12 | block; current = `UI.selected`, never `disabled` | SemiBold `fs(22)` | `ButtonGroup`, `toggle_mode`; wraps to a second line when tight |
| Link row | 360 x 56 | default block | SemiBold | trailing `next` chevron icon; opens another page |
| Note | row width | `INK_SOFT` | T_CAPTION 18 (never 16, never alpha) | indent 16 under its row |
| Proof card | W x content | `UI.card(.., "red")`: `PAPER_LIGHT`, ink 2, r12, `RED` 0.30 plate (3, 3) | see 6 | inner VBox is named `Preview`; seal node `ProofSeal` |

Tabs (`args.tab`, default `text`; the title of the sheet is the same string as the tab):
1. `text` `set_sec_lang`: language (choice `VI` / `EN`, texts unchanged), bilingual, text size (choice 100 / 115 / 130), easy-read.
   The legacy `big_text` switch is removed from the page (the key is still read; choosing a size clears it, as today).
2. `sound` `set_sec_sound`: music, effects (sliders), narration, read questions aloud.
3. `play` `set_sec_play`: difficulty (choice x4 + description T_CAPTION `INK` + merit note), auto attack, touch controls,
   two players (or `cp_touch_note` in a well), "How sure are you?" (`cfw_on`), link Controls (`km_menu`).
4. `see` `acc_title`: high contrast, shape marks + legend row, reduce motion, screen shake, low effects, motion effects,
   links `ac_btn` and `ds_btn`. Toggling reduce motion rebuilds this tab so shake / motion show their mirrored values.
5. `save` `set_sec_backup`: links transfer, profiles, parents, privacy; then a well with version, `draft_notice`, report link.
6. `adult` new `set_tab_adult` ("Người lớn" / "Grown-ups"): AI switch, proxy field + Test, nickname, class code, `privacy_note`.
   Replaces the "Advanced" fold (`set_adv_show` / `set_adv_hide` become unused; leave the strings).

### 2c. Accessibility panel (`access_panel`): same sheet and proof, no rail
Sheet full width; rows scroll on the left, proof pinned right (320 -> 400) so the preview is always beside the control.
Three sub-heads (T_H3 SemiBold `INK`, new strings `ac_grp_see`, `ac_grp_move`, `ac_grp_kid`): **See** text size, contrast,
palette (`PaletteRow` choice, 3 x 200 x 56) + note + `PaletteSwatches` (chips 32 with ink 2, r8, + role word); **Move and
hear** reduce motion, shake, voice; **Little ones** easy mode + note, words under picture buttons. Reset = `UI.quiet`, last.
The proof here also shows the primary button and the picture button with its word (today's `_preview()` content).

### 2d. Keymap: rail of 5 tabs + sheet, rows use the full sheet width (no proof card)
Tabs reuse `km_sec_preset`, `km_sec_keys`, `km_sec_pad`, `km_sec_touch`, `cp_keys_title`. All five groups are built once and
only `visible` is switched (`_refresh()` needs every `_btns` entry).
- Keys grid: 4 columns as today, column heads T_CAPTION SemiBold `INK_SOFT` (not red). Key boxes 170 x 56 default blocks =
  key caps. Locked box: disabled look + `lock` icon 24. Empty box: "-" in `INK_SOFT`. Box being rebound: `UI.selected`.
- Prompts become a **modal** (00 section 5): `SCRIM`, sheet 640 wide, H2 `RED` = action name, body = existing `km_listen_*`
  or `km_conflict` string at T_BODY_L, pad countdown as `UI.pips(left, 8)`, buttons right-aligned: Cancel (`quiet`), Swap
  (`primary`, conflict only). `_listen_box` / `_conf_box` stay the two `PanelContainer` sheets inside one scrim layer.
- Gamepad tab: `_pad_label` lines inside a `UI.well`. Presets: choice row, current preset = `UI.selected`, Reset = `quiet`.
- Touch tab: size and hand as choice rows + a **touch preview** well 320 x 180: one `_draw` (stick ring left, three action
  circles right, `PAPER_SHADE` fill, ink 2) scaled by `Keymap.TOUCH_SCALE`, mirrored when left-handed; redraw on change only.

### 2e. Pause (battle canvas is always 1280x720; a phone shows the same units at 0.54, text 115)
```
SCRIM Color(INK, 0.55) full rect, battle visible behind
        + Sheet L1 720 wide, centred (vb min 684) ---------------------------------+
        |                 TẠM DỪNG   T_H2 RED + GOLD misprint, centred             |
        | =fret band===========================================================    |
        | + left 320 ------------------+ 24 + right 340 --------------------------+ |
        | | [> Tiếp tục chơi ] 320x64  |    | Âm thanh   T_H3 (pause_sound)       | |
        | |   primary RED, T_CTA 28    |    | Nhạc  96 |===o------| 56 high | 70% | |
        | | [ Chơi lại từ đầu ] 56     |    | Tiếng 96 |=====o----| 56 high | 55% | |
        | | [ Xem lại thẻ     ] 56     |    | [ Trợ giúp: bật ] 56 (if helper)    | |
        | | [ Về bản đồ ] quiet 56     |    | + well: Cách điều khiển (caption) -+ | |
        | |   gap 12, icons 28         |    | | 3 control lines, T_CAPTION INK   | | |
        | +----------------------------+    | +----------------------------------+ | |
        +--------------------------------------------------------------------------+
```
Icons: `play`, `replay`, `book`, `map`. The control lines are the three strings the "How to play" toast used
(`tut_move` / `tut_attack` {n}=3 / `tut_dash`, `_t` variants when `hud_touchy`), now always visible: that button is removed.
Leave keeps two presses: first press swaps to `pause_confirm`, adds `Access.mark("warn", 28)` and a `RED` 4 border;
it reverts when focus leaves the button. Helper button uses `UI.selected` while on (texts `helper_on` / `helper_off`).

## 3. States and motion (durations and easing from 00 section 8)
| Moment | Normal | Reduced motion / `low_fx` |
|---|---|---|
| Page enter | sheet `UI.enter("rise")` 0.32 s; rows stagger 0.03 s, first 8, first build only | fade <= 0.12 s, no stagger |
| Tab change | rows column fades in 0.12 s (old rows freed at once); focus stays on the tab | instant |
| Idle | nothing moves; no `_process` on settings and access panel | same |
| Hover / press (rows) | face colour only (rows never scale: they are wide) | same |
| Switch flips | icon swaps, `click` pitch 1.15 on / 0.9 off, then proof refresh | same |
| Slider drag | fill and "70%" follow live; music volume live; one `good` at vol 0.7 on `drag_ended` (effects slider), or 0.25 s after the last keyboard step | same (sound is not motion) |
| Success (a change is saved) | proof re-registers: its red plate offset tweens (8, 8) -> (3, 3) in 0.18 s, then `UI.stamp(ProofSeal)` (1.6 -> 1, -12 -> -4 degrees, 0.22 s). Silent, at most once per 0.6 s | seal already in place; fades 0 -> 1 in 0.12 s |
| Key bound | key cap scale 1.12 -> 1 (`TRANS_BACK`, 0.22 s) + existing toast | toast only |
| Listening for a key | modal up, box shows `UI.selected`; pad pips drop one per second (no per-frame text) | same |
| Pause opens | scrim fade 0.12 s, sheet rise 0.32 s with `set_ignore_time_scale(true)` (hit-stop may be active); Resume has focus on frame 0 | fade only |
| Pause closes | immediate `queue_free` (tests read state in the same frame) | same |
High contrast / easy-read: bands, misprints and seal notches are skipped by the helpers; the seal itself stays.

## 4. Implementation notes
**New file `src/ui/setting_row.gd`** (no `class_name`; `const SR := preload(...)`), all static, style boxes cached in one
static Dictionary (one instance per state, shared by every row):
`switch(text, on, cb, min_h := 64) -> CheckButton`, `slider(text, key, on_change, sample := "") -> HBoxContainer`,
`choice(text, options, current, cb, flow_name := "") -> HFlowContainer` (options `[[id, label, min_w]]`),
`link(text, cb) -> Button`, `title(text) -> Control`, `note(text) -> Label`, `rail(items, current, cb) -> VBoxContainer`
(buttons named `Tab_<id>`), `proof() -> PanelContainer`, `proof_refresh(card)`, `proof_saved(card)`, `widths(size_x) -> Vector2`.
The proof reads the existing `acc_sample` and `ac_pv_title` entries from their JSON (static cache); when bilingual is on
it adds a second label `Loc.pick(entry, Loc.other())` in `INK_SOFT` (`Loc.both()` returns BBCode, so do not put it in a Label).

**Functions to change**
- `settings.gd`: `_ready()` -> `UI.page`, `SR.rail`, sheet, `_show_tab(id)` (frees and rebuilds only the rows column; writes
  `args["tab"] = id` so `Fx.goto("settings", args)` and `Access.apply()` return to the same tab); one builder per tab;
  delete `_section`, `_check`, `_slider`, the advanced fold; `_difficulty_row` -> `SR.choice`. Every change ends in
  `SR.proof_saved(_proof)`. After a rebuild caused by language or text size, pass `args["_saved"] = true` once so the new
  page shows the seal. Grab focus on `Tab_<id>` deferred. Add `platform_idle() -> bool` returning true.
- `access.gd`: split `build_section(parent)` into `build_text_rows(parent)` (size + easy-read) and `build_see_rows(parent)`
  (contrast, marks + legend, reduce motion); `build_section` stays and calls both. `_check` -> `SR.switch`. Size buttons
  -> `SR.choice`. `plain_panel` keeps its signature, uses `UI.PAPER_LIGHT` / `UI.INK`. Mark outline `2b1d14` -> `UI.INK`.
- `access_panel.gd`: `_build()` new layout; keep `_rebuild()` scroll restore, `_retheme()`, `_palette_rows()` node names,
  `kid_mode`, `set_kid_mode`, `reset_defaults`, `_buttons_ok`; `_preview()` returns `SR.proof()` plus its two extra rows.
- `keymap_screen.gd`: `_ready()`, `_section()` (returns a hidden group VBox), `_prompt_box()` (modal sheets), `_build_presets`,
  `_build_keys`, `_build_touch`, `_build_p2`, new `_show_tab`, `_touch_preview`; in `_process` call `_update_prompt()` only
  when `ceili(_pad_left)` changes. Logic functions (`_begin`, `_input`, `_bind_*`, `_result`, `_ask`, `_do_swap`) unchanged.
- `run.gd`: only `_open_pause()` (lines 3576-3654). Keep `m > CenterContainer > pn` (`_open_card_review(pn)` hides `pn`
  and adds a sibling), `m.z_index = MODAL_Z`, `_pause_back`, `_pause_menu`, `resume_btn.grab_focus()`, the quit branches.

**Must not change** (asserted by tests or read by other code)
- `tests/access_panel_tests.gd`: `_buttons_ok()`; every `CheckButton` >= 55 high at 844x390 and 1280x720 x 100 / 115 / 130;
  a node named `Preview`; statics `kid_mode`, `set_kid_mode`, `reset_defaults`; keys `ac_btn`, `ac_desc`, `ac_title`, `ac_reset`.
- `tests/palette_tests.gd`: `PaletteRow` has exactly 3 direct `Button` children and child 2 `pressed` sets `tritanopia`;
  `PaletteSwatches` has `Palette.ROLES.size()` children. It also asserts "exactly one child is `disabled`" as the selected
  mark: this contradicts 00 section 6, so task 3 changes that one assertion to count `button_pressed`.
- `tests/keymap_tests.gd`: a bare `.new()` screen with no args; `_begin`, `_guard`, `_input`, `_do_swap`, `_use_preset`,
  `_reset`, `data`, `_listen_box.visible`, `_conf_box.visible`. `tests/idle_cost2_tests.gd`: `platform_idle` exists.
- `tests/phone_menu_tests.gd` (route `settings`, 100 / 130, bilingual, both sizes): no button off screen outside a scroll,
  every `BaseButton` >= 56 in both directions, no overlap over 4 units, every `Slider` >= 56 high, nothing wider than its
  scroll list. `tools/smoke_ui_driver.gd` / `layout_audit.gd`: `settings` with `{"back": "menu"}`; smalltargets stay empty.
- `tests/pad_reach_tests.gd` `test_pause`: first focus is a `Button` inside `r.modal`; accept resumes; `pause` and
  `ui_cancel` resume; within 12 `ui_down` a button whose `text == Loc.t("review_cards")` (icon via `Button.icon`, text
  untouched); review Back returns focus to it. `tests/battle_focus_tests.gd`: exactly one child of `r.ui` at `MODAL_Z`.
  `tests/soak_tests.gd`: after `_open_pause()` and leaving, nothing remains (bind tweens to `m`, not to the scene tree).
- Save keys and their meaning, all Loc keys and texts, `UI.TIP_LITERALS` button texts `VI` / `EN`, `Access.apply()` flow.

**Performance limits**
- Draw: one nine-patch sheet instead of 7-9; rows are flat boxes sharing cached styles. No shader, no particles, no idle tween.
- Tab change builds <= 14 rows (about 45 nodes); the proof card is built once per visit and only re-reads state.
- Slider: `value_changed` does `Save.set_v` (dirty flag only), volume refresh, one label update; no sound until release.
- Baked once and cached: switch icons, coin grabber, touch preview is one `_draw` per change. No per-frame allocation
  anywhere: settings and access panel have no `_process`; keymap `_process` formats text once per second while listening.

## 5. Work split (task 1 first; 2-5 then run in parallel, files are disjoint)
1. **Row kit**: `src/ui/setting_row.gd` (new), `tests/setting_row_tests.gd` (new).
   Check: headless at 1280x720 and 844x390 x 100 / 130: every helper's buttons and sliders >= 56; `choice` has one
   `button_pressed` and zero `disabled`; `proof()` holds `Preview` and `ProofSeal`; with `reduce_motion` on,
   `proof_saved` starts no position / scale tween. Screenshot: none yet (seen through task 2).
2. **Settings page**: `src/ui/settings.gd`, `src/data/ui/settings2.json` (`set_tab_adult`, `set_saved_seal`),
   `tools/smoke_ui_driver.gd` (shots for each `tab`, plus `access_panel` and `keymap`), `tests/phone_menu_tests.gd`
   (add the six `{"tab": ..}` variants), `tests/settings_tabs_tests.gd` (new).
   Check: each tab id builds with `Scroll`, `Proof`, 6 `Tab_*`; one sheet (`PanelContainer` with the frame style) on the
   page; toggling `bilingual` changes the proof text; `args.tab` survives `Access.apply()`. Web shot `vi_settings_sound`
   at 844x390: rail + rows + proof all visible without scrolling, no red "on" slabs, coin sliders with a percent.
3. **Accessibility**: `src/core/access.gd`, `src/ui/access_panel.gd`, `src/data/ui/access_panel.json` (3 sub-heads),
   `tests/palette_tests.gd` (the one assertion).
   Check: `access_panel_tests` and `palette_tests` pass; new case: `Preview` is not inside `Scroll` (pinned). Web shot
   `access_panel` at 130%: proof beside the rows, palette choice shows indigo "selected", swatches have ink keylines.
4. **Keymap**: `src/ui/keymap_screen.gd`.
   Check: `keymap_tests`, `idle_cost2_tests` pass; new case: while listening, `_listen_box` is inside a full-rect scrim
   and the box of the action has `button_pressed`; all `_btns` exist on every tab. Web shot: modal over a dimmed grid,
   locked Esc box with a lock, touch preview mirrors when "left hand" is chosen.
5. **Pause**: `src/game/run.gd` (`_open_pause` only).
   Check: `pad_reach_tests`, `battle_focus_tests`, `soak_tests` pass; new case: both pause sliders >= 56 high
   and the sheet fits 1280x720 at text 130 in VI and EN. Web shot at 844x390 in a battle: one red Resume, two columns,
   battle readable through the scrim, control lines present, no toast.

## 6. The one "wow", and what is left out
**Bản in thử (the proof print).** One small sheet beside the controls is a real sample of the game: heading, a line of
story text, the right / wrong marks, two volume bars. It re-prints with every change (size, easy-read, bilingual line,
contrast, palette, marks, volume), and each saved change makes its red plate slide into register and a "ĐÃ LƯU / SAVED"
seal stamp down. It turns "settings are saved at once" from a caption into something a 9-year-old sees happen, and it
is the workshop idea of 00 in one object. Cost: one card, one seal, two short tweens, zero idle work.

Left out on purpose: merging the accessibility screen into Settings (other routes open it); a search box; per-row reset;
sliding tab transitions; shoulder-button tab switching; gamepad glyph art; a voice sample on the narration switch;
language names spelled out (tips are keyed on `VI` / `EN`); restyling `data_saver`, `transfer`, `profiles`, `parent`
(their own specs); a pause screenshot in the smoke tool; any idle animation; any change to sample or history text.
