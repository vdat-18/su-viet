# 3D thời trung đại: 11 trận từ 931 đến thế kỷ 17

Tra ngày 2027-01-02. Dùng cho `ep10 ep12 ep13 ep14 ep15 ep16 ep17 ep17b ep18 ep19 ep19b`. Trận 938 có phiếu riêng (`938-3d.md`), phiếu này không lặp lại những gì đã có ở đó. Cách dựng mô hình: `docs/ui/18-ban-3d.md`.

**Nhãn:** **[C]** chắc (sử liệu, hiện vật nói thẳng) · **[S]** suy đoán có cơ sở · **[H]** hư cấu của game. Số [n] là nguồn ở phần D; nguồn có dấu (t) tôi chỉ đọc bản tóm tắt của máy tìm kiếm, chưa mở trang.

**REUSE** = dùng mô hình đã có hoặc mô hình chung ở phần B. **NEW** = chỉ trận đó cần.

---

## A. Điều chung cho cả 11 trận

### A1. Cỡ và luật chạm
- 10 px = 1 m. Trận bộ: sân **224 x 126 m**. ep13: 224 x 72 m. ep15, ep17: 128 x 72 m (sông, không cuộn).
- Lính nhẹ 2D cao 74 px, cung 80, nặng **156**, tướng **240**. 3D giữ thứ bậc đó: nặng to hơn lính nhẹ khoảng 1,5 lần, tướng khoảng 2 lần [H].
- **Vẽ cao không được nói sai luật.** Thứ người đi xuyên được phải thấp hoặc hở; thứ chặn đường phải kín.

| Vật | Trong luật | 3D nên |
|---|---|---|
| đá, nhà (`hut`), cây to, tường `wall`, rào `palisade` | chặn người và tên | cao, kín, đúng bán kính |
| sông trên bộ, ruộng lầy, sậy, rừng, cỏ | đi vào được, chậm hoặc nấp | nước nông 0,2–0,3 m; rừng thưa gốc, tán mờ đi khi có người dưới |
| tường đá ep17b | **chỉ là hình vẽ**, ai cũng đi qua | thấp dưới 0,8 m hoặc đứt quãng |
| lũy ep19b | giặc chỉ qua cổng; **người chơi đi qua được** | sườn thoải, nhân vật leo lên mặt lũy |
| vòng tròn thành ep12 | chỉ là vòng | không dựng tường kín quanh tướng |

- Phía nam (gần máy quay) không đặt vật cao quá 2,5 m trong sân: nó che trận đánh.

### A2. Phe ta và phe địch
- Ta: **thoáng, sáng, chân đất, mỗi người một khác**. Địch: **khối kín, đồng bộ, có giày**. Đổi sang đen trắng vẫn phải tách được.
- `faction_color` của từng bài (ghi ở mỗi phiếu) đang nhuộm lính địch bản 2D. Dùng nó làm **màu áo địch**, đừng nhuộm cả người.
- Nhân vật chính 2D là **một nghĩa binh không tên**: áo đỏ viền vàng, choàng lục, khăn đỏ, búi tóc. Không phải vua hay tướng có thật. `hero.gd` hiện là **Ngô Quyền**: **đừng đem nguyên sang trận khác**.
- Tướng có thật chỉ đi cùng như đồng đội, mở khóa sau khi xong bài: Đinh Bộ Lĩnh ep12, Lê Hoàn ep13, Lý Thường Kiệt ep15, Phạm Ngũ Lão ep16, Trần Hưng Đạo ep17, Hồ Nguyên Trừng ep17b, Lê Lợi ep18. 2D dùng chung hình nhân vật chính cho họ. 3D: cùng thân `hero_viet`, khác mũ, choàng, màu; dáng nghiêm, **không biểu cảm hài**; vua không mặc long bào ra trận.

### A3. Áo giáp, vũ khí theo thời

| Thời | Quân ta | Quân địch |
|---|---|---|
| 931–981 | như `938-3d.md` B6. Mũ da **bốn cạnh, đỉnh phẳng, trên hẹp dưới rộng** (quy định năm 974) **[C]** [1][2] | Nam Hán: có sẵn. Tống: xem dưới |
| Lý | mũ da trên có lẽ còn dùng [S][1]; sử nhắc giáp và mũ trụ nhưng không tả kiểu; giáp trên tượng Kim Cương chùa Đọi là hình tượng, không chắc là đồ lính [S][1][2] | Tống 1077: giáp lá sắt xâu dây che cả người (bộ nhân giáp, *Vũ kinh tổng yếu* 1044) [S][3t]. Màu áo lính: **chưa tìm thấy nguồn** [H] |
| Trần | xem A4 | Nguyên: áo dài kín cúc bên, giáp lá da hoặc sắt, mũ bán cầu có che gáy và chùm lông, gươm một lưỡi hơi cong, cung cong ngược [C với quân Mông Cổ][4]. Bộ binh phần lớn là người Hán [S][5t] |
| Hồ, đầu Lê | mũ da bốn cạnh có thể còn dùng thời Lam Sơn [S][6] | Minh: áo bông chần **dài tới gối, tay hẹp**; quy chế Hồng Vũ có áo **đỏ** và áo hai mặt khác màu [C][7t]; giáp lúc này **chủ yếu là giáp lá**, áo đinh tán mới có quy định rõ năm 1496 [S][8] |
| Lê Thánh Tông | 1469–1470 cấm dân làm, bán nón của lính (nón ngà, nón son của túc vệ) [S][2][6]; nón sơn đỏ là dấu hiệu lính đẹp và dễ nhận | cướp hư cấu |
| Thế kỷ 17 | dân làng: áo dài, tóc dài, đa số chân đất (Borri, Baron) [S][9t] | cướp hư cấu |

