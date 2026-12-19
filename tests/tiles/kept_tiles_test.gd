extends GdUnitTestSuite

# Tile changes kept (feature 42): a tile set and kept on a map's layer is
# shown again each time the map is built, and saved.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")

const WALL := Vector4i(0, 1, 0, 0)

var _world: World


## `town` and `field` east of it, each a layer `Ground` of ground; the
## player in town.
func before_test() -> void:
	_world = World.new(self)
	_world.map()
	_world.maps.traveller = _world.walker(Vector2i(1, 1))
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["town", "field"]:
		var made := build.map(&"", Vector2i(8, 8))
		var cells := {}
		for x in 8:
			for y in 8:
				cells[Vector2i(x, y)] = T.GROUND
		T.layer(made, _world.tile_set, cells, -1).name = "Ground"
		var side := WgMapLink.Side.EAST if id == "town" else WgMapLink.Side.WEST
		MapBuilder.link(made, side, &"field" if id == "town" else &"town")
		build.save(id, made)
	await _go(&"town")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _go(map_id: StringName) -> void:
	await _world.maps.transfer(map_id, Vector2i(1, 1), Vector2i.DOWN, &"none", 0.0)
	for _frame in 60:
		if _world.maps.map_at(_world.tiles.center_of(Vector2i(9, 1))) != null:
			break
		await get_tree().process_frame


func _ground() -> TileMapLayer:
	return _world.tiles.layers_at(Vector2i(3, 2))[0]


func test_a_tile_kept_shows_again_when_the_map_is_built_again() -> void:
	assert_bool(_world.tiles.keep_tile(Vector2i(3, 2), "Ground", WALL)).is_true()
	assert_bool(_world.tiles.is_solid(Vector2i(3, 2))).is_true()
	# Set only: not kept.
	_world.tiles.set_tile(Vector2i(4, 2), _ground(), WALL)
	await _go(&"field")
	assert_that(_world.tiles.tile_of(Vector2i(3, 2), _ground())).is_equal(Vector4i(0, 0, 0, 0))
	await _go(&"town")
	assert_that(_world.tiles.tile_of(Vector2i(3, 2), _ground())).is_equal(WALL)
	assert_that(_world.tiles.tile_of(Vector2i(4, 2), _ground())).is_equal(Vector4i(0, 0, 0, 0))
	assert_bool(_world.tiles.is_solid(Vector2i(3, 2))).is_true()
	assert_dict(_world.tiles.kept.all()).is_equal({&"town": {"Ground:3,2": [0, 1, 0, 0]}})
	# Off the maps, or no such layer: nothing kept.
	assert_bool(_world.tiles.keep_tile(Vector2i(30, 2), "Ground", WALL)).is_false()
	assert_bool(_world.tiles.keep_tile(Vector2i(3, 3), "Roof", WALL)).is_false()
	assert_dict(_world.tiles.kept.all()).has_size(1)


func test_a_tile_kept_on_a_neighbour_counts_from_it_and_its_events_from_their_map() -> void:
	var flipped := Vector4i(0, 1, 0, TileSetAtlasSource.TRANSFORM_FLIP_H)
	assert_bool(_world.tiles.keep_tile(Vector2i(10, 2), "Ground", flipped)).is_true()
	assert_dict(_world.tiles.kept.all()).is_equal({&"field": {"Ground:2,2": [0, 1, 0, 1 << 12]}})
	# An event of the field counts from the field's origin.
	var event := WgEvent.new()
	event.walkers = _world.walkers
	var field := _world.maps.map_at(_world.tiles.center_of(Vector2i(9, 1)))
	field.entities_node().add_child(event)
	event.global_position = _world.tiles.center_of(Vector2i(12, 4))
	event.set_process(false)
	var command := WgEventSetTile.new()
	command.cell = Vector2i(3, 3)
	command.layer = "Ground"
	command.tile = WALL
	var run := WgEventCommand._Run.new(_world.events)
	run.setup([command] as Array[WgEventCommand], event)
	run.advance(0.0)
	assert_dict(_world.tiles.kept.all()[&"field"]).contains_keys(["Ground:3,3"])
	await _go(&"field")
	var ground := _world.tiles.layers_at(Vector2i(2, 2))[0]
	assert_that(_world.tiles.tile_of(Vector2i(2, 2), ground)).is_equal(flipped)
	assert_that(_world.tiles.tile_of(Vector2i(3, 3), ground)).is_equal(WALL)


