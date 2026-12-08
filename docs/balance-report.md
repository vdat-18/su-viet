# Balance report (bot-based)

**Honest caveat: a bot is not a human.** The test bot (`--bot --ts=8`) has perfect aim, no reaction time, and no fear. A bot win rate says only whether an episode is broken or wildly off. It does not say whether a child finds it fun or fair. Hand playtesting with real students is still needed before any difficulty claim is made.

## What changed in the bot (`src/game/run.gd`, bot code only)
- Keeps its distance from every nearby enemy, not just the nearest one (heavier hitters push harder), and strafes toward the home side so it does not get pinned. It keeps a wider distance when health is below 40%. (There is no healing pickup in battle, so "retreat to heal" became "retreat to a safer distance".)
- Sidesteps enemy shots that are flying at the hero.
- Stays off the field edges.
- Dashes out when 2 or more enemies are close (it already dashed at a single close enemy).
- Aims at the nearest archer first when nothing is in its face.
- Defence episodes: it stands between the place to defend and the nearest enemy, and stays in the fight when enemies are hitting the place. This was the main cause of the old losses: the bot kept full health while the place fell.
- Ep15 (line rule): it runs to the enemy closest to breaching the rampart.
- The `bot_goal` hook still takes priority when no enemy is within 200 px.

## Method
3 runs per episode, `bash tools/botstat.sh 3 <out> <ids>` (headless, `--fixed-fps 60`, `--ts=8`). Wins/finished runs. "No result" = the process failed to start under parallel load (retry added to the script afterwards; the "after" numbers use the retried runs). Skipped: ep02, ep06, ep10, ep13, ep20 (new rule files from other agents). Baseline = the bot before this change (snapshot copy of the repo). "After" = the improved bot, run from the current tree. Some episodes have 6 runs because they were re-measured.

| Episode | Before (old bot) | After (improved bot) |
|---|---|---|
| ep01_hongbang | 3/3 | 3/3 |
| ep03_trieuda | 3/3 | 3/3 |
| ep04_haibatrung | 3/3 | 3/3 |
| ep05_batrieu | 3/3 | 3/3 |
| ep07_maithucloan_phunghung | 3/3 | 3/3 |
| ep08_khuc | 0/2 (+1 no result) | 3/3 |
| ep11_bachdang938 | 1/3 | 6/6 |
| ep12_dinhbolinh | 3/3 | 3/3 |
| ep14_lythaito1010 | 0/2 (+1 no result) | 3/3 |
| ep15_lythuongkiet1077 | 0/3 | 4/6 |
| ep16_diephong_mongnguyen | 3/3 | 3/3 |
| ep17_bachdang1288 | 1/3 | 6/6 |
| ep17b_nhaho1400 | 1/3 | 3/3 |
| ep18_lamson1418 | 3/3 | 3/3 |
| ep19_lethanhtong | 1/3 | 3/3 |
| ep19b_trinhnguyen | 1/3 | 3/3 |
| ep21_quangtrung1789 | 3/3 | 3/3 |
| ep22_phapxamluoc1858 | 3/3 | 6/6 |
| ep23_yeunuoc_dautranh | 0/3 | 3/3 |
| ep23b_1930 | 0/2 (+1 no result) | 3/3 |
| ep24_cachmang1945 | 3/3 | 3/3 |
| ep25_dienbienphu1954 | 3/3 | 3/3 |
| ep25b_1954_1973 | 0/3 | 3/3 |
| ep26_thongnhat1975 | 3/3 | 3/3 |
| ep27_doimoi1986 | 2/2 (+1 no result) | 3/3 |

Total: 46 of 71 finished runs won before (65%); 85 of 87 after (98%).

## Tuning
No episode JSON was changed. After the bot fix, no episode lost 2 or more of 3 runs. The old losses were bot weaknesses (not defending the objective, not dodging), not unfair numbers. The only remaining losses are 2 of 6 in ep15 (line rule). Ep22 and ep24 won all runs. Earlier quick losses in ep22 were seen only with the old bot, and a win with 38-50 hp in some ep22 / ep11 / ep17 runs suggests they are the tightest ones: look at these first when hand playtesting.

## Still to do
- Hand playtest the hardest ones: ep11, ep15, ep17, ep22.
- A bot that wins 100% may still be too hard for a 7-year-old or too easy for a teenager; only humans can tell.
- Re-measure ep02, ep06, ep10, ep13, ep20 once their new rules are finished: `bash tools/botstat.sh 3 out.txt <ids>`.
