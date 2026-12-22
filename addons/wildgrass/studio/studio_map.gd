## The map as Studio's scripts see it (`$game_map`, `gm`, feature 22): its
## view nudged at once by a distance in Studio's map units, 128 a cell; its
## tiles by Studio's ids (`data`). The Studio layer's; nothing of the engine
## depends on it.
extends RefCounted

const _StudioMapTiles := preload("res://addons/wildgrass/studio/studio_map_tiles.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")

## Studio's map units in a cell.
const CELL_UNITS := 128.0
## No tile: a special layer's cell left empty.
const NONE := Vector4i(-1, -1, -1, -1)

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## The reference's `autoplay`: the map's sounds again, as on arrival, the
## ride's music while it rides (feature 36).
func autoplay() -> void:
	var events: WgEventsService = _events.get_ref()
	if events != null and events.audio != null:
		events.audio.play_map_sounds()


## The reference's `system_tag_here?`: true if the current map's cell (`x`,
## `y`), counted from its origin, has the system tag `tag`
## (`SystemTags.RClimb`).
func system_tag_here(x: int, y: int, tag: int) -> bool:
	var events: WgEventsService = _events.get_ref()
	if events == null or events.maps.traveller == null:
		return false
	var origin := events.map_origin_of(events.maps.traveller)
	return _StudioTileData.system_tag_at(events.tiles, origin + Vector2i(x, y)) == tag


func scroll_up(distance: float) -> void:
	_scroll(Vector2.UP, distance)


func scroll_down(distance: float) -> void:
	_scroll(Vector2.DOWN, distance)


func scroll_left(distance: float) -> void:
	_scroll(Vector2.LEFT, distance)


func scroll_right(distance: float) -> void:
	_scroll(Vector2.RIGHT, distance)


## Studio's tile id on (`x`, `y`) of the map shown, on its layer `z` (0 to
## 2), as `gm.data[x, y, z]` reads it: the reference's, as its map file
## holds it, changed by `set_data()`; 0 off the map (the reference's nil) or
## for a map imported without Studio's tiles.
func data(x: int, y: int, z: int) -> int:
	var map := _map()
	var at := _at(map, x, y, z)
	return _StudioMapTiles.ids_of(map)[at] if at >= 0 else 0


## The highest tile's id on (`x`, `y`) of the map shown (`get_tile`): its
## layer 2's, else 1's, else 0's; 0 if none.
func get_tile(x: int, y: int) -> int:
	for z: int in [2, 1, 0]:
		var id := data(x, y, z)
		if id > 0:
			return id
	return 0


## True if tile `id` is the highest of a cell of the zone `width` by
## `height` from (`x`, `y`) (`detect_invalid_tile`).
func has_tile(x: int, y: int, width: int, height: int, id: int) -> bool:
	for row in range(y, y + height):
		for column in range(x, x + width):
			if get_tile(column, row) == id:
				return true
	return false


## Puts Studio's tile `id` on (`x`, `y`) of the map shown, on its layer `z`,
## as `gm.data[x, y, z] = id`: the pictures of the tile there turn into the
## id's, and the cell's passage and tags into what its tiles now give, as
## the reference reads them (the passages together, a tag the top layer's
## first), each through `WgTilesService.set_tile()`, as a cracked floor
## turns. Not kept, as the reference reloads its map: the map shown again
## has its tiles back. Off the map, nothing. An id the map has none such
## of, of another priority, or with more pictures, or a tag a bridge's
## layer carries: the id read changes, what is drawn not wholly; reported.
func set_data(x: int, y: int, z: int, id: int) -> void:
	var events: WgEventsService = _events.get_ref()
	var map := _map()
	var at := _at(map, x, y, z)
	if at < 0:
		return
	var ids := _StudioMapTiles.ids_of(map)
	var old := ids[at]
	var before := _cell_values(map, ids, x, y)
	# The map's own ids: a packed array is shared.
	ids[at] = id
	var from := _StudioMapTiles.tile_of(map, old)
	var to := _StudioMapTiles.tile_of(map, id)
	if to.is_empty() or from.is_empty():
		var unknown := id if to.is_empty() else old
		var said := "Studio's tile %d, none such on this map: drawn as before"
		events.report_unsupported(said % unknown)
		return
	if from[1] != to[1]:
		events.report_unsupported("Studio's tile %d of another priority: drawn at the old" % id)
	var cell := events.tiles.cell_of(map.global_position) + Vector2i(x, y)
	var layers := _layers_of(events, map, cell, ids, Vector3i(x, y, z), from)
	_turn_pictures(events, cell, id, from, to, layers)
	var after := _cell_values(map, ids, x, y)
	var specials := [_StudioMapTiles.PASSAGES, _StudioMapTiles.SYSTEM_TAGS]
	specials.append(_StudioMapTiles.TERRAIN_TAGS)
	for index in specials.size():
		if before[index] != after[index]:
			_turn_special(events, map, cell, specials[index], before[index], after[index])


func _scroll(direction: Vector2, distance: float) -> void:
	var events: WgEventsService = _events.get_ref()
	var screen: WgScreenService = events.screen if events != null else null
	if screen == null:
		return
	var cell := float(events.maps.tile_size())
	screen.scroll_by(direction * distance * cell / CELL_UNITS)


