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
Chốt tạm ở mục 11.0.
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

---

## 11. Kế hoạch dựng (gộp bốn tờ khảo sát)
Chỗ nào khác mục 3, 5, 6.3, 8 và 10 thì theo mục này. Phiếu sử: **CĐ** = `docs/research/3d-co-dai.md` (00–08), **TĐ** = `3d-trung-dai.md` (10–19b), **HĐ** = `3d-can-hien-dai.md` (19c–27), `938-3d.md` (11). Người dựng đọc phiếu của trận mình rồi mới làm; bảng dưới chỉ chia việc, không thay phiếu. Trần tam giác và mốc giờ là **đề xuất, chưa đo**.

Chia người: **K1, K2** (khung), **M1–M6** (mô hình), **T1–T6** (trận). M và T chạy song song; nếu phải dùng chung người thì bộ nối luật viết sau lượt 1 của M.

### 11.0 Chốt tạm để không ai phải chờ
Người điều phối đổi được; chưa đổi thì làm theo.

| Chỗ vướng | Làm |
|---|---|
| Cỡ người trên bộ | một hàm `Scenes.tall(u)`: nhẹ ~5 m, nặng ~7,5 m, tướng là người ~10 m. Hổ, sóng, giông, đồn giữ cỡ 2D. Thanh máu, ngắm, lúc ngã dùng chung hàm đó. Vòng chân vẫn đúng `radius` |
| Máy quay trận bộ | lùi từ 62 lên ~76 m, rồi xem ảnh; lính nhỏ quá thì bớt |
| Sông trên trận bộ | dải nước phẳng, không đào |
| Cây che người chơi | tán quanh vua bỏ bớt điểm vẽ (chấm thưa) trong `toon`, không trong suốt |
| Người chơi | `hero_young` ở **mọi trận trừ 11**. `hero.gd` là Ngô Quyền (HĐ ghi "DÙNG LẠI `hero`" là hiểu hình 2D). Không bao giờ cầm súng |
| Cướp (04b 04c 08 14 19 19b 19c 21b) | một bộ `bandit`, gươm **thẳng** bản rộng; HĐ ghi đao cong: bỏ. Không mang dấu của dân tộc hay triều đại nào |
| Voi | chỉ 05 (ảnh hiện, kèm chữ truyền thuyết), 17b, 21. **Không** ở 04, 20; 18 giữ không voi theo `army_types.json`, Toàn thư chép năm voi: hỏi giáo viên |
| Địch ở 00 / 01 | thú / loài nước cưỡi sóng. 23, 23b, 24, 25b, 26, 26b, 27: gió, mưa, đá, sâu, sóng; **không có lính**. 19c: lính là cướp, tướng là hổ |
| 04b | khung thế kỷ VII–X (có tháp gạch) |
| 13 / 15 | doi cát ngập 0,2 m / lũy thấp 1,2 m có khe trên bãi ngập; không đổi luật |
| 17 | chỉ sửa cảnh: bên phải là sông và rừng, biển ở phía trái xa; không lật trận |
| 17b | sân và lũy theo Đa Bang; đá thấp dưới 0,8 m; cổng đá chỉ ở hậu cảnh |
| 19b, đồi A1 (25) | hàm `lift(p)` nâng người **khi vẽ**; nếu vòng báo lệch thì hạ lũy, gò xuống dưới 0,5 m |
| 22 | luật đang bỏ ba tuyến hào (trận nước). 3D vẽ **xuồng đổ bộ** trên nước nông, **không vẽ hào như chỗ nấp**; sửa luật 2D là việc riêng |
| Quốc kỳ | chỉ 24, sao 1945 mập. 22 tàu không cờ; 24b, 25 đồn cờ nheo xám trơn; nơi khác cờ trơn không chữ |
| Người thật thế kỷ 20 | không dựng. Lễ đài Ba Đình để trống |
| Áo trong tủ đồ | chưa có trong 3D đợt này |
| Mặc định 2D hay 3D | trận đạt mức A (11.4) mới hiện nút 3D; 2D luôn còn chọn được. Lấy 3D làm mặc định hay không: người điều phối quyết |

