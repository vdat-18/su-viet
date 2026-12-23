# Dong ho the ky (century clock) - research notes

Status: AI draft, "Ban nhap, can giao vien kiem tra". Route `century_clock`, UI prefix `tky_`.

## Data used (read only, no new historical fact)
- `src/data/guess_year.json`: events with `label` true (normal mode) and `disputed` (legend mode only). Entries with `year_to` are kept only if both ends fall in the same century (e.g. hongbang_end -258/-257 is century III BCE); `annex_zhao` (-207..-179) straddles two centuries and is dropped.
- `src/data/today.json`: events with kind `true` and a year.
- Note: in the data, annex_zhao (-207) and namviet_found (-204) carry label `disputed`, not `true` as the proposal assumed. The game follows the data: they appear only in legend mode. Verified BCE events in normal mode: lugia_envoy -196, zhao_submit -179, lugia_kills -112, han_destroys -111.
- Natural boundary years in the data: ho_throne 1400 (XIV) and han_no 1401 (XV). Only these two exist, so a boundary question is added in about half of the century rounds (not every round); the 100/101 and 1000/1001 traps are shown as arithmetic examples only.
- LIMIT (BCE coverage): all four verified BCE events are in century II BCE. Normal mode therefore never asks about another BCE century, and the BCE row of the bar stops at II. Legend mode adds disputed BCE dates (up to century XXIX BCE). The home screen says this. To test more BCE centuries, a teacher or the lead must supply verified BCE dates; none were invented.
- today.json events: all are kind `true` but carry `check:true` (teacher review pending). They are labelled "draft, needs a teacher's check" on screen, not "documented", and are used only in the "years ago" and "span" rounds because their text already states the full date.
- Events with `year_to` (ranges where sources differ): in the century round the range is shown ("713 to 722") and the start year decides the century (both ends are always in one century). In "ago" and "span" rounds ranged events are left out, so no answer rests on an arbitrary endpoint.
- Every answer is computed by formula: century = ceil(|year| / 100); years ago = current year - year (minus 1 when the year is BCE); gap = later - earlier (minus 1 when crossing BCE to CE).

## Conventions and sources
1. Thong tu 32/2018/TT-BGDDT (Chuong trinh Lich su va Dia li, cap tieu hoc, lop 4-5): legal basis of the subject (found via lawnet / thuvienphapluat / hoatieu summaries). The search did NOT return the line-by-line content table, so the exact wording on "century / BCE / CE" in grades 4-6 is not confirmed from the circular itself.
2. SGK Lich su va Dia li 6 (Ket noi tri thuc, Canh dieu; bai "Thoi gian trong lich su"), via study-guide pages (loigiaihay.com, vietjack.com): century = 100 years, millennium = 1000 years; before Common Era = years before year 1 CE; the year before 1 CE is 1 BCE and there is no year 0.
- Confidence: HIGH that there is no year 0 and 1 BCE is directly followed by 1 CE (both sources). MEDIUM-HIGH that "century I = years 1..100, II = 101..200, century I BCE = 100 BCE..1 BCE" (standard convention; here it is derived from the two facts above, not quoted from a textbook line found in the search).
- Gap rule when crossing eras (subtract 1) follows directly from "no year 0": 1 BCE to 1 CE = 1 year.

## What a teacher must check
- The textbook line defining century I as years 1-100 in the edition used in class (some materials say "from year 1 to year 100").
- "Years ago" is counted to the current year of the device clock (the question prints that year; tests and `args.now` fix it, default constant `NOW` = 2025 in `src/core/century_clock.gd`). The lead may prefer a fixed year for a class.
- Event questions come from the Doan nam bank: their text ends "in which year?" while the year is shown; the year line now reads "Year given (no need to guess)". Worth a look.
- Disputed dates (Hong Bang -2879, -258, Nam Viet -204, 1284 etc.) are traditional or old-chronicle dates, shown with a disputed label and the existing `why` text.
- Rounds: normal mode = verified only; legend mode adds disputed dates. No penalty, no timer.
- Century bar: CE row on top, BCE row below counted back (stacked, not mirrored). Right and wrong cells carry a tick / cross as well as colour. If two span events share a century the cell shows A+B.
- Span round shows the two events on the bar after answering (tap-to-answer groups); drag-to-place was not built (touch, keyboard and gamepad friendly instead).
