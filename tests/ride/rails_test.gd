extends GdUnitTestSuite

# The bikes' rails (feature 36), as the reference's.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT
const DOWN := Vector2i.DOWN
const ACTIONS := ["ui_up", "ui_down", "ui_left", "ui_right", "run"]
## A rail up and down from ramp to ramp, a rail beside it hopped onto, a
## left-right rail met at its foot, a jetty (a deck with no railings) and a
## ramp at its side.
const MAP := {
	Vector2i(5, 2): T.RAMP,
	Vector2i(5, 3): T.RAIL_UD,
	Vector2i(5, 4): T.RAIL_UD,
	Vector2i(5, 5): T.RAIL_UD,
	Vector2i(5, 6): T.RAMP,
	Vector2i(4, 5): T.RAIL_UD,
	Vector2i(6, 5): T.RAIL_LR,
	Vector2i(7, 5): T.RAMP,
	Vector2i(6, 4): T.JETTY,
	Vector2i(4, 4): T.RAMP,
}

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


## The traveller on `cell` above the ground, facing `facing`, arrived there,
## on `bike`.
func _player(
	cell: Vector2i, bike := &"bike", facing := DOWN, controller: WgWalkerController = null
) -> WgWalker:
	var walker := _world.walker(cell, controller)
	_world.maps.traveller = walker
	_world.maps.traveller_arrived.emit(facing, null)
	walker.place_at(cell, 1, facing)
	_ride.ride(bike)
	return walker


func _can_step(walker: WgWalker, cell: Vector2i, direction: Vector2i, level := 1) -> bool:
	return _world.tiles.can_step(cell, direction, level, walker)


## `count` frames of the player and the ride, a 60th of a second each.
func _frames(player: WgWalker, count: int) -> void:
	for frame in count:
		player.advance(1.0 / 60.0)
		_ride.advance(1.0 / 60.0)


func _steps_taken(player: WgWalker, direction: Vector2i) -> bool:
	return bool(_world.hooks.filter(&"step_taken", false, [player, direction]))


func test_above_the_ground_only_the_player_on_a_bike_steps_onto_a_rail_along_it() -> void:
	_world.map(MAP)
	var player := _player(Vector2i(5, 2))
	assert_bool(_can_step(player, Vector2i(5, 2), DOWN)).is_true()
	# Someone on the rail is in the way.
	var other := _world.walker(Vector2i(8, 8))
	other.place_at(Vector2i(5, 3), 1, DOWN)
	assert_bool(_can_step(player, Vector2i(5, 2), DOWN)).is_false()
	other.place_at(Vector2i(8, 8), 0, DOWN)
	_ride.ride(&"acro_bike")
	assert_bool(_can_step(player, Vector2i(5, 2), DOWN)).is_true()
	# Across a rail, no; along the left-right one met, yes.
	assert_bool(_can_step(player, Vector2i(5, 5), LEFT)).is_false()
	assert_bool(_can_step(player, Vector2i(5, 5), RIGHT)).is_true()
	# Off a rail, onto a ramp only, not a deck.
	assert_bool(_can_step(player, Vector2i(5, 4), RIGHT)).is_false()
	assert_bool(_can_step(player, Vector2i(5, 4), LEFT)).is_true()
	assert_bool(_can_step(player, Vector2i(5, 5), DOWN)).is_true()
	# Someone else on a bike, or the player on foot: never onto it.
	assert_bool(_can_step(other, Vector2i(5, 2), DOWN)).is_false()
	assert_bool(_ride.get_off()).is_true()
	assert_bool(_can_step(player, Vector2i(5, 2), DOWN)).is_false()
	# On the ground, the rule is the ground's, and a rail holds no one.
	_ride.ride(&"bike")
	assert_bool(_can_step(player, Vector2i(5, 3), LEFT, 0)).is_true()
	player.place_at(Vector2i(5, 3), 0, DOWN)
	assert_bool(_ride.holding()).is_false()


func test_on_a_rail_the_player_is_held_on_its_bike_and_the_flag_says_so() -> void:
	_world.map(MAP)
	var player := _player(Vector2i(5, 2))
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_false()
	assert_bool(player.step(DOWN)).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(Vector2i(5, 3))
	assert_int(player.level).is_equal(1)
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_true()
	assert_bool(_ride.held).is_false()
	assert_bool(_world.story.has(&"held")).is_true()
	assert_bool(_ride.get_off()).is_false()
	# A script clearing the flag on a rail is refused.
	_world.story.clear_flag(&"held")
	assert_bool(_world.story.has(&"held")).is_true()
	# Onto the ramp at its end: let go.
	player.place_at(Vector2i(5, 6), 1, DOWN)
	_ride.advance(0.01)
	assert_bool(_ride.holding()).is_false()
	assert_bool(_world.story.has(&"held")).is_false()
	assert_bool(_ride.get_off()).is_true()


