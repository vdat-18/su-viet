# 18. Bản 3D của trận đánh

Luật chơi vẫn là 2D. `src/game/run.gd` tính mọi thứ bằng `Vector2` như cũ; `src/view3d/` chỉ **đọc** kết quả rồi dựng hình. Không có cờ `view: "3d"` thì không một tệp nào ở đây được nạp vào trận. Trận đầu tiên có 3D là Bạch Đằng 938 (`ep11_bachdang938`).

Tư liệu và phiếu dựng từng mô hình (nguồn sử, cỡ, màu): `docs/research/938-3d.md`. Đọc phiếu trước khi dựng.

## Mở bản 3D
| Cách | Ở đâu |
|---|---|
| Nút "Bản 3D (thử)" trên thẻ Bạch Đằng 938 (Dòng thời gian), cả khi thẻ còn khóa | mọi bản |
| `play/?3d=1` | trang thật lẫn localhost |
| `Fx.goto("run", {"episode": "ep11_bachdang938", "view": "3d"})` | trong mã |
| `?args=--scene=run,--ep=ep11_bachdang938,--nobrief,--view=3d` | chỉ localhost |

Thêm trận khác: thêm mã bài vào `IN_3D` trong `src/ui/timeline.gd`, rồi xem trận đó (trận trên bộ và sông lớn đã mở được trong kiểm thử, nhưng chưa ai chỉnh hình).

## Trục và đơn vị
- 1 đơn vị = 1 mét = 10 px của trận (`Coords.M = 0.1`). Trận `(x, y)` thành `(x*0.1, cao, y*0.1)`: Đông là +X, Nam là +Z, lên là +Y.
- Mô hình **nhìn về -Z**, bên trái là -X. `y = 0` là mặt đất, hoặc mớn nước của thuyền. Riêng cọc: `y = 0` là mực nước ở `STAKE_LINE`; mũi cọc cao hơn 1,05 m (`stake.TIP`) nên ló ra từ triều 0,66, trước lúc thuyền lớn bắt đầu mắc (đo: 0,61).
- Hướng `h` của trận (`Vector2.from_angle(h)`) đổi sang góc quay bằng `Coords.yaw(h)`.
- Mực nước = `(tide - STAKE_LINE) * 4` m. Cọc và đất đứng yên, chỉ nước lên xuống.
- Máy quay nghiêng 50°, góc mở 32°, cách 88 m (màn hình cảm ứng 76 m). Mọi phép đổi giữa trận và màn hình chỉ nằm ở `coords.gd`.

## Các tệp
| Tệp | Việc |
|---|---|
| `view3d.gd` | máy quay, mỗi khung đọc `run` rồi ghi từng đơn vị vào lô của nó; thuyền chìm; chuột trỏ vào đâu (`aim_at`) |
| `coords.gd` | phép đổi toạ độ, hàm tĩnh |
| `batch.gd` | một `MultiMesh` = một lệnh vẽ: `begin()`, `add(xform, màu, custom)`, `flush()` |
| `mesh_kit.gd` | dựng lưới low-poly bằng mã, tự thêm nét mực |
| `figure_kit.gd` | một người: `person(k, look)`, `held(k, "spear")` |
| `troop_kit.gd` | tay chân, đầu, vũ khí của lính thường hai phe (rẻ hơn `figure_kit`, cùng khớp) |
| `troop_poses.gd` | bảng thế đứng, lấy đà, ra đòn của gươm, cung, giáo, nỏ; đổi số ở đây, không phải trong shader |
| `models.gd` | danh sách `LIST`, `mesh(tên, kiểu)` có nhớ sẵn |
| `models/*.gd` | mỗi mô hình một tệp |
| `world/land.gd` | hai bờ, chiều cao đất; `props()` = cây, nhà, núi đứng ở đâu (cờ cuối = bỏ khi "hiệu ứng nhẹ"); `step()` = người trên bờ, cò bay, màu theo giờ (sáng, trưa, vàng lúc triều rút: uniform `day` của ba shader) |
| `models/sky.gd` | trời, mặt trời, mây cuối sông: chỉ thấy lúc mở màn |
| `world/water.gd` | mặt nước và mực nước; `race` sức nước chảy (âm = rút ra biển), `wet` bờ còn ướt tới đâu. Một lưới hai lớp: mặt sông, và lớp da bùn ướt trên bờ |
| `ground_canvas.gd` | vẽ các dấu cảnh báo 2D có sẵn (`draw_ground`) lên một tấm phủ sát mặt nước |
| `labels.gd` | lớp 2D dưới HUD: thanh máu, số sát thương, tên, mũi tên chỉ địch ngoài màn hình |
| `fx3d.gd` | nước bắn, gỗ vụn, vệt nước, vòng sóng; nhận dấu đánh từ `hit_fx.gd` |
| `model_room.gd`, `dev_stage.gd` | để xem và để đo |
| `shaders/` | `toon` (mọi mô hình), `flat` (bóng, vòng, vệt), `decal`, `water`, `land` |

