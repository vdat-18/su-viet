# Viet Nam and the world, 1945-2025 (route vn_world)

AI draft from public sources, needs a teacher's review. Researched 2026-12 with web searches and page fetches; every entry below lists the sources used in `src/data/vn_world.json`. Dates that sources give differently are kept in the entry's `note` and shown on the card.

Labels: true = date and facts agree across sources; note = verified, but a date or reading differs between sources or is an interpretation (the note says which).

Dropped for lack of two checked sources: the 1950 recognitions by China and the USSR, the 1946 Preliminary Convention, the exact day of joining Comecon (only the month is kept), the ASEAN chair years (2010, 2020), the 2013 Vietnam-US Comprehensive Partnership as a separate card (mentioned only inside the 2023 card, from the White House statement), Vietnam's membership of BRICS as a partner (not researched).

Neutral-tone rules used: no judgement of policies; positions are attributed (for example the reasons the US gave for its 1976 veto; the interpretation that the Cambodia settlement enabled normalisation is labelled as scholars' view; the human rights council and cybercrime cards state that views differ).

Links to game data: `episode` is an id in src/data/episodes/index.json; `person` is an id in src/data/people.json. Both are checked by tests/vn_world_tests.gd.

## Events

### Tuyên ngôn độc lập (independence_1945, period p1, label true)
- Date: 2/9/1945
- Sources: History.com: Vietnam independence proclaimed; Nhân Dân (en.nhandan.vn): Declaration of Independence, 2 Sep 1945; Wikipedia: Declaration of independence of the Democratic Republic of Vietnam

### Hiệp định Genève (geneva_1954, period p1, label note)
- Date: 21/7/1954
- Sources: Office of the Historian, FRUS 1952-1954 vol. XVI: The Geneva Conference on Indochina, May 8-July 21, 1954; Encyclopedia.com: Geneva Accords of 1954; Lumen Learning (SUNY World History): The Geneva Agreements
- Disagreements / caveats: Ngày ký các văn bản được ghi 20 hoặc 21/7; 21/7 là ngày kết thúc hội nghị. Quốc gia Việt Nam không ký và Hoa Kỳ chỉ ghi nhận các hiệp định; các bên giải thích khác nhau về việc tổng tuyển cử 1956 không diễn ra.

### Hiệp định Paris (paris_1973, period p2, label note)
- Date: 27/1/1973
- Sources: Office of the Historian, FRUS 1969-1976 vol. IX/XLII: editorial note on the signing, 27 Jan 1973; US National Archives: Episode 11, Paris Peace Accords; Wikipedia: Paris Peace Accords
- Disagreements / caveats: Các nguồn nêu thời điểm bắt đầu ngừng bắn khác nhau (24 giờ GMT ngày 27/1 hoặc ngày 28/1 theo giờ địa phương).

### Nước Cộng hòa Xã hội Chủ nghĩa Việt Nam (srv_1976, period p3, label true)
- Date: 2/7/1976
- Sources: EBSCO Research Starters: North and South Vietnam are reunited (2 Jul 1976); bpb.de: Seit 40 Jahren ist Vietnam wieder vereint; Office of the Historian, FRUS 1969-1976 vol. E-14 part 1: telegram of 16 Nov 1976 from the US Mission to the UN

### Việt Nam gia nhập Liên Hợp Quốc (un_1977, period p3, label true)
- Date: 20/9/1977
- Sources: UN Digital Library: A/RES/32/2, Admission of the Socialist Republic of Viet Nam to membership in the United Nations; UN Digital Library: S/RES/413 (1977); UN Treaty Series vol. 1102 (Viet Nam declaration of acceptance, in force 20 Sep 1977)

### Gia nhập Hội đồng Tương trợ Kinh tế (comecon_1978, period p3, label note)
- Date: tháng 6/1978
- Sources: Library of Congress Country Studies (countrystudies.us): Vietnam, The Soviet Union; Wikipedia: Foreign trade of Vietnam / Comecon
- Disagreements / caveats: Thẻ chỉ dựa trên nguồn thứ cấp; không mở được tài liệu gốc (Slovak archive PDF không đọc được văn bản; UN A/33/362 và Papers Past trả 403). Ngày 28/6/1978 chỉ có một nguồn nên chỉ ghi tháng. Search 2026: CIA cable 27/6/1978 xác nhận họp thượng đỉnh Comecon ở Bucharest nhưng không nhắc Việt Nam.

### Đại hội VI và Đổi mới (doimoi_1986, period p3, label note)
- Date: 15–18/12/1986
- Sources: Nhân Dân (en.nhandan.vn): Sixth Party Congress ushers in historic Doi Moi reform; VietnamPlus: Communist Party leads Vietnam in Doi Moi process; Wikipedia: 6th National Congress of the Communist Party of Vietnam
- Disagreements / caveats: Một số cải cách đã được thử nghiệm từ đầu thập niên 1980; năm 1986 là mốc chính thức của đường lối.

### Hội nghị Paris về Campuchia (cambodia_1991, period p4, label note)
- Date: 23/10/1991
- Sources: Wikipedia: 1991 Paris Peace Agreements; UN Digital Library: Paris Conference on Cambodia, Final Act and agreements, 23 Oct 1991; American Journal of International Law: The Cambodia Settlement Agreements
- Disagreements / caveats: Mối liên hệ giữa giải pháp Campuchia và bình thường hóa quan hệ là nhận định của các nhà nghiên cứu, không phải văn bản của hiệp định.

### Bình thường hóa quan hệ Việt Nam – Trung Quốc (china_1991, period p4, label note)
- Date: 5–10/11/1991
- Sources: Cambridge University Press: China and Vietnam, general overview (joint communique of 10 Nov 1991); Christian Science Monitor, 5 Nov 1991: China, Vietnam embark on full, normal relations; Deseret News, 5 Nov 1991: Vietnam and China resume ties
- Disagreements / caveats: Một chronology ghi chuyến thăm là 5–9/11; thông cáo chung ghi ngày 10/11.

### Liên Xô giải thể, Chiến tranh Lạnh kết thúc (ussr_1991, period p4, label note)
- Date: 26/12/1991
- Sources: Teaching American History: The Collapse of the Soviet Union in December 1991; EBSCO Research Starters: Gorbachev resigns and Soviet Union dissolves; Lumen Learning (SUNY World History): Dissolution of the USSR
- Disagreements / caveats: Các sử gia còn thảo luận về thời điểm chính xác Chiến tranh Lạnh kết thúc (1989–1991).

### Bình thường hóa quan hệ Việt Nam – Hoa Kỳ (us_1995, period p4, label note)
- Date: 11/7/1995
- Sources: Public Papers of the Presidents: William J. Clinton 1995, Book II (govinfo.gov), remarks on normalisation of relations with Vietnam; Clinton White House archive: Remarks on normalization of relations with Vietnam, 11 Jul 1995; Tuổi Trẻ News: Vietnam marks 30 years of diplomatic ties with US
- Disagreements / caveats: Lời tuyên bố được đưa ra tối 11/7 giờ Washington, tức ngày 12/7 ở Việt Nam. Một số hội cựu chiến binh và gia đình quân nhân mất tích không ủng hộ quyết định này.

### Việt Nam gia nhập ASEAN (asean_1995, period p4, label note)
- Date: 28/7/1995
- Sources: ASEAN: Viet Nam member state page (commencement 28 Jul 1995); Centre for International Law, NUS: Declaration on the Admission of Viet Nam into ASEAN, 28 Jul 1995; VietnamPlus: Vietnam becomes ASEAN's 7th member
- Disagreements / caveats: Một số bài báo ghi lễ ký ngày 29/7; văn kiện kết nạp và ASEAN ghi 28/7.

### Thượng đỉnh Á – Âu (ASEM) đầu tiên (asem_1996, period p4, label true)
- Date: 1–2/3/1996
- Sources: EEAS: Asia-Europe Meeting (ASEM); Ministry of Foreign Affairs of Japan: Chairman's Statement of the Asia-Europe Meeting, Bangkok; CORDIS (European Commission): First Asia-Europe Meeting

### Việt Nam gia nhập APEC (apec_1998, period p4, label note)
- Date: 14/11/1998
- Sources: APEC Secretariat: 1998 Report of the Executive Director to the 10th APEC Ministerial Meeting; VietnamNet: Vietnam marks 20 years of APEC membership; VietnamPlus: Vietnam leaves strong imprints on APEC cooperation
- Disagreements / caveats: Các nguồn ghi ngày 14 hoặc 15/11/1998; ngày 14/11 được nhiều nguồn Việt Nam dùng nhất.

### Hiệp định Thương mại song phương Việt Nam – Hoa Kỳ (bta_2000, period p4, label true)
- Date: 13/7/2000
- Sources: Congressional Research Service: RL30416, The Vietnam-U.S. Bilateral Trade Agreement; Clinton White House archive: Fact sheet on Vietnam Bilateral Trade Agreement, 13 Jul 2000; WIPO Lex: Agreement between the US and Viet Nam on trade relations

### Việt Nam gia nhập WTO (wto_2007, period p5, label note)
- Date: 11/1/2007
- Sources: WTO: 2006 press release 455, Viet Nam accession approved; WTO: Accessions, Viet Nam (information about the organization); Harvard International Law Journal: Vietnam to become 150th member of the WTO
- Disagreements / caveats: Có hai mốc ngày: 7/11/2006 (thông qua) và 11/1/2007 (có hiệu lực, thành viên chính thức). Một số báo Việt Nam nhắc cả hai.

### Ủy viên không thường trực Hội đồng Bảo an lần thứ nhất (unsc_2008, period p5, label true)
- Date: 2008–2009 (bầu 16/10/2007)
- Sources: UN Press: GA/10637, General Assembly elects Burkina Faso, Costa Rica, Croatia, Libya, Viet Nam to two-year terms; UN General Assembly 62nd session: Elections and appointments (plenary record A/62/PV.26); Security Council Report: Security Council Elections 2007

### Hiệp định CPTPP có hiệu lực với Việt Nam (cptpp_2019, period p5, label true)
- Date: 14/1/2019
- Sources: Global Affairs Canada: CPTPP timeline of negotiations; New Zealand MFAT: Comprehensive and Progressive Agreement for Trans-Pacific Partnership; Australian Border Force: CPTPP

### Hiệp định EVFTA có hiệu lực (evfta_2020, period p5, label true)
- Date: 1/8/2020 (ký 30/6/2019)
- Sources: European Commission, DG Trade: EU-Viet Nam agreement; EEAS: EU-Viet Nam Free Trade Agreement and Investment Protection Agreement; VTV: EVFTA coming into force, a new landmark in Vietnam-EU relations

### Ủy viên không thường trực Hội đồng Bảo an lần thứ hai (unsc_2020, period p5, label true)
- Date: 2020–2021 (bầu 7/6/2019)
- Sources: UN Press: General Assembly elects five non-permanent members, 7 Jun 2019 (GA/12152); VnExpress: Vietnam elected non-permanent UN Security Council member for 2020-2021 term; Ministry of Foreign Affairs of Viet Nam: Vietnam wins election to UNSC

### Hiệp định RCEP có hiệu lực với Việt Nam (rcep_2022, period p5, label true)
- Date: 1/1/2022 (ký 15/11/2020)
- Sources: ASEAN Secretariat: RCEP Agreement enters into force; Singapore Ministry of Trade and Industry: RCEP; ASEAN Secretariat: ASEAN hits historic milestone with signing of RCEP

### Thành viên Hội đồng Nhân quyền Liên Hợp Quốc (unhrc_2023, period p5, label note)
- Date: 2023–2025 (bầu 11/10/2022)
- Sources: VnExpress: Vietnam wins seat on UN Human Rights Council; The Star (Malaysia): Vietnam elected member of UN Human Rights Council for 2023-2025; Ministry of Foreign Affairs of Viet Nam: press briefing, 12 Oct 2022
- Disagreements / caveats: Ứng dụng chỉ ghi nhận việc bầu cử. Đánh giá thực tế nhân quyền ở các nước thành viên là chủ đề mà các bên có quan điểm khác nhau.

### Đối tác chiến lược toàn diện Việt Nam – Hoa Kỳ (us_csp_2023, period p5, label note)
- Date: 10/9/2023
- Sources: White House (Biden archive): Fact sheet announcing the US-Vietnam Comprehensive Strategic Partnership, 10 Sep 2023; White House (Biden archive): Joint leaders' statement, 11 Sep 2023; Vietnam Government portal (baochinhphu.vn): Joint leaders' statement on elevating ties
- Disagreements / caveats: Giới quan sát có nhận định khác nhau về ý nghĩa chiến lược; Việt Nam nhấn mạnh chính sách đối ngoại độc lập, đa phương hóa, đa dạng hóa.

### Lễ mở ký Công ước Liên Hợp Quốc về chống tội phạm mạng tại Hà Nội (cyber_2025, period p5, label note)
- Date: 25–26/10/2025
- Sources: UN Information Service Vienna: press release on the opening for signature in Hanoi, Oct 2025; The Star (Malaysia): Vietnam hosts signing ceremony for UN Convention against Cybercrime; UNODC-KOSTAT Centre of Excellence: CoE at the Signing Ceremony in Hanoi (25-27 Oct 2025); Help Net Security: 72 states sign (27 Oct 2025); UN News 1166182 (interim figure 65)
- Disagreements / caveats: Liên Hợp Quốc ghi 71 quốc gia cùng EU ký tại lễ; Việt Nam và UNODC ghi tổng 72; các con số thấp hơn (63, 65) là số tạm tính trong ngày. Bài baochinhphu.vn trước lễ đã bị bỏ khỏi nguồn vì không nêu số nước ký. Một số tổ chức nhân quyền và doanh nghiệp công nghệ nêu lo ngại về quyền riêng tư; nhiều nước ủng hộ công ước.

## Organisations and agreements (quiz 'Which organisation?')

### Liên Hợp Quốc (un)
- Sources: UN Digital Library: A/RES/32/2; UN Digital Library: S/RES/413 (1977)

### Hội đồng Bảo an Liên Hợp Quốc (unsc)
- Sources: UN Press: GA/10637 (16 Oct 2007); UN Press: GA/12152 (7 Jun 2019)

### Hội đồng Nhân quyền Liên Hợp Quốc (unhrc)
- Sources: VnExpress: Vietnam wins seat on UN Human Rights Council; The Star (Malaysia): Vietnam elected member of UN Human Rights Council for 2023-2025

### Hội đồng Tương trợ Kinh tế (SEV, Comecon) (comecon)
- Sources: Library of Congress Country Studies: Vietnam, The Soviet Union; Wikipedia: Comecon

### Hiệp hội các quốc gia Đông Nam Á (ASEAN) (asean)
- Sources: ASEAN: The Founding of ASEAN; Centre for International Law, NUS: Declaration on the Admission of Viet Nam into ASEAN

### Diễn đàn Hợp tác Á – Âu (ASEM) (asem)
- Sources: EEAS: Asia-Europe Meeting (ASEM); Ministry of Foreign Affairs of Japan: ASEM history

### Diễn đàn Hợp tác Kinh tế châu Á – Thái Bình Dương (APEC) (apec)
- Sources: APEC Secretariat: 1998 Executive Director report; VietnamNet: Vietnam marks 20 years of APEC membership

### Tổ chức Thương mại Thế giới (WTO) (wto)
- Sources: WTO: Who we are; WTO: Viet Nam accession (a1_vietnam)

### Hiệp định Đối tác Toàn diện và Tiến bộ xuyên Thái Bình Dương (CPTPP) (cptpp)
- Sources: Global Affairs Canada: CPTPP timeline; New Zealand MFAT: CPTPP

### Hiệp định Thương mại tự do Việt Nam – EU (EVFTA) (evfta)
- Sources: European Commission, DG Trade: EU-Viet Nam agreement; EEAS: EU-Viet Nam Free Trade Agreement

### Hiệp định Đối tác Kinh tế Toàn diện Khu vực (RCEP) (rcep)
- Sources: ASEAN Secretariat: RCEP Agreement enters into force; Singapore MTI: RCEP

## Terms (flashcards)

### ASEAN (asean)
- Sources: ASEAN: The Founding of ASEAN; EBSCO Research Starters: Association of Southeast Asian Nations formed

### WTO (wto)
- Sources: WTO: Who we are; WTO: Viet Nam accession (a1_vietnam)

### APEC (apec)
- Sources: Office of the Historian: Asia Pacific Economic Cooperation (APEC), 1989; APEC: Frequently asked questions

### Liên Hợp Quốc (un)
- Sources: UN Digital Library: A/RES/32/2; UN Digital Library: S/RES/413 (1977)

### Hội đồng Bảo an (unsc)
- Sources: UN: Security Council, permanent and non-permanent members; UN Charter, Chapter V (Articles 23-32)

### Ủy viên không thường trực (nonperm)
- Sources: UN Charter, Chapter V (Articles 23-32); UN General Assembly: elections of non-permanent members of the Security Council

### Hiệp định (điều ước quốc tế) (treaty)
- Sources: Vienna Convention on the Law of Treaties 1969, Article 2(1)(a); WIPO Lex glossary: treaty

### Hiệp định thương mại tự do (fta)
- Sources: WTO: Regional trade agreements, scope; European Commission, DG Trade: EU-Viet Nam agreement

### Bình thường hóa quan hệ (normal)
- Sources: Public Papers of the Presidents: Clinton 1995, Book II, normalisation remarks; History.com: US establishes diplomatic relations with Vietnam

### Đổi mới (doimoi)
- Sources: Nhân Dân: Sixth Party Congress ushers in historic Doi Moi reform; VietnamPlus: Communist Party leads Vietnam in Doi Moi process

### Chiến tranh Lạnh (coldwar)
- Sources: Teaching American History: The Collapse of the Soviet Union in December 1991; Lumen Learning (SUNY World History): Dissolution of the USSR

### Hiệp định Genève 1954 (geneva)
- Sources: Office of the Historian, FRUS 1952-1954 vol. XVI; Encyclopedia.com: Geneva Accords of 1954

### Hiệp định Paris 1973 (paris)
- Sources: Office of the Historian, FRUS 1969-1976: editorial note on the signing; US National Archives: Episode 11, Paris Peace Accords

### CPTPP (cptpp)
- Sources: Global Affairs Canada: CPTPP timeline; New Zealand MFAT: CPTPP

### EVFTA (evfta)
- Sources: European Commission, DG Trade: EU-Viet Nam agreement; EEAS: EU-Viet Nam Free Trade Agreement

### Comecon (SEV) (comecon)
- Sources: Library of Congress Country Studies: Vietnam, The Soviet Union; Wikipedia: Comecon

### Đối tác chiến lược toàn diện (csp)
- Sources: White House (Biden archive): Joint leaders' statement, 11 Sep 2023; Vietnam Government portal (baochinhphu.vn): Joint leaders' statement

### ASEM (asem)
- Sources: EEAS: Asia-Europe Meeting (ASEM); CORDIS (European Commission): First Asia-Europe Meeting

## Honest limits
- Pages fetched in full: EC DG Trade EU-Viet Nam page, WTO 'Who we are' page, WTO RTA scope page. For the other sources the facts were confirmed through search-result summaries that quoted those pages (UN Digital Library, UN press releases, ASEAN, APEC, WTO press release, Clinton public papers, CRS, Global Affairs Canada, ASEAN Secretariat, White House archive, Vietnamese government and news portals); a teacher should open the originals.
- Several APEC, ASEM, Comecon, 1976 and cybercrime-signatory details come from two or three secondary or news sources rather than primary documents.


## Fix round (reviewer issues)
- CPTPP: Vietnam was the seventh party for which it entered into force (14 Jan 2019), not in the first group; text corrected.
- 1976 veto: added date 15 Nov 1976, vote 14-1, MIA reason, US dropped veto July 1977. Sources: FRUS 1969-76 vol E-14 pt1 d99 (history.state.gov/historicaldocuments/frus1969-76ve14p1/d99); UPI 18 Jul 1977 (upi.com/Archives/1977/07/18/US-drops-Vietnam-veto/5821531795293/).
- Comecon: remains secondary-sources-only, label note, month only.
