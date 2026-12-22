## The `map` part of a saved game: where the traveller and the walkers of
## its map stand, and the map a save card names. Static: each function takes
## the walkers service first; the service's `map_state()`, `check_map()`,
## `restore_map()`, `reset_map()` and `map_summary()` are these.
extends RefCounted


## The current map, the traveller's cell, level, height and facing on it,
## and every walker's of that map, by its path in it, followers aside.
## Cells are the map's own, from its corner. Empty with no map or traveller.
static func state(walkers: WgWalkersService) -> Dictionary:
	var maps := walkers.maps
	var map := maps.current
	if map == null or maps.traveller == null:
		return {}
	var saved := {"map": str(maps.current_id)}
	saved.merge(_place_of(walkers.tiles, maps.traveller, map))
	var traveller := maps.traveller as WgWalker
	if traveller != null:
		saved["look"] = {
			"offset": [traveller.look_offset.x, traveller.look_offset.y],
			"shadow": [traveller.shadow_offset.x, traveller.shadow_offset.y],
			"shadow_shown": traveller.shadow_shown
		}
	var others := {}
	for walker: WgWalker in walkers._held:
		if (
			walker != maps.traveller
			and is_instance_valid(walker)
			and not walker is WgFollower
			and map.is_ancestor_of(walker)
		):
			others[str(map.get_path_to(walker))] = _place_of(walkers.tiles, walker, map)
	saved["walkers"] = others
	return saved


## Refuses a game whose map no longer exists, unless the filter hook
## `save_lost_map(map_id, state)` names one that does: the traveller then
## starts at its first spawn point.
static func check(walkers: WgWalkersService, saved: Dictionary) -> bool:
	var maps := walkers.maps
	if saved.is_empty() or maps.has_map(StringName(str(saved.get("map", "")))):
		return true
	var lost := str(saved.get("map", ""))
	var instead := StringName(str(walkers.hooks.filter(&"save_lost_map", &"", [lost, saved])))
	if not maps.has_map(instead):
		walkers.log.error(&"walking", "the saved map '%s' no longer exists" % lost)
		return false
	saved["map"] = str(instead)
	saved.erase("cell")
	saved.erase("walkers")
	return true


## Puts the traveller and the walkers back where `state()` saw them.
static func restore(walkers: WgWalkersService, saved: Dictionary) -> void:
	if saved.is_empty():
		return
	var maps := walkers.maps
	var map_id := StringName(str(saved["map"]))
	if not saved.has("cell"):
		await maps.go_to(map_id, &"")
		return
	var place := _read_place(saved)
	if not await maps.go_to_cell(map_id, place["cell"], place["facing"]):
		return
	var traveller := maps.traveller as WgWalker
	if traveller != null:
		_put(traveller, place)
		var found: Variant = saved.get("look", {})
		if found is Dictionary:
			var look: Dictionary = found
			traveller.look_offset = _read_vector(look.get("offset"))
			traveller.shadow_offset = _read_vector(look.get("shadow"))
			traveller.shadow_shown = bool(look.get("shadow_shown", true))
	var others: Variant = saved.get("walkers", {})
	if not others is Dictionary:
		return
	for path: Variant in others:
		var walker := maps.current.get_node_or_null(NodePath(str(path))) as WgWalker
		if walker != null and walker != traveller and others[path] is Dictionary:
			var at := _read_place(others[path])
			_put(walker, at)


## A new game: the game warps to its first map itself; the traveller shows
## as it stands, its shadow allowed.
static func reset(walkers: WgWalkersService) -> void:
	var traveller := walkers.maps.traveller as WgWalker
	if traveller != null:
		traveller.look_offset = Vector2.ZERO
		traveller.shadow_offset = Vector2.ZERO
		traveller.shadow_shown = true


## The `save_summary` hook: a game's card shows where it was left.
static func summary(walkers: WgWalkersService, card: Dictionary) -> Dictionary:
	var maps := walkers.maps
	card["map"] = str(maps.current_id)
	card["zone"] = str(maps.current.zone) if maps.current != null else ""
	return card


static func _place_of(tiles: WgTilesService, node: Node2D, map: WgMap) -> Dictionary:
	var walker := node as WgWalker
	var cell := tiles.cell_of(node.global_position - map.global_position)
	if walker != null:
		cell = walker.cell - tiles.cell_of(map.global_position)
	var facing := walker.facing if walker != null else Vector2i.DOWN
	return {
		"cell": [cell.x, cell.y],
		"level": walker.level if walker != null else 0,
		"height": walker.height if walker != null else 0,
		"facing": [facing.x, facing.y]
	}


static func _read_place(saved: Dictionary) -> Dictionary:
	return {
		"cell": _read_cell(saved.get("cell")),
		"level": int(saved.get("level", 0)),
		"height": int(saved.get("height", -1)),
		"facing": _read_cell(saved.get("facing"))
	}


## Puts `walker` on the place `_read_place()` read; a game saved before
## heights were leaves it its own.
static func _put(walker: WgWalker, place: Dictionary) -> void:
	walker.place_at(place["cell"], place["level"], place["facing"])
	if place["height"] >= 0:
		walker.height = place["height"]


static func _read_vector(value: Variant) -> Vector2:
	var pair: Array = value if value is Array else []
	if pair.size() == 2:
		return Vector2(float(pair[0]), float(pair[1]))
	return Vector2.ZERO


static func _read_cell(value: Variant) -> Vector2i:
	var pair: Array = value if value is Array else []
	if pair.size() == 2:
		return Vector2i(int(pair[0]), int(pair[1]))
	return Vector2i.ZERO
