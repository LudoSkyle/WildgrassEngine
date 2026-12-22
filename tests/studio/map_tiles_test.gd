extends GdUnitTestSuite

# Studio's map tiles (`gm.data`, feature 22) on the tiny Studio project of
# the map tests: the importer keeps each cell's id, from map 2's file, and
# what each id draws, from Studio's `tileMetadata`; `gm.data` reads them and
# `gm.set_data` turns a cell's pictures, passage and tags.

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const StudioContext := preload("res://addons/wildgrass/studio/studio_script_context.gd")
const StudioMap := preload("res://addons/wildgrass/studio/studio_map.gd")
const StudioMapTiles := preload("res://addons/wildgrass/studio/studio_map_tiles.gd")

const ART := World.ART
## Studio's tiles of map 2, by their index: their id is 384 more.
const TILES: Array = [
	[{"globalId": ART}],
	[{"globalId": ART + 1}],
	[{"globalId": ART}, {"systemTag": 385}],
	[{"globalId": ART + 1}, {"systemTag": 392}],
	[{"globalId": ART}, {"passage": 15}],
	[{"priority": 1}, {"globalId": ART + 1}],
	[{"globalId": ART}, {"globalId": ART}, {"systemTag": 402}],
	[{"globalId": ART}, {"globalId": ART + 1}],
	[{"globalId": ART, "transformId": 8}],
	[{"globalId": ART}, {"terrainTag": 3}],
	[{"globalId": ART + 1}, {"globalId": ART + 1}, {"systemTag": 402}],
	[{"globalId": ART}, {"globalId": ART + 1}, {"systemTag": 402}],
	[{"globalId": ART}, {"globalId": ART + 1}, {"priority": 0}],
]
## Each cell's Studio tiles, by z, every one on the map as Studio lists
## them; the others' [0].
const CELLS: Dictionary = {
	Vector2i(0, 0): [2],
	Vector2i(1, 0): [0, 4],
	Vector2i(3, 0): [0, 0],
	Vector2i(1, 1): [0, 1, 0],
	Vector2i(0, 2): [6],
	Vector2i(2, 1): [2, 3],
	Vector2i(2, 2): [9, 8],
	Vector2i(3, 2): [0, 5],
	Vector2i(3, 3): [7, 10, 11],
}

var _world: World
var _gm: StudioMap


func before_test() -> void:
	_world = World.new(self)
	_gm = StudioMap.new(_world.events)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Map 2's record with Studio's tiles and cells, and its file's table: each
## cell's id that of its Studio tile, or `ids` (cell and z -> id).
func _studio(cells := CELLS, ids := {}, table := true) -> void:
	var layer_data := []
	var values := PackedInt32Array()
	values.resize(4 * 4 * 3)
	for y in 4:
		for x in 4:
			var stack: Array = cells.get(Vector2i(x, y), [0])
			layer_data.append(stack)
			for z in stack.size():
				values[x + 4 * (y + 4 * z)] = 384 + int(stack[z])
	for at: Vector3i in ids:
		values[at.x + 4 * (at.y + 4 * at.z)] = ids[at]
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/maps/map002.json",
			{
				"klass": "Map",
				"id": 2,
				"dbSymbol": "map002",
				"tiledFilename": "002 Twin",
				"tileMetadata":
				{"width": 4, "height": 4, "tileByTileId": TILES, "layerData": layer_data},
			}
		)
	)
	if not table:
		return
	var bytes := PackedByteArray()
	bytes.resize(20 + values.size() * 2)
	for at in 5:
		bytes.encode_s32(at * 4, [3, 4, 4, 3, values.size()][at])
	for at in values.size():
		bytes.encode_s16(20 + at * 2, values[at])
	var file := FileAccess.open(_world.data + "Map002.rxdata", FileAccess.WRITE)
	file.store_buffer(
		Writer.bytes_of(
			{"class": "RPG::Map", "data": {"class": "Table", "dumped": bytes}, "events": {}}
		)
	)
	file.close()


## The tile `node` shows on `cell` of the map shown, as `tile_of()`.
func _shown(node: String, cell: Vector2i) -> Vector4i:
	var map := _world.maps.current
	var layer := map.find_children(node, "TileMapLayer", true, false)[0] as TileMapLayer
	return _world.tiles.tile_of(cell, layer)


func _unsupported() -> Array:
	return _world.logged.filter(func(line: String) -> bool: return "not handled yet" in line)


