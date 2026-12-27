# 17. Hai chế độ: "Chơi thôi" và "Chơi và học"

Ý của chủ dự án (26/12/2026): người muốn học thì chơi kèm học, người không muốn học thì chỉ chơi, để phần học không làm giảm trải nghiệm.

## Nguyên tắc
1. Cùng một trò chơi: cùng bài, cùng trận, cùng thẻ nâng cấp, cùng độ khó, cùng lưu tiến trình. Chỉ khác những gì chen ngang nhịp chơi.
2. Không chế độ nào bị thiệt hay bị chê. Không gọi là "bỏ qua phần học", không nhắc đổi chế độ lặp lại.
3. Đổi lúc nào cũng được, không mất gì.
4. Lịch sử vẫn đúng ở cả hai chế độ. Tên người, địa danh, kết cục trận và nhãn sử thật / truyền thuyết / hư cấu không bao giờ bị bỏ khỏi thứ đang hiện trên màn hình.
5. Trong "Chơi thôi", lịch sử nằm trong luật chơi (nước lên thì nhử, nước rút thì đánh), không nằm trong bảng chữ.

## Khác nhau
| Chỗ | Chơi thôi | Chơi và học (như hiện nay) |
|---|---|---|
| Truyện đầu bài | Vào thẳng phần chuẩn bị trận; bối cảnh gói trong một câu; nút nhỏ "Nghe truyện" | Đầy đủ |
| Câu đố giữa các đợt | Không có; sang thẳng thẻ nâng cấp | Có |
| Thưởng câu đố (25 máu, 10 công) | Được bù để độ khó ngang nhau: tính theo mức trung bình, không cho hơn | Theo câu trả lời |
| Thẻ Sử Ký nhặt trong trận | Vẫn nhặt và lưu; chỉ hiện dòng ngắn, không mở bảng Ông Sử | Như cũ |
| Lời nhân vật trong trận | Chỉ giữ câu giúp đánh trận | Đủ |
| Kết quả | Sao, thành tích, nút "Bài tiếp theo"; phần sử gập trong một dòng "Chuyện thật phía sau trận này" | Đủ |
| Màn mở đầu, Khám phá | Đưa trận đánh và trò chơi lên trước, phần học vẫn tìm thấy được | Như cũ |

## Chọn ở đâu
- Lần đầu mở game: một bước với hai thẻ ngang hàng, không chọn sẵn. Lời gợi ý: "Chơi thôi: vào trận nhanh, không câu đố" và "Chơi và học: có truyện, câu đố và thẻ Sử Ký". Gộp vào vé ba bước đang có, không thêm bước thứ tư.
- Đổi lại: Cài đặt và bảng tạm dừng (áp dụng từ đợt sau).
- Người đang có tiến trình: giữ "Chơi và học", chỉ báo một lần là có chế độ mới.
- Lớp học và bài giáo viên giao: luôn là "Chơi và học", không đổi được trong bài đó.

## Kỹ thuật
- Một khoá lưu `learn` (bool, mặc định true) và một hàm hỏi chung, ví dụ `Learn.on(args)`; không rải `Save.get_v` khắp nơi.
- Điểm chạm: `first_run.gd`, `menu.gd`, `settings.gd`, `journey.gd`, `timeline.gd`, `results.gd`, `run.gd` (`_after_wave`, `_endless_next`, `_open_quiz`, `_bark`, lúc nhặt thẻ), `save_schema.gd`, `classroom.gd`.
- Thẻ sau đợt đánh: tối đa 40 chữ mỗi thứ tiếng. Thẻ dài có mục `short` {vi, en} viết tay trong JSON bài; nút "Đọc thêm" mở thẻ đủ (`body`). Giữ mọi chữ rào đón (truyền thuyết, còn tranh luận, sách chép khác nhau).
- Ghi chú trong trận (`<khóa>_note`) hiện trên cùng thẻ đó: ghi chú dài có thêm `<khóa>_card`, cũng tối đa 40 chữ.
- Nút hoặc câu chia sẻ do chính người chơi nói (tiếng Anh là "I", "my") dùng "mình". Tránh "đội bạn": dễ hiểu là đội đối thủ.
- Gọi người chơi là "bạn"; "em" chỉ cho anh chị em, trẻ em, lời nhân vật và tài liệu lớp học. `tests/player_words_tests.gd` kiểm cả hai việc.
- Rà mọi mục tiêu, huy hiệu, sao cần câu trả lời đúng (`goals_logic.gd`): không được đòi thứ mà "Chơi thôi" không có.

## Kiểm tra
- Từ lần mở đầu tới lúc điều khiển nhân vật ở "Chơi thôi": tối đa 3 lần bấm sau khi chọn tên.
- Chơi hết một bài ở "Chơi thôi": không có bảng nào ngoài thẻ nâng cấp và kết quả.
- Bot chạy các trận ở hai chế độ: tỉ lệ thắng lệch không quá 5 điểm phần trăm.
- Đổi chế độ giữa chừng, lớp học, lưu cũ, song ngữ, cỡ chữ 130%, bàn phím, cảm ứng.
