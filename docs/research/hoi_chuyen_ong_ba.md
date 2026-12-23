# Hoi chuyen ong ba (Ask an Elder) - research notes

Status: AI draft, "Ban nhap, can giao vien kiem tra". Route to register: `oral_history` (scene `src/ui/hoi_chuyen_ong_ba.gd`), hub key `ohi_btn`, title key `ohi_title`, group `family`. Strings prefix `ohi_`. Save keys: `ohi_save` (bool, default false), `ohi_data` (answers, only when saving is on), `ohi_stamps` (era ids). Privacy line: `pv_stored_5` on the privacy page.

## What it is
An interview with a real elder, not a quiz: the pupil picks one of three periods (1954-1975 war years; 1976-1989 subsidy years and the start of Doi Moi; own childhood from the 1990s), asks 6 open, gentle questions (school, Tet food, evenings and light, happiest day, a hard time, kept objects), ticks quick choices and may add a short note. Skip is on every question. After each question: one neutral "What historians say" card (6 per period) labelled documented / disputed / unverified, and a "Same or different?" tap that teaches memory as a source (strength and limits), with links to `source_types_lab` and `ask_the_source`. Output: a printable Family memory card (drawn with `share_card_logic`, saved/shared like the share card; quick choices only, never the free text) and an era stamp (`ohi_stamps`, shown on the home screen).

## Privacy design
- No question asks for a name, address or phone number; tests check the prompts and choices (vi + en) against a keyword list.
- Answers are kept in memory only unless the pupil turns on "Save my answers on this device". A note that looks like a phone number (a group of 7+ digits, or 9+ digits in one run joined by space, dot, dash or brackets unless every group is a 4-digit year), an email or a web address is refused; years and dates such as "Tet 1972, 1973 and 1975" or "12-03-1958" pass. 160 characters at most, enforced in the box with a counter.
- Nothing leaves the device unless the pupil taps Share. Saved answers can be deleted from the home screen.

## Facts used (all reused from existing research; nothing new was searched)
| Era | Fact (short) | Label | Where it came from |
|---|---|---|---|
| war | 17th parallel provisional line; 1956 elections not held | true | ep25b (Geneva 1954 sources) |
| war | Group 559, 19 May 1959; on foot then trucks; another source says Sept 1959 | true | ep25b |
| war | 18-29 Dec 1972 raids on Ha Noi and Hai Phong; Bach Mai hit 22 Dec; memorials | true | ep25b |
| war | Paris Agreement 27 Jan 1973, four parties; last US troops 29 Mar 1973; fighting did not fully stop | true | ep25b |
| war | Why the 1972 raids ended as they did: Vietnamese and US accounts differ | disputed | ep25b ("where sources differ") |
| war | Truong Son route built by soldiers, volunteers, civilians; length 17,000-20,000 km depends on counting | true | ep25b |
| subsidy | 2 July 1976 name of the country, capital Ha Noi | true | ep26b, today.json reunify_1976 |
| subsidy | Coupons, rice books, shortages, rice mixed with sweet potato or cassava | true | ep26b (bao cap row) |
| subsidy | Very high inflation in the mid-1980s; sources give very different figures (none quoted); one economic source says the 1985 reform failed | true (relabelled: a range of estimates is not a dispute among historians) | ep26b, ep27 |
| subsidy | Directive 100 (13 Jan 1981), Resolution 10 (5 Apr 1988); output rose "together with other changes" | true | ep26b, ep27 |
| subsidy | Sixth Party Congress Dec 1986 decided on renewal (the earlier "remembered differently" sentence was interpretation, not sourced, so it was removed) | true | ep26b, ep27 |
| subsidy | When exactly the coupon system ended | unverified | ep27 ("searched but NOT verified") |
| mine | 1989: enough food, over one million tonnes of rice exported (1.2 vs 1.4 million) | true | ep27 |
| mine | Foreign Investment Law, 29 Dec 1987 | true | ep27 |
| mine | ASEAN member 28 July 1995 | true | ep27 |
| mine | US embargo lifted 3 Feb 1994; relations normalised 1995 | true | ep26b, ep27 |
| mine | WTO member no. 150, 11 Jan 2007 | true | ep27 |
| mine | Everyday life from the 1990s (toys, school, Tet, light) | unverified | ep27 (daily-life details not verified) |

Each fact in `src/data/hoi_chuyen_ong_ba.json` carries a `source` string pointing to the URL or the research note it was taken from. The facts are context for the period, not answers to the question above them: a fact is not claimed to match what an elder says.

## Unverified / things a teacher must check
- Everything above was taken from the earlier research notes; the pages themselves were NOT re-opened in this pass. Five source strings name Wikipedia articles (Viet Nam, Bao cap, Khoan 100, Doi Moi, US embargo against Vietnam) by title as cited in ep26b/ep27, without a re-checked URL.
- The two "unverified" cards (end of the coupon system; daily life from the 1990s) are on purpose: they teach that a missing source is itself information. A teacher may supply a sourced replacement.
- No source on schools, Tet food or electricity in the war and subsidy years was read, so the prompts about them stay open questions and the matching cards carry only political-economic context. The quick choices (oil lamp, rice mixed with cassava, a moved classroom, and so on) are conversation starters from the pupils' own culture, NOT historical claims; the only supported one is the rice-with-cassava line, which matches the ep26b bao cap row.
- Sensitive topics deliberately left out: casualty numbers, boat people and re-education camps, the 1979 border wars, who "won". The neutral line "Many people on all sides suffered losses..." appears under every card.
- Wording of the hard-day prompt ("only if you want, skipping is fine") and the 7-digit / 9-digit rule for private numbers should be read by a teacher.
- Album: the album shows codex cards from episodes, so the stamp is kept in `ohi_stamps` and shown on this screen and on the card; the lead may wire it into `album.gd` or `badges.gd`.
- Tet-era note: the third era reuses the same six themes; its questions are worded to work for the pupil's own memory or a parent's.

## Review fixes (second pass)
- Cards are headed "Context from the same period" and are not claimed to answer the elder. The Same/Different question now asks whether the elder mentioned this or remembers something similar. In the "mine" era (1990-2025) the 1987 law and 1989 rice cards are prefixed "Shortly before the 1990s"; the rest (1994, 1995, 2007) are inside the period. No new 1990s everyday-life source was read, so the sixth card stays unverified.
- Pupils see a short `source_name`; the full URL and research-note path sit behind "Source details (for teachers)". The two cards backed only by Wikipedia (1976 country name, bao cap) carry `check: true` and show "A teacher should check this source"; a primary or academic source is still wanted for both. The 1985 reform claim cites one economic paper (ERIA), not re-read in this pass.
- Stamp needs 3 answered questions (was 1). "Prefers not to say" is exclusive and counts as skipped.
- Saved answers are written on every tick, on leaving the screen and on close/pause. If saving is off but old data exists, the home note says so.
- Not changed: a touch drag over the note box now scrolls the page because the box grows to fit its text; no separate scroll area was added.
