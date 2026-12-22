extends GdUnitTestSuite

# Studio's maps made Godot maps (feature 10 ter), on a tiny Studio project the
# tests write: a 4 × 4 map, an art tileset of two tiles, the special tilesets.
# Here: the scene, its layers and tiles, animated tiles, bridges, links. The
# sounds, events and media written beside: maps_data_test.gd; the configs
# filled in: maps_configs_test.gd.

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const StudioMapRecords := preload("res://addons/wildgrass/studio/studio_map_records.gd")
const StudioTiled := preload("res://addons/wildgrass/studio/studio_tiled.gd")

## Tiled's first gid of the animated tileset in the water maps.
const WATER := 1
const WATER_COLOURS: Array[Color] = [Color.BLUE, Color.CYAN, Color.GREEN, Color.YELLOW]

## Tags of the systemtags tileset, by their number.
const BRIDGE_UP_DOWN := World.TAGS + 402 - 384
const HEIGHT_0_TAG := World.TAGS + 424 - 384
const HEIGHT_4_TAG := World.TAGS + 428 - 384

var _world: World
var _data := ""
var _importer: StudioMaps


func before_test() -> void:
	_world = World.new(self)
	_data = _world.data
	_importer = _world.importer


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _names(node: Node) -> Array:
	return node.get_children().map(func(child: Node) -> String: return String(child.name))


func test_a_layer_s_level_is_its_last_digit_from_1_to_6_else_its_group_s() -> void:
	(
		assert_array(
			[
				StudioTiled.level_of("Tree2", 0),
				StudioTiled.level_of("Wall_6", 0),
				StudioTiled.level_of("Fence_7", 3),
				StudioTiled.level_of("Roof", 2),
				StudioTiled.level_of("Path_0", 1)
			]
		)
		. is_equal([1, 5, 3, 2, 1])
	)
	var map := _importer.tiled.read_tmx(_data + "Tiled/Maps/001 Test.tmx")
	var levels := {}
	for layer: Dictionary in map["layers"]:
		levels[layer["name"]] = layer["z"]
	# Hidden: left out; special ones read though hidden; a group "z=3" gives 2.
	assert_dict(levels).is_equal(
		{
			"Ground_1": 0,
			"Roof": 2,
			"Top_5": 4,
			"Bridge_2": 1,
			"Flip_1": 0,
			"passages": 0,
			"systemtags": 0,
			"systemtags_bridge1": 0,
			"terrain_tag": 0
		}
	)


func test_a_texture_is_its_picture_halved_the_key_colour_clear_a_faint_shadow_kept() -> void:
	var written := _importer.write_textures(["map001"])
	(
		assert_array(written.map(func(path: String) -> String: return path.get_file()))
		. contains_exactly_in_any_order(
			["art.png", "passages.png", "prio_w.png", "terrain_tag.png"]
		)
	)
	var art := Image.load_from_file(_world.sandbox.root + "maps/tiles/art.png")
	assert_that(art.get_size()).is_equal(Vector2i(32, 16))
	assert_that(art.get_pixel(3, 3)).is_equal(Color.RED)
	assert_float(art.get_pixel(18, 3).a).is_equal(0.0)
	assert_float(art.get_pixel(28, 3).a).is_equal_approx(15.0 / 255.0, 0.001)
	var settings := ConfigFile.new()
	settings.load(_world.sandbox.root + "maps/tiles/art.png.import")
	assert_bool(settings.get_value("params", "process/fix_alpha_border")).is_false()
	# Up to date: not written again.
	assert_array(_importer.write_textures(["map001"])).is_empty()


func test_the_scene_ground_under_the_entities_the_rest_among_them_the_special_layers_hidden(
) -> void:
	var map := _world.import_map()
	assert_that(map.size).is_equal(Vector2i(4, 4))
	assert_that(map.zone).is_equal(&"snowfield")
	assert_array(_names(map)).is_equal(
		[
			"Ground_1",
			"Flip_1",
			"Entities",
			"Passages",
			"TerrainTags",
			"SystemTags",
			"SystemTagsBridge1"
		]
	)
	assert_int((map.get_node(^"Ground_1") as TileMapLayer).z_index).is_equal(-1)
	assert_bool((map.get_node(^"Entities") as Node2D).y_sort_enabled).is_true()
	assert_bool((map.get_node(^"Passages") as CanvasItem).visible).is_false()
	# The ground's cell with no tile, and the hidden layer, are left out.
	assert_int((map.get_node(^"Ground_1") as TileMapLayer).get_used_cells().size()).is_equal(15)
	assert_object(map.get_node_or_null(^"Hidden_1")).is_null()
	var flipped := map.get_node(^"Flip_1") as TileMapLayer
	assert_int(flipped.get_cell_alternative_tile(Vector2i(2, 2))).is_equal(
		TileSetAtlasSource.TRANSFORM_FLIP_H
	)


