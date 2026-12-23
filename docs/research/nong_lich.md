# Nong lich (a lunar year on the farm) - research notes

Status: AI draft, needs a teacher's review. Route `nong_lich`, UI prefix `nlc_`, group folk. Region: NORTHERN Red River delta only (stated on the home screen, in the codex and here).
Files: `src/core/nong_lich.gd` (pure logic), `src/ui/nong_lich.gd`, `src/data/nong_lich.json`, `src/data/ui/nong_lich.json`, `tests/nong_lich_tests.gd`.

## Verified (a source was actually read)
- The 24 tiet khi, their order from Lap xuan and approximate Gregorian dates (+-1 day) and sun longitudes (315 deg at Lap xuan, +15 deg each): vi.wikipedia.org "Tiet khi", table read in this session. Names are the standard Vietnamese ones; the English names are common translations by the drafter.
- Wording of 5 sayings was READ on web compilations (not in a proverb dictionary):
  - "Thang Bay kien bo, chi lo lai lut." - voh.com.vn (ca-dao-tuc-ngu-ve-thoi-tiet-429197) and vietjack.com (ca-dao-tuc-ngu-ve-cac-mua). Two sources, punctuation differs slightly.
  - "Thang Bay heo may, chuon chuon bay thi bao." - voh.com.vn only.
  - "Chuon chuon bay thap thi mua. Bay cao thi nang, bay vua thi ram." - voh.com.vn only.
  - "Nhat nuoc, nhi phan, tam can, tu giong." - vietjack.com only.
  - "Nang mua la chuyen cua troi, Cay cay la viec cua nguoi tran gian." - vietjack.com only.
  All are labelled "folk saying (anonymous)" with `book_check: unverified`. They have NOT been checked against Vu Ngoc Phan, "Tuc ngu ca dao dan ca", or a proverb dictionary; the screen says so. A teacher should check wording and attribution. Candidates dropped for lack of a verifiable wording: any proverb about pests (none was found, so pests have no proverb hint and the UI says so), and "Mua thang Ba hoa dat" / "Mua thang Tu hu dat" (read once only, meaning unclear to the drafter, not used).
- English renderings of the proverbs are the drafter's own translations and are marked as such in the data (`en_note`).

## Champa rice (UNVERIFIED, no source read)
- Card `c_champa` is labelled "unverified". It only repeats the well-known account that in 1012 the Song emperor Zhenzong had early-ripening rice taken from Champa to China (Fujian, Jiangnan), and says how the rice spread in Vietnam is a separate, unanswered question. An earlier draft wrongly put the rice going "to Vietnam"; that was removed. NO source was read in this session, so the 1012 / Zhenzong details are from the drafter's memory. Teacher must supply a source before it may be labelled "true". The card unlocks with any played year (no longer a harvest "reward").
- The dragonfly saying is a day-to-day weather sign (low flight rain, high sun, middle cloud). It is kept as a codex/flavour text (`sign: daily_weather`) and is never a drought or flood hint. Drought has no verified saying, so drought turns show no proverb (the screen says pests and drought have none).

## Game model, NOT history (labelled "simplification" on screen and in the codex)
- Two rice crops in a year (spring crop "chiem", summer-autumn crop "mua"), their sowing windows (turns 0-1 and 8-10 in data), growing time (5 and 6 half-months), seedbed lifetime, the winter cold rule (growing rice at turn 20 or later is lost) and the 3-turn ripe window are the game's own numbers for playability. Not sourced; not claimed to be real timings. The names "chiem" and "mua" are common usage, not checked here. Real chiem (sown about Nov-Dec) and spring (xuan, transplanted about Jan-Feb) crops are earlier than the game shows and are blended into one "chiem xuan"; the c_model card says so. Teacher to check names.
- Hazards: flood (turns 11-15), drought (5-9), pest (8-16) and their counters (one merged "dikes and sluices" level holds a flood and keeps water in a drought, although in reality dikes keep out river floods while canals, sluices and pumping water the fields; a flood always wears it down one level; weeding spares a crop from pests) are simplified rules, not historical findings.
- Festivals: Tet at Lap xuan and the Mid-Autumn festival at Bach lo are approximations (both follow the lunar calendar and move within the Gregorian year); the screen says so. Their dates were not looked up in this session beyond the general fact that Tet falls late January to mid February and Mid-Autumn is the 15th of the 8th lunar month.
- Resources rice / labour / morale / dike are abstract levels 0-2 (low, medium, high). No yields, prices, tax or corvee figures exist in the game; dynastic tax and corvee are left out entirely.
- Meal turns (3 per year) and hunger penalties are game rules.

## Design choices
- Real-day-per-turn gating was dropped (clashes with 5-6 minute sessions, adds save state). Fast mode = 12 turns, each pick followed by one automatic half-month.
- Seeded (same seed = same year): events and hints roll once at new_game. Hints show on about 40% of hazard turns and as a false alarm on about 40% of quiet turns inside hazard windows, so a proverb is weak evidence. In fast mode the next half-month's sign is shown on the turn page. Best scores are kept per mode (`nlc_best`, `nlc_best_fast`).
- Replay farming capped: only the best score is stored (`nlc_best`), stamps (`nlc_stamps`) and codex cards (`nlc_codex`) are earned once, no cumulative points. The codex cards live in the screen's own save key because the global codex only holds episode cards; the lead may decide to mirror them into an album/badge.
- Static layout: no `_process`, timer or tween; reports `platform_idle() = true`. Page is a ScrollContainer in `UI.page` (anchors/containers, no fixed width); buttons are 56-60 px. Colour is never the only signal: level meters use `***`, effects use `+` / `x` / `!` marks.
- Double-tap guard 500 ms after every page rebuild (home, codex, turn, result, report). A year is saved when the last result page appears; stamps and cards need a harvest or a score of 20+.

## What a teacher must check
- Proverb wording and the attribution (see above); whether to cite Vu Ngoc Phan with edition and page.
- Whether the simplified crop calendar is acceptable for class, or should be replaced by a sourced local calendar.
- The Champa rice card (unverified; add a source or drop it).
- Tet / Mid-Autumn placement and the English translations.