Kết thúc của tướng, khóa `end` trong tệp trận:

| `end` | Trận |
|---|---|
| `flee` (quay lưng, lui) | 00, 04, 05, 15, 17b, 19c, 20, 21, 22, 23a |
| `caught` (bị bắt sống) | 17 |
| `wreck` (thuyền gãy như 938) | 06, 11, 13 |
| `calm` (tan, hạ, mờ đi; cũng cho tướng mà sử chép là **chết**: quỳ hàng thì sai sử) | 01, 07, 10, 16, 18, 23, 23b, 24, 25b, 26, 26b, 27 |
| `silent` (đồn im, khói, hạ cờ) | 24b, 25 |
| `yield` (buông vũ khí, quỳ, mờ dần; mặc định) | 02, 03, 04b, 04c, 08, 12, 14, 19, 19b, 21b |

Không máu, không xác nằm lại, không chém. Lính là người ở 22, 23a, 24b, 25: lùi hoặc mờ như khói, không dùng động tác ngã.

### 11.1 Thư viện chung: 54 tệp mới, 6 nhóm
Mỗi tệp `src/view3d/models/<tên>.gd`, chỉ một nhóm được sửa. Bộ đồ nghề riêng: M2 `era_kit.gd` (mũ, giáp), M3 `modern_kit.gd` và `beast_kit.gd`, M4 `build_kit.gd`, M5 `hazard_kit.gd`; `figure_kit`, `troop_kit`, `ship_kit`, `mesh_kit` không ai sửa, thiếu gì thì viết trong bộ của mình. Số sau dấu `/` là kiểu, **đóng băng ở bước 0**.

**M1 – Phe ta (6 tệp)**

| Tệp | Kiểu | Trần | Trận |
|---|---|---|---|
| `hero_young` | 0 cung, 1 giáo, 2 chèo (cùng thứ tự `hero`) | 700 | 37 trận, trừ 11 |
| `soldier_lac` | khố: 0 giáo–khiên, 1 nỏ; áo chui đầu: 2 giáo, 3 nỏ, 4 sào | 450 | 00–06 (trừ 04b, 04c) |
| `soldier_cham` | giáp mây: 0 giáo–khiên, 1 nỏ; dân cảng Óc Eo: 2 giáo, 3 cung | 450 | 04b; 04c |
| `soldier_dai` | mũ da bốn cạnh 0 giáo, 1 cung (10 12–15 17b); Trần 2 lao, 3 nỏ (16 17); Lam Sơn 4 giáo, 5 cung, 6 ngồi nấp (18); nón son 7 giáo, 8 cung (19); Tây Sơn khăn đỏ 9 giáo, 10 cung (20 21); Nguyễn áo đỏ 11 giáo, 12 cung (21b 22); Yên Thế 13 giáo, 14 súng (23a) | 450 | 10, 12–19, 20–23a |
| `villager` | 0 nam, 1 nữ, 2 trẻ, 3 gánh, 4 gậy, 5 cung, 6 học trò | 350 | dân cần cứu 00–19b; quân ta 19b 19c |
| `hero_friend` | 0 Trưng Trắc, 1 Bà Triệu, 2 Triệu Quang Phục, 3 Phùng Hưng, 4 Đinh Bộ Lĩnh, 5 Lê Hoàn, 6 Lý Thường Kiệt, 7 Phạm Ngũ Lão, 8 Trần Hưng Đạo, 9 Hồ Nguyên Trừng, 10 Lê Lợi, 11 Nguyễn Huệ, 12 Nguyễn Tri Phương | 800 | 04–07 12 13 15–18 20–22; làm sau cùng |

**M2 – Địch tới 1789 và tướng (8 tệp)**

