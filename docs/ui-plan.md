# Kế hoạch cải thiện giao diện Sử Việt

Tài liệu này gộp sáu bản rà soát giao diện và 15 tài liệu thiết kế trong `docs/ui/` thành một kế hoạch làm việc. Chưa có dòng code nào được sửa. Mỗi gói việc bên dưới đủ nhỏ để giao cho một subagent.

Cách đọc mã phát hiện: chữ cái là bản rà soát, số là thứ tự trong `ui_audit_results.json`. `M` = tham chiếu thị trường, `N` = điều hướng, `S` = hệ thiết kế, `B` = giao diện trận đánh, `R` = dễ đọc và trợ năng, `V` = nhìn bản web thật. Công sức `S / M / L` là ước lượng của người viết kế hoạch, chưa ai đo.

## 1. Tóm tắt

- **Hôm nay:** nền tảng tốt (bảng màu tranh Đông Hồ, khung giấy, HUD sơn then, trợ năng đầy đủ) nhưng chất tranh dân gian dừng ở hình minh hoạ. Nút, thẻ, kết quả, HUD là các ô be phẳng giống nhau; màn hình truyện là phần đẹp nhất (V).
- **Ba chỗ người chơi vấp nhiều nhất:** trận đánh bị chữ che (ảnh `33_boss_fight_clutter_1280.png`: 3 bảng, 2 thông báo, 1 băng chữ giữa màn, hộp thoại, chữ combo tràn mép); điện thoại nhận bố cục máy tính thu còn 54% (ảnh `50_menu_844.png`: nút `VI` đang chọn trông như bị khoá, phụ đề vàng sẫm khó đọc); trận đánh trên điện thoại có hai dải đen và nút bấm đè lên sân (ảnh `52_fight1_844.png`).
- **Hướng đã chọn:** "Một tờ tranh, năm màu mực": mọi màn hình là một tờ tranh in mộc bản; giấy là nền, ván khắc là thứ bấm được, triện son đánh dấu thứ đã đạt, sơn then cho thứ nổi trên tranh.
- **Năm thay đổi người chơi thấy rõ nhất:**
  1. Mọi nút thành "ván khắc" có cạnh dày, lún xuống khi bấm; tờ giấy sáng hơn nền; thanh cuộn, thanh trượt hết màu xám mặc định (đổi một lần ở bộ đồ nghề, gần như mọi màn hình cùng đổi).
  2. Màn hình mở đầu lộ lại bức tranh, một nút đỏ duy nhất, tranh "biết thở" vài giây.
  3. HUD trận đánh gọn thành một hàng sơn then; nút Tuyệt kỹ tự là đồng hồ nạp; đòn đánh có vết khắc, hạ xong một đợt có dấu triện.
  4. Thẻ Phúc có biểu tượng và độ hiếm đọc được không cần màu; màn Kết quả thành "tờ tranh mừng công", thắng và thua khác hẳn nhau.
  5. Khám phá và các trò chơi phụ có ô tranh, dấu "đã thử", cùng một khung đầu trang và cùng một kiểu kết thúc.

## 2. Điểm mạnh nên giữ

- **Vòng chơi chính ngắn:** từ lúc mở game đến trận đầu tối thiểu 3 lần bấm; luôn có đúng một nút đỏ chính và tiêu điểm bàn phím đặt sẵn trên nó (N, M).
- **Trợ năng:** ba cỡ chữ, chế độ dễ đọc, tương phản cao, bảng màu cho người mù màu, giảm chuyển động theo hệ điều hành, đọc to câu hỏi; trạng thái không dựa vào màu đơn thuần (`UI.mark`, `Pal.pick`) (S, R).
- **Điều khiển cảm ứng trong trận:** cần gạt nổi dưới ngón tay, tay trái, cỡ S/M/L, kích thước tính theo điểm ảnh thật, tôn trọng vùng an toàn (M, B).
- **Phản hồi trong trận:** hệ thống báo trước đòn đánh, thanh máu trùm có vạch giai đoạn, khựng hình, rung, khoảnh khắc hạ trùm (B, V).
- **Kỷ luật code:** 158 màn hình dùng `UI.page`, 1015 lời gọi `UI.button` so với 18 nút tự tạo; 7.761 khoá chữ đủ cặp vi/en; HUD nướng vào một atlas cho máy yếu (S, R).
- **Nhãn trung thực** (Sự thật / Truyền thuyết / Hư cấu của game) có mặt ở Sử Ký, kết quả, hội thoại và cả thanh trùm (V, B).
- **Màn hình truyện và lời kết** đã đạt chất tranh Đông Hồ; bảng câu đố rõ ràng và tử tế (V).

## 3. Hướng thiết kế

Chi tiết đầy đủ: [`docs/ui/00-huong-thiet-ke.md`](ui/00-huong-thiet-ke.md). Màu phẳng như in, cạnh cứng, đường viền mực luôn thấy, bản in thứ hai lệch nhẹ. Không chuyển màu, không phát sáng, không kính mờ.

| Phần | Quyết định |
|---|---|
| Màu giữ nguyên giá trị | `PAPER` `f4e6c8`, `PAPER_DARK` `e6d2a5`, `INK` `3b2416`, `RED` `b8321f`, `INDIGO` `2b3a67`, `GOLD` `d9a12b`, `GOLD_TEXT` `705314`, `GREEN` `3f6b3a`, `HUD_BG` `1c1412` |
| Màu thêm mới | `PAPER_LIGHT` `fbf3dd` (mặt tờ giấy, thẻ), `PAPER_SHADE` `cdb583` (cạnh ván), `INK_SOFT` `6a4f38` (thay mọi chữ mực làm mờ), `RED_DEEP`, `GOLD_LIGHT`, `GREEN_DEEP`, `JADE` `5aa888`, ba màu loang `WASH_*` để gom nhóm |
| Quy ước màu | Hành động là đỏ, trạng thái đang chọn là chàm; vàng chỉ để tô và viền, không làm chữ trên giấy |
| Chữ | Phudu 700 cho tiêu đề ngắn (từ 26 trở lên, tối đa 2 dòng); Be Vietnam Pro cho mọi thứ còn lại; không thêm phông |
| Thang cỡ chữ | 84 tên game, 38 tiêu đề trang, 28 tiêu đề mục, 24 đọc truyện, 22 thân bài, 18 chú thích, 16 chỉ cho số phiên bản và nguồn |
| Hình khối | Bo góc 8 / 12 / 14; viền mực 2 / 3 / 4, không có viền 1 đơn vị; hai kiểu bóng cứng: cạnh ván 4 đơn vị cho thứ bấm được, bản in lệch (3, 3) cho thứ không bấm |

