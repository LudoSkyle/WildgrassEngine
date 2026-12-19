extends GdUnitTestSuite

# Stairs (tile data `stairs`): a step sideways climbs side stairs or comes
# down them diagonally, and a step on stairs may be slowed, as the
# reference's.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Ground; side stairs going up left in column 4, rows 2 to 6, and going
	# up right in column 7, rows 2 to 6; stairs going up in column 1, rows 2
	# to 6; a wall at (5, 7), a swamp's border at (5, 5).
	var cells := {}
	for y in 10:
		for x in 10:
			cells[Vector2i(x, y)] = T.GROUND
	for y in range(2, 7):
		cells[Vector2i(4, y)] = T.STAIRS_LEFT
		cells[Vector2i(7, y)] = T.STAIRS_RIGHT
		cells[Vector2i(1, y)] = T.STAIRS_UP
	cells[Vector2i(5, 7)] = T.WALL
	cells[Vector2i(5, 5)] = T.BOG
	_world.map(cells)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Where `walker` stands once its step `direction` is over, and whether the
## step started.
func _stepped(walker: WgWalker, direction: Vector2i) -> Array:
	var started := walker.step(direction)
	walker.advance(1.0)
	return [started, walker.cell]


func test_a_step_sideways_onto_stairs_going_up_that_way_climbs_them() -> void:
	var walker := _world.walker(Vector2i(5, 4))
	assert_array(_stepped(walker, LEFT)).is_equal([true, Vector2i(4, 3)])
	assert_that(walker.facing).is_equal(LEFT)
	var other := _world.walker(Vector2i(6, 4))
	assert_array(_stepped(other, RIGHT)).is_equal([true, Vector2i(7, 3)])


func test_stairs_going_on_nowhere_above_refuse_the_step_with_no_bump() -> void:
	var walker := _world.walker(Vector2i(5, 2))
	var bumps := []
	walker.bumped.connect(func(way: Vector2i) -> void: bumps.append(way))
	assert_array(_stepped(walker, LEFT)).is_equal([false, Vector2i(5, 2)])
	assert_that(walker.facing).is_equal(LEFT)
	assert_array(bumps).is_empty()


func test_a_step_off_stairs_the_other_way_goes_down_them() -> void:
	var walker := _world.walker(Vector2i(4, 3))
	assert_array(_stepped(walker, RIGHT)).is_equal([true, Vector2i(5, 4)])
	assert_that(walker.facing).is_equal(RIGHT)
	var other := _world.walker(Vector2i(7, 3))
	assert_array(_stepped(other, LEFT)).is_equal([true, Vector2i(6, 4)])
	# Down onto a wall, either way round the corner: refused.
	var blocked := _world.walker(Vector2i(4, 6))
	_world.walker(Vector2i(4, 7))
	assert_array(_stepped(blocked, RIGHT)).is_equal([false, Vector2i(4, 6)])


func test_other_steps_on_and_off_stairs_go_their_own_way() -> void:
	var walker := _world.walker(Vector2i(3, 4))
	assert_array(_stepped(walker, RIGHT)).is_equal([true, Vector2i(4, 4)])
	assert_array(_stepped(walker, Vector2i.UP)).is_equal([true, Vector2i(4, 3)])
	assert_array(_stepped(walker, Vector2i.DOWN)).is_equal([true, Vector2i(4, 4)])
	assert_array(_stepped(walker, LEFT)).is_equal([true, Vector2i(3, 4)])


func test_a_step_up_or_down_stairs_going_up_is_plain() -> void:
	var walker := _world.walker(Vector2i(1, 7))
	assert_array(_stepped(walker, Vector2i.UP)).is_equal([true, Vector2i(1, 6)])
	assert_array(_stepped(walker, Vector2i.UP)).is_equal([true, Vector2i(1, 5)])
	assert_array(_stepped(walker, Vector2i.DOWN)).is_equal([true, Vector2i(1, 6)])
	assert_array(_stepped(walker, RIGHT)).is_equal([true, Vector2i(2, 6)])


## The pace `walker` steps `direction` at, running or not; the step then
## ended.
func _pace(walker: WgWalker, direction: Vector2i, run := false) -> float:
	walker.step(direction, run)
	var pace := walker.step_pace
	walker.advance(1.0)
	return pace


func test_a_step_on_stairs_goes_at_its_share_of_the_pace_unless_slow_already() -> void:
	var movement := _world.walkers.movement()
	var walker := _world.walker(Vector2i(5, 4))
	# By default, not slowed.
	assert_float(_pace(walker, LEFT)).is_equal(movement.walk_pace)
	movement.stairs_factor = 0.5
	movement.stairs_slowest = 1.0
	var half := movement.walk_pace * 0.5
	# Coming down the side stairs, then climbing them, both halved; up them,
	# and off them sideways onto plain ground, not.
	assert_float(_pace(walker, RIGHT)).is_equal(half)
	assert_that(walker.cell).is_equal(Vector2i(5, 4))
	assert_float(_pace(walker, LEFT)).is_equal(half)
	assert_float(_pace(walker, Vector2i.UP)).is_equal(movement.walk_pace)
	var other := _world.walker(Vector2i(6, 4))
	assert_float(_pace(other, Vector2i.DOWN)).is_equal(movement.walk_pace)
	assert_float(_pace(other, RIGHT)).is_equal(half)
	assert_that(other.cell).is_equal(Vector2i(7, 4))
	# Up and down stairs going up, halved; onto them sideways, not.
	var climber := _world.walker(Vector2i(1, 7))
	assert_float(_pace(climber, Vector2i.UP)).is_equal(half)
	assert_float(_pace(climber, Vector2i.DOWN)).is_equal(movement.walk_pace)
	climber.place_at(Vector2i(0, 4))
	assert_float(_pace(climber, RIGHT)).is_equal(movement.walk_pace)
	assert_float(_pace(climber, Vector2i.UP)).is_equal(half)
	# Running, halved too; at the slowest pace or under, not.
	assert_float(_pace(climber, Vector2i.DOWN, true)).is_equal(movement.run_pace * 0.5)
	climber.pace = 1.0
	assert_float(_pace(climber, Vector2i.DOWN)).is_equal(1.0)
	# Down the side stairs into a swamp, the swamp's pace.
	var bogged := _world.walker(Vector2i(4, 4))
	assert_float(_pace(bogged, RIGHT)).is_equal(movement.swamp_paces[0])
	assert_that(bogged.cell).is_equal(Vector2i(5, 5))


func test_a_walker_led_keeps_to_its_leader_s_pace_on_stairs_or_not() -> void:
	var movement := _world.walkers.movement()
	movement.stairs_factor = 0.5
	movement.stairs_slowest = 1.0
	var leader := _world.walker(Vector2i(1, 6))
	var follower := _world.walker(Vector2i(1, 7))
	_world.walkers.lead(leader, follower)
	var half := movement.walk_pace * 0.5
	# Both onto the stairs: at half the pace, slowed once.
	leader.step(Vector2i.UP)
	assert_array([follower.destination, leader.step_pace, follower.step_pace]).is_equal(
		[Vector2i(1, 6), half, half]
	)
	leader.advance(1.0)
	follower.advance(1.0)
	# The leader off the top of the stairs, its walker led onto them: in step.
	leader.place_at(Vector2i(1, 2))
	follower.place_at(Vector2i(1, 3))
	leader.step(Vector2i.UP)
	assert_array([follower.destination, leader.step_pace, follower.step_pace]).is_equal(
		[Vector2i(1, 2), movement.walk_pace, movement.walk_pace]
	)
