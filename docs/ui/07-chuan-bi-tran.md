# 07 - Chuẩn bị trận / Pre-battle briefing: "Bàn quân cơ" (the war-council table)

Screen: `src/game/briefing.gd` (added to the battle HUD layer by `run.gd:485-495` while `state == "intro"`).
Follows `00-huong-thiet-ke.md`; every token, helper and recipe named here is defined there. Prerequisite: Layer A + B of
00 are merged (`PAPER_LIGHT`, `INK_SOFT`, `GOLD_LIGHT`, `JADE`, `WASH_*`, `SCRIM`, `card`, `well`, `band`, `misprint`,
`heading`, `tone`, `icon_tex`, `enter`). This spec never edits `src/ui/ui.gd`. Seen: `1280x720/{vi,en,big}_run_brief.png`
(they predate the difficulty / co-op chips). There is **no** `844x390/*run_brief*` shot yet: task T4 produces the first.

## 1. Today, and why it falls flat
1. One beige sheet on a brown dim: title, three red captions, body text and buttons sit at the same weight, so the eye
   has no order. The map (the only picture) is a thin 580 x 185 strip with 1-unit lines and 16-unit text.
2. The formation choice is three identical plates with words only; the child must read a sentence to learn what "Dàn
   trận" means. Selected = yellow with a red rim, which in 00 is the *hover* look. Chips show state by `modulate` tint.
3. Off-token colour everywhere: 15 terrain hexes, `3f8f3a`, the dim `Color(0.1,0.05,0.02,0.72)`, `Color(INK, 0.7)` captions
   at 15-16 units (under the 18 floor), and a gold `●` legend glyph on paper (1.9:1).
4. `MapView._process` redraws every frame forever and allocates on each one (`enemy_dirs()`, `preview_spots()`, a
   `PackedVector2Array` per zone): an idle loop that keeps weak phones at full redraw, for a sine pulse on four dots.
5. Phone: "(Enter)" and "(phím 1, 2, 3)" are shown on touch-only devices; `_select()` plays a second `click` on top of
   the one in `UI.button`, and once more on open.

## 2. Target design
One L1 sheet is the table. Left = **Quân lệnh** (orders: what to do). Right = **Trận đồ** (the map, with the formation
tablets directly under the thing they change). Footer = what the chosen formation means + the one red action. Reading
path is a Z that ends on Start, bottom right (right thumb on a phone). No sheet inside the sheet: cards and one well only.

### 2a. 1280x720 (sheet 1200 wide, centred, content 1164; rows separated by 8)
```
+----------------------------------------------------------------------------------------------------+
| HỒNG BÀNG - VĂN LANG  Thời Hùng Vương (truyền thuyết)       [Độ khó: Thường] [Hai người: Tắt (P)]  | A 56
| _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_  fret band, RED, h 16, full width  _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_| | B 16
| Chuyện trước đó: <StoryBridge.previous>                                                            | C 26
| +-- card 500: main goal ------------+    +=== map 640 x 180..264 (ink 3 + red plate 3,3) =========+ |
| | Nhiệm vụ chính                    |    |  ■    (●) Em      △          △            <===         | |
| | <objective, 2 lines>              |    |      o o o o   allies glide here                       | |
| +-----------------------------------+    +========================================================+ | D
| +-- card 500: side goal ------------+    (●) Em  => Hướng địch tới  ■ Nơi cần giữ  (o) Quân ta ...  | <=440
| | Chọn một mục tiêu phụ ...         |    Chọn đội hình cho 4 quân ta (phím 1, 2, 3):                |
| | [ <episode goal>                ] |    [#1 Theo sát#] [ 2 Dàn trận ] [ 3 Mai phục ]  205x72, gap 12|
| | [ ★ <skill goal>                ] |                                                              |
| | [ <skill goal>                  ] |                                                              |
| | Đạt được và thắng trận: +15 công  |                                                              |
| +-----------------------------------+                                                              |
| +-- well (expand, ~780) ---------------------------------------+     +========================+    |
| | <formation description, <= 2 lines>                          |     ||   Vào trận! (Enter)   ||    | E <=104
| | <keys note, 1 line, keyboard only>                           |     +========================+    |
| +--------------------------------------------------------------+        primary 360 x 76           |
+----------------------------------------------------------------------------------------------------+
```
Budget (estimate, default text, worst case = three two-line goals): 22 margins + 56 + 16 + 26 + 440 + 104 + 5 x 8 = 704.
`_fit()` stays as the safety net for large text.

