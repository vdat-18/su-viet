# Nhật ký phát triển (ngắn)

## 2026-12-09 (đợt 12, phần chơi)
- Game mới: Khai quật (8 di chỉ, suy luận trên lưới), Đối đáp sứ thần (8 tình huống), Hội làng (5 trò lễ hội, 1-2 người), Hậu cần (8 màn tiếp tế).
- Chiến đấu hai người trên một máy (chip P ở màn briefing hoặc trong Cài đặt; người chơi 2 dùng phím mũi tên hoặc tay cầm thứ hai). Chưa thử với hai người thật.
- Chưa xem bằng mắt; nội dung sử là bản nháp AI (xem docs/research/).

## 2026-12-09 (đợt 11, phần chơi)
- Game mới: Trò chơi dân gian (Ô ăn quan, 3 mức máy + 2 người), Thương cảng (4 thời kỳ, gió mùa), Binh thư bài (48 thẻ, 6 trận), Đúc trống đồng (5 công đoạn), Địa đạo (12 màn), Giao liên (lẻn qua trạm gác, 10 màn).
- Độ khó 4 mức (Dễ / Thường / Khó / Anh hùng); Thường giữ y như cũ. Đấu trường thủ lĩnh: đấu riêng thủ lĩnh từng tập, hoặc chuỗi 3 thủ lĩnh.
- Chưa xem bằng mắt, chưa chơi tay; bot chỉ đại diện cho người chơi. Nội dung sử là bản nháp AI (xem docs/research/).

## 2026-12-09 (đợt 10)
- Sửa menu Khám phá: các mục đợt 9 bị lồng nhầm nên không hiện.
- Tính năng mới: Tìm điểm sai thời đại, Hai góc nhìn (đọc sử liệu), Thế giới cùng thời, Tên xưa tên nay (theo 34 tỉnh thành từ 1/7/2025), Mạng lưới nhân vật, Thử thách đột biến (8 đột biến, không ảnh hưởng tiến độ chính), Chiến dịch trên bản đồ, Đắp đê giữ làng (12 màn), Thư từ quá khứ (24 thư hư cấu), Soạn đố (chia sẻ bằng mã).
- Đo độ khó 8 tập mới: bot thắng gần 100% mọi tập nên không phân biệt được; cần người chơi thử (xem docs/balance-report.md).
- Chưa xem bằng mắt các màn mới; nội dung sử là bản nháp AI, nhiều mục chỉ có một nguồn (xem docs/research/).

## 2026-12-09 (đợt 9)
- 8 tập mới được đăng ký và soát sử (tiền sử Đông Sơn, Champa, Phù Nam - Óc Eo, Nam tiến, Nguyễn 1802, Yên Thế, 1946, 1976-1989): ghi chú nguồn ở `docs/research/`, mỗi tập một luật chơi riêng. Vẫn là bản nháp AI, cần giáo viên và người am hiểu (người Chăm, Khmer) duyệt.
- Tính năng mới: Bày binh bố trận (7 thế trận), Thơ văn xưa (7 văn bản), Nhân - Quả (34 chuỗi), Di tích Việt Nam (40 di tích), Đời sống xưa (60 thẻ), Đố vui nhiều người, Đoán năm (144 sự kiện), Điều khiển (đổi phím, bố cục cảm ứng thuận tay trái).
- Chưa chơi tay, chưa xem bằng mắt các màn mới.

