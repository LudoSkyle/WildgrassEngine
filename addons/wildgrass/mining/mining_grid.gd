## The mining game's wall, as the reference builds it: its layers of earth
## laid in patches, its items and irons laid largest first, each blow's
## layers taken off and the items dug out. Nothing drawn: the screen reads it.
class_name WgMiningGrid
extends RefCounted

## Random places tried for a piece before trying in one quarter of the wall.
const RANDOM_TRIES := 25
## Tries before every free place is looked for.
const MOST_TRIES := 50


## What one blow did.
class Blow:
	extends RefCounted
	## The tool, the cell hit, the points of give it took.
	var tool: StringName
	var cell: Vector2i
	var cost := 0
	## The piece under the cell hit, null if none.
	var under: WgMiningPiece
	## True if the cell hit is bare now.
	var bare := false
	## The items dug out by this blow, in the order looked at.
	var found: Array[WgMiningPiece] = []


## The wall's cells across and down.
var width := 16
var height := 13
## Each cell's layers of earth left, row after row; 0: bare.
var layers := PackedInt32Array()
## The items laid, largest first; an item with no place is left out.
var items: Array[WgMiningPiece] = []
## The irons laid.
var irons: Array[WgMiningPiece] = []
## The points of give the blows took, up to `wall`.
var points := 0
## The points that make the wall fall.
var wall := 61
## The items dug out, in order.
var dug: Array[WgMiningPiece] = []
## The tools: `cost`, `center`, `side`, as the config's.
var tools: Dictionary[String, Dictionary] = {}

## The reference's three named generators: the patches of earth, the items'
## draw, the irons'; and the common one, for the counts, turns and places.
var _tiles_random: RandomNumberGenerator
var _items_random: RandomNumberGenerator
var _irons_random: RandomNumberGenerator
var _random: RandomNumberGenerator
## The quarters of the wall a piece is tried in, worked out once for the
## first piece that needs them, as the reference keeps them.
var _quarters: Array[Array] = []


## A wall of `config`'s size and tools, drawn with the four generators
## (`[tiles, items, irons, common]`).
func _init(config: WgMiningConfig, generators: Array[RandomNumberGenerator]) -> void:
	width = config.width
	height = config.height
	wall = config.wall
	tools = config.tools
	_tiles_random = generators[0]
	_items_random = generators[1]
	_irons_random = generators[2]
	_random = generators[3]
	layers.resize(width * height)
	layers.fill(0)


## Builds the wall of `config`: its layers (`hard`: the hard mode's), then
## `wanted` items (their ids; empty: drawn), at most `count` of them (below
## 0: as many as wanted, else drawn), then its irons.
func build(config: WgMiningConfig, wanted: Array[StringName], count: int, hard: bool) -> void:
	var how_many := count
	if how_many < 0:
		how_many = (
			wanted.size()
			if not wanted.is_empty()
			else _random.randi_range(config.least_items, config.most_items)
		)
	how_many = clampi(how_many, config.least_items, config.most_items)
	_lay_earth(config.hard_layers if hard else config.layers)
	var chosen := _known(config, wanted)
	if chosen.is_empty():
		chosen = _drawn_items(config, how_many)
	items = _made(config.items, chosen.slice(0, how_many), true)
	_lay(items)
	var irons_count := _random.randi_range(config.least_irons, config.most_irons)
	irons = _made(config.irons, _drawn_irons(config, irons_count), false)
	_lay(irons)


## The layers left on `cell`; outside the wall, 0.
func layers_at(cell: Vector2i) -> int:
	return layers[cell.y * width + cell.x] if has_cell(cell) else 0


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## The item, else the iron, one of whose cells is `cell`; null if none.
func piece_at(cell: Vector2i) -> WgMiningPiece:
	for piece in items:
		if piece.covers(cell):
			return piece
	for piece in irons:
		if piece.covers(cell):
			return piece
	return null


## True once every item is dug out.
func is_dug_out() -> bool:
	return dug.size() == items.size()


## True once the blows' points reach the wall's.
func has_fallen() -> bool:
	return points >= wall


