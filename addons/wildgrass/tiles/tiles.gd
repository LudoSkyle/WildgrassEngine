## What a cell is made of: what blocks it on each level, the edges between
## cells, and named tile data. Read straight from the TileSets of the maps
## shown.
class_name WgTilesService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _KeptTiles := preload("res://addons/wildgrass/tiles/kept_tiles.gd")

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## Edges are looked for this far on each side of a border, in pixels.
const EDGE_PROBE := 2.0
## Tile data that hides the data of the tiles below.
const COVERS := &"covers"
const DECIDES := &"decides"

## The tile changes kept (`keep_tile()`, feature 42), with their save part.
var kept: _KeptTiles

var _log: _Log
var _config: _ConfigRegistry
var _hooks: _Hooks
var _maps: _Maps
## TileSet -> how many cells away a tile's polygons can reach. Emptied when a
## map leaves, so TileSets are not kept alive.
var _reach: Dictionary[TileSet, int] = {}
## A map's tile layers, top first, as `_layers_from_top()` finds them: asked
## for each cell looked at (several times for a step), found once per map.
## Emptied when a map leaves; `forget_layers()` for a game changing them.
var _layers: Dictionary = {}
## What `is_solid()` and `has_edge()` found, by cell: the maps' tiles do
## not change but by `forget_layers()`.
var _solid: Dictionary[Vector3i, bool] = {}
## data name -> cell -> what `data()` found.
var _data: Dictionary[StringName, Dictionary] = {}
var _edges: Dictionary[String, bool] = {}
## The maps whose children are watched. Untyped: a map freed stays a key.
var _watched: Dictionary = {}
## "map id:bit" -> its layers with tiles colliding on that bit.
var _colliding: Dictionary[String, Array] = {}
## "TileSet id:bit" -> the physics layers on that collision bit.
var _physics: Dictionary[String, Array] = {}
## "TileSet id:name" -> the index of that custom data layer, or -1.
var _data_index: Dictionary[String, int] = {}
## The lengths refused (`length()`), each logged once.
var _refused: Dictionary[String, bool] = {}


## A length in pixels a game may set, for cells of `cell` pixels: `pixels`
## when 0 or more; -1, `share` of the cell, rounded to whole pixels.
static func length_in(cell: float, pixels: float, share: float) -> float:
	return pixels if pixels >= 0.0 else roundf(cell * share)


func _init(logger: _Log, config: _ConfigRegistry, hooks: _Hooks, maps: _Maps) -> void:
	_log = logger
	_config = config
	_hooks = hooks
	_maps = maps
	kept = _KeptTiles.new(logger)
	_hooks.add(&"map_leaving", &"wildgrass_tiles", _forget_map)
	_hooks.add(&"map_built", &"wildgrass_tiles", _prepare)
	_maps.cleared.connect(forget_layers)
	_maps.neighbours_loaded.connect(_forget_cells)
	# A method, not a function of its own: one would hold the service, the
	# maps holding it, and neither would ever be freed.
	_maps.map_changed.connect(_on_map_changed)


func _on_map_changed(_map: WgMap) -> void:
	_forget_cells()


## The side of a cell, in pixels.
func tile_size() -> int:
	return _tile_size()


## As `length_in()` for the map's cells. Any negative other than -1 is
## refused: a problem logged once for `what`, the cell's share used.
func length(pixels: float, share: float, what: String) -> float:
	if pixels < 0.0 and pixels != -1.0 and not _refused.has(what):
		_refused[what] = true
		_log.warn(
			&"tiles", "%s must be -1 or at least 0, got %s; it follows the cell" % [what, pixels]
		)
	return length_in(tile_size(), pixels, share)


## The world cell holding `global_position`.
func cell_of(global_position: Vector2) -> Vector2i:
	return Vector2i((global_position / _tile_size()).floor())


