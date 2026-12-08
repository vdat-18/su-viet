# Gói rà soát dành cho giáo viên / chuyên gia sử học

Tệp này do `tools/make_review_pack.py` tự sinh (không sửa tay; chạy lại để cập nhật). Bản in được: `docs/teacher-review-pack.html`.

- Dấu vân tay dữ liệu: `e742cd172a01` (đổi khi dữ liệu nguồn đổi).
- Tổng số mục cần rà: **604** (không tính 13 mục ghim ở phần Ưu tiên; chúng trích lại mục đã có).
- Toàn bộ 30 tập đang ở trạng thái "draft": nội dung do AI soạn từ nguồn web (Wikipedia vi/en, báo, tóm tắt sách giáo khoa). Chưa đọc nguyên văn Toàn thư, Cương mục, Tư trị thông giám. Thẻ hư cấu (32 thẻ, nhãn fiction) không phải khẳng định lịch sử nên không đưa vào danh sách.
- Cột rủi ro là suy đoán tự động từ chữ trong nguồn (regex), chỉ để xếp thứ tự ưu tiên; một mục có thể có nhiều nhãn. Người duyệt là người quyết định.

## Cách dùng

1. Đọc phần **Ưu tiên rà soát** trước (rủi ro cao nhất).
2. Với mỗi mục: so "Người chơi thấy" với nguồn; tích **Đúng** hoặc **Cần sửa**, ghi chú ngắn nếu cần.
3. Sửa dữ liệu ở tệp nêu trong mục Vị trí, rồi bỏ nhãn draft / check:true khi đã duyệt xong.

## Bảng tóm tắt (số mục theo tập và theo loại rủi ro)

| Tập / nhóm | Tổng | Một nguồn | Tranh cãi | Số / mốc | Truyền thuyết | Cần người kiểm |
|---|---:|---:|---:|---:|---:|---:|
| ep01 - Hồng Bàng – Văn Lang (Thời dựng nước; Thời Hùng Vương (truyền thuyết)) | 25 | 2 | 5 | 3 | 6 | 1 |
| ep02 - An Dương Vương và thành Cổ Loa (Thời dựng nước; Khoảng 257–179 TCN) | 19 | 1 | 2 | 3 | 7 | 1 |
| ep03 - Triệu Đà và nước Nam Việt (Thời Bắc thuộc; Khoảng 179 TCN) | 15 | 1 | 2 | 4 | 0 | 1 |
| ep04 - Hai Bà Trưng (Thời Bắc thuộc; Năm 40–43) | 19 | 2 | 2 | 5 | 3 | 1 |
| ep05 - Bà Triệu (Thời Bắc thuộc; Năm 248) | 16 | 3 | 5 | 4 | 8 | 1 |
| ep06 - Vạn Xuân 544 (Thời Bắc thuộc; 544) | 22 | 2 | 7 | 7 | 3 | 2 |
| ep07 - Mai Hắc Đế và Bố Cái Đại Vương (Thời Bắc thuộc; 722 và cuối thế kỷ VIII) | 19 | 2 | 5 | 5 | 7 | 2 |
| ep08 - Họ Khúc tự chủ (Thời tự chủ; 905) | 15 | 0 | 6 | 6 | 1 | 1 |
| ep10 - Dương Đình Nghệ đuổi quân Nam Hán (Thời tự chủ; 931) | 27 | 3 | 9 | 12 | 5 | 1 |
| ep11 - Bạch Đằng 938 (Thời tự chủ; Cuối 938) | 4 | 0 | 1 | 1 | 2 | 0 |
| ep12 - Dẹp loạn 12 sứ quân (Thời Đinh – Tiền Lê; Khoảng 965–968) | 15 | 3 | 4 | 3 | 4 | 3 |
| ep13 - Lê Hoàn đánh Tống 981 (Thời Đinh – Tiền Lê; 981) | 19 | 1 | 7 | 5 | 2 | 3 |
| ep14 - Dời đô về Thăng Long (Thời Lý; 1009–1010) | 13 | 1 | 3 | 5 | 5 | 2 |
| ep15 - Lý Thường Kiệt và sông Như Nguyệt (Thời Lý; 1075–1077) | 18 | 3 | 6 | 9 | 2 | 3 |
| ep16 - Diên Hồng và hào khí Đông A (Thời Trần; 1258–1285) | 18 | 4 | 4 | 5 | 0 | 2 |
| ep17 - Bạch Đằng 1288 (Thời Trần; Tháng 4 năm 1288) | 15 | 4 | 6 | 7 | 1 | 3 |
| ep17b - Nhà Hồ và thành Tây Đô (Thời Hồ; 1400–1407) | 22 | 4 | 8 | 13 | 1 | 2 |
| ep18 - Khởi nghĩa Lam Sơn (Thời Lê sơ; 1418–1427) | 20 | 5 | 5 | 9 | 2 | 4 |
| ep19 - Lê Thánh Tông và thời Hồng Đức (Thời Lê sơ; 1460–1497) | 16 | 3 | 3 | 5 | 2 | 1 |
| ep19b - Đất nước chia cắt: Trịnh – Nguyễn (Thời Nam – Bắc phân tranh; 1527–1672) | 24 | 1 | 8 | 13 | 3 | 1 |
| ep20 - Tây Sơn nổi dậy và Rạch Gầm – Xoài Mút (Thời Tây Sơn; 1771–1785) | 12 | 4 | 6 | 7 | 2 | 2 |
| ep21 - Quang Trung và Ngọc Hồi – Đống Đa (Thời Tây Sơn; 1788–1789) | 17 | 5 | 7 | 9 | 4 | 2 |
| ep22 - Đà Nẵng 1858 (Thời Nguyễn và Pháp thuộc; 1802 – 1884) | 16 | 1 | 3 | 11 | 2 | 1 |
| ep23 - Những con đường cứu nước (Thời Nguyễn và Pháp thuộc; 1885 – 1911) | 13 | 0 | 7 | 7 | 2 | 1 |
| ep23b - Ngọn lửa năm 1930 (Thời Nguyễn và Pháp thuộc; 1930 – 1931) | 30 | 5 | 9 | 19 | 9 | 1 |
| ep24 - Tháng Tám 1945 (Thời hiện đại; Tháng 8 – 2/9/1945) | 17 | 2 | 5 | 8 | 2 | 1 |
| ep25 - Điện Biên Phủ 1954 (Thời hiện đại; 13/3 – 7/5/1954) | 21 | 2 | 5 | 10 | 2 | 3 |
| ep25b - Vĩ tuyến 17, Trường Sơn và Hiệp định Paris (Thời hiện đại; 1954 – 1973) | 24 | 1 | 7 | 18 | 3 | 2 |
| ep26 - Mùa xuân 1975 và thống nhất (Thời hiện đại; 1975 – 1976) | 16 | 0 | 4 | 9 | 2 | 2 |
| ep27 - Đổi Mới 1986 (Thời hiện đại; 1986 – 2007) | 13 | 3 | 3 | 7 | 2 | 2 |
| Dữ liệu chung - So sánh hai sự kiện (compare.json, tactics_codex.json) | 31 | 0 | 9 | 24 | 1 | 2 |
| Dữ liệu chung - Gia phả triều đại (dynasties.json) | 31 | 0 | 14 | 25 | 1 | 1 |
| Dữ liệu chung - Hôm nay trong lịch sử (ghi chú nghiên cứu) | 2 | 0 | 2 | 1 | 2 | 1 |
| **Cộng** | **604** | **68** | **179** | **279** | **98** | **56** |

Theo nguồn: Thẻ Codex legend/disputed 45; Từ điển (check:true) 98; Hôm nay trong lịch sử (check:true) 41; Gia phả triều đại 24; So sánh hai sự kiện 8; tactics_codex.json 12; Nhân vật uncertain 5; Địa danh uncertain 10; Ngã rẽ lịch sử (review) 13; Dòng ghi chú nghiên cứu 319; Dòng review-checklist 29.

## Ưu tiên rà soát

Phần A: mục ghim, chọn tay theo review-checklist và ghi chú nghiên cứu (rủi ro cao nhất trước). Phần B: các mục điểm cao nhất tự xếp (điểm = tổng trọng số nhãn, cộng khi người chơi nhìn thấy chữ, trừ khi đã bỏ khỏi game).

### A. Mục ghim

#### [P01] ep21: "khoảng 39 ngày" (cả chiến dịch) và "khoảng 5 ngày" (chặng thần tốc)

- **Nhãn:** true (số tự tính)  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Từ khoảng 22/12/1788, quân Tây Sơn đến Nghệ An (29/11 âm lịch), nghỉ hơn 10 ngày để tuyển quân, đến Tam Điệp ngày 15/1/1789. Chặng thần tốc là từ đêm 30 Tết (25/1) đến mùng 5 (30/1): khoảng năm ngày. Cả chiến dịch kéo dài khoảng 39 ngày.
  > <sub>episodes/ep21_quangtrung1789.json :: codex[3].body.vi</sub>
  > Cả chiến dịch từ Phú Xuân dài khoảng 39 ngày, kể cả những ngày nghỉ tuyển quân.
  > <sub>episodes/ep21_quangtrung1789.json :: quiz[3].explain.vi</sub>
  > Ngoài đời, quân Tây Sơn đi từ Tam Điệp (đêm 30 Tết) đến Thăng Long (mùng 5 Tết) chỉ trong khoảng 5 ngày.
  > <sub>ui/rule_than_toc.json :: tt_intro_history.vi</sub>
- **Nhận định cần kiểm:** Hai con số không có trong nguồn: do tác tử TỰ TÍNH từ mốc ngày. 22/12/1788 (Phú Xuân) đến 30/1/1789 = 39 ngày; đêm 30 Tết 25/1 đến mùng 5 30/1 = 5 ngày. Phép trừ ngày khớp với mốc trong thẻ, nhưng chính các mốc (ngày lên ngôi 25/11 âm lịch, quy đổi dương lịch, giờ vào Thăng Long) vẫn cần đối chiếu sách. [Kiểm tra số học tự động: 22/12/1788 -> 30/1/1789 = 39 ngày; 25/1/1789 -> 30/1/1789 = 5 ngày.]
- **Nguồn:** docs/research/ep21_quangtrung1789.md; docs/review-checklist.md (ep21)
- **Lý do gắn cờ:** review-checklist: "là phép tính của tác tử từ mốc ngày, cần kiểm lại". docs/research/ep21_quangtrung1789.md dòng 13: "Both stated as derived from source dates". Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P02] ep05: nguồn yếu nhất của cả game (Bà Triệu 248, Lục Dận, tuổi/năm sinh)

- **Nhãn:** true / legend  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Cuộc nổi dậy năm 248: Năm 248, người dân Cửu Chân nổi dậy, rồi lan sang Giao Chỉ, chống nhà Đông Ngô. Sách Tam quốc chí của Trung Quốc ghi cuộc nổi dậy này và việc Lục Dận dẹp yên nhưng không nêu tên một người phụ nữ cầm đầu. Bà được nhắc trong các ghi chép khác.
  > <sub>episodes/ep05_batrieu.json :: codex c05_uprising_248 [true]</sub>
  > Lục Dận dẹp cuộc nổi dậy: Nhà Ngô sai tướng Lục Dận sang Giao Châu. Theo sử Trung Quốc, ông vừa dùng quân đội vừa chiêu dụ các thủ lĩnh bằng của cải và lời hứa. Sau vài tháng giao tranh, cuộc nổi dậy bị dẹp. Các sách chép số quân của ông khác nhau.
  > <sub>episodes/ep05_batrieu.json :: codex c05_lu_yin [true]</sub>
  > Bà Triệu là ai?: Bà được gọi là Bà Triệu, Triệu Thị Trinh hay Triệu Ẩu. Tên riêng thật của bà không rõ. Nhiều sách chép bà sinh khoảng năm 226 và mất lúc 21–23 tuổi, nhưng đây là con số không chắc chắn. Quê bà được cho là ở Cửu Chân, Thanh Hóa ngày nay.
  > <sub>episodes/ep05_batrieu.json :: codex c05_who [true]</sub>
- **Nhận định cần kiểm:** Ba thẻ dựa vào nguồn mỏng: c05_uprising_248 (Tam quốc chí không nêu tên người phụ nữ), c05_lu_yin, c05_who (tên thật không rõ; sinh khoảng 226, mất lúc 21-23 tuổi "không chắc").
- **Nguồn:** docs/research/ep05_batrieu.md; docs/review-checklist.md (ep05)
- **Lý do gắn cờ:** review-checklist: "ep05 (nguồn yếu nhất)". docs/research/ep05_batrieu.md: tuổi, ngày mất (22/2 hay tháng 4), số quân Lục Dận (6.000/8.000) bỏ vì chưa chắc. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P03] ep06: Triệu Quang Phục giết Dương Sàn (c.550) và năm khởi nghĩa 541/542/543

- **Nhãn:** true  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Khoảng năm 550, nhà Lương rối loạn vì loạn Hầu Cảnh. Triệu Quang Phục phản công, đánh bại tướng Dương Sàn và lấy lại Long Biên. Các sách chép năm lên ngôi của ông khác nhau: 548, 550 hoặc 555.
  > <sub>episodes/ep06_lynamde.json :: codex[6].body.vi</sub>
  > Lý Bí là thủ lĩnh người Việt ở Giao Châu. Năm 542 ông nổi dậy chống nhà Lương; viên thứ sử Tiêu Tư bỏ chạy. Một số sách chép là năm 541 hoặc 543, nên ghi 542 theo sách giáo khoa và Wikipedia tiếng Việt.
  > <sub>episodes/ep06_lynamde.json :: codex[0].body.vi</sub>
- **Nhận định cần kiểm:** Cái chết của Dương Sàn khoảng năm 550 chỉ có vi.wikipedia nêu tên rõ; game dùng làm trùm cuối. Năm khởi nghĩa 542 là lựa chọn theo sách giáo khoa (có sách ghi 541 hoặc 543).
- **Nguồn:** docs/research/ep06_lynamde.md; docs/review-checklist.md (ep06)
- **Lý do gắn cờ:** review-checklist: "cái chết của Dương Sàn c.550 chỉ vi.wiki; năm khởi nghĩa 541/542/543". docs/research/ep06_lynamde.md: "only one source names Dương Sàn explicitly; flagged for human check". Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P04] ep17b: số quân nhà Minh (215.000 hay 800.000) và câu nói của Hồ Nguyên Trừng

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Năm 1406, nhà Minh đưa về nước một người tự nhận là con cháu vua Trần. Quân nhà Hồ chặn đánh ở biên giới và giết người này. Vua Minh lấy cớ đó cử đại quân sang. Chủ tướng Chu Năng chết bệnh dọc đường nên Trương Phụ lên thay, cùng Mộc Thạnh chỉ huy hai cánh quân. Các nhà sử học ngày nay ước khoảng 215.000 quân. Sử Việt xưa chép 80 vạn, con số có lẽ đã bị nói quá.
  > <sub>episodes/ep17b_nhaho1400.json :: codex[6].body.vi</sub>
  > Hồ Nguyên Trừng là con cả của Hồ Quý Ly, giữ chức Tả tướng quốc. Đại Việt sử ký toàn thư chép rằng năm 1405, khi triều đình bàn nên đánh hay hòa với nhà Minh, ông nói: “Thần không sợ đánh, chỉ sợ lòng dân không theo.” Câu gốc viết bằng chữ Hán nên các bản dịch khác nhau đôi chút. Ông giỏi chế súng. Sau khi bị bắt, ông làm quan chế tạo súng cho nhà Minh.
  > <sub>episodes/ep17b_nhaho1400.json :: codex[5].body.vi</sub>
- **Nhận định cần kiểm:** Game nêu cả hai số (Toàn thư 800.000, sử gia hiện đại ~215.000) và nói con số cũ có thể phóng đại. Câu của Hồ Nguyên Trừng (năm 1405) chỉ kiểm qua trích dẫn thứ cấp, bản dịch khác nhau.
- **Nguồn:** docs/research/ep17b_nhaho1400.md; docs/review-checklist.md (ep17b)
- **Lý do gắn cờ:** review-checklist: "đối chiếu Toàn thư bản in"; "số quân (215.000 / 800.000)". docs/research/ep17b_nhaho1400.md: HUMAN CHECK against a printed Toàn thư. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P05] ep13: cọc ngầm năm 981 (c13_stakes_disputed) và chi tiết "giả hàng"

- **Nhãn:** legend / disputed  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Truyền thuyết, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Cọc ngầm năm 981?: Một số bài viết cho rằng Lê Hoàn dùng lại cọc ngầm của Ngô Quyền trên sông Bạch Đằng. Các sử cũ không chép rõ, và các nhà nghiên cứu vẫn tranh luận, nên không thể khẳng định là chuyện chắc chắn.
  > <sub>episodes/ep13_lehoan981.json :: codex c13_stakes_disputed [legend]</sub>
- **Nhận định cần kiểm:** Việc Lê Hoàn dùng lại bãi cọc của Ngô Quyền chỉ dựa vào một bài báo tóm tắt và đoạn trích tìm kiếm. Chi tiết giả hàng theo sử Tống qua nguồn thứ cấp, địa điểm và ngày trận cuối còn tranh luận.
- **Nguồn:** docs/research/ep13_lehoan981.md; docs/review-checklist.md (ep13)
- **Lý do gắn cờ:** docs/research/ep13_lehoan981.md: "based on a Dân Việt article summary and a search snippet, not read in full. HUMAN CHECK". crossroads gia_hang_981 đánh dấu uncertain. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P06] ep25b: số B-52 bị bắn rơi (34 theo Việt Nam / 15 theo Mỹ) và số người chết

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Từ 18 đến 29/12/1972 là 12 ngày đêm 'Điện Biên Phủ trên không'. Số B-52 bị bắn rơi được ghi khác nhau: 34 chiếc theo phía Việt Nam, 15 chiếc theo phía Mỹ.
  > <sub>episodes/ep25b_1954_1973.json :: recap[2].vi</sub>
  > Hai con số về máy bay B-52: Số máy bay B-52 bị bắn rơi trong 12 ngày đêm được ghi khác nhau. Phía Việt Nam công bố bắn rơi 81 máy bay, trong đó có 34 chiếc B-52. Phía Mỹ ghi nhận mất 15 chiếc B-52 (có tài liệu ghi 16). Trò chơi nêu cả hai con số và không chọn bên nào.
  > <sub>episodes/ep25b_1954_1973.json :: codex c25b_numbers [true]</sub>
  > Bạch Mai và Khâm Thiên: Bệnh viện Bạch Mai bị trúng bom ngày 22/12/1972; các nguồn Việt Nam ghi 28 thầy thuốc và nhân viên thiệt mạng. Đêm 26/12, phố Khâm Thiên bị trúng bom; các nguồn ghi từ 278 đến 287 người dân thiệt mạng. Tổng số dân thường thiệt mạng được ghi khác nhau: 1.624 người (số liệu miền Bắc lúc đó, sách báo tiếng Anh hay dẫn) hoặc 2.368 người (một cuốn sách của Việt Nam). Hai nơi nay có đài tưởng niệm.
  > <sub>episodes/ep25b_1954_1973.json :: codex c25b_civilians [true]</sub>
- **Nhận định cần kiểm:** Hai phía công bố hai con số khác nhau; game ghi cả hai. Thẻ số liệu dân thường và Khâm Thiên (278 đến 287) cũng là khoảng giữa các nguồn.
- **Nguồn:** docs/research/ep25b_1954_1973.md; docs/review-checklist.md (ep25b)
- **Lý do gắn cờ:** docs/research/ep25b_1954_1973.md: nguồn Việt Nam và Hoa Kỳ khác nhau; "Human check requested" cho hai thẻ số liệu (c25b_numbers, c25b_civilians). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P07] ep23b: ngày thành lập Đảng (3/2/1930) và số người chết 12/9/1930 (217 hay 140-200)

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Nhiều tài liệu Việt Nam ghi ngày 12/9/1930 có 217 người chết; tài liệu khác ghi khoảng 140 – 200. Số người biểu tình được chép từ hơn 8.000 đến hàng vạn. Sách sử Việt Nam coi phong trào là cuộc tập dượt đầu tiên cho Cách mạng tháng Tám; các nhà sử học còn bàn về việc phong trào được tổ chức đến đâu và tự phát đến đâu.
  > <sub>episodes/ep23b_1930.json :: codex[8].body.vi</sub>
  > Ngày 3/2 được Đại hội III (tháng 9/1960) chọn làm ngày kỷ niệm thành lập Đảng. Hội nghị hợp nhất các tổ chức cộng sản diễn ra đầu năm 1930; các nguồn ghi ngày bắt đầu và kết thúc hội nghị hơi khác nhau.
  > <sub>today.json :: events[4].text.vi</sub>
- **Nhận định cần kiểm:** Ngày 3/2 do Đại hội III (1960) chọn; các nguồn ghi ngày họp khác nhau (6/1 đến 7/2). Số người chết 12/9/1930 nêu cả 217 và khoảng 140-200.
- **Nguồn:** docs/research/ep23b_1930.md; docs/research/today.md; docs/review-checklist.md (ep23b)
- **Lý do gắn cờ:** review-checklist: ngày thành lập Đảng và số người chết 12/9/1930 "chỉ để trong thẻ còn tranh cãi". docs/research/today.md: 3/2/1930 là ngày quy ước (nhãn legend). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P08] ep19: Quốc triều hình luật "khoảng 720 điều" và "12 khoa thi Hội, 501 tiến sĩ"

- **Nhãn:** true  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Tên chính thức là Quốc triều hình luật, tên Hồng Đức là cách gọi quen. Các bản còn lại có khoảng 720 điều. Luật nghiêm trị việc phá đê, hại mùa màng, giết trâu bò, và cho con gái thừa kế, vợ quản lý tài sản. Năm ban hành chưa thống nhất: 1483 thường được nêu.
  > <sub>episodes/ep19_lethanhtong.json :: codex[3].body.vi</sub>
  > Cứ ba năm có một khoa thi, gồm thi Hương, thi Hội và thi Đình. Theo nhiều tài liệu, dưới triều Lê Thánh Tông có 12 khoa thi Hội và 501 người đỗ tiến sĩ. Thi cử trở thành cách chính để chọn quan.
  > <sub>episodes/ep19_lethanhtong.json :: codex[2].body.vi</sub>
- **Nhận định cần kiểm:** Hai số liệu chỉ nêu bằng cụm "khoảng" / "theo nhiều tài liệu"; năm ban hành (1483?) không nêu trong game.
- **Nguồn:** docs/research/ep19_lethanhtong.md; docs/review-checklist.md (ep19)
- **Lý do gắn cờ:** review-checklist: "năm ban hành Hồng Đức (1483?), ~720 điều; 501 tiến sĩ/12 khoa". Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P09] ep15: Ung Châu bị vây "hơn bốn mươi ngày, thường nói là 42 ngày" và lũy đất tre

- **Nhãn:** true  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Cuối năm 1075, quân ta đánh các châu Khâm, Liêm rồi vây Ung Châu. Thành bị vây hơn bốn mươi ngày, thường nói là 42 ngày, rồi thất thủ đầu năm 1076. Quân ta rút về nước. Số quân và ngày tháng chính xác còn khác nhau giữa các sách.
  > <sub>episodes/ep15_lythuongkiet1077.json :: codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Số ngày vây thành và chi tiết lũy tre là điểm nguồn yếu; kết quả cuộc chiến (thắng / chưa phân thắng bại) các sách khác nhau.
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md; docs/review-checklist.md (ep15)
- **Lý do gắn cờ:** review-checklist: "ep15: 42 ngày vây, lũy đất tre; kết quả không vượt được, giảng hòa". Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P10] ep20: căn cứ Xiêm "Trà Tân" (một nguồn) và ngày trận Rạch Gầm 19 hay 20-1-1785

- **Nhãn:** true  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Năm 1784, Nguyễn Ánh sang cầu viện nước Xiêm. Quân Xiêm cùng một số quân Chân Lạp tiến vào đồng bằng sông Cửu Long, lập căn cứ ở vùng Trà Tân.
  > <sub>episodes/ep20_taysonraygam.json :: intro[3].text.vi</sub>
- **Nhận định cần kiểm:** Tên căn cứ Xiêm chỉ có một nguồn (giaoduc); có nguồn ghi Sa Đéc.
- **Nguồn:** docs/research/ep20_taysonraygam.md; docs/review-checklist.md (ep20)
- **Lý do gắn cờ:** docs/research/ep20_taysonraygam.md: "game uses Trà Tân (giaoduc, one source)". review-checklist: căn cứ "Trà Tân" một nguồn. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P11] ep24: Tuyên ngôn Độc lập "lúc 14 giờ" ngày 2/9/1945

- **Nhãn:** true  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Lúc 14 giờ ngày 2/9/1945 tại Quảng trường Ba Đình, Hà Nội, Chủ tịch Hồ Chí Minh đọc Tuyên ngôn Độc lập. Chính phủ lâm thời ra mắt, quốc kỳ được kéo lên và bài Tiến quân ca vang lên.
  > <sub>episodes/ep24_cachmang1945.json :: codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Giờ 14:00 chỉ có một nguồn hiển thị đầy đủ; câu trích Tuyên ngôn cũng chỉ một nguồn.
- **Nguồn:** docs/research/ep24_cachmang1945.md; docs/review-checklist.md (ep24)
- **Lý do gắn cờ:** review-checklist: "ep24: câu trích Tuyên ngôn chỉ một nguồn hiển thị đầy đủ; giờ 14:00 một nguồn". Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P12] ep19b: lời khuyên "Hoành Sơn nhất đái" (truyền thuyết) và năm kết thúc 1672 (có sách ghi 1673)

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Tương truyền, trước khi vào Nam, Nguyễn Hoàng cho người hỏi ý kiến Nguyễn Bỉnh Khiêm và được khuyên rằng dải Hoành Sơn có thể là nơi nương thân lâu dài ("Hoành Sơn nhất đái, vạn đại dung thân"). Câu này có nhiều dị bản và chỉ được chép trong sách đời sau, nên là truyền thuyết, chưa chắc có thật.
  > <sub>episodes/ep19b_trinhnguyen.json :: codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ đã gắn nhãn truyền thuyết ("Tương truyền"). Năm kết thúc chiến tranh Trịnh-Nguyễn: game dùng 1672.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md; docs/review-checklist.md (ep19b)
- **Lý do gắn cờ:** review-checklist: "lời khuyên Hoành Sơn nhất đái là truyền thuyết (đã gắn nhãn); năm kết thúc 1672 (vài sách ghi 1673)". Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [P13] ep10: tướng Nam Hán "Trần Bảo" làm trùm; mốc 931

- **Nhãn:** true  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm  |  **Điểm:** ghim
- **Người chơi thấy (vi):**
  > Năm 931, ông kéo quân từ Ái Châu ra vây thành Đại La. Vua Nam Hán sai Trần Bảo đem quân sang cứu, nhưng viện binh chưa đến thì thành đã bị hạ. Lý Tiến bỏ chạy về nước.
  > <sub>episodes/ep10_duongdinhnghe931.json :: intro[4].text.vi</sub>
- **Nhận định cần kiểm:** Tên tướng (Trần Bảo theo Toàn thư / Cương mục, Trình Bảo theo Tư trị thông giám) và mốc 931 (có chỗ ghi tháng 1/932 hoặc 3/931). Hai trận (vây Đại La, viện binh) là trừu tượng hóa của game.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md; docs/review-checklist.md (ep10)
- **Lý do gắn cờ:** review-checklist: "ep10: tên tướng Nam Hán Trần Bảo làm trùm; mốc 931". docs/research/ep10_duongdinhnghe931.md: mục "Items needing HUMAN CHECK". Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `mục ghim trong tools/make_review_pack.py`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

### B. Tự xếp theo điểm

#### [ep21-001] Ngã rẽ lịch sử: quang_trung_1788 (Hành quân ra Bắc) (điểm 17)

Chi tiết đầy đủ ở phần tập "ep21 - Quang Trung và Ngọc Hồi – Đống Đa (Thời Tây Sơn; 1788–1789)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep10-001] "Lò vật" (wrestling school to recruit men) and the village (làng Giàng / Dàng / Ràng, Dươ… (điểm 14)

Chi tiết đầy đủ ở phần tập "ep10 - Dương Đình Nghệ đuổi quân Nam Hán (Thời tự chủ; 931)"; tích kết quả ở đó. Rủi ro: Một nguồn, Tranh cãi, Truyền thuyết, Nháp AI.

#### [ep27-001] c27_debate: Đổi Mới bắt đầu từ đâu? (điểm 13)

Chi tiết đầy đủ ở phần tập "ep27 - Đổi Mới 1986 (Thời hiện đại; 1986 – 2007)"; tích kết quả ở đó. Rủi ro: Một nguồn, Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI.

#### [ep12-001] Ngã rẽ lịch sử: dinh_bo_linh_968 (Thống nhất bằng cách nào?) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep12 - Dẹp loạn 12 sứ quân (Thời Đinh – Tiền Lê; Khoảng 965–968)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep13-001] Whether Lê Hoàn reused Ngô Quyền's stake trap: labelled legend/disputed (c13_stakes_dispu… (điểm 12)

Chi tiết đầy đủ ở phần tập "ep13 - Lê Hoàn đánh Tống 981 (Thời Đinh – Tiền Lê; 981)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Truyền thuyết, Cần người kiểm, Nháp AI.

#### [ep13-002] Ngã rẽ lịch sử: gia_hang_981 (Giả vờ xin hàng?) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep13 - Lê Hoàn đánh Tống 981 (Thời Đinh – Tiền Lê; 981)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep14-001] Ngã rẽ lịch sử: doi_do_1010 (Kinh đô đặt ở đâu?) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep14 - Dời đô về Thăng Long (Thời Lý; 1009–1010)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep15-001] Ngã rẽ lịch sử: tien_phat_1075 (Chờ giặc hay ra tay trước?) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep15 - Lý Thường Kiệt và sông Như Nguyệt (Thời Lý; 1075–1077)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep17-001] Ngã rẽ lịch sử: bach_dang_1288 (Chặn hạm đội trên sông) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep17 - Bạch Đằng 1288 (Thời Trần; Tháng 4 năm 1288)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep18-001] Ngã rẽ lịch sử: lam_son_1418 (Nghĩa quân nhỏ trước đội quân mạnh) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep18 - Khởi nghĩa Lam Sơn (Thời Lê sơ; 1418–1427)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep19b-001] Checklist ep19b: lời khuyên "Hoành Sơn nhất đái" là truyền thuyết (đã gắn nhãn); năm k… (điểm 12)

Chi tiết đầy đủ ở phần tập "ep19b - Đất nước chia cắt: Trịnh – Nguyễn (Thời Nam – Bắc phân tranh; 1527–1672)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Truyền thuyết, Cần người kiểm, Nháp AI.

#### [ep20-001] Ngã rẽ lịch sử: rach_gam_1785 (Đối phó với quân Xiêm) (điểm 12)

Chi tiết đầy đủ ở phần tập "ep20 - Tây Sơn nổi dậy và Rạch Gầm – Xoài Mút (Thời Tây Sơn; 1771–1785)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep21-002] Checklist ep21: "39 ngày" và "5 ngày" là phép tính của tác tử từ mốc ngày — **cần kiể… (điểm 12)

Chi tiết đầy đủ ở phần tập "ep21 - Quang Trung và Ngọc Hồi – Đống Đa (Thời Tây Sơn; 1788–1789)"; tích kết quả ở đó. Rủi ro: Số / mốc, Cần người kiểm, Nháp AI.

#### [ep27-002] Origins of Đổi Mới (earlier local experiments vs a single 1986 decision): card kind "lege… (điểm 12)

Chi tiết đầy đủ ở phần tập "ep27 - Đổi Mới 1986 (Thời hiện đại; 1986 – 2007)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Truyền thuyết, Cần người kiểm, Nháp AI.

#### [ep05-001] c05_saying: Lời tuyên bố nổi tiếng (điểm 11)

Chi tiết đầy đủ ở phần tập "ep05 - Bà Triệu (Thời Bắc thuộc; Năm 248)"; tích kết quả ở đó. Rủi ro: Một nguồn, Tranh cãi, Truyền thuyết, Nháp AI.

#### [ep10-002] Length of rule: 931-937 is about six years (a passage returned by search, apparently from… (điểm 11)

Chi tiết đầy đủ ở phần tập "ep10 - Dương Đình Nghệ đuổi quân Nam Hán (Thời tự chủ; 931)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Nháp AI.

#### [ep12-002] Checklist ep12: pháo đài Đỗ Cảnh Thạc chỉ en.wiki; Hoa Lư "núi đá vôi" vs "vùng hang… (điểm 11)

Chi tiết đầy đủ ở phần tập "ep12 - Dẹp loạn 12 sứ quân (Thời Đinh – Tiền Lê; Khoảng 965–968)"; tích kết quả ở đó. Rủi ro: Một nguồn, Tranh cãi, Cần người kiểm, Nháp AI.

#### [ep17b-001] Citadel: "built in about three months" comes from the chronicle via vi.wikipedia and news… (điểm 11)

Chi tiết đầy đủ ở phần tập "ep17b - Nhà Hồ và thành Tây Đô (Thời Hồ; 1400–1407)"; tích kết quả ở đó. Rủi ro: Một nguồn, Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI.

#### [ep23b-001] 12 September 1930 numbers: dead 217 and wounded 125 (National Museum of History, baonghea… (điểm 11)

Chi tiết đầy đủ ở phần tập "ep23b - Ngọn lửa năm 1930 (Thời Nguyễn và Pháp thuộc; 1930 – 1931)"; tích kết quả ở đó. Rủi ro: Một nguồn, Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI.

#### [ep02-001] Checklist ep02: chiều cao tường Cổ Loa (~12 m), mốc 400–350 TCN, kho Cầu Vực 1959 — n… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep02 - An Dương Vương và thành Cổ Loa (Thời dựng nước; Khoảng 257–179 TCN)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep03-001] Checklist ep03: năm mất của Triệu Đà, quê Chân Định; khung Lê Văn Hưu vs Ngô Thì Sĩ;… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep03 - Triệu Đà và nước Nam Việt (Thời Bắc thuộc; Khoảng 179 TCN)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep06-001] Checklist ep06: cái chết của Dương Sàn c.550 chỉ vi.wiki; năm khởi nghĩa 541/542/543… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep06 - Vạn Xuân 544 (Thời Bắc thuộc; 544)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep06-002] Dương Sàn killed by Triệu: stated by vi Wikipedia and consistent with the textbook narrat… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep06 - Vạn Xuân 544 (Thời Bắc thuộc; 544)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep08-001] Checklist ep08: số phận Độc Cô Tổn; Khúc Thừa Dụ – Khúc Hạo là cha con (vi.wiki); 923… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep08 - Họ Khúc tự chủ (Thời tự chủ; 905)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep08-002] c08_dates: Điều còn tranh luận (điểm 10)

Chi tiết đầy đủ ở phần tập "ep08 - Họ Khúc tự chủ (Thời tự chủ; 905)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI.

#### [ep11-001] c938_archaeology: Bãi cọc thật ở đâu? (điểm 10)

Chi tiết đầy đủ ở phần tập "ep11 - Bạch Đằng 938 (Thời tự chủ; Cuối 938)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI.

#### [ep13-003] Checklist ep13: thẻ c13_stakes_disputed (cọc 981) dựa vào đoạn trích; chi tiết giả hà… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep13 - Lê Hoàn đánh Tống 981 (Thời Đinh – Tiền Lê; 981)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep15-002] Checklist ep15: 42 ngày vây, lũy đất tre; tác giả Nam quốc sơn hà (đã ghi tranh luận)… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep15 - Lý Thường Kiệt và sông Như Nguyệt (Thời Lý; 1075–1077)"; tích kết quả ở đó. Rủi ro: Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep17-002] Cao Quy / Dam Thuong stake field (Thuy Nguyen, Hai Phong, found about 2019): vi.wikipedia… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep17 - Bạch Đằng 1288 (Thời Trần; Tháng 4 năm 1288)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

#### [ep17b-002] Checklist ep17b: câu nói của Hồ Nguyên Trừng chỉ kiểm qua trích dẫn thứ cấp — **đối ch… (điểm 10)

Chi tiết đầy đủ ở phần tập "ep17b - Nhà Hồ và thành Tây Đô (Thời Hồ; 1400–1407)"; tích kết quả ở đó. Rủi ro: Một nguồn, Số / mốc, Cần người kiểm, Nháp AI.

## Chi tiết theo tập / thời kỳ

### ep01 - Hồng Bàng – Văn Lang (Thời dựng nước; Thời Hùng Vương (truyền thuyết))