### 2b. 844x390 (canvas 1558x720, `text_scale` 115, touch only)
```
+----------------------------------------------------------------------------------------------------------------+
| HỒNG BÀNG - VĂN LANG  Thời Hùng Vương (truyền thuyết)                                    [Độ khó: Thường]      | A 56
| _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_  fret band  _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_| | B
| Chuyện trước đó: ...                                                                                           | C 30
| +-- card 660: main goal -------------------+   +=== map 720 x 180..264 ====================================+ |
| +-- card 660: side goal (rows 660 x >=56) -+   legend, 1-2 lines at 21                                        | D
|                                                Chọn đội hình cho 4 quân ta:                                    |
|                                                [# Theo sát #] [ Dàn trận ] [ Mai phục ]   232 x 72, gap 12     |
| +-- well: description only (no keys note) --------------------------+      [[   Vào trận!   ]] 400 x 76        | E
+----------------------------------------------------------------------------------------------------------------+
```
Same tree, two width presets chosen once in `_build()`: `wide := avail.x >= 1500` -> sheet 1440 (59 units clear of each
edge for notches), left 660, right 720. No co-op chip (existing rule), no number prefixes, no "(Enter)", no keys note.
Worst case may still need `_fit()` down to about 0.92; 25-unit text x 0.92 stays above the 22 floor. Below 0.90: a bug.

### 2c. Elements (sizes go through `UI.label` / `UI.fs` as today; all text pairs are from the 00 contrast table)
| Element | Size | Paint | Type | Ornament |
|---|---|---|---|---|
| Scrim | full rect | `UI.SCRIM` (battlefield stays visible behind) | | |
| Sheet `_pan` | 1200 / 1440 x content | `UI.panel()` (L1) | | lozenge corners from the frame |
| Title | row A, left | on sheet | `UI.heading`, `T_H1` 38 `RED`; if wider than the free width, `T_H2` 28 (measure once, never ellipsis) | `UI.misprint(GOLD)` |
| Year | baseline of title | | `T_CAPTION` 18 `INK_SOFT` | |
| Difficulty chip `_chip` | 260 x 56 | `UI.tone(b, "indigo")`; hard levels `UI.tone(b, "gold")`. No `modulate` | Button, `UI.fs(22)` | `icon_tex("gear")` |
| Co-op chip `_coop_chip` | 240 x 56 | off: `tone "indigo"`; on: selected recipe (below) | Button, `UI.fs(22)` | `icon_tex("people")` |
| Band | row B, h 16 | `UI.band("fret", RED, 16)` | | the only band on the screen |
| Previously | row C, fills width | on sheet | `T_CAPTION` 18 `INDIGO`, wraps, max 2 lines | |
| Goal card | 500 / 660 wide | `UI.card()` | heading `brief_goal` 22 SemiBold `RED`; objective `T_H3` 24 SemiBold `INK` | |
| Side card (one goal) | same | `UI.card()` | heading `brief_side` 22 SemiBold `RED`; title `T_BODY` 22 `GREEN`; note `T_CAPTION` 18 `INK_SOFT` | |
| Side card (picker) | same | `UI.card()` | heading `skg_pick` 22 SemiBold `RED`; rows = Buttons, full width, min h 56, `UI.fs(22)`, autowrap, gap 8; note `skg_note` 18 `INK_SOFT` | `★` stays the first glyph of an earned row's text |
| Tide / no-army notes | under cards / in place of the tablets | plain on sheet | `T_CAPTION` 18 `INK_SOFT` | `icon_tex("people")` for no-army |
| Map | 640 / 720 x clamp(w x WH / WW, 180, 264), +4 right / bottom for the plate | 2d | hero label 18 `INK`, 4-unit `PAPER_LIGHT` outline | misregistered plate `RED` 0.30 at (3, 3) |
| Legend | under the map | `HFlowContainer` (h gap 20, v gap 4); item = 24 x 24 swatch + label, never wraps inside an item | `T_CAPTION` 18 `INK` | swatch drawn by the same function as the map token |
| Formation heading | | on sheet | `brief_pick` (`brief_pick_touch` on touch) 22 SemiBold `RED` | |
| Formation tablets `_btns` | 3 x (205 / 232) x 72, equal, gap 12 | default carved block; chosen = selected recipe | Button, `UI.fs(22)`, text `"%d  %s"` (name only on touch), icon left, gap 8 | 48-unit formation diagram as `Button.icon` |
| Description | footer, expands | `UI.well()` | `_desc` `T_BODY` 22 `INK` (<= 2 lines); `_keys` `T_CAPTION` 18 `INK_SOFT` | |
| Start `_go` | 360 x 76 (400 phone; 440 centred in the short first-battle form) | `UI.primary()`: the only red block | `UI.fs(30)` | none: nothing competes with it |

