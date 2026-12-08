# Vietnamese folk visual style for a children's history game UI, plus free fonts (checked 2026-12-08)

## 1. Visual traits: Dong Ho, Hang Trong, do/diep paper, son mai

### Takeaway
Use Dong Ho as the base look (shell-white paper, thick printed black outline, flat earthy colour blocks), Hang Trong accents (finer line, hand-graded pink/blue) for portraits and ceremonial screens, and son mai (black/deep red with gold) only for headers, medals and rewards.

### Cited Findings
- Dong Ho paper (giay diep) is do-tree bark paper coated with crushed seashell powder and glutinous rice. One woodblock prints the outline and a separate block prints each colour; the print is then coated with rice paste and sun-dried. — [Wikipedia: Dong Ho painting](https://en.wikipedia.org/wiki/Dong_Ho_painting)
- Pigments listed there: black from burnt bamboo leaves, green from cajuput leaves, blue from verdigris, red from red gravel powder, yellow from senna flowers, white from eggshell powder. — [Wikipedia](https://en.wikipedia.org/wiki/Dong_Ho_painting). Other accounts give different sources (e.g. black from straw ash, white from mussel shell). — [Hanoi Times](https://m.hanoitimes.vn/dong-ho-folk-painting-greets-lunar-new-year-13329.html)
- Popular Dong Ho subjects: Lon dan (pigs), Ga dan (hen and chicks), carp, boy with flute on a buffalo, wrestling, Rat's Wedding, and heroes such as Hai Ba Trung, Ba Trieu, Quang Trung, Thanh Giong. — [Wikipedia](https://en.wikipedia.org/wiki/Dong_Ho_painting)
- Hang Trong prints only the black outline from a woodblock; colour is painted by hand, so each sheet differs. It served urban Hanoi buyers. — [Vietnam Discovery](https://vietnamdiscovery.com/culture-arts/vietnamese-folk-painting/)
- Hang Trong line is thin and refined; the palette is mostly blue and pink, plus green, red, orange and yellow; subjects include worship prints (Ngu Ho, Duc Thanh Tran) as well as secular ones (Ly Ngu Vong Nguyet, To Nu, Cho Que). — [Vietnamese Ministry of Culture, Sports and Tourism](https://bvhttdl.gov.vn/tranh-hang-trong-dong-tranh-dan-gian-tieu-bieu-cua-viet-nam-20230407080216325.htm), [VOV Giao thong](https://vovgiaothong.vn/tranh-dan-gian-viet-nam-tranh-hang-trong-d25548.html) (attribution from search summary of this result set)
- Son mai palettes are built on black, red, brown, yellow/gold, silver and white (sources differ on the exact list), with gold or silver leaf applied to patterns. — [Tuoi Tre News](https://news.tuoitre.vn/son-mai-the-painstaking-vietnamese-art-of-lacquer-painting-10347842.htm), [Saigoneer](https://saigoneer.com/saigon-music-art/2589-what-s-so-special-about-vietnamese-son-mai-lacquer-painting)

### Inferences
Frame recipes (design proposals, not sourced):
- **Paper panel** (default for text, dialogue, quiz): diep cream fill, very faint fibre/shell-fleck noise (keep it away from small text), 3-4 px near-black outline with slightly irregular edge, 1 px inner rule offset 6 px. Export as 9-slice.
- **Woodblock button**: flat colour block, 3 px black outline, hard offset shadow (no blur), 1-2 px colour misregistration only on decorative art, never on text. Press state moves the block onto its shadow.
- **Lacquer plaque** (titles, results, medals): black-brown or son red fill, thin gold double line, gold corner pieces. Gold only on dark grounds (see contrast below).
- **Hang Trong card** (character codex): fine outline, soft hand-graded pink/blue wash, hanging-scroll top and bottom rods.

### Gaps
- No primary museum or artisan source was retrieved for pigment recipes; Wikipedia and press accounts vary.

## 2. Traditional colours (hex values are approximations)

### Takeaway
No authoritative hex/Pantone standard for these colours was found; the values below are designer approximations of the sourced pigment families and must be labelled as such.

### Cited Findings
- Dong Ho pigment families: bamboo-leaf black, gravel red, senna yellow, cajuput-leaf green, verdigris blue, eggshell/shell white. — [Wikipedia](https://en.wikipedia.org/wiki/Dong_Ho_painting)
- Natural pigments give slightly uneven, muted tones. — [Vietnam Tourism](https://www.vietnamtourism.com/en/what-is-dong-ho-painting-the-complete-guide-to-vietnam-s-traditional-folk-art) (from search summary)

### Inferences
Proposed palette (all hex APPROXIMATE, chosen by the researcher, not measured from artefacts):

| Role | Name | Hex (approx.) |
|---|---|---|
| Background | giay diep (shell paper) | #F2E6C9 |
| Light text on dark | trang diep | #FFF6E0 |
| Text / outline | den than la tre | #2B1D16 |
| Primary | do son | #9E2B20 |
| Highlight / focus | vang hoe | #E0A526 |
| Success | xanh la (cajuput) | #2F5D50 |
| Info / links | xanh cham | #27496D |
| Accent (Hang Trong) | hong | #D9798B |
| Lacquer ground | den son mai | #1C1412 |
| Gold leaf | vang thep | #D4A63A |

WCAG contrast ratios computed for these values: text #2B1D16 on paper 13.1:1; red on paper 6.0; #FFF6E0 on red 6.9; paper on lacquer 14.6; gold on lacquer 8.0; green on paper 6.0; indigo on paper 7.5; dark text on yellow 7.4; dark text on pink 5.5; #FFF6E0 on green 7.0. **Gold on paper is only 1.8:1: never use it for text or essential icons there.**
- Do not signal right/wrong by red/green alone (colour-blind children); add icon and text.

### Gaps
- No reliable published hex table for Vietnamese traditional colours.

## 3. Border/divider motifs, and what to avoid

### Takeaway
Safe all-period UI ornaments are key-fret (hoi van), water waves (thuy ba), clouds and lotus petals; Dong Son drum rings/Lac birds and dynasty dragons are period-specific and should be tied to the matching episodes.

### Cited Findings
- Hoi van (key fret) is used as a ground, border and framing pattern, sometimes varied into cloud/water forms; thuy ba (layered waves) and swirl clouds are common traditional ornaments. — [laocovat: thuy ba](https://laocovat.com/hoa-van-thuy-ba-khi-song-nuoc-tro-thanh-bieu-tuong.htm), [La'Artisan](https://laartisangift.com/posts/vi-sao-nguoi-viet-xua-chuong-hoa-van-may-song-nuoc-co-cay-triet-ly-a-dong-va-tu-duy-song-thuan-theo-thien-nhien) (commercial blogs, medium-low reliability)
- Dong Son drum faces have a central many-pointed star surrounded by concentric bands of dots, tangent circles, sawtooth and broken-S patterns; the Lac bird is the most frequent figure. — [Luoc su toc Viet](https://luocsutocviet.com/2021/12/12/580-khao-cuu-ve-trong-dong-va-hoa-van-trong-dong-dong-son/)
- Dragons differ by dynasty: Ly = small head, slender smooth scaleless coils, no horns or ears; Tran = larger head, horns and ears, scaled back, sturdier legs; early Le = fierce, large head, branched horns, large scales, five claws; Nguyen = large head, backswept antler-like horns, bulging eyes, lion-like nose, bared fangs. — [Mekong ASEAN](https://mekongasean.vn/hinh-tuong-rong-trong-cac-thoi-ky-lich-su-cua-viet-nam-27728.html) (press article)
- Five-clawed dragons are associated with the ruler, four-clawed with officials; sources tie the strict rule mainly to Le/Nguyen times under Chinese influence. — [Vietnamarch](https://vietnamarch.com.vn/su-dung-rong-4-mong-va-rong-5-mong-khi-nao-p15777/)
- A Vietnamese history card-game project was criticised on Shark Tank for character designs that looked Chinese/Japanese. — [Zing](https://lifestyle.zingnews.vn/start-up-shark-tank-bi-nem-da-vi-tao-hinh-nhan-vat-lich-su-goi-duc-post973653.html)
- Tran Quang Duc's "Ngan nam ao mu" covers Vietnamese court and common dress from 1009 to 1945 and is the obvious reference for costume checks. — [RFA Vietnamese](https://www.rfa.org/vietnamese/news/programs/LiteratureAndArts/thousand-years-vn-ancient-dresses-ml-11082013150518.html)

### Inferences
- Divider set: (a) hoi van strip for panel borders, (b) thuy ba for bottom edges and river-battle episodes, (c) cloud corners, (d) lotus-petal row under headings, (e) drum star as loading spinner/medal and Lac-bird row for ancient-era episodes.
- Avoid: Chinese or Japanese stock "oriental" assets (Qing-style dragons and cloud collars, Chinese lanterns, paper-cut knots, torii, seigaiha used as a substitute for thuy ba without checking, samurai-style armour); random Chinese characters as decoration (any Han/Nom text needs expert checking); Nguyen-style dragons in Ly/Tran episodes; five-clawed dragons on non-royal people or ordinary buttons; Dong Son motifs as generic decoration for much later periods; imperial/folk ornament on 20th-century episodes (1930-31, 1954, 1954-73), where a plain paper/poster frame is safer.
- Treat worship imagery (Ngu Ho, Duc Thanh Tran altar prints, Buddha images) as not suitable for clickable buttons or enemy/failure states.

### Gaps
- No museum or academic source retrieved comparing motifs by period; have a historian check dynasty-specific art. Lac-dynasty/Mac dragons not covered.

## 4. Games and apps using Vietnamese or East Asian folk-art UI

### Takeaway
One directly comparable Vietnamese title was found (Ten Thousand Victories, Dong Ho style), with no independent reception; established East Asian/Asian examples are praised for art direction more than for UI.

### Cited Findings
- Ten Thousand Victories: solo-developer strategy game on medieval Vietnam in a Dong Ho-inspired style, English and Vietnamese, free browser demo, full version on App Store/Google Play. The announcement thread had no player reviews. — [itch.io announcement](https://itch.io/t/7159044/ten-thousand-victories-medieval-vietnam-dong-ho-art-style-now-launch-the-demo-in-browser)
- "DONG HO - Journey to the root" is an adventure game inspired by Vietnamese folk paintings by itch.io developer nhubui; no UI or reception details. — [itch.io](https://nhubui.itch.io/)
- Okami simulates sumi-e ink-wash painting and draws on woodblock prints. — [Vice](https://www.vice.com/en/article/on-okami-at-ten-years-old-the-quintessential-ageless-video-game-915-clover-capcom-amaterasu/)
- Nine Sols is praised for hand-drawn art rooted in Chinese aesthetics; one review calls its UI clean and stylish. — [Metacritic reviews](https://www.metacritic.com/game/nine-sols/), [Progress Bar](https://progressbar.com.au/reviews/nine-sols-review/) (search summary)
- Raji: An Ancient Epic (South Asian, not East Asian) uses Pahari painting style and shadow-puppet cutscenes with a deliberately minimal UI. — [Hinduism Today](https://www.hinduismtoday.com/magazine/oct-nov-dec-2021/raji-an-ancient-epic-takes-the-gaming-world-by-storm), [Unreal Engine interview](https://unrealengine.com/en-US/developer-interviews/raji-an-ancient-epic-represents-one-of-this-year-s-biggest-underdog-stories); UI screenshots at [Game UI Database](https://www.gameuidatabase.com/gameData.php?id=1680)
- Hoa (Vietnamese, Skrollcat) won Webby Awards for art direction (2022); its hand-painted look is compared to Ghibli, not folk art. — [Saigoneer](https://saigoneer.com/saigon-technology/21052-vietnamese-game-hoa-nominated-for-best-art-direction,-music-in-2022-webby-awards), [VnExpress](https://e.vnexpress.net/news/arts/vietnamese-ghibli-inspired-game-nominated-at-oscars-of-the-internet-4450885.html)

### Inferences
- Common lesson: put the folk style in art, frames and transitions; keep menus and HUD sparse.

### Gaps
- No well-reviewed children's app with a Vietnamese folk-art UI was found; no Korean minhwa or Chinese nianhua game example was retrieved.

## 5. Fonts (Google Fonts, OFL, Vietnamese)

### Takeaway
Recommended pairing: **Phudu** (or **Protest Riot** for a rougher cut-block feel) for large titles, **Be Vietnam Pro** for body text; **Andika** for early readers.

### Cited Findings
Each family below has `license: "OFL"` and a `vietnamese` entry under `subsets` in its METADATA.pb in google/fonts (read 2026-12-08). Metadata URL pattern: `https://github.com/google/fonts/blob/main/ofl/<folder>/METADATA.pb`. All download URLs below returned HTTP 200 on the same date.

Display / titles:
| Family | Download URL (TTF) | Metadata |
|---|---|---|
| Phudu (variable weight) | https://github.com/google/fonts/raw/main/ofl/phudu/Phudu%5Bwght%5D.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/phudu/METADATA.pb) |
| Protest Riot | https://github.com/google/fonts/raw/main/ofl/protestriot/ProtestRiot-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/protestriot/METADATA.pb) |
| Protest Revolution | https://github.com/google/fonts/raw/main/ofl/protestrevolution/ProtestRevolution-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/protestrevolution/METADATA.pb) |
| Protest Guerrilla | https://github.com/google/fonts/raw/main/ofl/protestguerrilla/ProtestGuerrilla-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/protestguerrilla/METADATA.pb) |
| Protest Strike | https://github.com/google/fonts/raw/main/ofl/proteststrike/ProtestStrike-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/proteststrike/METADATA.pb) |
| Charm (Bold) | https://github.com/google/fonts/raw/main/ofl/charm/Charm-Bold.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/charm/METADATA.pb) |
| Charmonman (Bold) | https://github.com/google/fonts/raw/main/ofl/charmonman/Charmonman-Bold.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/charmonman/METADATA.pb) |
| Alfa Slab One | https://github.com/google/fonts/raw/main/ofl/alfaslabone/AlfaSlabOne-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/alfaslabone/METADATA.pb) |

Body / UI:
| Family | Download URL (TTF) | Metadata |
|---|---|---|
| Be Vietnam Pro Regular | https://github.com/google/fonts/raw/main/ofl/bevietnampro/BeVietnamPro-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/bevietnampro/METADATA.pb) |
| Be Vietnam Pro SemiBold | https://github.com/google/fonts/raw/main/ofl/bevietnampro/BeVietnamPro-SemiBold.ttf | same |
| Be Vietnam Pro Bold | https://github.com/google/fonts/raw/main/ofl/bevietnampro/BeVietnamPro-Bold.ttf | same |
| Andika Regular | https://github.com/google/fonts/raw/main/ofl/andika/Andika-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/andika/METADATA.pb) |
| Andika Bold | https://github.com/google/fonts/raw/main/ofl/andika/Andika-Bold.ttf | same |
| Lexend (variable) | https://github.com/google/fonts/raw/main/ofl/lexend/Lexend%5Bwght%5D.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/lexend/METADATA.pb) |
| Nunito (variable) | https://github.com/google/fonts/raw/main/ofl/nunito/Nunito%5Bwght%5D.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/nunito/METADATA.pb) |
| Baloo 2 (variable) | https://github.com/google/fonts/raw/main/ofl/baloo2/Baloo2%5Bwght%5D.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/baloo2/METADATA.pb) |
| Patrick Hand (handwritten notes) | https://github.com/google/fonts/raw/main/ofl/patrickhand/PatrickHand-Regular.ttf | [METADATA](https://github.com/google/fonts/blob/main/ofl/patrickhand/METADATA.pb) |

- **Atkinson Hyperlegible Next has no `vietnamese` subset** (only latin, latin-ext): do not use it despite its legibility reputation. — [METADATA](https://github.com/google/fonts/blob/main/ofl/atkinsonhyperlegiblenext/METADATA.pb)
- Be Vietnam Pro is credited to Vietnamese designers (Lam Bao, Tony Le, Viet Anh Nguyen). — [METADATA](https://github.com/google/fonts/blob/main/ofl/bevietnampro/METADATA.pb)

### Inferences
(Character judgements are from the researcher's prior knowledge of the typefaces; no specimens were rendered in this research.)
- Phudu: heavy condensed signboard/poster feel, good for long Vietnamese episode titles. Protest Riot/Guerrilla/Strike/Revolution: rough, hand-cut or marker protest-poster feel; they suit battle banners and 20th-century episodes. Charm/Charmonman: calligraphic pen script (Thai-designed Latin), for short ceremonial words only, not instructions. Alfa Slab One: heavy slab for numerals and scores. None of these is a true Vietnamese woodblock or thu phap face.
- Body: Be Vietnam Pro 18 px minimum at 1080p reference (larger on phones), line height 1.45-1.6 so stacked diacritics do not collide; avoid all-caps paragraphs and display fonts below about 32 px.
- Before adoption, render a test string in each font and size in the engine, e.g. "Ngô Quyền đánh tan quân Nam Hán; Lý Thường Kiệt; Trần Hưng Đạo; ẲẴẶ ỂỄỆ ỔỖỘ ỮỰỴỸ", and check line clipping of capital letters with two marks.
- Variable TTFs may default to the Regular or lightest instance in a game engine; set the weight axis explicitly, or use static files (Be Vietnam Pro has them).
- Ship each font's OFL.txt (same folder in google/fonts) with the game.

### Gaps
- Vietnamese coverage was verified from metadata subsets, not glyph-by-glyph or visually.
- No study comparing legibility of these fonts for Vietnamese-reading children was searched or found.
