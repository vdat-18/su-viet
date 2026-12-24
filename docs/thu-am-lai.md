# Lời thoại đã thu âm cần sửa

Phát hiện khi soát cốt truyện. Chữ trong game **chưa đổi** để khớp với giọng đọc; sửa chữ thì phải thu lại file `assets/audio/vo/<bài>_<câu>.mp3`.

## Sai thật, nên sửa

| Câu | Hiện tại | Đề xuất |
|---|---|---|
| ep05 intro0 | Gần hai trăm năm sau Hai Bà Trưng | Hơn hai trăm năm sau Hai Bà Trưng |
| ep08 intro1 | nay thuộc Hải Dương | nay thuộc Hải Phòng |
| ep15 outro0 | thủy quân Tống bị cản trên đường ra biển | thủy quân Tống bị chặn ngoài biển, không vào tiếp ứng được |
| ep16 outro3 | trái với intro5 (Thăng Long đã mất) | "...cùng quân dân nhà Trần giành lại Thăng Long!" |
| ep27 intro0 | Cuối thập niên 1980 | Giữa thập niên 1980 |
| ep13 outro3 | lệch với thẻ đã sửa về cọc năm 981 | "Sử cũ có chép Lê Hoàn cho cắm cọc ngăn sông... nhưng chép rất ngắn" |
| ep02 intro4 (tiếng Anh) | thousands of arrowheads | tens of thousands |

## Nên cân nhắc

- ep02 intro2: câu tiếng Việt lủng củng ("phần trong còn có đoạn có từ...").
- ep13 outro0: "Sử Tống chép" -> "Sử cũ chép".
- ep15 intro0: "Giữa thế kỷ 11" -> "Nửa sau thế kỷ 11".
- ep21 intro5: nói trận đấu với Tôn Sĩ Nghị như thật (ông đóng ở Thăng Long).
- ep27 outro0: "lần đầu tiên" xuất khẩu gạo -> "lần đầu tiên sau nhiều năm".

## Chưa chắc, cần người duyệt đối chiếu sách giáo khoa

- Ngày Tổng khởi nghĩa 1945: 13 hay 14-28/8 (ep24).
- Trưng Nhị được phong "Phó Vương" (ep04).
- Chuyện vạc dầu, chuồng cọp thời Đinh: truyền thuyết hay sử chép (ep12).
- Địa danh cấp huyện sau sáp nhập 2025 (ep04: "Phúc Thọ").
## Tám bài mới (ep00, 04b, 04c, 19c, 21b, 23a, 24b, 26b)
- ep00 giờ giới thiệu Ông Sử và Minh; ep01 (intro0, intro1) vẫn nói "Ta là Ông Sử", "Cháu là Minh" như lần đầu. Cần sửa lời và thu âm lại hai câu này.
- Cần người duyệt: mốc 1069/1306/1471 (Champa); Hoàng Sa - Trường Sa (ep19c); ngày tháng 1946-1950 (ep24b); trung lập khi nói Campuchia và biên giới 1979 (ep26b); niên đại tiền sử (ep00).
- Ảnh ba bài này chưa có bản vẽ riêng ở một số cảnh nếu thấy trùng; kiểm lại khi duyệt.

## Năm màn mới (names_capitals, street_names, instruments, can_chi, hero_match)
- Tất cả là bản nháp AI, cần duyệt: mốc quốc hiệu/kinh đô (Âu Lạc 257 TCN, Vạn Xuân, 1804); năm sinh-mất vài danh nhân (Trần Bình Trọng, Mạc Đĩnh Chi, Trần Quang Khải, Nguyễn Trung Trực); niên hiệu vua; cồng chiêng/UNESCO 2005, trống Ngọc Lũ; câu sự thật về Chu Văn An, Trần Quốc Toản, Võ Thị Sáu.
- Âm nhạc cụ tổng hợp bằng code, cần nghe thử bằng tai.

## Vòng 13 (bản nháp AI cần duyệt)
- Chạy qua các thời đại (era_runner.json): tên chướng ngại/vật phẩm chung chung, 7 câu "Em vừa học".
- Gói bánh chưng: truyền thuyết Lang Liêu, vuông/tròn là quan niệm, bánh tét.
- Thám tử sử: 6 vụ viết tay + đáp án sai tự đặt; vài thẻ nhãn legend nội dung khá thật.
- Nhập vai: 4 truyện hư cấu, chi tiết đời thường cần soát; kết thúc e2 của port.

## Vòng 14 (bản nháp AI cần duyệt)
- game_catalog.json: nhãn mood/tuổi/phút là ước đoán.
- word_guess.json: 35 từ + gợi ý (Văn Lang, Hùng, Gióng, Phù Nam, Chăm Pa soát kỹ).
- privacy_page: các câu về dữ liệu/GitHub Pages cần người phụ trách đọc.
- bedtime: gom tuyển tập (ep04b, ep04c chưa thuộc tuyển tập nào).

