# 19. 3D cho cả 38 trận: khảo sát và chỗ nối

Đọc `18-ban-3d.md` trước (trục, đơn vị, cách dựng mô hình). Tờ này trả lời hai câu: **2D vẽ gì mà 3D chưa có**, và **chia việc thế nào** để mỗi người lo một thời kỳ mà không sửa chung tệp.

Khảo sát bằng cách đọc mã ngày 02/01/2027, nhánh `ban-3d` ở `738fa48` cộng các sửa chưa nộp của người khác. Không chạy Godot hay Chrome. Nhãn: **[đọc]** thấy trong mã; **[tính]** tính tay từ số trong mã; **[đề xuất]** chưa có, chưa đo. Số dòng của `src/view3d` sẽ trôi vì tệp đang được sửa; tìm theo tên hàm.

Công: **S** dưới nửa buổi, **M** khoảng một buổi, **L** vài buổi của một người (ước lượng để so việc này với việc kia, không phải hẹn giờ).

## Tóm tắt
1. `view3d.setup()` đặt `run.visible = false`, nên **mọi thứ 2D là con của `run` đều mất** trừ cái `view3d` vẽ lại. Mất mà ảnh hưởng lối chơi: thanh máu và mũi tên của thứ phải giữ (`target_watch`), bí mật trên bản đồ (`secrets`), cờ sĩ quan và cờ trắng (`squads`), cờ hiệu quân ta (`army`), dấu đang nấp (`terrain.Icon`), mũi tên mép màn hình (`draw_edge`).
2. Địa hình bộ trong 3D chỉ là một tấm phẳng với 26 cây ở mép bắc. **Đá, tường, hào, rừng vẫn chặn và che như luật 2D nhưng không thấy gì.** Đây là lỗi chơi, phải xong trước mọi chuyện đẹp.
3. Hình của luật riêng (`draw_world`, `draw_spot`, `draw_near`, `draw_overlay`) đã hiện, nhưng in nằm trên đất: lều, tháp, cờ, chữ đều nằm bẹp. Và vì có `draw_world` nên tấm phủ 1440x960 **vẽ lại mỗi khung** ở gần hết các trận có luật.
4. Quân: mọi địch trên bộ là lính Nam Hán, mọi quân ta là lính Ngô Quyền, mọi tướng là Lưu Hoằng Tháo. Kể cả voi, dân làng, bộ đội, cơn giông, con hổ.
5. Đề xuất: **mỗi trận một tệp `src/data/view3d/<mã bài>.json`, mỗi luật một tệp `src/view3d/rules/<luật>.gd`, mô hình nạp theo tên tệp**. Một người làm phần khung trước; sau đó người từng thời kỳ chỉ thêm tệp mới.

## 1. Cả 38 trận
"Mẫu" = địa hình gieo theo hạt giống (`terrain._preset_land` 616, `_preset_water` 699); "riêng" = `src/data/maps.json`. Cột tướng: hình trong `boss_art.gd`; *(thuyền)* = tướng đi thuyền.

| Bài | Nền | Địa hình | Luật | Mục tiêu | Sương | Tướng | Quân ta |
|---|---|---|---|---|---|---|---|
| `ep00` | bộ | mẫu thủ (rào) | mua_gat | thủ | | tiger | spear/archer |
| `ep01` | nước | mẫu sông | hong_bang | thủ | | water | spear/archer |
| `ep02` | bộ | riêng: sông, lũy, cọc, cỏ, đá | co_loa | thủ | | north | spear/archer |
| `ep03` | bộ | mẫu công | trieu_da | hạ tướng | có | north | spear/archer |
| `ep04` | bộ | riêng: rừng, sông, lau, rào, đường, đá, cỏ, lầy | tap_hop | hạ tướng | | north | spear/archer |
| `ep04b` | bộ | mẫu công | cang_buon | hạ tướng | | bandit | spear/archer |
| `ep04c` | bộ | mẫu thủ (rào) | nuoc_oceo | thủ | | bandit | spear/archer |
| `ep05` | bộ | riêng: rừng, cây, sông, đường, đá, lầy, cỏ | ba_trieu | hạ tướng | có | north | spear/archer |
| `ep06` | nước | mẫu sông | da_trach | hạ tướng | có | (thuyền) | spear/archer |
| `ep07` | bộ | mẫu công | mai_thuc_loan | hạ tướng | | north | spear/archer |
| `ep08` | bộ | mẫu thủ (rào) | không | thủ | | bandit | spear/archer |
| `ep10` | bộ | riêng: rào, đường, rừng, cỏ, đá | dai_la | hạ tướng | | north | spear/archer |
| `ep11` | nước | sông trống, triều | không | hạ tướng | | (thuyền) | spear/archer |
| `ep12` | bộ | riêng: đường, sông, đá, rừng, cỏ | dep_loan | hạ tướng | | warlord | spear/archer |
| `ep13` | nước | mẫu sông | le_hoan | hạ tướng | | (thuyền) | spear/archer |
| `ep14` | bộ | riêng: sông, lau, tường, đường, rào, nhà, đá, rừng, cỏ | doi_do | thủ | có | bandit | spear/archer |
| `ep15` | nước | sông trống 1280x720 | line (trong `run.gd`) | hạ tướng | | (thuyền) | spear/archer |
| `ep16` | bộ | riêng: sông, đường, nhà, lầy, lau, rừng, đá | thanh_da | thủ | | yuan | spear/archer |
| `ep17` | nước | sông trống, triều | không | hạ tướng | | (thuyền) | spear/archer |
| `ep17b` | bộ | mẫu thủ (rào) | tay_do | thủ | | ming | spear/archer/elephant |
| `ep18` | bộ | riêng: đường, sông, đá, rừng, cây, lầy, cỏ | chi_lang | hạ tướng | có | ming | spear/archer |
| `ep19` | bộ | mẫu thủ (rào) | không | thủ | | bandit | spear/archer |
| `ep19b` | bộ | mẫu thủ (rào) | luy_thay | thủ | | bandit | spear/archer |
| `ep19c` | bộ | mẫu thủ (rào) | khai_hoang | thủ | | tiger | spear/archer |
| `ep20` | nước | mẫu sông | rach_gam | hạ tướng | | (thuyền) | spear/archer |
| `ep21` | bộ | **1600x4000**, `than_toc._relayout` thay `maps.json` | than_toc | hạ tướng | | qing | spear/archer/elephant |
| `ep21b` | bộ | mẫu công | tram_dich | hạ tướng | | bandit | spear/archer |
| `ep22` | nước | riêng: hào, đá | ven_bien | hạ tướng | | (thuyền, soái hạm) | spear/archer |
| `ep23` | bộ | mẫu thủ (rào) | không | thủ | có | squall | villager/lantern |
| `ep23a` | bộ | mẫu công | yen_the | hạ tướng | | colonial | spear/archer |
| `ep23b` | bộ | mẫu thủ (rào) | nghe_tinh | thủ | | storm | villager/lantern |
| `ep24` | bộ | riêng: đường, cỏ, cây, nhà | tong_khoi_nghia | thủ | | whirlwind | villager/lantern |
| `ep24b` | bộ | mẫu công | duong_so_4 | hạ tướng | | fort | soldier/rifleman |
| `ep25` | bộ | riêng: sông, đường, hào, lũy, đá, rừng, cỏ, lầy | vay_lan | hạ tướng | có | fort | soldier/rifleman |
| `ep25b` | bộ | mẫu công | truong_son | hạ tướng | có | flood | volunteer/sandbag |
| `ep26` | bộ | riêng: sông, đường, rừng, cỏ, đá | tien_nhanh | thủ | | slide | volunteer/villager/sandbag |
| `ep26b` | bộ | mẫu thủ (rào) | khoan_ruong | thủ | | swarm | villager/sandbag |
| `ep27` | nước | mẫu sông | không | thủ | | storm | village_boat/rescue_boat |

