## Loads maps and moves the traveller between and within them.
class_name WgMapsService
extends RefCounted

## The traveller was put on its place of the new map, to stand on `level`
## (`KEEP_LEVEL`: its own): the walkers set it before `traveller_arrived`,
## for what reads it there.
signal traveller_placed(level: int)
## The traveller was put on the new map, facing `direction`. `point` is the
## door or spawn point it arrived at, or null.
signal traveller_arrived(direction: Vector2i, point: Node2D)
## The screen is covered for a warp or a reload, the next map built, before
## it is shown (with no transition, in the frame of the cut): what would hold
## a frame the player sees runs now.
signal covered
## The zone changed with the map.
signal zone_changed(old_zone: StringName, new_zone: StringName)
## A warp, reload or crossing is over.
signal map_changed(map: WgMap)
## Every neighbour of the current map is shown, after a crossing.
signal neighbours_loaded
## Every map was dropped: back to the title.
signal cleared
## A door is used, before its warp.
signal door_used(door: WgDoor)
## A door drawn opening (`WgDoor.opens()`) starts opening, or shutting.
signal door_moved(door: WgDoor, opening: bool)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _MapOverlap := preload("res://addons/wildgrass/maps/map_overlap.gd")
const _MapPanorama := preload("res://addons/wildgrass/maps/map_panorama.gd")

## The level of a transfer that gives none: the traveller's own where a deck
## of that level is under it, else the ground.
const KEEP_LEVEL := -1

## The map on screen, or null.
var current: WgMap
## Id of the map on screen.
var current_id: StringName = &""
## Maps shown against the sides of the current one.
var neighbours: Array[WgMap] = []
## What moves from map to map: any Node2D, set by the game.
var traveller: Node2D
## Parent of the maps on screen.
var host: Node
## True while a warp or reload runs; new requests are ignored.
var is_changing := false
## True while neighbours load after a crossing.
var is_loading_neighbours := false
## True while `map_changed` announces a crossing, not a warp or a reload.
var is_crossing := false
## True while the current map shows none of the maps it links to: the
## `map` config's `links_off_flag` was on as the player arrived or crossed.
var links_off := false
## Takes the flags and values of the `map` config's `fly_flag`, `dig_flag`
## and `way_back_values` (feature 36). Held weakly: the story holds the maps.
var story: WgStoryService:
	get:
		return _story_ref.get_ref() if _story_ref != null else null
	set(value):
		_story_ref = weakref(value) if value != null else null

var _story_ref: WeakRef
var _paths: _Paths
var _log: _Log
var _config: _ConfigRegistry
var _hooks: _Hooks
var _screens: _ScreenRegistry
var _zone: StringName = &""
var _neighbour_ids: Dictionary[WgMap, StringName] = {}
## Every map built and not freed yet -> its id.
var _ids: Dictionary[WgMap, StringName] = {}
## Bumped whenever the maps on screen are replaced: older loads are dropped.
var _generation := 0
## Background loads asked for and not collected yet: path -> requests.
var _requested: Dictionary[String, int] = {}
## The scenes of the maps read last, the oldest first (the `map` config's
## `kept_maps`): read again from memory, not from their file.
var _kept: Dictionary[String, PackedScene] = {}
## The maps being read ahead (`prepare`), by path: true if the maps they
## link to are to be read next.
var _preparing: Dictionary[String, bool] = {}


func _init(
	paths: _Paths,
	logger: _Log,
	config: _ConfigRegistry,
	hooks: _Hooks,
	screens: _ScreenRegistry,
	map_host: Node
) -> void:
	_paths = paths
	_log = logger
	_config = config
	_hooks = hooks
	_screens = screens
	host = map_host
	# A method, not a lambda: the hooks would keep this service alive.
	hooks.add(&"story_term", &"wildgrass_maps", _story_term)


## Dropped mid-load, the loading coroutine never resumes: collect what it
## waited for, or Godot keeps it until the game quits. No method of this
## object can run here.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for path: String in _requested:
			for _request in _requested[path]:
				ResourceLoader.load_threaded_get(path)


## Moves the traveller to `point` of map `map_id` (empty: this map), plus
## `offset` tiles, facing `direction` if not zero. An empty `point` is the
## map's first spawn point. It stands on the point's `level`. Returns false
## if refused.
func warp(
	map_id: StringName,
	point: StringName,
	transition := &"fade",
	offset := Vector2i.ZERO,
	direction := Vector2i.ZERO
) -> bool:
	return await _warp(map_id, point, transition, offset, direction, false)


