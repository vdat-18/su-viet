# 01 - Bộ đồ nghề chung / The central UI kit (`src/ui/ui.gd` and two new helper files)

Follows `00-huong-thiet-ke.md` exactly (tokens, recipes, motion, sound). Goal: repaint the pieces every screen already
uses so most of the game changes look with **no screen edits**. Numbers below are design units on the 720-high canvas.

## 1. Today, and why it falls flat
1. One face for everything: `_button_boxes()` paints 1029 `UI.button` calls `PAPER_DARK` on a `PAPER` page with a blurred-looking
   `Color(INK, 0.45)` drop; the 328 `UI.primary` calls are the only accent, so nothing is grouped and nothing looks carved.
2. `frame()` fills the sheet with the page colour (`f4e6c8` on an `f4e6c8` tint 0.80), so 181 `UI.panel` sheets do not lift.
3. Everything the theme does not name is engine grey: scrollbars in 155 files, sliders, `ProgressBar`, `CheckBox`, dropdown
   arrow and popup, white `LineEdit`. Back is ASCII `"< "`. Captions fade with `Color(INK, 0.65)` (767 uses, 3.9:1).
4. States are wrong or missing: hover text `RED` on `f0d890` (4.25), disabled is see-through, selected is drawn as disabled,
   focus is a bare gold line (1.9:1 on paper). `vi_shop.png`: the focused back label samples `f2f2f2`, the engine default
   focus / hover-pressed font colour leaking through (only 4 of 7 font colour slots are themed, and only on `Button`).
5. No life: `_animate` ignores reduced motion, hover-scales on touch, `primary()` allocates 3 StyleBoxes per call, and
   screens open with nothing but the global fade.