| Tệp | Kiểu | Trần | Trận |
|---|---|---|---|
| `soldier_north` | mỗi đời 3 kiểu (nhẹ, nỏ, nặng): 0–2 Nam Việt, 3–5 Hán, 6–8 Ngô, 9–11 Lương | 450, nặng 550 | 02 03; 04; 05; 06 |
| `soldier_lord` | lính sứ quân, người Việt, áo nâu đồng bộ: 0 nhẹ, 1 cung, 2 nặng | 450 | 12 |
| `soldier_song` | 0 giáo, 1 nỏ, 2 giáp lá + khiên | 450 / 550 | 13 15 |
| `soldier_yuan` | 0 giáo, 1 cung, 2 giáp lá | 450 / 550 | 16 17 |
| `soldier_ming` | 0 giáo, 1 cung, 2 giáp lá + khiên | 450 / 550 | 17b 18 |
| `soldier_qing` | 0 đao, 1 cung, 2 khiên mây | 450 / 550 | 21 |
| `bandit` | 0 nhẹ, 1 cung, 2 nặng, 3 thủ lĩnh | 450, thủ lĩnh 900 | 04b 04c 08 14 19 19b 19c 21b |
| `general` | 0 Nam Việt (02), 1 tiên phong (03), 2 Tô Định, 3 Lục Dận, 4 Dương Sàn, 5 Cao Chính Bình, 6 Trần Bảo, 7 Đỗ Cảnh Thạc, 8 Hầu Nhân Bảo, 9 Quách Quỳ, 10 Toa Đô, 11 Ô Mã Nhi, 12 Trương Phụ, 13 Liễu Thăng, 14 Tôn Sĩ Nghị, 15 Chiêu Tăng | 1.000 | 02–07 10 12 13 15–18 20 21 |

Lính Đường (07) và Nam Hán (10): `soldier_han`, `officer_han` có sẵn. Không cánh chuồn, không ô rồng cho Tô Định, Cao Chính Bình; không đại đao cong trước ep10.

**M3 – Người hiện đại và thú (7 tệp)**

| Tệp | Kiểu | Trần | Trận |
|---|---|---|---|
| `soldier_west` | 1858: 0–2; 1909: 3 lính bản xứ nón dẹt, 4 súng, 5 nặng; 1950: 6–8; 1954: 9–11; 12 chỉ huy càn quét (boss 23a) | 500, boss 900 | 22 23a 24b 25 |
| `soldier_vm` | 1950: 0 xung phong, 1 súng trường; 1954: 2, 3; 4 cầm xẻng | 500 | 24b 25 |
| `people_new` | 0 nam nón lá, 1 nữ, 2 đèn lồng, 3 mo tre, 4 ngồi, 5 học trò/áo dài, 6 xẻng, 7 ném bao đất, 8 gùi, 9 gùi có lá, 10 phu trạm | 400 | 19c 21b 22 23 23b 24 24b 25 25b 26 26b 27 |
| `elephant` | 0 không bành (05), 1 nhà Hồ, 2 Tây Sơn khăn đỏ | 900 | 05 17b 21 |
| `horse` | 0 ngựa không, 1 có người cưỡi, 2 thồ | 600 | 16 17b 18 21b |
| `tiger` | 0 | 800 | 00 19c |
| `beast` | 0 lợn rừng, 1 bò tót, 2 trâu | 500 | 00; 26b |

**M4 – Nhà, lũy, đồn (10 tệp)**

