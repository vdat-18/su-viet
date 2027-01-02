# 18. Bản 3D của trận đánh

Luật chơi vẫn là 2D. `src/game/run.gd` tính mọi thứ bằng `Vector2` như cũ; `src/view3d/` chỉ **đọc** kết quả rồi dựng hình. Không có cờ `view: "3d"` thì không một tệp nào ở đây được nạp vào trận. Trận đầu tiên có 3D là Bạch Đằng 938 (`ep11_bachdang938`); cả 38 trận đều mở được trong 3D, mỗi trận một tệp cảnh `src/data/view3d/<mã bài>.json`.

Tư liệu và phiếu dựng từng mô hình (nguồn sử, cỡ, màu): `docs/research/938-3d.md`. Đọc phiếu trước khi dựng.

## Mở bản 3D
| Cách | Ở đâu |
|---|---|
| **Mặc định**: mọi trận có `"button": true` trong tệp cảnh mở bằng 3D (`src/core/view_pref.gd`, hỏi ở `main._swap`). Tắt ở Cài đặt, "Trận đánh 3D"; ai bật chế độ nhẹ mà chưa chọn thì vẫn 2D | mọi bản |
| Nút "Chơi bản 2D" (hoặc 3D, khi 2D là mặc định) trên thẻ của Dòng thời gian: chỉ lần này, và các trận kế tiếp sau khi thắng. Thẻ còn khóa: "Chơi thử" (`trial`), thắng không mở bài | mọi bản |
| `play/?3d=1` (938), `play/?3d=1&ep=ep20` (trận bất kỳ, kể cả chưa có nút) | trang thật lẫn localhost |
| `Fx.goto("run", {"episode": "ep11_bachdang938", "view": "3d"})` | trong mã |
| `?args=--scene=run,--ep=ep11_bachdang938,--nobrief,--view=3d` | chỉ localhost |

Làm một trận khác: mục "Viết một cảnh" ngay dưới đây.

## Viết một cảnh
Một trận = **một tệp JSON** (ai là ai, màu đất, vật trang trí) và, nếu luật của trận có đồ vật riêng, **một bộ nối** `src/view3d/rules/<mode.rule>.gd`. Không sửa `src/game`, không sửa `view3d.gd`. Trận mẫu đủ cả hai: Rạch Gầm – Xoài Mút, `src/data/view3d/ep20_taysonraygam.json` và `src/view3d/rules/rach_gam.gd`.

### Các bước
1. Đọc mục của trận trong `19-3d-moi-tran.md` và dòng `note` của tệp cảnh (phiếu tư liệu), nhất là "Tránh".
2. Mở trận: `bash tools/shot3d.sh url out/x "--scene=run,--ep=ep20_taysonraygam,--nobrief,--view=3d,--bot" "l w9000 s:a w7000 s:b f:3000"`. Hộp xám = thiếu mô hình (bảng lỗi ghi tên).
3. Sửa JSON, chụp lại. Rồi viết bộ nối, chụp đủ các lúc của luật (chưa có gì, đang làm, xong).
4. `EPS=ep20 bash tools/godot.sh --headless --path . -s res://tests/view3d_scenes_tests.gd --quit-after 90000` (bỏ `EPS` = cả 38 trận).
5. Đạt rồi mới đặt `"button": true`.