- **Hoạ tiết** (tất cả vẽ bằng code, nướng một lần): dải hồi văn và mây cuộn, triện son vuông xoay -4 độ, bảng sơn then viền vàng, chữ in lệch hai màu, bộ biểu tượng nét mực 24x24. Mỗi màn hình tối đa ba loại hoạ tiết, ba dấu triện, một tờ giấy không lồng trong tờ giấy khác.
- **Chuyển động:** bấm 0,10 giây, hiện 0,18 giây, tờ giấy vào 0,32 giây, phần thưởng 0,50 giây mỗi nhịp; trượt tối đa 16 đơn vị; không nảy trên thứ có chữ; chuỗi thưởng tối đa 1,2 giây và bỏ qua được; bấm luôn có hiệu lực từ khung hình đầu.
- **Âm thanh giao diện:** dùng lại các tệp `sfx_*.wav` đang có; tiếng "cộp" đóng triện là `stake`; không có gì lặp vòng.

## 4. Nguyên tắc

Mỗi gói việc phải qua được tám điều kiểm được dưới đây.

1. **Chạm được:** mọi nút cao ít nhất 56 đơn vị, cách nhau ít nhất 8 (nên 12); tệp `*.smalltargets.txt` của `tools/smoke_ui.sh` phải rỗng.
2. **Trẻ 9 tuổi đọc được trên điện thoại:** hướng dẫn và đáp án từ 22 đơn vị, chú thích từ 18, không gì dưới 16; không làm mờ chữ bằng độ trong suốt; cặp chữ và nền phải nằm trong bảng tương phản của tài liệu 00 (từ 4,5:1).
3. **Song ngữ:** mọi chữ mới có đủ vi và en (`python tools/check_ui_strings.py` sạch); bố cục phải vừa ở chế độ song ngữ; không gọi `to_upper()` trên chữ tiếng Việt.
4. **HUD tiết chế:** chỉ một hàng bảng sơn then trên cùng; chữ trên HUD từ 18; không thêm thứ gì sáng nhấp nháy khi đứng yên.
5. **Tôn trọng giảm chuyển động và hiệu ứng thấp:** khi `ACCESS.reduce_motion()` bật thì không còn tween vị trí, tỉ lệ, góc xoay; `low_fx` thêm: không hạt, không chữ in lệch; mỗi gói có phép thử cho việc này.
6. **Chỉ vẽ bằng code:** StyleBox, SVG nướng trong code, `_draw`. Không ảnh sinh bằng mô hình, không tải tài nguyên về, không phông mới.
7. **Không đụng chữ lịch sử:** nội dung lịch sử, câu đố và các chuỗi đã qua giáo viên duyệt giữ nguyên; chuỗi giao diện mới phải ghi rõ trong gói việc.
8. **Một nút đỏ mỗi màn hình; đang chọn không bao giờ vẽ như bị khoá:** dùng `UI.selected`, không dùng `disabled = true` để chỉ lựa chọn hiện tại.
9. **Sơn, không dời:** chỉnh trung tâm chỉ đổi màu, viền, bóng, texture; lề trong, kích thước tối thiểu và cỡ chữ giữ nguyên để bố cục cũ không xô lệch.
10. **Máy yếu:** không shader trong menu, không `_process` mới, không vòng lặp khi đứng yên (một ngoại lệ đang chờ quyết định, xem mục 5, xung đột A).

## 5. Các giai đoạn

**Luật làm song song cho mọi giai đoạn**

- `src/ui/ui.gd` và `src/game/run.gd`: mỗi lúc chỉ một gói được sửa. Hai gói cùng liệt kê một tệp thì chạy nối tiếp.
- Các tệp dùng chung khác cũng phải xếp hàng: `tools/smoke_ui_driver.gd` (các gói 03-4, 04-4, 08-5, 10-4, 12-1, 13-2, 14-2), `src/main.gd` (01-T4 rồi 08-4), `src/game/touch_controls.gd` (03-3 rồi 08-3), `src/core/access.gd` (01-T4 rồi 13-3), `tests/phone_menu_tests.gd` (04-4, 13-2), `tests/soak_tests.gd` (09-4).
- Hàng chờ của `run.gd` theo đúng thứ tự: 03-3 (thẻ tập điều khiển) → 08-2 (HUD) → 09-5 (nối hiệu ứng đòn đánh) → 13-5 (tạm dừng).
- Sau Giai đoạn 0, các giai đoạn 1 đến 7 không phụ thuộc nhau về code ngoài các hàng chờ trên. Thứ tự dưới đây là thứ tự ưu tiên duyệt và gộp; nếu đủ subagent thì có thể mở nhiều giai đoạn cùng lúc.
- Đang có việc dở của phiên khác trong thư mục làm việc (`src/ui/bai_choi.gd`, `src/core/co_ganh_logic.gd`, bốn tệp JSON dữ liệu): không gói nào được đụng tới chúng khi chưa hỏi.

### Giai đoạn 0: Bộ đồ nghề chung (bắt buộc xong trước, phần lớn nối tiếp)

**Mục tiêu:** thêm màu, thang chữ và các mảnh ghép dùng chung để 14 tài liệu còn lại có thứ mà gọi. **Người chơi thấy:** gần như mọi màn hình đổi dáng dù chưa màn hình nào bị sửa: nút có cạnh ván, tờ giấy sáng lên, vòng tiêu điểm rõ, thanh cuộn và thanh trượt màu mực, chú thích hết mờ, tiêu đề trang in hai màu.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 0-1 Dựng khung | `01` T0 | `src/ui/ui.gd`, mới `src/ui/ui_skin.gd`, mới `src/ui/ui_parts.gd` | S | (nền cho mọi gói) | Toàn bộ bài thử vẫn qua; không đổi gì nhìn thấy |
| 0-2 Lớp da | `01` T1, kèm ba biểu tượng `kite`, `hand`, `keys` của `03` việc 1 | `src/ui/ui_skin.gd`, mới `tests/ui_skin_tests.gd` | M | M10 | Mọi mảnh nướng được khi chạy không cửa sổ; gọi lần hai trả đúng texture đã lưu; tổng dung lượng dưới trần 1,5 MB |
| 0-3 Mảnh ghép | `01` T3 | `src/ui/ui_parts.gd`, mới `tests/ui_parts_tests.gd` | M | S4, V10, S11 (phần thẻ) | `selected(b)` không khoá nút; `enter` / `stamp` không tạo tween khi giảm chuyển động; triện tối thiểu 56 |
| 0-4 Theme và ván khắc | `01` T2 | `src/ui/ui.gd`, mới `tests/ui_kit_tests.gd` | L | M10, S9, R6, S8, R7 (chữ mờ), V10 (thanh trượt, thanh cuộn) | Bảy màu chữ của bốn loại nút đều đạt 4,5:1; kích thước tối thiểu và lề nút bằng giá trị cũ ở 100 / 115 / 130; ảnh `vi_explore`, `vi_settings`, `vi_shop` như tài liệu mô tả |
| 0-5 Vệ tinh và mũi tên quay lại | `01` T4 | `src/main.gd`, `src/ui/hint_layer.gd`, `src/core/access.gd`, `src/core/sfx.gd`, `src/ui/keynav.gd`, `src/ui/gallery.gd`, 7 bài thử tìm nút quay lại bằng chữ, mới `tests/ui_contrast_tests.gd`, và hàm `page()` trong `src/ui/ui.gd` | M | S7 (màu nhãn truyền thuyết), S14 (âm bấm), R7 | Bảng tương phản của 00 đạt hết; tiêu điểm đầu trang vẫn không rơi vào nút quay lại; thông báo đục và có dấu hình |
| 0-6 Cỡ chữ 115 cho điện thoại mới | `00` mục 3 (chưa tài liệu nào nhận việc này) | `Platform.defaults_for()` và bài thử của nó | S | R1, S2, M1 (một phần) | Lưu mới trên điện thoại có `text_scale` 115; lưu cũ không đổi; `phone_menu_tests` qua |
| 0-7 Ảnh chụp đúng cỡ điện thoại | không có tài liệu; theo R3 | `tools/smoke_ui_driver.gd` | S | R3 | Nhật ký ghi kích thước nội dung khác nhau cho 1280x720 và 844x390 (hiện mọi thư mục đều là 1280x720) |