| Tệp | Kiểu | Trần | Trận |
|---|---|---|---|
| `wall` | khúc 4 m: 0 rào cọc, 1 lũy đất, 2 lũy có cọc, 3 gạch xám, 4 gạch đỏ, 5 đá thấp 0,7 m, 6 rào tre làng, 7 tường đất lỗ châu mai | 80–120 | 0: 00 01 02 04 04c 08 10 12 14 17b 19 19c 21; 1, 2: 02 07 08 12 15 17b 19b 21 25; 3: 14; 4: 19; 5: 17b; 6: 19c 21 23 23b 24 26 26b; 7: 23a |
| `gate` | 0 tre, 1 gỗ mái tranh, 2 Đại La gạch chân lầu gỗ, 3 gạch 1 vòm, 4 đá 3 vòm, 5 gạch 5 vòm lầu thấp, 6 cửa Thăng Long 1789; cánh lũy 7 chắc, 8 nứt, 9 đổ | 250; 2–6: 1.200 | 04c; 02 04 08 10; 07 08; 14; 17b; 19; 21; 19b |
| `hut` | 0 tranh sát đất, 1 sàn Đông Sơn, 2 sàn Óc Eo, 3 ngói thấp, 4 nhà trạm, 5 lán rừng, 6 sàn bờ kênh | 350–500 | 04 08 12 14 16 17b 19b–21 22–23b 24 26 26b; 00–02; 04c; 10 14 19; 21b; 23a 25b; 27 |
| `tent` | 0 sứ giả, 1 trại địch, 2 trại cháy | 250 | 03; 06 15 21 |
| `tower` | 0 chòi tranh, 1 chòi gỗ có cờ | 250 | 20 21 21b; 12 19b |
| `granary` | 0 đầy, 1 dỡ dở, 2 trống, 3 bị cướp; 4 kho nhỏ Đông Sơn | 350 | 16; 00 |
| `hall` | 0 đình làng, 1 tháp Chăm xa | 700 | 23b 24 26b; 04b |
| `fort` | 0 đồn Đông Khê, 1 đồn A1, 2 gò cây trụi | 900 | 24b; 25 |
| `trench` | 0 bờ hào + bao cát, 1 đoạn chưa đào | 120 | 23a 25 |
| `bridge` | 0 ván nhỏ; cầu gỗ 1 lành, 2 hỏng, 3 gãy | 500 | 25; 26 |

**M5 – Thiên tai và đồ vật (13 tệp)**

| Tệp | Kiểu | Trần | Trận |
|---|---|---|---|
| `storm` | boss: 0 giông đêm, 1 mưa giông, 2 lốc, 3 bão | 900 | 23; 23b; 24; 27 |
| `gust` | 0 xoáy lá, 1 cụm mưa, 2 mây thấp, 3 sóng ngắn, 4 sóng lũ | 300 | 23 23b 24 25b(1) 26b(0) 27 |
| `slide` | boss 0 lở núi; 1 đá lăn, 2 đá văng, 3 khối đất | 900 / 200 | 26; 25b (1, 3) |
| `flood` | boss 0 Thủy Tinh trong sóng, 1 lũ cuốn gỗ | 1.000 | 01; 25b |
| `water_folk` | 0 cá chép, 1 rùa, 2 cá sấu, đều trên sóng | 400 | 01 |
| `pest` | 0 rầy, 1 bọ cánh, 2 sâu béo, 3 boss đàn sâu | 250 / 1.200 | 26b |
| `flag` | vải trắng để nhuộm: 0 đuôi nheo, 1 vuông nhỏ (sĩ quan), 2 cờ trắng, 3 cờ cuộn, 4 trại cờ bệ gỗ (vật giữ), 5 đỏ sao 1945 | 80, bệ 400 | 02 04 07 08 10 12–14 16–19b 21 21b 23a 26 và `squads`, `army`; 5 chỉ 24 |
| `gun` | 0 nỏ lớn, 1 súng đồng nhà Hồ trên giá gỗ, 2 thần công bờ, 3 máy bắn đá kéo dây | 500 | 02; 17b; 20 22; 15 |
| `lamp` | 0 đèn lồng cọc, 1 bếp lửa, 2 bàn đèn lớp học | 400 | 23 23b 24 |
| `field` | 10 x 7 m: 0 hoang, 1 khô, 2 xanh, 3 chín | 200 | 00 16 19b 19c 21 26b 27 |
| `cart` | 0 xe bò lương, 1 bè lương, 2 xe đạp thồ | 400 | sự kiện mọi trận; 07 16 18; 25 |
| `goods` | 0 bao, 1 chum sọt, 2 gỗ trầm ngà, 3 quầy chợ, 4 bao cát | 150 | 03 04b 04c 06–08 14 16 18 19 24b 25 25b 26 27 |
| `log` | 0 ba khúc gỗ chắn, 1 đống đá, 2 cột bảng (chữ do `labels`) | 150 | 13 21 24b 25b 26; 21b 24 |

