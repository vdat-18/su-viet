# 10 - Thẻ Phúc, Vững vàng / Liều lĩnh, Câu đố (upgrade cards, Steady / Bold, quiz)

Scope: `src/ui/upgrade_panel.gd`, `src/ui/quiz_panel.gd`, new `src/ui/card_face.gd`. `src/game/boons.gd`, `run.gd`, the card
data and every history / quiz text stay untouched. Follows `00-huong-thiet-ke.md` (tokens, recipes, motion); nothing new
is invented here. **Prerequisite:** Layer A tokens and Layer B helpers of 00 section 12 are merged (`PAPER_LIGHT`, `PAPER_SHADE`,
`INK_SOFT`, `GOLD_LIGHT`, `SCRIM`, `card`, `lacquer`, `seal`, `stamp`, `enter`, `heading`, `misprint`, `band`, `quiet`, `tone`,
`icon_tex`). These tasks never edit `ui.gd`. Units are canvas units (720 high); a 844x390 phone gets a 1558x720 canvas.

## 1. Today, and why it falls flat
1. No smoke shot of either modal exists (the smoke set covers routes only); this is read from code plus `vi_review.png` / `c_run.png`.
2. A card is a beige rounded box with a thick coloured border (indigo / gold / red 5-8): rarity is border colour alone, there
   is no picture, no emblem, nothing that says "card". Three text boxes on a black 0.7 dim.
3. Off-token colours (`fbe6b8`, `a3361c`, `4a3268`, `bfe0a8`...), faded text (`Color(INK, 0.7)`), a 14-unit caption, tag chips
   that are small dark pills. Nothing moves: cards pop in, a pick makes the panel vanish with no "you got it".
4. Steady / Bold is two plain 440x150 buttons with four lines of equal-weight text; the reward of Bold is buried in line three.
5. Quiz: raw square portrait beside a sheet, answers are ordinary buttons "A.  text", feedback is an inline coloured word,
   Continue is not primary. It reads as a form, not as Ông Sử asking a child a question.

## 2. Target design

### 2a. Card screen, 1280x720 (desktop: cards 340 wide, gap 24; `Body` VBox separation 14, centred)
```
 SCRIM over the battle
                  ╔══ lacquer plate, h 64 ══════════════╗
                  ║        CHỌN MỘT PHÚC                ║   Phudu 38 PAPER, misprint RED
                  ╚═════════════════════════════════════╝
 ┌──────────────────┐ ┌─◆──────────────◆─┐ ┌─◆──────────────◆─┐
 │┌────────────────┐│ │┌────────────────┐│ │┌───────╱────────┐│  crown 60: flat tag ink, emblem 44
 ││[1]   (flame)   ││ ││[2]  (drum)   ◆ ││ ││[3](flame)╱(wave)◆◆│  [n] key chip, ◆ rarity lozenges
 │└────────────────┘│ │└────────────────┘│ │└─────╱──────────┘│
 │       Lửa        │ │   Trống · Hiếm   │ │Lửa + Sóng · Kết hợp│  meta, caption 18 INK_SOFT
 │   ĐÒN BÉN LỬA    │ │   NHỊP TRỐNG     │ │   LỬA TRÊN SÓNG   │  Phudu 28 RED
 │  Đòn kết liễu... │ │  ...             │ │  ...              │  desc, body 20 INK (rich)
 │                  │ │                  │ │                   │
 │  Nối tiếp: Lửa   │ │                  │ │ Nối tiếp: Lửa, Sóng│  caption 18 SemiBold GREEN
 │ Cơ chế trò chơi  │ │ Cơ chế trò chơi  │ │ Cơ chế trò chơi   │  16 INK_SOFT
 │ [     Chọn     ] │ │ [     Chọn     ] │ │ [     Chọn     ]  │  block 56, node name "Take"
 └──────────────────┘ └─◆──────────────◆─┘ └─◆──────────────◆─┘  min 340 x 380
                       [ ↻ Đổi thẻ (còn 1) ]                      block 320 x 56
```
At 844x390 (`touchy` or window height < 500): same anatomy, `_big = 1.3`, cards **390** wide (3 x 390 + 2 x 24 = 1218 <= 1280),
min height 0 (content decides), no key chips, whole row centred in the 1558 canvas. `Body` must stay <= 1280 x 720.