### Tệp cảnh
```json
{
 "note": "docs/research/3d-can-hien-dai.md",
 "button": false,
 "cast": {
  "light": "siam_boat/0",
  "boss":  {"m": "general/15", "boat": "siam_boat/3"},
  "hero":  {"m": "hero_young", "boat": "light_boat/8"},
  "ally:spear": "light_boat/9",
  "hero_ally": {"m": "hero_friend/11", "boat": "light_boat/8"}
 },
 "end": "flee",
 "ground": {"grass": "#5f7a44", "grass2": "#4a6a3c", "earth": "#7a664a", "day": "#ffdcc0", "mist": "#d8a888"},
 "water": {"tone": "#4f7f80", "deep": "#2f5f6c", "sea": "none"},
 "props": [{"m": "tree/6", "at": [0.05, -0.03], "s": 1.1}]
}
```
| Khóa | Nghĩa |
|---|---|
| `cast` | vai → `"mô hình/kiểu"` hoặc `{m, boat, ride, size, tint, as, turn}`. Vai: `hero`, `light`, `archer`, `heavy`, `shield`, `charger` (hai vai này thiếu thì là `light`), `boss`, `hero_ally`, `target` (vật phải giữ), `ally:<loại lính>`, `stake` (cọc), `folk` (dân chờ cứu). `hero` không ghi kiểu thì kiểu 0/1/2 theo vũ khí cung/giáo/chèo |
| `boat`, `ride` | người đứng trên thuyền, ngồi trên voi ngựa: chỗ đứng lấy từ hằng `BOSS_AT`, `RIDER_AT`, `HERO_AT` của mô hình thuyền, con vật |
| `as` | `person` (tự cao 4,6–10 m theo vai), `boat`, `beast`, `cloud` (không đổ vòng địch), `fort` (đứng yên, quay mặt về người xem, xoay thêm bằng `turn`), `group` (một tốp người trong một mô hình, dựng theo mét của trận, đi và đánh như người, có vòng địch). Thường không cần ghi: trên bộ là `person`, dưới nước là `boat` |
| `end` | chỉ huy thua thì: `yield` quỳ xuống (mặc định), `caught` bị bắt, `flee` chạy, `wreck` thuyền vỡ, `calm` mờ đi (bão, lũ; tướng mà sử chép là chết, không để quỳ hàng), `silent` súng im, khói |
| `fall` | `"leave"`: lính lui khỏi trận chứ không ngã (thế kỷ 20) |
| `shot` | `{"enemy": "projectile/4"}`: đạn của địch (2 tên lửa, 3 đá, 4 đạn súng) |
| `ground`, `water` | thiếu màu nào thì lấy màu bản đồ 2D. `day` = màu nắng, `sea` = `none`/`east`/`west` |
| `light` | nắng, bóng, mây: `{"from": 262, "high": 36, "sun": "#ffe6bf", "shade": "#8f9ccb", "clouds": 0.6}`, thiếu khóa nào thì có sẵn cho ngày và đêm; xem `20-3d-dep.md` |
| `features` | đổi đá, tường, chòi, rừng của bản đồ: `{"rock": {"m": "rock/2", "scale": 1.2}, "hut": "none"}`; tường, lũy thêm được `"tint"`. Chân luôn đúng chỗ luật chặn |
| `border`, `mounds`, `fx` | cây quanh bản đồ `{"north": [...], "every": 52}`; gò `{"at", "r", "h"}` (m); `{"rain", "wind", "embers"}` 0..1 |
| `view` | `{"north": 8}`: máy quay nhìn lên phía bắc thêm chừng ấy mét (tàu ngoài khơi, núi xa); tướng vẫn ở trong hình |
| `fog` | trận sương mù: `{"thick": 0.5, "shapes": true}`: độ dày 0..1 (mặc định 1); `shapes` để người khuất trong sương vẫn hiện thành bóng nhạt, không có vòng đỏ (ep14, ep18) |
| `fog` | `{"thick": 0.66}`: màu sương của trận nhạt đi (luật thấy xa bao nhiêu thì giữ nguyên) |
| `features.hut.turn` | xoay mọi ngôi nhà của bản đồ (độ); nhà mái cong Đông Sơn phải xoay chéo khoảng 50, nhìn ngang thì giống chiếc thuyền |
| dấu của tướng | vòng vàng viền mực dưới chân luôn có; mũi nhọn vàng trên đầu hiện khi có từ 3 người ở gần hoặc có ai che (`labels.gd`) |
| `patches` | mảng đất phẳng để nhìn, trên trận bộ (đường trong hình thì dùng `paint`), không chặn ai: `{"kind": "trodden", "at": [0.7, 0.5], "r": [24, 30]}` (m); `kind`: `trodden` sân nện, `road`, `marsh`, `wood` |
| `paint` | nước, đường, bãi cát chỉ có trong hình, luật không biết: `{"t": "river", "pts": [[0.2, -0.05], [0.2, 0.2]], "w": 9}` (nửa bề rộng, m) hoặc `{"t": "river", "at": [0.4, 0.7], "r": [14, 8], "y": 0.06}`; `y` lớn hơn thì nằm trên lớp khác (ep04b, 04c, 19) |
| `clear` | `[[x, y, m], ...]`: trong vòng ấy không vẽ cây rừng, chừa chỗ cho nhà của luật (ep21b); luật nấp vẫn như cũ |
| `props` | `m`, `at` (phần của bản đồ, ngoài 0..1 là ngoài vùng đi được), `s`, `tall`, `turn` (độ; 0 = nhìn về bắc), `y`, `haze`, `tint` (màu nhuộm, cho cờ trắng `flag/*`), `extra` (bỏ khi hiệu ứng nhẹ), `thin` (mờ khi che nhân vật). Vật cao, rộng đặt **ngoài** vùng đi được: trong vùng, người chơi tưởng nó chặn đường |

### Bộ nối của một luật
Tên tệp = `mode.rule` của trận (trận Như Nguyệt: `line.gd`). Trận triều không có luật riêng (1288) thì ghi tên bộ nối vào khóa `"rule"` của tệp cảnh. `extends RefCounted`, chỉ viết hàm nào cần, chỉ **đọc** `run.rule`, không gọi `randf()`/`randi()` chung (trận sẽ khác đi, kiểm thử báo ngay).