29 trận bộ, 9 trận nước. Trong 9 trận nước, `ep11` đang được làm, `ep17` dùng lại gần như nguyên bộ của nó.

**Trận nào có địch là thiên tai thì giữ nguyên là thiên tai**: 23, 23b, 24, 25b, 26, 26b, 27 (gió, mưa, đá lở, sâu bệnh) và 00, 19c (thú dữ), 01 (quân nước). Dựng chúng thành lính là sai ý bài học.

## 2. Nền và địa hình
Dữ liệu đọc được sau `terrain.setup()` **[đọc]**: `zones[{t,kind,c,rx,ry,pts,hw,box,seed}]` (`kind`: `ell` hoặc `line`), `solids[{t,kind 0 tròn / 1 thanh,a,b,r,box,seed}]`, `trees[{p,r,c}]` (tán rừng), `clumps[{p,n,len,ph,reed}]`, `entries`, `start`, `target_hint`, `_pal`, `_edge`, `in_zone()`, `cover()`, `is_hidden()`. Đọc mảng này chứ đừng đọc `maps.json`: trận mẫu không có trong đó, và `than_toc` đổi bản đồ sau khi nạp.

| Thứ | `terrain.gd` | Trận | Cách đưa vào 3D | Công |
|---|---|---|---|---|
| Nền loang, bãi cỏ, chấm đất | `_paint_ground` 1185, `_paint_tufts` 1222, `_paint_specks` 1243 | mọi trận bộ | màu đỉnh của tấm đất, lấy từ `_pal` và `ground` của trận; nhiễu sẵn trong `land.gdshader` | S |
| Đá (`rock`, vách đá thành dãy) | `_draw_rock` 1764 | gần hết trận bộ; 01, 06, 13, 20, 22, 27 | `rock/0–2` ở tâm, cỡ đáy = `r` đúng bằng vòng va chạm; cao thấp theo `seed` | S |
| Rừng | `_draw_zone` 1516, `_draw_crowns` 1837 | 04, 05, 10, 12, 14, 16, 18, 25, 26 và mẫu | mỗi phần tử `trees` một `tree` bản **nhẹ**; tán mờ hoặc hạ thấp quanh vua | M |
| Lau, cỏ cao | `_bush` 1300, `_build_sway` 1880 | 02, 04, 05, 14, 16, 18, sông mẫu... | mỗi `clumps` một khóm (`reed`: lau hay cỏ); đung đưa bằng shader như `mangrove/1` | S |
| Tường, rào, lũy | `_draw_wall` 1703 | 02, 04, 10, 14, 21, 25, mẫu thủ | thanh `a→b` chia thành khúc ~4 m, ba kiểu `wall/0–2`; đầu khúc có cột để che chỗ nối | M |
| Mép bản đồ có lũy, rào | 1313, 1338 | 02 (lũy), 21 (rào) | cùng khúc tường chạy theo cạnh | S |
| Mép bản đồ thường (bụi) | `_paint_edges` 1270 | mọi trận bộ | dải cây, bụi **ngoài** biên; phía nam chỉ bụi thấp để không che | S |
| Nhà | `_draw_hut` 1781 | 14, 16, 21, 24, mẫu thủ | `house` kiểu theo thời | S |
| Cây lớn | `_draw_big_tree` 1810 | 05, 18, 24 | `tree` bản đủ, thân đúng `r` | S |
| Đường | `_draw_zone` | 04, 05, 10, 12, 14, 16, 18, 21, 24, 25, 26, mẫu công | dải lưới dẹt theo `pts`, `hw`, sát đất, màu `_pal.road` | S |
| Sông cắt qua trận bộ | `_paint_bank` 1381 | 02, 04, 05, 12, 14, 16, 18, 25, 26 | dải nước dẹt ở `y≈0.05`, mép sẫm. Đừng đào lòng sông ở bước đầu | M |
| Hào | `_draw_zone` | 22, 25, mẫu thủ hiện đại | dải đất sẫm + hai bờ đắp thấp 0,6 m; đứng trong hào thì thân dưới khuất sau bờ | M |
| Lầy | `_draw_marsh` 1623 | 04, 05, 16, 18, 25, mẫu | mảng dẹt sẫm + vài khóm cỏ | S |
| Bãi cát giữa sông | `_draw_zone` | sông mẫu (01, 06, 13, 20, 27) | mô đất thấp nhô 0,3 m trên nước | S |
| Cọc gỗ trên bộ | `_draw_zone` | 02, 21 | lô `stake`, không theo triều | S |
| Nước sông lớn, sóng | `_paint_water` 1362, `run._draw_waves` 4207 | 01, 06, 13, 20, 27 | `water.gd` có rồi; thiếu màu theo trận (đầm, phù sa, biển) | S |
| Hai bờ, chiến lũy Như Nguyệt | `run._draw_banks` 4165, `LINE_Y` 147, `line_hp` 66 | 15 | lũy đất dài ở `LINE_Y`; `line_hp` ≤ 3 thì hỏng dần, có lửa | M |
| Dấu nấp / lộ trên đầu vua | `terrain.Icon` ~135 | mọi nơi có rừng, lau, hào | biểu tượng trong `labels.gd`, đọc `cover()`, `is_hidden()` | S |
| Sương: vòng mờ quanh vua | `run.gd` 927–930, `fog_alpha` 3021 | 03, 05, 06, 14, 18, 23, 25, 25b và biến thể có `run.fog` | vòng mờ ở shader `land`, `water`, `toon` bằng uniform `mist` đang có cộng tâm và bán kính; không thêm shader | M |

