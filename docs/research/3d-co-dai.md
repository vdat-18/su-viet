# Các trận thời cổ (ep00–ep08): phiếu dựng 3D

Tra ngày 2027-01-02. Mười một trận: ep00 ep01 ep02 ep03 ep04 ep04b ep04c ep05 ep06 ep07 ep08. Cách dựng mô hình: `docs/ui/18-ban-3d.md`. Phiếu mẫu, người, thuyền, màu chung: `docs/research/938-3d.md` (gọi tắt **938**).

**Nhãn sử:** **[C]** chắc (sử liệu hoặc hiện vật nói thẳng) · **[S]** suy đoán có cơ sở · **[H]** hư cấu, game tự chọn. Nhãn truyền thuyết ghi riêng **[TT]**.
**Nhãn việc:** **DÙNG** `tên` = mô hình đã có trong `src/view3d/models` · **CHUNG** `tên` = mô hình mới, nhiều trận dùng (bảng ở phần 2) · **MỚI** = chỉ trận này cần.

---

## 1. Điều chung cho cả nhóm

### 1a. Cỡ và chỗ đặt
- Trận bộ 224 x 126 m; trận nước (ep01, ep06) 224 x 72 m. Tọa độ dưới đây là (x; z) tính bằng mét từ góc tây bắc, lấy thẳng từ tệp luật. **Vòng vàng giữ đúng bán kính của luật**; vật dựng bên trong là hình minh họa.
- Người trên bộ đang được phóng theo `tex_h * 0.035`: lính nhẹ cao khoảng 5 m, lính nặng khoảng 11 m, tướng khoảng 16–20 m. Cổng, lũy, nhà phải chịu được cỡ đó. *Đề nghị:* hạ riêng hệ số của lính nặng và tướng là người (lính nặng khoảng 7 m, tướng 9–10 m); chỉ hổ, sóng thần mới to hẳn. Vật trong phiếu ghi theo **mét của cảnh** (khoảng 2,6 lần thật).
- Địa hình: ep02, ep04, ep05 có trong `src/data/maps.json`. Các trận khác do `terrain.gd` tự sinh theo mã bài, lần nào cũng như nhau. Người dựng cảnh phải **đọc `terrain.zones` và `terrain.solids`** (rừng, lau, cỏ, lầy, sông, đường, đá, nhà, lũy, rào), không đặt tay.
- Trận bộ có mục tiêu "giữ" (ep00, ep04c, ep08) được sinh thêm: hàng rào cọc hình cung có ba khe hở, tâm (13; 63), bán kính 49 x 38 m, và 2–4 mái nhà nhỏ bên trong.
- Vật cần giữ (`target`) ở 2D là cột cờ trên bệ gỗ tròn, cao 15 m. Không dùng lá cờ vuông viền nhiều màu của hình 2D: đó là kiểu cờ hội về sau. Thay theo từng trận (ghi trong phiếu).
- Các sự kiện giữa trận dùng chung: gánh lương hoặc bè lương, người bị vây, dân cần cứu, người đánh trống của địch, lính khiên, lính lao húc.

### 1b. Nhân vật người chơi
Ở 2D, người chơi là **một bạn trẻ không tên**: búi tóc, khăn đỏ, áo đỏ viền vàng, choàng xanh lục. `hero.gd` hiện là **Ngô Quyền**, không được dùng cho các trận này. Cần **CHUNG** `hero_young`.
Trưng Trắc, Bà Triệu, Triệu Quang Phục, Phùng Hưng là **bạn đồng hành**, chỉ xuất hiện khi đã qua bài một lần. 2D vẽ họ bằng hình chung kèm tên; 3D nên có hình riêng, nhưng làm sau cùng.

### 1c. Người Việt thời này mặc gì
| Thời | Nguồn nói | Dựng |
|---|---|---|
| Đông Sơn (ep00–ep02) | Tượng đồng: nam **đóng khố**, dao găm bên hông; nữ **váy ngắn** [1]. Trống Ngọc Lũ: người múa mặc váy/khố dài, mũ lông; người giã gạo để tóc dài hoặc búi [2] | Da trần, khố `a4472f`/`2b3a67`, dải đầu; búi tóc hoặc tóc ngắn; chân đất. Mũ lông **chỉ cho người đánh trống** |
| Nam Việt–Đông Hán (ep03, ep04) | Hậu Hán thư: dân Giao Chỉ "**búi tóc sau gáy, đi chân đất, vải chui qua đầu mà mặc**" [3]. Triệu Đà tiếp sứ Hán cũng **búi tóc, ngồi xoạc chân** [4] | Áo chui đầu không tay, dài tới hông `8a6a45`/`2b3a67`/`e6d2a5`, khố hoặc quần cộc, chân đất |
| Ngô–Lương (ep05, ep06) | Tiết Tổng (đầu thế kỷ III): "búi tóc, chân đất, áo chui đầu, **vạt trái**"; cũng nói một phần dân đã theo áo mũ phương Bắc [5] | Như trên, thêm vài áo vạt chéo, nón đan dẹt cho người chèo |
| Đường (ep07, ep08) | Chưa tìm được nguồn tả riêng. Nguồn gần nhất là năm 990 (**938**, B6) | **DÙNG** `soldier_viet` nguyên trạng |

Tất cả là [S] khi dựng thành lính. Lời sách Hán có giọng khinh miệt; chỉ lấy chi tiết áo, không lấy giọng. Không răng đen, không vẽ người nhếch nhác, không xăm mặt. Nón **chóp nhọn** kiểu nay: không dùng ở trận nào.

### 1d. Lính phương Bắc theo thời
Một thân người, đổi **mũ, giáp, áo, khiên**. Màu áo đều là [H]; màu riêng của trận lấy theo `faction_color`.
| Mã | Thời | Đầu | Giáp, áo | Vũ khí |
|---|---|---|---|---|
| `north/nam_viet` | Nam Việt, tk II TCN | Búi tóc lệch đỉnh, buộc dải; một số đội mũ da | Áo vạt chéo tới gối; giáp lá sắt xâu dây kiểu áo cộc (mộ vua Nam Việt: **709 lá sắt**) [6] | Kích/giáo dài, kiếm thẳng, nỏ |
| `north/han` | Đông Hán, tk I | Khăn vải đỏ nâu, mũ sắt tròn có che cổ | Áo vạt chéo, giáp lá sắt [7] | **Đao thẳng chuôi vòng**, kích, nỏ, khiên |
| `north/ngo` | Đông Ngô, tk III | Khăn hoặc mũ sắt chóp thấp | Như Hán, áo ngắn hơn | Đao chuôi vòng, khiên dài, nỏ |
| `north/luong` | Lương, tk VI | Mũ nhỏ ôm đầu | **Giáp hai miếng ngực–lưng có quai vai** (lưỡng đang) [7][8]; quần rộng **buộc dưới gối** [S] | Khiên bầu dục hoặc dài, đao thẳng, giáo |
| `north/duong` | Đường, tk VIII | Khăn phốc đầu đen, mũ sắt che gáy | Áo cổ tròn xẻ tà; giáp lá, khoảng 60% có giáp [7] | Giáo dài, cung, nỏ, đao thẳng |

