# Research notes: "Hau can" (supply run, route `supply_run`)

AI draft. Needs a teacher / historian to check. I read only Wikipedia summaries and a few press articles, not the primary chronicles (Dai Viet su ky toan thu, Lam Son thuc luc) or Vietnamese military-history monographs. Every number in the levels (stocks, demands, days, capacities, hazard rates) is a game number, not history, and the screens say so.

## Sources read
- S1: Wikipedia, "Lam Son uprising" (logistics paragraphs only; the page was read to about the first half).
- S2: Wikipedia, "Mongol invasions of Vietnam" (1285 and 1287-88 sections).
- S3: Wikipedia, "Nguyen Hue" / Quang Trung (1788-89 campaign).
- S4: Wikipedia, "Battle of Dien Bien Phu" (first ~100k characters).
- S5: Wikipedia, "Ho Chi Minh trail" (cites Pribbenow, Morrocco, Nalty, JCS).
- S6: VOV World, "Pack-bikes: a symbol of will in the Dien Bien Phu victory"; HistoryNet, "Pedal power: bicycles in wartime Vietnam"; web-search summaries of Bao Nghe An and Vietnam News articles on pack bicycles.

## Cards used (src/data/supply_run.json "facts")
| Level | Claim in the card | Label | Support |
|---|---|---|---|
| hc01 | 1418 Chi Linh: food shortage under Ming siege; 1423 bamboo shoots/vegetables, elephants and horses killed for food; Feb 1418 envoys to Lan Xang asking for food, weapons, elephants | true (verify) | S1 |
| hc02 | Late 1424 Nguyen Chich: Nghe An as rear base; 1425 Dinh Liet at Do Gia holds the supply route; June 1425 Dinh Le ambushes Ming convoys at Dong Dinh | true (verify) | S1. A specific "rice station" network was not found; the card says the game only illustrates |
| hc03 | 1285: Yuan supply network overextended; grain removed from Thang Long before they entered; evacuated 9 June 1285; later called "vuon khong nha trong" | true | S2 (the slogan name is later teaching usage, not checked in a primary source) |
| hc04 | Jan 1288 Tran Khanh Du vs Zhang Wenhu's supply fleet; 5 Mar 1288 lack of food forces Yuan back to Van Kiep; retreat 30 Mar | disputed (destroyed vs captured; Van Don is also named by other accounts) | S2 says "destroyed"; I could not confirm other versions |
| hc05 | 22 Dec 1788 Quang Trung proclaimed; recruitment in Nghe An; ~60,000 to ~100,000 (uncertain); 15 Jan 1789 Tam Diep, five columns; Tet attack | true, numbers uncertain | S3 gives no source detail for the troop numbers |
| hc06 | Dien Bien Phu: thousands of porters, heavy artillery moved through mountains; pack bicycles carry several times a pole porter; loads vary by source so none quoted | true | S4 (photo caption only for "thousands"), S6 |
| hc07 | Sept 1959 Group 559 founded; early goods by labour, bicycles, ox carts, then trucks; motto; 20-30 t/day capacity 1964 | true | S5 (motto cited to Pribbenow; capacity to Pribbenow) |
| hc08 | End 1967: 2,959 km vehicle-capable roads (JCS); 1970: 40,000 t moved, 3.4% loss (Pribbenow); up to 43,000 workers (Nalty) | true (as cited by S5) | S5, secondary |

## Left out on purpose
- Porter totals for Dien Bien Phu (the often-cited numbers vary widely and I could not verify them).
- Bicycle load records in kg (sources disagree: 200-370 kg).
- Any claim about how Quang Trung's army was actually fed on the march (not in S3).
- Any named "rice stations" for Lam Son beyond the ones in S1.
- The Vietnamese translation of the Group 559 motto is mine; S5 gives the English.

## Game vs history
- Units (elephant, ox cart, pack bicycle, truck, boat, porter) and their capacities and speeds are game values. Elephants carrying cargo for Lam Son is plausible (S1 mentions elephants) but not documented as a transport service.
- Level 5 is explicitly marked as "how the army was fed is not well recorded".
- Hazard days in levels 4, 6, 7, 8 are neutral cargo-loss events (patrols, air attack, landslide). No casualties are shown.
- Seizure days in levels 3 and 4 are invented villages, not recorded events.

## Fact-check pass (history review)
- Group 559: founded 19 May 1959 (nhandan.vn; en.wikipedia Group 559). en.wikipedia 'Ho Chi Minh trail' says September 1959, so the text states both. The motto is from one English source only; the Vietnamese wording could not be verified, and the VI text had a different wording from the EN text, so both were replaced with one attributed line.
- Quang Trung troop figures: Wikipedia gives about 20,000 growing to 100,000 after Nghe An recruiting. The unsupported '60,000 at the start' was removed.
- Yuan grain fleet: sources say sunk, captured or driven back (Wikipedia: forced back toward Hainan). Fact card already says 'destroyed or captured'.
- 1288 dates (5 Mar, about 30 Mar) match Wikipedia. 2,959 km (JCS), 40,000 t / 3.4% (1970), 43,000 workers: match en.wikipedia Ho Chi Minh trail; its '1964: 20-30 tonnes per day' kept.