Không có loại địa hình "đồi", "ruộng", "cổng": những thứ đó do **luật** đặt (mục 3).

**Mọi mặt đi được giữ ở `y = 0`.** Luật là 2D, tấm phủ cảnh báo phẳng, chuột chiếu xuống mặt `FLY`. Nâng đất lên thì vòng đỏ và chỗ trúng đòn lệch nhau. Đồi, núi chỉ đặt ngoài biên hoặc trong vùng không đi vào; đồi A1 (`ep25`) là ngoại lệ, xem mục 3.

Số lượng mỗi bản đồ riêng **[tính]**, để chọn bản nhẹ hay đủ:

| | 02 | 04 | 05 | 10 | 12 | 14 | 16 | 18 | 21* | 24 | 25 | 26 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| tán rừng | 0 | 91 | **215** | 79 | 38 | 13 | 45 | 169 | 0 | 0 | 56 | 26 |
| khóm lau, cỏ | 59 | 149 | 69 | 72 | 42 | 159 | 34 | 50 | 81 | 99 | 36 | 60 |
| đá, nhà, cây | 2 | 9 | 7 | 2 | 3 | 4 | 13 | 10 | 6 | 3 | 5 | 4 |
| tường (px) | 2710 | 1063 | 0 | 1405 | 0 | 2571 | 0 | 0 | 1289 | 0 | 869 | 0 |

\* theo `maps.json`; trận thật dùng `LAYOUT` của `than_toc`, chưa tính.

## 3. Luật riêng
Tất cả nằm trong `src/game/rules/`. "Đứng" = nên thành mô hình. "Phẳng" = giữ trên tấm phủ (vòng, cung tiến độ, vạch). Chữ và đồng hồ luôn lên `labels.gd`.

| Luật (trận) | Chỗ vẽ | Đọc gì | Đứng | Phẳng | Công |
|---|---|---|---|---|---|
| mua_gat (00) | world 152 | `plots[{p,grain}]` | ruộng lúa, thưa dần theo `grain` | vòng | S |
| hong_bang (01) | world 202, spot 270 | `level`, `front_x()`, `_side`, `sites[{p,prog,rest,built}]`, `_village` | bờ nước dâng (sóng chạy dọc `front_x`), ụ đất cao theo `built`, làng | vòng | L |
| co_loa (02) | world 143, overlay 199, spot 206 | `tower`, `store`, `ammo`, `bolts[{a,b,age}]` | đài nỏ lớn, kho tên, mũi tên bay | vòng `STORE_R` | M |
| trieu_da (03) | world 146, near 167 | `post`, `at_post`, `tension`, `state` | lều sứ giả | vòng; thanh căng lên `labels` | S |
| tap_hop (04) | world 169 | `posts[{p,prog,joined,pulse}]` | cờ đổi màu khi `joined` | cung | S |
| cang_buon (04b) | world 163 | `quays[{p,ship,cap,good}]` | cầu cảng, thuyền buôn, hàng | vòng, cung | M |
| nuoc_oceo (04c) | world 135 | `_flood`, `yards[]` | nhà sàn; mặt nước dâng cả bản đồ | vòng | M |
| ba_trieu (05) | world 197, **edge 221** | `trail[{p,age}]`, `charging`, `morale` | **voi dưới vua**; bụi sau voi | vệt vàng; thanh khí thế lên `labels` | M |
| da_trach (06) | world 189, **edge 239** | `island`, `camps[{p,prog,burned,t}]`, `_night` | bãi lau, lều, bao lương, lửa | vòng; đêm = đổi `day` | M |
| mai_thuc_loan (07) | world 138 | `CITADEL`, `_gate()`, `cut`, `convoys[{p,id}]` | thành 26x19 m có cổng, xe lương | vòng vây | M |
| dai_la (10) | world 186 | `gates[{p,prog,taken}]` | cổng thành, cờ đổi màu | cung | S |
| dep_loan (12) | world 145 | `pts`, `won`, `prog`, `fort`, `open` | trại rào, thành sứ quân, cổng mở khi `open` | cung | M |
| le_hoan (13) | world 185, spot 207, near 220 | `pts[2]`, `left`, `cap` | bãi cọc, rào gỗ chắn sông, cờ | vòng; đồng hồ | S |
| doi_do (14) | world 129, spot 146 | `pts`, `prog` | cọc tiêu có dải vải | cung | S |
| line (15) | `run._draw_water` 4095 | `line_hp` | lũy đất, rào | vạch | M |
| thanh_da (16) | world 273, **edge 354** | `granaries[{p,stock,loot,state}]` | kho lương đầy, vơi, cháy | vòng; mũi tên mép | M |
| tay_do (17b) | world 174, overlay 212 | `center`, `HALF`, `guns[{p,load,cool,flash}]`, `shots` | thành đá vuông, 4 súng, khói, đạn | cung nạp | M |
| chi_lang (18) | spot 322, overlay 335 | `state`, `TRAP`, `ambushers[]`, `shots[{a,b,t}]` | quân nấp (ngồi), cờ hiệu | đường dẫn, vòng bẫy | M |
| luy_thay (19b) | world 228 | `wx`, `gys[3]`, `gstr`, `breached` | lũy suốt chiều cao, 3 cổng hỏng dần | dải đứng vá; thanh sức cổng | M |
| khai_hoang (19c) | world 142 | `patches[{p,cap,done}]` | bụi rậm thành ruộng | cung | S |
| rach_gam (20) | world 256, spot 327, overlay 344 | `sprung`, `wings[{from,to}]`, `spring_t`, `burning{}`, `splashes[]` | hai cửa rạch, chòi canh, thuyền phục binh, lửa trên thuyền | vòng, thanh đo | L |
| than_toc (21) | world 268, spot 295, near 313 | `POSTS`, `taken`, `leg`, `clock` | 3 đồn (tháp, rào), cổng thành, cờ | đường vạch; đồng hồ | L |
| tram_dich (21b) | world 127, near 162 | `st[{p,prog,open}]` | nhà trạm có cờ | cung | S |
| ven_bien (22) | world 132 | `ships[]`, `flash{}`, `shells[{p,t}]`, `booms[{p,age}]` | dải biển bắc, tàu hơi nước nhả khói, cột đất nổ | vòng báo pháo | M |
| yen_the (23a) | world 150, near 179 | `woods[]`, `base`, `ditch`, `dig` | rừng, lán, hào dài dần | vòng | M |
| nghe_tinh (23b) | world 181, near 205 | `hamlets[{p,state,prog}]`, `groups[{pos,home}]`, `_yard()` | nhà tranh, đèn, dân đi, sân đình có bếp lửa | cung; tên làng | M |
| tong_khoi_nghia (24) | spot 199 | `_place(i)`, `idx`, `prog`, `finished` | 4 cột cờ, cờ lên dần | cung; tên nơi | S |
| duong_so_4 (24b) | world 158, near 184 | `pts[2]`, `left`, `cap` | cây đổ chắn đường | vòng; nhãn | S |
| vay_lan (25) | world 301, near 416 | `point_at(d)`, `dug`, `digging`, `a1`, `shells`, `booms`, `_wet_at` | hào dài theo `dug`, bao cát, cầu ván, đồi A1 và hầm, xẻng | vòng báo pháo | L |
| truong_son (25b) | world 346, near 417 | `_at(d)`, `blocks[{d,kind,prog}]`, `carriers[{d,st}]`, `zone`, `warn` | đá lở, vũng nước, hố, người gùi có lá ngụy trang | đường, vĩ tuyến 17, vòng | M |
| tien_nhanh (26) | world 174, spot 187, near 203 | `pts`, `bridge`, `opened`, `joined`, `columns[{from,t,n}]` | cầu, cột mốc có cờ, đoàn người giúp | đường vạch; đồng hồ | M |
| khoan_ruong (26b) | world 135, near 157 | `plots[{p,prog,left}]` | ruộng lúa 13x9 m, bờ ruộng | cung; nhãn | S |