**Selected recipe** (goal rows, tablets, co-op on): "action is red, state is indigo". Overrides `normal` + `hover` with one
cached box: `UI.box(INDIGO, INK, 14, 3, pad)`, no shadow, `content_margin_top + 4` / `bottom - 4` (the tablet stays pressed
into the table), and `font_color`, `font_hover_color`, `font_focus_color` = `PAPER_LIGHT`. Unselect = remove the overrides.
Use `UI.selected()` instead only if it can also be switched off. The check mark is the icon (light diagram on tablets,
`icon_tex("check", 28, PAPER_LIGHT)` on goal rows), **never a character added to `text`**. Disabled ambush = 00 disabled.

Formation diagrams (48 x 48 viewBox SVG, baked at 96 px, stroke 2, enemy to the right; hero = `GOLD` disc r 6, allies =
`JADE` discs r 4, keyline `INK`; the *light* variant for the indigo face uses `PAPER_LIGHT` keylines):
`follow` hero at (30, 24), four allies in a V behind: (20, 14) (20, 34) (10, 8) (10, 40). `line` hero at (12, 24), four
allies in a column at x 34, y 6 / 18 / 30 / 42, with a 2-unit ink bar at x 41. `ambush` a `JADE` ellipse 28 x 20 at
(30, 16) with three ally discs on it, hero at (12, 36), a `GOLD` ring r 13 around the ellipse.

### 2d. The map, reprinted in the five inks (replaces `ZONE_COL` / `SOLID_COL`; all fills opaque, no alpha 0.75)
| Thing | Fill | Mark (drawn once; skipped under `low_fx`) |
|---|---|---|
| ground | `PAPER` | |
| open water (non-land maps), `river` | `WASH_INDIGO` | `INDIGO` wave arcs, stroke 2, 48 apart, <= 60 in total |
| `forest`, `reeds`, `grass` (the hiding places: one look = one legend line) | `JADE` | `GREEN_DEEP`: dots r 2.5 (forest) or 6-unit upright strokes; <= 12 per zone |
| `marsh` / `sandbar` / `road` / `trench` / `stakes` | `WASH_JADE` / `GOLD_LIGHT` / `PAPER_DARK` / `PAPER_SHADE` / `INK_SOFT` | |
| `wall`, `rampart`, `palisade` | `INK` line, width >= 3 | |
| `rock` / `hut` / `tree` | `PAPER_SHADE` disc / `PAPER_DARK` square / `GREEN_DEEP` disc | `INK` keyline 2 (rock, hut) |
| hero | `GOLD` disc r 9, `INK` ring 2 | label `brief_lg_hero` |
| allies | `Pal.pick("ally", JADE)` disc r 6, `INK` ring 2 | no alpha pulse |
| enemy direction | `Pal.pick("enemy", RED)` brush arrow: shaft 6 wide x 34, head 18 x 20 | shape carries the meaning |
| place to defend | `INDIGO` square 20, `PAPER_LIGHT` inner line 2 | |
| villagers | conical hat, `PAPER_LIGHT`, `INK` line 2 | |
| ambush spot | ring r 24: `INK` arc 5 under a `GOLD` arc 3 | static |
| frame | `INK` rect 3, drawn last | |
No line under 2 units. Role ids for `Pal.pick`: check `src/core/palette.gd`; the token is the `legacy` argument.

