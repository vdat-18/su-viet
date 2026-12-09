# Research notes: "Hoi lang" (route `festival`, prefix `hl_`)

AI draft. Every culture card needs a teacher or someone from the community to check it. No origin dates are given on screen unless a source gave them. Game numbers are game-only.

## Choice of games
Five games chosen where at least two Vietnamese or international sources (read this round) agree on the basic rules and setting:
1. Keo co (tug of war), 2. Dap nieu (blindfold pot smashing), 3. Dua ghe ngo (Khmer boat race), 4. Tha dieu (kite flying, flute kites), 5. Nem con (con throwing: Tay, Thai, Muong, Hmong).
Not chosen: Nhay sap (bamboo dance) and Dau vat (wrestling): not verified from two sources in this round. Cultural attribution kept to the group named by the source.

## Sources read
- S1 UNESCO ICH, "Tugging rituals and games" (fetched). Four countries (Cambodia, Philippines, Republic of Korea, Viet Nam), inscribed 2015 (10.COM). Two teams, often in front of the village communal house or shrine after rites for protective deities; linked to agricultural cycle, togetherness. Said to be often non-competitive. The page did not name Vietnamese communities.
- S2 Vietnam Tourism "Tugging rituals and games - Intangible Cultural Heritage of Humanity" (seen in search summary only): names Huu Chap (Bac Ninh), Thach Ban (Long Bien, Ha Noi), Xuan Lai (Soc Son, Ha Noi), and Kinh, Tay, Giay communities; the Tay/Giay mixed-gender detail (women win in even years) comes from one source only: marked "needs local check" on the card.
- S3 luatminhkhue.vn "Thuyet minh ve quy tac, luat le tro choi dap nieu dat" (search summary): blindfold, stick about 50 cm, pot hung on a rope between two posts (about 5 m apart in one version), prize inside; piggyback variant; scoring varies by place.
- S4 Bao Dai Doan Ket "Am vang cua dat" (search summary): a village festival listing dap nieu with bat vit, cuop cau and keo co.
- S5 Vietnam Tourism (vietnam.travel/vi/node/213) and Nhan Dan special "Ve Soc Trang xem dua ghe Ngo" (search summary): Khmer Ngo boats, Ok Om Bok around the full moon of the 10th lunar month, boats about 30 m, carved with dragon/tiger/elephant/Krud, big race in Soc Trang. Origin not settled (several folk legends; one names Neang Chanh, not used).
- S6 Nhan Dan "Choi dieu sao o Song An" (Thai Binh: kite contest 22-28 of the 3rd lunar month, Sao Den festival), S7 Dai Doan Ket "Dua canh dieu Ba Duong Noi bay cao" (Ha Noi: contest on the 15th of the 3rd lunar month, legend of the deity Chau Tho): both from a search summary, not read in full. Headline claims of "oldest kite" / "1000-year-old" are NOT used. A claim that only Vietnam has kites with flutes was seen once and is NOT used.
- S8 VnExpress "Len Tay Bac xem hoi nem con" (fetched): names Mong (Hmong), Thai, Muong and Tay; says Thai, Muong and Tay share similar rules and describes Mong separately; spring game at Tet and village festivals, flat field, tall pole with a ring.
- S9 luatminhkhue.vn "Thuyet minh ve quy tac nem con" and VnExpress "Hoi Long Tong que toi" (search summaries): winner throws the con through the ring; con stuffed with rice, sesame, mustard, cotton seed; ring about 50 cm, red and yellow paper (one source); pole 9-15 m (one source) vs 20-30 m (another): game gives no figure; "Long Tong" is Tay for "going down to the field"; Tay see it as praying for harvest.
Many facts above came from search summaries rather than full reads: items marked "search summary" should be double-checked first.

## What the game does (not history)
- keo_co: beat-timed pulls. Pull on the beat (window +-3 ticks, +-5 in gentle mode) = 3 force; off the beat = slip, 12-tick wait (and -1 force, not in gentle mode); 8-tick wait after a good pull so one pull per beat at most. The rope has no real physics.
- dap_nieu: 2D walk, crowd shouts left / right / farther / closer / right here (text on screen, refreshed every 12 ticks, so it lags). Smash within a radius (4, gentle 6). Miss = 45-tick dizzy; 3 misses = out. Score 100 - 0.2 per tick - 10 per miss.
- dua_ghe: alternate left / right strokes on a drum beat (window +-4 ticks), speed gains with decay; same side repeats make the boat veer; minimum 8 ticks between strokes. One player steers one boat (real Ngo boats have a whole crew).
- tha_dieu: a wind band drifts up and down; reel out / in to keep the kite inside it; score = ticks inside; crash = 2 s relaunch.
- nem_con: two sweeping meters (power, angle). Hoop 10, rim 4, miss 0; six throws each. Pure timing game, not real throwing.

## Tests / autoplay numbers (tests/festival_tests.gd, 40 seeds per game, seats swapped)
Expert bot (AI skill 1.0) vs medium AI (0.7): wins 40/40 in all five games. Idle player never beats the medium AI nor the easy AI. A button-masher never beats the expert. Two expert bots tie in keo_co, nem_con, dap_nieu (same pot, same start). AI ladder easy < medium < hard <= expert in average score. Gentle mode: bigger windows and slower beats checked; expert still wins at least 70% (draws are possible when both are near perfect).

## Not done / unverified
- Never seen rendered (no window allowed). Layout checked only by headless smoke at 1280x720 and 844x390 and by reading the code.
- No audio files: only existing sfx names (swing, bad, crack, splash, hurt, good, click, horn, win, lose).
- Gamepad and touch paths coded but not tried on hardware.
