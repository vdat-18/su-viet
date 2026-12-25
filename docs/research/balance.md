# Balance matrix (bot measurement, 2026-12-25)

## Reproduce
`REF=f659d33 bash tools/balance_matrix.sh` (all 38 episodes, Easy and Normal 3 runs each, the five flagship battles also on Hard: 243 runs). Drop `REF` to measure the working tree. Pass episode ids to measure a few; `RUNS=10` to check a suspicious cell. Raw rows: `tools/.cache/balance/runs.csv`; summary: `table.md` beside it. No game file is edited and each run uses a throwaway save.

State measured: **commit f659d33 (round 37: shield bearer, charger, chosen skill goals)**, exported with `git archive`, so uncommitted edits are excluded. Compared with 4b4e3fd (round 36), measured again the same day with the same script.

## Bot limits (read first)
- A bot is not a player. It aims perfectly, reacts at once, does not read and is not afraid. A win rate only shows that an episode is broken or wildly off; it says nothing about fun or difficulty for a child.
- Fresh save: bow only, no permanent upgrades, no weapon choice, always the first upgrade card. No briefing or coach.
- It plays most episode rules and objectives poorly or not at all, so losses of a place or convoy may be the bot's fault.
- It does not try to get behind a shield bearer or step off a charger's line.
- Three runs per cell is very few. Runs are **not exactly repeatable** even with fixed seeds (the game uses wall-clock time in places). A second Normal batch gave ep11 27-32% damage (first: 9-49%) and ep22 52-102% (first: 32-70%).
- "Damage taken" is every health loss of the hero added up, healing not subtracted, as % of max health (Easy max is 140). The defended place's health is not in it.
- `--ts=4` speeds the game up 4x with a fixed 60 fps, so one step is about 0.067 game seconds.
- Times are battle seconds, without story or menus.

## What changed since round 36
| All episodes | 4b4e3fd, first report | 4b4e3fd, run again | f659d33 |
|---|---|---|---|
| Easy won | 112/114 | 110/113 | 113/113 |
| Normal won | 113/114 | 111/114 | 112/114 |
| Hard won | 13/15 | 15/15 | 12/15 |
| Median time E / N / H (s) | 128 / 108 / 171 | 124 / 110 / 174 | 132 / 114 / 196 |
| Median damage E / N / H | 3 / 9 / 19% | 0 / 9 / 5% | 3 / 9 / 19% |

- **No clear overall change.** The two measurements of the same old commit differ from each other about as much as the new commit differs from them.
- Episode by episode (f659d33 minus the old commit run again), the median change is -3 s (Easy), +3.5 s (Normal), -2 s (Hard) and 0 points of damage.
- The new soldiers do appear and act: 89 charger lunges in 58 of 243 runs, and 342 guard breaks in 219 runs (by special, finisher, dash strike or rear hit). The old commit has none.
- ep16 Hard looked worse in 3 runs (0/3 against 3/3; the place fell each time). With 10 runs it is **9/10 on both commits**, so that was chance. Median damage there was 22% against 16%, a small difference that 10 runs cannot confirm.
- ep22 with 10 runs is the same on both: Easy 57%, Normal 70% damage, all won.
- Round 37 also changed other things (skill goals, objectives), so this comparison cannot separate the two new soldiers from the rest.

## Results
Measured: commit f659d33, 3 runs, ts=4

Cell: wins/finished, median battle seconds, median damage taken as % of max health.