**Thứ tự bắt buộc:** 0-1 một mình trước tiên. Sau đó 0-2, 0-3, 0-4 chạy cùng lúc (ba tệp khác nhau; 0-4 có đường lùi khi lớp da chưa xong). 0-5 chỉ bắt đầu khi 0-4 đã gộp vì cùng sửa `ui.gd`. 0-6 và 0-7 chạy song song với 0-2 đến 0-4.
**Chạy song song:** 0-2 ‖ 0-3 ‖ 0-4 ‖ 0-6 ‖ 0-7; còn lại nối tiếp.
**Cổng:** chạy lại toàn bộ bài thử, chụp lại mọi màn hình (vi, en, chữ lớn, hiệu ứng thấp, hai cỡ), chủ dự án xem trước và sau rồi mới mở các giai đoạn tiếp. Không giai đoạn nào sau đây được sửa `ui.gd`; cần thêm gì thì báo người giữ bộ đồ nghề.

Tài liệu 01 nói rõ những màn hình **chưa đổi** sau giai đoạn này: HUD và nút cảm ứng trong trận, các màn hình không dùng `UI.page()` (menu, truyện, lần đầu, thẻ nâng cấp, câu đố), các nút tự vẽ trạng thái riêng, 60 chỗ ghi đè khung bằng `UI.box(...)`. Chúng đổi ở giai đoạn riêng của mình.

### Giai đoạn 1: Màn hình mở đầu và những phút đầu tiên

**Mục tiêu:** năm giây đầu phải nói "đây là một trò chơi hành động trong tranh dân gian". **Người chơi thấy:** bức tranh hết bị phủ nâu, tên game in ba nước, một nút đỏ Bắt đầu, ánh nắng lấp lánh và ba cánh chim vài giây rồi tự đứng yên; lần đầu chơi trả lời từng câu một, mỗi câu được đóng một dấu triện; thẻ tập điều khiển trong trận có chấm tiến độ và hình phím.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 1-1 Tranh nền sống | `02` T1 | mới `src/ui/title_scene.gd`, mới `tests/title_scene_tests.gd` | M | V11 (tranh bị che) | 200 lần `step()` không tăng số nút; đồng hồ tự dừng sau 80 nhịp yên; giảm chuyển động thì không có đồng hồ |
| 1-2 Khay "Hôm nay" | `02` T2 | `src/ui/home_strip.gd`, `tests/home_strip_tests.gd` | M | M3, N6 (trùng lặp Tiếp tục) | Các ca cũ qua nguyên vẹn; chế độ menu không có thẻ dẫn tới "story"; cao tối đa 150 ở 100 và 130% |
| 1-3 Bố cục menu, tên game, lối vào | `02` T3 | `src/ui/menu.gd`, mới `src/data/ui/menu.json`, mới `tests/menu_tests.gd` | L | M3, N6, V11, M12, S6, S4 | Không nút nào đè vùng mặt người chèo và mặt trời; nút ngôn ngữ đang chọn không bị khoá; tối đa 16 nút ngoài khay; Bắt đầu có tiêu điểm sau 2 khung hình |
| 1-4 Rà và chỉnh | `02` T4 | chỉ hằng số trong `title_scene.gd` | S | | Bài thử xanh; chụp lại bốn chế độ ở hai cỡ |
| 1-5 Tấm vé ba dấu triện | `03` việc 2 | `src/ui/first_run.gd` | M | N11 (một phần), V10 | `first_minutes_tests`, `phone_menu_tests` qua không sửa; mỗi bước đúng một nút đỏ |
| 1-6 Thẻ tập điều khiển | `03` việc 3 | `src/game/run.gd` (ba đoạn), `src/game/touch_controls.gd` | S | M10 (một chỉ dẫn mỗi lúc) | `touch_hud_tests` qua; chữ hướng dẫn không bị dựng lại qua 30 lần cập nhật HUD |
| 1-7 Bài thử luồng và ảnh | `03` việc 4 | mới `tests/first_run_flow_tests.gd`, `tools/smoke_ui_driver.gd` | S | | Ảnh ba bước ở hai cỡ |

**Chạy song song:** 1-1 ‖ 1-2 ‖ 1-5 ‖ 1-6 ‖ 1-7; 1-3 sau 1-1 và 1-2; 1-4 cuối. Gói 1-6 là gói đầu tiên trong hàng chờ `run.gd`.
**Chưa khớp:** bản rà soát muốn 4 đến 6 lựa chọn trên màn hình mở đầu (M3, N6); tài liệu 02 cho phép tới 16 nút ngoài khay vì ba bộ bài thử cần dải thẻ hiện sẵn. Tài liệu 03 giữ đủ ba câu hỏi (N11 muốn hỏi ít hơn và cho xem màn hình mở đầu trước) và không đổi chuỗi nào, nên lời nhắc sai thiết bị (V15, B15, M7) vẫn còn.

### Giai đoạn 2: HUD trận đánh và cảm giác đòn đánh

