# Women in Vietnamese history (route women_history)

AI draft from public sources, needs a teacher's review. Researched 2026-12 with web searches; each entry below lists the sources used in `src/data/women_history.json`. Facts that sources disagree on are kept in the entry's `note` and shown on the profile screen.

Labels: true = verified history (core facts agree across sources); disputed = real person but role or details debated; tradition = local tradition without firm records; legend = story, not verified.

Dropped for lack of two reliable sources: Po Sah Inu (Champa; searches gave only folklore and conflicting identifications), Phùng Thị Chính (only an English mirror page and a retelling of legends), Mẹ Suốt (several different women share that title), Hà Thị Quế (one source), Lê Thị Hồng Gấm (nothing found), Ngô Thị Tuyển (not researched).

Links to game data: `episode` is an id in src/data/episodes/index.json; `person` is an id in src/data/people.json. Both are checked by tests/women_history_tests.gd.

## Entries

### Âu Cơ (au_co, era e1, label legend)
- Dates: thời Hùng Vương (truyền thuyết)
- Episode: ep01_hongbang; person: -
- Sources: Lĩnh Nam chích quái, truyện Hồng Bàng thị; Đại Việt sử ký toàn thư, Ngoại kỷ; Wikipedia (en): Âu Cơ
- Disagreements / caveats: Đây là truyền thuyết, không phải sự kiện sử học đã được kiểm chứng. Các bản kể khác nhau về nguồn gốc của bà.

### Trưng Trắc (trung_trac, era e1, label true)
- Dates: mất năm 43
- Episode: ep04_haibatrung; person: trung_sisters
- Sources: Đại Việt sử ký toàn thư, Ngoại kỷ; Wikipedia (en): Trưng sisters; Báo Nhân Dân: Hai Bà Trưng
- Disagreements / caveats: Cách hai bà mất được chép khác nhau: sử Việt chép tự vẫn ở sông Hát năm 43, một số sử Trung Quốc chép bị bắt và chém. Bài thề bốn câu gán cho bà có trong sách thế kỷ XVII, không phải tư liệu đương thời.

### Trưng Nhị (trung_nhi, era e1, label true)
- Dates: mất năm 43
- Episode: ep04_haibatrung; person: trung_sisters
- Sources: Đại Việt sử ký toàn thư, Ngoại kỷ; Wikipedia (en): Trưng sisters; Báo Nhân Dân: Hai Bà Trưng
- Disagreements / caveats: Cách hai bà mất được chép khác nhau giữa sử Việt và một số sử Trung Quốc.

### Lê Chân (le_chan, era e1, label tradition)
- Dates: thế kỷ I (không rõ năm sinh, mất)
- Episode: ep04_haibatrung; person: -
- Sources: Báo Nhân Dân: Lễ hội Nữ tướng Lê Chân; Báo Tiền Phong: Khai mạc lễ hội Nữ tướng Lê Chân; Báo Pháp luật: Sự tích truyền kỳ về nữ tướng quân miền biển diệt giặc
- Disagreements / caveats: Truyền thống địa phương dựa trên thần tích; quê quán và năm sinh của bà chưa có sử liệu chắc chắn và các nguồn ghi khác nhau.

### Bà Triệu (Triệu Thị Trinh) (ba_trieu, era e1, label disputed)
- Dates: khoảng 226 – 248
- Episode: ep05_batrieu; person: ba_trieu
- Sources: Đại Việt sử ký toàn thư, Ngoại kỷ; Wikipedia (en): Lady Triệu; Bảo tàng Thanh Hóa: Bà Triệu (226–248)
- Disagreements / caveats: Năm sinh (225 hoặc 226) và cách bà mất khác nhau giữa các sách. Lời nói nổi tiếng và các chi tiết về ngoại hình được ghi trong sách đời sau, nhiều chi tiết mang tính truyền thuyết.