| Episode | Easy | Normal | Hard |
|---|---|---|---|
| ep00_tiensu_dongson | 3/3, 136 s, 0% | 2/3, 115 s, 0% | - |
| ep01_hongbang | 3/3, 68 s, 8% | 3/3, 72 s, 0% | - |
| ep02_aduongvuong | 3/3, 138 s, 2% | 2/3, 116 s, 9% | - |
| ep03_trieuda | 3/3, 120 s, 0% | 3/3, 111 s, 9% | - |
| ep04_haibatrung | 3/3, 161 s, 0% | 3/3, 124 s, 8% | - |
| ep04b_champa | 3/3, 146 s, 4% | 3/3, 125 s, 18% | - |
| ep04c_phunam_oceo | 3/3, 143 s, 4% | 3/3, 145 s, 0% | - |
| ep05_batrieu | 3/3, 208 s, 0% | 3/3, 163 s, 0% | - |
| ep06_lynamde | 3/3, 98 s, 11% | 3/3, 106 s, 9% | - |
| ep07_maithucloan_phunghung | 3/3, 59 s, 0% | 3/3, 53 s, 9% | - |
| ep08_khuc | 3/3, 134 s, 0% | 3/3, 98 s, 0% | - |
| ep10_duongdinhnghe931 | 3/3, 142 s, 0% | 3/3, 129 s, 9% | - |
| ep11_bachdang938 | 3/3, 226 s, 14% | 3/3, 220 s, 36% | 3/3, 218 s, 45% |
| ep12_dinhbolinh | 3/3, 156 s, 0% | 3/3, 129 s, 9% | - |
| ep13_lehoan981 | 3/3, 111 s, 8% | 3/3, 114 s, 36% | - |
| ep14_lythaito1010 | 3/3, 93 s, 4% | 3/3, 82 s, 7% | - |
| ep15_lythuongkiet1077 | 3/3, 43 s, 3% | 3/3, 44 s, 8% | - |
| ep16_diephong_mongnguyen | 3/3, 166 s, 3% | 3/3, 141 s, 10% | 0/3, 151 s, 19% |
| ep17_bachdang1288 | 3/3, 209 s, 12% | 3/3, 229 s, 38% | 3/3, 244 s, 54% |
| ep17b_nhaho1400 | 3/3, 159 s, 3% | 3/3, 139 s, 10% | - |
| ep18_lamson1418 | 3/3, 132 s, 0% | 3/3, 158 s, 0% | 3/3, 172 s, 11% |
| ep19_lethanhtong | 3/3, 133 s, 0% | 3/3, 109 s, 0% | - |
| ep19b_trinhnguyen | 3/3, 119 s, 4% | 3/3, 129 s, 5% | - |
| ep19c_namtien | 3/3, 157 s, 4% | 3/3, 130 s, 0% | - |
| ep20_taysonraygam | 3/3, 152 s, 0% | 3/3, 131 s, 9% | - |
| ep21_quangtrung1789 | 3/3, 107 s, 0% | 3/3, 139 s, 9% | 3/3, 196 s, 0% |
| ep21b_nhanguyen1802 | 2/2, 144 s, 2% (+1 no result) | 3/3, 110 s, 14% | - |
| ep22_phapxamluoc1858 | 3/3, 83 s, 41% | 3/3, 93 s, 110% | - |
| ep23_yeunuoc_dautranh | 3/3, 122 s, 5% | 3/3, 90 s, 0% | - |
| ep23a_yenthe | 3/3, 90 s, 3% | 3/3, 79 s, 24% | - |
| ep23b_1930 | 3/3, 117 s, 3% | 3/3, 101 s, 0% | - |
| ep24_cachmang1945 | 3/3, 36 s, 0% | 3/3, 45 s, 7% | - |
| ep24b_khangchien1946 | 3/3, 47 s, 4% | 3/3, 45 s, 21% | - |
| ep25_dienbienphu1954 | 3/3, 215 s, 0% | 3/3, 150 s, 0% | - |
| ep25b_1954_1973 | 3/3, 66 s, 3% | 3/3, 59 s, 0% | - |
| ep26_thongnhat1975 | 3/3, 87 s, 0% | 3/3, 61 s, 9% | - |
| ep26b_1976_1989 | 3/3, 112 s, 0% | 3/3, 97 s, 12% | - |
| ep27_doimoi1986 | 3/3, 149 s, 4% | 3/3, 121 s, 18% | - |

- easy: 113/113 won, median of episode medians 132 s, 3% damage
- normal: 112/114 won, median of episode medians 114 s, 9% damage
- hard: 12/15 won, median of episode medians 196 s, 19% damage
- runs with script errors: 0; runs without a result: 1

The run without a result (ep21b Easy, seed 3) reached the frame limit without finishing and printed no script error; the re-run of the old commit also had one (ep19 Easy).

## Outliers and suggested data changes
None applied, and the new soldiers give no reason for a data change. Confirm by hand playtest first; change one thing, then run the script again.

| Outlier | Evidence | Concrete change |
|---|---|---|
| ep22 | highest damage: 57% Easy, 70% Normal over 10 runs (3-run medians reached 110%) | ep22 `mode.waves[2].archer` 3 -> 2 |
| ep16 Hard | 9/10 won; the loss was the place falling | watch only |
| ep17, ep11 | longest at 209-244 s; Normal damage 38% and 36% | `bosses.json` ep11 `hp` 2200 -> 2000, ep17 2400 -> 2200 |
| ep13 | 36% damage on Normal (Easy 8%) | ep13 `mode.waves[2].heavy` 3 -> 2 |
| ep05 | 208 s Easy, 163 s Normal | `bosses.json` ep05 `hp` 1800 -> 1500 |
| ep00, ep02 Normal | 2/3; the place fell | playtest first; the bot guards places poorly |
| ep24, ep15, ep24b | short: 36-47 s | `mode.waves[2].light` 4 -> 6 (ep15: watch the line health) |

Many episodes show 0% damage. That is the bot's dodging, not proof that they are too easy, so no change is suggested for it. An older, narrower report is in `docs/balance-report.md`.