**Mục tiêu:** nhìn thấy trận đánh, và mỗi đòn có sức nặng. **Người chơi thấy:** bốn hộp đen lệch nhau thành một hàng sơn then thẳng; thanh máu và thanh tuyệt kỹ có biểu tượng; nút Tuyệt kỹ trên điện thoại có vòng vàng chạy quanh khi nạp; đòn trúng là một nhát khắc, số sát thương gộp lại, đường ngắm của cung thủ dày hơn; băng chữ không còn che người hùng; máu thấp có khung cảnh báo; hạ xong một đợt có dấu triện rồi mới tới câu đố.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 2-1 Hình HUD | `08` T1 | `src/game/hud_skin.gd`, mới `tests/hud_skin_sprites_tests.gd` | M | B8 | Mọi khoá trả vùng ảnh đã lưu; `test_hud_skin` qua |
| 2-2 Bố cục HUD | `08` T2 | `src/game/run.gd`, mới `tests/hud_layout_tests.gd` | L | B8, M2, B2 (một phần), V1 (một phần), M9 (một phần) | Các bảng cùng mép trên 8; mọi nhãn HUD từ 18; đúng một nút lệnh ở trạng thái đang chọn |
| 2-3 Nút cảm ứng | `08` T3 | `src/game/touch_controls.gd` | M | M6, B9 | `test_touch_layout`, `touch_hud_tests` qua; đổi mức nạp chỉ vẽ lại nút Tuyệt kỹ |
| 2-4 Thanh mục tiêu và thông báo | `08` T4 | `src/game/target_watch.gd`, `src/main.gd` (`toast`) | S | B1 (một phần), R13 (chưa) | Bốn thông báo thì còn ba; thông báo xanh có biểu tượng |
| 2-5 Ảnh trận đánh | `08` T5 | `tools/smoke_ui_driver.gd` | S | | Mỗi cấu hình có hai ảnh trận có chữ thật |
| 2-6 Vết đòn và số | `09` T1 | mới `src/game/hit_fx.gd`, mới `tests/hit_fx_tests.gd` | M | B11 | 500 lời gọi không làm phình bể chứa; hai số cùng mục tiêu trong 0,25 giây gộp làm một |
| 2-7 Báo trước và nét vẽ quân | `09` T2 | `src/game/draw_kit.gd`, `unit.gd`, `elites.gd`, `flagship_boss.gd`, `boss_art.gd` | M | B5 | Các bộ thử trùm, tinh binh, chi phí khung hình qua; hai loại vòng vẫn phân biệt được trong ảnh xám |
| 2-8 Nhịp HUD | `09` T3 | mới `src/game/battle_hud_fx.gd`, bài thử của nó, `src/data/ui/combat.json` | M | M8, B12, V12, B4 | Khung máu thấp ẩn lúc đầu, hiện khi `set_low(true)`; hai khoá chữ mới đủ vi và en |
| 2-9 Ngân hàng khựng hình | `09` T4 | `src/core/fx.gd`, `tests/soak_tests.gd` | S | | Mười lần khựng trong một giây cộng lại không quá 0,30 giây |
| 2-10 Nối dây | `09` T5 | `src/game/run.gd` | L | B7, B4, B11 | Sau đòn cuối 0,5 giây vẫn đang "play", tới 1,2 giây đã sang câu đố; băng chữ không che người hùng |

**Chạy song song:** 2-1 ‖ 2-4 ‖ 2-5 ‖ 2-6 ‖ 2-7 ‖ 2-8 ‖ 2-9. 2-3 sau gói 1-6 (cùng `touch_controls.gd`). 2-2 sau 2-1 và sau 1-6. 2-10 sau 2-2 và sau 2-6 đến 2-9. 2-4 sau 0-5 (cùng `main.gd`).
**Chưa khớp, cần biết trước khi giao việc:**

- Ba bản rà soát (B6, R12, V3) coi dải đen và nút đè sân trên điện thoại là lỗi lớn; tài liệu 08 giữ nguyên khung 16:9. Giai đoạn này **không** sửa điều đó.
- Rà soát muốn một kênh thông báo duy nhất có hàng chờ và ưu tiên (B1, V1); tài liệu 08 chỉ giới hạn ba thông báo và thêm biểu tượng. Hộp thoại che sân (B3), thông tin còn thiếu như số địch còn lại, vạch triều (B10), HUD người chơi thứ hai (B13): trong các phần đã đọc, chưa thấy tài liệu nào nhận.
- Rà soát muốn chữ HUD trên điện thoại từ 22 đến 24 (M2, B2); tài liệu 08 đặt sàn 18.

### Giai đoạn 3: Thẻ Phúc, câu đố và màn Kết quả

**Mục tiêu:** khoảnh khắc nhận thưởng phải đẹp nhất, không phải nhạt nhất. **Người chơi thấy:** ba lá thẻ giấy có biểu tượng mộc bản, độ hiếm phân biệt được cả khi in xám, bấm cả lá để chọn và lá được chọn nhận dấu triện; Vững vàng / Liều lĩnh trông như một lựa chọn; câu đố như Ông Sử đang hỏi; thắng trận có sao in hai nước rồi đóng triện, thua trận không có sao xám và hàng số không.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 3-1 Mặt thẻ | `10` việc 1 | mới `src/ui/card_face.gd`, mới `tests/card_face_tests.gd` | M | M5, B14, V5 | Mọi thẻ trong dữ liệu khớp 1 đến 2 biểu tượng; không còn mã màu viết tay trong tệp |
| 3-2 Màn chọn thẻ và Vững / Liều | `10` việc 2 | `src/ui/upgrade_panel.gd`, `src/data/ui/boons.json`, mới `tests/upgrade_look_tests.gd` | M | M5, B14, V5 | Bốn bộ thử cũ qua không sửa; vừa khung ở song ngữ, hai cỡ, chữ 100 và 130 |
| 3-3 Câu đố | `10` việc 3 | `src/ui/quiz_panel.gd`, mới `tests/quiz_look_tests.gd` | M | (giữ điểm mạnh V) | Bốn bộ thử cũ qua; nút Tiếp tục là nút đỏ; phần giải thích cuộn vào tầm nhìn |
| 3-4 Ảnh các bảng | `10` việc 4 | `tools/smoke_ui_driver.gd` | S | | Bốn ảnh bảng cho mỗi chế độ ở hai cỡ |
| 3-5 Tờ tranh mừng công | `11` T1 | mới `src/ui/result_print.gd`, mới `src/data/ui/results_print.json`, bài thử | M | V7 | Thua thì không có sao và triện; chuỗi thưởng xong trong 1,3 giây, bấm phím là xong ngay |
| 3-6 Bố cục Kết quả | `11` T2 | `src/ui/results.gd` | L | V7, N3 (phần hàng nút) | Không còn khung lồng khung; điện thoại thấy ít nhất 8 dòng tóm tắt; một nút đỏ |
| 3-7 Ma trận bố cục | `11` T3 | mới `tests/result_layout_tests.gd` | S | | vi / en x thắng / thua x hai cỡ x ba cỡ chữ đều trong khung |
| 3-8 Làm phẳng hai khung con | `11` T4 | `src/ui/tip_card.gd`, `src/ui/classroom.gd` (chỉ `code_panel`) | S | V7 | Bài thử riêng của hai tệp qua; không còn mã màu `fff4d6` |

**Chạy song song:** 3-1 ‖ 3-3 ‖ 3-5 ‖ 3-8; 3-2 sau 3-1; 3-6 sau 3-5, song song với 3-7; 3-4 sau 3-2 và 3-3.
**Chưa khớp:** lỗi phím A và D vừa di chuyển vừa trả lời câu đố (V2, mức cao, việc nhỏ) không nằm trong tài liệu 10. Đề xuất thêm một gói nhỏ sửa `quiz_panel.gd` ngay trước 3-3 (cùng tệp nên nối tiếp); xem câu hỏi 4. Chuỗi bốn bảng liên tiếp giữa hai đợt (V6) và việc ghé Cửa hàng làm mất nút "Bài tiếp theo" (N3) cũng chưa có tài liệu.

