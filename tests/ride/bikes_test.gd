extends GdUnitTestSuite

# The bikes (feature 36): where a bike goes, slopes, cracked floors and
# holes.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT
const ACTIONS := ["ui_up", "ui_down", "ui_left", "ui_right"]

var _world: World
var _ride: WgRideService
## The common events the ride started, in order.
var _started: Array[int] = []


func before_test() -> void:
	_world = World.new(self)
	_ride = _world.services.ride
	_started.clear()
	_ride.start_common = func(number: int) -> void: _started.append(number)


func after_test() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)
	_world.root.free()
	_world.cleanup()


## The traveller on `cell`, facing `facing`, arrived there.
func _player(cell: Vector2i, facing := RIGHT) -> WgWalker:
	var walker := _world.walker(cell)
	walker.facing = facing
	_world.maps.traveller = walker
	_world.maps.traveller_arrived.emit(facing, null)
	return walker


func _facings(walker: WgWalker) -> Array[Vector2i]:
	var seen: Array[Vector2i] = []
	walker.step_started.connect(
		func(_from: Vector2i, _to: Vector2i) -> void: seen.append(walker.facing)
	)
	return seen


## A slope down column 5 from row 3 to row 5; `bottom` on (5, 6).
func _hill(bottom: Variant = null) -> void:
	var cells := {Vector2i(5, 3): T.SLOPE, Vector2i(5, 4): T.SLOPE, Vector2i(5, 5): T.SLOPE}
	if bottom != null:
		cells[Vector2i(5, 6)] = bottom
	_world.map(cells)


## A cracked floor on (5, 5) and (6, 5).
func _cracks() -> void:
	_world.map({Vector2i(5, 5): T.CRACKED, Vector2i(6, 5): T.CRACKED})
	_world.sandbox.write_json("config/ride.json", {"hole_event": 8})


func _is_hole(cell: Vector2i) -> bool:
	return _world.tiles.data(cell, &"hole") == true


func test_a_bike_never_enters_mud_a_walker_does() -> void:
	_world.map({Vector2i(5, 5): T.MUD})
	var player := _player(Vector2i(4, 5))
	_ride.ride(&"acro_bike")
	assert_bool(player.step(RIGHT)).is_false()
	var other := _world.walker(Vector2i(5, 4))
	assert_bool(other.step(DOWN)).is_true()
	other.advance(1.0)
	_ride.get_off()
	other.place_at(Vector2i(8, 8))
	assert_bool(player.step(RIGHT)).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(Vector2i(5, 5))


func test_landing_from_the_water_onto_mud_leaves_the_bike() -> void:
	var cells := {Vector2i(4, 5): T.MUD}
	for y in 10:
		cells[Vector2i(5, y)] = T.LAKE
	_world.map(cells)
	var player := _player(Vector2i(4, 4))
	_ride.ride(&"bike")
	assert_bool(_ride.surf()).is_true()
	player.advance(1.0)
	player.step(DOWN)
	player.advance(1.0)
	player.facing = LEFT
	assert_bool(_ride.land()).is_true()
	player.advance(1.0)
	assert_array([player.cell, _ride.mode]).is_equal([Vector2i(4, 5), &""])


func test_a_warp_where_the_bike_condition_fails_gets_off_unless_held() -> void:
	_world.map()
	_world.sandbox.write_json("config/ride.json", {"bike_condition": "outdoors"})
	var player := _player(Vector2i(4, 5))
	assert_bool(_ride.can_ride()).is_false()
	_world.story.set_flag(&"outdoors")
	assert_bool(_ride.can_ride()).is_true()
	_ride.ride(&"bike")
	_world.maps.traveller_arrived.emit(RIGHT, null)
	assert_str(_ride.mode).is_equal("bike")
	_world.story.clear_flag(&"outdoors")
	_ride.held = true
	_world.maps.traveller_arrived.emit(RIGHT, null)
	assert_str(_ride.mode).is_equal("bike")
	_ride.held = false
	player.place_at(Vector2i(2, 2))
	_world.maps.traveller_arrived.emit(RIGHT, null)
	assert_str(_ride.mode).is_equal("")
	# Anywhere with no condition; never while surfing.
	_ride.config().bike_condition = ""
	assert_bool(_ride.can_ride()).is_true()
	_ride.reset()
	_world.map({Vector2i(5, 5): T.LAKE})
	player.place_at(Vector2i(5, 5))
	_ride.surf()
	assert_bool(_ride.can_ride()).is_false()


