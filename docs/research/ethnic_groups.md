# Cac dan toc Viet Nam (route `ethnic_groups`, prefix `eth_`)

Status: AI draft, needs a teacher / cultural reviewer ("Ban nhap, can giao vien kiem tra"). Data: `src/data/ethnic_groups.json`.

## What the data holds
- 54 communities: official name, language family, main regions, population. Order = descending 2019 population.
- 15 profiles (Kinh, Tay, Nung, Thai, Muong, Mong, Dao, Hoa, Khmer, Cham, E De, Gia Rai, Ra Glai, Ba Na, Co Tu), each with at least two different sources (checked by tests).
- Regions are 8 schematic blocks (Tay Bac, Dong Bac, Bac Trung Bo, Dong bang song Hong, Tay Nguyen, Nam Trung Bo, Dong Nam Bo, Dong bang song Cuu Long). Province borders changed in 2025, so the game names regions only, never provinces. Lao Cai / Yen Bai style border cases are approximate (shown as "schematic").

## Population and list of 54 (2019 census, General Statistics Office)
Total 96,208,984 people (0h on 1 April 2019). Figures for all 54 were read from two tables that cite the census and agree with each other:
1. https://en.wikipedia.org/wiki/Demographics_of_Vietnam (ethnic table, 2019 column)
2. https://en.wikipedia.org/wiki/List_of_ethnic_groups_in_Vietnam (2019 population, family, main provinces)
Cross-checks from the Vietnamese search: Tay about 1.85 million (largest minority), six communities above 1 million (Tay, Thai, Muong, Mong, Khmer, Nung), smallest O Du 428; Muong in Hoa Binh 549,026 (64.28% of the province): Wikipedia "Muong people" page.
Official source to compare (not machine readable here): NSO, "Dac trung 53 dan toc thieu so 2019" https://www.nso.gov.vn/wp-content/uploads/2020/07/Dac-trung-53-dan-toc-thieu-so-2019_ban-in.pdf and the 2019 census press release https://www.nso.gov.vn/su-kien/2019/12/thong-cao-bao-chi-ket-qua-tong-dieu-tra-dan-so-va-nha-o-nam-2019/ .
Kinh 85.3% is computed (82,085,826 / 96,208,984), not a published figure.
Language families follow the common Vietnamese grouping (Viet-Muong, Tay-Thai, Ka Dai/Kra, Mong-Dao, Mon-Khmer, Nam Dao, Han, Tang-Mien); the two Wikipedia tables place a few communities slightly differently (Kra as part of Kra-Dai, Vietic as Austroasiatic). Name spellings follow the census tables ("Mong" is the current official form of H'Mong; "Mnong", "Co Ho", "Xtieng", "Bru - Van Kieu" vary slightly between publications).

## Profiles: claims and sources
All sources were read on 2026-12-23.
- Kinh: UNESCO inscriptions (Hung Kings worship 2012, Gióng 2010, Quan ho 2009, Ca tru 2009 urgent, Xoan 2017, Bai choi 2017, Don ca tai tu 2013): https://en.wikipedia.org/wiki/List_of_Intangible_Cultural_Heritage_elements_in_Vietnam ; https://en.vietnamplus.vn/16-unesco-recognised-intangible-cultural-heritage-elements-of-vietnam-post307244.vnp
- Tay and Nung and Thai, Then (UNESCO 2019, shared by the three, tinh lute): https://ich.unesco.org/en/RL/practices-of-then-by-tay-nung-and-thai-ethnic-groups-in-viet-nam-01379 ; Wikipedia list above.
- Tay, Long Tong (first lunar month, field-going ritual; Nung hold it to a lesser extent): https://en.vietnamplus.vn/long-tong-unique-farming-ritual-of-the-tay/106570.vnp ; https://vietnam.vnanet.vn/english/print/long-tong-an-original-farming-festival-of-the-tay-285205.html
- Thai, Xoe dance (UNESCO 2021, circle dance at rituals, weddings, festivals): https://ich.unesco.org/en/RL/art-of-xe-dance-of-the-tai-people-in-viet-nam-01575 ; https://english.vtv.vn/news/unesco-recognises-xoe-thai-as-intangible-cultural-heritage-of-humanity-20211216133608609.htm
- Muong (epic "De dat de nuoc", mo chants at funerals, Hoa Binh share): https://en.wikipedia.org/wiki/Muong_people ; https://vietnamnews.vn/life-style/1107224/preserving-mo-muong-cultural-heritage.html
- Mong (khen panpipe at festivals, Tet and funerals; Gau Tao spring festival, dates differ by source): https://en.vietnamplus.vn/khen-panpine-soul-of-mong-ethnic-people-post247123.vnp ; https://vietnamnet.vn/en/khen-panpipe-a-cultural-value-of-the-mong-E193351.html ; https://communitytourism.apec.org/listing/gau-tao-festival/
- Dao (cap sac rite: boys about 10-16, after harvest; national heritage listing Thai Nguyen 2016, Dao Quan Chet in Dien Bien 2020): https://en.vietnamplus.vn/dien-bien-dao-peoples-maturity-ritual-recognised-as-national-intangible-heritage/192733.vnp ; https://amp.vov.vn/en/culture/dao-people-fight-to-preserve-coming-of-age-tradition-273318.vov
- Hoa (Nguyen Tieu parade in Cho Lon, national heritage 2020): https://vietnamnet.vn/en/lantern-festival-in-cho-lon-listed-as-national-intangible-cultural-heritage-615542.html ; https://vietnamnews.vn/life-style/749243/lantern-festival-in-cho-lon-receives-certificate-of-national-intangible-cultural-heritage.html
- Hoa in history (Mac Cuu and Cantonese followers, Ha Tien, 1708; some sources 1707): https://en.wikipedia.org/wiki/M%E1%BA%A1c_C%E1%BB%ADu ; https://en.wikipedia.org/wiki/Principality_of_H%C3%A0_Ti%C3%AAn . Episode ep19c_namtien mentions Mac Cuu.
- Khmer (Ok Om Bok: full moon of the 10th lunar month, ngo boat race 22-24 m, boats kept at pagodas, water lanterns): https://vietnamnet.vn/en/ok-om-bok-festival-opens-today-in-soc-trang-E213079.html ; https://en.qdnd.vn/culture-sports/culture/ok-om-bok-festival-promotes-traditional-values-of-khmer-people-510660 . A single source gave "national heritage 2014"; not used.
- Cham (pottery: women, no wheel, unglazed, open firing 7-8 h, UNESCO urgent safeguarding 2022; three religious communities; Kate at Cham towers): https://ich.unesco.org/en/USL/art-of-pottery-making-of-chm-people-01574 ; https://en.baochinhphu.vn/pottery-making-art-of-cham-people-inscribed-on-unescos-urgent-safeguarding-list-111221201160727154.htm ; https://en.wikipedia.org/wiki/Chams ; https://vietnamnews.vn/life-style/1801920/kate-festival-celebrates-vibrant-heritage-of-cham-people.html ; https://vietnamnet.vn/en/kate-festival-of-cham-people-781005.html . The year Kate became national heritage differs between sources (2017 vs 2022 for different provinces), so no year is stated. One news source says Cham pottery is "enamelled"; UNESCO says unglazed, UNESCO is followed.
- Cham and Champa (episode ep04b_champa): https://en.wikipedia.org/wiki/Chams ; https://en.wikipedia.org/wiki/Champa
- E De (long house gains a room when a daughter marries, matrilineal tradition; tomb abandonment rite): https://vietnamnews.vn/life-style/1732105/dak-lak-eyes-on-preservation-of-the-e-delong-house.html ; https://www.vietnam.vn/en/chuyen-chua-ke-ve-nha-dai-ede
- Gia Rai (tomb abandonment 1-3 years after a death, about 3 days): https://en.vietnamplus.vn/graveabandoning-ceremony-of-jarai-ethnic-people/207007.vnp ; https://vietnamnet.vn/en/jarais-unique-po-thi-funeral-custom-525511.html
- Ra Glai (tomb abandonment as a farewell rite; short profile): https://dulichso.khanhhoa.gov.vn/en/article/the-tomb-abandonment-ceremony-a-unique-farewell-ritual-of-the-raglai-people-606 ; https://vietnamtales.pages.dev/heritage/grave-abandonment-ceremony-of-the-raglai
- Gong culture (UNESCO Representative List 2008, proclaimed 2005, 17 Austroasiatic and Austronesian communities in the Central Highlands; Wikipedia names Rade/E De, Jarai, Bahnar among them): https://ich.unesco.org/en/RL/space-of-gong-culture-in-the-central-highlands-of-viet-nam-00120 ; https://en.wikipedia.org/wiki/Space_of_gong_culture
- Ba Na (rong house: stilts, tall tapering roof, heart of the village, Kon So Lal about 20 m): https://vietnamnet.vn/en/long-live-the-rong-house-676859.html ; https://e.vnexpress.net/news/travel/places/largest-communal-house-pulse-of-central-highlands-4083699.html
- Co Tu (guol communal house at the village centre; brocade national heritage Aug 2014): https://vietnamnet.vn/en/the-guol-where-co-tu-traditions-endure-in-modern-vietnam-2542219.html ; https://english.vov.vn/en/your-vietnam/co-tu-ethnic-people-keep-their-traditional-brocade-weaving-alive-post1044877.vov ; https://vietnamnews.vn/life-style/1594569/house-for-common-spirit.html

## History notes (labelled in the screen)
- Dien Bien Phu 1954 (documented): peoples of the Northwest (Thai, Muong, Mong, Dao, Ha Nhi) served the campaign from the local rear. Nhan Dan 1954 text as quoted by Bao Lao Cai https://baolaocai.vn/dong-bao-tay-bac-voi-chien-thang-dien-bien-phu-post383605.html and Bao Nghe An https://baonghean.vn/en/print/10171873.html . Used for the Thai, Mong and Dao profiles (episode ep25_dienbienphu1954). Not given: any per-community numbers (none found; the Nghe An piece says nearly 90,000 of 260,000 porters were minority peoples, another figure, so none is quoted).
- Ba Na and Tay Son (LEGEND, local tradition): Ya Do, wife of Nguyen Nhac, said to have rallied the Ba Na. https://www.sggp.org.vn/canh-dong-co-hau-317312.html ; https://tuoitre.vn/gia-lai-don-co-moi-nguoi-dan-an-gio-hoang-de-quang-trung-nguyen-hue-20250920171721019.htm . No source found that documents Ba Na participation as history, so it is labelled legend. Episode ep20_taysonraygam.
- Nung Tri Cao (DISPUTED): mid-11th-century border revolts. https://en.wikipedia.org/wiki/Nong_Zhigao_rebellions ; https://en.wikipedia.org/wiki/Nong_Zhigao . Dates differ (first revolt 1041 in one account; the audit's "1038" was not found), the name of his state is contested, and he is judged differently by different historians. No game episode mentions him, so the screen says so. Needs historian review before wording is strengthened.

## Not verified, therefore left out
- UNESCO listing of the Mong khen (not found on UNESCO or in the Wikipedia heritage list).
- Khau Vai love market belongs to which communities (sources disagree on the origin story), so not attributed to a single community.
- Any Tay Nguyen role in the 1858-1975 resistance, Khmer/Phu Nam links, Mac Cuu details beyond 1708.
- Per-community costume or "typical clothing" facts (kept out to avoid stereotypes; no images).
- Constitutional wording on equality of the 54 communities (the intro only says they live together; it is not cited).
- Mo Muong UNESCO status: one Wikipedia list shows it as listed in 2026; not confirmed from a second source, so not stated.

## Quiz design
- "Dan toc nao?": 15 clues from the profiles. Each clue lists communities that must not appear as options when the clue is shared (e.g. the tomb abandonment clue bans E De and Ra Glai; the rong clue bans Gia Rai).
- "Le hoi nao?": 10 communities with one quiz-flagged festival (E De, Gia Rai and Ra Glai share the tomb abandonment rite, which is excluded as a distractor for each other); distractors are festivals of other communities, never the asked community's own.
- Deterministic: round r uses questions [r*8 .. r*8+7] in the pool (wrapping); the right answer sits in slot (question index + r) mod 4.
