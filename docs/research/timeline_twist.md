# Place it on the timeline (route timeline_twist)

Card game in the style of Timeline. No new historical content: the deck is built from `src/data/today.json` (the "This day in history" screen). Those entries are AI drafts (`check: true`) and still need a teacher's review; the game says so on its setup screen.

Deck rules (`src/core/timeline_twist.gd`, `cards()`):
- only events with `kind: "true"` and an exact year `y` that the Today screen already shows; the 2 `legend` entries (conventional dates) are skipped;
- events whose title contains a number are skipped (they would give the year away), e.g. "30 April 1975";
- the one-line "why it matters" on the summary screen is the event's own `text` sentence from today.json.

Game rules: the row starts with one card; each player holds 5 cards and plays the first one with its year hidden. A right gap keeps the card in the row; a wrong gap sends it to the bottom of the deck and the player draws a replacement. Equal years fit on either side of each other. First empty hand wins; after 120 rounds the smaller hand wins (equal = draw).

Bot: easy places right 55 % of the time and otherwise misses by 1-2 slots; normal 80 % and 1 slot; hard reads the year with a +-2 year error and picks the nearest gap. Everything is seeded (private generator), so a seed always replays the same game.

Menu string keys: `tt_btn` (button), `tt_menu_title`, `tt_blurb`.