## 2. Target design
```
1280 x 720 (1 unit = 1 px)                      specimen = what UI.page() + theme give every screen
+----------------------------------------------------------------------------------------------------------+
| A page: bg_menu_paper + PAPER tint 0.86                                                                  |
|  [B ‹ Quay lại ]  C KHÁM PHÁ   D ◆────────────────── ʚ●ɞ ──────────────────◆                             | y28..84
|  ╔═ E sheet ══════════════════════════════════════════════════════════════════════════════════╗▒    ┃Q  |
|  ║ HỌC (H2 28 RED)                                                                            ║▒    ┃   |
|  ║ [F Sử Ký ] [F Ôn tập ]K  [[G Bắt đầu ]]  (I Bỏ qua )   [H ✔ VI ][F EN ]   [J Trò chơi ]    ║▒    ┃   |
|  ║  default    focus ring    primary RED     quiet         selected INDIGO     tone WASH_RED  ║▒    ╏   |
|  ║ Nhạc  N ━━━━━━━◉────────    M [ Lớp 4        ⌄ ]    L [ Tên của em____ ]   O (✔═●) (●═✘)   ║▒    ╏   |
|  ║ P [✔] Hiện phụ đề           R ▓▓▓▓▓▓▓▓|░░░░|░░░░  3/6                                      ║▒    ╏   |
|  ╚════════════════════════════════════════════════════════════════════════════════════════════╝▒        |
|   ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒ red plate (4,4) |
|                              T ┌ ✔ Đã lưu ─ toast 660 wide, top 96 ┐      S ┌ hint bubble ┐              |
+----------------------------------------------------------------------------------------------------------+
844 x 390 phone = canvas 1558 x 720 (1 unit = 0.54 css px), text_scale 115: same recipes, same unit sizes
+------------------------------------------------------------------------------------------------------------------------------+
|  [B ‹ Back ]  C SETTINGS  D ◆────────────────────────── ʚ●ɞ ──────────────────────────◆            (margins 40/28/24) |
|  ╔═ E ═══════════════════════════════════════════════════════════════════════════════════════════════════════════╗▒  ┃Q |
|  ║ [F label 25 SemiBold, pad 16 x 6 ]  block 56 u = 30 css px; keyline 3 u = 1.6 px; band 4 u = 2.2 px             ║▒  ╏  |
|  ║ ring 4 u gold + two 2 u ink lines = 4.3 px; scrollbar 10 u = 5.4 px (indicator only, lists scroll by drag)       ║▒  ╏  |
|  ╚══════════════════════════════════════════════════════════════════════════════════════════════════════════════╝▒     |
+------------------------------------------------------------------------------------------------------------------------------+
block, side view (control rect = y0..y56; band lives in expand_margin_bottom 4)
 normal / hover / tone / primary        pressed / selected            focus (overlay)             disabled
 ┌────────────┐ y0  INK 3, r14         . . . . . . . . y0            ink 2 outside (-2..0)       ┌────────────┐ PAPER
 │ ▔▔▔▔▔▔▔▔▔▔ │ PAPER_LIGHT .7 line    ┌────────────┐ y4            GOLD 4 (0..4)               │   label    │ INK_SOFT 2
 │   label    │                        │   label    │ +4            ink 2 inside (4..6)         └────────────┘ y56
 └────────────┘ y56                    │            │               wraps the band (to y60)       (no band)
 ▒▒▒▒▒▒▒▒▒▒▒▒▒▒ band 2 shade + 2 ink   └────────────┘ y60
```
| | Element | Size | Colours (tokens) | Type | Ornament |
|---|---|---|---|---|---|
| A | page ground | full | `bg_menu_paper`, `PAPER` 0.86 (1.0 in dyslexia / high contrast) | | none (no grain) |
| B | back block | 150 x 56 | default block | `T_BODY` SemiBold `INK` | `icon_tex("back", 28)`, gap 8; no `"< "` |
| C | page H1 | one line | `RED` | `T_H1` 38 Phudu | misprint `GOLD` (2, 3) |
| D | `ornament_rule()` | fills x 24 | unchanged | | unchanged |
| E | sheet | pad 18 x 11 (unchanged) | fill `PAPER_LIGHT` 0.97, `INK` 4 r14, `RED` 0.55 rule 2, `GOLD` lozenges | | `RED` 0.22 plate offset (4, 4) |
| F | block, default | >= 56 high, pad 16 x 9.6 (16 x 6 big text) | face `PAPER_DARK`, key `INK` 3, band `PAPER_SHADE` | SemiBold `INK` | highlight line |
| G | block, primary | 56; hub CTA 84 | face `RED`, band `RED_DEEP` | SemiBold `PAPER_LIGHT` | hover: `GOLD` line 2 inset 5 |
| H | block, selected / pressed | same | face `INDIGO`, sunk 4, no band | `PAPER_LIGHT` | `check` icon 24 (selected only) |
| I | block, quiet | same | face clear, `INK_SOFT` 2, no band; hover `GOLD_LIGHT` | `INK` | |
| J | block, tone | same | face `WASH_RED` / `WASH_INDIGO` / `WASH_JADE` / `GOLD_LIGHT`, band = face darkened 0.18 | `INK` | highlight line |
| K | focus ring | rect +2, +6 below | ink 2 / `GOLD` 4 / ink 2 | label never recoloured | |
| L | `LineEdit` | pad 10 x 6 | `PAPER_LIGHT`, `INK` 2 r8; focus `RED` 3; placeholder `INK_SOFT`; selection `GOLD_LIGHT` | `T_BODY` | |
| M | `OptionButton` + popup | pad 10 x 6 | `PAPER_DARK`, `INK` 2 r8; hover `GOLD_LIGHT`; popup `PAPER_LIGHT` ink 2, row hover `GOLD_LIGHT` | SemiBold | `down` chevron 20 |
| N | `HSlider` | track 8 high, coin 32 | track `Color(INK, 0.25)`, filled `GOLD` ink 2 | | coin: gold disc, ink ring, square hole |
| O | `CheckButton` switch | 68 x 36 (unchanged) | on `GREEN` + `PAPER_LIGHT` tick; off `PAPER_SHADE` + `INK` cross; knob `PAPER_LIGHT`; key `INK` 3 | SemiBold | |
| P | `CheckBox` | icon 28, row 56 | off `PAPER_LIGHT` ink 2 r8; on `INDIGO` + `PAPER_LIGHT` tick | `T_BODY` | |
| Q | scrollbars | 10 wide r5 | track `Color(INK, 0.12)`, grabber `INK_SOFT`, hover / drag `RED` | | |
| R | `ProgressBar` | as built | track `Color(INK, 0.18)` ink 2 r8, fill `JADE` ink 2 | SemiBold `INK` | |
| S | tooltip, hint bubble | as today | `PAPER_LIGHT`, `INK` 2 r12, block shadow `Color(INK, 0.35)` (0, 4) | 20 `INK` | |
| T | toast | 660 / 500 wide | `PAPER_LIGHT` opaque, role border 3 r12, block shadow | 21 `INK` | leading mark or icon by role |