func test_the_bike_flags_say_the_bike_ridden_and_a_script_setting_them_rides_it() -> void:
	_world.map({Vector2i(5, 5): T.LAKE})
	_player(Vector2i(4, 5))
	var rules := _ride.config()
	rules.bike_flags = {"bike": "cycling", "acro_bike": "acro"}
	var story := _world.story
	var flags := func() -> Array: return [story.has(&"cycling"), story.has(&"acro")]
	_ride.ride(&"bike")
	assert_array(flags.call()).is_equal([true, false])
	_ride.ride(&"acro_bike")
	assert_array(flags.call()).is_equal([false, true])
	# Off the bike not ridden: the ride stays.
	story.clear_flag(&"cycling")
	assert_str(_ride.mode).is_equal("acro_bike")
	story.clear_flag(&"acro")
	assert_str(_ride.mode).is_equal("")
	story.set_flag(&"cycling")
	assert_str(_ride.mode).is_equal("bike")
	# Surfing, a bike flag set is refused, and turned off again.
	_ride.restore({"mode": "surf"})
	assert_array(flags.call()).is_equal([false, false])
	story.set_flag(&"acro")
	assert_array([_ride.mode, flags.call()]).is_equal([&"surf", [false, false]])


func test_the_held_flag_is_held_and_keeps_the_player_on_its_bike() -> void:
	_world.map()
	_player(Vector2i(4, 5))
	var rules := _ride.config()
	rules.bike_flags = {"bike": "cycling"}
	rules.held_flag = "held"
	_ride.ride(&"bike")
	_world.story.set_flag(&"held")
	assert_bool(_ride.held).is_true()
	# Off refused: the flag on again.
	_world.story.clear_flag(&"cycling")
	assert_array([_ride.mode, _world.story.has(&"cycling")]).is_equal([&"bike", true])
	_ride.held = false
	assert_bool(_world.story.has(&"held")).is_false()
	_world.story.clear_flag(&"cycling")
	assert_str(_ride.mode).is_equal("")


func test_bike_flags_name_bikes_and_flags() -> void:
	var rules := WgRideConfig.new()
	var problems := rules.load_data(
		{"bike_flags": {"bike": "cycling", "surf": "swimming", "acro_bike": ""}}, "ride"
	)
	assert_dict(rules.bike_flags).is_equal({"bike": "cycling"})
	assert_int(problems.size()).is_equal(2)


func test_blacking_out_gets_the_player_off_its_bike_held_or_not_surfing_left_as_it_is() -> void:
	_world.map({Vector2i(5, 5): T.LAKE})
	var player := _player(Vector2i(4, 5))
	for bike: StringName in [&"bike", &"acro_bike"]:
		_ride.ride(bike)
		_ride.held = true
		_world.hooks.run(&"blacked_out", [null])
		assert_array([_ride.mode, _ride.held]).is_equal([&"", true])
		_ride.held = false
	# Surfing: the warp that sends it back lands it.
	player.place_at(Vector2i(5, 5))
	_ride.restore({"mode": "surf"})
	_world.hooks.run(&"blacked_out", [null])
	assert_bool(_ride.surfing()).is_true()


func test_a_walker_stepping_onto_a_slope_slides_down_it_facing_down() -> void:
	_hill()
	var player := _player(Vector2i(5, 6), UP)
	var facings := _facings(player)
	assert_bool(player.step(UP)).is_true()
	assert_bool(player.is_sliding).is_true()
	player.advance(2.0)
	assert_array([player.cell, player.is_sliding, player.facing]).is_equal(
		[Vector2i(5, 6), false, DOWN]
	)
	assert_array(facings).is_equal([UP, DOWN])
	# Rapids' turning while its condition holds is no slope's.
	_ride.config().current_turns = "turns"
	_world.story.set_flag(&"turns")
	player.place_at(Vector2i(5, 3), 0, LEFT)
	facings.clear()
	player.advance(2.0)
	assert_that(player.cell).is_equal(Vector2i(5, 6))
	assert_array(facings).is_equal([LEFT, DOWN, DOWN])