## 2026-12-09
- Mới: màn chào lần đầu, tìm kiếm, sự kiện ngày lễ (nội dung nháp, cần duyệt), phòng tranh, ghép tranh, hành trình, tìm điểm khác, trống đồng.
- Web: tự tạm dừng khi ẩn tab, gợi ý chế độ nhẹ, nút tắt tiếng, lưu ảnh kết quả.
- Dễ dùng: tương phản cao, gamepad A/B, ô chữ dùng được bằng phím, nút cao ≥ 56.
- Sửa lỗi: nút tắt tiếng đổi ngôn ngữ, trống đồng với cần gamepad, mã chuyển máy mất tiến độ mới.
- Chưa thử trên điện thoại / trình duyệt thật.
- Web: giọng đọc tách ra `voice.pck`, gói vào game giảm 60 → 39 MB (chưa thử trên trình duyệt).
- Tìm điểm khác chơi được bằng bàn phím / gamepad.
- Sửa `run_tests.sh`: trước đây chỉ bộ test cuối quyết định đạt/hỏng; nay chạy mọi file trong `tests/`.
- Sửa `build_web.sh` luôn báo lỗi do chép nhầm `web_shell.html` vào trang công khai.
- "Chọn bài" ở menu mở màn Hành trình; danh sách cũ ở nút "Danh sách & tuỳ chọn".
- Gamepad/bàn phím: trống đồng nghe lại bằng R/Y; màn chào giữ nguyên ô đang chọn.
- Bot chơi đủ 30 tập: thắng hết, 0 lỗi script.
- Sửa bố cục tràn đáy ở đố bản đồ và tủ trang phục (quét mọi màn, 2 cỡ, vi/en).
- Ngày lễ: đáp án xáo trộn, không phải cuộn mới thấy; đoạn trích tìm kiếm ngăn cách rõ.
- Ngày lễ: làm xong câu đố là thấy huy hiệu ngay.
- Sửa lỗi web: giọng đọc gọi trước khi `voice.pck` tải xong bị câm cả phiên.
- Sửa ngày Tết 2030 (2/2 theo lịch Việt Nam, không phải 3/2); đã tính lại cả bảng âm lịch 2026–2030.
- Web: màn Nghe kể tự cập nhật khi giọng đọc tải xong.
- Phòng tranh: đọc to bằng R / nút Y; cập nhật khi giọng đọc web tải xong.
- Đã đăng GitHub Pages. Thử trên trình duyệt thật, sửa: ký hiệu thành ô vuông (thêm phông dự phòng), giọng đọc không tải được (gzip).
- Tính năng mới: "Chơi gì cũng được", Sổ nhãn dán, Tô màu (5 tranh).
- Web công khai không còn gọi tới 127.0.0.1 (trợ lý AI cục bộ).
- "Trò chơi nhỏ" nay có đủ 9 trò (thêm ghép tranh, tìm điểm khác, trống, lật thẻ, tô màu, nhãn dán).
- Lag trận ep01: lau sậy vẽ gộp, lệnh vẽ 865 -> 194 mỗi khung hình.
- Soát cốt truyện 30 bài (câu cần thu lại: docs/thu-am-lai.md).
- Mới: Dòng chảy lịch sử + chuyện trước/sau mỗi bài, Xây làng Việt, Chèo thuyền qua dòng sử.
- Chỉnh riêng mobile/web/app (core/platform.gd); build Windows được, Android còn thiếu SDK.
- Mới: Học theo lớp, Truyện tranh cho bé, Nhiệm vụ tuần; web chơi được offline và nhắc xoay ngang.
- Tối ưu vẽ trong trận (gộp bóng, chấm, mũi tên; HUD cập nhật thưa hơn). Chưa kiểm bằng mắt.
- "Chuyện tiếp theo" hiện ngay ở màn thắng; Truyện tranh cho bé và Học theo lớp lên trang Khám phá.
- Giảm giật trên web/điện thoại: vẽ ở độ phân giải CSS thay vì 2-3 lần.
- Tạm ẩn phần giáo viên/lớp học (công tắc core/features.gd SCHOOL, tools/make_site.py SCHOOL); game hướng tới mọi người.
- Thêm 5 màn nhẹ: Tên nước và kinh đô, Tên đường quê em, Tiếng xưa (nhạc cụ), Đổi năm Can Chi, Em giống nhân vật nào (trong Khám phá).
- 5 trò chơi mới: Canh nước Bạch Đằng, Hành quân, Nỏ thần Cổ Loa, Giữ thành, Bày binh (Khám phá > Xem thêm > Chơi).
- 4 trò mới: Chạy qua các thời đại, Gói bánh chưng, Thám tử sử, Nhập vai một ngày xưa (Khám phá > Xem thêm > Chơi).
- Vòng 14: Chơi gì hôm nay?, Đoán chữ Sử Việt, Thẻ khoe thành tích, Chuyện trước giờ ngủ, Tiết kiệm dữ liệu, trang riêng tư; nút cao tối thiểu 56 px.
- Vòng 14b: Dạo Hoàng thành; tools/layout_audit.gd (kiểm bố cục trong SubViewport).
- Tập viết chữ xưa (10 chữ Hán đơn giản, xem nét / tập viết / đoán chữ).
- Vòng 15-16: Ghép ba, Gộp qua thời kỳ, Nối chữ, Làm truyện tranh, Ai là triệu phú Sử, Xếp khối xây thành, Nặn gốm; Khám phá chia nhóm + tìm nhanh + gần đây; bớt vẽ lại mỗi khung hình.

