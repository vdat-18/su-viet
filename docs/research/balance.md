# Balance matrix (bot measurement, 2026-12-25)

## Reproduce
`REF=4b4e3fd bash tools/balance_matrix.sh` (all 38 episodes, Easy and Normal 3 runs each, the five flagship battles also on Hard: 243 runs, about 15-25 minutes on 16 threads). Drop `REF` to measure the working tree. Pass episode ids to measure a few. Raw rows: `tools/.cache/balance/runs.csv`; summary: `table.md` beside it. No game file is edited and each run uses a throwaway save.

State measured: **commit 4b4e3fd (round 36)**, exported with `git archive`. The uncommitted enemy work of item 4.1 (shield bearer, charger) is **not** in these numbers. Measure again after it lands.

## Bot limits (read first)
- A bot is not a player. It aims perfectly, reacts at once, does not read and is not afraid. A win rate only shows that an episode is broken or wildly off; it says nothing about fun or difficulty for a child.
- Fresh save: bow only, no permanent upgrades, no weapon choice, always the first upgrade card. No briefing or coach.
- It plays most episode rules and objectives poorly or not at all, so losses of a place or convoy may be the bot's fault.
- Three runs per cell is very few. Runs are **not exactly repeatable** even with fixed seeds (the game uses wall-clock time in places). A second Normal batch gave ep11 27-32% damage (first: 9-49%) and ep22 52-102% (first: 32-70%).
- "Damage taken" is every health loss of the hero added up, healing not subtracted, as % of max health (Easy max is 140). The defended place's health is not in it.
- `--ts=4` speeds the game up 4x with a fixed 60 fps, so one step is about 0.067 game seconds.
- Times are battle seconds, without story or menus.

## Results
Measured: commit 4b4e3fd, 3 runs, ts=4

Cell: wins/finished, median battle seconds, median damage taken as % of max health.

| Episode | Easy | Normal | Hard |
|---|---|---|---|
| ep00_tiensu_dongson | 2/3, 165 s, 0% | 3/3, 130 s, 12% | - |
| ep01_hongbang | 3/3, 78 s, 11% | 3/3, 63 s, 9% | - |
| ep02_aduongvuong | 3/3, 123 s, 4% | 2/3, 103 s, 33% | - |
| ep03_trieuda | 3/3, 126 s, 0% | 3/3, 117 s, 0% | - |
| ep04_haibatrung | 3/3, 156 s, 0% | 3/3, 116 s, 0% | - |
| ep04b_champa | 3/3, 157 s, 2% | 3/3, 124 s, 0% | - |
| ep04c_phunam_oceo | 3/3, 199 s, 4% | 3/3, 144 s, 10% | - |
| ep05_batrieu | 3/3, 247 s, 3% | 3/3, 187 s, 0% | - |
| ep06_lynamde | 3/3, 135 s, 4% | 3/3, 100 s, 15% | - |
| ep07_maithucloan_phunghung | 3/3, 65 s, 0% | 3/3, 55 s, 9% | - |
| ep08_khuc | 3/3, 119 s, 0% | 3/3, 104 s, 9% | - |
| ep10_duongdinhnghe931 | 3/3, 164 s, 4% | 3/3, 148 s, 0% | - |
| ep11_bachdang938 | 3/3, 213 s, 14% | 3/3, 206 s, 46% | 3/3, 234 s, 39% |
| ep12_dinhbolinh | 3/3, 165 s, 0% | 3/3, 139 s, 0% | - |
| ep13_lehoan981 | 3/3, 120 s, 11% | 3/3, 112 s, 45% | - |
| ep14_lythaito1010 | 3/3, 69 s, 0% | 3/3, 68 s, 10% | - |
| ep15_lythuongkiet1077 | 3/3, 44 s, 6% | 3/3, 43 s, 19% | - |
| ep16_diephong_mongnguyen | 3/3, 185 s, 3% | 3/3, 151 s, 12% | 1/3, 148 s, 19% |
| ep17_bachdang1288 | 3/3, 207 s, 14% | 3/3, 211 s, 29% | 3/3, 242 s, 44% |
| ep17b_nhaho1400 | 3/3, 178 s, 5% | 3/3, 123 s, 6% | - |
| ep18_lamson1418 | 3/3, 124 s, 0% | 3/3, 154 s, 0% | 3/3, 171 s, 14% |
| ep19_lethanhtong | 3/3, 130 s, 9% | 3/3, 105 s, 10% | - |
| ep19b_trinhnguyen | 3/3, 129 s, 8% | 3/3, 130 s, 12% | - |
| ep19c_namtien | 3/3, 149 s, 4% | 3/3, 130 s, 9% | - |
| ep20_taysonraygam | 3/3, 149 s, 0% | 3/3, 127 s, 0% | - |
| ep21_quangtrung1789 | 3/3, 110 s, 0% | 3/3, 122 s, 14% | 3/3, 153 s, 0% |
| ep21b_nhanguyen1802 | 3/3, 86 s, 0% | 3/3, 67 s, 14% | - |
| ep22_phapxamluoc1858 | 3/3, 83 s, 43% | 3/3, 87 s, 52% | - |
| ep23_yeunuoc_dautranh | 3/3, 119 s, 2% | 3/3, 98 s, 0% | - |
| ep23a_yenthe | 3/3, 97 s, 13% | 3/3, 82 s, 17% | - |
| ep23b_1930 | 3/3, 106 s, 7% | 3/3, 105 s, 7% | - |
| ep24_cachmang1945 | 3/3, 31 s, 0% | 3/3, 49 s, 0% | - |
| ep24b_khangchien1946 | 3/3, 47 s, 8% | 3/3, 42 s, 27% | - |
| ep25_dienbienphu1954 | 3/3, 209 s, 0% | 3/3, 162 s, 0% | - |
| ep25b_1954_1973 | 2/3, 59 s, 0% | 3/3, 51 s, 0% | - |
| ep26_thongnhat1975 | 3/3, 88 s, 8% | 3/3, 69 s, 9% | - |
| ep26b_1976_1989 | 3/3, 138 s, 0% | 3/3, 86 s, 0% | - |
| ep27_doimoi1986 | 3/3, 133 s, 4% | 3/3, 103 s, 7% | - |