func test_a_walker_that_does_not_slide_stands_on_a_slope() -> void:
	_hill()
	var other := _world.walker(Vector2i(5, 6))
	other.slides = false
	assert_bool(other.step(UP)).is_true()
	other.advance(1.0)
	assert_array([other.cell, other.is_sliding]).is_equal([Vector2i(5, 5), false])
	assert_that(other.slope_at(Vector2i(5, 5))).is_equal(DOWN)
	assert_that(other.slope_at(Vector2i(5, 6))).is_equal(Vector2i.ZERO)


func test_on_the_bike_pressing_the_way_up_the_player_climbs_and_stays() -> void:
	_hill()
	var player := _player(Vector2i(5, 6), UP)
	_ride.ride(&"bike")
	Input.action_press("ui_up")
	for row: int in [5, 4, 3, 2]:
		assert_bool(player.step(UP)).is_true()
		assert_bool(player.is_sliding).is_false()
		player.advance(1.0)
		assert_that(player.cell).is_equal(Vector2i(5, row))
	# Standing on the slope pressing up, it stays; let go, it slides down,
	# facing up for the first cell.
	player.place_at(Vector2i(5, 4), 0, UP)
	var facings := _facings(player)
	player.advance(0.0)
	assert_bool(player.is_moving).is_false()
	Input.action_release("ui_up")
	player.advance(2.0)
	assert_that(player.cell).is_equal(Vector2i(5, 6))
	assert_array(facings).is_equal([UP, DOWN])


func test_the_acro_bike_or_another_way_pressed_slides_down() -> void:
	_hill()
	var player := _player(Vector2i(5, 6), UP)
	_ride.ride(&"acro_bike")
	Input.action_press("ui_up")
	player.step(UP)
	player.advance(1.0)
	assert_that(player.cell).is_equal(Vector2i(5, 6))
	_ride.ride(&"bike")
	Input.action_release("ui_up")
	Input.action_press("ui_left")
	player.step(UP)
	player.advance(1.0)
	assert_that(player.cell).is_equal(Vector2i(5, 6))


func test_a_walker_pushed_into_a_wall_below_a_slope_still_walks_away() -> void:
	_hill(T.WALL)
	var input := WgPlayerInput.new()
	var player := _world.walker(Vector2i(5, 5), input)
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(DOWN, null)
	player.advance(0.1)
	assert_array([player.cell, player.is_moving]).is_equal([Vector2i(5, 5), false])
	Input.action_press("ui_left")
	for frame in 30:
		player.advance(1.0 / 30.0)
		if player.is_moving:
			break
	assert_that(player.destination).is_equal(Vector2i(4, 5))


func test_walking_onto_a_cracked_floor_makes_a_hole_the_slow_player_falls_through() -> void:
	_cracks()
	var player := _player(Vector2i(4, 5))
	assert_bool(player.step(RIGHT)).is_true()
	# The floor cracks as the player steps onto it; the fall comes at the end.
	assert_bool(_is_hole(Vector2i(5, 5))).is_true()
	assert_array(_started).is_empty()
	player.advance(1.0)
	assert_array(_started).is_equal([8])
	# Held still in that frame: no wild Pokémon; let go at the next.
	assert_bool(_world.walkers.is_busy(player)).is_true()
	_ride.advance(0.0)
	assert_bool(_world.walkers.is_busy(player)).is_false()
	_ride.advance(0.0)
	_ride.advance(0.0)
	assert_array(_started).is_equal([8])


func test_the_bike_crosses_a_cracked_floor_but_falls_into_a_hole_already_one() -> void:
	_cracks()
	var player := _player(Vector2i(4, 5))
	_ride.ride(&"bike")
	Input.action_press("ui_right")
	player.step(RIGHT)
	player.advance(0.07)
	player.step(RIGHT)
	player.advance(0.07)
	assert_that(player.cell).is_equal(Vector2i(6, 5))
	assert_array([_is_hole(Vector2i(5, 5)), _is_hole(Vector2i(6, 5))]).is_equal([true, true])
	# Standing on a hole pressing a way, it stays.
	_ride.advance(0.0)
	assert_array(_started).is_empty()
	player.step(LEFT)
	player.advance(0.07)
	assert_array(_started).is_equal([8])