### Dương Vân Nga (duong_van_nga, era e2, label true)
- Dates: sinh năm 942 hoặc 952 – mất năm 1000
- Episode: ep13_lehoan981; person: le_hoan
- Sources: Đại Việt sử ký tiền biên; Wikipedia (en): Dương Vân Nga; Bài nghiên cứu về Dương Thái hậu trên Tạp chí VJOL (vjol.info.vn)
- Disagreements / caveats: Năm sinh và quê quán khác nhau giữa các sách; sử gia đời sau còn bàn về danh hiệu và chuyện riêng của bà.

### Nguyên phi Ỷ Lan (y_lan, era e2, label true)
- Dates: thế kỷ XI–XII (năm sinh, mất chưa chắc chắn)
- Episode: ep15_lythuongkiet1077; person: -
- Sources: Đại Việt sử ký toàn thư, Bản kỷ (đời Lý Thánh Tông); Wikipedia (en): Ỷ Lan; Báo Đại Đoàn Kết: Thái hậu Ỷ Lan, người phụ nữ vĩ đại
- Disagreements / caveats: Năm sinh và năm mất của bà ít chắc chắn. Tên "Ỷ Lan" là tên gọi dân gian; truyền thuyết về bà (như được gọi là Quan Âm) không phải sử liệu.

### Lý Chiêu Hoàng (ly_chieu_hoang, era e2, label true)
- Dates: 1218 – 1278
- Episode: -; person: -
- Sources: Đại Việt sử ký toàn thư, Bản kỷ; Wikipedia (en): Lý Chiêu Hoàng; Báo VTC News: Ai là nữ hoàng đầu tiên trong sử Việt
- Disagreements / caveats: Một số sách ghi bà lên ngôi năm 1224, một số ghi 1225; tuổi của hai vợ chồng cũng được ghi hơi khác nhau.

### Công chúa An Tư (an_tu, era e2, label disputed)
- Dates: thế kỷ XIII (không rõ năm sinh, mất)
- Episode: ep16_diephong_mongnguyen; person: -
- Sources: Đại Việt sử ký toàn thư, Bản kỷ; Lê Tắc, An Nam chí lược; Wikipedia (en): An Tư
- Disagreements / caveats: Toàn thư chép ngắn gọn và không nói rõ năm tháng hay việc kết hôn; năm (khoảng 1282 hoặc 1285) và chuyện hôn nhân chỉ xuất hiện ở các nguồn khác, chưa được xác nhận chắc chắn.

### Công chúa Huyền Trân (huyen_tran, era e2, label true)
- Dates: khoảng 1287–1289 – 1340
- Episode: ep04b_champa; person: -
- Sources: Đại Việt sử ký toàn thư, Bản kỷ; Wikipedia (en): Huyền Trân; Báo VOH: Huyền Trân công chúa và cuộc hôn nhân với vua Chế Mân
- Disagreements / caveats: Năm sinh được ghi là 1287 hoặc 1289. Các chi tiết về chuyến trở về sau khi Chế Mân mất được kể khác nhau, một phần là truyền thuyết.

### Nguyễn Thị Lộ (nguyen_thi_lo, era e3, label disputed)
- Dates: thế kỷ XV (mất sau năm 1442)
- Episode: -; person: nguyen_trai
- Sources: Đại Việt sử ký toàn thư, Bản kỷ (đời Lê Thái Tông); Wikipedia (en): Lê Thái Tông; Báo Pháp luật: Lệ Chi Viên đâu chỉ là thảm án
- Disagreements / caveats: Đây là một vấn đề còn tranh luận: sử cũ quy tội cho bà, còn hội thảo khoa học năm 2002 và nhiều nhà nghiên cứu cho rằng bà và Nguyễn Trãi không liên quan đến cái chết của vua. Thân thế và chức danh chính xác của bà cũng chưa thống nhất.

