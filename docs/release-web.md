# Phát hành bản web (checklist)

Dành cho người đưa game lên mạng. Lệnh dựng trang: `bash tools/build_web.sh` (xuất `build/web`, dựng `build/site`, chép game vào `build/site/play`).

## Trước khi xuất
1. `bash tools/run_tests.sh`, `python tools/check_data.py`, `python tools/check_ui_strings.py` đều không lỗi.
2. `bash tools/smoke_ui.sh vi en` (và `SIZE=844x390` cho điện thoại ngang) báo `SMOKE_UI PASS`.
3. Nén ảnh: `python tools/set_art_import.py 0.4 640` (chất lượng WebP 0.4, chân dung tối đa 640 px). Sau đó nhập lại: `godot --headless --path . --import`.
4. Nội dung đánh dấu bản nháp (các tập `status: draft`, 9 dịp lễ trong `src/data/seasons.json`, bản đồ, thuật ngữ) cần thầy cô hoặc nhà sử học duyệt; xem `docs/review-checklist.md`.

## Cấu hình
- **Liên kết Báo lỗi / góp ý:** điền URL (bắt đầu bằng `http`) vào khóa `wg_report_url` trong `src/data/ui/webguard.json`, cả vi và en. Để `-` thì nút bị ẩn.
- **Màn tải:** `site/web_shell.html` (đã nối trong `export_presets.cfg`).
- **PWA:** bật sẵn; biểu tượng và trang ngoại tuyến nằm ở `site/pwa/`.
- **Chơi ngoại tuyến:** `tools/make_site.py` thay service worker của Godot bằng `tools/sw_template.js` trong `build/site/play` (và bổ sung manifest). Phải đưa lên mạng `build/site`, không phải `build/web` (bản đó không lưu được ngay lần đầu). Lần tải đầu chỉ lưu lõi nhỏ: vỏ trang, rồi `index.wasm` và `index.pck` ngay sau khi game chạy (trang không chờ service worker). Giọng đọc nằm trong các gói nhỏ `voice_<mã tập>.pck` (khoảng 0,2 đến 1,6 MB mỗi gói), service worker **không** tải trước mà lưu từng gói khi game tải nó (tập nào đã nghe thì chơi được ngoại tuyến). Tên bộ nhớ đệm là mã băm của các tệp nên mỗi bản mới có bộ đệm mới; bản mới tải ngầm (chỉ tệp đã đổi) và áp dụng ở lần mở sau.
- **Màn tải và tốc độ:** trang tự trả lời câu hỏi WebGL mà engine hỏi mỗi khung hình (`gl-scissor-shim`; `tools/web_page.py check` chặn bản dựng thiếu nó). `site/warm/` biên dịch sẵn shader trong lúc tải (chỉ Chrome trên Windows); **sau khi đổi phiên bản Godot** chạy lại `node tools/capture_warm_shaders.mjs build/web` rồi dựng lại, nếu không bản dựng chỉ cảnh báo và bỏ phần này. Đổi nhạc trong `src/core/music.gd` thì chạy lại `tools/bake_music.gd`; đổi tranh thẻ thì chạy lại `tools/bake_thumbs.gd`.
- **Điện thoại cầm dọc:** màn tải có lớp phủ "xoay ngang" (bỏ qua được).
- **Máy chủ:** không cần tiêu đề COOP/COEP (bản không đa luồng). Nên bật nén gzip hoặc brotli cho `.wasm` (39,5 MB còn khoảng 10 MB). Các tệp game giữ tên cố định (`index.pck`, `index.wasm`...), nên **không** đặt `immutable`: dùng `Cache-Control: max-age=0, must-revalidate` (kèm ETag của máy chủ) và để service worker giữ bản ngoại tuyến theo mã băm. `tools/make_site.py` ghi sẵn `build/site/_headers` (Netlify, Cloudflare Pages; GitHub Pages bỏ qua). Kiểm tra sau khi đưa lên: `curl -sI -H "Accept-Encoding: gzip" <url>/play/index.wasm` phải có `Content-Encoding` và `Content-Type: application/wasm`.
- **Vỏ web (`site/web_shell.html`):** có Content-Security-Policy dạng `<meta>` (script, ảnh, font chỉ cùng nguồn; `connect-src` cho phép thêm `https:` và `http:` vì địa chỉ trợ lý AI là cài đặt của người dùng và có thể là máy trong mạng LAN hoặc máy chủ riêng; `unsafe-eval` cần cho `JavaScriptBridge.eval`, `wasm-unsafe-eval` cho WebAssembly), cho phép thu phóng bằng hai ngón (đã bỏ `user-scalable=no`; riêng khung game vẫn tự xử lý cảm ứng nên không thu phóng được trên khung), tự tắt âm khi tab/điện thoại bị ẩn (tạm dừng `AudioContext`, không cần mã game), xin `navigator.storage.persist()` một lần sau khi đã chơi 30 giây và chạm lại (không xin khi tải trang), hiện dòng "Có bản mới, tải lại" khi service worker mới đã sẵn sàng, tự kiểm tra bản mới tối đa mỗi giờ khi tab đang hiện, và hiện nút "Tải lại trang" nếu ngữ cảnh WebGL bị mất.
- **Hàm cho mã game (`JavaScriptBridge.eval`):** `window.__swStatus()` (Promise: `ok`, `cached`, `missing`, `failed`), `window.__swFetchBig()` (tải các tệp lớn còn thiếu để chơi ngoại tuyến), `window.__swWaiting` (đang có bản mới chờ), `window.__storageEstimate()` (Promise: `usage`, `quota`, `persisted`), `window.__storagePersisted`.
- **Service worker:** mỗi tệp tải thử lại tối đa 3 lần; tệp nhỏ không bắt buộc lỗi thì bỏ qua (lưu khi trang gọi tới), `index.html` và trang ngoại tuyến bắt buộc; tệp lớn của bản cập nhật lỗi thì giữ bản cũ.

