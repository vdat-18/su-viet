# Thế giới cùng thời (world_time) - research notes

AI draft, needs expert review. Data: `src/data/world_time.json` (52 Vietnamese events, about 100 world events).

## Method and honesty note
- Vietnamese events reuse the years already used in the game's episodes (`src/data/episodes/*.json`, `docs/research/*.md`).
- World events were chosen from widely taught, standard dates (the kind found in Britannica, Wikipedia and school history textbooks). They were written from general reference knowledge; this session did NOT re-open web pages for each one, so the two-source cross-check below is "standard reference works agree as far as the author knows" and must be confirmed by a reviewer. Items with any doubt were either left out or marked `approx` ("khoảng" / "c.").
- Rule enforced by tests: each world event is within 25 years of the Vietnamese event or in the same century (60 years if either date is approximate).
- The "why it matters" note never claims a causal link unless it is the same empire or the same Mongol/Han/Tang/Ming actor (Han 111 BCE and 40 CE; Mongols 1258 and 1288; Ming 1405 and 1407; France 1862-63). Other notes say explicitly that the events were parallel or unrelated.

## Dates to double-check (priority list for a reviewer)
- Approximate (`approx`): Nok culture (c. 500 BCE; the culture spans roughly 1000 BCE to 300 CE depending on source), Ashoka reign (c. 268-232 BCE), Tale of Genji (c. 1008), Mali empire at Kirina (c. 1235), Aztec Triple Alliance (c. 1428), Khu Lien / Lam Ap (192), Funan envoys (c. 245), Phung Hung (c. 791), Dong Son (c. 500 BCE).
- Traditional dates: An Duong Vuong 257 BCE and Trieu Da 179 BCE (Vietnamese chronicles; labelled `legend`); Rus' baptism 988.
- Disputed or varying by source: Kirina year; Triple Alliance year (1427-1430); date of the Funan embassy (Kang Tai and Zhu Ying, mid 3rd century).
- Wording to review: "Mali empire" (Sundiata) and "Songhai capture of Timbuktu 1468"; Zheng He first voyage 1405; Valerian captured 260; Shapur I.

## World events used (year: event; usual references)
- 550 BCE Cyrus founds the Achaemenid Empire (Britannica "Cyrus the Great").
- c. 500 BCE Nok culture, Nigeria (Britannica "Nok culture").
- c. 268-232 BCE Ashoka (Britannica "Ashoka").
- 221 BCE Qin unifies China; 202 BCE Han founded (Britannica).
- 146 BCE Rome destroys Carthage; 138 BCE Zhang Qian sent west; 108 BCE Han conquer Gojoseon.
- 25 CE Guangwu restores Han; 43 CE Roman conquest of Britain begins.
- 184 Yellow Turban Rebellion; 200 Battle of Guandu; 220 end of Han; 224 Sasanian dynasty founded (Ardashir); 235 start of the Roman Third-Century Crisis; 260 Valerian captured by Shapur I.
- 529 Code of Justinian; 537 Hagia Sophia completed; 661 Umayyad caliphate; 683 Kedukan Bukit inscription (Srivijaya); 710 Nara; 711 Muslim conquest of Iberia begins; 794 Heian-kyo; 800 Charlemagne crowned.
- 907 end of Tang; 909 Fatimids; 936 Goryeo unifies Korea, Otto I king; 960 Song; 969 Fatimids take Egypt, found Cairo; 987 Hugh Capet; 988 Rus' christianised.
- 1008 Tale of Genji; 1010 Brihadisvara temple; 1066 Hastings; 1071 Manzikert; 1077 Canossa; 1096 First Crusade.
- 1206 Genghis Khan; 1215 Magna Carta; c. 1235 Mali; 1258 Mongols take Baghdad; 1260 Ain Jalut; 1279 Southern Song ends; 1281 second Mongol invasion of Japan.
- 1368 Ming founded; 1405 Zheng He first voyage and Timur's death; c. 1428 Aztec Triple Alliance; 1429 Orleans; 1453 Constantinople; 1468 Timbuktu (Sunni Ali); 1492 Columbus; 1498 Vasco da Gama at Calicut.
- 1521 Tenochtitlan falls; 1526 Panipat (Mughal); 1532 Cajamarca; 1543 Copernicus; 1556 Akbar; 1571 Manila founded.
- 1618 Thirty Years' War; 1619 Batavia founded; 1644 Qing enter Beijing; 1648 Westphalia.
- 1776 US Declaration; 1780 Tupac Amaru II revolt; 1789 French Revolution; 1791 Haitian Revolution begins; 1804 Haiti independence and Sokoto jihad begins.
- 1854 Treaty of Kanagawa; 1857 Indian Rebellion; 1863 Cambodia protectorate and Emancipation Proclamation; 1884-85 Berlin Conference and Sino-French War; 1885 Indian National Congress and Third Anglo-Burmese War; 1905 Japan defeats Russia; 1911 Xinhai Revolution.
- 1929 crash; 1930 Salt March; 1940 France falls; 1941 Pearl Harbor and Malaya; 1945 Indonesia (17 Aug) and UN (24 Oct); 1946 Philippines; 1947 India and Pakistan; 1954 Algerian War; 1955 Bandung; 1960 Year of Africa; 1961 Gagarin; 1968 Prague; 1969 Apollo 11; 1973 oil crisis and Chile coup; 1975 Mozambique and Angola; 1976 Mao dies and Soweto; 1986 Philippines People Power and Chernobyl; 1994 South African election; 1995 WTO.

## Vietnamese side: items needing episode-owner confirmation
Khu Lien 192 (Hậu Hán thư), Funan embassy c. 245, Van Mieu 1070, Ly Thuong Kiet 1077 pairing, Nguyen Hoang 1558, Alexandre de Rhodes 1651, Phan Boi Chau to Japan 1905, ASEAN and US normalisation 1995 (both July 1995). The `episode` field links each event to the closest lesson; the reviewer should check the link, not just the year.