### Nguyễn Thị Duệ (nguyen_thi_due, era e3, label disputed)
- Dates: 1574 – 1654 (theo một số sách)
- Episode: -; person: -
- Sources: Wikipedia (en): Nguyễn Thị Duệ; Báo Pháp luật: Nữ trạng nguyên duy nhất trong lịch sử khoa bảng Việt Nam; Báo Người Quan Sát: Nữ tiến sĩ Nho học đầu tiên và duy nhất
- Disagreements / caveats: Năm thi (1594 hay khác), năm mất và nhiều chi tiết (như chuyện giả trai) khác nhau giữa các sách và có yếu tố truyền thuyết. Tư liệu Hán Nôm xưa nhất về bà có niên đại 1653.

### Công nữ Ngọc Vạn (ngoc_van, era e3, label disputed)
- Dates: khoảng 1605 – 1656
- Episode: ep19c_namtien; person: -
- Sources: Wikipedia (en): Nguyễn Phúc Ngọc Vạn; Wikipedia (en): Chey Chettha II; Wikipedia (en): Nguyễn Phúc Nguyên
- Disagreements / caveats: Năm kết hôn được ghi là 1618 hoặc 1620; sử gia còn bàn về chi tiết. Phần nói bà thúc đẩy việc nhường Sài Gòn là quan điểm trong sử Campuchia, chưa phải kết luận chắc chắn.

### Đoàn Thị Điểm (doan_thi_diem, era e3, label disputed)
- Dates: 1705 – 1748 (một số sách ghi 1746)
- Episode: -; person: -
- Sources: Báo Đại Đoàn Kết: Hồng Hà nữ sĩ; Wikipedia (en): Chinh phụ ngâm; Wikipedia (fr): Đoàn Thị Điểm
- Disagreements / caveats: Ai là người dịch bản Nôm lưu truyền ngày nay còn tranh luận: có ý kiến cho là Đoàn Thị Điểm, có ý kiến cho là Phan Huy Ích. Năm mất ghi 1748 hoặc 1746.

### Bùi Thị Xuân (bui_thi_xuan, era e4, label true)
- Dates: mất năm 1802
- Episode: ep20_taysonraygam; person: -
- Sources: Wikipedia (en): Bùi Thị Xuân; Wikipedia (en): Trần Quang Diệu; Wikipedia (en): Vietnamese Civil War of 1789-1802
- Disagreements / caveats: Chuyện bà cứu Trần Quang Diệu khỏi hổ là truyền thuyết. Cách bà bị hành quyết được kể không thống nhất.

### Công chúa Lê Ngọc Hân (le_ngoc_han, era e4, label true)
- Dates: 1770 (hoặc 1771) – 1799
- Episode: ep21_quangtrung1789; person: quang_trung
- Sources: Wikipedia (en): Lê Ngọc Hân; Tạp chí Khoa học và Công nghệ (stdj.scienceandtechnology.com.vn): nghiên cứu về Ai tư vãn; Báo Người Quan Sát: Công chúa lấy hai vị vua của hai triều đại
- Disagreements / caveats: Năm sinh được ghi 1770 hoặc 1771; năm viết Ai tư vãn là khoảng 1792.

### Hồ Xuân Hương (ho_xuan_huong, era e4, label disputed)
- Dates: khoảng 1772 – khoảng 1822
- Episode: -; person: -
- Sources: Wikipedia (en): Hồ Xuân Hương; Poets.org: Hồ Xuân Hương; Báo VietnamNet: Người phụ nữ Việt Nam được UNESCO vinh danh
- Disagreements / caveats: Hầu hết chi tiết cuộc đời bà (năm sinh, năm mất, gia đình, quê quán) còn tranh luận; một số bài thơ gán cho bà có thể không phải của bà.

