# Nhật ký phát triển (ngắn)

## 2026-12-09
- Mới: màn chào lần đầu, tìm kiếm, sự kiện ngày lễ (nội dung nháp, cần duyệt), phòng tranh, ghép tranh, hành trình, tìm điểm khác, trống đồng.
- Web: tự tạm dừng khi ẩn tab, gợi ý chế độ nhẹ, nút tắt tiếng, lưu ảnh kết quả.
- Dễ dùng: tương phản cao, gamepad A/B, ô chữ dùng được bằng phím, nút cao ≥ 56.
- Sửa lỗi: nút tắt tiếng đổi ngôn ngữ, trống đồng với cần gamepad, mã chuyển máy mất tiến độ mới.
- Chưa thử trên điện thoại / trình duyệt thật.
- Web: giọng đọc tách ra `voice.pck`, gói vào game giảm 60 → 39 MB (chưa thử trên trình duyệt).
- Tìm điểm khác chơi được bằng bàn phím / gamepad.
- Sửa `run_tests.sh`: trước đây chỉ bộ test cuối quyết định đạt/hỏng; nay chạy mọi file trong `tests/`.
- Sửa `build_web.sh` luôn báo lỗi do chép nhầm `web_shell.html` vào trang công khai.
- "Chọn bài" ở menu mở màn Hành trình; danh sách cũ ở nút "Danh sách & tuỳ chọn".
- Gamepad/bàn phím: trống đồng nghe lại bằng R/Y; màn chào giữ nguyên ô đang chọn.
- Bot chơi đủ 30 tập: thắng hết, 0 lỗi script.
- Sửa bố cục tràn đáy ở đố bản đồ và tủ trang phục (quét mọi màn, 2 cỡ, vi/en).
- Ngày lễ: đáp án xáo trộn, không phải cuộn mới thấy; đoạn trích tìm kiếm ngăn cách rõ.
- Ngày lễ: làm xong câu đố là thấy huy hiệu ngay.
- Sửa lỗi web: giọng đọc gọi trước khi `voice.pck` tải xong bị câm cả phiên.
- Sửa ngày Tết 2030 (2/2 theo lịch Việt Nam, không phải 3/2); đã tính lại cả bảng âm lịch 2026–2030.
- Web: màn Nghe kể tự cập nhật khi giọng đọc tải xong.
- Phòng tranh: đọc to bằng R / nút Y; cập nhật khi giọng đọc web tải xong.
- Đã đăng GitHub Pages. Thử trên trình duyệt thật, sửa: ký hiệu thành ô vuông (thêm phông dự phòng), giọng đọc không tải được (gzip).
- Tính năng mới: "Chơi gì cũng được", Sổ nhãn dán, Tô màu (5 tranh).
- Web công khai không còn gọi tới 127.0.0.1 (trợ lý AI cục bộ).
- "Trò chơi nhỏ" nay có đủ 9 trò (thêm ghép tranh, tìm điểm khác, trống, lật thẻ, tô màu, nhãn dán).
- Lag trận ep01: lau sậy vẽ gộp, lệnh vẽ 865 -> 194 mỗi khung hình.
- Soát cốt truyện 30 bài (câu cần thu lại: docs/thu-am-lai.md).
- Mới: Dòng chảy lịch sử + chuyện trước/sau mỗi bài, Xây làng Việt, Chèo thuyền qua dòng sử.
- Chỉnh riêng mobile/web/app (core/platform.gd); build Windows được, Android còn thiếu SDK.
