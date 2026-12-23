# Quê em (home_province): research notes

Status: AI draft from recalled public sources. Nothing here was fetched live while writing; `check: true` stays in
`src/data/home_province.json` until a teacher or historian has checked it. Fix mistakes in the data file, then
re-run `tests/home_province_tests.gd`.

## The 34 provincial units (in force since 1 July 2025)
Sources: Nghị quyết 202/2025/QH15 of the National Assembly (12 June 2025) on rearranging provincial units;
Wikipedia, "Danh sách đơn vị hành chính cấp tỉnh của Việt Nam". 63 old units became 34 (11 unchanged, 23 merged;
6 centrally run cities: Hà Nội, Huế, Hải Phòng, Đà Nẵng, Cần Thơ, TP. Hồ Chí Minh). The tests check 11 + 63 = 34 / 63.
Ids of the 11 provinces that `old_names.json` already lists are identical to its `provinces` keys (names are compared in the test);
that table has only 11 real provinces, so the full 34 live in our own file. Map positions (`lat`, `lon`) are rough
points for a schematic map, not seats or borders (merged provinces use a point between their parts).

## Data model (`src/data/home_province.json`)
- `provinces`: id, vi, en, kind (city|province), region, lat, lon, optional `merged` / `merged_en` (old provinces).
- `heritage`: `heritage.json` site id -> province ids. Explicit map instead of text matching, so merges and two-province
  sites (Bạch Đằng: Hải Phòng and Quảng Ninh) are deliberate. The test fails if a site is unmapped.
