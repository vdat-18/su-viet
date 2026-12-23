# Phong tu lieu (source types lab) - research notes

Status: AI draft, "Ban nhap, can giao vien kiem tra". Route `source_types_lab`, UI prefix `srt__`, hub key `srt__btn`, hub group `puzzle`.
Curriculum: strand "Tim hieu lich su" of the History and Geography programme (Thong tu 32/2018/TT-BGDDT): kinds of historical sources (objects, writing, spoken stories, pictures), who made a source and when, primary and later accounts. The exact line of the circular was not re-read for this screen; the strand name comes from the brief and from docs/research/century_clock.md (which also could not confirm the line-by-line table). A teacher must check the wording against the edition used in class.

## Distinct from
- `ask_the_source`: one source, one Q&A. Here: many sources, sorted by kind, then checked and ranked.
- `excavation`: digging up objects on a grid. Here: no digging, only classifying the finds and reading what they can and cannot prove.
- `two_views`: two accounts of one event. Here the text is reused, but the task is the type of source and its date.

## Data (src/data/source_types_lab.json, 12 cards; no new historical fact)
Card text is copied from existing game data. Each card has id, type, confidence label, source, maker, date made, event year (or null), can_prove, cannot_prove, two trap options for the check, and a one-line `because` shown after a wrong bin.
| card | type | label | reused from |
|---|---|---|---|
| shiji (Records of the Grand Historian, c. 91 BC) | written | true | two_views coloa_fall a |
| linhnam (Linh Nam chich quai, c. 1390) | written | legend-disputed | two_views coloa_fall b |
| toanthu_coloa (Toan thu, 1479 and later) | written | legend-disputed | two_views coloa_fall c |
| legend_crossbow (told aloud) | oral | legend-disputed | two_views coloa_fall b |
| coloa_dig (citadel, arrowheads) | artefact | true | two_views thucphan c |
| stake_fields (Bach Dang stakes) | artefact | true | two_views stakes c |
| toanthu_1288 | written | true | two_views stakes b |
| tutri (Zizhi tongjian, 1084) | written | true | two_views bd938_end a |
| toanthu_938 | written | true | two_views bd938_end b |
| nam_quoc (poem, recited) | oral | legend-disputed | proverb_hist nam_quoc |
| modern_map (modern sketch map) | pictorial | reconstruction | two_views stakes b, c |
| dongson_letter (invented letter) | written | fiction | letters l00_dongson |

## Choices a teacher should check
- Legends are oral; the chronicle that wrote them is written and later. The crossbow legend card is `oral` with no made date ("written down by about 1390 at the latest"); Linh Nam chich quai and the Toan thu are `written`. The Toan thu is always shown as "compiled 1479 and later, so a later account, not primary" (computed line: "made about N years after the event").
- The only picture is a MODERN reconstruction (a generic textbook-style sketch map, described, not copied from a real map). It is flagged "modern reconstruction, not evidence from the time" on every screen and labelled `reconstruction` (not legend-disputed) because ship and army positions are inferred. Its time gap is shown as "drawn today, many centuries after the event", with no number. No period picture is offered; the Dong Son drum is not used because its engraved scenes belong to an object (artefact) and would blur the bins. The `pictorial` bin therefore has one card; a second needs a verified period or clearly flagged modern image.
- The letter is the game's own fiction (label `fiction`). The Dong Son culture left no writing (letters.json fact), so the letter is "written, but invented today".
- Dates: Shiji c. 91 BC (two_views year -91), Zizhi tongjian 1084, Linh Nam chich quai 1390, Toan thu 1479. `event_year` -179 (Co Loa) is the traditional date linked to the Shiji chronology and is debated; it is NOT claimed as the Toan thu's own date. A reviewer noted that the Toan thu (Ngo Si Lien) counts the end of An Duong Vuong's rule in its own earlier chronology (about 208/207 BC, from memory, not verified here), so the Toan thu card now says only that the 1479 history took the crossbow story into its record, and that its way of counting years in this part is debated. The card no longer says it "dated it to 179 BC"; the false option "proves 179 BC is certainly right" stays as a trap. TO VERIFY by a teacher against the Toan thu's Ngoai ky. Bach Dang 1288 and 938 come from the same file. `made_year` 2000 for the modern map and the letter is a placeholder for "today" only used for the time-gap class and the ladder order; the screen never prints it as a number. Stake fields carry `approx` (radiocarbon gives a century, not a year), so the screen says the date is rough. `made_year` -250 for Co Loa is "about the 3rd century BC onward", not exact.
- Stake fields: radiocarbon dates of the 13th century at several fields fit 1288; a few fields are still debated (stated on the card and in "cannot prove").
- Time-gap classes (no year 0, so BCE to CE is one year fewer): close = up to 100 years after the event; later = 101-1000; much later = over 1000; undated = no single dated event or no clear date. The 100/1000 limits are a teaching convention chosen here, not from the circular.

## Screens and scoring
1. Sort: 8 cards from the 12 (one of every bin always in). Tap a card then a bin, or drag it. 1 point for the right bin; a wrong bin shows the `because` line, the confidence label, the maker, the date made and the time gap.
2. Check: 4 of the 8 cards, 3 questions each (when compared with the event; what it can prove; what it can NOT prove). Up to 3 points per card. Q2 (which statement the source supports): right = can_prove, wrong = two false claims (trap_prove, trap_prove2), all positive statements of similar length. Q3 (which statement goes beyond what the source can prove): right = over_claim, wrong = two true statements (trap_cannot, also_true). Q2 and Q3 share no option, so one answer never gives the other away; option order and the Q1 gap classes are shuffled per seed. After Q3 the card's `cannot_prove` line is shown as the limit of the source. Cards in the check keep their time gap hidden on the sorting feedback (Q1 asks for it).
3. Ladder: 3 sources about one event (Co Loa 179 BC: Shiji, Linh Nam chich quai, Toan thu; Bach Dang 1288: stake fields, Toan thu, modern map), ordered closest in time first, 1 point per right place (3). The closing note says closer in time is usually a better base but not automatically right.
Max 8 + 12 + 3 = 23 points. Stars: 85% = 3, 60% = 2, 35% = 1. No timer. Optional hot-seat (two players alternate cards; the ladder is shared and counts for both). No Save writes except best stars and run count (`srt_best`, `srt_runs`).

## Sources
1. `src/data/two_views.json` and docs/research/two_views.md: accounts, dates, labels (the game's own reviewed data).
2. `src/data/letters.json`, `src/data/proverb_hist.json`, `src/data/excavation.json`: reused facts and labels.
3. Thong tu 32/2018/TT-BGDDT, Lich su va Dia li, strand "Tim hieu lich su" (legal basis; wording not re-read).

## Second-source gaps (what could not be verified)
- Line-by-line text of the circular for the primary / secondary distinction: unconfirmed.
- Exact dating of Linh Nam chich quai ("about 1390") and the author: debated; the card says "compiled about 1390 and later, author debated". Only one source (two_views.json) was used for this date.
- Shiji date "about 91 BC" and the Zizhi tongjian 1084 are the data's values; no second source was fetched in this pass.
- Which Bach Dang stake fields belong to 938 or 1288: debated; no second source added.
- A real period picture (for example an old map or a stele rubbing) for the pictorial bin: none verified, so none included.