### A4. Người Trần qua mắt sứ Nguyên năm 1293
Trần Phu chú trong thơ *An Nam tức sự* [10] (đã đọc nguyên văn; giọng chê bai, có chỗ nói quá):
- "Dân đều **đi chân đất**"; "đàn ông đều **cạo tóc**, có chức quan thì trùm **khăn xanh**"; "cả nước mặc **đen**", áo thâm bốn vạt, cổ tròn.
- Dân binh "không có cung tên, chỉ cầm **nỏ thuốc và lao**, cũng có người cầm **gậy trắng**".
- Cờ "vàng, đen, xanh, đỏ, **bốn dải chân**, giữa vẽ sao và thần".
- Thuyền "**nhẹ và dài**, ván rất mỏng, **đuôi như cánh uyên ương, hai bên vểnh lên**, ba mươi người chèo, có chiếc tới trăm người, nhanh như bay".
- Trống **da trăn**: nền đen hoa trắng. Ngói hình thẻ nhọn đầu, xếp "như vảy cá". Voi có yên, cổ đeo mấy chục chuông.
- Trên ngực xăm chữ vì nước quên mình. **Không dựng chữ** trên mô hình; nét xăm xanh mờ là đủ.

Dựng: lính Trần = đầu cạo hoặc tóc rất ngắn + khăn, áo **đen nâu** ngắn hoặc cởi trần, khố, chân đất, lao hoặc nỏ. Thêm **dải khăn đỏ** để nhận phe [H].

### A5. Nhà cửa
- Đại La thế kỷ 9–10: gạch **xám** in chữ "Giang Tây quân", ngói ống và ngói âm dương, đầu linh thú trên mái, cột gỗ [C][11t]. Chưa biết dáng cổng, tường.
- Hoa Lư thế kỷ 10: tường **đắp đất** ngoài, **ốp gạch** mặt trong, lót cành cây và cọc; chân rộng 12–20 m, mặt 3–10 m, cao tới 8–10 m; 11 đoạn nối các quả núi [C số khai quật, các nơi chép khác nhau][12t].
- Lý–Trần: ngói mũi sen đỏ, đầu rồng, đầu phượng, lá đề đất nung ở mái [C][13t]. Dáng mái: **thấp, rộng, góc hơi cong**; góc cong vút kiểu Huế là đời sau.
- Lê sơ: cổng Đoan Môn hình chữ U, **5 cửa vòm**, cửa giữa cao khoảng 4 m rộng 2,7 m, gạch vồ và đá, khối cổng cao gần 6 m; lầu hai tầng tám mái phía trên kiểu Nguyễn [C][14].
- Lính trong sân lớn hơn thật, nên cổng game phóng to khoảng 1,4 lần.

### A6. Bảng màu
Lấy bảng của 938: mực `2b1d14`, gỗ `3b2416 5e3d17 8a5a30`, rơm `c7963f d7b25a e6d2a5`, đỏ `b8321f 8e1f17`, vàng `d9a12b`, chàm `2b3a67 3f78b5`, lục `3f6b3a 5d7a3a 7f9a45`, sắt `3a3a3a 6a6763 dcdacb`, đá `b9b3a3 8d8577`. Thêm: áo đen Trần `2a2422`, gạch xám `7d7a72`, gạch đỏ `a4472f`, ngói `b8562f`, đất lũy `8a6a43 a98a5a`, đá vôi xanh `7d8fa6`, lúa xanh `8fae4a`, lúa chín `d9b04a`.

---

## B. Mô hình dùng chung (làm trước)
Số tam giác là trần đề nghị, chưa đo.

| Tên đề nghị | Biến thể và cỡ (rộng x cao x dài, m) | Trận cần | Tam giác |
|---|---|---|---|
| `hero_viet` | nghĩa binh áo đỏ choàng lục, khăn đỏ; 3 vũ khí như `hero`. Khóa màu để ra 7 tướng đồng hành | tất cả | 700 |
| `soldier_viet` + biến thể | (a) mũ da bốn cạnh: 10, 12, 13, 14, 15, 17b, 18; (b) Trần: 16, 17; (c) nón sơn đỏ: 19; (d) dân làng gậy, liềm, đòn gánh: 14, 16, 19b | tất cả | 300 |
| `soldier_song` | áo dài đỏ gạch, mũ tròn vành hẹp hoặc mũ trụ; giáo, nỏ; nặng: giáp lá tới gối + khiên dài | 13, 15 | 350, nặng 550 |
| `soldier_yuan` | mũ bán cầu viền lông, áo cài chéo; cung, giáo; nặng: giáp lá dài | 16, 17 | 350, nặng 550 |
| `soldier_ming` | áo bông đỏ tới gối, mũ sắt chóp có tua; giáo, cung; nặng: giáp lá + khiên | 17b, 18 | 350, nặng 550 |
| `bandit` | khăn đỏ buộc lệch, áo nâu vá, gậy, mác, cung; nặng: người to có khiên mây; **đầu lĩnh**: áo khoác da, gươm bản rộng | 14, 19, 19b (và các bài cướp khác) | 300, đầu lĩnh 900 |
| `general` | một thân, đổi mũ, giáp, màu: Nam Hán, sứ quân, Tống, Nguyên, Minh. Cao khoảng 2 lần lính | 10, 12, 13, 15, 16, 17, 17b, 18 | 1.000 |
| `horse` (+ người cưỡi) | 0,9 x 2,4 x 2,6; đứng, đi, chạy | 18, 17b, 16 | 600 |
| `elephant` (+ quản tượng) | 2 x 3 x 4,5; chuông cổ, yên gỗ | 17b, 18 (và 1789) | 900 |
| `target_flag` | bệ gỗ tròn ø 4, cột 8 m, cờ đuôi nheo; 3 mức hư hại; đổi màu cờ | 14, 16, 17b, 19, 19b | 400 |
| `flag_post` | cột 5–9 m, cờ tam giác hoặc đuôi nheo; đổi màu lúc chạy | 10, 12, 13, 14, 18 | 80 |
| `palisade` | đoạn 3 m, cao 2,4; cọc nhọn; đoạn cong ghép; trụ cổng | 10, 12, 14, 15, 17b, 19, 19b | 120 |
| `earth_wall` | đoạn 10 m, chân 6, mặt 2, cao 2,5; đầu bịt; có hoặc không cọc | 15, 19b, 12, 17b (hậu cảnh) | 150 |
| `brick_wall` | đoạn 10 m, dày 5, cao 5; gạch xám, gạch đỏ, đá; răng thành | 10, 14, 19, 17b | 200 |
| `city_gate` | khối 24 x 7 x 8 + lầu; vòm 1, 3 hoặc 5 cửa; thân đá, gạch | 14, 17b, 19 | 1.200 |
| `gate_tower` | chòi gỗ hai trụ, xà, cờ 8,6 x 9 | 10, 19b | 250 |
| `rock` | tảng r 2,8–6; đá vôi xám xanh | tất cả trận bộ | 90 |
| `reeds`, `bamboo`, `bush`, `banana` | `mangrove/1` và `tree/2` có sẵn; thêm bụi lá và chuối | tất cả | 60–120 |
| `paddy` | thửa 10 x 7, bờ 0,3, nước loáng, khóm lúa; xanh, chín, bỏ hoang | 16, 19b, 10 (ngoài sân) | 200 |
| `village_house` | nhà **nền đất** vách trát, mái rạ 5 x 4 x 7 (nhà sàn `house/0` chỉ hợp miền thượng, cửa sông) | 14, 16, 17b, 19, 19b | 350 |
| `tile_house` | nhà gỗ mái ngói 8 x 6 x 10; thêm mái hai tầng | 10, 14, 19 | 500 |
| `raft`, `sampan`, `jetty` | bè tre 6 x 4; thuyền mui cong 7 x 1,6; cầu gỗ 6 x 10 | 13, 14, 15, 16, 19 | 150–400 |
| `junk` | thuyền buồm Tống–Nguyên (phiếu ep17) | 13, 17 | 2.400 |
| `cart`, `sacks` | xe hai bánh, bao thóc | 16, 18, 19 | 200 |
| `market_kit` | quầy, lọng, gánh, chum | 14, 19 | 300 |