## Hits `cell` with `tool`: its layers and its four neighbours' taken off,
## the points of give taken, then the items under those five cells whose
## cells are all bare dug out. Hitting a bare cell takes points all the same.
func hit(cell: Vector2i, tool: StringName) -> Blow:
	var blow := Blow.new()
	var power: Dictionary = tools.get(str(tool), {})
	blow.tool = tool
	blow.cell = cell
	blow.cost = int(power.get("cost", 0))
	_dig(cell, int(power.get("center", 0)))
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		_dig(cell + side, int(power.get("side", 0)))
	points = mini(points + blow.cost, wall)
	blow.under = piece_at(cell)
	blow.bare = layers_at(cell) == 0
	for near: Vector2i in [
		cell, cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN
	]:
		var piece := piece_at(near)
		if piece == null or not piece.is_item or piece in dug or not _bare(piece):
			continue
		piece.revealed = true
		dug.append(piece)
		blow.found.append(piece)
	return blow


func _dig(cell: Vector2i, taken: int) -> void:
	if has_cell(cell):
		layers[cell.y * width + cell.x] = maxi(layers_at(cell) - taken, 0)


func _bare(piece: WgMiningPiece) -> bool:
	for row in piece.height():
		for column in piece.width():
			if (
				piece.shape[row][column]
				and layers_at(Vector2i(piece.x + column, piece.y + row)) > 0
			):
				return false
	return true


## Lays the earth in patches until no cell is bare: each patch starts on a
## bare cell drawn, then spreads ring after ring, a neighbour taken at a
## chance of 100, then 33 less each ring, 5 at least, drawn on 0 to 100.
## The patches take `order`'s layers in turn.
func _lay_earth(order: Array[int]) -> void:
	var turn := 0
	while layers.has(0):
		var layer: int = order[turn % order.size()]
		turn += 1
		var chance := 100
		var ring: Array[Vector2i] = [_bare_cell()]
		_set_layers(ring, layer)
		while not ring.is_empty():
			var next: Array[Vector2i] = []
			for cell in ring:
				for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var near := cell + side
					if (
						has_cell(near)
						and layers_at(near) == 0
						and not near in next
						and _tiles_random.randi_range(0, 100) < chance
					):
						next.append(near)
			if chance >= 33:
				chance -= 33
			chance = maxi(chance, 5)
			_set_layers(next, layer)
			ring = next


func _bare_cell() -> Vector2i:
	while true:
		var row := _tiles_random.randi_range(0, height - 1)
		var cell := Vector2i(_tiles_random.randi_range(0, width - 1), row)
		if layers_at(cell) == 0:
			return cell
	return Vector2i.ZERO


func _set_layers(cells: Array[Vector2i], layer: int) -> void:
	for cell in cells:
		layers[cell.y * width + cell.x] = layer


## The ids of `wanted` the config buries; empty if none.
static func _known(config: WgMiningConfig, wanted: Array[StringName]) -> Array[StringName]:
	var known: Array[StringName] = []
	for id in wanted:
		if config.items.has(str(id)):
			known.append(id)
	return known


## `count` items drawn by their chances, on 0 to the chances' sum: an item
## drawn twice is drawn again, unless it repeats. Fewer if the config has
## too few (the reference would draw forever).
func _drawn_items(config: WgMiningConfig, count: int) -> Array[StringName]:
	var drawn: Array[StringName] = []
	var total := _total(config.items)
	while drawn.size() < count and _drawable(config, drawn):
		var id := _drawn(config.items, _items_random.randi_range(0, total))
		if id.is_empty():
			continue
		if id in drawn and not bool(config.items[str(id)].get("repeats", false)):
			continue
		drawn.append(id)
	return drawn


## True while an item may still be drawn: one not drawn yet, or one that
## repeats, with a chance.
static func _drawable(config: WgMiningConfig, drawn: Array[StringName]) -> bool:
	for key in config.items:
		var entry: Dictionary = config.items[key]
		var free := not StringName(key) in drawn or bool(entry.get("repeats", false))
		if free and int(entry.get("chance", 0)) > 0:
			return true
	return false


## `count` irons drawn by their chances, on 0 to their sum. The reference
## draws on 0 to the items' sum, drawing again past the irons': the same
## odds.
func _drawn_irons(config: WgMiningConfig, count: int) -> Array[StringName]:
	var drawn: Array[StringName] = []
	var total := _total(config.irons)
	if total <= 0:
		return drawn
	while drawn.size() < count:
		var id := _drawn(config.irons, _irons_random.randi_range(0, total))
		if not id.is_empty():
			drawn.append(id)
	return drawn


