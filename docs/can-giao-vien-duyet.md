# Cần giáo viên duyệt

Chữ và tranh do AI soạn nháp. Tất cả đều **chưa được giáo viên duyệt**. Cập nhật 2027-01-02.

Làm theo thứ tự từ trên xuống; hết giờ ở đâu thì dừng ở đó, phần trên quan trọng hơn phần dưới. Mỗi dòng là một mục. Đổi ☐ thành ☑ khi đúng; nếu cần sửa, ghi ngay vào cột cuối.

| Phần | Nội dung | Số mục |
|---|---|---|
| 1 | Câu hỏi còn mở | 3 |
| 2 | Thẻ rút gọn về chủ đề nhạy cảm hoặc còn tranh luận nhiều | 21 |
| 3 | Các thẻ rút gọn còn lại, và 5 ghi chú trận đánh rút gọn | 70 |
| 4 | Thẻ sử, lời thoại, biểu ngữ, luật chơi (4A đến 4D) | 239 |
| 5 | Tranh minh họa | 57 tranh ghép và vài tranh cũ |
| 6 | Đã sửa, chỉ để biết | |
| 7 | Cảnh 3D: câu hỏi về hình vẽ | 32 |

Lời kể đã thu âm có chỗ cần sửa nằm ở `docs/thu-am-lai.md`. Danh sách rủi ro tự động cho toàn bộ dữ liệu nằm ở `docs/teacher-review-pack.md` (bản đó cũ hơn dữ liệu hiện nay).

Vị trí `ep26b` `c26b_campuchia` nghĩa là: tệp `src/data/episodes/ep26b_....json`, thẻ có `id` là `c26b_campuchia`. Bản ngắn nằm ở mục `short`, thẻ đủ ở mục `body`.

Nhãn là một trong: sử thật, truyền thuyết / còn tranh cãi, hư cấu, hoặc luật chơi (không phải sử).

Không nằm trong bảng này: chữ của các trò bài chòi, cờ gánh, truyện tranh, ghép ba, nhập vai, nối từ (đang được làm riêng).

## 1. Câu hỏi còn mở (chưa sửa)

1. ep11, lời kết cũ: "Lưu Hoằng Tháo tử trận". Có cần nói Toàn thư ghi bị bắt rồi bị giết?
2. Lời thoại trong trận (`barks`) không có nhãn hư cấu riêng trên màn hình. Câu gắn với người thật (Ngô Quyền) có cần ghi chú không?
3. Biểu ngữ sau trận tướng lớn (ví dụ "Toa Đô bị giết (1285)") hiện sau một trận đánh do game dựng: học sinh có hiểu nhầm chính mình là cách ông ta chết không?

