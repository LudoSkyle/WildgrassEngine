# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## What zones there are: those the game registers, then its resources
## (`res://zones/<id>.tres`), then what sources give. And the place's banner,
## shown when the traveller arrives in a zone whose name differs from the
## last one's, once no transition covers the map. And the world maps
## (`res://world_maps/<id>.tres`, then sources'): the zones and world maps
## visited, the player's place on them, where a species lives.
class_name WgZonesService
extends RefCounted

## The banner was shown with this name and style.
signal banner_shown(zone_name: String, style: StringName)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## The banner, made the first time it shows: the scene of the screen
## `location_banner`, put on the screens' layer but never on their stack, so
## it takes no key and stops no one.
var banner: WgLocationBanner
## The wild Pokémon a zone's tables hold, and the roamers (`habitat`):
## given by the engine. Held weakly: the encounters hold the weather, which
## holds the zones.
var encounters: WgEncountersService:
	get:
		return _encounters_ref.get_ref() if _encounters_ref != null else null
	set(value):
		_encounters_ref = weakref(value) if value != null else null
## The config registry the banner is given (`WgLocationBanner.config`): a
## look's banner reads its look there.
var config: WgConfigService

var _encounters_ref: WeakRef
var _catalog: _Catalog
var _world_maps: _Catalog
var _maps: _Maps
var _screens: _ScreenRegistry
var _texts: _Texts
var _layer: Node
## The name last shown.
var _last_name := ""
## The zone waiting for the transition to uncover.
var _pending: WgZone
## The zones and world maps visited, in order.
var _visited_zones: Array[StringName] = []
var _visited_world_maps: Array[StringName] = []
## The last zone with data entered, and the last of them with a banner.
var _zone: StringName = &""
var _master_zone: StringName = &""
## The first world map of the last zone entered that has one.
var _world_map: StringName = &""
## A script's cell for the player (`set_world_map_position`), and its world
## map, &"" for the zone's; (-1, -1): none.
var _position := Vector2i(-1, -1)
var _position_map: StringName = &""
## A script's markers, by world map: `{icon, cell, origin_x, origin_y}`.
var _markers: Dictionary[StringName, Array] = {}
## A game was loaded: the warp into its map keeps the script's cell.
var _loaded := false


func _init(
	paths: _Paths, logger: _Log, maps: _Maps, screens: _ScreenRegistry, texts: _Texts, layer: Node
) -> void:
	log = logger
	_catalog = _Catalog.new(paths, logger, &"zones", WgZone, &"zones", "zone")
	_world_maps = _Catalog.new(paths, logger, &"world_maps", WgWorldMap, &"zones", "world map")
	_maps = maps
	_screens = screens
	_texts = texts
	_layer = layer
	maps.zone_changed.connect(_on_zone_changed)
	maps.map_changed.connect(_on_map_changed)
	maps.cleared.connect(_on_cleared)
	maps.traveller_arrived.connect(_on_traveller_arrived)
	screens.screen_closed.connect(_on_screen_closed)


## Makes `zone` known by its id; it wins over a resource or a source's.
func register(zone: WgZone) -> void:
	_catalog.register(zone, zone.id)


## Adds an origin of zones: `read` is given an id the engine does not have
## and returns its `WgZone`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The zone of that id; null, logged once, if unknown.
func find(id: StringName) -> WgZone:
	return _catalog.find(id) as WgZone


func has(id: StringName) -> bool:
	return _catalog.find(id, false) != null


## The id of every zone known, none read.
func ids() -> Array[StringName]:
	return _catalog.ids()


## The zone of the current map, or null: a zone needs no data.
func current() -> WgZone:
	var map := _maps.current
	return (
		_catalog.find(map.zone, false) as WgZone
		if map != null and not map.zone.is_empty()
		else null
	)


## Makes `world_map` known by its id; it wins over a resource or a source's.
func register_world_map(world_map: WgWorldMap) -> void:
	_world_maps.register(world_map, world_map.id)


## Adds an origin of world maps, as `add_source` for zones.
func add_world_map_source(read: Callable, ids := Callable()) -> void:
	_world_maps.add_source(read, ids)


## The world map of that id; null, logged once, if unknown.
func world_map(id: StringName) -> WgWorldMap:
	return _world_maps.find(id) as WgWorldMap