## Moves the traveller to `cell` of map `map_id`, on the ground, with no
## transition, facing `direction` (down if zero): a loaded game. The map is built again from
## its scene, with its neighbours, even when it is the one shown.
func go_to_cell(map_id: StringName, cell: Vector2i, direction := Vector2i.ZERO) -> bool:
	return await _warp(map_id, &"", &"none", cell, direction, true, -1.0, true)


## Moves the traveller to `cell` of map `map_id` (empty: this map, not built
## again), counted from its origin, facing `direction` (zero: as it faces),
## through `transition` for `seconds` (negative: the map config's fade), to
## stand on `level` (`KEEP_LEVEL`: its own). An event's transfer. Returns
## false if refused: a warp under way, no map.
func transfer(
	map_id: StringName,
	cell: Vector2i,
	direction := Vector2i.ZERO,
	transition := &"dissolve",
	seconds := -1.0,
	level := KEEP_LEVEL
) -> bool:
	var facing := direction
	if facing == Vector2i.ZERO and traveller != null:
		facing = traveller.get(&"facing")
	return await _warp(map_id, &"", transition, cell, facing, true, seconds, false, true, level)


## `map:<id>` in a story condition: the map on screen is map `id`
## (feature 31: a Studio group's map, read at each step).
func _story_term(read: Variant, term: String, _node: Node) -> Variant:
	if read != null or not term.begins_with("map:"):
		return read
	return not current_id.is_empty() and current_id == StringName(term.substr(4))


## The map number `number` names (the `map` config's `numbers`); empty if
## none.
func map_of_number(number: int) -> StringName:
	return (_config.get_config(&"map") as WgMapConfig).numbers.get(number, &"")


## True if map `map_id` has a scene.
func has_map(map_id: StringName) -> bool:
	return not map_id.is_empty() and ResourceLoader.exists(_map_path(map_id))


func _warp(
	map_id: StringName,
	point: StringName,
	transition: StringName,
	offset: Vector2i,
	direction: Vector2i,
	at_cell: bool,
	seconds := -1.0,
	rebuild := false,
	by_event := false,
	level := 0
) -> bool:
	if is_changing:
		return false
	var target_id := current_id if map_id.is_empty() else map_id
	var same_map := current != null and target_id == current_id and not rebuild
	var next: WgMap = null
	if not same_map:
		next = _instantiate(target_id)
		if next == null:
			return false
	is_changing = true
	var through := (
		_event_transition(transition, next if next != null else current) if by_event else transition
	)
	# The way an event's transfer faces the player (`transfer()` gives it).
	var facing := direction if direction != Vector2i.ZERO else Vector2i.DOWN
	var screen := await _cover(through, seconds, facing)
	var way_back := _way_back()
	covered.emit()
	if not same_map:
		_replace(next, target_id, Vector2.ZERO)
	var half := Vector2(_tile_size(), _tile_size()) * 0.5
	var arrival := (
		{
			"position": current.global_position + half,
			"direction": Vector2i.DOWN,
			"point": null,
			"level": level
		}
		if at_cell
		else _arrival(current, point)
	)
	_place(arrival["position"] + Vector2(offset * _tile_size()))
	traveller_placed.emit(arrival["level"])
	_set_warp_flags()
	if not way_back.is_empty() and _can_dig():
		var names := _map_config().way_back_values
		for index in names.size():
			story.set_value(StringName(names[index]), way_back[index])
	traveller_arrived.emit(
		direction if direction != Vector2i.ZERO else arrival["direction"], arrival["point"]
	)
	_announce_zone(next)
	await _uncover(screen)
	is_changing = false
	map_changed.emit(current)
	return true


## Where the player stands before a warp, outside with `way_back_values`
## named: [the map's number, x, y] from its origin; else [].
func _way_back() -> Array:
	var names := _map_config().way_back_values
	var at: Variant = traveller.get(&"cell") if traveller != null else null
	if story == null or names.is_empty() or not at is Vector2i or not _can_fly():
		return []
	var number: Variant = _map_config().numbers.find_key(current_id)
	if number == null:
		_log.warn(&"maps", "the way back: map '%s' has no number in the map config" % current_id)
		return []
	var origin := Vector2i((current.global_position / _tile_size()).floor())
	var cell: Vector2i = at - origin
	return [number, cell.x, cell.y]


