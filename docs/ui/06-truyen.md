# 06 - Truyện / Story and dialogue screens: "Cuốn thư mở ra" (the handscroll opens)

Scope: `src/ui/story.gd` (prologue, episode intro / outro), read-only use of `src/core/story_bridge.gd`. Follows
`00-huong-thiet-ke.md`: every colour, size and helper named here is a token or recipe from that file. Units are design units
on the 720-high canvas. Built on the branch where Layer A + B of doc 00 are merged (tokens and `UI.lacquer`, `UI.pips`,
`UI.quiet`, `UI.button_icon`, `UI.misprint`, `UI.enter`, `UI.stamp`); if one is missing, stop and report, do not re-create it here.

## 1. Today, and why it falls flat (from `vi_/en_/big_story_intro.png`, `*_story_prologue.png`)
1. The text sits in the same lozenge frame as every menu panel: a 1200 x 204 beige box glued to the bottom. Nothing says
   "story" or "scroll", and it pops in with no entrance while the painting behind it is the best art in the game.
2. The portrait is a bare 150 square crop pushed into the corner: no mat, no keyline, no cue when the speaker changes. In
   `big_story_intro.png` the sheet runs about 30 units off the bottom edge and the portrait is cut in half.
3. Truth badges are 19-unit coloured text in a coloured 2-unit outline on `Color(1.0, 0.97, 0.88)` (off-token): colour alone
   carries true / legend / fiction, there is no shape, and no smoke shot shows one, so they were never looked at.
4. Pacing cues break the floors: the instruction "Chạm / Space để tiếp" is 16 units in `Color(INK, 0.8)`, the "next" cue is a
   `▼` glyph on an endless per-frame sine, Skip is 150 x 52, and the right third of the sheet is empty air.
5. `_motion` reads only `motion` / `low_fx`, never `ACCESS.reduce_motion()`; the "Previously" ribbon is a second ornate sheet;
   backing colour, badge fill and `KIND_COLORS` are raw literals; the leaf weather allocates an array per leaf per frame.

## 2. Target design
One tree for every size (the phone is the same layout on a 1558-wide canvas with `text_scale` 115). The painting stays full
bleed (L0). The text lives on **one** L1 sheet drawn as a handscroll: a paper strip between two lacquer rollers. The portrait
is an L2 card that overlaps the scroll's top edge. Anything floating on the painting (ribbon) is L3 lacquer.

### 1280 x 720
```
0   40 52                                                                        1228 1240 1280
+---+--+---------------------------------------------------------------------------+--+---+   0
|   [ CHUYỆN TRƯỚC  one or two lines of recap, lacquer plate, beat 0 only           ]     |  16
|                                                                                         |
|                  PAINTING  full bleed, slow pan / zoom, weather                         |
|                                                                                         |
|      +----------+                                                                       | 472  portrait top
|   [=]|          |                                                                [=]    | 502  gold caps
|   |R|+ portrait +----------------------------------------------------------------|R|    | 516  sheet top
|   |R||  168x168 | ÔNG SỬ  (▣ Thẻ sử: Sử thật)        Chạm / Space để tiếp  2 / 5  |R|    |
|   |R||          | Story text, 24, INK, left aligned, 3 lines typical     ● ● ○ ○ ○ |R|    |
|   |R|+----------+ column 706 wide here (cap 768) ...                    [ Tiếp tục ▶]|R|    |
|   |R|             ...                                                   [  Bỏ qua   ]|R|    |
|   [=]----------------------------------------------------------------------------[=]    | 694  sheet bottom
+-----------------------------------------------------------------------------------------+ 720
     78 = content left          264 = text left            1006 = side column     1202 = content right
```
### 844 x 390 (canvas 1558 x 720, 1 unit = 0.54 css px, body 28, caption 21)
```
0   40                                                                                          1518  1558
+---+---------------------------------------------------------------------------------------------+---+
|   [ CHUYỆN TRƯỚC  recap (wraps to 2 lines at most)                                              ]   |  16
|                              PAINTING (more of it visible left and right)                           |
|      +----------+                                                                                   | 456
|   [=]| portrait +--------------------------------------------------------------------------[=]      | 500
|   |R||  168x168 | BÀ TRIỆU (✎ Hư cấu của game)                 Chạm / Space để tiếp   2 / 5 |R|      |
|   |R||          | Story text, 28, column capped at 896,         (free)        ● ● ○ ○ ○     |R|      |
|   |R|+----------+ 3 lines typical = 120 units                               [ Tiếp tục ▶ ]  |R|      |
|   |R|             ...                                                       [Vào trận ngay] |R|      |
|   [=]---------------------------------------------------------------------------------------[=]      | 694
+-----------------------------------------------------------------------------------------------------+ 720
```
Typical sheet height 178-194 units (27% of the screen); the longest bilingual beat caps at `TEXT_MAX_H` 420 and scrolls.
No 844x390 story shot exists in `tools/.cache/smoke_ui` today: this layout is derived from the 1558-wide canvas, verify with T5.