### Giai đoạn 4: Khám phá và chọn bài

**Mục tiêu:** 136 cánh cửa thành một sạp tranh có nhóm, và con đường học thấy rõ mình đang ở đâu. **Người chơi thấy:** Khám phá có ô tranh, ba màu loang cho Học / Chơi / Tìm hiểu, dấu "Đã thử" đóng lên trò vừa chơi; bản đồ hành trình có đường mực vàng tự chạy tới bài kế; danh sách bài như tranh treo trên dây, bài đang chọn viền đỏ.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 4-1 Logic và chuỗi | `04` việc 1 | `src/core/explore_logic.gd`, `src/data/ui/hub.json`, mới `tests/hub_progress_tests.gd` | S | N7 | `explore_tests.gd` qua không sửa; năm khoá mới đủ vi và en |
| 4-2 Mảnh ghép sạp tranh | `04` việc 2 | mới `src/ui/hub_parts.gd` | M | S11 | Mọi tệp tranh dùng làm ô đều đã có sẵn và trên 40 KB; ô cao từ 56 ở chữ 100 và 130 |
| 4-3 Màn Khám phá | `04` việc 3 | `src/ui/explore.gd` | L | N7, S11, V14 | Ba bộ thử cũ qua; một nút đỏ; không còn ô be trên nền be |
| 4-4 Bài thử và ảnh | `04` việc 4 | `tests/explore_tests.gd`, `tests/phone_menu_tests.gd`, `tools/smoke_ui_driver.gd` | S | | Tối đa hai dấu triện; ảnh khay mở và ảnh tìm kiếm |
| 4-5 Đường hành trình | `05` T1 rồi T2 | `src/ui/journey.gd`, `src/data/ui/journey.json`, mới `tests/journey_map_tests.gd` | M + S | N4 (một phần) | Hai bài xong thì hai nút có triện; giảm chuyển động thì không tween vị trí |
| 4-6 Thẻ dòng thời gian | `05` T3 | `src/ui/timeline.gd`, mới `tests/timeline_cards_tests.gd` | M | V13 | Chỉ thẻ đang chọn có viền đỏ 4; tiêu đề không quá 2 dòng |
| 4-7 Thước năm | `05` T4 | `src/ui/yearline.gd`, mới `tests/yearline_paint_tests.gd` | M | | Tệp qua phép thử màn hình đứng yên; một nút đỏ |

**Chạy song song:** 4-1 ‖ 4-2 ‖ 4-5 ‖ 4-6 ‖ 4-7; 4-3 sau 4-1 và 4-2; 4-4 sau 4-3.
**Chưa khớp:** rà soát điều hướng muốn gộp hai màn chọn bài làm một và lập màn "Doanh trại" cho vũ khí, độ khó, cửa hàng, bản lĩnh (N1, N4). Tài liệu 04 và 05 chỉ làm đẹp, giữ nguyên cấu trúc.

### Giai đoạn 5: Truyện và chuẩn bị trận

**Mục tiêu:** hai màn hình trước mỗi trận cùng chất với phần còn lại. **Người chơi thấy:** truyện mở ra như một cuốn thư có hai trục sơn then; nhãn Sự thật / Truyền thuyết / Hư cấu cùng một kiểu ở mọi nơi; màn chuẩn bị trận có bản đồ in năm màu mực, chọn đội hình thì quân cờ trượt tới vị trí mới.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 5-1 Tờ cuốn thư | `06` T1 | mới `src/ui/story_scroll.gd`, bài thử | M | | Mở xong không còn tween; tương phản cao thì bỏ bản in lệch |
| 5-2 Nhãn trung thực | `06` T2 | mới `src/ui/truth_badge.gd`, bài thử | S | S7 | Ba loại ba màu nền khác nhau, đều đạt 4,5:1 |
| 5-3 Bố cục truyện rồi chuyển động | `06` T3 rồi T4 | `src/ui/story.gd`, mới `tests/story_layout_tests.gd` | M + S | (một phần R10) | Mọi bài thử truyện cũ qua; hai nút cách nhau từ 12; giảm chuyển động thì chữ hiện đủ ngay |
| 5-4 Ảnh truyện | `06` T5 | `tools/layout_audit.gd` | S | | Có bộ ảnh truyện 844x390 (hiện chưa có) |
| 5-5 Sơ đồ đội hình | `07` T1 | mới `src/game/briefing_art.gd` | S | V8 | Sáu sơ đồ 96x96, gọi lần hai trả cùng một ảnh |
| 5-6 Bản đồ in | `07` T2 | mới `src/game/briefing_map.gd` | M | V8 | Không chạy `_process`; giảm chuyển động thì không tween |
| 5-7 Bàn quân cơ | `07` T3 | `src/game/briefing.gd`, `src/data/ui/tactics.json` | M | V8, R4, V15 (một phần) | Bốn bộ thử cũ qua; một nút đỏ; bản cảm ứng không còn "(Enter)" |
| 5-8 Bài thử và ảnh điện thoại | `07` T4 | mới `tests/briefing_ui_tests.gd` | S | | Mọi nút từ 56, mọi chữ từ 18 |

**Chạy song song:** 5-1 ‖ 5-2 ‖ 5-4 ‖ 5-5 ‖ 5-6 ‖ 5-8; 5-3 sau 5-1 và 5-2; 5-7 sau 5-5 và 5-6.
**Chưa khớp:** bản rà soát bằng mắt đánh giá màn hình truyện là phần tốt nhất của game, trong khi tài liệu 06 dựng lại nó. Vì vậy 06 xếp sau các màn hình yếu hơn và gói 5-3 phải có ảnh trước và sau cho chủ dự án duyệt (câu hỏi 5). Truyện và màn chuẩn bị trận vẫn không có lối thoát ngoài vào trận (N5); chưa tài liệu nào xử lý.

### Giai đoạn 6: Bộ sưu tập, cài đặt và tạm dừng