func test_the_save_keeps_them_a_layer_gone_logged_and_dropped() -> void:
	_world.tiles.keep_tile(Vector2i(3, 2), "Ground", WALL)
	var saved := _world.tiles.kept.state()
	# Texts only: the save writes no other key.
	assert_int(typeof((saved["kept"] as Dictionary).keys()[0])).is_equal(TYPE_STRING)
	_world.tiles.kept.reset()
	assert_dict(_world.tiles.kept.all()).is_empty()
	await _go(&"field")
	saved["kept"]["field"] = {"Roof:1,1": [0, 1, 0, 0]}
	_world.tiles.kept.restore(JSON.parse_string(JSON.stringify(saved)))
	await _go(&"town")
	assert_that(_world.tiles.tile_of(Vector2i(3, 2), _ground())).is_equal(WALL)
	await _go(&"field")
	assert_array(_world.logged).contains(["WARN field has no layer Roof: its tile change dropped"])
	assert_dict(_world.tiles.kept.all()).is_equal(
		{&"town": {"Ground:3,2": [0, 1, 0, 0]}, &"field": {}}
	)


func test_a_game_saved_and_loaded_shows_the_tiles_kept_even_onto_the_map_shown() -> void:
	_world.tiles.keep_tile(Vector2i(3, 2), "Ground", WALL)
	assert_bool(_world.save.write(1)).is_true()
	_world.tiles.keep_tile(Vector2i(5, 2), "Ground", WALL)
	# Loaded onto the town shown: the town built again, the change after the
	# save gone.
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_that(_world.tiles.tile_of(Vector2i(3, 2), _ground())).is_equal(WALL)
	assert_that(_world.tiles.tile_of(Vector2i(5, 2), _ground())).is_equal(Vector4i(0, 0, 0, 0))
	await _go(&"field")
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(_world.maps.current_id).is_equal("town")
	assert_that(_world.tiles.tile_of(Vector2i(3, 2), _ground())).is_equal(WALL)
	assert_dict(_world.tiles.kept.all()).is_equal({&"town": {"Ground:3,2": [0, 1, 0, 0]}})


func test_the_set_tile_command_counts_from_the_map_and_keeps_or_not() -> void:
	var command := WgEventSetTile.new()
	command.cell = Vector2i(5, 5)
	command.layer = "Ground"
	command.tile = WALL
	var run := WgEventCommand._Run.new(_world.events)
	run.setup([command] as Array[WgEventCommand], null)
	run.advance(0.0)
	assert_that(_world.tiles.tile_of(Vector2i(5, 5), _ground())).is_equal(WALL)
	command.kept = false
	command.cell = Vector2i(6, 5)
	run.setup([command] as Array[WgEventCommand], null)
	run.advance(0.0)
	assert_that(_world.tiles.tile_of(Vector2i(6, 5), _ground())).is_equal(WALL)
	assert_dict(_world.tiles.kept.all()[&"town"]).is_equal({"Ground:5,5": [0, 1, 0, 0]})
	command.layer = "Roof"
	for keeps: bool in [true, false]:
		command.kept = keeps
		run.setup([command] as Array[WgEventCommand], null)
		run.advance(0.0)
	var said := _world.logged.filter(
		func(line: String) -> bool: return line.contains("set tile: no layer Roof on the map")
	)
	assert_array(said).has_size(2)
