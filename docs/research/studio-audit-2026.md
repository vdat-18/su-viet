# Sử Việt: đánh giá chất lượng lõi game (studio audit 2026)

Phạm vi: phần hành động (`src/game/`), dữ liệu màn chơi, vòng lặp chơi lại. Không đánh giá khoảng 160 màn phụ.

Cách kiểm:
- **[Đã kiểm]**: đọc lại mã hoặc dữ liệu trong phiên này.
- **[Đo]**: chạy bot headless với thư mục save tạm (bot không phải người, chỉ dùng để so sánh).
- **[Báo cáo]**: từ các báo cáo khảo sát, chưa tự kiểm lại.

## 1. Kết luận

Nền rất tốt: nội dung rộng, nhãn sử thật / truyền thuyết / hư cấu nghiêm túc, hệ module dễ mở rộng. Lõi chiến đấu còn nông:
- Đòn đánh không có cam kết hay đỉnh điểm.
- Mọi trùm dùng chung một AI.
- Thẻ nâng cấp gần như chỉ cộng chỉ số.
- Thắng xong không có mục tiêu rõ ràng.

Ưu tiên chất lượng theo thứ tự: (1) cảm giác chiến đấu và động từ vũ khí, (2) lối chơi kết hợp (build), (3) một trùm Bạch Đằng nhiều giai đoạn thật đáng nhớ, (4) mục tiêu tiếp theo để chơi lại. Không thêm màn phụ.

## 2. Điểm mạnh

- Di chuyển, lướt có đệm phím, né hoàn hảo, rung / dừng hình / số sát thương, tôn trọng cài đặt trợ năng (`run.gd:1098-1185, 1619-1653`). [Đã kiểm]
- Lớp chiến thuật: quân ta ba mệnh lệnh, đội địch có sĩ khí, phục kích, địa hình che đỡ. [Đã kiểm một phần]
- Cơ chế chủ đạo cọc và thủy triều: thuyền giáp dày, mắc cọc mới dễ đánh (`run.gd:1815-1860`). [Đã kiểm]
- Hơn 30 luật riêng theo màn (`src/game/rules/`), mục tiêu phụ, đột biến, 4 độ khó, vô tận, đấu trùm, hai người. [Đã kiểm]
- Thẻ sử có nhãn đúng / truyền thuyết / hư cấu; ghi rõ chỗ các nguồn khác nhau. [Đã kiểm ở ep11, ep17]
- Không thấy cơ chế thao túng người chơi trong các tệp đã đọc. [Báo cáo]

## 3. Điểm yếu (kèm bằng chứng)

| # | Vấn đề | Bằng chứng |
|---|---|---|
| 1 | 38 trùm, một AI: quạt 5/7 tên, lao thẳng dưới 50% máu, gọi lính. Không có trùm phụ. | `run.gd:1581-1603, 1329-1348`. [Đã kiểm] Một số luật có can thiệp (vd. `vay_lan.gd`, `chi_lang.gd`) nhưng không thêm chiêu mới. |
| 2 | Cao trào Bạch Đằng bị hụt: mắc cọc thì trùm đứng yên, không phản đòn; một lần mắc là đủ chết. | `run.gd:1451-1456, 1582`. [Đã kiểm] ep11 thắng ở 222 s, ep17 ở 221 s, còn khoảng 90 máu; trùm sống khoảng 30 s. [Đo] |
| 3 | Nhiều thời gian chết: mỗi con nước khoảng 53 s, trong đó khoảng 24 s không có địch (16 s cắm cọc và khoảng 8 s chờ triều). | `run.gd:15-20, 1019` và log bot. [Đã kiểm, Đo] |
| 4 | Giữ một nút là tự đánh mãi, không có đòn kết, đòn đặc biệt hay đòn sau lướt; ba vũ khí khác nhau chủ yếu ở chỉ số. | `run.gd:21-25, 1172-1237`. [Đã kiểm] |
| 5 | Cung thủ và quạt tên của trùm bắn không báo trước; lính cận chiến chỉ gây sát thương khi chạm. | `run.gd:1474-1477, 1586-1591, 1545-1548`. [Đã kiểm] |
| 6 | Né hoàn hảo tính mọi lúc trong lượt lướt; lướt ghi đè khiên 3 s của đồng minh thành 0.2 s. | `run.gd:1622, 1131`; `hero_ally.gd:175`. [Đã kiểm] |
| 7 | Cắm tay cầm vào PC thì mất ngắm chuột khi có địch. | `run.gd:1077`. [Đã kiểm trong mã, chưa thử phần cứng] |
| 8 | 49 thẻ nâng cấp gần như chỉ cộng / nhân chỉ số; `rarity` chỉ đổi màu viền, không đổi tỉ lệ. | `upgrades.json`, `run.gd:2564-2600`, `upgrade_panel.gd`. [Đã kiểm] |
| 9 | Mua hết nâng cấp ảnh hưởng lối chơi chỉ tốn 540 công trạng (khoảng 3-4 trận thắng Bạch Đằng: 154-185 mỗi trận). | `upgrades.json` perms, `shop.gd` (giá x cấp). [Đã kiểm, Đo] |
| 10 | Trang kết quả không nói còn thiếu gì để được sao, không có nút cửa hàng, thua không nêu nguyên nhân. | `results.gd`. [Đã kiểm] |
| 11 | ep00 có điều kiện thua ẩn: ngoài lúa còn bệ cờ 400 máu, không có thanh máu trên HUD. | `run.gd:619-635, 1045`; ep00 `objective: defend` cùng `rule: mua_gat`. [Đã kiểm] |
| 12 | Mọi trùm trên đất dùng một hình tướng cưỡi voi: hổ, bão, châu chấu, đồi A1, tướng phương Bắc. Lệch không khí và có thể gây hiểu sai lịch sử. | `run.gd:1343`, `spr_land_boss.png`. [Đã kiểm] |
| 13 | Đoạn mở đầu dài tràn đáy màn hình. | `story.gd:93-94` (hộp cố định, lớn dần xuống dưới). [Đã kiểm mã; ảnh chụp từ báo cáo] |
| 14 | Điện thoại vẫn hiện gợi ý phím và chuột. | `ui.json` `hint_waves`, `run.gd:2381`. [Đã kiểm] |
| 15 | Hai bộ chọn cùng tên "Độ khó" (heat và thang độ khó) nhân chồng nhau. | `timeline.gd` `_options`, `run.gd:819`. [Đã kiểm] |

