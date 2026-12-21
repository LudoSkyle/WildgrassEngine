## The path a scripted walk takes to a cell (`WgWalkersService.walk_to()`):
## a search, over a few frames, through what `can_step` allows, jumps
## included. Static: each function takes the walkers service first.
extends RefCounted


## The directions from `walker`'s cell to `target`, or null: none within the
## movement config's `path_cells`, or the walker freed meanwhile.
static func find(walkers: WgWalkersService, walker: WgWalker, target: Vector2i) -> Variant:
	if not is_instance_valid(walker) or not walker.is_inside_tree():
		return null
	var tree := walker.get_tree()
	var start := Vector3i(walker.cell.x, walker.cell.y, walker.level)
	var came_from: Dictionary[Vector3i, Array] = {start: []}
	var queue: Array[Vector3i] = [start]
	var visited := 0
	var budget := walkers.movement().path_cells
	while not queue.is_empty():
		if visited > 0 and visited % WgWalkersService.SEARCH_CELLS_PER_FRAME == 0:
			await tree.process_frame
			if not is_instance_valid(walker):
				return null
		var here: Vector3i = queue.pop_front()
		if Vector2i(here.x, here.y) == target:
			var path: Array[Vector2i] = []
			var key := here
			while key != start:
				path.push_front(came_from[key][1])
				key = came_from[key][0]
			return path
		visited += 1
		if visited > budget:
			return null
		walkers._searching = true
		for next: Array in _moves_from(walkers.tiles, walker, here):
			if not came_from.has(next[0]):
				came_from[next[0]] = [here, next[1]]
				queue.append(next[0])
		walkers._searching = false
	return null


## [cell and level after, direction] for each step `walker` could take from
## `here`, jumps included.
static func _moves_from(tiles: WgTilesService, walker: WgWalker, here: Vector3i) -> Array[Array]:
	var moves: Array[Array] = []
	var cell := Vector2i(here.x, here.y)
	for direction in WgWalkersService.DIRECTIONS:
		var after := cell + direction
		var level := here.z
		if walker.jumps and tiles.is_ledge(cell, direction, here.z):
			if not tiles.can_jump(cell, direction, here.z, walker):
				continue
			level = tiles.level_after(after, direction, here.z)
			after += direction
		elif tiles.can_step(cell, direction, here.z, walker):
			level = tiles.level_after(cell, direction, here.z)
		else:
			continue
		moves.append([Vector3i(after.x, after.y, level), direction])
	return moves