## The map shown is outside and one may warp out of it.
func _can_fly() -> bool:
	return current != null and current.outside and current.warp_out


## The map shown is inside and one may warp out of it.
func _can_dig() -> bool:
	return current != null and not current.outside and current.warp_out


## Sets the `map` config's `fly_flag` and `dig_flag` for the map shown.
func _set_warp_flags() -> void:
	if story == null:
		return
	var rules := _map_config()
	for pair: Array in [[rules.fly_flag, _can_fly()], [rules.dig_flag, _can_dig()]]:
		var flag: String = pair[0]
		if flag.is_empty():
			continue
		if pair[1]:
			story.set_flag(StringName(flag))
		else:
			story.clear_flag(StringName(flag))


## Drops every map on screen and the traveller's place in them: back to the
## title. The traveller leaves the tree; the next warp puts it back.
func clear() -> void:
	_generation += 1
	is_loading_neighbours = false
	if traveller != null and traveller.get_parent() != null:
		traveller.get_parent().remove_child(traveller)
	if current != null:
		_free_map(current)
	for map: WgMap in neighbours:
		_free_map(map)
	neighbours.clear()
	_neighbour_ids.clear()
	current = null
	current_id = &""
	links_off = false
	_zone = &""
	cleared.emit()


## Warps through `door`, by the rules of the point it leads to.
func use(door: WgDoor) -> bool:
	door_used.emit(door)
	return await warp(door.target_map, door.target_door, door.transition)


## Warps with no transition: new game, loaded game.
func go_to(map_id: StringName, point: StringName) -> bool:
	return await warp(map_id, point, &"none")


## Loads the current map and its neighbours again, in place; the traveller
## keeps its place.
func reload(transition := &"fade") -> bool:
	if is_changing or current == null:
		return false
	var next := _instantiate(current_id)
	if next == null:
		return false
	is_changing = true
	var screen := await _cover(transition)
	covered.emit()
	var position := traveller.global_position if traveller != null else Vector2.ZERO
	_replace(next, current_id, current.position)
	_place(position)
	await _uncover(screen)
	is_changing = false
	map_changed.emit(current)
	return true


## If the traveller stands in a neighbour, makes it the current map, with no
## transition. Feature 3 calls it when the traveller lands on a tile.
func cross() -> bool:
	if is_changing or traveller == null or current == null:
		return false
	var at := traveller.global_position
	var next := _MapOverlap.crossed_to(current, neighbours, at, _tile_size())
	if next == null or next == current:
		return false
	var unused: Dictionary[WgMap, StringName] = _neighbour_ids.duplicate()
	unused.erase(next)
	unused[current] = current_id
	current = next
	current_id = _neighbour_ids[next]
	neighbours.clear()
	_neighbour_ids.clear()
	links_off = _links_flag_on()
	var missing: Array[WgMapLink] = []
	for link: WgMapLink in _valid_links(current, current_id):
		var shown: WgMap = unused.find_key(link.map)
		if shown == null:
			missing.append(link)
			continue
		unused.erase(shown)
		neighbours.append(shown)
		_neighbour_ids[shown] = link.map
	_place(at)
	_set_warp_flags()
	_announce_zone(next)
	is_crossing = true
	map_changed.emit(current)
	is_crossing = false
	for map: WgMap in unused.keys():
		_free_map(map)
	_load_neighbours(missing)
	return true


## The map shown at `global_position`: the current one or a neighbour, or
## null. A map with no size covers everything.
func map_at(global_position: Vector2) -> WgMap:
	if current == null:
		return null
	if current.size == Vector2i.ZERO or rect(current).has_point(global_position):
		return current
	for map: WgMap in neighbours:
		if rect(map).has_point(global_position):
			return map
	return null


## The maps folder: where a map id is looked for.
func maps_folder() -> String:
	return _paths.root(&"maps")


## The global rectangle of `map`, from its size.
## The id of a map built from its scene, on screen or about to be; empty for
## another.
func id_of(map: WgMap) -> StringName:
	return _ids.get(map, &"")


func rect(map: WgMap) -> Rect2:
	return Rect2(map.global_position, Vector2(map.size * _tile_size()))


## The scene of map `map_id`: in the maps folder, or `map_id` itself when it
## is a scene path (`res://…`), for a map kept elsewhere.
func _map_path(map_id: StringName) -> String:
	if String(map_id).contains("://"):
		return String(map_id)
	return _paths.resolve(&"maps", "%s.tscn" % map_id)


