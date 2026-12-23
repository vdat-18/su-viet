# Dạy bạn Nhí (teach_pupil, prefix tch_)

Trạng thái: bản nháp, cần giáo viên kiểm tra.

## Không có nội dung lịch sử mới
Mọi dữ kiện đọc nguyên văn từ dữ liệu có sẵn (chỉ đọc):
- `src/data/people.json`: tên, `event` (việc đã làm), cờ `uncertain`.
- `src/data/places.json`: tên địa danh.
- `src/data/episodes/*.json`: nhãn thời kỳ `era` và nhãn giai đoạn `year` của tập chứa nhân vật.
Nguồn sử của từng dữ kiện nằm trong các tệp nghiên cứu gốc của dữ liệu đó (docs/research/*.md), không lặp lại ở đây.

## Quy tắc chọn dữ kiện (để không dạy sai)
- Thẻ "thời gian" là nhãn giai đoạn của cả tập (ví dụ "1527–1672"), KHÔNG phải năm sinh hay năm mất của nhân vật. Câu hỏi dùng chữ "gắn với thời gian nào".
- Ô thời gian bị BỎ (nhân vật không được hỏi "khi nào") khi: (a) lời sự kiện của nhân vật có năm 3-4 chữ số nằm ngoài nhãn giai đoạn (tự động, ví dụ Khúc Hạo: sự kiện nói 907, nhãn 905; Lê Hoàn: sự kiện nêu 980 và 981, nhãn 981); (b) nhãn rộng hơn 50 năm (ví dụ "1802 – 1884"); (c) nằm trong danh sách tay `YEAR_SKIP` mà regex không bắt được: tran_thu_do (mất 1264, nhãn 1258–1285), pham_ngu_lao (sinh khoảng 1255, nhãn 1258–1285), ham_nghi, gia_long, nguyen_tri_phuong, phan_boi_chau, phan_chau_trinh, phan_dinh_phung (nhãn 1885–1911 hoặc 1802–1884 quá rộng so với đời họ), dao_duy_tu, nguyen_hoang (nhãn 1527–1672). Bài kiểm tra `test_year_cards_consistent` bảo đảm mọi thẻ thời gian còn lại không mâu thuẫn với năm trong lời sự kiện. Hệ quả: còn 5 bài học (trước đó 7).
- Thẻ "nơi chốn" chỉ dùng khi địa danh dùng chung ít nhất một thẻ codex với nhân vật (cùng tập chưa đủ, vì một địa danh cùng tập có thể thuộc người khác). Hai ngoại lệ đã kiểm tay: `duong_dinh_nghe` và `ho_chi_minh` (địa danh trùng thẻ nhưng lời gợi nói về việc khác) nên bị bỏ ô nơi chốn.
- Nhân vật hoặc địa danh có `uncertain: true` vẫn xuất hiện nhưng gắn nhãn "(còn tranh luận)" trên thẻ và nút.
- Thẻ gây nhầm lấy từ nhân vật ngoài bài (thời kỳ khác), chữ khác mọi thẻ đúng cùng loại, nên "sai nhưng nghe có lý".
- Thời kỳ chỉ thành bài học khi có ít nhất 2 nhân vật và ít nhất 5 mối nối kiểm tra được; thời kỳ không đủ thì bị bỏ, không bịa thêm.

## Cơ sở sư phạm
Hiệu ứng "dạy người khác để học" (protégé effect) với tác nhân dạy được: Chase, Chin, Oppezzo, Schwartz (2009), "Teachable Agents and the Protégé Effect", Journal of Science Education and Technology, https://link.springer.com/doi/10.1007/s10956-009-9180-4 ; bản lưu Stanford https://purl.stanford.edu/zm369yx3532 . Lưu ý: nghiên cứu gốc dùng phần mềm tác nhân; hiệu quả của bản trò chơi này chưa được đo.

## Cần giáo viên xem
- Mốc giai đoạn của một số tập rộng (ví dụ "1802 – 1884" gộp Gia Long và các việc sau đó): câu hỏi "thời gian" chỉ kiểm tra nhớ giai đoạn của bài.
- Việc gán thời kỳ "Thời Bắc thuộc" cho Triệu Đà là theo dữ liệu của trò chơi (mục này tranh luận).