Không có tệp luật: 08, 11, 17, 19, 23, 27. Sáu trận này chỉ cần địa hình, quân, tướng.

**Ba mảnh lặp lại khắp nơi, làm một lần trong khung:** vòng + cung tiến độ quanh một điểm; nhãn hai dòng trên một điểm; cờ đổi màu (địch / đang chiếm / ta, kèm dấu tích vì không chỉ dựa vào màu).

`ep25`, đồi A1: luật coi là đất phẳng có vòng lũy. Dựng gò thấp (≤ 2,5 m) chỉ trong vùng vẽ 2D của `_draw_hill`, và cộng chiều cao gò vào `y` của đơn vị **khi vẽ**; tấm phủ vẫn phẳng nên phải nhìn lại vòng cảnh báo tại đó. Nếu lệch thấy được thì bỏ gò, chỉ vẽ dốc bằng màu.

## 4. Các lớp dùng chung
| Thứ | Chỗ | Trận | Tình trạng 3D | Cách làm | Công |
|---|---|---|---|---|---|
| Thứ phải giữ | `run._make_target` 1176 (bán kính 60) | 17 trận thủ | luôn là trống và cờ `drum_flag/2` | `cast.target` theo trận: làng, kho, đình, cầu, đèn lớp học... | M |
| Thanh máu và mũi tên của nó | `target_watch.gd` 99 (`_hp`, `_arrow`, `_label`) | như trên | **mất** | thanh trong `labels.gd` + mũi tên mép | S |
| Quân ta: vai, dáng | `army.gd` `Ally` (`type_id`, `look`, `hat`, `item`, `shirt`, `pants`, `shot`) | mọi trận có quân | vẽ nhưng sai: voi, dân, bộ đội đều là lính 938 | tra `cast["ally:<type_id>"]` | M |
| Cờ hiệu quân ta, vòng chân, cờ nhỏ, chỗ phục kích | `army._draw` 1194 | như trên | **mất** | cờ: mô hình; vòng: gọi vẽ lên tấm phủ | S |
| Cờ sĩ quan, cờ trắng, dây nối toán | `squads.gd` 440, `Flag` 505–552 | địch là người | **mất**: không biết toán nào đang vỡ | `pennant/0–1` trên đầu, đọc `officer`, `_rout` | S |
| Tướng giúp | `hero_ally.gd` 218; danh sách ở `army_types.json` | 15 trận | nhãn có, người thì là lính thường | `cast.hero_ally`, áo theo phiếu từng vị | M |
| Người chơi 2 | `coop.gd` 480, `camera` 452 | mọi trận | có, **một máy quay chung**, không chia màn hình. Khi xa nhau luật thu `cam.zoom` tới 0,6 | không cần chia màn hình; `view3d._look` đã lùi máy theo `cam.zoom` (chặn ở 0,5), chỉ cần thử; áo khác màu | S |
| Dân cần cứu | `objectives.gd` 295 (`folk[{p,safe,saved}]`), edge 308 | 00, 01, 05, 16, 19b, 23, 25b, 26, 26b, 27 | nằm bẹp; mũi tên mất | `villager`, trên nước thì bè; mũi tên mép | S |
| Xe, bè, tù nhân của sự kiện | `events.gd` 319, 379 (`pos`, `goal`, `plan.id`, `state`) | ngẫu nhiên, mọi trận có `events` | nằm bẹp; mũi tên mất | `cart`, `raft`, `villager` | S |
| Bí mật | `secrets.gd` `Glint` 19 (`spot`) | bản đồ lớn hơn 1280x720 | **mất** | hạt lấp lánh trong `fx3d` | S |
| Tinh binh | `elites.gd` | nhiều trận | vòng, nhãn có | thêm cờ nhỏ như sĩ quan | S |
| Địch theo thời | `run._spawn` 2812, `_enemy_tex`, `mode.faction_color` | mọi trận bộ | luôn là lính Hán | `cast.light/archer/heavy/shield` + màu phe | L (nhiều bộ áo) |
| Tướng giặc | `boss_art.gd` `FIGURES` 12–45, `HAZARDS` 46, `draw_boss` 88 | mọi trận | luôn `boss/0` | `cast.boss`; 9 loại thiên tai cần mô hình riêng | L |
| Đòn của tướng | `flagship_boss.gd` 770, `_draw_capture` 830 | đủ: 11, 16, 17, 18, 21; nhẹ: 00, 02, 05, 10, 12, 13, 19c | lối đỏ đúng chỗ trên đất; **thanh đo, chữ bắt sống nằm bẹp** | thanh và chữ lên `labels` | S |
| `draw_edge` | `run._draw_edge` 4322 | 05, 06, 16 và mọi trận có dân, sự kiện | **mất** | gọi trên lớp `labels`, xem chỗ nối 6.5 | S |
| Đạn | `army.Shot.style` (arrow, bullet, light, sack), `proj.gd` `fire` | 23 trở đi | mọi thứ là tên bay | `projectile` thêm đạn, bao cát, đốm sáng | S |
| Xác địch, vệt lướt | `run._draw_top` 4108 | mọi trận | có ngã (`unit_left`, tối đa 14) | đủ | – |
| Áo vua chọn trong tủ | `cosmetic.gd` `draw_on` (khăn, đai, cờ, nón) | tùy người chơi | mất | màu khăn, đai: `tint` không đủ vì một mô hình một màu lô; để sau | M |
| Mép mờ khi vào bản đồ, phục binh mờ | `modulate.a` ở `run.gd` 3237, `army.gd` | trận bộ | 3D bỏ qua `modulate.a` | chấm thưa (dither) trong `toon` qua `INSTANCE_CUSTOM`, hoặc đợi vào hẳn mới hiện | M |
| Bản đồ nhỏ | con của `run.ui` | mọi trận | vẫn 2D, dùng được; `than_toc.MapMarks` 95 cũng vậy | – | – |
| Tập đánh | `run._draw_practice` 4307 | màn tập | phẳng, đủ | – | – |
| Đánh liền tướng (`boss_rush`), vô tận, trận ngắn | cờ trong `run` | mọi bài | **không có `rule`, `side`, `events`** | tệp trận phải chạy khi `run.rule == null` | S (kiểm thử) |
| Biến thể (`mutators`) | chỉ nhãn HUD và `run.fog` | tùy | không vẽ gì riêng | nhờ sương mục 2 | – |
| Thời tiết | **không có hệ thời tiết** | 23, 23b, 24, 27, 06 | – | `ground.day` và hạt mưa trong `fx3d`, thuần hình | M |
| Dạy chơi đầu tiên, bản đồ trước trận | `first_tide.gd`, `briefing_map.gd` | 11 | 2D | giữ 2D | – |