func test_each_tile_hides_walkers_by_its_priority_cells_studio_decides_apart_moved() -> void:
	var entities := _world.import_map().get_node(^"Entities")
	# The roof's lone cell keeps its level, 2; on (1, 1), under a level-4 tile,
	# it takes 4; on a bridge cell, level 1 takes 3.
	assert_array(_names(entities)).is_equal(["Roof", "Roof p4", "Top_5", "Bridge_2 p3"])
	var origins := entities.get_children().map(
		func(layer: TileMapLayer) -> int: return int(layer.y_sort_origin)
	)
	assert_array(origins).is_equal([31, 63, 63, 47])
	assert_array((entities.get_node(^"Roof") as TileMapLayer).get_used_cells()).is_equal(
		[Vector2i(2, 1)]
	)
	assert_array((entities.get_node(^"Roof p4") as TileMapLayer).get_used_cells()).is_equal(
		[Vector2i(1, 1)]
	)
	assert_bool((entities.get_node(^"Top_5") as TileMapLayer).y_sort_enabled).is_true()


func test_passages_block_whole_cells_or_sides_both_ways_and_a_counter_is_data() -> void:
	_world.import_map()
	var tiles := _world.tiles
	assert_bool(tiles.is_solid(Vector2i(1, 0))).is_true()
	assert_bool(tiles.can_step(Vector2i(0, 0), Vector2i.RIGHT)).is_false()
	assert_bool(tiles.can_step(Vector2i(2, 0), Vector2i.DOWN)).is_false()
	assert_bool(tiles.can_step(Vector2i(2, 1), Vector2i.UP)).is_false()
	assert_bool(tiles.can_step(Vector2i(2, 0), Vector2i.RIGHT)).is_true()
	assert_bool(tiles.can_step(Vector2i(2, 1), Vector2i.RIGHT)).is_true()
	assert_bool(tiles.data(Vector2i(0, 1), &"counter")).is_true()
	# Painted on the cell with no tile: dropped, as Studio drops it.
	assert_bool(tiles.is_solid(Vector2i(3, 3))).is_false()
	assert_bool(tiles.can_step(Vector2i(2, 3), Vector2i.RIGHT)).is_true()


func test_system_tags_are_data_a_bridge_s_over_the_ground_s_and_terrain_tags_too() -> void:
	_world.import_map()
	var tiles := _world.tiles
	(
		assert_array(
			[
				tiles.data(Vector2i(0, 0), &"system_tag"),
				tiles.data(Vector2i(0, 0), &"ice"),
				tiles.data(Vector2i(0, 0), &"encounter")
			]
		)
		. is_equal(["ice", true, "ice"])
	)
	assert_that(tiles.data(Vector2i(1, 2), &"jump")).is_equal(Vector2i.RIGHT)
	(
		assert_array(
			[tiles.data(Vector2i(2, 3), &"system_tag"), tiles.data(Vector2i(2, 3), &"covers")]
		)
		. is_equal(["empty", true])
	)
	assert_str(tiles.data(Vector2i(0, 2), &"system_tag")).is_equal("bridge_up_down")
	assert_int(tiles.data(Vector2i(2, 2), &"terrain_tag")).is_equal(3)
	# The terrain tag is a wild group's area too (feature 31).
	assert_int(tiles.data(Vector2i(2, 2), &"encounter_area")).is_equal(3)
	assert_bool(tiles.data(Vector2i(3, 3), &"system_tag") in [null, ""]).is_true()


func test_every_system_tag_names_the_terrain_the_reference_s_groups_read() -> void:
	_world.import_map()
	var tiles := _world.tiles
	# The topmost tag decides, as the reference's: a bridge over grass, a
	# jump, the empty tag are regular ground; ice is ice.
	(
		assert_array(
			[
				tiles.data(Vector2i(0, 2), &"encounter"),
				tiles.data(Vector2i(1, 2), &"encounter"),
				tiles.data(Vector2i(2, 3), &"encounter"),
				tiles.data(Vector2i(0, 0), &"encounter")
			]
		)
		. is_equal(["regular_ground", "regular_ground", "regular_ground", "ice"])
	)
	var tags: TileSetAtlasSource = null
	var tile_set := _importer.tile_set()
	for at in tile_set.get_source_count():
		var source := tile_set.get_source(tile_set.get_source_id(at)) as TileSetAtlasSource
		if source != null and source.resource_name == "systemtags":
			tags = source
	var columns := tags.get_atlas_grid_size().x
	var named := {}
	for tag: int in [386, 388, 389, 399, 403, 405]:
		var index := tag - 384
		named[tag] = (
			tags
			. get_tile_data(Vector2i(index % columns, index / columns), 0)
			. get_custom_data("encounter")
		)
	assert_dict(named).is_equal(
		{
			386: "regular_ground",
			388: "headbutt",
			389: "grass",
			399: "pond",
			403: "puddle",
			405: "ocean"
		}
	)


func test_the_water_tags_are_water_a_waterfall_and_a_whirlpool_their_own_event() -> void:
	_world.import_map()
	var tags := _tags(_importer.tile_set())
	var water := {}
	var events := {}
	for tag: int in [399, 405, 406, 393, 394, 395, 396, 387, 445, 389, 403, 422]:
		var data := _tag_data(tags, tag)
		water[tag] = data.get_custom_data("water")
		events[tag] = data.get_custom_data("water_event")
	assert_dict(water).is_equal(
		{
			399: true,
			405: true,
			406: true,
			393: true,
			394: true,
			395: true,
			396: true,
			387: true,
			445: true,
			389: false,
			403: false,
			422: false
		}
	)
	assert_array([events[387], events[445], events[399], events[389]]).is_equal(
		["waterfall", "whirlpool", "", ""]
	)
	# The rapids push their way.
	var currents: Array = [393, 394, 395, 396, 399].map(
		func(tag: int) -> Vector2i: return _tag_data(tags, tag).get_custom_data("current")
	)
	assert_array(currents).is_equal(
		[Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.ZERO]
	)


