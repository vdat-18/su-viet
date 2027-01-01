# Hồ sơ dựng 3D: cận đại và hiện đại (ep19c đến ep27)

15 trận: ep19c, 20, 21, 21b, 22, 23, 23a, 23b, 24, 24b, 25, 25b, 26, 26b, 27.
Nguồn nội bộ: luật trận `src/game/rules/`, dữ liệu tập, hình 2D `src/game/boss_art.gd`. Nguồn sử: danh sách [n] ở cuối.

## 0. Cách đọc

- **[C]** chắc: có nguồn đọc được. **[S]** suy đoán: nguồn yếu hoặc suy ra, chưa xác nhận. **[H]** hư cấu: do game đặt ra.
- **DÙNG LẠI `tên`**: mẫu đã có trong `src/view3d/models/`. **CHUNG `tên`**: mẫu mới nhưng nhiều trận dùng (mục 1). **MỚI**: chỉ trận này cần.
- Mã màu lấy từ hình 2D khi có ghi "2D"; còn lại là **màu đề xuất**, không phải số đo từ hiện vật.
- Kích thước lấy từ luật chơi, 10 px = 1 m. Kích thước vẽ của nhà, tàu, tháp là **kích thước sân khấu**, nhỏ hơn thật. Đừng sửa cho "đúng thật" vì sẽ lệch vùng chạm.
- Màu phe (`faction_color`) chỉ dùng cho vòng chân, thanh máu và một điểm nhấn nhỏ. Không nhuộm cả người, không dùng làm màu quân phục.

### Luật chung cho 15 trận

1. **3D vẽ đúng vật mà lời kể nói.** Ở 2D, địch nhỏ luôn là lính áo xanh cầm giáo, vật phải giữ luôn là đài gỗ có cờ đỏ, kể cả khi lời kể nói "gió", "mưa", "ngọn đèn", "ruộng lúa". Đề xuất cho 3D: vẽ gió, mưa, đá, sâu, đèn, cầu, ruộng. Giữ nguyên bán kính va chạm.
2. **Vai của ba loại địch phải nhận ra ngay** dù là người hay gió: nhẹ = nhỏ, thấp, nhanh; bắn xa = cao, mảnh, có dấu nhắm; nặng = to gấp rưỡi, chậm.
3. **Hero** ở 2D là cùng một em nhỏ trong mọi trận: búi tóc, khăn đỏ, áo đỏ viền vàng, choàng xanh, kiếm ngắn. Giữ nguyên bằng DÙNG LẠI `hero`; em là người dẫn chuyện đi qua các thời [H]. Không mặc quân phục, không cầm súng.
4. **Thế kỷ 20:** không máu, không xác, không hành hình, không reo mừng khi có người ngã. Địch thua thì lùi, buông súng ngồi xuống hoặc tan như khói. Gió, mưa, đá, sâu thì tan ra.
5. **Lãnh tụ và người thật:** không dựng Chủ tịch Hồ Chí Minh, Phan Bội Châu, Phan Châu Trinh, Võ Nguyên Giáp, Hoàng Hoa Thám thành mẫu trận; 2D cũng không vẽ họ trong trận. Chỉ để lời kể.
6. **Quốc kỳ** chỉ ở nơi 2D đã có, xem mục 2.
7. **Cấm lẫn thời:** nón lính Thanh, mũ Minh, áo giáp Hán ở trận khác; cột điện, xi măng, xe máy, áo phao trước thời của chúng.

## 1. Bộ mẫu dùng chung

Xếp theo số trận cần. Kích thước là dài × rộng × cao, mét.

| Mẫu | Trận dùng | Nội dung và biến thể | Kích thước |
|---|---|---|---|
| `terrain_kit` | tất cả | đường đất, bờ sông, đá, cỏ, đầm, lau, mảng rừng, rãnh nước | theo bản đồ |
| `people_civil` | 19c 20 21b 22 23 23b 24 24b 25 25b 26 26b 27 | người dân: nón lá / khăn / đầu trần; tay cầm đèn, mo tre, xẻng, bao đất, gánh, gùi; có **dáng ngồi** | cao 5,4–6,8 |
| `house` (đã có, thêm biến thể) | 19c 21 21b 22 23 23b 24 25b 26 26b 27 | lều tranh, nhà trạm, nhà ngói, nhà sàn bờ kênh | 6–8 × 3,6–4 |
| `tree_kit` (mở rộng `tree`) | tất cả trừ 22 | tre, cây rừng, chuối, cau/dừa, cây gãy trụi | cao 6–14 |
| `fence` | 19c 21 23 23b 24 26 26b | rào tre thưa / cọc nhọn / rào làng có cửa | đoạn 4 × 0,4 × 2,5 |
| `storm_kit` | 23 23b 24 27 (nhỏ: 21 mưa) | **boss** mây giông (có/không chớp), lốc xoáy; **địch nhỏ** luồng gió, mảng mưa, sóng | boss cao 24; nhỏ 5–8 |
| `slide_flood_kit` | 25b 26 27 | tảng đá lăn, khối đất; **boss** lở núi, lũ bùn cuốn gỗ | boss 24 × 12; đá 2–5 |
| `flag_pole` | 21 21b 23a 24 26 (24b, 25: đồn) | cột + vải: trơn nhiều màu, đuôi nheo, sao 1945 | cột 6–8; vải 5 × 3,2 ở ep24 |
| `hill_fort` | 24b 25 | gò, lô cốt hai lỗ châu mai, bao cát, cọc rào; boss "đồn" | gò 30 × 24; lô cốt 9,2 × 4 |
| `trench_kit` | 22 23a 25 | đoạn hào có bờ đất, bao cát, bậc | rộng 6,8 (ep25) |
| `soldier_vm` | 24b 25 | mũ nan lưới, áo trấn thủ hoặc áo bông dài tay, dép lốp; súng đeo/cầm | 6–6,8 |
| `soldier_west` | 22 23a 24b 25 | một khung, bốn bộ áo: 1858, 1909, 1950, 1954 | 6–6,8 |
| `bandit` + `bandit_chief` | 19c 21b (và các tập khác có thổ phỉ) | khăn đỏ/đất, áo chàm, đao cong | 6; trùm 24 (sân khấu) |
| `sampan` | 19c 20 27 | xuồng ba lá, ghe có mui, bè | 5–8 × 1,4 |
| `watchtower` | 20 21 (21b chòi trạm) | bốn chân gỗ, mái tranh | 2,5 × 2,5 × 7 |
| `lamp_fire` | 23 23b (đèn lồng: 23, 23b, 24) | đèn dầu, đèn lồng trên cọc, bếp lửa | xem trận |
| `bridge_wood` | 25 26 | cầu ván nhỏ, cầu gỗ lớn | 26: 24 × 5,2 |
| `field_tile` | 19c 26b 27 | hoang / khô / xanh / chín | 12,8 × 8,8 (26b) |
| `elephant` | 21 (và các tập voi trận trước đó) | da 8d8a86, bành đỏ b8321f viền vàng | cao 13 |
| `tiger` | 19c (và ep00) | xem ep19c | dài ~24 (boss) |
| `logs_rocks` | 21 24b 25b 26 | chướng ngại: khúc gỗ, đống đá | 24b: 3 khúc gỗ 8a5a30 |
| `karst` | 24b 25 25b | núi đá vôi làm nền, 7c8078 | cao 15–25 |
| `communal_house` | 23b 24 26b | đình làng gỗ mái ngói | 16 × 8 |
| `cannon_bank` | 20 22 | khẩu thần công trên bờ | dài 3 |
| `signpost` | 21b 24 24b 25b 26 | cột gỗ có bảng chữ; chữ do `labels.gd` vẽ | cao 3 |

