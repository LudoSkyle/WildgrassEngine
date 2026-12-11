extends GdUnitTestSuite

# The holes (feature 36): the `ride` config's `hole_warps` taking the player
# below a map's holes, and `tread()` letting it fall again where it lands,
# as the reference's falling hole and cracked floor after a fall.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")

const LEFT := Vector2i.LEFT
## Map 7, `cave`; 8, `below`.
const RULES := {"numbers": {"7": "cave", "8": "below"}}

var _world: World
var _ride: WgRideService
var _player: WgWalker
## The common events the ride started, in order.
var _started: Array[int] = []


func before_test() -> void:
	_world = World.new(self, RULES)
	_ride = _world.services.ride
	_started.clear()
	_ride.start_common = func(number: int) -> void: _started.append(number)
	_ride.config().hole_event = 8


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `cave`: a hole on (2, 2) and (4, 7), cracked floors on (2, 7) and (3, 7);
## `below`, bare. The player in the cave on (2, 2), facing left.
func _maps() -> void:
	_world.map()
	_player = _world.walker(Vector2i(2, 2), WgPlayerInput.new())
	_world.maps.traveller = _player
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["cave", "below"]:
		var made := build.map(&"", Vector2i(10, 12))
		var cells := {}
		if id == "cave":
			cells = {
				Vector2i(2, 2): T.HOLE,
				Vector2i(4, 7): T.HOLE,
				Vector2i(2, 7): T.CRACKED,
				Vector2i(3, 7): T.CRACKED,
			}
		T.layer(made, _world.tile_set, cells, -1)
		build.save(id, made)
	await _world.maps.transfer(&"cave", Vector2i(2, 2), LEFT, &"none", 0.0)


func _is_hole(cell: Vector2i) -> bool:
	return _world.tiles.data(cell, &"hole") == true


func test_down_the_holes_of_a_map_by_its_number_onto_the_same_map_not_built_again() -> void:
	_ride.config().hole_warps = {"7": [7, 1, 5]}
	await _maps()
	var cave := _world.maps.current
	# A floor cracked into a hole before the fall stays one.
	_world.tiles.turn_tile(Vector2i(3, 7), &"cracks_to")
	assert_bool(await _ride.hole_warp()).is_true()
	assert_object(_world.maps.current).is_same(cave)
	assert_that(_player.cell).is_equal(Vector2i(3, 7))
	assert_that(_player.facing).is_equal(LEFT)
	assert_bool(_is_hole(Vector2i(3, 7))).is_true()


func test_down_the_holes_of_a_map_by_its_id_onto_another() -> void:
	_ride.config().hole_warps = {"cave": ["below", 1, 2]}
	await _maps()
	# The cave shown off the origin, as a linked one walked into is.
	_world.maps.current.position = Vector2(64, 32)
	_player.place_at(Vector2i(6, 4))
	assert_bool(await _ride.hole_warp()).is_true()
	assert_str(String(_world.maps.current_id)).is_equal("below")
	assert_that(_player.cell).is_equal(Vector2i(3, 4))


func test_no_holes_named_or_no_map_below_nothing_done() -> void:
	await _maps()
	assert_bool(await _ride.hole_warp()).is_false()
	_ride.config().hole_warps = {"cave": [99, 0, 0]}
	assert_bool(await _ride.hole_warp()).is_false()
	assert_str(String(_world.maps.current_id)).is_equal("cave")
	assert_that(_player.cell).is_equal(Vector2i(2, 2))
	var said := _world.logged.filter(
		func(line: String) -> bool: return line.contains("hole_warps: no map '99' to fall to")
	)
	assert_array(said).has_size(1)


func test_treading_a_cracked_floor_turns_it_the_slow_player_falling_once() -> void:
	await _maps()
	_player.place_at(Vector2i(2, 7))
	_ride.tread()
	assert_bool(_is_hole(Vector2i(2, 7))).is_true()
	assert_array(_started).is_equal([8])
	# Standing on that hole: no second fall.
	_ride.advance(0.0)
	_ride.advance(0.0)
	assert_array(_started).is_equal([8])


func test_on_the_bike_treading_a_cracked_floor_turns_it_but_a_hole_already_one_lets_it_fall(
) -> void:
	await _maps()
	_ride.ride(&"bike")
	_player.place_at(Vector2i(3, 7))
	_ride.tread()
	assert_bool(_is_hole(Vector2i(3, 7))).is_true()
	assert_array(_started).is_empty()
	_player.place_at(Vector2i(4, 7))
	_ride.tread()
	assert_array(_started).is_equal([8])
	# Off the holes: nothing.
	_started.clear()
	_player.place_at(Vector2i(6, 6))
	_ride.tread()
	assert_array(_started).is_empty()


func test_hole_warps_want_a_map_and_two_offsets() -> void:
	var rules := WgRideConfig.new()
	var problems := (
		rules
		. load_data(
			{
				"hole_warps":
				{
					"7": [7, 0, 35],
					"cave": ["below", 1, 2],
					"short": [7, 0],
					"what": [[], 0, 0],
					"far": [7, "x", 0],
					"wide": [7, 0, "y"],
				}
			},
			"ride"
		)
	)
	assert_array(rules.hole_warps.keys()).contains_exactly_in_any_order(["7", "cave"])
	assert_int(problems.size()).is_equal(4)
	assert_str(" ".join(problems)).contains("hole_warps.short wants [map, x offset, y offset]")


func test_a_player_with_a_walking_pace_of_its_own_as_fast_as_the_bike_does_not_fall() -> void:
	await _maps()
	_player.pace = 15.0
	_player.place_at(Vector2i(2, 7))
	_ride.tread()
	assert_bool(_is_hole(Vector2i(2, 7))).is_true()
	assert_array(_started).is_empty()
