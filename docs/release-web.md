# Phát hành bản web (checklist)

Dành cho người đưa game lên mạng. Lệnh dựng trang: `bash tools/build_web.sh` (xuất `build/web`, dựng `build/site`, chép game vào `build/site/play`).

## Trước khi xuất
1. `bash tools/run_tests.sh`, `python tools/check_data.py`, `python tools/check_ui_strings.py` đều không lỗi.
2. `bash tools/smoke_ui.sh vi en` (và `SIZE=844x390` cho điện thoại ngang) báo `SMOKE_UI PASS`.
3. Nén ảnh: `python tools/set_art_import.py 0.4 640` (chất lượng WebP 0.4, chân dung tối đa 640 px). Sau đó nhập lại: `godot --headless --path . --import`.
4. Nội dung đánh dấu bản nháp (các tập `status: draft`, 9 dịp lễ trong `src/data/seasons.json`, bản đồ, thuật ngữ) cần thầy cô hoặc nhà sử học duyệt; xem `docs/review-checklist.md`.

## Cấu hình
- **Liên kết Báo lỗi / góp ý:** điền URL (bắt đầu bằng `http`) vào khóa `wg_report_url` trong `src/data/ui/webguard.json`, cả vi và en. Để `-` thì nút bị ẩn.
- **Màn tải:** `site/web_shell.html` (đã nối trong `export_presets.cfg`).
- **PWA:** bật sẵn; biểu tượng và trang ngoại tuyến nằm ở `site/pwa/`.
- **Chơi ngoại tuyến:** `tools/make_site.py` thay service worker của Godot bằng `tools/sw_template.js` trong `build/site/play` (và bổ sung manifest). Phải đưa lên mạng `build/site`, không phải `build/web` (bản đó không lưu được ngay lần đầu). Lần tải đầu lưu luôn `index.wasm`, `index.pck`, `voice.pck`. Tên bộ nhớ đệm là mã băm của các tệp nên mỗi bản mới có bộ đệm mới; bản mới tải ngầm (chỉ tệp đã đổi) và áp dụng ở lần mở sau.
- **Điện thoại cầm dọc:** màn tải có lớp phủ "xoay ngang" (bỏ qua được).
- **Máy chủ:** không cần tiêu đề COOP/COEP (bản không đa luồng). Nên bật nén gzip hoặc brotli cho `.wasm` (39 MB còn khoảng 10 MB) và `Cache-Control` dài cho `.pck`.

## Kích thước (đo gần nhất)
`index.pck` khoảng 39 MB, `index.wasm` 39 MB (khoảng 10 MB khi nén). Giọng đọc nằm riêng ở `voice.pck` (22 MB), game tải ngầm sau khi đã vào. `bash tools/build_web.sh` tự tạo file này; khi đưa lên máy chủ phải để cạnh `index.html`. Giọng đọc có khi chơi ngoại tuyến nếu đã tải xong ít nhất một lần.

## Thử trên thiết bị thật (không tự động được)
- Chạm và kéo cần điều khiển, rung, vùng an toàn (tai thỏ), xoay ngang.
- Chia sẻ, Lưu ảnh, "Cài như ứng dụng" (Android Chrome; iPhone dùng Safari > Thêm vào Màn hình chính).
- Tự tạm dừng khi chuyển tab; gợi ý chế độ nhẹ trên máy yếu; nút loa tắt tiếng.
- Ngoại tuyến: mở một lần, đợi vài chục giây cho giọng đọc, bật chế độ máy bay, mở lại. Đưa bản mới lên rồi mở hai lần: phải thấy bản mới.
- iPhone: Safari có thể tự xóa dữ liệu của trang lâu không mở (nhất là khi chưa thêm vào Màn hình chính).
- Chế độ riêng tư của trình duyệt: phải thấy thông báo "Chưa lưu được tiến trình".
- Safari iPhone, Chrome Android, Firefox, Edge; mạng 4G (thời gian tải lần đầu).

## Quyền riêng tư
Game không thu thập dữ liệu; tiến trình lưu cục bộ trong trình duyệt. Xem `docs/privacy.md` (trang `privacy.html` trên site).

## Khác biệt theo thiết bị (`src/core/platform.gd`)
Khử răng cưa 2D đã tắt (GLES3 chưa hỗ trợ); màn hình tĩnh chỉ vẽ lại khi có thay đổi, để yên 20 giây thì giảm còn 30 khung/giây, mất tiêu điểm còn 15. Trình duyệt điện thoại được coi là bản điện thoại (xem `release-mobile.md`).