func _instantiate(map_id: StringName) -> WgMap:
	var path := _map_path(map_id)
	if not ResourceLoader.exists(path):
		_log.error(&"maps", "unknown map '%s' (no %s)" % [map_id, path])
		return null
	return _instantiate_scene(_scene_of(path), path, map_id)


## The scene of `path`: a kept one, else the one being read ahead (waited
## for), else read from its file; kept.
func _scene_of(path: String) -> PackedScene:
	var packed: PackedScene = _kept.get(path)
	if packed == null and _preparing.has(path):
		_preparing.erase(path)
		packed = _collect(path)
	if packed == null:
		packed = load(path) as PackedScene
	_keep(path, packed)
	return packed


## Starts reading map `map_id` ahead, in the background, then the maps it
## links to: a warp to it to come (an event's transfer, a game about to be
## loaded) then reads no file. Nothing for a map kept or being read, an
## unknown one, or with `kept_maps` 0.
func prepare(map_id: StringName) -> void:
	_prepare(map_id, true)


## `prepare`, the maps `map_id` links to too if `with_links`: only the
## target's links, which a warp shows at once, not theirs.
func _prepare(map_id: StringName, with_links: bool) -> void:
	if map_id.is_empty() or not _host_alive():
		return
	if (_config.get_config(&"map") as WgMapConfig).kept_maps == 0:
		return
	var path := _map_path(map_id)
	if _kept.has(path):
		for linked in _links_in(_kept[path]) if with_links else []:
			_prepare(linked, false)
		return
	if _preparing.has(path):
		_preparing[path] = _preparing[path] or with_links
		return
	if not ResourceLoader.exists(path):
		return
	_preparing[path] = with_links
	_request(path)
	_end_preparing(path)


## Keeps the map read ahead once read, unless a warp took it first, then
## prepares the maps it links to if asked.
func _end_preparing(path: String) -> void:
	while (
		_preparing.has(path)
		and _host_alive()
		and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS
	):
		await host.get_tree().process_frame
	if not _preparing.has(path):
		return
	var with_links := _preparing[path]
	_preparing.erase(path)
	var packed := _collect(path)
	_keep(path, packed)
	for linked in _links_in(packed) if with_links else []:
		_prepare(linked, false)


## The maps the root of `packed` links to, read from the scene unbuilt.
static func _links_in(packed: PackedScene) -> Array[StringName]:
	var found: Array[StringName] = []
	if packed == null:
		return found
	var state := packed.get_state()
	for index in state.get_node_property_count(0):
		if state.get_node_property_name(0, index) != &"links":
			continue
		var links: Variant = state.get_node_property_value(0, index)
		for link: Variant in links if links is Array else []:
			if link is WgMapLink and not (link as WgMapLink).map.is_empty():
				found.append((link as WgMapLink).map)
	return found


## Keeps `packed` as the scene read last; the oldest beyond `kept_maps` go.
func _keep(path: String, packed: PackedScene) -> void:
	_kept.erase(path)
	var most := (_config.get_config(&"map") as WgMapConfig).kept_maps
	if packed == null or most == 0:
		return
	_kept[path] = packed
	while _kept.size() > most:
		_kept.erase(_kept.keys()[0])


## Builds a map from its scene, its panorama drawn; the `map_built` hook
## sees it before it enters the tree.
func _instantiate_scene(packed: PackedScene, path: String, map_id: StringName) -> WgMap:
	if packed == null:
		_log.error(&"maps", "%s could not be loaded" % path)
		return null
	var node := packed.instantiate()
	if not node is WgMap:
		_log.error(&"maps", "%s: the root is not a WgMap" % path)
		node.free()
		return null
	var map := node as WgMap
	_ids[map] = map_id
	_MapPanorama.add(map, _tile_size())
	_hooks.run(&"map_built", [map, map_id])
	return map


## Frees every map on screen (the traveller survives), shows `next` at `at`
## and its neighbours around it.
func _replace(next: WgMap, next_id: StringName, at: Vector2) -> void:
	_generation += 1
	is_loading_neighbours = false
	if traveller != null and traveller.get_parent() != null:
		traveller.get_parent().remove_child(traveller)
	if current != null:
		_free_map(current)
	for map: WgMap in neighbours:
		_free_map(map)
	neighbours.clear()
	_neighbour_ids.clear()
	current = next
	current_id = next_id
	next.position = at
	host.add_child(next)
	_hooks.run(&"map_loaded", [next])
	links_off = _links_flag_on()
	for link: WgMapLink in _valid_links(next, next_id):
		var neighbour := _instantiate(link.map)
		if neighbour != null:
			_show_neighbour(neighbour, link)