#### [ep01-001] Checklist ep01: nguồn "50 con lên núi/xuống biển" chỉ từ vi.wiki; chú giải "đồng".

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** nguồn "50 con lên núi/xuống biển" chỉ từ vi.wiki; chú giải "đồng".
- **Nguồn:** docs/review-checklist.md:6
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:6`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-002] Chi tiết 50/50 xuống biển–lên núi được vi.wikipedia xác nhận rõ; nguồn thứ hai trong lượt…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Chi tiết 50/50 xuống biển–lên núi được vi.wikipedia xác nhận rõ; nguồn thứ hai trong lượt tìm kiếm không nêu chi tiết này, nhưng là cốt truyện phổ biến (gắn nhãn legend). Dòng dõi Âu Cơ khác nhau giữa Lĩnh Nam chích quái và Toàn thư (nêu trong thẻ).
- **Nguồn:** docs/research/ep01_hongbang.md:13 (mục: Disputed / uncertain (omitted or labelled legend))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled legend)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep01_hongbang.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-003] c01_lac_long_au_co: Lạc Long Quân và Âu Cơ

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Truyền thuyết kể Lạc Long Quân kết duyên cùng Âu Cơ; bà sinh một bọc trăm trứng nở ra trăm con. Họ chia nhau, năm mươi con xuống biển, năm mươi con lên núi. Các sách chép khác nhau ở chi tiết, ví dụ về dòng dõi của Âu Cơ.
  > <sub>codex[1].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Lĩnh Nam chích quái; Đại Việt sử ký toàn thư; Wikipedia: Lạc Long Quân
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep01_hongbang.json codex[1]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-004] c01_hung_vuong: Hùng Vương và nước Văn Lang

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Theo truyền thuyết, người con trưởng lên làm vua, hiệu Hùng Vương, lập nước Văn Lang, kinh đô Phong Châu (Phú Thọ ngày nay). Sách chép có 18 đời vua Hùng, nhưng vị trí các bộ và danh sách vua còn nhiều tranh luận.
  > <sub>codex[2].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Việt sử lược; Đại Việt sử ký toàn thư; Wikipedia vi và en: Hồng Bàng
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep01_hongbang.json codex[2]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-005] Danh sách 18 đời, niên đại, vị trí 15 bộ: truyền thuyết/tranh luận; chỉ nêu là "sách chép…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Danh sách 18 đời, niên đại, vị trí 15 bộ: truyền thuyết/tranh luận; chỉ nêu là "sách chép".
- **Nguồn:** docs/research/ep01_hongbang.md:12 (mục: Disputed / uncertain (omitted or labelled legend))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled legend)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep01_hongbang.md:12`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-006] c01_son_tinh: Sơn Tinh – Thủy Tinh

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Truyền thuyết kể rằng vào thời vua Hùng thứ mười tám, Sơn Tinh (thần núi Tản Viên) và Thủy Tinh (thần nước) cùng cầu hôn Mị Nương. Sơn Tinh thắng cuộc; Thủy Tinh hằng năm dâng nước trả thù nhưng thua. Truyện giải thích lũ lụt ở miền Bắc.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Sơn Tinh – Thủy Tinh; Ngữ văn lớp 6 (loigiaihay, vietjack)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep01_hongbang.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-023] Liên hệ văn hóa Đông Sơn với nhà nước Văn Lang: nhiều nhà nghiên cứu Việt Nam ủng hộ, chư…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Liên hệ văn hóa Đông Sơn với nhà nước Văn Lang: nhiều nhà nghiên cứu Việt Nam ủng hộ, chưa chứng minh chắc; nêu thận trọng.
- **Nguồn:** docs/research/ep01_hongbang.md:17 (mục: Disputed / uncertain (omitted or labelled legend))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled legend)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep01_hongbang.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep01-024] Ông Sử và Minh: hư cấu (kind fiction).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ông Sử và Minh: hư cấu (kind fiction).
- **Nguồn:** docs/research/ep01_hongbang.md:18 (mục: Disputed / uncertain (omitted or labelled legend))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled legend)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep01_hongbang.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep01-007 | Văn Lang (van_lang) | Tên nước của các vua Hùng theo truyền thuyết, kinh đô ở Phong Châu. | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-008 | Tuổi trống đồng (kéo dài ~600 TCN–thế kỷ III) nêu "2.000–2.500 năm" cho Ngọc Lũ; năm tìm… | Tuổi trống đồng (kéo dài ~600 TCN–thế kỷ III) nêu "2.000–2.500 năm" cho Ngọc Lũ; năm tìm thấy (~1893–94) chỉ có một nguồn nên bỏ. | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-009 | ải (ai) | Chỗ hẹp, hiểm trở trên đường đi qua núi, dễ giữ và khó vượt. Chi Lăng là ải ở vùng Lạng Sơn. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-010 | Âu Lạc (au_lac) | Nước do Thục Phán (An Dương Vương) lập sau khi hợp hai vùng Âu Việt và Lạc Việt, kinh đô ở Cổ Loa. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-011 | chữ Hán (chu_han) | Chữ viết của người Hán, từng được dùng để chép sách ở nước ta thời xưa. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-012 | Đại Việt (dai_viet) | Tên nước ta qua nhiều thế kỷ, dùng dưới các triều Lý, Trần và Lê. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-013 | di sản (di_san) | Những gì tổ tiên để lại cho đời sau, như di tích, lễ hội hay tín ngưỡng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-014 | văn hóa Đông Sơn (dong_son) | Nền văn hóa thời đồ đồng xa xưa, nơi người ta trồng lúa nước, đúc đồng và làm ra những chiếc trống đồng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-015 | khảo cổ (khao_co) | Ngành tìm hiểu quá khứ qua những thứ tìm được dưới đất, như đồ đồng, mũi tên hay thành cũ. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-016 | kinh đô (kinh_do) | Thành phố chính, nơi vua ở và triều đình làm việc. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-017 | Nam Việt (nam_viet) | Nước do Triệu Đà lập, về sau sáp nhập Âu Lạc (mốc 207 TCN hoặc khoảng 179 TCN, tùy sách). Nhà Hán diệt Nam Việt năm 111 TCN. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-018 | chữ quốc ngữ (quoc_ngu) | Chữ viết tiếng Việt bằng chữ cái La-tinh, như chữ chúng ta dùng ngày nay. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-019 | sử liệu (su_lieu) | Sách vở, tài liệu hoặc hiện vật giúp ta biết chuyện đã xảy ra trong lịch sử. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-020 | trống đồng (trong_dong) | Chiếc trống đúc bằng đồng, mặt trống khắc hình thuyền và chim. Trống đồng là hiện vật của văn hóa Đông Sơn. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-021 | truyền thuyết (truyen_thuyet) | Chuyện kể truyền miệng từ xưa, có thể có một phần sự thật nhưng pha nhiều điều tưởng tượng, nên không phải sử liệu chắc chắn. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-022 | Niên đại Lĩnh Nam chích quái (thế kỷ XIV hay XV) còn tranh luận: không nêu thế kỷ, chỉ nê… | Niên đại Lĩnh Nam chích quái (thế kỷ XIV hay XV) còn tranh luận: không nêu thế kỷ, chỉ nêu Toàn thư (XV). | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep01-025 | Gióng/chống Ân, "lịch âm 2200 TCN" (nguồn tự gắn cờ cần nguồn tốt hơn): bỏ. | Gióng/chống Ân, "lịch âm 2200 TCN" (nguồn tự gắn cờ cần nguồn tốt hơn): bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep02 - An Dương Vương và thành Cổ Loa (Thời dựng nước; Khoảng 257–179 TCN)

#### [ep02-001] Checklist ep02: chiều cao tường Cổ Loa (~12 m), mốc 400–350 TCN, kho Cầu Vực 1959 — n…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** chiều cao tường Cổ Loa (~12 m), mốc 400–350 TCN, kho Cầu Vực 1959 — nguồn yếu.
- **Nguồn:** docs/review-checklist.md:7
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:7`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-002] c02_my_chau: Mỵ Châu và Trọng Thủy

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Truyền thuyết kể Trọng Thủy, con Triệu Đà, kết hôn với công chúa Mỵ Châu rồi làm hỏng nỏ thần, giúp cha đánh thắng. Các bản kể khác nhau về cách làm hỏng nỏ và kết cục của các nhân vật. Đây là truyện dân gian, không phải sử liệu.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Mỵ Châu, An Dương Vương, Âu Lạc; Hoàng thành Thăng Long; Wikisource
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep02_aduongvuong.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-003] c02_au_lac: Thục Phán lập nước Âu Lạc

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Theo sử cũ, Thục Phán, thủ lĩnh người Âu Việt, đánh bại vua Hùng cuối cùng khoảng 258–257 TCN, xưng An Dương Vương, hợp hai vùng Âu Việt và Lạc Việt thành nước Âu Lạc, đóng đô ở Cổ Loa. Đây là truyền thống, tư liệu còn mỏng.
  > <sub>codex[0].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Âu Lạc, An Dương Vương; Việt sử lược (qua nguồn thứ cấp)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep02_aduongvuong.json codex[0]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-004] c02_shu_dispute: Thục Phán từ đâu đến?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Có truyền thuyết cho rằng Thục Phán là hậu duệ nước Thục ở Trung Hoa. Một số sử gia hiện đại ủng hộ, nhưng nhiều người nghi ngờ. Một cách hiểu khác là ông đứng đầu người Âu Việt ở vùng núi phía bắc. Các nhà sử học chưa thống nhất.
  > <sub>codex[1].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: An Dương Vương, Âu Lạc
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep02_aduongvuong.json codex[1]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-005] c02_loa_snail: Thành xoáy ốc và Rùa Vàng

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Truyền thuyết kể thành mới xây cứ sập, cho đến khi Rùa Vàng (Kim Quy) hiện lên giúp vua xây thành. Thành được cho là có hình xoáy như vỏ ốc, nên gọi là Cổ Loa. Đây là truyền thuyết, không phải bằng chứng lịch sử.
  > <sub>codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Lĩnh Nam chích quái (qua nguồn thứ cấp); Wikipedia: Citadel of Cổ Loa, Kim Quy
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep02_aduongvuong.json codex[3]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-006] c02_no_than: Nỏ thần Liên Châu

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Truyền thuyết kể Rùa Vàng tặng vua một chiếc móng làm lẫy nỏ; Cao Lỗ chế ra chiếc nỏ thần bắn được rất nhiều mũi tên một lần. Phần phép màu là truyền thuyết. Nhưng khảo cổ có tìm thấy lẫy nỏ bằng đồng, cho thấy nỏ là vũ khí có thật.
  > <sub>codex[4].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** VnExpress; Znews; Kiến thức: nỏ thần An Dương Vương; Wikipedia: Âu Lạc
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep02_aduongvuong.json codex[4]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-008] "Thành xoắn ốc như vỏ ốc": truyền thuyết, nêu là legend.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** "Thành xoắn ốc như vỏ ốc": truyền thuyết, nêu là legend.
- **Nguồn:** docs/research/ep02_aduongvuong.md:14 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep02_aduongvuong.md:14`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep02-016] Tướng Nam Việt (boss): hư cấu, có thẻ fiction.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Tướng Nam Việt (boss): hư cấu, có thẻ fiction.
- **Nguồn:** docs/research/ep02_aduongvuong.md:16 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep02_aduongvuong.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep02-007 | nỏ (no) | Vũ khí để bắn mũi tên bằng lẫy (cò). Truyền thuyết kể về chiếc nỏ thần của Cao Lỗ. | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-009 | Giao Chỉ (giao_chi) | Tên một quận và vùng đất ở miền Bắc nước ta thời xưa. Triệu Đà chia đất Âu Lạc thành hai quận Giao Chỉ và Cửu Chân; về sau người phương Bắc còn dùng tên này để gọi nước ta. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-010 | Lạc tướng (lac_tuong) | Người đứng đầu một vùng đất của người Lạc Việt. Sau khi Triệu Đà sáp nhập Âu Lạc, các Lạc tướng vẫn cai quản dân; Trưng Trắc và Trưng Nhị là con gái một Lạc tướng ở Mê Linh. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-011 | lũy (luy) | Bờ đất hay tường đắp cao quanh thành hoặc doanh trại để chống địch. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-012 | sử gia (nha_su_hoc) | Người nghiên cứu và viết về lịch sử. Các sử gia có thể chép cùng một chuyện theo cách khác nhau. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-013 | thống nhất (thong_nhat) | Nối các vùng đang bị chia rẽ lại thành một nước, một chính quyền. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-014 | thủ lĩnh (thu_linh) | Người đứng đầu một nhóm người hay một vùng, chưa chắc đã là vua. Ví dụ: Thục Phán, thủ lĩnh người Âu Việt. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-015 | Kết cục của Mỵ Châu/An Dương Vương/Trọng Thủy: các bản khác nhau, bỏ chi tiết (cũng tránh… | Kết cục của Mỵ Châu/An Dương Vương/Trọng Thủy: các bản khác nhau, bỏ chi tiết (cũng tránh bạo lực). | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-017 | Chu vi vòng thành ngoài (8 km hay 18 km): nguồn mâu thuẫn, bỏ. | Chu vi vòng thành ngoài (8 km hay 18 km): nguồn mâu thuẫn, bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-018 | Tên "Âu Lạc" chỉ thấy trong văn bản muộn (en wiki): không dùng. | Tên "Âu Lạc" chỉ thấy trong văn bản muộn (en wiki): không dùng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep02-019 | Tuyên bố của Larew/Taylor rằng Âu Lạc chỉ thần phục danh nghĩa Nam Việt: không đưa vào bà… | Tuyên bố của Larew/Taylor rằng Âu Lạc chỉ thần phục danh nghĩa Nam Việt: không đưa vào bài. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep03 - Triệu Đà và nước Nam Việt (Thời Bắc thuộc; Khoảng 179 TCN)

#### [ep03-001] Checklist ep03: năm mất của Triệu Đà, quê Chân Định; khung Lê Văn Hưu vs Ngô Thì Sĩ;…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** năm mất của Triệu Đà, quê Chân Định; khung Lê Văn Hưu vs Ngô Thì Sĩ; sự kiện 112 TCN.
- **Nguồn:** docs/review-checklist.md:8
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:8`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep03-002] Nhân vật: Triệu Đà

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Sử gia Lê Văn Hưu (thế kỷ XIII) chép nhà Triệu như một triều đại của nước ta; Đại Việt sử ký toàn thư cũng làm vậy.
  > <sub>line.vi</sub>
  > Lập nước Nam Việt và sáp nhập Âu Lạc
  > <sub>event.vi</sub>
- **Nhận định cần kiểm:** Đánh dấu uncertain:true (năm sinh/mất hoặc vai trò không chắc). Năm: mất khoảng 137 TCN
- **Nguồn:** thẻ: c03_zhao_tuo_who, c03_nam_viet (xem nguồn trong thẻ)
- **Lý do gắn cờ:** people.json đánh dấu uncertain:true. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/people.json id=trieu_da`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep03-003] Năm sinh quốc: infobox en wiki ghi 183 TCN, văn bản ghi 204 TCN; dùng "khoảng 204 TCN".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Năm sinh quốc: infobox en wiki ghi 183 TCN, văn bản ghi 204 TCN; dùng "khoảng 204 TCN".
- **Nguồn:** docs/research/ep03_trieuda.md:15 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep03_trieuda.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep03-013] Năm sáp nhập Âu Lạc và cách thức (chiến tranh hay thuyết phục/uy hiếp): nêu cả hai mốc, n…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Năm sáp nhập Âu Lạc và cách thức (chiến tranh hay thuyết phục/uy hiếp): nêu cả hai mốc, nêu "chi tiết còn mơ hồ".
- **Nguồn:** docs/research/ep03_trieuda.md:13 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep03_trieuda.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep03-014] Tướng tiên phong và trận đánh sương núi: hư cấu (thẻ fiction).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Tướng tiên phong và trận đánh sương núi: hư cấu (thẻ fiction).
- **Nguồn:** docs/research/ep03_trieuda.md:17 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep03_trieuda.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep03-004 | Số quận Hán lập sau 111 TCN (9 quận): bỏ vì chưa kiểm chứng. | Số quận Hán lập sau 111 TCN (9 quận): bỏ vì chưa kiểm chứng. | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-005 | Bắc thuộc (bac_thuoc) | Thời kỳ nước ta nằm dưới sự cai trị của các triều đại phương Bắc. Sách chép mốc bắt đầu khác nhau (207 TCN hoặc 111 TCN); thời kỳ này kết thúc khi Ngô Quyền thắng ở Bạch Đằng năm 938. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-006 | Đại Cồ Việt (dai_co_viet) | Tên nước do Đinh Bộ Lĩnh đặt năm 968, kinh đô ở Hoa Lư. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-007 | dời đô (doi_do) | Chuyển kinh đô sang nơi khác. Năm 1010 vua Lý Thái Tổ dời đô từ Hoa Lư ra Đại La và đặt tên là Thăng Long. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-008 | sứ giả (su_gia) | Người được cử sang nước khác để chuyển lời hoặc thư của vua mình. Năm 196 TCN, sứ giả Lục Giả của nhà Hán đến gặp Triệu Đà. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-009 | tiên phong (tien_phong) | Đội đi đầu, mở đường cho cả đạo quân. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-010 | Vạn Xuân (van_xuan) | Tên nước do Lý Bí (Lý Nam Đế) đặt năm 544, nghĩa là muôn mùa xuân, với mong ước đất nước bền lâu. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-011 | xâm lược (xam_luoc) | Đem quân vào đánh chiếm đất nước khác. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-012 | xưng đế (xung_de) | Tự xưng là hoàng đế. Triệu Đà xưng đế; Lý Bí cũng xưng đế năm 544. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep03-015 | Triệu Đà là người Việt hay Hán: nguồn gốc phía bắc (Chân Định, Hà Bắc) theo en wiki; khôn… | Triệu Đà là người Việt hay Hán: nguồn gốc phía bắc (Chân Định, Hà Bắc) theo en wiki; không khẳng định thêm. Năm sinh/tuổi thọ (>100): bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep04 - Hai Bà Trưng (Thời Bắc thuộc; Năm 40–43)

#### [ep04-001] Checklist ep04: quân Mã Viện ~20.000 + 2.000 thuyền (hai wiki có thể cùng nguồn).

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** quân Mã Viện ~20.000 + 2.000 thuyền (hai wiki có thể cùng nguồn).
- **Nguồn:** docs/review-checklist.md:9
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:9`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep04-002] Địa danh: Mê Linh

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Quê Hai Bà Trưng và nơi đóng đô
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (21.18, 105.72); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c04_sisters, c04_65; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=me_linh`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep04-003] Vai trò và số phận Thi Sách (Tô Định giết / tham gia khởi nghĩa / Hậu Hán thư không nhắc)…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Thi Sách và nguyên nhân khởi nghĩa: Nhiều sách chép Tô Định giết Thi Sách nên Trưng Trắc nổi dậy báo thù. Nhưng Hậu Hán thư không nhắc đến ông, một sách Trung Hoa khác nói ông tham gia khởi nghĩa. Nhiều sử gia cho rằng nguyên nhân sâu xa là sự bóc lột và đồng hóa.
  > <sub>c04_thi_sach (ep04_haibatrung).body.vi</sub>
- **Nhận định cần kiểm:** Vai trò và số phận Thi Sách (Tô Định giết / tham gia khởi nghĩa / Hậu Hán thư không nhắc): thẻ legend c04_thi_sach nêu các cách chép.
- **Nguồn:** docs/research/ep04_haibatrung.md:13 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep04_haibatrung.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep04-004] c04_thi_sach: Thi Sách và nguyên nhân khởi nghĩa

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Nhiều sách chép Tô Định giết Thi Sách nên Trưng Trắc nổi dậy báo thù. Nhưng Hậu Hán thư không nhắc đến ông, một sách Trung Hoa khác nói ông tham gia khởi nghĩa. Nhiều sử gia cho rằng nguyên nhân sâu xa là sự bóc lột và đồng hóa.
  > <sub>codex[2].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Trưng sisters' rebellion; Wikipedia vi: Khởi nghĩa Hai Bà Trưng
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep04_haibatrung.json codex[2]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep04-005] c04_end: Số phận của Hai Bà: hai cách chép

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Hậu Hán thư của Trung Quốc chép Mã Viện bắt và chém hai bà. Sử Việt và dân gian kể hai bà nhảy xuống sông Hát để không đầu hàng. Các sử gia chưa thống nhất, nên game kể cả hai cách.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Trưng sisters' rebellion; Wikipedia vi: Khởi nghĩa Hai Bà Trưng; Hậu Hán thư (qua nguồn thứ cấp)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep04_haibatrung.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep04-016] Boss Tô Định: nhân vật có thật nhưng cảnh đánh là hư cấu (thẻ fiction).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Boss Tô Định: nhân vật có thật nhưng cảnh đánh là hư cấu (thẻ fiction).
- **Nguồn:** docs/research/ep04_haibatrung.md:20 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep04_haibatrung.md:20`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep04-006 | Hát Môn hội thề ngày 4/9 năm 39, Cấm Khê, tướng Đô Dương, Lãng Bạc vị trí: chỉ vi.wikiped… | Hát Môn hội thề ngày 4/9 năm 39, Cấm Khê, tướng Đô Dương, Lãng Bạc vị trí: chỉ vi.wikipedia, bỏ hoặc nêu thận trọng. | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-007 | cửa sông (cua_song) | Nơi một dòng sông đổ ra biển hoặc đổ vào sông lớn khác. Hai Bà Trưng dựng cờ khởi nghĩa ở cửa sông Hát. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-008 | đầu hàng (dau_hang) | Chịu thua và thôi không chống lại nữa. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-009 | độc lập (doc_lap) | Tự mình làm chủ đất nước, không bị nước khác cai trị. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-010 | đồng hóa (dong_hoa) | Ép một dân tộc bỏ phong tục, cách sống của mình để theo phong tục của kẻ cai trị. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-011 | khởi nghĩa (khoi_nghia) | Nhân dân đứng lên cầm vũ khí chống lại kẻ cai trị. Ví dụ: khởi nghĩa Hai Bà Trưng năm 40. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-012 | lên ngôi (len_ngoi) | Bắt đầu làm vua. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-013 | thái thú (thai_thu) | Quan đứng đầu một quận, do triều đình phương Bắc cử sang cai trị nước ta thời Bắc thuộc. Ví dụ: Tô Định. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-014 | Chuyện cưỡi voi, câu "Giặc đến nhà đàn bà cũng đánh" (diễn giải bị tranh luận): bỏ. | Chuyện cưỡi voi, câu "Giặc đến nhà đàn bà cũng đánh" (diễn giải bị tranh luận): bỏ. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-015 | Cột đồng Mã Viện và việc nấu trống đồng đúc ngựa: chỉ một nguồn đáng tin hoặc nguồn thứ c… | Cột đồng Mã Viện và việc nấu trống đồng đúc ngựa: chỉ một nguồn đáng tin hoặc nguồn thứ cấp yếu, bỏ. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-017 | 65 hay 56 thành; phạm vi 2/4/7 quận: nêu 65 và 56, bỏ phạm vi. | 65 hay 56 thành; phạm vi 2/4/7 quận: nêu 65 và 56, bỏ phạm vi. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-018 | Ngày mất của Hai Bà (mùng 6/3 âm lịch năm 43, hoặc tháng 2/42): nguồn mâu thuẫn, bỏ. | Ngày mất của Hai Bà (mùng 6/3 âm lịch năm 43, hoặc tháng 2/42): nguồn mâu thuẫn, bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep04-019 | Số quân khởi nghĩa (80.000?) và thương vong: bỏ. | Số quân khởi nghĩa (80.000?) và thương vong: bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep05 - Bà Triệu (Thời Bắc thuộc; Năm 248)

#### [ep05-001] c05_saying: Lời tuyên bố nổi tiếng

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 11
- **Người chơi thấy (vi):**
  > Sách cũ kể bà từng nói muốn cưỡi cơn gió mạnh, đạp sóng dữ, chém cá kình ở biển Đông. Từng chữ được chép khác nhau, chưa chắc là lời bà nói thật. Vì vậy trong game, nhân vật lịch sử không có lời thoại tự bịa.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Lady Triệu (các dị bản)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep05_batrieu.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-002] c05_end: Số phận của Bà Triệu

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Các sách chép khác nhau: có sách nói bà bị giết, có sách nói bà tự vẫn, và nơi an táng không rõ. Truyền thống Việt Nam kể bà hy sinh ở núi Tùng, Hậu Lộc, Thanh Hóa. Ngày mất cũng được ghi khác nhau.
  > <sub>codex[7].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Lady Triệu; Bảo tàng Lịch sử quốc gia; Quân đội nhân dân
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep05_batrieu.json codex[7]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-003] Nhân vật: Bà Triệu

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Sách cũ kể bà từng nói muốn cưỡi cơn gió mạnh, đạp sóng dữ, chém cá kình ở biển Đông.
  > <sub>line.vi</sub>
  > Khởi nghĩa ở Cửu Chân năm 248 chống nhà Ngô
  > <sub>event.vi</sub>
- **Nhận định cần kiểm:** Đánh dấu uncertain:true (năm sinh/mất hoặc vai trò không chắc). Năm: sinh khoảng 226, mất lúc 21–23 tuổi
- **Nguồn:** thẻ: c05_who, c05_uprising_248 (xem nguồn trong thẻ)
- **Lý do gắn cờ:** people.json đánh dấu uncertain:true. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/people.json id=ba_trieu`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-004] Địa danh: Núi Nưa

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Truyền thuyết kể Bà Triệu luyện quân ở đây
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (19.71, 105.62); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c05_brother_nua; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/places.json id=nui_nua`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-005] Lời tuyên bố "cưỡi gió mạnh, đạp sóng dữ, chém cá kình": dị bản khác nhau; nêu legend, kh…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Lời tuyên bố "cưỡi gió mạnh, đạp sóng dữ, chém cá kình": dị bản khác nhau; nêu legend, không đặt vào miệng nhân vật.
- **Nguồn:** docs/research/ep05_batrieu.md:13 (mục: Disputed / uncertain (labelled legend or omitted))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (labelled legend or omitted)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep05_batrieu.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-006] Checklist ep05: c05_uprising_248, c05_lu_yin, c05_who; tuổi/năm sinh của Bà Triệu.

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** c05_uprising_248, c05_lu_yin, c05_who; tuổi/năm sinh của Bà Triệu.
- **Nguồn:** docs/review-checklist.md:10
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:10`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-007] c05_brother_nua: Anh trai và núi Nưa

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Truyền thống Việt Nam kể bà có anh là Triệu Quốc Đạt, và hai anh em tập hợp nghĩa sĩ, luyện quân trên núi Nưa (Thanh Hóa) trước khi khởi nghĩa. Các sử liệu cổ không xác nhận những chi tiết này.
  > <sub>codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Bảo tàng Lịch sử quốc gia; Wikipedia en: Lady Triệu
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep05_batrieu.json codex[3]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-008] c05_elephant: Voi chiến và áo vàng

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Hình ảnh bà cưỡi voi, mặc áo vàng ra trận, và những chuyện lạ về vóc dáng của bà chỉ có trong sách và truyện kể về sau. Các nhà sử học coi đó là truyền thuyết. Nó thể hiện lòng ngưỡng mộ của người đời sau.
  > <sub>codex[5].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Lady Triệu; Bảo tàng Lịch sử quốc gia
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep05_batrieu.json codex[5]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-009] Anh Triệu Quốc Đạt, núi Nưa, căn cứ Bồ Điền, "Nhụy Kiều tướng quân": truyền thống Việt, n…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Anh Triệu Quốc Đạt, núi Nưa, căn cứ Bồ Điền, "Nhụy Kiều tướng quân": truyền thống Việt, nguồn chính chỉ BTLSQG và các trang thứ cấp: gắn legend (chỉ nêu Quốc Đạt, Nưa).
- **Nguồn:** docs/research/ep05_batrieu.md:11 (mục: Disputed / uncertain (labelled legend or omitted))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (labelled legend or omitted)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep05_batrieu.md:11`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep05-013] Boss Lục Dận: có thật; cảnh đánh hư cấu.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Boss Lục Dận: có thật; cảnh đánh hư cấu.
- **Nguồn:** docs/research/ep05_batrieu.md:18 (mục: Disputed / uncertain (labelled legend or omitted))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (labelled legend or omitted)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep05_batrieu.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep05-010 | Voi, áo vàng, vóc dáng, trở thành thần, "Sinh vi tướng, tử vi thần": legend; "Sinh vi tướ… | Voi, áo vàng, vóc dáng, trở thành thần, "Sinh vi tướng, tử vi thần": legend; "Sinh vi tướng tử vi thần" bỏ (chỉ một nguồn). | single,legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep05-011 | cọc (coc) | Cây gỗ vót nhọn cắm xuống lòng sông để chặn thuyền địch. Ở Bạch Đằng, cọc nhọn được giấu dưới nước lúc triều lên. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep05-012 | Bà được các triều đại sau phong tặng (nhà Lý, theo en wiki): chỉ một nguồn, không dùng; c… | Bà được các triều đại sau phong tặng (nhà Lý, theo en wiki): chỉ một nguồn, không dùng; chỉ nói chung là được tôn vinh. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep05-014 | Số phận: bị giết (Kiernan, Taylor) / tự vẫn (Trần Trọng Kim); núi Tùng (Hậu Lộc) là truyề… | Số phận: bị giết (Kiernan, Taylor) / tự vẫn (Trần Trọng Kim); núi Tùng (Hậu Lộc) là truyền thống; ngày mất 22/2 hay tháng 4: bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep05-015 | Số quân Lục Dận (6.000 hay 8.000) và con số "hơn 30.000 hộ": bỏ. | Số quân Lục Dận (6.000 hay 8.000) và con số "hơn 30.000 hộ": bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep05-016 | Giả thuyết Lê Mạnh Thát (bà không thua năm 248): chưa được đồng thuận, bỏ. | Giả thuyết Lê Mạnh Thát (bà không thua năm 248): chưa được đồng thuận, bỏ. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep06 - Vạn Xuân 544 (Thời Bắc thuộc; 544)

#### [ep06-001] Checklist ep06: cái chết của Dương Sàn c.550 chỉ vi.wiki; năm khởi nghĩa 541/542/543…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** cái chết của Dương Sàn c.550 chỉ vi.wiki; năm khởi nghĩa 541/542/543 (dùng 542).
- **Nguồn:** docs/review-checklist.md:11
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:11`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-002] Dương Sàn killed by Triệu: stated by vi Wikipedia and consistent with the textbook narrat…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Dương Sàn killed by Triệu: stated by vi Wikipedia and consistent with the textbook narrative ("won a counterattack c.550"), but only one source names Dương Sàn explicitly; flagged for human check.
- **Nguồn:** docs/research/ep06_lynamde.md:27 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep06_lynamde.md:27`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-003] Nhân vật: Lý Bí (Lý Nam Đế)

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Năm 544 Lý Bí xưng đế, thường gọi là Lý Nam Đế, đặt tên nước là Vạn Xuân, nghĩa là muôn mùa xuân, mong đất nước bền lâu.
  > <sub>line.vi</sub>
  > Xưng đế năm 544, đặt tên nước là Vạn Xuân
  > <sub>event.vi</sub>
- **Nhận định cần kiểm:** Đánh dấu uncertain:true (năm sinh/mất hoặc vai trò không chắc). Năm: mất khoảng 548
- **Nguồn:** thẻ: c06_ly_bi, c06_van_xuan (xem nguồn trong thẻ)
- **Lý do gắn cờ:** people.json đánh dấu uncertain:true. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/people.json id=ly_bi`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-004] Lý Nam Đế death: 547 (en Wikipedia, "assassinated") vs 548 (vi Wikipedia): codex says "ar…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Lý Nam Đế death: 547 (en Wikipedia, "assassinated") vs 548 (vi Wikipedia): codex says "around 548", cause not stated.
- **Nguồn:** docs/research/ep06_lynamde.md:24 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep06_lynamde.md:24`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-005] Triệu Quang Phục's enthronement: 548 / 550 / 555 (different sources): codex lists the spr…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Triệu Quang Phục's enthronement: 548 / 550 / 555 (different sources): codex lists the spread; the game just says "later".
- **Nguồn:** docs/research/ep06_lynamde.md:25 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep06_lynamde.md:25`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-006] 542: Lý Bí rises against the Liang dynasty; Liang governor Tiêu Tư flees to Quảng Châu. (…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** 542: Lý Bí rises against the Liang dynasty; Liang governor Tiêu Tư flees to Quảng Châu. (vi.wikipedia Nhà Tiền Lý; textbook lesson hoc247; en.wikipedia gives 541 infobox / 543 body: see disputed)
- **Nguồn:** docs/research/ep06_lynamde.md:4 (mục: Verified key facts (2+ sources each unless noted))
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep06_lynamde.md:4`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-007] Địa danh: Đầm Dạ Trạch

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Căn cứ du kích của Triệu Quang Phục
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (20.83, 105.98); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c06_da_trach; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=da_trach`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-008] c06_legend_claw: Vuốt rồng thần

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Truyền thuyết kể rằng thần Chử Đồng Tử cho Triệu Quang Phục vuốt rồng gắn lên mũ để đánh thắng giặc. Đây là chuyện dân gian, không có bằng chứng sử học chắc chắn.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Nhà Tiền Lý (nêu là truyền thuyết); văn hóa dân gian
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep06_lynamde.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-009] Capital: Long Biên (most sources) vs Tô Lịch river-mouth area (hoc247): both noted in cod…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Capital: Long Biên (most sources) vs Tô Lịch river-mouth area (hoc247): both noted in codex.
- **Nguồn:** docs/research/ep06_lynamde.md:23 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep06_lynamde.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-010] Uprising year 541 / 542 / 543: game uses 542 (textbook).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Uprising year 541 / 542 / 543: game uses 542 (textbook).
- **Nguồn:** docs/research/ep06_lynamde.md:22 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep06_lynamde.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-011] Divine dragon claw (Chử Đồng Tử): labelled legend.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Divine dragon claw (Chử Đồng Tử): labelled legend.
- **Nguồn:** docs/research/ep06_lynamde.md:28 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep06_lynamde.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-019] Title "Lý Nam Đế": vi Wikipedia says he proclaimed "Nam Việt Đế"; "Lý Nam Đế" is the stan…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Title "Lý Nam Đế": vi Wikipedia says he proclaimed "Nam Việt Đế"; "Lý Nam Đế" is the standard textbook/later name.
- **Nguồn:** docs/research/ep06_lynamde.md:31 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep06_lynamde.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep06-020] Boss/enemy waves are game abstractions; Sậy is fiction.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Boss/enemy waves are game abstractions; Sậy is fiction.
- **Nguồn:** docs/research/ep06_lynamde.md:32 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep06_lynamde.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep06-012 | đê (de) | Bờ đất đắp cao dọc sông để ngăn nước lũ tràn vào làng và ruộng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-013 | du kích (du_kich) | Lối đánh bằng những toán quân nhỏ, bất ngờ tấn công rồi rút nhanh, dựa vào địa hình quen thuộc. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-014 | hoàng đế (hoang_de) | Vua của một nước hoặc triều đại, mang tước hiệu cao hơn vương. Đinh Bộ Lĩnh lên ngôi hoàng đế năm 968. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-015 | kháng chiến (khang_chien) | Cuộc chiến đấu lâu dài của dân tộc chống kẻ xâm lược. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-016 | phản công (phan_cong) | Đang bị đánh thì quay lại tấn công trở lại. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-017 | thứ sử (thu_su) | Quan đứng đầu một châu thời xưa. Viên thứ sử Tiêu Tư của nhà Lương đã bỏ chạy khi Lý Bí nổi dậy. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-018 | Lý Bí's ancestry (northern refugee vs local elite): omitted. | Lý Bí's ancestry (northern refugee vs local elite): omitted. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-021 | Lý Phật Tử / Nhã Lang / Cảo Nương marriage story: omitted (legendary). | Lý Phật Tử / Nhã Lang / Cảo Nương marriage story: omitted (legendary). | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep06-022 | Location of Dạ Trạch marsh not stated (omitted). | Location of Dạ Trạch marsh not stated (omitted). | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep07 - Mai Hắc Đế và Bố Cái Đại Vương (Thời Bắc thuộc; 722 và cuối thế kỷ VIII)

#### [ep07-001] Checklist ep07: Đường Lâm thuộc Sơn Tây hay không; lý giải thẻ vải chỉ vi.wiki; tên H…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Đường Lâm thuộc Sơn Tây hay không; lý giải thẻ vải chỉ vi.wiki; tên Hán "Zhao Chang" là phiên âm tự đoán.
- **Nguồn:** docs/review-checklist.md:12
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:12`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-002] Mai Thúc Loan start year 713 vs 722; end 722 vs 723: codex card (legend/disputed) lists b…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Mai Thúc Loan start year 713 vs 722; end 722 vs 723: codex card (legend/disputed) lists both. Year label in the episode avoids a single start year; only "722" appears as the Tang-records date.
- **Nguồn:** docs/research/ep07_maithucloan_phunghung.md:23 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep07_maithucloan_phunghung.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-003] Phùng Hưng dates: uprising 766/776/782-791; death 791 vs 802 (Toàn thư); Phùng An surrend…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Phùng Hưng dates: uprising 766/776/782-791; death 791 vs 802 (Toàn thư); Phùng An surrender 791 vs 803; reign length 7 vs 11 years: omitted/hedged in a legend-disputed card. Textbook (Kết nối tri thức/Lịch sử 6) uses 776-791.
- **Nguồn:** docs/research/ep07_maithucloan_phunghung.md:26 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep07_maithucloan_phunghung.md:26`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-004] c07_lychee: Chuyện cống vải

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Một nguồn, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Truyền thuyết kể ông dẫn dân phu gánh vải tiến vua Đường rồi nổi dậy. Các nhà sử học nghi ngờ chuyện này, vì việc cống vải cho nhà Đường nổi tiếng là vải từ miền nam Trung Hoa, không phải từ Hoan Châu.
  > <sub>codex[4].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Mai Hắc Đế (nêu là truyền thuyết)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep07_maithucloan_phunghung.json codex[4]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-005] c07_lychee: reasoning (tribute lychees came from southern China) is from vi Wikipedia's d…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Chuyện cống vải: Truyền thuyết kể ông dẫn dân phu gánh vải tiến vua Đường rồi nổi dậy. Các nhà sử học nghi ngờ chuyện này, vì việc cống vải cho nhà Đường nổi tiếng là vải từ miền nam Trung Hoa, không phải từ Hoan Châu.
  > <sub>c07_lychee (ep07_maithucloan_phunghung).body.vi</sub>