Ngân sách: 90 lượt vẽ, 45 đơn vị. Mưa, gió, đá nhỏ nên vẽ theo lô (`batch.gd`). `storm_kit` chỉ dùng vật liệu toon, flat đang có; không thêm shader, không trong suốt chồng lớp.

## 2. Cờ

| Trận | Cờ | Nhãn |
|---|---|---|
| ep21 | cờ tháp: xanh = địch, vàng = đã lấy (2D). Trơn, không chữ | [H] ký hiệu chơi |
| ep21b | cờ trạm đỏ → xanh lá (2D) | [H]; nguồn nói cờ đỏ chữ đen là giấy tờ tối khẩn [9] |
| ep22 | tàu **không cờ**, theo tranh 2D. Không gắn tam tài Pháp hay cờ Tây Ban Nha | theo 2D |
| ep23, 23b | không cờ. Không búa liềm, không biểu tượng đảng trong trận | theo 2D |
| ep23a | cờ căn cứ nếu cần: trơn 8a4a2a | [H] |
| ep24 | đỏ sao vàng, **sao 1945 mập, cạnh cong** | [C] [11][12] |
| ep24b, 25 | đồn địch: cờ đuôi nheo trơn 4d525c, cố ý không quốc hiệu (2D). Nếu vẽ cờ ta ở màn thắng thì dùng sao 1945 | theo 2D |
| ep25b | không cờ; đường chấm vĩ tuyến 17 kèm nhãn | theo 2D |
| ep26 | cờ trạm xám → đỏ → vàng, trơn. **Không** thêm quốc kỳ | theo 2D |
| ep26b, 27 | không cờ | theo 2D |

- Hình dạng [C]: tỉ lệ 2:3, sao giữa. Nghị quyết 249/SL ngày 30/11/1955 đổi sang sao cạnh thẳng, nhỏ hơn [11]. Trước ngày đó dùng sao mập. Từ tâm sao đến đỉnh bằng 1/5 chiều dài cờ ở mẫu sau [12].
- Cách dựng sao 1945: 5 đỉnh; góc lõm đẩy ra khoảng 0,50 bán kính ngoài (sao thẳng là 0,38); cạnh hơi phồng. Con số 0,50 là [S], cần giáo viên duyệt cùng `docs/can-giao-vien-duyet.md`.
- Màu: đỏ DA251D, vàng FFFF00 là màu cờ nay [11]. Trong tranh khắc gỗ nên hạ: đỏ c8281e, vàng f2c81e. Sao luôn đứng thẳng, không lật gương ở mặt sau.
- 2D trận ep24 đang vẽ một đĩa vàng nhỏ thay sao; 3D phải vẽ đúng sao.

---

## 3. Từng trận

### ep19c: Mở đất phương Nam, 1558–1757

- **Chơi và phải thấy:** giữ xóm dân; đứng 3 giây ở mỗi khoảnh rừng hoang khi không có địch gần, khoảnh thành ruộng, tên Việt, Hoa, Khmer, Chăm hiện lên, thêm một người giúp. Bốn khoảnh bán kính 10,5 m tại (.18,.24) (.18,.76) (.40,.14) (.40,.86).
- **Cảnh:** đồng thấp Nam Bộ, mùa mưa vừa dứt, trời sáng. Dừa nước, tre, cỏ cao, đầm. Lều tranh. [S]: không tìm được nguồn tả nhà và áo thế kỷ 18.
- **Địch [H]:** cướp rừng. Nhẹ: đao ngắn, khăn 6b4a2b. Bắn xa: cung. Nặng: khiên gỗ, gậy. Áo chàm bạc 3a4560, quần 3b3226, chân đất.
- **Boss:** hổ [H]. Hổ Đông Dương đực dài chừng 2,8 m [C][1]; ở đây phóng to như boss 2D (24 m), dáng thấp, dài. Lông e68c29, vằn 1e1712, bụng ecd9ae (2D), mắt d9a12b. Động tác: lao, quét vuốt. Thua thì bỏ chạy vào rừng, không nằm chết.
- **Ta:** dân nhiều nguồn gốc: nón lá; khăn rằn hoặc khăn vấn; áo ngắn nâu 8a6a45, chàm 2b3a67, đen bạc 3b3226. Phân biệt bằng khăn, nón nhỏ, không bằng nét mặt hay màu da chế giễu.
- **Dựng:**
  - DÙNG LẠI `hero`, `house` (lều tranh), `soldier_viet` (giáo, cung).
  - CHUNG `people_civil`, `bandit`, `tiger`, `field_tile` (hoang → xanh, luống a8a24a), `fence` (rào cọc 3 cửa), `tree_kit`, `sampan` (trang trí), `terrain_kit`.
- **Tránh:** không có người Chăm hay Khmer trong hàng địch. Đất không phải đất trống: để sẵn một nhà và ruộng cũ. Không kênh thẳng tắp kiểu thế kỷ 20. Khăn rằn đen trắng ở thời này là [S].

