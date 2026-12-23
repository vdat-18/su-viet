# Hai nua ban do (two halves of one map) - research notes

Status: AI draft, "Ban nhap, can giao vien kiem tra". Route to register: `half_map` -> `res://src/ui/hai_nua_ban_do.gd` (UI prefix `hnb_`, hub label key `hnb_btn`, title key `hnb_title`, group puzzle).
Files: `src/core/hai_nua_ban_do.gd`, `src/ui/hai_nua_ban_do.gd`, `src/data/hai_nua_ban_do.json`, `src/data/ui/hai_nua_ban_do.json`, `tests/hai_nua_ban_do_tests.gd`.

## Game rules as built
- Two people on one device (pass-and-play with a cover page and a Reveal button between roles) or solo (no cover pages; the describer panel and the map panel are on one screen, the card is hidden before the pin). Seats A and B swap roles every round (A places in rounds 1, 3 ...; B in 2, 4 ...).
- A round is 3 pins (3 cards). The placer sees an unlabelled outline of Vietnam (the outline from `vnmap.gd`, no names, no islands) and taps to place a pin (arrow keys also move it), then confirms.
- Scoring never uses exact coordinates: the pin's region is the region with the nearest centre among 8 coarse regions. In the card's region, or within `radius_km` of the true spot = in-region (2 stars). In a bordering region = neighbour (1 star). Otherwise miss (0). Symbols accompany the colours (check-check, approx, cross).
- Stars are shared by the team and unlock regions (thresholds in `regions[].stars`: 0 for the Red River delta, NE coast and NE mountains; then 6, 12, 18, 26, 34). Cards come only from unlocked regions; no card repeats in a session until the pool is used up.
- Reveal shows: the true spot (diamond) and radius circle, the pin, a one-sentence fact, a source label, the label (documented / legend-disputed / unverified) and the note that the present-day province is a modern aid only.

## Regions (centres are rough, chosen by this draft, not from a source)
red_river (20.9, 105.8), ne_coast (21.0, 107.0), ne_mountains (22.0, 106.4), north_central (19.3, 105.6), northwest (21.8, 103.8), central_coast (16.3, 107.9), south_central (13.2, 108.8), south (10.6, 106.5). The hit test is a nearest-centre (Voronoi) test, so a region border is a straight line between two centres, NOT an administrative boundary. Tests assert that every card's own coordinates fall in its declared region.
The neighbour table is hand-made (see `regions[].neighbours`, tests check symmetry).

## Cards and sources (23)
Honest provenance: no external source was fetched or read for this build (no network use). Each card carries its own source label on screen.
- 15 cards (`bach_dang`, `chi_lang`, `dien_bien`, `rach_gam`, `dong_da`, `co_loa`, `hoa_lu`, `lam_son`, `hue`, `da_nang`, `hoi_an`, `buon_ma_thuot`, `sai_gon`, `ben_hai`) take place, coordinates and one-line clue from the game's own `src/data/places.json` and its codex cards (labelled `true`, source "the game's own codex cards and places data; not re-checked against Dai Viet su ky toan thu or textbooks"). Test `test_places_agree` keeps coordinates within 0.2 degree of places.json.
- 2 cards (`tay_son`, `van_don`) are in places.json but flagged `uncertain` there: labelled `unverified`, radius 70 / 60 km.
- 6 cards (`my_son`, `oc_eo`, `con_dao`, `pac_bo`, `dong_son`, `kim_lien`) are common knowledge, NOT in places.json: labelled `unverified`, source "common knowledge; no source re-read". The place is very well known but the one-line facts were not checked against a text here.
- 1 card (`hung_temple`, Den Hung) is labelled `legend-disputed`: the shrine is real, the Hung Kings and Phong Chau are traditional legend. The fact line says so. Phong Chau itself was left out as a target.
- Planned sources a teacher should check against: Dai Viet su ky toan thu (Bach Dang 938, Chi Lang 1427, Lam Son 1418), Viet su luoc, SGK Lich su va Dia li lop 4-8 (Ket noi tri thuc / Canh dieu), museum labels (Bao tang Lich su Quoc gia, Bao tang Chien thang Dien Bien Phu). None of these was read for this draft.

## Unverified / for the teacher to check
- All coordinates are approximate (two decimals, rough).
- Fact lines for the 6 common-knowledge cards (My Son = Cham temple towers; Oc Eo = ancient archaeological site; Con Dao = prison of the French colonial period; Pac Bo = Nguyen Ai Quoc worked there in 1941; Dong Son = village the Dong Son culture is named after, on the Ma River; Kim Lien/Lang Sen = Ho Chi Minh's home village).
- Dates inside fact lines that come from game data: 1771 (Tay Son), 1418 (Lam Son), 1427, 1785, 1789, 1858, 1911, 1954, 1975.
- `modern` (present-day province) strings use province names as the author knew them; Vietnamese provinces were merged in 2025, so several names may now be out of date. The screen says province names are only a modern aid. A teacher should update them against a current map.
- Region names (e.g. "Thanh - Nghe - Tinh", "Nam Trung Bo va Tay Nguyen") are conventional groupings, not an official classification.
- Difficulty: only 1 card in the north-west (Dien Bien Phu); more verified north-west sites are wanted.
- The Co Loa card says Ngo Quyen's capital is documented while the link to the capital of Au Lac is legend; check wording.

## Review fixes (round 2)
- Labels: the 14 cards that came from the game's own data keep label `true` in the data but all carry `draft: true`; the screen shows "? from the game's own data, not yet checked" (never the tick) and the unsure note, until a teacher signs a card off (remove `draft`). The tick appears only for `true` without `draft`.
- `co_loa` is now `legend-disputed` (fact mixes Ngo Quyen's capital with the legend link to Au Lac). The Ngo Quyen capital claim (939) is itself unverified: not read from any source here.
- Source lines no longer show developer file paths; they say "the game's own place/codex cards (draft)" and list what to check against (Dai Viet su ky toan thu, textbooks). None was read.
- `modern` for Tien Giang, Quang Nam (x2), Binh Dinh, Ba Ria - Vung Tau now shows the 2025 name plus "before 2025: old name" (Dong Thap, Da Nang, Gia Lai, Ho Chi Minh City). These mappings come from the author's memory of the 2025 reorganisation, NOT a source read here: teacher to verify the whole list (also Hai Phong, Phu Tho, Ninh Binh, Quang Tri, Dak Lak, An Giang may have merged; unchecked).
- Scoring: neighbour credit (1 star) now also needs the pin within max(2 x radius_km, 150 km) of the true spot.
- Pad: islands (incl. Con Dao, Van Don) drawn; Hoang Sa and Truong Sa in a small inset, never scored; Confirm above the pad; wheel scrolls the page; focus ring.
- Not fixed: Hoang Sa/Truong Sa inset positions are schematic; stars are still uncapped; a tap in the centre of a region still scores 2 on cards in that region (by design).