**M6 – Cây đá và thuyền (10 tệp, thêm kiểu cho 5 tệp cũ)**

| Tệp | Kiểu | Trần | Trận |
|---|---|---|---|
| `rock` | 0–2 tảng, 3 gò rơm (16), 4 vách đá vôi xa | 60; 4: 300 | mọi trận bộ; 4: 12 18 24b 25 25b |
| `tree_light` | 0 rừng lá, 1 rừng tre, 2 cây trụi; không nét mực | 120 | trận có `trees` |
| `reeds` | 0 lau, 1 cỏ cao, 2 cỏ lầy | 60 | trận có `clumps`, lầy |
| `tree` + | 3 đa, 4 chuối, 5 cọ/thốt nốt, 6 dừa nước | 350 | 03 04 04b 04c 05 19 19b 20 23 27 |
| `sampan` | 0 độc mộc, 1 xuồng ba lá, 2 ghe mui, 3 xuồng cứu hộ, 4 xuồng đổ bộ 1858 | 600; 3, 4: 1.500 | 01 06; 14 19 19c 20 22 27 |
| `raft` | Tống: 0 giáo, 1 nỏ, 2 bè lớn giáp, 3 bè chỉ huy | 1.800 | 15 |
| `junk` | Nguyên: 0 thuyền lớn, 1 chỉ huy | 2.400 | 17 |
| `trade_ship` | 0 buôn Đông Nam Á, 1 Phù Nam đầu cá, 2 thuyền vua 1010 | 1.500 | 04b; 04c; 14 |
| `siam_boat` | 0 thon, 1 súng mũi, 2 lớn, 3 soái thuyền | 2.000 | 20 |
| `steam_ship` | 0 tàu hơi nước, 1 soái hạm 3 cột | 2.400 | 22 |
| `jetty` | 0 bến gỗ, 1 miệng rạch có lau | 300 | 04b 14 16; 20 |
| `small_ship` +, `big_ship` +, `light_boat` +, `stake` + | đổi quân và cờ: Lương (06), Tống (13), Nguyên (17, chỉ thuyền nhỏ); `light_boat`: lính Lạc, mũ da, **Trần đuôi xòe**, Tây Sơn; `stake`: phủ cỏ (17), chông thấp (02 17b 21 22) | như cũ | **chỉ làm khi người giữ 938 đã nộp**; chỉ thêm kiểu ở cuối |

Trận nước 15: thuyền ta dùng `light_boat` kiểu mũ da. Trận 22: thuyền ta là `sampan/1`.

### 11.2 Khung: hai người, làm trước
**K1 – nền và chuyển động.** Giữ `world/*`, `ground_canvas.gd`, `fx3d.gd`, `shaders/*`.
1. `world/field.gd`: đọc `terrain.zones/solids/trees/clumps` → đá, tường, nhà, rừng, lau, cọc; một lưới dải cho đường, sông, hào, lầy, cồn. Nhận `features` để thay mô hình.
2. Màu đất, nước, `day`, `mist` theo tệp trận; cảnh sông không cố định "biển bên phải" (17), mực nước đặt được từ luật (01, 04c), đêm–ngày (06).
3. Vòng sương quanh vua; tán thưa quanh vua; `lift(p)`.
4. Trong `toon`: thế "bốn chân" (chân đi chéo cặp, không gập khuỷu) cho thú, thưa chấm dần khi `yield`, `calm` và lính thế kỷ 20 rút. Không thêm shader.
5. `fx3d`: mưa, gió, khói, lửa, đạn nổ, lấp lánh của `secrets`. Đạn thêm trong `projectile`: 4 đạn, 5 bao cát, 6 đốm sáng.