func test_the_stairs_tags_go_their_way() -> void:
	_world.import_map()
	var tags := _tags(_importer.tile_set())
	var ways: Array = [417, 420, 418, 419, 421].map(
		func(tag: int) -> Vector2i: return _tag_data(tags, tag).get_custom_data("stairs")
	)
	assert_array(ways).is_equal(
		[Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP, Vector2i.ZERO]
	)


func test_the_bike_tags_are_no_bike_a_slope_a_cracked_floor_its_hole_rails_and_hop_spots() -> void:
	_world.import_map()
	var tags := _tags(_importer.tile_set())
	var no_bike: Array = [390, 421, 422, 389, 409].map(
		func(tag: int) -> bool: return _tag_data(tags, tag).get_custom_data("no_bike")
	)
	assert_array(no_bike).is_equal([true, true, true, false, false])
	# The swamp's border and the deep swamp, their depths.
	var swamps: Array = [421, 422, 389].map(
		func(tag: int) -> int: return _tag_data(tags, tag).get_custom_data("swamp")
	)
	assert_array(swamps).is_equal([1, 2, 0])
	(
		assert_array(
			[
				_tag_data(tags, 413).get_custom_data("slope"),
				_tag_data(tags, 414).get_custom_data("slope")
			]
		)
		. is_equal([Vector2i.DOWN, Vector2i.ZERO])
	)
	# The cracked floor turns into the hole: the next tile, wherever the
	# atlas's rows end.
	var cracked := 409 - 384
	var columns := tags.get_atlas_grid_size().x
	var from := Vector2i(cracked % columns, cracked / columns)
	var offset: Vector2i = _tag_data(tags, 409).get_custom_data("cracks_to")
	assert_object(tags.get_tile_data(from + offset, 0)).is_same(_tag_data(tags, 410))
	(
		assert_array(
			[
				_tag_data(tags, 410).get_custom_data("hole"),
				_tag_data(tags, 409).get_custom_data("hole"),
				_tag_data(tags, 410).get_custom_data("cracks_to")
			]
		)
		. is_equal([true, false, Vector2i.ZERO])
	)
	# The Acro Bike's rails, decks by their axis, and its hop spot.
	var acro := []
	for tag: int in [411, 412, 414, 402]:
		var data := _tag_data(tags, tag)
		acro.append(
			[
				data.get_custom_data("rail"),
				data.get_custom_data("floor"),
				data.get_custom_data("hop")
			]
		)
	assert_array(acro).is_equal(
		[
			[Vector2i(0, 1), 1, false],
			[Vector2i(1, 0), 1, false],
			[Vector2i.ZERO, 0, true],
			[Vector2i.ZERO, 1, false]
		]
	)


## Map 2's record with Studio's tiles: `tiles`, each [gid or 0, tag].
func _studio_tiles(tiles: Array) -> void:
	var listed := []
	for tile: Array in tiles:
		listed.append([{"globalId": tile[0], "transformId": 0}, {"systemTag": tile[1]}])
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
				"tileMetadata": {"tileByTileId": listed},
			}
		)
	)


func test_a_cracked_floor_s_picture_turns_into_the_next_of_studio_s_tiles_its_hole_s() -> void:
	_studio_tiles([[World.ART, 0], [World.ART + 1, 409], [World.ART, 410]])
	var map := _world.import_map("map002")
	var art := _importer.tile_set().get_source(0) as TileSetAtlasSource
	var cracks := [Vector2i(1, 0), Vector2i(0, 0)].map(
		func(coords: Vector2i) -> Variant:
			return art.get_tile_data(coords, 0).get_custom_data("cracks_to")
	)
	assert_array(cracks).is_equal([Vector2i(-1, 0), Vector2i.ZERO])
	# Shown, the floor's picture turns: the roof's on (2, 1).
	assert_bool(_world.tiles.turn_tile(Vector2i(2, 1), &"cracks_to")).is_true()
	var roof := map.find_children("Roof*", "TileMapLayer", true, false)[0] as TileMapLayer
	assert_that(roof.get_cell_atlas_coords(Vector2i(2, 1))).is_equal(Vector2i(0, 0))
	assert_array(_importer.problems).is_empty()


func test_a_cracked_floor_with_no_hole_next_or_one_of_another_tileset_stays_drawn_whole() -> void:
	_studio_tiles([[World.ART, 409], [World.ART + 1, 0], [World.ART, 409]])
	_world.import_map("map002")
	_studio_tiles([[World.ART, 409], [World.PASSAGES, 410]])
	_world.import_map("map002")
	var art := _importer.tile_set().get_source(0) as TileSetAtlasSource
	assert_that(art.get_tile_data(Vector2i(0, 0), 0).get_custom_data("cracks_to")).is_equal(
		Vector2i.ZERO
	)
	(
		assert_array(_importer.problems)
		. is_equal(
			[
				"map002: the cracked floor's tile 0 is followed by no hole; drawn whole",
				"map002: the cracked floor's tile 2 is followed by no hole; drawn whole",
				(
					"map002: the cracked floor's picture 1 and its hole's 3 are in two"
					+ " tilesets; drawn whole"
				),
			]
		)
	)


