# Cần giáo viên duyệt

Các dòng chữ người chơi nhìn thấy, do AI soạn nháp, thêm sau bản `34b674e` (đến ngày 2026-12-25). Tất cả đều **chưa được giáo viên duyệt**. Tổng: 220 dòng.

Cách ghi: đánh dấu ngay sau câu nếu cần sửa. Nhãn là một trong: sử thật, truyền thuyết/còn tranh cãi, hư cấu, hoặc luật chơi (không phải sử).

Không nằm trong bảng này: chữ của các trò bài chòi, cờ gánh, truyện tranh, ghép ba, nhập vai, nối từ (đang được làm riêng).

## Tranh minh họa sai thời đại (soát ngày 2026-12-26)

Đã xem 193 tranh vẽ chi tiết ở cỡ thu nhỏ. Chưa có giáo viên xem lại.

Đã sửa:

- `s3_stakes` (Bạch Đằng 938): mũ cối, quân phục xanh và quân hàm hiện đại, thay bằng nón lá và áo nâu.
- ep05 trang 1 (Đông Ngô, thế kỷ 3): tranh có cờ Pháp và lính châu Âu, thay bằng tranh quan cai trị `ep04_haibatrung_b1`.
- ep08 trang 8 (Nam Hán, năm 930): tranh có lính Pháp, thay bằng tranh đạo thủy quân `ep04_haibatrung_b7`.
- ep08 trang 6: bỏ ống nhòm.
- ep12 trang 1 và ep03 trang 4, 6: bỏ bản đồ hình nước Việt Nam ngày nay (sai lãnh thổ thời đó).
- ep15 trang 2: đèn dầu có bóng thủy tinh, thay bằng đèn dầu lửa trần.

Nhờ giáo viên xem:

- Bổ tử (ô thêu vuông trước ngực) và mũ cánh chuồn trên áo quan ở ep03, ep04, ep05, ep08: kiểu của đời sau.
- `ep06_lynamde_b10` (cờ đỏ sao vàng): không còn dùng cho bài Vạn Xuân; nay dùng ở bài 1945 và trang quốc kỳ 1976. Người trong tranh mặc đồ nông dân cũ: có hợp năm 1945 và 1976 không?
- `ep01_hongbang_b8`: ngôi đền đá trên đồi, không giống đền Hùng.
- Gốm hoa lam và nhà mái ngói đỏ xuất hiện trong tranh các thời rất sớm.

## Tranh ghép từ tranh có sẵn (2026-12-26)

57 tranh `assets/art/sc*.webp` thay hình phẳng tạm ở 25 bài (thêm một tranh cho bài Vạn Xuân). `tools/compose_art.py` cắt ghép từ chính các tranh của game; tàu, cầu, xe, tháp Chăm, nhà máy vẽ bằng mã. Tranh là minh họa, không phải tư liệu. Tất cả **chưa có giáo viên duyệt**.