| Element | Size | Colour tokens | Type | Ornament / rule |
|---|---|---|---|---|
| Scrim | full rect | `SCRIM` (replaces `Color(0.05, 0.03, 0.01, 0.7)`) | | |
| Title plate | min 520 x 64, centred | `UI.lacquer()`; label `PAPER` | `T_H1` Phudu 38 | `UI.misprint(label, RED)`; no outline any more |
| Card frame | 340 / 390 wide, pad 14, radius 12 | fill `PAPER_LIGHT`, keyline `INK` 2, plate shadow (3, 3) 0.30: `INDIGO` common, `RED` rare / duo | | from `CardFace.frame(rarity)` |
| Rare frame | drawn in card `_draw` | inner rule `GOLD` 3 at inset 6, radius 8; 4 corner lozenges 10 `GOLD` + `INK` keyline | | the sheet's lozenge motif, one size down |
| Duo frame | as rare | inner rule `RED` 3, lozenges `GOLD` | | crown split in two inks |
| Crown | h 60 (44 when tight), radius 8, `INK` 2 | fill by tag: lua `RED`, song `INDIGO`, trong `GOLD`, bong `HUD_BG`, stat card `PAPER_SHADE`; duo = two fills split by a diagonal `INK` 2 line | | emblem 44 (32 tight) centred; duo: one in each half |
| Emblem | 44 | motif `PAPER_LIGHT` on `RED` / `INDIGO` / `HUD_BG`, `INK` on `GOLD` / `PAPER_SHADE`; keyline `INK` 2 (`GOLD` on `HUD_BG`) | | flat polygon, at most one cut line |
| Key chip | 28 square, radius 8, crown top-left | `HUD_BG`, rim `GOLD` 2, digit `PAPER` | SemiBold 18 | keyboard / gamepad only (`not touchy`) |
| Rarity mark | lozenge 16, crown top-right | `GOLD` + `INK` 2 | | 0 common, 1 rare, 2 duo: shape, not colour |
| Meta line | 1-2 lines, centred | `INK_SOFT` | `T_CAPTION` 18 | `_bi(tag)` joined " + ", then " · " + `boon_rare` / `boon_duo` |
| Name / other name | centred | `RED` / `INK_SOFT` | `T_H2` 28 / caption 18 | `UI.heading`; other-language line only when bilingual |
| Desc | fills width | `INK` | `UI.rich`, `_fs(20)` (26 on phones) | unchanged text: `Loc.both(u["desc"])` |
| Feeds / mechanic | centred | `GREEN` / `INK_SOFT` | 18 SemiBold / 16 | 14 -> 16, 17 -> 18 (floors) |
| Take | full width x 56 | default carved block | SemiBold 22 | not primary: three reds would break "one primary" |
| Reroll | 320 x 56 | default block; disabled recipe at 0 | 22 | icon `UI.icon_tex("replay", 28)` |

Emblems (unit square, baked once as static `PackedVector2Array`): **flame** teardrop with a tongue cut; **wave** two rows of
three scallops (sóng nước); **drum** Đông Sơn sun, 12 rays, centre dot; **shadow** crescent; **blade** spear leaf on a shaft;
**wind** one cloud curl; `heart`, `coin`, `stake` reuse the points of `UI._icon_parts()` in the single motif colour.
`CardFace.emblems_of(u)`: tags (1-2) when present; else `heal` / `add.maxhp` / `add.regen` -> heart; `mul.speed` / `mul.dash_cd`
-> wind; `mul.merit_mul` -> coin; `stakes` / `add.stake_cap` / `mul.stake_dmg` / `add.prep_bonus` / `mul.stuck_bonus` -> stake;
`mul.dmg` / `mul.melee_r` / `add.multishot` / `add.pierce` -> blade; anything else -> drum. Unknown keys never crash (tests pass
cards with only `id`, `name`, `desc`).

