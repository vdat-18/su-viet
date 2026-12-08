extends RefCounted
## Pure rules of "Ghép tranh". A board is an Array: board[position] = piece (its home position).
## Pieces move by swapping any two, so every arrangement can be solved. No Save, no nodes.

const SIZES: Array[Vector2i] = [Vector2i(3, 2), Vector2i(4, 3), Vector2i(6, 4)]  # columns x rows


static func key(size: Vector2i) -> String:
	return "%dx%d" % [size.x, size.y]


static func solved_board(n: int) -> Array:
	return range(maxi(n, 0))


## Sattolo's shuffle: one big cycle, so no piece starts at home and the board is never already solved.
static func shuffle(n: int, rng: RandomNumberGenerator) -> Array:
	var b := solved_board(n)
	for i in range(b.size() - 1, 0, -1):
		var j := rng.randi_range(0, i - 1)
		var t: int = b[i]
		b[i] = b[j]
		b[j] = t
	return b


## Swaps two positions in place. False (and nothing changes) for the same or an outside position.
static func move(board: Array, a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= board.size() or b >= board.size():
		return false
	var t: int = board[a]
	board[a] = board[b]
	board[b] = t
	return true


static func is_correct(board: Array, pos: int) -> bool:
	return pos >= 0 and pos < board.size() and int(board[pos]) == pos


static func correct_count(board: Array) -> int:
	var n := 0
	for i in board.size():
		if is_correct(board, i):
			n += 1
	return n


static func is_solved(board: Array) -> bool:
	return not board.is_empty() and correct_count(board) == board.size()


## Part of a picture of `tex_size` that belongs to `piece`.
static func region(tex_size: Vector2, size: Vector2i, piece: int) -> Rect2:
	var cell := Vector2(tex_size.x / size.x, tex_size.y / size.y)
	return Rect2(Vector2(piece % size.x, int(piece / float(size.x))) * cell, cell)


## Best (fewest) moves per size. Returns a new Dictionary; `best` is not changed.
static func with_best(best: Variant, k: String, moves: int) -> Dictionary:
	var out: Dictionary = (best as Dictionary).duplicate() if best is Dictionary else {}
	if moves > 0 and (not out.has(k) or moves < int(out[k])):
		out[k] = moves
	return out