| Hàm | Việc |
|---|---|
| `cast(run) -> Array` | mọi `"mô hình/kiểu"` mà `step` sẽ đặt, để dựng trước; quên thì kiểm thử báo "built in mid-fight" |
| `still(run) -> Array` | vật đứng yên cả trận: hàng `[mô hình, kiểu, Transform3D, màu, mờ, bỏ khi nhẹ, 0.0]` |
| `lay(run) -> Array` | đường, suối chỉ luật mới biết: `[{"t": "road", "pts": PackedVector2Array, "hw": nửa bề rộng}]`, trải phẳng như đường của bản đồ |
| `step(v, run, delta, calm)` | mỗi khung: `v.put(khóa, chỗ, góc, cỡ, màu, custom, cao)`, `v.flame(chỗ, cỡ, cao)`, `v.smoke`, `v.burst`, `v.glint`; `v.water_level = m` (lũ), `v.land_.want_day = Color` (trời tối dần). `calm` = giảm chuyển động |
| `marks(c, run)` | vòng, vệt dưới đất, tọa độ trận, vẽ bằng `DrawKit`/`Kit.ring`. Có hàm này thì **mọi** hình 2D của luật (`draw_world`, `draw_spot`, `draw_near`, `draw_overlay`) tắt; chưa có bộ nối thì các hình ấy nằm phẳng trên đất như cũ |
| `key(run) -> int` | dấu dưới đất chỉ vẽ lại khi số này đổi; đang nhấp nháy thì trả `Kit.beat()` |
| `words(run) -> Array` | `Kit.word(chỗ, chữ, dòng nhỏ, thanh 0..1, cao mấy mét)`: chữ luôn đứng thẳng. Chữ lấy từ tệp chữ của luật (`run.rule._s("...")`), không viết cứng |
| `edges(run) -> Array` | `[{"p": chỗ, "color": màu}]`: mũi tên ở mép khi chỗ ấy ngoài màn hình |
| `look(run) -> Vector2` | khi quanh bạn không có địch: chỗ hình nên nghiêng về (lá cờ, trại, vòng phục kích), hoặc `Vector2.INF` |

Cờ của nơi phải giữ: `standard/0..5` (chàm, đỏ, vàng đất, lục, nâu đỏ, nâu) có màu vải riêng, gỗ và đá giữ màu thật; `flag/4` thì bị nhuộm cả chân. Đồ của các trận cổ trên bộ (lúa, trống đồng, kho tên, lò gốm, giếng, cây gạo, trại vây): `old_set/0..14`. Vòng dưới đất nên dùng vàng sáng `#ffd24d`, vì `UI.GOLD` nằm trên nét mực ra màu nâu.

Đã có sẵn cho mọi trận, đừng làm lại: cờ của đội trưởng và cờ trắng, cờ giữ chỗ của quân mình, dân chờ cứu, xe và bè của sự kiện, thanh máu vật phải giữ, lá ẩn nấp, ánh lấp lánh, tinh anh.

Ví dụ rút gọn từ `rach_gam.gd`:
```gdscript
extends RefCounted
const Kit := preload("res://src/view3d/rules_kit.gd")

func cast(_run) -> Array:
	return ["flag/0"]

func step(v, run, _delta: float, _calm: bool) -> void:
	var r = run.rule
	Kit.flag(v, r._ring(), 1.0 if r.sprung else r.ring_prog)        # cờ: nâu, vàng khi đang làm, đỏ khi xong
	for b: Dictionary in r.burning.values():
		if is_instance_valid(b["u"]):
			v.flame(b["u"].position, 1.4, 1.6)

func marks(c: Node2D, run) -> void:
	Kit.ring(c, run.rule._ring(), run.rule.RING_R, run.rule.ring_prog)

func key(run) -> int:
	return Kit.beat() if run.rule.ring_prog > 0.0 else 0

func words(run) -> Array:
	return [Kit.word(run.rule._ring(), run.rule._s("rg_lookout"), "✓" if run.rule.sprung else "", run.rule.meter, 9.0)]
```
Sông biển rộng mà trống: trong `marks`, vẽ trước mọi vòng báo, `Kit.shoal(c, chỗ, rx, ry, màu mờ, số)` là bãi ngầm nhìn qua nước; phao lưới (ep22), bèo (ep20) cũng vẽ phẳng như vậy, vì vật đứng giữa vùng đi được trông như vật cản.

Vòng dưới đất luôn đúng bằng bán kính của luật (lấy hằng của luật, không chép số). Không chỉ dựa vào màu: cờ kèm dấu ✓ hoặc thanh.

### Mặt đất, nước, thời tiết của một cảnh
`world/field.gd` tự dựng mọi thứ bản đồ 2D có, đúng chỗ, chân rộng đúng bằng vòng chặn của luật. **Không cần liệt kê lại trong `props`.**

| 2D | 3D mặc định | Đổi bằng `features` |
|---|---|---|
| `rock`, `hut`, `tree` | `rock/0–2`, `hut/0`, `tree/3` | `"hut": "hut/3"`; `scale` ở đây chỉ là **chiều cao** |
| `palisade`, `rampart`, `wall` | `wall/0`, `wall/1`, `wall/3`, khúc ~4 m ghép khít | `"palisade": "wall/2"` |
| `forest`, `reeds`, `grass`, `marsh`, `stakes` | `tree_light/0`, `reeds/0`, `reeds/1`, `reeds/2`, `stake/2` | `"forest": {"m": "tree_light/1", "scale": 1.1}` |
| đường, suối, lầy, hào, cồn, nền rừng, nền lau | một lưới dẹt, màu từ `ground.road`, `water.tone`, `ground.earth`, `ground.mud` | – |
| rìa bản đồ | lũy hay rào nếu 2D có, rồi cây ba lớp phía bắc, hai bên, cỏ thấp phía nam; chừa chỗ đường, suối và lối địch vào | `border`: `{"north": ["tree_light/1"], "south": ["reeds/0"], "every": 60}` hoặc `"none"` |