`north/duong` = **DÙNG** `soldier_han` (tên trong mã; đó là lính Nam Hán cuối Đường), đổi màu. Nam Việt, Hán, Ngô, Lương: thêm kiểu mới. Cung là vũ khí bắn ở 2D; **nỏ** đúng hơn cho mọi trận phương Bắc, nhưng đạn vẫn là `projectile/2`.
**Không có ở cả nhóm:** đại đao cán dài lưỡi cong (2D cho mọi tướng "phương Bắc" cầm, kiểu về sau), cánh chuồn, ô vuông thêu trước ngực, áo đinh tán, giáp vảy "chữ sơn" (có nhắc từ thời Đường, hình chủ yếu thời Tống–Minh [7]), nón Thanh, đuôi sam, bàn đạp–thương kiểu châu Âu.

### 1e. Cướp (ep04b, ep04c, ep08)
Hư cấu; thẻ sử đã nói rõ "bọn cướp **không phải một dân tộc nào**". Vì vậy: khăn đỏ buộc lệch, áo cộc nâu vá, gi-lê da, quần cuốn, chân đất; **không** da sẫm hơn phe ta, không đồ trang sức Chăm, Khmer hay Ấn, không băng mắt, không cờ đầu lâu. Bắn: cung tre ngắn. Nặng: người to, khiên gỗ tròn ghép ván, chùy gỗ. Tướng: thêm choàng lục `56633f`, râu, gươm thẳng bản rộng (2D vẽ gươm cong to: bỏ).

---

## 2. Mô hình chung cần dựng
| Tên đề nghị | Trận | Cỡ trong cảnh (rộng x cao x dài, m) | Ghi chú |
|---|---|---|---|
| `hero_young` (cung/giáo/chèo) | cả 11 và nhiều bài sau | như `hero` | áo đỏ `b8321f` viền `d9a12b`, choàng lục `3f6b3a`, khăn đỏ, búi tóc |
| `soldier_lac` (giáo–khiên, cung–nỏ, trống, chèo) | ep00–ep06 | 0,9 x 1,9 | bảng 1c; khố và áo chui đầu là hai kiểu |
| `soldier_north` kiểu `nam_viet` `han` `ngo` `luong` x (nhẹ, nỏ, nặng) | ep02–ep06 | 0,9 x 2,2 | dùng lại thân của `soldier_han` |
| `boss_north` (4 đầu: Nam Việt, Hán–Ngô, Lương, Đường) | ep02, 03, 04, 05, 06, 07, 10 | 1,2 x 2,8 | một thân, đổi mũ–giáp–màu; giáo hoặc kiếm thẳng |
| `bandit` (nhẹ, cung, nặng, thủ lĩnh) | ep04b, 04c, 08 và ep14, 19, 19b, 21b | 0,9–1,2 x 2,1–2,8 | 1e |
| `villager` (nam, nữ, trẻ) | mọi trận có cứu dân, gánh lương | 0,8 x 1,8 | nón đan dẹt tối đa 1/4 |
| `palisade` (đoạn 4 m, cọc mút, cổng tre) | ep00, 01, 02, 04, 04c, 08 | 0,8 x 4 x 4 | cọc gỗ vót, buộc lạt, cao thấp không đều |
| `rampart` (đoạn 6 m, đầu lũy ở khe cổng) | ep02, 07, 08, 10 | 5,3 x 4–5 x 6 | mặt cắt hình thang; phủ cỏ hoặc lộ đất nện |
| `gate_wood` (cổng có chòi lợp tranh) | ep02, 04, 08 | 9 x 9 x 5 | hai trụ, sàn canh, mái tranh |
| `gate_tang` (cổng lũy, lầu gỗ lợp ngói) | ep07, 08, 10 | 12 x 12 x 7 | nền đất nện ốp gạch, lầu một tầng, ngói xám |
| `house` thêm kiểu Đông Sơn, kiểu Óc Eo | ep00, 01, 02, 04c | 11 x 8 x 8 | xem ep01, ep04c |
| `hut` (lán tranh sát đất) | ep00, 04, 08 | 7 x 5 x 6 | **DÙNG** `house/1` được |
| `tent` (lều vải/cỏ + bao lương + cờ nhỏ; kiểu cháy) | ep03, 06 và trại địch bài sau | 9 x 6 x 7 | cháy: khung tre đen, tàn tro |
| `cart` (xe bò hai bánh; bè lương; đôi quang gánh) | ep07 và sự kiện ở mọi trận | 4 x 3 x 7 | bánh gỗ nan to, không lò xo, không thùng kín |
| `goods` (bao, chum, sọt, bó gỗ, ngà) | ep03, 04b, 04c, 06, 07 | 1–2 | một lưới, nhiều màu |
| `flag_post` (cột cờ bệ gỗ, 3 kiểu vải) | ep02, 04, 07, 08; mọi trận giữ | 6 x 15 | vải đuôi nheo trơn, không chữ |
| `reed_land`, cỏ cao, khóm lúa | ep00, 03–06 | 2 x 3 | **DÙNG** `mangrove/1` cho lau; thêm bông trắng `f1e4bc` |
| `rock` (3 tảng) | mọi trận bộ | r 3,5–5,5 | có thể tách từ `hill` |
| `tree` thêm: đa/si rễ buông, chuối, cọ | ep04, 05, 04c, 03 | 10–19 rộng | `tree` có sẵn: tán rộng, cau, tre |
| `dugout` (thuyền độc mộc) | ep01, 06 | 1,6 x 1,2 x 8 | **DÙNG** `light_boat`, bỏ hàng ván, bớt người |
| `elephant` | ep05; ep17b, 20, 21 | 5 x 8 x 10 | bốn chân, vòi, tai cử động; kiểu có/không bành |
| `tiger` | ep00, ep19c | 3 x 4 x 8 | xem ep00 |
| `water_boss` (sóng) | ep01; lũ ep25b | 12 x 14 x 8 | xem ep01 |

