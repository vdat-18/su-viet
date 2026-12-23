# Map trail (map_trail) - research notes

AI draft, needs teacher / historian review. Data: src/data/map_trail.json. Every stop is a place of src/data/places.json (rough sketch coordinates, some flagged uncertain there). No new coordinates were invented: candidate stops with no entry in places.json (Tam Diep, Van Kiep, Xuong Giang) were NOT used, because two sources for their coordinates were not found in this pass. Dates and one-line facts come from docs/research/campaign_maps.md (two sources each, already fact-checked there) unless stated below.

## Quang Trung's march north, 1788-1789 (true; one stop disputed)
- Hue (Phu Xuan) Dec 1788: Nguyen Hue takes the reign name Quang Trung and marches north. Nghe An: pause to recruit. Ngoc Hoi: dawn of 30 Jan 1789 (5th day of Tet). Dong Da and Thang Long: early 1789, Sun Shiyi (Ton Si Nghi) flees over the Red River losing his seal.
- Sources: en.wikipedia.org "Battle of Ngoc Hoi-Dong Da"; vietsu.org "Quang Trung dai pha quan Thanh nam 1789"; nguoikesu.com "Tran Ngoc Hoi - Dong Da nam 1789"; nguoivietdallas.com (Ngoc Hoi 30 Jan 1789).
- Nghe An recruiting stop: found in Vietnamese popular accounts (nguoivietdallas.com) and school textbooks; only ONE web page was re-read in this pass, so confidence is medium. Marked disputed; the map dot is placed on the "Vinh - Ben Thuy" place as an approximation of "Nghe An".
- Left out on purpose: the Tam Diep meeting (15 Jan 1789 = 20th of the 12th lunar month, per vietsu.org and nguoikesu.com; no coordinates verified), exact day for Dong Da (same Tet days; sources describe Tet movements slightly differently), how Sam Nghi Dong died (legend).
- Ngoc Hoi and Dong Da share the sort key 17890130 (same days); order in the route follows the standard textbook order.

## Spring 1288: Van Don to Bach Dang (true; Van Don date disputed)
- Van Don: Tran Khanh Du breaks the Yuan supply convoy (Jan 1288 per giaoduc.net.vn, 13 Feb 1288 per Dan Viet; sunk vs captured differs) - marked disputed. Thang Long: Yuan leave 5 Mar 1288. Bach Dang: 9 Apr 1288 (8th day of 3rd lunar month), stakes as in 938, Omar (O Ma Nhi) captured.
- Sources: en.wikipedia.org "Battle of Bach Dang (1288)"; vi.wikipedia.org "Tran Bach Dang (1288)"; giaoduc.net.vn; voer.edu.vn; laodong.vn (9 Apr 1288 confirmed again in this pass).
- Only 3 stops (2 questions): Van Kiep (Omar's fleet left from there; one date given as 30 Mar 1288 by one page, 7-8th of 3rd lunar month by others) was not used for lack of verified coordinates. The title says Van Don to Bach Dang, not "Tran Hung Dao's route", because the stages are Tran strikes and Yuan retreat, not one commander's march.

## Lam Son uprising: Lam Son to Dong Quan (label disputed: details)
- Lam Son 1418 uprising begins; Tot Dong - Chuc Dong 7 Nov 1426, Wang Tong retreats into Dong Quan; Chi Lang autumn 1427, Liu Sheng killed; Dong Quan oath, 10 Dec 1427, Wang Tong withdraws.
- Sources: en.wikipedia.org "Lam Son uprising", "Battle of Tot Dong-Chuc Dong", "Battle of Chi Lang"; vietnam.vn, vtcnews.vn, baotanglichsu.vn.
- Disputed: Liu Sheng's death is dated 20 Sept, 8 Oct or 10 Oct 1427 by different pages (re-checked in this pass), so only "autumn 1427" is used; Tot Dong place is flagged uncertain in places.json; 10 Dec 1427 is the usual end date. This is a set of key stages, not one continuous march (said in the route intro). Xuong Giang (Bac Giang) is omitted: its siege/battle dates (8 Sep vs 3 Nov 1427) conflict and coordinates are unverified.

## Spring 1975: Buon Ma Thuot to Saigon (true)
- 10 Mar 1975 Buon Ma Thuot; Hue and Da Nang taken by the end of March; 30 Apr Saigon, tanks at the Independence Palace, Duong Van Minh orders surrender.
- Sources: en.wikipedia.org "Ho Chi Minh Campaign"; vnexpress.net, sggp.org.vn. Exact days for Hue / Da Nang are not given (only "end of March"). Wording follows the campaign_maps convention (Vietnamese text says "giai phong", English text says "fell to the PAVN").

## Items for expert review
1. Whether "Nghe An" should be shown at Vinh at all (or left off the map).
2. Wording of the 1975 facts in both languages (neutral naming).
3. Whether a 3-stop route (1288) is worth keeping.
4. Route variants: none included. No disputed alternative PATH was found in two sources, so disputes are labelled per stop (date or position), not as separate paths.
