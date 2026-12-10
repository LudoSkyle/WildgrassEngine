extends GdUnitTestSuite

# Rapids (feature 36): a walker ending a step on a current slides its way
# until off it; the player turns a quarter left at each cell while the
# `current_turns` condition holds.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const DOWN := Vector2i.DOWN
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT
const UP := Vector2i.UP

var _world: World
var _ride: WgRideService


func before_test() -> void:
	_world = World.new(self)
	_ride = _world.services.ride


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Land on columns 0 to 4, the lake from column 5; a current down at (6, 4),
## one left at (6, 5), one left at (5, 7) into the shore.
func _lake() -> void:
	var cells := {}
	for x in range(5, 10):
		for y in 10:
			cells[Vector2i(x, y)] = T.LAKE
	cells[Vector2i(6, 4)] = T.RAPIDS_DOWN
	cells[Vector2i(6, 5)] = T.RAPIDS_LEFT
	cells[Vector2i(5, 7)] = T.RAPIDS_LEFT
	_world.map(cells)


## The player surfing on `cell`, facing `facing`.
func _surfer(cell: Vector2i, facing: Vector2i) -> WgWalker:
	var player := _world.walker(cell)
	player.facing = facing
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(facing, null)
	assert_bool(_ride.surf()).is_true()
	return player


func _facings(walker: WgWalker) -> Array[Vector2i]:
	var seen: Array[Vector2i] = []
	walker.step_started.connect(
		func(_from: Vector2i, _to: Vector2i) -> void: seen.append(walker.facing)
	)
	return seen


func test_a_current_pushes_its_way_facing_it_until_off_it() -> void:
	_lake()
	var player := _surfer(Vector2i(6, 3), DOWN)
	var facings := _facings(player)
	assert_bool(player.step(DOWN)).is_true()
	assert_bool(player.is_sliding).is_true()
	# At 7.5 cells a second: onto the first current, down onto the second.
	player.advance(0.3)
	assert_that(player.cell).is_equal(Vector2i(6, 5))
	assert_bool(player.is_sliding).is_true()
	# Then left, off it.
	player.advance(1.0)
	assert_that(player.cell).is_equal(Vector2i(5, 5))
	assert_bool(player.is_sliding).is_false()
	assert_bool(player.is_moving).is_false()
	assert_array(facings).is_equal([DOWN, DOWN, LEFT])
	assert_int(player.step_count).is_equal(3)


func test_a_current_into_what_stops_a_walker_leaves_it_there() -> void:
	_lake()
	var player := _surfer(Vector2i(5, 6), DOWN)
	assert_bool(player.step(DOWN)).is_true()
	player.advance(1.0)
	# Pushed left into the shore: it stays on the current, facing it.
	assert_array([player.cell, player.is_sliding, player.facing]).is_equal(
		[Vector2i(5, 7), false, LEFT]
	)
	# It swims off as it likes.
	assert_bool(player.step(DOWN)).is_true()
	player.advance(1.0)
	assert_that(player.cell).is_equal(Vector2i(5, 8))


func test_a_walker_that_does_not_slide_stays_on_a_current() -> void:
	_lake()
	var swimmer := _world.walker(Vector2i(6, 3))
	swimmer.swims = true
	swimmer.slides = false
	assert_bool(swimmer.step(DOWN)).is_true()
	swimmer.advance(1.0)
	assert_array([swimmer.cell, swimmer.is_sliding]).is_equal([Vector2i(6, 4), false])
	assert_that(swimmer.current_at(Vector2i(6, 4))).is_equal(DOWN)
	assert_that(swimmer.current_at(Vector2i(6, 3))).is_equal(Vector2i.ZERO)


func test_while_its_condition_holds_the_player_turns_a_quarter_left_each_cell() -> void:
	_lake()
	_world.sandbox.write_json("config/ride.json", {"current_turns": "switch_54"})
	var player := _surfer(Vector2i(6, 3), DOWN)
	var other := _world.walker(Vector2i(8, 2))
	other.swims = true
	var facings := _facings(player)
	_world.story.set_flag(&"switch_54")
	assert_bool(player.step(DOWN)).is_true()
	player.advance(1.0)
	# Down, then turned left of down (right), then left of right (up).
	assert_array(facings).is_equal([DOWN, RIGHT, UP])
	assert_that(player.cell).is_equal(Vector2i(5, 5))
	# Another walker, and the player once it no longer holds, face the way.
	var others := _facings(other)
	other.place_at(Vector2i(6, 3), 0, DOWN)
	player.place_at(Vector2i(9, 9))
	other.step(DOWN)
	other.advance(1.0)
	assert_array(others).is_equal([DOWN, DOWN, LEFT])
	_world.story.clear_flag(&"switch_54")
	facings.clear()
	player.place_at(Vector2i(6, 3), 0, DOWN)
	other.place_at(Vector2i(9, 0))
	player.step(DOWN)
	player.advance(1.0)
	assert_array(facings).is_equal([DOWN, DOWN, LEFT])