Nhận định đã **bác bỏ**: báo cáo thị trường cho rằng đòn thứ hai trong cùng lượt lướt vẫn trúng. Sai, vì `immune_t = 0.2` được đặt mỗi khung hình khi đang lướt (`run.gd:1131`) nên đòn thứ hai bị chặn.

## 4. Nguyên tắc thị trường và nguồn

Các nguồn dưới đây lấy từ báo cáo khảo sát, **chưa tự mở lại trong phiên này**. Con số trong đặc tả là đề xuất để chơi thử, không phải số đo từ game khác.

| Nguyên tắc | Nguồn |
|---|---|
| Đòn địch có lấy đà, ra đòn, hồi sức; hồi sức là lúc phản công | https://bugnet.io/blog/how-to-design-enemy-attack-telegraphs (chỉ đọc trích đoạn) |
| Giới hạn số địch tấn công cùng lúc | https://www.strayspark.studio/blog/attack-token-system-ue5-group-combat-that-feels-fair (trích đoạn) |
| Giữ đòn đánh có sức nặng, không làm địch trâu | https://blog.playstation.com/?p=344024 |
| Tha thứ ngầm: đệm phím, cửa sổ né rộng | https://80.lv/articles/dead-cells-hidden-tricks-that-make-the-game-feel-fair |
| Nâng cấp đổi hành vi, có thẻ đôi khi gom đủ hai nguồn | https://www.vice.com/en/article/how-players-are-beating-hades-without-touching-any-buttons/ (trích đoạn) |
| Trợ giúp tăng dần, không chê trách | https://www.inverse.com/gaming/hades-god-mode-interview |
| Chơi lại nhờ kỷ lục cá nhân, không ép chuỗi ngày | https://dl.acm.org/doi/full/10.1145/3773077.3806127 (một nghiên cứu, đọc tóm tắt) |
| Nói rõ ai đánh ai và vì sao ngay trong trận (bài học từ 7554) | https://www.gamespot.com/reviews/7554-review/1900-6390752/ |
| Trận 938: cọc, nhử lúc triều lên, phản công lúc triều rút | https://en.wikipedia.org/wiki/Battle_of_Bạch_Đằng_(938) |
| Trận 1288: nguồn đã ghi trong dự án | `docs/research/ep17_bachdang1288.md` |

## 5. Điểm độc đáo nên theo đuổi

1. **Thủy triều là vũ khí và cơ chế trùm**: dụ chiến thuyền chỉ huy lao qua bãi cọc.
2. **Phối hợp tướng và quân**: thẻ kết hợp mệnh lệnh, trống và vũ khí.
3. **Dấu nguồn trên phần thưởng**: mọi cơ chế hư cấu ghi rõ là thiết kế của trò chơi.
4. **Một dòng sông, hai lần** (938 rồi 1288): trận sau nhắc lại bài học trận trước.
5. **Bí mật là chứng cứ** (về sau): tìm mảnh sử liệu, tự phân loại đúng / còn tranh luận / hư cấu.

## 6. Lộ trình

**Phiên này (4 gói, tệp không trùng nhau):**
- A. Cảm giác chiến đấu: đòn kết, đòn lướt, phản đòn, tuyệt kỹ, báo trước đòn địch; sở hữu `run.gd`, `unit.gd` và mở sẵn hook cho B, C, D.
- B. Lối chơi kết hợp: thẻ đổi hành vi theo 4 hệ, thẻ đôi, đổi lượt bốc.
- C. Trùm Bạch Đằng nhiều giai đoạn cho ep11 và ep17.
- D. Mục tiêu tiếp theo, dấu thành tích, thanh máu nơi phải giữ, sửa hộp thoại tràn.

**Sau đó:**
1. Hình riêng cho trùm và địch theo thời kỳ (hổ, thiên tai, tướng phương Bắc, thời cận đại); trùm thiên tai không bắn tên.
2. Thêm 4-6 trùm chủ lực dùng lại bộ chiêu; trùm phụ giữa trận.
3. Bộ sự kiện ngẫu nhiên theo hạt giống, bí mật trên bản đồ.
4. Biến thể vũ khí làm chỗ tiêu công trạng; chọn đồng minh mang theo (cùng thời kỳ).
5. Gộp "heat" vào thang độ khó; trận trong ngày theo hạt giống.
6. 10 phút đầu: vào trận sớm hơn, lùi quiz khỏi đợt 1, ep00 có thú thay cho lính.
7. Gán lại phím cho tuyệt kỹ; nhãn hư cấu trên lời thoại và thanh tên trùm mọi màn.
8. Viết `docs/research/ep11_*.md` cho trận 938 (hiện chưa có tệp).

**Cần người chơi thật:** mọi số cân bằng. Bot ngắm hoàn hảo nên tỉ lệ thắng của bot không nói lên độ khó.

**Lưu ý khi kiểm thử:** `tools/smoke.sh` và `tools/botstat.sh` ghi vào save thật. Hãy đặt `APPDATA` sang thư mục tạm (như `tools/qa_bots.sh`) và chạy `--headless`.