## 3. States and motion
| Moment | What moves | Time / easing | Sound | Reduced motion (`ACCESS.reduce_motion()`) |
|---|---|---|---|---|
| page enter | H1 gold plate slides from offset (10, -6) alpha 0 into register (2, 3); see section 6 | `T_SLOW` 0.32 cubic out | none (the tap already clicked) | plate drawn in register at once |
| idle | nothing; no loops, no `_process` | | | same |
| hover (mouse only) | face `GOLD_LIGHT`, label `RED_DEEP`, scale 1.03 | `T_FAST` 0.10 | none | colour only |
| focus (keys / pad) | ring appears, hint bubble as today | instant | `click` vol 0.3 pitch 1.4, only if `recent_nav()` | same |
| press | face sinks 4 onto the band (pressed box), label follows, scale 0.97 | `T_FAST` | `click` (back: pitch 0.85) + haptic tap | colour and sink only, no scale |
| release | scale to 1.0 (1.03 if still hovered) | `T_FAST` | | none |
| switch / checkbox | icon swap | instant | `click` pitch 1.15 on, 0.9 off | same |
| selected | stays sunk `INDIGO` with check icon; it is not disabled and keeps focus | | | same |
| disabled | flat `PAPER`, `INK_SOFT` key and label, opaque | | none | same |
| toast in / out | fade + drop 12 in 0.18; fade 0.3 after 3.2 s; max 3, oldest freed | cubic out / in | `upgrade` 0.6 for reward (gold) toasts only | fade 0.12 only |
| success (opt-in) | `UI.stamp(seal)`: scale 1.6 -> 1, rotation -12 -> -4 degrees in 0.22 s, back out | `TRANS_BACK` | `stake` vol 0.6 pitch 1.2 | appears in place, sound kept |
| `UI.enter(node)` (opt-in) | `rise`: 16 up + fade; `pop`: scale 0.92 -> 1; `fade` | `T_BASE` 0.18 | | `fade` 0.12 for every kind |

## 4. Implementation notes
**Files.** `src/ui/ui.gd` (edit); NEW `src/ui/ui_skin.gd` (baked SVG textures, `const SKIN := preload(...)`); NEW
`src/ui/ui_parts.gd` (opt-in widgets, `const PARTS := preload(...)`). `ui.gd` keeps the public names; new helpers there are one-line forwarders.

**4.1 Constants added to `ui.gd`** (existing values untouched): `PAPER_LIGHT fbf3dd`, `PAPER_SHADE cdb583`, `INK_SOFT 6a4f38`,
`RED_DEEP 8a2416`, `RED_LIGHT f0907a`, `GOLD_LIGHT f0d890`, `GREEN_DEEP 2f5a2e`, `JADE 5aa888`, `JADE_LIGHT 8fd0ad`,
`WASH_RED f2cdb6`, `WASH_INDIGO cfd6e6`, `WASH_JADE d2e2c4`, `LACQUER := HUD_BG`, `SCRIM := Color(INK, 0.55)`; type `T_DISPLAY 84,
T_H1 38, T_H2 28, T_H3 24, T_BODY_L 24, T_BODY 22, T_CAPTION 18, T_MICRO 16`; space `S1..S7 = 4, 8, 12, 16, 24, 32, 40`; radius `R_S 8,
R_M 12, R_L 14`; time `T_FAST 0.10, T_BASE 0.18, T_SLOW 0.32, T_REWARD 0.50`. Change `PRESS_SCALE` 0.95 -> 0.97.

**4.2 `ui_skin.gd`** (all `static`, textures cached in one `static var _tex := {}` by string key, baked at `BAKE := 2.0` with
`Image.load_svg_from_string(svg, BAKE)`; every function returns `null` on failure so callers fall back):
- `class Nine extends StyleBox`: a copy of `HudSkin.AtlasBox` (own texture, no atlas) with three changes: fields are `@export`
  (so `duplicate()` in `word_guess._slim` keeps them), `_draw` returns when `tex == null`, and `_draw` builds no Array (eight local floats, nine calls).