## 5. Mô hình nhiều trận cùng cần
Làm những cái này trước, trong khung, để người từng thời kỳ không dựng trùng.

| Mô hình | Kiểu | Trận |
|---|---|---|
| `rock` | 3 dáng | hầu hết |
| `tree` bản nhẹ (≤ 120 tam giác) | rừng lá, rừng tre, thông | mọi trận có rừng |
| `reeds` | lau, cỏ cao, lúa | hầu hết |
| `wall` | khúc rào gỗ, lũy đất, tường đá, tường gạch | 02, 04, 07, 08, 10, 12, 14, 15, 17b, 19, 19b, 21, 25 |
| `gate` | cổng rào, cổng lũy, cổng thành có lầu | 07, 10, 12, 17b, 19b, 21 |
| `watchtower` | chòi tre, đồn | 02, 20, 21, 23a, 24b |
| `flag` | nền trắng để nhuộm màu; 0 đuôi nheo, 1 vuông, 2 cờ trắng | 04, 10, 13, 18, 21, 21b, 24, 26 và `squads`, `army` |
| `hut` | nhà tranh, nhà sàn, nhà ngói, lều | 00, 01, 03, 04c, 06, 14, 16, 21b, 23b, 24 |
| `granary` | đầy, vơi, cháy | 06, 16 |
| `field` | mảng lúa chín, lúa xanh, đất vỡ | 00, 19c, 26b |
| `cart`, `raft`, `sacks` | – | sự kiện; 07, 16, 25b, 26 |
| `log_fence` | – | 13, 24b |
| `stake` | có rồi | 02, 11, 13, 17, 21 |
| `elephant` | có người, không người | 05, 17b, 21 |
| `villager` | nam, nữ, gùi, cầm đèn | 23, 23b, 24, 25b, 26, 26b và dân cần cứu |
| `soldier_modern` | súng trường, xẻng, gùi | 24b, 25, 25b, 26 |
| `bandit` | giáo, cung, đầu lĩnh | 04b, 04c, 08, 14, 19, 19b, 21b |
| `soldier_north` | một dáng, áo giáp theo thời | 02, 03, 04, 05, 07, 10 (cùng bố cục `FIGURES: north`); 16, 17b, 18, 21 làm riêng |
| `storm` | mây giông, lốc, sóng nước | 01, 23, 23b, 24, 25b, 27 |
| `tiger` | – | 00, 19c |
| `cannon` | nỏ lớn, súng đồng, pháo | 02, 17b, 22, 25 |
| `fire` | có trong `fx3d`: gộp vào đó | 06, 15, 16, 20, 23b |