**Máy vẽ cần thêm (không phải mô hình):** nước nông trên bộ theo đường cong (sông, suối, hào); đường đất; viền sương (ep14, ep18); tán rừng mờ khi có người; cờ đổi màu; ghép tường theo danh sách đoạn trong `terrain.solids`.

---

## C. Phiếu từng trận

### ep10 · Đại La 931 · luật `dai_la`
- **Người chơi:** đứng trong vòng đỏ (bán kính 9,5 m) ở **ba cổng** để hạ từng cổng; lính gác gần cổng làm chậm; sau 130 giây viện binh tới; rồi đánh Trần Bảo. Phải thấy: cổng nào còn của địch (cờ xám), cổng nào đã lấy (cờ đỏ `8b2f3c`), vòng tiến độ.
- **Cảnh:** thành hình bầu dục 54 x 66 m quanh điểm (161, 63); cổng tây (134, 63), bắc (161, 30), nam (161, 96), hở 14–17 m. Đường từ tây vào cổng tây, hai rừng góc trái. Đồng bằng bằng phẳng, **không có núi gần**. Toàn thư chép cuối tháng chạp: trời đông nhiều mây, cỏ úa [S].
- **Địch:** lính Nam Hán, màu `8b2f3c`. Tướng: mũ trụ, choàng chàm, giáp sẫm, đao cán dài có tua. Chức Trần Bảo là *thừa chỉ*, "tướng" là cách gọi của game.
- **Dựng:** REUSE `soldier_han` cho nhẹ, cung, nặng; `officer_han` phóng to cho lính nặng; `general` kiểu Nam Hán; `gate_tower`, `palisade`, `tree`, `rock`, `house/1`. NEW: 4–6 `tile_house` mái ngói xám đỏ trong thành, cao không quá 5 m và nằm **trên rào phía bắc**, giữa thành để trống đánh nhau.
- **Màu:** đất `c9a468`, gạch `7d7a72`, ngói `b8562f`, cỏ `9a9a52`.
- **Nhãn:** hạ thành trước, viện binh tới sau, Trần Bảo thua và chết [C] (repo `ep10_duongdinhnghe931.md`). Ba cổng, rào gỗ, số quân [H]. Gạch ngói Đại La [C][11t], dáng thành [H].
- **Tránh:** tranh 2D có chùa tháp, thuyền mui và cổng gạch vòm kiểu đời sau: không chép. Không treo chữ. Không dựng cảnh Trần Bảo bị giết.

### ep12 · Dẹp loạn 12 sứ quân, khoảng 965–968 · luật `dep_loan`
- **Người chơi:** đứng trong vòng vàng (12 m) của **ba trại** ở (67, 32), (94, 95), (139, 38) cho đầy thanh để **thu phục**; cờ nâu thành vàng; đủ ba trại thì đường tới thành Đỗ Cảnh Thạc (193, 63) mở.
- **Cảnh:** đồng cỏ có suối bắc–nam rộng 6 m ở giữa sân (lội được), núi đá vôi Hoa Lư ở rìa bắc và tây. Không có mùa trong sử. Sáng, nắng nhẹ.
- **Địch:** cũng là **người Việt**: dùng dáng `soldier_viet`, áo nâu đất `7a3a1a` đồng bộ, mũ da bốn cạnh; nặng có giáp da, khiên gỗ. Tướng: giáp da nâu, áo lục, choàng đỏ, mũ trụ tua đỏ, đao dài.
- **Ta:** khác địch bằng **khăn đỏ, áo sáng**, vòng xanh dưới chân.
- **Dựng:** REUSE `soldier_viet`, `general` kiểu sứ quân, `flag_post`, `hill`, `rock`, `tree`, `house/1`. NEW `camp`: nền 8,8 x 6 m rào thấp 0,8 m ba mặt (mặt nam hở), lán rơm, bếp, cột cờ 5 m; khi thu phục thì cờ vàng lên và lính trong trại ngồi nghỉ. Thành Đỗ Cảnh Thạc: bờ đất dưới 0,4 m vòng bán kính 19 m, bốn chòi, `earth_wall` cao chỉ ở rìa đông ngoài sân.
- **Nguồn cỡ:** khu Đỗ Động Giang ghi một thành **vuông cạnh 170 m, cao 1,5–2 m, chân 9,5 m, bốn góc lượn** [S][15t]. Vậy thành của ông là lũy **đất thấp**, không phải tường đá.
- **Nhãn:** có 12 sứ quân, vừa đánh vừa thuyết phục [C]. Ba trại, trận này [H]. Cờ lau là truyền thuyết: được đặt vài bụi lau ở rìa, không làm cờ hiệu.
- **Tránh:** vẽ sứ quân như giặc ngoại xâm; tranh 2D có cổng mái ngói đỏ cong, bỏ.