**Mục tiêu:** các màn hình ghé thăm thưa hơn nhưng phải sạch và nhất quán. **Người chơi thấy:** Album và Sử Ký như một tủ thư tịch, tem mới được đóng dấu "Mới"; Cài đặt có cột mục bên trái, một tờ "bản in thử" đổi ngay theo từng lựa chọn và đóng dấu "Đã lưu"; bảng tạm dừng có một nút đỏ Tiếp tục và phần hướng dẫn điều khiển nằm ngay trong bảng.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 6-1 Bộ đồ sưu tập | `12` việc 1 | mới `src/ui/collect_kit.gd`, `src/data/ui/collect_kit.json`, bài thử, `tools/smoke_ui_driver.gd` | M | | Mọi khoá `ck_` đủ vi và en |
| 6-2 Album | `12` việc 2 | `src/ui/album.gd`, mới `tests/album_tests.gd` | M | S7 | Mở lần hai không đóng lại dấu cũ; mọi nút từ 56 |
| 6-3 Sử Ký | `12` việc 3 | `src/ui/codex.gd`, mới `tests/codex_screen_tests.gd` | M | S7 | Lưu mới không có nút bị khoá và không có "???" |
| 6-4 Bản lĩnh | `12` việc 4 | `src/ui/mastery.gd` | M | | `mastery_tests` qua không sửa |
| 6-5 Võ đường | `12` việc 5 | `src/ui/vo_duong.gd`, mới `tests/vo_duong_idle_tests.gd` | M | V14 | Sau 6 giây màn hình trở về trạng thái nghỉ |
| 6-6 Bộ hàng cài đặt | `13` việc 1 | mới `src/ui/setting_row.gd`, bài thử | M | S4 | Lựa chọn có một nút đang chọn và không nút nào bị khoá |
| 6-7 Trang Cài đặt | `13` việc 2 | `src/ui/settings.gd`, `src/data/ui/settings2.json`, `tools/smoke_ui_driver.gd`, `tests/phone_menu_tests.gd`, mới `tests/settings_tabs_tests.gd` | L | S13, R9, V10 | Một tờ giấy trên trang; ở 844x390 thấy cột mục, các hàng và bản in thử mà không phải cuộn |
| 6-8 Dễ nhìn | `13` việc 3 | `src/core/access.gd`, `src/ui/access_panel.gd`, `src/data/ui/access_panel.json`, `tests/palette_tests.gd` | M | R8 (một phần), R9 | `access_panel_tests`, `palette_tests` qua |
| 6-9 Gán phím | `13` việc 4 | `src/ui/keymap_screen.gd` | M | S5 (một phần) | `keymap_tests`, `idle_cost2_tests` qua |
| 6-10 Tạm dừng | `13` việc 5 | `src/game/run.gd` (chỉ `_open_pause`) | M | S1, R13, S5 (một phần) | Hai thanh trượt cao từ 56; vừa 1280x720 ở chữ 130; không còn dùng thông báo để hướng dẫn |

**Chạy song song:** 6-1 và 6-6 trước; sau đó 6-2 ‖ 6-3 ‖ 6-4 ‖ 6-5 ‖ 6-7 ‖ 6-8 ‖ 6-9. 6-8 sau 0-5 (cùng `access.gd`). 6-10 là gói cuối trong hàng chờ `run.gd`.
**Đề xuất:** gói 6-10 sửa một lỗi mức cao (S1: bấm "Cách chơi" trong lúc tạm dừng gần như không hiện gì). Nên cho nó chạy ngay khi 2-10 xong, không đợi cả giai đoạn 6. Rà soát muốn thêm bảng tuỳ chọn ngay trong lúc tạm dừng (N10); tài liệu 13 không làm.

### Giai đoạn 7: Khung trò chơi phụ

**Mục tiêu:** khoảng 150 trò chơi phụ trông như một sản phẩm. **Người chơi thấy:** mọi trò cùng một hàng đầu trang (quay lại, tên, bảng điểm viền vàng, trợ giúp), cùng một thẻ giới thiệu và cùng một cách kết thúc: sao, điểm, dấu triện Xong / Giỏi / Nhất.

| Gói | Tài liệu | Tệp đụng tới | Công | Trả lời phát hiện | Nghiệm thu |
|---|---|---|---|---|---|
| 7-1 Khung | `14` T1 | mới `src/ui/game_shell.gd`, `src/data/ui/game_shell.json`, bài thử | M | S10 | Hàng đầu trang cao 56 và nằm trong cửa sổ ở ba cỡ; sau 2 giây màn hình không còn bận |
| 7-2 Thí điểm ba họ trò chơi | `14` T2 | `src/ui/blitz.gd`, `src/ui/match_three.gd`, `src/ui/spotdiff.gd`, `tools/smoke_ui_driver.gd` | M | S10, V14 | Bài thử của từng trò qua không sửa; một tờ giấy, một nút đỏ |
| 7-3 Mười bốn trò cách một lần bấm | `14` T3 | 14 tệp, mỗi tệp một người | L | S10, R8 (một phần) | Bài thử từng trò xanh; không nhãn nào dưới 18 trong thẻ |
| 7-4 Mười sáu trò trong danh mục | `14` T4 | 16 tệp | L | S10 | Danh sách màn cuộn trong thẻ; nút không rời cửa sổ ở 844x390 |
| 7-5 Phần còn lại, từng lô 10 tệp | `14` T5 | các tệp còn lại | L | S10, S3 (chữ dưới 18) | Toàn bộ bài thử; bảng ảnh ghép cho thấy mọi đầu trang giống nhau |

**Chạy song song:** 7-1 trước, 7-2 kế; sau đó 7-3 ‖ 7-4 ‖ 7-5, chia nhỏ tuỳ ý vì mỗi tệp một chủ.
**Lưu ý:** danh sách 7-4 có `bai_choi`, đang là tệp chưa commit của phiên khác; để nó ra ngoài cho tới khi chủ dự án cho phép.

### Các xung đột giữa tài liệu, và quyết định đề xuất

