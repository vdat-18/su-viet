# 20. Cái đẹp của bản 3D

Chuẩn mỹ thuật cho mọi trận. Kỹ thuật ở `18-ban-3d.md`, ý đồ từng trận ở `19-3d-moi-tran.md`, đúng sai lịch sử ở `docs/research/*3d*.md` (sử luôn thắng cái đẹp).

**Một câu:** một sa bàn Việt Nam vẽ màu bột trên giấy dó, nắng thấp cuối chiều; chỗ vắng thì lặng, chỗ đánh thì sáng và đậm.

Ba câu hỏi trước khi nộp một ảnh:
1. Thu nhỏ còn 200 px: có thấy ngay tướng, chỗ đánh, hướng nắng không?
2. Nheo mắt: có mảng sáng lớn và mảng tối lớn, hay mọi chỗ sáng như nhau?
3. Có nơi nào cho mắt nghỉ không?

## Ánh sáng
Một mặt trời, hai màu: nắng **ấm**, bóng **lạnh**. Bóng không bao giờ là xám hay đen.

| Khóa `light` trong tệp cảnh | Ngày (có sẵn) | Đêm (có sẵn) | Khoảng nên dùng |
|---|---|---|---|
| `from` độ nắng tới (0 bắc, 90 đông) | 257 | 257 | 245–290: nắng từ trái, bóng đổ sang phải, mặt người vẫn sáng |
| `high` độ cao | 43 | 43 | 33 chiều muộn, 43 thường, 50 trưa biển; dưới 32 thì bóng che mất người |
| `sun` | nắng vàng nhạt | bạc | `#fff3da` trưa, `#ffe9c6` chiều, `#e9eefc` trăng |
| `shade` | xanh lam tím | xanh lam tím | `#7f9ccc` biển, `#8290c6` chiều, `#7f8cba` đêm |
| `clouds` 0..1 | 0.8 | 0.6 | 0.6 đêm và biển, 0.85 đồng trống quá phẳng |

Thiếu khóa `light` thì trận dùng bộ có sẵn, và phần lớn trận nên để vậy. Chỉ ghi khi trận có giờ giấc riêng (ep16, ep22, ep23 là ba mẫu).

- `ground.day` nhân lên **cả hình** (đêm `#8f9ccc`); `light.sun` chỉ nhân chỗ có nắng. Muốn đổi giờ thì đổi `day`, muốn đổi cái nóng lạnh của nắng thì đổi `sun`.
- Bóng mây trôi nhưng **tránh tướng** trong khoảng 14 m: chỗ đánh luôn sáng. Đừng bỏ điều này.
- Xa thì nhạt vào màu `ground.mist`; bốn góc hình tối và lạnh hơn một chút. Chọn `mist` ấm, nhạt cho ngày (`#eef0d4`), xanh tối cho đêm (`#262f4a`).
- Đêm đẹp nhờ **một** nguồn ấm (`v.lamp`) giữa nền lạnh. Sáu đèn là tối đa, ba là đủ.

## Độ sáng tối
Từ sáng tới tối, đo trên ảnh chụp đã đổi sang xám:

| Bậc | Cái gì |
|---|---|
| sáng nhất | mũi tên, mũi giáo, khăn áo trắng, chớp đòn, vòng vàng của tướng |
| sáng | đường đất, nắng trên cỏ |
| giữa | cỏ, nước, mái rạ |
| tối | bóng đổ, rừng, đá ở mặt khuất |
| tối nhất | nét mực của người, tóc, viền giao diện |

Người phải khác đất ít nhất một bậc. Nét mực giữ cho người; đồ vật dùng nét mảnh (`k.line` 0.3–0.6); cỏ, lá, hoa không có nét.

## Màu
- Màu ghi trong JSON **không** phải màu trên hình: `Paint.mixed` pha thêm màu đất, rồi nắng và bóng nhân lên. Sửa xong phải chụp lại, không đoán.
- Đất, cỏ, nước: trầm. Màu đậm chỉ dành cho **người, cờ, hoa gạo, lửa**. Đỏ son là của tướng, cờ và báo nguy; đừng trồng thêm đồ đỏ cạnh chỗ đánh.
- Mỗi trận một cặp chủ đạo nóng và lạnh, một điểm nhấn.

