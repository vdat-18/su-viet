# Scope v2 — Game lịch sử Việt Nam cho học sinh cấp 1–2 (có AI)

Thay thế các phần của kế hoạch gốc (`C:\Users\Dell\.claude\plans\th-ng-qua-ph-i-kind-goblet.md`) mâu thuẫn với tài liệu này. Các phần không bị thay đổi (history bible, vòng chơi tide/stake, quy trình art CC0) vẫn giữ.

## 1. Quyết định đã chốt với người dùng
| Hạng mục | Quyết định |
|---|---|
| Đối tượng | Cấp 2 (11–15) là chính; cấp 1 chơi được |
| Nền tảng | Web + PC + điện thoại |
| Quy mô | Nhiều chương độc lập, dùng chung một engine; chương đầu: Bạch Đằng 938 |
| Vai trò AI | (1) Gia sư/NPC lịch sử hỏi đáp, (2) độ khó và gợi ý thích ứng, (3) sinh câu hỏi + báo cáo cho giáo viên |
| Tài chính | Miễn phí |

## 2. Hệ quả thiết kế

### 2.1 Nội dung phù hợp lứa tuổi
- "Kích thích" đến từ **nhịp độ, bẫy, chiến thuật, nhịp điệu**, không từ máu me. Địch bị đánh bật, ngã xuống nước, rút lui; không có cảnh chặt chém chi tiết.
- Cái chết của nhân vật lịch sử (ví dụ Hoằng Tháo) thể hiện bằng ngữ cảnh và lời kể, không dựng cảnh cận.
- Nhân vật chính hư cấu vẫn giữ; thua một ván = "ôn lại kế hoạch", không phải "chết".
- Chế độ hỗ trợ (assist) mặc định dễ tiếp cận, "Con nước" (khó hơn) là tùy chọn.
- Ngôn ngữ: tiếng Việt chuẩn, câu ngắn, giải thích từ Hán Việt (tiết độ sứ, thanh viện…) ngay trong ngữ cảnh.

### 2.2 Khung nhiều chương ("Sử Việt Engine")
- **Core dùng chung:** di chuyển/chiến đấu, hệ thống ván chơi, hội thoại, Codex, lưu tiến trình, bản địa hóa, gia sư AI, báo cáo.
- **Mỗi chương = một gói dữ liệu + một cơ chế đặc trưng**, không viết lại engine:

| Chương (gợi ý, cần đối chiếu chương trình) | Cơ chế đặc trưng |
|---|---|
| Bạch Đằng 938 (làm trước) | Thủy triều + cọc ngầm |
| Hai Bà Trưng | Liên kết các lạc tướng, tập hợp nghĩa quân |
| Trần Hưng Đạo 1288 | Cọc + rút lui chiến lược, vườn không nhà trống |
| Lam Sơn | Du kích, nhử mai phục |
| Quang Trung | Hành quân thần tốc, thời gian |

- Mỗi chương độc lập, chơi thứ tự nào cũng được.
- Chương trình giáo dục phổ thông 2018: lớp 4–5 học Lịch sử và Địa lí tích hợp, lớp 6–9 học lịch sử theo tuyến thời gian. ⚠ Chưa tra được chương nào dạy ở lớp nào. Việc cần làm: đọc Thông tư 32/2018/TT-BGDĐT và 13/2022/TT-BGDĐT, lập bảng `docs/curriculum-map.md`.

### 2.3 Nền tảng: Web + PC + điện thoại
Đã tra tài liệu Godot:
- Godot 4 xuất web chỉ dùng được renderer **Compatibility (WebGL 2.0)**. → **Toàn bộ game dùng Compatibility renderer** (shader nước, ánh sáng, hạt phải chạy được trên WebGL2). Ghi chú: kế hoạch cũ nói D3D12 mặc định cho Windows; bỏ, dùng Compatibility cho cả ba nền tảng để tránh làm hai bản.
- Từ Godot 4.3 có bản xuất **single-threaded**, không cần header COOP/COEP nên chạy trên itch.io, trường học, iframe. → Dùng single-threaded.
- **C# không xuất web được** → xác nhận chọn GDScript.
- Độ trễ âm thanh web có thể cao (một nguồn ước 80–150 ms, chưa kiểm chứng) → không dựa vào chơi theo nhịp chính xác.
- Điện thoại: điều khiển cảm ứng (joystick ảo, nút đánh/lướt/đặt cọc); Godot 4.7 có VirtualJoystick. ⚠ Chưa tìm thấy số đo hiệu năng trên trình duyệt di động → **phải thử trên máy thật ngay ở giai đoạn đầu** và đặt ngân sách: kích thước tải < ~50 MB, 30 FPS ổn định trên điện thoại tầm trung.
- Ba bản phát hành từ một codebase: Web (chính), Windows, Android (APK) nếu cần.