**K2 – chỗ nối.** Giữ `view3d.gd`, `models.gd`, `batch.gd`, `labels.gd`, `timeline.gd`, `dev_stage.gd`, `model_room.gd`, `export_presets.cfg`, kiểm thử.
1. `models.gd` nạp theo tên; mô hình thiếu thì vẽ cục xám đúng cỡ và báo lỗi, **không** rơi về lính Hán.
2. `scenes.gd` đọc `src/data/view3d/<bài>.json`, khóa mục 6.3 cộng `as` (`person`, `boat`, `beast`, `cloud`, `fort`: cách đặt, lắc, đổ bóng), `boat` (thuyền dưới người chơi), `shot` (đạn theo loại quân), `end`. Hiện `_boat` luôn đặt `boss/0` và `hero` lên thuyền: thay bằng `cast`.
3. Bộ nối luật mục 6.4, tra theo **`mode.rule`** chứ không theo `run.rule`, vì `line` (15) nằm trong `run.gd`. Ba mảnh sẵn: vòng, nhãn, cờ đổi màu.
4. `labels`: máu và mũi tên của vật giữ, mũi tên mép, dấu nấp, thanh bắt sống, chữ của luật. Cờ sĩ quan, cờ trắng, cờ quân ta; xe, bè, dân cần cứu.
5. Tạo sẵn **đủ 38 tệp trận** bằng tên mô hình ở 11.1, rồi giao hẳn cho T. Kiểm thử lặp qua 38 tệp (mục 8), cả `run.rule == null`.

K1 trả cho K2: `props()`, `step()`, `lift(p)`. Hai bên chốt ba hàm này trước khi viết.

### 11.3 38 trận, 6 nhóm
T giữ tệp trận, bộ nối luật và mô hình riêng của mình. "Còn lại" = sau khi có thư viện và khung.

**T1 – Cổ, trên bộ (7).** Trận mở đường: **08**.

| Trận | Còn lại |
|---|---|
| 08 | chỉ tệp trận; sân đất nện trong lũy, lầu xa. Giếng, lò gốm nếu dư giờ |
| 00 | `mua_gat`: số khóm lúa theo `grain`; vật giữ là kho thóc |
| 02 | `co_loa`: nỏ xoay, tên bay; riêng `arrow_store`; ba vòng lũy đất, không ngói đỏ |
| 03 | `trieu_da`: lều sứ, cờ gió theo độ căng; sương |
| 04 | `tap_hop`: cờ cuộn → bung; đồn rào cọc; nam nữ lẫn lộn |
| 05 | `ba_trieu`: voi vàng mờ khi lướt, chữ "(truyền thuyết)"; rừng rậm, sương |
| 07 | `mai_thuc_loan`: xe lương, năm chốt vây, cổng. Trận của Phùng Hưng |

**T2 – Sông nước (7).** Mở đường: **20**.

| Trận | Còn lại |
|---|---|
| 11 | người đang làm 938 giữ; T2 chỉ kiểm lại sau khi khung đổi |
| 17 | tệp trận trên cảnh 11: xuân ấm, hướng sông ngược, cọc phủ cỏ, không mũ sắt to, bắt sống |
| 13 | `le_hoan`: doi cát ngập, gỗ chắn, cọc thưa; mưa phùn |
| 15 | `line`: lũy có khe, độ hỏng theo `line_hp`; lều Tống bờ bắc, cầu phao cháy |
| 06 | `da_trach`: đảo lau không khói, trại cháy, đêm–ngày |
| 01 | `hong_bang`: mép lũ chạy, riêng `mound` cao dần, rào tre; chữ "Truyền thuyết" |
| 20 | `rach_gam`: hai miệng rạch, chòi, thuyền phục, lửa; không voi, không ghi chú triều |

**T3 – Làng, bến, cướp (7).** Mở đường: **19**.