### Elements
| Element (var) | Size and place | Colour tokens | Type | Ornament |
|---|---|---|---|---|
| Backing | full rect | `HUD_BG` (replaces `Color(0.1, 0.05, 0.02)`) | | |
| Painting `_art` / `_old`, `_weather` | full rect, as today | exempt (era art) | | pan / zoom, weather |
| Scroll, the sheet (`bottom`, now a `StoryScroll`) | anchors and offsets **unchanged**: left 40, right -40, bottom -26, top -230, grows up. Content margins 38 left / right (24 roller zone + 14), 14 top / bottom | paper `PAPER_LIGHT` 0.97 from local x 12 to w-12; top and bottom keyline `INK` 4; inner rule `Color(RED, 0.55)` 2 units, 8 in from each keyline, x 30..w-30; plate `Color(RED, 0.22)` offset (4, 4) | | two rollers, see below |
| Roller (drawn, no node) | rod 20 wide centred in the 24-unit zone, from y -10 to h+10; cap 24 x 8 at each end (y -14 and h+6) | rod `HUD_BG`, rim `Color(GOLD, 0.85)` 2; cap `GOLD`, keyline `INK` 2 | | the lacquer ornament of this screen |
| Portrait card (`_pic` inside a `Panel`) | 168 x 168; holder in the row reserves 168 x 124, card placed at y -44 so it overlaps the top edge; picture inset 6, `KEEP_ASPECT_COVERED`; row gap 18 | `UI.box(PAPER_LIGHT, INK, 12, 2, 0)` + shadow `Color(INK, 0.30)` size 1 offset (3, 3) | | none (hidden with its holder when `Fx.tex` is null) |
| Speaker name `_name` | first item of the head row (an `HFlowContainer`, h_separation 14), no wrap | `RED` on `PAPER_LIGHT` (5.4) | `T_H2` 28 Phudu | `UI.misprint(_name)` gold (2, 3): the one misprint |
| Truth badges `_badges` | `HFlowContainer` (was HBox), separation 8; one `Label` per kind, min height 28, pad 10 x 3, leading glyph 20 | see badge table | `T_CAPTION` 18 SemiBold | glyph, section 2a |
| Hint `_hint` | right group of the head row, one line, **beat 0 only** | `INK_SOFT` (6.8) | `T_CAPTION` 18 | |
| Counter `_count` | end of the head row, `custom_minimum_size.x` 64, right aligned | `INK_SOFT` | `T_CAPTION` 18 SemiBold | |
| Text `_text` in `_text_box` | column `SIZE_SHRINK_BEGIN`, width `min(free width, 32 * UI.fs(24))` = 768 / 896 cap, min height 100, max 420; an expanding spacer follows it; `line_separation` 4 | `INK` on `PAPER_LIGHT` (13.1) | `T_BODY_L` 24 (28 on phone); second language stays `[i]` at 85% | |
| Side column | min width 196, separation 12, bottom aligned | | | |
| Pips | top of the side column, right aligned: `UI.pips(_i + 1, total)`, 18-unit coins, gap 4; hidden when total > 9 | `GOLD` filled, `PAPER_SHADE` empty, `INK` keyline | | |
| Next block `_next` (now a Button) | 196 x 56, `UI.button_icon("next", Loc.t("btn_continue"), _advance)`, icon after the label, `focus_mode = FOCUS_NONE` | default block; `UI.primary` when Skip is not red | `T_BODY` SemiBold | side band (pressable) |
| Skip `_skip` | 196 x 56 (was 150 x 52), same callbacks and texts | to battle: `UI.primary` (as today). Otherwise `UI.quiet` | `T_BODY` SemiBold | |
| Ribbon `_ribbon` | top wide, offsets 40 / -40 / 16 unchanged; `UI.lacquer` look at alpha 0.94, pad 12; an HBox, gap 12, top aligned | tag `GOLD_LIGHT` (12.9), recap `PAPER` (14.7) on `HUD_BG` | tag `story_previously` `T_CAPTION` 18 SemiBold; recap `T_BODY` 22, wraps | gold rim only |