### 2.4 AI trong game

**Nguyên tắc:** game chơi trọn vẹn **không cần AI**. AI là lớp bổ sung, tắt được, và không bao giờ là nguồn sự thật lịch sử.

**(1) Gia sư/NPC hỏi đáp**
- Học sinh hỏi nhân vật (ví dụ Ngô Quyền) → trả lời bằng giọng nhân vật nhưng **chỉ dựa trên kho kiến thức đã duyệt** (các thẻ Codex + history bible). Kiến trúc retrieval: truy xuất đoạn liên quan rồi mới sinh câu trả lời, kèm trích nguồn thẻ.
- Câu hỏi ngoài phạm vi → trả lời "mình chưa biết / hãy hỏi thầy cô", không bịa.
- Mỗi câu trả lời có nhãn 🟢🟡🔵 như Codex.
- Các lớp an toàn (theo nghiên cứu arXiv về AI giáo dục): prompt ràng buộc theo chương trình, lọc đầu vào (chống tấn công prompt), kiểm duyệt đầu ra bằng bước độc lập, người duyệt (giáo viên/chuyên gia) cho kho kiến thức và bộ câu hỏi thử nghiệm đối kháng trước khi phát hành.
- Nên có phương án giọng trả lời có sẵn (câu mẫu) khi mất mạng hoặc hết hạn mức.

**(2) Độ khó và gợi ý thích ứng**
- Phần lớn dùng **luật có sẵn** (theo dõi tỉ lệ thua, thời gian, câu sai) chạy trên máy, không cần mạng. AI chỉ dùng để chọn gợi ý ôn tập, diễn đạt lại.
- Mục tiêu: người chơi luôn ở vùng "vừa sức nhưng căng". Có thể tắt.

**(3) Sinh câu hỏi + báo cáo giáo viên**
- Câu hỏi **sinh trước (offline), có người duyệt, rồi đóng gói vào game**, không sinh trực tiếp cho trẻ chưa qua duyệt. Mô hình mạnh (dòng Sonnet/Opus) dùng ở bước sinh, giáo viên/chuyên gia duyệt.
- Bảng giáo viên: mã lớp ẩn danh, tiến độ theo thẻ Codex, chủ đề sai nhiều, thời gian chơi. Không thu họ tên.

**Kiến trúc kỹ thuật (đề xuất, cần xác nhận)**
- **Khóa API không bao giờ nằm trong game.** Cần một máy chủ trung gian nhỏ (serverless: Cloudflare Workers hoặc tương đương) có giới hạn tốc độ, ngân sách theo lớp/ngày và bộ lọc.
- Mô hình cho hỏi đáp trực tiếp: dòng nhanh, rẻ (ví dụ `claude-haiku-5-5`); sinh nội dung offline: dòng mạnh hơn. ⚠ Cần kiểm tra giá, giới hạn và điều khoản dành cho trẻ em của nhà cung cấp trước khi chốt.
- **Chi phí:** game miễn phí nhưng AI trực tiếp tốn tiền theo lượt dùng → cần ngân sách hàng tháng hoặc giới hạn số câu hỏi mỗi học sinh mỗi ngày. Đây là rủi ro tài chính duy nhất không có trong bản cũ.

### 2.5 Quyền riêng tư và pháp lý (trẻ em)
- Việt Nam: Luật Bảo vệ dữ liệu cá nhân số 91/2025/QH15 và Nghị định 356/2025/NĐ-CP có hiệu lực từ 01/01/2026. ⚠ Tìm kiếm **chưa xác nhận** điều khoản về dữ liệu trẻ em (đồng ý của cha mẹ, ngưỡng tuổi). Phải đọc văn bản gốc hoặc hỏi luật sư trước khi phát hành bất kỳ chức năng thu dữ liệu nào.
- Nếu có người chơi ngoài Việt Nam: COPPA (Mỹ) và quy định tương tự có thể áp dụng. ⚠ Chưa xác minh.
- **Thiết kế giảm rủi ro ngay từ đầu:** không tài khoản cá nhân; chơi ẩn danh; lớp học dùng mã lớp; không thu tên, email, vị trí; lưu tiến trình trên máy; nhật ký hội thoại AI tối thiểu, xóa tự động; không quảng cáo, không mua trong game; có trang chính sách rõ ràng cho phụ huynh và nhà trường.
- Nếu phát hành lên Steam: khai báo nội dung AI mà người chơi thấy/nghe (đã nêu ở kế hoạch gốc); nội dung AI sinh trực tiếp phải mô tả biện pháp bảo vệ.