`figure_kit.person(k, look)` và `troop_kit.gd` đã đủ để một bộ áo mới là **bảng màu và mũ**, không phải mô hình mới. Thiếu: súng trường, xẻng, gùi, đèn, người cưỡi.

Áo, giáp, thành, thuyền phải theo phiếu từng trận trong `docs/research/`; tờ này chỉ nói kỹ thuật, không khẳng định hình dáng lịch sử nào. Đặc biệt: bản 2D ghi rõ nhiều thứ là **thiết kế trò chơi** hoặc **hư cấu** (cướp biển 04b và 04c, toán cướp 19, 19b, 21b, tàu bắn bờ của 22). 3D giữ nguyên lời ghi đó.

## 6. Chỗ nối **[đề xuất]**

### 6.1 Ai sửa tệp nào
| | Người làm khung (một người, làm trước) | Người từng thời kỳ |
|---|---|---|
| Sửa | `view3d.gd`, `models.gd`, `batch.gd`, `ground_canvas.gd`, `labels.gd`, `fx3d.gd`, `world/*`, shader, `timeline.gd`, kiểm thử | không sửa tệp nào ở cột kia |
| Thêm | `scenes.gd`, `world/field.gd`, mô hình mục 5 | `src/data/view3d/<bài>.json`, `src/view3d/rules/<luật>.gd`, `models/<tên riêng>.gd` |

Một tệp JSON **mỗi trận**, không phải một `view3d_scenes.json` chung: nhiều người sửa chung một tệp là đụng nhau. Nút "3D" hiện khi tệp của trận tồn tại, thay cho danh sách `IN_3D`, nên thêm trận không phải sửa `timeline.gd`.

**Xuất bản:** `export_presets.cfg` đang liệt kê `src/data/*.json, src/data/ui/*.json, src/data/episodes/*.json`. Người làm khung thêm `src/data/view3d/*.json` ở cả ba chỗ, rồi kiểm tra tệp có thật trong `.pck`. Thiếu thì máy mình chạy, trang web thì không.

### 6.2 Mô hình nạp theo tên
`models.gd` bỏ `LIST` kiểu `preload` (nạp hết mã của 38 trận dù chỉ chơi một). Thay bằng:
```gdscript
static func src(id: String) -> GDScript:
	if not _src.has(id):
		_src[id] = load("res://src/view3d/models/%s.gd" % id)
	return _src[id]
```
Thêm mô hình = thêm tệp. Phòng mô hình và kiểm thử liệt kê thư mục bằng `ResourceLoader.list_directory` hoặc một bảng sinh sẵn; **không dùng `DirAccess` trong bản xuất** (mã `.gd` bị đổi tên trong `.pck`).

### 6.3 Tệp của một trận
Mọi khóa đều tùy chọn; thiếu thì dùng mặc định theo `mode.terrain`. Trận chưa có tệp vẫn mở được.

| Khóa | Nghĩa |
|---|---|
| `cast` | loại đơn vị → `"mô hình/kiểu"` hoặc `{"m", "size", "tint", "ride"}`. Loại: `hero`, `light`, `archer`, `heavy`, `shield`, `charger`, `boss`, `hero_ally`, `target`, `ally:<type_id>`. `size` nhân với cỡ tính từ `tex_h`. `ride` = vật cưỡi vẽ dưới chân |
| `ground` | `grass`, `grass2`, `earth`, `road`, `day` (màu ánh sáng), `mist` |
| `water` | `tone`, `deep`, `still` (đầm: ít sóng) |
| `features` | loại địa hình → `{"m", "every", "scale"}` để thay mô hình mặc định; `"none"` để bỏ |
| `props` | vật trang trí: `{"m", "at", "s", "turn", "haze", "extra"}`. `at` là **phần của bản đồ** (0–1), được vượt ra ngoài 0–1; `extra` = bỏ khi hiệu ứng nhẹ |
| `fx` | `rain`, `wind`, `embers` : 0–1, tắt khi giảm chuyển động |
| `note` | đường dẫn phiếu sử của trận |

**Vật trong `props` không bao giờ nằm trên đất đi được trừ khi nó thấp hơn 0,5 m.** Muốn có vật cản thật thì phải có trong địa hình của luật; 3D không thêm vật cản. Kiểm thử bắt lỗi này.

Trận bộ, Chi Lăng:
```json
{
  "note": "docs/research/ep18-3d.md",
  "cast": {
    "light": "soldier_ming/0", "archer": "soldier_ming/1", "heavy": "soldier_ming/2",
    "boss": {"m": "boss_ming/0", "size": 1.1, "ride": "horse/0"},
    "ally:spear": "soldier_lamson/0", "ally:archer": "soldier_lamson/1",
    "hero_ally": "hero_le_loi/0"
  },
  "ground": {"grass": "#6f8a45", "grass2": "#56723a", "earth": "#8a6a43", "day": "#fff1d8", "mist": "#c9d2cc"},
  "features": {
    "rock": {"m": "rock/2", "scale": 1.4},
    "forest": {"m": "tree_light/0"},
    "marsh": {"m": "reeds/1", "every": 60}
  },
  "props": [
    {"m": "hill/1", "at": [0.2, -0.12], "s": 2.2, "haze": 0.35},
    {"m": "hill/1", "at": [0.62, -0.15], "s": 2.8, "haze": 0.45},
    {"m": "hill/0", "at": [1.12, 0.4], "s": 2.0, "haze": 0.3, "extra": true}
  ]
}
```
Trận sông, Rạch Gầm (Xoài Mút):
```json
{
  "note": "docs/research/ep20-3d.md",
  "cast": {
    "light": "light_boat/1", "archer": "siam_boat/0", "heavy": "siam_boat/1", "boss": "siam_ship/0",
    "ally:spear": "light_boat/0", "ally:archer": "light_boat/0", "hero_ally": "hero_nguyen_hue/0"
  },
  "water": {"tone": "#8a7a4c", "deep": "#5f5a3a"},
  "features": {"reeds": {"m": "mangrove/2"}, "sandbar": {"m": "mudbank/0"}},
  "props": [
    {"m": "tree/3", "at": [0.15, -0.06], "s": 1.2},
    {"m": "tree/3", "at": [0.8, 1.05], "s": 0.8, "extra": true},
    {"m": "hut/1", "at": [0.45, -0.05], "turn": 20}
  ]
}
```
Trận hiện đại, Điện Biên Phủ:
```json
{
  "note": "docs/research/ep25-3d.md",
  "cast": {
    "light": "soldier_fort/0", "archer": "soldier_fort/1", "heavy": "soldier_fort/2",
    "boss": {"m": "bunker/0", "size": 1.0},
    "ally:soldier": "soldier_modern/0", "ally:rifleman": "soldier_modern/1"
  },
  "ground": {"grass": "#7f8a55", "grass2": "#6b6f48", "earth": "#9a6b42", "day": "#f4ead6", "mist": "#cfd0c6"},
  "features": {"trench": {"m": "sandbags/0", "every": 90}, "rampart": {"m": "wall/4"}},
  "props": [
    {"m": "hill/0", "at": [0.3, -0.2], "s": 3.0, "haze": 0.5},
    {"m": "hill/0", "at": [0.85, -0.18], "s": 2.6, "haze": 0.45}
  ],
  "fx": {"embers": 0.2}
}
```
Tên mô hình, màu và kiểu trong ba mẫu là **ví dụ định dạng**, chưa tra sử.