## The id of every world map known, in natural order (`worldmap_2` before
## `worldmap_10`): the order the next map is picked in.
func world_map_ids() -> Array[StringName]:
	return _sorted(_world_maps.ids())


## True if the player entered a zone of `id`.
func is_visited(id: StringName) -> bool:
	return id in _visited_zones


## True if the player entered a zone on world map `id`.
func is_world_map_visited(id: StringName) -> bool:
	return id in _visited_world_maps


## The world map the player is on: the one a script set, else the current
## zone's first, else the first known; null if none.
func player_world_map() -> WgWorldMap:
	var zone := _catalog.find(_zone, false) as WgZone if not _zone.is_empty() else null
	var id := _position_map
	if id.is_empty() and zone != null and not zone.world_maps.is_empty():
		id = zone.world_maps[0]
	if id.is_empty():
		var known := world_map_ids()
		id = known[0] if not known.is_empty() else &""
	return _world_maps.find(id, false) as WgWorldMap if not id.is_empty() else null


## The player's cell on world map `id`, as the reference: the one a script
## set, else its zone's (the last with a banner, else the current one)
## `position`, else the zone's first cell on the world map of the last zone
## entered that has one, else (0, 0). (-1, -1) on a world map not the
## player's.
func player_cell(id: StringName) -> Vector2i:
	var shown := player_world_map()
	if shown == null or shown.id != id:
		return Vector2i(-1, -1)
	if _position != Vector2i(-1, -1):
		return _position
	var zone_id := _master_zone if not _master_zone.is_empty() else _zone
	var zone := _catalog.find(zone_id, false) as WgZone if not zone_id.is_empty() else null
	if zone == null:
		return Vector2i.ZERO
	if zone.position != Vector2i(-1, -1):
		return zone.position
	var scanned := (
		_world_maps.find(_world_map, false) as WgWorldMap if not _world_map.is_empty() else shown
	)
	var cells := scanned.cells_of(zone_id) if scanned != null else ([] as Array[Vector2i])
	return cells[0] if not cells.is_empty() else Vector2i.ZERO


## Puts the player at `cell` of world map `id` (&"": its zone's) until the
## next warp.
func set_world_map_position(cell: Vector2i, id: StringName = &"") -> void:
	_position = cell
	_position_map = id


## Gives the player its zone's cell and world map back.
func reset_world_map_position() -> void:
	_position = Vector2i(-1, -1)
	_position_map = &""


## Puts a script's marker, picture `icon`, at `cell` of world map `id`;
## `origin_x` and `origin_y`: `center` on the cell's centre, `base` on its
## edge.
func add_world_map_marker(
	icon: StringName,
	id: StringName,
	cell: Vector2i,
	origin_x: StringName = &"center",
	origin_y: StringName = &"center"
) -> void:
	if not _markers.has(id):
		_markers[id] = []
	_markers[id].append({"icon": icon, "cell": cell, "origin_x": origin_x, "origin_y": origin_y})


## Takes every marker `icon` off `cell` of world map `id`.
func remove_world_map_marker(icon: StringName, id: StringName, cell: Vector2i) -> void:
	if _markers.has(id):
		_markers[id] = _markers[id].filter(
			func(marker: Dictionary) -> bool:
				return marker["icon"] != icon or marker["cell"] != cell
		)


## The script's markers on world map `id`, in the order put.
func world_map_markers(id: StringName) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	found.assign(_markers.get(id, []))
	return found


## The cells of world map `id` where `roamer` stands: those of every zone
## covering its map, row by row. Nothing is marked spotted.
func roamer_cells(roamer: WgRoamer, id: StringName) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var shown := _world_maps.find(id, false) as WgWorldMap if not id.is_empty() else null
	if shown == null or roamer == null or roamer.map.is_empty():
		return found
	for index in shown.grid.size():
		var zone_id := shown.grid[index]
		var zone := _catalog.find(zone_id, false) as WgZone if not zone_id.is_empty() else null
		if zone != null and roamer.map in zone.maps:
			found.append(Vector2i(index % shown.width, index / shown.width))
	return found


## Where `species` lives on world map `id`, as the reference: each cell of
## a zone where one of its roamers stands, marked spotted, and each of a
## zone whose tables hold it, with no condition checked. Row by row.
func habitat(species: StringName, id: StringName) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var shown := _world_maps.find(id, false) as WgWorldMap if not id.is_empty() else null
	if shown == null:
		return found
	var lives: Dictionary[StringName, bool] = {}
	for index in shown.grid.size():
		var zone_id := shown.grid[index]
		if zone_id.is_empty():
			continue
		if not lives.has(zone_id):
			lives[zone_id] = _roams_in(species, zone_id) or _lives_in(species, zone_id)
		if lives[zone_id]:
			found.append(Vector2i(index % shown.width, index / shown.width))
	return found


