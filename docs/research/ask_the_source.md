# Hoi nhu nha su hoc (ask_the_source) - method, sources, confidence

Status: AI draft. "Ban nhap, can giao vien kiem tra." Route `ask_the_source`, strings prefix `hqs_`.

## What the game does
The player reads one short source card, sorts six question bubbles (who, when, where, why, result, how sure)
into "this source can answer" and "needs more sources", sees the answering words highlighted, then picks the best
next question, which is written into the Historian's Notebook (`Save` key `hqs_notebook`). No score, no timer,
no win or lose. Curriculum link: 2018 history programme, skills "asking historical questions" and "exploiting
sources".

## Data used (read-only, nothing added to the facts)
| File | Used for |
|---|---|
| `src/data/people.json` | 35 cards: `line` text (vi + en), `name`, `uncertain` flag, `episode` |
| `src/data/today.json` | 41 cards: `text`, `title`, `kind` true / legend, `episode`, year `y` |
| `src/data/causes.json` | cause / effect items (`kind`, `episode`, `uncertain`) used for "why" and "result" |
| `src/data/two_views.json` `primer` | wording of the approved source types: card 1 names letters, edicts, stone steles, archaeological objects (primary) and later chronicles (secondary); card 4 on "how far does the evidence go" |
| `src/data/ask_the_source.json` | search keys only (see below); every key is checked against the card texts by the tests |

No new historical claim was written. The only text I authored is UI wording (`src/data/ui/ask_the_source.json`)
and the generic hints "look further in stone steles / chronicles / archaeology", which are teaching heuristics, not facts.

## How "can this source answer it?" is decided (all on the passage, by code)
- **When**: the passage contains a year (3 or 4 digits; 3.500, "thu 150", "Doan 559" are ignored) or a century. Events always do; people lines often do not (Ba Trieu, Ly Cong Uan have none).
- **Who**: a person name from the list `phrases.who` occurs verbatim in the passage. A line that only says "ong" / "ba" / "hai chi em" does not answer it.
- **Where**: a place name from `phrases.where` occurs verbatim. Event names that merely contain a place (for example "Chien dich Dien Bien Phu", "Hiep uoc Sai Gon") were left out on purpose. "the river" without a name does not count.
- **Why**: never answered by the passage alone: the data holds no cause phrases, so "why" always lands in "needs more sources". A card linked (`links.why`, 4 cards) to a `kind: "cause"` item of `causes.json` (same episode, `uncertain: false`) gets one extra line in the reveal: "This passage does not say it, but the game's cause and effect card (another source) does: ...". That line is not counted as the passage answering.
- **Result**: only a result phrase from `phrases.result` occurring in the passage ("failed", "executed", "captured", "surrender", "starting the Nguyen dynasty"...). A linked effect (`links.result`, 11 cards) is shown as "another source says", exactly like why, and does not make the card answerable.
- **How sure**: only when the passage states its own footing with an attribution or hedge phrase from `phrases.sure` ("Theo su cu", "Theo nhieu sach", "Sach cu ke", "Sach giao khoa coi", "con nhieu noi o nuoc ngoai goi la"...). Phrases that are only a duration, a date or a title ("khoang 55-56 ngay", "khoang 258-257 TCN", "duoc xem la bieu tuong", "Su gia Le Van Huu") were removed. The data flag (`uncertain: true` on a person, `kind: "legend"` on an event) no longer makes the question answerable; it is shown in the reveal as extra context, separate from what the passage says.
- **Who** means "the passage names a person" (any name in `phrases.who`); the reveal says so, and for a person card whose own name is not in the passage it says the subject is not named. **Where** = a place name appears verbatim.
- **Hints for the next source** depend on the era: cards with year >= 1858 or episode ep22 and later get archives, newspapers, treaty and resolution texts, memoirs, photographs and maps (`hints_modern`); older cards get steles, chronicles, archaeology (`hints`).
- The yes / no decision is made on the Vietnamese text. English spans are looked up on the English text with a paired phrase; the tests check that every Vietnamese phrase has an English twin in the same card, that language never changes the answer, and that every English year span is a year of the Vietnamese text (a bare English number only counts after a month, "in", "from", "year" and similar words, so "150 countries" is not a year).
- Cards with no answerable question, or with all six answerable, are not dealt.

## Curated links (my judgement; they need teacher sign-off before release)
`why` (4): Hai Ba Trung -> han_ruling; Le Hoan (980 enthronement) -> le_hoan_throne; Ly Cong Uan -> dai_la_why; 7 May 1954 event -> dbp_key.
`result` (11): Hai Ba Trung -> rebel_end43; Ly Thuong Kiet -> nhu_nguyet; Quang Trung and 30 Jan 1789 -> ngoc_hoi; Paris 1973 -> paris;
Nham Tuat 1862 -> nhamtuat; 2 Jul 1976 -> unify1976; Geneva 21 Jul 1954 -> geneva; 2 Sep 1945 event -> quoc_khanh;
Hung Nguyen -> hung_nguyen; Resolution 10 and the 1987 law -> doimoi_law.
Dropped after review because the causes.json event is not the card's event: why Dinh Bo Linh -> su_quan (it explains why the disorder began, not why he won);
result Le Hoan -> tong_beaten (980 enthronement vs the 981 Song invasion); result Ngo Quyen -> ngo_king (card is the tide tactic, answer is 939);
why Vo Nguyen Giap -> dbp_key (card is about his post, not the campaign's cause); result Ho Chi Minh -> quoc_khanh (card quotes the Declaration, the answer is about National Day).
Remaining weaker links to check by hand: result Hai Ba Trung (card does not mention 43), the 1987 law / Resolution 10 pair (one causes event covers two cards).
A test (`test_link_event_years`) requires that a linked causes.json event shares a year with the card when both have one; it would have caught the 980 / 981 mismatch.

## Sources and confidence
The passages and the cause / effect items already carry their sources in the repository
(`docs/research/*.md`, `docs/research/today.md`; people lines cite the episode texts). No new historical fact was added and no WebSearch was used. The one thing that is NOT plain data is the curated cause / effect link list above and the player-facing sentence shown for it, which is another card's answer; it is a teaching pairing chosen by me, not a sourced claim. Confidence of the underlying texts is that of the
existing data: medium to high for modern events (dated, cited), medium for pre-1000 accounts, which are labelled
"theo su cu" / uncertain. Confidence that the rules classify a question correctly: high for who / when / where (verbatim
checks), medium for result phrases, medium-low for the curated links, medium for "how sure" (a hedge phrase shows that the text
signals doubt, not that the doubt is justified).

## What a teacher must check
1. Whether each answerable / not-answerable verdict is educationally fair, and every curated link above (sign-off needed).
2. The "how sure" rule: only an attribution or hedge phrase in the passage counts. A teacher may prefer to say that no single passage can settle certainty.
3. The era hints (`hints`, `hints_modern` in `ask_the_source.json`): suggestions, not facts.
4. Place and person phrase lists: names were chosen so each appears in a card text.
5. The English wording of the screens and the highlighted English spans.
6. That a one-sentence passage is shown, not a full source: the game teaches the question habit, not a full source analysis.

## Not verified
The screens were exercised headlessly (build and flow tests) but not looked at on a real display, so the layout
(tray columns, highlight colours, text wrapping on a phone width) still needs an eye. Tray heads have a 76 px minimum height and shorter labels, but the autowrap-button height at 360 px width was not measured.