- Trận ven biển: `water.open = "north"` bỏ bờ bắc, biển chạy tới chân trời (ep22).
- Trận trên sông: `border.north` là bờ xa, `border.south` là bờ gần; `water.sea` là phía cửa sông mở ra; `water.still` 0..1 = nước đứng (đầm).
- Cây, đá, tường đứng trước mặt người chơi tự thưa thành chấm. Vật trong `props` nằm trong vùng đi được cũng vậy.
- Sương: trận có `run.fog` tự có vòng sương quanh người chơi, màu `ground.mist`.
- Đêm, chiều: `ground.day` là màu ánh sáng (trắng = trưa, `#8f9ccc` = đêm trăng). Luật đổi dần bằng `v.land_.want_day = Color(...)`.
- Đèn, lửa trong đêm: `v.lamp(chỗ, mét, 0..1)` gọi **mỗi khung** còn cháy; soi đất, người, mở sương; sáu ngọn mạnh nhất. Chỉ đáng khi `ground.day` tối, và nên để `grass`, `earth` sáng hơn bình thường (ep23, ep23b).
- Mây có mặt quay về người chơi: hằng `FACES` của mô hình; `TURNS` xoay tròn, `ROLLS` lăn. Vật phải giữ hỏng dần: `"target": {"m": "bridge/1", "worn": ["bridge/1", "bridge/2", "bridge/3"]}`.
- Trận không có luật riêng vẫn có bộ nối: khóa `"rule": "lop_dem"` trong tệp cảnh.
- Lũ: `v.water_level = 0.05 .. 0.5` (m, `NAN` = khô). Nước dâng từ chỗ trũng rồi nối lại, chạy cả trên trận bộ.
- Gò đi được: `"mounds": [{"at": [0.7, 0.4], "r": 12, "h": 2}]`, kéo dài thành lũy thì thêm `"to": [x, y]`; tối đa 4. Người, bóng, vòng cảnh báo đều lên theo gò.
- Động tác mới của lính: 8 = buông vũ khí, quỳ, tan; 9 = đi rồi tan. Thú bốn chân: `beast_kit.gd`.

Ví dụ, Chi Lăng (rừng, suối, lầy, đá đều tự có; tệp cảnh chỉ thêm màu và vách núi xa):
```json
"ground": {"grass": "#6f8a45", "grass2": "#56723a", "earth": "#a8804e", "road": "#b8905c", "day": "#f4f0e0", "mist": "#c9d2cc"},
"water": {"tone": "#6f8f88"},
"features": {"rock": {"m": "rock/1", "scale": 1.1}},
"props": [{"m": "rock/4", "at": [0.25, -0.17], "s": 2, "turn": 60, "haze": 0.35}]
```
Canh bằng `tests/view3d_field_tests.gd`: thứ gì chặn đường mà không thấy trong 3D thì báo lỗi; in số vật và số tam giác của từng trận.

**Chơi thử từ thẻ còn khóa** (`run.trial`): thắng không tính là học xong, không mở bài sau, không cộng lượt chơi hay mục tiêu. Trang kết quả nói rõ đây là trận thử, nút chính dẫn vào hành trình, "chơi lại" vẫn là 3D.

**Ở lại 3D**: "chơi lại" và "bài tiếp theo" sau một trận 3D cũng mở 3D, kể cả khi bỏ qua phần kể chuyện (`Learn.keep_view`); muốn về 2D thì vào trận từ Dòng thời gian. Thắng trận đã mở khóa trong 3D tính sao, công, mở bài sau y như 2D.

## Máy quay kể chuyện
- Mở màn: thấp trên sông nhìn ra mặt trời rồi bay về phía tướng trong 2,5 giây (`sweep()`). Bấm phím hoặc chạm thì bay nhanh hơn; tắt khi "giảm chuyển động".
- Thuyền mắc cọc, chủ tướng địch vào hình: máy quay tới gần một nhịp (`_push_in`), cách nhau ít nhất 7 giây.
- Chủ tướng còn trong trận thủy: máy quay nhích lên hay xuống để thuyền ông không nằm dưới bảng trên đầu và thanh máu ở đáy.
- Chủ tướng thua: máy quay giữ ông ở giữa hình tới trang kết quả (`_push_in(..., pull 0.8)`); thuyền vỡ ba nhịp rồi chìm trong 3,4 giây.
- Màn hình cảm ứng: trận đánh nằm lệch sang trái (`dist * 0.085`), vì nút bấm che bên phải.
- Thuyền địch che mất tướng thì thân và buồm tự thủng thành chấm quanh ông: `SEE_THROUGH` cộng 2 vào `custom.z` (chớp trắng).
- Lửa của bùa lợi (`boons.patches`, `boons.burns`) là ngọn lửa 3D (`extras.gd`), không còn là vòng cam dẹt. Máu chủ tướng chỉ ở bảng dưới, không có thanh thứ hai trên buồm.
- Rung theo `Fx.shake_amount`, là hai sóng chậm; cài đặt tắt rung thì bằng 0.

