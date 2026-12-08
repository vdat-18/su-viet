# Sử Việt — game lịch sử Việt Nam / a Vietnamese history game

Game hành động top-down **miễn phí**, song ngữ **Việt + Anh**, cho học sinh khoảng 8–14 tuổi (cấp 1–2).
Người chơi đi qua dòng thời gian lịch sử Việt Nam trong 30 tập, từ thời Hùng Vương đến Đổi Mới.
Mỗi tập có truyện mở đầu, một màn chơi, phần kết, các thẻ **Sử Ký** (có nhãn *Sử thật* / *Truyền thuyết* /
*Hư cấu* và nguồn) và câu hỏi trắc nghiệm.

A free, bilingual (Vietnamese + English) top-down action game about Vietnamese history for pupils aged about 8–14.
30 episodes, from the Hùng kings to Đổi Mới. Each has a story, a battle, knowledge cards labelled
*Historical* / *Legend* / *Fiction* with sources, and a quiz.

## Chơi ngay / Play

- **Trên web:** https://vdat-18.github.io/su-viet/ (không cần cài đặt, không cần tài khoản / no install, no account)
- **Dành cho giáo viên / For teachers:** https://vdat-18.github.io/su-viet/teacher.html
- **Phiếu bài tập in được / Printable worksheets:** https://vdat-18.github.io/su-viet/worksheets/

Ngoài màn chơi chính / Beyond the battles: hành trình, tìm kiếm, phòng tranh, ghép tranh, tìm điểm khác,
trống đồng, nghe kể chuyện, ôn tập câu sai, sự kiện ngày lễ.

## Dùng trong lớp học / Classroom use

- **Chế độ lớp học không cần mạng:** giáo viên tạo **mã bài** (chọn các tập), học sinh vào lớp bằng mã bài và
  một biệt danh, chơi xong nhận **mã kết quả** để đưa giáo viên. Giáo viên dán các mã để xem tổng kết lớp và xuất CSV.
- **Phiếu bài tập A4** cho từng tập, có đáp án ở trang riêng.
- **Hướng dẫn giáo viên:** [`docs/teacher-guide.md`](docs/teacher-guide.md) — cách dạy một bài, gợi ý giáo án theo lớp.
- **Quyền riêng tư:** [`docs/privacy.md`](docs/privacy.md) — không tài khoản, dữ liệu không rời khỏi máy, chỉ dùng biệt danh.

**Lưu ý nội dung / Content note:** toàn bộ truyện, thẻ và câu hỏi do **AI soạn thảo** từ nguồn tra cứu
(phần lớn là nguồn thứ cấp) và **chưa được nhà sử học duyệt**. Giáo viên hãy đối chiếu với sách giáo khoa.
Màn chơi là trò chơi đã đơn giản hóa; ở các tập thời bình và nhiều tập thời hiện đại, màn chơi là ẩn dụ (mô tả tập ghi rõ).
All content was drafted by AI and has not yet been reviewed by a historian; please check it against your textbook.

## Chạy từ mã nguồn / Run from source

1. Cài Godot **4.7.2** (bản thường, không phải .NET). Mở thư mục này, hoặc chạy `godot --path .`
2. (Tùy chọn, chỉ trên máy của bạn) Bật gia sư AI "Hỏi Ông Sử": tạo `.env` (không commit) với `AI_BASE_URL`,
   `KEY_LLM`, `KEY_EMBEDDING`, …, rồi chạy `python tools/ai_proxy.py`. Game chỉ nói chuyện với `127.0.0.1:8787`;
   **khóa API không bao giờ nằm trong game**. Không có proxy thì Ông Sử trả lời bằng cách tìm trong thẻ Sử Ký (ngoại tuyến).
   Bản web công khai không dùng AI.

## Build bản web / Build the website

```bash
bash tools/build_web.sh            # Godot web export -> build/web/, then the site -> build/site/
bash tools/build_web.sh --site-only  # only regenerate the static pages
python -m http.server 8000 --directory build/site   # test at http://localhost:8000/
```

- Cần **export templates** của Godot 4.7.2 (bản web *single-threaded*, tệp `web_nothreads_release.zip`).
  Bản single-threaded chạy được trên GitHub Pages mà không cần header COOP/COEP.
- `export_presets.cfg` có hai preset: **Web** (`build/web/index.html`) và **Windows Desktop** (`build/windows/SuViet.exe`).
- `tools/make_site.py` tạo `build/site/`: trang chủ, `play/` (game), `teacher.html`, `worksheets/`, `privacy.html`,
  `credits.html`, `404.html`. Trang tĩnh, không cookie, không công cụ theo dõi, không tải phông chữ hay thư viện từ ngoài.
- Giọng đọc nằm riêng ở `play/voice.pck` và được tải ngầm sau khi vào game; phải đăng cùng `index.pck`.
  Danh sách việc cần thử trước khi phát hành: [`docs/release-web.md`](docs/release-web.md).
- Đăng lên GitHub Pages: đẩy nội dung `build/site/` lên nhánh/thư mục mà Pages phục vụ.

## Cấu trúc / Layout

- `src/data/episodes/*.json` — mỗi tập: truyện, Sử Ký (nhãn + nguồn), câu hỏi, thông số màn chơi.
- `src/data/ui.json`, `src/data/ui/*.json` — chữ giao diện song ngữ.
- `docs/research/*.md` — sự kiện đã kiểm chứng, nguồn, và mục "Disputed / uncertain" của từng tập.
- `docs/history-bible.md`, `docs/review-checklist.md` — nguồn sự thật và danh sách điểm cần duyệt.
- `docs/modules.md` — cách viết luật riêng cho từng trận và cách kiểm thử.
- `docs/devlog.md` — nhật ký thay đổi ngắn.
- `tools/` — công cụ dữ liệu, âm thanh, proxy AI, build web.
- `site/` — tài nguyên tĩnh cho trang web (CSS, ảnh), dùng bởi `tools/make_site.py`.

## Kiểm thử không cần giao diện / Headless test

```bash
bash tools/run_tests.sh      # mọi bộ test trong tests/
bash tools/qa_bots.sh        # bot chơi thử cả 30 tập
bash tools/smoke_ui.sh vi en # quét bố cục các màn hình
bash tools/godot.sh --headless --path . --quit-after 6000 -- --scene=run --ep=ep06_lynamde --bot --ts=8
python tools/check_data.py
```

## Giấy phép / Licenses

- Mã nguồn: **MIT** — xem [`LICENSE`](LICENSE).
- Nội dung gốc (chữ, dữ liệu, tài liệu, phiếu bài tập): **CC BY 4.0** — xem [`LICENSE-content.md`](LICENSE-content.md).
- Ảnh/âm thanh của bên thứ ba giữ giấy phép riêng — xem [`docs/credits.md`](docs/credits.md).
