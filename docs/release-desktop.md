# Phát hành bản máy tính (Windows)

Dựng: `bash tools/build_windows.sh` (ra `build/windows/SuViet.exe`, một tệp, có sẵn giọng đọc). Cần export templates Godot 4.7.2.

- F11 bật/tắt toàn màn hình; không khử răng cưa (GLES3 chưa hỗ trợ MSAA 2D); màn hình tĩnh chỉ vẽ lại khi có thay đổi.
- Tệp chưa ký số nên Windows SmartScreen có thể cảnh báo. Biểu tượng tệp `.exe` vẫn là mặc định (muốn đổi cần `rcedit` và `application/modify_resources`).

Thử trên máy thật: F11, tay cầm, phím Esc, tắt cửa sổ rồi mở lại (tiến trình còn), máy yếu.