- `events`: `places.json` place id -> province ids (the places carry the game's episode ids). Same rule.
- `people`: our own figures with a birthplace, `rel` = `born` or `home` (traditional homeland: Hai Bà Trưng, Bà Triệu,
  Trần Hưng Đạo), two source labels each, optional `people_id` linking to `people.json` (checked for dangling ids).
- `facts`: "Em có biết" items, each with two sources.
- Old names come from `old_names.json` items by `prov`.

Excluded on purpose because the birthplace is disputed or uncertain: Nguyễn Trãi, Nguyễn Du, Mai Thúc Loan, Trần Phú,
Hoàng Hoa Thám, Hồ Quý Ly, Lê Hoàn, Nguyễn Trung Trực, Cao Văn Lầu.

## Honest limits
- Source labels are works and sites to check against (Đại Việt sử ký toàn thư, UNESCO lists, Bảo tàng Lịch sử Quân sự,
  provincial portals, Wikipedia, "Từ điển nhân vật lịch sử Việt Nam"), not page-level citations. A reviewer should confirm each.
- Not every province has rich content: see the coverage numbers printed by the test. Provinces with fewer than three
  items show what exists plus a "contribute" note; a province with nothing shows only the "chưa có dữ liệu, mời bạn đóng góp" state.
- Quiz questions are generated from this data only (heritage, people, game places): "which province is X in?" and
  "which of these belongs to this province?" with four distinct options; with few own items the rest are filled from other provinces.

## Fact-check pass (searched live, Dec 2026)
- Province table: matched clause by clause with Nghị quyết 202/2025/QH15 Điều 1 (luatvietnam.vn, thuvienphapluat.vn; adopted 12/6/2025, 28 provinces + 6 cities, 23 merged + 11 unchanged). No change needed.
- Corrected: Nguyễn Khuyến (born at maternal home Hoàng Xá, Ý Yên, Nam Định; paternal home Yên Đổ) now `home`; Chu Văn An (birth year unrecorded; home village Văn/Thanh Liệt) `home`; Đinh Bộ Lĩnh (sources differ on Hoa Lư vs Gia Viễn) `home`; Bùi Thị Xuân (thin sources) `home`; Phan Châu Trinh (Tây Lộc, now Tam Lộc, Phú Ninh).
- Corrected facts: Fansipan 3.147 m (2019 resurvey; 3.143 m is the 1909 figure); Lai Châu hydropower inaugurated 20/12/2016; Hát Xoan 2011 urgent list, moved to Representative List 2017; Bắc Sơn uprising 27/9/1940 and Đội du kích Bắc Sơn wording.
- Unverified in this pass (kept, widely documented): minor birthplaces of other figures and some festival/heritage facts cite works not page-level; reviewer should still confirm. `check: true` remains.

## Fact-check pass 2 (searched live, Dec 2026)
People (Vietnamese Wikipedia pages fetched, plus news/provincial sources): confirmed as worded: Phan Bội Châu (Đan Nhiễm), Hà Huy Tập, Võ Nguyên Giáp (An Xá), Huỳnh Thúc Kháng, Lê Văn Thịnh, Nguyễn Thái Học (Thổ Tang), Lương Thế Vinh, Trường Chinh, Nguyễn Bỉnh Khiêm, Lê Quý Đôn, Nguyễn Thị Định, Phạm Hùng, Lê Hữu Trác, Lê Lợi, Gia Long, Lý Công Uẩn, Kim Đồng, Quang Trung.
Corrected: Phan Đình Phùng is from Đông Thái, now Đức Thọ (not Hương Sơn); Nguyễn Công Trứ's quê quán is Uy Viễn but Vietnamese Wikipedia says he was born in Quỳnh Côi (now `home`); Phạm Văn Đồng village Thi Phổ Nhất; Trương Vĩnh Ký was born in Cái Mơn (the data said "Cái Mơi", a typo); Trần Hưng Đạo birthplace unsettled (Tức Mặc kept only as ancestral home); Ngô Quyền, Phùng Hưng, Hai Bà Trưng, Bà Triệu now worded as `home` with the dispute noted; Võ Thị Sáu (Phước Thọ or Long Mỹ) and Nguyễn Đình Chiểu (born Gia Định, father's village Bồ Điền) reworded.
Facts confirmed (two sources): Văn Miếu 1070 / Quốc Tử Giám 1076; Hạ Long 1994/2000 (2023 Cát Bà extension added); Huế 1993; Hội An and Mỹ Sơn 1999; Phong Nha 2003; Hoàng thành 2010; Thành nhà Hồ 2011; Tràng An 2014 (a Wikipedia summary said 2016, WHC decision 38COM says 2014); Cát Bà 2004; Cát Tiên 2001 (Đồng Nai biosphere); Quan họ 2009; gong culture 2005/2008; Nhã nhạc 2003; Đờn ca tài tử 2013; Ví Giặm 2014; Hùng Kings 2012; Bàu Trúc 29/11/2022 (urgent list); Đồng Văn 2010 and Non nước Cao Bằng 2018; Đồng Lộc 24/7/1968; Pác Bó 28/1/1941; Tân Trào 16-17/8/1945; Văn Miếu Trấn Biên 1715; Trường Dục Thanh 1910-11; Yersin 1893; Nhà Rồng 5/6/1911; núi Bà Đen 986 m; Ba Tơ 11/3/1945; Thái Nguyên 1917; Ấp Bắc 2/1/1963; Đồng Khởi 17/1/1960; chọi trâu 9/8 âm; Ok Om Bok; Nhà tù Sơn La 1908; Chi Lăng 1427; Ponagar 8th century; Phố Hiến saying.
Reworded: f048 (the order in which tanks 843 and 390 hit the gate is disputed between sources, so the fact no longer says which was first), f046 (Buôn Đôn no longer holds elephant races), f062 ("thập vịnh" is the name sources give), f031.
Still not confirmed by a second source in this pass: Bà Chúa Xứ festival dates, Lý Sơn garlic, Sa Đéc flowers, Cái Răng market, nhãn lồng, Bảo tàng Quang Trung, ATK Định Hóa, Luy Lâu/Đông Hồ wording, Hà Tiên thập vịnh authorship detail, Lê Lợi Chủ Sơn alternative, Kim Đồng/Nguyễn Văn Cừ commune-level detail.
Heritage/events maps: place ids were checked for province membership only by knowledge of modern geography (all sites sit in the province shown after the 2025 mergers; Bạch Đằng spans Hải Phòng and Quảng Ninh). Not individually sourced.