### 6.4 Một luật
`src/view3d/rules/<luật>.gd`, chỉ nạp khi `run.rule` có và tệp tồn tại. Không có tệp thì mọi thứ như hiện nay (in phẳng), nên làm dần được.
```gdscript
extends RefCounted
func cast(run) -> Array[String]: return ["flag/0"]          # mô hình cần dựng thêm
func still(run) -> Array: return []                         # đứng yên: cùng dạng land.props()
func step(v, run, delta: float, calm: bool) -> void:        # mỗi khung: ghi vào lô
	for p in run.rule.posts:
		v.put("flag/0", p["p"], 0.0, 1.0, UI.GOLD if p["joined"] else UI.RED)
func marks(c: CanvasItem, run) -> void: pass                # vòng, cung, vạch: THAY mọi móc vẽ của luật trên tấm phủ
func words(run) -> Array: return []                         # [{p, up, text, sub, col, bar}] cho labels.gd
func key(run) -> int: return 0                              # đổi số thì tấm phủ mới vẽ lại
```
Điểm chính: có `marks()` thì tấm phủ **không gọi** `draw_world/spot/near/overlay` của luật nữa. Nhờ vậy **không phải sửa một tệp luật 2D nào**, 2D không thể hỏng, và hai bản không vẽ chồng nhau. `key()` cho phép vẽ lại khi có đổi thay vì mỗi khung (vòng nhấp nháy: chia thời gian thành 20 nấc mỗi giây).

Ba mảnh lặp (mục 3) là hàm sẵn: `v.ring(c, p, r, frac, màu)`, `v.put(...)`, và một mục `words`.

### 6.5 Mép màn hình
`labels.gd` nhận danh sách điểm cần chỉ, `[{p, color, icon}]`, từ `target_watch`, `objectives`, `events`, và bộ nối của luật, rồi tự vẽ bằng `view3d.to_screen`. **Đừng gọi thẳng `draw_edge`:** nó tính theo `run.view_rect()` (1280x720 px của 2D), còn máy quay 3D thấy hẹp hơn. Ở giữa màn hình, `2 · 62 m · tan 19° ≈ 43 m` cao và khoảng 76 m ngang với màn 16:9 **[tính]**, so với 128 m của 2D. `view3d._zoom` lùi thêm tối đa 1,18 lần khi địch ở xa, tức khoảng 90 m. Một thứ "trong khung" theo 2D có thể ngoài khung 3D, và mũi tên sẽ không hiện.

### 6.6 Địa hình
`world/field.gd` đọc `terrain.zones/solids/trees/clumps` một lần, trả danh sách cùng dạng `land.props()`, cộng một lưới dải (đường, sông, hào, lầy) màu đỉnh. Mặc định:

| Loại | Mô hình | Lối rải |
|---|---|---|
| rock / hut / tree | `rock`, `hut`, `tree` | một cho mỗi vật, cỡ từ `r` |
| wall / palisade / rampart | `wall/2`, `wall/0`, `wall/1` | mỗi ~40 px một khúc, khúc cuối co cho khít |
| forest | `tree_light` | theo `trees` |
| reeds, grass | `reeds/0`, `reeds/1` | theo `clumps` |
| stakes | `stake/0` | mỗi 50 px, so le |
| road, river, trench, marsh, sandbar | dải lưới trong một lô | – |

Rải phải dùng `RandomNumberGenerator` riêng gieo bằng `seed` của vật, **không `randf()`**.

### 6.7 Dựng đúng thứ cần
`_cast()` mới = `cast` của tệp trận (chỉ loại có trong các đợt: đọc `mode.waves`, `mode.boss`, mẫu quân ta) + địa hình + bộ nối luật + đạn, vật rơi. Dựng từng mô hình một rồi nhường khung như `_plant()` đang làm. Loại xuất hiện bất ngờ vẫn có `_batch(key)` dựng lúc cần; đếm số lần đó trong kiểm thử, phải bằng 0.

Lưới nhớ sẵn là biến tĩnh: rời trận sang trận khác thì bỏ lưới không dùng ở trận mới, không thì chơi cả hành trình sẽ giữ lưới của 38 trận.

## 7. Ngân sách mỗi trận
| | Trần | Căn cứ |
|---|---|---|
| Khung hình | 60 với 14 địch + quân ta; không dưới 45 với 45 đơn vị, Chrome 1280x720 | `WAVE_ALIVE_CAP` là 14 (nhẹ: 10). Bộ 938 đo 60 và 52–57 |
| Lệnh vẽ, kể cả HUD | 90 | như tờ 18; 938 đo 44–69 |
| Trong đó: lô đứng yên / lô động | 25 / 20 | [đề xuất] |
| Tam giác: lính / tướng / voi | 450 / 800 / 900 | `TRIS` hiện có; voi [đề xuất] |
| Cây rừng nhẹ / khóm lau / khúc tường / đá | 120 / 60 / 80 / 60 | [đề xuất], vì số lượng ở mục 2 |
| Tam giác đứng yên cả trận, chưa nét mực | 60.000 | [đề xuất]; nét mực nhân đôi |
| Mô hình dựng mỗi trận | ≤ 25, ≤ 150 ms | cả bộ 938 đo 74–111 ms |
| Vào trận lần đầu | ≤ 5 giây; lần sau ≤ 1 giây | 938: 3–5 giây, chủ yếu dịch shader |
| Shader mới | 0 | mỗi cái 0,3–1,3 giây |
| Tấm phủ vẽ lại | ≤ 20 lần/giây, 0 khi không đổi | [đề xuất] |

