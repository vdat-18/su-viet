# Một ngày của em ở thời xưa (day_in_life)

Status: AI draft, needs a teacher's review ("Bản nháp, cần giáo viên kiểm tra").
Route id: `day_in_life`. Strings: `src/data/ui/day_in_life.json` (prefix `dil_`). Data: `src/data/day_in_life.json`.

## Why this is not a copy of daily_life

`daily_life` is a card browser by period and theme plus a quiz. This screen is a role-play walk: 4 roles x 5 moments x
3 actions, with no score. Each action shows a one-line explanation, a confidence label and the "today" line.

## Sources and method

No new historical fact was added. Every explanation line reuses a card of `src/data/daily_life.json`, which already
carries its own sources and checks (see `docs/research/daily_life.md`). Each action names the card it leans on
(`card`), and the test suite checks that the card exists, belongs to the role's period, and that a `true` label only sits
on a card whose own kind is `true`.
The new WebSearch step was not run: nothing outside the existing cards is claimed, so there was nothing new to verify
from two sources.

## Confidence labels

- `true` (Đã kiểm chứng): the action itself is in a card marked `true`.
- `disputed` (Còn tranh luận hoặc ít tư liệu): the card is marked `disputed` (debated, or sources are thin).
- `recon` (Phỏng dựng): the setting is sourced but this action is imagined (a child feeding pigs, lighting a stove).
  Its explanation always says "phỏng dựng". The scenes of every day are reconstructed; the intro says so.

## Cards used per role

- Đông Sơn child: dongson_food, house, work, travel, school.
- Lý student (Thăng Long): ly_house, clothing, work, school, travel.
- Trần river-village child: tran_food, work, clothing, house, school, travel.
- Nguyễn schoolboy: taysonnguyen_clothing, house, food, school, work, travel.

## Cautions for the reviewer

- Lý role is fixed at one year, about 1080: the capital is over 70 years old, 1010 (move), 1040 (brocade), 1070
  (Văn Miếu), 1075 (exam) and 1076 (Quốc Tử Giám) are all past events told as stories.
- Đông Sơn: where a child would do adult work (fishing, harvest, paddling) the action is "watch the adults", so the
  `true` label covers the practice, not a child doing it.
- Lý festival: boat racing is labelled `disputed` (card ly_travel, general pastime, no date or place); water puppets
  are `disputed` too (the card says it generally, no evidence of a festival near 1080).
- Vân Đồn dates: the Lý-era 1149 arrival and the Trần-era 1345 upgrade come from different sources, and an English
  source seems to say 1349 for the upgrade. TO VERIFY against the Toàn thư before the label stays `true`.
- Trần Vân Đồn line: the 1149 arrival of merchant ships is dated before the Trần dynasty (Lý era); the text says so.
- Nguyễn: dates of the trousers order differ by source (1822, 1827, 1828); the text keeps all three. The 1919 last exam
  is flagged as something people of that time could not know.
- Lý festival line (boat racing, water puppets) reuses the ly_school card; ly_travel stays `disputed`.
- "Hôm nay" lines are the cards' own `now_vi` / `now_en`.
- No source says what children actually did hour by hour; the five-moment structure is a teaching device, not a record.
