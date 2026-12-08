# "Kế sách và binh pháp Việt" (strategy codex) - sources

Data: `src/data/tactics_codex.json`. Screen: `src/ui/tactics_codex.gd` (route `tactics_codex`, title key `tc_title`). Strings: `src/data/ui/tactics_codex.json` (prefix `tc_`). Check: `tests/tactics_codex_check.gd`.

Status: AI draft. Every item has `check: true` = NEEDS TEACHER / HISTORIAN REVIEW before release. The screen also shows a draft note.

## Rules followed
- No new historical claim and no new web research. Each definition, use and example is a condensed restatement of an episode codex card (`codex[].body`), episode recap/outro text, `src/data/glossary.json`, or an existing note in `docs/research/ep*.md` and `docs/research/compare.md`. Card ids are stored per use (`card`) and per example; `validate()` checks the card exists in that episode.
- Per use, a label: `true` (recorded in the sources the game uses), `disputed` (sources disagree or evidence incomplete), `game` (a game mechanic, not a historical claim). Nothing is labelled fiction because no item rests on a fictional character.
- Strategies NOT included because the repo sources do not support them: "kế thanh dã" as a separate Han-Viet name (only `vườn không nhà trống` is in the glossary), "lấy ít địch nhiều" (troop numbers are disputed in every episode and no source states it as a tactic), "tâm công" as a term, "tiến công và nổi dậy" as an explained tactic (only the campaign names and dates are in ep26; the 'nổi dậy' part has no explanation in the sources, flagged in the item caveat).

## Items and the cards behind them
| Item | Used in | Cards |
|---|---|---|
| Vườn không nhà trống | ep17 (Thang Long empty, Yuan short of food, 1287-88); ep16 (game rule: granaries) | c17_why; glossary `vuon_khong_nha_trong` |
| Cắt đường tiếp tế | ep17 (Van Don, early 1288) | c17_van_don |
| Cọc ngầm theo thủy triều | ep11 (938, disputed archaeology), ep17 (1288), ep13 (981, disputed) | c938_stakes, c938_tide, c17_plan, c17_stakes, c13_stakes_disputed |
| Phục kích ở nơi hiểm yếu | ep18 (Tot Dong 1426, Chi Lang 1427), ep20 (Rach Gam 1785), ep13 (Chi Lang 981, place debated) | c18_chi_lang, c18_tot_dong, c20_ambush, c13_chi_lang |
| Giả thua, nhử địch vào bẫy | ep17, ep18, ep11 (disputed) | c17_plan, c18_chi_lang, c938_stakes |
| Làm địch chủ quan | ep20 (small fights and a false peace offer, 1785), ep13 (Song records: Le Hoan feigned surrender, 981) | c20_nguyen_hue; ep13 outro text |
| Hành quân thần tốc | ep21 (about five days, 25-30 Jan 1789) | c21_march, c21_ha_hoi, c21_ngoc_hoi |
| Tiên phát chế nhân | ep15 (1075-76) | c15_tien_phat, c15_ung_chau |
| Lập phòng tuyến chặn sông | ep15 (early 1077) | c15_line, c15_counter; glossary `phong_tuyen` |
| Đánh chắc, tiến chắc (vây lấn) | ep25 (13 Mar - 7 May 1954) | c25_strategy; the name "vây lấn" comes from `docs/roadmap.md` / the ep25 game rule, not from a history source (stated in the caveat) |
| Dụ hàng bằng thư và lời khuyên | ep18 (Nguyen Trai's letters, Dong Quan oath late 1427); ep05 (the other side: Luc Dan, 248) | c18_nguyen_trai, c18_dong_quan_oath, c05_lu_yin |
| Tổng tiến công và nổi dậy (xuân 1975) | ep26 (game level is a metaphor) | c26_background, c26_tay_nguyen, c26_hcm_campaign |

## Cross-link: Bach Dang 938 vs 1288
Text from c17_contrast and c938_archaeology: same river, same idea (tide and stakes), 350 years apart (1288 - 938); evidence for 1288 = chronicles + excavated stake fields, evidence for 938 = mainly written, stake field not firmly confirmed. The screen offers a button to the `compare` screen with pair ep11/ep17 (curated pair already in `docs/research/compare.md`).

## Needs teacher review
- Every item (all are drafts).
- The framing of Thang Long 1287-88 as an example of "vườn không nhà trống": the sources say only that the city was empty and the Yuan army ran short of food. The classification is the game's teaching label.
- Wording of each definition (plain-language paraphrase for ages 8-14), esp. "địa hình khó" in phục kích and "vừa đi vừa hạ các đồn" in thần tốc.
- The 1975 item: the explanation of "nổi dậy" is missing.
- Quiz clues are paraphrases of the example text; confirm each has one clear answer (distractors are chosen per item to avoid near-twins, e.g. phục kích is never offered next to giả thua).
