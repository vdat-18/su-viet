# Ten xua, ten nay (old_names) - research notes

AI draft. Needs a teacher or historian to check before it is called finished.

## Current administrative structure
- Resolution 202/2025/QH15 (National Assembly, 12 June 2025): 63 provincial units merged into 34 (28 provinces, 6 centrally run cities), in force from 1 July 2025.
- Sources read: en.wikipedia "Provinces of Vietnam" (merger table); search results from tuoitre.vn, vnexpress.net, luatvietnam.vn (resolution text, not read in full).
- Used in the data (province -> former units merged in): Phu Tho (+Vinh Phuc, Hoa Binh), Bac Ninh (+Bac Giang), Ninh Binh (+Ha Nam, Nam Dinh), Hai Phong (+Hai Duong), Hue (was Thua Thien Hue province, now a city), Da Nang (+Quang Nam), Gia Lai (+Binh Dinh), Khanh Hoa (+Ninh Thuan), Ho Chi Minh City (+Binh Duong, Ba Ria - Vung Tau). Hanoi and Thanh Hoa unchanged.
- Data exposed to change: every item with a "was" field, and the "provinces" table in src/data/old_names.json (single place to update). The year-based text does not change.
- Not verified: whether district-level units still exist inside cities; the data avoids district names where possible (it only says "khu Cho Lon (cac quan 5, 6 truoc day)").

## Facts and sources
Two sources were reached for: country names (Wikipedia "Names of Vietnam" + nhandan.vn / znews.vn summaries), Tourane/Da Nang (danang.gov.vn + HAL journal article on the concession 1884-1889), Champa capitals (Wikipedia Vijaya / Panduranga / Indrapura pages and a second web result set), Hoi An / Faifo (Wikipedia + hoianheritage.danang.gov.vn), Hai Phong 1887/1888 (vnexpress + vinwonders results).
The rest rests on standard Vietnamese textbook knowledge and ONE source or memory only; these need review (listed in the final report): Giao Chi/Cuu Chan/Nhat Nam 111 BC; Giao Chau 203; An Nam 679; Tong Binh dates; Dai La 866 / Cao Bien; Dong Quan 1407-1428; Dong Do 1397; Dong Kinh c.1430; Ke Cho; Hoa Lu 968-1009; Tay Do 1397/1398; Thuan Hoa 1306-1307; Phu Xuan 1687 (Nguyen Phuc Thai), 1788 (Quang Trung); Gia Dinh 1698; Phien An 1808/1832; Dang Trong / Dang Ngoai; Bac/Trung/Nam Ky; Cho Lon late 18th c.; Kauthara 1653; Panduranga 1832; 1 Sept/2 Sept 1945 and 2 July 1976.

## Left out on purpose (unsure)
- "Older names of Hai Phong": searched, found nothing reliable beyond the 1887 province and 1888 city (and the Kien An split). Not stated.
- The year Tourane went back to Da Nang: sources disagree (1950 was suggested but not confirmed). Not stated.
- Hanoi name history after 1831 beyond one line; Viet Nam Cong hoa (1955-1975); Chau O / Chau Ly locations; Thanh Chiem / Dinh Cham.
- Origin of "Sai Gon" (Prey Nokor, Tai Ngon, kapok trees): labelled legend / debated.
- Exact Long Bien site: debated, so not used in the quiz.

## Labels
true = well documented; legend = legendary or debated (Xich Quy, Van Lang, Au Lac dates, Phong Chau, Long Bien, Prey Nokor, Faifo origin, Sai Gon origin).