## The system tags' source of `tile_set`.
static func _tags(tile_set: TileSet) -> TileSetAtlasSource:
	return (
		tile_set.get_source(tile_set.get_meta(&"studio_sources")["systemtags.tsx"])
		as TileSetAtlasSource
	)


static func _tag_data(tags: TileSetAtlasSource, tag: int) -> TileData:
	var index := tag - 384
	var columns := tags.get_atlas_grid_size().x
	return tags.get_tile_data(Vector2i(index % columns, index / columns), 0)


func test_a_map_is_outside_as_its_zone_lets_the_player_fly_and_warp_out() -> void:
	assert_bool(_world.import_map().outside).is_false()
	assert_bool(_importer.records.no_warp_of(1)).is_false()
	# A map in no zone: inside.
	assert_bool(_importer.records.outside_of(2)).is_false()
	var fresh := World.new(self)
	fresh.sandbox.write_json(
		"Data/Studio/zones/zone_0.json",
		{
			"klass": "Zone",
			"id": 0,
			"dbSymbol": "snowfield",
			"maps": [1],
			"isFlyAllowed": true,
			"isWarpDisallowed": true
		}
	)
	fresh.sandbox.write_json(
		"Data/Studio/zones/zone_1.json",
		{"klass": "Zone", "id": 1, "dbSymbol": "route", "maps": [2], "isFlyAllowed": true}
	)
	# Asked first, the zones read.
	assert_bool(fresh.importer.records.outside_of(2)).is_true()
	(
		assert_bool(
			(
				StudioMapRecords
				. new(fresh.importer.records.data_folder, [] as Array[String])
				. no_warp_of(1)
			)
		)
		. is_true()
	)
	# No warp out of the snowfield: switches 20 and 21 off there.
	var snowfield := fresh.import_map()
	assert_bool(snowfield.outside).is_false()
	assert_bool(snowfield.warp_out).is_false()
	fresh.importer.import_map("map002")
	var route := (
		(load(fresh.sandbox.root + "maps/map002.tscn") as PackedScene).instantiate() as WgMap
	)
	assert_bool(route.outside).is_true()
	assert_bool(route.warp_out).is_true()
	assert_bool(fresh.importer.records.no_warp_of(1)).is_true()
	route.free()
	fresh.root.free()
	fresh.cleanup()


func test_maps_share_the_tile_set_and_what_is_missing_is_told() -> void:
	_world.import_map()
	var sources := _importer.tile_set().get_source_count()
	_importer.import_map("map002")
	assert_int(_importer.tile_set().get_source_count()).is_equal(sources)
	var twin := (
		(load(_world.sandbox.root + "maps/map002.tscn") as PackedScene).instantiate() as WgMap
	)
	assert_str((twin.get_node(^"Ground_1") as TileMapLayer).tile_set.resource_path).is_equal(
		_importer.tile_set_path()
	)
	assert_that(twin.zone).is_equal(&"")
	twin.free()
	assert_bool(_importer.import_map("map404")).is_false()
	_world.sandbox.write_json(
		"Data/Studio/maps/map005.json", {"id": 5, "tiledFilename": "005 Nowhere"}
	)
	assert_bool(_importer.import_map("map005")).is_false()
	assert_array(_importer.problems).is_equal(
		["map404: no Studio map record", "005 Nowhere.tmx: no such map"]
	)


## A tileset of four tiles, each a colour: tile 0 plays all four for 100,
## 300, 150 and 50 ms, tile 1 plays tiles 3 and 2, tile 2's animation shows a
## tile outside the picture. Two maps use it.
func _write_water() -> void:
	_world.draw_picture(
		_data + "Tiled/Assets/water.png",
		4,
		1,
		func(x: int, _y: int) -> Color: return WATER_COLOURS[x / 16]
	)
	var frames := func(tile: int, shown: Array) -> String:
		var lines := shown.map(
			func(frame: Array) -> String: return '   <frame tileid="%d" duration="%d"/>' % frame
		)
		return (
			' <tile id="%d">\n  <animation>\n%s\n  </animation>\n </tile>\n'
			% [tile, "\n".join(lines)]
		)
	var tsx := (
		'<?xml version="1.0" encoding="UTF-8"?>\n<tileset '
		+ 'version="1.10" name="water" tilewidth="32" tileheight="32" '
		+ 'tilecount="4" columns="4">\n <image '
		+ 'source="../Assets/water.png" trans="f05ba1" width="128" '
		+ 'height="32"/>\n'
	)
	tsx += (
		frames.call(0, [[0, 100], [1, 300], [2, 150], [3, 50]])
		+ frames.call(1, [[3, 100], [2, 100]])
		+ frames.call(2, [[9, 100]])
	)
	_world.sandbox.write("Data/Tiled/Tilesets/water.tsx", tsx + "</tileset>\n")
	var tmx := (
		'<?xml version="1.0" encoding="UTF-8"?>\n<map version="1.10" '
		+ 'orientation="orthogonal" renderorder="right-down" width="4" '
		+ 'height="4" tilewidth="32" tileheight="32" infinite="0">\n'
	)
	tmx += ' <tileset firstgid="%d" source="../Tilesets/water.tsx"/>\n' % WATER
	tmx += _world.csv(
		"Sea_1",
		{
			Vector2i(0, 0): WATER,
			Vector2i(1, 0): WATER | 0x80000000,
			Vector2i(2, 0): WATER + 1,
			Vector2i(3, 0): WATER + 2
		}
	)
	tmx += _world.csv("Wave_3", {Vector2i(0, 1): WATER})
	_world.sandbox.write("Data/Tiled/Maps/003 Sea.tmx", tmx + "</map>\n")
	_world.sandbox.write("Data/Tiled/Maps/004 Bay.tmx", tmx + "</map>\n")
	for id: int in [3, 4]:
		_world.sandbox.write_json(
			"Data/Studio/maps/map%03d.json" % id,
			{
				"klass": "Map",
				"id": id,
				"dbSymbol": "map%03d" % id,
				"tiledFilename": "00%d %s" % [id, "Sea" if id == 3 else "Bay"]
			}
		)