## The map shown, null without one.
func _map() -> WgMap:
	var events: WgEventsService = _events.get_ref()
	return events.maps.current if events != null and events.maps != null else null


## The place of (`x`, `y`, `z`) among `map`'s ids; -1 off it.
func _at(map: WgMap, x: int, y: int, z: int) -> int:
	var size := _StudioMapTiles.size_of(map)
	if x < 0 or y < 0 or x >= size.x or y >= size.y or z >= size.z:
		return -1
	# A layer below 0: a place below 0.
	return x + size.x * (y + size.y * z)


## The pictures of `from` on `cell` become those of `to` (id `id`), each
## on its layer of `layers`; one more than `from` has, or one no layer
## shows, is reported.
func _turn_pictures(
	events: WgEventsService,
	cell: Vector2i,
	id: int,
	from: PackedInt32Array,
	to: PackedInt32Array,
	layers: Array[TileMapLayer]
) -> void:
	var new := _StudioMapTiles.pictures_of(to)
	for index in layers.size():
		if layers[index] == null:
			events.report_unsupported("Studio's tile %d, the old one not drawn there" % id)
		else:
			events.tiles.set_tile(cell, layers[index], new[index] if index < new.size() else NONE)
	if new.size() > _StudioMapTiles.pictures_of(from).size():
		events.report_unsupported("Studio's tile %d, more pictures: drawn in part" % id)


## The layer showing each picture of `from`, the tile at `at` (null for one
## none shows), as Studio stacks a cell's layers into its tiles: the tiles
## above on the layers above, a tile's pictures from its lowest layer up.
## One the layers below the tiles above show not: the top one showing it
## not taken yet, as a tile may repeat a picture of one above.
static func _layers_of(
	events: WgEventsService,
	map: WgMap,
	cell: Vector2i,
	ids: PackedInt32Array,
	at: Vector3i,
	from: PackedInt32Array
) -> Array[TileMapLayer]:
	var size := _StudioMapTiles.size_of(map)
	var layers := events.tiles.layers_at(cell)
	var found: Array[TileMapLayer] = []
	var next := 0
	for z in range(size.z - 1, at.z - 1, -1):
		var entry := from
		if z != at.z:
			entry = _StudioMapTiles.tile_of(map, ids[at.x + size.x * (at.y + size.y * z)])
		var pictures := _StudioMapTiles.pictures_of(entry)
		pictures.reverse()
		for picture in pictures:
			var shown := _showing(events, cell, layers, picture, next, found)
			if shown >= 0:
				next = shown + 1
			else:
				shown = _showing(events, cell, layers, picture, 0, found)
			if z == at.z:
				found.append(layers[shown] if shown >= 0 else null)
	found.reverse()
	return found


## The first of `layers` from `start` showing `picture` on `cell`, not one
## of `taken`; -1 for none.
static func _showing(
	events: WgEventsService,
	cell: Vector2i,
	layers: Array[TileMapLayer],
	picture: Vector4i,
	start: int,
	taken: Array[TileMapLayer]
) -> int:
	for index in range(start, layers.size()):
		if layers[index] not in taken and events.tiles.tile_of(cell, layers[index]) == picture:
			return index
	return -1


## The passage, system tag and terrain tag `ids` give (`x`, `y`) of `map`,
## as the reference reads them: the passages together, a tag the top
## layer's first.
static func _cell_values(map: WgMap, ids: PackedInt32Array, x: int, y: int) -> Array[int]:
	var size := _StudioMapTiles.size_of(map)
	var values: Array[int] = [0, 0, 0]
	for z in range(size.z - 1, -1, -1):
		var entry := _StudioMapTiles.tile_of(map, ids[x + size.x * (y + size.y * z)])
		if entry.is_empty():
			continue
		values[0] |= entry[0]
		for field: int in [1, 2]:
			if values[field] == 0:
				values[field] = entry[field + 1]
	return values


## The special layer `node` of `map` shows `to` on `cell` instead of
## `from` (a passage, a system tag, a terrain tag); one showing neither, a
## bridge's tag, is reported.
func _turn_special(
	events: WgEventsService, map: WgMap, cell: Vector2i, node: String, from: int, to: int
) -> void:
	var layer := map.get_node_or_null(node) as TileMapLayer
	var special := _StudioMapTiles.special_of(map, node)
	if layer == null:
		events.report_unsupported("Studio's %s of %d: the map has no such layer" % [node, to])
		return
	if events.tiles.tile_of(cell, layer) != _special_tile(node, special, from):
		events.report_unsupported("Studio's %s of %d: another layer carries it" % [node, to])
		return
	events.tiles.set_tile(cell, layer, _special_tile(node, special, to))


## The tile of `value` on special layer `node` (its source and columns
## `special`), as the importer paints it: a system tag from its first,
## "empty"; a passage or a terrain tag of 0, none.
static func _special_tile(node: String, special: Vector2i, value: int) -> Vector4i:
	var index := value
	if node == _StudioMapTiles.SYSTEM_TAGS:
		index = value - _StudioMapTiles.TAG_BASE
	elif value == 0:
		index = -1
	if index < 0:
		return NONE
	return Vector4i(special.x, index % special.y, index / special.y, 0)