- `block(face: Color, band: Color, key: Color = UI.INK, kw: int = 3, sunk := false, hi := true, gold_line := false) -> StyleBox`.
  A new `Nine` per call over a cached texture; `ml = mr = mt = 16`, `mb = 20`, `eb = 4`; content margins are set by the caller. SVG 48 x 52:
  raised = `<rect x="1" y="5" width="46" height="46" rx="13" fill="{band}" stroke="{key}" stroke-width="2"/>` then
  `<rect x="1.5" y="1.5" width="45" height="45" rx="12.5" fill="{face}" stroke="{key}" stroke-width="{kw}"/>`, plus when `hi`
  `<path d="M13 5.5H35" stroke="#fbf3dd" stroke-opacity="0.7" stroke-width="2" stroke-linecap="round"/>`, plus when `gold_line`
  `<rect x="6" y="6" width="36" height="36" rx="8" fill="none" stroke="#d9a12b" stroke-width="2"/>`; sunk = only the face rect at `y="5.5"`
  (top 4 rows clear, no band, no highlight). `band.a == 0` means flat: face at `y = 1.5`, no band (disabled, quiet).
- `ring(wrap_band := true) -> StyleBox`: SVG 52 x 56 (52 x 52 when not wrapping): `rect 1,1 50x54 rx15` stroke `INK` 0.9 w2;
  `rect 4,4 44x48 rx12` stroke `GOLD` w4; `rect 7,7 38x42 rx9` stroke `INK` w2; no fill. `Nine`: margins 18, `el = et = er = 2`, `eb = 6` (2 flat).
- `sheet(plain := false) -> StyleBox`: SVG 100 x 100 = today's `FRAME_SVG` with fill `#fbf3dd`, red rule and lozenge strokes raised to 2,
  and first in the file `<rect x="4" y="4" width="96" height="96" rx="16" fill="#b8321f" fill-opacity="0.22"/>`. `Nine`: `ml = mt = 20`,
  `mr = mb = 24`, `er = eb = 4`. `plain` (high contrast / dyslexia): fill opacity 1, no plate, no lozenges.
- `icon(kind: String, size: int, color: Color) -> Texture2D`: 24 x 24 viewBox, stroke 2, round caps and joins, baked at `size * BAKE`
  (use as `Button.icon` with `expand_icon` off: wrap in an `ImageTexture` resized to `size`, or set `icon_max_width`). Paths: `back M15 5L8 12L15 19`,
  `next M9 5L16 12L9 19`, `down M5 9L12 16L19 9`, `check M5 12.5L10 17.5L19 7`, `cross M6 6L18 18M18 6L6 18`, `play M8 5L19 12L8 19Z`,
  `search` circle 10.5,10.5 r6 + `M15 15L20 20`, `lock` rect 5,11 14x10 rx2 + `M8 11V8a4 4 0 0 1 8 0V11`; the other kinds of 00 section 10
  (`gear book scroll map replay home sound_on sound_off star drum lantern people`) in the same grammar. Unknown kind returns `null`.
- `coin(size := 32)`, `check_box(on: bool, size := 28)`, `toggle(on: bool)` (moved from `_toggle_icon`, token colours of row O),
  `band(kind, color, h)` (tiles of 00 section 7a), `seal(size, color)` (rounded square, inner `PAPER_LIGHT` line, four fixed notches).

**4.3 Functions restyled in `ui.gd`** (signatures of existing public functions do not change):
- `_button_boxes(kind := "default", big := false) -> Dictionary`: sets cached in `static var _sets := {}` by `kind|big|high_contrast`.
  `default`: normal `block(PAPER_DARK, PAPER_SHADE)`, hover `block(GOLD_LIGHT, PAPER_SHADE)`, pressed `block(INDIGO, clear, INK, 3, true)`,
  disabled `block(PAPER, clear, INK_SOFT, 2, false, false)`, focus `ring()`. Add `hover_pressed` = pressed. Margins: 16 x 9.6
  (`big`: top / bottom 6); pressed top +4, bottom -4 (keep the sum; if the label does not follow in 4.7.2, use equal margins).
  Other kinds: `primary` (`RED` / `RED_DEEP`, hover adds `gold_line`, pressed `RED_DEEP` sunk), `selected` (normal = hover = sunk `INDIGO`),
  `quiet`, `tone_red | tone_indigo | tone_jade | tone_gold`. When `SKIN.block` returns `null` use `_raised(bg, border, depth, band)`
  whose shadow becomes the opaque band colour (size 1, offset (0, 4)). `_big_btn` becomes `_button_boxes("default", true)`.