## The id of the water tileset's animated source, -1 if none.
func _animated_id() -> int:
	var tile_set := _importer.tile_set()
	for index in tile_set.get_source_count():
		var id := tile_set.get_source_id(index)
		if tile_set.get_source(id).resource_name == "water animated":
			return id
	return -1


func test_an_animated_tileset_s_frames_are_a_row_each_in_a_texture_of_their_own() -> void:
	_write_water()
	var written := _importer.write_textures(["map003"])
	(
		assert_array(written.map(func(path: String) -> String: return path.get_file()))
		. contains_exactly_in_any_order(["water.png", "water-animated.png"])
	)
	var strip := Image.load_from_file(_world.sandbox.root + "maps/tiles/water-animated.png")
	assert_that(strip.get_size()).is_equal(Vector2i(64, 32))
	var rows: Array[Array] = [[0, 1, 2, 3], [3, 2]]
	for row: int in rows.size():
		for index: int in rows[row].size():
			assert_that(strip.get_pixel(index * 16 + 8, row * 16 + 8)).is_equal(
				WATER_COLOURS[rows[row][index]]
			)
	assert_array(_importer.problems).is_equal(
		["water.tsx: tile 2's animation shows a tile outside the picture, left still"]
	)
	# Up to date: not written again.
	assert_array(_importer.write_textures(["map003"])).is_empty()


func test_an_animated_tile_plays_its_frames_for_studio_s_steps_flipped_or_not() -> void:
	_write_water()
	var map := _world.import_map("map003")
	var sea := map.get_node(^"Sea_1") as TileMapLayer
	var animated := _animated_id()
	var source := _importer.tile_set().get_source(animated) as TileSetAtlasSource
	assert_int(sea.get_cell_source_id(Vector2i(0, 0))).is_equal(animated)
	assert_that(sea.get_cell_atlas_coords(Vector2i(0, 0))).is_equal(Vector2i(0, 0))
	# Whole steps of 100 ms, at least one: 150 shows 100, 50 shows 100.
	var durations := range(source.get_tile_animation_frames_count(Vector2i(0, 0))).map(
		func(index: int) -> float:
			return snappedf(source.get_tile_animation_frame_duration(Vector2i(0, 0), index), 0.001)
	)
	assert_array(durations).is_equal([0.1, 0.3, 0.1, 0.1])
	(
		assert_array(
			[
				sea.get_cell_source_id(Vector2i(1, 0)),
				sea.get_cell_atlas_coords(Vector2i(1, 0)),
				sea.get_cell_alternative_tile(Vector2i(1, 0))
			]
		)
		. is_equal([animated, Vector2i(0, 0), TileSetAtlasSource.TRANSFORM_FLIP_H])
	)
	assert_that(sea.get_cell_atlas_coords(Vector2i(2, 0))).is_equal(Vector2i(0, 1))
	assert_int(source.get_tile_animation_frames_count(Vector2i(0, 1))).is_equal(2)
	# The tile whose animation is wrong stays still, from the tileset's source.
	assert_int(sea.get_cell_source_id(Vector2i(3, 0))).is_not_equal(animated)
	assert_that(sea.get_cell_atlas_coords(Vector2i(3, 0))).is_equal(Vector2i(2, 0))
	# Among the entities too, by its priority.
	var wave := map.get_node(^"Entities/Wave_3") as TileMapLayer
	assert_array([wave.get_cell_source_id(Vector2i(0, 1)), int(wave.y_sort_origin)]).is_equal(
		[animated, 31]
	)


func test_a_step_is_the_display_config_s_idle_frames() -> void:
	(
		assert_array(
			[
				_importer.tiled.idle_frames(),
				_importer.tiled.frame_seconds(299),
				_importer.tiled.frame_seconds(300)
			]
		)
		. is_equal([6, 0.2, 0.3])
	)
	_world.sandbox.write_json(
		"Data/configs/display_config.json", {"tilemapSettings": {"autotileIdleFrameCount": 12}}
	)
	var slower := StudioMaps.new(_data, _world.sandbox.root + "maps")
	# Steps of 200 ms: 100 shows 200, 450 shows 400.
	(
		assert_array(
			[
				slower.tiled.idle_frames(),
				slower.tiled.frame_seconds(100),
				slower.tiled.frame_seconds(450)
			]
		)
		. is_equal([12, 0.2, 0.4])
	)


