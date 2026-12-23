# Doc luoc do: huong va chu giai (route map_legend_reader, prefix ldo_)

Ban nhap, can giao vien kiem tra. Skill-focused practice: reading a legend, compass directions, comparing positions on a static sketch map.

## What is computed, what is classified
- Directions: bearing = atan2(dlon * cos 16 deg, dlat) from the lat/lon in `src/data/places.json`, split into 8 sectors of 45 degrees (N is -22.5..22.5, NE 22.5..67.5, ...). Questions keep at least 6 degrees from a sector border and at least 1.5 degrees between the two places. Example: Co Loa (21.11, 105.87) to Hue (16.47, 107.58) has bearing about 160 degrees: south, a little east. Places flagged `uncertain` are never used in direction questions or as an answer to an extreme question (an extreme question may show one as a wrong option, drawn with a dashed ring and "chua chac"). Labels never overlap: two places on one question need a gap of 0.7 degree latitude or 3 degrees longitude.
- Northernmost / southernmost: highest / lowest latitude, with a gap of at least 0.5 degree to the runner-up.
- Nearest the sea: distance to the east and south coast of the vnmap sketch outline (first 28 points of `MapView.OUTLINE`), gap of at least 40 km to the runner-up. This is the distance on a rough sketch, not a surveyed distance; the explanation says "tren luoc do phac".
- Symbol kind (capital / battle / relic) per place: `src/data/map_legend_reader.json`. This is a game-side classification of the clue text in places.json, not a new fact: capital = clue names a capital (Co Loa, Hoa Lu, Hue, Thang Long, Tay Do); battle = clue describes a battle, ambush or attack (Bach Dang, Chi Lang, Tot Dong, Ngoc Hoi, Dong Da, Rach Gam, Dien Bien Phu, Buon Ma Thuot, Van Don, Nhu Nguyet, Da Nang); relic = other historic sites and landmarks. The symbol question draws only from an allowlist (`symbol_pool` in the data file) of unambiguous, non-uncertain places: capital Co Loa, Hoa Lu, Hue, Tay Do; battle Bach Dang, Chi Lang, Ngoc Hoi, Dong Da, Rach Gam, Dien Bien Phu, Buon Ma Thuot; relic Lam Son, Song Gianh, Ben Hai, Hoi An. Ambiguous places (Me Linh, Thang Long, Hat Mon, Yen Bai, Sai Gon, Da Nang) and all uncertain places never appear in it; they remain in `kinds` only for completeness.
- The march arrow appears only as a legend symbol and in the "build the legend" mode. No campaign route is drawn from campaign_maps.json, so no new claim about any army's route is made.
- Uncertain places are drawn with a dashed ring and the words "chua chac".

## Sources (2 independent) and confidence
1. SGK Lich su va Dia li 4 (Canh dieu, Ket noi tri thuc, Chan troi sang tao), bai 1 "Lam quen voi phuong tien hoc tap mon Lich su va Dia li" and the VNEN "Lam quen voi ban do" lesson: a map has a title, directions, scale and a legend (these lesson pages show that such elements are taught, but some workbook exercises ask which element is missing from a figure, so not every sketch map has all of them: the intro therefore says "usually"); directions follow the convention up = north. Found via loigiaihay.com and vietjack.com lesson pages (2026-12 web search).
2. Dia li 6 lesson on "Phuong huong tren ban do" (vietjack.com theory and quiz pages) and the Chuong trinh GDPT 2018 mon Lich su (lawnet.vn copy of the Bo GDDT programme): 8 main directions; north at the top, south below, east right, west left; reading a map legend is a skill of the programme.
- Not verified: the claim that maps in the textbooks "usually" carry a legend and directions rests on lesson-help sites only; the official SGK pages were not opened.
- Confidence: high that the 8-direction convention and "legend + direction" are taught; medium on which exact grade each skill is assigned to (web search returned lesson-help sites, not the official textbook PDFs; the Bo GDDT programme text was not opened in full). Latitude / longitude come from places.json, whose own note says they are approximate.

## What a teacher must check
- The wording "Ban nhap, can giao vien kiem tra" is shown on the home screen.
- The three symbol meanings and which place gets which symbol (map_legend_reader.json). Some places could reasonably take two (Hue is a capital and was attacked in other periods; Thang Long is a capital and a battle site).
- Sketch coordinates: directions between places a few degrees apart are not asked; the sea-distance question depends on the rough coast outline.
- Whether the legend order and symbol shapes (star, crossed disc, triangle, arrow) match the textbook the class uses.
- Official source confirmation of the grade at which 8 directions and the legend are taught (see medium confidence above).
