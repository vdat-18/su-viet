# Research notes: "Đúc trống đồng" (bronze_cast)

AI draft, needs expert review. All game numbers (alloy percentages, temperatures, tolerances, stars) are invented for play and are labelled on screen as game-only.

## Facts used on screen, with sources and confidence

| Claim in game | Source(s) | Confidence |
|---|---|---|
| Ngọc Lũ drum: found 1893-1894 in Hà Nam; now Vietnam National Museum of History; face about 79.3 cm, base about 80 cm, height 63 cm; 14-ray sun in the centre; 16 concentric bands; museum date "c. 3rd-2nd century BC" | baotanglichsuquocgia.vn "The Ngoc Lu drum (Lsb.5722)" (read); baotanglichsu.vn "National Treasures: The Ngoc Lu drum" (search snippet) | High for size, star and museum date |
| Another page gave "circa 2500-2000 BCE" for the same drum, which conflicts | search result snippet only | Not used. The card says "the museum dates it to about the 3rd to 2nd century BCE; other sources may differ" |
| Ngọc Lũ: birds, boats and disguised people on the mantle/rim; geometric designs and tangent circles with dots; deer, hornbills and egrets on the outer panels | National Museum page (birds, boats, disguised people, tangent circles); Wikipedia "Dong Son drum" (deer, hornbills, egrets) | Medium to high |
| Hoàng Hạ drum: found 1937; feather-crowned men with spears, two musicians; height about 61.5 cm, face about 79 cm | Wikipedia "Dong Son drum"; a distribution study cited in a search result (H 61.5, D 79) | Medium. Find place not stated in the game |
| Cổ Loa drums: found near Cổ Loa; Cổ Loa I about 57 cm tall, 73.6 cm across; drummers and spear-carrying warriors | Wikipedia; same distribution study | Medium. Find place "near the Cổ Loa citadel" from the drum's name, to verify |
| Star ray counts of Hoàng Hạ and Cổ Loa | Sources conflict (16-point for Hoàng Hạ in one place) | Not stated in the game |
| Age: Dong Son style drums made from about 600 BCE or earlier to about the 3rd century CE; up to about 1 m tall, up to about 100 kg; Phạm Huy Thông (1990) groups Heger I drums A to E | Wikipedia "Dong Son drum" | Medium. Shown as a range, never as one date |
| Casting method: Wikipedia says lost-wax; Smarthistory says piece-mould or lost-wax | Wikipedia; Smarthistory (page not fetched, only the search snippet) | **Debated (còn tranh luận)**. The game says so on the mould screen and on a card and does not teach one method |
| Alloy: mostly copper with tin and lead; a study of 27 Dong Son type samples found 21 leaded copper alloys; lead lowers melting point and helps flow; exact ratios vary by drum | search result summaries (peer-reviewed analyses of many drums); popular sources give conflicting percentages | Medium. The game shows no historical percentages. Its sliders are a toy model (see below) |

## Motifs offered in the game and their attestation

sun/star (Ngọc Lũ 14 rays), bird (Ngọc Lũ), boat (Ngọc Lũ), feathered people (Ngọc Lũ, Hoàng Hạ), deer (Ngọc Lũ), dotted tangent circles (Ngọc Lũ). Each hint on screen names only drums for which a source above supports the motif. The `real` lists in `src/data/bronze_cast.json` mirror this table.

## Game model (not history)

- Alloy: hardness = 15 + 3.5*tin - 0.8*lead; ring (sound) = 35 + 5*tin - 8*max(0, tin-12) - 1.2*lead; flow = 55 + 3*lead - 2*tin. Chosen only so tin hardens and clears the tone up to a point, too much tin turns brittle and dull, and lead flows better but softens and dulls the tone. Plausible in direction, invented in numbers.
- Furnace temperature 20-120, fuel 0-100, bellows pressure and charcoal slumps are game units.
- Stars: 0.45, 0.70, 0.90 of a weighted score.
- The drawn drum is a game picture, not a copy of any real drum.

## For the reviewer

1. Confirm the Hoàng Hạ and Cổ Loa find places and dates before adding them.
2. Confirm the Ngọc Lũ date range with the museum label.
3. Decide whether the casting card should name specific researchers on each side of the debate.

## Fact-check pass (history review)
Source: National Museum of Vietnamese History pages (baotanglichsu.vn) for Ngoc Lu and Hoang Ha; en.wikipedia Co Loa.
- Ngoc Lu: found 1893 (Nhu Trac), height 63 cm, face 79.3 cm, 14-ray sun, boats, birds, deer, tangent circles: confirmed. CORRECTED the museum dating: the page says 2,500-2,000 years ago, not '3rd-2nd century BCE'.
- Hoang Ha: found 1937, 61.5 cm tall, face 78.5 cm (was 'about 79'). The museum page lists warriors with weapons and drummers; 'feather-crowned spear carriers' dropped from this card.
- Co Loa I: 57 cm x 73.6 cm (Wikipedia); the unsupported motif sentence was removed.