### ep20: Rạch Gầm – Xoài Mút, 1/1785

- **Chơi và phải thấy:** đứng trong vòng tháp canh (.255,.27), bán kính 8,5 m, nhử đoàn thuyền vào khúc x .30–.82 rồi ra hiệu. Hai cánh, mỗi cánh 3 thuyền, lao ra từ hai miệng rạch: Rạch Gầm bờ trên x .30, Xoài Mút bờ dưới x .82. Miệng rạch rộng 6,8 m, sâu 4,2 m, lau che. Thuyền trúng cháy 4,2 giây.
- **Cảnh:** sông Tiền, gần sáng, trời 2b3a67 → e0a070 ở chân trời, nước 2f5f6c. Bờ thấp, dừa nước, bần, lau a39a4a. Không ghi chú thủy triều: sử liệu còn bàn.
- **Địch:** thuyền Xiêm. Nhẹ: thuyền thon đuôi cá; bắn xa: thuyền có súng ở mũi; nặng: thuyền lớn đuôi kiểu thuyền buồm Tàu. Dáng này [C] cho Ayutthaya nói chung [2], súng mũi [C] cho thuyền đời sau [3], áp vào năm 1785 là [S]. Vỏ 5a2f1c, viền đỏ 8e1f17, nét vàng a8761a. Lính: **không có nguồn áo năm 1785**; dùng đầu trần tóc ngắn, áo ngắn 6a3a2a, vải quấn 3b3226 [S].
- **Boss:** soái thuyền Chiêu Tăng, dài 28 m [S, lấy cỡ nhỏ nhất của thuyền cung đình đời sau [3]]. Không tượng rắn thần Naga hay thuyền rước vua ở mũi. Chiêu Tăng **thoát được**: khi thua, thuyền quay mũi chạy.
- **Ta:** thuyền phục vàng nâu 9a6a34, 5,6 m, cờ đuôi nheo đỏ. Nguyễn Huệ: khăn đỏ, áo giáp da nâu, choàng b8321f; mặt và áo là [S].
- **Dựng:**
  - DÙNG LẠI `light_boat` (thuyền phục), `mangrove` (đổi dáng bần), `hero`, `projectile`, `egret`, `world/water.gd`.
  - CHUNG `watchtower`, `sampan` (bè lửa, ghe chở), `tree_kit` (dừa nước), `terrain_kit` (lau).
  - MỚI `siam_boat` 2 cỡ và soái thuyền; miệng rạch cắt vào bờ; `cannon_bank` khẩu thần công trên bờ (chung được với ep22).
- **Tránh:** không mái cong chùa Thái trên thuyền, không voi, không quốc kỳ Thái hiện nay. Không dùng `big_ship` của quân Nam Hán. Cháy: lửa và khói, không có người cháy.

### ep21: Ngọc Hồi – Đống Đa, 1/1789

- **Chơi và phải thấy:** bản đồ dọc 160 × 400 m, tiến từ Tam Điệp (80,372) lên Gián Khẩu (76,275), Hà Hồi (84,175), Ngọc Hồi (80,70), cửa Thăng Long (80,14). Mỗi đồn có đồng hồ hành quân; cờ tháp xanh sang vàng.
- **Cảnh:** rét cuối tháng chạp đến mờ sáng mùng 5 Tết (30/1/1789 [C][4]). Đêm 1f2740 chuyển bình minh d98a5a; mưa phùn từ pha 1 của boss. Ruộng khô, gốc rạ b59a52, tre làng.
- **Vật luật vẽ:** rào nhỏ ở Gián Khẩu; rào lớn và lều ở Hà Hồi; lũy đất vòng, 4 cửa, hai bãi chông sắt 38 × 12 m ở Ngọc Hồi; cửa thành gạch b8562f 22 × 7 m, vòm, mái 7d8fa6; tháp 7 m, tranh c7963f.
- **Địch:** quân Thanh. Khung người: áo dài tới gối 2b3a67 hoặc 56633f, áo ngắn khoác ngoài, mũ vành hất có tua đỏ. Lục doanh gọi theo cờ xanh lá [C][5]; màu áo lính thường là [S]. Nhẹ: đao; bắn xa: cung hoặc súng hỏa mai dài; nặng: khiên mây tròn và áo giáp vải. Có thể cho 1 lính "áo hổ" vằn vàng với mũ có tai: loại áo này có thật ở quân Thanh [C][6], có mặt năm 1789 hay không là [S].
- **Boss:** Tôn Sĩ Nghị: mũ quan vành hất, tua đỏ, chóp; áo khoác sẫm 1f2a3a, phù hiệu ngực (2D vẽ tròn), chuỗi hạt, gươm. Ông **bỏ chạy**: kết thúc bằng lùi qua cửa bắc.
  - Phù hiệu: quan dùng ô **vuông**, hình tròn là của tông thất [S, chưa kiểm lại nguồn]. Nên đổi sang vuông ở 3D.
- **Ta:** Tây Sơn: khăn đỏ [C, một mạch ghi chép của phía Thanh: mỗi voi chở 3–4 người khăn đỏ ném hỏa cầu][4][7]. Áo nâu 6a4a32, chân đất; đừng cho cả đội áo đỏ. Khiên ván: đội ván gỗ xông lên [C, liệt truyện dẫn ở [4]]; phủ rơm ướt: lời kể quen, chưa gặp nguồn gốc [S]. Voi: 1 quản tượng, 2–3 lính khăn đỏ. Kid: em quản tượng [H].
- **Dựng:**
  - DÙNG LẠI `hero`, `soldier_viet` (thêm biến thể khăn đỏ), `stake` (chông nhỏ), `house`.
  - CHUNG `elephant`, `watchtower`, `fence`, `flag_pole`, `tree_kit`, `logs_rocks`, lũy đất trong `terrain_kit`.
  - MỚI `soldier_qing` 3 loại + quan Thanh, `city_gate`, `plank_shield` (ván 6 × 2,5 m, rơm c7963f, nhóm người khiêng), ống phun lửa (hỏa hổ: hình dáng [S]).
- **Tránh:** không dùng `soldier_han`. Không xếp xác hay gò Đống Đa chất xương. Không để bím tóc thành trò cười. Cửa Thăng Long không phải cổng Khuê Văn Các (xây sau) hay Cột cờ (1812).