- `make_theme()`: for `Button`, `OptionButton`, `CheckButton`, `CheckBox` set all seven font colours: `font_color`, `font_focus_color` `INK`;
  `font_hover_color` `RED_DEEP`; `font_pressed_color`, `font_hover_pressed_color` `PAPER_LIGHT` (`INK` on the two check types, whose face
  does not turn indigo); `font_disabled_color` `INK_SOFT`. `PanelContainer.panel = frame()`. Rows L to S of the table: `LineEdit`
  (`normal`, `focus` with `draw_center = false`, `font_placeholder_color`, `caret_color INK`, `selection_color`), `TextEdit` the same;
  `OptionButton` (boxes, `arrow` icon) and `PopupMenu` (`panel`, `hover`, colours, `v_separation 26` so a row is 56 high); `HSlider`
  (`slider`, `grabber_area`, `grabber_area_highlight`, three grabber icons); `VScrollBar` / `HScrollBar` (`scroll`, `grabber`,
  `grabber_highlight`, `grabber_pressed`); `ProgressBar` (`background`, `fill`); `CheckBox` icons; `TooltipPanel`; focus of `CheckBox`,
  `CheckButton`, `HSlider`, `OptionButton` = `SKIN.ring(false)`. The Theme object is rebuilt per call; everything inside it comes from caches.
- `primary(b)`: overrides from `_button_boxes("primary", false)` (shared, zero allocation), six label colours `PAPER_LIGHT`.
- `_animate(b)`: no scale when `ACCESS.reduce_motion()`; no hover scale when `DisplayServer.is_touchscreen_available()`; keep one tween
  per button (kill the one stored in meta `tw` before starting the next).
- `button()`: the click reads `b.get_meta("sfx_pitch", 1.0)`. `_hint_focus()`: before the early return, `Sfx.play("click", 0.3, 1.4)` when
  `recent_nav()`. `_on_node_added()`: `CheckButton` / `CheckBox` get one `toggled` connection for the switch sound (meta `sfx_on`).
- `frame() -> StyleBox`: `SKIN.sheet(plain)` with content margins 18 / 18 / 11 / 11; old `StyleBoxTexture` path kept as the fallback.
- `page()`: tint 0.86; back = `button_icon("back", Loc.t("btn_back"), ..., Vector2(150, 56))` with meta `back = true`, meta
  `sfx_pitch = 0.85`, node name `Back`; title through `misprint()` then the register tween of section 6. Everything else as today.
- `label()`: a colour with `INK`'s rgb and alpha < 1 becomes opaque `INK_SOFT` (`INK` when alpha >= 0.8 or high contrast). This
  alone fixes most of the 767 faded captions. `kind_badge()`: `#a8761a` -> `#705314`. `stars()`: empty star `PAPER_SHADE`.
- `hud_plate()`: recipe already matches 00; no change. `ornament_rule()`, `fs()`, `fit_canvas()`, `_fit_page()`, hint code: no change.

**4.4 New public helpers on `UI`** (bodies in `ui_parts.gd`; all honour high contrast, dyslexia, reduced motion, `low_fx` inside):
`card(child: Control = null, tone := "") -> PanelContainer`, `well(child) -> PanelContainer`, `lacquer(child) -> PanelContainer`,
`badge(text: String, role := "indigo") -> PanelContainer`, `seal(text: String, size := 64, color := RED) -> Control` (outer layout box,
inner rotated node so containers cannot reset the tilt), `band(kind := "fret", color := RED, h := 16) -> TextureRect`,
`misprint(l: Label, color := GOLD) -> Label`, `heading(text: String, token := T_H2, color := RED) -> Label`, `bar(role := "", h := 20) -> ProgressBar`,
`pips(done: int, total: int, size := 18) -> Control`, `selected(b: Button, on := true) -> Button`, `tone(b: Button, tone: String) -> Button`,
`quiet(b: Button) -> Button`, `button_icon(kind: String, text: String, cb: Callable, min_size := Vector2(0, 56)) -> Button` (white-baked icon
tinted by per-button `icon_*_color` overrides that mirror the label colours), `icon_tex(kind: String, size := 28, color := INK) -> Texture2D`,
`enter(node: Control, kind := "rise", delay := 0.0) -> void`, `stamp(node: Control) -> void`, `is_back(c: Object) -> bool` (meta `back`, or legacy text starting `"<"`).

