# In tranh Dong Ho (Dong Ho woodblock printing) - research notes

Status: AI draft, "Ban nhap, can giao vien / nghe nhan kiem tra". Route `in_tranh_dong_ho`, UI prefix `itd__`, hub group "folk", hub key `itd__btn`.
Files: `src/core/in_tranh_dong_ho.gd`, `src/ui/in_tranh_dong_ho.gd`, `src/data/in_tranh_dong_ho.json`, `src/data/ui/in_tranh_dong_ho.json`, `tests/in_tranh_dong_ho_tests.gd`.

## What the game claims (and how it is labelled)
- Craft = prints made from carved wooden blocks, one block for the outline and several for colours. Sources found: UNESCO ICH item 01737 (ich.unesco.org/en/RL/01737, "colourful prints made from carved wooden blocks"); VietnamNet English piece "Dong Ho painting, art of daily life" (outline block plus colour blocks). Confidence medium-high for "outline block + colour blocks".
- Recognition: UNESCO List of ICH in Need of Urgent Safeguarding, inscribed Dec 2025 (UNESCO page and Vietnamnews / baochinhphu reports agree). Not shown as a date on screen. The national-list year is not given because sources disagree (2012 vs 2013).
- Origin: "said to be about 500 years old" appears in news sources only; the game says "centuries old, no exact start date" and labels it `tradition`, medium confidence. No exact date shown.
- Materials: one source (VOH) says paper coated with diep shell paste; the other search did not confirm it, so there is NO dye / material list on screen. Only the safe set is shown: carved wooden blocks, paper, hand-made colours. Second-source gap: diep shell paper, plant / mineral colours, which wood.
- Print order: PURELY A GAME RULE, not history: black outline block first, then colours lighter before darker (yellow, green, red, blue; every design follows it, tested). No source found states the real order; one reviewer recalled that craftspeople may print the colour blocks first and the outline last, unverified. Screens and wrong-pick messages say "game rule". Teacher / craftsperson to confirm; if the real order differs the rule should be changed.

## Designs (all original silhouettes, no real print copied) and culture cards
All five cards are labelled `tradition` (Mice wedding: `disputed`), confidence `low`, and list search-lead sources that were NOT read line by line. Each needs a second source and a craftsperson's check.
- ga (Rooster): "rooster as a sign of a new day / luck" is a common reading, not verified. 
- lon_am_duong (Yin-yang pig): the swirl is "usually read" as yin-yang balance; explanations differ.
- dam_cuoi_chuot (Mice wedding): satire phrased cautiously ("one reading ... gentle, humorous comment on gifts and power; nobody can say for sure what the makers meant"). Label `disputed`; the screen adds "This is one reading, not a settled conclusion".
- vinh_hoa_phu_quy (Honour and wealth): wishing prints are a Dong Ho group; the child / fish / flower composition is the game's own. The real "Vinh hoa" / "Phu quy" iconography was NOT checked, so the card does not describe it.
- tet (Tet print): "often mentioned as Tet home decoration"; peach branch, banh chung, kumquat are the game's own picture.

## Game design numbers (not history)
- Ink: 8 x 6 cells; coverage = cells wiped; overlap = repeat passes; ink_score = coverage * (1 - 0.25 * overlap).
- Registration: pendulum offset, perfect within 1.2 units, 0 at 14 units; later layers swing faster; slow mode x1.8 (Save `itd_slow`).
- Layer quality = mean(ink, registration); stars at 35 / 65 / 85 %; rank ladder by share of all stars (apprentice, assistant printer, printer, master printer). "Master printer" (tho ca) is a game rank, not an official title.
- Daily commission: `day_number(y,m,d) + 3` modulo the number of designs, one design per day, full cycle covers every design.
- Accessibility: layers differ by hatch pattern (solid / dots / horizontal / diagonal / cross-hatch) on the block chips, the ink pad, the print and the exported image; ink strokes batched into one redraw per frame; `platform_idle()` is false only in the swing stage; keyboard arrows wipe ink, Enter / Space press.

## What a teacher or craftsperson must check
1. The real printing order and the materials (second source).
2. Every culture card reading (all low confidence).
3. Rank names and the wording about national heritage (no year given).
4. That the silhouettes are acceptable as "inspired by the genre" and treat the heritage respectfully.

## Review fixes (round 27)
- Colour order data made monotone (lighter to darker); wrong-pick text labelled "game rule".
- Fast drags fill the cells between pointer events; pressing needs 60% ink coverage; swing starts away from alignment; colour blocks are scored against the key block's landing offset; double-tap lock 0.5 s on page rebuilds; board min height 200 for 844x390; cached key lines and dot hatch.