### ep21b: Đường thiên lý, 1802–1858

- **Chơi và phải thấy:** nối ba trạm (.30,.32) (.50,.68) (.72,.38): vòng mở 11 m, vòng giúp 17 m, đứng 1,5 giây, cờ đổi màu.
- **Cảnh:** đường cái quan miền Trung, nắng khô, đèo, đồi thông và phi lao thưa [S]. Nhà trạm vẽ 7,6 × 4 m, mái 5a3a1e, vách a8743c (2D). Nhà trạm lớn: 3 gian 2 chái, bảng tên, cột cờ giữa sân, rào, chòi góc [C][9]; loại nhỏ lợp tranh.
- **Địch [H]:** cướp đường; trùm khăn đỏ, áo khoác da thú, râu, đao cong (2D). Chung bộ với ep19c.
- **Ta:** phu trạm: nón nhỏ, áo nâu, xà cạp, ống tre đựng công văn, chuông đồng [C ống tre, chuông][9]; 1–2 ngựa buộc ở trạm (4 ngựa mỗi trạm [C][9]). Đoàn đo đường: cọc tiêu, dây đo, giấy vẽ.
- **Dựng:**
  - DÙNG LẠI `hero`, `soldier_viet` (áo đỏ lính tỉnh [C][8]), `hill`.
  - CHUNG `house` (biến thể nhà trạm), `watchtower` (chòi), `flag_pole`, `signpost`, `bandit`, `bandit_chief`, `people_civil`, `tree_kit`.
  - MỚI `horse` nhỏ kiểu ngựa ta, đứng yên.
- **Tránh:** không cột điện tín, không đường ray, không xe ngựa bốn bánh. Quan mặc áo dài tối, khăn đóng; không mũ phốc đầu kiểu Minh ngoài buổi chầu. Không dùng áo lính khố xanh, khố đỏ (có từ thời Pháp).

### ep22: Đà Nẵng, 1858

- **Chơi và phải thấy:** dải biển trên cùng 16 % bản đồ; 4 tàu ở x .18 .42 .66 .88 nã pháo: vòng báo đỏ 7,8 m, 1,7 giây, mỗi 6 giây (4,5 khi có boss). Toán đổ bộ lên từ bãi.
- **Cần quyết trước khi dựng:** đọc mã thấy ở bản đồ nước, `_water_rules` chỉ giữ lau, cồn cát, cỏ; ba tuyến hào đất khai trong dữ liệu bị bỏ, nên chỗ nấp "trong lũy" không bao giờ có tác dụng, và "bãi biển" đang chơi trên bản đồ sông. 3D chỉ đọc luật nên sẽ thừa hưởng lỗi này. Chưa chạy thử để xác nhận.
- **Cảnh:** đầu tháng 9, nắng gắt. Biển 3b6f8c, bọt e8f1f2 (2D), cát ecd59a, bán đảo Tiên Sa (Sơn Trà) xanh 2f5233 ở nền. Năm đồn phía tây bán đảo; tuyến Cẩm Lệ có hào, hố chông tre [C][13].
- **Tàu:** Némésis: tàu hộ tống lớn chạy buồm và chân vịt, 50 pháo, dài 52,5 m, rộng 13,4 m, **ba cột buồm** [C][13][14]. Hạm đội còn 2 tàu corvette, 5 pháo hạm hơi nước, 5 tàu vận tải, 1 tàu Tây Ban Nha *El Caño* [C][13].
  - Vỏ gỗ đen 2b2b30, dải trắng e8e0cc dọc hàng cửa pháo, cửa pháo đen, ống khói mảnh giữa tàu, buồm cuốn khi neo. Dải trắng và ống khói là [S].
  - Thân chơi 12 m: soái hạm 3 cột; tàu thường 2 cột, ống khói cao, vỏ ngắn hơn. Vẽ nhỏ, hơi nén chiều dài.
- **Địch trên bộ:** thủy quân lục chiến Pháp, lính Tây Ban Nha và lính Philippines khoảng 1.000 / 550 / 450 [C][13]. Áo: **chưa đọc được nguồn chữ**; đề xuất [S] áo xanh đậm 2a3350, quần trắng ngà d9d2bd, mũ vải phủ trắng có lưỡi trai; thủy thủ mũ rơm. Tranh để đối chiếu: [15]. Súng dài có lưỡi lê.
- **Boss:** "Soái hạm viễn chinh", đánh bằng pháo; thua thì nhổ neo lùi ra xa, khói 8d8577. Không nổ tung với người rơi.
- **Ta:** lính Nguyễn: áo đỏ a4472f, nón sơn nhỏ, chân đất, chủ yếu giáo, ít súng, khiên mây [C][8]. Nguyễn Tri Phương: áo dài tối 1f2a3a, khăn vấn [S], dáng nghiêm. Kid: em làng chài Sơn.
- **Dựng:**
  - DÙNG LẠI `hero`, `soldier_viet` (áo đỏ), `projectile`, `stake` (chông tre), `hill` (Sơn Trà).
  - CHUNG `soldier_west` (bộ 1858), `trench_kit`, `people_civil`, `sampan`, `house` (chòi chài).
  - MỚI `warship_1858` 2 biến thể, `landing_boat` xuồng chèo 8 m, `cannon_bank`, dải biển có bọt.
- **Tránh:** không tàu sắt tháp pháo, không tàu guồng bên (Némésis dùng chân vịt), không mũ cối trắng kiểu 1880. Không cờ. Không áo gấm đen cấm vệ (ảnh thế kỷ 20).

### ep23: Những con đường cứu nước, 1885–1911