func test_on_a_rail_the_player_faces_along_it_or_toward_a_ramp() -> void:
	_world.map(MAP)
	var player := _player(Vector2i(5, 4))
	player.turn(RIGHT)
	assert_that(player.facing).is_equal(DOWN)
	assert_bool(player.step(RIGHT)).is_false()
	assert_that(player.facing).is_equal(DOWN)
	player.turn(UP)
	assert_that(player.facing).is_equal(UP)
	player.turn(LEFT)
	assert_that(player.facing).is_equal(LEFT)
	# Off the rail, on its bike, it turns any way.
	player.place_at(Vector2i(2, 2), 0, DOWN)
	player.turn(RIGHT)
	assert_that(player.facing).is_equal(RIGHT)
	player.place_at(Vector2i(5, 4), 1, DOWN)
	# On foot (blacked out: held, it does not get off), it turns any way.
	player.turn(UP)
	_world.hooks.run(&"blacked_out", [null])
	player.turn(RIGHT)
	assert_that(player.facing).is_equal(RIGHT)


func test_tapped_or_held_across_a_rail_the_player_s_input_never_turns_it() -> void:
	_world.map(MAP)
	var player := _player(Vector2i(5, 4), &"bike", DOWN, WgPlayerInput.new())
	var turned: Array[Vector2i] = []
	player.turned.connect(func(way: Vector2i) -> void: turned.append(way))
	Input.action_press("ui_right")
	_frames(player, 2)
	Input.action_release("ui_right")
	_frames(player, 2)
	Input.action_press("ui_right")
	_frames(player, 30)
	assert_array(turned).is_empty()
	assert_that(player.facing).is_equal(DOWN)
	assert_that(player.cell).is_equal(Vector2i(5, 4))


func test_hopping_the_acro_bike_hops_onto_a_rail_any_way_facing_along_its_own() -> void:
	_world.map(MAP)
	var player := _player(Vector2i(5, 5), &"acro_bike")
	Input.action_press("run")
	_ride.advance(0.01)
	_ride.advance(0.4)
	_ride.advance(0.1)
	player.advance(0.2)
	Input.action_press("ui_left")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, LEFT)).is_true()
	assert_that(player.destination).is_equal(Vector2i(4, 5))
	assert_that(player.facing).is_equal(DOWN)
	player.advance(0.25)
	assert_int(player.level).is_equal(1)
	Input.action_release("ui_left")
	Input.action_press("ui_right")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, RIGHT)).is_true()
	player.advance(0.25)
	Input.action_release("ui_right")
	Input.action_press("ui_up")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, UP)).is_true()
	player.advance(0.25)
	assert_that(player.cell).is_equal(Vector2i(5, 4))
	# Off the rail onto a deck: no hop, and no step.
	Input.action_release("ui_up")
	Input.action_press("ui_right")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, RIGHT)).is_false()
	assert_bool(player.step(RIGHT)).is_false()
	# On the ground beside a rail, no hop onto it.
	player.place_at(Vector2i(4, 3), 0, DOWN)
	Input.action_release("ui_right")
	_ride.advance(0.1)
	player.advance(0.2)
	Input.action_press("ui_right")
	_ride.advance(0.1)
	assert_bool(_steps_taken(player, RIGHT)).is_false()


func test_saved_on_a_rail_the_hold_comes_back_from_where_the_player_stands() -> void:
	_world.map(MAP)
	_player(Vector2i(5, 4))
	_ride.restore({"mode": "acro_bike", "held": false})
	assert_bool(_ride.holding()).is_true()
	assert_bool(_ride.state()["held"]).is_false()
	assert_bool(_ride.get_off()).is_false()


func test_blacking_out_on_a_rail_gets_the_player_off_its_bike() -> void:
	_world.map(MAP)
	_player(Vector2i(5, 4))
	_world.hooks.run(&"blacked_out", [null])
	assert_str(_ride.mode).is_empty()
	assert_bool(_ride.holding()).is_false()
