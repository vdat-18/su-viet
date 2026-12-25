# 00 - Hướng thiết kế / Visual direction: "Một tờ tranh, năm màu mực" (one sheet, five inks)

Every screen is a sheet from a Kinh Bắc print workshop. **Paper** (giấy điệp) is the ground, **carved blocks** (ván khắc) are
the things you press, **seals** (triện son) mark what you earned, **lacquer plates** (sơn then, gold rim) carry anything that
floats over a picture. Colour is flat and printed: five inks, hard edges, a visible keyline, a slightly misregistered second
plate. No gradients, no glow, no glass. Units below are design units on the 720-high canvas (`1 unit = 0.54 css px` on a
844x390 phone). Scope: additions to `src/ui/ui.gd` plus central restyling; drawn in code only (StyleBox, baked SVG, `_draw`).

## 1. What the current build gets wrong (from `tools/.cache/smoke_ui`, `vi_*` / `en_*` shots)
- One beige (`PAPER_DARK`) for every button on a beige page: Explore is 30 identical plates, no grouping, no hierarchy.
- The ornate sheet frame is nested inside itself (results: frame in frame; shop: one frame per row). Ornament becomes noise.
- Sheet fill equals page colour (`f4e6c8` on `f4e6c8` tint), so sheets do not lift off the illustrated background.
- Engine-default grey scrollbars, sliders and dropdown arrows; ASCII `<` `>` arrows; one colour emoji on the title screen.
- Selected looks disabled: the current language button is the washed-out one.
- Measured failures: hover text `RED` on `f0d890` 4.25:1; `RED` on `PAPER_DARK` 4.02; `GREEN` on `PAPER_DARK` 4.18; legend
  badge `a8761a` on paper 3.2; faded `Color(INK, 0.65)` captions 3.9; gold focus ring on paper 1.9:1. Focused labels render
  pale in `vi_explore.png` / `vi_shop.png` (find the override; focus text must stay `INK`).
- Note for QA: `1280x720/bi_*.png` are stale (51 identical menu frames); compare against `vi_*`, `en_*`, `big_*`, `lowfx_*`.

## 2. Colour tokens (constants on `UI`)
Existing values are **kept exactly** (870 `UI.RED`, 693 `UI.INDIGO` uses; `tests/gold_text_tests.gd`, `palette_tests.gd`).
New tokens are added beside them. Nothing outside this table may appear in UI code (era art and battle sprites exempt).

| Token | Hex | Ink / meaning | Status and role |
|---|---|---|---|
| `PAPER` | `f4e6c8` | giấy dó | keep. Page ground, disabled face, text on dark fills |
| `PAPER_LIGHT` | `fbf3dd` | trắng điệp | NEW (already the literal in `ACCESS.plain_panel`). Sheet and card fill, text on red/indigo/green |
| `PAPER_DARK` | `e6d2a5` | gỗ thị | keep. Default block (button) face |
| `PAPER_SHADE` | `cdb583` | block side | NEW. Side band of blocks, wells, tracks. Never under small coloured text |
| `INK` | `3b2416` | than lá tre | keep. All body text, every keyline |
| `INK_SOFT` | `6a4f38` | diluted ink | NEW. Replaces every `Color(INK, a<1)` text: captions, hints, disabled labels |
| `RED` | `b8321f` | son | keep. The one primary action, H1/H2, seals. Text only on `PAPER` / `PAPER_LIGHT` |
| `RED_DEEP` | `8a2416` | son đậm | NEW. Red text on `PAPER_DARK`, washes, `GOLD_LIGHT`; primary side band and pressed face |
| `RED_LIGHT` | `f0907a` | son nhạt | NEW. Red meaning on lacquer only |
| `INDIGO` | `2b3a67` | chàm | keep. Selected / current state, era plates, info, links |
| `GOLD` | `d9a12b` | nghệ | keep. Fills, rims, focus ring, stars, coins. Never text on paper |
| `GOLD_TEXT` | `705314` | nghệ đậm | keep. Gold-meaning text on paper; replaces `a8761a` in `kind_badge()` |
| `GOLD_LIGHT` | `f0d890` | hoa hòe | NEW (names the hover literal). Hover face, highlight wash |
| `GREEN` | `3f6b3a` | lá | keep. Success text on `PAPER` / `PAPER_LIGHT`, toggle on |
| `GREEN_DEEP` | `2f5a2e` | lá đậm | NEW. Green text on `PAPER_DARK` and washes |
| `JADE` | `5aa888` | ngọc | NEW. Fill only: progress, ally, "learn" accents (ink label on it is fine) |
| `JADE_LIGHT` | `8fd0ad` | ngọc nhạt | NEW. Good/ally text on lacquer |
| `HUD_BG` | `1c1412` | sơn then | keep (alias `LACQUER`). HUD plates, counters, scrim base |
| `WASH_RED` / `WASH_INDIGO` / `WASH_JADE` | `f2cdb6` / `cfd6e6` / `d2e2c4` | one thin pass of ink | NEW. Tinted block faces for grouping (play / tools / learn) |
| `SCRIM` | `Color(INK, 0.55)` | | NEW. Behind modals only |