## Vòng 15-16 (bản nháp AI cần duyệt)
- Mọi thẻ/ghi chú trong merge_eras, comic_maker (34 câu mẫu), word_chain (480 tên), millionaire (nhân vật gọi người thân), block_build (4 thẻ di tích), match_three, pottery (Bát Tràng/Chu Đậu/Thổ Hà), brush_write (thứ tự nét 10 chữ).

## Lời thoại trận tướng lớn (chưa thu âm, bản nháp AI cần giáo viên duyệt)

Trường `barks` trong JSON bài, chỉ hiện chữ. Mẹo đánh là luật chơi, không phải sử.

- ep11: `boss3`, `snag` (Ngô Quyền).
- ep16, ep18, ep21: `boss3`.
- ep17: `boss2`, `boss3`; `snag` (câu cũ của Sậy chuyển từ `boss2`); hai câu mỗi loại `prep`, `high`, `ebb` (câu dẫn Toàn thư theo thẻ c17_plan); một câu `boss` nhắc lại trận 938 người chơi đã đánh (`after: ep11_bachdang938`).

## Lời tạm biệt / tự giới thiệu cuối bài (mục 5.2, chưa thu âm, bản nháp AI cần giáo viên duyệt)

Nhân vật và lời thoại đều hư cấu (nhãn fiction), thêm vào cuối outro nên số file giọng cũ không đổi.

- `ep04_haibatrung_outro4.mp3` (Minh): Trận này xong rồi, mình tạm biệt bạn nhé! Mình sẽ nhớ chuyện hai chị em mà ông Sử đã kể. / This battle is over, so goodbye for now! I will remember the story Ong Su told us about the two sisters.
- `ep11_bachdang938_outro4.mp3` (Ông thầy xem nước): Lúc đánh trận, con chỉ kịp nghe ta gọi thôi. Ta là ông thầy xem nước trong câu chuyện này. Tạm biệt con! / In the battle you only had time to hear me call out. I am the tide reader in this story. Goodbye, child!
- `ep11_bachdang938_outro5.mp3` (Cậu bé giữ đò): Còn cháu là cậu bé giữ đò, người hô lên khi nước ngập hết cọc đấy. Tạm biệt bạn nhé! / And I am the ferry boy, the one who shouted when the water covered the stakes. Goodbye, friend!
- `ep15_lythuongkiet1077_outro4.mp3` (Mơ): Cháu lại phải chạy đi đưa tin rồi. Tạm biệt bạn nhé, Mơ sẽ nhớ trận này bên sông! / I have to run off with messages again. Goodbye, friend, Mo will remember this day by the river!
- `ep16_diephong_mongnguyen_outro4.mp3` (Lúa): Lúa phải về làng đây. Cảm ơn bạn đã sát cánh cùng cháu, hẹn gặp lại! / Lua has to go back to the village now. Thank you for standing with me, see you again!
- `ep17_bachdang1288_outro4.mp3` (Sậy): Sậy phải đưa thuyền nhỏ về bến đây. Tạm biệt bạn, cảm ơn bạn đã cùng cháu trông con nước! / Say has to row the little boat back now. Goodbye, and thank you for watching the tide with me!
- `ep18_lamson1418_outro4.mp3` (Cậu bé trinh sát): Trong trận, bạn mới chỉ nghe tiếng mình gọi. Mình là cậu bé trinh sát trong câu chuyện này. Tạm biệt bạn nhé! / In the battle you only heard me calling. I am the young scout in this story. Goodbye, friend!
- `ep19_lethanhtong_outro4.mp3` (Cậu học trò): Chào bạn, mình là cậu học trò đã gọi to lúc nãy đây. Cảm ơn bạn, giờ mình đi ôn bài nhé! / Hello, I am the young student who called out earlier. Thank you, and now I am off to study!
- `ep19b_trinhnguyen_outro4.mp3` (Cô bé trong làng): Em là cô bé trong làng, người vừa gọi bạn giúp giữ thóc đấy. Cảm ơn bạn, tạm biệt nhé! / I am the village girl who asked you to help save our rice. Thank you, and goodbye!
- `ep20_taysonraygam_outro4.mp3` (Cô bé chèo đò): Lúc nãy đánh gấp quá, em chưa kịp chào. Em là cô bé chèo đò trong câu chuyện này. Tạm biệt bạn nhé! / The battle was so hurried that I never said hello. I am the young boat girl in this story. Goodbye, friend!
- `ep21_quangtrung1789_outro4.mp3` (Cậu bé dắt voi): Mình là cậu bé dắt voi, người cứ giục bạn nhanh lên đấy. Giờ mình đưa voi đi nghỉ đây. Tạm biệt bạn! / I am the young elephant keeper, the one who kept telling you to hurry. Now I am taking the elephants to rest. Goodbye!
