# Family Guess-Along (route family_quiz, key prefix fam_)

No new historical facts. Every question, answer and explanation comes unchanged from the existing question bank (`quiz` arrays in src/data/episodes/*.json, loaded into `Data.quiz`; 327 questions, each with id, topic, q, choices, answer, explain, in vi + en). Nothing was researched on the web, so there are no new sources.

## Difficulty

The bank has no difficulty tag: every question has exactly the keys id, topic, q, choices, answer, explain. So the fair-handicap rule falls back to alternating: player 0 (child / first player) and player 1 (adult / second player) take turns, 5 questions each. `family_quiz.gd` already handles a bank with an int `difficulty` on every question (the adult then gets the harder half); a unit test covers that with synthetic questions, and a test fails if the real bank gains tags so the doc and rules get revisited.

The only handicap in play is the hint: a hint for the partner is optional, and a right answer after a hint scores 1 point instead of 2.

## Hint for the adult

Generated automatically, not written by hand: the first sentence of the question's `explain` text, with the right answer's text replaced by `___`, cut at 150 characters. It is a draft and is labelled on screen: "Bản nháp, cần giáo viên kiểm tra". Confidence: same as the source explanation (those are reviewed with the episodes); the blanking is mechanical, and the test checks no hint contains its answer text. A hint can still give the answer away indirectly (for example through a related fact), which is the point of a nudge.

## Rules

10 questions, one per topic where possible (spread across episodes), seeded shuffle. Right = 2, right with hint = 1, wrong = 0; team score out of 20. End screen: team score, best, per-player correct counts, who chose what for each question, and the question + answer + explanation of each miss. Saved: fam_runs, fam_best.
