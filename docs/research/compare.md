# "So sánh hai sự kiện" (Compare two events) - sources

Data: `src/data/compare.json`. Logic: `src/core/compare_gen.gd`. Screen: `src/ui/compare.gd` (route `compare`). Check: `tests/compare_check.gd`.

Status: AI draft. Every `episodes.*` cell and every `pairs.*` line carries `check: true` at file level = NEEDS TEACHER / HISTORIAN REVIEW before release. Pairs are labelled `status: "draft"`.

## Rules followed
- No new historical claim. Every cell and every same/diff line is a condensed re-statement of text already in an episode codex card (`src/data/episodes/<ep>.json`, `codex[].body`) or recap, which in turn trace to `docs/research/<ep>.md`. The card ids are listed per episode (`cards`) and per pair (`src`); `compare_gen.validate()` checks that they exist and belong to the right episode.
- Table cells "Thời kỳ" (period), "Người lãnh đạo" (leader) and "Địa điểm" (place) are computed: episode `year` + `dynasties.json` periods whose `episodes` list the episode; names from `people.json` (`episode` field and the ids chosen in `leaders`); names from `places.json` (ids chosen in `places`). Opponent / tactic / result are short hand-written cells.
- Where sources disagree the cell says so (Hou Renbao's place of death, 65 vs 56 towns, fate of the sisters, outcome of 1077, stakes in 981 and 938). Legend / fiction cards appear in the "Dựa trên các thẻ" row with a `truyền thuyết / hư cấu` mark.
- Same / different text exists ONLY for the 8 curated pairs below. For any other pair the screen shows the table and a note that no comparison has been written. Quiz questions for non-curated pairs come only from rows that differ (year, opponent, leader, place, tactic, result) and are skipped when the row is equal or ambiguous (for example episode 16 has a `leader_note`, so no "who led" question is asked for it).

## Episodes in the picker and the cards behind each cell
| Episode | Cards used | Notes |
|---|---|---|
| ep04 Hai Bà Trưng (40-43) | c04_han_rule, c04_sisters, c04_hat_mon, c04_65, c04_ma_yuan, c04_end | "Held independence a little over three years" = c04_65. Fate of the sisters: two accounts (c04_end, legend). Battle with To Dinh in the game is fiction (c04_fiction). Table says "records give only brief outlines" for tactics. |
| ep05 Bà Triệu (248) | c05_wu_rule, c05_who, c05_uprising_248, c05_lu_yin, c05_brother_nua, c05_elephant, c05_end | Chinese records do not name a woman leader (c05_uprising_248). Nua Mountain, elephant, golden robe = legend. |
| ep11 Bạch Đằng 938 | c938_ngo_quyen, c938_nam_han, c938_hoang_thao, c938_tide, c938_stakes, c938_after, c938_archaeology | Liu Hongcao's death: sources differ, cell only says "died". |
| ep13 Lê Hoàn 981 | c13_throne, c13_song_plan, c13_routes, c13_bach_dang, c13_chi_lang, c13_hau_nhan_bao, c13_aftermath, c13_stakes_disputed | Decisive place (Bach Dang or Chi Lang) debated; stakes in 981 debated (legend card). |
| ep15 Như Nguyệt 1075-77 | c15_ly_thuong_kiet, c15_tien_phat, c15_ung_chau, c15_line, c15_crossing, c15_counter | Outcome: some books call it inconclusive (c15_counter), kept in the cell. The year used for ordering is 1075 (start of the episode span). |
| ep16 Diên Hồng, Mông-Nguyên 1258-85 | c16_1258, c16_dien_hong, c16_hich, c16_1285, c16_chuong_duong, c16_toa_do, c16_after | Leader cell shows Tran Hung Dao plus a note that in 1258 the court was led by Tran Thai Tong and Tran Thu Do (c16_thu_do); the Hich is c16_hich. Year used for ordering: 1258. |
| ep17 Bạch Đằng 1288 | c17_why, c17_van_don, c17_hung_dao, c17_plan, c17_stakes, c17_battle, c17_contrast, c17_after | Date 9 April 1288 from c17_battle (lunar 8th day of 3rd month converted by that card). |
| ep18 Lam Sơn 1418-27 | c18_minh_rule, c18_le_loi, c18_nguyen_trai, c18_tot_dong, c18_chi_lang, c18_dong_quan_oath, c18_dynasty | Leader cell: Le Loi (Nguyen Trai is adviser, c18_nguyen_trai, not shown as leader). Year used for ordering: 1418. |
| ep21 Quang Trung 1788-89 | c21_background, c21_proclaim, c21_march, c21_ha_hoi, c21_ngoc_hoi, c21_dong_da, c21_result | Troop numbers are NOT used anywhere (c21_qing_army, legend: sources disagree). "About five days" = c21_march. |

## Curated pairs (same / different lines + 3 quiz items each)
| Pair | Source cards (`src`) | Why it is a good pair / caution |
|---|---|---|
| ep11 vs ep17 (Bạch Đằng 938 vs 1288) | c17_contrast, c938_archaeology, c17_van_don, c938_after, c17_after | c17_contrast states "350 years apart, both used the tide and stakes". Stake fields excavated at Yen Giang, Van Muoi, Ma Ngua mostly date from 1288 (c938_archaeology). 938 stakes: "written evidence, not firmly confirmed". |
| ep04 vs ep05 (Hai Bà Trưng vs Bà Triệu) | c04_sisters, c04_65, c04_ma_yuan, c05_who, c05_uprising_248, c05_lu_yin, c05_legacy | Both are uprisings against the Northern Domination led by women (c04_sisters, c05_legacy). Many popular details are legend: the pair text avoids them. |
| ep13 vs ep15 (981 vs 1077) | c13_song_plan, c13_routes, c13_hau_nhan_bao, c13_aftermath, c15_tien_phat, c15_ung_chau, c15_crossing, c15_counter | Both against the Song. The 1077 war is described as ending in peace (some books: inconclusive); 981: Song withdrew, Hou Renbao killed. |
| ep15 vs ep16 (1077 vs 1258-85 Mông-Nguyên) | c15_ly_thuong_kiet, c15_tien_phat, c15_line, c15_counter, c16_dien_hong, c16_1285, c16_chuong_duong, c16_after | The Nam quoc son ha poem is only "linked" to Ly Thuong Kiet, author debated (c15_poem_author); pair text says so. The Hich is c16_hich (its original-text transmission still needs checking, noted on the card). |
| ep18 vs ep21 (Lam Sơn vs Quang Trung 1789) | c18_minh_rule, c18_tot_dong, c18_chi_lang, c18_dong_quan_oath, c18_dynasty, c21_background, c21_march, c21_ngoc_hoi, c21_result | The user asked for "Lam Son vs Tay Son 1789"; the episode is Quang Trung and Ngoc Hoi - Dong Da (ep21). Titles taken: Binh Dinh Vuong 1418 (c18_le_loi), emperor Quang Trung ~22 Dec 1788 (c21_proclaim). |
| ep11 vs ep13 (938 vs 981) | c938_stakes, c938_tide, c13_routes, c13_bach_dang, c13_chi_lang, c13_stakes_disputed, c13_aftermath | The question "was it the same stakes trick?" is exactly what c13_stakes_disputed calls debated, so the text does not assert it. |
| ep16 vs ep17 (1285 vs 1288) | c16_1285, c16_dien_hong, c16_toa_do, c16_after, c17_why, c17_van_don, c17_battle, c17_after | Same Tran-Yuan war. "Both times the Yuan army was short of food": c16_1285 and c17_why. |
| ep17 vs ep18 (Bạch Đằng 1288 vs Lam Sơn) | c17_plan, c17_stakes, c17_after, c18_chi_lang, c18_dong_quan_oath, c18_minh_rule | Common trick: feigned defeat (c17_plan) / feigned retreat (c18_chi_lang). |

The user's example "1077 vs 1258-88" is pair ep15 vs ep16 (ep16 covers 1258-1285, ep17 covers 1288; ep15 vs ep17 is not curated, so it shows only the table).

## Needs teacher review
- Every cell and every same/diff line (AI condensations of codex cards).
- Wording choices that simplify: "Trưng Trắc làm vua" (cards say queen), "Hạm đội ... bị đánh tan" for 1288, "quân Tống rút" for 1077 (some books call the outcome inconclusive), "both leaders took a title" in ep18 vs ep21.
- Ordering years used by the quiz ("which happened first"): 40, 248, 938, 981, 1075, 1258, 1288, 1418, 1788 (start of each episode's span, from the episode `year` field).
- Quiz items (curated, 3 per pair, in `compare.json`), especially answers "both".