**Rẻ nhất mà được nhiều trận:** `hero_young`, `soldier_lac`, `palisade`, `rampart`, `bandit`, `soldier_north`, `flag_post`. Bảy thứ này đủ mở cả 11 trận ở mức "đúng thời".

---

## 3. Phiếu từng trận

### ep00 — Từ Núi Đọ đến Đông Sơn: giữ mùa gặt (`mua_gat`)
- **Chơi:** đứng trong thửa lúa để đuổi thú; lúa hồi dần. Mất cả ba thửa là thua. **Phải thấy:** thửa nào còn bao nhiêu lúa, con thú nào đang ở trong thửa.
- **Cảnh:** làng ven sông thời Đông Sơn, mùa gặt, sáng nắng vàng, đồi xanh xa, tre, chuối, cau. Đất `c9a866`, cỏ `7f9a45`, trời `f4e6c8`.
- **Vật của luật:** ba thửa tròn bán kính 12,5 m ở (35,8; 32,8), (35,8; 93,2), (73,9; 63). **MỚI** `rice_plot`: bờ đất thấp, nước nông phản sáng, 40–60 khóm lúa `a8a24a`, bông `e0c25a`. Số khóm đứng = phần trăm lúa; khóm mất thì nằm rạp, trơ bùn `7a5a2a`. Bờ ruộng bằng phẳng, **không ruộng bậc thang**.
- **Địch là thú, không phải người.** 2D hiện dùng hình lính; chữ của bài nói thú, 3D sửa luôn. Nhẹ = **lợn rừng** (**MỚI** `boar`, 1,5 x 2,5 x 4, `4a3a2c`, bờm dựng, nanh ngắn), cũng hợp vai "lao húc". Nặng = **bò tót** (**MỚI** `gaur`, 3 x 6 x 8, `3b2416`, bốn chân trắng ngà, sừng cong). Vai "khiên": con lợn đầu đàn lưng đầy bùn. Con đầu đàn **không** cắm cờ, không đánh trống.
- **Trùm:** hổ, **CHUNG** `tiger`. Lông `e68c29`, bụng `f2e3bd`, vằn `21140d`, má trắng, tai tròn; đuôi, chân trước cử động: rình, vồ, quật. Mặt dữ kiểu tranh Hàng Trống, không máu. Thua: **quay đầu bỏ chạy vào rừng**, không nằm chết; cả bầy cũng bỏ chạy.
- **Phe ta:** `soldier_lac` kiểu khố: giáo mũi đồng `b0793a`, cung, khiên gỗ. Dân: liềm đồng, gùi.
- **Cần có:** DÙNG `tree/0,1,2`, `house`; CHUNG `hero_young`, `soldier_lac`, `palisade`, `tiger`, `villager`; MỚI `rice_plot`, `boar`, `gaur`. Vật cần giữ: kho thóc nhà sàn nhỏ thay cột cờ.
- **Nhãn:** lúa nước, liềm và lưỡi cày đồng, nhà sàn, khố–váy [C] [1][2][9]; hổ có trong trang trí đồ đồng Đông Sơn (báo phổ thông) [S]; lợn rừng, bò tót phá ruộng [H]; cả trận [H].
- **Tránh:** người đá mặc da thú (trận ở thời Đông Sơn, không phải Núi Đọ); đồ sắt sáng; chim thần; coi săn hổ là thành tích (loài nay bị đe dọa).

### ep01 — Hồng Bàng: giữ làng trước Thủy Tinh (`hong_bang`, trận nước)
- **Chơi:** nước lũ lấn từ đông sang; đứng ở gò cho đầy vòng để đắp đất, nước lùi. **Phải thấy:** mép lũ ở đâu, gò nào sẵn sàng, làng có bị ngập không.
- **Cảnh:** làng trên gò giữa nước, tre và lau quanh; mây đen kéo từ đông, mưa xiên, núi Tản xa phía tây. Nước thường `7fb0b5`; nước lũ `2f6f8f`, bọt `f4f0e0`.
- **Vật của luật:** mép lũ chạy từ x = 224 về x ≈ 23,5. Dựng thành **bậc nước cao 1–1,5 m có bọt cuộn**, phía sau nước đục và sóng nhanh. Ba gò ở khoảng (157; 16), (157; 37), (157; 59), bán kính vòng 9,5 m: **MỚI** `mound`, rộng 11 m, cao 2,6 m, mỗi lần đắp cao thêm 0,8 m tới 5,8 m; đất `8a5a33`, sọt đất, cọc tre giữ chân. Khi nghỉ: màu sẫm, phủ rơm.
- **Địch:** "quân nước" của truyền thuyết. Toàn thư kể Thủy Tinh dẫn **loài thủy tộc** đuổi theo, người miền núi **đan tre làm rào chắn nước, dùng nỏ bắn**, các loài vảy trúng tên thì chạy [10]. Vì vậy 3D nên vẽ **loài nước cưỡi sóng**, không phải thuyền lính: nhẹ = cá chép lớn trên ngọn sóng, bắn = rùa phun nước, nặng = cá sấu lưng nước (**MỚI** một bộ `water_folk`, 3 kiểu, 2,5 / 3 / 6 m dài, màu `2f6f8f` `4f8f9a` `56633f`, mắt vàng, kiểu tranh dân gian). Không gọi tên "thuồng luồng thật".
- **Trùm:** Thủy Tinh [TT]. 2D trong trận là **sóng cuộn**; chân dung có mũ miện hình sóng, râu, áo sóng. 3D: **CHUNG** `water_boss` = cột sóng chồm cao 14 m, trong bọt hiện nửa thân ông theo chân dung (mũ sóng xanh viền vàng, áo `2e75a0`). Thua: sóng hạ, rút về đông. Giữ vẻ uy nghi: đây là nhân vật tín ngưỡng.
- **Phe ta:** người chơi trên `dugout`; lính `soldier_lac` bắn nỏ. Vật cần giữ: cụm nhà ở (15; 36).
- **Nhà Đông Sơn:** theo trống Ngọc Lũ: **nhà sàn, hồi nhà gắn đầu chim** [2]; mái cong vồng là cách đọc hình quen thuộc [S]. Kiểu thêm cho `house`: sàn cao 2 m, mái rơm `c7963f` võng giữa, hai đầu vểnh, không ngói.
- **Cần có:** DÙNG `tree/2`, `mangrove/1`, `hill/1` (xa), `sky`, trống `drum_flag/0` (đổi thành **trống đồng** đặt trong làng, mặt sao, `b0793a`, không ở chiến tuyến); CHUNG `dugout`, `soldier_lac`, `palisade`, `house` Đông Sơn, `water_boss`; MỚI `mound`, `water_folk`, rào tre chắn nước.
- **Nhãn:** cả trận [TT]; nhà, trống, váy khố [C]; hình loài nước [H]. Luôn giữ chữ "Truyền thuyết" ở mép lũ.
- **Tránh:** đê dài có từ thời Hùng (luật đã ghi rõ: nguồn không nói); vua Hùng ra trận; rồng kiểu Lý, Nguyễn; đền thờ đá.