Đã đối chiếu trực tiếp bản chữ Hán [Đại Việt sử ký toàn thư, Bản kỷ q.5](https://zh.wikisource.org/wiki/大越史記全書/本紀卷之五) ngày 2026-12-25: cọc phủ cỏ, khiêu chiến lúc triều lên rồi giả thua, bắt Ô Mã Nhi (1288), chém Toa Đô ở Tây Kết (1285). Phần 938 dựa theo `docs/research/ep11-bachdang-938.md`. Các số phận còn lại đối chiếu với thẻ sử trong game, chưa đọc lại nguyên bản.

## 2. Thẻ rút gọn: xem trước

Sau mỗi đợt đánh, thẻ sử dài hiện bản ngắn (tối đa 40 chữ mỗi thứ tiếng); nút "Đọc thêm" mở thẻ đủ. Thẻ đủ và Sử Ký không đổi. Việc cần làm: bản ngắn có đúng, có cân bằng và có làm người đọc hiểu lệch vì phần đã bớt không.

| Xong | Vị trí | Bản ngắn (tiếng Việt) | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|---|
| ☐ | ep26b `c26b_campuchia` | Khmer Đỏ đánh nhiều làng biên giới Việt Nam và gây tội ác diệt chủng ở Campuchia. Ngày 7/1/1979 quân Việt Nam vào Phnom Penh. Việt Nam nói là giúp dân thoát diệt chủng; nhiều nước gọi là xâm lược. | The Khmer Rouge attacked Vietnamese border villages and committed genocide in Cambodia. On 7 January 1979 Vietnamese troops entered Phnom Penh. Viet Nam said it was helping people escape genocide; many countries called it an invasion. | Sử thật | Đã bớt: từ năm 1977; ước tính hàng triệu người chết; lực lượng Campuchia cùng tiến vào; ở lại 10 năm; tên các nước phản đối |
| ☐ | ep26b `c26b_north` | Ngày 17/2/1979, quân Trung Quốc tiến vào các tỉnh biên giới phía Bắc, đến giữa tháng 3 thì rút. Hai phía đều thương vong lớn, đánh giá cuộc chiến khác nhau. Quan hệ được bình thường hóa năm 1991. | On 17 February 1979 Chinese forces entered the northern border provinces, withdrawing in mid-March. Both sides suffered heavy losses and judge the war differently. Relations were normalised in 1991. | Sử thật | Đã bớt: căng thẳng và đụng độ nhiều năm sau 1979 |
| ☐ | ep19c `c19c_hoangsa` | Theo Phủ biên tạp lục (Lê Quý Đôn, 1776), chúa Nguyễn lập đội Hoàng Sa gồm dân binh Quảng Ngãi, mỗi năm ra các đảo Hoàng Sa. Năm lập đội và nhiều chi tiết còn được bàn. | According to Phu bien tap luc (Le Quy Don, 1776), the Nguyen lords set up the Hoang Sa team of Quang Ngai militia, who sailed to the islands each year. Its first year and other details are still discussed. | Sử thật | Đã bớt: đội Bắc Hải và Trường Sa; câu về chủ quyền ngày nay |
| ☐ | ep21b `c21b_hoangsa` | Đại Nam thực lục ghi năm 1816 vua Gia Long sai thủy quân ra Hoàng Sa khảo sát đường biển. Trung Quốc cũng tuyên bố chủ quyền quần đảo này; hai bên hiểu các tài liệu cũ khác nhau. | The Dai Nam thuc luc says that in 1816 Emperor Gia Long sent naval men to survey the sea routes at Hoang Sa. China also claims the islands; the two sides read the old documents differently. | Sử thật | Đã bớt: các lần đo đạc, dựng đền và bia thời Minh Mạng; bản đồ Đại Nam; tên gọi Tây Sa |
| ☐ | ep24b `c24b_trachnhiem` | Cuối năm 1946, xung đột nổ ra ở Hải Phòng rồi Hà Nội; ngày 19/12 ta quyết định kháng chiến. Do Pháp chủ động gây ra hay cả hai phía có trách nhiệm, các nhà sử học còn tranh luận. | In late 1946 fighting broke out in Hai Phong, then Hanoi; on 19 December Viet Nam decided to resist. Whether France deliberately provoked it or both sides share responsibility, historians still debate. | Truyền thuyết / còn tranh cãi | Đã bớt: số người chết ở Hải Phòng; tối hậu thư của Pháp; ai giữ ý kiến nào về trách nhiệm |
| ☐ | ep25b `c25b_civilians` | Tháng 12/1972, bom trúng Bệnh viện Bạch Mai và phố Khâm Thiên, nhiều thầy thuốc và người dân thiệt mạng. Tổng số dân thường thiệt mạng được ghi khác nhau: 1.624 hoặc 2.368 người. | In December 1972 bombs hit Bach Mai Hospital and Kham Thien Street, killing many medical staff and residents. The total number of civilians killed is recorded differently: 1,624 or 2,368. | Sử thật | Đã bớt: 28 thầy thuốc và nhân viên; 278 đến 287 người ở Khâm Thiên; nguồn của hai con số tổng |
| ☐ | ep24b `c24b_background` | Sau 2/9/1945, nước ta gặp giặc đói, giặc dốt và giặc ngoại xâm. Nạn đói 1944 – 1945 ở miền Bắc làm rất nhiều người chết; các ước tính khác nhau, từ khoảng 400.000 đến 2 triệu. | After 2 September 1945 the country faced hunger, illiteracy and foreign invasion. The famine of 1944 - 1945 in the North killed very many people; estimates differ, from about 400,000 to 2 million. | Sử thật | Đã bớt: "cuối năm 1944 – giữa năm 1945" thành "1944 – 1945"; phần lớn dân chưa biết chữ |
| ☐ | ep25b `c25b_views` | Việt Nam gọi 12 ngày đêm tháng 12/1972 là 'Hà Nội – Điện Biên Phủ trên không'; tài liệu Mỹ gọi là Chiến dịch Linebacker II. Ảnh hưởng tới Hiệp định Paris được đánh giá khác nhau. | Viet Nam calls the 12 days and nights of December 1972 'Hanoi - Dien Bien Phu in the air'; US documents say Operation Linebacker II. Historians judge its effect on the Paris Accords differently. | Truyền thuyết / còn tranh cãi | Đã bớt: tên "Christmas bombing" |
| ☐ | ep19c `c19c_taynambo` | Khoảng 1750 đến 1757, Chân Lạp và Mạc Thiên Tứ dâng đất cho chúa Nguyễn; phần lớn đồng bằng sông Cửu Long từ đó thuộc Đàng Trong. Sử Campuchia coi là mất đất. Mốc năm mỗi sách hơi khác nhau. | Between about 1750 and 1757, Chan Lap and Mac Thien Tu offered lands to the Nguyen lord; most of the Mekong Delta then belonged to Dang Trong. Cambodian history sees a loss of its land. Dates differ slightly between books. | Sử thật | Đã bớt: tên các đạo; vì sao Chân Lạp suy yếu |
| ☐ | ep19c `c19c_khanhhoa` | Theo sử Việt, năm 1653 quân Champa đánh Phú Yên; chúa Nguyễn Phúc Tần đáp trả, lập dinh Thái Khang ở vùng Khánh Hòa. Phần đất Champa còn lại bị sáp nhập hẳn vào Việt Nam năm 1832. | According to Viet records, in 1653 Cham troops attacked Phu Yen; Lord Nguyen Phuc Tan answered and set up Thai Khang district in the Khanh Hoa area. The remaining Champa lands were finally joined to Vietnam in 1832. | Sử thật | Đã bớt: ranh giới sông Phan Rang; người Chăm và tháp Po Nagar ngày nay vẫn còn |
| ☐ | ep19c `c19c_sulieu` | Nhiều chi tiết trong bài còn được các nhà sử học bàn, như năm cưới của công chúa Ngọc Vạn, năm lập đội Hoàng Sa. Sử Việt Nam, sử Campuchia và sử Chăm nhìn giai đoạn này khác nhau. | Many details here are still discussed by historians, such as the year Princess Ngoc Van married and the year the Hoang Sa team began. Vietnamese, Cambodian and Cham histories see this period in different ways. | Sử thật | Đã bớt: các cách hiểu chữ "Nam tiến" |
| ☐ | ep21b `c21b_cam_dao` | Từ năm 1833 vua Minh Mạng ra chỉ dụ cấm đạo Thiên Chúa; nhiều giáo sĩ, giáo dân bị xử tử. Tàu buôn phương Tây cũng bị hạn chế. Ảnh hưởng tới việc đổi mới còn được bàn. | From 1833 Emperor Minh Mang issued edicts banning Christianity; many missionaries and Vietnamese Christians were executed. Western trading ships were limited too. How far this slowed change is still discussed. | Sử thật | Đã bớt: thời Gia Long khoan dung; lệnh năm 1825; lý do triều đình lo ngại; các vua sau |
| ☐ | ep21b `c21b_danhgia` | Các nhà sử học đánh giá triều Nguyễn khác nhau. Khen: thống nhất đất nước, có luật lệ, đường sá, kinh thành Huế. Chê: bảo thủ, đóng cửa, thuế nặng, chậm canh tân. Cách đánh giá còn được bàn. | Historians judge the Nguyen differently. Praised: unifying the land, laws, roads, the Hue citadel. Criticised: conservatism, closed doors, heavy taxes, slow modernisation. The judgement is still debated. | Truyền thuyết / còn tranh cãi | Đã bớt: di sản thế giới; khoảng 200 cuộc nổi dậy thời Minh Mạng; tư tưởng Nho giáo |
| ☐ | ep23b `c23b_nghetinh` | Phong trào mở đầu ngày 1/5/1930 ở vùng Vinh – Bến Thủy. Ngày 12/9/1930, nông dân Hưng Nguyên biểu tình bị máy bay Pháp ném bom, rất nhiều người chết; nay là ngày kỷ niệm Xô viết Nghệ Tĩnh. | The movement opened on 1 May 1930 around Vinh - Ben Thuy. On 12 September 1930 French aircraft bombed demonstrating peasants of Hung Nguyen and very many died; it is now the day of remembrance of the Nghe-Tinh Soviets. | Sử thật | Đã bớt: phong trào lên cao nhất từ tháng 9/1930 |
| ☐ | ep23b `c23b_date` | Tài liệu ghi các đại biểu họp từ 6/1 và về nước ngày 8/2/1930; có sách viết hội nghị kết thúc ngày 7/2. Năm 1960, Đại hội III của Đảng chọn ngày 3/2 làm ngày kỷ niệm. | Documents say the delegates met from 6 January and went home on 8 February 1930; some books end the conference on 7 February. In 1960 the Party's Third Congress chose 3 February as the anniversary. | Truyền thuyết / còn tranh cãi | Đã bớt: ngôi nhà họp ở Cửu Long chưa xác định chắc chắn |
| ☐ | ep23b `c23b_saying` | Câu 'Không thành công cũng thành nhân' thường gắn với Nguyễn Thái Học và khởi nghĩa Yên Bái. Sách báo chép lời và lúc nói khác nhau, nên chưa chắc là lời nguyên văn. | 'Khong thanh cong cung thanh nhan' ('if we do not succeed, we still become worthy people') is often linked to Nguyen Thai Hoc and Yen Bai. Books differ on wording and moment, so these may not be his exact words. | Truyền thuyết / còn tranh cãi | Đã bớt: hai cách chép "thì" và "cũng". Câu cuối đổi thành "chưa chắc là lời nguyên văn" |
| ☐ | ep23a `c23a_1908` | Tháng 6 năm 1908, một số lính Pháp ở Hà Nội bị đầu độc. Pháp cho là liên quan đến Yên Thế và lấy cớ càn quét lớn. Đề Thám liên quan đến mức nào còn được bàn luận. | In June 1908 some French soldiers in Hanoi were poisoned. The French believed Yen The was involved and used this as a reason for large sweeps. How far De Tham was involved is still discussed. | Sử thật | Đã bớt: nhiều sách nói Đề Thám có ủng hộ kế hoạch |
| ☐ | ep11 `c938_archaeology` | Các bãi cọc Yên Giang, Vạn Muối, Má Ngựa chủ yếu thuộc trận năm 1288. Bãi cọc năm 938 chưa được xác nhận chắc chắn; bãi Cao Quỳ thuộc trận nào còn tranh luận. | The stake fields at Yen Giang, Van Muoi and Ma Ngua mostly date from the battle of 1288. Stakes from 938 have not been firmly confirmed; which battle the Cao Quy field belongs to is still debated. | Truyền thuyết / còn tranh cãi | Đã bớt: nhiều chuyên gia nghiêng về trận 1288 cho bãi Cao Quỳ |
| ☐ | ep08 `c08_dates` | Toàn thư và Cương mục ghi năm 923, các sử Trung Quốc cũ ghi 930; nhiều nhà sử học nghiêng về 930. Khúc Hạo, Khúc Thừa Mỹ là cha con hay anh em, các sách chép khác nhau. | The Toan thu and Cuong muc say 923, older Chinese histories say 930; many historians favour 930. Books differ on whether Khuc Hao and Khuc Thua My were father and son or brothers. | Truyền thuyết / còn tranh cãi | Cả thẻ đủ lẫn bản ngắn không nói năm 923 / 930 là năm xảy ra việc gì. Đã bớt: Toàn thư không nhắc Khúc Thừa Dụ |
| ☐ | ep07 `c07_phung_dates` | Sách giáo khoa ghi khởi nghĩa khoảng 776–791; một số nguồn ghi 766–791 hoặc 782. Phùng An quy phục năm 791 hoặc 803. Các sách chưa thống nhất. | Textbooks date the uprising to about 776 to 791; some sources say 766 to 791 or 782. Phung An submitted in 791 or 803. Books do not agree. | Truyền thuyết / còn tranh cãi | Đã bớt: cách chép của Toàn thư; năm mất 802 |
| ☐ | ep01 `c01_hung_vuong` | Theo truyền thuyết, người con trưởng làm vua, hiệu Hùng Vương, lập nước Văn Lang, đóng đô ở Phong Châu. Sách chép 18 đời vua Hùng, nhưng danh sách này còn nhiều tranh luận. | In the legend, the eldest child became king as Hung Vuong and founded Van Lang, with its capital at Phong Chau. Books list 18 generations of Hung Kings, but the list is much debated. | Truyền thuyết / còn tranh cãi | Đã bớt: vị trí các bộ còn tranh luận |

## 3. Các thẻ rút gọn còn lại

### Truyền thuyết, còn tranh cãi

| Xong | Vị trí | Bản ngắn (tiếng Việt) | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|---|
| ☐ | ep01 `c01_lac_long_au_co` | Truyền thuyết kể Lạc Long Quân lấy Âu Cơ; bà sinh bọc trăm trứng nở trăm con. Năm mươi con xuống biển, năm mươi con lên núi. Các sách chép khác nhau ở chi tiết. | Legend says Lac Long Quan married Au Co, who bore a sac of one hundred eggs that became one hundred children. Fifty went to the sea, fifty to the mountains. Books differ on details. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep02 `c02_au_lac` | Theo sử cũ, khoảng 258–257 TCN Thục Phán đánh bại vua Hùng cuối cùng, xưng An Dương Vương, lập nước Âu Lạc, đóng đô ở Cổ Loa. Đây là truyền thống, tư liệu còn mỏng. | Old histories say that around 258-257 BCE Thuc Phan defeated the last Hung King, became An Duong Vuong and founded Au Lac, with its capital at Co Loa. This is tradition, and records are thin. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep02 `c02_my_chau` | Truyền thuyết kể Trọng Thủy, con Triệu Đà, cưới công chúa Mỵ Châu rồi làm hỏng nỏ thần, giúp cha đánh thắng. Các bản kể khác nhau. Đây là truyện dân gian, không phải sử liệu. | Legend says Trong Thuy, son of Trieu Da, married Princess My Chau and spoiled the magic crossbow, helping his father win. Versions differ. This is a folk story, not a historical record. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep04b `c04b_legend_ponagar` | Truyền thuyết kể nữ thần Po Nagar hiện ra từ biển hoặc từ mây, dạy dân trồng lúa, dệt vải. Người Việt gọi bà là Thiên Y A Na. Đây là tín ngưỡng, không phải sự kiện lịch sử. | Legend says the goddess Po Nagar appeared from the sea or the clouds and taught people to grow rice and weave. The Viet call her Thien Y A Na. This is a belief, not a historical event. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep04c `c04c_legend_hondien` | Sử Trung Hoa kể người lập nước là Hỗn Điền, từ nơi khác đến, lấy nữ chúa Liễu Diệp. Đây là truyền thuyết được ghi lại, không phải sử liệu chắc chắn; nhiều chi tiết còn tranh cãi. | Chinese histories say the founder was Hun Tian, a man from elsewhere, who married the queen Liu Ye. This is a recorded legend, not firm history, and many details are disputed. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep05 `c05_elephant` | Chuyện bà cưỡi voi, mặc áo vàng ra trận và vóc dáng lạ kỳ của bà chỉ có trong sách và truyện kể về sau. Các nhà sử học coi đó là truyền thuyết. | The stories of her riding an elephant into battle in a golden robe, and of her strange build, appear only in later books and tales. Historians treat them as legend. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep05 `c05_saying` | Sách cũ kể bà từng nói muốn cưỡi cơn gió mạnh, đạp sóng dữ, chém cá kình ở biển Đông. Từng chữ được chép khác nhau, chưa chắc là lời bà nói thật. | Later books say she once declared she wished to ride the great winds, tread the fierce waves and slay the sea whales. The wording differs between books, and it may not be her real words. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep05 `c05_end` | Các sách chép khác nhau: có sách nói bà bị giết, có sách nói bà tự vẫn. Truyền thống Việt Nam kể bà hy sinh ở núi Tùng, Hậu Lộc, Thanh Hóa. Nơi an táng không rõ. | Books differ: some say she was put to death, others that she took her own life. Vietnamese tradition says she died on Tung Mountain, Hau Loc, Thanh Hoa. Her burial place is unknown. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep07 `c07_mai_dates` | Sử đời Đường ghi năm 722, nhiều học giả theo mốc này. Một số sách Việt và sách giáo khoa ghi năm 713. Chưa có kết luận chắc chắn. | Tang histories say 722 and many scholars follow it. Some Vietnamese books and school textbooks say 713. There is no firm answer. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep07 `c07_lychee` | Truyền thuyết kể ông dẫn dân phu gánh vải tiến vua Đường rồi nổi dậy. Các nhà sử học nghi ngờ, vì vải cống nhà Đường nổi tiếng là từ miền nam Trung Hoa. | A legend says he led porters carrying lychees to the Tang court and then rebelled. Historians doubt this, because the famous lychee tribute came from southern China. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep12 `c12_legend_vac_dau` | Một số sử cũ chép ông đặt vạc dầu và cũi hổ ở sân triều để răn người phạm tội. Chuyện này khó kiểm chứng, nên ở đây xếp vào truyền thuyết. | Some old chronicles say he placed an oil cauldron and a tiger cage in the court to warn wrongdoers. It is hard to verify, so it is listed here as a legend. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep14 `c14_birth_legend` | Nhiều truyền thuyết kể về lúc Lý Công Uẩn ra đời: điềm báo, ánh hào quang, dấu hiệu trên tay, lời tiên đoán. Đây không phải sử liệu chắc chắn. | Many legends surround the birth of Ly Cong Uan: omens, a glowing light, marks on his hands, prophecies. They are not firm history. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep14 `c14_dragon` | Sử cũ kể khi vua đến Đại La có rồng vàng bay lên, nên đặt tên Thăng Long. Các sách hiện đại xem đây là truyền thuyết. Điều chắc chắn là Đại La được đổi tên thành Thăng Long. | Old chronicles tell that a golden dragon rose as the king reached Dai La, so he named it Thang Long. Modern books treat this as a legend. What is certain is that Dai La was renamed Thang Long. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep18 `c18_sword_legend` | Truyền thuyết kể Lê Lợi nhận được gươm thần, sau chiến thắng trả gươm cho Rùa Vàng ở hồ Hoàn Kiếm. Truyện nói lên ước mong hòa bình của dân ta, không phải sử liệu có kiểm chứng. | A legend says Le Loi received a magic sword and, after victory, returned it to the Golden Turtle in Hoan Kiem lake. It expresses our people's wish for peace; it is not verified history. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep19b `c19b_hoanhson` | Tương truyền Nguyễn Bỉnh Khiêm khuyên Nguyễn Hoàng rằng dải Hoành Sơn có thể là nơi nương thân lâu dài. Câu này có nhiều dị bản, chỉ chép trong sách đời sau: đây là truyền thuyết, chưa chắc có thật. | Tradition says Nguyen Binh Khiem advised Nguyen Hoang that the Hoanh Son range could be a lasting refuge. The line has several versions and appears only in later books: a legend, not a sure fact. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep19c `c19c_hatien_legend` | Có chuyện kể Mạc Cửu thường thấy tiên hiện trên sông, nên đặt tên đất là Hà Tiên, nghĩa là "sông tiên". Đây là truyền thuyết dân gian, có nhiều cách kể, chưa chắc có thật. | A story says Mac Cuu often saw fairies appear on the river, so he named the land Ha Tien, "the fairy river". This is a folk legend with several versions, not a sure fact. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21b `c21b_legend_ngubinh` | Dân gian kể kinh thành được chọn đất theo phong thủy: sông Hương chảy phía trước, núi Ngự Bình như bình phong. Đây là truyền thuyết quen thuộc; phong thủy quyết định đến mức nào thì chưa chắc chắn. | Folk tradition says the capital's site was chosen by geomancy: the Perfume River in front, Ngu Binh Mountain like a screen. This is a familiar legend; how far geomancy decided the choice is not certain. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep27 `c27_debate` | Một số nhà nghiên cứu cho rằng Đổi Mới đến từ những tìm tòi, thử nghiệm trước năm 1986, không chỉ một quyết định tại Đại hội VI. Kết quả và thách thức cũng được đánh giá khác nhau. | Some researchers argue that Doi Moi grew out of searching and experiments before 1986, not only one decision at the Sixth Congress. Its results and challenges are also judged differently. | Truyền thuyết / còn tranh cãi | So với thẻ đủ: có mất ý cần thiết không |

### Sử thật

| Xong | Vị trí | Bản ngắn (tiếng Việt) | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|---|
| ☐ | ep00 `c00_hoa_binh` | Văn hóa Hòa Bình mang tên tỉnh nơi tìm thấy. Người xưa sống trong hang, dùng đá cuội ghè, săn bắt, hái lượm. Sách thường ghi khoảng 12.000 đến 10.000 năm trước; số năm chỉ là ước chừng. | The Hoa Binh culture is named after the province where it was found. People lived in caves, used chipped pebble tools, hunted and gathered. Textbooks usually give about 12,000 to 10,000 years ago; the years are only rough. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep01 `c01_arch_limits` | Khảo cổ chứng minh một xã hội đồ đồng phát triển ở Bắc Bộ. Nhưng đồ vật không ghi tên vua, nên chưa xác nhận được 18 đời vua Hùng hay các niên đại trong sách cổ. | Archaeology proves a developed Bronze Age society in northern Vietnam. But objects do not record kings' names, so the 18 Hung Kings and the dates in old books are not confirmed. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep02 `c02_arrowheads` | Ở Cổ Loa đã tìm thấy hàng vạn mũi tên đồng ba cạnh và khuôn đúc; riêng Cầu Vực năm 1959 có hơn mười nghìn chiếc. Người xưa đúc đồng rất giỏi. | Tens of thousands of three-edged bronze arrowheads and casting moulds have been found at Co Loa, over ten thousand of them at Cau Vuc in 1959. People then were skilled bronze casters. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep03 `c03_commanderies` | Triệu Đà chia vùng Âu Lạc thành hai quận: Giao Chỉ ở đồng bằng sông Hồng, Cửu Chân ở vùng sông Mã, sông Cả. Chế độ Lạc tướng của người Việt vẫn được giữ. | Trieu Da divided the Au Lac region into two commanderies: Giao Chi in the Red River plain and Cuu Chan along the Ma and Ca rivers. The local Lac lord system was kept. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep04c `c04c_trade` | Ở Óc Eo người ta tìm thấy tiền, hạt chuỗi, con dấu và một huy chương vàng La Mã thế kỷ 2. Phù Nam buôn bán rộng với nhiều nơi; đường đi từng món còn được bàn thêm. | At Oc Eo people found coins, beads, seals and a Roman gold medal of the 2nd century. Funan traded widely with many places; the exact route of each item is still debated. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep05 `c05_who` | Bà được gọi là Bà Triệu, Triệu Thị Trinh hay Triệu Ẩu; tên thật không rõ. Nhiều sách chép bà sinh khoảng năm 226, mất lúc 21–23 tuổi, nhưng con số này không chắc chắn. | She is called Lady Trieu, Trieu Thi Trinh or Trieu Au; her real name is unknown. Many books say she was born around 226 and died at 21 to 23, but these figures are uncertain. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep05 `c05_legacy` | Dù nổi dậy thất bại, Bà Triệu được nhớ đến như một nữ anh hùng chống Bắc thuộc. Cách kể về bà thay đổi theo thời gian, nên cần phân biệt sử liệu với truyền thuyết. | Although the revolt failed, Lady Trieu is remembered as a heroine against the Northern Domination. How she is told changes over time, so we should separate records from legend. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep06 `c06_van_xuan` | Năm 544 Lý Bí xưng đế, thường gọi là Lý Nam Đế, đặt tên nước là Vạn Xuân: muôn mùa xuân. Nhiều sách ghi kinh đô là Long Biên; một số sách nhắc cửa sông Tô Lịch. | In 544 Ly Bi proclaimed himself emperor, usually called Ly Nam De, and named the state Van Xuan, 'ten thousand springs'. Many books place the capital at Long Bien; some mention the To Lich river area. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep10 `c10_duong_dinh_nghe` | Dương Đình Nghệ là người Ái Châu, nay thuộc Thanh Hóa, tướng cũ của họ Khúc. Năm 931 ông đuổi quân Nam Hán khỏi Đại La. Có sách chép tên ông là Dương Diên Nghệ. | Duong Dinh Nghe came from Ai Chau, now in Thanh Hoa, and was a former general of the Khuc family. In 931 he drove the Southern Han army out of Dai La. Some books write Duong Dien Nghe. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep11 `c938_hoang_thao` | Lưu Hoằng Tháo là con vua Nam Hán, chết trong trận Bạch Đằng. Sách chép khác nhau: Toàn thư ghi ông bị bắt rồi bị giết, Tư trị thông giám chỉ ghi ông chết. | Liu Hongcao was a son of the Southern Han king and died at Bach Dang. Sources differ: the Toan thu says he was captured, then killed; the Zizhi Tongjian only records that he died. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep12 `c12_su_quan` | Sứ quân là các thủ lĩnh giữ từng vùng, như Đỗ Cảnh Thạc, Kiều Công Hãn, Phạm Bạch Hổ, Trần Lãm. Con số 12 là cách gọi chung; có sách cho rằng không đúng cho mọi thời điểm. | Su quan were local leaders holding their own regions, such as Do Canh Thac, Kieu Cong Han, Pham Bach Ho and Tran Lam. The number 12 is a common label; some books say it did not always hold. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep13 `c13_chi_lang` | Toàn thư và nhiều sách phổ thông nhắc đến ải Chi Lăng, vùng Lạng Sơn, nơi quân ta phục kích quân Tống. Một số nhà nghiên cứu cho rằng địa danh bị hiểu sai; điều này còn tranh luận. | The Toan thu and many popular books mention Chi Lang pass, in the Lang Son area, as where our forces ambushed the Song. Some researchers think the place name was misread; this is still debated. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep13 `c13_hau_nhan_bao` | Hầu Nhân Bảo, chủ tướng quân Tống, bị giết trong cuộc kháng chiến này. Nơi ông chết các sách chép khác nhau: Chi Lăng theo sử cũ, Bạch Đằng theo nhiều nghiên cứu mới. | Hou Renbao, the Song chief commander, was killed in this war. Books differ on where he died: Chi Lang in older histories, Bach Dang in many newer studies. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep14 `c14_le_end` | Vua Lê Long Đĩnh mất tháng 11 năm 1009. Triều đình tôn Lý Công Uẩn lên ngôi, lập ra nhà Lý. Ngày lên ngôi các sách ghi hơi khác nhau, thường là 20 hoặc 21 tháng 11. | King Le Long Dinh died in November 1009. The court enthroned Ly Cong Uan, founding the Ly dynasty. Books give slightly different accession dates, usually 20 or 21 November. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep14 `c14_move_1010` | Theo Đại Việt sử ký toàn thư, nhà vua dời đô về Đại La, vị trí Hà Nội ngày nay, vào tháng 7 năm Canh Tuất (1010). Ngày soạn chiếu các nguồn ghi khác nhau: 1009 hoặc 1010. | According to the Dai Viet su ky toan thu, the king moved the capital to Dai La, where Ha Noi stands today, in the seventh lunar month of 1010. Sources differ on when the edict was written: 1009 or 1010. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep16 `c16_dien_hong` | Cuối năm 1284, Thượng hoàng Trần Thánh Tông mời các bô lão đến điện Diên Hồng hỏi nên hòa hay đánh. Theo Toàn thư, tất cả đều nói: đánh. Một số sách ghi đầu năm 1285. | In late 1284 retired King Tran Thanh Tong invited elders to the Dien Hong hall to ask: peace or war? According to the Toan thu, all said: fight. Some books place this in early 1285. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep16 `c16_1285` | Năm 1285 Thoát Hoan vào từ phía bắc, Toa Đô lên từ phía nam. Quân Nguyên chiếm Thăng Long, rồi thiếu lương, bị phản công, đến tháng 6 phải rút. Số quân các sách ghi khác nhau. | In 1285 Toghon came from the north and Sogetu from the south. The Yuan army took Thang Long; short of food and under counterattack, it retreated by June. Books give different troop numbers. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep16 `c16_chuong_duong` | Mùa hè 1285, quân Trần thắng ở Tây Kết, Hàm Tử và Chương Dương rồi tiến về Thăng Long. Ngày chính xác các sách ghi khác nhau, thường là tháng 5 hoặc 6. | In summer 1285 the Tran army won at Tay Ket, Ham Tu and Chuong Duong and advanced on Thang Long. Books give different exact dates, usually May or June. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep16 `c16_toa_do` | Toa Đô chỉ huy cánh quân Nguyên từ phía nam, bị giết năm 1285. Nơi ông chết các nguồn ghi khác nhau: Toàn thư ghi Tây Kết, một số sách tiếng Anh ghi Chương Dương. | Sogetu commanded the southern wing of the Yuan army and was killed in 1285. Sources differ on where: the Toan thu says Tay Ket, some English sources say Chuong Duong. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep17b `c17b_long_dan` | Đại Việt sử ký toàn thư chép năm 1405, khi triều đình bàn đánh hay hòa với nhà Minh, Hồ Nguyên Trừng nói: “Thần không sợ đánh, chỉ sợ lòng dân không theo.” Các bản dịch khác nhau đôi chút. | The Dai Viet su ky toan thu records that in 1405, discussing war or peace with the Ming, Ho Nguyen Trung said: “I do not fear fighting; I only fear the people will not follow.” Translations differ a little. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep19 `c19_admin` | Lê Thánh Tông bỏ các chức tể tướng cũ, lập Lục bộ, Lục khoa, Ngự sử đài, chia nước thành 13 thừa tuyên. Năm hoàn thành các sách chép khác nhau, khoảng 1469–1471. | Le Thanh Tong abolished the old chief-minister posts, set up the Six Ministries, Six Offices and an Inspectorate, and divided the country into 13 provinces. Books date the completion differently, around 1469-1471. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep20 `c20_brothers` | Năm 1771, Nguyễn Nhạc, Nguyễn Huệ và Nguyễn Lữ khởi nghĩa ở Tây Sơn, Bình Định. Họ không cùng dòng họ với các chúa Nguyễn. Ai lớn hơn giữa Huệ và Lữ, các sách ghi khác nhau. | In 1771 Nguyen Nhac, Nguyen Hue and Nguyen Lu began a revolt at Tay Son, Binh Dinh. They were not of the Nguyen lords' family. Sources differ on whether Hue or Lu was the elder. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21 `c21_proclaim` | Nguyễn Huệ lên ngôi hoàng đế ở Phú Xuân, hiệu Quang Trung, khoảng ngày 22/12/1788, rồi xuất quân ra Bắc. Một số nguồn ghi ngày lên ngôi hơi khác nhau. | Nguyen Hue proclaimed himself emperor at Phu Xuan, with the reign name Quang Trung, around 22 December 1788, then set out north. Sources differ slightly on the date. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21 `c21_march` | Quân Tây Sơn xuất quân khoảng 22/12/1788, nghỉ hơn 10 ngày ở Nghệ An, đến Tam Điệp ngày 15/1/1789. Chặng thần tốc từ đêm 25/1 đến 30/1, khoảng năm ngày; cả chiến dịch khoảng 39 ngày. | The Tay Son army set out about 22 December 1788, rested over 10 days in Nghe An and reached Tam Diep on 15 January 1789. The lightning stretch, 25 to 30 January, took about five days; the campaign about 39. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21b `c21b_vietnam` | Năm 1804 Gia Long xin nhà Thanh phong vương với tên nước Nam Việt; vua Gia Khánh không đồng ý và chọn Việt Nam. Tên nước vài năm đầu các sách chép khác nhau. | In 1804 Gia Long asked the Qing court to recognise the name Nam Viet; the Jiaqing Emperor refused and chose Viet Nam. Books differ on the country's name in the first few years. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21b `c21b_dainam` | Vua Minh Mạng đổi quốc hiệu thành Đại Nam; sách Việt thường ghi năm 1838, một số sách ghi đầu năm 1839. Tên này được dùng đến cuối thời Nguyễn. | Emperor Minh Mang changed the country's name to Dai Nam; Vietnamese books usually say 1838, some say early 1839. The name was used until the end of the Nguyen era. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21b `c21b_danang1847` | Ngày 15/4/1847, hai tàu chiến Pháp đến Đà Nẵng đòi thả một giáo sĩ, rồi bắn chìm một số tàu của triều đình; số tàu các sách ghi khác nhau. Mười một năm sau là trận Đà Nẵng 1858. | On 15 April 1847 two French warships came to Da Nang to demand a missionary's release and sank some of the court's ships; books give different numbers. Eleven years later came the Da Nang battle of 1858. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep22 `c22_1862` | Ngày 5/6/1862, triều đình ký với Pháp Hiệp ước Nhâm Tuất: nhượng Gia Định, Định Tường, Biên Hòa và đảo Côn Lôn, mở ba cửa biển, cho tự do truyền đạo. | On 5 June 1862 the court signed the Treaty of Nham Tuat with France: it ceded Gia Dinh, Dinh Tuong, Bien Hoa and Con Lon island, opened three ports and allowed missionary work. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep23a `c23a_detham` | Hoàng Hoa Thám, thường gọi là Đề Thám, là thủ lĩnh nổi tiếng nhất của Yên Thế, dân gian gọi là Hùm thiêng Yên Thế. Ông bị giết hại năm 1913. Năm sinh các sách chép rất khác nhau. | Hoang Hoa Tham, usually called De Tham, was the best-known leader of Yen The; folk memory calls him the Sacred Tiger. He was killed in 1913. Books give his birth year very differently. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep23a `c23a_hoahoan` | Hai bên hòa hoãn hai lần: tháng 10 năm 1894, rồi từ tháng 12 năm 1897 đến đầu năm 1909. Nghĩa quân dùng thời gian này để giữ đất và chuẩn bị. Chi tiết các sách chép hơi khác nhau. | The two sides made two truces: in October 1894, then from December 1897 to early 1909. The fighters used the time to hold their land and prepare. Books give the details slightly differently. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep25 `c25_geneva` | Hội nghị Giơ-ne-vơ họp từ 26/4 đến 21/7/1954. Hiệp định về Việt Nam ký ngày 20/7; sách giáo khoa thường ghi 21/7. Pháp công nhận độc lập, chủ quyền, thống nhất, toàn vẹn lãnh thổ Việt Nam. | The Geneva Conference ran from 26 April to 21 July 1954. The agreement on Viet Nam was signed on 20 July; textbooks usually give 21 July. France recognised Viet Nam's independence, sovereignty, unity and territorial integrity. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep26b `c26b_baocap` | Thời bao cấp, nhà nước phân phối gạo, vải, đường, thịt theo định lượng, bằng tem phiếu và sổ gạo. Hàng thiếu. Giữa thập niên 1980 giá tăng rất nhanh, ước tính vài trăm phần trăm một năm. | In the subsidy period the state shared out rice, cloth, sugar and meat in fixed amounts, using coupons and rice books. Goods were short. In the mid-1980s prices rose very fast, by many estimates several hundred percent a year. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep26b `c26b_withdraw` | Quân tình nguyện Việt Nam ở lại Campuchia đến năm 1989; tháng 9, Việt Nam tuyên bố rút quân xong. Năm 1991, Hiệp định Paris về Campuchia được ký, mở đường cho hòa bình. | Vietnamese volunteer troops stayed in Cambodia until 1989; Viet Nam announced the completion of its withdrawal in September. In 1991 the Paris Agreements on Cambodia were signed, opening the way to peace. | Sử thật | So với thẻ đủ: có mất ý cần thiết không |

### Hư cấu của trò chơi

| Xong | Vị trí | Bản ngắn (tiếng Việt) | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|---|
| ☐ | ep02 `c02_fiction` | Viên tướng Nam Việt trong màn chơi và lời thoại của ông là hư cấu. Trận giữ Cổ Loa lấy cảm hứng từ truyền thuyết, không tái hiện một trận đánh có thật. | The Nam Viet commander in this level and his dialogue are fiction. The defence of Co Loa is inspired by legend and does not recreate a real battle. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep04 `c04_fiction` | Lời thoại, đội hình và trận đánh với Tô Định trong game là hư cấu để minh họa. Sử sách chỉ ghi vắn tắt cuộc khởi nghĩa. Ông Sử và Minh là nhân vật hư cấu. | The dialogue, formations and battle with To Dinh in the game are fiction, made to illustrate. The records give only brief outlines of the uprising. Ong Su and Minh are fictional characters. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep04b `c04b_fiction` | Dara, toán cướp biển và trận giữ bến là hư cấu; bọn cướp không phải một dân tộc nào. Các vua, năm tháng và địa danh trong bài là thật. | Dara, the pirates and the harbour fight are fiction; the pirates do not stand for any people. The kings, years and places in this episode are real. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep04c `c04c_fiction` | Hà, thủ lĩnh cướp biển và trận giữ cảng là hư cấu, chỉ để minh họa việc buôn bán đường biển cần được bảo vệ. Không có trận đánh thật nào như vậy. | Ha, the pirate chief and the fight for the port are fiction, made only to show that sea trade needs protecting. They are not based on a real battle. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep13 `c13_fiction` | Tép là nhân vật hư cấu, không có trong sử sách. Trận đánh trên sông trong game đã được đơn giản hóa; thuyền, vũ khí, đội hình lấy cảm hứng từ tranh dân gian. | Tep is a fictional character and is not in the history books. The river battle in the game is simplified; the boats, weapons and formations are inspired by folk art. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep16 `c16_fiction` | Lúa là nhân vật hư cấu, không có trong sử sách. Lời thoại và hình dáng quân lính cũng là hư cấu. Các trận thủ thành chỉ thể hiện cuộc phản công, không tái hiện từng trận. | Lua is a fictional character and is not in the history books. The dialogue and soldiers' looks are fiction too. The defence battles only suggest the counteroffensive; they do not reenact each battle. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep17 `c17_fiction` | Sậy là nhân vật hư cấu, không có trong sử sách. Lời thoại, thuyền, vũ khí, trang phục là hư cấu hoặc lấy cảm hứng từ tranh dân gian. Cảnh đánh cuối không tái hiện chính xác trận Bạch Đằng. | Say is a fictional character and is not in the history books. The dialogue, boats, weapons and clothing are fiction or inspired by folk art. The final fight is not an exact reconstruction of Bach Dang. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep19 `c19_raiders_fiction` | Toán đạo tặc, tên thủ lĩnh và cậu học trò là hư cấu. Thời Hồng Đức chủ yếu là thời bình; trận trong màn chơi không phải trận đánh trong sử sách. | The raiders, their chief and the young student are fiction. The Hong Duc era was mostly a time of peace; the fight in this level is not a battle from history books. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21 `c21_game_fiction` | Cậu bé dắt voi là nhân vật hư cấu. Số lính, đường đi trong màn chơi chỉ là mô phỏng; việc đấu với Tôn Sĩ Nghị ở đồn Ngọc Hồi cũng do trò chơi tạo ra. | The young elephant keeper is fictional. The soldier numbers and routes in the level are only a simulation; the fight with Sun Shiyi at Ngoc Hoi is also invented by the game. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep21b `c21b_fiction` | Hà, tên đầu lĩnh cướp đường và trận bảo vệ đoàn đo đạc là hư cấu, chỉ để minh họa việc đi lại khó khăn. Tên các vua và năm tháng là có thật. | Ha, the bandit chief and the battle to protect the survey party are fiction, only showing how hard travel was. The emperors' names and the dates are real. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep23b `c23b_beplua_fiction` | Bếp lửa sân đình, các đợt mưa trong màn chơi và lời thoại của Minh là hư cấu. Đó là phép ẩn dụ cho việc giữ gìn bài học 1930 – 1931, không phải trận đánh có thật. | The fire in the village yard, the rain in the level and Minh's lines are fiction. They are a metaphor for keeping alive the lessons of 1930 - 1931, not a real battle. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep24b `c24b_binh_fiction` | Bình và lời thoại của Bình là hư cấu, không có trong sử sách. Trận chiếm cứ điểm chỉ lấy cảm hứng từ chiến dịch Biên giới. Tên người khác, ngày tháng và địa danh trong bài là có thật. | Binh and Binh's lines are fiction, not in the history books. The strongpoint fight is only inspired by the Border Campaign. The other names, the dates and the places in the lesson are real. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep25b `c25b_hanh_fiction` | Hạnh là nhân vật hư cấu, đã xuất hiện ở màn Điện Biên Phủ. Đoàn vận tải, đá lở và trận lũ trong màn chơi là phép ẩn dụ, không phải một trận đánh có thật. | Hanh is a fictional character, first seen in the Dien Bien Phu episode. The convoy, the rockslides and the flood in the level are a metaphor, not a real battle. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |
| ☐ | ep26b `c26b_fiction` | Hà là nhân vật hư cấu, không có trong sử sách. Màn bảo vệ ruộng lúa khỏi bão và sâu bệnh là phép ẩn dụ cho những mùa gặt khó khăn, không phải trận đánh có thật. | Ha is a fictional character and is not in the history books. The level of protecting a rice field from storms and pests is a metaphor for hard harvests, not a real battle. | Hư cấu | So với thẻ đủ: có mất ý cần thiết không |

### Ghi chú trong trận, bản ngắn

Hiện trên cùng thẻ sau đợt đánh. Tệp `src/data/ui/rule_....json`; bản đủ ở mục cùng tên, đuôi `_note`.

| Xong | Vị trí | Bản ngắn (tiếng Việt) | English | Cần kiểm tra |
|---|---|---|---|---|
| ☐ | rule_ba_trieu `bt_rule_intro_card` | Hạ địch trong rừng sương để tăng khí thế và bớt đau. Đủ khí thế, lướt thành cú xông voi chiến, một chi tiết truyền thuyết. Quân cứu viện nhà Ngô đến sau là hư cấu của game. | Defeat enemies in the misty forest to raise morale and take less damage. At high morale your dash becomes a war-elephant charge, a detail from legend. The Wu relief force that comes later is fictional. | So với bản đủ: có mất ý cần thiết không |
| ☐ | rule_da_trach `dt_intro_card` | Sách chép đầm Dạ Trạch có lau sậy và nước, quân đông khó tiến vào. Ban đêm, đánh úp trại lương rồi rút về đảo lau. (Số trại, vị trí, thời gian là của trò chơi, không phải lịch sử.) | Books say the Da Trach marsh had reeds and water that made it hard for large armies to enter. At night, raid a supply camp, then fall back. (The camps, places and timings are game design, not history.) | So với bản đủ: có mất ý cần thiết không |
| ☐ | rule_luy_thay `lt_rule_lesson_card` | Sử sách: khoảng năm 1630-1631, theo kế của Đào Duy Từ, chúa Nguyễn cho đắp lũy đất ở Quảng Bình (có thật); chiều dài các sách ghi khác nhau. Làng trong màn chơi là hư cấu, không theo bên nào. | History: around 1630-1631, following Dao Duy Tu's plan, the Nguyen lord had earth ramparts built in Quang Binh (true); books give different lengths. The village in this level is fictional and takes no side. | So với bản đủ: có mất ý cần thiết không |
| ☐ | rule_mai_thuc_loan `mt_rule_intro_card` | Sử chép Phùng Hưng vây phủ đô hộ ở Tống Bình (có thật). Trong game, chặn xe lương thì thành cô lập hơn, để lọt thì quân canh mạnh thêm. (Xe lương do game đặt ra, không phải sử liệu.) | The records say Phung Hung besieged the protectorate seat at Tong Binh (true). In the game, stopping supply convoys cuts the citadel off; letting them through strengthens the garrison. (The convoys are game design, not a source.) | So với bản đủ: có mất ý cần thiết không |
| ☐ | rule_tay_do `td_rule_lesson_support_card` | Sử chép năm 1405 Hồ Nguyên Trừng nói không sợ đánh, chỉ sợ lòng dân không theo (bản dịch hơi khác nhau). Cải cách nhà Hồ: nhiều sử gia cho là táo bạo nhưng quá gấp; còn bàn luận. | The chronicles record that in 1405 Ho Nguyen Trung said he did not fear fighting, only that the people would not follow (translations differ a little). Many historians call the Ho reforms bold but too fast; still debated. | So với bản đủ: có mất ý cần thiết không |

## 4. Chữ thêm sau bản `34b674e`

### 4A. Thẻ sử (file `src/data/episodes/<bài>.json`)

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| ep11_bachdang938: codex[2].body (c938_kieu_cong_tien) | Kiều Công Tiễn giết Dương Đình Nghệ năm 937 để cướp quyền, rồi cầu cứu Nam Hán khi Ngô Quyền kéo quân ra. Toàn thư và Tư trị thông giám đều chép Ngô Quyền đã giết Kiều Công Tiễn trước khi hạm đội Nam Hán kéo vào sông. | Kieu Cong Tien killed Duong Dinh Nghe in 937 to seize power, then asked Southern Han for help when Ngo Quyen marched against him. The Toan thu and the Chinese chronicle Zizhi Tongjian both record that Ngo Quyen had killed him before the Southern Han fleet sailed into the river. | Sử thật | Đối chiếu Toàn thư (Ngoại kỷ q.5) và Tư trị thông giám q.281: Công Tiễn bị giết trước khi hạm đội đến |
| ep11_bachdang938: codex[9].body (c938_hoang_thao) | Lưu Hoằng Tháo là con vua Nam Hán, chỉ huy hạm đội sang đánh. Ông chết trong trận Bạch Đằng. Sách chép khác nhau: Toàn thư ghi ông bị bắt rồi bị giết, còn Tư trị thông giám chỉ ghi ông chết. | Liu Hongcao was a son of the Southern Han king and commanded the invasion fleet. He died at the Battle of Bach Dang. Sources differ: the Toan thu says he was captured and then killed, while the Zizhi Tongjian only records that he died. | Sử thật | Hai cách chép về cái chết của Hoằng Tháo (bị bắt rồi giết / chỉ ghi chết) |
| ep11_bachdang938: codex[9].vocab[1] (c938_hoang_thao) | bắt giữ | to capture | Sử thật | Từ vựng đúng nghĩa |
| ep11_bachdang938: codex[13].body (c938_archaeology) | Các bãi cọc đã khai quật ở Yên Giang, Vạn Muối, Má Ngựa chủ yếu thuộc trận Bạch Đằng năm 1288 thời Trần. Bãi cọc của năm 938 chưa được xác nhận chắc chắn. Bãi cọc Cao Quỳ (Hải Phòng) từng được hỏi có liên quan năm 938 không, nhưng nhiều chuyên gia nghiêng về trận 1288; vấn đề còn tranh luận. | The stake fields excavated at Yen Giang, Van Muoi and Ma Ngua mostly date from the 1288 Battle of Bach Dang under the Tran dynasty. Stakes from 938 have not been firmly confirmed. People have asked whether the Cao Quy stake field (Hai Phong) belongs to 938, but many experts lean towards the 1288 battle; this is still debated. | Truyền thuyết/còn tranh cãi | Niên đại bãi cọc Cao Quỳ còn tranh luận; câu chữ có cân bằng không |

### 4B. Lời thoại trong trận (`barks`)

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| ep11_bachdang938: barks.boss3[0].text | Hắn sắp đuối rồi! Né cho khéo, thấy hắn hở là đánh! | He is tiring! Dodge with care and strike when he leaves an opening! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep11_bachdang938: barks.snag[0].text | Thuyền hắn mắc cọc rồi! Đánh ngay, nhớ đứng vào khoảng trống của vòng tên! | His ship is caught on the stakes! Strike now, and stand in the gap of the arrow ring! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep16_diephong_mongnguyen: barks.boss3[0].text | Sắp thắng rồi! Né vùng đỏ, chờ tướng địch hết đà rồi cùng đánh! | Almost there! Dodge the red areas, then strike together when the commander runs out of breath! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.boss[0].text | Ô Mã Nhi, chỉ huy thủy quân Nguyên, đang đưa hạm đội rút theo sông Bạch Đằng. | Omar, commander of the Yuan fleet, is retreating with his ships down the Bach Dang River. | Người kể hư cấu, dẫn sử thật | Khớp thẻ sử của bài: hạm đội Nguyên rút xuống sông Bạch Đằng (1288) |
| ep17_bachdang1288: barks.boss[1].text | Thuyền Ô Mã Nhi tới rồi! Bạn nhớ trận 938 mình đã đánh chứ? Cũng sông này, cũng kế triều và cọc. | Omar's ships are here! Remember your battle of 938? The same river, the same trick of tide and stakes. | Lời thoại hư cấu, nhắc sự kiện thật | Cùng sông Bạch Đằng, cùng kế triều và cọc; hạm đội Nguyên năm 1288 đang rút ra biển |
| ep17_bachdang1288: barks.boss2[0].text | Thuyền chỉ huy đánh gắt hơn rồi. Đứng sau cọc, chờ nó lao tới! | The flagship is fighting harder now. Stand behind a stake and wait for its charge! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.boss3[0].text | Coi chừng, nó lao hai lần liền đấy! Né lượt đầu xong chớ đứng yên! | Watch out, it can charge twice in a row! Do not stand still after the first one! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.prep[0].text | Nước đang kiệt. Cắm cọc nhanh lên, chỗ thuyền lớn sẽ đi qua! | The water is low. Plant the stakes quickly, where the big ships will pass! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.prep[1].text | Toàn thư chép quân ta đóng cọc dưới sông rồi phủ cỏ che đi. | The Toan thu records that our forces drove stakes into the river and covered them with grass. | Người kể hư cấu, dẫn sử thật | Đã đối chiếu bản chữ Hán Toàn thư (Bản kỷ q.5); xem câu dịch có sát không |
| ep17_bachdang1288: barks.high[0].text | Nước lên cao rồi. Cứ nhử thuyền lớn đi qua bãi cọc! | The water is high. Keep luring the big ships over the stakes! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.high[1].text | Toàn thư chép: lúc triều lên, quân ta ra khiêu chiến rồi giả thua, giặc đuổi theo. | The Toan thu records that as the tide rose our forces offered battle, feigned defeat, and the enemy gave chase. | Người kể hư cấu, dẫn sử thật | Đã đối chiếu bản chữ Hán Toàn thư (Bản kỷ q.5); xem câu dịch có sát không |
| ep17_bachdang1288: barks.ebb[0].text | Nước rút rồi! Thuyền nào mắc cọc thì đánh ngay! | The tide is falling! Strike any ship that snags on a stake! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep17_bachdang1288: barks.ebb[1].text | Triều xuống là lúc phản công. Giữ vững đội hình! | The ebb is the time to strike back. Hold your formation! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep18_lamson1418: barks.boss3[0].text | Coi chừng, tướng địch có thể lao hai lần liền! Né xong hãy đánh! | Watch out, the enemy commander can charge twice in a row! Dodge first, then strike! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |
| ep21_quangtrung1789: barks.boss3[0].text | Cố lên, sắp được rồi! Né vùng đỏ, thấy hở là đánh! | Keep going, nearly there! Dodge the red areas and strike at any opening! | Lời thoại trong game (hư cấu); mẹo đánh là luật chơi | Giọng hợp lứa tuổi; không bị hiểu là lời nói thật của người xưa |

### 4C. Lời tạm biệt cuối bài (`outro`)

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| ep04_haibatrung: outro[4].text | Trận này xong rồi, mình tạm biệt bạn nhé! Mình sẽ nhớ chuyện hai chị em mà ông Sử đã kể. | This battle is over, so goodbye for now! I will remember the story Ong Su told us about the two sisters. | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep11_bachdang938: outro[4].text | Lúc đánh trận, con chỉ kịp nghe ta gọi thôi. Ta là ông thầy xem nước trong câu chuyện này. Tạm biệt con! | In the battle you only had time to hear me call out. I am the tide reader in this story. Goodbye, child! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep11_bachdang938: outro[5].text | Còn cháu là cậu bé giữ đò, người hô lên khi nước ngập hết cọc đấy. Tạm biệt bạn nhé! | And I am the ferry boy, the one who shouted when the water covered the stakes. Goodbye, friend! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep15_lythuongkiet1077: outro[4].text | Cháu lại phải chạy đi đưa tin rồi. Tạm biệt bạn nhé, Mơ sẽ nhớ trận này bên sông! | I have to run off with messages again. Goodbye, friend, Mo will remember this day by the river! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep16_diephong_mongnguyen: outro[4].text | Lúa phải về làng đây. Cảm ơn bạn đã sát cánh cùng cháu, hẹn gặp lại! | Lua has to go back to the village now. Thank you for standing with me, see you again! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep17_bachdang1288: outro[4].text | Sậy phải đưa thuyền nhỏ về bến đây. Tạm biệt bạn, cảm ơn bạn đã cùng cháu trông con nước! | Say has to row the little boat back now. Goodbye, and thank you for watching the tide with me! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep18_lamson1418: outro[4].text | Trong trận, bạn mới chỉ nghe tiếng mình gọi. Mình là cậu bé trinh sát trong câu chuyện này. Tạm biệt bạn nhé! | In the battle you only heard me calling. I am the young scout in this story. Goodbye, friend! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep19_lethanhtong: outro[4].text | Chào bạn, mình là cậu học trò đã gọi to lúc nãy đây. Cảm ơn bạn, giờ mình đi ôn bài nhé! | Hello, I am the young student who called out earlier. Thank you, and now I am off to study! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep19b_trinhnguyen: outro[4].text | Em là cô bé trong làng, người vừa gọi bạn giúp giữ thóc đấy. Cảm ơn bạn, tạm biệt nhé! | I am the village girl who asked you to help save our rice. Thank you, and goodbye! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep20_taysonraygam: outro[4].text | Lúc nãy đánh gấp quá, em chưa kịp chào. Em là cô bé chèo đò trong câu chuyện này. Tạm biệt bạn nhé! | The battle was so hurried that I never said hello. I am the young boat girl in this story. Goodbye, friend! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |
| ep21_quangtrung1789: outro[4].text | Mình là cậu bé dắt voi, người cứ giục bạn nhanh lên đấy. Giờ mình đưa voi đi nghỉ đây. Tạm biệt bạn! | I am the young elephant keeper, the one who kept telling you to hurry. Now I am taking the elephants to rest. Goodbye! | Hư cấu (`kind: fiction`) | Lời chào của nhân vật hư cấu; xưng hô tự nhiên |

### 4D. Chữ giao diện, biểu ngữ và luật chơi

#### `src/data/ui/boss_moves.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `bm_opening` | Sơ hở! | Opening! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_skip` | Chạm hoặc bấm phím để tiếp tục | Tap or press a key to continue | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_slain_sub` | Lưu Hoằng Tháo chết trong trận Bạch Đằng (938) | Liu Hongcao died at the Battle of Bach Dang (938) | Sử thật | Lưu Hoằng Tháo chết trong trận năm 938 (Toàn thư; Tư trị thông giám q.281) |
| `bm_fled` | Chủ tướng bỏ chạy | The commander flees | Tiêu đề kết quả | Chỉ dùng cho Tôn Sĩ Nghị |
| `bm_toado_sub` | Toa Đô bị giết (1285) | Sogetu was killed (1285) | Sử thật | Toa Đô bị chém năm 1285 (Toàn thư: ở Tây Kết; có sách ghi Chương Dương) |
| `bm_lieuthang_sub` | Liễu Thăng tử trận (1427) | Liu Sheng was killed (1427) | Sử thật | Liễu Thăng tử trận ở Chi Lăng năm 1427 |
| `bm_tonsinghi_sub` | Tôn Sĩ Nghị bỏ chạy (1789) | Sun Shiyi fled (1789) | Sử thật | Tôn Sĩ Nghị bỏ chạy đầu năm Kỷ Dậu (1789) |
| `bm_land_tip` | Né khỏi vùng đỏ, rồi đánh khi tướng địch đang thở dốc! | Step out of the red area, then strike while the commander is winded! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase2` | Chủ tướng gọi quân tiếp ứng! | The commander calls for more men! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase2_sub` | Coi chừng trống thúc | Watch for the war drum | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase3_sub` | Tìm khe hở trong vòng tên | Find the gap in the ring of arrows | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_bark` | Đừng vội. Thấy vùng đỏ thì né, chờ tướng địch hết đà rồi hãy đánh! | No hurry. Dodge the red areas, and strike when the commander runs out of breath! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_defeated` | Đã đánh bại đối thủ | Opponent defeated | Kết quả trong game | Không khẳng định số phận lịch sử |
| `bm_defeated_sub` | Kết quả trong trò chơi, không phải lịch sử | A game result, not history | Kết quả trong game | Ghi rõ không phải lịch sử |
| `bm_general_phase2` | Chủ tướng gọi quân tiếp ứng! | The commander calls for more men! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_general_phase2_sub` | Coi chừng trống thúc | Watch for the war drum | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_general_phase3_sub` | Né làn tên, đánh mạnh để ngắt trống | Dodge the arrow lanes, hit hard to stop the drum | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_general_bark` | Đừng vội. Né làn tên màu đỏ, rồi áp sát mà đánh! | No hurry. Dodge the red arrow lanes, then close in and strike! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_tip` | Né khỏi vùng đỏ, rồi đánh khi con hổ đang thở dốc! | Step out of the red area, then strike while the tiger is winded! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase2` | Con hổ gầm lên! | The tiger roars! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase2_sub` | Coi chừng cú vồ | Watch for the pounce | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase3` | Con hổ càng hung dữ! | The tiger turns wilder! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_phase3_sub` | Né trước, đánh sau | Dodge first, strike after | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_beast_bark` | Đừng vội. Thấy vùng đỏ thì né, chờ con hổ thở dốc rồi hãy đánh! | No hurry. Dodge the red areas, and strike when the tiger is out of breath! | Luật chơi (thiết kế game) | Rõ nghĩa, VI và EN khớp |
| `bm_land_phase3` | Trận chiến quyết liệt! | The fight turns fierce! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `bm_general_phase3` | Trận chiến quyết liệt! | The fight turns fierce! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/combat.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `cmb_tip_special` | Tuyệt kỹ đã đầy (cách chơi trong game): bấm phím Tuyệt kỹ (mặc định Q, đổi được trong Điều khiển), cò phải tay cầm, hoặc chuột phải khi không cắm cọc. | Special is full (game mechanic): press the Special key (Q by default, see Controls), the right trigger, or right mouse where there are no stakes. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cmb_hud_ready` | Tuyệt kỹ sẵn sàng | Special ready | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `hint_waves_k` | Chuột đánh · Space lướt · {key} tuyệt kỹ · 1 2 3 ra lệnh | Mouse attack · Space dash · {key} special · 1 2 3 orders | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/coop.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `cp_set_desc` | Người thứ hai điều khiển một anh hùng nữa bằng mũi tên + Enter (đánh) + Shift phải (lướt), hoặc tay cầm thứ hai. Tuyệt kỹ: phím / hoặc cò phải tay cầm 2, dùng chung thanh tuyệt kỹ. Địch đông và khỏe hơn 1,4 lần. Ngã xuống thì người kia đứng cạnh 2 giây để cứu; cả hai ngã là thua. | A second person plays another hero with the arrow keys + Enter (attack) + right Shift (dash), or a second gamepad. Special: the / key or gamepad 2 right trigger, using the shared special meter. Enemies are 1.4 times as many and as tough. A fallen hero is revived when the other stands close for 2 seconds; if both fall, the battle is lost. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cp_briefing_note` | Hai người: người thứ hai dùng mũi tên, Enter đánh, Shift phải lướt, / tuyệt kỹ. | Two players: player 2 uses the arrows, Enter to attack, right Shift to dash, / for the special. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cp_keys_note` | Chỉ có phím bàn phím. Shift / Ctrl ở đây là phím BÊN PHẢI; người chơi 1 giữ phím bên trái. Tay cầm thứ hai cố định: cần trái = đi, X = đánh, A = lướt, cò phải = tuyệt kỹ. | Keyboard keys only. Shift / Ctrl here mean the RIGHT key; player 1 keeps the left one. The second gamepad is fixed: left stick = move, X = attack, A = dash, right trigger = special. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `cp_act_p2_special` | P2 tuyệt kỹ | P2 special | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/elites.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `el_drummer` | Tinh binh: Đánh trống | Champion: Drummer | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_guarded` | Tinh binh: Giáp dày | Champion: Guarded | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_firebrand` | Tinh binh: Ném lửa | Champion: Firebrand | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_swift` | Tinh binh: Nhanh nhẹn | Champion: Swift | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_heal` | +%d máu | +%d health | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `el_reroll` | +1 lượt đổi thẻ | +1 card reroll | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/events.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `gev_tag` | Sự kiện trong game | Game event | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart` | Hộ tống lương thực | Escort the food supplies | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart_water` | Hộ tống bè lương | Escort the supply raft | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart_how` | Đi sát bên để đoàn lương tiến tới cờ | Stay close so the supplies move to the flag | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_cart_water_how` | Đi sát bên để bè tiến tới cờ | Stay close so it moves to the flag | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_free` | Giải vây cho đồng đội | Free a surrounded ally | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_free_how` | Đứng cạnh đồng đội một lúc | Stand beside your ally for a moment | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_flank` | Cẩn thận: toán địch đánh vòng! | Watch out: a flanking party! | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_flank_how` | Đánh tan toán này để được thưởng | Defeat this party for a reward | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_done` | Hoàn thành sự kiện! | Event complete! | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_missed` | Sự kiện đã qua. Trận đánh vẫn tiếp tục. | The event has passed. The battle goes on. | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_heal` | +%d máu | +%d health | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_ally` | Đồng đội nhập đội! | An ally joins you! | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |
| `gev_merit` | +%d công trạng | +%d merit | Sự kiện trong game | Không bị hiểu là sự kiện lịch sử |

#### `src/data/ui/first_run.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `fr_q_lang` | 1. Ngôn ngữ: một thứ tiếng hay cả hai? | 1. Language: one or both? | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `fr_lang_one` | Một thứ tiếng | One language | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `fr_lang_two` | Cả hai thứ tiếng | Both languages | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/goals.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `goal_easy` | Nếu muốn, hãy thử riêng trận này ở mức Dễ. Cài đặt của bạn vẫn giữ nguyên. | If you like, try just this battle on Easy. Your setting stays as it is. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `goal_btn_easy` | Chơi trận này mức Dễ | Play this one on Easy | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `goal_next_hard` | Thử mức Khó (thưởng thêm 10% công trạng). | Try Hard (10% more merit). | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `goal_next_hero` | Thử mức Anh hùng (thưởng thêm 25% công trạng). | Try Hero (25% more merit). | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/keymap.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `km_act_special` | Tuyệt kỹ | Special | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `km_special_note` | Tuyệt kỹ: chuột phải (khi không cắm cọc) và cò phải tay cầm luôn dùng được, không cần gán. | Special: right mouse (where there are no stakes) and the gamepad right trigger always work, no binding needed. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/learning.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `lm_records` | Thẻ sử bạn vừa nhặt được | History cards you picked up | Giao diện | Đứng trên cả thẻ truyền thuyết/hư cấu (mỗi thẻ có nhãn riêng) |
| `lm_look_again` | Xem lại câu chưa đúng | Look again at what you missed | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/loss_voices.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `lv_fate` | Chuyện về sau | What happened | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_game_line` | Lời thoại trong trò chơi | A line made for this game | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_hero_1` | Ngã thì đứng dậy thôi. Lần tới thử lướt né sớm hơn một chút nhé. | Down, then up again. Next time, try dashing away a little sooner. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_hero_2` | Không sao cả. Nghỉ một nhịp rồi mình thử lại. | That is all right. Take a breath, then we try again. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_hero_3` | Bạn đã cố gắng nhiều. Lần sau cứ giữ khoảng cách rồi hãy đánh. | You tried hard. Next time, keep some distance before you strike. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_target_1` | Vừa đánh vừa giữ nơi này không dễ đâu. Lần tới mình đứng gần nó hơn nhé. | Fighting while guarding is not easy. Next time, let's stay closer to it. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_target_2` | Mình đã biết địch nhắm vào đâu rồi. Thử lại là sẽ giữ tốt hơn. | Now we know where they aim. Another try and we can guard it better. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_target_3` | Đừng buồn. Để mắt tới nơi cần giữ, mình làm lại nhé. | Don't be sad. Keep an eye on what we guard, and let's go again. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_line_1` | Phòng tuyến vỡ thì mình dựng lại. Lần tới chặn kẻ áp sát trước nhé. | The line broke, so we set it up again. Next time, stop the closest ones first. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_line_2` | Giữ cả một tuyến là việc khó. Thử đứng ở chỗ đông địch nhất xem. | Holding a whole line is hard. Try standing where the most foes come. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_line_3` | Không sao đâu. Mình đã quen đường địch tới, làm lại nào. | No worries. We know their paths now, so let's go again. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_rule_1` | Trận này có luật riêng, thử thêm lần nữa là quen. Xem lại mục tiêu rồi đi tiếp nhé. | This battle has its own rule, and one more try helps. Check the goal, then carry on. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_rule_2` | Gần hiểu được cách chơi rồi đấy. Mình thử cách khác xem. | You are getting the hang of it. Let's try another way. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_rule_3` | Cứ từ từ. Đọc dòng nhiệm vụ trên màn hình rồi làm từng bước. | No rush. Read the task on screen and take it step by step. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_other_1` | Tạm dừng cũng được. Khi nào sẵn sàng, mình chơi tiếp. | Stopping is fine. We can play on whenever you are ready. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_other_2` | Lúc nào muốn thử lại, mình vẫn ở đây. | Whenever you want to try again, I am here. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |
| `lv_other_3` | Mỗi lần thử là thêm một chút quen tay. Hẹn lần sau nhé. | Each try adds a little practice. See you next time. | Lời trong game (có ghi trên màn hình) | Nhẹ nhàng, không trách, không khẳng định gì về lịch sử |

#### `src/data/ui/mastery.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `mst_btn` | Thành tích & Tướng địch | Mastery & Commanders | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_title` | Thành tích & Tướng địch | Mastery & Commanders | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_tab_cmd` | Tướng địch %d/%d | Commanders %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_tab_wpn` | Vũ khí | Weapons | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_note` | Thắng trong game không phải là lịch sử. Số phận dưới đây là điều sách sử hoặc truyền thuyết kể. | Winning in the game is not history. The fate below is what history books or legends say. | Ghi chú | Nói rõ thắng trong game không phải lịch sử |
| `mst_empty` | Chưa có tướng nào. Thắng một trận trong dòng thời gian để thêm vào đây. | No commanders yet. Win a battle on the timeline to add one here. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_codex` | Xem sổ sử | Open codex | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_wins` | Trận thắng: %d | Battles won: %d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_combo` | Chuỗi đòn cao nhất: %d | Best combo: %d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_dodges` | Né hoàn hảo: %d | Perfect dodges: %d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_new` | Dấu thành thạo mới: %s - %s | New mastery mark: %s - %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_first_win` | Thắng trận đầu | First victory | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_win5` | Thắng 5 trận | Five victories | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_combo20` | Chuỗi 20 đòn | 20-hit combo | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `mst_m_dodge10` | 10 lần né hoàn hảo | 10 perfect dodges | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/secrets.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `sec_hint` | Có gì lấp lánh! Lướt qua để mở. | Something glints! Dash through to open. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_title` | Hòm chứng cứ | Evidence cache | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_merit` | +%d công trạng | +%d merit | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_ask` | Thẻ sử này đáng tin đến đâu? | How far can this history card be trusted? | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_right` | Đúng rồi: %s | Right: %s | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_wrong` | Chưa đúng. Đáp án: %s | Not quite. The answer is: %s | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_why_true` | Thẻ này được xếp là sử thật: có sử sách hoặc tư liệu ghi lại, ghi ở mục nguồn. | This card is labelled historical: written history or evidence records it, as its source line says. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_why_legend` | Đây là truyền thuyết hoặc điều còn tranh cãi: đáng biết, nhưng chưa thể coi là chắc chắn. | This is legend or still disputed: worth knowing, but it cannot be taken as certain. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_why_fiction` | Phần này do trò chơi nghĩ ra để kể chuyện, không có trong sử sách. | The game made this up to tell its story. It is not in the history books. | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_source` | Nguồn: %s | Source: %s | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |
| `sec_close` | Tiếp tục | Continue | Giao diện học tập | Ba nhãn sử thật / truyền thuyết / hư cấu được giải thích dễ hiểu và đúng |

#### `src/data/ui/story.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `story_previously` | Chuyện trước | Previously | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `story_card_badge` | Thẻ sử | History card | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `story_skip_note` | Đọc lại truyện lúc nào cũng được: Khám phá > Nghe kể chuyện | Read the story any time: Explore > Story Time | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/vo_duong.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `vd_btn` | Võ đường: cách đánh | Training hall: how to fight | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_title` | Võ đường | How to fight | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_note` | Luật chiến đấu dưới đây là thiết kế trò chơi, không phải sử liệu. | The combat rules below are game design, not history. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_attack` | Đòn thường | Basic attack | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_finisher` | Đòn kết liễu | Finisher | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_strike` | Lướt đánh | Dash strike | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_dodge` | Né chuẩn, phản đòn | Perfect dodge, counter | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_special` | Tuyệt kỹ | Special | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_telegraph` | Đòn địch báo trước | Enemy warnings | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_boons` | Các dòng thẻ phúc | Boon families | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_stake` | Cọc và trùm | Stakes and the boss | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_ranged` | Bắn về phía đang ngắm. Sát thương gốc %d, mỗi %s giây một đòn, xuyên thêm %d địch. | Shoot where you aim. Base damage %d, one attack every %s s, pierces %d more enemies. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_ranged_one` | Bắn về phía đang ngắm. Sát thương gốc %d, mỗi %s giây một đòn. | Shoot where you aim. Base damage %d, one attack every %s s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_melee` | Quạt chèo một cung trước mặt. Sát thương gốc %d, mỗi %s giây một đòn. | Swing the oar in an arc in front of you. Base damage %d, one attack every %s s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_attack_auto` | Có thể bật Tự đánh trong Cài đặt. | You can turn on Auto attack in Settings. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_finisher` | Cứ đòn thứ %d trong một chuỗi là đòn kết liễu: sát thương x%s. | Every attack number %d in a chain is a finisher: damage x%s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_finisher_pierce` | Đòn kết liễu xuyên thêm %d địch. | The finisher pierces %d more enemies. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_finisher_knock` | Đòn kết liễu quét cả vòng quanh mình, tầm rộng x%s và hất văng mạnh hơn. | The finisher sweeps the full circle, reach x%s, with a stronger knockback. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_chain` | Ngừng đánh quá %s giây thì chuỗi tính lại từ đầu. | Stop attacking for more than %s s and the chain starts again. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_strike` | Đánh trong %s giây ngay sau khi lướt: sát thương x%s, không cần chờ hồi đòn. | Attack within %s s after a dash: damage x%s, ignoring the attack cooldown. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_strike_lunge` | Với chèo, đòn này còn lao thêm về phía trước. | With the oar this also lunges you forward. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_dodge` | Lướt chặn mọi đòn. Nếu đòn chạm bạn trong %s giây đầu của cú lướt, đó là né chuẩn. | A dash blocks every hit. A hit that reaches you in the first %s s of the dash is a perfect dodge. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_counter` | Né chuẩn xong, đòn kế tiếp trong %s giây gây x%s (phản đòn). | After a perfect dodge your next attack within %s s deals x%s (counter). | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_meter` | Thanh đầy ở %d. Trúng +%d, trúng đòn kết liễu +%d, hạ địch thêm +%d, né chuẩn +%d. Thanh giữ sang đợt sau. | The bar is full at %d. Hit +%d, finisher hit +%d, kill adds +%d, perfect dodge +%d. It carries over to the next wave. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_cung` | Mưa tên: %d mũi trong góc %d độ, mỗi mũi %d sát thương. | Arrow rain: %d arrows across %d degrees, %d damage each. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_giao` | Xông giáo: lao %d đơn vị, gây %d sát thương dọc đường và được che chắn khi lao. | Spear charge: rush %d units, %d damage along the path, shielded while rushing. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_cheo` | Quét sóng: vòng bán kính %d, %d sát thương, hất văng và xoá đạn địch trong bán kính %d. | Wave sweep: radius %d, %d damage, knockback, and enemy bolts within %d are erased. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_sp_auto` | Đang Tự đánh thì tuyệt kỹ tự tung khi đủ địch hoặc có trùm trong tầm. | With Auto attack on, the special fires by itself when enough enemies or a boss are in reach. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_tg_archer` | Cung thủ: vạch đỏ ngắm %s giây. %s giây cuối vạch khoá hướng, đậm lên. Hãy bước khỏi vạch. | Archer: a red aim line for %s s. In the last %s s it locks and turns bold. Step off the line. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_tg_heavy` | Lính nặng: vòng đỏ đầy dần trong %s giây rồi nện (bán kính %d, khoảng %d sát thương). Ra khỏi vòng, rồi đánh khi nó đứng thở %s giây. | Heavy: a red circle fills for %s s, then slams (radius %d, about %d damage). Leave the circle, then strike while it rests %s s. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_tg_tokens` | Số địch cùng loại được ra đòn một lúc: Dễ %d, Thường %d, Khó %d. | How many of one enemy type may wind up at once: Easy %d, Normal %d, Hard %d. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_boon_intro` | Chọn thẻ phúc giữa các đợt. Bốn dòng, và thẻ Kết hợp nối hai dòng. | Pick boon cards between waves. Four families, plus Duo cards joining two. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_boon_family` | %s (%d thẻ): %s | %s (%d cards): %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_plant` | Ở màn có thuỷ triều, cắm cọc lúc nước ròng (chuẩn bị, hoặc nước còn thấp). Cọc chìm khi nước lên. | In tide battles, plant stakes at low water (the prep phase, or while the water is still low). They hide when the tide rises. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_lure` | Đứng sao cho cọc nằm giữa thuyền trùm và bạn, rồi dụ nó đi qua khi nước rút. Đòn húc qua cọc cũng làm nó mắc. | Stand so a stake lies between the boss ship and you, then lure it across as the water falls. A ram through a stake snags it too. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_stuck` | Thuyền trùm mắc cọc %s giây (giai đoạn cuối %s giây) và mất giáp: lúc này dồn đòn và tuyệt kỹ. | A snagged boss stays stuck %s s (%s s in the last phase) with its armour gone: pile on attacks and your special. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_drum` | Khi trùm đánh trống, gây %d sát thương để ngắt nhịp. | When the boss beats its drum, deal %d damage to interrupt it. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_stake_history` | Sử liệu: chính sử chép Ngô Quyền năm 938 cho đóng cọc ở sông Bạch Đằng. Khảo cổ: bãi cọc năm 938 chưa được xác nhận chắc chắn; các bãi cọc đã khai quật chủ yếu thuộc trận 1288. | History: the chronicles record that Ngo Quyen had stakes planted in the Bach Dang river in 938. Archaeology: a 938 stake field is not securely confirmed; the excavated fields mainly belong to the 1288 battle. | Sử thật + còn tranh cãi | Cọc 938 chép trong chính sử; bãi cọc 938 chưa được xác nhận |
| `vd_keys` | Bàn phím: %s | Keyboard: %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_pad` | Tay cầm: %s | Gamepad: %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_touch` | Cảm ứng: %s | Touch: %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_mouse_l` | chuột trái | left mouse | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_mouse_r` | chuột phải | right mouse | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_mouse_r_nostake` | chuột phải (màn không có cọc) | right mouse (battles without stakes) | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_btn` | nút %s | the %s button | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_t_dash_then` | nút %s rồi nút %s | the %s button, then %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `vd_dash_then` | %s rồi %s | %s, then %s | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/easy.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `tut_move_t` | Tập 1/3: kéo ngón tay trên vòng tròn điều khiển để di chuyển. | Practice 1/3: drag your thumb on the move circle to move. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `tut_attack_t` | Tập 2/3: chạm nút đánh. Còn {n} đòn. | Practice 2/3: tap the attack button. {n} swings left. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `tut_done_t` | Tốt lắm! Trận đánh bắt đầu. Chạm nút II để tạm dừng. | Well done! The battle begins. Tap II to pause. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/foes.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `foe_guard_break` | Phá khiên! | Guard broken! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `foe_tip_shield` | Lính cầm khiên (cách chơi trong game): đừng bắn thẳng mặt. Đánh sau lưng, đòn kết liễu, lướt đánh hoặc Tuyệt kỹ sẽ phá khiên. | Shield bearer (game mechanic): don't shoot it head-on. A rear hit, finisher, dash strike or Special breaks the guard. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `foe_tip_charger` | Lính xung phong (cách chơi trong game): thấy vạch đỏ thì tránh sang bên. Lao xong nó đứng thở, đánh lúc này gây sát thương nhiều hơn. | Charger (game mechanic): step aside from the red line. After the lunge it stands open and takes more damage. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/skill_goals.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `skg_pick` | Chọn một mục tiêu phụ (thử thách trong trò chơi): | Pick one side goal (a game challenge): | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_note` | Đạt được và thắng trận: thêm 15 công trạng. | Do it and win: +15 merit. | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_dodge` | Né hoàn hảo %d lần | Make %d perfect dodges | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_finisher` | Hạ %d địch bằng đòn kết liễu | Defeat %d enemies with finisher blows | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_snag` | Cho %d thuyền địch mắc cọc cùng lúc | Hold %d enemy boats on the stakes at once | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_hud_dodge` | Né hoàn hảo: %d/%d | Perfect dodges: %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_hud_finisher` | Hạ bằng đòn kết liễu: %d/%d | Finisher kills: %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_hud_snag` | Thuyền mắc cọc cùng lúc: %d/%d | Boats held at once: %d/%d | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `skg_mark_new` | Dấu kỹ năng mới cho trận này | New skill mark for this battle | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/ui/risk.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `risk_title` | Đợt tới đánh thế nào? | How will you meet the next wave? | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `risk_steady` | Vững vàng / Đợt địch như thường | Steady / The usual wave | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `risk_bold` | Liều lĩnh / Địch đông hơn khoảng 40% / Qua được đợt: +{merit} công trạng và một thẻ hiếm hoặc thẻ kết hợp | Bold / About 40% more enemies / Get through it: +{merit} merit and a rare or duo card | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |
| `risk_won` | Liều lĩnh thành công: +%d công trạng! | The bold way paid off: +%d merit! | Luật chơi / giao diện | Rõ nghĩa, VI và EN khớp |

#### `src/data/commanders.json`

| Khóa | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `ep01_hongbang` | Sơn Tinh thắng cuộc; Thủy Tinh hằng năm dâng nước trả thù nhưng thua. | Son Tinh won; Thuy Tinh raises floods each year in revenge but loses. | Truyền thuyết | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep04_haibatrung` | Quân khởi nghĩa đánh Mê Linh, rồi các thành của nhà Hán, và Tô Định bỏ chạy. | The rebels attacked Me Linh, then Han strongholds, and To Dinh fled. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep05_batrieu` | Sách Tam quốc chí của Trung Quốc ghi cuộc nổi dậy này và việc Lục Dận dẹp yên nhưng không nêu tên một người phụ nữ cầm đầu. | China's Records of the Three Kingdoms notes this revolt and Luc Dan's success but does not name a woman leader. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep06_lynamde` | Triệu Quang Phục phản công, đánh bại tướng Dương Sàn và lấy lại Long Biên. | Trieu Quang Phuc counterattacked, defeated General Duong San and retook Long Bien. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep07_maithucloan_phunghung` | Quan đô hộ Cao Chính Bình ốm chết, Phùng Hưng vào cai quản phủ. | Governor Cao Chinh Binh fell ill and died, and Phung Hung entered the seat to rule. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep10_duongdinhnghe931` | Dương Đình Nghệ đem quân ra đánh, Trần Bảo thua và chết trận. | Duong Dinh Nghe came out to fight; Tran Bao was defeated and died in battle. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep11_bachdang938` | Ông chết trong trận Bạch Đằng. Sách chép khác nhau: Toàn thư ghi ông bị bắt rồi bị giết, còn Tư trị thông giám chỉ ghi ông chết. | He died at the Battle of Bach Dang. Sources differ: the Toan thu says he was captured and then killed, while the Zizhi Tongjian only records that he died. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep13_lehoan981` | Hầu Nhân Bảo là chủ tướng quân Tống và bị giết trong cuộc kháng chiến này. Các sách chép nơi ông chết khác nhau: Chi Lăng theo sử cũ, Bạch Đằng theo nhiều nghiên cứu mới. | Hou Renbao was the Song chief commander and was killed in this war. Books differ on where he died: Chi Lang in older histories, Bach Dang in many newer studies. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep15_lythuongkiet1077` | Sau đó Lý Thường Kiệt đề nghị giảng hòa, Quách Quỳ chấp nhận và rút quân. | Ly Thuong Kiet then proposed peace, Guo Kui accepted and withdrew. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep16_diephong_mongnguyen` | Ông bị tiêu diệt năm 1285. Toàn thư ghi ông bị chém ở Tây Kết, còn một số sách tiếng Anh ghi ở Chương Dương. Chỗ chết còn khác nhau giữa các nguồn. | He was killed in 1285. The Toan thu records him as killed at Tay Ket, while some English sources say Chuong Duong. The place of his death differs between sources. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep17_bachdang1288` | Ô Mã Nhi bị bắt, theo Toàn thư dâng lên Thượng hoàng Trần Thánh Tông. | Omar was captured and, according to the Toan thu, presented to retired king Tran Thanh Tong. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep18_lamson1418` | Liễu Thăng bị giết. | Liu Sheng was killed. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |
| `ep21_quangtrung1789` | Tôn Sĩ Nghị bỏ chạy về biên giới với rất ít tùy tùng. | Sun Shiyi fled toward the border with very few followers. | Sử thật | Trích nguyên văn thẻ sử cùng bài; xem còn đúng khi đứng riêng |

#### `src/data/battle_puzzles.json`

| Vị trí | Tiếng Việt | English | Nhãn | Cần kiểm tra |
|---|---|---|---|---|
| `bd938.disputed` | Còn tranh luận: chưa có bằng chứng khảo cổ chắc chắn về bãi cọc năm 938. Các bãi cọc đã khai quật ở Yên Giang, Vạn Muối, Má Ngựa chủ yếu thuộc trận 1288. Bãi cọc Cao Quỳ từng được hỏi có liên quan năm 938 không, nhưng nhiều chuyên gia nghiêng về trận 1288; vấn đề còn tranh luận. Chuyện tướng Kiều Công Hãn nghĩ ra kế cắm cọc chỉ là truyền thuyết. | Disputed: there is no firm archaeological proof of a stake field for 938. The excavated stake fields at Yên Giang, Vạn Muối and Má Ngựa mostly belong to the 1288 battle. People have asked whether the Cao Quỳ stake field belongs to 938, but many experts lean towards the 1288 battle; this is still debated. The story that general Kiều Công Hãn thought up the stakes is only a legend. | Truyền thuyết/còn tranh cãi | Cách cân nhắc niên đại bãi cọc Cao Quỳ có khớp thẻ sử không |

## 5. Tranh minh họa

### Tranh minh họa sai thời đại (soát ngày 2026-12-26)

Đã xem 193 tranh vẽ chi tiết ở cỡ thu nhỏ. Chưa có giáo viên xem lại.

Đã sửa:

- `s3_stakes` (Bạch Đằng 938): mũ cối, quân phục xanh và quân hàm hiện đại, thay bằng nón lá và áo nâu.
- ep05 trang 1 (Đông Ngô, thế kỷ 3): tranh có cờ Pháp và lính châu Âu, thay bằng tranh quan cai trị `ep04_haibatrung_b1`.
- ep08 trang 8 (Nam Hán, năm 930): tranh có lính Pháp, thay bằng tranh đạo thủy quân `ep04_haibatrung_b7`.
- ep08 trang 6: bỏ ống nhòm.
- ep12 trang 1 và ep03 trang 4, 6: bỏ bản đồ hình nước Việt Nam ngày nay (sai lãnh thổ thời đó).
- ep15 trang 2: đèn dầu có bóng thủy tinh, thay bằng đèn dầu lửa trần.

Nhờ giáo viên xem:

- Bổ tử (ô thêu vuông trước ngực) và mũ cánh chuồn trên áo quan ở ep03, ep04, ep05, ep08: kiểu của đời sau.
- `ep06_lynamde_b10` (cờ đỏ sao vàng): không còn dùng cho bài Vạn Xuân; nay dùng ở bài 1945 và trang quốc kỳ 1976. Người trong tranh mặc đồ nông dân cũ: có hợp năm 1945 và 1976 không?
- `ep01_hongbang_b8`: ngôi đền đá trên đồi, không giống đền Hùng.
- Gốm hoa lam và nhà mái ngói đỏ xuất hiện trong tranh các thời rất sớm.

### Tranh ghép từ tranh có sẵn (2026-12-26)

57 tranh `assets/art/sc*.webp` thay hình phẳng tạm ở 25 bài (thêm một tranh cho bài Vạn Xuân). `tools/compose_art.py` cắt ghép từ chính các tranh của game; tàu, cầu, xe, tháp Chăm, nhà máy vẽ bằng mã. Tranh là minh họa, không phải tư liệu. Tất cả **chưa có giáo viên duyệt**.

| Tranh | Thời | Cần kiểm tra |
|---|---|---|
| `sc00_forest` | Tiền sử | Rừng, sông, núi, không có người |
| `sc00_drum` | Đông Sơn | Trống đồng bên suối; hoa văn vẽ giản lược |
| `sc04b_towers` | Champa | Tháp Chăm vẽ mới, dáng chung (thân vuông, cửa giả, ba tầng mái), không phải một tháp có thật; thuyền buồm là bóng đen thuyền mành kiểu Á Đông |
| `sc04b_harbour` | Champa | Như trên; tháp đặt cạnh bến là dàn dựng |
| `sc04c_delta` | Phù Nam | Nhà sàn, ruộng lúa, thuyền buồm: kiểu dân gian đời sau, nón lá có hợp thế kỷ I–VII không |
| `sc04c_stilts` | Phù Nam | Nhà tranh trong sương |
| `sc06_banner` | Vạn Xuân (544) | Tranh cũ có cờ đỏ sao vàng, nay ngôi sao đã được tô kín thành cờ đỏ trơn; áo cài khuy của người trong tranh là kiểu đời sau |
| `sc10_dai_la` | 930–931 | Thành Đại La, gạch đỏ, cờ xanh là cờ tưởng tượng |
| `sc10_dusk` | 931 | Thành lúc hoàng hôn, lồng đèn |
| `sc16_thang_long` | 1258–1285 | Thành bên sông; tranh gốc vẽ cho bài 1077 |
| `sc16_river` | 1285 | Thuyền nhẹ và thuyền lớn trên sông; tranh gốc vẽ cho bài 981 |
| `sc17_stakes` | 1288 | Bãi cọc lúc nước cạn, thuyền xa |
| `sc17_trap` | 1288 | Quân mai phục trong lau sậy; tranh gốc vẽ cho bài 981 |
| `sc17b_stone` | 1397–1407 | Thành đá có một cửa vòm; cửa nam Tây Đô thật có ba cửa vòm; lầu trên cổng là tưởng tượng |
| `sc17b_dusk` | 1407 | Như trên, trời đỏ |
| `sc18_mountains` | Lam Sơn, Tây Sơn, Cần Vương, Yên Thế, Yên Bái, biên giới | Núi trong mây, không có người |
| `sc18_pass` | Chi Lăng 1427 | Mai phục ở đèo; tranh gốc vẽ cho bài 981, giáp phục quân Minh chưa đúng riêng |
| `sc19_capital` | Đông Kinh thế kỷ 15 | Cổng thành, chợ, thuyền; tranh gốc vẽ cho bài 1010 |
| `sc19_steles` | Hồng Đức | Bia trên lưng rùa, giấy bút; cảnh bên sông là dàn dựng (bia thật ở Văn Miếu) |
| `sc19b_rampart` | Lũy Thầy, thập niên 1630 | Lũy đất và hàng rào tre bên sông; quân phục chung chung |
| `sc19b_port` | Phố Hiến, Hội An | Phố cảng; nhà vòm cuốn có hợp thế kỷ 17 không |
| `sc19c_settlers` | Thế kỷ 17–18 | Gia đình đi thuyền vào Nam; mái ngói đỏ bên bờ |
| `sc20_marsh` | 1785 | Thuyền trong lau sậy; quân phục chung chung |
| `sc20_night` | 1785 | Thuyền nhỏ và đuốc ban đêm |
| `sc21_march` | 1789 | Hành quân, đồn gỗ trên đồi; tranh gốc vẽ cho bài 968 |
| `sc21_fire` | 1789 | Đồn cháy ban đêm; giáp phục quân Thanh chưa đúng riêng |
| `sc21b_capital` | Phú Xuân – Huế | Thành gạch bên sông; tháp nhiều tầng là tưởng tượng |
| `sc21b_lotus` | Huế; lễ thoái vị 1945 | Cổng thành và hồ sen; không phải hình đúng của Ngọ Môn |
| `sc22_warships` | Đà Nẵng 1858 | Tàu chiến buồm và hơi nước vẽ mới, bóng đen ở chân trời, không treo cờ |
| `sc22_ship` | 1847–1862 | Như trên, vẽ gần |
| `sc23_steamer` | Sài Gòn 5/6/1911 | Tàu hơi nước vẽ mới, dáng chung, không phải bản vẽ đúng của Amiral Latouche-Tréville; bờ sông có núi là dàn dựng |
| `sc23_lamp` | Đầu thế kỷ 20 | Đèn dầu, sách trên bàn (ẩn dụ lớp học đêm) |
| `sc23a_hills` | Yên Thế | Đồi rừng và nhà tranh |
| `sc23b_factory` | Vinh – Bến Thủy 1930 | Nhà máy gạch, ống khói vẽ mới, dáng chung |
| `sc23b_fire` | Nghệ Tĩnh 1930 | Đống lửa bên sông (ẩn dụ của màn chơi) |
| `sc24_hanoi` | Hà Nội 1945 | Cầu sắt nhiều nhịp kiểu cầu Long Biên, vẽ giản lược |
| `sc24b_bridge` | Hà Nội 1946; 1972 | Cầu như trên, trời đỏ |
| `sc24b_mountains` | Việt Bắc | Núi rừng trong sương, nhà tranh |
| `sc25_porters` | Điện Biên Phủ 1954 | Dân công đẩy xe đạp thồ, vẽ mới; cách chất hàng và cây nối tay lái có đúng không |
| `sc25_valley` | Lòng chảo Điện Biên | Cánh đồng giữa núi; cây chuối, nhà tranh là dàn dựng |
| `sc25b_river` | Bến Hải; sông Gianh | Dòng sông yên tĩnh, không có người |
| `sc25b_trucks` | Trường Sơn | Xe tải phủ bạt ngụy trang, vẽ mới, dáng chung |
| `sc26_train` | 1975–1976 | Tàu hơi nước qua cầu, vẽ mới; ẩn dụ nối lại đường |
| `sc26b_fields` | 1976–1989 | Nhà ngói và ruộng lúa |
| `sc26b_sea` | Cuối thập niên 1970 | Một thuyền nhỏ trên biển, không vẽ người; có phù hợp, tôn trọng không |
| `sc27_port` | Khoảng 1989 | Tàu hàng và cần cẩu vẽ mới; lúa ở tiền cảnh |
| `sc27_delta` | Đồng bằng, mùa gặt | Thuyền buồm và nhà sàn |
| `sc04b_tower` | Champa | Cận cảnh của sc04b_towers, cùng câu hỏi |
| `sc04c_port` | Phù Nam | Cận cảnh của sc04c_delta, cùng câu hỏi |
| `sc17_ships` | 1288 | Thuyền địch và bãi cọc lúc hoàng hôn; cọc nhô khỏi mặt nước là vẽ cho dễ hiểu |
| `sc17b_gate` | 1397–1407 | Cận cảnh cổng thành đá, cùng câu hỏi với sc17b_stone |
| `sc19_scroll` | Lam Sơn, Hồng Đức | Giấy, bút, mực; trên giấy vẽ núi, không có chữ |
| `sc20_far` | 1785 | Cận cảnh của sc20_night |
| `sc21b_river` | Phú Xuân – Huế | Cận cảnh của sc21b_capital, cùng câu hỏi |
| `sc23_ship` | 1911 | Cận cảnh của sc23_steamer, cùng câu hỏi |
| `sc24_flag` | 1945; 1976 | Quốc kỳ cắt từ ep06_lynamde_b10; hình ngôi sao có đúng mẫu từng thời không (mẫu 1945 và mẫu 1955 khác nhau đôi chút) |
| `sc27_ship` | Khoảng 1989 | Cận cảnh của sc27_port |

Dùng lại tranh cũ cho bài khác, nhờ xem có hợp không: `ep01_hongbang_b7` (khai quật, bài tiền sử); `ep13_lehoan981_b10` (bãi cọc ngày nay, bài 1288); ông Sử và các bạn nhỏ `ep01_hongbang_b2`, `ep03_trieuda_b7`, `ep04_haibatrung_b2`.

## 6. Đã sửa, chỉ để biết

- ep17, câu nhắc trận 938: bỏ ý "Ô Mã Nhi dẫn thuyền vào" (năm 1288 hạm đội Nguyên đang rút ra).
- ep17, câu dẫn Toàn thư lúc triều lên: tiếng Anh sửa "at high tide" thành "as the tide rose" cho khớp tiếng Việt và nguyên văn (乘潮漲時).
- Biểu ngữ 938: ghi "chết trong trận Bạch Đằng (938)", vì hai bộ sử chép cách chết khác nhau.
- Thẻ Kiều Công Tiễn: thêm Toàn thư và Tư trị thông giám vào mục nguồn.
- Sự kiện hộ tống: bỏ chữ "xe" (sự kiện có thể hiện ở bài thời Đông Sơn).
- ep17, câu `boss` cũ "dẫn thuyền vào cửa sông": sửa thành hạm đội đang rút theo sông Bạch Đằng.
- Sự kiện hộ tống trên bộ: vẽ hai người gánh lương thay cho xe có bánh.
- Tiếng Anh "rallies his men" sửa thành "calls for more men" cho khớp "gọi quân tiếp ứng".
- Câu đố trận 938 (bd938), mục "Còn tranh luận": bãi cọc Cao Quỳ sửa cho khớp thẻ sử `c938_archaeology` (nhiều chuyên gia nghiêng về 1288).
- Cách gọi người chơi (2026-12-27): giao diện, câu hỏi, mẹo và kết quả gọi người chơi là "bạn" thay cho "em". Không đổi nội dung sử. "Nguồn của em" (nguồn mà trò chơi dùng) sửa thành "Nguồn của trò chơi".
- Màn "Hỏi Ông Sử" từng ghi trả lời theo thẻ "đã duyệt": sửa thành "trong trò chơi", vì chưa có thẻ nào được giáo viên duyệt (2026-12-27).

## 7. Cảnh 3D: câu hỏi cho giáo viên

Cả 38 trận nay xem được ở dạng 3D. Người, áo, mũ, thuyền, nhà do game dựng lại, chỗ thiếu tư liệu thì phỏng đoán. Lần đầu vào một trận 3D, sau màn lời dẫn, tên trận hiện kèm câu "Cảnh 3D là hình phỏng dựng" (chỉ một lần); câu giải thích dài nằm trong "Ghi chép" ở màn hình tạm dừng và trong phần kết quả. Chưa mục nào dưới đây được duyệt.

| Xong | Trận | Đã vẽ gì | Vì sao | Câu hỏi |
|---|---|---|---|---|
| ☐ | ep00, ep01 | Áo váy, khố, khăn của người thời Đông Sơn; nhà sàn | Dựa theo hình trên trống đồng và hiện vật; màu vải là phỏng đoán | Có chi tiết nào sai hẳn không? |
| ☐ | ep02 | Nỏ lớn trên bệ giữa thành Cổ Loa | Là nỏ của trò chơi, gợi truyền thuyết nỏ thần; có thật là mũi tên đồng, lẫy nỏ và lũy đất | Nhìn nỏ lớn, học sinh có tưởng là có thật không? |
| ☐ | ep03 | Lều sứ giả và trận đánh trên cùng một sân | Ghép chuyện sứ nhà Hán (196 TCN) với việc chiếm Âu Lạc (khoảng 179 TCN) | Ghép như vậy có gây nhầm năm không? |
| ☐ | ep04b | Làng, người Chăm; không có tháp | Lời kể trải từ năm 192 đến 1471, còn cảnh phỏng theo thế kỷ 7 đến 10 | Có cần ghi rõ khung thời gian trên màn hình không? |
| ☐ | ep07 | Người cầm đầu cuộc vây Tống Bình là Phùng Hưng; Cao Chính Bình mờ đi | Theo Toàn thư. Thông giám chép người cầm đầu là Đỗ Anh Hàn. Cao Chính Bình lo sợ, phát bệnh rồi chết trong thành nên không vẽ bỏ chạy | Có cần nói thêm về Đỗ Anh Hàn? |
| ☐ | ep10, ep16, ep18 | Trần Bảo, Toa Đô, Liễu Thăng thua thì mờ đi, không quỳ, không cảnh chết | Sử chép cả ba bị giết; cho quỳ hàng là sai. Toàn thư chép Liễu Thăng bị chém ở núi Mã Yên | Mờ đi đã đủ rõ, hay cần thêm một dòng chữ? |
| ☐ | ep11 | Thuyền Nam Hán: thân đáy bẹt, hai đầu vuông, một cột, buồm chiếu chữ nhật, tường mạn có khiên gỗ chữ nhật; thuyền chỉ huy có hai tầng lầu | Dựa vào sách quân sự đời Đường; không có thuyền hay tranh nào của trận 938. Thuyền chỉ huy có lầu là game chọn | Học sinh có tưởng đây là đúng thuyền năm 938 không? |
| ☐ | ep11 | Lưu Hoằng Tháo trẻ, không râu, mũ trụ chàm viền vàng, tua đỏ dài, giáp vàng. Nhãn "Sử thật" cạnh tên chỉ nói về người, không nói về hình | Hình dáng hư cấu, giữ theo chân dung của game; sử chỉ cho biết chức và cách chết | Nhãn "Sử thật" cạnh tên có làm học sinh tin cả bộ giáp là thật không? |
| ☐ | ep11 | Ngô Quyền búi tóc, khăn đỏ, áo chàm, vai giáp vàng, khoác đỏ, đi ủng | Hư cấu; không vẽ long bào vì ông xưng vương năm 939 | Vai giáp vàng có quá sang không? |
| ☐ | ep11 | Lính ta chân đất, khăn vải, khiên gỗ, giáo tre; quan Nam Hán đội mũ đen đỉnh phẳng thấp | Lính ta theo lời tả quân Lê Hoàn năm 990, muộn hơn 52 năm. Sách có nhắc mũ đỉnh phẳng của Nam Hán nhưng không có hình | Có chấp nhận được không? |
| ☐ | ep11 | Cờ ta: nền chàm viền trắng ngà, đuôi nheo; cờ địch: đỏ viền vàng; không chữ | Không có nguồn về cờ của hai bên năm 938. Lá cờ ba sọc ngang cũ đã bỏ vì giống quốc kỳ ngày nay | Màu cờ có gây hiểu lầm không? |
| ☐ | ep11 | Núi đá vôi ở đầu thượng lưu, bên trái hình, sau trại ta; cửa biển bên phải | Sông thật chảy từ bắc xuống nam, núi Tràng Kênh ở bờ tây. Sân game nằm ngang, biển ở bên phải, nên không thể khớp cả bờ núi lẫn hướng biển | Có cần ghi "bản đồ giản lược" không? |
| ☐ | ep11 | Cọc bịt sắt hình chóp, cắm trong lòng sông, nghiêng ngược dòng rút | Sử chép cọc vót nhọn, bịt sắt ở cửa biển; hình mũ sắt, độ nghiêng, khoảng cách là phỏng đoán. Toàn thư chép cắm hai bên cửa biển | Nên thêm câu nào về vị trí cọc? |
| ☐ | ep11 | **Tranh 2D trên màn lời dẫn** (không phải cảnh 3D) vẽ thuyền buồm nhiều nan, mắt thuyền, cờ viền răng cưa kiểu hội làng | Các nét này gần thuyền và cờ đời sau, khác thuyền trong cảnh 3D. Chưa sửa vì cần vẽ tranh mới | Có nên thay tranh này không? |
| ☐ | ep12 | Đỗ Cảnh Thạc buông vũ khí, quỳ | Mặc định của game; chúng tôi chưa tìm được nguồn chắc về kết cục của ông | Nên vẽ kết cục nào? |
| ☐ | ep13 | Năm cọc gỗ không bịt sắt; Hầu Nhân Bảo thua trên thuyền; một trận bộ trên bãi cát | Việc đóng cọc năm 981 và nơi Hầu Nhân Bảo chết còn bàn luận | Giữ hay bỏ cọc? |
| ☐ | ep13, ep15 | Áo giáp, màu áo lính Tống | Phỏng đoán theo tranh và sách đời Tống, không có hình của đúng đạo quân này | Màu áo có chấp nhận được không? |
| ☐ | ep14 | Cọc đo, dây đo đất, hòm sách ở Đại La; không vẽ vua | Đồ đo đạc là do game nghĩ ra; chỉ việc dời đô và gạch xám Đại La là có cơ sở | Cách kể "đo đất dựng thành" có ổn không? |
| ☐ | ep16 | Kho thóc là nhà sàn | Chưa thấy khảo cổ kho lương thời Trần; vẽ theo kho thóc dân gian | Có hợp không? |
| ☐ | ep17 | Cọc phủ cỏ, không vẽ bịt sắt; thuyền Nguyên vào từ phía sông; Ô Mã Nhi bị bắt sống | Toàn thư chép cọc phủ cỏ và bắt Ô Mã Nhi. Đầu cọc có bịt sắt hay không thì chưa rõ | Ô Mã Nhi đội mũ sắt nhọn có túm tua đỏ nhỏ, mặc giáp vảy (phỏng đoán): có hợp không? |
| ☐ | ep17b | Thành có tường đá và cổng đá trong trận chống quân Minh | Game ghép hai nơi: tường đá Tây Đô (Thanh Hóa) và trận Đa Bang bên sông Hồng. Minh thực lục tả Đa Bang là lũy đất cao, hào cắm chông. Đã thêm câu nói rõ trong phần ghi chú | Ghi chú đủ chưa, hay nên vẽ hẳn lũy đất? |
| ☐ | ep18 | Không vẽ voi; có bãi lầy ở Chi Lăng | Toàn thư chép quân ta phục ở Chi Lăng với năm con voi; đoạn ấy không nói tới đầm lầy | Có nên thêm voi, và có giữ bãi lầy không? |
| ☐ | ep19 | Bia tiến sĩ đặt gần cổng thành; lính đội nón sơn đỏ | Bia thật đặt ở Văn Miếu, game kéo lại gần cho vừa sân | Có cần ghi chú? |
| ☐ | ep20 | Áo, mũ và thuyền chỉ huy của quân Xiêm năm 1785 | Không có hình của đúng đạo quân này; phỏng đoán theo tranh Xiêm về sau | Có chi tiết nào sai hoặc thiếu tôn trọng không? |
| ☐ | ep21 | Tôn Sĩ Nghị không có phù hiệu trên áo; lính Thanh không vẽ bím tóc | Quan văn đời Thanh thường đeo phù hiệu vuông, hình tròn thường dành cho hoàng tộc; chưa có nguồn cho riêng ông nên bỏ trống. Bỏ bím tóc để không thành trò cười | Có nên thêm phù hiệu vuông? |
| ☐ | ep22 | Quân phục Pháp và Tây Ban Nha năm 1858; tàu không cờ | Chi tiết là phỏng đoán; không cờ theo tranh 2D | Có nên ghi chữ "Liên quân Pháp – Tây Ban Nha" cạnh tàu? |
| ☐ | ep23a | Chỉ huy Pháp là nhân vật hư cấu, bị đánh lui rồi rút đi | Không gắn với một sĩ quan có thật | Có cần nhãn "hư cấu" ngay trên đầu nhân vật? |
| ☐ | ep24 | Cờ đỏ sao vàng cánh mập; lễ đài Ba Đình để trống | Mẫu sao cạnh thẳng có từ cuối năm 1955; độ mập là phỏng đoán. Không vẽ lãnh tụ | Độ mập của sao có đúng với cờ năm 1945? |
| ☐ | ep24b | Đồn địch: gò đất, lô cốt, bao cát, cờ xám trơn | Không có bản vẽ của đồn thật | Hình đồn có hợp với năm 1950 không? |
| ☐ | ep25 | Đồi A1: lô cốt im tiếng, khói, cờ xám hạ xuống; không ghi giờ | Giờ chiếm đồi và cảnh cắm cờ còn bàn luận | Cách kết này có đủ trang trọng không? |
| ☐ | ep25b | Vĩ tuyến 17 là một vạch chấm có nhãn "giới tuyến quân sự tạm thời" | Vẽ theo sơ đồ, không đúng địa hình | Nhãn có đủ rõ không? |
| ☐ | ep26 | Cầu nối hai bờ, không đánh nhau, không xe tăng; phe ta là dân và người đội mũ xanh cầm xẻng; cờ trạm màu xanh ngọc khi thông đường | Cầu là ẩn dụ. Cờ vốn màu vàng, đã đổi vì năm 1975 màu vàng hoặc đỏ dễ bị hiểu là cờ của một bên | Cách kể ẩn dụ có phù hợp không? |

Nguồn đã mở lại ngày 2027-01-02: [Toàn thư, Bản kỷ q.10](https://zh.wikisource.org/wiki/大越史記全書/本紀卷之十) (năm con voi ở Chi Lăng, Liễu Thăng bị chém ở Mã Yên); [Minh thực lục, tháng 12 năm Vĩnh Lạc 4, bản dịch Geoff Wade](https://epress.nus.edu.sg/msl/reign/yong-le/year-4-month-12-day-11) (thành Đa Bang). Phù hiệu quan Thanh: [Spurlock Museum](https://www.spurlock.illinois.edu/exhibits/online/MandarinSquares/history.html), mới xem qua kết quả tìm kiếm. Các nguồn khác nằm trong `docs/research/938-3d.md`, `3d-co-dai.md`, `3d-trung-dai.md`, `3d-can-hien-dai.md`.