func test_maps_share_the_animated_source_and_importing_again_adds_none() -> void:
	_write_water()
	_world.import_map("map003")
	var sources := _importer.tile_set().get_source_count()
	assert_bool(_importer.import_map("map004")).is_true()
	assert_int(_importer.tile_set().get_source_count()).is_equal(sources)
	_importer.save_tile_set()
	var again := StudioMaps.new(_data, _world.sandbox.root + "maps")
	again.texture_of = _importer.texture_of
	assert_bool(again.import_map("map003")).is_true()
	assert_int(again.tile_set().get_source_count()).is_equal(sources)


## A 4 × 4 map, all ground: a bridge over water on column 1, from the ramp
## (1, 0) down to the ramp (1, 3), its deck over cells solid on the ground;
## a bridge on column 2 over walkable ground; height 0 at (0, 0).
func _write_bridge() -> void:
	var ground := {}
	for y in 4:
		for x in 4:
			ground[Vector2i(x, y)] = World.ART
	var tmx := (
		'<?xml version="1.0" encoding="UTF-8"?>\n<map version="1.10" '
		+ 'orientation="orthogonal" renderorder="right-down" width="4" '
		+ 'height="4" tilewidth="32" tileheight="32" infinite="0">\n'
	)
	tmx += (
		(
			' <tileset firstgid="%d" source="../Tilesets/art.tsx"/>\n '
			+ '<tileset firstgid="%d" '
			+ 'source="../Tilesets/passages.tsx"/>\n <tileset '
			+ 'firstgid="%d" source="../Tilesets/systemtags.tsx"/>\n'
		)
		% [World.ART, World.PASSAGES, World.TAGS]
	)
	tmx += _world.csv("Ground_1", ground)
	tmx += _world.csv(
		"Deck_3",
		{
			Vector2i(1, 1): World.ART,
			Vector2i(1, 2): World.ART,
			Vector2i(2, 1): World.ART,
			Vector2i(2, 2): World.ART
		}
	)
	tmx += _world.csv(
		"passages",
		{Vector2i(1, 1): World.PASSAGES + 15, Vector2i(1, 2): World.PASSAGES + 15},
		' visible="0"'
	)
	tmx += _world.csv(
		"systemtags",
		{Vector2i(1, 0): HEIGHT_4_TAG, Vector2i(1, 3): HEIGHT_4_TAG, Vector2i(0, 0): HEIGHT_0_TAG},
		' visible="0"'
	)
	var deck := {}
	for y: int in [1, 2]:
		for x: int in [1, 2]:
			deck[Vector2i(x, y)] = BRIDGE_UP_DOWN
	tmx += _world.csv("systemtags_bridge1", deck, ' visible="0"')
	_world.sandbox.write("Data/Tiled/Maps/005 Bridge.tmx", tmx + "</map>\n")
	_world.sandbox.write_json(
		"Data/Studio/maps/map005.json",
		{"klass": "Map", "id": 5, "dbSymbol": "map005", "tiledFilename": "005 Bridge"}
	)


func test_a_bridge_s_deck_is_a_floor_its_ends_ramps_up_to_it() -> void:
	_write_bridge()
	_world.import_map("map005")
	var tiles := _world.tiles
	(
		assert_array([tiles.data(Vector2i(1, 1), &"floor"), tiles.data(Vector2i(1, 1), &"ramp")])
		. is_equal([1, false])
	)
	(
		assert_array([tiles.data(Vector2i(1, 0), &"floor"), tiles.data(Vector2i(1, 0), &"ramp")])
		. is_equal([1, true])
	)
	# Height 0 and 1 are the ground: nothing to climb.
	(
		assert_array([tiles.data(Vector2i(0, 0), &"floor"), tiles.data(Vector2i(0, 0), &"ramp")])
		. is_equal([0, false])
	)


func test_a_walker_climbs_the_ramp_crosses_the_deck_over_the_water_and_comes_down() -> void:
	_write_bridge()
	_world.import_map("map005")
	var tiles := _world.tiles
	# Onto the ramp from the ground: up on the deck's level.
	assert_bool(tiles.can_step(Vector2i(0, 0), Vector2i.RIGHT, 0)).is_true()
	assert_int(tiles.level_after(Vector2i(0, 0), Vector2i.RIGHT, 0)).is_equal(1)
	# Along the deck, over cells the ground's passages block.
	for y: int in [0, 1, 2]:
		(
			assert_bool(tiles.can_step(Vector2i(1, y), Vector2i.DOWN, 1))
			. override_failure_message("deck row %d" % y)
			. is_true()
		)
		assert_int(tiles.level_after(Vector2i(1, y), Vector2i.DOWN, 1)).is_equal(1)
	# Across the deck to its other column, but not off its side.
	assert_bool(tiles.can_step(Vector2i(1, 1), Vector2i.RIGHT, 1)).is_true()
	assert_bool(tiles.can_step(Vector2i(1, 1), Vector2i.LEFT, 1)).is_false()
	# Off the far ramp: back on the ground.
	assert_bool(tiles.can_step(Vector2i(1, 3), Vector2i.LEFT, 1)).is_true()
	assert_int(tiles.level_after(Vector2i(1, 3), Vector2i.LEFT, 1)).is_equal(0)


