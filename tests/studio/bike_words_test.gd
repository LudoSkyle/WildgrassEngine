extends GdUnitTestSuite

# Studio's words for events' scripts of the bikes (feature 36), as its
# common events and items call them: the player cycling, getting on the bike
# or the Acro Bike, off it, back on the ground before flying, down a hole
# and treading where it lands.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _ride() -> WgRideService:
	return _world.services.ride


func test_the_player_gets_on_the_bike_and_off_it_another_character_never() -> void:
	var event := _world.event_at(Vector2i(2, 2), 4)
	assert_bool(_world.holds("gp.cycling()", event)).is_false()
	await _world.run_script("ge(4).enter_in_cycling_state()", event)
	assert_bool(_ride().riding()).is_false()
	await _world.run_script("gp.enter_in_cycling_state()", event)
	assert_that(_ride().mode).is_equal(&"bike")
	assert_bool(_world.holds("gp.cycling()", event)).is_true()
	assert_bool(_world.holds("ge(4).cycling()", event)).is_false()
	await _world.run_script("gp.leave_cycling_state()", event)
	assert_bool(_ride().riding()).is_false()
	assert_bool(_world.holds("gp.cycling()", event)).is_false()


func test_the_acro_bike_is_cycling_too_and_left_as_the_bike() -> void:
	await _world.run_script("gp.enter_in_acro_bike_state()")
	assert_that(_ride().mode).is_equal(&"acro_bike")
	assert_bool(_world.holds("gp.cycling()", null)).is_true()
	await _world.run_script("gp.leave_acro_bike_state()")
	assert_that(_ride().mode).is_equal(&"")


func test_held_on_the_bike_the_player_stays_on_it() -> void:
	await _world.run_script("gp.enter_in_cycling_state()")
	_ride().held = true
	await _world.run_script("gp.leave_cycling_state()")
	assert_that(_ride().mode).is_equal(&"bike")
	_ride().held = false
	await _world.run_script("gp.leave_cycling_state()")
	assert_that(_ride().mode).is_equal(&"")


func test_leaving_the_bike_on_foot_or_surfing_logs_nothing() -> void:
	await _world.run_script("gp.leave_cycling_state()")
	_ride().restore({"mode": "surf"})
	await _world.run_script("gp.leave_cycling_state()")
	assert_bool(_ride().surfing()).is_true()
	assert_array(_world.logged_lines("get_off")).is_empty()


func test_before_flying_the_player_is_back_on_the_ground_not_held_still_on_its_bike() -> void:
	var ride := _ride()
	ride.ride(&"bike")
	ride.held = true
	_world.player.level = 1
	var event := _world.event_at(Vector2i(4, 4), 4)
	await _world.run_script("ge(4).fly_reset_attributes()", event)
	assert_bool(ride.held).is_true()
	await _world.run_script("gp.fly_reset_attributes()", event)
	assert_array([_world.player.level, ride.held, ride.mode]).is_equal([0, false, &"bike"])
	# Surfing, it ends at once, back on the bike ridden before it.
	ride.restore({"mode": "surf", "before": "bike"})
	await _world.run_script("gp.fly_reset_attributes()", event)
	assert_str(ride.mode).is_equal("bike")


func test_the_player_falls_down_the_holes_then_treads_the_cracked_floor_it_lands_on() -> void:
	T.layer(_world.maps.current, _world.tile_set, {Vector2i(5, 9): T.CRACKED}, 0)
	_world.tiles.forget_layers()
	_world.maps.current_id = &"cave"
	_ride().config().hole_warps = {"cave": ["cave", 0, 3]}
	_ride().config().hole_event = 8
	var started: Array[int] = []
	_ride().start_common = func(number: int) -> void: started.append(number)
	var event := _world.event_at(Vector2i(2, 2), 4)
	await _world.run_script("await ge(4).falling_hole_warp()", event)
	assert_that(_world.player.cell).is_equal(Vector2i(5, 6))
	await _world.run_script("await gp.falling_hole_warp()", event)
	assert_that(_world.player.cell).is_equal(Vector2i(5, 9))
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	await _world.run_script("ge(4).player_move_on_cracked_floor_update()", event)
	assert_array(started).is_empty()
	await _world.run_script("gp.player_move_on_cracked_floor_update()", event)
	assert_bool(_world.tiles.data(Vector2i(5, 9), &"hole") == true).is_true()
	assert_array(started).is_equal([8])
