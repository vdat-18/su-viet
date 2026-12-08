# Quyền riêng tư

Sử Việt là game miễn phí cho học sinh. Chúng tôi cố gắng **không thu thập gì cả**.

## Tóm tắt

- **Không có tài khoản.** Không đăng ký, không đăng nhập.
- **Không thu họ tên, email, số điện thoại, vị trí hay ảnh.**
- **Dữ liệu không rời khỏi máy.** Tiến độ chơi chỉ lưu trên máy (hoặc trình duyệt) đang dùng.
- **Chỉ dùng biệt danh.** Ô "Biệt danh" và "Mã lớp" là tùy chọn. Đừng ghi họ và tên thật.
- **Không quảng cáo, không mua bán trong game, không công cụ theo dõi, không cookie.**

## Game lưu gì, ở đâu

Game lưu một tệp tiến độ trên máy: các tập đã chơi, số sao, thẻ Sử Ký đã mở, số câu trả lời đúng/sai,
thời gian chơi, cài đặt, biệt danh và mã lớp (nếu có nhập), và các mã bài / mã kết quả của chế độ lớp học.

- **Bản web:** tệp này nằm trong bộ nhớ của trình duyệt trên máy đó. Máy khác hoặc trình duyệt khác sẽ không thấy.
  Xóa dữ liệu duyệt web (hoặc dùng chế độ ẩn danh) thì tiến độ mất.
- **Bản cài trên máy tính:** tệp nằm trong thư mục dữ liệu người dùng của máy.
- Nút **"Xóa tiến trình"** trong Cài đặt xóa toàn bộ tiến độ trên máy đó.

Không có gì trong số này được gửi lên máy chủ nào.

## Chế độ lớp học

Mã bài và mã kết quả là những đoạn chữ ngắn, được **tạo ngay trên máy, không cần mạng**.
Mã kết quả chỉ chứa: biệt danh, tập đã chơi, thắng hay chưa, số sao, số câu đúng, những câu trả lời sai
và một dấu nhỏ cho biết mã thuộc bài nào.
Mã chỉ đến tay thầy cô khi học sinh **tự đọc, tự cho xem hoặc tự dán** vào phiếu của lớp.
Bảng CSV mà thầy cô xuất ra được lưu trên máy của thầy cô.

## Hỏi Ông Sử (gia sư AI)

- Mặc định, Ông Sử trả lời bằng cách **tìm trong các thẻ Sử Ký có sẵn trong game**. Việc này chạy hoàn toàn trên máy,
  không dùng mạng, không dùng AI.
- Phần trả lời bằng AI **chỉ chạy khi có một chương trình trung gian (proxy) đang chạy trên chính máy đó**
  (`tools/ai_proxy.py`, địa chỉ mặc định `127.0.0.1:8787`, có thể đổi ở mục "Máy chủ AI" trong Cài đặt). Người dựng máy (ví dụ thầy cô hoặc nhóm phát triển) phải tự cài và tự bật,
  với khóa API của riêng họ. Khi đó, câu hỏi học sinh gõ và danh sách thẻ Sử Ký đã mở được gửi tới proxy,
  rồi proxy gửi tới nhà cung cấp AI mà người dựng máy đã chọn. Vì vậy: **đừng gõ thông tin cá nhân vào ô hỏi.**
- Trong game không có khóa API nào.
- **Bản web công khai không dùng AI.** Trên bản web, Ông Sử chỉ dùng cách tìm trong thẻ Sử Ký.
- Có thể tắt hẳn gia sư AI trong Cài đặt ("Bật gia sư AI").

## Trang web

- Trang web là các tệp tĩnh (HTML). Không cookie, không công cụ thống kê, không phông chữ hay thư viện tải từ nơi khác.
- Trang được lưu trên dịch vụ GitHub Pages. Giống mọi máy chủ web, GitHub có thể ghi lại địa chỉ IP của người truy cập
  vì lý do bảo mật. Xem chính sách quyền riêng tư của GitHub để biết chi tiết.

## Cho nhà trường

Game được thiết kế để không cần xử lý dữ liệu cá nhân. Nếu nhà trường dùng thêm công cụ khác (ví dụ một phiếu
trực tuyến để thu mã kết quả), hãy làm theo quy định về dữ liệu cá nhân của nhà trường và chỉ dùng biệt danh.

---

## Privacy (English)

- **No accounts.** No sign-up, no log-in.
- **We do not collect names, e-mail, phone numbers, location or photos.**
- **No data leaves the device.** Progress is saved only on the device (in the web build: in that browser's storage).
  Clearing browser data deletes it. *Reset progress* in Settings deletes it too.
- **Nicknames only.** The nickname and class code fields are optional. Do not use real full names.
- **No ads, no in-game purchases, no trackers, no cookies.**
- **Classroom codes** (lesson code, result code) are made offline on the device. A result code holds only a nickname,
  the episode, win or not, stars, quiz score, which questions were wrong and a short lesson tag, and reaches the teacher
  only when the pupil shows or pastes it.
- **AI tutor ("Ask Ong Su"):** by default it searches the built-in knowledge cards, offline, with no AI.
  AI answers only work when someone runs the local proxy (`tools/ai_proxy.py`, default `127.0.0.1:8787`, changeable
  under "AI server" in Settings) on the same computer
  with their own API key; then the typed question and the list of unlocked cards go to that proxy and on to the AI
  provider it is set up for. **The public web build does not use AI.** The AI tutor can be turned off in Settings.
- **Website:** static pages, no cookies, no analytics, no external fonts or scripts. It is hosted on GitHub Pages,
  which may log visitors' IP addresses for security purposes.
