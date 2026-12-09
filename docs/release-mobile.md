# Phát hành bản điện thoại

Hai đường: trình duyệt điện thoại (dùng bản web, xem `release-web.md`) và APK Android (`bash tools/build_android.sh [debug|release]`). Chưa có bản iOS gốc (cần macOS và tài khoản Apple); iPhone dùng bản web.

## Cần cài trước khi dựng APK (script không tự tải)
1. Export templates Android của Godot 4.7.2 (`android_debug.apk`, `android_release.apk`).
2. OpenJDK 17 và Android SDK; khai báo trong Editor Settings > Export > Android; đặt `ANDROID_HOME`.
3. Bản phát hành: keystore riêng, để ngoài kho mã (xem `android.md`).

## Game tự điều chỉnh
Người chơi mới được bật sẵn nút cảm ứng; máy yếu (4 nhân trở xuống hoặc 2 GB RAM) bật sẵn chế độ nhẹ; không khử răng cưa; màn hình tĩnh tiết kiệm pin và cho phép tắt màn hình; nút Back lùi trang / tạm dừng, ở màn hình chính thì thoát.

## Thử trên máy thật
Cảm ứng, rung, nút Back (nhất là màn truyện, kết quả, đang đánh), tai thỏ, xoay ngang, pin, chuyển ứng dụng rồi quay lại.