- **Chơi và phải thấy:** giữ ngọn đèn lớp học đêm qua cơn giông; không có luật riêng. Phải thấy **ánh đèn** trước hết: nó thay cho thanh "mục tiêu".
- **Cảnh:** sân lớp học ở làng, đêm, sương mù, gió. Trời 1d2233, đất 4a4038, vầng sáng đèn f2c14e bán kính chừng 12 m.
- **Mục tiêu:** đèn dầu bóng thủy tinh trên bàn gỗ, chồng sách, vài ghế dài. Bàn 6 × 3 m, đèn cao 5 m (phóng to vì là vật phải giữ). Chớp nhạt dần theo máu.
- **Địch:** luồng gió: nhẹ = vòng xoáy lá khô cao 4 m; bắn xa = cụm mưa nhỏ bắn giọt; nặng = khối mây thấp 7 m. Màu 8a94a8, viền mực 3b2416.
- **Boss:** "Cơn giông đêm": mây 737f99, mày cau, trăng khuất, chớp vàng d9a12b (2D).
- **Ta:** dân cầm đèn lồng, mo tre chắn gió. Sĩ phu: khăn đóng, áo dài đen, guốc; học trò áo nâu. Cắt tóc ngắn là dấu thời Duy Tân nên có 1–2 người tóc ngắn [S về tỉ lệ].
- **Dựng:** DÙNG LẠI `hero`, `house`. CHUNG `storm_kit`, `lamp_fire`, `people_civil`, `fence` (rào tre), `tree_kit` (chuối, cau). MỚI `class_table` (bàn, sách, ghế; dùng lại được ở ep23b).
- **Tránh:** địch là gió, đừng vẽ lính. Không đèn điện. Không dựng chân dung các nhà yêu nước. Không tàu *Amiral Latouche-Tréville* trong trận.

### ep23a: Yên Thế, 1884–1913

- **Chơi và phải thấy:** ba đồi rừng bán kính 17 m tại (.34,.26) (.40,.76) (.64,.50) để ẩn; đào hào ở căn cứ: vòng đào 13 m, vòng hào 21 m giữ 25 giây.
- **Cảnh:** đồi thấp, rừng rậm um tùm [C][16], đất đỏ 9a4f2e, sương sáng. Đồn Phồn Xương: tường đất nện hai vòng, gần chữ nhật, vòng trong cạnh đông 71 m, cạnh bắc 85 m; chân dày 2 m, cao 3 m, mặt 1 m; ba bậc đứng bắn, có lỗ châu mai [C, nguồn địa phương][17].
- **Địch:** toán càn quét. Lính bản xứ 1909: nón sơn dẹt nhỏ, khăn vấn, **dải thắt đỏ**, áo quần rộng chàm hoặc đen 22283a; kaki c2a878 dùng dã chiến sau 1900 [C][18]. Nón chóp nhọn chỉ có từ 1912–1914, mũ cối từ 1931 [C][18]. Nặng: lính Pháp kaki, mũ cối vải.
- **Boss [H]:** chỉ huy càn quét: mũ cối kem, áo xanh 334578, cầu vai vàng, đai chéo trắng, gươm (2D). Không đặt tên người thật.
- **Ta:** nghĩa quân: khăn vấn, áo nâu/chàm, quần xắn, bao đạn vải, một số súng [S]. Kid: Mận.
- **Dựng:** DÙNG LẠI `hero`, `soldier_viet` (khăn nâu), `hill` (thấp, phủ cây), `house`. CHUNG `soldier_west` (bộ 1909), `trench_kit`, `tree_kit`, `flag_pole`, `terrain_kit`. MỚI `earth_wall_loop` đoạn tường đất 8 × 2 × 3 m có lỗ châu mai.
- **Tránh:** ảnh bưu thiếp thời đó có cảnh tù nhân và hành hình [19]: không lấy làm mẫu. Không tre làng đồng bằng thay rừng. Không súng máy tràn lan.

### ep23b: Ngọn lửa 1930

- **Chơi và phải thấy:** giữ bếp lửa sân đình qua mưa; đón ba xóm (.40,.17) (.37,.50) (.40,.83), mỗi xóm 3 người, họ đi về ngồi quanh lửa, tối đa 12.
- **Cảnh:** làng Nghệ Tĩnh, đêm mưa, trời 20283a, đất ướt 4f3f33, lửa f08a2c / f6d36b. Đình làng gỗ, mái ngói 7a3f2c, sân gạch: dáng chung, không chép một đình có thật [S].
- **Vật:** nhà xóm 6 × 3,6 m, đèn lồng trên cọc; bếp lửa: củi chụm trên vòng đá, rộng 4 m, lửa cao 3–5 m theo máu.
- **Địch:** mảng mưa 2 cỡ và luồng gió; boss "Trận mưa giông lớn": `storm_kit` không mặt trăng, mưa nặng, màu 5f7388.
- **Ta:** dân áo nâu vá 6a4a32, nón lá, khăn mỏ quạ; có dáng ngồi học chữ. Người dẫn: Minh, áo học sinh nay, khăn quàng đỏ (2D) [H].
- **Dựng:** DÙNG LẠI `hero`, `house`. CHUNG `storm_kit`, `lamp_fire`, `people_civil` (ngồi, đi), `fence`, `tree_kit`. MỚI `communal_house` đình làng 16 × 8 m (dùng làm nền cho 24, 26b).
- **Tránh:** không vẽ đàn áp, máy bay, người ngã, biểu tượng đảng. Lửa là lửa sưởi và học chữ, không phải đốt nhà.

### ep24: Tháng Tám 1945

- **Chơi và phải thấy:** nối đường Hà Nội 19/8 (.30,.32) → Huế 23/8 (.46,.68) → Sài Gòn 25/8 (.66,.32) → Ba Đình 2/9 (.88,.50). Vòng 15 m; người tụ lại; cờ lên cột 8 m, vải 5 × 3,2 m; bảng ghi ngày.
- **Cảnh:** nắng thu nhẹ sau mưa, trời e6d2a5, cây xanh. Là sơ đồ ba miền, không phải một quảng trường thật.
- **Ba Đình:** lễ đài gỗ dựng gấp giữa bãi cỏ vườn hoa, vải quấn quanh, kéo cờ chậm [C][20]. Không có số đo: đề xuất 8 × 8 × 4 m, gỗ a9743a, vải đỏ b8321f [S]. **Lễ đài để trống**, lời đọc hiện bằng chữ.
- **Địch:** 2D gọi là toán cản đường / gió. Đề xuất vẽ **gió**, cho hợp boss "Cơn lốc lớn" và tránh gán quân nước nào.
- **Boss:** lốc xoáy cao 24 m, 7d8c9e / a9b4c0, cuốn lá và giấy; tan khi bốn cờ đã lên.
- **Ta:** người dân áo nâu, trắng, áo dài; nón lá; đèn. Tự vệ đầu trần hay mũ vải; không quân phục đồng loạt.
- **Dựng:** DÙNG LẠI `hero`, `house`. CHUNG `flag_pole` (sao 1945), `signpost`, `storm_kit` (lốc), `people_civil`, `tree_kit`, `fence`. MỚI `ba_dinh_stage`.
- **Tránh:** không sao cạnh thẳng (có từ 1955). Không Lăng, không Cột cờ Lũng Cú, không chợ Bến Thành như ảnh nay. Không vẽ Chủ tịch Hồ Chí Minh. Không vẽ cờ phát xít hay cờ Nhật, Pháp.

