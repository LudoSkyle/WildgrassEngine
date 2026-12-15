## An item buried in the mining game's wall, or an iron in its way: its
## shape, turned a quarter at a time, and where it lies, in cells.
class_name WgMiningPiece
extends RefCounted

## The item's id, or the iron's name.
var id: StringName
## True for an item, false for an iron.
var is_item := true
## The most quarter turns it may lie with, clockwise.
var turns := 0
## The quarter turns it lies with now.
var rotation := 0
## Its cells as they lie: `shape[row][column]`, true where it has one.
var shape: Array[Array] = []
## Its top left cell.
var x := 0
var y := 0
## True once laid in the wall; a piece not laid is in no one's way.
var placed := false
## True once every cell of it is bare (an item dug out).
var revealed := false

## Its cells unturned.
var _layout: Array[Array] = []


## A piece of `id` whose rows `layout` mark its cells `x`, turned at most
## `turns` times.
func _init(piece_id: StringName, layout: Array, max_turns: int, item := true) -> void:
	id = piece_id
	is_item = item
	turns = clampi(max_turns, 0, 3)
	for row: Variant in layout:
		var cells: Array[bool] = []
		for letter in str(row):
			cells.append(letter == "x")
		_layout.append(cells)
	turn_to(0)


## Its cells across and down, as it lies.
func width() -> int:
	return shape[0].size() if not shape.is_empty() else 0


func height() -> int:
	return shape.size()


## Its cells counted with the holes, for laying the largest first.
func area() -> int:
	return width() * height()


## Lies turned `quarters` times, held within its turns.
func turn_to(quarters: int) -> void:
	rotation = clampi(quarters, 0, turns)
	var turned: Array[Array] = _layout.duplicate(true)
	for each in rotation:
		turned = _turned_once(turned)
	shape = turned


## True if the wall's cell `cell` is one of its own.
func covers(cell: Vector2i) -> bool:
	var at := cell - Vector2i(x, y)
	if at.x < 0 or at.y < 0 or at.x >= width() or at.y >= height():
		return false
	return shape[at.y][at.x]


## True if its box, laid already, is in the way of `other`'s, as the
## reference compares them: `other` reaching one cell further right and
## down, so a piece laid after keeps a cell clear before this one.
func blocks(other: WgMiningPiece) -> bool:
	if other == self or not placed:
		return false
	return (
		x <= other.x + other.width()
		and other.x <= x + width() - 1
		and y <= other.y + other.height()
		and other.y <= y + height() - 1
	)


## `cells` turned a quarter clockwise.
static func _turned_once(cells: Array[Array]) -> Array[Array]:
	var turned: Array[Array] = []
	if cells.is_empty():
		return turned
	var rows := cells.size()
	for column in (cells[0] as Array).size():
		var line: Array[bool] = []
		for row in range(rows - 1, -1, -1):
			line.append(cells[row][column])
		turned.append(line)
	return turned