## Kích thước (đo gần nhất)
**Tranh (bản dựng ngày 27/12):** `tools/split_art.py` rút phần lớn tranh khỏi `index.pck` sau khi xuất: 43,2 MB còn 13,8 MB; lần đầu tải (wasm nén gzip + `index.pck`) từ khoảng 53,3 MB còn 23,9 MB (1 MB = 10^6 byte). 547 tranh nằm trong 38 gói `art_<mã tập>.<mã băm>.pck` (tổng 35 MB, gói tập lớn nhất 1,6 MB), tải khi chọn hoặc mở tập đó, và một gói cho bài kế tiếp khi rảnh; trong lúc chờ, game hiện bản thu nhỏ rồi tự thay (`src/core/artpack.gd`). `index.pck` giữ tranh của `FIRST` (ep00, ep11), màn chào, menu, hình trận; dữ liệu `.json` nén trong `data.zip`. Mã băm trong tên giữ cho gói của hai bản dựng không lẫn nhau: đưa lên máy chủ cả thư mục, và giữ các `art_*.pck` của bản ngay trước thêm một lần phát hành (người chơi cũ mở lần đầu sau khi cập nhật vẫn chạy bản đã lưu và gọi tên gói cũ; gói không đổi thì giữ nguyên tên). Bản Windows/Android không đổi. Kiểm tra: `python tests/art_split_tests.py build/web`. Số liệu giọng đọc bên dưới là của bản ngày 23/12.