func _free_map(map: WgMap) -> void:
	_hooks.run(&"map_leaving", [map])
	_ids.erase(map)
	map.get_parent().remove_child(map)
	map.free()


## The links of `map` that can be shown, none while `links_off`; the others
## are logged.
func _valid_links(map: WgMap, map_id: StringName) -> Array[WgMapLink]:
	var result: Array[WgMapLink] = []
	if map.links.is_empty() or links_off:
		return result
	if map.size == Vector2i.ZERO:
		_log.error(&"maps", "%s: links need a size; shown alone" % map_id)
		return result
	var seen: Array[StringName] = []
	for link: WgMapLink in map.links:
		if link == null:
			_log.error(&"maps", "%s: empty link ignored" % map_id)
		elif link.map == map_id:
			_log.error(&"maps", "%s: linked to itself; link ignored" % map_id)
		elif link.map in seen:
			_log.error(&"maps", "%s: '%s' linked twice; first link kept" % [map_id, link.map])
		else:
			seen.append(link.map)
			result.append(link)
	return result


## Places `neighbour` against the current map, along `link`.
func _show_neighbour(neighbour: WgMap, link: WgMapLink) -> void:
	if neighbour.size == Vector2i.ZERO:
		_log.error(&"maps", "%s: no size; not shown next to %s" % [link.map, current_id])
		_ids.erase(neighbour)
		neighbour.free()
		return
	_check_link_back(neighbour, link)
	neighbour.position = (
		current.position
		+ Vector2(
			(
				_MapOverlap.link_tiles(
					current.size, neighbour.size, link, _map_config().link_overlap
				)
				* _tile_size()
			)
		)
	)
	host.add_child(neighbour)
	for other: WgMap in neighbours:
		if rect(other).intersects(rect(neighbour)):
			_log.warn(
				&"maps", "%s overlaps %s next to %s" % [link.map, _neighbour_ids[other], current_id]
			)
	neighbours.append(neighbour)
	_neighbour_ids[neighbour] = link.map
	_hooks.run(&"map_loaded", [neighbour])


func _check_link_back(neighbour: WgMap, link: WgMapLink) -> void:
	var opposite := (link.side + 2) % 4
	for back: WgMapLink in neighbour.links:
		if back != null and back.map == current_id and back.side == opposite:
			if back.offset != -link.offset:
				_log.warn(&"maps", "%s and %s disagree on their offset" % [current_id, link.map])
			return
	_log.warn(&"maps", "%s links to %s, which does not link back" % [current_id, link.map])


## Loads `links` in the background, showing each map as soon as it is ready.
func _load_neighbours(links: Array[WgMapLink]) -> void:
	_generation += 1
	var generation := _generation
	is_loading_neighbours = true
	var waiting: Dictionary[WgMapLink, String] = {}
	for link: WgMapLink in links:
		var path := _map_path(link.map)
		if not ResourceLoader.exists(path):
			_log.error(&"maps", "unknown map '%s' (no %s)" % [link.map, path])
			continue
		_request(path)
		waiting[link] = path
	while not waiting.is_empty():
		if not _host_alive():
			for path: String in waiting.values():
				_collect(path)
			break
		await host.get_tree().process_frame
		for link: WgMapLink in waiting.keys():
			var path := waiting[link]
			if (
				ResourceLoader.load_threaded_get_status(path)
				== ResourceLoader.THREAD_LOAD_IN_PROGRESS
			):
				continue
			waiting.erase(link)
			var packed := _collect(path)
			_keep(path, packed)
			if generation != _generation or not _host_alive():
				continue
			var neighbour := _instantiate_scene(packed, path, link.map)
			if neighbour != null:
				_show_neighbour(neighbour, link)
	# One ending, whichever comes first, the last load or the host leaving: a
	# host gone ends the loading quietly.
	if generation != _generation:
		return
	is_loading_neighbours = false
	if _host_alive():
		neighbours_loaded.emit()


## Starts one background load of `path`, ended by `_collect`.
func _request(path: String) -> void:
	ResourceLoader.load_threaded_request(path)
	_requested[path] = _requested.get(path, 0) + 1


## Ends one background load of `path`, waiting for it if needed.
func _collect(path: String) -> PackedScene:
	_requested[path] -= 1
	if _requested[path] == 0:
		_requested.erase(path)
	return ResourceLoader.load_threaded_get(path) as PackedScene