| Tranh | Thời | Cần kiểm tra |
|---|---|---|
| `sc00_forest` | Tiền sử | Rừng, sông, núi, không có người |
| `sc00_drum` | Đông Sơn | Trống đồng bên suối; hoa văn vẽ giản lược |
| `sc04b_towers` | Champa | Tháp Chăm vẽ mới, dáng chung (thân vuông, cửa giả, ba tầng mái), không phải một tháp có thật; thuyền buồm là bóng đen thuyền mành kiểu Á Đông |
| `sc04b_harbour` | Champa | Như trên; tháp đặt cạnh bến là dàn dựng |
| `sc04c_delta` | Phù Nam | Nhà sàn, ruộng lúa, thuyền buồm: kiểu dân gian đời sau, nón lá có hợp thế kỷ I–VII không |
| `sc04c_stilts` | Phù Nam | Nhà tranh trong sương |
| `sc06_banner` | Vạn Xuân (544) | Tranh cũ có cờ đỏ sao vàng, nay ngôi sao đã được tô kín thành cờ đỏ trơn; áo cài khuy của người trong tranh là kiểu đời sau |
| `sc10_dai_la` | 930–931 | Thành Đại La, gạch đỏ, cờ xanh là cờ tưởng tượng |
| `sc10_dusk` | 931 | Thành lúc hoàng hôn, lồng đèn |
| `sc16_thang_long` | 1258–1285 | Thành bên sông; tranh gốc vẽ cho bài 1077 |
| `sc16_river` | 1285 | Thuyền nhẹ và thuyền lớn trên sông; tranh gốc vẽ cho bài 981 |
| `sc17_stakes` | 1288 | Bãi cọc lúc nước cạn, thuyền xa |
| `sc17_trap` | 1288 | Quân mai phục trong lau sậy; tranh gốc vẽ cho bài 981 |
| `sc17b_stone` | 1397–1407 | Thành đá có một cửa vòm; cửa nam Tây Đô thật có ba cửa vòm; lầu trên cổng là tưởng tượng |
| `sc17b_dusk` | 1407 | Như trên, trời đỏ |
| `sc18_mountains` | Lam Sơn, Tây Sơn, Cần Vương, Yên Thế, Yên Bái, biên giới | Núi trong mây, không có người |
| `sc18_pass` | Chi Lăng 1427 | Mai phục ở đèo; tranh gốc vẽ cho bài 981, giáp phục quân Minh chưa đúng riêng |
| `sc19_capital` | Đông Kinh thế kỷ 15 | Cổng thành, chợ, thuyền; tranh gốc vẽ cho bài 1010 |
| `sc19_steles` | Hồng Đức | Bia trên lưng rùa, giấy bút; cảnh bên sông là dàn dựng (bia thật ở Văn Miếu) |
| `sc19b_rampart` | Lũy Thầy, thập niên 1630 | Lũy đất và hàng rào tre bên sông; quân phục chung chung |
| `sc19b_port` | Phố Hiến, Hội An | Phố cảng; nhà vòm cuốn có hợp thế kỷ 17 không |
| `sc19c_settlers` | Thế kỷ 17–18 | Gia đình đi thuyền vào Nam; mái ngói đỏ bên bờ |
| `sc20_marsh` | 1785 | Thuyền trong lau sậy; quân phục chung chung |
| `sc20_night` | 1785 | Thuyền nhỏ và đuốc ban đêm |
| `sc21_march` | 1789 | Hành quân, đồn gỗ trên đồi; tranh gốc vẽ cho bài 968 |
| `sc21_fire` | 1789 | Đồn cháy ban đêm; giáp phục quân Thanh chưa đúng riêng |
| `sc21b_capital` | Phú Xuân – Huế | Thành gạch bên sông; tháp nhiều tầng là tưởng tượng |
| `sc21b_lotus` | Huế; lễ thoái vị 1945 | Cổng thành và hồ sen; không phải hình đúng của Ngọ Môn |
| `sc22_warships` | Đà Nẵng 1858 | Tàu chiến buồm và hơi nước vẽ mới, bóng đen ở chân trời, không treo cờ |
| `sc22_ship` | 1847–1862 | Như trên, vẽ gần |
| `sc23_steamer` | Sài Gòn 5/6/1911 | Tàu hơi nước vẽ mới, dáng chung, không phải bản vẽ đúng của Amiral Latouche-Tréville; bờ sông có núi là dàn dựng |
| `sc23_lamp` | Đầu thế kỷ 20 | Đèn dầu, sách trên bàn (ẩn dụ lớp học đêm) |
| `sc23a_hills` | Yên Thế | Đồi rừng và nhà tranh |
| `sc23b_factory` | Vinh – Bến Thủy 1930 | Nhà máy gạch, ống khói vẽ mới, dáng chung |
| `sc23b_fire` | Nghệ Tĩnh 1930 | Đống lửa bên sông (ẩn dụ của màn chơi) |
| `sc24_hanoi` | Hà Nội 1945 | Cầu sắt nhiều nhịp kiểu cầu Long Biên, vẽ giản lược |
| `sc24b_bridge` | Hà Nội 1946; 1972 | Cầu như trên, trời đỏ |
| `sc24b_mountains` | Việt Bắc | Núi rừng trong sương, nhà tranh |
| `sc25_porters` | Điện Biên Phủ 1954 | Dân công đẩy xe đạp thồ, vẽ mới; cách chất hàng và cây nối tay lái có đúng không |
| `sc25_valley` | Lòng chảo Điện Biên | Cánh đồng giữa núi; cây chuối, nhà tranh là dàn dựng |
| `sc25b_river` | Bến Hải; sông Gianh | Dòng sông yên tĩnh, không có người |
| `sc25b_trucks` | Trường Sơn | Xe tải phủ bạt ngụy trang, vẽ mới, dáng chung |
| `sc26_train` | 1975–1976 | Tàu hơi nước qua cầu, vẽ mới; ẩn dụ nối lại đường |
| `sc26b_fields` | 1976–1989 | Nhà ngói và ruộng lúa |
| `sc26b_sea` | Cuối thập niên 1970 | Một thuyền nhỏ trên biển, không vẽ người; có phù hợp, tôn trọng không |
| `sc27_port` | Khoảng 1989 | Tàu hàng và cần cẩu vẽ mới; lúa ở tiền cảnh |
| `sc27_delta` | Đồng bằng, mùa gặt | Thuyền buồm và nhà sàn |
| `sc04b_tower` | Champa | Cận cảnh của sc04b_towers, cùng câu hỏi |
| `sc04c_port` | Phù Nam | Cận cảnh của sc04c_delta, cùng câu hỏi |
| `sc17_ships` | 1288 | Thuyền địch và bãi cọc lúc hoàng hôn; cọc nhô khỏi mặt nước là vẽ cho dễ hiểu |
| `sc17b_gate` | 1397–1407 | Cận cảnh cổng thành đá, cùng câu hỏi với sc17b_stone |
| `sc19_scroll` | Lam Sơn, Hồng Đức | Giấy, bút, mực; trên giấy vẽ núi, không có chữ |
| `sc20_far` | 1785 | Cận cảnh của sc20_night |
| `sc21b_river` | Phú Xuân – Huế | Cận cảnh của sc21b_capital, cùng câu hỏi |
| `sc23_ship` | 1911 | Cận cảnh của sc23_steamer, cùng câu hỏi |
| `sc24_flag` | 1945; 1976 | Quốc kỳ cắt từ ep06_lynamde_b10; hình ngôi sao có đúng mẫu từng thời không (mẫu 1945 và mẫu 1955 khác nhau đôi chút) |
| `sc27_ship` | Khoảng 1989 | Cận cảnh của sc27_port |

Dùng lại tranh cũ cho bài khác, nhờ xem có hợp không: `ep01_hongbang_b7` (khai quật, bài tiền sử); `ep13_lehoan981_b10` (bãi cọc ngày nay, bài 1288); ông Sử và các bạn nhỏ `ep01_hongbang_b2`, `ep03_trieuda_b7`, `ep04_haibatrung_b2`.

## Đã sửa trong đợt soát này

- ep17, câu nhắc trận 938: bỏ ý "Ô Mã Nhi dẫn thuyền vào" (năm 1288 hạm đội Nguyên đang rút ra).
- ep17, câu dẫn Toàn thư lúc triều lên: tiếng Anh sửa "at high tide" thành "as the tide rose" cho khớp tiếng Việt và nguyên văn (乘潮漲時).
- Biểu ngữ 938: ghi "chết trong trận Bạch Đằng (938)", vì hai bộ sử chép cách chết khác nhau.
- Thẻ Kiều Công Tiễn: thêm Toàn thư và Tư trị thông giám vào mục nguồn.
- Sự kiện hộ tống: bỏ chữ "xe" (sự kiện có thể hiện ở bài thời Đông Sơn).
- ep17, câu `boss` cũ "dẫn thuyền vào cửa sông": sửa thành hạm đội đang rút theo sông Bạch Đằng.
- Sự kiện hộ tống trên bộ: vẽ hai người gánh lương thay cho xe có bánh.
- Tiếng Anh "rallies his men" sửa thành "calls for more men" cho khớp "gọi quân tiếp ứng".
- Câu đố trận 938 (bd938), mục "Còn tranh luận": bãi cọc Cao Quỳ sửa cho khớp thẻ sử `c938_archaeology` (nhiều chuyên gia nghiêng về 1288).

## Câu hỏi còn mở (chưa sửa)

1. ep11, lời kết cũ: "Lưu Hoằng Tháo tử trận". Có cần nói Toàn thư ghi bị bắt rồi bị giết?
2. Lời thoại trong trận (`barks`) không có nhãn hư cấu riêng trên màn hình. Câu gắn với người thật (Ngô Quyền) có cần ghi chú không?
3. Biểu ngữ sau trận tướng lớn (ví dụ "Toa Đô bị giết (1285)") hiện sau một trận đánh do game dựng: học sinh có hiểu nhầm chính mình là cách ông ta chết không?