func test_the_import_keeps_each_cell_s_id_and_what_each_id_draws() -> void:
	_studio()
	var map := _world.import_map("map002")
	assert_array(_world.importer.problems).is_empty()
	assert_that(StudioMapTiles.size_of(map)).is_equal(Vector3i(4, 4, 3))
	(
		assert_array(
			[
				_gm.data(0, 0, 0),
				_gm.data(3, 0, 1),
				_gm.data(1, 1, 1),
				_gm.data(2, 2, 1),
				_gm.data(2, 2, 2),
				_gm.data(3, 3, 0)
			]
		)
		. is_equal([386, 384, 385, 392, 0, 391])
	)
	var art := 0
	var flipped := TileSetAtlasSource.TRANSFORM_FLIP_H
	assert_array(StudioMapTiles.tile_of(map, 392)).is_equal(
		PackedInt32Array([0, 0, 0, 0, art, 0, 0, flipped])
	)
	assert_array(StudioMapTiles.tile_of(map, 388)).is_equal(
		PackedInt32Array([15, 0, 0, 0, art, 0, 0, 0])
	)
	assert_array(StudioMapTiles.tile_of(map, 389)).is_equal(
		PackedInt32Array([0, 1, 0, 0, art, 1, 0, 0])
	)
	assert_array(StudioMapTiles.tile_of(map, 391)).is_equal(
		PackedInt32Array([0, 0, 0, 0, art, 0, 0, 0, art, 1, 0, 0])
	)
	assert_array(StudioMapTiles.tile_of(map, 393)).is_equal(
		PackedInt32Array([0, 0, 0, 3, art, 0, 0, 0])
	)
	# Id 0 draws nothing; an id the map has not, nothing known.
	assert_array(StudioMapTiles.tile_of(map, 0)).is_equal(PackedInt32Array([0, 0, 0, 0]))
	assert_array(StudioMapTiles.tile_of(map, 999)).is_empty()


func test_a_map_studio_gives_no_cells_keeps_none_and_reads_0() -> void:
	var map := _world.import_map("map002")
	assert_bool(map.has_meta(StudioMapTiles.META)).is_false()
	assert_int(_gm.data(0, 0, 0)).is_equal(0)
	_gm.set_data(0, 0, 0, 385)
	assert_int(_gm.data(0, 0, 0)).is_equal(0)
	assert_that(_shown("Ground_1", Vector2i(0, 0))).is_equal(Vector4i(0, 0, 0, 0))
	assert_array(_unsupported()).is_empty()


func test_a_map_file_unread_or_disagreeing_with_studio_s_tiles_is_reported_keeping_none() -> void:
	var cases: Array = [
		[{}, false, "map002: Studio's tiles cannot be read; gm.data reads 0"],
		[{Vector3i(0, 0, 2): 390}, true, "map002: id 390 on no Studio tile"],
		[{Vector3i(1, 1, 0): 385}, true, "map002: id 385 is two of Studio's tiles"],
		[{}, true, "map002: id 483 on no Studio tile"],
	]
	var beyond := CELLS.duplicate()
	beyond[Vector2i(1, 3)] = [99]
	for case: Array in cases:
		_world.importer.problems.clear()
		_studio(beyond if "483" in case[2] else CELLS, case[0], case[1])
		_world.import_map("map002").free()
		assert_array(_world.importer.problems).is_equal([case[2]])
		var scene := load(_world.sandbox.root + "maps/map002.tscn") as PackedScene
		var again := scene.instantiate()
		assert_bool(again.has_meta(StudioMapTiles.META)).is_false()
		again.free()


func test_studio_s_cells_not_the_map_s_size_are_reported() -> void:
	var cells := []
	cells.resize(16)
	cells.fill([0])
	var tiles := {"width": 4, "height": 4, "tileByTileId": TILES, "layerData": [[0], [0]]}
	var problems: Array[String] = []
	var table := PackedByteArray()
	table.resize(20 + 96)
	for at in 5:
		table.encode_s32(at * 4, [3, 4, 4, 3, 48][at])
	var kept := StudioMapTiles.build(
		"map002", table, tiles, func(_raw: int) -> Vector4i: return Vector4i.ZERO, {}, problems
	)
	assert_dict(kept).is_empty()
	assert_array(problems).is_equal(
		["map002: Studio's tiles are not the map's size; gm.data reads 0"]
	)
	# A table of two dimensions, or shorter than its sizes say: none read.
	tiles["layerData"] = cells
	table.encode_s32(0, 2)
	assert_dict(StudioMapTiles.build("m", table, tiles, Callable(), {}, problems)).is_empty()
	table.encode_s32(0, 3)
	(
		assert_dict(StudioMapTiles.build("m", table.slice(0, 100), tiles, Callable(), {}, problems))
		. is_empty()
	)
	assert_int(problems.size()).is_equal(3)


