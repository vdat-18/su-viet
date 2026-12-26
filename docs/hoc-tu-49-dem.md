# Học gì từ "49 Đêm" cho Sử Việt

Ngày 26/12/2026. Dựa trên bốn bản nghiên cứu "49 Đêm" (chơi chương 1, đọc mã) và dữ liệu, mã, ảnh giao diện của ta; không chạy Godot. **Chưa thử với người chơi thật**: hiệu quả và công sức là ước đoán. Chỉ học ý tưởng, không lấy mã, tranh, tiếng, lời hay truyện của họ.

## Vì sao game đó cuốn
- **Dạy bằng tay trước, bằng lời sau.** Luật chính được chơi thử ngay ở mở đầu.
- **Mỗi chương là một câu hỏi về con người.** Đáp án dễ đoán bị gạch đi, người chơi phải xem lại manh mối mình đã gặp.
- **Một thắc mắc nhỏ đi xuyên các chương**, tới cuối mới hiểu.
- **Sai thì cảnh đổi và được thử lại**; gợi ý lần đầu mơ hồ, lần sau rõ.
- Chỗ yếu: mở đầu khoảng 5 phút nếu không bỏ qua, nhiều chữ.

## Ta đã làm tốt ngang hoặc hơn
- 34/38 tập có luật chơi riêng (32 luật tập, 2 trận thủy triều).
- Nhãn sử thật / truyền thuyết / hư cấu kèm nguồn ở Sử Ký; "49 Đêm" không ghi nguồn truyện dân gian.
- Thua không bị phạt; có cỡ chữ, hỗ trợ mù màu, chơi ngoại tuyến, song ngữ; không cần máy chủ.
- Hai chế độ (`docs/ui/17-hai-che-do.md`) đã đúng hướng: lịch sử nằm trong luật chơi.

## Chỗ ta thua
- Người mới đi qua 11 trang, khoảng 390 chữ, rồi mới được điều khiển (nếu không bấm bỏ qua).
- Khoảnh khắc hay nhất, thuyền lớn mắc cọc khi nước rút, đứng sau 12 tập khác. (Số tập dưới đây là số trong tên tệp, ví dụ `ep11`.)
- Khoảng 100 trò phụ đứng cạnh nhau, không trò nào trả lời "chơi tiếp để biết điều gì?".

## Năm thay đổi, xếp theo hiệu quả so với công sức

**1. Chơi ý chính trước khi nghe kể (M).** Tập 11, Bạch Đằng 938: xem "Lát cắt đầu tiên" bên dưới. Nếu đạt mới làm cho tập khác.

**2. Cửa vào tử tế (S).** Trang chủ chưa có ảnh và thẻ chia sẻ, nên gửi link qua Zalo, Facebook dễ trơ trọi.
- *Làm:* thêm thẻ `og:` và ảnh 1200x630 cảnh thuyền mắc cọc; đưa lên mạng bản sửa chờ service worker (đã có trong thư mục làm việc, bớt tối đa khoảng 4 giây lần đầu).
- *Tệp:* `tools/make_site.py`, `site/`. *Phải đúng:* ảnh ghi "cảnh trong game".
- *Kiểm tra:* dán link vào Zalo và Facebook thấy ảnh; đo lại lần tải đầu trước và sau.

**3. Mỗi tập một câu hỏi, đáp án dễ đoán bị gạch (M).** Tập 11: Hà, cậu lái đò (hư cấu), hỏi lúc đầu: "Cọc năm ấy giờ còn ở đâu?"
- *Người chơi:* thắng xong chọn trả lời. "Ở bãi cọc Yên Giang" bị gạch, vì bãi ấy chủ yếu thuộc trận 1288. Rồi chọn 2 trong 4 thẻ đã gặp để đỡ cho câu "Chưa ai chắc"; đúng một thẻ vẫn được ghi nhận. Phần này **thay** bốn dòng tóm tắt ở Kết quả. "Chơi thôi": chỉ còn một dòng gập.
- *Tệp:* thêm khối `question` vào `ep11_bachdang938.json`; `src/ui/results.gd`.
- *Phải đúng:* cọc năm 938 có trong sử sách nhưng bãi cọc chưa được xác nhận. Thẻ `c938_archaeology` đang mang nhãn "Truyền thuyết", dễ hiểu sai: cần nhãn thứ tư **"Còn tranh luận"** (`ui.json`, `truth_badge.gd`, `codex.gd`, `secrets.gd`, `make_site.py`). Khoảng 29 thẻ có lời kiểu này (tìm theo từ khoá) cần giáo viên rà.
- *Kiểm tra:* người chơi tự nói được "sách có chép, đất chưa tìm thấy chắc chắn".

