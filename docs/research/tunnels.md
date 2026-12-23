# Research notes: "Địa đạo" (tunnels) game

Status: AI draft, needs expert / teacher review. Numbers in the game (air, oil, turns, par) are game numbers, not history.
Framing: neutral, civilian-engineering and survival (shelter, water, food, medicine, messages, ventilation). The player
character is a fictional villager. No violence, weapons or traps are shown; war-time combat uses of the tunnels are not taught.

## Sources read (2026-12)
- Wikipedia, Củ Chi tunnels: about 121 km (75 miles) complex; hiding places, living quarters, hospitals; ventilation shafts
  for smoke; camouflaged trap doors; supply and communication routes. Does not mention kitchens, wells or termite mounds.
- History.com, Cu Chi Tunnels: digging began in the late 1940s (war of independence), often by hand a short distance at a time;
  peak network "some 250 km" from the Saigon outskirts to the Cambodian border; underground villages with living quarters,
  kitchens, hospitals; people in heavily bombed areas spent much of their lives underground.
- UNESCO World Heritage Centre, Tentative List 7038 (Cu Chi Tunnels): lists wells and infirmaries among the underground structures.
- Travel pages (kampatour.com, saigonadventure.com, oxalisadventure.com, yourvietnamtravel.com): Hoàng Cầm kitchens
  spread smoke through ducts and chambers and released it far away through vents; vents disguised as termite mounds;
  three levels with the lowest about 8 to 12 m (others 8 to 10 m). Travel pages only: need a museum or scholarly source.
- src/data/heritage.json (project's own card, itself an AI draft): Hoàng Cầm kitchen made so its smoke did not give the place away.
- Wikipedia, Vịnh Mốc tunnels: Quảng Trị, by the sea, DMZ area; building 1966 or 1965, finished 1967 (it gives both), used until
  early 1972; about 60 families; three levels; ~10 to 30 m deep; wells; health-care space; up to 17 births; 7 entrances to the sea;
  length "nearly 2,000 m" is marked citation needed there.
- Dân trí International (dtinews.dantri.com.vn, 2025): 3 levels, 8 to 23 m, over 1 km of main corridors, 86 family shelters,
  over 1,200 people at one point, 3 wells, meeting hall for 50, maternity and surgery rooms, 17 births, 13 entrances (7 to the sea).
- VietnamNet, Discovering Vinh Moc; SCIRP paper on Vinh Moc: consistent with the above (length 1 to 2.8 km depending on count).

## How the facts appear in the game (src/data/tunnels.json, "fact" per level)
Lengths, depths, dates and counts are always given as ranges or "sources differ". Labels: true / disputed.
1 Củ Chi dug from the late 1940s (some say 1948): shelter, living space, messages and supplies (true).
2 Hoàng Cầm kitchens vent smoke far away (true; travel pages + heritage.json).
3 Ventilation shafts; termite-mound disguise flagged in the card as from travel pages (true).
4 Underground infirmaries (true). 5 Length about 120 to 250 km, border story (disputed).
6 Wells (true). 7 Hidden hatches, narrow tunnels; the one-lever rule is marked as a game rule (true).
8 Three levels, lowest about 8 to 12 m, uncertain (disputed). 9 to 12 Vịnh Mốc: location and years 1965-1972 (ranges),
three levels 8 to 30 m and 1 to 2.8 km, wells / hall / medical and maternity rooms, 17 births and 7 sea-side entrances (true).

## Needs expert review
- Termite-mound vents and the smoke-path design of Hoàng Cầm kitchens (only travel pages and one project card).
- Depths of the Củ Chi levels (sources disagree; UNESCO text gives smaller numbers).
- Vịnh Mốc dates (1965/66 start, 1966/67 finish, use to 1972), residents (about 60 families to over 1,200 people), total length.
- Whether "nắp hầm" hatches and the explanation of "bí hơi" (stale air) in dead ends match what museum guides teach.
- Vietnamese wording of the neutral framing ("bộ đội", "bom đạn") for classroom use.

## Game rules (all invented, for play only)
Turn-based grid; lantern radius 2 (1 when out of oil); stale tunnel costs 1 air per turn; air shaft refills; oil jars; collapse
costs 3 turns to dig; flooded cell needs a bucket (2 turns); one lever opens all trapdoors; bring every water / food / medicine /
message to the common room. Par is the proven shortest solution (search in src/core/tunnels_logic.gd, tests/tunnels_tests.gd).

## Fact-check pass (history review)
No factual edits. All Cu Chi / Vinh Moc cards already state ranges (length 120-250 km, depth ranges, 1966 vs 1967, residents). I could not independently verify the 17-births and 7-sea-facing-entrances claims in this pass; they are attributed 'according to the sources'. Left as is, flagged unverified.