### ep13 · Lê Hoàn đánh Tống 981 · luật `le_hoan` · sông
- **Người chơi:** chèo thuyền; **hai mặt trận** ở (103, 22) "sông" và (103, 53) "đường bộ"; đứng 1,5 giây cạnh cờ (vòng 12 m) để bố trí, bãi phục kích bán kính 19 m có hiệu lực 30 giây; mỗi lúc chỉ một nơi. Cờ đỏ thành vàng.
- **Cảnh:** cửa sông Bạch Đằng, phải là biển (đúng: hạm đội Tống từ biển vào). Tháng giêng đến tháng tư dương lịch: **lạnh, mưa phùn**, nước xám `8fa3a8`, cây vẫn xanh. Không có luật triều.
- **Mặt trận đường bộ nằm trên nước** trong luật (thuyền vẫn chạy qua). 3D: **doi cát ngập 0,2 m** màu `c9b184`, mấy thân gỗ chắn nổi, lán ở bờ nam; không dựng đất khô cao.
- **Địch:** nhẹ, cung = `small_ship`; nặng = `big_ship`; tướng Hầu Nhân Bảo đứng trên thuyền chỉ huy, 2D dùng hình thuyền đầu rồng chung. Áo `9a2a2a`.
- **Dựng:** REUSE toàn bộ cảnh 938 (đổi ánh sáng), `light_boat`, `stake` (5 cọc), `flag_post`, `soldier_song`, `general` kiểu Tống. `small_ship`, `big_ship` chỉ cần đổi cờ trơn và lính. NEW: doi cát ngập.
- **Nhãn:** hai đường thủy bộ [C]; nơi Hầu Nhân Bảo chết còn tranh luận; Lê Hoàn có dùng cọc hay không là **chuyện còn tranh luận**, nên cọc ở đây thưa, không mũ sắt [H]. Số liệu Tống 981: 200 thuyền, một vạn bộ giáp của ta bị lấy [C theo Tống sử][2].
- **Tránh:** biển ghi "Chi Lăng"; lính xăm chữ trên trán (có trong nguồn năm 990 nhưng khó xem với trẻ); Dương Vân Nga trong trận.

### ep14 · Dời đô 1010 · luật `doi_do` · sương, giữ bến
- **Người chơi:** giữ **cờ đoàn dời đô** ở (52, 69); lần lượt đứng ở **ba cọc khảo sát** (112, 66), (49, 76), (166, 93), vòng 8 m, 3,5 giây, khi trong 23 m không có địch. Mỗi cọc một ý của Chiếu dời đô.
- **Cảnh:** bờ sông Hồng: sông rộng 25 m ở mép bắc, cầu bến ở khoảng (153, 15), sậy; thành Đại La ở mép nam, cổng rộng 27 m giữa. Tháng bảy âm lịch: cuối hè, **nước to, đỏ phù sa** `b07a4e`, trời sau mưa, sương sớm là của game.
- **Địch:** cướp **hư cấu**, `faction_color` vàng `d9a520`: dùng cho khăn, đai; áo nâu. Đầu lĩnh: áo nâu mở, áo khoác da, khăn đỏ, gươm bản rộng.
- **Dựng:** REUSE `bandit`, `target_flag`, `flag_post`, `jetty`, `sampan`, `reeds`, `palisade`, `village_house`, `brick_wall`, `city_gate` một cửa. NEW `royal_boat`: thuyền vua **14 x 3 m** đậu ở cầu bến, mui ngói gỗ, lọng vàng, chở hòm sách; không có vua đứng trên; dân và quan nhỏ khiêng hòm ở hậu cảnh. NEW cọc tiêu: cột 6 m, dây đo, chồng gạch.
- **Nhãn:** dời đô tháng bảy năm 1010, ý của Chiếu [C]. Trận đánh, cướp, Tí [H]. Rồng vàng là **truyền thuyết**: nếu thêm thì chỉ là **đám mây hình rồng** rất nhạt, lúc kết thúc, kèm nhãn truyền thuyết.
- **Tránh:** cho cướp áo vàng (màu vua); tường vàng mái đỏ kiểu Huế trong tranh nền; Tháp Rùa, Khuê Văn Các.

### ep15 · Như Nguyệt 1077 · luật `line` · sông
- **Người chơi:** chặn lính Tống từ bờ bắc (y = 8) sang; qua vạch **y = 50 m** là mất điểm phòng tuyến (10 điểm, lính nặng trừ 3). Phải thấy: vạch, chỗ sắp thủng, số điểm.
- **Cảnh:** sông Cầu. Sông thật rộng hơn 100 m [S][16]; game 42 m mặt nước. Tháng 1–2: khô lạnh, trời trắng đục, nước **xanh xám, thấp**, bãi bùn lộ, sậy trổ bông. Bờ bắc: rừng thấp, lều Tống, bè, máy bắn đá xa.
- **Phòng tuyến:** lũy đất "đóng cọc tre dày mấy tầng", hố chông ở bãi [S][16]; Wikipedia Anh ghi nhiều lớp lũy và hàng cọc tre, chông dưới lòng sông, khoảng 400 thuyền [S][17]. Các trại chỉ ở chỗ trọng yếu, không phải tường liền cả sông.
- **Vướng luật:** thuyền người chơi xuống tới y = 62 m, tức **qua cả vạch lũy**. 3D: đặt lũy thấp 1,2 m trên bãi **ngập 0,2 m**, khe rộng 10 m ở giữa và hai đầu; phía sau là nước nông đến bờ nam thật. Thuyền xuyên qua tường tre kín là sai, nên rào chia từng quãng hở.
- **Địch:** bè và thuyền nhỏ, không phải chiến hạm biển. Nhẹ = `raft` chở 3 lính giáo; cung = `raft` có phên tre và nỏ; nặng = **bè lớn 8 x 5 m** chở 6 lính giáp (sử: bè chở 500 người [S][16]). Quách Quỳ đứng trên bè có lọng và cờ trơn.
- **Dựng:** REUSE `light_boat`, `soldier_song`, `general` Tống, `earth_wall`, `palisade`, `mangrove/1`, `drum_flag` (bỏ biến thể cờ Nam Hán). NEW `war_raft`, đoạn cầu phao cháy dở làm cảnh, `trebuchet` kiểu **người kéo dây** ở bờ bắc 5 x 6 m.
- **Màu:** nước `a9bfc4`, lũy `a4472f` pha `8a6a43`, tre `a8a04a`, Tống `b83a2e`.
- **Nhãn:** lũy, rào tre, hai lần vượt sông hỏng, giảng hòa [C]. Quách Quỳ bị hạ [H]: **cho ông quay bè rút về bắc**, không ngã.
- **Tránh:** súng; chữ thơ "Nam quốc sơn hà" trên trời như thật (tác giả còn tranh luận); xác người trên sông.