Vì sao cần cây nhẹ: `ep05` có 215 tán. Với `tree` hiện nay (trần 350) là 75.000 tam giác, 150.000 kể cả nét mực, chỉ riêng rừng **[tính]**. Với 120: 26.000 và 52.000. Cây nhẹ nên bỏ luôn nét mực.

Một `MultiMesh` chỉ được xét trong hay ngoài khung như **một khối** ([tài liệu Godot](https://docs.godotengine.org/en/stable/classes/class_multimesh.html)), nên cả rừng được vẽ dù chỉ thấy một góc. Với bản đồ 2240x1260 chấp nhận được. Với `ep21` (1600x4000) thì chia lô đứng yên thành 4 khúc theo chiều dọc, mỗi khúc `custom_aabb` thật, và tính phần lệnh vẽ tăng thêm.

## 8. Thứ tự làm
1. **Khung, phần chơi được:** `field.gd` (đá, tường, rừng, hào, sông), `target_watch`, mũi tên mép, dấu nấp, `squads`, `secrets`. Sau bước này mọi trận bộ chơi đúng dù chưa đẹp.
2. **Khung, chỗ nối:** `scenes.gd`, `models.gd` theo tên, `rules/` cộng ba mảnh lặp, kiểm thử chung, `export_presets.cfg`.
3. **Mô hình chung** mục 5.
4. **Ba trận mẫu**, mỗi loại một: `ep18` (bộ, rừng, sương), `ep20` (sông), `ep25` (hiện đại, luật nặng nhất). Sửa định dạng ở đây, rồi **đóng băng**.
5. **Chia theo thời kỳ, song song:** A 00–02, 04b, 04c; B 03–07; C 08–13; D 14–17b; E 18–19c; F 20–21b; G 22–23b; H 24–25b; I 26–27. `ep17` giao cho người đang làm `ep11`.
6. Đo trên điện thoại thật trước khi bật mặc định.

Kiểm thử chung, chạy vòng qua mọi tệp trận:
- tệp đọc được, mọi mô hình trong đó tồn tại, mọi `type_id` của quân ta và loại địch có mô hình;
- **trận có 3D ra đúng kết quả như không có** (`test_same_battle` hiện chỉ thử `ep11`), cả với `run.rule == null`;
- mỗi `solids` của địa hình có ít nhất một vật được vẽ, và mỗi vật cao trong `props` nằm ngoài chỗ đi được;
- không mô hình nào phải dựng giữa trận.

## 9. Rủi ro
| Rủi ro | Vì sao | Chặn bằng |
|---|---|---|
| Đánh trúng thứ không thấy | luật chặn theo `solids`, 3D vẽ thiếu hoặc lệch cỡ | kiểm thử `solids`, cỡ đáy = `r` |
| Rừng, tường phía nam che mất vua | máy quay nhìn từ nam xuống 43°, không xoay | tường thấp ≤ 3 m; cây quanh vua hạ tán hoặc chấm thưa; viền vua vẽ đè |
| Thấy hẹp hơn 2D | 76–90 m so với 128 m ngang [tính] | mũi tên 3D riêng (6.5); thử trận thủ và bản đồ dọc `ep21`; cân nhắc lùi máy trên trận bộ |
| Luật lệch vì 3D | dùng `randf()` chung, hay ghi vào `run` | `test_same_battle` cho cả 38 |
| Nặng trên điện thoại | chưa ai đo máy thật; tấm phủ vẽ mỗi khung | `key()`, trần mục 7, đo ở bước 6 |
| Dịch shader lâu | Compatibility không biên dịch trước ([tài liệu Godot](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)) | không thêm shader; dải đường, sông dùng `land` và `flat` sẵn có |
| Nhận nhầm phe | áo mỗi thời mỗi khác, có trận hai phe cùng màu đất | vòng chân ta/địch, thử ảnh đen trắng như tờ 18 |
| Sai sử | một bộ `north` dùng cho nhiều đời | phiếu từng trận trước khi dựng; đánh dấu chỗ phỏng đoán |
| Thiên tai hóa thành người | mã mặc định trả về lính | trận thiên tai bắt buộc khai `cast.light/archer/heavy` |
| Đụng tệp | nhiều người đang sửa `view3d.gd`, `models.gd` | bảng 6.1; khung nộp xong mới chia |
| Chạy ở máy, hỏng trên web | JSON mới không được đóng gói | 6.1, mở thử bản xuất |
| Tờ 18 ghi cũ | ghi 50°, 32°, 88 m; mã là 43°, 38°, 62 m (chạm 54 m) | người đang giữ tờ 18 sửa |

## 10. Cần người quyết
1. Trận bộ có lùi máy quay để thấy rộng như 2D không? Đổi lại lính nhỏ đi.
2. Sông trên trận bộ: dải nước phẳng (đề xuất) hay đào lòng thật (đẹp hơn, lệch mặt đi)?
3. Cây che vua: hạ tán hay chấm thưa? Cần xem ảnh thật ở `ep05`, `ep18`.
4. Chưa đủ 38 trận thì để nhãn "thử" và 2D là mặc định, hay bật từng trận khi xong?
5. Trang phục tủ đồ của vua: có cần trong 3D đợt này không?

## Nguồn kỹ thuật đã đọc
- Godot, MultiMesh: https://docs.godotengine.org/en/stable/classes/class_multimesh.html
- Godot, biên dịch pipeline: https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html
- Godot, tối ưu 3D: https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html
- MDN, WebGL best practices: https://developer.mozilla.org/en-US/docs/Web/API/WebGL_API/WebGL_best_practices