Exactly one red block is on screen at any time: Skip when the story leads to a battle ("Vào trận ngay", today's behaviour and
test), otherwise the Next block. High contrast / dyslexia: paper alpha 1.0, no plate offset, no inner rule, no misprint; rollers stay.

### 2a. Truth badges (new shared file `src/ui/truth_badge.gd`, preloaded, no `class_name`)
`static func make(kind: String, text: String) -> Label`. A Label with a pill StyleBoxFlat as its `normal` stylebox (radius 16,
border `INK` 2, content margins 36 left, 12 right, 3 top / bottom) and the glyph painted in the Label's own `draw` signal at
x 10, vertically centred, in the label colour, stroke 2, round joins. Word + shape + colour, so colour never stands alone.

| Kind | Fill / label (ratio) | Glyph in a 20 x 20 box | Why this shape |
|---|---|---|---|
| `true` | `GREEN` / `PAPER_LIGHT` (5.6) | square outline (2,2)-(18,18) with a tick (6,10) (9,13) (14,6) | a stamped record |
| `legend` | `GOLD` / `INK` (6.3) | base line (1,16)-(19,16) and one 270-degree curl, centre (10,10), radius 5 | mây cuộn: told and retold |
| `fiction` | `INDIGO` / `PAPER_LIGHT` (10.0) | brush: handle (15,3)-(9,9) width 3, filled tip (7,9) (11,13) (3,17) | painted by the game's authors |

Texts are today's strings, unchanged: `kind_*`, with the `story_card_badge` prefix when the kind comes from an unlocked card.
The points are `const PackedVector2Array`s; the three styleboxes are cached in a static Dictionary. Codex and album may adopt
the same file later (their specs), which also retires the failing `a8761a` legend colour.

## 3. States and motion
| Moment | Motion on | Reduced motion / `low_fx` |
|---|---|---|
| Enter | Painting fades in 0.9 s (today). Scroll unrolls from the centre: `open` 0 -> 1 in `T_SLOW` 0.32, cubic out; the rollers start touching (a 48-wide rolled scroll) and travel to the ends, paper grows between them; row contents `modulate.a = smoothstep(0.6, 1.0, open)`. Then portrait `UI.enter(card, "rise")` (12 units, 0.18) and ribbon fade + drop 12 in 0.18. All done by 0.5 s | `open = 1` at once; sheet, portrait and ribbon fade in 0.12 s; painting fade 0.12 s; no pan / zoom, no weather |
| Typing | 70 characters per second as today (`_typing`) | whole line shown at once |
| Line complete (idle) | `_next` icon nudges 6 units right and back, 2 cycles of 0.32 s, once. No loop after that | nothing moves; the block is simply there |
| Press | Tap anywhere, Space, Enter, A, or the Next block: first press completes the line (and snaps `open` to 1), second scrolls a capped text, third goes on. Blocks use the doc 00 pressed face. Input is live from frame 0 | same |
| Next beat | text retypes; sheet height follows the text (no tween); pips: the new coin `UI.stamp` without rotation (scale 1.3 -> 1, 0.22, back out) | coin just fills |
| Speaker changes (`who` differs) | portrait card and name fade 0 -> 1 in 0.12 and the card rises 12 units; same speaker: no motion | fade 0.12 only |
| Badge set changes | each new badge scales 1.3 -> 1 in 0.22 (`TRANS_BACK`), rotation stays 0 so the words stay level; same set as the last beat: untouched. No sound (narration is playing) | appears in place |
| Ribbon leaves | `visible = false` at once on beat 1 (the test reads it one frame later) | same |
| Last beat (success) | last pip stamps; the "new card" toast from `main.gd` is the reward cue, nothing is added | same |
| Skip / Esc / B | one press, no confirm; `story_skip_note` toast as today; screen fade 0.18 | same |

No `_process` work is added. Remove the sine on `_next`. Every tween is one-shot, created per event, killed when the next
beat starts and in `_exit_tree`. `_motion` becomes `motion and not ACCESS.reduce_motion()` (`reduce_motion()` already covers `low_fx`).

