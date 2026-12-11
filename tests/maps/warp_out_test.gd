extends GdUnitTestSuite

# The warps out of a map (feature 36): the `map` config's `fly_flag` on
# while the map shown is outside and one may warp out of it, `dig_flag`
# while it is inside and one may; a warp from outside inside keeps the way
# back in its `way_back_values`, which a transfer by variables takes, as
# an Escape Rope.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

const RULES := {
	"numbers": {"19": "hub", "20": "harbour"},
	"fly_flag": "can_fly",
	"dig_flag": "can_dig",
	"way_back_values": ["back_map", "back_x", "back_y"],
}

var _world: World
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self, RULES)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Map 19, `hub`, outside; 20, `harbour`, inside; `gate`, no warp out of
## it; `peak`, outside, no warp out of it either; `field`, outside with no
## number. The player in hub.
func _maps() -> void:
	_world.map()
	_player = _world.walker(Vector2i(1, 1), WgPlayerInput.new())
	_world.maps.traveller = _player
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["hub", "harbour", "gate", "peak", "field"]:
		var made := build.map(&"", Vector2i(12, 12))
		made.outside = id in ["hub", "peak", "field"]
		made.warp_out = id not in ["gate", "peak"]
		MapBuilder.spawn(made, "Spawn", _world.tiles.center_of(Vector2i(1, 1)), Vector2i.UP)
		# The harbour beside the hub, east.
		if id == "hub":
			MapBuilder.link(made, WgMapLink.Side.EAST, &"harbour")
		elif id == "harbour":
			MapBuilder.link(made, WgMapLink.Side.WEST, &"hub")
		build.save(id, made)
	await _world.maps.go_to(&"hub", &"Spawn")


func _go(map_id: StringName, cell := Vector2i(2, 2)) -> void:
	await _world.maps.transfer(map_id, cell, Vector2i.ZERO, &"none", 0.0)


func _flags() -> Array:
	return [_world.story.has(&"can_fly"), _world.story.has(&"can_dig")]


func _way_back() -> Array:
	return [&"back_map", &"back_x", &"back_y"].map(
		func(value: StringName) -> Variant: return _world.story.value(value)
	)


func test_the_fly_flag_is_outside_the_dig_flag_inside_both_off_where_no_one_warps_out() -> void:
	await _maps()
	assert_array(_flags()).is_equal([true, false])
	await _go(&"harbour")
	assert_array(_flags()).is_equal([false, true])
	await _go(&"gate")
	assert_array(_flags()).is_equal([false, false])
	await _go(&"peak")
	assert_array(_flags()).is_equal([false, false])
	await _go(&"gate")
	# A script may set them, until the next arrival.
	_world.story.set_flag(&"can_fly")
	assert_array(_flags()).is_equal([true, false])
	await _go(&"gate")
	assert_array(_flags()).is_equal([false, false])


func test_walking_into_a_linked_map_sets_them_too() -> void:
	await _maps()
	var deadline := Time.get_ticks_msec() + 5000
	while _world.maps.is_loading_neighbours and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	_player.global_position = _world.tiles.center_of(Vector2i(12, 1))
	assert_bool(_world.maps.cross()).is_true()
	assert_str(String(_world.maps.current_id)).is_equal("harbour")
	assert_array(_flags()).is_equal([false, true])


func test_the_bike_is_ridden_where_one_flies_or_digs_out_and_left_elsewhere() -> void:
	var ride := _world.services.ride
	ride.config().bike_condition = "can_fly|can_dig"
	await _maps()
	assert_bool(ride.can_ride()).is_true()
	ride.ride(&"bike")
	await _go(&"harbour")
	assert_that(ride.mode).is_equal(&"bike")
	await _go(&"gate")
	assert_that(ride.mode).is_equal(&"")
	assert_bool(ride.can_ride()).is_false()


func test_a_warp_from_outside_inside_keeps_the_way_back_a_transfer_takes() -> void:
	await _maps()
	# The map shown off the origin, as a linked one walked into is.
	_world.maps.current.position = Vector2(64, 32)
	_player.place_at(Vector2i(7, 5))
	await _go(&"harbour", Vector2i(4, 4))
	assert_array(_way_back()).is_equal([19, 3, 3])
	# Further in, from inside: the way back stays.
	await _go(&"harbour", Vector2i(8, 8))
	await _go(&"gate")
	await _go(&"harbour")
	assert_array(_way_back()).is_equal([19, 3, 3])
	# An Escape Rope's transfer, by those values.
	await _go(_world.maps.map_of_number(_way_back()[0]), Vector2i(_way_back()[1], _way_back()[2]))
	assert_str(String(_world.maps.current_id)).is_equal("hub")
	assert_that(_player.cell).is_equal(Vector2i(3, 3))


func test_no_way_back_from_inside_nor_onto_a_map_no_one_warps_out_of() -> void:
	await _maps()
	await _go(&"gate")
	await _go(&"harbour")
	assert_bool(_world.story.has_value(&"back_map")).is_false()
	await _go(&"hub")
	await _go(&"gate")
	assert_bool(_world.story.has_value(&"back_map")).is_false()
	# Outside onto a map one may not warp out of, inside.
	_world.maps.current.outside = false
	await _go(&"harbour")
	assert_bool(_world.story.has_value(&"back_map")).is_false()


func test_an_outside_map_with_no_number_leaves_no_way_back_and_says_so() -> void:
	await _maps()
	await _go(&"field")
	await _go(&"harbour")
	assert_bool(_world.story.has_value(&"back_map")).is_false()
	var said := _world.logged.filter(
		func(line: String) -> bool: return line.contains("map 'field' has no number")
	)
	assert_array(said).has_size(1)


func test_with_no_flags_or_values_named_the_story_is_left_alone() -> void:
	var rules := _world.config.get_config(&"map") as WgMapConfig
	rules.fly_flag = ""
	rules.dig_flag = ""
	rules.way_back_values = []
	await _maps()
	await _go(&"field")
	await _go(&"harbour")
	assert_array(_flags()).is_equal([false, false])
	assert_bool(_world.story.has(&"")).is_false()
	assert_bool(_world.story.has_value(&"back_map")).is_false()
	# No way back kept: none asked of a map with no number.
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("no number"))
		)
		. is_empty()
	)


func test_way_back_values_need_three() -> void:
	var rules := WgMapConfig.new()
	var problems := rules.load_data({"way_back_values": ["a", "b"]}, "map")
	assert_array(rules.way_back_values).is_empty()
	assert_str(" ".join(problems)).contains("way_back_values needs three story values")
