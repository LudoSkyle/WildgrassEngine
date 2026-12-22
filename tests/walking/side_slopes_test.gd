extends GdUnitTestSuite

# Side slopes (tile data `side_slope`): a step off a band's high end goes a
# row up, a step onto it from its top a row down, and what the walker shows
# rises along the band, as the reference's.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Ground; a band rising right on row 5, columns 3 to 5, its top cell
	# (5, 4) tagged too; a band rising left on row 8, columns 7 and 8, its
	# top cell (7, 7) tagged too.
	var cells := {}
	for y in 10:
		for x in 12:
			cells[Vector2i(x, y)] = T.GROUND
	for x in range(3, 6):
		cells[Vector2i(x, 5)] = T.SIDE_SLOPE_RIGHT
	cells[Vector2i(5, 4)] = T.SIDE_SLOPE_RIGHT
	cells[Vector2i(7, 8)] = T.SIDE_SLOPE_LEFT
	cells[Vector2i(8, 8)] = T.SIDE_SLOPE_LEFT
	cells[Vector2i(7, 7)] = T.SIDE_SLOPE_LEFT
	_world.map(cells, Vector2i(12, 10))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The cells `walker` stands on after each of `ways`, its steps over.
func _walk(walker: WgWalker, ways: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for way in ways:
		walker.step(way)
		walker.advance(1.0)
		cells.append(walker.cell)
	return cells


## Moves `walker` on until its step is half done or more.
func _halfway(walker: WgWalker) -> void:
	while walker.step_progress < 0.5:
		walker.advance(0.01)


func test_up_a_slope_rising_right_the_step_off_its_high_end_goes_a_row_up() -> void:
	var walker := _world.walker(Vector2i(2, 5))
	assert_array(_walk(walker, [RIGHT, RIGHT, RIGHT, RIGHT, RIGHT])).is_equal(
		[Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 4), Vector2i(7, 4)]
	)
	assert_that(walker.facing).is_equal(RIGHT)


func test_onto_a_slope_from_its_top_the_step_goes_a_row_down() -> void:
	var walker := _world.walker(Vector2i(6, 4))
	assert_array(_walk(walker, [LEFT, LEFT, LEFT, LEFT])).is_equal(
		[Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5)]
	)
	assert_that(walker.facing).is_equal(LEFT)


func test_a_slope_rising_left_goes_up_leftwards_and_down_rightwards() -> void:
	var walker := _world.walker(Vector2i(9, 8))
	assert_array(_walk(walker, [LEFT, LEFT, LEFT])).is_equal(
		[Vector2i(8, 8), Vector2i(7, 8), Vector2i(6, 7)]
	)
	assert_array(_walk(walker, [RIGHT, RIGHT, RIGHT])).is_equal(
		[Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8)]
	)


func test_up_and_down_on_a_slope_and_a_blocked_high_end_are_plain() -> void:
	var walker := _world.walker(Vector2i(4, 5))
	assert_array(_walk(walker, [Vector2i.UP, Vector2i.DOWN])).is_equal(
		[Vector2i(4, 4), Vector2i(4, 5)]
	)
	# Off the high end with both ways round the corner taken: refused.
	_world.walker(Vector2i(6, 4))
	_world.walker(Vector2i(6, 5))
	assert_array(_walk(walker, [RIGHT, RIGHT])).is_equal([Vector2i(5, 5), Vector2i(5, 5)])
	assert_bool(walker.is_moving).is_false()


func test_what_it_shows_rises_along_the_band_and_stays_level_on_the_step_up() -> void:
	var walker := _world.walker(Vector2i(2, 5))
	assert_float(walker.lifted.y).is_equal(0.0)
	walker.step(RIGHT)
	_halfway(walker)
	var share := lerpf(0.0, 1.0 / 3.0, walker.step_progress)
	assert_float(walker.lifted.y).is_equal_approx(-16.0 * share, 0.001)
	walker.advance(1.0)
	assert_float(walker.lifted.y).is_equal_approx(-16.0 / 3.0, 0.001)
	_walk(walker, [RIGHT])
	assert_float(walker.lifted.y).is_equal_approx(-32.0 / 3.0, 0.001)
	_walk(walker, [RIGHT])
	assert_float(walker.lifted.y).is_equal_approx(-16.0, 0.001)
	# The step up a row: shown level, a whole cell above the band.
	var shown: float = walker.global_position.y + walker.lifted.y
	walker.step(RIGHT)
	_halfway(walker)
	assert_float(walker.global_position.y + walker.lifted.y).is_equal_approx(shown, 0.001)
	walker.advance(1.0)
	assert_array([walker.cell, walker.lifted.y]).is_equal([Vector2i(6, 4), 0.0])
	assert_float(walker.global_position.y).is_equal_approx(shown, 0.001)