- easy: 112/114 won, median of episode medians 128 s, 3% damage
- normal: 113/114 won, median of episode medians 108 s, 9% damage
- hard: 13/15 won, median of episode medians 171 s, 19% damage
- runs with script errors: 0; runs without a result: 0

## Outliers and suggested data changes
None applied. Confirm by hand playtest first; change one thing, then run the script again. All five lost runs: ep00 Easy, ep25b Easy, ep02 Normal, ep16 Hard (2).

| Outlier | Evidence | Concrete change |
|---|---|---|
| ep16 Hard | 1/3 won; place fell with the commander at 9% health | `src/data/bosses.json` ep16 `hp` 3300 -> 3000 (also shortens Easy and Normal) |
| ep22 | highest damage: 43% Easy, 52% Normal, up to about 100% in the second batch | ep22 `mode.waves[2].archer` 3 -> 2 |
| ep13 | 45% damage on Normal (Easy 11%) | ep13 `mode.waves[2].heavy` 3 -> 2 |
| ep02 Normal | 2/3; place fell with the hero untouched at the end | ep02 `mode.waves[2].heavy` 3 -> 2 |
| ep00 Easy | 2/3; place fell, hero took no damage, still in wave 1 after 195 s | most likely the bot stalling; playtest before changing. If real: `mode.waves[0].light` 4 -> 3 |
| ep25b Easy | 2/3; convoy rule failed, hero untouched | bot does not escort. The limits (`MAX_LOST`, raid timing) are in the rule script, not data; no data change advised |
| ep05 | longest: 247 s Easy, 187 s Normal | `bosses.json` ep05 `hp` 1800 -> 1500 |
| ep11, ep17 | 206-242 s, among the longest; ep11 46% and ep17 29% damage on Normal | `bosses.json` ep11 `hp` 2200 -> 2000, ep17 2400 -> 2200 |
| ep24 | very short: 31 s Easy, 49 s Normal, no damage | `mode.waves[2].light` 4 -> 6 |
| ep15, ep24b | short: 42-47 s | `mode.waves[2].light` 4 -> 6 (ep15 is a line rule: watch the line health) |

Many episodes show 0% damage. That is the bot's dodging, not proof that they are too easy, so no change is suggested for it. An older, narrower report is in `docs/balance-report.md`.