## Trục và đơn vị
- 1 đơn vị = 1 mét = 10 px của trận (`Coords.M = 0.1`). Trận `(x, y)` thành `(x*0.1, cao, y*0.1)`: Đông là +X, Nam là +Z, lên là +Y.
- Mô hình **nhìn về -Z**, bên trái là -X. `y = 0` là mặt đất, hoặc mớn nước của thuyền. Riêng cọc: `y = 0` là mực nước ở `STAKE_LINE`; mũi cọc cao hơn 1,05 m (`stake.TIP`) nên ló ra từ triều 0,66, trước lúc thuyền lớn bắt đầu mắc (đo: 0,61).
- Hướng `h` của trận (`Vector2.from_angle(h)`) đổi sang góc quay bằng `Coords.yaw(h)`.
- Mực nước = `(tide - STAKE_LINE) * 4` m. Cọc và đất đứng yên, chỉ nước lên xuống.
- Máy quay nghiêng 43°, góc mở 38°, cách 62 m (màn hình cảm ứng 54 m), nhân 0,92–1,18 tùy bốn địch gần nhất xa hay gần, và ngả về phía địch. Tướng luôn nằm gọn trong hình (`_with_hero`). Mọi phép đổi giữa trận và màn hình chỉ nằm ở `coords.gd`.

## Các tệp
| Tệp | Việc |
|---|---|
| `view3d.gd` | máy quay, mỗi khung đọc `run` rồi ghi từng đơn vị vào lô của nó; thuyền chìm; chuột trỏ vào đâu (`aim_at`) |
| `coords.gd` | phép đổi toạ độ, hàm tĩnh |
| `batch.gd` | một `MultiMesh` = một lệnh vẽ: `begin()`, `add(xform, màu, custom)` (hoặc `stand`, `lay` cho vật đứng thẳng và tấm nằm), `flush()`; lô không đổi thì không gửi lại. Vật đứng yên: `settle()` một lần, ngoài khung hình thì không vẽ |
| `pace.gd` | máy chậm thì bớt dần: khử răng cưa, rồi độ phân giải 3D; xem "Máy chậm" |
| `mesh_kit.gd` | dựng lưới low-poly bằng mã, tự thêm nét mực |
| `figure_kit.gd` | một người: `person(k, look)`, `held(k, "spear")` |
| `troop_kit.gd` | tay chân, đầu, vũ khí của lính thường hai phe (rẻ hơn `figure_kit`, cùng khớp) |
| `troop_poses.gd` | bảng thế đứng, lấy đà, ra đòn của gươm, cung, giáo, nỏ; đổi số ở đây, không phải trong shader |
| `models.gd` | `mesh(tên, kiểu)` có nhớ sẵn, nạp theo tên tệp; thiếu mô hình thì hộp xám và ghi vào `missing`. `LIST` = bộ của trận 938 |
| `scenes.gd` | đọc `src/data/view3d/*.json`: ai là mô hình nào, cao bao nhiêu, thua thì ra sao |
| `extras.gd` | những gì không phải lính, không phải đất: cờ, dân, xe, chữ, mũi tên; gọi bộ nối luật |
| `rules_kit.gd`, `rules/` | ba mảnh sẵn và bộ nối của từng luật |
| `world/field.gd`, `world/air.gd` | đá, tường, rừng, đường của bản đồ 2D; mưa gió, lửa khói |
| `models/*.gd` | mỗi mô hình một tệp |
| `world/land.gd` | hai bờ, chiều cao đất; `props()` = cây, nhà, núi đứng ở đâu (cờ cuối = bỏ khi "hiệu ứng nhẹ"); `step()` = người trên bờ, cò bay, màu theo giờ (sáng, trưa, vàng lúc triều rút: uniform `day` của ba shader) |
| `models/sky.gd` | trời, mặt trời, mây cuối sông: chỉ thấy lúc mở màn |
| `world/water.gd` | mặt nước và mực nước; riêng 938 nước xanh lúc triều cao, ngả màu phù sa khi rút (`DEEP`, `MID`, `SHALLOW`); `race` sức nước chảy (âm = rút ra biển), `wet` bờ còn ướt tới đâu. Một lưới hai lớp: mặt sông, và lớp da bùn ướt trên bờ |
| `ground_canvas.gd` | vẽ vòng của luật và của chủ tướng, khiên, chỗ hở (`draw_ground`) lên một tấm phủ sát mặt nước (`flat`, kiểu 4: nền nhạt, viền rõ); trên 20 địch thì vẽ lại cách một khung |
| `labels.gd` | lớp 2D dưới HUD: số sát thương, vòng của tướng khi bị thuyền che, tên, mũi tên chỉ địch ngoài màn hình |
| `fx3d.gd` | nước bắn, gỗ vỡ, ván trôi, giọt từ mái chèo, vòng sóng, thanh máu; nhận dấu đánh từ `hit_fx.gd`; `fight()` vẽ vệt chém, vệt lướt, vòng hồi lướt và báo đòn của từng địch (vòng, làn, đường ngắm), mỗi thứ một ô vuông trong `flats`, nên lúc đánh thường không phải vẽ tấm của `ground_canvas.gd`. Trận có gò (`mounds`) thì báo đòn vẫn nằm trên tấm ấy |
| `world/light.gd` | nắng, bóng của vật đứng yên, bóng mây |
| `paint.gd` | tờ cọ chung của ba shader; pha dịu màu đất |
| `chart.gd` | nền bản đồ nhỏ trong 3D: đường, sông, rừng, đá; vẽ một lần, nằm dưới các chấm của `run.gd` |
| `world/life.gd` | cò bay qua, bướm (đêm: đom đóm), khói mái nhà, lá ở hai góc dưới (tự lùi khi có người đứng đó); chỉ để ngắm, tắt khi "hiệu ứng nhẹ" hoặc giảm chuyển động |
| `model_room.gd`, `dev_stage.gd` | để xem và để đo |
| `shaders/` | `toon` (mọi mô hình), `flat` (bóng, vòng, vệt nước, bọt cọc, cảnh báo, vệt tên, thanh máu: số đầu của `custom`), `water`, `land` |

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

