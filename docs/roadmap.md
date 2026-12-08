# Kế hoạch hoàn thiện game "Sử Việt"

Cập nhật: 2026-12-08. Mục tiêu: học sinh cấp 1–2 **chơi để học lịch sử**, không phải học rồi mới được chơi.

Nguyên tắc chọn tính năng:

1. Mỗi tính năng phải làm người chơi **gặp lại kiến thức** (đọc, trả lời, sắp xếp, nhớ lại) hoặc làm việc **điều khiển nhân vật** dễ chịu hơn.
2. Nội dung sử chỉ lấy từ thẻ Sử Ký đã có nguồn và nhãn (Sử thật / Truyền thuyết / Hư cấu). Không sinh nội dung sử mới khi chưa có nguồn.
3. Ưu tiên việc không tốn credit AI và chạy được ngoại tuyến.

## A. Đã xong

| Nhóm | Tính năng | Ghi chú |
|---|---|---|
| Nội dung | 30 tập theo dòng thời gian (thêm 931 Dương Đình Nghệ, nhà Hồ 1400–1407, Trịnh–Nguyễn, 1930–1931, 1954–1973), mỗi tập có truyện, Sử Ký, câu hỏi, giọng đọc | Bản nháp AI, chưa có giáo viên duyệt; ghi chú nguồn ở `docs/research/` |
| Trận đánh | Bản đồ lớn hơn màn hình, camera đi theo, bản đồ nhỏ, mũi tên báo địch ngoài màn, báo hướng địch tiến vào | `run.gd` |
| Trận đánh | Quân ta đi theo, ra lệnh 1 Theo ta / 2 Giữ trận / 3 Xung phong | `army.gd` |
| Trận đánh | Địch tiến theo tốp có chỉ huy cầm cờ; hạ chỉ huy hoặc chủ tướng thì địch tháo chạy (sĩ khí) | `squads.gd` |
| Trận đánh | Địa hình: rừng/lau sậy để nấp và phục kích (sát thương ×2), đầm lầy làm chậm, tường/rào chắn tên, ải hẹp | `terrain.gd`, `src/data/maps.json` |
| Luật riêng | ep15 Như Nguyệt: giữ phòng tuyến bờ nam, địch vượt qua thì mất điểm phòng tuyến | `run.gd` (`mode.rule = "line"`) |
| Học | Câu hỏi giữa các đợt, hỏi lại câu sai (lặp lại ngắt quãng) | `run.gd` |
| Học | Cuộn sử liệu nhặt trong màn, liệt kê lại ở màn kết quả | `run.gd`, `results.gd` |
| Học | Ôn tập "Thi Hương" 10 câu, ưu tiên câu từng sai | `review.gd` |
| Học | Trò "Xếp dòng thời gian" | `order_game.gd` |
| Học | Hỏi Ông Sử (AI có căn cứ, có chế độ ngoại tuyến), luyện từ vựng Anh | cần chạy `tools/ai_proxy.py` để dùng AI |
| Động lực | Học vị theo số tập đã qua (Sĩ tử → Trạng nguyên) | `menu.gd` |
| Điều khiển | Hướng dẫn 3 bước lần đầu, tự động tấn công, bộ đệm phím lướt | `run.gd`, Cài đặt |
| Cảm giác | Tăng tốc nhạy, bóng mờ khi lướt, vòng hồi chiêu, "Né hay!", liên hoàn, vệt chém, nhân vật đứng thẳng có bóng đổ | `run.gd`, `unit.gd` |
| Luật riêng | ep17 Bạch Đằng 1288 dùng cọc + thủy triều (đúng sử: Hưng Đạo Vương lặp lại kế Ngô Quyền) | `ep17_bachdang1288.json` |
| Dễ tiếp cận | "Chỉ xem truyện": xem mở đầu + kết, mở tập sau, không có sao | `story.gd`, `timeline.gd` |
| Giáo viên | Xuất `report.csv` (theo tập và theo từng câu hỏi), mở được bằng Excel | `teacher.gd` |
| Kiểm thử | `bash tools/smoke.sh`: bot chơi cả 25 tập, báo lỗi script | chạy khoảng 40 phút |
| Cân bằng | Màn đất liền: máu địch ×0.8, sát thương va chạm ×0.7 | bot thắng khoảng một nửa |