### ep02 — An Dương Vương: giữ Cổ Loa (`co_loa`, trùm 3 giai đoạn)
- **Chơi:** nỏ lớn giữa thành tự bắn; hết tên thì chạy tới kho đứng nạp. **Phải thấy:** nỏ, kho, cột cờ, ba hướng cổng, vòng đánh của trùm.
- **Cảnh:** mùa khô, đất đỏ ngả vàng `b98a4e`, hào nước xanh `4f8f9a` có sen, tre ngoài lũy. Ba vòng lũy đất: ngoài ở mép bản đồ; giữa 121 x 76 m, hở bắc và nam; trong 52 x 42 m, hở ba chỗ. Lũy cảnh dày 5,3 m, cao 4–5 m.
- **Nguồn:** lũy còn cao tới 12 m, chân rộng 25 m; vòng ngoài khoảng 8 km, có ụ canh; hào nối sông Hoàng Giang; đoạn lũy trong có phần 400–350 TCN [11]. Có ngói ống, ngói bẹt trong lũy; mái trên mặt thành mới là giả thuyết [11]. *Chọn:* lũy **đất phủ cỏ**, trên có **rào cọc thấp**, cổng gỗ mái tranh. Lầu ngói đỏ cong vút trong tranh 2D: bỏ.
- **Vật của luật:** bệ nỏ (112; 51,7), đường kính 11 m: **MỚI** `great_crossbow`, sàn gỗ cao 2 m, thân nỏ 9 m, cánh gỗ 9 m, lẫy **đồng** `b0793a`, xoay theo đích, mỗi loạt một mũi tên. Kho tên (112; 75,6), vòng 9,5 m: **MỚI** `arrow_store`, mái tranh hở, sọt và đống **mũi tên đồng ba cạnh**. Bốn bãi chông 20 x 12,6 m: DÙNG `stake/0` hạ thấp còn 1,5 m.
- **Nỏ:** mũi tên ba cạnh dài 6–11 cm, hàng vạn chiếc ở Cầu Vực; khuôn đúc ở Đền Thượng; lẫy đồng tìm thấy ở vài nơi [12] [C]. Nỏ bắn nhiều mũi, vuốt rùa [TT]. Cỡ nỏ trong game [H].
- **Địch:** quân Nam Việt: `soldier_north/nam_viet`, áo `8a5a2b`. Trùm "tướng Nam Việt (hư cấu)": mũ sắt nâu, tua đỏ, giáp lá `6a4a32` viền `d9a12b`, choàng chàm; **kích hoặc giáo dài**, trống lệnh.
- **Phe ta:** `soldier_lac` khố + tấm che ngực đồng vuông [S]. Cột cờ giữa thành, vải nâu đỏ.
- **Cần có:** CHUNG `rampart`, `palisade`, `gate_wood`, `flag_post`, `house` Đông Sơn, `soldier_lac`, `soldier_north`, `boss_north`; MỚI hai vật trên; hoa sen.
- **Tránh:** thành xoáy trôn ốc đúng nghĩa (Toàn thư chép "xoáy như hình ốc" [10], nay coi là truyền thuyết); gạch đỏ; Rùa Vàng hiện ra trong trận; cảnh Mỵ Châu; nói Nam Việt là "Trung Quốc" (bài ghi rõ sử gia còn bàn).

### ep03 — Triệu Đà: trạm sứ giả trong sương (`trieu_da`, có sương)
- **Chơi:** hạ địch làm thế căng; đứng ở trạm sứ giả cho dịu. **Phải thấy:** trạm từ xa (địch ẩn trong sương), vòng 11 m.
- **Cảnh:** đèo núi sương, đá, suối, thông và cọ; sáng lạnh, ánh xám lục. Đất `b79d6e`, đá `8d8577`, sương `dfe3dc`, lá `48703a`.
- **Vật của luật:** trạm (35,8; 63): CHUNG `tent` kiểu sứ: lều chiếu cỏ `c9b27a`, cờ nhỏ lục `3f6b3a` trên cột cao 7 m, bàn thấp, hai bó lụa, hộp **thẻ tre** (chưa có giấy). Thế căng: gió cờ mạnh, trời ngả đỏ; dịu: khói bếp thẳng.
- **Địch:** `soldier_north/nam_viet`, áo `6b4a8a`. Trùm tiên phong (hư cấu): trẻ, không râu, mũ đỏ viền vàng, **lông chim** vàng theo chân dung; giáp da nâu có dây buộc; choàng lục.
- **Phe ta:** `soldier_lac` áo chui đầu.
- **Cần có:** DÙNG `hill`, `tree/0`; CHUNG `rock`, `tent`, `goods`, `soldier_*`, `boss_north`; MỚI sương: lớp sương thấp dùng chung ep03, 05, 06, làm bằng `flat.gdshader`, không thêm shader.
- **Nhãn:** lúc căng lúc dịu, sứ Lục Giả, xưng đế rồi bỏ "xe mui vàng, cờ trái" [C] [4][13]; giáp lá sắt [C] [6]; trận và trùm [H].
- **Tránh:** mũ miện rủ hạt cho Triệu Đà trong trận; sơn phe theo cờ nước nay; kết luận ông là "ta" hay "giặc"; tùng bonsai và chùa kiểu tranh sơn thủy.