- **Nhận định cần kiểm:** c07_lychee: reasoning (tribute lychees came from southern China) is from vi Wikipedia's discussion only; human check suggested.
- **Nguồn:** docs/research/ep07_maithucloan_phunghung.md:31 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep07_maithucloan_phunghung.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-006] c07_mai_dates: Năm nào Mai Thúc Loan khởi nghĩa?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Sử đời Đường ghi năm 722, nhiều học giả theo mốc này. Một số sách Việt (như Việt điện u linh) và sách giáo khoa ghi năm 713. Mốc kết thúc thường là 722 hoặc 723. Chưa có kết luận chắc chắn.
  > <sub>codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Mai Hắc Đế; Cambridge JRAS; SGK Lịch sử 6
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep07_maithucloan_phunghung.json codex[3]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-007] c07_phung_dates: Các mốc năm của Phùng Hưng

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Sách giáo khoa ghi khởi nghĩa khoảng 776–791. Một số nguồn ghi 766–791 hoặc 782; về năm mất, Đại Việt sử ký toàn thư ghi 802 trong khi nhiều nhà nghiên cứu ghi 791. Phùng An quy phục năm 791 hoặc 803. Các sách chưa thống nhất.
  > <sub>codex[7].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** SGK Lịch sử 6; Wikipedia en: Phùng Hưng; Người Kể Sử; Cambridge JRAS
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep07_maithucloan_phunghung.json codex[7]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-008] Địa danh: Đường Lâm

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Quê của Phùng Hưng
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (21.16, 105.47); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c07_phung_hung; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=duong_lam`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-009] Địa danh: Thành Vạn An

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Thành do Mai Thúc Loan xây
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (18.7, 105.5); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c07_mai; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=van_an`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-010] Location of Đường Lâm (Sơn Tây vs Phong Châu): codex says only the commonly cited Sơn Tây…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Location of Đường Lâm (Sơn Tây vs Phong Châu): codex says only the commonly cited Sơn Tây (Hà Nội) in a quiz explanation; flagged.
- **Nguồn:** docs/research/ep07_maithucloan_phunghung.md:29 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep07_maithucloan_phunghung.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep07-011] The boss fight with Cao Chính Bình is a game abstraction (sources say he died of illness…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):**
  > Bống và cảnh đánh trong game: Bống là nhân vật hư cấu. Cảnh đánh viên quan đô hộ Cao Chính Bình trong game cũng là hư cấu để chơi: theo sử, ông ốm chết trong lúc thành bị vây, không có trận đánh tay đôi.
  > <sub>c07_fiction (ep07_maithucloan_phunghung).body.vi</sub>
- **Nhận định cần kiểm:** The boss fight with Cao Chính Bình is a game abstraction (sources say he died of illness during the siege): labelled fiction card c07_fiction; Bống is fiction.
- **Nguồn:** docs/research/ep07_maithucloan_phunghung.md:30 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep07_maithucloan_phunghung.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep07-012 | An Nam (an_nam) | Tên nhà Đường đặt cho đất của người Việt khi lập An Nam đô hộ phủ năm 679. Về sau tên này còn được dùng nhiều lần. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-013 | bao vây (bao_vay) | Quân bao quanh một thành hoặc một đạo quân, không cho ra vào. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-014 | đô hộ (do_ho) | Cai trị đất nước khác bằng sức mạnh. Năm 679 nhà Đường đặt An Nam đô hộ phủ để cai trị đất của người Việt; quan đô hộ là viên quan đứng đầu nơi đó. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-015 | nghĩa quân (nghia_quan) | Quân của một cuộc khởi nghĩa, gồm những người dân tự đứng lên đánh giặc. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-016 | Mai's troop numbers (30,000 / 40,000 / 300-400,000) and allies (Lâm Ấp, Chân Lạp, Kim Lân… | Mai's troop numbers (30,000 / 40,000 / 300-400,000) and allies (Lâm Ấp, Chân Lạp, Kim Lân): omitted (conflicting, inflated). | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-017 | Lychee tribute origin story, mother's miraculous birth, Mai Thị Cầu etc.: lychee labelled… | Lychee tribute origin story, mother's miraculous birth, Mai Thị Cầu etc.: lychee labelled legend; others omitted. | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-018 | Tiger-killing / buffalo-wrestling legends: omitted. | Tiger-killing / buffalo-wrestling legends: omitted. | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep07-019 | Phùng Hưng as "Đô Quân", brother titles, Đỗ Anh Hàn's role (Tang histories credit Đỗ Anh… | Phùng Hưng as "Đô Quân", brother titles, Đỗ Anh Hàn's role (Tang histories credit Đỗ Anh Hàn): omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep08 - Họ Khúc tự chủ (Thời tự chủ; 905)

#### [ep08-001] Checklist ep08: số phận Độc Cô Tổn; Khúc Thừa Dụ – Khúc Hạo là cha con (vi.wiki); 923…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** số phận Độc Cô Tổn; Khúc Thừa Dụ – Khúc Hạo là cha con (vi.wiki); 923 vs 930.
- **Nguồn:** docs/review-checklist.md:13
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-002] c08_dates: Điều còn tranh luận

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Toàn thư và Cương mục ghi năm 923, các sử Trung Quốc cũ ghi 930; nhiều nhà sử học nghiêng về 930. Toàn thư không nhắc Khúc Thừa Dụ. Quan hệ Khúc Hạo, Khúc Thừa Mỹ là cha con hay anh em cũng được chép khác nhau.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Họ Khúc; Wikipedia en: Khúc Thừa Mỹ, Khúc Hạo, Khúc clan
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep08_khuc.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-003] Fall of the Khúc: 923 (Toàn thư, Cương mục) vs 930 (Chinese sources, favoured by modern h…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Điều còn tranh luận: Toàn thư và Cương mục ghi năm 923, các sử Trung Quốc cũ ghi 930; nhiều nhà sử học nghiêng về 930. Toàn thư không nhắc Khúc Thừa Dụ. Quan hệ Khúc Hạo, Khúc Thừa Mỹ là cha con hay anh em cũng được chép khác nhau.
  > <sub>c08_dates (ep08_khuc).body.vi</sub>
- **Nhận định cần kiểm:** Fall of the Khúc: 923 (Toàn thư, Cương mục) vs 930 (Chinese sources, favoured by modern historians). Game uses 930 and states the dispute (c08_dates).
- **Nguồn:** docs/research/ep08_khuc.md:21 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep08_khuc.md:21`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-004] Khúc Hạo-Khúc Thừa Mỹ relationship: father/son (Toàn thư) vs brothers (some sources). Out…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Điều còn tranh luận: Toàn thư và Cương mục ghi năm 923, các sử Trung Quốc cũ ghi 930; nhiều nhà sử học nghiêng về 930. Toàn thư không nhắc Khúc Thừa Dụ. Quan hệ Khúc Hạo, Khúc Thừa Mỹ là cha con hay anh em cũng được chép khác nhau.
  > <sub>c08_dates (ep08_khuc).body.vi</sub>
- **Nhận định cần kiểm:** Khúc Hạo-Khúc Thừa Mỹ relationship: father/son (Toàn thư) vs brothers (some sources). Outro now says only "succeeded Khúc Hạo"; flagged in c08_dates. (Khúc Thừa Dụ-Khúc Hạo as father/son is stated as in vi Wikipedia.)
- **Nguồn:** docs/research/ep08_khuc.md:22 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep08_khuc.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-005] Whether the Khúc were nominal Tang/Liang vassals vs effectively independent: card c08_aut…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Ý nghĩa của thời họ Khúc: Họ Khúc cai quản ba đời. Họ chưa xưng vua và vẫn nhận chức do triều phương Bắc phong, nhưng thực tế tự quản lý đất nước. Nhiều sử gia xem đây là bước đầu của nền tự chủ, trước chiến thắng Bạch Đằng 938.
  > <sub>c08_autonomy (ep08_khuc).body.vi</sub>
- **Nhận định cần kiểm:** Whether the Khúc were nominal Tang/Liang vassals vs effectively independent: card c08_autonomy words it neutrally.
- **Nguồn:** docs/research/ep08_khuc.md:25 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep08_khuc.md:25`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-006] The "defend Đại La against bandits" gameplay, the bandit boss and Mít are fiction; no doc…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** The "defend Đại La against bandits" gameplay, the bandit boss and Mít are fiction; no documented battle was found. A human may prefer a different gameplay frame.
- **Nguồn:** docs/research/ep08_khuc.md:29 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep08_khuc.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-007] ep11's bible says Dương Đình Nghệ expelled Southern Han in 931, i.e. one year after 930 h…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** ep11's bible says Dương Đình Nghệ expelled Southern Han in 931, i.e. one year after 930 here, consistent. Outro b10 says "Not long after".
- **Nguồn:** docs/research/ep08_khuc.md:30 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep08_khuc.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-011] Toàn thư and Việt sử lược do not mention Khúc Thừa Dụ; one view says Khúc Hạo acted in hi…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Toàn thư and Việt sử lược do not mention Khúc Thừa Dụ; one view says Khúc Hạo acted in his father's name: stated only that the Toàn thư omits him.
- **Nguồn:** docs/research/ep08_khuc.md:23 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep08_khuc.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep08-012] Detail "Tang governor Độc Cô Tổn was removed (and killed)": hedged as "removed"; the exac…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Detail "Tang governor Độc Cô Tổn was removed (and killed)": hedged as "removed"; the exact circumstances were not cross-checked.
- **Nguồn:** docs/research/ep08_khuc.md:26 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep08_khuc.md:26`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep08-008 | hào trưởng (hao_truong) | Người giàu có, có thế lực ở một vùng và có nhiều người theo. Khúc Thừa Dụ là hào trưởng ở Hồng Châu (nay thuộc Hải Dương). | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep08-009 | tiết độ sứ (tiet_do_su) | Quan đứng đầu một vùng đất thời xưa, nắm cả việc quân lẫn việc cai trị. Họ Khúc và Dương Đình Nghệ giữ chức này khi giành lại quyền tự chủ. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep08-010 | tự chủ (tu_chu) | Tự mình cai quản đất nước, không phụ thuộc vào ai. Họ Khúc đặt nền móng cho thời kỳ tự chủ. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep08-013 | Start of Khúc period counted from 880 by Việt sử tiêu án: omitted. | Start of Khúc period counted from 880 by Việt sử tiêu án: omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep08-014 | Number of giáp (314): omitted. | Number of giáp (314): omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep08-015 | Southern Han aggressor named as Liu Yan (Lưu Nghiễm) in en Wikipedia; generals Lý Thủ Dun… | Southern Han aggressor named as Liu Yan (Lưu Nghiễm) in en Wikipedia; generals Lý Thủ Dung/Lương Khắc Trinh per vi Wikipedia: omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep10 - Dương Đình Nghệ đuổi quân Nam Hán (Thời tự chủ; 931)

#### [ep10-001] "Lò vật" (wrestling school to recruit men) and the village (làng Giàng / Dàng / Ràng, Dươ…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 14
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** "Lò vật" (wrestling school to recruit men) and the village (làng Giàng / Dàng / Ràng, Dương Xá, Thiệu Hóa or Thiệu Yên): only found in vi.wikipedia and pages derived from it, spellings differ, en.wikipedia infobox even puts it in Bắc Ninh (an error). Game: wrestling school mentioned only inside the legend card as "chưa chắc chắn"; village name omitted (only "Ái Châu, nay thuộc Thanh Hóa").
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:33 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-002] Length of rule: 931-937 is about six years (a passage returned by search, apparently from…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Nháp AI  |  **Điểm:** 11
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Length of rule: 931-937 is about six years (a passage returned by search, apparently from Trần Trọng Kim's Việt Nam sử lược but not opened at its source: "Được 6 năm, Dương Diên Nghệ bị người nha tướng là Kiểu Công Tiện giết đi"); a Wikipedia-derived line on nguoikesu.com says "Được 8 năm". Game: "khoảng sáu năm".
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:42 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-003] What Lý Tiến did: Toàn thư says he hurried to warn the Southern Han ruler ("馳以告漢主"); Tư t…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Điều còn chưa rõ: Toàn thư chép Lý Tiến vội báo tin cho vua Nam Hán. Sử Trung Quốc lại chép ông ta nhận của đút lót nên im lặng, sau bị vua Nam Hán giết. Có sách chép Kiều Công Tiễn là con nuôi của Dương Đình Nghệ, có sách chỉ gọi là tướng. Các sách chép khác nhau.
  > <sub>c10_disputes (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** What Lý Tiến did: Toàn thư says he hurried to warn the Southern Han ruler ("馳以告漢主"); Tư trị thông giám says he took bribes and did not report, and was executed after fleeing ("受其賂，不以聞 ... 進逃歸，漢主殺之"). Game: main text says only that he fled; both versions are in the legend card c10_disputes.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:35 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-004] 923 (Toàn thư, Cương mục) vs 930 (Chinese sources): game uses 930, as ep08 does, and c10_…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Nam Hán chiếm Đại La: Năm 930, quân Nam Hán, một nước ở phía nam Trung Hoa, bắt Khúc Thừa Mỹ và chiếm thành Đại La. Vua Nam Hán để tướng Lý Tiến ở lại giữ thành. Toàn thư ghi việc này vào năm 923, nhưng nhiều nhà sử học theo năm 930.
  > <sub>c10_background (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** 923 (Toàn thư, Cương mục) vs 930 (Chinese sources): game uses 930, as ep08 does, and c10_background states the 923 reading.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:40 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:40`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-005] c10_disputes: Điều còn chưa rõ

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Toàn thư chép Lý Tiến vội báo tin cho vua Nam Hán. Sử Trung Quốc lại chép ông ta nhận của đút lót nên im lặng, sau bị vua Nam Hán giết. Có sách chép Kiều Công Tiễn là con nuôi của Dương Đình Nghệ, có sách chỉ gọi là tướng. Các sách chép khác nhau.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Đại Việt sử ký toàn thư, Ngoại kỷ q.5 (Wikisource); Tư trị thông giám, q.277 (Wikisource); Wikipedia en: Kiều Công Tiễn (dẫn Đại Việt sử lược); Wikipedia zh: 楊廷藝
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep10_duongdinhnghe931.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-006] Checklist ep10: tên tướng Nam Hán "Trần Bảo" làm trùm; mốc 931; ghi chú ở `docs/resea…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** tên tướng Nam Hán "Trần Bảo" làm trùm; mốc 931; ghi chú ở `docs/research/ep10_duongdinhnghe931.md`.
- **Nguồn:** docs/review-checklist.md:31
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-007] The "3,000 con nuôi": attested in both Toàn thư and Tư trị thông giám, but the Toàn thư s…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Ba nghìn con nuôi: Sử cũ chép Dương Đình Nghệ nuôi ba nghìn 'con nuôi' để mưu giành lại Giao Châu. Các nhà sử học hiểu đó là những người lính thân tín được ông coi như con. Con số 3.000 là số tròn, khó kiểm chứng. Chuyện ông mở lò vật để chiêu mộ người tài cũng chưa chắc chắn.
  > <sub>c10_con_nuoi (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** The "3,000 con nuôi": attested in both Toàn thư and Tư trị thông giám, but the Toàn thư sentence is nearly word for word the Chinese one, so it is probably one tradition, not two. 3,000 is a round figure; "giả tử" are understood as sworn retainers/soldiers, not children (Cương mục note: 3,000 soldiers). zh.wikipedia reads it as Lý Tiến's accusation. Game: card c10_con_nuoi is kind "legend", says "sử cũ chép", "số tròn, khó kiểm chứng".
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:32 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-008] c10_con_nuoi: Ba nghìn con nuôi

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Sử cũ chép Dương Đình Nghệ nuôi ba nghìn 'con nuôi' để mưu giành lại Giao Châu. Các nhà sử học hiểu đó là những người lính thân tín được ông coi như con. Con số 3.000 là số tròn, khó kiểm chứng. Chuyện ông mở lò vật để chiêu mộ người tài cũng chưa chắc chắn.
  > <sub>codex[2].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Tư trị thông giám, q.277 (Wikisource); Đại Việt sử ký toàn thư, Ngoại kỷ q.5 (Wikisource); Khâm định Việt sử thông giám cương mục, Tiền biên q.5; Wikipedia vi: Dương Đình Nghệ (chuyện lò vật)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep10_duongdinhnghe931.json codex[2]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-009] Name of the relief commander: Trần Bảo (Toàn thư, Cương mục) vs Trình Bảo / Cheng Bao (Tư…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Trần Bảo, tướng Nam Hán: Trần Bảo được vua Nam Hán sai đem quân sang cứu Lý Tiến. Khi ông ta đến nơi thì thành đã mất, nên ông ta cho quân vây thành. Dương Đình Nghệ đem quân ra đánh, Trần Bảo thua và chết trận. Sử Trung Quốc chép tên ông ta là Trình Bảo.
  > <sub>c10_tran_bao (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** Name of the relief commander: Trần Bảo (Toàn thư, Cương mục) vs Trình Bảo / Cheng Bao (Tư trị thông giám, Tân Ngũ đại sử). His rank is "thừa chỉ" (承旨), the game calls him "tướng Nam Hán". Game uses Trần Bảo and gives the variant in c10_tran_bao and quiz q10_04.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:37 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:37`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-010] Name of the hero: Đình Nghệ (廷藝, Toàn thư) vs Diên Nghệ (延藝, Cương mục, Tống sử, Trần Trọ…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Dương Đình Nghệ: Dương Đình Nghệ là người Ái Châu, nay thuộc Thanh Hóa, và là tướng cũ của họ Khúc. Năm 931 ông đuổi quân Nam Hán khỏi Đại La. Có sách chép tên ông là Dương Diên Nghệ, vì hai chữ Hán 'Đình' và 'Diên' viết gần giống nhau.
  > <sub>c10_duong_dinh_nghe (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** Name of the hero: Đình Nghệ (廷藝, Toàn thư) vs Diên Nghệ (延藝, Cương mục, Tống sử, Trần Trọng Kim). Stated in c10_duong_dinh_nghe.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:38 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:38`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-011] Kiều Công Tiễn as "con nuôi" of Dương Đình Nghệ: en.wikipedia cites Đại Việt sử lược; Toà…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Điều còn chưa rõ: Toàn thư chép Lý Tiến vội báo tin cho vua Nam Hán. Sử Trung Quốc lại chép ông ta nhận của đút lót nên im lặng, sau bị vua Nam Hán giết. Có sách chép Kiều Công Tiễn là con nuôi của Dương Đình Nghệ, có sách chỉ gọi là tướng. Các sách chép khác nhau.
  > <sub>c10_disputes (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** Kiều Công Tiễn as "con nuôi" of Dương Đình Nghệ: en.wikipedia cites Đại Việt sử lược; Toàn thư and Cương mục say nha tướng. Stated as differing in c10_disputes. Spelling Kiều Công Tiễn / Kiểu Công Tiện also varies; the game follows ep11.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:44 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:44`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-012] Check the Toàn thư and Cương mục passages against a printed Vietnamese edition (the Vietn…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Check the Toàn thư and Cương mục passages against a printed Vietnamese edition (the Vietnamese-language Toàn thư pages on Wikisource/nguoikesu could not be opened; the Chinese text on zh.wikisource and an English Cương mục translation were used).
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:55 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:55`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-013] Confirm the boss name choice (Trần Bảo vs Trình Bảo, or fall back to a role name such as…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Confirm the boss name choice (Trần Bảo vs Trình Bảo, or fall back to a role name such as "Tướng viện binh Nam Hán") and the wording "tướng" for a "thừa chỉ".
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:56 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:56`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-014] Date inside 931: Toàn thư puts the entry under winter, 12th lunar month of Tân Mão (which…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date inside 931: Toàn thư puts the entry under winter, 12th lunar month of Tân Mão (which falls in January 932 by the solar calendar) and then says "that year"; vi.wikipedia Thời kỳ tự chủ says March 931; Tư trị thông giám only "that year". Game: "năm 931" only.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:36 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:36`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-016] Month of the murder: third lunar month of Đinh Dậu (Toàn thư); web pages write "tháng 3"…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Month of the murder: third lunar month of Đinh Dậu (Toàn thư); web pages write "tháng 3" or "tháng 4" 937. Game: "mùa xuân năm 937".
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:45 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:45`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-017] Ngô Quyền in the 931 campaign (as vanguard) appears in one study site only: not used. Whe…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ngô Quyền in the 931 campaign (as vanguard) appears in one study site only: not used. When he was given Ái Châu is undated in the chronicles (en.wikipedia says "by 934" after Kiernan): game gives no year.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:46 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:46`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-018] Vocabulary pair "to betray / phản bội" on card c10_937 implies a judgement of Kiều Công T…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):**
  > Năm 937: Kiều Công Tiễn: Mùa xuân năm 937, Dương Đình Nghệ bị Kiều Công Tiễn, một tướng dưới quyền ông, giết hại. Kiều Công Tiễn là người Phong Châu và lên thay làm tiết độ sứ. Sử cũ chỉ chép ngắn gọn, không kể rõ việc xảy ra như thế nào và vì sao.
  > <sub>c10_937 (ep10_duongdinhnghe931).body.vi</sub>
- **Nhận định cần kiểm:** Vocabulary pair "to betray / phản bội" on card c10_937 implies a judgement of Kiều Công Tiễn; ep11 already calls him a traitor, but a reviewer may prefer a neutral pair.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:58 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:58`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-019] ep08's outro b10 already says Dương Đình Nghệ drove Southern Han out; ep11's intro restar…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** ep08's outro b10 already says Dương Đình Nghệ drove Southern Han out; ep11's intro restarts at 937. Both are consistent with this episode.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:60 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:60`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-021] Death: chronicles give only one line. No source gives the manner or a reliable motive. Th…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Death: chronicles give only one line. No source gives the manner or a reliable motive. Thiên Nam ngữ lục (a verse history) has Kiều Công Tiễn blame him for Khúc Thừa Mỹ's fate; a Chinese compilation (Nam Hán thư, via zh.wikipedia) says Tiễn "hated his conduct". Not used. Game says the chronicles do not say how or why.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:43 (mục: Disputed / uncertain)
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-022] Confirm "Hoan Châu, nay thuộc Nghệ An" (ep12 says only Hoan Châu) and "Kiều Công Tiễn là…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Confirm "Hoan Châu, nay thuộc Nghệ An" (ep12 says only Hoan Châu) and "Kiều Công Tiễn là người Phong Châu".
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:57 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:57`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-023] tools/import_episodes.py ORDER does not list ep10_duongdinhnghe931, so `--apply` would ap…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** tools/import_episodes.py ORDER does not list ep10_duongdinhnghe931, so `--apply` would append it after the last episode instead of between ep08_khuc and ep11_bachdang938. ORDER was not edited.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:59 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:59`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep10-024] No `.art.json` prompt file and no images were made for `ep10_duongdinhnghe931_bg`, `_card…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** No `.art.json` prompt file and no images were made for `ep10_duongdinhnghe931_bg`, `_card`, `_b1`..`_b10`.
- **Nguồn:** docs/research/ep10_duongdinhnghe931.md:61 (mục: Items needing HUMAN CHECK)
- **Lý do gắn cờ:** Nằm trong mục "Items needing HUMAN CHECK" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep10_duongdinhnghe931.md:61`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep10-015 | Who took Đại La in 930/923: Lý Khắc Chính (Toàn thư) vs Lương Khắc Trinh and Lý Thủ Dung… | Who took Đại La in 930/923: Lý Khắc Chính (Toàn thư) vs Lương Khắc Trinh and Lý Thủ Dung (Tư trị thông giám). Cương mục says Dương Đình Nghệ drove Lý Khắc Chính out as well. Omitted; game names only Lý Tiến. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep10-020 | viện binh (vien_binh) | Quân đến giúp sức cho một đạo quân đang bị vây hoặc đang đánh nhau. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep10-025 | Birth date "22 November 874" (Wikipedia): no chronicle source found. Omitted. | Birth date "22 November 874" (Wikipedia): no chronicle source found. Omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep10-026 | Whether Southern Han had given Dương Đình Nghệ a title before 931 (vi.wikipedia: "cho Dươ… | Whether Southern Han had given Dương Đình Nghệ a title before 931 (vi.wikipedia: "cho Dương Đình Nghệ tước mệnh"; Thời kỳ tự chủ: thứ sử Ái Châu), and whether Southern Han later accepted him as tiết độ sứ (zh.wikipedia, citing modern authors Quách Chấn Đạc an… | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep10-027 | Name of Ngô Quyền's wife (Dương Như Ngọc, Dương Thị Vy...) comes from later genealogies;… | Name of Ngô Quyền's wife (Dương Như Ngọc, Dương Thị Vy...) comes from later genealogies; Toàn thư says only "Dương thị". Omitted. Dương Tam Kha as his son: omitted here (ep12 mentions Dương Tam Kha). | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep11 - Bạch Đằng 938 (Thời tự chủ; Cuối 938)

#### [ep11-001] c938_archaeology: Bãi cọc thật ở đâu?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Các bãi cọc đã khai quật ở Yên Giang, Vạn Muối, Má Ngựa chủ yếu thuộc trận Bạch Đằng năm 1288 thời Trần. Bãi cọc của năm 938 chưa được xác nhận chắc chắn. Bãi cọc Cao Quỳ được một số chuyên gia liên hệ với năm 938 nhưng còn tranh luận.
  > <sub>codex[13].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Lao Động; Tiền Phong; Wikipedia
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep11_bachdang938.json codex[13]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep11-002] c938_who_idea: Ai nghĩ ra kế cọc ngầm?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Một truyền thuyết cho rằng tướng Kiều Công Hãn là người đề xuất kế cắm cọc. Đây chỉ là truyền thuyết, không phải sử liệu chắc chắn. Nhiều sách ghi công này cho Ngô Quyền.
  > <sub>codex[12].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Giáo dục.net.vn; Wikipedia
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep11_bachdang938.json codex[12]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep11-003 | thủy triều (thuy_trieu) | Nước sông và biển lên xuống theo từng ngày. Triều lên thì nước dâng cao, triều rút thì nước xuống thấp. Ngô Quyền dùng thủy triều để thắng ở Bạch Đằng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep11-004 | xưng vương (xung_vuong) | Tự xưng là vua (vương). Năm 939, Ngô Quyền xưng vương và đóng đô ở Cổ Loa. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep12 - Dẹp loạn 12 sứ quân (Thời Đinh – Tiền Lê; Khoảng 965–968)

#### [ep12-001] Ngã rẽ lịch sử: dinh_bo_linh_968 (Thống nhất bằng cách nào?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Năm 944 Ngô Quyền mất. Dương Tam Kha cướp ngôi, rồi triều đình nhà Ngô ngày càng yếu. Nhiều thủ lĩnh địa phương chiếm giữ từng vùng và gọi mình là sứ quân. Đinh Bộ Lĩnh quê ở vùng Đại Hoàng, Hoa Lư, nay thuộc Ninh Bình.
  > <sub>situation.vi</sub>
  > Đinh Bộ Lĩnh vừa đánh vừa lôi kéo: Trần Lãm ở Bố Hải Khẩu liên kết với ông; Phạm Bạch Hổ và Ngô Xương Xí sau này theo ông.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Con số "12 sứ quân" là cách gọi chung (thẻ c12_su_quan), bản này không nêu số. Pháo đài Đỗ Cảnh Thạc (nguồn yếu) không dùng. Phương án A và C là giả định của game.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/1/text; /intro/4/text; /codex/3/body; /outro/0/text; /outro/1/text
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=dinh_bo_linh_968`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-002] Checklist ep12: pháo đài Đỗ Cảnh Thạc chỉ en.wiki; Hoa Lư "núi đá vôi" vs "vùng hang…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Cần người kiểm, Nháp AI  |  **Điểm:** 11
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** pháo đài Đỗ Cảnh Thạc chỉ en.wiki; Hoa Lư "núi đá vôi" vs "vùng hang động".
- **Nguồn:** docs/review-checklist.md:14
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:14`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-003] Start of the chaos: 944 (vi) vs 965 (en); "12" may be a label (12 circuits of Tĩnh Hải qu…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Mười hai sứ quân: Sứ quân là các thủ lĩnh địa phương chiếm giữ từng vùng như Đỗ Cảnh Thạc, Kiều Công Hãn, Ngô Xương Xí, Phạm Bạch Hổ, Trần Lãm. Con số 12 là cách gọi chung, có sách cho rằng không đúng cho mọi thời điểm.
  > <sub>c12_su_quan (ep12_dinhbolinh).body.vi</sub>
  > Sau Ngô Quyền: Ngô Quyền mất năm 944, Dương Tam Kha cướp ngôi và giữ ngôi đến khoảng năm 950. Triều Ngô yếu dần, quyền lực cát cứ nổi lên. Một số sách tính loạn từ 944, số khác tính từ khoảng 965.
  > <sub>c12_background (ep12_dinhbolinh).body.vi</sub>
- **Nhận định cần kiểm:** Start of the chaos: 944 (vi) vs 965 (en); "12" may be a label (12 circuits of Tĩnh Hải quân) and a possible 13th warlord (Dương Huy): hedged in c12_su_quan, c12_background.
- **Nguồn:** docs/research/ep12_dinhbolinh.md:23 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep12_dinhbolinh.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-004] Đỗ Cảnh Thạc as the boss: the fortress detail is from en Wikipedia only (vi Wikipedia lis…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Lau và trận công thành: Lau là nhân vật do trò chơi tạo ra. Trận công thành trong game chỉ lấy cảm hứng từ chiến dịch dẹp các sứ quân, không phải trận cụ thể. Tên các tướng và sứ quân là có thật.
  > <sub>c12_fiction (ep12_dinhbolinh).body.vi</sub>
- **Nhận định cần kiểm:** Đỗ Cảnh Thạc as the boss: the fortress detail is from en Wikipedia only (vi Wikipedia lists him as a warlord at Đỗ Động Giang); the specific fight is a game abstraction (c12_fiction). HUMAN CHECK.
- **Nguồn:** docs/research/ep12_dinhbolinh.md:25 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep12_dinhbolinh.md:25`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-005] Vạc dầu / cũi hổ: some chronicles record it (Toàn thư quoted via secondary sources); labe…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Vạc dầu / cũi hổ: some chronicles record it (Toàn thư quoted via secondary sources); labelled legend/doubtful. Not independently verified against the original.
- **Nguồn:** docs/research/ep12_dinhbolinh.md:28 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep12_dinhbolinh.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-006] c12_legend_co_lau: Cờ lau tập trận

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Truyền thuyết kể Đinh Bộ Lĩnh hồi nhỏ chăn trâu, cùng bạn lấy bông lau làm cờ, đóng giả quân lính và rước ông trên kiệu. Đây là chuyện dân gian, không phải sử liệu chắc chắn.
  > <sub>codex[7].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** VnExpress; Wikipedia vi: Đinh Tiên Hoàng (phần truyền thuyết)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep12_dinhbolinh.json codex[7]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-007] c12_legend_vac_dau: Vạc dầu và cũi hổ

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Một số sử cũ chép ông đặt vạc dầu lớn và cũi hổ ở sân triều để răn người phạm tội. Chuyện này khó kiểm chứng và các nhà nghiên cứu xem rất thận trọng, nên ở đây xếp vào truyền thuyết.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Đinh Tiên Hoàng; sử cũ qua nguồn thứ cấp
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep12_dinhbolinh.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-008] Trần Lãm relation: "adopted father" (en Wikipedia) vs "ally" (vi Wikipedia): game says "j…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Trần Lãm relation: "adopted father" (en Wikipedia) vs "ally" (vi Wikipedia): game says "joined forces".
- **Nguồn:** docs/research/ep12_dinhbolinh.md:24 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep12_dinhbolinh.md:24`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep12-013] Hoa Lư "limestone mountains / first base": VnExpress calls it a cave (hang động) area and…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hoa Lư "limestone mountains / first base": VnExpress calls it a cave (hang động) area and first power base; en Wikipedia on Hoa Lư Ancient Capital for limestone landscape.
- **Nguồn:** docs/research/ep12_dinhbolinh.md:26 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep12_dinhbolinh.md:26`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep12-009 | Đinh Bộ Lĩnh's death (979, Đỗ Thích, disputed), Đinh Liễn, Song investiture 972/973/975,… | Đinh Bộ Lĩnh's death (979, Đỗ Thích, disputed), Đinh Liễn, Song investiture 972/973/975, army size (1 million): omitted. The ep13 draft covers 979. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep12-010 | chiến dịch (chien_dich) | Chuỗi trận đánh có kế hoạch, nhằm một mục tiêu lớn. Ví dụ: chiến dịch Điện Biên Phủ, chiến dịch Hồ Chí Minh năm 1975. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep12-011 | niên hiệu (nien_hieu) | Tên đặt cho những năm trị vì của một ông vua. Năm 970, Đinh Tiên Hoàng đặt niên hiệu Thái Bình. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep12-012 | sứ quân (su_quan) | Thủ lĩnh chiếm giữ riêng một vùng đất và không chịu theo ai. Sau năm 944, đất nước chia rẽ giữa nhiều sứ quân, thường gọi là loạn 12 sứ quân; Đinh Bộ Lĩnh dẹp loạn và lên ngôi hoàng đế năm 968. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep12-014 | cờ lau tập trận, golden dragons, mother's dream, pearl story: cờ lau labelled legend; oth… | cờ lau tập trận, golden dragons, mother's dream, pearl story: cờ lau labelled legend; others omitted. | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep12-015 | Date of enthronement exact month / title "Đại Thắng Minh Hoàng đế": omitted. | Date of enthronement exact month / title "Đại Thắng Minh Hoàng đế": omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep13 - Lê Hoàn đánh Tống 981 (Thời Đinh – Tiền Lê; 981)

#### [ep13-001] Whether Lê Hoàn reused Ngô Quyền's stake trap: labelled legend/disputed (c13_stakes_dispu…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Cọc ngầm năm 981?: Một số bài viết cho rằng Lê Hoàn dùng lại cọc ngầm của Ngô Quyền trên sông Bạch Đằng. Các sử cũ không chép rõ, và các nhà nghiên cứu vẫn tranh luận, nên không thể khẳng định là chuyện chắc chắn.
  > <sub>c13_stakes_disputed (ep13_lehoan981).body.vi</sub>
- **Nhận định cần kiểm:** Whether Lê Hoàn reused Ngô Quyền's stake trap: labelled legend/disputed (c13_stakes_disputed); based on a Dân Việt article summary and a search snippet, not read in full. HUMAN CHECK.
- **Nguồn:** docs/research/ep13_lehoan981.md:28 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep13_lehoan981.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-002] Ngã rẽ lịch sử: gia_hang_981 (Giả vờ xin hàng?)

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Đầu năm 981, quân Tống do Hầu Nhân Bảo chỉ huy tiến vào theo hai đường: bộ binh đi đường bộ, hạm đội đi theo đường thủy vào sông Bạch Đằng. Lúc đầu, quân ta gặp bất lợi trên sông Bạch Đằng và phải lui.
  > <sub>situation.vi</sub>
  > Sử Tống chép rằng Lê Hoàn giả vờ xin hàng để quân Tống chủ quan.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: ĐÁNH DẤU uncertain: chi tiết giả hàng chỉ theo sử Tống qua nguồn thứ cấp; địa điểm và ngày trận cuối còn tranh luận. Bị bỏ qua khi chơi; văn bản đang là bản nháp.
- **Nguồn:** trích nguyên văn từ tập: /intro/2/text; /intro/4/text; /outro/0/text; /codex/6/body; /codex/7/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=gia_hang_981`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-003] Checklist ep13: thẻ c13_stakes_disputed (cọc 981) dựa vào đoạn trích; chi tiết giả hà…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** thẻ c13_stakes_disputed (cọc 981) dựa vào đoạn trích; chi tiết giả hàng theo sử Tống qua nguồn thứ cấp.
- **Nguồn:** docs/review-checklist.md:15
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-004] c13_stakes_disputed: Cọc ngầm năm 981?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Một số bài viết cho rằng Lê Hoàn dùng lại cọc ngầm của Ngô Quyền trên sông Bạch Đằng. Các sử cũ không chép rõ, và các nhà nghiên cứu vẫn tranh luận, nên không thể khẳng định là chuyện chắc chắn.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Báo Dân Việt; Người Kể Sử; Wikipedia vi: Chiến tranh Tống–Đại Cồ Việt
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep13_lehoan981.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-005] Land route (via Lạng Sơn vs Quỷ Môn Quan-Tiên Yên-Đông Triều): hedged "books describe dif…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Land route (via Lạng Sơn vs Quỷ Môn Quan-Tiên Yên-Đông Triều): hedged "books describe differently".
- **Nguồn:** docs/research/ep13_lehoan981.md:27 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep13_lehoan981.md:27`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-006] The "second Bạch Đằng" battle is absent from older chronicles and argued mainly by modern…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):**
  > Bạch Đằng năm 981: Ngày 24-1-981 hạm đội Tống vào sông Bạch Đằng. Phần lớn sách cho rằng quân ta lúc đầu thất thế. Theo các nghiên cứu hiện đại, ngày 28-4-981 diễn ra trận quyết chiến cuối cùng. Các sử cũ không chép rõ trận này.
  > <sub>c13_bach_dang (ep13_lehoan981).body.vi</sub>