### ep24b: Đông Khê, 1950

- **Chơi và phải thấy:** hai chốt chặn đường số 4 tại (.36,.50) "Cao Bằng" và (.66,.50) "Thất Khê", mỗi chốt 3 khúc gỗ 8a5a30; vòng chiếm 12 m, vòng chặn 22 m; rồi đồn.
- **Cảnh:** 16–18/9/1950 [C][21]; núi đá vôi 7c8078, rừng 2f5233, mây thấp, đường đất hẹp. Đồn trên đồi cao, hàng rào, lô cốt, hầm ngầm, cổng có ụ súng [C][21].
- **Địch:** hai đại đội lê dương, một trung đội lính bản xứ [C][21]. Áo kaki xanh 7d7a52, **mũ vải rộng vành** phổ biến từ 1949, mũ sắt M1 cũng cấp nhiều [C, nguồn sưu tầm][22]. Nhẹ: tiểu liên; bắn xa: súng trường; nặng: súng máy, bao cát.
- **Boss:** đồn: gò, lô cốt hai lỗ, bao cát, cọc rào, cờ nheo 4d525c (2D). Thua: lô cốt im tiếng, khói, cờ hạ.
- **Ta:** bộ đội: mũ nan có lưới, áo trấn thủ cộc tay ô trám (từ cuối 1947), dép lốp đen (từ 1947), chưa đồng phục [C][23]. Áo nâu/xanh bạc 5d6b3a (2D). Kid: Bình liên lạc.
- **Dựng:** DÙNG LẠI `hero`, `projectile`. CHUNG `hill_fort`, `soldier_vm`, `soldier_west` (1950), `logs_rocks`, `signpost`, `people_civil`, `tree_kit`, `terrain_kit`. MỚI `karst` núi đá vôi nền (dùng được ở 25, 25b).
- **Tránh:** không mũ cối xanh kiểu sau này, không AK, không xe tăng. Không phù hiệu lê dương đọc được.

### ep25: Điện Biên Phủ, 1954

- **Chơi và phải thấy:** đào hào lấn từ (.09,.60) đến (.745,.43), dải 6,8 m, bao cát mỗi 2,4 m, **cầu ván qua sông**, vòng đào 9,5 m, dấu xẻng; vòng đạn rơi 7 m. Người chơi phải đọc được hào đã xong và chưa xong.
- **Cảnh:** lòng chảo, cỏ cháy, bùn, sương; tháng 3–5, cuối có mưa. Đất a86a3c, hào 2a1a10, cát ecd59a (2D). Sông Nậm Rốm từ x .56 xuống .44. Đồi A1 ở (.83,.42), gò 30 × 24 m, lô cốt 9,2 × 4 m, đá 8a8172. Cây trên đồi trụi.
- **Hào:** lệnh sâu 1,5 m, rộng 1–1,5 m [C, hồi ức cựu binh][24]. Dải 6,8 m là kích thước chơi: vẽ rãnh tối chừng 2,5 m ở giữa và bờ đất hai bên. Đất là mặt phẳng: làm rãnh giả bằng bờ đắp cao 0,8 m và đáy tối.
- **Địch:** mũ sắt M1, áo rằn hoặc xanh 6b6a3a, một số mũ vải rộng vành [C, nguồn sưu tầm][22]. Boss: đồn A1, hp 700.
- **Ta:** mũ nan lưới lá; áo bông dài tay mới phát 1954 [C][23], 6b7048; dép lốp; xẻng. Dân công: nón lá, xe đạp thồ: thêm tay lái nối dài, cọc tre, nẹp vành, chở 320–370 kg ở các kỷ lục [C][25]. Xe Peugeot hay nhắc tới là lời Jules Roy [26].
- **Dựng:** DÙNG LẠI `hero`, `projectile`. CHUNG `hill_fort`, `trench_kit`, `bridge_wood`, `soldier_vm`, `soldier_west` (1954), `people_civil`, `tree_kit` (trụi), `terrain_kit`. MỚI `pack_bicycle` dài 4,5 m trên sân khấu, khung 3a3a3a, bao c8a560, tre a39a4a, một người đẩy.
- **Tránh:** không nêu giờ cắm cờ A1 (còn tranh luận, 2D đã bỏ). Không tái hiện cảnh cờ trên nóc hầm De Castries. Không hố bộc phá trước khi luật có. Không máy bay cháy, không thương binh. Hero không cầm súng.

### ep25b: Trường Sơn, 1954–1973

- **Chơi và phải thấy:** hộ tống người gùi theo đường (.07,.14) → (.93,.88), mặt đường 2,2 m; dọn đá lở (5 tảng 8a8a84), nước lũ (10,8 m), hố sâu (8 m); vòng báo 17 m thì tìm chỗ nấp. Đường chấm vĩ tuyến 17 tại y .5 có nhãn "sơ đồ".
- **Cảnh:** rừng già, dốc, ẩm, sương; tán 2f5233, đất a9824f. Thân cây to, dây leo. Tán không được che đường: để rừng thưa trong 8 m quanh lối.
- **Địch:** thiên tai: nhẹ = đá lăn; bắn xa = mưa; nặng = khối bùn. Boss "Trận lũ rừng lớn": sóng 8c6638 cuốn gỗ (2D).
- **Ta:** người gùi áo 5d6b45, bao c8a560, **cành lá ngụy trang** khi ẩn (2D). Mũ tai bèo, dép lốp: hình ảnh quen thuộc, lần tìm này không gặp nguồn [S]. Trọng lượng gùi: không nêu số.
- **Xe:** chỉ nền, nếu có thì đặt ngoài vùng chơi. ZIL-157: 6,93 × 2,32 × 2,74 m, 6 bánh chủ động, mũi dài, sản xuất từ 1958 [C][27]; GAZ-63 trưng bày ở Đồng Lộc [C][28]. Xanh 56633f, không biển số.
- **Dựng:** DÙNG LẠI `hero`. CHUNG `slide_flood_kit`, `logs_rocks`, `people_civil` (gùi, xẻng, bao), `house` (lán lá), `tree_kit` (rừng già), `signpost`, `karst`. MỚI `bomb_crater` vành đất 8 m; `truck` (tùy chọn, làm sau cùng).
- **Tránh:** 2D không vẽ máy bay, bom, người ngã: giữ vậy. Đường chấm không biến thành hàng rào hay biên giới. Không cầu Hiền Lương chi tiết. Không xe trước 1959.

