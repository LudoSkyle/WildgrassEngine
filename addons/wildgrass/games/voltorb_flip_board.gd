## A Voltorb Flip board, as the reference draws and reads it: 5 × 5 cards,
## each a Voltorb (0) or worth 1, 2 or 3 points; a card's place is
## `x * 5 + y`, its column `x` and its row `y`. Drawn at a level, its
## Voltorbs first, never more than `most_in_line` in a column or a row,
## then its points spread until they sum `points`.
class_name WgVoltorbFlipBoard
extends RefCounted

## The board's side; a Voltorb's worth.
const SIDE := 5
const VOLTORB := 0

## The cards, by place.
var cards := PackedInt32Array()


## The board of `level` (1 to 5): `voltorbs + voltorbs_per_level * level`
## Voltorbs at most, laid in a shuffled order of the places, a place taking
## one while its column and its row hold fewer than `most_in_line`; the
## other places worth 1. Then `points` minus the cards worth 1, one point at
## a time, each to the first card of the shuffled order still under 3: a
## card worth 2 takes it only with `three_chances[level]` percent of
## chance, rolled as it comes. As the reference, unless no card takes a
## point: the reference fails there; here the order is gone through again
## (never with no chance of a 3: the points left stay unspread).
## Why: Better than the reference: a board is always drawn.
static func drawn(
	level: int,
	random: RandomNumberGenerator,
	voltorbs := 5,
	voltorbs_per_level := 2,
	points := 24,
	most_in_line := 4,
	three_chances: Array[int] = [0, 50, 60, 60, 70, 70]
) -> WgVoltorbFlipBoard:
	var board := WgVoltorbFlipBoard.new()
	board.cards.resize(SIDE * SIDE)
	board.cards.fill(-1)
	var order := PackedInt32Array(range(SIDE * SIDE))
	for at in range(order.size() - 1, 0, -1):
		var other := random.randi_range(0, at)
		var kept := order[at]
		order[at] = order[other]
		order[other] = kept
	var left := voltorbs + voltorbs_per_level * level
	var spread := points
	var worth: Array[int] = []
	for place in order:
		@warning_ignore("integer_division")
		var x := place / SIDE
		var y := place % SIDE
		if (
			left > 0
			and board.voltorbs_in_column(x) < most_in_line
			and board.voltorbs_in_row(y) < most_in_line
		):
			board.cards[place] = VOLTORB
			left -= 1
		else:
			board.cards[place] = 1
			spread -= 1
			worth.append(place)
	var chance: int = three_chances[clampi(level, 0, three_chances.size() - 1)]
	while spread > 0 and not worth.is_empty():
		var taken := -1
		while taken < 0:
			for place in worth:
				if board.cards[place] != 2 or random.randi_range(0, 99) < chance:
					taken = place
					break
			if taken < 0 and chance <= 0:
				break
		if taken < 0:
			break
		board.cards[taken] += 1
		if board.cards[taken] >= 3:
			worth.erase(taken)
		spread -= 1
	return board


## A board of `cards` by place.
static func of(laid: Array) -> WgVoltorbFlipBoard:
	var board := WgVoltorbFlipBoard.new()
	board.cards = PackedInt32Array(laid)
	return board


## The place of the card in column `x`, row `y`.
static func place_of(x: int, y: int) -> int:
	return x * SIDE + y


## The Voltorbs of column `x` (cards `x * 5` to `x * 5 + 4`).
func voltorbs_in_column(x: int) -> int:
	return _count(range(x * SIDE, x * SIDE + SIDE), VOLTORB)


## The Voltorbs of row `y`.
func voltorbs_in_row(y: int) -> int:
	return _count(range(y, SIDE * SIDE, SIDE), VOLTORB)


## The points of column `x`.
func points_in_column(x: int) -> int:
	return _sum(range(x * SIDE, x * SIDE + SIDE))


## The points of row `y`.
func points_in_row(y: int) -> int:
	return _sum(range(y, SIDE * SIDE, SIDE))


## The product of the points of the cards `shown` says (every card when
## empty), as the reference's: 0 when none counts, a card worth 1
## making it 1.
func product(shown: Array[bool] = []) -> int:
	var made := 0
	for place in cards.size():
		if cards[place] == VOLTORB or (not shown.is_empty() and not shown[place]):
			continue
		made = maxi(made, 1) * cards[place]
	return made


func _count(places: Array, worth: int) -> int:
	var count := 0
	for place: int in places:
		if cards[place] == worth:
			count += 1
	return count


func _sum(places: Array) -> int:
	var total := 0
	for place: int in places:
		total += cards[place]
	return total
