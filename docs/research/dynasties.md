# dynasties - Gia phả triều đại (dynasty chart and "who came next" quiz)

Status: AI-drafted from secondary sources (Wikipedia vi/en, project research notes). No primary chronicle read. NEEDS TEACHER / HISTORIAN REVIEW before release (`check: true` in `src/data/dynasties.json`).
Rule used: a date is shown as a single year only when the sources checked agree; otherwise the range is shown and the card says scholars differ. Every `years` string in the data file is traced below.

Sources used (fetched in this pass):
- https://en.wikipedia.org/wiki/List_of_Vietnamese_dynasties (table of periods, quốc hiệu, disputed ends)
- https://en.wikipedia.org/wiki/H%E1%BB%93ng_B%C3%A0ng_dynasty (legendary; traditional 2879-258 BCE; capital Phong Châu per Toàn thư; earliest Văn Lang mentions are Chinese texts of the 7th-9th c.)
- https://en.wikipedia.org/wiki/Ng%C3%B4_dynasty (939-965 per most of the page, a section heading says 968; Dương Tam Kha 944-950; Xương Văn 950-965)
- https://en.wikipedia.org/wiki/Tr%E1%BA%A7n_dynasty (1225-1400; Thăng Long, Thanh Hóa 1397-1400; first reigns 1226-1258, 1258-1278, 1278-1293, 1293-1314)
- https://en.wikipedia.org/wiki/T%C3%A2y_S%C6%A1n_dynasty (1778-1802; rulers; capitals Đồ Bàn, Phú Xuân)
- https://en.wikipedia.org/wiki/Later_L%C3%AA_dynasty (Primitive Lê 1428-1527, Revival Lê 1533-1789; Đông Kinh = Thăng Long)
- https://vi.wikipedia.org/wiki/B%E1%BA%AFc_thu%E1%BB%99c (phases of Bắc thuộc: c.179 BCE-40; Trưng 40-43; 43-541; Tiền Lý; 602-938/939; Ming 1407-1427; start 207 / 179 / 111 BCE)
- Project notes already in the repo: docs/research/ep01..ep27 (cited below by episode).

## Row by row