### ep16 · Diên Hồng, 1285 · luật `thanh_da` · giữ cờ
- **Người chơi:** chạy tới **bốn kho lương** (81, 50), (94, 23), (139, 63), (134, 101), đứng cạnh 2 giây (vòng 10 m) chở thóc đi **trước khi giặc tới** (chúng cướp sau 3 giây); giữ cờ ở (34, 63). Phải thấy từ xa: kho còn thóc, kho đã trống (cờ xanh), kho bị cướp (cờ đỏ).
- **Cảnh:** làng ven sông vùng Thăng Long, suối 9 m ở giữa, ruộng nước, 5 nhà, đường đông–tây. Chiến sự đầu năm tới tháng sáu dương lịch 1285; chọn **đầu hè**: lúa vừa gặt, trời oi vàng. Đá trên bản đồ nên thành **gò đất, đống rơm, bờ đá thấp**: đồng bằng không có núi đá.
- **Địch:** Nguyên, `2f6f9f`. Nhẹ: giáo, áo cài chéo xanh; cung: cung cong ngược; nặng: giáp lá dài. Toa Đô: mũ chóp viền lông thú, áo lam, giáp da nâu, choàng đỏ, gươm cong. Từ phía nam lên.
- **Ta:** lính Trần theo A4. Cứu người (mục tiêu phụ) là dân làng áo thâm.
- **Dựng:** REUSE `soldier_yuan`, `general` Nguyên, biến thể lính Trần, `village_house`, `paddy`, `cart`, `sacks`, `target_flag`, `reeds`. NEW `granary`: kho **chân cột** 9 x 9 x 7 m (2D: thân 9,2, mái 12 m), vách ván `8a5a33`, mái rạ `d7b25a`; 4 trạng thái: đầy (3 bao thóc), đang dỡ, trống (cửa mở tối, cờ xanh), bị cướp (mái sẫm, cờ đỏ).
- **Nhãn:** vườn không nhà trống, thiếu lương, Toa Đô bị giết 1285 [C; nơi chết khác nhau, Toàn thư chép ở Tây Kết [18]]. Kho trên cột: **chưa có hiện vật** [S]. Đền Trần Thương gắn với kho lương qua tục truyền, sử không chép [19t].
- **Tránh:** đốt nhà dân cho "đẹp"; đầu Toa Đô; cờ Mông Cổ hiện đại; lính Nguyên vẽ hung dữ dị dạng.

### ep17 · Bạch Đằng 1288 · triều và cọc
- **Người chơi:** như 938: nhử lúc triều lên, đánh lúc rút, cắm thêm cọc; kết thúc là **bắt sống** Ô Mã Nhi.
- **Cảnh:** REUSE cảnh 938, khác ba điều. (1) Ngày 9 tháng 4: **xuân ấm, nồm, nắng hé**, lá non `7f9a45`, không phải trời đông bạc. (2) Cọc nằm ở **các nhánh** Chanh, Kênh, Rút [S][20]: thêm một cửa nhánh ở bờ bắc và cù lao thấp. (3) **Hướng ngược 938:** hạm đội Nguyên **từ trong sông rút ra biển**. Bên phải (nơi địch vào) phải là khúc sông và rừng, **không phải biển mở, không có mặt trời trên biển**; biển ở phía trái xa.
- **Cọc:** Toàn thư: cắm trước và **"phủ cỏ rậm lên trên"** [C][18]. NEW: biến thể `stake` có bó cỏ úa `a39a4a` ở đầu lúc chuẩn bị, cỏ trôi khi triều lên. Yên Giang: dài 2,6–2,8 m, ø 20–30 cm, xem bảng A5 của `938-3d.md`. Bịt sắt: nguồn không thống nhất, **không** làm mũ sắt to như 938.
- **Địch:** Toàn thư: quân gồm Mông Cổ, người Hán phía nam, Vân Nam, người Lê Hải Nam; bắt hơn 400 "**thuyền tuần**" nhỏ [C][18]. Nhẹ, cung = `small_ship` đổi màu lam lục `1f7a6d`, bỏ tường đỏ; nặng = `junk`; Ô Mã Nhi trên `junk/1`.
- **NEW `junk`:** xác thuyền Nguyên ở Takashima có **sống đáy và nhiều vách ngăn**, sống còn 12 m, ước dài từ 20 m [S][21t]. Dựng 16 x 5 m (chỉ huy 22 x 7): mũi vát, đuôi cao, **hai cột, buồm chiếu có nan ngang** `a9743a`, mạn có phên che, không tường răng cưa, không đầu rồng, không súng mạn. Khác hẳn thuyền Nam Hán hộp vuông một cột.
- **Ta:** thuyền nhẹ dài, đuôi **xòe cao như cánh chim** (A4): NEW biến thể `light_boat/2`, 8 x 1,5 m; lính Trần áo đen, khăn đỏ. Trống da trăn đen đốm trắng; cờ bốn dải (hình sao, không thần).
- **Nhãn:** kế triều và cọc, Ô Mã Nhi bị bắt [C]. Dáng thuyền hai bên [S]. Sậy [H].
- **Tránh:** "nước đỏ cả sông" (Toàn thư có câu đó; game không vẽ máu); gọi cọc này là của 938; kể chuyện dìm thuyền Ô Mã Nhi.