| Không khí | `grass` / `grass2` | `earth` / `road` | `day` / `mist` | Mẫu |
|---|---|---|---|---|
| xuân, đồng bằng | `#93b652` / `#77a047` | `#dcb673` / `#e2bf80` | `#fff6dc` / `#eef0d4` | ep04 |
| làng, cờ lau | `#8fae4e` / `#749a46` | `#c9a062` / `#c9a062` | `#fff6e0` / `#e2e8d6` | ep12 |
| mùa khô, chiều | `#a8a456` / `#7c9450` | `#c49a5c` / `#cda468` | `#fff0c8` / `#eee0b8` | ep16 |
| đêm có lửa | `#84955c` / `#6f8350` | `#a98a62` / `#b8986c` | `#8f9fd6` / `#262f4a` | ep23 |

`grass2` nên lạnh và tối hơn `grass` rõ một chút. Hai màu gần nhau thì đất phẳng lì; khác sắc quá thì thành áo rằn ri.

## Mặt đất
- Ba lớp loang mỏng, mép rách như cọ hết màu, thêm cụm cỏ khắc ba nhát của tranh Đông Hồ. Tất cả lấy từ `paint.gd`; đừng thêm một kiểu nhiễu khác.
- Cỏ hoa thật (`meadow`) mọc thành **đám**, dày ở mép đường, mép rừng, chân đá; thưa ở chỗ đánh. Tắt: `"meadow": "none"` (sân gạch, bãi cát, phố).
- Đường là chỗ sáng nhất của đất: dùng nó dẫn mắt tới nơi phải đến.
- Ruộng: `field/0..3` trong `props` là bỏ hoang, khô nứt, mạ xanh, lúa chín. Nền, nước, bờ ruộng do shader đất vẽ (`PADDY`, `field.gd` hàm `_plot`), nên bóng cây và mây đi qua tự nhiên; mô hình 4–7 chỉ là cây lúa. Đặt các ô cách nhau 10,3 x 7,3 m thì chúng chung một bờ. Luật nào tự dựng ruộng (`khoan_ruong`, `khai_hoang`) vẫn dùng mô hình 0–3 có nền riêng.
- Suối: bờ phía bắc thấy cả vách đất, bờ phía nam chỉ thấy mép cỏ; bờ phía có nắng đổ bóng xuống nước. Đá và dương xỉ mọc theo bờ.
- Nét cọ trên cỏ phải ngắn và đứt: nét dài ngang hình trông như màn hình bị sọc.

