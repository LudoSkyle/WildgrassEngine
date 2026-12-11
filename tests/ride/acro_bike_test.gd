extends GdUnitTestSuite

# The Acro Bike (feature 36): the wheelie, the hops and the hop spots, as
# the reference's.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

const UP := Vector2i.UP
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT
const DOWN := Vector2i.DOWN
const ACTIONS := ["ui_up", "ui_down", "ui_left", "ui_right", "run"]

var _world: World
var _ride: WgRideService
var _added_run := false


func before_test() -> void:
	_world = World.new(self)
	_ride = _world.services.ride
	_added_run = not InputMap.has_action("run")
	if _added_run:
		InputMap.add_action("run")
	var rules := _ride.config()
	rules.wheelie_seconds = 0.4
	rules.hop_wait = 0.5
	rules.hop_every = 0.1
	rules.hop_seconds = [0.2, 0.25, 0.3]
	rules.held_flag = "held"


func after_test() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)
	if _added_run:
		InputMap.erase_action("run")
	_world.root.free()
	_world.cleanup()


## The traveller on `cell`, facing `facing`, arrived there, on the Acro Bike.
func _player(cell: Vector2i, facing := RIGHT) -> WgWalker:
	var walker := _world.walker(cell)
	walker.facing = facing
	_world.maps.traveller = walker
	_world.maps.traveller_arrived.emit(facing, null)
	_ride.ride(&"acro_bike")
	return walker


## Holds the run action until the player is up on its back wheel.
func _rear_up() -> void:
	Input.action_press("run")
	_ride.advance(0.01)
	_ride.advance(0.4)


## Up on its back wheel, held still until it hops in place, then landed:
## the player is hopping.
func _start_hopping(player: WgWalker) -> void:
	_rear_up()
	_ride.advance(0.1)
	player.advance(0.2)


## `count` frames of the player and the ride, a 60th of a second each.
func _frames(player: WgWalker, count: int) -> void:
	for frame in count:
		player.advance(1.0 / 60.0)
		_ride.advance(1.0 / 60.0)


func _steps_taken(player: WgWalker, direction: Vector2i) -> bool:
	return bool(_world.hooks.filter(&"step_taken", false, [player, direction]))


func test_the_run_action_held_rears_the_player_up_held_still_released_it_comes_down() -> void:
	_world.map({})
	var player := _player(Vector2i(5, 5))
	Input.action_press("run")
	_ride.advance(0.01)
	assert_str(_ride.wheelie).is_equal("rising")
	assert_bool(_world.walkers.is_busy(player)).is_true()
	_ride.advance(0.3)
	assert_str(_ride.wheelie).is_equal("rising")
	_ride.advance(0.1)
	assert_str(_ride.wheelie).is_equal("up")
	assert_bool(_world.walkers.is_busy(player)).is_false()
	Input.action_release("run")
	_ride.advance(0.01)
	assert_str(_ride.wheelie).is_equal("lowering")
	assert_bool(_world.walkers.is_busy(player)).is_true()
	_ride.advance(0.4)
	assert_str(_ride.wheelie).is_empty()
	assert_bool(_world.walkers.is_busy(player)).is_false()
	# Held by something else (a talk), it does not rear up.
	var talk := _world.walkers.occupy(player, self)
	Input.action_press("run")
	_ride.advance(0.01)
	assert_str(_ride.wheelie).is_empty()
	_world.walkers.release(player, talk)
	# On the bike, the run action does nothing.
	_ride.ride(&"bike")
	_ride.advance(0.01)
	assert_str(_ride.wheelie).is_empty()


func test_held_still_in_a_wheelie_it_hops_in_place_then_again_each_hop_every() -> void:
	_world.map({})
	var player := _player(Vector2i(5, 5))
	_rear_up()
	# 0.41 s held: short of the 0.5 s wait.
	assert_bool(player.is_jumping).is_false()
	_ride.advance(0.1)
	assert_bool(player.is_jumping).is_true()
	assert_that(player.destination).is_equal(Vector2i(5, 5))
	player.advance(0.19)
	assert_bool(player.is_jumping).is_true()
	player.advance(0.01)
	assert_bool(player.is_jumping).is_false()
	_ride.advance(0.05)
	assert_bool(player.is_jumping).is_false()
	_ride.advance(0.05)
	assert_bool(player.is_jumping).is_true()
	player.advance(0.2)
	# Released, standing: no more hops, and it comes down.
	Input.action_release("run")
	_ride.advance(0.5)
	assert_bool(player.is_jumping).is_false()
	assert_str(_ride.wheelie).is_equal("lowering")


func test_no_hop_in_place_on_ice() -> void:
	_world.map({Vector2i(5, 5): T.ICE})
	var player := _player(Vector2i(5, 5))
	_rear_up()
	_ride.advance(1.0)
	assert_bool(player.is_jumping).is_false()