## False once the host has left the game: loads still finish, unused.
func _host_alive() -> bool:
	return is_instance_valid(host) and host.is_inside_tree()


## {"position": global position, "direction": facing, "point": node or null,
## "level": the level to stand on}
func _arrival(map: WgMap, point_name: StringName) -> Dictionary:
	var point := map.find_point(point_name) if not point_name.is_empty() else null
	if point == null:
		if not point_name.is_empty():
			_log.warn(&"maps", "%s: no door or spawn point '%s'" % [current_id, point_name])
		point = map.first_spawn_point()
	if point == null:
		return {
			"position": map.global_position, "direction": Vector2i.DOWN, "point": null, "level": 0
		}
	if point is WgDoor:
		var door := point as WgDoor
		if door.kind == WgDoor.Kind.EXIT:
			return {
				"position": door.global_position,
				"direction": -door.direction,
				"point": door,
				"level": door.level
			}
		var way := door.direction
		if way == Vector2i.ZERO:
			_log.warn(
				&"maps",
				"%s: contact door '%s' has no direction; using down" % [current_id, door.name]
			)
			way = Vector2i.DOWN
		return {
			"position": door.global_position + Vector2(way * _tile_size()),
			"direction": way,
			"point": door,
			"level": door.level
		}
	return {
		"position": point.global_position,
		"direction": (point as WgSpawnPoint).direction,
		"point": point,
		"level": (point as WgSpawnPoint).level
	}


func _place(global_position: Vector2) -> void:
	if traveller == null:
		return
	if traveller.get_parent() != current.entities_node():
		if traveller.get_parent() != null:
			traveller.get_parent().remove_child(traveller)
		current.entities_node().add_child(traveller)
	traveller.global_position = global_position
	_steady_cameras(traveller)


## A Camera2D that changes parent shows a stale view for one frame: catch up.
static func _steady_cameras(node: Node) -> void:
	if node is Camera2D and node.is_inside_tree():
		(node as Camera2D).force_update_scroll()
	for child: Node in node.get_children():
		_steady_cameras(child)


func _announce_zone(next: WgMap) -> void:
	if next == null or next.zone == _zone:
		return
	var old := _zone
	_zone = next.zone
	zone_changed.emit(old, _zone)


func _cover(transition: StringName, seconds := -1.0, facing := Vector2i.DOWN) -> WgTransition:
	var screen := (
		_screens.open(
			StringName("transition_" + transition),
			{"seconds": seconds if seconds >= 0.0 else _fade_seconds(), "facing": facing}
		)
		as WgTransition
	)
	if screen != null:
		await screen.cover()
	return screen


func _uncover(screen: WgTransition) -> void:
	if screen == null:
		return
	await screen.uncover()
	screen.close()


## The transition an event's transfer onto `arrival` goes through: the zoom
## while the map config's `zoom_flag` is on, `transition` is `none` and
## `arrival` may not be warped out of (MAP-069); else the one the number in
## `transition_value` names, the number set back to 0 (MAP-068); else
## `transition`.
func _event_transition(transition: StringName, arrival: WgMap) -> StringName:
	var rules := _map_config()
	if story == null:
		return transition
	if (
		transition == &"none"
		and not rules.zoom_flag.is_empty()
		and story.has(StringName(rules.zoom_flag))
		and arrival != null
		and not arrival.warp_out
	):
		return &"zoom"
	if rules.transition_value.is_empty():
		return transition
	var read: Variant = story.value(StringName(rules.transition_value))
	var number := int(read) if read is int or read is float else 0
	if number <= 0:
		return transition
	story.set_value(StringName(rules.transition_value), 0)
	if not rules.transitions.has(number):
		_log.warn(&"maps", "no transition numbered %d in the map config" % number)
		return transition
	return rules.transitions[number]


## A cell's side, in game pixels: the map config's `tile_size`.
func tile_size() -> int:
	return _tile_size()


func _tile_size() -> int:
	return _map_config().tile_size


## The `map` config's `links_off_flag` is on.
func _links_flag_on() -> bool:
	var flag := _map_config().links_off_flag
	return not flag.is_empty() and story != null and story.has(StringName(flag))


func _map_config() -> WgMapConfig:
	return _config.get_config(&"map") as WgMapConfig


func _fade_seconds() -> float:
	return (_config.get_config(&"map") as WgMapConfig).fade_seconds