| Trận | Còn lại |
|---|---|
| 19 | chỉ tệp trận; riêng `stele` (bia trên rùa, không chữ, không đánh hỏng), đặt ở rìa |
| 14 | `doi_do`: riêng cọc đo; thuyền vua không có vua; cướp nâu, vàng chỉ ở khăn |
| 19b | `luy_thay`: lũy leo được, ba cổng 3 mức; không dấu Trịnh hay Nguyễn |
| 19c | `khai_hoang`: hoang → xanh; có nhà và ruộng cũ sẵn; không người Chăm, Khmer bên địch |
| 21b | `tram_dich`: ba nhà trạm, cờ trơn, ngựa buộc |
| 04b | `cang_buon`: hai vũng nước nông, thuyền cập bến; không đánh quanh tháp |
| 04c | `nuoc_oceo`: nước lên 0,7 m, nền sân vẫn ló, kênh thẳng |

**T4 – Trận bộ lớn 931–1789 (6).** Mở đường: **18**.

| Trận | Còn lại |
|---|---|
| 18 | `chi_lang`: đoàn quân trên đường, lính nấp rồi bung, bãi lầy, vách đá phía bắc |
| 10 | `dai_la`: ba cổng đổi cờ; nhà ngói chỉ ở rìa bắc; không tháp chùa |
| 12 | `dep_loan`: riêng `camp`, rào thấp 0,8 m, thu phục thì ngồi nghỉ; hai bên đều người Việt, tách bằng khăn đỏ và vòng chân |
| 16 | `thanh_da`: kho 4 trạng thái; đá thành gò rơm |
| 17b | `tay_do`: bốn súng nguội/nạp/bắn, đá thấp, voi |
| 21 | `than_toc`: ba đồn, cửa thành, riêng `plank_shield`; lô đứng yên chia 4 khúc; rạng sáng |

**T5 – Chiến tranh 1858–1973 (5).** Mở đường: **25**.

| Trận | Còn lại |
|---|---|
| 25 | `vay_lan`: hào dài theo `dug`, cầu ván, xẻng, vòng pháo, gò A1; không ghi giờ cắm cờ |
| 24b | `duong_so_4`: hai chốt gỗ, đồn, núi đá vôi |
| 22 | `ven_bien`: dải biển, tàu nhả khói, cột đất nổ; Sơn Trà xa |
| 23a | `yen_the`: hào dài dần, rừng ẩn |
| 25b | `truong_son`: đá, vũng, riêng `crater`; người gùi; rừng thưa quanh đường; không máy bay, bom |

**T6 – Thiên tai và dựng xây 1885–2007 (6).** Mở đường: **23**.

| Trận | Còn lại |
|---|---|
| 23 | chỉ tệp trận; đèn là vật giữ, quầng sáng nhạt theo máu |
| 23b | `nghe_tinh`: dân đi về ngồi quanh lửa, lửa theo máu; không biểu tượng đảng |
| 24 | `tong_khoi_nghia`: bốn cờ lên dần; riêng `stage` để trống |
| 26 | `tien_nhanh`: đoàn người, cầu ba mức; không lính, không xe tăng |
| 26b | `khoan_ruong`: ruộng đổi màu, sâu ngộ nghĩnh; riêng `haystack` có bù nhìn |
| 27 | chỉ tệp trận; riêng `market_stilt`; không `big_ship`, `small_ship` |

### 11.4 Thứ tự và mốc
Đồng hồ máy lúc viết: **00:50, 02/01/2027**; hạn **07:30**. Mốc lùi từ hạn, không phải ước lượng đo được.

| Trước | Xong gì |
|---|---|
| 01:30 | **Bước 0, hợp đồng:** M nộp mọi tệp ở dạng khối thô đúng tên, `SIZE`, `TRIS`, `VARIANTS`; K2 nộp nạp theo tên và 38 tệp trận. Từ đây không đổi số kiểu |
| 02:45 | K: địa hình thấy được, cỡ người, máu vật giữ, mũi tên mép. M: lượt 1 (dưới). T viết bộ nối luật dựa trên 6.4 |
| 03:15 | Sáu trận mở đường chạy được; sửa định dạng lần cuối rồi **đóng băng** |
| 04:30 | M: lượt 2, hết thư viện trừ `hero_friend` |
| 05:45 | **38 trận đạt mức A** |
| 06:45 | mức B cho trận nào kịp; `hero_friend` |
| 06:45–07:30 | chỉ sửa lỗi: cả bộ kiểm thử, xuất bản, soát `.pck` có `src/data/view3d/*.json`, chụp 38 ảnh, đo 05, 18, 21, 25 và trận đông thuyền |