- **Nhận định cần kiểm:** The "second Bạch Đằng" battle is absent from older chronicles and argued mainly by modern scholarship: stated in c13_bach_dang.
- **Nguồn:** docs/research/ep13_lehoan981.md:25 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep13_lehoan981.md:25`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-015] Where Hầu Nhân Bảo died (Chi Lăng in old sources, Bạch Đằng in modern analyses); who kill…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Where Hầu Nhân Bảo died (Chi Lăng in old sources, Bạch Đằng in modern analyses); who killed him: hedged; killer unnamed.
- **Nguồn:** docs/research/ep13_lehoan981.md:23 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep13_lehoan981.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-016] Cause of Đinh Tiên Hoàng's death: official account hedged.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Cause of Đinh Tiên Hoàng's death: official account hedged.
- **Nguồn:** docs/research/ep13_lehoan981.md:30 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep13_lehoan981.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep13-017] Game boss duel is an abstraction; Tép is fiction.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Game boss duel is an abstraction; Tép is fiction.
- **Nguồn:** docs/research/ep13_lehoan981.md:33 (mục: Disputed / uncertain (omitted or hedged))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or hedged)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep13_lehoan981.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep13-007 | Song and Việt troop numbers (3-4 vạn vs ~10 vạn; "1,000 beheaded / 200 junks", "20-30% ma… | Song and Việt troop numbers (3-4 vạn vs ~10 vạn; "1,000 beheaded / 200 junks", "20-30% malaria losses"): omitted. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-008 | The 986 Song recognition vs 993 / 997 titles: omitted (sources conflict); only the 990 en… | The 986 Song recognition vs 993 / 997 titles: omitted (sources conflict); only the 990 envoy kept. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-009 | Early Lê dynasty end date (1009) omitted (not verified in this pass). | Early Lê dynasty end date (1009) omitted (not verified in this pass). | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-010 | bộ binh (bo_binh) | Lính đi bộ, đánh trận trên đất liền. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-011 | đàm phán (dam_phan) | Hai bên ngồi lại bàn bạc để tìm cách giải quyết, nhất là để chấm dứt chiến tranh. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-012 | phụ chính (phu_chinh) | Người thay một vị vua còn nhỏ tuổi điều hành việc nước. Khi Đinh Toàn còn nhỏ, Lê Hoàn làm phụ chính. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-013 | phục kích (phuc_kich) | Nấp kín để bất ngờ đánh khi địch đi qua. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-014 | thái hậu (thai_hau) | Mẹ của vua, hoặc vợ của vị vua đời trước. Năm 980, Thái hậu Dương Vân Nga cùng các tướng tôn Lê Hoàn lên ngôi. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-018 | Chi Lăng location / possible misreading of place names; Bình Lỗ and Hoa Bộ locations: omi… | Chi Lăng location / possible misreading of place names; Bình Lỗ and Hoa Bộ locations: omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep13-019 | Dương Vân Nga's exact relation to Đinh Toàn is not stated in the game (only 'queen mother… | Dương Vân Nga's exact relation to Đinh Toàn is not stated in the game (only 'queen mother of the Dinh court'). | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep14 - Dời đô về Thăng Long (Thời Lý; 1009–1010)

#### [ep14-001] Ngã rẽ lịch sử: doi_do_1010 (Kinh đô đặt ở đâu?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Cuối năm 1009, triều đình tôn Lý Công Uẩn lên làm vua, nhà Lý bắt đầu. Kinh đô lúc ấy ở Hoa Lư, vùng núi đá thuộc Ninh Bình, nơi nhà Đinh và nhà Tiền Lê đã chọn.
  > <sub>situation.vi</sub>
  > Nhà vua ban Chiếu dời đô. Theo Đại Việt sử ký toàn thư, tháng 7 năm Canh Tuất (1010), ông dời đô từ Hoa Lư ra thành Đại La, nơi nay là Hà Nội.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Ngày soạn chiếu (1009 hay 1010) các nguồn ghi khác nhau; bản này chỉ dùng "tháng 7 năm Canh Tuất (1010)" cho việc dời đô. Phương án A và C là giả định của game. "Nhà Lý tồn tại đến 1225" lấy từ thẻ c14_after.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/2/text; /codex/3/body; /codex/4/body; /codex/5/body; /codex/7/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=doi_do_1010`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-002] Checklist ep14: lộ trình thuyền về Đại La không có nguồn; ngày đăng quang 20/21-11.

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** lộ trình thuyền về Đại La không có nguồn; ngày đăng quang 20/21-11.
- **Nguồn:** docs/review-checklist.md:16
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-003] Exact accession date (20 vs 21 Nov 1009): shown as "20 or 21".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact accession date (20 vs 21 Nov 1009): shown as "20 or 21".
- **Nguồn:** docs/research/ep14_lythaito1010.md:31 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep14_lythaito1010.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-004] c14_birth_legend: Chuyện kỳ lạ về thân thế

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Nhiều truyền thuyết kể về lúc Lý Công Uẩn ra đời: điềm báo, ánh hào quang, dấu hiệu trên tay, lời tiên đoán về nhà Lý. Các sách chia những chuyện này vào mục truyền thuyết, không phải sử liệu chắc chắn.
  > <sub>codex[2].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Lý Thái Tổ; Hoàng thành Thăng Long
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep14_lythaito1010.json codex[2]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-005] c14_dragon: Rồng vàng và tên Thăng Long

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Sử cũ kể khi vua đến Đại La, có rồng vàng bay lên nên đặt tên Thăng Long, nghĩa là rồng bay lên. Các sách hiện đại xem đây là truyền thuyết. Điều chắc chắn là Đại La được đổi tên thành Thăng Long.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Lý Thái Tổ; Hoàng thành Thăng Long; hanoionline.vn
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep14_lythaito1010.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-006] Marvellous birth tales (divine conception, marks on hands, kapok-tree prophecy, white pup…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Marvellous birth tales (divine conception, marks on hands, kapok-tree prophecy, white puppy), Van Hanh's praise of him: labelled LEGEND, no details given.
- **Nguồn:** docs/research/ep14_lythaito1010.md:29 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep14_lythaito1010.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-007] Edict date: some sources 1009, others autumn 1010; a Nhan Dan article places a reading at…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Edict date: some sources 1009, others autumn 1010; a Nhan Dan article places a reading at a coronation ceremony in March 1010. The game only says "1010" for the move and mentions the 1009/autumn-1010 discrepancy.
- **Nguồn:** docs/research/ep14_lythaito1010.md:30 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep14_lythaito1010.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-011] Whether the court travelled by boat on the Red River: sources mention a boat arriving at…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Whether the court travelled by boat on the Red River: sources mention a boat arriving at Dai La but give no route; the game says the boats "arrived at Dai La".
- **Nguồn:** docs/research/ep14_lythaito1010.md:34 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep14_lythaito1010.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep14-012] Game fiction: the raider chief, the landing battles and the boy Ti are invented; labelled…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Game fiction: the raider chief, the landing battles and the boy Ti are invented; labelled as fiction in the codex and in the recap.
- **Nguồn:** docs/research/ep14_lythaito1010.md:35 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep14_lythaito1010.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep14-008 | Name of the monk who raised him (Ly Khanh Van) and the Duong Van Nga detail: omitted (onl… | Name of the monk who raised him (Ly Khanh Van) and the Duong Van Nga detail: omitted (only single-source / partly legendary). | single,legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep14-009 | Dai Co Viet renamed Dai Viet in 1054: omitted (a Hue research article argues it was never… | Dai Co Viet renamed Dai Viet in 1054: omitted (a Hue research article argues it was never formally renamed that year; sources differ). | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep14-010 | chiếu (chieu) | Văn bản của vua ban xuống để báo một quyết định quan trọng. Ví dụ: Chiếu dời đô năm 1010, chiếu Cần Vương năm 1885. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep14-013 | Golden dragon at Dai La: labelled LEGEND (even recorded in the chronicles; sources call i… | Golden dragon at Dai La: labelled LEGEND (even recorded in the chronicles; sources call it legend). A personal theory that the dragon was a waterspout/sunset cloud was omitted (one author's opinion). | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep15 - Lý Thường Kiệt và sông Như Nguyệt (Thời Lý; 1075–1077)

#### [ep15-001] Ngã rẽ lịch sử: tien_phat_1075 (Chờ giặc hay ra tay trước?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Giữa thế kỷ 11, nhà Lý trị vì ở Thăng Long. Thái úy Lý Thường Kiệt lo việc quân. Phía bắc, nhà Tống đang chuẩn bị đánh nước ta; các sách giáo khoa cho biết họ gom lương thảo và quân ở vùng biên.
  > <sub>situation.vi</sub>
  > Lý Thường Kiệt chủ trương tiên phát chế nhân. Cuối năm 1075, quân ta tiến đánh các châu Khâm, Liêm và Ung Châu của nhà Tống. Ung Châu bị vây hơn bốn mươi ngày rồi thất thủ vào đầu năm 1076. Sau đó quân ta rút về nước chuẩn bị phòng thủ.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Số ngày vây Ung Châu ("hơn bốn mươi ngày", thường nói 42) và lũy đất tre là điểm nguồn yếu theo review-checklist. Phương án A và C là giả định của game; C cố ý nói rõ tư liệu không nhắc đến.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /codex/1/body; /intro/1/text; /intro/2/text; /codex/2/body; /intro/4/text
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=tien_phat_1075`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-002] Checklist ep15: 42 ngày vây, lũy đất tre; tác giả Nam quốc sơn hà (đã ghi tranh luận)…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** 42 ngày vây, lũy đất tre; tác giả Nam quốc sơn hà (đã ghi tranh luận); kết quả "không vượt được, giảng hòa".
- **Nguồn:** docs/review-checklist.md:17
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-003] Authorship of Nam quoc son ha: LABELLED disputed (legend card). Old chronicles say a spir…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Authorship of Nam quoc son ha: LABELLED disputed (legend card). Old chronicles say a spirit chanted it from the temple of the brothers Truong Hong and Truong Hat; Ha Van Tan: no historian can prove Ly Thuong Kiet wrote it; Taylor (Wikipedia) doubts it; a version is tied to 981 (Linh Nam chich quai); the Canh Dieu Ngu van 9 book lists it as anonymous. The game does not say he wrote it.
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:29 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-004] Ngã rẽ lịch sử: giang_hoa_1077 (Giảng hòa hay đánh tiếp?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Quân Tống nhiều lần tìm cách vượt sông Như Nguyệt nhưng đều bị chặn lại. Thuyền chiến của họ bị cản trên đường ra biển, bệnh tật cũng làm quân Tống hao hụt nhiều. Rồi quân ta bất ngờ vượt sông đánh vào doanh trại địch.
  > <sub>situation.vi</sub>
  > Lý Thường Kiệt đề nghị giảng hòa.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Sử không nêu lý do giảng hòa; bản này chủ ý nói rõ điều đó. Cần xác nhận cách diễn đạt "chưa phân thắng bại rõ rệt" (một số sách). Phương án A và C là giả định của game.
- **Nguồn:** trích nguyên văn từ tập: /outro/0/text; /outro/1/text; /codex/6/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=giang_hoa_1077`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-005] c15_poem_author: Ai là tác giả bài thơ?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Dân gian gắn bài thơ với Lý Thường Kiệt, nhưng sử cũ chỉ chép là thần ngâm. Nhà sử học Hà Văn Tấn nói chưa ai chứng minh được ông là tác giả. Một sách cũ lại gắn thơ với năm 981. Sách Ngữ văn 9 bộ Cánh diều ghi tác giả khuyết danh.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Dân trí 07/01/2026; Văn hóa Nghệ An; Wikipedia: Nam quốc sơn hà
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep15_lythuongkiet1077.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-006] Date of Kham Chau's fall (20 Nov vs 30 Dec 1075) and whether Ung Chau fell in 1075 or 107…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date of Kham Chau's fall (20 Nov vs 30 Dec 1075) and whether Ung Chau fell in 1075 or 1076: game says "late 1075" and "early 1076" (Wikipedia ~ March 1076).
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:32 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-008] Địa danh: Sông Như Nguyệt

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Phòng tuyến của Lý Thường Kiệt
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (21.23, 105.99); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c15_line; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=nhu_nguyet`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-009] Whether Ly forces withdrew after Ung Chau or advanced north to Tan Chau first: sources va…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Whether Ly forces withdrew after Ung Chau or advanced north to Tan Chau first: sources vary; game says they "withdrew home".
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:33 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-010] Whether the battle was a Ly victory or a draw: Vietnamese textbooks call it a victory for…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Whether the battle was a Ly victory or a draw: Vietnamese textbooks call it a victory for the Ly; en.wikipedia calls it inconclusive. The game says the Song could not cross and withdrew after peace talks.
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:37 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:37`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-011] Date of the poem episode: Toan thu dates it to 1076, Wikipedia places the battle in early…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date of the poem episode: Toan thu dates it to 1076, Wikipedia places the battle in early 1077; the game says "one night" and does not give a year.
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:30 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-015] Wikipedia describes bamboo piles treated with incendiaries and stakes in the riverbed; on…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Wikipedia describes bamboo piles treated with incendiaries and stakes in the riverbed; only the earthen rampart and bamboo fence (textbook-supported) are used.
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:35 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep15-016] Game fiction: Mo the messenger, dialogue, boats; Guo Kui as a boss (in history stage ende…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Game fiction: Mo the messenger, dialogue, boats; Guo Kui as a boss (in history stage ended in peace talks). Labelled in codex and recap.
- **Nguồn:** docs/research/ep15_lythuongkiet1077.md:38 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep15_lythuongkiet1077.md:38`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep15-007 | Wikipedia's summary that peace left Song keeping five disputed regions and that border tr… | Wikipedia's summary that peace left Song keeping five disputed regions and that border treaties came in 1082-1084: omitted (single source, details unclear). | single,disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep15-012 | phòng tuyến (phong_tuyen) | Hàng công sự và lực lượng bảo vệ dọc một tuyến để chặn địch. Lý Thường Kiệt dựng phòng tuyến trên sông Như Nguyệt năm 1077. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep15-013 | thái úy (thai_uy) | Chức quan võ rất cao thời xưa, lo việc quân. Lý Thường Kiệt giữ chức thái úy nhà Lý. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep15-014 | thủy quân (thuy_quan) | Quân đánh trận trên sông và biển bằng thuyền. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep15-017 | Troop numbers (100,000 Ly troops in some sources, 40,000 naval in another, 80,000+ in en.… | Troop numbers (100,000 Ly troops in some sources, 40,000 naval in another, 80,000+ in en.wikipedia; Song 100,000 plus 200,000 labourers; Song losses 50-60 percent): ALL OMITTED. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep15-018 | Fate of the Ung Chau commander (Su Jian) and Wikipedia's "50,000 killed at Nanning" figur… | Fate of the Ung Chau commander (Su Jian) and Wikipedia's "50,000 killed at Nanning" figure: omitted (unsourced, graphic). | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep16 - Diên Hồng và hào khí Đông A (Thời Trần; 1258–1285)

#### [ep16-001] Ngã rẽ lịch sử: dien_hong_1284 (Hòa hay đánh?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 9
- **Người chơi thấy (vi):**
  > Đầu năm 1258, quân Mông Cổ từ Vân Nam tiến vào Đại Việt và chiếm Thăng Long. Quân nhà Trần phản công ở bến Đông Bộ Đầu bên sông Hồng. Quân Mông Cổ thua và rút lui. Cuối năm 1284, nhà Nguyên chuẩn bị đánh nước ta lần nữa.
  > <sub>situation.vi</sub>
  > Theo Toàn thư, các bô lão đều nói: đánh.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Cần đối chiếu Toàn thư bản in về việc "các bô lão đều nói: đánh". Một số sách ghi sự kiện vào đầu 1285 (đã ghi cả hai mốc ở tiêu đề năm). Phương án A là giả định của game.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/2/text; /codex/2/body; /intro/3/text; /codex/5/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=dien_hong_1284`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-002] Checklist ep16: Trần Nhật Duật ở Hàm Tử (một nguồn); câu đáp của Trần Thủ Độ; nơi chế…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Trần Nhật Duật ở Hàm Tử (một nguồn); câu đáp của Trần Thủ Độ; nơi chết của Toa Đô (Tây Kết/Chương Dương).
- **Nguồn:** docs/review-checklist.md:18
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-003] Year of Dien Hong: 1284 (vi.wikipedia, textbook line) vs early 1285 (several summaries):…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Year of Dien Hong: 1284 (vi.wikipedia, textbook line) vs early 1285 (several summaries): game says "late 1284" and the codex notes "some books say early 1285". Details such as a feast at the hall: omitted. The "Binh Than" conference of 1282 omitted.
- **Nguồn:** docs/research/ep16_diephong_mongnguyen.md:32 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep16_diephong_mongnguyen.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-004] Exact dates of 1258 (29 Jan vs other dates quoted by sources), Tay Ket / Ham Tu / Chuong…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact dates of 1258 (29 Jan vs other dates quoted by sources), Tay Ket / Ham Tu / Chuong Duong (some sources 20 May, 24 June, 10 June 1285, en.wikipedia 14 or 24 June): game says "May and June 1285".
- **Nguồn:** docs/research/ep16_diephong_mongnguyen.md:33 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep16_diephong_mongnguyen.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-010] Where Sogetu died: Toan thu (via vi sources) says Tay Ket, en.wikipedia says Chuong Duong…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Where Sogetu died: Toan thu (via vi sources) says Tay Ket, en.wikipedia says Chuong Duong: both stated.
- **Nguồn:** docs/research/ep16_diephong_mongnguyen.md:34 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep16_diephong_mongnguyen.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-011] Who commanded on which day at Chuong Duong and Ham Tu (Tran Quang Khai, Tran Hung Dao, Tr…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Who commanded on which day at Chuong Duong and Ham Tu (Tran Quang Khai, Tran Hung Dao, Tran Nhat Duat, two kings): sources conflict; the game only says these men "were among the commanders" and credits Nhat Duat at Ham Tu "per books" (SOURCE WEAK: single search summary, human should check).
- **Nguồn:** docs/research/ep16_diephong_mongnguyen.md:35 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep16_diephong_mongnguyen.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-015] Whether Dai Viet 'won' in Western historiography: Wikipedia notes some historians see the…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Whether Dai Viet 'won' in Western historiography: Wikipedia notes some historians see the campaigns as a Mongol success because tribute was secured; the game uses the neutral wording "did not conquer Dai Viet, nominal tribute".
- **Nguồn:** docs/research/ep16_diephong_mongnguyen.md:42 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep16_diephong_mongnguyen.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep16-016] Game fiction: Lua the messenger, dialogue, defence-wave format (not a reenactment of spec…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Game fiction: Lua the messenger, dialogue, defence-wave format (not a reenactment of specific battles).
- **Nguồn:** docs/research/ep16_diephong_mongnguyen.md:43 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep16_diephong_mongnguyen.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep16-005 | Tran Hung Dao's saying "cut off my head first before surrendering" (1285): wording varies… | Tran Hung Dao's saying "cut off my head first before surrendering" (1285): wording varies by version and who he said it to: OMITTED. Tran Quoc Toan and the orange: OMITTED (not verified). | single,disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-006 | hịch (hich) | Bài văn của tướng hay vua viết để kêu gọi mọi người cùng đánh giặc. Trần Quốc Tuấn soạn Hịch tướng sĩ để khích lệ các tướng giữ nước. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-007 | thái sư (thai_su) | Chức quan rất cao thời xưa. Trần Thủ Độ là thái sư, người nắm triều chính nhà Trần thời đó. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-008 | thượng hoàng (thuong_hoang) | Vua đã nhường ngôi cho con nhưng vẫn giúp lo việc nước. Thượng hoàng Trần Thánh Tông mời các bô lão họp ở Diên Hồng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-009 | vườn không nhà trống (vuon_khong_nha_trong) | Cách chống giặc: đưa hết người và lương thực đi nơi khác, không để lại gì cho địch dùng. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-012 | Location of Tay Ket and Ham Tu (Hung Yen vs Ha Noi): omitted. | Location of Tay Ket and Ham Tu (Hung Yen vs Ha Noi): omitted. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-013 | Tran Quang Khai's poem about Chuong Duong and Ham Tu, Tran Thu Do's death date: omitted (… | Tran Quang Khai's poem about Chuong Duong and Ham Tu, Tran Thu Do's death date: omitted (not verified this session). | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-014 | Phan Ngu Lao marriage to Hung Dao's adopted daughter (only en.wikipedia): omitted. | Phan Ngu Lao marriage to Hung Dao's adopted daughter (only en.wikipedia): omitted. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-017 | Troop numbers (500,000 Yuan etc.): omitted. | Troop numbers (500,000 Yuan etc.): omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep16-018 | Tattoos "Sat That" (Tran Trong Kim, Viet Nam su luoc): not found in a primary source in t… | Tattoos "Sat That" (Tran Trong Kim, Viet Nam su luoc): not found in a primary source in this research: OMITTED. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep17 - Bạch Đằng 1288 (Thời Trần; Tháng 4 năm 1288)

#### [ep17-001] Ngã rẽ lịch sử: bach_dang_1288 (Chặn hạm đội trên sông)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Cuối năm 1287, quân Nguyên kéo vào Đại Việt lần thứ ba. Họ chiếm Thăng Long khi thành đã trống, nhưng nhanh chóng thiếu lương thực. Đầu năm 1288, tướng Trần Khánh Dư đánh tan đoàn thuyền chở lương của Trương Văn Hổ ở Vân Đồn. Quân Nguyên mất nguồn tiếp tế và quyết định rút về phía bắc; hạm đội của họ sẽ rút theo đường sông Bạch Đằng.
  > <sub>situation.vi</sub>
  > Theo Toàn thư, quân ta đóng cọc dưới sông, phủ cỏ che đi. Hôm ấy, nhân lúc triều lên, quân ta ra khiêu chiến rồi giả thua. Giặc đuổi theo. Khi nước triều xuống, thuyền giặc vướng cọc.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Giờ chính xác trong ngày các sách khác nhau (thẻ Codex đã nói). Số liệu C14 cọc Cao Quỳ cố ý không dùng. Phương án A và C là giả định của game.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/1/text; /intro/2/text; /codex/3/body; /outro/0/text; /outro/1/text; /outro/3/text
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=bach_dang_1288`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-002] Cao Quy / Dam Thuong stake field (Thuy Nguyen, Hai Phong, found about 2019): vi.wikipedia…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Cao Quy / Dam Thuong stake field (Thuy Nguyen, Hai Phong, found about 2019): vi.wikipedia says unpublished radiocarbon data may place some stakes in the Dong Son period (2,100-2,400 years). UNPUBLISHED, single source; the game only says its age is still being studied. HUMAN CHECK recommended.
- **Nguồn:** docs/research/ep17_bachdang1288.md:36 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep17_bachdang1288.md:36`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-003] Checklist ep17: số liệu C14 cọc Cao Quỳ (một nguồn, dùng lời trung lập).

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** số liệu C14 cọc Cao Quỳ (một nguồn, dùng lời trung lập).
- **Nguồn:** docs/review-checklist.md:19
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:19`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-005] Địa danh: Vân Đồn

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Trần Khánh Dư chặn đoàn thuyền lương
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (21.05, 107.45); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c17_van_don; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=van_don`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-006] Ghenh Coc natural ambush point: popular in Vietnamese sources but vi.wikipedia notes no p…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ghenh Coc natural ambush point: popular in Vietnamese sources but vi.wikipedia notes no pre-20th century document mentions it and the river may have shifted; the game only mentions that it is debated.
- **Nguồn:** docs/research/ep17_bachdang1288.md:35 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-007] Hai vua Tran (two kings) directly leading wings: sources differ; game only says Omar was…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hai vua Tran (two kings) directly leading wings: sources differ; game only says Omar was presented to the retired king per the Toan thu.
- **Nguồn:** docs/research/ep17_bachdang1288.md:41 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:41`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-008] Iron tips on the 1288 stakes: some sources (en.wikipedia, Baldanza via secondary) say iro…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Iron tips on the 1288 stakes: some sources (en.wikipedia, Baldanza via secondary) say iron-tipped; the museum page mentions iron "caps" without detail and many excavated tips are decayed; the Toan thu quotes mention covering with grass. The game says "some sources say".
- **Nguồn:** docs/research/ep17_bachdang1288.md:33 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-010] Toan thu's own account of the battle has confusions, per a research article and the 1971…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Toan thu's own account of the battle has confusions, per a research article and the 1971 translation notes (danviet.vn): only the stake/tide outline, repeated in many sources, is used.
- **Nguồn:** docs/research/ep17_bachdang1288.md:39 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:39`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-012] Date of the Yuan entry into Thang Long (3 Feb 1288) and Van Don (late Jan 1288): game say…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date of the Yuan entry into Thang Long (3 Feb 1288) and Van Don (late Jan 1288): game says "early 1288".
- **Nguồn:** docs/research/ep17_bachdang1288.md:42 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-014] Who planted the stakes: Toan thu says Hung Dao Vuong ordered it; another source says Nguy…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Who planted the stakes: Toan thu says Hung Dao Vuong ordered it; another source says Nguyen Khoai was sent. Both stated.
- **Nguồn:** docs/research/ep17_bachdang1288.md:34 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17-015] Game fiction: Say the boy rower, dialogue, boat designs, the boss fight format. Labelled…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Game fiction: Say the boy rower, dialogue, boat designs, the boss fight format. Labelled in codex and recap. Link to ep11: evidence is clearly separated by battle.
- **Nguồn:** docs/research/ep17_bachdang1288.md:43 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep17_bachdang1288.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep17-004 | Fate of Omar (en.wikipedia: ship carrying him sunk in 1289 by Hung Dao): omitted (single… | Fate of Omar (en.wikipedia: ship carrying him sunk in 1289 by Hung Dao): omitted (single source, uncertain). Death of Fan Yi (Phan Tiep) differs between accounts: omitted. | single,disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17-009 | Counts: Yuan forces (94,000 / 200,000+), casualties (40,000 / 80,000), ships (400 capture… | Counts: Yuan forces (94,000 / 200,000+), casualties (40,000 / 80,000), ships (400 captured / 500 sunk or captured), grain at Van Don (14,300 shi / 170,000 shi): ALL OMITTED except "over 400 ships captured, figures differ". | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17-011 | The popular "old ferry woman told Tran Hung Dao the tide table" tale (vi.wikipedia, Khu d… | The popular "old ferry woman told Tran Hung Dao the tide table" tale (vi.wikipedia, Khu di tich) is a legend with one source: OMITTED. | single,legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17-013 | nghi binh (nghi_binh) | Đội quân hay việc làm giả để đánh lạc hướng địch. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep17b - Nhà Hồ và thành Tây Đô (Thời Hồ; 1400–1407)

#### [ep17b-001] Citadel: "built in about three months" comes from the chronicle via vi.wikipedia and news…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 11
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Citadel: "built in about three months" comes from the chronicle via vi.wikipedia and news sites (other parts finished by 1402): game says "old histories record". Block weights (10-20 t, one estimate 26.7 t) are estimates: game says "many weigh over 10 tonnes". Measurements differ slightly between surveys: game says "about 880 m". The Binh Khuong / Tran Cong Sy tale is a LEGEND with one source and a grim story: OMITTED.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:51 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:51`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-002] Checklist ep17b: câu nói của Hồ Nguyên Trừng chỉ kiểm qua trích dẫn thứ cấp — **đối ch…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** câu nói của Hồ Nguyên Trừng chỉ kiểm qua trích dẫn thứ cấp — **đối chiếu Toàn thư bản in**; số quân (215.000 theo sử gia hiện đại / 800.000 theo Toàn thư, ghi là có thể phóng đại); ngày trận Đa Bang 19 hay 20-1-1407; "thợ giỏi bị bắt sang Trung Quốc" chỉ từ Wikipedia; trang UNESCO thành nhà Hồ không đọc được (403).
- **Nguồn:** docs/review-checklist.md:32
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-004] Nhân vật: Hồ Quý Ly

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Năm 1400, ông phế vua nhỏ Trần Thiếu Đế, cháu ngoại của mình, rồi lên ngôi và đổi tên nước thành Đại Ngu.
  > <sub>line.vi</sub>
  > Lên ngôi năm 1400, đổi tên nước là Đại Ngu
  > <sub>event.vi</sub>
- **Nhận định cần kiểm:** Đánh dấu uncertain:true (năm sinh/mất hoặc vai trò không chắc). Năm: sinh khoảng 1336
- **Nguồn:** thẻ: c17b_ho_quy_ly (xem nguồn trong thẻ)
- **Lý do gắn cờ:** people.json đánh dấu uncertain:true. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/people.json id=ho_quy_ly`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-005] BATTLE DATES. Da Bang: Ming Shilu 19 Jan 1407 (11th of 12th month); Vietnamese sources 12…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** BATTLE DATES. Da Bang: Ming Shilu 19 Jan 1407 (11th of 12th month); Vietnamese sources 12th of 12th month = 20 Jan; en.wikipedia says a two-day battle. Game says "about 19-20 January 1407". Fall of Dong Do: 20 Jan (en) vs 22 Jan (nguoikesu): game says "soon after". Moc Pham: 21 Feb (en.wikipedia) vs 20th of 2nd lunar month (late March; vi.wikipedia). Ham Tu: 4 May (en.wikipedia), 7 May (a Czech study), 13th of 3rd lunar month (vi.wikipedia). Game says "spring 1407" and states that books differ.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:48 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:48`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-006] Fate of Ho Quy Ly in China: executed, exiled as a soldier in Guangxi, or pardoned (Ming S…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fate of Ho Quy Ly in China: executed, exiled as a soldier in Guangxi, or pardoned (Ming Shilu); death date 1407 uncertain. Game says only "taken to China".
- **Nguồn:** docs/research/ep17b_nhaho1400.md:50 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:50`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-007] Ming book confiscation: order attested in the Ming Shilu but its scale is debated; OMITTE…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ming book confiscation: order attested in the Ming Shilu but its scale is debated; OMITTED from this episode. The "7,700 artisans" figure has no inline citation on Wikipedia: game says "many skilled craftsmen" without a number.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:53 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:53`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-008] 27/6/2011: Thành nhà Hồ thành Di sản Thế giới

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 27/6/2011, UNESCO ghi tên Thành nhà Hồ (Thanh Hóa) vào Danh sách Di sản Thế giới.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 27/6/2011. Ngày 27/6/2011, UNESCO ghi tên Thành nhà Hồ (Thanh Hóa) vào Danh sách Di sản Thế giới.
- **Nguồn:** docs/research/ep17b_nhaho1400.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=hocitadel_2011`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-009] JUDGEMENT OF HO QUY LY (sensitive). Le-era chronicler Ngo Si Lien condemned him as a usur…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** JUDGEMENT OF HO QUY LY (sensitive). Le-era chronicler Ngo Si Lien condemned him as a usurper (nguoikesu quotes harsh wording; I could not confirm the exact phrase in a second source, so the game does not quote it). Tran Trong Kim: able, but the usurpation gave the Ming a pretext. Modern Vietnamese historians and textbooks: bold, partly progressive reformer, but hasty, incomplete, and lost popular support. The game gives both views in one card and asks the player to think; it takes no side.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:42 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-010] Place of capture: Ky La estuary / Cao Vong mountain, Ky Anh (vi.wikipedia, nguoikesu, qdn…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Place of capture: Ky La estuary / Cao Vong mountain, Ky Anh (vi.wikipedia, nguoikesu, qdnd) vs Thien Cam cave (en.wikipedia Ho Quy Ly) vs "at Ham Tu" (en.wikipedia Ho dynasty, clearly wrong). All the first two are in Ha Tinh: game says "in today's Ha Tinh".
- **Nguồn:** docs/research/ep17b_nhaho1400.md:49 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:49`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-011] Claims that Ho Nguyen Trung's "than co" guns were better than Ming guns, or that the Ming…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Claims that Ho Nguyen Trung's "than co" guns were better than Ming guns, or that the Ming learned gunpowder weapons from Dai Viet, are debated (Sun Laichen vs others): game only says he was skilled at making guns and later made them for the Ming.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:52 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:52`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-012] Killing of the former king Tran Thuan Tong (1399) and the purge of opponents: reported by…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Killing of the former king Tran Thuan Tong (1399) and the purge of opponents: reported by en/vi Wikipedia. The game says only that old histories blame him for taking the throne and removing opponents; no details (age group).
- **Nguồn:** docs/research/ep17b_nhaho1400.md:43 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-013] Accession date: 28th of the 2nd lunar month of 1400; Gregorian given as 22 or 23 March 14…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Accession date: 28th of the 2nd lunar month of 1400; Gregorian given as 22 or 23 March 1400. Game says "1400". Abdication: December 1400 / January 1401 / "1401". Game says "less than a year later".
- **Nguồn:** docs/research/ep17b_nhaho1400.md:45 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:45`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-014] ARMY SIZES. Toan thu: 800,000 (80 van; vi.wikipedia notes the Ming themselves announced t…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** ARMY SIZES. Toan thu: 800,000 (80 van; vi.wikipedia notes the Ming themselves announced this figure). Modern historians (Taylor, Whitmore, Andrade): about 215,000. Game gives both and says the old figure is probably exaggerated. Ho army size (70,000 at Ham Tu, "announced as 210,000"): OMITTED. Casualty figures ("seven million", "piled as high as the wall"): OMITTED.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:47 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:47`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-015] Administrative note: districts were abolished in Vietnam in 2025; "Vinh Loc" is used as a…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Administrative note: districts were abolished in Vietnam in 2025; "Vinh Loc" is used as a place name only.
- **Nguồn:** docs/research/ep17b_nhaho1400.md:55 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:55`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep17b-021] Was Tran Thiem Binh really a Tran prince? Vietnamese tradition calls him an impostor; Min…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Was Tran Thiem Binh really a Tran prince? Vietnamese tradition calls him an impostor; Ming sources treated him as a prince. Game says "a man who claimed to be".
- **Nguồn:** docs/research/ep17b_nhaho1400.md:46 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep17b_nhaho1400.md:46`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep17b-003 | HO NGUYEN TRUNG'S SAYING. Attributed to the Toan thu, entry for the 9th lunar month of 14… | HO NGUYEN TRUNG'S SAYING. Attributed to the Toan thu, entry for the 9th lunar month of 1405 (1993 translation pp. 303-305, as cited by vi.wikipedia and vi.wikiquote): "Than khong so danh, chi so long dan khong theo thoi". Other secondary sources give slightly… | single,disputed,number,human,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17b-016 | bảo hộ (bao_ho) | Một nước mạnh nói là che chở nhưng thật ra nắm quyền quyết định thay cho nước yếu. Pháp đặt Bắc Kỳ và Trung Kỳ dưới sự bảo hộ. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17b-017 | chữ Nôm (chu_nom) | Chữ dùng để viết tiếng Việt thời xưa, dựa trên chữ Hán. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17b-018 | Đại Ngu (dai_ngu) | Tên nước do Hồ Quý Ly đặt năm 1400 khi ông lên ngôi thay nhà Trần. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17b-019 | tể tướng (te_tuong) | Quan lớn nhất giúp vua điều hành việc nước, hơi giống thủ tướng ngày nay. Vua Lê Thánh Tông bỏ các chức tể tướng cũ. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17b-020 | thi cử (thi_cu) | Các kỳ thi để chọn người ra làm quan. Thi cử có ba kỳ chính: thi Hương, thi Hội và thi Đình. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep17b-022 | 1405 cession of border land to the Ming, the wars with Champa, the population register, t… | 1405 cession of border land to the Ming, the wars with Champa, the population register, the price-stabilising granaries: true but omitted for length. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep18 - Khởi nghĩa Lam Sơn (Thời Lê sơ; 1418–1427)

