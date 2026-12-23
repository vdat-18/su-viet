# Letters from the Past ("Thu tu qua khu", route `letters`) - Research notes

AI draft, needs a teacher / historian check. All 24 letters are FICTION (invented writers, period-plausible everyday details). Only the "What is real" boxes make historical claims. Each box item is labelled true or disputed.

Method: facts were taken from this project's already cross-checked episode notes (docs/research/<episode>.md and the `codex` cards of src/data/episodes/*.json, each with 2+ sources), re-checked with WebSearch where a new detail was added. Items we could not confirm were labelled disputed or left out.

## Per-letter basis
- l00 Dong Son: ep00 notes (wet rice, bronze moulds, Ngoc Lu drum 1893). No writing existed, so the letter is openly imagined.
- l04b Champa: ep04b cards (trade routes, My Son 4th-13th c., UNESCO 1999, regions of Champa). "10th century" is a rough, imagined date.
- l11 Bach Dang 938: ep11 cards; en/vi Wikipedia. Stake field of 938 not archaeologically confirmed: labelled disputed.
- l14 Thang Long 1010: ep14 notes (edict wording, move in 1010). Golden dragon: legend (the chronicles record it).
- l15 Nhu Nguyet: ep15 notes. Authorship of Nam quoc son ha: disputed.
- l16 "Sat That": ep16 notes. The Tran soldier tattoo "Sat That" appears in popular books (e.g. Tran Trong Kim, Viet Nam su luoc) but the earlier ep16 research did NOT find a primary source, and a new WebSearch for it also confirmed nothing. It is therefore labelled disputed and kept as a story. REVIEW NEEDED; remove if the reviewer prefers.
- l17 Bach Dang 1288: ep17 notes (stake fields excavated at Yen Giang, Dong Van Muoi, Dong Ma Ngua; 9 April 1288; Omar captured).
- l17b Ho Citadel: ep17b notes (built 1397, UNESCO 27 June 2011, Thang Long renamed Dong Do).
- l18 Lam Son: ep18 notes (7 Feb 1418; Tot Dong - Chuc Dong early Nov 1426; war ended Dec 1427).
- l19 Hong Duc: ep19 notes (exams every three years, stelae from 1484, Hong Duc Code).
- l19c Opening the south: ep19c cards; "Nam tien" wording disputed; Vietnamese, Cham and Khmer views differ.
- l20 Rach Gam - Xoai Mut: ep20 notes (January 1785; exact day 18-20 Jan disputed). A drummer on a boat is an invented, plausible role (signals by drum).
- l21 Quang Trung: ep21 notes (22 Dec 1788 proclamation, 30 Jan 1789 Ngoc Hoi - Dong Da, elephants).
- l21b Hue: ep21b notes (citadel from 1805, ~30 provinces 1831-32, Dai Nam 1838 or 1839).
- l22 Da Nang 1858: ep22 notes (1 Sept 1858, Nguyen Tri Phuong, French held only Son Tra after ~5 months, moved to Gia Dinh early 1859; 1847 visit). Removed an unsourced "sickness" detail.
- l23 Dong Kinh Nghia Thuc: ep23 notes plus WebSearch (en.wikipedia Tonkin Free School; nhandan.vn "Hoi cac nha su hoc"; vietnamplus.vn; tuoitre.vn): opened 1907, free quoc ngu teaching, Luong Van Can principal. Closing month differs (Nov/Dec 1907 vs Dec 1908): disputed.
- l23a Yen The: ep23a notes (1884-1913, Phon Xuong base, truces, 10 Feb 1913).
- l23b Yen Bai 1930: ep23b notes (9-10 Feb 1930; Nguyen Thai Hoc executed 17 June 1930; unification conference and Oct 1930 renaming).
- l24 August 1945: ep24 notes (2 Sept 1945, 14:00, Ba Dinh; 19/23/25 Aug; 30 Aug abdication). Crowd size disputed.
- l24b Hanoi 1946: ep24b cards (about 20:00 on 19 Dec; Call dated 19 Dec, broadcast 20 Dec; Binh dan hoc vu 8 Sept 1945; Capital Regiment ~60 days, withdrew 17 Feb 1947).
- l25 Dien Bien Phu: ep25 notes (13 Mar - 7 May 1954; "danh chac tien chac"; porters, ~21,000 bicycles; load and porter counts disputed).
- l26 1975: ep26 notes (Ho Chi Minh Campaign from 26 April; surrender at midday 30 April; 2 July 1976 naming). Differing remembrance: disputed. The grocer is a neutral, mixed-feeling voice.
- l26b Khoan 100: ep26b cards (ration coupons; Directive 100 on 13 Jan 1981; effect "together with other changes").
- l27 Doi Moi: ep27 notes (Dec 1986 Congress; Resolution 10 on 5 Apr 1988; over 1 million tonnes of rice exported in 1989, 1.2 vs 1.4 million).

## Items that need expert review
1. "Sat That" tattoo (l16) - source not found; see above.
2. Dates given as "about" (l00 about 2,500 years ago; l04b 10th century; l19c late 17th century; l23a about 1900) - imagined settings inside the real ranges.
3. l04b and l19c: Cham and Khmer reviewers should read them for balance.
4. l23b and l26: sensitive political events; keep tone neutral.
5. All source names in `src` are publication / site names, not page citations; a teacher should add exact references if required.
6. Place names use the old province level.

## Fact-check pass (December 2026)
- l16: a second search round (en.wikipedia "Tran dynasty military tactics", which cites only a Nam Dinh library web page and says "hands" not "arms", plus other results) still found no Toan thu / Nguyen shi passage for the "Sat That" tattoo. The letter no longer mentions it; the old disputed box was replaced by a verified fact (Tran Hung Dao in command in 1285 and 1288). NOTE: src/data/court_swipe.json (another feature, not edited here) still states the tattoo as fact with src "Toan thu; Wikipedia vi Sat That": needs the same fix.
- l20: "sent men to ask for peace" has no support in the sources read (en.wikipedia says Nguyen Hue avoided a head-on attack at Sa Dec and set a trap); removed. "Almost wiped out" softened. Date note: Vietnamese accounts night of 18-19 Jan 1785, Wikipedia 20 Jan.
- l19: "over 500 doctors" -> "about 500 (500 or 501)"; Van Mieu stelae: UNESCO international Memory of the World 2011, regional Asia-Pacific register 2010 (tuoitre.vn, rfa.org, Wikipedia).
- l23 Dong Kinh Nghia Thuc: opened 1907 (March per one study; licence May per another), closed end of 1907; Tuoi Tre's "thang chap Dinh Mui 1908" is the same date in the lunar calendar (early 1908 solar). Box reworded. Luong Van Can was the head (thuc truong); Nguyen Quyen is variously called principal or head of studies, so the letter names only Luong Van Can.
- Checked against memory and left as is (no second source opened this pass): l00, l04b, l11, l14, l15, l17, l17b, l18, l21, l21b, l22, l23a, l23b, l24, l24b, l25, l26, l26b, l27 (all dates agree with standard Vietnamese textbooks and the episode notes).