## 3. Cập nhật lộ trình
| GĐ | Thay đổi |
|---|---|
| 0 | Thêm: curriculum-map, bản đồ nội dung từng chương, kiểm tra Godot 4.7 xuất web single-threaded + Compatibility renderer + touch trên điện thoại thật |
| 1–3 | Core feel làm theo Compatibility renderer; điều khiển cảm ứng ngay từ đầu |
| 4 | Thêm: Codex dạng dữ liệu để vừa dùng cho người chơi vừa là kho cho gia sư AI |
| Mới: 4.5 | Máy chủ trung gian + gia sư AI + bộ lọc an toàn + bộ câu hỏi thử nghiệm đối kháng (red-team) |
| Mới: 5.5 | Bảng giáo viên ẩn danh |
| 7 | Playtest với **học sinh và giáo viên thật** (có sự đồng ý của phụ huynh/nhà trường) |
| 8 | Phát hành web (chính), rồi Windows/Android; chương 2 theo khung đã có |

## 4. Việc cần chốt tiếp
1. Ngân sách hàng tháng cho AI trực tiếp (hoặc giới hạn câu hỏi/ngày).
2. Chương nào làm thứ hai và thứ ba.
3. Có người tham gia duyệt nội dung lịch sử (giáo viên) không.
4. Có cần tiếng Anh ngay từ đầu không (hay chỉ tiếng Việt trước).
5. Phát hành ở đâu: itch.io, trang riêng, hay cổng giáo dục.

## 5. Nguồn đã tra cho thay đổi này
- https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html
- https://godotengine.org/article/progress-report-web-export-in-4-3/
- https://thuvienphapluat.vn/van-ban/Bo-may-hanh-chinh/Luat-Bao-ve-du-lieu-ca-nhan-2025-so-91-2025-QH15-625628.aspx
- https://hoatieu.vn/chuong-trinh-giao-duc-pho-thong-mon-lich-su-va-dia-ly-cap-tieu-hoc-1391
- https://luatminhkhue.vn/chuong-trinh-giao-duc-pho-thong-mon-lich-su-va-dia-ly-cap-trung-hoc-co-so.aspx
- https://arxiv.org/abs/2508.05360v1

---
## Cập nhật scope v3 (đêm 07–08/12/2026): game đi xuyên suốt dòng thời gian lịch sử

Yêu cầu của người dùng: cốt truyện đi theo timeline lịch sử Việt Nam liên tục, càng nhiều câu chuyện càng tốt, để học lịch sử xuyên suốt. Quyết định thiết kế:

- **Mạch xuyên suốt:** nhân vật chính là một học trò nhỏ (Minh) mở *Cuốn Sử Ký* do **Ông Sử** (người chép sử) trao. Cuốn sách đưa Minh vào từng thời kỳ; mỗi tập Minh nhập vai một người trẻ thời đó. Cơ chế "chơi lại" = cuốn sách tua lại sự kiện cho tới khi hiểu. Nhân vật Hà (lái đò) chỉ xuất hiện ở tập 938.
- **Mỗi tập (episode)** là một gói dữ liệu: bối cảnh + 4–6 cảnh truyện (ảnh + chữ song ngữ) + màn chơi hành động trên cùng engine + thẻ Sử Ký + câu hỏi + từ vựng tiếng Anh.
- **Dòng thời gian (Timeline map)** thay cho bến đò làm màn hình chính: các tập mở theo thứ tự lịch sử (có thể mở hết ở chế độ giáo viên).
- **Mức hoàn thiện:** tập Bạch Đằng 938 làm đầy đủ (thủy triều + cọc). Các tập khác dùng mẫu màn chơi tham số hóa (loại địa hình, kẻ địch, mục tiêu: hạ tướng / cố thủ / bảo vệ / thu thập). Nội dung các tập này do AI soạn từ kiến thức phổ thông rồi qua bước tự kiểm chứng, **gắn nhãn "Bản nháp AI – cần giáo viên duyệt"** trong game và trong bảng giáo viên. Chưa được chuyên gia sử học duyệt.