### Bà Huyện Thanh Quan (Nguyễn Thị Hinh) (ba_huyen_thanh_quan, era e4, label true)
- Dates: nửa đầu thế kỷ XIX (không rõ năm sinh, mất)
- Episode: -; person: -
- Sources: Wikipedia (en): Bà Huyện Thanh Quan; Báo VOH: Những bài thơ Bà Huyện Thanh Quan sống mãi với thời gian; Ngữ văn 8, Kết nối tri thức: tác giả Qua Đèo Ngang
- Disagreements / caveats: Năm sinh, năm mất và năm sáng tác từng bài thơ không rõ; việc gán các bài thơ cho bà dựa vào truyền thống.

### Thái hoàng thái hậu Từ Dụ (tu_du, era e4, label true)
- Dates: 1810 – 1901 (một số sách ghi 1902)
- Episode: ep22_phapxamluoc1858; person: -
- Sources: Wikipedia (en): Từ Dụ; Báo Znews: Chuyện bà Từ Dũ dạy vua Tự Đức; Báo Pháp luật: Bệnh viện Phụ sản lớn nhất phía Nam mang tên vị Hoàng thái hậu
- Disagreements / caveats: Tên gọi viết là Từ Dụ (chính thức) hoặc Từ Dũ (dân gian). Năm mất được ghi 1901 hoặc 1902.

### Sương Nguyệt Anh (suong_nguyet_anh, era e5, label true)
- Dates: 1864 – 1921 (có sách ghi 1922)
- Episode: -; person: -
- Sources: Báo Người Quan Sát: Nữ tổng biên tập đầu tiên của báo chí Việt Nam; Báo Đại Đoàn Kết: Nữ sĩ Sương Nguyệt Anh được Google vinh danh; Tạp chí Giáo dục: Báo Nữ giới chung và sự giáo dục nữ giới đầu thế kỷ XX
- Disagreements / caveats: Tên khai sinh được ghi là Nguyễn Xuân Khuê, Nguyễn Thị Khuê hoặc Nguyễn Thị Ngọc Khuê; năm mất ghi 1921 hoặc 1922.

### Đạm Phương nữ sử (dam_phuong, era e5, label true)
- Dates: 1881 – 1947
- Episode: -; person: -
- Sources: Wikipedia (en): Đạm Phương; Báo Nhân Dân: Đạm Phương nữ sử - Vấn đề phụ nữ ở nước ta; Tạp chí VJOL: Nữ công học hội
- Disagreements / caveats: Ngày sinh và ngày mất cụ thể được ghi khác nhau giữa các nguồn.

### Cô Giang (Nguyễn Thị Giang) (co_giang, era e5, label true)
- Dates: 1906 – 1930
- Episode: ep23b_1930; person: nguyen_thai_hoc
- Sources: Wikipedia (en): Cô Giang; Vietnammonpaysnatal.fr: Yên Bái (Nguyễn Thái Học - Cô Giang); Wikipedia (vi): Cô Giang
- Disagreements / caveats: Nơi và ngày bà mất được ghi khác nhau (khoảng ngày 18/6/1930); nhiều sách chép bà tự kết thúc cuộc đời vì đau buồn.

### Bà Hoàng Thị Loan (hoang_thi_loan, era e5, label true)
- Dates: 1868 – 1901
- Episode: -; person: ho_chi_minh
- Sources: Wikipedia (en): Hoàng Thị Loan; Báo Nghệ An: Thân mẫu của Chủ tịch Hồ Chí Minh; Cổng thông tin Thừa Thiên Huế: Di tích Bà Hoàng Thị Loan
- Disagreements / caveats: Ngày mất ghi khác nhau chút ít (10/2/1901 dương lịch theo một nguồn); nơi đặt mộ được dời nhiều lần.

### Nguyễn Thị Minh Khai (nguyen_thi_minh_khai, era e5, label true)
- Dates: 1910 – 1941
- Episode: ep23b_1930; person: -
- Sources: Wikipedia (en): Nguyễn Thị Minh Khai; Báo Tiền Phong: Con gái cố Tổng Bí thư Lê Hồng Phong mong xác định nơi an nghỉ của mẹ; Báo Sài Gòn Giải Phóng: Tiếng mõ Nam Lân
- Disagreements / caveats: Ngày sinh (30/9 âm lịch hay 1/11/1910) và ngày hy sinh (26 hoặc 28/8/1941) được ghi khác nhau; nơi an nghỉ chưa được xác định.

