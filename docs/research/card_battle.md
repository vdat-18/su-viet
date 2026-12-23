# Research notes: "Binh thu bai" (card battler, route `card_battle`)

AI draft. Needs a teacher / historian review. No new web research was done for this feature: every historical claim is a condensed restatement of material already in the repo (tactics_codex.json, people.json, army_types.json, and the earlier research notes below). Card numbers (Luong cost, attack, health, damage) and the foe AI are GAME-ONLY balance numbers and are said so on the collection screen.

## Repo sources reused
- src/data/tactics_codex.json: vuon_khong, cat_tiep_te, coc_ngam, phuc_kich, gia_thua, lam_chu_quan, than_toc, tien_phat, phong_tuyen, danh_chac, du_hang (labels true / disputed kept as in the codex; the 938 stake field is "disputed").
- src/data/people.json: the 11 generals (Ngo Quyen, Tran Hung Dao, Le Hoan, Ly Thuong Kiet, Le Loi, Nguyen Trai, Quang Trung, Tran Thu Do, Ba Trieu, Dao Duy Tu, Pham Ngu Lao).
- docs/research/ep05, ep15, ep16, ep17, ep18, ep20, ep21 (dates and events used in the six debriefs).

## Label per card group
- true: all Ke (stratagems) tied to a codex item with a "true" use; generals with recorded deeds; generic units and terrain whose note states only a general fact.
- disputed: Ngo Quyen (938 stake field not firmly confirmed), Xa thu no (crossbow: arrowheads at Co Loa are real, the magic crossbow story is legend).
- game: enemy-only cards (not collectible).
- Left out on purpose: elephants ridden by the Trung Sisters or Lady Trieu (disputed; the elephant unit note says so), troop and ship counts.

## Campaign (6 battles) and debrief "Dieu co that"
| Battle | Frame | Mechanic taught | Debrief label |
|---|---|---|---|
| 938 Bach Dang | Ngo Quyen vs Southern Han fleet | river/tide terrain hurts boats | disputed (stakes of 938) |
| 1077 Nhu Nguyet | Ly Thuong Kiet vs Song | defence line; strike first | true (poem authorship noted unknown) |
| 1285-1288 | Tran vs Mongol-Yuan cavalry rush | empty gardens (starve), keep all lanes filled | true (Dien Hong year differs) |
| 1288 Bach Dang | stakes + tide + supply cut | stakes and tide in one lane | true (figures differ) |
| 1426-1427 Chi Lang | Lam Son vs Ming | marsh vs cavalry, ambush, feint, letters | true (dates differ slightly) |
| 1789 Ngoc Hoi - Dong Da | Quang Trung vs Qing | lightning march, charging units, forts (line) | true (troop numbers omitted) |

## Needs expert review
- k_tam_hoa (Le Loi's truce 1423-1424): NOT in the repo research; written from general knowledge. Verify years and wording.
- k_danh_chac (Dien Bien Phu 1954 steady attack): taken from the codex, modern period inside a medieval deck.
- t_tran_thu_do quote (1258) and k_dien_hong year (late 1284 vs early 1285): sources disagree.
- d_co_loa "many-ringed earth citadel ... capital of Au Lac by the old histories": check wording against ep02 research.
- q_dan_binh, q_khien, q_cam_quan, d_doi_cao: generic notes (source "card_battle.md" only); a teacher should confirm or reword.
- Debrief claims "Omar captured" and "over 400 ships" (ep17 notes, figures differ).

## Rules and AI (game design, not history)
3 lanes, Luong 3 (+1 per 3 turns, max 5), draw 5, discard the rest. New units wait one turn unless Charge. Ranged takes no counter-hit. Terrain per lane stays all battle. Foe AI: fixed card queue, priority rules rush / block / fill, no randomness (the enemy shows the cards it holds).

## Balance numbers (headless, tests/card_battle_tests.gd)
Plan deck per battle = starter deck + one pick from each earlier battle's first offer. Hint bot over 40 seeds: B1 33, B2 32, B3 38, B4 38, B5 34, B6 34 wins; random bot win rate about B1 19%, B2 14%, B3 19%, B4 16%, B5 9%, B6 6%; idle player loses every battle; assist mode raises the random bot's wins on B4-B6 from 22 to 101 of 180.

## Fact-check pass (history review)
- Dien Hong: Toan thu puts it in the 12th lunar month of Giap Than (late 1284 / early 1285): card text 'late 1284 or early 1285' is correct.
- Call to Officers: sources give 1284 (en.wikipedia) or 1285 (RFA, popular articles); note now says 1284-1285.
- Le Loi truce: letter seeking peace dated 6th day of 5th month 1423 (Nguyen Trai toan tap); Nghe An move late 1424. 'Truce 1423-1424' rewritten to avoid a firm end date.
- 1288: 9 Apr; Omar captured; about 400 ships captured (Wikipedia); Tran Khanh Du Van Don Jan 1288. Debrief kept (it already says sources differ).
- Ngoc Hoi elephants: confirmed (Wikipedia). 30 Jan 1789 = 5th of 1st month: confirmed.