### Giao diện của một mô hình
```gdscript
extends RefCounted
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(2.6, 4.2, 7.6)   # rộng, cao, dài (m) của thân, không kể mái chèo, vũ khí, người; kiểm thử chỉ soát chiều dài (tối đa 1,3 lần)
const TRIS := 2600                     # trần số tam giác, không kể nét mực; kiểm thử sẽ chặn
const VARIANTS := 2
static func build(k: MeshKit, variant := 0) -> void:
```
**Giữ nguyên** tên tệp, bốn cái tên trên, ý nghĩa của từng `variant`, và các điểm gắn: `light_boat.HERO_AT`, `light_boat.oar()`, `big_ship.BOSS_AT`, `big_ship.SIZE_FLAG`. Được phép sửa giá trị điểm gắn khi sàn thuyền đổi. Không dùng số ngẫu nhiên toàn cục (`randf`): nó làm đổi trận đánh. Cần ngẫu nhiên thì tạo `RandomNumberGenerator` có hạt giống.

### `MeshKit`
- Trạng thái: `tone` màu, `line` độ dày nét mực (0 = không có), `xf` phép đặt cho mọi hình vẽ sau đó.
- Hình: `box`, `beam`, `cylinder`, `cone`, `ball`, `lathe`, `tube`, `loft`, `hull(stations, deck)`, `cloth`, `solid`. Hình nào cũng phải kín, vì nét mực là bản sao nở ra và nhìn từ bên trong.
- `place(vẽ, tại, cỡ, phần_tám_vòng, pha)`: đặt mô hình khác vào, ví dụ lính lên thuyền.
- Bộ phận cử động: `part(MeshKit.P_..., chốt_xoay, pha)`. `TORSO HEAD ARM_L ARM_R LEG_L LEG_R HELD` là người; `OAR_L OAR_R` mái chèo; `FLAG` cờ; `SAIL` buồm, lá. Xong thì trở về `P_BODY`.
- `P_CAPE`: vải trên người (choàng, dải khăn, tua mũ); đi theo thân hoặc đầu, càng xa chốt càng bay.
- Người: `figure_kit.person(k, look)`, các khóa của `look` ghi ngay trên hàm. Khuỷu tay thấp hơn vai 0,34 m, gối ở cao 0,43 m, vũ khí dựng đứng (+Y) tại bàn tay: shader gập và xoay ở đúng các điểm đó. `k.stance` (gươm, cung, giáo, nỏ, chèo, trống) chọn thế tay; `person` tự đặt theo `held`.
- Shader lo chuyển động. Mỗi bản sao mang `custom = (nhịp 0..1, hành động + tiến độ, chớp trắng, hạt giống)`; hành động: 0 đứng, 1 đi, 2 chèo, 3 ngắm, 4 đánh, 5 trúng đòn, 6 ngã. Đòn bắt đầu ở tiến độ 0,25 nếu đã ngắm trước (đúng thế cuối của ngắm), ở 0,1 nếu đánh ngay. Người chèo và người đánh trống không ngừng việc khi thuyền đánh; thuyền vỡ thì cả tốp văng xuống nước.

### Thuyền (`ship_kit.gd`)
- `Ship.new(k, trạm, sàn)`: `hull()` dựng thân làm **hai nửa** rời nhau ở `z = 0`; `strake()` dải ván theo mạn, `ribs()`, `planks()`, `rail()` tường trên mép, `patch()` mảng màu phẳng 2 tam giác không nét mực (gom lại, gọi `flush()` để vẽ), `mat()` buồm chiếu đan, `shield()`.
- **Không hình nào của thuyền được vắt qua `z = 0`**, trừ thứ treo trên cột buồm: động tác 7 (`WRECK`) cho shader bẻ thuyền làm đôi ở đó. Kiểm thử `test_ships_break` canh việc này.
- Cột, dây, cờ đuôi nheo: `part(P_FLAG, đỉnh_cột)`; buồm và hai cây ngang: `part(P_SAIL, đỉnh_cột)`. Chốt xoay cao hơn 4 m nghĩa là "treo trên cột": gãy cùng cột, và buồm tự xoay để không bao giờ quay cạnh mỏng về phía người xem.
- Phần nguyên của `custom.w` (0..10) là mức xô lệch của buồm: 10 khi mắc cọc, 5 khi còn dưới 35% máu. Xem thử: `--act=wreck,--at=0.4,--hung=10` trong phòng mô hình.

## Ngân sách
| | Trần | Đo ngày 01/01/2027 (mô hình tạm) |
|---|---|---|
| Tam giác mỗi mô hình | `TRIS` trong tệp | cả bộ 16.765 |
| Dựng cả bộ | 150 ms máy tính (không kiểm thử) | 74–111 ms, Godot headless |
| Lệnh vẽ một khung, kể cả HUD | 90 | 44–69 |
| Đơn vị cùng lúc | 45 | xem dưới |