### Ánh sáng, chất liệu, bóng

- **Đọc `20-3d-dep.md` trước khi đổi màu, ánh sáng, cây, nước, giao diện**: đó là chuẩn mỹ thuật của mọi trận.
- `world/light.gd`: mặt trời là một hướng và hai màu (`sun_tone` ấm, `shade_tone` lạnh) mà `toon`, `land`, `water` cùng đọc; không có đèn của engine. Bóng của vật đứng yên là **một ảnh** chụp từ phía mặt trời, vẽ sau màn che (`still_map`), trong trận không tốn lệnh vẽ. Vật dẹt hoặc quá to thì ghi tên vào `NO_SHADE`. Ảnh đang vẽ thì vật liệu vẽ nó không được đọc nó (WebGL bỏ cả lượt mà không báo), nên `toon` nhận `still_map` sau cùng.
- Bóng người là hình số 7 của `flat`, đổ theo `light.lean`. Bóng thuyền là vệt mềm lệch theo `light.lean`.
- `paint.gd`: một tờ cọ 256x256 tạo bằng mã (R mảng loang, G cọ khô, B thớ giấy, A chấm), ba shader cùng đọc. Vật liệu mới dùng `land`, `water`, `toon` phải gán `brush`. `Paint.mixed` pha màu đất của tệp cảnh cho dịu lại: màu trên hình nhạt hơn màu ghi trong JSON.
- `custom.y = -0.25` = vật đứng yên (`view3d._root`), người thì từ 0 trở lên: nhờ vậy người bước vào bóng cây sẽ tối theo, còn vật thì không tự che mình.
- `flat` làm tối màu nó nhận (`#ffe488` hiện ra `#ffc93c`): muốn màu hiện đúng như ghi thì đưa qua `Fx3D._shown(màu, alpha)`. Số của từng hình (8 vệt chém … 19 đường ngắm) ghi ở đầu `flat.gdshader`.
- `k.made` là chất liệu: `M_LEAF` lá, `M_STONE` đá (vân, rêu), `M_STRAW` rạ, `M_BLADE` cỏ. `k.soft` 0..1 cho ánh sáng lượn tròn thay vì gãy từng mặt. **Trả cả hai về như cũ sau khi dùng.**
- Cỏ, hoa, dương xỉ, sỏi: `field.meadow()`, mô hình `meadow`, số ngẫu nhiên riêng theo tên trận. Bỏ ở một trận: `"meadow": "none"` trong tệp cảnh.
- Ngoài mép bản đồ 9 m đất dâng lên (`land._rise`); trong bản đồ cao đúng 0, nên luật 2D và chỗ bấm không đổi.

### Thuyền (`ship_kit.gd`)
- `Ship.new(k, trạm, sàn)`: `hull()` dựng thân làm **hai nửa** rời nhau ở `z = 0`; `strake()` dải ván theo mạn, `ribs()`, `planks()`, `rail()` tường trên mép, `patch()` mảng màu phẳng 2 tam giác không nét mực (gom lại, gọi `flush()` để vẽ), `mat()` buồm chiếu đan. Thuyền phương Bắc: **không** treo khiên tròn dọc mạn, không buồm sọc đỏ trắng (hai thứ ấy gộp lại thành thuyền Viking).
- **Không hình nào của thuyền được vắt qua `z = 0`**, trừ thứ treo trên cột buồm: động tác 7 (`WRECK`) cho shader bẻ thuyền làm đôi ở đó. Kiểm thử `test_ships_break` canh việc này.
- Cột, dây, cờ đuôi nheo: `part(P_FLAG, đỉnh_cột)`; buồm và hai cây ngang: `part(P_SAIL, đỉnh_cột)`. Chốt xoay cao hơn 4 m nghĩa là "treo trên cột": gãy cùng cột, và buồm tự xoay để không bao giờ quay cạnh mỏng về phía người xem.
- Phần nguyên của `custom.w` (0..10) là mức xô lệch của buồm: 10 khi mắc cọc, 5 khi còn dưới 35% máu. Xem thử: `--act=wreck,--at=0.4,--hung=10` trong phòng mô hình.

## Ngân sách
| | Trần | Đo ngày 02/01/2027 |
|---|---|---|
| Tam giác mỗi mô hình | `TRIS` trong tệp | mọi mô hình của 38 trận: 71.982 |
| Lệnh vẽ một khung, kể cả HUD | 90 | 42–65 (2D: 73–107) |
| Đơn vị cùng lúc | 45 | xem dưới |
| Gói mã 3D `art_view3d.<mã>.pck` (cả 38 trận) | 2,5 MiB | 0,8 MiB, chỉ tải khi mở trận 3D |