### ep17b · Nhà Hồ, Đa Bang 1407 · luật `tay_do` · giữ cờ
- **Người chơi:** giữ cờ ở (34, 63) trong ô vuông đá **35 x 35 m**; đứng cạnh **bốn súng** ở bốn góc (vòng 6 m, 1,4 giây) để nạp, súng bắn xa 30 m, chờ 8 giây; thanh **lòng dân** tụt dần. Phải thấy: súng nào sẵn, súng nào nguội.
- **Cảnh:** nơi đánh là **Đa Bang** bên sông Hồng; đá là của **Tây Đô** ở Thanh Hóa: game ghép hai nơi. Đề nghị: sân và lũy theo Đa Bang, tường đá thấp là "ý tưởng Tây Đô", cổng đá đặt **ở hậu cảnh phía tây**. Tháng 1: lạnh khô, sương mỏng, cỏ vàng.
- **Đa Bang theo Minh thực lục** [C][22]: **lũy đất cao dốc**, nhiều lớp hào, trong hào và ngoài hào dày **chông tre**; quân Minh leo thang mặt tây nam, đốt đuốc thổi kèn làm hiệu; ngựa **trùm hình sư tử vẽ**; súng và tên lửa làm voi nhà Hồ quay lại.
- **Tây Đô** [C, số đo lệch nhau][23t]: tường đá cao 5–6 m; cổng nam dài khoảng 34 m, cao khoảng 10 m, **ba cửa vòm** cỡ 5,8 x 5,8 m; khối đá thường 1,4–2 x 1 x 0,7 m. Ngày nay **không còn lầu trên cổng**.
- **Địch:** Minh, `faction_color` lục xám `4f7d6a`; tướng đỏ. Áo lính: đỏ gạch `a4472f` làm chính, viền lục [đỏ: S; lục: H]. Nặng mang khiên lớn. Trương Phụ: mũ sắt chóp nhọn tua đỏ, gương hộ tâm, choàng chàm.
- **Ta:** giáo, cung và **voi** (có trong `army_types`).
- **Dựng:** REUSE `soldier_ming`, `general` Minh, `elephant`, `target_flag`, `palisade`, `village_house`, `earth_wall`, `city_gate` ba cửa thân đá (chỉ hậu cảnh). NEW `stone_line`: khối đá 4,6 x 2,6 m, **cao 0,6–0,8 m**, cách nhau 0,4 m, vì mọi người đi xuyên được. NEW `old_gun`: nòng đồng ngắn `8a6a3a`, đai gờ, dài 3,4 m (phóng to cho dễ thấy; đạn đá thật ø 5–7 cm [24t]), kê **giá gỗ có chốt xoay**, không bánh xe kiểu thế kỷ 18; trạng thái nguội (khói, xám), nạp (ngòi sáng), bắn.
- **Nhãn:** Đa Bang thất thủ tháng 1 năm 1407 [C]; giữ được thành là [H], lời kết phải nói. Lòng dân: câu của Hồ Nguyên Trừng [C], thanh đo [H].
- **Tránh:** súng Tây; voi bị thương nhìn thấy; Trương Phụ ngã chết (ông thắng trận thật: cho ông **lui**); chê hoặc tôn Hồ Quý Ly bằng hình.

### ep18 · Chi Lăng 1427 · luật `chi_lang` · sương
- **Người chơi:** nấp trong hai rừng, **đợi** đoàn quân Minh đi hết đường tới **cờ đỏ** (71, 73) cạnh bãi lầy rồi phục kích; đánh sớm thì đuôi đoàn chạy mất. Phải thấy: đường đi (dấu mũi nhọn), vòng bẫy 16 m, 10 lính nấp, đầu đoàn.
- **Cảnh:** đường từ (217, 63) sang tây qua **cửa ải** đá ở x = 146, khe rộng khoảng 17 m; rừng bắc và nam tại x = 105; bãi lầy 34 x 28 m ở (58, 76); suối 9 m góc đông bắc. Thật: thung lũng bầu dục dài khoảng **4 km, rộng 1 km**, tây là vách đá vôi Cai Kinh, đông là dãy núi đất Thái Họa, sông Thương chảy giữa [S][25t]. Ngày 20 tháng 9 âm lịch [C][26]: đầu thu, rừng xanh, cỏ lau trắng. **Sương là của game.**
- **Địch:** Minh `a83232`, đi **thành hàng**: nhẹ giáo đỏ, cung, nặng giáp. Xe lương và ngựa có trong tranh 2D và hợp với Toàn thư (bắt được ngựa, lừa, trâu, quân nhu) [C][26]. Liễu Thăng: như `general` Minh, **cưỡi ngựa** nếu kịp (tranh truyện vẽ vậy), luật vẫn là hình tròn.
- **Ta:** áo nâu, lục lá; cành lá cài khăn. Toàn thư chép phục binh có **năm voi** [C][26]; `army_types.json` hiện ghi "không có voi": nếu muốn thì chỉ đặt voi ở hậu cảnh và báo giáo viên.
- **Dựng:** REUSE `soldier_ming`, `general`, `hill` (vách, gần hơn 938, phía bắc), `rock`, `tree`, `bush`, `flag_post` 9 m, `cart`, `horse`, `mangrove/1`. NEW `marsh_patch` (nước đục `4f5a2e`, cỏ năn, cọc nghiêng), NEW `ambusher` = `soldier_viet` ngồi trong bụi, lúc bung thì đứng.
- **Nhãn:** giả thua, phục binh, Liễu Thăng bị giết ở núi Mã Yên [C][26]. Chỗ lầy: có ở Wikipedia Anh, không có trong đoạn Toàn thư tôi đọc [S].
- **Tránh:** cảnh chém; "hòn Liễu Thăng đá cụt đầu" (truyền thuyết); Trường Thành hay cổng ải kiểu Tàu; rừng thông.