**4.5 Must not change (tests found by grep of `tests/`)**
- Values of `PAPER, PAPER_DARK, INK, RED, INDIGO, GOLD, GOLD_TEXT, GREEN`: `gold_text_tests.gd`, `palette_tests.gd:234-258`.
- `make_theme()` runs headless, twice, without a window and installs the `node_added` hook: `focus_a11y_tests.gd:153` and 17 other
  suites that call it (`boon_logic`, `can_chi`, `daily_life`, `ethnic_groups`, `goals_logic`, `hero_match`, `home_province`, `instruments`,
  `kidstory`, `mastery`, `names_capitals`, `phone_menu`, `result_voice`, `risk_choice`, `run`, `street_names`, `wall_defense`).
- Touch size: about 20 suites assert `custom_minimum_size.y >= 56` on buttons; `focus_a11y_tests.gd:160` asserts a `CheckBox` combined
  minimum >= 56; `risk_choice_tests.gd:77` asserts `focus_mode == FOCUS_ALL`. Content margins, minimum sizes and font sizes stay.
- Back button found by text: `century_clock_tests.gd:409`, `hai_nua_ban_do_tests.gd:470`, `in_tranh_dong_ho_tests.gd:320`,
  `nong_lich_tests.gd:598`, `script_story_tests.gd:368`, `source_types_lab_tests.gd:422` (`begins_with("< ")`), `mini_museum_tests.gd:211`
  (`"<"`); and in code `keynav.gd:25`, `keynav.gd:116`, `gallery.gd:204`. All ten move to `UI.is_back()` in the same task as the chevron (T4).
- Quiz answer result boxes stay `StyleBoxFlat` set by `quiz_panel.gd:454-457` (`palette_tests.gd:248` casts them). HUD plates stay baked in
  `hud_skin.gd` (`battle_frame_cost_tests.gd:184`). `main.gd` keeps the members `ui` and `toast_box` and the `toast(msg, color)` signature
  (`access_panel_tests.gd:129-146`, stubs in `combat_logic`, `learning_moment`, `run_boss` tests).
- `screen_perf_tests.gd:176` greps idle screens for `create_tween`: kit tweens live only in the three kit files; screens call `UI.enter()`.
- Layout at 115 / 130 percent: `phone_menu_tests`, `quiz_phone_tests`, `boon_logic_tests`, `risk_choice_tests`. Known deliberate layout
  deltas, to verify there: scrollbar 8 -> 10 wide, slider grabber 16 -> 32, `CheckBox` icon 16 -> 28, popup row height.

**4.6 Performance limits.** No `_process`, shader, particle or timer in the kit. Bake lazily per key; the first `make_theme()` bakes at most
16 pieces, each <= 104 x 112 px; all kit textures together <= 1.5 MB. No allocation in `Nine._draw`; StyleBox sets and icon textures
are shared, never built per button. One tween per event, none at idle (so `Platform.pace` still sleeps). Explore (30 blocks) must not
draw more canvas commands than today: measure with `tools/perf_check.sh` before and after.

**4.7 Screens that bypass the helpers (little or no gain until their own pass)**
- Battle HUD and touch pad: `src/game/hud_skin.gd`, `touch_controls.gd`, HUD parts of `run.gd` (own atlas). Pause and briefing buttons do gain.
- No `UI.page()` (buttons and sheets gain; no tint, chevron or title plate): `menu`, `story`, `first_run`, `kidstory`, `quiz_panel`,
  `tip_card`, `upgrade_panel`, `home_strip`, `season_card`, `mute_button`.
- Buttons with their own state boxes keep the old flat look: `teacher`, `letters`, `journey`, `worksheet`, `flashcards`, `festival`, `exam`,
  `classquiz`, `bingo`, `transfer`, `quiz_maker`, `duel`, `village`, `heritage`, `drum`, `codex`, `story`, `game/briefing`, quiz answer results.
- Panels overridden with a literal `UI.box(...)` skip the new sheet (60 overrides in 38 files), most visibly `album`, `codex`, `timeline`,
  `journey`, `notebook`, `listen`, `yearline`, `dynasties`, `daily_life`, `street_names`, `instruments`, `tutor_screen`, `classroom`, `gallery`.
- Play fields drawn in `_draw` with literal colours (chrome gains, the field does not): `crossbow`, `wall_defense`, `village`, `tunnels`,
  `tactics_grid`, `block_build`, `banh_chung`, `era_runner`, `citadel_walk`, `supply_run`, `stickers`, `colouring`, `jigsaw`.