## The global position of the centre of `cell`.
func center_of(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * _tile_size()


## True if a tile's solid polygon covers the centre of `cell` on `level`, or
## if no map is shown there.
func is_solid(cell: Vector2i, level := 0) -> bool:
	if not _has_level(level):
		return true
	var key := Vector3i(cell.x, cell.y, level)
	var known: Variant = _solid.get(key)
	if known != null:
		return known
	var point := center_of(cell)
	var map := _maps.map_at(point)
	var solid := map == null or _covered(map, point, _config_of().solid_layers[level])
	_solid[key] = solid
	return solid


## True if an edge stands on `level` between `cell` and the next cell in
## `direction`.
func has_edge(cell: Vector2i, direction: Vector2i, level := 0) -> bool:
	if not _valid_direction(direction) or not _has_level(level):
		return false
	var key := "%d,%d,%d,%d,%d" % [cell.x, cell.y, direction.x, direction.y, level]
	var known: Variant = _edges.get(key)
	if known != null:
		return known
	var layer: int = _config_of().edge_layers[level]
	var border := center_of(cell) + Vector2(direction) * _tile_size() * 0.5
	var edge := false
	for point: Vector2 in [
		border - Vector2(direction) * EDGE_PROBE, border + Vector2(direction) * EDGE_PROBE
	]:
		var map := _maps.map_at(point)
		if map != null and _covered(map, point, layer):
			edge = true
			break
	_edges[key] = edge
	return edge


## True if a walker on `level` can step from `cell` into the next cell in
## `direction`: a map is shown there, with a floor on the level the walker
## ends on, nothing solid, no edge between on either level; then the
## `can_step` filter hook has its say.
func can_step(cell: Vector2i, direction: Vector2i, level := 0, walker: Node = null) -> bool:
	if not _valid_direction(direction) or not _has_level(level):
		return false
	var target := cell + direction
	var next := level_after(cell, direction, level)
	var allowed: bool = (
		_maps.map_at(center_of(target)) != null
		and _has_level(next)
		and (next == 0 or data(target, &"floor") == next)
		and not is_solid(target, next)
		and not has_edge(cell, direction, level)
		and (next == level or not has_edge(cell, direction, next))
	)
	return bool(_hooks.filter(&"can_step", allowed, [cell, direction, level, walker]))


## True if the next cell in `direction` is a ledge a walker on `level` jumps
## that way: its `jump` data is `direction`, and it is solid on that level or
## the walker is on the ground (an open ledge is the ground's: a deck above
## it is walked over).
func is_ledge(cell: Vector2i, direction: Vector2i, level := 0) -> bool:
	return (
		_valid_direction(direction)
		and data(cell + direction, &"jump") == direction
		and (level == 0 or is_solid(cell + direction, level))
	)


## True if a walker on `level` in `cell` can jump the ledge next to it in
## `direction` (see `is_ledge`): reached, with no edge between them, solid
## (a ledge drawn as a wall) or a cell it could step into (one closed on its
## far side, as Studio's); then landed beyond it, a cell with a floor on the
## level it ends on and nothing solid (off the maps is solid). The edge
## between the ledge and the landing is the ledge's lip: jumped over. The
## `can_step` filter hook has its say, for the ledge to the landing.
func can_jump(cell: Vector2i, direction: Vector2i, level := 0, walker: Node = null) -> bool:
	if not is_ledge(cell, direction, level) or not _has_level(level):
		return false
	var ledge := cell + direction
	if has_edge(cell, direction, level):
		return false
	if not is_solid(ledge, level) and not can_step(cell, direction, level, walker):
		return false
	var landing := ledge + direction
	var next := level_after(ledge, direction, level)
	var allowed: bool = (
		_has_level(next)
		and (next == 0 or data(landing, &"floor") == next)
		and not is_solid(landing, next)
	)
	return bool(_hooks.filter(&"can_step", allowed, [ledge, direction, level, walker]))


## The level of a walker on `level` once it steps from `cell` in `direction`.
## Stepping onto a ramp takes it to the ramp's floor; stepping off a ramp onto
## a cell without that floor takes it back to the ground.
func level_after(cell: Vector2i, direction: Vector2i, level := 0) -> int:
	var target := cell + direction
	if data(target, &"ramp") == true:
		var up: Variant = data(target, &"floor")
		return up if up is int and up > 0 else level
	if level > 0 and data(cell, &"ramp") == true and data(target, &"floor") != level:
		return 0
	return level


## The tile data `data_name` of `cell`: the first tile from the top that sets
## it (a value other than its type's default, or its name in the tile's
## `decides`) decides; a tile that sets `covers` hides the tiles below.
## Unset: the type's default, or null if no TileSet of the cell has that
## data.
func data(cell: Vector2i, data_name: StringName) -> Variant:
	var known: Dictionary = _data.get_or_add(data_name, {})
	if known.has(cell):
		return known[cell]
	var found: Variant = _read_data(cell, data_name)[0]
	known[cell] = found
	return found


## The layer whose tile decides the data `data_name` of `cell`, as `data()`
## reads it; null if none sets it.
func layer_at(cell: Vector2i, data_name: StringName) -> TileMapLayer:
	return _read_data(cell, data_name)[1]


## Turns the tiles of `cell` into others: each, from the top, whose tile
## data `data_name` (a Vector2i, an offset in its atlas) is set becomes the
## tile that far from it, of the same source and alternative, as a cracked
## floor its hole, its tag and its picture both (feature 36); a tile that
## sets `covers` hides those below, as for `data()`. Read again at once.
## False if none sets it.
## Not kept: the map shown again has its tiles back.
func turn_tile(cell: Vector2i, data_name: StringName) -> bool:
	var point := center_of(cell)
	var map := _maps.map_at(point)
	if map == null:
		return false
	var turned := false
	for layer: TileMapLayer in _layers_of(map):
		var tile := layer.get_cell_tile_data(layer.local_to_map(layer.to_local(point)))
		if tile == null:
			continue
		var offset: Variant = (
			tile.get_custom_data(data_name)
			if _data_index_of(layer.tile_set, data_name) != -1
			else null
		)
		if offset is Vector2i and offset != Vector2i.ZERO:
			var by := offset as Vector2i
			_put(layer, point, tile_of(cell, layer) + Vector4i(0, by.x, by.y, 0))
			turned = true
		if _data_index_of(layer.tile_set, COVERS) != -1 and tile.get_custom_data(COVERS) == true:
			break
	if turned:
		forget_layers()
	return turned


## The tile layers of the map on `cell`, top first, as `data()` reads them;
## none off the maps.
func layers_at(cell: Vector2i) -> Array[TileMapLayer]:
	var map := _maps.map_at(center_of(cell))
	return _layers_of(map).duplicate() if map != null else [] as Array[TileMapLayer]


## The tile `layer` shows on `cell`: (its source, its atlas coords x and y,
## its alternative); (-1, -1, -1, -1) for none.
func tile_of(cell: Vector2i, layer: TileMapLayer) -> Vector4i:
	var at := layer.local_to_map(layer.to_local(center_of(cell)))
	var coords := layer.get_cell_atlas_coords(at)
	return Vector4i(
		layer.get_cell_source_id(at), coords.x, coords.y, layer.get_cell_alternative_tile(at)
	)


## Puts `tile` (as `tile_of()` gives it; a source below 0 empties the cell)
## on `cell` of `layer`, as `turn_tile()` turns one. Read again at once.
## Not kept: the map shown again has its tiles back (`keep_tile()` keeps
## it).
func set_tile(cell: Vector2i, layer: TileMapLayer, tile: Vector4i) -> void:
	_put(layer, center_of(cell), tile)
	forget_layers()


## As `set_tile()` on the layer named `layer_name` of the map on `cell`,
## and kept (feature 42): each time that map is built again, by a warp, as
## a neighbour or by a load, its layer shows the tile; the save keeps it.
## False, and nothing kept, off the maps or with no such layer.
func keep_tile(cell: Vector2i, layer_name: String, tile: Vector4i) -> bool:
	var map := _maps.map_at(center_of(cell))
	var layer := _KeptTiles.layer_named(map, layer_name) if map != null else null
	if layer == null:
		return false
	kept.add(
		_maps.id_of(map), layer_name, layer.local_to_map(layer.to_local(center_of(cell))), tile
	)
	set_tile(cell, layer, tile)
	return true


## `layer`'s cell under `point` shows `tile`; a source below 0 empties it,
## as Godot's `set_cell()` does.
func _put(layer: TileMapLayer, point: Vector2, tile: Vector4i) -> void:
	var at := layer.local_to_map(layer.to_local(point))
	layer.set_cell(at, tile.x, Vector2i(tile.y, tile.z), tile.w)


## [the value, the layer whose tile sets it (null: none)].
func _read_data(cell: Vector2i, data_name: StringName) -> Array:
	var point := center_of(cell)
	var map := _maps.map_at(point)
	if map == null:
		return [null, null]
	var fallback: Variant = null
	var known := false
	for layer: TileMapLayer in _layers_of(map):
		var tile := layer.get_cell_tile_data(layer.local_to_map(layer.to_local(point)))
		if tile == null:
			continue
		var index := _data_index_of(layer.tile_set, data_name)
		if index != -1:
			var type := layer.tile_set.get_custom_data_layer_type(index)
			# Null turned into a String is "<null>", not the empty text an
			# unset tile answers.
			var default: Variant = "" if type == TYPE_STRING else type_convert(null, type)
			if not known:
				known = true
				fallback = default
			var value: Variant = tile.get_custom_data_by_layer_id(index)
			if value != default or _decides(layer.tile_set, tile, data_name):
				return [value, layer]
		if _data_index_of(layer.tile_set, COVERS) != -1:
			var covers: Variant = tile.get_custom_data(COVERS)
			if covers is bool and covers:
				break
	return [fallback, null]


## Whether `tile` answers for `data_name` even at its default: its name in
## the tile's `decides`.
func _decides(tile_set: TileSet, tile: TileData, data_name: StringName) -> bool:
	var index := _data_index_of(tile_set, DECIDES)
	if index == -1:
		return false
	var names: Variant = tile.get_custom_data_by_layer_id(index)
	return names is PackedStringArray and String(data_name) in names


func _covered(map: WgMap, point: Vector2, layer_number: int) -> bool:
	var bit := 1 << (layer_number - 1)
	for layer: TileMapLayer in _colliding_layers(map, bit):
		if _layer_covers(layer, point, bit):
			return true
	return false


## `map`'s layers, top first, with a tile whose polygons are on collision
## `bit`: the others (most of a map's, its pictures) never block, and are
## not looked at again. Found once per map and bit.
func _colliding_layers(map: WgMap, bit: int) -> Array[TileMapLayer]:
	var key := "%d:%d" % [map.get_instance_id(), bit]
	if _colliding.has(key):
		return _colliding[key]
	var found: Array[TileMapLayer] = []
	for layer: TileMapLayer in _layers_of(map):
		if not layer.collision_enabled:
			continue
		var physics := _physics_of(layer.tile_set, bit)
		if physics.is_empty():
			continue
		for used: Vector2i in layer.get_used_cells():
			var tile := layer.get_cell_tile_data(used)
			if (
				tile != null
				and physics.any(
					func(index: int) -> bool: return tile.get_collision_polygons_count(index) > 0
				)
			):
				found.append(layer)
				break
	_colliding[key] = found
	return found


## True if a polygon of `layer`, on a physics layer with `bit`, covers `point`.
func _layer_covers(layer: TileMapLayer, point: Vector2, bit: int) -> bool:
	var tile_set := layer.tile_set
	var physics := _physics_of(tile_set, bit)
	if physics.is_empty():
		return false
	var local := layer.to_local(point)
	var center := layer.local_to_map(local)
	var reach := _reach_of(tile_set)
	for x in range(center.x - reach, center.x + reach + 1):
		for y in range(center.y - reach, center.y + reach + 1):
			var anchor := Vector2i(x, y)
			var tile := layer.get_cell_tile_data(anchor)
			if tile == null:
				continue
			var at := _untransform(
				local - layer.map_to_local(anchor), layer.get_cell_alternative_tile(anchor)
			)
			for index: int in physics:
				for polygon in tile.get_collision_polygons_count(index):
					if Geometry2D.is_point_in_polygon(
						at, tile.get_collision_polygon_points(index, polygon)
					):
						return true
	return false


## `offset` seen from the untransformed tile of a flipped or turned cell.
static func _untransform(offset: Vector2, alternative: int) -> Vector2:
	var result := offset
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_V:
		result.y = -result.y
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_H:
		result.x = -result.x
	if alternative & TileSetAtlasSource.TRANSFORM_TRANSPOSE:
		result = Vector2(result.y, result.x)
	return result


## A map leaves: what was found of it goes.
func _forget_map(map: WgMap) -> void:
	_reach.clear()
	_layers.erase(map)
	for key: String in _colliding.keys():
		if key.begins_with("%d:" % map.get_instance_id()):
			_colliding.erase(key)
	_forget_cells()


## What was found cell by cell goes: maps came or went, a cell is another's.
func _forget_cells() -> void:
	_solid.clear()
	_edges.clear()
	_data.clear()


## Forgets what it found of the maps' tiles. Done by itself when a map
## changes, a layer is added or removed, or Godot says a layer or a tile set
## changed (at the next frame); a game changing a cell, a tile's data, or
## enabling or moving a layer calls it to be seen in the same frame.
func forget_layers() -> void:
	_layers.clear()
	_colliding.clear()
	_solid.clear()
	_edges.clear()
	_data.clear()
	_physics.clear()
	_data_index.clear()


## `map`'s tile layers, top first, found once.
func _layers_of(map: WgMap) -> Array[TileMapLayer]:
	var found: Variant = _layers.get(map)
	if found == null:
		found = _layers_from_top(map)
		_layers[map] = found
		# A cell or its tile set changed (the layer says both, at the next
		# frame): the cells found again. A layer added or gone: the map's
		# layers too.
		for layer: TileMapLayer in found:
			if not layer.changed.is_connected(_forget_cells):
				layer.changed.connect(_forget_cells)
		if not _watched.has(map):
			_watched[map] = true
			map.child_entered_tree.connect(_on_map_child.bind(map, true))
			map.child_exiting_tree.connect(_on_map_child.bind(map, false))
	return found


## A child of `map` came (`entering`) or goes: a layer not known coming, or
## a known one going while its map stays, makes the map's layers found again.
func _on_map_child(node: Node, map: WgMap, entering: bool) -> void:
	if not node is TileMapLayer:
		return
	var known: bool = node in (_layers.get(map, []) as Array)
	if entering and not known or not entering and known and not map.is_queued_for_deletion():
		_forget_map(map)


## A map just built, not yet shown: its layers that block are found now,
## while the screen is covered, rather than at the first step.
func _prepare(map: Node, map_id: StringName = &"") -> void:
	if not map is WgMap:
		return
	kept.put_on(map, map_id)
	var config := _config_of()
	for layer_number: int in config.solid_layers + config.edge_layers:
		_colliding_layers(map, 1 << (layer_number - 1))


## The physics layers of `tile_set` on collision bit `bit`.
func _physics_of(tile_set: TileSet, bit: int) -> Array:
	var key := "%d:%d" % [tile_set.get_instance_id(), bit]
	if not _physics.has(key):
		var physics: Array[int] = []
		for index in tile_set.get_physics_layers_count():
			if tile_set.get_physics_layer_collision_layer(index) & bit:
				physics.append(index)
		_physics[key] = physics
	return _physics[key]


func _data_index_of(tile_set: TileSet, data_name: StringName) -> int:
	var key := "%d:%s" % [tile_set.get_instance_id(), data_name]
	if not _data_index.has(key):
		_data_index[key] = tile_set.get_custom_data_layer_by_name(data_name)
	return _data_index[key]


## How many cells away from its own the polygons of a tile of `tile_set` can
## reach: tiles of several cells reach their neighbours.
func _reach_of(tile_set: TileSet) -> int:
	if _reach.has(tile_set):
		return _reach[tile_set]
	var extent := 0.0
	for source_index in tile_set.get_source_count():
		var source := (
			tile_set.get_source(tile_set.get_source_id(source_index)) as TileSetAtlasSource
		)
		if source == null:
			continue
		for tile_index in source.get_tiles_count():
			var coords := source.get_tile_id(tile_index)
			for alternative_index in source.get_alternative_tiles_count(coords):
				var tile := source.get_tile_data(
					coords, source.get_alternative_tile_id(coords, alternative_index)
				)
				for physics in tile_set.get_physics_layers_count():
					for polygon in tile.get_collision_polygons_count(physics):
						for vertex: Vector2 in tile.get_collision_polygon_points(physics, polygon):
							extent = maxf(extent, maxf(absf(vertex.x), absf(vertex.y)))
	var cell := float(mini(tile_set.tile_size.x, tile_set.tile_size.y))
	var reach := maxi(0, ceili(extent / cell - 0.5))
	_reach[tile_set] = reach
	return reach


## The tile layers of `map`, top first: highest effective z_index, then last in
## the tree.
static func _layers_from_top(map: WgMap) -> Array[TileMapLayer]:
	var found: Array[TileMapLayer] = []
	_collect_layers(map, found)
	var order: Dictionary[TileMapLayer, int] = {}
	for index in found.size():
		order[found[index]] = index
	found.sort_custom(
		func(a: TileMapLayer, b: TileMapLayer) -> bool:
			var za := _effective_z(a)
			var zb := _effective_z(b)
			return za > zb if za != zb else order[a] > order[b]
	)
	return found


static func _collect_layers(node: Node, found: Array[TileMapLayer]) -> void:
	for child: Node in node.get_children():
		if (
			child is TileMapLayer
			and (child as TileMapLayer).enabled
			and (child as TileMapLayer).tile_set != null
		):
			found.append(child)
		_collect_layers(child, found)


static func _effective_z(item: CanvasItem) -> int:
	var z := item.z_index
	var node := item
	while node.z_as_relative and node.get_parent() is CanvasItem:
		node = node.get_parent()
		z += node.z_index
	return z


func _valid_direction(direction: Vector2i) -> bool:
	if direction in DIRECTIONS:
		return true
	_log.error(&"tiles", "%s is not up, down, left or right" % direction)
	return false


func _has_level(level: int) -> bool:
	if level >= 0 and level < _config_of().solid_layers.size():
		return true
	_log.error(&"tiles", "no level %d in the map config" % level)
	return false


func _config_of() -> WgMapConfig:
	return _config.get_config(&"map") as WgMapConfig


func _tile_size() -> int:
	return _config_of().tile_size