### ep04 — Hai Bà Trưng: dựng cờ (`tap_hop`)
- **Chơi:** tới năm cột cờ của các Lạc tướng, đứng cho đầy vòng, quân theo về; đủ ba thì Tô Định ra. **Phải thấy:** cột nào đã theo.
- **Cảnh:** mùa xuân, cửa sông Hát: bãi cát, sông cong bên phải rộng 16 m, lau, rừng tre bên trái, đường đất. Đất `d2ab6a`, tre `5b7c40`, nước `3f7f95`. Trời trong.
- **Vật của luật:** cột cờ ở (42,6; 63), (69,4; 25), (69,4; 101), (116,5; 38), (116,5; 91): CHUNG `flag_post` cao 6,5 m, vải **đỏ trơn** `c0392b`. Chưa theo: cờ cuộn, vải nhạt; đã theo: bung ra, thêm 2–3 dân và trống da. Đồn Hán: vòng rào cọc tâm (143; 63), bán kính 22 x 25 m, ba khe; dựng `palisade` + `gate_wood`, trong có hai nhà gỗ và cờ nâu sẫm.
- **Địch:** `soldier_north/han`, áo `8e1f17`, khăn nâu đỏ. Trùm Tô Định: người có thật [C], hình [H]: **mũ quan Hán nhỏ buộc quai**, áo thụng chàm đen tay rộng, kiếm thẳng. **Bỏ cánh chuồn và ô rồng trong chân dung 2D** (kiểu cả nghìn năm sau; `docs/can-giao-vien-duyet.md` đã ghi lỗi này). Thua: **bỏ chạy về phía sông** [C] [14].
- **Phe ta:** nam nữ lẫn lộn, `soldier_lac` áo chui đầu, giáo, rìu đồng, nỏ. Trưng Trắc (bạn đồng hành): theo chân dung: búi tóc, dải đỏ, áo đỏ họa tiết chim lớn; nhỏ bớt vương miện. Dáng đứng, tay giơ cờ.
- **Cần có:** DÙNG `tree/2`, `mangrove/1`; CHUNG như trên + `rock`, `hut`.
- **Tránh:** **voi** (phiếu cũ và `army_types.json` quyết định bỏ ở bài này); câu nói gán cho Hai Bà; cột đồng Mã Viện; cảnh chết ở sông Hát; đền thờ.

### ep04b — Champa: bến cảng (`cang_buon`)
- **Chơi:** thuyền buôn cập một trong hai bến; đứng ở bến cho đầy vòng thì nhận hàng, hồi sức. Cướp giữ bến thì không nhận được. **Phải thấy:** bến nào có thuyền, còn bao lâu, hàng gì.
- **Cảnh:** ven biển miền Trung, nắng trắng, cát `ecd59a`, biển `2e86a0`, cọ, dứa dại; **một tháp gạch** xa trên đồi. Bài trải từ 192 đến 1471; chọn khung **khoảng thế kỷ VII–X** để tháp gạch hợp lý.
- **Nước:** trận là "bộ", nhưng bến cần nước. Dựng hai vũng biển ăn vào từ mép bắc và mép nam tới sát bến (rộng 16–20 m). Luật vẫn cho đi qua: vẽ thành nước nông ngang gối, có vòng nước quanh chân.
- **Vật của luật:** bến (44,8; 27,7) và (44,8; 98,3), vòng 12 m, sàn 14 x 7,5 m: **MỚI** `quay`, cọc gỗ và ván `8a5a30`, cao 1,2 m. Thuyền neo cách bến 6,5 m về phía bắc: **MỚI** `trade_ship` 12–14 x 10 x 4 m. Hàng: CHUNG `goods` bó trầm `8a5a2a`, ngà `f1e4bc`, gỗ quý `6b4a22`.
- **Thuyền buôn:** chưa tìm được thuyền Chăm nào thời này. Gần nhất: thuyền **ván buộc dây** Đông Nam Á, và phù điêu Borobudur (thế kỷ VIII–IX): cột hai hoặc ba chân, **buồm vuông lệch nghiêng**, mái lái hai bên đuôi [15]. Dựng [S]: thân gỗ cong, mép khâu dây, một cột chụm ba chân, buồm chiếu lệch `e6d2a5`, hai mái lái. Bỏ phao cạnh cho gọn. **Không** buồm cánh dơi như tranh `sc04b_harbour`.
- **Địch:** `bandit`. Trùm thủ lĩnh cướp biển.
- **Phe ta: lính giữ cảng Chăm, MỚI** `soldier_cham`. Lương thư: nam nữ quấn **tấm vải bông ngang** từ hông xuống, tai đeo vòng nhỏ, người sang đi dép da, người thường chân đất; lọng và cờ bằng vải bông; ốc, trống [16]. Đường thư: vệ binh dùng **nỏ và giáo, giáp mây, cung tre**, cưỡi voi [17]. Dựng: khăn quấn `f4e6c8` viền `b8321f`/`2e6f8e`, giáp mây đan `c7963f`, búi tóc, giáo, khiên mây tròn.
- **Tháp:** `kalan` **MỚI**: thân vuông, mái ba tầng nhỏ dần, gạch đỏ `a8522f`, cửa quay đông, cao 18–25 m trong cảnh. Đền gỗ ở Mỹ Sơn thế kỷ IV; gạch còn lại sớm nhất khoảng thế kỷ VII [18]. Đặt xa, sạch, nguyên vẹn, **không đánh nhau quanh tháp**: Po Nagar nay vẫn là nơi thờ cúng.
- **Nhãn:** cảng, trầm, ngà [C]; áo, giáp mây, nhà sàn cửa quay bắc [C theo sách Hán]; thuyền [S]; cướp, trận [H].
- **Tránh:** gọi người Chăm là địch; tả màu da hay tóc theo lời sách Hán; tháp đổ nát; tượng thần trong trận.

### ep04c — Phù Nam, Óc Eo: mùa nước dâng (`nuoc_oceo`)
- **Chơi:** nước dâng 14 giây, rút 11 giây. Nước lên: địch lội chậm; đứng trong sân nhà sàn được che và hồi sức. **Phải thấy:** nước sắp lên, ba sân.
- **Cảnh:** đồng thấp cuối mùa mưa, trời cam tím lúc chiều, thốt nốt và lúa trời xa, núi Ba Thê mờ. Bùn `8a7350`, nước `3a6a7c` pha phù sa, cỏ `7f9a45`. Kênh đào thẳng chạy ngang cảnh, rộng 8–10 m.
- **Vật của luật:** sân ở (38; 38), (38; 88), (80,6; 63), bán kính 14 m: nền đất đắp cao 0,8 m, cầu ván, **nhà sàn Óc Eo**. Lũ: nâng mặt `water.gd` lên khoảng 0,7 m trong 1,5 giây; nền sân vẫn ló. Người ngập tới gối, có vòng nước.
- **Nhà:** Nam Tề thư: dựng nhà gỗ, **dân ở nhà gác**, lợp **lá to ven biển dài 8–9 thước đan lại**, lấy **rào gỗ làm thành** [19]. Khảo cổ: kênh giữa và kênh ngang, nhà cọc dọc kênh, khu khoảng 450 ha [20]. Dựng: sàn cao 2,2 m, mái lá dày `b08a50`, hai đầu hồi che phên; ghe buộc dưới sàn.
- **Thuyền (trang trí):** Phù Nam đóng thuyền dài 8–9 trượng, rộng 6–7 thước, **đầu đuôi như cá**; chở tới trăm người; đứng thì chèo dài, ngồi thì chèo ngắn, nước cạn thì chống sào [19][21]. Dựng 16 x 1,8 m, mũi và đuôi vểnh hình cá, không buồm. Rất đặc trưng, nên có một chiếc ở kênh.
- **Địch:** `bandit`, trùm thủ lĩnh. **Phe ta:** dân cảng quấn khố hoặc vải ngang, nữ áo chui đầu [19]; **DÙNG thân** `soldier_cham`, bỏ giáp mây, màu `2a5a6a` `f4e6c8`.
- **Cần có:** CHUNG `house` Óc Eo, `palisade`, `bandit`, `goods` (chum, hạt chuỗi); MỚI thuyền đầu cá; `tree` kiểu thốt nốt.
- **Nhãn:** nhà, thuyền, rào gỗ [C theo sách Hán]; kênh [C]; lũ theo chu kỳ, cướp [H].
- **Tránh:** đền Angkor; tượng thần hay tượng Phật trong trận; nón lá, áo bà ba, khăn rằn; tên nước nay trên bản đồ; cối xay gió, ghe máy.

