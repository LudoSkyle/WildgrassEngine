extends GdUnitTestSuite

# Arrows (the reference's Rocket hideout): a walker stepping on one slides
# its way, on past it, until something stops it or it stands on a stop; a
# turning arrow turns it a quarter left at each cell.

const World := preload("res://tests/support/walking_world.gd")
const Steady := preload("res://tests/support/steady_controller.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The ways `walker` faces as each of its steps starts.
func _facings(walker: WgWalker) -> Array[Vector2i]:
	var seen: Array[Vector2i] = []
	walker.step_started.connect(
		func(_from: Vector2i, _to: Vector2i) -> void: seen.append(walker.facing)
	)
	return seen


func test_an_arrow_slides_the_walker_its_way_on_past_it_until_stopped() -> void:
	_world.map({Vector2i(2, 1): T.ARROW_DOWN, Vector2i(2, 5): T.WALL, Vector2i(1, 4): T.ICE})
	var steady := Steady.new()
	steady.direction = Vector2i.ZERO
	var walker := _world.walker(Vector2i(1, 1), steady)
	var facings := _facings(walker)
	walker.step(RIGHT)
	walker.advance(3.0)
	assert_that(walker.cell).is_equal(Vector2i(2, 4))
	assert_bool(walker.is_sliding).is_false()
	assert_int(steady.asked).is_equal(0)
	assert_array(facings).is_equal([RIGHT, DOWN, DOWN, DOWN])
	# Stopped, the arrow is forgotten: ice slides it on the way it went.
	walker.step(LEFT)
	walker.advance(1.0)
	assert_that(walker.cell).is_equal(Vector2i(0, 4))
	assert_bool(walker.is_sliding).is_false()


func test_a_stop_ends_an_arrow_s_slide_on_it() -> void:
	_world.map({Vector2i(2, 1): T.ARROW_DOWN, Vector2i(2, 3): T.SLIDE_STOP})
	var walker := _world.walker(Vector2i(1, 1))
	walker.step(RIGHT)
	walker.advance(3.0)
	assert_that(walker.cell).is_equal(Vector2i(2, 3))
	assert_bool(walker.is_sliding).is_false()


func test_a_turning_arrow_turns_the_walker_a_quarter_left_at_each_cell() -> void:
	_world.map({Vector2i(2, 1): T.TURNING_ARROW_RIGHT, Vector2i(5, 1): T.WALL})
	var walker := _world.walker(Vector2i(1, 1))
	var facings := _facings(walker)
	walker.step(RIGHT)
	walker.advance(3.0)
	assert_that(walker.cell).is_equal(Vector2i(4, 1))
	assert_array(facings).is_equal([RIGHT, UP, LEFT])
	# Stopped by the wall, it turned once more, as the reference's.
	assert_that(walker.facing).is_equal(DOWN)


func test_a_slope_on_the_way_forgets_the_arrow() -> void:
	_world.map({Vector2i(2, 1): T.TURNING_ARROW_RIGHT, Vector2i(3, 1): T.SLOPE})
	var walker := _world.walker(Vector2i(1, 1))
	walker.step(RIGHT)
	walker.advance(3.0)
	# Right onto the slope, down it, then off it: stopped.
	assert_that(walker.cell).is_equal(Vector2i(3, 2))
	assert_bool(walker.is_sliding).is_false()


func test_a_walker_that_does_not_slide_walks_over_arrows() -> void:
	_world.map({Vector2i(2, 1): T.ARROW_DOWN})
	var walker := _world.walker(Vector2i(1, 1))
	walker.slides = false
	walker.step(RIGHT)
	walker.advance(3.0)
	assert_that(walker.cell).is_equal(Vector2i(2, 1))