Đã đối chiếu trực tiếp bản chữ Hán [Đại Việt sử ký toàn thư, Bản kỷ q.5](https://zh.wikisource.org/wiki/大越史記全書/本紀卷之五) ngày 2026-12-25: cọc phủ cỏ, khiêu chiến lúc triều lên rồi giả thua, bắt Ô Mã Nhi (1288), chém Toa Đô ở Tây Kết (1285). Phần 938 dựa theo `docs/research/ep11-bachdang-938.md`. Các số phận còn lại đối chiếu với thẻ sử trong game, chưa đọc lại nguyên bản.

## A. Thẻ sử (file `src/data/episodes/<bài>.json`)

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| ep11_bachdang938: codex[2].body (c938_kieu_cong_tien) | Kiều Công Tiễn giết Dương Đình Nghệ năm 937 để cướp quyền, rồi cầu cứu Nam Hán khi Ngô Quyền kéo quân ra. Toàn thư và Tư trị thông giám đều chép Ngô Quyền đã giết Kiều Công Tiễn trước khi hạm đội Nam Hán kéo vào sông. | Kieu Cong Tien killed Duong Dinh Nghe in 937 to seize power, then asked Southern Han for help when Ngo Quyen marched against him. The Toan thu and the Chinese chronicle Zizhi Tongjian both record that Ngo Quyen had killed him before the Southern Han fleet sailed into the river. | Sử thật | Đối chiếu Toàn thư (Ngoại kỷ q.5) và Tư trị thông giám q.281: Công Tiễn bị giết trước khi hạm đội đến |
| ep11_bachdang938: codex[9].body (c938_hoang_thao) | Lưu Hoằng Tháo là con vua Nam Hán, chỉ huy hạm đội sang đánh. Ông chết trong trận Bạch Đằng. Sách chép khác nhau: Toàn thư ghi ông bị bắt rồi bị giết, còn Tư trị thông giám chỉ ghi ông chết. | Liu Hongcao was a son of the Southern Han king and commanded the invasion fleet. He died at the Battle of Bach Dang. Sources differ: the Toan thu says he was captured and then killed, while the Zizhi Tongjian only records that he died. | Sử thật | Hai cách chép về cái chết của Hoằng Tháo (bị bắt rồi giết / chỉ ghi chết) |
| ep11_bachdang938: codex[9].vocab[1] (c938_hoang_thao) | bắt giữ | to capture | Sử thật | Từ vựng đúng nghĩa |
| ep11_bachdang938: codex[13].body (c938_archaeology) | Các bãi cọc đã khai quật ở Yên Giang, Vạn Muối, Má Ngựa chủ yếu thuộc trận Bạch Đằng năm 1288 thời Trần. Bãi cọc của năm 938 chưa được xác nhận chắc chắn. Bãi cọc Cao Quỳ (Hải Phòng) từng được hỏi có liên quan năm 938 không, nhưng nhiều chuyên gia nghiêng về trận 1288; vấn đề còn tranh luận. | The stake fields excavated at Yen Giang, Van Muoi and Ma Ngua mostly date from the 1288 Battle of Bach Dang under the Tran dynasty. Stakes from 938 have not been firmly confirmed. People have asked whether the Cao Quy stake field (Hai Phong) belongs to 938, but many experts lean towards the 1288 battle; this is still debated. | Truyền thuyết/còn tranh cãi | Niên đại bãi cọc Cao Quỳ còn tranh luận; câu chữ có cân bằng không |

## B. Lời thoại trong trận (`barks`)

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| ep11_bachdang938: barks.boss3[0].text | Hắn sắp đuối rồi! Né cho khéo, thấy hắn hở là đánh! | He is tiring! Dodge with care and strike when he leaves an opening! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep11_bachdang938: barks.snag[0].text | Thuyền hắn mắc cọc rồi! Đánh ngay, nhớ đứng vào khoảng trống của vòng tên! | His ship is caught on the stakes! Strike now, and stand in the gap of the arrow ring! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep16_diephong_mongnguyen: barks.boss3[0].text | Sắp thắng rồi! Né vùng đỏ, chờ tướng địch hết đà rồi cùng đánh! | Almost there! Dodge the red areas, then strike together when the commander runs out of breath! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.boss[0].text | Ô Mã Nhi, chỉ huy thủy quân Nguyên, đang đưa hạm đội rút theo sông Bạch Đằng. | Omar, commander of the Yuan fleet, is retreating with his ships down the Bach Dang River. | Người kể hư cấu, dẫn sử thật | Khớp thẻ sử của bài: hạm đội Nguyên rút xuống sông Bạch Đằng (1288) |
| ep17_bachdang1288: barks.boss[1].text | Thuyền Ô Mã Nhi tới rồi! Em nhớ trận 938 mình đã đánh chứ? Cũng sông này, cũng kế triều và cọc. | Omar's ships are here! Remember your battle of 938? The same river, the same trick of tide and stakes. | Lời thoại hư cấu, nhắc sự kiện thật | Cùng sông Bạch Đằng, cùng kế triều và cọc; hạm đội Nguyên năm 1288 đang rút ra biển |
| ep17_bachdang1288: barks.boss2[0].text | Thuyền chỉ huy đánh gắt hơn rồi. Đứng sau cọc, chờ nó lao tới! | The flagship is fighting harder now. Stand behind a stake and wait for its charge! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.boss3[0].text | Coi chừng, nó lao hai lần liền đấy! Né lượt đầu xong chớ đứng yên! | Watch out, it can charge twice in a row! Do not stand still after the first one! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.prep[0].text | Nước đang kiệt. Cắm cọc nhanh lên, chỗ thuyền lớn sẽ đi qua! | The water is low. Plant the stakes quickly, where the big ships will pass! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.prep[1].text | Toàn thư chép quân ta đóng cọc dưới sông rồi phủ cỏ che đi. | The Toan thu records that our forces drove stakes into the river and covered them with grass. | Người kể hư cấu, dẫn sử thật | Đã đối chiếu bản chữ Hán Toàn thư (Bản kỷ q.5); xem câu dịch có sát không |
| ep17_bachdang1288: barks.high[0].text | Nước lên cao rồi. Cứ nhử thuyền lớn đi qua bãi cọc! | The water is high. Keep luring the big ships over the stakes! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.high[1].text | Toàn thư chép: lúc triều lên, quân ta ra khiêu chiến rồi giả thua, giặc đuổi theo. | The Toan thu records that as the tide rose our forces offered battle, feigned defeat, and the enemy gave chase. | Người kể hư cấu, dẫn sử thật | Đã đối chiếu bản chữ Hán Toàn thư (Bản kỷ q.5); xem câu dịch có sát không |
| ep17_bachdang1288: barks.ebb[0].text | Nước rút rồi! Thuyền nào mắc cọc thì đánh ngay! | The tide is falling! Strike any ship that snags on a stake! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.ebb[1].text | Triều xuống là lúc phản công. Giữ vững đội hình! | The ebb is the time to strike back. Hold your formation! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep18_lamson1418: barks.boss3[0].text | Coi chừng, tướng địch có thể lao hai lần liền! Né xong hãy đánh! | Watch out, the enemy commander can charge twice in a row! Dodge first, then strike! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep21_quangtrung1789: barks.boss3[0].text | Cố lên, sắp được rồi! Né vùng đỏ, thấy hở là đánh! | Keep going, nearly there! Dodge the red areas and strike at any opening! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |

## C. Lời tạm biệt cuối bài (`outro`)

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| ep04_haibatrung: outro[4].text | Trận này xong rồi, mình tạm biệt bạn nhé! Mình sẽ nhớ chuyện hai chị em mà ông Sử đã kể. | This battle is over, so goodbye for now! I will remember the story Ong Su told us about the two sisters. | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep11_bachdang938: outro[4].text | Lúc đánh trận, con chỉ kịp nghe ta gọi thôi. Ta là ông thầy xem nước trong câu chuyện này. Tạm biệt con! | In the battle you only had time to hear me call out. I am the tide reader in this story. Goodbye, child! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep11_bachdang938: outro[5].text | Còn cháu là cậu bé giữ đò, người hô lên khi nước ngập hết cọc đấy. Tạm biệt bạn nhé! | And I am the ferry boy, the one who shouted when the water covered the stakes. Goodbye, friend! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep15_lythuongkiet1077: outro[4].text | Cháu lại phải chạy đi đưa tin rồi. Tạm biệt bạn nhé, Mơ sẽ nhớ trận này bên sông! | I have to run off with messages again. Goodbye, friend, Mo will remember this day by the river! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep16_diephong_mongnguyen: outro[4].text | Lúa phải về làng đây. Cảm ơn bạn đã sát cánh cùng cháu, hẹn gặp lại! | Lua has to go back to the village now. Thank you for standing with me, see you again! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep17_bachdang1288: outro[4].text | Sậy phải đưa thuyền nhỏ về bến đây. Tạm biệt bạn, cảm ơn bạn đã cùng cháu trông con nước! | Say has to row the little boat back now. Goodbye, and thank you for watching the tide with me! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep18_lamson1418: outro[4].text | Trong trận, bạn mới chỉ nghe tiếng mình gọi. Mình là cậu bé trinh sát trong câu chuyện này. Tạm biệt bạn nhé! | In the battle you only heard me calling. I am the young scout in this story. Goodbye, friend! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep19_lethanhtong: outro[4].text | Chào bạn, mình là cậu học trò đã gọi to lúc nãy đây. Cảm ơn bạn, giờ mình đi ôn bài nhé! | Hello, I am the young student who called out earlier. Thank you, and now I am off to study! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep19b_trinhnguyen: outro[4].text | Em là cô bé trong làng, người vừa gọi bạn giúp giữ thóc đấy. Cảm ơn bạn, tạm biệt nhé! | I am the village girl who asked you to help save our rice. Thank you, and goodbye! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep20_taysonraygam: outro[4].text | Lúc nãy đánh gấp quá, em chưa kịp chào. Em là cô bé chèo đò trong câu chuyện này. Tạm biệt bạn nhé! | The battle was so hurried that I never said hello. I am the young boat girl in this story. Goodbye, friend! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep21_quangtrung1789: outro[4].text | Mình là cậu bé dắt voi, người cứ giục bạn nhanh lên đấy. Giờ mình đưa voi đi nghỉ đây. Tạm biệt bạn! | I am the young elephant keeper, the one who kept telling you to hurry. Now I am taking the elephants to rest. Goodbye! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |

## D. Chữ giao diện, biểu ngữ và luật chơi

### `src/data/ui/boss_moves.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `bm_opening` | Sơ hở! | Opening! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_skip` | Chạm hoặc bấm phím để tiếp tục | Tap or press a key to continue | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_slain_sub` | Lưu Hoằng Tháo chết trong trận Bạch Đằng (938) | Liu Hongcao died at the Battle of Bach Dang (938) | Sử thật | Lưu Hoằng Tháo chết trong trận năm 938 (Toàn thư; Tư trị thông giám q.281) |
| `bm_fled` | Chủ tướng bỏ chạy | The commander flees | Tiêu đề kết quả | Chỉ dùng cho Tôn Sĩ Nghị |
| `bm_toado_sub` | Toa Đô bị giết (1285) | Sogetu was killed (1285) | Sử thật | Toa Đô bị chém năm 1285 (Toàn thư: ở Tây Kết; có sách ghi Chương Dương) |
| `bm_lieuthang_sub` | Liễu Thăng tử trận (1427) | Liu Sheng was killed (1427) | Sử thật | Liễu Thăng tử trận ở Chi Lăng năm 1427 |
| `bm_tonsinghi_sub` | Tôn Sĩ Nghị bỏ chạy (1789) | Sun Shiyi fled (1789) | Sử thật | Tôn Sĩ Nghị bỏ chạy đầu năm Kỷ Dậu (1789) |
| `bm_land_tip` | Né khỏi vùng đỏ, rồi đánh khi tướng địch đang thở dốc! | Step out of the red area, then strike while the commander is winded! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase2` | Chủ tướng gọi quân tiếp ứng! | The commander calls for more men! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase2_sub` | Coi chừng trống thúc | Watch for the war drum | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase3_sub` | Tìm khe hở trong vòng tên | Find the gap in the ring of arrows | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_bark` | Đừng vội. Thấy vùng đỏ thì né, chờ tướng địch hết đà rồi hãy đánh! | No hurry. Dodge the red areas, and strike when the commander runs out of breath! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_defeated` | Đã đánh bại đối thủ | Opponent defeated | Kết quả trong game | Không khẳng định số phận lịch sử |
| `bm_defeated_sub` | Kết quả trong trò chơi, không phải lịch sử | A game result, not history | Kết quả trong game | Ghi rõ không phải lịch sử |
| `bm_general_phase2` | Chủ tướng gọi quân tiếp ứng! | The commander calls for more men! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_general_phase2_sub` | Coi chừng trống thúc | Watch for the war drum | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_general_phase3_sub` | Né làn tên, đánh mạnh để ngắt trống | Dodge the arrow lanes, hit hard to stop the drum | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_general_bark` | Đừng vội. Né làn tên màu đỏ, rồi áp sát mà đánh! | No hurry. Dodge the red arrow lanes, then close in and strike! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_tip` | Né khỏi vùng đỏ, rồi đánh khi con hổ đang thở dốc! | Step out of the red area, then strike while the tiger is winded! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase2` | Con hổ gầm lên! | The tiger roars! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase2_sub` | Coi chừng cú vồ | Watch for the pounce | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase3` | Con hổ càng hung dữ! | The tiger turns wilder! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase3_sub` | Né trước, đánh sau | Dodge first, strike after | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_bark` | Đừng vội. Thấy vùng đỏ thì né, chờ con hổ thở dốc rồi hãy đánh! | No hurry. Dodge the red areas, and strike when the tiger is out of breath! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase3` | Trận chiến quyết liệt! | The fight turns fierce! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `bm_general_phase3` | Trận chiến quyết liệt! | The fight turns fierce! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/combat.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `cmb_tip_special` | Tuyệt kỹ đã đầy (cách chơi trong game): bấm phím Tuyệt kỹ (mặc định Q, đổi được trong Điều khiển), cò phải tay cầm, hoặc chuột phải khi không cắm cọc. | Special is full (game mechanic): press the Special key (Q by default, see Controls), the right trigger, or right mouse where there are no stakes. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cmb_hud_ready` | Tuyệt kỹ sẵn sàng | Special ready | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `hint_waves_k` | Chuột đánh · Space lướt · {key} tuyệt kỹ · 1 2 3 ra lệnh | Mouse attack · Space dash · {key} special · 1 2 3 orders | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/coop.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `cp_set_desc` | Người thứ hai điều khiển một anh hùng nữa bằng mũi tên + Enter (đánh) + Shift phải (lướt), hoặc tay cầm thứ hai. Tuyệt kỹ: phím / hoặc cò phải tay cầm 2, dùng chung thanh tuyệt kỹ. Địch đông và khỏe hơn 1,4 lần. Ngã xuống thì người kia đứng cạnh 2 giây để cứu; cả hai ngã là thua. | A second person plays another hero with the arrow keys + Enter (attack) + right Shift (dash), or a second gamepad. Special: the / key or gamepad 2 right trigger, using the shared special meter. Enemies are 1.4 times as many and as tough. A fallen hero is revived when the other stands close for 2 seconds; if both fall, the battle is lost. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cp_briefing_note` | Hai người: người thứ hai dùng mũi tên, Enter đánh, Shift phải lướt, / tuyệt kỹ. | Two players: player 2 uses the arrows, Enter to attack, right Shift to dash, / for the special. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cp_keys_note` | Chỉ có phím bàn phím. Shift / Ctrl ở đây là phím BÊN PHẢI; người chơi 1 giữ phím bên trái. Tay cầm thứ hai cố định: cần trái = đi, X = đánh, A = lướt, cò phải = tuyệt kỹ. | Keyboard keys only. Shift / Ctrl here mean the RIGHT key; player 1 keeps the left one. The second gamepad is fixed: left stick = move, X = attack, A = dash, right trigger = special. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cp_act_p2_special` | P2 tuyệt kỹ | P2 special | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/elites.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `el_drummer` | Tinh binh: Đánh trống | Champion: Drummer | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_guarded` | Tinh binh: Giáp dày | Champion: Guarded | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_firebrand` | Tinh binh: Ném lửa | Champion: Firebrand | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_swift` | Tinh binh: Nhanh nhẹn | Champion: Swift | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_heal` | +%d máu | +%d health | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_reroll` | +1 lượt đổi thẻ | +1 card reroll | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/events.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `gev_tag` | Sự kiện trong game | Game event | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart` | Hộ tống lương thực | Escort the food supplies | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart_water` | Hộ tống bè lương | Escort the supply raft | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart_how` | Đi sát bên để đoàn lương tiến tới cờ | Stay close so the supplies move to the flag | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart_water_how` | Đi sát bên để bè tiến tới cờ | Stay close so it moves to the flag | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_free` | Giải vây cho đồng đội | Free a surrounded ally | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_free_how` | Đứng cạnh đồng đội một lúc | Stand beside your ally for a moment | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_flank` | Cẩn thận: toán địch đánh vòng! | Watch out: a flanking party! | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_flank_how` | Đánh tan toán này để được thưởng | Defeat this party for a reward | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_done` | Hoàn thành sự kiện! | Event complete! | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_missed` | Sự kiện đã qua. Trận đánh vẫn tiếp tục. | The event has passed. The battle goes on. | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_heal` | +%d máu | +%d health | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_ally` | Đồng đội nhập đội! | An ally joins you! | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_merit` | +%d công trạng | +%d merit | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |

### `src/data/ui/first_run.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `fr_q_lang` | 1. Ngôn ngữ: một thứ tiếng hay cả hai? | 1. Language: one or both? | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `fr_lang_one` | Một thứ tiếng | One language | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `fr_lang_two` | Cả hai thứ tiếng | Both languages | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/goals.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `goal_easy` | Nếu muốn, hãy thử riêng trận này ở mức Dễ. Cài đặt của bạn vẫn giữ nguyên. | If you like, try just this battle on Easy. Your setting stays as it is. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `goal_btn_easy` | Chơi trận này mức Dễ | Play this one on Easy | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `goal_next_hard` | Thử mức Khó (thưởng thêm 10% công trạng). | Try Hard (10% more merit). | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `goal_next_hero` | Thử mức Anh hùng (thưởng thêm 25% công trạng). | Try Hero (25% more merit). | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/keymap.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `km_act_special` | Tuyệt kỹ | Special | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `km_special_note` | Tuyệt kỹ: chuột phải (khi không cắm cọc) và cò phải tay cầm luôn dùng được, không cần gán. | Special: right mouse (where there are no stakes) and the gamepad right trigger always work, no binding needed. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/learning.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `lm_records` | Thẻ sử bạn vừa nhặt được | History cards you picked up | Giao diện | Đứng trên cả thẻ truyền thuyết/hư cấu (mỗi thẻ có nhãn riêng) |
| `lm_look_again` | Xem lại câu chưa đúng | Look again at what you missed | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/loss_voices.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `lv_fate` | Chuyện về sau | What happened | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_game_line` | Lời thoại trong trò chơi | A line made for this game | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_hero_1` | Ngã thì đứng dậy thôi. Lần tới thử lướt né sớm hơn một chút nhé. | Down, then up again. Next time, try dashing away a little sooner. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_hero_2` | Không sao cả. Nghỉ một nhịp rồi mình thử lại. | That is all right. Take a breath, then we try again. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_hero_3` | Bạn đã cố gắng nhiều. Lần sau cứ giữ khoảng cách rồi hãy đánh. | You tried hard. Next time, keep some distance before you strike. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_target_1` | Vừa đánh vừa giữ nơi này không dễ đâu. Lần tới mình đứng gần nó hơn nhé. | Fighting while guarding is not easy. Next time, let's stay closer to it. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_target_2` | Mình đã biết địch nhắm vào đâu rồi. Thử lại là sẽ giữ tốt hơn. | Now we know where they aim. Another try and we can guard it better. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_target_3` | Đừng buồn. Để mắt tới nơi cần giữ, mình làm lại nhé. | Don't be sad. Keep an eye on what we guard, and let's go again. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_line_1` | Phòng tuyến vỡ thì mình dựng lại. Lần tới chặn kẻ áp sát trước nhé. | The line broke, so we set it up again. Next time, stop the closest ones first. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_line_2` | Giữ cả một tuyến là việc khó. Thử đứng ở chỗ đông địch nhất xem. | Holding a whole line is hard. Try standing where the most foes come. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_line_3` | Không sao đâu. Mình đã quen đường địch tới, làm lại nào. | No worries. We know their paths now, so let's go again. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_rule_1` | Trận này có luật riêng, thử thêm lần nữa là quen. Xem lại mục tiêu rồi đi tiếp nhé. | This battle has its own rule, and one more try helps. Check the goal, then carry on. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_rule_2` | Gần hiểu được cách chơi rồi đấy. Mình thử cách khác xem. | You are getting the hang of it. Let's try another way. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_rule_3` | Cứ từ từ. Đọc dòng nhiệm vụ trên màn hình rồi làm từng bước. | No rush. Read the task on screen and take it step by step. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_other_1` | Tạm dừng cũng được. Khi nào sẵn sàng, mình chơi tiếp. | Stopping is fine. We can play on whenever you are ready. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_other_2` | Lúc nào muốn thử lại, mình vẫn ở đây. | Whenever you want to try again, I am here. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_other_3` | Mỗi lần thử là thêm một chút quen tay. Hẹn lần sau nhé. | Each try adds a little practice. See you next time. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |

### `src/data/ui/mastery.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `mst_btn` | Thành tích & Tướng địch | Mastery & Commanders | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_title` | Thành tích & Tướng địch | Mastery & Commanders | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_tab_cmd` | Tướng địch %d/%d | Commanders %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_tab_wpn` | Vũ khí | Weapons | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_note` | Thắng trong game không phải là lịch sử. Số phận dưới đây là điều sách sử hoặc truyền thuyết kể. | Winning in the game is not history. The fate below is what history books or legends say. | Ghi chú | Nói rõ thắng trong game không phải lịch sử |
| `mst_empty` | Chưa có tướng nào. Thắng một trận trong dòng thời gian để thêm vào đây. | No commanders yet. Win a battle on the timeline to add one here. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_codex` | Xem sổ sử | Open codex | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_wins` | Trận thắng: %d | Battles won: %d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_combo` | Chuỗi đòn cao nhất: %d | Best combo: %d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_dodges` | Né hoàn hảo: %d | Perfect dodges: %d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_new` | Dấu thành thạo mới: %s - %s | New mastery mark: %s - %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_first_win` | Thắng trận đầu | First victory | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_win5` | Thắng 5 trận | Five victories | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_combo20` | Chuỗi 20 đòn | 20-hit combo | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_dodge10` | 10 lần né hoàn hảo | 10 perfect dodges | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/secrets.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `sec_hint` | Có gì lấp lánh! Lướt qua để mở. | Something glints! Dash through to open. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_title` | Hòm chứng cứ | Evidence cache | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_merit` | +%d công trạng | +%d merit | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_ask` | Thẻ sử này đáng tin đến đâu? | How far can this history card be trusted? | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_right` | Đúng rồi: %s | Right: %s | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_wrong` | Chưa đúng. Đáp án: %s | Not quite. The answer is: %s | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_why_true` | Thẻ này được xếp là sử thật: có sử sách hoặc tư liệu ghi lại, ghi ở mục nguồn. | This card is labelled historical: written history or evidence records it, as its source line says. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_why_legend` | Đây là truyền thuyết hoặc điều còn tranh cãi: đáng biết, nhưng chưa thể coi là chắc chắn. | This is legend or still disputed: worth knowing, but it cannot be taken as certain. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_why_fiction` | Phần này do trò chơi nghĩ ra để kể chuyện, không có trong sử sách. | The game made this up to tell its story. It is not in the history books. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_source` | Nguồn: %s | Source: %s | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_close` | Tiếp tục | Continue | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |

### `src/data/ui/story.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `story_previously` | Chuyện trước | Previously | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `story_card_badge` | Thẻ sử | History card | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `story_skip_note` | Đọc lại truyện lúc nào cũng được: Khám phá > Nghe kể chuyện | Read the story any time: Explore > Story Time | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/vo_duong.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `vd_btn` | Võ đường: cách đánh | Training hall: how to fight | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_title` | Võ đường | How to fight | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_note` | Luật chiến đấu dưới đây là thiết kế trò chơi, không phải sử liệu. | The combat rules below are game design, not history. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_attack` | Đòn thường | Basic attack | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_finisher` | Đòn kết liễu | Finisher | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_strike` | Lướt đánh | Dash strike | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_dodge` | Né chuẩn, phản đòn | Perfect dodge, counter | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_special` | Tuyệt kỹ | Special | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_telegraph` | Đòn địch báo trước | Enemy warnings | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_boons` | Các dòng thẻ phúc | Boon families | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_stake` | Cọc và trùm | Stakes and the boss | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_ranged` | Bắn về phía đang ngắm. Sát thương gốc %d, mỗi %s giây một đòn, xuyên thêm %d địch. | Shoot where you aim. Base damage %d, one attack every %s s, pierces %d more enemies. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_ranged_one` | Bắn về phía đang ngắm. Sát thương gốc %d, mỗi %s giây một đòn. | Shoot where you aim. Base damage %d, one attack every %s s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_melee` | Quạt chèo một cung trước mặt. Sát thương gốc %d, mỗi %s giây một đòn. | Swing the oar in an arc in front of you. Base damage %d, one attack every %s s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_auto` | Có thể bật Tự đánh trong Cài đặt. | You can turn on Auto attack in Settings. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_finisher` | Cứ đòn thứ %d trong một chuỗi là đòn kết liễu: sát thương x%s. | Every attack number %d in a chain is a finisher: damage x%s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_finisher_pierce` | Đòn kết liễu xuyên thêm %d địch. | The finisher pierces %d more enemies. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_finisher_knock` | Đòn kết liễu quét cả vòng quanh mình, tầm rộng x%s và hất văng mạnh hơn. | The finisher sweeps the full circle, reach x%s, with a stronger knockback. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_chain` | Ngừng đánh quá %s giây thì chuỗi tính lại từ đầu. | Stop attacking for more than %s s and the chain starts again. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_strike` | Đánh trong %s giây ngay sau khi lướt: sát thương x%s, không cần chờ hồi đòn. | Attack within %s s after a dash: damage x%s, ignoring the attack cooldown. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_strike_lunge` | Với chèo, đòn này còn lao thêm về phía trước. | With the oar this also lunges you forward. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_dodge` | Lướt chặn mọi đòn. Nếu đòn chạm bạn trong %s giây đầu của cú lướt, đó là né chuẩn. | A dash blocks every hit. A hit that reaches you in the first %s s of the dash is a perfect dodge. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_counter` | Né chuẩn xong, đòn kế tiếp trong %s giây gây x%s (phản đòn). | After a perfect dodge your next attack within %s s deals x%s (counter). | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_meter` | Thanh đầy ở %d. Trúng +%d, trúng đòn kết liễu +%d, hạ địch thêm +%d, né chuẩn +%d. Thanh giữ sang đợt sau. | The bar is full at %d. Hit +%d, finisher hit +%d, kill adds +%d, perfect dodge +%d. It carries over to the next wave. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_cung` | Mưa tên: %d mũi trong góc %d độ, mỗi mũi %d sát thương. | Arrow rain: %d arrows across %d degrees, %d damage each. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_giao` | Xông giáo: lao %d đơn vị, gây %d sát thương dọc đường và được che chắn khi lao. | Spear charge: rush %d units, %d damage along the path, shielded while rushing. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_cheo` | Quét sóng: vòng bán kính %d, %d sát thương, hất văng và xoá đạn địch trong bán kính %d. | Wave sweep: radius %d, %d damage, knockback, and enemy bolts within %d are erased. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_auto` | Đang Tự đánh thì tuyệt kỹ tự tung khi đủ địch hoặc có trùm trong tầm. | With Auto attack on, the special fires by itself when enough enemies or a boss are in reach. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_tg_archer` | Cung thủ: vạch đỏ ngắm %s giây. %s giây cuối vạch khoá hướng, đậm lên. Hãy bước khỏi vạch. | Archer: a red aim line for %s s. In the last %s s it locks and turns bold. Step off the line. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_tg_heavy` | Lính nặng: vòng đỏ đầy dần trong %s giây rồi nện (bán kính %d, khoảng %d sát thương). Ra khỏi vòng, rồi đánh khi nó đứng thở %s giây. | Heavy: a red circle fills for %s s, then slams (radius %d, about %d damage). Leave the circle, then strike while it rests %s s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_tg_tokens` | Số địch cùng loại được ra đòn một lúc: Dễ %d, Thường %d, Khó %d. | How many of one enemy type may wind up at once: Easy %d, Normal %d, Hard %d. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_boon_intro` | Chọn thẻ phúc giữa các đợt. Bốn dòng, và thẻ Kết hợp nối hai dòng. | Pick boon cards between waves. Four families, plus Duo cards joining two. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_boon_family` | %s (%d thẻ): %s | %s (%d cards): %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_plant` | Ở màn có thuỷ triều, cắm cọc lúc nước ròng (chuẩn bị, hoặc nước còn thấp). Cọc chìm khi nước lên. | In tide battles, plant stakes at low water (the prep phase, or while the water is still low). They hide when the tide rises. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_lure` | Đứng sao cho cọc nằm giữa thuyền trùm và bạn, rồi dụ nó đi qua khi nước rút. Đòn húc qua cọc cũng làm nó mắc. | Stand so a stake lies between the boss ship and you, then lure it across as the water falls. A ram through a stake snags it too. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_stuck` | Thuyền trùm mắc cọc %s giây (giai đoạn cuối %s giây) và mất giáp: lúc này dồn đòn và tuyệt kỹ. | A snagged boss stays stuck %s s (%s s in the last phase) with its armour gone: pile on attacks and your special. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_drum` | Khi trùm đánh trống, gây %d sát thương để ngắt nhịp. | When the boss beats its drum, deal %d damage to interrupt it. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_history` | Sử liệu: chính sử chép Ngô Quyền năm 938 cho đóng cọc ở sông Bạch Đằng. Khảo cổ: bãi cọc năm 938 chưa được xác nhận chắc chắn; các bãi cọc đã khai quật chủ yếu thuộc trận 1288. | History: the chronicles record that Ngo Quyen had stakes planted in the Bach Dang river in 938. Archaeology: a 938 stake field is not securely confirmed; the excavated fields mainly belong to the 1288 battle. | Sử thật + còn tranh cãi | Cọc 938 chép trong chính sử; bãi cọc 938 chưa được xác nhận |
| `vd_keys` | Bàn phím: %s | Keyboard: %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_pad` | Tay cầm: %s | Gamepad: %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_touch` | Cảm ứng: %s | Touch: %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_mouse_l` | chuột trái | left mouse | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_mouse_r` | chuột phải | right mouse | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_mouse_r_nostake` | chuột phải (màn không có cọc) | right mouse (battles without stakes) | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_btn` | nút %s | the %s button | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_dash_then` | nút %s rồi nút %s | the %s button, then %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_dash_then` | %s rồi %s | %s, then %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/easy.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `tut_move_t` | Tập 1/3: kéo ngón tay trên vòng tròn điều khiển để di chuyển. | Practice 1/3: drag your thumb on the move circle to move. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `tut_attack_t` | Tập 2/3: chạm nút đánh. Còn {n} đòn. | Practice 2/3: tap the attack button. {n} swings left. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `tut_done_t` | Tốt lắm! Trận đánh bắt đầu. Chạm nút II để tạm dừng. | Well done! The battle begins. Tap II to pause. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/foes.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `foe_guard_break` | Phá khiên! | Guard broken! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `foe_tip_shield` | Lính cầm khiên (cách chơi trong game): đừng bắn thẳng mặt. Đánh sau lưng, đòn kết liễu, lướt đánh hoặc Tuyệt kỹ sẽ phá khiên. | Shield bearer (game mechanic): don't shoot it head-on. A rear hit, finisher, dash strike or Special breaks the guard. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `foe_tip_charger` | Lính xung phong (cách chơi trong game): thấy vạch đỏ thì tránh sang bên. Lao xong nó đứng thở, đánh lúc này gây sát thương nhiều hơn. | Charger (game mechanic): step aside from the red line. After the lunge it stands open and takes more damage. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/skill_goals.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `skg_pick` | Chọn một mục tiêu phụ (thử thách trong trò chơi): | Pick one side goal (a game challenge): | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_note` | Đạt được và thắng trận: thêm 15 công trạng. | Do it and win: +15 merit. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_dodge` | Né hoàn hảo %d lần | Make %d perfect dodges | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_finisher` | Hạ %d địch bằng đòn kết liễu | Defeat %d enemies with finisher blows | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_snag` | Cho %d thuyền địch mắc cọc cùng lúc | Hold %d enemy boats on the stakes at once | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_hud_dodge` | Né hoàn hảo: %d/%d | Perfect dodges: %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_hud_finisher` | Hạ bằng đòn kết liễu: %d/%d | Finisher kills: %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_hud_snag` | Thuyền mắc cọc cùng lúc: %d/%d | Boats held at once: %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_mark_new` | Dấu kỹ năng mới cho trận này | New skill mark for this battle | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/ui/risk.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `risk_title` | Đợt tới đánh thế nào? | How will you meet the next wave? | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `risk_steady` | Vững vàng / Đợt địch như thường | Steady / The usual wave | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `risk_bold` | Liều lĩnh / Địch đông hơn khoảng 40% / Qua được đợt: +{merit} công trạng và một thẻ hiếm hoặc thẻ kết hợp | Bold / About 40% more enemies / Get through it: +{merit} merit and a rare or duo card | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `risk_won` | Liều lĩnh thành công: +%d công trạng! | The bold way paid off: +%d merit! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

### `src/data/commanders.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `ep01_hongbang` | Sơn Tinh thắng cuộc; Thủy Tinh hằng năm dâng nước trả thù nhưng thua. | Son Tinh won; Thuy Tinh raises floods each year in revenge but loses. | Truyền thuyết | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep04_haibatrung` | Quân khởi nghĩa đánh Mê Linh, rồi các thành của nhà Hán, và Tô Định bỏ chạy. | The rebels attacked Me Linh, then Han strongholds, and To Dinh fled. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep05_batrieu` | Sách Tam quốc chí của Trung Quốc ghi cuộc nổi dậy này và việc Lục Dận dẹp yên nhưng không nêu tên một người phụ nữ cầm đầu. | China's Records of the Three Kingdoms notes this revolt and Luc Dan's success but does not name a woman leader. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep06_lynamde` | Triệu Quang Phục phản công, đánh bại tướng Dương Sàn và lấy lại Long Biên. | Trieu Quang Phuc counterattacked, defeated General Duong San and retook Long Bien. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep07_maithucloan_phunghung` | Quan đô hộ Cao Chính Bình ốm chết, Phùng Hưng vào cai quản phủ. | Governor Cao Chinh Binh fell ill and died, and Phung Hung entered the seat to rule. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep10_duongdinhnghe931` | Dương Đình Nghệ đem quân ra đánh, Trần Bảo thua và chết trận. | Duong Dinh Nghe came out to fight; Tran Bao was defeated and died in battle. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep11_bachdang938` | Ông chết trong trận Bạch Đằng. Sách chép khác nhau: Toàn thư ghi ông bị bắt rồi bị giết, còn Tư trị thông giám chỉ ghi ông chết. | He died at the Battle of Bach Dang. Sources differ: the Toan thu says he was captured and then killed, while the Zizhi Tongjian only records that he died. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep13_lehoan981` | Hầu Nhân Bảo là chủ tướng quân Tống và bị giết trong cuộc kháng chiến này. Các sách chép nơi ông chết khác nhau: Chi Lăng theo sử cũ, Bạch Đằng theo nhiều nghiên cứu mới. | Hou Renbao was the Song chief commander and was killed in this war. Books differ on where he died: Chi Lang in older histories, Bach Dang in many newer studies. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep15_lythuongkiet1077` | Sau đó Lý Thường Kiệt đề nghị giảng hòa, Quách Quỳ chấp nhận và rút quân. | Ly Thuong Kiet then proposed peace, Guo Kui accepted and withdrew. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep16_diephong_mongnguyen` | Ông bị tiêu diệt năm 1285. Toàn thư ghi ông bị chém ở Tây Kết, còn một số sách tiếng Anh ghi ở Chương Dương. Chỗ chết còn khác nhau giữa các nguồn. | He was killed in 1285. The Toan thu records him as killed at Tay Ket, while some English sources say Chuong Duong. The place of his death differs between sources. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep17_bachdang1288` | Ô Mã Nhi bị bắt, theo Toàn thư dâng lên Thượng hoàng Trần Thánh Tông. | Omar was captured and, according to the Toan thu, presented to retired king Tran Thanh Tong. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep18_lamson1418` | Liễu Thăng bị giết. | Liu Sheng was killed. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep21_quangtrung1789` | Tôn Sĩ Nghị bỏ chạy về biên giới với rất ít tùy tùng. | Sun Shiyi fled toward the border with very few followers. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |

### `src/data/battle_puzzles.json`

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `bd938.disputed` | Còn tranh luận: chưa có bằng chứng khảo cổ chắc chắn về bãi cọc năm 938. Các bãi cọc đã khai quật ở Yên Giang, Vạn Muối, Má Ngựa chủ yếu thuộc trận 1288. Bãi cọc Cao Quỳ từng được hỏi có liên quan năm 938 không, nhưng nhiều chuyên gia nghiêng về trận 1288; vấn đề còn tranh luận. Chuyện tướng Kiều Công Hãn nghĩ ra kế cắm cọc chỉ là truyền thuyết. | Disputed: there is no firm archaeological proof of a stake field for 938. The excavated stake fields at Yên Giang, Vạn Muối and Má Ngựa mostly belong to the 1288 battle. People have asked whether the Cao Quỳ stake field belongs to 938, but many experts lean towards the 1288 battle; this is still debated. The story that general Kiều Công Hãn thought up the stakes is only a legend. | Truyền thuyết/còn tranh cãi | Cách cân nhắc niên đại bãi cọc Cao Quỳ có khớp thẻ sử không |
