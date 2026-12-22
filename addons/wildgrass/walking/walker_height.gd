## A walker's height (`WgWalker.height`), as the reference counts it: 1 on
## the ground, 0 under a deck, a deck's level + 1 on it, a raised walker's
## own above all. Two walkers on one cell meet (block each other, one
## starts the other) only if neither is raised and they share a level, or
## if their heights are at most 1 apart. The walker's and walkers'
## service's; a walker calls `track` as it comes onto a cell.
extends RefCounted


## The height `walker` stands at on `cell` at `level`: its own if raised,
## else its level's.
static func stand(tiles: WgTilesService, walker: WgWalker, cell: Vector2i, level: int) -> int:
	if walker.height > 0:
		return walker.height
	if level > 0:
		return level + 1
	var deck: Variant = tiles.data(cell, &"floor")
	return 0 if deck is int and deck > 0 else 1


## True if `asker`, on `cell` at `level`, meets `other` on `cell` at
## `other_level`.
static func meets(
	tiles: WgTilesService,
	asker: WgWalker,
	cell: Vector2i,
	level: int,
	other: WgWalker,
	other_level: int
) -> bool:
	if asker.height == 0 and other.height == 0:
		return level == other_level
	var apart := stand(tiles, asker, cell, level) - stand(tiles, other, cell, other_level)
	return absi(apart) <= 1


## `walker` comes onto `cell`: a tile there whose `height` is set gives it
## that height, 1 back to its level's.
static func track(tiles: WgTilesService, walker: WgWalker, cell: Vector2i) -> void:
	var found: Variant = tiles.data(cell, &"height")
	if found is int and found > 0:
		walker.height = found if found > 1 else 0