| | Xung đột | Đề xuất |
|---|---|---|
| A | Tài liệu 00 cấm vòng lặp khi đứng yên; tài liệu 02 cho tranh mở đầu chuyển động 4 nhịp mỗi giây bằng một đồng hồ, tự dừng sau 20 giây | Chấp nhận như ngoại lệ có giới hạn: không tween, không chạy khi giảm chuyển động hoặc `low_fx`, "menu" vẫn nằm trong `IDLE_SCREENS`, `idle_cost_tests` và `tools/perf_check.sh` phải không xấu đi. Nếu đo thấy xấu đi: vẽ một khung tĩnh, bỏ đồng hồ (tài liệu 02 đã có sẵn đường lùi này) |
| B | Màu "đang bấm" mặc định đổi từ đỏ sang chàm ở trung tâm. Rà soát S4 từng gợi ý đỏ kèm dấu tích; V10 gợi ý chàm hoặc vàng, không bao giờ là đỏ | Chọn chàm theo luật "hành động đỏ, trạng thái chàm". Khoảng 27 chỗ dùng nút bật/tắt và các nút tự vẽ trạng thái vẫn giữ kiểu cũ cho tới lượt của mình, nên sẽ có giai đoạn lẫn hai kiểu. Trong ảnh nghiệm thu gói 0-4 phải xem riêng cảnh bấm nhanh một nút thường: nếu nháy chàm trông gắt, chỉ dùng chàm cho trạng thái đang chọn |
| C | Cỡ chữ 115 mặc định trên điện thoại (00) so với đề xuất 130 (R1) và so với thực tế chế độ chữ lớn làm 11 màn hình nhỏ đi vì `_fit_page` co cả trang (R2); tài liệu 01 không sửa `fs()` và `_fit_page` | Dùng 115, chỉ cho lưu mới trên điện thoại, đưa vào Giai đoạn 0 để mọi màn hình sau đó được thiết kế và chụp ở 115. Chạy lại phép đo của R2 ở 115 ngay sau gói 0-6; màn hình nào bị co thì ghi vào gói của màn hình đó |
| D | Mũi tên quay lại thay chữ `"< "` làm hỏng bảy bài thử và ba chỗ trong code tìm nút bằng chữ; bài thử của tài liệu 14 vẫn đòi nút đầu trang bắt đầu bằng `"< "` | Đổi trong đúng một gói (0-5) cùng với `UI.is_back()`; sửa phép thử của tài liệu 14 sang `UI.is_back()` trước khi giao gói 7-1. 29 tệp có mũi tên ASCII riêng đổi dần ở lượt của mình |
| E | Tài liệu 08 giữ băng chữ ở giữa màn và bỏ khung báo máu thấp; tài liệu 09 dời băng chữ lên dải trên và thêm khung máu thấp | Theo 09 (khớp B4, B12, V12, M8). Gói 2-2 chỉ sơn lại băng chữ, không đặt vị trí; gói 2-10 đặt vị trí |
| F | Tài liệu 11 cấm số đếm tăng dần; tài liệu 14 và 04 cho điểm và thanh tiến độ đếm lên | Giữ cấm ở màn Kết quả chính; cho phép ở trò chơi phụ và Khám phá, trong giới hạn 1,2 giây của 00 |
| G | Ba biểu tượng của tài liệu 03 ghi là thêm vào `ui.gd`, trong khi tài liệu 01 đặt biểu tượng ở `ui_skin.gd` | Gộp vào gói 0-2 |

### Việc các bản rà soát nêu mà chưa có tài liệu thiết kế

Kế hoạch này không hứa các việc sau. Chúng cần một vòng thiết kế nữa (đề xuất tài liệu 15 và 16) sau khi chủ dự án trả lời mục 9.

- **Kích thước vật lý trên điện thoại:** sàn chạm 56 đơn vị chỉ khoảng 30 px CSS; rà soát đề nghị nâng sàn chạm, dùng khung vẽ nhỏ hơn hoặc bật độ phân giải cao cho web (M1, S2, R1, V4). Các tài liệu chỉ chọn cỡ chữ 115.
- **Trận đánh trên điện thoại màn dài:** mở rộng khung vẽ, đưa nút ra hai dải bên (B6, R12, V3).
- **Điều hướng:** lịch sử quay lại thật (N2), màn Doanh trại (N1), ghé Cửa hàng xong về lại Kết quả (N3), gộp hai màn chọn bài (N4), lối thoát khỏi truyện và màn chuẩn bị trận (N5), chơi lại không qua màn chuẩn bị (N8), tấm chờ khi tải cảnh (N9), tuỳ chọn trong lúc tạm dừng (N10).
- **Luồng giữa hai đợt:** tới bốn bảng liên tiếp (V6); bảng "Game hơi giật?" đè lên hộp hướng dẫn (V9); một kênh thông báo có hàng chờ (B1).
- **Chữ và trợ năng:** lề vùng an toàn trong `UI.page` (S12, R5), chế độ chữ lớn làm trang nhỏ đi (R2), dòng ngôn ngữ thứ hai nhỏ và nghiêng (R10), lời nhắc phím sai thiết bị (V15, B15, M7, cần giáo viên duyệt chữ), quy ước tên riêng trong bản tiếng Anh (R11), ghim bản đồ 48x48 và chữ Hán Nôm (R14).
- **Thành phần dùng chung:** `UI.modal` / `UI.confirm` (S5); tài liệu 01 chủ động để ra ngoài.

## 6. Cách kiểm chứng mỗi giai đoạn

Mọi phép kiểm chạy ngầm, không mở cửa sổ nào trên màn hình của chủ dự án.

1. **`tools/run_tests.sh`:** toàn bộ phải xanh sau mỗi gói. Mỗi gói ghi rõ các bộ thử cũ phải qua mà không được sửa.
2. **`tools/smoke_ui.sh` ở 1280x720 và 844x390,** bốn chế độ (vi, en, chữ lớn, hiệu ứng thấp): so ảnh trước và sau, `*.smalltargets.txt` rỗng, không chữ bị cắt. **Cảnh báo:** theo R3, hiện mọi thư mục cỡ điện thoại thực ra vẫn là bố cục 1280x720. Trước khi gói 0-7 xong, bố cục điện thoại chỉ được coi là đã kiểm khi có bài thử trong `SubViewport` 1558x720 hoặc ảnh từ bản web. Ảnh `bi_*` cũ là ảnh hỏng (51 khung menu giống nhau), không dùng để so.
3. **`tools/perf_check.sh`:** đo trước và sau Giai đoạn 0, sau gói 1-1 và sau Giai đoạn 2. Chưa ai đo số nào cho thiết kế mới, nên điều kiện là "không xấu hơn hôm nay": Khám phá không nhiều lệnh vẽ hơn, menu vẫn về chế độ nghỉ, `battle_frame_cost_tests` qua.
4. **Nhìn bản web bằng Chrome chạy ngầm điều khiển bằng script,** ở 1280x720 và 844x390 (DPR 2), sau mỗi giai đoạn: đi lại đúng đường của bản rà soát V (mở đầu, lần đầu, truyện, chuẩn bị, trận, câu đố, thẻ, kết quả, Khám phá, cài đặt). Không dùng trình duyệt của Playwright MCP vì nó mở cửa sổ thật. Cần dựng lại bản web (`tools/build_web.sh`) trước khi chụp; việc này xoá bản dựng cũ nên chỉ làm khi không phiên nào khác đang dùng.
5. **Chỉ người cầm điện thoại thật mới đánh giá được:**
   - Chữ 22 đơn vị ở cỡ 115 có đọc được ở khoảng cách tay cầm không, nhất là dòng tiếng Anh.
   - Nút 56 đơn vị có bấm trúng không với tay trẻ em; khoảng cách các nút trong danh sách dày.
   - Ngón cái có che địch đi vào từ mép phải không; hai dải đen có gây khó chịu không.
   - Tai thỏ và góc bo có che nút quay lại không (đặc biệt iPhone trong trình duyệt).
   - Cảm giác của khựng hình, rung, tiếng đóng triện; tranh mở đầu chuyển động có làm máy yếu nóng hoặc giật không.
   - Thời gian chờ màn hình nâu trống khi vào trận lần đầu (N9; chưa ai đo).
   - Tay cầm chơi game và tivi: vòng tiêu điểm mới có dễ thấy từ xa không.

## 7. Không làm

