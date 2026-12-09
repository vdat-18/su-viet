# Research notes: "Tro choi dan gian" (route `folk_games`, prefix `oq_`)

AI draft. Needs a teacher to check the rules against how children in the user's region play, and the culture notes.

## Sources read
- S1: en.wikipedia.org "O an quan" (read in full via fetch). Notes the page is tagged as needing citations.
- S2: vi.wikipedia.org "O an quan" (read in full via fetch).
- S3: a web search summary (mancala.fandom.com, cellphones.com.vn "o-an-quan" and others appeared; only snippets were read) which agreed on sowing, the empty-then-filled capture, the "quan non" variant and leftover dan going to the side owner. It did not confirm the borrowing rule.
Borrowing: S1 and S2 agree (take 5 captured dan, else borrow from the opponent and return at scoring).

## Rules implemented (common version)
Board 12 cells: 10 small squares (5 dan each, 5 per player) and 2 big squares (1 quan each, worth 10 dan; S2 says 5 or 10 is also used). Take all stones of an own small square, sow one per square in a chosen direction. After the last stone: filled small square next -> pick up and continue; filled big square next -> turn ends; empty next and filled after -> capture the filled one, then keep capturing while "empty then filled" repeats; otherwise turn ends (two empties = lose turn). If all 5 own squares are empty: pay 5 captured dan, else borrow the shortfall (debt is settled in the final score). Game ends when both quan are captured; dan on a side go to its owner. Winner has more dan + 10 per quan (minus debt).

## Choices and differences (listed on the how-to screen)
- Big square stones are never picked up; an empty big square is treated as any empty square. S1 says an empty big square ends the turn; S2 does not mention it. We follow S2/S3.
- Dan left in a big square at game end (not specified in sources) go to the player who made the final capture; if the game ends because a player cannot refill, the stones in big squares go to the other player.
- Game-only safety cap: 300 moves, then scored as it stands. A per-move cap of 200 pick-ups guards against endless loops.
- "Quan non" rule, 5-dan quan, 10-dan squares, 3/4 player boards, taking dan out of a big square: variants, not implemented.
- Games are not time-limited; AI strength: Easy random legal; Medium greedy 1-ply (score difference); Hard alpha-beta with iterative deepening and a fixed node budget (1000 nodes, deterministic, about 100 ms worst in headless tests).

## Culture notes used on screen (kept vague on purpose)
- Long-standing folk game, played by children, shaped like rice fields in some people's view (S1, S2 say "many people say").
- Belongs to the mancala (sowing) family (S1, S2).
- Vietnam Museum of Ethnology exhibits it (S1, S2).
- No origin date is given. S1/S2 mention a claim that Mac Hien Tich (1086 trang nguyen) wrote about its calculation; this is unsourced on the page and is NOT used in the game.

## Not done
A second game (e.g. Co ganh): rules not verified from two sources within this round, so not added.