#### [ep18-001] Ngã rẽ lịch sử: lam_son_1418 (Nghĩa quân nhỏ trước đội quân mạnh)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Năm 1407, nhà Minh đánh bại nhà Hồ và đặt quyền cai trị trực tiếp lên Đại Việt. Nhiều cuộc nổi dậy nổ ra nhưng đều bị dẹp. Ngày 7 tháng 2 năm 1418, Lê Lợi xưng Bình Định vương và dựng cờ khởi nghĩa.
  > <sub>situation.vi</sub>
  > Những năm đầu rất gian nan: quân Minh mạnh, nghĩa quân phải đánh du kích và nhiều lần rút lên núi.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Số quân ở Tốt Động (chưa kiểm chứng) cố ý không dùng. Phương án A và C là giả định của game; câu "nghĩa quân cần một cách khác" ở A là suy luận, không phải lời sử.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/2/text; /intro/1/text; /intro/3/text; /intro/4/text
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=lam_son_1418`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-002] Ngã rẽ lịch sử: chi_lang_1427 (Đón viện binh ở đâu?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 9
- **Người chơi thấy (vi):**
  > Tướng Vương Thông phải rút về thành Đông Quan, nay là Hà Nội, và bị nghĩa quân vây ở đó. Cuối năm 1427, viện binh nhà Minh do Liễu Thăng chỉ huy kéo qua đường Lạng Sơn để giải vây.
  > <sub>situation.vi</sub>
  > Cuối năm 1427, viện binh nhà Minh bị phục kích ở ải Chi Lăng, Lạng Sơn. Quân ta giả thua nhử kỵ binh vào đầm lầy. Liễu Thăng bị giết.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Ngày trận Chi Lăng các sách ghi từ tháng 9 đến tháng 10/1427 (bản này không nêu ngày). Tránh chi tiết sương mù vì thẻ Codex nói nguồn không xác nhận. Phương án A và C là giả định của game; "đạo quân có kỵ binh" ở A lấy từ thẻ c18_chi_lang.
- **Nguồn:** trích nguyên văn từ tập: /intro/4/text; /intro/5/text; /codex/4/body; /outro/0/text; /outro/1/text
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=chi_lang_1427`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-003] Checklist ep18: ngày Chi Lăng; năm Nguyễn Trãi theo Lê Lợi; số quân Minh chết ở Tốt Đ…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** ngày Chi Lăng; năm Nguyễn Trãi theo Lê Lợi; số quân Minh chết ở Tốt Động (chưa kiểm chứng).
- **Nguồn:** docs/review-checklist.md:20
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:20`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-004] c18_sword_legend: Gươm thần và Hồ Gươm

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Một nguồn, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Truyền thuyết kể Lê Lợi nhận được gươm thần, sau chiến thắng trả gươm cho Rùa Vàng ở hồ Hoàn Kiếm. Đây là truyền thuyết, không phải sử liệu có kiểm chứng. Truyện nói lên ước mong hòa bình của dân ta.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Lê Lợi (marks it as legend)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep18_lamson1418.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-005] Địa danh: Tốt Động – Chúc Động

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Trận phục kích quân Minh năm 1426
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (20.89, 105.68); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c18_tot_dong; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/places.json id=tot_dong`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-006] Ngã rẽ lịch sử: dong_quan_1427 (Cho đội quân bại trận một lối về?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Quân Minh bị vây ở Đông Quan, viện binh đã bị đánh tan. Hết hy vọng được cứu, tướng Vương Thông xin hòa.
  > <sub>situation.vi</sub>
  > Vương Thông cùng Lê Lợi làm lễ thề ở Đông Quan. Quân Minh được rút về nước an toàn.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Cẩn thận: bản này KHÔNG khẳng định câu "Việc nhân nghĩa cốt ở yên dân" là lý do Lê Lợi cho quân Minh rút; chỉ đặt cạnh nhau và nói rõ sử không ghi lời bàn bạc. Phương án A là giả định của game.
- **Nguồn:** trích nguyên văn từ tập: /outro/1/text; /codex/5/body; /codex/6/body; /codex/7/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=dong_quan_1427`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-007] Tốt Động casualty figure (c. 50,000 killed, 10,000 captured) is from Vietnamese chronicle…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Tốt Động casualty figure (c. 50,000 killed, 10,000 captured) is from Vietnamese chronicles via secondary sites; en/vi Wikipedia gives no confirmed figure. Game labels it unverified.
- **Nguồn:** docs/research/ep18_lamson1418.md:22 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep18_lamson1418.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-008] Year Nguyễn Trãi joined: 1417 (en Nguyễn Trãi) vs late 1420 (en Lam Sơn uprising). Game s…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Year Nguyễn Trãi joined: 1417 (en Nguyễn Trãi) vs late 1420 (en Lam Sơn uprising). Game says roughly 1417-1420.
- **Nguồn:** docs/research/ep18_lamson1418.md:24 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep18_lamson1418.md:24`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-009] Chi Lăng date: en Wikipedia says 18 Sep 1427; VOER says 20th day of 9th lunar month ("lat…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Chi Lăng date: en Wikipedia says 18 Sep 1427; VOER says 20th day of 9th lunar month ("late 1427"); Xương Giang citadel fell Oct 1427. Game says "late 1427" and "September to October".
- **Nguồn:** docs/research/ep18_lamson1418.md:21 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep18_lamson1418.md:21`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-012] Sword / Golden Turtle story: LEGEND (en Wikipedia says not documented history).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Sword / Golden Turtle story: LEGEND (en Wikipedia says not documented history).
- **Nguồn:** docs/research/ep18_lamson1418.md:27 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep18_lamson1418.md:27`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-013] Exact Bình Ngô đại cáo date (Dec 1427/early 1428): only "1428/early 1428" stated.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact Bình Ngô đại cáo date (Dec 1427/early 1428): only "1428/early 1428" stated.
- **Nguồn:** docs/research/ep18_lamson1418.md:31 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep18_lamson1418.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-018] Fog at Chi Lăng: no source found; fog is a gameplay modifier only (stated in fiction card…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fog at Chi Lăng: no source found; fog is a gameplay modifier only (stated in fiction card).
- **Nguồn:** docs/research/ep18_lamson1418.md:28 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep18_lamson1418.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep18-020] Ming general name transliteration (Liễu Thăng = Liu Sheng) is standard but the en page I…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ming general name transliteration (Liễu Thăng = Liu Sheng) is standard but the en page I read used only "Liu Sheng".
- **Nguồn:** docs/research/ep18_lamson1418.md:30 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep18_lamson1418.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep18-010 | Size of Ming relief army (110,000 vs 115,200 etc.): omitted. | Size of Ming relief army (110,000 vs 115,200 etc.): omitted. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep18-011 | Lê Lai's substitution at Chí Linh (1418 or 1419): omitted because dates differ. | Lê Lai's substitution at Chí Linh (1418 or 1419): omitted because dates differ. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep18-014 | đại cáo (dai_cao) | Bài văn long trọng báo cho cả nước biết một việc lớn. Nguyễn Trãi soạn Bình Ngô đại cáo để công bố chiến thắng, khoảng đầu năm 1428. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep18-015 | hiệp ước (hiep_uoc) | Văn bản các bên cùng ký để thỏa thuận một việc. Hiệp ước Hác-măng (1883) và Pa-tơ-nốt (1884) đặt Bắc Kỳ và Trung Kỳ dưới sự bảo hộ của Pháp. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep18-016 | kỵ binh (ky_binh) | Lính cưỡi ngựa khi đánh trận. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep18-017 | Lê Lợi's loyalty to Later Trần (Toàn thư vs Việt sử tiêu án): omitted. | Lê Lợi's loyalty to Later Trần (Toàn thư vs Việt sử tiêu án): omitted. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep18-019 | Whether Lê Lợi "refused to serve the Ming" could not be confirmed in fetched sources; omi… | Whether Lê Lợi "refused to serve the Ming" could not be confirmed in fetched sources; omitted. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep19 - Lê Thánh Tông và thời Hồng Đức (Thời Lê sơ; 1460–1497)

#### [ep19-001] c19_legend: Giấc mộng của mẹ vua

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Một nguồn, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Có truyền thuyết kể rằng khi mang thai, mẹ của Lê Thánh Tông mơ thấy Ngọc Hoàng ban cho một đứa trẻ trên trời. Đây chỉ là truyền thuyết, không phải sử liệu có kiểm chứng.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Lê Thánh Tông (marks it as legend)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep19_lethanhtong.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19-002] Checklist ep19: năm ban hành Hồng Đức (1483?), ~720 điều; 501 tiến sĩ/12 khoa.

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** năm ban hành Hồng Đức (1483?), ~720 điều; 501 tiến sĩ/12 khoa.
- **Nguồn:** docs/review-checklist.md:21
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:21`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19-003] Date of the 13-province completion (1469 vs 1471): game says "around 1469-1471".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date of the 13-province completion (1469 vs 1471): game says "around 1469-1471".
- **Nguồn:** docs/research/ep19_lethanhtong.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19_lethanhtong.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19-004] Fate of Cham king Maha Sajan (killed vs captured and died): game says "captured or died".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fate of Cham king Maha Sajan (killed vs captured and died): game says "captured or died".
- **Nguồn:** docs/research/ep19_lethanhtong.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep19_lethanhtong.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19-005] Hồng Đức Code: issue year (1483 in en Wikipedia; Vũ Văn Mẫu: first issued within 1470-149…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hồng Đức Code: issue year (1483 in en Wikipedia; Vũ Văn Mẫu: first issued within 1470-1497; Viện Sử học: begun under Lê Thái Tổ, completed under Lê Thánh Tông; some French scholars link a 1777 printing); number of articles 721/722/~728. Game says "about 720" and "1483 is often given".
- **Nguồn:** docs/research/ep19_lethanhtong.md:16 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19_lethanhtong.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19-014] Combat level is an explicit fictional gameplay abstraction (stated in blurb, intro, ficti…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Combat level is an explicit fictional gameplay abstraction (stated in blurb, intro, fiction card).
- **Nguồn:** docs/research/ep19_lethanhtong.md:24 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep19_lethanhtong.md:24`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep19-006 | Laos campaign 1479-1481, 1485 tributary list, Malacca clash, Ryukyu claim, castration/pir… | Laos campaign 1479-1481, 1485 tributary list, Malacca clash, Ryukyu claim, castration/piracy accusations: omitted (contested or single-source, per en Wikipedia notes). | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-007 | Hồng Đức map (ordered 1467, completed 1490 per vi Wikipedia vs 1469 en): omitted. | Hồng Đức map (ordered 1467, completed 1490 per vi Wikipedia vs 1469 en): omitted. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-008 | bia tiến sĩ (bia_tien_si) | Tấm bia đá khắc tên những người đỗ tiến sĩ, được dựng ở Văn Miếu từ năm 1484, đặt trên lưng rùa đá. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-009 | bộ luật (bo_luat) | Tập hợp các điều luật của một nước. Bộ luật thời Hồng Đức (vua Lê Thánh Tông) cấm phá đê và giết trâu bò. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-010 | Quốc Tử Giám (quoc_tu_giam) | Trường đại học đầu tiên của nước ta, được lập năm 1076 ngay trong khuôn viên Văn Miếu. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-011 | tiến sĩ (tien_si) | Người đỗ kỳ thi lớn nhất thời xưa. Từ năm 1484, tên những người đỗ tiến sĩ được khắc trên bia đá ở Văn Miếu. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-012 | Văn Miếu (van_mieu) | Khu đền ở Hà Nội gắn với việc học hành thời xưa, nơi dựng các bia tiến sĩ. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-013 | 9 Trạng nguyên and Tao Đàn nhị thập bát tú: omitted (single source / not verified). | 9 Trạng nguyên and Tao Đàn nhị thập bát tú: omitted (single source / not verified). | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-015 | Birth dream (Jade Emperor): LEGEND. The dung-box Laos anecdote: not used (legend). | Birth dream (Jade Emperor): LEGEND. The dung-box Laos anecdote: not used (legend). | legend,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19-016 | Old histories also criticised his palace building etc. (vi Wikipedia); omitted for brevit… | Old histories also criticised his palace building etc. (vi Wikipedia); omitted for brevity. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep19b - Đất nước chia cắt: Trịnh – Nguyễn (Thời Nam – Bắc phân tranh; 1527–1672)

#### [ep19b-001] Checklist ep19b: lời khuyên "Hoành Sơn nhất đái" là truyền thuyết (đã gắn nhãn); năm k…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** lời khuyên "Hoành Sơn nhất đái" là truyền thuyết (đã gắn nhãn); năm kết thúc 1672 (vài sách nước ngoài ghi 1673); đánh giá nhà Mạc nêu cả hai cách nhìn; Nam tiến nêu người Chăm, Khmer sống ở đó trước; chiều dài Lũy Thầy và người dựng Chùa Cầu ghi "sách chép khác nhau".
- **Nguồn:** docs/review-checklist.md:33
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-002] c19b_hoanhson: Lời khuyên về dãy Hoành Sơn (truyền thuyết)

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Tương truyền, trước khi vào Nam, Nguyễn Hoàng cho người hỏi ý kiến Nguyễn Bỉnh Khiêm và được khuyên rằng dải Hoành Sơn có thể là nơi nương thân lâu dài ("Hoành Sơn nhất đái, vạn đại dung thân"). Câu này có nhiều dị bản và chỉ được chép trong sách đời sau, nên là truyền thuyết, chưa chắc có thật.
  > <sub>codex[3].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Nguyễn Bỉnh Khiêm (ghi "tương truyền", có dị bản), Nguyễn Hoàng (dẫn Đại Nam thực lục, sử nhà Nguyễn viết đời sau); Báo Đại biểu Nhân dân: Việt sử giai thoại
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep19b_trinhnguyen.json codex[3]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-003] Number of campaigns: "seven" (1627–1672) is the standard count in Vietnamese textbooks an…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Number of campaigns: "seven" (1627–1672) is the standard count in Vietnamese textbooks and vi Wikipedia; en Wikipedia does not number them all and gives slightly different years (1642–43, 1653–56). vi Wikipedia also calls the 1774–1775 Trịnh attack an "eighth". Game says "seven major campaigns" and gives no list of years.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:25 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:25`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-004] Lũy Thầy size: 10 km + 12 km (vi Wikipedia), 18 km (vi Wikipedia Đào Duy Từ), 34 km total…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Lũy Thầy size: 10 km + 12 km (vi Wikipedia), 18 km (vi Wikipedia Đào Duy Từ), 34 km total (VietNamNet), "10 dặm, cao 12 thước" (textbook). en Wikipedia says the walls were done "by 1627". Game says "about 1630–1631" and that books give different lengths. Đào Duy Từ's birth year is 1570 or 1572 and death date differs by a month across pages; game uses 1572–1634.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:31 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-005] "Hoành Sơn nhất đái, vạn đại dung thân" (Nguyễn Bỉnh Khiêm's advice to Nguyễn Hoàng): LEG…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** "Hoành Sơn nhất đái, vạn đại dung thân" (Nguyễn Bỉnh Khiêm's advice to Nguyễn Hoàng): LEGEND. vi Wikipedia (Nguyễn Bỉnh Khiêm) introduces it with "tương truyền" and gives a variant "khả dĩ dung thân"; the story is in later books (Nguyễn-dynasty Đại Nam thực lục, written about 250 years later; Công dư tiệp ký) and some writers think the "vạn đại" wording was a later Nguyễn change (https://daibieunhandan.vn/viet-su-giai-thoai-ba-chuyen-la-ve-nguyen-binh-khiem-10086738.html). Game: separate card with kind "legend", wording marked as traditional.
- **Nguồn:** https://daibieunhandan.vn/viet-su-giai-thoai-ba-chuyen-la-ve-nguyen-binh-khiem-10086738.html; docs/research/ep19b_trinhnguyen.md:22 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-006] Mạc kept holding exams regularly: 22 exam sessions is the usual count. Sources: vi Wikipe…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Mạc kept holding exams regularly: 22 exam sessions is the usual count. Sources: vi Wikipedia Nhà Mạc and Nam–Bắc triều; vjol.info.vn articles on Mạc examinations (via search). Number of graduates differs (see Disputed).
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:11 (mục: Verified key facts (2+ sources))
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:11`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-007] Folk verse about Lũy Thầy: wording varies between sources; not quoted.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Folk verse about Lũy Thầy: wording varies between sources; not quoted.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:33 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-008] End of the Trịnh–Nguyễn war: Vietnamese sources say fighting stopped in 1672; en Wikipedi…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** End of the Trịnh–Nguyễn war: Vietnamese sources say fighting stopped in 1672; en Wikipedia dates the last campaign to 1671–1672 and the peace to 1673. Game uses 1627–1672 and the card notes that some foreign books give 1673.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:24 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:24`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-009] How historians assess the Mạc: Lê and Nguyễn court histories called the Mạc "ngụy triều"…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** How historians assess the Mạc: Lê and Nguyễn court histories called the Mạc "ngụy triều" (illegitimate); modern Vietnamese historians (e.g. Văn Tạo, Trần Quốc Vượng; national conference "Vương triều Mạc trong tiến trình lịch sử Việt Nam", Hải Phòng, 9 Dec 2023, https://danviet.vn/nhin-nhan-cong-bang-khach-quan-ve-vuong-trieu-mac-nhu-cac-trieu-dai-khac-trong-tien-trinh-lich-su-viet-nam-20231210120552585-d1133884.html) argue for a fairer view. Game states both views in one sentence and takes no side.
- **Nguồn:** https://danviet.vn/nhin-nhan-cong-bang-khach-quan-ve-vuong-trieu-mac-nhu-cac-trieu-dai-khac-trong-tien-trinh-lich-su-viet-nam-20231210120552585-d1133884.html; docs/research/ep19b_trinhnguyen.md:26 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:26`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-010] Where Lê Trang Tông was enthroned in 1533: Sầm Châu in Laos (vi Wikipedia), Thanh Hóa (te…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Where Lê Trang Tông was enthroned in 1533: Sầm Châu in Laos (vi Wikipedia), Thanh Hóa (textbook summary), Tây Đô (en Wikipedia). Game gives no place.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:28 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-011] Mạc exam totals: 484 or 485 doctors, 11 or 13 trạng nguyên, 21 or 22 sessions depending o…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Mạc exam totals: 484 or 485 doctors, 11 or 13 trạng nguyên, 21 or 22 sessions depending on source. Game says only "held exams regularly".
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:29 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-013] Hội An's Japanese Covered Bridge (Chùa Cầu): builder and year are not documented; the 159…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hội An's Japanese Covered Bridge (Chùa Cầu): builder and year are not documented; the 1593 date is tradition; a 17th-century map shows the bridge. Game says "tradition says Japanese merchants built it, the year is unknown".
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:34 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-016] Why Nguyễn Hoàng went south: Nguyễn-dynasty history says he feared Trịnh Kiểm after his b…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Why Nguyễn Hoàng went south: Nguyễn-dynasty history says he feared Trịnh Kiểm after his brother Nguyễn Uông died (killed/poisoned per tradition); en Wikipedia says Trịnh Kiểm's reason "is not clear". Game says only that power had passed to Trịnh Kiểm and that Nguyễn Hoàng asked to go; the brother's death is omitted.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:23 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-018] The village, the village girl, the bandits and the bandit chief are FICTION (stated in bl…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** The village, the village girl, the bandits and the bandit chief are FICTION (stated in blurb, intro, recap, boss name and a fiction card). The player never fights for either lord.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:38 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:38`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-019] Portrait: barks reuse the existing portrait id `be_lua` (village girl, ep16) with the gen…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Portrait: barks reuse the existing portrait id `be_lua` (village girl, ep16) with the generic name "Cô bé trong làng"; no new portrait name was added. `p_thu_linh_cuop` exists but is not referenced by the data schema.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:41 (mục: Notes for human review)
- **Lý do gắn cờ:** Nằm trong mục "Notes for human review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:41`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-020] Art ids `ep19b_trinhnguyen_bg`, `_card`, `_b1`..`_b10` do not exist yet (no images were g…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Art ids `ep19b_trinhnguyen_bg`, `_card`, `_b1`..`_b10` do not exist yet (no images were generated).
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:42 (mục: Notes for human review)
- **Lý do gắn cờ:** Nằm trong mục "Notes for human review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep19b-021] `tools/import_episodes.py` ORDER does not list `ep19b_trinhnguyen`; add it between `ep19_…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** `tools/import_episodes.py` ORDER does not list `ep19b_trinhnguyen`; add it between `ep19_lethanhtong` and `ep20_taysonraygam` before running --apply, or it will be appended at the end of index.json.
- **Nguồn:** docs/research/ep19b_trinhnguyen.md:43 (mục: Notes for human review)
- **Lý do gắn cờ:** Nằm trong mục "Notes for human review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep19b_trinhnguyen.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep19b-012 | Year Trịnh Tùng became vương: 1599 (en Wikipedia) vs 1600 (vi Wikipedia Đàng Ngoài). Omit… | Year Trịnh Tùng became vương: 1599 (en Wikipedia) vs 1600 (vi Wikipedia Đàng Ngoài). Omitted. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19b-014 | "Nam tiến" as a concept: modern scholars (Vickery, Taylor, Momoki) question it as one con… | "Nam tiến" as a concept: modern scholars (Vickery, Taylor, Momoki) question it as one continuous planned movement; the term dates from the 20th century. Start and end dates (1739 vs 1757) differ. The c. 1620 marriage of a Nguyễn princess to the Khmer king Che… | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19b-015 | đình chiến (dinh_chien) | Hai bên thỏa thuận ngừng đánh nhau. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19b-017 | That both lords kept using the Lê era name: only vi Wikipedia (Đàng Trong) was checked; o… | That both lords kept using the Lê era name: only vi Wikipedia (Đàng Trong) was checked; omitted. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19b-022 | Mạc Đăng Dung's 1540 submission to the Ming (ceding border districts): real but sensitive… | Mạc Đăng Dung's 1540 submission to the Ming (ceding border districts): real but sensitive and complex; omitted from the game. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19b-023 | War deaths: vi Wikipedia infobox gives about 500,000 dead; single uncited figure, not use… | War deaths: vi Wikipedia infobox gives about 500,000 dead; single uncited figure, not used. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep19b-024 | Đào Duy Từ's "double-bottomed tray" message to the Trịnh and other anecdotes: ANECDOTE (v… | Đào Duy Từ's "double-bottomed tray" message to the Trịnh and other anecdotes: ANECDOTE (vi Wikipedia says "giai thoại kể rằng" for the decoding). Not used. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep20 - Tây Sơn nổi dậy và Rạch Gầm – Xoài Mút (Thời Tây Sơn; 1771–1785)

#### [ep20-001] Ngã rẽ lịch sử: rach_gam_1785 (Đối phó với quân Xiêm)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):**
  > Năm 1784, Nguyễn Ánh sang cầu viện nước Xiêm. Quân Xiêm cùng một số quân Chân Lạp tiến vào đồng bằng sông Cửu Long. Đầu năm 1785, Nguyễn Huệ đưa quân vào Mỹ Tho.
  > <sub>situation.vi</sub>
  > Ông không đánh thẳng căn cứ của địch, mà nhử chúng bằng những trận nhỏ và lời nghị hòa giả để địch chủ quan. Ông chọn đoạn sông Tiền dài khoảng 7 km từ Rạch Gầm đến Xoài Mút làm bãi phục kích.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: "Lời nghị hòa giả" lấy nguyên từ intro/4. Dòng trích intro/3 có tên "Trà Tân" (một nguồn) vì cần câu về việc quân Xiêm vào đồng bằng; tên này không được dùng trong lời của scenario. Phương án A và C là giả định của game.
- **Nguồn:** trích nguyên văn từ tập: /intro/3/text; /intro/4/text; /intro/5/text; /codex/6/body; /outro/0/text; /codex/8/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=rach_gam_1785`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-002] Checklist ep20: căn cứ Xiêm "Trà Tân" một nguồn; ngày trận 19 hoặc 20-1-1785.

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** căn cứ Xiêm "Trà Tân" một nguồn; ngày trận 19 hoặc 20-1-1785.
- **Nguồn:** docs/review-checklist.md:22
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-003] c20_numbers: Con số quân và thương vong

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Các nguồn nêu số quân Xiêm khoảng 50.000 người và 300 thuyền, số bị tiêu diệt khoảng 40.000, nhưng đây là con số gây tranh cãi và khó kiểm chứng. Chỉ chắc chắn rằng hạm đội Xiêm gần như bị phá hủy và Tây Sơn thắng.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia en: Battle of Rạch Gầm–Xoài Mút; Báo Giáo dục
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep20_taysonraygam.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-004] Troop numbers (Siamese ~50,000 + 300 boats vs ~40,000 sailors + 30,000 infantry; Tây Sơn…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Troop numbers (Siamese ~50,000 + 300 boats vs ~40,000 sailors + 30,000 infantry; Tây Sơn 20,000-30,000) and casualties (~40,000 Siamese; en infobox ~3,200 Nguyễn-side): labelled legend/disputed card; not used as quiz facts.
- **Nguồn:** docs/research/ep20_taysonraygam.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep20_taysonraygam.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-005] Địa danh: Tây Sơn

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Nơi ba anh em họ Nguyễn khởi nghĩa năm 1771
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (13.93, 108.9); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c20_brothers; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/places.json id=tay_son`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-006] Date Gia Định fell and Nguyễn lords ended: 1776 (en) vs 1777 (vi). Game says "around 1776…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date Gia Định fell and Nguyễn lords ended: 1776 (en) vs 1777 (vi). Game says "around 1776-1777".
- **Nguồn:** docs/research/ep20_taysonraygam.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep20_taysonraygam.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-007] Birth order of Nguyễn Huệ and Nguyễn Lữ differs by source.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Birth order of Nguyễn Huệ and Nguyễn Lữ differs by source.
- **Nguồn:** docs/research/ep20_taysonraygam.md:19 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep20_taysonraygam.md:19`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-008] Whether the Siamese base was Trà Tân or Sa Đéc: game uses Trà Tân (giaoduc, one source).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Whether the Siamese base was Trà Tân or Sa Đéc: game uses Trà Tân (giaoduc, one source).
- **Nguồn:** docs/research/ep20_taysonraygam.md:22 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập.
- **Vị trí:** `docs/research/ep20_taysonraygam.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-009] Battle date: night 18 to 19 Jan (giaoduc), 19 Jan (military-history wiki), 20 Jan (en Wik…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Battle date: night 18 to 19 Jan (giaoduc), 19 Jan (military-history wiki), 20 Jan (en Wikipedia). Game says "around 19-20 January 1785" / "18-19 to 20 January".
- **Nguồn:** docs/research/ep20_taysonraygam.md:16 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep20_taysonraygam.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep20-012] Siam described neutrally as a kingdom of the time; Nguyễn Ánh's request was the cause per…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Siam described neutrally as a kingdom of the time; Nguyễn Ánh's request was the cause per sources.
- **Nguồn:** docs/research/ep20_taysonraygam.md:23 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep20_taysonraygam.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep20-010 | Land-redistribution slogan ("take from the rich, give to the poor"), Nguyễn Nhạc gambling… | Land-redistribution slogan ("take from the rich, give to the poor"), Nguyễn Nhạc gambling tax story, attack on ethnic-Chinese community in Gia Định, pirate links: omitted (contested/single-source or sensitive). | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep20-011 | Present-day province of the battlefield (Tiền Giang vs Đồng Tháp): omitted. | Present-day province of the battlefield (Tiền Giang vs Đồng Tháp): omitted. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep21 - Quang Trung và Ngọc Hồi – Đống Đa (Thời Tây Sơn; 1788–1789)

#### [ep21-001] Ngã rẽ lịch sử: quang_trung_1788 (Hành quân ra Bắc)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 17
- **Người chơi thấy (vi):**
  > Vua Lê Chiêu Thống bỏ sang Trung Quốc xin nhà Thanh giúp lấy lại ngai vàng. Cuối năm 1788, quân Thanh do Tôn Sĩ Nghị chỉ huy kéo vào nước ta và đến Thăng Long. Số quân Thanh được ghi rất khác nhau tùy nguồn, chưa ai biết chắc con số đúng. Nguyễn Huệ lên ngôi hoàng đế ở Phú Xuân, hiệu Quang Trung.
  > <sub>situation.vi</sub>
  > Ngày 25 tháng 11 âm lịch (khoảng 22/12/1788) Quang Trung lên ngôi và cho quân xuất phát ra Bắc. Đến Nghệ An, quân Tây Sơn nghỉ hơn mười ngày để tuyển thêm quân. Ngày 15/1/1789 ông đến Tam Điệp; đêm 30 Tết quân xuất phát từ đây. Chặng cuối kéo dài khoảng năm ngày, và đó mới là cuộc hành quân thần tốc nổi tiếng.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: QUAN TRỌNG: review-checklist ghi "39 ngày" và "5 ngày" là phép tính của tác tử từ mốc ngày, cần kiểm lại; scenario dùng "khoảng năm ngày" cho chặng cuối theo intro/4. Số quân/voi cố ý không nêu. Phương án A và C là giả định của game; câu "xuất phát ngay sau khi lên ngôi" ở C dựa vào intro/2.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/1/text; /intro/2/text; /intro/3/text; /intro/4/text; /outro/0/text; /outro/1/text; /outro/2/text; /outro/3/text
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=quang_trung_1788`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-002] Checklist ep21: "39 ngày" và "5 ngày" là phép tính của tác tử từ mốc ngày — **cần kiể…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** "39 ngày" và "5 ngày" là phép tính của tác tử từ mốc ngày — **cần kiểm lại**; giờ vào Thăng Long.
- **Nguồn:** docs/review-checklist.md:23
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-003] Qing army size: Chinese records ~29,500 regulars + 6,000 local + 100-120k militia; Vietna…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Qing army size: Chinese records ~29,500 regulars + 6,000 local + 100-120k militia; Vietnamese 200-290k; some sources 280-500k; some say ~20,000. Labelled legend/disputed; no quiz question on numbers.
- **Nguồn:** docs/research/ep21_quangtrung1789.md:16 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-004] c21_coin_legend: Giai thoại gieo đồng tiền

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Một nguồn, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Một số sách nhắc đến giai thoại gieo đồng tiền trước khi Quang Trung xuất quân. Câu chuyện được truyền lại nhưng tính xác thực chưa được xác nhận, nên ở đây xếp vào truyền thuyết.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi: Trận Ngọc Hồi – Đống Đa
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep21_quangtrung1789.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-005] Time of entering Thăng Long (noon vs afternoon): game says afternoon; one source says noo…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Time of entering Thăng Long (noon vs afternoon): game says afternoon; one source says noon.
- **Nguồn:** docs/research/ep21_quangtrung1789.md:21 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:21`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-006] c21_qing_army: Quân Thanh đông bao nhiêu?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Sử Trung Quốc ghi khoảng 29.500 quân chính quy và 6.000 quân địa phương, kèm khoảng 100.000–120.000 dân binh. Sử Việt ghi 200.000–290.000. Có nguồn ghi tới 500.000. Nhiều sử gia cho rằng các số lớn là khoa trương. Chưa có con số chắc chắn.
  > <sub>codex[1].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia vi/en: Trận Ngọc Hồi – Đống Đa; Người Kể Sử
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep21_quangtrung1789.json codex[1]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-007] Night of 30 Tết (25 Jan) left Tam Điệp; took Gián Khẩu, Nguyệt Quyết, Nhật Tảo; mùng 3 (2…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Night of 30 Tết (25 Jan) left Tam Điệp; took Gián Khẩu, Nguyệt Quyết, Nhật Tảo; mùng 3 (28 Jan) Hà Hồi (~20 km from Thăng Long); mùng 4 night raid on Khương Thượng (Đống Đa); mùng 5 Tết = 30 Jan 1789 Ngọc Hồi broken, Quang Trung entered Thăng Long that afternoon (one source says noon). Sources: vi Wikipedia; nguoikesu; en Wikipedia; baogialai.com.vn (search summary).
- **Nguồn:** docs/research/ep21_quangtrung1789.md:10 (mục: Verified key facts (2+ sources))
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:10`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-008] Exact proclamation date (25/11 vs 22/11 lunar in the edict; 21 vs 22 Dec 1788): game says…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact proclamation date (25/11 vs 22/11 lunar in the edict; 21 vs 22 Dec 1788): game says "around 22 Dec 1788".
- **Nguồn:** docs/research/ep21_quangtrung1789.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-009] Date Qing entered Thăng Long: sources unclear; game says "late 1788".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date Qing entered Thăng Long: sources unclear; game says "late 1788".
- **Nguồn:** docs/research/ep21_quangtrung1789.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-010] Coin-tossing anecdote: legend card (authenticity unconfirmed). The claim that Quang Trung…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Coin-tossing anecdote: legend card (authenticity unconfirmed). The claim that Quang Trung promised to enter Thăng Long on mùng 7: single source, omitted. Famous speeches/quotes attributed to Quang Trung: omitted (no attested text verified).
- **Nguồn:** docs/research/ep21_quangtrung1789.md:23 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-011] 30/1/1789: Quang Trung vào Thăng Long

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày mùng 5 Tết Kỷ Dậu (30/1/1789), đồn Ngọc Hồi bị phá và vua Quang Trung vào Thăng Long.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 30/1/1789. Ngày mùng 5 Tết Kỷ Dậu (30/1/1789), đồn Ngọc Hồi bị phá và vua Quang Trung vào Thăng Long.
- **Nguồn:** docs/research/ep21_quangtrung1789.md (vi/en Wikipedia; nguoikesu.com)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Một nguồn ghi ông vào thành buổi trưa thay vì buổi chiều nên không nêu giờ. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=ngochoi_1789`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-012] Hà Hồi: garrison surrendered (vi) vs scattered (en); game says "surrendered or scattered".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hà Hồi: garrison surrendered (vi) vs scattered (en); game says "surrendered or scattered".
- **Nguồn:** docs/research/ep21_quangtrung1789.md:19 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:19`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep21-015] Qing described neutrally as a state; no editorialising.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Qing described neutrally as a state; no editorialising.
- **Nguồn:** docs/research/ep21_quangtrung1789.md:26 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep21_quangtrung1789.md:26`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep21-013 | Name of the commander of the Khương Thượng raid (đô đốc Long / Đặng Tiến Đông / đô đốc Mư… | Name of the commander of the Khương Thượng raid (đô đốc Long / Đặng Tiến Đông / đô đốc Mưu) and manner of Sầm Nghi Đống's death: omitted names/stated as disputed. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep21-014 | Distance Phú Xuân - Thăng Long and daily marching speed: not verified; omitted. | Distance Phú Xuân - Thăng Long and daily marching speed: not verified; omitted. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep21-016 | Casualties (Tây Sơn 8,000+; Qing 11,780 per Qing records, 20,000+ per others; prisoners 3… | Casualties (Tây Sơn 8,000+; Qing 11,780 per Qing records, 20,000+ per others; prisoners 3,400+): omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep21-017 | Nguyễn Ánh's rice shipment, Hoa-kiều numbers: omitted. | Nguyễn Ánh's rice shipment, Hoa-kiều numbers: omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep22 - Đà Nẵng 1858 (Thời Nguyễn và Pháp thuộc; 1802 – 1884)

#### [ep22-001] c22_debate: Các nhà sử học đánh giá khác nhau

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Các nhà sử học có những cách đánh giá khác nhau về chính sách của triều đình nhà Nguyễn trước cuộc xâm lược. Game chỉ nêu các sự kiện và ngày tháng đã được nhiều nguồn xác nhận.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Tổng hợp từ SGK Lịch sử 8 và các tài liệu tham khảo (xem file research)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep22_phapxamluoc1858.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-002] Checklist ep22: văn bản hiệp ước 1862 lấy từ tóm tắt SGK.

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** văn bản hiệp ước 1862 lấy từ tóm tắt SGK.
- **Nguồn:** docs/review-checklist.md:24
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:24`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-003] Historians' evaluations of the Nguyễn court's policy differ: one neutral card (kind "lege…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Historians' evaluations of the Nguyễn court's policy differ: one neutral card (kind "legend").
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep22_phapxamluoc1858.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-004] 1/9/1858: Pháp - Tây Ban Nha tấn công Đà Nẵng

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 1/9/1858, liên quân Pháp và Tây Ban Nha tấn công Đà Nẵng. Nguyễn Tri Phương chỉ huy quân triều đình chống giữ.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 1/9/1858. Ngày 1/9/1858, liên quân Pháp và Tây Ban Nha tấn công Đà Nẵng. Nguyễn Tri Phương chỉ huy quân triều đình chống giữ.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=danang_1858`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-005] 1/6/1802: Nguyễn Ánh lên ngôi, niên hiệu Gia Long

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 1/6/1802, Nguyễn Ánh xưng đế, niên hiệu Gia Long, đóng đô ở Phú Xuân (Huế).
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 1/6/1802. Ngày 1/6/1802, Nguyễn Ánh xưng đế, niên hiệu Gia Long, đóng đô ở Phú Xuân (Huế).
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md (Britannica: Gia Long; Wikipedia: Nguyen dynasty)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=gialong_1802`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-006] 15/3/1874: Hòa ước Giáp Tuất

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 15/3/1874, hòa ước Giáp Tuất (Hiệp ước Sài Gòn) được ký; Pháp có quyền kiểm soát toàn bộ Nam Kỳ.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 15/3/1874. Ngày 15/3/1874, hòa ước Giáp Tuất (Hiệp ước Sài Gòn) được ký; Pháp có quyền kiểm soát toàn bộ Nam Kỳ.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md (Wikipedia: Treaty of Saigon 1874)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=giapthan_1874`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-007] 25/8/1883: Hòa ước Hác-măng

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 25/8/1883, hòa ước Hác-măng công nhận quyền bảo hộ của Pháp ở Bắc Kỳ và Trung Kỳ.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 25/8/1883. Ngày 25/8/1883, hòa ước Hác-măng công nhận quyền bảo hộ của Pháp ở Bắc Kỳ và Trung Kỳ.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Ngày 25/8/1883 là ngày trong sách giáo khoa Việt Nam; có một nguồn tiếng Anh ghi ngày khác. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=harmand_1883`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-008] 5/6/1862: Hòa ước Nhâm Tuất

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 5/6/1862, triều đình nhà Nguyễn ký hòa ước công nhận quyền cai trị của Pháp ở ba tỉnh miền Đông Nam Kỳ (Gia Định, Định Tường, Biên Hòa) và đảo Côn Lôn.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 5/6/1862. Ngày 5/6/1862, triều đình nhà Nguyễn ký hòa ước công nhận quyền cai trị của Pháp ở ba tỉnh miền Đông Nam Kỳ (Gia Định, Định Tường, Biên Hòa) và đảo Côn Lôn.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=nhamtuat_1862`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-009] 6/6/1884: Hòa ước Pa-tơ-nốt

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 6/6/1884, hòa ước Pa-tơ-nốt xác nhận quyền bảo hộ của Pháp. Sách giáo khoa coi đây là mốc Pháp cơ bản hoàn thành việc xâm lược.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 6/6/1884. Ngày 6/6/1884, hòa ước Pa-tơ-nốt xác nhận quyền bảo hộ của Pháp. Sách giáo khoa coi đây là mốc Pháp cơ bản hoàn thành việc xâm lược.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=patenotre_1884`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-010] Harmand Treaty date: Vietnamese textbooks say 25/8/1883; one English source variously gav…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Harmand Treaty date: Vietnamese textbooks say 25/8/1883; one English source variously gave 25 September. Card states the Vietnamese-textbook date and notes the discrepancy.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md:13 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep22_phapxamluoc1858.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep22-015] Fiction: the child Sơn and his lines; game ships/clothing are stylised.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: the child Sơn and his lines; game ships/clothing are stylised.
- **Nguồn:** docs/research/ep22_phapxamluoc1858.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep22_phapxamluoc1858.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep22-011 | Country name 1802–1804 (Đại Việt vs Nam Việt in different sources): omitted; only the Feb… | Country name 1802–1804 (Đại Việt vs Nam Việt in different sources): omitted; only the Feb 1804 adoption of "Việt Nam" is stated. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep22-012 | Fleet sizes (e.g. 14 warships / ~3,000 troops, one source): omitted. | Fleet sizes (e.g. 14 warships / ~3,000 troops, one source): omitted. | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep22-013 | quốc hiệu (quoc_hieu) | Tên chính thức của một nước. Năm 1804, quốc hiệu Việt Nam được chính thức đặt. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep22-014 | tuyên ngôn (tuyen_ngon) | Văn bản công bố cho mọi người biết một điều quan trọng. Ngày 2/9/1945, Chủ tịch Hồ Chí Minh đọc Tuyên ngôn Độc lập ở Quảng trường Ba Đình. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep22-016 | Who signed the 1862 treaty (names): omitted (not cross-checked). | Who signed the 1862 treaty (names): omitted (not cross-checked). | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep23 - Những con đường cứu nước (Thời Nguyễn và Pháp thuộc; 1885 – 1911)

#### [ep23-001] c23_debate: Đánh giá khác nhau

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Các nhà sử học đánh giá khác nhau về từng con đường: khởi nghĩa vũ trang, nhờ nước ngoài giúp, hay cải cách giáo dục. Ngày thành lập Duy Tân hội (1904) và Đông Du (1905) cũng được chép hơi khác nhau giữa các nguồn.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Đông Du; Wikipedia: Duy Tân Hội; cyberleninka; Vietnam Law Magazine
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep23_yeunuoc_dautranh.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-002] Duy Tân Hội 1904 vs Đông Du 1905 timing: sources differ slightly (one Vietnamese source m…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Duy Tân Hội 1904 vs Đông Du 1905 timing: sources differ slightly (one Vietnamese source mentions Feb 1905 meetings); card is labelled "legend/different assessments".
- **Nguồn:** docs/research/ep23_yeunuoc_dautranh.md:12 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep23_yeunuoc_dautranh.md:12`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-003] Checklist ep23: Phan Bội Châu (Nghệ An), Phan Châu Trinh (Quảng Nam), năm mất 1940 —…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Phan Bội Châu (Nghệ An), Phan Châu Trinh (Quảng Nam), năm mất 1940 — kiến thức chung, chưa đối chiếu.
- **Nguồn:** docs/review-checklist.md:25
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:25`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-004] Exact day of the Cần Vương edict (2 July vs 13 July 1885 in different sources): only "Jul…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact day of the Cần Vương edict (2 July vs 13 July 1885 in different sources): only "July 1885" is used.
- **Nguồn:** docs/research/ep23_yeunuoc_dautranh.md:13 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep23_yeunuoc_dautranh.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-005] Nhân vật: Phan Đình Phùng

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Phan Đình Phùng lãnh đạo khởi nghĩa Hương Khê (Hà Tĩnh) với căn cứ ở Vũ Quang.
  > <sub>line.vi</sub>
  > Lãnh đạo khởi nghĩa Hương Khê
  > <sub>event.vi</sub>
- **Nhận định cần kiểm:** Đánh dấu uncertain:true (năm sinh/mất hoặc vai trò không chắc). Năm: mất cuối 1895 (có tài liệu ghi 1896)
- **Nguồn:** thẻ: c23_phandinhphung (xem nguồn trong thẻ)
- **Lý do gắn cờ:** people.json đánh dấu uncertain:true. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/people.json id=phan_dinh_phung`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-006] Địa danh: Vũ Quang