### ep05 — Bà Triệu: rừng sương (`ba_trieu`, có sương, trùm 3 giai đoạn)
- **Chơi:** hạ địch khi đứng trong rừng để tăng khí thế; đủ 30 thì cú lướt thành **voi xông**. Viện binh Ngô tới sau 55 giây. **Phải thấy:** mình có đang trong rừng không, voi sẵn sàng chưa.
- **Cảnh:** rừng rậm Thanh Hóa, hai cây đa lớn ở (34; 19) và (197; 93), suối, dương xỉ, đá vàng rêu; ánh xuyên sương. Đất `b9924f`, lá `2f5233`/`5d7a3a`, rễ `b8562f`, sương `dfe6da`. Tán cây **mờ đi** khi che người chơi.
- **Voi (truyền thuyết):** CHUNG `elephant`, `8d8a86`, ngà `f1e4bc`, tấm phủ vàng `e0b43a`. 2D vẽ voi bán trong suốt; 3D giữ nét **như ảnh hiện lên**: voi mờ viền vàng bao quanh người chơi khi lướt, tan trong 0,5 giây. Chữ "(truyền thuyết)" phải còn. Toàn thư (thế kỷ XV) chép bà cưỡi đầu voi ra trận [22]; sử gần thời đó (Tam quốc chí) không nhắc tới bà [23].
- **Địch:** `soldier_north/ngo`, áo `2e5a4f` hoặc nâu đỏ. Trùm **Lục Dận**: người có thật, sử Ngô khen là dùng ân tín, của cải chiêu dụ [23]. Dựng trang nghiêm, không hung ác: mũ sắt chàm tua đỏ, giáp lá vàng nhạt, choàng đỏ, kiếm thẳng, cờ lệnh. Không đại đao.
- **Phe ta:** `soldier_lac` áo chui đầu. Bà Triệu (bạn đồng hành): theo chân dung: tóc dài, băng đỏ, áo vàng, choàng đỏ; áo vàng là [TT].
- **Cần có:** DÙNG `tree`; CHUNG cây đa, `rock`, sương, `elephant`, `soldier_*`, `boss_north`; MỚI dương xỉ, dây leo (một lưới).
- **Tránh:** chi tiết thân thể kỳ dị trong sách cũ [22]; đạp chết địch (voi chỉ **hất văng**); cảnh bà tử trận; voi cho lính thường (bài ghi rõ là truyền thuyết).

### ep06 — Vạn Xuân: đầm Dạ Trạch (`da_trach`, trận nước, có sương)
- **Chơi:** ngày 9 giây nghỉ ở đảo lau; đêm 13 giây tới gần trại lương cho cháy rồi rút. Hai trại cháy thì Dương Sàn ra. **Phải thấy:** đang ngày hay đêm, trại nào còn, đường về đảo.
- **Cảnh:** đầm lau mênh mông, nước lặng `6f8f8c`, lau `a39a4a` bông `f1e4bc`, sương thấp. Đêm: trời `101a38`, trăng, nước ánh bạc; lửa trại là nguồn sáng ấm. Đổi màu bằng ánh sáng của `land.gd`, vẫn phải thấy rõ địch.
- **Nguồn:** Toàn thư: đầm ở Chu Diên, rộng không biết bao nhiêu dặm, cây cỏ rậm rạp, **giữa có nền đất ở được**, bốn mặt bùn lầy; chỉ **thuyền độc mộc nhỏ chống sào** lướt trên cỏ nước mới vào được; ngày tắt khói lửa, đêm đem **thuyền độc mộc** đánh trại, lấy lương [22]. Đây là bài có tả cảnh chắc nhất.
- **Vật của luật:** đảo lau (30; 36) bán kính 17 m: nền đất thấp, lau cao 3–5 m thành vành, hai lán tranh, **không khói**. Trại lương (101; 27), (139; 47,5), (179; 29), vòng 11,5 m: CHUNG `tent` trên **bè hoặc cồn bùn**, bao thóc `d9b774`, cờ xanh `2d5aa0`. Cháy: khung đen, than hồng, khói; lính **nhảy xuống nước chạy**, không người cháy.
- **Địch:** quân Lương trên thuyền. Thân thuyền DÙNG `small_ship`, `big_ship/0` (kiểu Đường–Ngũ đại, sớm hơn 400 năm nên [S]); bỏ cờ vàng đỏ Nam Hán, cờ chàm trơn; lính `soldier_north/luong`. Trùm **Dương Sàn** trên `big_ship/1`: mũ chàm viền vàng, tua đỏ, giáp **hai miếng ngực–lưng** `d9a12b`, tà chàm. Sử chép ông tử trận [22]; game chỉ cho thuyền gãy, mắc lau.
- **Phe ta:** người chơi trên `dugout` với **sào**; lính khăn nâu, áo chui đầu. Triệu Quang Phục: búi tóc, khăn đỏ, giáp lá vàng, choàng đỏ.
- **Cần có:** DÙNG `mangrove/1` (rất nhiều: gộp cụm lớn), `small_ship`, `big_ship`, `egret`, `house/1`; CHUNG `tent`, `dugout`, sương; MỚI lớp đêm, lửa.
- **Tránh:** mũ vuốt rồng, Chử Đồng Tử (luật đã bỏ); súng, pháo; tường gạch; sen trang trí bốn góc như khung tranh.