- **Lượt 1** (đủ mọi trận nhìn đúng thời): `hero_young`, `soldier_lac`, `soldier_dai`; `bandit`, `general`, `soldier_north`; `soldier_west`, `soldier_vm`, `people_new`; `wall`, `hut`, `gate` 0–2, `fort`; `storm`, `gust`, `slide`, `flood`, `flag`; `rock`, `tree_light`, `reeds`, `sampan`, `siam_boat`.
- **Lượt 2:** phần còn lại; ưu tiên thứ là **địch hoặc tướng** (`water_folk`, `pest`, `tiger`, `beast`, `raft`, `junk`, `steam_ship`, lính Tống–Nguyên–Minh–Thanh), rồi vật của luật, rồi trang trí.

**Mức A (bắt buộc):** quân ta, địch, tướng, vật giữ đúng thứ và đúng thời; mọi vật cản thấy được; vòng báo và mục tiêu đọc được (hình luật còn nằm phẳng vẫn đạt); không sai ở "Tránh" của phiếu; kết quả trận giống 2D; ảnh đen trắng tách được hai phe. **Mức B:** có bộ nối luật, vật riêng, trời và đất theo mùa. 01, 04c, 22 và 25 nên có bộ nối ngay ở mức A, vì hình phẳng khó nói được nước dâng, tàu bắn và hào.

**Thiếu giờ thì bỏ theo thứ tự này:**
1. xe tải 25b, cảng 27, giếng 08, chợ, trâu, cò, bia, học trò; `trade_ship/1`, `/2`; `gun/3`.
2. `hero_friend`: dùng lính cùng thời, to hơn một chút, kèm tên.
3. `horse`; Liễu Thăng đi bộ.
4. nhiều mức hỏng của cổng, cầu, kho: đổi màu cờ thay.
5. bộ nối của 03, 04, 10, 12, 14, 21b, 23a, 24b, 26b: giữ hình phẳng.
6. `lift(p)`: hạ lũy 19b, gò A1 dưới 0,5 m.
7. kiểu bắn xa và nặng của một đời: dùng thân kiểu nhẹ cùng đời, đổi cỡ và vũ khí.

**Không được bỏ:** đá, tường, nhà chặn phải thấy được; thiên tai không thành lính; không mượn lính khác đời; cờ đúng bảng trên; kiểm thử 38 trận. Trận nào tới 06:45 chưa đạt mức A thì **ẩn nút 3D của trận đó** và báo lại, không để bản sai sử.

Làm chung một cây thư mục: mỗi người chỉ `git commit -- <tệp của mình>`; không `git add -A`; không hai bản xuất web cùng lúc vào một thư mục (`SHOT3D_BASE`). Tệp của người giữ 938 (`view3d.gd`, `models.gd`, `world/*`, shader) đang có sửa chưa nộp: **K1, K2 chỉ bắt đầu trên bản họ đã nộp**, nếu họ chậm thì viết `field.gd`, `scenes.gd`, bộ nối trước.

### 11.5 Còn hỏi giáo viên
Voi ở 18; người cầm đầu cuộc vây Tống Bình (Toàn thư: Phùng Hưng, Thông giám: Đỗ Anh Hàn); phù hiệu Tôn Sĩ Nghị vuông hay tròn (3D tạm **bỏ phù hiệu**); độ mập sao 1945; khung thời gian 04b. Áo lính Xiêm 1785, quân 1858, lính Tống là phỏng đoán: ghi chú thích đầu tệp mô hình, không viết thành chữ cho học sinh.
