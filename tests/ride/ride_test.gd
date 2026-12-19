extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const Run := preload("res://addons/wildgrass/events/event_run.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT
## The land's last column, then the lake from (5, y) on.
const SHORE := Vector2i(4, 5)
const WATER := Vector2i(5, 5)

var _world: World
var _ride: WgRideService


func before_test() -> void:
	_world = World.new(self)
	_ride = _world.services.ride


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A 10×10 map: land on columns 0 to 4, the lake from column 5, a waterfall
## at (7, 2), a ledge in the water at (6, 6) and one on land at (2, 6) above
## a pool at (2, 7). `extra`: more cells.
func _lake(extra := {}) -> WgMap:
	var cells := {}
	for x in range(5, 10):
		for y in 10:
			cells[Vector2i(x, y)] = T.LAKE
	cells[Vector2i(7, 2)] = T.FALLS
	cells[Vector2i(6, 6)] = T.OPEN_LEDGE
	cells[Vector2i(2, 6)] = T.OPEN_LEDGE
	cells[Vector2i(2, 7)] = T.LAKE
	cells.merge(extra, true)
	return _world.map(cells)


## The traveller on `cell`, facing `facing`, arrived there.
func _player(cell := SHORE, facing := RIGHT) -> WgWalker:
	var walker := _world.walker(cell)
	walker.facing = facing
	_world.maps.traveller = walker
	_world.maps.traveller_arrived.emit(facing, null)
	return walker


## Ends a push, as two frames without one do.
func _let_go(walker: WgWalker) -> void:
	walker.advance(0.0)
	walker.advance(0.0)


func _ride_config(settings: Dictionary) -> void:
	_world.sandbox.write_json("config/ride.json", settings)


func _wanted() -> int:
	return _world.events.commons.wanted


func _bumps(walker: WgWalker) -> Array[Vector2i]:
	var bumps: Array[Vector2i] = []
	walker.bumped.connect(func(direction: Vector2i) -> void: bumps.append(direction))
	return bumps


func test_a_walker_never_steps_onto_water_and_a_swimmer_never_off_it() -> void:
	_lake()
	var walker := _world.walker(SHORE)
	var swimmer := _world.walker(Vector2i(5, 2))
	swimmer.swims = true
	assert_bool(walker.can_step(RIGHT)).is_false()
	assert_bool(walker.can_step(UP)).is_true()
	assert_bool(swimmer.can_step(RIGHT)).is_true()
	assert_bool(swimmer.can_step(LEFT)).is_false()
	# No walker: none swims.
	assert_bool(_world.tiles.can_step(SHORE, RIGHT)).is_false()


func test_a_swimmer_jumps_a_ledge_in_the_water_and_a_walker_never_lands_in_it() -> void:
	_lake()
	var swimmer := _world.walker(WATER)
	swimmer.swims = true
	var walker := _world.walker(Vector2i(2, 5))
	assert_bool(swimmer.can_step(DOWN)).is_true()
	assert_bool(walker.can_step(DOWN)).is_false()
	# Walking onto the ledge from its side is no jump: refused.
	var beside := _world.walker(Vector2i(5, 6))
	beside.swims = true
	assert_bool(beside.can_step(RIGHT)).is_false()


func test_a_walker_on_a_deck_crosses_over_the_water_below() -> void:
	var map := _lake()
	T.layer(map, _world.tile_set, {Vector2i(5, 3): T.DECK, Vector2i(5, 4): T.DECK}, 1)
	_world.tiles.forget_layers()
	var walker := _world.walker(Vector2i(5, 3))
	walker.level = 1
	assert_bool(walker.can_step(DOWN)).is_true()


func test_the_action_key_facing_water_runs_the_surf_event() -> void:
	_lake()
	_ride_config({"surf_event": 9})
	var player := _player()
	await _world.walkers.interact(player)
	assert_int(_wanted()).is_equal(9)


func test_with_no_surf_event_the_action_key_facing_water_runs_nothing() -> void:
	_lake()
	var player := _player()
	await _world.walkers.interact(player)
	assert_int(_wanted()).is_equal(0)


func test_the_action_key_runs_nothing_facing_land_off_the_ground_or_surfing() -> void:
	var map := _lake()
	# A deck over the lake, walked along from (5, 3) to (5, 4).
	T.layer(map, _world.tile_set, {Vector2i(5, 3): T.DECK, Vector2i(5, 4): T.DECK}, 1)
	_world.tiles.forget_layers()
	_ride_config({"surf_event": 9})
	var player := _player(SHORE, UP)
	await _world.walkers.interact(player)
	assert_int(_wanted()).is_equal(0)
	player.place_at(Vector2i(5, 3), 1, DOWN)
	await _world.walkers.interact(player)
	assert_int(_wanted()).is_equal(0)
	var swimmer := _player(Vector2i(6, 5))
	_ride.surf()
	await _world.walkers.interact(swimmer)
	assert_int(_wanted()).is_equal(0)


func test_walking_into_water_runs_the_surf_event_only_while_its_condition_holds() -> void:
	_lake()
	_ride_config({"surf_event": 9, "surf_on_bump": "near_water"})
	var player := _player()
	var bumps := _bumps(player)
	assert_bool(player.step(RIGHT)).is_false()
	assert_int(_wanted()).is_equal(0)
	assert_array(bumps).is_equal([RIGHT])
	_let_go(player)
	_world.story.set_flag(&"near_water")
	assert_bool(player.step(RIGHT)).is_false()
	assert_int(_wanted()).is_equal(9)
	# The moment took the bump: no sound, no signal.
	assert_array(bumps).is_equal([RIGHT])


func test_with_no_condition_walking_into_water_is_a_wall() -> void:
	_lake()
	_ride_config({"surf_event": 9})
	var player := _player()
	var bumps := _bumps(player)
	assert_bool(player.step(RIGHT)).is_false()
	assert_int(_wanted()).is_equal(0)
	assert_array(bumps).is_equal([RIGHT])


func test_a_player_held_or_walked_by_a_script_starts_no_moment() -> void:
	_lake()
	_ride_config({"surf_event": 9, "surf_on_bump": "near_water"})
	_world.story.set_flag(&"near_water")
	var player := _player()
	var hold := _world.walkers.occupy(player, self)
	player.step(RIGHT)
	assert_int(_wanted()).is_equal(0)
	_world.walkers.release(player, hold)
	_let_go(player)
	_world.walkers.drive(player, func(_walker: WgWalker, _delta: float) -> void: pass)
	player.step(RIGHT)
	assert_int(_wanted()).is_equal(0)
	_world.walkers.undrive(player)
	_let_go(player)
	player.step(RIGHT)
	assert_int(_wanted()).is_equal(9)


func test_surfing_steps_onto_the_water_and_keeps_the_bike_for_the_way_back() -> void:
	_lake()
	var player := _player()
	var changes: Array[StringName] = []
	_ride.changed.connect(func(mode: StringName) -> void: changes.append(mode))
	_ride.ride(&"bike")
	assert_bool(_ride.surf()).is_true()
	assert_str(_ride.mode).is_equal("surf")
	assert_bool(_ride.surfing()).is_true()
	assert_bool(player.swims).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(WATER)
	player.facing = LEFT
	assert_bool(_ride.land()).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(SHORE)
	assert_str(_ride.mode).is_equal("bike")
	assert_bool(player.swims).is_false()
	assert_array(changes).is_equal([&"bike", &"surf", &"bike"])


func test_surfing_is_refused_with_no_water_ahead_or_surfing_already() -> void:
	_lake()
	var player := _player(SHORE, UP)
	assert_bool(_ride.surf()).is_false()
	assert_str(_ride.mode).is_equal("")
	assert_bool(player.swims).is_false()
	player.facing = RIGHT
	_ride.surf()
	assert_bool(_ride.surf()).is_false()
	assert_str(", ".join(_world.logged)).contains("surf: no water").contains("surfing already")


func test_a_surf_whose_step_is_refused_changes_nothing() -> void:
	_lake()
	var player := _player(Vector2i(4, 6), UP)
	player.step(UP)
	player.facing = RIGHT
	assert_bool(_ride.surf()).is_false()
	assert_str(_ride.mode).is_equal("")
	assert_bool(player.swims).is_false()


func test_standing_on_water_already_the_player_just_surfs() -> void:
	_lake()
	var player := _player(WATER, UP)
	assert_bool(_ride.surf()).is_true()
	assert_bool(player.is_moving).is_false()
	assert_bool(player.swims).is_true()


func test_a_surfer_walking_into_land_opens_the_way_and_runs_the_land_event() -> void:
	_lake()
	_ride_config({"land_event": 10})
	var player := _player(WATER, LEFT)
	_ride.surf()
	var bumps := _bumps(player)
	assert_bool(player.can_step(LEFT)).is_false()
	assert_bool(player.step(LEFT)).is_false()
	assert_int(_wanted()).is_equal(10)
	assert_array(bumps).is_empty()
	# The event's step goes through the way opened, still surfing.
	assert_bool(player.step(LEFT)).is_true()
	assert_bool(_ride.surfing()).is_true()
	player.advance(1.0)
	assert_str(_ride.mode).is_equal("")
	assert_bool(player.swims).is_false()


func test_with_no_land_event_the_engine_lands_the_player_at_its_next_free_frame() -> void:
	_lake()
	var player := _player(WATER, LEFT)
	_ride.ride(&"acro_bike")
	_ride.surf()
	player.step(LEFT)
	assert_int(_wanted()).is_equal(0)
	assert_bool(player.is_moving).is_false()
	_ride.advance(0.0)
	assert_bool(player.is_moving).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(SHORE)
	assert_str(_ride.mode).is_equal("acro_bike")


func test_the_way_out_closes_once_a_step_ends_and_lets_no_other_walker_through() -> void:
	_lake()
	_ride_config({"land_event": 10})
	var player := _player(Vector2i(5, 4), LEFT)
	_ride.surf()
	var other := _world.walker(Vector2i(5, 3))
	other.swims = true
	player.step(LEFT)
	assert_bool(player.can_step(LEFT)).is_true()
	assert_bool(_world.tiles.can_step(Vector2i(5, 4), LEFT, 0, other)).is_false()
	player.step(DOWN)
	player.advance(1.0)
	assert_that(player.cell).is_equal(WATER)
	assert_bool(_world.tiles.can_step(Vector2i(5, 4), LEFT, 0, player)).is_false()


func test_a_surfer_walking_into_a_waterfall_runs_its_event_or_bumps() -> void:
	_lake()
	_ride_config({"water_events": {"waterfall": 26}})
	var player := _player(Vector2i(7, 3), UP)
	_ride.surf()
	var bumps := _bumps(player)
	assert_bool(player.step(UP)).is_false()
	assert_int(_wanted()).is_equal(26)
	assert_array(bumps).is_empty()
	_world.events.commons.wanted = 0
	_ride.config().water_events.clear()
	_let_go(player)
	player.step(UP)
	assert_int(_wanted()).is_equal(0)
	assert_array(bumps).is_equal([UP])


func test_a_surfer_walking_into_a_wall_bumps() -> void:
	_lake({Vector2i(4, 5): T.WALL})
	_ride_config({"land_event": 10})
	var player := _player(WATER, LEFT)
	_ride.surf()
	var bumps := _bumps(player)
	assert_bool(player.step(LEFT)).is_false()
	assert_int(_wanted()).is_equal(0)
	assert_array(bumps).is_equal([LEFT])


func test_landing_is_refused_facing_water_and_on_land_ends_surfing_at_once() -> void:
	_lake()
	var player := _player(Vector2i(6, 5), RIGHT)
	_ride.surf()
	assert_bool(_ride.land()).is_false()
	assert_bool(_ride.surfing()).is_true()
	assert_str(", ".join(_world.logged)).contains("land: no land")
	player.place_at(SHORE)
	assert_bool(_ride.land()).is_true()
	assert_str(_ride.mode).is_equal("")
	# On foot, landing does nothing and is no fault.
	assert_bool(_ride.land()).is_true()


func test_a_surfer_stepping_through_walls_onto_land_and_jumping_back_in_still_surfs() -> void:
	_lake()
	var player := _player(Vector2i(6, 5), LEFT)
	_ride.surf()
	# A ramp's event: through walls onto the shore, then a jump back in.
	player.passes_walls = true
	assert_bool(player.step(LEFT)).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(WATER)
	assert_bool(player.step(LEFT)).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(SHORE)
	assert_bool(_ride.surfing()).is_true()
	assert_bool(player.jump_by(Vector2i(2, 0), 0.5)).is_true()
	player.advance(1.0)
	player.passes_walls = false
	assert_that(player.cell).is_equal(Vector2i(6, 5))
	assert_str(_ride.mode).is_equal("surf")
	assert_bool(player.swims).is_true()


func test_a_bike_is_refused_while_surfing_and_held_keeps_the_player_on_it() -> void:
	_lake()
	_player(WATER)
	assert_bool(_ride.ride(&"car")).is_false()
	_ride.surf()
	assert_bool(_ride.ride(&"bike")).is_false()
	assert_bool(_ride.get_off()).is_false()
	assert_str(_ride.mode).is_equal("surf")
	_ride.reset()
	assert_bool(_ride.ride(&"bike")).is_true()
	assert_bool(_ride.riding()).is_true()
	_ride.held = true
	assert_bool(_ride.get_off()).is_false()
	assert_bool(_ride.ride(&"acro_bike")).is_true()
	_ride.held = false
	assert_bool(_ride.get_off()).is_true()
	assert_str(_ride.mode).is_equal("")
	assert_str(", ".join(_world.logged)).contains("'car' is no bike").contains("held on the bike")


func test_the_ride_is_a_story_term() -> void:
	_lake()
	_player()
	assert_bool(_world.story.check("ride:")).is_true()
	_ride.ride(&"bike")
	assert_bool(_world.story.check("ride:bike")).is_true()
	assert_bool(_world.story.check("ride:")).is_false()
	assert_bool(_world.story.check("!ride:surf")).is_true()


func test_the_ride_is_saved_and_an_unknown_one_is_on_foot() -> void:
	_lake()
	var player := _player(WATER)
	_ride.ride(&"bike")
	_ride.held = true
	_ride.reset()
	assert_bool(_ride.held).is_false()
	_ride.restore({"mode": "surf", "before": "bike", "held": true})
	assert_dict(_ride.state()).is_equal({"mode": "surf", "before": "bike", "held": true})
	assert_bool(player.swims).is_true()
	_ride.reset()
	assert_bool(player.swims).is_false()
	_ride.restore({"mode": "car"})
	assert_str(_ride.mode).is_equal("")
	assert_str(", ".join(_world.logged)).contains("'car' is unknown")
	_ride.restore({"mode": "bike", "before": "bike"})
	assert_dict(_ride.state()).is_equal({"mode": "bike", "before": "", "held": false})


func test_a_warp_onto_land_ends_surfing_and_onto_water_keeps_it() -> void:
	_lake()
	var player := _player(WATER)
	_ride.surf()
	player.place_at(Vector2i(6, 5))
	_world.maps.traveller_arrived.emit(RIGHT, null)
	assert_bool(_ride.surfing()).is_true()
	assert_bool(player.swims).is_true()
	player.place_at(SHORE)
	_world.maps.traveller_arrived.emit(RIGHT, null)
	assert_str(_ride.mode).is_equal("")
	assert_bool(player.swims).is_false()


func test_surf_from_the_party_is_usable_only_facing_water_it_can_reach() -> void:
	_lake()
	_ride_config({"surf_event": 9})
	var player := _player(SHORE, UP)
	assert_bool(_world.hooks.filter(&"map_move_usable", true, [null, 9])).is_false()
	assert_bool(_world.hooks.filter(&"map_move_usable", true, [null, 5])).is_true()
	player.facing = RIGHT
	assert_bool(_world.hooks.filter(&"map_move_usable", true, [null, 9])).is_true()
	assert_bool(_world.hooks.filter(&"map_move_usable", false, [null, 9])).is_false()


func test_the_ride_command_changes_the_ride() -> void:
	_lake()
	_player()
	var running := Run.new(_world.events)
	var command := WgEventRide.new()
	for mode: StringName in [&"bike", &"", &"surf"]:
		command.mode = mode
		assert_bool(command.run(running)).is_true()
		assert_str(_ride.mode).is_equal(mode)
	(_world.maps.traveller as WgWalker).place_at(SHORE)
	command.mode = &"land"
	command.run(running)
	assert_str(_ride.mode).is_equal("")