Một mô hình = một lưới, một mặt, một vật liệu. Nét mực nhân đôi số tam giác thật sự vẽ ra. Thuyền đông nhất trận nên `small_ship` là nơi tốn nhất.

Chrome chạy ngầm, 1280x720, máy người dựng (nóng máy thì số xấu đi):

| Cảnh | 3D | 2D |
|---|---|---|
| Thuyền mắc cọc (`ebb`) | 60 khung/giây, mã 6,4–7,5 ms, 56–59 lệnh vẽ | 60, mã 4,3–4,5 ms, 73–75 lệnh vẽ |
| 14 địch | 60, mã 9,1 ms, 49 lệnh vẽ | – |
| 45 địch (gấp ba mức thường của trận này) | 59–60, mã 8,7–12,6 ms, 40–45 lệnh vẽ | 60, mã 5,5–6,6 ms, 105–107 lệnh vẽ |

Đo lúc nhiều Chrome khác cùng chạy thì có lần tụt còn 22–35 khung/giây; đo xen kẽ 2D và 3D trong cùng một Chrome mới so được.

Chưa đo trên điện thoại thật.

**Cảnh vật chia mảnh.** `view3d._plant` cắt mỗi loại cây, nhà, tường thành mảnh (trên 5.000 tam giác và rộng trên 36 m thì cắt đôi), mỗi mảnh một `Batch` có khung bao thật nên máy bỏ qua mảnh ngoài hình. Đơn vị ngoài hình cũng dừng ở dòng đầu của `_draw_unit`.

**Luật chơi là phần tốn nhất**, không phải hình: với 45 địch `_update_enemies`, tìm đường và tầm nhìn chiếm quá nửa mã mỗi khung, 2D cũng vậy. `terrain.gd` nhớ từng ô 16 px là trống, kín hay phải hỏi kỹ (`_fine`, `_room`); `run._separate` chỉ xét cặp đứng gần. Kết quả phải **y hệt** bản chậm: `tests/battle_perf_tests.gd` so từng cái với vòng lặp gốc. Mỗi lần đọc hay ghi `position` là một lần gọi vào engine: đọc một lần vào biến.

**Máy chậm** (`pace.gd`). Đo mỗi 2 giây, dài quá 20 ms một khung thì: nếu mã chiếm trên 60 % khung thì chỉ bớt giọt nước và mưa; nếu không thì tắt khử răng cưa, trận sau vẽ 3D ở 85 %, 72 %, 60 % độ phân giải. HUD, chữ giữ nguyên. Thẻ "Game hơi giật?" chỉ hiện khi đã hết cách. Đừng đổi `scaling_3d_scale` từ 1 xuống dưới 1 giữa trận: engine phải dịch một bộ shader khác, đứng hình 2–4 giây. `view3d._read_low` giữ điều này cho cả chế độ nhẹ bật giữa trận và cửa sổ phóng to: trận đang đánh giữ cách vẽ lúc mở, trận sau mới đổi. Xem thử: `--stage=crowd:45:pace`.

**Mã 3D là gói riêng.** `tools/split_art.py` lấy `src/view3d/` (trừ `scenes.gd`, Dòng thời gian cần nó) ra khỏi `index.pck` của bản web thành `art_view3d.<mã>.pck`. `ArtPack.fetch_view3d()` tải gói ấy khi thẻ có nút 3D mở ra, hoặc sau màn che khi vào trận 3D; quá 45 giây hay mất mạng thì vào đúng trận đó ở 2D. Vì vậy mã ngoài `src/view3d` **không được `preload`** tệp nào trong đó, trừ `scenes.gd`. Bản Windows, Android và `shot3d.sh` vẫn có sẵn mọi thứ trong một gói.

**Dịch shader trước.** Trên Chrome và Edge ở Windows, `site/warm/warm_3d.json` cho trình duyệt dịch sẵn các shader 3D song song, lúc tải (`?3d=1`) hoặc lúc bấm nút trên thẻ. Tệp này chỉ khớp đúng bản shader đã chụp: **đổi bất kỳ shader 3D nào hoặc đổi Godot thì chụp lại**, nếu không `tools/web_page.py` bỏ tệp đó và in cảnh báo.
```bash
node tools/capture_warm_shaders.mjs --3d <thư mục play của bản web vừa xuất>
```
`depth_prepass` tắt trong `project.godot`: bớt khoảng 10 chương trình shader và không vẽ mỗi lưới hai lần. Xem chương trình nào dịch lâu: bước `g` của `shot3d.sh`.

**Không có tệp đó thì vào trận lâu hơn 2D.** Lần đầu, sau màn che mất khoảng 3–5 giây: mỗi shader 3D mất 0,3–1,3 giây để trình duyệt dịch, kể cả khi shader gần như rỗng. Vì vậy **đừng thêm shader hay `render_mode` mới**; gộp vào năm shader đang có.