### ep19 · Hồng Đức, Thăng Long · giữ cờ, không có luật riêng
- **Người chơi:** giữ cờ kinh thành trước **toán cướp hư cấu** để sĩ tử yên tâm học. Bài học là luật, thi cử, bia tiến sĩ, không phải trận đánh.
- **Cảnh:** sân do máy sinh: đường đông–tây, hai cụm đá thành khe, rừng, rào cong quanh cờ, vài nhà. 3D đổi da cho hợp kinh thành: đá thành **gò đá cảnh, gốc đa**; nhà (`hut`) thành `tile_house` nhỏ. Hậu cảnh bắc và tây: cổng gạch kiểu Đoan Môn, chợ, hồ sen, thuyền mui. Trời nắng, sáng nhất trong 11 trận.
- **Địch:** `bandit`, nâu `7a5a2c`.
- **Ta:** lính canh nón sơn đỏ `b8321f`, áo ngắn nâu đỏ, giáo; ít người áo giáp.
- **Dựng:** REUSE `bandit`, `target_flag`, `city_gate` 5 cửa (bỏ lầu tám mái kiểu Nguyễn, thay lầu thấp một tầng ngói), `brick_wall`, `tile_house`, `market_kit`, `sampan`, `palisade`. NEW `stele`: bia đá trên lưng **rùa** 1,2 x 2,2 x 1,8 m, không khắc chữ đọc được; 5–6 tấm một hàng ở rìa, **không cho đánh hỏng**. NEW `scholar`: học trò áo giao lĩnh xanh lam, khăn, ống quyển, ở hậu cảnh.
- **Nhãn:** cải cách, thi cử, bia 1484 [C]; trận đánh [H]. Nhà vua không xuất hiện.
- **Tránh:** Khuê Văn Các (1805); cánh chuồn, bổ tử cho người thường; cột cờ Hà Nội; đặt chiến trận vào Văn Miếu.

### ep19b · Trịnh–Nguyễn, làng hư cấu · luật `luy_thay` · giữ cờ
- **Người chơi:** lũy đất dọc sân ở x = 98,6 m, dày 3,6 m, **ba cổng** hở 15 m ở y = 25, 63, 101; cướp chen nhau ở cổng làm cổng yếu; đứng gần (vòng 14 m) để sửa. Phải thấy: độ bền từng cổng, cổng thủng.
- **Cảnh:** làng ven sông Quảng Bình: đồi cát thấp, phi lao **không có** (cây nhập sau), dừa ít, tre, ruộng, nhà rạ. Nắng gắt, gió, cát sáng `e3cf9a`.
- **Lũy thật** [S, các nơi chép khác nhau][27][28t]: cao khoảng 6 m (1 trượng 5 thước), dài khoảng 12 km đoạn chính, **ngoài đóng cọc gỗ lim, trong đóng cọc tre**, đất đắp năm bậc, voi ngựa đi được trên mặt; có ụ súng. Lũy Trường Dục cao 3 m, chân rộng 6 m. Năm 1630–1631.
- **Dựng lũy game:** cao **2,2–2,5 m**, hai sườn thoải có bậc, vì nhân vật chính đi ngang qua được; phía đông hàng cọc gỗ, phía tây tre; `gate_tower` nhỏ ở mỗi cổng; cánh cổng có 3 mức: chắc, nứt, đổ (mảnh gỗ). Không đặt súng: dân làng không có.
- **Địch:** `bandit`, xám `5c5a4e`, **không cờ hiệu**. Tuyệt đối không mang dấu hiệu quân Trịnh hay quân Nguyễn.
- **Ta:** **dân làng**: áo vải nâu, chàm, tóc dài búi, chân đất, gậy, mác, đòn gánh; có phụ nữ. Nón rộng vành được dùng ở thời này [S].
- **Dựng:** REUSE `bandit`, `earth_wall`, `gate_tower`, `village_house`, `paddy`, `target_flag` cờ trơn nâu lục, `tree/1`, `tree/2`. NEW giếng làng, cây đa; cánh cổng 3 mức.
- **Nhãn:** Lũy Thầy, bảy lần đánh lớn, không ai thắng hẳn [C]; làng, cướp, ba cổng [H].
- **Tránh:** làm đẹp nội chiến; cảnh làng cháy; cờ năm màu lễ hội như tranh 2D; đặt tên làng có thật.

---

