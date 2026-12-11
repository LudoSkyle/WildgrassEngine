## The bikes' rails (feature 36), as the reference's: a rail is the tile data
## `rail`, its axis (`Vector2i(0, 1)` up and down, `Vector2i(1, 0)` left and
## right), a deck above the ground ridden only on a bike. The ride owns it
## and asks it its rules.
##
## Above the ground, a walker steps onto a rail only on a bike, the player,
## along the rail's axis; the Acro Bike hops onto one any way. From a rail,
## it goes on only onto a rail or a ramp. On a rail, it keeps its bike and
## faces along it.
extends RefCounted

const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")

var _tiles: _Tiles


func _init(tiles: _Tiles) -> void:
	_tiles = tiles


## The axis of the rail on `cell`: `(0, 1)` or `(1, 0)`; zero: no rail.
func axis(cell: Vector2i) -> Vector2i:
	var found: Variant = _tiles.data(cell, &"rail")
	return found if found is Vector2i else Vector2i.ZERO


## True if `walker` on `level` stands on a rail above the ground.
func is_on(walker: WgWalker) -> bool:
	return walker != null and walker.level > 0 and axis(walker.cell) != Vector2i.ZERO


## The `can_step` rule: `allowed` for a step from `cell` on `level` in
## `direction`, by a walker that is the player on a bike or not (`rider`).
## Above the ground, onto a rail only a rider along it; off a rail, only
## onto a rail or a ramp.
func can_step(allowed: bool, cell: Vector2i, direction: Vector2i, level: int, rider: bool) -> bool:
	if not allowed or level == 0:
		return allowed
	var target := cell + direction
	var ahead := axis(target)
	if ahead != Vector2i.ZERO:
		return rider and Vector2i(absi(direction.x), absi(direction.y)) == ahead
	if axis(cell) != Vector2i.ZERO:
		return _tiles.data(target, &"ramp") == true
	return true


## True if a rider on `level` in `cell` may hop onto the rail in
## `direction`, any way, as the Acro Bike: a rail there, above the ground
## (the hop lands only where nothing is solid).
func can_hop_onto(cell: Vector2i, direction: Vector2i, level: int) -> bool:
	return level > 0 and axis(cell + direction) != Vector2i.ZERO


## The way `rider` on a rail faces when it turns to `way`: along the rail,
## or toward a ramp it may step onto; any other way, it keeps its facing.
func facing(way: Vector2i, rider: WgWalker) -> Vector2i:
	var along := axis(rider.cell)
	if (
		Vector2i(absi(way.x), absi(way.y)) == along
		or _tiles.data(rider.cell + way, &"ramp") == true
	):
		return way
	return rider.facing