func test_on_the_ground_a_walker_goes_under_the_deck_where_the_ground_lets_it() -> void:
	_write_bridge()
	_world.import_map("map005")
	var tiles := _world.tiles
	assert_bool(tiles.can_step(Vector2i(3, 1), Vector2i.LEFT, 0)).is_true()
	assert_int(tiles.level_after(Vector2i(3, 1), Vector2i.LEFT, 0)).is_equal(0)
	assert_bool(tiles.can_step(Vector2i(2, 0), Vector2i.DOWN, 0)).is_true()
	# Under the deck over the water, the ground's passages hold.
	assert_bool(tiles.can_step(Vector2i(0, 1), Vector2i.RIGHT, 0)).is_false()
	assert_bool(tiles.can_step(Vector2i(2, 1), Vector2i.LEFT, 0)).is_false()


func test_the_ground_tags_name_their_particles_and_a_terrain_tag_its_set() -> void:
	_world.import_map()
	var tags := _tags(_importer.tile_set())
	var steps := {}
	var landings := {}
	var prints := []
	var no_bike := []
	for tag: int in [386, 387, 399, 403, 445, 405, 393, 389, 390, 398, 407]:
		var data := _tag_data(tags, tag)
		steps[tag] = Array(data.get_custom_data("step_particle"))
		landings[tag] = data.get_custom_data("landing_particle")
		if data.get_custom_data("step_print"):
			prints.append(tag)
		if data.get_custom_data("no_bike_particle"):
			no_bike.append(tag)
	assert_dict(steps).is_equal(
		{
			389: ["grass"],
			390: ["tall_grass"],
			398: ["sand_d", "sand_l", "sand_r", "sand_u"],
			407: ["snow_d", "snow_l", "snow_r", "snow_u"],
			386: ["wetsand"],
			387: ["waterfall"],
			399: ["pond"],
			403: ["puddle"],
			445: ["whirlpool_d", "whirlpool_l", "whirlpool_r", "whirlpool_u"],
			405: [],
			393: []
		}
	)
	# The sand's and the snow's prints are left only by a walker leaving
	# prints; on a bike, the sand shows none.
	assert_array(prints).is_equal([398, 407])
	assert_array(no_bike).is_equal([398])
	# A jump lands in water on the reference's water tags.
	(
		assert_array([landings[399], landings[405], landings[393], landings[387], landings[389]])
		. is_equal(["water_dust", "water_dust", "water_dust", "", ""])
	)
	assert_str(_world.tiles.data(Vector2i(2, 2), &"particles")).is_equal("terrain_3")
	# Every tag but none decides them, its own unset over a lower tag's.
	(
		assert_array(
			[
				Array(_tag_data(tags, 405).get_custom_data("decides")),
				Array(_tag_data(tags, 384).get_custom_data("decides"))
			]
		)
		. is_equal([["step_particle", "step_print", "no_bike_particle", "landing_particle"], []])
	)