- **Nhãn:** uncertain  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):**
  > Căn cứ của Phan Đình Phùng
  > <sub>clue.vi</sub>
- **Nhận định cần kiểm:** Tọa độ gần đúng (18.3, 105.45); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).
- **Nguồn:** thẻ: c23_phandinhphung; ghi chú đầu places.json
- **Lý do gắn cờ:** places.json đánh dấu uncertain:true: vị trí chỉ là phác họa. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `src/data/places.json id=vu_quang`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-007] 5/6/1911: Nguyễn Tất Thành rời bến Nhà Rồng

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 5/6/1911, Nguyễn Tất Thành rời bến Nhà Rồng trên tàu Amiral Latouche-Tréville, làm phụ bếp với tên Văn Ba. Tàu cập cảng Mác-xây sau khoảng một tháng.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 5/6/1911. Ngày 5/6/1911, Nguyễn Tất Thành rời bến Nhà Rồng trên tàu Amiral Latouche-Tréville, làm phụ bếp với tên Văn Ba. Tàu cập cảng Mác-xây sau khoảng một tháng.
- **Nguồn:** docs/research/ep23_yeunuoc_dautranh.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=nharong_1911`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-008] Evaluations of each path (uprising vs. foreign help vs. reform) differ among historians:…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Evaluations of each path (uprising vs. foreign help vs. reform) differ among historians: one neutral sentence.
- **Nguồn:** docs/research/ep23_yeunuoc_dautranh.md:15 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep23_yeunuoc_dautranh.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-011] Details of Nguyễn Tất Thành's motives/thoughts: not quoted; only the attested departure f…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Details of Nguyễn Tất Thành's motives/thoughts: not quoted; only the attested departure facts.
- **Nguồn:** docs/research/ep23_yeunuoc_dautranh.md:16 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep23_yeunuoc_dautranh.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23-012] Fiction: Tâm and the night-class level (metaphor).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: Tâm and the night-class level (metaphor).
- **Nguồn:** docs/research/ep23_yeunuoc_dautranh.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep23_yeunuoc_dautranh.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep23-009 | Phan Đình Phùng's birth year (1843 vs 1847) and death year (28 Dec 1895 vs 1896): birth y… | Phan Đình Phùng's birth year (1843 vs 1847) and death year (28 Dec 1895 vs 1896): birth year omitted; death "late 1895 (some say 1896)". | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23-010 | Cần Vương (can_vuong) | Phong trào bắt đầu từ năm 1885, khi vua Hàm Nghi ra chiếu kêu gọi giúp vua cứu nước. Phan Đình Phùng là một người lãnh đạo. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23-013 | Phan Châu Trinh's role/dates in Đông Kinh Nghĩa Thục and closure of that school: only the… | Phan Châu Trinh's role/dates in Đông Kinh Nghĩa Thục and closure of that school: only the 1907 opening and his participation are stated; closure date omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep23b - Ngọn lửa năm 1930 (Thời Nguyễn và Pháp thuộc; 1930 – 1931)

#### [ep23b-001] 12 September 1930 numbers: dead 217 and wounded 125 (National Museum of History, baonghea…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 11
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** 12 September 1930 numbers: dead 217 and wounded 125 (National Museum of History, baonghean.vn, vi.wikipedia, hoanghamobile) vs 140–200 dead (en.wikipedia) vs 171 (baohatinh.vn, via search); demonstrators "more than 8,000" (vi.wikipedia, baovanhoa.vn) vs "hàng vạn" (National Museum of History) vs 30,000 near Vinh (vi.wikipedia). Story text says "thousands" and "very many people died"; the figures and their disagreement are shown only in the "legend" card.
- **Nguồn:** docs/research/ep23b_1930.md:38 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep23b_1930.md:38`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-002] Checklist ep23b: ngày thành lập Đảng (6/1–7/2, 3/2 được chọn năm 1960) — đã có thẻ giả…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** ngày thành lập Đảng (6/1–7/2, 3/2 được chọn năm 1960) — đã có thẻ giải thích; câu "Không thành công cũng thành nhân" không tìm được nguồn gốc, không đặt vào miệng Nguyễn Thái Học; số người chết 12/9/1930 (217 hay 140–200) chỉ để trong thẻ "còn tranh cãi"; người đứng đầu VNQDĐ (SGK: Nguyễn Thái Học; en.wiki: Nguyễn Khắc Nhu là chủ tịch từ 1928).
- **Nguồn:** docs/review-checklist.md:34
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-003] 3/2/1930: Ngày kỷ niệm thành lập Đảng

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Ngày 3/2 được Đại hội III (tháng 9/1960) chọn làm ngày kỷ niệm thành lập Đảng. Hội nghị hợp nhất các tổ chức cộng sản diễn ra đầu năm 1930; các nguồn ghi ngày bắt đầu và kết thúc hội nghị hơi khác nhau.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 3/2/1930. Ngày 3/2 được Đại hội III (tháng 9/1960) chọn làm ngày kỷ niệm thành lập Đảng. Hội nghị hợp nhất các tổ chức cộng sản diễn ra đầu năm 1930; các nguồn ghi ngày bắt đầu và kết thúc hội nghị hơi khác nhau.
- **Nguồn:** docs/research/ep23b_1930.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Nhãn legend: ngày mang tính quy ước hoặc còn tranh luận. Ghi chú trong dữ liệu: Ngày kỷ niệm là quy ước chính thức; ngày chính xác của hội nghị còn được nêu khác nhau. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/today.json id=dang_1930`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-004] Date and place of Nguyễn Thái Học's capture (20/2/1930 at Cổ Vịt, only in vi.wikipedia ar…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 9
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date and place of Nguyễn Thái Học's capture (20/2/1930 at Cổ Vịt, only in vi.wikipedia articles): omitted; game says "captured afterwards". His exact birth date (30/12/1902 vs 1/12/1902, the latter being the lunar date) and birthplace: only the year 1902 is used.
- **Nguồn:** docs/research/ep23b_1930.md:34 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep23b_1930.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-005] "Không thành công thì thành nhân" / "Không thành công cũng thành nhân": NOT verified as a…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 9
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** "Không thành công thì thành nhân" / "Không thành công cũng thành nhân": NOT verified as a verbatim quotation. baolaocai.vn gives it as the outlook ("quan niệm") of Nguyễn Thái Học and Nguyễn Khắc Nhu when deciding to rise; en.wikipedia (citing Hoàng Văn Đào) only paraphrases Học's argument; a baomoi/Tri thức & Cuộc sống article and party-memoir texts (via search) attribute it to him with "cũng" or "thì", some placing it at the execution ground (repeated by Phó Đức Chính). No primary source found. Handling: no quotation is put in his mouth; one card of kind "legend" names the saying, says it is traditionally linked to him and that wording and occasion differ.
- **Nguồn:** docs/research/ep23b_1930.md:36 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep23b_1930.md:36`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-006] c23b_saying: 'Không thành công cũng thành nhân'

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Câu 'Không thành công cũng thành nhân' thường được gắn với Nguyễn Thái Học và khởi nghĩa Yên Bái, ý nói dù không thắng vẫn thành người xứng đáng. Sách báo chép lời hơi khác nhau ('thì' hoặc 'cũng') và không thống nhất câu được nói lúc nào. Vì vậy game không coi đây là lời nguyên văn của ông.
  > <sub>codex[5].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** baolaocai.vn (95 năm khởi nghĩa Yên Bái); Wikipedia: Yên Bái mutiny (dẫn Hoàng Văn Đào); baomoi.com / Tri thức & Cuộc sống. Chưa tìm được nguồn gốc trực tiếp.
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep23b_1930.json codex[5]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-007] c23b_date: Vì sao là ngày 3/2?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Hội nghị họp nhiều ngày. Tài liệu ghi các đại biểu họp từ 6/1 và về nước ngày 8/2/1930; có sách viết hội nghị kết thúc ngày 7/2. Năm 1960, Đại hội III của Đảng quyết định lấy ngày 3/2 làm ngày kỷ niệm. Ngôi nhà họp ở Cửu Long cũng chưa được xác định chắc chắn.
  > <sub>codex[1].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia tiếng Việt: Hội nghị thành lập ĐCSVN (6/1 – 7/2); tóm tắt SGK Lịch sử trên loigiaihay.com (6/1 – 8/2; Đại hội III chọn ngày 3/2); moit.gov.vn (Hành trình xác định nơi thành lập Đảng); special.nhandan.vn
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep23b_1930.json codex[1]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-008] c23b_lessons: Con số và đánh giá khác nhau

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Nhiều tài liệu Việt Nam ghi ngày 12/9/1930 có 217 người chết; tài liệu khác ghi khoảng 140 – 200. Số người biểu tình được chép từ hơn 8.000 đến hàng vạn. Sách sử Việt Nam coi phong trào là cuộc tập dượt đầu tiên cho Cách mạng tháng Tám; các nhà sử học còn bàn về việc phong trào được tổ chức đến đâu và tự phát đến đâu.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Bảo tàng Lịch sử Quốc gia (Thông báo Khoa học 2015); Wikipedia: Nghệ-Tĩnh Soviets; Wikipedia tiếng Việt: Xô viết Nghệ Tĩnh; baovanhoa.vn; hoanghamobile.com
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep23b_1930.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-009] End of the soviets: June 1931 / mid-1931 (Vietnamese sources) vs August 1931 in west Nghệ…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** End of the soviets: June 1931 / mid-1931 (Vietnamese sources) vs August 1931 in west Nghệ An and end of 1931 in Hà Tĩnh (en.wikipedia). Game says "in the course of 1931".
- **Nguồn:** docs/research/ep23b_1930.md:41 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep23b_1930.md:41`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-010] Dates of the founding conference: vi.wikipedia and nhandan give 6 Jan – 7 Feb 1930; the t…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Dates of the founding conference: vi.wikipedia and nhandan give 6 Jan – 7 Feb 1930; the textbook summary gives 6 Jan – 8 Feb; Nguyễn Ái Quốc's own report (quoted at https://moit.gov.vn/bao-ve-nen-tang-tu-tuong-cua-dang/hanh-trinh-xac-dinh-noi-thanh-lap-dang-cong-san-viet-nam.html) says they met on 6 Jan and the delegates went home on 8 Feb; en.wikipedia and photo captions give 3 Feb. 3 February is the official anniversary chosen in 1960. Game says "early 1930" and explains this in a card of kind "legend".
- **Nguồn:** https://moit.gov.vn/bao-ve-nen-tang-tu-tuong-cua-dang/hanh-trinh-xac-dinh-noi-thanh-lap-dang-cong-san-viet-nam.html; docs/research/ep23b_1930.md:28 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep23b_1930.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-011] 12/9/1930: Biểu tình ở Hưng Nguyên

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 12/9/1930, nông dân Hưng Nguyên (Nghệ An) kéo đi biểu tình; máy bay Pháp ném bom vào đoàn người, nhiều người chết. Ngày này được tưởng niệm hằng năm.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 12/9/1930. Ngày 12/9/1930, nông dân Hưng Nguyên (Nghệ An) kéo đi biểu tình; máy bay Pháp ném bom vào đoàn người, nhiều người chết. Ngày này được tưởng niệm hằng năm.
- **Nguồn:** docs/research/ep23b_1930.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Số người chết được ghi khác nhau giữa các nguồn nên không nêu số. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=hungnguyen_1930`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-012] 17/6/1930: Nguyễn Thái Học bị xử tử

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 17/6/1930, Nguyễn Thái Học cùng 12 đồng chí (tất cả 13 người) bị thực dân Pháp xử tử ở Yên Bái.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 17/6/1930. Ngày 17/6/1930, Nguyễn Thái Học cùng 12 đồng chí (tất cả 13 người) bị thực dân Pháp xử tử ở Yên Bái.
- **Nguồn:** docs/research/ep23b_1930.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=nguyenthaihoc_1930`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-013] 1/5/1930: Biểu tình ở Vinh - Bến Thủy

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 1/5/1930, công nhân và nông dân biểu tình ở Vinh - Bến Thủy nhân Ngày Quốc tế Lao động, mở đầu cao trào Xô viết Nghệ - Tĩnh.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 1/5/1930. Ngày 1/5/1930, công nhân và nông dân biểu tình ở Vinh - Bến Thủy nhân Ngày Quốc tế Lao động, mở đầu cao trào Xô viết Nghệ - Tĩnh.
- **Nguồn:** docs/research/ep23b_1930.md (National Museum of History)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=vinh_1may_1930`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-014] 25/12/1927: Việt Nam Quốc dân đảng thành lập

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 25/12/1927, Việt Nam Quốc dân đảng thành lập ở Hà Nội, Nguyễn Thái Học là người lãnh đạo, với mục tiêu chấm dứt ách thống trị của thực dân Pháp.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 25/12/1927. Ngày 25/12/1927, Việt Nam Quốc dân đảng thành lập ở Hà Nội, Nguyễn Thái Học là người lãnh đạo, với mục tiêu chấm dứt ách thống trị của thực dân Pháp.
- **Nguồn:** docs/research/ep23b_1930.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Hầu hết nguồn ghi 25/12/1927; một đoạn trên Wikipedia tiếng Việt ghi 1926. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=vnqdd_1927`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-015] 10/2/1930: Khởi nghĩa Yên Bái

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Đêm 9 rạng 10/2/1930, binh lính người Việt trong quân đội Pháp cùng đảng viên Việt Nam Quốc dân đảng nổi dậy ở Yên Bái. Cuộc khởi nghĩa thất bại trong vài ngày.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 10/2/1930. Đêm 9 rạng 10/2/1930, binh lính người Việt trong quân đội Pháp cùng đảng viên Việt Nam Quốc dân đảng nổi dậy ở Yên Bái. Cuộc khởi nghĩa thất bại trong vài ngày.
- **Nguồn:** docs/research/ep23b_1930.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Giờ nổ ra (khoảng 1 giờ sáng ngày 10/2) được ghi hơi khác nhau, nên chỉ nói đêm 9 rạng 10/2. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=yenbai_1930`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-016] Spelling "Chính cương" vs "Chánh cương vắn tắt": both occur; game uses "Chính cương vắn t…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Spelling "Chính cương" vs "Chánh cương vắn tắt": both occur; game uses "Chính cương vắn tắt" as in vi.wikipedia and the textbook summary.
- **Nguồn:** docs/research/ep23b_1930.md:30 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep23b_1930.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-017] VNQDĐ founding date: 25/12/1927 in most sources; one passage of vi.wikipedia writes 1926…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** VNQDĐ founding date: 25/12/1927 in most sources; one passage of vi.wikipedia writes 1926 (internal contradiction). Game uses 25/12/1927.
- **Nguồn:** docs/research/ep23b_1930.md:31 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep23b_1930.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-018] Who formally chaired the VNQDĐ in 1930: en.wikipedia says Nguyễn Khắc Nhu replaced Nguyễn…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Who formally chaired the VNQDĐ in 1930: en.wikipedia says Nguyễn Khắc Nhu replaced Nguyễn Thái Học as chairman in December 1928, while baolaocai.vn and Vietnamese textbooks call Nguyễn Thái Học the party's chairman/leader. Game says the party was "led by Nguyễn Thái Học" (the usual textbook wording) and does not name offices.
- **Nguồn:** docs/research/ep23b_1930.md:32 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep23b_1930.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-019] Hour of the Yên Bái rising ("đêm 9 rạng 10/2", 1:00 or 1:30 a.m. on 10 Feb): game says "n…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hour of the Yên Bái rising ("đêm 9 rạng 10/2", 1:00 or 1:30 a.m. on 10 Feb): game says "night of 9–10 February". Whether it was beaten within hours or a day: game says the whole uprising failed "within days".
- **Nguồn:** docs/research/ep23b_1930.md:33 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep23b_1930.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-022] How far the movement was organised by the party and how far spontaneous (en.wikipedia sum…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** How far the movement was organised by the party and how far spontaneous (en.wikipedia summarising Duiker, Marr, Scott, Bernal; a Thái Nguyên University journal article via search): one neutral sentence in the "legend" card.
- **Nguồn:** docs/research/ep23b_1930.md:42 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep23b_1930.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-023] A historian or teacher should confirm the wording of the "legend" cards (3 February; the…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Truyền thuyết, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** A historian or teacher should confirm the wording of the "legend" cards (3 February; the saying; the 12 September figures).
- **Nguồn:** docs/research/ep23b_1930.md:54 (mục: Needs human review)
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep23b_1930.md:54`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-026] Exact meeting place in Kowloon (a worker's house, small rooms in a workers' quarter, a fo…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact meeting place in Kowloon (a worker's house, small rooms in a workers' quarter, a football field, Tống Vương Đài area): not certain (moit.gov.vn article; special.nhandan.vn). Game only says "Cửu Long, Hương Cảng (Hồng Kông)".
- **Nguồn:** docs/research/ep23b_1930.md:29 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep23b_1930.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep23b-027] Hồ Chí Minh's later written assessment of the movement (quoted in English on baonghean.vn…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hồ Chí Minh's later written assessment of the movement (quoted in English on baonghean.vn; original wording not checked): not quoted.
- **Nguồn:** docs/research/ep23b_1930.md:43 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep23b_1930.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep23b-020 | Bombing of Cổ Am village (16 Feb 1930): about 200 dead in en.wikipedia vs 21 in vi.wikipe… | Bombing of Cổ Am village (16 Feb 1930): about 200 dead in en.wikipedia vs 21 in vi.wikipedia. Omitted from the game. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23b-021 | Number of soviet villages (170 in Hà Tĩnh, 200 in Nghệ An: one source via search): omitte… | Number of soviet villages (170 in Hà Tĩnh, 200 in Nghệ An: one source via search): omitted. | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23b-024 | cách mạng (cach_mang) | Cuộc thay đổi lớn và nhanh về chính quyền hoặc xã hội. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23b-025 | thực dân (thuc_dan) | Người của một nước mạnh đến chiếm và cai trị đất nước khác để lấy của cải. Thực dân Pháp cai trị nước ta thời cận đại. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23b-028 | Nguyễn Ái Quốc's view of the Yên Bái plan (one source via search): omitted. | Nguyễn Ái Quốc's view of the Yên Bái plan (one source via search): omitted. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23b-029 | Casualties of 1 May 1930 and total casualties/arrests 1930–1931 (en.wikipedia: 1,300+ kil… | Casualties of 1 May 1930 and total casualties/arrests 1930–1931 (en.wikipedia: 1,300+ killed): omitted. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep23b-030 | Last cry "Việt Nam vạn tuế" at the execution (vi.wikipedia, unsourced; en.wikipedia "Viet… | Last cry "Việt Nam vạn tuế" at the execution (vi.wikipedia, unsourced; en.wikipedia "Viet Nam!"): omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep24 - Tháng Tám 1945 (Thời hiện đại; Tháng 8 – 2/9/1945)

#### [ep24-001] Checklist ep24: câu trích Tuyên ngôn chỉ một nguồn hiển thị đầy đủ; giờ 14:00 một ngu…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** câu trích Tuyên ngôn chỉ một nguồn hiển thị đầy đủ; giờ 14:00 một nguồn.
- **Nguồn:** docs/review-checklist.md:26
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:26`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-002] c24_crowd: Có bao nhiêu người dự lễ?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Các nguồn chép số người dự lễ ở Ba Đình khác nhau: có nguồn viết hàng nghìn người, có nguồn viết hàng chục vạn người. Vì vậy game chỉ nói là rất đông.
  > <sub>codex[6].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Declaration of independence of the DRV (en); vi.wikipedia.org
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep24_cachmang1945.json codex[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-003] Crowd size at Ba Đình ("thousands" vs "hàng chục vạn"): card kind "legend"; game says "ve…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Crowd size at Ba Đình ("thousands" vs "hàng chục vạn"): card kind "legend"; game says "very large crowd".
- **Nguồn:** docs/research/ep24_cachmang1945.md:14 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep24_cachmang1945.md:14`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-004] 30/8/1945: Vua Bảo Đại thoái vị

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 30/8/1945, lễ thoái vị của vua Bảo Đại diễn ra ở Ngọ Môn, Huế.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 30/8/1945. Ngày 30/8/1945, lễ thoái vị của vua Bảo Đại diễn ra ở Ngọ Môn, Huế.
- **Nguồn:** docs/research/ep24_cachmang1945.md (nhandan.vn; giaoduc.net.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=baodai_1945`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-005] 19/8/1945: Cách mạng tháng Tám thắng lợi ở Hà Nội

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 19/8/1945, nhân dân Hà Nội giành chính quyền. Tổng khởi nghĩa trong cả nước kéo dài khoảng 15 ngày (13-28/8/1945).
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 19/8/1945. Ngày 19/8/1945, nhân dân Hà Nội giành chính quyền. Tổng khởi nghĩa trong cả nước kéo dài khoảng 15 ngày (13-28/8/1945).
- **Nguồn:** docs/research/ep24_cachmang1945.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=hanoi_1945`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-006] 23/8/1945: Tổng khởi nghĩa ở Huế

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 23/8/1945, Cách mạng tháng Tám giành chính quyền ở Huế, sau Hà Nội (19/8).
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 23/8/1945. Ngày 23/8/1945, Cách mạng tháng Tám giành chính quyền ở Huế, sau Hà Nội (19/8).
- **Nguồn:** docs/research/ep24_cachmang1945.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=hue_1945`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-007] 25/8/1945: Tổng khởi nghĩa ở Sài Gòn và Nam Bộ

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 25/8/1945, Cách mạng tháng Tám giành chính quyền ở Sài Gòn và Nam Bộ.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 25/8/1945. Ngày 25/8/1945, Cách mạng tháng Tám giành chính quyền ở Sài Gòn và Nam Bộ.
- **Nguồn:** docs/research/ep24_cachmang1945.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=saigon_1945`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-008] 19/12/1946: Toàn quốc kháng chiến

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Tối 19/12/1946, tín hiệu kháng chiến toàn quốc được phát ra ở Hà Nội. Chủ tịch Hồ Chí Minh ra Lời kêu gọi toàn quốc kháng chiến; đài Tiếng nói Việt Nam phát lời kêu gọi vào sáng 20/12/1946.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 19/12/1946. Tối 19/12/1946, tín hiệu kháng chiến toàn quốc được phát ra ở Hà Nội. Chủ tịch Hồ Chí Minh ra Lời kêu gọi toàn quốc kháng chiến; đài Tiếng nói Việt Nam phát lời kêu gọi vào sáng 20/12/1946.
- **Nguồn:** docs/research/today.md (nhandan.vn; baohatinh.vn; baovanhoa.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Giờ chính xác (khoảng 20 giờ) chỉ có ở một nguồn nên không nêu. Chưa có thẻ Sử Ký riêng. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=toanquoc_1946`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-009] 6/1/1946: Tổng tuyển cử đầu tiên

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 6/1/1946, cả nước tổ chức Tổng tuyển cử đầu tiên để bầu Quốc hội của nước Việt Nam Dân chủ Cộng hòa.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 6/1/1946. Ngày 6/1/1946, cả nước tổ chức Tổng tuyển cử đầu tiên để bầu Quốc hội của nước Việt Nam Dân chủ Cộng hòa.
- **Nguồn:** docs/research/today.md (daibieunhandan.vn; nhandan.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Chưa có thẻ Sử Ký riêng trong game. Cần giáo viên đối chiếu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=tongtuyencu_1946`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-010] 2/9/1945: Tuyên ngôn Độc lập

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 2/9/1945, lúc 14 giờ, tại Quảng trường Ba Đình (Hà Nội), Chủ tịch Hồ Chí Minh đọc Tuyên ngôn Độc lập, khai sinh nước Việt Nam Dân chủ Cộng hòa.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 2/9/1945. Ngày 2/9/1945, lúc 14 giờ, tại Quảng trường Ba Đình (Hà Nội), Chủ tịch Hồ Chí Minh đọc Tuyên ngôn Độc lập, khai sinh nước Việt Nam Dân chủ Cộng hòa.
- **Nguồn:** docs/research/ep24_cachmang1945.md (nhandan.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Số người dự lễ được ghi khác nhau nên game không nêu số. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=tuyenngon_1945`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-011] Date of Bảo Đại's abdication edict (25 vs 28 Aug) vs ceremony 30 Aug: game uses the cerem…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Date of Bảo Đại's abdication edict (25 vs 28 Aug) vs ceremony 30 Aug: game uses the ceremony date and notes the difference.
- **Nguồn:** docs/research/ep24_cachmang1945.md:13 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep24_cachmang1945.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-012] The last full sentence of the Declaration: the two sources differ in tiny wording ("sự th…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** The last full sentence of the Declaration: the two sources differ in tiny wording ("sự thật"/"sự thực"; "tự do độc lập"/"tự do và độc lập"). Only the shared phrase "Nước Việt Nam có quyền hưởng tự do và độc lập" is quoted.
- **Nguồn:** docs/research/ep24_cachmang1945.md:15 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep24_cachmang1945.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep24-017] Fiction: Mai; the whirlwind level is a metaphor. No quotes are attributed to any historic…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: Mai; the whirlwind level is a metaphor. No quotes are attributed to any historical figure other than the verified Declaration lines.
- **Nguồn:** docs/research/ep24_cachmang1945.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep24_cachmang1945.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep24-013 | French declaration date (1789 vs 1791 in the Declaration's own text): year omitted for th… | French declaration date (1789 vs 1791 in the Declaration's own text): year omitted for the French document. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep24-014 | thoái vị (thoai_vi) | Vua tự rời bỏ ngôi. Ngày 30/8/1945, vua Bảo Đại làm lễ thoái vị ở Huế. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep24-015 | tổng khởi nghĩa (tong_khoi_nghia) | Cuộc khởi nghĩa nổ ra trên khắp cả nước. Tổng khởi nghĩa tháng 8/1945 giành chính quyền trong cả nước. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep24-016 | Role of foreign advisers in drafting (OSS claim in one source): omitted. | Role of foreign advisers in drafting (OSS claim in one source): omitted. | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep25 - Điện Biên Phủ 1954 (Thời hiện đại; 13/3 – 7/5/1954)

#### [ep25-001] c25_election: Tổng tuyển cử 1956

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Hiệp định dự kiến tổng tuyển cử vào tháng 7/1956. Cuộc tổng tuyển cử đó không diễn ra. Các bên và các nhà sử học giải thích lý do khác nhau, nên game chỉ nêu sự việc.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: 1954 Geneva Conference; jurist.org; alphahistory.com (Geneva Accords)
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep25_dienbienphu1954.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-002] Ngã rẽ lịch sử: dien_bien_phu_1954 (Đánh nhanh hay đánh chắc?)

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 9
- **Người chơi thấy (vi):**
  > Năm 1954, cuộc kháng chiến chống thực dân Pháp bước vào giai đoạn quyết định. Quân Pháp lập tập đoàn cứ điểm ở thung lũng Điện Biên. Đại tướng Võ Nguyên Giáp chỉ huy chiến dịch phía Việt Nam.
  > <sub>situation.vi</sub>
  > Bộ chỉ huy quyết định đổi cách đánh, từ đánh nhanh thắng nhanh sang đánh chắc tiến chắc. Bộ đội đào hào bao vây và kéo pháo vào các sườn núi.
  > <sub>did.vi</sub>
- **Nhận định cần kiểm:** Ghi chú rà soát của tác tử: Phương án A KHÔNG phải giả định mà là phương châm ban đầu theo thẻ c25_strategy, nên game không gắn nhãn "trò chơi nghĩ ra" cho A. Lý do đổi cách đánh các tư liệu không nêu; đã nói rõ. Tên chức vụ Đại tướng/Tổng tư lệnh nằm trong danh sách điểm cần kiểm (ep25). Câu "đánh nhanh giúp kết thúc sớm, bớt thời gian chịu khó khăn" ở A là suy luận chung của game, không phải lời sử.
- **Nguồn:** trích nguyên văn từ tập: /intro/0/text; /intro/1/text; /codex/2/body; /intro/2/text; /outro/0/text; /codex/5/body
- **Lý do gắn cờ:** Kịch bản "ngã rẽ" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `src/data/crossroads.json id=dien_bien_phu_1954`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-003] Why the 1956 elections did not take place: sides and historians differ; kind "legend", fa…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Why the 1956 elections did not take place: sides and historians differ; kind "legend", fact only.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep25_dienbienphu1954.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-004] Porter numbers (261,451 people vs "trips" counts; tonnage 20,000–25,000 t): only "hundred…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Porter numbers (261,451 people vs "trips" counts; tonnage 20,000–25,000 t): only "hundreds of thousands" and one attributed count used.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md:13 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25_dienbienphu1954.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-005] Checklist ep25: tên chức vụ "Đại tướng/Tổng tư lệnh"; Đồi A1 làm trùm là lựa chọn gam…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** tên chức vụ "Đại tướng/Tổng tư lệnh"; Đồi A1 làm trùm là lựa chọn gameplay.
- **Nguồn:** docs/review-checklist.md:27
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:27`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-006] Unsure for human check: Mường Thanh valley wording and 'Đại tướng' title (general knowled…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Unsure for human check: Mường Thanh valley wording and 'Đại tướng' title (general knowledge, not separately verified in the searches).
- **Nguồn:** docs/research/ep25_dienbienphu1954.md:19 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep25_dienbienphu1954.md:19`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-007] 7/5/1954: Chiến thắng Điện Biên Phủ

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 7/5/1954, các cứ điểm cuối cùng bị chiếm; tướng Đờ Cát-xtơ-ri và bộ chỉ huy bị bắt lúc 17 giờ 30. Chiến dịch kéo dài khoảng 55-56 ngày.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 7/5/1954. Ngày 7/5/1954, các cứ điểm cuối cùng bị chiếm; tướng Đờ Cát-xtơ-ri và bộ chỉ huy bị bắt lúc 17 giờ 30. Chiến dịch kéo dài khoảng 55-56 ngày.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md (vietnamplus.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Giờ cắm cờ trên đồi A1 ghi khác nhau giữa các nguồn nên không nêu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=dbp_end_1954`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-008] 13/3/1954: Mở màn chiến dịch Điện Biên Phủ

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 13/3/1954, chiến dịch Điện Biên Phủ bắt đầu. Tướng Võ Nguyên Giáp chỉ huy phía Việt Nam; tướng Đờ Cát-xtơ-ri chỉ huy phía Pháp.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 13/3/1954. Ngày 13/3/1954, chiến dịch Điện Biên Phủ bắt đầu. Tướng Võ Nguyên Giáp chỉ huy phía Việt Nam; tướng Đờ Cát-xtơ-ri chỉ huy phía Pháp.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=dbp_start_1954`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-009] 21/7/1954: Hội nghị Giơ-ne-vơ kết thúc

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 21/7/1954, Hội nghị Giơ-ne-vơ kết thúc. Pháp công nhận độc lập, chủ quyền, thống nhất và toàn vẹn lãnh thổ của Việt Nam; giới tuyến quân sự tạm thời đặt ở vĩ tuyến 17.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 21/7/1954. Ngày 21/7/1954, Hội nghị Giơ-ne-vơ kết thúc. Pháp công nhận độc lập, chủ quyền, thống nhất và toàn vẹn lãnh thổ của Việt Nam; giới tuyến quân sự tạm thời đặt ở vĩ tuyến 17.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Hiệp định được ký ngày 20/7, Tuyên bố cuối cùng ngày 21/7 (ngày trong sách giáo khoa). Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=geneva_end_1954`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-010] 26/4/1954: Hội nghị Giơ-ne-vơ khai mạc

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 26/4/1954, Hội nghị Giơ-ne-vơ bắt đầu; hội nghị kéo dài đến 21/7/1954.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 26/4/1954. Ngày 26/4/1954, Hội nghị Giơ-ne-vơ bắt đầu; hội nghị kéo dài đến 21/7/1954.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=geneva_open_1954`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-011] Exact signing date of the Geneva Accords: 20 July (agreement) vs 21 July (Final Declarati…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Exact signing date of the Geneva Accords: 20 July (agreement) vs 21 July (Final Declaration; textbook date). Both stated.
- **Nguồn:** docs/research/ep25_dienbienphu1954.md:11 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep25_dienbienphu1954.md:11`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-012] Bicycle load (up to 200 kg in one English source): stated with attribution "according to…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Bicycle load (up to 200 kg in one English source): stated with attribution "according to some sources".
- **Nguồn:** docs/research/ep25_dienbienphu1954.md:14 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25_dienbienphu1954.md:14`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25-021] Fiction: Hạnh and her lines; the level is a stylised game battle (no real-battle reconstr…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: Hạnh and her lines; the level is a stylised game battle (no real-battle reconstruction).
- **Nguồn:** docs/research/ep25_dienbienphu1954.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep25_dienbienphu1954.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep25-013 | Date of the strategy change (often given as late January 1954): not verified by two sourc… | Date of the strategy change (often given as late January 1954): not verified by two sources, omitted. | single,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-014 | cứ điểm (cu_diem) | Nơi đóng quân được xây chắc chắn để giữ. Quân Pháp lập tập đoàn cứ điểm ở thung lũng Điện Biên, gồm nhiều cứ điểm nối nhau. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-015 | giới tuyến (gioi_tuyen) | Đường chia đất thành hai bên. Giới tuyến quân sự tạm thời năm 1954 chạy dọc sông Bến Hải ở vĩ tuyến 17, không phải biên giới chính trị. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-016 | hiệp định (hiep_dinh) | Văn bản các bên ký để chấm dứt chiến tranh hoặc giải quyết một vấn đề lớn. Hiệp định Giơ-ne-vơ (7/1954) chấm dứt chiến sự. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-017 | tổng tuyển cử (tong_tuyen_cu) | Cuộc bầu cử chung cho cả nước. Ngày 25/4/1976, cả nước bầu Quốc hội chung. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-018 | vĩ tuyến (vi_tuyen) | Đường tưởng tượng chạy vòng quanh Trái Đất theo hướng đông tây, dùng để xác định vị trí. Vĩ tuyến 17 được chọn làm giới tuyến năm 1954. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-019 | Time the flag was raised on Hill A1 on 7 May (2:30 vs 4:00 am in different sources): omit… | Time the flag was raised on Hill A1 on 7 May (2:30 vs 4:00 am in different sources): omitted. | disputed,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25-020 | Casualty figures: omitted deliberately (single-source, and for a gentle tone). | Casualty figures: omitted deliberately (single-source, and for a gentle tone). | single,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep25b - Vĩ tuyến 17, Trường Sơn và Hiệp định Paris (Thời hiện đại; 1954 – 1973)

#### [ep25b-001] c25b_views: Tên gọi và cách nhìn khác nhau

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Ở Việt Nam, 12 ngày đêm tháng 12/1972 được gọi là chiến thắng 'Hà Nội – Điện Biên Phủ trên không'. Tài liệu Mỹ gọi là Chiến dịch Linebacker II, báo chí phương Tây hay gọi là 'Christmas bombing'. Các bên và các nhà sử học đánh giá khác nhau về ảnh hưởng của sự kiện này tới Hiệp định Paris, nên game chỉ nêu sự việc.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Operation Linebacker II; vietnamplus.vn (Significance of 'Dien Bien Phu in the air' term); english.vov.vn; nhandan.vn
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep25b_1954_1973.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-002] Human check requested: (1) wording of the four signatory parties' names and of "Hoa Kỳ /…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 9
- **Người chơi thấy (vi):**
  > Hai con số về máy bay B-52: Số máy bay B-52 bị bắn rơi trong 12 ngày đêm được ghi khác nhau. Phía Việt Nam công bố bắn rơi 81 máy bay, trong đó có 34 chiếc B-52. Phía Mỹ ghi nhận mất 15 chiếc B-52 (có tài liệu ghi 16). Trò chơi nêu cả hai con số và không chọn bên nào.
  > <sub>c25b_numbers (ep25b_1954_1973).body.vi</sub>
  > Bạch Mai và Khâm Thiên: Bệnh viện Bạch Mai bị trúng bom ngày 22/12/1972; các nguồn Việt Nam ghi 28 thầy thuốc và nhân viên thiệt mạng. Đêm 26/12, phố Khâm Thiên bị trúng bom; các nguồn ghi từ 278 đến 287 người dân thiệt mạng. Tổng số dân thường thiệt mạng được ghi khác nhau: 1.624 người (số liệu miền Bắc lúc đó, sách báo tiếng Anh hay dẫn) hoặc 2.368 người (một cuốn sách của Việt Nam). Hai nơi nay có đài tưởng niệm.
  > <sub>c25b_civilians (ep25b_1954_1973).body.vi</sub>