Một mô hình = một lưới, một mặt, một vật liệu. Nét mực nhân đôi số tam giác thật sự vẽ ra. Thuyền đông nhất trận nên `small_ship` là nơi tốn nhất.

Chrome chạy ngầm, 1280x720, máy người dựng (nóng máy thì số xấu đi):

| Cảnh | 3D | 2D |
|---|---|---|
| 14 địch | 60 khung/giây, mã 8,2 ms | 60, mã 6,9 ms |
| 45 địch (gấp ba mức thường của trận này) | 52–57, mã 13–18 ms | 60, mã 9,1 ms |

Chưa đo trên điện thoại thật.

**Vào trận lâu hơn 2D.** Lần đầu, sau màn che mất khoảng 3–5 giây: mỗi shader 3D mất 0,3–1,3 giây để trình duyệt dịch, kể cả khi shader gần như rỗng. Vì vậy **đừng thêm shader hay `render_mode` mới**; gộp vào năm shader đang có.

## Xem mô hình và chụp màn hình
`tools/shot3d.sh` xuất web, mở máy chủ, chụp bằng Chrome chạy ngầm. Lần đầu 1–3 phút, sau đó chỉ thay mã nên chừng 20 giây.
```bash
bash tools/shot3d.sh model  out/m                         # tất cả mô hình
bash tools/shot3d.sh model  out/m big_ship/1 row 50       # soái hạm, đang chèo, xoay 50 độ
bash tools/shot3d.sh battle out/b "l w9000 s:a w4000 s:b f:5000"   # bot tự đánh; f = tốc độ khung, số lệnh vẽ
bash tools/shot3d.sh url    out/p "?3d=1" "l w12000 s:a" 844x390   # như người chơi, cỡ điện thoại
bash tools/shot3d.sh base                                 # xuất lại từ đầu: khi đổi ảnh hoặc project.godot
```
Nhiều người làm song song: mỗi người một tiền tố ảnh riêng; cổng tự chọn; dùng chung bản xuất bằng `SHOT3D_BASE=<thư mục>`. Bước `l` chỉ báo trò chơi đã vẽ, chưa phải đã vào trận: chờ thêm `w9000` trở lên. Xuất đầy đủ có thể đụng vào `assets/*.import`; trả lại bằng `git checkout -- assets`.

Cảnh dựng sẵn, thêm `,--stage=<tên>` vào chuỗi của `shot3d.sh url` (2D cũng chạy): `low` nước cạn có cọc, `tide:55` giữ nước ở mức đó, `fall` nước rút trong 20 giây (không có địch), `ebb` thuyền mắc cọc, `marks` mọi loại cảnh báo, `crowd:45` đông quân để đo. `land:30`, `gold:30` bờ sông không HUD (số âm = bờ nam), `vista:10` cảnh mở màn đứng yên; thêm `:low` sau cùng để xem hiệu ứng nhẹ. `--boss` vào thẳng đợt Lưu Hoằng Tháo.

Trong phòng mô hình (`--scene=model_room`): trái/phải đổi mô hình, lên/xuống đổi động tác, cách dừng xoay.

Xem dáng người: `--scene=model_room,--model=sheet:soldier_viet.soldier_han,--turn=-35` bày mọi kiểu lính thành hàng, mỗi cột một thế (đứng, đi, đi, chèo, chèo, ngắm, vừa đánh, đánh hết tay, trúng đòn, ngã, nằm). Phím phải: xem riêng từng kiểu; lên: nhìn thấp hoặc nhìn từ trên; cách: xoay 45 độ.

Kiểu lính: `soldier_viet` 0 chèo (khăn chàm), 1 giáo và khiên gỗ, 2 cung, 3 trống, 4 chèo (nón đan dẹt, chỉ một người), 5 chèo (tóc búi), 6 lao phóng. `soldier_han` 0 chèo, 1 giáo, 2 nỏ, 3 đao và khiên cao, 4 trống, 5 nỏ mặc giáp.

## Trước khi nộp
1. `bash tools/godot.sh --headless --path . -s res://tests/view3d_tests.gd --quit-after 20000`: gồm trần tam giác, chiều dài, và **trận có 3D ra đúng kết quả như không có 3D** với cùng hạt giống.
2. Xem cả `model` lẫn `battle`: trong trận, lính chỉ cao chừng 30 px.
3. Hai phe vẫn phân biệt được khi chuyển ảnh sang đen trắng.

## Còn đơn giản
- Xe, bè của sự kiện vẽ phẳng trên mặt nước, chưa có mô hình.
- Trận có sương: chưa có viền sương 3D. Trận trên bộ: lính có mô hình, địa hình đá, tường thì còn sơ sài.
- Các móc `draw_edge` của mô-đun nhiệm vụ chưa hiện trong 3D (Bạch Đằng 938 không cần).
- Màn dạy chơi đầu tiên (`first_tide`) vẫn là 2D.
- Mô hình hiện nay là bản tạm đúng cỡ, chờ thay.