## 3. States and motion
- **Enter** (once, built in `open()`): scrim fades in 0.18 s; sheet `UI.enter(_pan, "rise")` (16 units, `T_SLOW` 0.32,
  cubic out; it uses `offset_transform_*`, so it never fights the `scale` set by `_fit()`); then the map inks in: enemy
  arrows grow from tail to tip in 0.32 s and the allies glide out of the hero's position to the "follow" posts.
  Input is live from frame 0: `_go` has the focus at once and Enter / Space / a tap starts immediately.
- **Idle**: nothing moves and nothing redraws. No pulse, no timer, no `_process`.
- **Hover / press**: the central carved-block behaviour from 00, nothing local.
- **Choose a formation** (tap, focus + Enter, key 1 / 2 / 3): tablet takes the selected recipe, its icon swaps to the
  light variant, the previous tablet rises; allies glide to the new posts (wow, section 6); the ambush ring appears in
  place; `_desc` swaps text behind a 0.12 s opacity dip. Sound: the `click` from `UI.button` only; `_select()` plays its
  own `click` only for the hotkeys, never on open.
- **Choose a side goal**: row takes the selected recipe; villagers appear / leave on the map without animation; the
  legend is rebuilt. **Chips**: text and tone change in place; co-op on keeps its existing green toast.
- **Start**: `_finish()` exactly as today (emit `done`, `queue_free()` in the same frame). No exit animation, no stamp,
  no horn here: `run.gd` owns the banner and the horn.
- **Disabled ambush**: flat `PAPER` face, `INK_SOFT` label; key 3 does nothing (existing guard in `_select`).
- **Reduced motion** (`ACCESS.reduce_motion()`, includes `low_fx`): no rise, no glide (allies jump to their posts),
  arrows are drawn whole, fades <= 0.12 s. **`low_fx`** also: no terrain marks, no title misprint.
  **High contrast / dyslexia**: band, misprint and the map plate offset are skipped (the helpers already do the first two).

## 4. Implementation notes
**Change in `src/game/briefing.gd`**
- `_build()`: new tree `dim > _pan(UI.panel(root))`, root = `head`, `band`, `before`, `mid(left, right)`, `foot(well, _go)`.
  Tree order = focus order: chips, goal rows, tablets, Start. Replace the fixed `1120` / `1140` / `560` / `580` minimum
  widths with the two presets of 2b. Dim colour -> `UI.SCRIM`.
- `_build_chips()`, `_refresh_chip()`, `_refresh_coop_chip()`: tone / selected recipe instead of `modulate`; font 22.
- `_build_goals(box, offered)`, `_paint_goals(sel)`, `_select(c)`: the selected recipe from static cached boxes (today two
  `UI.box` are allocated on every click). Add `_select(c, sound := false)`.
- `_legend()` + `_legend_text` (RichTextLabel with hex colours) -> `_legend_box: HFlowContainer` + `_refresh_legend()`.
- `MapView` inner class -> removed; `_map` becomes an instance of the new `briefing_map.gd`. `_select()` and
  `_pick_goal()` call `_map.refresh(true / false)` when `_map != null`.