func test_set_data_turns_the_cell_s_picture_into_the_id_s_as_the_soot_floor() -> void:
	_studio()
	_world.import_map("map002")
	_gm.set_data(3, 0, 0, 385)
	assert_int(_gm.data(3, 0, 0)).is_equal(385)
	assert_that(_shown("Ground_1", Vector2i(3, 0))).is_equal(Vector4i(0, 1, 0, 0))
	# Its neighbours and its other layer as they were.
	assert_int(_gm.data(3, 0, 1)).is_equal(384)
	assert_that(_shown("Ground_1", Vector2i(2, 0))).is_equal(Vector4i(0, 0, 0, 0))
	# The same id again: nothing.
	_gm.set_data(3, 0, 0, 385)
	assert_that(_shown("Ground_1", Vector2i(3, 0))).is_equal(Vector4i(0, 1, 0, 0))
	# Two pictures alike, each on its own layer: each turns once, the
	# lowest first, as Studio stacks them.
	_gm.set_data(0, 2, 0, 395)
	assert_that(_shown("Bridge_2*", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	assert_that(_shown("Ground_1", Vector2i(0, 2))).is_equal(Vector4i(0, 0, 0, 0))
	_gm.set_data(0, 2, 0, 394)
	assert_that(_shown("Bridge_2*", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	assert_that(_shown("Ground_1", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	assert_array(_unsupported()).is_empty()


func test_a_tile_below_turns_the_layer_below_one_above_the_layer_above() -> void:
	# Ground_1 and Bridge_2 show the same picture, one tile each.
	_studio(CELLS.merged({Vector2i(0, 2): [0, 0]}, true))
	_world.import_map("map002")
	_gm.set_data(0, 2, 0, 385)
	assert_that(_shown("Ground_1", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	assert_that(_shown("Bridge_2*", Vector2i(0, 2))).is_equal(Vector4i(0, 0, 0, 0))
	_gm.set_data(0, 2, 1, 385)
	assert_that(_shown("Bridge_2*", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	# A tile repeating the picture of one above: the layer it shows on.
	_gm.set_data(0, 2, 0, 384)
	_gm.set_data(0, 2, 1, 384)
	_gm.set_data(0, 2, 0, 385)
	assert_that(_shown("Ground_1", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	assert_array(_unsupported()).is_empty()


func test_a_tile_repeating_a_picture_of_those_above_turns_the_top_layer_left() -> void:
	# Top_5 over Ground_1, three tiles of their picture: the tiles above
	# take them in turn, the lowest the top layer again.
	_studio(CELLS.merged({Vector2i(1, 1): [0, 0, 0], Vector2i(2, 3): [1]}, true))
	_world.import_map("map002")
	_gm.set_data(1, 1, 0, 385)
	assert_that(_shown("Top_5", Vector2i(1, 1))).is_equal(Vector4i(0, 1, 0, 0))
	assert_that(_shown("Ground_1", Vector2i(1, 1))).is_equal(Vector4i(0, 0, 0, 0))
	assert_array(_unsupported()).is_empty()


func test_a_tile_s_pictures_turn_from_its_lowest_layer_up_each_on_its_own() -> void:
	# Ground_1 under Bridge_2: the pictures of tile 7, its lowest first.
	var cells := {Vector2i(0, 2): [7], Vector2i(1, 2): [12], Vector2i(2, 3): [6]}
	_studio(CELLS.merged(cells, true))
	_world.import_map("map002")
	_world.tiles.set_tile(Vector2i(0, 2), _layer("Bridge_2*"), Vector4i(0, 1, 0, 0))
	# The same pictures by another id: each stays.
	_gm.set_data(0, 2, 0, 396)
	assert_that(_shown("Ground_1", Vector2i(0, 2))).is_equal(Vector4i(0, 0, 0, 0))
	assert_that(_shown("Bridge_2*", Vector2i(0, 2))).is_equal(Vector4i(0, 1, 0, 0))
	assert_array(_unsupported()).is_empty()
	# Two pictures alike, one layer showing it: one turns, one is told.
	_gm.set_data(2, 3, 0, 394)
	assert_that(_shown("Ground_1", Vector2i(2, 3))).is_equal(Vector4i(0, 1, 0, 0))
	assert_array(_unsupported()).is_equal(
		["WARN not handled yet: Studio's tile 394, the old one not drawn there"]
	)


func test_set_data_turns_the_cell_s_passage_and_tags_with_its_pictures() -> void:
	_studio()
	_world.import_map("map002")
	var tag_source := _shown("SystemTags", Vector2i(0, 0)).x
	assert_that(_shown("SystemTags", Vector2i(0, 0))).is_equal(Vector4i(tag_source, 1, 0, 0))
	_gm.set_data(0, 0, 0, 387)
	assert_that(_shown("Ground_1", Vector2i(0, 0))).is_equal(Vector4i(0, 1, 0, 0))
	# Tag 392, the eighth after "empty": the tileset's second row.
	assert_that(_shown("SystemTags", Vector2i(0, 0))).is_equal(Vector4i(tag_source, 0, 1, 0))
	assert_bool(_world.tiles.is_solid(Vector2i(1, 0))).is_true()
	# The wall is layer 1's: the ground below has none.
	_gm.set_data(1, 0, 1, 385)
	assert_that(_shown("Passages", Vector2i(1, 0))).is_equal(StudioMap.NONE)
	assert_bool(_world.tiles.is_solid(Vector2i(1, 0))).is_false()
	assert_that(_shown("TerrainTags", Vector2i(2, 2)).x).is_not_equal(-1)
	_gm.set_data(2, 2, 0, 384)
	assert_that(_shown("TerrainTags", Vector2i(2, 2))).is_equal(StudioMap.NONE)
	# The flipped picture of layer 1 stays.
	assert_that(_shown("Flip_1", Vector2i(2, 2)).w).is_equal(TileSetAtlasSource.TRANSFORM_FLIP_H)
	# The top layer's tag is the cell's: layer 1's gone, layer 0's shows.
	_world.tiles.set_tile(Vector2i(2, 1), _layer("SystemTags"), Vector4i(tag_source, 0, 1, 0))
	_gm.set_data(2, 1, 1, 384)
	assert_that(_shown("SystemTags", Vector2i(2, 1))).is_equal(Vector4i(tag_source, 1, 0, 0))
	assert_that(_shown("Roof", Vector2i(2, 1))).is_equal(Vector4i(0, 0, 0, 0))
	# Back to the first: its tag again.
	_gm.set_data(0, 0, 0, 386)
	assert_that(_shown("SystemTags", Vector2i(0, 0))).is_equal(Vector4i(tag_source, 1, 0, 0))
	assert_array(_unsupported()).is_empty()


func _layer(node: String) -> TileMapLayer:
	return _world.maps.current.find_children(node, "TileMapLayer", true, false)[0]


func test_what_set_data_cannot_draw_is_reported_the_id_read_changed() -> void:
	_studio()
	_world.import_map("map002")
	# An id the map has not: read, not drawn.
	_gm.set_data(2, 0, 0, 999)
	assert_int(_gm.data(2, 0, 0)).is_equal(999)
	assert_that(_shown("Ground_1", Vector2i(2, 0))).is_equal(Vector4i(0, 0, 0, 0))
	# From it: read, not drawn, told once.
	_gm.set_data(2, 0, 0, 384)
	assert_int(_gm.data(2, 0, 0)).is_equal(384)
	assert_that(_shown("Ground_1", Vector2i(2, 0))).is_equal(Vector4i(0, 0, 0, 0))
	# Another priority: drawn at the old.
	_gm.set_data(3, 1, 0, 389)
	assert_that(_shown("Ground_1", Vector2i(3, 1))).is_equal(Vector4i(0, 1, 0, 0))
	# More pictures than the old: the first drawn.
	_gm.set_data(0, 3, 0, 391)
	assert_that(_shown("Ground_1", Vector2i(0, 3))).is_equal(Vector4i(0, 0, 0, 0))
	# A tag a bridge's layer gives: left. One picture less: the upper gone.
	var tag := _shown("SystemTags", Vector2i(0, 2))
	_gm.set_data(0, 2, 0, 384)
	assert_that(_shown("SystemTags", Vector2i(0, 2))).is_equal(tag)
	assert_that(_shown("Ground_1", Vector2i(0, 2))).is_equal(Vector4i(0, 0, 0, 0))
	assert_that(_shown("Bridge_2*", Vector2i(0, 2))).is_equal(StudioMap.NONE)
	# The old picture no layer shows any more.
	_gm.set_data(3, 0, 0, 385)
	_gm.set_data(3, 0, 1, 385)
	# A map without the special layer: the tag left.
	_layer("TerrainTags").free()
	_gm.set_data(2, 2, 0, 384)
	(
		assert_array(_unsupported())
		. is_equal(
			[
				"WARN not handled yet: Studio's tile 999, none such on this map: drawn as before",
				"WARN not handled yet: Studio's tile 389 of another priority: drawn at the old",
				"WARN not handled yet: Studio's tile 391, more pictures: drawn in part",
				"WARN not handled yet: Studio's SystemTags of 0: another layer carries it",
				"WARN not handled yet: Studio's tile 385, the old one not drawn there",
				"WARN not handled yet: Studio's TerrainTags of 0: the map has no such layer",
			]
		)
	)


func test_off_the_map_gm_data_reads_0_and_set_data_does_nothing() -> void:
	_studio()
	_world.import_map("map002")
	for at: Vector3i in [
		Vector3i(-1, 0, 0), Vector3i(4, 0, 0), Vector3i(0, 4, 0), Vector3i(0, 0, 3)
	]:
		assert_int(_gm.data(at.x, at.y, at.z)).is_equal(0)
		_gm.set_data(at.x, at.y, at.z, 385)
	# A layer below 0 is no other cell's.
	assert_int(_gm.data(1, 1, -1)).is_equal(0)
	_gm.set_data(1, 1, -1, 386)
	assert_int(_gm.data(1, 1, 2)).is_equal(384)
	assert_array(_unsupported()).is_empty()
	_world.maps.current = null
	assert_int(_gm.data(0, 0, 0)).is_equal(0)
	_gm.set_data(0, 0, 0, 385)


func test_the_map_shown_again_has_studio_s_tiles_back() -> void:
	_studio()
	var map := _world.import_map("map002")
	_gm.set_data(3, 0, 0, 385)
	var scene := load(_world.sandbox.root + "maps/map002.tscn") as PackedScene
	var again := scene.instantiate() as WgMap
	_world.maps.host.add_child(again)
	assert_array(StudioMapTiles.ids_of(again).slice(0, 4)).is_equal(
		PackedInt32Array([386, 384, 384, 384])
	)
	map.queue_free()
	_world.maps.current = again
	assert_that(_shown("Ground_1", Vector2i(3, 0))).is_equal(Vector4i(0, 0, 0, 0))


func test_a_map_away_from_the_origin_turns_its_own_cell() -> void:
	_studio()
	var map := _world.import_map("map002")
	map.position = Vector2(32, 16)
	_gm.set_data(3, 0, 0, 385)
	var ground := _layer("Ground_1")
	assert_that(ground.get_cell_atlas_coords(Vector2i(3, 0))).is_equal(Vector2i(1, 0))
	assert_that(ground.get_cell_atlas_coords(Vector2i(1, 0))).is_equal(Vector2i(0, 0))
	assert_array(_unsupported()).is_empty()


func test_get_tile_reads_the_highest_tile_and_detect_invalid_tile_finds_it_in_a_zone() -> void:
	_studio()
	_world.import_map("map002")
	(
		assert_array(
			[
				_gm.get_tile(0, 0),
				_gm.get_tile(1, 0),
				_gm.get_tile(1, 1),
				_gm.get_tile(2, 2),
				_gm.get_tile(1, 3),
				_gm.get_tile(-1, 0)
			]
		)
		. is_equal([386, 388, 384, 392, _gm.data(1, 3, 0), 0])
	)
	var context := StudioContext.new()
	context._events_ref = weakref(_world.events)
	(
		assert_array(
			[
				# The zone's last column and row are in, the next out.
				context.detect_invalid_tile(1, 1, 2, 2, 392),
				context.detect_invalid_tile(1, 1, 1, 2, 392),
				context.detect_invalid_tile(1, 1, 2, 1, 392),
				context.detect_invalid_tile(0, 0, 1, 1, 386),
				context.detect_invalid_tile(0, 2, 1, 1, 390),
				# Under another tile, not seen.
				context.detect_invalid_tile(1, 1, 1, 1, 385)
			]
		)
		. is_equal([true, false, false, true, true, false])
	)
