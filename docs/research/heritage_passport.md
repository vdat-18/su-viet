# Heritage Passport (hp_) - research notes

Draft, needs a teacher's review. Feature: src/ui/heritage_passport.gd, data src/data/heritage_passport.json.
The 40 sites, their ids, coordinates and main facts come from src/data/heritage.json (read-only, checked earlier).
This round only adds: 2 on-site observation questions per site, a "good to know" line, the 2025 province id(s)
and the source list. Every site entry lists >= 2 URLs in its own `sources` field (the first one is the heritage.json
source, carried over and not re-read this round; the others are pages seen in this round's searches).
No opening hours, prices or ticket claims are made anywhere (they change); the screen says to ask at the gate.

## Method
Each added fact was checked with at least two independent pages (WebSearch result pages: government and
provincial tourism sites, national press, Wikipedia, UNESCO tentative list). Where sources disagree the text
says so or the detail was dropped.

## Facts added this round and what supports them
- Hung Temple: temples Ha, Trung, Thuong and Gieng on Nghia Linh; Thuong highest (vnexpress "bau vat o den Hung"; greensm den-hung-vuong). Festival 10th of 3rd lunar month: heritage.json.
- Co Loa: three enclosures inner/middle/outer (UNESCO tentative list 7056; Hanoi Times). English Wikipedia describes the layout slightly differently (two outer ramparts plus the inner citadel): the question uses the UNESCO wording. Thuong Temple of An Duong Vuong with a bronze statue (Hanoi Times, other tourism pages).
- Hat Mon: temple at the mouth of the Hat (Day) river dedicated to the Trung sisters (Nhan Dan; Hanoi Dept of Culture page).
- Me Linh / Trung sisters: 40 CE start, 43 CE end (Nhan Dan; Vietnam Tourism); some pages give 41-42 for Ma Vien's campaign.
- Nua Mountain: base of Lady Trieu's 248 revolt (Bao Phap Luat; VOV). Elephant is folk detail, flagged as such. Several pages disagree about which temple is "the" Ba Trieu temple.
- My Son: towers of brick; how bricks were bonded still debated; damage from 20th-century wars (Vietnam Tourism; WMF).
- Po Nagar: four towers remain out of seven or eight; goddess Po Nagar / Thien Y A Na (Khanh Hoa tourism site; Fodor's).
- Oc Eo: at the foot of Ba The mountain; trade with India; Roman gold medallion(s), provenance debated (Ancient History Sites; Cyberleninka paper; others).
- Duong Lam: laterite (da ong) houses, Mong Phu gate of laterite with ironwood doors (VnExpress; Bao Lam Dong). Phung Hung and Ngo Quyen: heritage.json.
- Hoa Lu: two main temples of King Dinh and King Le (VietnamPlus; mia.vn). Limestone setting: heritage.json.
- Thang Long: Kinh Thien dragon steps survived the French demolition of 1886 (VietnamNet; VietnamPlus). The carving date is disputed (1467 versus 16th-17th century), so no date is given.
- Temple of Literature: 82 steles on stone turtles (Hanoi Times; English Wikipedia). Founding 1070 and school 1076: heritage.json.
- Nhu Nguyet: first line of Nam quoc son ha; authorship and date still debated (Wikipedia; Bao Phap Luat on Den Xa).
- Bach Dang: tidal river and stake tactic, 1288 stake fields such as Yen Giang (Dai Doan Ket; Wikipedia). One 2020 news item suggests a stake field may relate to 938: only a hypothesis, not used.
- Van Don: island group, trading port founded 1149 (Wikipedia; Bao Dau Tu).
- Chi Lang: narrow valley ambush, general Liu Sheng killed 1427, old chronicles say at Ma Yen mountain (Wikipedia; Tien Phong). Details of the bridge story come from a propaganda outline and were not used.
- Ho Citadel: south gate with three arched openings, one each for other gates, stone blocks without mortar; block sizes and weights differ by source, so none given (Vietnam Tourism; VietNamNet; UNESCO).
- Lam Kinh: Vinh Lang stele on a stone turtle, text composed by Nguyen Trai (Bao Van Hoa; VietNamNet).
- Hoi An: monkey and dog statues at the bridge ends; which end differs by source (Wikipedia; Lonely Planet; other pages).
- Ha Tien: Mac Cuu offered the land in 1708 and was named Tong binh; some pages say 1707 for the earlier submission (Wikipedia Mac Cuu; Principality of Ha Tien).
- Tay Son: three brothers, 1771; Quang Trung Museum on the brothers' former home compound (Wikipedia; Saigoneer).
- Rach Gam: Tien River ambush, early 1785, led by Nguyen Hue; the exact date varies (18/19 or 20 January 1785) so only "early 1785" is used (Giao Duc; Nhan Dan). English Wikipedia places the site in Dong Thap while Vietnamese press says Tien Giang; since 1 July 2025 Tien Giang is part of Dong Thap, so the new province is Dong Thap.
- Ngoc Hoi, Dong Da: festival on the 5th day of Tet, Qing army defeated 1789 (VnExpress; SGGP; Bao Van Hoa).
- Hue: Meridian Gate has five doors, the middle one for the emperor (English Wikipedia; Vietnamese Wikipedia via Wikiwand).
- Da Nang 1858: 1 September 1858, fleet anchored by the Son Tra (Tien Sa) peninsula; invaders could not advance beyond ship guns (English Wikipedia; VietNamNet). Troop and casualty numbers differ and are not used.
- Yen The: De Tham killed in 1913 (heritage.json; Bao Phap Luat; Bao Lao Cai).
- Yen Bai: night of 9-10 February 1930; Nguyen Thai Hoc executed (Bao Lao Cai; Wikipedia). The "good to know" and question text avoid contested judgments.
- Nghe-Tinh Soviets: 12 September 1930 march at Hung Nguyen; one source gives about 8000 peasants (Bao Nghe An; Ha Tinh tourism page).
- Pac Bo: Lenin stream, Karl Marx mountain, by the Chinese border, May 1941 Central Committee meeting (Nhan Dan; VnExpress; heritage.json).
- Tan Trao: modest stilt communal house (no construction year stated: sources conflict, 1923 could not be verified), congress 16-17 August 1945 (one source says 14-15, so no date is stated), departure ceremony under the banyan (Nhan Dan special; Thuong hieu & Cong luan).
- Ba Dinh: flagpole at the centre, Mausoleum on the west side, 2 September 1945 declaration (Wikipedia; Government portal).
- Dien Bien Phu: 56 days, 13 March - 7 May 1954 (heritage.json); De Castries bunker and Hill A1 as sites (VnExpress; Kien Thuc). Distances between them differ by source and are not given.
- Hien Luong: Ben Hai River along the 17th parallel, division 1954-1975 (Wikipedia; Nhan Dan).
- Vinh Moc: three levels (VOV says 13, 15 and 23 m; Frommer's up to 20 m; Dantri 8-23 m: depths not given), wells and family rooms; babies born inside (VOV; Wikipedia).
- Quang Tri Citadel: 81 days and nights, 28 June - 16 September 1972; floating flowers on the Thach Han (Dai Doan Ket; heritage.json).
- Cu Chi: small camouflaged entrances, long smoke channels at the Hoang Cam kitchen (Wikipedia; Rough Guides). Kitchen details are the weakest-sourced item (travel pages); the answer is kept general.
- Buon Ma Thuot: coffee capital, 10 March 1975 attack (Wikipedia Ho Chi Minh Campaign; VietNamNet coffee museum article; heritage.json).
- Independence Palace: Reunification Hall; tanks entered on 30 April 1975 and President Duong Van Minh announced surrender. The palace tanks on display were NOT used: sources disagree on which tank first breached the gate.
- Nui Do: only the province (Thanh Hoa) is stated; district and distance dropped because sources disagree on the ward/commune and districts were abolished on 1 July 2025 (mia.vn; heritage.json). Chipped stone technique: heritage.json (search found no detailed page on the Nui Do tools, so no tool-type claim is made).

## Provinces (1 July 2025, 34 units)
Province ids in the file are new-structure names. Sites in merged provinces: My Son and Hoi An (Da Nang, ex-Quang Nam), Tay Son (Gia Lai, ex-Binh Dinh), Yen The and Nhu Nguyet (Bac Ninh, ex-Bac Giang area), Rach Gam (Dong Thap, ex-Tien Giang), Ha Tien (An Giang, ex-Kien Giang), Yen Bai (Lao Cai), Tan Trao (Tuyen Quang, ex-Ha Giang merged). Bach Dang lists both Hai Phong and Quang Ninh. Hue is a centrally run city (Thanh pho Hue).

## Not verified / for the reviewer
- Nhu Nguyet in Bac Ninh: heritage.json only says "Cau River area"; the Xa temple pages place the line near Yen Phong, Bac Ninh. Please confirm.
- heritage.json says the Van Mieu steles joined UNESCO Memory of the World in 2011; one page seen this round says 2010. Not used here; check.
- Hoi An bridge animals and Vinh Moc depths vary by source, and the text says so.
