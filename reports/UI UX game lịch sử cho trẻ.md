# Thiết kế cho ngón tay trẻ, mặc áo tranh Đông Hồ

Hãy thiết kế cho trường hợp khó nhất là điện thoại nằm ngang: khung 1280x720 co còn khoảng một nửa, nên **mọi vùng chạm cần tối thiểu 96x96 px thiết kế, chữ đọc khoảng 36 px (sàn 32 px)** và đạt tương phản 4,5:1. Về hình ảnh, lấy tranh Đông Hồ làm nền chung (giấy điệp, viền đen dày, mảng màu phẳng), dùng Hàng Trống cho chân dung và sơn mài cho phần thưởng, còn menu và HUD giữ thật thưa. Phông nên dùng **Be Vietnam Pro cho nội dung và Phudu cho tiêu đề**, cả hai theo giấy phép OFL và có bộ chữ tiếng Việt. Trong Godot, một Theme dựng bằng mã, StyleBoxFlat và tween ngắn là đủ cho phần lớn giao diện. Biểu tượng nên lấy từ game-icons.net (CC BY 3.0, phải ghi công). Các con số theo px trong báo cáo là khuyến nghị suy ra từ chuẩn đã công bố, chưa phải chuẩn riêng cho lứa 8–14 và chưa được thử với học sinh.

Quy ước: "px" là pixel trên khung thiết kế 1280x720. Tỉ lệ co 0,5 dựa trên giả định điện thoại ngang cao khoảng 360 điểm ảnh CSS, tức 1 px CSS bằng 2 px thiết kế.

## Điện thoại quyết định cỡ nút và cỡ chữ