### ep07 — Phùng Hưng vây Tống Bình (`mai_thuc_loan`)
- Trận là của **Phùng Hưng** (cuối thế kỷ VIII); tên tệp luật là Mai Thúc Loan nhưng trận không dựng ông.
- **Chơi:** chặn xe lương vào thành; mỗi xe chặn được, vòng vây siết lại và quan đô hộ yếu đi. **Phải thấy:** xe đang ở đâu, cổng thành, vòng vây.
- **Cảnh:** đồng cỏ xanh và gò thấp, hè, đường đất vàng dẫn tới cổng. Cỏ `8fae4e`, đường `d9b56c`, lũy `8d7b5c`, xa là sông Hồng.
- **Vật của luật:** thành 26 x 19 m, tâm (156,8; 34), cổng nam (156,8; 43,5): CHUNG `rampart` + `gate_tang`, trong có mái ngói xám; cờ chàm `3b5a8c`. Vòng vây bán kính 33 m, mỗi xe chặn thu 2,6 m, tới 20 m; năm mốc trên vòng: dựng thành **năm chốt** (rào cọc ngắn, bếp, cờ nâu), chốt nào xong thì hiện. Xe lương: CHUNG `cart`, hai bánh, bò kéo, bao thóc, hai phu đi bộ; vòng 8 m; từ (217; 113), (123; 122), (217; 78). Chặn được: phu **bỏ xe chạy**, xe đứng lại.
- **Thành:** sử: Trương Bá Nghi đắp La Thành năm 767, sau đó Triệu Xương đắp thêm [24]; khảo cổ: nhà thời Đại La là **khung gỗ cột, lợp ngói**, có gạch "Giang Tây quân" [25]. Dựng: lũy đất nện, chỉ **cổng và chân tường ốp gạch xám đỏ** `a06a4a`, lầu gỗ nâu đỏ, ngói ống **xám** `5d584e`. Không thành gạch đỏ răng cưa kiểu châu Âu như tranh 2D.
- **Địch:** `soldier_han` màu `8a5a1e` (lính Đường). Trùm **Cao Chính Bình**: quan, không giáp: phốc đầu **mềm, hai dải rủ sau gáy** (không cánh ngang), áo cổ tròn đỏ, đai, gươm thẳng; **bỏ ô rồng**. Sử: ông lo lắng, phát bệnh mà chết khi bị vây [24]. Thua: lui vào thành, cổng đóng.
- **Phe ta:** `soldier_viet`. Phùng Hưng: to lớn ("sức vật trâu, đánh hổ" [24]), búi tóc, khăn đỏ, áo nâu đỏ vạt chéo, râu, tay không hoặc côn.
- **Cần có:** DÙNG `soldier_viet`, `soldier_han`, `tree`, `hill/1`; CHUNG `rampart`, `gate_tang`, `cart`, `goods`, `flag_post`, `rock`.
- **Tránh:** chuyện gánh vải (nghi vấn, luật đã bỏ); thang vây, máy bắn đá nổ; giải thích bệnh của ông là do đầu độc. Tư trị thông giám ghi người cầm đầu là **Đỗ Anh Hàn**, không nêu Phùng Hưng [26]: đưa giáo viên xem.

### ep08 — Khúc Thừa Dụ: giữ Đại La (không có tệp luật)
- **Chơi:** giữ cột cờ trước quân cướp, ba đợt và thủ lĩnh. Không có vật luật riêng. **Phải thấy:** cột cờ còn bao nhiêu máu, ba khe rào.
- **Cảnh:** chiều muộn mùa khô trong một góc thành Đại La: sân đất nện `c19155`, cây cau, giếng, lò gốm nhỏ (bạn Mít là con thợ gốm). Hàng rào cung do địa hình sinh ra: dựng thành **lũy đất thấp + rào cọc** cho hợp "trong thành". Nền xa: `rampart` và `gate_tang` ở mép bắc, chỉ để nhìn.
- **Nguồn:** Cao Biền (sau 866) đắp La Thành: chu vi **1.982 trượng 5 thước**, cao **2 trượng 6 thước**, chân rộng **2 trượng 5 thước**, 55 lầu vọng, 6 cửa [24] (tính theo thước Đường khoảng 30 cm: cao chừng 8 m). Số "tường mặt thành cao 5 trượng 5 tấc" trong bản này vô lý, có lẽ chép nhầm. Nhà gỗ lợp ngói, đầu ngói trang trí [25].
- **Địch:** `bandit`, khăn `5a5a2a`. Trùm thủ lĩnh (hư cấu).
- **Phe ta:** `soldier_viet`. Cột cờ: vải chàm trơn. Khúc Thừa Dụ không ra trận ở 2D; nếu thêm, ông **đứng trên thềm**, khăn chàm, râu trắng, áo đỏ vạt chéo, không áo vua (chỉ xưng tiết độ sứ).
- **Cần có:** DÙNG `soldier_viet`, `tree/1`, `house/1`; CHUNG `bandit`, `palisade`, `rampart`, `gate_tang`, `flag_post`, `goods` (chum gốm), `villager`. MỚI: giếng, lò gốm (có thể bỏ). **Trận rẻ nhất sau khi có bộ chung: nên làm đầu tiên.**
- **Tránh:** thành đá, cổng ba vòm và cờ ngũ sắc trong tranh 2D; Ngọ Môn; lính Đường làm địch (bài nói là cướp).

---

## 4. Thứ tự làm đề nghị
1. Bộ chung (bảy thứ cuối phần 2), rồi **ep08**, **ep07**, **ep04**: toàn người và lũy, ít vật lạ.
2. Nước và sương: **ep06** (dùng lại gần hết bộ 938), rồi **ep03**, **ep05**.
3. **ep02** (nỏ lớn, ba vòng lũy), **ep04c** rồi **ep04b** (nước trên trận bộ).
4. Thú và truyền thuyết: **ep00**, **ep01**.

## 5. Kiểm trước khi nộp
- [ ] Không cánh chuồn, ô thêu trước ngực, đại đao cong, đuôi sam, nón chóp nhọn, chữ quốc ngữ, cờ nước nay, cờ ngũ sắc.
- [ ] Không có giấy, súng, pháo, bánh xe cao su, gạch thẻ hiện đại.
- [ ] Trùm thua thì **chạy, lui, hạ sóng**; không xác người, không máu.
- [ ] Chữ "truyền thuyết" còn ở ep01 (lũ), ep02 (nỏ thần), ep05 (voi).
- [ ] Người Chăm, người Phù Nam là **phe ta**, đẹp và đàng hoàng; cướp không giống dân tộc nào.
- [ ] Ảnh đen trắng vẫn tách được hai phe; cây, lũy không che người chơi.