static func _total(table: Dictionary[String, Dictionary]) -> int:
	var total := 0
	for key in table:
		total += int(table[key].get("chance", 0))
	return total


## The first of `table` whose chances, added in order, pass `number`; none
## past them all.
static func _drawn(table: Dictionary[String, Dictionary], number: int) -> StringName:
	var count := 0
	for key in table:
		count += int(table[key].get("chance", 0))
		if number < count:
			return StringName(key)
	return &""


func _made(
	table: Dictionary[String, Dictionary], ids: Array[StringName], item: bool
) -> Array[WgMiningPiece]:
	var made: Array[WgMiningPiece] = []
	for id in ids:
		var entry: Dictionary = table[str(id)]
		var piece := WgMiningPiece.new(
			id, entry.get("layout", []), int(entry.get("turns", 0)), item
		)
		piece.turn_to(_random.randi_range(0, piece.turns))
		made.append(piece)
	return made


## Lays `pieces`, largest first: each turned at random and tried in 25
## random places, then 25 in one quarter of the wall, then in each free
## place, unturned then turned once. A piece with no place is left out.
## Why: Better than the reference: it takes a piece with no place out of the
## list it goes through, and so skips the next one, left unlaid where it
## lies, over another's cells perhaps; each is tried here.
func _lay(pieces: Array[WgMiningPiece]) -> void:
	var by_size := pieces.duplicate()
	by_size.sort_custom(
		func(a: WgMiningPiece, b: WgMiningPiece) -> bool: return a.area() > b.area()
	)
	pieces.assign(by_size)
	for piece: WgMiningPiece in by_size:
		var laid := false
		for attempt in range(1, MOST_TRIES + 2):
			piece.turn_to(_random.randi_range(0, piece.turns))
			var place: Vector2i
			if attempt <= RANDOM_TRIES:
				place = Vector2i(
					_below(0, width - piece.width()), _below(0, height - piece.height())
				)
			elif attempt <= MOST_TRIES:
				place = _in_a_quarter(piece)
			else:
				place = _free_place(piece)
			piece.x = place.x
			piece.y = place.y
			if _fits(piece):
				laid = true
				break
		if laid:
			piece.placed = true
		else:
			pieces.erase(piece)


## A place drawn in one of the wall's quarters, as the first piece needing
## them saw them.
func _in_a_quarter(piece: WgMiningPiece) -> Vector2i:
	if _quarters.is_empty():
		var across := width - piece.width()
		var down := height - piece.height()
		var half_across := across / 2
		var half_down := down / 2
		(
			_quarters
			. assign(
				[
					[0, half_across, 0, half_down],
					[0, half_across, half_down, down],
					[half_across, across, 0, half_down],
					[half_across, across, half_down, down],
				]
			)
		)
	var quarter: Array = _quarters[_random.randi_range(0, _quarters.size() - 1)]
	return Vector2i(_below(quarter[0], quarter[1]), _below(quarter[2], quarter[3]))


## A number from `from` to below `to`; `from` if none.
func _below(from: int, to: int) -> int:
	return _random.randi_range(from, to - 1) if to > from else from


## A free place drawn among all, unturned, then turned once if it may be;
## none: the top left cell.
func _free_place(piece: WgMiningPiece) -> Vector2i:
	var free: Array[Vector2i] = []
	for quarters in clampi(piece.turns + 1, 1, 2):
		piece.turn_to(quarters)
		for across in width - piece.width() + 1:
			for down in height - piece.height() + 1:
				piece.x = across
				piece.y = down
				if _fits(piece):
					free.append(Vector2i(across, down))
		if not free.is_empty():
			break
	return free[_random.randi_range(0, free.size() - 1)] if not free.is_empty() else Vector2i.ZERO


## True if `piece` lies within the wall, in no laid piece's way.
func _fits(piece: WgMiningPiece) -> bool:
	if piece.x < 0 or piece.y < 0:
		return false
	if piece.x + piece.width() > width or piece.y + piece.height() > height:
		return false
	for other in items + irons:
		if other.blocks(piece):
			return false
	return true