State meaning (right / wrong / careful / ally / enemy) always goes through `Pal.pick(role, legacy)` so the colour-blind
palettes keep working; pass the token as `legacy`. The off-token HUD water blue `3b6fb5` stays, battle only.

### Contrast pairs (WCAG, computed; use only these for text)
| Text on surface | Ratio | | Text on surface | Ratio |
|---|---|---|---|---|
| `INK` on `PAPER_LIGHT` / `PAPER` / `PAPER_DARK` | 13.1 / 11.7 / 9.7 | | `PAPER_LIGHT` on `RED` / `RED_DEEP` | 5.4 / 8.1 |
| `INK` on `GOLD_LIGHT` / washes / `PAPER_SHADE` | 10.3 / 9.8+ / 7.3 | | `PAPER_LIGHT` on `INDIGO` / `GREEN` | 10.0 / 5.6 |
| `INK` on `GOLD` / `JADE` | 6.3 / 5.1 | | `PAPER` / `GOLD` / `GOLD_LIGHT` on `HUD_BG` | 14.7 / 7.8 / 12.9 |
| `INK_SOFT` on `PAPER_LIGHT` / `PAPER` / `PAPER_DARK` | 6.8 / 6.1 / 5.1 | | `JADE_LIGHT` / `RED_LIGHT` on `HUD_BG` | 10.2 / 7.8 |
| `INK_SOFT` on `GOLD_LIGHT` / washes | 5.4 / 5.1+ | | `GOLD_LIGHT` / `GOLD` on `INDIGO` | 7.8 / 4.8 |
| `RED` on `PAPER_LIGHT` / `PAPER` | 5.4 / 4.8 | | `GOLD_TEXT` on `PAPER` / `PAPER_DARK` / `GOLD_LIGHT` | 5.8 / 4.8 / 5.1 |
| `RED_DEEP` on `PAPER_DARK` / `WASH_RED` / `GOLD_LIGHT` | 6.0 / 6.1 / 6.4 | | `GREEN` on `PAPER_LIGHT` / `PAPER` | 5.6 / 5.0 |
| `INDIGO` on `PAPER` / `PAPER_DARK` / `WASH_INDIGO` | 8.9 / 7.4 / 7.6 | | `GREEN_DEEP` on `PAPER_DARK` / `WASH_JADE` | 5.4 / 5.9 |

Forbidden (fail): `RED` or `GREEN` text on `PAPER_DARK` or any wash; `GOLD` text on paper (1.9); `INK` on `RED` (2.4);
`PAPER` on `JADE` (2.7); `RED` on `HUD_BG` (3.0); `INK_SOFT` on `PAPER_SHADE` (3.8). Add these rows to a `ui_contrast_tests.gd`.

## 3. Type
Fonts already in `assets/fonts`: **Phudu** (variable `wght` 300-900, pinned 700 via `UI.title_font()`), **Be Vietnam Pro**
Regular / SemiBold / Italic, **DejaVu Sans** as symbol fallback. No new font. Phudu's lowercase glyphs are small capitals
(x-height 500 / cap 700), so every Phudu line already reads as capitals with stacked Vietnamese accents on top.