## 6. Chưa biết, chưa kiểm
- Chưa tìm được hình lính Việt nào của thế kỷ I–X; lính Nam Việt, Ngô, Lương dựng theo giáp cùng thời ở Trung Quốc, chưa đọc báo cáo khai quật.
- Chưa tìm được thuyền Chăm, thuyền chiến Lương; chưa xem được phù điêu lính Chăm thế kỷ VII–X (nhiều trang dẫn lính Chăm ở **Bayon**, thế kỷ XII–XIII: không dùng làm mẫu).
- Số đo Cổ Loa lấy từ Wikipedia; chưa đọc báo cáo của Nam C. Kim, Trịnh Hoàng Hiệp.
- Mái võng nhà Đông Sơn, tấm che ngực đồng, quần buộc gối của lính Lương: hiểu biết chung, chưa dẫn được nguồn tốt.
- Nhắc giáo viên: chân dung Tô Định, Cao Chính Bình (mũ cánh, ô rồng) và tranh cảng Champa (buồm cánh dơi) sai thời; tên người cầm đầu cuộc vây Tống Bình khác nhau giữa Toàn thư và Thông giám.

## Nguồn
Các sách Hán đọc nguyên văn trên Wikisource; câu dịch là của người soạn. "(tìm kiếm)" = chỉ đọc qua tóm tắt kết quả tìm kiếm.
1. Tượng đồng Đông Sơn: khố, váy, dao găm, người cưỡi voi trên đèn Làng Vạc: https://kienthuc.net.vn/kho-tri-thuc/doi-song-nguoi-viet-co-qua-nhung-buc-tuong-hon-2000-nam-tuoi-1992845.html
2. Trống Ngọc Lũ: https://en.wikipedia.org/wiki/Ngoc_Lu_drum
3. Hậu Hán thư q.86: https://zh.wikisource.org/wiki/後漢書/卷86
4. Sử ký q.97 (Lục Giả gặp Triệu Đà) và q.113 (Nam Việt): https://zh.wikisource.org/wiki/史記/卷097 , https://zh.wikisource.org/wiki/史記/卷113
5. Tam quốc chí q.53, Tiết Tổng: https://zh.wikisource.org/wiki/三國志/卷53
6. Giáp 709 lá ở mộ vua Nam Việt (tìm kiếm; trang ghi áo giáp dài khoảng 49 cm, số đo các nơi khác nhau): https://en.wikipedia.org/wiki/Museum_of_the_Mausoleum_of_the_Nanyue_King , https://www.wikipedia.org/wiki/File:Nanyue_Armour.JPG
7. Giáp Trung Quốc qua các thời: https://en.wikipedia.org/wiki/Chinese_armour ; đao chuôi vòng, lính Hán (tìm kiếm, blog họa sĩ): https://dragonsarmory.blogspot.com/2019/02/eastern-han-late-han-infantryman.html
8. Giáp lưỡng đang, khiên cầm tay của tượng Nam triều (tìm kiếm): https://greatmingmilitary.blogspot.com/2018/06/evolution-of-shields-in-china-part-2.html
9. Nhà sàn Đông Sơn (tìm kiếm): https://baotanglichsu.vn/en/Articles/3188/16726/dong-son-culture-in-vietnam-90-years-of-discovery-and-study-part-2.html ; gỗ thuyền Đông Xá, mộng chốt (tìm kiếm): https://openresearch-repository.anu.edu.au/items/a03a6be4-e202-40da-a69b-7c37248895a3
10. Đại Việt sử ký toàn thư, Ngoại kỷ q.1: https://zh.wikisource.org/wiki/大越史記全書/外紀卷之一
11. Cổ Loa: https://en.wikipedia.org/wiki/Cổ_Loa_Citadel ; ngói, ụ canh (tìm kiếm): https://whc.unesco.org/en/tentativelists/7056/
12. Mũi tên, khuôn, lẫy nỏ (tìm kiếm): https://nhandan.vn/mui-ten-dong-co-loa-tu-huyen-thoai-den-lich-su-post504549.html , https://vnexpress.net/mui-ten-ba-canh-cua-no-than-lien-chau-2416187.html
13. `docs/research/ep03_trieuda.md`
14. Toàn thư, Ngoại kỷ q.3 ("Định chạy về Nam Hải"): https://zh.wikisource.org/wiki/大越史記全書/外紀卷之三
15. Thuyền Borobudur: https://en.wikipedia.org/wiki/Borobudur_ship ; thuyền ván buộc (tìm kiếm): https://en.wikipedia.org/wiki/Lashed-lug_boat . Thuyền khâu mây không đinh ở ven biển Lĩnh Nam còn được chép năm 1178: Lĩnh ngoại đại đáp q.6: https://zh.wikisource.org/wiki/嶺外代答/卷06
16. Lương thư q.54: https://zh.wikisource.org/wiki/梁書/卷54 ; Thái bình ngự lãm q.786: https://zh.wikisource.org/wiki/太平御覽/0786
17. Cựu Đường thư q.197: https://zh.wikisource.org/wiki/舊唐書/卷197 ; Tân Đường thư q.222 hạ: https://zh.wikisource.org/wiki/新唐書/卷222下
18. Mỹ Sơn, kalan (tìm kiếm): https://en.wikipedia.org/wiki/Art_of_Champa , https://smarthistory.org/my-son-hindu-temple-complex , https://www.vietnammonpaysnatal.fr/kalans-du-champa/
19. Nam Tề thư q.58: https://zh.wikisource.org/wiki/南齊書/卷58
20. Óc Eo: https://en.wikipedia.org/wiki/Oc_Eo ; kênh Lung Lớn (tìm kiếm): https://vanhoaoceo.angiang.gov.vn/sites/default/files/2026/07/filedinhkembaiviet/1-di-tich-khao-co-duoi-long-dat-oc-eo.pdf
21. Thái bình ngự lãm q.769, dẫn *Ngô thời ngoại quốc truyện*: https://zh.wikisource.org/wiki/太平御覽/0769
22. Toàn thư, Ngoại kỷ q.4: https://zh.wikisource.org/wiki/大越史記全書/外紀卷之四
23. Tam quốc chí q.61, Lục Dận: https://zh.wikisource.org/wiki/三國志/卷61
24. Toàn thư, Ngoại kỷ q.5: https://zh.wikisource.org/wiki/大越史記全書/外紀卷之五
25. Kiến trúc thời Đại La (tìm kiếm): https://vjol.info.vn/khxhvn/article/view/108658 , https://special.nhandan.vn/ditich18hoangdieu/index.html
26. Tư trị thông giám q.233: https://zh.wikisource.org/wiki/資治通鑑/卷233