- Raw `Button.new()` (27 files, e.g. `timeline`, `codex`, `glossary`, `jigsaw`, `supply_run`): painted by the theme but no press motion or click.
- Still wrong after this kit: nested sheets (`shop`, `results`), `disabled` used as selected (`settings.gd:35`, `menu.gd:98`), 29 files with
  their own ASCII arrows, faded ink in BBCode and `draw_string`, and the search emoji on `menu`. (Counts are from grep and approximate.)

## 5. Work split
T0 runs first (minutes); T1 to T4 then run in parallel and touch disjoint files.
| Task | Files | Does | Acceptance: headless | Acceptance: web shot (`tools/smoke.sh`, both sizes) |
|---|---|---|---|---|
| T0 scaffold | `src/ui/ui.gd`, NEW `src/ui/ui_skin.gd`, NEW `src/ui/ui_parts.gd` | 4.1 constants; both new files as stubs with the full API of 4.2 / 4.4 returning `null` or a plain node; forwarders in `ui.gd` | whole suite still passes (`tools/run_tests.sh`, each prints `0 fail`) | no visible change |
| T1 skin | `src/ui/ui_skin.gd`, NEW `tests/ui_skin_tests.gd` | 4.2 in full | every piece bakes non-null headless; second call returns the cached texture (same instance); `Nine.duplicate()` keeps `tex`; unknown icon kind is `null`; total bytes under the cap | n/a (seen through T2) |
| T2 theme and blocks | `src/ui/ui.gd`, NEW `tests/ui_kit_tests.gd` | 4.3 except the back chevron | for the 4 button types all 7 font colours are set and each label / face pair is >= 4.5 with `Palette.contrast_ratio`; `UI.button` minimum size and content margin sums equal the old values at 100 / 115 / 130; two `UI.primary` buttons share one stylebox instance; under reduced motion a simulated press leaves `offset_transform_scale` at 1 | `vi_explore`: blocks show a tan band and top highlight, focus ring has ink on both sides. `vi_settings`: sheets are lighter than the page with a red plate low-right, ink scrollbar, coin slider. `vi_shop`: disabled Buy is opaque, focused back label is ink. `en_settings` 844x390: nothing clipped, keylines still visible |
| T3 parts | `src/ui/ui_parts.gd`, NEW `tests/ui_parts_tests.gd` | 4.4 in full | each helper returns its type with `mouse_filter` ignore where not pressable; `seal` min size >= 56; `selected(b)` leaves `disabled == false`; `enter` / `stamp` create no tween under reduced motion; `band` / `misprint` are no-ops in high contrast | a scratch scene `tests/_kit_sheet.gd` (skipped by the runner) shot once at both sizes: specimen of section 2 |
| T4 satellites | `src/main.gd`, `src/ui/hint_layer.gd`, `src/core/access.gd`, `src/core/sfx.gd`, `src/ui/keynav.gd`, `src/ui/gallery.gd`, the 7 tests of 4.5, NEW `tests/ui_contrast_tests.gd` | toast and hint bubble recipes (rows S, T); `plain_panel` uses tokens; `MIN_GAP["click"] = 0.05`, `coin` plays `upgrade`; back chevron in `page()` is switched on here together with `UI.is_back()` in `keynav`, `gallery` and the 7 tests | contrast table of 00 section 2 all >= 4.5 and forbidden pairs absent from the theme; first focus on a page is still not the back button; `access_panel_tests` toast theme case passes | any page: chevron instead of `<`; toast in `vi_results_win` is opaque with a leading mark |

## 6. The one "wow", and what is left out
**Vỗ bản / pulling the print.** Every page title is printed in two inks. When a screen opens, the red title is already there and the gold
plate lands a moment later: it starts at offset (10, -6), transparent, and drops into register at (2, 3) in 0.32 s, exactly like the second
block of a Đông Hồ print coming down. It is one `tween_method` on the title label's shadow offset and colour, created in `page()` only
when the label is in the tree; no extra node, no shader, 159 screens get it for free. Skipped under reduced motion, `low_fx`, high
contrast and dyslexia mode (plate drawn in register, or not at all). Pressing a block answers it in miniature: the face drops onto its band.

Left out on purpose: runtime paper grain, shaders and particles; any idle or attention loop; a shared menu atlas (text between blocks
breaks batching anyway); a `UI.modal` helper, locked-item sound and the results confetti (screen specs); migrating screens to `card`, `tone`,
`selected` and icons (Layer C); the battle HUD; new fonts or tracking changes; any wording or history text.
