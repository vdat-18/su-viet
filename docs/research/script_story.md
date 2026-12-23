# Chu cua nguoi Viet (script story) - research notes

Status: AI draft, "Ban nhap, can giao vien kiem tra". Route `script_story`, UI prefix `scr__`, hub key `scr__btn`, group `lookup`.
Files: core `src/core/script_story.gd`, UI `src/ui/script_story.gd`, data `src/data/script_story.json`, strings `src/data/ui/script_story.json`, tests `tests/script_story_tests.gd`.

## Design
Four tap-through rooms (Han, Nom, quoc ngu, then-and-now) plus a closing sorter. Scoring: Nom decode 1 point only when both the sound part and the meaning part are right (7 puzzles); sorter 1 per item (6 items); a stamp per finished room (5); no timer, no penalty. Does not duplicate `brush_write` (stroke writing of 10 Han characters): this screen is tile choice only, no drawing.
No CJK font ships with the game, so Han/Nom glyphs are shown only when the default font has them; otherwise the reading and meaning are shown.

## Facts and sources (what was and was not verified)
Searched this round (WebSearch, one query each): Nom component analysis (no confirmation found), quoc ngu history (confirmed only: Rhodes dictionary 1651, ~8,000 entries, Rome; Pina first to use the Tonkinese romanisation per Fernandes & Assuncao 2017; quoc ngu used mostly in Catholic circles for ~200 years; Han exams ended 1919). Everything else comes from standard accounts remembered by the drafter and is NOT line-checked.
- Rhodes is never credited alone: fact qn_2 names Pina, Amaral, Barbosa, Rhodes and Vietnamese assistants (names mostly unrecorded). Test `test_accuracy_rules` enforces it.
- Han Thuyen (Nguyen Thuyen) "invented Nom": labelled `legend`; the chronicle records only a 1282 crocodile poem. Source: Dai Viet su ky toan thu (Tran Nhan Tong). Second source needed.
- Nom origin date: labelled `disputed` (securely dated texts ~13th-14th c.; 1343 Bao An stele often cited, not opened by the drafter).
- Han exam end dates (Huong 1915 Tonkin / 1918 Annam, Hoi 1919): high confidence, second source wanted for the exact years per region.
- 1070 Van Mieu, 1075 first exam: Toan thu; medium. The three-tier Huong/Hoi/Dinh system is NOT claimed for 1075: the text now says only that in later dynasties those exams were written in Han (the Ly exam of 1075 was a single Confucian exam).
- Gia Dinh bao 1865, Dong Kinh Nghia Thuc 1907 (closed same year), Binh dan hoc vu 1945: well known; no source opened this round.
- Quoc ngu framing is deliberately balanced: missionary tool, encouraged by the colonial state partly to replace Han, then adopted by Vietnamese reformers; historians weigh these differently (qn_5, qn_7).

## Nom entries (7) - label `unverified`, medium or low confidence
Analysis (sound part / meaning part): ba = 巴 / 三; nam (year) = 南 / 年; con = 昆 / 子; nuoc = 若 / water radical; Nom (the word) = 南 / 口; dat = 旦 / 土 (low); long = 弄 / heart radical (low). The sound hints are approximate (older readings). Source cited: Nguyen Quang Hong, Khai luan van tu hoc chu Nom (2008); Nom Foundation lookup. NEITHER WAS OPENED, so all 7 entries carry the label `unverified` (shown to the pupil with a warning); the pupil-facing source line no longer carries a developer note. A teacher must verify every entry against a Nom dictionary; dat and long are the least certain. Decoys were chosen so that none reads like the sound part and none repeats a part.

## Then-and-now room
Proverb "Uong nuoc nho nguon" comes from the game's own comic_maker data (id ph_uong_nuoc). The Han form 飲水思源 and the Nom form are RECONSTRUCTIONS made for the game (label `reconstruction`). Only 渃 (nuoc) is shown in the Nom row; the other three words have no verified Nom spelling in this draft and show reading only.

## Sorter (6 items): Le decree 15th c. = Han; Truyen Kieu = Nom; thi Huong 1900 = Han; Phep giang tam ngay 1651 = quoc ngu; Hong Duc quoc am thi tap = Nom (attribution of each poem debated, label disputed); Hanoi newspaper 1925 = quoc ngu. Wrong answers each have an explanation. Edge cases noted in text: Tay Son used some Nom edicts; a few 1920s papers carried a Han supplement.

## Second-source gaps / teacher checklist
1. All Nom decompositions (above). 2. Earliest dated Nom text. 3. Whether Toan thu's 1282 "quoc ngu" poem means Nom. 4. Exact last-exam years. 5. Sound-hint wording ("near the sound") for 若 -> nuoc, 旦 -> dat. 6. Names of Vietnamese helpers of the missionaries: none given, none invented.

## Review round fixes
Score counts each page once (state `scored`, saved as `scr_scored`, restored on launch); best is clamped to the maximum. Then-and-now headers no longer reveal the saying (the full saying shows only when a step is done). A wrong ordering tap shows its message above the tiles with a cross mark and a sound. Taps are ignored for 0.5 s after a page rebuild. Not changed: the Han/Nom proverb forms stay `reconstruction`.