## Where Fly may go on world map `id` (feature 42), as the reference: the
## cells of each zone visited that has a fly point, row by row.
func fly_cells(id: StringName) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var shown := _world_maps.find(id, false) as WgWorldMap if not id.is_empty() else null
	for index in shown.grid.size() if shown != null else 0:
		if can_fly_to(shown.grid[index]):
			found.append(Vector2i(index % shown.width, index / shown.width))
	return found


## True if Fly may go to zone `id`: visited, with a fly point.
func can_fly_to(id: StringName) -> bool:
	var zone := _catalog.find(id, false) as WgZone if not id.is_empty() else null
	return zone != null and not zone.fly_point.is_empty() and is_visited(id)


## The world map that shows `species` best, as the reference: the one most
## of the zones whose tables hold it are on (the first seen on a tie, zones
## in natural order); with none, the player's. &"" if no world map.
func best_world_map(species: StringName) -> StringName:
	var counts: Dictionary[StringName, int] = {}
	for zone_id in _sorted(ids()):
		if not _lives_in(species, zone_id):
			continue
		for map_id in (_catalog.find(zone_id, false) as WgZone).world_maps:
			counts[map_id] = counts.get(map_id, 0) + 1
	var best: StringName = &""
	for map_id: StringName in counts:
		if best.is_empty() or counts[map_id] > counts[best]:
			best = map_id
	if not best.is_empty():
		return best
	var player := player_world_map()
	return player.id if player != null else &""


## What the save keeps.
func state() -> Dictionary:
	var markers := {}
	for id: StringName in _markers:
		var kept := []
		for marker: Dictionary in _markers[id]:
			var cell: Vector2i = marker["cell"]
			var saved := {
				"icon": String(marker["icon"]),
				"x": cell.x,
				"y": cell.y,
				"origin_x": String(marker["origin_x"]),
				"origin_y": String(marker["origin_y"]),
			}
			kept.append(saved)
		markers[String(id)] = kept
	return {
		"visited_zones": _texts_of(_visited_zones),
		"visited_world_maps": _texts_of(_visited_world_maps),
		"zone": String(_zone),
		"master_zone": String(_master_zone),
		"world_map": String(_world_map),
		"position": [_position.x, _position.y, String(_position_map)],
		"markers": markers,
	}


## Takes back what `state()` kept; the warp into the loaded map keeps the
## script's cell.
func restore(saved: Variant) -> void:
	reset()
	var data: Dictionary = saved if saved is Dictionary else {}
	_loaded = not data.is_empty()
	for id: Variant in _array(data, "visited_zones"):
		_visited_zones.append(StringName(str(id)))
	for id: Variant in _array(data, "visited_world_maps"):
		_visited_world_maps.append(StringName(str(id)))
	_zone = StringName(str(data.get("zone", "")))
	_master_zone = StringName(str(data.get("master_zone", "")))
	_world_map = StringName(str(data.get("world_map", "")))
	var position := _array(data, "position")
	if position.size() == 3:
		_position = Vector2i(int(position[0]), int(position[1]))
		_position_map = StringName(str(position[2]))
	var markers: Dictionary = data.get("markers") if data.get("markers") is Dictionary else {}
	for id: Variant in markers:
		for marker: Variant in markers[id] if markers[id] is Array else []:
			if marker is Dictionary:
				var kept: Dictionary = marker
				add_world_map_marker(
					StringName(str(kept.get("icon", ""))),
					StringName(str(id)),
					Vector2i(int(kept.get("x", 0)), int(kept.get("y", 0))),
					StringName(str(kept.get("origin_x", "center"))),
					StringName(str(kept.get("origin_y", "center")))
				)


## A new game: nothing visited, no script's cell nor marker.
func reset() -> void:
	_visited_zones.clear()
	_visited_world_maps.clear()
	_zone = &""
	_master_zone = &""
	_world_map = &""
	_markers.clear()
	_loaded = false
	reset_world_map_position()