### 2b. Steady / Bold (second step, same `Body`)
```
              ╔══ ĐỢT TỚI ĐÁNH THẾ NÀO? ══╗                      lacquer plate as 2a
   ┌──────── WASH_JADE ────────┐   ┌──────── WASH_RED ─────────┐
   │        (shield 40)        │   │        (flame 40)         │   emblem top centre, inset 12
   │ Vững vàng                 │   │ Liều lĩnh                 │   button text unchanged, SemiBold
   │ Đợt địch như thường       │   │ Địch đông hơn khoảng 40%  │   _fs(22) INK, wrapped
   │                           │   │ Qua được đợt: +12 công... │
   └──────── 440 x 190 ────────┘   └──────── 440 x 190 ────────┘   gap 24; `_risk` holds only these 2 Buttons
     Steady / The usual wave         Bold / About 40% more...      bilingual caption row, _fs(18) PAPER
```
`UI.tone(b, "jade")` / `UI.tone(b, "red")`; label `INK`; the emblem is a child of the button (`MOUSE_FILTER_IGNORE`) and the
button's own stylebox copies get `content_margin_top + 52`. Steady keeps the first focus. Phone: identical, fonts x 1.3.
The bilingual captions sit on the scrim: `PAPER` with ink outline 6 (today's 17 becomes 18).

### 2c. Quiz, 1280x720 (sheet 980 wide, centred; one `UI.panel()` sheet, no nested sheet)
```
 SCRIM
 ╔═ sheet (L1) ═══════════════════════════════════════════════════════════════╗
 ║ ┌─────────┐  CÂU HỎI CỦA ÔNG SỬ                       H2 28 RED            ║
 ║ │ portrait│  ▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚▚ fret band 16 RED                      ║
 ║ │ 178x178 │ ◁┌───────────────────────────────────────┬──────────────┐      ║  prompt = UI.card, tail
 ║ │ in card │  │ Ai đã cho đóng cọc trên sông Bạch Đằng?│ [♪ Nghe đọc] │      ║  points at the portrait
 ║ └─────────┘  │ Who had the stakes planted...?         │ ☐ Tự động đọc│      ║  T_H3 24 INK
 ║   190x190    └───────────────────────────────────────┴──────────────┘      ║
 ║              [(A) Ngô Quyền / Ngo Quyen                              ]      ║  option block h 64
 ║              [(B) ...                                                ]      ║  chip 40 GOLD_LIGHT
 ║              [(C) ...                                                ]      ║  gap 10
 ║              [(D) ...                                                ]      ║
 ║              ( lantern  Gợi ý )                                             ║  UI.quiet, 56 high
 ║              ┌ ● Chính xác!  explanation ... ────────────────────────┐      ║  feedback card (after)
 ║              └───────────────────────────────────────────────────────┘      ║
 ║                                                      [  Tiếp tục  ]         ║  UI.primary, 240 x 56
 ╚═════════════════════════════════════════════════════════════════════════════╝
```
844x390 (`compact`): sheet 1200 wide, portrait card 110 (picture 98), `_big = 1.3`, **no fret band** (height), prompt card and
options the same; the options scroll inside `_scroll`, Continue stays outside it as today.

| Element | Size | Colour tokens | Type | Ornament / rule |
|---|---|---|---|---|
| Portrait card | 190 / 110 square, pad 6 | `box(PAPER_LIGHT, INK, 12, 2, 6)` + `INDIGO` plate (3, 3) 0.30 | | picture `p_<npc>` unchanged |
| Title | one line | `RED` | `T_H2` via `UI.heading` | `UI.band("fret", RED, 16)`; skipped when compact or `low_fx` |
| Prompt card | fills column | `UI.card(qrow, "indigo")` | question `_fs(24)` `INK` | tail: 14 x 22 triangle, `PAPER_LIGHT` fill, two `INK` 2 edges, at card left, 28 from its top |
| Option | min h 64, full width | default block; left content margin + 52 | SemiBold `BASE_FONT` | text = the choice only (no "A.  " prefix) |
| Letter chip | 40 round, 12 from the left, child of the button | `GOLD_LIGHT`, `INK` 2; letter `INK` | SemiBold 22 | `MOUSE_FILTER_IGNORE`; hinted-away option: chip `PAPER`, letter `INK_SOFT`, no `modulate.a` |
| Hint | 160 x 56 | `UI.quiet` | 22 | icon `lantern` 28 |
| Right / chosen wrong | as today | `UI.box(Pal.pale(...), Pal.pick("ok" / "bad", GREEN / RED), 14, 4, 16)` + left margin 52 | "✔ " / "✘ " prefix kept | pale literals stay behind `Pal.pale` (palette test) |
| Feedback card | fills column, pad 14 | `box(PAPER_LIGHT, Pal.pick(role, GREEN / RED), 12, 3, 14)`, no shadow | `_fb` rich `_fs(21)` | leading `UI.mark("ok" / "bad", 32)`; head word bold in `Pal.pick` colour |
| Continue | 240 x 56, right-aligned | `UI.primary` | SemiBold 22 | the modal's one red action |
| Confidence step | as today | star buttons default; Skip / Stop asking `UI.quiet` | | `UI.stars(n, 20)` drawn left of each star label (child, ignore mouse) |

## 3. States and motion (durations and easings are the 00 tokens)
| Moment | Normal | Reduced motion / `low_fx` |
|---|---|---|
| Cards enter | plate fades 0.18; each card `UI.enter(card, "rise", i * 0.03)`: rise 16, scale 0.92 -> 1, fade, `T_SLOW` | cards fade in 0.12, no stagger |
| Card idle | nothing moves | same |
| Card focus / hover (its Take has focus or the mouse is over the card) | frame swaps to the keyline `RED` 4 variant, card lifts 6 (`offset_transform`, `T_FAST`) | frame swap only |
| Take pressed | block press as theme; `picked` / risk step fire in the same frame | same |
| **Chosen (the wow)** | a ghost of the card stays 0.67 s over the resuming battle: `UI.seal(boon_taken, 96, RED)` stamps on it (scale 1.6 -> 1, -12 -> -4 degrees, 0.22 s, `Sfx.play("stake", 0.6, 1.2)`), holds, then rises 16 and fades 0.22 s | ghost with the seal already in place, hold 0.3 s, fade 0.12 |
| Reroll | new cards enter as above (old ones are freed at once, as today) | fade 0.12 |
| Risk step enter | title plate text swaps; the two blocks `UI.enter(b, "rise", i * 0.03)` | fade 0.12 |
| Quiz enter | sheet `UI.enter(pn, "rise")`; options stagger 0.03 x 4 | sheet fades 0.12 |
| Option press | block press; no extra sound (`good` / `bad` at 0.7 is the feedback) | same |
| Right answer | the right option's letter chip pops (scale 1.4 -> 1, `TRANS_BACK`, 0.22 s); portrait card tilts -3 -> 0 degrees once; feedback card `UI.enter(..., "rise")` | chip and card appear in place |
| Wrong answer | no shake, no red flash: the **right** option's chip pops so the eye lands on the answer; feedback card enters | in place |
| Continue | appears with the feedback, takes the focus (as today) | same |

Input stays live from frame 0 on every button; only the existing 500 ms accept-key guard remains. No loops, no `_process` work
beyond what exists. High contrast / dyslexia: no misprint, no band, no corner lozenges; rarity word and lozenge count stay.

## 4. Implementation notes
**New `src/ui/card_face.gd`** (`class_name CardFace`, static only, no state but caches):
- `frame(rarity: String, selected := false) -> StyleBoxFlat`: cached in a static Dictionary (6 objects). Same content margins
  (14) for every variant, so a swap is paint only.
- `crown(u: Dictionary, key_digit: int, h: float) -> Control`: one Control, everything (fill, split, emblems, key chip,
  lozenges) drawn in its `draw` callback; `custom_minimum_size = Vector2(0, h)`; `MOUSE_FILTER_IGNORE`.
- `decorate(card: PanelContainer, rarity: String)`: connects the card's `draw` to the inner rule and corner lozenges.
- `emblems_of(u) -> PackedStringArray`, `tag_ink(tag) -> Color`, `draw_emblem(ci, kind, rect, fill, line)`.

**`upgrade_panel.gd`** - change `_ready` (scrim token, lacquer title, separation 24 between cards), `_card` (rebuild to the
anatomy in 2a; drop `TAG_COLORS` and every `Color("...")` literal), `_fill` (enter animation), `_show_risk` (2b), `_done`
(spawn the ghost before `picked.emit`). Add `_farewell(card)`, `_tight()`, `_lift(card, on)`.
- Ghost: a full-rect `Control` named `Farewell`, `MOUSE_FILTER_IGNORE`, same `z_index` as the panel, added to `get_parent()`;
  the chosen card is reparented into it at its global rect; all its descendants get mouse ignore and `FOCUS_NONE`; the ghost
  frees itself when its tween ends. Only when `_done` is reached through `_take` / `risk_pick` and the panel is in the tree
  (bots emit `picked` directly and get none). With `ask_risk` the ghost plays at `_take`, above the risk step.
- Tap anywhere on a card = Take, but only once `_guard_until == 0` (a thumb still on the dash button must not pick a card);
  the Take button itself behaves exactly as today.
- Height guard `_tight()`: true when `Loc.bilingual` and `UI.fs(_fs(20)) >= 26`; then crown 44, emblem 32, card separation 6,
  title `T_H2` 28. If `Body` still overflows in the new bilingual test, drop the desktop card min height first; never hide text.
- New strings in `src/data/ui/boons.json`: `boon_rare` {"vi": "Hiếm", "en": "Rare"}, `boon_taken` {"vi": "Đã chọn", "en":
  "Chosen"}; run `tools/check_ui_strings.py`. The seal stacks both languages in bilingual mode.

**`quiz_panel.gd`** - change `_ready` (scrim, portrait card, title + band, prompt card + tail, option rows with chips, quiet
hint, primary Continue right-aligned, feedback wrapper), `_pick` (chip pop, tilt, `#3f6b3a` literal -> `UI.GREEN.to_html(false)`),
`_use_hint` (no `modulate.a`), `_process` (scroll to the **wrapper**: `_fb_card.position.y`), `_build_confidence` (quiet + stars).
- Option styleboxes: duplicate the five button states once per panel (shared by all options) with `content_margin_left + 52`.
- `_pass_drags(vb)` must still run after every child exists; chips, tail and marks are `MOUSE_FILTER_IGNORE`.
- `speaker_icon`, `choice_order`, `vo_path`, `has_vo`, `text`, `text_cfw` keep name, signature and result.

**Must not change (asserted by tests or callers)**
- `tests/boon_logic_tests.gd` (`test_module`, `test_panel`, `test_panel_keys`, `test_panel_phone`): properties `choices`,
  `owned_tags`, `opening`, `rerolls`, `reroll_cb`, `touchy`; VBox named `Body` inside the viewport (vi / en, 844x390 and
  1280x720, text 100 / 130) before and after `_reroll()`; a focus owner after reroll; no focus and no pick during the first
  500 ms; then the focus owner is a `Button` named `Take`; key 2 on release emits `picked` once, synchronously; phone `Body`
  <= 1280 x 720 for every triple of cards.
- `tests/pad_reach_tests.gd` (`test_upgrades`, `test_quiz`, `test_quiz_confidence`): cards with only `id` / `name` / `desc`;
  cancel takes nothing; `ui_down` from a Take reaches `_reroll_btn`; focus survives a reroll; right + accept takes `c1`
  (so Take buttons stay the only focusable nodes in a card, in one row, reroll below). Quiz: accept in the first 500 ms does
  not answer; cancel cannot leave before an answer; first focus is an answer; `ui_down` moves inside the panel; `_next` has
  the focus after an answer; accept or cancel then emits `closed` once.
- `tests/risk_choice_tests.gd`: `ask_risk`, `bold_merit`, `bold`, `_take()`, `risk_pick()`, `_guard_until`; `_risk` is built
  synchronously and holds **exactly two `Button` children** (typed loop), each `custom_minimum_size.y >= 56`, `FOCUS_ALL`,
  no "{" in the text; steady has the focus after the guard; `Body` fits at 844x390, text 130, vi / en.
- `tests/quiz_phone_tests.gd`: members `_panel`, `_scroll`, `_next`, `_body`, `_fb`, `_buttons` (`[index, Button]`), `_big`
  (`max(1, 130 / text_scale)` on touch, else 1); panel inside the canvas before and after the answer; options >= 56 high with
  `MOUSE_FILTER_PASS`; Continue visible, inside, >= 56; the top of `_fb` inside the scroll view after `_pick`.
- `tests/confidence_tests.gd`: `_conf_box`, `_rate(n)`, `_pick(i)`, option visibility, `_fb` is a `RichTextLabel` whose text
  contains `cfw_surprise`. `tests/palette_tests.gd` (`test_quiz_colours`): after `_pick` the right and the chosen option
  return a `StyleBoxFlat` for `"disabled"` whose `border_color` is `UI.GREEN` / `UI.RED` or `Palette.color("ok" / "bad")`.
- Callers: `run.gd` 3674-3725 (`question`, `title_key`, `npc`, `answered`, `closed`, `_pick`; `picked`, `bold`),
  `boons.gd` `decorate_panel`, `daily.gd`, `review.gd`, `kidstory.gd`, `mute_button.gd`, `settings.gd`, `tools/gen_quiz_vo.py`.

**Performance limits**: no shader, no particles, no new texture, no `_process` additions. Per card at most 12 nodes (today
10-16: the chip row goes). All drawing in `draw` callbacks that run on resize only; emblem points are static and scaled into
a cached array per size. At most 4 tweens alive at once, all finished within 0.7 s so `Platform.pace` returns to idle.
Styleboxes come from caches: opening the panel ten times allocates no new StyleBox after the first.

## 5. Work split
| # | Task | Files | Headless check | In a web screenshot |
|---|---|---|---|---|
| 1 | Card face kit | new `src/ui/card_face.gd`, new `tests/card_face_tests.gd` | every card of `boons.json` and `upgrades.json` maps to 1-2 known emblems; `frame()` returns the same object twice; all variants share content margins; crown fill vs motif contrast >= 3 via `Palette.contrast_ratio`; no `Color("` literal in the file | (through task 2) common, rare and duo tell apart in greyscale |
| 2 | Card screen and Steady / Bold | `src/ui/upgrade_panel.gd`, `src/data/ui/boons.json`, new `tests/upgrade_look_tests.gd` | the four existing suites pass untouched; new: `Body` fits in **bilingual** at both sizes and text 100 / 130; one `Button` per card; with `reduce_motion` every card has scale 1 and alpha 1 after 0.2 s; `Farewell` exists right after a pick and is freed within 1 s; none when a bot emits `picked` | three paper cards on the dimmed battle, crowns in four inks, gold rule on the rare card, no beige-on-beige; phone: `Chọn` and the description readable, nothing clipped at the bottom |
| 3 | Quiz | `src/ui/quiz_panel.gd`, new `tests/quiz_look_tests.gd` | the four existing suites pass untouched; new: one chip per option and no "A." in the text; `_next` normal face is `UI.RED`; the feedback wrapper contains `_fb` and is scrolled into view; bilingual phone case fits | portrait in its card with the tail pointing at it, round letters, one red Continue; after a wrong answer the right row is green with a tick and the explanation card is fully visible |
| 4 | Shots (after 2 and 3; shared file, run serially) | `tools/smoke_ui_driver.gd` | adds pseudo-cases `panel_cards`, `panel_risk`, `panel_quiz`, `panel_quiz_done` that mount the panels over a short run; `smalltargets` stays clean | these four PNGs exist for `vi`, `en`, `bi`, `lowfx` at both sizes |

Tasks 1 and 3 can start together; 2 needs 1. All checks run with `--headless`; nobody opens a window.

## 6. The wow, and what is left out
**The wow: the seal on the chosen card.** The card you take is stamped "Đã chọn" (Phudu, no `to_upper`) with a red seal and a woodblock thunk, then
lifts away while the next wave is already starting. It is the one earned-mark idiom of the whole game (triện son), it costs
one reparent, one seal and one tween, and it never delays play.

Left out on purpose: card flip or 3D tilt (needs a back face and blocks input); glow, shine sweeps or particles on rare cards
(00 rule 5); a picture per card (no generated art; the emblem carries it); a styled first line inside the Steady / Bold
buttons (the text must stay one Button string for the tests and the hint system); a seal for right / wrong (red would read as
"wrong" to a child and collide with the colour-blind palettes); question progress pips (the panel does not know the count;
`review.gd` keeps its own counter); a timer or streak flame (no time pressure for a 9-year-old); a tap-to-pick on the risk
ghost; any change to `speaker_icon`, the read-aloud flow, card numbers or history text.