Chuẩn cho người lớn là vùng chạm [48x48 dp, cách nhau ít nhất 8 dp](https://support.google.com/accessibility/android/answer/7101858?hl=en) trên Android. Nielsen Norman Group khuyên [trẻ nhỏ cần ô ít nhất 2x2 cm](https://www.nngroup.com/articles/children-ux-physical-development/), gấp bốn lần diện tích mức người lớn. Mức 2 cm tương đương khoảng 240 px, tức một phần ba chiều cao màn hình, nên với lứa 8–14 chỉ coi đó là đích hướng tới cho một hai nút dùng nhiều nhất. Cũng theo nguồn này, [trẻ dưới 9 tuổi khó kéo, cuộn và bấm vật nhỏ bằng chuột](https://www.nngroup.com/articles/children-ux-physical-development/), còn 9–12 tuổi đã phối hợp được bàn phím với chuột. Google khuyên [tránh cử chỉ nhiều ngón, chạm đúp và chụm](https://developers.google.com/building-for-kids/designing-engaging-apps).

| Thành phần | Khuyến nghị (px thiết kế) |
|---|---|
| Sàn cho mọi thứ bấm được (vùng chạm, hình vẽ có thể nhỏ hơn) | 96x96 |
| Nút menu chính | cao từ 112, rộng từ 240 |
| Nút hành động khi giao chiến | đường kính 128–160; cần điều khiển 200–240 |
| Khoảng cách giữa các vùng chạm | từ 16; 24–32 giữa nút hành động hoặc cạnh nút xóa, thoát |
| Lề an toàn | từ 32; điều khiển ở hai góc dưới |
| Tiêu đề / nhãn nút | 64–80 / 40–48 |
| Lời kể, câu hỏi | 36, sàn 32 |
| Chú thích phụ | 28, không dùng cho thông tin thiết yếu |

WCAG đòi [tương phản 4,5:1 cho chữ thường, 3:1 cho chữ lớn và thành phần giao diện](https://www.w3.org/TR/WCAG22/). Đơn giản nhất là áp 4,5:1 cho mọi chữ. NN/g gợi ý [cỡ 12–14 pt và câu ngắn cho trẻ](https://www.nngroup.com/articles/childrens-websites-usability-issues/), ứng với khoảng 32–38 px ở đây. Hướng dẫn của Xbox khắt khe hơn: [cỡ tối thiểu trên di động tương đương khoảng 4,6 mm, phóng được tới 200%](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101), tức chừng 55 px trên máy giả định. Giao diện game khó đạt mức đó theo mặc định, vì vậy **tùy chọn "Chữ lớn" phải đưa được lời kể lên khoảng 55 px**.

Mỗi dòng nên dài 45–65 ký tự và không quá [80 ký tự, canh trái](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101), giãn dòng 1,4–1,5, mỗi thẻ thoại hai ba câu ngắn. Nếu game có song ngữ, mặc định hiện một thứ tiếng kèm nút chuyển. Khi xếp chồng, đặt tiếng chính ở trên, tiếng phụ nhỏ bằng 75–85% và không dưới 28 px. Phần song ngữ là phán đoán thiết kế, chưa tìm được nghiên cứu cho trẻ em.

## Phản hồi tức thì và một lối đi rõ giữ trẻ ở lại

Mỗi lần bấm phải có phản hồi trong [khoảng 100 ms; chuyển động giao diện nên dài 100–400 ms](https://www.nngroup.com/articles/animation-duration/). Nút lún xuống ngay khi ngón tay chạm, kèm tiếng, nhưng chỉ kích hoạt khi nhấc tay để trẻ trượt ra là hủy được. Nút khóa cũng phải phản hồi: rung nhẹ và nói cách mở. Khi trẻ làm sai, [phản hồi tích cực, đưa trẻ trở lại hoạt động và gợi ý bằng mũi tên hay vùng sáng](https://developers.google.com/building-for-kids/designing-engaging-apps).

Điều hướng chỉ nên có một đường: màn tiêu đề, dòng thời gian, tóm lược trận, vào trận. [Nhiều lối đi trùng nhau làm trẻ rối](https://www.nngroup.com/articles/childrens-websites-usability-issues/). Nút quay lại luôn ở góc trên trái, mỗi màn có một nút chính và ba đến năm lựa chọn. Biểu tượng phải [kèm nhãn chữ luôn hiện](https://www.nngroup.com/articles/icon-usability/), kể cả biểu tượng quen thuộc.

HUD chỉ giữ ba đến năm mục: máu hoặc sĩ khí, mục tiêu một dòng, tạm dừng, nút hành động có hồi chiêu, bản đồ nhỏ khi cần. Không bắt trẻ đọc đoạn dài khi địch đang tiến. [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/full-list/) khuyên nhắc mục tiêu và cách điều khiển, không dùng màu làm dấu hiệu duy nhất, tránh bấm liên hồi hay giữ nút bắt buộc, cho chỉnh tốc độ, và tách âm lượng nhạc, hiệu ứng, lời đọc. Vì vậy phe ta và phe địch phải khác nhau cả về hình dạng. Thêm công tắc tắt rung màn hình, và không để gì [nhấp nháy quá ba lần mỗi giây](https://www.w3.org/TR/WCAG22/).

Dòng thời gian nên là dải ngang gồm thẻ lớn (khoảng 280x320 px) có năm, tên ngắn, tranh, số sao và ổ khóa, tự cuộn tới trận kế tiếp và có nút mũi tên thay vì chỉ vuốt. Màn kết quả đi theo thứ tự: thắng thua, sao kèm tiêu chí viết rõ, một điều lịch sử vừa học, rồi nút "Tiếp" thật to. Khi thua, "Thử lại" là nút chính kèm một mẹo. Lời khen nên nhắm vào cách làm ("phục kích trong rừng rất khéo"), phù hợp với hướng [thưởng nỗ lực và chiến thuật thay vì tài năng](https://grail.cs.washington.edu/wp-content/uploads/2015/08/orourke2014bpa.pdf) trong một game toán cho trẻ (mới đọc bản tóm tắt, chưa kiểm được độ lớn hiệu ứng). Với nhóm 12–14, tránh giọng quá trẻ con vì [trẻ từ chối nội dung lệch tuổi dù chỉ một lớp](https://www.nngroup.com/articles/childrens-websites-usability-issues/).

## Tranh dân gian đẹp nhất khi nằm ở khung, không lấn chữ

Đông Hồ cho sẵn một ngôn ngữ giao diện: [giấy dó phủ điệp, một ván in nét đen và mỗi màu một ván riêng](https://en.wikipedia.org/wiki/Dong_Ho_painting). Từ đó suy ra bảng thoại nền kem, viền gần đen 3–4 px, và nút là khối màu phẳng có bóng cứng, bấm thì khối đè xuống bóng. [Hàng Trống chỉ in nét rồi tô tay](https://vietnamdiscovery.com/culture-arts/vietnamese-folk-painting/), nét mảnh, thiên về [lam và hồng](https://bvhttdl.gov.vn/tranh-hang-trong-dong-tranh-dan-gian-tieu-bieu-cua-viet-nam-20230407080216325.htm), hợp cho thẻ nhân vật. [Sơn mài với đen, đỏ và vàng thếp](https://news.tuoitre.vn/son-mai-the-painstaking-vietnamese-art-of-lacquer-painting-10347842.htm) nên dành cho tiêu đề, huy chương, màn thắng.

Chưa có chuẩn mã màu đáng tin cho các sắc tố này. **Mã hex dưới đây là ước lượng của người nghiên cứu**, tỉ lệ tương phản tính từ chính các mã đó.

| Vai trò | Hex (ước lượng) | Cặp dùng và tương phản |
|---|---|---|
| Giấy điệp (nền) | #F2E6C9 | nền cho chữ than |
| Đen than lá tre (chữ, viền) | #2B1D16 | trên giấy 13,1:1 |
| Đỏ son (nút chính) | #9E2B20 | chữ #FFF6E0 trên đỏ 6,9:1 |
| Vàng hòe (tiêu điểm) | #E0A526 | chữ than trên vàng 7,4:1 |
| Xanh lá (đúng, thành công) | #2F5D50 | chữ #FFF6E0 trên xanh 7,0:1 |
| Xanh chàm (thông tin) | #27496D | trên giấy 7,5:1 |
| Hồng Hàng Trống | #D9798B | chữ than trên hồng 5,5:1 |
| Đen sơn mài / vàng thếp | #1C1412 / #D4A63A | vàng trên đen 8,0:1 |

**Vàng thếp trên giấy chỉ đạt 1,8:1**, tuyệt đối không dùng cho chữ hay biểu tượng cần đọc. Đúng và sai phải có thêm dấu và chữ, không chỉ đỏ với xanh.

Hoa văn cũng là thông tin lịch sử. [Hồi văn và sóng thủy ba](https://laocovat.com/hoa-van-thuy-ba-khi-song-nuoc-tro-thanh-bieu-tuong.htm) cùng mây, cánh sen hợp làm viền chung cho các thời phong kiến trở về trước. [Ngôi sao mặt trống và chim Lạc](https://luocsutocviet.com/2021/12/12/580-khao-cuu-ve-trong-dong-va-hoa-van-trong-dong-dong-son/) nên dành cho thời cổ. [Rồng Lý, Trần, Lê, Nguyễn khác hẳn nhau](https://mekongasean.vn/hinh-tuong-rong-trong-cac-thoi-ky-lich-su-cua-viet-nam-27728.html), và [rồng năm móng gắn với bậc quân vương](https://vietnamarch.com.vn/su-dung-rong-4-mong-va-rong-5-mong-khi-nao-p15777/). Các trận thế kỷ 20 nên dùng khung giấy hoặc áp phích giản dị. Tránh tài nguyên "phương Đông" kiểu Trung, Nhật, chữ Hán Nôm trang trí chưa kiểm, và tranh thờ làm nút hay biểu tượng thất bại. Rủi ro này có thật: một dự án thẻ bài lịch sử Việt từng [bị chê tạo hình giống Trung, Nhật](https://lifestyle.zingnews.vn/start-up-shark-tank-bi-nem-da-vi-tao-hinh-nhan-vat-lich-su-goi-duc-post973653.html). Khi kiểm trang phục 1009–1945, dùng [*Ngàn năm áo mũ* của Trần Quang Đức](https://www.rfa.org/vietnamese/news/programs/LiteratureAndArts/thousand-years-vn-ancient-dresses-ml-11082013150518.html). Nguồn về hoa văn phần lớn là báo và blog, nên cần một người am hiểu sử duyệt.

Về tiền lệ, [Ten Thousand Victories](https://itch.io/t/7159044/ten-thousand-victories-medieval-vietnam-dong-ho-art-style-now-launch-the-demo-in-browser) là game chiến thuật Việt phong cách Đông Hồ có bản thử trên trình duyệt, đáng chơi để so sánh. Chưa thấy đánh giá độc lập về giao diện của nó.

### Hai phông là đủ

[Be Vietnam Pro](https://github.com/google/fonts/blob/main/ofl/bevietnampro/METADATA.pb) do nhà thiết kế Việt tham gia làm, có sẵn các tệp tĩnh Regular, SemiBold, Bold ([tải bản Regular](https://github.com/google/fonts/raw/main/ofl/bevietnampro/BeVietnamPro-Regular.ttf)). [Phudu](https://github.com/google/fonts/blob/main/ofl/phudu/METADATA.pb) đậm và hẹp như chữ biển hiệu, hợp với tên trận dài ([tải](https://github.com/google/fonts/raw/main/ofl/phudu/Phudu%5Bwght%5D.ttf)). Nếu cần thay thế, có [Andika](https://github.com/google/fonts/blob/main/ofl/andika/METADATA.pb) cho học sinh mới đọc và [Protest Riot](https://github.com/google/fonts/blob/main/ofl/protestriot/METADATA.pb) cho băng-rôn trận đánh. **Đừng dùng [Atkinson Hyperlegible Next](https://github.com/google/fonts/blob/main/ofl/atkinsonhyperlegiblenext/METADATA.pb)** vì thiếu bộ tiếng Việt, dù nổi tiếng dễ đọc.

Độ phủ tiếng Việt mới được kiểm qua metadata, còn nhận xét về dáng chữ chưa dựa trên bản in thử. Trước khi chốt, hãy dựng trong engine chuỗi "Ngô Quyền, Lý Thường Kiệt, Trần Hưng Đạo; ẲẴẶ ỂỄỆ ỔỖỘ ỮỰỴỸ" và soi dấu chồng có bị cắt không. Không dùng phông tiêu đề dưới 32 px, không viết hoa cả đoạn, và đóng gói tệp OFL.txt kèm game.

## Godot làm được gần hết bằng Theme, StyleBox và tween ngắn

Dựng một Theme trong mã và dùng [biến thể kiểu](https://docs.godotengine.org/en/stable/tutorials/ui/gui_theme_type_variations.html) cho từng loại nút, bảng. [StyleBoxFlat có sẵn viền và bóng đổ](https://docs.godotengine.org/en/stable/classes/class_styleboxflat.html), không cần shader. Chỉ dùng [StyleBoxTexture 9-slice](https://docs.godotengine.org/en/stable/classes/class_styleboxtexture.html) cho khung giấy điệp hay gỗ. Lưu ý [phần vẽ nới ra ngoài không làm vùng bấm lớn hơn](https://docs.godotengine.org/en/stable/classes/class_styleboxflat.html). Vân giấy nếu sinh bằng mã thì làm ô nhỏ lặp lại một lần lúc khởi động, vì web đơn luồng chạy trên luồng chính.

Godot 4.7 thêm [offset transform cho Control](https://godotengine.org/releases/4.7/), cho phép phóng thu nút trong Container mà không vỡ bố cục. [Cách đổi `scale` cũ bị Container đặt lại](https://docs.godotengine.org/en/stable/classes/class_control.html). Đoạn sau viết theo tài liệu và **chưa chạy thử**; nó cần Godot 4.7 trở lên.

```gdscript
static func juice(b: BaseButton) -> void:
    b.offset_transform_enabled = true
    var go := func(s: float, d: float) -> void:
        if b.has_meta(&"tw"):
            (b.get_meta(&"tw") as Tween).kill()
        var tw := b.create_tween()
        tw.tween_property(b, "offset_transform_scale", Vector2(s, s), d)\
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        b.set_meta(&"tw", tw)
    b.button_down.connect(func(): go.call(0.94, 0.08))
    b.button_up.connect(func(): go.call(1.0, 0.15))
```

Chuyển màn nên dài 200–300 ms và chặn chạm trong lúc đó. Về chữ, nhúng tệp TTF vào game vì [SystemFont không liệt kê web](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html). Giữ khử răng cưa mặc định cho chữ nhỏ, vì [MSDF kém rõ ở cỡ nhỏ và tốn GPU hơn](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html). Thay emoji trong chuỗi giao diện bằng SVG để khỏi thành ô vuông trên web. SVG có thể [nhập dạng DPITexture để nét theo tỉ lệ màn](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html), nhưng [lớp này còn thử nghiệm](https://docs.godotengine.org/en/stable/classes/class_dpitexture.html); phương án chắc hơn là nhập SVG ở khoảng gấp đôi cỡ hiển thị.

Bản web [chỉ chạy renderer Compatibility, và âm thanh, toàn màn hình cần thao tác người dùng](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), nên nút "Chơi" đầu tiên là chỗ mở cả hai. Hàm vùng an toàn của Godot [không hỗ trợ web](https://raw.githubusercontent.com/godotengine/godot/master/doc/classes/DisplayServer.xml); cách đơn giản là chừa lề 32 px và không bật `viewport-fit=cover`. Trên PC, hỗ trợ điều khiển đủ bằng bàn phím. Trên cảm ứng, coi hiệu ứng nhấn là phản hồi chính và không dựa vào hover.

### Một bộ biểu tượng, một dòng ghi công

[game-icons.net](https://raw.githubusercontent.com/game-icons/icons/master/license.txt) hợp nhất vì hình đặc, dễ nhìn khi nhỏ và có giáo; phần lớn theo CC BY 3.0, [ghi công trong menu là được](https://game-icons.net/faq.html). Đường dẫn có dạng `https://game-icons.net/icons/ffffff/000000/1x1/{tác giả}/{tên}.svg`.

| Công dụng | `{tác giả}/{tên}` |
|---|---|
| Sao, tim | `delapouite/round-star`, `skoll/hearts` |
| Khiên, kiếm, giáo | `sbed/shield`, `lorc/broadsword`, `lorc/spears` |
| Cuộn thư, sách | `lorc/scroll-unfurled`, `lorc/open-book` |
| Cài đặt, khóa | `lorc/cog`, `lorc/padlock` |
| Chơi, quay lại | `guard13007/play-button`, `lorc/return-arrow` |

Dạng đường dẫn trên cho hình trắng trên nền đen, cần xóa nền trước khi tô màu trong Godot. Dòng ghi công gợi ý: "Icons made by Lorc, Delapouite, Sbed, Skoll, Guard13007 — game-icons.net — CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/). Colours modified." Vũ khí trong bộ này mang dáng chung hoặc châu Âu và chưa được xem bằng mắt, nên cần duyệt trước khi dùng. [Lucide (ISC)](https://lucide.dev/license) và [Tabler (MIT)](https://raw.githubusercontent.com/tabler/tabler-icons/main/LICENSE) là lựa chọn cho nút điều khiển trơn, nhưng không có giáo.

## Kết luận

Nên làm theo thứ tự rủi ro. Trước hết sửa cỡ chữ và vùng chạm trong một Theme chung, vì mọi màn đều phụ thuộc vào đó, và cỡ chữ nhìn ổn trên màn hình máy tính (18–22 px) sẽ quá nhỏ trên điện thoại. Tiếp theo là nhúng Be Vietnam Pro cùng Phudu và kiểm dấu, rồi áp bảng màu, khung giấy, hiệu ứng nhấn, biểu tượng có nhãn. Hoa văn theo triều đại làm sau cùng, khi đã có người duyệt sử.

Điều còn thiếu nhất là bằng chứng từ chính người chơi. Chưa có số liệu cỡ nút riêng cho lứa 8–14, chưa có nghiên cứu về độ dễ đọc của các phông này với trẻ Việt, và các quy tắc cho dòng thời gian, màn kết quả là phán đoán. Một buổi cho vài học sinh ở hai đầu độ tuổi chơi trên điện thoại thật, đếm số lần bấm trượt và số thẻ thoại bị bỏ qua, sẽ đáng giá hơn đọc thêm tài liệu. Quy định về quyền riêng tư trẻ em cũng nằm ngoài đợt nghiên cứu này và cần rà riêng trước khi phát hành.