- Keys note: its own label `_keys`, hidden when `Platform.show_keys()` is false (`preload("res://src/core/platform.gd")`).
- Delete `ZONE_COL`, `SOLID_COL`, every `Color("...")` literal and every `Color(UI.INK, a)`.

**Add**
- `src/game/briefing_art.gd` (static, cached in static Dictionaries, no nodes kept):
  `static func formation_tex(kind: String, light: bool) -> Texture2D`;
  `static func draw_token(ci: CanvasItem, kind: String, p: Vector2, dir := Vector2.RIGHT, grow := 1.0) -> void`
  (kinds `hero`, `ally`, `enemy`, `target`, `folk`, `hide`, `ambush`); `static func swatch(kind: String) -> Control` (24 x 24).
- `src/game/briefing_map.gd` (`extends Control`; `var b` = the briefing): the node itself draws terrain, solids, target,
  hero, frame **once**; a child `Pieces` control draws arrows, allies, villagers, ambush ring.
  `func refresh(animate: bool) -> void` copies `b.preview_spots()` into a `PackedVector2Array` sized once, keeps the
  previous posts as `_from`, and tweens one float `_k` 0 -> 1 whose setter calls `Pieces.queue_redraw()`.
  `b.enemy_dirs()` is read once and cached. Must survive `run.terrain == null`, `run.side == null`, `run.target == null`.
- `src/data/ui/tactics.json`: `brief_start_touch` {vi "Vào trận!", en "To battle!"}; `brief_pick_touch`
  {vi "Chọn đội hình cho %d quân ta:", en "Choose a formation for your %d troops:"}. No existing string changes.

**Must not change** (asserted by tests or by `run.gd`)
- `tests/first_minutes_tests.gd`: members `_go`, `_btns` (3 Buttons in the full form), `_chip`, `_pan`, `choice`;
  `open(run)`, `_input(event)`, `preview_spots() -> Array` (empty in the short form); the short form contains **exactly
  one `Button`** (`find_children("*", "Button")`, so no close / help / quiet button, no CheckButton); keys T, P, 1, 2, 3
  do nothing there; `_pan.size * _pan.scale` fits 1558 x 720. Its `FakeRun` has `terrain`, `side`, `target` = null.
- `tests/focus_a11y_tests.gd`: `_go` holds the focus two frames after `open()` and is `FOCUS_ALL`; every `_btns` value and
  `_chip` are `FOCUS_ALL`; `_coop_chip == null` with mutators / boss duel; `_toggle_coop()` saves only an accepted
  toggle. The host there has size 0 and its `FakeRun` has no `_update_tutorial`: keep the `avail` fallback in `_fit()`.
- `tests/skill_goal_tests.gd:114-123`: `_build_goals(box: VBoxContainer, offered: Array)` is called on a briefing that
  was **never added to the tree and never opened** (`_map`, `_legend_box`, `_go` are null; no `get_tree()`, no tween on
  `self`); `_goal_btns[k]` is a `Button` whose `text` begins with `★` when earned; `pressed.emit()` must pick the goal.
- `tests/coop_tests.gd:231`: key `cp_briefing_note`. (`envoy_duel_tests`, `wall_defense_tests` mention other briefings.)
- `run.gd`: signal `done(choice: String)`, emitted synchronously from `_finish()`; `z_index` is set from outside; the
  `--brief=<choice>` and `--nobrief` dev arguments; `Music.prewarm(...)` in `open()`; `CHOICES` order follow, line, ambush.
- Tools: route `["run", {"episode": ep1}, "brief"]` in `tools/smoke_ui_driver.gd` and `tools/layout_audit.gd` must stay
  free of `SMALLTARGET`, `CLIPPED`, `OFFSCREEN`, `NOFOCUS`; new keys must pass `tools/check_ui_strings.py`.
- History text (`title`, `year`, `objective`, `StoryBridge.previous`) is shown whole: never cut, upper-cased or reworded.