## 4. Implementation notes
**New `src/ui/story_scroll.gd`** (`extends PanelContainer`, preloaded): `panel` stylebox is a `StyleBoxEmpty` carrying the
content margins above; `var open := 1.0: set` calls `queue_redraw()`; `func unroll(seconds: float) -> void` tweens `open`
with `tween_property`; `func snap() -> void` kills the tween and sets 1. `_draw()` paints, in order: plate, paper, keylines,
inner rules, two rods, four caps (at most 14 `draw_rect` / `draw_style_box` calls) with paper x-range
`centre +/- (size.x / 2 - 12) * open`. Connect `resized` to `queue_redraw`. `var plate: bool` (plate offset, inner rule and
0.97 alpha on / off) is set once in `_ready` from `not (ACCESS.high_contrast() or ACCESS.dyslexia())`.

**`src/ui/story.gd`, functions to change**
- `_ready()`: backing `HUD_BG`; `bottom` is a `StoryScroll` with the same anchors, offsets and `grow_vertical`; build the
  tree: `hb` [portrait holder | `vb` (head row: name, `_badges`, spacer, `_hint`, `_count`; then `_text_box`) | spacer | side
  (pips, `_next`, `_skip`)]. Call `bottom.unroll(0.32)` when `_motion`, else fade. Keep the focus wiring block byte for byte.
- `_add_ribbon()`: lacquer plate and two labels instead of one indigo label on a frame.
- `_show(i)`: speaker-change and badge-change transitions, pips refresh (replace the pips node, one per beat), `_hint.visible = i == 0`,
  primary swap rule. Order of `Save.unlock_codex`, art, mood, voice stays as it is.
- `_show_badges()`: `TruthBadge.make(kind, text)`; still frees and re-adds, still `mouse_filter = PASS`.
- `_process()`: drop the `_next` alpha line; under reduced motion set `visible_characters = _full_chars` in `_show`.
- `_advance()`: call `bottom.snap()` first; start the one-shot nudge when a line completes.
- `KIND_COLORS`: keep the name, keys and order (`beat_kinds()` uses the keys); values become `UI.GREEN`, `UI.GOLD`, `UI.INDIGO`.
- `Weather._draw()` leaves: fill one member `PackedVector2Array` (resized to 4 once) instead of building a new array per leaf.
- Check the bottom overflow seen in `big_story_intro.png`: after `_fit_text` the sheet's bottom edge must stay at 694.

**Must not change** (tests and other screens depend on it)
- `tests/story_badge_tests.gd`: `_show(i)` callable on a bare instance sized after `add_child`; every child of `_badges` is a
  `Label`, exactly one per `beat_kinds()` entry, each inside the screen at 1280 and 1558 wide; `beat_kinds()` result;
  `_ribbon` is null or a Control visible only on beat 0 of an intro, inside the screen, not touching the sheet; the nearest
  `PanelContainer` ancestor of `_name` is the sheet (so do not wrap the name or head row in a PanelContainer / `UI.card`).
- `tests/goals_logic_tests.gd` `t_story_layout`: `_text` is a RichTextLabel whose `.text` can be replaced; `_text_box` is a
  ScrollContainer whose nearest `PanelContainer` ancestor stays inside 1280 x 720 and 1558 x 720 with big text + bilingual +
  5x text, and its v-scroll bar becomes active. Keep `TEXT_MIN_H`, `TEXT_MAX_H`, `_fit_text`, `VC_CHARS_AFTER_SHAPING`.
- `tests/story_skip_tests.gd`: `_skip` is a visible `Button`, `FOCUS_ALL`, text `btn_skip_story` (to battle) or `btn_skip`;
  page `focus_next` resolves to it; `ui_cancel` in `_unhandled_input` skips; `_beats`; skipped cards still unlock.
- `tests/focus_a11y_tests.gd` `test_story_focus`: the page is `FOCUS_ALL` and owns focus after two frames (so `_next` is `FOCUS_NONE`).
- `tests/voice_ui_tests.gd` `test_story_hook`: `voice_ready()` exists; the script survives `new()` + `free()` outside the tree.
- `tests/screen_perf_tests.gd`, `tests/platform_tests.gd`: `story` stays in `Platform.ALWAYS_ACTIVE` (no `platform_idle()`).
- `tests/storyline_tests.gd`, `src/game/briefing.gd`, `src/ui/results.gd`: `story_bridge.gd` API (`previous`, `ribbon`, `next`,
  `OPENERS`) and `story_bridges.json`. **No change to `story_bridge.gd` is needed.**
- `tests/run_boss_tests.gd`, `tests/suggest_tests.gd`, `tools/layout_audit.gd`: route name `story` and the `args` contract
  (`beats`, `episode`, `then`, `results`). `src/ui/listen.gd` uses `SCENERY`, `MOVES`, `MOVE_SECONDS`, `Weather` from this file.