func test_a_tile_set_from_an_older_import_gets_the_new_data_layers_and_tags() -> void:
	_world.import_map()
	var tile_set := _importer.tile_set()
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("ramp"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("floor"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("water"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("water_event"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("current"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("no_bike"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("hole"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("step_particle"))
	tile_set.remove_custom_data_layer(tile_set.get_custom_data_layer_by_name("particles"))
	_importer.save_tile_set()
	var again := StudioMaps.new(_data, _world.sandbox.root + "maps")
	var reloaded := again.tile_set()
	assert_int(reloaded.get_custom_data_layer_by_name("floor")).is_not_equal(-1)
	var tags := (
		reloaded.get_source(again.tile_set().get_meta(&"studio_sources")["systemtags.tsx"])
		as TileSetAtlasSource
	)
	var height_4 := 428 - 384
	(
		assert_bool(
			tags.get_tile_data(Vector2i(height_4 % 8, height_4 / 8), 0).get_custom_data("ramp")
		)
		. is_true()
	)
	# The water's too (feature 36).
	(
		assert_array(
			[
				_tag_data(tags, 405).get_custom_data("water"),
				_tag_data(tags, 387).get_custom_data("water_event"),
				_tag_data(tags, 396).get_custom_data("current"),
				_tag_data(tags, 421).get_custom_data("no_bike"),
				_tag_data(tags, 410).get_custom_data("hole")
			]
		)
		. is_equal([true, "waterfall", Vector2i.RIGHT, true, true])
	)
	# The ground's particles, and the terrain tags' sets (feature 22, step 6).
	assert_array(_tag_data(tags, 403).get_custom_data("step_particle")).is_equal(["puddle"])
	var terrains := (
		reloaded.get_source(again.tile_set().get_meta(&"studio_sources")["terrain_tag.tsx"])
		as TileSetAtlasSource
	)
	var columns := terrains.get_atlas_grid_size().x
	(
		assert_str(
			terrains.get_tile_data(Vector2i(3 % columns, 3 / columns), 0).get_custom_data(
				"particles"
			)
		)
		. is_equal("terrain_3")
	)


## Map records 3 and 4, each the 4 × 4 test map.
func _write_more_maps() -> void:
	for id: int in [3, 4]:
		_world.sandbox.write_json(
			"Data/Studio/maps/map%03d.json" % id,
			{"klass": "Map", "id": id, "dbSymbol": "map%03d" % id, "tiledFilename": "001 Test"}
		)


func _write_link(id: int, map_id: int, sides: Dictionary) -> void:
	var record := {
		"klass": "MapLink",
		"id": id,
		"dbSymbol": "maplink_%d" % id,
		"mapId": map_id,
		"northMaps": [],
		"eastMaps": [],
		"southMaps": [],
		"westMaps": []
	}
	for side: String in sides:
		record[side] = (sides[side] as Array).map(
			func(pair: Array) -> Dictionary: return {"mapId": pair[0], "offset": pair[1]}
		)
	_world.sandbox.write_json("Data/Studio/maplinks/maplink_%d.json" % id, record)


static func _described(links: Array[WgMapLink]) -> Array:
	return links.map(
		func(link: WgMapLink) -> Array:
			return [WgMapLink.Side.keys()[link.side], String(link.map), link.offset]
	)


func test_a_map_s_links_are_the_first_studio_map_link_naming_it_side_by_side() -> void:
	_write_more_maps()
	# Two records name map 1: Studio keeps the one of lowest id, whatever
	# its file's name.
	_write_link(10, 1, {"northMaps": [[2, 0]]})
	_write_link(2, 1, {"eastMaps": [[2, -1]], "westMaps": [[3, 2], [4, -3]]})
	_write_link(3, 2, {"westMaps": [[1, 1]]})
	var map := _world.import_map()
	assert_array(_described(map.links)).is_equal(
		[["EAST", "map002", -1], ["WEST", "map003", 2], ["WEST", "map004", -3]]
	)
	# Their entities sort with the current map's, as Studio draws them as one.
	assert_bool(map.y_sort_enabled).is_true()
	assert_array(_importer.problems).is_empty()
	# Importing again writes the same links, none added.
	assert_bool(_importer.import_map("map001")).is_true()
	var again := (
		(load(_world.sandbox.root + "maps/map001.tscn") as PackedScene).instantiate() as WgMap
	)
	assert_array(_described(again.links)).has_size(3)
	again.free()
	_importer.write_textures(["map002"])
	assert_bool(_importer.import_map("map002")).is_true()
	var other := (
		(load(_world.sandbox.root + "maps/map002.tscn") as PackedScene).instantiate() as WgMap
	)
	assert_array(_described(other.links)).is_equal([["WEST", "map001", 1]])
	other.free()


func test_a_link_to_no_map_to_the_map_itself_or_to_a_map_linked_already_is_told_and_left_out(
) -> void:
	_write_link(
		1,
		1,
		{
			"northMaps": [[0, 0], [9, 0]],
			"eastMaps": [[1, 0]],
			"southMaps": [[2, 0]],
			"westMaps": [[2, 3]]
		}
	)
	var map := _world.import_map()
	assert_array(_described(map.links)).is_equal([["SOUTH", "map002", 0]])
	(
		assert_array(_importer.problems)
		. is_equal(
			[
				"map001: linked north to map 0, which is no map; left out",
				"map001: linked north to map 9, which is no map; left out",
				"map001: linked east to itself; left out",
				"map001: linked west to map002, already linked; left out",
			]
		)
	)


func test_linked_maps_are_shown_against_the_map_and_walked_into_across_the_seam() -> void:
	_write_more_maps()
	_write_link(1, 1, {"eastMaps": [[2, 1]], "southMaps": [[3, -1]]})
	_write_link(2, 2, {"westMaps": [[1, -1]]})
	_world.sandbox.use_maps_folder()
	_importer.write_textures(["map001", "map002", "map003"])
	for symbol: String in ["map001", "map002", "map003"]:
		assert_bool(_importer.import_map(symbol)).is_true()
	_importer.save_tile_set()
	var maps := _world.maps
	maps.traveller = auto_free(Node2D.new())
	await maps.go_to(&"map001", &"")
	if maps.is_loading_neighbours:
		await maps.neighbours_loaded
	# Studio's places: east, from the map's right edge, `offset` rows down;
	# south, from its bottom edge, `offset` columns right.
	var east := maps.map_at(_world.tiles.center_of(Vector2i(4, 1)))
	var south := maps.map_at(_world.tiles.center_of(Vector2i(-1, 4)))
	assert_str(east.scene_file_path.get_file()).is_equal("map002.tscn")
	assert_that(east.position).is_equal(Vector2(64, 16))
	assert_str(south.scene_file_path.get_file()).is_equal("map003.tscn")
	assert_that(south.position).is_equal(Vector2(-16, 64))
	var tiles := _world.tiles
	# Across the seam onto the neighbour's open ground, both ways.
	assert_bool(tiles.can_step(Vector2i(3, 1), Vector2i.RIGHT)).is_true()
	assert_bool(tiles.can_step(Vector2i(4, 1), Vector2i.LEFT)).is_true()
	# The neighbour's own passages hold: map003's solid cell (1, 0).
	assert_bool(tiles.can_step(Vector2i(0, 3), Vector2i.DOWN)).is_false()
	assert_bool(tiles.can_step(Vector2i(1, 3), Vector2i.DOWN)).is_true()
	# Off an edge with no link: nothing there.
	assert_bool(tiles.can_step(Vector2i(0, 1), Vector2i.LEFT)).is_false()
	# Standing in the neighbour, it becomes the current map.
	maps.traveller.global_position = tiles.center_of(Vector2i(4, 1))
	assert_bool(maps.cross()).is_true()
	assert_object(maps.current).is_same(east)
	if maps.is_loading_neighbours:
		await maps.neighbours_loaded