| Token | Units | Face | Use | Phone (`text_scale` 115 via `UI.fs`) |
|---|---|---|---|---|
| `T_DISPLAY` | 84 | Phudu 700 | title screen name only | 84 |
| `T_H1` | 38 | Phudu 700 | page title (one per screen) | 38 |
| `T_H2` | 28 | Phudu 700 | section and modal titles | 28 |
| `T_H3` | 24 | BVP SemiBold | card titles, quiz question | 28 |
| `T_BODY_L` | 24 | BVP Regular | story and reading text | 28 |
| `T_BODY` | 22 (`BASE_FONT`) | BVP Regular | everything else; buttons use SemiBold | 25 |
| `T_CTA` | 28-34 | BVP SemiBold | the primary button on hub screens | same |
| `T_CAPTION` | 18 | BVP Regular, `INK` or `INK_SOFT` | secondary facts, counters | 21 |
| `T_MICRO` | 16 | BVP Regular | version, source credit only; never an instruction | 18 |

- Phone readability: 22 units is 11.9 css px on a 390-high phone. Decision: `Platform.defaults_for()` sets `text_scale = 115`
  for fresh mobile saves (a default the player can change; the 115 path is already tested and `_fit_page` guards overflow).
  Floors after scaling: instructions and answers >= 22, captions >= 18, nothing under 16 (raise `hud_ready` from 14 to 16).
- Uppercase: never call `to_upper()` on a Loc string (Ặ, Ễ, Ỗ collide with the line above; current two-letter `VI` / `EN`
  chips are the only exception). Phudu gives the capital look for free; Be Vietnam Pro always stays sentence case.
- Phudu only for <= 2 lines and <= about 40 characters, at 26 or larger. Longer headings use `T_H3`.
- Tracking and leading are **metrics**, so existing labels are untouched. New helper `UI.heading(text, token)` sets Phudu
  `spacing_glyph` +1 at 26-30 (0 above) and `line_spacing` 6 for wrapped headings. Body tracking 0 (dyslexia mode adds its own).
- Line length: reading text max 64 characters per line (cap the column at 760 units), left aligned; centre only <= 2 lines.
- Numbers that change (score, coins, timers) use SemiBold and a fixed `custom_minimum_size.x` so the layout never jitters.

