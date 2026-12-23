# chain_react: "Vì sao... rồi sao?" (cause and what came next)

AI draft, needs a teacher's review. No new facts were invented: every event below is already in src/data/episodes/*.json and in the research notes named in the table, where it was checked against at least two sources. Dates are used only to order events.

## Why this feature (duplicate check)
src/ui/cause_effect.gd already has chain ordering ("chain"), one-hidden-link ("missing") and why-questions ("why"). So this feature is different: each chain has an event in the middle, and the pupil picks what came BEFORE (a cause or background) and what came AFTER, with three options each. Every wrong option says "wrong because ...". It also teaches the wording of causality through three link kinds.

## Link kinds (how strongly the sources tie two events)
- dan_toi: the sources say plainly that one led to the other (used twice at most; once now: Lam Sơn uprising -> Lê Lợi enthroned 1428).
- gop_phan: the sources show it was one contributing reason among several ("góp phần dẫn tới").
- tiep_theo: the sources give the order only; the game says "rồi sau đó là" and never "dẫn tới".

## No ambiguous distractor (checked by tests)
- A wrong "before" option is always LATER than the middle event (so it can never be a cause).
- A wrong "after" option is always EARLIER than the middle event (so it can never be a result).
- Each wrong option has a bilingual one-line reason. `t` is the year as a decimal (1954.35 = early May 1954); approx=true where only "before X" is known.

## Chains, sources, confidence
| id | middle event | before (link) | after (link) | research notes (2 sources each, URLs in the data) | confidence |
|---|---|---|---|---|---|
| trung | spring 40, uprising at the Hát river | Tô Định recorded as harsh (gop_phan) | 41, Han send Mã Viện (gop_phan) | ep04_haibatrung: vi + en Wikipedia | high |
| lehoan | 980, Lê Hoàn raised to throne | Oct 979, Đinh Tiên Hoàng dies, child heir (gop_phan) | 981, Song advance and are driven back (tiep_theo) | ep13_lehoan981: en Wikipedia, Trần Bá Chí article (VNU) | high |
| lamson | 1418, Lê Lợi raises revolt | 1407 Ming direct rule (gop_phan) | 1428 enthroned after Ming withdraw (dan_toi) | ep18_lamson1418: en + vi Wikipedia | high |
| nhunguyet | early 1077, Song reach Như Nguyệt | late 1075, Lý strike at Khâm, Liêm, Ung (gop_phan) | peace, Song withdraw (tiep_theo) | ep15_lythuongkiet1077: en Wikipedia x2 | high |
| trinhnguyen | from 1627, Trịnh-Nguyễn wars | 1558 Nguyễn Hoàng to Thuận Hóa (gop_phan) | c.1672 Gianh river border (tiep_theo) | ep19b_trinhnguyen: vi Wikipedia, en Wikipedia | high |
| dienbienphu | 7 May 1954, de Castries captured | change to "đánh chắc, tiến chắc" (gop_phan, approx. before 7/5) | July 1954 Geneva Accords (tiep_theo) | ep25_dienbienphu1954: baonghean.vn, en Wikipedia Geneva Conference | high |
| doimoi | Dec 1986, Sixth Congress | from 1979 local experiments, "bung ra" (gop_phan) | 5 Apr 1988 Resolution 10 (tiep_theo) | ep27_doimoi1986 / ep26b: nvsk.vnanet.vn, special.nhandan.vn | medium: start of the experiments is dated 1979 (Aug plenum) in ep26b with medium-high confidence only |
| thangtam | 2 Sep 1945, Declaration of Independence | from 19 Aug 1945, general uprising (gop_phan) | 8 Sep 1945, Popular Education (tiep_theo) | ep24_cachmang1945: nhandan.vn; ep24b_khangchien1946: vi Wikipedia Bình dân học vụ | high |

## Deliberate hedges
- Geneva: the conference opened 26 April, before the battle ended, so the game only says the Accords came after; it does not say the battle caused them.
- Lê Hoàn: the sources give the order (Song attack ordered 980, advance 981); they do not say the enthronement caused it, so the link is tiep_theo.
- Trịnh-Nguyễn: Nguyễn Hoàng going south is "one of several things"; some foreign books date the end of the war 1673 (noted in the explanation).
- Tô Định: "recorded in the histories as harsh", not stated as fact.
- Dropped on purpose: a Bạch Đằng 938 chain (ep11 notes the stake field is not firmly confirmed) and chains whose cause-effect link is disputed (Hồ Quý Ly).

## Not verified here
No new web search was done; everything rests on the existing research notes. A teacher should check the wording of the links and the "approx" dates (Tô Định before 40; the plan change before 7/5/1954).