- **Nhận định cần kiểm:** Human check requested: (1) wording of the four signatory parties' names and of "Hoa Kỳ / Mỹ"; (2) the two casualty cards (`c25b_numbers`, `c25b_civilians`) and whether the level of detail suits the age group; (3) Hạnh's portrait shows a woman of about twenty while the trail scene is at least five years after 1954; (4) `tools/import_episodes.py` ORDER does not list `ep25b_1954_1973`, so `--apply` would append it after ep27 until ORDER is updated.
- **Nguồn:** docs/research/ep25b_1954_1973.md:33 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep25b_1954_1973.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-003] Whether the raids changed the final agreement: Vietnamese sources say the victory forced…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Tên gọi và cách nhìn khác nhau: Ở Việt Nam, 12 ngày đêm tháng 12/1972 được gọi là chiến thắng 'Hà Nội – Điện Biên Phủ trên không'. Tài liệu Mỹ gọi là Chiến dịch Linebacker II, báo chí phương Tây hay gọi là 'Christmas bombing'. Các bên và các nhà sử học đánh giá khác nhau về ảnh hưởng của sự kiện này tới Hiệp định Paris, nên game chỉ nêu sự việc.
  > <sub>c25b_views (ep25b_1954_1973).body.vi</sub>
- **Nhận định cần kiểm:** Whether the raids changed the final agreement: Vietnamese sources say the victory forced the US to sign; US accounts say the raids brought Hà Nội back to the table; historians differ (Porter, Asselin, Langguth as summarised on English Wikipedia). Card `c25b_views`, kind "legend", states only that views differ; the story gives the sequence of events without a cause.
- **Nguồn:** docs/research/ep25b_1954_1973.md:21 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:21`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-004] 19/5/1959: Đoàn 559 và đường Trường Sơn

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Ngày 19/5/1959 được lấy làm ngày truyền thống của Đoàn 559, đơn vị mở tuyến đường vận tải từ miền Bắc vào miền Nam dọc dãy Trường Sơn.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 19/5/1959. Ngày 19/5/1959 được lấy làm ngày truyền thống của Đoàn 559, đơn vị mở tuyến đường vận tải từ miền Bắc vào miền Nam dọc dãy Trường Sơn.
- **Nguồn:** docs/research/ep25b_1954_1973.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Nhãn legend: ngày mang tính quy ước hoặc còn tranh luận. Ghi chú trong dữ liệu: Còn tranh cãi: quyết định chính thức của Bộ Quốc phòng được một số nguồn ghi là 12/9/1959. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/today.json id=doan559_1959`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-005] Length of the Trường Sơn network: "more than 20,000 km" / 216 roads (nhandan.vn special,…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Length of the Trường Sơn network: "more than 20,000 km" / 216 roads (nhandan.vn special, baophapluat.vn) vs "nearly 17,000 km of motor roads" plus about 3,000 km of courier paths (other nhandan.vn articles); US estimates quoted on English Wikipedia are much lower and for earlier years (2,959 km of vehicle roads by end of 1967). Card says "about 17,000–20,000 km according to Vietnamese sources, depending on how it is counted".
- **Nguồn:** docs/research/ep25b_1954_1973.md:22 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:22`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-006] Founding date of Group 559: 19 May 1959 (task assigned; traditional day) vs 12 September…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Founding date of Group 559: 19 May 1959 (task assigned; traditional day) vs 12 September 1959 (formal Ministry of Defence decision; English Wikipedia: Ho Chi Minh trail says "September 1959"). Episode uses 19 May 1959.
- **Nguồn:** docs/research/ep25b_1954_1973.md:23 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:23`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-007] Britannica pages and US Air Force pages could not be opened directly (HTTP 403 / DNS erro…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Britannica pages and US Air Force pages could not be opened directly (HTTP 403 / DNS error); their content was read only through search-result summaries. No official textbook (SGK) page was opened directly; textbook-level facts come from chinhphu.vn, nhandan.vn and baochinhphu.vn.
- **Nguồn:** docs/research/ep25b_1954_1973.md:31 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:31`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-008] Checklist ep25b: số B-52 bị bắn rơi (34 theo phía Việt Nam / 15 theo phía Mỹ) — đã ghi…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** số B-52 bị bắn rơi (34 theo phía Việt Nam / 15 theo phía Mỹ) — đã ghi cả hai; nhân vật "Hạnh dân công" là hư cấu.
- **Nguồn:** docs/review-checklist.md:35
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-009] B-52s shot down, December 1972. Viet Nam: 81 aircraft including 34 B-52s (and 5 F-111s) –…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Hai con số về máy bay B-52: Số máy bay B-52 bị bắn rơi trong 12 ngày đêm được ghi khác nhau. Phía Việt Nam công bố bắn rơi 81 máy bay, trong đó có 34 chiếc B-52. Phía Mỹ ghi nhận mất 15 chiếc B-52 (có tài liệu ghi 16). Trò chơi nêu cả hai con số và không chọn bên nào.
  > <sub>c25b_numbers (ep25b_1954_1973).body.vi</sub>
- **Nhận định cần kiểm:** B-52s shot down, December 1972. Viet Nam: 81 aircraft including 34 B-52s (and 5 F-111s) – baochinhphu.vn, lsvn.vn, baolaocai.vn, vi.wikipedia. United States: 15 B-52s – US Air Force fact sheet (nationalmuseum.af.mil, read through search results only; the page itself returned HTTP 403) and Marshall Michel's count quoted on English Wikipedia; the lead of English Wikipedia and vi.wikipedia say the US "acknowledged 16"; English Wikipedia also notes earlier US statements of 17 (press) and 13 (Congress) and an outside estimate of 22–27. Card `c25b_numbers` states 34 (Viet Nam) and 15, "some documents say 16" (US). The quiz never asks for the number.
- **Nguồn:** docs/research/ep25b_1954_1973.md:15 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-010] Civilian deaths, 12 days. English-language sources quoting North Vietnamese official figu…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Bạch Mai và Khâm Thiên: Bệnh viện Bạch Mai bị trúng bom ngày 22/12/1972; các nguồn Việt Nam ghi 28 thầy thuốc và nhân viên thiệt mạng. Đêm 26/12, phố Khâm Thiên bị trúng bom; các nguồn ghi từ 278 đến 287 người dân thiệt mạng. Tổng số dân thường thiệt mạng được ghi khác nhau: 1.624 người (số liệu miền Bắc lúc đó, sách báo tiếng Anh hay dẫn) hoặc 2.368 người (một cuốn sách của Việt Nam). Hai nơi nay có đài tưởng niệm.
  > <sub>c25b_civilians (ep25b_1954_1973).body.vi</sub>
- **Nhận định cần kiểm:** Civilian deaths, 12 days. English-language sources quoting North Vietnamese official figures: 1,624 killed (Hà Nội 1,318 or 1,328, Hải Phòng 306 – the sub-totals do not add up exactly on English Wikipedia). A Vietnamese People's Army Publishing House book quoted by both Wikipedias: 2,368 killed, 1,355 injured. Card `c25b_civilians` gives both totals with attribution.
- **Nguồn:** docs/research/ep25b_1954_1973.md:17 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-011] Population movements across the 17th parallel in 1954–55 and the reasons the 1956 electio…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Tổng tuyển cử 1956: Hiệp định dự kiến tổng tuyển cử vào tháng 7/1956. Cuộc tổng tuyển cử đó không diễn ra. Các bên và các nhà sử học giải thích lý do khác nhau, nên game chỉ nêu sự việc.
  > <sub>c25_election (ep25_dienbienphu1954).body.vi</sub>
- **Nhận định cần kiểm:** Population movements across the 17th parallel in 1954–55 and the reasons the 1956 elections were not held: omitted here (see card c25_election in ep25).
- **Nguồn:** docs/research/ep25b_1954_1973.md:30 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:30`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-012] 29/12/1972: Kết thúc 12 ngày đêm 1972

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 29/12/1972 là ngày cuối của "12 ngày đêm" theo sử Việt Nam. Tên gọi của trận này là "Hà Nội - Điện Biên Phủ trên không".
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 29/12/1972. Ngày 29/12/1972 là ngày cuối của "12 ngày đêm" theo sử Việt Nam. Tên gọi của trận này là "Hà Nội - Điện Biên Phủ trên không".
- **Nguồn:** docs/research/ep25b_1954_1973.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Một số nguồn tiếng Anh ghi Mỹ ngừng ném bom phía bắc vĩ tuyến 20 vào ngày 30/12. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=b52_end_1972`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-013] 18/12/1972: Bắt đầu 12 ngày đêm 1972

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 18/12/1972, máy bay B-52 Mỹ bắt đầu ném bom Hà Nội, Hải Phòng và nhiều nơi khác. Đợt này được gọi là "12 ngày đêm" (18-29/12/1972).
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 18/12/1972. Ngày 18/12/1972, máy bay B-52 Mỹ bắt đầu ném bom Hà Nội, Hải Phòng và nhiều nơi khác. Đợt này được gọi là "12 ngày đêm" (18-29/12/1972).
- **Nguồn:** docs/research/ep25b_1954_1973.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=b52_start_1972`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-014] 8/3/1965: Lính Mỹ đổ bộ Đà Nẵng

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 8/3/1965, khoảng 3.500 lính thủy đánh bộ Mỹ đổ bộ lên Đà Nẵng.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 8/3/1965. Ngày 8/3/1965, khoảng 3.500 lính thủy đánh bộ Mỹ đổ bộ lên Đà Nẵng.
- **Nguồn:** docs/research/ep25b_1954_1973.md (Britannica)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Chưa có thẻ Sử Ký riêng. Cần giáo viên đối chiếu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=danang_1965`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-015] 27/1/1973: Hiệp định Pa-ri

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 27/1/1973, Hiệp định chấm dứt chiến tranh, lập lại hòa bình ở Việt Nam được ký tại Pa-ri.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 27/1/1973. Ngày 27/1/1973, Hiệp định chấm dứt chiến tranh, lập lại hòa bình ở Việt Nam được ký tại Pa-ri.
- **Nguồn:** docs/research/ep25b_1954_1973.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=paris_1973`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-016] Bạch Mai Hospital (22 December): 28 doctors, nurses and staff killed (nhandan.vn, English…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Bạch Mai Hospital (22 December): 28 doctors, nurses and staff killed (nhandan.vn, English Wikipedia: Bạch Mai Hospital, memorial stele); English Wikipedia: Operation Linebacker II says 30 staff and one patient in one passage and 28 in another; number of patients killed unconfirmed. Card gives 28 "according to Vietnamese sources". The US military's stated reason for the damage (that the hospital area held anti-aircraft positions / lay next to Bạch Mai airfield) is disputed by Vietnamese sources and is not stated in the episode.
- **Nguồn:** docs/research/ep25b_1954_1973.md:19 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:19`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-017] Khâm Thiên (night of 26 December): 287 killed (VOV, Đại Đoàn Kết, annual commemoration),…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Khâm Thiên (night of 26 December): 287 killed (VOV, Đại Đoàn Kết, annual commemoration), 283 (nhandan.vn special), 278 (English Wikipedia citing Vietnamese sources). Card says "278 to 287".
- **Nguồn:** docs/research/ep25b_1954_1973.md:18 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-018] End date: "12 days and nights" 18–29 December (Vietnamese sources, English Wikipedia); US…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** End date: "12 days and nights" 18–29 December (Vietnamese sources, English Wikipedia); US bombing north of the 20th parallel was halted on 30 December (English Wikipedia; vi.wikipedia infobox "18–30/12"). Episode uses 18–29 December only.
- **Nguồn:** docs/research/ep25b_1954_1973.md:20 (mục: Where Vietnamese and US / English-language sources differ (both given…)
- **Lý do gắn cờ:** Nằm trong mục "Where Vietnamese and US / English-language sources differ (both given…" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:20`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep25b-021] Fiction: Hạnh (reused from ep25, imagined some years later as a porter on the Trường Sơn…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: Hạnh (reused from ep25, imagined some years later as a porter on the Trường Sơn route) and her lines; the convoy, the rockslides and the forest flood in the level are a game metaphor for keeping the road open, not a real battle. No real person is quoted.
- **Nguồn:** docs/research/ep25b_1954_1973.md:32 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep25b_1954_1973.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep25b-019 | Fuel pipeline length (1,400 / 5,000 / 14,000 km in different sources): omitted. | Fuel pipeline length (1,400 / 5,000 / 14,000 km in different sources): omitted. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25b-020 | Number of Paris sessions (201 public sessions; 45 private meetings vs 24 secret meetings)… | Number of Paris sessions (201 public sessions; 45 private meetings vs 24 secret meetings): omitted. | disputed,number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25b-022 | Casualties of soldiers on either side, prisoners of war, Nobel Peace Prize 1973 (Lê Đức T… | Casualties of soldiers on either side, prisoners of war, Nobel Peace Prize 1973 (Lê Đức Thọ declined): omitted to keep the episode short and gentle. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25b-023 | Who shot down B-52s: Vietnamese sources credit two B-52s to MiG-21 pilots (incl. Phạm Tuâ… | Who shot down B-52s: Vietnamese sources credit two B-52s to MiG-21 pilots (incl. Phạm Tuân, 27 December); US records attribute all B-52 losses to missiles. Omitted from the episode. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep25b-024 | Tonnage of bombs on the trail and on Hà Nội, number of sorties, number of missiles fired:… | Tonnage of bombs on the trail and on Hà Nội, number of sorties, number of missiles fired: omitted. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep26 - Mùa xuân 1975 và thống nhất (Thời hiện đại; 1975 – 1976)

#### [ep26-001] c26_perspectives: Cách gọi và cách nhìn ngày 30/4

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):**
  > Ở Việt Nam, 30/4 là Ngày Giải phóng miền Nam, thống nhất đất nước. Tài liệu nước ngoài thường gọi là Fall of Saigon. Nhiều người có cảm xúc và cách nhìn khác nhau về ngày này.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** Wikipedia: Fall of Saigon; Britannica: Fall of Saigon; baotanglichsu.vn
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep26_thongnhat1975.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-002] Checklist ep26: giọng trung lập quanh "Tổng thống Dương Văn Minh" và tên gọi 30/4 — c…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Số / mốc, Cần người kiểm, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** giọng trung lập quanh "Tổng thống Dương Văn Minh" và tên gọi 30/4 — cần người đọc duyệt.
- **Nguồn:** docs/review-checklist.md:28
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Có con số / mốc ngày dễ sai. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:28`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-003] Perspectives on 30 April (Liberation/Reunification Day in Việt Nam vs "Fall of Saigon" ab…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Perspectives on 30 April (Liberation/Reunification Day in Việt Nam vs "Fall of Saigon" abroad; differing personal feelings): neutral card, kind "legend".
- **Nguồn:** docs/research/ep26_thongnhat1975.md:12 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/ep26_thongnhat1975.md:12`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-004] Human check requested: use of the title "Tổng thống" for Dương Văn Minh (as stated in the…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Human check requested: use of the title "Tổng thống" for Dương Văn Minh (as stated in the sources found) and the overall neutral wording.
- **Nguồn:** docs/research/ep26_thongnhat1975.md:16 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep26_thongnhat1975.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-005] 30/4/1975: Ngày 30 tháng 4 năm 1975

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Trưa 30/4/1975, Tổng thống Dương Văn Minh tuyên bố đầu hàng; chiến tranh kết thúc. Ở Việt Nam đây là Ngày Thống nhất (Giải phóng miền Nam), còn nhiều nơi ở nước ngoài gọi là "Sài Gòn sụp đổ".
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 30/4/1975. Trưa 30/4/1975, Tổng thống Dương Văn Minh tuyên bố đầu hàng; chiến tranh kết thúc. Ở Việt Nam đây là Ngày Thống nhất (Giải phóng miền Nam), còn nhiều nơi ở nước ngoài gọi là "Sài Gòn sụp đổ".
- **Nguồn:** docs/research/ep26_thongnhat1975.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Ghi chú trong dữ liệu: Mỗi người có cảm nhận khác nhau về ngày này; game giữ trung lập. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=apr30_1975`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-006] 10/3/1975: Trận Buôn Ma Thuột mở màn

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 10/3/1975, trận đánh Buôn Ma Thuột bắt đầu trong chiến dịch Tây Nguyên (4-24/3/1975).
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 10/3/1975. Ngày 10/3/1975, trận đánh Buôn Ma Thuột bắt đầu trong chiến dịch Tây Nguyên (4-24/3/1975).
- **Nguồn:** docs/research/ep26_thongnhat1975.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=buonmathuot_1975`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-007] 25/4/1976: Tổng tuyển cử cả nước 1976

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 25/4/1976, cả nước thống nhất bầu Quốc hội chung.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 25/4/1976. Ngày 25/4/1976, cả nước thống nhất bầu Quốc hội chung.
- **Nguồn:** docs/research/ep26_thongnhat1975.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=election_1976`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-008] 14/4/1975: Đặt tên Chiến dịch Hồ Chí Minh

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 14/4/1975, chiến dịch giải phóng Sài Gòn được đặt tên là Chiến dịch Hồ Chí Minh.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 14/4/1975. Ngày 14/4/1975, chiến dịch giải phóng Sài Gòn được đặt tên là Chiến dịch Hồ Chí Minh.
- **Nguồn:** docs/research/ep26_thongnhat1975.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=hcm_name_1975`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-009] 26/4/1975: Chiến dịch Hồ Chí Minh nổ súng

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Lúc 17 giờ ngày 26/4/1975, Chiến dịch Hồ Chí Minh bắt đầu. Chiến dịch kết thúc ngày 30/4/1975.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 26/4/1975. Lúc 17 giờ ngày 26/4/1975, Chiến dịch Hồ Chí Minh bắt đầu. Chiến dịch kết thúc ngày 30/4/1975.
- **Nguồn:** docs/research/ep26_thongnhat1975.md
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=hcm_start_1975`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-010] 2/7/1976: Nước Cộng hòa Xã hội Chủ nghĩa Việt Nam

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 2/7/1976, Quốc hội đặt tên nước là Cộng hòa Xã hội Chủ nghĩa Việt Nam, thủ đô Hà Nội, quốc kỳ cờ đỏ sao vàng, quốc ca Tiến quân ca; Sài Gòn - Gia Định được đổi tên thành Thành phố Hồ Chí Minh.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 2/7/1976. Ngày 2/7/1976, Quốc hội đặt tên nước là Cộng hòa Xã hội Chủ nghĩa Việt Nam, thủ đô Hà Nội, quốc kỳ cờ đỏ sao vàng, quốc ca Tiến quân ca; Sài Gòn - Gia Định được đổi tên thành Thành phố Hồ Chí Minh.
- **Nguồn:** docs/research/ep26_thongnhat1975.md (chinhphu.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=reunify_1976`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-011] Time of surrender broadcast (11:30 vs 11:45): both noted on the card; the story says "mid…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Time of surrender broadcast (11:30 vs 11:45): both noted on the card; the story says "midday".
- **Nguồn:** docs/research/ep26_thongnhat1975.md:10 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep26_thongnhat1975.md:10`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-012] "Rename" vs "name" for Hồ Chí Minh City (one researcher's remark): noted on the card.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** "Rename" vs "name" for Hồ Chí Minh City (one researcher's remark): noted on the card.
- **Nguồn:** docs/research/ep26_thongnhat1975.md:13 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep26_thongnhat1975.md:13`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-013] Casualty figures, causes of the war, foreign involvement and the 1973 Paris Agreement wer…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Casualty figures, causes of the war, foreign involvement and the 1973 Paris Agreement were deliberately left out (brief, neutral episode; not cross-checked here).
- **Nguồn:** docs/research/ep26_thongnhat1975.md:14 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep26_thongnhat1975.md:14`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep26-015] Fiction: Hòa; the bridge/landslide level is a metaphor.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: Hòa; the bridge/landslide level is a metaphor.
- **Nguồn:** docs/research/ep26_thongnhat1975.md:15 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep26_thongnhat1975.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep26-014 | hiệp thương (hiep_thuong) | Cuộc họp để các bên bàn bạc và thỏa thuận với nhau. Hội nghị hiệp thương chính trị năm 1975 ở Sài Gòn quyết định tổ chức tổng tuyển cử chung. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep26-016 | Date Buôn Ma Thuột was captured (one English source says 18 March): omitted; only the 10… | Date Buôn Ma Thuột was captured (one English source says 18 March): omitted; only the 10 March start is stated. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### ep27 - Đổi Mới 1986 (Thời hiện đại; 1986 – 2007)

#### [ep27-001] c27_debate: Đổi Mới bắt đầu từ đâu?

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Một nguồn, Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 13
- **Người chơi thấy (vi):**
  > Một số nhà nghiên cứu cho rằng Đổi Mới là kết quả của quá trình tìm tòi, thử nghiệm trước năm 1986 chứ không chỉ một quyết định tại Đại hội VI. Các nhà nghiên cứu cũng đánh giá khác nhau về kết quả và thách thức.
  > <sub>codex[8].body.vi</sub>
- **Nhận định cần kiểm:** Thẻ khẳng định đúng như chữ ở trên và gắn nhãn "legend". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.
- **Nguồn:** ipus.snu.ac.kr (Viet Hanh Ho); The Diplomat (The Myth of Doi Moi); resolve.cambridge.org
- **Lý do gắn cờ:** Thẻ Codex gắn nhãn "legend" trong dữ liệu tập (episode đang ở trạng thái draft). Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/episodes/ep27_doimoi1986.json codex[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-002] Origins of Đổi Mới (earlier local experiments vs a single 1986 decision): card kind "lege…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Cần người kiểm, Nháp AI  |  **Điểm:** 12
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Origins of Đổi Mới (earlier local experiments vs a single 1986 decision): card kind "legend", wording hedged ("some researchers argue"). Please have a human check this wording against a stronger academic source if it is kept.
- **Nguồn:** docs/research/ep27_doimoi1986.md:15 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/ep27_doimoi1986.md:15`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-003] Checklist ep27: thẻ "Đổi Mới bắt đầu từ đâu?" chỉ từ tóm tắt học thuật; chưa có phần…

- **Nhãn:** điểm yếu nguồn (tự báo)  |  **Rủi ro (heuristic):** Một nguồn, Cần người kiểm, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** thẻ "Đổi Mới bắt đầu từ đâu?" chỉ từ tóm tắt học thuật; chưa có phần đời sống hằng ngày.
- **Nguồn:** docs/review-checklist.md:29
- **Lý do gắn cờ:** Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/review-checklist.md:29`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-004] 28/7/1995: Việt Nam gia nhập ASEAN

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 28/7/1995, Việt Nam trở thành thành viên thứ bảy của ASEAN.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 28/7/1995. Ngày 28/7/1995, Việt Nam trở thành thành viên thứ bảy của ASEAN.
- **Nguồn:** docs/research/ep27_doimoi1986.md (asean.org)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=asean_1995`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-005] 29/12/1987: Luật Đầu tư nước ngoài

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 29/12/1987, Quốc hội thông qua Luật Đầu tư nước ngoài, bộ luật đầu tiên về việc này của Việt Nam.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 29/12/1987. Ngày 29/12/1987, Quốc hội thông qua Luật Đầu tư nước ngoài, bộ luật đầu tiên về việc này của Việt Nam.
- **Nguồn:** docs/research/ep27_doimoi1986.md (nvsk.vnanet.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=fdi_1987`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-006] 5/4/1988: Nghị quyết 10 (Khoán 10)

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 5/4/1988, Nghị quyết 10 coi hộ nông dân là đơn vị kinh tế tự chủ và giao đất lâu dài cho nông dân.
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 5/4/1988. Ngày 5/4/1988, Nghị quyết 10 coi hộ nông dân là đơn vị kinh tế tự chủ và giao đất lâu dài cho nông dân.
- **Nguồn:** docs/research/ep27_doimoi1986.md (nvsk.vnanet.vn)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=khoan10_1988`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-007] 11/1/2007: Việt Nam gia nhập WTO

- **Nhãn:** true  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Ngày 11/1/2007, Việt Nam trở thành thành viên thứ 150 của Tổ chức Thương mại Thế giới (WTO).
  > <sub>text.vi</sub>
- **Nhận định cần kiểm:** Ngày 11/1/2007. Ngày 11/1/2007, Việt Nam trở thành thành viên thứ 150 của Tổ chức Thương mại Thế giới (WTO).
- **Nguồn:** docs/research/ep27_doimoi1986.md (wto.org)
- **Lý do gắn cờ:** Mục "Hôm nay trong lịch sử" do AI soạn (check:true); chỉ dùng dương lịch. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/today.json id=wto_2007`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-008] Rice export volume (1.2 vs 1.4 million t): "over one million tonnes".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Rice export volume (1.2 vs 1.4 million t): "over one million tonnes".
- **Nguồn:** docs/research/ep27_doimoi1986.md:14 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/ep27_doimoi1986.md:14`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-009] Daily-life details (e.g. ration coupons/tem phiếu, end of subsidy era, exact living-stand…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Một nguồn, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Daily-life details (e.g. ration coupons/tem phiếu, end of subsidy era, exact living-standard statistics): searched but NOT verified, so omitted. The episode uses only: multi-sector economy, private business permitted, foreign investment, farm households, enough food and rice exports, ASEAN/WTO membership.
- **Nguồn:** docs/research/ep27_doimoi1986.md:16 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập.
- **Vị trí:** `docs/research/ep27_doimoi1986.md:16`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-010] US normalisation date within 1995 (July): only the year is stated.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** US normalisation date within 1995 (July): only the year is stated.
- **Nguồn:** docs/research/ep27_doimoi1986.md:17 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/ep27_doimoi1986.md:17`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [ep27-012] Fiction: Mùa; storms/floods are a metaphor for challenges (the blurb says so).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Fiction: Mùa; storms/floods are a metaphor for challenges (the blurb says so).
- **Nguồn:** docs/research/ep27_doimoi1986.md:18 (mục: Disputed / uncertain (omitted or labelled))
- **Lý do gắn cờ:** Nằm trong mục "Disputed / uncertain (omitted or labelled)" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/ep27_doimoi1986.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| ep27-011 | Đổi Mới (doi_moi) | Công cuộc đổi mới kinh tế mở đầu từ Đại hội VI của Đảng (12/1986), gồm kinh tế nhiều thành phần, đầu tư nước ngoài và khoán hộ nông dân. | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| ep27-013 | Inflation figures: omitted; only "very high". | Inflation figures: omitted; only "very high". | ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### Dữ liệu chung - So sánh hai sự kiện (compare.json, tactics_codex.json)

#### [cmp-001] ep11 so với ep13

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Cả hai cuộc chiến có hạm đội địch tiến vào sông Bạch Đằng và đều kết thúc với việc quân xâm lược rút lui.
  > <sub>same[0].vi</sub>
  > 938: Ngô Quyền chống Nam Hán. 981: Lê Hoàn chống nhà Tống.
  > <sub>diff[0].vi</sub>
  > Sử sách ghi rõ việc cắm cọc ngầm năm 938. Việc dùng cọc năm 981 các sử cũ không chép rõ và còn tranh luận.
  > <sub>diff[1].vi</sub>
  > Năm 981 quân Tống đi hai đường, thủy và bộ; có sách nhắc Chi Lăng, nhưng nơi quyết định còn tranh luận.
  > <sub>diff[2].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c938_stakes, c938_tide, c13_routes, c13_bach_dang, c13_chi_lang, c13_stakes_disputed, c13_aftermath
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep11_bachdang938 / ep13_lehoan981`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-002] ep13 so với ep15

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Cả hai lần Đại Cồ Việt / Đại Việt đều chống quân Tống và quân Tống đều rút về.
  > <sub>same[0].vi</sub>
  > Cả hai cuộc chiến đều kết thúc khi quân Tống rút về (981: Lê Hoàn xin giao hảo trở lại; 1077: hai bên giảng hòa).
  > <sub>same[1].vi</sub>
  > 981: Lê Hoàn (nhà Tiền Lê) chống quân Tống do Hầu Nhân Bảo chỉ huy. 1075-1077: Lý Thường Kiệt (nhà Lý) chống quân do Quách Quỳ chỉ huy.
  > <sub>diff[0].vi</sub>
  > Năm 1075-1076 nhà Lý đánh trước sang đất Tống (Khâm, Liêm, Ung Châu); năm 981 quân Tống tiến vào hai đường thủy và bộ.
  > <sub>diff[1].vi</sub>
  > Năm 981 Hầu Nhân Bảo bị giết; năm 1077 Quách Quỳ nhận giảng hòa rồi rút quân.
  > <sub>diff[2].vi</sub>
  > Năm 1077 có phòng tuyến sông Như Nguyệt; năm 981 nơi diễn ra trận quyết định còn tranh luận.
  > <sub>diff[3].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c13_song_plan, c13_routes, c13_hau_nhan_bao, c13_aftermath, c15_tien_phat, c15_ung_chau, c15_crossing, c15_counter
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep13_lehoan981 / ep15_lythuongkiet1077`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-003] ep15 so với ep16

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Cả hai lần Đại Việt đều chống một đế quốc lớn ở phương Bắc và không bị chiếm.
  > <sub>same[0].vi</sub>
  > Cả hai gắn với một văn bản nổi tiếng: bài thơ Nam quốc sơn hà (tác giả còn tranh luận) và Hịch tướng sĩ của Trần Quốc Tuấn.
  > <sub>same[1].vi</sub>
  > 1075-1077: nhà Lý chống quân Tống. 1258-1285: nhà Trần chống quân Mông - Nguyên (còn lần thứ ba năm 1288).
  > <sub>diff[0].vi</sub>
  > Nhà Lý tiến công trước, rồi giữ một phòng tuyến sông. Nhà Trần họp hội nghị Diên Hồng hỏi ý các bô lão, rồi phản công qua nhiều trận (Tây Kết, Hàm Tử, Chương Dương).
  > <sub>diff[1].vi</sub>
  > Năm 1077 hai bên giảng hòa; năm 1285 quân Nguyên thiếu lương, bị phản công và phải rút.
  > <sub>diff[2].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c15_ly_thuong_kiet, c15_tien_phat, c15_line, c15_counter, c16_dien_hong, c16_1285, c16_chuong_duong, c16_after
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep15_lythuongkiet1077 / ep16_diephong_mongnguyen`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-004] tactics_codex.json cat_tiep_te

- **Nhãn:** -  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Cắt đường tiếp tế
  > <sub>name.vi</sub>
  > Đánh vào đoàn thuyền chở lương của địch để quân địch ở xa thiếu tiếp tế.
  > <sub>def.vi</sub>
  > Trần Khánh Dư đánh tan đoàn thuyền lương của Trương Văn Hổ ở Vân Đồn.
  > <sub>uses[0].note.vi</sub>
  > Đầu 1288
  > <sub>example.year.vi</sub>
  > Trần Khánh Dư chặn đánh đoàn thuyền lương của Trương Văn Hổ ở Vân Đồn, vùng biển Quảng Ninh. Đoàn thuyền bị đánh tan và phải quay về, khiến quân Nguyên ở Thăng Long thiếu tiếp tế. Số lương bị mất được các sách ghi khác nhau.
  > <sub>example.text.vi</sub>
  > Không dùng số lượng lương, vì các sách ghi khác nhau.
  > <sub>caveat.vi</sub>
- **Nhận định cần kiểm:** Cắt đường tiếp tế Đánh vào đoàn thuyền chở lương của địch để quân địch ở xa thiếu tiếp tế. Trần Khánh Dư đánh tan đoàn thuyền lương của Trương Văn Hổ ở Vân Đồn. Đầu 1288 Trần Khánh Dư chặn đánh đoàn thuyền lương của Trương Văn Hổ ở Vân Đồn, vùng biển Quảng Ninh. Đoàn thuyền bị đánh tan và phải quay…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[1]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-005] tactics_codex.json coc_ngam

- **Nhãn:** -  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Cọc ngầm theo thủy triều
  > <sub>name.vi</sub>
  > Đóng cọc nhọn xuống lòng sông, giấu dưới nước lúc triều lên. Nhử thuyền địch đi qua, đợi triều rút thì thuyền mắc cọc.
  > <sub>def.vi</sub>
  > Sử sách chép Ngô Quyền dùng thủy triều và cọc. Bãi cọc của năm 938 chưa được xác nhận chắc chắn.
  > <sub>uses[0].note.vi</sub>
  > Có cả sử sách lẫn bãi cọc khai quật ở Yên Giang, Vạn Muối, Má Ngựa.
  > <sub>uses[1].note.vi</sub>
  > Một số bài viết nói Lê Hoàn dùng lại cọc ngầm năm 981, nhưng sử cũ không chép rõ và còn tranh luận.
  > <sub>uses[2].note.vi</sub>
  > 9/4/1288
  > <sub>example.year.vi</sub>
- **Nhận định cần kiểm:** Cọc ngầm theo thủy triều Đóng cọc nhọn xuống lòng sông, giấu dưới nước lúc triều lên. Nhử thuyền địch đi qua, đợi triều rút thì thuyền mắc cọc. Sử sách chép Ngô Quyền dùng thủy triều và cọc. Bãi cọc của năm 938 chưa được xác nhận chắc chắn. Có cả sử sách lẫn bãi cọc khai quật ở Yên Giang, Vạn Muối,…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[2]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-006] tactics_codex.json phuc_kich

- **Nhãn:** -  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Phục kích ở nơi hiểm yếu
  > <sub>name.vi</sub>
  > Nấp kín để bất ngờ đánh khi địch đi qua, chọn nơi địa hình khó như ải, đầm lầy hay khúc sông.
  > <sub>def.vi</sub>
  > Tốt Động – Chúc Động (1426) và Chi Lăng – Xương Giang (1427) đều dùng phục kích.
  > <sub>uses[0].note.vi</sub>
  > Rạch Gầm – Xoài Mút (đầu 1785): thủy binh ẩn ở hai nhánh sông lao ra chặn đầu và đuôi hạm đội Xiêm.
  > <sub>uses[1].note.vi</sub>
  > Sử cũ nhắc trận phục kích ở Chi Lăng năm 981, nhưng địa điểm chính xác còn tranh luận.
  > <sub>uses[2].note.vi</sub>
  > Cuối 1427
  > <sub>example.year.vi</sub>
- **Nhận định cần kiểm:** Phục kích ở nơi hiểm yếu Nấp kín để bất ngờ đánh khi địch đi qua, chọn nơi địa hình khó như ải, đầm lầy hay khúc sông. Tốt Động – Chúc Động (1426) và Chi Lăng – Xương Giang (1427) đều dùng phục kích. Rạch Gầm – Xoài Mút (đầu 1785): thủy binh ẩn ở hai nhánh sông lao ra chặn đầu và đuôi hạm đội Xiêm.…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[3]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-007] tactics_codex.json tien_phat

- **Nhãn:** -  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Tiên phát chế nhân (đánh trước chặn mũi nhọn)
  > <sub>name.vi</sub>
  > Ra tay trước để chế ngự đối phương: ngồi yên chờ giặc đến không bằng đánh trước để chặn mũi nhọn của chúng. Đó là cách phòng thủ chủ động.
  > <sub>def.vi</sub>
  > Lý Thường Kiệt chủ động đánh các châu Khâm, Liêm, Ung của nhà Tống (1075–1076).
  > <sub>uses[0].note.vi</sub>
  > Cuối 1075 – đầu 1076
  > <sub>example.year.vi</sub>
  > Quân ta đánh các châu Khâm, Liêm rồi vây Ung Châu. Thành bị vây hơn bốn mươi ngày (thường nói là 42 ngày) rồi thất thủ đầu năm 1076. Quân ta rút về nước. Số quân và ngày tháng chính xác khác nhau giữa các sách.
  > <sub>example.text.vi</sub>
  > Số quân và ngày tháng chính xác khác nhau giữa các sách.
  > <sub>caveat.vi</sub>
- **Nhận định cần kiểm:** Tiên phát chế nhân (đánh trước chặn mũi nhọn) Ra tay trước để chế ngự đối phương: ngồi yên chờ giặc đến không bằng đánh trước để chặn mũi nhọn của chúng. Đó là cách phòng thủ chủ động. Lý Thường Kiệt chủ động đánh các châu Khâm, Liêm, Ung của nhà Tống (1075–1076). Cuối 1075 – đầu 1076 Quân ta đánh…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[7]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-008] tactics_codex.json phong_tuyen

- **Nhãn:** -  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Lập phòng tuyến chặn sông
  > <sub>name.vi</sub>
  > Dựng hàng công sự và đặt quân dọc một tuyến, như một khúc sông, để chặn địch tiến.
  > <sub>def.vi</sub>
  > Phòng tuyến sông Như Nguyệt (nay là sông Cầu) với lũy đất và hàng rào tre dọc bờ nam.
  > <sub>uses[0].note.vi</sub>
  > Đầu 1077
  > <sub>example.year.vi</sub>
  > Quân Tống do Quách Quỳ chỉ huy đến bờ bắc sông Như Nguyệt. Lý Thường Kiệt cho dựng phòng tuyến dọc bờ nam với lũy đất và hàng rào tre, cho thuyền tuần phòng trên sông. Về sau hai bên giảng hòa và quân Tống rút về.
  > <sub>example.text.vi</sub>
  > Có sách coi kết quả của trận là chưa phân thắng bại rõ rệt. Bài thơ Nam quốc sơn hà gắn với trận này nhưng tác giả còn tranh luận.
  > <sub>caveat.vi</sub>
