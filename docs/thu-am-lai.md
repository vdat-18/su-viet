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

## Cách gọi người chơi: "em" trong lời kể đã thu (2026-12-27)

Giao diện nay gọi người chơi là "bạn". 74 đoạn lời kể dưới đây đã thu âm với chữ "em", nên chữ trên màn hình **giữ nguyên** để khớp giọng đọc. Khi thu lại, đổi "em" thành "bạn" trong các câu này rồi sửa chữ trong JSON cùng lúc. Không có câu đố đã thu âm nào gọi người chơi là "em".

Ba đoạn đã thu khác cũng có chữ "em" nhưng đúng, không cần đổi: `ep07_maithucloan_phunghung_intro3` (em của Phùng Hưng), `ep25_dienbienphu1954_intro3` và `ep25b_1954_1973_intro3` (Hạnh tự xưng).

| Tệp | Câu có chữ "em" |
|---|---|
| `ep00_tiensu_dongson_intro0.mp3` | Chào em! |
| `ep00_tiensu_dongson_intro6.mp3` | Giờ đến lượt em! |
| `ep01_hongbang_intro0.mp3` | Chào em! (...) Em vừa mở trang đầu tiên: thời Hồng Bàng, câu chuyện xa xưa nhất của người Việt. |
| `ep01_hongbang_intro4.mp3` | Đến lượt em giữ làng nhé! |
| `ep02_aduongvuong_intro4.mp3` | Trong game, em hãy dùng cung nỏ giữ thành nhé! |
| `ep02_aduongvuong_outro0.mp3` | Trong game, em đã giữ được thành. |
| `ep03_trieuda_intro4.mp3` | Trong game, em hãy chặn một đội quân tiên phong hư cấu giữa màn sương núi. |
| `ep04_haibatrung_intro4.mp3` | Em hãy giúp quân khởi nghĩa đánh bại các đợt lính của thái thú và hạ chính Tô Định. |
| `ep04_haibatrung_outro3.mp3` | Em đã viết thêm một trang sử rồi đấy! |
| `ep04b_champa_intro5.mp3` | Đó là truyền thuyết, em hãy xem thẻ truyền thuyết để phân biệt với chuyện có thật. |
| `ep04b_champa_intro7.mp3` | Em hãy giúp Dara giữ bến và đánh bại thủ lĩnh chúng! |
| `ep04c_phunam_oceo_intro6.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep04c_phunam_oceo_outro0.mp3` | Đây chỉ là trò chơi, nhưng nó cho em thấy một thương cảng cần được bảo vệ để việc buôn bán diễn ra yên ổn. |
| `ep04c_phunam_oceo_outro2.mp3` | Đó là truyền thuyết ghi trong sử Trung Hoa, em đừng tin như sự thật chắc chắn nhé! |
| `ep06_lynamde_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep07_maithucloan_phunghung_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep07_maithucloan_phunghung_outro2.mp3` | Em hãy xem thẻ ghi chú để biết các cách chép nhé! |
| `ep08_khuc_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep10_duongdinhnghe931_intro3.mp3` | Con số ấy khó kiểm chứng, nên em hãy xem thẻ truyền thuyết nhé! |
| `ep10_duongdinhnghe931_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep11_bachdang938_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep11_bachdang938_outro3.mp3` | Em đã viết xong một trang sử. |
| `ep12_dinhbolinh_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep12_dinhbolinh_outro3.mp3` | Đó là chuyện còn đáng ngờ, nên em hãy xem thẻ truyền thuyết nhé! |
| `ep13_lehoan981_intro5.mp3` | Đến lượt em! (...) Chúc em may mắn! |
| `ep13_lehoan981_outro3.mp3` | Điều này chưa chắc chắn, nên em hãy xem thẻ ghi chú nhé! |
| `ep14_lythaito1010_intro5.mp3` | Đến lượt em bảo vệ đoàn người dời đô! |
| `ep14_lythaito1010_outro3.mp3` | Em đã hoàn thành màn mở đầu thời Lý! |
| `ep15_lythuongkiet1077_outro3.mp3` | Em đã giữ vững sông Như Nguyệt! |
| `ep16_diephong_mongnguyen_intro5.mp3` | Đến lượt em! |
| `ep16_diephong_mongnguyen_outro3.mp3` | Em đã giữ vững Thăng Long cùng quân dân nhà Trần! |
| `ep17_bachdang1288_intro5.mp3` | Đến lượt em! |
| `ep17_bachdang1288_outro1.mp3` | Em có nhận ra không? |
| `ep17_bachdang1288_outro3.mp3` | Em đã viết thêm một trang sử rực rỡ. |
| `ep17b_nhaho1400_intro5.mp3` | Đến lượt em: hãy thử giữ cổng thành! |
| `ep17b_nhaho1400_outro0.mp3` | Em giữ cổng thành rất giỏi! |
| `ep17b_nhaho1400_outro3.mp3` | Hẹn em ở màn sau! |
| `ep18_lamson1418_intro5.mp3` | Đến lượt em! |
| `ep18_lamson1418_outro3.mp3` | Em đã giúp viết nên một trang sử gian khổ mà vẻ vang! |
| `ep19_lethanhtong_intro5.mp3` | Trong màn chơi này, em hãy bảo vệ kinh thành trước một toán đạo tặc hư cấu. |
| `ep19_lethanhtong_outro3.mp3` | Em đã học được rất nhiều rồi đấy! |
| `ep19b_trinhnguyen_intro5.mp3` | Đây là cuộc chiến giữa người Việt với nhau, nên trong màn chơi này em không đứng về phe nào. (...) Em sẽ bảo vệ một ngôi làng ven sông trước toán cướp thừa lúc loạn lạc. |
| `ep19b_trinhnguyen_outro3.mp3` | Hẹn em ở bài sau! |
| `ep19c_namtien_intro6.mp3` | Em sẽ giúp họ giữ vững nơi dựng làng trước lũ cướp rừng và thú dữ, những kẻ thù cũng hư cấu. |
| `ep19c_namtien_outro4.mp3` | Hẹn em ở bài sau! |
| `ep20_taysonraygam_intro5.mp3` | Đến lượt em! |
| `ep20_taysonraygam_outro2.mp3` | Một trang sử mới của Tây Sơn đang chờ em phía trước. |
| `ep20_taysonraygam_outro3.mp3` | Em đã làm tốt lắm! |
| `ep21_quangtrung1789_intro5.mp3` | Đến lượt em! |
| `ep21_quangtrung1789_outro3.mp3` | Em đã hoàn thành chiến dịch mùa xuân Kỷ Dậu! |
| `ep21b_nhanguyen1802_intro2.mp3` | Sách sử chép hơi khác nhau về tên nước trong những năm đầu, nên em nhớ mốc 1804 là chắc nhất. |
| `ep21b_nhanguyen1802_intro3.mp3` | Dân gian kể chuyện chọn đất theo phong thủy, em xem thẻ truyền thuyết nhé! |
| `ep21b_nhanguyen1802_intro7.mp3` | Đến lượt em! |
| `ep21b_nhanguyen1802_outro1.mp3` | Ngày nay quần đảo này còn có tranh chấp giữa các nước, nên em xem kỹ thẻ nhé. |
| `ep21b_nhanguyen1802_outro5.mp3` | Trước khi đi tiếp, em hãy xem thẻ nhìn lại triều Nguyễn: có cả điểm được khen lẫn điểm bị phê phán. (...) Em đã hoàn thành màn đường thiên lý! |
| `ep22_phapxamluoc1858_intro5.mp3` | Nhiệm vụ của em: giữ vững bờ biển Đà Nẵng và hạ soái hạm dẫn đầu. |
| `ep22_phapxamluoc1858_outro3.mp3` | Các phong trào yêu nước vẫn nối tiếp nhau, em sẽ gặp họ ở màn sau! |
| `ep23_yeunuoc_dautranh_intro5.mp3` | Nhiệm vụ của em: giữ ngọn đèn lớp học sáng suốt đêm giông. |
| `ep23_yeunuoc_dautranh_outro3.mp3` | Chuyện của em còn nhiều trang phía trước! |
| `ep23a_yenthe_intro3.mp3` | Cháu xin dẫn em đi! |
| `ep23a_yenthe_intro5.mp3` | Đến lượt em! |
| `ep23a_yenthe_outro4.mp3` | Em hãy xem thẻ ý nghĩa nhé! |
| `ep23b_1930_intro8.mp3` | Nhiệm vụ của em: giữ bếp lửa sân đình cháy qua trận mưa giông. |
| `ep24_cachmang1945_intro4.mp3` | Nhiệm vụ của em: đưa lá cờ đến Ba Đình qua những cơn lốc. |
| `ep24_cachmang1945_outro3.mp3` | Còn nhiều thử thách phía trước, nhưng em đã chứng kiến một trang sử lớn! |
| `ep24b_khangchien1946_intro9.mp3` | Nhiệm vụ của em: giúp bộ đội chiếm cứ điểm Đông Khê. |
| `ep25_dienbienphu1954_intro4.mp3` | Nhiệm vụ của em: mở đường cho đoàn dân công và chiếm cứ điểm Đồi A1. |
| `ep25b_1954_1973_intro4.mp3` | Nhiệm vụ của em: bảo vệ đoàn vận tải qua mưa lũ và đá lở để con đường thông suốt. |
| `ep26_thongnhat1975_intro4.mp3` | Nhiệm vụ của em: giữ vững chiếc cầu trước những đợt sạt lở để con đường thông suốt. |
| `ep26b_1976_1989_intro8.mp3` | Đến lượt em! |
| `ep27_doimoi1986_intro4.mp3` | Nhiệm vụ của em: bảo vệ vụ mùa và phiên chợ khỏi những đợt bão lũ. |
| `ep27_doimoi1986_outro3.mp3` | Em hãy nhớ các mốc chính và tiếp tục tò mò nhé! |
| `guide_prologue0.mp3` | Chào em! |
| `guide_prologue2.mp3` | Nếu em thất bại, cuốn sách chỉ tua lại để em học thêm, không có gì đáng sợ cả. |