### ep26: 1975–76

- **Chơi và phải thấy:** giữ **cây cầu gỗ** (.20,.40), 24 × 5,2 m, 7a4a26; người từ ba trạm (.55,.15) (.62,.50) (.50,.88) theo ba đường về cầu; vòng 15 m, đồng hồ.
- **Cảnh:** sông rộng 8,8 m, sườn đồi, trời sáng dần. Nước 4f8f9a, đất đỏ b8562f nơi lở.
- **Bối cảnh thật:** đường sắt Thống Nhất: mối ray cuối 4/12/1976, hai đoàn tàu chạy 31/12/1976 [C][29]. Chỉ để lời kể; cầu trong trận là cầu gỗ tượng trưng [H].
- **Địch:** đất đá: nhẹ = tảng lăn 2 m, bắn xa = đá văng, nặng = khối đất 5 m. Boss "Trận sạt lở lớn": sườn đất có cây bật gốc, 7a5230 / 5a3a24, cao 24 m, trượt từng nhịp.
- **Ta:** thanh niên xung phong 6b7a4a / 3e4a2c, xẻng; dân nón lá; bao đất b08a55 (2D).
- **Dựng:** DÙNG LẠI `hero`. CHUNG `bridge_wood` (lớn, ba mức hỏng), `slide_flood_kit`, `people_civil`, `signpost`, `flag_pole` (trơn), `house`, `logs_rocks`, `tree_kit`.
- **Tránh:** không xe tăng, không cổng Dinh Độc Lập, không lính, không cờ các phía: 2D đã chọn ẩn dụ "nối nhịp cầu". Không "bên thắng, bên thua".

### ep26b: Khoán ruộng, 1976–1989

- **Chơi và phải thấy:** giữ ruộng chung; chăm ba thửa khoán 12,8 × 8,8 m, lệch (25,-21) (33,1) (25,23) m so với mục tiêu: khô b59a52/8c733a → xanh 5fa83e/3d7a28 (2D).
- **Cảnh:** làng đồng bằng, nắng, bờ thửa, mương nhỏ, rặng tre, cây rơm.
- **Mục tiêu:** ruộng lúa 15 × 12 m có cọc bù nhìn và bó lúa ở giữa để nhận ra từ xa, thay đài gỗ cờ đỏ.
- **Địch:** nhẹ = rầy nhảy; bắn xa = bọ cánh phun; nặng = sâu béo bò; xen luồng gió. Boss "Đàn sâu hại lớn": đám 40–60 con quanh một con lớn, xoay, 6b4a1e / 9a7b2e. Rầy nâu là dịch hại lúa thật, có đợt 1978 [C][30]; cỡ phóng to là [H].
- **Ta:** nông dân áo nâu, nón lá, quần xắn; tay cầm nia, chổi, bao. Không bình phun thuốc.
- **Dựng:** DÙNG LẠI `hero`, `house`, `egret`. CHUNG `field_tile`, `people_civil`, `fence` (**rào tre làng**, thay rào cọc trận mạc), `tree_kit`, `storm_kit` (nhỏ), `communal_house`. MỚI `pest` 3 loại và đàn sâu (một con, vẽ lô), `haystack`, `water_buffalo` (trang trí).
- **Tránh:** không máy gặt, nhà ống, ruộng thẳng cánh cò kiểu nay. Không vẽ cán bộ hay hợp tác xã thành địch. Côn trùng ngộ nghĩnh, không ghê.

### ep27: Đổi Mới, 1986–2007

- **Chơi và phải thấy:** giữ mùa màng và chợ bên sông trước lũ bão; bản đồ nước, không luật riêng.
- **Cảnh:** châu thổ Cửu Long, bờ dừa, nhà sàn, ghe; trời 9fb4bf trước bão, nước phù sa b08a55 pha 4f8f9a.
- **Mục tiêu:** nhà chợ nhỏ trên cọc, mái lá c7963f, bao lúa, giỏ trái cây, 15 × 12 m.
- **Địch:** nhẹ = sóng ngắn; bắn xa = cụm mưa; nặng = sóng lũ cuốn cây 6 m. Boss "Cơn bão lớn": mây xoáy 4a5a72, mắt bão sáng, chớp d9a12b.
- **Ta:** ghe xuồng cứu hộ ném bao đất (2D). Xuồng ba lá ghép ba ván, mũi lái gần như nhau, có nhiều cỡ [C][31]. Máy đuôi tôm thay dần tay chèo [C][31]; từ năm nào là [S]. Áo bà ba, khăn rằn, nón lá.
- **Dựng:** DÙNG LẠI `hero` (trên xuồng), `egret`, `world/water.gd`, `mangrove`. CHUNG `sampan` (3 cỡ), `storm_kit`, `slide_flood_kit` (sóng lũ), `people_civil`, `house` (nhà sàn), `field_tile` (chín), `tree_kit` (dừa). MỚI `market_stilt`; tùy chọn nền cần cẩu cảng (có trong tranh `sc27_port`).
- **Tránh:** không cầu dây văng Mỹ Thuận trước năm 2000, không cầu Cần Thơ (2010), không điện thoại thông minh, biển hiệu thật. Không dùng `big_ship`, `small_ship`.

---

## 4. Thứ tự làm đề xuất

1. `people_civil`, `terrain_kit`, `tree_kit`, `house`: 11 đến 15 trận cùng hưởng.
2. `storm_kit`, `slide_flood_kit`: xong là gần đủ 23, 23b, 24, 25b, 26, 27.
3. `flag_pole`, `signpost`, `lamp_fire`, `fence`, `field_tile`, `logs_rocks`.
4. `soldier_west`, `soldier_vm`, `hill_fort`, `trench_kit`: 22, 23a, 24b, 25.
5. `bandit`, `tiger`, `elephant`, `watchtower`, `sampan`.
6. Riêng: quân Thanh, thuyền Xiêm, tàu 1858, cửa thành, lễ đài, đình, chợ, xe đạp thồ.