### Nguyễn Thị Thập (nguyen_thi_thap, era e6, label true)
- Dates: 1908 – 1996
- Episode: -; person: -
- Sources: Báo Đại biểu Nhân dân: Nguyễn Thị Thập - người phụ nữ Việt Nam tiêu biểu của thế kỷ XX; Wikipedia (en): Nguyễn Thị Thập
- Disagreements / caveats: Các nguồn ghi khác nhau về năm giữ từng chức vụ (Chủ tịch Hội Liên hiệp Phụ nữ khoảng 1955/56–1974); trang Wikipedia tiếng Anh còn thiếu nguồn dẫn.

### Võ Thị Sáu (vo_thi_sau, era e6, label true)
- Dates: 1933 – 1952
- Episode: ep24b_khangchien1946; person: -
- Sources: Wikipedia (en): Võ Thị Sáu; Báo Pháp luật: Trang trọng Lễ giỗ nữ Anh hùng Võ Thị Sáu; Báo Znews: Võ Thị Sáu - nữ anh hùng huyền thoại vùng đất Đỏ
- Disagreements / caveats: Tuổi khi mất ghi 18 hoặc 19; một số trang ghi ngày mất khác nhưng hầu hết các nguồn chính thống ghi 23/1/1952. Ngày truy tặng danh hiệu (2 hoặc 3/8/1993) cũng ghi khác nhau.

### Nguyễn Thị Định (nguyen_thi_dinh, era e6, label true)
- Dates: 1920 – 1992
- Episode: ep25b_1954_1973; person: -
- Sources: Wikipedia (en): Nguyễn Thị Định; Báo Nhân Dân: Nữ tướng Nguyễn Thị Định; Báo Tuổi Trẻ: Bà Nguyễn Thị Định là nữ tướng có tài thao lược
- Disagreements / caveats: Ngày sinh ghi 13/2 hoặc 15/3/1920; năm giữ chức Phó Tư lệnh được ghi 1961 hoặc 1965.

### Nguyễn Thị Bình (nguyen_thi_binh, era e6, label true)
- Dates: sinh năm 1927
- Episode: ep25b_1954_1973; person: -
- Sources: Wikipedia (en): Nguyễn Thị Bình; Báo Nhân Dân: Nguyên Phó Chủ tịch nước Nguyễn Thị Bình; Báo Viettimes: Bà Nguyễn Thị Bình, biểu tượng của hòa bình
- Disagreements / caveats: Mục này chỉ ghi năm sinh vì tình trạng hiện nay của bà chưa được xác minh trong các nguồn đã tra.

## Items to verify against primary texts

- Trưng sisters: that some Chinese records say they were beheaded (Hậu Hán thư, Mã Viện truyện) was written from memory and was not confirmed by a search.
- Ỷ Lan: birth and death years are left vague on purpose; the 1069 and 1072 events were confirmed.
- Bùi Thị Xuân: 'captured and put to death in 1802' was confirmed only as 'died in 1802, captured near Nghệ An'; check the manner of death.
- An Tư: year of the event (1282 vs 1285) and whether it was a marriage.
- Nguyễn Thị Lộ: her title in the palace and whether she was a wife or concubine of Nguyễn Trãi.
- Đoàn Thị Điểm: who made the Nôm Chinh phụ ngâm in current circulation.
- Nguyễn Thị Thập: the English Wikipedia page is flagged as lacking citations; office dates vary.
- Nguyễn Thị Bình: only the birth year is stated because her present status was not confirmed.
- Cô Giang: age-sensitive; the profile says only that she died soon after, with the manner in the note.
- Nguyễn Thị Duệ: the exam year and the 'disguised as a man' story are partly legendary.