func test_standing_on_a_hole_with_no_way_pressed_the_player_falls_once() -> void:
	_cracks()
	var player := _player(Vector2i(4, 5))
	_ride.ride(&"bike")
	player.step(RIGHT)
	player.advance(0.07)
	assert_array(_started).is_empty()
	# Held by something else, it waits.
	var hold := _world.walkers.occupy(player, self)
	_ride.advance(0.0)
	assert_array(_started).is_empty()
	_world.walkers.release(player, hold)
	_ride.advance(0.0)
	_ride.advance(0.0)
	assert_array(_started).is_equal([8])
	# Arrived again, it may fall again.
	_world.maps.traveller_arrived.emit(RIGHT, null)
	_ride.advance(0.0)
	assert_array(_started).is_equal([8, 8])


func test_a_player_held_cracks_nothing_and_no_event_no_fall() -> void:
	_cracks()
	var player := _player(Vector2i(4, 5))
	var hold := _world.walkers.occupy(player, self)
	player.step(RIGHT)
	player.advance(1.0)
	assert_bool(_is_hole(Vector2i(5, 5))).is_false()
	_world.walkers.release(player, hold)
	# With no hole event, the floor cracks, and none falls.
	_ride.config().hole_event = 0
	player.step(RIGHT)
	player.advance(1.0)
	_ride.advance(0.0)
	assert_bool(_is_hole(Vector2i(6, 5))).is_true()
	assert_array(_started).is_empty()
	assert_bool(_world.walkers.is_busy(player)).is_false()


func test_turn_tile_turns_the_top_tile_setting_the_data_only() -> void:
	var map := _world.map({Vector2i(5, 5): T.CRACKED})
	T.layer(map, _world.tile_set, {Vector2i(5, 5): T.GROUND, Vector2i(6, 6): T.JETTY}, 1)
	_world.tiles.forget_layers()
	assert_bool(_world.tiles.turn_tile(Vector2i(4, 4), &"cracks_to")).is_false()
	assert_bool(_world.tiles.turn_tile(Vector2i(5, 5), &"cracks_to")).is_true()
	assert_bool(_is_hole(Vector2i(5, 5))).is_true()
	# Under a tile that covers, none turns; nor a data no tile set has.
	_world.map({Vector2i(6, 6): T.CRACKED})
	T.layer(_world.maps.current, _world.tile_set, {Vector2i(6, 6): T.JETTY}, 1)
	_world.tiles.forget_layers()
	assert_bool(_world.tiles.turn_tile(Vector2i(6, 6), &"cracks_to")).is_false()
	assert_bool(_world.tiles.turn_tile(Vector2i(6, 6), &"no_such_data")).is_false()


func test_turn_tile_turns_every_tile_of_the_cell_setting_the_data_tag_and_picture() -> void:
	var map := _world.map({Vector2i(5, 5): T.CRACKED})
	var layers := map.get_children().filter(func(node: Node) -> bool: return node is TileMapLayer)
	var tag: TileMapLayer = layers[0]
	var picture := T.layer(map, _world.tile_set, {Vector2i(5, 5): T.CRACKED}, 1)
	_world.tiles.forget_layers()
	assert_bool(_world.tiles.turn_tile(Vector2i(5, 5), &"cracks_to")).is_true()
	(
		assert_array(
			[
				tag.get_cell_atlas_coords(Vector2i(5, 5)),
				picture.get_cell_atlas_coords(Vector2i(5, 5))
			]
		)
		. is_equal([T.HOLE, T.HOLE])
	)


func test_on_a_bike_the_player_leaves_no_prints_in_sand_off_it_as_before() -> void:
	var cells := {}
	for x in range(1, 9):
		cells[Vector2i(x, 5)] = T.SAND
	_world.map(cells, Vector2i(10, 10))
	var player := _player(Vector2i(1, 5))
	_ride.ride(&"bike")
	player.step(RIGHT)
	player.advance(0.5)
	assert_array(_world.footprints.prints).is_empty()
	_ride.ride(&"acro_bike")
	assert_bool(player.prints).is_false()
	_ride.get_off()
	player.step(RIGHT)
	player.advance(0.5)
	assert_int(_world.footprints.prints.size()).is_equal(2)
	# Surfing is no bike.
	_ride.restore({"mode": "surf"})
	assert_bool(player.prints).is_true()
	_ride.reset()
	# A player that left none leaves none after its ride.
	player.prints = false
	_ride.ride(&"bike")
	_ride.get_off()
	assert_bool(player.prints).is_false()