Đo từ bản dựng ngày 23/12 (1 MiB = 2^20 byte): `index.wasm` 37,7 MiB (9,6 MiB khi gzip), `index.pck` 33,2 MiB, giọng đọc 39 gói `voice_<mã tập>.pck` tổng 37,4 MiB (gói lớn nhất 1,57 MiB) và `voice_manifest.json` 3 KiB. **Lần đầu tải còn khoảng 70,9 MiB** (trước đây 108 MiB khi gộp `voice.pck`); giọng đọc của mỗi tập chỉ tải khi mở tập đó (truyện, nghe truyện, truyện tranh, câu hỏi), và không tải nếu tắt giọng đọc hoặc bật chế độ tiết kiệm dữ liệu (`src/core/voicepack.gd`, `src/core/data_saver.gd`). Gói giọng chia bởi `tools/split_voice.py` (mỗi tệp mp3 đúng một nhóm: mã tập `ep04b`, `guide`; câu hỏi `quiz/q...` theo tập chứa câu đó) và đóng bởi `tools/make_voice_packs.gd`. `VOICE_PACKS=groups|legacy|both bash tools/build_web.sh` chọn kiểu (mặc định `groups`; `legacy` là `voice.pck` duy nhất cũ, game vẫn dùng được nếu máy chủ chỉ có tệp này; cờ `USE_GROUPS` trong `voicepack.gd`). `bash tools/build_web.sh` in bảng kích thước (`tools/size_report.py`) và **dừng** nếu vượt ngân sách: wasm gzip 12 MiB, `index.pck` 14 MiB, vỏ 20 KiB, mỗi gói giọng 4 MiB, mỗi gói tranh 2,5 MiB; số liệu thật nằm ở `build/site/play/build_sizes.json`. Hằng số `CORE_MB`/`VOICE_MB`/`VOICE_PACKS` trong `src/core/data_saver.gd` phải khớp (`python tests/web_shell_check.py --strict-constants` so sánh). Khi đưa lên máy chủ, `voice_manifest.json` và các `voice_*.pck` phải nằm cạnh `index.html`.

## Thử trên thiết bị thật (không tự động được)
- Chạm và kéo cần điều khiển, rung, vùng an toàn (tai thỏ), xoay ngang.
- Chia sẻ, Lưu ảnh, "Cài như ứng dụng" (Android Chrome; iPhone dùng Safari > Thêm vào Màn hình chính).
- Tự tạm dừng và tắt tiếng khi chuyển tab hoặc khóa điện thoại (rồi có tiếng lại khi quay lại); thu phóng hai ngón trên trang tải; gợi ý chế độ nhẹ trên máy yếu; nút loa tắt tiếng.
- Ngoại tuyến: mở một lần, đợi vài chục giây cho giọng đọc, bật chế độ máy bay, mở lại. Đưa bản mới lên rồi mở hai lần: phải thấy bản mới.
- iPhone: Safari có thể tự xóa dữ liệu của trang lâu không mở (nhất là khi chưa thêm vào Màn hình chính).
- Chế độ riêng tư của trình duyệt: phải thấy thông báo "Chưa lưu được tiến trình".
- Safari iPhone, Chrome Android, Firefox, Edge; mạng 4G (thời gian tải lần đầu).

## Quyền riêng tư
Game không thu thập dữ liệu; tiến trình lưu cục bộ trong trình duyệt. Xem `docs/privacy.md` (trang `privacy.html` trên site).

## Khác biệt theo thiết bị (`src/core/platform.gd`)
Khử răng cưa 2D đã tắt (GLES3 chưa hỗ trợ); màn hình tĩnh chỉ vẽ lại khi có thay đổi, để yên 20 giây thì giảm còn 30 khung/giây, mất tiêu điểm còn 15. Trình duyệt điện thoại được coi là bản điện thoại (xem `release-mobile.md`).

## Kiểm tra vỏ web
`python tests/web_shell_check.py` (cần `node` cho phần cú pháp JS và thử service worker bằng `tests/web_shell_sw_test.js`): chỗ giữ chỗ Godot, CSP, viewport, danh sách tệp của service worker, manifest, `_headers`, ngân sách kích thước.

## Việc chờ lead nối (chặn)
- `src/ui/listen.gd` (không thuộc gói giọng đọc): trên web, lần phát đầu của một tập trong "Nghe kể chuyện" im lặng nếu gói chưa gắn, vì `_entry()` lưu `vo=""` lúc gói chưa có. Sửa: trong `play_entry()` gọi `need(id)` của nút VoicePack (`code_of` đổi id thành mã gói); trong `voice_ready()`, khi `in_player`, dựng lại `entries`, cập nhật `seq` cho `cur` (giữ `bi`) để phách kế tiếp có tiếng; hoặc hiện trạng thái "đang tải giọng đọc" rồi mới phát sau `voice_ready`.
