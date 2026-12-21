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