func test_hopping_a_way_pressed_hops_a_cell_once_it_waited_on_the_ground() -> void:
	_world.map({})
	var player := _player(Vector2i(5, 5))
	# Not hopping: the step is the walker's.
	assert_bool(_steps_taken(player, RIGHT)).is_false()
	_start_hopping(player)
	Input.action_press("ui_right")
	# Landed just now: it waits on the ground, the step taken.
	assert_bool(_steps_taken(player, RIGHT)).is_true()
	assert_bool(player.is_moving).is_false()
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, RIGHT)).is_true()
	assert_bool(player.is_jumping).is_true()
	assert_that(player.destination).is_equal(Vector2i(6, 5))
	player.advance(0.25)
	assert_that(player.cell).is_equal(Vector2i(6, 5))
	# Onto the bike, the next step is the walker's at once.
	_ride.ride(&"bike")
	assert_bool(_steps_taken(player, RIGHT)).is_false()


func test_hopping_it_goes_two_over_a_ledge_and_steps_onto_ice_or_into_a_wall() -> void:
	(
		_world
		. map(
			{
				Vector2i(5, 6): T.LEDGE,
				Vector2i(6, 5): T.ICE,
				Vector2i(4, 5): T.WALL,
			}
		)
	)
	var player := _player(Vector2i(5, 5), DOWN)
	_start_hopping(player)
	Input.action_press("ui_down")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, DOWN)).is_true()
	assert_that(player.destination).is_equal(Vector2i(5, 7))
	player.advance(0.3)
	assert_that(player.cell).is_equal(Vector2i(5, 7))
	player.place_at(Vector2i(5, 5))
	Input.action_release("ui_down")
	_ride.advance(0.1)
	player.advance(0.2)
	assert_bool(_steps_taken(player, RIGHT)).is_false()
	assert_bool(_steps_taken(player, LEFT)).is_false()


func test_a_hop_spot_is_hopped_onto_holds_the_player_and_hops_it_by_itself() -> void:
	_world.map({Vector2i(6, 5): T.HOP})
	var player := _player(Vector2i(5, 5))
	# A hop spot is solid: no step onto it.
	assert_bool(player.step(RIGHT)).is_false()
	_start_hopping(player)
	Input.action_press("ui_right")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, RIGHT)).is_true()
	player.advance(0.25)
	assert_that(player.cell).is_equal(Vector2i(6, 5))
	Input.action_release("ui_right")
	Input.action_release("run")
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_true()
	assert_bool(_ride.held).is_false()
	assert_bool(_world.story.has(&"held")).is_true()
	assert_bool(_ride.get_off()).is_false()
	# No run held: it hops by itself.
	assert_bool(player.is_jumping).is_false()
	_ride.advance(0.1)
	assert_bool(player.is_jumping).is_true()
	player.advance(0.2)
	# A script clearing the flag on the spot is refused.
	_world.story.clear_flag(&"held")
	assert_bool(_world.story.has(&"held")).is_true()
	# Back off it, hopping still: let go.
	Input.action_press("ui_left")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, LEFT)).is_true()
	player.advance(0.25)
	assert_that(player.cell).is_equal(Vector2i(5, 5))
	Input.action_release("ui_left")
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_false()
	assert_bool(_world.story.has(&"held")).is_false()
	assert_bool(_ride.get_off()).is_true()


func test_a_hop_spot_holds_no_one_on_the_bike_and_the_hold_is_not_saved() -> void:
	_world.map({Vector2i(5, 5): T.HOP})
	var player := _player(Vector2i(5, 5))
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_true()
	assert_bool(_ride.state()["held"]).is_false()
	_ride.ride(&"bike")
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_false()
	assert_bool(_world.story.has(&"held")).is_false()
	_ride.advance(1.0)
	assert_bool(player.is_jumping).is_false()


func test_blacking_out_mid_wheelie_lets_the_player_go() -> void:
	_world.map({})
	var player := _player(Vector2i(5, 5))
	Input.action_press("run")
	_ride.advance(0.01)
	assert_bool(_world.walkers.is_busy(player)).is_true()
	_world.hooks.run(&"blacked_out", [null])
	_ride.advance(0.01)
	assert_str(_ride.wheelie).is_empty()
	assert_bool(_world.walkers.is_busy(player)).is_false()


func test_the_acro_bike_s_times_cannot_be_negative_and_hops_want_three() -> void:
	var rules := WgRideConfig.new()
	var problems := rules.load_data({"hop_wait": -1.0, "hop_seconds": [0.2, 0.3]}, "ride")
	assert_int(problems.size()).is_equal(2)
	assert_float(rules.hop_wait).is_equal(0.0)
	assert_array(rules.hop_seconds).is_equal([0.2, 0.233, 0.267])
	rules = WgRideConfig.new()
	problems = rules.load_data({"hop_seconds": [0.2, 0.0, 0.3]}, "ride")
	assert_int(problems.size()).is_equal(1)
	assert_array(rules.hop_seconds).is_equal([0.2, 0.233, 0.267])