**4. Một sợi chỉ cho cả game: "Làm sao ta biết?" (M, sau việc 3).** Mỗi tập để lại một dấu vết trong Sử Ký, không mở màn hình mới.
- *Chuỗi mẫu:* tập 1 có chuyện vua Hùng, chưa có bằng chứng tên vua → tập 2 mũi tên đồng là thật, nỏ thần là truyền thuyết → tập 3 các sách ghi năm khác nhau → tập 11 sách chép cọc, chưa có bãi cọc chắc chắn → tập 13 (Lê Hoàn, 981) sử chép cọc rất ngắn, còn bàn cãi → **tập 17 (Trần Hưng Đạo, 1288) có cả sách lẫn cọc khai quật**. Câu Hà hỏi trở lại ở đây: cọc 1288 đã tìm thấy, cọc 938 thì chưa chắc.
- *Người chơi:* cuối tập thấy một dòng dấu vết; ở tập 17 đặt hai dấu vết cạnh nhau.
- *Tệp:* `src/data/story_bridges.json` (thêm trường `trace`), `codex.gd`, `results.gd`. *Phải đúng:* chỉ dùng câu đã có trong thẻ và `docs/research/`.
- *Kiểm tra:* sau tập 11, hỏi "em muốn xem tiếp điều gì?"; có người nhắc tới cọc.

**5. Thua thì được mách đúng chỗ, từ mơ hồ tới rõ (S).** Tập 2, Cổ Loa: ba mẹo khi thua không nhắc kho tên, dù đó là mấu chốt của trận.
- *Người chơi:* thua lần đầu khi nỏ đã hết tên: "Lúc nào nỏ trên thành im tiếng?" Thua lần hai: "Đứng ở vòng vàng để tiếp tên", kho tên sáng trên bản đồ chuẩn bị. Thua vì lý do khác thì giữ mẹo cũ.
- *Tệp:* `src/game/rules/co_loa.gd`, `src/ui/results.gd`, `src/game/briefing_map.gd`. *Phải đúng:* bệ nỏ và kho tên là thiết kế game; trận này lấy cảm hứng từ truyền thuyết.
- *Kiểm tra:* người thua lần một có đổi cách chơi không; bài thử cho ba trường hợp thua.

Song song, **ngừng làm trò phụ mới**; sau mỗi trận chỉ mời một trò hợp bài (tập 11: xếp thế trận `bd938`). Giật trong trận là việc riêng, đo trước rồi sửa.

## Không lấy
- **Kinh dị, hù doạ:** game cho mọi lứa tuổi. Chỉ mượn sự chờ đợi: nhạc lặng đi trước khi nước rút.
- **Nhiều kết cục theo lựa chọn:** kết cục lịch sử không đổi theo người chơi.
- **Phòng chơi mạng, trò chuyện bằng giọng nói:** rủi ro cho trẻ em, tốn hàng tuần. Giữ hai người một máy.
- **3D, viền mực bằng shader toàn màn:** dễ làm trận đánh giật thêm.
- **Mở đầu dài, bảng 20 nút manh mối:** ta giữ dưới 1 phút và tối đa 4 thẻ.

## Lát cắt đầu tiên: "Con nước đầu tiên" (tập 11, tối đa 75 giây)
1. **Vào thẳng sông, nước cao.** Bóng ba cọc mờ dưới nước. Hà: "Thuyền họ to quá. Bắn thử xem!"
2. **Cách dễ nghĩ không ăn thua.** Tên bật khỏi giáp thuyền lớn. Thuyền đuổi theo, người chơi chèo nhử nó qua bãi cọc. Nó lướt qua, không sao cả: cọc còn chìm.
3. **Nhạc lặng, nước rút.** Cọc nhô lên, thuyền quay ra thì mắc lại: tiếng gỗ gãy. Bây giờ đánh mới ăn.
4. **Một trang duy nhất:** "Bạch Đằng, 938. Ngô Quyền giấu cọc dưới nước, chờ triều rút mới đánh." [Sử thật] "Hà và trận nhỏ này do game dựng." [Hư cấu] Rồi Hà hỏi câu về cọc. Vào trận như cũ; truyện vẫn nghe lại được.

Trúng đòn thì nước dâng lại, thử tiếp, không có màn thua. Cả hai chế độ đều có, luôn có nút bỏ qua.

- **Tệp:** mới `src/game/first_tide.gd` và `src/data/ui/first_tide.json`; vài dòng gắn vào `run.gd` (đợi người đang sửa tệp này xong), `story.gd`, `warmup.gd`. Dùng lại thuyền, cọc, `_impale`, đồng hồ triều và tranh `s3_stakes` sẵn có; cho thuyền vào gần bãi cọc vì thuyền nặng đi chậm. Cỡ M.
- **Phải đúng:** năm 938; Ngô Quyền đánh quân Nam Hán; cọc nhọn bịt sắt theo sử liệu; nhử lúc triều lên, đánh lúc triều rút. Không đặt lời mới vào miệng Ngô Quyền, không nêu số thuyền.
- **Thử:** 5 người chưa chơi, gồm trẻ em và người lớn, không giải thích gì. Đạt khi ít nhất 4 người tự nói được "phải đợi nước rút", cầm lái trong 10 giây từ lúc vào tập, và ít nhất 4 người muốn đánh tiếp. Thêm bài thử tự động: bỏ qua, trúng đòn, giảm chuyển động, cảm ứng, hai ngôn ngữ.
- **Nếu đạt:** cân nhắc đưa lên làm mở đầu cho người mới, thay bốn trang Ông Sử tự giới thiệu, rồi sách lật về trang đầu. **Nếu không đạt:** sửa hoặc bỏ lát cắt này trước khi làm việc 3 và 4.