## The `save_summary` hook: a game's card says where it was left by its
## zone's name, a label read when the card shows (the language then).
func save_summary(summary: Dictionary, _slot: int) -> Dictionary:
	var zone := current()
	if zone != null and not zone.name.is_empty():
		summary["place"] = zone.name
	return summary


## Shows the banner of `zone` now, whatever was shown before.
func show_banner(zone: WgZone) -> void:
	var zone_name := _texts.label(zone.name)
	_last_name = zone_name
	if banner == null or not is_instance_valid(banner):
		banner = _make_banner()
		if banner == null:
			return
	banner.show_zone(zone_name, zone.banner)
	banner_shown.emit(zone_name, zone.banner)


func _make_banner() -> WgLocationBanner:
	var path := _screens.scene_path(&"location_banner")
	var scene := (
		load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path) else null
	)
	var node := scene.instantiate() if scene != null else null
	var banner := node as WgLocationBanner
	if banner == null:
		log.error(&"zones", "location_banner: no WgLocationBanner at '%s'" % path)
		if node != null:
			node.free()
		return null
	banner.config = config
	# Under every screen: a transition or a message covers it.
	_layer.add_child(node)
	_layer.move_child(node, 0)
	return node


func _on_zone_changed(_old: StringName, new_zone: StringName) -> void:
	_pending = null
	# A zone needs no data: without any, no banner.
	var zone := _catalog.find(new_zone, false) as WgZone if not new_zone.is_empty() else null
	if zone != null:
		_visit(zone)
	if (
		zone == null
		or zone.name.is_empty()
		or not zone.shows_banner
		or _texts.label(zone.name) == _last_name
	):
		return
	_pending = zone
	_show_pending()


func _on_map_changed(_map: WgMap) -> void:
	_show_pending()


func _on_screen_closed(_screen_name: StringName) -> void:
	_show_pending()


## The zone waiting shows once no transition covers the map: the maps' own,
## or the title's fade into the game.
func _show_pending() -> void:
	if (
		_pending == null
		or _maps.is_changing
		or _screens.stack().any(func(screen: WgScreen) -> bool: return screen is WgTransition)
	):
		return
	var zone := _pending
	_pending = null
	show_banner(zone)


## The player entered `zone`, as the reference: visited, its first world
## map visited and the player's; with a banner, the zone the player's cell
## is read from.
func _visit(zone: WgZone) -> void:
	_zone = zone.id
	if zone.shows_banner:
		_master_zone = zone.id
	if zone.id not in _visited_zones:
		_visited_zones.append(zone.id)
	if not zone.world_maps.is_empty():
		_world_map = zone.world_maps[0]
		if _world_map not in _visited_world_maps:
			_visited_world_maps.append(_world_map)


## A warp: the script's cell is dropped, as the reference; but the warp into
## a loaded game's map. A crossing or a reload is no warp.
func _on_traveller_arrived(_direction: Vector2i, _point: Node2D) -> void:
	if _loaded:
		_loaded = false
	else:
		reset_world_map_position()


## True if a roamer of `species` stands on a map of zone `zone_id`: the
## first such, as the reference, is marked spotted.
func _roams_in(species: StringName, zone_id: StringName) -> bool:
	var zone := _catalog.find(zone_id, false) as WgZone
	if zone == null or encounters == null:
		return false
	for roamer in encounters.roaming.all():
		if roamer.pokemon.species == species and roamer.map in zone.maps:
			encounters.roaming.spot(roamer)
			return true
	return false


## True if a table of zone `zone_id` holds `species`.
func _lives_in(species: StringName, zone_id: StringName) -> bool:
	var zone := _catalog.find(zone_id, false) as WgZone
	if zone == null or encounters == null:
		return false
	for table_id in zone.encounters:
		var table := encounters.find(table_id)
		for entry: Dictionary in table.pokemon if table != null else []:
			if StringName(str(entry.get("species"))) == species:
				return true
	return false


func _sorted(found: Array[StringName]) -> Array[StringName]:
	found.sort_custom(
		func(a: StringName, b: StringName) -> bool: return a.naturalnocasecmp_to(b) < 0
	)
	return found


func _texts_of(ids: Array[StringName]) -> Array[String]:
	var found: Array[String] = []
	for id in ids:
		found.append(String(id))
	return found


func _array(data: Dictionary, key: String) -> Array:
	return data.get(key) if data.get(key) is Array else []


func _on_cleared() -> void:
	_last_name = ""
	_pending = null
