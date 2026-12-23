# Tham quan (guided tour) - research note

Route `tour_mode`, UI prefix `tm_t_` (menu key `tm_btn`). Status: AI draft, "Ban nhap, can giao vien kiem tra".

## Design evidence
- Assassin's Creed Discovery Tour (Ubisoft, 2018 onward) offers a no-combat, no-fail guided mode built from the same game world;
  it is used in schools. This screen borrows only the idea: guided stops, no timer, no failure.
- Retrieval practice (a short quiz right after studying) helps memory more than re-reading (Roediger and Karpicke, 2006).
  The quiz here is 3 questions, wrong answers are never punished.

## History content
No new historical claim is made. Every stop restates data that already exists in the game:
- opening stop: episode title, blurb, objective (`src/data/episodes/*.json`)
- place stops (max 2): `src/data/places.json` clue, plus the linked Su Ky card body of the same episode
- person stops (max 2): `src/data/people.json` line (or event)
- card stops: Su Ky cards of the episode (kind true or legend; fiction cards are never used); legend cards keep the
  "Truyen thuyet" label
- closing stop: the episode's recap lines
Quiz questions: person (event -> name), place (clue -> name), card (body -> title); wrong options are other names/titles
from the data and are never named in the question text.
Any historical error found here therefore belongs to the episode, people or places data, whose own fact-check notes
(docs/research/) apply. Items flagged `uncertain` in people/places show an "is not fully certain" note on the stop.

## Menu wiring (for the lead)
`["tm_btn", "tour_mode"]` in the explore hub. The scene id is already registered in main.gd.
Note: `tm_title`, `tm_next`, `tm_done`, `tm_undo`, `tm_clear`, `tm_chosen`, `tm_c_*`, `tm_p_*`, `tm_a_*` already belong to the
colouring screen (src/data/ui/colouring.json), so this feature uses `tm_t_*` for all strings except `tm_btn`.

## Place clues per period (fix)
A generic places.json clue can be about another event than the episode (e.g. Chi Lang 1427 shown in the 981 tour, Sai Gon 1911 in the 1975 tour,
the 1010 Thang Long clue in the 931, 1258 and 1945 tours). `src/data/tour_mode.json` therefore has `place_clues` (episode|place -> clue taken
from the episode's own, already fact-checked cards: c10_931, c16_1258, c13_bach_dang, c13_chi_lang (marked disputed), c26_apr30)
and `skip_places` (ep24 Thang Long: the 2 Sept 1945 ceremony was at Ba Dinh, so the place is dropped). No new history claims.