## Cây, đá, nhà
- Dáng trước, chi tiết sau. Cây là vài tán **tròn** to nhỏ khác nhau, không phải một cục.
- Chất liệu: `M_LEAF` với `soft = 1` cho lá và hoa; `M_STONE` với `soft = 0.6` cho đá; `M_STRAW` cho rạ; `M_BLADE` cho cỏ, mạ. Dùng xong trả về `M_PLAIN` và `soft = 0`.
- Nhà, tường, cầu: `made` vẽ **theo mặt phẳng của từng mặt**, tính bằng mét của mô hình, nên không cần thêm tam giác: `M_STRAW` rạ từng lớp, `M_TILE` ngói vảy, `M_BRICK` gạch, `M_CLAY` đất nện, vách đất, đá đẽo, `M_WOOD` ván đứng (sàn thì ván chạy dọc z), `M_WEAVE` phên tre. Chỉ dùng cho `P_BODY`. Mảnh dán (`Kit.quad`) nhớ chất liệu đang đặt.
- Mái dựng bằng `build_kit.gd`: `thatch_hip` (mái rạ bốn phía, nhà đồng bằng), `thatch` (hai đầu hồi), `saddle` và `birds` (mái cong trống đồng), `tiles` (ngói hai mái), `hip` với `hip_ribs` (đình, lầu cổng, đầu đao cong), `haystack` (cây rơm). Dưới mái luôn có `under_eaves`: bóng của mái hắt lên vách.
- Xem nhiều nhà cạnh nhau, góc nhìn như trong trận: `--scene=model_room,--model=row:hut/0.hut/3~gate/2`, phím phải sang trang sau dấu `~`.
- Đồ nghề ở cuối `nature_kit.gd`, không tự nặn lại: `puff` một đám lá (chân lạnh, đầu ấm), `plume` cành tre, `feather` tàu cau dừa, `fan` lá cọ, `paddle` lá chuối, `bent` lá lau cỏ, `lau` bông lau, `crag` đá đẽo mảng có bậc và rêu, `sheet` lá mỏng hai mặt, `wash` loang màu theo độ cao (không tốn tam giác).
- Lá **không** có nét mực: nét là bản sao thứ hai của cả hình, lại lộ ra thành viền đen ở mép lá. Nhờ vậy cây mới nhiều chi tiết hơn mà máy vẽ ít tam giác hơn.
- Rêu chỉ mọc ở mặt ngửa lên (toon.gdshader tự làm), nên đá cần có bậc và đầu cắt xiên.
- Cây cối Việt: tre (ngọn rủ), chuối, cau, cọ, đa, gạo, dừa nước, lau, sen. Không thông nhọn kiểu Âu (thông Yên Tử và vùng cao thì được).
- Ba tầng sâu: lá ở góc gần (tự có trên máy tính, tự lùi khi có người, không có trên điện thoại và trong sương), chỗ đánh, rừng hoặc núi nhạt dần phía bắc. Trận nào phía bắc trống thì thêm `border.north` hoặc một, hai vật xa có `haze` 0.35–0.6.
- Vật cao để ngoài vùng đi được.

## Người
- Dáng lùn, to hơn thật, chân trần; khăn, nón, giáp phải nhận ra được từ xa.
- Mỗi tốp **một màu vải chính và một màu nhấn** (cổ áo, đai, khăn) sáng hơn hẳn. Đừng để nâu trên nâu: quân sứ quân (ep12) có áo nâu đỏ, mũ da sẫm, cổ áo vàng đất.
- Da: `#e6aa80` làm gốc, hơi hồng (vàng hơn thì ra nắng thành màu chanh). Mặt trong bóng vẫn phải thấy là mặt: bóng trên người ấm hơn bóng trên đồ vật (`dark` trong toon.gdshader).
- Áo nâu phải **sẫm hơn da** một bậc (`#8e4c38`), không thì người thành một khối đất; mép áo, đai sáng.
- Cằm hơi ngẩng (`nod` trong toon.gdshader): máy quay nhìn từ trên xuống, không ngẩng thì chỉ thấy mũ. Mắt to, ở cao 1,665 m; băng đầu, mũ không xuống dưới 1,78.
- Tay chân, tay áo vẽ bằng `Figure.pipe` / `Troop.limb`, áo và vạt bằng `Figure.gown` / `Era.gown` (sáu nếp), đầu bằng `Figure.skull`, mắt mày râu bằng `Figure.mark` (không lưng, không nét), đầu to ra bằng `Figure.grow_head` gọi **cuối cùng**. Đừng dùng hộp cho thứ gì bằng thịt hay vải.
- Áo choàng của tướng có viền (`cape_trim`, `Figure.cape_border`): nhìn từ sau lưng, viền ấy là thứ tách tướng khỏi cỏ.
- Phe không chỉ nhờ màu: vòng chân khác **hình** (ta xanh, sáu nét đứt; địch đỏ, tám gai nhọn; tướng vàng, hai nét và mũi chỉ hướng nhìn), mũi nhọn vàng trên đầu tướng, dáng mũ và vũ khí.

