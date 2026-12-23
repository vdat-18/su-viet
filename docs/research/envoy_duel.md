# Envoy Duel ("Doi dap su than"): research notes (AI draft, needs teacher review)

Route id `envoy_duel`. Data: `src/data/envoy_duel.json`. All dialogue in the game is the game's own wording, not a transcript. Foreign courts are named by dynasty and treated with respect.

## Status of each scenario

| # | Scenario | Label in game | What is documented | What is traditional / unverified |
|---|----------|---------------|--------------------|----------------------------------|
| 1 | Nhu Nguyet 1077 | true | Song army (Quach Quy) held on the Nhu Nguyet; old chronicles record Ly Thuong Kiet proposing peace and the Song withdrawing | The poem "Nam quoc son ha" tied to the battle is traditional; author uncertain. The talks themselves are not transcribed |
| 2 | Ly mission 1078 | true | After 1077 relations resumed; Ly missions to the Song; border districts returned by about 1079 | Gift details (tame elephants) come from secondary web sources; the order and content of audiences are invented for play |
| 3 | Tran envoy to Yuan after 1288 | true (details to check) | Tran court kept diplomatic ties after the victories; chronicles mention gifts offered in place of the king attending | Exact dates, gift lists and the questions are the game's illustration |
| 4 | Mac Dinh Chi | anecdote | First place in 1304; envoy to the Yuan (c.1308) | The sun-and-moon couplet ("Nhat hoa, van yen..." / "Nguyet cung, tinh dan...") is an oral anecdote; wording differs by book. Not verified in the annals |
| 5 | Nguyen Trai letters 1426-27 | true | Letters collected in "Quan trung tu menh tap"; relief columns beaten late 1427 (Chi Lang); Dong Quan oath | Game lines are rewritten, not the original letters |
| 6 | Giang Van Minh c.1637 | anecdote | 1573-1638, envoy, died in Beijing 1638, honoured by the Le court (source: 19th century family genealogy, as quoted by English Wikipedia) | The couplet "Dong tru chi kim dai di luc" / "Dang Giang tu co huyet do hong" is an anecdote; the year 1637 and the claim that the couplet caused his death are unverified |
| 7 | Ngo Thi Nham 1789 | true (roles to check) | Tay Son sought peace after the 1789 victory; Ngo Thi Nham drafted much correspondence with the Qing; the Qianlong court accepted investiture of Nguyen Quang Binh | Specific letter wording invented |
| 8 | Phan Huy Ich 1790 | disputed | 1790 Tay Son mission for Qianlong's birthday; Phan Huy Ich in the missions of 1790-1792; poems "Tinh sa ky hanh" | Whether a stand-in headed the mission is disputed |

## Couplet card
Only structure that can be stated safely: equal length, matching word class, matching meaning (opposites). The Giang Van Minh pair is used as the worked example and is labelled an anecdote. Tonal patterns (bang/trac) were deliberately NOT taught because the Chinese-character readings could not be verified.

## Sources consulted
- Dai Viet su ky toan thu (Ly, Tran, Le so, Le trung hung sections), via secondary summaries.
- Wikipedia: Song-Dai Viet war; Mongol invasions of Vietnam; Giang Van Minh; Ngo Thi Nham; Phan Huy Ich.
- Vietnam Law Magazine, "Diplomatic struggle for land restoration under the Ly dynasty".
- Nguyen Duy Chinh and other studies of the 1790 Qing-Vietnam audiences (not read in full; to verify).
- This game's own `src/data/street_names.json` (Mac Dinh Chi, 1304).

## Items needing expert review
Scenario 3 (dates, the gift-in-place-of-king detail), scenario 6 (year and the couplet), scenario 7 (who drafted what), scenario 8 (the stand-in question), and the Mac Dinh Chi couplet wording.

## Game numbers (not history)
Face, prestige, +3/+1/0 prestige and 0/-1/-3 face per reply, +2 prestige for the key news source, and the easy mode are game rules only.

## Fact-check pass (history review)
- CORRECTED: the debrief said the Song returned border districts 'by 1079'. Ho Bach Thao (2018, dskbd.org) and Vietnam Law Magazine: the Ly asked in 1078; Toan thu records Quang Nguyen regained only in 1084; talks ran to about 1088.
- Giang Van Minh: appointed Dec 1637, reached Beijing 1638, couplet and death story come only from the 1849 Giang genealogy (en.wikipedia Giang Van Minh); kept as 'anecdote', no independent Ming/Le source found.
- Mac Dinh Chi: 1304 top scholar and 1308 mission to the Yuan are given in popular accounts; couplet is giai thoai (several baophapluat/vnreview retellings); kept labelled anecdote.
- Stand-in king 1790: story traces to Hoa Bang's popular book (Tien Phong article); Phan Huy Ich with Vu Huy Tan in the mission; kept 'disputed'. Removed the placeholder '(to verify)' sources.