| Không làm | Lý do |
|---|---|
| Ảnh sinh bằng mô hình tạo ảnh, tải tài nguyên từ bên ngoài, phông mới | Chủ dự án cấm. Mọi thứ mới đều vẽ bằng code; ô tranh ở Khám phá chỉ dùng tranh đã có trong `assets/art` |
| Viết lại toàn bộ các màn hình | Quá rủi ro và không cần: Giai đoạn 0 đổi dáng phần lớn màn hình mà không sửa màn hình nào. Lưu ý con số: bản rà soát R đếm được 173 script trong `src/ui` (con số khoảng 340 là do tệp `.uid` nhân đôi) |
| Chuỗi ngày, đồng hồ đếm ngược, gói trả tiền, rương, nút "nhận thưởng", ưu đãi sau khi thua | Trái mục tiêu "không cơ chế gây nghiện" của một game cho trẻ em; các tài liệu 10, 11, 12 đều loại bỏ rõ ràng |
| Shader, lớp vân giấy chạy lúc chơi, hạt trong menu | Tài liệu 00 cấm: phá chế độ vẽ lại thấp trên điện thoại yếu. Ngoại lệ duy nhất: một chùm hạt một lần khi thắng ba sao, tắt khi giảm chuyển động |
| Sửa chữ lịch sử, câu đố, hoặc chuỗi đã qua giáo viên duyệt | Độ chính xác lịch sử là lời hứa của game; mọi tài liệu đều giữ nguyên |
| Chân dung tướng địch hoặc hình cho từng thẻ | Không có tranh đã kiểm chứng; một gương mặt bịa bên cạnh nhãn "Sự thật" là sai |
| Sửa cân bằng, sát thương, thời lượng trong trận | Nằm ngoài phạm vi giao diện; tài liệu 09 chỉ đổi cách hiển thị |
| Đổi cấu trúc điều hướng, sàn chạm, khung vẽ trận đánh trong vòng này | Chưa có tài liệu thiết kế (xem cuối mục 5); làm vội sẽ đụng hàng trăm bài thử bố cục |
| Hiệu ứng thưởng kiểu máy đánh bạc (lật thẻ 3D, tia sáng quét, mưa xu) | Trái luật "không phát sáng" của 00 và không hợp chất mộc bản |

## 8. Rủi ro

- **Một tệp, nhiều người:** `ui.gd` và `run.gd` là nút cổ chai. Nếu hai subagent sửa cùng lúc sẽ mất việc của nhau. Cần một người điều phối giữ hàng chờ ở đầu mục 5.
- **Giai đoạn 0 chạm vào mọi màn hình:** một sai lệch nhỏ về lề hay kích thước sẽ lan ra khoảng 170 màn hình. Tài liệu 01 đã liệt kê bốn thay đổi bố cục cố ý (thanh cuộn 8 lên 10, núm trượt 16 lên 32, ô tích 16 lên 28, chiều cao hàng trong danh sách thả) cần kiểm ở 115 và 130.
- **Giai đoạn lẫn hai kiểu:** sau Giai đoạn 0, các màn hình tự vẽ nút (danh sách trong tài liệu 01 mục 4.7) vẫn kiểu cũ cạnh màn hình kiểu mới cho tới lượt mình.
- **Cỡ chữ 115 có thể kích hoạt việc co trang** (R2) trên các màn hình chật; chưa ai chạy phép đo ở 115.
- **Công cụ kiểm chưa đáng tin ở cỡ điện thoại** (R3), và nhiều ảnh tham chiếu trong các bản rà soát đã cũ (từ 8 đến 24 tháng 12). Nếu gói 0-7 trễ, các giai đoạn sau sẽ nghiệm thu trên ảnh sai cỡ.
- **Dấu triện dùng quá nhiều:** điểm nhấn của chín trên mười bốn tài liệu đều là đóng triện kèm tiếng `stake`. Từng cái thì hay; nghe hai mươi lần một buổi có thể nhàm. Kiểm bằng tai sau Giai đoạn 3 trước khi nhân rộng sang trò chơi phụ.
- **Toạ độ ước lượng:** vị trí ánh nắng, cánh chim trên tranh mở đầu là "bản nháp đầu" theo chính tài liệu 02; cần chỉnh theo ảnh thật.
- **Hiệu năng trên máy yếu chưa được đo** cho bất kỳ thiết kế mới nào; các tài liệu chỉ nêu trần (số nút, số lệnh vẽ, dung lượng texture).
- **Các bản rà soát phần lớn đọc code, không nhìn máy thật:** các con số milimét là phép tính cho điện thoại 6,1 inch; một số nhận định (băng chữ bị ẩn sớm, tai thỏ che nút) chưa được tái hiện.
- **Việc dở của phiên khác** trong thư mục làm việc có thể xung đột khi gộp, nhất là ở Giai đoạn 7.
- **Kế hoạch này không sửa các vấn đề cấu trúc** ở cuối mục 5. Giao diện sẽ đẹp hơn nhiều, nhưng điện thoại vẫn có chữ và nút nhỏ về kích thước thật, và trận đánh vẫn có dải đen, cho tới khi có vòng thiết kế tiếp theo.

## 9. Câu hỏi cho chủ dự án

Mỗi câu có sẵn lựa chọn mặc định; nếu không trả lời, công việc bắt đầu theo mặc định.

1. **Tranh mở đầu có được chuyển động khi đứng yên không** (xung đột A)? *Mặc định: có, trong giới hạn 20 giây và tắt khi giảm chuyển động; nếu phép đo trên máy yếu xấu đi thì chuyển sang khung tĩnh.*
2. **Thẻ "chuỗi ngày" trên màn hình mở đầu** (có thẻ nghỉ và mốc kế tiếp; M4, N12 coi là cơ chế níu kéo, tài liệu 02 vẫn giữ): bỏ, hay giữ? *Mặc định: ẩn thẻ này khỏi khay của màn hình mở đầu, giữ nguyên dữ liệu; không đổi chữ nào.*
3. **Cỡ chữ 115 làm mặc định cho người chơi mới trên điện thoại** (xung đột C)? *Mặc định: có, chỉ áp dụng cho lưu mới, người chơi đổi lại được trong Cài đặt.*
4. **Các việc chưa có tài liệu thiết kế** (kích thước thật trên điện thoại, khung trận đánh màn dài, điều hướng, kênh thông báo): làm khi nào? *Mặc định: sửa ngay lỗi phím A/D trong câu đố như một gói nhỏ ở Giai đoạn 3; viết tài liệu 15 (điện thoại) và 16 (điều hướng) song song với Giai đoạn 2 và 3; không chặn 14 tài liệu hiện có.*
5. **Có dựng lại màn hình truyện không,** khi bản rà soát bằng mắt coi nó là phần đẹp nhất hiện nay? *Mặc định: có nhưng làm sau cùng trong nhóm màn hình chính (Giai đoạn 5); nhãn trung thực (gói 5-2) làm trước; gói 5-3 chỉ gộp khi chủ dự án đã xem ảnh trước và sau.*