func test_riding_on_the_run_action_rears_up_at_the_next_cell_and_comes_down_at_another() -> void:
	_world.map({})
	var player := _world.walker(Vector2i(2, 5), WgPlayerInput.new())
	player.facing = RIGHT
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(RIGHT, null)
	_ride.ride(&"acro_bike")
	Input.action_press("ui_right")
	_frames(player, 30)
	assert_int(player.cell.x).is_greater(2)
	Input.action_press("run")
	_frames(player, 10)
	assert_str(_ride.wheelie).is_equal("rising")
	var at := player.cell
	_frames(player, 12)
	assert_that(player.cell).is_equal(at)
	_frames(player, 30)
	assert_str(_ride.wheelie).is_equal("up")
	assert_int(player.cell.x).is_greater(at.x)
	Input.action_release("run")
	_frames(player, 10)
	assert_str(_ride.wheelie).is_equal("lowering")


func test_hopping_a_new_way_pressed_hops_though_the_way_faced_is_walled() -> void:
	_world.map({Vector2i(6, 5): T.WALL})
	var player := _player(Vector2i(5, 5))
	_start_hopping(player)
	Input.action_press("ui_right")
	assert_bool(_steps_taken(player, RIGHT)).is_false()
	Input.action_press("ui_up")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, UP)).is_true()
	assert_that(player.destination).is_equal(Vector2i(5, 4))


func test_no_hop_in_place_on_a_current_or_a_slope_and_a_ramp_ahead_is_stepped_onto() -> void:
	(
		_world
		. map(
			{
				Vector2i(5, 5): T.RAPIDS_LEFT,
				Vector2i(8, 5): T.SLOPE,
				Vector2i(3, 8): T.RAMP,
			}
		)
	)
	var player := _player(Vector2i(5, 5))
	_rear_up()
	_ride.advance(1.0)
	assert_bool(player.is_jumping).is_false()
	player.place_at(Vector2i(8, 5))
	_ride.advance(1.0)
	assert_bool(player.is_jumping).is_false()
	# Off them, nothing counted yet: the whole wait.
	player.place_at(Vector2i(2, 8))
	_ride.advance(0.5)
	assert_bool(player.is_jumping).is_true()
	player.advance(0.2)
	assert_bool(_steps_taken(player, RIGHT)).is_false()


func test_a_hop_in_place_sets_off_nothing_under_the_player_a_hop_onto_a_cell_does() -> void:
	_world.map({})
	var player := _player(Vector2i(5, 5))
	var triggered: Array[Vector2i] = []
	for cell: Vector2i in [Vector2i(5, 5), Vector2i(6, 5)]:
		var trigger := WgTrigger.new()
		trigger.position = _world.tiles.center_of(cell)
		_world.maps.current.entities_node().add_child(trigger)
		trigger.triggered.connect(func(_walker: WgWalker) -> void: triggered.append(cell))
	_start_hopping(player)
	_ride.advance(0.1)
	player.advance(0.2)
	assert_array(triggered).is_empty()
	Input.action_press("ui_right")
	_ride.advance(0.1)
	_steps_taken(player, RIGHT)
	player.advance(0.25)
	assert_array(triggered).is_equal([Vector2i(6, 5)])


func test_a_hop_onto_a_cracked_floor_turns_it_the_player_falling_through() -> void:
	_world.map({Vector2i(6, 5): T.CRACKED})
	_ride.config().hole_event = 8
	var started: Array[int] = []
	_ride.start_common = func(number: int) -> void: started.append(number)
	var player := _player(Vector2i(5, 5))
	_start_hopping(player)
	Input.action_press("ui_right")
	_ride.advance(0.1)
	_steps_taken(player, RIGHT)
	player.advance(0.25)
	assert_bool(_world.tiles.data(Vector2i(6, 5), &"hole") == true).is_true()
	assert_array(started).is_equal([8])


func test_no_trick_while_a_screen_is_open_or_a_warp_runs() -> void:
	_world.map({Vector2i(5, 5): T.HOP})
	var player := _player(Vector2i(5, 5))
	_world.screens.register(&"menu", _world.sandbox.scene("menu.tscn", RecordingScreen))
	var menu := _world.screens.open(&"menu")
	Input.action_press("run")
	_ride.advance(1.0)
	assert_str(_ride.wheelie).is_empty()
	assert_bool(player.is_jumping).is_false()
	menu.close()
	_world.maps.is_changing = true
	_ride.advance(1.0)
	assert_str(_ride.wheelie).is_empty()
	_world.maps.is_changing = false
	_ride.advance(0.01)
	assert_str(_ride.wheelie).is_equal("rising")


func test_at_a_cell_ridden_onto_the_run_action_released_brings_the_player_down() -> void:
	_world.map({})
	var player := _player(Vector2i(5, 5))
	_rear_up()
	Input.action_release("run")
	assert_bool(_steps_taken(player, RIGHT)).is_true()
	assert_str(_ride.wheelie).is_equal("lowering")
	assert_bool(player.is_moving).is_false()