## 4. Space, shape, edge
- Spacing scale `S1..S7 = 4, 8, 12, 16, 24, 32, 40`. Page margin 40 / 28 top / 24 bottom (as `page()` today). Gap between
  touch targets >= 12 (never under 8). Inside a sheet 18 x 11 (today's frame margins). Section gap 24. Icon to label 8.
- Radius: `R_S 8` (inputs, wells, badges that are not pills), `R_M 12` (cards, toasts, plates), `R_L 14` (blocks, sheets).
  Pill (`h/2`) only for badges and switches. No sharp 0 corners except seals (radius = 12% of size).
- Keyline: always `INK`, always opaque. Weights 2 (cards, inputs, icons), 3 (blocks, toasts), 4 (sheet frame, focus ring,
  selected card). No 1-unit lines: they vanish at phone scale. Coloured borders only for state (`RED` selected, role colour toast).
- Two shadow idioms, both hard (`shadow_size = 1`, never blurred), and they never mix on one element:
  - **Block depth** (pressable things): a 4-unit side band straight down, `Vector2(0, 4)`. It disappears when pressed.
  - **Misregistered plate** (printed things: sheets, cards, big titles): a colour ink offset `Vector2(3, 3)` at alpha 0.30
    (`RED` by default, `INDIGO` for info). Non-interactive only, so "has a side band" always means "you can press it".
- Paper grain: **no runtime grain layer**. `bg_menu_paper.webp` already carries fibre; a third full-screen blended quad is
  the wrong trade on weak phones, and flat ink fields are the woodblock look. Raise the page tint from 0.80 to 0.86.
- Shaders: none in menus (keeps `Platform.pace` low-redraw mode valid). Particles: see Motion.

## 5. Surfaces (recipes)
Depth order, lowest first; an element may only sit on a lower level, and **a sheet never contains a sheet**.

| Level | Helper | Recipe |
|---|---|---|
| L0 page | `UI.page()` restyled | `bg_menu_paper` + `PAPER` tint 0.86 (1.0 in dyslexia / high contrast). H1 `RED` with gold misprint (see 7d), chevron icon replaces `"< "` |
| L1 sheet | `UI.panel()` / `frame()` restyled | same nine-patch geometry and content margins as `FRAME_SVG`; fill becomes `PAPER_LIGHT` 0.97, ink outline 4, red inner rule 0.55, gold lozenges; add a `RED` 0.22 plate offset (4, 4) baked into the SVG with `expand_margin_right/bottom = 4`. Max 3 per screen |
| L2 card | NEW `UI.card(child, tone := "")` | `box(PAPER_LIGHT, INK, 12, 2, 14)`; shadow tone ink 0.30, size 1, offset (3, 3). Selected: border `RED` 4 + a seal in the corner. Locked: fill `PAPER`, border `INK_SOFT` 2, no shadow, lock icon, label `INK_SOFT`. Use for list rows, nested boxes, quiz prompt |
| L2 well | NEW `UI.well(child)` | fill `Color(INK, 0.07)`, no border except `border_width_top = 2` `Color(INK, 0.25)`, radius 8, pad 12. Read-only values, quoted source lines, empty states |
| L3 lacquer | `UI.hud_plate()` restyled + NEW `UI.lacquer(child)` | fill `HUD_BG` (alpha 0.82 in battle, 0.94 in menus), border `Color(GOLD, 0.85)` 2, radius 12, pad 12. Text only `PAPER`, `GOLD`, `GOLD_LIGHT`, `JADE_LIGHT`, `RED_LIGHT`. Menus: counters and small chips only, under 15% of the screen |

- **Modal**: full-rect `SCRIM`, one centred sheet (max 760 wide, 24 from screen edges), fret band under an H2 `RED` title,
  buttons in a right-aligned row with the primary last. Esc / B / tap on scrim closes when the choice is not destructive.
  Focus is trapped and returns to the opener.
- **Toast** (`main.toast`, restyled centrally): `box(PAPER_LIGHT, role colour, 12, 3, 14)` + block shadow `Color(INK, 0.35)`
  (0, 4); alpha 1.0 during a battle. A leading `UI.mark()` / icon carries the role so it is never colour alone. Max 3 on
  screen, body text `INK` 21. In: fade + drop 12 units in 0.18 s. Out: fade 0.3 s after 3.2 s (as today).
- **Badge** NEW `UI.badge(text, role)`: pill, height 28, pad 10 x 3, `T_CAPTION` SemiBold, ink border 2. Fills and labels:
  `GREEN` / `INDIGO` / `RED` with `PAPER_LIGHT`; `GOLD` with `INK`. `kind_badge()` keeps its `●` shape, legend colour becomes `GOLD_TEXT`.
- **Progress** NEW `UI.bar(role, h := 20)`: track `Color(INK, 0.18)` on paper (`Color(0, 0, 0, 0.55)` on lacquer), fill role
  colour (`JADE` default, `GOLD` reward, `Pal` "bad" for health), ink border 2, radius 8, ticks at 25 / 50 / 75% drawn once.
  Counted steps (question 3 of 6) use NEW `UI.pips(done, total)`: gold coins filled / `PAPER_SHADE` empty, 18 units, ink keyline.
- **Inputs, theme level (zero screen edits)**: `LineEdit` fill `PAPER_LIGHT` (not white), focus border `RED` 3. `OptionButton`
  arrow becomes a baked ink chevron. `VScrollBar` / `HScrollBar`: track `Color(INK, 0.12)` 10 wide radius 5, grabber
  `INK_SOFT`, hover / drag `RED`. `HSlider`: track 8 high `Color(INK, 0.25)`, filled part `GOLD` with ink border 2, grabber a
  baked 32-unit old coin (gold disc, ink ring, square hole). Tooltip and `hint_layer` bubble: `PAPER_LIGHT`, ink 2, block shadow.
- **HUD**: lacquer plates stay; restyle through `src/game/hud_skin.gd` (baked atlas) so draw calls do not grow. HUD text >= 18.

## 6. Buttons (carved blocks)
Bake each state once as an SVG nine-patch (the `frame()` / `HudSkin` pattern: one shared texture, batched quads, cached by
colour key in a static Dictionary); fall back to `_raised()` StyleBoxFlat with the same colours if the SVG fails.
**Content margins and minimum sizes stay exactly as today (16 x 9.6; 56 touch height)** so no layout moves.

| State | Face | Keyline | Side band (4, below the rect via `expand_margin_bottom = 4`) | Label | Extra |
|---|---|---|---|---|---|
| normal | `PAPER_DARK` | `INK` 3 | `PAPER_SHADE`, ink outline | `INK` | 2-unit `PAPER_LIGHT` 0.7 highlight line inside the top edge |
| hover | `GOLD_LIGHT` | `INK` 3 | `PAPER_SHADE` | `RED_DEEP` | scale 1.03 in 0.10 s; mouse only |
| pressed / toggled on | `INDIGO` | `INK` 3 | none; face drawn 4 lower | `PAPER_LIGHT` | scale 0.97; toggled buttons add a leading ✔ |
| focus (overlay) | none (`draw_center = false`) | `GOLD` 4, radius 14 | wraps it | unchanged, never recoloured | ink halo: `shadow_color Color(INK, 0.9)`, `shadow_size 2`, offset 0. Same ring on CheckBox, CheckButton, HSlider |
| disabled | `PAPER` (opaque) | `INK_SOFT` 2 | none (an uncarved block lies flat) | `INK_SOFT` | no hover, no scale |

- Pressed face shift: the pressed texture has 4 transparent units on top, and its `content_margin_top` is +4 /
  `content_margin_bottom` -4 so the label sinks with the face (verify in 4.7.2; if the label does not follow, keep scale only).
- **Action is red, state is indigo.** `UI.primary()` (exactly one per screen): face `RED`, side band `RED_DEEP`, label
  `PAPER_LIGHT`; hover adds a 2-unit `GOLD` inner line (inset 5), face unchanged; pressed face `RED_DEEP`.
- NEW `UI.selected(b)`: the toggled-on look for "you are here" buttons (current language, current tab). Never use
  `disabled = true` to mean selected.
- NEW `UI.tone(b, "red" | "indigo" | "jade" | "gold")`: face `WASH_*` / `GOLD_LIGHT`, side band = face darkened 18%, label
  `INK`. For grouping only (Explore: learn = jade, play = red wash, discover = indigo wash). Hover and pressed as the default.
- NEW `UI.quiet(b)`: tertiary (skip, "another one"): transparent face, border `INK_SOFT` 2, no band, label `INK`; hover face `GOLD_LIGHT`.
- NEW `UI.button_icon(kind, text, cb)`: baked icon left of the label, gap 8. The large-text path (`_big_btn`) must be built
  from the same recipes with its 6-unit vertical margins.
- Sizes: default 56 high; hub CTA 84; row of equal options 64; never under 56 (the `node_added` hook already enforces 40-55 -> 56).

## 7. Ornaments (all baked once from SVG strings or drawn in `draw` callbacks that run only on redraw)
a. **Band** `UI.band(kind := "fret", color := RED, h := 16) -> TextureRect` (tiled, `STRETCH_TILE`, mouse ignore).
   `"fret"` (hồi văn): 24 x 16 tile, path `M0 13 H5 V4 H17 V10 H11 V7`, stroke 2, square caps; stays crisp on phones.
   `"cloud"` (mây cuộn): 48 x 16 tile, base line at y 13 with one 270-degree curl (radius 5) rising from it, mirrored on
   alternate tiles; only where the band is >= 20 high (title screen, certificate, era plates). Alpha 0.55. Max 2 bands per screen.
b. **Seal** `UI.seal(text, size := 64, color := RED) -> Control`: square, radius 12%, flat `color`, no ink keyline, inner
   `PAPER_LIGHT` line 2 units inset 9%, four fixed dry-ink notches (2-3 unit paper triangles cut from the edge, same every
   time), rotated -4 degrees. Label Phudu `PAPER_LIGHT` at 34% of size, 1-2 short words, bilingual stacked ("MỚI" / "NEW").
   Min size 56. Colours `RED` (new, done, earned) or `INDIGO` (info, fiction) only. Max 1 on a card, 3 on a screen.
c. **Lacquer plate** `UI.lacquer()`: recipe in section 5. The only dark surface in menus; gold rim is its ornament.
d. **Misprint** `UI.misprint(label, color := GOLD)`: sets `font_shadow_color`, `shadow_offset_x / y` and
   `shadow_outline_size = 0` on Phudu labels >= 28: offset (2, 3) under 48, (4, 5) from 48. Pairs: `RED` text + `GOLD`;
   `INDIGO` text + `GOLD`; `PAPER` text over art keeps its ink outline and adds `RED`. One per screen region; never on body text.
e. Existing `UI.ornament_rule()` and the lozenge sheet corners stay as they are. Ornaments are skipped in high-contrast and
   dyslexia modes (band, misprint, notches), and a screen never shows more than three ornament kinds at once.

## 8. Motion
- Durations: `T_FAST 0.10` (hover, press; today's `ANIM_TIME`), `T_BASE 0.18` (appear, toast, tab change), `T_SLOW 0.32`
  (modal and sheet enter, bar fill), `T_REWARD 0.50` per beat (seal, star). Screen fade stays 0.18 out / 0.22 in. Exits run at 0.7x.
- Easing: enter `TRANS_CUBIC` + `EASE_OUT`; exit `TRANS_CUBIC` + `EASE_IN`; stamps and stars `TRANS_BACK` + `EASE_OUT`.
  No elastic or bounce on anything that holds text.
- Distances: slide <= 16 units, scale 0.92 -> 1. Seal stamp: scale 1.6 -> 1 and rotation -12 -> -4 degrees in 0.22 s, then stop.
- Stagger: 0.03 s per item, first 8 items only, total <= 0.35 s, only when a screen is first built (never on scroll or refresh).
- Input is live from frame 0; an animation never delays a tap. Reward sequence (stars, seal, count-up) <= 1.2 s and skippable.
- No endless or idle loops: `Platform.pace` counts running tweens as busy and would keep weak phones at full redraw. An
  attention pulse on the primary button may run 2 cycles, once, after 6 s without input.
- Helpers: `UI.enter(node, kind := "rise", delay := 0.0)` and `UI.stamp(node)`; tweens are created per event, no `_process`,
  no allocations per frame. Use `offset_transform_*` (as `_animate` does) so containers never re-lay out.
- **Reduced motion** (`ACCESS.reduce_motion()`, also true under `low_fx`): no position, scale or rotation tweens at all
  (hover and press become colour changes only), stagger 0, stamps appear in place, bars jump to value, count-ups show the
  final number; opacity fades <= 0.12 s remain.
- **Low effects** (`low_fx`) additionally: no particles, no label misprint shadows, no bands on scrolling rows.
- Particles: menus use none. One exception: results win may fire a single one-shot `CPUParticles2D` of <= 24 flat squares
  in the five inks for 1.2 s; never under reduced motion or `low_fx`.

## 9. UI sound (existing `assets/audio/sfx_*.wav` through `Sfx.play`)
| Event | Sound | Notes |
|---|---|---|
| any button press | `click` | already inside `UI.button`; callbacks must not add a second one |
| back / cancel / close | `click`, pitch 0.85 | |
| switch on / off | `click`, pitch 1.15 / 0.9 | |
| keyboard or gamepad focus move | `click`, vol 0.3, pitch 1.4 | only when `hint_layer.recent_nav()`; never on mouse hover |
| locked or unavailable | `click`, pitch 0.7 | never `bad`: a locked lesson is not a mistake |
| right / wrong answer | `good` / `bad` at vol 0.7 | always with the shape mark |
| stars on results | `good`, pitch 1.0, 1.12, 1.26 | one per star |
| seal stamp | `stake`, vol 0.6, pitch 1.2 | the woodblock thunk |
| buy, unlock, new Chronicle card | `upgrade` (vol 0.6 for toasts) | |
| rank up, certificate, mastery | `mastery` | |
| results | `win` / `lose` | once per screen visit; `win` is not a generic "done" jingle |
| into battle | `horn` | nowhere else in menus |

Rules: at most one UI sound per 80 ms (add `click` to `Sfx.MIN_GAP` at 0.05); sound is never the only feedback; nothing
loops; toasts are silent unless they are rewards. `Sfx.play("coin")` is called once in the code but no `sfx_coin.wav`
exists: map it to `upgrade`.

## 10. Icons
- Style: a flat ink fill plus an `INK` keyline with round joins, at most one interior cut line; no gradients, no emoji,
  no ASCII arrows. Text symbols (✔ ✘ ★ ▶ ●) come from the DejaVu fallback and are used inside text only.
- Source: SVG path strings in one const Dictionary in `ui.gd`, 24 x 24 viewBox, stroke 2; baked once per (kind, size,
  colour) into a cached `ImageTexture`: NEW `UI.icon_tex(kind, size := 28, color := INK) -> Texture2D` (works as
  `Button.icon` and in `TextureRect`). Existing polygon `UI.icon()` kinds (heart, coin, stake, shield) stay.
- Sizes: 24 inline, 28 in buttons, 40 on cards, 56 feature. Fill colour follows the label colour or one ink token.
- First set: `back`, `next`, `search`, `gear`, `book` (Chronicle), `scroll`, `map`, `lock`, `play`, `replay`, `home`,
  `sound_on`, `sound_off`, `star`, `drum` (Đông Sơn sun star, for games), `lantern` (tip), `people`, `check`, `cross`.
- An icon never stands alone: it sits beside a word in the current language (pause `II` is the only exception). Motifs
  come from the prints already in `assets/art` (drum star, cloud, lotus, carp); nothing sacred or national is used as a button.

## 11. Never
1. Never show text below the floors in section 3, fade text with alpha, or use a text / surface pair outside the contrast table.
2. Never let colour alone carry a state: add a shape (`UI.mark`), an icon or a word, and route role colours through `Pal`.
3. Never nest a sheet in a sheet, put more than one red primary on a screen, or use a side band on something that cannot be pressed.
4. Never upper-case strings in code, set Phudu on running text, or tighten line height or tracking on Vietnamese.
5. Never use gradients, blur, glow, soft shadows, pure `#ffffff` / `#000000`, emoji, or a colour that is not a token.
6. Never run idle loops, block input behind an animation, ignore `ACCESS.reduce_motion()` / `low_fx`, or shrink a touch
   target under 56 (gap under 8). And outside this list: no generated or downloaded images, no edits to history text.

## 12. How this lands without breaking the existing screens
**The rule: central restyling is paint only.** Fill, border colour and width, shadows, textures and `expand_margin_*` may
change; `content_margin_*`, minimum sizes, font sizes, tracking, line spacing and separations may not. `box()` already
sets explicit content margins, so border width is paint, not layout.

- **Layer A, central, zero screen edits** (one PR, then re-run `tools` smoke shots in `vi`, `en`, `big`, `lowfx`, 1280x720
  and 844x390, and keep every `*.smalltargets.txt` clean): add the tokens; restyle `make_theme()` (button colours,
  LineEdit, OptionButton, scrollbars, slider, focus ring, tooltip), `_button_boxes()` / `_raised()` / `primary()` and
  the `_big_btn` copy, `frame()` (new SVG, same margins), `page()` (tint, chevron, title misprint), `hud_plate()`,
  `main.toast`, `ACCESS.plain_panel` (use `PAPER_LIGHT` token), `hint_layer`, `kind_badge()`. Keep `HudSkin.box` in
  step with `UI.box`. Existing constant values do not change, so `gold_text_tests` and `palette_tests` still pass.
- **Layer B, new opt-in helpers**: `card`, `well`, `lacquer`, `badge`, `seal`, `band`, `misprint`, `heading`, `bar`, `pips`,
  `selected`, `tone`, `quiet`, `button_icon`, `icon_tex`, `enter`, `stamp`. All static, all cached (static Dictionaries
  like `_toggle_cache`), all honour `ACCESS.high_contrast()`, `dyslexia()`, `reduce_motion()` and `low_fx` inside the
  helper so screens cannot forget.
- **Layer C, screen passes** (per-screen specs `01-...` onward): replace nested `UI.panel` with `UI.card`, disabled-as-
  selected with `UI.selected`, `Color(INK, a)` text with `INK_SOFT`, the 948 `Color("...")` literals with tokens,
  ASCII arrows and emoji with icons, and group long button grids with `UI.tone`. Order: menu, journey / timeline, results,
  story, quiz family, Explore hub, settings, then the long tail.
- New test `tests/ui_contrast_tests.gd`: every pair in section 2 >= 4.5 using `Palette.contrast_ratio`; every forbidden
  pair asserted absent from the theme. Headless only; no window is ever opened for checks.