- Strings: beat text, names, `kind_*`, `story_*`, `tap_continue`, `btn_skip*` are untouched. No new string is needed
  (`btn_continue` exists); if one is added it goes in `src/data/ui/story.json` with `vi` and `en` (`tools/check_ui_strings.py`).

**Performance limits**: no shader, no new texture, no `clip_children`, no particles added; at most 14 nodes more than today;
scroll redraws only on resize and during the 0.32 s unroll; badge glyphs redraw only when a badge is created; at most 3
tweens alive; zero allocations per frame in `_process` and in every `_draw` (including the weather fix above).

## 5. Work split
| # | Task | Files | Depends on | Acceptance |
|---|---|---|---|---|
| T1 | Handscroll sheet | new `src/ui/story_scroll.gd`, new `tests/story_scroll_tests.gd` | tokens | Headless: at 1280 and 1558 wide the content rect is inset 38 / 14; `open = 0.5` then `snap()` gives 1.0; `unroll(0.32)` ends at 1.0 with no tween left; with `high_contrast` on, a `plate` flag is false. Shot: two dark rollers with gold caps, paper lighter than the painting, red inner rule parallel to both keylines, nothing drawn past y 716 |
| T2 | Truth badges | new `src/ui/truth_badge.gd`, new `tests/truth_badge_tests.gd` | tokens | Headless: `make()` returns a `Label` for the 3 kinds and for both prefixes in vi and en; fill / label pairs reach 4.5 with `Palette.contrast_ratio`; min height >= 28; three different fills. Shot: the three pills side by side, glyph clear at 844x390, words level |
| T3 | Screen layout | `src/ui/story.gd` (structure), new `tests/story_layout_tests.gd` | T1, T2 | Headless, vi + en, 1280 and 1558, text scale 100 and 115: every existing story test passes; `_next` and `_skip` are >= 56 high and >= 12 apart; portrait card top is above the sheet top and inside the screen; text column width <= `32 * UI.fs(24)`; sheet bottom edge is 694 for the longest bilingual beat with big text. Shot: `vi_story_intro` shows scroll, overlapping portrait, name with gold misprint, coins, one red block |
| T4 | Motion and pacing | `src/ui/story.gd` (after T3, same file), `tests/story_layout_tests.gd` | T3 | Headless: with `reduce_motion` true no Tween is alive two frames after `_ready` except fades <= 0.12 s, `open == 1.0`, and `visible_characters == _full_chars` on the first frame; the source no longer contains `sin(Time.get_ticks_msec`; three `_advance()` calls on a capped beat complete, scroll, then move on. Shot pair `lowfx_story_intro` vs `vi_story_intro`: same layout, no weather |
| T5 | Smoke coverage | `tools/layout_audit.gd` | T3 | Adds story shots at both sizes: `story_ribbon` (ep02 intro beat 0), `story_badge` (a beat with its own `kind`: last outro beat of ep04, plus one with a card badge), `story_long` (longest bilingual beat), and the 844x390 story set that is missing today. `*.smalltargets.txt` stays clean; ribbon and sheet never touch |

T1, T2 and T5's case list can run in parallel; T3 then T4 are sequential because they share `story.gd`.

## 6. The one "wow", and what is left out
**Wow: the handscroll.** Each story opens with two lacquer-and-gold rollers parting from the centre of the screen and paper
spreading between them in a third of a second, the speaker's portrait print rising over its top edge. It is one `_draw` with
fourteen rectangles and one tween, no texture and no shader, and it turns the generic text box into the object the game is
named after: a book of history being opened for the child.

**Deliberately left out**
- Back one line, a text log, auto-advance (the Story Time / listen screen already covers re-reading and hands-free play).
- Any change to which button is red on the way to a battle: the one-press "Vào trận ngay" promise and its test stay.
  Owner question, not a blocker: should red move to "Tiếp tục" so first-time players read the prologue?
- Rounded or circular portrait masks (need a shader or `clip_children`), portraits switching sides, new portrait art.
- Sound on badges or on unroll, punctuation pauses in the typewriter, per-word narration sync.
- Parallax, ink-reveal shaders, new weather, vignette or gradient scrims over the painting (doc 00: no gradients in UI).
- A tap-to-explain popover for badges: the words on the pill already say what the kind means.
- Restyling codex / album kind colours and `UI.kind_badge()`: their own specs; they can import `truth_badge.gd`.