## Round 17 (audit, fixes, fact-check, six new features)
- Audit (9 read-only agents) then 12 owners with independent review: save safety (atomic write, .bak/.bad recovery, type repair, fewer writes), battle perf (LOS cache, cached world decoration; land maps -19..40% frame cost), screen perf (bounded texture LRU, gallery virtualised, no more HomeStrip double add), focus/a11y (briefing focusable, touch targets 274 -> 27 small), web shell (persist, audio pause, CSP, size report), 113 art files to lossy (-8.1 MiB imported), share-card crash fix, perf_check tool.
- New: Quê em, Triều đình, Phụ nữ trong lịch sử, Các dân tộc, Biển đảo, Dạy bạn Nhí; confidence rating logic (opt-in, no settings checkbox yet).
- Fact-check pass over rounds 10-12 content, Court, Home province, heritage, daily life, poems: corrections and deletions logged in docs/research/*.md. Still AI drafts needing teacher review.
- Open: web build not re-exported, battle draw order not looked at, save_recovered toast and transfer warning not wired to UI, cfw settings checkbox missing.
- Web export run for real (53 s, 108 MiB total, budgets OK); the game boots and shows the intro in a browser. Service worker could not be verified in the in-app browser (it refuses registration); test on a normal Chrome before release.

## Rounds 18-19
- Round 18: reforms_compare, vn_world, heritage_passport, what_if. Round 19: tour_mode, ho_chi_minh, listen first-play fix.
- Web narration is now 39 per-episode voice packs (0.2-1.6 MiB each) fetched on demand; first visit fell from 108 to 70.9 MiB. Checked in a browser: manifest and the guide pack download on demand. Offline replay, the service worker and audio playback still need a test in normal Chrome.
- Battle renders correctly on web; fps could not be judged (software WebGL in the in-app browser).

## Round 20 (bug fixes, leaks, colour-blind palette, Timeline Twist)
- Independent review of rounds 17-19 found 16 real bugs; all fixed (save recovery from empty file, playtime leaking between pupils, platform defaults after profile switch, CSV deletion, transfer type changes, narration pack restart loop, story first-beat voice, bedtime Space, gallery focus, data-saver size, manifest retry, briefing focus after click, passport stamp).
- perf_check: battle HUD orphan node freed, picquiz open 2.8 s to 0.1 s; perf_check now 6 passes and tolerates bounded texture-cache growth.
- Colour-blind palette option (pal_mode, default unchanged): marks and ally rings follow it; quiz feedback, HP bars and run/coop flashes still to adopt Palette.color.
- Timeline Twist (tt_): place event cards into a year-sorted row against a bot or hot-seat; deck from today.json true events with exact years only. AI draft, needs teacher review.
- Still needs a real-Chrome check (docs/chrome-check.md): smoothness, service worker, offline, audio.

## Round 21 (map_trail, proverb_hist)
- "Tôi là ai?" was NOT built: it duplicates the existing whoami screen.
- map_trail (mtr_): follow 4 marches on the sketch map; stops are existing places.json entries; disputed stops labelled; Sầm Nghi Đống death cause left out.
- proverb_hist (prh_): match 12 sayings to a person or event; sources and confidence shown; 2 single-source entries flagged. AI drafts, need teacher review.

## Round 22 (battle frame cost)
- Measured in a hardware-GPU Chromium (Iris Xe): ep00 battle ran 13-16 fps with the main thread ~100% busy; the earlier "software WebGL" explanation was wrong.
- Battle no longer redraws the ground/player/overlay every frame; army redraws on movement or at 20 Hz; per-frame polygon meshes replaced with batched quads (DrawKit.disc/ring/circle_line/tri). Native script cost was small, the win is in GL submission.
- Re-measured on the rebuilt web export: 48-51 fps idle and moving (same machine, same episode). Service worker activates and the game boots offline from cache.
- Ring textures are anti-aliased and built on first use; watch for a hitch.

## Round 23 (family_quiz, mini_museum, chain_react)
- family_quiz (fam_): cooperative pass-and-play quiz, adult hint worth 1 point; overlaps duel/party but is co-op; hints can still leak in about 7% of questions (reviewer note, labelled draft).
- mini_museum (mmu_): curate 6 episode illustrations into 3 era rooms; spanning episodes (ep04b, ep04c) never offered.
- chain_react (chr_): pick what came before and after a middle event in 8 sourced chains; every wrong option has a "wrong because".
- All AI drafts needing teacher review.

## Round 24 (day_in_life, sound_clue, year_ladder) + web idle fix
- Web: Godot web has no real sleep, so Engine.max_fps and low-processor sleep spin-waited; the frame cap is now 0 on web and low-processor sleep 0 (platform.gd web_fps): static screens went from 0.7-1.0 to ~0.03 s/s main-thread script time.
- day_in_life (dil_): role-play walk through 5 moments, 4 roles, no score; Lý role fixed at about 1080.
- sound_clue (snd_): identify shipped sounds; text mode for muted devices; sound names are the game's own effects.
- year_ladder (yld_): which came first, 12-rung ladder from exact true years.
- All AI drafts needing teacher review.

## Round 25 (century_clock, map_legend_reader, ask_the_source)
- Scouted gaps against the 2018 history curriculum skills: century/BC-AD arithmetic, reading a map legend and directions, asking questions of one source.
- century_clock (tky_, puzzle), map_legend_reader (ldo_, lookup), ask_the_source (hqs_, creative). All AI drafts needing teacher review; century convention only partly sourced.

## Round 26 (independent bug hunt + automatic idle detector)
- Bug hunt over rounds 20-25 and the battle/web perf work (find -> refute): 12 real bugs fixed. Highlights: family_quiz hint leaked the answer in 19 of 327 questions (case-sensitive blanking); Ready/answer double-tap; warn colour unreadable as text in colour-blind modes (new `Palette.text_color`); HUD plates baked at 1x looked soft at 1.5x/2x (now baked at 2x, atlas 1024x512); year gaps across BCE/CE off by one; sound_clue ignored mute; ask_the_source counted the author's century as the event's.
- Web: static screens that were not on the hand-kept IDLE_SCREENS list burned 0.4-0.8 s/s of main-thread script time. `Platform` now scans the current screen tree (`scan`, `screen_busy`): `_process`, running tween/timer/particles/animation or TIME shaders keep it busy, otherwise it rests (low-processor mode). ALWAYS_ACTIVE: run, story, listen, certificate. Screens may also report `platform_idle()`. About 40 screens went from ~0.45 to ~0.1 s/s; real-time screens (drum, jigsaw, blitz, river) unchanged.
- Not verified: audio, phones, 120/144 Hz, tween smoothness while playing era_runner/bedtime/brush_write/citadel_walk.

## Round 27 (source_types_lab, script_story, in_tranh_dong_ho)
- `source_types_lab` (puzzle): sort 12 sources into artefact / written / oral / pictorial, check what each can and cannot prove, rank sources by closeness in time. `script_story` (lookup): Han, Nom, quoc ngu rooms with tile puzzles; the Nom decompositions are labelled "unverified". `in_tranh_dong_ho` (folk): layered woodblock printing with ink coverage and registration; print order is a game rule, not a historical claim.
- Scout -> build -> independent review -> fix: review found a mis-dated Toan thu claim (removed), answer leaks, score farming on replay, an inconsistent colour-order rule, colour-only feedback, 844x390 overflow, double-tap hazards. All fixed; reviews' unverifiable items are listed in each docs/research file. AI drafts, teacher review needed.

## Round 28 (wide phones)
- Real-pixel check at 844x390 showed the 1280x720 "keep" stretch letterboxed wide phones (bars of ~76 px each side, text at 0.54x). Stretch aspect is now "expand" via `UI.fit_canvas`: 16:9..2.4:1 fills the width, wider is capped at 1728x720, narrower/portrait keeps the old letterbox, battle (`run`) always stays 1280x720 so a wide view cannot show extra map. Menu status cards fit at 844x390. Menu has initial keyboard focus.
- Headless Godot renders no pixels, so layout checks need the web build (Playwright). Not verified: notch insets, portrait, scenes with their own fixed canvas other than run.

## Round 29 (nong_lich, hoi_chuyen_ong_ba, hai_nua_ban_do)
- `nong_lich` (folk): a lunar year on a Red River delta farm over 24 solar terms; abstract resource levels only, no invented yields; proverbs are flavour lines; Champa rice is labelled unverified. `hoi_chuyen_ong_ba` (story): interview an elder with gentle prompts and a neutral "what historians say" card; notes stay on the device, no names/addresses/phones, privacy page updated. `hai_nua_ban_do` (puzzle): two-person describe-and-place map game scored by region.
- Built via scout -> build -> independent review -> fix pipeline; all reviewer issues fixed or listed in docs/research. Not verified: 844x390 pixels, album wiring of the oral-history stamp.

## Round 30 (readable gold text)
- `UI.GOLD` (#d9a12b) was used as text on the paper background at ~1.9:1. New `UI.GOLD_TEXT` (#705314, 5.8:1 on paper, 4.8:1 on dark paper); 142 text uses across 53 screens switched, fills/borders/stars/dark panels keep GOLD. `Palette.text_color("warn")` in default mode is now darkened to 4.5:1 too (default-mode warn text looks slightly darker than before).
- Flaky `hai_nua_ban_do_tests` fixed (waits out the tap guard on a loaded machine).

## Round 30b (second bug hunt: canvas, idle detector, round 29)
- Wide-canvas change: no confirmed bug. Idle detector: campaign_maps/battle_puzzle no longer claim "idle" while animating (keep-awake and 60 fps preserved), a screen saying "busy" now beats IDLE_SCREENS, scanned screens stay busy 1.5 s after the last activity (particle tails). Oral history: progress survives leaving to a link (static holder), delete-saved needs a second tap, privacy filter handles `, / _` separators, "(at)", "dot com" and exempts dot-grouped money. Transfer carries `hnb_region_stars`.
- Not fixed: hai_nua_ban_do pad swallows touch drags on phones (needs real-device check); web idle cost not re-measured after these changes.

## Round 31 (core game: combat, builds, flagship boss, next goal)
- Combat: per-weapon finisher, dash strike, perfect-dodge counter, charged special, telegraphed archer shots and heavy slams. Builds: boon cards with tags and duos, an opening pick, rerolls. Flagship bosses: three-phase fights for ep11 (938) and ep17 (1288); their moves are game design, not history, and are labelled so in battle. Next goal: results show ranked goals, loss cause and seals. Audit: `docs/research/studio-audit-2026.md`.
- Review fixes: taps under cards, quiz or pause no longer arm special / dash / stake; heavy slam follows contact damage (episode rules, endless); card damage counts as the hero's kill; results ignore Space / Enter / A briefly; card panel takes focus, keys 1/2/3 and gamepad A; touch layout (boss bar, dialogue box, practice panel, Ready button, toasts, larger cards); briefing difficulty key is T (D moves right). One finding was not reproduced: a dash cannot start during the spear lunge.
- Not verified: pixels on a real phone or browser (headless layout checks only), web export, a physical gamepad, hand-played balance (the bot is not a human), audio. All new history text is an AI draft needing teacher review.

## Round 32 (land flagship bosses, boss figures, special key)
- Three land flagship fights (ep16 Sogetu, ep18 Liu Sheng, ep21 Sun Shiyi); health per weapon; ep00 has no quiz after wave 1; bosses that stall pathfind and leap walls after 5 s.
- `boss_art.gd` draws land and hazard bosses (game illustrations, not portraits); hazard bosses use warned area attacks and lunges. Boss name carries a true / legend / fiction badge; story beats too.
- Special attack is rebindable (default Q) and works for co-op player 2. ep11 cards corrected against both chronicles (docs/research/ep11-bachdang-938.md).
- Review fixes: the badge wrapped one letter per line and had no visible box; a fleeing commander showed the old sprite; stunning a land commander triggered the ship's counter-burst.
- Checked: boss_art, run_boss, boss_moves, boss_rush, coop, special_key, keymap, story_badge, combat_logic tests pass. Bot (ts=8): 41 of 42 runs won, no script errors (one loss: ep17, bow); flagship boss fights 38-125 s. Web build screenshots: ep11, ep16, ep18, ep21, ep23b boss fights.
- Not verified: hand-played balance (the bot is not a human), real phones, gamepad, audio, sweep / charge warnings seen close up, Chi Lang ambush pacing by eye. All history text is an AI draft needing teacher review.

## Round 33 (combat readability and shared meter)
- Boss rests of 0.8 s or more and drum stagger show a gold ring, shrinking bar and "Opening!"; the boss bar has two phase ticks. A full meter names the special key on the meter (no key on touch); health pulses below 30%; hazard-boss wind-ups no longer take attack tokens. Player 2 hits charge the shared meter; sweep and lunge apply knock_mul.
- Visual check (web build, 1280x720 and 844x390): How to fight, mastery, ep21 battle and boss duel. One defect fixed: long objective text made the top-right HUD panel cover the phase panel or run off screen; it now wraps and the order buttons move below it.
- Not verified: real phones and touch HUD pixels (desktop browser only), gamepad, audio, hand-played balance, co-op meter play, the full-meter label and low-health pulse on screen, phase 2/3 boss warnings. The boss duel was viewed with a temporary local build switch (removed, rebuilt). Small Vietnamese grey text at 844x390 is hard to read (not changed).

## Test runner and frame-time budget (backlog 1.4)
- `tools/run_tests.sh`: skips `tests/_*.gd`, stops a hung suite after `SUITE_TIMEOUT` (600 s), and writes a `lang=vi` save into a fresh test profile (a fresh profile picked English on Windows).
- `tests/support/wait.gd`: the story-skip, family-quiz and map tests wait for a state instead of sleeping.
- `tests/battle_budget_tests.gd` (also run by `tools/perf_check.sh`). Baseline, headless on the dev PC, median per call, 15 enemies + 3 allies -> 60 + 12: enemy update 0.46 -> 1.84 ms, army 0.13 -> 0.66 ms, HUD 0.12 -> 0.11 ms (ratio 3.7). Only the ratio (limit 14) is asserted. Not measured on a phone or in a browser; drawing is not included.

## Round 34 (fair fights, voiced flagships, phone quiz, first minutes, champions, results voices)
- Battle: losing focus pauses; the step is capped at 0.1 s and shots are swept along it; damage to the defend target follows difficulty. Optional `elites` / `events` / `secrets` hooks, a boss `hold_end` query, barks that rotate and an `after:<episode>` line (docs/modules.md).
- Flagship phase 2/3 and first-snag lines (ep11, 16, 17, 18, 21); extra ep17 tide barks. Unrecorded AI drafts, teacher review needed (docs/thu-am-lai.md).
- Quiz panel: larger text on phones, scrolling body, Continue always on screen. First run asks one language or both; the first briefing shows goal, map, legend and Start only.
- Champions (game mechanic): from wave 2 one enemy per wave has an affix; its kill gives a heal or a card reroll. Results: the commander's sourced fate after a win, a companion line marked as fiction after a loss.
- Integration fixes: water-battle ships (already armoured) no longer draw the "Guarded" affix, which did nothing for them; the champion name is larger and drawn above other soldiers; `tools/check_data.py` knows the `boss3` / `snag` bark keys.
- Checked: all suites pass; perf_check passes (162 routes, crowd ratio 3.0); bot battles ep00, 01, 02, 04, 11, 15, 16, 17, 18, 21, 25 ran with no script errors. ep01 lost its village in 2 of 14 bot runs, and in 2 of 16 with champions switched off in a scratch copy, so champions are not the cause. Web build viewed at 844x390 and 1280x720: first run, short and full briefing, quiz before and after answering (daily), in-battle quiz and cards, results win and loss, champions, an ep17 tide bark.
- `check_data.py` and `check_ui_strings.py` still report errors, all missing `bch_` strings of the unfinished bai_choi screen (owned by another session; left alone).
- Not verified: real phones and touch pixels, gamepad, audio, auto-pause in a real browser or app switch, hand-played balance (champions especially), flagship phase and snag lines on screen, the in-battle quiz opened at phone size, the boss end hold (no module implements it yet).

## Round 35 (denser waves, more boss fights, events, caches, goodbyes, Easy offer)
- Waves (2.1): opening, reinforcement and final push with a horn and an entry arrow; more but weaker light soldiers from wave 2 (never on Easy, in the first battle, at a rampart or in a boss wave).
- Boss fights (2.2): ep00, 02, 05, 10, 12, 13, 19c, ending "Opponent defeated - a game result, not history". ep07 left out (its rule wounds the boss first).
- Events (4.2): at most one per battle (supply cart or raft, free an ally, flanking party), labelled "Game event". Hidden caches (6.2): larger maps, once per episode, ask how far a card can be trusted.
- Story (5.2): "Previously" ribbon; fiction goodbyes appended to 11 outros (unrecorded, teacher review, docs/thu-am-lai.md). Results (5.3): after two losses in a row, an optional "Play this one on Easy".
- Integration fixes: ep02's new boss fight lost the citadel in 11 of 12 bot runs (before: 0 of 12), so a small fight's commander now goes for the hero and does no contact damage to the defended place (20 of 20 wins). Soldiers pinned between rocks and a bank left ep27 unfinished (4 of 20 runs on the old code too); after 5 s without headway they now wade through (24 of 24 finished). The cache panel showed raw `[i]` tags, had small text on phones and no focus. Battle toasts ran under the top-right panel (narrower now). The short lesson plan no longer swaps a history page for a goodbye.
- Also fixed: a land commander whose goal was an ally marched at him without ever attacking and could be pinned for minutes (ep21 bot runs of 1300 s or no end; after the fix 16 of 16 finished in 113-157 s). Older than this round.
- Checked: all suites, perf_check (162 routes, crowd ratio 3.4), bot battles on all 38 episodes (one loss, ep17; 7 of 8 reruns won). The only check_data / check_ui_strings errors left are the unfinished bai_choi strings (another session's). Web build at 1280x720 and 844x390 with temporary local switches (removed, rebuilt): entry arrow, general and tiger boss, phase and defeat banners, cart, ally and flank events, cache panel, ribbon, goodbye, Easy offer.
- Not verified: real phones and touch, gamepad, audio, hand-played balance (waves, new boss fights, event timing; the bot does not pursue cart or ally events), the raft on water and the reinforcement horn on screen, a cache found by dashing in play (the panel was opened by a switch), the Easy button clicked through.

## Round 36 (records after the wave, boss fall hold, history audit, smaller web pack, keyboard and gamepad)
- Records (3.1): a card picked up in a fight shows only title and badge; its text waits for the end of the wave. Results gain "Look again" for missed quiz questions. Campaign wins and losses skip the panel.
- Boss fall (3.2): a flagship or land flagship win holds about 3.5 s (skip after 1 s) before the outro.
- Audit (7.1): small wording fixes (ep11, ep17, fate banner, escort event); review sheet for a teacher in docs/can-giao-vien-duyet.md.
- Web (7.2): JSON indentation is stripped inside index.pck (about 0.7 MB). Keyboard / gamepad (7.3): quiz and cache panels.
- Integration fixes: the pause menu focused nothing and Start / Esc did not resume (a gamepad could not leave it); up / down now scrolls record text; toasts moved with the camera on larger-than-screen maps and left the screen (older than this round; they now have their own canvas); toasts and HUD covered the boss fall banner; the land escort is two porters with a shoulder pole, not a wheeled cart; ep17 boss line now says the Yuan fleet is retreating down the river.
- Checked: all suites; perf_check (162 routes, no problem routes); bot battles ep00, 01, 02, 11, 15, 16, 17, 18, 21 and the escort event, no script errors, all won. Web build at 1280x720 and 844x390: held records, keyboard scroll, quiz, pause and resume, results "Look again", boss fall (ep17, ep18), toasts on a large map and menu, porters. Screens were reached with temporary local switches (removed, rebuilt).
- Not verified: real phones and touch, a physical gamepad, audio, hand-played balance, the cache panel in the browser this round, the boss fall with a played kill (the switch forced it), a skip by tap during the fall in the browser. Seen, not changed: the portrait "turn your phone" banner and the fade between screens probably shift with the camera on large maps too. All history text is an AI draft needing teacher review.

## Round 37 (shield bearer and charger, skill side goals, balance and sound measurements, phone menus)
- Enemies (4.1, game mechanic): light soldiers with a `foe` role, shield bearers on wave 2 and chargers on wave 3, never in the first battle, at a rampart or with a boss. Battles with only two waves (ep21) get no charger.
- Side goals (6.3): the briefing offers the episode goal or one of two skill goals (perfect dodges, finisher kills, boats held on stakes); +15 merit and a permanent mark per episode, no streaks.
- Balance report (`tools/balance_matrix.sh`, `docs/research/balance.md`): measured on round 36, so without the new enemies; no suggested change was applied. Sound report (`tools/audio_report.py`): 566 sounds, no clipping or silent files, nothing changed.
- Phone menus (8.3): timeline, main menu and settings slider sizes; `tests/phone_menu_tests.gd`.
- Integration fixes: at 130% text the timeline play buttons went below the screen (now pinned); skill goal buttons 56 units high; shorter shield bearer tip; the results goals showed "10%%" instead of "10%" (older than this round).
- Checked: all suites (the edited areas rerun after the fixes); perf_check (162 routes, no problem routes, crowd ratio 3.1); 15 bot runs (ep00, 02, 05, 11, 13, 15, 16, 17, 19, 21, 27, with skill goals, hard, oar and co-op), no script errors, all won. Web build at 1280x720 and 844x390: briefing goal choice, results with a new mark, shield arc on land and water, charger warning line, timeline, menu, settings. Battle screens were reached with a temporary local switch (removed, rebuilt).
- Not verified: real phones and touch, a physical gamepad, audio, hand-played balance (the bot rarely lets a charger get close: many runs had no lunge), a guard break and the recovery ring seen in the browser, the final shield tip and "10%" text on screen, balance with the new enemies. Timeline at 130% text shows only a short piece of the episode description and the cards scroll.

## Round 38 (phone battle HUD, balance re-measure, old saves, soak test, two players)
- Phone HUD (5.1): the controls practice rings the stick, attack or dash button (still with reduced motion); the touch hint is 28 px on its own plate; the generic wave hint shows only on wave 1 while fewer than two battles are finished.
- Chargers (game mechanic): longer reach (270), speed 1.1x, HP 3.0x, they leave squad ranks and arrows no longer stagger them. Bots had almost never seen a lunge; now 0-4 per battle.
- Balance (9.1, `docs/research/balance.md`): re-measured on round 37, BEFORE the charger change above. No clear change from shield bearers and chargers; no data change applied.
- Old saves (9.5): a save in the 34b674e shape loads with nothing lost; wrong-typed keys, language and profile numbers no longer crash (`src/core/save_schema.gd`: a save key that changes type must be updated there).
- Soak (9.6): 80 battles and 80 screens in one process; nodes and orphans stay flat, objects and memory rise for 7 rounds (about 11 MB) and then level off; cause not identified.
- Two players (9.7): player 2's perfect dodges count, shots are swept, event heals reach both heroes, the cache hint works for player 2. Still player 1 only: champion heal and fire circle target, flagship bosses may chase a downed player 1, rescue objectives, rule damage reductions.
- Integration fixes: the phone hint plate stayed under the upgrade cards (now hidden); the touch practice no longer says "left circle" / "on the right" (wrong for left-handed layout) or "Press Esc" when it ends.
- Checked: full suite (160 suites passed; touch_hud, hud_cue, first_minutes rerun after the last two edits); perf_check (162 routes, no problem routes, crowd ratio 3.0); bot battles ep00, 02, 05, 11, 13, 16, 17, 18, 21, 27, co-op ep00/11/21 and touch HUD ep15/16, no script errors, all won. Web build at 844x390 (emulated touch): practice ring steps, hint plate on water and land battles, hidden under cards; 1280x720 desktop: practice box and hint.
- Not verified: a real phone or finger, physical gamepad, audio, hand-played balance (chargers especially), the charger lunge seen in the browser after the change, left-handed layout in the browser (headless test only), two players played by two people. `check_data.py` / `check_ui_strings.py` errors left are only the unfinished bai_choi strings (another session's).

## Round 39 (risk choice, two-player gaps, wording pass)
- Risk choice (6.1, game mechanic): after the card, Steady or Bold. Bold adds about 40% enemies to the next wave; getting through it pays 12 merit and puts a rare or duo card in the next offer, if one is left. Not in short, boss-only or mutator runs, the first battle or before the boss. Also asked at the opening pick. In tide battles, outlasting the ebb counts as getting through. The two-player special-attack gamepad binding is restored on leaving a battle.
- Two players (9.8): champion heal and fire circle treat both heroes, flagship bosses leave a downed player 1, player 2 can rescue villagers. Rule damage reductions remain player 1 only.
- Wording (9.10): small fixes in foes, skill goals and learning strings; teacher sheet now 219 lines.
- Integration fixes: the bilingual Steady / Bold buttons read as one block (the other language is now small under each button); "công" is "công trạng"; "Clear it" is "Get through it".
- Checked: all 161 suites (panel suites rerun after the last panel edit); perf_check (162 routes, no problem routes, crowd ratio 3.2); bot battles ep00, 11, 16, 17, 21, co-op ep01, 05, 11, 16, 17, and always-Bold runs ep02, 11, 15, 19c, 21, no script errors, all won. Web build at 1280x720 and 844x390: card then Steady / Bold, Bold starts the wave.
- Not verified: real phones and touch, a physical gamepad, audio, hand-played balance of Bold (reward size, enemy count), two players played by two people, the champion, boss and rescue changes seen on screen, the "paid off" toast and the changed skill-goal and results strings in the browser. `check_data.py` / `check_ui_strings.py` errors left are only the unfinished bai_choi strings (another session's).

## Final review fixes
- Fixed: co-op restart kept the old input layout; progress codes now carry mastery, skill marks and secrets; phone swipes scroll the collection, results and cache cards; the Bold reward and event success messages wait for the next wave; gamepad label for the special; champion health in the ep18 ambush and the firebrand's hidden-hero rule; disputed wording of the 938 puzzle (teacher sheet 220 lines).
- Checked: event, elite, mastery, secret, risk_choice, save_safety, special_key, battle_puzzle, coop, old_save tests; bot battles ep02, co-op ep11 and ep18, all won, no script errors. Not tried: real touchscreen, physical gamepad, the messages seen on screen.

## ep22 balance (bot)
- Wave 3 of ep22: archers 3 -> 2, heavy 2 -> 1. Bot median damage, 8 runs: Easy 67% -> 48%, Normal 90% -> 65% (before: 3 runs). Game balance only; no history change. Hand playtest needed.

## UI wave 1 (kit, helpers and unwired parts)
- Visible now, on every screen: carved block buttons with a side band, gold focus ring, indigo pressed / selected state, lighter sheets with a red plate, misprinted titles, drawn icons, coin sliders, tick / cross switches. New phone saves start at 115% text.
- Built but NOT wired into any screen yet: title scene, HUD plates and sprites (`hud_skin`, `battle_hud_fx`), hit effects, upgrade card faces, result print, Explore parts, truth badges.
- Integration fixes: sheets have more room at the bottom (buttons lay on the red rule); the scrollbar keeps off the content; the two timeline drop-downs reach each other with left / right; the smoke driver finds the Back button by its mark.
- Checked: full suite once, before the last kit edits (3 failures: the wave cap in `combat_logic`, a time limit in `folk_games`, `keymap`; all three pass alone on a fresh save); 34 layout and focus suites and the kit suites rerun after the last edits. Smoke at 1280x720 and 844x390 (vi, en), plus big text and low effects at 1280x720, against the previous commit: same number of small targets, nothing newly cut off, two overlong labels fixed; one Journal button is newly out of reach by arrow keys (Tab works). perf_check: 162 routes, no problem routes, open times level with the previous commit in alternating runs. Web build seen at 1280x720 and 844x390 in headless Chrome (menu, first run, Explore, settings, timeline, shop, codex, Blitz, memory, briefing, results).
- Still looks wrong (screens not repainted yet): the muddy title-screen subtitle; the chosen VI / EN button looks disabled; Explore is one beige grid; the shop has an ornate frame per row; amber text on tan in the codex filters; `<` `>` as text arrows; all chosen answers are red in the first run; timeline at 1280x720: the coin counter wraps and the play buttons are cut at the fold (older than this wave); at 115% text the English era plate breaks "Domination".
- Not verified: a real phone or finger, gamepad, sound, high contrast and easy-read looks, the unwired parts in the engine, battle in play after this wave.

## UI wave 2 (title, battle HUD, cards, quiz, results, Explore, journey, timeline)
- Visible now: living title scene with one red Start / Continue, the rest as smaller coloured buttons and a "Today" tray; three-step first run with picture cards; Journey as a paper map; the year ruler with buttons beside it and a drawn key; Explore with a daily pick, two-line captions, shelf cards and a search count; timeline cards on a string.
- Battle: lacquer HUD plates, wave pips, framed minimap, new hit marks and numbers, danger frame, boss plate, wave-clear seal; boon cards with rayed picture bands, Steady / Bold cards, quiz sheet with Ong Su's portrait, pause sheet with key caps, results print with a seal.
- Final pass, after reading the shots: battle messages take the place of the wave hint and at most two show (they covered up to half the height of the fight); the boss plate thins when the hero or the boss is behind it; a record's truth label has its own line during a fight; the first card on the year ruler fits above the fold in Vietnamese; the Explore search cursor stands after the text.
- Camera guard: in one web battle (ep05, 1 of about 30) the camera never took over, so the hero was off centre and the minimap frame was wrong. The cause was not found and it did not come back in 8 repeat battles before the guard was added. `run.gd` now makes the camera current again when that state is seen; the guard itself has never been seen working.
- Checked: full run of 182 suites: 180 passed, 2 failed (`learning_moment`, caused by an edit made during the run, fixed; `screen_perf`, one screen opened in 1295 ms while the machine was busy); both pass alone, and 17 suites near the last edits were rerun, 0 failed. Smoke at 1280x720 and 844x390 in vi and en: 184 screens each, no engine errors, small targets 22 and 218. perf_check: 162 routes, no problem routes, slowest smallest open time 112 ms, crowd ratio 3.0. Web build made (index.pck 35.6 MB, inside the budget). 105 pictures in headless Chrome, both sizes and languages; all but the first-run picture come from a scratch copy with a driver that jumps to a state and pins health.
- Still looks wrong: on big maps a boss at the top edge is hidden by the top plate and a long tip; on phones a boat at the right edge sits under the thumb buttons; the English wave hint can start its second line with a dot in the web build; the English year-ruler card is still cut at the bottom at 1280x720; two Explore captions trim; the Champa and Funan lessons use plain placeholder scenery; phone battles have black side bars.
- Not verified: a real phone or finger, a physical gamepad, sound, hand play and balance, the new looks at 130% text or with high contrast on screen, frame rate on weak phones (33 to 61 fps in Chrome on this PC, with other jobs running). `check_ui_strings.py` errors left are only the unfinished bai_choi strings (another session's).

## UI wave 3 (story, briefing, collections, settings, shop, mini-game shell) and battle speed
- Visible now: stories on a paper scroll with gold rollers over uncropped paintings; the briefing as a plan with the episode picture and a map key; album stamps and medals, Chronicle, commanders and weapons, training hall and shop repainted; six-tab settings with a live preview card; one shared shell (header, rules card, result card with seal) on about 100 mini-games.
- Speed: the start page answers the WebGL question that made Chrome wait on every frame; music loops, small pictures and shader hints are ready-made; battle scripts load ahead; overlays, banners and health bars redraw less often; short hits no longer freeze the picture (this changes how a hit feels).
- Measured in headless Chrome on this PC (Iris Xe, 1280x720, 35 s, two alternating runs each, wave 2 build -> this build): ep02 48 and 52 fps -> 60 and 60, frames later than 25 ms 251 and 121 -> 11 and 8, longest frame 304 and 260 ms -> 92 and 83 ms, script time per frame about 17-18 -> 6-7 ms. ep11 was already at 60 fps; script time about 12 -> 4.5 ms. First run -> story still has one frame of 189 ms; story -> first battle 70 ms.
- Final pass: a low empty part of a rules card takes a strip of the game's picture; the date in the Trading Ports era button no longer breaks in the middle; English "You's turn" on the timeline game is now "Your turn".
- Checked on the final sources: all 202 suites, 0 failed (four side by side, own save folders). Smoke at 1280x720 and 844x390 in vi and en: 201 screens each, no engine errors, small targets 22 and 74. perf_check: 162 routes, no problem routes, slowest smallest open time 136 ms with other jobs running (85 ms in the earlier run). Web build made: index.pck 35.4 MB, first visit 73.1 MB, inside the budgets. 216 pictures (72 in each of vi 1280x720, vi 844x390, en 1280x720) from a scratch copy with a test driver, looked over on contact sheets, about 20 at full size; nine end screens are staged states. On the real build only the start page and the timed battles were opened.
- Still looks wrong: episodes ep00, ep04b, ep04c, ep10 and ep16 onward have flat placeholder pictures, which show in stories, album, Chronicle, Sort the sources and Spot the difference; in Guess the picture such a crop can hardly be recognised. Commander cards show the same truth label twice (person and fate). Some short settings tabs and level lists keep blank paper. In phone size many rules columns scroll.
- Still open in smoke: two Explore captions cut to two lines; on the phone size some worksheet buttons are narrower than their text; one control each on Journey, People, Transfer and Glossary is out of reach by arrow keys (Tab works).
- String checkers still report errors: 42 in `check_ui_strings.py`, all bai_choi (another session's); `check_data.py` adds 7 for names built at run time (such as `shell_seal_`), which it cannot follow.
- Not verified: a visible browser window, a real phone or finger, a physical gamepad, sound and the loop joins, Safari and Firefox, playing offline, hand play of the battles, English at phone size, the new screens at 130% or high contrast on the final build.

### Smaller first web visit (27 Dec)

- `tools/split_art.py` takes 547 of 583 pictures out of the exported `index.pck` (43.2 -> 13.8 MB) into 38 `art_<episode>.<hash>.pck` files, fetched when an episode is chosen or a picture is on screen (`src/core/artpack.gd`, first autoload); the `.json` data goes into `data.zip` in the pack. First visit on the wire (pck + gzipped wasm): 53.3 -> 23.9 MB. Desktop and Android builds are untouched: the split runs only on the web export.
- A picture still to come is a blurred copy of the same size (64 px, or the baked 400 px card); the real one is put into the same texture, one per frame.
- Found on the way: the narration packs were downloaded but never mounted on the web. In Godot 4.7 `HTTPRequest.download_file` deletes the finished file when the length of the answer is unknown. The game now writes the body itself.
- Checked in headless Chrome: first visit, briefing and battle of ep11, story of ep15 at full speed and at 1.2 MB/s, offline after one visit, and every picture pack missing (404: three tries, blurred picture stays, no script error).
- Review of the split: a stand-in that a screen only draws (comic maker, stickers, small battle maps) was dropped after half a second and turned white; it now stays (32 MB of unused ones at most) and is swapped like the others. Between the arrival of a pack and the swap everybody gets the same texture. Prints cut from a copy (Explore, shop) are cut again when the pack comes; the two Explore portraits stay in `index.pck` (13.87 MB). A picture that lies in two packs comes from the pack of the episode being opened, and from the other one when the first fails for good. The journey map also asks for the pack of the chosen stop.

## Standing still no longer wins
- Measured first, Normal, 38 battles with 3 seeds each: a hero who never moves but keeps striking won 83 of 114 runs (29 of 38 battles); the ordinary bot won 114 of 114. ep24 and ep25b were never lost by it: the older probe counted a win only when the boss fell, and these two can be won by their own rule (the ceremony, five loads).
- Why it worked: only a few soldiers may strike at once, key and touch attacks aim by themselves, killing from the spot also routs squads, and nothing made the place itself dangerous (read from the code, not measured one by one).
- Now (`zero_in.gd`, game mechanic): after 3 seconds within 70 px of one spot the nearest enemy throws stones at it. A red circle and three stones in the air show it 1 second ahead (1.5 with Ong Su's help or automatic attack). 5 damage, 2 more for each throw at the same place, 13 at most; two steps start the count over. Not on Easy, in the first wave of the game, in boss duels, with two players, or while hidden in reeds (see the review below).
- After: standing still wins 16 of 114 runs (5 of 38 battles). The ordinary bot still wins 114 of 114; 477 throws, 8 hits. The same bot without any dodging of the stones: 37 of 38, 120 hits; the one left (ep10) was not lost but stuck.
- Seen on the way, not fixed: in that ep10 run the last heavy circled with an ally 1,200 px from the hero for over four minutes while the hero stood waiting; walking up to it ends it.
- Review: one walk into the nearest reeds and then standing there won 28 of 38 (1 seed), because no stones came. Reeds now hide him only from those further than 240 px, as in the rest of the battle, and only until he strikes: 12 of 38. Also: a garrison asleep (ep21) or a column on the march (ep18) no longer throws; a tiger, a storm or a flood shows the circle without stones; a throw he has walked away from no longer makes the first one at the new place harder; no circle stays under the results. With all this, seed 4: standing still 5 of 38, moving bot 38 of 38 with 174 throws and no hit.
- Not verified: hand play, a child's hands, a real phone, frame rate on a weak phone.

## Bach Dang 938 in 3D (2 Jan 2027)
- The battle can be fought in a 3D view (`src/view3d`, docs/ui/18-ban-3d.md): rules unchanged, every model written in code after the sheets of docs/research/938-3d.md. Six people built ships, leaders, soldiers, river, banks and camera; the last pass made one picture of them.
- Last pass, from frames of whole bot battles at 1280x720 and 844x390: the fire of the perk was a row of flat orange discs and is now flames; a hull or sail in front of the hero opens up round him; the commander's second health bar over his sail is gone; his ship no longer slides under the plates; when he falls the camera stays on the breaking ship until the results; on phones the fight stands left of the thumb buttons; the "runs a little slow?" card no longer hides under the commander's plate.
- Size: `index.pck` had gone over its 14 MiB. The 3D scripts and shaders are now a pack of their own (0.8 MiB), fetched when a 3D battle is wanted; without network the battle opens in 2D.
- Speed in headless Chrome on this PC, 2D and 3D in turn in the same browser: 60 fps in both with ships on the stakes, 59-60 with 45 enemies; fewer draw calls than 2D (42-59 against 73-107), 2 to 5 ms more script a frame.
- `tools/shot3d.mjs` could wait for ever on a still page (one run kept a Chrome busy for an hour) and left its browser folder behind: both mended.
- Not verified: a real phone or a weak graphics chip, Firefox and Safari (they compile the 3D shaders one by one, several seconds the first time), hand play, English on screen in 3D.
