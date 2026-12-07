# Sử Việt Ký — game lịch sử Việt Nam / Vietnamese History Adventure

Game hành động top-down cho học sinh cấp 1–2, đi qua dòng thời gian lịch sử Việt Nam (25 tập, từ Hồng Bàng đến Đổi Mới).
Song ngữ Việt + Anh. Có gia sư AI (Ông Sử) trả lời **chỉ dựa trên Sử Ký (Codex) đã duyệt**.

## Chạy game (local)
1. Cài Godot 4.7.x. Mở thư mục này, hoặc chạy: `godot --path .`
2. (Tùy chọn) Bật gia sư AI: tạo `.env` (không commit) với `AI_BASE_URL` và `KEY_LLM`, `KEY_EMBEDDING`, …, rồi chạy
   `python tools/ai_proxy.py`. Game chỉ nói chuyện với `127.0.0.1:8787`; **khóa API không bao giờ nằm trong game**.
   Không có proxy thì gia sư vẫn chạy offline bằng tìm kiếm từ khóa trên Codex.

## Cấu trúc
- `src/data/episodes/*.json` — mỗi tập: truyện, Codex (nhãn sử thật / truyền thuyết / hư cấu + nguồn), câu hỏi, thông số màn chơi.
- `docs/research/*.md` — sự kiện đã kiểm chứng, nguồn, và **mục "Disputed / uncertain"** của từng tập.
- `docs/review-checklist.md` — những điểm cần giáo viên/nhà sử học kiểm tra lại trước khi bỏ nhãn "bản nháp".
- `tools/` — sinh ảnh (`gen_assets.py`), xử lý ảnh, âm thanh thủ tục (`gen_audio.py`), giọng đọc (`gen_vo.py`), proxy AI, nhập tập (`import_episodes.py`).

## Kiểm thử không cần giao diện
`bash tools/godot.sh --headless --path . --quit-after 2500 -- --scene=run --ep=ep06_lynamde --bot --ts=6`

## Nội dung
Mọi tập AI soạn đều có nhãn "Bản nháp AI – cần giáo viên duyệt". Không dùng lời thoại bịa đặt cho nhân vật lịch sử.
Màn chơi của các tập thời bình/hiện đại là **ẩn dụ gameplay**, ghi rõ trong phần mô tả tập.