- **Nhận định cần kiểm:** Lập phòng tuyến chặn sông Dựng hàng công sự và đặt quân dọc một tuyến, như một khúc sông, để chặn địch tiến. Phòng tuyến sông Như Nguyệt (nay là sông Cầu) với lũy đất và hàng rào tre dọc bờ nam. Đầu 1077 Quân Tống do Quách Quỳ chỉ huy đến bờ bắc sông Như Nguyệt. Lý Thường Kiệt cho dựng phòng tuyến…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[8]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-009] ep04 so với ep05

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Cả hai là khởi nghĩa chống ách đô hộ phương Bắc, do phụ nữ lãnh đạo, và đều thất bại.
  > <sub>same[0].vi</sub>
  > Sử sách chép ngắn; nhiều chi tiết quen thuộc là truyền thuyết hoặc do trò chơi hư cấu.
  > <sub>same[1].vi</sub>
  > Năm 40 (Đông Hán, hai chị em Trưng Trắc, Trưng Nhị) và năm 248 (Đông Ngô, bà Triệu).
  > <sub>diff[0].vi</sub>
  > Hai Bà Trưng lên ngôi, đóng đô ở Mê Linh, giữ quyền tự chủ hơn ba năm. Với bà Triệu, sử sách chỉ chép cuộc nổi dậy bị dẹp sau vài tháng.
  > <sub>diff[1].vi</sub>
  > Nhà Hán cử Mã Viện; nhà Ngô cử Lục Dận.
  > <sub>diff[2].vi</sub>
  > Sử Trung Quốc ghi cuộc nổi dậy năm 248 nhưng không nêu tên một nữ thủ lĩnh.
  > <sub>diff[3].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c04_sisters, c04_65, c04_ma_yuan, c05_who, c05_uprising_248, c05_lu_yin, c05_legacy
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/compare.json pair ep04_haibatrung / ep05_batrieu`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-010] Wording choices that simplify: "Trưng Trắc làm vua" (cards say queen), "Hạm đội ... bị đá…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Wording choices that simplify: "Trưng Trắc làm vua" (cards say queen), "Hạm đội ... bị đánh tan" for 1288, "quân Tống rút" for 1077 (some books call the outcome inconclusive), "both leaders took a title" in ep18 vs ep21.
- **Nguồn:** docs/research/compare.md:42 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/compare.md:42`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-011] Status: AI draft. Every `episodes.*` cell and every `pairs.*` line carries `check: true`…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Status: AI draft. Every `episodes.*` cell and every `pairs.*` line carries `check: true` at file level = NEEDS TEACHER / HISTORIAN REVIEW before release. Pairs are labelled `status: "draft"`.
- **Nguồn:** docs/research/compare.md:5 (mục: "So sánh hai sự kiện" (Compare two events) - sources)
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/compare.md:5`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-012] Status: AI draft. Every item has `check: true` = NEEDS TEACHER / HISTORIAN REVIEW before…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Status: AI draft. Every item has `check: true` = NEEDS TEACHER / HISTORIAN REVIEW before release. The screen also shows a draft note.
- **Nguồn:** docs/research/tactics_codex.md:5 (mục: "Kế sách và binh pháp Việt" (strategy codex) - sources)
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/tactics_codex.md:5`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-013] ep11 so với ep17

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Cả hai trận đều diễn ra trên sông Bạch Đằng, đều dùng thủy triều và cọc để đánh thuyền địch.
  > <sub>same[0].vi</sub>
  > Cả hai lần quân xâm lược đều bị đánh tan hạm đội và phải lui.
  > <sub>same[1].vi</sub>
  > 938: Ngô Quyền đánh hạm đội Nam Hán. 1288: Trần Hưng Đạo đánh hạm đội Nguyên. Hai trận cách nhau khoảng 350 năm.
  > <sub>diff[0].vi</sub>
  > Bằng chứng: với 1288 có cả sử sách và các bãi cọc đã khai quật; với 938 chủ yếu là sử sách, cọc của năm 938 chưa được xác nhận chắc chắn.
  > <sub>diff[1].vi</sub>
  > Năm 1288 còn có trận đánh đoàn thuyền lương ở Vân Đồn trước đó.
  > <sub>diff[2].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c17_contrast, c938_archaeology, c17_van_don, c938_after, c17_after
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep11_bachdang938 / ep17_bachdang1288`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-014] ep16 so với ep17

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Cùng một cuộc kháng chiến của nhà Trần chống Mông - Nguyên, với Trần Quốc Tuấn là thống soái.
  > <sub>same[0].vi</sub>
  > Cả hai lần quân Nguyên thiếu lương và phải rút.
  > <sub>same[1].vi</sub>
  > 1285 (lần thứ hai): Thoát Hoan từ phía bắc, Toa Đô từ phía nam; quân Trần thắng ở Tây Kết, Hàm Tử, Chương Dương, Toa Đô bị giết.
  > <sub>diff[0].vi</sub>
  > 1288 (lần thứ ba): đoàn thuyền lương bị đánh ở Vân Đồn, rồi thủy quân Nguyên bị đánh tan trên sông Bạch Đằng ngày 9/4/1288, Ô Mã Nhi bị bắt.
  > <sub>diff[1].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c16_1285, c16_dien_hong, c16_toa_do, c16_after, c17_why, c17_van_don, c17_battle, c17_after
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep16_diephong_mongnguyen / ep17_bachdang1288`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-015] ep17 so với ep18

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Cả hai thắng bằng cách giả thua hoặc giả rút lui để dụ địch vào chỗ bất lợi: thuyền mắc cọc khi nước rút (1288), kỵ binh sa đầm lầy (1427).
  > <sub>same[0].vi</sub>
  > 1288: nhà Trần chống quân Nguyên đang xâm lược, dùng thủy triều và cọc trên sông. 1427: nghĩa quân Lam Sơn chống ách đô hộ nhà Minh, phục kích ở ải Chi Lăng.
  > <sub>diff[0].vi</sub>
  > Cuộc chiến Lam Sơn kết thúc bằng lễ thề Đông Quan và việc lập nhà Hậu Lê năm 1428; năm 1288 Nguyên không chiếm được Đại Việt và hai bên giữ quan hệ triều cống trên danh nghĩa.
  > <sub>diff[1].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c17_plan, c17_stakes, c17_after, c18_chi_lang, c18_dong_quan_oath, c18_minh_rule
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep17_bachdang1288 / ep18_lamson1418`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-016] ep18 so với ep21

- **Nhãn:** draft  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Cả hai đều đánh bại quân đội từ phương Bắc: nhà Minh và nhà Thanh.
  > <sub>same[0].vi</sub>
  > Cả hai thủ lĩnh (Lê Lợi, Nguyễn Huệ) đều xưng danh hiệu khi khởi sự hoặc trước trận quyết định (Bình Định Vương năm 1418; hoàng đế Quang Trung cuối năm 1788).
  > <sub>same[1].vi</sub>
  > Lam Sơn kéo dài nhiều năm (1418-1427) chống ách đô hộ của nhà Minh đã kéo dài từ 1407. Chiến dịch 1788-1789 là đánh quân Thanh sang giúp Lê Chiêu Thống, quãng thần tốc chỉ khoảng năm ngày.
  > <sub>diff[0].vi</sub>
  > Lam Sơn thắng bằng phục kích (Tốt Động, Chi Lăng). Tây Sơn hành quân thần tốc, chia nhiều cánh, dùng ván che và voi chiến phá đồn Ngọc Hồi.
  > <sub>diff[1].vi</sub>
  > Kết cục: lễ thề Đông Quan, năm 1428 Lê Lợi lập nhà Hậu Lê. Năm 1789 Quang Trung vào Thăng Long và nhà Thanh công nhận ông.
  > <sub>diff[2].vi</sub>
- **Nhận định cần kiểm:** Các dòng "giống / khác" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.
- **Nguồn:** docs/research/compare.md; thẻ: c18_minh_rule, c18_tot_dong, c18_chi_lang, c18_dong_quan_oath, c18_dynasty, c21_background, c21_march, c21_ngoc_hoi, c21_result
- **Lý do gắn cờ:** So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/compare.json pair ep18_lamson1418 / ep21_quangtrung1789`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-017] tactics_codex.json vuon_khong

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Vườn không nhà trống
  > <sub>name.vi</sub>
  > Đưa hết người và lương thực đi nơi khác, không để lại gì cho địch dùng.
  > <sub>def.vi</sub>
  > Quân Nguyên chiếm Thăng Long khi thành đã trống và nhanh chóng thiếu lương thực.
  > <sub>uses[0].note.vi</sub>
  > Trong màn chơi, em chạy tới kho lương gần giặc nhất trước để giặc không có gì ăn.
  > <sub>uses[1].note.vi</sub>
  > Cuối 1287 – đầu 1288
  > <sub>example.year.vi</sub>
  > Quân Nguyên vào Đại Việt lần thứ ba từ tháng 10 năm 1287. Họ chiếm Thăng Long khi thành đã trống nhưng thiếu lương thực, và Thoát Hoan quyết định rút quân.
  > <sub>example.text.vi</sub>
- **Nhận định cần kiểm:** Vườn không nhà trống Đưa hết người và lương thực đi nơi khác, không để lại gì cho địch dùng. Quân Nguyên chiếm Thăng Long khi thành đã trống và nhanh chóng thiếu lương thực. Trong màn chơi, em chạy tới kho lương gần giặc nhất trước để giặc không có gì ăn. Cuối 1287 – đầu 1288 Quân Nguyên vào Đại Vi…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[0]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-018] tactics_codex.json du_hang

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Dụ hàng bằng thư và lời khuyên
  > <sub>name.vi</sub>
  > Viết thư, khuyên địch bỏ chiến tranh và ra hàng, thay vì chỉ dùng sức mạnh.
  > <sub>def.vi</sub>
  > Nguyễn Trãi làm quân sư, soạn thư gửi các tướng Minh để thuyết phục họ ra hàng.
  > <sub>uses[0].note.vi</sub>
  > Phía đối phương cũng dùng: theo sử Trung Quốc, Lục Dận vừa dùng quân đội vừa chiêu dụ các thủ lĩnh bằng của cải và lời hứa (248).
  > <sub>uses[1].note.vi</sub>
  > Cuối 1427
  > <sub>example.year.vi</sub>
  > Nguyễn Trãi viết thư cho các tướng Minh, khuyên họ bỏ chiến tranh và ra hàng. Cuối 1427, bị vây ở Đông Quan và hết đường cứu viện, Vương Thông cùng Lê Lợi làm lễ thề; quân Minh được rút về nước an toàn.
  > <sub>example.text.vi</sub>
- **Nhận định cần kiểm:** Dụ hàng bằng thư và lời khuyên Viết thư, khuyên địch bỏ chiến tranh và ra hàng, thay vì chỉ dùng sức mạnh. Nguyễn Trãi làm quân sư, soạn thư gửi các tướng Minh để thuyết phục họ ra hàng. Phía đối phương cũng dùng: theo sử Trung Quốc, Lục Dận vừa dùng quân đội vừa chiêu dụ các thủ lĩnh bằng của cải…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[10]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-019] tactics_codex.json tong_tien_cong

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Tổng tiến công và nổi dậy (xuân 1975)
  > <sub>name.vi</sub>
  > Một kế hoạch lớn gồm chuỗi chiến dịch nối nhau nhằm một mục tiêu chung. Mùa xuân 1975 có ba chiến dịch lớn, mở đầu bằng chiến dịch Tây Nguyên và kết thúc bằng chiến dịch Hồ Chí Minh.
  > <sub>def.vi</sub>
  > Màn chơi chỉ là phép ẩn dụ về nối lại con đường sau chiến tranh, không phải một trận đánh có thật.
  > <sub>uses[0].note.vi</sub>
  > 4/3 – 30/4/1975
  > <sub>example.year.vi</sub>
  > Chiến dịch Tây Nguyên kéo dài từ 4 đến 24/3/1975; trận Buôn Ma Thuột bắt đầu ngày 10/3. Chiến dịch Hồ Chí Minh bắt đầu lúc 17 giờ ngày 26/4 và kết thúc ngày 30/4/1975.
  > <sub>example.text.vi</sub>
  > Phần giải thích riêng về nổi dậy chưa có trong tài liệu đang dùng; giáo viên nên bổ sung. Có nhiều cách gọi và cách nhìn ngày 30/4.
  > <sub>caveat.vi</sub>
- **Nhận định cần kiểm:** Tổng tiến công và nổi dậy (xuân 1975) Một kế hoạch lớn gồm chuỗi chiến dịch nối nhau nhằm một mục tiêu chung. Mùa xuân 1975 có ba chiến dịch lớn, mở đầu bằng chiến dịch Tây Nguyên và kết thúc bằng chiến dịch Hồ Chí Minh. Màn chơi chỉ là phép ẩn dụ về nối lại con đường sau chiến tranh, không phải mộ…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[11]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-020] tactics_codex.json gia_thua

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Giả thua, nhử địch vào bẫy
  > <sub>name.vi</sub>
  > Giả vờ thua hoặc rút lui để địch đuổi theo vào nơi ta đã chuẩn bị sẵn.
  > <sub>def.vi</sub>
  > Nhân lúc triều lên, quân ta khiêu chiến rồi giả thua; giặc đuổi theo.
  > <sub>uses[0].note.vi</sub>
  > Tại Chi Lăng, quân ta giả thua nhử kỵ binh Minh vào đầm lầy.
  > <sub>uses[1].note.vi</sub>
  > Thuyền Nam Hán đuổi theo thuyền nhẹ của quân ta qua bãi cọc (bãi cọc 938 chưa xác nhận chắc chắn).
  > <sub>uses[2].note.vi</sub>
  > 9/4/1288
  > <sub>example.year.vi</sub>
- **Nhận định cần kiểm:** Giả thua, nhử địch vào bẫy Giả vờ thua hoặc rút lui để địch đuổi theo vào nơi ta đã chuẩn bị sẵn. Nhân lúc triều lên, quân ta khiêu chiến rồi giả thua; giặc đuổi theo. Tại Chi Lăng, quân ta giả thua nhử kỵ binh Minh vào đầm lầy. Thuyền Nam Hán đuổi theo thuyền nhẹ của quân ta qua bãi cọc (bãi cọc 9…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[4]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-021] tactics_codex.json lam_chu_quan

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Làm địch chủ quan rồi chọn nơi quyết chiến
  > <sub>name.vi</sub>
  > Tránh đánh thẳng vào chỗ địch mạnh; dùng trận nhỏ và lời xin hòa hoặc xin hàng để địch lơ là, rồi mới đánh trận quyết định ở nơi mình chọn.
  > <sub>def.vi</sub>
  > Nguyễn Huệ tránh đánh thẳng vào căn cứ Trà Tân, dùng các trận nhỏ và lời nghị hòa giả rồi mới chọn nơi quyết chiến.
  > <sub>uses[0].note.vi</sub>
  > Sử Tống chép Lê Hoàn giả vờ xin hàng để quân Tống chủ quan.
  > <sub>uses[1].note.vi</sub>
  > Đầu 1785
  > <sub>example.year.vi</sub>
  > Nguyễn Huệ dẫn quân vào Nam, đóng ở Mỹ Tho. Ông tránh đánh thẳng vào căn cứ Trà Tân của địch, dùng các trận nhỏ và lời nghị hòa giả để làm địch chủ quan, rồi chọn đoạn sông Tiền từ Rạch Gầm đến Xoài Mút làm nơi quyết chiến.
  > <sub>example.text.vi</sub>
- **Nhận định cần kiểm:** Làm địch chủ quan rồi chọn nơi quyết chiến Tránh đánh thẳng vào chỗ địch mạnh; dùng trận nhỏ và lời xin hòa hoặc xin hàng để địch lơ là, rồi mới đánh trận quyết định ở nơi mình chọn. Nguyễn Huệ tránh đánh thẳng vào căn cứ Trà Tân, dùng các trận nhỏ và lời nghị hòa giả rồi mới chọn nơi quyết chiến.…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[5]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-022] tactics_codex.json than_toc

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Hành quân thần tốc
  > <sub>name.vi</sub>
  > Hành quân với tốc độ rất nhanh, vừa đi vừa hạ các đồn trên đường.
  > <sub>def.vi</sub>
  > Quang Trung chia quân thành nhiều đạo ở Tam Điệp, hạ Gián Khẩu, Hà Hồi rồi phá đồn Ngọc Hồi.
  > <sub>uses[0].note.vi</sub>
  > Đêm 30 Tết – mùng 5 Tết (25–30/1/1789)
  > <sub>example.year.vi</sub>
  > Chặng thần tốc là từ đêm 30 Tết (25/1) đến mùng 5 (30/1): khoảng năm ngày từ Tam Điệp đến Thăng Long. Cả chiến dịch, tính từ lúc đến Nghệ An, kéo dài khoảng 39 ngày.
  > <sub>example.text.vi</sub>
  > Thần tốc chỉ là chặng cuối khoảng năm ngày, không phải cả chiến dịch. Số quân hai bên không dùng vì các sách không thống nhất.
  > <sub>caveat.vi</sub>
- **Nhận định cần kiểm:** Hành quân thần tốc Hành quân với tốc độ rất nhanh, vừa đi vừa hạ các đồn trên đường. Quang Trung chia quân thành nhiều đạo ở Tam Điệp, hạ Gián Khẩu, Hà Hồi rồi phá đồn Ngọc Hồi. Đêm 30 Tết – mùng 5 Tết (25–30/1/1789) Chặng thần tốc là từ đêm 30 Tết (25/1) đến mùng 5 (30/1): khoảng năm ngày từ Tam Đ…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[6]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-023] tactics_codex.json danh_chac

- **Nhãn:** -  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):**
  > Đánh chắc, tiến chắc (vây lấn)
  > <sub>name.vi</sub>
  > Không lao vào đánh nhanh mà đào hào bao vây, kéo pháo vào sườn núi và tiến dần từng bước tới cứ điểm.
  > <sub>def.vi</sub>
  > Bộ chỉ huy chuyển từ đánh nhanh thắng nhanh sang đánh chắc tiến chắc. Trong màn chơi, em đào hào để tiến tới Đồi A1.
  > <sub>uses[0].note.vi</sub>
  > 13/3 – 7/5/1954
  > <sub>example.year.vi</sub>
  > Chiến dịch Điện Biên Phủ do Đại tướng Võ Nguyên Giáp chỉ huy phía Việt Nam. Bộ chỉ huy chuyển từ đánh nhanh thắng nhanh sang đánh chắc tiến chắc: bộ đội đào hào bao vây, kéo pháo vào núi. Nhiều nguồn coi đây là quyết định then chốt. Chiến dịch kéo dài khoảng 55–56 ngày đêm tùy cách tính.
  > <sub>example.text.vi</sub>
  > Tên gọi vây lấn lấy từ tên luật chơi của màn ep25 trong game; sử liệu dùng cụm đánh chắc tiến chắc.
  > <sub>caveat.vi</sub>
- **Nhận định cần kiểm:** Đánh chắc, tiến chắc (vây lấn) Không lao vào đánh nhanh mà đào hào bao vây, kéo pháo vào sườn núi và tiến dần từng bước tới cứ điểm. Bộ chỉ huy chuyển từ đánh nhanh thắng nhanh sang đánh chắc tiến chắc. Trong màn chơi, em đào hào để tiến tới Đồi A1. 13/3 – 7/5/1954 Chiến dịch Điện Biên Phủ do Đại t…
- **Nguồn:** docs/research/tactics_codex.md
- **Lý do gắn cờ:** Mục trong tactics_codex.json gắn check:true hoặc nhãn draft. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/tactics_codex.json items[9]`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-024] Ordering years used by the quiz ("which happened first"): 40, 248, 938, 981, 1075, 1258,…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ordering years used by the quiz ("which happened first"): 40, 248, 938, 981, 1075, 1258, 1288, 1418, 1788 (start of each episode's span, from the episode `year` field).
- **Nguồn:** docs/research/compare.md:43 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/compare.md:43`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-025] The framing of Thang Long 1287-88 as an example of "vườn không nhà trống": the sources sa…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** The framing of Thang Long 1287-88 as an example of "vườn không nhà trống": the sources say only that the city was empty and the Yuan army ran short of food. The classification is the game's teaching label.
- **Nguồn:** docs/research/tactics_codex.md:33 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/tactics_codex.md:33`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-026] The 1975 item: the explanation of "nổi dậy" is missing.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Số / mốc, Nháp AI  |  **Điểm:** 3
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** The 1975 item: the explanation of "nổi dậy" is missing.
- **Nguồn:** docs/research/tactics_codex.md:35 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/tactics_codex.md:35`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-027] Every cell and every same/diff line (AI condensations of codex cards).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Every cell and every same/diff line (AI condensations of codex cards).
- **Nguồn:** docs/research/compare.md:41 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/compare.md:41`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-028] Quiz items (curated, 3 per pair, in `compare.json`), especially answers "both".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Quiz items (curated, 3 per pair, in `compare.json`), especially answers "both".
- **Nguồn:** docs/research/compare.md:44 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/compare.md:44`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-029] Every item (all are drafts).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Every item (all are drafts).
- **Nguồn:** docs/research/tactics_codex.md:32 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/tactics_codex.md:32`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-030] Wording of each definition (plain-language paraphrase for ages 8-14), esp. "địa hình khó"…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Wording of each definition (plain-language paraphrase for ages 8-14), esp. "địa hình khó" in phục kích and "vừa đi vừa hạ các đồn" in thần tốc.
- **Nguồn:** docs/research/tactics_codex.md:34 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/tactics_codex.md:34`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [cmp-031] Quiz clues are paraphrases of the example text; confirm each has one clear answer (distra…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Quiz clues are paraphrases of the example text; confirm each has one clear answer (distractors are chosen per item to avoid near-twins, e.g. phục kích is never offered next to giả thua).
- **Nguồn:** docs/research/tactics_codex.md:36 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/tactics_codex.md:36`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

### Dữ liệu chung - Gia phả triều đại (dynasties.json)

#### [dyn-001] Thời Bắc thuộc [Khoảng 179 TCN (có sách tính từ 207 hoặc 111 TCN) – 938]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Khoảng 179 TCN (có sách tính từ 207 hoặc 111 TCN) – 938
  > <sub>years.vi</sub>
  > Hơn một nghìn năm nước ta bị các triều đại phương Bắc cai trị, xen kẽ những cuộc nổi dậy và những lúc tự chủ. Phần này chia thành các giai đoạn nhỏ bên dưới.
  > <sub>summary.vi</sub>
  > Mốc bắt đầu còn tranh luận: 207, khoảng 179 hoặc 111 TCN. Cách chia giai đoạn cũng khác nhau giữa các sách.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** Khoảng 179 TCN (có sách tính từ 207 hoặc 111 TCN) – 938 - Mốc bắt đầu còn tranh luận: 207, khoảng 179 hoặc 111 TCN. Cách chia giai đoạn cũng khác nhau giữa các sách.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=bac_thuoc`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-002] Bắc thuộc lần thứ nhất [Khoảng 179 TCN – năm 40]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Khoảng 179 TCN – năm 40
  > <sub>years.vi</sub>
  > Giai đoạn đầu tiên, kết thúc khi Hai Bà Trưng khởi nghĩa.
  > <sub>summary.vi</sub>
  > Năm bắt đầu khác nhau giữa các sách (xem mục Thời Bắc thuộc).
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** Khoảng 179 TCN – năm 40 - Năm bắt đầu khác nhau giữa các sách (xem mục Thời Bắc thuộc).
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=bt1`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-003] Bắc thuộc lần thứ ba [602 – 938]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > 602 – 938
  > <sub>years.vi</sub>
  > Thời Tùy, Đường, rồi Nam Hán. Có khởi nghĩa Mai Thúc Loan (năm 722) và Phùng Hưng (cuối thế kỷ VIII).
  > <sub>summary.vi</sub>
  > Năm Mai Thúc Loan khởi nghĩa: 722 theo sử nhà Đường, 713 theo một số sách. Năm Phùng Hưng mất: 791 hoặc 802. Năm kết thúc: 938 hay 939 tùy cách tính.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** 602 – 938 - Năm Mai Thúc Loan khởi nghĩa: 722 theo sử nhà Đường, 713 theo một số sách. Năm Phùng Hưng mất: 791 hoặc 802. Năm kết thúc: 938 hay 939 tùy cách tính.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=bt3`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-004] Nhà Hồ [1400 – 1407]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > 1400 – 1407
  > <sub>years.vi</sub>
  > Hồ Quý Ly lên ngôi, đặt tên nước là Đại Ngu. Tháng 6 năm 1407 cha con Hồ Quý Ly bị quân Minh bắt.
  > <sub>summary.vi</sub>
  > Năm Hồ Quý Ly nhường ngôi cho Hồ Hán Thương được chép là cuối 1400 hoặc 1401.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** 1400 – 1407 - Năm Hồ Quý Ly nhường ngôi cho Hồ Hán Thương được chép là cuối 1400 hoặc 1401.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=ho`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-005] Nhà Mạc [1527 – 1592 (họ Mạc giữ Cao Bằng đến 1677)]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > 1527 – 1592 (họ Mạc giữ Cao Bằng đến 1677)
  > <sub>years.vi</sub>
  > Mạc Đăng Dung lập nhà Mạc ở Thăng Long. Triều Lê được dựng lại ở phía nam (từ 1533) nên có Nam triều và Bắc triều, đánh nhau gần 60 năm.
  > <sub>summary.vi</sub>
  > Năm kết thúc: 1592 (mất Thăng Long) hoặc 1677 (mất Cao Bằng), tùy sách.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** 1527 – 1592 (họ Mạc giữ Cao Bằng đến 1677) - Năm kết thúc: 1592 (mất Thăng Long) hoặc 1677 (mất Cao Bằng), tùy sách.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=mac`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-006] Thời thuộc Minh [1407 – 1427 (có sách ghi 1428)]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > 1407 – 1427 (có sách ghi 1428)
  > <sub>years.vi</sub>
  > Nhà Minh đánh bại nhà Hồ, cai trị trực tiếp, thu thuế nặng. Khởi nghĩa Lam Sơn (1418 – 1427) do Lê Lợi lãnh đạo chấm dứt ách đô hộ.
  > <sub>summary.vi</sub>
  > Một số sách gọi đây là Bắc thuộc lần thứ tư.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** 1407 – 1427 (có sách ghi 1428) - Một số sách gọi đây là Bắc thuộc lần thứ tư.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=minh_thuoc`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-007] Nhà Thục – Âu Lạc [Khoảng 257 TCN – 207 hoặc khoảng 179 TCN]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Khoảng 257 TCN – 207 hoặc khoảng 179 TCN
  > <sub>years.vi</sub>
  > Theo sử cũ, Thục Phán hợp Âu Việt và Lạc Việt thành nước Âu Lạc, đóng đô ở Cổ Loa. Sau đó Triệu Đà sáp nhập Âu Lạc.
  > <sub>summary.vi</sub>
  > Các sách không thống nhất: sử cũ ghi Âu Lạc mất năm 207 TCN, sử học hiện đại thường nêu khoảng 179 TCN. Phần kể về Thục có nhiều chi tiết truyền thuyết.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** Khoảng 257 TCN – 207 hoặc khoảng 179 TCN - Các sách không thống nhất: sử cũ ghi Âu Lạc mất năm 207 TCN, sử học hiện đại thường nêu khoảng 179 TCN. Phần kể về Thục có nhiều chi tiết truyền thuyết.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=thuc`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-008] Nhà Tiền Lý – Vạn Xuân [544 – 602]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > 544 – 602
  > <sub>years.vi</sub>
  > Lý Bí xưng đế, đặt tên nước là Vạn Xuân năm 544. Năm 602 nhà Tùy đánh, Lý Phật Tử đầu hàng.
  > <sub>summary.vi</sub>
  > Một số sách ghi năm kết thúc là 603. Năm Triệu Quang Phục lên ngôi cũng được chép khác nhau.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** 544 – 602 - Một số sách ghi năm kết thúc là 603. Năm Triệu Quang Phục lên ngôi cũng được chép khác nhau.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=tien_ly`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-009] Nhà Triệu – Nam Việt [Khoảng 204 – 111 TCN]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Khoảng 204 – 111 TCN
  > <sub>years.vi</sub>
  > Triệu Đà, một quan nhà Tần, lập nước Nam Việt và sáp nhập Âu Lạc. Năm 111 TCN nhà Hán diệt nhà Triệu.
  > <sub>summary.vi</sub>
  > Các sử gia chưa thống nhất nhà Triệu có phải triều đại của nước ta không: Lê Văn Hưu và Đại Việt sử ký toàn thư xem là có, nhiều nhà sử học hiện đại xem là nước ngoài.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** Khoảng 204 – 111 TCN - Các sử gia chưa thống nhất nhà Triệu có phải triều đại của nước ta không: Lê Văn Hưu và Đại Việt sử ký toàn thư xem là có, nhiều nhà sử học hiện đại xem là nước ngoài.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=trieu`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-010] Chúa Trịnh – chúa Nguyễn (đất nước chia cắt) [Chiến tranh 1627 – 1672; chúa Nguyễn ở phía nam đến khoảng 1776 – 1777]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > Chiến tranh 1627 – 1672; chúa Nguyễn ở phía nam đến khoảng 1776 – 1777
  > <sub>years.vi</sub>
  > Hai thế lực trong cùng triều Lê chia nhau cai quản. Có bảy đợt giao tranh lớn từ 1627 đến 1672, không bên nào thắng hẳn. Chúa Nguyễn mở rộng đất về phương nam.
  > <sub>summary.vi</sub>
  > Một số sách nước ngoài ghi chiến tranh kết thúc năm 1673. Năm chúa Nguyễn mất Gia Định: 1776 hoặc 1777.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** Chiến tranh 1627 – 1672; chúa Nguyễn ở phía nam đến khoảng 1776 – 1777 - Một số sách nước ngoài ghi chiến tranh kết thúc năm 1673. Năm chúa Nguyễn mất Gia Định: 1776 hoặc 1777.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=trinh_nguyen`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-011] Họ Khúc, họ Dương tự chủ [905 – 938]

- **Nhãn:** disputed  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):**
  > 905 – 938
  > <sub>years.vi</sub>
  > Năm 905 Khúc Thừa Dụ giữ Đại La và xưng tiết độ sứ. Năm 931 Dương Đình Nghệ đuổi quân Nam Hán. Năm 937 Kiều Công Tiễn giết Dương Đình Nghệ.
  > <sub>summary.vi</sub>
  > Họ Khúc mất năm 930 theo sử gia hiện đại, năm 923 theo Toàn thư.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** 905 – 938 - Họ Khúc mất năm 930 theo sử gia hiện đại, năm 923 theo Toàn thư.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "disputed": mốc thời gian khác nhau giữa các sách. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `src/data/dynasties.json id=tu_chu`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-012] Hồng Bàng – Văn Lang (các vua Hùng) [Truyền thuyết; theo truyền thống chép khoảng 2879 – 258 TCN]

- **Nhãn:** legend  |  **Rủi ro (heuristic):** Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 7
- **Người chơi thấy (vi):**
  > Truyền thuyết; theo truyền thống chép khoảng 2879 – 258 TCN
  > <sub>years.vi</sub>
  > Câu chuyện Lạc Long Quân, Âu Cơ và các vua Hùng là truyền thuyết. Các mốc năm kể trên là theo truyền thống, không có bằng chứng sử liệu chắc chắn. Khảo cổ học chỉ cho biết có những nền văn hóa thật như Phùng Nguyên và Đông Sơn.
  > <sub>summary.vi</sub>
  > Đây là truyền thuyết, không phải sử thật.
  > <sub>note.vi</sub>
- **Nhận định cần kiểm:** Truyền thuyết; theo truyền thống chép khoảng 2879 – 258 TCN - Đây là truyền thuyết, không phải sử thật.
- **Nguồn:** docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)
- **Lý do gắn cờ:** Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md. Nhãn "legend": mốc thời gian khác nhau giữa các sách. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `src/data/dynasties.json id=hong_bang`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-013] Ngô end year 965 vs 968; Tiền Lê rulers; the "Thăng Long = Đông Kinh" wording.

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Nháp AI  |  **Điểm:** 6
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Ngô end year 965 vs 968; Tiền Lê rulers; the "Thăng Long = Đông Kinh" wording.
- **Nguồn:** docs/research/dynasties.md:53 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai.
- **Vị trí:** `docs/research/dynasties.md:53`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-014] Status: AI-drafted from secondary sources (Wikipedia vi/en, project research notes). No p…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Cần người kiểm, Nháp AI  |  **Điểm:** 5
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Status: AI-drafted from secondary sources (Wikipedia vi/en, project research notes). No primary chronicle read. NEEDS TEACHER / HISTORIAN REVIEW before release (`check: true` in `src/data/dynasties.json`).
- **Nguồn:** docs/research/dynasties.md:3 (mục: dynasties - Gia phả triều đại (dynasty chart and "who came next" quiz))
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/dynasties.md:3`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-027] The Thục -> Triệu step follows the order of events (Triệu Đà annexes Âu Lạc, ep03); the e…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** The Thục -> Triệu step follows the order of events (Triệu Đà annexes Âu Lạc, ep03); the exact year of annexation is disputed and is stated on the card.
- **Nguồn:** docs/research/dynasties.md:48 (mục: "Who came next" pairs used in the quiz)
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/dynasties.md:48`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-028] https://en.wikipedia.org/wiki/List_of_Vietnamese_dynasties (table of periods, quốc hiệu,…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Nháp AI  |  **Điểm:** 4
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** https://en.wikipedia.org/wiki/List_of_Vietnamese_dynasties (table of periods, quốc hiệu, disputed ends)
- **Nguồn:** https://en.wikipedia.org/wiki/List_of_Vietnamese_dynasties; docs/research/dynasties.md:7 (mục: dynasties - Gia phả triều đại (dynasty chart and "who came next" quiz))
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận.
- **Vị trí:** `docs/research/dynasties.md:7`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-029] Every row above (AI draft, secondary sources only).

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Every row above (AI draft, secondary sources only).
- **Nguồn:** docs/research/dynasties.md:51 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/dynasties.md:51`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-030] Hồng Bàng traditional span, shown only as "what tradition says".

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Hồng Bàng traditional span, shown only as "what tradition says".
- **Nguồn:** docs/research/dynasties.md:52 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/dynasties.md:52`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [dyn-031] Bắc thuộc phase boundaries follow vi Wikipedia, not a specific textbook (the page itself…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Nháp AI  |  **Điểm:** 1
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Bắc thuộc phase boundaries follow vi Wikipedia, not a specific textbook (the page itself says some sources use three phases).
- **Nguồn:** docs/research/dynasties.md:54 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu.
- **Vị trí:** `docs/research/dynasties.md:54`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):

| Mã | Mục | Nhận định | Rủi ro | Rà soát |
|---|---|---|---|---|
| dyn-015 | Bắc thuộc lần thứ hai [43 – 541] | 43 – 541 - Cách chia giai đoạn theo Wikipedia tiếng Việt; một số sách gộp hai giai đoạn đầu làm một. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-016 | Nhà Đinh [968 – 980] | 968 – 980 - Thời loạn 12 sứ quân bắt đầu năm 944 theo sách tiếng Việt, năm 965 theo một số sách tiếng Anh. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-017 | Nhà Hậu Lê – thời Lê sơ [1428 – 1527] | 1428 – 1527 | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-018 | Nhà Hậu Lê – thời Lê trung hưng [1533 – 1789] | 1533 – 1789 | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-019 | Nhà Lý [1009 – 1225] | 1009 – 1225 - Ngày lên ngôi ghi là 20 hoặc 21 tháng 11 năm 1009; chiếu dời đô được chép vào năm 1009 hoặc mùa thu 1010. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-020 | Từ năm 1945 đến nay (không còn vua) [Từ 2 tháng 9 năm 1945] | Từ 2 tháng 9 năm 1945 | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-021 | Nhà Ngô [939 – 965 (một số sách ghi đến 968)] | 939 – 965 (một số sách ghi đến 968) - Năm kết thúc nhà Ngô được chép là 965 hoặc 968. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-022 | Nhà Nguyễn [1802 – 1945] | 1802 – 1945 - Ngày ra chiếu thoái vị của Bảo Đại được chép là 25 hoặc 28 tháng 8; lễ thoái vị diễn ra ngày 30 tháng 8 năm 1945. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-023 | Nhà Tây Sơn [1778 – 1802 (khởi nghĩa từ 1771)] | 1778 – 1802 (khởi nghĩa từ 1771) - Có sách tính từ 1771 (khởi nghĩa), có sách tính từ 1778 (Nguyễn Nhạc xưng đế). | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-024 | Nhà Tiền Lê [980 – 1009] | 980 – 1009 | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-025 | Nhà Trần [1225 (cuối năm) – 1400] | 1225 (cuối năm) – 1400 - Năm lập triều ghi là 1225 (cuối năm); năm đầu trị vì của Trần Thái Tông ghi là 1226. | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |
| dyn-026 | Hai Bà Trưng [40 – 43] | 40 – 43 | number,ai | [ ] Đúng  [ ] Cần sửa  Ghi chú: |

### Dữ liệu chung - Hôm nay trong lịch sử (ghi chú nghiên cứu)

#### [today-001] Data: `src/data/today.json` (41 entries, solar calendar only). Every entry is AI-drafted…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Truyền thuyết, Cần người kiểm, Nháp AI  |  **Điểm:** 10
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** Data: `src/data/today.json` (41 entries, solar calendar only). Every entry is AI-drafted and carries `check: true` = needs teacher review. Entry `kind`: `true` or `legend` (legend = conventional/disputed date, marked in the entry note).
- **Nguồn:** docs/research/today.md:3 (mục: "Hôm nay trong lịch sử" (This day in history) - sources)
- **Lý do gắn cờ:** Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Truyền thuyết hoặc chưa kiểm chứng được. Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).
- **Vị trí:** `docs/research/today.md:3`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

#### [today-002] All entries (AI drafts). Especially: 3/2/1930 and 19/5/1959 (conventional dates, labelled…

- **Nhãn:** ghi chú nghiên cứu  |  **Rủi ro (heuristic):** Tranh cãi, Số / mốc, Truyền thuyết, Nháp AI  |  **Điểm:** 8
- **Người chơi thấy (vi):** (không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)
- **Nhận định cần kiểm:** All entries (AI drafts). Especially: 3/2/1930 and 19/5/1959 (conventional dates, labelled legend/disputed), 25/8/1883 (textbook date), 6/1/1946, 19/12/1946 and 8/3/1965 (no codex card yet).
- **Nguồn:** docs/research/today.md:18 (mục: Needs teacher review)
- **Lý do gắn cờ:** Nằm trong mục "Needs teacher review" của ghi chú nghiên cứu. Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend. Các nguồn ghi khác nhau hoặc còn tranh luận. Có con số / mốc ngày dễ sai. Truyền thuyết hoặc chưa kiểm chứng được.
- **Vị trí:** `docs/research/today.md:18`
- [ ] Đúng
- [ ] Cần sửa
- Ghi chú: 

---
Hết. Gắn nhãn "bản nháp" chỉ nên bỏ sau khi mọi mục trong gói này được tích Đúng hoặc sửa xong.