## B. Làm tiếp, theo thứ tự ưu tiên

### B1. Mỗi tập có một "luật chơi riêng" gắn với sự kiện (giá trị cao nhất)

Hiện 24 tập dùng chung khuôn "3 đợt + chủ tướng", nên trận Điện Biên Phủ chơi giống khởi nghĩa Bà Triệu. Người chơi nhớ sử tốt nhất khi **cơ chế chính là bài học** (như cọc và thủy triều ở Bạch Đằng 938).

| Tập | Luật riêng đề xuất | Bài học gắn với cơ chế |
|---|---|---|
| ep15 Như Nguyệt 1077 | Giữ phòng tuyến bờ nam: địch chỉ qua được ở vài bến | Phòng tuyến sông Như Nguyệt |
| ep16 Mông–Nguyên | "Vườn không nhà trống": phá kho lương trước khi địch tới | Kế thanh dã |
| ep18 Lam Sơn | Phục kích: nấp trong bụi, đánh khi địch vào ải | Chi Lăng – Xương Giang |
| ep21 Quang Trung 1789 | Chạy đua thời gian: các đồn nối tiếp, có đồng hồ | Hành quân thần tốc |
| ep25 Điện Biên Phủ | Đào hào tiến dần: chỉ an toàn khi đứng trong hào | Chiến thuật vây lấn |

Cách làm: thêm trường `mode.rule` trong JSON tập, mỗi luật là một khối nhỏ trong `run.gd`. ep17 đã xong; tiếp theo nên là ep15 (phòng tuyến) vì chỉ cần giới hạn chỗ địch xuất hiện. Mỗi luật cần đối chiếu `docs/research/<tập>.md` trước khi viết lời mô tả.

### B2. Bảo đảm chơi hết một mạch không lỗi

- Chạy thử tay toàn bộ luồng: Menu → Dòng thời gian → truyện → màn chơi → câu hỏi → kết quả → tập kế.
- Thử trên màn hình cảm ứng (nút ảo) và tay cầm.

### B3. Dễ tiếp cận cho học sinh nhỏ

- Cỡ chữ lớn (tùy chọn trong Cài đặt).
- Đọc to câu hỏi bằng giọng đọc (cần credit TTS, khoảng 200 câu).

### B4. Giáo viên và lớp học

- Giáo viên chọn danh sách tập cho cả lớp (mã lớp), không cần tài khoản.
- Phiếu bài tập in được từ thẻ Sử Ký.

### B5. Phát hành

- Bản web: cần tải Godot export templates (khoảng 1 GB) — chờ bạn đồng ý tải.
- Thay 74 ảnh vẽ bằng code bằng tranh thật (AI hoặc họa sĩ).
- Đưa kho mã lên GitHub (cần bạn tạo repo).

## C. Việc cần con người, AI không thay được

1. **Giáo viên/nhà sử học duyệt 25 tập.** Danh sách điểm yếu ở `docs/review-checklist.md` (ví dụ ep21 "39 ngày / 5 ngày", ep05 nguồn yếu).
2. **Học sinh thật chơi thử** 5–10 em: xem chỗ nào kẹt, chán, hay không hiểu. Bot không đo được độ khó thật.
3. **Kiểm tra pháp lý** về dữ liệu trẻ em tại Việt Nam trước khi phát hành (chưa xác minh).
4. Kiểm tra tranh chân dung Trần Hưng Đạo lấy từ Wikimedia Commons (tranh thời Nguyễn, không phải chân dung đương thời).

## D. Rủi ro đang mở

| Rủi ro | Tình trạng |
|---|---|
| Sai sử | Chưa có người duyệt; mọi tập gắn nhãn "Bản nháp AI" |
| Độ khó | Chỉ đo bằng bot; ep25 bot thua cả hai lần |
| Giọng đọc | 245 file đã sinh, chưa nghe kiểm tra phát âm |
| Ảnh tạm | 74 ảnh vẽ bằng code, kém hơn 237 ảnh còn lại |