| id | shown as | basis |
|---|---|---|
| hong_bang | LEGEND; "traditionally 2879-258 BCE", capital Phong Châu; 18 Hùng kings | en Wikipedia (Hồng Bàng); ep01 note (Phong Châu, 18 reigns). No scientific dates; the game shows the traditional span only as "what the legend says". Archaeology: Phùng Nguyên - Đông Sơn cultures are real, the kings are not documented. |
| thuc | "about 257 - 207 or 179 BCE"; Cổ Loa | ep02 note: Thục Phán defeats last Hùng king c.258-257 BCE; en Wikipedia list gives 257-207; ep03 note: annexation 207 BCE (old histories) or c.179 BCE (modern, from Shiji). Label: legend-disputed (the Thục account comes from old histories). |
| trieu | "about 204 - 111 BCE"; Phiên Ngung (Panyu, Guangzhou) | ep02/ep03 notes: Nam Việt founded c.204 BCE (an infobox gives 183, text 204: "about 204"), capital Phiên Ngung; Han destroys Triệu in 111 BCE (en list; vi Bắc thuộc). Dispute shown: Lê Văn Hưu and Toàn thư counted it as our dynasty, modern historians treat it as foreign (ep03 note, en list). |
| bac_thuoc | "about 179 BCE (some 207 or 111 BCE) - 938" | vi Wikipedia Bắc thuộc and ep03 note: start 207 / c.179 / 111 BCE. End 938 (Bạch Đằng; Ngô Quyền king in 939). |
| bt1 | "about 179 BCE - 40" | vi Wikipedia Bắc thuộc (first period c.179 BCE - 40). |
| trung | 40-43; Mê Linh | ep04 note: 40-43; Trưng Trắc king, capital Mê Linh, independent a little over three years. |
| bt2 | 43-541; includes Bà Triệu 248 | vi Wikipedia (second period 43-541); ep05: year 248. |
| tien_ly | 544-602; Vạn Xuân; Long Biên | ep06 note: 544 founding; 571 Lý Phật Tử takes the throne; 602 Sui, Lý Phật Tử surrenders (hoc247 says 603). Triệu Quang Phục's enthronement (548/550/555) is not shown. Capital Long Biên (most sources; Tô Lịch area in one source, both noted). |
| bt3 | 602 - 938 (Mai Thúc Loan 722; Phùng Hưng c.776-791) | vi Wikipedia (602-938/939). ep07 note: Mai revolt 722 (713 per some textbooks); Phùng Hưng 776/782-791, death 791 vs 802: shown as "sources differ"; 679 Tang sets up the An Nam Protectorate. |
| tu_chu | 905-938 | ep08 note: Khúc Thừa Dụ takes Đại La 905; Khúc Hạo 907-917; fall of the Khúc 930 (Toàn thư: 923). ep10 note: Dương Đình Nghệ drives out Southern Han 931, killed 937 by Kiều Công Tiễn. |
| ngo | 939-965 (some sources to 968); Cổ Loa | en Wikipedia Ngô dynasty; history-bible (939 xưng vương, Cổ Loa). Dương Tam Kha usurper 944-950 (ep10/ep12 notes). Reign years (Ngô Quyền 939-944, Xương Văn 950-965) from the same page. |
| dinh | 968-980; Đại Cồ Việt; Hoa Lư | ep12 note (968, Đại Cồ Việt, Hoa Lư); ep13 note (980 Lê Hoàn raised to throne). 12 warlords start 944 (vi) vs 965 (en): stated on the card. |
| tien_le | 980-1009; Hoa Lư | ep13 note (980; defeat of Song 981); ep14 note (Lê Long Đĩnh dies Nov 1009). Reign years of each king NOT shown (not verified). |
| ly | 1009-1225; Thăng Long (from 1010) | ep14 note: enthroned 20/21 Nov 1009, move to Thăng Long 1010 (edict date 1009 vs autumn 1010), dynasty to 1225. Name Đại Việt from 1054 (en list). Lý Công Uẩn 974-1028 (people.json). |
| tran | 1225-1400; Thăng Long, Thanh Hóa 1397-1400 | en Wikipedia Trần; scov.gov.vn title "Nhà Trần 175 năm 1225-1400". Founding at the very end of 1225 (en gives 31 Dec 1225 in text, Jan 1225 in the infobox: the card says "end of 1225"). |
| ho | 1400-1407; Đại Ngu; Tây Đô | ep17b note: accession 22/23 March 1400; abdication to Hán Thương Dec 1400 / Jan 1401 (sources differ); Hồ Quý Ly and Hán Thương captured June 1407. Capital: Tây Đô (Thanh Hóa), the Stone Citadel (ep17b). |
| minh_thuoc | 1407-1427 | ep17b / ep18 notes: Ming rule as province Giao Chỉ 1407-1427/28; Lê Lợi enthroned 29 Apr 1428. |
| le_so | 1428-1527; Thăng Long (Đông Kinh) | ep18 note (29 Apr 1428), ep19 note, en Later Lê. Lê Thánh Tông reign 1460-1497 (ep19 year). Ends 1527 when Mạc Đăng Dung forces Lê Cung Hoàng to abdicate (ep19b note; June 1527 per vi Wikipedia). |
| mac | 1527-1592 (Mạc kept Cao Bằng to 1677) | ep19b note. en Wikipedia gives 1592 in one table and 1677 in another: both shown. |
| le_trung_hung | 1533-1789 | ep19b note (1533 Nguyễn Kim sets up Lê Trang Tông; after 1592 Lê kings are figureheads and Trịnh lords hold power); en Later Lê (Đông Kinh capital from 1592; Tây Kinh before). End 1789 (Lê Chiêu Thống flees; ep21 note). |
| trinh_nguyen | war 1627-1672 (some foreign books 1673); Nguyễn lords to about 1776-1777 | ep19b note (seven campaigns 1627-1672; peace 1673 in en Wikipedia; Gia Định fell 1776 (en) / 1777 (vi), Nguyễn lords ended). Trịnh power from 1592 (ep19b). The start of the Nguyễn lords' rule in the south is NOT dated (not verified). |
| tay_son | 1778-1802 (uprising from 1771) | ep20 note (1771 start, 1778 Nguyễn Nhạc emperor, Quy Nhơn); en Tây Sơn (rulers: Thái Đức 1778-1788, Quang Trung 1788-1792, Cảnh Thịnh 1792-1802; Phú Xuân from 1788). ep21 note: Quang Trung proclaimed 22 Dec 1788. |
| nguyen | 1802-1945; Phú Xuân (Huế) | ep22 note (1 June 1802 Gia Long, Phú Xuân; "Việt Nam" Feb 1804); ep24 note (Bảo Đại abdication ceremony 30 Aug 1945; edict date 25 vs 28 Aug). |
| modern | from 2 Sept 1945 | ep24 note (Declaration 2/9/1945, Ba Đình, Hà Nội); ep26 note (2 July 1976: name Socialist Republic of Viet Nam, capital Hà Nội). Not a dynasty: the card says so. |

## "Who came next" pairs used in the quiz
hong_bang -> thuc; thuc -> trieu; trieu -> bac_thuoc; bac_thuoc -> ngo; ngo -> dinh; dinh -> tien_le; tien_le -> ly; ly -> tran; tran -> ho; ho -> minh_thuoc; minh_thuoc -> le_so; tay_son -> nguyen; nguyen -> modern.
Mạc, Lê trung hưng and Trịnh-Nguyễn overlap in time, so they are never a question or a right answer; they only appear as wrong options (never next to the right one in a way that could be right).
The Thục -> Triệu step follows the order of events (Triệu Đà annexes Âu Lạc, ep03); the exact year of annexation is disputed and is stated on the card.

## Needs teacher review
- Every row above (AI draft, secondary sources only).
- Hồng Bàng traditional span, shown only as "what tradition says".
- Ngô end year 965 vs 968; Tiền Lê rulers; the "Thăng Long = Đông Kinh" wording.
- Bắc thuộc phase boundaries follow vi Wikipedia, not a specific textbook (the page itself says some sources use three phases).