## Nước
- Nền chàm hoặc lục trầm: đậm ở gần chân, nhạt dần vào màu trời ở xa. Sóng khắc thành hàng vòm nhọn đầu, đi **từng tốp**, giữa các tốp là nước lặng; vảy **thủy ba** chỉ chìm ở chỗ nước nghỉ.
- Một con đường nắng bên trái, nét ngang ngắn vàng ngà; ngoài con đường ấy không có đốm sáng nào. Mưa thì tắt dần (theo `fx.rain`), đêm thì thành trăng bạc.
- Lặng: nhìn thuyền trước, nhìn sóng sau. Nước rối hơn thuyền là sai.

| Khóa `water` | Ý nghĩa |
|---|---|
| `tone`, `deep` | màu giữa; chỗ sâu, tối hơn khoảng 30 %. Sông phù sa `#8a9a80`, sông xanh `#6f9a90`, biển `#2f86a0` |
| `shallow` | màu chỗ nông sát bờ; bỏ trống thì suy từ `tone`. Bãi cát biển `#86c4b4` |
| `swell` 0..1 | sóng cao tới đâu: đầm `still` 0, sông 0.25 (có sẵn), biển khơi 1 (ep22): vòm cao, mũ bọt trắng, ren bọt phía sau |

- Lửa và đèn (`v.lamp`) tự soi xuống nước: một quầng ấm và vệt nét cam chạy về phía ta (ep06 ban đêm là mẫu).
- Bãi cạn vẽ bằng `Kit.shoal` với màu **rất nhạt** (alpha 0.10–0.18), không thành quả trứng xanh.

## Đòn đánh và dấu hiệu
- Một đòn là một nét bút: vệt chém hình lưỡi liềm, mép ngoài trắng có viền mực, phía trong khô cọ; chạy từ gốc tới ngọn rồi tan từ gốc. Trắng ngà là đòn thường, vàng là đòn kết. Không dùng mờ dần, hạt sáng hay vầng sáng.
- Trúng: một nhát đục dọc theo hướng đòn. Đòn kết: mặt trời mười hai tia của trống đồng. Ngã: một vòng bụi xé, không có vệt đen hay đỏ.
- Báo đòn: đỏ son, viền mực, **răng chỉ vào trong**, nền khắc vạch chéo; phần khắc đậm lan tới mép thì đòn rơi. Thêm nét trắng trong viền là đã khóa hướng. Răng và vạch để người mù màu vẫn biết; đừng bỏ.
- Tên của địch có vệt đứt khúc màu cam, của ta là vệt trắng liền.

## Trời và đêm
- Tự có ở mọi trận (`world/air.gd`), không tốn thêm lệnh vẽ nào ngoài một: dải sương ba tầng ở mép bắc, chùm nắng xiên giữa đồng (đêm là chùm trăng), quầng quanh đèn và lửa, tàn lửa bay. Chùm sáng tránh tướng 7–17 m. Tắt hết ở chế độ nhẹ.
- Đêm: trăng bạc và bóng chàm đậm thay cho một màn xanh đều; `lamplight` nằm ở `world/field.gd`, chung cho đất, người và nước.
- Mưa là nét mảnh nhạt, nhiều vòng rơi trên đất; không dùng nét đen.

## Giao diện trên hình 3D
Dùng chung cho cả bản 2D. Mọi mảnh nằm trong một tấm ảnh chung của `hud_skin.gd`, nên thêm bảng không thêm lệnh vẽ.
- **Bảng** (`HudSkin.plate`, `board`): sơn cánh gián `LACQUER` phủ 88 %, một chỉ vàng mảnh bên trong mép, bốn góc khuyết có đinh vàng như hoành phi. Trên cỏ sáng, chữ rõ ngang bảng đen cũ (kiểm trong `hud_skin_sprites_tests.gd`). Không dùng bảng đen nữa.
- **Cột trái** rộng 234 (18 % của 1280, trước là 354): máu, tuyệt kỹ, số đếm, rồi bản đồ nhỏ rộng đúng bằng bảng. Số máu đứng trong cuối thanh máu, chỉ hiện khi đã mất máu.
- **Thanh** (`bar_track`, `bar_fill`): rãnh sẫm viền chỉ vàng, ruột ba mảng phẳng (sáng, màu, sẫm). Không thêm vệt bóng kính.
- **Bản đồ nhỏ** (`chart.gd`): giấy dó, mép sẫm dần, khung sơn. Vùng đang nhìn chỉ vẽ bốn góc (`corner_marks`). Trận đêm thì giấy tự tối bớt.
- **Nút bấm** là giấy như ở menu, viền mực 2; lệnh đang giữ màu chàm có chỉ vàng. Nút ngón cái: mặt trống đồng chìm, hình trên, chữ dưới.
- **Dải tên** tan dần ở hai đầu; chữ nằm ở giữa.
- Dấu nơi địch tới: bán kính 28, điện thoại 34. Vòng báo đòn vẫn đỏ, dày; **không** làm nhạt đi.
- Chữ trên cảnh: một dòng, nhỏ. Một lúc không quá ba chữ nổi ngoài số sát thương.
- Vòng, vệt của luật: tránh nét đứt cam dài theo đường (ep21 trông như vạch sơn đường nhựa).

