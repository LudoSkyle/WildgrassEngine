extends GdUnitTestSuite

# Linked maps sharing cells along their side (the `map` config's
# `link_overlap`, Studio's old map links setting): where a neighbour stands,
# and when the traveller crosses into it.

const Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Maps := preload("res://addons/wildgrass/maps/maps.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _sandbox: Sandbox
var _build: MapBuilder
var _maps: Maps
var _logger: Log


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()
	_build = MapBuilder.new(_sandbox)
	_logger = Log.new()
	_logger.echo = false
	var paths := Paths.new(false)
	var config := ConfigRegistry.new(paths, _logger)
	config.register(&"map", WgMapConfig, "map")
	var layer: Node = auto_free(Node.new())
	add_child(layer)
	var screens := ScreenRegistry.new(_logger, layer)
	screens.register(&"transition_none", "res://addons/wildgrass/maps/transitions/none.tscn")
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	_maps = Maps.new(paths, _logger, config, Hooks.new(), screens, host)
	_maps.traveller = auto_free(Node2D.new())


func after_test() -> void:
	await _wait_for_neighbours()
	_sandbox.cleanup()


## Waits, frame by frame, for the neighbours to load; gives up after a few
## seconds.
func _wait_for_neighbours() -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while _maps != null and _maps.is_loading_neighbours and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


## A 6 by 6 town with a 6 by 6 map north of it and one east of it, all
## linking back; their cells shared by `overlap`.
func _town(overlap: int) -> void:
	_sandbox.write_json("config/map.json", {"link_overlap": overlap})
	var town := _build.map(&"town", Vector2i(6, 6))
	MapBuilder.spawn(town, "Spawn", Vector2(56, 56))
	MapBuilder.link(town, WgMapLink.Side.NORTH, &"north")
	MapBuilder.link(town, WgMapLink.Side.EAST, &"east")
	_build.save("town", town)
	var north := _build.map(&"north", Vector2i(6, 6))
	MapBuilder.link(north, WgMapLink.Side.SOUTH, &"town")
	_build.save("north", north)
	var east := _build.map(&"east", Vector2i(6, 6))
	MapBuilder.link(east, WgMapLink.Side.WEST, &"town")
	_build.save("east", east)


func _shown(zone: StringName) -> WgMap:
	for map: WgMap in _maps.neighbours:
		if map.zone == zone:
			return map
	return null


## Puts the traveller on `cell` of the map at `origin` and crosses if it may.
func _cross_at(origin: Vector2, cell: Vector2i) -> bool:
	_maps.traveller.global_position = origin + Vector2(cell * 16) + Vector2(8, 8)
	return _maps.cross()


func test_maps_sharing_three_cells_stand_three_cells_into_each_other() -> void:
	_town(3)
	await _maps.go_to(&"town", &"Spawn")
	await _wait_for_neighbours()
	assert_that(_shown(&"north").position).is_equal(Vector2(0, -48))
	assert_that(_shown(&"east").position).is_equal(Vector2(48, 0))


func test_with_shared_cells_one_crosses_two_cells_from_a_north_edge_one_from_a_south_edge() -> void:
	_town(3)
	await _maps.go_to(&"town", &"Spawn")
	await _wait_for_neighbours()
	# Row 2 of the town, in the cells it shares with the north: still the town.
	assert_bool(_cross_at(Vector2.ZERO, Vector2i(3, 2))).is_false()
	assert_bool(_cross_at(Vector2.ZERO, Vector2i(3, 1))).is_true()
	assert_str(String(_maps.current.zone)).is_equal("north")
	# Row 4 of the north, where it arrived: no crossing back.
	assert_bool(_cross_at(Vector2(0, -48), Vector2i(3, 4))).is_false()
	assert_bool(_cross_at(Vector2(0, -48), Vector2i(3, 5))).is_true()
	assert_str(String(_maps.current.zone)).is_equal("town")


func test_with_shared_cells_one_crosses_one_cell_from_an_east_edge_two_from_a_west_edge() -> void:
	_town(3)
	await _maps.go_to(&"town", &"Spawn")
	await _wait_for_neighbours()
	assert_bool(_cross_at(Vector2.ZERO, Vector2i(4, 3))).is_false()
	assert_bool(_cross_at(Vector2.ZERO, Vector2i(5, 3))).is_true()
	assert_str(String(_maps.current.zone)).is_equal("east")
	assert_bool(_cross_at(Vector2(48, 0), Vector2i(2, 3))).is_false()
	assert_bool(_cross_at(Vector2(48, 0), Vector2i(1, 3))).is_true()
	assert_str(String(_maps.current.zone)).is_equal("town")


func test_with_no_shared_cells_maps_stand_side_by_side_crossed_at_their_edge() -> void:
	_town(0)
	await _maps.go_to(&"town", &"Spawn")
	await _wait_for_neighbours()
	assert_that(_shown(&"north").position).is_equal(Vector2(0, -96))
	assert_bool(_cross_at(Vector2.ZERO, Vector2i(3, 0))).is_false()
	assert_bool(_cross_at(Vector2.ZERO, Vector2i(3, -1))).is_true()


func test_a_negative_overlap_is_refused_none_shared() -> void:
	var config := WgMapConfig.new()
	assert_array(config.load_data({"link_overlap": -1}, "map.json")).is_equal(
		["map.json: link_overlap cannot be negative, got -1; using 0"]
	)
	assert_int(config.link_overlap).is_equal(0)
