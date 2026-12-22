## Where linked maps stand, and when the traveller crosses into one: side by
## side, or sharing the `map` config's `link_overlap` cells along their side.
extends RefCounted

## With shared cells, the traveller crosses once two cells from a north or
## west edge, one from a south or east edge: as the reference's old links.
const NEAR_EDGE := Vector2i(2, 2)
const FAR_EDGE := Vector2i(1, 1)


## Top-left tile of a map of `other` size linked to a map of `own` size, the
## two sharing `overlap` cells along their side.
static func link_tiles(own: Vector2i, other: Vector2i, link: WgMapLink, overlap := 0) -> Vector2i:
	match link.side:
		WgMapLink.Side.NORTH:
			return Vector2i(link.offset, -other.y + overlap)
		WgMapLink.Side.SOUTH:
			return Vector2i(link.offset, own.y - overlap)
		WgMapLink.Side.EAST:
			return Vector2i(own.x - overlap, link.offset)
		_:
			return Vector2i(-other.x + overlap, link.offset)


## The cells of a map of `size` the traveller stays on with shared cells:
## all but `NEAR_EDGE` from its top and left, `FAR_EDGE` from its bottom and
## right.
static func kept_cells(size: Vector2i) -> Rect2i:
	return Rect2i(NEAR_EDGE, size - NEAR_EDGE - FAR_EDGE)


## The map the traveller at `at` crosses into from `current`: `current` on
## the cells it stays on (`kept_cells()`), else one of `neighbours` there;
## null elsewhere, and for a map with no size. With no cells shared along
## the links, no neighbour covers `current`'s cells.
static func crossed_to(
	current: WgMap, neighbours: Array[WgMap], at: Vector2, tile_size: int
) -> WgMap:
	if current.size == Vector2i.ZERO:
		return null
	var cell := Vector2i(((at - current.global_position) / tile_size).floor())
	if kept_cells(current.size).has_point(cell):
		return current
	for map: WgMap in neighbours:
		if Rect2(map.global_position, Vector2(map.size * tile_size)).has_point(at):
			return map
	return null