## D. Nguồn
1. Quốc Sử Quán (blog), trang phục quân đội thời Lý, dẫn Toàn thư năm 974: https://quocsuquan92.blogspot.com/2016/07/trang-phuc-quan-oi-thoi-ly-trang-bi-nhe.html
2. Giáp trụ Việt Nam: https://vi.wikipedia.org/wiki/Gi%C3%A1p_tr%E1%BB%A5_Vi%E1%BB%87t_Nam
3. (t) Bộ nhân giáp thời Tống: http://dragonsarmory.blogspot.com/2024/06/song-dynasty-heavy-infantry-armor.html · https://baike.baidu.com/en/item/Infantry%20Armor%20of%20the%20Song%20Dynasty/1491840
4. Royal Armouries, vũ khí và giáp Mông Cổ: https://royalarmouries.org/objects-and-stories/stories/the-mongols/arms-and-armour-of-the-mongol-empire
5. (t) https://en.wikipedia.org/wiki/Military_of_the_Yuan_dynasty
6. Quốc Sử Quán (blog), trang phục quân đội thời Lê sơ: https://quocsuquan92.blogspot.com/2016/07/trang-phuc-quan-oi-thoi-le-so.html
7. (t) *Minh sử* q.67, áo lính: https://zh.wikisource.org/wiki/%E6%98%8E%E5%8F%B2/%E5%8D%B767 · *Đại Minh hội điển* q.193: https://ctext.org/wiki.pl?if=gb&chapter=631350
8. Giáp thời Minh (blog chuyên đề): https://greatmingmilitary.blogspot.com/2024/09/brigandine-armours-of-ming-dynasty.html
9. (t) Borri, Baron về người Việt thế kỷ 17: https://znews.vn/phong-tuc-nguoi-viet-the-ky-17-qua-goc-nhin-nguoi-ngoai-quoc-post1133729.html · https://danviet.vn/nguoi-viet-the-ky-17-an-mac-sinh-hoat-nhu-the-nao-20220601124644449-d1022712.html
10. Trần Phu (陳孚), *An Nam tức sự* có chú, trong *Nguyên thi kỷ sự* q.9: https://zh.wikisource.org/wiki/%E5%85%83%E8%A9%A9%E7%B4%80%E4%BA%8B/%E5%8D%B709
11. (t) Khảo cổ Hoàng thành Thăng Long, lớp Đại La: https://nghiencuulichsu.com/2015/08/03/phat-hien-khao-co-hoc-ve-hoang-thanh-thang-long/ · https://hoangthanhthanglong.vn/nguoc-dong-lich-su-ha-noi-thoi-ky-tien-thang-long-ky-2-he-thong-thanh-luy/
12. (t) Tường thành Hoa Lư: https://cand.vn/he-lo-bi-mat-ket-cau-thanh-co-hoa-lu-post773288.html · https://vnexpress.net/phat-hien-dau-tich-thanh-co-hoa-lu-khi-dao-mong-nha-4834001.html
13. (t) Vật liệu kiến trúc Lý–Trần, Bảo tàng Lịch sử Quốc gia: https://baotanglichsu.vn/en/Articles/3188/16798/architectural-decorative-materials-in-the-ly-and-tran-dynasties-in-11th-14th-centuries-part-1.html
14. Đoan Môn: https://hoangthanhthanglong.vn/doan-mon/
15. (t) https://vi.wikipedia.org/wiki/Khu_di_t%C3%ADch_%C4%90%E1%BB%97_%C4%90%E1%BB%99ng_Giang
16. Trận Như Nguyệt (dẫn Phan Huy Lê và cộng sự 1998): https://vi.wikipedia.org/wiki/Tr%E1%BA%ADn_Nh%C6%B0_Nguy%E1%BB%87t
17. https://en.wikipedia.org/wiki/Battle_of_Nh%C6%B0_Nguy%E1%BB%87t_River_(1077) (dẫn Taylor 2013, Anderson 2008)
18. Toàn thư, Bản kỷ q.5 (chữ Hán): https://zh.wikisource.org/wiki/%E5%A4%A7%E8%B6%8A%E5%8F%B2%E8%A8%98%E5%85%A8%E6%9B%B8/%E6%9C%AC%E7%B4%80%E5%8D%B7%E4%B9%8B%E4%BA%94 (đọc các đoạn Bạch Đằng 1288; đoạn Tây Kết: theo phiếu repo)
19. (t) Đền Trần Thương: https://www.24h.com.vn/du-lich-24h/ngoi-den-tho-duc-thanh-tran-tren-dat-kho-luong-c76a1546302.html
20. https://en.wikipedia.org/wiki/Battle_of_B%E1%BA%A1ch_%C4%90%E1%BA%B1ng_(1288)
21. (t) Xác thuyền Takashima: https://en.wikipedia.org/wiki/Takashima_K%C5%8Dzaki_Site · https://maritime-executive.com/article/13th-century-mongolian-shipwreck-found-off-nagasaki
22. *Minh thực lục*, 19-1-1407, bản dịch G. Wade: https://epress.nus.edu.sg/msl/reign/yong-le/year-4-month-12-day-11
23. (t) Thành nhà Hồ: https://en.wikipedia.org/wiki/Citadel_of_the_H%E1%BB%93_Dynasty · https://www.vietnam.vn/en/kham-pha-thanh-nha-ho-kiet-tac-kien-truc-da-cua-nhan-loai
24. (t) Đạn đá thành nhà Hồ: https://vnexpress.net/kho-co-vat-hon-600-tuoi-o-thanh-nha-ho-4516209.html
25. (t) Ải Chi Lăng: https://vi.wikipedia.org/wiki/Chi_L%C4%83ng · https://chilang.langson.gov.vn/node/1730
26. Toàn thư, Bản kỷ q.10 (chữ Hán), năm 1427: https://zh.wikisource.org/wiki/%E5%A4%A7%E8%B6%8A%E5%8F%B2%E8%A8%98%E5%85%A8%E6%9B%B8/%E6%9C%AC%E7%B4%80%E5%8D%B7%E4%B9%8B%E5%8D%81
27. Lũy Thầy: https://nghiencuuquocte.org/2024/02/03/nhung-dieu-it-biet-ve-luy-thay/ (không dẫn sách sử)
28. (t) https://scov.gov.vn/dat-nuoc-con-nguoi/dat-nuoc-viet-nam/luy-thay.html

Chữ Hán ở [10], [18], [26] do tôi tự dịch: cần người đọc Hán Nôm xem lại. Dữ kiện không có số nguồn lấy từ phiếu `docs/research/ep*.md` của từng bài.

## E. Kiểm trước khi nộp
- [ ] Không súng trước ep17b; không áo đinh tán, đuôi sam, nón đỏ tua, mũ cánh chuồn.
- [ ] Không chữ quốc ngữ, không chữ Hán tự bịa trên cờ, bia, thuyền.
- [ ] Thứ đi xuyên được thì thấp; thứ chặn thì kín (bảng A1).
- [ ] Quách Quỳ, Trương Phụ **rút lui**; Ô Mã Nhi **bị bắt**; không ai bị chém trên màn hình.
- [ ] Sứ quân (ep12) và lính trong nội chiến là người Việt, không vẽ như ngoại xâm.
- [ ] Cướp ở ep14, ep19, ep19b không mang cờ của triều đại nào.
- [ ] Đổi đen trắng, thu còn 48 px: vẫn tách được hai phe, nhất là ep12 và ep19b (hai bên đều áo nâu).

## F. Chưa quyết
1. ep17: luật cho thuyền địch thoát sang **phải** khi nước rút; theo sử chúng ra biển (trái). Chỉ sửa hình, hay lật cả trận?
2. ep15: thuyền người chơi qua được vạch lũy. Giữ nước nông như trên, hay chặn người chơi ở y = 50 m (đổi luật)?
3. ep13: "mặt trận đường bộ" ở trên nước.
4. ep18: thêm năm voi theo Toàn thư hay giữ ghi chú cũ?
5. ep17b: tên bài và luật là Tây Đô, mục tiêu là Đa Bang.
6. ep16: bản đồ có nhiều tảng đá giữa đồng bằng sông Hồng.
7. Chưa có nguồn: màu áo lính Tống, cờ Lý, kho thóc Trần, súng nhà Hồ nguyên vẹn, dáng thuyền chiến Lý–Trần ngoài lời Trần Phu.