## Xem mô hình và chụp màn hình
`tools/shot3d.sh` xuất web, mở máy chủ, chụp bằng Chrome chạy ngầm. Lần đầu 1–3 phút, sau đó chỉ thay mã nên chừng 20 giây.
```bash
bash tools/shot3d.sh model  out/m                         # tất cả mô hình
bash tools/shot3d.sh model  out/m big_ship/1 row 50       # soái hạm, đang chèo, xoay 50 độ
bash tools/shot3d.sh battle out/b "l w9000 s:a w4000 s:b f:5000"   # bot tự đánh; f = tốc độ khung, số lệnh vẽ
bash tools/shot3d.sh url    out/p "?3d=1" "l w12000 s:a" 844x390   # như người chơi, cỡ điện thoại
bash tools/shot3d.sh base                                 # xuất lại từ đầu: khi đổi ảnh hoặc project.godot
```
Xem bằng tiếng Anh: đặt `SHOT3D_LANG=en` trước lệnh. Lần đầu mở, game theo ngôn ngữ của trình duyệt, nên tham số `--lang` trong chuỗi địa chỉ không có tác dụng.

Chữ nổi trong trận (`words` của bộ nối, tên sự kiện, thanh máu vật phải giữ) đi qua `extras.fit`: tự trượt khỏi nút bấm, bản đồ nhỏ, bảng máu chủ tướng và khỏi nhau, không ra ngoài hình. Trên điện thoại khung vẽ 1280x720 chỉ hiện bằng khoảng nửa cỡ, chữ dưới 26 là khó đọc. Dấu `✓` được vẽ bằng nét.

Nhiều người làm song song: mỗi người một tiền tố ảnh riêng; cổng tự chọn; dùng chung bản xuất bằng `SHOT3D_BASE=<thư mục>`. Bước `l` chỉ báo trò chơi đã vẽ, chưa phải đã vào trận: chờ thêm `w9000` trở lên. Xuất đầy đủ có thể đụng vào `assets/*.import`; trả lại bằng `git checkout -- assets`.

Cảnh dựng sẵn, thêm `,--stage=<tên>` vào chuỗi của `shot3d.sh url` (2D cũng chạy): `low` nước cạn có cọc, `tide:55` giữ nước ở mức đó, `fall` nước rút trong 20 giây (không có địch), `ebb` thuyền mắc cọc, `marks` mọi loại cảnh báo, `crowd:45` đông quân để đo, `hold:14` trận có bot, hạt giống cố định, đứng hình sau 14 giây (kèm `SHOT3D_STEP=1` trước lệnh: ảnh trước và sau thường đúng cùng một lúc), `blows:42:50:5` như `pose`, thêm một nhát chém, tên hai bên, một người ngã, ba kiểu báo đòn, đứng hình 5 khung sau đó (thêm `:full` là đòn kết), `pose:38:50` tướng đứng yên ở 38 % ngang, 50 % dọc với bảy địch quanh (để chụp trước và sau cùng một lúc). `land:30`, `gold:30` bờ sông không HUD (số âm = bờ nam), `vista:10` cảnh mở màn đứng yên; thêm `:low` sau cùng để xem hiệu ứng nhẹ. `--boss` vào thẳng đợt Lưu Hoằng Tháo.

Trong phòng mô hình (`--scene=model_room`): trái/phải đổi mô hình, lên/xuống đổi động tác, cách dừng xoay.

Xem dáng người: `--scene=model_room,--model=sheet:soldier_viet.soldier_han,--turn=-35` bày mọi kiểu lính thành hàng, mỗi cột một thế (đứng, đi, đi, chèo, chèo, ngắm, vừa đánh, đánh hết tay, trúng đòn, ngã, nằm). Phím phải: xem riêng từng kiểu; lên: nhìn thấp hoặc nhìn từ trên; cách: xoay 45 độ.

Kiểu lính: `soldier_viet` 0 chèo (khăn chàm), 1 giáo và khiên gỗ, 2 cung, 3 trống, 4 chèo (nón đan dẹt, chỉ một người), 5 chèo (tóc búi), 6 lao phóng. `soldier_han` 0 chèo, 1 giáo, 2 nỏ, 3 đao và khiên cao, 4 trống, 5 nỏ mặc giáp.

## Trước khi nộp
1. `bash tools/godot.sh --headless --path . -s res://tests/view3d_tests.gd --quit-after 20000`: gồm trần tam giác, chiều dài, và **trận có 3D ra đúng kết quả như không có 3D** với cùng hạt giống. Và `tests/view3d_rough_tests.gd` (`EPS=all` cho cả 38 trận): tạm dừng, đổi ngôn ngữ, cỡ cửa sổ, chế độ nhẹ, hai người chơi, rời trận giữa chừng; trận chưa mở mà gói 3D không tải được vẫn là trận thử, thắng không mở bài sau.
2. Xem cả `model` lẫn `battle`: trong trận, lính chỉ cao chừng 30 px.
3. Hai phe vẫn phân biệt được khi chuyển ảnh sang đen trắng.

## Còn đơn giản
- Trận có sương: chưa có viền sương 3D. Trận trên bộ: lính có mô hình, địa hình đá, tường thì còn sơ sài.
- Các móc `draw_edge` của mô-đun nhiệm vụ chưa hiện trong 3D (Bạch Đằng 938 không cần).
- Màn dạy chơi đầu tiên (`first_tide`) vẫn là 2D.
- 45 địch (gấp ba mức thường) chồng lên nhau: buồm thủng quanh tướng nhưng lính quanh ông vẫn rối; trong trận thường (tới 14 địch) thì rõ.
- Băng chữ "Chủ tướng tử trận" che một phần cảnh thuyền vỡ trong 1–2 giây đầu.