**Performance limits**
- Zero `_process` / `_physics_process` on this screen; `is_processing()` false on the map. No shader, particle or SubViewport.
- Redraws: base map 1 per build; `Pieces` 1 per change plus <= 24 frames per glide. No allocation inside `Pieces._draw`.
- Static map <= 250 primitives, `Pieces` <= 40. At most 3 tweens alive, all finished within 0.5 s. No Timer except the
  existing dev `--brief` one. 6 baked 96 px textures, shared for the whole session. Style boxes cached, none per click.

## 5. Work split
| Task | Files (disjoint) | Acceptance: headless | Acceptance: web screenshot |
|---|---|---|---|
| T1 Tokens and diagrams | `src/game/briefing_art.gd` (new) | all six `formation_tex` results non-null, 96 x 96, the same instance on a second call; `swatch()` minimum size 24 x 24 for every kind; no parse warning | each diagram is readable at 48 units without its label; keylines are not hairlines |
| T2 Printed map | `src/game/briefing_map.gd` (new; uses the T1 signatures above) | builds with the null-terrain `FakeRun`; `is_processing()` false; with `reduce_motion` on, `refresh(true)` leaves no tween alive; ally count equals `preview_spots().size()` | water, hiding places and road are three clearly different inks; the hero label is legible; nothing is drawn outside the frame |
| T3 Council table | `src/game/briefing.gd`, `src/data/ui/tactics.json` (after T1 + T2, or against their signatures) | `first_minutes_tests`, `focus_a11y_tests`, `skill_goal_tests`, `coop_tests` pass unchanged; `check_ui_strings.py` clean | 1280x720 `vi` / `en` / `big` / `lowfx`: one red button only; chosen tablet is indigo and sunk; Start is bottom right; no beige-on-beige |
| T4 New checks and phone shot | `tests/briefing_ui_tests.gd` (new; `tools/run_tests.sh` picks up `tests/*.gd` by itself) | full form at a 1280 x 720 host: `_pan.scale == Vector2.ONE`; every Button >= 56 high; every Label / Button font >= 18; no control with `modulate != Color.WHITE`; exactly one button carries the primary override; after `_select("line")` only `_btns["line"]` has a `normal` override; touch form has no "(Enter)" | first `SIZE=844x390 ROUTES=run` smoke shots: `_fit` scale >= 0.90, nothing under the notch margin, legend wraps between items only |
T1, T2 and T4 can run in parallel; T3 is the integration step. Screenshots come from the existing `tools/smoke_ui.sh`
(it needs a renderer): run it the way the project already takes shots, never as a window on the owner's desktop.

## 6. The one "wow", and what is left out
**Wow: "Quân cờ hành quân" (the pieces march).** Choosing a tablet makes the jade ally pieces slide across the printed
map from their old posts to the new ones (0.32 s, cubic out, 0.03 s stagger for the first 8) while the tablet sinks into
the table. Cause and effect in one glance: a 9-year-old learns what "Dàn trận" or "Mai phục" does without reading the
sentence, and the screen feels like moving pieces on a commander's map. Cost: one float tween and <= 24 redraws of a
40-primitive layer, and it removes today's endless redraw loop, so the screen gets cheaper while it gets livelier.

Deliberately left out:
- **Weapon choice**: the briefing has none today (formation, side goal, difficulty and co-op only); adding one is a game
  feature, not a restyle. If it comes, it is a second tablet row under the formations with the same recipe.
- A "Xuất quân" seal stamped on Start: it would either delay the battle or outlive this node; an animation never delays a tap.
- A compass rose or scale bar: the game maps have no stated north; a decorative compass would teach a false fact.
- Episode art as a backdrop, paper grain, map shading: the live battlefield already shows through the scrim.
- An idle attention pulse on Start, any looping animation, any particle.
- A close / back button: the short first-battle form must keep exactly one button, and Pause already exists on the HUD.
- Bilingual double lines on the tablets: this screen follows `Loc.t` as today; two languages on a 205-unit tablet
  would push the label under the size floor.