## 5. Chưa rõ, không được viết như chắc

- Áo lính Xiêm 1785; màu áo lính Thanh thường 1789; áo Tây Sơn ngoài khăn đỏ; hình hỏa hổ.
- Áo quân đổ bộ 1858: mới có tên tranh [15], chưa có mô tả.
- Áo dân Nam Bộ thế kỷ 18; áo và số kg gùi của thanh niên xung phong.
- Số đo lễ đài Ba Đình; số đo đồn Đông Khê; độ cao A1 và công trình trên đồi.
- Độ mập chính xác của sao 1945.
- Phù hiệu quan Thanh tròn hay vuông ở 2D cần giáo viên xem.

## 6. Nguồn

Đã đọc trang, trừ nơi ghi "chỉ đoạn trích tìm kiếm". Ngày xem: 2/1/2027.

1. Hổ Đông Dương, chỉ đoạn trích: https://animaldiversity.org/accounts/Panthera_tigris/
2. Thuyền Ayutthaya: https://ayutthaya-history.com/boathouses.html
3. Thuyền cung đình Xiêm: https://www.wikiwand.com/en/articles/National_Museum_of_Royal_Barges
4. Ngọc Hồi trong sách sử hai bên, chỉ đoạn trích: https://znews.vn/tran-ngoc-hoi-dong-da-230-nam-truoc-trong-su-sach-viet-trung-post914995.html ; https://giaoduc.net.vn/tieu-diem/nhin-lai-tran-ngoc-hoi-dong-da-nam-1789-post195246.gd ; https://wikiwand.com/en/Battle_of_Ngọc_Hồi-Đống_Đa
5. Lục doanh: https://www.wikipedia.com/wiki/Green_Standard
6. Lính "áo hổ" nhà Thanh: https://www.britishmuseum.org/collection/object/P_1865-0520-1237
7. Voi và khăn đỏ Tây Sơn (bài phổ thông): https://tinhte.vn/thread/3261442
8. Quân đội nhà Nguyễn: https://en.wikipedia.org/wiki/Military_of_the_Nguy%E1%BB%85n_dynasty
9. Dịch trạm: https://wikiwand.com/vi/articles/D%E1%BB%8Bch_tr%E1%BA%A1m ; https://thuviennguyenvanhuong.vn/?p=2057
10. Súng đạn thời Tây Sơn và Nguyễn (blog, tham khảo thêm): https://holylandvietnamstudies.com/blog/solders-and-guns/
11. Quốc kỳ Việt Nam: https://en.wikipedia.org/wiki/Flag_of_Vietnam
12. Cách dựng sao: https://crwflags.com/fotw/Flags/vn.html
13. Vây Đà Nẵng: https://en.wikipedia.org/wiki/Siege_of_Tourane
14. Tàu Némésis: https://en.wikipedia.org/wiki/French_frigate_N%C3%A9m%C3%A9sis_(1847)
15. Tranh quân phục hải quân Pháp 1856, chỉ tên tranh: https://rmg.co.uk/collections/objects/rmgc-object-124505
16. Khởi nghĩa Yên Thế: https://vi.wikipedia.org/wiki/Kh%E1%BB%9Fi_ngh%C4%A9a_Y%C3%AAn_Th%E1%BA%BF
17. Đồn Phồn Xương, chỉ đoạn trích: https://doingoai.bacgiang.gov.vn/vi/content/don-phon-xuong-thu-phu-cua-cuoc-khoi-nghia-yen.html ; https://dansinh.dantri.com.vn/dien-dan-dan-sinh/chien-luy-phon-xuong-20150213154416000.htm
18. Lính tập Bắc Kỳ: https://en.wikipedia.org/wiki/Tonkinese_Rifles
19. Bưu thiếp về Đề Thám (có ảnh nặng nề): https://postcardsfromvietnam.substack.com/p/e-tham-the-rebel-who-refused-to-surrender
20. Lễ đài Ba Đình: https://vov.vn/xa-hoi/tu-le-dai-doc-lap-den-lang-chu-tich-ho-chi-minh-278725.vov ; https://nhandan.vn/ocop/video-nguoi-thiet-ke-le-dai-tuyen-ngon-doc-lap-291945-post905125.html
21. Đông Khê: https://kienthuc.net.vn/kho-tri-thuc/noi-dien-ra-tran-danh-cong-kien-lon-dau-tien-cua-viet-minh-1106607.html ; https://special.nhandan.vn/chien-dich-bien-gioi/index.html
22. Quân phục Pháp ở Đông Dương, trang sưu tầm, chỉ đoạn trích: https://laststandonzombieisland.com/tag/french-troops-indochina/ ; https://gia-vuc.com/french%20uniform.htm
23. Đời thường bộ đội 1945–1954, Bảo tàng Lịch sử: https://baotanglichsu.vn/en/Articles/3181/16207/viet-minh-soldiers-daily-life-in-the-resistant-war-against-french-colonists-in-1945-1954.html
24. Hào ở A1, hồi ức: https://nongnghiepmoitruong.vn/cuu-binh-doi-a1-ky-uc-mau-tron-bun-non-d385032.html
25. Xe đạp thồ: https://nhandan.vn/post-806601.html
26. Xe Peugeot thồ: https://znews.vn/nhung-xe-dap-peugeot-tho-200-300-kg-trong-chien-dich-dien-bien-post1471557.html
27. ZIL-157: https://en.wikipedia.org/wiki/ZIL-157
28. Xe ở Đồng Lộc: https://www.tracesofwar.com/sights/139400/Vietcong-Trucks-GAZ-63-and-ZIL-157-Dong-Loc-Junction.htm
29. Đường sắt Thống Nhất, chỉ đoạn trích: https://special.nhandan.vn/nguoilaichuyentauthongnhatdautien/index.html
30. Rầy nâu, chỉ đoạn trích: https://www.rfa.org/vietnamese/in_depth/Ducks_raise_help_fighting_BrownBugs_epidemic_in_the_MekongDelta-20061130.html
31. Xuồng ba lá, chỉ đoạn trích: https://plo.vn/doc-ngang-mien-song-nuoc-post264359.html ; https://www.namkyluctinh.org/a-vh-vminh/ttloc-xuong3la.pdf
