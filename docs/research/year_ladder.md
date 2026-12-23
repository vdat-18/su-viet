# Year Ladder (route year_ladder, key prefix yld_)

AI draft, needs a teacher's review. No new historical facts were added: every year is read at run time from the game's own data. No web search was needed.

## Sources of the years
- `src/data/guess_year.json`, entries with `label: "true"`, no `year_to` (exact year): 66 ids, prefix `g:` in `src/core/year_ladder.gd` IDS.
- `src/data/today.json`, entry `hocitadel_2011` with `kind: "true"`: prefix `t:`.
- Disputed, approximate or range entries (label `disputed`, or `year_to`) are never used. tests/year_ladder_tests.gd `test_sources` fails if an id stops being an exact true entry.
- Those files carry their own sources and confidence (see docs/research for the episodes and today.md). Confidence here = that of the source entry (true).

## What is new
Only the short event names (`yld_e_<id>` in `src/data/ui/year_ladder.json`), each a shortened restatement of the question text of the same source entry. Names contain no year, so they do not give the answer away.

## Difficulty tiers (gap between the two years)
Rung 1: 600+ years; 2: 400-600; 3: 300-400; 4: 200-300; 5: 150-200; 6: 100-150; 7: 70-100; 8: 45-70; 9: 25-45; 10: 12-25; 11: 5-12; 12: 1-5. A wrong answer drops one rung (floor 1); 12 right climbs reach the summit. Pairs never repeat in a climb; the same event is not shown twice in a row; the seed fixes the whole sequence.

## Difference from similar screens
`guess_year` asks for an exact year on a timeline; `yearline` is a browsable scrubber; `world_time` order mode compares Vietnamese and world events with no ladder or gap tiers. Year Ladder is a two-choice "which first" ladder whose difficulty is the year gap.