## Nên và đừng
| Nên | Đừng |
|---|---|
| một mảng sáng lớn quanh chỗ đánh | sáng đều cả màn hình |
| bóng lam, mép cọ | bóng đen, xám, mép răng cưa |
| lặp ba cỡ khác nhau, xoay khác nhau | chép một cây thành hàng |
| bớt đồ ở giữa, thêm ở mép | rải đều mọi nơi |
| sửa bằng khóa của tệp cảnh | sửa shader chung vì một trận |
| chụp cùng một lúc trước và sau | khen theo trí nhớ |

## Cách làm một trận
```bash
# ảnh trước và sau, cùng một lúc của trận (hạt giống cố định, dừng ở giây 14)
SHOT3D_STEP=1 bash tools/shot3d.sh url out/ep05_sau "--scene=run,--ep=ep05_batrieu,--nobrief,--view=3d,--bot,--stage=hold:14" "l w31000 s:a"
# cỡ điện thoại
SHOT3D_STEP=1 bash tools/shot3d.sh url out/ep05_dt "--scene=run,--ep=ep05_batrieu,--nobrief,--view=3d,--bot,--stage=hold:14" "l w31000 s:a" 844x390
# đo đông quân: không dùng SHOT3D_STEP
bash tools/shot3d.sh url out/do "--scene=run,--ep=ep05_batrieu,--nobrief,--view=3d,--stage=crowd:45" "l w5000 f:5000 f:5000"
```
1. Chụp `hold:6`, `hold:14`, `hold:30`. Xem cả cỡ lớn lẫn cỡ nhỏ.
2. Sửa theo thứ tự: `ground` (bốn màu đất), `day` và `mist`, `water`, rồi mới tới `light`, `border`, `props`, màu vải.
3. Phần lớn trận chỉ cần đổi năm tới mười dòng JSON. Cần mô hình mới thì làm **một** thứ làm nên nơi ấy.
4. Chạy `EPS=ep05 ... view3d_scenes_tests.gd`, rồi đo đông quân: 60 hình/giây, lệnh vẽ không tăng quá 5.

Giá của bộ hình này, 45 địch, Chrome ngầm 1280x720, đo xen kẽ với bản trước khi đổi (máy nóng thì cả hai cùng chậm đi):

| Trận, lượt đo | Trước | Sau |
|---|---|---|
| ep12, máy mát | 60 hình/giây, mã 10,4–10,8 ms, 88–92 lệnh vẽ | 60, 10,7–10,9 ms, 100–111 |
| ep12, máy nóng | 58–59, 13,8–14,9 ms, 91–99 | 58, 15,4–15,5 ms, 103–113 |
| ep22 | 59–60, 7,9–8,2 ms, 56–60 | 59–60, 10,4–11,1 ms, 56–64 |

Vậy bộ hình mới **vẫn nặng hơn** chừng 0,3 đến 3 ms và 5 đến 15 lệnh vẽ: thêm gì thì phải bớt chỗ khác. Cỏ của cả trận là ba lệnh vẽ; bóng vật đứng yên không tốn lệnh nào trong trận.
