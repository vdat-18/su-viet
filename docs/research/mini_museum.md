# My Little Museum (route mini_museum, key prefix mmu_)

No new historical facts. Exhibits are the existing card illustrations of the episodes in src/data/episodes (titles and
year text are read from those files at run time). AI draft, "Bản nháp, cần giáo viên kiểm tra"; the episodes themselves keep their own labels.

Room rule (src/core/mini_museum.gd, derived from the episode order in episodes/index.json, no facts added):
- Room 1: ep00 to ep08 (prehistory, Hồng Bàng legend, Âu Lạc, Nam Việt, Hai Bà Trưng, Champa, Phù Nam, Bà Triệu, Vạn Xuân, Mai Hắc Đế, Họ Khúc 905).
- Room 2: ep10 to ep19c (931 onward: Bạch Đằng 938, Đinh, Lê, Lý, Trần, Hồ, Lam Sơn, Hồng Đức, Trịnh-Nguyễn, Nam tiến to 1757).
- Room 3: ep20 and later (Tây Sơn 1771 to Đổi Mới).
Boundary cases: ep04b Champa (192-1471) and ep04c Phù Nam span a room boundary, so they are excluded from the exhibit shortlist (SPANNING_EPISODES); ep22 and ep23 start in 1802/1858/1885 (Room 3).
Sources: the game's own episode data only; confidence: high that the order is chronological by episode start (checked by tests), high that no offered exhibit has a span crossing a room boundary (spanning episodes are excluded).
