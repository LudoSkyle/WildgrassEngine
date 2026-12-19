extends GdUnitTestSuite

# Side stairs (tile data `stairs`): a step sideways climbs them or comes
# down them diagonally, as the reference's.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Ground; side stairs going up left in column 4, rows 2 to 6, and going
	# up right in column 7, rows 2 to 6; a wall at (5, 7).
	var cells := {}
	for y in 10:
		for x in 10:
			cells[Vector2i(x, y)] = T.GROUND
	for y in range(2, 7):
		cells[Vector2i(4, y)] = T.STAIRS_LEFT
		cells[Vector2i(7, y)] = T.STAIRS_RIGHT
	cells[Vector2i(5, 7)] = T.WALL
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
