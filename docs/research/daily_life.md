# "Đời sống xưa" (everyday life) - sources

Data: `src/data/daily_life.json` (10 periods x 6 themes = 60 cards, `check: true` = AI draft, needs teacher review). Every card carries a `kind` (`true` / `disputed` / `fiction`; no card is fiction), a `src` note, and a "Now" sentence. Cards with `thin: true` (12 after the fact-check pass) say plainly that evidence is thin; they are never used in the quiz.

Rule used: a sentence is written only if a source below (or the game's own episode data) states it. Where a source is thin, the card says "archaeology suggests" / "sources say little" and is labelled `disputed`. "Now" sentences are general present-day facts; those not taken from a fetched page are marked "general knowledge, not checked" in the card's `src`.

## Sources actually read (WebFetch, this session)
- en.wikipedia Đông Sơn culture (rice, buffalo/pigs, dugout canoes, drum scenes, feather headdresses; says nothing on houses or everyday dress).
- en.wikipedia Vietnamese clothing (period-by-period; many lines uncited, article flagged "needs more citations"; áo tứ thân / tứ điên lines tagged dubious).
- vi.wikipedia Bắc thuộc lần thứ nhất (crops, crafts, Nhâm Diên 29 CE, Han and Dong Son styles side by side).
- vi.wikipedia Đinh Tiên Hoàng (tiền Thái Bình 970, Hoa Lư 968-1010, monks); vi.wikipedia Lê Đại Hành (tịch điền 987 at Đọi, monk Đỗ Pháp Thuận 987).
- vi.wikipedia Nhà Lý (dykes, canals, crafts, 1040 brocade, 1070 / 1075 / 1076, boat races, water puppetry); en.wikipedia Trần dynasty (1244 dykes, taxes in goods, 100-oar boats, Vân Đồn, Hàn Thuyên 1282).
- en.wikipedia Temple of Literature, Hanoi; Hội An Ancient Town; Ao dai (1744, 1930 Cát Tường, post-1975); Hanoi (1010, 1902, tube houses); Phở (1900-1907 Nam Định); Long Biên Bridge; Reunification Express; Hanoi Metro (6/11/2021); HCMC Metro (22/12/2024); Economy of Vietnam; vi.wikipedia Nhà Nguyễn (Phú Xuân, state workshops, 60 days of labour, 1847 field area); vi.wikipedia Bình dân học vụ (8/9/1945, about 95% illiterate, 10 million by 1952).
- Web search: last Confucian exam in Huế 1919 (several sources agree; one claims local exams to 1915-1919 - not used); subsidy period (coupons, queues).
- Game data: ep00, ep17b, ep19, ep19b, ep19c, ep21b, ep23b, ep26b, ep27 episode JSONs and docs/research/ep23b_1930.md.

## Needs a teacher's check first (weakest cards)
1. dongson_house (stilt houses on drums): from general museum knowledge of drum carvings; the fetched article does not mention houses. Unverified against a direct source.
2. dongson_clothing, tran_clothing, taysonnguyen_clothing: rest on the Wikipedia clothing article, much of it uncited or tagged dubious.
3. Thin cards (honest "little evidence" cards): bacthuoc_house, bacthuoc_travel, ngodinh_food, ngodinh_clothing, ly_food, tran_house, holeso_travel, trinhnguyen_food, taysonnguyen_food. Historians should replace these with sourced facts.
4. ngodinh_school (Đỗ Pháp Thuận as ferryman): chronicle anecdote. tran_school (Hàn Thuyên 1282, lessons in pagodas): traditional date, one Wikipedia source.
5. thuocdia_food (phở origin disputed; French introduction of bread and coffee only partly cited).
6. holeso_clothing (1474 edict, Ming dress orders): single source (Wikipedia clothing).
7. Present-day "Now" lines marked "general knowledge, not checked" (e.g. Hue cooking, Hue World Heritage, ports, motorbikes, flight time, betel at weddings).
8. Prefix note: strings use `dlife_` (the `dl_` prefix is already used by the Đại La battle rule).

## Fact-check pass (December 2026)
Checked by web search against Vietnamese press/encyclopedias, Wikipedia (en/vi), Toan thu translations on hawaii.edu, scholarly papers. Changes:
- **Removed/softened (could not be confirmed in a second source):** bacthuoc_clothing (dress rules, silk vs hemp: now thin), tran_clothing (ao tu than Ly-Tran, tagged dubious: replaced by thin card with the Sat That tattoo), tran_travel (Guangdong/Fujian merchants removed; replaced by Toan thu 1149 foreign ships from Java, Lo Lac, Siam and the 1345 upgrade), ly_travel (canal years 1029/1051/1089/1192 removed, now thin), ly_work (the "Nhu Nguyet dyke 1077" was a defence line, removed), holeso_clothing (1474 edict removed, Ming dress order kept as disputed), trinhnguyen_school (Imperial Academy "ran until 1779" removed), bacthuoc_school (year 29 removed: sources give 25/29/39 CE; officials named by Toan thu are Tich Quang and Nham Dien).
- **Corrected:** tran_work dyke year 1244 -> 1248 (Dinh Nhi / Quai Vac dyke, Toan thu); tran_school (Han Thuyen: Toan thu says a crocodile-repelling text in 1282; "first Nom poem" is later tradition); taysonnguyen_clothing (Minh Mang ordered trousers with a seam for women, not a general skirt ban; years 1822/1827/1828 differ); trinhnguyen_clothing (Le Quy Don only recorded the 1744 order; "precursor of ao dai" is modern view); hiendai_clothing (no decade claim for the ao dai revival).
- **Kept but still disputed:** dongson_house (Ngoc Lu drum houses; popular sources only), dongson_clothing, phở origin (thuocdia_food), Sat That tattoo (one fetched source).
- **Not re-verified (taken from earlier session reads):** ly_clothing 1040, ly_school 1070/1075/1076, holeso_work 1396/1397, Long Bien 1899-1902/1903 (sources conflict: 1902 vs 1903 opening), railway 1936 and trip times, today's Reunification Express time.
